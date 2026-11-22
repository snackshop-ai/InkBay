class_name MModeratorCertView
extends Control

# Màn Bài thi cấp Chứng chỉ Người kiểm duyệt: thẻ điều kiện, bài thi
# 3 nhóm 45/30/25, bảng kết quả và ngăn mô phỏng.

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")
const CertEngine = preload("res://scripts/moderator_cert_engine.gd")

var app: Control
var state: ModeratorCertState
var page_scroll: ScrollContainer
var mode := "list"
var selected_languages: Array = ["vi"]
var paper: Dictionary = {}
var answers: Dictionary = {}
var answer_widgets: Dictionary = {}
var started_at := 0
var result: Dictionary = {}
var timer_label: Label


func build(p_app: Control) -> void:
	app = p_app
	state = app.moderator_cert
	_render()


func _process(_delta: float) -> void:
	if mode != "exam" or timer_label == null or not is_instance_valid(timer_label):
		return
	var elapsed := maxi(0, CertEngine.now_unix() - started_at)
	timer_label.text = "%s / %s" % [CertEngine.format_clock(elapsed), CertEngine.format_clock(T.EXAM_LIMIT_SECONDS)]
	if elapsed >= T.EXAM_LIMIT_SECONDS:
		_submit_exam(true)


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
	app.set_sim_groups(self, ModeratorCertComponents.simulator_groups(app, self))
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
	col.add_child(ModeratorCertComponents.header_card(app, state))
	var has_author: bool = app.report_center.has_author_badge()
	var has_translator: bool = app.report_center.has_translator_badge()
	var eligible := bool(CertEngine.eligible(has_author, has_translator).get("ok", false))
	if not eligible:
		col.add_child(ModeratorCertComponents.gate_card(app))
	else:
		col.add_child(ModeratorCertComponents.language_picker(selected_languages, false, _toggle_language))
		col.add_child(_start_card())
	col.add_child(ModeratorCertComponents.structure_card())
	var ledger_card := _ledger_card()
	if ledger_card != null:
		col.add_child(ledger_card)
	col.add_child(UI.rule_note("Bài thi miễn phí và không phát INK. Đỗ chứng chỉ chỉ mở quyền nhận ca kiểm duyệt đúng ngôn ngữ; thu nhập chỉ đến từ quỹ xử lý vụ việc có sẵn.", "info"))
	UI.add_rule_link(col, app, "moderator_cert")


func _start_card() -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 1)
	facts.add_child(UiKit.label("Điểm cao nhất: %s/100 · %d lần thi" % [UiKit.token(state.best_score()) if state.attempts() > 0 else "—", state.attempts()], 9, UiKit.INK, true))
	var wait := state.cooldown_remaining()
	facts.add_child(UiKit.label(CertEngine.format_remaining(wait) + " nữa mới thi lại" if wait > 0 else "Sẵn sàng bốc đề mới", 8, UiKit.ACCENT if wait > 0 else UiKit.MUTED))
	row.add_child(facts)
	var start := UiKit.button("Bắt đầu thi", true, 10)
	start.custom_minimum_size = Vector2(130, 38)
	start.disabled = wait > 0
	start.pressed.connect(_start_exam)
	row.add_child(start)
	col.add_child(row)
	if wait > 0:
		col.add_child(UI.countdown("Thi lại sau %s" % CertEngine.format_remaining(wait), "lần trượt gần nhất"))
	return card


func _toggle_language(code: String) -> void:
	if selected_languages.has(code):
		if selected_languages.size() <= 1:
			app.toast("Cần giữ ít nhất một ngôn ngữ dự thi.")
			return
		selected_languages.erase(code)
	elif selected_languages.size() >= T.MAX_LANGUAGES:
		app.toast("Tối đa %d ngôn ngữ mỗi lượt thi." % T.MAX_LANGUAGES)
		return
	else:
		selected_languages.append(code)
	_render()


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
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		row.add_child(UiKit.wrap(str(entry.get("label", "")), 9, UiKit.INK_2))
		row.add_child(UiKit.label(_date_label(int(entry.get("at", 0))), 7, UiKit.MUTED))
		col.add_child(row)
		shown += 1
	return card


func _date_label(stamp: int) -> String:
	if stamp <= 0:
		return "—"
	var info := Time.get_datetime_dict_from_unix_time(stamp)
	return "%02d/%02d · %02d:%02d" % [int(info.get("day", 0)), int(info.get("month", 0)), int(info.get("hour", 0)), int(info.get("minute", 0))]


# ---------------------------------------------------------------- bài thi

func _start_exam() -> void:
	var has_author: bool = app.report_center.has_author_badge()
	var has_translator: bool = app.report_center.has_translator_badge()
	var block := state.start_block_reason(has_author, has_translator)
	if not block.is_empty():
		app.toast(block)
		_render()
		return
	var drawn := CertEngine.draw_exam(selected_languages, state.seen_keys(), state.next_seed())
	if not bool(drawn.get("ok", false)):
		app.toast("Không bốc được đề.")
		return
	paper = drawn
	answers = {}
	started_at = CertEngine.now_unix()
	mode = "exam"
	_render()


func _cancel_exam() -> void:
	mode = "list"
	paper = {}
	answers = {}
	result = {}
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
	row.add_child(UiKit.label("Chứng chỉ Kiểm duyệt viên", 17, UiKit.CREAM, true))
	row.add_child(UiKit.spacer())
	timer_label = UiKit.label("00:00 / 45:00", 12, UiKit.GOLD_BRIGHT)
	row.add_child(timer_label)
	head_col.add_child(row)
	var langs: Array = paper.get("languages", [])
	var lang_text: Array = []
	for code in langs:
		lang_text.append(T.language_short(str(code)))
	head_col.add_child(UiKit.tracked("45% NHÓM 1   ·   30% NHÓM 2   ·   25% NHÓM 3", 8, Color(0.86, 0.82, 0.74, 0.75)))
	head_col.add_child(UiKit.wrap("Ngôn ngữ: %s · %d câu · 45 phút. Sai câu bắt buộc là trượt ngay; bài dưới %d giây bị gắn cờ bất thường." % [" · ".join(PackedStringArray(lang_text)), _question_total(), T.MIN_EXAM_SECONDS], 9, Color(0.9, 0.87, 0.8, 0.72)))
	col.add_child(head)
	var current_group := ""
	var number := 0
	for entry in paper.get("items", []):
		var group := str(entry.get("group", ""))
		if group != current_group:
			current_group = group
			col.add_child(_group_head(group))
		number += 1
		col.add_child(_question_card(entry, number))
	col.add_child(_submit_card())


func _group_head(group: String) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label(str(T.GROUP_LABELS.get(group, "")), 13, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UI.status_pill("%d%%" % T.group_weight(group), "brand", 8))
	return head


func _question_card(entry: Dictionary, number: int) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UI.status_pill("CÂU %d" % number, "neutral", 7))
	if bool(entry.get("mandatory", false)):
		top.add_child(UI.status_pill("BẮT BUỘC", "danger", 7))
	top.add_child(UiKit.spacer())
	var tag := str(entry.get("tag", ""))
	if not str(entry.get("lang", "")).is_empty():
		tag = "%s · %s" % [T.language_short(str(entry.get("lang", ""))), tag]
	top.add_child(UiKit.label(tag, 7, UiKit.MUTED))
	col.add_child(top)
	col.add_child(UiKit.wrap("“" + str(entry.get("context", "")) + "”", 11, UiKit.INK, true))
	if not str(entry.get("note", "")).is_empty():
		col.add_child(UiKit.wrap(str(entry.get("note", "")), 8, UiKit.MUTED))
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


func _question_total() -> int:
	return paper.get("items", []).size()


func _answered_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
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
	text.add_child(UiKit.label("%d/%d câu đã trả lời" % [_answered_total(), _question_total()], 10, UiKit.INK, true))
	var mandatory_left := 0
	for entry in paper.get("items", []):
		if bool(entry.get("mandatory", false)) and int(answers.get(str(entry.get("key", "")), -1)) < 0:
			mandatory_left += 1
	text.add_child(UiKit.label("Còn %d câu bắt buộc chưa trả lời" % mandatory_left if mandatory_left > 0 else "Đã trả lời đủ câu bắt buộc", 8, UiKit.ACCENT if mandatory_left > 0 else UiKit.MUTED))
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
		app.toast("Hãy trả lời đủ %d câu." % _question_total())
		return
	var elapsed := maxi(1, CertEngine.now_unix() - started_at)
	var graded := CertEngine.grade(paper, answers, elapsed)
	var keys: Array = []
	for entry in paper.get("items", []):
		keys.append(str(entry.get("seen_key", "")))
	state.remember(keys)
	var applied := state.apply_result(graded)
	result = graded
	mode = "result"
	if bool(applied.get("activated", false)):
		app.toast("Đã cấp Chứng chỉ Kiểm duyệt viên Cấp 1 · %s · ngôn ngữ %s" % [state.cert_code(), state.languages_text()])
	_render()


# ---------------------------------------------------------------- kết quả

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Danh sách bài thi", _back_to_list))
	col.add_child(ModeratorCertComponents.verdict_card(app, result, state, func() -> void: app.open_report_center(), _back_to_list))
	col.add_child(ModeratorCertComponents.groups_card(result))
	if state.has_active_cert():
		col.add_child(ModeratorCertComponents.languages_card(state))
	var detail := _answers_card()
	if detail != null:
		col.add_child(detail)
	col.add_child(UI.rule_note("Kết quả chỉ áp dụng cho các ngôn ngữ đã chọn. Thi lại sau 72 giờ nếu chưa đạt; không có phúc khảo.", "neutral"))
	UI.add_rule_link(col, app, "moderator_cert")


func _answers_card() -> Control:
	var entries: Array = paper.get("items", [])
	if entries.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Đáp án & giải thích", "%d CÂU" % entries.size(), UITokens.BRAND))
	for entry in entries:
		var options: Array = entry.get("options", [])
		var answer_index := int(entry.get("answer", 0))
		var chosen := int(answers.get(str(entry.get("key", "")), -1))
		var ok := chosen == answer_index
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(UI.status_pill("ĐÚNG" if ok else "SAI", "ok" if ok else "danger", 7))
		if bool(entry.get("mandatory", false)):
			head.add_child(UI.status_pill("BẮT BUỘC", "gold", 7))
		var prompt_label := UiKit.wrap(str(entry.get("tag", "")), 8, UiKit.MUTED)
		prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(prompt_label)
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
	_render()


# ---------------------------------------------------------------- mô phỏng

func sim_summary() -> Dictionary:
	return {
		"pass": 92.5,
		"fail": 65.0,
		"critical": 88.6
	}


func sim_tier() -> int:
	return state.tier()


func sim_toggle_language(code: String) -> void:
	_toggle_language(code)


func sim_pass() -> void:
	_apply_sim(_sim_result(42.0, 28.0, 22.5, [], T.DECISION_PASS))


func sim_fail() -> void:
	_apply_sim(_sim_result(29.0, 20.0, 16.0, [], T.DECISION_FAIL))


func sim_critical() -> void:
	_apply_sim(_sim_result(40.5, 27.6, 20.5, ["mod_eth_1"], T.DECISION_CRITICAL))


func sim_promote_2() -> void:
	state.set_tier(T.TIER_2, "12 ca liên tiếp chấm đúng, không trễ hạn")
	app.toast("Đã thăng LEVEL_2 · được xét khiếu nại cọc 100 INK.")
	_back_to_list()


func sim_promote_3() -> void:
	state.set_tier(T.TIER_3, "35 ca đúng liên tiếp ở Cấp 2")
	app.toast("Đã thăng LEVEL_3 · trọng tài khiếu nại, trọng số 1.50x.")
	_back_to_list()


func sim_suspend() -> void:
	state.suspend("Bỏ phiếu bừa 3 ca liên tiếp")
	app.toast("Đã đình chỉ chứng chỉ · SUSPENDED.")
	_back_to_list()


func sim_author() -> void:
	app.apply_account_role("author")
	mode = "list"
	_render()
	app.toast("Đang mang huy hiệu Tác giả: quyền dự thi kiểm duyệt bị khóa.")


func sim_reader() -> void:
	app.apply_account_role("reader")
	mode = "list"
	_render()
	app.toast("Đã về vai Độc giả: mở lại quyền dự thi kiểm duyệt.")


func sim_reset() -> void:
	state.reset_demo()
	selected_languages = ["vi"]
	_back_to_list()
	app.toast("Đã xoá hồ sơ chứng chỉ kiểm duyệt.")


func _apply_sim(sim: Dictionary) -> void:
	var applied := state.apply_result(sim)
	result = sim
	mode = "result"
	if bool(applied.get("activated", false)):
		app.toast("Đã cấp chứng chỉ kiểm duyệt · ngôn ngữ %s" % state.languages_text())
	else:
		app.toast("Kết quả mô phỏng: %s · khóa 72 giờ." % T.decision_label(str(sim.get("decision", ""))))
	_render()


func _sim_result(rules_points: float, funnel_points: float, ethics_points: float, mandatory_failed: Array, decision: String) -> Dictionary:
	var total := snappedf(rules_points + funnel_points + ethics_points, 0.1)
	return {
		"languages": selected_languages.duplicate(),
		"score": total,
		"groups": {
			T.GROUP_RULES: {"correct": int(round(rules_points / 45.0 * 6.0)), "total": 6, "points": rules_points, "max": 45.0},
			T.GROUP_FUNNEL: {"correct": int(round(funnel_points / 30.0 * 3.0)), "total": 3, "points": funnel_points, "max": 30.0},
			T.GROUP_ETHICS: {"correct": int(round(ethics_points / 25.0 * 3.0)), "total": 3, "points": ethics_points, "max": 25.0}
		},
		"mandatory_failed": mandatory_failed,
		"mandatory_total": 2,
		"anomaly": false,
		"decision": decision,
		"elapsed": 640
	}
