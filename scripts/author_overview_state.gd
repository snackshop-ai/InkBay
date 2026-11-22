class_name AuthorOverviewState
extends RefCounted

const AUTHOR_TRANSLATIONS = preload("res://scripts/author_translation_state.gd")
const OVERVIEW_DATA = preload("res://scripts/author_overview_data.gd")

static func revenue(store: NetStore, author: String, range_key: String) -> Dictionary:
	var hub := AUTHOR_TRANSLATIONS.ensure(store, author)
	var translated_all := 0.0
	for translation in hub.get("translations", []):
		var author_pct := float(translation.get("author_pct", 30.0))
		for chapter in translation.get("chapters", []):
			translated_all += float(chapter.get("gross_leaf", 0.0)) * author_pct / 100.0
	var original_leaf := float(OVERVIEW_DATA.original_unlock_revenue(range_key))
	var translated_leaf := translated_all * OVERVIEW_DATA.translation_period_ratio(range_key)
	var total_leaf := original_leaf + translated_leaf
	var trend := "↑ 8,4% so với kỳ trước" if range_key == "7d" else ("↑ 12,1% so với kỳ trước" if range_key == "30d" else "Tích lũy kể từ khi bắt đầu")
	return {
		"original_leaf": original_leaf,
		"translation_leaf": translated_leaf,
		"total_leaf": total_leaf,
		"reference_pi": total_leaf / 100.0,
		"trend": trend,
		"range": range_key
	}

static func story_unlock_count(story: Dictionary) -> int:
	return OVERVIEW_DATA.story_unlock_count(story)

static func followers_this_week() -> int:
	return OVERVIEW_DATA.FOLLOWERS_THIS_WEEK
