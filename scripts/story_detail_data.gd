class_name StoryDetailData
extends RefCounted

const INK_PER_PI := 100.0
const DEFAULT_CHAPTER_PRICE_INK := 10.0
const STAKE_UNLOCK_DISCOUNT := 0.15
const NFT_ALLOWLIST_POINTS := 500.0
const NFT_GUARANTEED_POINTS := 1200.0
const NFT_REFERENCE_PRICE_INK := 200.0
const REPORT_DEPOSIT_INK := 20.0
const REPORT_REWARD_SHARE := 0.20
const REPORT_REFERENCE_DEPOSIT_INK := 1000.0
const TIP_PRESETS_INK := [10, 25, 50, 100]
const NFT_DROP_STORY_IDS := ["s1", "s3", "s6"]
const TRANSLATED_CHAPTER_COUNTS := {"s1": {"en": 4}}
const TRANSLATIONS := {
	"s1": {
		"en": {
			"titles": ["The Light That Never Went Out", "A Man with Wet Shoes", "The List from That Year", "Salt on the Paper"],
			"bodies": {
				1: ["Ha stepped off the bus at four in the morning. The town was still asleep; only the waves kept knocking against the stone shore, as patiently as someone at a locked door. Ten years had passed, yet the harbor still smelled of dried fish and engine oil.", "She followed the familiar hill to the old lighthouse. Its lamp was still turning—slow, golden, and steady—cutting a circle across the sea before giving the darkness back. Someone had replaced the bulb, but no one had repaired the wooden chair where her father used to sit.", "On the twelfth step lay an envelope with no stamp or address. Her name was written in blue ink, the strokes trembling as if the writer had been exhausted. Inside, a salt-blurred page still held one readable line: the coordinates of this very place."],
				2: ["The man in wet shoes arrived just after sunrise. He did not look at the lighthouse; he kept watching the harbor gate, where the tide had left a thin silver line on the stones.", "Ha recognized the coat before she recognized the face. Her father had owned one just like it, though this one carried a fresh tear at the cuff and the smell of rain from somewhere far inland."],
				3: ["The old list contained five names, each crossed out in a different hand. Ha found her father's signature at the bottom, beside a date the town had spent a decade trying to forget.", "By noon, the lighthouse had gone dark for the first time in years. No one admitted to touching the switch."],
				4: ["Salt had eaten through the paper, but not the handwriting. Ha laid the page beside the harbor map and watched the missing marks line up with the lights along the coast.", "Someone had used the lighthouse to send a message. The question was not who had seen it, but who had answered." ]
			}
		}
	}
}

static func translation_chapter_count(story_id: String, language_code: String) -> int:
	var story_counts: Dictionary = TRANSLATED_CHAPTER_COUNTS.get(story_id, {})
	return int(story_counts.get(language_code, 0))

static func has_nft_drop(story_id: String) -> bool:
	return story_id in NFT_DROP_STORY_IDS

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
