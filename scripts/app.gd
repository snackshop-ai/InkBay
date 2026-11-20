extends Control

const HEADER_H := 54.0
const TAB_H := 64.0

var store := NetStore.new()

var header: Control
var tabbar: Control
var content: Control
var current_view: Control
var wallet_label: Label
var tab_items := {}
var active_tab := "home"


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
	add_child(content)

	tabbar = Control.new()
	tabbar.anchor_top = 1.0
	tabbar.anchor_right = 1.0
	tabbar.anchor_bottom = 1.0
	tabbar.offset_top = -TAB_H
	add_child(tabbar)
	_build_tabbar()

	show_home()


func _build_header() -> void:
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.957, 0.933, 0.89, 0.98)
	sb.border_width_bottom = 1
	sb.border_color = UiKit.LINE
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(bg)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -18
	row.add_theme_constant_override("separation", 10)
	header.add_child(row)

	var mark_panel := PanelContainer.new()
	mark_panel.custom_minimum_size = Vector2(28, 28)
	mark_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 8, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var mark := UiKit.label("N", 15, Color("#fdf6ec"), true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark_panel.add_child(mark)
	row.add_child(mark_panel)

	var brand := UiKit.label("Nét Chữ", 18, UiKit.INK, true)
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(brand)

	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)

	var wallet_chip := PanelContainer.new()
	wallet_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet_chip.add_theme_stylebox_override("panel", UiKit.box(UiKit.SURFACE, 999, UiKit.LINE, 1, Vector4(12, 5, 12, 5)))
	wallet_chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wallet_chip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			open_wallet()
	)
	wallet_label = UiKit.label(UiKit.money(store.wallet), 12, UiKit.INK)
	wallet_chip.add_child(wallet_label)
	row.add_child(wallet_chip)

	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(30, 30)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", UiKit.box(Color("#5a6f63"), 15, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var initials := UiKit.label("MA", 10, Color("#f7f3ea"))
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initials)
	row.add_child(avatar)


func _build_tabbar() -> void:
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.95, 0.92, 0.99)
	sb.border_width_top = 1
	sb.border_color = UiKit.LINE
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabbar.add_child(bg)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	tabbar.add_child(row)

	row.add_child(_tab_item("home", "Trang chủ", "home"))
	row.add_child(_tab_item("discover", "Khám phá", "compass"))
	row.add_child(_tab_item("library", "Thư viện", "library"))
	row.add_child(_tab_item("settings", "Cài đặt", "settings"))


func _tab_item(key: String, label_text: String, icon_kind: String) -> Control:
	var item := VBoxContainer.new()
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.alignment = BoxContainer.ALIGNMENT_CENTER
	item.add_theme_constant_override("separation", 3)
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			go_tab(key)
	)

	var icon := NavIcon.new().setup(icon_kind, UiKit.MUTED)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item.add_child(icon)

	var lbl := UiKit.label(label_text, 10, UiKit.MUTED)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_child(lbl)

	tab_items[key] = {"icon": icon, "label": lbl}
	return item


func _set_tab_active(key: String) -> void:
	for tab_key in tab_items.keys():
		var entry: Dictionary = tab_items[tab_key]
		var color := UiKit.ACCENT if tab_key == key else UiKit.MUTED
		entry["icon"].set_color(color)
		entry["label"].add_theme_color_override("font_color", color)


func refresh_wallet() -> void:
	if wallet_label:
		wallet_label.text = UiKit.money(store.wallet)


func _swap(view: Control, mode: String, tab_key: String = "") -> void:
	if current_view:
		current_view.queue_free()
	current_view = view
	var show_header := mode == "tab"
	var show_tabs := mode == "tab"
	header.visible = show_header
	tabbar.visible = show_tabs
	content.offset_top = HEADER_H if show_header else 0.0
	content.offset_bottom = -TAB_H if show_tabs else 0.0
	content.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if mode == "tab":
		active_tab = tab_key
		_set_tab_active(tab_key)
	view.modulate.a = 0.0
	var tw := view.create_tween()
	tw.tween_property(view, "modulate:a", 1.0, 0.14)
	refresh_wallet()


func go_tab(key: String) -> void:
	match key:
		"discover": show_discover()
		"library": show_library()
		"settings": show_settings()
		_: show_home()


func show_home() -> void:
	var view := HomeView.new()
	view.build(self)
	_swap(view, "tab", "home")


func show_discover() -> void:
	var view := DiscoverView.new()
	view.build(self)
	_swap(view, "tab", "discover")


func show_library() -> void:
	var view := LibraryView.new()
	view.build(self)
	_swap(view, "tab", "library")


func show_settings() -> void:
	var view := SettingsView.new()
	view.build(self)
	_swap(view, "tab", "settings")


func show_story(slug: String) -> void:
	var view := StoryView.new()
	view.build(self, slug)
	_swap(view, "detail")
	refresh_wallet()


func show_reader(slug: String, chapter_index: int, settings_open: bool = false) -> void:
	var view := ReaderView.new()
	view.build(self, slug, chapter_index, settings_open)
	_swap(view, "detail")


func back_to_tab() -> void:
	go_tab(active_tab)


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

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	center.add_child(margin)

	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(22, 20, 22, 20))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	box.add_child(UiKit.label("Ví của Minh Anh", 18, UiKit.INK, true))
	box.add_child(UiKit.label("Bản demo — tiền và thanh toán được mô phỏng.", 11, UiKit.MUTED))

	var balance := UiKit.label(UiKit.money(store.wallet), 28, UiKit.INK, true)
	box.add_child(balance)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	for amount in [50000, 100000, 200000]:
		var b := UiKit.button("+" + UiKit.money(amount), false, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: int = amount
		b.pressed.connect(func() -> void:
			store.topup(value)
			refresh_wallet()
			balance.text = UiKit.money(store.wallet)
		)
		buttons.add_child(b)
	box.add_child(buttons)

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.label("Giao dịch gần đây", 10, UiKit.MUTED))
	if store.ledger.is_empty():
		box.add_child(UiKit.wrap("Chưa có giao dịch nào.", 12, UiKit.MUTED))
	else:
		var count := 0
		for entry in store.ledger:
			if count >= 3:
				break
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var text := UiKit.wrap(str(entry.get("label", "")), 11, UiKit.INK_2)
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(text)
			var amount := int(entry.get("amount", 0))
			row.add_child(UiKit.label(UiKit.money(amount), 11, UiKit.OK if amount > 0 else UiKit.ACCENT_DARK))
			box.add_child(row)
			count += 1

	var close := UiKit.button("Đóng")
	close.pressed.connect(overlay.queue_free)
	box.add_child(close)

	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)
