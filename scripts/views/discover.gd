class_name DiscoverView
extends Control

var app: Control
var grid: GridContainer
var search: LineEdit
var empty_hint: Label
var count_label: Label
var active_genre := ""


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
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	col.add_child(UiKit.label("Khám phá", 24, UiKit.INK, true))
	count_label = UiKit.label("", 11, UiKit.MUTED)
	col.add_child(count_label)

	search = LineEdit.new()
	search.placeholder_text = "Tìm truyện, tác giả, thể loại…"
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 12, UiKit.LINE_STRONG, 1, Vector4(14, 10, 14, 10)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 12, UiKit.ACCENT, 1, Vector4(14, 10, 14, 10)))
	search.text_changed.connect(func(_text: String) -> void: _refresh())
	col.add_child(search)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	col.add_child(chips)
	_add_chip(chips, "Tất cả", "")
	var genres := []
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if not genres.has(genre):
			genres.append(genre)
			_add_chip(chips, genre, genre)

	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	col.add_child(grid)

	empty_hint = UiKit.label("Không tìm thấy truyện nào khớp.", 12, UiKit.MUTED)
	empty_hint.visible = false
	col.add_child(empty_hint)

	resized.connect(_on_resized)
	_on_resized.call_deferred()
	_refresh()


func _add_chip(parent: Control, text: String, genre: String) -> void:
	var chip := UiKit.ghost_button(text, 11)
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 999, UiKit.LINE, 1, Vector4(12, 6, 12, 6)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER_2, 999, UiKit.LINE_STRONG, 1, Vector4(12, 6, 12, 6)))
	chip.pressed.connect(func() -> void:
		active_genre = genre
		if search:
			search.text = ""
		_refresh()
	)
	parent.add_child(chip)


func _refresh() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var query := search.text.strip_edges().to_lower() if search else ""
	var shown := 0
	for story in app.store.stories:
		var hay := (str(story.get("title", "")) + " " + str(story.get("author", "")) + " " + str(story.get("genre", "")) + " " + " ".join(story.get("tags", []))).to_lower()
		if not query.is_empty() and not hay.contains(query):
			continue
		if not active_genre.is_empty() and str(story.get("genre", "")) != active_genre:
			continue
		grid.add_child(_story_card(story))
		shown += 1
	empty_hint.visible = shown == 0
	count_label.text = "%d truyện%s" % [shown, "" if active_genre.is_empty() else " · " + active_genre]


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
	_clickable(card, func() -> void: app.show_story(slug))
	return card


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


func _on_resized() -> void:
	if grid == null:
		return
	grid.columns = 2 if size.x < 520.0 else 3
