class_name ChapterPickerSheet
extends RefCounted

## Bảng chọn chương dạng danh sách có tìm kiếm, cùng kiểu với bộ chọn ngôn ngữ
## ở Hồ sơ: bộ truyện nhiều chương vẫn xem và chọn được hết thay vì dồn thành
## một hàng chip bị tràn. Không audio, không in INK, 100 INK = 1 Pi.

const STRINGS = preload("res://scripts/edit_story_chapter_strings.gd")
const TYPES = preload("res://scripts/chapter_editor_types.gd")
const EDIT_TYPES = preload("res://scripts/edit_story_chapter_types.gd")
const Fold = preload("res://scripts/world_languages_catalog.gd")

const MAX_ROWS := 200


static func open(app: Control, rows: Array, current: int, ui: String, on_pick: Callable) -> void:
	var sheet: Dictionary = app.open_sheet(STRINGS.t(ui, "Chọn chương"), 640.0)
	var box: VBoxContainer = sheet["box"]

	var search := LineEdit.new()
	search.placeholder_text = STRINGS.t(ui, "Tìm theo số chương hoặc tiêu đề…")
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(13))
	box.add_child(search)

	var summary := UiKit.wrap(STRINGS.t(ui, "%d chương hiện có") % rows.size(), 8, UiKit.MUTED)
	box.add_child(summary)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	box.add_child(list)

	var render := func(query: String) -> void:
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
		var matched := _filter(rows, query)
		if matched.is_empty():
			list.add_child(UiKit.wrap(STRINGS.t(ui, "Không tìm thấy chương phù hợp."), 11, UiKit.MUTED))
			return
		var shown := 0
		for raw in matched:
			if shown >= MAX_ROWS:
				break
			shown += 1
			list.add_child(_row(raw, current, ui, app, on_pick))
		if matched.size() > shown:
			list.add_child(UiKit.wrap(STRINGS.t(ui, "Đang hiện %d/%d chương — gõ số hoặc tên để tìm.") % [shown, matched.size()], 9, UiKit.MUTED))
	search.text_changed.connect(render)
	render.call("")
	search.grab_focus.call_deferred()


static func _filter(rows: Array, query: String) -> Array:
	var raw_query := query.strip_edges()
	var needle := Fold.normalize_search_text(raw_query)
	if needle.is_empty():
		return rows
	var wants_index := raw_query.is_valid_int()
	var index_query := str(int(raw_query)) if wants_index else ""
	var out: Array = []
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var index := int(row.get("index", 0))
		var title := Fold.normalize_search_text(str(row.get("title", "")))
		if title.contains(needle):
			out.append(row)
		elif wants_index and str(index) == index_query:
			out.append(row)
		elif not wants_index and str(index).begins_with(needle):
			out.append(row)
	return out


static func _row(raw: Variant, current: int, ui: String, app: Control, on_pick: Callable) -> Control:
	var row: Dictionary = raw
	var index := int(row.get("index", 0))
	var selected := index == current
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.ACCENT if selected else UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	card.add_child(line)

	var number := UiKit.label("%02d" % index, 13, UiKit.ACCENT if selected else UiKit.INK_2, true)
	number.custom_minimum_size = Vector2(28, 0)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(number)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 3)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	var title := EDIT_TYPES.plain_title(str(row.get("title", "")), index, ui)
	if title.is_empty():
		title = STRINGS.t(ui, "Chương %d") % index
	var title_label := UiKit.label(title, 12, UiKit.INK, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(title_label)
	var chapter: Dictionary = row.get("chapter", {})
	var meta := _price_text(row, ui)
	var size_text := _length_text(chapter, ui)
	if not size_text.is_empty():
		meta += " · " + size_text
	text.add_child(UiKit.wrap(meta, 8, UiKit.MUTED))

	var pick := UiKit.button(STRINGS.t(ui, "Đang sửa") if selected else STRINGS.t(ui, "Chọn chương này"), false, 9)
	pick.custom_minimum_size = Vector2(0, 34)
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	pick.disabled = selected
	pick.pressed.connect(func() -> void:
		app._close_sheets()
		on_pick.call(index)
	)
	line.add_child(pick)
	return card


static func _price_text(row: Dictionary, ui: String) -> String:
	var price := int(row.get("price", 0))
	if price <= 0:
		return STRINGS.t(ui, "Miễn phí")
	return "%s INK" % TYPES.number_text(float(price), ui)


static func _length_text(chapter: Dictionary, ui: String) -> String:
	if chapter.is_empty():
		return ""
	if str(chapter.get("format", TYPES.NOVEL)) == TYPES.COMIC:
		return STRINGS.t(ui, "%d trang ảnh") % (chapter.get("images", []) as Array).size()
	return STRINGS.t(ui, "%d từ") % TYPES.word_count(TYPES.body_text(chapter))
