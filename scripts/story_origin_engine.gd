class_name StoryOriginEngine
extends RefCounted

# Hàm thuần cho nguồn gốc tác phẩm và quyền chọn lý do tố cáo bản gốc.
# Không đọc/ghi state, không phát INK.

# ---------------------------------------------------------------- lý do bản gốc

const REASON_CONTENT_POLICY := "CONTENT_POLICY_VIOLATION"
const REASON_COPYRIGHT := "COPYRIGHT_PLAGIARISM"
const REASON_FAKE_SOURCE := "FAKE_WEB2_IMPERSONATION"
const REASON_OTHER := "OTHER_CUSTOM"

const REASON_LABELS := {
	REASON_CONTENT_POLICY: "Vi phạm quy chuẩn nội dung",
	REASON_COPYRIGHT: "Vi phạm bản quyền / Sao chép trái phép",
	REASON_FAKE_SOURCE: "Khai man nguồn giả / Mạo danh chủ sở hữu Web2",
	REASON_OTHER: "Lý do khác (tự nhập)"
}

const REASON_SHORT_LABELS := {
	REASON_CONTENT_POLICY: "Quy chuẩn nội dung",
	REASON_COPYRIGHT: "Bản quyền / sao chép",
	REASON_FAKE_SOURCE: "Nguồn giả / mạo danh",
	REASON_OTHER: "Khác"
}

const REASON_FILTER_LABELS := {
	REASON_CONTENT_POLICY: "Nội dung cấm",
	REASON_COPYRIGHT: "Vi phạm bản quyền",
	REASON_FAKE_SOURCE: "Nguồn giả / mạo danh",
	REASON_OTHER: "Lý do khác"
}

const REASON_ORDER := [REASON_CONTENT_POLICY, REASON_COPYRIGHT, REASON_FAKE_SOURCE, REASON_OTHER]

const LEGACY_REASON_MAP := {
	"Nội dung cấm": REASON_CONTENT_POLICY,
	"Vi phạm quy chuẩn nội dung": REASON_CONTENT_POLICY,
	"Đạo nhái": REASON_COPYRIGHT,
	"Vi phạm bản quyền": REASON_COPYRIGHT,
	"Bản quyền / sao chép": REASON_COPYRIGHT,
	"Khai man nguồn giả / mạo danh chủ sở hữu Web2": REASON_FAKE_SOURCE,
	"Khai man nguon gia": REASON_FAKE_SOURCE,
	"Khác": REASON_OTHER,
	"Lý do khác": REASON_OTHER,
	"Lý do khác (tự nhập)": REASON_OTHER
}

const WEB2_BLOCKED_COPYRIGHT_TEXT := "Tác phẩm đã công khai nguồn Web2 minh bạch nên không áp dụng tố cáo bản quyền thông thường"


static func normalize_reason(reason: Variant) -> String:
	var raw := str(reason).strip_edges()
	if REASON_LABELS.has(raw):
		return raw
	for code in REASON_ORDER:
		if raw == str(REASON_LABELS[code]):
			return code
	if LEGACY_REASON_MAP.has(raw):
		return str(LEGACY_REASON_MAP[raw])
	var lowered := raw.to_lower()
	for key in LEGACY_REASON_MAP.keys():
		if str(key).to_lower() == lowered:
			return str(LEGACY_REASON_MAP[key])
	return ""


static func reason_label(reason: Variant) -> String:
	var code := normalize_reason(reason)
	if code.is_empty():
		return str(reason)
	return str(REASON_LABELS.get(code, code))


static func reason_short_label(reason: Variant) -> String:
	var code := normalize_reason(reason)
	if code.is_empty():
		return str(reason)
	return str(REASON_SHORT_LABELS.get(code, code))


static func reason_filter_label(reason: Variant) -> String:
	var code := normalize_reason(reason)
	if code.is_empty():
		return str(reason)
	return str(REASON_FILTER_LABELS.get(code, code))


static func is_copyright_reason(reason: Variant) -> bool:
	return normalize_reason(reason) == REASON_COPYRIGHT


static func origin_of_story(story: Dictionary) -> String:
	return AuthorPublishTypes.normalize_origin(story.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))


static func is_web2_story(story: Dictionary) -> bool:
	return origin_of_story(story) == AuthorPublishTypes.WEB2_SOURCE


static func source_of_story(story: Dictionary) -> Dictionary:
	var raw: Variant = story.get("web2_source", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return (raw as Dictionary).duplicate(true)


static func reasons_for_origin(origin: Variant) -> Array:
	if AuthorPublishTypes.normalize_origin(origin) == AuthorPublishTypes.WEB2_SOURCE:
		return [REASON_CONTENT_POLICY, REASON_FAKE_SOURCE, REASON_OTHER]
	return [REASON_CONTENT_POLICY, REASON_COPYRIGHT, REASON_OTHER]


static func reasons_for_story(story: Dictionary) -> Array:
	return reasons_for_origin(origin_of_story(story))


static func reason_allowed(origin: Variant, reason: Variant) -> bool:
	var code := normalize_reason(reason)
	if code.is_empty():
		return false
	return reasons_for_origin(origin).has(code)


static func blocked_reason_text(origin: Variant, reason: Variant) -> String:
	if reason_allowed(origin, reason):
		return ""
	if AuthorPublishTypes.normalize_origin(origin) == AuthorPublishTypes.WEB2_SOURCE and is_copyright_reason(reason):
		return WEB2_BLOCKED_COPYRIGHT_TEXT
	var code := normalize_reason(reason)
	if code == REASON_FAKE_SOURCE:
		return "Chỉ áp dụng cho tác phẩm khai báo Nguồn Web2 có dấu hiệu mạo danh/khai man nguồn."
	if code == REASON_COPYRIGHT:
		return "Lý do bản quyền chỉ áp dụng cho tác phẩm Tự sáng tác."
	return "Lý do tố cáo không hợp lệ cho nguồn gốc hiện tại."


static func rights_status_options() -> Array:
	return AuthorPublishTypes.WEB2_RIGHTS_STATUSES.duplicate()


static func _valid_url(url: String) -> bool:
	var trimmed := url.strip_edges()
	if not trimmed.begins_with("https://") or trimmed.length() < 12:
		return false
	if not trimmed.contains("."):
		return false
	if trimmed.contains(" "):
		return false
	return true


## Trả về "" khi hợp lệ, ngược lại là câu lỗi tiếng Việt.
static func validate_source(source: Variant) -> String:
	if typeof(source) != TYPE_DICTIONARY:
		return "Cần điền Khối Minh Bạch Nguồn Gốc Web2."
	var data: Dictionary = source
	var platform := str(data.get("platform", "")).strip_edges()
	if platform.length() < 2:
		return "Nhập tên nền tảng / trang Web2 gốc (ít nhất 2 ký tự)."
	var url := str(data.get("url", "")).strip_edges()
	if not _valid_url(url):
		return "Đường dẫn gốc Web2 phải là URL HTTPS hợp lệ."
	var original_author := str(data.get("original_author", "")).strip_edges()
	if original_author.length() < 2:
		return "Nhập tên tác giả gốc / bút danh trên Web2 (ít nhất 2 ký tự)."
	var rights_status := str(data.get("rights_status", "")).strip_edges()
	if rights_status.is_empty():
		return "Chọn tình trạng quyền đăng."
	if not AuthorPublishTypes.WEB2_RIGHTS_STATUSES.has(rights_status):
		return "Chọn tình trạng quyền đăng trong danh sách hệ thống."
	var note := str(data.get("transparency_note", "")).strip_edges()
	if note.length() > 600:
		return "Ghi chú đối chiếu tối đa 600 ký tự."
	return ""


static func source_payload(source: Dictionary, code: String = "") -> Dictionary:
	return {
		"platform": str(source.get("platform", "")).strip_edges(),
		"url": str(source.get("url", "")).strip_edges(),
		"original_author": str(source.get("original_author", "")).strip_edges(),
		"rights_status": str(source.get("rights_status", "")).strip_edges(),
		"transparency_note": str(source.get("transparency_note", "")).strip_edges(),
		"verification_code": code.strip_edges().to_upper()
	}


static func source_is_declared(source: Dictionary) -> bool:
	return validate_source(source).is_empty()


static func source_rows(source: Dictionary) -> Array:
	var rows: Array = []
	if source.is_empty():
		return rows
	if not str(source.get("platform", "")).strip_edges().is_empty():
		rows.append({"label": "Nền tảng gốc", "value": str(source.get("platform", "")).strip_edges()})
	if not str(source.get("original_author", "")).strip_edges().is_empty():
		rows.append({"label": "Tác giả gốc trên Web2", "value": str(source.get("original_author", "")).strip_edges()})
	if not str(source.get("url", "")).strip_edges().is_empty():
		rows.append({"label": "Liên kết gốc", "value": str(source.get("url", "")).strip_edges()})
	if not str(source.get("rights_status", "")).strip_edges().is_empty():
		rows.append({"label": "Tình trạng quyền đăng", "value": str(source.get("rights_status", "")).strip_edges()})
	if not str(source.get("transparency_note", "")).strip_edges().is_empty():
		rows.append({"label": "Ghi chú đối chiếu", "value": str(source.get("transparency_note", "")).strip_edges()})
	return rows


static func origin_report_rule(origin: Variant) -> String:
	if AuthorPublishTypes.normalize_origin(origin) == AuthorPublishTypes.WEB2_SOURCE:
		return "Nguồn Web2 đã khai báo minh bạch: chỉ nhận tố cáo vi phạm quy chuẩn nội dung hoặc khai man/mạo danh nguồn có bằng chứng."
	return "Tự sáng tác: nhận tố cáo vi phạm bản quyền / sao chép trái phép và vi phạm quy chuẩn nội dung."
