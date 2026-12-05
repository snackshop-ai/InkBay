class_name MAssessmentView
extends Control

# Màn hình Đánh giá Ngôn ngữ Bản địa.
# Giữ nháp bài làm (đáp án đã chọn + đoạn dịch) qua các lần vẽ lại,
# còn mọi số liệu hồ sơ/đề thi đọc từ AssessmentState.

const T = preload("res://scripts/assessment_types.gd")

var app: Control
var state: AssessmentState
var page_scroll: ScrollContainer
var answers: Array = []
var essay_text := ""
var option_widgets: Dictionary = {}
var part_progress: Dictionary = {}
var essay_edit: TextEdit
var essay_counter: Label
var current_prefix := ""
var auto_submitted := false
var _render_queued := false
var _verdict_anchor: Control
var exam_language := ""


func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.language_assessment
	exam_language = state.normalize_language(p_language)
	if not state.changed.is_connected(_on_changed):
		state.changed.connect(_on_changed)
	_sync_answers()
	_render()


func refresh_now() -> void:
	_render()


func _on_changed() -> void:
	if _render_queued:
		return
	_render_queued = true
	_render.call_deferred()


func _render() -> void:
	_render_queued = false
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	option_widgets = {}
	part_progress = {}
	essay_edit = null
	essay_counter = null
	_sync_answers()
	var page := MobileUi.page(18, 8, 30)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	col.add_child(_back_row())
	col.add_child(_language_strip())
	col.add_child(AssessmentComponents.header_card(app))
	col.add_child(AssessmentComponents.exam_card(app, self))
	_verdict_anchor = AssessmentComponents.verdict_card(app, self)
	col.add_child(_verdict_anchor)
	col.add_child(AssessmentComponents.bank_card(app))
	col.add_child(UI.rule_note("Ẩn danh tuyệt đối: đề và phiếu chỉ hiện mã LA-XXX. Bậc thẩm định không phát INK thưởng."))
	UI.add_rule_link(col, app, "assessment")
	_refresh_part_progress()
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row() -> Control:
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.go_back())
	return back


func _language_strip() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("CHỨNG CHỈ NGÔN NGỮ THEO TỪNG NGÔN NGỮ", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap("Mỗi ngôn ngữ có bài đánh giá riêng. Đạt ACTIVE ở ngôn ngữ nào mới mở khóa Chứng chỉ Dịch giả cho chính ngôn ngữ đó; đang chờ duyệt thì tạm khóa bài thi.", 8, UiKit.INK_2))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for raw_code in T.EXAM_LANGUAGES:
		var code := str(raw_code)
		var status := state.language_status(code)
		var chip := UiKit.chip("%s · %s" % [AppLanguage.t(state.language_label(code, "vi")), AppLanguage.t(T.language_status_label(status, "vi"))], code == exam_language, 8)
		chip.pressed.connect(func() -> void: _select_exam_language(code))
		row.add_child(chip)
	box.add_child(row)
	if exam_language.is_empty():
		return card
	var status := state.language_status(exam_language)
	var tone := UiKit.OK if status == T.LANG_ACTIVE else (UiKit.WARN_INK if status == T.LANG_PENDING_REVIEW else UiKit.INK_2)
	var selected := HBoxContainer.new()
	selected.add_theme_constant_override("separation", 6)
	selected.add_child(UiKit.wrap("Đang chọn: %s" % AppLanguage.t(state.language_label(exam_language, "vi")), 9, UiKit.INK, true))
	selected.add_child(UiKit.badge(T.language_status_label(status, "vi"), tone, UiKit.PAPER_2))
	box.add_child(selected)
	if status == T.LANG_ACTIVE:
		box.add_child(UiKit.wrap("Đã đạt: chứng chỉ dịch giả cho %s đã được mở khóa." % AppLanguage.t(state.language_label(exam_language, "vi")), 8, UiKit.OK))
	elif status == T.LANG_PENDING_REVIEW:
		box.add_child(UiKit.wrap("Bài đang chờ hội đồng xét duyệt: tạm khóa mở lại bài thi cho ngôn ngữ này.", 8, UiKit.WARN_INK))
	else:
		box.add_child(UiKit.wrap("Chưa thi: bấm Bắt đầu bài đánh giá bên dưới để mở khóa chứng chỉ dịch giả cho ngôn ngữ này.", 8, UiKit.INK_2))
	return card


func _select_exam_language(code: String) -> void:
	if not state.session.is_empty() and state.normalize_language(str(state.session.get("language", state.native_language))) != code:
		app.toast("Đang có phiên thi mở; hãy hoàn tất hoặc huỷ trước khi đổi ngôn ngữ.")
		return
	exam_language = state.normalize_language(code)
	_render()


# ---------------------------------------------------------------- nháp bài làm

func _sync_answers() -> void:
	var prefix := str(state.session.get("prefix", ""))
	if prefix != current_prefix:
		current_prefix = prefix
		answers = []
		essay_text = ""
		auto_submitted = false
	var questions: Array = state.session.get("questions", [])
	var count := questions.size()
	while answers.size() < count:
		answers.append(-1)
	if answers.size() > count:
		answers.resize(count)


func answer_for(index: int) -> int:
	if index < 0 or index >= answers.size():
		return -1
	return int(answers[index])


func set_answer(index: int, choice: int) -> void:
	_sync_answers()
	if index < 0 or index >= answers.size():
		return
	answers[index] = choice
	if option_widgets.has(index):
		var buttons: Array = option_widgets[index]
		for button_index in buttons.size():
			var button: Button = buttons[button_index]
			if is_instance_valid(button):
				AssessmentComponents._paint_option(button, button_index == choice)
	_refresh_part_progress()


func set_essay(text: String) -> void:
	essay_text = text
	refresh_essay_counter()
	_refresh_part_progress()


func register_options(index: int, buttons: Array) -> void:
	option_widgets[index] = buttons


func register_part_progress(part: String, bar: ProgressBar, label: Label) -> void:
	part_progress[part] = {"bar": bar, "label": label}


func register_essay(edit: TextEdit, counter: Label) -> void:
	essay_edit = edit
	essay_counter = counter


func refresh_essay_counter() -> void:
	if essay_counter == null or not is_instance_valid(essay_counter):
		return
	var words := AssessmentEngine.count_words(essay_text)
	var tone := UiKit.ACCENT if words > 0 and words < T.MIN_ESSAY_WORDS else UiKit.MUTED
	essay_counter.text = AppLanguage.tf("%d từ · mục tiêu 80–120 từ · Rubric 4 tiêu chí", [words])
	essay_counter.add_theme_color_override("font_color", tone)


func _refresh_part_progress() -> void:
	if state.session.is_empty():
		return
	var counts := {}
	for part in T.PART_ORDER:
		counts[part] = 0
	var essay_done := AssessmentEngine.count_words(essay_text) > 0
	for entry in state.session.get("questions", []):
		var question: Dictionary = entry
		var part := str(question.get("part", ""))
		if not counts.has(part):
			continue
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			if essay_done:
				counts[part] = int(counts[part]) + 1
		elif answer_for(int(question.get("index", 0))) >= 0:
			counts[part] = int(counts[part]) + 1
	for part in T.PART_ORDER:
		if not part_progress.has(part):
			continue
		var refs: Dictionary = part_progress[part]
		var bar: ProgressBar = refs.get("bar")
		var label: Label = refs.get("label")
		var done := int(counts.get(part, 0))
		var total := maxi(1, T.part_count(part))
		if is_instance_valid(bar):
			bar.value = float(done) / float(total) * 100.0
		if is_instance_valid(label):
			label.text = "%d/%d" % [done, total]


func answered_count() -> int:
	var count := 0
	for entry in state.session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			if AssessmentEngine.count_words(essay_text) > 0:
				count += 1
		elif answer_for(int(question.get("index", 0))) >= 0:
			count += 1
	return count


# ---------------------------------------------------------------- điều khiển

func start_exam(advanced: bool = false) -> void:
	var result := state.start_exam_for(exam_language, advanced)
	app.toast(str(result.get("message", "")))
	if bool(result.get("ok", false)) and is_instance_valid(page_scroll):
		_scroll_to.call_deferred(0)


func cancel_exam() -> void:
	state.cancel_session()
	app.toast("Đã hủy phiên thi; chưa tính là một lần trượt.")


func submit_now() -> void:
	if state.session.is_empty():
		return
	var missing := 0
	var essay_missing := false
	for entry in state.session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			if AssessmentEngine.count_words(essay_text) == 0:
				essay_missing = true
		elif answer_for(int(question.get("index", 0))) < 0:
			missing += 1
	if missing > 0 or essay_missing:
		var text := "Còn %d câu chưa chọn đáp án" % missing if missing > 0 else "Chưa nhập đoạn dịch tự luận"
		app.toast(text + ". Hãy hoàn tất trước khi nộp.")
		return
	_finish()


func auto_submit() -> void:
	if auto_submitted or state.session.is_empty():
		return
	auto_submitted = true
	app.toast("Hết 15 phút: hệ thống tự động nộp bài.")
	_finish()


func _finish() -> void:
	var started := int(state.session.get("started_at", state.now()))
	var elapsed := maxi(1, state.now() - started)
	var result := state.submit(answers.duplicate(), essay_text, elapsed)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể nộp bài.")))
		return
	var payload: Dictionary = result.get("result", {})
	app.toast("%s · %.1f%%" % [str(payload.get("verdict_label", "")), float(payload.get("score", 0.0))])
	if is_instance_valid(_verdict_anchor):
		_scroll_to_control.call_deferred(_verdict_anchor)


func resolve_review(bias: int = 0) -> void:
	var result := state.resolve_pending_review(bias)
	app.toast(str(result.get("message", "")))


func _scroll_to(value: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = value


func _scroll_to_control(control: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll) and is_instance_valid(control):
		page_scroll.ensure_control_visible(control)
