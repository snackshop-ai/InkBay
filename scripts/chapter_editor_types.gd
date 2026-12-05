class_name ChapterEditorTypes
extends RefCounted

## Hình dạng dữ liệu thuần cho màn Viết chương (NOVEL / COMIC).
## Kinh tế khép kín 100 INK = 1 Pi: lớp này không cộng, không in và không hoàn INK.
## Giá chương chỉ là giá trị tác giả nhập, không phụ thuộc giá mặc định của bộ truyện.

const NOVEL := "NOVEL"
const COMIC := "COMIC"

const INK_PER_PI := 100.0
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 365
const MAX_UNLOCK_INK := 100000
const MAX_COMIC_PAGES := 60

static func format_of(story: Dictionary) -> String:
	var value := str(story.get("format", "")).strip_edges().to_upper()
	if value == COMIC or bool(story.get("is_comic", false)):
		return COMIC
	return NOVEL


## Ngôn ngữ gốc của bộ truyện (không phải ngôn ngữ giao diện).
static func original_language_of(story: Dictionary) -> String:
	var code := str(story.get("original_language", story.get("source_language", "vi"))).strip_edges().to_lower()
	return code if not code.is_empty() else "vi"


static func next_index(chapters: Array) -> int:
	var highest := 0
	for raw in chapters:
		if typeof(raw) == TYPE_DICTIONARY:
			highest = maxi(highest, int((raw as Dictionary).get("index", 0)))
	return highest + 1


static func chapter_at(chapters: Array, index: int) -> Dictionary:
	for raw in chapters:
		if typeof(raw) == TYPE_DICTIONARY and int((raw as Dictionary).get("index", 0)) == index:
			return raw as Dictionary
	return {}


static func blank_draft(story: Dictionary, previous_chapter: Dictionary, index: int) -> Dictionary:
	var format := format_of(story)
	var suggested := maxi(0, int(previous_chapter.get("unlock_price_ink", previous_chapter.get("price", 0))))
	return {
		"story_id": str(story.get("id", "")),
		"index": maxi(1, index),
		"title": "",
		"format": format,
		"story_status_choice": "",
		"unlock_price_ink": suggested,
		"body_text": "",
		"images": [],
		"previous_index": int(previous_chapter.get("index", 0)),
		"previous_price_ink": suggested
	}


static func paragraphs(text: String) -> Array:
	var out: Array = []
	for block in text.split("\n", false):
		var paragraph := block.strip_edges()
		if not paragraph.is_empty():
			out.append(paragraph)
	return out


static func body_text(draft: Dictionary) -> String:
	if draft.has("body_text"):
		return str(draft.get("body_text", ""))
	var parts: Array = draft.get("body", [])
	return "\n\n".join(PackedStringArray(parts))


static func word_count(text: String) -> int:
	var clean := text.replace("\n", " ").replace("\t", " ").strip_edges()
	if clean.is_empty():
		return 0
	return clean.split(" ", false).size()


static func char_count(text: String) -> int:
	return text.strip_edges().length()


static func number_text(value: float, code: String = "en", decimals: int = 0) -> String:
	var v := snappedf(absf(value), 0.01)
	var whole := int(floor(v))
	var frac := ""
	var scale := 1
	for _i in decimals:
		scale *= 10
	if decimals > 0:
		var frac_value := int(round((v - float(whole)) * float(scale)))
		if frac_value >= scale:
			whole += 1
			frac_value = 0
		frac = str(frac_value).pad_zeros(decimals)
	var digits := str(whole)
	var grouped := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			grouped += "." if code == "vi" else ","
		grouped += digits[i]
	if decimals > 0:
		grouped += ("," if code == "vi" else ".") + frac
	return ("-" if value < 0.0 else "") + grouped


static func pi_text(ink: int, code: String = "vi") -> String:
	var value := float(maxi(0, ink)) / INK_PER_PI
	if absf(value - roundf(value)) < 0.005:
		return number_text(roundf(value), code, 0)
	return number_text(value, code, 2)


static func price_label(ink: int, code: String) -> String:
	if ink <= 0:
		return WriteChapterStrings.t(code, "Miễn phí")
	return "%s INK · %s Pi" % [number_text(float(ink), code), pi_text(ink, code)]


static func is_page_draft(draft: Dictionary) -> bool:
	return str(draft.get("format", NOVEL)) == COMIC
