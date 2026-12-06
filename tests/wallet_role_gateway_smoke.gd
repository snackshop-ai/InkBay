extends RefCounted

const GATEWAY := preload("res://scripts/mobile/role_gateway_components.gd")


class FakeCertificate extends RefCounted:
	var active := false
	var suspended := false

	func active_pairs() -> Array:
		return ["en-vi"] if active else []

	func active_languages() -> Array:
		return ["en"] if active else []

	func has_active_cert() -> bool:
		return active


	func status() -> String:
		return ModeratorCertTypes.STATUS_SUSPENDED if suspended else ModeratorCertTypes.STATUS_NONE


class FakeStore extends RefCounted:
	var verified: Array = []

	func translator_reviewer_status() -> Dictionary:
		return {"verified": verified}

	func reviewer_conflict_reason() -> String:
		return "Huy hiệu khóa quyền đánh giá và kiểm duyệt."


class FakeLanguageExam extends RefCounted:
	var active: Array = []

	func active_languages() -> Array:
		return active

	func native_evidence_status(code: String) -> String:
		return "ACTIVE" if active.has(code) else "NOT_STARTED"


class FakeReportCenter extends RefCounted:
	var author := false
	var translator := false

	func has_author_badge() -> bool:
		return author

	func has_translator_badge() -> bool:
		return translator


class FakeApp extends Control:
	var store := FakeStore.new()
	var translator_cert := FakeCertificate.new()
	var moderator_cert := FakeCertificate.new()
	var evaluation_cert := FakeCertificate.new()
	var language_exam := FakeLanguageExam.new()
	var report_center := FakeReportCenter.new()
	var studio_section := ""
	var destination := ""
	var notice_box: VBoxContainer
	var notice_footer: VBoxContainer

	func open_sheet(_title: String, _height: float = 0.0) -> Dictionary:
		var sheet := VBoxContainer.new()
		add_child(sheet)
		notice_box = VBoxContainer.new()
		sheet.add_child(notice_box)
		var footer := VBoxContainer.new()
		sheet.add_child(footer)
		notice_footer = footer
		return {"box": notice_box, "footer": footer}

	func _close_sheets() -> void:
		pass

	func show_studio() -> void:
		destination = "studio:" + studio_section

	func go_tab(key: String) -> void:
		destination = key

	func open_report_center() -> void:
		destination = "report"

	func open_review_center() -> void:
		destination = "review"

	func open_translator_cert() -> void:
		destination = "translator_exam"

	func open_moderator_cert() -> void:
		destination = "moderator_exam"

	func open_language_exam(_language: String = "") -> void:
		destination = "language_exam"


func run() -> Dictionary:
	var previous_language := AppLanguage.code()
	AppLanguage.set_code("vi")
	var checks: Dictionary = {}
	var app := FakeApp.new()
	_check(checks, "button_titles", [GATEWAY._center_title("author"), GATEWAY._center_title("translator"), GATEWAY._center_title("moderator"), GATEWAY._center_title("reviewer")] == ["Trung tâm sáng tác", "Trung tâm dịch thuật", "Trung tâm tố cáo", "Trung tâm đánh giá"])
	var gate := FakeApp.new()
	_check(checks, "status_author_open", _card_badge(gate, "author") == AppLanguage.t("ĐANG MỞ"))
	_check(checks, "status_translator_closed", _card_badge(gate, "translator") == AppLanguage.t("ĐANG ĐÓNG"))
	_check(checks, "status_moderator_closed", _card_badge(gate, "moderator") == AppLanguage.t("ĐANG ĐÓNG"))
	_check(checks, "status_reviewer_closed", _card_badge(gate, "reviewer") == AppLanguage.t("ĐANG ĐÓNG"))
	_check(checks, "status_ambassador_open", _card_badge(gate, "ambassador") == AppLanguage.t("ĐANG MỞ"))
	var closed_text: Array = []
	for role in ["translator", "moderator", "reviewer"]:
		closed_text.append(_card_badge(gate, str(role)))
	_check(checks, "no_certificate_wording_in_badge", not str(closed_text).contains("CHỨNG CHỈ") and not str(closed_text).contains("CẦN"))
	gate.translator_cert.active = true
	_check(checks, "status_translator_open", _card_badge(gate, "translator") == AppLanguage.t("ĐANG MỞ"))
	gate.moderator_cert.active = true
	_check(checks, "status_moderator_open", _card_badge(gate, "moderator") == AppLanguage.t("ĐANG MỞ"))
	gate.language_exam.active = ["vi"]
	_check(checks, "status_reviewer_needs_eval_cert", _card_badge(gate, "reviewer") == AppLanguage.t("ĐANG ĐÓNG"))
	gate.evaluation_cert.active = true
	_check(checks, "status_reviewer_open", _card_badge(gate, "reviewer") == AppLanguage.t("ĐANG MỞ"))
	gate.report_center.author = true
	_check(checks, "status_moderator_closed_by_badge", _card_badge(gate, "moderator") == AppLanguage.t("ĐANG ĐÓNG"))
	_check(checks, "status_reviewer_closed_by_badge", _card_badge(gate, "reviewer") == AppLanguage.t("ĐANG ĐÓNG"))
	gate.free()
	for role in GATEWAY.ROLE_ORDER:
		var card: Control = GATEWAY._card(app, {"key": role, "title": "Vai trò"})
		var buttons := card.find_children("*", "Button", true, false)
		_check(checks, str(role) + "_two_buttons", buttons.size() == 2 and buttons[0].text == "Xem chi tiết" and buttons[1].text == GATEWAY._center_title(role))
		card.free()
	GATEWAY._route(app, "author")
	_check(checks, "author_opens_studio", app.destination == "studio:dashboard")
	app.destination = ""
	GATEWAY._route(app, "translator")
	_check(checks, "translator_missing_blocked", app.destination.is_empty() and _notice_text(app).contains("Chứng chỉ Dịch giả"))
	app.notice_footer.get_child(0).pressed.emit()
	_check(checks, "translator_exam_link", app.destination == "translator_exam")
	app.destination = ""
	app.translator_cert.active = true
	GATEWAY._route(app, "translator")
	_check(checks, "translator_opens_role_selection", app.destination == "studio:localization")
	app.destination = ""
	GATEWAY._route(app, "moderator")
	_check(checks, "moderator_missing_blocked", app.destination.is_empty() and _notice_text(app).contains("Chứng chỉ Kiểm duyệt"))
	app.notice_footer.get_child(0).pressed.emit()
	_check(checks, "moderator_certificate_link", app.destination == "profile")
	app.destination = ""
	app.moderator_cert.suspended = true
	GATEWAY._route(app, "moderator")
	_check(checks, "moderator_suspended_blocked", app.destination.is_empty() and _notice_text(app).contains("đình chỉ"))
	app.moderator_cert.active = true
	app.moderator_cert.suspended = false
	GATEWAY._route(app, "moderator")
	_check(checks, "moderator_opens_report", app.destination == "report")
	app.destination = ""
	GATEWAY._route(app, "reviewer")
	_check(checks, "reviewer_needs_native_cert", app.destination.is_empty() and _notice_text(app).contains("ngôn ngữ bản địa"))
	app.notice_footer.get_child(0).pressed.emit()
	_check(checks, "reviewer_native_exam_link", app.destination == "language_exam")
	app.destination = ""
	app.language_exam.active = ["vi"]
	GATEWAY._route(app, "reviewer")
	_check(checks, "reviewer_missing_blocked", app.destination.is_empty() and _notice_text(app).contains("Chứng chỉ Đánh giá"))
	app.notice_footer.get_child(0).pressed.emit()
	_check(checks, "reviewer_certificate_link", app.destination == "profile")
	app.destination = ""
	app.evaluation_cert.active = true
	GATEWAY._route(app, "reviewer")
	_check(checks, "reviewer_opens_center", app.destination == "review")
	app.destination = ""
	app.report_center.author = true
	GATEWAY._route(app, "reviewer")
	_check(checks, "reviewer_conflict_blocked", app.destination.is_empty() and _notice_text(app).contains("Huy hiệu"))
	GATEWAY._route(app, "moderator")
	_check(checks, "moderator_conflict_blocked", app.destination.is_empty() and _notice_text(app).contains("Huy hiệu"))
	app.free()
	var failures := 0
	for value in checks.values():
		if not bool(value):
			failures += 1
	checks["smoke_total"] = checks.size()
	checks["smoke_failed_count"] = failures
	checks["smoke_passed"] = failures == 0
	AppLanguage.set_code(previous_language)
	return checks


func _notice_text(app: FakeApp) -> String:
	var labels := app.notice_box.find_children("*", "Label", true, false)
	return str(labels[0].text) if not labels.is_empty() else ""


func _card_badge(app: FakeApp, role: String) -> String:
	var card: Control = GATEWAY._card(app, GATEWAY._decorate(app, {"key": role, "title": "Vai trò"}))
	var badge := ""
	for label in card.find_children("*", "Label", true, false):
		var text := str(label.text)
		if text == AppLanguage.t("ĐANG MỞ") or text == AppLanguage.t("ĐANG ĐÓNG"):
			badge = text
	card.free()
	return badge


func _check(checks: Dictionary, key: String, passed: bool) -> void:
	checks[key if passed else "failed_" + key] = passed
