class_name MTranslatorView
extends Control

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文", "de": "Deutsch", "pt": "Português", "ru": "Русский", "id": "Bahasa Indonesia"}
const PORTAL_LANG_LABELS := {
	"vi": ["Tiếng Việt", "Vietnamese"], "en": ["Tiếng Anh", "English"],
	"zh": ["Tiếng Trung", "Chinese"], "ja": ["Tiếng Nhật", "Japanese"],
	"ko": ["Tiếng Hàn", "Korean"], "fr": ["Tiếng Pháp", "French"],
	"es": ["Tiếng Tây Ban Nha", "Spanish"], "th": ["Tiếng Thái", "Thai"],
	"de": ["Tiếng Đức", "German"], "pt": ["Tiếng Bồ Đào Nha", "Portuguese"],
	"ru": ["Tiếng Nga", "Russian"], "id": ["Tiếng Indonesia", "Indonesian"]
}
const REVIEWER_TARGET := 20
const SEGMENTS := [
	["overview", "Tuyển dụng"],
	["applications", "Đơn ứng tuyển"],
	["workspace", "Không gian"],
	["earnings", "Thu nhập"]
]
const REVIEW_TABS := [
	["overview", "Tổng quan"],
	["shifts", "Ca của tôi"],
	["rank", "Cấp bậc"],
	["stats", "Thống kê"]
]

var app: Control
var store: NetStore
var section := "overview"
var review_tab := "overview"
var current_project := ""
var current_review := ""
var review_center_mode := false
var review_components: ReportCenterComponents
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
var portal_pair := ""
var portal_format := ""
var portal_cert_filter := ""
var hiring_rows_box: VBoxContainer
var portal_search_edit: LineEdit
var portal_status_holder: VBoxContainer
var portal_tab_buttons := {}

var editor_comic_ids: Array = []
var editor_comic_images: Array = []
var editor_comic_rows: Array = []
var editor_comic_error := ""
var managed_cache: Array = []
var portal_rows_cache: Array = []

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
const AssessTypes = preload("res://scripts/assessment_types.gd")
const PortalTypes = preload("res://scripts/translator_portal_types.gd")
const PortalStrings = preload("res://scripts/translator_portal_strings.gd")
const PortalEligibility = preload("res://scripts/validate_translation_eligibility.gd")
const PortalStatsTab = preload("res://scripts/mobile/translator_stats_tab.gd")
const PageSpec = preload("res://scripts/validate_comic_page_dimensions.gd")
const CaseUi = preload("res://scripts/mobile/translation_case_ui.gd")
const ReportCenterTypes = preload("res://scripts/report_center_types.gd")


func build(p_app: Control, p_section: String = "overview", p_project: String = "", p_review_center: bool = false) -> void:
	app = p_app
	store = app.store
	review_center_mode = p_review_center
	native_country = str(store.translator_reviewer_status(native_language).get("native_country", "US"))
	if review_center_mode:
		section = "review"
		current_project = ""
		current_review = ""
		_build_review_shell()
	else:
		section = PortalTypes.normalize_section(p_section)
		if section == PortalTypes.TAB_REVIEW:
			section = PortalTypes.TAB_RECRUITMENT
		current_project = p_project
		_build_portal_shell()
	app.process_review_runtime()
	_render()
	var review_timer := Timer.new()
	review_timer.wait_time = 30.0
	review_timer.autostart = true
	review_timer.timeout.connect(_on_review_runtime_tick)
	add_child(review_timer)


func _build_review_shell() -> void:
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
	content_host = Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content_host)


func _build_portal_shell() -> void:
	var background := ColorRect.new()
	background.color = PortalTypes.BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 18)
	head_wrap.add_theme_constant_override("margin_right", 18)
	head_wrap.add_theme_constant_override("margin_top", 2)
	head_wrap.add_theme_constant_override("margin_bottom", 6)
	head_wrap.add_child(_portal_header())
	root.add_child(head_wrap)
	content_host = Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content_host)


func _on_review_runtime_tick() -> void:
	var changed: bool = app.process_review_runtime()
	_update_recruitment_countdowns()
	if section == "review" and changed:
		_render()


func _go_back() -> void:
	app.go_back()


func _header() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var back := UiKit.ghost_button("‹  Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(_go_back)
	top.add_child(back)
	var top_fill := Control.new()
	top_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_fill)
	# Trung tâm đánh giá đặt "Cách hoạt động" cùng hàng tiêu đề như Trung tâm tố cáo.
	# Trung tâm dịch thuật giữ nút ở hàng trên vì tiêu đề dài (Đức/Nga/Tây Ban Nha).
	if not review_center_mode:
		top.add_child(ExplainComponents.info_button(app, "hiring"))
	stack.add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Trung tâm đánh giá" if review_center_mode else "Trung tâm dịch thuật", 25, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	if review_center_mode:
		row.add_child(ExplainComponents.info_button(app, "assessment"))
	elif _role_allowed():
		row.add_child(MobileUi.role_badge("translator", 6))
	else:
		row.add_child(UiKit.badge("VAI " + store.role_badge_label(), UiKit.MUTED, UiKit.PAPER_DEEP))
	stack.add_child(row)

	if not review_center_mode:
		var meta := HBoxContainer.new()
		meta.add_theme_constant_override("separation", 7)
		meta.add_child(UiKit.tracked("CƠ HỘI TUYỂN DỤNG · HỒ SƠ ỨNG TUYỂN", 7, UiKit.ACCENT, 1))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta.add_child(fill)
		meta.add_child(UiKit.label("Uy tín %d · %d truyện" % [int(store.translator_profile().get("reputation", 0)), int(store.translator_profile().get("completed", 0))], 8, UiKit.MUTED))
		stack.add_child(meta)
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
		var label_text := AppLanguage.t(str(seg[1]))
		var chip := Button.new()
		chip.text = label_text
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 32)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
	chip.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK_2)
	chip.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK)
	chip.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)


func _set_seg_active(key: String) -> void:
	for seg_key in seg_buttons.keys():
		_style_seg(seg_buttons[seg_key], str(seg_key) == key)


func _select(key: String) -> void:
	section = key
	current_project = ""
	current_review = ""
	_set_seg_active(key)
	_render()


func _open_translation_case(case_id: String) -> void:
	var case_data: Dictionary = app.report_center.get_case(case_id)
	if case_data.is_empty():
		app.toast("Không tìm thấy vụ việc bản dịch này.")
		return
	CaseUi.open_case_detail(app, case_id, func() -> void: _render())


func set_native_language(code: String) -> void:
	if code.is_empty() or store == null or code == native_language:
		return
	native_language = code
	native_country = str(store.translator_reviewer_status(native_language).get("native_country", "US"))
	if content_host != null:
		_render()


func _render() -> void:
	if content_host == null:
		return
	if review_center_mode:
		_render_review()
		return
	_render_portal()


func _render_review() -> void:
	if not _role_allowed():
		for child in content_host.get_children():
			child.queue_free()
		content_host.add_child(_role_gate_page())
		return
	if not _native_cert_ready():
		for child in content_host.get_children():
			child.queue_free()
		content_host.add_child(_native_cert_gate_page())
		return
	recruitment_countdown_labels = []
	for child in content_host.get_children():
		child.queue_free()
	if section == "review" and not current_review.is_empty():
		content_host.add_child(_native_review_detail())
		return
	if review_components == null:
		review_components = ReportCenterComponents.new(app)
	var page := MobileUi.page(16, 4, 30)
	var scroll: ScrollContainer = page["scroll"]
	content_host.add_child(scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(review_components.tab_bar(review_tab, _set_review_tab, REVIEW_TABS))
	match review_tab:
		"shifts":
			_review_tab_shifts(col)
		"rank":
			_review_tab_rank(col)
		"stats":
			_review_tab_stats(col)
		_:
			_review_tab_overview(col)


func _set_review_tab(key: String) -> void:
	if key == review_tab:
		return
	review_tab = key
	_render()


func _render_portal() -> void:
	recruitment_countdown_labels = []
	for child in content_host.get_children():
		child.queue_free()
	if section == PortalTypes.TAB_MANAGED and not current_project.is_empty():
		content_host.add_child(_portal_editor_page())
		return
	var page := MobileUi.page(16, 4, 30)
	var scroll: ScrollContainer = page["scroll"]
	content_host.add_child(scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_portal_tabs())
	match section:
		PortalTypes.TAB_MANAGED:
			_managed(col)
		PortalTypes.TAB_STATS:
			PortalStatsTab.new().build(app, col)
		_:
			_recruitment(col)


# ---------------------------------------------------------------- Trung tâm dịch thuật · 3 tab

func _portal_code() -> String:
	return PortalTypes.ui_code(store)


func _pt(vi_text: String) -> String:
	return PortalStrings.t(_portal_code(), vi_text)


## Tiếng Thái không có khoảng trắng giữa từ: ngắt theo từ sẽ tràn phải,
## nên nhãn danh sách ngắt theo ký tự; các ngôn ngữ khác giữ ngắt theo từ.
func _p_list_wrap_mode() -> int:
	if _portal_code() == "th":
		return TextServer.AUTOWRAP_ARBITRARY
	return TextServer.AUTOWRAP_WORD_SMART


func _portal_pairs() -> Array:
	return app.translator_cert.active_pairs()


func _portal_lang_name(code: String) -> String:
	var key := str(code).strip_edges().to_lower()
	var pair: Array = PORTAL_LANG_LABELS.get(key, [key.to_upper(), key.to_upper()])
	return AppLanguage.label(_portal_code(), str(pair[0]), str(pair[1]))


func _portal_pair_chip_label(pair: String) -> String:
	var key := Marketplace.oriented_pair_key_from_label(str(pair))
	var parts := key.split("|", false)
	if parts.size() < 2:
		return str(pair).strip_edges().to_upper()
	return "%s → %s" % [str(parts[0]).to_upper(), str(parts[1]).to_upper()]


## Các chiều chứng chỉ Dịch giả ACTIVE đang có, dạng "EN → VI, JA → VI".
func _portal_pairs_text() -> String:
	var held := ""
	for pair in app.translator_cert.active_pairs():
		var label := _portal_pair_chip_label(str(pair))
		if label.is_empty() or held.contains(label):
			continue
		held += (", " if not held.is_empty() else "") + label
	return held if not held.is_empty() else _pt("chưa có chứng chỉ nào")


func _portal_language_rows() -> Array:
	var statuses: Dictionary = {}
	var open_map: Dictionary = {}
	for raw_code in AssessTypes.EXAM_LANGUAGES:
		var code := str(raw_code)
		statuses[code] = app.language_assessment.language_status(code) if app.language_assessment != null else AssessTypes.LANG_NOT_STARTED
		open_map[code] = CertBank.is_open(CertTypes.direction(CertTypes.DEFAULT_SOURCE, code))
	return Portal.language_cert_rows({
		"active_pairs": _portal_pairs(),
		"pending_pairs": app.translator_cert.pending_review_pairs(),
		"assessment_statuses": statuses,
		"exam_open": open_map,
		"ui_code": _portal_code()
	})


func _portal_language_row(row: Dictionary, code: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.label(str(row.get("language_name", "")), 10, PortalTypes.TEXT, true))
	top.add_child(UiKit.spacer())
	var status := AssessTypes.language_status_key(str(row.get("assessment_status", "")))
	var tone := PortalTypes.OK if status == AssessTypes.LANG_ACTIVE else (UiKit.WARN_INK if status == AssessTypes.LANG_PENDING_REVIEW else PortalTypes.MUTED_STRONG)
	top.add_child(UiKit.badge(AssessTypes.language_status_label(status, code), tone, UiKit.PAPER_2))
	box.add_child(top)
	match str(row.get("action", "")):
		"start_language_exam":
			var go := _p_ghost(_pt("Thi chứng chỉ ngôn ngữ %s →") % str(row.get("language_name", "")), 8)
			go.custom_minimum_size = Vector2(0, 26)
			go.pressed.connect(func() -> void: app.open_language_assessment(str(row.get("language", ""))))
			box.add_child(go)
		"language_pending":
			box.add_child(UiKit.wrap(_pt("Đang chờ xét duyệt · tạm khóa bài thi"), 8, UiKit.WARN_INK))
		"take_cert":
			var cert_go := _p_ghost(_pt("Thi chứng chỉ dịch giả %s →") % str(row.get("language_name", "")), 8)
			cert_go.custom_minimum_size = Vector2(0, 26)
			cert_go.pressed.connect(func() -> void: app.open_translator_cert(str(row.get("language", ""))))
			box.add_child(cert_go)
		"cert_active":
			box.add_child(UiKit.wrap(_pt("Chứng chỉ dịch giả ACTIVE"), 8, PortalTypes.OK))
		"cert_pending":
			box.add_child(UiKit.wrap(_pt("Chứng chỉ dịch giả đang chờ duyệt"), 8, UiKit.WARN_INK))
		"cert_closed":
			box.add_child(UiKit.wrap(_pt("Chưa mở đề dịch cho ngôn ngữ này"), 8, PortalTypes.MUTED))
	return box


func _p_card(bg: Color = PortalTypes.SURFACE, border: Color = PortalTypes.LINE, pad: Vector4 = Vector4(13, 11, 13, 11)) -> PanelContainer:
	return UiKit.panel(bg, 14, border, 1, pad)


func _p_note(text: String) -> Control:
	var card := _p_card(PortalTypes.FIELD_BG, PortalTypes.LINE, Vector4(12, 10, 12, 10))
	card.add_child(UiKit.wrap(text, 9, PortalTypes.MUTED_STRONG))
	return card


func _p_format_badge(text: String) -> Control:
	return UiKit.badge(text, PortalTypes.MUTED_STRONG, PortalTypes.PAPER_DEEP)


func _p_section_head(title: String, meta_text: String = "") -> Control:
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title, 21, PortalTypes.TEXT, true))
	if not meta_text.is_empty():
		var meta := UiKit.label(meta_text, 9, PortalTypes.MUTED)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(meta)
	return text


func _p_ghost(text: String, size: int = 9) -> Button:
	var b := UiKit.ghost_button(text, size)
	b.add_theme_color_override("font_color", PortalTypes.MUTED_STRONG)
	b.add_theme_color_override("font_hover_color", PortalTypes.TEXT)
	b.add_theme_color_override("font_pressed_color", PortalTypes.TEXT)
	b.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER_DEEP, 8))
	b.add_theme_stylebox_override("pressed", UiKit.box(UiKit.LINE, 8))
	return b


func _p_primary(text: String, size: int = 10, height: float = 36.0) -> Button:
	var b := UiKit.button(text, true, size)
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_stylebox_override("normal", UiKit.box(PortalTypes.ACCENT, 10, PortalTypes.ACCENT, 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("hover", UiKit.box(PortalTypes.ACCENT_DARK, 10, PortalTypes.ACCENT_DARK, 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("pressed", UiKit.box(PortalTypes.ACCENT_DARK, 10, PortalTypes.ACCENT_DARK, 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("disabled", UiKit.box(UiKit.PAPER_DEEP, 10, PortalTypes.LINE, 1, Vector4(14, 8, 14, 8)))
	b.add_theme_color_override("font_color", PortalTypes.ON_ACCENT)
	b.add_theme_color_override("font_hover_color", PortalTypes.ON_ACCENT)
	b.add_theme_color_override("font_pressed_color", PortalTypes.ON_ACCENT)
	b.add_theme_color_override("font_disabled_color", PortalTypes.MUTED)
	return b


func _style_portal_chip(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(PortalTypes.ACCENT if active else Color(0, 0, 0, 0), 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("hover", UiKit.box(PortalTypes.ACCENT_DARK if active else PortalTypes.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(PortalTypes.ACCENT_DARK, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 11))
	chip.add_theme_color_override("font_color", PortalTypes.ON_ACCENT if active else PortalTypes.MUTED_STRONG)
	chip.add_theme_color_override("font_hover_color", PortalTypes.ON_ACCENT if active else PortalTypes.TEXT)
	chip.add_theme_color_override("font_pressed_color", PortalTypes.ON_ACCENT)
	chip.add_theme_constant_override("outline_size", 0)


func _style_portal_pill(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(PortalTypes.ACCENT if active else Color(0, 0, 0, 0), 10, Color(0, 0, 0, 0) if active else PortalTypes.LINE, 0 if active else 1, Vector4(9, 4, 9, 4)))
	chip.add_theme_stylebox_override("hover", UiKit.box(PortalTypes.ACCENT_DARK if active else PortalTypes.PAPER_DEEP, 10, Color(0, 0, 0, 0) if active else PortalTypes.LINE, 0 if active else 1, Vector4(9, 4, 9, 4)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(PortalTypes.ACCENT_DARK, 10, Color(0, 0, 0, 0), 0, Vector4(9, 4, 9, 4)))
	chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 10))
	chip.add_theme_color_override("font_color", PortalTypes.ON_ACCENT if active else PortalTypes.MUTED_STRONG)
	chip.add_theme_color_override("font_hover_color", PortalTypes.ON_ACCENT if active else PortalTypes.TEXT)
	chip.add_theme_color_override("font_pressed_color", PortalTypes.ON_ACCENT)
	chip.add_theme_constant_override("outline_size", 0)


func _back_to_translation_tab() -> void:
	app.go_back()


func _portal_header() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var back := _p_ghost(_pt("‹  Quay lại"), 8)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(_back_to_translation_tab)
	top.add_child(back)
	var top_fill := Control.new()
	top_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_fill)
	# Nút "Cách hoạt động" nằm hàng trên: tiêu đề dài (Übersetzungszentrum,
	# Центр переводов) không còn bị nút chen ngang làm bẻ giữa chữ.
	top.add_child(ExplainComponents.info_button(app, "hiring"))
	stack.add_child(top)
	var title := UiKit.label(_pt("Trung tâm dịch thuật"), 25, PortalTypes.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(title)
	return stack


func _portal_tabs() -> Control:
	var shell := UiKit.panel(PortalTypes.FIELD_BG, 14, PortalTypes.LINE, 1, Vector4(3, 3, 3, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	portal_tab_buttons = {}
	for tab in PortalTypes.TABS:
		var key := str(tab.get("key", ""))
		var chip := Button.new()
		chip.text = AppLanguage.t(str(tab.get("vi", "")))
		chip.focus_mode = Control.FOCUS_NONE
		chip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.custom_minimum_size = Vector2(0, 34)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		_style_portal_chip(chip, key == section)
		var target := key
		chip.pressed.connect(func() -> void: _select(target))
		portal_tab_buttons[key] = chip
		row.add_child(chip)
	return shell


# ---------------------------------------------------------------- Tab 1 · Tuyển dụng

func _portal_available_ink() -> float:
	return float(app.wallet_vault.totals().get("available", 0.0))


func _portal_taken_keys() -> Dictionary:
	var comic_accepted: Variant = app.comic_state.accepted if app.comic_state != null else {}
	return PortalEligibility.taken_keys_from(
		store.translator.get("translator_contracts", []),
		comic_accepted,
		store.translator_hiring_applications()
	)


func _portal_has_active_application(post_id: String) -> bool:
	if post_id.is_empty():
		return false
	for raw in store.translator_hiring_applications():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var application: Dictionary = raw
		if str(application.get("post_id", "")) != post_id:
			continue
		if not bool(application.get("withdrawn", false)):
			return true
	return false


func _portal_gate(row: Dictionary, pairs: Array) -> Dictionary:
	var post: Dictionary = row.get("post", {})
	var language := str(row.get("language", Marketplace.job_target(post)))
	var job := _portal_cert_job(row)
	if not Marketplace.job_matches_oriented(job, pairs):
		return {
			"ok": false,
			"code": "cert_required",
			"reason_vi": _pt("Cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s cho tin này.") % Marketplace.job_pair_display(job),
			"reason_en": "An ACTIVE translator certificate for %s is required." % Marketplace.job_pair_display(job)
		}
	var language_status := AssessTypes.LANG_ACTIVE
	if not Marketplace.job_matches_cert(job, pairs) and app.language_assessment != null:
		language_status = app.language_assessment.language_status(language)
	return PortalEligibility.evaluate(job, {
		"viewer": store.translator_viewer_identity(),
		"active_pairs": pairs,
		"language_assessment_status": language_status,
		"taken_keys": _portal_taken_keys(),
		"job_open": str(post.get("status", "Đang mở")) == "Đang mở",
		"already_applied": bool(row.get("applied", false)),
		"available_ink": _portal_available_ink(),
		"stake_ink": PortalTypes.HIRING_DEPOSIT_INK
	})


## Tin tuyển giữ đúng chiều dịch của tác phẩm: ngôn ngữ gốc -> ngôn ngữ đích.
## Chứng chỉ ZH–VI chỉ mở được tin ZH → VI, tuyệt đối không mở tin ngược lại.
func _portal_cert_job(row: Dictionary) -> Dictionary:
	var post: Dictionary = row.get("post", {})
	var source_language := str(row.get("original_language", "")).strip_edges().to_lower()
	var target_language := str(row.get("language", Marketplace.job_target(post))).strip_edges().to_lower()
	if source_language.is_empty() or target_language.is_empty():
		return post
	if Marketplace.job_source(post) == source_language and Marketplace.job_target(post) == target_language:
		return post
	var job := post.duplicate(true)
	job["source_language"] = source_language
	job["target_language"] = target_language
	return job


func _portal_listing_row(post: Dictionary, kind: String, media: String, source: Dictionary, pairs: Array) -> Dictionary:
	var story_id := str(post.get("story_id", ""))
	var language := Marketplace.job_target(post)
	var source_language := PortalTypes.original_language(source) if not source.is_empty() else str(post.get("source_language", "vi"))
	var applied: bool = app.comic_state.has_my_pending(str(post.get("id", ""))) if kind == "comic" and app.comic_state != null else _portal_has_active_application(str(post.get("id", "")))
	var cert_job := {"source_language": source_language, "target_language": language}
	var cert_ok := Marketplace.job_matches_oriented(cert_job, pairs)
	var language_status := AssessTypes.LANG_ACTIVE
	if not cert_ok and app.language_assessment != null:
		language_status = app.language_assessment.language_status(language)
	var row := {
		"kind": kind,
		"post": post,
		"id": str(post.get("id", "")),
		"story_id": story_id,
		"title": str(post.get("story_title", post.get("title", ""))),
		"author": str(post.get("author", source.get("author", ""))),
		"format": media,
		"original_language": source_language,
		"language": language,
		"language_name": _portal_lang_name(language),
		"language_status": language_status,
		"language_ok": language_status == AssessTypes.LANG_ACTIVE,
		"genre": _pt(Portal.genre_label(source, post)),
		"share_pct": PortalTypes.share_for(store, story_id, language, post),
		"page_count": int((post.get("test_image_ids", []) as Array).size()) if kind == "comic" else 0,
		"applied": applied,
		"cert_ok": cert_ok
	}
	if str(row["author"]).strip_edges().is_empty():
		row["author"] = _pt("Không rõ tác giả")
	row["gate"] = _portal_gate(row, pairs)
	return row


func _portal_listings(pairs: Array) -> Array:
	var rows: Array = []
	for raw in store.translator_hiring_posts():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var post: Dictionary = raw
		if str(post.get("status", "")) != "Đang mở":
			continue
		var story: Dictionary = store.story_by_id(str(post.get("story_id", "")))
		if str(post.get("story_title", "")).strip_edges().is_empty():
			post["story_title"] = str(story.get("title", ""))
		rows.append(_portal_listing_row(post, "novel", PortalTypes.FORMAT_NOVEL, story, pairs))
	if app.comic_state != null:
		for raw in app.comic_state.posts():
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var post: Dictionary = raw
			var comic_data: Dictionary = app.comic_state.comic(str(post.get("story_id", "")))
			rows.append(_portal_listing_row(post, "comic", PortalTypes.FORMAT_COMIC, comic_data, pairs))
	return rows


func _recruitment(col: VBoxContainer) -> void:
	var code := _portal_code()
	var pairs := _portal_pairs()
	if not portal_pair.is_empty() and not pairs.has(portal_pair):
		portal_pair = ""
	portal_rows_cache = _portal_listings(pairs)
	if pairs.is_empty():
		col.add_child(_recruit_cert_missing())
	col.add_child(_recruit_filters())
	col.add_child(UiKit.tracked(_pt("Tin tuyển đang mở").to_upper(), 7, PortalTypes.ACCENT, 1))
	hiring_rows_box = VBoxContainer.new()
	hiring_rows_box.add_theme_constant_override("separation", 8)
	col.add_child(hiring_rows_box)
	_refresh_recruitment_rows(code)


func _recruit_cert_missing() -> Control:
	# Không chặn cả trang khi chưa có chứng chỉ: tin tuyển vẫn hiển thị bên dưới,
	# mỗi tin tự ghi lý do chưa nhận được. Thẻ này chỉ nhắc đường thi chứng chỉ.
	var card := _p_card(PortalTypes.FIELD_BG, PortalTypes.LINE, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.label(_pt("Bạn chưa có chứng chỉ dịch giả nào."), 12, PortalTypes.TEXT, true))
	box.add_child(UiKit.wrap(_pt("Mọi tin tuyển bên dưới vẫn hiển thị để bạn xem; chỉ tin khớp đúng chiều Chứng chỉ Dịch giả ACTIVE mới nhận được. Thi chứng chỉ miễn phí."), 9, PortalTypes.MUTED_STRONG))
	var go := _p_primary(_pt("Thi Chứng chỉ Dịch giả"), 9, 34)
	go.pressed.connect(func() -> void:
		app.open_translator_cert()
	)
	box.add_child(go)
	return card


func _portal_listing_languages() -> Array:
	var out: Array = []
	for raw in portal_rows_cache:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var language := str((raw as Dictionary).get("language", "")).strip_edges().to_lower()
		if not language.is_empty() and not out.has(language):
			out.append(language)
	out.sort()
	return out


func _recruit_filters() -> Control:
	var card := _p_card(PortalTypes.SURFACE, PortalTypes.LINE, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked(_pt("Tìm & lọc tin tuyển dụng").to_upper(), 7, PortalTypes.ACCENT, 1))
	var cert_row := HFlowContainer.new()
	cert_row.add_theme_constant_override("h_separation", 6)
	cert_row.add_theme_constant_override("v_separation", 6)
	var cert_chips: Array = []
	for entry in [["", "Tất cả tin"], ["match", "Có thể nhận"]]:
		var chip := Button.new()
		chip.text = _pt(str(entry[1]))
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 30)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		chip.set_meta("cert", str(entry[0]))
		_style_portal_pill(chip, portal_cert_filter == str(entry[0]))
		chip.pressed.connect(func() -> void:
			portal_cert_filter = str(chip.get_meta("cert", ""))
			for item in cert_chips:
				var other: Button = item
				_style_portal_pill(other, str(other.get_meta("cert", "")) == portal_cert_filter)
			_refresh_recruitment_rows(_portal_code())
		)
		cert_chips.append(chip)
		cert_row.add_child(chip)
	box.add_child(cert_row)
	var search := LineEdit.new()
	search.placeholder_text = _pt("Tìm truyện, tác giả, thể loại…")
	search.text = portal_query
	search.custom_minimum_size = Vector2(0, 34)
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	search.add_theme_color_override("font_color", PortalTypes.TEXT)
	search.add_theme_color_override("font_placeholder_color", PortalTypes.MUTED)
	search.add_theme_color_override("caret_color", PortalTypes.ACCENT)
	search.add_theme_stylebox_override("normal", UiKit.box(PortalTypes.FIELD_BG, 9, PortalTypes.LINE, 1, Vector4(10, 7, 10, 7)))
	search.add_theme_stylebox_override("focus", UiKit.box(PortalTypes.FIELD_BG, 9, PortalTypes.ACCENT, 1, Vector4(10, 7, 10, 7)))
	search.text_changed.connect(func(text: String) -> void:
		portal_query = text
		_refresh_recruitment_rows(_portal_code())
	)
	portal_search_edit = search
	box.add_child(search)
	var format_row := HBoxContainer.new()
	format_row.add_theme_constant_override("separation", 6)
	var format_chips: Array = []
	for entry in [["", _pt("Tất cả")], [PortalTypes.FORMAT_NOVEL, _pt("Truyện chữ")], [PortalTypes.FORMAT_COMIC, _pt("Truyện tranh")]]:
		var key := str(entry[0])
		var chip := Button.new()
		chip.text = AppLanguage.t(str(entry[1]))
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 30)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		chip.set_meta("fmt", key)
		_style_portal_pill(chip, portal_format == key)
		chip.pressed.connect(func() -> void:
			portal_format = key
			for item in format_chips:
				var other: Button = item
				_style_portal_pill(other, str(other.get_meta("fmt", "")) == portal_format)
			_refresh_recruitment_rows(_portal_code())
		)
		format_chips.append(chip)
		format_row.add_child(chip)
	box.add_child(format_row)
	box.add_child(UiKit.wrap(_pt("Hiển thị mọi tin tuyển đang mở của mọi tác giả; tin chưa khớp đúng chiều chứng chỉ Dịch giả ACTIVE sẽ hiện lý do và không cho nhận nhiệm vụ."), 8, PortalTypes.MUTED_STRONG))
	return card


## Có thể nhận ngay: cổng đã qua đủ tự dịch / đúng chiều chứng chỉ / ngôn ngữ
## đích chưa có dịch giả / chưa gửi hồ sơ / đủ 200 INK cọc.
func _portal_can_accept(row: Dictionary) -> bool:
	if bool(row.get("applied", false)):
		return false
	return bool((row.get("gate", {}) as Dictionary).get("ok", false))


func _refresh_recruitment_rows(code: String) -> void:
	if not is_instance_valid(hiring_rows_box):
		return
	for child in hiring_rows_box.get_children():
		hiring_rows_box.remove_child(child)
		child.queue_free()
	# Mặc định giữ MỌI tin đang mở của mọi tác giả; chỉ chip "Có thể nhận"
	# mới lọc theo đúng chứng chỉ Dịch giả ACTIVE của tài khoản hiện tại.
	var eligible: Array = []
	for raw in portal_rows_cache:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var listed: Dictionary = raw
		if portal_cert_filter == "match" and not _portal_can_accept(listed):
			continue
		eligible.append(listed)
	if not portal_pair.is_empty():
		var wanted_pair := Marketplace.oriented_pair_key_from_label(portal_pair)
		var matched: Array = []
		for raw in eligible:
			var row: Dictionary = raw
			if Marketplace.oriented_pair_key(str(row.get("original_language", "")), str(row.get("language", ""))) == wanted_pair:
				matched.append(raw)
		eligible = matched
	var rows: Array = Portal.filter_rows(eligible, portal_query, portal_language, portal_format)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := bool((a.get("gate", {}) as Dictionary).get("ok", false))
		var right := bool((b.get("gate", {}) as Dictionary).get("ok", false))
		if left != right:
			return left
		return str(a.get("title", "")) < str(b.get("title", ""))
	)
	var blocked_total := 0
	for raw in rows:
		if not _portal_can_accept(raw):
			blocked_total += 1
	var blocked_header_done := false
	for raw in rows:
		if blocked_total > 0 and not blocked_header_done and not _portal_can_accept(raw) and portal_cert_filter != "match":
			blocked_header_done = true
			var blocked_hdr := UiKit.tracked(_pt("%d tin chưa thể nhận — lý do ghi trên từng tin") % blocked_total, 7, PortalTypes.MUTED, 1)
			blocked_hdr.autowrap_mode = _p_list_wrap_mode()
			blocked_hdr.custom_minimum_size = Vector2.ZERO
			hiring_rows_box.add_child(blocked_hdr)
		hiring_rows_box.add_child(_recruitment_card(raw, code))
	if rows.is_empty():
		if portal_cert_filter == "match":
			hiring_rows_box.add_child(_p_note(_pt("Chưa có tin nào bạn có thể nhận bằng chứng chỉ hiện tại. Thi Chứng chỉ Dịch giả đúng chiều cần tuyển, hoặc chọn Tất cả tin để xem lý do từng tin.")))
		else:
			hiring_rows_box.add_child(_p_note(_pt("Không có tin tuyển nào khớp từ khóa, ngôn ngữ và định dạng đang lọc.")))
	var shown := rows.size()
	var count_text := "%d tin có thể nhận" if portal_cert_filter == "match" else "%d tin hiển thị"
	var count_label := UiKit.tracked(_pt(count_text) % shown, 6, PortalTypes.MUTED, 1)
	count_label.autowrap_mode = _p_list_wrap_mode()
	count_label.custom_minimum_size = Vector2.ZERO
	hiring_rows_box.add_child(count_label)


func _recruitment_card(row: Dictionary, code: String) -> Control:
	var card := _p_card(PortalTypes.SURFACE, PortalTypes.LINE, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 5)
	top.add_theme_constant_override("v_separation", 4)
	top.add_child(_p_format_badge(PortalTypes.format_label(str(row.get("format", "")))))
	top.add_child(UiKit.badge(PortalTypes.pair_text(str(row.get("original_language", "vi")), str(row.get("language", ""))), PortalTypes.TEXT, PortalTypes.FIELD_BG))
	top.add_child(UiKit.spacer())
	if str(row.get("kind", "")) == "comic":
		top.add_child(UiKit.badge(_pt("Bài test %d trang · đạt chuẩn kích thước") % int(row.get("page_count", 0)), PortalTypes.MUTED_STRONG, PortalTypes.FIELD_BG))
	box.add_child(top)
	var title := UiKit.label(str(row.get("title", "")), 13, PortalTypes.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap("%s %s · %s" % [_pt("Tác giả"), str(row.get("author", "")), str(row.get("genre", ""))], 8, PortalTypes.MUTED))
	var job_share_pct := float(row.get("share_pct", PortalTypes.UNSET_SHARE_PCT))
	if job_share_pct >= 0.0:
		box.add_child(UiKit.wrap(_pt("Dịch giả nhận %s doanh thu mở khóa · tác giả %s · nền tảng 10%%") % [
			PortalTypes.share_text(job_share_pct, code),
			PortalTypes.share_text(90.0 - job_share_pct, code)
		], 8, PortalTypes.GOLD))
	else:
		box.add_child(UiKit.wrap(_pt("Tin tuyển chưa đặt tỷ lệ chia; tác giả sẽ chốt trước khi bản dịch được mở khóa."), 8, PortalTypes.MUTED_STRONG))
	box.add_child(UiKit.wrap(_pt("Cọc %s · chờ %d ngày nếu không được chọn") % [
		PortalTypes.ink_pi_text(PortalTypes.HIRING_DEPOSIT_INK, code),
		PortalTypes.WAITLIST_DAYS
	], 8, PortalTypes.MUTED_STRONG))
	var gate: Dictionary = row.get("gate", {})
	if bool(gate.get("ok", false)):
		var action := _p_primary(_pt("Xem & ứng tuyển"), 9, 34)
		action.pressed.connect(func() -> void: _portal_apply(row))
		box.add_child(action)
	elif str(gate.get("code", "")) == "already_applied":
		var done := _p_primary(_pt("Đã gửi hồ sơ"), 9, 34)
		done.disabled = true
		box.add_child(done)
	elif str(gate.get("code", "")) == "cert_required":
		# Thông báo đúng chiều: tin EN→VI chỉ nhận chứng chỉ en->vi; chứng chỉ
		# vi->en không mở được tin này.
		var want := _portal_cert_job(row)
		box.add_child(UiKit.wrap(_pt("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s.") % [
			Marketplace.job_direction_display(want), _portal_pairs_text()
		], 8, PortalTypes.DANGER))
		box.add_child(UiKit.wrap(_pt("Hồ sơ chưa được gửi và 200 INK chưa bị khóa."), 8, PortalTypes.MUTED_STRONG))
		var go := _p_ghost(_pt("Thi Chứng chỉ Dịch giả"), 9)
		go.custom_minimum_size = Vector2(0, 32)
		go.pressed.connect(func() -> void: _open_portal_cert_sheet(row))
		box.add_child(go)
	else:
		box.add_child(UiKit.wrap(PortalEligibility.reason_text(gate, code), 8, PortalTypes.DANGER))
		var blocked := _p_primary(_pt("Xem & ứng tuyển"), 9, 34)
		blocked.disabled = true
		box.add_child(blocked)
	return card


func _portal_apply(row: Dictionary) -> void:
	var code := _portal_code()
	var gate := _portal_gate(row, _portal_pairs())
	if not bool(gate.get("ok", false)):
		var gate_code := str(gate.get("code", ""))
		if gate_code == "language_exam_required":
			app.open_language_assessment(str(row.get("language", "")))
		elif gate_code == "cert_required":
			_open_portal_cert_sheet(row)
		else:
			app.toast(PortalEligibility.reason_text(gate, code))
		return
	if str(row.get("kind", "")) == "comic":
		_open_comic_application(row)
		return
	_open_hiring_application(row.get("post", {}))


func _open_portal_cert_sheet(row: Dictionary) -> void:
	var code := _portal_code()
	var sheet: Dictionary = app.open_sheet(_pt("Thi Chứng chỉ Dịch giả"), 380.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(row.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap(_pt("Cần Chứng chỉ Dịch giả ACTIVE cho ngôn ngữ đích."), 9, UiKit.INK_2))
	box.add_child(UiKit.wrap("%s → %s · %s" % [
		_portal_lang_name(str(row.get("original_language", "vi"))),
		_portal_lang_name(str(row.get("language", ""))),
		_pt("Cọc %s · chờ %d ngày nếu không được chọn") % [PortalTypes.ink_text(PortalTypes.HIRING_DEPOSIT_INK, code), PortalTypes.WAITLIST_DAYS]
	], 9, UiKit.MUTED))
	var go := UiKit.button(_pt("Thi Chứng chỉ Dịch giả"), true, 10)
	go.custom_minimum_size = Vector2(0, 40)
	go.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translator_cert(str(row.get("language", "")))
	)
	sheet["footer"].add_child(go)


# ---------------------------------------------------------------- Tab 2 · Phụ trách

func _managed(col: VBoxContainer) -> void:
	var code := _portal_code()
	col.add_child(_p_section_head(
		_pt("Dự án đang phụ trách"),
		_pt("Cặp ngôn ngữ, tỷ lệ chia INK mở khóa chương, tiến độ và cảnh báo chất lượng của từng bộ truyện.")
	))
	managed_cache = _managed_rows()
	if managed_cache.is_empty():
		col.add_child(_p_note(_pt("Không có dự án nào.")))
		return
	for raw in managed_cache:
		col.add_child(_managed_card(raw, code))
	col.add_child(UiKit.wrap(_pt("Doanh thu bản dịch khóa 90 ngày") + " · 100 INK = 1 Pi", 8, PortalTypes.MUTED))


func _managed_rows() -> Array:
	var rows: Array = []
	var by_key: Dictionary = {}
	for raw in store.translator_projects():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var project_row := _managed_row_from_project(raw)
		var project_key := str(project_row.get("key", ""))
		if project_key.is_empty():
			continue
		rows.append(project_row)
		by_key[project_key] = project_row
	for raw in store.translator.get("translator_contracts", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		var story_id := str(contract.get("story_id", ""))
		var language := str(contract.get("language", "")).strip_edges().to_lower()
		if story_id.is_empty() or language.is_empty():
			continue
		var contract_key := "%s|%s" % [story_id, language]
		if by_key.has(contract_key):
			var existing: Dictionary = by_key[contract_key]
			existing["contract"] = contract
			existing["contract_status"] = str(contract.get("status", ""))
			existing["share_pct"] = PortalTypes.share_for(store, story_id, language)
			continue
		var contract_row := _managed_row_from_contract(contract)
		rows.append(contract_row)
		by_key[contract_key] = contract_row
	for raw in rows:
		var row: Dictionary = raw
		row["warning"] = _managed_warning(row)
	return rows


func _managed_row_from_project(project: Dictionary) -> Dictionary:
	var story_id := str(project.get("story_id", ""))
	var language := str(project.get("code", "en")).strip_edges().to_lower()
	var story := store.story_by_id(story_id)
	var comic := store.comic_by_id(story_id)
	var source := story if not story.is_empty() else comic
	var media := PortalTypes.FORMAT_COMIC if not comic.is_empty() else PortalTypes.FORMAT_NOVEL
	var progress := Portal.progress_for(store, story_id, language)
	var done := int(project.get("chapters_done", 0))
	if done <= 0:
		done = int(progress.get("published", 0))
	var total := maxi(int(project.get("chapters_total", 0)), int(progress.get("total", 0)))
	var title := str(source.get("title", project.get("story", "")))
	var author := str(source.get("author", project.get("author", "")))
	return {
		"key": "%s|%s" % [story_id, language],
		"story_id": story_id,
		"language": language,
		"project_id": str(project.get("id", "")),
		"title": title if not title.is_empty() else _pt("Không tìm thấy dự án dịch."),
		"author": author if not author.is_empty() else _pt("Không rõ tác giả"),
		"format": media,
		"original_language": PortalTypes.original_language(source),
		"share_pct": PortalTypes.share_for(store, story_id, language),
		"done": done,
		"total": maxi(total, done),
		"status_text": str(project.get("status", "")),
		"contract": {},
		"contract_status": "",
		"removed": false
	}


func _managed_row_from_contract(contract: Dictionary) -> Dictionary:
	var story_id := str(contract.get("story_id", ""))
	var language := str(contract.get("language", "")).strip_edges().to_lower()
	var story := store.story_by_id(story_id)
	var comic := store.comic_by_id(story_id)
	var source := story if not story.is_empty() else comic
	var media := PortalTypes.FORMAT_COMIC if not comic.is_empty() else PortalTypes.FORMAT_NOVEL
	var progress := Portal.progress_for(store, story_id, language)
	var status := str(contract.get("status", ""))
	var title := str(contract.get("story_title", source.get("title", "")))
	var author := str(contract.get("author", source.get("author", "")))
	return {
		"key": "%s|%s" % [story_id, language],
		"story_id": story_id,
		"language": language,
		"project_id": "",
		"title": title if not title.is_empty() else _pt("Không tìm thấy dự án dịch."),
		"author": author if not author.is_empty() else _pt("Không rõ tác giả"),
		"format": media,
		"original_language": PortalTypes.original_language(source),
		"share_pct": PortalTypes.share_for(store, story_id, language),
		"done": int(progress.get("published", 0)),
		"total": maxi(int(progress.get("total", 0)), int(progress.get("published", 0))),
		"status_text": "",
		"contract": contract,
		"contract_status": status,
		"removed": status.to_upper().begins_with("ENDED_STORY_DELETED") or source.is_empty()
	}


func _managed_quality_case(story_id: String, language: String) -> Dictionary:
	var flow: Variant = store.translator.get("recruitment_flow", {})
	if typeof(flow) != TYPE_DICTIONARY:
		return {}
	var cases: Variant = (flow as Dictionary).get("quality_cases", {})
	if typeof(cases) != TYPE_DICTIONARY:
		return {}
	for raw in (cases as Dictionary).values():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if str(case_data.get("language", "")).to_lower() != language.to_lower():
			continue
		if str(case_data.get("status", "")) == RecruitmentTypes.QUALITY_PENDING:
			return case_data
	return {}


func _managed_warning(row: Dictionary) -> Dictionary:
	var case_data: Dictionary = app.report_center.translator_case_for(str(row.get("story_id", "")), str(row.get("language", "")))
	if not case_data.is_empty():
		var text := CaseUi.status_text(case_data)
		if CaseUi.is_choice_open(case_data):
			text = _pt("Hội đồng kết luận vi phạm · bạn có 72 giờ để Chấp nhận hoặc Khiếu nại")
		return {"kind": "report_center", "text": text, "case": case_data}
	var contract: Dictionary = row.get("contract", {})
	var breach := str(contract.get("quality_breach_status", ""))
	var count := int(contract.get("warning_count", 0))
	if not breach.is_empty() or count > 0:
		var note := str(contract.get("last_warning_note", "")).strip_edges()
		var text := _pt("Cảnh báo chất lượng")
		if not note.is_empty():
			text += ": " + note
		return {"kind": "warning", "text": text}
	return {}


func _managed_card(row: Dictionary, code: String) -> Control:
	var card := _p_card(PortalTypes.SURFACE, PortalTypes.LINE, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	top.add_child(_p_format_badge(PortalTypes.format_label(str(row.get("format", "")))))
	top.add_child(UiKit.badge(PortalTypes.pair_text(str(row.get("original_language", "vi")), str(row.get("language", ""))), PortalTypes.TEXT, PortalTypes.FIELD_BG))
	var contract_status := str(row.get("contract_status", ""))
	var status_text := PortalTypes.contract_label(contract_status, code) if not contract_status.is_empty() else _pt(str(row.get("status_text", "")))
	var status_label := UiKit.label(status_text, 8, PortalTypes.MUTED_STRONG)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(status_label)
	box.add_child(top)
	var title := UiKit.label(str(row.get("title", "")), 13, PortalTypes.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap("%s %s · %s %s" % [
		_pt("Tác giả"), str(row.get("author", "")),
		_pt("Tỷ lệ chia INK") + ":", PortalTypes.share_text(float(row.get("share_pct", PortalTypes.DEFAULT_SHARE_PCT)), code)
	], 8, PortalTypes.MUTED))
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 8)
	var done := int(row.get("done", 0))
	var total := maxi(int(row.get("total", 0)), 1)
	progress_row.add_child(_bar(done, total, PortalTypes.GOLD, 5, PortalTypes.FIELD_BG))
	progress_row.add_child(UiKit.label(_pt("%d/%d chương") % [mini(done, total), total], 8, PortalTypes.MUTED_STRONG))
	box.add_child(progress_row)
	var lock := Portal.translation_lock(app.wallet_vault.translation, str(row.get("story_id", "")), int(Time.get_unix_time_from_system()))
	if bool(lock.get("has_lock", false)):
		var locked_share := float(lock.get("locked_ink", 0.0))
		box.add_child(UiKit.wrap("%s: %s · %s" % [
			_pt("INK thực nhận đang khóa 90 ngày"),
			PortalTypes.ink_text(locked_share, code),
			_pt("%d ngày") % int(lock.get("days_left", 0))
		], 8, PortalTypes.GOLD))
	var warning: Dictionary = row.get("warning", {})
	var warning_case: Dictionary = warning.get("case", {})
	if not warning_case.is_empty():
		box.add_child(CaseUi.translator_case_card(app, warning_case, func() -> void: _render(), true))
	elif not warning.is_empty():
		box.add_child(UiKit.wrap(str(warning.get("text", "")), 8, PortalTypes.DANGER))
	if bool(row.get("removed", false)):
		var removed := _p_primary(_pt("Truyện đã bị xóa khỏi ứng dụng"), 9, 34)
		removed.disabled = true
		box.add_child(removed)
		return card
	var project_id := str(row.get("project_id", ""))
	if project_id.is_empty():
		var closed := _p_primary(PortalTypes.contract_label(contract_status, code), 9, 34)
		closed.disabled = true
		box.add_child(closed)
		return card
	var open := _p_primary(_pt("Viết chương"), 9, 34)
	open.pressed.connect(func() -> void:
		current_project = project_id
		_render()
	)
	box.add_child(open)
	return card


# ---------------------------------------------------------------- Trình dịch chương

func _confirmed_translation_violation(project: Dictionary) -> Dictionary:
	if project.is_empty() or app == null or app.report_center == null:
		return {}
	var story_id := str(project.get("story_id", ""))
	var language := str(project.get("code", "")).strip_edges().to_lower()
	for raw in app.report_center.translator_translation_cases():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if str(case_data.get("content_language", "")).strip_edges().to_lower() != language:
			continue
		if ReportCenterTypes.is_confirmed_violation(case_data):
			return case_data
	return {}


func _translation_write_allowed(project: Dictionary) -> bool:
	var confirmed_case := _confirmed_translation_violation(project)
	if confirmed_case.is_empty():
		return true
	app.toast(_pt("Trung tâm Tố cáo đã xác nhận vi phạm bản dịch này; không thể viết hoặc quản lý chương dịch."))
	return false


func _translation_blocked_page(project: Dictionary) -> Control:
	var page := MobileUi.page(16, 6, 26)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 10)
	col.add_child(UiKit.tracked(_pt("ĐÃ XÁC NHẬN VI PHẠM"), 7, UiKit.ACCENT, 1))
	col.add_child(UiKit.label(str(project.get("story", project.get("title", _pt("Tác phẩm")))), 16, UiKit.INK, true))
	col.add_child(UiKit.wrap(_pt("Trung tâm Tố cáo đã xác nhận vi phạm bản dịch này. Quyền viết và quản lý bản dịch đang bị khóa."), 9, UiKit.INK_2))
	var back := _p_ghost(_pt("Về danh sách phụ trách"), 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_close_portal_editor)
	col.add_child(back)
	return page["scroll"]


func _close_portal_editor() -> void:
	current_project = ""
	_render()


func _portal_editor_page() -> Control:
	var code := _portal_code()
	var page := MobileUi.page(16, 6, 26)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 10)
	var project := store.translator_project(current_project)
	if project.is_empty():
		col.add_child(_p_note(_pt("Không tìm thấy dự án dịch.")))
		var leave := _p_ghost(_pt("Về danh sách phụ trách"), 10)
		leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		leave.pressed.connect(_close_portal_editor)
		col.add_child(leave)
		return page["scroll"]
	if not _translation_write_allowed(project):
		return _translation_blocked_page(project)
	var story_id := str(project.get("story_id", ""))
	var story := store.story_by_id(story_id)
	var comic := store.comic_by_id(story_id)
	var media := PortalTypes.FORMAT_COMIC if not comic.is_empty() else PortalTypes.FORMAT_NOVEL
	var source := story if not story.is_empty() else comic
	var language := str(project.get("code", "en")).strip_edges().to_lower()
	var chapter_index := int(project.get("chapters_done", 0)) + 1
	var total := maxi(int(project.get("chapters_total", 0)), chapter_index)
	var back := _p_ghost(_pt("‹ Phụ trách"), 9)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(_close_portal_editor)
	col.add_child(back)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(project.get("story", source.get("title", ""))), 18, PortalTypes.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(title)
	title_row.add_child(_p_format_badge(PortalTypes.format_label(media)))
	col.add_child(title_row)
	col.add_child(UiKit.tracked("%s · %s" % [
		PortalTypes.pair_text(PortalTypes.original_language(source), language),
		_pt("Chương %d/%d") % [chapter_index, total]
	], 7, PortalTypes.ACCENT, 1))
	if media == PortalTypes.FORMAT_COMIC:
		_comic_editor_body(col, story_id, chapter_index, code)
	else:
		_novel_editor_body(col, project, story_id, chapter_index)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 7)
	if media != PortalTypes.FORMAT_COMIC:
		var save := _p_ghost(_pt("Lưu nháp"), 10)
		save.custom_minimum_size = Vector2(0, 38)
		save.pressed.connect(_portal_save_draft)
		foot.add_child(save)
	var submit := _p_primary(_pt("Nộp chương %d") % chapter_index, 10, 38)
	submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit.pressed.connect(func() -> void: _portal_submit(media))
	foot.add_child(submit)
	col.add_child(foot)
	return page["scroll"]


func _portal_source_text(story_id: String, chapter_index: int) -> String:
	var chapter: Dictionary = store.get_chapter(story_id, chapter_index)
	var paragraphs: Array = chapter.get("body", [])
	var parts: Array = []
	for paragraph in paragraphs:
		parts.append(str(paragraph))
	var text := "\n\n".join(PackedStringArray(parts))
	return text


func _novel_editor_body(col: VBoxContainer, project: Dictionary, story_id: String, chapter_index: int) -> void:
	var source_text := _portal_source_text(story_id, chapter_index)
	var source_card := _p_card(PortalTypes.FIELD_BG, PortalTypes.LINE, Vector4(12, 10, 12, 10))
	var source_box := VBoxContainer.new()
	source_box.add_theme_constant_override("separation", 5)
	source_card.add_child(source_box)
	source_box.add_child(UiKit.tracked(_pt("Bản gốc · khóa"), 6, PortalTypes.MUTED_STRONG, 1))
	if source_text.strip_edges().is_empty():
		source_box.add_child(UiKit.wrap(_pt("Bản gốc của chương này chưa có nội dung."), 9, PortalTypes.MUTED))
	else:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 140)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.get_v_scroll_bar().modulate = Color(0, 0, 0, 0)
		var body := RichTextLabel.new()
		body.bbcode_enabled = false
		body.fit_content = true
		body.scroll_active = false
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_font_override("normal_font", UiKit.serif_font())
		body.add_theme_font_size_override("normal_font_size", UiKit.readable_font_size(9))
		body.add_theme_color_override("default_color", PortalTypes.MUTED_STRONG)
		body.text = source_text
		scroll.add_child(body)
		source_box.add_child(scroll)
	col.add_child(source_card)

	var target_card := _p_card(PortalTypes.SURFACE, PortalTypes.LINE, Vector4(12, 10, 12, 10))
	var target_box := VBoxContainer.new()
	target_box.add_theme_constant_override("separation", 5)
	target_card.add_child(target_box)
	target_box.add_child(UiKit.tracked(_pt("Bản dịch"), 6, PortalTypes.ACCENT, 1))
	var draft := TextEdit.new()
	draft.custom_minimum_size = Vector2(0, 220)
	draft.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	draft.placeholder_text = _pt("Nội dung chương dịch…")
	draft.text = str(project.get("draft", ""))
	draft.add_theme_font_override("font", UiKit.ui_font())
	draft.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	draft.add_theme_color_override("font_color", PortalTypes.TEXT)
	draft.add_theme_color_override("font_placeholder_color", PortalTypes.MUTED)
	draft.add_theme_color_override("caret_color", PortalTypes.ACCENT)
	draft.add_theme_stylebox_override("normal", UiKit.box(PortalTypes.FIELD_BG, 9, PortalTypes.LINE, 1, Vector4(10, 8, 10, 8)))
	draft.add_theme_stylebox_override("focus", UiKit.box(PortalTypes.FIELD_BG, 9, PortalTypes.ACCENT, 1, Vector4(10, 8, 10, 8)))
	draft.text_changed.connect(_refresh_editor_count)
	target_box.add_child(draft)
	editor_draft = draft
	editor_count = UiKit.label(_pt("%d từ") % store.translator_word_count(draft.text), 8, PortalTypes.MUTED)
	editor_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	target_box.add_child(editor_count)
	col.add_child(target_card)


func _refresh_editor_count() -> void:
	if editor_count != null and is_instance_valid(editor_count) and editor_draft != null and is_instance_valid(editor_draft):
		editor_count.text = _pt("%d từ") % store.translator_word_count(editor_draft.text)


func _comic_editor_body(col: VBoxContainer, story_id: String, chapter_index: int, code: String) -> void:
	var images: Array = store.comic_chapter_images(story_id, chapter_index)
	editor_comic_images = images
	var spec_card := _p_card(PortalTypes.FIELD_BG, PortalTypes.LINE, Vector4(12, 10, 12, 10))
	var spec_box := VBoxContainer.new()
	spec_box.add_theme_constant_override("separation", 4)
	spec_card.add_child(spec_box)
	spec_box.add_child(UiKit.tracked(_pt("Chuẩn ảnh COMIC"), 6, PortalTypes.MUTED, 1))
	for line in PageSpec.spec_lines(code):
		spec_box.add_child(UiKit.wrap(str(line), 8, PortalTypes.MUTED_STRONG))
	col.add_child(spec_card)
	if images.is_empty():
		editor_comic_rows = []
		editor_comic_ids = []
		editor_comic_error = _pt("Bản dịch truyện tranh cần ít nhất một trang ảnh đạt chuẩn.")
		col.add_child(_p_note(_pt("Chương này chưa có ảnh nguồn.")))
		return
	var check := PageSpec.validate_pages(images, code)
	var rows: Array = check.get("rows", [])
	editor_comic_rows = rows
	var passing: Dictionary = {}
	for raw in rows:
		if bool((raw as Dictionary).get("ok", false)):
			passing[str((raw as Dictionary).get("id", ""))] = true
	var kept: Array = []
	for id in editor_comic_ids:
		if passing.has(str(id)):
			kept.append(str(id))
	editor_comic_ids = kept
	editor_comic_error = "" if not editor_comic_ids.is_empty() else _pt("Chưa chọn trang nào.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.tracked(_pt("Trang truyện"), 6, PortalTypes.MUTED, 1))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label(_pt("%d/%d trang đạt chuẩn") % [int(check.get("passed_count", 0)), rows.size()], 8, PortalTypes.MUTED_STRONG))
	col.add_child(head)
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for index in range(rows.size()):
		grid.add_child(_comic_page_toggle(rows[index], index))
	col.add_child(grid)
	if int(check.get("failed_count", 0)) > 0:
		col.add_child(UiKit.wrap(_pt("%d trang chưa đạt chuẩn kích thước.") % int(check.get("failed_count", 0)), 8, PortalTypes.DANGER))
	col.add_child(UiKit.wrap(editor_comic_error, 8, PortalTypes.DANGER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var select_all := _p_ghost(_pt("Chọn trang đạt chuẩn"), 9)
	select_all.custom_minimum_size = Vector2(0, 30)
	select_all.pressed.connect(_select_passing_pages)
	actions.add_child(select_all)
	var clear := _p_ghost(_pt("Bỏ chọn"), 9)
	clear.custom_minimum_size = Vector2(0, 30)
	clear.pressed.connect(func() -> void:
		editor_comic_ids = []
		_render()
	)
	actions.add_child(clear)
	col.add_child(actions)


func _comic_page_toggle(row: Dictionary, index: int) -> Control:
	var id := str(row.get("id", ""))
	var ok := bool(row.get("ok", false))
	var selected := editor_comic_ids.has(id)
	var chip := Button.new()
	chip.text = "%s\n%d×%d" % [_pt("Trang %02d") % (index + 1), int(row.get("width", 0)), int(row.get("height", 0))]
	chip.focus_mode = Control.FOCUS_NONE
	chip.custom_minimum_size = Vector2(92, 54)
	chip.add_theme_font_override("font", UiKit.ui_font())
	chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))
	if not ok:
		chip.disabled = true
		chip.add_theme_stylebox_override("disabled", UiKit.box(PortalTypes.FIELD_BG, 9, PortalTypes.DANGER, 1, Vector4(6, 5, 6, 5)))
		chip.add_theme_color_override("font_disabled_color", PortalTypes.DANGER)
		return chip
	_style_portal_pill(chip, selected)
	chip.pressed.connect(func() -> void: _toggle_editor_page(id))
	return chip


func _toggle_editor_page(id: String) -> void:
	if editor_comic_ids.has(id):
		editor_comic_ids.erase(id)
	else:
		editor_comic_ids.append(id)
	_render()


func _select_passing_pages() -> void:
	var ids: Array = []
	for raw in editor_comic_rows:
		var row: Dictionary = raw
		if bool(row.get("ok", false)):
			ids.append(str(row.get("id", "")))
	editor_comic_ids = ids
	_render()


func _portal_save_draft() -> void:
	if editor_draft == null or not is_instance_valid(editor_draft):
		return
	var project := store.translator_project(current_project)
	if not _translation_write_allowed(project):
		return
	var text := editor_draft.text
	store.translator_save_draft(current_project, text)
	if not project.is_empty():
		project["draft"] = text
	app.toast(_pt("Đã lưu nháp trên máy."))


func _portal_submit(media: String) -> void:
	var current: Dictionary = store.translator_project(current_project)
	if not _translation_write_allowed(current):
		return
	var text := ""
	if media == PortalTypes.FORMAT_COMIC:
		if editor_comic_ids.is_empty():
			app.toast(_pt("Chưa chọn trang nào."))
			return
		for raw in editor_comic_rows:
			var row: Dictionary = raw
			if not editor_comic_ids.has(str(row.get("id", ""))):
				continue
			if not bool(row.get("ok", false)):
				app.toast(_pt("Bản dịch truyện tranh cần ít nhất một trang ảnh đạt chuẩn."))
				return
	else:
		text = editor_draft.text if editor_draft != null and is_instance_valid(editor_draft) else ""
		if store.translator_word_count(text) < 20:
			app.toast(_pt("Cần ít nhất 20 từ để nộp."))
			return
	var result: Dictionary = store.translator_submit_chapter(current_project, text)
	if not bool(result.get("ok", false)):
		app.toast(_pt("Chưa nộp được chương."))
		return
	var project: Dictionary = result.get("project", {})
	app.toast(_pt("Đã nộp chương %d · đã cập nhật mục lục bản dịch.") % int(project.get("chapters_done", 0)))
	current_project = ""
	_render()


func _role_allowed() -> bool:
	return store.review_center_allowed() if review_center_mode else store.translator_center_allowed()


func _native_cert_ready() -> bool:
	var exam: Variant = app.language_exam
	if exam == null:
		return false
	for entry in exam.active_languages():
		var code := WorldLanguages.canonicalize(str(entry))
		if code.is_empty():
			continue
		if exam.has_method("native_evidence_status") and str(exam.call("native_evidence_status", code)) == "ACTIVE":
			return true
	return false


func _native_cert_gate_page() -> Control:
	var page := MobileUi.page(18, 4, 30)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Cần Chứng chỉ ngôn ngữ bản địa", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	box.add_child(head)
	box.add_child(UiKit.wrap("Chứng chỉ đánh giá chỉ mở sau khi bạn thi đạt Chứng chỉ ngôn ngữ bản địa. Hãy hoàn thành bài thi ngôn ngữ bản địa trước rồi quay lại Trung tâm đánh giá.", 9, UiKit.INK_2))
	var exam := UiKit.button("Thi chứng chỉ ngôn ngữ bản địa", true, 10)
	exam.custom_minimum_size = Vector2(0, 36)
	exam.pressed.connect(func() -> void: app.open_language_exam(""))
	box.add_child(exam)
	var back := UiKit.ghost_button("‹ Quay lại", 10)
	back.custom_minimum_size = Vector2(0, 34)
	back.pressed.connect(func() -> void: app.go_back())
	box.add_child(back)
	col.add_child(card)
	return page["scroll"]


func _role_gate_page() -> Control:
	var page := MobileUi.page(18, 4, 30)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)
	_role_gate_content(col)
	return page["scroll"]


func _role_gate_content(col: VBoxContainer) -> void:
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
		box.add_child(UiKit.wrap("Bạn đang ở vai %s. Trung tâm dịch thuật mở theo Chứng chỉ Dịch giả ACTIVE cho đúng cặp ngôn ngữ; tác giả cũng có thể nhận dịch truyện của tác giả khác, nhưng tuyệt đối không được tự dịch truyện của chính mình." % store.role_name(), 9, UiKit.INK_2))
	var unlocks: Array = store.role_unlocks("reader" if review_center_mode else "translator")
	for entry in unlocks:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiKit.label("✓", 9, UiKit.OK, true))
		line.add_child(UiKit.wrap(str(entry), 9, UiKit.INK_2))
		box.add_child(line)
	if not review_center_mode:
		var btn := UiKit.button("Thi Chứng chỉ Dịch giả", true, 10)
		btn.custom_minimum_size = Vector2(0, 36)
		btn.pressed.connect(func() -> void: app.open_translator_cert())
		box.add_child(btn)
	col.add_child(card)
	col.add_child(UiKit.wrap("Thi chứng chỉ miễn phí; huy hiệu Dịch giả chỉ bật khi có chứng chỉ ACTIVE và được tác giả chấp nhận hợp đồng.", 8, UiKit.MUTED))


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
	var card := UiKit.panel(UiKit.PINE, 17, UiKit.PINE_LINE, 1, Vector4(14, 12, 14, 12))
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
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.text_changed.connect(func(text: String) -> void:
		portal_query = text
		_refresh_hiring_rows()
	)
	portal_search_edit = search
	box.add_child(search)
	var cert_row := HFlowContainer.new()
	cert_row.add_theme_constant_override("h_separation", 6)
	cert_row.add_theme_constant_override("v_separation", 6)
	var cert_chips: Array = []
	for pair in [["", "Tất cả tin"], ["match", "Có thể nhận"]]:
		var cert_key := str(pair[0])
		var cert_chip := Button.new()
		cert_chip.text = _pt(str(pair[1]))
		cert_chip.focus_mode = Control.FOCUS_NONE
		cert_chip.custom_minimum_size = Vector2(0, 32)
		cert_chip.add_theme_font_override("font", UiKit.ui_font())
		cert_chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		cert_chip.set_meta("cert", cert_key)
		_style_format_chip(cert_chip, portal_cert_filter == cert_key)
		cert_chip.pressed.connect(func() -> void:
			portal_cert_filter = str(cert_chip.get_meta("cert", ""))
			for item in cert_chips:
				var other: Button = item
				_style_format_chip(other, str(other.get_meta("cert", "")) == portal_cert_filter)
			_refresh_hiring_rows()
		)
		cert_chips.append(cert_chip)
		cert_row.add_child(cert_chip)
	box.add_child(cert_row)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var languages: Array = [["", _pt("Tất cả ngôn ngữ")]]
	for code in AssessTypes.EXAM_LANGUAGES:
		languages.append([str(code), AssessTypes.language_name(str(code), _portal_code())])
	var lang := OptionButton.new()
	lang.custom_minimum_size = Vector2(168, 32)
	lang.add_theme_font_override("font", UiKit.ui_font())
	lang.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
		chip.text = AppLanguage.t(str(pair[1]))
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 32)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
	box.add_child(UiKit.wrap(_pt("Hiển thị mọi tin tuyển đang mở của mọi tác giả; tin chưa khớp đúng chiều chứng chỉ Dịch giả ACTIVE sẽ hiện lý do và không cho nhận nhiệm vụ."), 8, UiKit.MUTED))
	return card


func _style_format_chip(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else UiKit.PAPER_2, 999, UiKit.ACCENT if active else UiKit.LINE, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_DEEP, 999, UiKit.ACCENT_DARK if active else UiKit.INK_2, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 999, UiKit.ACCENT_DARK, 1, Vector4(9, 5, 9, 5)))
	chip.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK_2)
	chip.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK)
	chip.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)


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
			"language_name": _portal_lang_name(language),
			"genre": _pt(Portal.genre_label(story, post)),
			"test_requirement": Portal.test_requirement(Portal.FORMAT_NOVEL),
			"deposit_ink": Portal.DEPOSIT_INK,
			"waitlist_days": Portal.WAITLIST_DAYS,
			"self_owned": store.translator_is_own_story(post),
			"cert_ok": Marketplace.job_matches_oriented({
				"source_language": Portal.original_language_code(story), "target_language": language
			}, cert_pairs),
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
				"language_name": _portal_lang_name(language),
				"genre": _pt(Portal.genre_label(comic_data, post)),
				"test_requirement": Portal.test_requirement(Portal.FORMAT_COMIC),
				"deposit_ink": Portal.DEPOSIT_INK,
				"waitlist_days": Portal.WAITLIST_DAYS,
				"self_owned": store.translator_is_own_story(post),
				"cert_ok": Marketplace.job_matches_oriented({
					"source_language": Portal.original_language_code(comic_data), "target_language": language
				}, cert_pairs),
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
	var all_rows: Array = Portal.filter_rows(_portal_rows(), portal_query, portal_language, portal_format)
	var rows: Array = Portal.filter_by_cert(all_rows, portal_cert_filter)
	var open_rows: Array = []
	var blocked_rows: Array = []
	for row in rows:
		if Portal.row_can_accept(row):
			open_rows.append(row)
		else:
			blocked_rows.append(row)
	for row in open_rows:
		hiring_rows_box.add_child(_portal_row_card(row))
	if rows.is_empty():
		if portal_cert_filter == "match":
			hiring_rows_box.add_child(_note_card(_pt("Chưa có tin phù hợp"), _pt("Chưa có tin nào bạn có thể nhận bằng chứng chỉ hiện tại. Thi Chứng chỉ Dịch giả đúng chiều cần tuyển, hoặc chọn Tất cả tin để xem lý do từng tin.")))
		else:
			var body := "Không có tin tuyển nào khớp từ khóa, ngôn ngữ và định dạng đang lọc." if not all_rows.is_empty() else "Hiện chưa có tin tuyển dịch giả mới."
			hiring_rows_box.add_child(_note_card("Chưa có tin phù hợp", body))
	elif open_rows.is_empty():
		hiring_rows_box.add_child(_note_card(_pt("Chưa thể nhận tin nào"), _pt("Các tin bên dưới hiện khóa với tài khoản này; lý do ghi trên từng tin.")))
	if not blocked_rows.is_empty():
		# Nhãn đếm tin bị khóa: tiếng Đức/Nga dài hơn 360 px nếu không xuống dòng,
		# nên bật autowrap để không đẩy cả cột nội dung rộng hơn màn hình.
		var blocked_hdr := UiKit.tracked(_pt("%d tin chưa thể nhận — lý do ghi trên từng tin") % blocked_rows.size(), 7, UiKit.MUTED, 1)
		blocked_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blocked_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blocked_hdr.custom_minimum_size = Vector2(0, 0)
		hiring_rows_box.add_child(blocked_hdr)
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
	box.add_child(title)
	box.add_child(UiKit.wrap("%s %s · %s" % [_pt("Tác giả"), str(row.get("author", _pt("Tác giả InkBay"))), _pt(str(row.get("genre", "")))], 8, UiKit.MUTED))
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
		var want := {"source_language": str(row.get("original_language", "")), "target_language": str(row.get("language", ""))}
		box.add_child(UiKit.wrap(_pt("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s.") % [
			Marketplace.job_direction_display(want), _portal_pairs_text()
		], 8, UiKit.WARN_INK))
		box.add_child(UiKit.wrap(_pt("Hồ sơ chưa được gửi và 200 INK chưa bị khóa."), 8, UiKit.MUTED))
		if not bool(row.get("exam_open", true)):
			box.add_child(UiKit.wrap("Chưa mở đề thi cho ngôn ngữ này nên tin tuyển đang tạm khóa. Hãy chọn tin ở ngôn ngữ đã mở đề để thi và ứng tuyển.", 8, UiKit.MUTED))
	var action_text := "Đã gửi hồ sơ" if applied else ("Thi Chứng chỉ Dịch giả" if not cert_ok else "Xem chi tiết & ứng tuyển")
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
	# Fail-closed ở tầng bấm nút: tính lại đúng chiều nguồn→đích từ dữ liệu
	# của tin, không tin cờ cert_ok đã vẽ ở lần làm mới trước.
	var want := {"source_language": str(row.get("original_language", "")), "target_language": str(row.get("language", ""))}
	if not Marketplace.job_matches_cert(want, app.translator_cert.active_pairs()):
		if not bool(row.get("exam_open", true)):
			app.toast("Chưa mở đề thi cho ngôn ngữ này. Hãy chọn tin ở ngôn ngữ đã mở đề.")
			return
		_open_cert_gate(row)
		return
	if str(row.get("format", "")) == Portal.FORMAT_COMIC:
		_open_comic_application(row)
		return
	var post: Dictionary = (row.get("post", {}) as Dictionary).duplicate(true)
	if str(post.get("source_language", "")).strip_edges().is_empty():
		post["source_language"] = str(row.get("original_language", ""))
	if str(post.get("target_language", "")).strip_edges().is_empty():
		post["target_language"] = str(row.get("language", ""))
	_open_hiring_application(post)


func _open_cert_gate(row: Dictionary) -> void:
	var language := str(row.get("language", "en"))
	var sheet: Dictionary = app.open_sheet("Cần Chứng chỉ Dịch giả ACTIVE", 430.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(row.get("title", "")), 14, UiKit.INK, true))
	var want := {"source_language": str(row.get("original_language", "")), "target_language": str(row.get("language", ""))}
	box.add_child(UiKit.wrap(_pt("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s.") % [
		Marketplace.job_direction_display(want), _portal_pairs_text()
	], 9, UiKit.INK_2))
	box.add_child(UiKit.wrap(_pt("Hồ sơ chưa được gửi và 200 INK chưa bị khóa."), 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Thi chứng chỉ miễn phí. Bài thi mở sẵn đúng ngôn ngữ đích %s để bạn thi ngay." % str(row.get("language_name", "")), 8, UiKit.MUTED))
	var go := UiKit.button("Thi Chứng chỉ Dịch giả · %s" % str(row.get("language_name", "")), true, 10)
	go.custom_minimum_size = Vector2(0, 40)
	go.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translator_cert(language)
	)
	sheet["footer"].add_child(go)


func _open_comic_application(row: Dictionary) -> void:
	var want := {"source_language": str(row.get("original_language", "")), "target_language": str(row.get("language", ""))}
	if not Marketplace.job_matches_cert(want, app.translator_cert.active_pairs()):
		app.toast(_pt("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s.") % [
			Marketplace.job_direction_display(want), _portal_pairs_text()
		])
		return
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
	note.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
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
			flow.add_child(UiKit.badge("%s · ACTIVE" % TranslatorCertTypes.direction_short(str(pair)), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(flow)
	box.add_child(UiKit.wrap(_pt("Hiển thị mọi tin tuyển đang mở; đơn ứng tuyển khớp đúng chiều chứng chỉ ACTIVE của bạn, đơn thuộc chính tác phẩm của bạn luôn bị khóa để chống tự dịch."), 8, UiKit.INK_2))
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
	# Fail-closed ở tầng mở hồ sơ: đúng chiều nguồn→đích mới được nộp, không dựa
	# vào trạng thái nút đã vẽ từ lần làm mới trước.
	if not Marketplace.job_matches_cert(post, app.translator_cert.active_pairs()):
		app.toast(_pt("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s.") % [
			Marketplace.job_direction_display(post), _portal_pairs_text()
		])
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
	var titles := ["Ngôn ngữ", "Dịch mẫu", "Kế hoạch ra chương", "Cam kết & 200 INK"]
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
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
	control.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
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
	if wallet_address.strip_edges().is_empty():
		wallet_card["box"].add_child(UiKit.label("Chưa liên kết ví Pi", 9, UiKit.WARN_INK))
	else:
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
	var passage_card := _application_card(AppLanguage.t("Đoạn văn gốc · %s") % str(passage.get("title", AppLanguage.t("Mẫu đối chiếu"))), AppLanguage.t("%s · ngôn ngữ đích: %s.") % [str(passage.get("genre", "")), _portal_lang_name(target_code)])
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
	var translation := _application_text_edit("sample_translation", AppLanguage.t("Nhập bản dịch sang %s…") % _portal_lang_name(target_code), 118)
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
	var split_note := UiKit.panel(UiKit.PINE, 10, UiKit.PINE_2, 1, Vector4(10, 8, 10, 8))
	var split_box := VBoxContainer.new()
	split_box.add_theme_constant_override("separation", 4)
	split_note.add_child(split_box)
	split_box.add_child(UiKit.tracked("TỶ LỆ CHIA DO TÁC GIẢ ĐẶT TRONG TIN TUYỂN", 7, UiKit.GOLD_BRIGHT, 1))
	var job_share := float(application_post.get("translator_pct", application_post.get("share", -1.0)))
	if job_share >= 0.0:
		split_box.add_child(UiKit.wrap("Tin tuyển này chia dịch giả %d%% · tác giả %d%% · nền tảng 10%% trên doanh thu mở khóa. Tỷ lệ do tác giả quyết định, dịch giả không đề xuất hay tự đổi tỷ lệ." % [int(job_share), int(90.0 - job_share)], 8, UiKit.INK_2))
	else:
		split_box.add_child(UiKit.wrap("Tin tuyển chưa đặt tỷ lệ chia. Tác giả đặt tỷ lệ trong tin tuyển trước khi bản dịch được mở khóa.", 8, UiKit.INK_2))
	split_box.add_child(UiKit.wrap("Tip trực tiếp cho dịch giả nhận 100%, không chia và không trừ nền tảng.", 8, UiKit.MUTED))
	application_box.add_child(split_note)


func _render_application_commitment() -> void:
	var summary := _application_card("Tóm tắt hồ sơ", "Thông tin này sẽ được gửi cho tác giả tuyển dụng.")
	var source_names: Array = application_draft.get("source_languages", [])
	var genres: Array = application_draft.get("genres", [])
	var genre_names: Array = []
	for genre in genres:
		genre_names.append(_pt(str(genre)))
	var genre_text := ", ".join(genre_names) if not genre_names.is_empty() else _pt("Chưa chọn")
	for line in [
		"Bút danh: %s" % str(application_draft.get("pen_name", "—")),
		"Ngôn ngữ: %s ← %s" % [str(application_draft.get("native_language", "")), ", ".join(source_names)],
		"Thể loại: %s" % genre_text,
		"Bản dịch thử: %d từ" % ApplicationState.word_count(str(application_draft.get("sample_translation", ""))),
		"Lịch ra chương: %s · %s" % [str(application_draft.get("weekly_chapters", "")), str(application_draft.get("average_words", ""))]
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
	var revenue_edit := UiKit.ghost_button("Sửa kế hoạch", 8)
	revenue_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	revenue_edit.pressed.connect(func() -> void: _jump_to_application_step(2))
	summary["box"].add_child(revenue_edit)
	application_box.add_child(summary["card"])
	var commitments := [
		"Tôi đồng ý kiểm duyệt mù ngẫu nhiên bởi người dùng bản địa; thù lao đánh giá lấy từ quỹ 200 INK cộng 2 INK mỗi lượt đánh giá, chia theo trọng số tầng người chấm, cọc 2 INK của người chấm gộp vào quỹ chung và không in thêm INK. Tôi hiểu cọc 200 INK chỉ bị khấu trừ khi được tác giả chấp nhận; nếu không được chọn trong 30 ngày tôi được hoàn đủ.",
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
	var cert_pair := TranslatorCertTypes.direction(
		Marketplace.job_source(application_post),
		Marketplace.job_target(application_post)
	)
	if TranslatorCertBank.is_open(cert_pair) and not app.translator_cert.can_apply(cert_pair):
		app.toast("Cần chứng chỉ %s ACTIVE để ứng tuyển cặp này. Mở Chứng chỉ Dịch giả để thi." % TranslatorCertTypes.pair_short(cert_pair))
		app.open_translator_cert()
		return
	if not TranslatorCertBank.is_open(cert_pair):
		app.toast("Cặp %s chưa mở đề chứng chỉ; hồ sơ sẽ chờ bổ sung." % TranslatorCertTypes.pair_short(cert_pair))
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
		app.toast(str(review_session.get("message", "Không thể mở phiên đánh giá 10 ngày.")))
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
	box.add_child(UiKit.wrap("Trạng thái: Đang đánh giá mù trong 10 ngày. Cọc 200 INK vẫn nằm trong ESCROW, chưa trừ.", 9, UiKit.INK_2))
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
	text.add_child(UiKit.wrap(store.translator_tier_name(), 19, UiKit.CREAM, true))
	text.add_child(UiKit.wrap("Top ngôn ngữ · quyền hiệu đính & lập nhóm dịch", 8, Color(0.97, 0.93, 0.86, 0.62)))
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
	var cases: Array = app.report_center.translator_translation_cases()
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
		var case_language := str(case_data.get("content_language", case_data.get("language", "")))
		if case_language.to_lower() != language.to_lower():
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
	var share_pct := PortalTypes.share_for(store, story_id, language)
	var split_note := "Chia Tác giả / Dịch giả / Nền tảng: %.0f / %.0f / 10%%" % [90.0 - share_pct, share_pct] if share_pct >= 0.0 else "Chưa chốt tỷ lệ chia bản dịch"
	# Dịch giả không thấy danh tính tác giả: mọi thông báo và lời nhắc đều ẩn danh.
	box.add_child(UiKit.wrap("Tác giả ẩn danh · %s · %s" % [_portal_lang_name(language), split_note], 8, UiKit.MUTED))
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
	box.add_child(UiKit.wrap("Tác giả ẩn danh · %s" % _portal_lang_name(language), 8, UiKit.MUTED))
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
	var stage := ReportCenterTypes.stage_of(case_data)
	var status := str(case_data.get("status", ""))
	if stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
		return UiKit.badge(_pt("Chờ phản hồi 72h"), UiKit.WARN_INK, UiKit.WARN_BG)
	if stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		return UiKit.badge(_pt("Chờ tác giả xử lý"), UiKit.GOLD, UiKit.WARN_BG)
	if status == ReportCenterTypes.STATUS_TRANSLATION_REMINDED:
		return UiKit.badge(_pt("Giữ hợp đồng · đã nhắc"), UiKit.WARN_INK, UiKit.WARN_BG)
	if status == ReportCenterTypes.STATUS_TRANSLATION_TERMINATED:
		return UiKit.badge(_pt("Đã chấm dứt hợp đồng"), UiKit.MUTED, UiKit.PAPER_DEEP)
	if status == ReportCenterTypes.STATUS_TRANSLATION_CLEARED:
		return UiKit.badge(_pt("Không vi phạm · đã gỡ"), UiKit.OK, UiKit.OK_SOFT)
	if status == ReportCenterTypes.STATUS_CLEAN:
		return UiKit.badge(_pt("Không vi phạm · đã gỡ"), UiKit.OK, UiKit.OK_SOFT)
	if status == ReportCenterTypes.STATUS_TRANSLATION_APPEAL:
		return UiKit.badge(_pt("Đang xét khiếu nại"), UiKit.GOLD, UiKit.WARN_BG)
	return UiKit.badge(_pt("Bị tố cáo chất lượng"), UiKit.WARN_INK, UiKit.WARN_BG)


func _quality_appeal_block(case_data: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	if case_data.is_empty():
		return box
	box.add_child(CaseUi.translator_case_card(app, case_data, func() -> void: _render(), true))
	return box


## Sheet khiếu nại chất lượng: hiển thị báo cáo, hội đồng bản ngữ, điều khoản
# cọc 200 INK và ghi chú trước khi khóa đúng 200 INK từ số dư khả dụng.
func _open_quality_appeal(case_data: Dictionary) -> void:
	var case_id := str(case_data.get("id", ""))
	if not case_id.is_empty():
		CaseUi.open_case_detail(app, case_id, func() -> void: _render())
		return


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
	var job_share := float(application.get("translator_pct", application.get("revenue_share", -1.0)))
	var job_share_text := ("Dịch giả %d%% · tác giả %d%%" % [int(job_share), int(90.0 - job_share)]) if job_share >= 0.0 else "Chưa đặt tỷ lệ chia"
	box.add_child(UiKit.label("Tác giả %s · %s · %s" % [str(application.get("author", "Tác giả InkBay")), job_share_text, str(application.get("pace", "Linh hoạt"))], 8, UiKit.MUTED))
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
		var expired_text := "Đã hết 30 ngày hàng chờ. 200 INK đã được hoàn đủ về số dư khả dụng và ghi nhận trên Ví." if bool(application.get("deposit_refunded", true)) else "Đã hết 30 ngày hàng chờ. Hồ sơ này không giữ cọc nên không có khoản hoàn."
		box.add_child(UiKit.wrap(expired_text, 8, UiKit.OK))
	elif status_key == RecruitmentTypes.SESSION_REJECTED:
		box.add_child(UiKit.wrap("Tác giả không chọn hồ sơ này. Cọc 200 INK đã được hoàn đủ về số dư khả dụng.", 8, UiKit.MUTED))
	var intro := UiKit.wrap(str(application.get("introduction", "")), 8, UiKit.INK_2)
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
		return "%s · Hồ sơ không giữ cọc" % experience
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
	text.add_child(UiKit.wrap(str(entry.get("story", "")), 11, UiKit.INK, true))
	text.add_child(UiKit.wrap("%d chương · %s · %s" % [int(entry.get("chapters", 0)), str(entry.get("at", "")), str(entry.get("author", ""))], 8, UiKit.MUTED))
	box.add_child(text)
	var score := UiKit.label("★ %s" % _pct(float(entry.get("score", 0.0))), 10, UiKit.GOLD)
	score.size_flags_horizontal = Control.SIZE_SHRINK_END
	score.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(score)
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
	box.add_child(UiKit.wrap(title, 19, UiKit.INK, true))
	if not meta.is_empty():
		box.add_child(UiKit.wrap(meta, 9, UiKit.MUTED))
	return box


func _head_row(title: String, action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var heading := UiKit.wrap(title, 15, UiKit.INK, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(heading)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	if not action.is_empty() and callback.is_valid():
		var button := UiKit.ghost_button(action, 9)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.add_theme_color_override("font_color", UiKit.ACCENT)
		button.pressed.connect(callback)
		row.add_child(button)
	return row


func _dark_stat(title: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var v := UiKit.label(value, 17, UiKit.CREAM, true)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	var l := UiKit.tracked(title, 6, UiKit.GOLD_BRIGHT, 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _dark_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(0.96, 0.92, 0.85, 0.16)
	rule.custom_minimum_size = Vector2(1, 24)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rule


func _bar(value: float, max_value: float, color: Color, height: int = 5, track: Color = PortalTypes.LINE) -> ProgressBar:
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


func _review_tab_overview(col: VBoxContainer) -> void:
	app.process_review_runtime()
	if not review_result.is_empty():
		col.add_child(_native_review_result_card())
	var submissions: Array = store.translator_applications()
	submissions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("submitted_at", 0)) > int(b.get("submitted_at", 0))
	)
	col.add_child(review_components.section_head("Bản dịch ứng tuyển", "%d bản" % submissions.size(), "Làm mới", func() -> void: _render()))
	if submissions.is_empty():
		col.add_child(review_components.empty_state("Chưa có bản dịch nào được gửi lên", "Bản dịch thử của dịch giả ứng tuyển sẽ xuất hiện ở đây ngay khi được gửi."))
		return
	for item in submissions:
		col.add_child(_review_submission_row(item))


func _review_submission_row(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(item.get("story_title", "Bản dịch ẩn danh")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(_submission_status_badge(str(item.get("status", ""))))
	box.add_child(top)
	var lang := str(item.get("lang", "en"))
	var lang_name := str(item.get("lang_name", LANG_NAMES.get(lang, lang.to_upper())))
	var anonymous := str(item.get("anonymous_id", "—"))
	var ago := _submitted_ago(int(item.get("submitted_at", 0)))
	box.add_child(UiKit.wrap(AppLanguage.tf("%s · %s · gửi %s", [anonymous, lang_name, ago]), 8, UiKit.MUTED))
	return card


func _submission_status_badge(status: String) -> Control:
	match status:
		"reviewing":
			return UiKit.badge("ĐANG CHẤM", UiKit.ACCENT, UiKit.ACCENT_SOFT)
		"ready":
			return UiKit.badge("ĐÃ CHỐT ĐIỂM", UiKit.OK, UiKit.OK_SOFT)
		"approved":
			return UiKit.badge("ĐÃ DUYỆT", UiKit.MUTED, UiKit.PAPER_DEEP)
		_:
			return UiKit.badge("ĐÃ GỬI", UiKit.INK_2, UiKit.PAPER_DEEP)


func _submitted_ago(timestamp: int) -> String:
	if timestamp <= 0:
		return "—"
	var diff := maxi(0, int(Time.get_unix_time_from_system()) - timestamp)
	if diff < 3600:
		return AppLanguage.tf("%d phút trước", [maxi(1, int(float(diff) / 60.0))])
	if diff < 86400:
		return AppLanguage.tf("%d giờ trước", [int(float(diff) / 3600.0)])
	return AppLanguage.tf("%d ngày trước", [int(float(diff) / 86400.0)])


func _review_tab_shifts(col: VBoxContainer) -> void:
	app.process_review_runtime()
	var status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	var cert_languages: Array = (status.get("verified", []) as Array).duplicate()
	if not cert_languages.is_empty() and native_language not in cert_languages:
		native_language = str(cert_languages[0])
		status = store.translator_reviewer_status(native_language)
		native_country = str(status.get("native_country", native_country))
		cert_languages = (status.get("verified", []) as Array).duplicate()
	if cert_languages.is_empty():
		col.add_child(review_components.info_card(
			"CHƯA CÓ CHỨNG CHỈ NGÔN NGỮ BẢN ĐỊA",
			"Hệ thống chỉ phân ca đánh giá thuộc ngôn ngữ bản địa bạn đã đạt chứng chỉ. Hoàn thành xác thực ngôn ngữ bản địa để nhận ca."
		))
	else:
		col.add_child(review_components.info_card(
			"CA THEO CHỨNG CHỈ NGÔN NGỮ BẢN ĐỊA",
			"Hệ thống chỉ giao bản dịch thuộc ngôn ngữ bản địa bạn đã đạt chứng chỉ: %s. Lời mời gửi riêng theo từng ngôn ngữ; danh tính dịch giả và điểm của người chấm khác đều ẩn cho tới khi bạn gửi đánh giá." % _review_verified_text(status),
			UiKit.PAPER_2, UiKit.LINE, UiKit.ACCENT
		))
	var queue: Array = []
	if not cert_languages.is_empty():
		for item in store.translator_review_queue():
			if str(item.get("lang", "")) in cert_languages:
				queue.append(item)
	col.add_child(review_components.section_head("Ca được giao cho tôi", "%d bản" % queue.size(), "Làm mới", func() -> void: _render()))
	if cert_languages.is_empty():
		col.add_child(review_components.empty_state("Chưa có ca nào", "Ca đánh giá chỉ xuất hiện sau khi tài khoản có chứng chỉ ngôn ngữ bản địa phù hợp."))
	elif queue.is_empty():
		col.add_child(review_components.empty_state("Không còn bản chờ bạn", "Bản dịch mới sẽ xuất hiện khi có ứng viên nộp cho ngôn ngữ trong chứng chỉ của bạn."))
	else:
		for item in queue:
			col.add_child(_native_review_card(item))


func _review_tab_rank(col: VBoxContainer) -> void:
	var status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	var trust := int(status.get("trust_score", 0))
	var trust_min := int(status.get("trust_min", 70))
	var careless := int(status.get("careless_flags", 0))
	var verified: Array = status.get("verified", [])
	var eligible: bool = bool(status.get("eligible", false))
	col.add_child(review_components.section_head("Cấp bậc & uy tín đánh giá"))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var seal := UiKit.panel(UiKit.ACCENT_SOFT, 11, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(38, 38)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var seal_text := UiKit.label("R", 16, UiKit.ACCENT, true)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(seal_text)
	top.add_child(seal)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 3)
	identity.add_child(UiKit.tracked("CẤP BẬC NGƯỜI ĐÁNH GIÁ", 5, UiKit.MUTED, 1))
	identity.add_child(UiKit.label("Người đánh giá bản ngữ", 15, UiKit.INK, true))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 3)
	chips.add_child(UiKit.badge(_review_rank_label(status), UiKit.OK if eligible else UiKit.WARN_INK, UiKit.OK_SOFT if eligible else UiKit.WARN_BG))
	chips.add_child(UiKit.badge("Trust %d" % trust, UiKit.ACCENT, UiKit.ACCENT_SOFT))
	chips.add_child(UiKit.badge("%d ngôn ngữ" % verified.size(), UiKit.INK_2, UiKit.PAPER_DEEP))
	identity.add_child(chips)
	top.add_child(identity)
	box.add_child(top)
	box.add_child(UiKit.wrap("Trust Score quyết định tư cách nhận ca: cần tối thiểu %d điểm và 0 cờ thiếu trách nhiệm để nhận lời mời chấm bản dịch ẩn danh." % trust_min, 8, UiKit.INK_2))
	box.add_child(_bar(float(trust), 100.0, UiKit.GOLD if trust >= trust_min else UiKit.ACCENT, 6))
	box.add_child(UiKit.label("%d/100 · ngưỡng nhận ca %d" % [trust, trust_min], 8, UiKit.MUTED))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked("ĐIỀU KIỆN TƯ CÁCH", 5, UiKit.GOLD, 1))
	box.add_child(_review_condition_row("Chứng chỉ ngôn ngữ bản địa", "Đã đạt" if _native_cert_ready() else "Chưa đạt", _native_cert_ready()))
	box.add_child(_review_condition_row("Xác thực ngôn ngữ bản ngữ", "%d ngôn ngữ" % verified.size(), not verified.is_empty()))
	box.add_child(_review_condition_row("Trust Score", "%d / %d" % [trust, trust_min], trust >= trust_min))
	box.add_child(_review_condition_row("Cờ thiếu trách nhiệm", str(careless), careless == 0))
	box.add_child(_review_condition_row("Tài khoản hoạt động", "Bình thường" if bool(status.get("active", false)) else "Tạm dừng", bool(status.get("active", false))))
	col.add_child(card)
	col.add_child(UI.rule_note("Trust Score tăng theo lượt chấm hợp lệ (+2 điểm đóng góp mỗi lượt); bị trừ khi trễ hạn hoặc chấm thiếu trách nhiệm. Tài khoản còn cờ sẽ bị tạm dừng nhận ca cho tới khi được gỡ.", "warning"))


func _review_tab_stats(col: VBoxContainer) -> void:
	var profile := store.translator_profile()
	var status: Dictionary = store.translator_reviewer_status(native_language, native_country)
	var verified: Array = status.get("verified", [])
	var used := int(profile.get("reviews_today", 0))
	var limit := int(profile.get("review_limit", 5))
	var queue: Array = store.translator_review_queue() if bool(status.get("eligible", false)) else []
	col.add_child(review_components.section_head("Thống kê đánh giá"))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	tiles.add_child(review_components.metric_tile("LƯỢT CHẤM HÔM NAY", "%d/%d" % [used, limit], "còn %d lượt" % maxi(0, limit - used)))
	tiles.add_child(review_components.metric_tile("ĐIỂM ĐÓNG GÓP", str(int(profile.get("review_points", 0))), "+2 mỗi lượt hợp lệ"))
	tiles.add_child(review_components.metric_tile("NGÔN NGỮ ĐÃ XÁC THỰC", str(verified.size()), "ngôn ngữ bản ngữ"))
	col.add_child(tiles)
	var tiles2 := HBoxContainer.new()
	tiles2.add_theme_constant_override("separation", 6)
	tiles2.add_child(review_components.metric_tile("TRUST SCORE", str(int(status.get("trust_score", 0))), "trên 100 điểm"))
	tiles2.add_child(review_components.metric_tile("CỜ THIẾU TRÁCH NHIỆM", str(int(status.get("careless_flags", 0))), "0 là đạt chuẩn"))
	tiles2.add_child(review_components.metric_tile("BẢN CHỜ", str(queue.size()), "đang chờ chấm"))
	col.add_child(tiles2)
	var reviewed: Array = []
	for item in store.translator.get("applications", []):
		if typeof(item) == TYPE_DICTIONARY and bool((item as Dictionary).get("reviewed_by_me", false)):
			reviewed.append(item)
	col.add_child(review_components.section_head("Bản dịch đã chấm", "%d bản" % reviewed.size()))
	if reviewed.is_empty():
		col.add_child(review_components.empty_state("Chưa chấm bản dịch nào", "Bản dịch bạn đã gửi điểm sẽ được liệt kê tại đây cùng điểm cộng đồng."))
	else:
		for item in reviewed:
			col.add_child(_review_history_row(item))


func _review_rank_label(status: Dictionary) -> String:
	if not bool(status.get("active", false)) or int(status.get("careless_flags", 0)) > 0:
		return "TẠM DỪNG"
	if (status.get("verified", []) as Array).is_empty():
		return "CHƯA XÁC THỰC"
	if int(status.get("trust_score", 0)) < int(status.get("trust_min", 70)):
		return "CHƯA ĐỦ ĐIỂM"
	return "ĐỦ ĐIỀU KIỆN"


func _review_verified_text(status: Dictionary) -> String:
	var names: Array = []
	for code in status.get("verified", []):
		names.append(str(LANG_NAMES.get(str(code), str(code).to_upper())))
	if names.is_empty():
		return "chưa có ngôn ngữ nào đã xác thực"
	return " · ".join(PackedStringArray(names))


func _review_condition_row(title: String, value: String, passed: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := UiKit.label(title, 9, UiKit.INK_2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	row.add_child(UiKit.label(value, 9, UiKit.INK, true))
	var mark := UiKit.badge("ĐẠT" if passed else "CHƯA ĐẠT", UiKit.OK if passed else UiKit.WARN_INK, UiKit.OK_SOFT if passed else UiKit.WARN_BG)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	return row


func _review_history_row(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 7, 10, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(str(item.get("story_title", "Bản dịch ẩn danh")), 10, UiKit.INK, true))
	text.add_child(UiKit.label("%s · %s" % [str(item.get("lang_name", "")), "đã chốt" if str(item.get("status", "")) == "ready" else "đang chấm"], 8, UiKit.MUTED))
	row.add_child(text)
	row.add_child(UiKit.label("★ %s" % _pct(float(item.get("community_score", 0.0))), 10, UiKit.GOLD))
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
			label.text = "%s%s" % [AppLanguage.t(str(entry.get("prefix", "Còn "))), _recruitment_time_left(int(entry.get("expires_at", 0)))]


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
	var language_row := HFlowContainer.new()
	language_row.add_theme_constant_override("h_separation", 5)
	language_row.add_theme_constant_override("v_separation", 5)
	for code in store.translator_native_languages():
		var label_text := str(LANG_NAMES.get(str(code), str(code).to_upper()))
		var active := str(code) == native_language
		var chip := UiKit.chip(label_text + (" ✓" if code in status.get("verified", []) else ""), active, 8)
		chip.pressed.connect(func() -> void:
			native_language = code
			var saved_status: Dictionary = store.translator_reviewer_status(code)
			native_country = str(saved_status.get("native_country", ""))
			if native_country.is_empty():
				var options: Array = store.translator_native_countries(code)
				native_country = str(options[0].get("code", "")) if not options.is_empty() else ""
			_reset_native_answers()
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
	country_select.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))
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
			_reset_native_answers()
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
	if native_answers.size() != questions.size():
		_reset_native_answers()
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
			var option := UiKit.chip(label_text, selected, 9)
			option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			option.alignment = HORIZONTAL_ALIGNMENT_LEFT
			option.custom_minimum_size = Vector2(0, 34)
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


func _reset_native_answers() -> void:
	var count: int = store.translator_reviewer_quiz(native_language).size()
	native_answers = []
	for i in count:
		native_answers.append(-1)

func _submit_native_reviewer_quiz() -> void:
	var result: Dictionary = store.translator_submit_reviewer_quiz(native_language, native_answers, native_country)
	app.toast(str(result.get("message", "Chưa gửi được bài xác thực.")))
	if bool(result.get("ok", false)):
		_reset_native_answers()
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
	box.add_child(UiKit.label("%s · %s" % [lang_name, _pt(str(item.get("genre", "Văn học")))], 9, UiKit.MUTED))
	box.add_child(_review_session_strip(item, app_id))
	if invited:
		box.add_child(UiKit.wrap("Chỉ xem đoạn gốc và bản dịch sau khi nhận suất. Danh tính dịch giả, truyện và các lượt chấm khác được giữ kín.", 8, UiKit.INK_2))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 7)
		var accept := UiKit.button("Nhận suất · cọc 2 INK", true, 9)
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
		box.add_child(UiKit.label("Còn %d giờ để gửi · cọc 2 INK đang khóa" % _hours_left(deadline), 8, UiKit.WARN_INK))
		var open := UiKit.button("Tiếp tục chấm độc lập", true, 10)
		open.pressed.connect(func() -> void:
			current_review = app_id
			_render()
		)
		box.add_child(open)
	return card


func _review_session_strip(item: Dictionary, app_id: String) -> Control:
	var session: Dictionary = RecruitmentFlow.session_for_application(store, app_id)
	if session.is_empty():
		return Control.new()
	var staked: int = (session.get("staked_reviewer_ids", []) as Array).size()
	var pool_ink := float(session.get("base_pool_leaf", RecruitmentTypes.CANDIDATE_STAKE_INK)) + float(staked) * RecruitmentTypes.REVIEWER_STAKE_INK
	var expires_at := int(session.get("expires_at", item.get("expires_at", 0)))
	var trust := int(store.translator_reviewer_status(native_language).get("trust_score", 0))
	var tier := RecruitmentTypes.review_tier(trust)
	var panel := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.tracked("PHIÊN ĐÁNH GIÁ MÙ 10 NGÀY", 6, UiKit.ACCENT, 1))
	var head_fill := Control.new()
	head_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_fill)
	head.add_child(UiKit.badge("TẦNG %d" % tier, UiKit.ACCENT if tier == 2 else UiKit.INK_2, UiKit.ACCENT_SOFT if tier == 2 else UiKit.SURFACE))
	col.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_review_session_stat("QUỸ PHIÊN (200 + 2N)", "%s INK" % UiKit.token(pool_ink), "200 INK cọc ứng viên + %d INK cọc lượt" % int(float(staked) * RecruitmentTypes.REVIEWER_STAKE_INK), UiKit.GOLD))
	var time_col := VBoxContainer.new()
	time_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_col.add_theme_constant_override("separation", 0)
	time_col.add_child(UiKit.tracked("CÒN LẠI", 6, UiKit.MUTED, 1))
	if expires_at > int(Time.get_unix_time_from_system()):
		var countdown := UiKit.label("Còn %s" % _recruitment_time_left(expires_at), 15, UiKit.WARN_INK, true)
		time_col.add_child(countdown)
		recruitment_countdown_labels.append({"label": countdown, "expires_at": expires_at, "prefix": "Còn "})
	else:
		time_col.add_child(UiKit.label("Đã tới hạn chốt", 15, UiKit.WARN_INK, true))
	time_col.add_child(UiKit.wrap(RecruitmentTypes.review_tier_label(trust), 7, UiKit.MUTED))
	row.add_child(time_col)
	col.add_child(row)
	var criteria := HFlowContainer.new()
	criteria.add_theme_constant_override("h_separation", 4)
	criteria.add_theme_constant_override("v_separation", 3)
	for criterion in RecruitmentTypes.REVIEW_CRITERIA:
		criteria.add_child(UiKit.badge(str(criterion.get("label", "")), UiKit.INK_2, UiKit.SURFACE))
	col.add_child(criteria)
	col.add_child(UiKit.wrap("Chấm đủ 4 tiêu chí thang 1–5 và nhận xét tối thiểu %d ký tự. Phiếu hợp lệ chia quỹ phiên theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰) bằng phép làm tròn xuống; INK lẻ về Quỹ dư đối soát, không in thêm INK." % RecruitmentTypes.MIN_COMMENT_LENGTH, 7, UiKit.MUTED))
	return panel


func _review_session_stat(caption: String, value: String, note: String, tint: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiKit.tracked(caption, 6, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 15, tint, true))
	if not note.is_empty():
		box.add_child(UiKit.wrap(note, 7, UiKit.MUTED))
	return box


func _accept_review_invite(app_id: String) -> void:
	if app.wallet_state.available_leaf < RecruitmentTypes.REVIEWER_STAKE_INK:
		app.toast("Cần 2 INK khả dụng để nhận suất đánh giá.")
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
	meta.add_child(UiKit.label("%s · %s %s" % [lang_name, _pt("thể loại"), _pt(str(item.get("genre", "Văn học")))], 8, UiKit.MUTED))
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
	review_comment.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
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
	box.add_child(UiKit.wrap("Suất sẽ được chuyển cho người bản ngữ kế tiếp và 2 INK cọc được hoàn về số dư khả dụng.", 10, UiKit.INK_2))
	var confirm := UiKit.button("Bỏ suất và hoàn cọc", true, 10)
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.cancel_native_review(app_id)
		app._close_sheets()
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể bỏ suất.")))
			return
		current_review = ""
		_render()
		app.toast("Đã hoàn cọc 2 INK và phân phối lại suất")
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
	review_comment.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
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
	text.add_theme_font_size_override("normal_font_size", UiKit.readable_font_size(9))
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
		star.add_theme_font_size_override("font_size", UiKit.readable_font_size(19))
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
		box.add_child(UiKit.label("Cọc 2 INK tiếp tục khóa đến khi phiên đủ suất hoặc hết thời hạn.", 9, UiKit.INK_2))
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
		tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	if not _translation_write_allowed(project):
		return _translation_blocked_page(project)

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
	glossary_wrap.add_child(_glossary_strip(project, true))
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
	source.add_theme_font_size_override("normal_font_size", UiKit.readable_font_size(9))
	source.add_theme_color_override("default_color", UiKit.INK_2)
	var project_source := _portal_source_text(str(project.get("story_id", "")), int(project.get("chapters_done", 0)) + 1)
	source.text = project_source if not project_source.strip_edges().is_empty() else "Bản gốc của chương này chưa có nội dung."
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
		var bubbles_raw: Variant = project.get("bubbles", [])
		var bubbles: Array = bubbles_raw if typeof(bubbles_raw) == TYPE_ARRAY else []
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
	edit.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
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
	var project := store.translator_project(current_project)
	if not _translation_write_allowed(project):
		return
	store.translator_save_draft(current_project, _draft_text())
	if not project.is_empty():
		project["draft"] = _draft_text()
	app.toast("Đã lưu nháp trên máy · %d từ" % store.translator_word_count(_draft_text()))


func _submit_chapter() -> void:
	var current: Dictionary = store.translator_project(current_project)
	if not _translation_write_allowed(current):
		return
	var words := store.translator_word_count(_draft_text())
	if words < 20:
		app.toast("Bản dịch quá ngắn để nộp · cần ít nhất 20 từ")
		return
	var result: Dictionary = store.translator_submit_chapter(current_project, _draft_text())
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa nộp được chương")))
		return
	var project: Dictionary = result.get("project", {})
	app.toast("Đã nộp chương · %d/%d chương" % [int(project.get("chapters_done", 0)), int(project.get("chapters_total", 0))])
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
	var results: Array = []
	for raw in app.report_center.translator_translation_cases():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(app.report_center.case_stage(case_data)) != ReportCenterTypes.STAGE_DONE:
			continue
		results.append(case_data)
	if results.is_empty():
		return VBoxContainer.new()
	var card := UiKit.panel(UiKit.WARN_BG, 15, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label("Kết quả xét chất lượng bản dịch", 12, UiKit.INK, true))
	for value in results.slice(0, 3):
		var result: Dictionary = value
		var decision := str(result.get("author_decision", ""))
		var status_text := "Chấm dứt hợp đồng"
		if decision == "remind":
			status_text = "Giữ hợp đồng + nhắc nhở ẩn danh"
		elif decision.is_empty():
			status_text = "Không vi phạm · đã gỡ"
		box.add_child(UiKit.label("%s · Chương %d · %s" % [str(result.get("story_title", "")), int(result.get("chapter_index", 1)), status_text], 9, UiKit.INK_2))
		var note := str(result.get("decision_note", result.get("last_warning_note", "")))
		if not note.is_empty():
			box.add_child(UiKit.wrap("Lời nhắc ẩn danh: %s" % note, 8, UiKit.INK_2))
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
	var split_pct := -1.0
	var rows := _managed_rows()
	for raw in rows:
		var row: Dictionary = raw
		if not current_project.is_empty() and str(row.get("project_id", "")) == current_project and float(row.get("share_pct", -1.0)) >= 0.0:
			split_pct = float(row.get("share_pct", -1.0))
			break
	if split_pct < 0.0:
		for raw in rows:
			var row: Dictionary = raw
			if float(row.get("share_pct", -1.0)) >= 0.0:
				split_pct = float(row.get("share_pct", -1.0))
				break
	if split_pct < 0.0:
		box.add_child(UiKit.wrap("Chưa chốt tỷ lệ chia. Tỷ lệ do tác giả đặt trong tin tuyển và chỉ áp dụng sau khi bạn được tác giả chọn; bản dịch chưa có tỷ lệ thì chưa thể mở khóa.", 8, UiKit.MUTED))
		return card
	var author_pct := clampf(90.0 - split_pct, 0.0, 90.0)
	var translator_pct := clampf(split_pct, 0.0, 90.0)
	var bar := TextureRect.new()
	bar.custom_minimum_size = Vector2(0, 7)
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.stretch_mode = TextureRect.STRETCH_SCALE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	var cut_author := author_pct / 100.0
	var cut_platform := (author_pct + translator_pct) / 100.0
	gradient.offsets = PackedFloat32Array([0.0, cut_author, cut_author, cut_platform, cut_platform, 1.0])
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
	for pair in [["Tác giả %d%%" % int(author_pct), UiKit.ACCENT], ["Dịch giả %d%%" % int(translator_pct), UiKit.OK], ["Nền tảng 10%", UiKit.GOLD]]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.add_child(UiKit.dot(pair[1], 6))
		item.add_child(UiKit.label(str(pair[0]), 8, UiKit.MUTED))
		legend.add_child(item)
	box.add_child(legend)
	box.add_child(UiKit.wrap("Áp dụng cho mở khóa chương bản dịch theo tỷ lệ tác giả đã đặt trong tin tuyển. Tip trực tiếp cho dịch giả nhận 100%, không chia và không trừ nền tảng.", 8, UiKit.MUTED))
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
		payout.size_flags_horizontal = Control.SIZE_SHRINK_END
		payout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(payout)
	else:
		var gain := UiKit.label("+%s" % UiKit.money(amount), 10, UiKit.OK, true)
		gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		gain.size_flags_horizontal = Control.SIZE_SHRINK_END
		gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(gain)
	return row
