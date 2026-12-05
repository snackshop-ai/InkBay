class_name TranslatorCertComponents
extends RefCounted

# Khối giao diện của màn Chứng chỉ dịch thuật theo TỪNG CHIỀU.
# Bảng màu INKBAY: PINE / CREAM / GOLD / PAPER. Không audio, không ellipsis.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")
const AssessTypes = preload("res://scripts/assessment_types.gd")


static func header_card(_app: Control, state: Variant) -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var head := UiKit.flow(8)
	head.add_child(UiKit.wrap("Chứng chỉ dịch thuật", 20, UiKit.CREAM, true))
	head.add_child(UI.status_pill("MIỄN PHÍ", "gold", 7))
	col.add_child(head)
	col.add_child(UiKit.wrap("Thi theo đúng một chiều: sourceLang → targetLang. Đạt 80/100 và không sai câu điểm liệt mới có chứng chỉ cho chiều đó; chiều ngược lại phải thi riêng.", 10, Color(0.93, 0.9, 0.84, 0.86)))
	var stats := UiKit.flow(14)
	stats.add_child(_hero_stat("CHIỀU HỢP LỆ", "132", UiKit.CREAM))
	stats.add_child(_hero_stat("ĐANG ACTIVE", str(state.active_pairs().size()) if state != null else "0", UiKit.GOLD_BRIGHT))
	stats.add_child(_hero_stat("THI LẠI", "72 giờ", UiKit.CREAM))
	col.add_child(stats)
	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))
	col.add_child(UiKit.wrap("13 mục · 100 điểm · chỉ văn bản NOVEL và COMIC, không audio. Bài thi không phát INK và không in INK thưởng.", 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


static func _hero_stat(caption: String, value: String, tint: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(88, 0)
	box.add_theme_constant_override("separation", 1)
	var value_label := UiKit.wrap(value, 16, tint, true)
	box.add_child(value_label)
	box.add_child(UiKit.wrap(caption, 7, Color(0.88, 0.85, 0.78, 0.62)))
	return box


static func gate_card(target_label: String, pending: bool, on_language_exam: Callable) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Chưa mở được chiều dịch này", "CẦN NATIVE ACTIVE", UITokens.BRAND))
	if pending:
		col.add_child(UiKit.wrap("Bài đánh giá ngôn ngữ %s đang chờ duyệt: tạm khóa mở bài thi Dịch giả cho tới khi được duyệt." % target_label, 10, UiKit.WARN_INK))
	else:
		col.add_child(UiKit.wrap("Cần Chứng chỉ ngôn ngữ bản địa ACTIVE của %s trước khi thi dịch vào ngôn ngữ đó. appLanguage chỉ điều khiển giao diện, không thay điều kiện này." % target_label, 10, UiKit.INK_2))
	if on_language_exam.is_valid():
		var open := UiKit.wrap_button("Mở Chứng chỉ ngôn ngữ bản địa", false, 10, 220)
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.pressed.connect(on_language_exam)
		col.add_child(open)
	return card


static func structure_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Cấu trúc 13 mục · 100 điểm", "35 · 35 · 30", UITokens.BRAND))
	for group in T.GROUP_ORDER:
		var row := UiKit.flow(8)
		row.add_child(UI.status_pill("%d điểm" % T.group_weight(group), "brand", 8))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(160, 0)
		text.add_child(UiKit.wrap(T.group_label(group), 10, UiKit.INK))
		text.add_child(UiKit.wrap("%d mục × %s điểm · %s" % [T.group_count(group), CertEngine.score_text(T.group_points(group)), T.group_hint(group)], 8, UiKit.MUTED))
		row.add_child(text)
		col.add_child(row)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.wrap("Chấm tự động bằng code + Structured Rubric: mỗi mục đúng trọn điểm, sai 0 điểm. Câu điểm liệt: sai chiều dịch, sai quy định 1 dịch giả / 1 ngôn ngữ / 1 tác phẩm hoặc đồng ý in INK ảo.", 9, UiKit.INK_2))
	return card


static func direction_card(app: Control, meta: Dictionary, state: Variant, cooldown: int, native_status: String,
		on_start: Callable, on_detail: Callable, on_language_exam: Callable) -> Control:
	var key := str(meta.get("code", ""))
	var card := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(13, 10, 13, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap(str(meta.get("short", key)), 14, UiKit.INK, true))
	col.add_child(UiKit.wrap(str(meta.get("label", key)), 9, UiKit.MUTED))
	var status_value := str(state.status(key)) if state != null else T.STATUS_NONE
	var chips := UiKit.flow(6)
	chips.add_child(UI.status_pill(T.status_label(status_value), T.status_tone(status_value), 7))
	chips.add_child(UI.status_pill("NATIVE " + (native_status if not native_status.is_empty() else "NONE"), "ok" if native_status == "ACTIVE" else "warning", 7))
	chips.add_child(UI.status_pill("%d/%d mục" % [int(meta.get("items", 60)), 60], "neutral", 7))
	col.add_child(chips)
	var attempts := int(state.attempts(key)) if state != null else 0
	var best := float(state.best_score(key)) if state != null else 0.0
	col.add_child(UiKit.wrap("Chưa thi lần nào" if attempts <= 0 else "Điểm cao nhất %s/100 · %d lần thi" % [CertEngine.score_text(best), attempts], 9, UiKit.MUTED))
	if cooldown > 0:
		col.add_child(UiKit.wrap("Thi lại sau %s." % CertEngine.format_remaining(cooldown), 9, UiKit.ACCENT))
	var actions := UiKit.flow(8)
	var detail := UiKit.wrap_button("Chi tiết", false, 10, 108)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.pressed.connect(on_detail)
	actions.add_child(detail)
	var ready := native_status == "ACTIVE" and cooldown <= 0 and status_value != T.STATUS_ACTIVE and status_value != T.STATUS_PENDING_REVIEW
	var take_label := "Thi ngay"
	if status_value == T.STATUS_ACTIVE:
		take_label = "Đã đạt"
	elif status_value == T.STATUS_PENDING_REVIEW:
		take_label = "Chờ duyệt"
	elif cooldown > 0:
		take_label = "Thi lại sau %s" % CertEngine.format_remaining(cooldown)
	elif native_status != "ACTIVE":
		take_label = "Cần NATIVE"
	var take := UiKit.wrap_button(take_label, true, 10, 150)
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.disabled = not ready
	if ready:
		take.pressed.connect(on_start)
	elif native_status != "ACTIVE" and on_language_exam.is_valid():
		take.pressed.connect(on_language_exam)
	actions.add_child(take)
	col.add_child(actions)
	return card


static func rules_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Quy chế dịch thuật thực tế", "TÁCH KHỎI BÀI THI", UITokens.BRAND))
	var lines := [
		"1 dịch giả / 1 ngôn ngữ / 1 tác phẩm; cọc ứng viên 200 INK, phiên đánh giá 10 ngày.",
		"Người dịch được ẩn danh; người đánh giá cọc 2 INK mỗi lượt, mất 2 INK nếu đánh giá sơ sài. Quỹ (200 + 2N) INK chỉ lấy từ nguồn thực có, chia theo trọng số tầng.",
		"Mở khóa chương trả phí: 90% cho tác giả/dịch giả (khóa 90 ngày) + 1% người mời trích từ 10% phí nền tảng + 9% nền tảng = 100%.",
		"100 INK = 1 Pi là tỷ giá sàn; không in INK ảo, không token nền tảng, không launchpad, không audio."
	]
	for line in lines:
		col.add_child(UiKit.wrap(line, 9, UiKit.INK_2))
	col.add_child(UiKit.wrap("Các con số trên chỉ kiểm tra hiểu quy chế trong bài thi; cọc, hoàn trả và chia thưởng thật chỉ chạy trong phiên dịch thực tế trên sổ cái INK.", 8, UiKit.MUTED))
	return card


static func verdict_card(_app: Control, result: Dictionary, state: Variant, on_center: Callable, on_back: Callable) -> Control:
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var passed := decision == T.DECISION_PASS
	var card := UiKit.panel(UITokens.SURFACE_DARK if passed else UITokens.SURFACE, UITokens.R_LG, UITokens.SURFACE_DARK_LINE, 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var top := UiKit.flow(8)
	top.add_child(UiKit.label("KẾT QUẢ THI", 8, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	top.add_child(UI.status_pill(T.decision_label(decision), "ok" if passed else ("warning" if decision == T.DECISION_ANOMALY else "danger"), 8))
	col.add_child(top)
	var score_row := UiKit.flow(6)
	score_row.add_child(UiKit.label(CertEngine.score_text(float(result.get("score", 0.0))), 34, UiKit.CREAM if passed else UiKit.INK, true))
	score_row.add_child(UiKit.wrap("/100", 12, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	col.add_child(score_row)
	var key := str(result.get("direction", ""))
	col.add_child(UiKit.wrap(T.direction_label(key), 11, UiKit.CREAM if passed else UiKit.INK, true))
	var active: bool = state != null and state.status(key) == T.STATUS_ACTIVE
	var note := ""
	if active:
		note = "Chứng chỉ %s đã cấp cho đúng chiều %s." % [state.cert_code(key), T.direction_short(key)]
	elif passed:
		note = "Bài đạt ngưỡng nhưng chưa cấp chứng chỉ cho chiều %s; kiểm tra lại điều kiện NATIVE ACTIVE của ngôn ngữ đích." % T.direction_short(key)
	else:
		note = "Thi lại sau 72 giờ. Điểm cao nhất vẫn lưu riêng cho chiều %s; chiều ngược lại là chứng chỉ khác." % T.direction_short(key)
	col.add_child(UiKit.wrap(note, 10, Color(0.92, 0.9, 0.85, 0.85) if active else UiKit.INK_2))
	var cta := UiKit.wrap_button("Vào Trung tâm dịch thuật" if active else "Về danh sách chiều dịch", active, 10, 220)
	cta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cta.pressed.connect(on_center if active else on_back)
	col.add_child(cta)
	return card


static func groups_card(result: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Điểm từng nhóm", "%s/100" % CertEngine.score_text(float(result.get("score", 0.0))), UITokens.BRAND))
	var groups: Dictionary = result.get("groups", {})
	for group in T.GROUP_ORDER:
		var row: Dictionary = groups.get(group, {})
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 2)
		block.add_child(UiKit.wrap(T.group_label(group), 9, UiKit.INK_2))
		var facts := UiKit.flow(8)
		facts.add_child(UiKit.label("%s/%d điểm" % [CertEngine.score_text(float(row.get("points", 0.0))), T.group_weight(group)], 12, UiKit.INK, true))
		facts.add_child(UiKit.wrap("%d/%d mục đúng" % [int(row.get("correct", 0)), int(row.get("total", 0))], 9, UiKit.MUTED))
		block.add_child(facts)
		col.add_child(block)
	if not (result.get("critical_failed", []) as Array).is_empty():
		col.add_child(UI.notice("Sai câu điểm liệt: %s." % ", ".join(PackedStringArray(result.get("critical_failed", []))), "violation"))
	return card


