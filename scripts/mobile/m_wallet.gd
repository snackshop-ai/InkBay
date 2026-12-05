class_name MWalletView
extends Control

# Giao diện Ví: Tổng tài sản → Kiếm INK → Lịch sử biến động INK.
# Mọi số dư đọc từ WalletState / WalletVaultState; không in thêm INK ảo.
const RoleGateway = preload("res://scripts/mobile/role_gateway_components.gd")

var app: Control
var show_all_history := false
var filter_key := InkLedgerTypes.FILTER_ALL
var status_key := InkLedgerTypes.STATUS_ALL
var page_scroll: ScrollContainer


func build(p_app: Control) -> void:
	app = p_app
	if bool(app.get("pi_test_mode")):
		_build_pi_testnet_wallet()
		return
	filter_key = str(app.get("wallet_ledger_filter"))
	if not InkLedgerTypes.SOURCE_LABELS.has(filter_key):
		filter_key = InkLedgerTypes.FILTER_ALL
	status_key = str(app.get("wallet_ledger_status"))
	if not InkLedgerTypes.STATUS_LABELS.has(status_key):
		status_key = InkLedgerTypes.STATUS_ALL
	show_all_history = bool(app.get("wallet_show_all_history"))
	var page := MobileUi.page(18, 8, 28)
	page_scroll = page["scroll"]
	add_child(page_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 14)
	col.add_child(_header())
	var total_assets: Control = WalletVaultComponents.hero_card(app)
	total_assets.name = "WalletSummaryCard"
	total_assets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(total_assets)
	var debt_card: Control = WalletVaultComponents.recovery_debt_card(app)
	if debt_card.get_child_count() > 0:
		debt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(debt_card)
	else:
		debt_card.free()
	var earn_ink: Control = RoleGateway.section(app)
	earn_ink.name = "WalletEarnInkSection"
	earn_ink.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(earn_ink)
	col.add_child(InkLedgerHistory.section(app, filter_key, status_key, show_all_history, _set_ledger_filter, _set_ledger_status, _toggle_ledger_history))


func _build_pi_testnet_wallet() -> void:
	var page := MobileUi.page(18, 8, 28)
	page_scroll = page["scroll"]
	add_child(page_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 14)
	col.add_child(_header())
	col.add_child(_pi_testnet_wallet_card())


func _pi_testnet_wallet_card() -> Control:
	var gateway: PiGatewayState = app.get("pi")
	var card := UiKit.panel(UiKit.PINE, 18, Color("#475a4f"), 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UiKit.tracked(AppLanguage.t("SỐ DƯ PI TESTNET"), 8, UiKit.GOLD_BRIGHT, 2))
	var summary: Dictionary = app.get("pi_server_wallet")
	var uid := str(app.store.settings.get("pi_uid", ""))
	var has_server_balance := bool(summary.get("server_verified", false)) and bool(summary.get("sandbox", false)) and str(summary.get("uid", "")) == uid \
		and (typeof(summary.get("balance_ink", null)) == TYPE_INT or typeof(summary.get("balance_ink", null)) == TYPE_FLOAT)
	if has_server_balance:
		col.add_child(UiKit.label("%s INK" % UiKit.token(float(summary.get("balance_ink", 0.0))), 30, UiKit.CREAM, true))
		col.add_child(UiKit.wrap(AppLanguage.tf("Số dư xác nhận từ Pi backend · UID %s", [uid]), 8, Color(0.9, 0.88, 0.81, 0.72)))
	elif bool(app.get("pi_wallet_loading")):
		col.add_child(UiKit.wrap(AppLanguage.t("Đang tải số dư từ Pi Testnet…"), 10, UiKit.CREAM))
	elif not str(app.get("pi_wallet_error")).is_empty():
		col.add_child(UiKit.wrap(str(app.get("pi_wallet_error")), 9, UiKit.WARN_INK))
	else:
		col.add_child(UiKit.wrap(AppLanguage.t("Chưa có số dư được tải từ máy chủ."), 9, Color(0.9, 0.88, 0.81, 0.72)))

	if gateway == null or not gateway.signed_in():
		col.add_child(UiKit.wrap(AppLanguage.t("Đăng nhập Pi để đọc ví hoặc tạo giao dịch Testnet."), 9, Color(0.9, 0.88, 0.81, 0.72)))
		var login := UiKit.button(AppLanguage.t("Đăng nhập bằng Pi"), true, 10)
		login.custom_minimum_size = Vector2(0, 42)
		login.pressed.connect(func() -> void: app.show_profile())
		col.add_child(login)
		return card

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var refresh := UiKit.cream_button(AppLanguage.t("Tải số dư"), 9)
	refresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh.pressed.connect(func() -> void: app.refresh_pi_wallet())
	actions.add_child(refresh)
	var deposit := UiKit.cream_button(AppLanguage.t("Nạp Pi Testnet"), 9)
	deposit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deposit.pressed.connect(func() -> void: app.open_wallet_deposit())
	actions.add_child(deposit)
	col.add_child(actions)
	col.add_child(UiKit.wrap(
		AppLanguage.t("Chỉ thao tác nạp Pi Testnet được bật. Rút, chuyển, khóa INK và các nghiệp vụ khác bị khóa vì chưa có backend authoritative."),
		8, Color(0.9, 0.88, 0.81, 0.72)
	))
	return card


func open_pi_withdrawal() -> void:
	if bool(app.get("pi_test_mode")):
		app.toast(AppLanguage.t("Rút Pi chưa được bật trong chế độ kiểm thử Testnet."))
		return
	WithdrawPiSheet.open(app)


func open_deposit() -> void:
	_open_deposit()


func open_convert() -> void:
	if bool(app.get("pi_test_mode")):
		app.toast(AppLanguage.t("Quy đổi INK chưa được bật trong chế độ kiểm thử Testnet."))
		return
	_open_convert()


func _set_ledger_filter(key: String) -> void:
	filter_key = key
	status_key = InkLedgerTypes.STATUS_ALL
	show_all_history = false
	app.set("wallet_ledger_filter", filter_key)
	app.set("wallet_ledger_status", status_key)
	app.set("wallet_show_all_history", show_all_history)
	app.show_wallet_tab()


func _set_ledger_status(key: String) -> void:
	status_key = key
	show_all_history = false
	app.set("wallet_ledger_status", status_key)
	app.set("wallet_show_all_history", show_all_history)
	app.show_wallet_tab()


func _toggle_ledger_history() -> void:
	show_all_history = not show_all_history
	app.set("wallet_show_all_history", show_all_history)
	app.show_wallet_tab()


func _header() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.add_child(UiKit.label("Ví của tôi", 27, UiKit.INK, true))
	return col


func _open_deposit() -> void:
	PiDepositSheet.open(app)

func _open_convert() -> void:
	if bool(app.get("pi_test_mode")):
		return
	var state: WalletState = app.wallet_state
	var sheet: Dictionary = app.open_sheet("Quy đổi INK", 500.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Đổi INK trong ví sang Pi để rút về ví liên kết. Đây là chiều quy đổi duy nhất ngoài cổng nạp; INK vẫn là đơn vị tiền tệ của ứng dụng.", 10, UiKit.INK_2))
	box.add_child(UiKit.wrap(AppLanguage.tf("INK khả dụng: %s · Hạn mức còn %s Pi hôm nay", [UiKit.token(state.available_leaf), UiKit.token(state.remaining_daily_pi())]), 9, UiKit.MUTED))
	box.add_child(UiKit.wrap("Số INK muốn đổi", 9, UiKit.INK_2))
	var input := _wallet_input(AppLanguage.t("Ví dụ: 500"))
	box.add_child(input)
	var preview_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var preview_row := HBoxContainer.new()
	var preview_caption := UiKit.wrap("Pi nhận được", 9, UiKit.MUTED)
	preview_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_child(preview_caption)
	var preview := UiKit.label("0 Pi", 15, UiKit.ACCENT, true)
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_child(preview)
	preview_panel.add_child(preview_row)
	box.add_child(preview_panel)
	var note := UiKit.label("1 Pi = %s INK · 1 INK = 0,01 Pi" % UiKit.token(WalletTypes.RATE_INK_PER_PI), 8, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var confirm := UiKit.button("Xác nhận quy đổi", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.disabled = true
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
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
		note.text = AppLanguage.tf("Đổi %s INK → %s Pi · quỹ Pi đối ứng còn %s Pi.", [UiKit.token(amount), UiKit.token(pi_amount), UiKit.token(app.wallet_state.reserve_pi)])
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
	app.toast(AppLanguage.tf("Đã đổi %s INK → %s Pi", [UiKit.token(amount), UiKit.token(float(result.get("output", 0.0)))]))


func _wallet_input(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	return input
