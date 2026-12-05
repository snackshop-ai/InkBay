class_name CreatorTranslationTab
extends RefCounted

## Tab Dịch thuật trong Sáng tác: chỉ 2 nút chọn vai trò.
## "Dành cho tác giả" mở màn hình Dịch Thuật Sáng Tác (CreatorTranslationView);
## "Dành cho dịch giả và độc giả" mở Trung tâm Dịch giả (Trang dịch giả).
## Tab không render nội dung quản lý bản dịch hay bảng tin ngay bên dưới.
## Kinh tế khép kín 100 INK = 1 Pi: tab chỉ điều hướng, không tạo INK.

const DATA := preload("res://scripts/translation_hub_data.gd")

var app: Control
var host: VBoxContainer


func build(p_app: Control, p_host: VBoxContainer) -> void:
	app = p_app
	host = p_host
	host.add_child(_title())
	for role_key in [DATA.ROLE_AUTHOR, DATA.ROLE_PORTAL]:
		host.add_child(_role_card(str(role_key)))


func _title() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	stack.add_child(UiKit.label("Dịch thuật", 21, UiKit.INK, true))
	stack.add_child(UiKit.label("Chọn vai trò để mở màn hình dịch thuật tương ứng.", 9, UiKit.MUTED))
	return stack


func _role_card(role_key: String) -> Control:
	var title := DATA.card_title(role_key)
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	card.custom_minimum_size = Vector2(0, 78)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = "Mở màn hình dịch thuật — " + title
	card.gui_input.connect(func(event: InputEvent) -> void:
		var activate: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		activate = activate or (event is InputEventScreenTouch and event.pressed)
		if activate:
			_open_role(role_key)
			card.accept_event()
	)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	card.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	pad.add_child(row)
	var label := UiKit.label(title, 17, UiKit.INK, true)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var chevron := UiKit.label("›", 22, UiKit.ACCENT, true)
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chevron)
	return card


func _open_role(role_key: String) -> void:
	if DATA.screen_for(role_key) == DATA.SCREEN_CREATOR:
		app.show_creator_translation()
		return
	app.show_translator_portal("overview")
