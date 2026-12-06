extends RefCounted

## Luồng tố cáo bản dịch: 5 độc giả/30 ngày → phễu 48h → dịch giả 72h →
# tác giả Nhắc nhở / Chấm dứt. Bản dịch chỉ NOVEL/COMIC, tuyệt đối không audio.

const C := preload("res://scripts/report_center_types.gd")
const RCS := preload("res://scripts/report_center_state.gd")
const WS := preload("res://scripts/wallet_state.gd")
const REC := preload("res://scripts/recruitment_flow_types.gd")


class TestStore:
	var current_account_id := "reader_demo"
	var stories := {}
	var comics := {}
	var translator := {
		"translator_contracts": [],
		"hiring_applications": [],
		"author_translation_hubs": {},
		"profile": {"has_translator_badge": true}
	}
	func story_by_id(story_id: String) -> Dictionary:
		return stories.get(story_id, {})
	func comic_by_id(story_id: String) -> Dictionary:
		return comics.get(story_id, {})
	func chapters_of(_story_id: String) -> Array:
		return [1, 2, 3]
	func author_account_id(author_name: String) -> String:
		var known := {"Hạ Vũ": "author_havu", "Minh Anh": "translator_minhanh"}
		if known.has(author_name):
			return str(known[author_name])
		return "author_%d" % absi(author_name.hash())
	func has_author_badge_flag() -> bool:
		return current_account_id == "author_havu"
	func has_translator_badge_flag() -> bool:
		return current_account_id == "translator_minhanh"
	func current_author_account_id() -> String:
		return current_account_id
	func _save() -> void:
		pass


func _contract(story_id: String, language: String, title: String = "Truyện thử") -> Dictionary:
	return {
		"id": "contract_%s_%s" % [story_id, language],
		"application_id": "app_%s_%s" % [story_id, language],
		"story_id": story_id,
		"story_title": title,
		"author": "Hạ Vũ",
		"translator": "Minh Anh",
		"language": language,
		"language_name": "English" if language == "en" else language,
		"status": "ACCEPTED_ACTIVE_CONTRACT",
		"warning_count": 0,
		"quality_breach_status": "none"
	}


func _wallet() -> Variant:
	var wallet: Variant = WS.new()
	wallet.persist_enabled = false
	wallet.available_leaf = 2000.0
	return wallet


func _setup(reporters: int = 5, hold_translator_deposit: bool = true) -> Dictionary:
	var store := TestStore.new()
	store.stories["story_1"] = {
		"id": "story_1", "title": "Truyện thử", "author": "Hạ Vũ",
		"format": "NOVEL", "source_language": "vi",
		"chapters": [{"index": 1, "content": "Chương một."}]
	}
	store.translator["translator_contracts"] = [_contract("story_1", "en")]
	store.translator["author_translation_hubs"] = {
		"Hạ Vũ": {"translations": [{"story_id": "story_1", "target_language": "en", "status": "Đang dịch"}]}
	}
	var wallet: Variant = _wallet()
	if not hold_translator_deposit:
		wallet.available_leaf = 0.0
	var state: Variant = RCS.new()
	state.new_for_test(store, wallet, "reader_1")
	_seed_review_pool(state)
	for index in range(reporters):
		state.set_current_user("reader_%d" % (index + 1))
		state.submit_translation_report("story_1", "en", 1, "Bản dịch sai nghĩa ở đoạn hội thoại chính.", "Độc giả %d" % (index + 1))
	var case_id := ""
	if not state.cases.is_empty():
		case_id = str(state.cases[0].get("id", ""))
	return {"store": store, "wallet": wallet, "state": state, "case_id": case_id}


## Hội đồng xét lại Cấp 2 + Cấp 3 cho ngôn ngữ đích en. Không có nhóm này thì
## khiếu nại phải báo lỗi và không khóa 100 INK, nên bài kiểm thử khiếu nại
## cần nạp sẵn người thật.
func _seed_review_pool(state: Variant) -> void:
	var rank := ModeratorRankState.new()
	var rows: Array = []
	var tiers := {}
	for index in 20:
		var id1 := "mod_l1_%02d" % (index + 1)
		rows.append({"id": id1, "name": "Cấp 1 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["en"], "native_languages": ["en"]})
		tiers["sim_" + id1] = 1
	for index in 2:
		var id2 := "mod_l2_%02d" % (index + 1)
		rows.append({"id": id2, "name": "Cấp 2 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["en"], "native_languages": ["en"]})
		tiers["sim_" + id2] = 2
	for index in 2:
		var id3 := "mod_l3_%02d" % (index + 1)
		rows.append({"id": id3, "name": "Cấp 3 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["en"], "native_languages": ["en"]})
		tiers["sim_" + id3] = 3
	state.set_simulation_account_roster(rows)
	for user_id in ["reader_1", "reader_2", "reader_3", "reader_4", "reader_5", "reader_6", "reader_demo", "translator_minhanh", "author_havu"]:
		rank.profiles[user_id] = {"user_id": user_id, "tier": 1, "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	for user_id in tiers.keys():
		rank.profiles[user_id] = {"user_id": user_id, "tier": int(tiers[user_id]), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_rank_state(rank)


func run() -> Dictionary:
	var result := {}
	var opened := _setup(5)
	var state: Variant = opened.get("state")
	var store: TestStore = opened.get("store")
	var wallet: Variant = opened.get("wallet")
	var case_id := str(opened.get("case_id", ""))
	_check(result, "five_readers_stay_collecting", case_id != "" and state.case_stage(state.cases[0]) == C.STAGE_COLLECT)
	_check(result, "no_author_routing_at_collect", state.author_translation_cases("Hạ Vũ").is_empty())
	_check(result, "reporters_locked_20_each", is_equal_approx(float(wallet.report_deposit_locked_leaf), 100.0))

	# 1 · audio bị chặn tuyệt đối
	store.stories["story_audio"] = {
		"id": "story_audio", "title": "Truyện có audio", "author": "Hạ Vũ",
		"format": "NOVEL", "source_language": "vi", "audio_chapters": [{"url": "ch1.mp3"}]
	}
	store.translator["translator_contracts"].append(_contract("story_audio", "en"))
	state.set_current_user("reader_1")
	var audio_res: Dictionary = state.submit_translation_report("story_audio", "en", 1, "Bản dịch sai nghĩa ở đoạn hội thoại chính.", "Độc giả 1")
	_check(result, "audio_work_rejected", not bool(audio_res.get("ok", true)) and str(audio_res.get("message", "")).contains("âm thanh"))

	# 2 · chỉ mở khi có hợp đồng dịch hiệu lực
	store.stories["story_free"] = {"id": "story_free", "title": "Truyện chưa dịch", "author": "Hạ Vũ", "format": "NOVEL"}
	var no_contract: Dictionary = state.submit_translation_report("story_free", "en", 1, "Bản dịch sai nghĩa ở đoạn hội thoại chính.", "Độc giả 1")
	_check(result, "requires_active_contract", not bool(no_contract.get("ok", true)))

	# 3 · cửa sổ 30 ngày vẫn nhận thêm người tố cáo; chỉ sau khi cửa sổ đóng mới chốt ngưỡng
	state.set_current_user("reader_6")
	var sixth: Dictionary = state.submit_translation_report("story_1", "en", 1, "Bản dịch vẫn sai nghĩa ở chương này.", "Độc giả 6")
	_check(result, "sixth_report_accepted_during_window", bool(sixth.get("ok", false)) and state.reporter_count(state.cases[0], true) == 6, sixth.get("message", ""))
	var window_closed: Dictionary = state.simulate_expire_window(case_id)
	_check(result, "five_readers_open_l1_after_window", bool(window_closed.get("ok", false)) and state.case_stage(state.cases[0]) == C.STAGE_L1, window_closed.get("message", ""))

	# 4 · dịch giả và tác giả không thể tự tố cáo bản dịch của mình
	state.set_current_user("translator_minhanh")
	var self_report: Dictionary = state.submit_translation_report("story_1", "en", 1, "Tự tố cáo bản dịch của chính mình.", "Minh Anh")
	_check(result, "translator_cannot_report_self", not bool(self_report.get("ok", true)))
	state.set_current_user("author_havu")
	var author_report: Dictionary = state.submit_translation_report("story_1", "en", 1, "Tác giả tự tố cáo bản dịch của mình.", "Hạ Vũ")
	_check(result, "author_cannot_report_own_work", not bool(author_report.get("ok", true)))

	# 5 · kiểm duyệt viên có huy hiệu tác giả/dịch giả bị chặn ở vụ bản dịch
	var badge_vote: Dictionary = state.place_vote(case_id, C.VERDICT_VIOLATION, "Đủ căn cứ vi phạm bản dịch.")
	_check(result, "author_badge_moderator_blocked", not bool(badge_vote.get("ok", true)))
	state.set_current_user("translator_minhanh")
	var translator_vote: Dictionary = state.place_vote(case_id, C.VERDICT_VIOLATION, "Đủ căn cứ vi phạm bản dịch.")
	_check(result, "translator_badge_moderator_blocked", not bool(translator_vote.get("ok", true)))

	# 6 · vi phạm → chỉ dịch giả nhận thông báo 72h, tác giả vẫn chưa thấy
	state.set_current_user("reader_demo")
	state.simulate_l1_consensus(case_id, C.VERDICT_VIOLATION)
	_check(result, "violation_goes_to_translator", state.case_stage(state.cases[0]) == C.STAGE_TRANSLATOR_CHOICE)
	_check(result, "author_still_hidden_after_violation", state.author_translation_cases("Hạ Vũ").is_empty())
	state.set_current_user("translator_minhanh")
	_check(result, "translator_sees_choice", state.translator_choice_cases().size() == 1)
	_check(result, "deposit_100_required", is_equal_approx(float(state.cases[0].get("quality_deposit_required_ink", 0.0)), 100.0))

	# 7 · quá 72h không phản hồi → tự xác nhận vi phạm và chuyển tác giả
	state.cases[0]["translator_choice"]["deadline"] = int(Time.get_unix_time_from_system()) - 5
	state.process_due()
	_check(result, "timeout_auto_confirms", str(state.cases[0].get("translator_decision", "")) == "timeout")
	_check(result, "timeout_routes_author", state.case_stage(state.cases[0]) == C.STAGE_AUTHOR_REVIEW)
	_check(result, "author_gets_both_buttons", (state.cases[0].get("author_buttons", []) as Array).has("remind") and (state.cases[0].get("author_buttons", []) as Array).has("terminate"))

	# 8 · nhắc nhở: hoàn 100 INK, giữ hợp đồng, lưu lịch sử, dịch giả thấy lời nhắc
	state.set_current_user("author_havu")
	var remind: Dictionary = state.author_translation_decision(case_id, "remind", "Nhắc nhở ẩn danh về chất lượng bản dịch.")
	_check(result, "remind_ok", bool(remind.get("ok", false)))
	_check(result, "remind_status", str(state.cases[0].get("status", "")) == C.STATUS_TRANSLATION_REMINDED)
	_check(result, "remind_keeps_contract", str(store.translator["translator_contracts"][0].get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT")
	_check(result, "remind_warning_count", int(store.translator["translator_contracts"][0].get("warning_count", 0)) == 1)
	_check(result, "remind_history_kept", state.author_translation_history("Hạ Vũ").size() == 1)
	state.set_current_user("translator_minhanh")
	var remind_notice: Dictionary = {}
	for notice in state.user_notices(10):
		if str(notice.get("kind", "")) == "remind":
			remind_notice = notice
			break
	_check(result, "remind_notice_to_exact_translator", not remind_notice.is_empty() and str(remind_notice.get("user_id", "")) == "translator_minhanh")
	_check(result, "remind_notice_anonymous", bool(remind_notice.get("anonymous", false)))
	_check(result, "remind_visible_in_translator_workspace", state.translator_translation_cases().size() == 1 and str(state.translator_translation_cases()[0].get("status", "")) == C.STATUS_TRANSLATION_REMINDED)

	# 9 · kết luận sạch ở phễu: không chuyển tác giả
	var clean_case := _setup(5)
	var clean_state: Variant = clean_case.get("state")
	clean_state.set_current_user("reader_demo")
	clean_state.simulate_l1_consensus(str(clean_case.get("case_id", "")), C.VERDICT_CLEAN)
	_check(result, "clean_closes_without_author", str(clean_state.cases[0].get("status", "")) == C.STATUS_CLEAN and clean_state.author_translation_cases("Hạ Vũ").is_empty())

	# 10 · khiếu nại thắng: hoàn đúng 100 INK, xóa vi phạm, không chuyển tác giả
	var win_case := _setup(5)
	var win_state: Variant = win_case.get("state")
	var win_wallet: Variant = win_case.get("wallet")
	var win_id := str(win_case.get("case_id", ""))
	win_state.set_current_user("reader_demo")
	win_state.simulate_l1_consensus(win_id, C.VERDICT_VIOLATION)
	win_state.set_current_user("translator_minhanh")
	var appeal_win: Dictionary = win_state.file_translation_appeal(win_id, "Đã đối chiếu từng câu với bản gốc và bản dịch.")
	_check(result, "appeal_locks_100", bool(appeal_win.get("ok", false)) and is_equal_approx(float(win_wallet.appeal_deposit_locked_leaf), 100.0))
	win_state.set_current_user("reader_demo")
	win_state.simulate_review(win_id, C.VERDICT_CLEAN)
	_check(result, "appeal_win_refunds_100", is_equal_approx(float(win_wallet.appeal_deposit_locked_leaf), 0.0))
	_check(result, "appeal_win_clears", str(win_state.cases[0].get("status", "")) == C.STATUS_TRANSLATION_CLEARED)
	_check(result, "appeal_win_no_author", win_state.author_translation_cases("Hạ Vũ").is_empty())

	# 11 · khiếu nại thua: tịch thu 100, chia 20%/80%, chuyển tác giả
	var loss_case := _setup(5)
	var loss_state: Variant = loss_case.get("state")
	var loss_wallet: Variant = loss_case.get("wallet")
	var loss_id := str(loss_case.get("case_id", ""))
	loss_state.set_current_user("reader_demo")
	loss_state.simulate_l1_consensus(loss_id, C.VERDICT_VIOLATION)
	loss_state.set_current_user("translator_minhanh")
	loss_state.file_translation_appeal(loss_id, "Khiếu nại vì cho rằng bản dịch đã bám sát bản gốc.")
	loss_state.set_current_user("reader_demo")
	loss_state.simulate_review(loss_id, C.VERDICT_VIOLATION)
	var split: Dictionary = loss_state.cases[0].get("deposit_split", {})
	_check(result, "appeal_loss_forfeits_100", is_equal_approx(float(loss_wallet.appeal_deposit_locked_leaf), 0.0))
	_check(result, "appeal_loss_routes_author", loss_state.case_stage(loss_state.cases[0]) == C.STAGE_AUTHOR_REVIEW)
	_check(result, "appeal_loss_split_20_80", is_equal_approx(float(split.get("reporter_pool_ink", 0.0)), 20.0) and is_equal_approx(float(split.get("moderator_pool_ink", 0.0)), 80.0))
	_check(result, "appeal_loss_split_counts", int(split.get("reporter_count", 0)) == 5 and int(split.get("moderator_count", 0)) >= 10)
	_check(result, "appeal_loss_reconciliation", str(split.get("reconciliation_id", "")).begins_with("TRCN-"))

	# 12 · chấm dứt: hợp đồng TERMINATED, suất dịch mở lại, không hoàn tiền mở chương
	loss_state.set_current_user("author_havu")
	var terminate: Dictionary = loss_state.author_translation_decision(loss_id, "terminate", "Chấm dứt do vi phạm chất lượng bản dịch.")
	_check(result, "terminate_ok", bool(terminate.get("ok", false)))
	_check(result, "terminate_contract_status", str(loss_case.get("store").translator["translator_contracts"][0].get("status", "")) == "TERMINATED_QUALITY_BREACH")
	_check(result, "terminate_case_status", str(loss_state.cases[0].get("status", "")) == C.STATUS_TRANSLATION_TERMINATED)
	_check(result, "terminate_slot_reopened", str(loss_case.get("store").translator["author_translation_hubs"]["Hạ Vũ"]["translations"][0].get("status", "")).contains("chấm dứt"))
	_check(result, "terminate_no_chapter_refund", is_equal_approx(float(loss_state.cases[0].get("chapter_refund_ink", -1.0)), 0.0))
	_check(result, "terminate_history_kept", loss_state.translation_quality_rows("Hạ Vũ").size() == 1)

	# 13 · nguyên tắc dữ liệu: 5 độc giả không mở phễu
	var four := _setup(4)
	_check(result, "four_readers_stay_collecting", four.get("state").case_stage(four.get("state").cases[0]) == C.STAGE_COLLECT)
	_check(result, "four_readers_no_author", four.get("state").author_translation_cases("Hạ Vũ").is_empty())

	# 14 · COMIC 100% tranh được chấp nhận
	var comic_store := TestStore.new()
	comic_store.comics["comic_1"] = {
		"id": "comic_1", "title": "Truyện tranh thử", "author": "Hạ Vũ",
		"format": "COMIC", "source_language": "vi",
		"panels": [{"image": "p1.png"}, {"image": "p2.png"}]
	}
	comic_store.translator["translator_contracts"] = [_contract("comic_1", "ko", "Truyện tranh thử")]
	var comic_wallet: Variant = _wallet()
	var comic_state: Variant = RCS.new()
	comic_state.new_for_test(comic_store, comic_wallet, "reader_1")
	var comic_res: Dictionary = comic_state.submit_translation_report("comic_1", "ko", 1, "Bản dịch thoại trang 2 sai nghĩa hoàn toàn.", "Độc giả 1")
	_check(result, "comic_text_work_accepted", bool(comic_res.get("ok", false)))

	# 15 · dịch giả thiếu INK: cọc thật chỉ 40, phần thiếu 60 thành nghĩa vụ thu hồi,
	# chia đúng 40 đã giữ và tuyệt đối không in thêm INK để đủ danh nghĩa 100.
	var partial := _setup(5)
	var p_state: Variant = partial.get("state")
	var p_wallet: Variant = partial.get("wallet")
	var p_id := str(partial.get("case_id", ""))
	p_state.set_current_user("reader_demo")
	p_state.simulate_l1_consensus(p_id, C.VERDICT_VIOLATION)
	p_wallet.available_leaf = 40.0
	p_state.set_current_user("translator_minhanh")
	var accept_partial: Dictionary = p_state.translator_accept_case(p_id)
	_check(result, "partial_accept_ok", bool(accept_partial.get("ok", false)), str(accept_partial.get("message", "")))
	_check(result, "partial_hold_40", is_equal_approx(float(p_wallet.appeal_deposit_locked_leaf), 40.0), str(p_wallet.appeal_deposit_locked_leaf))
	var debt := float(p_wallet.recovery_debt_for("translator_minhanh")) if p_wallet.has_method("recovery_debt_for") else -1.0
	_check(result, "partial_recovery_debt_60", is_equal_approx(debt, 60.0), str(debt))
	p_state.set_current_user("author_havu")
	var split_partial: Dictionary = p_state.author_translation_decision(p_id, "terminate", "Chấm dứt do vi phạm chất lượng bản dịch.")
	var p_split: Dictionary = p_state.cases[0].get("deposit_split", {})
	_check(result, "partial_terminate_ok", bool(split_partial.get("ok", false)), str(split_partial.get("message", "")))
	_check(result, "partial_split_holds_only_40", is_equal_approx(float(p_split.get("total_ink", 0.0)), 40.0), str(p_split))
	_check(result, "partial_split_20_80_of_40", is_equal_approx(float(p_split.get("reporter_pool_ink", 0.0)), 8.0) and is_equal_approx(float(p_split.get("moderator_pool_ink", 0.0)), 32.0), str(p_split))
	_check(result, "partial_unfunded_60", is_equal_approx(float(p_split.get("unfunded_ink", 0.0)), 60.0), str(p_split))
	_check(result, "partial_no_mint", is_equal_approx(float(p_wallet.available_leaf), 0.0) and float(p_wallet.penalty_fund_leaf) <= 1.0, "%s / %s" % [p_wallet.available_leaf, p_wallet.penalty_fund_leaf])

	# 16 · dịch giả bên ngoài hệ thống: cọc chỉ ghi sổ, không in INK vào quỹ phạt của
	# ví hiện tại và cũng không rút quỹ phạt khi hoàn/chia.
	var ext := _setup(5)
	var e_state: Variant = ext.get("state")
	var e_wallet: Variant = ext.get("wallet")
	var e_id := str(ext.get("case_id", ""))
	e_state.set_current_user("reader_demo")
	e_state.simulate_l1_consensus(e_id, C.VERDICT_VIOLATION)
	var e_total_before := float(e_wallet.ink_on_hand())
	var e_fund_before := float(e_wallet.penalty_fund_leaf)
	e_state.cases[0]["translator_choice"]["deadline"] = int(Time.get_unix_time_from_system()) - 5
	e_state.process_due()
	_check(result, "external_timeout_routes", e_state.case_stage(e_state.cases[0]) == C.STAGE_AUTHOR_REVIEW)
	_check(result, "external_deposit_escrow_only", bool(e_state.cases[0].get("quality_deposit_external", false)) and is_equal_approx(float(e_state.cases[0].get("quality_deposit_held_ink", 0.0)), 100.0))
	_check(result, "external_no_penalty_mint", is_equal_approx(float(e_wallet.penalty_fund_leaf), e_fund_before), "%s -> %s" % [e_fund_before, e_wallet.penalty_fund_leaf])
	e_state.set_current_user("author_havu")
	e_state.author_translation_decision(e_id, "terminate", "Chấm dứt do vi phạm chất lượng bản dịch.")
	var e_split: Dictionary = e_state.cases[0].get("deposit_split", {})
	_check(result, "external_split_100", is_equal_approx(float(e_split.get("total_ink", 0.0)), 100.0) and is_equal_approx(float(e_split.get("reporter_pool_ink", 0.0)), 20.0), str(e_split))
	_check(result, "external_wallet_untouched", is_equal_approx(float(e_wallet.ink_on_hand()), e_total_before) and is_equal_approx(float(e_wallet.penalty_fund_leaf), e_fund_before), "%s / %s" % [e_wallet.ink_on_hand(), e_wallet.penalty_fund_leaf])

	# 17 · dịch giả đang đăng nhập, cọc đủ 100: quỹ phạt nhận đúng 100, chia ra đúng
	# phần thưởng của người tố cáo và kiểm duyệt viên, chỉ còn phần dư làm tròn.
	var full := _setup(5)
	var f_state: Variant = full.get("state")
	var f_wallet: Variant = full.get("wallet")
	var f_id := str(full.get("case_id", ""))
	f_state.set_current_user("reader_demo")
	f_state.simulate_l1_consensus(f_id, C.VERDICT_VIOLATION)
	f_wallet.available_leaf = 500.0
	f_state.set_current_user("translator_minhanh")
	f_state.translator_accept_case(f_id)
	_check(result, "full_hold_100", is_equal_approx(float(f_wallet.appeal_deposit_locked_leaf), 100.0) and is_equal_approx(float(f_wallet.available_leaf), 400.0), "%s / %s" % [f_wallet.available_leaf, f_wallet.appeal_deposit_locked_leaf])
	f_state.set_current_user("author_havu")
	f_state.author_translation_decision(f_id, "terminate", "Chấm dứt do vi phạm chất lượng bản dịch.")
	var f_split: Dictionary = f_state.cases[0].get("deposit_split", {})
	var rewarded := 0.0
	for row in f_state.ledger:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str(row.get("kind", "")) in ["translation_report_reward", "translation_moderator_reward"]:
			rewarded += float(row.get("amount_ink", 0.0))
	var remainder := float(f_split.get("remainder_ink", 0.0))
	_check(result, "full_split_100", is_equal_approx(float(f_split.get("total_ink", 0.0)), 100.0), str(f_split))
	_check(result, "full_rewards_match_less_remainder", is_equal_approx(snappedf(rewarded, 0.01), snappedf(100.0 - remainder, 0.01)), "rewarded=%s remainder=%s" % [rewarded, remainder])
	_check(result, "full_penalty_fund_closed", is_equal_approx(float(f_wallet.penalty_fund_leaf), remainder), "%s / %s" % [f_wallet.penalty_fund_leaf, remainder])
	_check(result, "full_local_balance_kept", is_equal_approx(float(f_wallet.available_leaf), 400.0) and is_equal_approx(float(f_wallet.appeal_deposit_locked_leaf), 0.0))

	var failed := 0
	for key in result:
		if str(key).begins_with("failed_"):
			failed += 1
	result["smoke_total"] = 47
	result["smoke_failed_count"] = failed
	result["smoke_passed"] = failed == 0
	return result


func _check(result: Dictionary, name: String, passed: bool, detail: Variant = null) -> void:
	if not passed:
		result["failed_" + name] = "Không đạt" if detail == null else str(detail)
