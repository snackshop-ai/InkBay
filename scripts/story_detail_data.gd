class_name StoryDetailData
extends RefCounted

const INK_PER_PI := 100.0
const DEFAULT_CHAPTER_PRICE_INK := 10.0
const STAKE_UNLOCK_DISCOUNT := 0.15
const REPORT_DEPOSIT_INK := 20.0
const REPORT_REWARD_SHARE := 0.20
const REPORT_REFERENCE_DEPOSIT_INK := 1000.0
const TIP_PRESETS_INK := [10, 25, 50, 100]
# Dữ liệu dịch demo theo truyện seed đã được gỡ toàn bộ; hai bảng này chỉ còn
# được nạp bởi bản dịch thật của tác giả/dịch giả qua store.
const TRANSLATED_CHAPTER_COUNTS := {}
const TRANSLATIONS := {}

static func translation_chapter_count(story_id: String, language_code: String) -> int:
	var story_counts: Dictionary = TRANSLATED_CHAPTER_COUNTS.get(story_id, {})
	return int(story_counts.get(language_code, 0))

static func translation_title(story_id: String, language_code: String, chapter_index: int, fallback: String) -> String:
	var story_data: Dictionary = TRANSLATIONS.get(story_id, {})
	var language_data: Dictionary = story_data.get(language_code, {})
	var titles: Array = language_data.get("titles", [])
	var index := chapter_index - 1
	return str(titles[index]) if index >= 0 and index < titles.size() else fallback

static func translation_body(story_id: String, language_code: String, chapter_index: int) -> Array:
	var story_data: Dictionary = TRANSLATIONS.get(story_id, {})
	var language_data: Dictionary = story_data.get(language_code, {})
	var bodies: Dictionary = language_data.get("bodies", {})
	return bodies.get(chapter_index, []).duplicate(true)
