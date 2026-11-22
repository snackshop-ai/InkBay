class_name ReportCenterComponents
extends RefCounted

var app: Control
var state: ReportCenterState
var wallet: WalletState


func _init(p_app: Control) -> void:
	app = p_app
	state = p_app.report_center
	wallet = p_app.wallet_state


# ---------------------------------------------------------------- header

func header_card(accounts: Array, on_switch: Callable, on_toggle: Callable, on_ledger: Callable) -> Control:
	var profile := state.profile()
	var card := UiKit.panel(UiKit.PINE, 20, Color("#3b4c43"), 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.add_child(MobileUi.avatar(str(profile.get("name", "Đ")), UiKit.ACCENT, 40, 16))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 2)
	identity.add_child(UiKit.tracked("VAI HIỆN TẠI · TRUNG TÂM TỐ CÁO", 6, Color(0.96, 0.92, 0.85, 0.55), 1))
	identity.add_child(UiKit.label(str(profile.get("name", "Độc giả")), 16, UiKit.CREAM, true))
	var tier_row := HFlowContainer.new()
	tier_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_row.add_theme_constant_override("h_separation", 4)
	tier_row.add_theme_constant_override("v_separation", 3)
	var ineligible := state.moderation_status() == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE
	if ineligible:
		tier_row.add_child(UiKit.badge("Hồ sơ chưa kích hoạt", UiKit.PINE, UiKit.GOLD_BRIGHT))
		tier_row.add_child(UiKit.badge("Chỉ độc giả thuần túy", UiKit.CREAM, Color(1, 1, 1, 0.12)))
	else:
		tier_row.add_child(UiKit.badge(ReportCenterTypes.tier_label(state.current_tier()), UiKit.PINE, UiKit.GOLD_BRIGHT))
		tier_row.add_child(UiKit.badge(ReportCenterTypes.weight_x(state.current_tier()), UiKit.PINE, UiKit.GOLD_BRIGHT))
		if state.moderation_status() == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
			tier_row.add_child(UiKit.badge("Đã khóa · xung đột lợi ích", Color("#ffe0d6"), Color(0.72, 0.26, 0.2, 0.55)))
		tier_row.add_child(UiKit.badge("%d%% chính xác" % state.accuracy_percent(), UiKit.CREAM, Color(1, 1, 1, 0.12)))
		tier_row.add_child(UiKit.badge("%d ca" % state.completed_votes(), UiKit.CREAM, Color(1, 1, 1, 0.12)))
	identity.add_child(tier_row)
	top.add_child(identity)
	box.add_child(top)

	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))

	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 6)
	money_row.add_child(_dark_stat("INK KHẢ DỤNG", UiKit.token(state.wallet_available()), "≈ %.2f Pi · 100 INK = 1 Pi" % ReportCenterTypes.pi(state.wallet_available()), UiKit.CREAM))
	money_row.add_child(_dark_stat("ĐANG KHÓA", UiKit.token(state.wallet_locked()), "cọc tố cáo · khiếu nại · kiểm duyệt", UiKit.GOLD_BRIGHT))
	box.add_child(money_row)

	var access := HBoxContainer.new()
	access.add_theme_constant_override("separation", 6)
	if ineligible:
		access.add_child(_dark_stat("CẤP BẬC", "Chưa mở", "cần tài khoản độc giả thuần túy", UiKit.CREAM))
	else:
		access.add_child(_dark_stat("CẤP BẬC", ReportCenterTypes.tier_short(state.current_tier()), "trọng số %s" % ReportCenterTypes.weight_x(state.current_tier()), UiKit.CREAM))
	access.add_child(_dark_stat("TRẠNG THÁI DUYỆT", "ĐANG MỞ" if state.accepting() else "TẠM DỪNG", "nhận ca Cấp 1 / xét lại" , UiKit.GOLD_BRIGHT if state.accepting() else Color("#ffd3c6")))
	box.add_child(access)

	var lock_reason := state.moderation_notice()
	if not lock_reason.is_empty():
		var locked := UiKit.panel(Color(0.72, 0.26, 0.2, 0.22), 10, Color(0.9, 0.55, 0.42, 0.4), 1, Vector4(9, 7, 9, 7))
		var locked_box := VBoxContainer.new()
		locked_box.add_theme_constant_override("separation", 2)
		locked.add_child(locked_box)
		locked_box.add_child(UiKit.tracked("KHÓA KIỂM DUYỆT", 6, Color("#ffd3c6"), 1))
		locked_box.add_child(UiKit.wrap(lock_reason, 8, Color("#ffe8e0")))
		box.add_child(locked)
	else:
		var eligible := UiKit.panel(Color(0.35, 0.55, 0.44, 0.2), 10, Color(0.6, 0.78, 0.66, 0.32), 1, Vector4(9, 7, 9, 7))
		var eligible_box := VBoxContainer.new()
		eligible_box.add_theme_constant_override("separation", 2)
		eligible.add_child(eligible_box)
		eligible_box.add_child(UiKit.tracked("ĐỦ ĐIỀU KIỆN · ĐỘC GIẢ THUẦN TÚY", 6, UiKit.GOLD_BRIGHT, 1))
		eligible_box.add_child(UiKit.wrap("Chỉ độc giả không có huy hiệu Tác giả/Dịch giả mới được duyệt và xét lên cấp. Mã phiếu luôn ẩn danh.", 8, Color("#edf6ee")))
		box.add_child(eligible)

	var shift_row := HBoxContainer.new()
	shift_row.add_theme_constant_override("separation", 8)
	var shift_text := VBoxContainer.new()
	shift_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_text.add_theme_constant_override("separation", 1)
	shift_text.add_child(UiKit.label("Nhận ca ngẫu nhiên", 9, UiKit.CREAM))
	shift_text.add_child(UiKit.label("Tắt sẽ không nhận ca mới; phiếu đã gửi vẫn được chốt.", 7, Color(0.96, 0.92, 0.85, 0.55)))
	shift_row.add_child(shift_text)
	var toggle := UiKit.cream_button("ĐANG BẬT" if state.accepting() else "ĐANG TẮT", 8)
	if not state.accepting():
		toggle.add_theme_stylebox_override("normal", UiKit.box(Color(1, 1, 1, 0.1), 10, Color(1, 1, 1, 0.3), 1, Vector4(12, 7, 12, 7)))
		toggle.add_theme_color_override("font_color", UiKit.CREAM)
	toggle.pressed.connect(on_toggle)
	shift_row.add_child(toggle)
	box.add_child(shift_row)

	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))
	var last := state.current_last_result()
	if last.is_empty():
		box.add_child(UiKit.wrap("Chưa có kết luận mới. Kết quả chốt và bảng chia 20% / 80% sẽ hiện ngay tại đây.", 7, Color(0.96, 0.92, 0.85, 0.62)))
	else:
		var result_row := HBoxContainer.new()
		result_row.add_theme_constant_override("separation", 7)
		result_row.add_child(UiKit.dot(UiKit.GOLD_BRIGHT, 7))
		var result_text := VBoxContainer.new()
		result_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		result_text.add_theme_constant_override("separation", 1)
		result_text.add_child(UiKit.tracked("KẾT LUẬN GẦN NHẤT CỦA BẠN", 6, Color(0.96, 0.92, 0.85, 0.55), 1))
		result_text.add_child(UiKit.wrap("%s · %s" % [str(last.get("story_title", "")), ReportCenterTypes.verdict_label(str(last.get("verdict", "")))], 8, UiKit.CREAM))
		result_row.add_child(result_text)
		var payout_ink := float(last.get("user_payout_ink", 0.0))
		result_row.add_child(UiKit.label("+%s INK" % UiKit.token(payout_ink) if payout_ink > 0.0 else "không có khoản nhận", 9, UiKit.GOLD_BRIGHT if payout_ink > 0.0 else Color(0.96, 0.92, 0.85, 0.62), true))
		box.add_child(result_row)

	var account_strip := UiKit.hscroll(30)
	var account_row := HBoxContainer.new()
	account_row.add_theme_constant_override("separation", 5)
	account_strip.add_child(account_row)
	var chip_label := UiKit.label("Đổi vai thử:", 7, Color(0.96, 0.92, 0.85, 0.55))
	chip_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(chip_label)
	for account in accounts:
		var account_id := str(account[1])
		var account_name := str(account[0])
		var active := account_id == str(app.current_user_id)
		var chip := _dark_chip(account_name, active)
		chip.pressed.connect(func() -> void: on_switch.call(account_id, account_name))
		account_row.add_child(chip)
	box.add_child(account_strip)

	var ledger_link := UiKit.ghost_light("Mở sổ cái INK  ›", 8)
	ledger_link.pressed.connect(on_ledger)
	box.add_child(ledger_link)
	return card


func _dark_stat(title: String, value: String, sub: String, value_color: Color) -> Control:
	var tile := UiKit.panel(Color(1, 1, 1, 0.06), 10, Color(1, 1, 1, 0.08), 1, Vector4(8, 6, 8, 6))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	tile.add_child(box)
	box.add_child(UiKit.tracked(title, 5, Color(0.96, 0.92, 0.85, 0.55), 1))
	box.add_child(UiKit.label(value, 13, value_color, true))
	box.add_child(UiKit.wrap(sub, 6, Color(0.96, 0.92, 0.85, 0.5)))
	return tile


func _dark_chip(text: String, active: bool) -> Button:
	var chip := Button.new()
	chip.text = text
	chip.focus_mode = Control.FOCUS_NONE
	chip.add_theme_font_override("font", UiKit.ui_font())
	chip.add_theme_font_size_override("font_size", 7)
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.GOLD_BRIGHT if active else Color(1, 1, 1, 0.06), 999, UiKit.GOLD_BRIGHT if active else Color(1, 1, 1, 0.14), 1, Vector4(9, 4, 9, 4)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.GOLD_BRIGHT if active else Color(1, 1, 1, 0.12), 999, UiKit.GOLD_BRIGHT, 1, Vector4(9, 4, 9, 4)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.GOLD_BRIGHT, 999, UiKit.GOLD_BRIGHT, 1, Vector4(9, 4, 9, 4)))
	chip.add_theme_color_override("font_color", UiKit.PINE if active else UiKit.CREAM)
	chip.add_theme_color_override("font_hover_color", UiKit.PINE if active else UiKit.CREAM)
	chip.add_theme_color_override("font_pressed_color", UiKit.PINE)
	return chip


# ---------------------------------------------------------------- navigation

func tab_bar(current: String, on_pick: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var entries := [
		["cases", "01", "Vụ việc", "lưu trình & mô phỏng"],
		["shifts", "02", "Ca của tôi", "đúng cấp bậc"],
		["rank", "03", "Cấp bậc", "uy tín & trọng số"],
		["ledger", "04", "Sổ cái", "cọc & chia INK"]
	]
	for entry in entries:
		var key := str(entry[0])
		var number := str(entry[1])
		var title := str(entry[2])
		var hint := str(entry[3])
		var active := key == current
		var panel := UiKit.panel(UiKit.PINE if active else UiKit.SURFACE, 12, UiKit.PINE if active else UiKit.LINE, 1, Vector4(8, 7, 8, 7))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)
		box.add_child(UiKit.label(number, 7, UiKit.GOLD_BRIGHT if active else UiKit.MUTED))
		box.add_child(UiKit.label(title, 9, UiKit.CREAM if active else UiKit.INK, true))
		box.add_child(UiKit.label(hint, 5, Color(0.96, 0.92, 0.85, 0.6) if active else UiKit.MUTED))
		MobileUi.press(panel, func() -> void: on_pick.call(key))
		row.add_child(panel)
	return row


func section_head(title: String, count_text: String = "", action_text: String = "", action: Callable = Callable()) -> Control:
	var has_action := not action_text.is_empty() and action.is_valid()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if not has_action:
		row.add_child(UiKit.wrap(title, 15, UiKit.INK, true))
		if not count_text.is_empty():
			var plain_badge := UiKit.badge(count_text, UiKit.ACCENT, UiKit.ACCENT_SOFT)
			plain_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
			plain_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(plain_badge)
		return row
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	stack.add_child(UiKit.wrap(title, 15, UiKit.INK, true))
	if not count_text.is_empty():
		row.add_child(UiKit.badge(count_text, UiKit.ACCENT, UiKit.ACCENT_SOFT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	var button := UiKit.ghost_button(action_text, 8)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	row.add_child(button)
	stack.add_child(row)
	return stack


# ---------------------------------------------------------------- case card

func status_badge(case_data: Dictionary) -> Control:
	var tone := status_tone(state.status_tone_key(case_data))
	return UiKit.badge(state.status_label(case_data), tone[0], tone[1])


func status_tone(key: String) -> Array:
	match key:
		"violation":
			return [Color("#fff6f1"), UiKit.ACCENT]
		"clean":
			return [UiKit.OK, UiKit.OK_SOFT]
		"expired":
			return [UiKit.MUTED, UiKit.PAPER_DEEP]
		"appeal":
			return [UiKit.WARN_INK, UiKit.WARN_BG]
		_:
			return [UiKit.ACCENT, UiKit.ACCENT_SOFT]


func case_card(case_data: Dictionary, main_text: String, on_main: Callable, on_detail: Callable, show_pipeline: bool = true) -> Control:
	var story: Dictionary = app.store.story_by_slug(str(case_data.get("story_slug", "")))
	if story.is_empty():
		story = {"title": str(case_data.get("story_title", "Tác phẩm")), "author": str(case_data.get("author", "Tác giả")), "glyph": "N"}
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(MobileUi.cover(story, 32, 44, 15, 8, false))
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	var story_title := UiKit.label(str(case_data.get("story_title", "Tác phẩm")), 11, UiKit.INK, true)
	story_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(story_title)
	title_col.add_child(UiKit.label("%s · %s" % [str(case_data.get("author", "Tác giả")), ReportCenterTypes.stage_label(state.case_stage(case_data))], 7, UiKit.MUTED))
	top.add_child(title_col)
	top.add_child(status_badge(case_data))
	box.add_child(top)

	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 4)
	meta.add_theme_constant_override("v_separation", 4)
	meta.add_child(UiKit.badge(str(case_data.get("reason", "Vi phạm")), UiKit.INK_2, UiKit.PAPER_DEEP))
	var chapters := str(case_data.get("chapters", ""))
	if not chapters.is_empty():
		meta.add_child(UiKit.badge(chapters, UiKit.MUTED, UiKit.PAPER_2))
	meta.add_child(deposit_chip(case_data))
	var appeal := state.appeal_of(case_data)
	if bool(appeal.get("deposit_paid", false)):
		meta.add_child(UiKit.badge("Khiếu nại · cọc 100 INK", UiKit.WARN_INK, UiKit.WARN_BG))
	if not state.my_vote_in(case_data).is_empty():
		meta.add_child(UiKit.badge("Đã bỏ phiếu · không sửa", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(meta)

	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 5)
	var progress := state.collection_progress(case_data)
	var funnel := state.funnel_state(case_data)
	var collect_stage := str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT
	var dismissed := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED or bool(case_data.get("final", {}).get("dismissed", false))
	var reader_value := "%d/%d" % [int(progress.get("count", 0)), ReportCenterTypes.REPORT_THRESHOLD] if collect_stage else "%d" % int(progress.get("count", 0))
	metrics.add_child(metric_tile("ĐỘC GIẢ TỐ CÁO", reader_value, "ngưỡng 5 · cửa sổ 30 ngày" if collect_stage else "đã đạt ngưỡng mở phễu"))
	metrics.add_child(metric_tile("PHIẾU C1", "%d/%d" % [state.l1_votes(case_data).size(), ReportCenterTypes.FUNNEL_MIN_VOTES], "48h · gia hạn %d/%d" % [int(funnel.get("extension_count", 0)), ReportCenterTypes.FUNNEL_MAX_EXTENSIONS]))
	var agreement_value := "%d%%" % state.approval_percent(case_data)
	var agreement_note := "mốc ≥ 90% vi phạm"
	if dismissed:
		agreement_value = "—"
		agreement_note = "gỡ vì thiếu 10 phiếu"
	elif str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_L1 and state.l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES:
		agreement_note = "tạm tính · cần ≥ 10 phiếu"
	metrics.add_child(metric_tile("ĐỒNG THUẬN", agreement_value, agreement_note))
	box.add_child(metrics)

	if show_pipeline:
		box.add_child(pipeline_diagram(case_data, true))

	var evidence := str(case_data.get("evidence", "")).strip_edges()
	if not evidence.is_empty():
		box.add_child(UiKit.wrap(_excerpt(evidence, 120), 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(state.countdown_text(case_data), 7, UiKit.MUTED))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var main := UiKit.button(main_text, true, 9)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.custom_minimum_size = Vector2(0, 34)
	main.pressed.connect(on_main)
	actions.add_child(main)
	var detail := UiKit.ghost_button("Chi tiết", 8)
	detail.pressed.connect(on_detail)
	actions.add_child(detail)
	box.add_child(actions)
	return card


func metric_tile(title: String, value: String, sub: String) -> Control:
	var tile := UiKit.panel(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(6, 5, 6, 5))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	tile.add_child(box)
	box.add_child(UiKit.tracked(title, 4, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 9, UiKit.INK, true))
	box.add_child(UiKit.wrap(sub, 5, UiKit.MUTED))
	return tile


func deposit_chip(case_data: Dictionary) -> Control:
	var deposit := float(case_data.get("story_deposit_ink", ReportCenterTypes.STORY_DEPOSIT_INK))
	var text := "Cọc tác phẩm %s INK" % UiKit.token(deposit)
	if deposit <= 0.0:
		text = "Cọc 1.000 INK đã tịch thu"
	return UiKit.badge(text, UiKit.WARN_INK if deposit > 0.0 else UiKit.ACCENT, UiKit.WARN_BG if deposit > 0.0 else UiKit.ACCENT_SOFT)


# ---------------------------------------------------------------- pipeline

func pipeline_diagram(case_data: Dictionary, compact: bool = false) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var stage := state.case_stage(case_data)
	var progress := state.collection_progress(case_data)
	var appeal := state.appeal_of(case_data)
	var l1 := state.l1_of(case_data)
	var funnel := state.funnel_state(case_data)
	var dismissed := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED or bool(case_data.get("final", {}).get("dismissed", false))
	var closing_label := "Gỡ vụ · hoàn cọc" if dismissed else "Chốt 20% / 80%"
	var closing_detail := "Thiếu phiếu sau 48h + gia hạn" if dismissed else "Từ 1.000 INK + 100 INK khiếu nại"
	var steps := [
		["Gom 30 ngày", "Ngưỡng 5 độc giả · %d/5" % int(progress.get("count", 0)), stage == ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STAGE_COLLECT],
		["Phễu 48h", "%d/10 phiếu · %d%% đồng thuận%s" % [state.l1_votes(case_data).size(), state.approval_percent(case_data), " · đã gia hạn" if int(funnel.get("extension_count", 0)) > 0 else ""], stage == ReportCenterTypes.STAGE_L1, ReportCenterTypes.STAGE_L1],
		["Tác giả", "Nhận hồ sơ · khiếu nại cọc 100 INK", stage == ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STAGE_APPEAL],
		["Xét lại", ReportCenterTypes.route_label(str(appeal.get("route", ""))) if str(appeal.get("route", "")) != "" else "50% C1 hoặc C2 & C3", stage == ReportCenterTypes.STAGE_REVIEW, ReportCenterTypes.STAGE_REVIEW],
		[closing_label, closing_detail, stage == ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STAGE_DONE]
	]
	for step in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var active := bool(step[2])
		var done := _stage_done(stage, str(step[3]))
		if dismissed and (str(step[3]) == ReportCenterTypes.STAGE_APPEAL or str(step[3]) == ReportCenterTypes.STAGE_REVIEW):
			done = false
		var dot_color := UiKit.PAPER_DEEP
		if active:
			dot_color = UiKit.GOLD
		elif done:
			dot_color = UiKit.OK
		row.add_child(UiKit.dot(dot_color, 8))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.add_child(UiKit.label(str(step[0]), 7 if compact else 8, UiKit.INK if active or done else UiKit.MUTED, active))
		text.add_child(UiKit.label(str(step[1]), 5 if compact else 6, UiKit.MUTED))
		row.add_child(text)
		if active:
			row.add_child(UiKit.badge("Đang ở đây", UiKit.PINE, UiKit.GOLD_BRIGHT))
		elif done:
			row.add_child(UiKit.badge("Xong", UiKit.OK, UiKit.OK_SOFT))
		box.add_child(row)
	if not compact:
		var gate := state.approval(case_data)
		var closing := "vụ đã gỡ · hoàn cọc tố cáo và kiểm duyệt" if dismissed else "kết quả %s" % ReportCenterTypes.verdict_label(str(l1.get("result", "")))
		var line := "Phễu: %d/%d phiếu · %d%% đồng thuận vi phạm (mốc 90%%) · gia hạn %d/%d · %s" % [
			state.l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			int(gate.get("ratio_permille", 0)) / 10,
			int(funnel.get("extension_count", 0)),
			ReportCenterTypes.FUNNEL_MAX_EXTENSIONS,
			closing
		]
		box.add_child(UiKit.wrap(line, 6, UiKit.MUTED))
	return box


func _stage_done(current: String, step_stage: String) -> bool:
	var order := [ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STAGE_L1, ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STAGE_REVIEW, ReportCenterTypes.STAGE_DONE]
	var current_index := order.find(current)
	var step_index := order.find(step_stage)
	return current_index > step_index and current_index >= 0 and step_index >= 0


# ---------------------------------------------------------------- votes & appeal

func vote_row(vote: Dictionary, show_note: bool = true) -> Control:
	var tier := int(vote.get("tier", 1))
	var verdict := str(vote.get("verdict", ""))
	var tone := UiKit.OK if verdict == ReportCenterTypes.VERDICT_CLEAN else UiKit.ACCENT
	var card := UiKit.panel(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(8, 6, 8, 6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	var code := str(vote.get("anon_code", ""))
	if code.is_empty():
		code = ModeratorRankEngine.session_code(str(vote.get("case_id", "")), str(vote.get("user_id", "")), tier)
	head.add_child(UiKit.label(code, 8, UiKit.INK, true))
	head.add_child(UiKit.badge(ReportCenterTypes.tier_short(tier), UiKit.GOLD if tier < 3 else UiKit.ACCENT, UiKit.PAPER_DEEP))
	head.add_child(UiKit.badge(ReportCenterTypes.weight_x(tier), UiKit.INK_2, UiKit.PAPER_DEEP))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(ReportCenterTypes.verdict_label(verdict), 7, tone, true))
	box.add_child(head)
	if show_note:
		box.add_child(UiKit.wrap(str(vote.get("note", "")), 6, UiKit.MUTED))
	return card


func l1_votes_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var votes := state.l1_votes(case_data)
	var gate := state.approval(case_data)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("PHIẾU CẤP 1 · ẨN DANH", 6, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d/%d phiếu · %d%%" % [votes.size(), ReportCenterTypes.FUNNEL_MIN_VOTES, int(round(float(gate.get("ratio_permille", 0)) / 10.0))], UiKit.WARN_INK if bool(gate.get("met", false)) else UiKit.MUTED, UiKit.WARN_BG if bool(gate.get("met", false)) else UiKit.PAPER_DEEP))
	box.add_child(head)
	if votes.is_empty():
		box.add_child(UiKit.wrap("Chưa có phiếu Cấp 1. Phễu mở khi vụ đủ 5 độc giả; cần ≥10 phiếu trong 48h, gia hạn tối đa 1 lần.", 6, UiKit.MUTED))
		return box
	for vote in votes:
		box.add_child(vote_row(vote))
	return box


func appeal_block(case_data: Dictionary) -> Control:
	var appeal := state.appeal_of(case_data)
	var card := UiKit.panel(UiKit.WARN_BG if str(appeal.get("deposit_paid", false)) else UiKit.PAPER_2, 12, UiKit.WARN_LINE if str(appeal.get("deposit_paid", false)) else UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("KHIẾU NẠI CỦA TÁC GIẢ", 6, UiKit.WARN_INK, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge(_appeal_state_label(str(appeal.get("state", ""))), UiKit.WARN_INK, UiKit.WARN_BG if str(appeal.get("state", "")) != ReportCenterTypes.APPEAL_NONE else UiKit.PAPER_DEEP))
	box.add_child(head)
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_NONE:
		box.add_child(UiKit.wrap("Vụ việc chưa tới bước gửi hồ sơ cho tác giả.", 7, UiKit.MUTED))
		return card
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
		box.add_child(UiKit.wrap("Hệ thống đã gửi toàn bộ chi tiết tố cáo, nhóm lỗi, bằng chứng và tỷ lệ đồng thuận. Tác giả có thể khiếu nại bằng cọc 100 INK.", 7, UiKit.INK_2))
	if not str(appeal.get("reason", "")).is_empty():
		box.add_child(UiKit.label("Lý do phản biện", 7, UiKit.MUTED))
		box.add_child(UiKit.wrap(str(appeal.get("reason", "")), 8, UiKit.INK))
	if not str(appeal.get("evidence", "")).is_empty():
		box.add_child(UiKit.label("Bằng chứng khiếu nại", 7, UiKit.MUTED))
		box.add_child(UiKit.wrap(str(appeal.get("evidence", "")), 8, UiKit.INK))
	if str(appeal.get("route", "")) != "":
		box.add_child(UiKit.label("Tuyến xét lại: %s · %d phiếu đã nộp" % [ReportCenterTypes.route_label(str(appeal.get("route", ""))), state.review_votes(case_data).size()], 7, UiKit.MUTED))
	box.add_child(UiKit.label("Cọc khiếu nại 100 INK (%s) · hoàn nếu được chấp nhận." % ReportCenterTypes.pi_text(ReportCenterTypes.APPEAL_DEPOSIT_INK), 6, UiKit.MUTED))
	return card


func review_votes_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var votes := state.review_votes(case_data)
	if votes.is_empty():
		return box
	box.add_child(UiKit.tracked("PHIẾU XÉT LẠI · ẨN DANH", 6, UiKit.GOLD, 1))
	for vote in votes:
		box.add_child(vote_row(vote))
	return box


func evidence_block(case_data: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("BẰNG CHỨNG ĐỐI CHIẾU", 6, UiKit.ACCENT, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("Ẩn danh", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.wrap(str(case_data.get("evidence", "Chưa có mô tả.")), 9, UiKit.INK, true))
	var chapters := str(case_data.get("chapters", ""))
	if not chapters.is_empty():
		box.add_child(UiKit.label("Phạm vi: %s" % chapters, 7, UiKit.INK_2))
	var source := str(case_data.get("source", ""))
	if not source.is_empty():
		box.add_child(UiKit.label("Nguồn đối chiếu: %s" % source, 7, UiKit.MUTED))
	var progress := state.collection_progress(case_data)
	box.add_child(UiKit.label("%d người tố cáo hợp lệ · cửa sổ gom 30 ngày · gửi lúc %s" % [int(progress.get("count", 0)), _date_text(int(case_data.get("window_started_at", 0)))], 6, UiKit.MUTED))
	return card


func _appeal_state_label(appeal_state: String) -> String:
	match appeal_state:
		ReportCenterTypes.APPEAL_OPEN:
			return "CHỜ TÁC GIẢ"
		ReportCenterTypes.APPEAL_REVIEWING:
			return "ĐANG XÉT LẠI"
		ReportCenterTypes.APPEAL_ACCEPTED:
			return "CHẤP NHẬN KHIẾU NẠI"
		ReportCenterTypes.APPEAL_REJECTED:
			return "BÁC KHIẾU NẠI"
		ReportCenterTypes.APPEAL_NOT_FILED:
			return "TÁC GIẢ KHÔNG KHIẾU NẠI"
	return "CHƯA MỞ"


# ---------------------------------------------------------------- allocation

func allocation_table(plan: Dictionary, verdict: String, with_appeal: bool = false) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.tracked("BẢNG KÊ MINH BẠCH · 20% / 80%", 6, UiKit.GOLD, 1))
	var total := float(plan.get("total_ink", 0.0))
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		var fund_text := "%s INK · 1.000 cọc tác phẩm + 100 cọc khiếu nại" % UiKit.token(total) if with_appeal else "%s INK · 1.000 cọc tác phẩm (không khiếu nại)" % UiKit.token(total)
		box.add_child(_money_row("Tổng quỹ tịch thu", fund_text, UiKit.ACCENT, ReportCenterTypes.pi_text(total)))
		var reporter_pool := float(plan.get("reporter_pool_ink", 0.0))
		var moderator_pool := float(plan.get("moderator_pool_ink", 0.0))
		var reporter_count := int(plan.get("reporter_count", 0))
		box.add_child(_money_row("20% cho người tố cáo đúng", "%s INK" % UiKit.token(reporter_pool), UiKit.ACCENT, "%s từ quỹ" % ReportCenterTypes.pi_text(reporter_pool)))
		if reporter_count > 0:
			box.add_child(_note("%d người × %s INK chia đều · hoàn thêm 20 INK cọc gốc mỗi người." % [reporter_count, UiKit.token(float(plan.get("reporter_share_ink", 0.0)))]))
		else:
			box.add_child(_note("Không có người tố cáo hợp lệ: phần 20% nhập quỹ xử lý hệ thống."))
		box.add_child(_money_row("80% cho kiểm duyệt đúng", "%s INK" % UiKit.token(moderator_pool), UiKit.OK, "chia theo trọng số 1.00x / 1.25x / 1.50x"))
		_add_tier_shares(box, plan)
		box.add_child(_note("Hoàn 100%% cọc kiểm duyệt cho phiếu đúng (tổng %s INK). Phiếu sai mất cọc." % UiKit.token(float(plan.get("moderator_refund_total_ink", 0.0)))))
	else:
		box.add_child(_money_row("Cọc tác phẩm giữ nguyên", "1.000 INK", UiKit.OK, "hoàn đủ sau 90 ngày nếu không vi phạm"))
		if with_appeal:
			box.add_child(_money_row("Hoàn cọc khiếu nại", "100 INK", UiKit.OK, "khiếu nại được chấp nhận"))
		box.add_child(_money_row("Cọc tố cáo không đủ căn cứ", "%s INK" % UiKit.token(float(plan.get("forfeited_reporter_ink", 0.0))), UiKit.ACCENT, "chuyển cho phiếu Không vi phạm theo sổ cái"))
		_add_tier_shares(box, plan)
		box.add_child(_note("Hoàn 100%% cọc kiểm duyệt cho phiếu đúng (tổng %s INK)." % UiKit.token(float(plan.get("moderator_refund_total_ink", 0.0)))))
	box.add_child(_money_row("Phần lẻ về quỹ xử lý", "%s INK" % UiKit.token(float(plan.get("system_remainder_ink", 0.0))), UiKit.MUTED, "không in thêm INK"))
	box.add_child(UiKit.wrap("Mọi khoản chia lấy từ cọc đã khóa của tác phẩm, cọc khiếu nại và bên thua. Tỷ giá 100 INK = 1 Pi.", 6, UiKit.MUTED))
	return card


func _add_tier_shares(box: VBoxContainer, plan: Dictionary) -> void:
	var shares: Array = plan.get("moderator_shares", [])
	if shares.is_empty():
		box.add_child(_note("Chưa có phiếu đúng: phần này nhập quỹ xử lý hệ thống."))
		return
	for tier in [1, 2, 3]:
		var tier_index := int(tier)
		var count := 0
		var total := 0.0
		var unit := 0.0
		for share in shares:
			if int(share.get("tier", 0)) == tier_index:
				count += 1
				total += float(share.get("share_ink", 0.0))
				unit = float(share.get("share_ink", 0.0))
		if count <= 0:
			continue
		box.add_child(_money_row("Cấp %d · %d phiếu · %s" % [tier_index, count, ReportCenterTypes.weight_x(tier_index)], "%s INK" % UiKit.token(total), UiKit.INK_2, "mỗi phiếu %s INK" % UiKit.token(unit)))


func resolution_block(case_data: Dictionary) -> Control:
	var resolution: Dictionary = case_data.get("final", {})
	var verdict := str(resolution.get("verdict", ""))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED:
		box.add_child(UiKit.badge("Thiếu phiếu · đã gỡ khỏi trung tâm", UiKit.MUTED, UiKit.PAPER_DEEP))
		box.add_child(UiKit.wrap("Sau 48h và 1 lần gia hạn vẫn chưa đủ 10 phiếu hợp lệ. Vụ được gỡ khỏi danh sách hoạt động; hoàn 20 INK cọc tố cáo cho từng người gửi và 100% cọc kiểm duyệt cho người đã chấm. Cọc tác phẩm tiếp tục chu kỳ 90 ngày.", 8, UiKit.INK_2))
		var refund_total := float(resolution.get("refund_total_ink", 0.0))
		if refund_total > 0.0:
			box.add_child(_money_row("Tổng hoàn cọc (tố cáo + kiểm duyệt)", _signed(refund_total), UiKit.OK, ReportCenterTypes.pi_text(refund_total)))
		return card
	if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
		box.add_child(UiKit.badge("Quá hạn gom · đã hoàn 20 INK", UiKit.MUTED, UiKit.PAPER_DEEP))
		box.add_child(UiKit.wrap("Cửa sổ 30 ngày kết thúc khi chưa đủ 5 độc giả tố cáo. Không mở phễu kiểm duyệt; cọc tác phẩm tiếp tục chu kỳ 90 ngày.", 8, UiKit.INK_2))
		return card
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var tone := status_tone(state.status_tone_key(case_data))
	head.add_child(UiKit.badge("Kết luận · %s" % ReportCenterTypes.verdict_label(verdict), tone[0], tone[1]))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(_date_text(int(resolution.get("at", 0))), 6, UiKit.MUTED))
	box.add_child(head)
	box.add_child(UiKit.label("Cấp 1: %d%% đồng thuận · %s" % [int(resolution.get("agreement_permille", 0)) / 10, "có khiếu nại 100 INK" if bool(resolution.get("with_appeal", false)) else "không khiếu nại"], 7, UiKit.INK_2))
	var plan: Dictionary = resolution.get("plan", {})
	if not plan.is_empty():
		box.add_child(allocation_table(plan, verdict, bool(resolution.get("with_appeal", false))))
	var lines: Array = resolution.get("user_lines", [])
	box.add_child(UiKit.vline(1, UiKit.LINE))
	if lines.is_empty():
		box.add_child(UiKit.wrap("Phiên này tài khoản của bạn không có cọc hay khoản chia trong vụ việc.", 7, UiKit.MUTED))
	else:
		var total := 0.0
		for line in lines:
			var amount := float(line.get("amount_ink", 0.0))
			total += amount
			box.add_child(_money_row(str(line.get("label", "Khoản chốt")), _signed(amount), UiKit.OK if amount >= 0.0 else UiKit.ACCENT, ""))
		box.add_child(UiKit.label("Tổng về ví: %s · %s" % [_signed(total), ReportCenterTypes.pi_text(total)], 8, UiKit.OK if total >= 0.0 else UiKit.ACCENT, true))
	return card


func _money_row(title: String, value: String, color: Color, sub: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	left.add_child(UiKit.wrap(title, 7, UiKit.INK_2))
	if not sub.is_empty():
		left.add_child(UiKit.wrap(sub, 5, UiKit.MUTED))
	row.add_child(left)
	var right := UiKit.label(value, 8, color, true)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	return row


func _note(text: String) -> Control:
	return UiKit.wrap(text, 6, UiKit.MUTED)


# ---------------------------------------------------------------- ledger & rules

func ledger_row(entry: Dictionary) -> Control:
	var amount := float(entry.get("amount_ink", 0.0))
	var card := UiKit.panel(UiKit.SURFACE, 11, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	card.add_child(row)
	var kind := str(entry.get("kind", ""))
	row.add_child(UiKit.dot(_ledger_color(kind), 7))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.wrap(str(entry.get("label", "Sổ cái")), 8, UiKit.INK, true))
	text.add_child(UiKit.wrap(str(entry.get("detail", "")), 6, UiKit.MUTED))
	text.add_child(UiKit.label(_date_text(int(entry.get("at", 0))), 5, UiKit.MUTED))
	row.add_child(text)
	var value_col := VBoxContainer.new()
	value_col.add_theme_constant_override("separation", 1)
	if amount != 0.0:
		var value := UiKit.label(_signed(amount), 9, UiKit.OK if amount > 0.0 else UiKit.ACCENT, true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_col.add_child(value)
		var pi_label := UiKit.label("≈ %.2f Pi" % ReportCenterTypes.pi(absf(amount)), 5, UiKit.MUTED)
		pi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_col.add_child(pi_label)
	else:
		value_col.add_child(UiKit.badge(_ledger_state_text(kind), UiKit.WARN_INK if _is_lock(kind) else UiKit.ACCENT, UiKit.WARN_BG if _is_lock(kind) else UiKit.ACCENT_SOFT))
	row.add_child(value_col)
	return card


func _ledger_color(kind: String) -> Color:
	if kind.ends_with("forfeit") or kind.ends_with("stake"):
		return UiKit.ACCENT
	if kind.ends_with("refund") or kind.ends_with("reward"):
		return UiKit.OK
	return UiKit.GOLD


func _is_lock(kind: String) -> bool:
	return kind == "report_deposit" or kind == "moderation_stake" or kind == "appeal_deposit"


func _ledger_state_text(kind: String) -> String:
	if _is_lock(kind):
		return "Đã khóa"
	if kind == "l1_open" or kind == "l1_approved":
		return "Sự kiện"
	return "Đã tịch thu"


func rules_block() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	card.add_child(list)
	list.add_child(UiKit.label("Quy tắc phân xử & kinh tế khép kín", 12, UiKit.INK, true))
	var rules := [
		"Cọc tố cáo 20 INK (0,20 Pi). Mỗi tài khoản một lượt độc lập cho mỗi vụ; gom trong 30 ngày.",
		"Chỉ mở phễu khi đủ 5 độc giả khác nhau trong 30 ngày. Hết hạn mà chưa đủ 5: hoàn 100% cọc 20 INK cho từng người.",
		"Phễu Cấp 1 chạy 48 giờ và cần ≥ 10 phiếu hợp lệ. Chưa đủ 10 phiếu: tự gia hạn đúng 1 lần 48 giờ, giữ phiếu cũ; vẫn thiếu thì gỡ vụ và hoàn cọc tố cáo + cọc kiểm duyệt.",
		"Đồng thuận ủng hộ vi phạm ≥ 90% (trên nền ≥ 10 phiếu) là kết quả sơ bộ được chấp thuận; chưa đạt thì kết luận không vi phạm.",
		"Cấp 1 chấp thuận: gửi hồ sơ cho tác giả. Tác giả khiếu nại bằng cọc 100 INK, mở xét lại bởi Cấp 2 & 3 hoặc 50% Cấp 1 ngẫu nhiên.",
		"Vi phạm: tịch thu 1.100 INK (1.000 cọc tác phẩm + 100 cọc khiếu nại) hoặc 1.000 INK nếu không khiếu nại; 20% cho người tố cáo đúng, 80% chia theo trọng số cho phiếu đúng.",
		"Người tố cáo đúng được hoàn 20 INK; phiếu kiểm duyệt đúng hoàn 100% cọc, phiếu sai mất cọc.",
		"Khiếu nại được chấp nhận: cọc tác phẩm 1.000 INK tiếp tục chu kỳ 90 ngày, hoàn 100 INK cọc khiếu nại.",
		"Chỉ độc giả thuần túy kiểm duyệt; người đã tố cáo chính vụ đó không được bỏ phiếu. Mã ẩn danh C1/C2/C3 bảo vệ danh tính. Không in thêm INK."
	]
	for rule in rules:
		list.add_child(UiKit.wrap("· " + str(rule), 7, UiKit.INK_2))
	return card


# ---------------------------------------------------------------- simulator

func simulator_panel(case_id: String, on_action: Callable) -> Control:
	var card := UiKit.panel(UiKit.PINE, 14, Color("#3b4c43"), 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("BẢNG MÔ PHỎNG KIỂM THỬ", 6, UiKit.GOLD_BRIGHT, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("Không in thêm INK", UiKit.PINE, UiKit.GOLD_BRIGHT))
	box.add_child(head)
	box.add_child(UiKit.wrap("Bấm từng bước để kiểm tra luồng thật: gom 5 độc giả trong 30 ngày → phễu 48h (gia hạn 1 lần nếu thiếu 10 phiếu) → ≥90% đồng thuận → khiếu nại 100 INK → xét lại và chia 20% / 80% trên 1.100 INK.", 7, Color(0.96, 0.92, 0.85, 0.66)))
	var actions := [
		["add_report", "+1 độc giả tố cáo"],
		["fill_reports", "Đủ 5 độc giả"],
		["expire", "Tua quá 30 ngày"],
		["funnel_tick", "Tua 48h phễu"],
		["funnel_dismiss", "Thiếu phiếu · gỡ vụ"],
		["l1_violation", "Phễu ≥90% vi phạm"],
		["l1_clean", "Phễu ≥90% không vi phạm"],
		["appeal", "Tác giả khiếu nại 100 INK"],
		["appeal_tier1", "Khiếu nại · 50% C1"],
		["review_violation", "Xét lại: VI PHẠM"],
		["review_clean", "Xét lại: KHÔNG VI PHẠM"],
		["final_violation", "Chốt VI PHẠM · 20/80"],
		["final_clean", "Chốt KHÔNG VI PHẠM"],
		["scenario", "Chạy toàn bộ kịch bản"]
	]
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for entry in actions:
		var key := str(entry[0])
		var chip := _dark_chip(str(entry[1]), false)
		chip.add_theme_font_size_override("font_size", 8)
		chip.pressed.connect(func() -> void: on_action.call(key))
		grid.add_child(chip)
	box.add_child(grid)
	box.add_child(UiKit.label("Vụ đang chọn: %s" % _case_title(case_id), 6, Color(0.96, 0.92, 0.85, 0.55)))
	return card


func _case_title(case_id: String) -> String:
	var case_data := state.get_case(case_id)
	if case_data.is_empty():
		return "chưa chọn"
	return str(case_data.get("story_title", "")) + " · " + ReportCenterTypes.stage_label(state.case_stage(case_data))


# ---------------------------------------------------------------- small pieces

func empty_state(title: String, body: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(12, 14, 12, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.label(title, 11, UiKit.INK, true))
	box.add_child(UiKit.wrap(body, 8, UiKit.MUTED))
	return card


func info_card(title: String, body: String, tint: Color = UiKit.WARN_BG, line: Color = UiKit.WARN_LINE, ink: Color = UiKit.WARN_INK) -> Control:
	var card := UiKit.panel(tint, 12, line, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 6, ink, 1))
	box.add_child(UiKit.wrap(body, 8, UiKit.INK_2))
	return card


func _excerpt(text: String, max_chars: int) -> String:
	var clean := text.replace("\n", " ").strip_edges()
	if clean.length() <= max_chars:
		return clean
	return clean.substr(0, max_chars - 1).strip_edges() + "…"


func _signed(value: float) -> String:
	return ("+" if value >= 0.0 else "") + UiKit.token(value) + " INK"


func _date_text(ts: int) -> String:
	if ts <= 0:
		return "—"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(ts + bias)
	return "%02d/%02d · %02d:%02d" % [int(d.get("day", 1)), int(d.get("month", 1)), int(d.get("hour", 0)), int(d.get("minute", 0))]
