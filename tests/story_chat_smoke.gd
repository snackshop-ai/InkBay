extends RefCounted

## Kiểm thử phòng chat cộng đồng theo truyện và cụm hành động Lưu / Stake / Cộng đồng.
## Chỉ dùng hàm thuần + state trong bộ nhớ, không đọc/ghi user:// và không phát sinh INK.

const TYPES := preload("res://scripts/story_chat_types.gd")
const DATA := preload("res://scripts/story_chat_data.gd")
const ENGINE := preload("res://scripts/story_chat_engine.gd")
const STATE := preload("res://scripts/story_chat_state.gd")

const NOW := 29400000


func run() -> Dictionary:
	var out: Dictionary = {}
	STATE.reset()
	_check_room(out)
	_check_roles(out)
	_check_validation(out)
	_check_send_and_reply(out)
	_check_pinning(out)
	_check_simulation(out)
	_check_isolation(out)
	_check_labels_and_economy(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _story_one() -> Dictionary:
	return {"id": "s1", "title": "Người Giữ Đèn Biển", "author": "Hạ Vũ", "origin": "ORIGINAL_CREATION"}


func _story_two() -> Dictionary:
	return {"id": "s2", "title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "origin": "ORIGINAL_CREATION"}


func _check_room(out: Dictionary) -> void:
	var room := STATE.ensure_story(_story_one(), "author_havu", ["translator_minhanh"])
	_check(out, "room_story_id", str(room.get("story_id", "")) == "s1")
	_check(out, "room_has_seed_messages", (room.get("messages", []) as Array).size() >= 7)
	_check(out, "room_has_pinned_author", not ENGINE.pinned_messages(room).is_empty() and str((ENGINE.pinned_messages(room)[0] as Dictionary).get("role", "")) == TYPES.ROLE_AUTHOR)
	_check(out, "room_member_count", ENGINE.member_count(room) == 128)
	_check(out, "room_active_today", ENGINE.active_today(room) == 37)
	_check(out, "room_ensure_is_stable", STATE.ensure_story(_story_one(), "author_havu", ["translator_minhanh"]).get("messages", []).size() == room.get("messages", []).size())
	_check(out, "room_translator_id_saved", (room.get("translator_ids", []) as Array).has("translator_minhanh"))


func _check_roles(out: Dictionary) -> void:
	var story := _story_one()
	_check(out, "role_author", ENGINE.role_for_viewer(story, "author_havu", "author_havu", ["translator_minhanh"]) == TYPES.ROLE_AUTHOR)
	_check(out, "role_translator", ENGINE.role_for_viewer(story, "translator_minhanh", "author_havu", ["translator_minhanh"]) == TYPES.ROLE_TRANSLATOR)
	_check(out, "role_reader", ENGINE.role_for_viewer(story, "reader_demo", "author_havu", ["translator_minhanh"]) == TYPES.ROLE_READER)
	_check(out, "role_author_other_story_reads", ENGINE.role_for_viewer(_story_two(), "author_havu", "author_tranmoc", []) == TYPES.ROLE_READER)
	_check(out, "display_reader", TYPES.display_name("reader_demo") == "Ngọc Hân")
	_check(out, "display_author", TYPES.display_name("author_havu") == "Hạ Vũ")
	_check(out, "display_fallback", TYPES.display_name_for("unknown", "Bạn đọc") == "Bạn đọc")


func _check_validation(out: Dictionary) -> void:
	var room := STATE.room_for("s1")
	var empty := ENGINE.validate_message(room, "   ", "")
	_check(out, "empty_message_blocked", not bool(empty.get("ok", false)) and str(empty.get("code", "")) == TYPES.ERROR_EMPTY)
	var too_long := ENGINE.validate_message(room, "a".repeat(TYPES.MAX_MESSAGE_CHARS + 1), "")
	_check(out, "too_long_blocked", not bool(too_long.get("ok", false)) and str(too_long.get("code", "")) == TYPES.ERROR_TOO_LONG)
	var missing_reply := ENGINE.validate_message(room, "Xin chào", "missing-id")
	_check(out, "missing_reply_blocked", not bool(missing_reply.get("ok", false)) and str(missing_reply.get("code", "")) == TYPES.ERROR_REPLY_MISSING)
	var valid := ENGINE.validate_message(room, "  Một tin nhắn hợp lệ  ", "")
	_check(out, "valid_message_trimmed", bool(valid.get("ok", false)) and str(valid.get("text", "")) == "Một tin nhắn hợp lệ")


func _check_send_and_reply(out: Dictionary) -> void:
	var room := STATE.room_for("s1")
	var before := (room.get("messages", []) as Array).size()
	var active_before := ENGINE.active_today(room)
	var send_now := STATE.now_minute()
	var sender := {"id": "reader_demo", "name": "Ngọc Hân", "role": TYPES.ROLE_READER}
	var result := ENGINE.send_message(room, sender, "Mình đang thử gửi tin nhắn trong phòng của truyện.", "", send_now)
	_check(out, "send_ok", bool(result.get("ok", false)))
	_check(out, "send_appends", (room.get("messages", []) as Array).size() == before + 1)
	_check(out, "send_role_reader", str((result.get("entry", {}) as Dictionary).get("role", "")) == TYPES.ROLE_READER)
	_check(out, "send_time", int((result.get("entry", {}) as Dictionary).get("at_minute", 0)) == send_now)
	_check(out, "send_active_increment", ENGINE.active_today(room) == active_before + 1)
	_check(out, "send_no_ink_field", not (result.get("entry", {}) as Dictionary).has("ink") and not (result.get("entry", {}) as Dictionary).has("amount_leaf"))
	var pinned_id := str((ENGINE.pinned_messages(room)[0] as Dictionary).get("id", ""))
	var reply := ENGINE.send_message(room, sender, "Mình muốn hỏi thêm về thông báo này.", pinned_id, send_now)
	var reply_entry: Dictionary = reply.get("entry", {})
	_check(out, "reply_ok", bool(reply.get("ok", false)))
	_check(out, "reply_links_target", str(reply_entry.get("reply_to", "")) == pinned_id)
	var preview := ENGINE.reply_preview(room, pinned_id)
	_check(out, "reply_preview_name", str(preview.get("name", "")) == "Hạ Vũ")
	_check(out, "reply_preview_text", not str(preview.get("text", "")).is_empty())


func _check_pinning(out: Dictionary) -> void:
	var room := STATE.room_for("s1")
	var messages: Array = room.get("messages", [])
	var first: Dictionary = messages[0]
	var reader_result := ENGINE.set_pinned(room, "reader_demo", "author_havu", str(first.get("id", "")), true)
	_check(out, "reader_cannot_pin", not bool(reader_result.get("ok", false)) and str(reader_result.get("code", "")) == TYPES.ERROR_NOT_AUTHOR)
	var last: Dictionary = messages[messages.size() - 1]
	var author_pin := ENGINE.set_pinned(room, "author_havu", "author_havu", str(last.get("id", "")), true)
	_check(out, "author_can_pin", bool(author_pin.get("ok", false)))
	_check(out, "only_one_pinned", ENGINE.pinned_messages(room).size() == 1)
	_check(out, "pinned_is_last", str((ENGINE.pinned_messages(room)[0] as Dictionary).get("id", "")) == str(last.get("id", "")))
	var author_unpin := ENGINE.set_pinned(room, "author_havu", "author_havu", str(last.get("id", "")), false)
	_check(out, "author_can_unpin", bool(author_unpin.get("ok", false)) and ENGINE.pinned_messages(room).is_empty())


func _check_simulation(out: Dictionary) -> void:
	var room := STATE.room_for("s1")
	var before := (room.get("messages", []) as Array).size()
	var active_before := ENGINE.active_today(room)
	var sender := DATA.fan_sender(3)
	var result := ENGINE.simulate_incoming(room, sender, DATA.fan_text(2), STATE.now_minute())
	_check(out, "simulate_ok", bool(result.get("ok", false)))
	_check(out, "simulate_appends", (room.get("messages", []) as Array).size() == before + 1)
	_check(out, "simulate_reader_role", str((result.get("entry", {}) as Dictionary).get("role", "")) == TYPES.ROLE_READER)
	_check(out, "simulate_active_increment", ENGINE.active_today(room) == active_before + 1)
	_check(out, "fan_text_not_empty", not DATA.fan_text(0).is_empty() and str(DATA.fan_sender(0).get("name", "")) != "")


func _check_isolation(out: Dictionary) -> void:
	var room_one := STATE.room_for("s1")
	var room_two := STATE.ensure_story(_story_two(), "author_tranmoc", [])
	var one_before := (room_one.get("messages", []) as Array).size()
	var two_before := (room_two.get("messages", []) as Array).size()
	var sender := {"id": "reader_demo", "name": "Ngọc Hân", "role": TYPES.ROLE_READER}
	ENGINE.send_message(room_two, sender, "Chỉ phòng của Mùa Hạ nhận tin này.", "", STATE.now_minute())
	_check(out, "rooms_separate_s2_grows", (room_two.get("messages", []) as Array).size() == two_before + 1)
	_check(out, "rooms_separate_s1_unchanged", (room_one.get("messages", []) as Array).size() == one_before)
	_check(out, "rooms_distinct_ids", str(room_one.get("story_id", "")) != str(room_two.get("story_id", "")))


func _check_labels_and_economy(out: Dictionary) -> void:
	_check(out, "time_now", ENGINE.time_label(NOW, NOW) == "Vừa xong")
	_check(out, "time_minutes", ENGINE.time_label(NOW, NOW - 5) == "5 phút trước")
	_check(out, "time_hours", ENGINE.time_label(NOW, NOW - 65) == "1 giờ trước")
	_check(out, "time_days", ENGINE.time_label(NOW, NOW - 1500) == "Hôm qua")
	_check(out, "pi_ratio", is_equal_approx(TYPES.pi_from_ink(100.0), 1.0) and is_equal_approx(TYPES.ink_from_pi(2.0), 200.0))
	_check(out, "max_message_chars", TYPES.MAX_MESSAGE_CHARS == 500)
	_check(out, "state_perspective_reader", STATE.viewer_id("author_havu") == "author_havu")
	STATE.set_perspective("reader_demo")
	_check(out, "state_perspective_override", STATE.viewer_id("author_havu") == "reader_demo")
	STATE.clear_perspective()


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed