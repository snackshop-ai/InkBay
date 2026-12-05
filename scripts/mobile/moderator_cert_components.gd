class_name ModeratorCertComponents
extends RefCounted

# Các khối dùng chung của Chứng chỉ kiểm duyệt (MODERATOR).
# Đề 12 mục / 100 điểm: 5×7 quy chế, 5×7 sổ cái INK, 2×15 hồ sơ rubric.

const T = preload("res://scripts/moderator_cert_types.gd")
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
	var head_title := UiKit.wrap("Chứng chỉ kiểm duyệt", 19, UiKit.CREAM, true)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_title)
	head.add_child(UiKit.tracked("MIỄN PHÍ", 8, UiKit.GOLD_BRIGHT, 1))
	col.add_child(head)
	col.add_child(UiKit.wrap("Thi 12 mục / 100 điểm: 5 câu quy chế × 7đ, 5 câu sổ cái INK × 7đ, 2 hồ sơ NOVEL/COMIC × 15đ chấm bằng Structured Rubric. Đạt ≥ 80/100 và không sai câu điểm liệt mới được cấp Cấp 1 cho đúng ngôn ngữ.", 10, Color(0.93, 0.9, 0.84, 0.86)))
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
	var value_label := UiKit.wrap(value, 15, tint, true)
	box.add_child(value_label)
	var caption_label := UiKit.wrap(caption, 7, Color(0.88, 0.85, 0.78, 0.62))
	box.add_child(caption_label)
	return box


static func gate_card(app: Control) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Không đủ tư cách dự thi", "RÀO CHẮN XUNG ĐỘT LỢI ÍCH", UITokens.DANGER))
	col.add_child(UiKit.wrap("Chỉ độc giả thuần túy (không huy hiệu Tác giả và không huy hiệu Dịch giả) mới được thi và nhận chứng chỉ kiểm duyệt. Huy hiệu Tác giả/Dịch giả sẽ tự động dừng phân ca mới ngay cả khi đã có chứng chỉ.", 9, UiKit.INK_2))
	col.add_child(UiKit.wrap("Quyền kiểm duyệt được quyết định bởi huy hiệu và chứng chỉ thật của tài khoản, không chuyển tay được.", 8, UiKit.MUTED))
	return card


static func structure_card() -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Cấu trúc bài thi", "5×7 · 5×7 · 2×15", UITokens.BRAND))
	for group in T.GROUP_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UI.status_pill("%d điểm" % T.group_weight(group), "brand", 8))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 2)
		text.add_child(UiKit.wrap("%s · %d mục × %s điểm" % [str(T.GROUP_LABELS.get(group, "")), T.group_count(group), UiKit.token(T.group_points(group))], 9, UiKit.INK, true))
		text.add_child(UiKit.wrap(str(T.GROUP_HINTS.get(group, "")), 8, UiKit.MUTED))
		row.add_child(text)
		col.add_child(row)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UI.notice("Câu điểm liệt: lộ ẩn danh, bỏ qua xung đột vai trò (!hasAuthorBadge && !hasTranslatorBadge), hoặc ủng hộ in INK ảo. Sai một câu là trượt dù tổng điểm cao.", "violation"))
	col.add_child(UiKit.wrap("Đạt khi tổng ≥ 80/100 và không sai câu điểm liệt. Bài thi miễn phí, không phát INK, không audio; mọi lần trượt khóa thi lại đúng 72 giờ.", 9, UiKit.INK_2))
	return card


static func verdict_card(_app: Control, result: Dictionary, state: ModeratorCertState, on_center: Callable, on_back: Callable) -> Control:
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var applied: Dictionary = result.get("applied", {})
	var passed := decision == T.DECISION_PASS and (applied.is_empty() or bool(applied.get("activated", false)))
	var tone := "ok" if passed else "danger"
	if decision == T.DECISION_ANOMALY:
		tone = "warning"
	var card := UiKit.panel(UITokens.SURFACE_DARK if passed else UITokens.SURFACE, UITokens.R_LG, UITokens.SURFACE_DARK_LINE, 1, Vector4(16, 15, 16, 15))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.label("KẾT QUẢ THI · 12 MỤC", 8, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	top.add_child(UiKit.spacer())
	top.add_child(UI.status_pill(T.decision_label(decision), tone, 8))
	col.add_child(top)
	var score_row := UiKit.flow(6)
	score_row.add_child(UiKit.label(UiKit.token(float(result.get("score", 0.0))), 34, UiKit.CREAM if passed else UiKit.INK, true))
	score_row.add_child(UiKit.label("/100", 12, UiKit.GOLD_BRIGHT if passed else UiKit.MUTED))
	col.add_child(score_row)
	var note := ""
	if passed:
		note = "Chứng chỉ %s đã cấp cho %s · ngôn ngữ %s · trạng thái %s." % [str(applied.get("cert_code", state.cert_code())), T.tier_label(state.tier()), state.languages_text(), T.status_label(state.status())]
	elif decision == T.DECISION_PASS:
		note = "Bài đạt ngưỡng nhưng chưa cấp chứng chỉ: " + str(applied.get("reason", "thiếu điều kiện NATIVE ACTIVE."))
	else:
		note = "Thi lại được sau 72 giờ. Điểm cao nhất vẫn được lưu; không có phúc khảo."
	col.add_child(UiKit.wrap(note, 10, Color(0.92, 0.9, 0.85, 0.85) if passed else UiKit.INK_2))
	col.add_child(UiKit.wrap("Ngưỡng đạt ≥ 80/100 và không sai câu điểm liệt. Kết quả chỉ áp cho ngôn ngữ đã thi; bài thi không di chuyển INK.", 9, Color(0.9, 0.87, 0.8, 0.72) if passed else UiKit.MUTED))
	var button_label := "Vào Trung tâm Tố cáo" if passed else "Về danh sách bài thi"
	var callback: Callable = on_center if passed else on_back
	var cta := UiKit.wrap_button(button_label, passed, 10, 200)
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
		if group == T.GROUP_C:
			col.add_child(UiKit.label("%d/%d hồ sơ đúng · %d/%d tiêu chí rubric đúng" % [int(data.get("correct", 0)), int(data.get("total", 0)), int(data.get("criteria_correct", 0)), int(data.get("criteria_total", 0))], 7, UiKit.MUTED))
		else:
			col.add_child(UiKit.label("%d/%d câu đúng" % [int(data.get("correct", 0)), int(data.get("total", 0))], 7, UiKit.MUTED))
	var failed: Array = result.get("critical_failed", [])
	if failed.is_empty():
		col.add_child(UI.notice("Đã đúng toàn bộ câu điểm liệt của đề.", "ok"))
	else:
		col.add_child(UI.notice("Sai %d/%d câu điểm liệt: bài không đạt dù tổng điểm có thể cao." % [failed.size(), int(result.get("critical_total", 3))], "violation"))
	return card


static func languages_card(state: ModeratorCertState) -> Control:
	var card := UI.card(Vector4(15, 13, 15, 13), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UI.card_title("Ngôn ngữ đủ điều kiện nhận ca", state.languages_text(), UITokens.BRAND))
	col.add_child(UiKit.wrap("Ca kiểm duyệt được phân đúng ngôn ngữ đã đạt trong chứng chỉ. Không nhận ca ở ngôn ngữ chưa thi đạt để tránh đánh giá cảm tính.", 9, UiKit.INK_2))
	var flow := UiKit.flow(6)
	for code in state.languages():
		flow.add_child(UI.status_pill(T.language_label(str(code)), "ok", 8))
	if state.languages().is_empty():
		flow.add_child(UI.status_pill("CHƯA CÓ", "neutral", 8))
	col.add_child(flow)
	col.add_child(UiKit.wrap("Trọng số chia quỹ 80%%: %s · Cấp %d." % [CertEngine.weight_x(state.tier()), maxi(1, state.tier())], 8, UiKit.MUTED))
	return card


