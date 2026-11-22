class_name MProfileView
extends Control

const REFERRAL_CODE := "HAVU-READ"
const LANG_NAMES := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}
const LANG_ORDER := ["en", "ja", "ko", "es", "fr", "zh"]
const PROFILE_NATIVE_LANGUAGES := {"vi": "Tiếng Việt", "en": "Tiếng Anh", "ja": "Tiếng Nhật"}

static var translator_status := "none"
static var translator_langs: Array = []
static var restore_scroll := -1

var app: Control
var page_scroll: ScrollContainer


func build(p_app: Control) -> void:
	app = p_app
	var page := MobileUi.page(18, 6, 30)
	page_scroll = page["scroll"]
	add_child(page_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 17)
	col.add_child(_identity())
	col.add_child(_wallet_card())
	col.add_child(_native_verification_card())
	col.add_child(_role_entry_cards())
	col.add_child(_moderator_section())
	col.add_child(_language_section())
	col.add_child(_activity_shortcuts())
	col.add_child(_author_card())
	col.add_child(_translator_section())
	col.add_child(_market_section())
	col.add_child(_achievements())
	col.add_child(_reader_controls_card())
	col.add_child(_notification_settings_card())
	col.add_child(_settings_card())
	col.add_child(UiKit.wrap("Hồ sơ và tài sản là dữ liệu mô phỏng trên máy. Giao dịch on-chain trong bản demo không dùng tiền thật.", 8, UiKit.MUTED))
	if restore_scroll >= 0:
		var target := restore_scroll
		restore_scroll = -1
		_restore_scroll.call_deferred(target)
	else:
		_scroll_to_top.call_deferred()


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _scroll_to_top() -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = 0
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = 0


func _refresh_keep_position() -> void:
	if is_instance_valid(page_scroll):
		restore_scroll = page_scroll.scroll_vertical
	app.show_profile()


func _profile() -> Dictionary:
	var profile: Dictionary = app.store.author_profile(str(app.store.creator_author))
	profile["name"] = str(app.store.settings.get("profile_display_name", profile.get("name", app.store.creator_author)))
	profile["handle"] = str(app.store.settings.get("profile_pen_name", profile.get("handle", "")))
	profile["bio"] = str(app.store.settings.get("profile_bio", profile.get("bio", "Người yêu truyện chữ.")))
	return profile


func _identity() -> Control:
	var profile := _profile()
	var account_name := str(profile.get("name", app.store.creator_author))
	var tone := Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT)
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 14, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 11)
	box.add_child(top)
	top.add_child(MobileUi.avatar(account_name, tone, 58, 22))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	top.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(account_name, 23, UiKit.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	if app.store.author_badge_active():
		name_row.add_child(MobileUi.verified_badge("ĐÃ XÁC THỰC", 7))
	else:
		name_row.add_child(UiKit.badge("NGƯỜI ĐỌC", UiKit.MUTED, UiKit.PAPER_DEEP))
	info.add_child(name_row)
	info.add_child(UiKit.label("%s · Thành viên từ 2023" % str(profile.get("handle", "")), 9, UiKit.MUTED))
	var bio := UiKit.wrap(str(profile.get("bio", "Người đọc truyện Việt.")), 9, UiKit.INK_2)
	info.add_child(bio)

	var role_chips := HFlowContainer.new()
	role_chips.add_theme_constant_override("h_separation", 4)
	role_chips.add_theme_constant_override("v_separation", 4)
	role_chips.add_child(UiKit.badge("Độc giả", UiKit.MUTED, UiKit.PAPER_DEEP))
	var verified_languages: Array = app.store.translator.get("reviewer", {}).get("verified_languages", [])
	for language_code in verified_languages:
		role_chips.add_child(UiKit.badge("Đã xác thực %s" % str(PROFILE_NATIVE_LANGUAGES.get(str(language_code), str(language_code))), UiKit.OK, UiKit.OK_SOFT))
	if app.store.translator_tier() != "none":
		role_chips.add_child(UiKit.badge("Dịch giả", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	if app.store.author_status() != "reader":
		role_chips.add_child(UiKit.badge("Tác giả", UiKit.GOLD, UiKit.WARN_BG))
	info.add_child(role_chips)

	var edit := UiKit.ghost_button("Chỉnh sửa", 8)
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.pressed.connect(_open_profile_edit)
	top.add_child(edit)

	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 6)
	var wallet_address := WalletTypes.PI_WALLET_ADDRESS
	var address := wallet_address.substr(0, 7) + "…" + wallet_address.substr(wallet_address.length() - 4, 4)
	var wallet_chip := UiKit.chip("◈ " + address, false, 9)
	wallet_chip.custom_minimum_size = Vector2(0, 28)
	wallet_chip.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(wallet_address)
		app.toast("Đã sao chép mã ví")
	)
	identity.add_child(wallet_chip)
	identity.add_child(UiKit.badge("Pi Network", UiKit.PINE, UiKit.GOLD_BRIGHT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(fill)
	identity.add_child(UiKit.badge("KYC ✓", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(identity)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_stat(MobileUi.followers(int(profile.get("followers", 0))), "NGƯỜI THEO DÕI"))
	stats.add_child(_stat_rule())
	stats.add_child(_stat(str(app.store.reading_stories().size()), "ĐANG ĐỌC"))
	stats.add_child(_stat_rule())
	stats.add_child(_stat("%d ngày" % app.store.streak, "CHUỖI ĐỌC"))
	box.add_child(stats)
	return card


func _author_card() -> Control:
	var status: String = app.store.author_status()
	if status == "reader":
		return _author_invite_card()
	if status == "revoked":
		return _author_revoked_card()
	if status in ["withdrawn", "committed"]:
		return _author_settled_card(status)
	return _author_progress_card()


func _author_seal(glyph: String, fg: Color, bg: Color, diameter: int = 38) -> Control:
	var seal := UiKit.panel(bg, int(diameter / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(diameter, diameter)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := UiKit.label(glyph, int(diameter * 0.4), fg, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(label)
	return seal


func _author_invite_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.48), 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.add_child(_author_seal("✦", UiKit.GOLD_BRIGHT, UiKit.PINE, 34))
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_theme_constant_override("separation", 1)
	head.add_child(UiKit.tracked("CHƯƠNG TRÌNH TÁC GIẢ", 7, UiKit.GOLD, 2))
	head.add_child(UiKit.label("Trở thành Tác giả", 18, UiKit.INK, true))
	top.add_child(head)
	top.add_child(UiKit.badge("100 PI", UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(top)
	box.add_child(UiKit.wrap("Ký quỹ 100 Pi để nhận Huy hiệu Tác giả Xác thực và mở Creator Studio. Hoàn cọc sau 45 ngày, 10 chương và 0 vi phạm.", 10, UiKit.INK_2))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	chips.add_child(UiKit.badge("✓ Huy hiệu ngay", UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("88% doanh thu", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(chips)
	var go := UiKit.button("Bắt đầu ký quỹ", true, 11)
	go.custom_minimum_size = Vector2(0, 38)
	go.pressed.connect(app.open_author_join)
	box.add_child(go)
	return card


func _author_progress_card() -> Control:
	var chapters: int = app.store.author_chapters_logged()
	var days: int = app.store.author_days_logged()
	var required_days: int = app.store.author_required_days()
	var open: int = app.store.author_open_violations()
	var eligible: bool = app.store.author_eligible()
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.3), 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("KÝ QUỸ TÁC GIẢ · 100 PI", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("ĐỦ ĐIỀU KIỆN" if eligible else "ĐANG THỬ THÁCH", UiKit.PINE, UiKit.OK_SOFT if eligible else UiKit.WARN_BG))
	box.add_child(top)
	box.add_child(UiKit.label("%d/%d chương · %d/%d ngày · %d vi phạm" % [chapters, 10, days, required_days, open], 15, UiKit.CREAM, true))
	var bar := UiKit.progress(float(chapters), 10.0, UiKit.GOLD_BRIGHT, 6)
	box.add_child(bar)
	var hint := UiKit.wrap(app.store.author_next_hint(), 9, Color(0.96, 0.92, 0.85, 0.72))
	box.add_child(hint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var open_btn := UiKit.cream_button("Rút lại 100 Pi" if eligible else "Xem tiến độ", 10)
	open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_btn.custom_minimum_size = Vector2(0, 34)
	if eligible:
		open_btn.pressed.connect(app.open_author_withdraw)
	else:
		open_btn.pressed.connect(func() -> void: app.go_tab("studio"))
	actions.add_child(open_btn)
	box.add_child(actions)
	return card


func _author_settled_card(status: String) -> Control:
	var kept: bool = status == "committed"
	var card := UiKit.panel(UiKit.OK_SOFT, 18, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.3), 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.add_child(_author_seal("✓", UiKit.CREAM, UiKit.OK, 34))
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_theme_constant_override("separation", 1)
	head.add_child(UiKit.tracked("KÝ QUỸ TÁC GIẢ", 7, UiKit.OK, 2))
	head.add_child(UiKit.label("100 Pi đang duy trì quỹ" if kept else "Đã hoàn 100 Pi ký quỹ", 17, UiKit.INK, true))
	top.add_child(head)
	box.add_child(top)
	box.add_child(UiKit.wrap("Huy hiệu Tác giả Xác thực vẫn còn. Điểm uy tín %d/100%s." % [app.store.author_reputation(), " · ưu tiên đề xuất" if kept else ""], 9, UiKit.INK_2))
	var more := UiKit.ghost_button("Chi tiết ký quỹ", 10)
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.pressed.connect(app.open_author_center)
	box.add_child(more)
	return card


func _author_revoked_card() -> Control:
	var severe: Dictionary = app.store.author_last_severe()
	var card := UiKit.panel(UiKit.ACCENT_SOFT, 18, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.36), 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.add_child(_author_seal("!", UiKit.CREAM, UiKit.ACCENT, 34))
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_theme_constant_override("separation", 1)
	head.add_child(UiKit.tracked("HUY HIỆU ĐÃ THU HỒI", 7, UiKit.ACCENT, 2))
	head.add_child(UiKit.label("Quyền đăng bài đã khoá", 17, UiKit.INK, true))
	top.add_child(head)
	box.add_child(top)
	var reason := str(severe.get("label", "Vi phạm nghiêm trọng quy chế bản quyền"))
	box.add_child(UiKit.wrap("%s. %s Pi còn lại trong quỹ ký quỹ." % [reason, MobileUi.pi_text(app.store.author_escrow())], 9, UiKit.INK_2))
	var more := UiKit.ghost_button("Xem quy chế & kháng nghị", 10)
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.pressed.connect(app.open_author_center)
	box.add_child(more)
	return card


func _stat(value: String, label_text: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var value_label := UiKit.label(value, 15, UiKit.INK, true)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(value_label)
	var caption := UiKit.tracked(label_text, 6, UiKit.MUTED, 1)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)
	return box


func _stat_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = UiKit.LINE
	rule.custom_minimum_size = Vector2(1, 24)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rule


func _wallet_card() -> Control:
	app.wallet_state.sync_pi_from_store()
	var wallet: WalletState = app.wallet_state
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(15, 13, 15, 13))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.28))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_child(UiKit.tracked("VÍ PI & INK", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("MÔ PHỎNG", UiKit.PINE, UiKit.OK_SOFT))
	box.add_child(top)
	box.add_child(UiKit.label("%s INK khả dụng" % UiKit.token(wallet.available_leaf), 24, UiKit.CREAM, true))
	box.add_child(UiKit.label("Giá trị tham chiếu ≈ %.2f Pi · tỷ giá 100 INK = 1 Pi" % (wallet.available_leaf / WalletTypes.RATE_INK_PER_PI), 8, Color(0.96, 0.92, 0.85, 0.65)))

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 7)
	chips.add_child(_asset_stat("SỐ DƯ PI", "%.2f Pi" % wallet.pi_balance))
	chips.add_child(_asset_stat("ĐANG KHÓA", "%s INK" % UiKit.token(wallet.locked_leaf)))
	chips.add_child(_asset_stat("KÝ QUỸ 90 NGÀY", "%s INK" % UiKit.token(wallet.story_escrow_locked_leaf)))
	box.add_child(chips)

	var lock_note := "Cọc đánh giá %s INK · bể dịch giả %s INK · ký quỹ tác phẩm %s INK" % [UiKit.token(wallet.review_locked_leaf), UiKit.token(wallet.translator_pool_locked_leaf + wallet.translator_application_locked_leaf + wallet.recruitment_pool_locked_leaf), UiKit.token(wallet.story_escrow_locked_leaf)]
	box.add_child(UiKit.wrap(lock_note, 8, Color(0.96, 0.92, 0.85, 0.62)))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var topup := UiKit.cream_button("Mở Ví Pi & INK", 10)
	topup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topup.custom_minimum_size = Vector2(0, 34)
	topup.pressed.connect(func() -> void: app.go_tab("wallet"))
	actions.add_child(topup)
	box.add_child(actions)
	return card


func _asset_stat(label_text: String, value: String) -> Control:
	var panel := UiKit.panel(Color(1, 1, 1, 0.07), 10, Color(1, 1, 1, 0.1), 1, Vector4(9, 6, 9, 6))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	panel.add_child(box)
	box.add_child(UiKit.tracked(label_text, 6, Color(0.96, 0.92, 0.85, 0.5), 1))
	var amount := UiKit.label(value, 12, UiKit.CREAM)
	amount.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(amount)
	return panel


func _translator_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.add_child(_section_head("Dịch giả", "Quyền lợi", _open_translator_info))
	var tier: String = app.store.translator_tier()
	if tier == "none":
		box.add_child(_translator_intro())
		return box
	var profile: Dictionary = app.store.translator_profile()
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.45), 1, Vector4(13, 12, 13, 12))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	card.add_child(inner)
	inner.add_child(UiKit.tracked("HUY HIỆU DỊCH GIẢ · 3 LỚP THẨM ĐỊNH", 7, UiKit.GOLD, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := UiKit.label(app.store.translator_tier_name(), 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(UiKit.badge("★ %d" % int(profile.get("reputation", 0)), UiKit.GOLD, UiKit.WARN_BG))
	inner.add_child(row)
	inner.add_child(UiKit.label("%d truyện · %d chương · bỏ dở %s%%" % [int(profile.get("completed", 0)), int(profile.get("chapters", 0)), str(profile.get("abandon_rate", 0.0)).replace(".", ",")], 8, UiKit.MUTED))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	for code in app.store.translator_languages():
		chips.add_child(_mini_chip(str(LANG_NAMES.get(str(code), str(code).to_upper())), UiKit.INK_2, UiKit.PAPER_DEEP))
	chips.add_child(_mini_chip("+%d điểm" % int(profile.get("review_points", 0)), UiKit.GOLD, UiKit.WARN_BG))
	inner.add_child(chips)

	var reviewable := 0
	for item in app.store.translator_review_queue():
		if app.store.translator_can_review_lang(str(item.get("lang", ""))):
			reviewable += 1
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var open := UiKit.button("Trung tâm dịch giả", true, 10)
	open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open.custom_minimum_size = Vector2(0, 36)
	open.pressed.connect(func() -> void: app.open_translator_center("overview"))
	actions.add_child(open)
	var review := UiKit.ghost_button("Đánh giá (%d)" % reviewable, 9)
	review.custom_minimum_size = Vector2(96, 36)
	review.pressed.connect(func() -> void: app.open_review_center())
	actions.add_child(review)
	inner.add_child(actions)
	if reviewable > 0:
		var strip := HBoxContainer.new()
		strip.add_theme_constant_override("separation", 6)
		strip.add_child(UiKit.dot(UiKit.ACCENT, 6))
		strip.add_child(UiKit.label("%d bản dịch đang chờ bạn chấm · +2 điểm mỗi lượt hợp lệ" % reviewable, 8, UiKit.ACCENT))
		inner.add_child(strip)
	box.add_child(card)
	return box


func _translator_intro() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.4), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(UiKit.tracked("KIẾM THU NHẬP TỪ BẢN DỊCH", 7, UiKit.GOLD, 2))
	box.add_child(UiKit.label("Trở thành dịch giả", 16, UiKit.INK, true))
	box.add_child(UiKit.wrap("Dịch truyện bạn yêu thích sang ngôn ngữ mới. Nhận 20–40% doanh thu bản dịch, chia tự động on-chain mỗi kỳ.", 9, UiKit.INK_2))

	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 6)
	steps.add_child(_step("1", "Nộp hồ sơ"))
	steps.add_child(_step("2", "Duyệt 48 giờ"))
	steps.add_child(_step("3", "Nhận chương"))
	box.add_child(steps)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var apply := UiKit.button("Đăng ký dịch giả", true, 10)
	apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply.custom_minimum_size = Vector2(0, 36)
	apply.pressed.connect(_open_translator_apply)
	actions.add_child(apply)
	var info := UiKit.ghost_button("Điều kiện", 9)
	info.custom_minimum_size = Vector2(86, 36)
	info.pressed.connect(_open_translator_info)
	actions.add_child(info)
	box.add_child(actions)
	return card


func _step(number: String, text: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	var dot := UiKit.panel(UiKit.ACCENT_SOFT, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var number_label := UiKit.label(number, 8, UiKit.ACCENT, true)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(number_label)
	box.add_child(dot)
	var caption := UiKit.label(text, 7, UiKit.MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(caption)
	return box


func _translator_pending() -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 16, UiKit.WARN_LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Hồ sơ dịch giả đang chờ duyệt", 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(UiKit.badge("48 giờ", UiKit.WARN_INK, UiKit.SURFACE))
	box.add_child(head)
	var langs := HBoxContainer.new()
	langs.add_theme_constant_override("separation", 5)
	for code in translator_langs:
		langs.add_child(_mini_chip(str(LANG_NAMES.get(str(code), str(code))), UiKit.GOLD, UiKit.SURFACE))
	box.add_child(langs)
	box.add_child(UiKit.wrap("Đã gửi hồ sơ hôm nay. Biên tập sẽ chấm bản dịch mẫu và phản hồi qua email.", 8, UiKit.INK_2))
	var cancel := UiKit.ghost_button("Rút hồ sơ", 9)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cancel.pressed.connect(func() -> void:
		translator_status = "none"
		translator_langs = []
		_refresh_keep_position()
		app.toast("Đã rút hồ sơ dịch giả")
	)
	box.add_child(cancel)
	return card


func _translator_approved() -> Control:
	var card := UiKit.panel(UiKit.OK_SOFT, 16, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.3), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.badge("Đã duyệt", UiKit.OK, UiKit.SURFACE))
	box.add_child(UiKit.label("Bạn là dịch giả cộng tác", 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chương được giao sẽ xuất hiện trong mục Dịch thuật của tác giả bạn cộng tác.", 8, UiKit.INK_2))
	var open := UiKit.ghost_button("Xem việc dịch", 9)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void:
		app.studio_section = "localization"
		app.go_tab("studio")
	)
	box.add_child(open)
	return card


func _market_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Pass & NFT", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var library := UiKit.ghost_button("Bộ sưu tập", 9)
	library.add_theme_color_override("font_color", UiKit.ACCENT)
	library.pressed.connect(func() -> void:
		app.library_segment = "passes"
		app.go_tab("library")
	)
	head.add_child(library)
	box.add_child(head)

	var pass_head := HBoxContainer.new()
	pass_head.add_theme_constant_override("separation", 6)
	pass_head.add_child(UiKit.label("Story Pass", 11, UiKit.INK_2))
	var pass_fill := Control.new()
	pass_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_head.add_child(pass_fill)
	pass_head.add_child(UiKit.label("Đọc trọn truyện · 30 ngày", 8, UiKit.MUTED))
	box.add_child(pass_head)
	var pass_strip := MobileUi.strip(212, 10)
	var pass_box: HBoxContainer = pass_strip["box"]
	for story in _pass_items():
		pass_box.add_child(_pass_card(story))
	box.add_child(pass_strip["scroll"])

	var nft_head := HBoxContainer.new()
	nft_head.add_theme_constant_override("separation", 6)
	nft_head.add_child(UiKit.label("NFT giới hạn", 11, UiKit.INK_2))
	var nft_fill := Control.new()
	nft_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nft_head.add_child(nft_fill)
	nft_head.add_child(UiKit.label("Bản giới hạn · vĩnh viễn", 8, UiKit.MUTED))
	box.add_child(nft_head)
	var nft_strip := MobileUi.strip(212, 10)
	var nft_box: HBoxContainer = nft_strip["box"]
	for item in _nft_items():
		nft_box.add_child(_nft_card(item))
	box.add_child(nft_strip["scroll"])
	return box


func _pass_items() -> Array:
	var out: Array = []
	for story in app.store.stories:
		if float(story.get("pass_price", 0.0)) > 0.0:
			out.append(story)
	return out.slice(0, 6)


func _nft_items() -> Array:
	var stories: Array = app.store.stories
	var out: Array = []
	var names := ["Ngọn Hải Đăng Ký Ức", "Bản Đồ Những Ngày Đã Mất", "Cổng Học Viện Bóng Đêm"]
	var editions := ["1/300", "1/250", "1/500"]
	var prices := [6.5, 8.9, 12.0]
	for i in mini(3, stories.size()):
		var story: Dictionary = stories[i]
		out.append({
			"id": "nft_%s" % str(story.get("id", i)),
			"name": names[i],
			"story_id": str(story.get("id", "")),
			"story": story,
			"edition": "EDITION " + editions[i],
			"price": prices[i],
			"color": str(story.get("c1", "#3f5a52")),
			"perks": ["Bìa giới hạn on-chain", "Chương ngoại truyện", "Huy hiệu NFT trong bình luận"]
		})
	return out


func _pass_card(story: Dictionary) -> Control:
	var story_ref := story
	var owned: bool = bool(app.store.owns_pass(str(story.get("id", ""))))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(8, 8, 8, 9))
	card.custom_minimum_size = Vector2(150, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_asset_art(story, "STORY PASS", 76, UiKit.PINE))
	var title := UiKit.label(str(story.get("title", "")), 10, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.custom_minimum_size = Vector2(0, 28)
	box.add_child(title)
	box.add_child(UiKit.label(("%.1f" % float(story.get("pass_price", 0.0))).replace(".", ",") + " USDC", 10, UiKit.GOLD))
	if owned:
		var owned_label := UiKit.label("✓ Đã sở hữu", 9, UiKit.OK)
		owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_label.custom_minimum_size = Vector2(0, 28)
		box.add_child(owned_label)
	else:
		var buy := UiKit.button("Mua Pass", true, 9)
		buy.custom_minimum_size = Vector2(0, 28)
		buy.pressed.connect(func() -> void: _open_pass_sheet(story_ref))
		box.add_child(buy)
	return card


func _nft_card(item: Dictionary) -> Control:
	var item_ref := item
	var story: Dictionary = item.get("story", {})
	var owned := _owns_nft(str(item.get("id", "")))
	var card := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.36), 1, Vector4(8, 8, 8, 9))
	card.custom_minimum_size = Vector2(150, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var box := VBoxContainer.new()
	card.add_child(box)
	box.add_theme_constant_override("separation", 6)
	box.add_child(_asset_art(story, str(item.get("edition", "EDITION")), 76, UiKit.PINE, true))
	var title := UiKit.label(str(item.get("name", "")), 10, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.custom_minimum_size = Vector2(0, 28)
	box.add_child(title)
	box.add_child(UiKit.label(("%.1f" % float(item.get("price", 0.0))).replace(".", ",") + " USDC", 10, UiKit.GOLD_BRIGHT))
	if owned:
		var owned_label := UiKit.label("✓ Đã sở hữu", 9, UiKit.GOLD_BRIGHT)
		owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_label.custom_minimum_size = Vector2(0, 28)
		box.add_child(owned_label)
	else:
		var buy := UiKit.cream_button("Mua NFT", 9)
		buy.custom_minimum_size = Vector2(0, 28)
		buy.pressed.connect(func() -> void: _open_nft_sheet(item_ref))
		box.add_child(buy)
	return card


func _asset_art(story: Dictionary, tag: String, height: float, bg: Color, gold: bool = false) -> Control:
	var art := Panel.new()
	art.custom_minimum_size = Vector2(0, height)
	art.clip_contents = true
	art.add_theme_stylebox_override("panel", UiKit.box(bg, 10, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var tone := Color.from_string(str(story.get("c1", "#3f5a52")), UiKit.PINE_2)
	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(tone, bg if not gold else UiKit.PINE)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(wash)
	var glyph := UiKit.label(str(story.get("glyph", "N")), 44, Color(1, 1, 1, 0.85), true)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(glyph)
	var caption := UiKit.tracked(tag, 6, UiKit.CREAM if gold else Color(1, 1, 1, 0.8), 1)
	caption.position = Vector2(8, height - 14)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(caption)
	return art


func _achievements() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.add_child(_section_head("Huy hiệu", "", Callable()))
	var strip := MobileUi.strip(66, 8)
	var strip_box: HBoxContainer = strip["box"]
	var badges := [
		{"glyph": "★", "title": "Chuỗi 12 ngày", "sub": "Đọc mỗi tối", "tone": UiKit.GOLD},
		{"glyph": "✎", "title": "Nhà phê bình", "sub": "24 bình luận", "tone": UiKit.ACCENT},
		{"glyph": "◈", "title": "Nhà sưu tầm", "sub": "%d tài sản" % app.store.passes.size(), "tone": UiKit.OK},
		{"glyph": "✓", "title": "Đã KYC", "sub": "Tài khoản xác thực", "tone": UiKit.PINE_2}
	]
	for badge in badges:
		var tone: Color = badge.get("tone", UiKit.GOLD)
		var tile := UiKit.panel(_tone_soft(tone), 12, Color(0, 0, 0, 0), 0, Vector4(10, 8, 10, 8))
		tile.custom_minimum_size = Vector2(112, 58)
		var tile_box := HBoxContainer.new()
		tile_box.add_theme_constant_override("separation", 7)
		tile.add_child(tile_box)
		var glyph := UiKit.label(str(badge.get("glyph", "★")), 16, tone, true)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile_box.add_child(glyph)
		var text := VBoxContainer.new()
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 0)
		text.add_child(UiKit.label(str(badge.get("title", "")), 9, UiKit.INK))
		text.add_child(UiKit.label(str(badge.get("sub", "")), 7, UiKit.MUTED))
		tile_box.add_child(text)
		strip_box.add_child(tile)
	box.add_child(strip["scroll"])
	return box


func _settings_card() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.add_child(_section_head("Cài đặt & bảo mật", "", Callable()))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 4, 13, 4))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	card.add_child(list)
	var rows := [
		{"title": "Cài đặt đọc", "sub": "Cỡ chữ, nền giấy, khoảng dòng", "cb": app.show_settings},
		{"title": "Ví & bảo mật", "sub": "Kết nối ví, KYC, phiên đăng nhập", "cb": func() -> void: app.go_tab("wallet")},
		{"title": "Giới thiệu bạn đọc", "sub": "Nhận 5% phí từ mỗi người được mời", "cb": _open_referral},
		{"title": "Quyền riêng tư on-chain", "sub": "Điều gì công khai trên Polygon", "cb": _open_privacy},
		{"title": "Điều khoản & bản quyền", "sub": "Quy tắc nội dung và chống sao chép", "cb": _open_terms},
		{"title": "Trợ giúp & phản hồi", "sub": "Câu hỏi thường gặp, liên hệ", "cb": _open_help},
		{"title": "Đăng xuất / đổi tài khoản", "sub": "Quản lý phiên trên thiết bị này", "cb": _open_logout},
		{"title": "Đặt lại dữ liệu mẫu", "sub": "Xoá tiến độ và tài sản demo", "cb": _open_reset}
	]
	for i in rows.size():
		var row_data: Dictionary = rows[i]
		list.add_child(_settings_row(str(row_data.get("title", "")), str(row_data.get("sub", "")), row_data.get("cb", Callable())))
		if i < rows.size() - 1:
			list.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(card)
	return box


func _settings_row(title: String, sub: String, callback: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title, 11, UiKit.INK))
	text.add_child(UiKit.label(sub, 8, UiKit.MUTED))
	row.add_child(text)
	row.add_child(UiKit.label("›", 15, UiKit.MUTED))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 9)
	pad.add_theme_constant_override("margin_bottom", 9)
	pad.add_child(row)
	MobileUi.ignore_mouse(pad)
	MobileUi.press(pad, callback)
	return pad


func _section_head(title: String, action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label(title, 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	if not action.is_empty() and callback.is_valid():
		var more := UiKit.ghost_button(action, 9)
		more.add_theme_color_override("font_color", UiKit.ACCENT)
		more.add_theme_color_override("font_hover_color", UiKit.ACCENT_DARK)
		more.pressed.connect(callback)
		row.add_child(more)
	return row


func _tone_soft(tone: Color) -> Color:
	if tone == UiKit.OK:
		return UiKit.OK_SOFT
	if tone == UiKit.GOLD:
		return UiKit.WARN_BG
	if tone == UiKit.ACCENT:
		return UiKit.ACCENT_SOFT
	return UiKit.PAPER


func _mini_chip(text: String, fg: Color, bg: Color) -> Control:
	var chip := UiKit.panel(bg, 6, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_child(UiKit.label(text, 8, fg))
	return chip


func _owns_nft(item_id: String) -> bool:
	for pass_item in app.store.passes:
		if str(pass_item.get("source", "")) == item_id:
			return true
	return false


func _open_translator_info() -> void:
	var sheet: Dictionary = app.open_sheet("Quyền lợi dịch giả", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Dịch truyện, nhận chia doanh thu", 16, UiKit.INK, true))
	box.add_child(UiKit.wrap("Dịch giả cộng tác nhận 20–40% doanh thu của bản dịch, tuỳ tỷ lệ tác giả đặt cho dự án.", 9, UiKit.INK_2))
	for row_data in [
		["Chia doanh thu", "20–40% mỗi lượt mở khoá"],
		["Thanh toán", "Tự động mỗi kỳ, ghi nhận on-chain"],
		["Duyệt hồ sơ", "48 giờ làm việc"],
		["Quyền lợi", "Huy hiệu dịch giả, hồ sơ công khai, đọc sớm"],
		["Điều kiện", "Bản dịch mẫu 1 chương, tài khoản đã KYC"]
	]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		var value := UiKit.label(str(row_data[1]), 10, UiKit.INK_2)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size = Vector2(180, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Bản dịch được duyệt sẽ xuất bản cùng chương gốc. Tác giả có thể đổi tỷ lệ cho từng dự án.", 8, UiKit.MUTED))
	var footer: VBoxContainer = _sheet_footer(sheet)
	var apply := UiKit.button("Đăng ký dịch giả", true, 11)
	apply.pressed.connect(func() -> void:
		app._close_sheets()
		_open_translator_apply()
	)
	footer.add_child(apply)


func _open_translator_apply() -> void:
	var sheet: Dictionary = app.open_sheet("Đăng ký dịch giả", 620.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(UiKit.wrap("Chọn ngôn ngữ bạn có thể dịch từ tiếng Việt. Hồ sơ được duyệt trong 48 giờ.", 9, UiKit.MUTED))
	box.add_child(_field_label("Ngôn ngữ bạn dịch"))
	var selected := {}
	var chips_row := HFlowContainer.new()
	chips_row.add_theme_constant_override("h_separation", 6)
	chips_row.add_theme_constant_override("v_separation", 6)
	for code in LANG_ORDER:
		var chip := UiKit.chip(str(LANG_NAMES.get(code, code)), false, 9)
		chip.custom_minimum_size = Vector2(0, 30)
		var target: String = str(code)
		chip.pressed.connect(func() -> void:
			if selected.has(target):
				selected.erase(target)
			else:
				selected[target] = true
			UiKit.set_chip_state(chip, selected.has(target))
			chip.custom_minimum_size = Vector2(0, 30)
		)
		chips_row.add_child(chip)
	box.add_child(chips_row)
	var form := {"experience": "1–3 năm"}
	box.add_child(_choice_row("Kinh nghiệm dịch", [["Dưới 1 năm", "Dưới 1 năm"], ["1–3 năm", "1–3 năm"], ["3 năm trở lên", "3 năm trở lên"]], form["experience"], func(value: String) -> void: form["experience"] = value))
	box.add_child(_field_label("Liên kết bản dịch mẫu"))
	var sample := _line_edit("")
	sample.placeholder_text = "https://… (Google Docs, Wattpad, Notion)"
	box.add_child(sample)
	box.add_child(_field_label("Email hoặc Telegram"))
	var contact := _line_edit("")
	contact.placeholder_text = "@telegram hoặc email"
	box.add_child(contact)
	box.add_child(UiKit.wrap("Bạn đồng ý tuân thủ quy định dịch thuật và cho phép tác giả duyệt bản dịch trước khi xuất bản.", 8, UiKit.MUTED))
	var submit := UiKit.button("Gửi hồ sơ", true, 11)
	submit.pressed.connect(func() -> void:
		if selected.is_empty():
			app.toast("Chọn ít nhất một ngôn ngữ")
			return
		if contact.text.strip_edges().is_empty():
			app.toast("Cần email hoặc Telegram để liên hệ")
			return
		translator_langs = selected.keys()
		translator_status = "pending"
		app._close_sheets()
		_refresh_keep_position()
		app.toast("Đã gửi hồ sơ dịch giả · duyệt trong 48 giờ")
	)
	footer.add_child(submit)
	var note := UiKit.ghost_button("Huỷ", 10)
	note.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(note)


func _open_pass_sheet(story: Dictionary) -> void:
	var story_ref := story
	var price := float(story.get("pass_price", 0.0))
	var owned: bool = bool(app.store.owns_pass(str(story.get("id", ""))))
	var sheet: Dictionary = app.open_sheet("Story Pass", 600.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(_sheet_art(story, "STORY PASS · ĐỌC TRỌN TRUYỆN", 116))
	box.add_child(UiKit.label(str(story.get("title", "")), 17, UiKit.INK, true))
	box.add_child(UiKit.wrap(str(story.get("synopsis", "")), 9, UiKit.INK_2))
	box.add_child(_price_rows(price))
	box.add_child(_field_label("Quyền lợi"))
	for perk in ["Đọc sớm chương mới", "Đọc lại miễn phí toàn bộ", "Huy hiệu độc giả trung thành", "Chia doanh thu trực tiếp cho tác giả"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(UiKit.GOLD, 5))
		row.add_child(UiKit.label(str(perk), 9, UiKit.INK_2))
		box.add_child(row)
	if owned:
		var open_story := UiKit.button("Mở truyện đã sở hữu", true, 11)
		open_story.pressed.connect(func() -> void:
			app._close_sheets()
			app.show_story(str(story_ref.get("slug", "")))
		)
		footer.add_child(open_story)
		return
	var buy := UiKit.button("Mua Pass · %s USDC" % MobileUi.usdc(price), true, 11)
	buy.pressed.connect(func() -> void:
		var error: String = app.store.buy_pass(story_ref)
		if error.is_empty():
			app._close_sheets()
			_refresh_keep_position()
			app.toast("Đã mở Story Pass cho “%s”" % str(story_ref.get("title", "")))
		else:
			app.toast(error)
			if error.begins_with("Không đủ USDC"):
				app.open_wallet()
	)
	footer.add_child(buy)
	footer.add_child(UiKit.label("Giao dịch mô phỏng · trừ USDC trong ví demo", 7, UiKit.MUTED))


func _open_nft_sheet(item: Dictionary) -> void:
	var item_ref := item
	var story: Dictionary = item.get("story", {})
	var price := float(item.get("price", 0.0))
	var sheet: Dictionary = app.open_sheet("NFT giới hạn", 600.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(_sheet_art(story, str(item.get("edition", "EDITION")), 126))
	box.add_child(UiKit.label(str(item.get("name", "")), 17, UiKit.INK, true))
	box.add_child(UiKit.wrap("Kỷ vật số của “%s”, lưu trên Polygon và không thể thay đổi." % str(story.get("title", "")), 9, UiKit.INK_2))
	box.add_child(_price_rows(price))
	box.add_child(_field_label("Quyền lợi"))
	for perk in item.get("perks", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(UiKit.GOLD, 5))
		row.add_child(UiKit.label(str(perk), 9, UiKit.INK_2))
		box.add_child(row)
	var buy := UiKit.button("Mua NFT · %s USDC" % MobileUi.usdc(price), true, 11)
	buy.pressed.connect(func() -> void:
		var error: String = app.store.buy_nft(item_ref)
		if error.is_empty():
			app._close_sheets()
			_refresh_keep_position()
			app.toast("Đã sở hữu NFT “%s”" % str(item_ref.get("name", "")))
		else:
			app.toast(error)
			if error.begins_with("Không đủ USDC"):
				app.open_wallet()
	)
	footer.add_child(buy)
	footer.add_child(UiKit.label("Bản giới hạn · số serial cấp ngẫu nhiên", 7, UiKit.MUTED))


func _sheet_art(story: Dictionary, tag: String, height: float) -> Control:
	var art := _asset_art(story, tag, height, UiKit.PINE, true)
	return art


func _price_rows(price: float) -> Control:
	var balance := float(app.store.tokens.get("USDC", 0.0))
	var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 8, 11, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	var rows := [["Giá", "%s USDC" % MobileUi.usdc(price)], ["Số dư USDC", MobileUi.usdc(balance)], ["Sau giao dịch", MobileUi.usdc(balance - price)]]
	for i in rows.size():
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(rows[i][0]), 9, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		var color := UiKit.INK if i < 2 else (UiKit.OK if balance >= price else UiKit.WARN_INK)
		row.add_child(UiKit.label(str(rows[i][1]), 10, color))
		box.add_child(row)
	return card


func _open_referral() -> void:
	var sheet: Dictionary = app.open_sheet("Giới thiệu bạn đọc", 480.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Mời bạn, nhận 5% phí", 16, UiKit.INK, true))
	box.add_child(UiKit.wrap("Mỗi người đọc mới mua Pass hoặc NFT qua mã của bạn, bạn nhận 5% phí nền tảng, trả bằng READ mỗi kỳ.", 9, UiKit.MUTED))
	var code_card := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.3), 1, Vector4(14, 12, 14, 12))
	var code_box := VBoxContainer.new()
	code_box.add_theme_constant_override("separation", 3)
	code_card.add_child(code_box)
	code_box.add_child(UiKit.tracked("MÃ CỦA BẠN", 7, UiKit.GOLD_BRIGHT, 2))
	code_box.add_child(UiKit.label(REFERRAL_CODE, 24, UiKit.CREAM, true))
	code_box.add_child(UiKit.label("12 người đã tham gia · +240 READ", 8, Color(0.96, 0.92, 0.85, 0.6)))
	box.add_child(code_card)
	var footer: VBoxContainer = _sheet_footer(sheet)
	var copy := UiKit.button("Sao chép mã", true, 11)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(REFERRAL_CODE)
		app.toast("Đã sao chép mã giới thiệu")
	)
	footer.add_child(copy)


func _open_privacy() -> void:
	var sheet: Dictionary = app.open_sheet("Quyền riêng tư on-chain", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Chỉ những gì cần cho minh bạch tài sản mới được ghi lên Polygon. Nội dung đọc và bản thảo luôn ở chế độ riêng tư.", 9, UiKit.MUTED))
	box.add_child(_field_label("Công khai trên chuỗi"))
	for line_text in ["Địa chỉ ví và chữ ký giao dịch", "Quyền sở hữu Pass và NFT, số serial", "Dấu thời gian bản quyền của tác phẩm"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(UiKit.GOLD, 5))
		row.add_child(UiKit.wrap(str(line_text), 9, UiKit.INK_2))
		box.add_child(row)
	box.add_child(_field_label("Riêng tư"))
	for line_text in ["Lịch sử đọc, ghi chú và bookmark", "Bản thảo chưa xuất bản", "Email, số điện thoại và thông tin KYC"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(UiKit.OK, 5))
		row.add_child(UiKit.wrap(str(line_text), 9, UiKit.INK_2))
		box.add_child(row)
	box.add_child(UiKit.wrap("Bạn có thể ngắt kết nối ví bất cứ lúc nào trong mục Ví & bảo mật.", 8, UiKit.MUTED))


func _open_help() -> void:
	var sheet: Dictionary = app.open_sheet("Trợ giúp & phản hồi", 560.0)
	var box: VBoxContainer = sheet["box"]
	for qa in [
		["Pass khác NFT thế nào?", "Pass mở quyền đọc trọn truyện trong 30 ngày. NFT là kỷ vật giới hạn, không hết hạn và có thể sưu tầm."],
		["Rút tiền về đâu?", "Tiền bán Pass và doanh thu chương được giải ngân về tài khoản ngân hàng đã KYC, 2 kỳ mỗi tháng."],
		["Vì sao cần KYC?", "KYC giúp chi trả doanh thu và chống gian lận bản quyền. Thông tin KYC không được ghi lên chuỗi."],
		["Muốn làm dịch giả?", "Mở mục Dịch giả trong Hồ sơ, chọn ngôn ngữ và gửi bản dịch mẫu. Hồ sơ được duyệt trong 48 giờ."]
	]:
		var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var qa_box := VBoxContainer.new()
		qa_box.add_theme_constant_override("separation", 3)
		card.add_child(qa_box)
		qa_box.add_child(UiKit.label(str(qa[0]), 10, UiKit.INK, true))
		qa_box.add_child(UiKit.wrap(str(qa[1]), 8, UiKit.MUTED))
		box.add_child(card)
	var footer: VBoxContainer = _sheet_footer(sheet)
	var contact := UiKit.button("Gửi phản hồi", true, 11)
	contact.pressed.connect(func() -> void:
		app._close_sheets()
		app.toast("Cảm ơn bạn · đội ngũ sẽ phản hồi qua email")
	)
	footer.add_child(contact)


func _open_reset() -> void:
	var sheet: Dictionary = app.open_sheet("Đặt lại dữ liệu mẫu", 420.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Xoá toàn bộ dữ liệu demo?", 16, UiKit.INK, true))
	box.add_child(UiKit.wrap("Tiến độ đọc, Pass, NFT, số dư ví và truyện tự tạo trên máy này sẽ trở về dữ liệu mẫu ban đầu.", 9, UiKit.MUTED))
	var footer: VBoxContainer = _sheet_footer(sheet)
	var confirm := UiKit.button("Đặt lại", true, 11)
	confirm.pressed.connect(func() -> void:
		app._close_sheets()
		app.reset_demo()
	)
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _field_label(text: String) -> Control:
	return UiKit.label(text, 10, UiKit.MUTED)


func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 12)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_color_override("caret_color", UiKit.ACCENT)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 11, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	return input


func _choice_row(label_text: String, options: Array, current: String, on_pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.label(label_text, 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array = []
	for option in options:
		var value: String = str(option[0])
		var chip := UiKit.chip(str(option[1]), value == current, 9)
		chip.custom_minimum_size = Vector2(0, 30)
		var reference := chip
		chip.pressed.connect(func() -> void:
			for entry in buttons:
				UiKit.set_chip_state(entry[0], str(entry[1]) == value)
				entry[0].custom_minimum_size = Vector2(0, 30)
			on_pick.call(value)
		)
		buttons.append([reference, value])
		row.add_child(chip)
	box.add_child(row)
	return box


func _sheet_footer(sheet: Dictionary) -> VBoxContainer:
	var footer = sheet.get("footer", null)
	if footer is VBoxContainer and is_instance_valid(footer):
		return footer
	return sheet["box"]
func _open_profile_edit() -> void:
	var profile := _profile()
	var sheet: Dictionary = app.open_sheet("Chỉnh sửa hồ sơ", 560.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(UiKit.wrap("Thông tin này hiển thị trong hồ sơ cộng đồng của bạn.", 9, UiKit.MUTED))
	box.add_child(_field_label("Tên hiển thị"))
	var display_name := _line_edit(str(profile.get("name", "")))
	display_name.placeholder_text = "Tên hiển thị"
	box.add_child(display_name)
	box.add_child(_field_label("Bút danh"))
	var pen_name := _line_edit(str(profile.get("handle", "")))
	pen_name.placeholder_text = "@butdanh"
	box.add_child(pen_name)
	box.add_child(_field_label("Giới thiệu ngắn"))
	var bio := TextEdit.new()
	bio.text = str(profile.get("bio", ""))
	bio.custom_minimum_size = Vector2(0, 96)
	bio.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	bio.add_theme_font_override("font", UiKit.ui_font())
	bio.add_theme_font_size_override("font_size", 11)
	bio.add_theme_color_override("font_color", UiKit.INK)
	bio.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	box.add_child(bio)
	var save := UiKit.button("Lưu hồ sơ", true, 11)
	save.pressed.connect(func() -> void:
		if display_name.text.strip_edges().length() < 2:
			app.toast("Tên hiển thị cần ít nhất 2 ký tự.")
			return
		app.store.settings["profile_display_name"] = display_name.text.strip_edges()
		app.store.settings["profile_pen_name"] = pen_name.text.strip_edges()
		app.store.settings["profile_bio"] = bio.text.strip_edges()
		app.store.save_settings()
		app._close_sheets()
		_refresh_keep_position()
		app.toast("Đã cập nhật hồ sơ.")
	)
	footer.add_child(save)

func _native_verification_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(_section_head("Xác thực ngôn ngữ bản địa", "Tìm hiểu", _open_native_info))
	var status: Dictionary = app.store.translator_reviewer_status()
	var reviewer: Dictionary = app.store.translator.get("reviewer", {})
	var verified: Array = status.get("verified", [])
	var selected_language := "vi"
	if not verified.is_empty():
		selected_language = str(verified[0])
	var language_row := HFlowContainer.new()
	language_row.add_theme_constant_override("h_separation", 5)
	language_row.add_theme_constant_override("v_separation", 5)
	for code in PROFILE_NATIVE_LANGUAGES.keys():
		var target_code := str(code)
		var language_chip := UiKit.chip(str(PROFILE_NATIVE_LANGUAGES[target_code]), target_code == selected_language, 8)
		language_chip.pressed.connect(func() -> void:
			_open_native_verification(target_code)
		)
		language_row.add_child(language_chip)
	box.add_child(language_row)
	if selected_language in verified:
		box.add_child(UiKit.badge("Đã xác thực %s" % str(PROFILE_NATIVE_LANGUAGES.get(selected_language, selected_language)), UiKit.OK, UiKit.OK_SOFT))
		box.add_child(UiKit.wrap("Trust Score %d · Bài xác thực đã được hội đồng bản ngữ chốt. Danh tính người góp ý trong phiên tuyển dịch vẫn được ẩn." % int(reviewer.get("trust_score", 0)), 8, UiKit.INK_2))
		var manage := UiKit.ghost_button("Xem trạng thái xác thực", 9)
		manage.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		manage.pressed.connect(func() -> void: _open_native_verification(selected_language))
		box.add_child(manage)
	else:
		var assessment: Dictionary = status.get("assessment", {})
		if str(assessment.get("status", "")) == "pending":
			box.add_child(UiKit.badge("Đang chờ hội đồng bản ngữ", UiKit.WARN_INK, UiKit.WARN_BG))
			box.add_child(UiKit.wrap("Bài làm đã được phân ngẫu nhiên. Khi hội đồng đánh giá xong, quyền chấm phiên 3 ngày sẽ được mở nếu đạt.", 8, UiKit.INK_2))
			var simulate := UiKit.ghost_button("Mô phỏng chốt hội đồng · demo", 8)
			simulate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			simulate.pressed.connect(func() -> void:
				var result: Dictionary = app.store.translator_simulate_native_peer_review(selected_language, str(assessment.get("country", "")))
				app.toast(str(result.get("message", "Chưa thể chốt bài xác thực.")))
				_refresh_keep_position()
			)
			box.add_child(simulate)
		else:
			box.add_child(UiKit.wrap("Xác thực để đủ điều kiện đặt cọc 1 INK/lượt đánh giá bản dịch. Lượt đạt chuẩn được chia quỹ (100 + N) INK; đánh giá sơ sài hoặc không hợp tác sẽ mất cọc.", 8, UiKit.INK_2))
			var start := UiKit.button("Xác thực ngôn ngữ ngay", true, 9)
			start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			start.pressed.connect(func() -> void: _open_native_quiz(selected_language))
			box.add_child(start)
	return card

func _open_native_verification(code: String) -> void:
	var status: Dictionary = app.store.translator_reviewer_status(code)
	var assessment: Dictionary = status.get("assessment", {})
	var sheet: Dictionary = app.open_sheet("Xác thực · %s" % str(PROFILE_NATIVE_LANGUAGES.get(code, code)), 440.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Trạng thái: %s · Trust Score %d" % ["Đã xác thực" if code in status.get("verified", []) else str(assessment.get("status", "Chưa xác thực")), int(status.get("trust_score", 0))], 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Mỗi lượt đánh giá trong phiên mù 3 ngày cần cọc 1 INK. Lượt hợp lệ được chia đều quỹ (100 + N) INK; danh tính các bên được giữ kín.", 8, UiKit.MUTED))
	if code not in status.get("verified", []) and str(assessment.get("status", "")) != "pending":
		var take_test := UiKit.button("Làm bài kiểm tra mẫu", true, 10)
		take_test.pressed.connect(func() -> void:
			app._close_sheets()
			_open_native_quiz(code)
		)
		box.add_child(take_test)

func _open_native_info() -> void:
	var sheet: Dictionary = app.open_sheet("Quyền đánh giá bản ngữ", 420.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Phiên đánh giá mù 3 ngày", 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Người dùng đã xác thực ngôn ngữ có thể nhận lượt đánh giá, cọc 1 INK mỗi lượt và được chia đều quỹ (100 + N) INK khi nhận xét đạt chuẩn. Cọc bị mất nếu bỏ lượt, đánh giá sơ sài hoặc không hợp tác.", 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Bài kiểm tra trong bản demo được gửi đến nhóm đánh giá chéo mô phỏng. Danh tính ứng viên và người góp ý luôn được ẩn trong phiên mù.", 8, UiKit.MUTED))

func _open_native_quiz(code: String) -> void:
	var questions: Array = app.store.translator_reviewer_quiz(code)
	if questions.is_empty():
		app.toast("Bài kiểm tra cho ngôn ngữ này chưa sẵn sàng.")
		return
	var sheet: Dictionary = app.open_sheet("Bài kiểm tra · %s" % str(PROFILE_NATIVE_LANGUAGES.get(code, code)), 720.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	var countries: Array = app.store.translator_native_countries(code)
	var country_code := str(countries[0].get("code", "")) if not countries.is_empty() else ""
	var answers: Array = []
	for question in questions: answers.append(-1)
	box.add_child(UiKit.wrap("Chọn cách hiểu tự nhiên nhất. Bài làm được gửi tới hội đồng ngẫu nhiên cùng ngôn ngữ; đây là luồng demo.", 8, UiKit.MUTED))
	for question_index in questions.size():
		var question: Dictionary = questions[question_index]
		var question_block := VBoxContainer.new()
		question_block.add_theme_constant_override("separation", 4)
		question_block.add_child(UiKit.wrap("%d. %s" % [question_index + 1, str(question.get("prompt", ""))], 9, UiKit.INK_2))
		var options: Array = question.get("options", [])
		var option_group: Array = []
		for choice_index in options.size():
			var option_chip := UiKit.chip(str(options[choice_index]), false, 8)
			option_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option_chip.pressed.connect(_select_native_answer.bind(answers, question_index, choice_index, option_group))
			option_group.append([option_chip, choice_index])
			question_block.add_child(option_chip)
		box.add_child(question_block)
	var submit := UiKit.button("Gửi bài xác thực", true, 10)
	submit.disabled = true
	submit.pressed.connect(func() -> void:
		var declared: Dictionary = app.store.translator_declare_native_language(code, country_code)
		if not bool(declared.get("ok", false)):
			app.toast(str(declared.get("message", "Không thể khai báo ngôn ngữ.")))
			return
		var result: Dictionary = app.store.translator_submit_reviewer_quiz(code, answers, country_code)
		app.toast(str(result.get("message", "Chưa gửi được bài.")))
		if bool(result.get("ok", false)):
			app._close_sheets()
			_refresh_keep_position()
		)
	footer.add_child(submit)
	for question_index in questions.size():
		for child in box.get_children():
			if child is VBoxContainer and child.get_child_count() > 1:
				for chip in child.get_children().slice(1):
					chip.pressed.connect(func() -> void: submit.disabled = answers.has(-1))

func _select_native_answer(answers: Array, question_index: int, choice_index: int, option_group: Array) -> void:
	answers[question_index] = choice_index
	for option in option_group:
		UiKit.set_chip_state(option[0], int(option[1]) == choice_index)

func _role_entry_cards() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	section.add_child(_section_head("Khu vực sáng tác & dịch thuật"))
	var author_stories: Array = app.store.stories_by_author(str(app.store.creator_author))
	var pending_reviews: int = app.store.translator_pending_count()
	var author_sub := "Ký quỹ 90 ngày %s INK · %d tác phẩm · %d hồ sơ cần xử lý" % [UiKit.token(app.wallet_state.story_escrow_locked_leaf), author_stories.size(), pending_reviews]
	section.add_child(_role_entry_card("Author Studio", "Quản lý tác phẩm, ứng viên và phiên đánh giá 3 ngày.", author_sub, "Mở khu vực Tác giả", app.open_author_center, UiKit.PINE))
	var projects: Array = app.store.translator_projects()
	var translator_status_text: String = "Chưa đăng ký" if app.store.translator_tier() == "none" else app.store.translator_tier_name()
	var translator_sub := "%s · %d bản dịch đang chạy · cọc ứng tuyển 100 INK" % [translator_status_text, projects.size()]
	section.add_child(_role_entry_card("Trung tâm Dịch giả", "Theo dõi hồ sơ, tiến độ dịch và khoản cọc.", translator_sub, "Mở Trung tâm Dịch giả", func() -> void: app.open_translator_center("overview"), UiKit.ACCENT))
	return section


func _moderator_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	var rank_state: ModeratorRankState = app.moderator_rank
	if rank_state == null or app.report_center == null:
		return section
	var widget := ModeratorProfileWidget.new(app)
	section.add_child(_section_head("Kiểm duyệt viên & uy tín", "Mở Trung tâm tố cáo", app.open_report_center))
	section.add_child(UiKit.wrap("Hồ sơ kiểm duyệt của vai %s. Chỉ độc giả thuần túy (không huy hiệu Tác giả hoặc Dịch giả) được kích hoạt hồ sơ và xét lên/hạ cấp." % app.current_user_label(), 8, UiKit.MUTED))
	var notice := str(app.report_center.moderation_notice())
	if not notice.is_empty():
		var tone := UiKit.ACCENT if not str(app.report_center.moderation_lock_reason()).is_empty() else UiKit.WARN_INK
		section.add_child(UiKit.wrap(notice, 8, tone))
	section.add_child(widget.rank_progression_card(true))
	section.add_child(widget.simulator_panel(_refresh_keep_position))
	return section

func _language_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	var state: AssessmentState = app.language_assessment
	if state == null:
		return section
	section.add_child(_section_head("Thẩm định ngôn ngữ bản địa", "Mở bài đánh giá", app.open_language_assessment))
	section.add_child(UiKit.wrap("Hồ sơ %s · %s. Bài đánh giá 10 câu, trọng số 40/35/25 và 3 cổng bắt buộc; bậc thẩm định chỉ mở quyền chấm chéo, không phát INK thưởng." % [app.current_user_label(), AssessmentTypes.tier_short(state.tier())], 8, UiKit.MUTED))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.label(AssessmentTypes.tier_label(state.tier()), 11, UiKit.INK, true))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.badge(AssessmentEngine.assessor_code(state.current_user_id), UiKit.INK_2, UiKit.PAPER_2))
	box.add_child(top)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	stats.add_child(MobileUi.stat("%.1f%%" % state.accuracy(), "Độ chính xác"))
	stats.add_child(MobileUi.stat(str(int(state.profile().get("cases_total", 0))), "Ca đã chấm"))
	stats.add_child(MobileUi.stat("%.0f%%" % state.on_time_rate(), "Đúng hạn"))
	box.add_child(stats)
	var promo := state.promotion(false)
	box.add_child(UiKit.wrap(str(promo.get("summary", "")), 8, UiKit.INK_2))
	var shown := 0
	for row in promo.get("rows", []):
		var item: Dictionary = row
		if shown >= 3:
			break
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		line.add_child(UiKit.label(str(item.get("label", "")), 7, UiKit.MUTED))
		line.add_child(UiKit.spacer())
		line.add_child(UiKit.label("%s / %s" % [str(item.get("current", "")), str(item.get("target", ""))], 7, UiKit.OK if bool(item.get("met", false)) else UiKit.INK_2))
		box.add_child(line)
		shown += 1
	var notice := state.lock_reason()
	if notice.is_empty():
		notice = state.blocked_reason()
	if not notice.is_empty():
		box.add_child(UiKit.wrap(notice, 8, UiKit.ACCENT))
	var open := UiKit.button("Mở Đánh giá ngôn ngữ", false, 9)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void: app.open_language_assessment())
	box.add_child(open)
	section.add_child(card)
	return section


func _role_entry_card(title: String, description: String, detail: String, action: String, callback: Callable, tone: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label(title, 13, tone, true))
	box.add_child(UiKit.wrap(description, 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(detail, 8, UiKit.MUTED))
	var open := UiKit.button(action, false, 9)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(callback)
	box.add_child(open)
	return card
func _activity_shortcuts() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	section.add_child(_section_head("Hoạt động & tủ sách"))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 4, 12, 4))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	card.add_child(list)
	var rows := [
		["Truyện đang đọc & đã lưu", "%d đang đọc · %d đã lưu" % [app.store.reading_stories().size(), app.store.saved_stories().size()], "library"],
		["Chương đã mở khóa bằng INK", "%d chương trong tủ sách" % app.store.unlocked_chapters().size(), "unlocked"],
		["Lịch sử đánh giá 3 ngày & cộng đồng", "Cọc 1 INK/lượt · chia quỹ (100 + N) INK", "reviews"]
	]
	for row_index in rows.size():
		var row_data: Array = rows[row_index]
		var selected_kind := str(row_data[2])
		list.add_child(_settings_row(str(row_data[0]), str(row_data[1]), func() -> void: _open_activity_sheet(selected_kind)))
		if row_index < rows.size() - 1: list.add_child(UiKit.vline(1, UiKit.LINE))
	section.add_child(card)
	return section

func _open_activity_sheet(kind: String) -> void:
	var title := "Hoạt động gần đây"
	if kind == "unlocked": title = "Chương đã mở khóa"
	elif kind == "reviews": title = "Lịch sử đánh giá 3 ngày"
	var sheet: Dictionary = app.open_sheet(title, 640.0)
	var box: VBoxContainer = sheet["box"]
	if kind == "library":
		box.add_child(UiKit.label("Đang đọc", 12, UiKit.INK, true))
		var reading: Array = app.store.reading_stories()
		if reading.is_empty(): box.add_child(UiKit.wrap("Chưa có truyện đang đọc. Tiến độ sẽ xuất hiện tại đây khi bạn đọc chương đầu tiên.", 9, UiKit.MUTED))
		for entry in reading:
			var story: Dictionary = entry.get("story", {})
			var progress: Dictionary = entry.get("progress", {})
			box.add_child(UiKit.label("%s · đến chương %d" % [str(story.get("title", "Truyện")), int(progress.get("chapter", 1))], 10, UiKit.INK_2))
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.label("Đã lưu", 12, UiKit.INK, true))
		var saved_stories: Array = app.store.saved_stories()
		if saved_stories.is_empty(): box.add_child(UiKit.wrap("Chưa có truyện nào được lưu.", 9, UiKit.MUTED))
		for story in saved_stories: box.add_child(UiKit.label(str(story.get("title", "Truyện")), 10, UiKit.INK_2))
	elif kind == "unlocked":
		var chapters: Array = app.store.unlocked_chapters()
		if chapters.is_empty(): box.add_child(UiKit.wrap("Chưa có chương trả phí nào được mở khóa.", 9, UiKit.MUTED))
		for chapter in chapters:
			var story: Dictionary = app.store.story_by_id(str(chapter.get("story_id", "")))
			box.add_child(UiKit.label("%s · Chương %d · %s INK" % [str(story.get("title", "Truyện")), int(chapter.get("index", 0)), UiKit.token(float(chapter.get("price", 0)))], 10, UiKit.INK_2))
	else:
		var shown := 0
		for entry in app.wallet_state.ledger:
			var type := str(entry.get("type", ""))
			if type not in [WalletTypes.TYPE_REVIEW_STAKE, WalletTypes.TYPE_REVIEW_POOL]: continue
			box.add_child(UiKit.label("%s · %s · %s" % [str(entry.get("label", "Đánh giá")), str(entry.get("status", "")), str(entry.get("at", ""))], 9, UiKit.INK_2))
			box.add_child(UiKit.wrap(str(entry.get("detail", "")), 8, UiKit.MUTED))
			shown += 1
			if shown >= 8: break
		if shown == 0: box.add_child(UiKit.wrap("Chưa có lượt đánh giá nào. Khi tham gia phiên mù 3 ngày, trạng thái cọc và quyết toán sẽ được lưu tại đây.", 9, UiKit.MUTED))

func _reader_controls_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(UiKit.label("Cài đặt trình đọc", 13, UiKit.INK, true))
	box.add_child(_choice_row("Nền đọc mặc định", [["light", "Sáng"], ["sepia", "Sepia"], ["dark", "Tối"]], str(app.store.settings.get("theme", "sepia")), func(value: String) -> void:
		app.store.settings["theme"] = value
		app.store.save_settings()
		_refresh_keep_position()
	))
	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 8)
	font_row.add_child(UiKit.label("Cỡ chữ", 10, UiKit.INK_2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_row.add_child(fill)
	var minus := UiKit.ghost_button("A−", 10)
	minus.pressed.connect(func() -> void: _adjust_profile_font(-1))
	font_row.add_child(minus)
	font_row.add_child(UiKit.label("%d px" % int(app.store.settings.get("size", 18)), 10, UiKit.MUTED))
	var plus := UiKit.ghost_button("A+", 10)
	plus.pressed.connect(func() -> void: _adjust_profile_font(1))
	font_row.add_child(plus)
	box.add_child(font_row)
	var watermark := CheckButton.new()
	watermark.text = "Ghi chú chống sao chép & watermark"
	watermark.button_pressed = bool(app.store.settings.get("reader_watermark", true))
	watermark.toggled.connect(func(enabled: bool) -> void: _save_profile_toggle("reader_watermark", enabled))
	box.add_child(watermark)
	return card

func _adjust_profile_font(delta: int) -> void:
	app.store.settings["size"] = clampi(int(app.store.settings.get("size", 18)) + delta, 14, 26)
	app.store.save_settings()
	_refresh_keep_position()

func _notification_settings_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.label("Thông báo", 13, UiKit.INK, true))
	for row_data in [["notify_reviews", "Phiên đánh giá 3 ngày"], ["notify_candidates", "Kết quả ứng viên"], ["notify_chapters", "Chương mới từ truyện theo dõi"]]:
		var toggle := CheckButton.new()
		toggle.text = str(row_data[1])
		toggle.button_pressed = bool(app.store.settings.get(str(row_data[0]), true))
		var setting_key := str(row_data[0])
		toggle.toggled.connect(func(enabled: bool) -> void: _save_profile_toggle(setting_key, enabled))
		box.add_child(toggle)
	return card

func _save_profile_toggle(key: String, enabled: bool) -> void:
	app.store.settings[key] = enabled
	app.store.save_settings()
	app.toast("Đã lưu cài đặt.")
func _open_terms() -> void:
	var sheet: Dictionary = app.open_sheet("Điều khoản & bản quyền", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Tôn trọng quyền tác giả", 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chỉ đăng nội dung bạn sở hữu hoặc được cấp quyền. Bản dịch cần ghi nhận nguồn và tuân thủ thỏa thuận với tác giả gốc; không sao chép hay phát tán bản thảo chưa công bố.", 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Watermark và ghi chú chống sao chép hỗ trợ nhắc nhở, không thay thế biện pháp bảo vệ bản quyền. Ví Pi ↔ INK và các giao dịch trong bản dựng này là dữ liệu mô phỏng trên thiết bị.", 8, UiKit.MUTED))

func _open_logout() -> void:
	var sheet: Dictionary = app.open_sheet("Đăng xuất / đổi tài khoản", 400.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(UiKit.wrap("Đây là hồ sơ demo lưu cục bộ, chưa kết nối đăng nhập thật. Đăng xuất mô phỏng chỉ rời khu vực hồ sơ; dữ liệu đọc và ví vẫn được giữ trên thiết bị.", 9, UiKit.INK_2))
	var edit := UiKit.button("Đổi tên hồ sơ demo", true, 10)
	edit.pressed.connect(func() -> void:
		app._close_sheets()
		_open_profile_edit()
	)
	footer.add_child(edit)
	var sign_out := UiKit.ghost_button("Rời hồ sơ demo", 10)
	sign_out.pressed.connect(func() -> void:
		app._close_sheets()
		app.show_explore()
		app.toast("Đã rời hồ sơ demo · dữ liệu vẫn được lưu trên thiết bị")
	)
	footer.add_child(sign_out)
