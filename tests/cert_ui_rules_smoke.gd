extends SceneTree

## Quy tắc hiển thị hộp thoại "Chứng chỉ của tôi":
## - mọi thẻ chứng chỉ chỉ có hai nút Chi tiết và Thi ngay, không liệt kê
##   ngôn ngữ kèm nút riêng trên thẻ;
## - tiêu đề mới: Chứng chỉ kiểm duyệt, Chứng chỉ đánh giá, Chứng chỉ dịch thuật;
## - "Thi ngay" mở trang giới thiệu trước, không vào thẳng bài thi;
## - trang Chi tiết chứng chỉ bản địa chỉ liệt kê ngôn ngữ ACTIVE.
## Chạy: Summer.exe --headless --path <project> -s res://tests/cert_ui_rules_smoke.gd

const T := preload("res://scripts/language_exam_types.gd")
const S := preload("res://scripts/language_exam_strings.gd")
const Resolver := preload("res://scripts/certificate_details_resolver.gd")
const Sheet := preload("res://scripts/mobile/certificate_details_sheet.gd")
const ReviewerState := preload("res://scripts/reviewer_cert_state.gd")
const ModeratorState := preload("res://scripts/moderator_cert_state.gd")

var checks: Dictionary = {}


class FakeExam extends RefCounted:
	var active: Array = ["vi"]
	var records: Dictionary = {}

	func record_for(code: String) -> Dictionary:
		return {
			"language": code,
			"status": T.STATUS_ACTIVE if active.has(code) else T.STATUS_NOT_STARTED,
			"attempts": [],
			"retry_available_at": 0,
		}

	func can_start(code: String) -> Dictionary:
		if active.has(code):
			return {"ok": false, "error": ""}
		return {"ok": true}

	# Kho chứng chỉ vai trò giả: chỉ bản địa ACTIVE, chưa có chứng chỉ vai trò.
	func native_status_for(code: String) -> String:
		return T.STATUS_ACTIVE if active.has(code) else T.STATUS_NOT_STARTED

	func moderation_status_for(_code: String) -> String:
		return "NONE"

	func status_for(_code: String) -> String:
		return "NONE"

	func status_for_target(_code: String) -> String:
		return "NONE"

	func cooldown_remaining_for(_code: String) -> int:
		return 0

	func cooldown_for_target(_code: String) -> int:
		return 0

	func tier_for(_code: String) -> int:
		return 0

	func cert_code(_code: String) -> String:
		return ""


class FakeStaleExam extends FakeExam:
	func record_for(code: String) -> Dictionary:
		return {
			"language": code,
			"status": T.STATUS_NOT_STARTED,
			"attempts": [{"certificate_code": "OLD-CODE", "report": {"total_percent": 96.0}}],
			"retry_available_at": 0,
		}


class FakeDirected extends RefCounted:
	var records: Dictionary = {}
	var codes: Dictionary = {}

	func status(key: String) -> String:
		return str((records.get(key, {}) as Dictionary).get("status", "NONE"))

	func cooldown_remaining(_key: String) -> int:
		return 0

	func active_pairs() -> Array:
		var out: Array = []
		for key in records.keys():
			if str((records[key] as Dictionary).get("status", "")) == T.STATUS_ACTIVE:
				out.append(str(key))
		return out

	func pending_review_pairs() -> Array:
		var out: Array = []
		for key in records.keys():
			if str((records[key] as Dictionary).get("status", "")) == T.STATUS_PENDING_REVIEW:
				out.append(str(key))
		return out

	func cert_code(key: String) -> String:
		return str(codes.get(key, ""))

	func native_status_for(code: String) -> String:
		return T.STATUS_ACTIVE if code == "vi" else T.STATUS_NOT_STARTED


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var exam := FakeExam.new()
	_visible_rules(exam)
	_empty_notes(exam)
	_source_rules()
	_directed_rules(exam)
	_translator_row_rules(exam)
	_stale_exam_rules()
	_gate_state_rules()
	var failed := 0
	for key in checks.keys():
		if not bool(checks[key]):
			failed += 1
			print("CERT_UI_FAIL " + str(key))
	print("CERT_UI_SMOKE total=%d failed=%d" % [checks.size(), failed])
	quit(0 if failed == 0 else 1)


func _visible_rules(exam: FakeExam) -> void:
	var details: Dictionary = Resolver.build(exam, "vi", _stores(exam))
	for kind in ["moderation", "evaluation"]:
		var rows: Array = Sheet._visible_rows(details, kind)
		var only_testable := not rows.is_empty()
		for entry in rows:
			var row: Dictionary = entry
			var status := str(row.get("status", ""))
			var ok := status == T.STATUS_ACTIVE or bool(row.get("can_start_exam", false))
			if not ok:
				only_testable = false
		_check("%s_only_active_or_testable" % kind, only_testable)
	var moderation: Array = Sheet._visible_rows(details, "moderation")
	_check("moderation_shows_vi", moderation.size() == 1 and str((moderation[0] as Dictionary).get("language", "")) == "vi")
	var evaluation: Array = Sheet._visible_rows(details, "evaluation")
	_check("evaluation_shows_only_native_active", evaluation.size() == 1 and str((evaluation[0] as Dictionary).get("language", "")) == "vi")
	var translator: Array = Sheet._visible_rows(details, "translator")
	var translator_ok := true
	for entry in translator:
		if str((entry as Dictionary).get("lock_reason", "")) != "" and str((entry as Dictionary).get("status", "")) != T.STATUS_ACTIVE:
			translator_ok = false
	_check("translator_has_no_dead_take_now", translator_ok)


func _stores(exam: FakeExam) -> Dictionary:
	return {"moderator_cert": exam, "evaluation_cert": exam, "translator_cert": exam}


func _empty_notes(exam: FakeExam) -> void:
	var no_native := FakeExam.new()
	no_native.active = []
	var details: Dictionary = Resolver.build(no_native, "vi", _stores(no_native))
	_check("no_native_rows_hidden", Sheet._visible_rows(details, "moderation").is_empty())
	_check("no_native_note", Sheet._empty_note(details, "moderation", "vi") == S.t("cert_role_locked_language", "vi"))
	var badge: Dictionary = Resolver.build(exam, "vi", {"author": true, "moderator_cert": exam, "evaluation_cert": exam, "translator_cert": exam})
	_check("badge_rows_hidden", Sheet._visible_rows(badge, "evaluation").is_empty())
	_check("badge_note", Sheet._empty_note(badge, "evaluation", "vi") == S.t("cert_role_conflict", "vi"))


func _source_rules() -> void:
	var sheet := FileAccess.get_file_as_string("res://scripts/mobile/certificate_details_sheet.gd")
	_check("translator_detail_code_gated", sheet.contains("if status == T.STATUS_ACTIVE:") and sheet.contains("cert_code_meta"))
	_check("translator_detail_uses_direction_fields", sheet.contains("row.get(\"source\"") and sheet.contains("row.get(\"target\""))
	_check("evaluation_uses_lead_not_count", sheet.contains("S.t(\"cert_evaluation_lead\", ui)"))
	_check("all_cards_share_two_buttons", not sheet.contains("if is_native or is_evaluation:") and sheet.contains("var detail_btn := UiKit.wrap_button") and sheet.contains("var take_btn := UiKit.wrap_button"))
	_check("role_cards_list_only_in_detail", not sheet.contains("_language_card_row("))
	_check("native_detail_active_only", sheet.contains("!= T.STATUS_ACTIVE:"))
	_check("moderation_passes_language", sheet.contains("app.open_moderator_cert(target)"))
	_check("evaluation_opens_intro", sheet.contains("app.open_reviewer_cert(target)"))
	_check("translator_passes_language", sheet.contains("app.open_translator_cert(target)"))
	_check("evaluation_title", S.t("cert_evaluation", "vi") == "Chứng chỉ đánh giá")
	_check("moderation_title", S.t("cert_moderation", "vi") == "Chứng chỉ kiểm duyệt")
	_check("translator_title", S.t("cert_translator", "vi") == "Chứng chỉ dịch thuật")
	var app_source := FileAccess.get_file_as_string("res://scripts/app.gd")
	_check("moderator_route_takes_language", app_source.contains("func show_moderator_cert(language: String = \"\")") and app_source.contains("view.build(self, code)"))
	var mod_source := FileAccess.get_file_as_string("res://scripts/mobile/m_moderator_cert.gd")
	_check("moderator_view_opens_intro", mod_source.contains("func build(p_app: Control, p_language: String = \"\")") and not mod_source.contains("if direct:"))
	_check("moderator_two_buttons", mod_source.contains("\"Chi tiết\"") and mod_source.contains("\"Thi ngay\""))
	_check("moderator_no_language_picker", not mod_source.contains("0/2") and not mod_source.contains("language_picker"))
	var review_source := FileAccess.get_file_as_string("res://scripts/mobile/m_reviewer_cert.gd")
	_check("reviewer_view_opens_intro", review_source.contains("func build(p_app: Control, p_language: String = \"\")") and not review_source.contains("if direct:"))
	_check("reviewer_intro_title", review_source.contains("Chứng chỉ đánh giá") and not review_source.contains("Khảo sát năng lực đánh giá"))
	_check("moderator_intro_title", mod_source.contains("Chứng chỉ kiểm duyệt") and not mod_source.contains("Chứng chỉ Người kiểm duyệt"))
	var translator_source := FileAccess.get_file_as_string("res://scripts/mobile/m_translator_cert.gd")
	_check("translator_intro_title", translator_source.contains("Chứng chỉ dịch thuật") and not translator_source.contains("Chứng chỉ Dịch giả"))
	var translator_components := FileAccess.get_file_as_string("res://scripts/mobile/translator_cert_components.gd")
	_check("translator_header_title", translator_components.contains("Chứng chỉ dịch thuật") and not translator_components.contains("Chứng chỉ Dịch giả"))
	var invite := FileAccess.get_file_as_string("res://scripts/mobile/invite_components.gd")
	_check("profile_code_row_removed", not invite.contains("_own_code_row") and not invite.contains("InvitePersonalCode"))


## Chứng chỉ Dịch giả quản lý theo TỪNG chiều: chỉ chiều đúng mới cấp quyền,
## chiều ngược lại không thay thế được.
func _directed_rules(exam: FakeExam) -> void:
	var forward := FakeDirected.new()
	forward.records = {"en->vi": {"status": "ACTIVE"}}
	var details: Dictionary = Resolver.build(exam, "vi", {"moderator_cert": exam, "evaluation_cert": exam, "translator_cert": forward})
	var row: Dictionary = Resolver.role_row_for(details, "translator", "vi")
	_check("directed_forward_active", str(row.get("status", "")) == T.STATUS_ACTIVE, str(row))
	var reverse := FakeDirected.new()
	reverse.records = {"vi->en": {"status": "ACTIVE"}}
	var reverse_details: Dictionary = Resolver.build(exam, "vi", {"moderator_cert": exam, "evaluation_cert": exam, "translator_cert": reverse})
	var reverse_row: Dictionary = Resolver.role_row_for(reverse_details, "translator", "vi")
	_check("reverse_direction_not_granted", str(reverse_row.get("status", "")) != T.STATUS_ACTIVE, str(reverse_row))
	_check("reverse_direction_can_still_test", bool(reverse_row.get("can_start_exam", false)), str(reverse_row))
	var cert_source := FileAccess.get_file_as_string("res://scripts/mobile/m_translator_cert.gd")
	_check("translator_has_swap_button", cert_source.contains("Đảo chiều") and cert_source.contains("func _swap()"))
	_check("translator_take_now_opens_intro", cert_source.count("func() -> void: _open_direction_sheet(dir_key)") >= 2)
	_check("translator_intro_not_exam_direct", not cert_source.contains("func() -> void: _begin(dir_key)"))
	_check("translator_intro_has_start_button", cert_source.contains("Bắt đầu thi ngay") and cert_source.contains("func _can_start_direction("))
	_check("translator_two_language_pickers", cert_source.count("_language_option(") >= 2, cert_source.count("_language_option("))
	_check("translator_never_autostarts", cert_source.contains("mode := \"list\"") and not cert_source.contains("_start_exam()\n\nfunc build"))
	var types_source := FileAccess.get_file_as_string("res://scripts/translator_cert_types.gd")
	_check("swap_swaps_direction", types_source.contains("static func swap("))
	_check("translator_no_audio", not cert_source.to_lower().contains("audiostream"))
	var state_source := FileAccess.get_file_as_string("res://scripts/translator_cert_state.gd")
	_check("targets_from_evidenced_native", state_source.contains("func active_native_targets(") and state_source.contains("native_evidence_status"))
	_check("target_picker_filtered", cert_source.contains("_language_option(target_lang, pick_target, allowed)"))
	_check("swap_ui_fail_closed", cert_source.contains("state.swap_result(current)"))
	_check("exam_fail_closed", cert_source.contains("func _guard_direction(") and cert_source.contains("state.exam_guard(dir_key)"))
	_check("submit_fail_closed", cert_source.contains("state.apply_result(key, graded)"))
	_check("no_target_ellipsis", cert_source.contains("clip_text = false") and cert_source.contains("fit_to_longest_item = true"))


func _translator_row_rules(exam: FakeExam) -> void:
	var store := FakeDirected.new()
	store.records = {
		"vi->en": {"status": T.STATUS_ACTIVE},
		"vi->zh": {"status": T.STATUS_PENDING_REVIEW},
		"en->zh": {"status": T.STATUS_PENDING_REVIEW},
	}
	store.codes = {
		"vi->en": "TC-VI-EN",
		"vi->zh": "TC-VI-ZH",
		"en->zh": "TC-EN-ZH",
		"ja->zh": "TC-JA-ZH",
	}
	var details: Dictionary = Resolver.build(exam, "vi", {"translator_cert": store})
	var forward := Resolver.role_row_for(details, "translator", "vi", "vi->en")
	_check("translator_vi_en_active", str(forward.get("status", "")) == T.STATUS_ACTIVE and str(forward.get("certificate_code", "")) == "TC-VI-EN", str(forward))
	var pending := Resolver.role_row_for(details, "translator", "vi", "vi->zh")
	_check("translator_pending_code_hidden", str(pending.get("status", "")) == T.STATUS_PENDING_REVIEW and str(pending.get("certificate_code", "")).is_empty(), str(pending))
	var untouched := Resolver.role_row(store, "zh", Resolver.KIND_TRANSLATOR, false, false, "ja->zh")
	_check("translator_not_started_code_hidden", str(untouched.get("status", "")) == T.STATUS_NOT_STARTED and str(untouched.get("certificate_code", "")).is_empty(), str(untouched))
	var same_target: Array = []
	for entry in details.get("translator", []):
		if str((entry as Dictionary).get("target", "")) == "zh":
			same_target.append(str((entry as Dictionary).get("source", "")) + "->" + str((entry as Dictionary).get("target", "")))
	_check("translator_rows_keep_directions", same_target.has("vi->zh") and same_target.has("en->zh") and same_target.size() >= 2, str(same_target))
	var reverse := Resolver.role_row_for(details, "translator", "en", "en->vi")
	_check("translator_reverse_not_granted", str(reverse.get("status", "")) != T.STATUS_ACTIVE, str(reverse))


func _stale_exam_rules() -> void:
	var stale := FakeStaleExam.new()
	var row: Dictionary = Resolver.language_row(stale, "vi", 0)
	_check("language_row_hides_stale_code", str(row.get("certificate_code", "")).is_empty() and float(row.get("score_percent", 0.0)) == 0.0, str(row))


func _gate_state_rules() -> void:
	var reviewer := ReviewerState.new()
	reviewer.persist = false
	_check("reviewer_gate_requires_store", not bool(reviewer.native_gate_for("vi").get("ok", true)))
	var blocked_reviewer: Dictionary = reviewer.apply_result_for("vi", {"decision": "pass", "score": 100.0})
	_check("reviewer_unbound_fail_closed", bool(blocked_reviewer.get("blocked", false)) and reviewer.status_for("vi") != T.STATUS_ACTIVE, str(blocked_reviewer))
	var moderator := ModeratorState.new()
	moderator.persist = false
	_check("moderator_gate_requires_store", not bool(moderator.native_gate_for("vi").get("ok", true)))
	var blocked_moderator: Dictionary = moderator.apply_result_for("vi", {"decision": "pass", "score": 100.0}, 1700000000)
	_check("moderator_unbound_fail_closed", bool(blocked_moderator.get("blocked", false)) and not moderator.has_active_for("vi"), str(blocked_moderator))


func _check(key: String, ok: bool, _detail: Variant = null) -> void:
	checks[key] = ok
