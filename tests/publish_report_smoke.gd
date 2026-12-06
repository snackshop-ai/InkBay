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
	var works: Dictionary = {}
	var comics: Dictionary = {}

	func story_by_id(story_id: String) -> Dictionary:
		return works.get(story_id, {})

	func comic_by_id(story_id: String) -> Dictionary:
		return comics.get(story_id, {})

	func author_account_id(author_name: String) -> String:
		return "author_havu" if author_name == "Hạ Vũ" else "author_%d" % absi(author_name.hash())

	func account_role() -> String:
		return role

	func author_badge_active() -> bool:
		return badge

	func activate_story_author_badge() -> Dictionary:
		badge = true
		role = "author"
		return {"ok": true, "message": "Huy hiệu Tác giả đã kích hoạt."}

	func report(story_id: String, reason: String, details: Dictionary = {}) -> void:
		var row := {
			"story_id": story_id,
			"reason": reason,
			"at": 0
		}
		for key in details:
			row[key] = details[key]
		reports.append(row)

	func has_author_badge_flag() -> bool:
		return badge or role == "author"

	func has_translator_badge_flag() -> bool:
		return role == "translator"


const NOW := 1764000000


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_publishing(out)
	_check_origin_reporting(out)
	_check_thresholds(out)
	_check_collection_window(out)
	_check_repeat_after_refund(out)
	_check_multi_account_expiry_refund(out)
	_check_stuck_expiry_reconciliation(out)
	_check_funnel(out)
	_check_final_split(out)
	_check_successful_appeal(out)
	_check_clean_archive_and_reentry(out)
	_check_independent_review(out)
	_check_neutral_resolution_and_reentry(out)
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
	# Cổng Trung tâm tố cáo: nạp sẵn 20 kiểm duyệt viên Cấp 1 (vi) để đơn
	# không rơi vào hàng chờ 'chờ mở Trung tâm' trong các kịch bản kế toán.
	_seed_review_pool(state)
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
	(state.store as StubStore).works[str(story.get("id", ""))] = story.duplicate(true)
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


## Nạp sẵn hội đồng: đủ ngưỡng cổng 20 kiểm duyệt viên Cấp 1 + Cấp 2 + Cấp 3
## đúng ngôn ngữ nội dung (vi), để Trung tâm tố cáo mở và luồng khiếu nại có người thật.
func _seed_review_pool(state: ReportCenterState, tier1_count: int = 20, tier2_count: int = 1, tier3_count: int = 1) -> void:
	var rank := ModeratorRankState.new()
	var rows: Array = []
	var tiers := {}
	for index in tier1_count:
		var id1 := "mod_l1_%02d" % (index + 1)
		rows.append({"id": id1, "name": "Cấp 1 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]})
		tiers["sim_" + id1] = 1
	for index in tier2_count:
		var id2 := "mod_l2_%02d" % (index + 1)
		rows.append({"id": id2, "name": "Cấp 2 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]})
		tiers["sim_" + id2] = 2
	for index in tier3_count:
		var id3 := "mod_l3_%02d" % (index + 1)
		rows.append({"id": id3, "name": "Cấp 3 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]})
		tiers["sim_" + id3] = 3
	state.set_simulation_account_roster(rows)
	for user_id in ["reader_demo", "author_havu"]:
		rank.profiles[user_id] = {"user_id": user_id, "tier": 1, "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	for user_id in tiers.keys():
		rank.profiles[user_id] = {"user_id": user_id, "tier": int(tiers[user_id]), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_rank_state(rank)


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
	_check(out, "notice_delegated_to_moderation_center", not bool(notice_low.get("ok", true)) and not bool(notice_ok.get("ok", true)) and str(notice_ok.get("message", "")).contains("Trung tâm kiểm duyệt"), notice_ok.get("message", ""))
	# Tất toán ký quỹ/khiếu nại đã chuyển hẳn sang Trung tâm Tố cáo; AuthorPublishState
	# không còn API tự tịch thu hay tự mở khiếu nại.
	var moved_appeal: Dictionary = publisher.submit_appeal("story_ut_web2_publish", "Lý do thử", "Bằng chứng thử")
	_check(out, "settlement_moved_to_report_center", not publisher.has_method("forfeit_without_appeal") and not bool(moved_appeal.get("ok", true)) and str(moved_appeal.get("message", "")).contains("Trung tâm kiểm duyệt"), moved_appeal.get("message", ""))
	_check(out, "publish_escrow_stays_safe_without_case", str(publisher.escrow_for("story_ut_web2_publish").get("status", "")) == AuthorPublishTypes.STATUS_SAFE and is_equal_approx(wallet.available_leaf, 4000.0))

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
	store.works[str(original_story.get("id", ""))] = original_story.duplicate(true)
	store.works[str(web2_story.get("id", ""))] = web2_story.duplicate(true)
	var source := _valid_source()

	_check(out, "origin_original_reasons_exact", StoryOriginEngine.reasons_for_origin(AuthorPublishTypes.ORIGINAL_CREATION) == [StoryOriginEngine.REASON_CONTENT_POLICY, StoryOriginEngine.REASON_COPYRIGHT, StoryOriginEngine.REASON_OTHER])
	_check(out, "origin_web2_reasons_exact", StoryOriginEngine.reasons_for_origin(AuthorPublishTypes.WEB2_SOURCE) == [StoryOriginEngine.REASON_CONTENT_POLICY, StoryOriginEngine.REASON_FAKE_SOURCE, StoryOriginEngine.REASON_OTHER])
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
	var fake_source_wallet := _wallet(500.0)
	state.set_current_user("reader_fake_source")
	state.wallet = fake_source_wallet
	var fake_report: Dictionary = state.submit_report(web2_story, StoryOriginEngine.REASON_FAKE_SOURCE, "Ảnh chụp trang Wattpad cho thấy tác giả gốc là người khác và tài khoản này không có quyền đăng lại.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	state.set_current_user("reader_demo")
	state.wallet = wallet
	_check(out, "fake_source_submit_ok", bool(fake_report.get("ok", false)), fake_report.get("message", ""))
	_check(out, "three_report_deposits_60", is_equal_approx(wallet.available_leaf + fake_source_wallet.available_leaf, 1440.0) and is_equal_approx(wallet.report_deposit_locked_leaf + fake_source_wallet.report_deposit_locked_leaf, 60.0))

	var other_short: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_OTHER, "Bằng chứng cho lý do khác vẫn cần đủ mười hai ký tự.", "Cả bộ truyện", "story", "Độc giả Kiểm thử", "", "", "Ngắn")
	_check(out, "other_needs_8_char_reason", not bool(other_short.get("ok", true)) and str(other_short.get("message", "")).contains("8 ký tự"), other_short.get("message", ""))
	var same_reporter_other_reason: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_OTHER, "Bằng chứng khác đủ dài để kiểm tra không tách vụ theo nhóm lỗi.", "Cả bộ truyện", "story", "Độc giả Kiểm thử", "", "", "Đăng lại nguyên văn nội dung không có quyền")
	_check(out, "same_reporter_blocked_across_reasons", not bool(same_reporter_other_reason.get("ok", true)) and state.cases.size() == 2, same_reporter_other_reason.get("message", ""))

	var second_wallet := _wallet(500.0)
	state.set_current_user("reader_two")
	state.wallet = second_wallet
	var other_report: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_OTHER, "Bằng chứng cho lý do khác vẫn cần đủ mười hai ký tự.", "Cả bộ truyện", "story", "Độc giả Kiểm thử", "", "", "Đăng lại nguyên văn truyện audio đã xin phép nhưng gắn tên mình")
	state.set_current_user("reader_demo")
	state.wallet = wallet
	_check(out, "other_submit_ok", bool(other_report.get("ok", false)), other_report.get("message", ""))
	var other_case := state.get_case(str(other_report.get("case", {}).get("id", "")))
	_check(out, "other_case_shape", str(other_case.get("id", "")) == str(original_case.get("id", "")) and str(other_case.get("reason_code", "")) == StoryOriginEngine.REASON_COPYRIGHT)
	var third_wallet := _wallet(500.0)
	state.set_current_user("reader_three")
	state.wallet = third_wallet
	var other_again: Dictionary = state.submit_report(original_story, StoryOriginEngine.REASON_OTHER, "Đơn thứ hai cùng vụ với nội dung tự do khác, đủ dài để hội đồng đối chiếu.", "Cả bộ truyện", "story", "Độc giả Hai", "", "", "Mượn bối cảnh fanpage đã có bản quyền")
	state.set_current_user("reader_demo")
	state.wallet = wallet
	_check(out, "other_merges_same_case", bool(other_again.get("ok", false)) and str(other_again.get("case", {}).get("id", "")) == str(other_case.get("id", "")), other_again.get("message", ""))
	var merged := state.get_case(str(other_case.get("id", "")))
	var merged_reporters: Array = merged.get("reporters", [])
	var other_reporter_ok := merged_reporters.size() == 3 \
			and str(merged_reporters[0].get("reason_code", "")) == StoryOriginEngine.REASON_COPYRIGHT \
			and str(merged_reporters[1].get("reason_code", "")) == StoryOriginEngine.REASON_OTHER \
			and str(merged_reporters[1].get("reason_text", "")).begins_with("Đăng lại nguyên văn") \
			and str(merged_reporters[2].get("reason_text", "")).contains("fanpage") \
			and str(merged_reporters[0].get("name", "")) == "Độc giả ẩn danh" \
			and str(merged_reporters[1].get("name", "")) == "Độc giả ẩn danh" \
			and str(merged_reporters[2].get("name", "")) == "Độc giả ẩn danh"
	_check(out, "other_reporters_keep_custom_anonymous", other_reporter_ok)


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
	var ambiguous_state := _state(StubStore.new(), _wallet(500.0), "reader_demo")
	var ambiguous_votes: Array = []
	for index in 8:
		ambiguous_votes.append({
			"user_id": "clean_%d" % index,
			"tier": 1,
			"weight_permille": 1000,
			"verdict": ReportCenterTypes.VERDICT_CLEAN,
			"valid": true
		})
	var ambiguous_case := {
		"id": "case_ambiguous_simulation",
		"stage": ReportCenterTypes.STAGE_L1,
		"status": ReportCenterTypes.STATUS_L1_REVIEW,
		"l1": {"votes": ambiguous_votes, "deadline": NOW}
	}
	ambiguous_state.cases.append(ambiguous_case)
	var ambiguous_result := ambiguous_state.simulate_l1_consensus("case_ambiguous_simulation", ReportCenterTypes.VERDICT_VIOLATION)
	_check(out, "ambiguous_simulation_does_not_claim_clean_verdict",
		str(ambiguous_case.get("stage", "")) == ReportCenterTypes.STAGE_L1
		and str(ambiguous_result.get("message", "")).contains("chưa phía nào đạt 90%")
		and not str(ambiguous_result.get("message", "")).contains("chốt không vi phạm"),
		ambiguous_result.get("message", ""))


# ---------------------------------------------------------------- 4. cửa sổ 30 ngày

func _check_collection_window(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallets := {}
	for index in 4:
		var wallet_id := "reader_demo" if index == 0 else "exp_reader_%02d" % index
		wallets[wallet_id] = _wallet(500.0)
	var reporter_wallet: WalletState = wallets["reader_demo"]
	var state := _state(store, reporter_wallet, "reader_demo")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	var author_wallet := _wallet(3000.0)
	var story := _story("story_ut_expire", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(StubStore.new(), author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	store.works[str(story.get("id", ""))] = story.duplicate(true)

	for index in 4:
		var wallet_id := "reader_demo" if index == 0 else "exp_reader_%02d" % index
		state.set_current_user(wallet_id)
		state.wallet = wallets[wallet_id]
		var result: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bằng chứng số %d đủ dài để hội đồng đối chiếu đoạn trùng lặp." % index, "Cả bộ truyện", "story", "Độc giả %d" % index)
		if index == 0:
			_check(out, "collect_first_report_ok", bool(result.get("ok", false)), result.get("message", ""))

	var case_data: Dictionary = state.cases[0]
	_check(out, "collect_4_of_5", state.reporter_count(case_data) == 4 and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT)
	_check(out, "collect_below_threshold_no_l1", state.case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT)
	case_data["window_started_at"] = NOW - 31 * 86400
	case_data["window_deadline"] = NOW - 1
	state.process_due()
	_check(out, "expire_30d_status", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_DONE)
	var all_refunded := true
	for reporter in case_data.get("reporters", []):
		if not bool(reporter.get("settled", false)) or not bool(reporter.get("refunded", false)) or not bool(reporter.get("wallet_refunded", false)):
			all_refunded = false
	_check(out, "expire_30d_all_refunded", all_refunded)
	_check(out, "expire_30d_local_plus_20", is_equal_approx(reporter_wallet.available_leaf, 500.0) and is_equal_approx(reporter_wallet.report_deposit_locked_leaf, 0.0), "available=%s" % reporter_wallet.available_leaf)
	_check(out, "expire_keeps_story_escrow", str(author_wallet.story_escrows[0].get("status", "")) == AuthorPublishTypes.STATUS_SAFE)


func _check_repeat_after_refund(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	state.now_override = NOW
	var story := _story("story_ut_repeat", AuthorPublishTypes.ORIGINAL_CREATION)
	store.works[str(story.get("id", ""))] = story.duplicate(true)

	var first: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bằng chứng lần một đủ dài để hội đồng đối chiếu đoạn trùng lặp.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "repeat_first_report_ok", bool(first.get("ok", false)), first.get("message", ""))
	var first_case_id := str(first.get("case", {}).get("id", ""))
	_check(out, "repeat_first_locks_20", is_equal_approx(wallet.report_deposit_locked_leaf, 20.0) and is_equal_approx(wallet.available_leaf, 480.0), "available=%s locked=%s" % [wallet.available_leaf, wallet.report_deposit_locked_leaf])

	var duplicate: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Gửi lại khi cọc lần một vẫn đang bị giữ phải bị chặn.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "repeat_blocked_while_locked", not bool(duplicate.get("ok", true)) and str(duplicate.get("message", "")).contains("đang có một lượt tố cáo"), duplicate.get("message", ""))
	_check(out, "repeat_lock_unchanged", is_equal_approx(wallet.report_deposit_locked_leaf, 20.0))

	state.now_override = NOW + 31 * 86400
	state.process_due()
	var expired_case := state.get_case(first_case_id)
	_check(out, "repeat_old_case_expired", str(expired_case.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED and str(expired_case.get("stage", "")) == ReportCenterTypes.STAGE_DONE)
	_check(out, "repeat_refund_restores_wallet", is_equal_approx(wallet.available_leaf, 500.0) and is_equal_approx(wallet.report_deposit_locked_leaf, 0.0), "available=%s locked=%s" % [wallet.available_leaf, wallet.report_deposit_locked_leaf])
	var old_reporters: Array = expired_case.get("reporters", [])
	var old_reporter: Dictionary = old_reporters[0] if not old_reporters.is_empty() else {}
	_check(out, "repeat_refund_marks_reporter", bool(old_reporter.get("settled", false)) and bool(old_reporter.get("refunded", false)) and bool(old_reporter.get("wallet_refunded", false)), old_reporter)

	var second: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bằng chứng lần hai sau khi đã nhận hoàn cọc đủ dài để đối chiếu.", "Cả bộ truyện", "story", "Độc giả Kiểm thử")
	_check(out, "repeat_after_refund_ok", bool(second.get("ok", false)), second.get("message", ""))
	var second_case_id := str(second.get("case", {}).get("id", ""))
	var second_case := state.get_case(second_case_id)
	_check(out, "repeat_creates_new_case", not second_case_id.is_empty() and second_case_id != first_case_id and str(second_case.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT)
	_check(out, "repeat_second_locks_20", is_equal_approx(wallet.report_deposit_locked_leaf, 20.0) and is_equal_approx(wallet.available_leaf, 480.0), "available=%s locked=%s" % [wallet.available_leaf, wallet.report_deposit_locked_leaf])
	_check(out, "repeat_distinct_count_is_one", state.reporter_count(second_case, true) == 1, state.reporter_count(second_case, true))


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
	_check(out, "five_reports_stay_collecting_until_day_30", results.all(func(row: Dictionary) -> bool: return bool(row.get("ok", false))) and state.case_stage(state.cases[0]) == ReportCenterTypes.STAGE_COLLECT, state.cases[0].get("stage", ""))
	var window_closed: Dictionary = state.simulate_expire_window(case_id)
	_check(out, "five_reports_open_l1_after_window", bool(window_closed.get("ok", false)) and state.case_stage(state.cases[0]) == ReportCenterTypes.STAGE_L1, window_closed.get("message", ""))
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
	var l1_after_first := state.l1_of(state.cases[0])
	_check(out, "panel_timeouts_reassign", str(first_tick.get("action", "")) == "panel" and int(l1_after_first.get("reassignments", 0)) == ReportCenterTypes.PANEL_MAX_REASSIGNMENTS and state._panel_open_count(state.cases[0]) > 0, first_tick.get("message", ""))
	var second_tick: Dictionary = state.simulate_funnel_tick(case_id)
	_check(out, "panel_quorum_suspend", str(second_tick.get("action", "")) == "quorum" and str(state.cases[0].get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED and absi(int(state.cases[0].get("reopen_after", 0)) - int(Time.get_unix_time_from_system()) - ReportCenterTypes.QUORUM_FAIL_REOPEN_DAYS * 86400) <= 5, second_tick.get("message", ""))
	var all_settled := true
	for reporter in state.cases[0].get("reporters", []):
		if not bool(reporter.get("settled", false)):
			all_settled = false
	var refund_totals: Dictionary = state.case_refund_totals(state.cases[0])
	_check(out, "funnel_refunds_reporters", all_settled and is_equal_approx(wallet.available_leaf, 420.0) and is_equal_approx(float(refund_totals.get("refunded_ink", 0.0)), 20.0), "available=%s totals=%s" % [wallet.available_leaf, refund_totals])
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
	_check(out, "appeal_flow_collects_first", state.case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT)
	state.simulate_expire_window(case_id)
	_check(out, "appeal_flow_reaches_l1", state.case_stage(case_data) == ReportCenterTypes.STAGE_L1)
	_seed_review_pool(state)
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
	state.simulate_expire_window(case_id)
	state.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	var opened_appeal: Dictionary = state.appeal_of(case_data)
	_check(out, "appeal_window_exactly_72h", int(opened_appeal.get("deadline", 0)) - int(opened_appeal.get("requested_at", 0)) == 72 * 3600)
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


func _check_successful_appeal(out: Dictionary) -> void:
	var reader_store := StubStore.new()
	var author_store := StubStore.new()
	var author_wallet := _wallet(3000.0)
	var reporter_wallet := _wallet(500.0)
	var state := _state(reader_store, reporter_wallet, "reader_demo")
	var story := _story("story_ut_appeal_success", AuthorPublishTypes.ORIGINAL_CREATION)
	_publish(author_store, author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	_submit_five(state, story, StoryOriginEngine.REASON_COPYRIGHT)
	var case_data: Dictionary = state.cases[0]
	var case_id := str(case_data.get("id", ""))
	state.simulate_expire_window(case_id)
	_seed_review_pool(state)
	state.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	var original_due := int(author_wallet.story_escrows[0].get("refund_due_at", 0))
	state.set_current_user("author_havu")
	state.wallet = author_wallet
	var appeal: Dictionary = state.author_appeal(case_id, "Đối chiếu bản thảo lưu trữ trước thời điểm đăng.", "Nhật ký chỉnh sửa có dấu thời gian xác thực và bản lưu gốc.")
	_check(out, "appeal_success_submits_100", bool(appeal.get("ok", false)) and is_equal_approx(author_wallet.appeal_deposit_locked_leaf, 100.0))
	state.simulate_review(case_id, ReportCenterTypes.VERDICT_CLEAN)
	var final: Dictionary = case_data.get("final", {})
	var plan: Dictionary = final.get("plan", {})
	_check(out, "appeal_success_final_clean", str(final.get("verdict", "")) == ReportCenterTypes.VERDICT_CLEAN and str(state.appeal_of(case_data).get("state", "")) == ReportCenterTypes.APPEAL_ACCEPTED)
	_check(out, "appeal_success_refunds_100", bool(state.appeal_of(case_data).get("refunded", false)) and is_equal_approx(author_wallet.appeal_deposit_locked_leaf, 0.0) and is_equal_approx(author_wallet.available_leaf, 2000.0))
	_check(out, "appeal_success_keeps_story_escrow", str(author_wallet.story_escrows[0].get("status", "")) == AuthorPublishTypes.STATUS_SAFE and is_equal_approx(float(author_wallet.story_escrows[0].get("deposit_ink", 0.0)), 1000.0) and int(author_wallet.story_escrows[0].get("refund_due_at", 0)) == original_due)
	# Luật mới: 100% cọc tố cáo (5 × 20) + cọc phiếu kiểm duyệt sai (5 INK/phiếu
	# hội đồng mù) cùng nhập bàn chia cho phiếu đúng theo trọng số cấp.
	_check(out, "appeal_success_distributes_reporter_deposits", is_equal_approx(float(plan.get("moderator_pool_ink", 0.0)), 100.0 + ReportCenterTypes.MODERATION_STAKE_INK * float(state.l1_votes(case_data).size())) and is_equal_approx(float(plan.get("forfeited_moderator_ink", 0.0)), ReportCenterTypes.MODERATION_STAKE_INK * float(state.l1_votes(case_data).size())) and (plan.get("moderator_shares", []) as Array).size() > 0, plan)
	_check(out, "appeal_success_removes_report_record", bool(case_data.get("report_removed", false)) and reader_store.reports.is_empty())
	state.set_current_user("reader_demo")
	_check(out, "clean_case_stays_visible_until_settled", not bool(case_data.get("archived_after_clean", false)) and str(case_data.get("settlement_status", "")) == "pending_reconciliation" and state.my_report_cases().has(case_data))
	_check(out, "clean_case_reentry_waits_for_payout", state.report_block_reason(str(story.get("id", "")), StoryOriginEngine.REASON_COPYRIGHT, "reader_demo").contains("quyết toán"))


func _check_clean_archive_and_reentry(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := _story("story_clean_archive", AuthorPublishTypes.ORIGINAL_CREATION)
	store.works[str(story.get("id", ""))] = story.duplicate(true)
	var reporter_wallet := _wallet(500.0)
	var moderator_wallet := _wallet(500.0)
	var case_id := "case_clean_archive"
	reporter_wallet.lock_report_deposit(20.0, "Coc to cao", "Probe", case_id)
	moderator_wallet.lock_moderation_stake(ReportCenterTypes.MODERATION_STAKE_INK, "Coc kiem duyet", "Probe", case_id)
	var state := _state(store, moderator_wallet, "moderator_clean")
	state.now_override = NOW
	var wallets := {
		"reader_clean": reporter_wallet,
		"moderator_clean": moderator_wallet
	}
	state.simulation_wallet_resolver = func(user_id: String) -> Variant:
		return wallets.get(user_id, null)
	var case_data := {
		"id": case_id,
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "")),
		"author": str(story.get("author", "")),
		"author_user_id": "author_clean",
		"reason": StoryOriginEngine.reason_label(StoryOriginEngine.REASON_COPYRIGHT),
		"reason_code": StoryOriginEngine.REASON_COPYRIGHT,
		"content_language": "vi",
		"stage": ReportCenterTypes.STAGE_REVIEW,
		"reporters": [{
			"user_id": "reader_clean",
			"at": NOW,
			"valid": true,
			"deposit_ink": 20.0,
			"locked": true,
			"settled": false,
			"refunded": false
		}],
		"l1": {"result": ReportCenterTypes.VERDICT_VIOLATION, "votes": []},
		"appeal": ReportCenterData._empty_appeal(),
		"appeal_payer_user_id": ""
	}
	case_data["appeal"]["votes"] = [{
		"user_id": "moderator_clean",
		"anon_code": "MOD-1",
		"tier": 1,
		"weight_permille": ReportCenterTypes.weight_permille(1),
		"verdict": ReportCenterTypes.VERDICT_CLEAN,
		"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
		"settled": false
	}]
	state.cases.append(case_data)

	state._finalize(case_data, ReportCenterTypes.VERDICT_CLEAN, NOW)
	_check(out, "clean_case_archived_after_settlement", bool(case_data.get("archived_after_clean", false)) and str(case_data.get("settlement_status", "")) == "settled")
	_check(out, "clean_deposit_forfeited_and_winner_paid", is_equal_approx(reporter_wallet.report_deposit_locked_leaf, 0.0) and is_equal_approx(moderator_wallet.available_leaf, 520.0), {
		"reporter_locked": reporter_wallet.report_deposit_locked_leaf,
		"moderator_available": moderator_wallet.available_leaf
	})
	_check(out, "clean_case_hidden_from_center", not state.filter_cases("Tất cả", "Tất cả").has(case_data))

	state.set_current_user("reader_clean")
	state.wallet = reporter_wallet
	var repeat_report := state.submit_report(
		story,
		StoryOriginEngine.REASON_COPYRIGHT,
		"Bằng chứng mới đủ dài để gửi một tố cáo mới sau khi vụ cũ đã chốt.",
		"Cả bộ truyện",
		"story",
		"Độc giả kiểm thử"
	)
	_check(out, "clean_case_allows_fresh_report", bool(repeat_report.get("ok", false)) and str(repeat_report.get("case", {}).get("id", "")) != case_id, repeat_report.get("message", ""))


func _check_neutral_resolution_and_reentry(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := _story("story_neutral_reentry", AuthorPublishTypes.ORIGINAL_CREATION)
	store.works[str(story.get("id", ""))] = story.duplicate(true)
	var reporter_wallet := _wallet(500.0)
	var moderator_wallet := _wallet(500.0)
	var author_wallet := _wallet(3000.0)
	_publish(StubStore.new(), author_wallet, story, AuthorPublishTypes.ORIGINAL_CREATION, {})
	var case_id := "case_neutral_reentry"
	reporter_wallet.lock_report_deposit(ReportCenterTypes.REPORT_DEPOSIT_INK, "Report deposit", "Probe", case_id)
	moderator_wallet.lock_moderation_stake(ReportCenterTypes.MODERATION_STAKE_INK, "Moderation stake", "Probe", case_id)
	var state := _state(store, reporter_wallet, "reader_demo")
	state.now_override = NOW
	state.simulation_wallet_resolver = func(user_id: String) -> Variant:
		return moderator_wallet if user_id == "moderator_neutral" else null
	var case_data := {
		"id": case_id,
		"story_id": str(story.get("id", "")),
		"story_slug": str(story.get("slug", "")),
		"story_title": str(story.get("title", "")),
		"author": str(story.get("author", "")),
		"author_user_id": "author_havu",
		"reason": StoryOriginEngine.reason_label(StoryOriginEngine.REASON_COPYRIGHT),
		"reason_code": StoryOriginEngine.REASON_COPYRIGHT,
		"content_language": "vi",
		"stage": ReportCenterTypes.STAGE_REVIEW,
		"status": ReportCenterTypes.STATUS_APPEAL_REVIEW,
		"reporters": [{
			"user_id": "reader_demo",
			"at": NOW,
			"valid": true,
			"evidence": "Exact evidence from the original neutral case.",
			"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
			"locked": true,
			"settled": false,
			"refunded": false
		}],
		"l1": {"result": ReportCenterTypes.VERDICT_INCONCLUSIVE, "votes": []},
		"appeal": ReportCenterData._empty_appeal()
	}
	case_data["l1"]["votes"] = [{
		"user_id": "moderator_neutral",
		"anon_code": "MOD-NEUTRAL",
		"tier": 1,
		"weight_permille": ReportCenterTypes.weight_permille(1),
		"verdict": ReportCenterTypes.VERDICT_VIOLATION,
		"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
		"settled": false,
		"simulated": false
	}]
	state.cases.append(case_data)

	state._finalize_inconclusive(case_data, NOW, "Independent panel did not reach a 90% verdict.")
	state._save()
	_check(out, "neutral_refunds_reporter_and_moderator",
		str(case_data.get("status", "")) == ReportCenterTypes.STATUS_INCONCLUSIVE
		and is_equal_approx(reporter_wallet.available_leaf, 500.0)
		and is_equal_approx(reporter_wallet.report_deposit_locked_leaf, 0.0)
		and is_equal_approx(moderator_wallet.available_leaf, 500.0)
		and is_equal_approx(moderator_wallet.moderation_stake_locked_leaf, 0.0),
		{"reporter": reporter_wallet.available_leaf, "moderator": moderator_wallet.available_leaf})
	_check(out, "neutral_keeps_work_without_penalty",
		str(author_wallet.story_escrows[0].get("status", "")) == AuthorPublishTypes.STATUS_SAFE
		and is_equal_approx(author_wallet.penalty_fund_leaf, 0.0)
		and not bool(case_data.get("story_deleted_by_violation", false)))
	_check(out, "neutral_reentry_waits_30_days",
		state.report_block_reason(str(story.get("id", "")), StoryOriginEngine.REASON_COPYRIGHT, "reader_demo", "A different new piece of evidence.").contains("sau"))
	state.now_override = NOW + ReportCenterTypes.NEUTRAL_REOPEN_DAYS * 86400 + 1
	_check(out, "neutral_reentry_rejects_duplicate_evidence",
		state.report_block_reason(str(story.get("id", "")), StoryOriginEngine.REASON_COPYRIGHT, "reader_demo", " EXACT   EVIDENCE from the original neutral case. ").contains("trùng"))
	var new_report := state.submit_report(
		story,
		StoryOriginEngine.REASON_COPYRIGHT,
		"A newly archived source with a distinct publication timestamp and text.",
		"Cả bộ truyện",
		"story",
		"Độc giả kiểm thử"
	)
	_check(out, "neutral_reentry_accepts_new_evidence",
		bool(new_report.get("ok", false)) and str(new_report.get("case", {}).get("id", "")) != case_id,
		new_report.get("message", ""))


func _check_independent_review(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallets: Dictionary = {}
	var state := _state(store, _wallet(500.0), "reader_demo")
	state.simulation_wallet_resolver = func(user_id: String) -> Variant:
		return wallets.get(user_id, null)
	var case_id := "case_independent_review"
	var votes: Array = []
	for index in 10:
		votes.append({
			"user_id": "prior_moderator_%d" % index,
			"tier": 1,
			"weight_permille": 1000,
			"verdict": ReportCenterTypes.VERDICT_VIOLATION if index < 8 else ReportCenterTypes.VERDICT_CLEAN,
			"simulated": true,
			"settled": true
		})
	var case_data := {
		"id": case_id,
		"story_id": "independent_work",
		"story_title": "Independent review probe",
		"author_user_id": "author_probe",
		"content_language": "vi",
		"stage": ReportCenterTypes.STAGE_L1,
		"status": ReportCenterTypes.STATUS_L1_EXTENDED,
		"reporters": [],
		"l1": {"votes": votes, "result": ""},
		"appeal": ReportCenterData._empty_appeal()
	}
	state.cases.append(case_data)
	_check(out, "independent_l1_is_inconclusive",
		state.l1_decision(case_data) == ReportCenterTypes.VERDICT_INCONCLUSIVE)
	state._close_l1(case_data, state.l1_close_verdict(case_data), NOW)
	var appeal := state.appeal_of(case_data)
	_check(out, "independent_round_opens_once",
		state.case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW
		and str(appeal.get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT
		and not bool(appeal.get("deposit_paid", false))
		and not appeal.get("reviewer_ids", []).is_empty(),
		appeal)
	var assigned: Array = appeal.get("reviewer_ids", [])
	for index in assigned.size():
		var user_id := str(assigned[index])
		var reviewer_wallet := _wallet(500.0)
		reviewer_wallet.lock_moderation_stake(ReportCenterTypes.MODERATION_STAKE_INK, "Moderation stake", "Probe", case_id)
		wallets[user_id] = reviewer_wallet
		appeal["votes"].append({
			"user_id": user_id,
			"tier": 2 if user_id.begins_with("sim_mod_l2") else 3,
			"weight_permille": 1250 if user_id.begins_with("sim_mod_l2") else 1500,
			"verdict": ReportCenterTypes.VERDICT_CLEAN if index == 0 else ReportCenterTypes.VERDICT_VIOLATION,
			"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
			"valid": true,
			"settled": false,
			"simulated": false
		})
	case_data["appeal"] = appeal
	_check(out, "independent_tie_does_not_meet_90",
		str(state.review_outcome(case_data).get("verdict", "")) == ReportCenterTypes.VERDICT_INCONCLUSIVE)
	if state._review_ready(case_data):
		state._finish_independent_review(case_data, NOW + 1)
	_check(out, "independent_tie_closes_neutrally",
		str(case_data.get("status", "")) == ReportCenterTypes.STATUS_INCONCLUSIVE
		and not state.appeal_of(case_data).get("review_mode", "")
		and not case_data.get("independent_review", {}).is_empty()
		and wallets.values().all(func(target: WalletState) -> bool:
			return is_equal_approx(target.available_leaf, 500.0) and is_equal_approx(target.moderation_stake_locked_leaf, 0.0)
	),
		case_data.get("status", ""))


# ---------------------------------------------------------------- 8. hoàn cọc đa tài khoản & đối soát

func _check_multi_account_expiry_refund(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallets := {
		"sim_reader_01": _wallet(500.0),
		"sim_reader_02": _wallet(500.0),
		"sim_reader_03": _wallet(500.0),
		"sim_author": _wallet(2000.0)
	}
	var state := _state(store, wallets["sim_reader_01"], "sim_reader_01")
	state.now_override = NOW
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	var story := _story("story_ut_multi_expire", AuthorPublishTypes.ORIGINAL_CREATION)
	store.works[str(story.get("id", ""))] = story.duplicate(true)

	for idx in [1, 2, 3]:
		var uid := "sim_reader_%02d" % idx
		state.set_current_user(uid)
		state.wallet = wallets[uid]
		var res: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bằng chứng độc lập đa tài khoản #%d đủ dài để kiểm tra hoàn cọc 30 ngày." % idx, "Cả bộ truyện", "story", "Độc giả %d" % idx)
		_check(out, "multi_expire_submit_%d" % idx, bool(res.get("ok", false)), res.get("message", ""))

	# Chuyển sang tài khoản tác giả trước khi quá hạn 30 ngày.
	state.set_current_user("sim_author")
	state.wallet = wallets["sim_author"]
	state.now_override = NOW + 31 * 86400
	var changes := state.process_due()
	var case_data: Dictionary = state.cases[0]
	var case_id := str(case_data.get("id", ""))
	_check(out, "multi_expire_processed", changes > 0 and str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_DONE)

	var all_wallet_refunded := true
	for reporter in case_data.get("reporters", []):
		if not bool(reporter.get("settled", false)) or not bool(reporter.get("refunded", false)) or not bool(reporter.get("wallet_refunded", false)):
			all_wallet_refunded = false
	_check(out, "multi_expire_flags_ok", all_wallet_refunded, case_data.get("reporters", []))

	for idx in [1, 2, 3]:
		var uid := "sim_reader_%02d" % idx
		var w: WalletState = wallets[uid]
		var has_refund_entry := false
		for entry in w.ledger:
			if str(entry.get("type", "")) == "report_deposit_refund" and str(entry.get("case_id", "")) == case_id:
				has_refund_entry = true
				break
		_check(out, "multi_expire_wallet_%d_restored" % idx, is_equal_approx(w.available_leaf, 500.0) and is_equal_approx(w.report_deposit_locked_leaf, 0.0) and has_refund_entry, "avail=%s locked=%s entry=%s" % [w.available_leaf, w.report_deposit_locked_leaf, has_refund_entry])
	_check(out, "multi_expire_author_untouched", is_equal_approx((wallets["sim_author"] as WalletState).available_leaf, 2000.0))


func _check_stuck_expiry_reconciliation(out: Dictionary) -> void:
	var store := StubStore.new()
	var reader_wallet := _wallet(460.0)
	reader_wallet.report_deposit_locked_leaf = 40.0
	reader_wallet.ledger = [
		{"type": "report_deposit", "case_id": "case_stuck_expired", "change": -20.0},
		{"type": "report_deposit", "case_id": "case_active_keep", "change": -20.0}
	]
	var author_wallet := _wallet(2000.0)
	var wallets := {
		"sim_reader_stuck": reader_wallet,
		"sim_author": author_wallet
	}
	var state := _state(store, author_wallet, "sim_author")
	state.now_override = NOW
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	# Vụ 1: đang gom bình thường (giữ 20 INK).
	state.cases.append({
		"id": "case_active_keep",
		"story_id": "story_active",
		"story_title": "Truyện đang gom",
		"stage": ReportCenterTypes.STAGE_COLLECT,
		"status": ReportCenterTypes.STATUS_COLLECTING,
		"window_started_at": NOW,
		"window_deadline": NOW + 20 * 86400,
		"reporters": [{
			"user_id": "sim_reader_stuck",
			"deposit_ink": 20.0,
			"locked": true,
			"settled": false,
			"refunded": false
		}]
	})
	# Vụ 2: đã đánh dấu quá hạn & đã hoàn cọc theo code cũ, nhưng ví chưa nhận 20 INK.
	state.cases.append({
		"id": "case_stuck_expired",
		"story_id": "story_stuck",
		"story_title": "Truyện bị kẹt hoàn cọc",
		"stage": ReportCenterTypes.STAGE_DONE,
		"status": ReportCenterTypes.STATUS_EXPIRED,
		"window_started_at": NOW - 35 * 86400,
		"window_deadline": NOW - 5 * 86400,
		"reporters": [{
			"user_id": "sim_reader_stuck",
			"deposit_ink": 20.0,
			"locked": true,
			"settled": true,
			"refunded": true
		}]
	})
	var fixed := state.process_due()
	_check(out, "reconcile_stuck_changes", fixed >= 1, fixed)
	_check(out, "reconcile_stuck_restores_20_keeps_active_20", is_equal_approx(reader_wallet.available_leaf, 480.0) and is_equal_approx(reader_wallet.report_deposit_locked_leaf, 20.0), "avail=%s locked=%s" % [reader_wallet.available_leaf, reader_wallet.report_deposit_locked_leaf])
	_check(out, "reconcile_stuck_marks_wallet_refunded", bool(state.cases[1]["reporters"][0].get("wallet_refunded", false)))
	var second_pass := state.process_due()
	_check(out, "reconcile_stuck_idempotent", second_pass == 0 and is_equal_approx(reader_wallet.available_leaf, 480.0) and is_equal_approx(reader_wallet.report_deposit_locked_leaf, 20.0), second_pass)
