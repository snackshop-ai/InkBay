class_name EditStoryChapterTypes
extends RefCounted

## Dữ liệu thuần cho Mục 04 "Lựa chọn chương" của màn Chỉnh sửa truyện.
## Mỗi bản nháp chương giữ đúng tiêu đề, giá mở khóa và nội dung của chương đang chọn.
## Kinh tế khép kín 100 INK = 1 Pi: lớp này không cộng, không in và không hoàn INK.

const TYPES = preload("res://scripts/chapter_editor_types.gd")
const STRINGS = preload("res://scripts/edit_story_chapter_strings.gd")

const PRICE_CHIPS := [0, 6, 8, 18]

const CHAPTER_WORDS := ["chương", "chapter", "chuong"]


static func format_of(story: Dictionary) -> String:
	return TYPES.format_of(story)


# Sửa chương không đổi tình trạng truyện: giữ nguyên status hiện có của truyện.
static func story_status_for(story: Dictionary) -> String:
	var status := str(story.get("status", "")).strip_edges()
	if status in ["Đang ra", "Hoàn thành"]:
		return status
	return "Đang ra"


static func price_of(chapter: Dictionary) -> int:
	return maxi(0, int(chapter.get("unlock_price_ink", chapter.get("price", 0))))


static func rows(chapters: Array) -> Array:
	var out: Array = []
	var seen := {}
	for raw in chapters:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = raw
		var index := int(chapter.get("index", 0))
		if index < 1:
			continue
		# Một chương chỉ xuất hiện một lần: dữ liệu cũ có thể để lại hai bản ghi
		# cùng số chương, và bản ghi thứ hai không được chen vào bộ chọn.
		if seen.has(index):
			continue
		seen[index] = true
		var title := str(chapter.get("title", "")).strip_edges()
		if title.is_empty():
			title = "Chương %d" % index
		var price := price_of(chapter)
		out.append({
			"index": index,
			"title": title,
			"price": price,
			"free": price <= 0,
			"chapter": chapter
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out


static func number_text(index: int, code: String) -> String:
	return STRINGS.t(code, "Chương %d") % index


## Tiêu đề thuần của chương: bỏ tiền tố "Chương N" / "Chapter N" trùng đúng số
## chương (kể cả lặp nhiều lần do lần lưu trước), rồi bỏ dấu ngăn cách còn dư.
## Chỉ dùng để hiển thị; không sửa tiêu đề đang lưu của chương.
static func plain_title(raw_title: String, index: int, code: String) -> String:
	var title := raw_title.strip_edges()
	for _i in 3:
		var stripped := _strip_own_number(title, index)
		if stripped == title:
			break
		title = stripped
	return title


static func _strip_own_number(title: String, index: int) -> String:
	var lower := title.to_lower()
	for word in CHAPTER_WORDS:
		if not lower.begins_with(word):
			continue
		var rest := title.substr(word.length()).strip_edges()
		var digits := ""
		var position := 0
		while position < rest.length() and rest[position] >= "0" and rest[position] <= "9":
			digits += rest[position]
			position += 1
		if digits.is_empty() or digits.to_int() != index:
			return title
		return _trim_separators(rest.substr(position).strip_edges())
	return title


static func _trim_separators(text: String) -> String:
	var out := text.strip_edges()
	var trimmed := true
	while trimmed and not out.is_empty():
		trimmed = false
		for separator in ["·", ":", "-", "–", "—", "|", ".", ","]:
			if out.begins_with(separator):
				out = out.substr(separator.length()).strip_edges()
				trimmed = true
				break
	return out


## Tiêu đề hiển thị của chương: đúng một số chương ở đầu, không lặp "Chương N".
static func display_title(raw_title: String, index: int, code: String) -> String:
	var number := number_text(index, code)
	var title := plain_title(raw_title, index, code)
	return number if title.is_empty() else "%s · %s" % [number, title]


static func row_label(row: Dictionary, code: String) -> String:
	var price := int(row.get("price", 0))
	var status := STRINGS.t(code, "Miễn phí") if price <= 0 else "%s INK" % TYPES.number_text(float(price), code)
	var title := plain_title(str(row.get("title", "")), int(row.get("index", 0)), code)
	if title.is_empty():
		title = number_text(int(row.get("index", 0)), code)
	if title.length() > 26:
		title = title.substr(0, 25).strip_edges() + "…"
	return "%02d · %s · %s" % [int(row.get("index", 0)), title, status]


static func draft_for_chapter(story: Dictionary, chapter: Dictionary) -> Dictionary:
	var format := format_of(story)
	var index := maxi(1, int(chapter.get("index", 1)))
	var title := str(chapter.get("title", "")).strip_edges()
	if title.is_empty():
		title = "Chương %d" % index
	var price := price_of(chapter)
	var draft := {
		"story_id": str(story.get("id", "")),
		"index": index,
		"title": title,
		"format": format,
		"story_status_choice": story_status_for(story),
		"unlock_price_ink": price,
		"price_text": str(price),
		"body_text": "",
		"images": []
	}
	if format == TYPES.COMIC:
		draft["images"] = (chapter.get("images", []) as Array).duplicate(true)
	else:
		draft["body_text"] = TYPES.body_text(chapter)
	return draft


static func blank_draft(story: Dictionary) -> Dictionary:
	return {
		"story_id": str(story.get("id", "")),
		"index": 1,
		"title": "",
		"format": format_of(story),
		"story_status_choice": story_status_for(story),
		"unlock_price_ink": 0,
		"price_text": "0",
		"body_text": "",
		"images": []
	}


## Giá đọc từ ô nhập: 0 hoặc số nguyên dương, tối đa 100.000 INK. Số thập phân bị chặn.
static func parsed_price(chapter_draft: Dictionary) -> Dictionary:
	var raw := str(chapter_draft.get("price_text", str(int(chapter_draft.get("unlock_price_ink", 0))))).strip_edges()
	if raw.is_empty() or not raw.is_valid_int():
		return {"ok": false, "value": -1}
	var value := raw.to_int()
	if value < 0 or value > TYPES.MAX_UNLOCK_INK:
		return {"ok": false, "value": value}
	return {"ok": true, "value": value}


static func price_label(chapter_draft: Dictionary, code: String) -> String:
	var parsed := parsed_price(chapter_draft)
	if not bool(parsed.get("ok", false)):
		return "—"
	var price := int(parsed.get("value", 0))
	if price <= 0:
		return STRINGS.t(code, "Miễn phí")
	return "%s INK" % TYPES.number_text(float(price), code)


static func pi_label(chapter_draft: Dictionary, code: String) -> String:
	var parsed := parsed_price(chapter_draft)
	if not bool(parsed.get("ok", false)):
		return "—"
	return STRINGS.t(code, "= %s Pi") % TYPES.pi_text(int(parsed.get("value", 0)), code)


static func _page_signature(raw: Variant) -> Array:
	if typeof(raw) != TYPE_DICTIONARY:
		return ["?"]
	var image: Dictionary = raw
	return [
		str(image.get("id", "")),
		str(image.get("label", "")),
		int(image.get("width", 0)),
		int(image.get("height", 0)),
		str(image.get("format", "")),
		int(round(float(image.get("size_kb", 0.0)))),
		str(image.get("path", "")),
		str(image.get("tone", ""))
	]


static func signature(chapter_draft: Dictionary) -> String:
	var images: Array = []
	for raw in chapter_draft.get("images", []):
		images.append(_page_signature(raw))
	return JSON.stringify({
		"index": int(chapter_draft.get("index", 0)),
		"title": str(chapter_draft.get("title", "")).strip_edges(),
		"format": str(chapter_draft.get("format", TYPES.NOVEL)),
		"price": int(chapter_draft.get("unlock_price_ink", 0)),
		"body": TYPES.body_text(chapter_draft).strip_edges(),
		"images": images
	})


static func chapter_signature(chapter: Dictionary, format: String) -> String:
	return signature(draft_for_chapter({"format": format}, chapter))


static func is_dirty(chapter_draft: Dictionary, stored_chapter: Dictionary) -> bool:
	if stored_chapter.is_empty():
		return not str(chapter_draft.get("title", "")).strip_edges().is_empty()
	return signature(chapter_draft) != chapter_signature(stored_chapter, str(chapter_draft.get("format", TYPES.NOVEL)))


static func payload(chapter_draft: Dictionary) -> Dictionary:
	var parsed := parsed_price(chapter_draft)
	var status := str(chapter_draft.get("story_status_choice", "")).strip_edges()
	if not (status in ["Đang ra", "Hoàn thành"]):
		status = "Đang ra"
	return {
		"index": maxi(1, int(chapter_draft.get("index", 1))),
		"title": str(chapter_draft.get("title", "")).strip_edges(),
		"format": str(chapter_draft.get("format", TYPES.NOVEL)),
		"story_status_choice": status,
		"unlock_price_ink": int(parsed.get("value", 0)) if bool(parsed.get("ok", false)) else 0,
		"body_text": TYPES.body_text(chapter_draft),
		"images": (chapter_draft.get("images", []) as Array).duplicate(true)
	}


## Lưu đúng một chương đang chọn qua store.publish_chapter; chương khác giữ nguyên.
static func save(store: NetStore, story_id: String, chapter_draft: Dictionary) -> Dictionary:
	return store.publish_chapter(story_id, payload(chapter_draft))


## store.update_story đồng bộ lại giá mặc định cho các chương cũ chưa có giá riêng.
## Chụp giá của mọi chương khác trước khi lưu hồ sơ truyện để trả nguyên trạng sau đó.
static func price_snapshot(store: NetStore, story_id: String, target_index: int) -> Array:
	var kept: Array = []
	for chapter in store.chapters_of(story_id):
		if int(chapter.get("index", 0)) == target_index:
			continue
		kept.append({
			"chapter": chapter,
			"price": int(chapter.get("price", 0)),
			"unlock_price_ink": int(chapter.get("unlock_price_ink", 0)),
			"has_price_source": chapter.has("price_source"),
			"price_source": str(chapter.get("price_source", ""))
		})
	return kept


static func restore_prices(snapshot: Array) -> void:
	for entry in snapshot:
		var chapter: Dictionary = entry.get("chapter", {})
		if chapter.is_empty():
			continue
		chapter["price"] = int(entry.get("price", 0))
		chapter["unlock_price_ink"] = int(entry.get("unlock_price_ink", 0))
		if bool(entry.get("has_price_source", false)):
			chapter["price_source"] = str(entry.get("price_source", ""))
		else:
			chapter.erase("price_source")


static func page_text(chapter_draft: Dictionary, code: String) -> String:
	if str(chapter_draft.get("format", TYPES.NOVEL)) != TYPES.COMIC:
		var body := TYPES.body_text(chapter_draft)
		return STRINGS.t(code, "%d từ · %d ký tự · %d đoạn") % [
			TYPES.word_count(body), TYPES.char_count(body), TYPES.paragraphs(body).size()
		]
	return STRINGS.t(code, "%d trang ảnh") % (chapter_draft.get("images", []) as Array).size()
