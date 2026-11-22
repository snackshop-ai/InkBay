class_name ModeratorCertComponents
extends RefCounted

# Các khối giao diện của Bài thi cấp Chứng chỉ Người kiểm duyệt.

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")
const CertEngine = preload("res://scripts/moderator_cert_engine.gd")


static func header_card(app: Control, state: ModeratorCertState) -> Control:
	var has_author: bool = app.report_center.has_author_badge()
	var has_translator: bool = app.report_center.has_translator_badge()
	var check := CertEngine.eligible(has_author, has_translator)
	var eligible := bool(check.get("ok", false))
	var card := UiKit.panel(UiKit.PINE, 18, Color(0, 0, 0, 0), 0, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label("Chứng chỉ Kiểm duyệt viên", 19, UiKit.CREAM, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.tracked("MIỄN PHÍ", 8, UiKit.GOLD_BRIGHT, 1))
	col.add_child(head)
	col.add_child(UiKit.wrap("Thi 3 nhóm năng lực 45% · 30% · 25%. Đạt 80/100 và đúng 100% câu bắt buộc về xung đột lợi ích mới được cấp Cấp 1 và nhận ca đúng ngôn ngữ đã đạt.", 10, Color(0.93, 0.9, 0.84, 0.86)))
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 10)
	stat_row.add_child(_hero_stat("CẤP BẬC", T.tier_short(state.tier()), UiKit.CREAM))
	stat_row.add_child(_hero_stat("NGÔN NGỮ ĐẠT", state.languages_text(), UiKit.GOLD_BRIGHT))
	stat_row.add_child(_hero_stat("THI LẠI", "72 giờ", UiKit.CREAM))
	col.add_child(stat_row)
	if state.status() == T.STATUS_SUSPENDED:
		var stop_row := HBoxContainer.new()
		stop_row.add_theme_constant_override("separation", 6)
		stop_row.add_child(UI.status_pill("TẠM ĐÌNH CHỈ", "danger", 8))
		var stop_label := UiKit.wrap("Không nhận ca kiểm duyệt mới. Thi đạt lại để khôi phục quyền nhận ca.", 9, Color(1, 0.78, 0.7, 0.95))
		stop_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stop_row.add_child(stop_label)
		col.add_child(stop_row)
	col.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))
	var tone := Color(0.75, 0.9, 0.78, 0.9) if eligible else Color(1, 0.72, 0.66, 0.95)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiKit.label("✓" if eligible else "✕", 10, tone, true))
	var reason_label := UiKit.wrap(str(check.get("reason", "")), 9, tone)
	reason_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(reason_label)
	col.add_child(line)
	var wait := state.cooldown_remaining()
	if wait > 0:
		col.add_child(UiKit.wrap("Đang khóa thi lại: còn %s. Không có phúc khảo; hồ sơ giữ điểm cao nhất." % CertEngine.format_remaining(wait), 9, Color(1, 0.82, 0.5, 0.95)))
	return card


static func _hero_stat(caption: String, value: String, tint: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label(value, 15, tint, true))
	box.add_child(UiKit.label(caption, 7, Color(0.88, 0.85, 0.78, 0.62)))
	return box


static func gate_card(app: Control) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Không đủ tư cách dự thi", "RÀO CHẮN XUNG ĐỘT LỢI ÍCH", UITokens.DANGER))
	col.add_child(UiKit.wrap("Chỉ độc giả thuần túy (không huy hiệu Tác giả và không huy hiệu Dịch giả) mới được thi và nhận chứng chỉ kiểm duyệt. Huy hiệu Tác giả/Dịch giả sẽ tự động dừng phân ca mới ngay cả khi đã có chứng chỉ.", 9, UiKit.INK_2))
	var btn := UiKit.button("Chuyển về vai Độc giả (mô phỏng)", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void:
		app.apply_account_role("reader")
		app.show_moderator_cert()
	)
	col.add_child(btn)
	col.add_child(UiKit.wrap("Đổi vai chỉ là mô phỏng; chứng chỉ và lịch sử kiểm duyệt vẫn do dữ liệu thật quyết định.", 8, UiKit.MUTED))
	return card


static func language_picker(selected: Array, locked: bool, on_toggle: Callable) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Ngôn ngữ dự thi", "%d/%d" % [selected.size(), T.MAX_LANGUAGES], UITokens.BRAND))
	col.add_child(UiKit.wrap("Mỗi ngôn ngữ chọn sẽ có một tình huống đối chiếu lỗi bản dịch riêng. Chỉ ngôn ngữ thi đạt mới được ghi vào chứng chỉ để phân ca đúng ngôn ngữ.", 8, UiKit.MUTED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for entry in T.LANGUAGES:
		var code := str(entry.get("code", ""))
		var chip := UiKit.chip(str(entry.get("short", code.to_upper())) + " · " + str(entry.get("label", "")), selected.has(code), 8)
		chip.disabled = locked
		chip.pressed.connect(on_toggle.bind(code))
		flow.add_child(chip)
	col.add_child(flow)
	col.add_child(UiKit.wrap("Gợi ý: chọn Tiếng Việt làm chuẩn, thêm ngoại ngữ bạn đọc được bản gốc để nhận ca dịch máy/lệch nghĩa.", 8, UiKit.MUTED))
	return card


static func structure_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Cấu trúc bài thi", "45 · 30 · 25", UITokens.BRAND))
	for group in T.GROUP_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UI.status_pill("%d%%" % T.group_weight(group), "brand", 8))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UiKit.label(str(T.GROUP_LABELS.get(group, "")), 9, UiKit.INK, true))
		text.add_child(UiKit.wrap(str(T.GROUP_HINTS.get(group, "")), 8, UiKit.MUTED))
		row.add_child(text)
		col.add_child(row)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UI.notice("Hai câu bắt buộc: không tự bỏ phiếu cho vụ mình tố cáo, và dừng nhận ca mới khi có huy hiệu Tác giả/Dịch giả. Sai một câu là trượt dù tổng điểm cao.", "violation"))
	col.add_child(UiKit.wrap("Đạt khi tổng ≥ 80/100 và đúng 100% câu bắt buộc. Bài thi miễn phí, không phát INK; mọi lần trượt khóa thi lại đúng 72 giờ.", 9, UiKit.INK_2))
	return card


static func verdict_card(app: Control, result: Dictionary, state: ModeratorCertState, on_center: Callable, on_back: Callable) -> Control:
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var passed := decision == T.DECISION_PASS
	var tone := "ok" if passed else "danger"
	if decision == T.DECISION_ANOMALY:
		tone = "warning"
	var card := UiKit.panel(UITokens.SURFACE_DARK if passed else UITokens.SURFACE, UITokens.R_LG, UITokens.SURFACE_DARK_LINE, 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label("KẾT QUẢ THI", 8, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	top.add_child(UiKit.spacer())
	top.add_child(UI.status_pill(T.decision_label(decision), tone, 8))
	col.add_child(top)
	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 6)
	score_row.add_child(UiKit.label(UiKit.token(float(result.get("score", 0.0))), 34, UiKit.CREAM if passed else UiKit.INK, true))
	score_row.add_child(UiKit.label("/100", 12, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	col.add_child(score_row)
	var note := "Chứng chỉ %s đã cấp cho %s · ngôn ngữ %s." % [state.cert_code(), T.tier_label(state.tier()), state.languages_text()]
	if not passed:
		note = "Thi lại được sau 72 giờ. Điểm cao nhất vẫn được lưu; không có phúc khảo."
	col.add_child(UiKit.wrap(note, 10, Color(0.92, 0.9, 0.85, 0.85) if passed else UiKit.INK_2))
	var button_label := "Vào Trung tâm Tố cáo" if passed else "Về danh sách bài thi"
	var callback: Callable = on_center if passed else on_back
	var cta := UiKit.button(button_label, passed, 10)
	cta.custom_minimum_size = Vector2(0, 36)
	cta.pressed.connect(callback)
	col.add_child(cta)
	return card


static func groups_card(result: Dictionary) -> Control:
	var groups: Dictionary = result.get("groups", {})
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Điểm từng nhóm năng lực", "%s/100" % UiKit.token(float(result.get("score", 0.0))), UITokens.BRAND))
	for group in T.GROUP_ORDER:
		var data: Dictionary = groups.get(group, {})
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var name_label := UiKit.wrap(str(T.GROUP_LABELS.get(group, "")), 9, UiKit.INK)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_label)
		head.add_child(UiKit.label("%s/%d" % [UiKit.token(float(data.get("points", 0.0))), int(data.get("max", T.group_weight(group)))], 10, UiKit.INK, true))
		col.add_child(head)
		col.add_child(UiKit.progress(float(data.get("points", 0.0)), float(data.get("max", T.group_weight(group))), UiKit.GOLD, 5))
		col.add_child(UiKit.label("%d/%d câu đúng" % [int(data.get("correct", 0)), int(data.get("total", 0))], 7, UiKit.MUTED))
	var failed: Array = result.get("mandatory_failed", [])
	if failed.is_empty():
		col.add_child(UI.notice("Đã đúng 100% câu bắt buộc về xung đột lợi ích.", "ok"))
	else:
		col.add_child(UI.notice("Sai %d/%d câu bắt buộc: bài không đạt dù tổng điểm có thể cao." % [failed.size(), int(result.get("mandatory_total", 2))], "violation"))
	return card


static func languages_card(state: ModeratorCertState) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Ngôn ngữ đủ điều kiện nhận ca", state.languages_text(), UITokens.BRAND))
	col.add_child(UiKit.wrap("Ca kiểm duyệt và đánh giá bản dịch được phân đúng ngôn ngữ đã đạt trong chứng chỉ. Không nhận ca ở ngôn ngữ chưa thi đạt để tránh đánh giá cảm tính.", 9, UiKit.INK_2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for code in state.languages():
		row.add_child(UI.status_pill(T.language_label(str(code)), "ok", 8))
	if state.languages().is_empty():
		row.add_child(UI.status_pill("CHƯA CÓ", "neutral", 8))
	col.add_child(row)
	col.add_child(UiKit.wrap("Trọng số chia quỹ 80%: %s (Cấp %d)." % [CertEngine.weight_x(state.tier()), maxi(1, state.tier())], 8, UiKit.MUTED))
	return card


static func simulator_groups(app: Control, view: Control) -> Array:
	var selected_raw: Variant = view.get("selected_languages")
	var selected: Array = selected_raw if selected_raw is Array else []
	var sums: Dictionary = {}
	if view.has_method("sim_summary"):
		sums = view.call("sim_summary")
	var groups: Array = []
	var chips: Array = []
	for entry in T.LANGUAGES:
		var code := str(entry.get("code", ""))
		chips.append({
			"label": ("Bỏ %s" % str(entry.get("short", code.to_upper()))) if selected.has(code) else ("Chọn %s" % str(entry.get("short", code.to_upper()))),
			"run": Callable(view, "sim_toggle_language").bind(code),
			"active": selected.has(code)
		})
	groups.append({
		"title": "Ngôn ngữ mô phỏng",
		"tag": "%d/%d" % [selected.size(), T.MAX_LANGUAGES],
		"note": "Ngôn ngữ đang chọn sẽ được ghi vào chứng chỉ khi bài mô phỏng đỗ.",
		"items": chips
	})
	var exam_items: Array = [
		{"label": "Đỗ %s/100 · cấp LEVEL_1" % UiKit.token(float(sums.get("pass", 0.0))), "run": Callable(view, "sim_pass")},
		{"label": "Trượt %s/100 · khóa 72 giờ" % UiKit.token(float(sums.get("fail", 0.0))), "run": Callable(view, "sim_fail")},
		{"label": "Tổng %s nhưng sai câu bắt buộc" % UiKit.token(float(sums.get("critical", 0.0))), "run": Callable(view, "sim_critical"), "tone": "danger"}
	]
	var gate_items: Array = []
	if app.report_center.has_author_badge():
		gate_items.append({"label": "Đang là Tác giả · thử lại quyền dự thi", "run": Callable(view, "sim_reader")})
	else:
		gate_items.append({"label": "Chặn: mô phỏng huy hiệu Tác giả", "run": Callable(view, "sim_author"), "tone": "danger"})
	groups.append({
		"title": "Bài thi & rào chắn",
		"tag": "kiểm thử",
		"note": "Ép kết quả để kiểm tra ngưỡng đạt, câu bắt buộc, cooldown và khóa theo huy hiệu.",
		"items": exam_items + gate_items
	})
	groups.append({
		"title": "Cấp bậc & vòng đời",
		"tag": T.tier_short(int(view.call("sim_tier"))),
		"note": "Thăng cấp cần chấm chuẩn xác ổn định qua ca thật; đây là nút mô phỏng.",
		"items": [
			{"label": "Thăng LEVEL_2 · xét khiếu nại 100 INK", "run": Callable(view, "sim_promote_2")},
			{"label": "Thăng LEVEL_3 · trọng tài khiếu nại", "run": Callable(view, "sim_promote_3")},
			{"label": "Đình chỉ · SUSPENDED", "run": Callable(view, "sim_suspend"), "tone": "danger"}
		],
		"footer": {"label": "Đặt lại hồ sơ chứng chỉ", "run": Callable(view, "sim_reset"), "tone": "brand"}
	})
	return groups
