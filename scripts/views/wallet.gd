class_name WalletView
extends Control

const THEME_NAMES := {"light": "Giấy sáng", "sepia": "Sepia", "dark": "Tối", "night": "Đêm"}

var app: Control
var show_all_history := false


func build(p_app: Control) -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var head_text := VBoxContainer.new()
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_text.add_theme_constant_override("separation", 2)
	head_text.add_child(UiKit.label("Ví & Thưởng", 24, UiKit.INK, true))
	head_text.add_child(UiKit.label("Tài sản, chuỗi đọc và phần thưởng minh bạch.", 11, UiKit.MUTED))
	head.add_child(head_text)
	head.add_child(UiKit.badge("ON-CHAIN", UiKit.ACCENT_LIGHT, UiKit.ACCENT_SOFT))
	col.add_child(head)

	col.add_child(_balance_card())
	col.add_child(_streak_card())
	col.add_child(_xp_card())
	col.add_child(_history_card())
	col.add_child(_settings_card())
	col.add_child(_security_card())
	col.add_child(UiKit.label("Số dư và lịch sử là dữ liệu mô phỏng, lưu trên máy. Sổ cái kép: mọi giao dịch có bút toán đối ứng.", 9, UiKit.MUTED))


func _balance_card() -> Control:
	var read_balance := float(app.store.tokens.get("READ", 0.0))
	var usdc_balance := float(app.store.tokens.get("USDC", 0.0))
	var total_usdc := usdc_balance + read_balance * 0.008
	var card := UiKit.panel(Color("#251c44"), 20, Color("#4d3b8a"), 1, Vector4(18, 16, 18, 16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 7)
	row.add_child(left)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label("TỔNG SỐ DƯ", 8, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var address := UiKit.chip("0x7A3f…9C2b", false, 9)
	address.pressed.connect(func() -> void:
		DisplayServer.clipboard_set("0x7A3f19C4bE82d0a7Ff31c5E9b0D6a8C2f4B19C2b")
		app.toast("Đã sao chép địa chỉ ví")
	)
	top.add_child(address)
	left.add_child(top)

	var read_row := HBoxContainer.new()
	read_row.add_theme_constant_override("separation", 8)
	read_row.add_child(UiKit.label("◈", 26, UiKit.GOLD))
	var read_value := UiKit.label(UiKit.token(read_balance), 32, Color("#fbf7ff"), true)
	read_row.add_child(read_value)
	var read_tag := UiKit.label("READ", 11, UiKit.GOLD)
	read_tag.size_flags_vertical = Control.SIZE_SHRINK_END
	read_row.add_child(read_tag)
	left.add_child(read_row)

	var usdc_row := HBoxContainer.new()
	usdc_row.add_theme_constant_override("separation", 8)
	usdc_row.add_child(UiKit.label("USDC", 10, UiKit.MUTED))
	usdc_row.add_child(UiKit.label(_usdc(usdc_balance), 16, UiKit.OK))
	usdc_row.add_child(UiKit.label("≈ %s USDC tổng giá trị" % _usdc(total_usdc), 10, UiKit.MUTED))
	left.add_child(usdc_row)
	left.add_child(UiKit.label("Ví mua chương: %s" % UiKit.money(app.store.wallet), 10, UiKit.INK_2))

	var glyph := UiKit.label("◈", 72, Color(1, 1, 1, 0.09), true)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var topup := UiKit.button("Nạp tiền", true, 12)
	topup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topup.pressed.connect(func() -> void: app.open_wallet())
	actions.add_child(topup)
	var claim_shortcut := UiKit.button("Nhận thưởng", false, 12)
	claim_shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	claim_shortcut.pressed.connect(_claim)
	actions.add_child(claim_shortcut)
	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 12)
	wrapper.add_child(card)
	wrapper.add_child(actions)
	return wrapper


func _streak_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Chuỗi đọc", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(str(app.store.streak) + " ngày", 14, UiKit.GOLD))
	col.add_child(head)

	var weekday := int(Time.get_datetime_dict_from_system().weekday)
	var today_index := (weekday + 6) % 7
	var read_today: bool = app.store.read_today()
	var filled := today_index + (1 if read_today else 0)
	var days := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in days.size():
		var col_item := VBoxContainer.new()
		col_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_item.add_theme_constant_override("separation", 4)
		var circle := PanelContainer.new()
		circle.custom_minimum_size = Vector2(28, 28)
		circle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var is_filled := i < filled
		var is_today := i == today_index
		var bg := UiKit.ACCENT_SOFT if is_filled else Color(0, 0, 0, 0)
		var border := UiKit.ACCENT if is_filled else UiKit.LINE
		if is_today:
			border = UiKit.GOLD
		circle.add_theme_stylebox_override("panel", UiKit.box(bg, 14, border, 1, Vector4(0, 0, 0, 0)))
		var mark := UiKit.label("✓" if is_filled else "·", 11, UiKit.ACCENT_LIGHT if is_filled else UiKit.MUTED)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		circle.add_child(mark)
		col_item.add_child(circle)
		var day := UiKit.label(str(days[i]), 8, UiKit.GOLD if is_today else UiKit.MUTED)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_item.add_child(day)
		row.add_child(col_item)
	col.add_child(row)
	col.add_child(UiKit.label("Hôm nay đã giữ chuỗi." if read_today else "Đọc một chương hôm nay để giữ chuỗi.", 10, UiKit.OK if read_today else UiKit.MUTED))
	return card


func _xp_card() -> Control:
	var xp := float(app.store.xp_pending)
	var cap := float(app.store.xp_cycle_cap)
	var reward := snappedf(xp / 100.0, 0.01)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.ACCENT, 1, Vector4(16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("XP chờ chốt", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label("%s / %s" % [UiKit.token(xp), UiKit.token(cap)], 12, UiKit.ACCENT_LIGHT))
	col.add_child(head)
	col.add_child(UiKit.progress(xp, cap, UiKit.ACCENT, 7))
	col.add_child(UiKit.label("Kỳ 7 ngày · còn 1 ngày · 1 XP = 0,01 READ · đã nhận %s XP" % UiKit.group_int(int(round(float(app.store.xp_lifetime) - xp))), 10, UiKit.MUTED))

	var can_claim := xp >= 1.0
	var claim := UiKit.button(("Claim %s READ" % UiKit.token(reward)) if can_claim else "Đã chốt kỳ này", true, 12)
	claim.disabled = not can_claim
	if can_claim:
		claim.pressed.connect(_claim)
	col.add_child(claim)
	if not can_claim:
		col.add_child(UiKit.label("Kỳ mới mở sau 1 ngày — đọc thêm chương để tích XP.", 10, UiKit.MUTED))
	return card


func _history_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Lịch sử giao dịch", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var toggle := UiKit.ghost_button("Thu gọn" if show_all_history else "Xem tất cả", 10)
	toggle.pressed.connect(func() -> void:
		show_all_history = not show_all_history
		app.show_wallet_tab()
	)
	head.add_child(toggle)
	col.add_child(head)

	var entries: Array = app.store.ledger
	var limit := entries.size() if show_all_history else mini(5, entries.size())
	if limit == 0:
		col.add_child(UiKit.label("Chưa có giao dịch nào.", 11, UiKit.MUTED))
		return card

	for i in limit:
		var entry: Dictionary = entries[i]
		if i > 0:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var amount_data := _amount(entry)
		var negative: bool = str(amount_data[0]).begins_with("−")
		var icon := PanelContainer.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG if negative else UiKit.OK_SOFT, 14, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		var glyph := UiKit.label("−" if negative else "+", 14, UiKit.WARN_INK if negative else UiKit.OK)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon.add_child(glyph)
		row.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 1)
		var label := UiKit.label(str(entry.get("label", "")), 11, UiKit.INK_2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(label)
		text.add_child(UiKit.label(str(entry.get("at", "")), 9, UiKit.MUTED))
		row.add_child(text)
		var amount := UiKit.label(str(amount_data[0]), 11, amount_data[1])
		amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(amount)
		col.add_child(row)
	return card


func _settings_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(16, 14, 16, 14))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Cài đặt đọc", 15, UiKit.INK, true))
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
		row.add_child(UiKit.label(str(row_data[0]), 11, UiKit.MUTED))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		row.add_child(UiKit.label(str(row_data[1]), 11, UiKit.INK_2))
		col.add_child(row)
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.show_settings()
	)
	return card


func _security_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(UiKit.label("Bảo vệ nội dung", 15, UiKit.INK, true))
	var rows := [
		["Watermark phiên đọc", "Bật"],
		["Chống chọn / sao chép", "Bật"],
		["Thiết bị tin cậy", "2 / 3"]
	]
	for row_data in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.dot(UiKit.OK, 7))
		row.add_child(UiKit.label(str(row_data[0]), 11, UiKit.INK_2))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 10, UiKit.MUTED))
		col.add_child(row)
	return card


func _claim() -> void:
	var result: Dictionary = app.store.claim_reward()
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa có thưởng để chốt.")))
		return
	app.refresh_wallet()
	app.show_wallet_tab()
	app.toast("Đã chốt +%s READ vào ví" % UiKit.token(float(result.get("read", 0.0))))


func _amount(entry: Dictionary) -> Array:
	if entry.has("read"):
		return ["+%s READ" % UiKit.token(float(entry["read"])), UiKit.GOLD]
	if entry.has("usdc"):
		var usdc := float(entry["usdc"])
		return ["−%s USDC" % _usdc(absf(usdc)) if usdc < 0.0 else "+%s USDC" % _usdc(usdc), UiKit.WARN_INK if usdc < 0.0 else UiKit.OK]
	if entry.has("payout"):
		return ["−" + UiKit.money(int(entry["payout"])), UiKit.WARN_INK]
	var amount := int(entry.get("amount", 0))
	if amount < 0:
		return ["−" + UiKit.money(absi(amount)), UiKit.WARN_INK]
	return ["+" + UiKit.money(amount), UiKit.OK]


func _usdc(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")
