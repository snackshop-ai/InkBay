class_name CertificationGate
extends RefCounted

# Cổng quyền thuần cho 4 lớp chứng chỉ. Mọi hàm chỉ đọc certifiedLanguages
# (khóa theo ngôn ngữ ISO) và các ngôn ngữ tác phẩm; không đọc appLanguage,
# không đọc nativeLanguage đơn trị và không đọc/ghi bản lưu.

const C = preload("res://scripts/certified_languages.gd")


static func _result(ok: bool, code: String, message_vi: String, message_en: String, language: String = "", status: String = "") -> Dictionary:
	return {
		"ok": ok,
		"code": code,
		"message_vi": message_vi,
		"message_en": message_en,
		"language": language,
		"status": status
	}


static func _same(value: Variant, first: Variant, second: Variant, first_key: String, second_key: String) -> bool:
	var a: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	var x := str(a.get(first_key, first)).strip_edges()
	var y := str(a.get(second_key, second)).strip_edges()
	if not x.is_empty() and not y.is_empty():
		return x.to_lower() == y.to_lower()
	return false


## Thi chứng chỉ cho đúng examLang. Chỉ chứng chỉ bản địa của examLang được xét;
# nếu bài thi của chính examLang đang PENDING_REVIEW thì khóa thi lại.
static func can_take_exam(cert_map: Dictionary, exam_lang: Variant, kind: String = C.KIND_NATIVE) -> Dictionary:
	var language := C.normalize_language(exam_lang)
	if language.is_empty():
		return _result(false, "missing_language", "Thiếu ngôn ngữ cần thi.", "The exam language is missing.")
	var native_status := C.status(cert_map, language, C.KIND_NATIVE)
	if kind == C.KIND_NATIVE:
		if native_status == C.STATUS_PENDING:
			return _result(false, "language_exam_pending", "Bài đánh giá ngôn ngữ %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % language.to_upper(), "The %s language assessment is pending review, so the exam is locked." % language.to_upper(), language, native_status)
		if native_status == C.STATUS_ACTIVE:
			return _result(false, "language_exam_active", "Chứng chỉ bản địa %s đã ACTIVE." % language.to_upper(), "The %s native certificate is already ACTIVE." % language.to_upper(), language, native_status)
		return _result(true, "ok", "", "", language, native_status)
	if native_status == C.STATUS_PENDING:
		return _result(false, "language_exam_pending", "Bài đánh giá ngôn ngữ %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % language.to_upper(), "The %s language assessment is pending review, so the exam is locked." % language.to_upper(), language, native_status)
	if native_status != C.STATUS_ACTIVE:
		return _result(false, "language_exam_required", "Cần đạt bài đánh giá ngôn ngữ %s trước khi thi chứng chỉ này." % language.to_upper(), "Pass the %s language assessment before taking this certificate." % language.to_upper(), language, native_status)
	var cert_status := C.status(cert_map, language, kind)
	if cert_status == C.STATUS_PENDING:
		return _result(false, "cert_pending_review", "Bài thi %s của %s đang chờ hội đồng xét duyệt." % [_kind_name(kind), language.to_upper()], "The %s certificate exam for %s is pending review." % [_kind_name_en(kind), language.to_upper()], language, cert_status)
	if cert_status == C.STATUS_ACTIVE:
		return _result(false, "cert_active", "Chứng chỉ %s của %s đã ACTIVE." % [_kind_name(kind), language.to_upper()], "The %s certificate for %s is already ACTIVE." % [_kind_name_en(kind), language.to_upper()], language, cert_status)
	return _result(true, "ok", "", "", language, cert_status)


## Nhận việc dịch ĐÚNG chiều originalLanguage -> targetLanguage. Chứng chỉ Dịch
# giả gắn với từng chiều: chiều ngược hoặc ngôn ngữ đích khác không thay thế.
static func can_translate(cert_map: Dictionary, target_lang: Variant, original_lang: Variant = "", viewer: Dictionary = {}, author: Dictionary = {}) -> Dictionary:
	var target := _target_language(target_lang)
	var original := C.normalize_language(original_lang)
	var direction_text := _direction_text(original, target)
	if target.is_empty():
		return _result(false, "missing_target_language", "Thiếu ngôn ngữ đích của bản dịch.", "The translation target language is missing.")
	if not original.is_empty() and original == target:
		return _result(false, "same_language", "Ngôn ngữ gốc và ngôn ngữ đích phải khác nhau.", "The original and target languages must differ.", target)
	if _same_identity(viewer, author):
		return _result(false, "self_translation", "Không thể tự dịch truyện của chính mình.", "You cannot translate your own story.", target)
	var status_value := _direction_status(cert_map, original, target)
	if status_value == C.STATUS_PENDING:
		return _result(false, "cert_pending_review", "Chứng chỉ Dịch giả chiều %s đang chờ duyệt: chưa thể nhận việc." % direction_text, "The translator certificate for %s is pending review." % direction_text, target, status_value)
	if status_value != C.STATUS_ACTIVE:
		return _result(false, "translator_cert_required", "Cần chứng chỉ Dịch giả ACTIVE cho đúng chiều %s." % direction_text, "An ACTIVE translator certificate is required for the direction %s." % direction_text, target, status_value)
	return _result(true, "ok", "", "", target, status_value)


## Chấm đánh giá bản dịch sang targetLanguage. Chỉ chứng chỉ Đánh giá ACTIVE
# của targetLanguage được xét; chứng chỉ của ngôn ngữ gốc không thay thế được.
static func can_review(cert_map: Dictionary, target_lang: Variant, has_author_badge: bool = false, has_translator_badge: bool = false) -> Dictionary:
	var target := _target_language(target_lang)
	if target.is_empty():
		return _result(false, "missing_target_language", "Thiếu ngôn ngữ đích của bản dịch.", "The translation target language is missing.")
	if has_author_badge:
		return _result(false, "conflict_author_badge", "Huy hiệu Tác giả khóa quyền đánh giá để tránh xung đột lợi ích.", "The Author badge blocks evaluation to avoid a conflict of interest.", target)
	if has_translator_badge:
		return _result(false, "conflict_translator_badge", "Huy hiệu Dịch giả khóa quyền đánh giá để tránh xung đột lợi ích.", "The Translator badge blocks evaluation to avoid a conflict of interest.", target)
	var status_value := C.status(cert_map, target, C.KIND_EVALUATION)
	if status_value == C.STATUS_PENDING:
		return _result(false, "evaluation_pending", "Chứng chỉ Đánh giá %s đang chờ duyệt." % target.to_upper(), "The %s evaluation certificate is pending review." % target.to_upper(), target, status_value)
	if status_value != C.STATUS_ACTIVE:
		return _result(false, "evaluation_cert_required", "Cần chứng chỉ Đánh giá ACTIVE cho ngôn ngữ đích %s." % target.to_upper(), "An ACTIVE evaluation certificate is required for the target language %s." % target.to_upper(), target, status_value)
	return _result(true, "ok", "", "", target, status_value)


## Bỏ phiếu kiểm duyệt nội dung có contentLanguage. Chỉ chứng chỉ Kiểm duyệt
# ACTIVE đúng contentLanguage được xét, kèm chống xung đột vai trò.
static func can_moderate(cert_map: Dictionary, content_lang: Variant, has_author_badge: bool = false, has_translator_badge: bool = false, is_reporter: bool = false, is_story_author: bool = false, is_translator: bool = false) -> Dictionary:
	var content := C.normalize_language(content_lang)
	if content.is_empty():
		return _result(false, "missing_content_language", "Thiếu ngôn ngữ của nội dung bị tố cáo.", "The reported content language is missing.")
	if is_reporter:
		return _result(false, "conflict_reporter", "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt.", "The reporter cannot vote on their own report.", content)
	if has_author_badge or is_story_author:
		return _result(false, "conflict_author_badge", "Huy hiệu Tác giả khóa quyền kiểm duyệt để tránh xung đột lợi ích.", "The Author badge blocks moderation to avoid a conflict of interest.", content)
	if has_translator_badge or is_translator:
		return _result(false, "conflict_translator_badge", "Huy hiệu Dịch giả khóa quyền kiểm duyệt để tránh xung đột lợi ích.", "The Translator badge blocks moderation to avoid a conflict of interest.", content)
	var status_value := C.status(cert_map, content, C.KIND_MODERATION)
	if status_value == C.STATUS_PENDING:
		return _result(false, "moderation_pending", "Chứng chỉ Kiểm duyệt %s đang chờ duyệt." % content.to_upper(), "The %s moderation certificate is pending review." % content.to_upper(), content, status_value)
	if status_value != C.STATUS_ACTIVE:
		return _result(false, "moderation_cert_required", "Cần chứng chỉ Kiểm duyệt ACTIVE cho đúng ngôn ngữ nội dung %s." % content.to_upper(), "An ACTIVE moderation certificate is required for the content language %s." % content.to_upper(), content, status_value)
	return _result(true, "ok", "", "", content, status_value)


## Trạng thái chứng chỉ Dịch giả của đúng chiều. Bản đồ ưu tiên khóa theo chiều
# ("en->vi"); bản đồ di sản khóa theo ngôn ngữ đích vẫn đọc được.
static func _direction_status(cert_map: Dictionary, source: String, target: String) -> String:
	var key := _direction_key(source, target)
	var row := _directed_row(cert_map, key)
	if not row.is_empty():
		return C.normalize_status(row.get("translatorStatus", row.get("status", C.STATUS_NONE)))
	var has_directed := false
	for raw in cert_map.keys():
		var name := str(raw)
		if name.contains("->") or name.contains("→") or name.contains("|"):
			has_directed = true
			break
	if has_directed:
		return C.STATUS_NONE
	return C.status(cert_map, target, C.KIND_TRANSLATOR)


static func _direction_key(source: String, target: String) -> String:
	if source.is_empty() or target.is_empty() or source == target:
		return ""
	return "%s->%s" % [source, target]


static func _directed_row(cert_map: Dictionary, key: String) -> Dictionary:
	if key.is_empty():
		return {}
	for raw in cert_map.keys():
		var name := str(raw).strip_edges().to_lower().replace("→", "->").replace("|", "->")
		if name == key:
			var row: Variant = cert_map[raw]
			return row if typeof(row) == TYPE_DICTIONARY else {}
	return {}


static func _direction_text(source: String, target: String) -> String:
	var left := source.to_upper() if not source.is_empty() else "?"
	return "%s → %s" % [left, target.to_upper()]


static func _target_language(value: Variant) -> String:
	var raw := str(value).strip_edges()
	if raw.contains("|") or raw.contains("-"):
		var target := C.certified_language_of_pair(raw)
		if not target.is_empty():
			return target
	return C.normalize_language(raw)


static func _same_identity(viewer: Dictionary, author: Dictionary) -> bool:
	var viewer_id := str(viewer.get("account_id", viewer.get("author_id", viewer.get("id", "")))).strip_edges()
	var author_id := str(author.get("author_id", author.get("id", ""))).strip_edges()
	if not viewer_id.is_empty() and not author_id.is_empty() and viewer_id.to_lower() == author_id.to_lower():
		return true
	var viewer_name := str(viewer.get("author", viewer.get("name", ""))).strip_edges().to_lower()
	var author_name := str(author.get("author", author.get("name", ""))).strip_edges().to_lower()
	if viewer_name.is_empty() or author_name.is_empty():
		return false
	return " ".join(viewer_name.split(" ", false)) == " ".join(author_name.split(" ", false))


static func _kind_name(kind: String) -> String:
	match kind:
		C.KIND_TRANSLATOR:
			return "Dịch giả"
		C.KIND_EVALUATION:
			return "Đánh giá"
		C.KIND_MODERATION:
			return "Kiểm duyệt"
	return "Bản địa"


static func _kind_name_en(kind: String) -> String:
	match kind:
		C.KIND_TRANSLATOR:
			return "translator"
		C.KIND_EVALUATION:
			return "evaluation"
		C.KIND_MODERATION:
			return "moderation"
	return "native"
