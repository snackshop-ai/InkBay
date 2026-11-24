class_name MTranslatorCertView
extends Control

# Màn Chứng chỉ Dịch giả Ngôn ngữ: danh sách cặp, bài thi 3 phần,
# bảng kết quả rubric và ngăn mô phỏng kiểm thử.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")

const EXAM_LIMIT_SECONDS := 2700

var app: Control
var state: TranslatorCertState
var page_scroll: ScrollContainer
var mode := "list"
var sim_pair := T.pair_code("en")
var selected_pair := ""
var paper: Dictionary = {}
var answers: Dictionary = {}
var practice_text := ""
var practice_edit: TextEdit
var practice_counter: Label
var answer_widgets: Dictionary = {}
var started_at := 0
var result: Dictionary = {}
var timer_label: Label


func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.translator_cert
	var target := p_language.strip_edges().to_lower()
	if not target.is_empty():
		_start_exam(T.pair_code(target))
		if mode != "exam":
			_render()
		return
	_render()


func _process(_delta: float) -> void:
	if mode != "exam" or timer_label == null or not is_instance_valid(timer_label):
		return
	var elapsed := maxi(0, CertEngine.now_unix() - started_at)
	timer_label.text = "%s / %s" % [CertEngine.format_clock(elapsed), CertEngine.format_clock(EXAM_LIMIT_SECONDS)]
	if elapsed >= EXAM_LIMIT_SECONDS:
		_submit_exam(true)


func _render() -> void:
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	timer_label = null
	practice_edit = null
	practice_counter = null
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
	app.set_sim_groups(self, TranslatorCertComponents.simulator_groups(app, self))
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row(label_text: String, callback: Callable) -> Control:
	var back := UiKit.ghost_button(label_text, 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(callback)
	return back


# ---------------------------------------------------------------- danh sách

func _build_list(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Hồ sơ", func() -> void: app.back_to_tab()))
	col.add_child(TranslatorCertComponents.header_card(app, state))
	col.add_child(MobileUi.section("Chứng chỉ theo cặp ngôn ngữ"))
	for entry in Bank.pairs():
		var pair_meta: Dictionary = entry
		var pair := str(pair_meta.get("code", ""))
		col.add_child(TranslatorCertComponents.pair_card(
			pair_meta,
			state.record_for(pair),
			state.cooldown_remaining(pair),
			func() -> void: _start_exam(pair),
			func() -> void: app.open_translator_center("overview")
		))
	col.add_child(TranslatorCertComponents.rules_card())
	var ledger_card := _ledger_card()
	if ledger_card != null:
		col.add_child(ledger_card)
	col.add_child(UI.rule_note("Bài thi miễn phí và không phát INK. Đỗ chứng chỉ chỉ mở quyền ứng tuyển đúng cặp ngôn ngữ; tiền chỉ phát sinh khi chương bản dịch được mở khoá.", "info"))
	UI.add_rule_link(col, app, "translator_cert")


func _ledger_card() -> Control:
	if state.ledger.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Sổ sự kiện chứng chỉ", "KHÔNG PHÁT INK", UITokens.BRAND))
	var shown := 0
	for entry in state.ledger:
		if shown >= 6:
			break
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UiKit.wrap(str(entry.get("label", "")), 9, UiKit.INK_2))
		text.add_child(UiKit.label(_date_label(int(entry.get("at", 0))), 7, UiKit.MUTED))
		row.add_child(text)
		col.add_child(row)
		shown += 1
	return card


func _date_label(stamp: int) -> String:
	if stamp <= 0:
		return "—"
	var info := Time.get_datetime_dict_from_unix_time(stamp)
	return "%02d/%02d · %02d:%02d" % [int(info.get("day", 0)), int(info.get("month", 0)), int(info.get("hour", 0)), int(info.get("minute", 0))]


# ---------------------------------------------------------------- bài thi

func _start_exam(pair: String) -> void:
	if not state.can_start(pair):
		var wait := state.cooldown_remaining(pair)
		app.toast("Còn %s nữa mới được thi lại %s." % [CertEngine.format_remaining(wait), T.pair_short(pair)] if wait > 0 else "Cặp ngôn ngữ này chưa mở đề.")
		return
	var drawn := CertEngine.draw_exam(pair, state.seen_keys(pair), state.next_seed(pair))
	if not bool(drawn.get("ok", false)):
		app.toast(str(drawn.get("message", "Không bốc được đề.")))
		return
	selected_pair = pair
	paper = drawn
	answers = {}
	practice_text = ""
	started_at = CertEngine.now_unix()
	mode = "exam"
	_render()


func _cancel_exam() -> void:
	mode = "list"
	paper = {}
	answers = {}
	practice_text = ""
	_render()
	app.toast("Đã huỷ lượt thi, chưa ghi nhận kết quả.")


func _build_exam(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Huỷ bài thi", _cancel_exam))
	var head := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 14, 16, 14))
	var head_col := VBoxContainer.new()
	head_col.add_theme_constant_override("separation", 6)
	head.add_child(head_col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label(T.pair_label(selected_pair), 19, UiKit.CREAM, true))
	row.add_child(UiKit.spacer())
	timer_label = UiKit.label("00:00 / 45:00", 12, UiKit.GOLD_BRIGHT)
	row.add_child(timer_label)
	head_col.add_child(row)
	head_col.add_child(UiKit.tracked("PHẦN 1 · 35%   PHẦN 2 · 25%   PHẦN 3 · 40%", 8, Color(0.86, 0.82, 0.74, 0.75)))
	head_col.add_child(UiKit.wrap("Trả lời đủ %d câu trắc nghiệm và dịch đoạn văn. Bài nộp dưới %d giây hoặc nhập quá nhanh sẽ bị gắn cờ bất thường." % [_question_total(), T.MIN_EXAM_SECONDS], 9, Color(0.9, 0.87, 0.8, 0.72)))
	col.add_child(head)

	var context_index := 0
	var machine_index := 0
	for entry in paper.get("items", []):
		var part := str(entry.get("part", ""))
		if part == T.PART_PRACTICE:
			continue
		var number := 0
		if part == T.PART_CONTEXT:
			context_index += 1
			number = context_index
		else:
			machine_index += 1
			number = machine_index
		col.add_child(_question_card(entry, number))
	col.add_child(_practice_card())
	col.add_child(_submit_card())


func _question_card(entry: Dictionary, number: int) -> Control:
	var part := str(entry.get("part", ""))
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UI.status_pill("%s · %d%%" % [str(T.PART_SHORT.get(part, "")), T.part_weight(part)], "brand", 7))
	top.add_child(UI.status_pill("CÂU %d" % number, "neutral", 7))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(str(entry.get("genre", "")) + " · " + str(entry.get("tag", "")), 7, UiKit.MUTED))
	col.add_child(top)
	col.add_child(UiKit.wrap("“" + str(entry.get("source", "")) + "”", 11, UiKit.INK, true))
	if not str(entry.get("note", "")).is_empty():
		col.add_child(UiKit.wrap(str(entry.get("note", "")), 8, UiKit.MUTED))
	if not str(entry.get("machine", "")).is_empty():
		col.add_child(UI.notice("Máy dịch: “" + str(entry.get("machine", "")) + "”", "warning"))
	col.add_child(UiKit.label(str(entry.get("prompt", "")), 10, UiKit.INK_2))
	var key := str(entry.get("key", ""))
	var buttons: Array = []
	var options: Array = entry.get("options", [])
	for index in options.size():
		var idx := index
		var button := _option_button(str(options[index]), int(answers.get(key, -1)) == idx, func() -> void: _choose(key, idx))
		buttons.append(button)
		col.add_child(button)
	answer_widgets[key] = buttons
	return card


func _option_button(text: String, chosen: bool, callback: Callable) -> Button:
	var button := UiKit.chip(text, chosen, 9)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button


func _choose(key: String, index: int) -> void:
	answers[key] = index
	var buttons: Array = answer_widgets.get(key, [])
	for i in buttons.size():
		UiKit.set_chip_state(buttons[i], i == index)


func _practice_card() -> Control:
	var practice := {}
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) == T.PART_PRACTICE:
			practice = Bank.item_by_id(selected_pair, str(entry.get("item_id", "")))
			break
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_child(UI.status_pill("PHẦN 3 · 40%", "brand", 7))
	top.add_child(UI.status_pill("RUBRIC 4 × 25", "gold", 7))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(str(practice.get("genre", "")) + " · " + str(practice.get("title", "")), 7, UiKit.MUTED))
	col.add_child(top)
	col.add_child(UiKit.wrap("Đoạn nguồn", 8, UiKit.MUTED))
	col.add_child(UiKit.wrap(str(practice.get("source", "")), 10, UiKit.INK, true))
	col.add_child(UiKit.wrap("Gợi ý: " + str(practice.get("guide", "")), 8, UiKit.MUTED))
	practice_edit = TextEdit.new()
	practice_edit.custom_minimum_size = Vector2(0, 170)
	practice_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	practice_edit.text = practice_text
	practice_edit.add_theme_font_override("font", UiKit.ui_font())
	practice_edit.add_theme_font_size_override("font_size", 11)
	practice_edit.add_theme_color_override("font_color", UiKit.INK)
	practice_edit.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 12, UiKit.LINE_STRONG, 1, Vector4(12, 10, 12, 10)))
	practice_edit.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 12, UiKit.ACCENT, 1, Vector4(12, 10, 12, 10)))
	practice_edit.text_changed.connect(_on_practice_changed)
	col.add_child(practice_edit)
	practice_counter = UiKit.label(_practice_counter_text(), 8, UiKit.MUTED)
	col.add_child(practice_counter)
	return card


func _on_practice_changed() -> void:
	if practice_edit == null or not is_instance_valid(practice_edit):
		return
	practice_text = practice_edit.text
	if practice_counter != null and is_instance_valid(practice_counter):
		practice_counter.text = _practice_counter_text()


func _practice_counter_text() -> String:
	var words := CertEngine.count_words(practice_text)
	return "%d chữ · tối thiểu nộp %d chữ · nên dịch đủ đoạn" % [words, _practice_min_words()]


func _practice_min_words() -> int:
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) == T.PART_PRACTICE:
			var item := Bank.item_by_id(selected_pair, str(entry.get("item_id", "")))
			return int(item.get("min_words", T.MIN_PRACTICE_WORDS))
	return T.MIN_PRACTICE_WORDS


func _question_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) != T.PART_PRACTICE:
			total += 1
	return total


func _answered_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) == T.PART_PRACTICE:
			continue
		if int(answers.get(str(entry.get("key", "")), -1)) >= 0:
			total += 1
	return total


func _submit_card() -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UiKit.label("%d/%d câu trắc nghiệm" % [_answered_total(), _question_total()], 10, UiKit.INK, true))
	text.add_child(UiKit.label("Phần 3: %d chữ" % CertEngine.count_words(practice_text), 8, UiKit.MUTED))
	row.add_child(text)
	var submit := UiKit.button("Nộp bài & chấm", true, 10)
	submit.custom_minimum_size = Vector2(140, 38)
	submit.pressed.connect(func() -> void: _submit_exam(false))
	row.add_child(submit)
	return card


func _submit_exam(auto: bool) -> void:
	if mode != "exam":
		return
	if _answered_total() < _question_total():
		if auto:
			return
		app.toast("Hãy trả lời đủ %d câu trắc nghiệm." % _question_total())
		return
	if CertEngine.count_words(practice_text) < _practice_min_words():
		if auto:
			return
		app.toast("Phần thực hành cần ít nhất %d chữ." % _practice_min_words())
		return
	var elapsed := maxi(1, CertEngine.now_unix() - started_at)
	var graded := CertEngine.grade(paper, answers, practice_text, elapsed)
	var seed := int(paper.get("seed", CertEngine.now_unix()))
	var resolved: Dictionary = CertEngine.resolve(graded, seed)
	var keys: Array = []
	for entry in paper.get("items", []):
		keys.append(str(entry.get("seen_key", "")))
	state.remember(selected_pair, keys)
	_apply_resolved(resolved)


func _apply_resolved(resolved: Dictionary) -> void:
	var applied := state.apply_result(selected_pair, resolved)
	result = resolved
	mode = "result"
	if bool(applied.get("activated", false)):
		app.apply_account_role("translator")
		app.toast("Huy hiệu Dịch giả đã kích hoạt cho cặp %s · mã %s" % [T.pair_short(selected_pair), state.cert_code(selected_pair)])
	_render()


# ---------------------------------------------------------------- kết quả

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Danh sách chứng chỉ", _back_to_list))
	col.add_child(TranslatorCertComponents.verdict_card(
		app,
		result,
		state,
		func() -> void: app.open_translator_center("overview"),
		_back_to_list
	))
	col.add_child(TranslatorCertComponents.parts_card(result))
	var reviewers := TranslatorCertComponents.reviewers_card(result)
	if reviewers != null:
		col.add_child(reviewers)
	col.add_child(TranslatorCertComponents.rubric_card(result))
	var flags: Array = result.get("flags", [])
	if not flags.is_empty():
		col.add_child(UI.notice("Ghi nhận kiểm tra bài: " + " · ".join(PackedStringArray(flags)), "warning"))
	var detail := _answers_card()
	if detail != null:
		col.add_child(detail)
	col.add_child(UI.rule_note("Kết quả chỉ áp dụng cho cặp %s. Thi lại sau 72 giờ nếu chưa đạt; không có phúc khảo." % T.pair_short(str(result.get("pair", ""))), "neutral"))


func _answers_card() -> Control:
	var entries: Array = []
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) != T.PART_PRACTICE:
			entries.append(entry)
	if entries.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Đáp án & giải thích", "PHẦN 1–2", UITokens.BRAND))
	for entry in entries:
		var options: Array = entry.get("options", [])
		var answer_index := int(entry.get("answer", 0))
		var chosen := int(answers.get(str(entry.get("key", "")), -1))
		var ok := chosen == answer_index
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(UI.status_pill("ĐÚNG" if ok else "SAI", "ok" if ok else "danger", 7))
		var source_label := UiKit.wrap(str(entry.get("source", "")), 9, UiKit.INK_2)
		source_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(source_label)
		col.add_child(head)
		if answer_index >= 0 and answer_index < options.size():
			col.add_child(UiKit.wrap("Đáp án: " + str(options[answer_index]), 9, UiKit.OK))
		col.add_child(UiKit.wrap(str(entry.get("explain", "")), 8, UiKit.MUTED))
	return card


func _back_to_list() -> void:
	mode = "list"
	result = {}
	paper = {}
	answers = {}
	practice_text = ""
	_render()


# ---------------------------------------------------------------- mô phỏng

func sim_summary() -> Dictionary:
	var pass_case := _sim_grade(35.0, 25.0, {T.RUBRIC_FIDELITY: 22, T.RUBRIC_NATURAL: 22, T.RUBRIC_VOICE: 22, T.RUBRIC_NO_MACHINE: 21})
	var fail_case := _sim_grade(26.25, 12.5, {T.RUBRIC_FIDELITY: 16, T.RUBRIC_NATURAL: 17, T.RUBRIC_VOICE: 16, T.RUBRIC_NO_MACHINE: 17})
	var critical_case := _sim_grade(35.0, 25.0, {T.RUBRIC_FIDELITY: 11, T.RUBRIC_NATURAL: 20, T.RUBRIC_VOICE: 20, T.RUBRIC_NO_MACHINE: 20})
	var borderline_case := _sim_grade(35.0, 12.5, {T.RUBRIC_FIDELITY: 19, T.RUBRIC_NATURAL: 19, T.RUBRIC_VOICE: 19, T.RUBRIC_NO_MACHINE: 18})
	return {
		"pass": float(pass_case.get("score", 0.0)),
		"fail": float(fail_case.get("score", 0.0)),
		"critical": float(critical_case.get("score", 0.0)),
		"borderline": float(borderline_case.get("score", 0.0))
	}


func sim_set_pair(code: String) -> void:
	sim_pair = code
	if mode != "exam":
		_render()


func sim_pass() -> void:
	var graded := _sim_grade(35.0, 25.0, {T.RUBRIC_FIDELITY: 22, T.RUBRIC_NATURAL: 22, T.RUBRIC_VOICE: 22, T.RUBRIC_NO_MACHINE: 21})
	_sim_apply(CertEngine.resolve(graded, CertEngine.now_unix()))


func sim_fail() -> void:
	var graded := _sim_grade(26.25, 12.5, {T.RUBRIC_FIDELITY: 16, T.RUBRIC_NATURAL: 17, T.RUBRIC_VOICE: 16, T.RUBRIC_NO_MACHINE: 17})
	_sim_apply(CertEngine.resolve(graded, CertEngine.now_unix()))


func sim_critical() -> void:
	var graded := _sim_grade(35.0, 25.0, {T.RUBRIC_FIDELITY: 11, T.RUBRIC_NATURAL: 20, T.RUBRIC_VOICE: 20, T.RUBRIC_NO_MACHINE: 20})
	_sim_apply(CertEngine.resolve(graded, CertEngine.now_unix()))


func sim_borderline() -> void:
	var graded := _sim_grade(35.0, 12.5, {T.RUBRIC_FIDELITY: 19, T.RUBRIC_NATURAL: 19, T.RUBRIC_VOICE: 19, T.RUBRIC_NO_MACHINE: 18})
	_sim_apply(CertEngine.resolve(graded, CertEngine.now_unix()))


func sim_probation() -> void:
	state.set_status(sim_pair, T.STATUS_PROBATION, "Bị tố cáo dịch máy ở chương 3")
	app.toast("Đã chuyển %s sang PROBATION." % T.pair_short(sim_pair))
	_back_to_list()


func sim_revoke() -> void:
	state.set_status(sim_pair, T.STATUS_REVOKED, "Nhiều chương lệch nghĩa, tác giả chấm dứt hợp đồng")
	app.toast("Đã thu hồi chứng chỉ %s · REVOKED_SUSPENDED." % T.pair_short(sim_pair))
	_back_to_list()


func sim_reset() -> void:
	state.reset_demo()
	sim_pair = T.pair_code("en")
	_back_to_list()
	app.toast("Đã xoá hồ sơ chứng chỉ, trở về trạng thái chưa thi.")


func _sim_apply(resolved: Dictionary) -> void:
	selected_pair = sim_pair
	_apply_resolved(resolved)


func _sim_grade(p1: float, p2: float, rubric_scores: Dictionary) -> Dictionary:
	var rubric_total := 0
	for key in T.RUBRIC_ORDER:
		rubric_total += int(rubric_scores.get(key, 0))
	var p3 := snappedf(40.0 * float(rubric_total) / 100.0, 0.1)
	var score := snappedf(p1 + p2 + p3, 0.1)
	var critical := false
	for key in T.CRITICAL_CRITERIA:
		if int(rubric_scores.get(key, 0)) <= T.CRITICAL_LIMIT:
			critical = true
	var decision := T.DECISION_FAIL
	if critical:
		decision = T.DECISION_CRITICAL
	elif score >= T.PASS_SCORE:
		decision = T.DECISION_PASS
	elif score < T.FAIL_BELOW:
		decision = T.DECISION_FAIL
	else:
		decision = T.DECISION_BORDERLINE
	return {
		"pair": sim_pair,
		"score": score,
		"parts": {
			T.PART_CONTEXT: {"correct": int(round(p1 / 35.0 * 4.0)), "total": 4, "points": p1, "max": 35.0},
			T.PART_MACHINE: {"correct": int(round(p2 / 25.0 * 2.0)), "total": 2, "points": p2, "max": 25.0},
			T.PART_PRACTICE: {"points": p3, "max": 40.0, "rubric_total": rubric_total}
		},
		"rubric": {"scores": rubric_scores, "total": rubric_total, "flags": ["Kết quả mô phỏng: hồ sơ tự luận không chấm lại."]},
		"critical": critical,
		"anomaly": false,
		"flags": [],
		"decision": decision,
		"elapsed": 720,
		"reviewers": []
	}
