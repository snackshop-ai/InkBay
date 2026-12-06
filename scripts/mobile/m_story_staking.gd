class_name MStoryStakingView
extends Control

const STAKE_LIVE := preload("res://scripts/mobile/stake_live_quote.gd")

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
	back.pressed.connect(app.go_back)
	# Nút "Cách hoạt động" nằm cùng hàng với "Quay lại": tiêu đề dài ở tiếng
	# Đức/Nga/Tây Ban Nha không còn bị nút chen ngang đẩy trang rộng quá khung.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(back)
	var top_fill := Control.new()
	top_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_fill)
	top.add_child(ExplainComponents.info_button(app, "stake"))
	col.add_child(top)
	col.add_child(_header())
	col.add_child(_wallet_role_switcher())
	col.add_child(_leaderboard_section())
	col.add_child(_my_stakes_panel())
	col.add_child(UiKit.wrap("INK stake được khóa đến kỳ hạn và hoàn lại đúng 100% gốc. Điểm đẩy hạng chỉ là chỉ số xếp hạng, không phát sinh INK thưởng hay lãi.", 8, UiKit.MUTED))

func _header() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var kicker := UiKit.tracked("INKBAY · STAKING HUB", 7, UiKit.ACCENT, 2)
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(kicker)
	var title := UiKit.label("Đẩy hạng truyện", 25, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(title)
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
	heading.add_theme_constant_override("separation", 6)
	var heading_title := UiKit.label("Truyện nổi bật", 16, UiKit.INK, true)
	heading_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_title)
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
	text.add_child(UiKit.wrap(str(story.get("title", "Tác phẩm")), 11, UiKit.INK, true))
	text.add_child(UiKit.wrap("%s · %s" % [str(story.get("author", "Tác giả")), str(story.get("genre", "Truyện chữ"))], 7, UiKit.MUTED))
	var pills := HFlowContainer.new()
	pills.add_theme_constant_override("h_separation", 4)
	pills.add_theme_constant_override("v_separation", 4)
	if rank == 1: pills.add_child(UiKit.badge("Top 1 Đề cử", UiKit.GOLD, UiKit.WARN_BG))
	if rank <= 3: pills.add_child(UiKit.badge("Nổi bật tuần", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	if float(entry.get("community_staked_leaf", 0.0)) > 0.0: pills.add_child(UiKit.badge("Được cộng đồng stake", UiKit.OK, UiKit.OK_SOFT))
	text.add_child(pills)
	top.add_child(text)
	box.add_child(top)
	var split := UiKit.flow(5)
	split.add_child(UiKit.label("Cộng đồng %s INK" % UiKit.token(float(entry.get("community_staked_leaf", 0.0))), 8, UiKit.ACCENT))
	split.add_child(UiKit.label("·", 8, UiKit.MUTED))
	split.add_child(UiKit.label("Tác giả %s INK" % UiKit.token(float(entry.get("author_staked_leaf", 0.0))), 8, UiKit.GOLD))
	box.add_child(split)
	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 6)
	var score_caption := UiKit.label("Boost Score", 8, UiKit.MUTED)
	# Nhãn "Boost Score" giữ bề rộng tự nhiên; nếu cả hai cùng mở rộng thì ô
	# điểm bị chia đôi và câu "điểm · INK đang khóa" rơi xuống từng ký tự.
	score_caption.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	score_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_row.add_child(score_caption)
	var score_value := UiKit.label("%.3f điểm · %s INK đang khóa" % [float(entry.get("effective_boost_score", 0.0)), UiKit.token(float(entry.get("total_staked_leaf", 0.0)))], 9, UiKit.INK, true)
	score_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	score_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_row.add_child(score_value)
	box.add_child(score_row)
	var stake := UiKit.button("+ Stake đẩy hạng", true, 9)
	stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake.custom_minimum_size = Vector2(0, 34)
	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id, str(app.current_user_id))
	stake.disabled = not bool(eligibility.get("ok", false))
	var stake_reason := StoryStakingEngine.reason_text(eligibility)
	if stake.disabled:
		stake.text = AppLanguage.t("Stake không khả dụng")
		stake.tooltip_text = AppLanguage.t(stake_reason)
	stake.pressed.connect(func() -> void: _open_stake_modal(story_id, 100.0, 30))
	box.add_child(stake)
	return card

func _open_stake_modal(story_id: String, initial_amount: float = 100.0, initial_days: int = 30) -> void:
	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id, str(app.current_user_id))
	if not bool(eligibility.get("ok", false)):
		app.toast(AppLanguage.t(StoryStakingEngine.reason_text(eligibility)))
		return
	var ranking: Dictionary = app.story_staking.ranking_for(story_id)
	var story: Dictionary = ranking.get("story", {})
	if story.is_empty(): return
	var sheet: Dictionary = app.open_sheet("Stake INK vào truyện", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap(str(story.get("title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Hạng #%d · %s INK đang stake · Cộng đồng %s / Tác giả %s INK" % [_rank_for(story_id), UiKit.token(float(ranking.get("total_staked_leaf", 0.0))), UiKit.token(float(ranking.get("community_staked_leaf", 0.0))), UiKit.token(float(ranking.get("author_staked_leaf", 0.0)))], 8, UiKit.MUTED))
	box.add_child(UiKit.badge("Độc giả ủng hộ", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(_field_label("Số INK stake"))
	var amount_input := _line_edit(str(int(initial_amount)))
	amount_input.placeholder_text = "Nhập INK"
	box.add_child(amount_input)
	var amount_preset_entries: Array = []
	var amount_presets := HFlowContainer.new()
	amount_presets.add_theme_constant_override("h_separation", 5)
	for preset_amount in [50, 100, 250, 500]:
		var preset := UiKit.chip("%d INK" % int(preset_amount), false, 8)
		amount_preset_entries.append({"button": preset, "value": int(preset_amount)})
		amount_presets.add_child(preset)
	box.add_child(amount_presets)
	box.add_child(_field_label("Kỳ hạn stake"))
	var duration_input := _line_edit(str(initial_days))
	duration_input.placeholder_text = "Số ngày"
	box.add_child(duration_input)
	var duration_preset_entries: Array = []
	var duration_presets := HFlowContainer.new()
	duration_presets.add_theme_constant_override("h_separation", 5)
	for preset_days in [30, 60, 90, 180]:
		var preset := UiKit.chip("%d ngày - %.1fx" % [int(preset_days), app.story_staking.duration_multiplier(int(preset_days))], false, 8)
		duration_preset_entries.append({"button": preset, "value": int(preset_days)})
		duration_presets.add_child(preset)
	box.add_child(duration_presets)
	var summary := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 3)
	summary.add_child(summary_box)
	var multiplier_label := UiKit.wrap("Hệ số kỳ hạn: %.1fx" % app.story_staking.duration_multiplier(initial_days), 9, UiKit.INK_2)
	var score_label := UiKit.wrap(_score_text(app.story_staking.boost_score(initial_amount, initial_days)), 10, UiKit.ACCENT, true)
	var rank_label := UiKit.wrap(_rank_placeholder_text(), 9, UiKit.INK_2)
	var unlock_label := UiKit.wrap("Tự động hoàn: %s" % app.story_staking.time_label(app.story_staking.simulated_now + initial_days * 86400), 8, UiKit.MUTED)
	var refund_label := UiKit.wrap("Hoàn lại 100%% gốc · %s INK" % UiKit.token(initial_amount), 9, UiKit.OK, true)
	for summary_label in [multiplier_label, score_label, rank_label, unlock_label, refund_label]: summary_box.add_child(summary_label)
	box.add_child(summary)
	var swap_box := VBoxContainer.new()
	swap_box.add_theme_constant_override("separation", 4)
	swap_box.add_child(UiKit.wrap("Thiếu INK khả dụng? Nạp thêm vào ví rồi quay lại stake.", 8, UiKit.MUTED))
	var deposit_button := UiKit.ghost_button("Nạp thêm INK", 9)
	deposit_button.pressed.connect(func() -> void: app.open_wallet_deposit())
	swap_box.add_child(deposit_button)
	swap_box.visible = false
	box.add_child(swap_box)
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var duration := int(round(WalletTypes.parse_amount(duration_input.text)))
		var result: Dictionary = app.story_staking.create_stake(story_id, amount, duration, "reader", str(app.store.creator_author), str(app.current_user_id))
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · hoàn 100%% sau %d ngày" % [UiKit.token(amount), duration])
		_render()
	)
	footer.add_child(confirm)
	var quote_state: Dictionary = {"revision": 0}
	var update_quote := func(_text: String = "") -> void:
		quote_state["revision"] = int(quote_state.get("revision", 0)) + 1
		var quote_revision := int(quote_state["revision"])
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(duration_input.text)))
		var valid: bool = amount > 0.0 and days >= 1 and days <= 180
		multiplier_label.text = AppLanguage.tf("Hệ số kỳ hạn: %.1fx", [app.story_staking.duration_multiplier(days)])
		score_label.text = _score_text(app.story_staking.boost_score(amount, days))
		unlock_label.text = AppLanguage.tf("Tự động hoàn: %s", [app.story_staking.time_label(app.story_staking.simulated_now + days * 86400)])
		refund_label.text = AppLanguage.tf("Hoàn lại 100%% gốc · %s INK", [UiKit.token(amount)])
		var available_balance: float = float(app.wallet_state.available_leaf)
		var insufficient_balance: bool = amount > available_balance
		confirm.disabled = not valid or insufficient_balance
		swap_box.visible = amount > 0.0 and insufficient_balance
		if not valid:
			confirm.tooltip_text = "Nhập số INK hợp lệ và kỳ hạn từ 1 đến 180 ngày."
		elif insufficient_balance:
			confirm.tooltip_text = "Số dư khả dụng chưa đủ; hãy nạp thêm INK hoặc giảm số stake."
		else: confirm.tooltip_text = ""
		if valid:
			_refresh_projected_rank_after_frame(story_id, amount, days, rank_label, quote_revision, quote_state)
		else:
			rank_label.text = _rank_placeholder_text()
	for preset_entry in amount_preset_entries:
		var amount_preset_button: Button = preset_entry["button"]
		amount_preset_button.pressed.connect(_set_stake_input.bind(amount_input, str(preset_entry["value"]), update_quote))
	for preset_entry in duration_preset_entries:
		var duration_preset_button: Button = preset_entry["button"]
		duration_preset_button.pressed.connect(_set_stake_input.bind(duration_input, str(preset_entry["value"]), update_quote))
	amount_input.text_changed.connect(update_quote)
	duration_input.text_changed.connect(update_quote)
	update_quote.call()
	var live_quote := STAKE_LIVE.new()
	box.add_child(live_quote)
	live_quote.setup(amount_input, duration_input, update_quote)

func _my_stakes_panel() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(UiKit.label("Vị thế của tôi", 16, UiKit.INK, true))
	section.add_child(UiKit.wrap("Tổng INK đang khóa: %s INK" % UiKit.token(app.story_staking.total_staked_leaf()), 9, UiKit.MUTED))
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
		if history.is_empty(): section.add_child(UiKit.wrap("Chưa có khoản tự động hoàn.", 8, UiKit.MUTED))
		for stake_position in history: section.add_child(_refund_card(stake_position))
	return section
func _my_position_card(stake_position: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var role := "Tác giả" if str(stake_position.get("role", "")) == "author" else "Độc giả"
	box.add_child(UiKit.wrap(str(stake_position.get("story_title", "Tác phẩm")), 10, UiKit.INK, true))
	box.add_child(UiKit.wrap("%s · %s INK · %d ngày · hệ số %.1fx" % [role, UiKit.token(float(stake_position.get("amount_leaf", 0.0))), int(stake_position.get("duration_days", 1)), app.story_staking.duration_multiplier(int(stake_position.get("duration_days", 1)))], 8, UiKit.MUTED))
	var duration_seconds := maxi(1, int(stake_position.get("unlock_at", 0)) - int(stake_position.get("start_at", 0)))
	var elapsed := clampf(float(app.story_staking.simulated_now - int(stake_position.get("start_at", 0))) / float(duration_seconds), 0.0, 1.0)
	box.add_child(UiKit.progress(elapsed, 1.0, UiKit.ACCENT, 5))
	box.add_child(UiKit.wrap("Còn %s · tự hoàn %s" % [app.story_staking.remaining_label(int(stake_position.get("unlock_at", 0))), app.story_staking.time_label(int(stake_position.get("unlock_at", 0)))], 8, UiKit.INK_2))
	return card

func _refund_card(stake_position: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.OK_SOFT, 12, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.25), 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.wrap("%s · +%s INK" % [str(stake_position.get("story_title", "Tác phẩm")), UiKit.token(float(stake_position.get("amount_leaf", 0.0)))], 10, UiKit.INK, true))
	box.add_child(UiKit.wrap("Đã hoàn đủ 100% · %s" % app.story_staking.time_label(int(stake_position.get("refunded_at", 0))), 8, UiKit.OK))
	return card

func _field_label(text: String) -> Control:
	return UiKit.wrap(text, 9, UiKit.MUTED)

func _set_stake_input(input: LineEdit, value: String, update_quote: Callable) -> void:
	input.text = value
	update_quote.call()

func _score_text(score: float) -> String:
	var template := AppLanguage.t("Boost Score cộng thêm: %.1f điểm")
	return template.replace("%.1f", "%.3f" % score)

func _rank_placeholder_text() -> String:
	return AppLanguage.t("Thứ hạng dự kiến: #%d").replace("#%d", "—")

func _refresh_projected_rank_after_frame(story_id: String, amount: float, days: int, rank_label: Label, quote_revision: int, quote_state: Dictionary) -> void:
	await get_tree().process_frame
	if not is_instance_valid(rank_label) or int(quote_state.get("revision", -1)) != quote_revision:
		return
	rank_label.text = AppLanguage.tf("Thứ hạng dự kiến: #%d", [app.story_staking.projected_rank(story_id, amount, days, "reader")])

func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 38)
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	return input
func _rank_for(story_id: String) -> int:
	for entry in app.story_staking.rankings():
		if str(entry.get("story_id", "")) == story_id: return int(entry.get("rank", 0))
	return 0
