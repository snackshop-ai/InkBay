class_name MExploreView
extends Control

var app: Control
var grid: GridContainer
var genre_box: HBoxContainer
var count_label: Label
var search_input: LineEdit
var active_genre := ""
var query := ""


func build(p_app: Control) -> void:
	app = p_app
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 21)

	col.add_child(_brand_row())
	col.add_child(_greeting())
	col.add_child(_search_row())
	col.add_child(_genre_strip())
	var cont := _continue_card()
	if cont != null:
		col.add_child(cont)
	col.add_child(_hero())
	col.add_child(_pass_section())
	col.add_child(_authors())
	col.add_child(_updates())
	col.add_child(_for_you())

	var foot := UiKit.tracked("NÉT CHỮ · BẢN DEMO WEB3 · VÍ MÔ PHỎNG TRÊN MÁY", 7, UiKit.MUTED, 1)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)


func _brand_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(32, 32)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var letter := UiKit.label("N", 16, UiKit.CREAM, true)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(letter)
	row.add_child(seal)

	var brand := VBoxContainer.new()
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_theme_constant_override("separation", -2)
	brand.add_child(UiKit.label("Nét Chữ", 16, UiKit.INK, true))
	brand.add_child(UiKit.tracked("ĐỌC · VIẾT · SỞ HỮU", 7, UiKit.MUTED, 1))
	row.add_child(brand)

	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)

	var streak := PanelContainer.new()
	streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG, 999, UiKit.WARN_LINE, 1, Vector4(9, 5, 11, 5)))
	var streak_row := HBoxContainer.new()
	streak_row.add_theme_constant_override("separation", 6)
	var flame := UiKit.label("◈", 12, UiKit.GOLD)
	flame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_row.add_child(flame)
	var streak_col := VBoxContainer.new()
	streak_col.add_theme_constant_override("separation", -3)
	streak_col.add_child(UiKit.label("%d ngày" % app.store.streak, 10, UiKit.WARN_INK))
	streak_col.add_child(UiKit.label("chuỗi đọc", 7, UiKit.MUTED))
	streak_row.add_child(streak_col)
	streak.add_child(streak_row)
	MobileUi.press(streak, func() -> void: app.go_tab("wallet"))
	row.add_child(streak)

	var avatar := MobileUi.avatar("Minh Anh", UiKit.ACCENT, 30, 10)
	avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	avatar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	avatar.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.go_tab("wallet")
	)
	row.add_child(avatar)
	return row


func _greeting() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label("Chào Minh Anh,", 27, UiKit.INK, true))
	box.add_child(UiKit.label("Hôm nay bạn muốn đọc gì?", 12, UiKit.MUTED))
	return box


func _search_row() -> Control:
	var bar := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE_STRONG, 1, Vector4(12, 4, 5, 4))
	bar.custom_minimum_size = Vector2(0, 46)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	bar.add_child(row)

	var icon := NavIcon.new().setup("search", UiKit.MUTED)
	icon.custom_minimum_size = Vector2(17, 17)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	search_input = LineEdit.new()
	search_input.placeholder_text = "Tìm truyện, tác giả, tag…"
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.add_theme_font_override("font", UiKit.ui_font())
	search_input.add_theme_font_size_override("font_size", 12)
	search_input.add_theme_color_override("font_color", UiKit.INK)
	search_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search_input.add_theme_color_override("caret_color", UiKit.ACCENT)
	var blank := UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	search_input.add_theme_stylebox_override("normal", blank)
	search_input.add_theme_stylebox_override("focus", blank)
	search_input.text_changed.connect(func(text: String) -> void:
		query = text.strip_edges()
		_refresh_grid()
	)
	search_input.text_submitted.connect(func(text: String) -> void:
		query = text.strip_edges()
		_refresh_grid()
		search_input.release_focus()
	)
	row.add_child(search_input)

	var go := UiKit.button("Tìm", true, 11)
	go.custom_minimum_size = Vector2(52, 36)
	go.pressed.connect(func() -> void:
		query = search_input.text.strip_edges()
		_refresh_grid()
		search_input.release_focus()
	)
	row.add_child(go)
	return bar


func _genre_strip() -> Control:
	var strip := MobileUi.strip(34, 8)
	genre_box = strip["box"]
	_rebuild_genres()
	return strip["scroll"]


func _rebuild_genres() -> void:
	for child in genre_box.get_children():
		child.queue_free()
	genre_box.add_child(_genre_chip("Tất cả", ""))
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if genre.is_empty():
			continue
		var exists := false
		for child in genre_box.get_children():
			if child is Button and child.text == genre:
				exists = true
				break
		if not exists:
			genre_box.add_child(_genre_chip(genre, genre))


func _genre_chip(text: String, genre: String) -> Button:
	var chip := UiKit.chip(text, active_genre == genre, 11)
	chip.custom_minimum_size = Vector2(0, 32)
	chip.pressed.connect(func() -> void:
		active_genre = genre
		_rebuild_genres()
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
	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))

	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var cover := MobileUi.cover(story, 50, 68, 17, 10, false)
	row.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	info.add_child(UiKit.tracked("TIẾP TỤC ĐỌC", 7, UiKit.ACCENT, 1))
	info.add_child(UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true))
	info.add_child(UiKit.label("Chương %d · %d%% · %s" % [chapter_index, int(round(ratio * 100.0)), str(story.get("author", ""))], 9, UiKit.MUTED))
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var slug := str(story.get("slug", ""))
	var go := MobileUi.circle_button("›", func() -> void: app.show_reader(slug, chapter_index), 34)
	row.add_child(go)
	MobileUi.press(card, func() -> void: app.show_reader(slug, chapter_index))
	return card


func _hero() -> Control:
	var story: Dictionary = app.store.story_by_slug("hoc-vien-bong-dem")
	if story.is_empty():
		story = app.store.stories[0]
	var c1 := Color.from_string(str(story.get("c1", "#445566")), UiKit.LINE_STRONG)
	var c2 := Color.from_string(str(story.get("c2", "#1a1f26")), UiKit.PINE)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 238)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(c2, 24, Color(1, 1, 1, 0.08), 1, Vector4(0, 0, 0, 0)))

	var bg := TextureRect.new()
	bg.texture = MobileUi.gradient(c1, c2)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)

	var glyph := UiKit.label(str(story.get("glyph", "N")), 156, Color(1, 1, 1, 0.13), true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	glyph.anchor_left = 0.42
	glyph.anchor_right = 0.94
	glyph.anchor_top = 0.1
	glyph.anchor_bottom = 0.76
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glyph)

	var scrim := TextureRect.new()
	scrim.texture = MobileUi.gradient(Color(0, 0, 0, 0), Color(0.06, 0.07, 0.06, 0.9))
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(scrim)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	pad.add_child(col)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.add_child(UiKit.badge("TOP 1 TUẦN", UiKit.PINE, UiKit.GOLD_BRIGHT))
	badges.add_child(UiKit.badge(str(story.get("genre", "")).to_upper(), UiKit.CREAM, Color(1, 1, 1, 0.14)))
	if not app.store.earn_campaign(story).is_empty():
		badges.add_child(UiKit.badge("READ-TO-EARN", UiKit.PINE, UiKit.OK_SOFT))
	col.add_child(badges)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	var title := UiKit.label(str(story.get("title", "")), 26, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(260, 0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)

	var meta := UiKit.label("%s · %s lượt đọc · %.1f★" % [str(story.get("author", "")), MobileUi.compact(int(story.get("reads", 0))), float(story.get("rating", 0.0))], 10, Color(0.96, 0.92, 0.85, 0.72))
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta)

	var first_line := str(story.get("synopsis", "")).split("\n")[0]
	var synopsis := UiKit.label(first_line, 10, Color(0.96, 0.92, 0.85, 0.62))
	synopsis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	synopsis.max_lines_visible = 2
	synopsis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(synopsis)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slug := str(story.get("slug", ""))
	var read := UiKit.cream_button("Đọc ngay", 12)
	read.custom_minimum_size = Vector2(118, 38)
	read.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(read)
	var detail := UiKit.ghost_light("Chi tiết", 11)
	detail.custom_minimum_size = Vector2(84, 38)
	detail.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(detail)
	col.add_child(actions)
	return card


func _pass_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Story Pass đang chạy", "Tất cả", func() -> void:
		app.library_segment = "passes"
		app.go_tab("library")
	))
	box.add_child(UiKit.label("Đọc chương mới để nhận READ mỗi ngày.", 11, UiKit.MUTED))

	var strip := MobileUi.strip(178, 12)
	var cards: HBoxContainer = strip["box"]
	for story in app.store.stories:
		if not app.store.earn_campaign(story).is_empty():
			cards.add_child(_pass_card(story))
	box.add_child(strip["scroll"])
	return box


func _pass_card(story: Dictionary) -> Control:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(232, 174)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(0, 0, 0, 0)))

	var tint := TextureRect.new()
	tint.texture = MobileUi.gradient(Color("#28382f"), UiKit.PINE)
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.stretch_mode = TextureRect.STRETCH_SCALE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tint)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UiKit.tracked("STORY PASS", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fill)
	top.add_child(UiKit.label("◈", 11, UiKit.GOLD_BRIGHT))
	col.add_child(top)

	var title := UiKit.label(str(story.get("title", "")), 16, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	col.add_child(UiKit.label(str(story.get("author", "")), 9, Color(0.96, 0.92, 0.85, 0.58)))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	var rate := HBoxContainer.new()
	rate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rate.add_theme_constant_override("separation", 4)
	rate.add_child(UiKit.label("◈ %d READ" % app.store.earn_rate(story), 13, UiKit.GOLD_BRIGHT))
	rate.add_child(UiKit.label("/ chương", 9, Color(0.96, 0.92, 0.85, 0.5)))
	col.add_child(rate)

	var earned: int = app.store.earned_today(str(story.get("id", "")))
	var cap := maxi(1, app.store.earn_cap(story))
	col.add_child(UiKit.progress(earned, cap, UiKit.GOLD_BRIGHT, 4))

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 6)
	var today := UiKit.label("Hôm nay %d/%d" % [earned, cap], 8, Color(0.96, 0.92, 0.85, 0.55))
	today.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(today)
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(fill2)
	var slug := str(story.get("slug", ""))
	var go := UiKit.cream_button("Đọc", 10)
	go.custom_minimum_size = Vector2(60, 28)
	go.pressed.connect(func() -> void: app.show_story(slug))
	footer.add_child(go)
	col.add_child(footer)

	MobileUi.press(card, func() -> void: app.show_story(slug))
	return card


func _authors() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Tác giả nổi bật"))
	var strip := MobileUi.strip(138, 10)
	var cards: HBoxContainer = strip["box"]
	for author in app.store.authors():
		cards.add_child(_author_card(author))
	box.add_child(strip["scroll"])
	return box


func _author_card(author: Dictionary) -> Control:
	var author_name := str(author.get("name", ""))
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	card.custom_minimum_size = Vector2(152, 134)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(MobileUi.avatar(author_name, Color.from_string(str(author.get("color", "#4b4a63")), UiKit.LINE_STRONG), 38, 13))
	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_col.add_theme_constant_override("separation", 0)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 3)
	name_row.add_child(UiKit.label(author_name, 12, UiKit.INK, true))
	if bool(author.get("verified", false)):
		name_row.add_child(UiKit.label("✓", 9, UiKit.ACCENT))
	name_col.add_child(name_row)
	name_col.add_child(UiKit.label(str(author.get("handle", "")), 8, UiKit.MUTED))
	head.add_child(name_col)
	col.add_child(head)

	col.add_child(UiKit.label("%s người theo dõi" % MobileUi.followers(int(author.get("followers", 0))), 8, UiKit.MUTED))
	var bio := UiKit.label(str(author.get("bio", "")), 9, UiKit.INK_2)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.max_lines_visible = 2
	bio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(bio)

	var following: bool = app.store.is_following(author_name)
	var follow := UiKit.chip("Đang theo dõi" if following else "Theo dõi", following, 9)
	follow.custom_minimum_size = Vector2(0, 24)
	follow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	follow.pressed.connect(func() -> void:
		var now: bool = app.store.toggle_follow(author_name)
		follow.text = "Đang theo dõi" if now else "Theo dõi"
		UiKit.set_chip_state(follow, now)
		app.toast(("Đã theo dõi %s" if now else "Đã bỏ theo dõi %s") % author_name)
	)
	col.add_child(follow)
	MobileUi.press(name_row, func() -> void: app.show_search(author_name))
	return card


func _updates() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Mới cập nhật", "Tất cả", func() -> void: app.show_search("")))

	var panel := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	var count := 0
	for story in app.store.stories:
		if count >= 4:
			break
		if count > 0:
			var sep := UiKit.vline(1, UiKit.LINE)
			sep.custom_minimum_size = Vector2(0, 1)
			var sep_pad := MarginContainer.new()
			sep_pad.add_theme_constant_override("margin_left", 10)
			sep_pad.add_theme_constant_override("margin_right", 10)
			sep_pad.add_child(sep)
			list.add_child(sep_pad)
		list.add_child(_update_row(story))
		count += 1
	box.add_child(panel)
	return box


func _update_row(story: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 62)
	row.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	pad.add_child(row)

	row.add_child(MobileUi.cover(story, 34, 46, 12, 8, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title)
	info.add_child(UiKit.label("%s · %d chương" % [str(story.get("author", "")), app.store.chapters_of(str(story.get("id", ""))).size()], 9, UiKit.MUTED))
	row.add_child(info)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 1)
	if not app.store.earn_campaign(story).is_empty():
		var earn := UiKit.label("+%d ◈" % app.store.earn_rate(story), 9, UiKit.GOLD)
		earn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(earn)
	var date := UiKit.label(str(story.get("updated", "")), 8, UiKit.MUTED)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(date)
	row.add_child(right)

	var slug := str(story.get("slug", ""))
	MobileUi.ignore_mouse(row)
	MobileUi.press(pad, func() -> void: app.show_story(slug))
	return pad


func _for_you() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Dành cho bạn", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	count_label = UiKit.label("", 9, UiKit.MUTED)
	head.add_child(count_label)
	box.add_child(head)

	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 17)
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
		if not query.is_empty() and not _matches(story, query):
			continue
		grid.add_child(_story_card(story))
		shown += 1
	if count_label:
		var bits: Array = []
		if not active_genre.is_empty():
			bits.append(active_genre)
		if not query.is_empty():
			bits.append("“%s”" % query)
		if bits.is_empty():
			bits.append("Tất cả")
		count_label.text = "%d truyện · %s" % [shown, " · ".join(PackedStringArray(bits))]
	if shown == 0:
		var empty := UiKit.label("Không có truyện nào khớp. Thử từ khoá khác nhé.", 10, UiKit.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(empty)


func _matches(story: Dictionary, text: String) -> bool:
	var needle := text.to_lower()
	var haystack := "%s %s %s %s" % [str(story.get("title", "")), str(story.get("author", "")), str(story.get("genre", "")), str(story.get("synopsis", ""))]
	for tag in story.get("tags", []):
		haystack += " " + str(tag)
	return haystack.to_lower().contains(needle)


func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 5)
	var cover := MobileUi.cover(story, 160, 208, 36, 12, true)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.custom_minimum_size = Vector2(160, 208)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	card.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 5)
	var author := UiKit.label(str(story.get("author", "")), 9, UiKit.MUTED)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(author)
	if not app.store.earn_campaign(story).is_empty():
		meta.add_child(UiKit.label("◈", 9, UiKit.GOLD))
	card.add_child(meta)
	var slug := str(story.get("slug", ""))
	MobileUi.ignore_mouse(card)
	MobileUi.press(card, func() -> void: app.show_story(slug))
	return card
