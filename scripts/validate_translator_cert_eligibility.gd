class_name ValidateTranslatorCertEligibility
extends RefCounted

## Cổng thuần cho chứng chỉ Dịch giả theo TỪNG ngôn ngữ (INKBAY).
## Một ngôn ngữ L chỉ mở khóa bài thi / chứng chỉ dịch giả khi bài đánh giá
## ngôn ngữ của chính L đạt ACTIVE. PENDING_REVIEW tạm khóa mở lại bài thi;
## NOT_STARTED hiển thị nút điều hướng nhanh sang bài thi ngôn ngữ L.
## Không đọc/ghi bản lưu và không bao giờ phát sinh INK.

const T = preload("res://scripts/assessment_types.gd")
const CertTypes = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const C = preload("res://scripts/certified_languages.gd")

const ACTION_START_LANGUAGE_EXAM := "start_language_exam"
const ACTION_TAKE_CERT := "take_cert"
const ACTION_NONE := "none"


static func language_gate(language: String, assessment_status: String) -> Dictionary:
	var code := normalize_language(language)
	if code.is_empty():
		return _fail("missing_language", "Thiếu ngôn ngữ cần mở khóa.", "The language to unlock is missing.")
	var status := T.language_status_key(assessment_status)
	if status == T.LANG_ACTIVE:
		return {"ok": true, "code": "language_active", "action": ACTION_NONE, "reason_vi": "", "reason_en": ""}
	if status == T.LANG_PENDING_REVIEW:
		return _fail(
			"language_exam_pending",
			"Bài đánh giá ngôn ngữ %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % T.language_name(code, "vi"),
			"The %s language assessment is pending review, so the exam stays locked." % T.language_name(code, "en")
		)
	return {
		"ok": false,
		"code": "language_exam_required",
		"action": ACTION_START_LANGUAGE_EXAM,
		"reason_vi": "Cần đạt bài đánh giá ngôn ngữ %s trước khi thi chứng chỉ dịch giả." % T.language_name(code, "vi"),
		"reason_en": "Pass the %s language assessment before taking the translator certificate." % T.language_name(code, "en")
	}


static func evaluate(language: String, ctx: Dictionary) -> Dictionary:
	var code := normalize_language(language)
	# Chỉ khóa theo đúng ngôn ngữ đang thi. Không đọc appLanguage, không lấy
	# trạng thái của một nativeLanguage đơn trị khác.
	if bool(ctx.get("same_language_pending", ctx.get("language_pending", false))):
		return _fail(
			"language_exam_pending",
			"Bài đánh giá ngôn ngữ %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % T.language_name(code, "vi"),
			"The %s language assessment is pending review, so the exam stays locked." % T.language_name(code, "en")
		)
	var native_status := str(ctx.get("native_status", ctx.get("assessment_status", T.LANG_NOT_STARTED)))
	var gate := language_gate(code, native_status)
	if not bool(gate.get("ok", false)):
		return gate
	var pair := str(ctx.get("pair", CertTypes.pair_code(code)))
	var cert_status := str(ctx.get("cert_status", CertTypes.STATUS_NONE))
	if cert_status == CertTypes.STATUS_PENDING_REVIEW:
		return _fail(
			"cert_pending_review",
			"Bài thi chứng chỉ dịch giả cho ngôn ngữ này đang chờ hội đồng xét duyệt.",
			"This language's translator certificate exam is pending review."
		)
	if not bool(ctx.get("exam_open", Bank.is_open(pair))):
		return _fail(
			"cert_exam_closed",
			"Bản mô phỏng chưa mở đề chứng chỉ dịch giả cho ngôn ngữ này.",
			"The certificate exam for this language is not open yet."
		)
	return {"ok": true, "code": "ok", "action": ACTION_TAKE_CERT, "reason_vi": "", "reason_en": ""}


static func can_take_certificate(language: String, ctx: Dictionary) -> bool:
	return bool(evaluate(language, ctx).get("ok", false))


static func normalize_language(language: String) -> String:
	var raw := str(language).strip_edges()
	if raw.contains("-") or raw.contains("|"):
		return C.certified_language_of_pair(raw)
	return C.normalize_language(raw)


static func reason_text(gate: Dictionary, ui_code: String = "en") -> String:
	if bool(gate.get("ok", false)):
		return ""
	return AppLanguage.label(ui_code, str(gate.get("reason_vi", "")), str(gate.get("reason_en", "")))


static func _fail(code: String, reason_vi: String, reason_en: String) -> Dictionary:
	return {"ok": false, "code": code, "action": ACTION_NONE, "reason_vi": reason_vi, "reason_en": reason_en}
