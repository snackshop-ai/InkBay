class_name HomeView
extends Control

var app: Control
var grid: GridContainer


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
	col.add_theme_constant_override("separation", 24)
	margin.add_child(col)

	var greet := VBoxContainer.new()
	greet.add_theme_constant_override("separation", 2)
	greet.add_child(UiKit.label("Chào Minh Anh,", 22, UiKit.INK, true))
	greet.add_child(UiKit.label("Hôm nay bạn muốn đọc gì?", 12, UiKit.MUTED))
	col.add_child(greet)

	var continue_card := _build_continue()
	if continue_card != null:
		col.add_child(_section("Đang đọc", continue_card))

	var featured: Dictionary = app.store.stories[0]
	col.add_child(_build_featured(featured))
	col.add_child(_build_updates())
	col.add_child(_build_suggestions())
	col.add_child(UiKit.label("Nét Chữ · bản demo · ví và thanh toán mô phỏng", 10, UiKit.MUTED))


func _section(title: String, body: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.label(title, 18, UiKit.INK, true))
	box.add_child(body)
	return box


func _build_continue() -> Control:
	for story in app.store.stories:
		var saved: Dictionary = app.store.progress_of(str(story.get("id", "")))
		if saved.is_empty():
			continue
		var chapter_index := int(saved.get("chapter", 1))
		var ratio := float(saved.get("ratio", 0.0))
		if ratio < 0.05 and chapter_index <= 1:
			continue
		var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var cover := Cover.new()
		cover.custom_minimum_size = Vector2(44, 58)
		cover.setup(story, 16, 10, false)
		row.add_child(cover)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
		info.add_child(UiKit.label("Chương %d · %d%%" % [chapter_index, int(round(ratio * 100.0))], 11, UiKit.MUTED))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 4)
		bar.max_value = 100.0
		bar.value = clampf(ratio * 100.0, 2.0, 100.0)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", UiKit.box(UiKit.LINE, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.ACCENT, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		info.add_child(bar)
		row.add_child(info)

		var go := UiKit.button("Đọc tiếp", true, 12)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var slug := str(story.get("slug", ""))
		go.pressed.connect(func() -> void: app.show_reader(slug, chapter_index))
		row.add_child(go)

		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				app.show_reader(slug, chapter_index)
		)
		return card
	return null


func _build_featured(story: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(96, 126)
	cover.setup(story, 34, 13, true)
	row.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	row.add_child(info)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 6)
	badge_row.add_child(UiKit.badge("Nổi bật", UiKit.ACCENT_DARK, UiKit.ACCENT_SOFT))
	badge_row.add_child(UiKit.badge(str(story.get("genre", "")), UiKit.MUTED, Color(1, 1, 1, 0.7)))
	info.add_child(badge_row)

	var title := UiKit.label(str(story.get("title", "")), 19, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s lượt đọc" % [str(story.get("author", "")), _compact(int(story.get("reads", 0)))], 11, UiKit.MUTED))

	var synopsis := UiKit.wrap(str(story.get("synopsis", "")).split("\n")[0], 12, UiKit.INK_2)
	synopsis.custom_minimum_size = Vector2(0, 36)
	info.add_child(synopsis)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var read := UiKit.button("Đọc ngay", true, 12)
	var slug := str(story.get("slug", ""))
	read.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(read)
	var detail := UiKit.ghost_button("Chi tiết", 12)
	detail.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(detail)
	info.add_child(actions)
	return card


func _build_updates() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)

	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Mới cập nhật", 18, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var all := UiKit.ghost_button("Xem tất cả", 11)
	all.pressed.connect(func() -> void: app.show_discover())
	head.add_child(all)
	box.add_child(head)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	box.add_child(list)

	for story in app.store.stories:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var cover := Cover.new()
		cover.custom_minimum_size = Vector2(38, 50)
		cover.setup(story, 14, 9, false)
		row.add_child(cover)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 1)
		text.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
		var chapters: Array = story.get("chapters", [])
		text.add_child(UiKit.label("%s · Ch. %d" % [str(story.get("author", "")), chapters.size()], 10, UiKit.MUTED))
		row.add_child(text)
		row.add_child(UiKit.label(str(story.get("updated", "")), 10, UiKit.MUTED))
		var slug := str(story.get("slug", ""))
		_make_clickable(row, func() -> void: app.show_story(slug))
		list.add_child(row)
	return box


func _build_suggestions() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.label("Có thể bạn thích", 18, UiKit.INK, true))

	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)

	for story in app.store.stories:
		grid.add_child(_story_card(story))

	resized.connect(_on_resized)
	_on_resized.call_deferred()
	return box


func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(140, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(0, 200)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.setup(story, 40, 13, true)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	card.add_child(UiKit.label(str(story.get("author", "")), 10, UiKit.MUTED))
	var slug := str(story.get("slug", ""))
	_make_clickable(card, func() -> void: app.show_story(slug))
	return card


func _on_resized() -> void:
	if grid == null:
		return
	grid.columns = 2 if size.x < 520.0 else 3


func _make_clickable(node: Control, callback: Callable) -> void:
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


func _compact(n: int) -> String:
	if n >= 1000000:
		return "%.1ftr" % (float(n) / 1000000.0)
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)
