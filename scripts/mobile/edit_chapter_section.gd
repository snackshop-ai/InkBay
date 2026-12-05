class_name EditChapterSection
extends RefCounted

## Mục 04 của màn Chỉnh sửa truyện: "Lựa chọn chương".
## Chọn bất kỳ chương đã có trong bộ truyện để nạp đúng tiêu đề, giá mở khóa và nội dung
## (NOVEL / COMIC khóa theo định dạng của truyện), sau đó lưu riêng chương đang chọn.
## Dùng cùng bảng màu Sáng tác (UiKit), không audio, không in INK, 100 INK = 1 Pi.

const COMP = preload("res://scripts/mobile/publish_story_components.gd")
const TYPES = preload("res://scripts/chapter_editor_types.gd")
const EDIT_TYPES = preload("res://scripts/edit_story_chapter_types.gd")
const VALIDATE = preload("res://scripts/validate_chapter_update.gd")
const PAGES = preload("res://scripts/validate_comic_page_dimensions.gd")
const STRINGS = preload("res://scripts/edit_story_chapter_strings.gd")
const PICKER = preload("res://scripts/mobile/chapter_picker_sheet.gd")


static func build(app: Control, screen: Control, draft: Dictionary) -> Control:
	var code := AppLanguage.code()
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var format := str(draft.get("format", TYPES.NOVEL))
	var meta := STRINGS.t(code, "Truyện tranh") if format == TYPES.COMIC else STRINGS.t(code, "Truyện chữ")
	col.add_child(COMP.step_head(4, STRINGS.t(code, "Lựa chọn chương"), meta))
	var gate: Dictionary = screen.call("edit_gate")
	if not bool(gate.get("allowed", false)):
		col.add_child(UI.notice(_gate_reason(gate, code), "warn"))
		col.add_child(UiKit.wrap(STRINGS.t(code, "Ký quỹ đã đặt trước đó được giữ nguyên."), 8, UiKit.MUTED))
		return card

	var chapter: Dictionary = screen.get("chapter_draft")
	col.add_child(_locked_chips(screen, code))
	col.add_child(COMP.field_label(STRINGS.t(code, "Chọn chương để sửa")))
	col.add_child(_chapter_picker(app, screen, chapter, code))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(_title_block(screen, chapter, code))
	col.add_child(_price_block(screen, chapter, code))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	if format == TYPES.COMIC:
		col.add_child(_comic_block(screen, chapter, code))
	else:
		col.add_child(_novel_block(screen, chapter, code))
	col.add_child(_status_block(screen, chapter, code))
	col.add_child(UI.rule_note("✓  %s\n✓  %s\n✓  %s" % [
		STRINGS.t(code, "Không kèm bài test khi đăng hoặc cập nhật chương."),
		STRINGS.t(code, "Không có âm thanh trong chương."),
		STRINGS.t(code, "Ký quỹ đã đặt trước đó được giữ nguyên.")
	], "neutral"))
	return card


static func _gate_reason(gate: Dictionary, code: String) -> String:
	var reason := str(gate.get("reason", "")).strip_edges()
	if reason.is_empty():
		reason = STRINGS.t(code, "Không thể sửa truyện lúc này")
	return reason


static func _locked_chips(screen: Control, code: String) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	flow.add_child(_locked_chip(STRINGS.t(code, "%d chương hiện có") % (screen.call("chapter_rows") as Array).size()))
	return flow


static func _chapter_picker(app: Control, screen: Control, chapter: Dictionary, code: String) -> Control:
	var index := int(chapter.get("index", 1))
	screen.call("mark_chapter_fields", index)
	var title := EDIT_TYPES.display_title(str(chapter.get("title", "")), index, code)
	var rows: Array = screen.call("chapter_rows")
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 3)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var kicker := UiKit.tracked(STRINGS.t(code, "Chương đang sửa").to_upper(), 6, UiKit.MUTED, 1)
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(kicker)
	var label := UiKit.label(title, 12, UiKit.INK, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(label)
	text.add_child(UiKit.wrap("%s · %s" % [
		EDIT_TYPES.price_label(chapter, code),
		STRINGS.t(code, "%d chương hiện có") % rows.size()
	], 8, UiKit.MUTED))
	var open := UiKit.button(STRINGS.t(code, "Đổi chương"), false, 10)
	open.custom_minimum_size = Vector2(0, 34)
	open.size_flags_horizontal = Control.SIZE_SHRINK_END
	open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open.pressed.connect(func() -> void: _open_picker(app, screen, rows, index, code))
	row.add_child(open)
	return card


static func _open_picker(app: Control, screen: Control, rows: Array, index: int, code: String) -> void:
	PICKER.open(app, rows, index, code, func(picked: int) -> void: screen.call("select_chapter", picked))


static func _title_block(screen: Control, chapter: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.add_child(COMP.field_label(STRINGS.t(code, "TIÊU ĐỀ CHƯƠNG")))
	var field := COMP.line_edit(str(chapter.get("title", "")), STRINGS.t(code, "Tiêu đề chương"), func(text: String) -> void:
		chapter["title"] = text
		screen.call("on_chapter_changed")
	)
	screen.set("chapter_title_field", field)
	box.add_child(field)
	return box


static func _price_block(screen: Control, chapter: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(COMP.field_label(STRINGS.t(code, "GIÁ MỞ KHÓA")))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label(STRINGS.t(code, "Giá hiện tại"), 7, UiKit.MUTED))
	box.add_child(head)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	box.add_child(row)
	var price_field := COMP.line_edit(str(chapter.get("price_text", "0")), "0", func(text: String) -> void:
		chapter["price_text"] = text
		var parsed := EDIT_TYPES.parsed_price(chapter)
		chapter["unlock_price_ink"] = int(parsed.get("value", -1)) if bool(parsed.get("ok", false)) else -1
		screen.call("on_chapter_changed")
	)
	price_field.custom_minimum_size = Vector2(92, 40)
	price_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	price_field.max_length = 6
	price_field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	price_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.set("chapter_price_field", price_field)
	row.add_child(price_field)
	row.add_child(UiKit.label("INK", 10, UiKit.GOLD, true))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var current := EDIT_TYPES.parsed_price(chapter)
	var current_value := int(current.get("value", -1)) if bool(current.get("ok", false)) else -1
	for value in EDIT_TYPES.PRICE_CHIPS:
		var amount := int(value)
		var label := STRINGS.t(code, "Miễn phí") if amount == 0 else "%s INK" % TYPES.number_text(float(amount), code)
		chips.add_child(_chip(label, current_value == amount, func() -> void: screen.call("set_chapter_price", amount), 8))
	box.add_child(chips)
	box.add_child(UiKit.wrap(STRINGS.t(code, "Giá chỉ áp dụng cho chương này; không in thêm INK và không đổi giá chương khác."), 8, UiKit.INK_2))
	return box


static func _novel_block(screen: Control, chapter: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(COMP.field_label(STRINGS.t(code, "NỘI DUNG CHƯƠNG") + " *"))
	head.add_child(UiKit.spacer())
	var counter := UiKit.label(EDIT_TYPES.page_text(chapter, code), 8, UiKit.MUTED)
	screen.set("chapter_count_label", counter)
	head.add_child(counter)
	box.add_child(head)
	var area := COMP.text_area(TYPES.body_text(chapter), 240, STRINGS.t(code, "Viết hoặc dán nội dung chương…"), func(text: String) -> void:
		chapter["body_text"] = text
		screen.call("on_chapter_changed")
	)
	screen.set("chapter_body_area", area)
	box.add_child(area)
	return box


static func _comic_block(screen: Control, chapter: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var images: Array = chapter.get("images", [])
	var check := PAGES.validate_pages(images, code)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(COMP.field_label(STRINGS.t(code, "TRANG TRUYỆN") + " *"))
	head.add_child(UiKit.spacer())
	var tone := UiKit.OK if bool(check.get("ok", false)) else (UiKit.ACCENT if not images.is_empty() else UiKit.MUTED)
	head.add_child(UiKit.label(STRINGS.t(code, "%d trang · %d đạt chuẩn") % [images.size(), int(check.get("passed_count", 0))], 8, tone))
	box.add_child(head)
	if images.is_empty():
		var empty := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(14, 16, 14, 16))
		var empty_row := VBoxContainer.new()
		empty_row.add_theme_constant_override("separation", 4)
		empty.add_child(empty_row)
		var glyph := UiKit.label("＋", 20, UiKit.LINE_STRONG)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_row.add_child(glyph)
		var hint := UiKit.wrap(STRINGS.t(code, "Chưa có trang nào. Thêm ảnh đạt chuẩn trước khi lưu."), 9, UiKit.INK_2)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_row.add_child(hint)
		box.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		box.add_child(grid)
		var rows: Array = check.get("rows", [])
		for i in images.size():
			var row: Dictionary = rows[i] if i < rows.size() else PAGES.validate_page(images[i], code)
			grid.add_child(_page_card(screen, images[i], row, i, images.size(), code))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	var add := UiKit.ghost_button(STRINGS.t(code, "Thêm ảnh trang"), 9)
	add.custom_minimum_size = Vector2(0, 34)
	add.pressed.connect(func() -> void: screen.call("pick_chapter_pages"))
	actions.add_child(add)

	var fix := UiKit.ghost_button(STRINGS.t(code, "Đưa ảnh lỗi về chuẩn"), 9)
	fix.custom_minimum_size = Vector2(0, 34)
	fix.pressed.connect(func() -> void: screen.call("fix_chapter_pages"))
	actions.add_child(fix)
	box.add_child(actions)
	var spec := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var spec_box := VBoxContainer.new()
	spec_box.add_theme_constant_override("separation", 3)
	spec.add_child(spec_box)
	spec_box.add_child(UiKit.tracked(STRINGS.t(code, "Chuẩn ảnh COMIC").to_upper(), 6, UiKit.ACCENT, 1))
	for line in PAGES.spec_lines(code):
		spec_box.add_child(UiKit.wrap("· %s" % str(line), 8, UiKit.INK_2))
	box.add_child(spec)
	return box


static func _page_card(screen: Control, image: Dictionary, row: Dictionary, position: int, total: int, code: String) -> Control:
	var ok := bool(row.get("ok", false))
	var panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.OK if ok else UiKit.ACCENT, 1, Vector4(8, 8, 8, 8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var thumb := PanelContainer.new()
	thumb.custom_minimum_size = Vector2(0, 92)
	thumb.clip_contents = true
	thumb.add_theme_stylebox_override("panel", UiKit.box(Color.from_string(str(image.get("tone", "263830")), UiKit.PINE_2), 8, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	col.add_child(thumb)
	var texture := _page_texture(image)
	if texture != null:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.custom_minimum_size = Vector2(0, 92)
		thumb.add_child(picture)
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 4)
	line.add_theme_constant_override("v_separation", 2)
	line.add_child(UiKit.label(STRINGS.t(code, "Trang %02d") % (position + 1), 9, UiKit.INK, true))
	line.add_child(UiKit.badge(STRINGS.t(code, "ĐẠT") if ok else STRINGS.t(code, "LỖI"), UiKit.OK if ok else UiKit.ACCENT, UiKit.OK_SOFT if ok else UiKit.ACCENT_SOFT))
	col.add_child(line)
	col.add_child(UiKit.wrap(str(row.get("summary", "—")), 7, UiKit.MUTED))
	if not ok:
		var problem := UiKit.wrap(str(row.get("message", "")), 7, UiKit.ACCENT_DARK)
		col.add_child(problem)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	var up := UiKit.ghost_button("↑", 9)
	up.custom_minimum_size = Vector2(28, 26)
	up.disabled = position <= 0
	up.pressed.connect(func() -> void: screen.call("move_chapter_page", position, -1))
	tools.add_child(up)
	var down := UiKit.ghost_button("↓", 9)
	down.custom_minimum_size = Vector2(28, 26)
	down.disabled = position >= total - 1
	down.pressed.connect(func() -> void: screen.call("move_chapter_page", position, 1))
	tools.add_child(down)
	tools.add_child(UiKit.spacer())
	var remove := UiKit.ghost_button("×", 11)
	remove.custom_minimum_size = Vector2(28, 26)
	remove.add_theme_color_override("font_color", UiKit.ACCENT)
	remove.pressed.connect(func() -> void: screen.call("remove_chapter_page", position))
	tools.add_child(remove)
	col.add_child(tools)
	return panel


static func _page_texture(image: Dictionary) -> Texture2D:
	var path := str(image.get("path", ""))
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var pixels := Image.load_from_file(path)
	if pixels == null or pixels.is_empty():
		return null
	return ImageTexture.create_from_image(pixels)


static func _status_block(screen: Control, chapter: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var dirty := bool(screen.call("chapter_is_dirty"))
	var label := UiKit.wrap(STRINGS.t(code, "Có thay đổi chưa lưu") if dirty else STRINGS.t(code, "Đã đồng bộ với bản đã lưu"), 8, UiKit.WARN_INK if dirty else UiKit.OK)
	screen.set("chapter_dirty_label", label)
	box.add_child(label)
	var notice := VBoxContainer.new()
	notice.add_child(validation_notice(chapter, code))
	screen.set("chapter_validation_box", notice)
	box.add_child(notice)
	return box


static func validation_notice(chapter: Dictionary, code: String) -> Control:
	var check := VALIDATE.validate(chapter, true, code)
	if bool(check.get("ok", false)):
		return UI.notice(STRINGS.t(code, "Chỉnh sửa hợp lệ · có thể lưu thay đổi."), "ok")
	return UI.notice(STRINGS.t(code, "Chưa thể lưu: %s") % str(check.get("message", "")), "warn")


static func _locked_chip(text: String, accent := false) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER_DEEP, 999, UiKit.LINE, 1, Vector4(8, 3, 8, 3)))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	row.add_child(UiKit.label("•", 8, UiKit.ACCENT if accent else UiKit.GOLD))
	row.add_child(UiKit.tracked(text, 6, UiKit.INK_2, 1))
	return panel


static func _chip(text: String, active: bool, callback: Callable, size: int = 9) -> Button:
	var button := UiKit.chip(text, active, size)
	button.custom_minimum_size = Vector2(0, 28)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button
