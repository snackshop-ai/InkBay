class_name WithdrawPiSheet
extends RefCounted

## Modal "Rút Pi về ví của tôi". Chỉ đổi INK khả dụng đã có theo 100 INK = 1 Pi,
# trừ phí rút 0,01 Pi và ghi lịch sử với đầy đủ số INK / Pi / phí / thực nhận.

const ADDRESS := WalletTypes.PI_WALLET_ADDRESS


static func open(app: Control) -> void:
	var wallet: WalletState = app.wallet_state
	var summary: Dictionary = app.wallet_vault.totals()
	var available := float(summary.get("available", wallet.available_leaf))
	var locked := float(summary.get("locked_total", 0.0))
	var sheet: Dictionary = app.open_sheet("Rút Pi về ví của tôi", 580.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Chỉ rút từ INK khả dụng. Ký quỹ tác phẩm, doanh thu bản dịch khóa 90 ngày, cọc ứng tuyển dịch giả và cọc tố cáo / khiếu nại đang bị khóa nên không thể rút.", 9, UiKit.INK_2))

	var balance := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var balance_col := VBoxContainer.new()
	balance_col.add_theme_constant_override("separation", 4)
	balance.add_child(balance_col)
	balance_col.add_child(_row("INK khả dụng", "%s INK" % UiKit.token(available), UiKit.INK, 13, true))
	balance_col.add_child(_row("Pi tương đương", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletVaultEngine.to_pi(available)), UiKit.MUTED, 9, false))
	balance_col.add_child(UiKit.vline(1, UiKit.LINE))
	balance_col.add_child(_row("INK đang bị khóa · không thể rút", "%s INK" % UiKit.token(locked), UiKit.WARN_INK, 9, false))
	box.add_child(balance)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var head_title := UiKit.wrap("Số INK muốn rút", 9, UiKit.INK_2)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_title)
	# Nhãn ngắn canh phải: dùng label một dòng, wrap + SHRINK sẽ co về 1px và
	# chữ rơi xuống từng ký tự.
	var head_min := UiKit.label("Tối thiểu 10 INK", 8, UiKit.MUTED)
	head_min.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head_min.size_flags_horizontal = Control.SIZE_SHRINK_END
	head_min.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_min)
	box.add_child(head)

	var input := LineEdit.new()
	input.placeholder_text = "Ví dụ: 100"
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	box.add_child(input)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	var chip_defs := [
		["10 INK · Tối thiểu", 10.0],
		["50%", snappedf(available * 0.5, 0.01)],
		["Tối đa", snappedf(available, 0.01)]
	]
	for item in chip_defs:
		var def: Array = item
		var chip := UiKit.chip(str(def[0]), false, 8)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := float(def[1])
		chip.pressed.connect(func() -> void:
			input.text = ("%d" % int(round(value))) if is_equal_approx(value, roundf(value)) else str(value)
		)
		chips.add_child(chip)
	box.add_child(chips)

	var preview := UiKit.panel(UiKit.ACCENT_SOFT, 12, UiKit.ACCENT, 1, Vector4(11, 9, 11, 9))
	var preview_col := VBoxContainer.new()
	preview_col.add_theme_constant_override("separation", 4)
	preview.add_child(preview_col)
	var gross_value := _value_label("0,00 Pi", 11, UiKit.INK)
	preview_col.add_child(_line("Pi quy đổi · 100 INK = 1 Pi", gross_value, 9))
	var fee_value := _value_label("− 0,01 Pi", 11, UiKit.INK)
	preview_col.add_child(_line("Phí rút tiền", fee_value, 9))
	preview_col.add_child(UiKit.vline(1, Color(0.65, 0.22, 0.16, 0.25)))
	var net_value := _value_label("0,00 Pi", 15, UiKit.ACCENT)
	preview_col.add_child(_line("Thực nhận về ví", net_value, 9))
	box.add_child(preview)

	var error_label := UiKit.label("", 8, UiKit.WARN_INK)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(error_label)

	var has_wallet := not ADDRESS.strip_edges().is_empty()
	var destination_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var destination_col := VBoxContainer.new()
	destination_col.add_theme_constant_override("separation", 4)
	if has_wallet:
		destination_col.add_child(UiKit.wrap("Ví Pi đang liên kết · chỉ nhận về ví của bạn", 8, UiKit.MUTED))
		destination_col.add_child(UiKit.wrap(ADDRESS, 8, UiKit.INK_2))
	else:
		destination_col.add_child(UiKit.wrap("Chưa liên kết ví Pi", 9, UiKit.WARN_INK))
		destination_col.add_child(UiKit.wrap("Liên kết ví Pi trong Hồ sơ trước khi rút. Chưa có yêu cầu rút nào được tạo.", 8, UiKit.MUTED))
	destination_panel.add_child(destination_col)
	box.add_child(destination_panel)
	if has_wallet:
		var copy_address := UiKit.ghost_button("Sao chép địa chỉ nhận", 8)
		copy_address.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(ADDRESS)
			app.toast("Đã sao chép địa chỉ ví Pi liên kết")
		)
		box.add_child(copy_address)
	box.add_child(UiKit.wrap("Yêu cầu ghi ngay vào Lịch sử biến động INK ở trạng thái Đang chờ xử lý.", 8, UiKit.MUTED))

	var confirm := UiKit.button("Xác nhận rút Pi về ví của tôi", true, 11)
	confirm.custom_minimum_size = Vector2(0, 44)
	confirm.disabled = true
	confirm.pressed.connect(func() -> void: _confirm(app, input))
	sheet["footer"].add_child(confirm)

	var refresh := func(_text: String = "") -> void:
		var amount := WalletTypes.parse_amount(input.text)
		var quote := WalletWithdrawalEngine.quote(amount, available)
		gross_value.text = "%s Pi" % WalletWithdrawalEngine.pi_text(float(quote.get("gross_pi", 0.0)))
		fee_value.text = "− %s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.WITHDRAW_FEE_PI)
		net_value.text = "%s Pi" % WalletWithdrawalEngine.pi_text(float(quote.get("net_pi", 0.0)))
		if not has_wallet:
			error_label.text = WalletWithdrawalEngine.MESSAGE_NO_WALLET
			error_label.add_theme_color_override("font_color", UiKit.WARN_INK)
			confirm.disabled = true
			return
		var error := str(quote.get("error", ""))
		if input.text.strip_edges().is_empty():
			error_label.text = "Nhập số INK từ 10 INK trở lên để tiếp tục."
			error_label.add_theme_color_override("font_color", UiKit.MUTED)
		else:
			error_label.text = error
			error_label.add_theme_color_override("font_color", UiKit.WARN_INK)
		confirm.disabled = not error.is_empty()
	input.text_changed.connect(refresh)
	var last_seen := [input.text]
	var watch := func() -> void:
		if input.text == str(last_seen[0]):
			return
		last_seen[0] = input.text
		refresh.call()
	var watcher := Timer.new()
	watcher.wait_time = 0.12
	watcher.autostart = true
	watcher.timeout.connect(watch)
	box.add_child(watcher)
	refresh.call()


static func _confirm(app: Control, input: LineEdit) -> void:
	var amount := WalletTypes.parse_amount(input.text)
	var error: String = app.wallet_state.validate_ink_withdrawal(amount, ADDRESS)
	if not error.is_empty():
		app.toast(error)
		return
	var result: Dictionary = app.wallet_state.request_ink_withdrawal(amount, ADDRESS)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể tạo yêu cầu rút Pi.")))
		return
	app._close_sheets()
	app.refresh_wallet()
	app.toast("Đã rút %s INK · thực nhận %s Pi về ví của bạn" % [
		UiKit.token(float(result.get("ink", 0.0))),
		WalletWithdrawalEngine.pi_text(float(result.get("net_pi", 0.0)))
	])


static func _row(title: String, value: String, tint: Color, size: int, strong: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.wrap(title, size, UiKit.MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	var value_label := UiKit.label(value, size, tint, strong)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value_label)
	return row


static func _line(title: String, value: Label, size: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.wrap(title, size, UiKit.INK_2)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	row.add_child(value)
	return row


static func _value_label(text: String, size: int, tint: Color) -> Label:
	var label := UiKit.label(text, size, tint, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
