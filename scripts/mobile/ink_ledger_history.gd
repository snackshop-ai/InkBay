class_name InkLedgerHistory
extends RefCounted

# Khối "Lịch sử biến động INK" ở cuối màn Ví.
# Hai lớp lọc (nhóm bút toán + trạng thái), mỗi dòng nêu rõ INK, Pi và vùng
# số dư bị tác động; bấm "Xem chi tiết" mở bảng giải thích đầy đủ.

const PREVIEW_ROWS := 6


static func section(app: Control, filter_key: String, status_key: String, show_all: bool, on_filter: Callable, on_status: Callable, on_toggle: Callable) -> Control:
	var vault: WalletVaultState = app.wallet_vault
	var now := int(Time.get_unix_time_from_system())
	if vault != null:
		now = int(vault.now())
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var title := UiKit.wrap("Lịch sử biến động INK", 15, UiKit.INK, true)
	col.add_child(title)
	col.add_child(UiKit.wrap("Mỗi bút toán ghi rõ nguồn INK, quy đổi 100 INK = 1 Pi và vùng số dư bị tác động. Không có INK thưởng ảo.", 10, UiKit.MUTED))
	col.add_child(_filter_row(filter_key, on_filter))
	col.add_child(_status_row(status_key, on_status))

	var entries: Array = vault.ledger_entries(WalletVaultTypes.FILTER_ALL) if vault != null else []
	var filtered := InkLedgerEngine.filter_entries(entries, filter_key)
	filtered = InkLedgerEngine.filter_by_status(filtered, status_key, now)
	var status_label := InkLedgerTypes.status_label(status_key)
	var count_text := "%d %s · %s · %s" % [filtered.size(), AppLanguage.t("biến động"), AppLanguage.t(InkLedgerTypes.source_label(filter_key)), AppLanguage.t(status_label)]
	col.add_child(UiKit.wrap(count_text, 10, UiKit.MUTED))
	col.add_child(UiKit.wrap("Biến động ròng của các dòng đang xem (không phải số dư hiện tại)", 10, UiKit.MUTED))
	col.add_child(UiKit.wrap(InkLedgerEngine.summary_text(filtered), 10, UiKit.INK_2))
	if filtered.is_empty():
		col.add_child(UiKit.wrap("Chưa có biến động INK khớp bộ lọc này. Nạp/rút Pi, mở khóa chương, nhận tip hoặc tham gia cọc để bắt đầu ghi nhận.", 10, UiKit.MUTED))
		return card
	var limit := filtered.size() if show_all else mini(PREVIEW_ROWS, filtered.size())
	for index in limit:
		if index > 0:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(_row(app, filtered[index]))
	if filtered.size() > PREVIEW_ROWS:
		var toggle := UiKit.ghost_button("Thu gọn" if show_all else "Xem tất cả %d khoản" % filtered.size(), 10)
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toggle.pressed.connect(on_toggle)
		col.add_child(toggle)
	return card


## Chip xuống dòng thay vì cuộn ngang: trên máy hẹp vẫn thấy đủ cả 5 bộ lọc,
## không bị cắt mất chip đang chọn.
static func _filter_row(filter_key: String, on_filter: Callable) -> Control:
	var chip_row := UiKit.flow(5)
	for filter_row in InkLedgerTypes.FILTERS:
		var pair: Array = filter_row
		var key := str(pair[0])
		var chip := UiKit.chip(AppLanguage.t(str(pair[1])), filter_key == key, 8)
		chip.pressed.connect(func() -> void: on_filter.call(key))
		chip_row.add_child(chip)
	return chip_row


static func _status_row(status_key: String, on_status: Callable) -> Control:
	var chip_row := UiKit.flow(5)
	for row in InkLedgerTypes.STATUS_FILTERS:
		var pair: Array = row
		var key := str(pair[0])
		var chip := UiKit.chip(AppLanguage.t(str(pair[1])), status_key == key, 7)
		chip.pressed.connect(func() -> void: on_status.call(key))
		chip_row.add_child(chip)
	return chip_row


static func _row(app: Control, entry: Dictionary) -> Control:
	var panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var click := event as InputEventMouseButton
			if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
				InkLedgerDetail.open(app, entry)
	)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	var badges := UiKit.flow(5)
	badges.mouse_filter = Control.MOUSE_FILTER_PASS
	badges.add_child(InkLedgerDetail.source_badge(entry))
	badges.add_child(InkLedgerDetail.status_badge(entry))
	col.add_child(badges)
	col.add_child(UiKit.wrap(InkLedgerEngine.type_label(entry), 10, UiKit.GOLD, true))
	col.add_child(UiKit.wrap(InkLedgerEngine.label_text(entry), 10, UiKit.INK))
	var money := UiKit.flow(8)
	money.mouse_filter = Control.MOUSE_FILTER_PASS
	money.add_child(UiKit.label(InkLedgerEngine.amount_text(entry), 14, InkLedgerDetail.amount_color(entry), true))
	if InkLedgerEngine.has_money_movement(entry):
		var pi := UiKit.label("≈ %s" % InkLedgerEngine.pi_label(entry), 10, UiKit.MUTED)
		pi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		money.add_child(pi)
	col.add_child(money)
	col.add_child(UiKit.wrap(AppLanguage.tf("Tác động: %s · %s", [InkLedgerEngine.balance_area_text(entry), InkLedgerEngine.balance_impact_text(entry)]), 10, UiKit.INK_2))
	var meta := UiKit.flow(6)
	meta.mouse_filter = Control.MOUSE_FILTER_PASS
	var time_label := UiKit.wrap("%s · %s" % [str(entry.get("at", "—")), str(entry.get("id", "—"))], 10, UiKit.MUTED)
	time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(time_label)
	var detail_button := UiKit.ghost_button("Xem chi tiết", 10)
	detail_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	detail_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	detail_button.pressed.connect(func() -> void: InkLedgerDetail.open(app, entry))
	meta.add_child(detail_button)
	col.add_child(meta)
	return panel
