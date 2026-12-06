extends RefCounted

## Smoke test cho 4 cơ chế biên của sổ cái INKBAY:
## 1) chia quỹ làm tròn xuống + ghi phần dư vào "Quỹ dư đối soát";
## 2) quỹ phiên đánh giá (100 + N) INK chia đều không vượt quỹ;
## 3) hoà phiếu không vượt ngưỡng 90% nhờ cấp bậc, mà yêu cầu xét độc lập;
## 4) hoàn tiền mở khóa từng phần sau 90 ngày, không in thêm INK.
## Chỉ dùng ví trong bộ nhớ: không đọc/ghi user://.

const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const INK_LEDGER = preload("res://scripts/ink_ledger_engine.gd")


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class InMemoryRevenueStore extends NetStore:
	func _save() -> bool:
		return true


class ChapterStoreStub extends RefCounted:
	var translation_rows: Array = []
	var hiring_rows: Array = []
	var tokens: Dictionary = {}

	func is_unlocked(_chapter_id: String) -> bool:
		return false

	func story_by_id(_story_id: String) -> Dictionary:
		return {}

	func translator_author_translations() -> Array:
		return translation_rows

	func translator_hiring_posts() -> Array:
		return hiring_rows

	func _save() -> void:
		pass


class InviteStoreStub extends RefCounted:
	var current_account_id := "buyer_x"
	var unlocks: Dictionary = {}
	var platform_revenue_ink := 0.0
	var tokens: Dictionary = {}

	func is_unlocked(chapter_id: String) -> bool:
		return bool(unlocks.get(chapter_id, false))

	func story_by_id(story_id: String) -> Dictionary:
		return {"id": story_id, "title": "Truyện Mã Mời", "author": "Tác giả Khác"}

	func translator_author_translations() -> Array:
		return []

	func translator_hiring_posts() -> Array:
		return []

	func credit_chapter_revenue(_story: Dictionary, _author_ink: float, _translator_name: String, _translator_ink: float, platform_ink: float, _gross: float = -1.0, _author_stats: float = -1.0, _purchase_id: String = "", _chapter_label: String = "", _buyer_id: String = "", _platform_fee_ink: float = -1.0, _inviter_ink: float = -1.0, _purchased_at: int = 0) -> void:
		platform_revenue_ink = snappedf(platform_revenue_ink + maxf(0.0, platform_ink), 0.01)

	func _save() -> void:
		pass


var checks_run := 0


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_split_math(out)
	_check_chapter_split(out)
	_check_review_pool_math(out)
	_check_review_tier(out)
	_check_tie_break(out)
	_check_partial_reader_refund(out)
	_check_recovery_sources(out)
	_check_invite_commission(out)
	_check_author_wallet_transfer(out)
	_check_author_unlock_is_free(out)
	_check_plan_fund(out)
	out["smoke_total"] = checks_run
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _wallet() -> InMemoryWallet:
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(null)
	wallet.available_leaf = 0.0
	wallet.penalty_fund_leaf = 0.0
	wallet.unlock_purchases = []
	wallet.recovery_debts = []
	wallet.author_revenue_locks = []
	wallet.author_revenue_locked_leaf = 0.0
	return wallet


func _check_split_math(out: Dictionary) -> void:
	var reporters := [{"name": "A"}, {"name": "B"}, {"name": "C"}, {"name": "D"}, {"name": "E"}]
	var moderators := [
		{"anon_code": "M1", "tier": 1, "weight_permille": 1000},
		{"anon_code": "M2", "tier": 2, "weight_permille": 1250},
		{"anon_code": "M3", "tier": 3, "weight_permille": 1500}
	]
	var split: Dictionary = WalletVaultEngine.violation_split(1100.0, reporters, moderators)
	_check(out, "split_balanced_1100", bool(split.get("balanced", false)), split)
	_check(out, "split_sums_to_pool", is_equal_approx(float(split.get("allocated_ink", 0.0)) + float(split.get("remainder_ink", 0.0)), 1100.0))
	_check(out, "split_reporter_pool_220", is_equal_approx(float(split.get("reporter_pool_ink", 0.0)), 220.0))
	_check(out, "split_moderator_pool_880", is_equal_approx(float(split.get("moderator_pool_ink", 0.0)), 880.0))
	_check(out, "split_reporter_44_each", is_equal_approx(float(split["reporter_rows"][0]["share_ink"]), 44.0), split["reporter_rows"][0])
	var thirds: Dictionary = WalletVaultEngine.violation_split(100.0, [{"name": "A"}, {"name": "B"}, {"name": "C"}], [{"anon_code": "M", "tier": 1, "weight_permille": 1000}])
	_check(out, "split_floor_third", is_equal_approx(float(thirds["reporter_rows"][0]["share_ink"]), 6.66), thirds["reporter_rows"][0])
	_check(out, "split_floor_remainder_002", is_equal_approx(float(thirds.get("remainder_ink", 0.0)), 0.02), thirds.get("remainder_ink"))
	_check(out, "split_floor_balanced", bool(thirds.get("balanced", false)) and is_equal_approx(float(thirds.get("allocated_ink", 0.0)) + float(thirds.get("remainder_ink", 0.0)), 100.0))
	_check(out, "split_reconciliation_id", str(split.get("reconciliation_id", "")).begins_with("RCN-"), split.get("reconciliation_id"))


func _check_chapter_split(out: Dictionary) -> void:
	var wallet := _wallet()
	var base: Dictionary = wallet.chapter_revenue_amounts(100.0, {"translator_pct": 30.0, "platform_pct": 10.0})
	_check(out, "chapter_split_100_30_60",
		is_equal_approx(float(base.get("platform_ink", 0.0)), 10.0)
		and is_equal_approx(float(base.get("translator_ink", 0.0)), 30.0)
		and is_equal_approx(float(base.get("author_ink", 0.0)), 60.0), base)
	var odd: Dictionary = wallet.chapter_revenue_amounts(33.33, {"translator_pct": 33.0, "platform_pct": 10.0})
	_check(out, "chapter_split_round_floor",
		is_equal_approx(float(odd.get("platform_ink", 0.0)), 3.33)
		and is_equal_approx(float(odd.get("translator_ink", 0.0)), 10.99)
		and is_equal_approx(float(odd.get("author_ink", 0.0)), 19.01), odd)
	_check(out, "chapter_split_keeps_total",
		is_equal_approx(float(odd.get("platform_ink", 0.0)) + float(odd.get("translator_ink", 0.0)) + float(odd.get("author_ink", 0.0)), 33.33), odd)
	var original := {"edition_code": "vi"}
	var original_split: Dictionary = wallet.chapter_revenue_split(original)
	_check(out, "chapter_split_original_ready",
		wallet.chapter_split_ready(original) and is_equal_approx(float(original_split.get("author_pct", 0.0)), 90.0), original_split)
	var translated := {"story_id": "story_x", "edition_code": "en", "id": "ch_x_1", "price": 10}
	var stub := ChapterStoreStub.new()
	wallet.initialize(stub)
	wallet.available_leaf = 500.0
	_check(out, "chapter_split_unset_when_no_job", not wallet.chapter_split_ready(translated))
	var blocked: Dictionary = wallet.unlock_chapter_leaf(translated, 10.0)
	_check(out, "chapter_unlock_blocked_without_split",
		not bool(blocked.get("ok", true)) and str(blocked.get("code", "")) == "split_unset", blocked)
	stub.hiring_rows = [{"story_id": "story_x", "code": "en", "translator_pct": 35.0, "author_pct": 55.0, "platform_pct": 10.0}]
	var ready_split: Dictionary = wallet.chapter_revenue_split(translated)
	_check(out, "chapter_split_from_job_35",
		wallet.chapter_split_ready(translated)
		and is_equal_approx(float(ready_split.get("translator_pct", 0.0)), 35.0)
		and is_equal_approx(float(ready_split.get("author_pct", 0.0)), 55.0), ready_split)


func _check_review_pool_math(out: Dictionary) -> void:
	var trusts := {"r1": 92, "r2": 74, "r3": 74}
	var votes: Array = []
	for reviewer_id in ["r1", "r2", "r3"]:
		votes.append({
			"reviewer_id": reviewer_id,
			"fidelity": 4.0, "naturalness": 4.0, "voice": 4.0, "no_machine": 4.0,
			"decision": "Đạt",
			"comment": "Bản dịch sát nghĩa, giữ đúng giọng kể và xưng hô của nguyên tác.",
			"cooperated": true, "authenticated": true, "trust_score": int(trusts[reviewer_id]), "careless_flags": 0
		})
	var report: Dictionary = ReviewSettlementEngine.settle(votes, ["r1", "r2", "r3"], 200.0)
	_check(out, "review_pool_200_plus_2n", is_equal_approx(float(report.get("pool_leaf", 0.0)), 206.0), report.get("pool_leaf"))
	# r1 Tầng 2 (1500‰), r2/r3 Tầng 1 (1000‰) · tổng 3500‰ · 20.600 cent:
	# r1 floor(20600*1500/3500)=8.828 · r2/r3 floor(20600*1000/3500)=5.885 · dư 2 cent.
	_check(out, "review_weighted_split", bool(report.get("weighted_split", false)) and int(report.get("weight_total_permille", 0)) == 3500, report)
	_check(out, "review_remainder_002", is_equal_approx(float(report.get("remainder_ink", 0.0)), 0.02), report.get("remainder_ink"))
	_check(out, "review_balanced", bool(report.get("balanced", false)) and int(report.get("k_valid", 0)) == 3)
	var outcomes: Dictionary = report.get("outcomes", {})
	_check(out, "review_reward_tier2_8828", is_equal_approx(float((outcomes.get("r1", {}) as Dictionary).get("reward_leaf", 0.0)), 88.28), outcomes.get("r1"))
	_check(out, "review_reward_tier1_5885", is_equal_approx(float((outcomes.get("r2", {}) as Dictionary).get("reward_leaf", 0.0)), 58.85), outcomes.get("r2"))
	_check(out, "review_outcome_tier_tagged", int((outcomes.get("r1", {}) as Dictionary).get("tier", 0)) == 2 and int((outcomes.get("r2", {}) as Dictionary).get("tier", 0)) == 1, outcomes)
	_check(out, "review_criteria_exposed", (report.get("criteria", []) as Array).size() == TYPES.REVIEW_CRITERIA.size())
	var lazy: Dictionary = ReviewSettlementEngine.settle([{
		"reviewer_id": "r9", "fidelity": 4.0, "naturalness": 4.0, "voice": 4.0, "no_machine": 4.0,
		"decision": "Đạt", "comment": "ok", "cooperated": true, "authenticated": true,
		"trust_score": 90, "careless_flags": 0
	}], ["r9"], 200.0)
	_check(out, "review_short_comment_rejected", int(lazy.get("k_valid", 9)) == 0 and is_equal_approx(float((lazy.get("outcomes", {}) as Dictionary).get("r9", {}).get("reward_leaf", 9.0)), 0.0), lazy.get("outcomes"))
	_check(out, "review_all_invalid_remainder_202", is_equal_approx(float(lazy.get("remainder_ink", 0.0)), 202.0), lazy.get("remainder_ink"))


func _check_review_tier(out: Dictionary) -> void:
	_check(out, "tier_low_is_one", TYPES.review_tier(0) == 1 and TYPES.review_tier(89) == 1, TYPES.review_tier(89))
	_check(out, "tier_high_is_two", TYPES.review_tier(90) == 2 and TYPES.review_tier(100) == 2, TYPES.review_tier(90))
	_check(out, "tier_labels_differ", TYPES.review_tier_label(50) != TYPES.review_tier_label(95), TYPES.review_tier_label(95))
	_check(out, "tier_label_tier_two", TYPES.review_tier_label(95).begins_with("Tầng 2"), TYPES.review_tier_label(95))
	_check(out, "tier_four_criteria", TYPES.REVIEW_CRITERIA.size() == 4)


func _check_tie_break(out: Dictionary) -> void:
	var high_tier_tie: Array = [
		{"tier": 3, "verdict": ReportCenterTypes.VERDICT_VIOLATION},
		{"tier": 3, "verdict": ReportCenterTypes.VERDICT_VIOLATION},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN}
	]
	var tie: Dictionary = ReportCenterEngine.tie_break(high_tier_tie)
	_check(out, "tie_detected", bool(tie.get("tie", false)), tie)
	_check(out, "tie_needs_independent_review", str(tie.get("verdict", "")) == ReportCenterTypes.VERDICT_INCONCLUSIVE and str(tie.get("resolution", "")) == "independent_review", tie)
	var flat_tie: Array = [
		{"tier": 2, "verdict": ReportCenterTypes.VERDICT_VIOLATION},
		{"tier": 2, "verdict": ReportCenterTypes.VERDICT_CLEAN}
	]
	var flat: Dictionary = ReportCenterEngine.tie_break(flat_tie)
	_check(out, "tie_top_tier_draw_inconclusive", str(flat.get("resolution", "")) == "independent_review" and str(flat.get("verdict", "")) == ReportCenterTypes.VERDICT_INCONCLUSIVE, flat)
	var summary: Dictionary = ReportCenterEngine.consensus(high_tier_tie)
	_check(out, "tie_consensus_not_met", bool(summary.get("tie", false)) and not bool(summary.get("met", true)), summary)
	_check(out, "tie_never_meets_threshold", ReportCenterEngine.threshold_verdict(high_tier_tie) == ReportCenterTypes.VERDICT_INCONCLUSIVE)
	var clean_consensus := [
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_CLEAN},
		{"tier": 1, "verdict": ReportCenterTypes.VERDICT_VIOLATION}
	]
	_check(out, "clean_side_can_reach_90", ReportCenterEngine.threshold_verdict(clean_consensus) == ReportCenterTypes.VERDICT_CLEAN)
	clean_consensus[8]["verdict"] = ReportCenterTypes.VERDICT_VIOLATION
	_check(out, "eighty_percent_stays_inconclusive", ReportCenterEngine.threshold_verdict(clean_consensus) == ReportCenterTypes.VERDICT_INCONCLUSIVE)
	var open_tick: Dictionary = ReportCenterEngine.funnel_tick(10, 0, 1000, 900, false)
	_check(out, "tie_waits_for_extension", str(open_tick.get("action", "")) == "waiting", open_tick)
	var expired_tick: Dictionary = ReportCenterEngine.funnel_tick(10, 1, 900, 1000, false)
	_check(out, "tie_closes_after_extension", str(expired_tick.get("action", "")) == "close", expired_tick)


func _check_partial_reader_refund(out: Dictionary) -> void:
	var wallet := _wallet()
	wallet.penalty_fund_leaf = 10.0
	wallet.record_unlock_purchase({"id": "s1", "title": "Truyện thử"}, {"id": "c1"}, "Chương 1", 10.0)
	wallet.record_unlock_purchase({"id": "s1", "title": "Truyện thử"}, {"id": "c2"}, "Chương 2", 20.0)
	var fund_before := wallet.penalty_fund_total()
	var result: Dictionary = wallet.refund_story_purchases("s1", "Truyện thử", "case_x", "author_u", "Tác giả")
	var paid := float(result.get("refund_total_ink", 0.0))
	var pending := float(result.get("pending_total_ink", 0.0))
	_check(out, "reader_refund_partial_paid", is_equal_approx(paid, 9.99), paid)
	_check(out, "reader_refund_partial_pending", is_equal_approx(pending, 20.01), pending)
	_check(out, "reader_refund_no_mint", is_equal_approx(wallet.available_leaf, paid) and is_equal_approx(fund_before - wallet.penalty_fund_total(), paid), "available=%s" % wallet.available_leaf)
	_check(out, "reader_refund_conserves_30", is_equal_approx(paid + pending, 30.0))
	_check(out, "reader_refund_pending_total", is_equal_approx(wallet.pending_reader_refund_total(), 20.01))
	_check(out, "reader_refund_debt_booked", is_equal_approx(wallet.recovery_debt_for("author_u"), 20.01))
	_check(out, "reader_refund_remainder_row", _has_ledger(wallet, "reconciliation_remainder"))
	wallet._fund_penalty(10.0, "Thu hồi thử", "case_x", "test")
	var second: Dictionary = wallet.settle_pending_reader_refunds()
	var paid_second := float(second.get("paid_ink", 0.0))
	_check(out, "reader_refund_auto_pays", paid_second > 0.0 and wallet.pending_reader_refund_total() < 20.01, second)
	_check(out, "reader_refund_second_conserves", is_equal_approx(paid_second + wallet.pending_reader_refund_total(), 20.01), "paid=%s pending=%s" % [paid_second, wallet.pending_reader_refund_total()])


func _check_recovery_sources(out: Dictionary) -> void:
	var wallet := _wallet()
	wallet.available_leaf = 50.0
	wallet.author_revenue_locks = [{"id": "ARL-1", "story_id": "s2", "amount_ink": 40.0, "status": "locked", "unlock_at": 0}]
	wallet.author_revenue_locked_leaf = 40.0
	var result: Dictionary = wallet.recover_violator_ink("s2", "case_y", "Truyện", 120.0, "author_u", "Tác giả")
	_check(out, "recover_available_then_locked", is_equal_approx(float(result.get("recovered_ink", 0.0)), 90.0), result)
	_check(out, "recover_shortfall_to_debt", is_equal_approx(float(result.get("shortfall_ink", 0.0)), 30.0), result.get("shortfall_ink"))
	_check(out, "recover_available_drained", is_equal_approx(wallet.available_leaf, 0.0), wallet.available_leaf)
	_check(out, "recover_locked_clawed", is_equal_approx(wallet.author_revenue_locked_leaf, 0.0) and str(wallet.author_revenue_locks[0].get("status", "")) == "clawed_back")
	_check(out, "recover_funds_penalty", is_equal_approx(wallet.penalty_fund_total(), 90.0), wallet.penalty_fund_total())
	_check(out, "recover_debt_recorded", is_equal_approx(wallet.recovery_debt_for("author_u"), 30.0))
	var sources: Array = result.get("sources", [])
	_check(out, "recover_source_order", sources.size() == 3 and str(sources[0].get("source", "")) == "available" and str(sources[1].get("source", "")) == "locked_revenue" and str(sources[2].get("source", "")) == "recovery_debt", sources)


func _check_invite_commission(out: Dictionary) -> void:
	var wallet := _wallet()
	var stub := InviteStoreStub.new()
	var invite := InviteState.new()
	invite.persist_enabled = false
	invite.initialize(stub, wallet)
	wallet.initialize(stub)
	wallet.invite_state = invite
	var inviter_wallet := _wallet()
	invite.wallet_resolver = func(uid: String) -> Variant:
		return inviter_wallet if uid == "inviter_x" else null
	wallet.available_leaf = 0.0
	wallet.unlock_purchases = []
	wallet.ledger = []
	wallet.penalty_fund_leaf = 0.0

	var with_invite: Dictionary = wallet.chapter_revenue_amounts(100.0, {"translator_pct": 30.0, "platform_pct": 10.0}, true)
	_check(out, "invite_split_100",
		is_equal_approx(float(with_invite.get("author_ink", 0.0)), 60.0)
		and is_equal_approx(float(with_invite.get("translator_ink", 0.0)), 30.0)
		and is_equal_approx(float(with_invite.get("inviter_ink", 0.0)), 1.0)
		and is_equal_approx(float(with_invite.get("platform_ink", 0.0)), 9.0), with_invite)
	var odd_invite: Dictionary = wallet.chapter_revenue_amounts(33.33, {"translator_pct": 33.0, "platform_pct": 10.0}, true)
	_check(out, "invite_split_floor",
		is_equal_approx(float(odd_invite.get("inviter_ink", 0.0)), 0.33)
		and is_equal_approx(float(odd_invite.get("platform_ink", 0.0)), 3.0)
		and is_equal_approx(float(odd_invite.get("translator_ink", 0.0)), 10.99)
		and is_equal_approx(float(odd_invite.get("author_ink", 0.0)), 19.01), odd_invite)
	_check(out, "invite_split_keeps_total",
		is_equal_approx(float(odd_invite.get("inviter_ink", 0.0)) + float(odd_invite.get("platform_ink", 0.0)) + float(odd_invite.get("translator_ink", 0.0)) + float(odd_invite.get("author_ink", 0.0)), 33.33), odd_invite)

	invite.register_code("InkT3t", "inviter_x")
	var self_link: Dictionary = invite.link("inviter_x", "InkT3t")
	_check(out, "invite_blocks_self", not bool(self_link.get("ok", true)) and str(self_link.get("code", "")) == "self_invite", self_link)
	var first_link: Dictionary = invite.link("buyer_x", "InkT3t")
	_check(out, "invite_link_normalizes", bool(first_link.get("ok", false)) and invite.inviter_for("buyer_x") == "inviter_x", first_link)
	var second_link: Dictionary = invite.link("buyer_x", "Rd3rX9")
	_check(out, "invite_single_link_only", not bool(second_link.get("ok", true)) and str(second_link.get("code", "")) == "already_linked", second_link)
	var unknown_link: Dictionary = invite.link("fresh_account", "N0peXq")
	_check(out, "invite_rejects_unknown_code", not bool(unknown_link.get("ok", true)) and str(unknown_link.get("code", "")) == "not_found", unknown_link)

	wallet.available_leaf = 100.0
	var chapter := {"id": "ch1", "story_id": "s_inv", "index": 1, "title": "Mở đầu", "edition_code": "vi", "price": 100.0}
	var unlock: Dictionary = wallet.unlock_chapter_leaf(chapter, 100.0)
	_check(out, "invite_unlock_ok", bool(unlock.get("ok", false)), unlock)
	_check(out, "invite_platform_keeps_9", is_equal_approx(stub.platform_revenue_ink, 9.0), stub.platform_revenue_ink)
	_check(out, "invite_purchase_records_inviter",
		not wallet.unlock_purchases.is_empty()
		and str(wallet.unlock_purchases[0].get("inviter_account_id", "")) == "inviter_x"
		and is_equal_approx(float(wallet.unlock_purchases[0].get("inviter_ink", 0.0)), 1.0), wallet.unlock_purchases)
	_check(out, "invite_commission_pending",
		invite.commissions.size() == 1
		and str(invite.commissions[0].get("status", "")) == InviteState.STATUS_PENDING
		and is_equal_approx(float(invite.commissions[0].get("commission_ink", 0.0)), 1.0)
		and int(invite.commissions[0].get("release_at", 0)) >= int(invite.commissions[0].get("created_at", 0)) + InviteState.LOCK_SECONDS, invite.commissions)
	var purchase_id := str(wallet.unlock_purchases[0].get("id", ""))
	var created_at := int(invite.commissions[0].get("created_at", 0))

	var commissions_before_tip := invite.commissions.size()
	wallet.available_leaf = 100.0
	wallet.tip_content({"id": "s_inv", "title": "Truyện Mã Mời"}, "author", "Tác giả Khác", 10.0)
	_check(out, "invite_no_commission_on_tip", invite.commissions.size() == commissions_before_tip)

	var early: Dictionary = invite.release_due(created_at + 10)
	_check(out, "invite_no_early_release", int(early.get("changed_count", 0)) == 0, early)
	var wallet_before_release := wallet.available_leaf
	var due: Dictionary = invite.release_due(created_at + (InviteState.LOCK_DAYS + 1) * 86400)
	_check(out, "invite_release_marks_available",
		int(due.get("changed_count", 0)) == 1
		and str(invite.commissions[0].get("status", "")) == InviteState.STATUS_AVAILABLE, due)
	_check(out, "invite_other_account_not_in_local_wallet", is_equal_approx(wallet.available_leaf, wallet_before_release))
	var inviter_summary: Dictionary = invite.summary("inviter_x")
	_check(out, "invite_summary_totals",
		int(inviter_summary.get("valid_invitees", 0)) == 1
		and is_equal_approx(float(inviter_summary.get("available_ink", 0.0)), 1.0)
		and (inviter_summary.get("rows", []) as Array).size() == 1, inviter_summary)

	var claw: Dictionary = invite.clawback_purchases([purchase_id], "case_invite", "Truyện Mã Mời")
	_check(out, "invite_clawback_available_other",
		int(claw.get("clawed_count", 0)) == 1
		and is_equal_approx(float(claw.get("external_ink", 0.0)), 1.0)
		and str(invite.commissions[0].get("status", "")) == InviteState.STATUS_CLAWED, claw)

	# Người mời chính là tài khoản đang đăng nhập: giải phóng cộng vào ví, thu hồi
	# thì khấu trừ ví (thiếu ghi nợ đối soát).
	invite.register_code("BuY3rx", "buyer_x")
	var local_link: Dictionary = invite.link("buyer_y", "BuY3rx")
	_check(out, "invite_second_invitee_links", bool(local_link.get("ok", false)), local_link)
	wallet.available_leaf = 0.0
	wallet.recovery_debts = []
	invite.record_purchase("buyer_y", {"id": "s2", "title": "Truyện Hai"}, {"id": "c2", "index": 2}, "UP-C2", 100.0)
	var local_due: Dictionary = invite.release_due(created_at + (InviteState.LOCK_DAYS + 2) * 86400)
	_check(out, "invite_release_credits_local_wallet",
		is_equal_approx(float(local_due.get("released_ink", 0.0)), 1.0)
		and is_equal_approx(wallet.available_leaf, 1.0), local_due)
	wallet.available_leaf = 0.0
	var local_claw: Dictionary = invite.clawback_purchases(["UP-C2"], "case_invite_2", "Truyện Hai")
	_check(out, "invite_clawback_book_debt_when_broke",
		is_equal_approx(float(local_claw.get("debt_ink", 0.0)), 1.0)
		and is_equal_approx(wallet.recovery_debt_for("buyer_x"), 1.0), local_claw)

	# Tích hợp: hoàn tiền 100% tác phẩm vi phạm đồng thời thu hồi hoa hồng còn giữ.
	var refund_wallet := _wallet()
	var refund_stub := InviteStoreStub.new()
	var refund_invite := InviteState.new()
	refund_invite.persist_enabled = false
	refund_invite.initialize(refund_stub, refund_wallet)
	refund_wallet.initialize(refund_stub)
	refund_wallet.invite_state = refund_invite
	refund_invite.register_code("InkT3t", "inviter_x")
	refund_invite.link("buyer_x", "InkT3t")
	refund_wallet.penalty_fund_leaf = 0.0
	refund_wallet.available_leaf = 100.0
	var refund_chapter := {"id": "ch9", "story_id": "s_refund", "index": 1, "title": "Chương", "edition_code": "vi", "price": 100.0}
	refund_wallet.unlock_chapter_leaf(refund_chapter, 100.0)
	var refund: Dictionary = refund_wallet.refund_story_purchases("s_refund", "Truyện Mã Mời", "case_r", "author_u", "Tác giả")
	_check(out, "invite_refund_claws_commission",
		int(refund.get("invite_clawed_count", 0)) == 1
		and str(refund_invite.commissions[0].get("status", "")) == InviteState.STATUS_CLAWED, refund)
	_check(out, "invite_refund_pool_returns_to_reader",
		is_equal_approx(float(refund.get("refund_total_ink", 0.0)), 1.0)
		and is_equal_approx(refund_wallet.available_leaf, 1.0), refund)
	_check(out, "invite_refund_pending_conserves",
		is_equal_approx(float(refund.get("refund_total_ink", 0.0)) + float(refund.get("pending_total_ink", 0.0)), 100.0), refund)


func _check_author_wallet_transfer(out: Dictionary) -> void:
	var store := InMemoryRevenueStore.new()
	store.simulation_mode = true
	store.current_account_id = "sim_reader"
	store.creator_author = "Reader"
	store.simulation_account_names = {"sim_reader": "Reader", "sim_author": "Author"}
	store.stories = [{"id": "story_author", "title": "Truyện của tác giả", "author": "Author Pen Name", "author_account_id": "sim_author"}]
	store.unlocks = {}

	var reader_wallet := _wallet()
	reader_wallet.simulation_user_id = "sim_reader"
	reader_wallet.initialize(store)
	reader_wallet.available_leaf = 10.0
	var author_wallet := _wallet()
	author_wallet.simulation_user_id = "sim_author"
	author_wallet.initialize(store)

	reader_wallet.author_wallet_resolver = Callable(self, "_test_author_wallet_for").bind(author_wallet)

	var chapter := {"id": "chapter_author", "story_id": "story_author", "index": 1, "title": "Chương 1", "edition_code": "vi", "price": 10.0}
	var result: Dictionary = reader_wallet.unlock_chapter_leaf(chapter, 10.0)
	var author_stats: Dictionary = store.creator_stats("Author Pen Name")
	_check(out, "author_unlock_succeeds", bool(result.get("ok", false)), result)
	_check(out, "author_wallet_receives_locked_share",
		is_equal_approx(author_wallet.author_revenue_locked_total(), 9.0)
		and author_wallet.author_revenue_locks.size() == 1
		and int(author_wallet.author_revenue_locks[0].get("unlock_at", 0)) - int(author_wallet.author_revenue_locks[0].get("locked_at", 0)) == WalletState.AUTHOR_REVENUE_LOCK_DAYS * 86400,
		author_wallet.author_revenue_locks)
	var author_ledger_entry: Dictionary = author_wallet.ledger[0]
	var author_ledger_impact: Dictionary = INK_LEDGER.impact(author_ledger_entry)
	_check(out, "author_revenue_history_amount",
		is_equal_approx(float(author_ledger_entry.get("amount_ink", 0.0)), 9.0)
		and INK_LEDGER.amount_text(author_ledger_entry) == "+9 INK",
		author_ledger_entry)
	_check(out, "author_revenue_history_locked_impact",
		is_equal_approx(float(author_ledger_impact.get("locked", 0.0)), 9.0),
		author_ledger_impact)
	_check(out, "author_stats_do_not_hold_duplicate_share",
		int(author_stats.get("revenue", 0)) == 9 and int(author_stats.get("holding", 0)) == 0,
		author_stats)
	_check(out, "reader_pays_gross_price",
		is_equal_approx(reader_wallet.available_leaf, 0.0)
		and is_equal_approx(float(store.platform_revenue_ink), 1.0), result)
	var repeated_unlock: Dictionary = reader_wallet.unlock_chapter_leaf(chapter, 10.0)
	_check(out, "author_unlock_replay_does_not_double_credit",
		bool(repeated_unlock.get("ok", false))
		and author_wallet.author_revenue_locks.size() == 1
		and int(author_stats.get("revenue", 0)) == 9
		and is_equal_approx(float(store.platform_revenue_ink), 1.0),
		{"retry": repeated_unlock, "author_wallet": author_wallet.author_revenue_locks, "author_stats": author_stats})


func _check_author_unlock_is_free(out: Dictionary) -> void:
	var store := InMemoryRevenueStore.new()
	store.current_account_id = "sim_author"
	store.creator_author = "Author Pen Name"
	store.stories = [{"id": "owned_story", "title": "Tác phẩm của tôi", "author": "Author Pen Name", "author_account_id": "sim_author"}]
	store.unlocks = {}
	store.platform_revenue_ink = 0.0
	var wallet := _wallet()
	wallet.initialize(store)
	wallet.available_leaf = 50.0
	var chapter := {"id": "owned_chapter", "story_id": "owned_story", "index": 1, "title": "Chương 1", "edition_code": "vi", "price": 10.0}
	var result: Dictionary = wallet.unlock_chapter_leaf(chapter, 10.0)
	_check(out, "author_unlock_no_charge", bool(result.get("ok", false)) and is_equal_approx(wallet.available_leaf, 50.0), result)
	_check(out, "author_unlock_no_purchase_or_revenue",
		store.unlocks.is_empty()
		and wallet.unlock_purchases.is_empty()
		and wallet.author_revenue_locks.is_empty()
		and is_equal_approx(float(store.platform_revenue_ink), 0.0),
		{"unlocks": store.unlocks, "purchases": wallet.unlock_purchases, "author_locks": wallet.author_revenue_locks, "platform": store.platform_revenue_ink})


func _test_author_wallet_for(user_id: String, author_wallet: WalletState) -> Variant:
	return author_wallet if user_id == "sim_author" else null


func _check_plan_fund(out: Dictionary) -> void:
	# Luật quỹ mở rộng: cọc tố cáo sai + cọc kiểm duyệt phiếu sai nhập quỹ
	# trước phép chia 20% / 80%; chỉ phần lẻ làm tròn ở lại quỹ đối soát.
	var entries := [
		{"id": "m1", "anon_code": "C1-A", "tier": 1, "weight_permille": 1000, "stake_ink": 5.0},
		{"id": "m2", "anon_code": "C2-B", "tier": 2, "weight_permille": 1250, "stake_ink": 5.0}
	]
	# VI PHẠM: 1.000 ký quỹ + 100 cọc khiếu nại + 2 tố cáo sai × 20 + 10 phiếu sai × 5 = 1.190
	var bad: Dictionary = ReportCenterEngine.plan(ReportCenterTypes.VERDICT_VIOLATION, true, 3, 2, entries, 50.0)
	_check(out, "fund_violation_total_1190", is_equal_approx(float(bad.get("total_ink", 0.0)), 1190.0), bad.get("total_ink", 0.0))
	_check(out, "fund_violation_pools", is_equal_approx(float(bad.get("reporter_pool_ink", 0.0)), 238.0) and is_equal_approx(float(bad.get("moderator_pool_ink", 0.0)), 952.0), bad)
	_check(out, "fund_violation_forfeits_counted", is_equal_approx(float(bad.get("forfeited_reporter_ink", 0.0)), 40.0) and is_equal_approx(float(bad.get("forfeited_moderator_ink", 0.0)), 50.0), bad)
	_check(out, "fund_violation_reporter_share", is_equal_approx(float(bad.get("reporter_share_ink", 0.0)), 79.33), bad.get("reporter_share_ink", 0.0))
	var bad_shares: Array = bad.get("moderator_shares", [])
	_check(out, "fund_violation_weighted_shares", bad_shares.size() == 2
		and is_equal_approx(float(bad_shares[0].get("share_ink", 0.0)), 423.11)
		and is_equal_approx(float(bad_shares[1].get("share_ink", 0.0)), 528.88), bad_shares)
	_check(out, "fund_violation_only_rounding_left", is_equal_approx(float(bad.get("system_total_ink", -1.0)), float(bad.get("system_remainder_ink", -2.0))) and is_equal_approx(float(bad.get("system_total_ink", 99.0)), 0.02), [bad.get("system_total_ink", 0.0), bad.get("system_remainder_ink", 0.0)])
	_check(out, "fund_violation_conserved", is_equal_approx(
		3.0 * float(bad.get("reporter_share_ink", 0.0)) + float(bad_shares[0].get("share_ink", 0.0)) + float(bad_shares[1].get("share_ink", 0.0)) + float(bad.get("system_total_ink", 0.0)),
		1190.0), bad)
	# SẠCH (khiếu nại thắng): 5 cọc tố cáo × 20 + 10 phiếu sai × 5 = 150 vào bàn chia phiếu đúng
	var clean: Dictionary = ReportCenterEngine.plan(ReportCenterTypes.VERDICT_CLEAN, true, 5, 0, [entries[1]], 50.0)
	_check(out, "fund_clean_pool_150", is_equal_approx(float(clean.get("moderator_pool_ink", 0.0)), 150.0)
		and is_equal_approx(float(clean.get("forfeited_reporter_ink", 0.0)), 100.0)
		and is_equal_approx(float(clean.get("forfeited_moderator_ink", 0.0)), 50.0), clean.get("moderator_pool_ink", 0.0))
	var clean_shares: Array = clean.get("moderator_shares", [])
	_check(out, "fund_clean_all_to_correct_votes", clean_shares.size() == 1
		and is_equal_approx(float(clean_shares[0].get("share_ink", 0.0)), 150.0)
		and is_equal_approx(float(clean.get("system_total_ink", -1.0)), 0.0), clean_shares)
	_check(out, "fund_clean_author_keeps_deposit", bool(clean.get("story_deposit_kept", false)) and is_equal_approx(float(clean.get("appeal_refund_ink", 0.0)), 100.0), clean)


func _has_ledger(wallet: WalletState, type: String) -> bool:
	for entry in wallet.ledger:
		if str(entry.get("type", "")) == type:
			return true
	return false


func _check(out: Dictionary, key: String, condition: bool, detail: Variant = "") -> void:
	checks_run += 1
	if not condition:
		out["failed_" + key] = detail


func _failed_count(out: Dictionary) -> int:
	var count := 0
	for key in out.keys():
		if str(key).begins_with("failed_"):
			count += 1
	return count
