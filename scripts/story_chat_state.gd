class_name StoryChatState
extends RefCounted

## Lưu phòng chat theo storyId trong kho dùng chung của ứng dụng. Không chạm ví và không tạo INK.

const ENGINE := preload("res://scripts/story_chat_engine.gd")
const TYPES := preload("res://scripts/story_chat_types.gd")
const SAVE_PATH := "user://story_chat_rooms.json"

static var _rooms: Dictionary = {}
static var _loaded := false
static var _store: Variant


static func reset() -> void:
	_rooms.clear()
	_loaded = true
	_store = null


static func now_minute() -> int:
	return int(Time.get_unix_time_from_system() / 60.0)


static func ensure_story(story: Dictionary, author_id: String, translator_ids: Array = [], p_store: Variant = null) -> Dictionary:
	_load()
	_bind_store(p_store)
	var story_id := str(story.get("id", ""))
	if story_id.is_empty():
		return {}
	var raw_existing: Variant = _rooms.get(story_id, {})
	var existing: Dictionary = raw_existing if typeof(raw_existing) == TYPE_DICTIONARY else {}
	_rooms[story_id] = ENGINE.create_room(story, existing, author_id, translator_ids)
	return _rooms[story_id]


static func room_for(story_id: String) -> Dictionary:
	_load()
	return _rooms.get(story_id, {})


static func restore_room(story_id: String, room: Dictionary, p_store: Variant = null) -> void:
	_rooms[story_id] = room.duplicate(true)
	if p_store == null:
		return
	_store = p_store
	var raw_rooms: Variant = p_store.get("story_chat_rooms")
	var rooms: Dictionary = (raw_rooms as Dictionary).duplicate(true) if typeof(raw_rooms) == TYPE_DICTIONARY else {}
	rooms[story_id] = room.duplicate(true)
	p_store.set("story_chat_rooms", rooms)


static func persist(p_store: Variant = null) -> bool:
	if p_store != null:
		_store = p_store
	if _store != null and _store.has_method("save_story_chat_rooms"):
		if bool(_store.call("save_story_chat_rooms", _rooms)):
			return true
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_rooms))
	file.close()
	return true


static func _bind_store(p_store: Variant) -> void:
	if p_store == null:
		return
	_store = p_store
	var raw_rooms: Variant = p_store.get("story_chat_rooms")
	if typeof(raw_rooms) != TYPE_DICTIONARY:
		return
	for raw_story_id in (raw_rooms as Dictionary).keys():
		var raw_room: Variant = (raw_rooms as Dictionary)[raw_story_id]
		if typeof(raw_room) == TYPE_DICTIONARY:
			_rooms[str(raw_story_id)] = (raw_room as Dictionary).duplicate(true)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_rooms = parsed


static func viewer_id(current_user_id: String) -> String:
	return current_user_id


static func viewer_name(current_user_id: String) -> String:
	return TYPES.display_name(viewer_id(current_user_id))
