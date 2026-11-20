class_name HomeView
extends Control

var app: Control
var grid: GridContainer
var search: LineEdit
var count_label: Label
var chip_row: HFlowContainer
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
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	margin.add_child(col)

	col.add_child(_greeting())
	col.add_child(_search_row())
	col.add_child(_genre_chips())
	var continue_card := _continue_card()
	if continue_card != null:
		col.add_child(continue_card)
	col.add_child(_hero_section())
	col.add_child(_pass_section())
	col.add_child(_author_section())
	col.add_child(_updates_section())
	col.add_child(_suggestions_section())
	col.add_child(UiKit.label("Nét Chữ · bản demo Web3 · ví và giao dịch mô phỏng trên máy", 9, UiKit.MUTED))

	resized.connect(_on_resized)
	_on_resized.call_deferred()


func _greeting() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	text.add_child(UiKit.label("Chào Minh Anh,", 23, UiKit.INK, true))
	text.add_child(UiKit.label("Hôm nay bạn muốn đọc gì?", 12, UiKit.MUTED))
	row.add_child(text)

	var streak := PanelContainer.new()
	streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG, 999, UiKit.WARN_LINE, 1, Vector4(10, 6, 12, 6)))
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.add_child(UiKit.dot(UiKit.GOLD, 8))
	var streak_text := VBoxContainer.new()
	streak_text.add_theme_constant_override("separation", -2)
	streak_text.add_child(UiKit.label(str(app.store.streak) + " ngày", 12, UiKit.WARN_INK))
	streak_text.add_child(UiKit.label("chuỗi đọc", 8, UiKit.MUTED))
	inner.add_child(streak_text)
	streak.add_child(inner)
	row.add_child(streak)
	return row


func _search_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	search = LineEdit.new()
	search.placeholder_text = "Tìm truyện, tác giả, tag…"
	search.custom_minimum_size = Vector2(0, 42)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 12, UiKit.LINE_STRONG, 1, Vector4(14, 10, 14, 10)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 12, UiKit.ACCENT, 1, Vector4(14, 10, 14, 10)))
	search.text_submitted.connect(func(text: String) -> void: app.show_search(text))
	row.add_child(search)
	var go := UiKit.button("Tìm", true, 13)
	go.custom_minimum_size = Vector2(64, 42)
	go.pressed.connect(func() -> void: app.show_search(search.text))
	row.add_child(go)
	return row


func _genre_chips() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	chip_row = HFlowContainer.new()
	chip_row.add_theme_constant_override("h_separation", 8)
	chip_row.add_theme_constant_override("v_separation", 8)
	box.add_child(chip_row)
	count_label = UiKit.label("", 10, UiKit.MUTED)
	box.add_child(count_label)
	_rebuild_chips()
	return box


func _rebuild_chips() -> void:
	if chip_row == null:
		return
	for child in chip_row.get_children():
		child.queue_free()
	var genres: Array = []
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if not genre.is_empty() and not genres.has(genre):
			genres.append(genre)
	chip_row.add_child(_genre_chip("Tất cả", ""))
	for genre in genres:
		chip_row.add_child(_genre_chip(genre, genre))


func _genre_chip(text: String, genre: String) -> Button:
	var chip := UiKit.chip(text, active_genre == genre, 11)
	chip.pressed.connect(func() -> void:
		active_genre = genre
		_rebuild_chips()
		_refresh_grid()
	)
	return chip


func _continue_card() -> Control:
	var reading: Array = app.store.reading_stories()
	if reading.is_empty():
		return null
	var entry: Dictionary = reading[0]
	var story: Dictionary = entry["story"]
	var saved: Dictionary = entry["progress"]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_section_head("Tiếp tục đọc", "Tủ sách", func() -> void: app.go_tab("library")))

	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(46, 62)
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
	info.add_child(UiKit.label("Chương %d · %d%% · %s" % [chapter_index, int(round(ratio * 100.0)), str(story.get("author", ""))], 10, UiKit.MUTED))
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var go := UiKit.button("Đọc tiếp", true, 12)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slug := str(story.get("slug", ""))
	go.pressed.connect(func() -> void: app.show_reader(slug, chapter_index))
	row.add_child(go)
	box.add_child(card)
	return box


func _hero_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_section_head("Đang hot tuần này", "Xem tất cả", func() -> void: app.show_search("")))

	var hero: Dictionary = app.store.story_by_slug("hoc-vien-bong-dem")
	if hero.is_empty():
		hero = app.store.stories[0]
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE_STRONG, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(104, 142)
	cover.setup(hero, 36, 13, true)
	row.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	badges.add_child(UiKit.badge("TOP 1", UiKit.GOLD, UiKit.WARN_BG))
	badges.add_child(UiKit.badge(str(hero.get("genre", "")), UiKit.ACCENT_LIGHT, UiKit.ACCENT_SOFT))
	if not app.store.earn_campaign(hero).is_empty():
		badges.add_child(UiKit.badge("READ-TO-EARN", UiKit.OK, UiKit.OK_SOFT))
	info.add_child(badges)

	var title := UiKit.label(str(hero.get("title", "")), 20, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s lượt đọc · %.1f★" % [str(hero.get("author", "")), _compact(int(hero.get("reads", 0))), float(hero.get("rating", 0.0))], 11, UiKit.MUTED))

	var synopsis := UiKit.wrap(str(hero.get("synopsis", "")).split("\n")[0], 12, UiKit.INK_2)
	synopsis.custom_minimum_size = Vector2(0, 34)
	info.add_child(synopsis)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var slug := str(hero.get("slug", ""))
	var read := UiKit.button("Đọc ngay", true, 12)
	read.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(read)
	var detail := UiKit.ghost_button("Chi tiết", 12)
	detail.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(detail)
	info.add_child(actions)
	box.add_child(card)
	return box


func _pass_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_section_head("Story Pass đang hoạt động", "Tủ Pass", func() -> void:
		app.library_segment = "passes"
		app.go_tab("library")
	))
	box.add_child(UiKit.label("Đọc chương mới để nhận READ theo từng chiến dịch.", 11, UiKit.MUTED))

	var campaigns: Array = []
	for story in app.store.stories:
		if not app.store.earn_campaign(story).is_empty():
			campaigns.append(story)

	var scroll := UiKit.hscroll(208)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 12)
	scroll.add_child(strip)
	for story in campaigns:
		strip.add_child(_pass_card(story))
	box.add_child(scroll)
	return box


func _pass_card(story: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE_STRONG, 1, Vector4(14, 12, 14, 12))
	card.custom_minimum_size = Vector2(252, 190)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(36, 48)
	cover.setup(story, 13, 8, false)
	head.add_child(cover)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 1)
	title_box.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
	title_box.add_child(UiKit.label(str(story.get("author", "")), 10, UiKit.MUTED))
	head.add_child(title_box)
	col.add_child(head)

	var earn_row := HBoxContainer.new()
	earn_row.add_theme_constant_override("separation", 6)
	earn_row.add_child(UiKit.label("◈ %d READ" % app.store.earn_rate(story), 14, UiKit.GOLD))
	earn_row.add_child(UiKit.label("/ chương", 10, UiKit.MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	earn_row.add_child(spacer)
	earn_row.add_child(UiKit.label("cap %d/ngày" % app.store.earn_cap(story), 10, UiKit.MUTED))
	col.add_child(earn_row)

	var earned: int = app.store.earned_today(str(story.get("id", "")))
	var cap := maxi(1, app.store.earn_cap(story))
	col.add_child(UiKit.progress(earned, cap, UiKit.GOLD, 4))
	col.add_child(UiKit.label("Hôm nay %d / %d READ" % [earned, cap], 10, UiKit.MUTED))

	var go := UiKit.button("Đọc & nhận", true, 11)
	var slug := str(story.get("slug", ""))
	go.pressed.connect(func() -> void: app.show_story(slug))
	col.add_child(go)
	return card


func _author_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_section_head("Tác giả nổi bật", "", Callable()))
	var scroll := UiKit.hscroll(150)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 12)
	scroll.add_child(strip)
	for author in app.store.authors():
		strip.add_child(_author_card(author))
	box.add_child(scroll)
	return box


func _author_card(author: Dictionary) -> Control:
	var author_name := str(author.get("name", ""))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	card.custom_minimum_size = Vector2(162, 136)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(36, 36)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", UiKit.box(Color.from_string(str(author.get("color", "#4b4a63")), UiKit.LINE_STRONG), 18, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
	var initial := UiKit.label(author_name.substr(0, 1), 14, Color("#f7f2ff"), true)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_child(initial)
	head.add_child(avatar)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 4)
	name_row.add_child(UiKit.label(author_name, 13, UiKit.INK, true))
	if bool(author.get("verified", false)):
		name_row.add_child(UiKit.label("✓", 10, UiKit.ACCENT_LIGHT))
	text.add_child(name_row)
	text.add_child(UiKit.label("%s người theo dõi" % _followers(int(author.get("followers", 0))), 9, UiKit.MUTED))
	head.add_child(text)
	col.add_child(head)

	var bio := UiKit.wrap(str(author.get("bio", "")), 10, UiKit.INK_2)
	bio.custom_minimum_size = Vector2(0, 30)
	col.add_child(bio)

	var follow := UiKit.chip("Đang theo dõi" if app.store.is_following(author_name) else "Theo dõi", app.store.is_following(author_name), 10)
	follow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	follow.pressed.connect(func() -> void:
		var now_following: bool = app.store.toggle_follow(author_name)
		follow.text = "Đang theo dõi" if now_following else "Theo dõi"
		app.toast("Đã theo dõi %s" % author_name if now_following else "Đã bỏ theo dõi %s" % author_name)
	)
	col.add_child(follow)

	_make_clickable(name_row, func() -> void: app.show_search(author_name))
	return card


func _updates_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(_section_head("Mới cập nhật", "Xem tất cả", func() -> void: app.show_search("")))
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
		text.add_child(UiKit.label("%s · %d chương" % [str(story.get("author", "")), app.store.chapters_of(str(story.get("id", ""))).size()], 10, UiKit.MUTED))
		row.add_child(text)
		var earn := UiKit.label("+" + str(app.store.earn_rate(story)) + " ◈" if not app.store.earn_campaign(story).is_empty() else "", 10, UiKit.GOLD)
		row.add_child(earn)
		row.add_child(UiKit.label(str(story.get("updated", "")), 10, UiKit.MUTED))
		var slug := str(story.get("slug", ""))
		_make_clickable(row, func() -> void: app.show_story(slug))
		list.add_child(row)
	return box


func _suggestions_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.label("Có thể bạn thích", 18, UiKit.INK, true))
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)
	_refresh_grid()
	return box


func _refresh_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var shown := 0
	for story in app.store.stories:
		if not active_genre.is_empty() and str(story.get("genre", "")) != active_genre:
			continue
		grid.add_child(_story_card(story))
		shown += 1
	if count_label:
		count_label.text = "%d truyện%s" % [shown, "" if active_genre.is_empty() else " · " + active_genre]


func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(0, 280)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cover.setup(story, 42, 14, true)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	meta.add_child(UiKit.label(str(story.get("author", "")), 10, UiKit.MUTED))
	if not app.store.earn_campaign(story).is_empty():
		meta.add_child(UiKit.label("◈", 10, UiKit.GOLD))
	card.add_child(meta)
	var slug := str(story.get("slug", ""))
	_make_clickable(card, func() -> void: app.show_story(slug))
	return card


func _section_head(title: String, action: String, callback: Callable) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label(title, 18, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	if not action.is_empty() and callback.is_valid():
		var all := UiKit.ghost_button(action, 11)
		all.pressed.connect(callback)
		head.add_child(all)
	return head


func _on_resized() -> void:
	if grid == null:
		return
	grid.columns = 2 if size.x < 560.0 else 3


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


func _followers(n: int) -> String:
	if n >= 1000:
		return "%.1fk" % (float(n) / 1000.0)
	return str(n)
