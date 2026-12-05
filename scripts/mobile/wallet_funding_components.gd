class_name WalletFundingComponents
extends RefCounted

## Phần "Số dư khóa" của thẻ Tổng tài sản và sheet "Chi tiết số dư khóa".
# Chỉ đọc dữ liệu từ WalletState / WalletVaultState; không tạo INK.

const CARD_TINT := Color(1, 1, 1, 0.05)
const CARD_LINE := Color(1, 1, 1, 0.1)
const DARK_MUTED := Color(0.9, 0.88, 0.81, 0.55)
const LOCK_TINT := Color("#e9b982")


## Phần 3 của thẻ Tổng tài sản: tổng số dư bị khóa + nút mở sheet chi tiết.
static func locked_summary(app: Control, hidden: bool = false) -> Control:
	var summary: Dictionary = app.wallet_vault.totals()
	var ink := float(summary.get("locked_total", 0.0))
	var rows: Array = app.wallet_vault.locked_details()
	var panel := UiKit.panel(CARD_TINT, 12, CARD_LINE, 1, Vector4(11, 10, 11, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.tracked("SỐ DƯ BỊ KHÓA · KHÔNG THỂ RÚT", 7, DARK_MUTED, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	var more := UiKit.cream_button("Xem chi tiết", 8)
	more.custom_minimum_size = Vector2(0, 28)
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.pressed.connect(func() -> void: open_locked_details(app))
	head.add_child(more)
	col.add_child(head)
	col.add_child(UiKit.wrap(_ink_text(ink, hidden), 18, LOCK_TINT, true))
	var caption := AppLanguage.t("Không có khoản nào đang khóa.") if rows.is_empty() else AppLanguage.tf("%d khoản đang khóa · chạm Xem chi tiết để xem từng khoản.", [rows.size()])
	col.add_child(UiKit.wrap(caption, 7, DARK_MUTED))
	var pending_ink := wallet_pending_refund_total(app)
	if pending_ink > 0.0:
		col.add_child(UiKit.wrap(AppLanguage.tf("Chờ đối soát bổ sung: %s INK hoàn tiền mở khóa sẽ tự trả tiếp khi thu hồi được.", [UiKit.token(pending_ink)]), 7, UiKit.WARN_INK))
	return panel


static func wallet_pending_refund_total(app: Control) -> float:
	var wallet: Variant = app.wallet_vault.wallet
	if wallet == null or not wallet.has_method("pending_reader_refund_total"):
		return 0.0
	return float(wallet.call("pending_reader_refund_total"))


## Khối "Chờ đối soát bổ sung": các khoản hoàn tiền mở khóa chưa đủ quỹ phạt.
static func pending_refund_block(app: Control) -> Control:
	var wallet: Variant = app.wallet_vault.wallet
	if wallet == null or not wallet.has_method("pending_reader_refund_rows"):
		return null
	var rows: Array = wallet.call("pending_reader_refund_rows")
	if rows.is_empty():
		return null
	var total_ink := 0.0
	for row in rows:
		total_ink += float(row.get("pending_ink", 0.0))
	var panel := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(12, 11, 12, 11))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.tracked("CHỜ ĐỐI SOÁT BỔ SUNG", 7, UiKit.WARN_INK, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	var total_value := UiKit.label("%s INK" % UiKit.token(snappedf(total_ink, 0.01)), 11, UiKit.WARN_INK, true)
	total_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	total_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(total_value)
	col.add_child(head)
	for row in rows:
		var label := "%s · %s — còn %s INK" % [
			str(row.get("chapter_label", "Chương")),
			str(row.get("story_title", "Tác phẩm")),
			UiKit.token(float(row.get("pending_ink", 0.0)))
		]
		col.add_child(UiKit.wrap(label, 8, UiKit.INK_2))
	col.add_child(UiKit.wrap(AppLanguage.t("Khoản này không bị in thêm INK: hệ thống tự trả tiếp từ đúng quỹ thu hồi được, theo thứ tự số dư vi phạm → doanh thu khóa 90 ngày → nợ đối soát."), 7, UiKit.MUTED))
	return panel


## Sheet liệt kê từng khoản đang khóa; tổng luôn khớp số dư khóa trên thẻ.
static func open_locked_details(app: Control) -> void:
	var state: WalletVaultState = app.wallet_vault
	var rows: Array = state.locked_details()
	var total_ink := state.locked_total_exact()
	var sheet: Dictionary = app.open_sheet("Chi tiết số dư bị khóa", 640.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.wrap(AppLanguage.tf("Tổng số dư bị khóa: %s INK. Đây là các khoản đang bị giữ, không thể rút; từng dòng dưới đây cộng lại khớp đúng tổng này.", [UiKit.token(total_ink)]), 10, UiKit.INK_2))
	for raw in rows:
		box.add_child(_lock_card(raw, state.now()))
	var pending_block := pending_refund_block(app)
	if pending_block != null:
		box.add_child(pending_block)
	if rows.is_empty():
		var empty := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
		empty.add_child(UiKit.wrap("Không có khoản nào đang khóa. Toàn bộ INK của bạn đang ở số dư khả dụng.", 9, UiKit.MUTED))
		box.add_child(empty)
	var footer: VBoxContainer = sheet["footer"]
	footer.add_child(UiKit.vline(1, UiKit.LINE))
	var total_panel := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(12, 10, 12, 10))
	var total_col := VBoxContainer.new()
	total_col.add_theme_constant_override("separation", 4)
	total_panel.add_child(total_col)
	var total_head := HBoxContainer.new()
	var total_title := UiKit.wrap("Tổng số dư bị khóa", 10, UiKit.WARN_INK, true)
	total_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_head.add_child(total_title)
	total_col.add_child(total_head)
	total_col.add_child(UiKit.wrap("%s INK" % UiKit.token(total_ink), 16, UiKit.WARN_INK, true))
	footer.add_child(total_panel)
	var close := UiKit.ghost_button("Đóng", 10)
	close.custom_minimum_size = Vector2(0, 38)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


static func _lock_card(row: Dictionary, now: int) -> Control:
	var ink := float(row.get("ink", 0.0))
	var key := str(row.get("key", ""))
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.wrap(str(row.get("label", "Khoản khóa")), 11, UiKit.INK, true)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	if not key.is_empty():
		head.add_child(UI.status_pill(key.to_upper(), "neutral", 6))
	head.add_child(UiKit.label("%s INK" % UiKit.token(ink), 12, UiKit.GOLD, true))
	col.add_child(head)
	col.add_child(UiKit.wrap(str(row.get("reason", "")), 8, UiKit.INK_2))
	var unlock_items: Array = row.get("unlock_items", [])
	var listed_ink := 0.0
	for raw in unlock_items:
		var item: Dictionary = raw
		listed_ink += maxf(0.0, float(item.get("amount_ink", 0.0)))
	if listed_ink > ink + 0.005:
		unlock_items = []
		listed_ink = 0.0
	for raw in unlock_items:
		var item: Dictionary = raw
		_unlock_detail_into(col, item, now)
	var remainder := maxf(0.0, ink - listed_ink)
	if unlock_items.is_empty() or remainder > 0.005:
		var detail := {
			"label": "Khoản còn lại trong nhóm" if not unlock_items.is_empty() else "",
			"amount_ink": remainder if not unlock_items.is_empty() else ink,
			"since": 0 if not unlock_items.is_empty() else int(row.get("since", 0)),
			"unlock_at": 0 if not unlock_items.is_empty() else int(row.get("unlock_at", 0)),
			"unlock": str(row.get("unlock", ""))
		}
		_unlock_detail_into(col, detail, now)
	var sources: Array = row.get("sources", [])
	if unlock_items.is_empty() and not sources.is_empty():
		var source_text := ""
		for raw in sources:
			source_text = str(raw) if source_text.is_empty() else source_text + " · " + str(raw)
		col.add_child(UiKit.wrap("Nguồn: %s" % source_text, 8, UiKit.MUTED))
	return card


static func _unlock_detail_into(parent: VBoxContainer, item: Dictionary, now: int) -> void:
	var label := str(item.get("label", "")).strip_edges()
	var amount := maxf(0.0, float(item.get("amount_ink", 0.0)))
	var line := label
	if amount > 0.0:
		line = "%s%s" % [label + " · " if not label.is_empty() else "", "%s INK" % UiKit.token(amount)]
	if not line.is_empty():
		parent.add_child(UiKit.wrap(line, 8, UiKit.MUTED, true))
	var since := int(item.get("since", 0))
	if since > 0:
		parent.add_child(UiKit.wrap("Bắt đầu khóa: %s" % WalletVaultEngine.date_time_label(since), 8, UiKit.MUTED))
	var unlock_at := int(item.get("unlock_at", 0))
	if unlock_at > 0:
		parent.add_child(UiKit.wrap(
			"Mốc dự kiến mở khóa: %s · %s" % [WalletVaultEngine.date_time_label(unlock_at), WalletVaultEngine.remaining_time_label(unlock_at, now)],
			8,
			UiKit.MUTED
		))
	else:
		parent.add_child(UiKit.wrap("Thời điểm mở khóa chưa cố định; phụ thuộc vào điều kiện xử lý của khoản này.", 8, UiKit.MUTED))
	var condition := str(item.get("unlock", "")).strip_edges()
	if not condition.is_empty():
		parent.add_child(UiKit.wrap("Điều kiện: %s" % condition, 8, UiKit.MUTED))


static func _ink_text(ink: float, hidden: bool) -> String:
	return "•••• INK" if hidden else "%s INK" % UiKit.token(ink)
