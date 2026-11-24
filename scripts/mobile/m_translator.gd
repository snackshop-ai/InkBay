class_name MTranslatorView
extends Control

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
const REVIEWER_TARGET := 20
const SEGMENTS := [
	["overview", "Tuyển dụng"],
	["applications", "Đơn ứng tuyển"],
	["workspace", "Không gian"],
	["earnings", "Thu nhập"]
]

var app: Control
var store: NetStore
var section := "overview"
var current_project := ""
var current_review := ""
var review_center_mode := false
var content_host: Control
var seg_buttons := {}

var review_scores := {"natural": 4, "voice": 4, "glossary": 4}
var review_comment: TextEdit
var comment_count: Label
var star_buttons: Array = []
var score_labels := {}
var review_result := {}
var recruitment_countdown_labels: Array = []
var native_language := "en"
var native_country := "US"
var native_answers: Array = [-1, -1, -1]

var portal_query := ""
var portal_language := ""
var portal_format := ""
var hiring_rows_box: VBoxContainer
var portal_search_edit: LineEdit
var portal_status_holder: VBoxContainer

var editor_draft: TextEdit
var editor_count: Label
var editor_mode := "prose"
var bubble_editors: Array = []
var application_box: VBoxContainer
var application_footer: VBoxContainer
var application_post: Dictionary = {}
var application_draft: Dictionary = {}
var application_errors: Dictionary = {}
var application_step := 0
var application_sheet_open := false
var application_submitting := false
var application_submit_button: Button
const ApplicationState = preload("res://scripts/translator_application_state.gd")
const ApplicationSamples = preload("res://scripts/translator_samples.gd")
const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")
const RecruitmentTypes = preload("res://scripts/recruitment_flow_types.gd")
const Marketplace = preload("res://scripts/translator_marketplace_engine.gd")
const Portal = preload("res://scripts/translator_portal_engine.gd")
const CertBank = preload("res://scripts/cert_question_bank.gd")
const CertTypes = preload("res://scripts/translator_cert_types.gd")


func build(p_app: Control, p_section: String = "overview", p_project: String = "", p_review_center: bool = false) -> void:
	app = p_app
	store = app.store
	review_center_mode = p_review_center
	section = "review" if review_center_mode else (p_section if p_section in ["overview", "applications", "workspace", "earnings"] else "overview")
	current_project = p_project
	native_country = str(store.translator_reviewer_status(native_language).get("native_country", "US"))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 18)
	head_wrap.add_theme_constant_override("margin_right", 18)
	head_wrap.add_theme_constant_override("margin_top", 2)
	head_wrap.add_theme_constant_override("margin_bottom", 6)
	head_wrap.add_child(_header())
	root.add_child(head_wrap)

	if not review_center_mode:
		var seg_wrap := MarginContainer.new()
		seg_wrap.add_theme_constant_override("margin_left", 18)
		seg_wrap.add_theme_constant_override("margin_right", 0)
		seg_wrap.add_theme_constant_override("margin_bottom", 6)
		seg_wrap.add_child(_segments())
		root.add_child(seg_wrap)

	content_host = Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content_host)
	app.process_review_runtime()
	_render()
	var review_timer := Timer.new()
	review_timer.wait_time = 30.0
	review_timer.autostart = true
	review_timer.timeout.connect(_on_review_runtime_tick)
	add_child(review_timer)


func _on_review_runtime_tick() -> void:
	var changed: bool = app.process_review_runtime()
	_update_recruitment_countdowns()
	if section == "review" and changed:
		_render()


func _header() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(func() -> void: app.back_to_tab())
	stack.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Trung tâm Đánh giá" if review_center_mode else "Trung tâm Dịch giả", 25, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	if _role_allowed():
		row.add_child(MobileUi.role_badge("reader" if review_center_mode else "translator", 6))
	else:
		row.add_child(UiKit.badge("VAI " + store.role_badge_label(), UiKit.MUTED, UiKit.PAPER_DEEP))
	stack.add_child(row)

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 7)
	meta.add_child(UiKit.tracked("XÁC THỰC & ĐÁNH GIÁ CHÉO" if review_center_mode else "CƠ HỘI TUYỂN DỤNG · HỒ SƠ ỨNG TUYỂN", 7, UiKit.ACCENT, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(fill)
	meta.add_child(UiKit.label("Uy tín %d · %d truyện" % [int(store.translator_profile().get("reputation", 0)), int(store.translator_profile().get("completed", 0))], 8, UiKit.MUTED))
	stack.add_child(meta)
	if not review_center_mode:
		portal_status_holder = VBoxContainer.new()
		portal_status_holder.add_theme_constant_override("separation", 0)
		stack.add_child(portal_status_holder)
		_refresh_portal_status_card()
	return stack


func _refresh_portal_status_card() -> void:
	if not is_instance_valid(portal_status_holder):
		return
	for child in portal_status_holder.get_children():
		portal_status_holder.remove_child(child)
		child.queue_free()
	portal_status_holder.add_child(_portal_status_card())


func _portal_status_card() -> Control:
	var cert := Portal.cert_status(app.translator_cert.active_pairs())
	var totals: Dictionary = app.wallet_vault.totals()
	var wallet := Portal.wallet_rows(totals)
	var card := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var title := UiKit.label("Chứng chỉ Dịch giả", 9, UiKit.MUTED, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if bool(cert.get("active", false)):
		top.add_child(UiKit.badge(str(cert.get("label", "ACTIVE")), UiKit.OK, UiKit.OK_SOFT))
	else:
		top.add_child(UiKit.badge(str(cert.get("label", "Chưa có chứng chỉ dịch giả")), UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(top)
	var pairs_text := str(cert.get("pairs_text", ""))
	if not pairs_text.is_empty():
		box.add_child(UiKit.label(pairs_text, 8, UiKit.ACCENT))
	else:
		var go := UiKit.ghost_button("Thi Chứng chỉ Dịch giả →", 9)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: app.open_translator_cert())
		box.add_child(go)
	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 10)
	money_row.add_child(_wallet_cell("INK khả dụng", str(wallet.get("available_text", "")), UiKit.OK))
	money_row.add_child(_wallet_cell("INK đang bị khóa · không thể rút", str(wallet.get("locked_text", "")), UiKit.WARN_INK))
	box.add_child(money_row)
	box.add_child(UiKit.wrap("Tỷ giá cố định 100 INK = 1 Pi. Cọc ứng tuyển 200 INK nằm trong INK đang bị khóa cho tới khi được nhận hoặc hết 30 ngày.", 7, UiKit.MUTED))
	return card


func _wallet_cell(title: String, value: String, color: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	var caption := UiKit.tracked(title.to_upper(), 6, UiKit.MUTED, 1)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(caption)
	var amount := UiKit.label(value, 9, color, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	amount.custom_minimum_size = Vector2(0, 0)
	col.add_child(amount)
	return col


func _segments() -> Control:
	var strip := MobileUi.strip(36, 5)
	var box: HBoxContainer = strip["box"]
	for seg in SEGMENTS:
		var key := str(seg[0])
		if not _role_allowed() and key in ["workspace", "earnings"]:
			continue
		var label_text := str(seg[1])
		var chip := Button.new()
		chip.text = label_text
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 32)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", 9)
		_style_seg(chip, key == section)
		var target := key
		chip.pressed.connect(func() -> void: _select(target))
		box.add_child(chip)
		seg_buttons[key] = chip
	return strip["scroll"]


func _style_seg(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else UiKit.SURFACE, 999, UiKit.ACCENT if active else UiKit.LINE_STRONG, 1, Vector4(10, 5, 10, 5)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_2, 999, UiKit.ACCENT_DARK if active else UiKit.INK_2, 1, Vector4(10, 5, 10, 5)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 999, UiKit.ACCENT_DARK, 1, Vector4(10, 5, 10, 5)))
	chip.add_theme_color_override("font_color", Color("#fff8f2") if active else UiKit.INK_2)
	chip.add_theme_color_override("font_hover_color", Color("#fff8f2") if active else UiKit.INK)
	chip.add_theme_color_override("font_pressed_color", Color("#fff8f2"))


func _set_seg_active(key: String) -> void:
	for seg_key in seg_buttons.keys():
		_style_seg(seg_buttons[seg_key], str(seg_key) == key)


func _select(key: String) -> void:
	section = key
	current_project = ""
	current_review = ""
	_set_seg_active(key)
	_render()


## Các thao tác kiểm thử gom vào SimDrawer, không còn nút demo rải trong thẻ.
func _sim_groups() -> Array:
	var groups: Array = []
	if review_center_mode and not _role_allowed():
		return groups
	var reviewer: Dictionary = store.translator.get("reviewer", {})
	var status: Dictionary = store.translator_reviewer_status(native_language)
	var assessment: Dictionary = status.get("assessment", {})
	var verified: bool = native_language in status.get("verified", [])
	var demo_codes: Array = reviewer.get("demo_verified_languages", [])
	var verify_items: Array = []
	if native_language in demo_codes:
		verify_items.append({"label": "Tắt xác thực mô phỏng", "run": Callable(self, "_sim_demo_verified").bind(false)})
	elif not verified:
		verify_items.append({"label": "Bật xác thực mô phỏng", "run": Callable(self, "_sim_demo_verified").bind(true)})
	if str(assessment.get("status", "")) == "pending":
		verify_items.append({"label": "Chốt đánh giá chéo", "run": Callable(self, "_sim_peer_review")})
	if not verify_items.is_empty():
		groups.append({
			"title": "Xác thực ngôn ngữ bản địa",
			"tag": RecruitmentTypes.language_name(native_language),
			"note": "Mô phỏng cho ngôn ngữ đang chọn. Kết quả xác thực thật không bị ghi đè; mọi phiên vẫn ẩn danh hai chiều.",
			"items": verify_items
		})
	var tasks: Array = RecruitmentFlow.reviewer_tasks(store, native_language)
	var task_items: Array = []
	for entry in tasks:
		var task: Dictionary = entry
		var label_text := "Chốt phiên · %s" % str(task.get("language_name", "bản ngữ"))
		task_items.append({"label": label_text, "run": Callable(self, "_sim_close_session").bind(str(task.get("session_id", "")))})
	if not task_items.is_empty():
		groups.append({
			"title": "Phiên đánh giá mù 72 giờ",
			"tag": "%d phiên" % tasks.size(),
			"note": "Chốt phiên để kiểm tra cọc 1 INK và quỹ thù lao đúng 200 INK từ cọc ứng viên được chọn; quỹ chỉ được chia khi tác giả chấp nhận ứng viên.",
			"items": task_items
		})
	var market_items: Array = []
	for pair in ["en-vi", "zh-vi", "ja-vi", "ko-vi"]:
		var has_cert: bool = app.translator_cert.can_apply(pair)
		var pair_label := TranslatorCertTypes.pair_short(pair)
		market_items.append({
			"label": "Gỡ chứng chỉ mẫu %s" % pair_label if has_cert else "Cấp chứng chỉ mẫu %s" % pair_label,
			"run": Callable(self, "_sim_toggle_cert").bind(pair)
		})
	var waitlisted := 0
	for application in store.translator_hiring_applications():
		if bool(application.get("demo", false)):
			continue
		var track: Dictionary = RecruitmentFlow.session_for_application(store, str(application.get("id", "")))
		var track_status := str(track.get("status", ""))
		if track_status == RecruitmentTypes.SESSION_REVIEWING:
			market_items.append({
				"label": "Chốt phiên đánh giá · %s" % str(application.get("story_title", "")),
				"run": Callable(self, "_sim_close_session").bind(str(track.get("id", "")))
			})
		elif track_status == RecruitmentTypes.SESSION_WAITLISTED:
			waitlisted += 1
	if waitlisted > 0:
		market_items.append({"label": "Tua 30 ngày · hoàn cọc %d hồ sơ" % waitlisted, "run": Callable(self, "_sim_expire_waitlist")})
	groups.append({
		"title": "Trung tâm Dịch giả · cọc 200 INK",
		"tag": "Bộ lọc & hàng chờ",
		"note": "Bật/tắt từng chứng chỉ EN/TRUNG/NHẬT/HÀN–VIỆT để thấy danh sách đơn tự lọc lại; tua 30 ngày để kiểm tra hoàn đủ 200 INK về ví.",
		"items": market_items
	})
	var identity_items: Array = []
	var badge_on: bool = store.has_author_badge_flag()
	identity_items.append({
		"label": "Tắt huy hiệu Tác giả (mô phỏng)" if badge_on else "Bật huy hiệu Tác giả (mô phỏng)",
		"run": Callable(self, "_sim_set_author_badge").bind(not badge_on)
	})
	var own_post_id := ""
	for post in store.translator_hiring_posts():
		if str(post.get("status", "")) == "Đang mở" and store.translator_is_own_story(post):
			own_post_id = str(post.get("id", ""))
			break
	if not own_post_id.is_empty():
		identity_items.append({"label": "Thử ứng tuyển truyện của chính mình", "run": Callable(self, "_sim_attempt_self_translation").bind(own_post_id)})
	var apply_post_id := ""
	for post in store.translator_hiring_posts():
		if str(post.get("status", "")) != "Đang mở" or store.translator_is_own_story(post):
			continue
		if not _can_apply_post(post) or _has_active_hiring_application(str(post.get("id", ""))):
			continue
		apply_post_id = str(post.get("id", ""))
		break
	if not apply_post_id.is_empty():
		identity_items.append({"label": "Ứng tuyển truyện tác giả khác · cọc 200 INK", "run": Callable(self, "_sim_apply_other_story").bind(apply_post_id)})
	if not identity_items.is_empty():
		groups.append({
			"title": "Tác giả ↔ Dịch giả",
			"tag": "Chống tự dịch",
			"note": "Tác giả có chứng chỉ ACTIVE vẫn nhận dịch truyện của tác giả khác, nhưng đơn thuộc chính tác phẩm của mình bị chặn tuyệt đối: không gửi bài, không khóa 200 INK. Tắt huy hiệu Tác giả để đối chiếu lại quyền kiểm duyệt.",
			"items": identity_items
		})
	var author_items: Array = []
	for candidate in RecruitmentFlow.author_candidates(store, str(store.creator_author)):
		if str(candidate.get("status", "")) != RecruitmentTypes.SESSION_WAITING_AUTHOR:
			continue
		author_items.append({
			"label": "Chấp nhận · %s (%s)" % [str(candidate.get("pen_name", "Ứng viên")), RecruitmentTypes.language_name(str(candidate.get("target_language", "")))],
			"run": Callable(self, "_sim_author_accept").bind(str(candidate.get("id", "")))
		})
	if not author_items.is_empty():
		groups.append({
			"title": "Duyệt ứng viên (vai tác giả)",
			"tag": "%d hồ sơ chờ" % author_items.size(),
			"note": "Chấp nhận 1 ứng viên/ngôn ngữ: người được chọn mất 200 INK, các hồ sơ còn lại vào hàng chờ 30 ngày.",
			"items": author_items
		})
	var contract_items: Array = []
	for contract in store.translator_contracts():
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		contract_items.append({
			"label": "Gửi báo cáo chất lượng · %s" % str(contract.get("story_title", "")),
			"run": Callable(self, "_sim_quality_report").bind(str(contract.get("id", "")))
		})
	for quality_case in RecruitmentFlow.author_quality_cases(store, str(store.creator_author)):
		var case_id := str(quality_case.get("id", ""))
		contract_items.append({
			"label": "Tác giả chấm dứt · %s" % str(quality_case.get("translator", "dịch giả")),
			"run": Callable(self, "_sim_quality_decision").bind(case_id, true)
		})
		contract_items.append({
			"label": "Tác giả giữ + cảnh cáo · %s" % str(quality_case.get("translator", "dịch giả")),
			"run": Callable(self, "_sim_quality_decision").bind(case_id, false)
		})
	var has_locked_translation := false
	for entry in app.wallet_vault.translation:
		if str(entry.get("status", "")) == WalletVaultTypes.TX_LOCKED:
			has_locked_translation = true
			break
	if has_locked_translation:
		contract_items.append({"label": "Tua 90 ngày · mở khóa doanh thu dịch", "run": Callable(self, "_sim_release_translation_lock")})
	if not contract_items.is_empty():
		groups.append({
			"title": "Hợp đồng & chất lượng bản dịch",
			"tag": "Khóa 90 ngày",
			"note": "Gửi báo cáo như độc giả rồi để tác giả chấm dứt hoặc giữ kèm cảnh cáo. Cả hai nhánh không hoàn tiền mở chương; tua 90 ngày để kiểm tra mở khóa doanh thu.",
			"items": contract_items
		})
	var appeal_items: Array = []
	for raw in RecruitmentFlow.translator_quality_cases(store):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("status", "")) != RecruitmentTypes.QUALITY_RETAINED:
			continue
		var appeal_state := Portal.appeal_state(case_data)
		var title := str(case_data.get("story_title", "Bản dịch"))
		var case_id := str(case_data.get("id", ""))
		if appeal_state.is_empty():
			appeal_items.append({
				"label": "Khiếu nại 100 INK · %s" % title,
				"run": Callable(self, "_sim_file_appeal").bind(case_id)
			})
		elif appeal_state == "open":
			appeal_items.append({
				"label": "Hội đồng thắng · hoàn 100 INK · %s" % title,
				"run": Callable(self, "_sim_resolve_appeal").bind(case_id, true)
			})
			appeal_items.append({
				"label": "Hội đồng thua · giữ cảnh báo · %s" % title,
				"run": Callable(self, "_sim_resolve_appeal").bind(case_id, false)
			})
	if not appeal_items.is_empty():
		groups.append({
			"title": "Chất lượng & khiếu nại 100 INK",
			"tag": "Hội đồng bản ngữ",
			"note": "Khiếu nại giữ đúng 100 INK từ INK khả dụng. Hội đồng độc giả bản ngữ không mang huy hiệu Tác giả/Dịch giả xét trong 72 giờ: thắng hoàn đủ 100 INK và gỡ cảnh báo; thua giữ cảnh báo và tịch thu 100 INK. Không hoàn tiền mở chương, không in INK.",
			"items": appeal_items
		})
	return groups


func _sim_toggle_cert(pair: String) -> void:
	var active: bool = app.translator_cert.can_apply(pair)
	var next := TranslatorCertTypes.STATUS_NONE if active else TranslatorCertTypes.STATUS_ACTIVE
	app.translator_cert.set_status(pair, next, "Mô phỏng bộ lọc chứng chỉ")
	app.toast("Đã %s chứng chỉ %s cho bộ lọc Trung tâm Dịch giả." % ["gỡ" if active else "cấp", TranslatorCertTypes.pair_short(pair)])
	_render()


func _sim_set_author_badge(enabled: bool) -> void:
	if enabled:
		store.set_demo_author_badge(true)
		app.apply_account_role("author")
	else:
		app.apply_account_role("reader")
		store.set_demo_author_badge(false)
	app.refresh_wallet()
	app.toast("Đã %s huy hiệu Tác giả. %s" % [
		"bật" if enabled else "tắt",
		"Quyền kiểm duyệt bị khóa để chống xung đột lợi ích." if enabled else "Tài khoản Độc giả thuần túy có lại quyền kiểm duyệt."
	])
	_render()


func _sim_attempt_self_translation(post_id: String) -> void:
	var post: Dictionary = _hiring_post_by_id(post_id)
	if post.is_empty():
		app.toast("Không tìm thấy đơn tuyển của chính bạn.")
		return
	var wallet_before: float = app.wallet_state.available_leaf
	var stakes_before: int = app.wallet_state.translator_application_stakes.size()
	var gate: Dictionary = Marketplace.validate_deposit(post, app.translator_cert.active_pairs(), wallet_before, false, store.translator_viewer_identity())
	if bool(gate.get("ok", false)):
		app.toast("Cổng kiểm tra tự dịch không chặn đơn %s — cần rà lại." % post_id)
		return
	var submit: Dictionary = store.translator_submit_hiring_application(post_id, "1–3 năm", "2 chương/tuần", "Mô phỏng thử tự dịch.", TranslatorApplicationState.new_draft(post))
	var unchanged: bool = is_equal_approx(app.wallet_state.available_leaf, wallet_before) and app.wallet_state.translator_application_stakes.size() == stakes_before
	app.toast("%s %s" % [str(submit.get("message", gate.get("message", "Đã chặn tự dịch."))), "Ví giữ nguyên %.0f INK." % app.wallet_state.available_leaf if unchanged else "Cảnh báo: ví đã thay đổi."])
	_render()


func _sim_apply_other_story(post_id: String) -> void:
	var post: Dictionary = _hiring_post_by_id(post_id)
	if post.is_empty():
		app.toast("Không tìm thấy đơn tuyển phù hợp.")
		return
	if store.translator_is_own_story(post):
		app.toast(Marketplace.SELF_TRANSLATION_MESSAGE)
		return
	if app.wallet_state.available_leaf < RecruitmentTypes.CANDIDATE_STAKE_INK:
		app.toast("Số dư khả dụng chưa đủ 200 INK để đặt cọc ứng tuyển.")
		return
	var submitted: Dictionary = app._debug_submit_test_application(post, "Kiểm thử mô phỏng")
	if not bool(submitted.get("ok", false)):
		app.toast(str(submitted.get("message", "Không thể nộp hồ sơ.")))
		_render()
		return
	var application: Dictionary = submitted.get("application", {})
	var application_id := str(application.get("id", ""))
	var stake: Dictionary = app.wallet_state.stake_translator_application(application_id, str(post.get("story_title", "")))
	if not bool(stake.get("ok", false)):
		store.translator_remove_unstaked_hiring_application(application_id)
		app.toast(str(stake.get("message", "Không thể khóa cọc 200 INK.")))
		_render()
		return
	store.translator_mark_hiring_application_staked(application_id)
	var review: Dictionary = RecruitmentFlow.start_session(store, app.wallet_state, application_id)
	if not bool(review.get("ok", false)):
		app.wallet_state.refund_translator_application(application_id)
		store.translator_cancel_hiring_application(application_id)
		app.toast(str(review.get("message", "Không thể mở phiên đánh giá 3 ngày.")))
		_render()
		return
	app.refresh_wallet()
	app.toast("Đã ứng tuyển %s · giữ 200 INK trong ESCROW và chuyển bài tới Trung tâm Đánh giá." % str(post.get("story_title", "")))
	_render()


func _sim_expire_waitlist() -> void:
	var touched := RecruitmentFlow.expire_waitlists_now(store)
	app.process_review_runtime()
	app.toast("Đã tua 30 ngày cho %d hồ sơ đang trong hàng chờ." % touched)
	_render()


func _sim_author_accept(application_id: String) -> void:
	var result: Dictionary = RecruitmentFlow.author_decision(store, str(store.creator_author), application_id, true, "Chấp nhận từ mô phỏng Trung tâm Dịch giả.", app.wallet_state)
	app.toast(str(result.get("message", "Không thể chấp nhận hồ sơ.")))
	_render()


func _sim_quality_report(contract_id: String) -> void:
	var contract: Dictionary = {}
	for item in store.translator_contracts():
		if str(item.get("id", "")) == contract_id:
			contract = item
			break
	if contract.is_empty():
		app.toast("Không tìm thấy hợp đồng để gửi báo cáo chất lượng.")
		return
	var result: Dictionary = RecruitmentFlow.report_translation_quality(
		store, str(contract.get("story_id", "")), str(contract.get("language", "")), 1,
		"Độc giả phát hiện sai nghĩa và cách xưng hô chưa đúng ở chương mở khóa.", "Độc giả mô phỏng"
	)
	app.toast(str(result.get("message", "Không thể gửi báo cáo chất lượng.")))
	_render()


func _sim_quality_decision(case_id: String, terminate: bool) -> void:
	var note := "Chấm dứt do sai nghĩa nhiều đoạn và xưng hô sai." if terminate else "Giữ hợp đồng nhưng cảnh cáo và yêu cầu sửa chương."
	var result: Dictionary = RecruitmentFlow.author_quality_decision(store, str(store.creator_author), case_id, terminate, note)
	app.toast(str(result.get("message", "Không thể cập nhật báo cáo chất lượng.")))
	_render()


func _sim_release_translation_lock() -> void:
	var result: Dictionary = app.wallet_vault.advance_days(90)
	app.toast(str(result.get("message", "Không thể tua thời gian khóa doanh thu.")))
	app.refresh_wallet()
	_render()


func _sim_file_appeal(case_id: String) -> void:
	var result: Dictionary = RecruitmentFlow.file_translator_appeal(
		store, app.wallet_state, case_id,
		"Đề nghị hội đồng đối chiếu lại đoạn thoại và cách xưng hô với nguyên tác."
	)
	app.refresh_wallet()
	app.toast(str(result.get("message", "Không gửi được khiếu nại.")))
	_render()


func _sim_resolve_appeal(case_id: String, won: bool) -> void:
	var result: Dictionary = RecruitmentFlow.resolve_translator_appeal(store, app.wallet_state, case_id, won)
	app.refresh_wallet()
	app.toast(str(result.get("message", "Không thể cập nhật kết luận khiếu nại.")))
	_render()


func _sim_demo_verified(value: bool) -> void:
	var result: Dictionary = RecruitmentFlow.set_demo_verification(store, native_language, value)
	app.toast(str(result.get("message", "Đã cập nhật.")))
	_render()


func _sim_peer_review() -> void:
	var result: Dictionary = store.translator_simulate_native_peer_review(native_language, native_country)
	app.toast(str(result.get("message", "Đánh giá chéo chưa hoàn tất.")))
	_render()


func _sim_close_session(session_id: String) -> void:
	var result: Dictionary = RecruitmentFlow.simulate_end(store, app.wallet_state, session_id)
	app.toast(str(result.get("message", "Không thể chốt phiên.")))
	_render()


func _render() -> void:
	if content_host == null:
		return
	if not _role_allowed() and (review_center_mode or section in ["workspace", "earnings"]):
		app.set_sim_groups(self, [])
		for child in content_host.get_children():
			child.queue_free()
		content_host.add_child(_role_gate_page())
		return
	app.set_sim_groups(self, _sim_groups())
	_refresh_portal_status_card()
	if not review_center_mode and section == "review":
		section = "overview"
	recruitment_countdown_labels = []
	for child in content_host.get_children():
		child.queue_free()
	if section == "workspace" and not current_project.is_empty():
		content_host.add_child(_editor_page())
		return
	if section == "review" and not current_review.is_empty():
		content_host.add_child(_native_review_detail())
		return
	var page := MobileUi.page(18, 4, 30)
	var scroll: ScrollContainer = page["scroll"]
	content_host.add_child(scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	match section:
		"applications":
			_applications(col)
		"review":
			_review_center(col)
		"workspace":
			_workspace(col)
		"earnings":
			_earnings(col)
		_:
			_overview(col)


func _role_allowed() -> bool:
	return store.review_center_allowed() if review_center_mode else store.translator_center_allowed()


func _role_gate_page() -> Control:
	var page := MobileUi.page(18, 4, 30)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title_text := "Cần huy hiệu Độc giả thuần túy" if review_center_mode else "Cần Chứng chỉ Dịch giả ACTIVE"
	var title := UiKit.label(title_text, 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(MobileUi.role_badge(store.account_role(), 6))
	box.add_child(head)
	if review_center_mode:
		var conflict := str(store.reviewer_conflict_reason())
		box.add_child(UiKit.wrap("Bạn đang ở vai %s. Kiểm duyệt và thẩm định chéo chỉ mở cho tài khoản không mang huy hiệu Tác giả hoặc Dịch giả (điều kiện !hasAuthorBadge && !hasTranslatorBadge)." % store.role_name(), 9, UiKit.INK_2))
		if not conflict.is_empty():
			box.add_child(UiKit.wrap(conflict, 9, UiKit.WARN_INK))
	else:
		box.add_child(UiKit.wrap("Bạn đang ở vai %s. Trung tâm Dịch giả mở theo Chứng chỉ Dịch giả ACTIVE cho đúng cặp ngôn ngữ; tác giả cũng có thể nhận dịch truyện của tác giả khác, nhưng tuyệt đối không được tự dịch truyện của chính mình." % store.role_name(), 9, UiKit.INK_2))
	var unlocks: Array = store.role_unlocks("reader" if review_center_mode else "translator")
	for entry in unlocks:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiKit.label("✓", 9, UiKit.OK, true))
		line.add_child(UiKit.wrap(str(entry), 9, UiKit.INK_2))
		box.add_child(line)
	var btn := UiKit.button("Bật vai Độc giả (mô phỏng)" if review_center_mode else "Thi Chứng chỉ Dịch giả", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void:
		if review_center_mode:
			app.apply_account_role("reader")
			app.show_review_center()
		else:
			app.open_translator_cert()
	)
	box.add_child(btn)
	col.add_child(card)
	col.add_child(UiKit.wrap("Thi chứng chỉ miễn phí; huy hiệu Dịch giả chỉ bật khi có chứng chỉ ACTIVE và được tác giả chấp nhận hợp đồng.", 8, UiKit.MUTED))
	return page["scroll"]


func _overview(col: VBoxContainer) -> void:
	col.add_child(_hiring_intro())
	col.add_child(_hiring_posts())
	if not _role_allowed():
		return
	col.add_child(_head_row("Truyện đang dịch", "Không gian", func() -> void: _select("workspace")))
	for project in store.translator_projects():
		col.add_child(_project_mini(project))
	col.add_child(_head_row("Thu nhập bản dịch", "Chi tiết", func() -> void: _select("earnings")))
	col.add_child(_earn_mini())
	col.add_child(_head_row("Phân cấp dịch giả", "", Callable()))
	col.add_child(_tier_ladder())
	col.add_child(UiKit.wrap("Bản dịch thử ẩn danh với tác giả. Hội đồng bản ngữ chấm đủ 4 tiêu chí (sát nghĩa, tự nhiên, xưng hô/sắc thái, không dịch máy), tác giả quyết định cuối cùng. Mọi khoản chia ghi nhận theo phiên bản ngôn ngữ.", 8, UiKit.MUTED))


func _hiring_intro() -> Control:
	var card := UiKit.panel(UiKit.PINE, 17, Color("#536b5c"), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("CƠ HỘI HỢP TÁC", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label("Tìm truyện đang tuyển dịch giả", 15, UiKit.CREAM, true))
	box.add_child(UiKit.wrap("Chỉ mở đơn khớp chứng chỉ ngôn ngữ ACTIVE của bạn. Khi nộp hồ sơ, 200 INK được giữ trong ESCROW; chỉ hồ sơ được tác giả chấp nhận mới dùng khoản này, hồ sơ còn lại vào hàng chờ 30 ngày và được hoàn đủ.", 8, Color(0.96, 0.92, 0.84, 0.74)))
	return card


func _hiring_posts() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.add_child(_cert_filter_header())
	box.add_child(_portal_filters())
	box.add_child(_head_row("Tin tuyển dụng đang mở · NOVEL & COMIC", "", Callable()))
	hiring_rows_box = VBoxContainer.new()
	hiring_rows_box.add_theme_constant_override("separation", 8)
	box.add_child(hiring_rows_box)
	_refresh_hiring_rows()
	return box


func _portal_filters() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("TÌM & LỌC TIN TUYỂN DỤNG", 7, UiKit.ACCENT, 1))
	var search := LineEdit.new()
	search.placeholder_text = "Tìm tên truyện, tác giả, thể loại…"
	search.text = portal_query
	search.custom_minimum_size = Vector2(0, 34)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", 10)
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.text_changed.connect(func(text: String) -> void:
		portal_query = text
		_refresh_hiring_rows()
	)
	portal_search_edit = search
	box.add_child(search)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var languages: Array = [
		["", "Tất cả ngôn ngữ"], ["en", "Tiếng Anh"], ["ja", "Tiếng Nhật"],
		["ko", "Tiếng Hàn"], ["zh", "Tiếng Trung"], ["fr", "Tiếng Pháp"],
		["es", "Tiếng Tây Ban Nha"], ["th", "Tiếng Thái"], ["vi", "Tiếng Việt"]
	]
	var lang := OptionButton.new()
	lang.custom_minimum_size = Vector2(176, 32)
	lang.add_theme_font_override("font", UiKit.ui_font())
	lang.add_theme_font_size_override("font_size", 9)
	var selected_index := 0
	for index in range(languages.size()):
		lang.add_item(str(languages[index][1]))
		if str(languages[index][0]) == portal_language:
			selected_index = index
	lang.select(selected_index)
	lang.item_selected.connect(func(index: int) -> void:
		portal_language = str(languages[index][0])
		_refresh_hiring_rows()
	)
	row.add_child(lang)
	var format_chips: Array = []
	for pair in [["", "Tất cả"], [Portal.FORMAT_NOVEL, "Truyện chữ"], [Portal.FORMAT_COMIC, "Truyện tranh"]]:
		var key := str(pair[0])
		var chip := Button.new()
		chip.text = str(pair[1])
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 32)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", 9)
		chip.set_meta("fmt", key)
		_style_format_chip(chip, portal_format == key)
		chip.pressed.connect(func() -> void:
			portal_format = key
			for item in format_chips:
				var other: Button = item
				_style_format_chip(other, str(other.get_meta("fmt", "")) == portal_format)
			_refresh_hiring_rows()
		)
		format_chips.append(chip)
		row.add_child(chip)
	box.add_child(row)
	box.add_child(UiKit.wrap("Lọc theo ngôn ngữ bản dịch cần tuyển và định dạng. 200 INK chỉ bị khóa khi hồ sơ hợp lệ được gửi đi; không có INK thưởng ảo.", 8, UiKit.MUTED))
	return card


func _style_format_chip(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else UiKit.PAPER_2, 999, UiKit.ACCENT if active else UiKit.LINE, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_DEEP, 999, UiKit.ACCENT_DARK if active else UiKit.INK_2, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 999, UiKit.ACCENT_DARK, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_color_override("font_color", Color("#fff8f2") if active else UiKit.INK_2)
	chip.add_theme_color_override("font_hover_color", Color("#fff8f2") if active else UiKit.INK)
	chip.add_theme_color_override("font_pressed_color", Color("#fff8f2"))


func _portal_rows() -> Array:
	var rows: Array = []
	var cert_pairs: Array = app.translator_cert.active_pairs()
	for post in store.translator_hiring_posts():
		if str(post.get("status", "")) != "Đang mở":
			continue
		var story: Dictionary = store.story_by_id(str(post.get("story_id", "")))
		var language := Marketplace.job_target(post)
		rows.append({
			"kind": "novel",
			"post": post,
			"id": str(post.get("id", "")),
			"title": str(post.get("story_title", "Truyện đang tuyển")),
			"author": str(post.get("author", story.get("author", "Tác giả InkBay"))),
			"format": Portal.FORMAT_NOVEL,
			"origin": Portal.origin_label(store, story),
			"original_language": Portal.original_language_code(story),
			"original_language_label": Portal.original_language_label(story),
			"language": language,
			"language_name": RecruitmentTypes.language_name(language),
			"genre": Portal.genre_label(story, post),
			"test_requirement": Portal.test_requirement(Portal.FORMAT_NOVEL),
			"deposit_ink": Portal.DEPOSIT_INK,
			"waitlist_days": Portal.WAITLIST_DAYS,
			"self_owned": store.translator_is_own_story(post),
			"cert_ok": Marketplace.job_matches_cert(post, cert_pairs),
			"exam_open": CertBank.is_open(CertTypes.pair_code(language)),
			"applied": _has_active_hiring_application(str(post.get("id", ""))),
			"accepted": false
		})
	if app.comic_state != null:
		for post in app.comic_state.posts():
			var story_id := str(post.get("story_id", ""))
			var comic_data: Dictionary = app.comic_state.comic(story_id)
			var language := str(post.get("target_language", "en"))
			var post_id := str(post.get("id", ""))
			rows.append({
				"kind": "comic",
				"post": post,
				"id": post_id,
				"title": str(post.get("story_title", "Truyện tranh đang tuyển")),
				"author": str(post.get("author", comic_data.get("author", "Tác giả InkBay"))),
				"format": Portal.FORMAT_COMIC,
				"origin": Portal.origin_label(store, comic_data),
				"original_language": Portal.original_language_code(comic_data),
				"original_language_label": Portal.original_language_label(comic_data),
				"language": language,
				"language_name": RecruitmentTypes.language_name(language),
				"genre": Portal.genre_label(comic_data, post),
				"test_requirement": Portal.test_requirement(Portal.FORMAT_COMIC),
				"deposit_ink": Portal.DEPOSIT_INK,
				"waitlist_days": Portal.WAITLIST_DAYS,
				"self_owned": store.translator_is_own_story(post),
				"cert_ok": Marketplace.job_matches_cert(post, cert_pairs),
				"exam_open": CertBank.is_open(CertTypes.pair_code(language)),
				"applied": app.comic_state.has_my_pending(post_id),
				"accepted": not app.comic_state.accepted_name(story_id, language).is_empty()
			})
	return rows


func _refresh_hiring_rows() -> void:
	if not is_instance_valid(hiring_rows_box):
		return
	for child in hiring_rows_box.get_children():
		hiring_rows_box.remove_child(child)
		child.queue_free()
	var rows: Array = Portal.filter_rows(_portal_rows(), portal_query, portal_language, portal_format)
	var open_rows: Array = []
	var blocked_rows: Array = []
	for row in rows:
		if bool(row.get("self_owned", false)) or not bool(row.get("cert_ok", true)) or bool(row.get("accepted", false)):
			blocked_rows.append(row)
		else:
			open_rows.append(row)
	for row in open_rows:
		hiring_rows_box.add_child(_portal_row_card(row))
	if open_rows.is_empty():
		var body := "Không có tin tuyển nào khớp từ khóa, ngôn ngữ và định dạng đang lọc." if not rows.is_empty() else "Hiện chưa có tin tuyển dịch giả mới."
		hiring_rows_box.add_child(_note_card("Chưa có tin phù hợp", body))
	if not blocked_rows.is_empty():
		hiring_rows_box.add_child(UiKit.tracked("%d TIN ĐANG KHÓA THEO CHỨNG CHỈ HOẶC CHỦ TRUYỆN" % blocked_rows.size(), 7, UiKit.MUTED, 1))
		for row in blocked_rows:
			hiring_rows_box.add_child(_portal_row_card(row))


func _portal_row_card(row: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var line1 := HBoxContainer.new()
	line1.add_theme_constant_override("separation", 5)
	line1.add_child(UiKit.badge(str(row.get("format", Portal.FORMAT_NOVEL)), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	line1.add_child(UiKit.badge(str(row.get("origin", "Tự sáng tác")), UiKit.MUTED, UiKit.PAPER_DEEP))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line1.add_child(fill)
	line1.add_child(UiKit.badge("→ %s" % str(row.get("language_name", "")), UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(line1)
	var title := UiKit.label(str(row.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	box.add_child(title)
	box.add_child(UiKit.wrap("Tác giả %s · %s" % [str(row.get("author", "Tác giả InkBay")), str(row.get("genre", ""))], 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Gốc %s → cần %s · Cọc 200 INK (= %s) · Hàng chờ %d ngày · Tối đa 1 dịch giả/ngôn ngữ" % [
		str(row.get("original_language_label", "Tiếng Việt")),
		str(row.get("language_name", "")),
		Portal.pi_text(Portal.DEPOSIT_INK),
		int(row.get("waitlist_days", Portal.WAITLIST_DAYS))
	], 8, UiKit.ACCENT))
	box.add_child(UiKit.wrap("Bài test bắt buộc: %s." % str(row.get("test_requirement", "")), 8, UiKit.INK_2))
	var own := bool(row.get("self_owned", false))
	var cert_ok := bool(row.get("cert_ok", true))
	var accepted := bool(row.get("accepted", false))
	var applied := bool(row.get("applied", false))
	if own:
		box.add_child(UiKit.wrap("Không thể đăng ký làm dịch giả cho chính bộ truyện của mình. Khoản cọc 200 INK không bị khóa cho tin này.", 8, UiKit.WARN_INK))
		var own_btn := UiKit.button("Tác phẩm của bạn — Không thể tự ứng tuyển dịch", false, 9)
		own_btn.custom_minimum_size = Vector2(0, 34)
		own_btn.disabled = true
		box.add_child(own_btn)
		return card
	if accepted:
		box.add_child(UiKit.wrap("Ngôn ngữ %s đã có 1 dịch giả chính thức nên tin này khóa thêm hồ sơ." % str(row.get("language_name", "")), 8, UiKit.MUTED))
		var taken := UiKit.button("Ngôn ngữ đã có dịch giả", false, 9)
		taken.custom_minimum_size = Vector2(0, 34)
		taken.disabled = true
		box.add_child(taken)
		return card
	if not cert_ok:
		box.add_child(UiKit.wrap("Bạn chưa có Chứng chỉ Dịch giả ACTIVE khớp ngôn ngữ đích. Hồ sơ chưa được gửi và chưa khóa 200 INK.", 8, UiKit.WARN_INK))
		if not bool(row.get("exam_open", true)):
			box.add_child(UiKit.wrap("Bản mô phỏng chưa mở đề thi cho ngôn ngữ này nên tin tuyển đang tạm khóa. Hãy chọn tin ở ngôn ngữ đã mở đề (Anh, Trung, Nhật) để thi và ứng tuyển.", 8, UiKit.MUTED))
	var action_text := "Đã gửi hồ sơ" if applied else ("Thi Chứng chỉ Dịch giả & Ứng tuyển" if not cert_ok else "Xem chi tiết & ứng tuyển")
	if not cert_ok and not bool(row.get("exam_open", true)):
		action_text = "Chưa mở đề thi chứng chỉ cho ngôn ngữ này"
	var actionable := not applied and (cert_ok or bool(row.get("exam_open", true)))
	var action := UiKit.button(action_text, actionable, 9)
	action.disabled = not actionable
	action.custom_minimum_size = Vector2(0, 34)
	action.pressed.connect(func() -> void: _start_portal_application(row))
	box.add_child(action)
	return card


func _start_portal_application(row: Dictionary) -> void:
	if bool(row.get("self_owned", false)):
		app.toast(Marketplace.SELF_TRANSLATION_MESSAGE)
		return
	if bool(row.get("accepted", false)):
		app.toast("Ngôn ngữ này đã có 1 dịch giả được nhận.")
		return
	if bool(row.get("applied", false)):
		app.toast("Bạn đã gửi hồ sơ cho tin này rồi.")
		return
	if not bool(row.get("cert_ok", true)):
		if not bool(row.get("exam_open", true)):
			app.toast("Bản mô phỏng chưa mở đề thi cho ngôn ngữ này. Hãy chọn tin ở ngôn ngữ đã mở đề.")
			return
		_open_cert_gate(row)
		return
	if str(row.get("format", "")) == Portal.FORMAT_COMIC:
		_open_comic_application(row)
		return
	_open_hiring_application(row.get("post", {}))


func _open_cert_gate(row: Dictionary) -> void:
	var language := str(row.get("language", "en"))
	var sheet: Dictionary = app.open_sheet("Cần Chứng chỉ Dịch giả ACTIVE", 430.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(row.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Tin này cần Chứng chỉ Dịch giả ACTIVE cho cặp %s → %s. Bạn chưa có chứng chỉ khớp ngôn ngữ đích nên hồ sơ chưa được gửi và chưa khóa 200 INK." % [
		str(row.get("original_language_label", "Tiếng Việt")), str(row.get("language_name", ""))
	], 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Thi chứng chỉ miễn phí. Bài thi mở sẵn đúng ngôn ngữ đích %s để bạn thi ngay." % str(row.get("language_name", "")), 8, UiKit.MUTED))
	var go := UiKit.button("Thi Chứng chỉ Dịch giả · %s" % str(row.get("language_name", "")), true, 10)
	go.custom_minimum_size = Vector2(0, 40)
	go.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translator_cert(language)
	)
	sheet["footer"].add_child(go)


func _open_comic_application(row: Dictionary) -> void:
	var post: Dictionary = row.get("post", {})
	var ids: Array = post.get("test_image_ids", [])
	var spec: Dictionary = app.comic_state.image_spec() if app.comic_state != null else {}
	var sheet: Dictionary = app.open_sheet("Ứng tuyển dịch truyện tranh", 620.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.tracked("BÀI TEST ĐÚNG 10 ẢNH · ĐẠT CHUẨN KÍCH THƯỚC", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label(str(row.get("title", "")), 15, UiKit.INK, true))
	box.add_child(UiKit.label("%s → %s · Tác giả %s · Chương test %d" % [
		str(row.get("original_language_label", "Tiếng Việt")),
		str(row.get("language_name", "")),
		str(row.get("author", "")),
		int(post.get("chapter_index", 1))
	], 8, UiKit.MUTED))
	if not spec.is_empty():
		box.add_child(UiKit.wrap("Chuẩn ảnh: rộng tối thiểu %d px, cao tối thiểu %d px, dung lượng tối đa %d KB, tỷ lệ trong khoảng %.2f–%.2f." % [
			int(spec.get("min_width", 800)), int(spec.get("min_height", 1000)), int(spec.get("max_kb", 2048)),
			float(spec.get("ratio_min", 0.4)), float(spec.get("ratio_max", 1.6))
		], 8, UiKit.INK_2))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for index in range(ids.size()):
		grid.add_child(UiKit.badge("Ảnh %02d" % (index + 1), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(grid)
	box.add_child(UiKit.label("%d/%d ảnh hợp lệ của chương %d" % [ids.size(), 10, int(post.get("chapter_index", 1))], 8, UiKit.ACCENT, true))
	box.add_child(UiKit.wrap("Khi nộp, hệ thống giữ cọc 200 INK (= %s) từ INK khả dụng. Hồ sơ hợp lệ vào hàng chờ 30 ngày; quá hạn được hoàn đủ 200 INK, không in thêm INK." % Portal.pi_text(Portal.DEPOSIT_INK), 8, UiKit.INK_2))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 92)
	note.placeholder_text = "Ghi chú bài test (tối thiểu 12 ký tự): cách xử lý thoại, thuật ngữ, xưng hô…"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.add_theme_font_override("font", UiKit.ui_font())
	note.add_theme_font_size_override("font_size", 10)
	box.add_child(note)
	var error := UiKit.label("", 8, UiKit.WARN_INK)
	error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(error)
	var submit := UiKit.button("Nộp bài test & khóa 200 INK", true, 10)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.disabled = ids.size() != 10
	submit.pressed.connect(func() -> void:
		var result: Dictionary = app.comic_state.apply(str(post.get("id", "")), note.text)
		if not bool(result.get("ok", false)):
			error.text = str(result.get("message", "Không nộp được bài test."))
			return
		app.refresh_wallet()
		app._close_sheets()
		_render()
		app.toast(str(result.get("message", "Đã nộp bài test 10 ảnh.")))
	)
	footer.add_child(submit)


func _post_pair(post: Dictionary) -> String:
	return Marketplace.job_pair_display(post)


func _can_apply_post(post: Dictionary) -> bool:
	return Marketplace.job_matches_cert(post, app.translator_cert.active_pairs())


func _cert_filter_header() -> Control:
	var pairs: Array = app.translator_cert.active_pairs()
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var roles := HFlowContainer.new()
	roles.add_theme_constant_override("h_separation", 5)
	roles.add_theme_constant_override("v_separation", 5)
	if store.has_author_badge_flag():
		roles.add_child(UiKit.badge("Huy hiệu Tác giả: Đang hoạt động", UiKit.OK, UiKit.OK_SOFT))
	else:
		roles.add_child(UiKit.badge("Huy hiệu Tác giả: Chưa có", UiKit.MUTED, UiKit.PAPER_DEEP))
	if store.has_translator_badge_flag():
		roles.add_child(UiKit.badge("Huy hiệu Dịch giả: Đang hoạt động", UiKit.OK, UiKit.OK_SOFT))
	if store.reviewer_conflict_reason().is_empty():
		roles.add_child(UiKit.badge("Quyền kiểm duyệt: Đang mở", UiKit.MUTED, UiKit.PAPER_DEEP))
	else:
		roles.add_child(UiKit.badge("Quyền kiểm duyệt: Đã khóa chống xung đột lợi ích", UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(roles)
	box.add_child(UiKit.tracked("BỘ LỌC CHỨNG CHỈ NGÔN NGỮ", 7, UiKit.ACCENT, 1))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	if pairs.is_empty():
		flow.add_child(UiKit.badge("CHƯA CÓ CHỨNG CHỈ ACTIVE", UiKit.WARN_INK, UiKit.WARN_BG))
	else:
		for pair in pairs:
			var parts := str(pair).split("-", false)
			var label := Marketplace.pair_display(str(parts[0]), str(parts[1])) if parts.size() >= 2 else str(pair)
			flow.add_child(UiKit.badge("%s · ACTIVE" % label, UiKit.OK, UiKit.OK_SOFT))
	box.add_child(flow)
	box.add_child(UiKit.wrap("Chỉ hiển thị đơn ứng tuyển khớp với ngôn ngữ trên chứng chỉ của bạn. Tác giả có chứng chỉ ACTIVE vẫn được nhận dịch truyện của tác giả khác; đơn thuộc chính tác phẩm của bạn luôn bị khóa để chống tự dịch và xung đột lợi ích.", 8, UiKit.INK_2))
	if pairs.is_empty():
		var go := UiKit.button("Thi chứng chỉ dịch giả", true, 9)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: app.open_translator_cert())
		box.add_child(go)
	return card


func _locked_posts_card(posts: Array) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.tracked("%d ĐƠN BỊ KHÓA THEO CHỨNG CHỈ" % posts.size(), 7, UiKit.MUTED, 1))
	for index in mini(posts.size(), 4):
		var post: Dictionary = posts[index]
		box.add_child(UiKit.wrap("🔒 %s · %s — cần chứng chỉ %s ACTIVE" % [str(post.get("name", "")), str(post.get("story_title", "")), Marketplace.job_pair_display(post)], 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Thi đạt đúng cặp ngôn ngữ để mở khóa các đơn này.", 8, UiKit.MUTED))
	return card


func _hiring_post_card(post: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var own_story := store.translator_is_own_story(post)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 7)
	title_row.add_child(_lang_chip(str(post.get("code", "en"))))
	var title := UiKit.label(str(post.get("story_title", "Truyện đang tuyển")), 12, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(title)
	if own_story:
		title_row.add_child(UiKit.badge("TÁC PHẨM CỦA BẠN", UiKit.WARN_INK, UiKit.WARN_BG))
	else:
		title_row.add_child(UiKit.badge("Đang mở", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(title_row)
	var story: Dictionary = store.story_by_id(str(post.get("story_id", "")))
	var author := str(post.get("author", story.get("author", "Tác giả InkBay")))
	box.add_child(UiKit.label("Tác giả %s · Chia %d%% · %s" % [author, int(post.get("share", 0)), str(post.get("pace", "Linh hoạt"))], 8, UiKit.MUTED))
	box.add_child(UiKit.label("Cặp song ngữ %s · yêu cầu chứng chỉ đúng cặp" % Marketplace.job_pair_display(post), 8, UiKit.ACCENT))
	box.add_child(UiKit.wrap(str(post.get("note", "")), 8, UiKit.INK_2))
	box.add_child(UiKit.label("%d hồ sơ đã gửi · %d trong hàng chờ 30 ngày · đăng %s" % [int(post.get("applicants", 0)), _post_waitlist_count(post), str(post.get("created", "Gần đây"))], 7, UiKit.MUTED))
	var applied := _has_active_hiring_application(str(post.get("id", "")))
	if own_story:
		box.add_child(UiKit.wrap("Không thể đăng ký làm dịch giả cho chính bộ truyện của mình. Khoản cọc 200 INK không bao giờ bị khóa cho đơn này; hãy chọn tác phẩm của tác giả khác.", 8, UiKit.WARN_INK))
		var locked_apply := UiKit.button("Tác phẩm của bạn — Không thể tự ứng tuyển dịch", false, 9)
		locked_apply.custom_minimum_size = Vector2(0, 34)
		locked_apply.disabled = true
		box.add_child(locked_apply)
		return card
	var apply := UiKit.button("Đã gửi hồ sơ" if applied else "Xem chi tiết & ứng tuyển", not applied, 9)
	apply.custom_minimum_size = Vector2(0, 34)
	apply.disabled = applied
	apply.pressed.connect(func() -> void: _open_hiring_application(post))
	box.add_child(apply)
	return card


func _post_waitlist_count(post: Dictionary) -> int:
	var post_id := str(post.get("id", ""))
	var count := 0
	for application in store.translator_hiring_applications():
		if str(application.get("post_id", "")) != post_id:
			continue
		var track: Dictionary = RecruitmentFlow.session_for_application(store, str(application.get("id", "")))
		if str(track.get("status", "")) == RecruitmentTypes.SESSION_WAITLISTED:
			count += 1
	return count


func _hiring_post_by_id(post_id: String) -> Dictionary:
	for post in store.translator_hiring_posts():
		if str(post.get("id", "")) == post_id:
			return post
	return {}


func _has_active_hiring_application(post_id: String) -> bool:
	for application in store.translator_hiring_applications():
		if bool(application.get("demo", false)):
			continue
		if str(application.get("post_id", "")) == post_id and str(application.get("status", "")) != "Đã rút đơn":
			return true
	return false


func _open_hiring_application(post: Dictionary) -> void:
	if str(post.get("status", "")) != "Đang mở":
		app.toast("Tin tuyển dụng này không còn mở.")
		return
	if store.translator_is_own_story(post):
		app.toast(Marketplace.SELF_TRANSLATION_MESSAGE)
		return
	var post_id := str(post.get("id", ""))
	if _has_active_hiring_application(post_id):
		app.toast("Bạn đã gửi hồ sơ cho vị trí này rồi.")
		return
	application_post = post.duplicate(true)
	var drafts: Dictionary = store.translator.get("application_drafts", {})
	if drafts.has(post_id):
		application_draft = (drafts[post_id] as Dictionary).duplicate(true)
	else:
		application_draft = ApplicationState.new_draft(post)
	application_step = clampi(int(application_draft.get("step", 0)), 0, 3)
	application_errors = {}
	application_submitting = false
	var sheet: Dictionary = app.open_sheet("Ứng tuyển Dịch giả", 755.0)
	application_box = sheet["box"]
	application_footer = sheet["footer"]
	application_sheet_open = true
	_render_hiring_application_step()


func _save_hiring_application_draft() -> void:
	if application_post.is_empty() or application_draft.is_empty():
		return
	application_draft["step"] = application_step
	var drafts: Dictionary = store.translator.get("application_drafts", {})
	drafts[str(application_post.get("id", ""))] = application_draft.duplicate(true)
	store.translator["application_drafts"] = drafts
	store._save()


func _render_hiring_application_step() -> void:
	if not application_sheet_open or not is_instance_valid(application_box) or not is_instance_valid(application_footer):
		return
	for child in application_box.get_children():
		child.queue_free()
	for child in application_footer.get_children():
		child.queue_free()
	application_submit_button = null
	var titles := ["Ngôn ngữ", "Dịch mẫu", "Chia doanh thu", "Cam kết & 200 INK"]
	var heading := HBoxContainer.new()
	var step_label := UiKit.label("BƯỚC %d / 4" % (application_step + 1), 8, UiKit.ACCENT, true)
	heading.add_child(step_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(fill)
	heading.add_child(UiKit.label(str(titles[application_step]), 9, UiKit.INK_2, true))
	application_box.add_child(heading)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 5)
	for index in range(4):
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 4)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.max_value = 1
		bar.value = 1 if index <= application_step else 0
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", UiKit.box(UiKit.PAPER_DEEP, 2, Color.TRANSPARENT, 0, Vector4(0, 0, 0, 0)))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.ACCENT, 2, Color.TRANSPARENT, 0, Vector4(0, 0, 0, 0)))
		progress_row.add_child(bar)
	application_box.add_child(progress_row)
	application_box.add_child(UiKit.label(str(application_post.get("story_title", "Vị trí dịch giả")), 15, UiKit.INK, true))
	application_box.add_child(UiKit.label("%s → %s · Tác giả %s" % [str(application_draft.get("native_language", "Tiếng Việt")), str(application_post.get("name", application_post.get("code", ""))), str(application_post.get("author", "Tác giả InkBay"))], 8, UiKit.MUTED))
	match application_step:
		0: _render_application_profile()
		1: _render_application_sample()
		2: _render_application_revenue()
		3: _render_application_commitment()
	_build_application_footer()


func _application_card(title: String, subtitle: String = "") -> Dictionary:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.label(title, 10, UiKit.INK, true))
	if not subtitle.is_empty():
		box.add_child(UiKit.wrap(subtitle, 8, UiKit.MUTED))
	return {"card": card, "box": box}


func _application_error(key: String) -> Label:
	var label := UiKit.wrap(str(application_errors.get(key, "")), 8, UiKit.ACCENT)
	label.visible = application_errors.has(key)
	return label


func _application_field_label(text: String) -> Label:
	return UiKit.label(text, 9, UiKit.INK_2, true)


func _application_line_edit(key: String, placeholder: String, max_length: int = 0) -> LineEdit:
	var input := LineEdit.new()
	input.text = str(application_draft.get(key, ""))
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 36)
	input.max_length = max_length
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 9)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	input.text_changed.connect(func(value: String) -> void:
		application_draft[key] = value
		_save_hiring_application_draft()
	)
	return input


func _application_text_edit(key: String, placeholder: String, min_height: int = 105) -> TextEdit:
	var input := TextEdit.new()
	input.text = str(application_draft.get(key, ""))
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, min_height)
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 9)
	input.add_theme_color_override("font_color", UiKit.INK_2)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 7, 9, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(9, 7, 9, 7)))
	input.text_changed.connect(func() -> void:
		application_draft[key] = input.text
		_save_hiring_application_draft()
	)
	return input


func _application_option(options: Array[String], selected: String, callback: Callable) -> OptionButton:
	var control := OptionButton.new()
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	control.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	control.add_theme_color_override("font_color", UiKit.INK)
	control.add_theme_font_override("font", UiKit.ui_font())
	control.add_theme_font_size_override("font_size", 9)
	var active := 0
	for index in range(options.size()):
		control.add_item(options[index])
		if options[index] == selected:
			active = index
	control.select(active)
	control.item_selected.connect(func(index: int) -> void: callback.call(options[index]))
	return control


func _render_application_profile() -> void:
	var wallet_address := WalletTypes.PI_WALLET_ADDRESS
	var wallet_card := _application_card("Tài khoản kết nối", "Ví chỉ dùng để đối soát khoản cọc và doanh thu; thông tin này không xuất hiện trong kiểm duyệt mù.")
	wallet_card["box"].add_child(UiKit.label("%s…%s" % [wallet_address.substr(0, 10), wallet_address.substr(wallet_address.length() - 5)], 9, UiKit.INK_2))
	wallet_card["box"].add_child(UiKit.label("%s INK khả dụng" % UiKit.token(app.wallet_state.available_leaf), 9, UiKit.ACCENT, true))
	application_box.add_child(wallet_card["card"])
	application_box.add_child(_application_field_label("Bút danh dịch giả · bắt buộc"))
	application_box.add_child(_application_line_edit("pen_name", "Ví dụ: Mộc Lan", 30))
	application_box.add_child(_application_error("pen_name"))
	application_box.add_child(UiKit.wrap("Bút danh sẽ hiển thị khi xuất bản, nhưng được ẩn danh hoàn toàn trong quá trình kiểm duyệt mù.", 8, UiKit.MUTED))
	var language_card := _application_card("Ngôn ngữ bản địa", "Lựa chọn này định tuyến hồ sơ đến đúng cộng đồng bản ngữ.")
	var language_select := _application_option(["Tiếng Việt", "Tiếng Anh", "Khác"], str(application_draft.get("native_language", "Tiếng Việt")), func(value: String) -> void:
		application_draft["native_language"] = value
		_save_hiring_application_draft()
	)
	language_card["box"].add_child(language_select)
	language_card["box"].add_child(_application_error("native_language"))
	application_box.add_child(language_card["card"])
	var source_card := _application_card("Ngôn ngữ nguồn", "Chọn các ngôn ngữ bạn có thể dịch trực tiếp.")
	var source_flow := HFlowContainer.new()
	source_flow.add_theme_constant_override("h_separation", 5)
	source_flow.add_theme_constant_override("v_separation", 5)
	for source_option in ["Tiếng Trung", "Tiếng Anh", "Tiếng Nhật", "Tiếng Hàn", "Khác"]:
		var chip := UiKit.chip(source_option, source_option in application_draft.get("source_languages", []), 8)
		chip.pressed.connect(func() -> void:
			var selected: Array = application_draft.get("source_languages", []).duplicate()
			if source_option in selected:
				selected.erase(source_option)
			else:
				selected.append(source_option)
			application_draft["source_languages"] = selected
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		source_flow.add_child(chip)
	source_card["box"].add_child(source_flow)
	source_card["box"].add_child(_application_error("source_languages"))
	application_box.add_child(source_card["card"])
	var level_card := _application_card("Mức thành thạo ngôn ngữ nguồn")
	for level_option in ["Cơ bản", "Thành thạo", "Chuyên nghiệp"]:
		var row := HBoxContainer.new()
		var active: bool = str(application_draft.get("proficiency", "Thành thạo")) == level_option
		var choice := UiKit.chip(("●  " if active else "○  ") + level_option, active, 8)
		choice.pressed.connect(func() -> void:
			application_draft["proficiency"] = level_option
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		row.add_child(choice)
		var desc := {"Cơ bản": "Có thể tra cứu, cần biên tập hỗ trợ.", "Thành thạo": "Đọc hiểu ngữ cảnh và sắc thái ổn định.", "Chuyên nghiệp": "Nắm thành ngữ, văn phong và hàm ý văn hoá."}
		row.add_child(UiKit.wrap(str(desc[level_option]), 8, UiKit.MUTED))
		level_card["box"].add_child(row)
	level_card["box"].add_child(_application_error("proficiency"))
	application_box.add_child(level_card["card"])


func _render_application_sample() -> void:
	var genre_card := _application_card("Thể loại sở trường · chọn tối đa 3")
	var genres := ["Tiên hiệp / Huyền huyễn", "Đô thị / Hiện đại", "Ngôn tình", "Trinh thám / Kinh dị", "Light Novel / Fantasy", "Lịch sử / Quân sự"]
	var genre_flow := HFlowContainer.new()
	genre_flow.add_theme_constant_override("h_separation", 5)
	genre_flow.add_theme_constant_override("v_separation", 5)
	for genre in genres:
		var selected_genre := str(genre)
		var selected: Array = application_draft.get("genres", [])
		var chip := UiKit.chip(selected_genre, selected_genre in selected, 8)
		chip.pressed.connect(func() -> void:
			var next: Array = application_draft.get("genres", []).duplicate()
			if selected_genre in next:
				next.erase(selected_genre)
			elif next.size() < 3:
				next.append(selected_genre)
			else:
				app.toast("Chỉ chọn tối đa 3 thể loại.")
				return
			application_draft["genres"] = next
			application_draft["sample_index"] = 0
			application_draft["sample_translation"] = ""
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		genre_flow.add_child(chip)
	genre_card["box"].add_child(genre_flow)
	genre_card["box"].add_child(_application_error("genres"))
	application_box.add_child(genre_card["card"])
	var experience_card := _application_card("Kinh nghiệm & portfolio", "Portfolio hoặc mô tả tác phẩm đã dịch là tùy chọn.")
	var experience_row := HBoxContainer.new()
	experience_row.add_child(_application_field_label("Kinh nghiệm"))
	experience_row.add_child(_application_option(["Mới bắt đầu", "1–3 năm", "Trên 3 năm"], str(application_draft.get("experience", "1–3 năm")), func(value: String) -> void:
		application_draft["experience"] = value
		_save_hiring_application_draft()
	))
	experience_card["box"].add_child(experience_row)
	experience_card["box"].add_child(_application_line_edit("portfolio_url", "Liên kết portfolio hoặc mô tả ngắn (không bắt buộc)"))
	application_box.add_child(experience_card["card"])
	var passage := _selected_application_passage()
	var author_test := str(application_post.get("sample_source", "")).strip_edges()
	if not author_test.is_empty():
		passage = {"title": "Bài test của tác giả", "genre": str(application_post.get("genre", "")), "source": author_test}
		application_draft["sample_source"] = author_test
	var target_code := str(application_post.get("target_language", application_post.get("code", "en")))
	var passage_card := _application_card("Đoạn văn gốc · %s" % str(passage.get("title", "Mẫu đối chiếu")), "%s · ngôn ngữ đích: %s." % [str(passage.get("genre", "")), RecruitmentTypes.language_name(target_code)])
	var passage_text := UiKit.wrap(str(passage.get("source", "")), 9, UiKit.INK_2)
	passage_card["box"].add_child(passage_text)
	var passage_actions := HBoxContainer.new()
	var copy := UiKit.ghost_button("Sao chép đoạn gốc", 8)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(str(passage.get("source", "")))
		app.toast("Đã sao chép đoạn văn gốc.")
	)
	passage_actions.add_child(copy)
	if author_test.is_empty():
		var change := UiKit.ghost_button("Đổi đoạn mẫu khác", 8)
		change.pressed.connect(func() -> void:
			var genre := _primary_application_genre()
			var samples: Array = ApplicationSamples.passages_for(genre)
			application_draft["sample_index"] = (int(application_draft.get("sample_index", 0)) + 1) % samples.size()
			application_draft["sample_translation"] = ""
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		passage_actions.add_child(change)
	passage_card["box"].add_child(passage_actions)
	application_box.add_child(passage_card["card"])
	var translation_card := _application_card("Bản dịch thử của bạn", "Hãy giữ đúng nghĩa, giọng kể và nhịp văn; tối thiểu 120 từ để so sánh.")
	var translation := _application_text_edit("sample_translation", "Nhập bản dịch sang %s…" % RecruitmentTypes.language_name(target_code), 118)
	translation_card["box"].add_child(translation)
	var count_label := UiKit.label("%d từ · %d ký tự" % [ApplicationState.word_count(translation.text), ApplicationState.character_count(translation.text)], 8, UiKit.MUTED)
	translation.text_changed.connect(func() -> void:
		count_label.text = "%d từ · %d ký tự" % [ApplicationState.word_count(translation.text), ApplicationState.character_count(translation.text)]
		if application_errors.has("sample_translation"):
			var words := ApplicationState.word_count(translation.text)
			application_errors["sample_translation"] = "Bản dịch thử cần tối thiểu 120 từ. Hiện có %d từ." % words if words < 120 else ""
			var error_label: Label = translation_card.get("error") as Label
			if error_label != null:
				error_label.text = str(application_errors["sample_translation"])
				error_label.visible = not str(application_errors["sample_translation"]).is_empty()
		_save_hiring_application_draft()
	)
	translation_card["box"].add_child(count_label)
	var translation_error := _application_error("sample_translation")
	translation_card["error"] = translation_error
	translation_card["box"].add_child(translation_error)
	translation_card["box"].add_child(_application_field_label("Ghi chú thuật ngữ / tên riêng · tùy chọn"))
	translation_card["box"].add_child(_application_text_edit("glossary_notes", "Giải thích cách chuyển ngữ tên riêng, thuật ngữ hoặc sắc thái…", 64))
	application_box.add_child(translation_card["card"])

func _primary_application_genre() -> String:
	var genres: Array = application_draft.get("genres", [])
	return str(genres[0]) if not genres.is_empty() else "Trinh thám / Kinh dị"


func _selected_application_passage() -> Dictionary:
	var samples: Array = ApplicationSamples.passages_for(_primary_application_genre())
	var index := posmod(int(application_draft.get("sample_index", 0)), samples.size())
	return samples[index]


func _render_application_revenue() -> void:
	var plan := _application_card("Kế hoạch ra chương", "Chọn nhịp độ thực tế để tác giả và độc giả biết lịch cập nhật.")
	var frequency := HFlowContainer.new()
	frequency.add_theme_constant_override("h_separation", 5)
	for frequency_option in ["1 chương/tuần", "2 chương/tuần", "3 chương/tuần", "5 chương/tuần"]:
		var chip := UiKit.chip(frequency_option, str(application_draft.get("weekly_chapters", "2 chương/tuần")) == frequency_option, 8)
		chip.pressed.connect(func() -> void:
			application_draft["weekly_chapters"] = frequency_option
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		frequency.add_child(chip)
	plan["box"].add_child(_application_field_label("Tần suất cập nhật"))
	plan["box"].add_child(frequency)
	var lengths := HFlowContainer.new()
	lengths.add_theme_constant_override("h_separation", 5)
	for length_option in ["1.000–2.000 từ", "2.000–3.000 từ", "3.000–4.000 từ"]:
		var chip := UiKit.chip(length_option, str(application_draft.get("average_words", "2.000–3.000 từ")) == length_option, 8)
		chip.pressed.connect(func() -> void:
			application_draft["average_words"] = length_option
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		lengths.add_child(chip)
	plan["box"].add_child(_application_field_label("Độ dài chương trung bình"))
	plan["box"].add_child(lengths)
	application_box.add_child(plan["card"])
	var share_card := _application_card("Thỏa thuận chia doanh thu mở khóa", "Mặc định đề xuất: Tác giả 60% · Dịch giả 30% · Nền tảng 10%. Tỷ lệ cuối cùng cần được tác giả đồng thuận.")
	var custom_row := HBoxContainer.new()
	custom_row.add_child(UiKit.label("Tỷ lệ Dịch giả", 9, UiKit.INK_2, true))
	var percent_label := UiKit.label("%d%%" % int(application_draft.get("translator_percent", 30)), 11, UiKit.ACCENT, true)
	custom_row.add_child(percent_label)
	share_card["box"].add_child(custom_row)
	var share_slider := HSlider.new()
	share_slider.min_value = 10
	share_slider.max_value = 80
	share_slider.step = 5
	share_slider.value = float(application_draft.get("translator_percent", 30))
	share_card["box"].add_child(share_slider)
	var split_label := UiKit.wrap("Tác giả gốc %d%% · Dịch giả %d%% · Nền tảng 10%%" % [int(ApplicationState.author_percent_for(application_draft)), int(application_draft.get("translator_percent", 30))], 8, UiKit.INK_2)
	share_card["box"].add_child(split_label)
	share_card["box"].add_child(_application_error("revenue_share"))
	var price_row := HBoxContainer.new()
	price_row.add_child(UiKit.label("Giá mở khóa thử", 9, UiKit.INK_2))
	var price := SpinBox.new()
	price.min_value = 1
	price.max_value = 1000
	price.step = 1
	price.value = float(application_draft.get("chapter_price", 10))
	price.suffix = " INK"
	price.custom_minimum_size = Vector2(150, 32)
	price.add_theme_font_override("font", UiKit.ui_font())
	price.add_theme_font_size_override("font_size", 9)
	price_row.add_child(price)
	share_card["box"].add_child(price_row)
	share_card["box"].add_child(_application_error("chapter_price"))
	var simulator := UiKit.panel(UiKit.PINE, 10, UiKit.PINE_2, 1, Vector4(10, 8, 10, 8))
	var simulator_box := VBoxContainer.new()
	simulator_box.add_theme_constant_override("separation", 5)
	simulator.add_child(simulator_box)
	simulator_box.add_child(UiKit.tracked("MÔ PHỎNG THU NHẬP MỖI LƯỢT MỞ KHÓA", 7, UiKit.GOLD_BRIGHT, 1))
	var translator_income := UiKit.label("Dịch giả nhận %.2f INK" % ApplicationState.translator_earnings_per_unlock(application_draft), 9, UiKit.CREAM, true)
	var author_income := UiKit.label("Tác giả nhận %.2f INK" % ApplicationState.author_earnings_per_unlock(application_draft), 9, UiKit.CREAM)
	var breakeven := UiKit.label("Hoàn vốn 200 INK sau khoảng %d lượt mở khóa" % ApplicationState.break_even_unlocks(application_draft), 8, UiKit.GOLD_BRIGHT)
	simulator_box.add_child(translator_income)
	simulator_box.add_child(author_income)
	simulator_box.add_child(breakeven)
	share_card["box"].add_child(simulator)
	share_slider.value_changed.connect(func(value: float) -> void:
		application_draft["translator_percent"] = value
		percent_label.text = "%d%%" % int(value)
		split_label.text = "Tác giả gốc %d%% · Dịch giả %d%% · Nền tảng 10%%" % [int(ApplicationState.author_percent_for(application_draft)), int(value)]
		_save_hiring_application_draft()
		_update_application_revenue_labels(translator_income, author_income, breakeven)
	)
	price.value_changed.connect(func(value: float) -> void:
		application_draft["chapter_price"] = value
		_save_hiring_application_draft()
		_update_application_revenue_labels(translator_income, author_income, breakeven)
	)
	application_box.add_child(share_card["card"])
	application_box.add_child(UiKit.wrap("Tỷ lệ đề xuất trong đơn là bản nháp thương lượng, chưa tự động thay thế thỏa thuận của tác giả.", 8, UiKit.MUTED))


func _update_application_revenue_labels(translator_income: Label, author_income: Label, breakeven: Label) -> void:
	translator_income.text = "Dịch giả nhận %.2f INK / lượt" % ApplicationState.translator_earnings_per_unlock(application_draft)
	author_income.text = "Tác giả nhận %.2f INK / lượt" % ApplicationState.author_earnings_per_unlock(application_draft)
	breakeven.text = "Hoàn vốn 200 INK sau khoảng %d lượt mở khóa" % ApplicationState.break_even_unlocks(application_draft)


func _render_application_commitment() -> void:
	var summary := _application_card("Tóm tắt hồ sơ", "Thông tin này sẽ được gửi cho tác giả tuyển dụng.")
	var source_names: Array = application_draft.get("source_languages", [])
	var genres: Array = application_draft.get("genres", [])
	var split := "Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [int(ApplicationState.author_percent_for(application_draft)), int(application_draft.get("translator_percent", 30))]
	for line in [
		"Bút danh: %s" % str(application_draft.get("pen_name", "—")),
		"Ngôn ngữ: %s ← %s" % [str(application_draft.get("native_language", "")), ", ".join(source_names)],
		"Thể loại: %s" % (", ".join(genres) if not genres.is_empty() else "Chưa chọn"),
		"Bản dịch thử: %d từ" % ApplicationState.word_count(str(application_draft.get("sample_translation", ""))),
		"Lịch ra chương: %s · %s" % [str(application_draft.get("weekly_chapters", "")), str(application_draft.get("average_words", ""))],
		"Chia doanh thu: %s" % split
	]:
		summary["box"].add_child(UiKit.wrap(line, 8, UiKit.INK_2))
	var edit := UiKit.ghost_button("Sửa hồ sơ & ngôn ngữ", 8)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	edit.pressed.connect(func() -> void: _jump_to_application_step(0))
	summary["box"].add_child(edit)
	var sample_edit := UiKit.ghost_button("Sửa bản dịch mẫu", 8)
	sample_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sample_edit.pressed.connect(func() -> void: _jump_to_application_step(1))
	summary["box"].add_child(sample_edit)
	var revenue_edit := UiKit.ghost_button("Sửa kế hoạch & tỷ lệ chia", 8)
	revenue_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	revenue_edit.pressed.connect(func() -> void: _jump_to_application_step(2))
	summary["box"].add_child(revenue_edit)
	application_box.add_child(summary["card"])
	var commitments := [
		"Tôi đồng ý kiểm duyệt mù ngẫu nhiên bởi người dùng bản địa; thù lao đánh giá lấy đúng 200 INK từ cọc ứng viên được chọn, cọc 1 INK của người chấm hoàn/mất riêng và không in thêm INK. Tôi hiểu cọc 200 INK chỉ bị khấu trừ khi được tác giả chấp nhận; nếu không được chọn trong 30 ngày tôi được hoàn đủ.",
		"Tôi hiểu cơ chế thu hồi vốn và doanh thu mở khóa chương theo tỷ lệ đã thỏa thuận với Tác giả gốc.",
		"Tôi cam kết không gửi bản dịch máy thô, tôn trọng bản quyền và chỉ gửi nội dung mình có quyền sử dụng."
	]
	var commitment_card := _application_card("Cam kết bắt buộc", "Xác nhận từng quy chế để mở khóa nút nộp.")
	var acknowledgements: Array = application_draft.get("acknowledgements", [false, false, false])
	for ack_index in range(commitments.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var check := UiKit.button("✓" if bool(acknowledgements[ack_index]) else "○", bool(acknowledgements[ack_index]), 11)
		check.custom_minimum_size = Vector2(32, 32)
		check.pressed.connect(func() -> void:
			var values: Array = application_draft.get("acknowledgements", [false, false, false]).duplicate()
			values[ack_index] = not bool(values[ack_index])
			application_draft["acknowledgements"] = values
			_save_hiring_application_draft()
			check.text = "✓" if bool(values[ack_index]) else "○"
			application_submit_button.disabled = not ApplicationState.all_acknowledged(application_draft) or app.wallet_state.available_leaf < RecruitmentTypes.CANDIDATE_STAKE_INK
		)
		row.add_child(check)
		row.add_child(UiKit.wrap(commitments[ack_index], 8, UiKit.INK_2))
		commitment_card["box"].add_child(row)
	application_box.add_child(commitment_card["card"])
	var available := float(app.wallet_state.available_leaf)
	var gate := _application_card("Cọc ứng tuyển 200 INK", "Khoản này được giữ trong ESCROW khi bạn gửi hồ sơ; không thể dùng INK đang khóa.")
	if available >= RecruitmentTypes.CANDIDATE_STAKE_INK:
		gate["box"].add_child(UiKit.badge("ĐỦ ĐIỀU KIỆN · Khả dụng %s INK" % UiKit.token(available), UiKit.OK, UiKit.OK_SOFT))
	else:
		var missing := RecruitmentTypes.CANDIDATE_STAKE_INK - available
		gate["box"].add_child(UiKit.badge("Còn thiếu %s INK" % UiKit.token(missing), UiKit.WARN_INK, UiKit.WARN_BG))
		gate["box"].add_child(UiKit.wrap("Nạp thêm INK vào ví để đủ khoản cọc 200 INK khi gửi hồ sơ.", 8, UiKit.MUTED))
		var deposit_button := UiKit.button("Nạp thêm INK", true, 9)
		deposit_button.pressed.connect(func() -> void: app.open_wallet_deposit())
		gate["box"].add_child(deposit_button)
	application_box.add_child(gate["card"])
	if not ApplicationState.all_acknowledged(application_draft):
		application_box.add_child(UiKit.wrap("Tích đủ 3 ô xác nhận để mở khóa nút nộp hồ sơ.", 8, UiKit.WARN_INK))


func _jump_to_application_step(step: int) -> void:
	application_step = clampi(step, 0, 3)
	application_errors = {}
	_save_hiring_application_draft()
	_render_hiring_application_step()


func _build_application_footer() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if application_step > 0:
		var back := UiKit.button("‹ Quay lại", false, 9)
		back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back.pressed.connect(func() -> void:
			application_step -= 1
			application_errors = {}
			_save_hiring_application_draft()
			_render_hiring_application_step()
		)
		row.add_child(back)
	var save := UiKit.ghost_button("Lưu nháp", 9)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func() -> void:
		_save_hiring_application_draft()
		application_sheet_open = false
		app._close_sheets()
		app.toast("Đã lưu nháp ứng tuyển. Bạn có thể tiếp tục sau.")
	)
	row.add_child(save)
	if application_step < 3:
		var next := UiKit.button("Tiếp tục  ›", true, 9)
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next.pressed.connect(_next_hiring_application_step)
		row.add_child(next)
	else:
		application_submit_button = UiKit.button("Nộp bài & Cọc 200 INK", true, 9)
		application_submit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		application_submit_button.disabled = not ApplicationState.all_acknowledged(application_draft) or app.wallet_state.available_leaf < RecruitmentTypes.CANDIDATE_STAKE_INK
		application_submit_button.pressed.connect(_submit_hiring_application)
		row.add_child(application_submit_button)
	application_footer.add_child(row)


func _next_hiring_application_step() -> void:
	application_errors = ApplicationState.validate_step(application_draft, application_step)
	if not application_errors.is_empty():
		_render_hiring_application_step()
		var first_error := str(application_errors.values()[0])
		app.toast(first_error)
		return
	application_step += 1
	application_errors = {}
	_save_hiring_application_draft()
	_render_hiring_application_step()


func _submit_hiring_application() -> void:
	if application_submitting:
		return
	if store.translator_is_own_story(application_post):
		app.toast(Marketplace.SELF_TRANSLATION_MESSAGE)
		return
	if not ApplicationState.all_acknowledged(application_draft):
		app.toast("Hãy xác nhận đủ ba cam kết.")
		return
	var cert_pair := "%s-vi" % str(application_post.get("code", "en"))
	if TranslatorCertBank.is_open(cert_pair) and not app.translator_cert.can_apply(cert_pair):
		app.toast("Cần chứng chỉ %s ACTIVE để ứng tuyển cặp này. Mở Chứng chỉ Dịch giả để thi." % TranslatorCertTypes.pair_short(cert_pair))
		app.open_translator_cert()
		return
	if not TranslatorCertBank.is_open(cert_pair):
		app.toast("Cặp %s chưa mở đề chứng chỉ trong bản mô phỏng; hồ sơ sẽ chờ bổ sung." % TranslatorCertTypes.pair_short(cert_pair))
	if app.wallet_state.available_leaf < RecruitmentTypes.CANDIDATE_STAKE_INK:
		app.toast("Số dư INK khả dụng chưa đủ 200 INK để đặt cọc ứng tuyển.")
		return
	application_submitting = true
	application_submit_button.disabled = true
	application_submit_button.text = "Đang gửi hồ sơ…"
	await get_tree().create_timer(0.45).timeout
	var post_id := str(application_post.get("id", ""))
	var experience := str(application_draft.get("experience", "Mới bắt đầu"))
	var pace := str(application_draft.get("weekly_chapters", "Linh hoạt"))
	var portfolio := str(application_draft.get("portfolio_url", ""))
	var result: Dictionary = store.translator_submit_hiring_application(post_id, experience, pace, portfolio, application_draft)
	if not bool(result.get("ok", false)):
		application_submitting = false
		app.toast(str(result.get("message", "Không thể gửi hồ sơ ứng tuyển.")))
		_render_hiring_application_step()
		return
	var application: Dictionary = result.get("application", {})
	var application_id := str(application.get("id", ""))
	var stake: Dictionary = app.wallet_state.stake_translator_application(application_id, str(application_post.get("story_title", "")))
	if not bool(stake.get("ok", false)):
		store.translator_remove_unstaked_hiring_application(application_id)
		application_submitting = false
		app.toast(str(stake.get("message", "Không thể khóa cọc ứng tuyển.")))
		_render_hiring_application_step()
		return
	store.translator_mark_hiring_application_staked(application_id)
	var review_session: Dictionary = RecruitmentFlow.start_session(store, app.wallet_state, application_id)
	if not bool(review_session.get("ok", false)):
		app.wallet_state.refund_translator_application(application_id)
		store.translator_cancel_hiring_application(application_id)
		application_submitting = false
		app.toast(str(review_session.get("message", "Không thể mở phiên đánh giá 3 ngày.")))
		_render_hiring_application_step()
		return
	var drafts: Dictionary = store.translator.get("application_drafts", {})
	drafts.erase(post_id)
	store.translator["application_drafts"] = drafts
	store._save()
	_render_application_success(application_id)
	app.toast("Đã nộp hồ sơ %s · cọc 200 INK đang giữ trong ESCROW." % application_id)
func _render_application_success(application_id: String) -> void:
	for child in application_box.get_children():
		child.queue_free()
	for child in application_footer.get_children():
		child.queue_free()
	var card := UiKit.panel(UiKit.OK_SOFT, 16, UiKit.OK, 1, Vector4(16, 18, 16, 18))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var icon := UiKit.label("✓", 30, UiKit.OK, true)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(icon)
	var title := UiKit.label("Hồ sơ đã được gửi", 17, UiKit.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var id_label := UiKit.label("Mã hồ sơ: %s" % application_id, 9, UiKit.OK, true)
	id_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(id_label)
	box.add_child(UiKit.wrap("Trạng thái: Đang đánh giá mù trong 3 ngày (72 giờ). Cọc 200 INK vẫn nằm trong ESCROW, chưa trừ.", 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Khi tác giả chấp nhận: 200 INK được dùng trả công hội đồng bản ngữ. Nếu không được chọn, hồ sơ vào hàng chờ 30 ngày rồi hoàn đủ 200 INK.", 9, UiKit.INK_2))
	application_box.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var home := UiKit.button("Về Trang chủ", false, 9)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.pressed.connect(func() -> void:
		application_sheet_open = false
		app._close_sheets()
		app.show_home()
	)
	row.add_child(home)
	var wallet := UiKit.button("Mở Ví", true, 9)
	wallet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet.pressed.connect(func() -> void:
		application_sheet_open = false
		app._close_sheets()
		app.show_wallet_tab()
	)
	row.add_child(wallet)
	application_footer.add_child(row)

func _tier_hero() -> Control:
	var profile := store.translator_profile()
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(16, 14, 16, 14))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.22))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	box.add_child(UiKit.tracked("HUY HIỆU DỊCH GIẢ XÁC THỰC", 7, UiKit.GOLD_BRIGHT, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(store.translator_tier_name(), 19, UiKit.CREAM, true))
	text.add_child(UiKit.label("Top ngôn ngữ · quyền hiệu đính & lập nhóm dịch", 8, Color(0.97, 0.93, 0.86, 0.62)))
	row.add_child(text)
	var badge := UiKit.panel(Color(0.97, 0.9, 0.78, 0.14), 999, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.5), 1, Vector4(8, 4, 9, 4))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(UiKit.label("★ %d" % int(profile.get("reputation", 0)), 10, UiKit.GOLD_BRIGHT, true))
	row.add_child(badge)
	box.add_child(row)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("TRUYỆN", str(int(profile.get("completed", 0)))))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("CHƯƠNG", str(int(profile.get("chapters", 0)))))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("BỎ DỞ", "%s%%" % _pct(float(profile.get("abandon_rate", 0.0)))))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("ĐIỂM", str(int(profile.get("review_points", 0)))))
	box.add_child(stats)

	var line := HBoxContainer.new()
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(UiKit.label("Uy tín ngôn ngữ", 8, Color(0.97, 0.93, 0.86, 0.6)))
	line.add_child(fill)
	line.add_child(UiKit.label("%d/100" % int(profile.get("reputation", 0)), 8, UiKit.GOLD_BRIGHT))
	box.add_child(line)
	box.add_child(_bar(float(profile.get("reputation", 0)), 100.0, UiKit.GOLD_BRIGHT, 5, Color(1, 1, 1, 0.16)))
	return card


func _project_mini(project: Dictionary) -> Control:
	var done := int(project.get("chapters_done", 0))
	var total := maxi(1, int(project.get("chapters_total", 1)))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	top.add_child(_lang_chip(str(project.get("code", "en"))))
	var title := UiKit.label(str(project.get("story", "")), 12, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(UiKit.badge(str(project.get("status", "")), UiKit.OK if done >= total else UiKit.GOLD, UiKit.OK_SOFT if done >= total else UiKit.WARN_BG))
	box.add_child(top)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(_bar(float(done), float(total), UiKit.ACCENT, 5))
	line.add_child(UiKit.label("%d/%d" % [done, total], 8, UiKit.MUTED))
	box.add_child(line)
	var meta := UiKit.label("%s độc giả · %s · %d ngày khóa" % [MobileUi.followers(int(project.get("readers", 0))), UiKit.money(int(project.get("revenue", 0))), store.translator_project_lock_days(project)], 8, UiKit.MUTED)
	box.add_child(meta)
	var open := UiKit.ghost_button("Mở trình dịch", 9)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void: _open_project(str(project.get("id", ""))))
	box.add_child(open)
	return card


func _earn_mini() -> Control:
	var data: Dictionary = store.translator.get("earnings", {})
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	left.add_child(UiKit.tracked("KHẢ DỤNG", 7, UiKit.MUTED, 1))
	left.add_child(UiKit.label(UiKit.money(int(data.get("available", 0))), 20, UiKit.INK, true))
	top.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 0)
	var month := UiKit.label("+%s" % UiKit.money(int(data.get("month", 0))), 12, UiKit.OK, true)
	month.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(month)
	var cap := UiKit.label("tháng này", 8, UiKit.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(cap)
	top.add_child(right)
	box.add_child(top)
	box.add_child(UiKit.label("Tổng %s · chờ đối soát %s" % [UiKit.money(int(data.get("total", 0))), UiKit.money(int(data.get("pending", 0)))], 8, UiKit.MUTED))
	return card


func _tier_ladder() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 6, 12, 6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var rows := [
		["contributor", "Cộng tác viên", "Xác thực tài khoản · khai báo cặp ngôn ngữ · nộp bản dịch thử"],
		["verified", "Dịch giả Chính thức", "1 truyện được duyệt · 10 chương đạt đánh giá tốt"],
		["lead", "Trưởng nhóm / Hiệu đính", "3 truyện chất lượng cao · uy tín top ngôn ngữ"]
	]
	var current := store.translator_tier()
	var rank := {"contributor": 0, "verified": 1, "lead": 2}
	for row_data in rows:
		var tier := str(row_data[0])
		var reached := int(rank.get(current, -1)) >= int(rank.get(tier, 99))
		var active: bool = tier == current
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var dot := UiKit.panel(UiKit.OK_SOFT if reached else UiKit.PAPER_2, 10, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
		dot.custom_minimum_size = Vector2(20, 20)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mark := UiKit.label("✓" if reached else "·", 9, UiKit.OK if reached else UiKit.MUTED, true)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dot.add_child(mark)
		row.add_child(dot)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.add_child(UiKit.label(str(row_data[1]), 11, UiKit.INK if active else UiKit.INK_2, active))
		var req := UiKit.wrap(str(row_data[2]), 8, UiKit.MUTED)
		text.add_child(req)
		row.add_child(text)
		if active:
			row.add_child(UiKit.badge("HIỆN TẠI", UiKit.ACCENT, UiKit.ACCENT_SOFT))
		var row_wrap := MarginContainer.new()
		row_wrap.add_theme_constant_override("margin_top", 6)
		row_wrap.add_theme_constant_override("margin_bottom", 6)
		row_wrap.add_child(row)
		box.add_child(row_wrap)
		if tier != "lead":
			box.add_child(UiKit.vline(1, UiKit.LINE))
	return card


func _applications(col: VBoxContainer) -> void:
	_waitlist_section(col)
	_my_translations_section(col)
	col.add_child(_head_block("Bản dịch thử của tôi", "Bản dịch thử 500–800 từ đầu Chương 1, ẩn danh với hội đồng đánh giá."))
	var mine: Array = []
	var ids := {}
	for item in store.translator_applications():
		if bool(item.get("is_mine", false)):
			mine.append(item)
			ids[str(item.get("id", ""))] = true
	if mine.is_empty():
		var empty := UiKit.panel(UiKit.PAPER_2, 16, UiKit.LINE, 1, Vector4(14, 14, 14, 14))
		var empty_box := VBoxContainer.new()
		empty_box.add_theme_constant_override("separation", 7)
		empty.add_child(empty_box)
		empty_box.add_child(UiKit.label("Chưa có phiên thử nào", 13, UiKit.INK, true))
		empty_box.add_child(UiKit.wrap("Mở một truyện đang cho phép dịch, chọn ngôn ngữ chưa có người phụ trách và nộp bản dịch thử.", 9, UiKit.MUTED))
		var go := UiKit.button("Tìm truyện để ứng tuyển", true, 10)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: app.show_explore())
		empty_box.add_child(go)
		col.add_child(empty)
	for item in mine:
		col.add_child(_my_application_card_with_target(item))
	col.add_child(_head_row("Lịch sử đã duyệt", "", Callable()))
	var history_count := 0
	for entry in store.translator.get("my_applications", []):
		if ids.has(str(entry.get("id", ""))):
			continue
		history_count += 1
		col.add_child(_history_row(entry))
	if history_count == 0:
		col.add_child(UiKit.wrap("Chưa có bản dịch nào được duyệt.", 9, UiKit.MUTED))
	col.add_child(_note_card("Vì sao ẩn danh?", "Người chấm chỉ thấy mã hồ sơ và nội dung, không thấy tên hay hồ sơ của bạn trong lúc chấm. Điều này chặn vận động chấm hộ và thiên vị."))


func _waitlist_section(col: VBoxContainer) -> void:
	col.add_child(_head_block("Hàng chờ của tôi", "Hồ sơ đã đặt cọc 200 INK · giữ nguyên kết quả đánh giá · tự hoàn đủ 200 INK khi hết 30 ngày."))
	var applications: Array = []
	for entry in store.translator_hiring_applications():
		if bool(entry.get("demo", false)):
			continue
		applications.append(entry)
	if applications.is_empty():
		col.add_child(_note_card("Chưa có đơn ứng tuyển", "Chọn một tin tuyển dụng trong mục Tuyển dụng để tạo hồ sơ gửi tác giả."))
		return
	var waiting := 0
	for application in applications:
		var track: Dictionary = RecruitmentFlow.session_for_application(store, str(application.get("id", "")))
		if str(track.get("status", "")) == RecruitmentTypes.SESSION_WAITLISTED:
			waiting += 1
	if waiting > 0:
		var banner := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(11, 8, 11, 9))
		var banner_box := VBoxContainer.new()
		banner_box.add_theme_constant_override("separation", 3)
		banner.add_child(banner_box)
		banner_box.add_child(UiKit.tracked("%d HỒ SƠ TRONG HÀNG CHỜ 30 NGÀY" % waiting, 7, UiKit.WARN_INK, 1))
		banner_box.add_child(UiKit.wrap("Mỗi ngôn ngữ của tác phẩm chỉ nhận 1 dịch giả. Khi hết 30 ngày, hồ sơ tự rời hàng chờ và 200 INK được hoàn đủ về số dư khả dụng.", 8, UiKit.INK_2))
		col.add_child(banner)
	for application in applications:
		col.add_child(_hiring_application_card(application))


## Khu vực dịch giả: hợp đồng chính thức, tiến độ, doanh thu khóa 90 ngày và
# khiếu nại chất lượng cọc 100 INK. Chỉ đọc dữ liệu đã có, không phát sinh INK.
func _my_translations_section(col: VBoxContainer) -> void:
	col.add_child(_head_block("Bản dịch của tôi", "Tiến độ dịch, doanh thu mở khóa bản dịch khóa 90 ngày và khiếu nại chất lượng với cọc 100 INK."))
	var contracts: Array = RecruitmentFlow.translator_contracts(store)
	var cases: Array = RecruitmentFlow.translator_quality_cases(store)
	var rendered := {}
	var rendered_count := 0
	for contract in contracts:
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		var story_id := str(contract.get("story_id", ""))
		var language := str(contract.get("language", "en"))
		var case_data := _quality_case_for(cases, story_id, language)
		col.add_child(_translation_card(contract, case_data))
		rendered_count += 1
		rendered["contract|%s|%s" % [story_id, language]] = true
		if not case_data.is_empty():
			rendered["case|%s" % str(case_data.get("id", ""))] = true
	for raw in cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if rendered.has("case|%s" % str(case_data.get("id", ""))):
			continue
		col.add_child(_quality_case_card(case_data))
		rendered_count += 1
	if rendered_count == 0:
		col.add_child(_note_card("Chưa có bản dịch chính thức", "Khi được tác giả chọn từ hàng chờ, hợp đồng sẽ xuất hiện ở đây cùng tiến độ, doanh thu khóa 90 ngày và nút khiếu nại chất lượng."))


func _quality_case_for(cases: Array, story_id: String, language: String) -> Dictionary:
	for raw in cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if str(case_data.get("language", "")).to_lower() != language.to_lower():
			continue
		return case_data
	return {}


func _translation_card(contract: Dictionary, case_data: Dictionary) -> Control:
	var story_id := str(contract.get("story_id", ""))
	var language := str(contract.get("language", "en"))
	var now := int(Time.get_unix_time_from_system())
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_chip(language))
	var title := UiKit.label(str(contract.get("story_title", "Bản dịch")), 12, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(_quality_badge(case_data))
	box.add_child(head)
	box.add_child(UiKit.label("Tác giả %s · %s · Chia Tác giả / Dịch giả / Nền tảng: 60 / 30 / 10%%" % [
		str(contract.get("author", "Tác giả InkBay")), RecruitmentTypes.language_name(language)
	], 8, UiKit.MUTED))
	var progress := Portal.case_progress(case_data, store) if not case_data.is_empty() else Portal.progress_for(store, story_id, language)
	box.add_child(UiKit.progress(float(progress.get("pct", 0.0)), 100.0, UiKit.ACCENT, 4))
	box.add_child(UiKit.label("Tiến độ dịch: %s" % str(progress.get("text", "0/0 chương · 0%")), 8, UiKit.INK_2))
	var lock := Portal.translation_lock(app.wallet_vault.translation, story_id, now)
	box.add_child(UiKit.label(_translation_lock_text(lock), 8, UiKit.GOLD, true))
	box.add_child(UiKit.wrap("Doanh thu mở khóa bản dịch chỉ về INK khả dụng khi đủ 90 ngày sạch vi phạm; tip trực tiếp không bị khóa. Không in thêm INK.", 7, UiKit.MUTED))
	box.add_child(_quality_appeal_block(case_data))
	return card


func _quality_case_card(case_data: Dictionary) -> Control:
	var story_id := str(case_data.get("story_id", ""))
	var language := str(case_data.get("language", "en"))
	var now := int(Time.get_unix_time_from_system())
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_chip(language))
	var title := UiKit.label(str(case_data.get("story_title", "Bản dịch")), 12, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(_quality_badge(case_data))
	box.add_child(head)
	box.add_child(UiKit.label("Tác giả %s · %s" % [
		str(case_data.get("author", "Tác giả InkBay")), RecruitmentTypes.language_name(language)
	], 8, UiKit.MUTED))
	var progress := Portal.case_progress(case_data, store)
	box.add_child(UiKit.progress(float(progress.get("pct", 0.0)), 100.0, UiKit.ACCENT, 4))
	box.add_child(UiKit.label("Tiến độ dịch: %s" % str(progress.get("text", "0/0 chương · 0%")), 8, UiKit.INK_2))
	var lock := Portal.translation_lock(app.wallet_vault.translation, story_id, now)
	box.add_child(UiKit.label(_translation_lock_text(lock), 8, UiKit.GOLD, true))
	box.add_child(_quality_appeal_block(case_data))
	return card


func _translation_lock_text(lock: Dictionary) -> String:
	if not bool(lock.get("has_lock", false)):
		return "Doanh thu mở khóa bản dịch đang khóa 90 ngày: chưa có khoản nào cho bộ truyện này."
	var ink := float(lock.get("locked_ink", 0.0))
	return "Doanh thu mở khóa bản dịch đang khóa 90 ngày: %s INK · %s · còn %d ngày" % [
		UiKit.token(ink), Portal.pi_text(ink), int(lock.get("days_left", 0))
	]


func _quality_badge(case_data: Dictionary) -> Control:
	if case_data.is_empty():
		return UiKit.badge("Đang dịch", UiKit.ACCENT, UiKit.ACCENT_SOFT)
	var status := str(case_data.get("status", ""))
	if status == RecruitmentTypes.QUALITY_TERMINATED:
		return UiKit.badge("Hợp đồng đã chấm dứt", UiKit.MUTED, UiKit.PAPER_DEEP)
	if status == RecruitmentTypes.QUALITY_PENDING:
		return UiKit.badge("Tác giả đang xem xét", UiKit.WARN_INK, UiKit.WARN_BG)
	var appeal_state := Portal.appeal_state(case_data)
	if appeal_state == "open":
		return UiKit.badge("Hội đồng đang xét", UiKit.GOLD, UiKit.WARN_BG)
	if appeal_state == "won" or bool(case_data.get("warning_cleared", false)):
		return UiKit.badge("KHÔNG VI PHẠM · đã gỡ cảnh báo", UiKit.OK, UiKit.OK_SOFT)
	if appeal_state == "lost":
		return UiKit.badge("VI PHẠM · giữ cảnh báo", UiKit.WARN_INK, UiKit.WARN_BG)
	return UiKit.badge("Bị cảnh cáo chất lượng", UiKit.WARN_INK, UiKit.WARN_BG)


func _quality_appeal_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	if case_data.is_empty():
		return box
	var status := str(case_data.get("status", ""))
	if status == RecruitmentTypes.QUALITY_PENDING:
		box.add_child(UiKit.wrap("Tác giả đang xem xét báo cáo chất lượng. Chỉ mở khiếu nại sau khi có cảnh cáo.", 8, UiKit.MUTED))
		return box
	if status == RecruitmentTypes.QUALITY_TERMINATED:
		box.add_child(UiKit.wrap("Hợp đồng đã chấm dứt sau kết luận vi phạm. Không hoàn tiền mở chương đã trả.", 8, UiKit.MUTED))
		return box
	if status != RecruitmentTypes.QUALITY_RETAINED:
		return box
	var warn := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(9, 8, 9, 8))
	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 4)
	warn.add_child(wbox)
	wbox.add_child(UiKit.label("Bản dịch bị tố cáo vi phạm", 9, UiKit.WARN_INK, true))
	wbox.add_child(UiKit.label(Portal.case_meta(case_data), 7, UiKit.WARN_INK))
	wbox.add_child(UiKit.wrap(str(case_data.get("note", "")), 8, UiKit.INK_2))
	wbox.add_child(UiKit.wrap("Dịch máy / sơ sài / lệch nghĩa: không hoàn tiền mở chương. Hội đồng gồm độc giả bản ngữ không mang huy hiệu Tác giả hay Dịch giả.", 7, UiKit.MUTED))
	var status_line := Portal.appeal_status_line(case_data)
	if not status_line.is_empty():
		var state := Portal.appeal_state(case_data)
		wbox.add_child(UiKit.label(status_line, 8, UiKit.OK if state == "won" else (UiKit.WARN_INK if state == "lost" else UiKit.GOLD)))
	var appeal: Dictionary = case_data.get("appeal", {})
	if appeal.is_empty():
		var reason := Portal.appeal_reason(case_data, app.wallet_state.available_leaf)
		var appeal_button := UiKit.button("Khiếu nại ngay (Cọc 100 INK)", true, 9)
		appeal_button.custom_minimum_size = Vector2(0, 34)
		appeal_button.disabled = not reason.is_empty()
		appeal_button.pressed.connect(func() -> void: _open_quality_appeal(case_data))
		wbox.add_child(appeal_button)
		if not reason.is_empty():
			wbox.add_child(UiKit.label(reason, 7, UiKit.MUTED))
	box.add_child(warn)
	return box


## Sheet khiếu nại chất lượng: hiển thị báo cáo, hội đồng bản ngữ, điều khoản
# cọc 100 INK và ghi chú trước khi khóa đúng 100 INK từ số dư khả dụng.
func _open_quality_appeal(case_data: Dictionary) -> void:
	var case_id := str(case_data.get("id", ""))
	var language := str(case_data.get("language", "en"))
	var reason := Portal.appeal_reason(case_data, app.wallet_state.available_leaf)
	var sheet: Dictionary = app.open_sheet("Khiếu nại chất lượng · Cọc 100 INK", 780.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.tracked("HỘI ĐỒNG ĐỘC GIẢ BẢN NGỮ · KHÔNG HUY HIỆU", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label(str(case_data.get("story_title", "Bản dịch")), 16, UiKit.INK, true))
	box.add_child(UiKit.label("%s · Chương %d · %s" % [
		RecruitmentTypes.language_name(language), int(case_data.get("chapter_index", 0)), str(case_data.get("translator", ""))
	], 8, UiKit.MUTED))
	var note_card := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var note_box := VBoxContainer.new()
	note_box.add_theme_constant_override("separation", 3)
	note_card.add_child(note_box)
	note_box.add_child(UiKit.label(Portal.case_meta(case_data), 7, UiKit.WARN_INK))
	note_box.add_child(UiKit.wrap(str(case_data.get("note", "")), 8, UiKit.INK_2))
	note_box.add_child(UiKit.wrap("Quyết định của tác giả: %s" % str(case_data.get("decision_note", "Giữ hợp đồng kèm cảnh cáo.")), 7, UiKit.MUTED))
	box.add_child(note_card)
	box.add_child(UiKit.tracked("HỘI ĐỒNG XÉT KHIẾU NẠI", 7, UiKit.ACCENT, 1))
	for member in Portal.council_for(language):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_label := UiKit.label(str(member.get("name", "")), 9, UiKit.INK, true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(UiKit.badge("%s · không huy hiệu" % str(member.get("role", "Độc giả bản ngữ")), UiKit.OK, UiKit.OK_SOFT))
		box.add_child(row)
	box.add_child(UiKit.wrap(Portal.appeal_terms(), 8, UiKit.INK_2))
	box.add_child(UiKit.label("INK khả dụng hiện tại: %s INK · %s" % [
		UiKit.token(app.wallet_state.available_leaf), Portal.pi_text(app.wallet_state.available_leaf)
	], 8, UiKit.ACCENT, true))
	if not reason.is_empty():
		box.add_child(UiKit.label(reason, 8, UiKit.WARN_INK))
	box.add_child(UiKit.label("Ghi chú gửi hội đồng (tối thiểu 12 ký tự)", 8, UiKit.MUTED))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 96)
	note.placeholder_text = "Nêu đoạn cần đối chiếu, cách xử lý xưng hô và lý do bản dịch không vi phạm…"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.add_theme_font_override("font", UiKit.ui_font())
	note.add_theme_font_size_override("font_size", 10)
	box.add_child(note)
	var error := UiKit.label("", 8, UiKit.WARN_INK)
	error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(error)
	var submit := UiKit.button("Gửi khiếu nại & giữ 100 INK", true, 10)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.disabled = not reason.is_empty()
	submit.pressed.connect(func() -> void:
		var result: Dictionary = RecruitmentFlow.file_translator_appeal(store, app.wallet_state, case_id, note.text)
		if not bool(result.get("ok", false)):
			error.text = str(result.get("message", "Không gửi được khiếu nại."))
			return
		app.refresh_wallet()
		app._close_sheets()
		_render()
		app.toast(str(result.get("message", "Đã gửi khiếu nại và giữ cọc 100 INK.")))
	)
	sheet["footer"].add_child(submit)


func _hiring_application_card(application: Dictionary) -> Control:
	var application_id := str(application.get("id", ""))
	var session: Dictionary = RecruitmentFlow.session_for_application(store, application_id)
	var status_key := str(session.get("status", ""))
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_child(_lang_chip(str(application.get("lang", "en"))))
	var title := UiKit.label(str(application.get("story_title", "Vị trí dịch giả")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	row.add_child(_application_status_badge(session, application))
	box.add_child(row)
	box.add_child(UiKit.label("Tác giả %s · Chia %d%% · %s" % [str(application.get("author", "Tác giả InkBay")), int(application.get("revenue_share", 0)), str(application.get("pace", "Linh hoạt"))], 8, UiKit.MUTED))
	box.add_child(UiKit.label(_application_deposit_line(session, application), 8, _application_deposit_color(session)))
	if status_key == RecruitmentTypes.SESSION_WAITLISTED:
		var countdown := UiKit.label("", 9, UiKit.WARN_INK, true)
		recruitment_countdown_labels.append({"label": countdown, "expires_at": int(session.get("waitlist_until", 0)), "prefix": "Còn "})
		box.add_child(countdown)
		box.add_child(UiKit.wrap("Nếu dịch giả được nhận dừng hợp tác, tác giả có thể gọi bạn thay thế trong 30 ngày này.", 8, UiKit.MUTED))
		box.add_child(_session_evaluation_card(session))
	elif status_key == RecruitmentTypes.SESSION_REVIEWING:
		var review_left := UiKit.label("", 8, UiKit.MUTED)
		recruitment_countdown_labels.append({"label": review_left, "expires_at": int(session.get("expires_at", 0)), "prefix": "Hội đồng chấm xong sau "})
		box.add_child(review_left)
	elif status_key == RecruitmentTypes.SESSION_ACCEPTED:
		box.add_child(UiKit.wrap("Bạn được chọn cho ngôn ngữ này. 200 INK cọc đã khấu trừ vĩnh viễn để trả công hội đồng đánh giá. Huy hiệu Dịch giả đã gắn: khóa bỏ phiếu kiểm duyệt/thẩm định ngôn ngữ và tự stake vào tác phẩm này; doanh thu mở khóa bản dịch khóa 90 ngày, tip trực tiếp dùng ngay. Vi phạm chất lượng dịch về sau không được hoàn tiền mở chương và được gửi tác giả xem xét chấm dứt hợp đồng.", 8, UiKit.OK))
	elif status_key == RecruitmentTypes.SESSION_EXPIRED:
		var expired_text := "Đã hết 30 ngày hàng chờ. 200 INK đã được hoàn đủ về số dư khả dụng và ghi nhận trên Ví." if bool(application.get("deposit_refunded", true)) else "Đã hết 30 ngày hàng chờ. Hồ sơ mô phỏng này không giữ cọc nên không có khoản hoàn."
		box.add_child(UiKit.wrap(expired_text, 8, UiKit.OK))
	elif status_key == RecruitmentTypes.SESSION_REJECTED:
		box.add_child(UiKit.wrap("Tác giả không chọn hồ sơ này. Cọc 200 INK đã được hoàn đủ về số dư khả dụng.", 8, UiKit.MUTED))
	var intro := UiKit.wrap(str(application.get("introduction", "")), 8, UiKit.INK_2)
	intro.max_lines_visible = 3
	box.add_child(intro)
	if status_key.is_empty() and str(application.get("status", "")) == "Chờ tác giả xem hồ sơ":
		var withdraw := UiKit.ghost_button("Rút đơn & hoàn cọc", 8)
		withdraw.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		withdraw.pressed.connect(func() -> void: _confirm_withdraw_hiring_application(application_id))
		box.add_child(withdraw)
	return card


## Kết quả đánh giá của hội đồng bản ngữ được giữ nguyên khi hồ sơ chuyển
# sang hàng chờ 30 ngày: không yêu cầu đánh giá lại hay làm lại bài test.
func _session_evaluation_card(session: Dictionary) -> Control:
	var summary := Portal.evaluation_summary(session)
	var card := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.tracked("KẾT QUẢ ĐÁNH GIÁ ĐÃ LƯU · GIỮ NGUYÊN", 7, UiKit.ACCENT, 1))
	if not bool(summary.get("has_evaluation", false)):
		box.add_child(UiKit.wrap("Chưa có phiếu đánh giá hợp lệ cho hồ sơ này. Kết quả sẽ được giữ nguyên ngay khi hội đồng chốt phiên.", 8, UiKit.MUTED))
		return card
	box.add_child(UiKit.label("Điểm %s · %d phiếu hợp lệ · không cần đánh giá lại" % [
		str(summary.get("score_text", "")), int(summary.get("reviewers", 0))
	], 9, UiKit.INK, true))
	box.add_child(UiKit.label("Sát nghĩa %s · Tự nhiên %s · Xưng hô %s · Không dịch máy %s" % [
		_score_text(float(summary.get("fidelity", 0.0))),
		_score_text(float(summary.get("naturalness", 0.0))),
		_score_text(float(summary.get("voice", 0.0))),
		_score_text(float(summary.get("no_machine", 0.0)))
	], 8, UiKit.INK_2))
	var comments: Array = summary.get("comments", [])
	for raw in comments:
		box.add_child(UiKit.wrap("“%s”" % str(raw), 7, UiKit.MUTED))
	var sample := Portal.sample_excerpt(session)
	if not sample.is_empty():
		box.add_child(UiKit.wrap("Bài test đã nộp: %s" % sample, 7, UiKit.MUTED))
	return card


func _score_text(value: float) -> String:
	return "%s/5" % UiKit.token(value)


func _application_status_badge(session: Dictionary, application: Dictionary) -> Control:
	match str(session.get("status", "")):
		RecruitmentTypes.SESSION_REVIEWING:
			return UiKit.badge("Đang đánh giá", UiKit.GOLD, UiKit.WARN_BG)
		RecruitmentTypes.SESSION_WAITING_AUTHOR:
			return UiKit.badge("Chờ tác giả duyệt", UiKit.ACCENT, UiKit.ACCENT_SOFT)
		RecruitmentTypes.SESSION_ACCEPTED:
			return UiKit.badge("Được nhận · Đã dùng 200 INK", UiKit.OK, UiKit.OK_SOFT)
		RecruitmentTypes.SESSION_WAITLISTED:
			return UiKit.badge("Trong hàng chờ · còn %d ngày" % RecruitmentFlow.waitlist_days_left(session), UiKit.WARN_INK, UiKit.WARN_BG)
		RecruitmentTypes.SESSION_EXPIRED:
			var expired_badge := "Hết 30 ngày · đã hoàn 200 INK" if bool(application.get("deposit_refunded", true)) else "Hết 30 ngày · không giữ cọc"
			return UiKit.badge(expired_badge, UiKit.MUTED, UiKit.PAPER_DEEP)
		RecruitmentTypes.SESSION_REJECTED:
			return UiKit.badge("Bị từ chối · đã hoàn 200 INK", UiKit.MUTED, UiKit.PAPER_DEEP)
	return UiKit.badge(str(application.get("status", "Đang xử lý")), UiKit.GOLD, UiKit.WARN_BG)


func _application_deposit_line(session: Dictionary, application: Dictionary) -> String:
	var experience := str(application.get("experience", ""))
	var status_key := str(session.get("status", ""))
	if status_key == RecruitmentTypes.SESSION_ACCEPTED:
		return "%s · Đã khấu trừ 200 INK để trả công đánh giá" % experience
	if status_key == RecruitmentTypes.SESSION_REJECTED or status_key == RecruitmentTypes.SESSION_EXPIRED:
		if bool(application.get("deposit_refunded", true)):
			return "%s · Đã hoàn đủ 200 INK về số dư khả dụng" % experience
		return "%s · Hồ sơ mô phỏng · không giữ cọc" % experience
	if status_key.is_empty() and not bool(application.get("stake_locked", false)):
		return "%s · chưa đặt cọc" % experience
	return "%s · 200 INK đang giữ trong ESCROW" % experience


func _application_deposit_color(session: Dictionary) -> Color:
	var status_key := str(session.get("status", ""))
	if status_key == RecruitmentTypes.SESSION_ACCEPTED:
		return UiKit.MUTED
	if status_key == RecruitmentTypes.SESSION_REJECTED or status_key == RecruitmentTypes.SESSION_EXPIRED:
		return UiKit.OK
	return UiKit.ACCENT


func _confirm_withdraw_hiring_application(application_id: String) -> void:
	var sheet: Dictionary = app.open_sheet("Rút hồ sơ ứng tuyển?", 360.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Yêu cầu sẽ được đánh dấu đã rút và 200 INK đang cọc sẽ trở lại số dư khả dụng.", 10, UiKit.INK_2))
	var confirm := UiKit.button("Rút đơn và hoàn 200 INK", true, 10)
	confirm.custom_minimum_size = Vector2(0, 40)
	confirm.pressed.connect(func() -> void:
		if not store.translator_cancel_hiring_application(application_id):
			app.toast("Không thể rút hồ sơ này.")
			return
		app.wallet_state.refund_translator_application(application_id)
		app._close_sheets()
		_select("applications")
		app.toast("Đã rút hồ sơ · cọc 200 INK được hoàn")
	)
	sheet["footer"].add_child(confirm)


func _my_application_card(item: Dictionary) -> Control:
	var status := str(item.get("status", "reviewing"))
	var count := int(item.get("review_count", 0))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	var title := UiKit.label(str(item.get("story_title", "")), 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	var fg := UiKit.WARN_INK
	var bg := UiKit.WARN_BG
	var label_text := "Đang thẩm định"
	if status == "ready":
		fg = UiKit.ACCENT
		bg = UiKit.ACCENT_SOFT
		label_text = "Chờ tác giả"
	elif status == "approved":
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
		label_text = "Đã duyệt"
	elif status == "rejected":
		fg = UiKit.MUTED
		bg = UiKit.PAPER_DEEP
		label_text = "Từ chối"
	top.add_child(UiKit.badge(label_text, fg, bg))
	box.add_child(top)
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(str(item.get("lang", "en")), str(item.get("lang", "")).to_upper())))
	box.add_child(UiKit.label("%s → %s · ẩn danh %s" % ["Tiếng Việt", lang_name, str(item.get("anonymous_id", "—"))], 8, UiKit.MUTED))

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(_bar(float(count), 10.0, UiKit.GOLD if count < 10 else UiKit.OK, 5))
	line.add_child(UiKit.label("%d/10 lượt hợp lệ" % count, 8, UiKit.MUTED))
	box.add_child(line)
	if count > 0:
		box.add_child(UiKit.label("Cộng đồng %s/5 · thuật ngữ %d%% · %d cảnh báo dịch máy" % [_pct(float(item.get("community_score", 0.0))), int(item.get("glossary_pct", 0)), int(item.get("machine_flags", 0))], 8, UiKit.INK_2))
	if status == "reviewing":
		box.add_child(UiKit.label("Còn %d giờ · tự chốt khi đủ 10 lượt hoặc hết 48 giờ (tối thiểu 3 lượt)" % _hours_left(int(item.get("expires_at", 0))), 8, UiKit.MUTED))
	elif status == "ready":
		box.add_child(UiKit.label("Đã đủ điều kiện · Thẻ thẩm định đã gửi tác giả %s" % str(item.get("author", "")), 9, UiKit.ACCENT))
	elif status == "approved":
		box.add_child(UiKit.label("Đã cấp quyền dịch · bản thử đã hợp nhất vào Chương 1", 9, UiKit.OK))
	return card


func _my_application_card_with_target(item: Dictionary) -> Control:
	var card := _my_application_card(item)
	var target := int(item.get("requested_reviews", REVIEWER_TARGET))
	_update_review_target_labels(card, target)
	return card


func _update_review_target_labels(node: Node, target: int) -> void:
	if node is Label:
		node.text = node.text.replace("/10", "/%d" % target).replace("10 lượt", "%d lượt" % target)
	if node is ProgressBar and is_equal_approx(node.max_value, 10.0):
		node.max_value = float(target)
	for child in node.get_children():
		_update_review_target_labels(child, target)


func _history_row(entry: Dictionary) -> Control:
	var row := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(_lang_chip(str(entry.get("lang", "en"))))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(str(entry.get("story", "")), 11, UiKit.INK, true))
	text.add_child(UiKit.label("%d chương · %s · %s" % [int(entry.get("chapters", 0)), str(entry.get("at", "")), str(entry.get("author", ""))], 8, UiKit.MUTED))
	box.add_child(text)
	box.add_child(UiKit.label("★ %s" % _pct(float(entry.get("score", 0.0))), 10, UiKit.GOLD))
	return row


func _note_card(title: String, body: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.tracked(title.to_upper(), 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap(body, 9, UiKit.INK_2))
	return card


func _head_block(title: String, meta: String = "") -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(UiKit.label(title, 19, UiKit.INK, true))
	if not meta.is_empty():
		box.add_child(UiKit.wrap(meta, 9, UiKit.MUTED))
	return box


func _head_row(title: String, action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label(title, 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	if not action.is_empty() and callback.is_valid():
		var button := UiKit.ghost_button(action, 9)
		button.add_theme_color_override("font_color", UiKit.ACCENT)
		button.pressed.connect(callback)
		row.add_child(button)
	return row


func _dark_stat(title: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var v := UiKit.label(value, 17, UiKit.CREAM, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	var l := UiKit.tracked(title, 6, UiKit.GOLD_BRIGHT, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _dark_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(0.96, 0.92, 0.85, 0.16)
	rule.custom_minimum_size = Vector2(1, 24)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rule


func _bar(value: float, max_value: float, color: Color, height: int = 5, track: Color = Color("#ece2d1")) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.max_value = maxf(1.0, max_value)
	bar.value = clampf(value, 0.0, max_value)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UiKit.box(track, int(height / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	bar.add_theme_stylebox_override("fill", UiKit.box(color, int(height / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	return bar


func _lang_chip(code: String) -> Control:
	var chip := UiKit.panel(UiKit.PAPER_2, 7, UiKit.LINE, 1, Vector4(7, 3, 7, 3))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(UiKit.label(str(LANG_NAMES.get(code, code.to_upper())), 8, UiKit.INK_2))
	return chip


func _hours_left(ts: int) -> int:
	return maxi(0, int(ceil(float(ts - int(Time.get_unix_time_from_system())) / 3600.0)))


func _pct(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


func _native_country_name(language: String, country_code: String) -> String:
	for country in store.translator_native_countries(language):
		if str(country.get("code", "")) == country_code:
			return str(country.get("name", country_code))
	return country_code


func _review_center(col: VBoxContainer) -> void:
	app.process_review_runtime()
	col.add_child(_head_block("Đánh giá bản dịch", "Xác thực ngôn ngữ bản ngữ một lần, sau đó nhận lời mời chấm bản dịch ẩn danh."))
	col.add_child(_recruitment_review_panel())
	col.add_child(_native_reviewer_gate())
	var reviewer_status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	if not bool(reviewer_status.get("eligible", false)):
		col.add_child(_native_reviewer_onboarding())
		return
	col.add_child(_review_pipeline())
	col.add_child(_review_quota_card())
	if not review_result.is_empty():
		col.add_child(_native_review_result_card())

	var open_count := 0
	var queue := store.translator_review_queue()
	open_count = queue.size()
	col.add_child(_head_row("Hàng chờ đúng ngôn ngữ · %d" % open_count, "Làm mới", func() -> void: _render()))
	for item in queue:
		col.add_child(_native_review_card(item))
	if open_count == 0:
		col.add_child(_note_card("Không còn bản chờ bạn", "Bản dịch mới sẽ xuất hiện khi có ứng viên nộp cho ngôn ngữ bạn đã khai báo. Lượt đánh giá làm mới mỗi ngày."))
	col.add_child(UiKit.wrap("Lời mời được gửi riêng theo ngôn ngữ bản ngữ. Điểm và nhận xét của người khác bị ẩn cho tới khi bạn gửi đánh giá; tối đa 5 lượt/ngày.", 8, UiKit.MUTED))


func _recruitment_review_panel() -> Control:
	recruitment_countdown_labels = []
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("HỘI ĐỒNG TUYỂN DỊCH GIẢ · 72 GIỜ", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label("Kiểm duyệt mù bản dịch thử", 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chỉ người đã xác thực ngôn ngữ bản địa mới nhận lời mời. Tên ứng viên, bút danh, ví, truyện và ý kiến của người chấm khác đều được ẩn.", 8, UiKit.MUTED))
	var conflict := str(store.reviewer_conflict_reason())
	if not conflict.is_empty():
		box.add_child(UiKit.badge("KHÓA DO XUNG ĐỘT LỢI ÍCH", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap(conflict, 8, UiKit.WARN_INK))
	var language_row := HFlowContainer.new()
	language_row.add_theme_constant_override("h_separation", 5)
	language_row.add_theme_constant_override("v_separation", 5)
	for language in [["en", "Tiếng Anh"], ["ja", "Tiếng Nhật"], ["ko", "Tiếng Hàn"], ["fr", "Tiếng Pháp"], ["zh", "Tiếng Trung"]]:
		var code := str(language[0])
		var label_text := str(language[1])
		var chip := UiKit.chip(label_text, native_language == code, 8)
		chip.pressed.connect(func() -> void:
			native_language = code
			var identity: Dictionary = store.translator_reviewer_status(code)
			native_country = str(identity.get("native_country", ""))
			_render()
		)
		language_row.add_child(chip)
	box.add_child(language_row)
	var status: Dictionary = store.translator_reviewer_status(native_language)
	var verified: bool = native_language in status.get("verified", [])
	var status_row := HBoxContainer.new()
	status_row.add_child(UiKit.label("%s · Trust Score %d" % [RecruitmentTypes.language_name(native_language), int(status.get("trust_score", 0))], 8, UiKit.INK_2))
	status_row.add_child(UiKit.spacer())
	status_row.add_child(UiKit.badge("ĐÃ XÁC THỰC" if verified else "CHƯA XÁC THỰC", UiKit.OK if verified else UiKit.WARN_INK, UiKit.OK_SOFT if verified else UiKit.WARN_BG))
	box.add_child(status_row)
	if verified:
		box.add_child(UiKit.wrap("Ngôn ngữ đã được xác thực qua quy trình thật; chế độ mô phỏng không thể ghi đè kết quả này.", 8, UiKit.OK))
	var tasks := RecruitmentFlow.reviewer_tasks(store, native_language)
	box.add_child(UiKit.label("Lời mời phù hợp · %d" % tasks.size(), 10, UiKit.INK, true))
	if not verified:
		box.add_child(UiKit.wrap("Hoàn thành xác thực ngôn ngữ bản địa để xem nhiệm vụ được phân ngẫu nhiên.", 8, UiKit.MUTED))
	elif tasks.is_empty():
		box.add_child(UiKit.wrap("Hiện chưa có phiên tuyển dụng đang mở cho ngôn ngữ này.", 8, UiKit.MUTED))
	else:
		for task in tasks:
			box.add_child(_recruitment_task_card(task))
	return card


func _recruitment_task_card(task: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_child(UiKit.label("Nhiệm vụ bản dịch ẩn danh", 9, UiKit.INK, true))
	top.add_child(UiKit.spacer())
	var countdown := UiKit.label("CÒN %s" % _recruitment_time_left(int(task.get("expires_at", 0))), 7, UiKit.WARN_INK, true)
	top.add_child(countdown)
	recruitment_countdown_labels.append({"label": countdown, "expires_at": int(task.get("expires_at", 0))})
	box.add_child(top)
	box.add_child(UiKit.label("%s · %s · Bể hiện tại %s INK" % [str(task.get("language_name", "")), str(task.get("genre", "Văn học")), UiKit.token(float(task.get("pool_leaf", RecruitmentTypes.CANDIDATE_STAKE_INK)))], 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Nhận suất sẽ khóa 1 INK. Điểm và bình luận của hội đồng vẫn được giữ kín đến khi hết 72 giờ.", 8, UiKit.INK_2))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var session_id := str(task.get("session_id", ""))
	var invited := str(task.get("assignment_status", "")) == "invited"
	var action := UiKit.button("Nhận suất · cọc 1 INK" if invited else "Tiếp tục đánh giá", true, 8)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.pressed.connect(func() -> void: _open_recruitment_review(session_id, invited))
	actions.add_child(action)
	box.add_child(actions)
	return card


func _open_recruitment_review(session_id: String, needs_acceptance: bool) -> void:
	if needs_acceptance:
		var result: Dictionary = RecruitmentFlow.accept_review(store, app.wallet_state, session_id)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể nhận suất.")))
			_render()
			return
		app.toast("Đã khóa cọc 1 INK · thời hạn 72 giờ.")
	var session := RecruitmentFlow.task_by_session(store, session_id)
	if session.is_empty():
		app.toast("Phiên đánh giá không còn hoạt động.")
		_render()
		return
	var sheet: Dictionary = app.open_sheet("Đánh giá mù · 72 giờ", 755.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.badge("ẨN DANH HAI CHIỀU · %s" % RecruitmentTypes.language_name(str(session.get("target_language", ""))), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	body.add_child(UiKit.wrap("Không hiển thị tên người dịch, ví, tên truyện hoặc đánh giá của người khác. Cọc 1 INK được chốt sau 72 giờ.", 8, UiKit.MUTED))
	var countdown := UiKit.label("Còn %s" % _recruitment_time_left(int(session.get("expires_at", 0))), 9, UiKit.WARN_INK, true)
	body.add_child(countdown)
	recruitment_countdown_labels.append({"label": countdown, "expires_at": int(session.get("expires_at", 0))})
	body.add_child(_recruitment_text_panel("ĐOẠN VĂN GỐC", str(session.get("sample_source", ""))))
	body.add_child(_recruitment_text_panel("BẢN DỊCH THỬ", str(session.get("sample_translation", ""))))
	body.add_child(UiKit.wrap("Chấm đủ bốn tiêu chí 1–5 sao: sát nghĩa, tự nhiên, đúng xưng hô/sắc thái và không dịch máy.", 8, UiKit.MUTED))
	var scores := {}
	for criterion in RecruitmentTypes.REVIEW_CRITERIA:
		var key := str(criterion.get("key", ""))
		var control := _recruitment_score_control(str(criterion.get("label", key)), 4)
		scores[key] = control["spin"]
		body.add_child(control["row"])
	var decision := OptionButton.new()
	decision.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for label in RecruitmentTypes.REVIEW_DECISIONS:
		decision.add_item(label)
	decision.select(0)
	decision.add_theme_font_override("font", UiKit.ui_font())
	decision.add_theme_font_size_override("font_size", 9)
	decision.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 8, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	body.add_child(UiKit.label("Kết luận", 8, UiKit.MUTED))
	body.add_child(decision)
	var comment := TextEdit.new()
	comment.placeholder_text = "Nêu căn cứ cụ thể về nghĩa và văn phong (tối thiểu 20 ký tự)…"
	comment.custom_minimum_size = Vector2(0, 76)
	comment.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	comment.add_theme_font_override("font", UiKit.ui_font())
	comment.add_theme_font_size_override("font_size", 9)
	comment.add_theme_color_override("font_color", UiKit.INK_2)
	comment.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 7, 9, 7)))
	comment.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(9, 7, 9, 7)))
	body.add_child(comment)
	var submit := UiKit.button("Gửi đánh giá độc lập", true, 10)
	submit.pressed.connect(func() -> void:
		var score_values := {}
		for key in scores.keys():
			score_values[key] = float(scores[key].value)
		var result: Dictionary = RecruitmentFlow.submit_review(store, session_id, score_values, str(RecruitmentTypes.REVIEW_DECISIONS[decision.selected]), comment.text)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Chưa gửi được đánh giá.")))
			return
		app._close_sheets()
		app.toast(str(result.get("message", "Đã gửi đánh giá.")))
		_render()
	)
	footer.add_child(submit)


func _recruitment_score_control(title: String, initial: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_child(UiKit.label(title, 9, UiKit.INK_2))
	row.add_child(UiKit.spacer())
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = 5
	spin.step = 1
	spin.value = initial
	spin.custom_minimum_size = Vector2(84, 32)
	row.add_child(spin)
	return {"row": row, "spin": spin}


func _recruitment_text_panel(title: String, text: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 6, UiKit.MUTED, 1))
	var label := UiKit.wrap(text, 9, UiKit.INK_2)
	label.custom_minimum_size = Vector2(0, 70)
	box.add_child(label)
	return card


func _recruitment_time_left(timestamp: int) -> String:
	var seconds := maxi(0, timestamp - int(Time.get_unix_time_from_system()))
	var days := floori(float(seconds) / 86400.0)
	var hours := floori(float(seconds % 86400) / 3600.0)
	var minutes := floori(float(seconds % 3600) / 60.0)
	return "%dd %02dh %02dm" % [days, hours, minutes]


func _update_recruitment_countdowns() -> void:
	for entry in recruitment_countdown_labels:
		var label: Label = entry.get("label") as Label
		if is_instance_valid(label):
			label.text = "%s%s" % [str(entry.get("prefix", "Còn ")), _recruitment_time_left(int(entry.get("expires_at", 0)))]


func _native_reviewer_gate() -> Control:
	var status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	var verified: bool = native_language in status.get("verified", [])
	var card := UiKit.panel(UiKit.PINE, 15, Color(0.8, 0.7, 0.45, 0.3), 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var title := HBoxContainer.new()
	title.add_child(UiKit.label("Tư cách người đánh giá bản ngữ", 12, UiKit.CREAM, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(fill)
	var status_text := "ĐÃ XÁC THỰC VĨNH VIỄN" if verified else ("ĐỦ ĐIỀU KIỆN" if bool(status.get("eligible", false)) else "CHƯA XÁC THỰC")
	title.add_child(UiKit.badge(status_text, UiKit.OK if verified else UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.12)))
	box.add_child(title)
	box.add_child(UiKit.label("Trust Score %d/%d tối thiểu · %d cờ thiếu trách nhiệm" % [int(status.get("trust_score", 0)), int(status.get("trust_min", 70)), int(status.get("careless_flags", 0))], 8, Color(0.95, 0.92, 0.84, 0.75)))
	var language_row := HBoxContainer.new()
	language_row.add_theme_constant_override("separation", 5)
	for item in [["en", "English"], ["ja", "日本語"]]:
		var code := str(item[0])
		var label_text := str(item[1])
		var active := code == native_language
		var chip := UiKit.chip(label_text + (" ✓" if code in status.get("verified", []) else ""), active, 8)
		chip.pressed.connect(func() -> void:
			native_language = code
			var saved_status: Dictionary = store.translator_reviewer_status(code)
			native_country = str(saved_status.get("native_country", ""))
			if native_country.is_empty():
				var options: Array = store.translator_native_countries(code)
				native_country = str(options[0].get("code", "")) if not options.is_empty() else ""
			native_answers = [-1, -1, -1]
			_render()
		)
		language_row.add_child(chip)
	box.add_child(language_row)
	var country_row := HBoxContainer.new()
	country_row.add_theme_constant_override("separation", 8)
	country_row.add_child(UiKit.label("Quốc gia bản ngữ", 8, Color(0.95, 0.92, 0.84, 0.75)))
	var country_select := OptionButton.new()
	country_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	country_select.add_theme_stylebox_override("normal", UiKit.box(Color(1, 1, 1, 0.1), 8, Color(1, 1, 1, 0.18), 1, Vector4(7, 4, 7, 4)))
	country_select.add_theme_color_override("font_color", UiKit.CREAM)
	country_select.add_theme_font_override("font", UiKit.ui_font())
	country_select.add_theme_font_size_override("font_size", 8)
	var country_options: Array = store.translator_native_countries(native_language)
	var selected_index := 0
	for i in country_options.size():
		var country: Dictionary = country_options[i]
		country_select.add_item(str(country.get("name", country.get("code", ""))))
		if str(country.get("code", "")) == native_country:
			selected_index = i
	country_select.selected = selected_index
	country_select.disabled = native_language in status.get("declared", [])
	country_select.item_selected.connect(func(index: int) -> void:
		if index < country_options.size():
			native_country = str(country_options[index].get("code", ""))
			native_answers = [-1, -1, -1]
			_render()
	)
	country_row.add_child(country_select)
	box.add_child(country_row)
	return card


func _native_reviewer_onboarding() -> Control:
	var status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var declared: Array = status.get("declared", [])
	var verified: Array = status.get("verified", [])
	var assessment: Dictionary = status.get("assessment", {})
	if native_language in verified:
		box.add_child(UiKit.badge("Đã xác thực vĩnh viễn · %s" % str(LANG_NAMES.get(native_language, native_language)), UiKit.OK, UiKit.OK_SOFT))
		box.add_child(UiKit.wrap("Kết quả xác thực được bảo lưu vĩnh viễn. Không cần làm lại bài kiểm tra; tư cách nhận nhiệm vụ vẫn cần Trust Score đạt chuẩn và không có cờ vi phạm.", 9, UiKit.MUTED))
		return card
	if native_language not in declared:
		box.add_child(UiKit.label("1 · Khai báo ngôn ngữ và quốc gia", 12, UiKit.INK, true))
		box.add_child(UiKit.wrap("Bài xác thực sẽ được gửi ngẫu nhiên cho những người đã xác thực cùng ngôn ngữ và quốc gia để đánh giá chéo.", 9, UiKit.MUTED))
		var country_name := native_country
		for country in store.translator_native_countries(native_language):
			if str(country.get("code", "")) == native_country:
				country_name = str(country.get("name", native_country))
		var declare := UiKit.button("Khai báo %s · %s" % [str(LANG_NAMES.get(native_language, native_language)), country_name], true, 10)
		declare.pressed.connect(func() -> void:
			var result: Dictionary = store.translator_declare_native_language(native_language, native_country)
			app.toast(str(result.get("message", "Đã lưu lựa chọn.")))
			_render()
		)
		box.add_child(declare)
		return card
	if str(assessment.get("status", "")) == "pending":
		var assigned_ids: Array = assessment.get("reviewer_ids", [])
		box.add_child(UiKit.label("2 · Đang chờ đánh giá chéo", 12, UiKit.INK, true))
		box.add_child(UiKit.wrap("Bài xác thực đã được phân ngẫu nhiên cho %d người đánh giá cùng quốc gia (%s). Cần ít nhất %d phiếu đồng thuận. Danh tính người đánh giá được ẩn." % [assigned_ids.size(), _native_country_name(native_language, native_country), int(assessment.get("required_approvals", 3))], 9, UiKit.MUTED))
		var peer_labels: Array[String] = []
		for i in assigned_ids.size():
			peer_labels.append("Người bản ngữ %02d" % (i + 1))
		box.add_child(UiKit.label("Nhóm được phân công: %s" % ", ".join(peer_labels), 8, UiKit.ACCENT))
		return card
	if str(assessment.get("status", "")) == "failed":
		box.add_child(UiKit.badge("Đợt đánh giá trước chưa đạt", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Bạn có thể ôn lại bài đọc hiểu và gửi lại để được một nhóm người bản ngữ cùng quốc gia đánh giá ngẫu nhiên.", 9, UiKit.MUTED))
	box.add_child(UiKit.label("2 · Bài xác thực đọc hiểu", 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Trust Score cần đạt ít nhất %d và không có cờ đánh giá thiếu trách nhiệm. Kết quả đạt được sẽ được bảo lưu vĩnh viễn." % int(status.get("trust_min", 70)), 9, UiKit.MUTED))
	var questions: Array = store.translator_reviewer_quiz(native_language)
	for i in questions.size():
		var question_index := i
		var question: Dictionary = questions[i]
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 4)
		block.add_child(UiKit.wrap("%d. %s" % [i + 1, str(question.get("prompt", ""))], 9, UiKit.INK_2))
		var choices := VBoxContainer.new()
		choices.add_theme_constant_override("separation", 3)
		var options: Array = question.get("options", [])
		for choice_index in options.size():
			var selected_index := choice_index
			var label_text := str(options[choice_index])
			var selected := int(native_answers[question_index]) == selected_index
			var option := UiKit.chip(label_text, selected, 8)
			option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option.pressed.connect(func() -> void:
				native_answers[question_index] = selected_index
				_render()
			)
			choices.add_child(option)
		block.add_child(choices)
		box.add_child(block)
	var submit := UiKit.button("Gửi bài xác thực tới nhóm bản ngữ", true, 10)
	submit.disabled = native_answers.size() != questions.size() or native_answers.has(-1)
	submit.pressed.connect(_submit_native_reviewer_quiz)
	box.add_child(submit)
	return card


func _submit_native_reviewer_quiz() -> void:
	var result: Dictionary = store.translator_submit_reviewer_quiz(native_language, native_answers, native_country)
	app.toast(str(result.get("message", "Chưa gửi được bài xác thực.")))
	if bool(result.get("ok", false)):
		native_answers = [-1, -1, -1]
	_render()


func _review_pipeline() -> Control:
	var card := UiKit.panel(UiKit.PINE, 16, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.2), 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(UiKit.tracked("PHỄU LỌC 3 LỚP", 7, UiKit.GOLD_BRIGHT, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for pair in [["1", "Hồ sơ & bản thử"], ["2", "Bản ngữ chấm ẩn danh"], ["3", "Tác giả duyệt"]]:
		var step := VBoxContainer.new()
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step.add_theme_constant_override("separation", 3)
		var number := UiKit.panel(Color(0.97, 0.9, 0.78, 0.14), 9, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.45), 1, Vector4(0, 0, 0, 0))
		number.custom_minimum_size = Vector2(19, 19)
		number.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var n := UiKit.label(str(pair[0]), 10, UiKit.CREAM, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.add_child(n)
		step.add_child(number)
		var caption := UiKit.label(str(pair[1]), 7, Color(0.97, 0.93, 0.86, 0.78))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step.add_child(caption)
		row.add_child(step)
	box.add_child(row)
	return card


func _review_quota_card() -> Control:
	var profile := store.translator_profile()
	var used := int(profile.get("reviews_today", 0))
	var limit := int(profile.get("review_limit", 5))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label("Lượt chấm hôm nay", 10, UiKit.INK_2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(UiKit.label("%d/%d" % [used, limit], 10, UiKit.GOLD, true))
	box.add_child(row)
	box.add_child(_bar(float(used), float(limit), UiKit.GOLD, 5))
	box.add_child(UiKit.label("Mỗi lượt hợp lệ +2 điểm đóng góp · %d điểm hiện có" % int(profile.get("review_points", 0)), 8, UiKit.MUTED))
	return card


func _review_card(item: Dictionary, open_allowed: bool) -> Control:
	var card := UiKit.panel(UiKit.SURFACE if open_allowed else UiKit.PAPER_2, 15, UiKit.LINE if open_allowed else Color(UiKit.LINE.r, UiKit.LINE.g, UiKit.LINE.b, 0.7), 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	var avatar := UiKit.panel(UiKit.WARN_BG if open_allowed else UiKit.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	avatar.custom_minimum_size = Vector2(34, 34)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var anon := UiKit.label(str(item.get("anonymous_id", "A—")), 10, UiKit.GOLD if open_allowed else UiKit.MUTED, true)
	anon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	anon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(anon)
	top.add_child(avatar)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(item.get("story_title", "")), 12, UiKit.INK if open_allowed else UiKit.INK_2, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(title)
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(str(item.get("lang", "en")), str(item.get("lang", "")).to_upper())))
	text.add_child(UiKit.label("%s → %s · nộp %d giờ trước" % ["Tiếng Việt", lang_name, maxi(0, int((int(Time.get_unix_time_from_system()) - int(item.get("submitted_at", 0))) / 3600.0))], 8, UiKit.MUTED))
	top.add_child(text)
	if open_allowed:
		top.add_child(UiKit.badge("MỚI" if int(item.get("review_count", 0)) < 4 else "SẮP CHỐT", UiKit.ACCENT if int(item.get("review_count", 0)) < 4 else UiKit.WARN_INK, UiKit.ACCENT_SOFT if int(item.get("review_count", 0)) < 4 else UiKit.WARN_BG))
	box.add_child(top)

	if open_allowed:
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 5)
		chips.add_theme_constant_override("v_separation", 5)
		chips.add_child(UiKit.badge("%d/10 lượt" % int(item.get("review_count", 0)), UiKit.GOLD, UiKit.WARN_BG))
		if int(item.get("review_count", 0)) > 0:
			chips.add_child(UiKit.badge("★ %s" % _pct(float(item.get("community_score", 0.0))), UiKit.GOLD, UiKit.WARN_BG))
		chips.add_child(UiKit.badge("Thuật ngữ %d%%" % int(item.get("glossary_pct", 0)), UiKit.OK, UiKit.OK_SOFT))
		if int(item.get("machine_flags", 0)) > 0:
			chips.add_child(UiKit.badge("%d cảnh báo máy" % int(item.get("machine_flags", 0)), UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(chips)
		var preview := str(item.get("sample_target", "")).strip_edges()
		if preview.length() > 128:
			preview = preview.substr(0, 128).strip_edges() + "…"
		var snippet := UiKit.label("“%s”" % preview, 9, UiKit.INK_2, true)
		snippet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(snippet)
		var footer := HBoxContainer.new()
		footer.add_theme_constant_override("separation", 8)
		var countdown := UiKit.label("Còn %d giờ · tối thiểu 3 lượt" % _hours_left(int(item.get("expires_at", 0))), 8, UiKit.MUTED)
		countdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		countdown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		footer.add_child(countdown)
		var open := UiKit.button("Chấm bản dịch", true, 10)
		open.custom_minimum_size = Vector2(0, 30)
		var app_id := str(item.get("id", ""))
		open.pressed.connect(func() -> void:
			current_review = app_id
			_render()
		)
		footer.add_child(open)
		box.add_child(footer)
	else:
		var lock := HBoxContainer.new()
		lock.add_theme_constant_override("separation", 6)
		lock.add_child(UiKit.label("◌", 11, UiKit.MUTED))
		var lock_text := UiKit.wrap("Chỉ người đọc %s mới chấm được bản dịch này." % lang_name, 9, UiKit.MUTED)
		lock_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lock.add_child(lock_text)
		box.add_child(lock)
	return card


func _native_review_card(item: Dictionary) -> Control:
	var app_id := str(item.get("id", ""))
	var assignment: Dictionary = store.translator_review_assignment(app_id)
	var invited := str(assignment.get("status", "")) == "invited"
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_child(UiKit.label("Lời mời đánh giá ẩn danh", 12, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("MỚI" if invited else "ĐÃ NHẬN", UiKit.ACCENT if invited else UiKit.OK, UiKit.ACCENT_SOFT if invited else UiKit.OK_SOFT))
	box.add_child(top)
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(str(item.get("lang", "en")), str(item.get("lang", "")).to_upper())))
	box.add_child(UiKit.label("%s · %s" % [lang_name, str(item.get("genre", "Văn học"))], 9, UiKit.MUTED))
	if invited:
		box.add_child(UiKit.wrap("Chỉ xem đoạn gốc và bản dịch sau khi nhận suất. Danh tính dịch giả, truyện và các lượt chấm khác được giữ kín.", 8, UiKit.INK_2))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 7)
		var accept := UiKit.button("Nhận suất · cọc 1 INK", true, 9)
		accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		accept.pressed.connect(func() -> void: _accept_review_invite(app_id))
		actions.add_child(accept)
		var decline := UiKit.ghost_button("Bỏ qua", 9)
		decline.pressed.connect(func() -> void:
			store.translator_decline_review_invite(app_id)
			_render()
		)
		actions.add_child(decline)
		box.add_child(actions)
	else:
		var deadline := int(assignment.get("sla_deadline", 0))
		box.add_child(UiKit.label("Còn %d giờ để gửi · cọc 1 INK đang khóa" % _hours_left(deadline), 8, UiKit.WARN_INK))
		var open := UiKit.button("Tiếp tục chấm độc lập", true, 10)
		open.pressed.connect(func() -> void:
			current_review = app_id
			_render()
		)
		box.add_child(open)
	return card


func _accept_review_invite(app_id: String) -> void:
	if app.wallet_state.available_leaf < 1.0:
		app.toast("Cần 1 INK khả dụng để nhận suất đánh giá.")
		return
	var stake: Dictionary = app.wallet_state.stake_review(app_id)
	if not bool(stake.get("ok", false)):
		app.toast(str(stake.get("message", "Không thể đặt cọc.")))
		return
	var result: Dictionary = store.translator_accept_review_invite(app_id)
	if not bool(result.get("ok", false)):
		app.wallet_state.cancel_review_stake(app_id)
		app.toast(str(result.get("message", "Lời mời đã hết hạn.")))
		_render()
		return
	current_review = app_id
	_render()
	app.toast("Đã nhận suất · gửi đánh giá trong 3 giờ")


func _native_review_detail() -> Control:
	var item := store.translator_application(current_review)
	_reset_review_widgets()
	var page := MobileUi.page(14, 4, 26)
	var scroll: ScrollContainer = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	var assignment: Dictionary = store.translator_review_assignment(current_review)
	if item.is_empty() or str(assignment.get("status", "")) != "accepted":
		col.add_child(UiKit.wrap("Suất đánh giá đã đóng, hết hạn hoặc không còn được gán cho tài khoản này.", 10, UiKit.MUTED))
		var back_to_queue := UiKit.button("Về trung tâm đánh giá", true, 10)
		back_to_queue.pressed.connect(func() -> void:
			current_review = ""
			_render()
		)
		col.add_child(back_to_queue)
		return scroll

	var back_row := HBoxContainer.new()
	var back := UiKit.ghost_button("‹  Lời mời của tôi", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		current_review = ""
		_render()
	)
	back_row.add_child(back)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_row.add_child(fill)
	back_row.add_child(UiKit.badge("DOUBLE-BLIND", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	col.add_child(back_row)
	col.add_child(UiKit.tracked("NHIỆM VỤ RIÊNG · NGƯỜI CHẤM ĐỘC LẬP", 7, UiKit.ACCENT, 1))
	col.add_child(UiKit.label("Đoạn truyện ẩn danh", 18, UiKit.INK, true))
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(str(item.get("lang", "en")), str(item.get("lang", "")).to_upper())))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 7)
	meta.add_child(_lang_chip(str(item.get("lang", "en"))))
	meta.add_child(UiKit.label("%s · thể loại %s" % [lang_name, str(item.get("genre", "Văn học"))], 8, UiKit.MUTED))
	var meta_fill := Control.new()
	meta_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(meta_fill)
	meta.add_child(UiKit.label("SLA còn %d giờ" % _hours_left(int(assignment.get("sla_deadline", 0))), 8, UiKit.WARN_INK))
	col.add_child(meta)
	col.add_child(UiKit.wrap("Tên truyện, tác giả, avatar, ví và mọi điểm/nhận xét khác đang ẩn. Hãy chấm độc lập trước khi xem kết quả phiên.", 8, UiKit.MUTED))
	col.add_child(_side_by_side(item))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.label("Chấm theo 3 tiêu chí", 14, UiKit.INK, true))
	col.add_child(_score_row("natural", "Độ tự nhiên, trôi chảy", "Câu chữ như người bản ngữ viết, không gượng."))
	col.add_child(_score_row("voice", "Sắc thái & nhân vật", "Giữ giọng kể, tính cách và bối cảnh truyện."))
	col.add_child(_score_row("glossary", "Thuật ngữ & chống dịch máy", "Dùng đúng thuật ngữ và tránh câu dịch máy thô."))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var comment_head := HBoxContainer.new()
	comment_head.add_theme_constant_override("separation", 8)
	comment_head.add_child(UiKit.label("Nhận xét ngắn", 12, UiKit.INK, true))
	var comment_fill := Control.new()
	comment_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comment_head.add_child(comment_fill)
	comment_count = UiKit.label("0 ký tự · tối thiểu 20", 8, UiKit.MUTED)
	comment_head.add_child(comment_count)
	col.add_child(comment_head)
	review_comment = TextEdit.new()
	review_comment.custom_minimum_size = Vector2(0, 86)
	review_comment.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	review_comment.placeholder_text = "Nêu một điểm mạnh và một câu cần sửa…"
	review_comment.add_theme_font_override("font", UiKit.ui_font())
	review_comment.add_theme_font_size_override("font_size", 10)
	review_comment.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	review_comment.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(10, 8, 10, 8)))
	review_comment.text_changed.connect(_on_comment_changed)
	col.add_child(review_comment)
	var submit := UiKit.button("Gửi đánh giá ẩn danh", true, 12)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.pressed.connect(_submit_review)
	col.add_child(submit)
	var cancel := UiKit.ghost_button("Bỏ suất và nhận lại cọc", 9)
	var session_id := current_review
	cancel.pressed.connect(func() -> void: _confirm_cancel_review(session_id))
	col.add_child(cancel)
	col.add_child(UiKit.wrap("Bạn không thấy điểm của người khác. Dịch giả không nhận được danh tính người chấm.", 8, UiKit.MUTED))
	return scroll


func _confirm_cancel_review(app_id: String) -> void:
	var sheet: Dictionary = app.open_sheet("Bỏ suất đánh giá?", 330.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Suất sẽ được chuyển cho người bản ngữ kế tiếp và 1 INK cọc được hoàn về số dư khả dụng.", 10, UiKit.INK_2))
	var confirm := UiKit.button("Bỏ suất và hoàn cọc", true, 10)
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.cancel_native_review(app_id)
		app._close_sheets()
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể bỏ suất.")))
			return
		current_review = ""
		_render()
		app.toast("Đã hoàn cọc 1 INK và phân phối lại suất")
	)
	sheet["footer"].add_child(confirm)


func _review_detail() -> Control:
	var item := store.translator_application(current_review)
	_reset_review_widgets()
	var page := MobileUi.page(14, 4, 26)
	var scroll: ScrollContainer = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	if item.is_empty():
		col.add_child(UiKit.wrap("Phiên đánh giá đã đóng hoặc không còn tồn tại.", 11, UiKit.MUTED))
		var back := UiKit.button("Về trung tâm đánh giá", true, 11)
		back.pressed.connect(func() -> void:
			current_review = ""
			_render()
		)
		col.add_child(back)
		return scroll

	var back_row := HBoxContainer.new()
	var back := UiKit.ghost_button("‹  Hàng chờ", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		current_review = ""
		_render()
	)
	back_row.add_child(back)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_row.add_child(fill)
	back_row.add_child(UiKit.badge("ẨN DANH", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	col.add_child(back_row)
	col.add_child(UiKit.tracked("BẢN DỊCH THỬ · KHÔNG LỘ DANH TÍNH", 7, UiKit.ACCENT, 1))
	var title := UiKit.label(str(item.get("story_title", "")), 18, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(str(item.get("lang", "en")), str(item.get("lang", "")).to_upper())))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 7)
	meta.add_child(_lang_chip(str(item.get("lang", "en"))))
	var meta_text := UiKit.label("Hồ sơ %s · %s → %s" % [str(item.get("anonymous_id", "")), "Tiếng Việt", lang_name], 8, UiKit.MUTED)
	meta_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(meta_text)
	var mfill := Control.new()
	mfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mfill)
	meta.add_child(UiKit.label("còn %d giờ" % _hours_left(int(item.get("expires_at", 0))), 8, UiKit.WARN_INK))
	col.add_child(meta)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(UiKit.badge("%d/10 lượt hợp lệ" % int(item.get("review_count", 0)), UiKit.GOLD, UiKit.WARN_BG))
	if int(item.get("review_count", 0)) > 0:
		chips.add_child(UiKit.badge("★ %s cộng đồng" % _pct(float(item.get("community_score", 0.0))), UiKit.GOLD, UiKit.WARN_BG))
	chips.add_child(UiKit.badge("Thuật ngữ %d%%" % int(item.get("glossary_pct", 0)), UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("%d cảnh báo dịch máy" % int(item.get("machine_flags", 0)), UiKit.WARN_INK, UiKit.WARN_BG))
	col.add_child(chips)

	col.add_child(_side_by_side(item))
	col.add_child(_glossary_strip(item, false))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UiKit.label("Chấm theo 3 tiêu chí", 14, UiKit.INK, true))
	col.add_child(_score_row("natural", "Độ tự nhiên, trôi chảy", "Câu chữ như người bản ngữ viết, không gượng."))
	col.add_child(_score_row("voice", "Sắc thái & nhân vật", "Giữ giọng kể, tính cách và bối cảnh của truyện."))
	col.add_child(_score_row("glossary", "Thuật ngữ & chống dịch máy", "Dùng đúng Story Glossary, không còn câu máy thô."))
	col.add_child(UiKit.vline(1, UiKit.LINE))
	var comment_head := HBoxContainer.new()
	comment_head.add_theme_constant_override("separation", 8)
	comment_head.add_child(UiKit.label("Nhận xét ngắn", 12, UiKit.INK, true))
	var cfill := Control.new()
	cfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comment_head.add_child(cfill)
	comment_count = UiKit.label("0 ký tự · tối thiểu 20", 8, UiKit.MUTED)
	comment_head.add_child(comment_count)
	col.add_child(comment_head)
	review_comment = TextEdit.new()
	review_comment.custom_minimum_size = Vector2(0, 86)
	review_comment.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	review_comment.placeholder_text = "Nêu một điểm mạnh và một câu cần sửa…"
	review_comment.add_theme_font_override("font", UiKit.ui_font())
	review_comment.add_theme_font_size_override("font_size", 10)
	review_comment.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	review_comment.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(10, 8, 10, 8)))
	review_comment.text_changed.connect(_on_comment_changed)
	col.add_child(review_comment)
	var submit := UiKit.button("Gửi đánh giá ẩn danh", true, 12)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.pressed.connect(_submit_review)
	col.add_child(submit)
	col.add_child(UiKit.wrap("Ứng viên không thấy tên bạn. Đánh giá lệch quá ±1,5 so với mặt bằng sẽ không được tính vào điểm cộng đồng.", 8, UiKit.MUTED))
	return scroll


func _side_by_side(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_child(_text_panel("BẢN GỐC · TIẾNG VIỆT", str(item.get("sample_source", "")), UiKit.PAPER_2))
	row.add_child(_text_panel("BẢN DỊCH · %s" % str(item.get("lang_name", "")).to_upper(), str(item.get("sample_target", "")), UiKit.SURFACE))
	return row


func _text_panel(title_text: String, body: String, bg: Color) -> Control:
	var panel := UiKit.panel(bg, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	box.add_child(UiKit.tracked(title_text, 6, UiKit.MUTED, 1))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 226)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	box.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = false
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_override("normal_font", UiKit.serif_font())
	text.add_theme_font_size_override("normal_font_size", 9)
	text.add_theme_color_override("default_color", UiKit.INK_2)
	text.text = body
	scroll.add_child(text)
	return panel


func _glossary_strip(item: Dictionary, interactive: bool) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var head := HBoxContainer.new()
	head.add_child(UiKit.tracked("STORY GLOSSARY", 7, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label("%d thuật ngữ bắt buộc" % item.get("glossary", []).size(), 8, UiKit.MUTED))
	box.add_child(head)
	var strip := MobileUi.strip(30, 5)
	var row: HBoxContainer = strip["box"]
	for entry in item.get("glossary", []):
		var source := str(entry.get("source", ""))
		var target := str(entry.get("target", ""))
		var chip_text := "%s → %s" % [source, target]
		var chip := UiKit.chip(chip_text, false, 8)
		chip.custom_minimum_size = Vector2(0, 26)
		chip.tooltip_text = str(entry.get("note", ""))
		if interactive:
			var term := target
			chip.pressed.connect(func() -> void: _insert_term(term))
		row.add_child(chip)
	box.add_child(strip["scroll"])
	return box


func _score_row(key: String, title_text: String, desc: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label(title_text, 11, UiKit.INK))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var value := UiKit.label("%d/5" % int(review_scores.get(key, 4)), 10, UiKit.GOLD, true)
	score_labels[key] = value
	head.add_child(value)
	box.add_child(head)
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", 2)
	for i in 5:
		var star := Button.new()
		star.text = "★"
		star.flat = true
		star.focus_mode = Control.FOCUS_NONE
		star.custom_minimum_size = Vector2(26, 24)
		star.add_theme_font_override("font", UiKit.serif_font())
		star.add_theme_font_size_override("font_size", 19)
		star.add_theme_color_override("font_color", UiKit.GOLD if i < int(review_scores.get(key, 4)) else UiKit.LINE_STRONG)
		star.add_theme_color_override("font_hover_color", UiKit.GOLD)
		star.add_theme_color_override("font_pressed_color", UiKit.ACCENT)
		var score_key := key
		var score_value := i + 1
		star.pressed.connect(func() -> void:
			review_scores[score_key] = score_value
			_refresh_stars()
		)
		stars.add_child(star)
		star_buttons.append({"key": key, "index": i, "button": star})
	box.add_child(stars)
	box.add_child(UiKit.label(desc, 8, UiKit.MUTED))
	return box


func _reset_review_widgets() -> void:
	star_buttons = []
	score_labels = {}
	review_comment = null
	comment_count = null


func _refresh_stars() -> void:
	for entry in star_buttons:
		var key := str(entry["key"])
		var index := int(entry["index"])
		var button: Button = entry["button"]
		button.add_theme_color_override("font_color", UiKit.GOLD if index < int(review_scores.get(key, 4)) else UiKit.LINE_STRONG)
	for key in score_labels.keys():
		var label: Label = score_labels[key]
		if is_instance_valid(label):
			label.text = "%d/5" % int(review_scores.get(key, 4))


func _on_comment_changed() -> void:
	if review_comment == null or comment_count == null:
		return
	var length := review_comment.text.strip_edges().length()
	comment_count.text = "%d ký tự · tối thiểu 20" % length
	comment_count.add_theme_color_override("font_color", UiKit.OK if length >= 20 else UiKit.MUTED)


func _submit_review() -> void:
	if review_comment == null:
		return
	var target_id := current_review
	var result: Dictionary = store.translator_review_application(target_id, review_scores, review_comment.text)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa gửi được đánh giá")))
		return
	review_result = result
	var valid := bool(result.get("valid", false))
	var closed := bool(result.get("closed", false))
	var review_count := maxi(1, int(result.get("count", 1)))
	var reward := 100.0 / float(review_count) if valid and closed else 0.0
	if not valid:
		app.wallet_state.settle_review_stake(target_id, true, 0.0)
	elif closed:
		app.wallet_state.settle_review_stake(target_id, true, reward)
		app.wallet_state.release_translation_pool(target_id, false)
	review_result["pool_reward"] = reward
	current_review = ""
	review_scores = {"natural": 4, "voice": 4, "glossary": 4}
	_render()
	app.toast("Đánh giá hợp lệ · +2 điểm đóng góp" if bool(result.get("valid", false)) else "Đã ghi nhận · chưa tính do lệch mặt bằng")


func _native_review_result_card() -> Control:
	var valid := bool(review_result.get("valid", false))
	var closed := bool(review_result.get("closed", false))
	var reward := float(review_result.get("pool_reward", 0.0))
	var card := UiKit.panel(UiKit.OK_SOFT if valid else UiKit.WARN_BG, 15, UiKit.OK if valid else UiKit.WARN_LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label("Đã gửi đánh giá độc lập" if valid else "Đánh giá đã ghi nhận, không cộng điểm", 12, UiKit.OK if valid else UiKit.WARN_INK, true))
	if closed:
		box.add_child(UiKit.label("Phiên đã chốt · cọc được hoàn · thưởng cá nhân %s INK" % UiKit.token(reward), 9, UiKit.INK_2))
	else:
		box.add_child(UiKit.label("Cọc 1 INK tiếp tục khóa đến khi phiên đủ suất hoặc hết thời hạn.", 9, UiKit.INK_2))
	return card


func _review_result_card() -> Control:
	var valid := bool(review_result.get("valid", false))
	var closed := bool(review_result.get("closed", false))
	var item: Dictionary = review_result.get("application", {})
	var card := UiKit.panel(UiKit.OK_SOFT if valid else UiKit.WARN_BG, 16, UiKit.OK if valid else UiKit.WARN_LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.add_child(UiKit.label("✓ Đánh giá hợp lệ" if valid else "⚠ Chưa tính vào điểm", 12, UiKit.OK if valid else UiKit.WARN_INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("+2 điểm" if valid else "0 điểm", UiKit.OK if valid else UiKit.WARN_INK, UiKit.SURFACE))
	box.add_child(head)
	if valid:
		box.add_child(UiKit.label("Điểm cộng đồng %s → %s · %d/10 lượt hợp lệ" % [_pct(float(review_result.get("before", 0.0))), _pct(float(review_result.get("community", 0.0))), int(review_result.get("count", 0))], 9, UiKit.INK_2))
	else:
		box.add_child(UiKit.label("Lệch %s so với mặt bằng hội đồng (biên cho phép ±1,5). Lượt chấm vẫn được ghi nhận nhưng không cộng điểm.", 9, UiKit.INK_2))
	if closed:
		box.add_child(UiKit.label("Phiên đã chốt · Thẻ thẩm định đã gửi tác giả %s" % str(item.get("author", "")), 9, UiKit.ACCENT))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var next := UiKit.button("Chấm bản tiếp", true, 10)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.pressed.connect(func() -> void:
		review_result = {}
		_render()
	)
	actions.add_child(next)
	var close := UiKit.ghost_button("Đóng", 10)
	close.pressed.connect(func() -> void:
		review_result = {}
		_render()
	)
	actions.add_child(close)
	box.add_child(actions)
	return card


func _workspace(col: VBoxContainer) -> void:
	col.add_child(_head_block("Không gian làm việc", "Trình dịch song song, Story Glossary và chế độ bong bóng thoại cho webtoon."))
	col.add_child(_rules_card())
	col.add_child(_head_row("Dự án đang phụ trách · %d" % store.translator_projects().size(), "", Callable()))
	for project in store.translator_projects():
		col.add_child(_workspace_card(project))

	var reports: Array = []
	for report in store.translator.get("error_reports", []):
		if str(report.get("status", "")) == "open":
			reports.append(report)
	col.add_child(_head_row("Báo lỗi dịch sau xuất bản · %d" % reports.size(), "", Callable()))
	if reports.is_empty():
		col.add_child(UiKit.wrap("Không có báo lỗi đang mở. Độc giả bản ngữ có thể bôi đen câu sai trong trình đọc để gửi báo lỗi.", 9, UiKit.MUTED))
	for report in reports:
		col.add_child(_error_report_card(report))


func _rules_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 16, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.2), 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("KHÓA ĐỘC QUYỀN & TIẾP QUẢN", 7, UiKit.GOLD_BRIGHT, 1))
	for pair in [
		["14 ngày khóa", "Giữ quyền dịch ngôn ngữ trong 14 ngày đầu để hoàn thành các chương mở đầu."],
		["21 ngày bỏ dở", "Không đăng chương mới 21 ngày (không tạm nghỉ hợp lệ) thì quyền dịch mở lại từ chương chưa dịch."],
		["Doanh thu cũ", "Các chương đã xuất bản trước đó vẫn thuộc về dịch giả cũ."]
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		var tag := UiKit.label(str(pair[0]), 8, UiKit.GOLD_BRIGHT)
		tag.custom_minimum_size = Vector2(78, 0)
		row.add_child(tag)
		var text := UiKit.wrap(str(pair[1]), 8, Color(0.97, 0.93, 0.86, 0.72))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		box.add_child(row)
	return card


func _workspace_card(project: Dictionary) -> Control:
	var done := int(project.get("chapters_done", 0))
	var total := maxi(1, int(project.get("chapters_total", 1)))
	var paused := str(project.get("status", "")) == "Tạm nghỉ"
	var completed := done >= total
	var takeover := store.translator_project_takeover(project)
	var idle := store.translator_project_idle_days(project)
	var lock_days := store.translator_project_lock_days(project)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(_lang_chip(str(project.get("code", "en"))))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(project.get("story", "")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s" % [str(project.get("author", "")), str(project.get("role", ""))], 8, UiKit.MUTED))
	top.add_child(info)
	var status_text := str(project.get("status", "Đang dịch"))
	top.add_child(UiKit.badge(status_text, UiKit.OK if completed else (UiKit.MUTED if paused else UiKit.GOLD), UiKit.OK_SOFT if completed else (UiKit.PAPER_DEEP if paused else UiKit.WARN_BG)))
	box.add_child(top)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(_bar(float(done), float(total), UiKit.OK if completed else UiKit.ACCENT, 5))
	line.add_child(UiKit.label("%d/%d chương" % [done, total], 8, UiKit.MUTED))
	box.add_child(line)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 12)
	meta.add_child(UiKit.label("%s độc giả" % MobileUi.followers(int(project.get("readers", 0))), 8, UiKit.INK_2))
	meta.add_child(UiKit.label(UiKit.money(int(project.get("revenue", 0))), 8, UiKit.INK_2))
	meta.add_child(UiKit.label("%d ch/tuần" % int(project.get("weekly_target", 1)), 8, UiKit.MUTED))
	box.add_child(meta)

	var lock_row := HBoxContainer.new()
	lock_row.add_theme_constant_override("separation", 5)
	lock_row.add_child(UiKit.dot(UiKit.GOLD if lock_days > 0 else UiKit.MUTED, 6))
	var lock_text := "Khóa độc quyền còn %d ngày" % lock_days if lock_days > 0 else "Đã hết 14 ngày khóa độc quyền"
	if completed:
		lock_text = "Hoàn thành toàn bộ chương hiện có"
	lock_row.add_child(UiKit.label(lock_text, 8, UiKit.MUTED))
	lock_row.add_child(UiKit.label("· cập nhật %d ngày trước" % idle, 8, UiKit.MUTED))
	box.add_child(lock_row)

	if takeover:
		var warn := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 7, 10, 7))
		var warn_box := VBoxContainer.new()
		warn_box.add_theme_constant_override("separation", 3)
		warn.add_child(warn_box)
		warn_box.add_child(UiKit.label("Quá %d ngày không cập nhật · mở tiếp nhận từ chương %d" % [idle, done + 1], 9, UiKit.WARN_INK, true))
		warn_box.add_child(UiKit.label("Dịch giả mới có thể nhận từ chương %d. %d chương đã đăng và doanh thu vẫn thuộc về bạn." % [done + 1, done], 8, UiKit.INK_2))
		box.add_child(warn)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var open := UiKit.button("Mở trình dịch", true, 10)
	open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open.custom_minimum_size = Vector2(0, 32)
	var project_id := str(project.get("id", ""))
	open.pressed.connect(func() -> void: _open_project(project_id))
	actions.add_child(open)
	if not completed:
		var pause := UiKit.ghost_button("Tiếp tục" if paused else "Tạm nghỉ 7 ngày", 9)
		pause.custom_minimum_size = Vector2(0, 32)
		var pid := project_id
		var is_paused := paused
		pause.pressed.connect(func() -> void:
			if is_paused:
				store.translator_resume(pid)
				app.toast("Đã tiếp tục dự án · hạn bỏ dở được tính lại")
			else:
				store.translator_set_pause(pid, 7)
				app.toast("Đã tạm nghỉ 7 ngày · quyền dịch vẫn giữ")
			_render()
		)
		actions.add_child(pause)
	box.add_child(actions)
	return card


func _error_report_card(report: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	top.add_child(_lang_chip(str(report.get("lang", "en"))))
	var title := UiKit.label("%s · Chương %d" % [str(report.get("story_title", "")), int(report.get("chapter", 0))], 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiKit.badge("%d người báo" % int(report.get("reporters", 1)), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(top)
	box.add_child(UiKit.label("“%s”" % str(report.get("quote", "")), 9, UiKit.INK_2, true))
	box.add_child(UiKit.label(str(report.get("note", "")), 8, UiKit.MUTED))
	var fix := UiKit.button("Xác nhận & sửa lỗi", true, 10)
	fix.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fix.custom_minimum_size = Vector2(0, 30)
	var report_id := str(report.get("id", ""))
	fix.pressed.connect(func() -> void:
		store.translator_resolve_error(report_id)
		app.toast("Đã sửa · ghi nhận đóng góp cho người báo lỗi")
		_render()
	)
	box.add_child(fix)
	return card


func _open_project(project_id: String) -> void:
	current_project = project_id
	section = "workspace"
	current_review = ""
	_set_seg_active("workspace")
	_render()


func open_project(project_id: String) -> void:
	_open_project(project_id)


func open_review(app_id: String) -> void:
	current_review = app_id
	current_project = ""
	section = "review"
	_set_seg_active("review")
	_render()


func _editor_page() -> Control:
	var project := store.translator_project(current_project)
	if project.is_empty():
		var page := MobileUi.page(18, 8, 26)
		var col: VBoxContainer = page["col"]
		col.add_child(UiKit.wrap("Không tìm thấy dự án dịch.", 11, UiKit.MUTED))
		var back := UiKit.button("Về không gian dịch", true, 11)
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.pressed.connect(func() -> void:
			current_project = ""
			_render()
		)
		col.add_child(back)
		return page["scroll"]

	editor_draft = null
	bubble_editors = []
	editor_count = null
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)

	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 16)
	head_wrap.add_theme_constant_override("margin_right", 16)
	head_wrap.add_theme_constant_override("margin_bottom", 6)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	var back := UiKit.ghost_button("‹  Không gian dịch", 9)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 24)
	back.pressed.connect(func() -> void:
		current_project = ""
		_render()
	)
	head.add_child(back)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 7)
	var title := UiKit.label(str(project.get("story", "")), 17, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(title)
	title_row.add_child(_lang_chip(str(project.get("code", "en"))))
	head.add_child(title_row)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 7)
	meta.add_child(UiKit.tracked("CHƯƠNG %d/%d · %s" % [int(project.get("chapters_done", 0)) + 1, int(project.get("chapters_total", 1)), str(project.get("role", "Dịch giả")).to_upper()], 7, UiKit.GOLD, 1))
	var mfill := Control.new()
	mfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mfill)
	head.add_child(meta)
	head_wrap.add_child(head)
	root.add_child(head_wrap)


	var mode_wrap := MarginContainer.new()
	mode_wrap.add_theme_constant_override("margin_left", 16)
	mode_wrap.add_theme_constant_override("margin_right", 16)
	mode_wrap.add_theme_constant_override("margin_bottom", 6)
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	var prose_chip := UiKit.chip("Văn xuôi", editor_mode == "prose", 9)
	prose_chip.custom_minimum_size = Vector2(0, 28)
	prose_chip.pressed.connect(func() -> void:
		if editor_mode != "prose":
			editor_mode = "prose"
			_render()
	)
	mode_row.add_child(prose_chip)
	var bubble_chip := UiKit.chip("Webtoon · 4 bong bóng", editor_mode == "bubbles", 9)
	bubble_chip.custom_minimum_size = Vector2(0, 28)
	bubble_chip.pressed.connect(func() -> void:
		if editor_mode != "bubbles":
			editor_mode = "bubbles"
			_render()
	)
	mode_row.add_child(bubble_chip)
	editor_count = UiKit.label("0 từ", 8, UiKit.MUTED)
	editor_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	editor_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_row.add_child(editor_count)
	mode_wrap.add_child(mode_row)
	root.add_child(mode_wrap)

	var split_wrap := MarginContainer.new()
	split_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_wrap.add_theme_constant_override("margin_left", 12)
	split_wrap.add_theme_constant_override("margin_right", 12)
	split_wrap.add_theme_constant_override("margin_bottom", 4)
	split_wrap.add_child(_split_row(project))
	root.add_child(split_wrap)

	var glossary_wrap := MarginContainer.new()
	glossary_wrap.add_theme_constant_override("margin_left", 16)
	glossary_wrap.add_theme_constant_override("margin_right", 16)
	glossary_wrap.add_theme_constant_override("margin_top", 6)
	glossary_wrap.add_theme_constant_override("margin_bottom", 2)
	glossary_wrap.add_child(_glossary_strip({"glossary": store.translator_demo.get("glossary", [])}, true))
	root.add_child(glossary_wrap)

	var foot_wrap := MarginContainer.new()
	foot_wrap.add_theme_constant_override("margin_left", 16)
	foot_wrap.add_theme_constant_override("margin_right", 16)
	foot_wrap.add_theme_constant_override("margin_top", 6)
	foot_wrap.add_theme_constant_override("margin_bottom", 10)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 7)
	var save := UiKit.ghost_button("Lưu nháp", 10)
	save.custom_minimum_size = Vector2(0, 36)
	save.pressed.connect(_save_draft)
	foot.add_child(save)
	var submit := UiKit.button("Nộp chương %d" % (int(project.get("chapters_done", 0)) + 1), true, 11)
	submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit.custom_minimum_size = Vector2(0, 36)
	submit.pressed.connect(_submit_chapter)
	foot.add_child(submit)
	foot_wrap.add_child(foot)
	root.add_child(foot_wrap)

	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_editor_count()
	return host


func _split_row(project: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var left := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 5)
	left.add_child(left_box)
	var left_head := HBoxContainer.new()
	left_head.add_child(UiKit.tracked("BẢN GỐC · KHÓA", 6, UiKit.MUTED, 1))
	var lfill := Control.new()
	lfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_head.add_child(lfill)
	left_head.add_child(UiKit.label("🔒", 8, UiKit.MUTED))
	left_box.add_child(left_head)
	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	left_box.add_child(left_scroll)
	var source := RichTextLabel.new()
	source.bbcode_enabled = false
	source.fit_content = true
	source.scroll_active = false
	source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source.add_theme_font_override("normal_font", UiKit.serif_font())
	source.add_theme_font_size_override("normal_font_size", 9)
	source.add_theme_color_override("default_color", UiKit.INK_2)
	source.text = str(store.translator_demo.get("sample_source", ""))
	left_scroll.add_child(source)
	row.add_child(left)

	var right := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 5)
	right.add_child(right_box)
	right_box.add_child(UiKit.tracked("BẢN DỊCH · %s" % str(LANG_NAMES.get(str(project.get("code", "en")), "")).to_upper(), 6, UiKit.ACCENT, 1))
	if editor_mode == "bubbles":
		var bubble_scroll := ScrollContainer.new()
		bubble_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bubble_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		bubble_scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
		right_box.add_child(bubble_scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 7)
		bubble_scroll.add_child(list)
		var bubbles: Array = store.translator_demo.get("bubbles", [])
		for i in bubbles.size():
			var bubble: Dictionary = bubbles[i]
			var row_box := VBoxContainer.new()
			row_box.add_theme_constant_override("separation", 2)
			var label_row := HBoxContainer.new()
			label_row.add_theme_constant_override("separation", 5)
			var number := UiKit.badge("%d" % (i + 1), UiKit.ACCENT, UiKit.ACCENT_SOFT)
			label_row.add_child(number)
			var src := UiKit.label(str(bubble.get("source", "")), 7, UiKit.MUTED)
			src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			src.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label_row.add_child(src)
			row_box.add_child(label_row)
			var edit := _make_editor(56, true)
			edit.text = str(bubble.get("target", ""))
			edit.placeholder_text = "Bong bóng %d…" % (i + 1)
			row_box.add_child(edit)
			bubble_editors.append(edit)
			list.add_child(row_box)
	else:
		var edit := _make_editor(220, true)
		var draft := str(project.get("draft", ""))
		edit.placeholder_text = "Dịch sang %s…" % str(project.get("name", ""))
		if not draft.is_empty():
			edit.text = draft
		elif str(project.get("code", "en")) == "en":
			edit.text = str(store.translator_demo.get("sample_target", ""))
		right_box.add_child(edit)
		editor_draft = edit
	row.add_child(right)
	return row


func _make_editor(height: float, expand: bool) -> TextEdit:
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(0, height)
	if expand:
		edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_override("font", UiKit.serif_font())
	edit.add_theme_font_size_override("font_size", 10)
	edit.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 8, UiKit.LINE, 1, Vector4(7, 6, 7, 6)))
	edit.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 8, UiKit.ACCENT, 1, Vector4(7, 6, 7, 6)))
	edit.add_theme_color_override("font_color", UiKit.INK)
	edit.add_theme_color_override("caret_color", UiKit.ACCENT)
	edit.text_changed.connect(_update_editor_count)
	return edit


func _draft_text() -> String:
	if editor_mode == "bubbles":
		var parts: Array = []
		for edit in bubble_editors:
			if is_instance_valid(edit):
				parts.append(str(edit.text))
		return "\n\n".join(parts)
	if editor_draft != null and is_instance_valid(editor_draft):
		return editor_draft.text
	return ""


func _update_editor_count() -> void:
	if editor_count == null or not is_instance_valid(editor_count):
		return
	var words := store.translator_word_count(_draft_text())
	if editor_mode == "prose":
		editor_count.text = "%d từ · khuyến nghị 500–800" % words
	else:
		editor_count.text = "%d từ · %d bong bóng" % [words, bubble_editors.size()]
	editor_count.add_theme_color_override("font_color", UiKit.OK if words >= 60 else UiKit.MUTED)


func _insert_term(term: String) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is TextEdit:
		var edit := focus as TextEdit
		edit.insert_text_at_caret(term)
		edit.grab_focus()
	else:
		app.toast("Chạm vào ô bản dịch để chèn “%s”" % term)


func _save_draft() -> void:
	store.translator_save_draft(current_project, _draft_text())
	var project := store.translator_project(current_project)
	if not project.is_empty():
		project["draft"] = _draft_text()
	app.toast("Đã lưu nháp trên máy · %d từ" % store.translator_word_count(_draft_text()))


func _submit_chapter() -> void:
	var words := store.translator_word_count(_draft_text())
	if words < 20:
		app.toast("Bản dịch quá ngắn để nộp · cần ít nhất 20 từ")
		return
	var result: Dictionary = store.translator_submit_chapter(current_project)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa nộp được chương")))
		return
	var project: Dictionary = result.get("project", {})
	app.toast("Đã nộp chương · %d/%d chương · +42.000đ vào thu nhập" % [int(project.get("chapters_done", 0)), int(project.get("chapters_total", 0))])
	current_project = ""
	_render()


func _earnings(col: VBoxContainer) -> void:
	col.add_child(_head_block("Thu nhập dịch thuật", "Chia tự động trên từng giao dịch của phiên bản ngôn ngữ bạn phụ trách."))
	col.add_child(_earnings_hero())
	col.add_child(_split_card())
	col.add_child(_locked_revenue_card())
	col.add_child(_quality_results_card())
	col.add_child(_head_row("Lịch sử đối soát", "", Callable()))
	var ledger: Array = store.translator.get("ledger", [])
	if ledger.is_empty():
		col.add_child(UiKit.wrap("Chưa có giao dịch.", 9, UiKit.MUTED))
	for entry in ledger:
		col.add_child(_ledger_row(entry))
	col.add_child(UiKit.wrap("Ví nhận thu nhập sau khi đối soát. Bản dịch hoàn thành trước khi quyền bị thu hồi vẫn được hưởng doanh thu các chương đã xuất bản.", 8, UiKit.MUTED))


func _locked_revenue_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label("Doanh thu bản dịch khóa 90 ngày", 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Phần doanh thu mở khóa của hợp đồng dịch được giữ trong 90 ngày; tip trực tiếp dùng ngay, không bị khóa.", 8, UiKit.MUTED))
	var locked_count := 0
	var total_locked := 0.0
	for entry_value in app.wallet_vault.translation:
		var entry: Dictionary = entry_value
		if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
			continue
		locked_count += 1
		var amount := float(entry.get("amount_ink", 0.0))
		total_locked += amount
		var remaining: int = int(app.wallet_vault.translation_remaining(entry))
		box.add_child(UiKit.label("%s · %s INK · còn %d ngày" % [str(entry.get("story_title", "Tác phẩm")), UiKit.token(amount), remaining], 8, UiKit.INK_2))
	if locked_count == 0:
		box.add_child(UiKit.label("Chưa có khoản doanh thu bản dịch nào đang khóa.", 8, UiKit.MUTED))
	else:
		box.add_child(UiKit.label("Tổng đang khóa: %s INK" % UiKit.token(total_locked), 9, UiKit.GOLD, true))
	return card


func _quality_results_card() -> Control:
	var results: Array = RecruitmentFlow.quality_results_for_translator(store)
	if results.is_empty():
		return VBoxContainer.new()
	var card := UiKit.panel(UiKit.WARN_BG, 15, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label("Kết quả xét chất lượng bản dịch", 12, UiKit.INK, true))
	for value in results.slice(0, 3):
		var result: Dictionary = value
		var status_text := "Chấm dứt hợp đồng" if bool(result.get("terminated", false)) else "Giữ hợp đồng + cảnh cáo"
		box.add_child(UiKit.label("%s · Chương %d · %s" % [str(result.get("story_title", "")), int(result.get("chapter_index", 1)), status_text], 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("Bản dịch vi phạm không hoàn tiền mở chương. Doanh thu đang khóa vẫn theo dõi đủ 90 ngày.", 8, UiKit.WARN_INK))
	return card


func _earnings_hero() -> Control:
	var data: Dictionary = store.translator.get("earnings", {})
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.22), 1, Vector4(16, 14, 16, 14))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.26))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("SỐ DƯ KHẢ DỤNG · CÓ THỂ RÚT", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label(UiKit.money(int(data.get("available", 0))), 31, UiKit.CREAM, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var withdraw := UiKit.cream_button("Rút về ví", 11)
	withdraw.custom_minimum_size = Vector2(0, 34)
	withdraw.pressed.connect(func() -> void:
		var result: Dictionary = store.translator_withdraw_earnings()
		if bool(result.get("ok", false)):
			app.toast("Đã rút %s về ví cá nhân" % UiKit.money(int(result.get("amount", 0))))
			_render()
		else:
			app.toast(str(result.get("message", "Chưa có thu nhập khả dụng")))
	)
	row.add_child(withdraw)
	var note := UiKit.label("Đối soát 24 giờ · không phí", 8, Color(0.97, 0.93, 0.86, 0.6))
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)
	box.add_child(row)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("TỔNG", MobileUi.short_money(int(data.get("total", 0)))))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("CHỜ ĐỐI SOÁT", MobileUi.short_money(int(data.get("pending", 0)))))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("THÁNG NÀY", MobileUi.short_money(int(data.get("month", 0)))))
	box.add_child(stats)
	return card


func _split_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.label("Chia doanh thu bản dịch", 12, UiKit.INK, true))
	var bar := TextureRect.new()
	bar.custom_minimum_size = Vector2(0, 7)
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.stretch_mode = TextureRect.STRETCH_SCALE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.599, 0.6, 0.899, 0.9, 1.0])
	gradient.colors = PackedColorArray([UiKit.ACCENT, UiKit.ACCENT, UiKit.OK, UiKit.OK, UiKit.GOLD, UiKit.GOLD])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 8
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(1.0, 0.0)
	bar.texture = texture
	box.add_child(bar)
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 8)
	for pair in [["Tác giả 60%", UiKit.ACCENT], ["Dịch giả 30%", UiKit.OK], ["Nền tảng 10%", UiKit.GOLD]]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.add_child(UiKit.dot(pair[1], 6))
		item.add_child(UiKit.label(str(pair[0]), 8, UiKit.MUTED))
		legend.add_child(item)
	box.add_child(legend)
	box.add_child(UiKit.wrap("Áp dụng cho mở khóa chương bản dịch và Tip riêng cho dịch giả. Tỷ lệ do tác giả đặt trong tin tuyển.", 8, UiKit.MUTED))
	return card


func _ledger_row(entry: Dictionary) -> Control:
	var row := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	var label := UiKit.label(str(entry.get("label", "")), 9, UiKit.INK_2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(label)
	text.add_child(UiKit.label(str(entry.get("at", "")), 7, UiKit.MUTED))
	box.add_child(text)
	var amount := int(entry.get("amount", 0))
	if entry.has("payout"):
		var payout := UiKit.label("−%s" % UiKit.money(int(entry.get("payout", 0))), 10, UiKit.MUTED, true)
		payout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		payout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(payout)
	else:
		var gain := UiKit.label("+%s" % UiKit.money(amount), 10, UiKit.OK, true)
		gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(gain)
	return row


