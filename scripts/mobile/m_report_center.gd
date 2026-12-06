class_name MReportCenterView
extends Control

const STATUS_FILTERS_LOCAL := ["Tất cả", "Đang gom", "Quá hạn", "Cấp 1", "Chờ dịch giả", "Chờ tác giả", "Xét lại", "Đã gỡ", "Đã chốt"]

var app: Control
var state: ReportCenterState
var components: ReportCenterComponents
var widget: ModeratorProfileWidget
var tab := "cases"
var status_filter := "Tất cả"
var reason_filter := "Tất cả"
var page_scroll: ScrollContainer
var submit_form: Dictionary = {}
var vote_form: Dictionary = {}
var appeal_form: Dictionary = {}
var _render_queued := false
var content_host: Control
var external_refresh: Callable


func build(p_app: Control) -> void:
	app = p_app
	state = app.report_center
	state.set_current_user(str(app.current_user_id))
	state.sync_from_store()
	state.process_due()
	components = ReportCenterComponents.new(app)
	widget = ModeratorProfileWidget.new(app)
	_build_shell()
	if not state.changed.is_connected(_on_data_changed):
		state.changed.connect(_on_data_changed)
	if app.moderator_rank != null and not app.moderator_rank.changed.is_connected(_on_rank_changed):
		app.moderator_rank.changed.connect(_on_rank_changed)
	_render()


func open_submit_flow() -> void:
	_open_submit_modal()


func open_case_detail_flow(case_id: String) -> void:
	_open_detail_modal(case_id)


func _build_shell() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 18)
	head_wrap.add_theme_constant_override("margin_right", 18)
	head_wrap.add_theme_constant_override("margin_top", 2)
	head_wrap.add_theme_constant_override("margin_bottom", 6)
	head_wrap.add_child(_header())
	root.add_child(head_wrap)
	content_host = Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content_host)


func _header() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(func() -> void: app.go_back())
	stack.add_child(back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Trung tâm tố cáo", 25, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(ExplainComponents.info_button(app, "report"))
	stack.add_child(row)
	return stack


func _on_data_changed() -> void:
	_queue_render()


func _on_rank_changed() -> void:
	_queue_render()


func _queue_render() -> void:
	if content_host == null:
		if external_refresh.is_valid():
			external_refresh.call()
		return
	if _render_queued:
		return
	_render_queued = true
	await get_tree().process_frame
	_render_queued = false
	if is_instance_valid(self):
		_render()


func _render() -> void:
	if content_host == null:
		if external_refresh.is_valid():
			external_refresh.call()
		return
	if not app.store.role_allows("moderate"):
		_render_role_gate()
		return
	var cert_reason := state.cert_lock_reason()
	if not cert_reason.is_empty():
		_render_cert_gate(cert_reason)
		return
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in content_host.get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 4, 30)
	content_host.add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(components.tab_bar(tab, _set_tab))
	if tab != "rank" and widget.has_banner():
		col.add_child(widget.rank_change_banner(_queue_render))
	match tab:
		"shifts":
			_render_shifts(col)
		"rank":
			_render_rank(col)
		"stats":
			_render_stats(col)
		_:
			_render_cases(col)
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _render_role_gate() -> void:
	for child in content_host.get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 4, 30)
	content_host.add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Cần huy hiệu Độc giả", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(MobileUi.role_badge(app.store.account_role(), 6))
	box.add_child(head)
	box.add_child(UiKit.wrap("Bạn đang ở vai %s. Trung tâm tố cáo, phiếu kiểm duyệt và xét cấp chỉ mở cho Độc giả thuần tuý; tác giả và dịch giả bị khoá để tránh xung đột lợi ích." % app.store.role_name(), 9, UiKit.INK_2))
	for entry in app.store.role_unlocks("reader"):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiKit.label("✓", 9, UiKit.OK, true))
		line.add_child(UiKit.wrap(str(entry), 9, UiKit.INK_2))
		box.add_child(line)
	col.add_child(card)
	col.add_child(UiKit.wrap("Huy hiệu Tác giả hoặc Dịch giả hiện có sẽ tự động khóa quyền kiểm duyệt để chống xung đột lợi ích.", 8, UiKit.MUTED))


func _render_cert_gate(reason: String) -> void:
	for child in content_host.get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 4, 30)
	content_host.add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Cần Chứng chỉ Kiểm duyệt viên", 15, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UI.status_pill("CHƯA ĐẠT", "danger", 8))
	box.add_child(head)
	box.add_child(UiKit.wrap(reason, 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Bài thi gồm 12 mục / 100 điểm: Nhóm A quy chế tố cáo 5 câu × 7đ (35%), Nhóm B kinh tế INK 5 câu × 7đ (35%), Nhóm C thẩm định 2 hồ sơ × 15đ (30%). Đạt từ 80/100 và không vi phạm câu điểm liệt (lộ ẩn danh, bỏ qua xung đột vai trò, ủng hộ in INK ảo) mới được cấp chứng chỉ.", 9, UiKit.INK_2))
	var btn := UiKit.button("Thi cấp Chứng chỉ Kiểm duyệt viên", true, 10)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void: app.open_moderator_cert())
	box.add_child(btn)
	col.add_child(card)
	col.add_child(UiKit.wrap("Bài thi miễn phí, không phát INK. Chứng chỉ ghi rõ các ngôn ngữ bản địa đã đạt để phân ca đúng ngôn ngữ; trượt phải chờ 72 giờ.", 8, UiKit.MUTED))


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _set_tab(key: String) -> void:
	tab = key
	_render()


# ---------------------------------------------------------------- tab: vụ việc

func _render_cases(col: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("%d hồ sơ" % state.cases.size(), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var submit := UiKit.ghost_button("Gửi tố cáo · 20 INK", 8)
	submit.pressed.connect(_open_submit_modal)
	head.add_child(submit)
	col.add_child(head)
	col.add_child(UI.rule_note("Cọc 20 INK · số người tố cáo không giới hạn; ngôn ngữ nội dung cần đủ 20 kiểm duyệt viên ACTIVE để Trung tâm hoạt động, chưa đủ thì đơn treo 'chờ mở Trung tâm' và chưa thu cọc; hết cửa sổ 30 ngày, đủ từ 5 độc giả khác nhau trở lên thì vụ vào hội đồng mù Cấp 1; chưa đủ 5 thì hoàn 100% cọc.", "info"))
	col.add_child(_filter_strip(STATUS_FILTERS_LOCAL, status_filter, func(key: String) -> void:
		status_filter = key
		_render()
	))
	col.add_child(_filter_strip(ReportCenterTypes.REASON_FILTERS, reason_filter, func(key: String) -> void:
		reason_filter = key
		_render()
	))

	var rows: Array = _filtered_cases()
	col.add_child(components.section_head("Hồ sơ theo lưu trình", "%d vụ" % rows.size()))
	if rows.is_empty():
		col.add_child(components.empty_state("Không có vụ khớp bộ lọc", "Đổi bộ lọc trạng thái hoặc nhóm lỗi để xem các vụ khác."))
		return
	for case_data in rows:
		var case_id := str(case_data.get("id", ""))
		var action: Dictionary = _case_primary_action(case_data)
		var main_text := str(action.get("text", "Xem lưu trình"))
		var callback: Callable = action.get("callback", Callable())
		col.add_child(components.case_card(case_data, main_text, callback, func() -> void: _open_detail_modal(case_id), true))


func _filtered_cases() -> Array:
	var rows: Array = []
	for case_data in state.cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if bool(case_data.get("archived_after_clean", false)):
			continue
		if reason_filter != "Tất cả" and not state.case_has_reason(case_data, reason_filter):
			continue
		if status_filter == "Tất cả" and str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED:
			continue
		if status_filter != "Tất cả" and not _matches_status(case_data, status_filter):
			continue
		rows.append(case_data)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _urgency(a) < _urgency(b)
	)
	return rows


func _matches_status(case_data: Dictionary, key: String) -> bool:
	var stage := state.case_stage(case_data)
	var expired := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED
	var dismissed := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED
	match key:
		"Đang gom":
			return stage == ReportCenterTypes.STAGE_COLLECT and not expired
		"Quá hạn":
			return expired
		"Cấp 1":
			return stage == ReportCenterTypes.STAGE_L1
		"Chờ dịch giả":
			return stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE
		"Chờ tác giả":
			return stage == ReportCenterTypes.STAGE_APPEAL or stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW
		"Xét lại":
			return stage == ReportCenterTypes.STAGE_REVIEW
		"Đã gỡ":
			return dismissed
		"Đã chốt":
			return stage == ReportCenterTypes.STAGE_DONE and not expired and not dismissed
	return true


func _urgency(case_data: Dictionary) -> int:
	if ReportCenterTypes.is_resolved(case_data):
		return 4102444800
	var deadline := state._stage_deadline(case_data)
	return deadline if deadline > 0 else 4102444800


func _case_primary_action(case_data: Dictionary) -> Dictionary:
	var case_id := str(case_data.get("id", ""))
	if ReportCenterTypes.is_resolved(case_data):
		if ReportCenterTypes.is_translation(case_data):
			return {"text": "Xem kết luận xử lý", "callback": func() -> void: _open_detail_modal(case_id)}
		return {"text": "Xem kết luận & chia INK", "callback": func() -> void: _open_detail_modal(case_id)}
	if ReportCenterTypes.is_translation(case_data):
		if TranslationCaseUI.is_contact_translator(app, case_data) and TranslationCaseUI.is_choice_open(case_data):
			return {"text": "Chấp nhận / Khiếu nại · 72h", "callback": func() -> void: TranslationCaseUI.open_translator_choice(app, case_id, _render)}
		if state.is_author_of(case_data) and TranslationCaseUI.author_decision_pending(case_data):
			return {"text": "Nhắc nhở / Chấm dứt hợp đồng", "callback": func() -> void: TranslationCaseUI.open_author_case(app, case_id, _render)}
		return {"text": "Xem lưu trình tố cáo bản dịch", "callback": func() -> void: _open_detail_modal(case_id)}
	if state.is_author_of(case_data) and state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and _appeal_open(case_data):
		return {"text": "Khiếu nại · cọc 100 INK", "callback": func() -> void: _open_appeal_modal(case_id)}
	if state.can_vote_case(case_id):
		var tier := _vote_tier_for(case_data)
		return {"text": "Bỏ phiếu Cấp %d" % tier, "callback": func() -> void: _open_vote_modal(case_id)}
	return {"text": "Xem lưu trình xử lý", "callback": func() -> void: _open_detail_modal(case_id)}


func _appeal_open(case_data: Dictionary) -> bool:
	var appeal: Dictionary = state.appeal_of(case_data)
	var deadline := int(appeal.get("deadline", 0))
	return str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN and deadline > int(Time.get_unix_time_from_system())


func _short_title(text: String, max_chars: int) -> String:
	if text.length() <= max_chars:
		return text
	return text.substr(0, max_chars - 1).strip_edges() + "…"


## Cấp của phiếu sắp bỏ: với hội đồng mù lấy đúng cấp của suất được phân,
# các phiên khác giữ theo review_vote_tier.
func _vote_tier_for(case_data: Dictionary) -> int:
	var slot: Dictionary = state.panel_open_slot_for(case_data, state.current_user_id)
	if not slot.is_empty():
		return int(slot.get("tier", 1))
	return maxi(1, state.review_vote_tier(case_data))


func _render_shifts(col: VBoxContainer) -> void:
	var lock_reason := state.moderation_notice()
	var languages := state.certified_languages()
	var language_text := "chưa có ngôn ngữ trong chứng chỉ"
	if not languages.is_empty():
		var names: Array = []
		for code in languages:
			names.append(ModeratorCertTypes.language_short(str(code)))
		language_text = " · ".join(PackedStringArray(names))
	if not lock_reason.is_empty():
		col.add_child(components.info_card("TÀI KHOẢN KHÔNG ĐƯỢC DUYỆT", lock_reason))
	else:
		col.add_child(components.info_card("CA THEO NGÔN NGỮ CHỨNG CHỈ", "Hệ thống chỉ giao những vụ việc thuộc ngôn ngữ bạn đã đạt chứng chỉ kiểm duyệt: %s. Phiếu Cấp 1 mở theo hội đồng mù: hết cửa sổ 30 ngày với tối thiểu 5 độc giả, hệ thống tự suất %d%% Cấp 1 · %d%% Cấp 2 · %d%% Cấp 3 (floor) vào Ca của tôi, mỗi suất hạn %dh; trễ hạn bị treo Ca 7 ngày (cộng dồn tối đa %d ngày) và suất chuyển người khác, tối đa %d lần/vụ. Phiếu Cấp 2 & 3 mở khi tác giả khiếu nại bằng cọc 100 INK. Mã C1/C2/C3 thay cho tên thật; người tố cáo và kiểm duyệt viên đều ẩn danh." % [language_text, int(ReportCenterTypes.PANEL_TIER1_RATIO * 100), int(ReportCenterTypes.PANEL_TIER2_RATIO * 100), int(ReportCenterTypes.PANEL_TIER3_RATIO * 100), ReportCenterTypes.PANEL_ASSIGNMENT_HOURS, ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS, ReportCenterTypes.PANEL_MAX_REASSIGNMENTS], UiKit.PAPER_2, UiKit.LINE, UiKit.ACCENT))

	var shifts: Array = state.my_shift_cases()
	col.add_child(components.section_head("Ca được giao cho tôi", "%d ca · %s" % [shifts.size(), ReportCenterTypes.tier_short(state.current_tier())]))
	if shifts.is_empty():
		var body := "Không có vụ nào đang mở ở %s thuộc ngôn ngữ %s. Ca Cấp 1 xuất hiện sau khi hết cửa sổ 30 ngày với tối thiểu 5 độc giả tố cáo; ca xét lại xuất hiện khi có khiếu nại cần hội đồng." % [ReportCenterTypes.tier_short(state.current_tier()), language_text]
		if not state.can_moderate():
			body = "Tài khoản mang huy hiệu Tác giả hoặc Dịch giả không nhận ca kiểm duyệt. Đổi sang tài khoản độc giả thuần túy để thử vai trò này."
		elif languages.is_empty():
			body = "Chứng chỉ kiểm duyệt chưa ghi ngôn ngữ bản địa nào. Cập nhật chứng chỉ để hệ thống giao ca phù hợp."
		col.add_child(components.empty_state("Chưa có ca phù hợp", body))
	else:
		for case_data in shifts:
			var case_id := str(case_data.get("id", ""))
			var tier := _vote_tier_for(case_data)
			col.add_child(components.case_card(
				case_data,
				"Đối chiếu & bỏ phiếu Cấp %d" % tier,
				func() -> void: _open_vote_modal(case_id),
				func() -> void: _open_detail_modal(case_id),
				true
			))

	var shift_ids := {}
	for case_data in shifts:
		shift_ids[str(case_data.get("id", ""))] = true
	var finishing: Array = []
	for case_data in state.open_assignment_cases():
		if not shift_ids.has(str(case_data.get("id", ""))):
			finishing.append(case_data)
	if not finishing.is_empty():
		col.add_child(components.section_head("Ca đang mở cần hoàn tất", "%d ca" % finishing.size()))
		for case_data in finishing:
			var finish_id := str(case_data.get("id", ""))
			col.add_child(components.case_card(
				case_data,
				"Hoàn tất phiếu Cấp %d" % maxi(1, state.review_vote_tier(case_data)),
				func() -> void: _open_vote_modal(finish_id),
				func() -> void: _open_detail_modal(finish_id),
				true
			))

	var pending: Array = state.my_active_votes()
	col.add_child(components.section_head("Phiếu đã gửi", "%d phiếu" % pending.size()))
	if pending.is_empty():
		col.add_child(components.empty_state("Chưa có phiếu đang chờ", "Phiếu của bạn xuất hiện ở đây cùng cọc kiểm duyệt cho tới khi phiên chốt kết luận."))
	else:
		for case_data in pending:
			var pending_id := str(case_data.get("id", ""))
			var vote: Dictionary = state.my_vote_in(case_data)
			col.add_child(components.case_card(
				case_data,
				"Xem tiến độ hội đồng",
				func() -> void: _open_detail_modal(pending_id),
				func() -> void: _open_detail_modal(pending_id),
				true
			))
			col.add_child(UiKit.wrap("Phiếu của bạn: %s · %s · cọc %s INK đang giữ." % [ReportCenterTypes.verdict_label(str(vote.get("verdict", ""))), ModeratorRankEngine.public_vote_label(vote, pending_id), UiKit.token(float(vote.get("stake_ink", 0.0)))], 7, UiKit.MUTED))


# ---------------------------------------------------------------- tab: cấp bậc

func _render_rank(col: VBoxContainer) -> void:
	col.add_child(components.section_head("Cấp bậc & uy tín kiểm duyệt"))
	col.add_child(widget.rank_progression_card(false))
	if widget.has_banner():
		col.add_child(widget.rank_change_banner(_queue_render))
	col.add_child(UI.rule_note("Cấp 1 → 2: 15 ca, ≥80% chính xác, ≥80% trượt 15 ca, ≥90% đúng hạn. Cấp 2 → 3: 35 ca (15 ca ở Cấp 2), ≥88%, ≥86% trượt 15 ca, ≥95% đúng hạn. Hạ cấp khi Cấp 3 dưới 82% / 84%, Cấp 2 dưới 75% / 76%.", "warning"))


# ---------------------------------------------------------------- tab: thống kê

func _render_stats(col: VBoxContainer) -> void:
	var completed: Array = state.my_completed_cases()
	col.add_child(components.section_head("Ca đã hoàn thành", "%d ca" % completed.size()))
	if completed.is_empty():
		col.add_child(components.empty_state("Chưa hoàn thành ca nào", "Ca bạn đã bỏ phiếu và đã chốt kết luận sẽ được liệt kê tại đây."))
	else:
		for case_data in completed:
			var done_id := str(case_data.get("id", ""))
			var vote: Dictionary = state.my_vote_in(case_data)
			col.add_child(components.case_card(case_data, "Xem kết luận", func() -> void: _open_detail_modal(done_id), func() -> void: _open_detail_modal(done_id), true))
			col.add_child(UiKit.wrap("Phiếu của bạn: %s · %s" % [ReportCenterTypes.verdict_label(str(vote.get("verdict", ""))), ModeratorRankEngine.public_vote_label(vote, done_id)], 7, UiKit.MUTED))

	var wallet: Variant = app.wallet_state
	if wallet != null and wallet.has_method("recovery_debt_for"):
		var my_id := str(wallet.call("local_user_id"))
		var debt := float(wallet.call("recovery_debt_for", my_id))
		if debt > 0.0:
			col.add_child(components.section_head("Nghĩa vụ thu hồi", "%s INK" % UiKit.token(debt)))
			col.add_child(UiKit.wrap("Phần hoàn tiền mở khóa cho độc giả vượt quá quỹ phạt được ghi nợ cho tài khoản vi phạm. Hệ thống tự trích từ khoản INK nhận được sau này cho tới khi đủ và không in thêm INK.", 8, UiKit.INK_2))
			for row in wallet.recovery_debts:
				if typeof(row) != TYPE_DICTIONARY:
					continue
				var item: Dictionary = row
				if str(item.get("payer_user_id", "")) != my_id:
					continue
				var left := snappedf(float(item.get("amount_ink", 0.0)) - float(item.get("settled_ink", 0.0)), 0.01)
				if left <= 0.0:
					continue
				col.add_child(UiKit.wrap("• %s · còn %s INK" % [str(item.get("story_title", "Tác phẩm")), UiKit.token(left)], 8, UiKit.WARN_INK))


func _filter_strip(options: Array, current: String, on_pick: Callable) -> Control:
	var strip := UiKit.hscroll(30)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	strip.add_child(row)
	for option in options:
		var key := str(option)
		var chip := UiKit.chip(key, key == current, 8)
		chip.pressed.connect(func() -> void: on_pick.call(key))
		row.add_child(chip)
	return strip


# ---------------------------------------------------------------- form dùng chung

func _field_label(text: String) -> Control:
	return UiKit.label(text, 9, UiKit.MUTED)


func _line_edit(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.custom_minimum_size = Vector2(0, 38)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_color_override("caret_color", UiKit.ACCENT)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	return input


func _text_area(placeholder: String, height: float) -> TextEdit:
	var area := TextEdit.new()
	area.placeholder_text = placeholder
	area.custom_minimum_size = Vector2(0, height)
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_override("font", UiKit.serif_font())
	area.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
	area.add_theme_color_override("font_color", UiKit.INK)
	area.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	area.add_theme_color_override("caret_color", UiKit.ACCENT)
	area.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	area.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	return area


func _choice_chips(labels: Array, values: Array, current: String, on_pick: Callable) -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for index in values.size():
		var value := str(values[index])
		var chip := UiKit.chip(str(labels[index]), value == current, 8)
		chip.pressed.connect(func() -> void: on_pick.call(value))
		flow.add_child(chip)
	return flow


func _submit_button(text: String) -> Button:
	var button := UiKit.button(text, true, 12)
	button.custom_minimum_size = Vector2(0, 44)
	return button


func _deposit_block() -> Control:
	var wrapper := VBoxContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("separation", 5)
	wrapper.add_child(UiKit.wrap("Thiếu INK? Nạp thêm vào ví để tiếp tục thao tác.", 7, UiKit.MUTED))
	var deposit_button := UiKit.ghost_button("Nạp thêm INK", 10)
	deposit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deposit_button.pressed.connect(func() -> void: app.open_wallet_deposit())
	wrapper.add_child(deposit_button)
	return wrapper


# ---------------------------------------------------------------- form: gửi tố cáo

func _open_submit_modal() -> void:
	submit_form = {
		"story_index": 0,
		"reason": str(ReportCenterTypes.REASONS[0]),
		"scope": "story",
		"evidence": "",
		"chapters": "",
		"blocked": ""
	}
	app.wallet_state.sync_pi_from_store()
	_refresh_submit_form()


func _reportable_stories() -> Array:
	var rows: Array = []
	for story in app.store.stories:
		if typeof(story) != TYPE_DICTIONARY:
			continue
		if str(story.get("id", "")).is_empty():
			continue
		rows.append(story)
	return rows


func _submit_blocked_reason(story: Dictionary, reason: String) -> String:
	var origin := StoryOriginEngine.origin_of_story(story)
	if not StoryOriginEngine.reason_allowed(origin, reason):
		return StoryOriginEngine.blocked_reason_text(origin, reason)
	return state.report_block_reason(str(story.get("id", "")), reason)


func _refresh_submit_form() -> void:
	if submit_form.is_empty():
		return
	var stories := _reportable_stories()
	var sheet: Dictionary = app.open_sheet("Gửi tố cáo · cọc 20 INK", 660.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	if stories.is_empty():
		box.add_child(components.empty_state("Chưa có tác phẩm để tố cáo", "Thư viện chưa có truyện nào để đối chiếu."))
		return
	var index := clampi(int(submit_form.get("story_index", 0)), 0, stories.size() - 1)
	submit_form["story_index"] = index
	var story: Dictionary = stories[index]
	var reason := str(submit_form.get("reason", ""))
	if not StoryOriginEngine.reason_allowed(StoryOriginEngine.origin_of_story(story), reason):
		reason = str(StoryOriginEngine.reasons_for_story(story)[0])
	submit_form["reason"] = reason
	var scope := str(submit_form.get("scope", "story"))
	submit_form["blocked"] = _submit_blocked_reason(story, reason)
	var hint := UiKit.wrap("", 7, UiKit.MUTED)
	var submit_button := _submit_button("Gửi tố cáo · cọc 20 INK")

	box.add_child(components.info_card(
		"VÍ HIỆN TẠI · INK KHẢ DỤNG",
		"Khả dụng %s INK · đang khóa %s INK. Mỗi lượt tố cáo khóa 20 INK trong cửa sổ 30 ngày; số người tố cáo không giới hạn. Hết cửa sổ 30 ngày, từ 5 độc giả trở lên mới chuyển Trung tâm tố cáo; chưa đủ 5 thì hoàn 100%%." % [UiKit.token(state.wallet_available()), UiKit.token(state.wallet_locked())],
		UiKit.PAPER_2,
		UiKit.LINE,
		UiKit.ACCENT
	))

	box.add_child(_field_label("Tác phẩm bị tố cáo"))
	var strip := UiKit.hscroll(34)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	strip.add_child(row)
	for story_index in stories.size():
		var item: Dictionary = stories[story_index]
		var picked := story_index
		var chip := UiKit.chip(_short_title(str(item.get("title", "Tác phẩm")), 22), picked == index, 8)
		chip.pressed.connect(func() -> void:
			submit_form["story_index"] = picked
			_refresh_submit_form()
		)
		row.add_child(chip)
	box.add_child(strip)
	box.add_child(UiKit.label("Tác giả: %s" % str(story.get("author", "Tác giả")), 7, UiKit.MUTED))
	box.add_child(StoryOriginComponents.source_card(story, true))

	box.add_child(_field_label("Nhóm lỗi bản gốc"))
	var picker := StoryOriginComponents.origin_reason_picker(StoryOriginEngine.origin_of_story(story), reason, func(code: String) -> void:
		submit_form["reason"] = code
		_refresh_submit_form()
	)
	box.add_child(picker["root"])

	if reason == StoryOriginEngine.REASON_OTHER:
		box.add_child(_field_label("Lý do tố cáo của bạn · tối thiểu 8 ký tự"))
		var custom_input := _line_edit(str(submit_form.get("custom_reason", "")))
		custom_input.placeholder_text = "Nêu rõ hành vi vi phạm mà các nhóm lỗi trên chưa bao quát…"
		custom_input.text_changed.connect(func(text: String) -> void:
			submit_form["custom_reason"] = text
			_update_submit_state(hint, submit_button)
		)
		box.add_child(custom_input)

	box.add_child(_field_label("Phạm vi"))
	box.add_child(_choice_chips(["Cả bộ truyện", "Chương cụ thể"], ["story", "chapter"], scope, func(key: String) -> void:
		submit_form["scope"] = key
		_refresh_submit_form()
	))

	if scope == "chapter":
		var chapter_input := _line_edit(str(submit_form.get("chapters", "")))
		chapter_input.placeholder_text = "Ví dụ: Chương 6–8"
		chapter_input.text_changed.connect(func(text: String) -> void:
			submit_form["chapters"] = text
			_update_submit_state(hint, submit_button)
		)
		box.add_child(chapter_input)
	else:
		submit_form["chapters"] = ""

	box.add_child(_field_label("Bằng chứng đối chiếu · tối thiểu 12 ký tự"))
	var evidence := _text_area("Mô tả vi phạm, mốc chương, nguồn đối chiếu và ảnh chụp kèm theo…", 92)
	evidence.text = str(submit_form.get("evidence", ""))
	evidence.text_changed.connect(func() -> void:
		submit_form["evidence"] = evidence.text
		_update_submit_state(hint, submit_button)
	)
	box.add_child(evidence)
	box.add_child(UiKit.wrap("Nếu vụ trước kết thúc trung lập, chỉ gửi lại sau 30 ngày với bằng chứng mới. Hệ thống chỉ phát hiện trùng văn bản sau khi chuẩn hóa chữ hoa/thường và khoảng trắng; không thể tự xác minh nội dung mới về mặt ngữ nghĩa.", 7, UiKit.MUTED))

	var case_data: Dictionary = state.case_for(str(story.get("id", "")), reason)
	if not case_data.is_empty():
		var progress := state.collection_progress(case_data)
		box.add_child(components.info_card(
			"VỤ VIỆC ĐÃ CÓ TRONG HỆ THỐNG",
			"%s · %d/%d độc giả · %s" % [state.status_label(case_data), int(progress.get("count", 0)), ReportCenterTypes.REPORT_THRESHOLD, state.countdown_text(case_data)],
			UiKit.WARN_BG,
			UiKit.WARN_LINE,
			UiKit.WARN_INK
		))
	else:
		var story_lang := state.content_language_for_story(story)
		if not state.is_report_center_open(story_lang):
			box.add_child(components.info_card(
				"TRUNG TÂM TỐ CÁO CHƯA MỞ",
				state.report_center_gate_notice(story_lang) + " Đơn vẫn được ghi nhận ở trạng thái 'chờ mở Trung tâm', chưa thu cọc 20 INK và tự vào cửa sổ gom 30 ngày khi ngôn ngữ này đạt ngưỡng.",
				UiKit.WARN_BG,
				UiKit.WARN_LINE,
				UiKit.WARN_INK
			))
		box.add_child(UiKit.wrap("Vụ việc mới: cửa sổ 30 ngày mở từ lượt tố cáo hợp lệ đầu tiên. Hết cửa sổ, nếu có từ 5 độc giả khác nhau trở lên thì vụ việc vào hội đồng mù Cấp 1 (40% Cấp 1 · 30% Cấp 2 · 10% Cấp 3, floor; suất 24h); người thứ 6 trở đi vẫn tố cáo được trong cửa sổ.", 7, UiKit.MUTED))

	box.add_child(_deposit_block())
	box.add_child(UiKit.wrap("Mỗi tài khoản chỉ một lượt độc lập cho cùng vụ việc. Tố cáo không đủ căn cứ có thể mất cọc theo sổ cái.", 7, UiKit.MUTED))
	box.add_child(hint)
	submit_button.pressed.connect(func() -> void:
		_submit_report_now(str(submit_form.get("evidence", "")), str(submit_form.get("chapters", "")), "")
	)
	footer.add_child(submit_button)
	_update_submit_state(hint, submit_button)


func _update_submit_state(hint: Label, button: Button) -> void:
	var problem := str(submit_form.get("blocked", ""))
	if problem.is_empty() and StoryOriginEngine.normalize_reason(str(submit_form.get("reason", ""))) == StoryOriginEngine.REASON_OTHER and str(submit_form.get("custom_reason", "")).strip_edges().length() < 8:
		problem = "Nhập lý do tố cáo tự chọn ít nhất 8 ký tự."
	var min_chars := 30 if StoryOriginEngine.normalize_reason(str(submit_form.get("reason", ""))) == StoryOriginEngine.REASON_FAKE_SOURCE else 12
	if problem.is_empty() and str(submit_form.get("evidence", "")).strip_edges().length() < min_chars:
		problem = "Bằng chứng cần ít nhất %d ký tự." % min_chars
	if problem.is_empty() and str(submit_form.get("scope", "story")) == "chapter" and str(submit_form.get("chapters", "")).strip_edges().is_empty():
		problem = "Nhập chương cụ thể cần tố cáo."
	if problem.is_empty() and state.wallet_available() < ReportCenterTypes.REPORT_DEPOSIT_INK - 0.000001:
		problem = "Cần 20 INK khả dụng. Hãy nạp thêm INK vào ví."
	if problem.is_empty():
		hint.text = AppLanguage.t("Sẵn sàng gửi · khóa 20 INK · tối đa 1 lượt / tài khoản / vụ việc.")
		hint.add_theme_color_override("font_color", UiKit.OK)
		button.disabled = false
	else:
		hint.text = problem
		hint.add_theme_color_override("font_color", UiKit.ACCENT)
		button.disabled = true


func _submit_report_now(evidence: String, chapters: String, source: String) -> void:
	var stories := _reportable_stories()
	if stories.is_empty() or submit_form.is_empty():
		app.toast("Chưa có tác phẩm để tố cáo.")
		return
	var index := clampi(int(submit_form.get("story_index", 0)), 0, stories.size() - 1)
	var story: Dictionary = stories[index]
	# Chỉ rõ ngôn ngữ của nội dung bị tố cáo để phiếu kiểm duyệt khớp đúng chứng chỉ.
	var content_language := str(story.get("content_language", story.get("source_language", "")))
	var result: Dictionary = state.submit_report(
		story,
		str(submit_form.get("reason", ReportCenterTypes.REASONS[0])),
		evidence,
		chapters,
		str(submit_form.get("scope", "story")),
		app.current_user_label(),
		source,
		content_language,
		str(submit_form.get("custom_reason", ""))
	)
	app.toast(str(result.get("message", "Đã gửi tố cáo.")))
	if not bool(result.get("ok", false)):
		_refresh_submit_form()
		return
	app._close_sheets()
	submit_form = {}
	tab = "cases"
	_render()


# ---------------------------------------------------------------- form: bỏ phiếu kiểm duyệt

func _open_vote_modal(case_id: String) -> void:
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		app.toast("Không tìm thấy vụ việc để bỏ phiếu.")
		return
	if not state.can_vote_case(case_id):
		app.toast(_vote_blocked_reason(case_data))
		return
	vote_form = {
		"case_id": case_id,
		"verdict": ReportCenterTypes.VERDICT_VIOLATION,
		"note": ""
	}
	app.wallet_state.sync_pi_from_store()
	_refresh_vote_form()


func _vote_blocked_reason(case_data: Dictionary) -> String:
	var lock := state.moderation_notice()
	if not lock.is_empty():
		return lock
	if not state.language_allowed(case_data):
		return "Vụ việc không thuộc ngôn ngữ bản địa đã đạt chứng chỉ kiểm duyệt của bạn nên không thể bỏ phiếu."
	if state.has_reported(str(case_data.get("id", ""))):
		return "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt."
	if not state.my_vote_in(case_data).is_empty():
		return "Bạn đã bỏ phiếu cho vụ này; mỗi tài khoản một phiếu."
	return "Vụ việc chưa mở phiên bỏ phiếu cho cấp của bạn."


func _refresh_vote_form() -> void:
	if vote_form.is_empty():
		return
	var case_id := str(vote_form.get("case_id", ""))
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		return
	var stage := state.case_stage(case_data)
	var tier := _vote_tier_for(case_data)
	var code := ModeratorRankEngine.session_code(case_id, str(app.current_user_id), tier)
	var sheet: Dictionary = app.open_sheet("Bỏ phiếu Cấp %d · %s" % [tier, code], 680.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var hint := UiKit.wrap("", 7, UiKit.MUTED)
	var submit_button := _submit_button("Gửi phiếu Cấp %d · ẩn danh" % tier)

	box.add_child(components.info_card(
		"MÃ %s · %s · TRỌNG SỐ %s" % [code, ReportCenterTypes.tier_short(tier), ReportCenterTypes.weight_x(tier)],
		"Phiếu công khai chỉ hiện mã ẩn danh, cấp bậc và trọng số. Hệ thống nội bộ ánh xạ mã về tài khoản thật để tính độ chính xác và trả INK; không lộ tên hay ID gốc.",
		UiKit.PAPER_2,
		UiKit.LINE,
		UiKit.ACCENT
	))
	box.add_child(UiKit.label("%s · %s" % [str(case_data.get("story_title", "Tác phẩm")), str(case_data.get("reason", "Vi phạm"))], 10, UiKit.INK, true))
	box.add_child(components.pipeline_diagram(case_data, true))
	box.add_child(components.evidence_block(case_data))
	if stage == ReportCenterTypes.STAGE_L1:
		box.add_child(components.l1_votes_block(case_data))
	else:
		box.add_child(components.review_votes_block(case_data))

	box.add_child(_field_label("Kết luận của bạn"))
	box.add_child(_choice_chips(
		["Đúng vi phạm", "Không vi phạm"],
		[ReportCenterTypes.VERDICT_VIOLATION, ReportCenterTypes.VERDICT_CLEAN],
		str(vote_form.get("verdict", ReportCenterTypes.VERDICT_VIOLATION)),
		func(key: String) -> void:
			vote_form["verdict"] = key
			_refresh_vote_form()
	))

	box.add_child(_field_label("Ghi chú kiểm duyệt · tối thiểu 4 ký tự"))
	var note := _text_area("Nêu căn cứ đối chiếu, mốc chương hoặc điểm chưa thuyết phục…", 84)
	note.text = str(vote_form.get("note", ""))
	note.text_changed.connect(func() -> void:
		vote_form["note"] = note.text
		_update_vote_state(hint, submit_button)
	)
	box.add_child(note)

	box.add_child(_field_label("%s · %s INK" % [
		AppLanguage.t("Cọc kiểm duyệt"),
		UiKit.token(ReportCenterTypes.MODERATION_STAKE_INK)
	]))

	var wallet_note := "Cọc hoàn 100%% nếu phiếu trùng kết luận cuối cùng; phiếu sai mất cọc. Một phía phải đạt ≥90%% trọng số để kết luận; vùng giữa chuyển sang một lượt xét độc lập."
	if stage != ReportCenterTypes.STAGE_L1:
		wallet_note = "Cọc hoàn 100%% nếu phiếu trùng kết luận cuối cùng; phiếu sai mất cọc. Phiếu xét lại chia 80%% quỹ theo trọng số cấp bậc."
	box.add_child(UiKit.wrap(wallet_note, 7, UiKit.MUTED))
	box.add_child(hint)
	submit_button.pressed.connect(func() -> void:
		_submit_vote(str(vote_form.get("note", "")))
	)
	footer.add_child(submit_button)
	_update_vote_state(hint, submit_button)


func _update_vote_state(hint: Label, button: Button) -> void:
	var problem := ""
	var stake := ReportCenterTypes.MODERATION_STAKE_INK
	if str(vote_form.get("note", "")).strip_edges().length() < 4:
		problem = "Nhập ghi chú kiểm duyệt ngắn (ít nhất 4 ký tự)."
	elif stake > state.wallet_available() + 0.000001:
		problem = "Số dư khả dụng không đủ cho cọc %s INK." % UiKit.token(stake)
	if problem.is_empty():
		hint.text = AppLanguage.tf("Sẽ khóa %s INK · hoàn 100%% nếu phiếu đúng, mất cọc nếu sai.", [UiKit.token(stake)])
		hint.add_theme_color_override("font_color", UiKit.OK)
		button.disabled = false
	else:
		hint.text = problem
		hint.add_theme_color_override("font_color", UiKit.ACCENT)
		button.disabled = true


func _submit_vote(note: String) -> void:
	var case_id := str(vote_form.get("case_id", ""))
	if case_id.is_empty():
		return
	var result: Dictionary = state.place_vote(
		case_id,
		str(vote_form.get("verdict", ReportCenterTypes.VERDICT_VIOLATION)),
		note,
		ReportCenterTypes.MODERATION_STAKE_INK,
		app.current_user_label()
	)
	app.toast(str(result.get("message", "Đã gửi phiếu kiểm duyệt.")))
	if not bool(result.get("ok", false)):
		_refresh_vote_form()
		return
	app._close_sheets()
	vote_form = {}
	_render()
	var refreshed := state.get_case(case_id)
	if not refreshed.is_empty() and ReportCenterTypes.is_resolved(refreshed):
		_open_detail_modal(case_id)


# ---------------------------------------------------------------- form: khiếu nại của tác giả

func _open_appeal_modal(case_id: String) -> void:
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		app.toast("Không tìm thấy vụ việc.")
		return
	if not state.is_author_of(case_data):
		app.toast("Chỉ tác giả của tác phẩm mới khiếu nại được.")
		return
	appeal_form = {"case_id": case_id, "reason": "", "evidence": ""}
	app.wallet_state.sync_pi_from_store()
	_refresh_appeal_form()


func _refresh_appeal_form() -> void:
	if appeal_form.is_empty():
		return
	var case_id := str(appeal_form.get("case_id", ""))
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		return
	if state.case_stage(case_data) != ReportCenterTypes.STAGE_APPEAL or not _appeal_open(case_data):
		app._close_sheets()
		app.toast("Khiếu nại đã đóng hoặc hồ sơ đã chuyển sang xét lại.")
		return
	var sheet: Dictionary = app.open_sheet("Khiếu nại · cọc 100 INK", 680.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var hint := UiKit.wrap("", 7, UiKit.MUTED)
	var submit_button := _submit_button("Gửi khiếu nại · cọc 100 INK")

	box.add_child(components.info_card(
		"CỌC KHIẾU NẠI 100 INK",
		"Khả dụng %s INK. Khiếu nại được chấp nhận: tác phẩm giữ cọc 1.000 INK và hoàn 100 INK. Khiếu nại thất bại: 100 INK nhập quỹ 1.100 INK chia 20%% / 80%%." % UiKit.token(state.wallet_available()),
		UiKit.WARN_BG,
		UiKit.WARN_LINE,
		UiKit.WARN_INK
	))
	box.add_child(UiKit.label("%s · %s · Vi phạm %d%% / không vi phạm %d%%" % [str(case_data.get("story_title", "Tác phẩm")), str(case_data.get("reason", "")), state.approval_percent(case_data), state.clean_approval_percent(case_data)], 10, UiKit.INK, true))
	box.add_child(components.evidence_block(case_data))
	box.add_child(components.l1_votes_block(case_data))
	box.add_child(UiKit.wrap("Hệ thống chưa chia INK ở bước này. Hồ sơ và tỷ lệ đồng thuận đã gửi cho tác giả; khiếu nại sẽ chuyển Cấp 2 & Cấp 3; nếu thiếu Cấp 2 & 3 thì giao toàn bộ Cấp 1 còn lại, không còn ai đủ điều kiện thì báo rõ và không khóa 100 INK.", 7, UiKit.MUTED))

	box.add_child(_field_label("Lý do phản biện · tối thiểu 8 ký tự"))
	var reason := _text_area("Vì sao kết luận Cấp 1 chưa đúng? Nêu mốc sáng tác, hợp đồng, bản thảo gốc…", 74)
	reason.text = str(appeal_form.get("reason", ""))
	reason.text_changed.connect(func() -> void:
		appeal_form["reason"] = reason.text
		_update_appeal_state(hint, submit_button)
	)
	box.add_child(reason)

	box.add_child(_field_label("Bằng chứng phản biện · tối thiểu 12 ký tự"))
	var evidence := _text_area("Liệt kê bằng chứng kèm mốc thời gian, nguồn lưu trữ hoặc ảnh chụp…", 84)
	evidence.text = str(appeal_form.get("evidence", ""))
	evidence.text_changed.connect(func() -> void:
		appeal_form["evidence"] = evidence.text
		_update_appeal_state(hint, submit_button)
	)
	box.add_child(evidence)

	box.add_child(_deposit_block())
	box.add_child(hint)
	submit_button.pressed.connect(func() -> void:
		_submit_appeal(str(appeal_form.get("reason", "")), str(appeal_form.get("evidence", "")))
	)
	footer.add_child(submit_button)
	_update_appeal_state(hint, submit_button)


func _update_appeal_state(hint: Label, button: Button) -> void:
	var problem := ""
	if str(appeal_form.get("reason", "")).strip_edges().length() < 8:
		problem = "Nêu lý do phản biện ít nhất 8 ký tự."
	elif str(appeal_form.get("evidence", "")).strip_edges().length() < 12:
		problem = "Bổ sung bằng chứng phản biện ít nhất 12 ký tự."
	elif state.wallet_available() < ReportCenterTypes.APPEAL_DEPOSIT_INK - 0.000001:
		problem = "Cần 100 INK khả dụng để đặt cọc khiếu nại. Hãy nạp thêm INK vào ví."
	if problem.is_empty():
		hint.text = AppLanguage.t("Sẵn sàng gửi · khóa 100 INK · hoàn nếu khiếu nại được chấp nhận.")
		hint.add_theme_color_override("font_color", UiKit.OK)
		button.disabled = false
	else:
		hint.text = problem
		hint.add_theme_color_override("font_color", UiKit.ACCENT)
		button.disabled = true


func _submit_appeal(reason: String, evidence: String) -> void:
	var case_id := str(appeal_form.get("case_id", ""))
	if case_id.is_empty():
		return
	var result: Dictionary = state.author_appeal(case_id, reason, evidence)
	app.toast(str(result.get("message", "Đã gửi khiếu nại.")))
	if not bool(result.get("ok", false)):
		_refresh_appeal_form()
		return
	app._close_sheets()
	appeal_form = {}
	_render()


# ---------------------------------------------------------------- hồ sơ chi tiết

func _open_detail_modal(case_id: String) -> void:
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		app.toast("Không tìm thấy vụ việc.")
		return
	if ReportCenterTypes.is_translation(case_data):
		TranslationCaseUI.open_case_detail(app, case_id, _render)
		return
	var sheet: Dictionary = app.open_sheet(str(case_data.get("story_title", "Hồ sơ tố cáo")), 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(components.status_badge(case_data))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge(str(case_data.get("reason", "Vi phạm")), UiKit.INK_2, UiKit.PAPER_DEEP))
	box.add_child(head)
	box.add_child(UiKit.wrap("%s · %s · %s" % [str(case_data.get("author", "Tác giả")), ReportCenterTypes.stage_label(state.case_stage(case_data)), state.countdown_text(case_data)], 8, UiKit.MUTED))
	box.add_child(components.pipeline_diagram(case_data, false))
	box.add_child(components.evidence_block(case_data))
	if state.can_view_reporter_details(case_data):
		box.add_child(components.reports_detail_button(case_data))
	box.add_child(components.l1_votes_block(case_data))

	var appeal := state.appeal_of(case_data)
	if str(appeal.get("state", ReportCenterTypes.APPEAL_NONE)) != ReportCenterTypes.APPEAL_NONE:
		box.add_child(components.appeal_block(case_data))
	box.add_child(components.review_votes_block(case_data))
	if ReportCenterTypes.is_resolved(case_data):
		box.add_child(components.resolution_block(case_data))
	box.add_child(components.info_card("BƯỚC TIẾP THEO", _next_step_text(case_data), UiKit.PAPER_2, UiKit.LINE, UiKit.INK_2))

	var close_button := UiKit.ghost_button("Đóng", 11)
	close_button.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close_button)
	if state.can_vote_case(case_id):
		var tier := _vote_tier_for(case_data)
		var vote_button := _submit_button("Bỏ phiếu Cấp %d" % tier)
		vote_button.pressed.connect(func() -> void: _open_vote_modal(case_id))
		footer.add_child(vote_button)
	elif state.is_author_of(case_data) and state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and _appeal_open(case_data):
		var appeal_button := _submit_button("Khiếu nại · cọc 100 INK")
		appeal_button.pressed.connect(func() -> void: _open_appeal_modal(case_id))
		footer.add_child(appeal_button)
func _next_step_text(case_data: Dictionary) -> String:
	match state.case_stage(case_data):
		ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
			return "Hội đồng đã kết luận bản dịch ĐÚNG VI PHẠM. Dịch giả có 72 giờ để Chấp nhận tố cáo hoặc Khiếu nại (cọc 100 INK). Quá hạn, hệ thống tự xác nhận vi phạm và chuyển vụ việc cho tác giả."
		ReportCenterTypes.STAGE_AUTHOR_REVIEW:
			return "Vi phạm đã chốt sau khi dịch giả Chấp nhận, quá hạn 72 giờ hoặc khiếu nại thất bại. Cọc chất lượng 100 INK đang được giữ: chọn Nhắc nhở sẽ hoàn 100 INK và giữ hợp đồng; chọn Chấm dứt sẽ tịch thu 100 INK, chia 20% / 80% theo trọng số cấp bậc và mở lại suất dịch. Tiền mở khóa chương trước đó của dịch giả được giữ nguyên."
		ReportCenterTypes.STAGE_PENDING:
			return "Ngôn ngữ này chưa có %d kiểm duyệt viên ACTIVE (hiện %d/%d). Đơn được ghi nhận ở hàng chờ, chưa thu cọc 20 INK, tác phẩm vẫn hiển thị; vụ tự vào cửa sổ gom 30 ngày khi đạt ngưỡng." % [
				ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS,
				state.active_moderator_count(state.case_language(case_data)),
				ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS
			]
		ReportCenterTypes.STAGE_COLLECT:
			var progress := state.collection_progress(case_data)
			var count := int(progress.get("count", 0))
			if count >= ReportCenterTypes.REPORT_THRESHOLD:
				return "Đã đạt ngưỡng 5 độc giả; vụ việc vẫn nhận tố cáo đến hết cửa sổ 30 ngày rồi mới chuyển kiểm duyệt."
			return "Cần thêm %d độc giả trong %s. Chưa đủ 5 độc giả thì 20 INK của mỗi người gửi vẫn bị khóa; hết 30 ngày hệ thống hoàn 100%%." % [ReportCenterTypes.REPORT_THRESHOLD - count, state.countdown_text(case_data)]
		ReportCenterTypes.STAGE_L1:
			var l1_data := state.l1_of(case_data)
			if state.has_panel(case_data):
				var reassignment_count := int(l1_data.get("reassignments", 0))
				return "Hội đồng mù %d suất (40%% Cấp 1 · 30%% Cấp 2 · 10%% Cấp 3, floor): %d/%d suất đã bỏ phiếu, mỗi suất hạn 24h, đã chuyển %d/%d lần. Quorum: 100%% suất đã bỏ phiếu hoặc dự phòng ≥2/3 suất và ≥60%% phiếu hợp lệ; sau đó một phía vẫn cần ≥90%% trọng số. Nếu chưa đạt, mở một lượt xét độc lập; nếu lượt đó mơ hồ/thiếu quorum thì hoàn cọc, giữ tác phẩm và cho tố cáo lại sau 30 ngày với chứng cứ mới. Chưa chia INK ở bước này." % [
					int(l1_data.get("panel_size", 0)),
					state.l1_votes(case_data).size(),
					int(l1_data.get("panel_size", 0)),
					reassignment_count,
					ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
				]
			var funnel := state.funnel_state(case_data)
			return "Phễu 48h: %d/%d phiếu · vi phạm %d%% / không vi phạm %d%%. Một phía cần ≥90%% trọng số; nếu vùng giữa khi hết hạn, mở đúng một lượt xét độc lập. Thiếu 10 phiếu khi hết 48h sẽ tự gia hạn 1 lần (đã dùng %d/%d); vẫn thiếu thì gỡ vụ và hoàn cọc. Chưa chia INK ở bước này." % [
				state.valid_l1_votes(case_data).size(),
				ReportCenterTypes.FUNNEL_MIN_VOTES,
				state.approval_percent(case_data),
				state.clean_approval_percent(case_data),
				int(funnel.get("extension_count", 0)),
				ReportCenterTypes.FUNNEL_MAX_EXTENSIONS
			]
		ReportCenterTypes.STAGE_APPEAL:
			var appeal := state.appeal_of(case_data)
			if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
				return "Tác giả có %s để khiếu nại bằng cọc 100 INK. Không khiếu nại thì kết luận Cấp 1 thành kết luận cuối cùng." % state.countdown_text(case_data)
			return "Đang chờ tác giả hoặc hệ thống chuyển hồ sơ sang xét lại."
		ReportCenterTypes.STAGE_REVIEW:
			var review_appeal := state.appeal_of(case_data)
			var assigned: Array = review_appeal.get("reviewer_ids", [])
			if str(review_appeal.get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
				return "Lượt xét độc lập duy nhất · %s · %d/%d phiếu. Một kết luận chỉ hợp lệ khi đạt ≥90%% trọng số; nếu không rõ hoặc thiếu quorum khi hết hạn, kết thúc trung lập, hoàn cọc và giữ tác phẩm hoạt động." % [ReportCenterTypes.route_label(str(review_appeal.get("route", ""))), state.review_votes(case_data).size(), assigned.size()]
			if ReportCenterTypes.is_translation(case_data):
				return "%s · %d/%d phiếu đã nộp. Thắng khiếu nại: hoàn 100 INK và không chuyển tác giả. Thua: tịch thu 100 INK chia 20%% / 80%% rồi chuyển vụ việc về tác giả." % [ReportCenterTypes.route_label(str(review_appeal.get("route", ""))), state.review_votes(case_data).size(), assigned.size()]
			return "%s · %d/%d phiếu đã nộp. Đủ phiên sẽ chốt vi phạm / không vi phạm và chia quỹ 20%% / 80%%." % [ReportCenterTypes.route_label(str(review_appeal.get("route", ""))), state.review_votes(case_data).size(), assigned.size()]
		ReportCenterTypes.STAGE_DONE:
			var done_status := str(case_data.get("status", ""))
			if done_status == ReportCenterTypes.STATUS_INCONCLUSIVE:
				var pending_neutral_refund := float(case_data.get("refund_pending_ink", 0.0))
				var refund_detail := "Cọc đã hoàn." if pending_neutral_refund <= 0.005 else "Còn %s INK đang chờ hoàn về ví." % UiKit.token(pending_neutral_refund)
				return "Kết thúc trung lập vì hội đồng độc lập không đạt ≥90%% hoặc không đủ quorum. %s Không tịch thu/chia tiền, không chấm điểm kiểm duyệt; tác phẩm và bản dịch giữ hoạt động. Chỉ gửi vụ mới sau %s với bằng chứng mới; hệ thống chỉ phát hiện trùng văn bản sau chuẩn hóa." % [
					refund_detail,
					Time.get_datetime_string_from_unix_time(int(case_data.get("reopen_after", 0)), true).split(" ")[0]
				]
			if ReportCenterTypes.is_translation(case_data):
				match done_status:
					ReportCenterTypes.STATUS_TRANSLATION_REMINDED:
						return "Tác giả đã gửi lời nhắc ẩn danh; hợp đồng giữ nguyên và 100 INK cọc chất lượng đã hoàn cho dịch giả. Tiền mở khóa chương trước đó không bị thu hồi."
					ReportCenterTypes.STATUS_TRANSLATION_TERMINATED:
						var snap := ""
						if float(case_data.get("reconciliation_remainder_ink", 0.0)) > 0.0:
							snap = " Phần dư %s INK giữ ở Quỹ dư đối soát (%s)." % [UiKit.token(float(case_data.get("reconciliation_remainder_ink", 0.0))), str(case_data.get("reconciliation_id", ""))]
						return "Hợp đồng đã chấm dứt trên (work_id, targetLanguage); suất dịch mở lại cho người khác. 100 INK cọc chất lượng bị tịch thu và chia 20%% / 80%% theo trọng số cấp bậc; tiền mở khóa chương trước đó được giữ nguyên cho dịch giả.%s" % snap
					ReportCenterTypes.STATUS_TRANSLATION_CLEARED:
						return "Khiếu nại thắng: hoàn đủ 100 INK, xóa trạng thái vi phạm và không chuyển vụ việc về tác giả."
					ReportCenterTypes.STATUS_CLEAN:
						return "Hội đồng kết luận KHÔNG VI PHẠM; không chuyển vụ việc về tác giả và không phát sinh cọc chất lượng 100 INK."
					ReportCenterTypes.STATUS_DISMISSED:
						return "Vụ bản dịch bị gỡ vì thiếu phiếu sau 48h + 1 lần gia hạn; hoàn 20 INK cọc tố cáo và 100% cọc kiểm duyệt, không phát sinh cọc chất lượng 100 INK."
					ReportCenterTypes.STATUS_QUORUM_SUSPENDED:
						return "Hội đồng mù không kết luận được vụ bản dịch sau %d lần chuyển suất: vụ treo, hoàn 20 INK cọc tố cáo và 100%% cọc kiểm duyệt, tố cáo lại sau 30 ngày; không phát sinh cọc chất lượng 100 INK." % ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
					ReportCenterTypes.STATUS_EXPIRED:
						var expired_totals: Dictionary = state.case_refund_totals(case_data)
						if float(expired_totals.get("pending_ink", 0.0)) > 0.005:
							return "Cửa sổ 30 ngày đã đóng khi chưa đủ 5 độc giả; còn %s INK cọc tố cáo chờ hoàn về ví (hệ thống tự đối soát), không phát sinh cọc chất lượng 100 INK." % UiKit.token(float(expired_totals.get("pending_ink", 0.0)))
						return "Cửa sổ 30 ngày đã đóng khi chưa đủ 5 độc giả; %s INK đã hoàn cho %d người gửi và không phát sinh cọc chất lượng 100 INK." % [UiKit.token(float(expired_totals.get("refunded_ink", 0.0))), int(expired_totals.get("reporter_count", 0))]
			if done_status == ReportCenterTypes.STATUS_EXPIRED:
				var expired_totals_main: Dictionary = state.case_refund_totals(case_data)
				if float(expired_totals_main.get("pending_ink", 0.0)) > 0.005:
					return "Cửa sổ 30 ngày đã đóng khi chưa đủ 5 độc giả; còn %s INK cọc tố cáo chờ hoàn về ví (hệ thống tự đối soát), cọc tác phẩm tiếp tục chu kỳ 90 ngày." % UiKit.token(float(expired_totals_main.get("pending_ink", 0.0)))
				return "Cửa sổ 30 ngày đã đóng khi chưa đủ 5 độc giả; %s INK đã hoàn cho %d người gửi, cọc tác phẩm tiếp tục chu kỳ 90 ngày." % [UiKit.token(float(expired_totals_main.get("refunded_ink", 0.0))), int(expired_totals_main.get("reporter_count", 0))]
			if done_status == ReportCenterTypes.STATUS_DISMISSED:
				return "Vụ đã bị gỡ vì thiếu phiếu sau 48h + 1 lần gia hạn; hoàn 20 INK cọc tố cáo và 100% cọc kiểm duyệt, cọc tác phẩm tiếp tục chu kỳ 90 ngày."
			if done_status == ReportCenterTypes.STATUS_QUORUM_SUSPENDED:
				return "Hội đồng mù không đủ phiếu kết luận sau %d lần chuyển suất: vụ bị treo, đã hoàn 20 INK cọc tố cáo và 100%% cọc kiểm duyệt; có thể tố cáo lại sau %s." % [
					ReportCenterTypes.PANEL_MAX_REASSIGNMENTS,
					Time.get_datetime_string_from_unix_time(int(case_data.get("reopen_after", 0)), true).split(" ")[0]
				]
			var extra := ""
			if float(case_data.get("reconciliation_remainder_ink", 0.0)) > 0.0:
				extra += " Phần dư %s INK của phép chia được giữ ở Quỹ dư đối soát (%s)." % [UiKit.token(float(case_data.get("reconciliation_remainder_ink", 0.0))), str(case_data.get("reconciliation_id", ""))]
			if float(case_data.get("reader_refund_pending_ink", 0.0)) > 0.0:
				extra += " Còn %s INK hoàn tiền mở khóa ở trạng thái Chờ đối soát bổ sung, tự trả tiếp khi thu hồi được." % UiKit.token(float(case_data.get("reader_refund_pending_ink", 0.0)))
			return "Kết luận cuối cùng đã chốt; bảng kê 20%% / 80%% và các dòng hoàn cọc nằm trong sổ cái.%s" % extra
	return ""
