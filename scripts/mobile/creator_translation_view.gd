class_name CreatorTranslationView
extends Control

## Màn hình Dịch Thuật Sáng Tác — vai trò Tác giả.
## Mở từ nút "Vai trò Tác giả" của tab Dịch thuật trong Sáng tác.
## Chỉ bọc CreatorTranslationScreen bằng thanh tiêu đề gọn (nút quay lại + tiêu
## đề serif); 3 tab do CreatorTranslationScreen vẽ ngay dưới tiêu đề, đồng bộ với
## Trung tâm tố cáo.
## Dùng chung token màu của giao diện Sáng tác và chuỗi qua CreatorTranslationTypes.
## Kinh tế khép kín 100 INK = 1 Pi: màn hình không tự tạo thêm INK, không có audio.

const CT := preload("res://scripts/creator_translation_types.gd")

var app: Control


func build(p_app: Control) -> void:
	app = p_app
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 18)
	head_wrap.add_theme_constant_override("margin_right", 18)
	head_wrap.add_theme_constant_override("margin_top", 2)
	head_wrap.add_theme_constant_override("margin_bottom", 6)
	head_wrap.add_child(_header())
	root.add_child(head_wrap)

	var page: Dictionary = MobileUi.page(18, 4, 30)
	var scroll: ScrollContainer = page["scroll"]
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 14)
	CreatorTranslationScreen.new().build(app, col)


func _ui() -> String:
	return CT.ui_code(app.store)


func _header() -> Control:
	var ui := _ui()
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var back := UiKit.ghost_button(CT.t(ui, "‹ Quay lại"), 9)
	back.name = "CreatorTranslationBack"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(func() -> void: app.go_back())
	stack.add_child(back)
	var title_text := CT.t(ui, "Dịch Thuật Sáng Tác")
	if ui == "vi":
		title_text = "Dịch thuật sáng tác"
	var title := UiKit.label(title_text, 25, CT.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title)
	return stack


