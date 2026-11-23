extends RefCounted

## Thành phần giao diện cho cụm hành động và phòng chat cộng đồng theo truyện.

const TYPES := preload("res://scripts/story_chat_types.gd")
const ENGINE := preload("res://scripts/story_chat_engine.gd")


static func action_row(saved: bool, stake_ok: bool, stake_tooltip: String, on_save: Callable, on_stake: Callable, on_community: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var save := UiKit.button("Đã lưu" if saved else "Lưu truyện", false, 9)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.custom_minimum_size = Vector2(0, 38)
	if saved:
		save.add_theme_color_override("font_color", UiKit.OK)
	save.pressed.connect(on_save)
	row.add_child(save)
	var stake := UiKit.button("Stake", stake_ok, 9)
	stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake.custom_minimum_size = Vector2(0, 38)
	stake.disabled = not stake_ok
	if not stake_ok:
		stake.tooltip_text = stake_tooltip
	else:
		stake.pressed.connect(on_stake)
	row.add_child(stake)
	var community := UiKit.button("Cộng đồng", false, 9)
	community.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	community.custom_minimum_size = Vector2(0, 38)
	community.pressed.connect(on_community)
	row.add_child(community)
	return row


static func community_line(room: Dictionary) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiKit.dot(UiKit.OK, 6))
	var text := "Phòng chat theo truyện · %d thành viên · %d hoạt động hôm nay" % [ENGINE.member_count(room), ENGINE.active_today(room)]
	line.add_child(UiKit.label(text, 8, UiKit.MUTED))
	return line


static func room_header(story: Dictionary, room: Dictionary, viewer_role: String, on_simulate: Callable) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.tracked("PHÒNG CHAT CỦA TRUYỆN", 7, UiKit.MUTED, 1))
	head.add_child(UiKit.spacer())
	head.add_child(StoryOriginComponents.origin_badge(story))
	col.add_child(head)
	var title := UiKit.label(str(story.get("title", "Tác phẩm")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(tiny_badge("%d thành viên" % ENGINE.member_count(room), UiKit.INK_2, UiKit.SURFACE))
	chips.add_child(tiny_badge("%d hoạt động hôm nay" % ENGINE.active_today(room), UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(role_chip(viewer_role))
	col.add_child(chips)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	var note := UiKit.wrap("Giao lưu hằng ngày cùng tác giả và độc giả. Phòng chat không thay thế luồng tố cáo bản gốc hay bản dịch.", 8, UiKit.MUTED)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(note)
	var simulate := UiKit.ghost_button("Fan nhắn thử", 8)
	simulate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	simulate.pressed.connect(on_simulate)
	footer.add_child(simulate)
	col.add_child(footer)
	return card


static func pinned_cards(room: Dictionary, can_pin: bool, on_unpin: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var now := _now()
	for message in ENGINE.pinned_messages(room):
		var entry: Dictionary = message
		var card := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(11, 8, 11, 8))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(tiny_badge("THÔNG BÁO GHIM", UiKit.GOLD, UiKit.SURFACE))
		head.add_child(UiKit.spacer())
		head.add_child(UiKit.label("%s · %s" % [str(entry.get("name", "Tác giả")), ENGINE.time_label(now, int(entry.get("at_minute", 0)))], 7, UiKit.WARN_INK))
		col.add_child(head)
		col.add_child(UiKit.wrap(str(entry.get("text", "")), 10, UiKit.INK_2))
		if can_pin:
			var unpin := UiKit.ghost_button("Bỏ ghim", 7)
			unpin.size_flags_horizontal = Control.SIZE_SHRINK_END
			unpin.pressed.connect(func() -> void: on_unpin.call(str(entry.get("id", ""))))
			col.add_child(unpin)
		box.add_child(card)
	return box


static func messages_list(room: Dictionary, viewer_id: String, viewer_role: String, on_reply: Callable, on_pin: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	var now := _now()
	var can_pin := TYPES.normalize_role(viewer_role) == TYPES.ROLE_AUTHOR
	for message in room.get("messages", []):
		var entry: Dictionary = message
		box.add_child(message_bubble(room, entry, str(entry.get("sender_id", "")) == viewer_id, can_pin, now, on_reply, on_pin))
	return box


static func message_bubble(room: Dictionary, entry: Dictionary, is_own: bool, can_pin: bool, now_min: int, on_reply: Callable, on_pin: Callable) -> Control:
	var role := TYPES.normalize_role(entry.get("role", TYPES.ROLE_READER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var bubble := UiKit.panel(UiKit.ACCENT_SOFT if is_own else UiKit.SURFACE, 12, UiKit.ACCENT if is_own else (UiKit.GOLD if role == TYPES.ROLE_AUTHOR else UiKit.LINE), 1, Vector4(10, 8, 10, 8))
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	bubble.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	var name_text := str(entry.get("name", "Thành viên"))
	if is_own:
		name_text += " · bạn"
	head.add_child(UiKit.label(name_text, 9, UiKit.INK, true))
	head.add_child(role_chip(role))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label(ENGINE.time_label(now_min, int(entry.get("at_minute", 0))), 7, UiKit.MUTED))
	col.add_child(head)
	var reply_id := str(entry.get("reply_to", ""))
	if not reply_id.is_empty():
		var preview := ENGINE.reply_preview(room, reply_id)
		if not preview.is_empty():
			var quote := UiKit.panel(UiKit.PAPER_DEEP, 7, Color(0, 0, 0, 0), 0, Vector4(7, 4, 7, 4))
			quote.add_child(UiKit.wrap("↪ %s: %s" % [str(preview.get("name", "")), str(preview.get("text", ""))], 7, UiKit.MUTED))
			col.add_child(quote)
	col.add_child(UiKit.wrap(str(entry.get("text", "")), 10, UiKit.INK))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	var reply := UiKit.ghost_button("Trả lời", 7)
	reply.pressed.connect(func() -> void: on_reply.call(entry))
	actions.add_child(reply)
	if can_pin:
		var pin := UiKit.ghost_button("Bỏ ghim" if bool(entry.get("pinned", false)) else "Ghim", 7)
		pin.pressed.connect(func() -> void: on_pin.call(entry))
		actions.add_child(pin)
	if actions.get_child_count() > 0:
		col.add_child(actions)
	if is_own:
		row.add_child(UiKit.spacer(38, false))
		row.add_child(bubble)
	else:
		row.add_child(MobileUi.avatar(str(entry.get("name", "T")), TYPES.role_color(role), 28, 10))
		row.add_child(bubble)
	return row


static func reply_bar(room: Dictionary, reply_id: String, on_cancel: Callable) -> Control:
	var preview := ENGINE.reply_preview(room, reply_id)
	var card := UiKit.panel(UiKit.ACCENT_SOFT, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiKit.label("Đang trả lời %s" % str(preview.get("name", "thành viên")), 8, UiKit.ACCENT_DARK, true))
	col.add_child(UiKit.wrap(str(preview.get("text", "")), 8, UiKit.INK_2))
	row.add_child(col)
	var cancel := UiKit.ghost_button("Hủy", 8)
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(on_cancel)
	row.add_child(cancel)
	return card


static func role_chip(role: String) -> Control:
	var normalized := TYPES.normalize_role(role)
	return tiny_badge(str(normalized).to_upper(), TYPES.role_chip_fg(normalized), TYPES.role_chip_bg(normalized))


static func tiny_badge(text: String, fg: Color, bg: Color) -> PanelContainer:
	var chip := UiKit.panel(bg, 999, Color(fg.r, fg.g, fg.b, 0.35), 1, Vector4(7, 3, 7, 3))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(UiKit.label(text, 7, fg, true))
	return chip


static func _now() -> int:
	return int(Time.get_unix_time_from_system() / 60.0)