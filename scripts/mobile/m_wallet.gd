class_name MWalletView
extends Control

const THEME_NAMES := {"light": "Giấy sáng", "sepia": "Sepia", "dark": "Tối", "night": "Đêm"}

var app: Control
var show_all_history := false


func build(p_app: Control) -> void:
	app = p_app
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 17)

	col.add_child(_header())
	col.add_child(_balance_card())
	col.add_child(_streak_card())
	col.add_child(_xp_card())
	col.add_child(_quick_actions())
	col.add_child(_history_card())
	col.add_child(_settings_card())
	col.add_child(UiKit.wrap("Số dư và lịch sử là dữ liệu mô phỏng, lưu trên máy. Sổ cái kép: mỗi giao dịch có bút toán đối ứng.", 8, UiKit.MUTED))


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("VÍ & PHẦN THƯỞNG", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Ví & Thưởng", 29, UiKit.INK, true))
	text.add_child(UiKit.label("Mọi đồng tiền đều nhìn thấy được.", 11, UiKit.MUTED))
	row.add_child(text)
	row.add_child(UiKit.badge("ON-CHAIN", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	return row


func _balance_card() -> Control:
	var read_balance := float(app.store.tokens.get("READ", 0.0))
	var usdc_balance := float(app.store.tokens.get("USDC", 0.0))
	var total_usdc := usdc_balance + read_balance * 0.008

	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 280)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 22, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.26), 1, Vector4(0, 0, 0, 0)))

	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(Color("#2c3d34"), Color("#161f1b"))
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(wash)

	var glyph := UiKit.label("◈", 190, Color(1, 1, 1, 0.045), true)
	glyph.anchor_left = 0.42
	glyph.anchor_right = 1.0
	glyph.anchor_top = 0.0
	glyph.anchor_bottom = 0.78
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glyph)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 17)
	pad.add_theme_constant_override("margin_right", 17)
	pad.add_theme_constant_override("margin_top", 15)
	pad.add_theme_constant_override("margin_bottom", 15)
	card.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("TỔNG SỐ DƯ", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var address := UiKit.label("0x7A3f…9C2b", 8, Color(0.96, 0.92, 0.85, 0.65))
	address.mouse_filter = Control.MOUSE_FILTER_STOP
	address.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	address.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			DisplayServer.clipboard_set("0x7A3f19C4bE82d0a7Ff31c5E9b0D6a8C2f4B19C2b")
			app.toast("Đã sao chép địa chỉ ví")
	)
	top.add_child(address)
	col.add_child(top)

	var read_row := HBoxContainer.new()
	read_row.add_theme_constant_override("separation", 8)
	var token := UiKit.label("◈", 25, UiKit.GOLD_BRIGHT)
	token.size_flags_vertical = Control.SIZE_SHRINK_END
	read_row.add_child(token)
	read_row.add_child(UiKit.label(UiKit.token(read_balance), 39, UiKit.CREAM, true))
	var unit := UiKit.label("READ", 10, UiKit.GOLD_BRIGHT)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	read_row.add_child(unit)
	col.add_child(read_row)
	col.add_child(UiKit.label("≈ %s USDC tổng giá trị" % MobileUi.usdc(total_usdc), 10, Color(0.96, 0.92, 0.85, 0.6)))

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.add_child(_balance_stat("USDC", MobileUi.usdc(usdc_balance), UiKit.OK_SOFT))
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.14)
	sep.custom_minimum_size = Vector2(1, 26)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_child(sep)
	chips.add_child(_balance_stat("VÍ MUA CHƯƠNG", UiKit.money(app.store.wallet), UiKit.GOLD_BRIGHT))
	var sep_pi := ColorRect.new()
	sep_pi.color = Color(1, 1, 1, 0.14)
	sep_pi.custom_minimum_size = Vector2(1, 26)
	sep_pi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_child(sep_pi)
	chips.add_child(_balance_stat("PI", MobileUi.pi_text(float(app.store.tokens.get("PI", 0.0))), UiKit.GOLD_BRIGHT))
	col.add_child(chips)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var topup := UiKit.cream_button("Nạp tiền", 11)
	topup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topup.pressed.connect(func() -> void: app.open_wallet())
	actions.add_child(topup)
	var claim := UiKit.ghost_light("Nhận thưởng", 11)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	claim.pressed.connect(func() -> void: app.claim_rewards())
	actions.add_child(claim)
	col.add_child(actions)
	return card


func _balance_stat(label_text: String, value: String, fg: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	col.add_child(UiKit.label(label_text, 9, Color(0.94, 0.89, 0.80, 1.0)))
	var v := UiKit.label(value, 13, fg)
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(v)
	return col


func _streak_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.dot(UiKit.GOLD, 7))
	head.add_child(UiKit.label("Chuỗi đọc", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label("%d ngày" % app.store.streak, 14, UiKit.GOLD))
	col.add_child(head)

	var weekday := int(Time.get_datetime_dict_from_system().weekday)
	var today_index := (weekday + 6) % 7
	var read_today: bool = app.store.read_today()
	var filled := today_index + (1 if read_today else 0)
	var days := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for i in days.size():
		var col_item := VBoxContainer.new()
		col_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_item.add_theme_constant_override("separation", 4)
		var circle := PanelContainer.new()
		circle.custom_minimum_size = Vector2(30, 30)
		circle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var is_filled := i < filled
		var is_today := i == today_index
		var bg := UiKit.ACCENT_SOFT if is_filled else UiKit.PAPER
		var border := UiKit.ACCENT if is_filled else UiKit.LINE
		if is_today:
			border = UiKit.GOLD
		circle.add_theme_stylebox_override("panel", UiKit.box(bg, 15, border, 1, Vector4(0, 0, 0, 0)))
		var mark := UiKit.label("✓" if is_filled else "·", 11, UiKit.ACCENT if is_filled else UiKit.MUTED)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		circle.add_child(mark)
		col_item.add_child(circle)
		var day := UiKit.label(str(days[i]), 7, UiKit.GOLD if is_today else UiKit.MUTED)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_item.add_child(day)
		row.add_child(col_item)
	col.add_child(row)
	var note := UiKit.label("Hôm nay đã giữ chuỗi." if read_today else "Đọc một chương hôm nay để giữ chuỗi.", 9, UiKit.OK if read_today else UiKit.MUTED)
	col.add_child(note)
	return card


func _xp_card() -> Control:
	var xp := float(app.store.xp_pending)
	var cap := float(app.store.xp_cycle_cap)
	var reward := snappedf(xp / 100.0, 0.01)
	var card := UiKit.panel(UiKit.SURFACE, 18, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.35), 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("XP chờ chốt", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label("%s / %s" % [UiKit.token(xp), UiKit.token(cap)], 11, UiKit.ACCENT))
	col.add_child(head)
	col.add_child(UiKit.progress(xp, cap, UiKit.ACCENT, 7))
	col.add_child(UiKit.label("Kỳ 7 ngày · còn 1 ngày · 1 XP = 0,01 READ", 9, UiKit.MUTED))
	var can_claim := xp >= 1.0
	var claim := UiKit.button(("Claim %s READ" % UiKit.token(reward)) if can_claim else "Đã chốt kỳ này", true, 12)
	claim.custom_minimum_size = Vector2(0, 42)
	claim.disabled = not can_claim
	if can_claim:
		claim.pressed.connect(func() -> void: app.claim_rewards())
	col.add_child(claim)
	if not can_claim:
		col.add_child(UiKit.label("Kỳ mới mở sau 1 ngày — đọc thêm chương để tích XP.", 9, UiKit.MUTED))
	return card


func _quick_actions() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.add_child(_quick_tile("wallet", "Nạp tiền", "VNPay · mô phỏng", func() -> void: app.open_wallet()))
	grid.add_child(_quick_tile("pen", "Thu nhập", "Sang Creator Studio", func() -> void: app.go_tab("studio")))
	grid.add_child(_quick_tile("library", "Lịch sử", "Toàn bộ giao dịch", func() -> void:
		show_all_history = true
		app.show_wallet_tab()
	))
	grid.add_child(_quick_tile("settings", "Cài đặt đọc", "Nền, cỡ chữ, giãn dòng", func() -> void: app.show_settings()))
	return grid


func _quick_tile(kind: String, title: String, sub: String, callback: Callable) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(10, 10, 10, 10))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(32, 32)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 16, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var icon := NavIcon.new().setup(kind, UiKit.ACCENT)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	row.add_child(holder)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	text.add_child(UiKit.label(title, 11, UiKit.INK))
	text.add_child(UiKit.label(sub, 7, UiKit.MUTED))
	row.add_child(text)
	MobileUi.ignore_mouse(row)
	MobileUi.press(card, callback)
	return card


func _history_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Lịch sử giao dịch", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var toggle := UiKit.ghost_button("Thu gọn" if show_all_history else "Xem tất cả", 9)
	toggle.pressed.connect(func() -> void:
		show_all_history = not show_all_history
		app.show_wallet_tab()
	)
	head.add_child(toggle)
	col.add_child(head)

	var entries: Array = app.store.ledger
	var limit := entries.size() if show_all_history else mini(5, entries.size())
	if limit == 0:
		col.add_child(UiKit.label("Chưa có giao dịch nào.", 10, UiKit.MUTED))
		return card
	for i in limit:
		var entry: Dictionary = entries[i]
		if i > 0:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var amount_data := _amount(entry)
		var negative: bool = str(amount_data[0]).begins_with("−")
		var icon := PanelContainer.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG if negative else UiKit.OK_SOFT, 14, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		var glyph := UiKit.label("−" if negative else "+", 13, UiKit.WARN_INK if negative else UiKit.OK)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon.add_child(glyph)
		row.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 1)
		var label := UiKit.label(str(entry.get("label", "")), 10, UiKit.INK_2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
		text.add_child(label)
		text.add_child(UiKit.label(str(entry.get("at", "")), 8, UiKit.MUTED))
		row.add_child(text)
		var amount := UiKit.label(str(amount_data[0]), 10, amount_data[1])
		amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amount)
		col.add_child(row)
	return card


func _settings_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Cài đặt đọc", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label("›", 16, UiKit.MUTED))
	col.add_child(head)
	var theme_key := str(app.store.settings.get("theme", "dark"))
	var rows := [
		["Nền đọc", str(THEME_NAMES.get(theme_key, "Tối"))],
		["Cỡ chữ", str(int(app.store.settings.get("size", 18)))],
		["Giãn dòng", "Rộng" if float(app.store.settings.get("spacing", 1.9)) > 2.1 else ("Gọn" if float(app.store.settings.get("spacing", 1.9)) < 1.7 else "Vừa")]
	]
	for row_data in rows:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.MUTED))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		row.add_child(UiKit.label(str(row_data[1]), 10, UiKit.INK_2))
		col.add_child(row)
	MobileUi.press(card, func() -> void: app.show_settings())
	return card


func _amount(entry: Dictionary) -> Array:
	if entry.has("read"):
		return ["+%s READ" % UiKit.token(float(entry["read"])), UiKit.GOLD]
	if entry.has("usdc"):
		var usdc := float(entry["usdc"])
		return ["−%s USDC" % MobileUi.usdc(absf(usdc)) if usdc < 0.0 else "+%s USDC" % MobileUi.usdc(usdc), UiKit.WARN_INK if usdc < 0.0 else UiKit.OK]
	if entry.has("payout"):
		return ["−" + UiKit.money(int(entry["payout"])), UiKit.WARN_INK]
	var amount := int(entry.get("amount", 0))
	if amount < 0:
		return ["−" + UiKit.money(absi(amount)), UiKit.WARN_INK]
	return ["+" + UiKit.money(amount), UiKit.OK]
