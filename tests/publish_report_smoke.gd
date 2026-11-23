extends RefCounted

## Kiểm thử cơ chế Đăng truyện & Tố cáo trên trạng thái cô lập.
## Không đọc/ghi user:// và không đụng tới dữ liệu thật của người dùng.
## Mọi khóa cọc, hoàn cọc và phân bổ đều chạy trên ví/trạng thái tạm.
## Chạy bằng RunVerification probe_source: load("res://tests/publish_report_smoke.gd").new().run(),
## gọi check(id, passed) cho từng khóa bool rồi finish().


class StubStore extends RefCounted:
	var role := "reader"
	var badge := false
	var reports: Array = []

	func account_role() -> String:
		return role

	func author_badge_active() -> bool:
		return badge

	func activate_story_author_badge() -> Dictionary:
		badge = true
		role = "author"
		return {"ok": true, "message": "Huy hiệu Tác giả đã kích hoạt."}

	func report(story_id: String, reason: String, details: Dictionary = {}) -> void:
		reports.append({
			"story_id": story_id,
			"reason": reason,
			"details": details.duplicate(true)
		})


const NOW := 1764000000


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_publishing(out)
	_check_origin_reporting(out)
	_check_thresholds(out)
	_check_collection_window(out)
	_check_funnel(out)
	_check_final_split(out)
	_check_no_appeal_deadline(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


# ---------------------------------------------------------------- tiện ích

func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed


func _wallet(amount: float) -> WalletState:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = snappedf(amount, 0.01)
	wallet.locked_leaf = 0.0
	wallet.review_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _state(store: StubStore, wallet: WalletState, user_id: String) -> ReportCenterState:
	var state := ReportCenterState.new()
	state.new_for_test(store, wallet, user_id)
	return state


func _valid_source() -> Dictionary:
	return {
		"platform": "Wattpad",
		"url": "https://www.wattpad.com/story/948271-nguoi-giu-den-bien",
		"original_author": "Lam Vũ",
		"rights_status": AuthorPublishTypes.WEB2_RIGHTS_STATUSES[0],
		"transparency_note": "Chỉ đăng lại chương 1–12; chương sau cập nhật theo lịch tác giả gốc."
	}


func _story(story_id: String, origin: String, source: Dictionary = {}) -> Dictionary:
	return {
		"id": story_id,
		"slug": story_id,
		"title": "Tác phẩm kiểm thử %s" % story_id,
		"author": "Hạ Vũ",
		"origin": origin,
		"web2_source": source.duplicate(true)
	}


func _draft(origin: String, source: Dictionary) -> Dictionary:
	return {
		"title": "Người Giữ Đèn Biển",
		"synopsis": "Một người gác đèn ở lại mỏm đá sau khi con tàu cuối cùng rời bến, giữ ngọn đèn như giữ một lời hứa chưa thành và chờ đợi điều không ai còn nhớ.",
		"primary_genre": "Văn học",
		"rights_confirmed": true,
		"origin": origin,
		"web2_source": source.duplicate(true),
		"web2_code": ""
	}


func _publish(store: StubStore, wallet: WalletState, story: Dictionary, origin: String, source: Dictionary) -> Dictionary:
	var proof := AuthorPublishEngine.proof_payload_from_source(origin, source, "")
	var publisher := AuthorPublishState.new(wallet, store, null)
	var result := publisher.publish_story(story, proof, NOW)
	return {"result": result, "publisher": publisher, "escrow": publisher.escrow_for(str(story.get("id", "")))}


func _submit_five(state: ReportCenterState, story: Dictionary, reason: String) -> Array:
	var results: Array = []
	for index in 5:
		var previous_user := state.current_user_id
		state.current_user_id = "reader_demo" if index == 0 else "sim_reader_%02d" % index
		results.append(state.submit_report(
			story,
			reason,
			"Bằng chứng độc lập số %d: đoạn văn trùng khớp với bản gốc và có mốc thời gian đăng rõ ràng." % index,
			"Cả bộ truyện",
			"story",
			"Độc giả kiểm thử %d" % index
		))
		state.current_user_id = previous_user
	return results


# ---------------------------------------------------------------- 1. đăng truyện

func _check_publishing(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(5000.0)
	var source := _valid_source()

	_check(out, "publish_original_valid", AuthorPublishEngine.validate_publish(_draft(AuthorPublishTypes.ORIGINAL_CREATION, {}), 5000.0, false) == "")
	_check(out, "publish_web2_missing_source_blocked", not AuthorPublishEngine.validate_publish(_draft(AuthorPublishTypes.WEB2_SOURCE, {}), 5000.0, false).is_empty())
	_check(out, "publish_web2_valid", AuthorPublishEngine.validate_publish(_draft(AuthorPublishTypes.WEB2_SOURCE, source), 5000.0, false) == "")
	var bad_url := source.duplicate(true)
	bad_url["url"] = "http://wattpad.com/abc"
	_check(out, "web2_bad_url_blocked", not StoryOriginEngine.validate_source(bad_url).is_empty())
	var bad_author := source.duplicate(true)
	bad_author["original_author"] = ""
	_check(out, "web2_missing_author_blocked", not StoryOriginEngine.validate_source(bad_author).is_empty())
	_check(out, "web2_valid_source", StoryOriginEngine.validate_source(source) == "")

	var original_story := _story("story_ut_original", AuthorPublishTypes.ORIGINAL_CREATION)
	var published := _publish(store, wallet, original_story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	var publish_ok := bool(published["result"].get("ok", false))
	_check(out, "publish_original_ok", publish_ok, published["result"].get("message", ""))
	_check(out, "publish_lock_exact_1000", is_equal_approx(wallet.available_leaf, 4000.0) and is_equal_approx(wallet.story_escrow_locked_leaf, 1000.0), "available=%s locked=%s" % [wallet.available_leaf, wallet.story_escrow_locked_leaf])
	_check(out, "publish_badge_activated", store.badge and store.role == "author")
	var escrow: Dictionary = published["escrow"]
	_check(out, "publish_escrow_90d", not escrow.is_empty() and int(escrow.get("refund_due_at", 0)) - int(escrow.get("started_at", 0)) == AuthorPublishTypes.STORY_DEPOSIT_SECONDS)

	var publisher: AuthorPublishState = published["publisher"]
	var refunded := publisher.process_refunds(NOW + AuthorPublishTypes.STORY_DEPOSIT_SECONDS)
	_check(out, "refund_after_90d", refunded.has("story_ut_original"))
	_check(out, "refund_restores_1000", is_equal_approx(wallet.available_leaf, 5000.0) and is_equal_approx(wallet.story_escrow_locked_leaf, 0.0))
	_check(out, "refund_marks_escrow", str(publisher.escrow_for("story_ut_original").get("status", "")) == AuthorPublishTypes.STATUS_REFUNDED)

	var web2_story := _story("story_ut_web2_publish", AuthorPublishTypes.WEB2_SOURCE, source)
	var published_web2 := _publish(store, wallet, web2_story, AuthorPublishTypes.WEB2_SOURCE, source)
	var web2_ok := bool(published_web2["result"].get("ok", false))
	var web2_escrow: Dictionary = published_web2["escrow"]
	_check(out, "publish_web2_ok", web2_ok, published_web2["result"].get("message", ""))
	_check(out, "publish_web2_keeps_source", str(web2_escrow.get("origin", "")) == AuthorPublishTypes.WEB2_SOURCE and str((web2_escrow.get("web2_source", {}) as Dictionary).get("platform", "")) == "Wattpad")
	_check(out, "publish_web2_second_lock", is_equal_approx(wallet.available_leaf, 4000.0))

	var notice_low: Dictionary = publisher.report_notice("story_ut_web2_publish", 899)
	var notice_ok: Dictionary = publisher.report_notice("story_ut_web2_publish", 900)
	_check(out, "notice_requires_90pct", not bool(notice_low.get("ok", true)) and bool(notice_ok.get("ok", false)))
	var no_appeal: Dictionary = publisher.forfeit_without_appeal("story_ut_web2_publish")
	var plan: Dictionary = no_appeal.get("settlement", {})
	_check(out, "no_appeal_forfeit_1000", is_equal_approx(float(plan.get("total_ink", 0.0)), 1000.0) and is_equal_approx(float(plan.get("reporter_pool_ink", 0.0)), 200.0) and is_equal_approx(float(plan.get("moderator_pool_ink", 0.0)), 800.0), plan)
	_check(out, "no_appeal_escrow_forfeited", str(publisher.escrow_for("story_ut_web2_publish").get("status", "")) == AuthorPublishTypes.STATUS_FORFEITED and is_equal_approx(wallet.available_leaf, 4000.0))

	var author_state := _state(store, wallet, "author_havu")
	_check(out, "badge_blocks_moderation", author_state.has_author_badge() and not author_state.can_moderate())
	_check(out, "badge_lock_reason_visible", author_state.badge_lock_reason().contains("Tác giả"))


# ---------------------------------------------------------------- 2. tố cáo theo nguồn

func _check_origin_reporting(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(1000.0)
	var state := _state(store, wallet, "reader_demo")
	var original_story := _story("story_ut_report_original", AuthorPublishTypes.ORIGINAL_CREATION)
	var web2_story := _story("story_ut_report_web2", AuthorPublishTypes.WEB2_SOURCE, _valid_source())
	var source := _valid_source()

	_check(out, "origin_original_reasons_exact", StoryOriginEngine.reasons_for_origin(AuthorPublishTypes.ORIGINAL_CREATION) == [StoryOriginEngine.REASON_CONTENT_POLICY, StoryOriginEngine.REASON_COPYRIGHT])
	_check(out, "origin_web2_reasons_exact", StoryOriginEngine.reasons_for_origin(AuthorPublishTypes.WEB2_SOURCE) == [StoryOriginEngine.REASON_CONTENT_POLICY, StoryOriginEngine.REASON_FAKE_SOURCE])
	_check(out, "web2_copyright_reason_locked", not StoryOriginEngine.reason_allowed(AuthorPublishTypes.WEB2_SOURCE, StoryOriginEngine.REASON_COPYRIGHT))
	_check(out, "web2_copyright_message_exact", StoryOriginEngine.blocked_reason_text(AuthorPublishTypes.WEB2_SOURCE, StoryOriginEngine.REASON_COPYRIGHT) == StoryOriginEngine.WEB2_BLOCKED_COPYRIGHT_TEXT)
	_check(out, "fake_source_locked_for_original", not StoryOriginEngine.reason_allowed(AuthorPublishTypes.ORIGINAL_CREATION, StoryOriginEngine.REASON_FAKE_SOURCE))
	_check(out, "web2_source_rows_public", StoryOriginEngine.source_rows(source).size() == 5)

	var original_report: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_COPYRIGHT, "Truyện sao chép nguyên văn 12 chương từ bản đăng năm 2019 trên nền tảng khác.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "original_copyright_submit_ok", bool(original_report.get("ok", false)), original_report.get("message", ""))
	var original_case := state.get_case(str(original_report.get("case", {}).get("id", "")))
	_check(out, "original_case_origin", str(original_case.get("origin", "")) == AuthorPublishTypes.ORIGINAL_CREATION and str(original_case.get("reason_code", "")) == StoryOriginEngine.REASON_COPYRIGHT)
	_check(out, "report_deposit_20_locked", is_equal_approx(wallet.report_deposit_locked_leaf, 20.0))

	var duplicate: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_COPYRIGHT, "Tôi gửi lại cùng một vụ để kiểm tra chặn trùng.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "duplicate_reporter_blocked", not bool(duplicate.get("ok", true)))

	var blocked: Dictionary = state.submit_report(web2_story, StoryOriginEngine.REASON_COPYRIGHT, "Muốn tố cáo bản quyền thông thường dù nguồn Web2 đã công khai.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "web2_copyright_submit_rejected", not bool(blocked.get("ok", true)) and str(blocked.get("message", "")) == StoryOriginEngine.WEB2_BLOCKED_COPYRIGHT_TEXT)
	_check(out, "web2_blocked_creates_no_case", state.cases.size() == 1)

	var content_report: Dictionary = state.submit_report(web2_story, StoryOriginEngine.REASON_CONTENT_POLICY, "Chương 2 chứa bạo lực chi tiết với động vật nhưng chưa gắn cảnh báo nội dung.", "Chương 2", "chapter", "Độc giả Kiểm thử")
	_check(out, "web2_content_submit_ok", bool(content_report.get("ok", false)), content_report.get("message", ""))
	var content_case := state.get_case(str(content_report.get("case", {}).get("id", "")))
	_check(out, "web2_content_case_has_source", str(content_case.get("origin", "")) == AuthorPublishTypes.WEB2_SOURCE and str((content_case.get("web2_source", {}) as Dictionary).get("platform", "")) == "Wattpad")

	var short_fake: Dictionary = state.submit_report(web2_story, StoryOriginEngine.REASON_FAKE_SOURCE, "Bằng chứng ngắn", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "fake_source_needs_30_chars", not bool(short_fake.get("ok", true)))
	var fake_report: Dictionary = state.submit_report(web2_story, StoryOriginEngine.REASON_FAKE_SOURCE, "Ảnh chụp trang Wattpad cho thấy tác giả gốc là người khác và tài khoản này không có quyền đăng lại.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "fake_source_submit_ok", bool(fake_report.get("ok", false)), fake_report.get("message", ""))
	_check(out, "three_report_deposits_60", is_equal_approx(wallet.available_leaf, 940.0) and is_equal_approx(wallet.report_deposit_locked_leaf, 60.0))


# ---------------------------------------------------------------- 3. ngưỡng

func _check_thresholds(out: Dictionary) -> void:
	var votes_90: Array = []
	for index in 10:
		votes_90.append({"user_id": "v%d" % index, "tier": 1, "weight_permille": 1000, "verdict": ReportCenterTypes.VERDICT_CLEAN if index == 9 else ReportCenterTypes.VERDICT_VIOLATION})
	var gate_90 := ReportCenterEngine.approval(votes_90)
	_check(out, "consensus_90_exact", bool(gate_90.get("met", false)) and int(gate_90.get("ratio_permille", 0)) == 900)

	var votes_80: Array = []
	for index in 10:
		votes_80.append({"user_id": "v%d" % index, "tier": 1, "weight_permille": 1000, "verdict": ReportCenterTypes.VERDICT_CLEAN if index >= 8 else ReportCenterTypes.VERDICT_VIOLATION})
	var gate_80 := ReportCenterEngine.approval(votes_80)
	_check(out, "consensus_80_blocked", not bool(gate_80.get("met", true)) and int(gate_80.get("ratio_permille", 0)) == 800)

	var half := ReportCenterEngine.select_half(["a", "b", "c", "d", "e", "f"], 7)
	var half_again := ReportCenterEngine.select_half(["f", "e", "d", "c", "b", "a"], 7)
	_check(out, "tier1_half_random_stable", half.size() == 3 and half == half_again)
	var single := ReportCenterEngine.funnel_tick(10, 0, NOW, NOW, true)
	var need_more := ReportCenterEngine.funnel_tick(9, 0, NOW, NOW, true)
	_check(out, "funnel_needs_10_votes", str(single.get("action", "")) == "close" and str(need_more.get("action", "")) != "close")


# ---------------------------------------------------------------- 4. cửa sổ 30 ngày

func _check_collection_window(out: Dictionary) -> void:
	var store := StubStore.new()
	var reporter_wallet := _wallet(500.0)
	var state := _state(store, reporter_wallet, "reader_demo")
	var author_wallet := _wallet(3000.0)
	var story := _story("story_ut_expire", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(StubStore.new(), author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})

	for index in 4:
		var previous_user := state.current_user_id
		state.current_user_id = "reader_demo" if index == 0 else "exp_reader_%02d" % index
		var result: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bằng chứng số %d đủ dài để hội đồng đối chiếu đoạn trùng lặp." % index, "Cả bộ truyện", "story", "Độc giả %d" % index)
		if index == 0:
			_check(out, "collect_first_report_ok", bool(result.get("ok", false)), result.get("message", ""))
		state.current_user_id = previous_user

	var case_data: Dictionary = state.cases[0]
	_check(out, "collect_4_of_5", state.reporter_count(case_data) == 4 and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT)
	_check(out, "collect_below_threshold_no_l1", state.case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT)
	case_data["window_started_at"] = NOW - 31 * 86400
	case_data["window_deadline"] = NOW - 1
	state.process_due()
	_check(out, "expire_30d_status", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_DONE)
	var all_refunded := true
	for reporter in case_data.get("reporters", []):
		if not bool(reporter.get("settled", false)) or not bool(reporter.get("refunded", false)):
			all_refunded = false
	_check(out, "expire_30d_all_refunded", all_refunded)
	_check(out, "expire_30d_local_plus_20", is_equal_approx(reporter_wallet.available_leaf, 440.0), "available=%s" % reporter_wallet.available_leaf)
	_check(out, "expire_keeps_story_escrow", str(author_wallet.story_escrows[0].get("status", "")) == AuthorPublishTypes.STATUS_SAFE)


# ---------------------------------------------------------------- 5. phễu 48h

func _check_funnel(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	var author_wallet := _wallet(3000.0)
	var story := _story("story_ut_funnel", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(StubStore.new(), author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	var results := _submit_five(state, story, StoryOriginEngine.REASON_COPYRIGHT)
	var case_id := str(state.cases[0].get("id", ""))
	_check(out, "five_reports_open_l1", results.all(func(row: Dictionary) -> bool: return bool(row.get("ok", false))) and state.case_stage(state.cases[0]) == ReportCenterTypes.STAGE_L1)
	_check(out, "five_reports_lock_100", is_equal_approx(wallet.report_deposit_locked_leaf, 100.0))

	var self_vote := state.place_vote(case_id, ReportCenterTypes.VERDICT_VIOLATION, "Người tố cáo thử tự bỏ phiếu kiểm duyệt.", 5.0, "Độc giả thường")
	_check(out, "reporter_cannot_vote", not bool(self_vote.get("ok", true)) and str(self_vote.get("message", "")).contains("Người tố cáo"))
	var plain_reader := {"id": "reader_clean", "hasAuthorBadge": false, "hasTranslatorBadge": false}
	var author_user := {"id": "reader_clean", "hasAuthorBadge": true, "hasTranslatorBadge": false}
	var translator_user := {"id": "reader_clean", "hasAuthorBadge": false, "hasTranslatorBadge": true}
	_check(out, "reader_eligibility_ok", bool(ReportCenterEngine.can_vote(plain_reader, state.cases[0], []).get("ok", false)))
	_check(out, "author_eligibility_blocked", not bool(ReportCenterEngine.can_vote(author_user, state.cases[0], []).get("ok", true)))
	_check(out, "translator_eligibility_blocked", not bool(ReportCenterEngine.can_vote(translator_user, state.cases[0], []).get("ok", true)))

	var first_tick: Dictionary = state.simulate_funnel_tick(case_id)
	_check(out, "funnel_extends_once", str(first_tick.get("action", "")) == "extend" and int(state.l1_of(state.cases[0]).get("extension_count", 0)) == 1, first_tick.get("message", ""))
	var second_tick: Dictionary = state.simulate_funnel_tick(case_id)
	_check(out, "funnel_dismiss_after_one_extension", str(second_tick.get("action", "")) == "dismiss" and str(state.cases[0].get("status", "")) == ReportCenterTypes.STATUS_DISMISSED)
	var all_refunded := true
	for reporter in state.cases[0].get("reporters", []):
		if not bool(reporter.get("settled", false)) or not bool(reporter.get("refunded", false)):
			all_refunded = false
	_check(out, "funnel_refunds_reporters", all_refunded and is_equal_approx(wallet.available_leaf, 420.0), "available=%s" % wallet.available_leaf)
	_check(out, "funnel_keeps_story_escrow", str(author_wallet.story_escrows[0].get("status", "")) == AuthorPublishTypes.STATUS_SAFE)


# ---------------------------------------------------------------- 6. khiếu nại & chia 1.100

func _check_final_split(out: Dictionary) -> void:
	var reader_store := StubStore.new()
	var author_store := StubStore.new()
	var author_wallet := _wallet(3000.0)
	var reporter_wallet := _wallet(500.0)
	var state := _state(reader_store, reporter_wallet, "reader_demo")
	var story := _story("story_ut_final", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(author_store, author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})

	var vault := WalletVaultState.new()
	vault.persist_enabled = false
	vault.wallet = author_wallet
	vault.store = author_store
	vault.translation = []
	vault.ledger = []
	var locked: Dictionary = vault.lock_translation_revenue(story, "Dịch giả Kiểm Thử", 30.0, "Chương 1")
	if bool(locked.get("ok", false)):
		vault.translation[0]["readers"] = [
			{"name": "Độc giả A", "paid_ink": 10.0},
			{"name": "Độc giả B", "paid_ink": 20.0}
		]
	author_wallet.wallet_vault = vault

	_submit_five(state, story, StoryOriginEngine.REASON_COPYRIGHT)
	var case_data: Dictionary = state.cases[0]
	var case_id := str(case_data.get("id", ""))
	_check(out, "appeal_flow_reaches_l1", state.case_stage(case_data) == ReportCenterTypes.STAGE_L1)
	var available_before_consensus := author_wallet.available_leaf
	state.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	_check(out, "l1_90_sends_to_author_no_split", state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and is_equal_approx(author_wallet.available_leaf, available_before_consensus))
	_check(out, "l1_opens_100_appeal", str(state.appeal_of(case_data).get("state", "")) == ReportCenterTypes.APPEAL_OPEN and is_equal_approx(float(state.appeal_of(case_data).get("deposit_ink", 0.0)), 100.0))

	state.current_user_id = "author_havu"
	state.wallet = author_wallet
	var appeal: Dictionary = state.simulate_appeal(case_id)
	_check(out, "appeal_deposit_locked_100", bool(appeal.get("ok", false)) and is_equal_approx(author_wallet.appeal_deposit_locked_leaf, 100.0), appeal.get("message", ""))
	_check(out, "appeal_routes_tier23", str(state.appeal_of(case_data).get("route", "")) == ReportCenterTypes.ROUTE_TIER23 and state.case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW)

	state.simulate_review(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	var final: Dictionary = case_data.get("final", {})
	var plan: Dictionary = final.get("plan", {})
	_check(out, "final_violation", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_VIOLATION and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_DONE)
	_check(out, "final_total_1100", is_equal_approx(float(plan.get("total_ink", 0.0)), 1100.0), plan)
	_check(out, "final_reporter_pool_220", is_equal_approx(float(plan.get("reporter_pool_ink", 0.0)), 220.0))
	_check(out, "final_moderator_pool_880", is_equal_approx(float(plan.get("moderator_pool_ink", 0.0)), 880.0))
	_check(out, "final_reporter_share_44_plus_refund_20", is_equal_approx(float(plan.get("reporter_share_ink", 0.0)), 44.0) and is_equal_approx(float(plan.get("reporter_refund_ink", 0.0)), 20.0))
	var mod_total := float(plan.get("moderator_remainder_ink", 0.0))
	for row in plan.get("moderator_shares", []):
		mod_total += float(row.get("share_ink", 0.0))
	_check(out, "final_moderator_shares_sum_880", is_equal_approx(mod_total, 880.0), "sum=%s" % mod_total)
	_check(out, "final_author_loses_1100", is_equal_approx(author_wallet.available_leaf, 1900.0) and is_equal_approx(author_wallet.story_escrow_locked_leaf, 0.0) and is_equal_approx(author_wallet.appeal_deposit_locked_leaf, 0.0), "available=%s" % author_wallet.available_leaf)

	var forfeit_count := 0
	for row in author_wallet.ledger:
		if str(row.get("type", "")) == "story_escrow_forfeit" and str(row.get("story_id", "")) == "story_ut_final":
			forfeit_count += 1
	_check(out, "story_escrow_forfeited_exactly_once", forfeit_count == 1)

	var applied_entry: Dictionary = vault.translation[0] if not vault.translation.is_empty() else {}
	var option_plan: Dictionary = applied_entry.get("option_a", {})
	_check(out, "option_a_claws_locked_revenue", str(applied_entry.get("status", "")) == WalletVaultTypes.TX_CLAWED)
	_check(out, "option_a_refunds_30", is_equal_approx(float(option_plan.get("refund_total_ink", 0.0)), 30.0) and option_plan.get("rows", []).size() == 2, option_plan)
	_check(out, "option_a_ledger_case", is_equal_approx(float(final.get("story_settlement", {}).get("option_a_refund_ink", 0.0)), 30.0) and int(final.get("story_settlement", {}).get("option_a_entries", 0)) == 1)


# ---------------------------------------------------------------- 7. không khiếu nại

func _check_no_appeal_deadline(out: Dictionary) -> void:
	var author_store := StubStore.new()
	var author_wallet := _wallet(3000.0)
	var reporter_wallet := _wallet(500.0)
	var state := _state(StubStore.new(), reporter_wallet, "reader_demo")
	var story := _story("story_ut_no_appeal", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(author_store, author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	_submit_five(state, story, StoryOriginEngine.REASON_COPYRIGHT)
	var case_data: Dictionary = state.cases[0]
	var case_id := str(case_data.get("id", ""))
	state.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	_check(out, "no_appeal_starts_at_appeal_stage", state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and str(state.appeal_of(case_data).get("state", "")) == ReportCenterTypes.APPEAL_OPEN)

	state.current_user_id = "author_havu"
	state.wallet = author_wallet
	case_data["appeal"]["deadline"] = NOW - 1
	state.process_due()
	var plan: Dictionary = case_data.get("final", {}).get("plan", {})
	_check(out, "no_appeal_finalizes_violation", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_VIOLATION)
	_check(out, "no_appeal_uses_1000_only", not bool(plan.get("with_appeal", true)) and is_equal_approx(float(plan.get("total_ink", 0.0)), 1000.0), plan)
	_check(out, "no_appeal_split_200_800", is_equal_approx(float(plan.get("reporter_pool_ink", 0.0)), 200.0) and is_equal_approx(float(plan.get("moderator_pool_ink", 0.0)), 800.0))
	_check(out, "no_appeal_author_loses_1000", is_equal_approx(author_wallet.available_leaf, 2000.0) and is_equal_approx(author_wallet.story_escrow_locked_leaf, 0.0) and is_equal_approx(author_wallet.appeal_deposit_locked_leaf, 0.0), "available=%s" % author_wallet.available_leaf)
