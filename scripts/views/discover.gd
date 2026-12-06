class_name DiscoverView
extends Control

var app: Control
var grid: GridContainer
var search: LineEdit
var empty_hint: Label
var count_label: Label
var genre_row: HFlowContainer
var sort_row: HFlowContainer
var active_genre := ""
var sort_mode := "fresh"


func build(p_app: Control, initial_query: String = "") -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	var back := UiKit.ghost_button("<  Quay lại", 12)
	back.text = "‹  Quay lại"
	back.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	back.custom_minimum_size = Vector2(0, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.go_back())
	col.add_child(back)

	col.add_child(UiKit.label("Tìm kiếm & khám phá", 27, UiKit.INK, true))
	count_label = UiKit.label("", 11, UiKit.MUTED)
	col.add_child(count_label)

	search = LineEdit.new()
	search.text = initial_query
	search.placeholder_text = "Tên truyện, tác giả hoặc tag…"
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(13))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 12, UiKit.LINE_STRONG, 1, Vector4(14, 10, 14, 10)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 12, UiKit.ACCENT, 1, Vector4(14, 10, 14, 10)))
	search.text_changed.connect(func(_text: String) -> void: _refresh())
	col.add_child(search)

	genre_row = HFlowContainer.new()
	genre_row.add_theme_constant_override("h_separation", 8)
	genre_row.add_theme_constant_override("v_separation", 8)
	col.add_child(genre_row)

	sort_row = HFlowContainer.new()
	sort_row.add_theme_constant_override("h_separation", 8)
	sort_row.add_theme_constant_override("v_separation", 8)
	col.add_child(sort_row)
	_rebuild_chips()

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
	if initial_query.is_empty():
		search.ready.connect(search.grab_focus, CONNECT_ONE_SHOT)


func _rebuild_chips() -> void:
	for child in genre_row.get_children():
		child.queue_free()
	for child in sort_row.get_children():
		child.queue_free()
	var genres: Array = []
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if not genre.is_empty() and not genres.has(genre):
			genres.append(genre)
	genre_row.add_child(_chip("Tất cả", active_genre == "", func() -> void:
		active_genre = ""
		_rebuild_chips()
		_refresh()
	))
	for genre in genres:
		var value: String = genre
		genre_row.add_child(_chip(genre, active_genre == value, func() -> void:
			active_genre = value
			_rebuild_chips()
			_refresh()
		))
	var sorts := [["fresh", "Mới nhất"], ["reads", "Đọc nhiều"], ["rating", "Đánh giá cao"]]
	for pair in sorts:
		var key: String = pair[0]
		sort_row.add_child(_chip(str(pair[1]), sort_mode == key, func() -> void:
			sort_mode = key
			_rebuild_chips()
			_refresh()
		))


func _chip(text: String, active: bool, callback: Callable) -> Button:
	var chip := UiKit.chip(text, active, 11)
	chip.pressed.connect(callback)
	return chip


func _refresh() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var query := search.text.strip_edges().to_lower() if search else ""
	var shown := 0
	for story in _sorted():
		var hay := (str(story.get("title", "")) + " " + str(story.get("author", "")) + " " + str(story.get("genre", "")) + " " + " ".join(story.get("tags", []))).to_lower()
		if not query.is_empty() and not hay.contains(query):
			continue
		if not active_genre.is_empty() and str(story.get("genre", "")) != active_genre:
			continue
		grid.add_child(_story_card(story))
		shown += 1
	empty_hint.visible = shown == 0
	count_label.text = "%d truyện%s" % [shown, "" if active_genre.is_empty() else " · " + active_genre]


func _sorted() -> Array:
	var list: Array = app.store.stories.duplicate()
	if sort_mode == "reads":
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("reads", 0)) > int(b.get("reads", 0)))
	elif sort_mode == "rating":
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.get("rating", 0.0)) > float(b.get("rating", 0.0)))
	else:
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return _freshness(a) > _freshness(b))
	return list


func _freshness(story: Dictionary) -> int:
	var parts := str(story.get("updated", "0/0")).split("/")
	if parts.size() != 2:
		return 0
	return int(parts[1]) * 100 + int(parts[0])


func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(0, 232)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.setup(story, 34, 13, true)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	meta.add_child(UiKit.label(str(story.get("author", "")), 10, UiKit.MUTED))
	if app.store.is_saved(str(story.get("id", ""))):
		meta.add_child(UiKit.label("Đã lưu", 9, UiKit.ACCENT_LIGHT))
	card.add_child(meta)
	card.add_child(MobileUi.stake_line(app, str(story.get("id", "")), 8, UiKit.GOLD))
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
	grid.columns = 2 if size.x < 560.0 else 3
