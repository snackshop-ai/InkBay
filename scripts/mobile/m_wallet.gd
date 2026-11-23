class_name MWalletView
extends Control

# Giao diện Ví gọn: chỉ hiện phần Tổng tài sản. Đặt true để hiện lại toàn bộ
# các khối Dòng tiền & cọc, Kiếm INK, Sổ cái, ghi chú quy định.
const SHOW_DETAIL_SECTIONS := false
const RoleGateway = preload("res://scripts/mobile/role_gateway_components.gd")

var app: Control
var show_all_history := false
var filter_key := WalletVaultTypes.FILTER_ALL
var swap_direction := "pi_to_leaf"
var swap_input: LineEdit
var swap_quote: Label
var swap_note: Label
var swap_confirm: Button
var withdraw_input: LineEdit
var withdraw_note: Label
var withdraw_confirm: Button
var page_scroll: ScrollContainer
var swap_card: Control
var ledger_card: Control


func build(p_app: Control) -> void:
	app = p_app
	swap_direction = str(app.get("wallet_swap_direction"))
	filter_key = str(app.get("wallet_ledger_filter"))
	show_all_history = bool(app.get("wallet_show_all_history"))
	var page := MobileUi.page(18, 8, 28)
	page_scroll = page["scroll"]
	add_child(page_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 14)
	col.add_child(_header())
	col.add_child(WalletVaultComponents.hero_card(app))
	col.add_child(RoleGateway.section(app))
	if not SHOW_DETAIL_SECTIONS:
		app.set_sim_groups(self, WalletVaultComponents.simulator_groups(app))
		return
	col.add_child(MobileUi.section("Dòng tiền & cọc", "Quy định kinh tế", func() -> void: _open_economy_info(), 16))
	col.add_child(WalletVaultComponents.buckets_section(app))
	col.add_child(_quick_actions())
	ledger_card = _ledger_card()
	col.add_child(ledger_card)
	col.add_child(UI.rule_note("Tip dùng ngay · bản dịch khóa 90 ngày · ký quỹ 1.000 INK / 90 ngày · stake hoàn 100% gốc · nền tảng 10%."))
	UI.add_rule_link(col, app, "economy")
	app.set_sim_groups(self, WalletVaultComponents.simulator_groups(app))


func scroll_to_swap() -> void:
	if page_scroll == null or swap_card == null:
		return
	page_scroll.ensure_control_visible(swap_card)


func scroll_to_ledger() -> void:
	if page_scroll != null and ledger_card != null and is_instance_valid(ledger_card):
		page_scroll.ensure_control_visible(ledger_card)
		return
	_open_ledger_sheet()


func _open_ledger_sheet() -> void:
	var sheet: Dictionary = app.open_sheet("Sổ cái giao dịch", 600.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(_ledger_card(true))


func open_pi_withdrawal() -> void:
	_open_pi_withdrawal()


func open_deposit() -> void:
	_open_deposit()


func open_convert() -> void:
	_open_convert()


func _open_economy_info() -> void:
	var sheet: Dictionary = app.open_sheet("Quy định kinh tế của ví", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("INK là đơn vị tiền tệ duy nhất trong ứng dụng. Hệ thống khép kín: mọi khoản hoàn cọc, hoàn INK mở khóa bản dịch khi vi phạm và chia thưởng đều lấy từ cọc/doanh thu thực tế, không tạo INK mới. Pi chỉ xuất hiện ở cổng nạp và rút.", 10, UiKit.INK_2))
	var rows := [
		["Tip trực tiếp", "Cộng thẳng số dư khả dụng, dùng ngay."],
		["Doanh thu bản dịch", "Khóa 90 ngày; vi phạm thì Phương án A hoàn INK cho độc giả đã trả."],
		["Ký quỹ tác phẩm", "1.000 INK trong 90 ngày; sạch vi phạm hoàn đủ, vi phạm tịch thu."],
		["Cọc tố cáo", "20 INK; đủ 5 độc giả trong 30 ngày mới mở phễu, quá hạn hoàn 100%."],
		["Cọc khiếu nại", "100 INK; thắng hoàn 100 INK, thua tịch thu cùng 1.000 INK ký quỹ."],
		["Chia quỹ vi phạm", "20% người tố cáo đúng (+ hoàn 20 INK) · 80% kiểm duyệt viên theo trọng số (+ hoàn 5 INK)."],
		["Stake INK", "Không lãi, hoàn 100% gốc khi hết kỳ hoặc rút hợp lệ."]
	]
	for row in rows:
		var panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		col.add_child(UiKit.label(str(row[0]), 9, UiKit.INK))
		col.add_child(UiKit.wrap(str(row[1]), 8, UiKit.MUTED))
		box.add_child(panel)


func _header() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	var eyebrow := HBoxContainer.new()
	eyebrow.add_child(UiKit.tracked("INKDAO · TÀI SẢN CỦA BẠN", 8, UiKit.ACCENT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.add_child(fill)
	eyebrow.add_child(UiKit.badge("● INK · Mô phỏng", UiKit.OK, UiKit.OK_SOFT))
	col.add_child(eyebrow)
	col.add_child(UiKit.label("Ví của tôi", 27, UiKit.INK, true))
	col.add_child(UiKit.label("Số dư, doanh thu và các khoản ký quỹ bằng INK.", 9, UiKit.MUTED))
	return col


func _open_pi_withdrawal() -> void:
	var state: WalletState = app.wallet_state
	var sheet: Dictionary = app.open_sheet("Rút Pi về ví", 500.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Nhập số Pi muốn rút. Số dư sẽ được giữ lại khi tạo yêu cầu; Pi chỉ được chuyển thật sau khi tích hợp và xác nhận từ Pi Network.", 9, UiKit.INK_2))
	box.add_child(UiKit.label("Pi khả dụng: %s Pi" % UiKit.token(state.pi_balance), 9, UiKit.MUTED))
	withdraw_input = LineEdit.new()
	withdraw_input.placeholder_text = "Số Pi muốn rút"
	withdraw_input.custom_minimum_size = Vector2(0, 40)
	withdraw_input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	withdraw_input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	withdraw_input.add_theme_color_override("font_color", UiKit.INK)
	withdraw_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	withdraw_input.text_changed.connect(_update_withdraw_validation)
	box.add_child(withdraw_input)
	var max_button := UiKit.chip("Rút tối đa", false, 8)
	max_button.pressed.connect(func() -> void:
		withdraw_input.text = str(state.pi_balance)
		_update_withdraw_validation(withdraw_input.text)
	)
	box.add_child(max_button)
	var destination_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var destination_col := VBoxContainer.new()
	destination_col.add_theme_constant_override("separation", 4)
	destination_col.add_child(UiKit.label("Ví Pi đang liên kết · chỉ nhận về ví của bạn", 8, UiKit.MUTED))
	var destination := UiKit.label(WalletTypes.PI_WALLET_ADDRESS, 8, UiKit.INK_2)
	destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	destination_col.add_child(destination)
	destination_panel.add_child(destination_col)
	box.add_child(destination_panel)
	var copy_address := UiKit.ghost_button("Sao chép địa chỉ nhận", 8)
	copy_address.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(WalletTypes.PI_WALLET_ADDRESS)
		app.toast("Đã sao chép địa chỉ ví Pi liên kết")
	)
	box.add_child(copy_address)
	withdraw_note = UiKit.label("Không thu phí trong bản mô phỏng. Yêu cầu sẽ ở trạng thái chờ.", 8, UiKit.MUTED)
	withdraw_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(withdraw_note)
	withdraw_confirm = UiKit.button("Gửi yêu cầu rút Pi", true, 10)
	withdraw_confirm.custom_minimum_size = Vector2(0, 42)
	withdraw_confirm.disabled = true
	withdraw_confirm.pressed.connect(_confirm_pi_withdrawal)
	sheet["footer"].add_child(withdraw_confirm)


func _update_withdraw_validation(_text: String = "") -> void:
	if withdraw_input == null or withdraw_note == null or withdraw_confirm == null:
		return
	var amount := WalletTypes.parse_amount(withdraw_input.text)
	var error: String = app.wallet_state.validate_pi_withdrawal(amount, WalletTypes.PI_WALLET_ADDRESS)
	withdraw_confirm.disabled = not error.is_empty()
	if error.is_empty():
		withdraw_note.text = "Sẽ yêu cầu rút %s Pi · phí mô phỏng 0 · chưa gửi on-chain." % UiKit.token(amount)
		withdraw_note.add_theme_color_override("font_color", UiKit.MUTED)
	else:
		withdraw_note.text = error
		withdraw_note.add_theme_color_override("font_color", UiKit.WARN_INK)


func _confirm_pi_withdrawal() -> void:
	var amount := WalletTypes.parse_amount(withdraw_input.text)
	var error: String = app.wallet_state.validate_pi_withdrawal(amount, WalletTypes.PI_WALLET_ADDRESS)
	if not error.is_empty():
		_update_withdraw_validation()
		return
	withdraw_confirm.disabled = true
	withdraw_confirm.text = "Đang tạo yêu cầu..."
	await get_tree().create_timer(0.35).timeout
	var result: Dictionary = app.wallet_state.request_pi_withdrawal(amount, WalletTypes.PI_WALLET_ADDRESS)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể tạo yêu cầu rút Pi.")))
		app.show_wallet_tab()
		return
	app._close_sheets()
	app.refresh_wallet()
	app.toast("Đã giữ %s Pi · yêu cầu đang chờ, chưa gửi on-chain" % UiKit.token(amount))


func _open_deposit() -> void:
	var state: WalletState = app.wallet_state
	var sheet: Dictionary = app.open_sheet("Nạp INK", 500.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Pi chỉ dùng ở cổng thanh toán bên ngoài. Khi giao dịch Pi hoàn tất, nền tảng quy đổi đúng số Pi đã trả thành INK và ghi có vào ví của bạn theo tỷ giá 1 Pi = 100 INK.", 10, UiKit.INK_2))
	var rate_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var rate_row := HBoxContainer.new()
	rate_row.add_theme_constant_override("separation", 6)
	rate_row.add_child(UiKit.label("Tỷ giá nạp", 9, UiKit.MUTED))
	var rate_fill := Control.new()
	rate_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rate_row.add_child(rate_fill)
	rate_row.add_child(UiKit.label("1 Pi = %s INK" % UiKit.token(WalletTypes.RATE_INK_PER_PI), 12, UiKit.ACCENT, true))
	rate_panel.add_child(rate_row)
	box.add_child(rate_panel)
	box.add_child(UiKit.label("Số Pi thanh toán", 9, UiKit.INK_2))
	var input := _wallet_input("Ví dụ: 1")
	box.add_child(input)
	var preview_panel := UiKit.panel(UiKit.ACCENT_SOFT, 12, UiKit.ACCENT, 1, Vector4(11, 9, 11, 9))
	var preview_row := HBoxContainer.new()
	preview_row.add_child(UiKit.label("INK nhận được", 9, UiKit.MUTED))
	var preview_fill := Control.new()
	preview_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_child(preview_fill)
	var preview := UiKit.label("0 INK", 15, UiKit.ACCENT, true)
	preview_row.add_child(preview)
	preview_panel.add_child(preview_row)
	box.add_child(preview_panel)
	var note := UiKit.label("Nhập số Pi đã thanh toán để xem số INK sẽ được ghi có.", 8, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var confirm := UiKit.button("Xác nhận đã thanh toán · Nạp INK", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.disabled = true
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	for value in [1.0, 5.0, 10.0, 50.0]:
		var preset := UiKit.chip("%s Pi" % UiKit.token(value), false, 8)
		preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var preset_value: float = value
		preset.pressed.connect(func() -> void:
			input.text = str(int(preset_value))
			_update_deposit_preview(input, preview, note, confirm)
		)
		chips.add_child(preset)
	box.add_child(chips)
	box.move_child(chips, preview_panel.get_index())
	input.text_changed.connect(func(_text: String) -> void: _update_deposit_preview(input, preview, note, confirm))
	confirm.pressed.connect(func() -> void: _confirm_deposit(input))
	sheet["footer"].add_child(confirm)


func _update_deposit_preview(input: LineEdit, preview: Label, note: Label, confirm: Button) -> void:
	if input == null or preview == null or note == null or confirm == null:
		return
	var pi_amount := WalletTypes.parse_amount(input.text)
	var ink_amount := snappedf(pi_amount * WalletTypes.RATE_INK_PER_PI, 0.01)
	preview.text = "%s INK" % UiKit.token(ink_amount)
	var error: String = app.wallet_state.validate_pi_deposit(pi_amount)
	confirm.disabled = not error.is_empty()
	if error.is_empty():
		note.text = "Thanh toán %s Pi → ghi có đúng %s INK. Giao dịch chỉ hoàn tất khi cổng Pi xác nhận." % [UiKit.token(pi_amount), UiKit.token(ink_amount)]
		note.add_theme_color_override("font_color", UiKit.MUTED)
	else:
		note.text = error
		note.add_theme_color_override("font_color", UiKit.WARN_INK)


func _confirm_deposit(input: LineEdit) -> void:
	var pi_amount := WalletTypes.parse_amount(input.text)
	if not app.wallet_state.validate_pi_deposit(pi_amount).is_empty():
		app.toast(str(app.wallet_state.validate_pi_deposit(pi_amount)))
		return
	var result: Dictionary = app.wallet_state.deposit_from_pi(pi_amount)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể nạp INK.")))
		return
	app._close_sheets()
	app.refresh_wallet()
	app.toast("Giao dịch Pi hoàn tất · đã nạp %s INK" % UiKit.token(float(result.get("ink", 0.0))))


func _open_convert() -> void:
	var state: WalletState = app.wallet_state
	var sheet: Dictionary = app.open_sheet("Quy đổi INK", 500.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Đổi INK trong ví sang Pi để rút về ví liên kết. Đây là chiều quy đổi duy nhất ngoài cổng nạp; INK vẫn là đơn vị tiền tệ của ứng dụng.", 10, UiKit.INK_2))
	box.add_child(UiKit.label("INK khả dụng: %s · Hạn mức còn %s Pi hôm nay" % [UiKit.token(state.available_leaf), UiKit.token(state.remaining_daily_pi())], 9, UiKit.MUTED))
	box.add_child(UiKit.label("Số INK muốn đổi", 9, UiKit.INK_2))
	var input := _wallet_input("Ví dụ: 500")
	box.add_child(input)
	var preview_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var preview_row := HBoxContainer.new()
	preview_row.add_child(UiKit.label("Pi nhận được", 9, UiKit.MUTED))
	var preview_fill := Control.new()
	preview_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_child(preview_fill)
	var preview := UiKit.label("0 Pi", 15, UiKit.ACCENT, true)
	preview_row.add_child(preview)
	preview_panel.add_child(preview_row)
	box.add_child(preview_panel)
	var note := UiKit.label("Tỷ giá 1 Pi = %s INK · phí mô phỏng 0%%" % UiKit.token(WalletTypes.RATE_INK_PER_PI), 8, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var confirm := UiKit.button("Xác nhận quy đổi", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.disabled = true
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	for value in [100.0, 500.0, 1000.0]:
		var preset := UiKit.chip("%s INK" % UiKit.token(value), false, 8)
		preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var preset_value: float = value
		preset.pressed.connect(func() -> void:
			input.text = str(int(preset_value))
			_update_convert_preview(input, preview, note, confirm)
		)
		chips.add_child(preset)
	var maximum := UiKit.chip("Tối đa", false, 8)
	maximum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	maximum.pressed.connect(func() -> void:
		var max_leaf := minf(state.available_leaf, minf(state.remaining_daily_pi(), state.reserve_pi) * WalletTypes.RATE_INK_PER_PI)
		input.text = str(max_leaf)
		_update_convert_preview(input, preview, note, confirm)
	)
	chips.add_child(maximum)
	box.add_child(chips)
	box.move_child(chips, preview_panel.get_index())
	input.text_changed.connect(func(_text: String) -> void: _update_convert_preview(input, preview, note, confirm))
	confirm.pressed.connect(func() -> void: _confirm_convert(input))
	sheet["footer"].add_child(confirm)


func _update_convert_preview(input: LineEdit, preview: Label, note: Label, confirm: Button) -> void:
	if input == null or preview == null or note == null or confirm == null:
		return
	var amount := WalletTypes.parse_amount(input.text)
	var pi_amount := snappedf(amount / WalletTypes.RATE_INK_PER_PI, 0.0001)
	preview.text = "%s Pi" % UiKit.token(pi_amount)
	var error: String = app.wallet_state.validate_swap("leaf_to_pi", amount)
	confirm.disabled = not error.is_empty()
	if error.is_empty():
		note.text = "Đổi %s INK → %s Pi · quỹ Pi đối ứng còn %s Pi." % [UiKit.token(amount), UiKit.token(pi_amount), UiKit.token(app.wallet_state.reserve_pi)]
		note.add_theme_color_override("font_color", UiKit.MUTED)
	else:
		note.text = error
		note.add_theme_color_override("font_color", UiKit.WARN_INK)


func _confirm_convert(input: LineEdit) -> void:
	var amount := WalletTypes.parse_amount(input.text)
	if not app.wallet_state.validate_swap("leaf_to_pi", amount).is_empty():
		return
	var result: Dictionary = app.wallet_state.swap("leaf_to_pi", amount)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể hoàn tất quy đổi.")))
		return
	app._close_sheets()
	app.refresh_wallet()
	app.toast("Đã đổi %s INK → %s Pi" % [UiKit.token(amount), UiKit.token(float(result.get("output", 0.0)))])


func _wallet_input(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	return input


func _swap_card() -> Control:
	var state: WalletState = app.wallet_state
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Quy đổi Pi ↔ INK", 15, UiKit.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UiKit.badge("TỶ GIÁ CỐ ĐỊNH", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	col.add_child(head)
	col.add_child(UiKit.label(state.rate_label(), 9, UiKit.MUTED))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 7)
	var to_leaf := UiKit.chip("Pi → INK", swap_direction == "pi_to_leaf", 9)
	to_leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to_leaf.pressed.connect(func() -> void: _set_swap_direction("pi_to_leaf"))
	modes.add_child(to_leaf)
	var to_pi := UiKit.chip("INK → Pi", swap_direction == "leaf_to_pi", 9)
	to_pi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to_pi.pressed.connect(func() -> void: _set_swap_direction("leaf_to_pi"))
	modes.add_child(to_pi)
	col.add_child(modes)
	var source_label := "Pi muốn đổi" if swap_direction == "pi_to_leaf" else "INK muốn đổi"
	var source_balance := "%s Pi khả dụng" % UiKit.token(state.pi_balance) if swap_direction == "pi_to_leaf" else "%s INK khả dụng" % UiKit.token(state.available_leaf)
	var input_head := HBoxContainer.new()
	input_head.add_child(UiKit.label(source_label, 9, UiKit.INK_2))
	var input_gap := Control.new()
	input_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_head.add_child(input_gap)
	input_head.add_child(UiKit.label(source_balance, 8, UiKit.MUTED))
	col.add_child(input_head)
	swap_input = LineEdit.new()
	swap_input.placeholder_text = "0"
	swap_input.custom_minimum_size = Vector2(0, 40)
	swap_input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	swap_input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	swap_input.add_theme_color_override("font_color", UiKit.INK)
	swap_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	swap_input.text_changed.connect(_update_swap_quote)
	col.add_child(swap_input)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 5)
	var values: Array = [1.0, 5.0, 10.0] if swap_direction == "pi_to_leaf" else [100.0, 500.0, 1000.0]
	var texts: Array = ["1 Pi", "5 Pi", "10 Pi"] if swap_direction == "pi_to_leaf" else ["100 INK", "500 INK", "1.000 INK"]
	for i in values.size():
		var preset := UiKit.chip(str(texts[i]), false, 8)
		preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: float = values[i]
		preset.pressed.connect(func() -> void:
			swap_input.text = str(int(value))
			_update_swap_quote(swap_input.text)
		)
		presets.add_child(preset)
	if swap_direction == "leaf_to_pi":
		var maximum := UiKit.chip("Tối đa", false, 8)
		maximum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		maximum.pressed.connect(func() -> void:
			var max_leaf := minf(state.available_leaf, minf(state.remaining_daily_pi(), state.reserve_pi) * WalletTypes.RATE_INK_PER_PI)
			swap_input.text = str(max_leaf)
			_update_swap_quote(swap_input.text)
		)
		presets.add_child(maximum)
	col.add_child(presets)
	var quote_panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var quote_row := HBoxContainer.new()
	quote_row.add_child(UiKit.label("Dự kiến nhận", 9, UiKit.MUTED))
	var quote_gap := Control.new()
	quote_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quote_row.add_child(quote_gap)
	swap_quote = UiKit.label("0 INK", 12, UiKit.ACCENT, true)
	quote_row.add_child(swap_quote)
	quote_panel.add_child(quote_row)
	col.add_child(quote_panel)
	swap_note = UiKit.label("Quỹ Pi đối ứng: %s Pi · Hạn mức còn %s Pi hôm nay · Phí mô phỏng: 0%%" % [UiKit.token(state.reserve_pi), UiKit.token(state.remaining_daily_pi())], 8, UiKit.MUTED)
	swap_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(swap_note)
	swap_confirm = UiKit.button("Xác nhận quy đổi", true, 11)
	swap_confirm.custom_minimum_size = Vector2(0, 42)
	swap_confirm.disabled = true
	swap_confirm.pressed.connect(_confirm_swap)
	col.add_child(swap_confirm)
	return card


func _set_swap_direction(direction: String) -> void:
	swap_direction = direction
	app.set("wallet_swap_direction", direction)
	app.show_wallet_tab()


func _update_swap_quote(_text: String = "") -> void:
	if swap_input == null or swap_quote == null:
		return
	var amount := WalletTypes.parse_amount(swap_input.text)
	var output := amount * WalletTypes.RATE_INK_PER_PI if swap_direction == "pi_to_leaf" else amount / WalletTypes.RATE_INK_PER_PI
	swap_quote.text = "%s %s" % [UiKit.token(output), "INK" if swap_direction == "pi_to_leaf" else "Pi"]
	var error: String = str(app.wallet_state.validate_swap(swap_direction, amount))
	swap_confirm.disabled = not error.is_empty()
	swap_note.text = error if not error.is_empty() else "Quỹ Pi đối ứng: %s Pi · Hạn mức còn %s Pi hôm nay · Phí mô phỏng: 0%%" % [UiKit.token(app.wallet_state.reserve_pi), UiKit.token(app.wallet_state.remaining_daily_pi())]
	swap_note.add_theme_color_override("font_color", UiKit.WARN_INK if not error.is_empty() else UiKit.MUTED)


func _confirm_swap() -> void:
	var amount := WalletTypes.parse_amount(swap_input.text)
	if not app.wallet_state.validate_swap(swap_direction, amount).is_empty():
		_update_swap_quote()
		return
	swap_confirm.disabled = true
	swap_confirm.text = "Đang xử lý..."
	await get_tree().create_timer(0.35).timeout
	var result: Dictionary = app.wallet_state.swap(swap_direction, amount)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể hoàn tất quy đổi.")))
		app.show_wallet_tab()
		return
	var output_unit := "INK" if swap_direction == "pi_to_leaf" else "Pi"
	var output := float(result.get("output", 0.0))
	app.refresh_wallet()
	app.toast("Đã nhận %s %s · sổ cái đã cập nhật" % [UiKit.token(output), output_unit])


func _quick_actions() -> Control:
	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 8)
	wrapper.add_child(UiKit.label("Kiếm INK", 14, UiKit.INK, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(_quick_tile("✎", "Làm Dịch giả", "Tuyển dụng · hồ sơ · cọc sau khi gửi", UiKit.ACCENT_SOFT, _open_translator_confirmation))
	grid.add_child(_quick_tile("◉", "Đánh giá bản dịch", "Native Reviewer · cọc 1 INK", UiKit.WARN_BG, _open_review_confirmation))
	grid.add_child(_quick_tile("↑", "Stake đẩy hạng truyện", "Khóa INK có hạn · hoàn 100% khi đáo hạn", UiKit.OK_SOFT, func() -> void: app.open_story_staking()))
	grid.add_child(_quick_tile("!", "Trung tâm tố cáo", "Cọc 20 INK · chia 20% / 80%", UiKit.WARN_BG, app.show_report_center))
	wrapper.add_child(grid)
	return wrapper


func _quick_tile(glyph: String, title_text: String, note: String, tint: Color, callback: Callable) -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(30, 30)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.add_theme_stylebox_override("panel", UiKit.box(tint, 15, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var icon_label := UiKit.label(glyph, 14, UiKit.ACCENT)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(icon_label)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	text.add_child(UiKit.label(title_text, 9, UiKit.INK))
	text.add_child(UiKit.label(note, 7, UiKit.MUTED))
	row.add_child(text)
	MobileUi.ignore_mouse(row)
	MobileUi.press(panel, callback)
	return panel


func _open_translator_confirmation() -> void:
	app.open_translator_center("overview")


func _open_translator_confirmation_legacy() -> void:
	var sheet: Dictionary = app.open_sheet("Đăng ký làm Dịch giả", 430.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Khoản trả trước", 10, UiKit.MUTED))
	box.add_child(UiKit.label("100 INK", 28, UiKit.ACCENT, true))
	box.add_child(UiKit.wrap("Khoản phí mở hồ sơ và gửi bản dịch thử để kiểm duyệt. Tỷ lệ chia doanh thu được thỏa thuận minh bạch với Tác giả gốc trước khi xuất bản; khoản phí này không phải tiền mua quyền dịch.", 10, UiKit.INK_2))
	box.add_child(UiKit.badge("Số dư hiện có: %s INK" % UiKit.token(app.wallet_state.available_leaf), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	var confirm := UiKit.button("Xác nhận trả trước 100 INK", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.wallet_state.pay_translator_fee()
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể thanh toán.")))
			return
		app._close_sheets()
		app.open_translator_center("overview")
		app.toast("Đã ghi sổ −100 INK · tiếp tục hồ sơ dịch giả")
	)
	sheet["footer"].add_child(confirm)


func _open_review_confirmation() -> void:
	app.open_review_center()


func _return_to_reading() -> void:
	app._close_sheets()
	var recent: Array = app.store.reading_stories()
	if recent.is_empty():
		app.show_library()
		app.toast("Chọn một truyện trong Tủ sách để tiếp tục đọc.")
		return
	var item: Dictionary = recent[0]
	var story: Dictionary = item.get("story", {})
	var progress: Dictionary = item.get("progress", {})
	app.show_reader(str(story.get("slug", "")), int(progress.get("chapter", 1)))


func _ledger_card(in_sheet: bool = false) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := HBoxContainer.new()
	if not in_sheet:
		head.add_child(UiKit.label("Sổ cái giao dịch", 14, UiKit.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var toggle := UiKit.ghost_button("Thu gọn" if show_all_history else "Xem tất cả", 8)
	toggle.pressed.connect(func() -> void:
		show_all_history = not show_all_history
		app.set("wallet_show_all_history", show_all_history)
		if in_sheet:
			_open_ledger_sheet()
		else:
			app.show_wallet_tab()
	)
	head.add_child(toggle)
	col.add_child(head)
	var chip_scroll := ScrollContainer.new()
	chip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	chip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chip_scroll.custom_minimum_size = Vector2(0, 34)
	chip_scroll.get_h_scroll_bar().modulate = Color(1, 1, 1, 0)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 5)
	for filter in WalletVaultTypes.FILTERS:
		var key := str(filter[0])
		var chip := UiKit.chip(str(filter[1]), filter_key == key, 8)
		chip.pressed.connect(func() -> void:
			filter_key = key
			app.set("wallet_ledger_filter", key)
			if in_sheet:
				_open_ledger_sheet()
			else:
				app.show_wallet_tab()
		)
		chip_row.add_child(chip)
	chip_scroll.add_child(chip_row)
	col.add_child(chip_scroll)
	var state: WalletVaultState = app.wallet_vault
	var entries: Array = state.ledger_entries(filter_key)
	var limit := entries.size() if show_all_history else mini(6, entries.size())
	if limit == 0:
		col.add_child(UiKit.label("Chưa có giao dịch thuộc bộ lọc này.", 9, UiKit.MUTED))
		return card
	for i in limit:
		var entry: Dictionary = entries[i]
		if i > 0:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(WalletVaultComponents.ledger_row(entry, func(selected: Dictionary) -> void: _open_ledger_detail(selected)))
	return card


func _open_ledger_detail(entry: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chi tiết giao dịch", 480.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(entry.get("label", "Giao dịch")), 15, UiKit.INK, true))
	box.add_child(UiKit.label("%s  %s %s" % ["−" if float(entry.get("change", 0.0)) < 0.0 else "+", UiKit.token(absf(float(entry.get("change", 0.0)))), str(entry.get("unit", "INK"))], 22, UiKit.ACCENT, true))
	var ink_equiv := float(entry.get("ink_equiv", absf(float(entry.get("change", 0.0)))))
	if str(entry.get("unit", "INK")) == "Pi":
		box.add_child(UiKit.label("Giá trị đối ứng: %s INK" % UiKit.token(ink_equiv), 9, UiKit.MUTED))
	box.add_child(UiKit.badge("%s · %s" % [str(entry.get("status", "")), str(entry.get("id", "TX-—"))], UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(UiKit.label(str(entry.get("at", "")), 9, UiKit.MUTED))
	box.add_child(UiKit.wrap(str(entry.get("detail", "")), 10, UiKit.INK_2))
	var codes: Array = entry.get("anon_codes", [])
	if not codes.is_empty():
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.label("Kiểm duyệt viên ẩn danh", 11, UiKit.INK, true))
		box.add_child(UiKit.wrap(", ".join(PackedStringArray(codes)), 9, UiKit.ACCENT))
		box.add_child(UiKit.wrap("Mã ẩn danh theo tầng/phiên; hệ thống nội bộ mới ánh xạ về tài khoản thật để chấm điểm và chia INK.", 8, UiKit.MUTED))
	var plan: Dictionary = entry.get("plan", {})
	if not plan.is_empty():
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(WalletVaultComponents.settlement_table(plan))
	var type := str(entry.get("type", ""))
	if type == WalletTypes.TYPE_UNLOCK_EARNING:
		box.add_child(UiKit.vline(1, UiKit.LINE))
		var split: Dictionary = entry.get("split", {})
		var is_translation := float(split.get("translator_pct", 0.0)) > 0.0
		box.add_child(UiKit.label("Tỷ lệ chia doanh thu %s" % ("bản dịch" if is_translation else "bản gốc"), 11, UiKit.INK, true))
		var split_line := "Tác giả %s%%" % UiKit.token(float(split.get("author_pct", 90.0)))
		if is_translation:
			split_line += "  ·  Dịch giả %s%%" % UiKit.token(float(split.get("translator_pct", 0.0)))
		split_line += "  ·  Nền tảng %s%%" % UiKit.token(float(split.get("platform_pct", 10.0)))
		box.add_child(UiKit.label(split_line, 9, UiKit.ACCENT))
		box.add_child(UiKit.label(str(entry.get("story", "Theo thỏa thuận của truyện")), 8, UiKit.MUTED))
	elif type == WalletTypes.TYPE_TRANSLATOR_POOL:
		box.add_child(UiKit.vline(1, UiKit.LINE))
		if entry.has("application_id"):
			box.add_child(UiKit.label("Cọc ứng tuyển dịch giả", 11, UiKit.INK, true))
			box.add_child(UiKit.wrap("200 INK được khóa sau khi gửi hồ sơ và chờ tác giả phản hồi. Rút đơn khi còn chờ sẽ hoàn lại cọc.", 9, UiKit.MUTED))
		else:
			box.add_child(UiKit.label("Bể kiểm duyệt bản dịch", 11, UiKit.INK, true))
			box.add_child(UiKit.wrap("100 INK được khóa khi gửi bản thử và gắn với mã phiên. Hệ thống chỉ gửi lời mời riêng cho người đánh giá bản ngữ đủ điều kiện.", 9, UiKit.MUTED))
	elif type == WalletTypes.TYPE_REVIEW_STAKE or type == WalletTypes.TYPE_REVIEW_POOL:
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.label("Cơ chế phiên đánh giá", 11, UiKit.INK, true))
		box.add_child(UiKit.wrap("Bể thưởng cơ sở 200 INK + N INK đóng góp thêm. Cọc 1 INK được tách biệt khỏi số dư khả dụng và chỉ được giải phóng khi phiên chốt.", 9, UiKit.MUTED))
	elif type == WalletTypes.TYPE_PI_WITHDRAWAL:
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.label("Ví nhận liên kết", 11, UiKit.INK, true))
		var address := str(entry.get("destination", WalletTypes.PI_WALLET_ADDRESS))
		box.add_child(UiKit.wrap(address, 8, UiKit.MUTED))
		box.add_child(UiKit.wrap("Đây là bản mô phỏng: số Pi đang được giữ khỏi số dư khả dụng, nhưng không có giao dịch nào được gửi lên Pi Network.", 9, UiKit.WARN_INK))
