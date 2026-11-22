class_name UI
extends RefCounted

## Lớp component ngữ nghĩa dùng chung cho mọi màn hình Inkwell.
## Quy ước: màn hình không tự dựng lại thẻ/tiêu đề/nhãn trạng thái/số dư nữa.


static func card(pad: Vector4 = Vector4(16, 14, 16, 14), bg: Color = UITokens.SURFACE, radius: int = UITokens.R_MD, border: Color = UITokens.LINE) -> PanelContainer:
	return UiKit.panel(bg, radius, border, 1, pad)


static func dark_card(pad: Vector4 = Vector4(16, 14, 16, 14), bg: Color = UITokens.SURFACE_DARK) -> PanelContainer:
	return UiKit.panel(bg, UITokens.R_LG, UITokens.SURFACE_DARK_LINE, 1, pad)


static func card_title(title: String, tag: String = "", tint: Color = UITokens.BRAND) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	var head := UiKit.label(title, UITokens.T_SECTION, UITokens.TEXT, true)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	row.add_child(UiKit.spacer())
	if not tag.is_empty():
		var label := UiKit.tracked(tag.to_upper(), UITokens.T_MICRO, tint, 1)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
	return row


static func section(title: String, meta: String = "", action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	var head := UiKit.label(title, UITokens.T_SECTION, UITokens.TEXT, true)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	if not meta.is_empty():
		var meta_label := UiKit.label(meta, UITokens.T_MICRO + 1, UITokens.TEXT_MUTED)
		meta_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(meta_label)
	row.add_child(UiKit.spacer())
	if not action.is_empty():
		var go := UiKit.ghost_button(action, UITokens.T_META)
		go.add_theme_color_override("font_color", UITokens.BRAND)
		if callback.is_valid():
			go.pressed.connect(callback)
		row.add_child(go)
	return row


static func status_pill(text: String, tone_name: String = "neutral", size: int = UITokens.T_MICRO + 1) -> Control:
	var t := UITokens.tone(tone_name)
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UiKit.box(Color(t["bg"]), UITokens.R_PILL, Color(t["line"]), 1, Vector4(8, 3, 9, 3)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(5, 5)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UiKit.box(Color(t["fg"]), 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	row.add_child(dot)
	row.add_child(UiKit.label(text, size, Color(t["fg"])))
	pill.add_child(row)
	return pill


static func countdown(text: String, meta: String = "") -> Control:
	var t := UITokens.tone("locked")
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.add_theme_stylebox_override("panel", UiKit.box(Color(t["bg"]), UITokens.R_PILL, Color(t["line"]), 1, Vector4(9, 3, 10, 3)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(UiKit.label("◷", 9, Color(t["fg"])))
	row.add_child(UiKit.label(text, UITokens.T_META, Color(t["fg"])))
	pill.add_child(row)
	if meta.is_empty():
		return pill
	var wrap := HBoxContainer.new()
	wrap.add_theme_constant_override("separation", 5)
	wrap.add_child(pill)
	var note := UiKit.label(meta, UITokens.T_MICRO + 1, UITokens.TEXT_MUTED)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.add_child(note)
	return wrap


static func currency(ink: float, opts: Dictionary = {}) -> Control:
	var dark := bool(opts.get("dark", false))
	var size := int(opts.get("size", 22))
	var caption := str(opts.get("caption", "Số dư khả dụng"))
	var show_pi := bool(opts.get("show_pi", true))
	var ink_color := UITokens.TEXT_ON_DARK if dark else UITokens.TEXT
	var muted := Color(0.96, 0.92, 0.85, 0.62) if dark else UITokens.TEXT_MUTED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label("%s INK" % UiKit.token(ink), size, ink_color, true))
	if not caption.is_empty():
		box.add_child(UiKit.tracked(caption.to_upper(), UITokens.T_MICRO, muted, 1))
	if not show_pi:
		return box
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	row.add_child(box)
	row.add_child(UiKit.spacer())
	var pi_col := VBoxContainer.new()
	pi_col.add_theme_constant_override("separation", 0)
	var pi_label := UiKit.label("≈ %s Pi" % MobileUi.pi_text(ink / 100.0), UITokens.T_META + 1, UITokens.GOLD_BRIGHT if dark else UITokens.GOLD)
	pi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pi_col.add_child(pi_label)
	var rate := UiKit.label("100 INK = 1 Pi", UITokens.T_MICRO, muted)
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pi_col.add_child(rate)
	pi_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pi_col)
	return row


static func stat(value: String, caption: String, tone_name: String = "neutral", size: int = 15) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label(value, size, UITokens.tone_fg(tone_name), true))
	box.add_child(UiKit.label(caption, UITokens.T_MICRO + 1, UITokens.TEXT_MUTED))
	return box


static func dark_stat(value: String, caption: String, tint: Color = UITokens.TEXT_ON_DARK) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label(value, 13, tint, true))
	box.add_child(UiKit.tracked(caption.to_upper(), UITokens.T_MICRO, Color(0.96, 0.92, 0.85, 0.55), 1))
	return box


static func empty_state(title: String, body: String, action: String = "", callback: Callable = Callable()) -> Control:
	var panel := UiKit.panel(UITokens.SURFACE_ALT, UITokens.R_MD, UITokens.LINE, 1, Vector4(14, 16, 14, 16))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UITokens.S_XS)
	panel.add_child(col)
	var glyph := UiKit.label("◎", 18, UITokens.TEXT_MUTED)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(glyph)
	var head := UiKit.label(title, UITokens.T_BODY, UITokens.TEXT, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var note := UiKit.wrap(body, UITokens.T_MICRO + 1, UITokens.TEXT_MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	if not action.is_empty():
		var go := UiKit.ghost_button(action, UITokens.T_META)
		go.add_theme_color_override("font_color", UITokens.BRAND)
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if callback.is_valid():
			go.pressed.connect(callback)
		col.add_child(go)
	return panel


static func notice(text: String, tone_name: String = "warning") -> Control:
	var t := UITokens.tone(tone_name)
	var panel := UiKit.panel(Color(t["bg"]), UITokens.R_SM, Color(t["line"]), 1, Vector4(10, 7, 11, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	var glyph := UiKit.label("!", 10, Color(t["fg"]))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(glyph)
	var body := UiKit.wrap(text, UITokens.T_MICRO + 1, UITokens.TEXT_2)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	panel.add_child(row)
	return panel


static func rule_note(text: String, tone_name: String = "neutral") -> Control:
	var t := UITokens.tone(tone_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	var bar := ColorRect.new()
	bar.color = Color(t["fg"], 0.55)
	bar.custom_minimum_size = Vector2(2, 0)
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	var body := UiKit.wrap(text, UITokens.T_MICRO + 1, UITokens.TEXT_MUTED)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	return row


static func segmented(options: Array, active: String, callback: Callable, size: int = UITokens.T_MICRO + 1) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", UITokens.S_XS + 1)
	flow.add_theme_constant_override("v_separation", UITokens.S_XS + 1)
	for entry in options:
		var label_text := str(entry[0])
		var key := str(entry[1])
		var chip := UiKit.chip(label_text, key == active, size)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.pressed.connect(func() -> void: callback.call(key))
		flow.add_child(chip)
	return flow


static func tone_button(text: String, tone_name: String, callback: Callable, size: int = UITokens.T_META) -> Button:
	var t := UITokens.tone(tone_name)
	var button := UiKit.button(text, false, size)
	button.add_theme_stylebox_override("normal", UiKit.box(Color(t["bg"]), UITokens.R_SM, Color(t["line"]), 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("hover", UiKit.box(Color(t["line"], 0.55), UITokens.R_SM, Color(t["line"]), 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("pressed", UiKit.box(Color(t["bg"]).darkened(0.04), UITokens.R_SM, Color(t["fg"]), 1, Vector4(12, 8, 12, 8)))
	button.add_theme_color_override("font_color", Color(t["fg"]))
	button.add_theme_color_override("font_hover_color", Color(t["fg"]))
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


static func confirm(app: Control, opts: Dictionary) -> void:
	var tone_name := str(opts.get("tone", "warning"))
	var sheet: Dictionary = app.open_sheet(str(opts.get("title", "Xác nhận")), 320.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap(str(opts.get("body", "")), UITokens.T_BODY - 1, UITokens.TEXT_2))
	if not str(opts.get("note", "")).is_empty():
		box.add_child(rule_note(str(opts.get("note", "")), tone_name))
	var footer: VBoxContainer = sheet["footer"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITokens.S_SM)
	var cancel := UiKit.button("Hủy", false, UITokens.T_META + 1)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void: app.close_sheet())
	row.add_child(cancel)
	var go := UiKit.button(str(opts.get("confirm", "Xác nhận")), true, UITokens.T_META + 1)
	if tone_name == "danger":
		go.add_theme_stylebox_override("normal", UiKit.box(UITokens.DANGER, UITokens.R_SM, UITokens.DANGER, 1, Vector4(16, 9, 16, 9)))
		go.add_theme_stylebox_override("hover", UiKit.box(UITokens.DANGER.darkened(0.12), UITokens.R_SM, UITokens.DANGER, 1, Vector4(16, 9, 16, 9)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var callback: Callable = opts.get("on_confirm", Callable())
	go.pressed.connect(func() -> void:
		app.close_sheet()
		if callback.is_valid():
			callback.call()
	)
	row.add_child(go)
	footer.add_child(row)


static func sim_button(text: String, callback: Callable) -> Button:
	var button := UiKit.button(text, false, UITokens.T_MICRO + 1)
	button.custom_minimum_size = Vector2(0, 32)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_stylebox_override("normal", UiKit.box(UITokens.SURFACE_ALT, UITokens.R_SM, UITokens.LINE, 1, Vector4(10, 7, 10, 7)))
	button.add_theme_stylebox_override("hover", UiKit.box(Color("#f6f0e4"), UITokens.R_SM, UITokens.LINE_STRONG, 1, Vector4(10, 7, 10, 7)))
	button.pressed.connect(callback)
	return button


static func add_rule_link(box: VBoxContainer, app: Control, topic: String) -> void:
	var labels := {
		"economy": "Quy định kinh tế & chia quỹ 20% / 80%",
		"moderation": "Quy trình tố cáo, phễu 48h và khiếu nại 100 INK",
		"assessment": "Quy chế đánh giá ngôn ngữ và lộ trình 3 bậc"
	}
	var go := UiKit.ghost_button("Xem " + str(labels.get(topic, "quy định") ) + " ›", UITokens.T_MICRO + 1)
	go.add_theme_color_override("font_color", UITokens.BRAND)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.pressed.connect(func() -> void: app.open_rules_sheet(topic))
	box.add_child(go)
