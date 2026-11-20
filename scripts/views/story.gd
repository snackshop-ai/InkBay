class_name StoryView
extends Control

var app: Control
var slug: String


func build(p_app: Control, p_slug: String) -> void:
	app = p_app
	slug = p_slug
	var story: Dictionary = app.store.story_by_slug(slug)
	if story.is_empty():
		add_child(UiKit.label("Không tìm thấy truyện.", 15, UiKit.MUTED))
		return

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 28)
	margin.add_child(col)

	var back := UiKit.ghost_button("<  Quay lại")
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.back_to_tab())
	col.add_child(back)

	col.add_child(_build_header(story))
	col.add_child(_build_chapters(story))


func _build_header(story: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 16)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(140, 187)
	cover.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cover.setup(story, 40, 12, true)
	box.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 10)
	box.add_child(info)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 8)
	badges.add_child(UiKit.badge(str(story.get("genre", "")), UiKit.ACCENT_DARK, UiKit.ACCENT_SOFT))
	badges.add_child(UiKit.badge(str(story.get("status", "")), UiKit.OK, UiKit.OK_SOFT))
	info.add_child(badges)

	var title := UiKit.label(str(story.get("title", "")), 25, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)

	var author := HBoxContainer.new()
	author.add_theme_constant_override("separation", 10)
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(26, 26)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UiKit.box(Color("#4b5d50"), 13, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var initial := UiKit.label(str(story.get("author", "?")).substr(0, 1), 11, Color("#f5efe4"))
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(initial)
	author.add_child(dot)
	author.add_child(UiKit.label(str(story.get("author", "")), 13, UiKit.INK))
	author.add_child(UiKit.label("%s lượt đọc" % _compact(int(story.get("reads", 0))), 11, UiKit.MUTED))
	info.add_child(author)

	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 30)
	for pair in [[str(chapters.size()), "chương"], [_compact(int(story.get("reads", 0))), "lượt đọc"], ["%.1f ★" % float(story.get("rating", 0)), "đánh giá"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 17, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 11, UiKit.MUTED))
		stats.add_child(item)
	info.add_child(stats)

	var progress: Dictionary = app.store.progress_of(str(story.get("id", "")))
	var start_index := 1
	var start_text := "Đọc từ chương 1"
	if not progress.is_empty():
		start_index = int(progress.get("chapter", 1))
		start_text = "Đọc tiếp chương %d" % start_index

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	var read_button := UiKit.button(start_text, true)
	read_button.pressed.connect(func() -> void: app.show_reader(slug, start_index))
	actions.add_child(read_button)
	var wallet_button := UiKit.button("Nạp tiền vào ví")
	wallet_button.pressed.connect(func() -> void: app.open_wallet())
	actions.add_child(wallet_button)
	info.add_child(actions)

	var synopsis := UiKit.wrap(str(story.get("synopsis", "")), 13, UiKit.INK_2)
	info.add_child(synopsis)

	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	for tag in story.get("tags", []):
		tags.add_child(UiKit.badge(str(tag), UiKit.MUTED, Color(1, 1, 1, 0.6)))
	info.add_child(tags)
	return box


func _build_chapters(story: Dictionary) -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)

	var head := MarginContainer.new()
	head.add_theme_constant_override("margin_left", 20)
	head.add_theme_constant_override("margin_right", 20)
	head.add_theme_constant_override("margin_top", 16)
	head.add_theme_constant_override("margin_bottom", 16)
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	head_row.add_child(UiKit.label("Mục lục", 15, UiKit.INK))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(fill)
	var free_count := 0
	for chapter in app.store.chapters_of(str(story.get("id", ""))):
		if int(chapter.get("price", 0)) == 0:
			free_count += 1
	head_row.add_child(UiKit.label("%d chương miễn phí · phần còn lại %s" % [free_count, UiKit.money(int(story.get("price", 0)))], 11, UiKit.MUTED))
	head.add_child(head_row)
	box.add_child(head)
	box.add_child(UiKit.vline(1, UiKit.LINE))

	for chapter in app.store.chapters_of(str(story.get("id", ""))):
		box.add_child(_chapter_row(chapter))
	return panel


func _chapter_row(chapter: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(20, 12, 20, 12)))
	row.mouse_entered.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 0, Color(0, 0, 0, 0), 0, Vector4(20, 12, 20, 12))))
	row.mouse_exited.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(20, 12, 20, 12))))

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	row.add_child(line)

	var number := UiKit.label("Ch. %d" % int(chapter.get("index", 0)), 12, UiKit.MUTED, true)
	number.custom_minimum_size = Vector2(46, 0)
	line.add_child(number)

	var title := UiKit.label(str(chapter.get("title", "")), 14, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)

	var price := int(chapter.get("price", 0))
	if price == 0:
		line.add_child(UiKit.badge("Miễn phí", UiKit.OK, UiKit.OK_SOFT))
	elif app.store.is_unlocked(str(chapter.get("id", ""))):
		line.add_child(UiKit.badge("Đã mở", UiKit.OK, UiKit.OK_SOFT))
	else:
		line.add_child(UiKit.badge("Khoá · %s" % UiKit.money(price), UiKit.WARN_INK, UiKit.WARN_BG))

	var index := int(chapter.get("index", 1))
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.show_reader(slug, index)
	)
	return row


func _compact(n: int) -> String:
	if n >= 1000000:
		return "%.1ftr" % (float(n) / 1000000.0)
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)
