class_name MTranslatorCertView
extends Control

# Màn Chứng chỉ dịch thuật: chọn sourceLang — Đảo chiều — targetLang, xem điều
# kiện rồi mới mở bài thi 13 mục / 100 điểm cho ĐÚNG một chiều.
# Không audio, không phát INK; mỗi chiều là một chứng chỉ riêng.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")
const Cert = preload("res://scripts/certified_languages.gd")

var app: Control
var state: Variant
var page_scroll: ScrollContainer
var mode := "list"
var source_lang := T.DEFAULT_SOURCE
var target_lang := "vi"
var focus_target := ""
var selected_direction := ""
var paper: Dictionary = {}
var answers: Dictionary = {}
var answer_widgets: Dictionary = {}
var q_index := 0
var started_at := 0
var result: Dictionary = {}
var timer_label: Label


func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.translator_cert
	var focus := Cert.normalize_language(p_language)
	if not focus.is_empty() and T.is_known_language(focus):
		focus_target = focus
		if _target_allowed(focus):
			target_lang = focus
	_ensure_valid_target()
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
	if keep > 0 and mode == "list":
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


func _current_direction() -> String:
	return T.direction(source_lang, target_lang)


func _native_status(code: String) -> String:
	if state == null:
		return "NONE"
	return str(state.native_status_for(code))


func _target_allowed(code: String) -> bool:
	if state == null or code.is_empty():
		return false
	return bool(state.target_allowed(code))


func _allowed_targets() -> Array:
	if state == null:
		return []
	return state.active_native_targets()


## Chỉ targetLang có NATIVE ACTIVE mới tồn tại; nếu mất hiệu lực thì chuyển về
# ngôn ngữ hợp lệ đầu tiên, còn không có ngôn ngữ nào thì để chế độ khóa.
func _ensure_valid_target() -> void:
	var allowed := _allowed_targets()
	if allowed.is_empty():
		return
	if not allowed.has(target_lang):
		target_lang = str(allowed[0])
	_ensure_distinct()


func _ensure_distinct() -> void:
	if source_lang != target_lang:
		return
	var alt_target := _first_target(source_lang)
	if not alt_target.is_empty():
		target_lang = alt_target
		return
	var alt_source := _first_source(target_lang)
	if not alt_source.is_empty():
		source_lang = alt_source


func _guard_direction(dir_key: String) -> Dictionary:
	if state == null:
		return {"ok": false, "code": "state_unbound", "reason": "Chưa nạp hồ sơ chứng chỉ Dịch giả."}
	return state.exam_guard(dir_key)


# ---------------------------------------------------------------- danh sách

func _build_list(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Hồ sơ", func() -> void: app.go_back()))
	col.add_child(TranslatorCertComponents.header_card(app, state))
	col.add_child(_selector_card())
	if not focus_target.is_empty() and not _target_allowed(focus_target):
		col.add_child(UI.rule_note("Chưa có NATIVE ACTIVE của %s, nên ngôn ngữ này bị loại khỏi danh sách đích. Thi NATIVE %s để mở lại lựa chọn." % [T.language_label(focus_target), T.language_short(focus_target)], "warning"))
		var fix := UiKit.ghost_button("Thi NATIVE %s  ›" % T.language_short(focus_target), 10)
		fix.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		fix.pressed.connect(func() -> void: app.show_language_exam(focus_target))
		col.add_child(fix)
	var key := _current_direction()
	if key.is_empty():
		col.add_child(UI.rule_note("Ngôn ngữ nguồn và ngôn ngữ đích phải khác nhau.", "warning"))
		return
	var native := _native_status(target_lang)
	if native != "ACTIVE":
		col.add_child(TranslatorCertComponents.gate_card(
			T.language_label(target_lang),
			native == "PENDING_REVIEW",
			func() -> void: app.show_language_exam(target_lang)
		))
	else:
		var section := MobileUi.section("Chiều dịch vào %s" % T.language_label(target_lang), "%d CHIỀU" % (T.language_codes().size() - 1), Callable(), 15)
		col.add_child(section)
		for src in T.language_codes():
			var dir_key := T.direction(str(src), target_lang)
			if dir_key.is_empty():
				continue
			var meta := Bank.pair_meta(dir_key)
			meta["items"] = Bank.count_for(dir_key)
			var start_dir := dir_key
			col.add_child(TranslatorCertComponents.direction_card(
				app,
				meta,
				state,
				int(state.cooldown_remaining(dir_key)) if state != null else 0,
				_native_status(target_lang),
				func() -> void: _open_direction_sheet(dir_key),
				func() -> void: _open_direction_sheet(dir_key),
				func() -> void: app.show_language_exam(target_lang)
			))
	col.add_child(TranslatorCertComponents.structure_card())
	col.add_child(TranslatorCertComponents.rules_card())
	var ledger_card := _ledger_card()
	if ledger_card != null:
		col.add_child(ledger_card)
	col.add_child(UI.rule_note("Bài thi miễn phí, không phát INK, không audio. Đỗ chứng chỉ chỉ mở quyền ứng tuyển đúng chiều %s; chiều ngược lại phải thi riêng." % T.direction_short(key), "info"))
	UI.add_rule_link(col, app, "translator_cert")


func _selector_card() -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Chọn chiều dịch", "SOURCE → TARGET", UITokens.BRAND))
	var allowed := _allowed_targets()
	var row := UiKit.flow(8)
	var pick_source := func(code: String) -> void:
		source_lang = code
		_ensure_distinct()
		_render()
	var source_box := _language_option(source_lang, pick_source)
	row.add_child(source_box)
	var swap := UiKit.wrap_button("⇄  Đảo chiều", false, 10, 132)
	swap.pressed.connect(_swap)
	row.add_child(swap)
	var pick_target := func(code: String) -> void:
		target_lang = code
		_ensure_distinct()
		_render()
	var target_box := _language_option(target_lang, pick_target, allowed)
	row.add_child(target_box)
	col.add_child(row)
	var key := _current_direction()
	var facts := UiKit.flow(6)
	facts.add_child(UI.status_pill(T.direction_short(key), "brand", 7))
	facts.add_child(UI.status_pill("NATIVE %s" % _native_status(target_lang), "ok" if _native_status(target_lang) == "ACTIVE" else "warning", 7))
	facts.add_child(UI.status_pill("ĐÍCH HỢP LỆ %d/%d" % [allowed.size(), T.language_codes().size()], "ok" if not allowed.is_empty() else "warning", 7))
	facts.add_child(UI.status_pill("%d mục · 100 điểm" % T.EXAM_QUESTION_COUNT, "neutral", 7))
	col.add_child(facts)
	var swap_guard: Dictionary = {"ok": false, "reason": "Chưa nạp hồ sơ chứng chỉ Dịch giả."}
	if state != null:
		swap_guard = state.swap_result(key)
	var can_swap := bool(swap_guard.get("ok", false)) and source_lang != target_lang
	swap.disabled = not can_swap
	if source_lang == target_lang:
		col.add_child(UI.rule_note("Ngôn ngữ nguồn và ngôn ngữ đích phải khác nhau.", "warning"))
	elif not can_swap:
		col.add_child(UiKit.wrap("Đảo chiều đang khóa: %s chưa có NATIVE ACTIVE nên không thể thành ngôn ngữ đích. Thi NATIVE %s trước nếu muốn dịch ngược." % [T.language_label(source_lang), T.language_short(source_lang)], 9, UiKit.ACCENT))
	if allowed.size() < T.language_codes().size():
		col.add_child(UiKit.wrap("Chỉ %d/%d ngôn ngữ có NATIVE ACTIVE được chọn làm đích; các ngôn ngữ còn lại bị khóa cho tới khi thi đạt NATIVE tương ứng." % [allowed.size(), T.language_codes().size()], 9, UiKit.MUTED))
	col.add_child(UiKit.wrap("Đảo chiều đổi ngay sourceLang và targetLang, nhưng chỉ khi đích mới có NATIVE ACTIVE. Mỗi chiều là một chứng chỉ riêng: %s khác %s." % [T.direction_short(key), T.direction_short(T.swap(key))], 9, UiKit.MUTED))
	return card


func _language_option(selected: String, on_pick: Callable, codes: Variant = null) -> OptionButton:
	var button := OptionButton.new()
	button.fit_to_longest_item = true
	button.clip_text = false
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var list: Array = T.language_codes() if codes == null else (codes as Array)
	if list.is_empty():
		button.add_item("Cần NATIVE ACTIVE")
		button.disabled = true
		button.selected = 0
		return button
	var pick := 0
	for index in list.size():
		var code := str(list[index])
		button.add_item("%s · %s" % [T.language_short(code), T.language_label(code)])
		if code == selected:
			pick = index
	button.selected = pick
	button.item_selected.connect(func(index: int) -> void:
		on_pick.call(str(list[index]))
	)
	return button


func _first_target(from_code: String) -> String:
	for code in _allowed_targets():
		if str(code) != from_code:
			return str(code)
	return ""


func _first_source(for_target: String) -> String:
	for code in T.language_codes():
		if str(code) != for_target:
			return str(code)
	return T.DEFAULT_SOURCE


func _swap() -> void:
	var current := _current_direction()
	if current.is_empty():
		app.toast("Chọn hai ngôn ngữ khác nhau trước khi đảo chiều.")
		return
	if state == null:
		app.toast("Chưa nạp hồ sơ chứng chỉ Dịch giả.")
		return
	var guard: Dictionary = state.swap_result(current)
	if not bool(guard.get("ok", false)):
		app.toast(str(guard.get("reason", "Không thể đảo chiều.")))
		return
	var next := str(guard.get("direction", ""))
	source_lang = T.direction_source(next)
	target_lang = T.direction_target(next)
	_render()
	app.toast("Đã đảo chiều: %s. Đây là một chứng chỉ khác." % T.direction_short(next))


func _ledger_card() -> Control:
	if state == null:
		return null
	var rows: Array = state.ledger
	if rows.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Lịch sử chứng chỉ Dịch giả", "%d MỤC" % rows.size(), UITokens.BRAND))
	var shown := 0
	for raw in rows:
		if shown >= 5:
			break
		var entry: Dictionary = raw
		col.add_child(UiKit.wrap(str(entry.get("label", "")), 9, UiKit.INK_2))
		shown += 1
	return card


func _open_direction_sheet(dir_key: String) -> void:
	var sheet: Dictionary = app.open_sheet("Chi tiết · " + T.direction_short(dir_key), 560.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 9)
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Chứng chỉ dịch thuật", T.direction_short(dir_key), UITokens.BRAND))
	col.add_child(UiKit.wrap(T.direction_label(dir_key), 11, UiKit.INK, true))
	var status_value := str(state.status(dir_key)) if state != null else T.STATUS_NONE
	var chips := UiKit.flow(6)
	chips.add_child(UI.status_pill(T.status_label(status_value), T.status_tone(status_value), 7))
	chips.add_child(UI.status_pill("NATIVE %s" % _native_status(T.direction_target(dir_key)), "ok" if _native_status(T.direction_target(dir_key)) == "ACTIVE" else "warning", 7))
	col.add_child(chips)
	col.add_child(UiKit.wrap(T.status_long(status_value), 9, UiKit.INK_2))
	var record: Dictionary = state.record_for(dir_key) if state != null else {}
	col.add_child(UiKit.wrap("Điểm cao nhất %s/100 · %d lần thi · mã %s" % [
		CertEngine.score_text(float(record.get("best_score", 0.0))),
		int(record.get("attempts", 0)),
		str(record.get("cert_code", "—")) if not str(record.get("cert_code", "")).is_empty() else "—"
	], 9, UiKit.MUTED))
	var wait := int(state.cooldown_remaining(dir_key)) if state != null else 0
	if wait > 0:
		col.add_child(UiKit.wrap("Thi lại sau %s." % CertEngine.format_remaining(wait), 9, UiKit.ACCENT))
	col.add_child(UiKit.wrap("Đề gồm 20 mục NOVEL, 20 mục COMIC và 20 mục quy chế; mỗi lượt bốc 5 + 5 + 3 mục chưa từng làm nếu còn. Toàn bộ ngữ liệu nằm đúng chiều %s, chỉ dùng chữ, không audio." % T.direction_short(dir_key), 9, UiKit.MUTED))
	var can_start := _can_start_direction(dir_key)
	var cta := UiKit.wrap_button("Bắt đầu thi ngay" if can_start else "Chưa thể bắt đầu", can_start, 10, 230)
	cta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if can_start:
		cta.pressed.connect(func() -> void:
			app.close_sheet()
			_begin(dir_key)
		)
	col.add_child(cta)
	if not can_start:
		col.add_child(UiKit.wrap(_start_block_reason(dir_key), 9, UiKit.ACCENT))
	box.add_child(card)


## Điều kiện bắt đầu một chiều: NATIVE ACTIVE thật của ngôn ngữ đích, chưa có
# chứng chỉ ACTIVE/PENDING_REVIEW, có ngân hàng đề và hết cooldown.
func _can_start_direction(dir_key: String) -> bool:
	return bool(_guard_direction(dir_key).get("ok", false))


func _start_block_reason(dir_key: String) -> String:
	return str(_guard_direction(dir_key).get("reason", ""))


# ---------------------------------------------------------------- bài thi

func _begin(dir_key: String) -> void:
	var key := T.normalize_direction(dir_key)
	var guard := _guard_direction(key)
	if not bool(guard.get("ok", false)):
		app.toast("Không mở bài thi: " + str(guard.get("reason", "Chiều dịch không hợp lệ.")))
		_render()
		return
	selected_direction = key
	source_lang = T.direction_source(key)
	target_lang = T.direction_target(key)
	_start_exam()


func _start_exam() -> void:
	var key := T.normalize_direction(selected_direction)
	if key.is_empty():
		key = _current_direction()
	var guard := _guard_direction(key)
	if not bool(guard.get("ok", false)):
		app.toast("Không mở bài thi: " + str(guard.get("reason", "Chiều dịch không hợp lệ.")))
		selected_direction = ""
		mode = "list"
		_render()
		return
	selected_direction = key
	var seen: Array = state.seen_keys(key) if state != null else []
	var seed_value := int(state.next_seed(key)) if state != null else 20260101
	var drawn := CertEngine.draw_exam(key, seen, seed_value)
	if not bool(drawn.get("ok", false)):
		app.toast("Không bốc được đề Dịch giả cho chiều %s." % T.direction_short(key))
		return
	paper = drawn
	answers = {}
	answer_widgets = {}
	q_index = 0
	started_at = CertEngine.now_unix()
	result = {}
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
		col.add_child(UI.rule_note("Không có mục thi hợp lệ.", "danger"))
		return
	if str(item.get("group", "")) != T.GROUP_C:
		col.add_child(_source_card(item))
	col.add_child(_question_card(item))
	col.add_child(_exam_footer())


func _exam_header() -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	col.add_child(UiKit.wrap("Chứng chỉ dịch thuật", 16, UiKit.CREAM, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill("TRANSLATOR", "gold", 7))
	head.add_child(UI.status_pill(T.direction_short(selected_direction), "neutral", 7))
	head.add_child(UI.status_pill("NATIVE ACTIVE", "ok", 7))
	col.add_child(head)
	var progress := UiKit.flow(8)
	progress.add_child(UiKit.wrap("Câu %d / %d" % [q_index + 1, _question_total()], 11, UiKit.CREAM, true))
	progress.add_child(UiKit.wrap("Đạt ≥ 80/100", 9, Color(0.93, 0.89, 0.82, 0.8)))
	timer_label = UiKit.label("00:00 / 45:00", 11, UiKit.GOLD_BRIGHT)
	progress.add_child(timer_label)
	col.add_child(progress)
	var item := _current_item()
	var group := str(item.get("group", ""))
	col.add_child(UiKit.wrap("%s · %s điểm · đã trả lời %d/%d · không audio" % [T.group_short(group), CertEngine.score_text(float(item.get("points", 0.0))), _answered_total(), _question_total()], 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


## Thẻ ngữ liệu nguồn: NOVEL hoặc COMIC, nằm ở sourceLang; đích là targetLang.
func _source_card(item: Dictionary) -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var kind := str(item.get("kind", ""))
	col.add_child(UI.card_title("Thẻ ngữ liệu %s" % kind, "%s → %s" % [T.language_short(source_lang), T.language_short(target_lang)], UITokens.BRAND))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill(kind, "brand", 7))
	head.add_child(UI.status_pill(T.language_short(source_lang), "neutral", 7))
	head.add_child(UI.status_pill(T.language_short(target_lang), "gold", 7))
	col.add_child(head)
	var tag := str(item.get("tag", ""))
	if not tag.is_empty():
		col.add_child(UiKit.wrap(tag, 9, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	panel.add_child(body)
	var caption := UiKit.tracked("NGỮ LIỆU NGUỒN", 8, UiKit.GOLD)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(caption)
	var excerpt := UiKit.wrap(str(item.get("context", "")), 11, UiKit.INK, true)
	excerpt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(excerpt)
	col.add_child(panel)
	return card


func _question_card(item: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var group := str(item.get("group", ""))
	var top := UiKit.flow(6)
	top.add_child(UI.status_pill("CÂU %d/%d" % [q_index + 1, _question_total()], "neutral", 7))
	top.add_child(UI.status_pill(T.group_short(group), "brand", 7))
	top.add_child(UI.status_pill("%s điểm" % CertEngine.score_text(float(item.get("points", 0.0))), "gold", 7))
	if bool(item.get("critical", false)):
		top.add_child(UI.status_pill("ĐIỂM LIỆT", "danger", 7))
	col.add_child(top)
	var tag := str(item.get("tag", ""))
	if group == T.GROUP_C:
		col.add_child(UiKit.wrap("Quy chế dịch thuật · %s" % tag, 8, UiKit.MUTED))
	elif not tag.is_empty():
		col.add_child(UiKit.wrap("%s · thẩm định bản dịch sang %s" % [tag, T.language_label(target_lang)], 8, UiKit.MUTED))
	col.add_child(UiKit.wrap(str(item.get("prompt", "")), 11, UiKit.INK, true))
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


func _answered_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
		var key := str((entry as Dictionary).get("key", ""))
		if int(answers.get(key, -1)) >= 0:
			total += 1
	return total


func _exam_footer() -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UiKit.wrap("%d/%d mục đã trả lời · chiều %s · không audio." % [_answered_total(), _question_total(), T.direction_short(selected_direction)], 9, UiKit.INK_2))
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
	submit.pressed.connect(func() -> void: _submit_exam(false))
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


func _submit_exam(force: bool) -> void:
	if mode != "exam":
		return
	var key := T.normalize_direction(selected_direction)
	var guard := _guard_direction(key)
	if not bool(guard.get("ok", false)):
		app.toast("Không nộp bài: " + str(guard.get("reason", "Chiều dịch không hợp lệ.")))
		mode = "list"
		paper = {}
		answers = {}
		answer_widgets = {}
		result = {}
		q_index = 0
		_render()
		_scroll_top()
		return
	if not force and _answered_total() < _question_total():
		app.toast("Hãy trả lời đủ %d mục trước khi nộp." % _question_total())
		return
	selected_direction = key
	var elapsed := maxi(1, CertEngine.now_unix() - started_at)
	var graded := CertEngine.grade(paper, answers, elapsed)
	var seen_ids: Array = []
	for entry in paper.get("items", []):
		seen_ids.append(str((entry as Dictionary).get("item_id", "")))
	if state != null:
		var applied: Dictionary = state.apply_result(key, graded)
		if bool(applied.get("blocked", false)):
			app.toast("Không cấp chứng chỉ: " + str(applied.get("reason", "")))
			mode = "list"
			paper = {}
			answers = {}
			answer_widgets = {}
			result = {}
			q_index = 0
			_render()
			_scroll_top()
			return
		state.remember(key, seen_ids)
	result = graded
	mode = "result"
	if str(graded.get("decision", "")) == T.DECISION_PASS:
		app.toast("Đã cấp Chứng chỉ dịch thuật · %s · %s/100" % [T.direction_short(selected_direction), CertEngine.score_text(float(graded.get("score", 0.0)))])
	else:
		app.toast("Chưa đạt · %s · khóa thi lại 72 giờ." % T.direction_short(selected_direction))
	_render()
	_scroll_top()


# ---------------------------------------------------------------- kết quả

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Danh sách chiều dịch", _back_to_list))
	col.add_child(TranslatorCertComponents.verdict_card(
		app,
		result,
		state,
		func() -> void: app.open_translator_center("overview"),
		_back_to_list
	))
	col.add_child(TranslatorCertComponents.groups_card(result))
	var detail := _answers_card()
	if detail != null:
		col.add_child(detail)
	col.add_child(UI.rule_note("Kết quả chỉ áp cho chiều %s. Thi lại sau 72 giờ nếu chưa đạt; bài dưới 120 giây bị gắn cờ bất thường. Không phát INK, không audio." % T.direction_short(str(result.get("direction", selected_direction))), "neutral"))
	UI.add_rule_link(col, app, "translator_cert")


func _answers_card() -> Control:
	var entries: Array = paper.get("items", [])
	if entries.is_empty():
		return null
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(UI.card_title("Đáp án & giải thích", "%d MỤC" % entries.size(), UITokens.BRAND))
	var number := 0
	for entry in entries:
		number += 1
		var item: Dictionary = entry
		var key := str(item.get("key", ""))
		var chosen := int(answers.get(key, -1))
		var answer := int(item.get("answer", -1))
		var ok := chosen == answer
		var block := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 4)
		block.add_child(body)
		var head := UiKit.flow(6)
		head.add_child(UI.status_pill("MỤC %d" % number, "neutral", 7))
		head.add_child(UI.status_pill("ĐÚNG" if ok else "SAI", "ok" if ok else "danger", 7))
		head.add_child(UI.status_pill(T.group_short(str(item.get("group", ""))), "brand", 7))
		if bool(item.get("critical", false)):
			head.add_child(UI.status_pill("ĐIỂM LIỆT", "danger", 7))
		body.add_child(head)
		body.add_child(UiKit.wrap(str(item.get("prompt", "")), 9, UiKit.INK_2, true))
		body.add_child(UiKit.wrap("Bạn chọn: " + _option_text(item, chosen), 8, UiKit.INK_2))
		body.add_child(UiKit.wrap("Đáp án: " + _option_text(item, answer), 8, UiKit.OK))
		var explain := str(item.get("explain", ""))
		if not explain.is_empty():
			body.add_child(UiKit.wrap(explain, 8, UiKit.MUTED))
		col.add_child(block)
	return card


func _option_text(item: Dictionary, index: int) -> String:
	var options: Array = item.get("options", [])
	if index < 0 or index >= options.size():
		return "Chưa trả lời"
	return str(options[index])


func _back_to_list() -> void:
	mode = "list"
	result = {}
	paper = {}
	answers = {}
	_render()
	_scroll_top()


