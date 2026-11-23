class_name StoryChatState
extends RefCounted

## Giữ các phòng chat theo storyId trong phiên chạy. Không ghi user://,
## không chạm ví và không tạo INK. Tin nhắn và ghim chỉ phục vụ mô phỏng.

const DATA := preload("res://scripts/story_chat_data.gd")
const ENGINE := preload("res://scripts/story_chat_engine.gd")
const TYPES := preload("res://scripts/story_chat_types.gd")

static var _rooms: Dictionary = {}
static var perspective_id := ""


static func reset() -> void:
	_rooms.clear()
	perspective_id = ""


static func now_minute() -> int:
	return int(Time.get_unix_time_from_system() / 60.0)


static func ensure_story(story: Dictionary, author_id: String, translator_ids: Array = []) -> Dictionary:
	var story_id := str(story.get("id", ""))
	if story_id.is_empty():
		return {}
	if not _rooms.has(story_id):
		var seed_messages := DATA.seed_room(story, author_id, now_minute())
		_rooms[story_id] = ENGINE.create_room(story, seed_messages, author_id, translator_ids)
	else:
		var room: Dictionary = _rooms[story_id]
		room["translator_ids"] = translator_ids.duplicate()
	return _rooms[story_id]


static func room_for(story_id: String) -> Dictionary:
	return _rooms.get(story_id, {})


static func viewer_id(current_user_id: String) -> String:
	return perspective_id if not perspective_id.is_empty() else current_user_id


static func viewer_name(current_user_id: String) -> String:
	return TYPES.display_name(viewer_id(current_user_id))


static func set_perspective(user_id: String) -> void:
	perspective_id = user_id


static func clear_perspective() -> void:
	perspective_id = ""


static func has_perspective() -> bool:
	return not perspective_id.is_empty()