class_name ExplainComponents
extends RefCounted

# Khối giải thích tái sử dụng cho các điểm "xem chi tiết".
# Bề mặt chính chỉ có một nút nhỏ "Cách hoạt động"; nội dung dài nằm trong
# bottom sheet 3 phần: (a) Vai trò & tác dụng, (b) Các bước cần làm,
# (c) Quy tắc sổ cái & lưu ý. Màu navy + trắng + vàng ánh kim, chuỗi qua
# AppLanguage (mặc định en), không audio.

const Help = preload("res://scripts/help_content.gd")

const CREAM_DIM := Color(0.96, 0.92, 0.85, 0.74)
const GOLD_LINE := Color(0.91, 0.76, 0.48, 0.32)
const STEP_BG := Color(1, 1, 1, 0.06)


static func info_button(app: Control, topic: String, dark: bool = false, label: String = "Cách hoạt động") -> Button:
	var button: Button = UiKit.ghost_light(label, 8) if dark else UiKit.chip(label, false, 8)
	button.custom_minimum_size = Vector2(0, 28)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: open(app, topic))
	return button


static func open(app: Control, topic: String) -> void:
	var data: Dictionary = Help.topic(topic)
	open_custom(app, str(data.get("title", "")), str(data.get("role", "")), data.get("steps", []), data.get("rules", []))


static func open_custom(app: Control, title: String, role: String, steps: Array, rules: Array) -> void:
	var sheet: Dictionary = app.open_sheet(title, 660.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 12)
	box.add_child(_head(title))
	sections_into(app, box, role, steps, rules)
	var footer: VBoxContainer = sheet["footer"]
	var close := UiKit.button("Đã hiểu", true, 11)
	close.custom_minimum_size = Vector2(0, 42)
	close.pressed.connect(func() -> void: app.call("_close_sheets"))
	footer.add_child(close)


static func sections_into(app: Control, box: VBoxContainer, role: String, steps: Array, rules: Array) -> void:
	var role_box := _section_shell(box, "VAI TRÒ & TÁC DỤNG")
	role_box.add_child(UiKit.wrap(role, 9, UiKit.INK_2))
	if not steps.is_empty():
		var step_box := _section_shell(box, "CÁC BƯỚC CẦN LÀM")
		for index in range(steps.size()):
			step_box.add_child(_step_row(index + 1, str(steps[index])))
	if not rules.is_empty():
		var rule_box := _section_shell(box, "QUY TẮC SỔ CÁI & LƯU Ý")
		for text in rules:
			rule_box.add_child(_rule_row(str(text)))


static func _head(title: String) -> Control:
	var panel := UiKit.panel(UiKit.PINE, 16, GOLD_LINE, 1, Vector4(14, 12, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var kicker := UiKit.tracked("HƯỚNG DẪN · VAI TRÒ & QUY TẮC", 7, UiKit.GOLD_BRIGHT, 2)
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Nhãn có khoảng chữ rộng hơn nhiều ở tiếng Đức/Nga; cho xuống dòng để
	# huy hiệu "KHÉP KÍN" không bị đẩy ra ngoài khung sheet.
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(kicker)
	row.add_child(UiKit.badge("KHÉP KÍN", UiKit.CREAM, Color("#2f6b4f")))
	col.add_child(row)
	var title_label := UiKit.label(title, 20, UiKit.CREAM, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title_label)
	return panel


static func _section_shell(box: VBoxContainer, title: String) -> VBoxContainer:
	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(13, 11, 13, 12))
	box.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var bar := ColorRect.new()
	bar.color = UiKit.GOLD
	bar.custom_minimum_size = Vector2(3, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(bar)
	var heading := UiKit.tracked(title, 7, UiKit.GOLD, 2)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(heading)
	col.add_child(head)
	return col


static func _step_row(index: int, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var badge := UiKit.panel(STEP_BG, 10, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3))
	badge.custom_minimum_size = Vector2(24, 0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var number := UiKit.label(str(index), 10, UiKit.GOLD, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(number)
	row.add_child(badge)
	row.add_child(UiKit.wrap(text, 9, UiKit.INK_2))
	return row


static func _rule_row(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var dot := UiKit.label("•", 11, UiKit.GOLD)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(dot)
	row.add_child(UiKit.wrap(text, 8, UiKit.INK_2))
	return row
