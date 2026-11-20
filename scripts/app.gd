extends Control

const HEADER_H := 66.0

var store := NetStore.new()

var header: Control
var content: Control
var current_view: Control
var wallet_label: Label
var nav_home: Button
var nav_library: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiKit.PAPER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	header = Control.new()
	header.anchor_right = 1.0
	header.offset_bottom = HEADER_H
	add_child(header)
	_build_header()

	content = Control.new()
	content.anchor_right = 1.0
	content.anchor_bottom = 1.0
	content.offset_top = HEADER_H
	add_child(content)

	show_home()


func _build_header() -> void:
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.957, 0.933, 0.89, 0.97)
	sb.border_width_bottom = 1
	sb.border_color = UiKit.LINE
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	header.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 10)
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(brand)

	var mark_panel := PanelContainer.new()
	mark_panel.custom_minimum_size = Vector2(32, 32)
	mark_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var mark := UiKit.label("N", 17, Color("#fdf6ec"), true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark_panel.add_child(mark)
	brand.add_child(mark_panel)

	var brand_text := VBoxContainer.new()
	brand_text.add_theme_constant_override("separation", 0)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_text.add_child(UiKit.label("Nét Chữ", 20, UiKit.INK, true))
	brand_text.add_child(UiKit.label("ĐỌC · VIẾT · ỦNG HỘ", 9, UiKit.MUTED))
	brand.add_child(brand_text)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	row.add_child(gap)

	nav_home = UiKit.ghost_button("Khám phá")
	nav_home.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_home.pressed.connect(show_home)
	row.add_child(nav_home)

	nav_library = UiKit.ghost_button("Tủ sách")
	nav_library.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_library.pressed.connect(show_library)
	row.add_child(nav_library)

	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)

	var wallet_chip := PanelContainer.new()
	wallet_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet_chip.add_theme_stylebox_override("panel", UiKit.box(UiKit.SURFACE, 999, UiKit.LINE, 1, Vector4(14, 6, 14, 6)))
	wallet_chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wallet_chip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			open_wallet()
	)
	wallet_label = UiKit.label(UiKit.money(store.wallet), 13, UiKit.INK)
	wallet_chip.add_child(wallet_label)
	row.add_child(wallet_chip)

	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(34, 34)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", UiKit.box(Color("#5a6f63"), 17, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var initials := UiKit.label("MA", 12, Color("#f7f3ea"))
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initials)
	row.add_child(avatar)


func refresh_wallet() -> void:
	if wallet_label:
		wallet_label.text = UiKit.money(store.wallet)


func _set_active(key: String) -> void:
	nav_home.add_theme_color_override("font_color", UiKit.ACCENT_DARK if key == "home" else UiKit.INK_2)
	nav_library.add_theme_color_override("font_color", UiKit.ACCENT_DARK if key == "library" else UiKit.INK_2)


func _swap(view: Control, show_header: bool) -> void:
	if current_view:
		current_view.queue_free()
	current_view = view
	header.visible = show_header
	content.offset_top = HEADER_H if show_header else 0.0
	content.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.modulate.a = 0.0
	var tw := view.create_tween()
	tw.tween_property(view, "modulate:a", 1.0, 0.16)
	refresh_wallet()


func show_home() -> void:
	var view := HomeView.new()
	view.build(self)
	_swap(view, true)
	_set_active("home")


func show_library() -> void:
	var view := LibraryView.new()
	view.build(self)
	_swap(view, true)
	_set_active("library")


func show_story(slug: String) -> void:
	var view := StoryView.new()
	view.build(self, slug)
	_swap(view, true)
	_set_active("home")


func show_reader(slug: String, chapter_index: int, settings_open: bool = false) -> void:
	var view := ReaderView.new()
	view.build(self, slug, chapter_index, settings_open)
	_swap(view, false)


func open_wallet() -> void:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.07, 0.05, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(26, 22, 26, 22))
	card.custom_minimum_size = Vector2(420, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	box.add_child(UiKit.label("Ví của Minh Anh", 19, UiKit.INK, true))
	box.add_child(UiKit.label("Bản demo — tiền và thanh toán được mô phỏng.", 12, UiKit.MUTED))

	var balance := UiKit.label(UiKit.money(store.wallet), 30, UiKit.INK, true)
	box.add_child(balance)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	for amount in [50000, 100000, 200000]:
		var b := UiKit.button("Nạp " + UiKit.money(amount))
		var value: int = amount
		b.pressed.connect(func() -> void:
			store.topup(value)
			refresh_wallet()
			balance.text = UiKit.money(store.wallet)
		)
		buttons.add_child(b)
	box.add_child(buttons)

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.label("Giao dịch gần đây", 11, UiKit.MUTED))
	if store.ledger.is_empty():
		box.add_child(UiKit.wrap("Chưa có giao dịch nào.", 13, UiKit.MUTED))
	else:
		var count := 0
		for entry in store.ledger:
			if count >= 4:
				break
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var text := VBoxContainer.new()
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text.add_child(UiKit.wrap(str(entry.get("label", "")), 12, UiKit.INK_2))
			row.add_child(text)
			var amount := int(entry.get("amount", 0))
			row.add_child(UiKit.label(UiKit.money(amount), 12, UiKit.OK if amount > 0 else UiKit.ACCENT_DARK))
			box.add_child(row)
			count += 1

	var close := UiKit.button("Đóng")
	close.pressed.connect(overlay.queue_free)
	box.add_child(close)

	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)
