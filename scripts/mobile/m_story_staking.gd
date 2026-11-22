class_name MStoryStakingView
extends Control

var app: Control
var stake_panel_tab := "active"

func build(p_app: Control) -> void:
	app = p_app
	_render()

func _render() -> void:
	for child in get_children(): child.queue_free()
	var page := MobileUi.page(16, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(app.back_to_tab)
	col.add_child(back)
	col.add_child(_header())
	col.add_child(_wallet_role_switcher())
	col.add_child(_leaderboard_section())
	col.add_child(_my_stakes_panel())
	col.add_child(UiKit.wrap("INK stake được khóa đến kỳ hạn và hoàn lại đúng 100% gốc. Điểm đẩy hạng chỉ là chỉ số xếp hạng, không phát sinh INK thưởng hay lãi.", 8, UiKit.MUTED))

func _header() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(UiKit.tracked("INKWELL · STAKING HUB", 7, UiKit.ACCENT, 2))
	box.add_child(UiKit.label("Đẩy hạng truyện", 25, UiKit.INK, true))
	box.add_child(UiKit.wrap("Ủng hộ truyện bằng INK có kỳ hạn. Kỳ hạn dài tăng điểm xếp hạng; gốc tự hoàn khi đáo hạn.", 9, UiKit.MUTED))
	return box

func _wallet_role_switcher() -> Control:
	var wallet: WalletState = app.wallet_state
	var card := UiKit.panel(UiKit.PINE, 15, Color("#475a4f"), 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var balances := HBoxContainer.new()
	balances.add_theme_constant_override("separation", 4)
	balances.add_child(_balance_chip("KHẢ DỤNG", "%s INK" % UiKit.token(wallet.available_leaf)))
	balances.add_child(_balance_chip("ĐANG STAKE", "%s INK" % UiKit.token(app.story_staking.total_staked_leaf())))
	balances.add_child(_balance_chip("PI", "%.2f Pi" % wallet.pi_balance))
	box.add_child(balances)
	box.add_child(UiKit.wrap("Chỉ độc giả không phát hành hoặc dịch truyện đó mới được stake. Tác giả và dịch giả không thể tự đẩy hạng các truyện mình phụ trách.", 7, Color(0.96, 0.92, 0.85, 0.58)))
	return card

func _balance_chip(title: String, value: String) -> Control:
	var chip := UiKit.panel(Color(1, 1, 1, 0.07), 9, Color(1, 1, 1, 0.08), 1, Vector4(7, 6, 7, 6))
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	chip.add_child(box)
	box.add_child(UiKit.tracked(title, 5, Color(0.96, 0.92, 0.85, 0.55), 1))
	box.add_child(UiKit.label(value, 9, UiKit.CREAM, true))
	return chip

func _leaderboard_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	var heading := HBoxContainer.new()
	heading.add_child(UiKit.label("Truyện nổi bật", 16, UiKit.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(gap)
	heading.add_child(UiKit.badge("THEO BOOST SCORE", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	section.add_child(heading)
	section.add_child(UiKit.wrap("Xếp hạng = điểm cộng đồng + điểm Tác giả sau khi áp trần 40%. INK đang stake là tổng gốc còn khóa.", 8, UiKit.MUTED))
	for entry in app.story_staking.rankings():
		section.add_child(_story_rank_card(entry))
	return section

func _story_rank_card(entry: Dictionary) -> Control:
	var story: Dictionary = entry.get("story", {})
	var story_id := str(entry.get("story_id", ""))
	var rank := int(entry.get("rank", 0))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	var rank_chip := UiKit.badge("#%d" % rank, UiKit.GOLD if rank == 1 else UiKit.ACCENT, UiKit.WARN_BG if rank == 1 else UiKit.ACCENT_SOFT)
	top.add_child(rank_chip)
	top.add_child(MobileUi.cover(story, 38, 52, 12, 8, false))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	text.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 11, UiKit.INK, true))
	text.add_child(UiKit.label("%s · %s" % [str(story.get("author", "Tác giả")), str(story.get("genre", "Truyện chữ"))], 7, UiKit.MUTED))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 4)
	pills.add_theme_constant_override("v_separation", 4)
	if rank == 1: pills.add_child(UiKit.badge("Top 1 Đề cử", UiKit.GOLD, UiKit.WARN_BG))
	if rank <= 3: pills.add_child(UiKit.badge("Nổi bật tuần", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	if float(entry.get("community_staked_leaf", 0.0)) > 0.0: pills.add_child(UiKit.badge("Được cộng đồng stake", UiKit.OK, UiKit.OK_SOFT))
	text.add_child(pills)
	top.add_child(text)
	box.add_child(top)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 5)
	split.add_child(UiKit.label("Cộng đồng %s INK" % UiKit.token(float(entry.get("community_staked_leaf", 0.0))), 8, UiKit.ACCENT))
	split.add_child(UiKit.label("·", 8, UiKit.MUTED))
	split.add_child(UiKit.label("Tác giả %s INK" % UiKit.token(float(entry.get("author_staked_leaf", 0.0))), 8, UiKit.GOLD))
	box.add_child(split)
	var score_row := HBoxContainer.new()
	score_row.add_child(UiKit.label("Boost Score", 8, UiKit.MUTED))
	var score_gap := Control.new()
	score_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_row.add_child(score_gap)
	score_row.add_child(UiKit.label("%.1f điểm · %s INK đang khóa" % [float(entry.get("effective_boost_score", 0.0)), UiKit.token(float(entry.get("total_staked_leaf", 0.0)))], 9, UiKit.INK, true))
	box.add_child(score_row)
	if bool(entry.get("author_score_capped", false)): box.add_child(UiKit.wrap("Điểm stake Tác giả đang chịu trần chống thao túng 40%.", 7, UiKit.WARN_INK))
	var stake := UiKit.button("+ Stake đẩy hạng", true, 9)
	stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake.custom_minimum_size = Vector2(0, 34)
	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id)
	stake.disabled = not bool(eligibility.get("ok", false))
	if stake.disabled:
		stake.text = "Stake không khả dụng"
		stake.tooltip_text = str(eligibility.get("message", "Không đủ điều kiện stake."))
	stake.pressed.connect(func() -> void: _open_stake_modal(story_id, 100.0, 7))
	box.add_child(stake)
	if stake.disabled: box.add_child(UiKit.wrap(str(eligibility.get("message", "Không đủ điều kiện stake.")), 7, UiKit.WARN_INK))
	return card

func _open_stake_modal(story_id: String, initial_amount: float = 100.0, initial_days: int = 7) -> void:
	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id)
	if not bool(eligibility.get("ok", false)):
		app.toast(str(eligibility.get("message", "Không đủ điều kiện stake.")))
		return
	var ranking: Dictionary = app.story_staking.ranking_for(story_id)
	var story: Dictionary = ranking.get("story", {})
	if story.is_empty(): return
	var sheet: Dictionary = app.open_sheet("Stake INK vào truyện", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Hạng #%d · %s INK đang stake · Cộng đồng %s / Tác giả %s INK" % [_rank_for(story_id), UiKit.token(float(ranking.get("total_staked_leaf", 0.0))), UiKit.token(float(ranking.get("community_staked_leaf", 0.0))), UiKit.token(float(ranking.get("author_staked_leaf", 0.0)))], 8, UiKit.MUTED))
	box.add_child(UiKit.badge("Độc giả ủng hộ", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(_field_label("Số INK stake"))
	var amount_input := _line_edit(str(int(initial_amount)))
	amount_input.placeholder_text = "Nhập INK"
	box.add_child(amount_input)
	var amount_presets := HFlowContainer.new()
	amount_presets.add_theme_constant_override("h_separation", 5)
	for preset_amount in [50, 100, 250, 500]:
		var preset := UiKit.chip("%d INK" % int(preset_amount), false, 8)
		preset.pressed.connect(func() -> void:
			amount_input.text = str(int(preset_amount))
		)
		amount_presets.add_child(preset)
	box.add_child(amount_presets)
	var pi_equivalent := UiKit.label("≈ %.2f Pi · tỷ giá 100 INK = 1 Pi" % (initial_amount / WalletTypes.RATE_INK_PER_PI), 8, UiKit.MUTED)
	box.add_child(pi_equivalent)
	box.add_child(_field_label("Kỳ hạn stake · từ 1 đến 90 ngày"))
	var duration_input := _line_edit(str(initial_days))
	duration_input.placeholder_text = "Số ngày"
	box.add_child(duration_input)
	var duration_presets := HFlowContainer.new()
	duration_presets.add_theme_constant_override("h_separation", 5)
	for preset_days in [3, 7, 14, 30]:
		var preset := UiKit.chip("%d ngày · %.1fx" % [int(preset_days), app.story_staking.duration_multiplier(int(preset_days))], false, 8)
		preset.pressed.connect(func() -> void: duration_input.text = str(int(preset_days)))
		duration_presets.add_child(preset)
	box.add_child(duration_presets)
	var summary := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 3)
	summary.add_child(summary_box)
	var multiplier_label := UiKit.label("Hệ số kỳ hạn: %.1fx" % app.story_staking.duration_multiplier(initial_days), 9, UiKit.INK_2)
	var score_label := UiKit.label("Boost Score cộng thêm: %.1f điểm" % (initial_amount * app.story_staking.duration_multiplier(initial_days)), 10, UiKit.ACCENT, true)
	var rank_label := UiKit.label("Thứ hạng dự kiến: #%d" % app.story_staking.projected_rank(story_id, initial_amount, initial_days, "reader"), 9, UiKit.INK_2)
	var unlock_label := UiKit.label("Tự động hoàn: %s" % app.story_staking.time_label(app.story_staking.simulated_now + initial_days * 86400), 8, UiKit.MUTED)
	var refund_label := UiKit.label("Hoàn lại 100%% gốc · %s INK" % UiKit.token(initial_amount), 9, UiKit.OK, true)
	for summary_label in [multiplier_label, score_label, rank_label, unlock_label, refund_label]: summary_box.add_child(summary_label)
	box.add_child(summary)
	var swap_box := VBoxContainer.new()
	swap_box.add_theme_constant_override("separation", 4)
	swap_box.add_child(UiKit.wrap("Thiếu INK khả dụng? Đổi Pi ngay trong form theo tỷ giá 1 Pi = 100 INK.", 8, UiKit.MUTED))
	var swap_pi := _line_edit("1")
	swap_pi.placeholder_text = "Số Pi muốn đổi"
	swap_box.add_child(swap_pi)
	var swap_button := UiKit.ghost_button("Đổi Pi → INK", 9)
	swap_button.pressed.connect(func() -> void: _swap_pi_for_stake(story_id, amount_input, duration_input, swap_pi))
	swap_box.add_child(swap_button)
	box.add_child(swap_box)
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var duration := int(round(WalletTypes.parse_amount(duration_input.text)))
		var result: Dictionary = app.story_staking.create_stake(story_id, amount, duration, "reader", str(app.store.creator_author))
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · hoàn 100%% sau %d ngày" % [UiKit.token(amount), duration])
		_render()
	)
	footer.add_child(confirm)
	var update_quote := func(_text: String = "") -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(duration_input.text)))
		var valid: bool = amount > 0.0 and days >= 1 and days <= 90
		pi_equivalent.text = "≈ %.2f Pi · tỷ giá 100 INK = 1 Pi" % (amount / WalletTypes.RATE_INK_PER_PI)
		multiplier_label.text = "Hệ số kỳ hạn: %.1fx" % app.story_staking.duration_multiplier(days)
		score_label.text = "Boost Score cộng thêm: %.1f điểm" % app.story_staking.boost_score(amount, days)
		rank_label.text = "Thứ hạng dự kiến: #%d" % app.story_staking.projected_rank(story_id, amount, days, "reader")
		unlock_label.text = "Tự động hoàn: %s" % app.story_staking.time_label(app.story_staking.simulated_now + days * 86400)
		refund_label.text = "Hoàn lại 100%% gốc · %s INK" % UiKit.token(amount)
		confirm.disabled = not valid or amount > app.wallet_state.available_leaf
		if not valid:
			confirm.tooltip_text = "Nhập số INK hợp lệ và kỳ hạn từ 1 đến 90 ngày."
		elif amount > app.wallet_state.available_leaf:
			confirm.tooltip_text = "Số dư khả dụng chưa đủ; hãy đổi Pi → INK hoặc giảm số stake."
		else: confirm.tooltip_text = ""
	amount_input.text_changed.connect(update_quote)
	duration_input.text_changed.connect(update_quote)
	update_quote.call()

func _swap_pi_for_stake(story_id: String, amount_input: LineEdit, duration_input: LineEdit, pi_input: LineEdit) -> void:
	var pi_amount := WalletTypes.parse_amount(pi_input.text)
	var result: Dictionary = app.wallet_state.swap("pi_to_leaf", pi_amount)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không đổi được Pi sang INK.")))
		return
	var amount := WalletTypes.parse_amount(amount_input.text)
	var days := int(round(WalletTypes.parse_amount(duration_input.text)))
	var converted := float(result.get("output", 0.0))
	app.toast("Đã đổi %.2f Pi → %s INK" % [pi_amount, UiKit.token(converted)])
	app._close_sheets()
	_render()
	_open_stake_modal(story_id, amount, days)

func _my_stakes_panel() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(UiKit.label("Vị thế của tôi", 16, UiKit.INK, true))
	section.add_child(UiKit.label("Tổng INK đang khóa: %s INK" % UiKit.token(app.story_staking.total_staked_leaf()), 9, UiKit.MUTED))
	var time_card := UiKit.panel(UiKit.WARN_BG, 13, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var time_box := VBoxContainer.new()
	time_box.add_theme_constant_override("separation", 5)
	time_card.add_child(time_box)
	time_box.add_child(UiKit.label("Time Simulator", 11, UiKit.INK, true))
	time_box.add_child(UiKit.label("Mốc hiện tại · %s" % app.story_staking.time_label(app.story_staking.simulated_now), 8, UiKit.MUTED))
	var time_buttons := HFlowContainer.new()
	time_buttons.add_theme_constant_override("h_separation", 4)
	for day_step in [1, 7, 30]:
		var days := int(day_step)
		var advance := UiKit.ghost_button("+%d ngày" % days, 8)
		advance.pressed.connect(func() -> void: _advance_time(days))
		time_buttons.add_child(advance)
	var next_due := UiKit.ghost_button("Tua đến hạn gần nhất", 8)
	next_due.pressed.connect(func() -> void: _advance_to_nearest())
	time_buttons.add_child(next_due)
	time_box.add_child(time_buttons)
	section.add_child(time_card)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	var active_tab := UiKit.chip("Đang stake", stake_panel_tab == "active", 9)
	active_tab.pressed.connect(func() -> void: stake_panel_tab = "active"; _render())
	var history_tab := UiKit.chip("Đã tự động hoàn trả", stake_panel_tab == "history", 9)
	history_tab.pressed.connect(func() -> void: stake_panel_tab = "history"; _render())
	tabs.add_child(active_tab)
	tabs.add_child(history_tab)
	section.add_child(tabs)
	if stake_panel_tab == "active":
		var positions: Array = app.story_staking.my_active_positions()
		if positions.is_empty(): section.add_child(UiKit.wrap("Chưa có vị thế đang stake.", 8, UiKit.MUTED))
		for stake_position in positions: section.add_child(_my_position_card(stake_position))
	else:
		var history: Array = app.story_staking.my_refund_history()
		if history.is_empty(): section.add_child(UiKit.wrap("Chưa có khoản tự động hoàn. Có thể dùng mô phỏng thời gian để kiểm thử.", 8, UiKit.MUTED))
		for stake_position in history: section.add_child(_refund_card(stake_position))
	return section
func _my_position_card(stake_position: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var role := "Tác giả" if str(stake_position.get("role", "")) == "author" else "Độc giả"
	box.add_child(UiKit.label(str(stake_position.get("story_title", "Tác phẩm")), 10, UiKit.INK, true))
	box.add_child(UiKit.label("%s · %s INK · %d ngày · hệ số %.1fx" % [role, UiKit.token(float(stake_position.get("amount_leaf", 0.0))), int(stake_position.get("duration_days", 1)), app.story_staking.duration_multiplier(int(stake_position.get("duration_days", 1)))], 8, UiKit.MUTED))
	var duration_seconds := maxi(1, int(stake_position.get("unlock_at", 0)) - int(stake_position.get("start_at", 0)))
	var elapsed := clampf(float(app.story_staking.simulated_now - int(stake_position.get("start_at", 0))) / float(duration_seconds), 0.0, 1.0)
	box.add_child(UiKit.progress(elapsed, 1.0, UiKit.ACCENT, 5))
	box.add_child(UiKit.label("Còn %s · tự hoàn %s" % [app.story_staking.remaining_label(int(stake_position.get("unlock_at", 0))), app.story_staking.time_label(int(stake_position.get("unlock_at", 0)))], 8, UiKit.INK_2))
	var force := UiKit.ghost_button("Đáo hạn ngay vị thế này · demo", 8)
	force.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	force.pressed.connect(func() -> void: _force_position(str(stake_position.get("id", ""))))
	box.add_child(force)
	return card

func _refund_card(stake_position: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.OK_SOFT, 12, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.25), 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.label("%s · +%s INK" % [str(stake_position.get("story_title", "Tác phẩm")), UiKit.token(float(stake_position.get("amount_leaf", 0.0)))], 10, UiKit.INK, true))
	box.add_child(UiKit.label("Đã hoàn đủ 100% · %s" % app.story_staking.time_label(int(stake_position.get("refunded_at", 0))), 8, UiKit.OK))
	return card

func _advance_time(days: int) -> void:
	var refunds: Array = app.story_staking.advance_days(days)
	_after_time_change(refunds)

func _advance_to_nearest() -> void:
	var refunds: Array = app.story_staking.advance_to_nearest_due()
	_after_time_change(refunds)

func _force_position(position_id: String) -> void:
	var refunds: Array = app.story_staking.force_position_due(position_id)
	_after_time_change(refunds)

func _after_time_change(refunds: Array) -> void:
	if refunds.is_empty():
		app.toast("Đã tua thời gian · chưa có vị thế nào đến hạn.")
	else:
		var total := 0.0
		for stake_position in refunds: total += float(stake_position.get("amount_leaf", 0.0))
		app.toast("Đã tự động hoàn %s INK gốc · xếp hạng được cập nhật." % UiKit.token(total))
	_render()

func _field_label(text: String) -> Control:
	return UiKit.label(text, 9, UiKit.MUTED)

func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 38)
	input.add_theme_font_size_override("font_size", 11)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	return input
func _rank_for(story_id: String) -> int:
	for entry in app.story_staking.rankings():
		if str(entry.get("story_id", "")) == story_id: return int(entry.get("rank", 0))
	return 0
