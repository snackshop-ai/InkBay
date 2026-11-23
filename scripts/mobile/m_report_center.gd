class_name MReportCenterView
extends Control

const STAGE_STEPS := ["Gom 30 ngày", "Cấp 1", "Tác giả", "Xét lại", "Đã chốt"]
const STATUS_FILTERS_LOCAL := ["Tất cả", "Đang gom", "Quá hạn", "Cấp 1", "Chờ tác giả", "Xét lại", "Đã gỡ", "Đã chốt"]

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
var sim_case_id := ""
var _render_queued := false


func build(p_app: Control) -> void:
	app = p_app
	state = app.report_center
	state.set_current_user(str(app.current_user_id))
	state.sync_from_store()
	components = ReportCenterComponents.new(app)
	widget = ModeratorProfileWidget.new(app)
	if not state.changed.is_connected(_on_data_changed):
		state.changed.connect(_on_data_changed)
	if app.moderator_rank != null and not app.moderator_rank.changed.is_connected(_on_rank_changed):
		app.moderator_rank.changed.connect(_on_rank_changed)
	_render()


func _on_data_changed() -> void:
	_queue_render()


func _on_rank_changed() -> void:
	_queue_render()


func _queue_render() -> void:
	if _render_queued:
		return
	_render_queued = true
	await get_tree().process_frame
	_render_queued = false
	if is_instance_valid(self):
		_render()


func _render() -> void:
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
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 8, 38)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
	col.add_child(components.header_card(_toggle_shifts, _open_ledger_tab))
	col.add_child(components.tab_bar(tab, _set_tab))
	if tab != "rank" and widget.has_banner():
		col.add_child(widget.rank_change_banner(_queue_render))
	match tab:
		"shifts":
			_render_shifts(col)
		"rank":
			_render_rank(col)
		"ledger":
			_render_ledger(col)
		_:
			_render_cases(col)
	UI.add_rule_link(col, app, "moderation")
	app.set_sim_groups(self, _sim_groups())
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _render_role_gate() -> void:
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 8, 38)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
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
	var btn := UiKit.button("Bật huy hiệu Độc giả (mô phỏng)", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void:
		app.apply_account_role("reader")
		app.show_report_center()
	)
	box.add_child(btn)
	col.add_child(card)
	col.add_child(UiKit.wrap("Có thể đổi vai bất cứ lúc nào trong Hồ sơ › Mô phỏng & kiểm thử.", 8, UiKit.MUTED))
	app.set_sim_groups(self, [])


func _render_cert_gate(reason: String) -> void:
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 8, 38)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Cần Chứng chỉ Kiểm duyệt viên", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UI.status_pill("CHƯA ĐẠT", "danger", 8))
	box.add_child(head)
	box.add_child(UiKit.wrap(reason, 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Bài thi gồm 3 nhóm: quy chuẩn & xác thực chính chủ 45%, phễu tố cáo & khiếu nại 30%, đạo đức kiểm duyệt 25%. Đạt 80/100 và đúng 100% câu bắt buộc mới được cấp Cấp 1.", 9, UiKit.INK_2))
	var btn := UiKit.button("Thi cấp Chứng chỉ Kiểm duyệt viên", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void: app.open_moderator_cert())
	box.add_child(btn)
	col.add_child(card)
	col.add_child(UiKit.wrap("Bài thi miễn phí, không phát INK. Chứng chỉ ghi rõ các ngôn ngữ bản địa đã đạt để phân ca đúng ngôn ngữ; trượt phải chờ 72 giờ.", 8, UiKit.MUTED))
	app.set_sim_groups(self, [])


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row() -> Control:
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.back_to_tab())
	return back


func _set_tab(key: String) -> void:
	tab = key
	_render()


func _open_ledger_tab() -> void:
	tab = "ledger"
	_render()


func _switch_account(account_id: String, account_name: String) -> void:
	var switched: bool = bool(app.set_current_user_context(account_id))
	if not switched:
		app.toast("Không tìm thấy tài khoản thử nghiệm.")
		return
	state.set_current_user(account_id)
	app.toast("Đổi vai thử nghiệm · %s" % account_name)
	_render()


func _toggle_shifts() -> void:
	if not state.can_moderate():
		app.toast(state.moderation_notice())
		_render()
		return
	var result: Dictionary = state.set_accepting_shifts(not state.accepting())
	app.toast(str(result.get("message", "Đã cập nhật nhận ca kiểm duyệt.")))
	_render()


# ---------------------------------------------------------------- tab: vụ việc

func _render_cases(col: VBoxContainer) -> void:
	col.add_child(components.section_head("Trung tâm tố cáo", "%d hồ sơ" % state.cases.size(), "Gửi tố cáo · 20 INK", _open_submit_modal))
	col.add_child(UI.rule_note("Cọc 20 INK · đủ 5 độc giả khác nhau trong 30 ngày mới mở phễu; quá hạn thì hoàn 100% cọc.", "info"))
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
		if reason_filter != "Tất cả" and str(case_data.get("reason", "")) != reason_filter:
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
		"Chờ tác giả":
			return stage == ReportCenterTypes.STAGE_APPEAL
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
	var deadline := 0
	match state.case_stage(case_data):
		ReportCenterTypes.STAGE_COLLECT:
			deadline = int(case_data.get("window_deadline", 0))
		ReportCenterTypes.STAGE_L1:
			deadline = int(state.l1_of(case_data).get("deadline", 0))
		_:
			deadline = int(state.appeal_of(case_data).get("deadline", 0))
	return deadline if deadline > 0 else 4102444800


func _case_primary_action(case_data: Dictionary) -> Dictionary:
	var case_id := str(case_data.get("id", ""))
	if ReportCenterTypes.is_resolved(case_data):
		return {"text": "Xem kết luận & chia INK", "callback": func() -> void: _open_detail_modal(case_id)}
	if state.is_author_of(case_data) and state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and _appeal_open(case_data):
		return {"text": "Khiếu nại · cọc 100 INK", "callback": func() -> void: _open_appeal_modal(case_id)}
	if state.can_vote_case(case_id):
		var tier := maxi(1, state.stage_tier(state.case_stage(case_data)))
		return {"text": "Bỏ phiếu Cấp %d" % tier, "callback": func() -> void: _open_vote_modal(case_id)}
	return {"text": "Xem lưu trình xử lý", "callback": func() -> void: _open_detail_modal(case_id)}


func _appeal_open(case_data: Dictionary) -> bool:
	var appeal: Dictionary = state.appeal_of(case_data)
	var deadline := int(appeal.get("deadline", 0))
	return str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN and deadline > int(Time.get_unix_time_from_system())


func _sim_groups() -> Array:
	var open_rows: Array = []
	for case_data in state.cases:
		if typeof(case_data) == TYPE_DICTIONARY and not ReportCenterTypes.is_resolved(case_data):
			open_rows.append(case_data)
	if not sim_case_id.is_empty():
		var current: Dictionary = state.get_case(sim_case_id)
		if current.is_empty() or ReportCenterTypes.is_resolved(current):
			sim_case_id = ""
	if sim_case_id.is_empty() and not open_rows.is_empty():
		sim_case_id = str(open_rows[0].get("id", ""))
	var groups: Array
	if open_rows.is_empty():
		groups = widget.simulator_groups(_queue_render)
	else:
		groups = components.simulator_groups(sim_case_id, open_rows, _pick_sim_case, _run_simulator_action, _reset_demo)
	groups.append(_role_group())
	return groups


func _role_group() -> Dictionary:
	var items: Array = []
	for account in app.demo_account_list():
		var account_id := str(account[1])
		var account_name := str(account[0])
		items.append({
			"label": account_name,
			"active": account_id == str(app.current_user_id),
			"run": func() -> void: _switch_account(account_id, account_name)
		})
	return {
		"title": "Vai thử nghiệm",
		"tag": "PHÂN QUYỀN",
		"note": "Đổi tài khoản để kiểm tra khóa xung đột lợi ích Tác giả / Dịch giả và quyền nhận ca.",
		"items": items
	}


func _pick_sim_case(case_id: String) -> void:
	sim_case_id = case_id
	_render()


func _short_title(text: String, max_chars: int) -> String:
	if text.length() <= max_chars:
		return text
	return text.substr(0, max_chars - 1).strip_edges() + "…"


func _reset_demo() -> void:
	var result: Dictionary = state.reset_demo()
	sim_case_id = ""
	app.toast(str(result.get("message", "Đã đặt lại dữ liệu mẫu.")))
	_render()


func _run_simulator_action(key: String) -> void:
	if sim_case_id.is_empty():
		app.toast("Chọn một vụ đang mở để mô phỏng.")
		return
	var case_data: Dictionary = state.get_case(sim_case_id)
	if case_data.is_empty():
		app.toast("Không tìm thấy vụ việc để mô phỏng.")
		return
	var result: Dictionary = {}
	var progress: Dictionary = state.collection_progress(case_data)
	match key:
		"add_report":
			result = state.simulate_add_reports(sim_case_id, 1)
		"fill_reports":
			result = state.simulate_add_reports(sim_case_id, maxi(1, int(progress.get("missing", 1))))
		"expire":
			result = state.simulate_expire_window(sim_case_id)
		"funnel_tick":
			result = state.simulate_funnel_tick(sim_case_id)
		"funnel_dismiss":
			result = state.simulate_dismiss_low_votes(sim_case_id)
		"l1_violation":
			result = state.simulate_l1_consensus(sim_case_id, ReportCenterTypes.VERDICT_VIOLATION)
		"l1_clean":
			result = state.simulate_l1_consensus(sim_case_id, ReportCenterTypes.VERDICT_CLEAN)
		"appeal":
			result = state.simulate_appeal(sim_case_id, "")
		"appeal_tier1":
			result = state.simulate_appeal(sim_case_id, "tier1")
		"review_violation":
			result = state.simulate_review(sim_case_id, ReportCenterTypes.VERDICT_VIOLATION)
		"review_clean":
			result = state.simulate_review(sim_case_id, ReportCenterTypes.VERDICT_CLEAN)
		"final_violation", "scenario":
			result = state.simulate_case(sim_case_id, ReportCenterTypes.VERDICT_VIOLATION)
		"final_clean":
			result = state.simulate_case(sim_case_id, ReportCenterTypes.VERDICT_CLEAN)
		_:
			return
	app.toast(str(result.get("message", "Đã cập nhật vụ việc.")))
	_render()
	var refreshed: Dictionary = state.get_case(sim_case_id)
	if not refreshed.is_empty() and ReportCenterTypes.is_resolved(refreshed):
		_open_detail_modal(sim_case_id)


# ---------------------------------------------------------------- tab: ca của tôi

func _render_shifts(col: VBoxContainer) -> void:
	var lock_reason := state.moderation_notice()
	if not lock_reason.is_empty():
		col.add_child(components.info_card("TÀI KHOẢN KHÔNG ĐƯỢC DUYỆT", lock_reason))
	elif not state.accepting():
		col.add_child(components.info_card("ĐANG TẮT NHẬN CA", "Ca mới sẽ không được giao. Phiếu đã gửi vẫn được chốt và hoàn/tịch thu cọc đúng kết luận.", UiKit.PAPER_2, UiKit.LINE, UiKit.MUTED))
	else:
		col.add_child(components.info_card("CA ẨN DANH THEO CẤP BẬC", "Phiếu Cấp 1 duyệt vụ đã đủ 5 độc giả tố cáo trong phễu 48h (cần ≥10 phiếu, gia hạn 1 lần nếu thiếu). Người đã tố cáo vụ đó không được bỏ phiếu. Phiếu Cấp 2 & 3 chỉ mở khi tác giả khiếu nại bằng cọc 100 INK. Mã C1/C2/C3 thay cho tên thật.", UiKit.PAPER_2, UiKit.LINE, UiKit.ACCENT))

	var shifts: Array = state.my_shift_cases()
	col.add_child(components.section_head("Ca được giao cho tôi", "%d ca · %s" % [shifts.size(), ReportCenterTypes.tier_short(state.current_tier())]))
	if shifts.is_empty():
		var body := "Không có vụ nào đang mở ở %s. Ca mới xuất hiện khi vụ đủ 5 độc giả và mở phễu 48h, hoặc có khiếu nại cần xét lại." % ReportCenterTypes.tier_short(state.current_tier())
		if not state.can_moderate():
			body = "Tài khoản mang huy hiệu Tác giả hoặc Dịch giả không nhận ca kiểm duyệt. Đổi sang tài khoản độc giả thuần túy để thử vai trò này."
		elif not state.accepting():
			body = "Bạn đang tắt nhận ca. Bật lại ở thẻ vai phía trên để nhận việc mới."
		col.add_child(components.empty_state("Chưa có ca phù hợp", body))
	else:
		for case_data in shifts:
			var case_id := str(case_data.get("id", ""))
			var tier := maxi(1, state.stage_tier(state.case_stage(case_data)))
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
				"Hoàn tất phiếu Cấp %d" % maxi(1, state.stage_tier(state.case_stage(case_data))),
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
				"Xem tiến độ phễu",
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


# ---------------------------------------------------------------- tab: sổ cái

func _render_ledger(col: VBoxContainer) -> void:
	col.add_child(components.section_head("Tố cáo của tôi", "%d vụ" % state.my_report_cases().size(), "Gửi tố cáo mới · 20 INK", _open_submit_modal))
	var reports: Array = state.my_report_cases()
	if reports.is_empty():
		col.add_child(components.empty_state("Bạn chưa gửi tố cáo nào", "Mỗi tố cáo cần cọc 20 INK và bằng chứng đối chiếu. Tố cáo đúng được hoàn 20 INK và chia 20% từ cọc tác phẩm vi phạm."))
	else:
		for case_data in reports:
			var report_id := str(case_data.get("id", ""))
			col.add_child(components.case_card(case_data, "Xem tiến độ xử lý", func() -> void: _open_detail_modal(report_id), func() -> void: _open_detail_modal(report_id), false))
			col.add_child(UiKit.wrap(_report_position_text(case_data), 7, UiKit.MUTED))

	var rows: Array = state.ledger_rows()
	col.add_child(components.section_head("Sổ cái INK", "%d dòng" % rows.size()))
	if rows.is_empty():
		col.add_child(components.empty_state("Sổ cái đang trống", "Mỗi lần khóa cọc, hoàn cọc, chia 20% / 80% hoặc tịch thu đều được ghi thành một dòng tại đây."))
	else:
		var limit := mini(rows.size(), 40)
		for index in limit:
			col.add_child(components.ledger_row(rows[index]))
		if rows.size() > limit:
			col.add_child(UiKit.label("Đang hiển thị %d dòng mới nhất trên %d dòng." % [limit, rows.size()], 7, UiKit.MUTED))


func _report_position_text(case_data: Dictionary) -> String:
	var index := 0
	match state.case_stage(case_data):
		ReportCenterTypes.STAGE_L1:
			index = 1
		ReportCenterTypes.STAGE_APPEAL:
			index = 2
		ReportCenterTypes.STAGE_REVIEW:
			index = 3
		ReportCenterTypes.STAGE_DONE:
			index = 4
	var pipeline := ""
	for i in STAGE_STEPS.size():
		if i > 0:
			pipeline += " → "
		pipeline += str(STAGE_STEPS[i]) if i <= index else "·"
	return "Tiến độ: %s · %s · %s" % [pipeline, state.countdown_text(case_data), _deposit_text(case_data)]


func _deposit_text(case_data: Dictionary) -> String:
	var state_text := str(case_data.get("deposit_state", "Đang giữ · chu kỳ 90 ngày"))
	if ReportCenterTypes.is_resolved(case_data):
		return state_text
	return "%s · còn %d ngày" % [state_text, state.deposit_days_left(case_data)]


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
	input.add_theme_font_size_override("font_size", 11)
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
	area.add_theme_font_size_override("font_size", 12)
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
	var case_data: Dictionary = state.case_for(str(story.get("id", "")), reason)
	if case_data.is_empty():
		return ""
	if ReportCenterTypes.is_resolved(case_data):
		return "Vụ việc này đã có kết luận cuối cùng; không thể gửi thêm tố cáo cùng nhóm lỗi."
	if state.has_reported(str(case_data.get("id", ""))):
		return "Bạn đã có một suất tố cáo cho vụ việc này; mỗi tài khoản chỉ một lượt độc lập."
	if state.case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return "Vụ việc đã đủ 5 độc giả và đang ở bước %s." % ReportCenterTypes.stage_label(state.case_stage(case_data))
	if int(Time.get_unix_time_from_system()) >= int(case_data.get("window_deadline", 0)):
		return "Cửa sổ gom 30 ngày của vụ này đã đóng; cọc 20 INK của người gửi trước đã được hoàn."
	return ""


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
		"Khả dụng %s INK · đang khóa %s INK. Mỗi lượt tố cáo khóa 20 INK trong cửa sổ 30 ngày; hết hạn mà chưa đủ 5 độc giả thì hoàn 100%%." % [UiKit.token(state.wallet_available()), UiKit.token(state.wallet_locked())],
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
		box.add_child(UiKit.wrap("Vụ việc mới: cửa sổ 30 ngày mở từ lượt tố cáo hợp lệ đầu tiên. Đủ 5 độc giả khác nhau mới mở phễu 48h với ngưỡng 10 phiếu.", 7, UiKit.MUTED))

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
	var min_chars := 30 if StoryOriginEngine.normalize_reason(str(submit_form.get("reason", ""))) == StoryOriginEngine.REASON_FAKE_SOURCE else 12
	if problem.is_empty() and str(submit_form.get("evidence", "")).strip_edges().length() < min_chars:
		problem = "Bằng chứng cần ít nhất %d ký tự." % min_chars
	if problem.is_empty() and str(submit_form.get("scope", "story")) == "chapter" and str(submit_form.get("chapters", "")).strip_edges().is_empty():
		problem = "Nhập chương cụ thể cần tố cáo."
	if problem.is_empty() and state.wallet_available() < ReportCenterTypes.REPORT_DEPOSIT_INK - 0.000001:
		problem = "Cần 20 INK khả dụng. Hãy nạp thêm INK vào ví."
	if problem.is_empty():
		hint.text = "Sẵn sàng gửi · khóa 20 INK · tối đa 1 lượt / tài khoản / vụ việc."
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
	var result: Dictionary = state.submit_report(
		story,
		str(submit_form.get("reason", ReportCenterTypes.REASONS[0])),
		evidence,
		chapters,
		str(submit_form.get("scope", "story")),
		app.current_user_label(),
		source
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
		"note": "",
		"stake": UiKit.token(ReportCenterTypes.MODERATION_STAKE_INK)
	}
	app.wallet_state.sync_pi_from_store()
	_refresh_vote_form()


func _vote_blocked_reason(case_data: Dictionary) -> String:
	var lock := state.moderation_notice()
	if not lock.is_empty():
		return lock
	if not state.accepting():
		return "Bạn đang tắt nhận ca kiểm duyệt; bật lại công tắc nhận ca để duyệt."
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
	var tier := 1 if stage == ReportCenterTypes.STAGE_L1 else maxi(1, state.current_tier())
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

	box.add_child(_field_label("Cọc kiểm duyệt · tối thiểu 1 INK"))
	var stake_input := _line_edit(str(vote_form.get("stake", "5")))
	stake_input.placeholder_text = "Số INK"
	stake_input.text_changed.connect(func(text: String) -> void:
		vote_form["stake"] = text
		_update_vote_state(hint, submit_button)
	)
	box.add_child(stake_input)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 5)
	for amount in [1.0, 5.0, 10.0, 20.0]:
		var preset_value := float(amount)
		var preset := UiKit.chip("%s INK" % UiKit.token(preset_value), false, 8)
		preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preset.pressed.connect(func() -> void:
			stake_input.text = UiKit.token(preset_value)
		)
		presets.add_child(preset)
	box.add_child(presets)

	var wallet_note := "Cọc hoàn 100%% nếu phiếu trùng kết luận cuối cùng; phiếu sai mất cọc. Vòng Cấp 1 ≥ 90%% chỉ là kết quả sơ bộ, khoản chia chốt sau bước tác giả / xét lại."
	if stage != ReportCenterTypes.STAGE_L1:
		wallet_note = "Cọc hoàn 100%% nếu phiếu trùng kết luận cuối cùng; phiếu sai mất cọc. Phiếu xét lại chia 80%% quỹ theo trọng số cấp bậc."
	box.add_child(UiKit.wrap(wallet_note, 7, UiKit.MUTED))
	box.add_child(hint)
	submit_button.pressed.connect(func() -> void:
		_submit_vote(str(vote_form.get("note", "")), str(vote_form.get("stake", "0")))
	)
	footer.add_child(submit_button)
	_update_vote_state(hint, submit_button)


func _update_vote_state(hint: Label, button: Button) -> void:
	var problem := ""
	var stake := WalletTypes.parse_amount(str(vote_form.get("stake", "")))
	if str(vote_form.get("note", "")).strip_edges().length() < 4:
		problem = "Nhập ghi chú kiểm duyệt ngắn (ít nhất 4 ký tự)."
	elif stake < 1.0:
		problem = "Cọc kiểm duyệt tối thiểu 1 INK."
	elif stake > state.wallet_available() + 0.000001:
		problem = "Số dư khả dụng không đủ cho cọc %s INK." % UiKit.token(stake)
	if problem.is_empty():
		hint.text = "Sẽ khóa %s INK · hoàn 100%% nếu phiếu đúng, mất cọc nếu sai." % UiKit.token(stake)
		hint.add_theme_color_override("font_color", UiKit.OK)
		button.disabled = false
	else:
		hint.text = problem
		hint.add_theme_color_override("font_color", UiKit.ACCENT)
		button.disabled = true


func _submit_vote(note: String, stake_input: String) -> void:
	var case_id := str(vote_form.get("case_id", ""))
	if case_id.is_empty():
		return
	var stake := WalletTypes.parse_amount(stake_input)
	var result: Dictionary = state.place_vote(
		case_id,
		str(vote_form.get("verdict", ReportCenterTypes.VERDICT_VIOLATION)),
		note,
		stake,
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
		app.toast("Chỉ tác giả của tác phẩm mới khiếu nại được. Đổi sang tài khoản Tác giả · Hạ Vũ để thử.")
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
	box.add_child(UiKit.label("%s · %s · Đồng thuận vi phạm %d%%" % [str(case_data.get("story_title", "Tác phẩm")), str(case_data.get("reason", "")), state.approval_percent(case_data)], 10, UiKit.INK, true))
	box.add_child(components.evidence_block(case_data))
	box.add_child(components.l1_votes_block(case_data))
	box.add_child(UiKit.wrap("Hệ thống chưa chia INK ở bước này. Hồ sơ và tỷ lệ đồng thuận đã gửi cho tác giả; khiếu nại sẽ chuyển Cấp 2 & Cấp 3, hoặc 50% kiểm duyệt Cấp 1 nếu hệ thống chưa có Cấp 2.", 7, UiKit.MUTED))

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
		hint.text = "Sẵn sàng gửi · khóa 100 INK · hoàn nếu khiếu nại được chấp nhận."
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
		var tier := 1 if state.case_stage(case_data) == ReportCenterTypes.STAGE_L1 else maxi(1, state.current_tier())
		var vote_button := _submit_button("Bỏ phiếu Cấp %d" % tier)
		vote_button.pressed.connect(func() -> void: _open_vote_modal(case_id))
		footer.add_child(vote_button)
	elif state.is_author_of(case_data) and state.case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL and _appeal_open(case_data):
		var appeal_button := _submit_button("Khiếu nại · cọc 100 INK")
		appeal_button.pressed.connect(func() -> void: _open_appeal_modal(case_id))
		footer.add_child(appeal_button)
func _next_step_text(case_data: Dictionary) -> String:
	match state.case_stage(case_data):
		ReportCenterTypes.STAGE_COLLECT:
			var progress := state.collection_progress(case_data)
			var count := int(progress.get("count", 0))
			if count >= ReportCenterTypes.REPORT_THRESHOLD:
				return "Đã đủ 5 độc giả; phễu 48h mở ngay khi hệ thống quét hạn gom."
			return "Cần thêm %d độc giả trong %s. Chưa đủ 5 độc giả thì 20 INK của mỗi người gửi vẫn bị khóa; hết 30 ngày hệ thống hoàn 100%%." % [ReportCenterTypes.REPORT_THRESHOLD - count, state.countdown_text(case_data)]
		ReportCenterTypes.STAGE_L1:
			var funnel := state.funnel_state(case_data)
			return "Phễu 48h: %d/%d phiếu · đồng thuận vi phạm %d%% (cần ≥ 90%%). Thiếu 10 phiếu khi hết 48h sẽ tự gia hạn đúng 1 lần 48h (đã dùng %d/%d); vẫn thiếu thì vụ bị gỡ. Chưa chia INK ở bước này." % [
				state.l1_votes(case_data).size(),
				ReportCenterTypes.FUNNEL_MIN_VOTES,
				state.approval_percent(case_data),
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
			return "%s · %d/%d phiếu đã nộp. Đủ phiên sẽ chốt vi phạm / không vi phạm và chia quỹ 20%% / 80%%." % [ReportCenterTypes.route_label(str(review_appeal.get("route", ""))), state.review_votes(case_data).size(), assigned.size()]
		ReportCenterTypes.STAGE_DONE:
			if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
				return "Cửa sổ 30 ngày đã đóng khi chưa đủ 5 độc giả; 20 INK đã hoàn cho từng người gửi, cọc tác phẩm tiếp tục chu kỳ 90 ngày."
			if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED:
				return "Vụ đã bị gỡ vì thiếu phiếu sau 48h + 1 lần gia hạn; hoàn 20 INK cọc tố cáo và 100% cọc kiểm duyệt, cọc tác phẩm tiếp tục chu kỳ 90 ngày."
			return "Kết luận cuối cùng đã chốt; bảng kê 20%% / 80%% và các dòng hoàn cọc nằm trong sổ cái."
	return ""
