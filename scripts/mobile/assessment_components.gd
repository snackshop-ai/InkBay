class_name AssessmentComponents
extends RefCounted

# Các khối giao diện của màn hình Đánh giá Ngôn ngữ Bản địa.
# Không giữ trạng thái riêng: mọi số liệu đọc từ AssessmentState và engine,
# mọi nút gọi thẳng hàm của state rồi để signal `changed` vẽ lại màn hình.

const T = preload("res://scripts/assessment_types.gd")


# ---------------------------------------------------------------- thẻ hồ sơ

static func header_card(app: Control) -> Control:
	var state: AssessmentState = app.language_assessment
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 14, 16, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.tracked("THẨM ĐỊNH NGÔN NGỮ BẢN ĐỊA", 7, UiKit.GOLD_BRIGHT, 2))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.badge(AssessmentEngine.assessor_code(state.current_user_id), UiKit.CREAM, Color(1, 1, 1, 0.08)))
	box.add_child(top)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.add_child(UiKit.label(state.profile_name(), 16, UiKit.CREAM, true))
	var tier_badge := UiKit.panel(_tier_bg(state.tier()), 999, _tier_fg(state.tier()), 1, Vector4(10, 4, 10, 4))
	tier_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tier_badge.add_child(UiKit.tracked(T.tier_short(state.tier()).to_upper(), 7, _tier_fg(state.tier()), 1))
	name_row.add_child(tier_badge)
	box.add_child(name_row)
	box.add_child(UiKit.wrap(T.tier_label(state.tier()) + " · " + AssessmentData.LANGUAGE_LABEL, 9, Color(1, 1, 1, 0.68)))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	stats.add_child(_dark_stat("%.1f%%" % state.accuracy(), "Độ chính xác", UiKit.GOLD_BRIGHT))
	stats.add_child(_dark_stat(str(int(state.profile().get("cases_total", 0))), "Ca đã chấm", UiKit.CREAM))
	stats.add_child(_dark_stat("%.0f%%" % state.on_time_rate(), "Đúng hạn", UiKit.CREAM))
	box.add_child(stats)
	if not str(state.last_event).is_empty():
		var event := str(state.last_event)
		if event.length() > 140:
			event = event.substr(0, 140) + "…"
		box.add_child(UiKit.wrap(event, 8, UiKit.GOLD_BRIGHT))

	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.12)))
	var promo := state.promotion(true)
	box.add_child(UiKit.wrap(str(promo.get("summary", "")), 9, Color(1, 1, 1, 0.72)))
	var shown := 0
	for row in promo.get("rows", []):
		var item: Dictionary = row
		if shown >= 4:
			break
		box.add_child(_dark_promo_row(item))
		shown += 1
	var blocked := str(promo.get("blocked_reason", ""))
	if not blocked.is_empty():
		box.add_child(_notice(blocked, UiKit.WARN_INK, Color(0.85, 0.55, 0.2, 0.18), Color(0.85, 0.55, 0.2, 0.5)))
	var lock := state.lock_reason()
	if not lock.is_empty():
		box.add_child(_notice(lock, Color("#ffd9c9"), Color(0.72, 0.24, 0.18, 0.28), Color(0.85, 0.4, 0.3, 0.55)))
	elif state.lock_remaining() > 0:
		box.add_child(_notice("Tạm khóa nhận ca còn %s do bỏ hạn 2 ca liên tiếp." % AssessmentEngine.format_span(state.lock_remaining()), Color("#ffd9c9"), Color(0.72, 0.24, 0.18, 0.28), Color(0.85, 0.4, 0.3, 0.55)))
	elif state.cooldown_remaining() > 0:
		box.add_child(_notice("Cooldown thi lại còn %s." % AssessmentEngine.format_span(state.cooldown_remaining()), UiKit.WARN_INK, Color(0.85, 0.55, 0.2, 0.18), Color(0.85, 0.55, 0.2, 0.5)))
	if not state.has_pending_review():
		box.add_child(UiKit.wrap("Không cấp bậc nào phát INK thưởng: bậc chỉ mở quyền chấm chéo vùng biên, phúc khảo và trọng số trong quỹ phân xử có sẵn.", 8, Color(1, 1, 1, 0.52)))
	return card


static func _tier_fg(tier: int) -> Color:
	match tier:
		T.TIER_3:
			return UiKit.GOLD_BRIGHT
		T.TIER_2:
			return Color("#bfe6d2")
		T.TIER_1:
			return UiKit.CREAM
	return Color(1, 1, 1, 0.7)


static func _tier_bg(tier: int) -> Color:
	match tier:
		T.TIER_3:
			return Color(0.86, 0.62, 0.28, 0.18)
		T.TIER_2:
			return Color(0.3, 0.65, 0.5, 0.18)
		T.TIER_1:
			return Color(1, 1, 1, 0.08)
	return Color(1, 1, 1, 0.06)


static func _dark_stat(value: String, caption: String, tint: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiKit.label(value, 16, tint, true))
	box.add_child(UiKit.tracked(caption.to_upper(), 6, Color(1, 1, 1, 0.45), 1))
	return box


static func _dark_promo_row(row: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var line := HBoxContainer.new()
	line.add_child(UiKit.label(str(row.get("label", "")), 8, Color(1, 1, 1, 0.72)))
	line.add_child(UiKit.spacer())
	var met := bool(row.get("met", false))
	line.add_child(UiKit.label("%s / %s" % [str(row.get("current", "")), str(row.get("target", ""))], 8, UiKit.GOLD_BRIGHT if met else Color(1, 1, 1, 0.55), met))
	box.add_child(line)
	var bar := UiKit.progress(float(row.get("ratio", 0.0)) * 100.0, 100.0, UiKit.GOLD if met else Color(1, 1, 1, 0.3), 4)
	box.add_child(bar)
	return box


static func _notice(text: String, fg: Color, bg: Color, border: Color) -> Control:
	var panel := UiKit.panel(bg, 10, border, 1, Vector4(10, 7, 10, 7))
	panel.add_child(UiKit.wrap(text, 8, fg))
	return panel


# ---------------------------------------------------------------- ngân hàng đề

static func bank_card(app: Control) -> Control:
	var state: AssessmentState = app.language_assessment
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Ngân hàng đề & vòng xoay", "CHỐNG TRÙNG LẶP", UiKit.GOLD))
	col.add_child(UiKit.wrap("Mỗi lượt bốc đề ưu tiên câu có độ phơi sáng thấp, loại trừ biến thể bạn đã gặp, rồi xáo phương án bằng seed riêng. Câu bắt buộc luôn được đưa vào trước.", 8, UiKit.INK_2))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_child(_mini_stat(str(state.bank.size()), "Câu hỏi gốc"))
	grid.add_child(_mini_stat(str(state.total_variants()), "Biến thể"))
	grid.add_child(_mini_stat("%d" % state.seen_count(), "Bạn đã gặp"))
	col.add_child(grid)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var anomalies := state.bank_anomalies()
	col.add_child(UiKit.label("Cờ kiểm tra chất lượng đề", 10, UiKit.INK, true))
	if anomalies.is_empty():
		col.add_child(UiKit.wrap("Không có câu nào có tỷ lệ trả lời đúng bất thường trong kỳ này.", 8, UiKit.MUTED))
	else:
		var shown := 0
		for row in anomalies:
			var item: Dictionary = row
			if shown >= 3:
				break
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			line.add_child(UiKit.label(str(item.get("id", "")), 8, UiKit.ACCENT, true))
			var body := UiKit.wrap("%s · đúng %.0f%% / %d lượt · %s" % [str(item.get("topic", "")), float(item.get("accuracy", 0.0)), int(item.get("exposure", 0)), str(item.get("flag", ""))], 8, UiKit.INK_2)
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(body)
			col.add_child(line)
			shown += 1
	return parts[0]


static func _mini_stat(value: String, caption: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiKit.label(value, 15, UiKit.INK, true))
	box.add_child(UiKit.wrap(caption, 7, UiKit.MUTED))
	return box


static func exam_card(app: Control, view: Control) -> Control:
	var state: AssessmentState = app.language_assessment
	var parts := _card_body()
	var col: VBoxContainer = parts[1]
	if state.session.is_empty():
		col.add_child(_head("Bài đánh giá năng lực", "10 CÂU · 15 PHÚT", UiKit.ACCENT))
		col.add_child(UiKit.wrap("Bốc đề động từ ngân hàng %d câu, loại trừ biến thể bạn đã gặp. Ba phần tính điểm 40%% / 35%% / 25%%, kèm 3 câu bắt buộc." % state.bank.size(), 8, UiKit.INK_2))
		var rules := VBoxContainer.new()
		rules.add_theme_constant_override("separation", 3)
		for part in T.PART_ORDER:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			row.add_child(UiKit.badge("%d%%" % int(T.part_weight(part) * 100.0), UiKit.CREAM, UiKit.ACCENT))
			row.add_child(UiKit.label(T.part_label(part), 8, UiKit.INK_2))
			rules.add_child(row)
		col.add_child(rules)
		var blocked := state.blocked_reason()
		if not blocked.is_empty():
			col.add_child(UiKit.wrap(blocked, 8, UiKit.ACCENT))
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 6)
		var start := UiKit.button("Bắt đầu bài đánh giá", true, 10)
		start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start.disabled = not state.can_start()
		start.pressed.connect(func() -> void: view.call("start_exam", false))
		buttons.add_child(start)
		if state.tier() >= T.TIER_2 and state.pure_reader():
			var advanced := UiKit.cream_button("Bài nâng cao", 9)
			advanced.pressed.connect(func() -> void: view.call("start_exam", true))
			buttons.add_child(advanced)
		col.add_child(buttons)
		if not state.last_result.is_empty():
			col.add_child(UiKit.vline(1, UiKit.LINE))
			col.add_child(UiKit.wrap("Lần gần nhất: %s · %.1f%% · %s" % [str(state.last_result.get("prefix", "")), float(state.last_result.get("score", 0.0)), str(state.last_result.get("verdict_label", ""))], 8, UiKit.MUTED))
		return parts[0]

	var session: Dictionary = state.session
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge(str(session.get("prefix", "")), UiKit.CREAM, UiKit.PINE))
	head.add_child(UiKit.label("Câu %d/10 · %s" % [view.answered_count(), T.tier_short(state.tier())], 9, UiKit.INK_2))
	head.add_child(UiKit.spacer())
	var clock_panel := UiKit.panel(UiKit.ACCENT_SOFT, 999, UiKit.ACCENT, 1, Vector4(10, 4, 10, 4))
	clock_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var clock := UiKit.label(AssessmentEngine.format_clock(state.session_remaining()), 10, UiKit.ACCENT, true)
	clock_panel.add_child(clock)
	head.add_child(clock_panel)
	col.add_child(head)
	col.add_child(_part_strip(view))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		col.add_child(_question_block(app, view, question))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var cancel := UiKit.ghost_button("Hủy phiên", 9)
	cancel.add_theme_color_override("font_color", UiKit.MUTED)
	cancel.pressed.connect(func() -> void: view.call("cancel_exam"))
	actions.add_child(cancel)
	var submit := UiKit.button("Nộp bài", true, 11)
	submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit.pressed.connect(func() -> void: view.call("submit_now"))
	actions.add_child(submit)
	col.add_child(actions)

	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	var card: Control = parts[0]
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(clock) or not is_instance_valid(view):
			return
		var left := state.session_remaining()
		clock.text = AssessmentEngine.format_clock(left)
		if left <= 0 and not state.session.is_empty():
			view.call("auto_submit")
	)
	card.add_child(timer)
	return card


static func _part_strip(view: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for part in T.PART_ORDER:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		cell.add_child(UiKit.tracked("%s %d%%" % [T.PART_SHORT[part].to_upper(), int(T.part_weight(part) * 100.0)], 6, UiKit.MUTED, 1))
		var bar := UiKit.progress(0.0, 100.0, UiKit.ACCENT, 4)
		cell.add_child(bar)
		var label := UiKit.label("0/%d" % T.part_count(part), 7, UiKit.MUTED)
		cell.add_child(label)
		row.add_child(cell)
		view.register_part_progress(str(part), bar, label)
	return row


static func _question_block(app: Control, view: Control, question: Dictionary) -> Control:
	var index := int(question.get("index", 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	top.add_child(UiKit.label("%02d" % (index + 1), 9, UiKit.GOLD, true))
	top.add_child(UiKit.wrap(str(question.get("topic", "")), 8, UiKit.MUTED))
	if bool(question.get("gate", false)):
		top.add_child(UiKit.badge("BẮT BUỘC", UiKit.CREAM, UiKit.ACCENT))
	if bool(question.get("recycled", 0)):
		top.add_child(UiKit.badge("BIẾN THỂ CŨ", UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(top)
	if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
		box.add_child(_essay_block(app, view, question))
		return box
	var context := str(question.get("context", ""))
	if not context.is_empty():
		box.add_child(_passage(context))
	box.add_child(UiKit.wrap(str(question.get("prompt", "")), 9, UiKit.INK, true))
	var instruction := str(question.get("instruction", ""))
	if not instruction.is_empty():
		box.add_child(UiKit.wrap(instruction, 8, UiKit.MUTED))
	var options: Array = question.get("options", [])
	var buttons: Array = []
	var current := int(view.answer_for(index))
	for option_index in options.size():
		var letter := "ABCD".substr(option_index, 1)
		var choice := UiKit.button("%s. %s" % [letter, str(options[option_index])], false, 9)
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choice.custom_minimum_size = Vector2(0, 34)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if choice.has_method("set_autowrap_mode"):
			choice.call("set_autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
		_paint_option(choice, option_index == current)
		choice.pressed.connect(view.call.bind("set_answer", index, option_index))
		buttons.append(choice)
		box.add_child(choice)
	view.register_options(index, buttons)
	return box


static func _paint_option(button: Button, active: bool) -> void:
	button.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT_SOFT if active else UiKit.SURFACE, 10, UiKit.ACCENT if active else UiKit.LINE_STRONG, 1, Vector4(10, 7, 10, 7)))
	button.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_SOFT if active else UiKit.PAPER_2, 10, UiKit.ACCENT if active else UiKit.INK_2, 1, Vector4(10, 7, 10, 7)))
	button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_SOFT, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	button.add_theme_color_override("font_color", UiKit.ACCENT_DARK if active else UiKit.INK_2)
	button.add_theme_color_override("font_hover_color", UiKit.INK)
	button.add_theme_color_override("font_pressed_color", UiKit.INK)


static func _passage(text: String) -> Control:
	var panel := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(UiKit.tracked("ĐOẠN TRÍCH / DỮ LIỆU", 6, UiKit.MUTED, 1))
	box.add_child(UiKit.wrap(text, 9, UiKit.INK_2, true))
	panel.add_child(box)
	return panel


static func _essay_block(_app: Control, view: Control, question: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var context := str(question.get("context", ""))
	if not context.is_empty():
		box.add_child(_passage(context))
	box.add_child(UiKit.wrap(str(question.get("prompt", "")), 9, UiKit.INK, true))
	var instruction := str(question.get("instruction", ""))
	if not instruction.is_empty():
		box.add_child(UiKit.wrap(instruction, 8, UiKit.MUTED))
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(0, 118)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = "Nhập đoạn dịch 80–120 từ…"
	edit.add_theme_font_override("font", UiKit.ui_font())
	edit.add_theme_font_size_override("font_size", 10)
	edit.add_theme_color_override("font_color", UiKit.INK)
	edit.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	edit.add_theme_color_override("caret_color", UiKit.ACCENT)
	edit.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE_STRONG, 1, Vector4(10, 8, 10, 8)))
	edit.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(10, 8, 10, 8)))
	edit.text = str(view.essay_text)
	box.add_child(edit)
	var counter := UiKit.label("", 8, UiKit.MUTED)
	box.add_child(counter)
	view.register_essay(edit, counter)
	edit.text_changed.connect(func() -> void: view.call("set_essay", edit.text))
	view.call("refresh_essay_counter")
	return box


# ---------------------------------------------------------------- phiếu kết quả

static func verdict_card(app: Control, view: Control) -> Control:
	var state: AssessmentState = app.language_assessment
	var parts := _card_body(UiKit.PAPER_2)
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Phiếu phân tích kết quả", "PHÁN QUYẾT LAI 2 TẦNG", UiKit.ACCENT))
	var result: Dictionary = state.last_result
	if result.is_empty():
		col.add_child(UiKit.wrap("Chưa có bài nộp. Làm bài đánh giá để xem điểm từng phần, cổng bắt buộc, Rubric tự luận và kết luận.", 8, UiKit.MUTED))
		return parts[0]
	var verdict := str(result.get("verdict", ""))
	var score := float(result.get("score", 0.0))
	var tone := _verdict_color(verdict)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var big := VBoxContainer.new()
	big.add_theme_constant_override("separation", 0)
	big.add_child(UiKit.label("%.1f%%" % score, 24, tone, true))
	big.add_child(UiKit.tracked("ĐIỂM TRỌNG SỐ 40/35/25", 6, UiKit.MUTED, 1))
	top.add_child(big)
	top.add_child(UiKit.spacer())
	var badge_col := VBoxContainer.new()
	badge_col.add_theme_constant_override("separation", 3)
	badge_col.add_child(UiKit.badge(str(result.get("verdict_label", verdict)), UiKit.CREAM, tone))
	badge_col.add_child(UiKit.label("Bài %s · %s" % [str(result.get("prefix", "")), AssessmentEngine.format_span(int(result.get("duration_seconds", 0)))], 7, UiKit.MUTED))
	top.add_child(badge_col)
	col.add_child(top)
	col.add_child(UiKit.wrap(str(result.get("reason", "")), 8, UiKit.INK_2))

	var part_scores: Dictionary = result.get("part_scores", {})
	if not part_scores.is_empty():
		for part in T.PART_ORDER:
			col.add_child(_score_row(T.part_label(part), float(part_scores.get(part, 0.0)), int(T.part_weight(part) * 100.0)))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var gates: Array = result.get("gate_rows", [])
	col.add_child(UiKit.label("Cổng câu hỏi bắt buộc", 10, UiKit.INK, true))
	if gates.is_empty():
		col.add_child(UiKit.wrap("Vòng thẩm định chéo không chấm lại cổng trắc nghiệm.", 8, UiKit.MUTED))
	else:
		for row in gates:
			var gate: Dictionary = row
			col.add_child(_gate_row(gate))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var rubric: Dictionary = result.get("rubric", {})
	if not rubric.is_empty() and int(rubric.get("words", 0)) > 0:
		col.add_child(UiKit.label("Rubric bài dịch tự luận", 10, UiKit.INK, true))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		for key in T.RUBRIC_KEYS:
			grid.add_child(_rubric_cell(str(T.RUBRIC_LABELS.get(key, key)), float(rubric.get(key, 0.0))))
		col.add_child(grid)
		var notes: Array = rubric.get("notes", [])
		if not notes.is_empty():
			col.add_child(UiKit.wrap(" · ".join(PackedStringArray(notes)), 8, UiKit.MUTED))
		col.add_child(UiKit.label("%d từ · mục tiêu %d từ · tỷ lệ từ tiếng Anh %.0f%%" % [int(rubric.get("words", 0)), int(rubric.get("min_words", 80)), float(rubric.get("english_ratio", 0.0))], 8, UiKit.MUTED))
	var flags: Array = result.get("flags", [])
	if not flags.is_empty():
		var labels: Array = []
		for flag in flags:
			labels.append(str(T.FLAG_LABELS.get(str(flag), flag)))
		col.add_child(_notice("Cờ kiểm tra: " + " · ".join(PackedStringArray(labels)), UiKit.WARN_INK, UiKit.WARN_BG, UiKit.WARN_LINE))
	var review: Dictionary = result.get("review", {})
	if not review.is_empty():
		col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(UiKit.label("Hội đồng thẩm định chéo ẩn danh", 10, UiKit.INK, true))
		var reviews: Array = review.get("reviews", review.get("plan", []))
		for row in reviews:
			var item: Dictionary = row
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			line.add_child(UiKit.badge(str(item.get("code", "")), UiKit.INK_2, UiKit.PAPER_2))
			line.add_child(UiKit.label(T.tier_short(int(item.get("tier", 2))), 8, UiKit.MUTED))
			line.add_child(UiKit.spacer())
			var vote_ok := str(item.get("vote", "")) == "pass"
			line.add_child(UiKit.label("%.1f%% · %s" % [float(item.get("score", 0.0)), "ĐẠT" if vote_ok else "TRƯỢT"], 8, UiKit.OK if vote_ok else UiKit.ACCENT, vote_ok))
			col.add_child(line)
		var note := str(review.get("note", ""))
		if not note.is_empty():
			col.add_child(UiKit.wrap(note, 8, UiKit.INK_2))
		if state.has_pending_review() and state.pure_reader():
			var resolve := UiKit.button("Chạy hội đồng chấm chéo ẩn danh", true, 9)
			resolve.pressed.connect(func() -> void: view.call("resolve_review", 0))
			col.add_child(resolve)
		elif state.has_pending_review():
			col.add_child(UiKit.wrap("Hồ sơ mang huy hiệu Tác giả/Dịch giả nên không thể ngồi trong hội đồng; bài vẫn chờ hội đồng khác.", 8, UiKit.ACCENT))
	var outcome: Dictionary = result.get("promotion", {})
	if not outcome.is_empty() and str(outcome.get("action", "none")) != "none":
		col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(UiKit.wrap("Biến động cấp bậc: %s → %s. %s" % [T.tier_short(int(outcome.get("from", 0))), T.tier_short(int(outcome.get("to", 0))), str(outcome.get("reason", ""))], 8, UiKit.OK))
	return parts[0]


static func _verdict_color(verdict: String) -> Color:
	match verdict:
		T.VERDICT_PASS:
			return UiKit.OK
		T.VERDICT_BORDERLINE:
			return UiKit.GOLD
	return UiKit.ACCENT


static func _score_row(label: String, value: float, weight: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var line := HBoxContainer.new()
	line.add_child(UiKit.label(label, 8, UiKit.INK_2))
	line.add_child(UiKit.spacer())
	line.add_child(UiKit.label("%.1f%% · trọng số %d%%" % [value, weight], 8, UiKit.INK, true))
	box.add_child(line)
	box.add_child(UiKit.progress(value, 100.0, UiKit.ACCENT if value < 80.0 else UiKit.OK, 4))
	return box


static func _gate_row(gate: Dictionary) -> Control:
	var ok := bool(gate.get("correct", false))
	var panel := UiKit.panel(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(10, 7, 10, 7))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.label(str(gate.get("label", "")), 8, UiKit.INK, true))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.badge("ĐẠT" if ok else "TRƯỢT", UiKit.CREAM, UiKit.OK if ok else UiKit.ACCENT))
	box.add_child(top)
	if not ok:
		box.add_child(UiKit.wrap(str(gate.get("explain", "")), 7, UiKit.INK_2))
	panel.add_child(box)
	return panel


static func _rubric_cell(label: String, value: float) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(UiKit.label("%s · %.0f" % [label, value], 8, UiKit.INK_2))
	box.add_child(UiKit.progress(value, 100.0, UiKit.OK if value >= 75.0 else UiKit.GOLD, 4))
	return box


# ---------------------------------------------------------------- mô phỏng

static func simulator_card(app: Control, _view: Control) -> Control:
	var state: AssessmentState = app.language_assessment
	var parts := _card_body(UiKit.SURFACE)
	var col: VBoxContainer = parts[1]
	col.add_child(_head("Mô phỏng kiểm thử nhanh", "KIỂM THỬ", UiKit.ACCENT))
	col.add_child(UiKit.wrap("Mỗi nút chạy đúng engine thật trên hồ sơ hiện tại: bốc đề, cổng bắt buộc, vùng biên, cooldown, thăng/hạ bậc và khóa 24 giờ.", 8, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_child(_sim_button("Sinh đề mới", func() -> void: _run(app, state.start_exam(false))))
	grid.add_child(_sim_button("Nộp bài ĐẠT >= 80%", func() -> void: _run(app, state.simulate_pass())))
	grid.add_child(_sim_button("Điểm cao nhưng trượt bẫy", func() -> void: _run(app, state.simulate_gate_fail())))
	grid.add_child(_sim_button("Nộp quá nhanh 45 giây", func() -> void: _run(app, state.simulate_too_fast())))
	grid.add_child(_sim_button("Vùng biên 75–79%", func() -> void: _run(app, state.simulate_borderline())))
	grid.add_child(_sim_button("Chấm chéo ẩn danh · ĐẠT", func() -> void: _run(app, state.resolve_pending_review(0))))
	grid.add_child(_sim_button("Chấm chéo ẩn danh · TRƯỢT", func() -> void: _run(app, state.resolve_pending_review(-6))))
	grid.add_child(_sim_button("Tích lũy 25 ca đạt", func() -> void: _run(app, state.simulate_cases(25, 25))))
	grid.add_child(_sim_button("Qua bài nâng cao", func() -> void: _run(app, state.pass_advanced_exam())))
	grid.add_child(_sim_button("Tích lũy 40 ca đạt", func() -> void: _run(app, state.simulate_cases(40, 40))))
	grid.add_child(_sim_button("Hạ cấp do tụt chính xác", func() -> void: _run(app, state.simulate_demote())))
	grid.add_child(_sim_button("Bỏ hạn ca (khóa 24h)", func() -> void: _run(app, state.record_timeout())))
	grid.add_child(_sim_button("Tua 24 giờ", func() -> void: _run(app, state.advance_hours(24))))
	grid.add_child(_sim_button("Đổi vai: Tác giả", func() -> void: app.call("set_language_role", true, false)))
	grid.add_child(_sim_button("Đổi vai: Dịch giả", func() -> void: app.call("set_language_role", false, true)))
	grid.add_child(_sim_button("Về độc giả thuần", func() -> void: app.call("set_language_role", false, false)))
	col.add_child(grid)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var reset := UiKit.ghost_button("Đặt lại hồ sơ ngôn ngữ mẫu", 8)
	reset.add_theme_color_override("font_color", UiKit.ACCENT)
	reset.pressed.connect(func() -> void: _run(app, state.reset_demo()))
	col.add_child(reset)
	return parts[0]


static func _sim_button(text: String, callback: Callable) -> Control:
	var button := UiKit.button(text, false, 8)
	button.custom_minimum_size = Vector2(0, 34)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button


static func _run(app: Control, result: Dictionary) -> void:
	var message := str(result.get("message", ""))
	if not message.is_empty():
		app.toast(message)


# ---------------------------------------------------------------- khung thẻ

static func _card_body(bg: Color = UiKit.SURFACE) -> Array:
	var panel := UiKit.panel(bg, 18, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	return [panel, box]


static func _head(title: String, tag: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.label(title, 12, UiKit.INK, true))
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.badge(tag, tint, UiKit.PAPER_2))
	return row
