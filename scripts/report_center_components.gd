class_name ReportCenterComponents
extends RefCounted

var app: Control
var state: ReportCenterState


func _init(p_app: Control) -> void:
	app = p_app
	state = p_app.report_center


# ---------------------------------------------------------------- navigation

func tab_bar(current: String, on_pick: Callable, entries: Array = []) -> Control:
	var shell := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(3, 3, 3, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	var tabs: Array = entries
	if tabs.is_empty():
		tabs = [
			["cases", "Tổng quan"],
			["shifts", "Ca của tôi"],
			["rank", "Cấp bậc"],
			["stats", "Thống kê"]
		]
	for entry in tabs:
		var key := str(entry[0])
		var active := key == current
		var chip := Button.new()
		chip.text = AppLanguage.t(str(entry[1]))
		chip.focus_mode = Control.FOCUS_NONE
		chip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 34)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else Color(0, 0, 0, 0), 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 11))
		chip.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK_2)
		chip.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK)
		chip.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)
		chip.add_theme_constant_override("outline_size", 0)
		var target := key
		chip.pressed.connect(func() -> void: on_pick.call(target))
		row.add_child(chip)
	return shell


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
	return UiKit.badge(state.status_label(case_data), tone[0], tone[1], true)


func status_tone(key: String) -> Array:
	match key:
		"violation":
			return [UITokens.TEXT_ON_BRAND, UiKit.ACCENT]
		"clean":
			return [UiKit.OK, UiKit.OK_SOFT]
		"neutral":
			return [UiKit.WARN_INK, UiKit.WARN_BG]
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
	title_col.add_child(UiKit.wrap("%s · %s" % [str(case_data.get("author", "Tác giả")), ReportCenterTypes.stage_label(state.case_stage(case_data))], 7, UiKit.MUTED))
	top.add_child(title_col)
	box.add_child(top)
	var status_row := UiKit.flow()
	status_row.add_child(status_badge(case_data))
	box.add_child(status_row)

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
		var appeal_label := "Dịch giả khiếu nại · cọc 100 INK" if ReportCenterTypes.is_translation(case_data) else "Khiếu nại · cọc 100 INK"
		meta.add_child(UiKit.badge(appeal_label, UiKit.WARN_INK, UiKit.WARN_BG))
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
	metrics.add_child(metric_tile("ĐỘC GIẢ TỐ CÁO", reader_value, "ngưỡng 5 · cửa sổ 30 ngày" if collect_stage else "đã chốt cửa sổ 30 ngày"))
	metrics.add_child(metric_tile("PHIẾU C1", "%d/%d" % [state.l1_votes(case_data).size(), ReportCenterTypes.FUNNEL_MIN_VOTES], "48h · gia hạn %d/%d" % [int(funnel.get("extension_count", 0)), ReportCenterTypes.FUNNEL_MAX_EXTENSIONS]))
	var agreement_value := "%d%%" % state.consensus_percent(case_data)
	var agreement_note := "mốc ≥ 90% một phía"
	if dismissed:
		agreement_value = "—"
		agreement_note = "gỡ vì thiếu 10 phiếu"
	elif str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_L1 and state.valid_l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES:
		agreement_note = "tạm tính · cần ≥ 10 phiếu"
	metrics.add_child(metric_tile("ĐỒNG THUẬN", agreement_value, agreement_note))
	box.add_child(metrics)

	if show_pipeline:
		box.add_child(pipeline_diagram(case_data, true))

	if state.can_view_private_details(case_data):
		var evidence := str(case_data.get("evidence", "")).strip_edges()
		if not evidence.is_empty():
			box.add_child(UiKit.wrap(_excerpt(evidence, 120), 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(state.countdown_text(case_data), 7, UiKit.MUTED))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var main := UiKit.button(main_text, true, 9)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.custom_minimum_size = Vector2(0, 34)
	main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	var title_label := UiKit.tracked(title, 4, UiKit.MUTED, 1)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	var value_label := UiKit.label(value, 9, UiKit.INK, true)
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(value_label)
	box.add_child(UiKit.wrap(sub, 5, UiKit.MUTED))
	return tile


func deposit_chip(case_data: Dictionary) -> Control:
	if ReportCenterTypes.is_translation(case_data):
		return _translation_deposit_chip(case_data)
	var deposit := float(case_data.get("story_deposit_ink", ReportCenterTypes.STORY_DEPOSIT_INK))
	var text := "Cọc tác phẩm %s INK" % UiKit.token(deposit)
	if deposit <= 0.0:
		text = "Cọc 1.000 INK đã tịch thu"
	return UiKit.badge(text, UiKit.WARN_INK if deposit > 0.0 else UiKit.ACCENT, UiKit.WARN_BG if deposit > 0.0 else UiKit.ACCENT_SOFT)


## Cọc chất lượng 100 INK của bản dịch tách hẳn khỏi cọc tác phẩm 1.000 INK và
# phí mở chương của độc giả. Nhãn đổi theo đúng trạng thái sổ cái.
func _translation_deposit_chip(case_data: Dictionary) -> Control:
	var status := str(case_data.get("status", ""))
	var stage := state.case_stage(case_data)
	var held := snappedf(float(case_data.get("quality_deposit_held_ink", 0.0)), 0.01)
	var text := "Chưa khóa cọc chất lượng 100 INK"
	var fg := UiKit.WARN_INK
	var bg := UiKit.WARN_BG
	if stage == ReportCenterTypes.STAGE_COLLECT or stage == ReportCenterTypes.STAGE_L1:
		text = "Chưa khóa cọc chất lượng 100 INK"
		fg = UiKit.MUTED
		bg = UiKit.PAPER_DEEP
	elif status == ReportCenterTypes.STATUS_CLEAN or status == ReportCenterTypes.STATUS_DISMISSED or status == ReportCenterTypes.STATUS_EXPIRED:
		text = "Không phát sinh cọc chất lượng"
		fg = UiKit.MUTED
		bg = UiKit.PAPER_DEEP
	elif status == ReportCenterTypes.STATUS_INCONCLUSIVE:
		text = "Kết thúc trung lập · không tịch thu cọc chất lượng"
		fg = UiKit.WARN_INK
		bg = UiKit.WARN_BG
	if status == ReportCenterTypes.STATUS_TRANSLATOR_CHOICE:
		text = "Chưa khóa cọc · Khiếu nại sẽ giữ 100 INK"
	elif status == ReportCenterTypes.STATUS_TRANSLATION_APPEAL:
		text = "Cọc khiếu nại 100 INK đang giữ"
	elif status == ReportCenterTypes.STATUS_TRANSLATION_ROUTED:
		text = "Cọc chất lượng %s INK đang giữ · chờ tác giả" % UiKit.token(held if held > 0.0 else 100.0)
	elif status == ReportCenterTypes.STATUS_TRANSLATION_REMINDED:
		text = "Đã hoàn 100 INK · giữ hợp đồng"
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
	elif status == ReportCenterTypes.STATUS_TRANSLATION_CLEARED:
		text = "Đã hoàn 100 INK · không vi phạm"
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
	elif status == ReportCenterTypes.STATUS_TRANSLATION_TERMINATED:
		text = "Đã tịch thu 100 INK · chia 20% / 80%"
		fg = UiKit.ACCENT
		bg = UiKit.ACCENT_SOFT
	return UiKit.badge(text, fg, bg)


# ---------------------------------------------------------------- pipeline

func pipeline_diagram(case_data: Dictionary, compact: bool = false) -> Control:
	if ReportCenterTypes.is_translation(case_data):
		return _translation_pipeline(case_data, compact)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var stage := state.case_stage(case_data)
	var progress := state.collection_progress(case_data)
	var appeal := state.appeal_of(case_data)
	var l1 := state.l1_of(case_data)
	var funnel := state.funnel_state(case_data)
	var dismissed := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED or bool(case_data.get("final", {}).get("dismissed", false))
	var neutral := str(case_data.get("status", "")) == ReportCenterTypes.STATUS_INCONCLUSIVE
	var closing_label := "Kết thúc trung lập" if neutral else ("Gỡ vụ · hoàn cọc" if dismissed else "Chốt 20% / 80%")
	var closing_detail := "Hoàn cọc · giữ tác phẩm · thử lại sau 30 ngày với chứng cứ mới" if neutral else ("Thiếu phiếu sau 48h + gia hạn" if dismissed else "Từ 1.000 INK + 100 INK khiếu nại")
	var steps := [
		["Gom 30 ngày", "Ngưỡng 5 độc giả · %d/5" % int(progress.get("count", 0)), stage == ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STAGE_COLLECT],
		["Phễu 48h", "%d/10 phiếu · vi phạm %d%% / không vi phạm %d%%" % [state.valid_l1_votes(case_data).size(), state.approval_percent(case_data), state.clean_approval_percent(case_data)], stage == ReportCenterTypes.STAGE_L1, ReportCenterTypes.STAGE_L1],
		["Tác giả", "Nhận hồ sơ · khiếu nại cọc 100 INK", stage == ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STAGE_APPEAL],
		["Xét lại", "Lượt độc lập · một phía cần ≥ 90%" if str(appeal.get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT else (ReportCenterTypes.route_label(str(appeal.get("route", ""))) if str(appeal.get("route", "")) != "" else "C1 dự phòng hoặc C2 & C3"), stage == ReportCenterTypes.STAGE_REVIEW, ReportCenterTypes.STAGE_REVIEW],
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
		var closing := "kết thúc trung lập · hoàn cọc, giữ tác phẩm" if neutral else ("vụ đã gỡ · hoàn cọc tố cáo và kiểm duyệt" if dismissed else "kết quả %s" % ReportCenterTypes.verdict_label(str(l1.get("result", ""))))
		var line := "Phễu: %d/%d phiếu · vi phạm %d%% / không vi phạm %d%% (một phía cần ≥90%%) · gia hạn %d/%d · %s" % [
			state.valid_l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			state.approval_percent(case_data),
			state.clean_approval_percent(case_data),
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


## Lưu trình riêng cho tố cáo bản dịch: hội đồng kết luận vi phạm -> dịch giả 72h
## Chấp nhận/Khiếu nại -> tác giả Nhắc nhở/Chấm dứt. Không có nhánh tác giả khiếu nại.
func _translation_pipeline(case_data: Dictionary, compact: bool) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var stage := state.case_stage(case_data)
	var progress := state.collection_progress(case_data)
	var funnel := state.funnel_state(case_data)
	var choice: Dictionary = case_data.get("translator_choice", {})
	var status := str(case_data.get("status", ""))
	var dismissed := status == ReportCenterTypes.STATUS_DISMISSED or status == ReportCenterTypes.STATUS_EXPIRED
	var cleared := status == ReportCenterTypes.STATUS_TRANSLATION_CLEARED
	var clean := status == ReportCenterTypes.STATUS_CLEAN
	var neutral := status == ReportCenterTypes.STATUS_INCONCLUSIVE
	var closing_label := "Chưa phát sinh cọc chất lượng"
	var closing_detail := "Chưa khóa 100 INK ở bước gom/phễu"
	if neutral:
		closing_label = "Kết thúc trung lập"
		closing_detail = "Hoàn cọc · giữ hợp đồng và tác phẩm · thử lại sau 30 ngày"
	elif dismissed:
		closing_label = "Gỡ vụ · hoàn cọc"
		closing_detail = "Hoàn 20 INK tố cáo & 100% cọc kiểm duyệt"
	elif clean:
		closing_label = "Không vi phạm · không chuyển tác giả"
		closing_detail = "Hoàn cọc tố cáo/kiểm duyệt theo kết luận"
	elif cleared:
		closing_label = "Khiếu nại thắng · hoàn 100 INK"
		closing_detail = "Xóa vi phạm · không chuyển tác giả"
	elif status == ReportCenterTypes.STATUS_TRANSLATION_REMINDED:
		closing_label = "Nhắc nhở · giữ hợp đồng"
		closing_detail = "Hoàn 100 INK · không thu hồi tiền mở chương"
	elif status == ReportCenterTypes.STATUS_TRANSLATION_TERMINATED:
		closing_label = "Chấm dứt · mở suất dịch"
		closing_detail = "Tịch thu 100 INK chia 20% / 80% · không hoàn phí mở chương"
	elif status == ReportCenterTypes.STATUS_TRANSLATION_ROUTED or stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		closing_label = "Chờ tác giả quyết định"
		closing_detail = "Nhắc nhở hoàn 100 INK · Chấm dứt tịch thu/chia 100 INK"
	var choice_detail := "Chấp nhận / Khiếu nại · cọc 100 INK"
	var choice_state := str(choice.get("state", ""))
	if choice_state == "accepted":
		choice_detail = "Đã chấp nhận tố cáo"
	elif choice_state == "appealed":
		choice_detail = "Đã khiếu nại · hội đồng xét"
	elif choice_state == "timeout":
		choice_detail = "Quá 72h · tự xác nhận vi phạm"
	var author_detail := "Nhắc nhở / Chấm dứt hợp đồng"
	var decision := str(case_data.get("author_decision", ""))
	if decision == "remind":
		author_detail = "Đã nhắc nhở · giữ hợp đồng"
	elif decision == "terminate":
		author_detail = "Đã chấm dứt · mở suất dịch"
	var steps := [
		["Gom 30 ngày", "Ngưỡng 5 độc giả · %d/5" % int(progress.get("count", 0)), stage == ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STAGE_COLLECT],
		["Phễu 48h", "%d/10 phiếu · vi phạm %d%% / không vi phạm %d%%" % [state.valid_l1_votes(case_data).size(), state.approval_percent(case_data), state.clean_approval_percent(case_data)], stage == ReportCenterTypes.STAGE_L1, ReportCenterTypes.STAGE_L1],
		["Xét độc lập", "Một lượt · ngưỡng ≥90%%" if str(state.appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT else "Chưa đủ ngưỡng", stage == ReportCenterTypes.STAGE_REVIEW and str(state.appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT, ReportCenterTypes.STAGE_REVIEW],
		["Dịch giả 72h", choice_detail, stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE, ReportCenterTypes.STAGE_TRANSLATOR_CHOICE],
		["Tác giả", author_detail, stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW, ReportCenterTypes.STAGE_AUTHOR_REVIEW],
		[closing_label, closing_detail, stage == ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STAGE_DONE]
	]
	var order := [ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STAGE_L1, ReportCenterTypes.STAGE_REVIEW, ReportCenterTypes.STAGE_TRANSLATOR_CHOICE, ReportCenterTypes.STAGE_AUTHOR_REVIEW, ReportCenterTypes.STAGE_DONE]
	var current_index := order.find(stage)
	for step in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var active := bool(step[2])
		var step_index := order.find(str(step[3]))
		var done := current_index > step_index and current_index >= 0 and step_index >= 0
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
		box.add_child(UiKit.wrap("Tác giả chỉ nhận vụ việc sau khi hội đồng kết luận ĐÚNG VI PHẠM và dịch giả Chấp nhận, quá hạn 72h hoặc khiếu nại thất bại. Cọc chất lượng 100 INK mới bị chia 20% / 80% theo trọng số cấp bậc; cọc 20 INK của người tố cáo được hoàn khi tố cáo đúng (tách hoàn phí mở chương).", 6, UiKit.MUTED))
	return box


# ---------------------------------------------------------------- votes & appeal

func vote_row(vote: Dictionary, show_note: bool = true) -> Control:
	var tier := int(vote.get("tier", 1))
	var verdict := str(vote.get("verdict", ""))
	var tone := UiKit.OK if verdict == ReportCenterTypes.VERDICT_CLEAN else UiKit.ACCENT
	var card := UiKit.panel(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(8, 6, 8, 6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head := UiKit.flow(5)
	var code := str(vote.get("anon_code", ""))
	if code.is_empty():
		code = ModeratorRankEngine.session_code(str(vote.get("case_id", "")), str(vote.get("user_id", "")), tier)
	head.add_child(UiKit.label(code, 8, UiKit.INK, true))
	head.add_child(UiKit.badge(ReportCenterTypes.tier_short(tier), UiKit.GOLD if tier < 3 else UiKit.ACCENT, UiKit.PAPER_DEEP))
	head.add_child(UiKit.badge(ReportCenterTypes.weight_x(tier), UiKit.INK_2, UiKit.PAPER_DEEP))
	# Badge tự đo đủ bề ngang chữ và để HFlowContainer xuống dòng khi thiếu chỗ;
	# nhãn autowrap trong hàng flow từng bị co còn 1 ký tự mỗi dòng.
	head.add_child(UiKit.badge(ReportCenterTypes.verdict_label(verdict), tone, UiKit.PAPER_DEEP))
	box.add_child(head)
	if show_note:
		box.add_child(UiKit.wrap(str(vote.get("note", "")), 6, UiKit.MUTED))
	return card


func l1_votes_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var votes := state.l1_votes(case_data)
	var gate := state.approval(case_data)
	var head := UiKit.flow(5)
	head.add_child(UiKit.tracked("PHIẾU CẤP 1 · ẨN DANH", 6, UiKit.GOLD, 1))
	head.add_child(UiKit.badge("%d/%d phiếu · %d%%" % [votes.size(), ReportCenterTypes.FUNNEL_MIN_VOTES, int(round(float(gate.get("ratio_permille", 0)) / 10.0))], UiKit.WARN_INK if bool(gate.get("met", false)) else UiKit.MUTED, UiKit.WARN_BG if bool(gate.get("met", false)) else UiKit.PAPER_DEEP))
	box.add_child(head)
	if votes.is_empty():
		box.add_child(UiKit.wrap("Chưa có phiếu Cấp 1. Phễu chỉ mở sau khi hết cửa sổ gom 30 ngày với tối thiểu 5 độc giả tố cáo; cần ≥10 phiếu trong 48h, gia hạn tối đa 1 lần.", 6, UiKit.MUTED))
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
	var head := UiKit.flow(5)
	head.add_child(UiKit.tracked("KHIẾU NẠI CỦA TÁC GIẢ", 6, UiKit.WARN_INK, 1))
	head.add_child(UiKit.badge(_appeal_state_label(str(appeal.get("state", ""))), UiKit.WARN_INK, UiKit.WARN_BG if str(appeal.get("state", "")) != ReportCenterTypes.APPEAL_NONE else UiKit.PAPER_DEEP))
	box.add_child(head)
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_NONE:
		box.add_child(UiKit.wrap("Vụ việc chưa tới bước gửi hồ sơ cho tác giả.", 7, UiKit.MUTED))
		return card
	if not state.can_view_private_details(case_data):
		box.add_child(UiKit.wrap("Chi tiết khiếu nại chỉ hiển thị cho tác giả và hội đồng được giao.", 7, UiKit.MUTED))
		return card
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
		box.add_child(UiKit.wrap("Hệ thống đã gửi toàn bộ chi tiết tố cáo, nhóm lỗi, bằng chứng và tỷ lệ đồng thuận. Tác giả có thể khiếu nại bằng cọc 100 INK.", 7, UiKit.INK_2))
		box.add_child(UiKit.wrap(state.countdown_text(case_data), 7, UiKit.WARN_INK, true))
	if not str(appeal.get("reason", "")).is_empty():
		box.add_child(UiKit.label("Lý do phản biện", 7, UiKit.MUTED))
		box.add_child(UiKit.wrap(str(appeal.get("reason", "")), 8, UiKit.INK))
	if not str(appeal.get("evidence", "")).is_empty():
		box.add_child(UiKit.label("Bằng chứng khiếu nại", 7, UiKit.MUTED))
		box.add_child(UiKit.wrap(str(appeal.get("evidence", "")), 8, UiKit.INK))
	if str(appeal.get("route", "")) != "":
		box.add_child(UiKit.wrap("Tuyến xét lại: %s · %d phiếu hợp lệ" % [ReportCenterTypes.route_label(str(appeal.get("route", ""))), state.valid_review_votes(case_data).size()], 7, UiKit.MUTED))
	box.add_child(UiKit.wrap("Cọc khiếu nại 100 INK · hoàn nếu được chấp nhận.", 6, UiKit.MUTED))
	return card


func review_votes_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var votes := state.valid_review_votes(case_data)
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
	var head := UiKit.flow(5)
	head.add_child(UiKit.tracked("BẰNG CHỨNG ĐỐI CHIẾU", 6, UiKit.ACCENT, 1))
	head.add_child(UiKit.badge("Ẩn danh", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)
	if not state.can_view_private_details(case_data):
		box.add_child(UiKit.wrap("Chi tiết bằng chứng chỉ hiển thị cho tác giả sau khi hồ sơ được chuyển khiếu nại và hội đồng được giao.", 7, UiKit.MUTED))
		return card
	box.add_child(UiKit.wrap(str(case_data.get("evidence", "Chưa có mô tả.")), 9, UiKit.INK, true))
	var chapters := str(case_data.get("chapters", ""))
	if not chapters.is_empty():
		box.add_child(UiKit.wrap("Phạm vi: %s" % chapters, 7, UiKit.INK_2))
	var source := str(case_data.get("source", ""))
	if not source.is_empty():
		box.add_child(UiKit.wrap("Nguồn đối chiếu: %s" % source, 7, UiKit.MUTED))
	var progress := state.collection_progress(case_data)
	box.add_child(UiKit.wrap("%d người tố cáo hợp lệ · cửa sổ gom 30 ngày · gửi lúc %s" % [int(progress.get("count", 0)), _date_text(int(case_data.get("window_started_at", 0)))], 6, UiKit.MUTED))
	var story_id := str(case_data.get("story_id", ""))
	var slug := str(case_data.get("story_slug", ""))
	if slug.is_empty() and not story_id.is_empty() and app != null:
		var story: Dictionary = app.store.story_by_id(story_id)
		slug = str(story.get("slug", ""))
	if not slug.is_empty():
		var open_story := UiKit.button("Xem chi tiết truyện", false, 8)
		open_story.custom_minimum_size = Vector2(0, 32)
		open_story.pressed.connect(func() -> void: app.show_story(slug))
		box.add_child(open_story)
	return card


# ------------------------------------------------- chi tiết đơn tố cáo (ẩn danh tuyệt đối)

func reports_detail_button(case_data: Dictionary) -> Button:
	var count := (case_data.get("reporters", []) as Array).size()
	var button := UiKit.button("Xem chi tiết %d đơn tố cáo" % maxi(count, 1), false, 9)
	button.custom_minimum_size = Vector2(0, 36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.visible = state.can_view_reporter_details(case_data)
	var case_id := str(case_data.get("id", ""))
	button.pressed.connect(func() -> void:
		var fresh := state.get_case(case_id)
		if fresh.is_empty():
			app.toast("Không tìm thấy vụ việc.")
			return
		if not state.can_view_reporter_details(fresh):
			app.toast("Chi tiết đơn chỉ dành cho tác giả và hội đồng được giao.")
			return
		open_reports_detail(fresh)
	)
	return button


func open_reports_detail(case_data: Dictionary) -> void:
	if not state.can_view_reporter_details(case_data):
		app.toast("Chi tiết đơn chỉ dành cho tác giả và hội đồng được giao.")
		return
	var reporters: Array = case_data.get("reporters", [])
	var height := 260.0 + 150.0 * clampi(reporters.size(), 1, 8)
	var sheet: Dictionary = app.open_sheet("Toàn bộ đơn tố cáo · %s" % str(case_data.get("story_title", "Vụ việc")), height)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 8)
	box.add_child(UiKit.wrap("Danh tính người tố cáo được ẩn tuyệt đối với Kiểm duyệt viên. Mỗi đơn gồm lý do, bằng chứng, phạm vi và thời điểm gửi.", 8, UiKit.MUTED))
	if reporters.is_empty():
		box.add_child(UiKit.wrap("Vụ việc chỉ có đơn khởi tạo: %s" % str(case_data.get("evidence", "Không có mô tả.")), 9, UiKit.INK, true))
		return
	for slot_index in reporters.size():
		var raw: Variant = reporters[slot_index]
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw
		var card := UiKit.panel(UiKit.PAPER, 11, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 4)
		card.add_child(inner)
		var head := UiKit.flow(5)
		head.add_child(UiKit.badge("Ẩn danh #%d" % (slot_index + 1), UiKit.ACCENT, UiKit.ACCENT_SOFT))
		if not bool(reporter.get("valid", true)):
			head.add_child(UiKit.badge("Suất bị loại", UiKit.ACCENT, UiKit.ACCENT_SOFT))
		elif bool(reporter.get("locked", false)):
			head.add_child(UiKit.badge("Đã giữ cọc 20 INK", UiKit.OK, UiKit.OK_SOFT))
		elif bool(reporter.get("deposit_pending", false)):
			head.add_child(UiKit.badge("Chờ thu cọc", UiKit.WARN_INK, UiKit.WARN_BG))
		else:
			head.add_child(UiKit.badge("Cọc đã tất toán", UiKit.MUTED, UiKit.PAPER_DEEP))
		inner.add_child(head)
		var reason_code := str(reporter.get("reason_code", case_data.get("reason_code", "")))
		var reason_text := str(reporter.get("reason_text", "")).strip_edges()
		inner.add_child(UiKit.wrap("Lý do: %s" % _reporter_reason_label(reason_code, reason_text), 9, UiKit.INK, true))
		var evidence_text := str(reporter.get("evidence", ""))
		if evidence_text.is_empty():
			evidence_text = str(case_data.get("evidence", case_data.get("note", "")))
		inner.add_child(UiKit.wrap(evidence_text if not evidence_text.is_empty() else "Không có bằng chứng kèm theo.", 8, UiKit.INK_2, true))
		var chapters := str(reporter.get("chapters", ""))
		if chapters.is_empty():
			chapters = str(case_data.get("chapters", ""))
		if not chapters.is_empty():
			inner.add_child(UiKit.wrap("Phạm vi: %s" % chapters, 7, UiKit.MUTED))
		var sent_at := int(reporter.get("at", 0))
		if sent_at > 0:
			inner.add_child(UiKit.wrap("Gửi lúc %s" % _date_text(sent_at), 7, UiKit.MUTED))
		box.add_child(card)


func _reporter_reason_label(code: String, custom_text: String) -> String:
	if not custom_text.is_empty():
		return "Lý do khác · %s" % custom_text
	match code:
		"translation_quality":
			return "Chất lượng bản dịch"
		"translation_other":
			return "Lý do khác"
	return StoryOriginEngine.reason_label(code)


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
	var forfeited_reporter_ink := float(plan.get("forfeited_reporter_ink", 0.0))
	var forfeited_moderator_ink := float(plan.get("forfeited_moderator_ink", 0.0))
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		var fund_text := "%s INK · 1.000 cọc tác phẩm + 100 cọc khiếu nại" % UiKit.token(total) if with_appeal else "%s INK · 1.000 cọc tác phẩm (không khiếu nại)" % UiKit.token(total)
		box.add_child(_money_row("Tổng quỹ tịch thu", fund_text, UiKit.ACCENT, "quỹ xử lý của vụ việc"))
		if forfeited_reporter_ink > 0.0:
			box.add_child(_money_row("Cọc tố cáo sai nhập quỹ", "%s INK" % UiKit.token(forfeited_reporter_ink), UiKit.ACCENT, "cộng vào phép chia 20% / 80%"))
		if forfeited_moderator_ink > 0.0:
			box.add_child(_money_row("Cọc kiểm duyệt sai nhập quỹ", "%s INK" % UiKit.token(forfeited_moderator_ink), UiKit.ACCENT, "cộng vào phép chia 20% / 80%"))
		var reporter_pool := float(plan.get("reporter_pool_ink", 0.0))
		var moderator_pool := float(plan.get("moderator_pool_ink", 0.0))
		var reporter_count := int(plan.get("reporter_count", 0))
		box.add_child(_money_row("20% cho người tố cáo đúng", "%s INK" % UiKit.token(reporter_pool), UiKit.ACCENT, "trích từ quỹ xử lý"))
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
		box.add_child(_money_row("Cọc tố cáo không đủ căn cứ", "%s INK" % UiKit.token(float(plan.get("forfeited_reporter_ink", 0.0))), UiKit.ACCENT, "100%% chuyển cho phiếu đúng theo trọng số cấp"))
		if forfeited_moderator_ink > 0.0:
			box.add_child(_money_row("Cọc kiểm duyệt sai nhập quỹ", "%s INK" % UiKit.token(forfeited_moderator_ink), UiKit.ACCENT, "cộng vào bàn chia cho phiếu đúng"))
		_add_tier_shares(box, plan)
		box.add_child(_note("Hoàn 100%% cọc kiểm duyệt cho phiếu đúng (tổng %s INK)." % UiKit.token(float(plan.get("moderator_refund_total_ink", 0.0)))))
	box.add_child(_money_row("Phần lẻ về quỹ xử lý", "%s INK" % UiKit.token(float(plan.get("system_remainder_ink", 0.0))), UiKit.MUTED, "không in thêm INK"))
	box.add_child(UiKit.wrap("Mọi khoản chia lấy từ cọc đã khóa của tác phẩm, cọc khiếu nại và bên thua.", 6, UiKit.MUTED))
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
		var dismissed_totals: Dictionary = state.case_refund_totals(case_data)
		var dismissed_pending := float(dismissed_totals.get("pending_ink", 0.0))
		if dismissed_pending > 0.005:
			box.add_child(UiKit.badge("Thiếu phiếu · đã gỡ · chờ hoàn %s INK" % UiKit.token(dismissed_pending), UiKit.WARN_INK, UiKit.WARN_BG))
		else:
			box.add_child(UiKit.badge("Thiếu phiếu · đã gỡ khỏi trung tâm", UiKit.MUTED, UiKit.PAPER_DEEP))
		box.add_child(UiKit.wrap("Sau 48h và 1 lần gia hạn vẫn chưa đủ 10 phiếu hợp lệ. Vụ được gỡ khỏi danh sách hoạt động; hoàn 20 INK cọc tố cáo cho từng người gửi và 100% cọc kiểm duyệt cho người đã chấm. Cọc tác phẩm tiếp tục chu kỳ 90 ngày.", 8, UiKit.INK_2))
		var refund_total := float(resolution.get("refund_total_ink", 0.0))
		if refund_total > 0.0:
			box.add_child(_money_row("Tổng hoàn cọc (tố cáo + kiểm duyệt)", _signed(refund_total), UiKit.OK, "hoàn về ví khả dụng"))
		var dismissed_refunded := float(dismissed_totals.get("refunded_ink", 0.0))
		if dismissed_refunded > 0.005 or dismissed_pending > 0.005:
			box.add_child(_money_row("Đã hoàn về ví người tố cáo", "%s INK" % UiKit.token(dismissed_refunded), UiKit.OK, "%d/%d người đã nhận" % [int(dismissed_totals.get("paid_count", 0)), int(dismissed_totals.get("reporter_count", 0))]))
		if dismissed_pending > 0.005:
			box.add_child(_money_row("Còn chờ hoàn về ví", "%s INK" % UiKit.token(dismissed_pending), UiKit.WARN_INK, "hệ thống tự đối soát lại khi mở ứng dụng"))
		return card
	if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
		var totals: Dictionary = state.case_refund_totals(case_data)
		var pending_ink := float(totals.get("pending_ink", 0.0))
		if pending_ink <= 0.005:
			box.add_child(UiKit.badge("Quá hạn gom · đã hoàn %s INK" % UiKit.token(float(totals.get("refunded_ink", 0.0))), UiKit.MUTED, UiKit.PAPER_DEEP))
		else:
			box.add_child(UiKit.badge("Quá hạn gom · chờ hoàn %s INK" % UiKit.token(pending_ink), UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Cửa sổ 30 ngày kết thúc khi chưa đủ 5 độc giả tố cáo. Không mở phễu kiểm duyệt; cọc tác phẩm tiếp tục chu kỳ 90 ngày.", 8, UiKit.INK_2))
		box.add_child(_money_row("Đã hoàn về ví người tố cáo", "%s INK" % UiKit.token(float(totals.get("refunded_ink", 0.0))), UiKit.OK, "%d/%d người đã nhận" % [int(totals.get("paid_count", 0)), int(totals.get("reporter_count", 0))]))
		if pending_ink > 0.005:
			box.add_child(_money_row("Còn chờ hoàn cọc", "%s INK" % UiKit.token(pending_ink), UiKit.WARN_INK, "hệ thống tự đối soát lại khi mở ứng dụng"))
		return card
	var head := UiKit.flow(6)
	var tone := status_tone(state.status_tone_key(case_data))
	head.add_child(UiKit.badge("Kết luận · %s" % ReportCenterTypes.verdict_label(verdict), tone[0], tone[1]))
	if bool(case_data.get("archived_after_clean", false)):
		head.add_child(UiKit.badge("Đã xử lý · hồ sơ lưu kiểm toán", UiKit.OK, UiKit.OK_SOFT))
	elif bool(case_data.get("report_removed", false)):
		head.add_child(UiKit.badge("Khiếu nại thành công · đã gỡ tố cáo", UiKit.OK, UiKit.OK_SOFT))
	head.add_child(UiKit.label(_date_text(int(resolution.get("at", 0))), 6, UiKit.MUTED))
	box.add_child(head)
	if bool(case_data.get("archived_after_clean", false)):
		box.add_child(UiKit.wrap("Vụ đã chốt không vi phạm, toàn bộ cọc tố cáo và cọc kiểm duyệt sai bị tịch thu, chia cho kiểm duyệt viên có phiếu đúng theo trọng số. Hồ sơ được gỡ khỏi Trung tâm; dữ liệu ẩn danh vẫn lưu cho đối soát.", 8, UiKit.INK_2))
	elif bool(case_data.get("report_removed", false)):
		box.add_child(UiKit.wrap("Cọc tác phẩm 1.000 INK được giữ nguyên theo hạn 90 ngày. Bản ghi tố cáo đã gỡ; hồ sơ ẩn danh vẫn lưu tại Trung tâm để theo dõi.", 8, UiKit.INK_2))
	box.add_child(UiKit.wrap("Cấp 1: %d%% đồng thuận · %s" % [int(resolution.get("agreement_permille", 0)) / 10, "có khiếu nại 100 INK" if bool(resolution.get("with_appeal", false)) else "không khiếu nại"], 7, UiKit.INK_2))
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
		box.add_child(UiKit.label("Tổng về ví: %s" % _signed(total), 8, UiKit.OK if total >= 0.0 else UiKit.ACCENT, true))
	var pending_ink := float(case_data.get("reconciliation_pending_ink", 0.0))
	if pending_ink > 0.0:
		box.add_child(UiKit.vline(1, UiKit.WARN_LINE))
		box.add_child(UiKit.badge("Chờ đối soát bổ sung", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(_money_row("Nguồn còn thiếu", "%s INK" % UiKit.token(pending_ink), UiKit.WARN_INK, "đã ghi nợ theo vụ việc; tự khấu trừ khi có nguồn INK thực, không in thêm"))
	var reader_pending := float(case_data.get("reader_refund_pending_ink", 0.0))
	if reader_pending > 0.0:
		box.add_child(_money_row("Hoàn mở khóa chương còn chờ", "%s INK" % UiKit.token(reader_pending), UiKit.WARN_INK, "tách khỏi quỹ thưởng tố cáo; tiếp tục đối soát trong hạn 90 ngày"))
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
	right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	text.add_child(UiKit.wrap(_date_text(int(entry.get("at", 0))), 5, UiKit.MUTED))
	row.add_child(text)
	var value_col := VBoxContainer.new()
	value_col.add_theme_constant_override("separation", 1)
	if amount != 0.0:
		var value := UiKit.label(_signed(amount), 9, UiKit.OK if amount > 0.0 else UiKit.ACCENT, true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_col.add_child(value)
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


# ---------------------------------------------------------------- simulator

## Trả về danh sách nhóm hành động cho SimDrawer dùng chung.
## Màn hình không còn tự dựng bảng mô phỏng riêng.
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
