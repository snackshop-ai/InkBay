extends SceneTree

# Chứng chỉ Dịch giả: targetLang chỉ lấy từ NATIVE ACTIVE có bằng chứng thật của
# đúng user_id; đổi chiều, mở bài và nộp bài đều fail-closed; 12 ngôn ngữ không
# tràn bề ngang 360 px và không bị ellipsis.

const STATE := preload("res://scripts/translator_cert_state.gd")
const VIEW := preload("res://scripts/mobile/m_translator_cert.gd")
const TT := preload("res://scripts/translator_cert_types.gd")
const LSTATE := preload("res://scripts/language_exam_state.gd")
const LT := preload("res://scripts/language_exam_types.gd")
const NativeBank := preload("res://scripts/language_exam_question_bank.gd")
const CertEngine := preload("res://scripts/translator_cert_engine.gd")

var failures: Array = []


class FakeNative extends RefCounted:
	var statuses: Dictionary = {}

	func native_evidence_status(code: String) -> String:
		return str(statuses.get(code, "NOT_STARTED"))


class FakeApp extends Control:
	var toasts: Array = []

	func toast(text: String) -> void:
		toasts.append(text)

	func show_language_exam(_language: String = "") -> void:
		pass

	func go_back() -> void:
		pass

	func open_rules_sheet(_topic: String) -> void:
		pass


func _init() -> void:
	call_deferred("_run")


func _check(key: String, ok: bool, detail: Variant = null) -> void:
	if not ok:
		failures.append("%s: %s" % [key, str(detail)])


func _run() -> void:
	_state_rules()
	_preview_and_user_switch()
	_storage_isolation()
	await _ui_rules()
	if failures.is_empty():
		print("TRANSLATOR_TARGET_SMOKE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr("TRANSLATOR_TARGET_FAIL " + str(failure))
		quit(1)


func _state_rules() -> void:
	var fake := FakeNative.new()
	fake.statuses = {"vi": "ACTIVE", "ja": "ACTIVE", "en": "PENDING_REVIEW"}
	var state: TranslatorCertState = STATE.new()
	state.persist = false
	state.bind_native_exam(fake)

	_check("active_targets_only_native", state.active_native_targets() == ["vi", "ja"], state.active_native_targets())
	_check("pending_target_excluded", not state.target_allowed("en"), state.native_status_for("en"))
	_check("missing_target_excluded", not state.target_allowed("de"), state.native_status_for("de"))
	_check("first_active_target", state.first_active_target() == "vi", state.first_active_target())
	_check("swap_into_pending_blocked", not bool(state.swap_result("en->vi").get("ok", true)), state.swap_result("en->vi"))
	_check("swap_into_active_allowed", bool(state.swap_result("vi->ja").get("ok", false)) and str(state.swap_result("vi->ja").get("direction", "")) == "ja->vi", state.swap_result("vi->ja"))
	_check("swap_same_language_blocked", not bool(state.swap_result("en->en").get("ok", true)), state.swap_result("en->en"))

	var unbound: TranslatorCertState = STATE.new()
	unbound.persist = false
	_check("unbound_targets_empty", unbound.active_native_targets().is_empty(), unbound.active_native_targets())
	_check("unbound_gate_closed", not bool(unbound.native_gate_for("vi").get("ok", true)), unbound.native_gate_for("vi"))
	_check("unbound_exam_closed", not bool(unbound.exam_guard("en->vi").get("ok", true)), unbound.exam_guard("en->vi"))
	_check("unbound_swap_closed", not bool(unbound.swap_result("en->vi").get("ok", true)), unbound.swap_result("en->vi"))

	var to_vi: Dictionary = state.apply_result("en->vi", {"decision": TT.DECISION_PASS, "score": 90.0}, 1000)
	_check("pass_into_active_issues", bool(to_vi.get("activated", false)) and state.status("en->vi") == TT.STATUS_ACTIVE, to_vi)
	var to_ja: Dictionary = state.apply_result("en->ja", {"decision": TT.DECISION_PASS, "score": 88.0}, 1000)
	_check("pass_into_second_active_issues", bool(to_ja.get("activated", false)), to_ja)
	var to_de: Dictionary = state.apply_result("en->de", {"decision": TT.DECISION_PASS, "score": 99.0}, 1000)
	_check("pass_into_missing_native_blocked", bool(to_de.get("blocked", false)) and not bool(to_de.get("activated", true)), to_de)
	_check("missing_native_no_cert", state.status("en->de") == TT.STATUS_NONE and state.cert_code("en->de").is_empty(), state.record_for("en->de"))
	var to_en: Dictionary = state.apply_result("ja->en", {"decision": TT.DECISION_PASS, "score": 99.0}, 1000)
	_check("pass_into_pending_native_blocked", bool(to_en.get("blocked", false)) and not bool(to_en.get("activated", true)), to_en)
	_check("pending_native_no_cert", state.status("ja->en") == TT.STATUS_NONE and state.cert_code("ja->en").is_empty(), state.record_for("ja->en"))

	fake.statuses["de"] = "NOT_STARTED"
	_check("exam_guard_missing_native", not bool(state.exam_guard("en->de").get("ok", true)), state.exam_guard("en->de"))
	_check("exam_guard_native_active", bool(state.exam_guard("vi->ja").get("ok", false)), state.exam_guard("vi->ja"))


func _preview_and_user_switch() -> void:
	var exam: LanguageExamState = LSTATE.new()
	exam.persist = false
	exam.initialize("target_smoke_user", false)
	var state: TranslatorCertState = STATE.new()
	state.persist = false
	state.bind_native_exam(exam)

	exam.set_preview_status("vi", LT.STATUS_ACTIVE)
	_check("preview_not_native_proof", state.native_status_for("vi") != LT.STATUS_ACTIVE, state.native_status_for("vi"))
	_check("preview_targets_empty", state.active_native_targets().is_empty(), state.active_native_targets())
	_check("preview_exam_closed", not bool(state.exam_guard("en->vi").get("ok", true)), state.exam_guard("en->vi"))
	exam.set_preview_status("vi", LT.STATUS_NOT_STARTED)

	var started: Dictionary = exam.start_attempt("vi", 24680)
	_check("vi_attempt_starts", bool(started.get("ok", false)), started)
	if not bool(started.get("ok", false)):
		return
	var paper: Dictionary = started.get("paper", {})
	var stamp: int = exam.now()
	var submitted: Dictionary = exam.submit("vi", paper, NativeBank.all_correct_answers(paper), {
		"started_at": stamp - 1200,
		"submitted_at": stamp,
		"completion_duration_seconds": 1200,
		"tab_or_screen_blur_count": 0,
		"submitted_by_timeout": false,
	})
	_check("vi_evidence_pass", bool(submitted.get("ok", false)) and exam.native_evidence_status("vi") == LT.STATUS_ACTIVE, submitted)
	_check("real_native_only_target", state.active_native_targets() == ["vi"], state.active_native_targets())
	_check("real_native_exam_open", bool(state.exam_guard("en->vi").get("ok", false)), state.exam_guard("en->vi"))
	_check("reverse_target_closed", not bool(state.exam_guard("vi->en").get("ok", true)), state.exam_guard("vi->en"))

	exam.set_current_user("target_smoke_other")
	_check("switch_user_targets_empty", state.active_native_targets().is_empty(), state.active_native_targets())
	_check("switch_user_gate_closed", not bool(state.exam_guard("en->vi").get("ok", true)), state.exam_guard("en->vi"))


## Hồ sơ chứng chỉ Dịch giả lưu theo user_id: đổi tài khoản không thấy chứng chỉ cũ.
func _storage_isolation() -> void:
	var first: TranslatorCertState = STATE.new()
	first.initialize("tgt_iso_a")
	first.set_status("en->vi", TT.STATUS_ACTIVE, "Kiểm thử cách ly")
	var second: TranslatorCertState = STATE.new()
	second.initialize("tgt_iso_b")
	_check("storage_path_per_user", first._save_path() == "user://translator_cert_tgt_iso_a.json" and second._save_path() == "user://translator_cert_tgt_iso_b.json", [first._save_path(), second._save_path()])
	_check("storage_rejects_other_user", not second._adopt_payload({"user_id": "tgt_iso_a", "records": {"en->vi": {"status": TT.STATUS_ACTIVE}}}), second.active_pairs())
	_check("storage_accepts_own_user", second._adopt_payload({"user_id": "tgt_iso_b", "records": {"en->vi": {"status": TT.STATUS_ACTIVE}}}) and second.status("en->vi") == TT.STATUS_ACTIVE, second.record_for("en->vi"))
	second.set_user("tgt_iso_a")
	_check("storage_switch_reloads_own", second.user_id == "tgt_iso_a", second.user_id)


func _ui_rules() -> void:
	var all_active := FakeNative.new()
	for entry in TT.LANGUAGES:
		all_active.statuses[str((entry as Dictionary).get("code", ""))] = "ACTIVE"
	var all_state: TranslatorCertState = STATE.new()
	all_state.persist = false
	all_state.bind_native_exam(all_active)

	var host := Control.new()
	host.size = Vector2(360, 720)
	host.custom_minimum_size = Vector2(360, 720)
	get_root().add_child(host)
	var view: MTranslatorCertView = VIEW.new()
	var fake_app := FakeApp.new()
	fake_app.size = Vector2(360, 720)
	host.add_child(fake_app)
	host.add_child(view)
	view.app = fake_app
	view.state = all_state
	view.size = Vector2(324, 720)

	for entry in TT.LANGUAGES:
		var code := str((entry as Dictionary).get("code", ""))
		var option: OptionButton = view._language_option(code, Callable())
		host.add_child(option)
		await process_frame
		_check("option_no_ellipsis_%s" % code, not option.clip_text and option.fit_to_longest_item, option)
		_check("option_fits_360_%s" % code, option.get_combined_minimum_size().x <= 324.5, option.get_combined_minimum_size())
		option.queue_free()

	var all_picker: OptionButton = view._language_option("vi", Callable(), all_state.active_native_targets())
	_check("all_targets_listed", all_picker.item_count == TT.language_codes().size(), all_picker.item_count)
	all_picker.queue_free()

	var limited := FakeNative.new()
	limited.statuses = {"vi": "ACTIVE", "ja": "ACTIVE", "en": "PENDING_REVIEW"}
	var limited_state: TranslatorCertState = STATE.new()
	limited_state.persist = false
	limited_state.bind_native_exam(limited)
	var limited_picker: OptionButton = view._language_option("vi", Callable(), limited_state.active_native_targets())
	var texts: Array = []
	for index in limited_picker.item_count:
		texts.append(limited_picker.get_item_text(index))
	_check("limited_target_count", limited_picker.item_count == 2, texts)
	_check("limited_excludes_pending", not str(texts).contains("EN · Tiếng Anh"), texts)
	limited_picker.queue_free()

	var empty := FakeNative.new()
	var empty_state: TranslatorCertState = STATE.new()
	empty_state.persist = false
	empty_state.bind_native_exam(empty)
	var locked_picker: OptionButton = view._language_option("vi", Callable(), empty_state.active_native_targets())
	_check("no_native_locked_picker", locked_picker.disabled and locked_picker.item_count == 1, locked_picker.get_item_text(0) if locked_picker.item_count > 0 else "")
	locked_picker.queue_free()

	view.state = limited_state
	view.source_lang = "en"
	view.target_lang = "en"
	view._ensure_valid_target()
	_check("invalid_target_autoswitches", view.target_lang in ["vi", "ja"] and view.target_lang != view.source_lang, [view.source_lang, view.target_lang])

	view.state = limited_state
	view.source_lang = "en"
	view.target_lang = "vi"
	fake_app.toasts.clear()
	view._swap()
	_check("swap_ui_blocked_keeps_direction", view.source_lang == "en" and view.target_lang == "vi", [view.source_lang, view.target_lang])
	_check("swap_ui_blocked_warns", not fake_app.toasts.is_empty() and str(fake_app.toasts[-1]).contains("Không thể đảo chiều"), fake_app.toasts)

	var both := FakeNative.new()
	both.statuses = {"vi": "ACTIVE", "en": "ACTIVE"}
	var both_state: TranslatorCertState = STATE.new()
	both_state.persist = false
	both_state.bind_native_exam(both)
	view.state = both_state
	view.source_lang = "en"
	view.target_lang = "vi"
	view._swap()
	await process_frame
	_check("swap_ui_allowed", view.source_lang == "vi" and view.target_lang == "en", [view.source_lang, view.target_lang])

	view.state = limited_state
	view.selected_direction = "en->de"
	view.mode = "exam"
	view.paper = {"items": []}
	fake_app.toasts.clear()
	view._start_exam()
	await process_frame
	_check("direct_start_fail_closed", view.mode == "list", view.mode)
	_check("direct_start_warns", not fake_app.toasts.is_empty() and str(fake_app.toasts[-1]).contains("Không mở bài thi"), fake_app.toasts)

	view.state = limited_state
	view.selected_direction = "en->de"
	view.mode = "exam"
	view.paper = {"items": []}
	view.answers = {}
	view.started_at = CertEngine.now_unix() - 200
	fake_app.toasts.clear()
	view._submit_exam(true)
	await process_frame
	_check("direct_submit_fail_closed", view.mode == "list", view.mode)
	_check("direct_submit_warns", not fake_app.toasts.is_empty() and str(fake_app.toasts[-1]).contains("Không nộp bài"), fake_app.toasts)
	_check("direct_submit_no_cert", limited_state.status("en->de") == TT.STATUS_NONE and limited_state.cert_code("en->de").is_empty(), limited_state.record_for("en->de"))

	host.queue_free()
