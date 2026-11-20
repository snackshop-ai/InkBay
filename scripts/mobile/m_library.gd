class_name MLibraryView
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
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 16)

	col.add_child(_header())
	col.add_child(_summary())
	col.add_child(_segments())
	match app.library_segment:
		"saved": col.add_child(_build_saved())
		"passes": col.add_child(_build_passes())
		"offline": col.add_child(_build_offline())
		_: col.add_child(_build_reading())

	var foot := UiKit.label("Đã mở %d chương trả phí · %d chương offline · ví %s" % [app.store.unlocks.size(), app.store.offline.size(), UiKit.money(app.store.wallet)], 8, UiKit.MUTED)
	col.add_child(foot)


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("THƯ VIỆN CỦA BẠN", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Tủ sách", 29, UiKit.INK, true))
	text.add_child(UiKit.label("Giữ chỗ đang đọc, Pass và bản offline.", 11, UiKit.MUTED))
	row.add_child(text)
	row.add_child(MobileUi.icon_button("settings", func() -> void: app.show_settings(), 36))
	return row


func _summary() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(8, 12, 8, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	card.add_child(row)
	var items := [
		[str(app.store.reading_stories().size()), "đang đọc", UiKit.INK],
		[str(app.store.saved_stories().size()), "đã lưu", UiKit.INK],
		[str(app.store.passes.size()), "Pass", UiKit.GOLD],
		[str(app.store.offline.size()), "offline", UiKit.OK]
	]
	for i in items.size():
		if i > 0:
			var sep := ColorRect.new()
			sep.color = UiKit.LINE
			sep.custom_minimum_size = Vector2(1, 26)
			sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(sep)
		row.add_child(MobileUi.stat(str(items[i][0]), str(items[i][1]), items[i][2]))
	return card


func _segments() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(4, 4, 4, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	card.add_child(row)
	for pair in SEGMENTS:
		var key: String = pair[0]
		var active: bool = app.library_segment == key
		var b := UiKit.chip(str(pair[1]), active, 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(func() -> void:
			if app.library_segment == key:
				return
			app.library_segment = key
			app.show_library()
		)
		row.add_child(b)
	return card


func _build_reading() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var reading: Array = app.store.reading_stories()
	if reading.is_empty():
		box.add_child(MobileUi.empty_card("Chưa có truyện nào đang đọc", "Mở một truyện và tiến độ của bạn sẽ nằm ở đây, sẵn sàng đọc tiếp.", "Khám phá truyện", func() -> void: app.go_tab("explore")))
		return box
	box.add_child(MobileUi.section("Đang đọc dở"))
	for entry in reading:
		box.add_child(_progress_card(entry["story"], entry["progress"]))
	return box


func _progress_card(story: Dictionary, saved: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(MobileUi.cover(story, 52, 72, 18, 10, false))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))
	var title := UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	var progress_text := "mới bắt đầu" if ratio < 0.01 else "%d%%" % int(round(ratio * 100.0))
	info.add_child(UiKit.label("Chương %d · %s · %s" % [chapter_index, progress_text, str(story.get("author", ""))], 9, UiKit.MUTED))
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var slug := str(story.get("slug", ""))
	row.add_child(MobileUi.circle_button("›", func() -> void: app.show_reader(slug, chapter_index), 34))
	MobileUi.press(card, func() -> void: app.show_reader(slug, chapter_index))
	return card


func _build_saved() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var list: Array = app.store.saved_stories()
	if list.is_empty():
		box.add_child(MobileUi.empty_card("Chưa lưu truyện nào", "Nhấn “Lưu truyện” ở trang truyện để đọc sau, kể cả khi ngoại tuyến.", "Tìm truyện", func() -> void: app.go_tab("explore")))
		return box
	box.add_child(MobileUi.section("Đã lưu để đọc sau"))
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 18)
	box.add_child(grid)
	for story in list:
		grid.add_child(_saved_card(story))
	return box


func _saved_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	var cover := MobileUi.cover(story, 160, 205, 34, 12, true)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.custom_minimum_size = Vector2(160, 205)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	card.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var author := UiKit.label(str(story.get("author", "")), 9, UiKit.MUTED)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(author)
	var story_id := str(story.get("id", ""))
	var remove := UiKit.ghost_button("Bỏ lưu", 8)
	remove.pressed.connect(func() -> void:
		app.store.toggle_save(story_id)
		app.toast("Đã bỏ lưu truyện")
		app.show_library()
	)
	row.add_child(remove)
	card.add_child(row)
	var slug := str(story.get("slug", ""))
	MobileUi.press(cover, func() -> void: app.show_story(slug))
	MobileUi.press(title, func() -> void: app.show_story(slug))
	return card


func _build_passes() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Bộ sưu tập", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d tài sản" % app.store.passes.size(), UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(head)

	if app.store.passes.is_empty():
		box.add_child(MobileUi.empty_card("Chưa sở hữu Pass nào", "Story Pass mở quyền đọc sớm và nhận READ mỗi chương của tác giả bạn yêu thích.", "Xem truyện có Pass", func() -> void: app.go_tab("explore")))
		return box
	for pass_item in app.store.passes:
		box.add_child(_pass_card(pass_item))
	var note := UiKit.wrap("Pass và NFT được xác thực on-chain. Ví demo hiển thị số serial mô phỏng trên máy này.", 9, UiKit.MUTED)
	box.add_child(note)
	return box


func _pass_card(pass_item: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(pass_item.get("story_id", "")))
	var is_nft := str(pass_item.get("kind", "pass")) == "nft"
	var tone := Color.from_string(str(pass_item.get("color", "#3a3446")), UiKit.PINE_2)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 224)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.34), 1, Vector4(0, 0, 0, 0)))

	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(Color(tone.r, tone.g, tone.b, 0.9), UiKit.PINE)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(wash)

	var glyph := UiKit.label(str(story.get("glyph", "N")), 120, Color(1, 1, 1, 0.07), true)
	glyph.anchor_left = 0.56
	glyph.anchor_right = 0.96
	glyph.anchor_top = 0.18
	glyph.anchor_bottom = 0.95
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glyph)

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
	col.add_theme_constant_override("separation", 6)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UiKit.tracked("NFT EDITION" if is_nft else "STORY PASS", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var serial := UiKit.label(str(pass_item.get("serial", "")), 15, UiKit.GOLD_BRIGHT, true)
	top.add_child(serial)
	col.add_child(top)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := UiKit.label(str(pass_item.get("name", "")), 20, UiKit.CREAM, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(name_label)
	name_row.add_child(UiKit.badge(str(pass_item.get("tier", "PASS")), UiKit.PINE, UiKit.GOLD_BRIGHT))
	col.add_child(name_row)
	col.add_child(UiKit.label(str(story.get("title", "")), 11, Color(0.96, 0.92, 0.85, 0.66)))
	col.add_child(UiKit.label("Từ %s · %s" % [str(pass_item.get("since", "")), str(pass_item.get("expires", ""))], 8, Color(0.96, 0.92, 0.85, 0.45)))

	var perks := VBoxContainer.new()
	perks.add_theme_constant_override("separation", 1)
	for perk in pass_item.get("perks", []):
		var line := UiKit.label("· " + str(perk), 9, Color(0.96, 0.92, 0.85, 0.75))
		perks.add_child(line)
	col.add_child(perks)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(UiKit.dot(UiKit.OK, 7))
	footer.add_child(UiKit.label("Đang hoạt động", 9, UiKit.OK))
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(fill2)
	var slug := str(story.get("slug", ""))
	var open := UiKit.cream_button("Mở truyện", 10)
	open.custom_minimum_size = Vector2(92, 30)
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
	head.add_child(UiKit.label("Chương đã tải", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d chương · %s" % [chapters.size(), app.store.offline_size_mb()], UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	if chapters.is_empty():
		box.add_child(MobileUi.empty_card("Chưa tải chương nào", "Trong trình đọc, nhấn “Tải” để giữ chương lại và đọc khi không có mạng.", "Mở tủ sách", func() -> void:
			app.library_segment = "reading"
			app.show_library()
		))
		return box

	var storage := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var storage_col := VBoxContainer.new()
	storage_col.add_theme_constant_override("separation", 6)
	storage.add_child(storage_col)
	var storage_row := HBoxContainer.new()
	storage_row.add_child(UiKit.label("Dung lượng offline", 11, UiKit.INK_2))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	storage_row.add_child(gap)
	storage_row.add_child(UiKit.label("%s / 2 GB" % app.store.offline_size_mb(), 9, UiKit.MUTED))
	storage_col.add_child(storage_row)
	storage_col.add_child(UiKit.progress(1.0, 100.0, UiKit.OK, 4))
	box.add_child(storage)

	var panel := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	for i in chapters.size():
		if i > 0:
			var sep := UiKit.vline(1, UiKit.LINE)
			var sep_pad := MarginContainer.new()
			sep_pad.add_theme_constant_override("margin_left", 10)
			sep_pad.add_theme_constant_override("margin_right", 10)
			sep_pad.add_child(sep)
			list.add_child(sep_pad)
		list.add_child(_offline_row(chapters[i]))
	box.add_child(panel)
	return box


func _offline_row(chapter: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(chapter.get("story_id", "")))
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
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 1)
	var line := UiKit.label("Ch. %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))], 11, UiKit.INK, true)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(line)
	text.add_child(UiKit.label("%s · 0,18 MB" % str(story.get("title", "")), 8, UiKit.MUTED))
	row.add_child(text)
	var chapter_id := str(chapter.get("id", ""))
	var remove := UiKit.ghost_button("Xoá", 9)
	remove.pressed.connect(func() -> void:
		app.store.remove_download(chapter_id)
		app.show_library()
	)
	row.add_child(remove)
	var slug := str(story.get("slug", ""))
	var index := int(chapter.get("index", 1))
	MobileUi.ignore_mouse(text)
	MobileUi.press(text, func() -> void: app.show_reader(slug, index))
	return pad
