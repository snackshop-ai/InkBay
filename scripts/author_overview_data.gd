class_name AuthorOverviewData
extends RefCounted

const EXAMPLE_ORIGINAL_UNLOCK_INK := {
	"7d": 1280,
	"30d": 5240,
	"all": 32600
}

const TRANSLATION_PERIOD_RATIOS := {
	"7d": 0.12,
	"30d": 0.38,
	"all": 1.0
}

const STORY_UNLOCKS := {
	"s1": 1860,
	"s2": 1240,
	"s5": 970,
	"s6": 680
}

const FOLLOWERS_THIS_WEEK := 128

static func original_unlock_revenue(range_key: String) -> int:
	return int(EXAMPLE_ORIGINAL_UNLOCK_INK.get(range_key, EXAMPLE_ORIGINAL_UNLOCK_INK["all"]))

static func translation_period_ratio(range_key: String) -> float:
	return float(TRANSLATION_PERIOD_RATIOS.get(range_key, 1.0))

static func story_unlock_count(story: Dictionary) -> int:
	var story_id := str(story.get("id", ""))
	if STORY_UNLOCKS.has(story_id):
		return int(STORY_UNLOCKS[story_id])
	return maxi(0, roundi(float(story.get("reads", 0)) / 18.0))
