class_name ValidateChapterUpdate
extends RefCounted

## Rào chắn trước khi Lưu thay đổi một chương đã có trong màn Chỉnh sửa truyện.
## Không kèm bài test, không audio, không phát INK; tỷ giá 100 INK = 1 Pi chỉ để hiển thị.

const TYPES = preload("res://scripts/chapter_editor_types.gd")
const EDIT_TYPES = preload("res://scripts/edit_story_chapter_types.gd")
const PAGES = preload("res://scripts/validate_comic_page_dimensions.gd")
const STRINGS = preload("res://scripts/edit_story_chapter_strings.gd")

const MIN_TITLE_CHARS := 3
const MAX_TITLE_CHARS := 120
const MIN_NOVEL_CHARS := 80

const AUDIO_KEYS := ["audio", "audio_path", "audio_url", "audio_track", "audio_tracks", "sound", "sound_path", "voice_clip"]


static func validate(chapter_draft: Dictionary, story_available: bool, code: String = "en") -> Dictionary:
	if not story_available:
		return _fail("story", STRINGS.t(code, "Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."))
	var index := int(chapter_draft.get("index", 0))
	if index < 1:
		return _fail("index", STRINGS.t(code, "Số chương không hợp lệ."))
	var title := str(chapter_draft.get("title", "")).strip_edges()
	if title.is_empty():
		return _fail("title", STRINGS.t(code, "Thiếu tiêu đề chương."))
	if title.length() < MIN_TITLE_CHARS:
		return _fail("title", STRINGS.t(code, "Tiêu đề chương cần ít nhất %d ký tự.") % MIN_TITLE_CHARS)
	if title.length() > MAX_TITLE_CHARS:
		return _fail("title", STRINGS.t(code, "Tiêu đề chương tối đa %d ký tự.") % MAX_TITLE_CHARS)
	var parsed := EDIT_TYPES.parsed_price(chapter_draft)
	if not bool(parsed.get("ok", false)):
		var value := int(parsed.get("value", -1))
		if value > TYPES.MAX_UNLOCK_INK:
			return _fail("price", STRINGS.t(code, "Giá mở khóa tối đa %s INK.") % UiKit.token(float(TYPES.MAX_UNLOCK_INK)))
		return _fail("price", STRINGS.t(code, "Giá mở khóa phải là số nguyên không âm."))
	if has_audio(chapter_draft):
		return _fail("audio", STRINGS.t(code, "Chương không được chứa tệp âm thanh."))
	if str(chapter_draft.get("format", TYPES.NOVEL)) == TYPES.COMIC:
		var images: Array = chapter_draft.get("images", [])
		if images.is_empty():
			return _fail("comic_pages", STRINGS.t(code, "Chương tranh cần ít nhất một trang ảnh."))
		if images.size() > TYPES.MAX_COMIC_PAGES:
			return _fail("comic_pages", STRINGS.t(code, "Chương tranh tối đa %d trang.") % TYPES.MAX_COMIC_PAGES)
		var page_check := PAGES.validate_pages(images, code)
		if not bool(page_check.get("ok", false)):
			return _fail("comic_spec", str(page_check.get("message", "")))
		return {"ok": true, "code": "ok", "message": "", "step": 4, "page_check": page_check}
	var body := TYPES.body_text(chapter_draft).strip_edges()
	if body.length() < MIN_NOVEL_CHARS:
		return _fail("novel_body", STRINGS.t(code, "Chương chữ cần nội dung · tối thiểu %d ký tự.") % MIN_NOVEL_CHARS, {"length": body.length()})
	return {"ok": true, "code": "ok", "message": "", "step": 4}


static func has_audio(chapter_draft: Dictionary) -> bool:
	for key in AUDIO_KEYS:
		if not chapter_draft.has(key):
			continue
		var value: Variant = chapter_draft.get(key)
		if typeof(value) == TYPE_ARRAY and not (value as Array).is_empty():
			return true
		if typeof(value) == TYPE_DICTIONARY and not (value as Dictionary).is_empty():
			return true
		if typeof(value) == TYPE_STRING and not str(value).strip_edges().is_empty():
			return true
	return false


static func _fail(code: String, message: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "code": code, "message": message, "step": 4}
	for key in extra.keys():
		out[key] = extra[key]
	return out
