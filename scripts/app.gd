extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")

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
var wallet_state := WalletState.new()
var wallet_vault := WalletVaultState.new()
var story_staking := StoryStakingEngine.new()
var report_center := ReportCenterState.new()
var moderator_rank := ModeratorRankState.new()
var language_assessment := AssessmentState.new()
var translator_cert := TranslatorCertState.new()
var moderator_cert := ModeratorCertState.new()
var author_publish: AuthorPublishState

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
var library_segment := "all"
var studio_section := "dashboard"
var current_mode := "tab"
var tab_items := {}
var current_user_id := "reader_demo"


func _ready() -> void:
	wallet_state.initialize(store)
	wallet_vault.initialize(wallet_state, store)
	story_staking.initialize(store, wallet_state)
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
	moderator_cert.initialize(current_user_id)
	report_center.set_moderator_cert(moderator_cert)
	author_publish = AuthorPublishState.new(wallet_state, store, report_center)
	author_publish.ensure_demo()
	author_publish.process_refunds()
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
			return "mở Sáng tác & Creator Studio, khoá kiểm duyệt và dịch thuật"
		"translator":
			return "mở Trung tâm Dịch giả, khoá Sáng tác và kiểm duyệt"
		_:
			return "mở kiểm duyệt & thẩm định ngôn ngữ, khoá Sáng tác và dịch thuật"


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
			report_center.set_current_user(user_id)
			moderator_rank.set_user(user_id)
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
	author_publish.ensure_demo()
	author_publish.process_refunds()
	var view := MStudioView.new()
	view.build(self)
	_swap(view, "tab", "studio")


func show_translator_center(p_section: String = "overview", project_id: String = "") -> void:
	var view := MTranslatorView.new()
	view.build(self, p_section, project_id)
	_swap(view, "detail")


func process_review_runtime() -> bool:
	var changed := false
	if not RecruitmentFlow.process_due_sessions(store, wallet_state).is_empty():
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
	var view := MStoryDetailView.new()
	view.build(self, slug, edition_code)
	_swap(view, "detail")


func show_reader(slug: String, chapter_index: Variant, settings_open: bool = false, edition_code: String = "vi") -> void:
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
	view.build(self, slug, int(chapter_index), settings_open, language_code)
	_swap(view, "detail")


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
	var sheet := open_sheet("Nạp Pi đổi thành INK", 470.0)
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
	var convert := UiKit.ghost_button("Quy đổi INK → Pi", 11)
	convert.pressed.connect(func() -> void:
		_close_sheets()
		open_wallet_convert()
	)
	box.add_child(convert)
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
