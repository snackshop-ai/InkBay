class_name ReportCenterEngine
extends RefCounted


# ---------------------------------------------------------------- tiền tệ

static func to_cents(ink_amount: float) -> int:
	return int(round(ink_amount * 100.0))


static func to_ink(cents: int) -> float:
	return float(cents) / 100.0


# ---------------------------------------------------------------- cửa sổ gom 30 ngày

static func window_deadline(started_at: int) -> int:
	return started_at + ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400


static func reporter_user_ids(reporters: Array, valid_only: bool = true) -> Array:
	var out: Array = []
	for reporter in reporters:
		if typeof(reporter) != TYPE_DICTIONARY:
			continue
		if valid_only and not bool(reporter.get("valid", true)):
			continue
		var user_id := str(reporter.get("user_id", ""))
		if user_id.is_empty() or out.has(user_id):
			continue
		out.append(user_id)
	return out


static func distinct_reader_count(reporters: Array, valid_only: bool = true) -> int:
	return reporter_user_ids(reporters, valid_only).size()


static func window_progress(reader_count: int, started_at: int, now: int) -> Dictionary:
	var deadline := window_deadline(started_at)
	var remaining := maxi(0, deadline - now)
	var reached := reader_count >= ReportCenterTypes.REPORT_THRESHOLD
	var expired := now >= deadline
	var state := "collecting"
	if reached:
		state = "ready"
	elif expired:
		state = "expired"
	return {
		"count": reader_count,
		"required": ReportCenterTypes.REPORT_THRESHOLD,
		"missing": maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reader_count),
		"deadline": deadline,
		"remaining_seconds": remaining,
		"expired": expired,
		"reached": reached,
		"state": state
	}


# ---------------------------------------------------------------- phễu 48h

static func funnel_deadline(opened_at: int, extension_count: int = 0) -> int:
	var rounds := 1 + maxi(0, extension_count)
	return opened_at + rounds * ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600


static func funnel_extension_count(l1: Dictionary) -> int:
	return maxi(0, int(l1.get("extension_count", 0)))


static func funnel_tick(vote_count: int, extension_count: int, deadline: int, now: int, consensus_met: bool = false) -> Dictionary:
	var minimum := ReportCenterTypes.FUNNEL_MIN_VOTES
	var extensions := maxi(0, extension_count)
	var enough := vote_count >= minimum
	var action := "waiting"
	if consensus_met and enough:
		action = "close"
	elif now >= deadline:
		if enough:
			action = "close"
		elif extensions < ReportCenterTypes.FUNNEL_MAX_EXTENSIONS:
			action = "extend"
		else:
			action = "dismiss"
	var next_deadline := deadline
	var next_extensions := extensions
	if action == "extend":
		next_extensions = extensions + 1
		next_deadline = deadline + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600
	return {
		"action": action,
		"vote_count": vote_count,
		"minimum_votes": minimum,
		"missing_votes": maxi(0, minimum - vote_count),
		"enough_votes": enough,
		"extension_count": extensions,
		"extensions_left": maxi(0, ReportCenterTypes.FUNNEL_MAX_EXTENSIONS - extensions),
		"next_extension_count": next_extensions,
		"deadline": deadline,
		"next_deadline": next_deadline,
		"remaining_seconds": maxi(0, deadline - now),
		"expired": now >= deadline
	}


# ---------------------------------------------------------------- kiểm phiếu

static func vote_weight(vote: Dictionary) -> int:
	if vote.is_empty():
		return 0
	var stored := int(vote.get("weight_permille", 0))
	if stored > 0:
		return stored
	return ReportCenterTypes.weight_permille(int(vote.get("tier", 1)))


static func tally(votes: Array) -> Dictionary:
	var violation := 0
	var clean := 0
	var violation_weight := 0
	var clean_weight := 0
	for vote in valid_votes(votes):
		var weight := vote_weight(vote)
		if str(vote.get("verdict", "")) == ReportCenterTypes.VERDICT_VIOLATION:
			violation += 1
			violation_weight += weight
		else:
			clean += 1
			clean_weight += weight
	return {
		"total": violation + clean,
		"violation": violation,
		"clean": clean,
		"violation_weight": violation_weight,
		"clean_weight": clean_weight,
		"total_weight": violation_weight + clean_weight
	}


static func valid_votes(votes: Array) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for vote in votes:
		if typeof(vote) != TYPE_DICTIONARY or vote.is_empty():
			continue
		var verdict := str(vote.get("verdict", ""))
		if bool(vote.get("invalid", false)) or not bool(vote.get("valid", true)):
			continue
		if verdict != ReportCenterTypes.VERDICT_VIOLATION and verdict != ReportCenterTypes.VERDICT_CLEAN:
			continue
		var user_id := str(vote.get("user_id", ""))
		if not user_id.is_empty() and seen.has(user_id):
			continue
		if not user_id.is_empty():
			seen[user_id] = true
		out.append(vote)
	return out


static func consensus(votes: Array, minimum_permille: int = ReportCenterTypes.L1_CONSENSUS_PERMILLE) -> Dictionary:
	var counts := tally(votes)
	var total_weight := int(counts["total_weight"])
	var leading := ""
	var leading_weight := 0
	var tie := tie_break(votes)
	if total_weight > 0:
		if int(counts["violation_weight"]) > int(counts["clean_weight"]):
			leading = ReportCenterTypes.VERDICT_VIOLATION
			leading_weight = int(counts["violation_weight"])
		elif int(counts["clean_weight"]) > int(counts["violation_weight"]):
			leading = ReportCenterTypes.VERDICT_CLEAN
			leading_weight = int(counts["clean_weight"])
		else:
			leading = ReportCenterTypes.VERDICT_INCONCLUSIVE
			leading_weight = int(counts["violation_weight"])
	var ratio_permille := 0
	if total_weight > 0:
		ratio_permille = int(round(float(leading_weight) * 1000.0 / float(total_weight)))
	var met := total_weight > 0 and not bool(tie.get("tie", false)) and leading_weight * 1000 >= minimum_permille * total_weight
	return {
		"votes": counts,
		"total": int(counts["total"]),
		"leading_verdict": leading,
		"leading_weight": leading_weight,
		"total_weight": total_weight,
		"ratio_permille": ratio_permille,
		"ratio": float(ratio_permille) / 1000.0,
		"met": met,
		"threshold_permille": minimum_permille,
		"tie": bool(tie.get("tie", false)),
		"tie_resolution": str(tie.get("resolution", "")),
		"deciding_tier": int(tie.get("tier", 0))
	}


# A weighted tie is unresolved; tier rank never overrides the 90% decision threshold.
static func tie_break(votes: Array) -> Dictionary:
	var counts := tally(votes)
	if int(counts["total"]) <= 0 or int(counts["violation_weight"]) != int(counts["clean_weight"]):
		return {"tie": false, "verdict": "", "tier": 0, "resolution": ""}
	return {
		"tie": true,
		"verdict": ReportCenterTypes.VERDICT_INCONCLUSIVE,
		"tier": 0,
		"resolution": "independent_review"
	}


static func threshold_verdict(votes: Array, minimum_permille: int = ReportCenterTypes.L1_CONSENSUS_PERMILLE) -> String:
	var counts := tally(votes)
	var total_weight := int(counts["total_weight"])
	if total_weight <= 0:
		return ReportCenterTypes.VERDICT_INCONCLUSIVE
	if int(counts["violation_weight"]) * 1000 >= minimum_permille * total_weight:
		return ReportCenterTypes.VERDICT_VIOLATION
	if int(counts["clean_weight"]) * 1000 >= minimum_permille * total_weight:
		return ReportCenterTypes.VERDICT_CLEAN
	return ReportCenterTypes.VERDICT_INCONCLUSIVE


static func approval(votes: Array, minimum_permille: int = ReportCenterTypes.L1_CONSENSUS_PERMILLE) -> Dictionary:
	var counts := tally(votes)
	var total_weight := int(counts["total_weight"])
	var support_weight := int(counts["violation_weight"])
	var ratio_permille := 0
	if total_weight > 0:
		ratio_permille = int(round(float(support_weight) * 1000.0 / float(total_weight)))
	var met := total_weight > 0 and support_weight * 1000 >= minimum_permille * total_weight
	return {
		"votes": counts,
		"total": int(counts["total"]),
		"support_weight": support_weight,
		"total_weight": total_weight,
		"ratio_permille": ratio_permille,
		"ratio": float(ratio_permille) / 1000.0,
		"met": met,
		"threshold_permille": minimum_permille,
		"verdict": ReportCenterTypes.VERDICT_VIOLATION if met else ReportCenterTypes.VERDICT_CLEAN
	}


static func can_vote(user: Dictionary, case_data: Dictionary, votes: Array) -> Dictionary:
	var user_id := str(user.get("id", ""))
	var has_author := bool(user.get("hasAuthorBadge", user.get("author", false)))
	var has_translator := bool(user.get("hasTranslatorBadge", user.get("translator", false)))
	if has_author or has_translator:
		return {"ok": false, "reason": "Tài khoản có huy hiệu Tác giả/Dịch giả không được kiểm duyệt (xung đột lợi ích)."}
	if user_id.is_empty():
		return {"ok": false, "reason": "Không xác định được tài khoản kiểm duyệt."}
	if str(case_data.get("author_user_id", "")).strip_edges().is_empty():
		return {"ok": false, "reason": "Không xác minh được user_id của tác giả; từ chối phiên kiểm duyệt."}
	if ReportCenterTypes.is_translation(case_data) and str(case_data.get("translator_user_id", "")).strip_edges().is_empty():
		return {"ok": false, "reason": "Không xác minh được user_id của dịch giả; từ chối phiên kiểm duyệt."}
	var is_reporter := bool(user.get("isReporter", false)) or reporter_user_ids(case_data.get("reporters", [])).has(user_id)
	if is_reporter:
		return {"ok": false, "reason": "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt."}
	var story_author_id := str(case_data.get("author_user_id", ""))
	var is_story_author := bool(user.get("isStoryAuthor", false)) or (not story_author_id.is_empty() and story_author_id == user_id)
	if is_story_author:
		return {"ok": false, "reason": "Tác giả của chính tác phẩm bị tố cáo không được kiểm duyệt vụ việc."}
	if bool(user.get("isTranslator", false)):
		return {"ok": false, "reason": "Dịch giả của chính bản dịch bị tố cáo không được kiểm duyệt vụ việc."}
	for vote in votes:
		if typeof(vote) == TYPE_DICTIONARY and str(vote.get("user_id", "")) == user_id:
			return {"ok": false, "reason": "Mỗi tài khoản một phiếu cho mỗi vụ và không thể sửa."}
	var stage := str(case_data.get("stage", ""))
	if stage == ReportCenterTypes.STAGE_REVIEW:
		var appeal: Dictionary = case_data.get("appeal", {})
		var assigned: Array = appeal.get("reviewer_ids", [])
		if not assigned.has(user_id):
			return {"ok": false, "reason": "Bạn không nằm trong nhóm được bốc xét lại hồ sơ khiếu nại này."}
	elif stage != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "reason": "Vụ việc chưa mở phiên bỏ phiếu."}
	return {"ok": true, "reason": ""}


static func dismissal_plan(reporters: Array, votes: Array) -> Dictionary:
	var reporter_refunds: Array = []
	for user_id in reporter_user_ids(reporters):
		reporter_refunds.append({"user_id": user_id, "refund_ink": ReportCenterTypes.REPORT_DEPOSIT_INK})
	var voter_refunds: Array = []
	var stake_total := 0.0
	for vote in votes:
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		stake_total += stake
		voter_refunds.append({"user_id": str(vote.get("user_id", "")), "anon_code": str(vote.get("anon_code", "")), "refund_ink": stake})
	return {
		"reporters": reporter_refunds,
		"voters": voter_refunds,
		"reporter_refund_total_ink": float(reporter_refunds.size()) * ReportCenterTypes.REPORT_DEPOSIT_INK,
		"voter_refund_total_ink": stake_total,
		"total_refund_ink": float(reporter_refunds.size()) * ReportCenterTypes.REPORT_DEPOSIT_INK + stake_total
	}


static func review_outcome(votes: Array, fallback_verdict: String) -> Dictionary:
	var counts := tally(votes)
	var total_weight := int(counts["total_weight"])
	var verdict := fallback_verdict
	var ratio_permille := 0
	if total_weight > 0:
		var violation_weight := int(counts["violation_weight"])
		var clean_weight := int(counts["clean_weight"])
		if violation_weight > clean_weight:
			verdict = ReportCenterTypes.VERDICT_VIOLATION
			ratio_permille = int(round(float(violation_weight) * 1000.0 / float(total_weight)))
		elif clean_weight > violation_weight:
			verdict = ReportCenterTypes.VERDICT_CLEAN
			ratio_permille = int(round(float(clean_weight) * 1000.0 / float(total_weight)))
		else:
			ratio_permille = 500
	return {
		"votes": counts,
		"verdict": verdict,
		"ratio_permille": ratio_permille,
		"ratio": float(ratio_permille) / 1000.0,
		"violation_ratio_permille": int(round(float(counts["violation_weight"]) * 1000.0 / float(total_weight))) if total_weight > 0 else 0,
		"clean_ratio_permille": int(round(float(counts["clean_weight"]) * 1000.0 / float(total_weight))) if total_weight > 0 else 0,
		"decided_by_tie": total_weight > 0 and int(counts["violation_weight"]) == int(counts["clean_weight"])
	}


static func threshold_review_outcome(votes: Array) -> Dictionary:
	var counts := tally(votes)
	var total_weight := int(counts["total_weight"])
	var verdict := threshold_verdict(votes)
	var violation_ratio := int(round(float(counts["violation_weight"]) * 1000.0 / float(total_weight))) if total_weight > 0 else 0
	var clean_ratio := int(round(float(counts["clean_weight"]) * 1000.0 / float(total_weight))) if total_weight > 0 else 0
	var ratio_permille := maxi(violation_ratio, clean_ratio)
	return {
		"votes": counts,
		"verdict": verdict,
		"ratio_permille": ratio_permille,
		"ratio": float(ratio_permille) / 1000.0,
		"violation_ratio_permille": violation_ratio,
		"clean_ratio_permille": clean_ratio,
		"decided_by_tie": total_weight > 0 and int(counts["violation_weight"]) == int(counts["clean_weight"])
	}


static func panel_ready(vote_count: int, assigned_count: int, total_vote_count: int = -1) -> bool:
	if assigned_count <= 0:
		return false
	var minimum_votes := int(ceil(float(assigned_count) * float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_NUMERATOR) / float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_DENOMINATOR)))
	var submitted_votes := vote_count if total_vote_count < 0 else total_vote_count
	if vote_count < minimum_votes or submitted_votes <= 0:
		return false
	return vote_count * 100 >= submitted_votes * ReportCenterTypes.PANEL_FALLBACK_VALID_VOTE_PERCENT


# ---------------------------------------------------------------- bốc 50% Cấp 1

static func select_half(reviewer_ids: Array, seed_value: int) -> Array:
	var unique: Array = []
	for raw_id in reviewer_ids:
		var reviewer_id := str(raw_id)
		if reviewer_id.is_empty() or unique.has(reviewer_id):
			continue
		unique.append(reviewer_id)
	unique.sort()
	if unique.is_empty():
		return []
	var take := maxi(1, int(ceil(float(unique.size()) / 2.0)))
	take = mini(take, unique.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var shuffled := unique.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap_value: Variant = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap_value
	return shuffled.slice(0, take)


# ---------------------------------------------------------------- chia quỹ

static func split_pools(total_ink: float = ReportCenterTypes.STORY_DEPOSIT_INK) -> Dictionary:
	var total := to_cents(total_ink)
	var reporter_pool := int(floor(float(total) * ReportCenterTypes.REPORTER_POOL_RATIO))
	var moderator_pool := total - reporter_pool
	return {
		"total_cents": total,
		"reporter_pool_cents": reporter_pool,
		"moderator_pool_cents": moderator_pool,
		"total_ink": to_ink(total),
		"reporter_pool_ink": to_ink(reporter_pool),
		"moderator_pool_ink": to_ink(moderator_pool)
	}


static func split_even(total_cents: int, count: int) -> Dictionary:
	if count <= 0:
		return {"share_cents": 0, "remainder_cents": total_cents, "share_ink": 0.0, "remainder_ink": to_ink(total_cents)}
	var share := int(floor(float(total_cents) / float(count)))
	var remainder := total_cents - share * count
	return {"share_cents": share, "remainder_cents": remainder, "share_ink": to_ink(share), "remainder_ink": to_ink(remainder)}


static func split_weighted(total_cents: int, entries: Array) -> Dictionary:
	var total_weight := 0
	for entry in entries:
		total_weight += int(entry.get("weight_permille", 1000))
	var shares: Array = []
	var given := 0
	for entry in entries:
		var weight := int(entry.get("weight_permille", 1000))
		var share := 0
		if total_weight > 0:
			share = int(floor(float(total_cents) * float(weight) / float(total_weight)))
		given += share
		shares.append({
			"id": str(entry.get("id", "")),
			"anon_code": str(entry.get("anon_code", "")),
			"tier": int(entry.get("tier", 1)),
			"weight_permille": weight,
			"stake_ink": float(entry.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK)),
			"share_cents": share,
			"share_ink": to_ink(share)
		})
	return {
		"shares": shares,
		"total_weight": total_weight,
		"remainder_cents": total_cents - given,
		"remainder_ink": to_ink(total_cents - given),
		"count": entries.size()
	}


static func fund_total_ink(with_appeal: bool) -> float:
	return ReportCenterTypes.STORY_DEPOSIT_INK + (ReportCenterTypes.APPEAL_DEPOSIT_INK if with_appeal else 0.0)


static func plan(verdict: String, with_appeal: bool, reporter_count: int, invalid_reporter_count: int, moderator_entries: Array, wrong_stake_ink: float = 0.0) -> Dictionary:
	var valid_count := maxi(0, reporter_count)
	var invalid_count := maxi(0, invalid_reporter_count)
	var refund_total := 0.0
	for entry in moderator_entries:
		refund_total += float(entry.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
	var appeal_ink := ReportCenterTypes.APPEAL_DEPOSIT_INK if with_appeal else 0.0
	var report_cents := to_cents(ReportCenterTypes.REPORT_DEPOSIT_INK) * (valid_count + invalid_count)
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		var forfeited_reporters := to_ink(to_cents(ReportCenterTypes.REPORT_DEPOSIT_INK) * invalid_count)
		# Quỹ mở rộng: ký quỹ 1.000 (+ cọc khiếu nại 100 nếu có) + cọc tố cáo sai
		# + cọc kiểm duyệt sai. Toàn bộ nhập vào phép chia 20% / 80%; chỉ phần lẻ
		# làm tròn xuống ở lại quỹ đối soát.
		var fund_ink := fund_total_ink(with_appeal) + forfeited_reporters + wrong_stake_ink
		var pools := split_pools(fund_ink)
		var reporter_split := split_even(int(pools["reporter_pool_cents"]), valid_count)
		var mod_split := split_weighted(int(pools["moderator_pool_cents"]), moderator_entries)
		var system_remainder := float(reporter_split["remainder_ink"]) + float(mod_split["remainder_ink"])
		return {
			"verdict": verdict,
			"with_appeal": with_appeal,
			"story_deposit_kept": false,
			"story_deposit_ink": ReportCenterTypes.STORY_DEPOSIT_INK,
			"appeal_deposit_ink": appeal_ink,
			"appeal_refund_ink": 0.0,
			"total_ink": float(pools["total_ink"]),
			"reporter_pool_ink": float(pools["reporter_pool_ink"]),
			"moderator_pool_ink": float(pools["moderator_pool_ink"]),
			"reporter_count": valid_count,
			"invalid_reporter_count": invalid_count,
			"reporter_share_ink": float(reporter_split["share_ink"]),
			"reporter_remainder_ink": float(reporter_split["remainder_ink"]),
			"reporter_refund_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
			"forfeited_reporter_ink": forfeited_reporters,
			"moderator_count": moderator_entries.size(),
			"moderator_shares": mod_split["shares"],
			"moderator_weight_total": int(mod_split["total_weight"]),
			"moderator_remainder_ink": float(mod_split["remainder_ink"]),
			"moderator_refund_total_ink": refund_total,
			"forfeited_moderator_ink": wrong_stake_ink,
			"system_remainder_ink": system_remainder,
			"system_total_ink": system_remainder
		}
	var clean_cents := report_cents + to_cents(wrong_stake_ink)
	var clean_split := split_weighted(clean_cents, moderator_entries)
	var clean_remainder := float(clean_split["remainder_ink"])
	if moderator_entries.is_empty():
		clean_remainder = to_ink(clean_cents)
	return {
		"verdict": verdict,
		"with_appeal": with_appeal,
		"story_deposit_kept": true,
		"story_deposit_ink": ReportCenterTypes.STORY_DEPOSIT_INK,
		"appeal_deposit_ink": appeal_ink,
		"appeal_refund_ink": appeal_ink,
		"total_ink": 0.0,
		"reporter_pool_ink": 0.0,
		"moderator_pool_ink": to_ink(clean_cents),
		"reporter_count": valid_count,
		"invalid_reporter_count": invalid_count,
		"reporter_share_ink": 0.0,
		"reporter_remainder_ink": 0.0,
		"reporter_refund_ink": 0.0,
		"forfeited_reporter_ink": to_ink(report_cents),
		"moderator_count": moderator_entries.size(),
		"moderator_shares": clean_split["shares"],
		"moderator_weight_total": int(clean_split["total_weight"]),
		"moderator_remainder_ink": float(clean_split["remainder_ink"]),
		"moderator_refund_total_ink": refund_total,
		"forfeited_moderator_ink": wrong_stake_ink,
		"system_remainder_ink": clean_remainder,
		"system_total_ink": clean_remainder
	}
