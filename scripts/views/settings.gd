class_name SettingsView
extends Control

const THEMES := {
	"light": {"bg": "#f7f2e8", "ink": "#241f19", "line": "#e3d7c5"},
	"sepia": {"bg": "#efe2c9", "ink": "#35281a", "line": "#dcc9a6"},
	"dark": {"bg": "#14110f", "ink": "#e9e1d3", "line": "#2c2621"},
	"night": {"bg": "#0b0a09", "ink": "#cfc6b8", "line": "#241f1b"}
}

var app: Control
var reset_armed := false
var reset_button: Button


func build(p_app: Control) -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 26)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)

	var back := UiKit.ghost_button("<  Quay lại", 12)
	back.text = "‹  Quay lại"
	back.add_theme_font_size_override("font_size", 11)
	back.custom_minimum_size = Vector2(0, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.back_to_tab())
	col.add_child(back)
	col.add_child(UiKit.label("Cài đặt", 28, UiKit.INK, true))
	col.add_child(_reading_card())
	col.add_child(_account_card())
	col.add_child(_data_card())
	col.add_child(_about_card())


func _card(title: String) -> Array:
	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(16, 14, 16, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 14, UiKit.INK, true))
	return [panel, box]


func _reading_card() -> Control:
	var parts := _card("Đọc truyện")
	var box: VBoxContainer = parts[1]

	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 8)
	var theme_row_label := UiKit.label("Nền đọc", 12, UiKit.INK_2)
	theme_row_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	theme_row.add_child(theme_row_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_row.add_child(fill)
	for key in ["light", "sepia", "dark", "night"]:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(38, 30)
		swatch.focus_mode = Control.FOCUS_NONE
		var is_active: bool = str(app.store.settings.get("theme", "dark")) == key
		var border_color := UiKit.ACCENT if is_active else Color.from_string(str(THEMES[key]["line"]), UiKit.LINE)
		var style := UiKit.box(Color.from_string(str(THEMES[key]["bg"]), UiKit.PAPER), 7, border_color, 2 if is_active else 1, Vector4(0, 0, 0, 0))
		swatch.add_theme_stylebox_override("normal", style)
		swatch.add_theme_stylebox_override("hover", style)
		swatch.add_theme_stylebox_override("pressed", style)
		var mark := UiKit.label("Aa", 9, Color.from_string(str(THEMES[key]["ink"]), UiKit.INK))
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_child(mark)
		var key_copy: String = key
		swatch.pressed.connect(func() -> void:
			app.store.settings["theme"] = key_copy
			app.store.save_settings()
			app.show_settings()
		)
		theme_row.add_child(swatch)
	box.add_child(theme_row)

	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 8)
	var size_row_label := UiKit.label("Cỡ chữ", 12, UiKit.INK_2)
	size_row_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_row.add_child(size_row_label)
	var size_fill := Control.new()
	size_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_row.add_child(size_fill)
	var minus := UiKit.button("A-", false, 12)
	minus.custom_minimum_size = Vector2(44, 30)
	minus.pressed.connect(func() -> void:
		var current := int(app.store.settings.get("size", 18))
		app.store.settings["size"] = clampi(current - 1, 14, 26)
		app.store.save_settings()
		app.show_settings()
	)
	size_row.add_child(minus)
	size_row.add_child(UiKit.label(str(int(app.store.settings.get("size", 18))), 12, UiKit.MUTED))
	var plus := UiKit.button("A+", false, 12)
	plus.custom_minimum_size = Vector2(44, 30)
	plus.pressed.connect(func() -> void:
		var current := int(app.store.settings.get("size", 18))
		app.store.settings["size"] = clampi(current + 1, 14, 26)
		app.store.save_settings()
		app.show_settings()
	)
	size_row.add_child(plus)
	box.add_child(size_row)

	var spacing_row := HBoxContainer.new()
	spacing_row.add_theme_constant_override("separation", 8)
	var spacing_row_label := UiKit.label("Giãn dòng", 12, UiKit.INK_2)
	spacing_row_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spacing_row.add_child(spacing_row_label)
	var spacing_fill := Control.new()
	spacing_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacing_row.add_child(spacing_fill)
	for option in [[1.6, "Gọn"], [1.9, "Vừa"], [2.2, "Rộng"]]:
		var value: float = option[0]
		var b := UiKit.button(str(option[1]), false, 11)
		b.custom_minimum_size = Vector2(54, 30)
		b.pressed.connect(func() -> void:
			app.store.settings["spacing"] = value
			app.store.save_settings()
			app.show_settings()
		)
		spacing_row.add_child(b)
	box.add_child(spacing_row)
	box.add_child(UiKit.label("Áp dụng ngay cho mọi chương bạn mở.", 10, UiKit.MUTED))
	return parts[0]


func _account_card() -> Control:
	var parts := _card("Tài khoản")
	var box: VBoxContainer = parts[1]

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(40, 40)
	avatar.add_theme_stylebox_override("panel", UiKit.box(Color("#5a6f63"), 20, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var initials := UiKit.label("MA", 12, Color("#f7f3ea"))
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initials)
	row.add_child(avatar)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_child(UiKit.label("Minh Anh", 14, UiKit.INK))
	text.add_child(UiKit.label("Độc giả · minhanh", 10, UiKit.MUTED))
	row.add_child(text)
	box.add_child(row)

	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 10)
	var wallet_text := VBoxContainer.new()
	wallet_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet_text.add_child(UiKit.label("Ví của bạn", 11, UiKit.MUTED))
	wallet_text.add_child(UiKit.label(UiKit.money(app.store.wallet), 16, UiKit.INK, true))
	wallet_row.add_child(wallet_text)
	var topup := UiKit.button("Nạp tiền", true, 12)
	topup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topup.pressed.connect(func() -> void: app.open_wallet())
	wallet_row.add_child(topup)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(wallet_row)
	return parts[0]


func _data_card() -> Control:
	var parts := _card("Dữ liệu")
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.label("Dữ liệu demo lưu trên máy này: tiến độ, chương đã mở và bình luận.", 11, UiKit.MUTED))
	reset_button = UiKit.button("Xoá tiến độ và chương đã mở")
	reset_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset_button.pressed.connect(func() -> void:
		if not reset_armed:
			reset_armed = true
			reset_button.text = "Bấm lần nữa để xoá hết"
			return
		app.reset_demo()
	)
	box.add_child(reset_button)
	return parts[0]


func _about_card() -> Control:
	var parts := _card("Về InkBay")
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.wrap("Nền tảng đọc truyện Web3 của tác giả Việt. Tác giả nhận 90% doanh thu mở khóa bản gốc, nền tảng 10%; XP và số dư INK hiển thị minh bạch.", 11, UiKit.INK_2))
	box.add_child(UiKit.label("Phiên bản 0.2 · bản dựng Godot · 4 tab di động", 10, UiKit.MUTED))
	return parts[0]
