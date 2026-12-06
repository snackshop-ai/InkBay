extends SceneTree

## Hồ sơ → "Chứng chỉ của tôi": ngôn ngữ trọng tâm phải là ngôn ngữ của hồ sơ,
## không phải ngôn ngữ xếp theo chữ cái, và chứng chỉ bản địa chỉ được tính khi
# có bằng chứng thi thật (ACTIVE từ seed/preview không được tính).
## Chạy: Summer.exe --headless --path <project> -s res://tests/profile_cert_focus_smoke.gd

const T := preload("res://scripts/language_exam_types.gd")
const Resolver := preload("res://scripts/certificate_details_resolver.gd")
const Sheet := preload("res://scripts/mobile/certificate_details_sheet.gd")
const Profile := preload("res://scripts/mobile/m_profile.gd")

const UI := "vi"

var failures: Array = []


class FakeExam extends RefCounted:
	var records: Dictionary = {}
	var evidence: Dictionary = {}

	func record_for(code: String) -> Dictionary:
		if records.has(code):
			return records[code]
		return {"language": code, "status": T.STATUS_NOT_STARTED, "attempts": [], "retry_available_at": 0}

	func active_languages() -> Array:
		var out: Array = []
		for code in records.keys():
			if str((records[code] as Dictionary).get("status", "")) == T.STATUS_ACTIVE:
				out.append(str(code))
		out.sort()
		return out

	func native_evidence_status(code: String) -> String:
		if evidence.has(code):
			return str(evidence[code])
		return str(record_for(code).get("status", T.STATUS_NOT_STARTED))

	func can_start(code: String) -> Dictionary:
		if native_evidence_status(code) == T.STATUS_ACTIVE:
			return {"ok": false, "error": T.ERROR_STATUS_LOCKED}
		return {"ok": true, "language": code}


class FakeApp extends Control:
	var language_exam: Variant
	var language_assessment: Variant
	var translator_cert: Variant
	var evaluation_cert: Variant
	var moderator_cert: Variant


func _init() -> void:
	AppLanguage.set_code(UI)

	var blank := _exam({"en": T.STATUS_NOT_STARTED, "ja": T.STATUS_NOT_STARTED, "vi": T.STATUS_NOT_STARTED})
	var view := _view(blank)
	_eq("focus_is_profile_language_not_english", view._certificate_language(), "vi")
	_eq("no_native_count_when_all_not_started", str(view._native_active_languages()), "[]")
	_eq("cert_count_zero_without_evidence", view._cert_count(), 0)

	var vi_active := _exam({"en": T.STATUS_NOT_STARTED, "ja": T.STATUS_NOT_STARTED, "vi": T.STATUS_ACTIVE})
	_eq("focus_keeps_active_profile_language", _view(vi_active)._certificate_language(), "vi")
	_eq("native_count_active_profile_language", _view(vi_active)._cert_count(), 1)

	var ja_only := _exam({"en": T.STATUS_NOT_STARTED, "ja": T.STATUS_ACTIVE, "vi": T.STATUS_NOT_STARTED})
	_eq("focus_uses_active_native_language", _view(ja_only)._certificate_language(), "ja")

	var demo_active := _exam({"en": T.STATUS_ACTIVE, "vi": T.STATUS_NOT_STARTED})
	demo_active.evidence["en"] = T.STATUS_NOT_STARTED
	var demo_view := _view(demo_active)
	_eq("preview_active_not_counted", str(demo_view._native_active_languages()), "[]")
	_eq("preview_active_not_focus", demo_view._certificate_language(), "vi")

	var details: Dictionary = Resolver.build(blank, "vi", {})
	var meta := Sheet._meta(details, "native", "vi", UI)
	_has("native_card_names_profile_language", meta, "Tiếng Việt")
	_no("native_card_no_english", meta, "Tiếng Anh")
	var detail_text := _texts(Sheet._native_detail(details, UI, "vi"))
	_has("native_detail_shows_profile_row", detail_text, "Tiếng Việt")

	if failures.is_empty():
		print("PROFILE_CERT_FOCUS_OK")
		quit(0)
	else:
		print("PROFILE_CERT_FOCUS_FAILED=", failures.size(), " ", failures)
		quit(1)


func _exam(rows: Dictionary) -> FakeExam:
	var exam := FakeExam.new()
	for code in rows.keys():
		exam.records[str(code)] = {
			"language": str(code),
			"status": str(rows[code]),
			"attempts": [],
			"retry_available_at": 0,
		}
	return exam


func _view(exam: FakeExam) -> Control:
	var app := FakeApp.new()
	app.language_exam = exam
	var view := Profile.new()
	view.app = app
	return view


func _texts(root: Node) -> String:
	var out: Array = []
	_collect(root, out)
	return " | ".join(out)


func _collect(node: Node, out: Array) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		_collect(child, out)


func _eq(name: String, actual: Variant, expected: Variant) -> void:
	if actual != expected:
		failures.append("%s: got %s want %s" % [name, actual, expected])


func _has(name: String, haystack: String, needle: String) -> void:
	if not haystack.contains(needle):
		failures.append("%s: missing %s in %s" % [name, needle, haystack])


func _no(name: String, haystack: String, needle: String) -> void:
	if haystack.contains(needle):
		failures.append("%s: unexpected %s in %s" % [name, needle, haystack])
