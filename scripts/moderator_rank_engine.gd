class_name ModeratorRankEngine
extends RefCounted

# Toàn bộ phép tính cấp bậc, uy tín và chia quỹ ở đây là hàm thuần:
# nhận Dictionary/Array, trả Dictionary mới, không đụng file, ví hay node.


static func to_cents(ink_amount: float) -> int:
	return int(round(ink_amount * 100.0))


static func to_ink(cents: int) -> float:
	return float(cents) / 100.0


static func ratio_percent(ratio: float) -> int:
	return int(round(clampf(ratio, 0.0, 1.0) * 100.0))


static func percent_text(ratio: float) -> String:
	return "%d%%" % ratio_percent(ratio)


static func status_of(profile: Dictionary, now: int) -> String:
	var stored := str(profile.get("status", ModeratorRankTypes.STATUS_ACTIVE))
	if stored == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		return stored
	if stored == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return stored
	if int(profile.get("auto_pause_until", 0)) > now:
		return ModeratorRankTypes.STATUS_AUTO_PAUSED
	return ModeratorRankTypes.STATUS_ACTIVE


static func metrics(profile: Dictionary) -> Dictionary:
	var records: Array = profile.get("records", [])
	var tier := int(profile.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
	var total := 0
	var correct := 0
	var on_time := 0
	var cases_at_tier := 0
	for record in records:
		if typeof(record) != TYPE_DICTIONARY:
			continue
		total += 1
		if bool(record.get("correct", false)):
			correct += 1
		if bool(record.get("on_time", false)):
			on_time += 1
		if int(record.get("tier", tier)) == tier:
			cases_at_tier += 1
	var rolling_total := mini(total, ModeratorRankTypes.ROLLING_WINDOW)
	var rolling_correct := 0
	var rolling_start := maxi(0, total - rolling_total)
	for index in range(rolling_start, total):
		var record: Variant = records[index]
		if typeof(record) == TYPE_DICTIONARY and bool(record.get("correct", false)):
			rolling_correct += 1
	var assigned_total := maxi(int(profile.get("assigned_total", total)), total)
	var accuracy := 1.0 if total <= 0 else float(correct) / float(total)
	var rolling := 1.0 if rolling_total <= 0 else float(rolling_correct) / float(rolling_total)
	var on_time_rate := 1.0 if assigned_total <= 0 else float(mini(on_time, assigned_total)) / float(assigned_total)
	return {
		"tier": tier,
		"totalResolvedCases": total,
		"correctCases": correct,
		"wrongCases": total - correct,
		"accuracyRate": accuracy,
		"rollingAccuracy15": rolling,
		"rollingWindow": rolling_total,
		"rollingCorrect": rolling_correct,
		"onTimeCompletionRate": on_time_rate,
		"onTimeCases": on_time,
		"assignedTotal": assigned_total,
		"consecutiveTimeouts": int(profile.get("consecutive_timeouts", 0)),
		"timeoutsTotal": int(profile.get("timeouts_total", 0)),
		"casesAtCurrentTier": cases_at_tier,
	}


static func demotion_thresholds(tier: int) -> Dictionary:
	match tier:
		ModeratorRankTypes.TIER_ARBITER:
			return {
				"rolling": ModeratorRankTypes.DEMOTION_ROLLING_TIER_3,
				"accuracy": ModeratorRankTypes.DEMOTION_ACCURACY_TIER_3,
				"min_cases": ModeratorRankTypes.DEMOTION_MIN_CASES_AT_TIER,
			}
		ModeratorRankTypes.TIER_VERIFIED:
			return {
				"rolling": ModeratorRankTypes.DEMOTION_ROLLING_TIER_2,
				"accuracy": ModeratorRankTypes.DEMOTION_ACCURACY_TIER_2,
				"min_cases": ModeratorRankTypes.DEMOTION_MIN_CASES_AT_TIER,
			}
	return {"rolling": 0.0, "accuracy": 0.0, "min_cases": 1 << 30}


static func requirements_for(tier: int) -> Dictionary:
	match tier:
		ModeratorRankTypes.TIER_APPRENTICE:
			return {
				"has_next": true,
				"next_tier": ModeratorRankTypes.TIER_VERIFIED,
				"min_cases": ModeratorRankTypes.PROMOTION_CASES_TIER_1,
				"accuracy": ModeratorRankTypes.PROMOTION_ACCURACY_TIER_1,
				"rolling": ModeratorRankTypes.PROMOTION_ROLLING_TIER_1,
				"on_time": ModeratorRankTypes.PROMOTION_ON_TIME_TIER_1,
				"cases_at_tier": 0,
				"quiet_days": ModeratorRankTypes.RULE_VIOLATION_QUIET_DAYS,
			}
		ModeratorRankTypes.TIER_VERIFIED:
			return {
				"has_next": true,
				"next_tier": ModeratorRankTypes.TIER_ARBITER,
				"min_cases": ModeratorRankTypes.PROMOTION_CASES_TIER_2,
				"accuracy": ModeratorRankTypes.PROMOTION_ACCURACY_TIER_2,
				"rolling": ModeratorRankTypes.PROMOTION_ROLLING_TIER_2,
				"on_time": ModeratorRankTypes.PROMOTION_ON_TIME_TIER_2,
				"cases_at_tier": ModeratorRankTypes.PROMOTION_CASES_AT_TIER_2,
				"quiet_days": ModeratorRankTypes.DEMOTION_QUIET_DAYS,
			}
	return {
		"has_next": false,
		"next_tier": ModeratorRankTypes.TIER_ARBITER,
		"min_cases": 0,
		"accuracy": 1.0,
		"rolling": 1.0,
		"on_time": 1.0,
		"cases_at_tier": 0,
		"quiet_days": 0,
	}


static func evaluate(profile: Dictionary, now: int) -> Dictionary:
	var m := metrics(profile)
	var status := status_of(profile, now)
	var tier := int(profile.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
	var result := {
		"promotion": 0,
		"demotion": 0,
		"pause": false,
		"status": status,
		"metrics": m,
		"requirements": requirements_for(tier),
		"failure": [],
		"hold_until": int(profile.get("promotion_hold_until", 0)),
	}
	if status == ModeratorRankTypes.STATUS_LOCKED_CONFLICT or status == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return result
	if status == ModeratorRankTypes.STATUS_AUTO_PAUSED:
		result["pause_until"] = int(profile.get("auto_pause_until", 0))
		return result
	if int(m["consecutiveTimeouts"]) >= 2:
		result["pause"] = true
		result["failure"].append("consecutive_timeouts")
		return result
	var failure: Array = []
	if tier == ModeratorRankTypes.TIER_ARBITER and int(m["casesAtCurrentTier"]) >= ModeratorRankTypes.DEMOTION_MIN_CASES_AT_TIER:
		if float(m["rollingAccuracy15"]) < ModeratorRankTypes.DEMOTION_ROLLING_TIER_3 or float(m["accuracyRate"]) < ModeratorRankTypes.DEMOTION_ACCURACY_TIER_3:
			result["demotion"] = ModeratorRankTypes.TIER_VERIFIED
			result["failure"].append("demotion_accuracy")
			return result
	elif tier == ModeratorRankTypes.TIER_VERIFIED and int(m["casesAtCurrentTier"]) >= ModeratorRankTypes.DEMOTION_MIN_CASES_AT_TIER:
		if float(m["rollingAccuracy15"]) < ModeratorRankTypes.DEMOTION_ROLLING_TIER_2 or float(m["accuracyRate"]) < ModeratorRankTypes.DEMOTION_ACCURACY_TIER_2:
			result["demotion"] = ModeratorRankTypes.TIER_APPRENTICE
			result["failure"].append("demotion_accuracy")
			return result
	if int(profile.get("promotion_hold_until", 0)) > now:
		return result
	if tier == ModeratorRankTypes.TIER_APPRENTICE:
		if int(m["totalResolvedCases"]) < ModeratorRankTypes.PROMOTION_CASES_TIER_1:
			failure.append("cases")
		if float(m["accuracyRate"]) < ModeratorRankTypes.PROMOTION_ACCURACY_TIER_1:
			failure.append("accuracy")
		if float(m["rollingAccuracy15"]) < ModeratorRankTypes.PROMOTION_ROLLING_TIER_1:
			failure.append("rolling")
		if float(m["onTimeCompletionRate"]) < ModeratorRankTypes.PROMOTION_ON_TIME_TIER_1:
			failure.append("on_time")
		var last_violation := int(profile.get("last_violation_at", 0))
		if last_violation > 0 and now - last_violation < ModeratorRankTypes.RULE_VIOLATION_QUIET_DAYS * 86400:
			failure.append("rule_violation")
		if failure.is_empty():
			result["promotion"] = ModeratorRankTypes.TIER_VERIFIED
	elif tier == ModeratorRankTypes.TIER_VERIFIED:
		if int(m["totalResolvedCases"]) < ModeratorRankTypes.PROMOTION_CASES_TIER_2:
			failure.append("cases")
		if int(m["casesAtCurrentTier"]) < ModeratorRankTypes.PROMOTION_CASES_AT_TIER_2:
			failure.append("cases_at_tier")
		if float(m["accuracyRate"]) < ModeratorRankTypes.PROMOTION_ACCURACY_TIER_2:
			failure.append("accuracy")
		if float(m["rollingAccuracy15"]) < ModeratorRankTypes.PROMOTION_ROLLING_TIER_2:
			failure.append("rolling")
		if float(m["onTimeCompletionRate"]) < ModeratorRankTypes.PROMOTION_ON_TIME_TIER_2:
			failure.append("on_time")
		var last_demotion := int(profile.get("last_demotion_at", 0))
		if last_demotion > 0 and now - last_demotion < ModeratorRankTypes.DEMOTION_QUIET_DAYS * 86400:
			failure.append("demotion_quiet")
		if failure.is_empty():
			result["promotion"] = ModeratorRankTypes.TIER_ARBITER
	result["failure"] = failure
	return result


static func apply_decision(profile: Dictionary, decision: Dictionary, now: int) -> Dictionary:
	var out := profile.duplicate(true)
	var events: Array = []
	if bool(decision.get("pause", false)):
		out["status"] = ModeratorRankTypes.STATUS_AUTO_PAUSED
		out["auto_pause_until"] = now + ModeratorRankTypes.AUTO_PAUSE_HOURS * 3600
		out["accepting"] = false
		out["consecutive_timeouts"] = 0
		out["last_pause_at"] = now
		events.append({
			"type": "auto_pause",
			"at": now,
			"from_tier": int(profile.get("tier", 1)),
			"to_tier": int(profile.get("tier", 1)),
			"title": "Tạm dừng nhận ca 24 giờ",
			"body": "Bỏ lỡ 2 ca liên tiếp. Công tắc nhận ca đã tắt; hệ thống tự bật lại sau 24h và bạn cần chủ động bật lại.",
			"pause_until": int(out["auto_pause_until"]),
		})
	elif int(decision.get("demotion", 0)) > 0:
		var from_tier := int(profile.get("tier", ModeratorRankTypes.TIER_VERIFIED))
		var to_tier := int(decision["demotion"])
		out["tier"] = to_tier
		out["last_demotion_at"] = now
		out["promotion_hold_until"] = now + ModeratorRankTypes.RECHALLENGE_DAYS * 86400
		events.append({
			"type": "demotion",
			"at": now,
			"from_tier": from_tier,
			"to_tier": to_tier,
			"title": "Hạ cấp · %s → %s" % [ModeratorRankTypes.tier_label(from_tier), ModeratorRankTypes.tier_label(to_tier)],
			"body": "Độ chính xác trượt dưới ngưỡng an toàn. Cần đạt lại đủ chỉ tiêu và chờ 7 ngày thử thách trước khi được xét lên cấp.",
			"hold_until": int(out["promotion_hold_until"]),
		})
	elif int(decision.get("promotion", 0)) > 0:
		var from_tier := int(profile.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
		var to_tier := int(decision["promotion"])
		out["tier"] = to_tier
		out["last_promotion_at"] = now
		out["status"] = ModeratorRankTypes.STATUS_ACTIVE
		var tier_hint := "mở tầng phễu Cấp 2 và trọng số 1,25x" if to_tier == ModeratorRankTypes.TIER_VERIFIED else "mở tầng chốt Cấp 3 và trọng số 1,5x"
		events.append({
			"type": "promotion",
			"at": now,
			"from_tier": from_tier,
			"to_tier": to_tier,
			"title": "Thăng cấp · %s → %s" % [ModeratorRankTypes.tier_label(from_tier), ModeratorRankTypes.tier_label(to_tier)],
			"body": "Bạn đã %s. Phần chia từ quỹ 800 INK tăng theo trọng số mới." % tier_hint,
		})
	if str(out.get("status", "")) == ModeratorRankTypes.STATUS_AUTO_PAUSED and int(out.get("auto_pause_until", 0)) <= now:
		out["status"] = ModeratorRankTypes.STATUS_ACTIVE
	return {"profile": out, "events": events}


static func record_resolution(profile: Dictionary, record: Dictionary, now: int, counts_as_assignment: bool = false) -> Dictionary:
	var out := profile.duplicate(true)
	var records: Array = out.get("records", []).duplicate(true)
	var case_id := str(record.get("case_id", ""))
	if not case_id.is_empty():
		for existing in records:
			if typeof(existing) == TYPE_DICTIONARY and str(existing.get("case_id", "")) == case_id:
				return {"profile": out, "events": [], "metrics": metrics(out), "duplicate": true}
	var tier := int(record.get("tier", out.get("tier", ModeratorRankTypes.TIER_APPRENTICE)))
	var verdict := str(record.get("verdict", ""))
	var final_verdict := str(record.get("final_verdict", ""))
	records.append({
		"case_id": case_id,
		"tier": tier,
		"weight_permille": ModeratorRankTypes.weight_permille(tier),
		"verdict": verdict,
		"final_verdict": final_verdict,
		"correct": verdict == final_verdict,
		"on_time": bool(record.get("on_time", true)),
		"resolved_at": now,
	})
	out["records"] = records
	if counts_as_assignment:
		out["assigned_total"] = int(out.get("assigned_total", 0)) + 1
	out["consecutive_timeouts"] = 0
	if str(out.get("status", "")) == ModeratorRankTypes.STATUS_AUTO_PAUSED and int(out.get("auto_pause_until", 0)) <= now:
		out["status"] = ModeratorRankTypes.STATUS_ACTIVE
	var decision := evaluate(out, now)
	var applied := apply_decision(out, decision, now)
	var result_profile: Dictionary = applied["profile"]
	var events: Array = applied["events"]
	if bool(record.get("on_time", true)) == false:
		events.append({
			"type": "late_completion",
			"at": now,
			"title": "Hoàn thành ca trễ hạn",
			"body": "Ca đã chốt nhưng không được tính vào tỷ lệ đúng hạn.",
		})
	return {
		"profile": result_profile,
		"events": events,
		"metrics": metrics(result_profile),
		"decision": decision,
		"correct": verdict == final_verdict,
		"duplicate": false,
	}


static func record_timeout(profile: Dictionary, now: int, counts_as_assignment: bool = true) -> Dictionary:
	var out := profile.duplicate(true)
	var consecutive := int(out.get("consecutive_timeouts", 0)) + 1
	out["consecutive_timeouts"] = consecutive
	out["timeouts_total"] = int(out.get("timeouts_total", 0)) + 1
	out["last_timeout_at"] = now
	if counts_as_assignment:
		out["assigned_total"] = int(out.get("assigned_total", 0)) + 1
	var events: Array = [{
		"type": "timeout",
		"at": now,
		"title": "Bỏ lỡ hạn phản hồi",
		"body": "Ca được thu hồi để bốc ngẫu nhiên người khác. Chuỗi bỏ lỡ liên tiếp: %d/2." % consecutive,
	}]
	var decision := evaluate(out, now)
	var applied := apply_decision(out, decision, now)
	var final_profile: Dictionary = applied["profile"]
	events.append_array(applied["events"])
	return {"profile": final_profile, "events": events, "metrics": metrics(final_profile), "decision": decision}


static func record_rule_violation(profile: Dictionary, now: int) -> Dictionary:
	var out := profile.duplicate(true)
	out["last_violation_at"] = now
	out["rule_violations"] = int(out.get("rule_violations", 0)) + 1
	var decision := evaluate(out, now)
	var applied := apply_decision(out, decision, now)
	return {
		"profile": applied["profile"],
		"events": applied["events"],
		"metrics": metrics(applied["profile"]),
	}


static func session_code(case_id: String, user_id: String, tier: int) -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var digest := ("%s|%s|%d" % [case_id, user_id, tier]).sha256_text()
	var code := ""
	for index in 3:
		var pair := digest.substr(index * 2, 2)
		var value := pair.hex_to_int()
		code += alphabet[value % alphabet.length()]
	return "%s-%s" % [ModeratorRankTypes.tier_code(tier), code]


static func code_map(votes: Array, case_id: String = "") -> Dictionary:
	var out := {}
	for vote in votes:
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		var user_id := str(vote.get("user_id", ""))
		var vote_case := str(vote.get("case_id", case_id))
		var tier := int(vote.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
		if user_id.is_empty():
			continue
		out[session_code(vote_case, user_id, tier)] = user_id
	return out


static func public_vote_label(vote: Dictionary, case_id: String = "") -> String:
	var vote_case := str(vote.get("case_id", case_id))
	var code := str(vote.get("anon_code", ""))
	var tier := int(vote.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
	if code.is_empty():
		code = session_code(vote_case, str(vote.get("user_id", "")), tier)
	return "%s · %s · %s" % [code, ModeratorRankTypes.tier_label(tier), ModeratorRankTypes.weight_x(tier)]


static func split_weighted_cents(total_cents: int, entries: Array) -> Dictionary:
	var total_weight := 0
	for entry in entries:
		if typeof(entry) == TYPE_DICTIONARY:
			total_weight += maxi(0, int(entry.get("weight_permille", 0)))
	var shares: Array = []
	var allocated := 0
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var weight := maxi(0, int(entry.get("weight_permille", 0)))
		var share := 0
		if total_weight > 0:
			share = int(floor(float(total_cents) * float(weight) / float(total_weight)))
		allocated += share
		var tier := int(entry.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
		var stake := float(entry.get("stake_ink", 0.0))
		shares.append({
			"id": str(entry.get("id", "")),
			"tier": tier,
			"weight_permille": weight,
			"weight_x": ModeratorRankTypes.weight_x(tier),
			"share_cents": share,
			"share_ink": to_ink(share),
			"stake_refund_ink": stake,
			"total_ink": snappedf(to_ink(share) + stake, 0.01),
		})
	var remainder := total_cents - allocated
	return {
		"shares": shares,
		"total_weight": total_weight,
		"allocated_cents": allocated,
		"remainder_cents": remainder,
		"remainder_ink": to_ink(remainder),
	}


static func distribute_violation_pool(
	reporter_count: int,
	votes: Array,
	reporter_deposit_ink: float = ModeratorRankTypes.REPORTER_DEPOSIT_INK,
	story_deposit_ink: float = ModeratorRankTypes.STORY_DEPOSIT_INK
) -> Dictionary:
	var story_cents := to_cents(story_deposit_ink)
	var reporter_pool_cents := int(round(float(story_cents) * ModeratorRankTypes.REPORTER_POOL_RATIO))
	var moderator_pool_cents := story_cents - reporter_pool_cents
	var reporters := maxi(0, reporter_count)
	var reporter_share_cents := 0
	var reporter_remainder_cents := reporter_pool_cents
	if reporters > 0:
		reporter_share_cents = int(floor(float(reporter_pool_cents) / float(reporters)))
		reporter_remainder_cents = reporter_pool_cents - reporter_share_cents * reporters
	var correct_entries: Array = []
	var wrong_entries: Array = []
	for vote in votes:
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = vote.duplicate(true)
		entry["weight_permille"] = maxi(1, int(entry.get("weight_permille", ModeratorRankTypes.weight_permille(int(entry.get("tier", 1))))))
		if bool(entry.get("correct", false)):
			correct_entries.append(entry)
		else:
			wrong_entries.append(entry)
	var moderator_split := split_weighted_cents(moderator_pool_cents, correct_entries)
	var wrong_forfeited_cents := 0
	var wrong_rows: Array = []
	for entry in wrong_entries:
		var stake_cents := to_cents(float(entry.get("stake_ink", ModeratorRankTypes.DEFAULT_MODERATION_STAKE_INK)))
		wrong_forfeited_cents += stake_cents
		wrong_rows.append({
			"id": str(entry.get("id", "")),
			"tier": int(entry.get("tier", 1)),
			"weight_x": ModeratorRankTypes.weight_x(int(entry.get("tier", 1))),
			"forfeited_ink": to_ink(stake_cents),
		})
	var refund_total := 0.0
	for share in moderator_split["shares"]:
		refund_total += float(share.get("stake_refund_ink", 0.0))
	var reporter_refund_total := snappedf(reporter_deposit_ink * float(reporters), 0.01)
	return {
		"verdict": "violation",
		"story_deposit_ink": to_ink(story_cents),
		"reporter_pool_ink": to_ink(reporter_pool_cents),
		"moderator_pool_ink": to_ink(moderator_pool_cents),
		"reporter_count": reporters,
		"reporter_share_ink": to_ink(reporter_share_cents),
		"reporter_remainder_ink": to_ink(reporter_remainder_cents),
		"reporter_refund_ink": reporter_deposit_ink,
		"reporter_total_each_ink": snappedf(to_ink(reporter_share_cents) + reporter_deposit_ink, 0.01),
		"reporter_refund_total_ink": reporter_refund_total,
		"moderator_entries": moderator_split["shares"],
		"moderator_count": correct_entries.size(),
		"moderator_weight_total": moderator_split["total_weight"],
		"moderator_remainder_ink": moderator_split["remainder_ink"],
		"moderator_refund_total_ink": snappedf(refund_total, 0.01),
		"wrong_entries": wrong_rows,
		"wrong_count": wrong_rows.size(),
		"wrong_forfeited_ink": to_ink(wrong_forfeited_cents),
		"system_remainder_ink": snappedf(to_ink(reporter_remainder_cents) + float(moderator_split["remainder_ink"]), 0.01),
		"no_new_ink": true,
	}
