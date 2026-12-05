class_name MReviewerCertView
extends Control

# Màn Chứng chỉ đánh giá (REVIEWER): 12 câu = 3 A + 5 B + 4 C.
# Bốn khu vực: Exam Header Bar, Bilingual Comparison Card, Answer & Rubric Panel,
# Action Footer & Result Breakdown. Chỉ thi ngôn ngữ có NATIVE ACTIVE đúng lang.

const T = preload("res://scripts/reviewer_cert_types.gd")
const Bank = preload("res://scripts/reviewer_cert_bank.gd")
const CertEngine = preload("res://scripts/reviewer_cert_engine.gd")
const Cert = preload("res://scripts/certified_languages.gd")

const GROUP_TITLES := {
	"A": "A · Quy chế & đạo đức",
	"B": "B · Bắt lỗi & đối chiếu",
	"C": "C · Structured Rubric"
}

var app: Control
var state: ReviewerCertState
var page_scroll: ScrollContainer
var mode := "list"
var selected_language := ""
var paper: Dictionary = {}
var answers: Dictionary = {}
var answer_widgets: Dictionary = {}
var q_index := 0
var started_at := 0
var result: Dictionary = {}
var timer_label: Label


func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.get("reviewer_cert") as ReviewerCertState
	var focus := T.normalize_language(p_language)
	if not focus.is_empty() and _native_active(focus):
		selected_language = focus
	_render()


func _process(_delta: float) -> void:
	if mode != "exam" or timer_label == null or not is_instance_valid(timer_label):
		return
	var elapsed := maxi(0, CertEngine.now_unix() - started_at)
	timer_label.text = CertEngine.format_clock(elapsed)
	timer_label.add_theme_color_override("font_color", UiKit.ACCENT if elapsed < T.MIN_EXAM_SECONDS else UiKit.CREAM)


func _native_active(code: String) -> bool:
	if state == null:
		return false
	return state.native_status_for(code) == T.STATUS_ACTIVE


func _eligible_languages() -> Array:
	var out: Array = []
	if state == null:
		return out
	for code in T.LANGS:
		if state.native_status_for(str(code)) == T.STATUS_ACTIVE:
			out.append(str(code))
	return out


func _shortcut_language() -> String:
	var eligible := _eligible_languages()
	if not eligible.is_empty():
		return str(eligible[0])
	var ui_code := T.normalize_language(AppLanguage.code())
	return ui_code if not ui_code.is_empty() else "en"


func _render() -> void:
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	timer_label = null
	answer_widgets = {}
	var page := MobileUi.page(18, 8, 30)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	match mode:
		"exam":
			_build_exam(col)
		"result":
			_build_result(col)
		_:
			_build_list(col)
	if keep > 0 and mode != "exam":
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _scroll_top() -> void:
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = 0


func _back_row(label_text: String, callback: Callable) -> Control:
	var back := UiKit.ghost_button(label_text, 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(callback)
	return back


func _score_text(value: float) -> String:
	if absf(value - round(value)) < 0.05:
		return str(int(round(value)))
	return "%.1f" % value


# ---------------------------------------------------------------- danh sách

func _build_list(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Hồ sơ", func() -> void: app.go_back()))
	col.add_child(_intro_card())
	var eligible := _eligible_languages()
	if eligible.is_empty():
		col.add_child(_gate_card())
	else:
		col.add_child(MobileUi.section("Ngôn ngữ có thể thi", "%d NGÔN NGỮ" % eligible.size(), Callable(), 15))
		for code in eligible:
			col.add_child(_language_card(str(code)))
	col.add_child(_structure_card())
	col.add_child(_rules_card())
	col.add_child(UI.rule_note("Bài thi miễn phí và không phát INK. Các con số 2 INK/lượt và quỹ (200 + 2N) INK phiên 10 ngày chỉ là tình huống kiểm tra quy chế trong đề, không tạo quỹ.", "info"))


func _intro_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap("Chứng chỉ đánh giá", 18, UiKit.CREAM, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill("REVIEWER", "gold", 7))
	col.add_child(head)
	col.add_child(UiKit.wrap("12 câu · 100 điểm · đạt ≥ 80% và không sai câu điểm liệt.", 10, Color(0.93, 0.89, 0.82, 0.86)))
	col.add_child(UiKit.wrap("Chấm tự động bằng Code + Structured Rubric. Chỉ văn bản NOVEL và COMIC; không audio.", 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


func _gate_card() -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Chưa mở được bài thi", "CẦN NATIVE ACTIVE", UITokens.BRAND))
	col.add_child(UiKit.wrap("Bạn cần Chứng chỉ Ngôn ngữ bản địa ACTIVE của đúng ngôn ngữ trước khi thi Chứng chỉ đánh giá. appLanguage không thay thế điều kiện này.", 10, UiKit.INK_2))
	var pending: Array = state.pending_languages() if state != null else []
	if not pending.is_empty():
		col.add_child(UiKit.wrap("Đang chờ xét duyệt: %s." % " · ".join(PackedStringArray(pending)), 9, UiKit.WARN_INK))
	var open := UiKit.wrap_button("Mở bài thi ngôn ngữ bản địa", true, 10, 220)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void: app.show_language_exam(_shortcut_language()))
	col.add_child(open)
	return card


func _language_card(code: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(13, 10, 13, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap(T.language_native(code), 12, UiKit.INK, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	var status := state.status_for(code)
	head.add_child(UI.status_pill(_status_label(status), _status_tone(status), 7))
	col.add_child(head)
	var attempts := state.attempts_for(code)
	var best := state.best_score_for(code)
	var meta := "Chưa thi lần nào" if attempts <= 0 else "Điểm cao nhất %s/100 · %d lần thi" % [_score_text(best), attempts]
	col.add_child(UiKit.wrap(meta, 9, UiKit.MUTED))
	var wait := state.cooldown_remaining_for(code)
	if wait > 0:
		col.add_child(UiKit.wrap("Thi lại sau %s." % CertEngine.format_remaining(wait), 9, UiKit.ACCENT))
	var actions := UiKit.flow(6)
	var block := state.start_block_reason_for(code)
	var action_text := "Thi ngay"
	if status == T.STATUS_ACTIVE:
		action_text = "Đã đạt"
	elif status == T.STATUS_PENDING:
		action_text = "Chờ duyệt"
	elif wait > 0:
		action_text = "Thi lại sau %s" % CertEngine.format_remaining(wait)
	elif not bool(state.native_gate_for(code).get("ok", false)):
		action_text = "Cần NATIVE"
	var take := UiKit.wrap_button(action_text, true, 10, 150)
	take.disabled = not block.is_empty()
	if block.is_empty():
		take.pressed.connect(func() -> void: _begin_with(code))
	actions.add_child(take)
	col.add_child(actions)
	return card


func _status_label(status: String) -> String:
	match status:
		T.STATUS_ACTIVE:
			return "ACTIVE"
		T.STATUS_PENDING:
			return "PENDING_REVIEW"
	return "CHƯA THI"


func _status_tone(status: String) -> String:
	match status:
		T.STATUS_ACTIVE:
			return "ok"
		T.STATUS_PENDING:
			return "warning"
	return "neutral"


func _structure_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Cấu trúc bài thi", "12 CÂU · 100 ĐIỂM", UITokens.BRAND))
	for group in T.GROUP_ORDER:
		col.add_child(UiKit.wrap("%s · %d câu · %s điểm" % [GROUP_TITLES[group], T.group_count(group), _score_text(T.group_points(group))], 10, UiKit.INK_2))
	col.add_child(UiKit.wrap("Nhóm C chấm 2 đoạn NOVEL + 2 đoạn COMIC, mỗi tình huống 3 trục rubric. Đạt cần tổng ≥ 80 và không sai câu điểm liệt (ẩn danh, xung đột vai trò).", 9, UiKit.MUTED))
	col.add_child(UiKit.wrap("Trượt bị chờ 72 giờ. Đỗ cập nhật ACTIVE cho đúng ngôn ngữ; không phát INK và không có token nền tảng.", 9, UiKit.MUTED))
	return card


## Quy chế chấm đầy đủ, đọc được trước khi vào bài thi.
func _rules_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Quy chế chấm Chứng chỉ đánh giá", "CODE + RUBRIC", UITokens.BRAND))
	var rules := [
		"Điều kiện: Chứng chỉ Ngôn ngữ bản địa ACTIVE đúng ngôn ngữ thi. appLanguage chỉ đổi giao diện, không thay điều kiện.",
		"Đề 12 câu: 3 câu A quy chế & đạo đức (10 điểm/câu), 5 câu B bắt lỗi NOVEL/COMIC (8 điểm/câu), 4 tình huống C (7.5 điểm/tình huống, 2 NOVEL + 2 COMIC).",
		"Nhóm C chấm bằng Structured Rubric 3 trục: độ chính xác ngữ nghĩa, tự nhiên văn phong/khung thoại COMIC, kết luận đạt hay yêu cầu chỉnh sửa. Chỉ được điểm khi cả 3 trục khớp đáp án.",
		"Câu điểm liệt: làm lộ danh tính người dịch hoặc vi phạm xung đột vai trò. Sai một câu điểm liệt là trượt dù tổng điểm cao.",
		"Ngưỡng đạt: từ 80/100 và không sai câu điểm liệt. Bài dưới 90 giây bị gắn cờ bất thường.",
		"Đạt: chứng chỉ REVIEWER của đúng ngôn ngữ sang ACTIVE (hoặc PENDING_REVIEW nếu bật hậu kiểm). Trượt: chờ 72 giờ, được xem lại đáp án và giải thích.",
		"Bài thi sát hạch tách khỏi phiên chấm thực tế. Phiên chấm thật cọc 2 INK/lượt từ số dư khả dụng và quỹ (200 + 2N) INK trong 10 ngày lấy từ nguồn thực có, chia theo trọng số tầng; đánh giá sơ sài mất 2 INK.",
		"Tỷ giá cố định 100 INK = 1 Pi (làm tròn xuống). Bài thi không in INK, không tạo quỹ, không có token nền tảng, không audio."
	]
	for rule in rules:
		col.add_child(UiKit.wrap("• " + str(rule), 9, UiKit.INK_2))
	return card


func _begin_with(code: String) -> void:
	selected_language = T.normalize_language(code)
	if selected_language.is_empty():
		return
	if state == null:
		app.toast("Chưa nạp hồ sơ Chứng chỉ đánh giá.")
		_render()
		return
	var block := state.start_block_reason_for(selected_language)
	if not block.is_empty():
		app.toast(block)
		_render()
		return
	_start_exam()


# ---------------------------------------------------------------- bài thi

func _start_exam() -> void:
	if selected_language.is_empty() or state == null:
		_render()
		return
	var block := state.start_block_reason_for(selected_language)
	if not block.is_empty():
		app.toast(block)
		_render()
		return
	var drawn := CertEngine.draw_exam(selected_language, state.seen_keys(), state.next_seed())
	if not bool(drawn.get("ok", false)):
		app.toast("Không bốc được đề REVIEWER cho %s." % T.language_short(selected_language))
		return
	paper = drawn
	answers = {}
	answer_widgets = {}
	q_index = 0
	started_at = CertEngine.now_unix()
	mode = "exam"
	_render()
	_scroll_top()


func _current_item() -> Dictionary:
	var items: Array = paper.get("items", [])
	if q_index < 0 or q_index >= items.size():
		return {}
	return items[q_index]


func _question_total() -> int:
	return paper.get("items", []).size()


func _build_exam(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Huỷ bài thi", _cancel_exam))
	col.add_child(_exam_header())
	var item := _current_item()
	if item.is_empty():
		col.add_child(UI.rule_note("Không có câu hỏi hợp lệ.", "danger"))
		return
	if not str(item.get("sourceText", "")).is_empty():
		col.add_child(_comparison_card(item))
	col.add_child(_question_card(item))
	col.add_child(_exam_footer())


func _exam_header() -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	col.add_child(UiKit.wrap("Chứng chỉ đánh giá", 16, UiKit.CREAM, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill("REVIEWER", "gold", 7))
	head.add_child(UI.status_pill(T.language_native(selected_language), "neutral", 7))
	head.add_child(UI.status_pill("NATIVE ACTIVE", "ok", 7))
	col.add_child(head)
	var progress := UiKit.flow(8)
	progress.add_child(UiKit.wrap("Câu %d / %d" % [q_index + 1, _question_total()], 11, UiKit.CREAM, true))
	progress.add_child(UiKit.wrap("Đạt ≥ 80%", 9, Color(0.93, 0.89, 0.82, 0.8)))
	timer_label = UiKit.label("00:00", 11, UiKit.CREAM)
	progress.add_child(timer_label)
	col.add_child(progress)
	var item := _current_item()
	var group := str(item.get("group", ""))
	col.add_child(UiKit.wrap("Nhóm %s · %s · %s điểm · đã trả lời %d/%d" % [group, GROUP_TITLES.get(group, ""), _score_text(float(item.get("points", 0.0))), _answered_total(), _question_total()], 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


## Thẻ ngữ liệu đối chiếu: hai khối xếp dọc, tự xuống dòng và tự giãn chiều cao.
func _comparison_card(item: Dictionary) -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Ngữ liệu đối chiếu", str(item.get("category", "")) + " · " + T.language_short(selected_language), UITokens.BRAND))
	col.add_child(_source_block("BẢN GỐC · " + str(item.get("category", "")), str(item.get("sourceText", "")), UiKit.PINE))
	col.add_child(_source_block("BẢN DỊCH CẦN THẨM ĐỊNH", str(item.get("translatedText", "")), UiKit.ACCENT))
	return card


func _source_block(title: String, text: String, tint: Color) -> Control:
	var panel := UiKit.panel(Color(1, 1, 1, 0.0), 8, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	var label := UiKit.tracked(title, 8, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(label)
	var body := UiKit.wrap(text, 11, UiKit.INK, true)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	return panel


func _question_card(item: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var top := UiKit.flow(6)
	top.add_child(UI.status_pill("CÂU %d/%d" % [q_index + 1, _question_total()], "neutral", 7))
	var group := str(item.get("group", ""))
	top.add_child(UI.status_pill(GROUP_TITLES.get(group, group), "brand", 7))
	top.add_child(UI.status_pill("%s điểm" % _score_text(float(item.get("points", 0.0))), "gold", 7))
	if bool(item.get("isCriticalRule", false)):
		top.add_child(UI.status_pill("ĐIỂM LIỆT", "danger", 7))
	col.add_child(top)
	col.add_child(UiKit.wrap(str(item.get("prompt", "")), 11, UiKit.INK, true))
	if str(item.get("type", "")) == "rubric":
		col.add_child(_rubric_panel(item))
	else:
		col.add_child(_options_panel(item))
	return card


func _options_panel(item: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var key := str(item.get("key", ""))
	var options: Array = item.get("options", [])
	var chosen := int(answers.get(key, -1))
	var buttons: Array = []
	for index in options.size():
		var idx := index
		var button := _option_button(str(options[index]), chosen == idx)
		button.pressed.connect(func() -> void: _choose_mcq(key, idx))
		buttons.append(button)
		col.add_child(button)
	answer_widgets[key] = buttons
	return col


func _option_button(text: String, chosen: bool) -> Button:
	var button := UiKit.chip(text, chosen, 10)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _choose_mcq(key: String, index: int) -> void:
	answers[key] = index
	var buttons: Array = answer_widgets.get(key, [])
	for i in buttons.size():
		UiKit.set_chip_state(buttons[i], i == index)


func _rubric_panel(item: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	var key := str(item.get("key", ""))
	var criteria: Array = item.get("rubricCriteria", [])
	var current: Array = answers.get(key, [-1, -1, -1])
	if not (current is Array) or (current as Array).size() != 3:
		current = [-1, -1, -1]
	answers[key] = current
	var rows_widgets: Array = []
	for axis_index in criteria.size():
		var criterion: Dictionary = criteria[axis_index]
		var block := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var axis_col := VBoxContainer.new()
		axis_col.add_theme_constant_override("separation", 5)
		block.add_child(axis_col)
		axis_col.add_child(UiKit.wrap("%d. %s" % [axis_index + 1, str(criterion.get("axis", ""))], 10, UiKit.INK, true))
		var choices: Array = criterion.get("choices", [])
		var row_buttons: Array = []
		for choice_index in choices.size():
			var c_index := choice_index
			var a_index := axis_index
			var button := _option_button(str(choices[choice_index]), int(current[axis_index]) == choice_index)
			button.pressed.connect(func() -> void: _choose_rubric(key, a_index, c_index))
			row_buttons.append(button)
			axis_col.add_child(button)
		rows_widgets.append(row_buttons)
		col.add_child(block)
	answer_widgets[key] = rows_widgets
	col.add_child(UiKit.wrap("Chọn đúng một mức cho mỗi trục. Cả 3 trục phải khớp đáp án rubric để được 7.5 điểm.", 8, UiKit.MUTED))
	return col


func _choose_rubric(key: String, axis: int, choice: int) -> void:
	var current: Array = answers.get(key, [-1, -1, -1])
	if not (current is Array) or (current as Array).size() != 3:
		current = [-1, -1, -1]
	current = (current as Array).duplicate()
	current[axis] = choice
	answers[key] = current
	var rows: Array = answer_widgets.get(key, [])
	for row_index in rows.size():
		var buttons: Array = rows[row_index]
		for i in buttons.size():
			UiKit.set_chip_state(buttons[i], int(current[row_index]) == i)


func _answered_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		var key := str(item.get("key", ""))
		if str(item.get("type", "")) == "rubric":
			var row: Variant = answers.get(key, null)
			if row is Array and (row as Array).size() == 3 and int(row[0]) >= 0 and int(row[1]) >= 0 and int(row[2]) >= 0:
				total += 1
		elif int(answers.get(key, -1)) >= 0:
			total += 1
	return total


func _exam_footer() -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UiKit.wrap("%d/%d câu đã trả lời · không có audio trong đề." % [_answered_total(), _question_total()], 9, UiKit.INK_2))
	var actions := UiKit.flow(6)
	var back := UiKit.wrap_button("‹  Quay lại", false, 10, 110)
	back.disabled = q_index <= 0
	back.pressed.connect(func() -> void: _go_question(q_index - 1))
	actions.add_child(back)
	var next := UiKit.wrap_button("Tiếp theo  ›", false, 10, 120)
	next.disabled = q_index >= _question_total() - 1
	next.pressed.connect(func() -> void: _go_question(q_index + 1))
	actions.add_child(next)
	var submit := UiKit.wrap_button("Nộp bài & chấm", true, 10, 150)
	submit.pressed.connect(func() -> void: _submit_exam())
	actions.add_child(submit)
	col.add_child(actions)
	return card


func _go_question(index: int) -> void:
	q_index = clampi(index, 0, maxi(0, _question_total() - 1))
	_render()
	_scroll_top()


func _cancel_exam() -> void:
	mode = "list"
	paper = {}
	answers = {}
	answer_widgets = {}
	result = {}
	q_index = 0
	_render()
	app.toast("Đã huỷ lượt thi, chưa ghi nhận kết quả.")


func _submit_exam() -> void:
	if mode != "exam":
		return
	if _answered_total() < _question_total():
		app.toast("Hãy trả lời đủ %d câu, gồm cả 3 trục của mỗi rubric." % _question_total())
		return
	var elapsed := maxi(1, CertEngine.now_unix() - started_at)
	var graded := CertEngine.grade(paper, answers, elapsed)
	var seen_keys: Array = []
	for entry in paper.get("items", []):
		seen_keys.append(str((entry as Dictionary).get("id", "")))
	state.remember(seen_keys)
	var applied := state.apply_result_for(selected_language, graded)
	result = graded.duplicate(true)
	result["applied"] = applied
	mode = "result"
	if bool(applied.get("activated", false)):
		app.toast("Đã cấp Chứng chỉ Đánh giá · %s · %s" % [T.language_short(selected_language), str(applied.get("status", ""))])
	elif bool(applied.get("blocked", false)):
		app.toast("Chưa cấp chứng chỉ: " + str(applied.get("reason", "")))
	_render()
	_scroll_top()


func _back_to_list() -> void:
	mode = "list"
	paper = {}
	answers = {}
	answer_widgets = {}
	result = {}
	q_index = 0
	_render()
	_scroll_top()


# ---------------------------------------------------------------- kết quả

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Danh sách bài thi", _back_to_list))
	col.add_child(_verdict_card())
	col.add_child(_groups_card())
	col.add_child(_answers_card())
	col.add_child(UI.rule_note("Kết quả chỉ áp cho ngôn ngữ %s. Thi lại sau 72 giờ nếu chưa đạt; bài dưới 90 giây bị gắn cờ bất thường. Không phát INK." % T.language_short(selected_language), "neutral"))


func _verdict_card() -> Control:
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var bg := UiKit.OK_SOFT if decision == T.DECISION_PASS else UiKit.PAPER_DEEP
	var card := UiKit.panel(bg, 16, UiKit.LINE, 1, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	col.add_child(UI.card_title("Kết quả Chứng chỉ đánh giá", T.language_short(selected_language), UITokens.BRAND))
	var score_row := UiKit.flow(8)
	score_row.add_child(UiKit.wrap("%s/100" % _score_text(float(result.get("score", 0.0))), 26, UiKit.INK, true))
	score_row.add_child(UI.status_pill(T.decision_label(decision), T.decision_tone(decision), 8))
	col.add_child(score_row)
	col.add_child(UiKit.wrap("Đạt ≥ 80%% và không sai câu điểm liệt. Điểm liệt đã sai: %d." % (result.get("critical_failed", []) as Array).size(), 9, UiKit.MUTED))
	var applied: Dictionary = result.get("applied", {})
	if bool(applied.get("activated", false)):
		var cert := str(applied.get("cert_code", ""))
		var line := "Chứng chỉ %s đã cấp %s cho ngôn ngữ này." % [T.language_short(selected_language), str(applied.get("status", state.status_for(selected_language)))]
		if not cert.is_empty():
			line += " Mã %s." % cert
		col.add_child(UiKit.wrap(line, 9, UiKit.OK))
	elif decision == T.DECISION_PASS:
		col.add_child(UiKit.wrap("Bài đạt ngưỡng nhưng chưa cấp chứng chỉ: " + str(applied.get("reason", "thiếu điều kiện NATIVE ACTIVE.")), 9, UiKit.WARN_INK))
	else:
		col.add_child(UiKit.wrap("Thi lại sau %s. Xem giải thích bên dưới để ôn tập." % CertEngine.format_remaining(state.cooldown_remaining_for(selected_language)), 9, UiKit.ACCENT))
	return card


func _groups_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Điểm từng nhóm", "A · B · C", UITokens.BRAND))
	var groups: Dictionary = result.get("groups", {})
	for group in T.GROUP_ORDER:
		var row: Dictionary = groups.get(group, {})
		col.add_child(UiKit.wrap("%s · %d/%d câu · %s/%s điểm" % [GROUP_TITLES[group], int(row.get("correct", 0)), int(row.get("total", 0)), _score_text(float(row.get("points", 0.0))), _score_text(float(row.get("max", T.group_points(group))))], 9, UiKit.INK_2))
	return card


func _answers_card() -> Control:
	var entries: Array = paper.get("items", [])
	if entries.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(UI.card_title("Đáp án & giải thích", "%d CÂU" % entries.size(), UITokens.BRAND))
	var number := 0
	for entry in entries:
		number += 1
		var item: Dictionary = entry
		var key := str(item.get("key", ""))
		var ok := _is_correct(item, answers.get(key, null))
		var block := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 4)
		block.add_child(body)
		var head := UiKit.flow(6)
		head.add_child(UI.status_pill("CÂU %d" % number, "neutral", 7))
		head.add_child(UI.status_pill("ĐÚNG" if ok else "SAI", "ok" if ok else "danger", 7))
		head.add_child(UI.status_pill(GROUP_TITLES.get(str(item.get("group", "")), ""), "brand", 7))
		if bool(item.get("isCriticalRule", false)):
			head.add_child(UI.status_pill("ĐIỂM LIỆT", "danger", 7))
		body.add_child(head)
		body.add_child(UiKit.wrap(str(item.get("prompt", "")), 9, UiKit.INK_2, true))
		if str(item.get("type", "")) == "rubric":
			body.add_child(UiKit.wrap("Bạn chọn: " + _rubric_answer_text(item, answers.get(key, null), false), 8, UiKit.INK_2))
			body.add_child(UiKit.wrap("Đáp án rubric: " + _rubric_answer_text(item, item.get("answer", []), true), 8, UiKit.OK))
		else:
			body.add_child(UiKit.wrap("Bạn chọn: " + _mcq_option_text(item, int(answers.get(key, -1))), 8, UiKit.INK_2))
			body.add_child(UiKit.wrap("Đáp án: " + _mcq_option_text(item, int(item.get("answer", -1))), 8, UiKit.OK))
		body.add_child(UiKit.wrap(str(item.get("explanation", "")), 8, UiKit.MUTED))
		col.add_child(block)
	return card


func _is_correct(item: Dictionary, chosen: Variant) -> bool:
	if str(item.get("type", "")) == "rubric":
		var expected: Array = item.get("answer", [])
		if not (chosen is Array):
			return false
		var values: Array = chosen
		if values.size() != 3 or expected.size() != 3:
			return false
		for index in 3:
			if int(values[index]) != int(expected[index]):
				return false
		return true
	var choice := int(chosen) if chosen != null else -1
	return choice == int(item.get("answer", -1))


func _mcq_option_text(item: Dictionary, index: int) -> String:
	var options: Array = item.get("options", [])
	if index < 0 or index >= options.size():
		return "Chưa trả lời"
	return str(options[index])


func _rubric_answer_text(item: Dictionary, answer: Variant, is_key: bool) -> String:
	var criteria: Array = item.get("rubricCriteria", [])
	if not (answer is Array):
		return "Chưa trả lời đủ 3 trục"
	var values: Array = answer
	var parts: Array = []
	for axis_index in criteria.size():
		var row: Dictionary = criteria[axis_index]
		var choices: Array = row.get("choices", [])
		var choice := int(values[axis_index]) if axis_index < values.size() else -1
		var text := str(choices[choice]) if choice >= 0 and choice < choices.size() else "—"
		parts.append("%s: %s" % [str(row.get("axis", "")), text])
	return " | ".join(PackedStringArray(parts))
