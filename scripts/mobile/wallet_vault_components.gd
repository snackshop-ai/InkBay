class_name WalletVaultComponents
extends RefCounted

# Các khối giao diện của Ví Pi & INK. Tất cả đều đọc/ghi qua WalletVaultState;
# không khối nào tự tạo INK, chỉ hiển thị và gọi hành động của state.

const STORY_CHOICES := ["Học Viện Bóng Đêm", "Kẻ Săn Ký Ức", "Bản Đồ Những Ngày Đã Mất"]


# ---------------------------------------------------------------- thẻ tổng quan

static func hero_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var summary := state.totals()
	var card := UiKit.panel(UiKit.PINE, 20, Color("#475a4f"), 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.tracked("TỔNG TÀI SẢN · 100 INK = 1 PI", 8, UiKit.GOLD_BRIGHT, 2))
	var top_gap := Control.new()
	top_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_gap)
	top.add_child(UiKit.label("● Đồng bộ", 8, UiKit.OK_SOFT))
	col.add_child(top)

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 6)
	main_row.add_child(UiKit.label("◈", 22, UiKit.GOLD_BRIGHT))
	main_row.add_child(UiKit.label(UiKit.token(float(summary.get("available", 0.0))), 33, UiKit.CREAM, true))
	main_row.add_child(UiKit.label("INK", 10, UiKit.GOLD_BRIGHT))
	var main_gap := Control.new()
	main_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(main_gap)
	var pi_col := VBoxContainer.new()
	pi_col.add_theme_constant_override("separation", 0)
	pi_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pi_label := UiKit.label("≈ %s Pi" % UiKit.token(float(summary.get("available_pi", 0.0))), 13, UiKit.GOLD_BRIGHT, true)
	pi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pi_col.add_child(pi_label)
	var pi_note := UiKit.label("khả dụng", 7, Color(0.9, 0.88, 0.81, 0.6))
	pi_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pi_col.add_child(pi_note)
	main_row.add_child(pi_col)
	col.add_child(main_row)
	col.add_child(UiKit.label("Số dư dùng ngay · chưa gồm các khoản khóa và ký quỹ bên dưới.", 8, Color(0.9, 0.88, 0.81, 0.7)))

	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.13)))
	col.add_child(_hero_stat("Đang khóa / ký quỹ / stake", float(summary.get("locked_total", 0.0)), float(summary.get("locked_pi", 0.0)), UiKit.WARN_INK))
	col.add_child(_hero_stat("Tổng tài sản quy đổi", float(summary.get("total_assets", 0.0)), float(summary.get("total_pi", 0.0)), UiKit.GOLD_BRIGHT))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.add_child(_hero_action("↔", "Quy đổi", "Pi ↔ INK", func() -> void:
		if app.current_view != null and app.current_view.has_method("scroll_to_swap"):
			app.current_view.call("scroll_to_swap")
	))
	grid.add_child(_hero_action("♥", "Gửi Tip", "Cộng ngay", func() -> void: open_tip_sheet(app)))
	grid.add_child(_hero_action("↑", "Stake INK", "Hoàn 100% gốc", func() -> void: open_stake_sheet(app)))
	grid.add_child(_hero_action("＋", "Nạp / Cọc", "Xem khoản khóa", func() -> void: open_deposit_sheet(app)))
	col.add_child(grid)

	var withdraw := UiKit.cream_button("↗  Rút Pi về ví của tôi", 9)
	withdraw.custom_minimum_size = Vector2(0, 34)
	withdraw.pressed.connect(func() -> void: app.call("open_wallet_pi_withdrawal"))
	col.add_child(withdraw)
	return card


static func _hero_stat(title: String, ink: float, pi: float, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(title, 8, Color(0.9, 0.88, 0.81, 0.72))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value := UiKit.label("%s INK · %s Pi" % [UiKit.token(ink), UiKit.token(pi)], 9, tint)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return row


static func _hero_action(glyph: String, title: String, note: String, callback: Callable) -> Control:
	var panel := UiKit.panel(Color(1, 1, 1, 0.05), 11, Color(1, 1, 1, 0.1), 1, Vector4(9, 7, 9, 7))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var mark := UiKit.label(glyph, 12, UiKit.GOLD_BRIGHT)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	text.add_child(UiKit.label(title, 9, UiKit.CREAM))
	text.add_child(UiKit.label(note, 7, Color(0.9, 0.88, 0.81, 0.62)))
	row.add_child(text)
	MobileUi.ignore_mouse(row)
	MobileUi.press(panel, callback)
	return panel


static func role_banner(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var reason := state.role_lock_reason()
	if reason.is_empty():
		return Control.new()
	var panel := UiKit.panel(UiKit.WARN_BG, 14, UiKit.WARN_LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.badge("KHÓA KIỂM DUYỆT", UiKit.WARN_INK, Color("#f0dcb6")))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UiKit.label("Xung đột lợi ích", 8, UiKit.WARN_INK))
	col.add_child(head)
	col.add_child(UiKit.wrap(reason, 9, UiKit.INK_2))
	col.add_child(UiKit.wrap("Dòng tiền trong ví vẫn hoạt động bình thường: mở khóa bản dịch, hoàn cọc, chia quỹ.", 8, UiKit.MUTED))
	return panel


# ---------------------------------------------------------------- nhóm dòng tiền

static func buckets_section(app: Control) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	var banner := role_banner(app)
	if banner.get_child_count() > 0:
		col.add_child(banner)
	col.add_child(tip_card(app))
	col.add_child(translation_card(app))
	col.add_child(story_card(app))
	col.add_child(report_card(app))
	col.add_child(appeal_card(app))
	col.add_child(stake_card(app))
	return col


static func tip_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Tip trực tiếp", "DÙNG NGAY", UiKit.OK))
	var total := state.tip_total()
	col.add_child(_money_line(total, UiKit.OK))
	col.add_child(UiKit.wrap("Tip được cộng thẳng vào số dư khả dụng, không bị khóa 90 ngày và không phát sinh INK thưởng.", 8, UiKit.MUTED))
	var open := UiKit.ghost_button("Nhận Tip thử", 8)
	open.pressed.connect(func() -> void: open_tip_sheet(app))
	col.add_child(open)
	return parts[0]


static func translation_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Doanh thu mở khóa bản dịch", "KHÓA 90 NGÀY", UiKit.ACCENT))
	col.add_child(UiKit.wrap("Doanh thu bản dịch bị khóa 90 ngày để rà soát tố cáo. Hết hạn sạch vi phạm mới chuyển sang khả dụng; nếu bị kết luận VI PHẠM, áp dụng Phương án A: hoàn INK cho độc giả đã trả tiền mở khóa.", 8, UiKit.MUTED))
	if state.translation.is_empty():
		col.add_child(UiKit.label("Chưa có khoản doanh thu bản dịch nào.", 9, UiKit.MUTED))
		return parts[0]
	var first := true
	for entry in state.translation:
		var item: Dictionary = entry
		if not first:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		first = false
		col.add_child(_translation_row(app, state, item))
	return parts[0]


static func _translation_row(app: Control, state: WalletVaultState, entry: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var status := str(entry.get("status", WalletVaultTypes.TX_LOCKED))
	var amount := float(entry.get("amount_ink", 0.0))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(entry.get("story_title", "Tác phẩm")), 9, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	head.add_child(UiKit.badge(WalletVaultTypes.status_label(status), _status_color(status), _status_bg(status)))
	col.add_child(head)
	col.add_child(UiKit.wrap(str(entry.get("chapter_label", "")) + " · " + WalletVaultEngine.ink_pi_label(amount), 8, UiKit.MUTED))
	if status == WalletVaultTypes.TX_LOCKED:
		var remaining := state.translation_remaining(entry)
		var ratio := state.translation_ratio(entry)
		col.add_child(_bar(ratio, 1.0, UiKit.ACCENT))
		var note := "Đang khóa · còn %d ngày" % remaining if remaining > 0 else "Đã đủ 90 ngày · sẵn sàng mở khóa"
		col.add_child(UiKit.wrap("%s · ngày mở khóa %s" % [note, WalletVaultEngine.date_label(WalletVaultEngine.translation_unlock_at(int(entry.get("earned_at", state.now()))))], 7, UiKit.MUTED))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		var unlock := UiKit.ghost_button("Mở khóa", 8)
		unlock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		unlock.disabled = remaining > 0
		unlock.add_theme_stylebox_override("disabled", UiKit.box(Color(0, 0, 0, 0), 8))
		unlock.add_theme_color_override("font_disabled_color", UiKit.MUTED)
		var id := str(entry.get("id", ""))
		unlock.pressed.connect(func() -> void: _after(app, state.release_translation(id)))
		actions.add_child(unlock)
		var violate := UiKit.ghost_button("Chốt VI PHẠM", 8)
		violate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		violate.add_theme_color_override("font_color", UiKit.WARN_INK)
		violate.pressed.connect(func() -> void: open_translation_violation_sheet(app, id))
		actions.add_child(violate)
		col.add_child(actions)
	elif status == WalletVaultTypes.TX_CLAWED:
		var plan: Dictionary = entry.get("option_a", {})
		col.add_child(UiKit.wrap("Phương án A · đã hoàn %s cho %d độc giả" % [WalletVaultEngine.ink_pi_label(float(plan.get("refund_total_ink", 0.0))), plan.get("rows", []).size()], 8, UiKit.WARN_INK))
	else:
		col.add_child(UiKit.label("Đã chuyển vào số dư khả dụng · không khóa thêm.", 8, UiKit.OK))
	return col


static func story_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Ký quỹ tác phẩm", "1.000 INK · 90 NGÀY", UiKit.GOLD))
	col.add_child(UiKit.wrap("Mỗi truyện đăng mới khóa 1.000 INK (= 10 Pi) trong 90 ngày. Sạch vi phạm thì hoàn đủ; bị kết luận VI PHẠM thì tịch thu để chia 20% / 80%.", 8, UiKit.MUTED))
	var escrows := state.story_escrows()
	if escrows.is_empty():
		col.add_child(UiKit.label("Chưa có tác phẩm nào đang ký quỹ.", 9, UiKit.MUTED))
		return parts[0]
	var first := true
	for escrow in escrows:
		var item: Dictionary = escrow
		if not first:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		first = false
		col.add_child(_story_row(app, state, item))
	return parts[0]


static func _story_row(app: Control, state: WalletVaultState, escrow: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var status := str(escrow.get("status", AuthorPublishTypes.STATUS_SAFE))
	var amount := float(escrow.get("deposit_ink", WalletVaultTypes.STORY_DEPOSIT_INK))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(escrow.get("title", "Tác phẩm")), 9, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	head.add_child(UiKit.badge(AuthorPublishTypes.short_status_label(status), _story_color(status), _story_bg(status)))
	col.add_child(head)
	col.add_child(UiKit.label("Ký quỹ %s" % WalletVaultEngine.ink_pi_label(amount), 8, UiKit.MUTED))
	var started := int(escrow.get("started_at", state.now()))
	var due := int(escrow.get("refund_due_at", started + WalletVaultTypes.STORY_DEPOSIT_DAYS * 86400))
	var ratio := WalletVaultEngine.progress(started, due, state.now())
	col.add_child(_bar(ratio, 1.0, UiKit.GOLD))
	var remaining := WalletVaultEngine.days_left(due, state.now())
	var note := "Đủ 90 ngày · có thể hoàn ký quỹ" if remaining <= 0 else "Còn %d ngày · mở khóa %s" % [remaining, WalletVaultEngine.date_label(due)]
	col.add_child(UiKit.label(note, 7, UiKit.MUTED))
	if status == AuthorPublishTypes.STATUS_SAFE and remaining <= 0:
		var refund := UiKit.ghost_button("Hoàn 1.000 INK về khả dụng", 8)
		var story_id := str(escrow.get("story_id", ""))
		refund.pressed.connect(func() -> void: _after(app, state.release_story_escrow(story_id)))
		col.add_child(refund)
	return col


static func report_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Cọc tố cáo", "20 INK · 30 NGÀY", UiKit.WARN_INK))
	col.add_child(UiKit.wrap("Mỗi độc giả cọc 20 INK cho một lượt tố cáo. Đủ 5 độc giả khác nhau trong 30 ngày thì mở phễu Trung tâm Tố cáo; quá hạn mà chưa đủ thì hoàn 100% cọc.", 8, UiKit.MUTED))
	if state.reports.is_empty():
		col.add_child(UiKit.label("Không có vụ tố cáo nào trong cửa sổ gom.", 9, UiKit.MUTED))
		return parts[0]
	var first := true
	for window in state.reports:
		var item: Dictionary = window
		if not first:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		first = false
		col.add_child(_report_row(app, state, item))
	return parts[0]


static func _report_row(app: Control, state: WalletVaultState, window: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var status := state.report_state(window)
	var readers: Array = window.get("readers", [])
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(window.get("story_title", "Tác phẩm")), 9, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	head.add_child(UiKit.badge(WalletVaultTypes.status_label(status), _report_color(status), _report_bg(status)))
	col.add_child(head)
	col.add_child(UiKit.wrap("Nhóm lỗi: %s · cọc %s" % [str(window.get("reason", "")), WalletVaultEngine.ink_pi_label(float(window.get("deposit_ink", WalletVaultTypes.REPORT_DEPOSIT_INK)))], 8, UiKit.MUTED))
	var count := readers.size()
	col.add_child(_bar(float(count), float(WalletVaultTypes.REPORT_MIN_READERS), UiKit.ACCENT))
	var note := "%d/%d độc giả trong 30 ngày · còn %d ngày" % [count, WalletVaultTypes.REPORT_MIN_READERS, WalletVaultEngine.report_remaining_days(window, state.now())]
	if status == WalletVaultTypes.REPORT_OPEN:
		note = "Đủ 5/5 độc giả · hồ sơ đã lên Trung tâm Tố cáo, mở phễu 48 giờ"
	elif status == WalletVaultTypes.REPORT_EXPIRED:
		note = "Quá 30 ngày · đã hoàn 100% cọc 20 INK"
	col.add_child(UiKit.wrap(note, 7, UiKit.MUTED))
	if status == WalletVaultTypes.REPORT_COLLECTING:
		var add := UiKit.ghost_button("+1 độc giả tố cáo", 8)
		var id := str(window.get("id", ""))
		add.pressed.connect(func() -> void: _after(app, state.add_report_reader(id)))
		col.add_child(add)
	return col


static func appeal_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Cọc khiếu nại của tác giả", "100 INK", UiKit.ACCENT))
	var appeal: Dictionary = state.appeal
	if appeal.is_empty():
		col.add_child(UiKit.wrap("Chưa có hồ sơ khiếu nại. Khi vòng Cấp 1 đạt >= 90% đồng thuận, tác giả nhận hồ sơ chi tiết và có thể đặt cọc 100 INK để xét lại.", 8, UiKit.MUTED))
	else:
		var status := str(appeal.get("status", WalletVaultTypes.APPEAL_PENDING))
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var title := UiKit.label(str(appeal.get("story_title", "Tác phẩm")), 9, UiKit.INK)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		head.add_child(title)
		head.add_child(UiKit.badge(WalletVaultTypes.status_label(status), _appeal_color(status), _appeal_bg(status)))
		col.add_child(head)
		col.add_child(UiKit.wrap("Đồng thuận vòng 1: %d%% · tuyến xét lại: %s" % [roundi(float(appeal.get("consensus_permille", 0)) / 10.0), str(appeal.get("route", ""))], 8, UiKit.MUTED))
		col.add_child(UiKit.wrap("Cọc %s · ký quỹ tác phẩm %s" % [WalletVaultEngine.ink_pi_label(float(appeal.get("deposit_ink", WalletVaultTypes.APPEAL_DEPOSIT_INK))), WalletVaultEngine.ink_pi_label(float(appeal.get("story_deposit_ink", WalletVaultTypes.STORY_DEPOSIT_INK)))], 8, UiKit.MUTED))
		col.add_child(UiKit.wrap("Lý do: %s" % str(appeal.get("reason", "")), 8, UiKit.INK_2))
		col.add_child(UiKit.wrap("Bằng chứng: %s" % str(appeal.get("evidence", "")), 8, UiKit.MUTED))
		if status == WalletVaultTypes.APPEAL_PENDING:
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 6)
			var win := UiKit.ghost_button("Chấp nhận khiếu nại", 8)
			win.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			win.add_theme_color_override("font_color", UiKit.OK)
			win.pressed.connect(func() -> void: _after(app, state.resolve_appeal(true)))
			actions.add_child(win)
			var lose := UiKit.ghost_button("Bác khiếu nại · VI PHẠM", 8)
			lose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lose.add_theme_color_override("font_color", UiKit.WARN_INK)
			lose.pressed.connect(func() -> void: _after(app, state.resolve_appeal(false)))
			actions.add_child(lose)
			col.add_child(actions)
		elif status == WalletVaultTypes.APPEAL_WON:
			col.add_child(UiKit.wrap("Kết luận KHÔNG VI PHẠM · đã hoàn 100 INK, ký quỹ 1.000 INK giữ nguyên chu kỳ 90 ngày.", 8, UiKit.OK))
		else:
			col.add_child(UiKit.wrap("Kết luận VI PHẠM · tịch thu 1.100 INK và chia theo bảng bên dưới.", 8, UiKit.WARN_INK))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.label("Bảng chia quỹ 1.100 INK · 20% / 80%", 10, UiKit.INK, true))
	col.add_child(settlement_table(state.settlement_plan()))
	return parts[0]


static func settlement_table(plan: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	var total := float(plan.get("total_ink", 0.0))
	var reporter_pool := float(plan.get("reporter_pool_ink", 0.0))
	var moderator_pool := float(plan.get("moderator_pool_ink", 0.0))
	var summary := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var summary_col := VBoxContainer.new()
	summary_col.add_theme_constant_override("separation", 2)
	summary.add_child(summary_col)
	summary_col.add_child(UiKit.label("Tổng quỹ tịch thu · %s" % WalletVaultEngine.ink_pi_label(total), 9, UiKit.INK))
	summary_col.add_child(UiKit.wrap("20%% tố cáo đúng: %s  ·  80%% kiểm duyệt viên: %s" % [WalletVaultEngine.ink_pi_label(reporter_pool), WalletVaultEngine.ink_pi_label(moderator_pool)], 8, UiKit.MUTED))
	col.add_child(summary)

	col.add_child(_table_head("NGƯỜI TỐ CÁO ĐÚNG", "PHẦN CHIA", "HOÀN CỌC", "NHẬN"))
	for row in plan.get("reporter_rows", []):
		var item: Dictionary = row
		col.add_child(_table_row(str(item.get("name", "")), "+%s INK" % UiKit.token(float(item.get("share_ink", 0.0))), "+20 INK", "+%s INK" % UiKit.token(float(item.get("total_ink", 0.0))), UiKit.OK))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(_table_head("KIỂM DUYỆT VIÊN · MÃ ẨN DANH", "PHẦN CHIA", "HOÀN CỌC", "NHẬN"))
	for row in plan.get("moderator_rows", []):
		var item: Dictionary = row
		var code := "%s · %s%.2fx" % [str(item.get("anon_code", "")), "C" + str(item.get("tier", 1)), float(item.get("weight", 1.0))]
		col.add_child(_table_row(code, "+%s INK" % UiKit.token(float(item.get("share_ink", 0.0))), "+%s INK" % UiKit.token(float(item.get("stake_refund_ink", 0.0))), "+%s INK" % UiKit.token(float(item.get("total_ink", 0.0))), UiKit.ACCENT))
	col.add_child(UiKit.wrap("Tổng chia tố cáo %s · tổng chia kiểm duyệt %s · hoàn cọc tố cáo %s · hoàn cọc kiểm duyệt %s. Không có INK nào được in thêm." % [
		UiKit.token(float(plan.get("reporter_total_ink", 0.0))),
		UiKit.token(float(plan.get("moderator_total_ink", 0.0))),
		UiKit.token(float(plan.get("reporter_refund_total_ink", 0.0))),
		UiKit.token(float(plan.get("moderator_stake_refund_total_ink", 0.0)))
	], 7, UiKit.MUTED))
	return col


static func _table_head(first: String, second: String, third: String, fourth: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var a := UiKit.label(first, 6, UiKit.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	for text in [second, third, fourth]:
		var label := UiKit.label(str(text), 6, UiKit.MUTED)
		label.custom_minimum_size = Vector2(48, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	return row


static func _table_row(first: String, second: String, third: String, fourth: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var a := UiKit.label(first, 7, UiKit.INK_2)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.clip_text = true
	row.add_child(a)
	for text in [second, third]:
		var label := UiKit.label(str(text), 7, UiKit.MUTED)
		label.custom_minimum_size = Vector2(48, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	var last := UiKit.label(fourth, 7, tint)
	last.custom_minimum_size = Vector2(48, 0)
	last.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(last)
	return row


static func stake_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Stake INK", "HOÀN 100% GỐC", UiKit.OK))
	col.add_child(UiKit.wrap("Stake chỉ để ủng hộ tác phẩm hợp lệ, không có lãi và không tạo INK mới. Không thể tự stake truyện do chính bạn làm tác giả.", 8, UiKit.MUTED))
	var active := 0
	var first := true
	for position in state.stakes:
		var item: Dictionary = position
		if str(item.get("status", "")) != WalletVaultTypes.STAKE_ACTIVE:
			continue
		active += 1
		if not first:
			col.add_child(UiKit.vline(1, UiKit.LINE))
		first = false
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var title := UiKit.label(str(item.get("story_title", "Tác phẩm")), 9, UiKit.INK)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		head.add_child(title)
		head.add_child(UiKit.badge("ĐANG STAKE", UiKit.OK, UiKit.OK_SOFT))
		row.add_child(head)
		var ends_at := int(item.get("ends_at", state.now()))
		row.add_child(UiKit.wrap("%s · còn %d ngày · kết thúc %s" % [WalletVaultEngine.ink_pi_label(float(item.get("amount_ink", 0.0))), WalletVaultEngine.days_left(ends_at, state.now()), WalletVaultEngine.date_label(ends_at)], 8, UiKit.MUTED))
		var refund := UiKit.ghost_button("Rút & hoàn 100% gốc", 8)
		var id := str(item.get("id", ""))
		refund.pressed.connect(func() -> void: _after(app, state.refund_stake(id, true)))
		row.add_child(refund)
		col.add_child(row)
	if active == 0:
		col.add_child(UiKit.label("Không có vị thế stake đang mở.", 9, UiKit.MUTED))
	var open := UiKit.ghost_button("Stake thử 100 INK", 8)
	open.pressed.connect(func() -> void: open_stake_sheet(app))
	col.add_child(open)
	return parts[0]


# ---------------------------------------------------------------- sổ cái

static func ledger_row(entry: Dictionary, on_open: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var change := float(entry.get("change", 0.0))
	var negative := change < 0.0
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(28, 28)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG if negative else UiKit.OK_SOFT, 14, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var glyph := UiKit.label(_glyph(str(entry.get("type", ""))), 12, UiKit.WARN_INK if negative else UiKit.OK)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(glyph)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	var title := UiKit.label(str(entry.get("label", "Giao dịch")), 9, UiKit.INK_2)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	text.add_child(title)
	var meta := "%s · %s" % [str(entry.get("at", "")), str(entry.get("status", ""))]
	var codes: Array = entry.get("anon_codes", [])
	if not codes.is_empty():
		meta += " · " + ", ".join(PackedStringArray(codes.slice(0, 3)))
	text.add_child(UiKit.label(meta, 7, UiKit.MUTED))
	row.add_child(text)
	var ink_abs := absf(change)
	if ink_abs <= 0.0:
		ink_abs = float(entry.get("display_ink", 0.0))
	var amount := VBoxContainer.new()
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	amount.add_theme_constant_override("separation", 0)
	var prefix := ""
	if change > 0.0:
		prefix = "+"
	elif change < 0.0:
		prefix = "−"
	var amount_label := UiKit.label("%s%s INK" % [prefix, UiKit.token(ink_abs)], 9, UiKit.WARN_INK if negative else UiKit.OK)
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_child(amount_label)
	var pi_label := UiKit.label("≈ %s%s Pi" % [prefix, UiKit.token(WalletVaultEngine.to_pi(ink_abs))], 7, UiKit.MUTED)
	pi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_child(pi_label)
	row.add_child(amount)
	MobileUi.ignore_mouse(row)
	MobileUi.press(row, func() -> void: on_open.call(entry))
	return row


static func _glyph(type: String) -> String:
	match type:
		WalletVaultTypes.TYPE_TIP: return "♥"
		WalletVaultTypes.TYPE_TRANSLATION_LOCK, WalletVaultTypes.TYPE_TRANSLATION_RELEASE: return "▤"
		WalletVaultTypes.TYPE_TRANSLATION_CLAWBACK, WalletVaultTypes.TYPE_READER_REFUND: return "↺"
		WalletVaultTypes.TYPE_STORY_LOCK, WalletVaultTypes.TYPE_STORY_REFUND: return "⛨"
		WalletVaultTypes.TYPE_REPORT_LOCK, WalletVaultTypes.TYPE_REPORT_REFUND: return "!"
		WalletVaultTypes.TYPE_APPEAL_LOCK, WalletVaultTypes.TYPE_APPEAL_REFUND, WalletVaultTypes.TYPE_APPEAL_FORFEIT: return "§"
		WalletVaultTypes.TYPE_REPORTER_SHARE, WalletVaultTypes.TYPE_MODERATOR_SHARE: return "÷"
		WalletVaultTypes.TYPE_STAKE_LOCK, WalletVaultTypes.TYPE_STAKE_REFUND: return "↑"
		"AUTO_UNSTAKE_REFUND", "story_stake", "story_unstake_refund": return "↑"
	return "·"


# ---------------------------------------------------------------- bảng mô phỏng

static func simulator_card(app: Control) -> Control:
	var state: WalletVaultState = app.wallet_vault
	var parts := _card_body(UiKit.PAPER_2)
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Mô phỏng nhanh dòng tiền", "KIỂM THỬ", UiKit.ACCENT))
	col.add_child(UiKit.wrap("Mỗi nút chạy đúng logic thật của ví trên dữ liệu mẫu, rồi làm mới màn hình. Có thể đặt lại kịch bản bất cứ lúc nào.", 8, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_child(_sim_button("Nhận Tip 25 INK", func() -> void: _after(app, state.receive_tip(25.0, "Ngọc Hân", "Người Giữ Đèn Biển"))))
	grid.add_child(_sim_button("+1 độc giả tố cáo", func() -> void: _sim_add_reader(app, state)))
	grid.add_child(_sim_button("Tua 30 ngày", func() -> void: _after(app, state.advance_days(30))))
	grid.add_child(_sim_button("Tua 90 ngày", func() -> void: _after(app, state.advance_days(90))))
	grid.add_child(_sim_button("Chốt VI PHẠM bản dịch", func() -> void: _sim_translation_violation(app, state)))
	grid.add_child(_sim_button("Khiếu nại thất bại · chia 1.100", func() -> void: _sim_appeal_lost(app, state)))
	grid.add_child(_sim_button("Stake 100 INK", func() -> void: _after(app, state.stake(100.0, "Bản Đồ Những Ngày Đã Mất", 30))))
	grid.add_child(_sim_button("Hoàn stake 100% gốc", func() -> void: _sim_refund_stakes(app, state)))
	col.add_child(grid)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var reset := UiKit.ghost_button("Đặt lại kịch bản ví mẫu", 8)
	reset.add_theme_color_override("font_color", UiKit.ACCENT)
	reset.pressed.connect(func() -> void: _after(app, state.reset_demo()))
	col.add_child(reset)
	return parts[0]


static func _sim_button(text: String, callback: Callable) -> Control:
	var button := UiKit.button(text, false, 8)
	button.custom_minimum_size = Vector2(0, 34)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button


static func _sim_add_reader(app: Control, state: WalletVaultState) -> void:
	for window in state.reports:
		var item: Dictionary = window
		if state.report_state(item) == WalletVaultTypes.REPORT_COLLECTING:
			_after(app, state.add_report_reader(str(item.get("id", ""))))
			return
	app.toast("Không còn vụ nào đang gom tố cáo dưới 5 độc giả.")


static func _sim_translation_violation(app: Control, state: WalletVaultState) -> void:
	for entry in state.translation:
		var item: Dictionary = entry
		if str(item.get("status", "")) == WalletVaultTypes.TX_LOCKED:
			_after(app, state.violate_translation(str(item.get("id", ""))))
			return
	app.toast("Không còn khoản doanh thu bản dịch nào đang khóa để chốt vi phạm.")


static func _sim_appeal_lost(app: Control, state: WalletVaultState) -> void:
	if str(state.appeal.get("status", "")) != WalletVaultTypes.APPEAL_PENDING:
		app.toast("Hãy đặt lại kịch bản ví mẫu để có hồ sơ khiếu nại đang chờ.")
		return
	_after(app, state.resolve_appeal(false))


static func _sim_refund_stakes(app: Control, state: WalletVaultState) -> void:
	var total := 0.0
	for position in state.stakes.duplicate():
		var item: Dictionary = position
		if str(item.get("status", "")) != WalletVaultTypes.STAKE_ACTIVE:
			continue
		var result := state.refund_stake(str(item.get("id", "")), true)
		if bool(result.get("ok", false)):
			total += float(result.get("amount_ink", 0.0))
	if total > 0.0:
		app.toast("Đã hoàn 100%% gốc %s từ các vị thế stake." % WalletVaultEngine.ink_pi_label(total))
		app.refresh_wallet()
	else:
		app.toast("Không có vị thế stake nào đang mở.")


# ---------------------------------------------------------------- sheet thao tác

static func open_tip_sheet(app: Control) -> void:
	var state: WalletVaultState = app.wallet_vault
	var sheet: Dictionary = app.open_sheet("Nhận Tip trực tiếp", 380.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Tip cộng thẳng vào số dư khả dụng để dùng ngay, không qua chu kỳ khóa 90 ngày.", 10, UiKit.INK_2))
	box.add_child(UiKit.label("Số INK tip", 9, UiKit.MUTED))
	var input := _input("25")
	box.add_child(input)
	var note := UiKit.label("Quy đổi: 25 INK ≈ 0,25 Pi", 9, UiKit.ACCENT)
	box.add_child(note)
	input.text_changed.connect(func(text: String) -> void:
		var amount := WalletTypes.parse_amount(text)
		note.text = "Quy đổi: %s INK ≈ %s Pi · cộng ngay khi xác nhận." % [UiKit.token(amount), UiKit.token(WalletVaultEngine.to_pi(amount))]
	)
	box.add_child(UiKit.label("Người gửi mẫu: Ngọc Hân · tác phẩm Người Giữ Đèn Biển.", 8, UiKit.MUTED))
	var confirm := UiKit.button("Nhận Tip", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.pressed.connect(func() -> void:
		var result := state.receive_tip(WalletTypes.parse_amount(input.text), "Ngọc Hân", "Người Giữ Đèn Biển")
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể nhận Tip.")))
			return
		app._close_sheets()
		_after(app, result)
	)
	sheet["footer"].add_child(confirm)


static func open_stake_sheet(app: Control) -> void:
	var state: WalletVaultState = app.wallet_vault
	var sheet: Dictionary = app.open_sheet("Stake INK", 460.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Chọn tác phẩm hợp lệ để ủng hộ. Hết kỳ hoặc rút hợp lệ được hoàn 100% INK gốc; không có lãi, không tự stake truyện của chính bạn.", 10, UiKit.INK_2))
	var selected := {"title": STORY_CHOICES[0]}
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	var chip_list: Array = []
	for title in STORY_CHOICES:
		var chip := UiKit.chip(str(title), str(title) == str(selected["title"]), 8)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title_value := str(title)
		chip.pressed.connect(func() -> void:
			selected["title"] = title_value
			for other in chip_list:
				UiKit.set_chip_state(other, str(other.text) == title_value)
		)
		chip_list.append(chip)
		chips.add_child(chip)
	box.add_child(chips)
	box.add_child(UiKit.label("Số INK stake", 9, UiKit.MUTED))
	var input := _input("100")
	box.add_child(input)
	box.add_child(UiKit.label("Kỳ stake mẫu: 30 ngày · hoàn đúng số gốc khi kết thúc.", 8, UiKit.MUTED))
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.pressed.connect(func() -> void:
		var result := state.stake(WalletTypes.parse_amount(input.text), str(selected["title"]), 30)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể stake.")))
			return
		app._close_sheets()
		_after(app, result)
	)
	sheet["footer"].add_child(confirm)


static func open_deposit_sheet(app: Control) -> void:
	var state: WalletVaultState = app.wallet_vault
	var sheet: Dictionary = app.open_sheet("Nạp & các khoản cọc", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Mọi khoản cọc đều khóa từ số dư khả dụng và được hoàn theo đúng quy định. Không có khoản nào tự sinh INK.", 10, UiKit.INK_2))
	var rows := [
		["Ký quỹ tác phẩm", "1.000 INK · 90 ngày", "Hoàn đủ nếu sạch vi phạm, tịch thu nếu VI PHẠM."],
		["Cọc tố cáo", "20 INK · 30 ngày", "Đủ 5 độc giả thì mở phễu; quá hạn hoàn 100%."],
		["Cọc khiếu nại", "100 INK", "Thắng hoàn 100 INK; thua tịch thu cùng 1.000 INK ký quỹ."],
		["Stake INK", "Tùy chọn", "Hoàn 100% gốc khi hết kỳ hoặc rút hợp lệ."],
		["Cọc kiểm duyệt nhỏ", "5 INK / phiếu", "Hoàn khi chấm đúng; mất khi chấm sai."]
	]
	for row in rows:
		var panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		col.add_child(UiKit.label(str(row[0]) + " · " + str(row[1]), 9, UiKit.INK))
		col.add_child(UiKit.wrap(str(row[2]), 8, UiKit.MUTED))
		box.add_child(panel)
	box.add_child(UiKit.label("Số dư khả dụng: %s" % WalletVaultEngine.ink_pi_label(state.wallet.available_leaf), 9, UiKit.ACCENT))
	var swap := UiKit.button("Nạp Pi → INK", true, 10)
	swap.custom_minimum_size = Vector2(0, 42)
	swap.pressed.connect(func() -> void:
		app.set("wallet_swap_direction", "pi_to_leaf")
		app._close_sheets()
		app.show_wallet_tab()
		if app.current_view != null and app.current_view.has_method("scroll_to_swap"):
			app.current_view.call_deferred("scroll_to_swap")
	)
	sheet["footer"].add_child(swap)


static func open_translation_violation_sheet(app: Control, id: String) -> void:
	var state: WalletVaultState = app.wallet_vault
	var entry := {}
	for row in state.translation:
		if str(row.get("id", "")) == id:
			entry = row
			break
	if entry.is_empty():
		app.toast("Không tìm thấy khoản doanh thu bản dịch.")
		return
	var plan := WalletVaultEngine.option_a_plan(entry)
	var sheet: Dictionary = app.open_sheet("Chốt VI PHẠM · Phương án A", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(entry.get("story_title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Doanh thu %s đang khóa sẽ không chuyển sang khả dụng. Toàn bộ được hoàn lại cho độc giả đã trả tiền mở khóa, theo tỷ lệ số tiền họ đã trả." % WalletVaultEngine.ink_pi_label(float(entry.get("amount_ink", 0.0))), 10, UiKit.INK_2))
	box.add_child(UiKit.label("Độc giả nhận hoàn", 10, UiKit.INK, true))
	for row in plan.get("rows", []):
		var item: Dictionary = row
		var line := HBoxContainer.new()
		var name_label := UiKit.label(str(item.get("name", "Độc giả")), 8, UiKit.INK_2)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		line.add_child(UiKit.label("đã trả %s → hoàn %s" % [UiKit.token(float(item.get("paid_ink", 0.0))), UiKit.token(float(item.get("refund_ink", 0.0)))], 8, UiKit.OK))
		box.add_child(line)
	box.add_child(UiKit.label("Tổng hoàn: %s · không in thêm INK." % WalletVaultEngine.ink_pi_label(float(plan.get("refund_total_ink", 0.0))), 9, UiKit.ACCENT))
	var confirm := UiKit.button("Xác nhận vi phạm & hoàn độc giả", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.pressed.connect(func() -> void:
		var result := state.violate_translation(id)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể chốt vi phạm.")))
			return
		app._close_sheets()
		_after(app, result)
	)
	sheet["footer"].add_child(confirm)


# ---------------------------------------------------------------- tiện ích

static func _card_body(bg: Color = UiKit.SURFACE) -> Array:
	var panel := UiKit.panel(bg, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	return [panel, col]


static func _head(title: String, tag: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(title, 13, UiKit.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	row.add_child(UiKit.badge(tag, tint, _soft(tint)))
	return row


static func _money_line(ink: float, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var value := UiKit.label("%s INK" % UiKit.token(ink), 19, tint, true)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value)
	var pi := UiKit.label("≈ %s Pi" % UiKit.token(WalletVaultEngine.to_pi(ink)), 9, UiKit.MUTED)
	pi.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pi)
	return row


static func _bar(value: float, max_value: float, color: Color) -> ProgressBar:
	var bar := UiKit.progress(value, max_value, color, 5)
	bar.add_theme_stylebox_override("background", UiKit.box(UiKit.LINE, 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	return bar


static func _input(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	return input


static func _soft(tint: Color) -> Color:
	return Color(tint.r, tint.g, tint.b, 0.12)


static func _status_color(status: String) -> Color:
	match status:
		WalletVaultTypes.TX_RELEASED: return UiKit.OK
		WalletVaultTypes.TX_CLAWED: return UiKit.WARN_INK
	return UiKit.ACCENT


static func _status_bg(status: String) -> Color:
	match status:
		WalletVaultTypes.TX_RELEASED: return UiKit.OK_SOFT
		WalletVaultTypes.TX_CLAWED: return UiKit.WARN_BG
	return UiKit.ACCENT_SOFT


static func _story_color(status: String) -> Color:
	match status:
		AuthorPublishTypes.STATUS_SAFE: return UiKit.OK
		AuthorPublishTypes.STATUS_REFUNDED: return UiKit.MUTED
		AuthorPublishTypes.STATUS_FORFEITED: return UiKit.WARN_INK
	return UiKit.ACCENT


static func _story_bg(status: String) -> Color:
	match status:
		AuthorPublishTypes.STATUS_SAFE: return UiKit.OK_SOFT
		AuthorPublishTypes.STATUS_REFUNDED: return UiKit.PAPER_DEEP
		AuthorPublishTypes.STATUS_FORFEITED: return UiKit.WARN_BG
	return UiKit.ACCENT_SOFT


static func _report_color(status: String) -> Color:
	match status:
		WalletVaultTypes.REPORT_OPEN: return UiKit.OK
		WalletVaultTypes.REPORT_EXPIRED: return UiKit.MUTED
	return UiKit.WARN_INK


static func _report_bg(status: String) -> Color:
	match status:
		WalletVaultTypes.REPORT_OPEN: return UiKit.OK_SOFT
		WalletVaultTypes.REPORT_EXPIRED: return UiKit.PAPER_DEEP
	return UiKit.WARN_BG


static func _appeal_color(status: String) -> Color:
	match status:
		WalletVaultTypes.APPEAL_WON: return UiKit.OK
		WalletVaultTypes.APPEAL_LOST: return UiKit.WARN_INK
	return UiKit.ACCENT


static func _appeal_bg(status: String) -> Color:
	match status:
		WalletVaultTypes.APPEAL_WON: return UiKit.OK_SOFT
		WalletVaultTypes.APPEAL_LOST: return UiKit.WARN_BG
	return UiKit.ACCENT_SOFT


static func _after(app: Control, result: Dictionary) -> void:
	app.toast(str(result.get("message", "Đã cập nhật ví.")))
	app.refresh_wallet()
