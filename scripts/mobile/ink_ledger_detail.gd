class_name InkLedgerDetail
extends RefCounted

# Bottom sheet "Xem chi tiết" của một biến động INK.
# Chỉ đọc bản ghi từ WalletVaultState; không thay đổi số dư hay tạo INK.


static func open(app: Control, entry: Dictionary) -> void:
	var now := int(Time.get_unix_time_from_system())
	if app.wallet_vault != null:
		now = int(app.wallet_vault.now())
	var sheet: Dictionary = app.open_sheet("Chi tiết biến động INK", 700.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap(InkLedgerEngine.label_text(entry), 15, UiKit.INK, true))
	var badges := UiKit.flow(6)
	badges.add_child(source_badge(entry))
	badges.add_child(status_badge(entry))
	box.add_child(badges)
	box.add_child(UiKit.label(InkLedgerEngine.amount_text(entry), 24, amount_color(entry), true))
	box.add_child(UiKit.wrap(status_explanation(entry), 10, UiKit.INK_2))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_row("Mã giao dịch", str(entry.get("id", "—"))))
	box.add_child(_row("Nguồn biến động", AppLanguage.t(InkLedgerEngine.source_label(entry))))
	box.add_child(_row("Loại giao dịch", InkLedgerEngine.type_label(entry)))
	box.add_child(_row("Trạng thái", AppLanguage.t(InkLedgerEngine.status_label(entry, now))))
	box.add_child(_row("Thời điểm ghi nhận", str(entry.get("at", "—"))))
	var deadline := InkLedgerEngine.deadline_info(entry, now)
	if bool(deadline.get("has", false)):
		box.add_child(_row("Mốc thời hạn", str(deadline.get("label", ""))))
	_add_related_rows(box, entry)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_row("Vùng số dư bị tác động", InkLedgerEngine.balance_area_text(entry)))
	box.add_child(_row("Tác động lên Số dư khả dụng", InkLedgerEngine.impact_text(float(InkLedgerEngine.impact(entry).get("available", 0.0)))))
	box.add_child(_row("Tác động lên Số dư bị khóa", InkLedgerEngine.impact_text(float(InkLedgerEngine.impact(entry).get("locked", 0.0)))))
	box.add_child(_row("Biến động ròng của bút toán", InkLedgerEngine.summary_text([entry])))
	if InkLedgerEngine.has_money_movement(entry):
		box.add_child(_row("Quy đổi tham chiếu", "%s · %s ≈ %s" % [InkLedgerEngine.RATE_NOTE, InkLedgerEngine.amount_text(entry), InkLedgerEngine.pi_label(entry)]))
	else:
		box.add_child(_row("Quy đổi tham chiếu", "%s · %s" % [InkLedgerEngine.RATE_NOTE, InkLedgerEngine.impact_text(0.0)]))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Cách tính & vai trò bút toán", 10, UiKit.INK, true))
	for line in InkLedgerEngine.breakdown_lines(entry):
		var row: Dictionary = line
		box.add_child(_row(str(row.get("title", "")), str(row.get("value", ""))))
	box.add_child(UiKit.wrap(InkLedgerEngine.detail_text(entry), 10, UiKit.INK_2))
	box.add_child(UiKit.wrap("Mọi khoản khóa, hoàn và chia thưởng đều lấy từ INK thật đã có; hệ thống không in thêm INK ảo ở bất kỳ bước nào.", 10, UiKit.MUTED))
	var ack := UiKit.button("Đã rõ", true, 11)
	ack.custom_minimum_size = Vector2(0, 44)
	ack.pressed.connect(func() -> void: app._close_sheets())
	sheet["footer"].add_child(ack)


static func status_explanation(entry: Dictionary) -> String:
	if bool(entry.get("event_only", false)):
		return "Dòng này chỉ ghi nhận mốc xử lý, không cộng hay trừ số dư INK của bạn."
	if bool(entry.get("external", false)):
		return "Khoản này đi vào ví độc giả hoặc quỹ đối soát, không vào số dư của bạn."
	var key := InkLedgerEngine.status_key(entry)
	if key == InkLedgerTypes.STATUS_AVAILABLE:
		return "Khoản này đã nằm trong Số dư khả dụng và dùng được ngay."
	if key == InkLedgerTypes.STATUS_LOCKED90:
		return "Khoản này đang bị khóa 90 ngày để rà soát chất lượng hoặc ký quỹ; chưa dùng được."
	if key == InkLedgerTypes.STATUS_PENDING:
		return "Đang chờ đối soát bổ sung: phiên chưa chốt hoặc cần thêm phiếu trước khi kết luận."
	if key == InkLedgerTypes.STATUS_REFUNDED_VIOLATION:
		return "Đã hoàn trả vì tác phẩm/bản dịch bị chốt vi phạm; hoàn đúng số INK đã trả."
	if key == InkLedgerTypes.STATUS_CLAWED:
		return "Đã thu hồi khỏi ví hoặc quỹ theo kết luận vi phạm; không in thêm INK."
	if key == InkLedgerTypes.STATUS_STAKE:
		return "Đang stake; hoàn 100% gốc khi đáo hạn, không lãi và không INK thưởng."
	return "Bút toán đã hoàn tất và không còn thay đổi."


static func _add_related_rows(box: VBoxContainer, entry: Dictionary) -> void:
	var story := str(entry.get("story", ""))
	if not story.is_empty():
		box.add_child(_row("Tác phẩm liên quan", story))
	var chapter := str(entry.get("chapter_label", ""))
	if not chapter.is_empty():
		box.add_child(_row("Chương / bản dịch", chapter))
	var language := str(entry.get("language", ""))
	if not language.is_empty():
		box.add_child(_row("Ngôn ngữ bản dịch", language))
	var reason := str(entry.get("reason", ""))
	if not reason.is_empty():
		box.add_child(_row("Nội dung tố cáo", reason))
	var type := str(entry.get("type", ""))
	if type == WalletTypes.TYPE_PI_DEPOSIT:
		box.add_child(_row("Pi đã nạp", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.deposited_pi(entry))))
	elif WalletWithdrawalEngine.is_withdrawal(entry):
		box.add_child(_row("Lệnh rút Pi", "%s INK" % UiKit.token(WalletWithdrawalEngine.withdrawn_ink(entry))))
		box.add_child(_row("Pi quy đổi · 100 INK = 1 Pi", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_gross_pi(entry))))
		box.add_child(_row("Phí rút", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_fee_pi(entry))))
		box.add_child(_row("Pi thực nhận", "%s Pi" % WalletWithdrawalEngine.pi_text(WalletWithdrawalEngine.withdrawn_net_pi(entry))))
		box.add_child(UiKit.label("Ví Pi nhận", 10, UiKit.MUTED))
		var destination := str(entry.get("destination", WalletTypes.PI_WALLET_ADDRESS)).strip_edges()
		if destination.is_empty():
			box.add_child(UiKit.wrap("Không ghi nhận địa chỉ ví", 10, UiKit.MUTED))
		else:
			box.add_child(UiKit.wrap(destination, 10, UiKit.INK_2))
	var codes: Array = entry.get("anon_codes", [])
	if not codes.is_empty():
		box.add_child(_row("Phiếu ẩn danh", ", ".join(PackedStringArray(codes.slice(0, 3)))))


static func source_badge(entry: Dictionary) -> Control:
	var key := InkLedgerEngine.source_key(entry)
	var tint := UiKit.ACCENT
	if key == InkLedgerTypes.FILTER_TIP_TRANSFER:
		tint = UiKit.PINE
	elif key == InkLedgerTypes.FILTER_UNLOCK_INVITE:
		tint = UiKit.GOLD
	elif key == InkLedgerTypes.FILTER_ESCROW_REVIEW:
		tint = UiKit.OK
	elif key == InkLedgerTypes.FILTER_STAKE_LOCK:
		tint = UiKit.WARN_INK
	return UiKit.badge(AppLanguage.t(InkLedgerEngine.source_label(entry)), tint, _soft(tint))


static func status_badge(entry: Dictionary) -> Control:
	var tone := InkLedgerEngine.status_tone(entry)
	var fg := UiKit.MUTED
	var bg := UiKit.PAPER_DEEP
	if tone == "ok":
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
	elif tone == "warn":
		fg = UiKit.WARN_INK
		bg = UiKit.WARN_BG
	elif tone == "pending":
		fg = UiKit.ACCENT
		bg = UiKit.ACCENT_SOFT
	elif tone == "gold":
		fg = UiKit.GOLD
		bg = Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.14)
	var badge := UiKit.badge(AppLanguage.t(InkLedgerEngine.status_label(entry)), fg, bg)
	var inner := badge.get_child(0)
	if inner is Label:
		(inner as Label).add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	return badge


static func amount_color(entry: Dictionary) -> Color:
	var tone := InkLedgerEngine.amount_tone(entry)
	if tone == "in":
		return UiKit.OK
	if tone == "out":
		return UiKit.ACCENT
	return UiKit.WARN_INK


static func _row(title: String, value: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(UiKit.label(title, 10, UiKit.MUTED))
	col.add_child(UiKit.wrap(value, 11, UiKit.INK))
	return col


static func _soft(tint: Color) -> Color:
	return Color(tint.r, tint.g, tint.b, 0.12)
