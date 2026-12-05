class_name PiDepositSheet
extends RefCounted

## Modal "Nạp INK bằng Pi". Người dùng trả Pi trong Trình duyệt Pi; ứng dụng chỉ ghi
# INK khi Pi xác nhận giao dịch hoàn tất, theo đúng tỷ giá 100 INK = 1 Pi và mỗi
# payment_id chỉ ghi một lần. Ngoài bản web, màn này hướng dẫn mở bằng Pi Browser.

const PRESETS := [0.1, 0.5, 1.0, 5.0]


static func open(app: Control) -> void:
	var gateway: PiGatewayState = app.pi
	var sheet: Dictionary = app.open_sheet("Nạp INK bằng Pi", 600.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap(
		"Pi vào ví ứng dụng, INK về tài khoản của bạn theo tỷ giá cố định 100 INK = 1 Pi. "
		+ "Số INK chỉ được ghi khi Pi Server API xác nhận giao dịch đã hoàn tất trên Testnet.",
		9, UiKit.INK_2
	))

	box.add_child(_connection_panel(app, gateway))

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var head_title := UiKit.wrap("Số Pi muốn nạp", 9, UiKit.INK_2)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_title)
	var head_min := UiKit.label("Tối thiểu %s Pi" % WalletWithdrawalEngine.pi_text(WalletTypes.DEPOSIT_MIN_PI), 8, UiKit.MUTED)
	head_min.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head_min.size_flags_horizontal = Control.SIZE_SHRINK_END
	head_min.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_min)
	box.add_child(head)

	var input := LineEdit.new()
	input.name = "PiDepositAmount"
	input.placeholder_text = "Ví dụ: 0,5"
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	box.add_child(input)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	for preset in PRESETS:
		var pi_value := float(preset)
		var chip := UiKit.chip("%s Pi · %s INK" % [
			WalletWithdrawalEngine.pi_text(pi_value),
			UiKit.token(pi_value * WalletTypes.RATE_INK_PER_PI)
		], false, 8)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(func() -> void:
			input.text = WalletWithdrawalEngine.pi_text(pi_value)
		)
		chips.add_child(chip)
	box.add_child(chips)

	var preview := UiKit.panel(UiKit.ACCENT_SOFT, 12, UiKit.ACCENT, 1, Vector4(11, 9, 11, 9))
	var preview_col := VBoxContainer.new()
	preview_col.add_theme_constant_override("separation", 4)
	preview.add_child(preview_col)
	var ink_value := _value_label("0 INK", 15, UiKit.ACCENT)
	preview_col.add_child(_line("INK ghi vào ví", ink_value, 9))
	var rate_value := _value_label("1 Pi = 100 INK", 9, UiKit.INK_2)
	preview_col.add_child(_line("Tỷ giá áp dụng", rate_value, 9))
	box.add_child(preview)

	var error_label := UiKit.label("", 8, UiKit.WARN_INK)
	error_label.name = "PiDepositError"
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(error_label)

	var status_label := UiKit.label("", 9, UiKit.MUTED)
	status_label.name = "PiDepositStatus"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)

	var confirm := UiKit.button("Thanh toán bằng Pi", true, 11)
	confirm.name = "PiDepositConfirm"
	confirm.custom_minimum_size = Vector2(0, 44)
	confirm.disabled = true
	box.add_child(confirm)

	var reference := "INKBAY-%d-%04X" % [int(Time.get_unix_time_from_system()), randi() % 65536]
	var state_seen := [input.text, ""]
	var refresh := func(_text: String = "") -> void:
		var pi_amount := WalletTypes.parse_amount(input.text)
		var ink := WalletWithdrawalEngine.round_ink(pi_amount * WalletTypes.RATE_INK_PER_PI)
		ink_value.text = "%s INK" % UiKit.token(ink)
		var error: String = str(app.wallet_state.validate_pi_deposit(pi_amount))
		if input.text.strip_edges().is_empty():
			error_label.text = "Nhập số Pi từ %s trở lên để tiếp tục." % WalletWithdrawalEngine.pi_text(WalletTypes.DEPOSIT_MIN_PI)
			error_label.add_theme_color_override("font_color", UiKit.MUTED)
		else:
			error_label.text = error
			error_label.add_theme_color_override("font_color", UiKit.WARN_INK)
		var blocked := not gateway.available() or not gateway.signed_in() or not gateway.is_sandbox()
		confirm.disabled = (not error.is_empty()) or blocked
		if blocked:
			error_label.text = AppLanguage.t("Hãy đăng nhập Pi Testnet để tiếp tục.") if gateway.available() else str(gateway.runtime_status().get("label", ""))
			error_label.add_theme_color_override("font_color", UiKit.MUTED)
	var watch := func() -> void:
		if input.text == str(state_seen[0]):
			return
		state_seen[0] = input.text
		refresh.call()
	var watcher := Timer.new()
	watcher.wait_time = 0.12
	watcher.autostart = true
	watcher.timeout.connect(watch)
	box.add_child(watcher)
	refresh.call()

	confirm.pressed.connect(func() -> void:
		var pi_amount := WalletTypes.parse_amount(input.text)
		if not app.wallet_state.validate_pi_deposit(pi_amount).is_empty():
			return
		confirm.disabled = true
		input.editable = false
		var result: Dictionary = gateway.pay(
			pi_amount,
			"InkBay nạp INK · %s" % reference,
			reference,
			str(app.get("current_user_id"))
		)
		status_label.text = str(result.get("message", "Đang mở cửa thanh toán Pi…"))
		if not bool(result.get("ok", false)):
			status_label.add_theme_color_override("font_color", UiKit.WARN_INK)
			input.editable = true
			confirm.disabled = false
			return
		status_label.add_theme_color_override("font_color", UiKit.MUTED)
		var settle_watcher := Timer.new()
		settle_watcher.wait_time = 0.5
		settle_watcher.autostart = true
		settle_watcher.timeout.connect(func() -> void:
			var outcome: Dictionary = app.pi_settled.get(reference, {})
			match str(outcome.get("state", "")):
				"done":
					status_label.text = "Đã nạp %s INK cho tài khoản %s · mã %s." % [
						UiKit.token(float(outcome.get("ink", 0.0))),
						str(app.store.settings.get("pi_username", app.store.current_author_name())),
						str(outcome.get("payment_id", ""))
					]
					status_label.add_theme_color_override("font_color", UiKit.OK)
					settle_watcher.stop()
				"failed", "cancelled":
					status_label.text = str(outcome.get("message", "Giao dịch chưa hoàn tất."))
					status_label.add_theme_color_override("font_color", UiKit.WARN_INK)
					input.editable = true
					confirm.disabled = false
					settle_watcher.stop()
				"pending":
					status_label.text = str(outcome.get("message", "Pi đang chờ xác nhận từ máy chủ."))
					status_label.add_theme_color_override("font_color", UiKit.MUTED)
				_:
					pass
		)
		box.add_child(settle_watcher)
	)


static func _connection_panel(app: Control, gateway: PiGatewayState) -> Control:
	var info: Dictionary = gateway.runtime_status()
	var panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var signed := gateway.signed_in()
	var user: Dictionary = gateway.user()
	var who := str(user.get("username", "")) if signed else ""
	if who.is_empty():
		who = str(app.store.settings.get("pi_username", ""))
	var caption := "Tài khoản Pi" if signed else "Trạng thái cổng Pi"
	var value := who if signed else str(info.get("label", ""))
	col.add_child(_row(caption, value, UiKit.INK if signed else UiKit.MUTED, 10, signed))
	if signed:
		var uid := str(user.get("uid", app.store.settings.get("pi_uid", "")))
		col.add_child(UiKit.wrap("UID: %s · %s" % [uid, "Sandbox" if gateway.is_sandbox() else "Mainnet"], 8, UiKit.MUTED))
	else:
		var login := UiKit.ghost_button("Đăng nhập bằng Pi", 9)
		login.pressed.connect(func() -> void:
			var result: Dictionary = gateway.login()
			app.toast(str(result.get("message", "")))
		)
		col.add_child(login)
		col.add_child(UiKit.wrap(
			"Ứng dụng mở trong Trình duyệt Pi (liên kết .pinet.com) mới thanh toán được. "
			+ "Chưa có Pi Browser thì cài từ minepi.com rồi mở lại liên kết mời.",
			8, UiKit.MUTED
		))
	return panel


static func _row(title: String, value: String, tint: Color, size: int, strong: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.wrap(title, size, UiKit.MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	var value_label := UiKit.label(value, size, tint, strong)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
