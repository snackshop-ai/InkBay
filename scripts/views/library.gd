class_name LibraryView
extends Control

var app: Control


func build(p_app: Control) -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 26)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margin.add_child(col)

	col.add_child(UiKit.label("Thư viện", 24, UiKit.INK, true))
	col.add_child(UiKit.label("Tiến độ đọc và những chương bạn đã mở khoá.", 11, UiKit.MUTED))

	col.add_child(_build_reading())
	col.add_child(_build_unlocked())
	col.add_child(UiKit.label("Đã mở %d chương · ví %s" % [app.store.unlocks.size(), UiKit.money(app.store.wallet)], 10, UiKit.MUTED))


func _build_reading() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.label("Đang đọc", 18, UiKit.INK, true))

	var rows := 0
	for story in app.store.stories:
		var saved: Dictionary = app.store.progress_of(str(story.get("id", "")))
		if saved.is_empty():
			continue
		box.add_child(_progress_row(story, saved))
		rows += 1

	if rows == 0:
		var empty := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(16, 18, 16, 18))
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		empty.add_child(inner)
		inner.add_child(UiKit.label("Chưa có truyện nào đang đọc.", 13, UiKit.MUTED))
		var browse := UiKit.button("Khám phá truyện", true, 12)
		browse.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		browse.pressed.connect(func() -> void: app.go_tab("discover"))
		inner.add_child(browse)
		box.add_child(empty)
	return box


func _progress_row(story: Dictionary, saved: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(46, 61)
	cover.setup(story, 16, 10, false)
	row.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))
	info.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	var progress_text := "mới bắt đầu" if ratio < 0.01 else "%d%%" % int(round(ratio * 100.0))
	info.add_child(UiKit.label("Chương %d · %s · %s" % [chapter_index, progress_text, str(story.get("author", ""))], 10, UiKit.MUTED))

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.max_value = 100.0
	bar.value = clampf(ratio * 100.0, 2.0, 100.0)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UiKit.box(UiKit.LINE, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.ACCENT, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	info.add_child(bar)

	var go := UiKit.button("Đọc tiếp", true, 12)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slug := str(story.get("slug", ""))
	go.pressed.connect(func() -> void: app.show_reader(slug, chapter_index))
	row.add_child(go)
	return card


func _build_unlocked() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.label("Đã mở khoá", 18, UiKit.INK, true))

	var unlocked: Array = app.store.unlocked_chapters()
	if unlocked.is_empty():
		box.add_child(UiKit.label("Chương trả phí bạn mở sẽ xuất hiện ở đây.", 11, UiKit.MUTED))
		return box

	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	box.add_child(panel)

	for chapter in unlocked:
		var story: Dictionary = app.store.story_by_id(str(chapter.get("story_id", "")))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_theme_constant_override("separation", 10)
		var cover := Cover.new()
		cover.custom_minimum_size = Vector2(32, 42)
		cover.setup(story, 12, 8, false)
		row.add_child(cover)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 1)
		text.add_child(UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true))
		text.add_child(UiKit.label("Chương %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))], 10, UiKit.MUTED))
		row.add_child(text)
		row.add_child(UiKit.label("›", 16, UiKit.MUTED))
		var slug := str(story.get("slug", ""))
		var chapter_index := int(chapter.get("index", 1))
		_clickable(row, func() -> void: app.show_reader(slug, chapter_index))
		list.add_child(row)
	return box


func _clickable(node: Control, callback: Callable) -> void:
	_ignore_mouse(node)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)


func _ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)
