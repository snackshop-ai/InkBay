class_name WriteChapterValidation
extends RefCounted

## Rào chắn trước khi lưu nháp / xuất bản chương. Không kèm bài test và không phát INK.

const TYPES = preload("res://scripts/chapter_editor_types.gd")
const PAGES = preload("res://scripts/validate_comic_page_dimensions.gd")


static func can_save_draft(draft: Dictionary, story_available: bool, code: String = "en") -> Dictionary:
	var errors: Array = []
	if not story_available:
		errors.append(WriteChapterStrings.t(code, "Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."))
	if int(draft.get("index", 0)) < 1:
		errors.append(WriteChapterStrings.t(code, "Số chương phải từ 1 trở lên."))
	return {"ok": errors.is_empty(), "errors": errors, "message": "" if errors.is_empty() else str(errors[0])}


static func validate(draft: Dictionary, existing_count: int, story_available: bool, code: String = "en") -> Dictionary:
	var errors: Array = []
	if not story_available:
		errors.append(WriteChapterStrings.t(code, "Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."))
	var index := int(draft.get("index", 0))
	if index < 1:
		errors.append(WriteChapterStrings.t(code, "Số chương phải từ 1 trở lên."))
	elif index > existing_count + 1:
		errors.append(WriteChapterStrings.t(code, "Số chương phải nối tiếp: tối đa là %d.") % (existing_count + 1))
	if str(draft.get("title", "")).strip_edges().is_empty():
		errors.append(WriteChapterStrings.t(code, "Thiếu tiêu đề chương."))
	if str(draft.get("story_status_choice", "")) not in ["Đang ra", "Hoàn thành"]:
		errors.append(WriteChapterStrings.t(code, "Hãy chọn tình trạng truyện: Đang ra hoặc Hoàn thành."))
	var price := int(draft.get("unlock_price_ink", 0))
	if price < 0 or price > TYPES.MAX_UNLOCK_INK:
		errors.append(WriteChapterStrings.t(code, "Giá mở khóa phải từ 0 đến %s INK.") % UiKit.token(float(TYPES.MAX_UNLOCK_INK)))
	var page_check: Dictionary = {}
	if str(draft.get("format", TYPES.NOVEL)) == TYPES.COMIC:
		var images: Array = draft.get("images", [])
		if images.is_empty():
			errors.append(WriteChapterStrings.t(code, "Chương tranh cần ít nhất một trang ảnh."))
		else:
			page_check = PAGES.validate_pages(images, code)
			if not bool(page_check.get("ok", false)):
				for row in page_check.get("failed", []):
					errors.append(str((row as Dictionary).get("message", "")))
	elif TYPES.body_text(draft).strip_edges().is_empty():
		errors.append(WriteChapterStrings.t(code, "Chương chữ cần nội dung."))
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"message": "" if errors.is_empty() else str(errors[0]),
		"page_check": page_check
	}
