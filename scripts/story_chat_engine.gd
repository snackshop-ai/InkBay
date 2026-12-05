class_name StoryChatEngine
extends RefCounted

## Hàm thuần cho phòng chat cộng đồng theo truyện: xác định vai trò, gửi tin,
## trả lời, ghim thông báo của tác giả và mô phỏng tin nhắn đến.
## Không truy cập ví, không đọc/ghi state và không phát sinh INK.

const TYPES := preload("res://scripts/story_chat_types.gd")


static func role_for_viewer(_story: Dictionary, viewer_id: String, author_id: String, translator_ids: Array = []) -> String:
	if viewer_id.is_empty():
		return TYPES.ROLE_READER
	if viewer_id == author_id:
		return TYPES.ROLE_AUTHOR
	if translator_ids.has(viewer_id):
		return TYPES.ROLE_TRANSLATOR
	return TYPES.ROLE_READER


static func create_room(story: Dictionary, seed_room_data: Dictionary, author_id: String, translator_ids: Array = []) -> Dictionary:
	var room: Dictionary = seed_room_data.duplicate(true)
	room["story_id"] = str(story.get("id", room.get("story_id", "story")))
	room["story_title"] = str(story.get("title", room.get("story_title", "Tác phẩm")))
	room["story_author"] = str(story.get("author", room.get("story_author", "Tác giả")))
	room["author_id"] = author_id
	room["translator_ids"] = translator_ids.duplicate()
	var messages: Array = []
	var raw_messages: Variant = room.get("messages", [])
	if typeof(raw_messages) == TYPE_ARRAY:
		for raw_message in raw_messages:
			if typeof(raw_message) == TYPE_DICTIONARY:
				messages.append(raw_message)
	room["messages"] = messages
	var members: Array = []
	var raw_members: Variant = room.get("members", [])
	if typeof(raw_members) == TYPE_ARRAY:
		for raw_member in raw_members:
			if typeof(raw_member) == TYPE_DICTIONARY:
				members.append(raw_member)
	room["members"] = members
	room["member_count"] = maxi(int(room.get("member_count", 0)), members.size())
	if not room.has("active_today"):
		room["active_today"] = 0
	var next_seq := maxi(1, int(room.get("next_seq", 1)))
	for message in messages:
		var pieces := str((message as Dictionary).get("id", "")).split("-msg-")
		if pieces.size() > 1:
			next_seq = maxi(next_seq, int(pieces[pieces.size() - 1]) + 1)
	room["next_seq"] = maxi(next_seq, messages.size() + 1)
	return room


static func normalize_text(raw: String) -> String:
	return raw.strip_edges()


static func validate_message(room: Dictionary, text: String, reply_to: String = "") -> Dictionary:
	if room.is_empty() or str(room.get("story_id", "")).strip_edges().is_empty():
		return {"ok": false, "code": "ROOM_UNAVAILABLE", "message": "Không tìm thấy phòng cộng đồng của truyện này."}
	var clean := normalize_text(text)
	if clean.is_empty():
		return {"ok": false, "code": TYPES.ERROR_EMPTY, "message": "Tin nhắn đang trống."}
	if clean.length() > TYPES.MAX_MESSAGE_CHARS:
		return {
			"ok": false,
			"code": TYPES.ERROR_TOO_LONG,
			"message": "Tin nhắn tối đa %d ký tự." % TYPES.MAX_MESSAGE_CHARS
		}
	if not reply_to.is_empty() and find_message(room, reply_to).is_empty():
		return {"ok": false, "code": TYPES.ERROR_REPLY_MISSING, "message": "Tin nhắn được trả lời không còn trong phòng."}
	return {"ok": true, "code": "", "message": "", "text": clean}


static func send_message(room: Dictionary, sender: Dictionary, text: String, reply_to: String, now_min: int) -> Dictionary:
	var check := validate_message(room, text, reply_to)
	if not bool(check.get("ok", false)):
		return check
	var role := TYPES.normalize_role(sender.get("role", TYPES.ROLE_READER))
	var sender_id := str(sender.get("id", "")).strip_edges()
	if sender_id.is_empty():
		return {"ok": false, "code": "SENDER_MISSING", "message": "Không xác định được tài khoản gửi tin nhắn."}
	var sender_name := str(sender.get("name", "Bạn đọc")).strip_edges()
	if sender_name.is_empty():
		sender_name = "Bạn đọc"
	var seq := int(room.get("next_seq", 1))
	var message_id := "%s-msg-%d" % [str(room.get("story_id", "story")), seq]
	room["next_seq"] = seq + 1
	var entry := {
		"id": message_id,
		"story_id": str(room.get("story_id", "")),
		"sender_id": sender_id,
		"name": sender_name,
		"role": role,
		"text": str(check.get("text", "")),
		"at_minute": now_min,
		"reply_to": reply_to,
		"pinned": false
	}
	(room.get("messages", []) as Array).append(entry)
	_add_member(room, entry)
	_touch_activity(room, now_min)
	return {"ok": true, "code": "", "message": "Đã gửi tin nhắn.", "entry": entry}


static func set_pinned(room: Dictionary, viewer_id: String, author_id: String, message_id: String, pinned: bool) -> Dictionary:
	if viewer_id != author_id:
		return {"ok": false, "code": TYPES.ERROR_NOT_AUTHOR, "message": "Chỉ tác giả của bộ truyện mới được ghim thông báo."}
	var target := find_message(room, message_id)
	if target.is_empty():
		return {"ok": false, "code": TYPES.ERROR_MESSAGE_MISSING, "message": "Không tìm thấy tin nhắn cần ghim."}
	if pinned and TYPES.MAX_PINNED > 0:
		for message in room.get("messages", []):
			(message as Dictionary)["pinned"] = false
		target["pinned"] = true
	else:
		target["pinned"] = false
	return {"ok": true, "code": "", "message": "Đã ghim thông báo." if pinned else "Đã bỏ ghim thông báo.", "entry": target}


static func find_message(room: Dictionary, message_id: String) -> Dictionary:
	for message in room.get("messages", []):
		if str((message as Dictionary).get("id", "")) == message_id:
			return message
	return {}


static func pinned_messages(room: Dictionary) -> Array:
	var out: Array = []
	for message in room.get("messages", []):
		if bool((message as Dictionary).get("pinned", false)):
			out.append(message)
	return out


static func reply_preview(room: Dictionary, message_id: String) -> Dictionary:
	var target := find_message(room, message_id)
	if target.is_empty():
		return {}
	var text := str(target.get("text", "")).strip_edges()
	if text.length() > 72:
		text = text.substr(0, 69) + "…"
	return {"name": str(target.get("name", "Thành viên")), "text": text}


static func time_label(now_min: int, at_min: int) -> String:
	var diff := maxi(0, now_min - at_min)
	if diff < 1:
		return "Vừa xong"
	if diff < 60:
		return "%d phút trước" % diff
	if diff < 1440:
		return "%d giờ trước" % floori(diff / 60.0)
	if diff < 2880:
		return "Hôm qua"
	return "%d ngày trước" % floori(diff / 1440.0)


static func member_count(room: Dictionary) -> int:
	return maxi(int(room.get("member_count", 0)), (room.get("members", []) as Array).size())


static func active_today(room: Dictionary) -> int:
	return maxi(0, int(room.get("active_today", 0)))


static func latest_author_message(room: Dictionary, author_id: String) -> Dictionary:
	var latest: Dictionary = {}
	for message in room.get("messages", []):
		var entry: Dictionary = message
		if str(entry.get("sender_id", "")) == author_id:
			latest = entry
	return latest


static func _add_member(room: Dictionary, entry: Dictionary) -> void:
	var sender_id := str(entry.get("sender_id", ""))
	if sender_id.is_empty():
		return
	var members: Array = room.get("members", [])
	for member in members:
		if str((member as Dictionary).get("id", "")) == sender_id:
			return
	members.append({
		"id": sender_id,
		"name": str(entry.get("name", "Thành viên")),
		"role": TYPES.normalize_role(entry.get("role", TYPES.ROLE_READER))
	})
	room["members"] = members
	room["member_count"] = maxi(int(room.get("member_count", 0)) + 1, members.size())


static func _touch_activity(room: Dictionary, now_min: int) -> void:
	var day := floori(float(now_min) / 1440.0)
	if int(room.get("last_active_day", day)) != day:
		room["last_active_day"] = day
		room["active_today"] = 1
	else:
		room["active_today"] = int(room.get("active_today", 0)) + 1
