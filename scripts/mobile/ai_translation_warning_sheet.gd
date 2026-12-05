class_name AiTranslationWarningSheet
extends RefCounted

# Hộp thoại cảnh báo bản dịch AI cho ngôn ngữ ít phổ biến. Chặn tương tác phía
# sau, nền xanh navy sâu, đúng 2 lựa chọn: dùng bản dịch AI hoặc chuyển sang
# tiếng Anh (en). Bấm nền hoặc "Đóng" thì giữ nguyên ngôn ngữ hiện tại.

const WorldUi := preload("res://scripts/world_ui_languages.gd")
const World := preload("res://scripts/world_languages_catalog.gd")


static func open(app: Control, code: String, on_ai: Callable, on_english: Callable, on_cancel: Callable = Callable()) -> void:
	var row := World.find(code)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.sheet_layer.add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.05, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app._close_sheets()
			if on_cancel.is_valid():
				on_cancel.call()
	)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(scroll)
	scroll.add_child(margin)
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(center)

	var panel := UiKit.panel(UiKit.PINE, 22, UiKit.PINE_2, 1, Vector4(18, 18, 18, 16))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	col.add_child(UiKit.tracked(AppLanguage.t("Giao diện dịch bằng AI"), 8, UiKit.GOLD_BRIGHT, 3))
	col.add_child(UiKit.wrap(AppLanguage.t("Cảnh báo bản dịch AI"), 20, UiKit.CREAM, true))

	var name_card := UiKit.panel(UiKit.PINE_2, 12, Color(1, 1, 1, 0.08), 1, Vector4(12, 10, 12, 10))
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	name_card.add_child(name_row)
	name_row.add_child(UiKit.badge(code.to_upper(), UiKit.PINE, UiKit.CREAM))
	var name_col := VBoxContainer.new()
	name_col.add_theme_constant_override("separation", 2)
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_col)
	var native := str(row.get("native", ""))
	name_col.add_child(UiKit.wrap(native if not native.is_empty() else code.to_upper(), 15, UiKit.CREAM, true))
	var meta := "%s · %s" % [str(row.get("en", code.to_upper())), str(row.get("bcp47", code))]
	name_col.add_child(UiKit.wrap(meta, 9, Color(1, 1, 1, 0.62)))
	col.add_child(name_card)

	col.add_child(UiKit.wrap(AppLanguage.t("Bản dịch sang ngôn ngữ này sử dụng AI nên có thể không quá chính xác ở một số thuật ngữ hoặc câu lệnh. Nếu muốn trải nghiệm đầy đủ và chuẩn xác hơn, bạn có thể chuyển sang phiên bản tiếng Anh (English)."), 10, Color(1, 1, 1, 0.80)))
	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.12)))
	col.add_child(UiKit.wrap(AppLanguage.t("Lựa chọn này chỉ đổi nhãn giao diện và điều hướng."), 9, Color(1, 1, 1, 0.55)))

	var use_ai := UiKit.cream_button(AppLanguage.t("Dùng bản dịch AI"), 12)
	use_ai.name = "UseAiTranslation"
	use_ai.custom_minimum_size = Vector2(0, 42)
	use_ai.pressed.connect(func() -> void:
		app._close_sheets()
		on_ai.call()
	)
	col.add_child(use_ai)

	var use_english := UiKit.ghost_light(AppLanguage.t("Chuyển sang tiếng Anh (en)"), 11)
	use_english.name = "SwitchToEnglish"
	use_english.custom_minimum_size = Vector2(0, 40)
	use_english.pressed.connect(func() -> void:
		app._close_sheets()
		on_english.call()
	)
	col.add_child(use_english)

	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)
	var dim_tw := dim.create_tween()
	dim_tw.tween_property(dim, "color", Color(0.04, 0.06, 0.05, 0.62), 0.18)
