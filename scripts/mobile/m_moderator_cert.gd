class_name MModeratorCertView
extends Control

# Màn Khảo sát năng lực kiểm duyệt (MODERATOR): 12 mục / 100 điểm.
# Danh sách chỉ mở ngôn ngữ có Chứng chỉ ngôn ngữ bản địa ACTIVE đúng mã ISO;
# bài thi một mục mỗi màn với hồ sơ NOVEL/COMIC và rubric 3 trục; kết quả chi tiết.
# Bài thi miễn phí, không phát INK, không audio.

const T = preload("res://scripts/moderator_cert_types.gd")
const CertEngine = preload("res://scripts/moderator_cert_engine.gd")
const Cert = preload("res://scripts/certified_languages.gd")

const GROUP_TITLES := {
	"rules": "A · Quy chế tố cáo & phiên bỏ phiếu",
	"economy": "B · Cọc, chia 20/80 & sổ cái INK",
	"case": "C · Hồ sơ NOVEL/COMIC · Structured Rubric"
}

var app: Control
var state: ModeratorCertState
var page_scroll: ScrollContainer
var mode := "list"
var selected_language := ""
var focus_language := ""
var paper: Dictionary = {}
var answers: Dictionary = {}
var answer_widgets: Dictionary = {}
var q_index := 0
var started_at := 0
var result: Dictionary = {}
var timer_label: Label


# Không tự mở bài thi: "Thi ngay" ở Chứng chỉ của tôi đưa về đúng trang giới
# thiệu này, người dùng xem điều kiện rồi mới bấm nút Thi ngay trên thẻ ngôn ngữ.
func build(p_app: Control, p_language: String = "") -> void:
	app = p_app
	state = app.moderator_cert
	var focus := Cert.normalize_language(p_language)
	focus_language = focus if _native_active(focus) else ""
	_render()


func _process(_delta: float) -> void:
	if mode != "exam" or timer_label == null or not is_instance_valid(timer_label):
		return
	var elapsed := maxi(0, CertEngine.now_unix() - started_at)
	timer_label.text = "%s / %s" % [CertEngine.format_clock(elapsed), CertEngine.format_clock(T.EXAM_LIMIT_SECONDS)]
	if elapsed >= T.EXAM_LIMIT_SECONDS:
		_submit_exam(true)


func _native_status(code: String) -> String:
	if state == null:
		return "NONE"
	return state.native_status_for(code)


func _native_active(code: String) -> bool:
	return not code.is_empty() and _native_status(code) == "ACTIVE"


## Chỉ các ngôn ngữ đã vượt Chứng chỉ ngôn ngữ bản địa ACTIVE mới hiện.
func _eligible_languages() -> Array:
	var out: Array = []
	for entry in T.LANGUAGES:
		var code := str((entry as Dictionary).get("code", ""))
		if _native_active(code):
			out.append(code)
	if not focus_language.is_empty() and out.has(focus_language):
		out.erase(focus_language)
		out.push_front(focus_language)
	return out


func _shortcut_language() -> String:
	var eligible := _eligible_languages()
	if not eligible.is_empty():
		return str(eligible[0])
	var ui_code := Cert.normalize_language(AppLanguage.code())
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


func _score_text(value: float) -> String:
	if absf(value - round(value)) < 0.05:
		return str(int(round(value)))
	return "%.1f" % value


# ---------------------------------------------------------------- danh sách

func _build_list(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Hồ sơ", func() -> void: app.go_back()))
	col.add_child(ModeratorCertComponents.header_card(app, state))
	var has_author: bool = app.report_center.has_author_badge()
	var has_translator: bool = app.report_center.has_translator_badge()
	var role_ok := bool(CertEngine.eligible(has_author, has_translator).get("ok", false))
	var eligible := _eligible_languages()
	if not role_ok:
		col.add_child(ModeratorCertComponents.gate_card(app))
	elif eligible.is_empty():
		col.add_child(_native_gate_card())
	else:
		col.add_child(MobileUi.section("Ngôn ngữ đủ điều kiện dự thi", "%d NGÔN NGỮ" % eligible.size(), Callable(), 15))
		for code in eligible:
			col.add_child(_language_card(str(code)))
	col.add_child(ModeratorCertComponents.structure_card())
	col.add_child(_rules_card())
	var ledger_card := _ledger_card()
	if ledger_card != null:
		col.add_child(ledger_card)
	col.add_child(UI.rule_note("Bài thi miễn phí, không phát INK và không audio. Đỗ chứng chỉ chỉ mở quyền nhận ca kiểm duyệt đúng ngôn ngữ; mọi cọc, hoàn trả, chia 20/80 và thu hồi chỉ diễn ra ở phiên kiểm duyệt thực tế trên sổ cái INK.", "info"))
	UI.add_rule_link(col, app, "moderator_cert")


func _native_gate_card() -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Chưa mở được bài thi", "CẦN NATIVE ACTIVE", UITokens.BRAND))
	col.add_child(UiKit.wrap("Chỉ ngôn ngữ đã có Chứng chỉ ngôn ngữ bản địa ACTIVE đúng mã ISO mới được hiển thị và dự thi Kiểm duyệt. Chứng chỉ đang PENDING_REVIEW tạm khóa. appLanguage chỉ đổi giao diện, không thay điều kiện này.", 10, UiKit.INK_2))
	if state != null:
		var pending: Array = state.pending_languages()
		if not pending.is_empty():
			var names: Array = []
			for code in pending:
				names.append(T.language_short(str(code)))
			col.add_child(UiKit.wrap("Đang chờ duyệt: %s." % " · ".join(PackedStringArray(names)), 9, UiKit.WARN_INK))
	var open := UiKit.wrap_button("Mở Chứng chỉ ngôn ngữ bản địa", true, 10, 220)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void: app.show_language_exam(_shortcut_language()))
	col.add_child(open)
	return card


func _language_card(code: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(13, 10, 13, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap("%s · %s" % [T.language_label(code), code.to_upper()], 13, UiKit.INK, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	head.add_child(UI.status_pill(_status_label(code), _status_tone(code), 7))
	head.add_child(UI.status_pill("NATIVE ACTIVE", "ok", 7))
	col.add_child(head)
	var row: Dictionary = state.record_for(code) if state != null else {}
	var attempts := int(row.get("attempts", 0))
	var best := float(row.get("best_score", 0.0))
	col.add_child(UiKit.wrap("Chưa thi lần nào" if attempts <= 0 else "Điểm cao nhất %s/100 · %d lần thi" % [_score_text(best), attempts], 9, UiKit.MUTED))
	var wait := state.cooldown_remaining_for(code) if state != null else 0
	if wait > 0:
		col.add_child(UiKit.wrap("Thi lại sau %s." % CertEngine.format_remaining(wait), 9, UiKit.ACCENT))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	var detail := UiKit.wrap_button("Chi tiết", false, 10, 108)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.pressed.connect(func() -> void: open_language_detail(code))
	actions.add_child(detail)
	var take := UiKit.wrap_button(_take_label(code, wait), true, 10, 150)
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.disabled = wait > 0 or state.has_active_for(code) or state.pending_for(code)
	take.pressed.connect(func() -> void: _begin_with(code))
	actions.add_child(take)
	return card


func _take_label(code: String, wait: int) -> String:
	if state == null:
		return "Thi ngay"
	if state.has_active_for(code):
		return "Đã đạt"
	if state.pending_for(code):
		return "Chờ duyệt"
	if wait > 0:
		return "Thi lại sau %s" % CertEngine.format_remaining(wait)
	return "Thi ngay"


func _status_label(code: String) -> String:
	if state == null:
		return "CHƯA THI"
	if state.has_active_for(code):
		return "ACTIVE"
	if state.pending_for(code):
		return "PENDING_REVIEW"
	if state.status_for(code) == T.STATUS_SUSPENDED:
		return "SUSPENDED"
	return "CHƯA THI"


func _status_tone(code: String) -> String:
	if state == null:
		return "neutral"
	if state.has_active_for(code):
		return "ok"
	if state.pending_for(code):
		return "warning"
	if state.status_for(code) == T.STATUS_SUSPENDED:
		return "danger"
	return "neutral"


## Trang Chi tiết đúng một ngôn ngữ: trạng thái, điểm, lịch sử, điều kiện.
func open_language_detail(code: String) -> void:
	var row: Dictionary = state.record_for(code) if state != null else {}
	var sheet: Dictionary = app.open_sheet("Chi tiết · " + T.language_label(code), 560.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 9)
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Chứng chỉ kiểm duyệt", T.language_short(code), UITokens.BRAND))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	head.add_child(UI.status_pill(_status_label(code), _status_tone(code), 7))
	head.add_child(UI.status_pill("NATIVE ACTIVE", "ok", 7))
	col.add_child(head)
	var attempts := int(row.get("attempts", 0))
	var best := float(row.get("best_score", 0.0))
	var last := float(row.get("last_score", 0.0))
	col.add_child(UiKit.wrap("Số lần thi: %d · điểm cao nhất %s/100 · lần gần nhất %s/100" % [attempts, _score_text(best), _score_text(last)], 10, UiKit.INK_2))
	var wait := state.cooldown_remaining_for(code) if state != null else 0
	col.add_child(UiKit.wrap("Thi lại sau %s." % CertEngine.format_remaining(wait) if wait > 0 else "Không còn thời gian chờ thi lại.", 9, UiKit.ACCENT if wait > 0 else UiKit.MUTED))
	var cert := str(row.get("cert_code", ""))
	var active_cert := state != null and state.has_active_for(code)
	if active_cert and not cert.is_empty():
		col.add_child(UiKit.wrap("Mã chứng chỉ: %s · cấp %s" % [cert, T.tier_short(int(row.get("tier", 0)))], 9, UiKit.OK))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.wrap("Điều kiện dự thi: Chứng chỉ ngôn ngữ bản địa ACTIVE đúng mã %s. Bài thi 12 mục / 100 điểm, đạt ≥ 80 và không sai câu điểm liệt. Miễn phí, không phát INK, không audio." % code.to_upper(), 9, UiKit.MUTED))
	box.add_child(card)


func _rules_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Quy chế chấm Khảo sát năng lực kiểm duyệt", "CODE + RUBRIC", UITokens.BRAND))
	var rules := [
		"Điều kiện: Chứng chỉ ngôn ngữ bản địa ACTIVE của đúng mã ngôn ngữ cần thi (12 mã ISO). PENDING_REVIEW tạm khóa; appLanguage không thay điều kiện.",
		"Đề 12 mục / 100 điểm: Nhóm A 5 câu × 7 điểm về quy chế tố cáo, phiên bỏ phiếu và khiếu nại; Nhóm B 5 câu × 7 điểm về cọc, chia thưởng 20/80 và sổ cái INK; Nhóm C 2 hồ sơ × 15 điểm (một NOVEL, một COMIC).",
		"Nhóm A: ngưỡng 5 độc giả trong 30 ngày; phiên 48 giờ, tối đa 1 lần gia hạn, tối thiểu 10 phiếu; chống xung đột vai trò bằng !hasAuthorBadge && !hasTranslatorBadge trên vụ việc liên quan; ẩn danh và bước dịch giả 72 giờ để Chấp nhận/Khiếu nại.",
		"Nhóm B: cọc tố cáo 20 INK; cọc khiếu nại 100 INK; chia 20% cho tố cáo đúng và 80% cho kiểm duyệt đúng theo trọng số cấp bậc, tách bạch với hoàn trả mở khóa chương cho độc giả; cọc tác phẩm 1.000 INK khóa 90 ngày; thu hồi vi phạm từ 4 nguồn thực có kèm trạng thái chờ đối soát bổ sung; 100 INK = 1 Pi, tuyệt đối không in INK ảo.",
		"Nhóm C: Structured Rubric 3 tiêu chí (độ xác thực bằng chứng; mức độ vi phạm & tính độc lập, không xung đột vai trò; phán quyết xử lý), mỗi tiêu chí 5 điểm. Code đối chiếu rubric chuẩn, không chấm cảm tính.",
		"Điểm liệt: lộ ẩn danh, bỏ qua xung đột vai trò, hoặc ủng hộ in INK ảo. Sai một câu điểm liệt là trượt dù tổng điểm cao.",
		"Ngưỡng đạt: tổng ≥ 80/100 và không sai câu điểm liệt. Đạt cập nhật chứng chỉ MODERATOR (ACTIVE, hoặc PENDING_REVIEW nếu bật hậu kiểm) cho đúng ngôn ngữ; trượt chờ 72 giờ.",
		"Bài thi sát hạch tách khỏi phiên kiểm duyệt thực tế: các con số cọc, hoàn trả, chia thưởng và thu hồi trong đề chỉ kiểm tra hiểu quy chế. Phiên thật lấy tiền từ số dư INK thực có trên Ví 3 phần và Lịch sử biến động số dư."
	]
	for rule in rules:
		col.add_child(UiKit.wrap("• " + str(rule), 9, UiKit.INK_2))
	return card


func _ledger_card() -> Control:
	if state == null or state.ledger.is_empty():
		return null
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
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

func _begin_with(code: String) -> void:
	if not _native_active(code):
		app.toast("Cần Chứng chỉ ngôn ngữ bản địa ACTIVE của %s trước khi thi Kiểm duyệt." % T.language_short(code))
		_render()
		return
	var has_author: bool = app.report_center.has_author_badge()
	var has_translator: bool = app.report_center.has_translator_badge()
	var block := state.start_block_reason_for(code, has_author, has_translator)
	if not block.is_empty():
		app.toast(block)
		_render()
		return
	selected_language = code
	_start_exam()


func _start_exam() -> void:
	if not _native_active(selected_language):
		app.toast("Chỉ ngôn ngữ có Chứng chỉ ngôn ngữ bản địa ACTIVE mới được thi.")
		_render()
		return
	var wait := state.cooldown_remaining_for(selected_language)
	if wait > 0:
		app.toast("Còn %s nữa mới được thi lại." % CertEngine.format_remaining(wait))
		_render()
		return
	var paper_seed := absi(state.next_seed() + selected_language.hash())
	var drawn := CertEngine.draw_exam([selected_language], state.seen_items(selected_language), paper_seed)
	if not bool(drawn.get("ok", false)):
		app.toast("Không bốc được đề MODERATOR cho %s." % T.language_short(selected_language))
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
	if str(item.get("group", "")) == T.GROUP_C:
		col.add_child(_dossier_card(item))
	col.add_child(_question_card(item))
	col.add_child(_exam_footer())


func _exam_header() -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	col.add_child(UiKit.wrap("Chứng chỉ kiểm duyệt", 16, UiKit.CREAM, true))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill("MODERATOR", "gold", 7))
	head.add_child(UI.status_pill(T.language_label(selected_language), "neutral", 7))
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
	col.add_child(UiKit.wrap("%s · %s điểm · đã trả lời %d/%d · không audio" % [T.group_short(group), _score_text(float(item.get("points", 0.0))), _answered_total(), _question_total()], 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


## Hồ sơ vụ việc NOVEL/COMIC: loại, tiêu đề, trích đoạn và ghi chú.
func _dossier_card(item: Dictionary) -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var kind := str(item.get("kind", T.CASE_KIND_NOVEL))
	col.add_child(UI.card_title("Hồ sơ vụ việc", "%s · %s" % [kind, T.language_short(selected_language)], UITokens.BRAND))
	var head := UiKit.flow(6)
	head.add_child(UI.status_pill(kind, "brand", 7))
	head.add_child(UI.status_pill(T.group_short(T.GROUP_C), "neutral", 7))
	col.add_child(head)
	var title := str(item.get("title", ""))
	if not title.is_empty():
		col.add_child(UiKit.wrap(title, 12, UiKit.INK, true))
	var tag := str(item.get("tag", ""))
	if not tag.is_empty():
		col.add_child(UiKit.wrap(tag, 9, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	panel.add_child(body)
	var caption := UiKit.tracked("TRÍCH ĐOẠN", 8, UiKit.GOLD)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(caption)
	var excerpt := UiKit.wrap(str(item.get("context", "")), 11, UiKit.INK, true)
	excerpt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(excerpt)
	col.add_child(panel)
	var note := str(item.get("note", ""))
	if not note.is_empty():
		col.add_child(UiKit.wrap("Ghi chú: " + note, 9, UiKit.MUTED))
	return card


func _question_card(item: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var group := str(item.get("group", ""))
	var top := UiKit.flow(6)
	top.add_child(UI.status_pill("CÂU %d/%d" % [q_index + 1, _question_total()], "neutral", 7))
	top.add_child(UI.status_pill(T.group_short(group), "brand", 7))
	top.add_child(UI.status_pill("%s điểm" % _score_text(float(item.get("points", 0.0))), "gold", 7))
	if bool(item.get("critical", false)):
		top.add_child(UI.status_pill("ĐIỂM LIỆT", "danger", 7))
	col.add_child(top)
	var tag := str(item.get("tag", ""))
	var tag_line := "%s · %s" % [T.language_short(selected_language), tag] if not tag.is_empty() else T.language_short(selected_language)
	col.add_child(UiKit.wrap(tag_line, 8, UiKit.MUTED))
	if group != T.GROUP_C:
		col.add_child(UiKit.wrap("“" + str(item.get("context", "")) + "”", 11, UiKit.INK, true))
		var note := str(item.get("note", ""))
		if not note.is_empty():
			col.add_child(UiKit.wrap(note, 8, UiKit.MUTED))
	col.add_child(UiKit.wrap(str(item.get("prompt", "")), 11, UiKit.INK, true))
	if group == T.GROUP_C:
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


func _rubric_values(key: String) -> Array:
	var raw: Variant = answers.get(key, null)
	if typeof(raw) != TYPE_ARRAY:
		return [-1, -1, -1]
	var arr: Array = raw
	if arr.size() != T.RUBRIC_CRITERIA:
		return [-1, -1, -1]
	return arr


func _rubric_panel(item: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	var key := str(item.get("key", ""))
	var criteria: Array = item.get("criteria", [])
	var current := _rubric_values(key)
	if int(current[0]) < 0 and int(current[1]) < 0 and int(current[2]) < 0:
		answers[key] = [-1, -1, -1]
	var rows_widgets: Array = []
	for axis_index in criteria.size():
		var criterion: Dictionary = criteria[axis_index]
		var block := UiKit.panel(UiKit.PAPER_DEEP, 10, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var axis_col := VBoxContainer.new()
		axis_col.add_theme_constant_override("separation", 5)
		block.add_child(axis_col)
		axis_col.add_child(UiKit.wrap("%d. %s" % [axis_index + 1, str(criterion.get("label", ""))], 10, UiKit.INK, true))
		axis_col.add_child(UiKit.wrap(str(criterion.get("prompt", "")), 9, UiKit.INK_2))
		var choices: Array = criterion.get("options", [])
		var row_buttons: Array = []
		for choice_index in choices.size():
			var c_index := choice_index
			var a_index := axis_index
			var button := _option_button(str(choices[choice_index]), int(current[axis_index]) == c_index)
			button.pressed.connect(func() -> void: _choose_rubric(key, a_index, c_index))
			row_buttons.append(button)
			axis_col.add_child(button)
		rows_widgets.append(row_buttons)
		col.add_child(block)
	answer_widgets[key] = rows_widgets
	col.add_child(UiKit.wrap("Mỗi tiêu chí 5 điểm. Cả 3 tiêu chí phải khớp rubric chuẩn để đạt 15 điểm mục này.", 8, UiKit.MUTED))
	return col


func _choose_rubric(key: String, axis: int, choice: int) -> void:
	var current := _rubric_values(key)
	var updated: Array = current.duplicate()
	updated[axis] = choice
	answers[key] = updated
	var rows: Array = answer_widgets.get(key, [])
	for row_index in rows.size():
		var buttons: Array = rows[row_index]
		for i in buttons.size():
			UiKit.set_chip_state(buttons[i], int(updated[row_index]) == i)


func _answered_total() -> int:
	var total := 0
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		var key := str(item.get("key", ""))
		if str(item.get("group", "")) == T.GROUP_C:
			var row := _rubric_values(key)
			if int(row[0]) >= 0 and int(row[1]) >= 0 and int(row[2]) >= 0:
				total += 1
		elif int(answers.get(key, -1)) >= 0:
			total += 1
	return total


func _exam_footer() -> Control:
	var card := UI.card(Vector4(14, 12, 14, 12), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UiKit.wrap("%d/%d mục đã trả lời · bài thi không có audio." % [_answered_total(), _question_total()], 9, UiKit.INK_2))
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
	if not force and _answered_total() < _question_total():
		app.toast("Hãy trả lời đủ %d mục, gồm cả 3 tiêu chí của mỗi hồ sơ." % _question_total())
		return
	var elapsed := maxi(1, CertEngine.now_unix() - started_at)
	var graded := CertEngine.grade(paper, answers, elapsed)
	var seen_ids: Array = []
	for entry in paper.get("items", []):
		seen_ids.append(str((entry as Dictionary).get("item_id", "")))
	state.remember(seen_ids)
	var applied := state.apply_result_for(selected_language, graded)
	result = graded.duplicate(true)
	result["applied"] = applied
	mode = "result"
	if bool(applied.get("activated", false)):
		app.toast("Đã cấp Chứng chỉ kiểm duyệt · %s · %s" % [T.language_short(selected_language), str(applied.get("status", ""))])
	elif bool(applied.get("blocked", false)):
		app.toast("Chưa cấp chứng chỉ: " + str(applied.get("reason", "")))
	else:
		app.toast("Chưa đạt · %s · khóa thi lại 72 giờ." % T.language_short(selected_language))
	_render()
	_scroll_top()


# ---------------------------------------------------------------- kết quả

func _build_result(col: VBoxContainer) -> void:
	col.add_child(_back_row("‹  Danh sách bài thi", _back_to_list))
	col.add_child(ModeratorCertComponents.verdict_card(app, result, state, func() -> void: app.open_report_center(), _back_to_list))
	col.add_child(ModeratorCertComponents.groups_card(result))
	if state != null and state.has_active_cert():
		col.add_child(ModeratorCertComponents.languages_card(state))
	var detail := _answers_card()
	if detail != null:
		col.add_child(detail)
	col.add_child(UI.rule_note("Kết quả chỉ áp cho ngôn ngữ %s. Thi lại sau 72 giờ nếu chưa đạt; bài dưới 90 giây bị gắn cờ bất thường. Không phát INK, không audio." % T.language_short(selected_language), "neutral"))
	UI.add_rule_link(col, app, "moderator_cert")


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
		var ok := _item_correct(item)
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
		var tag := str(item.get("tag", ""))
		if not tag.is_empty():
			body.add_child(UiKit.wrap(tag, 8, UiKit.MUTED))
		body.add_child(UiKit.wrap(str(item.get("prompt", "")), 9, UiKit.INK_2, true))
		if str(item.get("group", "")) == T.GROUP_C:
			_append_rubric_answer(body, item)
		else:
			body.add_child(UiKit.wrap("Bạn chọn: " + _option_text(item, int(answers.get(key, -1))), 8, UiKit.INK_2))
			body.add_child(UiKit.wrap("Đáp án: " + _option_text(item, int(item.get("answer", -1))), 8, UiKit.OK))
		var explain := str(item.get("explain", ""))
		if not explain.is_empty():
			body.add_child(UiKit.wrap(explain, 8, UiKit.MUTED))
		col.add_child(block)
	return card


func _append_rubric_answer(body: VBoxContainer, item: Dictionary) -> void:
	var key := str(item.get("key", ""))
	var chosen := _rubric_values(key)
	var criteria: Array = item.get("criteria", [])
	for index in criteria.size():
		var criterion: Dictionary = criteria[index]
		var options: Array = criterion.get("options", [])
		var pick := int(chosen[index]) if index < chosen.size() else -1
		var expected := int(criterion.get("answer", -1))
		var pick_text := str(options[pick]) if pick >= 0 and pick < options.size() else "Chưa trả lời"
		var key_text := str(options[expected]) if expected >= 0 and expected < options.size() else "—"
		body.add_child(UiKit.wrap("%s · bạn chọn: %s" % [str(criterion.get("label", "")), pick_text], 8, UiKit.INK_2))
		body.add_child(UiKit.wrap("Rubric chuẩn: " + key_text, 8, UiKit.OK))


func _option_text(item: Dictionary, index: int) -> String:
	var options: Array = item.get("options", [])
	if index < 0 or index >= options.size():
		return "Chưa trả lời"
	return str(options[index])


func _item_correct(item: Dictionary) -> bool:
	var key := str(item.get("key", ""))
	if str(item.get("group", "")) == T.GROUP_C:
		var chosen := _rubric_values(key)
		var criteria: Array = item.get("criteria", [])
		if criteria.size() != T.RUBRIC_CRITERIA:
			return false
		for index in criteria.size():
			if int(chosen[index]) != int((criteria[index] as Dictionary).get("answer", -1)):
				return false
		return true
	return int(answers.get(key, -1)) == int(item.get("answer", -1))


func _back_to_list() -> void:
	mode = "list"
	result = {}
	paper = {}
	answers = {}
	answer_widgets = {}
	q_index = 0
	_render()
	_scroll_top()
