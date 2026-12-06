class_name TranslationCaseUI
extends RefCounted

## Giao diện dùng chung cho vụ tố cáo bản dịch: MODERATOR kết luận ĐÚNG VI PHẠM
## -> dịch giả Chấp nhận/Khiếu nại trong 72h -> tác giả Nhắc nhở/Chấm dứt.
## Toàn bộ số liệu đọc từ ReportCenterState; không in thêm INK, không có audio.

const C := preload("res://scripts/report_center_types.gd")
const MARKET := preload("res://scripts/translator_marketplace_engine.gd")
const CT := preload("res://scripts/creator_translation_types.gd")


static func t(text: String) -> String:
	return AppLanguage.t(text)


static func lang_label(case_data: Dictionary) -> String:
	var code := str(case_data.get("content_language", case_data.get("language", ""))).strip_edges()
	if not code.is_empty():
		return CT.language_name(code, AppLanguage.code())
	var name := str(case_data.get("language_name", "")).strip_edges()
	return t(name) if not name.is_empty() else MARKET.language_short(code)


static func story_title(case_data: Dictionary) -> String:
	var title := str(case_data.get("story_title", "")).strip_edges()
	return title if not title.is_empty() else t("Tác phẩm")


static func is_choice_open(case_data: Dictionary) -> bool:
	if C.stage_of(case_data) != C.STAGE_TRANSLATOR_CHOICE:
		return false
	var choice: Dictionary = case_data.get("translator_choice", {})
	return str(choice.get("state", "")) == "open"


static func status_text(case_data: Dictionary) -> String:
	return t(str(case_data.get("status", "")))


static func remaining_text(app: Node, case_data: Dictionary) -> String:
	var reports: Variant = app.get("report_center")
	if reports == null or not reports.has_method("countdown_text"):
		return ""
	return str(reports.countdown_text(case_data))


## Dòng lịch sử xử lý luôn dựng lại theo ngôn ngữ giao diện hiện tại: mốc thời gian
# dạng số thuần (dd/mm/yyyy) và nội dung đi qua AppLanguage.t nên 12 ngôn ngữ đều đọc được.
static func timeline_lines(app: Node, case_data: Dictionary, limit: int = 30) -> Array:
	var rows: Array = case_data.get("timeline", [])
	var out: Array = []
	var start := maxi(0, rows.size() - limit)
	for index in range(start, rows.size()):
		var row: Variant = rows[index]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var at := int((row as Dictionary).get("at", 0))
		var line := t(str((row as Dictionary).get("text", "")))
		out.append(line if at <= 0 else "%s · %s" % [date_label(at), line])
	return out


static func date_label(ts: int) -> String:
	if ts <= 0:
		return ""
	var moment := Time.get_datetime_dict_from_unix_time(ts)
	return "%02d/%02d/%04d" % [int(moment.get("day", 1)), int(moment.get("month", 1)), int(moment.get("year", 1970))]


static func deposit_split_text(case_data: Dictionary) -> String:
	var split: Variant = case_data.get("deposit_split", {})
	if typeof(split) != TYPE_DICTIONARY or (split as Dictionary).is_empty():
		return ""
	var data: Dictionary = split
	return AppLanguage._escape_stray_percent(t("Đã tịch thu %s INK và chia 20% / 80%: %d người tố cáo đúng · %d kiểm duyệt viên đúng · mã đối soát %s.")) % [
		UiKit.token(float(data.get("total_ink", 0.0))),
		int(data.get("reporter_count", 0)),
		int(data.get("moderator_count", 0)),
		str(data.get("reconciliation_id", ""))
	]


static func action_button(text: String, primary: bool = false) -> Button:
	var button := UiKit.wrap_button(text, primary, 10, 0.0)
	button.custom_minimum_size = Vector2(0, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


static func note_field(height: int, placeholder: String) -> TextEdit:
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, height)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text = t(placeholder)
	note.add_theme_font_override("font", UiKit.ui_font())
	note.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	note.add_theme_color_override("font_color", UiKit.INK)
	note.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	note.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	note.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(10, 8, 10, 8)))
	return note


static func info_row(key_text: String, value_text: String) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 2)
	var key := UiKit.label(t(key_text), 8, UiKit.MUTED)
	row.add_child(key)
	var value := UiKit.wrap(value_text, 9, UiKit.INK, true)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.custom_minimum_size = Vector2(0, 0)
	row.add_child(value)
	return row


static func quote_panel(text: String) -> Control:
	var panel := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	box.add_child(UiKit.wrap(text, 9, UiKit.WARN_INK))
	return panel


static func list_panel(lines: Array, color: Color = UiKit.INK_2) -> Control:
	var panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	for raw in lines:
		var line := str(raw).strip_edges()
		if line.is_empty():
			continue
		box.add_child(UiKit.wrap("• " + line, 8, color))
	return panel


static func status_badge(case_data: Dictionary) -> Control:
	var stage := C.stage_of(case_data)
	var text := status_text(case_data)
	if stage == C.STAGE_TRANSLATOR_CHOICE:
		return UiKit.badge(text, UiKit.WARN_INK, UiKit.WARN_BG, true)
	if stage == C.STAGE_AUTHOR_REVIEW:
		return UiKit.badge(text, UiKit.WARN_INK, UiKit.WARN_BG, true)
	if str(case_data.get("status", "")) == C.STATUS_TRANSLATION_CLEARED:
		return UiKit.badge(text, UiKit.OK, UiKit.OK_SOFT, true)
	if str(case_data.get("status", "")) == C.STATUS_CLEAN:
		return UiKit.badge(text, UiKit.OK, UiKit.OK_SOFT, true)
	if str(case_data.get("status", "")) == C.STATUS_TRANSLATION_REMINDED:
		return UiKit.badge(text, UiKit.WARN_INK, UiKit.WARN_BG, true)
	if str(case_data.get("status", "")) == C.STATUS_TRANSLATION_TERMINATED:
		return UiKit.badge(text, UiKit.MUTED, UiKit.PAPER_DEEP, true)
	return UiKit.badge(text, UiKit.ACCENT, UiKit.ACCENT_SOFT, true)


## Thẻ trạng thái vụ việc trong không gian bản dịch của dịch giả (Phụ trách và
## Bản dịch của tôi). Khi đang chờ 72h, thẻ hiện đủ hai nút Chấp nhận / Khiếu nại.
static func translator_case_card(app: Node, case_data: Dictionary, on_done: Callable = Callable(), compact: bool = false) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	if compact:
		box.add_child(status_badge(case_data))
	else:
		var title := UiKit.wrap(story_title(case_data), 12, UiKit.INK, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.custom_minimum_size = Vector2(0, 0)
		box.add_child(title)
		var badges := UiKit.flow()
		badges.add_child(status_badge(case_data))
		box.add_child(badges)
		# Phía dịch giả không hiện danh tính tác giả: lời nhắc và toàn bộ vụ việc
		# được xử lý ẩn danh để không lộ người đứng sau tố cáo.
		box.add_child(UiKit.wrap(t("%s · Chương %d · Tác giả ẩn danh") % [
			lang_label(case_data), int(case_data.get("chapter_index", 1))
		], 8, UiKit.MUTED))
	var remaining := remaining_text(app, case_data)
	if not remaining.is_empty():
		box.add_child(UiKit.wrap(remaining, 8, UiKit.ACCENT, true))
	var note_text := str(case_data.get("note", case_data.get("evidence", ""))).strip_edges()
	if not note_text.is_empty():
		box.add_child(quote_panel(t("Nội dung tố cáo: %s") % note_text))
	var decision := str(case_data.get("author_decision", ""))
	if decision == "remind":
		var reminder := str(case_data.get("decision_note", case_data.get("last_warning_note", ""))).strip_edges()
		var panel := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
		var pbox := VBoxContainer.new()
		pbox.add_theme_constant_override("separation", 3)
		panel.add_child(pbox)
		pbox.add_child(UiKit.label(t("Lời nhắc ẩn danh từ tác giả"), 9, UiKit.WARN_INK, true))
		pbox.add_child(UiKit.wrap(reminder if not reminder.is_empty() else t("Giữ hợp đồng, yêu cầu chỉnh sửa chất lượng bản dịch."), 8, UiKit.INK_2))
		box.add_child(panel)
	elif decision == "terminate":
		box.add_child(UiKit.wrap(t("Hợp đồng đã chấm dứt · ngôn ngữ mở lại cho dịch giả khác. Tiền mở khóa chương trước đó được giữ nguyên."), 8, UiKit.MUTED))
	if is_choice_open(case_data):
		var actions := VBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		var accept := action_button(t("Chấp nhận tố cáo"), false)
		accept.pressed.connect(func() -> void:
			var result: Dictionary = app.report_center.translator_accept_case(str(case_data.get("id", "")))
			app.toast(str(result.get("message", "")))
			if bool(result.get("ok", false)):
				app.refresh_wallet()
			if on_done.is_valid():
				on_done.call()
		)
		actions.add_child(accept)
		var appeal := action_button(t("Khiếu nại · cọc 100 INK"), true)
		appeal.pressed.connect(func() -> void: open_translator_choice(app, str(case_data.get("id", "")), on_done))
		actions.add_child(appeal)
		box.add_child(actions)
		box.add_child(UiKit.wrap(t("Quá 72 giờ không phản hồi, hệ thống tự xác nhận vi phạm và chuyển vụ việc cho tác giả."), 7, UiKit.MUTED))
	return card


## Sheet dịch giả phản hồi: Chấp nhận tố cáo hoặc Khiếu nại cọc 100 INK.
static func open_translator_choice(app: Node, case_id: String, on_done: Callable = Callable()) -> void:
	var case_data: Dictionary = app.report_center.get_case(case_id)
	if case_data.is_empty() or not C.is_translation(case_data):
		app.toast(t("Không tìm thấy vụ việc bản dịch này."))
		return
	if not is_choice_open(case_data):
		app.toast(t("Vụ việc không ở bước chờ dịch giả phản hồi."))
		return
	var sheet: Dictionary = app.open_sheet(t("Thông báo tố cáo bản dịch"), 720.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_theme_constant_override("separation", 8)
	body.add_child(UiKit.tracked(t("HỘI ĐỒNG KIỂM DUYỆT KẾT LUẬN").to_upper(), 7, UiKit.ACCENT, 1))
	body.add_child(UiKit.wrap(story_title(case_data), 16, UiKit.INK, true))
	body.add_child(UiKit.wrap(t("%s · Chương %d · Dịch giả %s") % [
		lang_label(case_data), int(case_data.get("chapter_index", 1)), str(case_data.get("translator", ""))
	], 9, UiKit.MUTED))
	body.add_child(UiKit.wrap(t("Bản dịch bị kết luận ĐÚNG VI PHẠM."), 11, UiKit.WARN_INK, true))
	body.add_child(UiKit.wrap(t("Bạn có 72 giờ để Chấp nhận tố cáo hoặc Khiếu nại. Quá hạn, hệ thống tự xác nhận vi phạm và chuyển vụ việc cho tác giả."), 9, UiKit.INK_2))
	var remaining := remaining_text(app, case_data)
	if not remaining.is_empty():
		body.add_child(UiKit.wrap(remaining, 9, UiKit.ACCENT, true))
	var note_text := str(case_data.get("note", case_data.get("evidence", ""))).strip_edges()
	if not note_text.is_empty():
		body.add_child(quote_panel(t("Nội dung tố cáo: %s") % note_text))
	var terms := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var terms_box := VBoxContainer.new()
	terms_box.add_theme_constant_override("separation", 3)
	terms.add_child(terms_box)
	terms_box.add_child(UiKit.wrap(t("Khiếu nại cọc 100 INK. Thắng: hoàn đủ 100 INK và xóa trạng thái vi phạm. Thua: tịch thu 100 INK, chia 20% cho người tố cáo đúng và 80% cho kiểm duyệt viên đúng theo trọng số cấp bậc, rồi chuyển vụ việc cho tác giả."), 8, UiKit.INK_2))
	terms_box.add_child(UiKit.wrap(t("Tiền mở khóa chương trước đó được giữ nguyên cho dịch giả, không thu hồi."), 8, UiKit.MUTED))
	body.add_child(terms)
	body.add_child(UiKit.label(t("Ghi chú khiếu nại (tối thiểu 12 ký tự)"), 8, UiKit.MUTED))
	var note := note_field(96, "Nêu đoạn cần đối chiếu và vì sao bản dịch không vi phạm…")
	body.add_child(note)
	var error := UiKit.wrap("", 8, UiKit.WARN_INK)
	body.add_child(error)
	var accept := action_button(t("Chấp nhận tố cáo"), false)
	accept.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.translator_accept_case(case_id)
		if not bool(result.get("ok", false)):
			error.text = str(result.get("message", t("Không thể chấp nhận tố cáo.")))
			return
		app.refresh_wallet()
		app._close_sheets()
		app.toast(str(result.get("message", "")))
		if on_done.is_valid():
			on_done.call()
	)
	footer.add_child(accept)
	var appeal := action_button(t("Gửi khiếu nại · giữ 100 INK"), true)
	appeal.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.file_translation_appeal(case_id, note.text)
		if not bool(result.get("ok", false)):
			error.text = str(result.get("message", t("Không thể gửi khiếu nại.")))
			return
		app.refresh_wallet()
		app._close_sheets()
		app.toast(str(result.get("message", "")))
		if on_done.is_valid():
			on_done.call()
	)
	footer.add_child(appeal)
	var cancel := UiKit.ghost_button(t("Để sau"), 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


## Sheet tác giả xử lý: quá trình tố cáo đầy đủ, cọc 20%/80% và luôn đủ hai nút
## Nhắc nhở / Chấm dứt hợp đồng khi vụ việc đang chờ quyết định.
static func open_author_case(app: Node, case_id: String, on_done: Callable = Callable()) -> void:
	var case_data: Dictionary = app.report_center.get_case(case_id)
	if case_data.is_empty() or not C.is_translation(case_data):
		app.toast(t("Không tìm thấy vụ việc bản dịch này."))
		return
	var sheet: Dictionary = app.open_sheet(t("Xử lý tố cáo bản dịch"), 780.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_theme_constant_override("separation", 8)
	body.add_child(UiKit.tracked(t("DỊCH THUẬT / SÁNG TÁC · BẢN DỊCH").to_upper(), 7, UiKit.ACCENT, 1))
	body.add_child(UiKit.wrap(story_title(case_data), 16, UiKit.INK, true))
	body.add_child(UiKit.wrap(t("%s · Chương %d · Dịch giả %s") % [
		lang_label(case_data), int(case_data.get("chapter_index", 1)), str(case_data.get("translator", ""))
	], 9, UiKit.MUTED))
	var info := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 4)
	info.add_child(info_box)
	info_box.add_child(info_row(t("Trạng thái"), status_text(case_data)))
	var reports: Variant = app.report_center
	info_box.add_child(info_row(t("Người tố cáo"), t("%d độc giả đã cọc 20 INK") % int(reports.reporter_count(case_data, true))))
	info_box.add_child(info_row(t("Phiếu kiểm duyệt"), t("%d phiếu Cấp 1 · %d phiếu xét lại") % [
		reports.l1_votes(case_data).size(), reports.review_votes(case_data).size()
	]))
	var remaining := remaining_text(app, case_data)
	if not remaining.is_empty():
		info_box.add_child(info_row(t("Thời hạn"), remaining))
	if str(case_data.get("translator_decision", "")) == "timeout":
		info_box.add_child(info_row(t("Phản hồi dịch giả"), t("Quá 72 giờ · tự xác nhận vi phạm")))
	elif str(case_data.get("translator_decision", "")) == "accepted":
		info_box.add_child(info_row(t("Phản hồi dịch giả"), t("Chấp nhận tố cáo")))
	elif str(case_data.get("translator_decision", "")) == "appealed":
		info_box.add_child(info_row(t("Phản hồi dịch giả"), t("Đã khiếu nại · khiếu nại thất bại")))
	body.add_child(info)
	var note_text := str(case_data.get("note", case_data.get("evidence", ""))).strip_edges()
	body.add_child(UiKit.label(t("Nội dung tố cáo"), 9, UiKit.MUTED))
	body.add_child(quote_panel(note_text if not note_text.is_empty() else t("Không có nội dung kèm theo.")))
	var lines := timeline_lines(app, case_data, 30)
	body.add_child(UiKit.label(t("Quá trình xử lý tố cáo"), 9, UiKit.MUTED))
	body.add_child(list_panel(lines))
	var split_text := deposit_split_text(case_data)
	if not split_text.is_empty():
		body.add_child(UiKit.wrap(split_text, 8, UiKit.GOLD, true))
	var decision := str(case_data.get("author_decision", ""))
	if decision.is_empty():
		body.add_child(UiKit.label(t("Hai lựa chọn của tác giả"), 9, UiKit.MUTED))
		body.add_child(UiKit.wrap(t("Nhắc nhở gửi lời nhắc ẩn danh, giữ hợp đồng và hoàn 100 INK cọc. Chấm dứt thu hồi quyền dịch trên tác phẩm này ở ngôn ngữ này, mở lại suất cho dịch giả khác và không hoàn tiền mở chương."), 8, UiKit.INK_2))
		var note := note_field(84, "Ghi chú gửi dịch giả (không bắt buộc)…")
		body.add_child(note)
		var error := UiKit.wrap("", 8, UiKit.WARN_INK)
		body.add_child(error)
		var remind := action_button(t("Nhắc nhở"), false)
		remind.pressed.connect(func() -> void:
			var result: Dictionary = app.report_center.author_translation_decision(case_id, "remind", note.text)
			if not bool(result.get("ok", false)):
				error.text = str(result.get("message", t("Không thể xử lý báo cáo này.")))
				return
			app.refresh_wallet()
			app._close_sheets()
			app.toast(str(result.get("message", "")))
			if on_done.is_valid():
				on_done.call()
		)
		footer.add_child(remind)
		var terminate := action_button(t("Chấm dứt hợp đồng"), true)
		terminate.pressed.connect(func() -> void:
			var result: Dictionary = app.report_center.author_translation_decision(case_id, "terminate", note.text)
			if not bool(result.get("ok", false)):
				error.text = str(result.get("message", t("Không thể xử lý báo cáo này.")))
				return
			app.refresh_wallet()
			app._close_sheets()
			app.toast(str(result.get("message", "")))
			if on_done.is_valid():
				on_done.call()
		)
		footer.add_child(terminate)
	else:
		var decided := str(case_data.get("decision_note", "")).strip_edges()
		if not decided.is_empty():
			body.add_child(UiKit.wrap(t("Ghi chú quyết định: %s") % decided, 8, UiKit.INK_2))
	var close := UiKit.ghost_button(t("Đóng"), 9)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


static func is_contact_translator(app: Node, case_data: Dictionary) -> bool:
	var translator_id := str(case_data.get("translator_user_id", "")).strip_edges()
	if translator_id.is_empty():
		return false
	return translator_id == str(app.report_center.current_user_id)


static func author_decision_pending(case_data: Dictionary) -> bool:
	if C.stage_of(case_data) != C.STAGE_AUTHOR_REVIEW:
		return false
	return str(case_data.get("author_decision", "")).is_empty()


## Sheet chi tiết dùng chung cho trung tâm kiểm duyệt: đọc đủ lưu trình xử lý và
## chỉ hiện nút hành động đúng vai (dịch giả 72h / tác giả 2 lựa chọn).
static func open_case_detail(app: Node, case_id: String, on_done: Callable = Callable()) -> void:
	var case_data: Dictionary = app.report_center.get_case(case_id)
	if case_data.is_empty() or not C.is_translation(case_data):
		app.toast(t("Không tìm thấy vụ việc bản dịch này."))
		return
	if not app.report_center.can_view_private_details(case_data):
		app.toast(t("Chi tiết vụ việc chỉ dành cho tác giả, dịch giả liên quan và hội đồng được giao."))
		return
	var sheet: Dictionary = app.open_sheet(story_title(case_data), 760.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_theme_constant_override("separation", 8)
	body.add_child(UiKit.tracked(t("TỐ CÁO BẢN DỊCH · TRUNG TÂM KIỂM DUYỆT").to_upper(), 7, UiKit.ACCENT, 1))
	var title := UiKit.wrap(story_title(case_data), 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(0, 0)
	body.add_child(title)
	var badges := UiKit.flow()
	badges.add_child(status_badge(case_data))
	body.add_child(badges)
	var author_text := t("Tác giả ẩn danh") if is_contact_translator(app, case_data) else str(case_data.get("author", t("Tác giả")))
	body.add_child(UiKit.wrap(t("%s · Chương %d · Dịch giả %s · Tác giả %s") % [
		lang_label(case_data), int(case_data.get("chapter_index", 1)),
		str(case_data.get("translator", t("Dịch giả"))), author_text
	], 9, UiKit.MUTED))
	var info := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 4)
	info.add_child(info_box)
	var reports: Variant = app.report_center
	info_box.add_child(info_row(t("Định dạng"), t("%s · 100%% chữ/tranh, không audio") % str(case_data.get("work_format", ""))))
	info_box.add_child(info_row(t("Người tố cáo"), t("%d độc giả đã cọc 20 INK") % int(reports.reporter_count(case_data, true))))
	info_box.add_child(info_row(t("Phiếu kiểm duyệt"), t("%d phiếu Cấp 1 · %d phiếu xét lại") % [
		reports.l1_votes(case_data).size(), reports.review_votes(case_data).size()
	]))
	var remaining := remaining_text(app, case_data)
	if not remaining.is_empty():
		info_box.add_child(info_row(t("Thời hạn"), remaining))
	var translator_decision := str(case_data.get("translator_decision", ""))
	if not translator_decision.is_empty():
		var decision_text := t("Quá 72 giờ · tự xác nhận vi phạm")
		if translator_decision == "accepted":
			decision_text = t("Chấp nhận tố cáo")
		elif translator_decision == "appealed":
			decision_text = t("Đã khiếu nại")
		info_box.add_child(info_row(t("Phản hồi dịch giả"), decision_text))
	var author_decision := str(case_data.get("author_decision", ""))
	if not author_decision.is_empty():
		info_box.add_child(info_row(t("Quyết định tác giả"), t("Nhắc nhở · giữ hợp đồng") if author_decision == "remind" else t("Chấm dứt hợp đồng")))
	body.add_child(info)
	var note_text := str(case_data.get("note", case_data.get("evidence", ""))).strip_edges()
	body.add_child(UiKit.label(t("Nội dung tố cáo"), 9, UiKit.MUTED))
	body.add_child(quote_panel(note_text if not note_text.is_empty() else t("Không có nội dung kèm theo.")))
	if app.report_center.can_view_reporter_details(case_data):
		body.add_child(ReportCenterComponents.new(app).reports_detail_button(case_data))
	var lines := timeline_lines(app, case_data, 40)
	body.add_child(UiKit.label(t("Quá trình xử lý tố cáo"), 9, UiKit.MUTED))
	body.add_child(list_panel(lines))
	var split_text := deposit_split_text(case_data)
	if not split_text.is_empty():
		body.add_child(UiKit.wrap(split_text, 8, UiKit.GOLD, true))
	if is_contact_translator(app, case_data) and is_choice_open(case_data):
		var choice := action_button(t("Chấp nhận / Khiếu nại · cọc 100 INK"), true)
		choice.pressed.connect(func() -> void: open_translator_choice(app, case_id, on_done))
		footer.add_child(choice)
	elif app.report_center.is_author_of(case_data) and author_decision_pending(case_data):
		var decide := action_button(t("Xử lý: Nhắc nhở / Chấm dứt hợp đồng"), true)
		decide.pressed.connect(func() -> void: open_author_case(app, case_id, on_done))
		footer.add_child(decide)
	var close := UiKit.ghost_button(t("Đóng"), 9)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)
