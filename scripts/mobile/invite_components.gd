class_name InviteComponents
extends RefCounted

## Hai giao diện của Mã mời:
## 1) Hồ sơ: khung nhập + Áp dụng (chỉ một lần, chặn tự mời, khóa sau khi liên kết).
## 2) Trung tâm giới thiệu (mở từ thẻ "Trở thành đại sứ" ở Ví): cùng ngôn ngữ
##    thiết kế với tab Thống kê của Trung tâm Dịch giả — tiêu đề kèm phụ đề,
##    thẻ hero số dư hoa hồng, hàng ba chỉ số và thẻ chi tiết từng lượt mở khóa.
## Không có ô nhập mã mời trong Ví và không có bất kỳ thành phần audio nào.

const CREAM_DIM := Color(0.96, 0.92, 0.85, 0.72)
const CREAM_FAINT := Color(0.96, 0.92, 0.85, 0.52)
const INK_GLASS := Color(1, 1, 1, 0.06)
const INK_GLASS_LINE := Color(1, 1, 1, 0.12)
const CLAW_BG := Color(0.47, 0.17, 0.15)
const OK_DARK := Color(0.16, 0.34, 0.27)


# ---------------------------------------------------------------- Hồ sơ

static func profile_card(app: Control) -> Control:
	var invite: Variant = app.get("invite")
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	if invite == null:
		box.add_child(UiKit.wrap(AppLanguage.t("Mã mời chưa sẵn sàng."), 9, UiKit.MUTED))
		return card
	var uid := str(app.get("current_user_id"))
	var linked: Dictionary = invite.linked_entry(uid)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.label(AppLanguage.t("Mã mời"), 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	if not linked.is_empty():
		head.add_child(UiKit.badge(AppLanguage.t("ĐÃ LIÊN KẾT"), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	if not linked.is_empty():
		_build_linked(box, app, invite, uid, linked)
		box.add_child(UiKit.vline(1, UiKit.LINE))
		pinet_link_block(app, box)
		return card

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap(AppLanguage.t("Nhập mã mời của người đã giới thiệu bạn. Mỗi tài khoản chỉ liên kết một mã duy nhất và không thể tự mời chính mình."), 8, UiKit.INK_2))
	var input := invite_input(AppLanguage.t("Ví dụ: Kx7Qm2"))
	input.name = "InviteCodeInput"
	box.add_child(input)
	var error_label := UiKit.wrap("", 8, UiKit.ACCENT)
	error_label.name = "InviteErrorLabel"
	error_label.visible = false
	box.add_child(error_label)
	var apply := UiKit.button(AppLanguage.t("Áp dụng"), true, 10)
	apply.name = "InviteApplyButton"
	apply.custom_minimum_size = Vector2(0, 40)
	apply.pressed.connect(func() -> void: _apply_code(app, invite, uid, input, error_label))
	box.add_child(apply)
	box.add_child(UiKit.wrap(AppLanguage.t("Hoa hồng 1% chỉ tính trên lượt mở khóa chương trả phí của người được mời, trích từ phí nền tảng. Không áp dụng cho tip, cọc hay stake."), 7, UiKit.MUTED))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	pinet_link_block(app, box)
	return card


static func _apply_code(app: Control, invite: Variant, uid: String, input: LineEdit, error_label: Label) -> void:
	var result: Dictionary = invite.call("link", uid, input.text)
	if not bool(result.get("ok", false)):
		error_label.text = AppLanguage.t(str(result.get("message", "")))
		error_label.visible = true
		input.grab_focus()
		return
	app.call("toast", AppLanguage.t(str(result.get("message", ""))))
	app.call("show_profile")


static func _build_linked(box: VBoxContainer, app: Control, invite: Variant, _uid: String, linked: Dictionary) -> void:
	var code := str(linked.get("code", ""))
	var inviter := str(linked.get("inviter_account_id", ""))
	var panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	col.add_child(UiKit.tracked(AppLanguage.t("MÃ ĐÃ LIÊN KẾT"), 7, UiKit.MUTED, 1))
	var linked_code_label := UiKit.wrap(code, 17, UiKit.INK, true)
	linked_code_label.name = "InviteLinkedCode"
	col.add_child(linked_code_label)
	col.add_child(UiKit.wrap("%s: %s" % [AppLanguage.t("Người mời"), invite.call("account_label", inviter)], 8, UiKit.INK_2))
	box.add_child(panel)
	# Đã liên kết thì không còn ô nhập mã mời: mỗi tài khoản chỉ liên kết một lần.
	# Nút điều hướng sang Ví và dòng chú thích hoa hồng đã gỡ theo yêu cầu UI.


## Khối liên kết mời .pinet.com: hostname này do Pi Browser bắt buộc, bấm là mở
# thẳng vào ứng dụng trên điện thoại và mã mời được đọc từ URL.
static func pinet_link_block(app: Control, box: VBoxContainer) -> void:
	var invite: Variant = app.get("invite")
	if invite == null:
		return
	var uid := str(app.get("current_user_id"))
	var code := str(invite.call("personal_code", uid))
	if code.is_empty():
		return
	var link := invite_link(app, code)
	box.add_child(UiKit.tracked(AppLanguage.t("LIÊN KẾT MỜI · MỞ TRONG TRÌNH DUYỆT PI"), 7, UiKit.MUTED, 1))
	var field := LineEdit.new()
	field.text = link
	field.editable = false
	field.name = "PinetInviteLink"
	field.select_all_on_focus = true
	field.custom_minimum_size = Vector2(0, 38)
	field.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	field.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	field.add_theme_color_override("font_color", UiKit.INK_2)
	field.add_theme_color_override("font_uneditable_color", UiKit.INK_2)
	box.add_child(field)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var copy := UiKit.ghost_button(AppLanguage.t("Sao chép liên kết"), 9)
	copy.pressed.connect(func() -> void:
		_copy_link(app, link)
	)
	row.add_child(copy)
	copy.name = "PinetCopyButton"
	var open_link := UiKit.ghost_button(AppLanguage.t("Mở Pi Browser"), 9)
	open_link.pressed.connect(func() -> void:
		_open_link(app, link)
	)
	row.add_child(open_link)
	open_link.name = "PinetOpenButton"
	box.add_child(row)
	box.add_child(UiKit.wrap(AppLanguage.t(
		"Người nhận mở liên kết trên điện thoại đã cài Pi Browser sẽ vào thẳng ứng dụng, "
		+ "mã mời được điền tự động. Chưa cài thì làm theo hướng dẫn tải tại minepi.com rồi mở lại liên kết."
	), 7, UiKit.MUTED))


static func invite_link(app: Control, code: String) -> String:
	var gateway: PiGatewayState = app.get("pi")
	if gateway != null:
		return gateway.invite_link(code)
	return "https://inkbay.pinet.com/invite/" + code


static func _copy_link(app: Control, link: String) -> void:
	var gateway: PiGatewayState = app.get("pi")
	if gateway != null and gateway.available():
		gateway.copy_to_clipboard(link)
	DisplayServer.clipboard_set(link)
	app.call("toast", AppLanguage.t("Đã sao chép liên kết mời"))


static func _open_link(app: Control, link: String) -> void:
	var gateway: PiGatewayState = app.get("pi")
	var opened := false
	if gateway != null and gateway.available():
		opened = gateway.open_link(link)
	if not opened:
		var code: int = OS.shell_open(link)
		if code != OK and code != ERR_UNAVAILABLE:
			app.call("toast", AppLanguage.t("Không mở được trình duyệt. Hãy sao chép liên kết và gửi thủ công."))


static func invite_input(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 40)
	input.max_length = InviteCode.LENGTH
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_stylebox_override("read_only", UiKit.box(UiKit.PAPER_DEEP, 10, UiKit.LINE_STRONG, 1, Vector4(11, 8, 11, 8)))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_uneditable_color", UiKit.INK_2)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	return input


# ---------------------------------------------------------------- Trung tâm giới thiệu

static func wallet_card(app: Control) -> Control:
	var invite: Variant = app.get("invite")
	if invite == null:
		return VBoxContainer.new()
	var uid := str(app.get("current_user_id"))
	var summary: Dictionary = invite.call("summary", uid)
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(15, 14, 15, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.tracked(AppLanguage.t("MÃ MỜI · HOA HỒNG 1%"), 8, UiKit.GOLD_BRIGHT, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(UiKit.badge(AppLanguage.t("KHÉP KÍN"), UiKit.CREAM, OK_DARK))
	col.add_child(head)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	var code_col := VBoxContainer.new()
	code_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_col.add_theme_constant_override("separation", 2)
	code_col.add_child(UiKit.wrap(AppLanguage.t("Mã mời cá nhân"), 8, CREAM_DIM))
	code_col.add_child(UiKit.wrap(str(summary.get("personal_code", "")), 19, UiKit.CREAM, true))
	code_row.add_child(code_col)
	var copy := UiKit.cream_button(AppLanguage.t("Sao chép"), 9)
	copy.custom_minimum_size = Vector2(0, 32)
	copy.size_flags_horizontal = Control.SIZE_SHRINK_END
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.pressed.connect(func() -> void: _copy_code(app, str(summary.get("personal_code", ""))))
	code_row.add_child(copy)
	col.add_child(code_row)
	col.add_child(UiKit.wrap(AppLanguage.t("Chia sẻ mã này để người mới liên kết ở Hồ sơ."), 7, CREAM_FAINT))

	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.13)))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	grid.add_child(_stat_cell(AppLanguage.t("NGƯỜI ĐƯỢC MỜI"), str(int(summary.get("valid_invitees", 0))), AppLanguage.t("tài khoản hợp lệ")))
	grid.add_child(_stat_cell(AppLanguage.t("KHẢ DỤNG"), "%s INK" % UiKit.token(float(summary.get("available_ink", 0.0)))))
	grid.add_child(_stat_cell(AppLanguage.t("RÀ SOÁT 90 NGÀY"), "%s INK" % UiKit.token(float(summary.get("pending_ink", 0.0)))))
	grid.add_child(_stat_cell(AppLanguage.t("ĐÃ THU HỒI"), "%s INK" % UiKit.token(float(summary.get("clawed_ink", 0.0)))))

	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.13)))
	col.add_child(UiKit.tracked(AppLanguage.t("LỊCH SỬ HOA HỒNG"), 7, CREAM_DIM, 1))
	var rows: Array = summary.get("rows", [])
	if rows.is_empty():
		col.add_child(UiKit.wrap(AppLanguage.t("Chưa có hoa hồng. Khi người bạn mời mở khóa một chương trả phí, 1% giá mở khóa sẽ xuất hiện ở đây và được rà soát 90 ngày."), 8, CREAM_DIM))
	else:
		var shown := mini(rows.size(), 4)
		for index in range(shown):
			col.add_child(_row(rows[index]))
		if rows.size() > shown:
			var all := UiKit.ghost_light(AppLanguage.t("Xem tất cả %d giao dịch") % rows.size(), 9)
			all.custom_minimum_size = Vector2(0, 32)
			all.pressed.connect(func() -> void: open_history_sheet(app))
			col.add_child(all)
	col.add_child(UiKit.wrap(AppLanguage.t("1% được trích từ 10% phí nền tảng khi người được mời mở khóa chương trả phí bằng INK khả dụng; không áp dụng cho tip, cọc hay stake. Tác phẩm vi phạm bị hoàn tiền 100% và hoa hồng tương ứng bị thu hồi."), 7, CREAM_FAINT))
	return card


## Trung tâm giới thiệu: sheet mở từ nút cùng tên trên thẻ "Trở thành đại sứ".
## Bố cục theo đúng tab Thống kê của Trung tâm Dịch giả: tiêu đề + phụ đề,
## thẻ hero PINE cho số dư, hàng ba chỉ số và một thẻ chi tiết cho mỗi giao dịch.
static func open_center_sheet(app: Control) -> void:
	var invite: Variant = app.get("invite")
	if invite == null:
		return
	var uid := str(app.get("current_user_id"))
	var summary: Dictionary = invite.call("summary", uid)
	var sheet: Dictionary = app.call("open_sheet", "Trung tâm giới thiệu", 660.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 14)
	box.add_child(_center_head())
	box.add_child(_hero_card(app, summary))
	box.add_child(_metrics_card(summary))
	box.add_child(UiKit.tracked(AppLanguage.t("LỊCH SỬ HOA HỒNG"), 7, UiKit.ACCENT, 1))
	var rows: Array = summary.get("rows", [])
	if rows.is_empty():
		box.add_child(_empty_card())
	else:
		for row in rows:
			box.add_child(_commission_card(row))
	box.add_child(UiKit.wrap(AppLanguage.t("1% được trích từ 10% phí nền tảng khi người được mời mở khóa chương trả phí bằng INK khả dụng; không áp dụng cho tip, cọc hay stake. Tác phẩm vi phạm bị hoàn tiền 100% và hoa hồng tương ứng bị thu hồi."), 8, UiKit.MUTED))
	var footer: VBoxContainer = sheet["footer"]
	var done := UiKit.button(AppLanguage.t("Đã rõ"), true, 11)
	done.custom_minimum_size = Vector2(0, 44)
	done.pressed.connect(func() -> void: app.call("_close_sheets"))
	footer.add_child(done)


static func _center_head() -> Control:
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(AppLanguage.t("Thống kê hoa hồng"), 21, UiKit.INK, true))
	text.add_child(UiKit.wrap(AppLanguage.t("Theo dõi số người được mời và hoa hồng khả dụng, đang rà soát, đã thu hồi."), 9, UiKit.MUTED))
	return text


static func _hero_card(app: Control, summary: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(16, 14, 16, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var caption := UiKit.tracked(AppLanguage.t("HOA HỒNG 1% KHẢ DỤNG"), 7, UiKit.GOLD_BRIGHT, 2)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(caption)
	head.add_child(UiKit.badge(AppLanguage.t("%d NGƯỜI ĐƯỢC MỜI") % int(summary.get("valid_invitees", 0)), UiKit.GOLD_BRIGHT, UiKit.PINE_2))
	box.add_child(head)
	box.add_child(UiKit.label(_ink(float(summary.get("available_ink", 0.0))), 30, UiKit.CREAM, true))
	box.add_child(UiKit.wrap(AppLanguage.t("Đang rà soát 90 ngày trước khi thành INK khả dụng: %s") % _ink(float(summary.get("pending_ink", 0.0))), 10, CREAM_DIM))
	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.13)))
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	var code_col := VBoxContainer.new()
	code_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_col.add_theme_constant_override("separation", 2)
	# Nhãn in hoa dài (tiếng Nga) xuống dòng trong cột mã thay vì kéo rộng thẻ.
	var code_caption := UiKit.tracked(AppLanguage.t("Mã mời cá nhân").to_upper(), 6, CREAM_FAINT, 1)
	code_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	code_col.add_child(code_caption)
	var code := str(summary.get("personal_code", ""))
	code_col.add_child(UiKit.label(code, 17, UiKit.CREAM, true))
	code_row.add_child(code_col)
	var copy := UiKit.cream_button(AppLanguage.t("Sao chép"), 9)
	copy.custom_minimum_size = Vector2(0, 32)
	copy.size_flags_horizontal = Control.SIZE_SHRINK_END
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.pressed.connect(func() -> void: _copy_code(app, code))
	code_row.add_child(copy)
	box.add_child(code_row)
	box.add_child(UiKit.wrap(AppLanguage.t("Chia sẻ mã này để người mới liên kết ở Hồ sơ."), 8, CREAM_FAINT))
	return card


static func _metrics_card(summary: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	row.add_child(_metric(AppLanguage.t("NGƯỜI ĐƯỢC MỜI"), UiKit.group_int(int(summary.get("valid_invitees", 0))), UiKit.INK))
	row.add_child(_metric(AppLanguage.t("RÀ SOÁT 90 NGÀY"), _ink(float(summary.get("pending_ink", 0.0))), UiKit.GOLD))
	row.add_child(_metric(AppLanguage.t("ĐÃ THU HỒI"), _ink(float(summary.get("clawed_ink", 0.0))), UiKit.ACCENT))
	return card


static func _metric(title: String, value: String, color: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	var caption := UiKit.tracked(title, 6, UiKit.MUTED, 1)
	# Nhãn dài xuống hai dòng ở cột hẹp; giữ chiều cao bằng nhau để ba số liệu
	# thẳng hàng trên cùng một đường cơ sở.
	caption.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	caption.custom_minimum_size = Vector2(0, 24)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(caption)
	var amount := UiKit.label(value, 10, color, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(amount)
	return col


static func _commission_card(row: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(_status_badge_light(str(row.get("status", ""))))
	top.add_child(UiKit.badge(str(row.get("chapter_label", "")), UiKit.INK_2, UiKit.PAPER_DEEP))
	top.add_child(UiKit.spacer())
	box.add_child(top)
	var title := UiKit.label(str(row.get("story_title", "")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap(str(row.get("invitee_label", "")), 8, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	grid.add_child(_mini(AppLanguage.t("Giá mở khóa"), _ink(float(row.get("price_ink", 0.0))), UiKit.INK))
	grid.add_child(_mini(AppLanguage.t("Hoa hồng 1%"), "+" + _ink(float(row.get("commission_ink", 0.0))), UiKit.GOLD))
	grid.add_child(_mini(AppLanguage.t("Ngày ghi nhận"), str(row.get("date_label", "")), UiKit.INK_2))
	grid.add_child(_mini(AppLanguage.t("Mở khóa sau rà soát"), _release_label(row), UiKit.INK_2))
	box.add_child(grid)
	return card


static func _mini(title: String, value: String, color: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	var caption := UiKit.tracked(title.to_upper(), 6, UiKit.MUTED, 1)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(caption)
	var amount := UiKit.label(value, 10, color, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(amount)
	return col


static func _release_label(row: Dictionary) -> String:
	var release_at := int(row.get("release_at", 0))
	if release_at <= 0:
		return "—"
	return WalletVaultEngine.date_label(release_at)


static func _empty_card() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	card.add_child(UiKit.wrap(AppLanguage.t("Chưa có hoa hồng. Khi người bạn mời mở khóa một chương trả phí, 1% giá mở khóa sẽ xuất hiện ở đây và được rà soát 90 ngày."), 9, UiKit.INK_2))
	return card


static func _status_badge_light(status: String) -> Control:
	match status:
		InviteState.STATUS_AVAILABLE:
			return UiKit.badge(AppLanguage.t("KHẢ DỤNG"), UiKit.OK, UiKit.OK_SOFT)
		InviteState.STATUS_CLAWED:
			return UiKit.badge(AppLanguage.t("THU HỒI"), UiKit.ACCENT, UiKit.ACCENT_SOFT)
		_:
			return UiKit.badge(AppLanguage.t("RÀ SOÁT"), UiKit.WARN_INK, UiKit.WARN_BG)


static func _ink(value: float) -> String:
	return "%s INK" % UiKit.token(value)


static func _stat_cell(title: String, value: String, caption: String = "") -> Control:
	var cell := UiKit.panel(INK_GLASS, 10, INK_GLASS_LINE, 1, Vector4(10, 8, 10, 8))
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	cell.add_child(col)
	var name_label := UiKit.tracked(title, 6, CREAM_FAINT, 1)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	var value_label := UiKit.label(value, 15, UiKit.CREAM, true)
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(value_label)
	if not caption.is_empty():
		var caption_label := UiKit.label(caption, 7, UiKit.GOLD_BRIGHT)
		caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(caption_label)
	return cell


static func _row(row: Dictionary) -> Control:
	var row_panel := UiKit.panel(INK_GLASS, 10, INK_GLASS_LINE, 1, Vector4(10, 8, 10, 8))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	row_panel.add_child(line)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	left.add_child(UiKit.wrap("%s · %s" % [str(row.get("invitee_label", "")), str(row.get("story_title", ""))], 9, UiKit.CREAM, true))
	left.add_child(UiKit.wrap("%s · %s · %s" % [str(row.get("chapter_label", "")), AppLanguage.t("giá %s INK") % UiKit.token(float(row.get("price_ink", 0.0))), str(row.get("date_label", ""))], 7, CREAM_FAINT))
	line.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 3)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	var amount := UiKit.label("+%s INK" % UiKit.token(float(row.get("commission_ink", 0.0))), 12, UiKit.GOLD_BRIGHT, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(amount)
	var badge := _status_badge(str(row.get("status", "")))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(badge)
	line.add_child(right)
	return row_panel


static func _status_badge(status: String) -> Control:
	match status:
		InviteState.STATUS_AVAILABLE:
			return UiKit.badge(AppLanguage.t("KHẢ DỤNG"), UiKit.CREAM, OK_DARK)
		InviteState.STATUS_CLAWED:
			return UiKit.badge(AppLanguage.t("THU HỒI"), UiKit.CREAM, CLAW_BG)
		_:
			return UiKit.badge(AppLanguage.t("RÀ SOÁT"), UiKit.WARN_INK, UiKit.WARN_BG)


static func _copy_code(app: Control, code: String) -> void:
	if code.is_empty():
		return
	DisplayServer.clipboard_set(code)
	app.call("toast", AppLanguage.t("Đã sao chép mã mời"))


static func open_history_sheet(app: Control) -> void:
	var invite: Variant = app.get("invite")
	if invite == null:
		return
	var uid := str(app.get("current_user_id"))
	var summary: Dictionary = invite.call("summary", uid)
	var sheet: Dictionary = app.call("open_sheet", AppLanguage.t("Lịch sử hoa hồng mã mời"), 640.0)
	var box: VBoxContainer = sheet["box"]
	var totals := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(13, 11, 13, 11))
	var totals_col := VBoxContainer.new()
	totals_col.add_theme_constant_override("separation", 4)
	totals.add_child(totals_col)
	totals_col.add_child(UiKit.tracked(str(summary.get("personal_code", "")), 8, UiKit.GOLD_BRIGHT, 2))
	totals_col.add_child(UiKit.wrap(AppLanguage.t("Tổng hoa hồng 1% đã nhận: %s INK").replace("%s", UiKit.token(float(summary.get("available_ink", 0.0)))), 12, UiKit.CREAM, true))
	totals_col.add_child(UiKit.wrap(AppLanguage.t("Đang rà soát: %s INK · Đã thu hồi: %s INK") % [UiKit.token(float(summary.get("pending_ink", 0.0))), UiKit.token(float(summary.get("clawed_ink", 0.0)))], 9, CREAM_DIM))
	box.add_child(totals)
	var rows: Array = summary.get("rows", [])
	if rows.is_empty():
		box.add_child(UiKit.wrap(AppLanguage.t("Chưa có giao dịch mở khóa nào từ người được mời."), 9, UiKit.INK_2))
		return
	for row in rows:
		box.add_child(_history_row(row))


static func _history_row(row: Dictionary) -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(row.get("story_title", "")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	var history_amount := UiKit.label("+%s INK" % UiKit.token(float(row.get("commission_ink", 0.0))), 11, UiKit.GOLD, true)
	history_amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(history_amount)
	col.add_child(top)
	col.add_child(UiKit.wrap("%s · %s · %s" % [str(row.get("invitee_label", "")), str(row.get("chapter_label", "")), str(row.get("date_label", ""))], 8, UiKit.INK_2))
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	var price := UiKit.label(AppLanguage.t("Giá mở khóa %s INK · hoa hồng 1%").replace("%s", UiKit.token(float(row.get("price_ink", 0.0)))), 8, UiKit.MUTED)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(price)
	bottom.add_child(_status_badge(str(row.get("status", ""))))
	col.add_child(bottom)
	return panel
