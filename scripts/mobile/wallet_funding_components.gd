class_name WalletFundingComponents
extends RefCounted

## Khối "INK đang bị khóa" và "Lịch sử Nạp & Rút" của màn hình Ví.
# Chỉ đọc dữ liệu từ WalletState / WalletVaultState; không tạo INK.

const CARD_TINT := Color(1, 1, 1, 0.05)
const CARD_LINE := Color(1, 1, 1, 0.1)
const DARK_TEXT := Color(0.9, 0.88, 0.81, 0.78)
const DARK_MUTED := Color(0.9, 0.88, 0.81, 0.55)
const LOCK_TINT := Color("#e9b982")


static func locked_breakdown_panel(app: Control) -> Control:
	var summary: Dictionary = app.wallet_vault.totals()
	var panel := UiKit.panel(CARD_TINT, 12, CARD_LINE, 1, Vector4(11, 9, 11, 9))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.tracked("INK ĐANG BỊ KHÓA · KHÔNG THỂ RÚT", 7, LOCK_TINT, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	head.add_child(UiKit.label("%s INK" % UiKit.token(float(summary.get("locked_total", 0.0))), 8, LOCK_TINT))
	col.add_child(head)
	var shown := 0
	for row in summary.get("locked_breakdown", []):
		var item: Dictionary = row
		var ink := float(item.get("ink", 0.0))
		if ink <= 0.004:
			continue
		shown += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var name_label := UiKit.label(str(item.get("label", "")), 8, DARK_TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		line.add_child(name_label)
		line.add_child(UiKit.label("%s INK" % UiKit.token(ink), 8, LOCK_TINT))
		col.add_child(line)
	if shown == 0:
		col.add_child(UiKit.label("Không có khoản nào đang khóa.", 8, DARK_MUTED))
	col.add_child(UiKit.label("Ký quỹ 90 ngày · doanh thu bản dịch 90 ngày · cọc ứng tuyển 30 ngày · cọc tố cáo / khiếu nại.", 7, DARK_MUTED))
	return panel


static func history_section(app: Control, filter_key: String, show_all: bool, on_filter: Callable, on_toggle: Callable) -> Control:
	var wallet: WalletState = app.wallet_state
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Lịch sử Nạp & Rút", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge("INKBAY · 100 INK = 1 Pi", UiKit.GOLD, UiKit.WARN_BG))
	col.add_child(head)
	col.add_child(UiKit.label("Nạp Pi để nhận INK · rút INK khả dụng về ví Pi của bạn.", 8, UiKit.MUTED))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	for filter_row in WalletWithdrawalEngine.FILTERS:
		var row: Array = filter_row
		var key := str(row[0])
		var chip := UiKit.chip(str(row[1]), filter_key == key, 9)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(func() -> void: on_filter.call(key))
		chips.add_child(chip)
	col.add_child(chips)
	var entries: Array = wallet.funding_entries(filter_key)
	if entries.is_empty():
		col.add_child(UiKit.label("Chưa có giao dịch nạp hoặc rút nào trong bộ lọc này.", 9, UiKit.MUTED))
		return card
	var limit := entries.size() if show_all else mini(6, entries.size())
	for index in limit:
		if index > 0:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(_funding_row(app, entries[index]))
	if entries.size() > 6:
		var toggle := UiKit.ghost_button("Thu gọn" if show_all else "Xem tất cả %d khoản" % entries.size(), 9)
		toggle.pressed.connect(on_toggle)
		col.add_child(toggle)
	return card


static func _funding_row(app: Control, entry: Dictionary) -> Control:
	var deposit := WalletWithdrawalEngine.is_deposit(entry)
	var panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(30, 30)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_stylebox_override("panel", UiKit.box(UiKit.OK_SOFT if deposit else UiKit.ACCENT_SOFT, 15, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var glyph := UiKit.label("↓" if deposit else "↗", 13, UiKit.OK if deposit else UiKit.ACCENT)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(glyph)
	row.add_child(mark)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var title := UiKit.label(WalletWithdrawalEngine.type_label(entry), 10, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(_status_badge(str(entry.get("status", ""))))
	col.add_child(top)
	col.add_child(UiKit.label("%s · %s" % [str(entry.get("at", "")), str(entry.get("id", ""))], 7, UiKit.MUTED))
	col.add_child(UiKit.label(WalletWithdrawalEngine.amount_summary(entry), 9, UiKit.OK if deposit else UiKit.INK_2))
	var fee_text := WalletWithdrawalEngine.fee_summary(entry)
	if not fee_text.is_empty():
		col.add_child(UiKit.label(fee_text, 7, UiKit.ACCENT))
	MobileUi.ignore_mouse(row)
	MobileUi.press(panel, func() -> void: open_detail(app, entry))
	return panel


static func _status_badge(status: String) -> Control:
	var kind := WalletWithdrawalEngine.status_kind(status)
	var label := status.strip_edges()
	if label.is_empty():
		label = WalletWithdrawalEngine.STATUS_PENDING
	var fg := UiKit.WARN_INK
	var bg := UiKit.WARN_BG
	if kind == "done":
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
	elif kind == "failed":
		fg = UiKit.ACCENT
		bg = UiKit.ACCENT_SOFT
	var badge := UiKit.badge(label, fg, bg)
	var inner := badge.get_child(0)
	if inner is Label:
		(inner as Label).add_theme_font_size_override("font_size", 7)
	return badge


static func open_detail(app: Control, entry: Dictionary) -> void:
	var deposit := WalletWithdrawalEngine.is_deposit(entry)
	var sheet: Dictionary = app.open_sheet("Chi tiết giao dịch", 480.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(WalletWithdrawalEngine.type_label(entry), 15, UiKit.INK, true))
	box.add_child(UiKit.label(WalletWithdrawalEngine.amount_summary(entry), 20, UiKit.OK if deposit else UiKit.ACCENT, true))
	box.add_child(_status_badge(str(entry.get("status", ""))))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	if deposit:
		box.add_child(_detail_row("Pi đã nạp", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.deposited_pi(entry))))
		box.add_child(_detail_row("INK nhận được", "%s INK" % UiKit.token(absf(float(entry.get("change", 0.0))))))
		box.add_child(_detail_row("Tỷ giá", "100 INK = 1 Pi"))
	else:
		var ink := WalletWithdrawalEngine.withdrawn_ink(entry)
		var ink_text := "—"
		if ink > 0.0:
			ink_text = "%s INK" % UiKit.token(ink)
		box.add_child(_detail_row("INK khả dụng đã rút", ink_text))
		box.add_child(_detail_row("Pi quy đổi", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_gross_pi(entry))))
		box.add_child(_detail_row("Phí rút", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_fee_pi(entry))))
		box.add_child(_detail_row("Pi thực nhận", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_net_pi(entry))))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_detail_row("Thời gian", str(entry.get("at", ""))))
	box.add_child(_detail_row("Mã giao dịch", str(entry.get("id", ""))))
	if not deposit:
		box.add_child(UiKit.label("Ví Pi nhận", 9, UiKit.MUTED))
		var address := str(entry.get("destination", WalletTypes.PI_WALLET_ADDRESS))
		box.add_child(UiKit.wrap(address, 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(str(entry.get("detail", "")), 9, UiKit.INK_2))
	var kind := WalletWithdrawalEngine.status_kind(str(entry.get("status", "")))
	if kind == "pending":
		box.add_child(UiKit.wrap("INK đã được trừ khỏi số dư khả dụng và đang chờ cổng Pi xử lý.", 8, UiKit.WARN_INK))
	elif kind == "failed":
		box.add_child(UiKit.wrap("Giao dịch thất bại; INK đã được hoàn đủ về số dư khả dụng, không phát sinh INK mới.", 8, UiKit.OK))


static func _detail_row(title: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := UiKit.label(title, 9, UiKit.MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := UiKit.label(value, 9, UiKit.INK)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	return row
