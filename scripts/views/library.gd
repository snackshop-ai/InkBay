class_name LibraryView
extends Control

var app: Control


func build(p_app: Control) -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	margin.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiKit.label("Tủ sách của Minh Anh", 28, UiKit.INK, true))
	titles.add_child(UiKit.label("Tiến độ được lưu trên máy này, mở lại là đúng chỗ đã dừng.", 12, UiKit.MUTED))
	head.add_child(titles)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var wallet := UiKit.button("Ví: " + UiKit.money(app.store.wallet))
	wallet.pressed.connect(func() -> void: app.open_wallet())
	head.add_child(wallet)
	col.add_child(head)

	var panel := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)

	var rows := 0
	for story in app.store.stories:
		var saved: Dictionary = app.store.progress_of(str(story.get("id", "")))
		if saved.is_empty():
			continue
		box.add_child(_progress_row(story, saved))
		rows += 1

	if rows == 0:
		var empty := VBoxContainer.new()
		empty.add_theme_constant_override("separation", 10)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 24)
		pad.add_theme_constant_override("margin_top", 30)
		pad.add_theme_constant_override("margin_bottom", 30)
		var message := UiKit.label("Chưa có truyện nào đang đọc.", 14, UiKit.MUTED)
		pad.add_child(message)
		empty.add_child(pad)
		box.add_child(empty)
	col.add_child(panel)

	if rows == 0:
		var browse := UiKit.button("Khám phá thư viện", true)
		browse.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		browse.pressed.connect(func() -> void: app.show_home())
		col.add_child(browse)

	col.add_child(UiKit.label("Đã mở khoá %d chương · ví %s" % [app.store.unlocks.size(), UiKit.money(app.store.wallet)], 11, UiKit.MUTED))


func _progress_row(story: Dictionary, saved: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(20, 14, 20, 14)))
	row.mouse_entered.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 0, Color(0, 0, 0, 0), 0, Vector4(20, 14, 20, 14))))
	row.mouse_exited.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(20, 14, 20, 14))))

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	row.add_child(line)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(48, 66)
	cover.setup(story, 18, 10, false)
	line.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	info.add_child(UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true))
	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))
	info.add_child(UiKit.label("Đang đọc chương %d · %d%% · %s" % [chapter_index, int(round(ratio * 100.0)), str(story.get("author", ""))], 11, UiKit.MUTED))
	line.add_child(info)

	var continue_button := UiKit.button("Đọc tiếp")
	continue_button.pressed.connect(func() -> void: app.show_reader(str(story.get("slug", "")), chapter_index))
	line.add_child(continue_button)

	var slug := str(story.get("slug", ""))
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.show_reader(slug, chapter_index)
	)
	return row
