class_name HomeView
extends Control

var app: Control
var grid: GridContainer
var search: LineEdit
var empty_hint: Label
var chip_row: Container
var updates_grid: GridContainer
var active_genre := ""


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
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 44)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 34)
	margin.add_child(col)

	col.add_child(_build_hero())
	col.add_child(_build_library())
	col.add_child(_build_updates())

	var footer := UiKit.label("Nét Chữ · client Godot · dữ liệu mẫu, ví và thanh toán mô phỏng", 11, UiKit.MUTED)
	col.add_child(footer)


func _build_hero() -> Control:
	var hero := HFlowContainer.new()
	hero.add_theme_constant_override("h_separation", 44)
	hero.add_theme_constant_override("v_separation", 22)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size = Vector2(430, 0)
	left.add_theme_constant_override("separation", 14)
	hero.add_child(left)

	left.add_child(UiKit.label("NỀN TẢNG ĐỌC TRUYỆN CỦA TÁC GIẢ VIỆT", 10, UiKit.MUTED))

	var headline := UiKit.label("Chuyện hay,\nđến thẳng từ người viết.", 34, UiKit.INK, true)
	headline.add_theme_constant_override("line_spacing", 2)
	left.add_child(headline)

	var lede := UiKit.wrap("Đọc miễn phí những chương đầu, mở khoá phần còn lại bằng một cú nhấn. Tác giả nhận 88% mỗi giao dịch, thấy từng đồng trong sổ cái minh bạch.", 15, UiKit.INK_2)
	lede.custom_minimum_size = Vector2(520, 0)
	left.add_child(lede)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 40)
	var total_reads := 0
	for story in app.store.stories:
		total_reads += int(story.get("reads", 0))
	for pair in [[_compact(total_reads), "lượt đọc"], [str(app.store.stories.size()), "truyện đang mở"], ["88%", "doanh thu về tác giả"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 22, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 11, UiKit.MUTED))
		stats.add_child(item)
	left.add_child(stats)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	var featured: Dictionary = app.store.stories[0]
	var read_button := UiKit.button("Đọc “%s”" % str(featured.get("title", "")), true)
	read_button.pressed.connect(func() -> void: app.show_story(str(featured.get("slug", ""))))
	actions.add_child(read_button)
	var browse := UiKit.ghost_button("Khám phá thư viện")
	browse.pressed.connect(func() -> void: search.grab_focus())
	actions.add_child(browse)
	left.add_child(actions)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(256, 341)
	cover.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cover.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cover.setup(featured, 96, 24, true)
	UiKit.clickable(cover, func() -> void: app.show_story(str(featured.get("slug", ""))))
	var cover_wrap := CenterContainer.new()
	cover_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover_wrap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cover_wrap.add_child(cover)
	hero.add_child(cover_wrap)
	return hero


func _build_library() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 16)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiKit.label("Thư viện truyện", 24, UiKit.INK, true))
	titles.add_child(UiKit.label("Sắp theo lượt đọc tuần này", 12, UiKit.MUTED))
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(titles)

	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)

	search = LineEdit.new()
	search.placeholder_text = "Tìm truyện, tác giả, thể loại…"
	search.custom_minimum_size = Vector2(300, 38)
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE_STRONG, 1, Vector4(14, 8, 14, 8)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(14, 8, 14, 8)))
	search.text_changed.connect(func(_text: String) -> void: _refresh_grid())
	head.add_child(search)
	section.add_child(head)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	chip_row = chips
	var genres := []
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if not genres.has(genre):
			genres.append(genre)
	_add_chip("Tất cả", "")
	for genre in genres:
		_add_chip(str(genre), str(genre))
	section.add_child(chip_row)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 26)
	section.add_child(grid)
	resized.connect(_on_resized)
	_on_resized.call_deferred()

	empty_hint = UiKit.label("Không tìm thấy truyện nào khớp.", 13, UiKit.MUTED)
	empty_hint.visible = false
	section.add_child(empty_hint)

	_refresh_grid()
	return section


func _add_chip(text: String, genre: String) -> void:
	var chip := UiKit.ghost_button(text, 12)
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 999, UiKit.LINE, 1, Vector4(14, 6, 14, 6)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER_2, 999, UiKit.LINE_STRONG, 1, Vector4(14, 6, 14, 6)))
	chip.pressed.connect(func() -> void:
		active_genre = genre
		if search:
			search.text = ""
		_refresh_grid()
	)
	chip_row.add_child(chip)


func _refresh_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var query := search.text.strip_edges().to_lower() if search else ""
	var shown := 0
	var list: Array = app.store.stories.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("reads", 0)) > int(b.get("reads", 0))
	)
	for story in list:
		var hay := (str(story.get("title", "")) + " " + str(story.get("author", "")) + " " + str(story.get("genre", "")) + " " + " ".join(story.get("tags", []))).to_lower()
		if not query.is_empty() and not hay.contains(query):
			continue
		if not active_genre.is_empty() and str(story.get("genre", "")) != active_genre:
			continue
		grid.add_child(_story_card(story))
		shown += 1
	empty_hint.visible = shown == 0


func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(200, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 9)
	var frame := AspectRatioContainer.new()
	frame.ratio = 0.75
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cover := Cover.new()
	cover.setup(story, 60, 17, true)
	frame.add_child(cover)
	card.add_child(frame)
	var title := UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	card.add_child(UiKit.label("%s · %s lượt đọc" % [str(story.get("author", "")), _compact(int(story.get("reads", 0)))], 11, UiKit.MUTED))
	_make_clickable(card, func() -> void: app.show_story(str(story.get("slug", ""))))
	return card


func _on_resized() -> void:
	if grid == null:
		return
	var width := size.x
	if width <= 1.0:
		width = float(get_window().size.x)
	grid.columns = clampi(int((width - 96.0) / 210.0), 2, 4)
	if updates_grid != null:
		updates_grid.columns = 2 if width >= 1000.0 else 1


func _build_updates() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	section.add_child(UiKit.label("Vừa cập nhật", 22, UiKit.INK, true))

	updates_grid = GridContainer.new()
	updates_grid.columns = 2
	updates_grid.add_theme_constant_override("h_separation", 40)
	updates_grid.add_theme_constant_override("v_separation", 4)
	section.add_child(updates_grid)

	for story in app.store.stories:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var cover := Cover.new()
		cover.custom_minimum_size = Vector2(46, 64)
		cover.setup(story, 18, 10, false)
		row.add_child(cover)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 2)
		text.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
		var chapters: Array = story.get("chapters", [])
		text.add_child(UiKit.label("%s · Ch. %d “%s”" % [str(story.get("author", "")), chapters.size(), str(chapters[chapters.size() - 1])], 11, UiKit.MUTED))
		row.add_child(text)
		row.add_child(UiKit.label(str(story.get("updated", "")), 11, UiKit.MUTED))
		_make_clickable(row, func() -> void: app.show_story(str(story.get("slug", ""))))
		updates_grid.add_child(row)
	return section


func _make_clickable(node: Control, callback: Callable) -> void:
	_ignore_mouse(node)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)
	node.mouse_entered.connect(func() -> void: node.modulate = Color(0.95, 0.92, 0.88))
	node.mouse_exited.connect(func() -> void: node.modulate = Color.WHITE)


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
