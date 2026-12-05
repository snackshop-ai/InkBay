class_name MLanguageExamView
extends Control

# Màn Chứng chỉ ngôn ngữ bản địa (NATIVE) — 100% văn bản NOVEL / COMIC.
#   home    - chọn ngôn ngữ, trạng thái, 3 nhóm năng lực, mở bài thi
#   exam    - 12 mục / 100 điểm: 5 A + 5 B + 2 C (Structured Rubric 3 tiêu chí)
#   result  - điểm /100, quyết định, điểm liệt, chi tiết từng mục, chứng chỉ
# Trạng thái lưu theo từng ngôn ngữ; PENDING_REVIEW khóa thi lại; trượt chờ 72h.
# appLanguage chỉ đổi nhãn giao diện, không chọn hộ ngôn ngữ thi.

const T = preload("res://scripts/language_exam_types.gd")
const Bank = preload("res://scripts/language_exam_question_bank.gd")
const S = preload("res://scripts/language_exam_strings.gd")
const World := preload("res://scripts/world_languages_catalog.gd")
const Picker := preload("res://scripts/mobile/world_language_picker_sheet.gd")

var app: Control
var state: RefCounted
var ui := "vi"
var language := "vi"
var mode := "home"
var paper: Dictionary = {}
var answers: Dictionary = {}
var question_index := 0
var started_at := 0
var blur_count := 0
var answer_changes := 0
var submitted_by_timeout := false
var attempt_result: Dictionary = {}
var report: Dictionary = {}
var page_scroll: ScrollContainer
var timer_label: Label
var progress_label: Label


func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.language_exam
	ui = AppLanguage.code()
	var wanted := World.canonicalize(p_language)
	if wanted.is_empty() and not p_language.is_empty():
		wanted = p_language.to_lower()
	if wanted.is_empty():
		wanted = _default_exam_language()
	language = wanted
	_render()


## Ngôn ngữ của lớp chứng chỉ (layer 2): bài thi gần nhất, rồi tới ngôn ngữ bản
# địa đã ACTIVE, cuối cùng là ngôn ngữ đầu tiên có ngân hàng đề. appLanguage
# (lớp giao diện) không bao giờ chọn hộ ngôn ngữ thi.
func _default_exam_language() -> String:
	if state != null and state.get("records") is Dictionary:
		var records: Dictionary = state.get("records")
		var best := ""
		var best_at := -1
		for key in records.keys():
			var attempts: Array = (records[key] as Dictionary).get("attempts", [])
			var at := int((attempts[0] as Dictionary).get("submitted_at", 0)) if not attempts.is_empty() else 0
			if at > best_at:
				best_at = at
				best = World.canonicalize(str(key))
		if not best.is_empty():
			return best
	if state != null and state.has_method("active_languages"):
		var active: Array = state.active_languages()
		if not active.is_empty():
			return World.canonicalize(str(active[0]))
	var banks: Array = Bank.supported_languages()
	if not banks.is_empty():
		return World.canonicalize(str(banks[0]))
	return ""


func _t(key: String) -> String:
	# Bộ chuỗi bài thi viết tay vi/en; 10 ngôn ngữ còn lại đi qua glossary của
	# LanguageExamStrings.t. Nhãn nhóm, quyết định và điểm liệt đổi theo UI.
	return S.t(key, ui)


func _f(key: String, values: Array) -> String:
	return S.format_text(key, ui, values)


func _notification(what: int) -> void:
	if mode != "exam":
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		blur_count += 1


func _remaining() -> int:
	if paper.is_empty():
		return 0
	return maxi(0, int(paper.get("duration_seconds", 0)) - (state.now() - started_at))


func _process(_delta: float) -> void:
	if mode != "exam" or paper.is_empty():
		return
	var left := _remaining()
	if is_instance_valid(timer_label):
		timer_label.text = "%s  %s" % [_t("time_left"), T.format_clock(left)]
		var color := UiKit.INK
		if left <= T.TIMER_CRITICAL_SECONDS:
			color = UiKit.ACCENT
		elif left <= T.TIMER_WARNING_SECONDS:
			color = UiKit.WARN_INK
		timer_label.add_theme_color_override("font_color", color)
	if left <= 0:
		_submit(true)


func _render() -> void:
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	timer_label = null
	progress_label = null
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
			_build_home(col)
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_button(label_key: String, target: String) -> Button:
	var back := UiKit.ghost_button(_t(label_key), 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 36)
	back.pressed.connect(func() -> void:
		if target == "home":
			mode = "home"
			paper = {}
			answers = {}
			_render()
		else:
			app.go_back()
	)
	return back


# ---------------------------------------------------------------- home

func _build_home(col: VBoxContainer) -> void:
	col.add_child(_back_button("back", "app"))
	col.add_child(_hero_card())
	col.add_child(_language_card())
	col.add_child(_groups_card())
	col.add_child(UI.rule_note(_t("layer_note"), "info"))
	col.add_child(UI.rule_note(_f("rate_note", []), "info"))


func _hero_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.3), 1, Vector4(16, 14, 16, 16))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var kicker := UiKit.tracked(_t("kicker"), 7, UiKit.GOLD_BRIGHT, 2)
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(kicker)
	col.add_child(UiKit.wrap(_t("title"), 24, UiKit.CREAM, true))
	col.add_child(UiKit.wrap(_t("lead"), 9, Color(0.96, 0.92, 0.85, 0.74)))
	var facts := UiKit.flow(6)
	col.add_child(facts)
	facts.add_child(UI.status_pill(_t("exam_meta"), "neutral", 7))
	col.add_child(UiKit.wrap(_t("text_only_note"), 8, Color(0.96, 0.92, 0.85, 0.6)))
	return card


func _language_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.tracked(_t("language_label"), 7, UiKit.MUTED, 2))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var flag := UiKit.label(str(World.find(language).get("flag", "")), 22, UiKit.INK)
	head.add_child(flag)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 1)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.custom_minimum_size = Vector2(120, 0)
	head.add_child(names)
	names.add_child(UiKit.wrap(LanguageResolver.language_name(language, ui), 16, UiKit.INK, true))
	names.add_child(UiKit.wrap("%s · %s" % [language.to_upper(), World.find(language).get("native", "")], 8, UiKit.MUTED))
	var record: Dictionary = state.record_for(language)
	var status := str(record.get("status", T.STATUS_NOT_STARTED))
	head.add_child(UI.status_pill(S.status_label(status, ui), _status_tone(status), 7))

	var facts := UiKit.flow(6)
	col.add_child(facts)
	facts.add_child(UI.status_pill(_f("duration", [T.format_clock(Bank.duration_for(language))]), "neutral", 7))
	facts.add_child(UI.status_pill(_t("ready_chip") if Bank.has_bank(language) else _t("pending_chip"), "ok" if Bank.has_bank(language) else "warning", 7))
	var attempts: Array = record.get("attempts", [])
	facts.add_child(UI.status_pill(_t("no_attempt") if attempts.is_empty() else _f("attempts", [attempts.size()]), "neutral", 7))

	var action := HBoxContainer.new()
	action.add_theme_constant_override("separation", 8)
	col.add_child(action)
	var primary := UiKit.wrap_button(_primary_verb(), true, 11, 140)
	primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lock_text := _lock_text()
	primary.disabled = not lock_text.is_empty()
	primary.pressed.connect(_primary_action)
	action.add_child(primary)
	var change := UiKit.ghost_button(_t("change_language"), 10)
	change.custom_minimum_size = Vector2(0, 42)
	change.size_flags_horizontal = Control.SIZE_SHRINK_END
	change.pressed.connect(func() -> void:
		Picker.open(app, language, ui, func(code: String) -> void:
			language = code
			mode = "home"
			_render()
		)
	)
	action.add_child(change)
	if not lock_text.is_empty():
		col.add_child(UiKit.wrap(lock_text, 9, UiKit.WARN_INK))
	var latest: Dictionary = state.latest_attempt(language)
	if not latest.is_empty():
		var code_text := str(latest.get("certificate_code", ""))
		if code_text.is_empty():
			var rep: Dictionary = latest.get("report", {})
			if not rep.is_empty():
				code_text = "%s %s/100" % [_t("total"), _num(float(rep.get("score", 0.0)))]
		if not code_text.is_empty():
			col.add_child(UiKit.wrap(code_text, 8, UiKit.MUTED))
	return card


func _status_tone(status: String) -> String:
	if status == T.STATUS_ACTIVE:
		return "ok"
	if status == T.STATUS_PENDING_REVIEW:
		return "warning"
	return "neutral"


func _primary_verb() -> String:
	if not Bank.has_bank(language):
		return _t("no_bank")
	var status: String = state.status(language)
	if status == T.STATUS_PENDING_REVIEW:
		return _t("locked_pending")
	if status == T.STATUS_ACTIVE:
		return _t("resume")
	return _t("take_now")


func _lock_text() -> String:
	if not Bank.has_bank(language):
		return _t("no_bank")
	var status: String = state.status(language)
	if status == T.STATUS_PENDING_REVIEW:
		return _t("locked_pending")
	var cooldown: int = state.cooldown_remaining(language)
	if cooldown > 0:
		return _f("cooldown", [T.format_remaining(cooldown)])
	return ""


func _primary_action() -> void:
	if not _lock_text().is_empty():
		return
	if state.status(language) == T.STATUS_ACTIVE:
		mode = "result"
		var latest: Dictionary = state.latest_attempt(language)
		report = latest.get("report", {}) if not latest.is_empty() else {}
		attempt_result = latest
		_render()
		return
	_start_exam()


func _start_exam() -> void:
	var started: Dictionary = state.start_attempt(language)
	if not bool(started.get("ok", false)):
		var error := str(started.get("error", ""))
		if error == T.ERROR_RETRY_COOLDOWN:
			app.toast(_f("cooldown", [T.format_remaining(state.cooldown_remaining(language))]))
		elif error == T.ERROR_STATUS_LOCKED:
			app.toast(_t("locked_pending"))
		else:
			app.toast(_t("no_bank"))
		return
	paper = started.get("paper", {})
	answers = {}
	question_index = 0
	started_at = state.now()
	blur_count = 0
	answer_changes = 0
	submitted_by_timeout = false
	report = {}
	attempt_result = {}
	mode = "exam"
	_render()


func _groups_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(UiKit.label(_t("title"), 15, UiKit.INK, true))
	col.add_child(UiKit.tracked("A 35%  ·  B 35%  ·  C 30%", 7, UiKit.MUTED, 1))
	for group in T.GROUPS:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var group_title := UiKit.wrap(S.group_label(group, ui), 11, UiKit.INK, true)
		head.add_child(group_title)
		head.add_child(UI.status_pill("%d%%" % T.group_weight_percent(group), "neutral", 7))
		row.add_child(head)
		row.add_child(UiKit.wrap(S.group_hint(group, ui), 8, UiKit.MUTED))
		col.add_child(row)
	return card


func _build_exam(col: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var exit := UiKit.ghost_button("‹  " + _t("back_to_list"), 10)
	exit.custom_minimum_size = Vector2(0, 34)
	exit.pressed.connect(_confirm_exit)
	top.add_child(exit)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var timer_card := UiKit.panel(UiKit.SURFACE, 999, UiKit.LINE, 1, Vector4(12, 5, 12, 5))
	timer_label = UiKit.label("%s  %s" % [_t("time_left"), T.format_clock(_remaining())], 12, UiKit.INK, true)
	timer_card.add_child(timer_label)
	top.add_child(timer_card)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var exam_title := UiKit.wrap(LanguageResolver.language_name(language, ui), 15, UiKit.INK, true)
	head.add_child(exam_title)
	progress_label = UiKit.label("", 8, UiKit.MUTED)
	progress_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(progress_label)
	_update_progress()

	var bar := UiKit.progress(_answered_count(), paper.get("questions", []).size(), UiKit.ACCENT, 5)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(bar)

	var questions: Array = paper.get("questions", [])
	if questions.is_empty():
		col.add_child(UI.empty_state(_t("no_bank"), _t("no_bank"), _t("back_to_list"), _back_home))
		return
	question_index = clampi(question_index, 0, questions.size() - 1)
	var question: Dictionary = questions[question_index]
	col.add_child(_question_card(question))
	col.add_child(_nav_row(questions.size()))
	col.add_child(UiKit.wrap(_t("answer_note"), 8, UiKit.MUTED))
	col.add_child(UiKit.wrap(_t("integrity_note"), 8, UiKit.MUTED))
	var submit := UiKit.button(_submit_label(), true, 11)
	submit.custom_minimum_size = Vector2(0, 44)
	submit.pressed.connect(func() -> void: _request_submit())
	col.add_child(submit)


func _answered_count() -> int:
	var total := 0
	var questions: Array = paper.get("questions", [])
	for entry in questions:
		var row: Dictionary = entry
		var answer: Variant = answers.get(str(row.get("id", "")))
		if str(row.get("kind", "")) == "rubric":
			if answer is Array and (answer as Array).size() == T.RUBRIC_CRITERIA:
				total += 1
		elif answer is String and T.is_option(str(answer)):
			total += 1
	return total


func _update_progress() -> void:
	if not is_instance_valid(progress_label):
		return
	var total: int = paper.get("questions", []).size()
	progress_label.text = _f("answered_counter", [_answered_count(), total])


func _submit_label() -> String:
	var unanswered: int = paper.get("questions", []).size() - _answered_count()
	if unanswered > 0:
		return _f("submit_open", [unanswered])
	return _t("submit")


func _question_card(question: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := UiKit.flow(6)
	col.add_child(head)
	var total: int = paper.get("questions", []).size()
	head.add_child(UI.status_pill(_f("question_counter", [question_index + 1, total]), "neutral", 7))
	var group := str(question.get("group", ""))
	head.add_child(UI.status_pill(S.group_label(group, ui), "ok", 7))
	var format := str(question.get("format", "NOVEL"))
	head.add_child(UI.status_pill(_t("format_%s" % format), "warning", 7))

	# Khung ngữ liệu nguồn: ngữ cảnh cảnh truyện, đoạn trích NOVEL/COMIC và
	# ghi chú hồ sơ (nếu có). Chữ luôn xuống dòng, không cắt một dòng.
	var source := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var scol := VBoxContainer.new()
	scol.add_theme_constant_override("separation", 5)
	source.add_child(scol)
	var source_head := UiKit.tracked("%s  ·  %s" % [format, str(question.get("tag", ""))], 7, UiKit.MUTED, 1)
	source_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scol.add_child(source_head)
	scol.add_child(UiKit.wrap(str(question.get("context", "")), 9, UiKit.INK_2))
	var excerpt := str(question.get("excerpt", ""))
	if not excerpt.is_empty():
		scol.add_child(UiKit.wrap(excerpt, 11, UiKit.INK, true))
		var note := str(question.get("note", ""))
		if not note.is_empty():
			scol.add_child(UiKit.wrap(note, 8, UiKit.MUTED))
	col.add_child(source)

	col.add_child(UiKit.wrap(str(question.get("prompt", "")), 13, UiKit.INK, true))
	if str(question.get("kind", "")) == "rubric":
		col.add_child(_rubric_block(question))
	else:
		var chosen := str(answers.get(str(question.get("id", "")), ""))
		for option in question.get("options", []):
			var row: Dictionary = option
			col.add_child(_option_button(str(row.get("id", "")), str(row.get("text", "")), str(row.get("id", "")) == chosen))
	return card


func _rubric_block(question: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	var title := UiKit.tracked(_t("rubric_title"), 7, UiKit.MUTED, 1)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var qid := str(question.get("id", ""))
	var picks := _picks(qid)
	var rubric: Array = question.get("rubric", [])
	for ci in rubric.size():
		var criterion: Dictionary = rubric[ci]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UiKit.wrap("%s · %s" % [_f("rubric_criterion", [ci + 1]), str(criterion.get("title", ""))], 10, UiKit.INK, true))
		row.add_child(UiKit.wrap(str(criterion.get("prompt", "")), 8, UiKit.MUTED))
		var chosen := int(picks[ci]) if ci < picks.size() else -1
		var levels: Array = criterion.get("levels", [])
		for li in levels.size():
			row.add_child(_level_button(ci, li, str(levels[li]), chosen == li))
		col.add_child(row)
	if picks.size() < T.RUBRIC_CRITERIA:
		col.add_child(UiKit.wrap(_t("rubric_unanswered"), 8, UiKit.WARN_INK))
	return col


func _picks(question_id: String) -> Array:
	var raw: Variant = answers.get(question_id)
	var out: Array = []
	if raw is Array:
		for entry in raw:
			out.append(int(entry))
	return out


func _option_button(option_id: String, text: String, selected: bool) -> Control:
	var button := UiKit.wrap_button("%s.  %s" % [option_id, text], false, 11, 240)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_choice(button, selected)
	button.pressed.connect(func() -> void: _choose(option_id))
	return button


func _level_button(criterion_index: int, level_index: int, text: String, selected: bool) -> Control:
	var button := UiKit.wrap_button("%s  %s" % ["●" if selected else "○", text], false, 10, 220)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_choice(button, selected)
	button.pressed.connect(func() -> void: _choose_level(criterion_index, level_index))
	return button


func _style_choice(button: Button, selected: bool) -> void:
	var bg := UiKit.ACCENT_SOFT if selected else UiKit.SURFACE
	var border := UiKit.ACCENT if selected else UiKit.LINE
	button.add_theme_stylebox_override("normal", UiKit.box(bg, 10, border, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_SOFT if selected else UiKit.PAPER_DEEP, 10, border, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_SOFT, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_color_override("font_color", UiKit.INK)
	button.add_theme_color_override("font_hover_color", UiKit.INK)
	button.add_theme_color_override("font_pressed_color", UiKit.INK)


func _current_question() -> Dictionary:
	var questions: Array = paper.get("questions", [])
	if questions.is_empty():
		return {}
	return questions[question_index]


func _choose(option_id: String) -> void:
	if mode != "exam" or _remaining() <= 0:
		return
	var question := _current_question()
	if question.is_empty():
		return
	var key := str(question.get("id", ""))
	if str(answers.get(key, "")) != option_id:
		answer_changes += 1
	answers[key] = option_id
	_render()


func _choose_level(criterion_index: int, level_index: int) -> void:
	if mode != "exam" or _remaining() <= 0:
		return
	var question := _current_question()
	if question.is_empty():
		return
	var key := str(question.get("id", ""))
	var picks := _picks(key)
	while picks.size() < T.RUBRIC_CRITERIA:
		picks.append(-1)
	picks[criterion_index] = level_index
	answers[key] = picks
	answer_changes += 1
	_render()


## Helper QA: điền nhanh mọi câu trong đề (phương án đầu tiên, mức 0 cho rubric)
## để smoke và người thử vai đi hết luồng nộp bài mà không gõ tay 30 câu.
func sim_answer_all() -> void:
	if mode != "exam":
		return
	var questions: Array = paper.get("questions", [])
	for raw in questions:
		var question: Dictionary = raw
		var key := str(question.get("id", ""))
		if key.is_empty():
			continue
		if str(question.get("kind", "")) == "rubric":
			var picks: Array = []
			for criterion in question.get("rubric", []):
				picks.append(0)
			answers[key] = picks
		else:
			var options: Array = question.get("options", [])
			if not options.is_empty():
				answers[key] = str((options[0] as Dictionary).get("id", ""))
	_render()


func _nav_row(total: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var prev := UiKit.ghost_button(_t("prev"), 10)
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev.custom_minimum_size = Vector2(0, 44)
	prev.disabled = question_index <= 0
	prev.pressed.connect(func() -> void:
		question_index = maxi(0, question_index - 1)
		_render()
	)
	row.add_child(prev)
	var next := UiKit.button(_t("next"), false, 10)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.custom_minimum_size = Vector2(0, 44)
	next.disabled = question_index >= total - 1
	next.pressed.connect(func() -> void:
		question_index = mini(total - 1, question_index + 1)
		_render()
	)
	row.add_child(next)
	return row


func _back_home() -> void:
	mode = "home"
	paper = {}
	answers = {}
	_render()


func _request_submit() -> void:
	var unanswered: int = paper.get("questions", []).size() - _answered_count()
	if unanswered <= 0:
		_submit(false)
		return
	UI.confirm(app, {
		"title": _t("submit"),
		"body": _f("submit_confirm", [unanswered]),
		"confirm": _t("confirm"),
		"cancel": _t("cancel"),
		"tone": "warning",
		"on_confirm": func() -> void: _submit(false),
	})


func _confirm_exit() -> void:
	UI.confirm(app, {
		"title": _t("exit_exam"),
		"body": _t("exit_exam_body"),
		"confirm": _t("exit_leave"),
		"cancel": _t("exit_stay"),
		"tone": "danger",
		"on_confirm": _back_home,
	})


func _submit(by_timeout: bool) -> void:
	if mode != "exam" or paper.is_empty():
		return
	submitted_by_timeout = by_timeout
	var submitted_at: int = state.now()
	var signals := {
		"started_at": started_at,
		"submitted_at": submitted_at,
		"completion_duration_seconds": maxi(0, submitted_at - started_at),
		"tab_or_screen_blur_count": blur_count,
		"submitted_by_timeout": by_timeout,
		"answer_change_count": answer_changes,
	}
	var outcome: Dictionary = state.submit(language, paper, answers, signals)
	if not bool(outcome.get("ok", false)):
		app.toast(_t("locked_pending"))
		mode = "home"
		_render()
		return
	attempt_result = outcome.get("attempt", {})
	report = outcome.get("report", {})
	mode = "result"
	_render()
	if by_timeout:
		app.toast(_t("time_up"))

# ---------------------------------------------------------------- result

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_button("back_to_list", "home"))
	var state_status: String = state.status(language)
	var decision := str(report.get("decision", T.DECISION_FAIL))
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.3), 1, Vector4(16, 15, 16, 16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var kicker_key := "result_kicker_verified" if state_status == T.STATUS_ACTIVE else "result_kicker"
	var kicker := UiKit.tracked(_t(kicker_key), 7, UiKit.GOLD_BRIGHT, 2)
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(kicker)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	head.add_child(UiKit.label(_f("result_score_line", [_num(float(report.get("score", 0.0)))]), 30, UiKit.CREAM, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UI.status_pill(T.decision_label(decision, ui), _decision_tone(decision), 7))
	box.add_child(UiKit.wrap(_t("threshold_rule"), 9, Color(0.96, 0.92, 0.85, 0.74)))
	box.add_child(UiKit.wrap(_f("total_correct", [int(report.get("total_correct", 0)), int(report.get("total_questions", 0))]), 8, Color(0.96, 0.92, 0.85, 0.66)))
	col.add_child(card)

	col.add_child(UiKit.label(_t("result_title"), 15, UiKit.INK, true))
	var groups: Array = report.get("groups", [])
	for entry in groups:
		var row: Dictionary = entry
		col.add_child(_group_score_row(row))

	col.add_child(_critical_card())

	var flags: Array = report.get("flags", [])
	if not flags.is_empty():
		var flag_card := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
		var fcol := VBoxContainer.new()
		fcol.add_theme_constant_override("separation", 4)
		flag_card.add_child(fcol)
		for item in flags:
			var flag: Dictionary = item
			fcol.add_child(UiKit.wrap("· " + _flag_text(flag), 8, UiKit.WARN_INK))
		col.add_child(flag_card)

	var results: Array = report.get("question_results", [])
	if not results.is_empty():
		col.add_child(UiKit.label(_t("review_title"), 15, UiKit.INK, true))
		var index := 0
		for entry in results:
			index += 1
			var row: Dictionary = entry
			col.add_child(_review_row(index, row))

	if state_status == T.STATUS_PENDING_REVIEW:
		col.add_child(UI.notice(_t("pending_note"), "warning"))
	elif state_status == T.STATUS_ACTIVE:
		col.add_child(UI.notice(_t("activation_note"), "ok"))
		var latest: Dictionary = state.latest_attempt(language)
		var code := str(latest.get("certificate_code", ""))
		if code.is_empty():
			code = str(attempt_result.get("certificate_code", ""))
		if not code.is_empty():
			col.add_child(UiKit.wrap("%s: %s" % [_t("certificate_code"), code], 9, UiKit.INK, true))
	else:
		var cooldown: int = state.cooldown_remaining(language)
		if cooldown > 0:
			col.add_child(UI.rule_note(_f("cooldown", [T.format_remaining(cooldown)]), "warning"))
	col.add_child(UI.rule_note(_t("rate_note"), "info"))


func _decision_tone(decision: String) -> String:
	if decision == T.DECISION_PASS:
		return "ok"
	if decision == T.DECISION_FAIL:
		return "warning"
	return "danger"


func _group_score_row(row: Dictionary) -> Control:
	var group := str(row.get("group", ""))
	var percent := float(row.get("percent", 0.0))
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)
	head.add_child(UiKit.wrap(S.group_label(group, ui), 11, UiKit.INK, true))
	head.add_child(UI.status_pill("%s%%" % _num(percent), "ok" if percent >= 50.0 else "danger", 7))
	col.add_child(UiKit.progress(percent, 100.0, UiKit.OK if percent >= 50.0 else UiKit.ACCENT, 6))
	col.add_child(UiKit.wrap("%d/%d · %s/%s · %s" % [int(row.get("correct", 0)), int(row.get("total", 0)), _num(float(row.get("earned", 0.0))), _num(float(row.get("max_points", 0.0))), _f("item_points", [int(row.get("weight_percent", 0))])], 8, UiKit.MUTED))
	return card


func _critical_card() -> Control:
	var card := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var title := UiKit.tracked(_t("critical_title"), 7, UiKit.MUTED, 1)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var failed: Array = report.get("critical_failed", [])
	if failed.is_empty():
		col.add_child(UiKit.wrap(_t("critical_none"), 9, UiKit.OK))
	else:
		for entry in failed:
			var kind := str((entry as Dictionary).get("kind", ""))
			col.add_child(UiKit.wrap("· " + _t("critical_%s" % kind), 9, UiKit.ACCENT))
	return card


func _review_row(index: int, row: Dictionary) -> Control:
	var ok := bool(row.get("correct", false))
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var head := UiKit.flow(6)
	col.add_child(head)
	head.add_child(UI.status_pill("%d" % index, "neutral", 7))
	head.add_child(UI.status_pill(S.group_label(str(row.get("group", "")), ui), "neutral", 7))
	head.add_child(UI.status_pill(_t("review_answer_ok") if ok else _t("review_answer_no"), "ok" if ok else "danger", 7))
	head.add_child(UI.status_pill(_f("review_earned", [_num(float(row.get("earned_points", 0.0))), _num(float(row.get("max_points", 0.0)))]), "neutral", 7))
	col.add_child(UiKit.wrap(str(row.get("prompt", "")), 9, UiKit.INK))
	if str(row.get("kind", "")) == "rubric":
		col.add_child(UiKit.wrap(_f("rubric_matched", [int(row.get("matched_criteria", 0))]), 8, UiKit.MUTED))
	else:
		var selected := str(row.get("selected_option_id", ""))
		var correct := str(row.get("correct_option_id", ""))
		col.add_child(UiKit.wrap(_f("review_answer_line", [_t("review_unanswered") if selected.is_empty() else selected, correct]), 8, UiKit.MUTED))
	var why := str(row.get("explanation", ""))
	if not why.is_empty():
		col.add_child(UiKit.wrap(why, 8, UiKit.MUTED))
	return card


func _flag_text(flag: Dictionary) -> String:
	var code := str(flag.get("code", ""))
	var count := int(flag.get("count", 0))
	match code:
		T.FLAG_SWITCHING:
			return _f("flag_SWITCHED", [count])
		T.FLAG_TOO_FAST:
			return _t("flag_TOO_FAST")
		T.FLAG_TIMEOUT:
			return _t("flag_TIMEOUT")
		T.FLAG_MIN_DURATION:
			return _t("flag_MIN")
		T.FLAG_INCOMPLETE:
			return _f("flag_INCOMPLETE", [count])
	return code


func _resolve(outcome: String) -> void:
	var resolved: Dictionary = state.resolve_review(language, outcome)
	if not bool(resolved.get("ok", false)):
		return
	var latest: Dictionary = state.latest_attempt(language)
	report = latest.get("report", {}) if not latest.is_empty() else report
	app.toast(str(state.last_event))
	_render()


func _num(value: float) -> String:
	var rounded: float = round(value * 10.0) / 10.0
	if is_equal_approx(rounded, round(rounded)):
		return str(int(round(rounded)))
	return "%.1f" % rounded


