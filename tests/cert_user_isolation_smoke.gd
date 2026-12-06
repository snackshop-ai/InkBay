extends SceneTree

## Cô lập lưu trữ theo user_id cho 4 kho chứng chỉ:
## - ReviewerCertState / ModeratorCertState: đỗ ở A, đổi sang B phải rỗng,
##   quay lại A phải khôi phục;
## - EvaluationCertState: ACTIVE ở A không rò sang B;
## - LanguageExamState: bản lưu bài thi A không rò sang B, và preview ACTIVE
##   không tạo bằng chứng NATIVE.
## Chạy: Summer.exe --headless --path <project> -s res://tests/cert_user_isolation_smoke.gd

const ReviewerState := preload("res://scripts/reviewer_cert_state.gd")
const ModeratorState := preload("res://scripts/moderator_cert_state.gd")
const EvaluationState := preload("res://scripts/evaluation_cert_state.gd")
const LanguageExamState := preload("res://scripts/language_exam_state.gd")
const TranslatorState := preload("res://scripts/translator_cert_state.gd")
const RT := preload("res://scripts/reviewer_cert_types.gd")
const MT := preload("res://scripts/moderator_cert_types.gd")
const T := preload("res://scripts/language_exam_types.gd")
const TT := preload("res://scripts/translator_cert_types.gd")

const USER_A := "summer_iso_a"
const USER_B := "summer_iso_b"

var checks: Dictionary = {}


class FakeNative extends RefCounted:
	func native_evidence_status(code: String) -> String:
		return "ACTIVE" if code == "vi" else "NOT_STARTED"

	func status(code: String) -> String:
		return native_evidence_status(code)

	func language_status(code: String) -> String:
		return native_evidence_status(code)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_cleanup()
	_reviewer_isolation()
	_translator_isolation()
	_moderator_isolation()
	_evaluation_isolation()
	_language_exam_isolation()
	_legacy_payload_without_user_id()
	_cleanup()
	var failed := 0
	for key in checks.keys():
		if not bool(checks[key]):
			failed += 1
			print("CERT_ISO_FAIL " + str(key))
	print("CERT_ISO_SMOKE total=%d failed=%d" % [checks.size(), failed])
	quit(0 if failed == 0 else 1)


func _reviewer_isolation() -> void:
	var reviewer := ReviewerState.new()
	reviewer.persist = true
	reviewer.initialize(USER_A)
	reviewer.bind_assessment(FakeNative.new())
	var applied: Dictionary = reviewer.apply_result_for("vi", {"decision": RT.DECISION_PASS, "score": 95.0})
	_check("reviewer_a_issued", bool(applied.get("activated", false)) and reviewer.has_active_for("vi"), str(applied))
	reviewer.set_user(USER_B)
	_check("reviewer_b_isolated", not reviewer.has_active_for("vi"))
	reviewer.set_user(USER_A)
	_check("reviewer_a_restored", reviewer.has_active_for("vi"))


func _translator_isolation() -> void:
	var translator := TranslatorState.new()
	translator.persist = true
	translator.initialize(USER_A)
	translator.set_status("vi->zh", TT.STATUS_ACTIVE, "iso")
	_check("translator_a_active", translator.has_active("vi->zh"))
	translator.set_user(USER_B)
	_check("translator_b_isolated", not translator.has_active("vi->zh"))
	translator.set_user(USER_A)
	_check("translator_a_restored", translator.has_active("vi->zh"))

func _moderator_isolation() -> void:
	var moderator := ModeratorState.new()
	moderator.persist = true
	moderator.initialize(USER_A)
	moderator.bind_assessment(FakeNative.new())
	var applied: Dictionary = moderator.apply_result_for("vi", {"decision": MT.DECISION_PASS, "score": 96.0})
	_check("moderator_a_issued", bool(applied.get("activated", false)) and moderator.has_active_for("vi"), str(applied))
	moderator.set_user(USER_B)
	_check("moderator_b_isolated", not moderator.has_active_for("vi"))
	moderator.set_user(USER_A)
	_check("moderator_a_restored", moderator.has_active_for("vi"))


func _evaluation_isolation() -> void:
	var evaluation := EvaluationState.new()
	evaluation.persist = true
	evaluation.initialize(USER_A)
	evaluation.set_active("vi")
	_check("evaluation_a_active", evaluation.has_active_for("vi"))
	evaluation.set_user(USER_B)
	_check("evaluation_b_isolated", not evaluation.has_active_for("vi"))
	evaluation.set_user(USER_A)
	_check("evaluation_a_restored", evaluation.has_active_for("vi"))


func _language_exam_isolation() -> void:
	var exam := LanguageExamState.new()
	exam.persist = true
	exam.initialize(USER_A, false)
	exam.set_preview_status("vi", T.STATUS_ACTIVE)
	_check("language_exam_a_recorded", exam.status("vi") == T.STATUS_ACTIVE)
	_check("language_exam_preview_not_evidence", exam.native_evidence_status("vi") != T.STATUS_ACTIVE)
	exam.set_current_user(USER_B)
	_check("language_exam_b_isolated", exam.status("vi") != T.STATUS_ACTIVE)
	exam.set_current_user(USER_A)
	_check("language_exam_a_restored", exam.status("vi") == T.STATUS_ACTIVE)


## Bản lưu cũ không có user_id không được kế thừa cho bất kỳ tài khoản nào.
func _legacy_payload_without_user_id() -> void:
	_write_json("user://reviewer_cert_%s.json" % _safe(USER_B), {
		"version": 1,
		"records": {"vi": {"language": "vi", "status": RT.STATUS_ACTIVE, "best_score": 99.0, "attempts": 1, "cert_code": "LEAK-REV"}}
	})
	var reviewer := ReviewerState.new()
	reviewer.persist = true
	reviewer.initialize(USER_B)
	_check("reviewer_legacy_no_userid_rejected", not reviewer.has_active_for("vi"))

	_write_json("user://translator_cert_%s.json" % _safe(USER_B), {
		"version": 2,
		"records": {"vi->zh": {"source_language": "vi", "target_language": "zh", "status": "ACTIVE", "cert_code": "LEAK-TR"}}
	})
	var translator := TranslatorState.new()
	translator.persist = true
	translator.initialize(USER_B)
	_check("translator_legacy_no_userid_rejected", not translator.has_active("vi->zh"))
	_write_json("user://moderator_cert_%s.json" % _safe(USER_B), {
		"version": 2,
		"records": {"vi": {"language": "vi", "status": MT.STATUS_ACTIVE, "tier": 1, "best_score": 99.0, "attempts": 1, "cert_code": "LEAK-MOD"}},
		"profile": {"status": MT.STATUS_ACTIVE, "languages": ["vi"], "tier": 1}
	})
	var moderator := ModeratorState.new()
	moderator.persist = true
	moderator.initialize(USER_B)
	_check("moderator_legacy_no_userid_rejected", not moderator.has_active_for("vi"))

	_write_json("user://evaluation_cert_%s.json" % _safe(USER_B), {
		"version": 1,
		"records": {"vi": {"language": "vi", "status": "ACTIVE", "best_score": 99.0, "attempts": 1, "cert_code": "LEAK-EVAL"}}
	})
	var evaluation := EvaluationState.new()
	evaluation.persist = true
	evaluation.initialize(USER_B)
	_check("evaluation_legacy_no_userid_rejected", not evaluation.has_active_for("vi"))

	_write_json("user://language_exam_%s.json" % _safe(USER_B), {
		"version": 1,
		"records": {"vi": {"language": "vi", "status": T.STATUS_ACTIVE, "retry_available_at": 0, "attempts": [{"score": 95.0, "at": 100, "decision": "pass"}], "seen": []}}
	})
	var exam := LanguageExamState.new()
	exam.persist = true
	exam.initialize(USER_B, false)
	_check("language_exam_legacy_no_userid_rejected", exam.status("vi") != T.STATUS_ACTIVE)


func _write_json(path: String, payload: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()

func _cleanup() -> void:
	for prefix in ["reviewer_cert_", "moderator_cert_", "evaluation_cert_", "language_exam_", "translator_cert_"]:
		for user in [USER_A, USER_B]:
			var path := "user://%s%s.json" % [prefix, _safe(user)]
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _safe(raw_id: String) -> String:
	var safe := ""
	for index in raw_id.length():
		var ch := raw_id.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			safe += ch
		else:
			safe += "_"
	return safe if not safe.is_empty() else "anonymous"


func _check(key: String, ok: bool, _detail: Variant = null) -> void:
	checks[key] = ok