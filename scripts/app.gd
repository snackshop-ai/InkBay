extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")
const MarketplaceEngine = preload("res://scripts/translator_marketplace_engine.gd")

const DESIGN := Vector2(390.0, 844.0)
const BEZEL := 12.0
const STATUS_H := 52.0
const NAV_H := 62.0
const NAV_BOTTOM := 18.0
const NAV_SIDE := 14.0
const NAV_TOP := DESIGN.y - NAV_BOTTOM - NAV_H

const TAB_TITLES := {
	"explore": "Khám phá",
	"library": "Tủ sách",
	"studio": "Sáng tác",
	"wallet": "Ví",
	"profile": "Hồ sơ"
}

const TAB_NUMBERS := {"explore": "01", "library": "02", "studio": "03", "wallet": "04", "profile": "05"}

const DEMO_ACCOUNTS := [["Độc giả thường · Cấp 1", "reader_demo"], ["Độc giả Cấp 2 · Bảo Trân", "reader_tier2"], ["Độc giả Cấp 3 · Quốc Huy", "reader_tier3"], ["Tác giả · Hạ Vũ", "author_havu"], ["Dịch giả · Minh Anh", "translator_minhanh"]]

var store := NetStore.new()
var read_stats := ReadStatsState.new()
var wallet_state := WalletState.new()
var wallet_vault := WalletVaultState.new()
var story_staking := StoryStakingEngine.new()
var report_center := ReportCenterState.new()
var moderator_rank := ModeratorRankState.new()
var language_assessment := AssessmentState.new()
var translator_cert := TranslatorCertState.new()
var moderator_cert := ModeratorCertState.new()
var author_publish: AuthorPublishState
var comic_state: ComicState

var phone: Control
var screen: Control
var content: Control
var nav: Control
var toast_layer: Control
var sheet_layer: Control
var sim_drawer: SimDrawer
var _sim_owner: Node
var _sim_groups: Array = []
var side_left: Control
var side_right: Control
var side_number: Label
var side_name: Label
var status_time: Label

var current_view: Control
var active_tab := "explore"
var wallet_swap_direction := "pi_to_leaf"
var wallet_ledger_filter := WalletVaultTypes.FILTER_ALL
var wallet_show_all_history := false
var wallet_funding_filter := "all"
var wallet_funding_show_all := false
var library_segment := "all"
var studio_section := "dashboard"
var current_mode := "tab"
var tab_items := {}
var current_user_id := "reader_demo"


func _ready() -> void:
	# Danh tính Studio phải khớp tài khoản đang đăng nhập trước khi mọi module
	# đọc dữ liệu tác giả, nếu không trang Sáng tác sẽ hiển thị dữ liệu Hạ Vũ.
	store.set_account_identity(current_user_id)
	wallet_state.initialize(store)
	wallet_vault.initialize(wallet_state, store)
	wallet_state.wallet_vault = wallet_vault
	story_staking.initialize(store, wallet_state)
	read_stats.initialize(store)
	report_center.initialize(store, wallet_state, current_user_id)
	moderator_rank.initialize(current_user_id)
	report_center.set_rank_state(moderator_rank)
	_sync_role_state()
	_sync_wallet_vault_role()
	language_assessment.initialize()
	_sync_language_assessment_role()
	if language_assessment.current_user_id != current_user_id:
		language_assessment.set_current_user(current_user_id)
	translator_cert.initialize(current_user_id)
	store.bind_translator_cert(translator_cert)
	moderator_cert.initialize(current_user_id)
	report_center.set_moderator_cert(moderator_cert)
	author_publish = AuthorPublishState.new(wallet_state, store, report_center)
	if store.is_seeded_author(store.current_author_name()):
		author_publish.ensure_demo()
	author_publish.process_refunds()
	comic_state = ComicState.new()
	comic_state.initialize(store, wallet_state, author_publish)
	comic_state.set_demo_cert("en-vi")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	_build_phone()
	_build_status_bar()
	_build_content()
	_build_nav()
	_build_overlays()
	show_explore()
	resized.connect(_layout)
	_layout.call_deferred()

	var clock := Timer.new()
	clock.wait_time = 15.0
	clock.autostart = true
	clock.timeout.connect(_refresh_clock)
	add_child(clock)
	_refresh_clock()
	var review_runtime_clock := Timer.new()
	review_runtime_clock.wait_time = 15.0
	review_runtime_clock.autostart = true
	review_runtime_clock.timeout.connect(_on_review_runtime_clock)
	add_child(review_runtime_clock)


func _on_review_runtime_clock() -> void:
	var changed := process_review_runtime()
	if not story_staking.process_due().is_empty():
		changed = true
	if report_center.process_due() > 0:
		changed = true
	if not author_publish.process_refunds().is_empty():
		changed = true
	if comic_state != null and not comic_state.sweep_waitlist().is_empty():
		changed = true
	var vault_changed := false
	if not wallet_vault.release_due_translations().is_empty():
		vault_changed = true
	if not wallet_vault.expire_due_reports().is_empty():
		vault_changed = true
	if not wallet_vault.refund_due_stakes().is_empty():
		vault_changed = true
	if language_assessment.has_pending_review():
		var pending: Dictionary = language_assessment.pending_review()
		var review_due := int(pending.get("created_at", 0)) + AssessmentTypes.REVIEW_WINDOW_HOURS * 3600
		if review_due <= language_assessment.now():
			language_assessment.resolve_pending_review()
			changed = true
	if vault_changed:
		changed = true
	if current_view == null:
		return
	if current_view.has_method("_update_recruitment_countdowns"):
		current_view.call("_update_recruitment_countdowns")
	if not changed:
		return
	if active_tab == "studio" and studio_section == "localization":
		show_studio()
	elif active_tab == "wallet" and vault_changed:
		show_wallet_tab()
	elif active_tab == "library" and current_view.has_method("refresh_library"):
		current_view.call("refresh_library")
	elif current_mode == "detail" and current_view.has_method("_render"):
		current_view.call("_render")


func _build_backdrop() -> void:
	var base := ColorRect.new()
	base.color = Color("#171310")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(Color("#211a14"), Color("#100d0b"))
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.65, 0.22, 0.16, 0.16))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.anchor_right = 0.0
	glow.anchor_bottom = 0.0
	glow.offset_left = -220
	glow.offset_top = -260
	glow.offset_right = 520
	glow.offset_bottom = 480
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var glow_gold := TextureRect.new()
	glow_gold.texture = UiKit.radial_glow(Color(0.86, 0.65, 0.35, 0.11))
	glow_gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow_gold.stretch_mode = TextureRect.STRETCH_SCALE
	glow_gold.anchor_left = 1.0
	glow_gold.anchor_right = 1.0
	glow_gold.anchor_top = 1.0
	glow_gold.anchor_bottom = 1.0
	glow_gold.offset_left = -560
	glow_gold.offset_top = -520
	glow_gold.offset_right = 80
	glow_gold.offset_bottom = 120
	glow_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow_gold)

	side_left = VBoxContainer.new()
	side_left.anchor_left = 0.0
	side_left.anchor_top = 0.5
	side_left.anchor_bottom = 0.5
	side_left.offset_left = 64
	side_left.offset_top = -190
	side_left.add_theme_constant_override("separation", 18)
	add_child(side_left)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(38, 38)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	seal.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 11, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var seal_text := UiKit.label("I", 20, UiKit.CREAM, true)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(seal_text)
	side_left.add_child(seal)
	side_left.add_child(UiKit.tracked("INKDAO · WEB3", 9, UiKit.GOLD_BRIGHT, 3))

	var headline := UiKit.label("Đọc chậm.\nViết thật.\nNhận đủ.", 42, UiKit.CREAM, true)
	headline.add_theme_constant_override("line_spacing", 8)
	side_left.add_child(headline)

	var rule := ColorRect.new()
	rule.color = UiKit.ACCENT
	rule.custom_minimum_size = Vector2(46, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side_left.add_child(rule)

	var sub := UiKit.wrap("Truyện chữ của tác giả Việt.\n90% doanh thu chương gốc về tay người viết.", 12, Color(0.85, 0.8, 0.72, 0.72))
	sub.custom_minimum_size = Vector2(280, 0)
	side_left.add_child(sub)

	side_right = VBoxContainer.new()
	side_right.anchor_left = 1.0
	side_right.anchor_right = 1.0
	side_right.anchor_top = 0.5
	side_right.anchor_bottom = 0.5
	side_right.offset_left = -220
	side_right.offset_right = -64
	side_right.offset_top = -120
	side_right.alignment = BoxContainer.ALIGNMENT_CENTER
	side_right.add_theme_constant_override("separation", 2)
	add_child(side_right)
	side_number = UiKit.label("01", 84, Color(0.96, 0.91, 0.82, 0.1), true)
	side_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side_right.add_child(side_number)
	side_name = UiKit.tracked("KHÁM PHÁ", 10, UiKit.GOLD_BRIGHT, 3)
	side_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side_right.add_child(side_name)
	var side_meta := UiKit.tracked("MOBILE · 390 × 844", 8, Color(0.85, 0.8, 0.72, 0.4), 2)
	side_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side_right.add_child(side_meta)


func _build_phone() -> void:
	phone = Control.new()
	phone.size = DESIGN
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(phone)

	var bezel := Panel.new()
	bezel.position = Vector2(-BEZEL, -BEZEL)
	bezel.size = DESIGN + Vector2(BEZEL * 2.0, BEZEL * 2.0)
	var bezel_style := UiKit.box(Color("#0e0c0a"), 54, Color("#2d2620"), 1, Vector4(0, 0, 0, 0))
	bezel_style.shadow_color = Color(0.03, 0.02, 0.01, 0.55)
	bezel_style.shadow_size = 42
	bezel_style.shadow_offset = Vector2(0, 22)
	bezel.add_theme_stylebox_override("panel", bezel_style)
	bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(bezel)

	screen = Panel.new()
	screen.size = DESIGN
	screen.clip_contents = true
	var screen_style := UiKit.box(UiKit.PAPER, 40, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	screen.add_theme_stylebox_override("panel", screen_style)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	phone.add_child(screen)


func _build_status_bar() -> void:
	var island := Panel.new()
	island.position = Vector2(141, 9)
	island.size = Vector2(108, 28)
	island.add_theme_stylebox_override("panel", UiKit.box(Color("#0b0908"), 14, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	island.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(island)

	var lens := Panel.new()
	lens.position = Vector2(84, 10)
	lens.size = Vector2(8, 8)
	lens.add_theme_stylebox_override("panel", UiKit.box(Color("#26221e"), 4, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	island.add_child(lens)

	status_time = UiKit.label("9:41", 12, UiKit.INK)
	status_time.position = Vector2(26, 16)
	status_time.add_theme_font_override("font", UiKit.serif_font(700))
	screen.add_child(status_time)

	var icons := StatusIcons.new()
	icons.position = Vector2(DESIGN.x - 82, 16)
	icons.size = Vector2(58, 12)
	icons.ink = UiKit.INK
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(icons)


func _build_content() -> void:
	content = Control.new()
	content.position = Vector2(0, STATUS_H)
	content.size = Vector2(DESIGN.x, NAV_TOP - 8.0 - STATUS_H)
	content.clip_contents = true
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	screen.add_child(content)


func _build_nav() -> void:
	nav = Panel.new()
	nav.position = Vector2(NAV_SIDE, NAV_TOP)
	nav.size = Vector2(DESIGN.x - NAV_SIDE * 2.0, NAV_H)
	var style := UiKit.box(Color(1, 0.99, 0.97, 0.97), 22, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	style.shadow_color = Color(0.15, 0.1, 0.06, 0.14)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0, 8)
	nav.add_theme_stylebox_override("panel", style)
	screen.add_child(nav)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	row.add_theme_constant_override("separation", 0)
	nav.add_child(row)

	row.add_child(_tab_item("explore", "Khám phá", "compass"))
	row.add_child(_tab_item("library", "Tủ sách", "library"))
	row.add_child(_tab_item("studio", "Sáng tác", "pen"))
	row.add_child(_tab_item("wallet", "Ví", "wallet"))
	row.add_child(_tab_item("profile", "Hồ sơ", "user"))
	_set_tab_active(active_tab)


func _tab_item(key: String, label_text: String, icon_kind: String) -> Control:
	var item := VBoxContainer.new()
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.alignment = BoxContainer.ALIGNMENT_CENTER
	item.add_theme_constant_override("separation", 3)
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			go_tab(key)
	)

	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(42, 26)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 13, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var icon := NavIcon.new().setup(icon_kind, UiKit.MUTED)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	item.add_child(holder)

	var lbl := UiKit.label(label_text, 9, UiKit.MUTED)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(lbl)

	tab_items[key] = {"icon": icon, "label": lbl, "holder": holder}
	return item


func _set_tab_active(key: String) -> void:
	for tab_key in tab_items.keys():
		var entry: Dictionary = tab_items[tab_key]
		var is_active: bool = tab_key == key
		entry["icon"].set_color(UiKit.ACCENT if is_active else UiKit.MUTED)
		entry["label"].add_theme_color_override("font_color", UiKit.ACCENT if is_active else UiKit.MUTED)
		var holder: PanelContainer = entry["holder"]
		if is_active:
			holder.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 13, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.12), 1, Vector4(0, 0, 0, 0)))
			holder.custom_minimum_size = Vector2(48, 26)
		else:
			holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 13, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
			holder.custom_minimum_size = Vector2(42, 26)
	if side_number:
		side_number.text = str(TAB_NUMBERS.get(key, "01"))
	if side_name:
		side_name.text = str(TAB_TITLES.get(key, "KHÁM PHÁ")).to_upper()


func _build_overlays() -> void:
	sim_drawer = SimDrawer.new()
	sim_drawer.build(self)
	screen.add_child(sim_drawer)

	sheet_layer = Control.new()
	sheet_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(sheet_layer)

	toast_layer = Control.new()
	toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(toast_layer)

	var home := Panel.new()
	home.anchor_left = 0.5
	home.anchor_right = 0.5
	home.anchor_top = 1.0
	home.anchor_bottom = 1.0
	home.offset_left = -60
	home.offset_right = 60
	home.offset_top = -13
	home.offset_bottom = -8
	home.add_theme_stylebox_override("panel", UiKit.box(Color(0.11, 0.09, 0.07, 0.32), 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(home)

	var mask := CornerMask.new()
	mask.size = DESIGN
	mask.radius = 39.0
	mask.color = Color("#0e0c0a")
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(mask)


func _layout() -> void:
	if phone == null:
		return
	var wide := size.x >= 1120.0
	var avail_w := size.x - (300.0 if wide else 24.0)
	var s := minf(avail_w / DESIGN.x, (size.y - 24.0) / DESIGN.y)
	s = clampf(s, 0.5, 1.08)
	phone.scale = Vector2(s, s)
	phone.position = ((size - DESIGN * s) * 0.5).round()
	if side_left:
		side_left.visible = wide
	if side_right:
		side_right.visible = wide


func _refresh_clock() -> void:
	if status_time == null:
		return
	var t := Time.get_time_dict_from_system()
	status_time.text = "%d:%02d" % [int(t.hour), int(t.minute)]


func refresh_wallet() -> void:
	wallet_state.sync_pi_from_store()
	if active_tab == "wallet":
		show_wallet_tab()


func _sync_wallet_vault_role() -> void:
	wallet_vault.set_role(report_center.has_author_badge(), report_center.has_translator_badge())


func _sync_language_assessment_role() -> void:
	language_assessment.set_role(report_center.has_author_badge(), report_center.has_translator_badge())


func role_effect_text(role: String) -> String:
	match role:
		"author":
			return "Sáng tác luôn mở; huy hiệu mở quyền dịch truyện người khác khi có Chứng chỉ Dịch giả ACTIVE, khoá kiểm duyệt và thẩm định chéo"
		"translator":
			return "mở Trung tâm Dịch giả; Sáng tác vẫn mở để đăng tác phẩm đầu tiên; khoá kiểm duyệt và thẩm định chéo"
		_:
			return "Sáng tác vẫn mở để đăng tác phẩm đầu tiên; mở kiểm duyệt & thẩm định ngôn ngữ; Trung tâm Dịch giả cần Chứng chỉ ACTIVE"


func apply_account_role(role: String) -> Dictionary:
	var result: Dictionary = store.set_account_role(role)
	var target := str(result.get("role", "reader"))
	_apply_moderator_role(target)
	_sync_wallet_vault_role()
	_sync_language_assessment_role()
	refresh_wallet()
	toast("Huy hiệu %s · %s" % [str(result.get("badge", store.role_badge_label())), role_effect_text(target)])
	return result


func reopen_sim() -> void:
	if sim_drawer != null and sim_drawer.count_items() > 0:
		sim_drawer.open()


func _sync_role_state() -> void:
	if store == null:
		return
	_apply_moderator_role(str(store.account_role()))


func _apply_moderator_role(role: String) -> void:
	if moderator_rank == null:
		return
	# Vai tài khoản là lựa chọn mô phỏng: quyền kiểm duyệt do role_allows()
	# quyết định, nên đổi vai không ghi hồ sơ xung đột lợi ích. Về vai Độc giả
	# thì mở lại hồ sơ kiểm duyệt và dọn dấu vết khóa của lần chuyển vai trước.
	if str(role) == "reader":
		moderator_rank.clear_conflict_lock(true)


func set_language_role(has_author: bool, has_translator: bool) -> void:
	language_assessment.set_role(has_author, has_translator)
	var label := "độc giả thuần túy"
	if has_author:
		label = "Tác giả (khóa thẩm định chéo)"
	elif has_translator:
		label = "Dịch giả (khóa thẩm định chéo)"
	toast("Vai thử nghiệm: %s." % label)


func cycle_language_account() -> void:
	var list: Array = demo_account_list()
	var next_index := 0
	for index in list.size():
		var account: Array = list[index]
		if str(account[1]) == current_user_id:
			next_index = (index + 1) % list.size()
			break
	var target: Array = list[next_index]
	if set_current_user_context(str(target[1])):
		language_assessment.set_current_user(str(target[1]))
		toast("Hồ sơ ngôn ngữ · %s" % str(target[0]))


func open_wallet_pi_withdrawal() -> void:
	if current_view != null and current_view.has_method("open_pi_withdrawal"):
		current_view.call("open_pi_withdrawal")


func open_wallet_deposit() -> void:
	if current_view != null and current_view.has_method("open_deposit"):
		current_view.call("open_deposit")
		return
	_close_sheets()
	go_tab("wallet")
	if current_view != null and current_view.has_method("open_deposit"):
		current_view.call("open_deposit")


func open_wallet_convert() -> void:
	if current_view != null and current_view.has_method("open_convert"):
		current_view.call("open_convert")


func scroll_wallet_to_ledger() -> void:
	if current_view != null and current_view.has_method("scroll_to_ledger"):
		current_view.call("scroll_to_ledger")


func set_current_user_context(user_id: String) -> bool:
	for account in DEMO_ACCOUNTS:
		if str(account[1]) == user_id:
			current_user_id = user_id
			store.set_account_identity(user_id)
			report_center.set_current_user(user_id)
			moderator_rank.set_user(user_id)
			_sync_role_state()
			_sync_wallet_vault_role()
			_sync_language_assessment_role()
			language_assessment.set_current_user(user_id)
			refresh_wallet()
			return true
	return false


func demo_account_list() -> Array:
	return DEMO_ACCOUNTS


func current_user_label() -> String:
	for account in DEMO_ACCOUNTS:
		if str(account[1]) == current_user_id:
			return str(account[0])
	return "Độc giả thường"


func _swap(view: Control, mode: String, tab_key: String = "") -> void:
	if content == null:
		view.queue_free()
		return
	_close_sheets()
	if current_view:
		current_view.queue_free()
	current_view = view
	current_mode = mode
	var detail := mode == "detail"
	if nav:
		nav.visible = not detail
	if sim_drawer:
		sim_drawer.place(detail)
	_prune_sim.call_deferred()
	content.size = Vector2(DESIGN.x, DESIGN.y - STATUS_H - (0.0 if detail else (DESIGN.y - NAV_TOP + 8.0)))
	content.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if mode == "tab":
		active_tab = tab_key
		_set_tab_active(tab_key)
	view.modulate.a = 0.0
	var tw := view.create_tween()
	tw.tween_property(view, "modulate:a", 1.0, 0.16)


func go_tab(key: String) -> void:
	_close_sheets()
	match key:
		"library": show_library()
		"studio": show_studio()
		"wallet": show_wallet_tab()
		"profile": show_profile()
		_: show_explore()


func show_home() -> void:
	show_explore()


func show_explore() -> void:
	var view := MExploreView.new()
	view.build(self)
	_swap(view, "tab", "explore")


func show_library() -> void:
	var view := MLibraryView.new()
	view.build(self)
	_swap(view, "tab", "library")


func show_studio() -> void:
	if store.is_seeded_author(store.current_author_name()):
		author_publish.ensure_demo()
	author_publish.process_refunds()
	var view := MStudioView.new()
	view.build(self)
	_swap(view, "tab", "studio")


func show_publish_story() -> void:
	var view := MPublishStoryView.new()
	view.build(self)
	_swap(view, "detail")


func show_comic_studio(section: String = "upload", slug: String = "", chapter: int = 1) -> void:
	if comic_state == null:
		return
	var view := MComicView.new()
	view.build(self, section, slug, chapter)
	_swap(view, "detail")


func show_translator_center(p_section: String = "overview", project_id: String = "") -> void:
	var view := MTranslatorView.new()
	view.build(self, p_section, project_id)
	_swap(view, "detail")


func process_review_runtime() -> bool:
	var changed := false
	if not RecruitmentFlow.process_due_sessions(store, wallet_state).is_empty():
		changed = true
	if not RecruitmentFlow.process_waitlist(store, wallet_state).is_empty():
		changed = true
	for expired in store.translator_expire_review_assignments():
		wallet_state.settle_review_stake(str(expired.get("app_id", "")), false)
		changed = true
	for app_id in store.translator_close_due_sessions():
		var application := store.translator_application(str(app_id))
		var assignment := store.translator_review_assignment(str(app_id))
		var session_ready := str(application.get("status", "")) == "ready"
		if str(assignment.get("status", "")) == "submitted":
			var count := maxi(1, int(application.get("review_count", 1)))
			wallet_state.settle_review_stake(str(app_id), true, 100.0 / float(count) if session_ready else 0.0)
		wallet_state.release_translation_pool(str(app_id), not session_ready)
		changed = true
	return changed


func cancel_native_review(app_id: String) -> Dictionary:
	var result: Dictionary = store.translator_cancel_accepted_review(app_id)
	if bool(result.get("ok", false)):
		wallet_state.cancel_review_stake(app_id)
	return result


func open_translator_center(p_section: String = "overview") -> void:
	show_translator_center(p_section)


func show_review_center() -> void:
	var view := MTranslatorView.new()
	view.build(self, "review", "", true)
	_swap(view, "detail")


func open_review_center() -> void:
	show_review_center()


func open_translator_application(_app_id: String) -> void:
	show_translator_center("applications")


func open_translation_workspace(project_id: String) -> void:
	show_translator_center("workspace", project_id)


func open_translator_review(app_id: String) -> void:
	show_translator_center("review")
	if current_view != null and current_view.has_method("open_review"):
		current_view.call("open_review", app_id)


func open_translator_apply(story_slug: String) -> void:
	show_story(story_slug)
	if current_view != null and current_view.has_method("open_application_flow"):
		current_view.call("open_application_flow")


func translator_demo_reset() -> void:
	store.translator_reset_demo()
	show_translator_center("overview")
	toast("Đã đặt lại dữ liệu Trung tâm Dịch giả")


func open_author_join() -> void:
	show_studio()


func open_author_center() -> void:
	show_studio()


func open_author_withdraw() -> void:
	go_tab("wallet")


func show_wallet_tab() -> void:
	wallet_state.sync_pi_from_store()
	_sync_wallet_vault_role()
	var view := MWalletView.new()
	view.build(self)
	_swap(view, "tab", "wallet")

func open_story_staking() -> void:
	var view := MStoryStakingView.new()
	view.build(self)
	_swap(view, "detail")


func show_profile() -> void:
	var view := MProfileView.new()
	view.build(self)
	_swap(view, "tab", "profile")


func show_report_center() -> void:
	var view := MReportCenterView.new()
	view.build(self)
	_swap(view, "detail")


func open_report_center() -> void:
	show_report_center()


func show_language_assessment() -> void:
	var view := MAssessmentView.new()
	view.build(self)
	_swap(view, "detail")


func open_language_assessment() -> void:
	show_language_assessment()


func show_translator_cert() -> void:
	var view := MTranslatorCertView.new()
	view.build(self)
	_swap(view, "detail")


func open_translator_cert() -> void:
	show_translator_cert()


func show_moderator_cert() -> void:
	var view := MModeratorCertView.new()
	view.build(self)
	_swap(view, "detail")


func open_moderator_cert() -> void:
	show_moderator_cert()


func language_demo_pass() -> void:
	var result := language_assessment.simulate_pass()
	toast(str(result.get("message", "")))


func language_demo_borderline() -> void:
	var result := language_assessment.simulate_borderline()
	toast(str(result.get("message", "")))


func language_demo_reset() -> void:
	language_assessment.reset_demo()
	toast("Đã đặt lại hồ sơ ngôn ngữ mẫu.")


func show_settings() -> void:
	var view := SettingsView.new()
	view.build(self)
	_swap(view, "detail")


func show_search(query: String = "") -> void:
	var view := DiscoverView.new()
	view.build(self, query)
	_swap(view, "detail")


func show_discover() -> void:
	show_search("")


func show_story(slug: String, edition_code: String = "vi") -> void:
	var comic_story: Dictionary = store.comic_by_slug(slug)
	if not comic_story.is_empty():
		show_comic_studio("reader", slug, 1)
		return
	var view := MStoryDetailView.new()
	view.build(self, slug, edition_code)
	_swap(view, "detail")


func show_reader(slug: String, chapter_index: Variant, settings_open: bool = false, edition_code: String = "vi") -> void:
	var comic_story: Dictionary = store.comic_by_slug(slug)
	if not comic_story.is_empty():
		_record_chapter_read(comic_story, int(chapter_index), "vi")
		show_comic_studio("reader", slug, int(chapter_index))
		return
	var view := ReaderView.new()
	var language_code := edition_code
	var story: Dictionary = store.story_by_slug(slug)
	var detail_engine := StoryDetailEngine.new()
	detail_engine.initialize(store, wallet_state, story_staking)
	var language_available := false
	for edition in detail_engine.editions_for_story(str(story.get("id", ""))):
		if str(edition.get("code", "")) == language_code:
			language_available = true
	if not language_available:
		language_code = "vi"
	_record_chapter_read(story, int(chapter_index), language_code)
	view.build(self, slug, int(chapter_index), settings_open, language_code)
	_swap(view, "detail")


func _record_chapter_read(story: Dictionary, chapter_index: int, edition_code: String) -> void:
	if story.is_empty():
		return
	var story_id := str(story.get("id", ""))
	var chapter: Dictionary = store.get_chapter(story_id, chapter_index)
	if chapter.is_empty():
		return
	if not bool(store.can_read(chapter).get("ok", false)):
		return
	read_stats.record_read(story_id, edition_code, str(chapter.get("id", "")), current_user_id)


func refresh_read_stats() -> void:
	if current_view != null and current_view.has_method("refresh_read_stats"):
		current_view.call("refresh_read_stats")
	if sim_drawer != null:
		sim_drawer.refresh()


func buy_pass_for(_p_slug: String) -> String:
	return "Tính năng này đã được gỡ khỏi ứng dụng. Mỗi chương được mở khoá riêng bằng INK."


func toggle_download_chapter(p_slug: String, p_index: Variant) -> String:
	var story: Dictionary = store.story_by_slug(p_slug)
	var chapter: Dictionary = store.get_chapter(str(story.get("id", "")), int(p_index))
	if chapter.is_empty():
		return "Không tìm thấy chương."
	var chapter_id := str(chapter.get("id", ""))
	if store.is_downloaded(chapter_id):
		store.remove_download(chapter_id)
		return "Đã xoá bản tải offline"
	store.download_chapter(chapter)
	return "Đã tải chương · đọc được khi không có mạng"


func back_to_tab() -> void:
	go_tab(active_tab)


func reset_demo() -> void:
	store.reset_all()
	read_stats.reset()
	library_segment = "reading"
	studio_section = "dashboard"
	show_explore()
	toast("Đã đặt lại dữ liệu mẫu")


func claim_rewards() -> void:
	var result: Dictionary = store.claim_reward()
	if not bool(result.get("ok", false)):
		toast(str(result.get("message", "Chưa có thưởng để chốt.")))
		return
	refresh_wallet()
	show_wallet_tab()
	toast("Đã chốt +%s XP vào hồ sơ đọc" % UiKit.token(float(result.get("xp", 0.0))))


func toast(text: String) -> void:
	if toast_layer == null:
		return
	for child in toast_layer.get_children():
		child.queue_free()
	var panel := UiKit.panel(UiKit.PINE, 999, Color(0, 0, 0, 0), 0, Vector4(18, 10, 18, 10))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	var bottom := 34.0
	if nav.visible:
		bottom = NAV_BOTTOM + NAV_H + 14.0
	panel.offset_left = -150.0
	panel.offset_right = 150.0
	panel.offset_top = -bottom - 44.0
	panel.offset_bottom = -bottom
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiKit.label(text, 11, UiKit.CREAM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.custom_minimum_size = Vector2(240, 24)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	toast_layer.add_child(panel)
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)
	tw.tween_interval(2.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	tw.tween_callback(panel.queue_free)


func open_sheet(title_text: String, height: float = 560.0) -> Dictionary:
	_close_sheets()
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_layer.add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.045, 0.03, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_sheets()
	)

	var panel := UiKit.panel(UiKit.SURFACE, 26, UiKit.LINE, 1, Vector4(18, 12, 18, 16))
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = -height + 30.0
	panel.offset_bottom = -10
	overlay.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var grabber_row := HBoxContainer.new()
	grabber_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var grabber := Panel.new()
	grabber.custom_minimum_size = Vector2(42, 4)
	grabber.add_theme_stylebox_override("panel", UiKit.box(UiKit.LINE_STRONG, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	grabber_row.add_child(grabber)
	col.add_child(grabber_row)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.wrap(title_text, 19, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var close := UiKit.ghost_button("Đóng", 11)
	close.pressed.connect(_close_sheets)
	head.add_child(close)
	col.add_child(head)
	col.add_child(UiKit.vline(1, UiKit.LINE))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.clip_contents = true
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	var footer := VBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_theme_constant_override("separation", 8)
	col.add_child(footer)

	panel.offset_top = -height
	panel.modulate.a = 0.0
	_fit_sheet.call_deferred(panel, scroll, body, dim, height)
	return {"overlay": overlay, "box": body, "panel": panel, "footer": footer}


func _fit_sheet(panel: Control, scroll: ScrollContainer, body: VBoxContainer, dim: ColorRect, max_height: float) -> void:
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	var screen_h := 800.0
	if panel.get_parent() is Control:
		screen_h = (panel.get_parent() as Control).size.y
	var limit := minf(max_height, maxf(320.0, screen_h - 44.0))
	var chrome := maxf(0.0, panel.size.y - scroll.size.y)
	var target := clampf(body.size.y + chrome + 14.0, 240.0, limit)
	panel.offset_top = -target + 30.0
	var tw := panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)
	tw.tween_property(panel, "offset_top", -target - 10.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var dim_tw := dim.create_tween()
	dim_tw.tween_property(dim, "color", Color(0.06, 0.045, 0.03, 0.56), 0.2)





func _close_sheets() -> void:
	if sheet_layer == null:
		return
	for child in sheet_layer.get_children():
		child.queue_free()
	if sim_drawer:
		sim_drawer.notify_closed()


func close_sheet() -> void:
	_close_sheets()


func set_sim_groups(owner: Node, groups: Array) -> void:
	_sim_owner = owner
	_sim_groups = groups
	if sim_drawer:
		sim_drawer.sync(owner, groups)


func refresh_sim_drawer() -> void:
	if sim_drawer:
		sim_drawer.refresh()


func _prune_sim() -> void:
	if sim_drawer == null:
		return
	if _sim_owner == null or not is_instance_valid(_sim_owner) or _sim_owner != current_view:
		_sim_owner = null
		_sim_groups = []
		sim_drawer.sync(null, [])


func open_rules_sheet(topic: String) -> void:
	UIRules.open(self, topic)


func open_wallet() -> void:
	go_tab("wallet")
	var sheet := open_sheet("Nạp INK & rút Pi về ví", 470.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Pi chỉ dùng ở cổng nạp, quy đổi và rút. Mọi giao dịch trong ứng dụng dùng INK.", 11, UiKit.MUTED))
	box.add_child(UiKit.label("%s INK khả dụng" % UiKit.token(wallet_state.available_leaf), 26, UiKit.INK, true))
	box.add_child(UiKit.label("Tỷ giá cố định: 1 Pi = 100 INK", 10, UiKit.OK))
	var deposit := UiKit.button("Nạp Pi → nhận INK", true, 12)
	deposit.pressed.connect(func() -> void:
		_close_sheets()
		open_wallet_deposit()
	)
	box.add_child(deposit)
	var withdraw_pi := UiKit.ghost_button("Rút Pi về ví của tôi", 11)
	withdraw_pi.pressed.connect(func() -> void:
		_close_sheets()
		open_wallet_pi_withdrawal()
	)
	box.add_child(withdraw_pi)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var go := UiKit.button("Mở Ví", false, 11)
	go.pressed.connect(func() -> void:
		_close_sheets()
		go_tab("wallet")
	)
	box.add_child(go)


class StatusIcons:
	extends Control
	var ink := Color("#1d1915")

	func _draw() -> void:
		for i in 4:
			var h := 3.0 + float(i) * 2.0
			draw_rect(Rect2(Vector2(float(i) * 4.0, 11.0 - h), Vector2(2.6, h)), ink)
		for i in 3:
			var radius := 10.0 - float(i) * 3.2
			draw_arc(Vector2(27, 10), radius, -2.42, -0.72, 14, ink, 1.3, true)
		draw_circle(Vector2(27, 10), 1.4, ink)
		var bat := Rect2(43, 2.5, 18, 10)
		draw_rect(bat, ink, false, 1.2)
		draw_rect(Rect2(58, 5.2, 2, 4.6), ink)
		draw_rect(Rect2(45, 4.5, 11, 6), ink)


class CornerMask:
	extends Control
	var radius := 39.0
	var color := Color("#0e0c0a")

	func _draw() -> void:
		var r := radius
		var w := size.x
		var h := size.y
		draw_colored_polygon(_corner(Vector2(r, r), PI * 1.5, PI, Vector2(0, 0)), color)
		draw_colored_polygon(_corner(Vector2(w - r, r), 0.0, -PI * 0.5, Vector2(w, 0)), color)
		draw_colored_polygon(_corner(Vector2(w - r, h - r), PI * 0.5, 0.0, Vector2(w, h)), color)
		draw_colored_polygon(_corner(Vector2(r, h - r), PI, PI * 0.5, Vector2(0, h)), color)

	func _corner(center: Vector2, from_angle: float, to_angle: float, corner: Vector2) -> PackedVector2Array:
		var pts := PackedVector2Array([corner])
		var steps := 14
		for i in steps + 1:
			var a := lerpf(from_angle, to_angle, float(i) / float(steps))
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		return pts


## Dọn trạng thái của các lần kiểm thử trước để bài smoke chạy lại được:
# hoàn cọc còn treo, trả các hồ sơ mẫu EN về "Chờ tác giả", gỡ hợp đồng,
# dự án và bản dịch phát sinh từ chính bài kiểm thử.
func _debug_recruitment_reset() -> void:
	var targets: Dictionary = {}
	for application in store.translator_hiring_applications():
		var app_id := str(application.get("id", ""))
		var is_demo_en: bool = app_id in ["hire_demo_en_01", "hire_demo_en_02"]
		var is_test := str(application.get("pen_name", "")).begins_with("Kiểm thử")
		if not is_demo_en and not is_test:
			continue
		targets[app_id] = true
		if wallet_state.translator_application_stakes.has(app_id):
			wallet_state.refund_translator_application(app_id, "withdraw")
	var kept: Array = []
	for application in store.translator_hiring_applications():
		var app_id := str(application.get("id", ""))
		if not targets.has(app_id):
			kept.append(application)
			continue
		if not bool(application.get("demo", false)):
			var removed_post_id := str(application.get("post_id", ""))
			for post in store.translator.get("hiring_posts", []):
				if str(post.get("id", "")) == removed_post_id:
					post["applicants"] = maxi(0, int(post.get("applicants", 0)) - 1)
					break
			continue
		application["status"] = "Chờ tác giả xem hồ sơ"
		application["stake_locked"] = true
		for key in ["decision_note", "waitlist_until", "waitlist_reason", "expired_at", "refund_ink", "deposit_refunded", "preserved_report", "selected_from_waitlist", "waitlist_selected_at"]:
			application.erase(key)
		kept.append(application)
	store.translator["hiring_applications"] = kept
	var flow_state: Dictionary = store.translator.get("recruitment_flow", {})
	var sessions: Dictionary = flow_state.get("sessions", {})
	for app_id in targets.keys():
		if not sessions.has(app_id):
			continue
		if not str(app_id).begins_with("hire_demo_en_"):
			sessions.erase(app_id)
			continue
		var session: Dictionary = sessions[app_id]
		session["status"] = RecruitmentFlow.TYPES.SESSION_WAITING_AUTHOR
		for key in ["contract_id", "contract_status", "revenue_lock_until", "waitlist_until", "waitlisted_at", "waitlist_reason", "waitlist_deposit_ink", "expired_at", "expired_refunded", "refund_ink", "decision_note", "decided_at", "payout_pending", "preserved_report", "selected_from_waitlist", "waitlist_selected_at", "waitlist_released", "deposit_committed"]:
			session.erase(key)
	flow_state["sessions"] = sessions
	var quality_cases: Dictionary = flow_state.get("quality_cases", {})
	for case_id in quality_cases.keys():
		var case_row: Dictionary = quality_cases[case_id]
		if targets.has(str(case_row.get("application_id", ""))):
			quality_cases.erase(case_id)
	flow_state["quality_cases"] = quality_cases
	var kept_quality_results: Array = []
	for result in flow_state.get("quality_results", []):
		var contract_key := str(result.get("contract_id", "")).trim_prefix("contract_")
		if targets.has(contract_key):
			continue
		kept_quality_results.append(result)
	flow_state["quality_results"] = kept_quality_results
	store.translator["recruitment_flow"] = flow_state
	var contracts: Array = []
	for contract in store.translator.get("translator_contracts", []):
		if targets.has(str(contract.get("application_id", ""))):
			continue
		contracts.append(contract)
	store.translator["translator_contracts"] = contracts
	var profile: Dictionary = store.translator.get("profile", {})
	profile["has_translator_badge"] = not contracts.is_empty()
	store.translator["profile"] = profile
	var projects: Array = []
	for project in store.translator.get("projects", []):
		if targets.has(str(project.get("application_id", ""))):
			continue
		projects.append(project)
	store.translator["projects"] = projects
	var store_translations: Array = []
	for translation in store.translator.get("author_translations", []):
		if targets.has(str(translation.get("application_id", ""))):
			continue
		store_translations.append(translation)
	store.translator["author_translations"] = store_translations
	var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
	for author_key in hubs.keys():
		var hub: Dictionary = hubs[author_key]
		var translations: Array = []
		for translation in hub.get("translations", []):
			var linked := str(translation.get("application_id", ""))
			if linked.begins_with("store_") and targets.has(linked.trim_prefix("store_")):
				continue
			translations.append(translation)
		hub["translations"] = translations
		hubs[author_key] = hub
	store.translator["author_translation_hubs"] = hubs
	store._save()


func _debug_submit_test_application(post: Dictionary, pen_name: String) -> Dictionary:
	var draft: Dictionary = TranslatorApplicationState.new_draft(post)
	draft["pen_name"] = pen_name
	draft["step"] = 2
	draft["sample_translation"] = "Ngọn hải đăng đứng im lìm trên mỏm đá, ánh sáng vàng quét qua mặt biển đen như một lưỡi dao chậm rãi. Gió thổi từ phía đông mang theo mùi muối, mùi rêu và cả tiếng sóng vỡ vào chân đá. Người gác đèn ngồi bên cửa sổ, tay ôm chiếc cốc sứ đã sứt miệng, mắt nhìn về phía đường chân trời không một bóng thuyền. Ông nhớ lại đêm ba mươi năm trước, khi con tàu cuối cùng rời bến mà không ai kịp báo cho ông biết. Từ đó, ông ở lại đây, giữ ngọn đèn như giữ một lời hứa chưa thành. Mỗi tối, ông lau kính, thay dầu, rồi ngồi đợi. Không ai biết ông đợi điều gì, kể cả chính ông. Biển vẫn thế, vẫn rì rào như một người bạn già không bao giờ mỏi miệng. Và ngọn đèn vẫn sáng, kiên nhẫn như chính ông. Ông kể rằng mỗi con tàu đi ngang đều mang theo một câu chuyện chưa kể, và ông là người duy nhất còn nhớ tên của những con tàu ấy. Đêm xuống, ngọn đèn lại quay, chậm rãi và đều đặn, như một nhịp thở không bao giờ ngừng."
	draft["acknowledgements"] = [true, true, true]
	return store.translator_submit_hiring_application(str(post.get("id", "")), str(draft.get("experience", "")), str(draft.get("weekly_chapters", "")), "Hồ sơ kiểm thử tự động.", draft)


## Tạo hồ sơ đã chốt phiên đánh giá cho bài smoke. Dùng cho hồ sơ thuộc tác
# phẩm của chính tài khoản, nơi cổng chống tự dịch chặn nộp bài thật.
func _debug_seed_marketplace_application(post: Dictionary, pen_name: String) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var application_id := "hire_smoke_%d_%d" % [now, randi() % 1000]
	var sample_translation := "Người gác đèn ngồi bên cửa sổ, tay ôm chiếc cốc sứ đã sứt miệng và nhìn ra đường chân trời không một bóng thuyền. Ông nhớ đêm ba mươi năm trước, khi con tàu cuối cùng rời bến mà không ai kịp báo. Từ đó ông ở lại, giữ ngọn đèn như giữ một lời hứa chưa thành, mỗi tối lau kính, thay dầu rồi ngồi đợi. Biển vẫn rì rào như một người bạn già không bao giờ mỏi miệng, và ngọn đèn vẫn sáng, kiên nhẫn như chính ông."
	var application := {
		"id": application_id,
		"post_id": str(post.get("id", "")),
		"story_id": str(post.get("story_id", "")),
		"story_title": str(post.get("story_title", "")),
		"author": str(post.get("author", "")),
		"author_id": str(post.get("author_id", "")),
		"lang": str(post.get("code", "en")),
		"lang_name": str(post.get("name", "")),
		"source_language": MarketplaceEngine.job_source(post),
		"target_language": MarketplaceEngine.job_target(post),
		"pair_key": MarketplaceEngine.job_pair_key(post),
		"deposit_ink": MarketplaceEngine.STAKE_INK,
		"deposit_refunded": false,
		"pen_name": pen_name,
		"status": RecruitmentFlow.TYPES.SESSION_WAITING_AUTHOR,
		"stake_locked": true,
		"submitted_at": now - 6 * 86400,
		"application_profile": {"pen_name": pen_name, "translator_percent": 30.0, "sample_translation": sample_translation},
		"demo": false
	}
	var applications: Array = store.translator_hiring_applications()
	applications.push_front(application)
	store.translator["hiring_applications"] = applications
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	var sessions: Dictionary = state.get("sessions", {})
	var votes: Array = []
	var reviewer_ids: Array = []
	for index in range(4):
		var reviewer_id := "smoke_native_%02d_%d" % [index, now]
		reviewer_ids.append(reviewer_id)
		votes.append({
			"reviewer_id": reviewer_id, "fidelity": 5.0, "naturalness": 4.0,
			"voice": 4.0, "no_machine": 5.0, "decision": "Đạt",
			"comment": "Bản dịch đối chiếu sát nghĩa, giữ đúng giọng kể và cách xưng hô; nhận xét ẩn danh tổng hợp cho tác giả.",
			"cooperated": true, "authenticated": true, "trust_score": 90,
			"careless_flags": 0, "submitted_at": now - 5 * 86400
		})
	var report: Dictionary = ReviewSettlementEngine.settle(votes, reviewer_ids, MarketplaceEngine.STAKE_INK)
	var language := MarketplaceEngine.job_target(post)
	sessions[application_id] = {
		"id": "recruit_smoke_%d" % now,
		"application_id": application_id,
		"job_id": str(post.get("id", "")),
		"target_language": language,
		"language_name": RecruitmentFlowTypes.language_name(language),
		"genre": str(post.get("genre", "Văn học")),
		"sample_source": str(post.get("sample_source", "")),
		"sample_translation": sample_translation,
		"started_at": now - 6 * 86400,
		"expires_at": now - 3 * 86400,
		"status": RecruitmentFlow.TYPES.SESSION_WAITING_AUTHOR,
		"base_pool_leaf": MarketplaceEngine.STAKE_INK,
		"review_assignments": [],
		"invite_cohort_size": reviewer_ids.size(),
		"staked_reviewer_ids": reviewer_ids,
		"votes": votes,
		"report": report,
		"settled_at": int(report.get("settled_at", now)),
		"demo": false
	}
	state["sessions"] = sessions
	store.translator["recruitment_flow"] = state
	store._save()
	return application


func debug_recruitment_smoke() -> Dictionary:
	var report := {"checks": {}}
	var checks: Dictionary = report["checks"]
	_debug_recruitment_reset()
	AuthorTranslationState.ensure(store, str(store.creator_author))
	var cert_en_before := translator_cert.status("en-vi")
	var cert_ko_before := translator_cert.status("ko-vi")
	var test_wallet := wallet_state.clone_for_test()
	store.set_account_role("reader")
	checks["demo_author_badge_active"] = store.has_author_badge_flag()
	checks["demo_author_moderation_locked"] = not str(store.reviewer_conflict_reason()).is_empty()
	var own_post: Dictionary = {}
	var ko_post: Dictionary = {}
	for item in store.translator_hiring_posts():
		if str(item.get("id", "")) == "authorjob_s1_en":
			own_post = item
		elif str(item.get("id", "")) == "authorjob_s1_ko":
			ko_post = item
	var post: Dictionary = {}
	var other_post: Dictionary = {}
	for item in store.translator_hiring_posts():
		if str(item.get("status", "")) != "Đang mở" or store.translator_is_own_story(item):
			continue
		var target := MarketplaceEngine.job_target(item)
		if post.is_empty() and target == "en":
			post = item
		elif other_post.is_empty() and target not in ["en", "ko"]:
			other_post = item
	if ko_post.is_empty():
		for item in store.translator_hiring_posts():
			if str(item.get("status", "")) == "Đang mở" and MarketplaceEngine.job_target(item) == "ko":
				ko_post = item
				break
	checks["post_found"] = not post.is_empty()
	checks["ko_post_found"] = not ko_post.is_empty()
	checks["own_post_found"] = not own_post.is_empty()
	report["post_id"] = str(post.get("id", ""))
	report["ko_post_id"] = str(ko_post.get("id", ""))
	if post.is_empty() or ko_post.is_empty() or own_post.is_empty():
		report["error"] = "post_missing"
		_debug_restore_cert_statuses(cert_en_before, cert_ko_before)
		_merge_smoke_checks(report, checks)
		print("SMOKE_REPORT " + JSON.stringify(report))
		return report

	translator_cert.set_status("en-vi", TranslatorCertTypes.STATUS_ACTIVE, "Kiểm thử tự động")
	translator_cert.set_status("ko-vi", TranslatorCertTypes.STATUS_ACTIVE, "Kiểm thử tự động")
	store.bind_translator_cert(translator_cert)
	var active_pairs: Array = translator_cert.active_pairs()
	checks["cert_filter_matches"] = MarketplaceEngine.job_matches_cert(post, active_pairs)
	checks["cert_filter_blocks_other"] = not other_post.is_empty() and not MarketplaceEngine.job_matches_cert(other_post, active_pairs)
	checks["job_pair_is_bilingual"] = MarketplaceEngine.job_pair_key(post) == MarketplaceEngine.pair_key("vi", "en")
	checks["job_author_is_other"] = not store.translator_is_own_story(post)
	checks["own_story_detected"] = store.translator_is_own_story(own_post)
	store.set_account_role("author")
	checks["author_role_blocks_review"] = not str(store.reviewer_conflict_reason()).is_empty()
	store.set_demo_author_badge(false)
	checks["reader_role_can_review"] = str(store.reviewer_conflict_reason()).is_empty()
	store.set_demo_author_badge(true)
	var reviewer_state: Dictionary = store.translator.get("reviewer", {})
	var had_demo_en: bool = "en" in reviewer_state.get("demo_verified_languages", [])
	if not had_demo_en:
		RecruitmentFlow.set_demo_verification(store, "en", true)
	checks["native_review_cert_matches"] = store.translator_can_review_lang("en")
	checks["native_review_cert_blocks_other"] = not store.translator_can_review_lang("ja")
	if not had_demo_en:
		RecruitmentFlow.set_demo_verification(store, "en", false)
	var guarded: Dictionary = store.translator_submit_hiring_application(str(other_post.get("id", "")), "1–3 năm", "2 chương/tuần", "Hồ sơ kiểm thử tự động.", {})
	checks["cert_guard_blocks_submit"] = not bool(guarded.get("ok", true)) and str(guarded.get("code", "")) == "cert_mismatch"
	checks["deposit_rule_ok"] = bool(MarketplaceEngine.validate_deposit(post, active_pairs, test_wallet.available_leaf, false, store.translator_viewer_identity()).get("ok", false))
	var self_gate: Dictionary = MarketplaceEngine.validate_deposit(own_post, active_pairs, test_wallet.available_leaf, false, store.translator_viewer_identity())
	checks["self_translation_blocked"] = not bool(self_gate.get("ok", true)) and str(self_gate.get("code", "")) == "self_translation"
	var wallet_before_self: float = test_wallet.available_leaf
	var stakes_before_self: int = test_wallet.translator_application_stakes.size()
	var self_submit: Dictionary = _debug_submit_test_application(own_post, "Kiểm thử tự dịch")
	checks["self_translation_store_blocked"] = not bool(self_submit.get("ok", true)) and str(self_submit.get("code", "")) == "self_translation"
	checks["self_translation_message_exact"] = str(self_submit.get("message", "")) == MarketplaceEngine.SELF_TRANSLATION_MESSAGE
	checks["self_translation_no_wallet_change"] = is_equal_approx(test_wallet.available_leaf, wallet_before_self) and test_wallet.translator_application_stakes.size() == stakes_before_self
	checks["self_translation_no_application"] = not store.translator_hiring_applications().any(func(row: Dictionary) -> bool: return str(row.get("post_id", "")) == str(own_post.get("id", "")) and str(row.get("pen_name", "")) == "Kiểm thử tự dịch")

	var before := test_wallet.available_leaf
	var submitted: Dictionary = _debug_submit_test_application(post, "Kiểm thử tự động A")
	checks["submit_ok"] = bool(submitted.get("ok", false))
	report["submit_message"] = str(submitted.get("message", ""))
	if not bool(submitted.get("ok", false)):
		_debug_restore_cert_statuses(cert_en_before, cert_ko_before)
		_merge_smoke_checks(report, checks)
		print("SMOKE_REPORT " + JSON.stringify(report))
		return report
	var application: Dictionary = submitted.get("application", {})
	var application_id := str(application.get("id", ""))
	var story_title := str(post.get("story_title", ""))
	checks["cross_author_application_ok"] = str(application.get("author", "")) != str(store.creator_author) and str(application.get("post_id", "")) == str(post.get("id", ""))
	checks["stake_ok"] = bool(test_wallet.stake_translator_application(application_id, story_title).get("ok", false))
	store.translator_mark_hiring_application_staked(application_id)
	checks["escrow_200"] = is_equal_approx(float(test_wallet.translator_application_stakes.get(application_id, -1.0)), 200.0)
	checks["available_minus_200"] = is_equal_approx(test_wallet.available_leaf, before - 200.0)
	var started: Dictionary = RecruitmentFlow.start_session(store, test_wallet, application_id)
	checks["session_ok"] = bool(started.get("ok", false))
	var session: Dictionary = started.get("session", {})
	var session_id := str(session.get("id", ""))
	checks["reviewing_status_exact"] = MarketplaceEngine.status_headline(str(RecruitmentFlow.session_for_application(store, application_id).get("status", ""))) == "Đang đánh giá"

	var closed: Dictionary = RecruitmentFlow.simulate_end(store, test_wallet, session_id)
	checks["review_closed"] = bool(closed.get("ok", false))
	var closed_report: Dictionary = RecruitmentFlow.session_for_application(store, application_id).get("report", {})
	checks["four_criteria_report"] = closed_report.has("fidelity_median") and closed_report.has("naturalness_median") and closed_report.has("voice_median") and closed_report.has("no_machine_median")
	checks["escrow_kept_until_decision"] = is_equal_approx(float(test_wallet.translator_application_stakes.get(application_id, -1.0)), 200.0)

	var waitlist_peer_id := "hire_demo_en_02"
	var peer_before := test_wallet.available_leaf
	var peer_stake: Dictionary = test_wallet.stake_translator_application(waitlist_peer_id, str(own_post.get("story_title", "Người Giữ Đèn Biển")))
	checks["peer_stake_ok"] = bool(peer_stake.get("ok", false))
	var preview: Dictionary = RecruitmentFlow.accept_preview(store, str(store.creator_author), "hire_demo_en_01")
	var preview_lines: Array = preview.get("consequences", {}).get("lines", [])
	var preview_text := " ".join(PackedStringArray(preview_lines))
	checks["accept_preview_warns"] = bool(preview.get("ok", false)) and preview_lines.size() >= 5
	checks["accept_preview_mentions_rules"] = preview_text.contains("200 INK") and preview_text.contains("30 ngày") and preview_text.contains("90 ngày")
	var accepted: Dictionary = RecruitmentFlow.author_decision(store, str(store.creator_author), "hire_demo_en_01", true, "Kiểm thử: chấp nhận 1 dịch giả cho ngôn ngữ EN.", test_wallet)
	checks["accept_single_translator_ok"] = bool(accepted.get("ok", false))
	report["accept_message"] = str(accepted.get("message", ""))
	var waitlisted_status := str(RecruitmentFlow.session_for_application(store, waitlist_peer_id).get("status", ""))
	checks["waitlisted"] = waitlisted_status == RecruitmentFlow.TYPES.SESSION_WAITLISTED
	var waitlist_session: Dictionary = RecruitmentFlow.session_for_application(store, waitlist_peer_id)
	checks["waitlist_label_exact"] = MarketplaceEngine.status_headline(waitlisted_status, RecruitmentFlow.waitlist_days_left(waitlist_session)) == "Trong hàng chờ · còn 30 ngày"
	checks["waitlist_escrow_200"] = is_equal_approx(float(test_wallet.translator_application_stakes.get(waitlist_peer_id, -1.0)), 200.0)
	checks["contract_badge_active"] = store.has_translator_contract()
	checks["translator_conflict_lock"] = not str(store.reviewer_conflict_reason()).is_empty()
	var active_contract: Dictionary = {}
	for contract in store.translator_contracts():
		if str(contract.get("application_id", "")) == "hire_demo_en_01":
			active_contract = contract
			break
	checks["contract_revenue_lock_90d"] = int(active_contract.get("revenue_lock_days", 0)) == 90 and int(active_contract.get("revenue_lock_until", 0)) > int(Time.get_unix_time_from_system())
	checks["contract_locks_rights"] = active_contract.get("locked_rights", []).has("moderation_vote") and active_contract.get("locked_rights", []).has("self_stake")
	checks["self_stake_blocked"] = not bool(story_staking.can_stake_story("s1").get("ok", true))
	checks["vault_self_stake_blocked"] = not bool(wallet_vault.stake(10.0, "Người Giữ Đèn Biển").get("ok", true))
	var duplicate: Dictionary = RecruitmentFlow.author_decision(store, str(store.creator_author), waitlist_peer_id, true, "Kiểm thử: chấp nhận trùng ngôn ngữ.", test_wallet)
	checks["second_accept_blocked"] = not bool(duplicate.get("ok", true))
	report["second_accept_message"] = str(duplicate.get("message", ""))

	RecruitmentFlow.expire_waitlists_now(store)
	RecruitmentFlow.process_waitlist(store, test_wallet)
	var expired_status := str(RecruitmentFlow.session_for_application(store, waitlist_peer_id).get("status", ""))
	checks["expired"] = expired_status == RecruitmentFlow.TYPES.SESSION_EXPIRED
	checks["expired_label_exact"] = MarketplaceEngine.status_headline(expired_status, 0, true) == "Hết 30 ngày · đã hoàn 200 INK"
	checks["refunded_exactly"] = is_equal_approx(test_wallet.available_leaf, peer_before)
	var waitlist_refund_visible := false
	for entry in test_wallet.ledger:
		if str(entry.get("application_id", "")) == waitlist_peer_id and str(entry.get("status", "")).contains("Hết 30 ngày") and str(entry.get("status", "")).contains("hoàn"):
			waitlist_refund_visible = true
	checks["waitlist_refund_ledger_visible"] = waitlist_refund_visible
	report["wallet_net_delta"] = snappedf(test_wallet.available_leaf - before, 0.01)

	if not ko_post.is_empty():
		var before_selected := test_wallet.available_leaf
		var supply_before_accept := 0.0
		var supply_after_accept := 0.0
		var ko_author := str(ko_post.get("author", store.creator_author))
		var seeded_b: Dictionary = _debug_seed_marketplace_application(ko_post, "Kiểm thử tự động B")
		var app_b := str(seeded_b.get("id", ""))
		var selected_ok := not app_b.is_empty()
		if selected_ok:
			selected_ok = bool(test_wallet.stake_translator_application(app_b, str(ko_post.get("story_title", ""))).get("ok", false))
			store.translator_mark_hiring_application_staked(app_b)
			supply_before_accept = _smoke_supply(test_wallet, store)
			var accept_b: Dictionary = RecruitmentFlow.author_decision(store, ko_author, app_b, true, "Kiểm thử: chấp nhận hồ sơ thật.", test_wallet)
			selected_ok = selected_ok and bool(accept_b.get("ok", false))
			supply_after_accept = _smoke_supply(test_wallet, store)
		checks["selected_deposit_forfeited"] = selected_ok and is_equal_approx(test_wallet.available_leaf, before_selected - 200.0)
		checks["selected_no_escrow_left"] = selected_ok and not test_wallet.translator_application_stakes.has(app_b)
		checks["economy_conserved_on_accept"] = selected_ok and is_equal_approx(supply_after_accept, supply_before_accept)
		checks["no_recruitment_pool_left"] = selected_ok and is_equal_approx(test_wallet.recruitment_pool_locked_leaf, 0.0)
		var consumed := false
		for entry in test_wallet.ledger:
			if str(entry.get("application_id", "")) == app_b and str(entry.get("status", "")).contains("không hoàn lại"):
				consumed = true
		checks["ledger_marks_forfeit"] = consumed

		if selected_ok:
			var quality_story_id := str(ko_post.get("story_id", ""))
			var quality_story: Dictionary = store.story_by_id(quality_story_id)
			var translator_name := "Kiểm thử tự động B"
			var test_vault := wallet_vault.clone_for_test()
			test_vault.wallet = test_wallet
			test_vault.now_override = 0
			test_wallet.wallet_vault = test_vault
			var translation_count_before: int = test_vault.translation.size()
			var available_before_lock := test_wallet.available_leaf
			var earnings_before := int(store.translator.get("earnings", {}).get("available", 0))
			checks["revenue_contract_detected"] = test_wallet.should_lock_translation_revenue(quality_story, translator_name)
			var split := {"author_pct": 60.0, "translator_pct": 30.0, "platform_pct": 10.0, "translator": translator_name}
			test_wallet._credit_chapter_revenue(quality_story, 100.0, split, "Chương 3 · Bản dịch kiểm thử")
			var locked_entry: Dictionary = {}
			for entry in test_vault.translation:
				if str(entry.get("status", "")) == WalletVaultTypes.TX_LOCKED and str(entry.get("translator", "")) == translator_name:
					locked_entry = entry
					break
			checks["translation_revenue_locked"] = not locked_entry.is_empty() and is_equal_approx(float(locked_entry.get("amount_ink", 0.0)), 30.0)
			checks["translation_earnings_not_credited"] = int(store.translator.get("earnings", {}).get("available", 0)) == earnings_before
			checks["translation_available_unchanged"] = is_equal_approx(test_wallet.available_leaf, available_before_lock)
			var tip_result := test_wallet.tip_content(quality_story, "translator", translator_name, 5.0)
			checks["direct_tip_immediate"] = bool(tip_result.get("ok", false)) and test_vault.translation.size() == translation_count_before + 1
			var early_release := test_vault.release_translation(str(locked_entry.get("id", "")))
			checks["revenue_lock_blocks_early_release"] = not bool(early_release.get("ok", true))
			var available_before_release := test_wallet.available_leaf
			test_vault.now_override = int(test_vault.now()) + 91 * 86400
			checks["translation_remaining_zero_after_90d"] = int(test_vault.translation_remaining(locked_entry)) == 0
			var released := test_vault.release_translation(str(locked_entry.get("id", "")))
			checks["translation_released_after_90d"] = bool(released.get("ok", false)) and is_equal_approx(test_wallet.available_leaf, available_before_release + 30.0)
			checks["translation_release_ledger"] = test_vault.ledger.any(func(row: Dictionary) -> bool: return str(row.get("type", "")) == WalletVaultTypes.TYPE_TRANSLATION_RELEASE and is_equal_approx(float(row.get("change", 0.0)), 30.0))
			test_wallet.wallet_vault = wallet_vault

			var wallet_before_quality := test_wallet.available_leaf
			var q1: Dictionary = RecruitmentFlow.report_translation_quality(store, quality_story_id, "ko", 3, "Bản dịch sai xưng hô và sắc thái ở đoạn đối thoại chính.", "Kiểm thử độc giả")
			checks["quality_report_ok"] = bool(q1.get("ok", false)) and is_equal_approx(float(q1.get("case", {}).get("chapter_refund_ink", -1.0)), 0.0)
			var case1 := str(q1.get("case", {}).get("id", ""))
			checks["quality_case_visible_to_author"] = RecruitmentFlow.author_quality_cases(store, ko_author).any(func(row: Dictionary) -> bool: return str(row.get("id", "")) == case1)
			var retained: Dictionary = RecruitmentFlow.author_quality_decision(store, ko_author, case1, false, "Giữ hợp đồng nhưng cảnh cáo lỗi xưng hô.")
			checks["quality_retain_ok"] = bool(retained.get("ok", false)) and int(retained.get("contract", {}).get("warning_count", 0)) == 1
			checks["quality_retain_no_refund"] = is_equal_approx(float(retained.get("case", {}).get("chapter_refund_ink", -1.0)), 0.0) and is_equal_approx(test_wallet.available_leaf, wallet_before_quality)
			var q2: Dictionary = RecruitmentFlow.report_translation_quality(store, quality_story_id, "ko", 4, "Bản dịch dịch máy thô, sai nghĩa nhiều câu quan trọng.", "Kiểm thử độc giả")
			var case2 := str(q2.get("case", {}).get("id", ""))
			var terminated: Dictionary = RecruitmentFlow.author_quality_decision(store, ko_author, case2, true, "Chấm dứt hợp đồng do vi phạm chất lượng bản dịch.")
			checks["quality_terminate_ok"] = bool(terminated.get("ok", false)) and str(terminated.get("contract", {}).get("status", "")) == "TERMINATED_QUALITY_BREACH"
			checks["quality_terminate_no_refund"] = is_equal_approx(float(terminated.get("case", {}).get("chapter_refund_ink", -1.0)), 0.0) and is_equal_approx(test_wallet.available_leaf, wallet_before_quality)
			checks["quality_result_recorded"] = RecruitmentFlow.quality_results_for_translator(store).any(func(row: Dictionary) -> bool: return str(row.get("case_id", "")) == case2 and bool(row.get("terminated", false)) and is_equal_approx(float(row.get("chapter_refund_ink", -1.0)), 0.0))

		var unit_wallet := test_wallet.clone_for_test()
		unit_wallet.available_leaf = 1000.0
		unit_wallet.locked_leaf = 0.0
		unit_wallet.review_locked_leaf = 0.0
		unit_wallet.translator_application_locked_leaf = 0.0
		unit_wallet.recruitment_pool_locked_leaf = 0.0
		unit_wallet.translator_application_stakes = {}
		unit_wallet.recruitment_pool_stakes = {}
		unit_wallet.recruitment_review_stakes = {}
		unit_wallet.ledger = []
		unit_wallet.stake_recruitment_review("unit_session", "native_current")
		unit_wallet.stake_translator_application("unit_app", "Kiểm thử bảo toàn")
		unit_wallet.commit_translator_application_to_review_pool("unit_app", "unit_session")
		var unit_before_reward := unit_wallet.available_leaf + unit_wallet.locked_leaf
		unit_wallet.settle_recruitment_review("unit_session", "native_current", true, 40.0, "Đạt chuẩn")
		var unit_after_reward := unit_wallet.available_leaf + unit_wallet.locked_leaf
		checks["review_reward_funded_by_pool"] = is_equal_approx(unit_after_reward, unit_before_reward) and is_equal_approx(unit_wallet.recruitment_pool_remaining("unit_session"), 160.0)
		var unit_remainder := unit_wallet.settle_recruitment_pool_base("unit_session")
		checks["pool_remainder_only_returned"] = is_equal_approx(unit_remainder, 160.0) and is_equal_approx(unit_wallet.available_leaf + unit_wallet.locked_leaf, unit_after_reward - 160.0)

	_debug_recruitment_reset()
	_debug_restore_cert_statuses(cert_en_before, cert_ko_before)
	_merge_smoke_checks(report, checks)
	print("SMOKE_REPORT " + JSON.stringify(report))
	return report


func _debug_restore_cert_statuses(cert_en_before: String, cert_ko_before: String) -> void:
	if translator_cert.status("en-vi") != cert_en_before:
		translator_cert.set_status("en-vi", cert_en_before, "Hoàn tác kiểm thử tự động")
	if translator_cert.status("ko-vi") != cert_ko_before:
		translator_cert.set_status("ko-vi", cert_ko_before, "Hoàn tác kiểm thử tự động")


## Đưa từng kết quả kiểm tra lên khóa cấp cao nhất để bộ chạy kiểm thử
# đọc được assertion theo tên, đồng thời giữ nhóm "checks" đầy đủ.
func _merge_smoke_checks(report: Dictionary, checks: Dictionary) -> void:
	for key in checks.keys():
		report[str(key)] = bool(checks[key])
	report["passed"] = checks.values().all(func(value) -> bool: return bool(value))
	report["failed"] = checks.keys().filter(func(key) -> bool: return not bool(checks[key]))


## Tổng INK của hệ thống trong bài kiểm thử: ví + số dư người chấm bên ngoài + quỹ dự phòng.
# Dùng để chứng minh một lần chấp nhận không làm tăng tổng cung.
func _smoke_supply(wallet: WalletState, source_store: NetStore) -> float:
	var flow := RecruitmentFlow.ensure(source_store)
	var external := 0.0
	for value in flow.get("reviewer_balances", {}).values():
		external += float(value)
	return snappedf(wallet.available_leaf + wallet.locked_leaf + external + float(flow.get("treasury_leaf", 0.0)), 0.01)
