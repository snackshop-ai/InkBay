class_name LibraryView
extends Control

const SEGMENTS := [
	["reading", "Đang đọc"],
	["saved", "Đã lưu"],
	["passes", "Pass & NFT"],
	["offline", "Offline"]
]

var app: Control
var grid: GridContainer


func build(p_app: Control) -> void:
	app = p_app
	if app.library_segment.is_empty():
		app.library_segment = "reading"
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
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)

	col.add_child(UiKit.label("Tủ sách & Pass", 24, UiKit.INK, true))
	col.add_child(UiKit.label("Tiến độ đọc, truyện đã lưu, Story Pass và chương offline.", 11, UiKit.MUTED))
	col.add_child(_segmented())

	match app.library_segment:
		"saved": col.add_child(_build_saved())
		"passes": col.add_child(_build_passes())
		"offline": col.add_child(_build_offline())
		_: col.add_child(_build_reading())

	var unlocked_count: int = app.store.unlocks.size()
	col.add_child(UiKit.label("Đã mở %d chương trả phí · %d chương offline · ví %s" % [unlocked_count, app.store.offline.size(), UiKit.money(app.store.wallet)], 9, UiKit.MUTED))

	resized.connect(_on_resized)


func _segmented() -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(4, 4, 4, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	for pair in SEGMENTS:
		var key: String = pair[0]
		var active: bool = app.library_segment == key
		var b := UiKit.chip(str(pair[1]), active, 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(func() -> void:
			app.library_segment = key
			app.show_library()
		)
		row.add_child(b)
	return panel


func _build_reading() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var reading: Array = app.store.reading_stories()
	if reading.is_empty():
		box.add_child(_empty("Chưa có truyện nào đang đọc", "Mở một truyện và tiến độ của bạn sẽ xuất hiện ở đây, đồng bộ theo tài khoản.", "Khám phá truyện", func() -> void: app.go_tab("explore")))
		return box
	for entry in reading:
		box.add_child(_progress_row(entry["story"], entry["progress"]))
	return box


func _progress_row(story: Dictionary, saved: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(48, 64)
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
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var go := UiKit.button("Đọc tiếp", true, 11)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slug := str(story.get("slug", ""))
	go.pressed.connect(func() -> void: app.show_reader(slug, chapter_index))
	row.add_child(go)
	return card


func _build_saved() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var list: Array = app.store.saved_stories()
	if list.is_empty():
		box.add_child(_empty("Chưa lưu truyện nào", "Nhấn “Lưu truyện” ở trang truyện để đọc sau, kể cả khi ngoại tuyến.", "Tìm truyện", func() -> void: app.go_tab("explore")))
		return box
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)
	for story in list:
		grid.add_child(_saved_card(story))
	return box


func _saved_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(0, 240)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.setup(story, 38, 13, true)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var author := UiKit.label(str(story.get("author", "")), 10, UiKit.MUTED)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(author)
	var story_id := str(story.get("id", ""))
	var remove := UiKit.ghost_button("Bỏ lưu", 9)
	remove.pressed.connect(func() -> void:
		app.store.toggle_save(story_id)
		app.toast("Đã bỏ lưu truyện")
		app.show_library()
	)
	row.add_child(remove)
	card.add_child(row)
	var slug := str(story.get("slug", ""))
	_make_clickable(cover, func() -> void: app.show_story(slug))
	_make_clickable(title, func() -> void: app.show_story(slug))
	return card


func _build_passes() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Bộ sưu tập của bạn", 16, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d tài sản" % app.store.passes.size(), UiKit.ACCENT_LIGHT, UiKit.ACCENT_SOFT))
	box.add_child(head)

	if app.store.passes.is_empty():
		box.add_child(_empty("Chưa sở hữu Pass nào", "Story Pass mở quyền đọc sớm và nhận READ mỗi chương của tác giả bạn yêu thích.", "Xem truyện có Pass", func() -> void: app.go_tab("explore")))
		return box

	for pass_item in app.store.passes:
		box.add_child(_pass_card(pass_item))
	return box


func _pass_card(pass_item: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(pass_item.get("story_id", "")))
	var tone := Color.from_string(str(pass_item.get("color", "#3a3446")), UiKit.LINE_STRONG)
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(tone.r, tone.g, tone.b, 0.65), 1, Vector4(0, 0, 0, 0))
	var card_style := UiKit.box(UiKit.SURFACE, 16, Color(tone.r, tone.g, tone.b, 0.55), 1, Vector4(0, 0, 0, 0))
	card_style.border_width_left = 4
	card.add_theme_stylebox_override("panel", card_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	card.add_child(row)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	row.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label("STORY PASS" if str(pass_item.get("kind", "pass")) == "pass" else "NFT EDITION", 8, UiKit.MUTED))
	var top_fill := Control.new()
	top_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_fill)
	top.add_child(UiKit.label(str(pass_item.get("serial", "")), 17, UiKit.GOLD, true))
	col.add_child(top)

	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	col.add_child(main)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(52, 68)
	cover.setup(story, 18, 9, false)
	main.add_child(cover)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	main.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	var name_label := UiKit.label(str(pass_item.get("name", "")), 15, UiKit.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	name_row.add_child(UiKit.badge(str(pass_item.get("tier", "PASS")), UiKit.GOLD, UiKit.WARN_BG))
	info.add_child(name_row)
	info.add_child(UiKit.label(str(story.get("title", "")), 11, UiKit.MUTED))
	info.add_child(UiKit.label("Từ %s · %s" % [str(pass_item.get("since", "")), str(pass_item.get("expires", ""))], 9, UiKit.MUTED))

	var perks := "  ·  ".join(PackedStringArray(pass_item.get("perks", [])))
	col.add_child(UiKit.wrap(perks, 10, UiKit.INK_2))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	footer.add_child(UiKit.dot(UiKit.OK, 7))
	footer.add_child(UiKit.label("Đang hoạt động", 10, UiKit.OK))
	var foot_fill := Control.new()
	foot_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(foot_fill)
	var open := UiKit.button("Mở truyện", false, 11)
	var slug := str(story.get("slug", ""))
	open.pressed.connect(func() -> void: app.show_story(slug))
	footer.add_child(open)
	col.add_child(footer)
	return card


func _build_offline() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var chapters: Array = app.store.offline_chapters()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Chương đã tải", 16, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d chương · %s" % [chapters.size(), app.store.offline_size_mb()], UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	if chapters.is_empty():
		box.add_child(_empty("Chưa tải chương nào", "Trong trình đọc, nhấn biểu tượng tải xuống để đọc khi không có mạng.", "Mở tủ sách", func() -> void:
			app.library_segment = "reading"
			app.show_library()
		))
		return box

	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	box.add_child(panel)
	for chapter in chapters:
		list.add_child(_offline_row(chapter))
	return box


func _offline_row(chapter: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(chapter.get("story_id", "")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(32, 42)
	cover.setup(story, 12, 8, false)
	row.add_child(cover)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label("Ch. %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))], 12, UiKit.INK, true))
	text.add_child(UiKit.label("%s · 0,18 MB" % str(story.get("title", "")), 9, UiKit.MUTED))
	row.add_child(text)
	var chapter_id := str(chapter.get("id", ""))
	var remove := UiKit.ghost_button("Xoá", 10)
	remove.pressed.connect(func() -> void:
		app.store.remove_download(chapter_id)
		app.show_library()
	)
	row.add_child(remove)
	var slug := str(story.get("slug", ""))
	var index := int(chapter.get("index", 1))
	_make_clickable(text, func() -> void: app.show_reader(slug, index))
	return row


func _empty(title: String, body: String, action_text: String, callback: Callable) -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(18, 20, 18, 20))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 14, UiKit.INK, true))
	box.add_child(UiKit.wrap(body, 11, UiKit.MUTED))
	var b := UiKit.button(action_text, true, 11)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(callback)
	box.add_child(b)
	return panel


func _on_resized() -> void:
	if grid == null:
		return
	grid.columns = 2 if size.x < 560.0 else 3


func _make_clickable(node: Control, callback: Callable) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)
