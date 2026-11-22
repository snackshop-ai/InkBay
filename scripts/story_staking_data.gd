class_name StoryStakingData
extends RefCounted

const CURRENT_ACCOUNT := "current_account"

static func sample_positions(stories: Array, now: int) -> Array:
	var fixtures := [
		{"story_index": 0, "role": "reader", "amount": 100.0, "days": 3, "remaining_hours": 6, "account": "reader_minh"},
		{"story_index": 3, "role": "reader", "amount": 80.0, "days": 1, "remaining_hours": 22, "account": CURRENT_ACCOUNT},
		{"story_index": 3, "role": "reader", "amount": 120.0, "days": 2, "remaining_hours": 40, "account": CURRENT_ACCOUNT},
		{"story_index": 0, "role": "reader", "amount": 450.0, "days": 14, "remaining_hours": 72, "account": "reader_mai"},
		{"story_index": 1, "role": "reader", "amount": 320.0, "days": 30, "remaining_hours": 96, "account": "reader_lan"},
		{"story_index": 2, "role": "reader", "amount": 250.0, "days": 7, "remaining_hours": 58, "account": "reader_bao"},
		{"story_index": 3, "role": "reader", "amount": 100.0, "days": 7, "remaining_hours": 120, "account": "reader_an"},
		{"story_index": 4, "role": "reader", "amount": 240.0, "days": 14, "remaining_hours": 144, "account": "reader_thu"},
		{"story_index": 3, "role": "author", "amount": 300.0, "days": 30, "remaining_hours": 192, "account": "author_donam"}
	]
	var positions: Array = []
	for fixture_index in fixtures.size():
		var fixture: Dictionary = fixtures[fixture_index]
		var story_index := int(fixture.get("story_index", 0))
		if story_index >= stories.size():
			continue
		var story: Dictionary = stories[story_index]
		var duration_days := int(fixture.get("days", 1))
		var amount := float(fixture.get("amount", 0.0))
		var role := str(fixture.get("role", "reader"))
		var actor := str(fixture.get("account", "community"))
		var unlock_at := now + int(fixture.get("remaining_hours", duration_days * 24)) * 3600
		var start_at := unlock_at - duration_days * 86400
		positions.append({
			"id": "seed_%02d" % (fixture_index + 1),
			"story_id": str(story.get("id", "")),
			"story_title": str(story.get("title", "Tác phẩm")),
			"author": str(story.get("author", "Tác giả")),
			"actor_id": actor,
			"role": role,
			"amount_leaf": amount,
			"duration_days": duration_days,
			"start_at": start_at,
			"unlock_at": unlock_at,
			"status": "active",
			"refunded_at": 0
		})
	return positions
