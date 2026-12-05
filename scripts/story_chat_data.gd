class_name StoryChatData
extends RefCounted

static func seed_room(story: Dictionary, _author_id: String, _now_min: int) -> Dictionary:
	return {
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "")),
		"messages": [],
		"members": [],
		"member_count": 0,
		"active_today": 0,
		"next_seq": 1
	}

