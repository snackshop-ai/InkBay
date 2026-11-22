class_name TranslatorCertComponents
extends RefCounted

# Các khối giao diện của màn Chứng chỉ Dịch giả Ngôn ngữ.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")


static func header_card(app: Control, state: TranslatorCertState) -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Chứng chỉ Dịch giả", 20, UiKit.CREAM, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.tracked("MIỄN PHÍ", 8, UiKit.GOLD_BRIGHT, 1))
	col.add_child(head)
	col.add_child(UiKit.wrap("Thi theo từng cặp ngôn ngữ. Đạt 80/100 và không dính điểm liệt thì chứng chỉ có hiệu lực đúng cặp đã thi; huy hiệu Dịch giả và quyền ứng tuyển do chứng chỉ thật quyết định.", 10, Color(0.93, 0.9, 0.84, 0.86)))
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 12)
	stat_row.add_child(_hero_stat("CẶP ĐANG MỞ", "%d" % _open_pair_count(), UiKit.CREAM))
	stat_row.add_child(_hero_stat("ACTIVE", "%d" % state.active_pairs().size(), UiKit.GOLD_BRIGHT))
	stat_row.add_child(_hero_stat("THI LẠI", "72 giờ", UiKit.CREAM))
	col.add_child(stat_row)
	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))
	col.add_child(UiKit.wrap("Không phát INK thưởng khi đỗ. Bài thi hoàn toàn miễn phí; chỉ giới hạn thời gian chờ sau lần trượt.", 9, Color(0.9, 0.87, 0.8, 0.7)))
	return card


static func _open_pair_count() -> int:
	var total := 0
	for entry in Bank.pairs():
		if bool(entry.get("open", false)):
			total += 1
	return total


static func _hero_stat(caption: String, value: String, tint: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label(value, 16, tint, true))
	box.add_child(UiKit.label(caption, 7, Color(0.88, 0.85, 0.78, 0.62)))
	return box


static func pair_card(pair_meta: Dictionary, record: Dictionary, cooldown: int, on_start: Callable, on_center: Callable) -> Control:
	var pair := str(pair_meta.get("code", ""))
	var status := str(record.get("status", T.STATUS_NONE))
	var is_open := bool(pair_meta.get("open", false))
	var card := UI.card(Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label(str(pair_meta.get("short", T.pair_short(pair))), 17, UiKit.INK, true))
	top.add_child(UiKit.spacer())
	if is_open:
		top.add_child(UI.status_pill(T.status_label(status), T.status_tone(status), 8))
	else:
		top.add_child(UI.status_pill("CHƯA MỞ ĐỀ", "locked", 8))
	col.add_child(top)
	col.add_child(UiKit.wrap(str(pair_meta.get("label", "")) + " · " + str(pair_meta.get("note", "")), 9, UiKit.MUTED))

	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 14)
	facts.add_child(_fact("Điểm cao nhất", "%s/100" % UiKit.token(float(record.get("best_score", 0.0))) if int(record.get("attempts", 0)) > 0 else "—"))
	facts.add_child(_fact("Số lần thi", str(int(record.get("attempts", 0)))))
	if not str(record.get("cert_code", "")).is_empty():
		facts.add_child(_fact("Mã chứng chỉ", str(record.get("cert_code", ""))))
	col.add_child(facts)

	if cooldown > 0:
		col.add_child(UI.countdown("Thi lại sau %s" % CertEngine.format_remaining(cooldown), "lần trượt gần nhất"))
	elif str(status) == T.STATUS_PROBATION or str(status) == T.STATUS_REVOKED:
		col.add_child(UiKit.wrap(T.status_long(status), 9, UiKit.WARN_INK))
	elif str(status) == T.STATUS_ACTIVE:
		col.add_child(UiKit.wrap(T.status_long(status), 9, UiKit.OK))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var start := UiKit.button("Bắt đầu thi", false, 10)
	start.custom_minimum_size = Vector2(0, 34)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.disabled = (not is_open) or cooldown > 0
	start.pressed.connect(on_start)
	actions.add_child(start)
	if str(status) == T.STATUS_ACTIVE:
		var center := UiKit.cream_button("Trung tâm Dịch giả", 9)
		center.custom_minimum_size = Vector2(0, 34)
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.pressed.connect(on_center)
		actions.add_child(center)
	col.add_child(actions)
	return card


static func _fact(caption: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiKit.label(caption.to_upper(), 7, UiKit.MUTED))
	box.add_child(UiKit.label(value, 11, UiKit.INK, true))
	return box


static func rules_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Cấu trúc bài thi", "35 · 25 · 40", UITokens.BRAND))
	for part in T.PART_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var weight := UI.status_pill("%d%%" % T.part_weight(part), "brand", 8)
		row.add_child(weight)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UiKit.label(str(T.PART_LABELS.get(part, "")), 10, UiKit.INK))
		text.add_child(UiKit.wrap(str(T.PART_HINTS.get(part, "")), 8, UiKit.MUTED))
		row.add_child(text)
		col.add_child(row)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.tracked("RUBRIC PHẦN 3 · MỖI TIÊU CHÍ 0–25", 8, UiKit.MUTED))
	for key in T.RUBRIC_ORDER:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiKit.label("•", 9, UiKit.GOLD))
		line.add_child(UiKit.label(str(T.RUBRIC_LABELS.get(key, "")), 9, UiKit.INK_2))
		col.add_child(line)
	col.add_child(UiKit.wrap("Đạt: tổng ≥ 80/100 và hai tiêu chí Sát nghĩa, Không dịch máy đều trên 12/25. Tổng 75–79 không dính điểm liệt sẽ chuyển ẩn danh cho Nhóm Thẩm định Ngôn ngữ Bậc 2–3 (độc giả thuần túy) chấm chéo.", 9, UiKit.INK_2))
	return card


static func parts_card(result: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Điểm từng phần", "%s/100" % UiKit.token(float(result.get("score", 0.0))), UITokens.BRAND))
	var parts: Dictionary = result.get("parts", {})
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for part in T.PART_ORDER:
		var data: Dictionary = parts.get(part, {})
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 1)
		box.add_child(UiKit.label(str(T.PART_SHORT.get(part, "")).to_upper(), 7, UiKit.MUTED))
		box.add_child(UiKit.label("%s/%d" % [UiKit.token(float(data.get("points", 0.0))), int(data.get("max", 0))], 14, UiKit.INK, true))
		if part != T.PART_PRACTICE:
			box.add_child(UiKit.label("%d/%d câu đúng" % [int(data.get("correct", 0)), int(data.get("total", 0))], 7, UiKit.MUTED))
		else:
			box.add_child(UiKit.label("Rubric %d/100" % int(data.get("rubric_total", 0)), 7, UiKit.MUTED))
		row.add_child(box)
	col.add_child(row)
	return card


static func rubric_card(result: Dictionary) -> Control:
	var rubric: Dictionary = result.get("rubric", {})
	var scores: Dictionary = rubric.get("scores", {})
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var critical := bool(result.get("critical", false))
	col.add_child(UI.card_title("Rubric 4 tiêu chí · Phần 3", "ĐIỂM LIỆT ≤ 12" if critical else "TỔNG %d/100" % int(rubric.get("total", 0)), UITokens.DANGER if critical else UITokens.BRAND))
	for key in T.RUBRIC_ORDER:
		var value := int(scores.get(key, 0))
		var is_critical := T.CRITICAL_CRITERIA.has(key)
		var tint := UiKit.INK
		if is_critical and value <= T.CRITICAL_LIMIT:
			tint = UiKit.ACCENT
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var name_label := UiKit.label(str(T.RUBRIC_LABELS.get(key, "")), 10, tint)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_label)
		head.add_child(UiKit.label("%d/25" % value, 10, tint, true))
		col.add_child(head)
		col.add_child(UiKit.progress(float(value), 25.0, UiKit.ACCENT if (is_critical and value <= T.CRITICAL_LIMIT) else UiKit.GOLD, 5))
		col.add_child(UiKit.wrap(str(T.RUBRIC_HINTS.get(key, "")), 8, UiKit.MUTED))
	if critical:
		col.add_child(UI.notice("Điểm liệt: một trong hai tiêu chí Sát nghĩa hoặc Không dịch máy không vượt 12/25, nên bài không đạt dù tổng điểm có thể cao.", "violation"))
	var flags: Array = rubric.get("flags", [])
	if not flags.is_empty():
		col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(UiKit.tracked("GHI NHẬN TỰ ĐỘNG", 8, UiKit.MUTED))
		for flag in flags:
			col.add_child(UiKit.wrap("• " + str(flag), 9, UiKit.INK_2))
	return card


static func reviewers_card(result: Dictionary) -> Control:
	var reviewers: Array = result.get("reviewers", [])
	if reviewers.is_empty():
		return null
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Thẩm định chéo ẩn danh", "BẬC 2–3 · THUẦN ĐỘC GIẢ", UITokens.BRAND))
	col.add_child(UiKit.wrap("Bài trong vùng biên 75–79 được chuyển tới Nhóm Thẩm định Ngôn ngữ không có huy hiệu Tác giả/Dịch giả. Không ai biết danh tính ứng viên.", 9, UiKit.INK_2))
	for reviewer in reviewers:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.label(str(reviewer.get("code", "LA-XXX")), 10, UiKit.INK, true))
		row.add_child(UiKit.spacer())
		row.add_child(UI.status_pill("BẬC %d" % int(reviewer.get("tier", 2)), "info", 7))
		row.add_child(UiKit.label("%d/100" % int(reviewer.get("total", 0)), 10, UiKit.INK, true))
		col.add_child(row)
	if result.has("panel"):
		var panel: Dictionary = result.get("panel", {})
		col.add_child(UiKit.vline(1, UiKit.LINE))
		col.add_child(UiKit.label("Điểm chốt sau thẩm định: %s/100" % UiKit.token(float(panel.get("score", 0.0))), 10, UiKit.INK, true))
	return card


static func verdict_card(app: Control, result: Dictionary, state: TranslatorCertState, on_center: Callable, on_back: Callable) -> Control:
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var tone := "ok" if decision in [T.DECISION_PASS, T.DECISION_PANEL_PASS] else "danger"
	if decision == T.DECISION_BORDERLINE:
		tone = "info"
	elif decision == T.DECISION_ANOMALY:
		tone = "warning"
	var card := UiKit.panel(UITokens.SURFACE_DARK if tone == "ok" else UITokens.SURFACE, UITokens.R_LG, UITokens.SURFACE_DARK_LINE, 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label("KẾT QUẢ THI", 8, UiKit.GOLD_BRIGHT if tone == "ok" else UiKit.MUTED))
	top.add_child(UiKit.spacer())
	top.add_child(UI.status_pill(T.decision_label(decision), tone, 8))
	col.add_child(top)
	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 6)
	score_row.add_child(UiKit.label(UiKit.token(float(result.get("score", 0.0))), 34, UiKit.CREAM if tone == "ok" else UiKit.INK, true))
	score_row.add_child(UiKit.label("/100", 12, UiKit.GOLD_BRIGHT if tone == "ok" else UiKit.MUTED))
	col.add_child(score_row)
	var pair := str(result.get("pair", ""))
	var note := "Chứng chỉ %s đã được cấp cho cặp %s." % [state.cert_code(pair), T.pair_short(pair)]
	if decision in [T.DECISION_FAIL, T.DECISION_CRITICAL, T.DECISION_ANOMALY, T.DECISION_PANEL_FAIL]:
		note = "Thi lại được sau 72 giờ. Điểm cao nhất vẫn được lưu cho cặp %s." % T.pair_short(pair)
	elif decision == T.DECISION_BORDERLINE:
		note = "Bài đang chờ thẩm định chéo ẩn danh."
	col.add_child(UiKit.wrap(note, 10, Color(0.92, 0.9, 0.85, 0.85) if tone == "ok" else UiKit.INK_2))
	var button_label := "Về danh sách cặp ngôn ngữ"
	var callback: Callable = on_back
	if decision in [T.DECISION_PASS, T.DECISION_PANEL_PASS]:
		button_label = "Vào Trung tâm Dịch giả"
		callback = on_center
	var cta := UiKit.button(button_label, tone == "ok", 10)
	cta.custom_minimum_size = Vector2(0, 36)
	cta.pressed.connect(callback)
	col.add_child(cta)
	return card


static func simulator_groups(app: Control, view: Control) -> Array:
	var pair := str(view.get("sim_pair"))
	var sums: Dictionary = {}
	if view.has_method("sim_summary"):
		sums = view.call("sim_summary")
	var groups: Array = []
	var chips: Array = []
	for entry in Bank.pairs():
		var code := str(entry.get("code", ""))
		if not bool(entry.get("open", false)):
			continue
		chips.append({
			"label": "Đang chọn %s" % str(entry.get("short", code)) if code == pair else "Chọn %s" % str(entry.get("short", code)),
			"run": Callable(view, "sim_set_pair").bind(code),
			"active": code == pair,
			"disabled": code == pair
		})
	groups.append({
		"title": "Cặp ngôn ngữ mô phỏng",
		"tag": T.pair_short(pair),
		"note": "Mọi nút bên dưới áp dụng cho cặp đang chọn và không phát INK thưởng.",
		"items": chips
	})
	groups.append({
		"title": "Chạy nhanh kết quả thi · " + T.pair_short(pair),
		"tag": "kiểm thử",
		"note": "Ép kết quả để kiểm tra phân tuyến, điểm liệt, cooldown và vòng đời chứng chỉ.",
		"items": [
			{"label": "Đỗ %s/100 · cấp chứng chỉ ACTIVE" % UiKit.token(float(sums.get("pass", 0.0))), "run": Callable(view, "sim_pass")},
			{"label": "Trượt %s/100 · cooldown 72 giờ" % UiKit.token(float(sums.get("fail", 0.0))), "run": Callable(view, "sim_fail")},
			{"label": "Tổng %s nhưng điểm liệt Sát nghĩa 11/25" % UiKit.token(float(sums.get("critical", 0.0))), "run": Callable(view, "sim_critical"), "tone": "danger"},
			{"label": "Vùng biên %s · thẩm định chéo ẩn danh" % UiKit.token(float(sums.get("borderline", 0.0))), "run": Callable(view, "sim_borderline")},
			{"label": "Chuyển PROBATION do bị tố cáo", "run": Callable(view, "sim_probation")},
			{"label": "Thu hồi · REVOKED_SUSPENDED", "run": Callable(view, "sim_revoke"), "tone": "danger"}
		],
		"footer": {"label": "Đặt lại hồ sơ chứng chỉ", "run": Callable(view, "sim_reset"), "tone": "brand"}
	})
	return groups
