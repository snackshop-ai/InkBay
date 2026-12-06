class_name MWriteChapterView
extends Control

## Màn Viết chương (WriteChapterScreen) cho một tác phẩm đã xuất bản.
## Đồng bộ màu với giao diện Sáng tác (UiKit): nền giấy, thẻ SURFACE/PAPER_2, chữ INK,
## tab và nút chính ACCENT đỏ son, thẻ nhấn PINE; vàng GOLD chỉ dành cho số INK/Pi.
## Không có audio, không bài test, không in INK thưởng. Giá mở khóa do tác giả nhập.

const TYPES = preload("res://scripts/chapter_editor_types.gd")
const SUGGEST = preload("res://scripts/get_suggested_chapter_unlock_price.gd")
const PAGES = preload("res://scripts/validate_comic_page_dimensions.gd")
const VALIDATE = preload("res://scripts/write_chapter_validation.gd")
const STRINGS = preload("res://scripts/write_chapter_strings.gd")
const GATE = preload("res://scripts/story_edit_gate_engine.gd")
const CREATOR_WORKS = preload("res://scripts/creator_works_engine.gd")

const SURFACE := UiKit.SURFACE
const FIELD_BG := UiKit.PAPER
const PAPER_DEEP := UiKit.PAPER_DEEP
const LINE := UiKit.LINE
const LINE_STRONG := UiKit.LINE_STRONG
const TEXT := UiKit.INK
const TEXT_2 := UiKit.INK_2
const MUTED := UiKit.MUTED
const FAINT := UiKit.MUTED
const ACCENT := UiKit.ACCENT
const ACCENT_DARK := UiKit.ACCENT_DARK
const ACCENT_SOFT := UiKit.ACCENT_SOFT
const ON_ACCENT := UiKit.CREAM
const GOLD := UiKit.GOLD
const GOLD_BRIGHT := UiKit.GOLD_BRIGHT
const OK := UiKit.OK
const OK_DIM := UiKit.OK_SOFT
const DANGER := UiKit.ACCENT
const DANGER_DIM := UiKit.ACCENT_SOFT
const PINE := UiKit.PINE
const PINE_2 := UiKit.PINE_2
const CREAM := UiKit.CREAM
const ON_DARK_MUTED := Color(0.96, 0.92, 0.85, 0.62)

const LANG_LABELS := {
	"vi": ["Tiếng Việt", "Vietnamese"],
	"en": ["English", "English"],
	"ja": ["日本語", "Japanese"],
	"ko": ["한국어", "Korean"],
	"es": ["Español", "Spanish"],
	"fr": ["Français", "French"],
	"th": ["ไทย", "Thai"],
	"zh": ["中文", "Chinese"]
}

var app: Control
var story_id := ""
var story: Dictionary = {}
var draft: Dictionary = {}

var _scroll: ScrollContainer
var _index_field: LineEdit
var _title_field: LineEdit
var _price_field: LineEdit
var _body_area: TextEdit
var _count_label: Label
var _status_label: Label
var _page_dialog: FileDialog
var _thumbs: Dictionary = {}
var _skip_capture := false


func build_for_story(p_app: Control, p_story_id: String) -> void:
	app = p_app
	story_id = p_story_id
	story = app.store.story_by_id(story_id)
	if story.is_empty():
		app.toast(_t("Không tìm thấy tác phẩm cần viết chương."))
		go_works()
		return
	draft = _draft_for(TYPES.next_index(app.store.chapters_of(story_id)))
	_render()


func go_works() -> void:
	app.studio_section = "works"
	app.show_studio()


func _draft_for(index: int) -> Dictionary:
	var chapters: Array = app.store.chapters_of(story_id)
	var previous: Dictionary = SUGGEST.previous_of(chapters, index)
	var next: Dictionary = TYPES.blank_draft(story, previous, index)
	next["story_status_choice"] = ""
	var suggested := int(next.get("unlock_price_ink", 0))
	next["suggested_price"] = suggested
	next["price_custom"] = false
	var saved: Dictionary = app.store.chapter_draft(story_id, int(next.get("index", 1)))
	if not saved.is_empty():
		next["title"] = str(saved.get("title", ""))
		next["body_text"] = str(saved.get("body_text", ""))
		next["story_status_choice"] = str(saved.get("story_status_choice", ""))
		var saved_price := int(saved.get("unlock_price_ink", suggested))
		next["unlock_price_ink"] = saved_price
		next["price_custom"] = saved_price != suggested
		next["images"] = (saved.get("images", []) as Array).duplicate(true)
	return next


# ---------------------------------------------------------------- ngôn ngữ

func _ui_code() -> String:
	return AppLanguage.normalize(str(app.store.settings.get("app_language", "")))


func _t(vi_text: String) -> String:
	return STRINGS.t(_ui_code(), vi_text)


func _language_label(code: String) -> String:
	var pair: Array = LANG_LABELS.get(code, [code.to_upper(), code.to_upper()])
	return AppLanguage.label(_ui_code(), str(pair[0]), str(pair[1]))


# ---------------------------------------------------------------- khung màn hình

func _render() -> void:
	if not _skip_capture:
		_capture_fields()
	_skip_capture = false
	var keep := 0
	if is_instance_valid(_scroll):
		keep = int(_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	_thumbs.clear()
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var page: Dictionary = MobileUi.page(16, 4, 18)
	_scroll = page["scroll"]
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)

	var gate := _gate()
	if not bool(gate.get("allowed", false)):
		col.add_child(_blocked_panel(gate))
		root.add_child(_footer())
		return

	col.add_child(_top_row())
	col.add_child(_header_card())
	col.add_child(_identity_card())
	col.add_child(_price_card())
	if str(draft.get("format", TYPES.NOVEL)) == TYPES.COMIC:
		col.add_child(_comic_card())
	else:
		col.add_child(_novel_card())
	col.add_child(_story_status_card())
	col.add_child(_rules_card())
	if not app.store.chapter_drafts_of(story_id).is_empty():
		col.add_child(_drafts_card())
	root.add_child(_footer())
	_update_status()
	_update_counters()
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = target


func _capture_fields() -> void:
	if is_instance_valid(_index_field):
		var raw := _index_field.text.strip_edges()
		if raw.is_valid_int():
			draft["index"] = maxi(1, raw.to_int())
	if is_instance_valid(_title_field):
		draft["title"] = _title_field.text
	if is_instance_valid(_price_field):
		var raw_price := _price_field.text.strip_edges()
		if raw_price.is_valid_int():
			draft["unlock_price_ink"] = maxi(0, raw_price.to_int())
	if is_instance_valid(_body_area):
		draft["body_text"] = _body_area.text


func _card(bg: Color = SURFACE, border: Color = LINE, pad := Vector4(14, 12, 14, 12)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(bg, 16, border, 1, pad))
	return panel


func _ghost(text: String, size: int = 10, on_press: Callable = Callable()) -> Button:
	var button := UiKit.ghost_button(text, size)
	button.add_theme_color_override("font_color", TEXT_2)
	button.add_theme_color_override("font_hover_color", ACCENT)
	button.add_theme_color_override("font_pressed_color", ACCENT_DARK)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("hover", UiKit.box(PAPER_DEEP, 8))
	button.add_theme_stylebox_override("pressed", UiKit.box(LINE, 8))
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _primary(text: String, size: int = 12, on_press: Callable = Callable()) -> Button:
	var button := UiKit.button(text, true, size)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _chip(text: String, active := false, on_press: Callable = Callable(), size: int = 9) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 28)
	button.add_theme_font_override("font", UiKit.ui_font())
	button.add_theme_font_size_override("font_size", UiKit.readable_font_size(size))
	button.add_theme_color_override("font_color", ON_ACCENT if active else TEXT_2)
	button.add_theme_color_override("font_hover_color", ON_ACCENT if active else TEXT)
	button.add_theme_color_override("font_pressed_color", ON_ACCENT)
	button.add_theme_stylebox_override("normal", UiKit.box(ACCENT if active else Color(0, 0, 0, 0), 999, Color(0, 0, 0, 0) if active else LINE, 1, Vector4(10, 4, 10, 4)))
	button.add_theme_stylebox_override("hover", UiKit.box(ACCENT_DARK if active else PAPER_DEEP, 999, Color(0, 0, 0, 0) if active else LINE_STRONG, 1, Vector4(10, 4, 10, 4)))
	button.add_theme_stylebox_override("pressed", UiKit.box(ACCENT_DARK, 999, ACCENT_DARK, 1, Vector4(10, 4, 10, 4)))
	button.add_theme_constant_override("outline_size", 0)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _format_label() -> String:
	return _t("Truyện tranh") if TYPES.format_of(story) == TYPES.COMIC else _t("Truyện chữ")


func _locked_chip(text: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(PAPER_DEEP, 999, LINE, 1, Vector4(8, 3, 8, 3)))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	row.add_child(UiKit.label("•", 8, GOLD))
	row.add_child(UiKit.tracked(text, 6, TEXT_2, 1))
	return panel


func _section_label(text: String, required := false) -> Control:
	var label_text := text
	if required:
		label_text = "%s *" % text
	return UiKit.tracked(label_text, 7, ACCENT if required else MUTED, 1)


func _field(text: String, placeholder: String, height: float = 40.0) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, height)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
	input.add_theme_color_override("font_color", TEXT)
	input.add_theme_color_override("font_placeholder_color", MUTED)
	input.add_theme_color_override("caret_color", ACCENT)
	input.add_theme_color_override("selection_color", ACCENT_SOFT)
	input.add_theme_stylebox_override("normal", UiKit.box(FIELD_BG, 10, LINE_STRONG, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(FIELD_BG, 10, ACCENT, 1, Vector4(11, 8, 11, 8)))
	return input


# ---------------------------------------------------------------- đầu màn hình

func _top_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var back := _ghost(_t("‹ Tác phẩm"), 9, go_works)
	row.add_child(back)
	return row


func _header_card() -> Control:
	var card := UiKit.panel(PINE, 18, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, 0.24), 1, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label(_t("Viết chương mới"), 11, GOLD_BRIGHT, true))
	head.add_child(UiKit.spacer())
	col.add_child(head)
	var title := UiKit.label(str(story.get("title", "")), 20, CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var chapters: Array = app.store.chapters_of(story_id)
	col.add_child(UiKit.wrap(_t("%d chương hiện có") % chapters.size(), 9, ON_DARK_MUTED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.add_child(_chip(_t("Chương kế tiếp %d") % TYPES.next_index(chapters), true, Callable(), 8))
	flow.add_child(_locked_chip(_t("Định dạng: %s") % _format_label()))
	flow.add_child(_locked_chip(_t("Ngôn ngữ gốc: %s") % _language_label(TYPES.original_language_of(story))))
	col.add_child(flow)
	return card


func _identity_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var index_group := VBoxContainer.new()
	index_group.add_theme_constant_override("separation", 5)
	row.add_child(index_group)
	index_group.add_child(_section_label(_t("SỐ CHƯƠNG"), true))
	var stepper := HBoxContainer.new()
	stepper.add_theme_constant_override("separation", 5)
	index_group.add_child(stepper)
	var minus := _ghost("−", 12, func() -> void: _step_index(-1))
	minus.custom_minimum_size = Vector2(34, 40)
	stepper.add_child(minus)
	_index_field = _field(str(draft.get("index", 1)), "1")
	_index_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_index_field.custom_minimum_size = Vector2(54, 40)
	_index_field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_index_field.text_submitted.connect(func(_text: String) -> void: _commit_index())
	_index_field.focus_exited.connect(_commit_index)
	stepper.add_child(_index_field)
	var plus := _ghost("+", 12, func() -> void: _step_index(1))
	plus.custom_minimum_size = Vector2(34, 40)
	stepper.add_child(plus)
	var title_group := VBoxContainer.new()
	title_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_group.add_theme_constant_override("separation", 5)
	row.add_child(title_group)
	title_group.add_child(_section_label(_t("TIÊU ĐỀ CHƯƠNG"), true))
	_title_field = _field(str(draft.get("title", "")), _t("Tiêu đề chương mới"))
	_title_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_group.add_child(_title_field)
	var exists: bool = not app.store.get_chapter(story_id, int(draft.get("index", 1))).is_empty()
	if exists:
		var existing_row := HBoxContainer.new()
		existing_row.add_theme_constant_override("separation", 6)
		existing_row.add_child(UiKit.wrap(_t("Chương %d đã có · xuất bản sẽ cập nhật chương này.") % int(draft.get("index", 1)), 8, UiKit.WARN_INK))
		existing_row.add_child(UiKit.spacer())
		existing_row.add_child(_chip(_t("Nhập chương đã có"), false, _load_existing_chapter, 8))
		col.add_child(existing_row)
	return card


func _step_index(delta: int) -> void:
	_capture_fields()
	_set_index(maxi(1, int(draft.get("index", 1)) + delta))


func _commit_index() -> void:
	if not is_instance_valid(_index_field):
		return
	var raw := _index_field.text.strip_edges()
	if not raw.is_valid_int():
		_index_field.text = str(draft.get("index", 1))
		return
	var value := maxi(1, raw.to_int())
	_index_field.text = str(value)
	_set_index(value)


func _set_index(value: int) -> void:
	_capture_fields()
	var untitled_or_empty := str(draft.get("title", "")).strip_edges().is_empty()
	draft["index"] = value
	var chapters: Array = app.store.chapters_of(story_id)
	var previous: Dictionary = SUGGEST.previous_of(chapters, value)
	var previous_price := SUGGEST.from_chapter(previous)
	var existing: Dictionary = app.store.get_chapter(story_id, value)
	var base_price := SUGGEST.initial_for(chapters, value, existing)
	draft["previous_index"] = int(previous.get("index", 0))
	draft["previous_price_ink"] = previous_price
	draft["suggested_price"] = base_price
	if not bool(draft.get("price_custom", false)):
		draft["unlock_price_ink"] = base_price
	if untitled_or_empty and not existing.is_empty():
		draft["title"] = ""
	_skip_capture = true
	_render()


func _load_existing_chapter() -> void:
	var chapter: Dictionary = app.store.get_chapter(story_id, int(draft.get("index", 1)))
	if chapter.is_empty():
		return
	draft["title"] = str(chapter.get("title", ""))
	draft["unlock_price_ink"] = int(chapter.get("unlock_price_ink", chapter.get("price", 0)))
	draft["body_text"] = TYPES.body_text(chapter)
	draft["images"] = (chapter.get("images", []) as Array).duplicate(true)
	_skip_capture = true
	_render()
	app.toast(_t("Chương %d đã có · xuất bản sẽ cập nhật chương này.") % int(draft.get("index", 1)))


func _price_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var existing_chapter: Dictionary = app.store.get_chapter(story_id, int(draft.get("index", 1)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_section_label(_t("GIÁ MỞ KHÓA")))
	head.add_child(UiKit.spacer())
	col.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	_price_field = _field(str(int(draft.get("unlock_price_ink", 0))), "0")
	_price_field.custom_minimum_size = Vector2(88, 40)
	_price_field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_price_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_field.text_changed.connect(_on_price_text_changed)
	row.add_child(_price_field)
	row.add_child(UiKit.label("INK", 10, GOLD, true))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var suggested := int(draft.get("suggested_price", draft.get("previous_price_ink", 0)))
	var values: Array = _price_chips(suggested)
	for value in values:
		var amount: int = value
		var label_text := _t("Miễn phí") if amount == 0 else "%s INK" % TYPES.number_text(float(amount), _ui_code())
		chips.add_child(_chip(label_text, int(draft.get("unlock_price_ink", 0)) == amount, func() -> void: _set_price(amount), 8))
	col.add_child(chips)
	var note := ""
	var previous_index := int(draft.get("previous_index", 0))
	if not existing_chapter.is_empty():
		note = _t("Chương %d đã có giá %s INK · sửa được trước khi xuất bản") % [int(draft.get("index", 1)), TYPES.number_text(float(suggested), _ui_code())]
	elif previous_index > 0:
		note = _t("Tự nhận diện %s INK từ chương %d") % [TYPES.number_text(float(suggested), _ui_code()), previous_index]
	else:
		note = _t("Chưa có chương trước · giá đề xuất 0 INK")
	col.add_child(UiKit.wrap(note, 8, TEXT_2))
	col.add_child(UiKit.wrap(_t("Bạn có thể sửa giá. Giá các chương cũ giữ nguyên, không in thêm INK."), 8, MUTED))
	return card


func _price_chips(suggested: int) -> Array:
	var values: Array = [0]
	if suggested <= 0:
		return values + [100, 500, 1000, 2500]
	for factor in [0.5, 1.0, 2.0]:
		var amount := maxi(1, int(round(float(suggested) * float(factor))))
		if not values.has(amount):
			values.append(amount)
	return values


func _on_price_text_changed(text: String) -> void:
	var digits := ""
	for i in text.length():
		var ch := text.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits != text and is_instance_valid(_price_field):
		_price_field.text = digits
		_price_field.caret_column = digits.length()
	draft["unlock_price_ink"] = digits.to_int() if not digits.is_empty() else 0
	draft["price_custom"] = true
	_update_status()


func _set_price(ink: int) -> void:
	_capture_fields()
	var amount := maxi(0, ink)
	draft["unlock_price_ink"] = amount
	draft["price_custom"] = amount != int(draft.get("suggested_price", 0))
	_skip_capture = true
	_render()


# ---------------------------------------------------------------- NOVEL

func _novel_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_section_label(_t("NỘI DUNG CHƯƠNG"), true))
	head.add_child(UiKit.spacer())
	_count_label = UiKit.label("", 8, MUTED)
	head.add_child(_count_label)
	col.add_child(head)
	_body_area = TextEdit.new()
	_body_area.text = str(draft.get("body_text", ""))
	_body_area.placeholder_text = _t("Viết hoặc dán nội dung chương. Cách nhau một dòng trống giữa các đoạn…")
	_body_area.custom_minimum_size = Vector2(0, 330)
	_body_area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body_area.add_theme_font_override("font", UiKit.serif_font())
	_body_area.add_theme_font_size_override("font_size", UiKit.readable_font_size(14))
	_body_area.add_theme_constant_override("line_spacing", 6)
	_body_area.add_theme_color_override("font_color", TEXT)
	_body_area.add_theme_color_override("font_placeholder_color", MUTED)
	_body_area.add_theme_color_override("caret_color", ACCENT)
	_body_area.add_theme_color_override("selection_color", ACCENT_SOFT)
	_body_area.add_theme_stylebox_override("normal", UiKit.box(FIELD_BG, 12, LINE_STRONG, 1, Vector4(13, 11, 13, 11)))
	_body_area.add_theme_stylebox_override("focus", UiKit.box(FIELD_BG, 12, ACCENT, 1, Vector4(13, 11, 13, 11)))
	_body_area.text_changed.connect(_update_counters)
	col.add_child(_body_area)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	tools.add_child(UiKit.wrap(_t("Viết hoặc dán nội dung chương. Cách nhau một dòng trống giữa các đoạn…"), 7, FAINT))
	tools.add_child(UiKit.spacer())
	col.add_child(tools)
	return card


func _story_status_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(_section_label(_t("TÌNH TRẠNG TRUYỆN"), true))
	var choices := HFlowContainer.new()
	choices.add_theme_constant_override("h_separation", 6)
	choices.add_theme_constant_override("v_separation", 6)
	var selected := str(draft.get("story_status_choice", ""))
	for status in ["Đang ra", "Hoàn thành"]:
		var status_value: String = status
		choices.add_child(_chip(_t(status_value), selected == status_value, func() -> void: _set_story_status(status_value), 9))
	col.add_child(choices)
	if selected.is_empty():
		col.add_child(UiKit.wrap(_t("Bắt buộc chọn tình trạng truyện trước khi xuất bản chương."), 8, MUTED))
	return card


func _set_story_status(status: String) -> void:
	if status not in ["Đang ra", "Hoàn thành"]:
		return
	_capture_fields()
	draft["story_status_choice"] = status
	_skip_capture = true
	_render()


func _update_counters() -> void:
	if not is_instance_valid(_count_label):
		return
	var text := ""
	if is_instance_valid(_body_area):
		text = _body_area.text
		draft["body_text"] = text
	_count_label.text = _t("%d từ · %d ký tự · %d đoạn") % [TYPES.word_count(text), TYPES.char_count(text), TYPES.paragraphs(text).size()]




# ---------------------------------------------------------------- COMIC

func _comic_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var images: Array = draft.get("images", [])
	var check: Dictionary = PAGES.validate_pages(images, _ui_code())
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_section_label(_t("TRANG TRUYỆN"), true))
	head.add_child(UiKit.spacer())
	var status_color := OK if bool(check.get("ok", false)) else (DANGER if not images.is_empty() else MUTED)
	head.add_child(UiKit.label(_t("%d trang · %d đạt chuẩn") % [images.size(), int(check.get("passed_count", 0))], 8, status_color))
	col.add_child(head)
	if images.is_empty():
		var empty := _card(PAPER_DEEP, LINE, Vector4(14, 18, 14, 18))
		var empty_box := VBoxContainer.new()
		empty_box.add_theme_constant_override("separation", 6)
		empty.add_child(empty_box)
		var glyph := UiKit.label("＋", 22, LINE_STRONG)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_box.add_child(glyph)
		var message := UiKit.wrap(_t("Chưa có trang nào. Thêm ảnh đạt chuẩn trước khi xuất bản."), 9, TEXT_2)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_box.add_child(message)
		col.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		col.add_child(grid)
		var rows: Array = check.get("rows", [])
		for i in images.size():
			var row: Dictionary = rows[i] if i < rows.size() else PAGES.validate_page(images[i], _ui_code())
			grid.add_child(_page_card(i, images[i], row, images.size()))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var add := _ghost(_t("Thêm ảnh trang"), 9, _pick_pages)
	add.add_theme_color_override("font_color", ACCENT)
	add.add_theme_color_override("font_hover_color", ACCENT_DARK)
	add.add_theme_stylebox_override("normal", UiKit.box(ACCENT_SOFT, 11, LINE, 1, Vector4(11, 7, 11, 7)))
	add.add_theme_stylebox_override("hover", UiKit.box(ACCENT_SOFT, 11, ACCENT, 1, Vector4(11, 7, 11, 7)))
	add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(add)
	col.add_child(actions)
	var spec := _card(PAPER_DEEP, LINE, Vector4(12, 10, 12, 10))
	var spec_box := VBoxContainer.new()
	spec_box.add_theme_constant_override("separation", 4)
	spec.add_child(spec_box)
	spec_box.add_child(UiKit.tracked(_t("Chuẩn ảnh COMIC"), 6, ACCENT, 1))
	for line in PAGES.spec_lines(_ui_code()):
		spec_box.add_child(UiKit.wrap("· %s" % str(line), 8, TEXT_2))
	col.add_child(spec)
	return card


func _page_card(position: int, image: Dictionary, row: Dictionary, total: int) -> Control:
	var ok := bool(row.get("ok", false))
	var card := _card(PAPER_DEEP, OK if ok else DANGER if total > 0 else LINE, Vector4(8, 8, 8, 8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	var thumb := PanelContainer.new()
	thumb.custom_minimum_size = Vector2(0, 112)
	thumb.clip_contents = true
	var tone := Color.from_string(str(image.get("tone", PINE_2.to_html(false))), PINE_2)
	thumb.add_theme_stylebox_override("panel", UiKit.box(tone, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	col.add_child(thumb)
	var texture := _page_texture(image)
	if texture != null:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.custom_minimum_size = Vector2(0, 112)
		thumb.add_child(picture)
	else:
		var skeleton := VBoxContainer.new()
		skeleton.add_theme_constant_override("separation", 5)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 10)
		pad.add_theme_constant_override("margin_right", 10)
		pad.add_theme_constant_override("margin_top", 12)
		pad.add_theme_constant_override("margin_bottom", 12)
		pad.add_child(skeleton)
		thumb.add_child(pad)
		for line in 4:
			var bar := ColorRect.new()
			bar.color = Color(CREAM, 0.34)
			bar.custom_minimum_size = Vector2(0, 5 if line > 0 else 9)
			skeleton.add_child(bar)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.add_child(UiKit.label(_t("Trang %02d") % (position + 1), 9, TEXT, true))
	line.add_child(UiKit.spacer())
	var badge_bg := OK_DIM if ok else DANGER_DIM
	var badge_fg := OK if ok else DANGER
	line.add_child(UiKit.badge(_t("ĐẠT") if ok else _t("LỖI"), badge_fg, badge_bg))
	col.add_child(line)
	col.add_child(UiKit.label(str(row.get("summary", "—")), 7, MUTED))
	if not ok:
		var problem := str(row.get("message", ""))
		if not problem.is_empty():
			var warn := UiKit.wrap(problem, 7, DANGER)
			col.add_child(warn)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	var up := _ghost("↑", 9, func() -> void: _move_page(position, -1))
	up.custom_minimum_size = Vector2(28, 26)
	up.disabled = position <= 0
	tools.add_child(up)
	var down := _ghost("↓", 9, func() -> void: _move_page(position, 1))
	down.custom_minimum_size = Vector2(28, 26)
	down.disabled = position >= total - 1
	tools.add_child(down)
	tools.add_child(UiKit.spacer())
	var remove := _ghost("×", 11, func() -> void: _remove_page(position))
	remove.custom_minimum_size = Vector2(28, 26)
	remove.add_theme_color_override("font_color", DANGER)
	tools.add_child(remove)
	col.add_child(tools)
	return card


func _page_texture(image: Dictionary) -> Texture2D:
	var path := str(image.get("path", ""))
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	if _thumbs.has(path):
		return _thumbs[path] as Texture2D
	var pixels := Image.load_from_file(path)
	if pixels == null or pixels.is_empty():
		return null
	var texture := ImageTexture.create_from_image(pixels)
	_thumbs[path] = texture
	return texture


func _move_page(position: int, delta: int) -> void:
	var images: Array = (draft.get("images", []) as Array).duplicate(true)
	var target := position + delta
	if position < 0 or position >= images.size() or target < 0 or target >= images.size():
		return
	var row: Variant = images[position]
	images[position] = images[target]
	images[target] = row
	draft["images"] = images
	_render()


func _remove_page(position: int) -> void:
	var images: Array = (draft.get("images", []) as Array).duplicate(true)
	if position < 0 or position >= images.size():
		return
	images.remove_at(position)
	draft["images"] = images
	_render()


func _pick_pages() -> void:
	if is_instance_valid(_page_dialog):
		_page_dialog.grab_focus()
		return
	var dialog := FileDialog.new()
	dialog.title = _t("Thêm ảnh trang")
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = false
	dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp", _t("Ảnh đúng chuẩn của ứng dụng"))
	dialog.files_selected.connect(func(paths: PackedStringArray) -> void:
		dialog.queue_free()
		_import_pages(paths)
	)
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	_page_dialog = dialog
	get_tree().root.add_child(dialog)
	dialog.popup_centered_ratio(0.9)


func _import_pages(paths: PackedStringArray) -> void:
	_capture_fields()
	var images: Array = (draft.get("images", []) as Array).duplicate(true)
	var added := 0
	var rejected: Array = []
	var stamp := int(Time.get_unix_time_from_system() * 1000.0) % 1000000
	for path in paths:
		if images.size() >= TYPES.MAX_COMIC_PAGES:
			break
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			rejected.append("%s: %s" % [path.get_file(), _t("Không mở được tệp")])
			continue
		var size_kb := float(file.get_length()) / 1024.0
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty():
			rejected.append("%s: %s" % [path.get_file(), _t("Không đọc được ảnh")])
			continue
		var image := {
			"id": "page-%d-%d" % [stamp, images.size() + 1],
			"label": "Trang %02d" % (images.size() + 1),
			"width": pixels.get_width(),
			"height": pixels.get_height(),
			"size_kb": size_kb,
			"format": _format_from_path(path),
			"tone": PINE_2.to_html(false),
			"path": path
		}
		var check := PAGES.validate_page(image, _ui_code())
		if not bool(check.get("ok", false)):
			rejected.append("%s: %s" % [path.get_file(), str(check.get("message", ""))])
			continue
		images.append(image)
		added += 1
	draft["images"] = images
	_render()
	if added > 0:
		app.toast(_t("Đã thêm %d trang đạt chuẩn.") % added)
	if not rejected.is_empty():
		app.toast(_t("Bỏ qua %d tệp: %s") % [rejected.size(), str(rejected[0])])


func _format_from_path(path: String) -> String:
	match path.get_extension().to_lower():
		"png":
			return "PNG"
		"jpg", "jpeg":
			return "JPG"
		"webp":
			return "WEBP"
	return ""


# ---------------------------------------------------------------- quy tắc & nháp

func _rules_card() -> Control:
	var card := _card(UiKit.PAPER_2, LINE, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	col.add_child(UiKit.wrap("✓  " + _t("Không kèm bài test khi đăng hoặc cập nhật chương."), 8, OK))
	col.add_child(UiKit.wrap("✓  " + _t("Định dạng đã khóa sau khi xuất bản."), 8, TEXT_2))
	col.add_child(UiKit.wrap("✓  " + _t("Ký quỹ đã đặt trước đó được giữ nguyên."), 8, MUTED))
	return card


func _drafts_card() -> Control:
	var card := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(_section_label(_t("BẢN NHÁP ĐÃ LƯU")))
	for raw in app.store.chapter_drafts_of(story_id):
		var saved: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		var title_text := str(saved.get("title", "")).strip_edges()
		if title_text.is_empty():
			title_text = _t("Chưa đặt tên")
		info.add_child(UiKit.label(_t("Chương %d · %s") % [int(saved.get("index", 0)), title_text], 9, TEXT))
		info.add_child(UiKit.label(str(saved.get("saved_at", "")), 7, FAINT))
		row.add_child(info)
		var index_value := int(saved.get("index", 0))
		row.add_child(_chip(_t("Mở"), false, func() -> void: _open_draft(index_value), 8))
		row.add_child(_ghost("×", 10, func() -> void: _delete_draft(index_value)))
		col.add_child(row)
	return card


func _open_draft(index: int) -> void:
	var saved: Dictionary = app.store.chapter_draft(story_id, index)
	if saved.is_empty():
		return
	draft = TYPES.blank_draft(story, SUGGEST.previous_of(app.store.chapters_of(story_id), index), index)
	draft["title"] = str(saved.get("title", ""))
	draft["body_text"] = str(saved.get("body_text", ""))
	draft["story_status_choice"] = str(saved.get("story_status_choice", ""))
	draft["unlock_price_ink"] = int(saved.get("unlock_price_ink", 0))
	draft["images"] = (saved.get("images", []) as Array).duplicate(true)
	_render()


func _delete_draft(index: int) -> void:
	if app.store.delete_chapter_draft(story_id, index):
		app.toast(_t("Đã xóa nháp chương %d.") % index)
		_render()


func _save_draft() -> void:
	_capture_fields()
	if app.store.story_by_id(story_id).is_empty():
		app.toast(_t("Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."))
		return
	var check := VALIDATE.can_save_draft(draft, true, _ui_code())
	if not bool(check.get("ok", false)):
		app.toast(str(check.get("message", "")))
		return
	var result: Dictionary = app.store.save_chapter_draft(story_id, draft)
	if not bool(result.get("ok", false)):
		app.toast(_t("Không tìm thấy tác phẩm cần viết chương."))
		return
	app.toast(_t("Đã lưu nháp chương %d.") % int(draft.get("index", 1)))
	_render()


# ---------------------------------------------------------------- cổng & xuất bản

func _gate() -> Dictionary:
	story = app.store.story_by_id(story_id)
	if story.is_empty():
		return {"allowed": false, "reason": _t("Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."), "mode": GATE.MODE_BLOCKED}
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if app.author_publish != null else {}
	var open_case: Dictionary = {}
	for raw in CREATOR_WORKS.report_cases(app.report_center, story_id):
		if typeof(raw) == TYPE_DICTIONARY and ReportCenterTypes.is_confirmed_violation(raw):
			open_case = raw
			break
	return GATE.evaluate(story, escrow, int(Time.get_unix_time_from_system()), open_case)


func _blocked_panel(gate: Dictionary) -> Control:
	var card := _card(ACCENT_SOFT, ACCENT, Vector4(14, 14, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.tracked(_t("Không thể viết chương lúc này").to_upper(), 7, DANGER, 1))
	col.add_child(UiKit.label(str(story.get("title", "")), 16, TEXT, true))
	col.add_child(UiKit.wrap(_t("Lý do: %s") % str(gate.get("reason", "")), 9, TEXT_2))
	col.add_child(UiKit.wrap(_t("Ký quỹ đã đặt trước đó được giữ nguyên."), 8, MUTED))
	var back := _ghost(_t("‹ Tác phẩm"), 10, go_works)
	back.custom_minimum_size = Vector2(0, 38)
	col.add_child(back)
	return card


func _footer() -> Control:
	var panel := PanelContainer.new()
	var style := UiKit.box(SURFACE, 0, LINE, 0, Vector4(16, 9, 16, 14))
	style.border_width_top = 1
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	_status_label = UiKit.label("", 8, MUTED)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var save := _ghost(_t("Lưu nháp"), 11, _save_draft)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.custom_minimum_size = Vector2(0, 42)
	row.add_child(save)
	var publish := _primary(_t("Xuất bản chương"), 11, _publish)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 42)
	row.add_child(publish)
	return panel


func _update_status() -> void:
	if not is_instance_valid(_status_label):
		return
	_capture_fields()
	var chapters: Array = app.store.chapters_of(story_id)
	var check: Dictionary = VALIDATE.validate(draft, chapters.size(), not app.store.story_by_id(story_id).is_empty(), _ui_code())
	if bool(check.get("ok", false)):
		_status_label.text = "✓  " + _t("Sẵn sàng xuất bản")
		_status_label.add_theme_color_override("font_color", OK)
	else:
		_status_label.text = _t("Chưa thể xuất bản: %s") % str(check.get("message", ""))
		_status_label.add_theme_color_override("font_color", DANGER)


func _publish() -> void:
	_capture_fields()
	var gate := _gate()
	if not bool(gate.get("allowed", false)):
		_render()
		app.toast(_t("Lý do: %s") % str(gate.get("reason", "")))
		return
	var chapters: Array = app.store.chapters_of(story_id)
	var check := VALIDATE.validate(draft, chapters.size(), true, _ui_code())
	if not bool(check.get("ok", false)):
		app.toast(_t("Chưa thể xuất bản: %s") % str(check.get("message", "")))
		_update_status()
		return
	var result: Dictionary = app.store.publish_chapter(story_id, draft)
	if not bool(result.get("ok", false)):
		app.toast(_t("Không tìm thấy tác phẩm cần viết chương."))
		_render()
		return
	var index := int(result.get("index", draft.get("index", 1)))
	if bool(result.get("created", true)):
		app.toast(_t("Đã xuất bản chương %d.") % index)
	else:
		app.toast(_t("Đã cập nhật chương %d.") % index)
	go_works()
