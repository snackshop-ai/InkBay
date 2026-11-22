class_name ModeratorProfileWidget
extends RefCounted

# Giao diện cho hệ thống cấp bậc & uy tín kiểm duyệt viên.
# Widget này chỉ đọc ModeratorRankState / ModeratorRankEngine và vẽ Control;
# mọi quy tắc thăng/hạ cấp, hạn phản hồi và chia quỹ nằm ở engine thuần.

var app: Control
var rank: ModeratorRankState
var report_center: ReportCenterState


func _init(p_app: Control) -> void:
	app = p_app
	rank = p_app.moderator_rank
	report_center = p_app.report_center


# ---------------------------------------------------------------- progression card

func rank_progression_card(compact: bool = false) -> Control:
	var m := rank.metrics()
	var req := rank.requirements()
	var tier := int(m.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
	var status := rank.status()
	var tier_tone := _tier_tone(tier)
	var status_tone := _status_tone(status)
	var now := _now()

	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_tier_seal(tier))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 3)
	identity.add_child(UiKit.tracked("CẤP BẬC KIỂM DUYỆT", 5, UiKit.MUTED, 1))
	identity.add_child(UiKit.label(ModeratorRankTypes.tier_label(tier), 15, UiKit.INK, true))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 3)
	chips.add_child(UiKit.badge("Trọng số %s" % ModeratorRankTypes.weight_x(tier), tier_tone[0], tier_tone[1]))
	chips.add_child(UiKit.badge(ModeratorRankTypes.status_label(status), status_tone[0], status_tone[1]))
	chips.add_child(UiKit.badge("%d ca" % int(m.get("totalResolvedCases", 0)), UiKit.INK_2, UiKit.PAPER_DEEP))
	identity.add_child(chips)
	top.add_child(identity)
	box.add_child(top)

	box.add_child(UiKit.wrap(_funnel_role_text(tier), 8, UiKit.INK_2))

	var lock_text := str(rank.lock_reason())
	if not lock_text.is_empty():
		var tone := status_tone if status != ModeratorRankTypes.STATUS_ACTIVE else [UiKit.WARN_INK, UiKit.WARN_BG]
		box.add_child(_notice(lock_text, tone[0], tone[1]))

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked("BỘ 4 CHỈ SỐ UY TÍN", 5, UiKit.GOLD, 1))

	var targets := _targets(tier)
	var total_cases := int(m.get("totalResolvedCases", 0))
	var accuracy := float(m.get("accuracyRate", 0.0))
	var rolling := float(m.get("rollingAccuracy15", 0.0))
	var on_time := float(m.get("onTimeCompletionRate", 0.0))
	box.add_child(_metric_row(
		"Số ca đã chốt",
		"%d ca" % total_cases,
		str(targets.get("case_text", "")),
		_ratio(total_cases, int(targets.get("case_target", 0))),
		UiKit.PINE
	))
	box.add_child(_metric_row(
		"Độ chính xác tổng thể",
		ModeratorRankEngine.percent_text(accuracy),
		str(targets.get("accuracy_text", "")),
		_ratio_float(accuracy, float(targets.get("accuracy_target", 0.0))),
		UiKit.ACCENT
	))
	box.add_child(_metric_row(
		"Chính xác 15 ca gần nhất",
		"%s · %d/%d" % [ModeratorRankEngine.percent_text(rolling), int(m.get("rollingCorrect", 0)), int(m.get("rollingWindow", 0))],
		str(targets.get("rolling_text", "")),
		_ratio_float(rolling, float(targets.get("rolling_target", 0.0))),
		UiKit.GOLD
	))
	box.add_child(_metric_row(
		"Hoàn thành đúng hạn",
		"%s · %d/%d ca" % [ModeratorRankEngine.percent_text(on_time), int(m.get("onTimeCases", 0)), int(m.get("assignedTotal", 0))],
		str(targets.get("on_time_text", "")),
		_ratio_float(on_time, float(targets.get("on_time_target", 0.0))),
		UiKit.OK
	))

	var danger := _danger_rows(tier, m, now)
	if not danger.is_empty():
		box.add_child(UiKit.tracked("THEO DÕI NGƯỠNG HẠ CẤP", 5, UiKit.ACCENT, 1))
		for row in danger:
			box.add_child(_check_line(bool(row[0]), str(row[1])))

	if not compact and bool(req.get("has_next", false)):
		box.add_child(UiKit.tracked("ĐIỀU KIỆN LÊN CẤP %d" % int(req.get("next_tier", 2)), 5, UiKit.GOLD, 1))
		for row in _requirement_rows(tier, m, req, now):
			box.add_child(_check_line(bool(row[0]), str(row[1])))

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_pool_preview(tier, compact))
	return card


func _tier_seal(tier: int) -> Control:
	var tone := _tier_tone(tier)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(46, 46)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.add_theme_stylebox_override("panel", UiKit.box(tone[0], 12, tone[0], 0, Vector4(0, 0, 0, 0)))
	var text := UiKit.label("C%d" % tier, 15, UiKit.CREAM, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(text)
	return seal


func _metric_row(title: String, value_text: String, target_text: String, ratio: float, color: Color) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.label(title, 8, UiKit.INK_2, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(value_text, 9, color, true))
	row.add_child(head)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.max_value = 1.0
	bar.value = clampf(ratio, 0.0, 1.0)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UiKit.box(UiKit.PAPER_DEEP, 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	bar.add_theme_stylebox_override("fill", UiKit.box(color, 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	row.add_child(bar)
	if not target_text.is_empty():
		row.add_child(UiKit.label(target_text, 6, UiKit.MUTED))
	return row


func _check_line(ok: bool, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(UiKit.dot(UiKit.OK if ok else UiKit.ACCENT, 6))
	var label := UiKit.wrap(text, 7, UiKit.INK_2 if ok else UiKit.ACCENT)
	row.add_child(label)
	return row


func _notice(text: String, fg: Color, bg: Color) -> Control:
	var card := UiKit.panel(bg, 10, fg.lightened(0.55), 1, Vector4(9, 7, 9, 7))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	box.add_child(UiKit.wrap(text, 7, fg))
	return card


func _targets(tier: int) -> Dictionary:
	match tier:
		ModeratorRankTypes.TIER_APPRENTICE:
			return {
				"case_text": "Mốc Cấp 2: ≥ 15 ca",
				"case_target": 15,
				"accuracy_text": "Mốc Cấp 2: ≥ 80%",
				"accuracy_target": 0.80,
				"rolling_text": "Mốc Cấp 2: ≥ 80%",
				"rolling_target": 0.80,
				"on_time_text": "Mốc Cấp 2: ≥ 90%",
				"on_time_target": 0.90,
			}
		ModeratorRankTypes.TIER_VERIFIED:
			return {
				"case_text": "Mốc Cấp 3: ≥ 35 ca · ≥ 15 ca ở Cấp 2",
				"case_target": 35,
				"accuracy_text": "Mốc Cấp 3: ≥ 88%",
				"accuracy_target": 0.88,
				"rolling_text": "Mốc Cấp 3: ≥ 86%",
				"rolling_target": 0.86,
				"on_time_text": "Mốc Cấp 3: ≥ 95%",
				"on_time_target": 0.95,
			}
	return {
		"case_text": "Cấp cao nhất · tích lũy toàn bộ",
		"case_target": 0,
		"accuracy_text": "Ngưỡng hạ cấp: dưới 84%",
		"accuracy_target": ModeratorRankTypes.DEMOTION_ACCURACY_TIER_3,
		"rolling_text": "Ngưỡng hạ cấp: dưới 82%",
		"rolling_target": ModeratorRankTypes.DEMOTION_ROLLING_TIER_3,
		"on_time_text": "Không còn mốc lên cấp · theo dõi đúng hạn",
		"on_time_target": 0.95,
	}


func _funnel_role_text(tier: int) -> String:
	match tier:
		ModeratorRankTypes.TIER_VERIFIED:
			return "Tầng Cấp 2 của phễu 3 → 1 → 3 → 1: nhận 3 phiếu Cấp 1 ẩn danh để đối soát chéo, tổng 3 suất Cấp 2 mỗi vụ. Trọng số chia quỹ 1,25x."
		ModeratorRankTypes.TIER_ARBITER:
			return "Tầng Cấp 3 của phễu 3 → 1 → 3 → 1: nhận 3 báo cáo Cấp 2 để thẩm định và chốt phán quyết, 1 suất Cấp 3 mỗi vụ. Trọng số chia quỹ 1,50x."
	return "Tầng Cấp 1 của phễu 3 → 1 → 3 → 1: một trong 9 suất phiếu Cấp 1 mỗi vụ (3 nhánh × 3 phiếu). Trọng số chia quỹ 1,00x."


func _danger_rows(tier: int, m: Dictionary, now: int) -> Array:
	var rows: Array = []
	if tier <= ModeratorRankTypes.TIER_APPRENTICE:
		return rows
	var demote := ModeratorRankEngine.demotion_thresholds(tier)
	var min_cases := int(demote.get("min_cases", 0))
	var at_tier := int(m.get("casesAtCurrentTier", 0))
	if at_tier < min_cases:
		rows.append([true, "Hạ cấp chỉ được xét sau %d ca ở cấp hiện tại (đang %d/%d)." % [min_cases, at_tier, min_cases]])
	else:
		var accuracy := float(m.get("accuracyRate", 0.0))
		var rolling := float(m.get("rollingAccuracy15", 0.0))
		var acc_threshold := float(demote.get("accuracy", 0.0))
		var roll_threshold := float(demote.get("rolling", 0.0))
		var acc_gap := accuracy - acc_threshold
		var roll_gap := rolling - roll_threshold
		if acc_gap < 0.0 or roll_gap < 0.0:
			rows.append([false, "ĐANG DƯỚI NGƯỠNG HẠ CẤP · tổng thể %s (ngưỡng %s) · 15 ca %s (ngưỡng %s)." % [ModeratorRankEngine.percent_text(accuracy), ModeratorRankEngine.percent_text(acc_threshold), ModeratorRankEngine.percent_text(rolling), ModeratorRankEngine.percent_text(roll_threshold)]])
		elif minf(acc_gap, roll_gap) < 0.03:
			rows.append([false, "VÙNG NGUY HIỂM · chỉ còn %s điểm ở chỉ số sát ngưỡng nhất." % _points_text(minf(acc_gap, roll_gap))])
		else:
			rows.append([true, "An toàn: tổng thể cách ngưỡng %s, 15 ca cách ngưỡng %s." % [_points_text(acc_gap), _points_text(roll_gap)]])
	var hold := int(rank.current().get("promotion_hold_until", 0))
	if hold > now:
		var days := int(ceil(float(hold - now) / 86400.0))
		rows.append([false, "Đang trong 7 ngày thử thách sau hạ cấp · còn %d ngày." % days])
	return rows


func _requirement_rows(tier: int, m: Dictionary, req: Dictionary, now: int) -> Array:
	var rows: Array = []
	var min_cases := int(req.get("min_cases", 0))
	var total := int(m.get("totalResolvedCases", 0))
	rows.append([total >= min_cases, "Tổng ca đã chốt ≥ %d (hiện %d)" % [min_cases, total]])
	if tier == ModeratorRankTypes.TIER_VERIFIED:
		var at_tier := int(req.get("cases_at_tier", 0))
		var have := int(m.get("casesAtCurrentTier", 0))
		rows.append([have >= at_tier, "≥ %d ca hoàn thành ở vai trò Cấp 2 (hiện %d)" % [at_tier, have]])
	var accuracy_req := float(req.get("accuracy", 1.0))
	var accuracy := float(m.get("accuracyRate", 0.0))
	rows.append([accuracy >= accuracy_req, "Độ chính xác tổng thể ≥ %s (hiện %s)" % [ModeratorRankEngine.percent_text(accuracy_req), ModeratorRankEngine.percent_text(accuracy)]])
	var rolling_req := float(req.get("rolling", 1.0))
	var rolling := float(m.get("rollingAccuracy15", 0.0))
	rows.append([rolling >= rolling_req, "15 ca gần nhất ≥ %s (hiện %s)" % [ModeratorRankEngine.percent_text(rolling_req), ModeratorRankEngine.percent_text(rolling)]])
	var on_time_req := float(req.get("on_time", 1.0))
	var on_time := float(m.get("onTimeCompletionRate", 0.0))
	rows.append([on_time >= on_time_req, "Hoàn thành đúng hạn ≥ %s (hiện %s)" % [ModeratorRankEngine.percent_text(on_time_req), ModeratorRankEngine.percent_text(on_time)]])
	var quiet_days := int(req.get("quiet_days", 14))
	if tier == ModeratorRankTypes.TIER_APPRENTICE:
		var last_violation := int(rank.current().get("last_violation_at", 0))
		var ok := last_violation <= 0 or now - last_violation >= quiet_days * 86400
		rows.append([ok, "Không bị phạt quy tắc trong %d ngày gần nhất" % quiet_days])
	elif tier == ModeratorRankTypes.TIER_VERIFIED:
		var last_demotion := int(rank.current().get("last_demotion_at", 0))
		var ok := last_demotion <= 0 or now - last_demotion >= quiet_days * 86400
		rows.append([ok, "Không bị hạ cấp trong %d ngày gần nhất" % quiet_days])
	var hold := int(rank.current().get("promotion_hold_until", 0))
	if hold > now:
		var days := int(ceil(float(hold - now) / 86400.0))
		rows.append([false, "Đang trong 7 ngày thử thách sau hạ cấp · còn %d ngày." % days])
	return rows


# ---------------------------------------------------------------- 800 INK pool

func _sample_entries() -> Array:
	var entries: Array = []
	for index in 9:
		entries.append({"id": "preview_l1_%d" % index, "tier": 1, "weight_permille": ModeratorRankTypes.weight_permille(1), "stake_ink": ModeratorRankTypes.DEFAULT_MODERATION_STAKE_INK})
	for index in 3:
		entries.append({"id": "preview_l2_%d" % index, "tier": 2, "weight_permille": ModeratorRankTypes.weight_permille(2), "stake_ink": ModeratorRankTypes.DEFAULT_MODERATION_STAKE_INK})
	entries.append({"id": "preview_l3", "tier": 3, "weight_permille": ModeratorRankTypes.weight_permille(3), "stake_ink": ModeratorRankTypes.DEFAULT_MODERATION_STAKE_INK})
	return entries


func _tier_unit_share(entries: Array, tier: int) -> float:
	for entry in entries:
		if int(entry.get("tier", 0)) == tier:
			return float(entry.get("share_ink", 0.0))
	return 0.0


func _pool_preview(tier: int, compact: bool) -> Control:
	var entries := _sample_entries()
	var split := ModeratorRankEngine.split_weighted_cents(ModeratorRankEngine.to_cents(800.0), entries)
	var shares: Array = split.get("shares", [])
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(UiKit.tracked("QUỸ 800 INK · CHIA THEO TRỌNG SỐ", 5, UiKit.GOLD, 1))
	if compact:
		box.add_child(UiKit.wrap("Mẫu đủ 13 phiếu đúng: Cấp 1 %s · Cấp 2 %s · Cấp 3 %s INK/phiếu. Phần của bạn ở Cấp %d: %s INK." % [
			UiKit.token(_tier_unit_share(shares, 1)),
			UiKit.token(_tier_unit_share(shares, 2)),
			UiKit.token(_tier_unit_share(shares, 3)),
			tier,
			UiKit.token(_tier_unit_share(shares, tier)),
		], 7, UiKit.INK_2))
		box.add_child(UiKit.label("Tổng chia + phần lẻ = 800 INK · lấy từ 80% cọc 1.000 INK, không in thêm.", 6, UiKit.MUTED))
		return box
	for tier_index in [1, 2, 3]:
		var count := 9 if tier_index == 1 else (3 if tier_index == 2 else 1)
		var unit := _tier_unit_share(shares, tier_index)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var active: bool = int(tier_index) == tier
		row.add_child(UiKit.dot(UiKit.OK if active else UiKit.PAPER_DEEP, 6))
		row.add_child(UiKit.label("Cấp %d · %d phiếu · %s" % [tier_index, count, ModeratorRankTypes.weight_x(tier_index)], 7, UiKit.INK if active else UiKit.INK_2, active))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label("%s INK/phiếu" % UiKit.token(unit), 7, UiKit.OK if active else UiKit.INK_2, active))
		box.add_child(row)
	var sums := HBoxContainer.new()
	sums.add_theme_constant_override("separation", 5)
	sums.add_child(UiKit.label("Tổng trọng số %.2f" % (float(int(split.get("total_weight", 0))) / 1000.0), 6, UiKit.MUTED))
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sums.add_child(fill2)
	sums.add_child(UiKit.label("Phần lẻ %s INK → quỹ xử lý" % UiKit.token(float(split.get("remainder_ink", 0.0))), 6, UiKit.MUTED))
	box.add_child(sums)
	box.add_child(UiKit.wrap("Công thức: Thưởng_i = 800 × W_i / ΣW. Phiếu đúng hoàn 100% cọc kiểm duyệt; phiếu sai mất cọc. 20% còn lại (200 INK) chia đều cho người tố cáo đúng, mỗi người hoàn thêm 20 INK cọc gốc.", 6, UiKit.MUTED))
	return box


# ---------------------------------------------------------------- rank change banner

func has_banner() -> bool:
	return not rank.recent_events(1).is_empty()


func rank_change_banner(on_dismiss: Callable = Callable()) -> Control:
	var events := rank.recent_events(1)
	if events.is_empty():
		return null
	var event: Dictionary = events[0]
	var type := str(event.get("type", "info"))
	var tone := _event_tone(type)
	var card := UiKit.panel(tone[1], 13, tone[2], 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.dot(tone[0], 7))
	head.add_child(UiKit.tracked(_event_kicker(type), 5, tone[0], 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(_time_text(int(event.get("at", 0))), 6, UiKit.MUTED))
	box.add_child(head)
	box.add_child(UiKit.label(str(event.get("title", "")), 11, tone[0], true))
	box.add_child(UiKit.wrap(str(event.get("body", "")), 7, UiKit.INK_2))
	var dismiss := UiKit.ghost_button("Đã hiểu", 8)
	dismiss.size_flags_horizontal = Control.SIZE_SHRINK_END
	dismiss.pressed.connect(func() -> void:
		rank.clear_events()
		if on_dismiss.is_valid():
			on_dismiss.call()
	)
	box.add_child(dismiss)
	return card


func _event_tone(type: String) -> Array:
	match type:
		"promotion":
			return [UiKit.OK, UiKit.OK_SOFT, Color("#bcd8c8")]
		"demotion", "conflict_lock":
			return [UiKit.ACCENT, UiKit.ACCENT_SOFT, Color("#e3bdb4")]
		"auto_pause", "timeout", "late_completion":
			return [UiKit.WARN_INK, UiKit.WARN_BG, UiKit.WARN_LINE]
	return [UiKit.INK_2, UiKit.PAPER_2, UiKit.LINE]


func _event_kicker(type: String) -> String:
	match type:
		"promotion":
			return "THĂNG CẤP · MỞ TẦNG PHỄU MỚI"
		"demotion":
			return "HẠ CẤP · ĐỘ CHÍNH XÁC DƯỚI NGƯỠNG"
		"auto_pause":
			return "TẠM DỪNG NHẬN CA 24H"
		"conflict_lock":
			return "KHÓA KIỂM DUYỆT · XUNG ĐỘT LỢI ÍCH"
		"timeout":
			return "BỎ LỠ HẠN PHẢN HỒI"
		"late_completion":
			return "HOÀN THÀNH TRỄ HẠN"
	return "BIẾN ĐỘNG CẤP BẬC"


# ---------------------------------------------------------------- simulator

func simulator_panel(on_refresh: Callable) -> Control:
	var m := rank.metrics()
	var status := rank.status()
	var tone := _status_tone(status)
	var card := UiKit.panel(UiKit.PAPER_2, 16, UiKit.LINE_STRONG, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("BẢNG MÔ PHỎNG KIỂM THỬ", 6, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("Cấp %d · %s" % [rank.tier(), ModeratorRankTypes.weight_x(rank.tier())], UiKit.INK_2, UiKit.PAPER_DEEP))
	box.add_child(head)
	box.add_child(UiKit.wrap("Hồ sơ: %s. Bấm thử để kiểm tra ngay logic tự động thăng cấp, hạ cấp, tạm khóa 24h, khóa xung đột lợi ích và chia quỹ 800 INK." % rank.display_name(), 7, UiKit.MUTED))

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 5)
	status_row.add_child(UiKit.dot(tone[0], 7))
	status_row.add_child(UiKit.label(ModeratorRankTypes.status_label(status), 8, tone[0], true))
	var fill_status := Control.new()
	fill_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(fill_status)
	status_row.add_child(UiKit.label("%d đúng · %d sai · %d quá hạn" % [int(m.get("correctCases", 0)), int(m.get("wrongCases", 0)), int(m.get("timeoutsTotal", 0))], 7, UiKit.MUTED))
	box.add_child(status_row)
	box.add_child(UiKit.wrap("%d ca · chính xác %s · 15 ca gần nhất %s · đúng hạn %s · bỏ lỡ liên tiếp %d/2" % [
		int(m.get("totalResolvedCases", 0)),
		ModeratorRankEngine.percent_text(float(m.get("accuracyRate", 0.0))),
		ModeratorRankEngine.percent_text(float(m.get("rollingAccuracy15", 0.0))),
		ModeratorRankEngine.percent_text(float(m.get("onTimeCompletionRate", 0.0))),
		int(m.get("consecutiveTimeouts", 0)),
	], 7, UiKit.INK_2))

	var locked := status == ModeratorRankTypes.STATUS_LOCKED_CONFLICT or status == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE
	var row_one := HBoxContainer.new()
	row_one.add_theme_constant_override("separation", 5)
	row_one.add_child(_action("+1 ca chấm đúng", UiKit.OK, UiKit.OK_SOFT, Color("#bcd8c8"), func() -> void:
		_run_sim(rank.simulate_correct(), on_refresh)
	, not locked))
	row_one.add_child(_action("+1 ca chấm sai", UiKit.ACCENT, UiKit.ACCENT_SOFT, Color("#e3bdb4"), func() -> void:
		_run_sim(rank.simulate_wrong(), on_refresh)
	, not locked))
	row_one.add_child(_action("+1 ca quá hạn", UiKit.WARN_INK, UiKit.WARN_BG, UiKit.WARN_LINE, func() -> void:
		_run_sim(rank.simulate_timeout(), on_refresh)
	, not locked))
	box.add_child(row_one)

	var row_two := HBoxContainer.new()
	row_two.add_theme_constant_override("separation", 5)
	row_two.add_child(_action("Chuyển Tác giả", UiKit.PINE, UiKit.SURFACE, UiKit.LINE_STRONG, func() -> void:
		_convert(ModeratorRankTypes.ROLE_AUTHOR, on_refresh)
	, not locked))
	row_two.add_child(_action("Chuyển Dịch giả", UiKit.PINE, UiKit.SURFACE, UiKit.LINE_STRONG, func() -> void:
		_convert(ModeratorRankTypes.ROLE_TRANSLATOR, on_refresh)
	, not locked))
	row_two.add_child(_action("Đặt lại", UiKit.MUTED, UiKit.SURFACE, UiKit.LINE_STRONG, func() -> void:
		_run_sim(rank.reset_current(), on_refresh)
	, true))
	box.add_child(row_two)

	var pool_button := _action("Kiểm tra chia quỹ 800 INK theo trọng số", UiKit.GOLD, UiKit.WARN_BG, UiKit.WARN_LINE, func() -> void:
		_open_pool_sheet()
	, true)
	pool_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(pool_button)

	var events := rank.recent_events(3)
	if not events.is_empty():
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.tracked("BIẾN ĐỘNG GẦN NHẤT", 5, UiKit.MUTED, 1))
		for event in events:
			var event_tone := _event_tone(str(event.get("type", "info")))
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 5)
			line.add_child(UiKit.dot(event_tone[0], 5))
			line.add_child(UiKit.label(_time_text(int(event.get("at", 0))), 6, UiKit.MUTED))
			line.add_child(UiKit.wrap(str(event.get("title", "")), 7, UiKit.INK_2))
			box.add_child(line)
	return card


func _action(text: String, fg: Color, bg: Color, border: Color, callback: Callable, enabled: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_override("font", UiKit.ui_font())
	button.add_theme_font_size_override("font_size", 8)
	button.add_theme_stylebox_override("normal", UiKit.box(bg, 9, border, 1, Vector4(7, 7, 7, 7)))
	button.add_theme_stylebox_override("hover", UiKit.box(bg.darkened(0.05), 9, fg, 1, Vector4(7, 7, 7, 7)))
	button.add_theme_stylebox_override("pressed", UiKit.box(bg.darkened(0.1), 9, fg, 1, Vector4(7, 7, 7, 7)))
	button.add_theme_stylebox_override("disabled", UiKit.box(Color(1, 1, 1, 0.45), 9, UiKit.LINE, 1, Vector4(7, 7, 7, 7)))
	button.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 9))
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_disabled_color", UiKit.MUTED)
	button.pressed.connect(callback)
	return button


func _run_sim(result: Dictionary, on_refresh: Callable) -> void:
	if not bool(result.get("ok", false)):
		_toast(str(result.get("message", "Không chạy được mô phỏng.")))
		return
	_toast(str(result.get("message", "Đã cập nhật chỉ số uy tín.")))
	if on_refresh.is_valid():
		on_refresh.call()


func _convert(role: String, on_refresh: Callable) -> void:
	var result: Dictionary = rank.convert_role(role)
	_toast(str(result.get("message", "Đã cập nhật vai trò.")))
	if on_refresh.is_valid():
		on_refresh.call()


func _toast(text: String) -> void:
	if app != null and app.has_method("toast"):
		app.toast(text)


func _open_pool_sheet() -> void:
	if app == null or not app.has_method("open_sheet"):
		return
	var entries := _sample_entries()
	var votes: Array = []
	for entry in entries:
		var vote: Dictionary = entry.duplicate(true)
		vote["id"] = str(entry.get("id", ""))
		vote["correct"] = true
		votes.append(vote)
	var plan := ModeratorRankEngine.distribute_violation_pool(3, votes)
	var sheet: Dictionary = app.open_sheet("Kiểm tra chia quỹ 800 INK", 720.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]

	box.add_child(UiKit.label("Một vụ kết luận VI PHẠM", 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Tịch thu cọc tác phẩm 1.000 INK (hủy hoàn trả sau 90 ngày). Ví dụ 3 người tố cáo đúng và 13 phiếu kiểm duyệt đúng theo phễu 9 → 3 → 1. Mọi khoản chi đều lấy từ cọc đã khóa.", 8, UiKit.INK_2))

	box.add_child(UiKit.tracked("20% · QUỸ NGƯỜI TỐ CÁO", 6, UiKit.ACCENT, 1))
	box.add_child(_sheet_row("Tổng cho người tố cáo", "%s INK" % UiKit.token(float(plan.get("reporter_pool_ink", 0.0))), UiKit.ACCENT))
	box.add_child(UiKit.wrap("%d người × %s INK + hoàn %s INK cọc gốc mỗi người · phần lẻ %s INK về quỹ xử lý." % [
		int(plan.get("reporter_count", 0)),
		UiKit.token(float(plan.get("reporter_share_ink", 0.0))),
		UiKit.token(float(plan.get("reporter_refund_ink", 0.0))),
		UiKit.token(float(plan.get("reporter_remainder_ink", 0.0))),
	], 7, UiKit.MUTED))

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked("80% · QUỸ KIỂM DUYỆT THEO TRỌNG SỐ", 6, UiKit.OK, 1))
	box.add_child(_sheet_row("Tổng quỹ chia", "%s INK" % UiKit.token(float(plan.get("moderator_pool_ink", 0.0))), UiKit.OK))
	var shares: Array = plan.get("moderator_entries", [])
	var current_tier := rank.tier()
	for tier_index in [1, 2, 3]:
		var count := 9 if tier_index == 1 else (3 if tier_index == 2 else 1)
		var unit := _tier_unit_share(shares, tier_index)
		var total := unit * float(count)
		var active: bool = int(tier_index) == current_tier
		var label := "Cấp %d · %d phiếu · %s" % [tier_index, count, ModeratorRankTypes.weight_x(tier_index)]
		box.add_child(_sheet_row(label + ("  ← hạng của bạn" if active else ""), "%s INK/phiếu" % UiKit.token(unit), UiKit.OK if active else UiKit.INK_2))
		box.add_child(UiKit.label("%s INK cho %d phiếu Cấp %d" % [UiKit.token(total), count, tier_index], 6, UiKit.MUTED))
	box.add_child(UiKit.wrap("Thưởng_i = 800 × W_i / ΣW, với ΣW = %.2f. Phần lẻ %s INK về quỹ xử lý." % [
		float(int(plan.get("moderator_weight_total", 0))) / 1000.0,
		UiKit.token(float(plan.get("moderator_remainder_ink", 0.0))),
	], 7, UiKit.MUTED))
	box.add_child(UiKit.wrap("Hoàn 100% cọc kiểm duyệt cho phiếu đúng: %s INK. Phiếu sai mất cọc kiểm duyệt ngắn." % UiKit.token(float(plan.get("moderator_refund_total_ink", 0.0))), 7, UiKit.MUTED))
	box.add_child(_sheet_row("Tổng chi từ cọc tác phẩm", "1.000 INK", UiKit.INK))
	box.add_child(UiKit.wrap("200 + 800 = 1.000 INK. Không in thêm INK thưởng ảo; cọc kiểm duyệt và cọc tố cáo được hoàn từ chính khoản đã khóa của từng người.", 7, UiKit.OK))

	var close := UiKit.button("Đóng", true, 10)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


func _sheet_row(label: String, value: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.wrap(label, 8, UiKit.INK_2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(UiKit.label(value, 9, color, true))
	return row


# ---------------------------------------------------------------- helpers

func _tier_tone(tier: int) -> Array:
	match tier:
		ModeratorRankTypes.TIER_VERIFIED:
			return [UiKit.GOLD, UiKit.WARN_BG]
		ModeratorRankTypes.TIER_ARBITER:
			return [UiKit.OK, UiKit.OK_SOFT]
	return [UiKit.ACCENT, UiKit.ACCENT_SOFT]


func _status_tone(status: String) -> Array:
	match status:
		ModeratorRankTypes.STATUS_AUTO_PAUSED:
			return [UiKit.WARN_INK, UiKit.WARN_BG]
		ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
			return [UiKit.ACCENT, UiKit.ACCENT_SOFT]
		ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
			return [UiKit.MUTED, UiKit.PAPER_DEEP]
	return [UiKit.OK, UiKit.OK_SOFT]


func _ratio(value: int, target: int) -> float:
	if target <= 0:
		return 1.0
	return float(value) / float(target)


func _ratio_float(value: float, target: float) -> float:
	if target <= 0.0:
		return 1.0
	return value / target


func _points_text(gap: float) -> String:
	return "%.1f" % (gap * 100.0)


func _time_text(ts: int) -> String:
	if ts <= 0:
		return "--:--"
	var value := Time.get_datetime_dict_from_unix_time(ts)
	return "%02d/%02d %02d:%02d" % [int(value.get("day", 1)), int(value.get("month", 1)), int(value.get("hour", 0)), int(value.get("minute", 0))]


func _now() -> int:
	return int(Time.get_unix_time_from_system())
