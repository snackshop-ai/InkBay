class_name AuthorStoriesData
extends RefCounted

const RATE_INK_PER_PI := 100.0
const REQUIRED_DEPOSIT_INK := 1000.0
const LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt"},
	{"code": "zh", "label": "Tiếng Trung"},
	{"code": "en", "label": "Tiếng Anh"},
	{"code": "ja", "label": "Tiếng Nhật"},
	{"code": "other", "label": "Khác"}
]
const GENRES := ["Tiên hiệp / Huyền huyễn", "Đô thị / Hiện đại", "Ngôn tình", "Trinh thám / Kinh dị", "Light Novel / Fantasy", "Đời thường"]
const TAGS := ["Hệ thống", "Trọng sinh", "Hài hước", "Cung đấu", "Chữa lành", "Bí ẩn"]
const COVER_PRESETS := [
	{"id": "harbor", "label": "Bến sương", "top": "#637d78", "bottom": "#1a2b2a", "glyph": "潮"},
	{"id": "night", "label": "Đêm tím", "top": "#78618a", "bottom": "#241b32", "glyph": "夜"},
	{"id": "ember", "label": "Tàn lửa", "top": "#bc7859", "bottom": "#422327", "glyph": "火"},
	{"id": "paper", "label": "Giấy cũ", "top": "#b99c68", "bottom": "#51402d", "glyph": "書"}
]

static func language_name(code: String) -> String:
	for item in LANGUAGES:
		if str(item.get("code", "")) == code:
			return str(item.get("label", code))
	return code

static func cover_preset(preset_id: String) -> Dictionary:
	for item in COVER_PRESETS:
		if str(item.get("id", "")) == preset_id:
			return item
	return COVER_PRESETS[0]

static func story_read_count(store: NetStore, story: Dictionary) -> int:
	var story_id := str(story.get("id", ""))
	if store != null:
		var rows: Variant = store.read_stats_data
		if typeof(rows) == TYPE_DICTIONARY and (rows as Dictionary).has(story_id):
			var row: Variant = (rows as Dictionary)[story_id]
			if typeof(row) == TYPE_DICTIONARY:
				return maxi(0, int((row as Dictionary).get("total_reads", 0)))
	return maxi(0, int(story.get("reads", 0)))
