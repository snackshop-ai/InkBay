class_name MStudioView
extends Control

const CREATOR_OVERVIEW := preload("res://scripts/creator_overview_engine.gd")
const CREATOR_OVERVIEW_STATE := preload("res://scripts/creator_overview_state.gd")
const CREATOR_WORKS := preload("res://scripts/creator_works_engine.gd")
const CREATOR_WORKS_STATE := preload("res://scripts/creator_works_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const RECRUITMENT_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const AUTHOR_STORIES := preload("res://scripts/author_stories_state.gd")
const ESCROW_STATUS := preload("res://scripts/escrow_status_engine.gd")
const STORY_EDIT_GATE := preload("res://scripts/story_edit_gate_engine.gd")
const VIOLATION_PENALTY := preload("res://scripts/violation_penalty_engine.gd")

const SEGMENTS := [
	{"key": "dashboard", "label": "Tổng quan"},
	{"key": "works", "label": "Tác phẩm"},
	{"key": "localization", "label": "Dịch thuật"},
	{"key": "nft", "label": "NFT"}
]

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
const LANG_ORDER := ["en", "ja", "ko", "es", "fr", "th", "zh"]
const LANG_TONES := {
	"vi": Color("#a6382a"), "en": Color("#263830"), "ja": Color("#9a6c24"), "ko": Color("#3f5a6a"),
	"es": Color("#8a4b5e"), "fr": Color("#3d5570"), "th": Color("#8a6a2a"), "zh": Color("#8a3a3a")
}

static var project_splits := {}
static var works_filter := "all"
static var works_genre := "all"
static var works_origin := "all"
static var works_search := ""

var app: Control
var col: VBoxContainer
var overview_cache: Dictionary = {}
var escrow_sheet: Dictionary = {}
var works_rows_cache: Array = []
var works_list: VBoxContainer
var works_filter_host: VBoxContainer
var community_view: Control
var reports_flow: MReportCenterView


func build(p_app: Control) -> void:
	app = p_app
	overview_cache = {}
	AuthorTranslationState.ensure(app.store, _author())

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 20)
	head_wrap.add_theme_constant_override("margin_right", 20)
	head_wrap.add_theme_constant_override("margin_top", 5)
	head_wrap.add_theme_constant_override("margin_bottom", 8)
	head_wrap.add_child(_studio_head())
	root.add_child(head_wrap)

	var tab_wrap := MarginContainer.new()
	tab_wrap.add_theme_constant_override("margin_left", 14)
	tab_wrap.add_theme_constant_override("margin_right", 14)
	tab_wrap.add_theme_constant_override("margin_bottom", 4)
	tab_wrap.add_child(_tabs())
	root.add_child(tab_wrap)

	var page: Dictionary = MobileUi.page(18, 6, 30)
	var scroll: ScrollContainer = page["scroll"]
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	col = page["col"]
	col.add_theme_constant_override("separation", 16)

	match str(app.studio_section):
		"works":
			_build_works()
		"localization":
			_build_localization()
		"finance":
			_build_finance()
		"nft":
			_build_nft()
		_:
			_build_dashboard()


func _studio_head() -> Control:
	return UiKit.label("Sáng tác", 27, UiKit.INK, true)


func _tabs() -> Control:
	var shell := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(3, 3, 3, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	for seg in SEGMENTS:
		var key := str(seg.get("key", ""))
		var active: bool = str(app.studio_section) == key
		var chip := Button.new()
		chip.text = AppLanguage.t(str(seg.get("label", "")))
		chip.focus_mode = Control.FOCUS_NONE
		chip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 34)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else Color(0, 0, 0, 0), 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 11))
		chip.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK_2)
		chip.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND if active else UiKit.INK)
		chip.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)
		chip.add_theme_constant_override("outline_size", 0)
		var target := key
		chip.pressed.connect(func() -> void: _go(target))
		row.add_child(chip)
	return shell


func _go(key: String) -> void:
	if str(app.studio_section) == key:
		return
	app.studio_section = key
	app.show_studio()


func _author_tone() -> Color:
	var profile: Dictionary = app.store.author_profile(_author())
	return Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT)


func _stats() -> Dictionary:
	return app.store.creator_stats(_author())


func _revenue() -> int:
	return int(_stats().get("revenue", 0))


func _author_available() -> int:
	return int(round(float(app.wallet_state.available_leaf)))


func _author_locked() -> int:
	return int(round(float(app.wallet_state.author_revenue_locked_total())))


func _author_released() -> int:
	var total := 0.0
	for row in app.wallet_state.author_revenue_locks:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("status", "")) == "released":
			total += float(row.get("amount_ink", 0.0))
	return int(round(total))


func _author_lock_rows() -> Array:
	var rows: Array = []
	for row in app.wallet_state.author_revenue_locks:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str(row.get("status", "")) != "locked":
			continue
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("unlock_at", 0)) < int(b.get("unlock_at", 0))
	)
	return rows


func _section_head(title: String, meta_text: String = "", action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	var head_title := UiKit.label(title, 21, UiKit.INK, true)
	head_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(head_title)
	if not meta_text.is_empty():
		var meta := UiKit.label(meta_text, 9, UiKit.MUTED)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(meta)
	row.add_child(text)
	if not action.is_empty() and callback.is_valid():
		var more := UiKit.ghost_button(action, 10)
		more.add_theme_color_override("font_color", UiKit.ACCENT)
		more.add_theme_color_override("font_hover_color", UiKit.ACCENT_DARK)
		more.size_flags_vertical = Control.SIZE_SHRINK_END
		more.pressed.connect(callback)
		row.add_child(more)
	return row


func _sub_head(title: String, action: String = "", callback: Callable = Callable(), badge: int = -1) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var sub_title := UiKit.label(AppLanguage.t(title), 15, UiKit.INK, true)
	sub_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sub_title)
	if badge >= 0:
		row.add_child(_count_chip(badge))
	if not action.is_empty() and callback.is_valid():
		var more := UiKit.ghost_button(AppLanguage.t(action), 9)
		more.add_theme_color_override("font_color", UiKit.ACCENT)
		more.add_theme_color_override("font_hover_color", UiKit.ACCENT_DARK)
		more.pressed.connect(callback)
		row.add_child(more)
	return row


func _count_chip(count: int) -> Control:
	var text := str(count)
	var fg := UiKit.ACCENT
	var bg := UiKit.ACCENT_SOFT
	if count <= 0:
		text = "✓"
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
	var chip := UiKit.badge(text, fg, bg)
	chip.add_theme_stylebox_override("panel", UiKit.box(bg, 999, Color(0, 0, 0, 0), 0, Vector4(7, 2, 7, 2)))
	return chip


func _filter_row(items: Array, current: String, on_pick: Callable) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	for item in items:
		var key := str(item[0])
		var active: bool = key == current
		var chip := UiKit.chip(str(item[1]), active, 9)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else UiKit.SURFACE, 999, UiKit.ACCENT if active else UiKit.LINE_STRONG, 1, Vector4(12, 5, 12, 5)))
		chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_2, 999, UiKit.ACCENT_DARK if active else UiKit.INK_2, 1, Vector4(12, 5, 12, 5)))
		chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 999, UiKit.ACCENT_DARK, 1, Vector4(12, 5, 12, 5)))
		var target := key
		chip.pressed.connect(func() -> void: on_pick.call(target))
		box.add_child(chip)
	return box


func _tone_soft(tone: Color) -> Color:
	if tone == UiKit.OK:
		return UiKit.OK_SOFT
	if tone == UiKit.GOLD:
		return UiKit.WARN_BG
	if tone == UiKit.ACCENT:
		return UiKit.ACCENT_SOFT
	return UiKit.PAPER_DEEP


func _mini_chip(text: String, fg: Color, bg: Color) -> Control:
	var chip := UiKit.panel(bg, 6, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_child(UiKit.label(text, 9, fg))
	return chip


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


func _dark_stat(title: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	var v := UiKit.label(value, 19, UiKit.CREAM, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	var l := UiKit.tracked(title, 7, UiKit.GOLD_BRIGHT, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _dark_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(0.96, 0.92, 0.85, 0.16)
	rule.custom_minimum_size = Vector2(1, 26)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rule


## ---------------------------------------------------------------- Tổng quan Sáng tác


func _overview_data() -> Dictionary:
	if not overview_cache.is_empty():
		return overview_cache
	var wallet: Dictionary = CREATOR_OVERVIEW.wallet_summary(app.wallet_vault)
	var rows: Array = CREATOR_OVERVIEW.story_rows(
		app.store,
		app.story_staking,
		app.read_stats,
		_author(),
		app.author_publish.escrows()
	)
	var summary: Dictionary = CREATOR_OVERVIEW.stats(rows, wallet)
	var appeals: Array = CREATOR_OVERVIEW.reported_stories(
		app.store,
		app.report_center,
		_author(),
		float(wallet.get("available_ink", 0.0))
	)
	var quality: Array = CREATOR_OVERVIEW.quality_reports(app.store, _author(), app.report_center)
	overview_cache = {
		"wallet": wallet,
		"stats": summary,
		"stories": rows,
		"appeals": appeals,
		"quality": quality,
		"action_count": CREATOR_OVERVIEW.action_count(appeals, quality)
	}
	return overview_cache


func _build_dashboard() -> void:
	col.add_child(_escrow_overview_card())
	# "Việc cần xử lý ngay" là hàng đợi khiếu nại/tịch thu của TÁC GIẢ trên chính
	# tác phẩm của họ: chỉ hiện khi tài khoản mang huy hiệu Tác giả.
	if app.store != null and app.store.author_badge_active():
		col.add_child(_overview_action_queue())
	col.add_child(_my_reports_section())


func _reports_flow() -> MReportCenterView:
	if reports_flow == null or not is_instance_valid(reports_flow):
		reports_flow = MReportCenterView.new()
		reports_flow.app = app
		reports_flow.state = app.report_center
		reports_flow.components = ReportCenterComponents.new(app)
		reports_flow.external_refresh = Callable(app, "show_studio")
	return reports_flow


func _my_reports_section() -> Control:
	var flow := _reports_flow()
	var comps: ReportCenterComponents = flow.components
	var reports: Array = app.report_center.my_report_cases()
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 10)
	wrap.add_child(comps.section_head(
		"Tố cáo của tôi",
		"%d vụ" % reports.size(),
		"Gửi tố cáo mới · 20 INK",
		flow.open_submit_flow
	))
	if reports.is_empty():
		wrap.add_child(comps.empty_state("Bạn chưa gửi tố cáo nào", "Mỗi tố cáo cần cọc 20 INK và bằng chứng đối chiếu. Tố cáo đúng được hoàn 20 INK và chia 20% từ cọc tác phẩm vi phạm."))
	else:
		for case_data in reports:
			var report_id := str(case_data.get("id", ""))
			wrap.add_child(comps.case_card(case_data, "Xem tiến độ xử lý", func() -> void: flow.open_case_detail_flow(report_id), func() -> void: flow.open_case_detail_flow(report_id), false))
	return wrap


func _build_nft() -> void:
	var lead := Control.new()
	lead.custom_minimum_size = Vector2(0, 132)
	col.add_child(lead)
	col.add_child(CreatorNftScreen.build())


func _build_localization() -> void:
	CreatorTranslationTab.new().build(app, col)


func _overview_stat_tile(title: String, value: String, note_text: String) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(10, 10, 10, 11))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(140, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head_title := UiKit.tracked(title, 6, UiKit.MUTED, 1)
	head_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(head_title)
	var value_label := UiKit.label(value, 15, UiKit.GOLD, true)
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(value_label)
	var note := UiKit.label(note_text, 7, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	return card


func _overview_empty_line(text: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var note := UiKit.wrap(text, 8, UiKit.MUTED)
	card.add_child(note)
	return card


func _overview_action_queue() -> Control:
	var data: Dictionary = _overview_data()
	var appeals: Array = data.get("appeals", [])
	var quality: Array = data.get("quality", [])
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	box.add_child(_section_head(
		"Việc cần xử lý ngay",
		"%d tác phẩm đã xác nhận vi phạm · %d báo cáo chất lượng bản dịch" % [appeals.size(), quality.size()],
	))
	box.add_child(_sub_head("A · Tác phẩm đã được kiểm duyệt xác nhận vi phạm", "", Callable(), appeals.size()))
	if appeals.is_empty():
		box.add_child(_overview_empty_line("Không có tác phẩm nào của bạn bị xác nhận vi phạm."))
	else:
		for index in mini(appeals.size(), 4):
			if index > 0:
				box.add_child(UiKit.vline(1, UiKit.LINE))
			box.add_child(_overview_appeal_row(appeals[index]))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_sub_head("B · Bản dịch bị tố cáo chất lượng", "", Callable(), quality.size()))
	if quality.is_empty():
		box.add_child(_overview_empty_line("Không có bản dịch nào bị báo cáo dịch máy, sơ sài hoặc lệch nghĩa."))
	else:
		for index in mini(quality.size(), 4):
			if index > 0:
				box.add_child(UiKit.vline(1, UiKit.LINE))
			box.add_child(_overview_quality_row(quality[index]))
	return card


func _overview_appeal_row(case_data: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.badge(str(case_data.get("reason", "Tố cáo")), UiKit.WARN_INK, UiKit.WARN_BG))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.badge(str(case_data.get("stage_label", "Đang xử lý")), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(top)
	var title := UiKit.label(str(case_data.get("story_title", "Tác phẩm")), 11, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap(
		"%s · %s · %d người tố cáo" % [
			str(case_data.get("origin_label", "Tự sáng tác")),
			str(case_data.get("chapters", "Cả bộ truyện")),
			int(case_data.get("reporter_count", 0))
		],
		8,
		UiKit.MUTED
	))
	box.add_child(UiKit.wrap(str(case_data.get("countdown", "")), 8, UiKit.WARN_INK))
	var case_id := str(case_data.get("case_id", ""))
	if bool(case_data.get("can_appeal", false)):
		box.add_child(UiKit.wrap("Cọc khiếu nại 100 INK. Nếu bị chốt vi phạm: tịch thu tổng 1.100 INK (1.000 INK ký quỹ + 100 INK cọc), chia 20% cho người tố cáo và 80% cho quỹ kiểm duyệt. INK mở khóa chưa tiêu hoàn theo Phương án A.", 8, UiKit.INK_2))
		var open := UiKit.button("Khiếu nại ngay · cọc 100 INK", true, 8)
		open.custom_minimum_size = Vector2(0, 34)
		open.pressed.connect(func() -> void: _open_case_appeal(case_id))
		box.add_child(open)
	else:
		box.add_child(UiKit.wrap("Hồ sơ đang được xét lại. Không thể gửi thêm khiếu nại mới cho vụ này.", 8, UiKit.MUTED))
	var details := UiKit.button("Xem chi tiết tố cáo", false, 8)
	details.custom_minimum_size = Vector2(0, 34)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.pressed.connect(func() -> void: _reports_flow().open_case_detail_flow(case_id))
	box.add_child(details)
	return card


func _overview_quality_row(report: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.badge("BẢN DỊCH", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.badge(str(report.get("language_name", "Tiếng Anh")), UiKit.ACCENT_DARK, UiKit.ACCENT_SOFT))
	box.add_child(top)
	var title := UiKit.label("%s · Chương %d" % [str(report.get("story_title", "Tác phẩm")), int(report.get("chapter_index", 0))], 11, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap("Dịch giả: %s · báo cáo %s" % [str(report.get("translator", "Dịch giả")), str(report.get("reported_label", "gần đây"))], 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("“%s”" % str(report.get("note", "")), 8, UiKit.INK_2))
	box.add_child(UiKit.wrap("Không hoàn tiền mở chương. Nhắc nhở: gửi lời nhắc ẩn danh, giữ hợp đồng, hoàn 100 INK. Chấm dứt: tịch thu và chia 100 INK 20% / 80%, mở lại suất dịch.", 8, UiKit.WARN_INK))
	var open := UiKit.ghost_button("Xem xét: Nhắc nhở / Chấm dứt", 8)
	open.custom_minimum_size = Vector2(0, 34)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var case_id := str(report.get("case_id", ""))
	open.pressed.connect(func() -> void: _open_quality_case(case_id))
	box.add_child(open)
	return card


func _open_story_community(story: Dictionary) -> void:
	if story.is_empty():
		return
	if is_instance_valid(community_view):
		community_view.queue_free()
	community_view = MStoryDetailView.new()
	add_child(community_view)
	community_view.open_community_only(app, story)


func _open_case_appeal(case_id: String) -> void:
	var case_data: Dictionary = app.report_center.get_case(case_id)
	var wallet: WalletState = app.wallet_state
	var available := float(wallet.available_leaf) if wallet != null else 0.0
	var block := CREATOR_OVERVIEW.appeal_block_reason(app.report_center, case_data, available)
	if not block.is_empty():
		app.toast(block)
		return
	var terms: Dictionary = CREATOR_OVERVIEW.appeal_terms(case_data)
	var sheet: Dictionary = app.open_sheet("Khiếu nại kết luận Cấp 1", 852.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_theme_constant_override("separation", 9)
	box.add_child(UiKit.tracked("TÁC PHẨM · %s" % str(case_data.get("story_title", "")).to_upper(), 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap(str(case_data.get("evidence", "Kết quả Cấp 1 đạt ngưỡng đồng thuận ≥ 90%.")), 9, UiKit.INK_2))
	var detail := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 3)
	detail.add_child(detail_box)
	detail_box.add_child(_money_line("Lý do tố cáo", str(case_data.get("reason", "")), UiKit.WARN_INK, true))
	detail_box.add_child(_money_line("Phạm vi", str(case_data.get("chapters", "Cả bộ truyện")), UiKit.INK))
	detail_box.add_child(_money_line("Người tố cáo", "%d người" % app.report_center.reporter_count(case_data), UiKit.INK))
	detail_box.add_child(UiKit.wrap(app.report_center.countdown_text(case_data), 8, UiKit.ACCENT))
	box.add_child(detail)
	var warning := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var warning_box := VBoxContainer.new()
	warning_box.add_theme_constant_override("separation", 4)
	warning.add_child(warning_box)
	warning_box.add_child(UiKit.wrap("Hệ quả khiếu nại:", 9, UiKit.INK, true))
	warning_box.add_child(UiKit.wrap("• Cọc 100 INK khóa từ INK khả dụng ngay khi gửi.", 8, UiKit.INK_2))
	warning_box.add_child(UiKit.wrap("• Nếu bị chốt vi phạm: tịch thu tổng 1.100 INK (1.000 INK ký quỹ 365 ngày + 100 INK cọc), chia 20% cho người tố cáo và 80% cho quỹ kiểm duyệt.", 8, UiKit.INK_2))
	warning_box.add_child(UiKit.wrap("• INK mở khóa chưa tiêu của bản dịch được hoàn theo Phương án A; hệ thống không in thêm INK.", 8, UiKit.INK_2))
	warning_box.add_child(UiKit.wrap("• Thắng khiếu nại: hoàn 100 INK và giữ nguyên chu kỳ ký quỹ 365 ngày.", 8, UiKit.INK_2))
	box.add_child(warning)
	box.add_child(UiKit.wrap("Tuyến xét lại: %s" % str(terms.get("route", "")), 8, UiKit.MUTED))
	box.add_child(_field_label("Lý do phản biện · tối thiểu 8 ký tự"))
	var reason := _text_area("", 64, "Ví dụ: Tác phẩm được viết trước bản bị tố cáo, có nhật ký chỉnh sửa và bản thảo lưu trữ…")
	box.add_child(reason)
	box.add_child(_field_label("Bằng chứng phản biện · tối thiểu 12 ký tự"))
	var evidence := _text_area("", 64, "Liên kết bản thảo, mốc thời gian đăng tải, mã xác minh chính chủ Web2/Web3…")
	box.add_child(evidence)
	var deposit := UiKit.panel(UiKit.SURFACE, 13, UiKit.GOLD if available >= CREATOR_OVERVIEW.APPEAL_DEPOSIT_INK else UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	var deposit_box := VBoxContainer.new()
	deposit_box.add_theme_constant_override("separation", 4)
	deposit.add_child(deposit_box)
	deposit_box.add_child(UiKit.label("Cọc khiếu nại 100 INK", 10, UiKit.INK, true))
	deposit_box.add_child(_money_line("INK khả dụng hiện tại", "%s INK" % UiKit.token(available), UiKit.INK))
	deposit_box.add_child(_money_line("Sau khi đặt cọc", "%s INK" % UiKit.token(maxf(0.0, available - CREATOR_OVERVIEW.APPEAL_DEPOSIT_INK)), UiKit.OK if available >= CREATOR_OVERVIEW.APPEAL_DEPOSIT_INK else UiKit.WARN_INK))
	box.add_child(deposit)
	var hint := UiKit.wrap("", 8, UiKit.MUTED)
	footer.add_child(hint)
	var confirm := UiKit.button("Gửi khiếu nại · cọc 100 INK", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.disabled = true
	var refresh := func() -> void:
		var reason_len := reason.text.strip_edges().length()
		var evidence_len := evidence.text.strip_edges().length()
		if available < CREATOR_OVERVIEW.APPEAL_DEPOSIT_INK:
			hint.text = AppLanguage.tf("Cần thêm %s INK khả dụng để đủ cọc khiếu nại 100 INK.", [UiKit.token(CREATOR_OVERVIEW.APPEAL_DEPOSIT_INK - available)])
			hint.add_theme_color_override("font_color", UiKit.WARN_INK)
			confirm.disabled = true
		elif reason_len < 8:
			hint.text = "Lý do phản biện cần ít nhất 8 ký tự."
			hint.add_theme_color_override("font_color", UiKit.MUTED)
			confirm.disabled = true
		elif evidence_len < 12:
			hint.text = "Bằng chứng phản biện cần ít nhất 12 ký tự."
			hint.add_theme_color_override("font_color", UiKit.MUTED)
			confirm.disabled = true
		else:
			hint.text = "Sẵn sàng gửi · cọc 100 INK sẽ khóa từ INK khả dụng."
			hint.add_theme_color_override("font_color", UiKit.OK)
			confirm.disabled = false
	refresh.call()
	reason.text_changed.connect(func() -> void: refresh.call())
	evidence.text_changed.connect(func() -> void: refresh.call())
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.author_appeal(case_id, reason.text, evidence.text)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể gửi khiếu nại.")))
			return
		app._close_sheets()
		overview_cache = {}
		app.toast(str(result.get("message", "Đã gửi khiếu nại.")))
		app.show_studio()
	)
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Quay lại kiểm tra", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _open_quality_case(case_id: String) -> void:
	var report: Dictionary = {}
	for raw in CREATOR_OVERVIEW.quality_reports(app.store, _author(), app.report_center):
		if str((raw as Dictionary).get("case_id", "")) == case_id:
			report = raw
			break
	if report.is_empty():
		app.toast("Báo cáo chất lượng này đã được xử lý hoặc không còn chờ tác giả.")
		return
	TranslationCaseUI.open_author_case(app, case_id, func() -> void:
		overview_cache = {}
		app.show_studio()
	)
	return


func _hero_meta(label_text: String, value: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.tracked(label_text, 7, Color(0.97, 0.93, 0.86, 0.42), 1))
	box.add_child(UiKit.wrap(value, 10, color))
	return box


func _build_works() -> void:
	var rows: Array = _works_rows()
	works_rows_cache = rows
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	works_list = list
	col.add_child(_works_stats(rows))
	col.add_child(_works_create_button())
	works_filter_host = VBoxContainer.new()
	works_filter_host.add_theme_constant_override("separation", 10)
	works_filter_host.add_child(_works_filter_panel())
	col.add_child(works_filter_host)
	col.add_child(list)
	_render_works_cards(list, rows)
	col.add_child(UiKit.wrap("Thống kê đọc đúng theo tài khoản đang xem. Mỗi tác phẩm mới ký quỹ 1.000 INK trong 365 ngày. Xóa truyện hoàn đủ 100% cọc tố cáo cho từng người và không mở khóa sớm ký quỹ — không in thêm INK.", 8, UiKit.MUTED))


func _works_rows() -> Array:
	var wallet: Dictionary = CREATOR_OVERVIEW.wallet_summary(app.wallet_vault)
	return CREATOR_WORKS.rows(
		app.store,
		app.story_staking,
		app.read_stats,
		_author(),
		app.author_publish.escrows(),
		app.report_center,
		float(wallet.get("available_ink", 0.0))
	)


func _works_create_button() -> Control:
	var create := UiKit.button("＋ Đăng truyện mới", true, 10)
	create.custom_minimum_size = Vector2(0, 44)
	create.pressed.connect(func() -> void: app.show_publish_story())
	return create


func _works_stats(rows_in: Array) -> Control:
	var summary: Dictionary = CREATOR_WORKS.summary(rows_in)
	var unlocks: Dictionary = CREATOR_WORKS.unlock_ink_total(float(_stats().get("unlock_gross_ink", 0.0)))
	var gross_ink := float(unlocks.get("gross_ink", 0.0))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 7)
	row.add_child(_overview_stat_tile("TỔNG SỐ TÁC PHẨM", UiKit.group_int(int(summary.get("story_count", 0))), "%d bản nháp · mọi định dạng" % int(summary.get("draft_count", 0))))
	row.add_child(_overview_stat_tile("TỔNG LƯỢT ĐỌC", UiKit.group_int(int(summary.get("total_reads", 0))), "gộp mọi bộ truyện"))
	row.add_child(_overview_stat_tile("INK MỞ KHÓA CHƯƠNG", "%s INK" % UiKit.token(gross_ink), "≈ %s Pi · độc giả đã trả, mọi bộ truyện" % MobileUi.pi_text(float(unlocks.get("gross_pi", 0.0)))))
	return row


func _works_filter_panel() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(_section_head("Tìm & lọc tác phẩm", "Định dạng · 8 thể loại chuẩn · nguồn gốc"))
	var search := LineEdit.new()
	search.text = works_search
	search.placeholder_text = "Tìm theo tên truyện"
	search.custom_minimum_size = Vector2(0, 38)
	search.add_theme_font_override("font", UiKit.ui_font())
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(11, 7, 11, 7)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 11, UiKit.ACCENT, 1, Vector4(11, 7, 11, 7)))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	box.add_child(search)
	box.add_child(_field_label("Định dạng"))
	box.add_child(_works_chip_rows(CREATOR_WORKS.format_options(), works_filter, func(key: String) -> void: works_filter = key))
	box.add_child(_field_label("Thể loại chuẩn"))
	box.add_child(_works_chip_rows(_works_genre_options(), works_genre, func(key: String) -> void: works_genre = key))
	box.add_child(_field_label("Nguồn gốc"))
	box.add_child(_works_chip_rows(CREATOR_WORKS.origin_options(), works_origin, func(key: String) -> void: works_origin = key))
	search.text_changed.connect(func(value: String) -> void:
		works_search = value
		_render_works_cards(works_list, works_rows_cache)
	)
	return card


func _works_genre_options() -> Array:
	var out: Array = [{"key": "all", "label": "Tất cả thể loại"}]
	for genre in CREATOR_WORKS.genres():
		out.append({"key": str(genre), "label": str(genre)})
	return out


func _works_chip_rows(options: Array, current: String, on_pick: Callable) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for raw in options:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = raw
		var key := str(option.get("key", "all"))
		var chip := UiKit.chip(str(option.get("label", key)), key == current, 8)
		chip.custom_minimum_size = Vector2(0, 29)
		chip.pressed.connect(func() -> void:
			on_pick.call(key)
			_refresh_works_filters()
		)
		flow.add_child(chip)
	return flow


func _refresh_works_filters() -> void:
	if is_instance_valid(works_filter_host):
		for child in works_filter_host.get_children():
			child.queue_free()
		works_filter_host.add_child(_works_filter_panel())
	_render_works_cards(works_list, works_rows_cache)


func _render_works_cards(list: VBoxContainer, rows: Array) -> void:
	if not is_instance_valid(list):
		return
	for child in list.get_children():
		child.queue_free()
	var filters := {"format": works_filter, "genre": works_genre, "origin": works_origin, "query": works_search}
	var shown: Array = CREATOR_WORKS.visible(rows, filters)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label("Hiển thị %d/%d tác phẩm" % [shown.size(), rows.size()], 9, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	var query := works_search.strip_edges()
	if not query.is_empty():
		head.add_child(UiKit.badge("Tìm: %s" % query, UiKit.ACCENT, UiKit.ACCENT_SOFT))
	list.add_child(head)
	if rows.is_empty():
		list.add_child(MobileUi.empty_card("Chưa có tác phẩm nào", "Đăng bản nháp hoặc xuất bản tác phẩm đầu tiên trong không gian tác giả. Huy hiệu Tác giả tự kích hoạt khi có tác phẩm đã đăng.", "Đăng truyện mới", func() -> void: app.show_publish_story()))
	elif shown.is_empty():
		var empty := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
		empty.add_child(UiKit.wrap("Không có tác phẩm nào phù hợp bộ lọc hiện tại. Thử “Tất cả” hoặc xóa ô tìm kiếm.", 9, UiKit.MUTED))
		list.add_child(empty)
	else:
		for row in shown:
			list.add_child(_works_story_card(row))


func _work_row(story_id: String) -> Dictionary:
	for raw in works_rows_cache:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if str(row.get("story_id", "")) == story_id:
			return row
	return {}


func _works_story_card(row: Dictionary) -> Control:
	var story: Dictionary = row.get("story", {})
	var story_id := str(row.get("story_id", ""))
	var status := str(row.get("status", "Đang ra"))
	var is_draft := status == "Bản nháp"
	var status_tone := UiKit.MUTED if is_draft else (UiKit.OK if status == "Hoàn thành" else UiKit.ACCENT)
	var status_bg := UiKit.PAPER_DEEP if is_draft else (UiKit.OK_SOFT if status == "Hoàn thành" else UiKit.ACCENT_SOFT)
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 5)
	top.add_theme_constant_override("v_separation", 5)
	top.add_child(UiKit.badge(str(row.get("format_label", "NOVEL")), UiKit.PINE, UiKit.GOLD_BRIGHT))
	top.add_child(UiKit.badge(str(row.get("origin_label", "Tự sáng tác")), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	top.add_child(UiKit.badge(str(row.get("original_language_label", "Tiếng Việt")), UiKit.MUTED, UiKit.PAPER_DEEP))
	top.add_child(UiKit.badge(status, status_tone, status_bg))
	box.add_child(top)
	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 11)
	box.add_child(main)
	main.add_child(MobileUi.cover(story, 50, 75, 18, 9, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	main.add_child(info)
	var title := UiKit.label(str(row.get("title", "Tác phẩm")), 15, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.wrap("%s · %s" % [str(row.get("author", "")), str(row.get("genre", ""))], 8, UiKit.MUTED))
	info.add_child(UiKit.wrap("◈ %s INK · %s · %s lượt đọc" % [
		UiKit.token(float(row.get("stake_ink", 0.0))),
		MobileUi.pi_text(float(row.get("stake_pi", 0.0))),
		MobileUi.compact(int(row.get("reads", 0)))
	], 9, UiKit.GOLD))
	info.add_child(UiKit.wrap("%s · %d chương" % [str(row.get("translation_text", "0 bản dịch")), int(row.get("chapters", 0))], 8, UiKit.INK_2))
	var escrow_active := bool(row.get("escrow_active", false))
	var escrow_status := str((row.get("escrow", {}) as Dictionary).get("status", ""))
	var escrow_refunded := escrow_status == AuthorPublishTypes.STATUS_REFUNDED
	var escrow_line := HBoxContainer.new()
	escrow_line.add_theme_constant_override("separation", 6)
	var escrow_short := "Đã hoàn cọc tác phẩm" if escrow_refunded else str(row.get("escrow_short", "Chưa ký quỹ"))
	escrow_line.add_child(UiKit.badge(escrow_short, UiKit.OK if escrow_active or escrow_refunded else UiKit.MUTED, UiKit.OK_SOFT if escrow_active or escrow_refunded else UiKit.PAPER_DEEP))
	var escrow_detail := str(row.get("escrow_label", "Chưa ghi nhận ký quỹ 365 ngày"))
	if escrow_active:
		escrow_detail = "Ký quỹ 1.000 INK · còn %d/365 ngày · hoàn %s" % [int(row.get("escrow_days_left", 0)), str(row.get("escrow_refund_date", ""))]
	elif escrow_refunded:
		escrow_detail = ""
	if not escrow_detail.is_empty():
		var detail := UiKit.label(escrow_detail, 8, UiKit.MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		escrow_line.add_child(detail)
	box.add_child(escrow_line)
	if escrow_active:
		var now := int(Time.get_unix_time_from_system())
		box.add_child(_bar(AuthorPublishEngine.progress_ratio(row.get("escrow", {}), now), 1.0, UiKit.GOLD, 4, UiKit.PAPER_DEEP))
	if bool(row.get("reported", false)):
		box.add_child(_works_reported_card(row))
	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	if is_draft:
		var publish := UiKit.button("Xuất bản", true, 9)
		publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		publish.custom_minimum_size = Vector2(0, 34)
		publish.pressed.connect(func() -> void: _confirm_story_status_toggle(story))
		actions.add_child(publish)
	else:
		var next := UiKit.button("＋ Viết chương", true, 9)
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next.custom_minimum_size = Vector2(0, 34)
		next.pressed.connect(func() -> void: _open_write_chapter(story))
		actions.add_child(next)
	var community := UiKit.ghost_button("Cộng đồng", 9)
	community.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	community.custom_minimum_size = Vector2(0, 34)
	community.pressed.connect(func() -> void: _open_story_community(story))
	actions.add_child(community)
	var manage := UiKit.ghost_button("Quản lý", 9)
	manage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manage.custom_minimum_size = Vector2(0, 34)
	manage.pressed.connect(func() -> void: _open_edit(story))
	actions.add_child(manage)
	var remove := UiKit.ghost_button("Xóa", 9)
	remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remove.custom_minimum_size = Vector2(0, 34)
	remove.add_theme_color_override("font_color", UiKit.ACCENT)
	remove.add_theme_color_override("font_hover_color", UiKit.ACCENT_DARK)
	remove.pressed.connect(func() -> void: _confirm_delete_story(story_id))
	actions.add_child(remove)
	box.add_child(actions)
	return card


func _works_reported_card(row: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiKit.badge("ĐÃ XÁC NHẬN VI PHẠM", UiKit.ACCENT, Color(1, 1, 1, 0.55)))
	line.add_child(UiKit.spacer())
	line.add_child(UiKit.label("%d người · %s" % [int(row.get("reporter_count", 0)), str(row.get("case_label", "Đang xử lý"))], 8, UiKit.WARN_INK))
	box.add_child(line)
	box.add_child(UiKit.wrap("Cọc tố cáo đang giữ: %s INK. Nếu bạn xóa tác phẩm, hoàn trả nguyên vẹn 100%% cho từng người tố cáo." % UiKit.token(float(row.get("refund_ink", 0.0))), 8, UiKit.INK_2))
	if bool(row.get("can_appeal", false)):
		box.add_child(UiKit.wrap("Khiếu nại kết luận Cấp 1 cần cọc 100 INK. Nếu bị chốt vi phạm: tịch thu 1.100 INK (1.000 ký quỹ + 100 cọc), chia 20% / 80%; INK chưa tiêu hoàn theo Phương án A.", 7, UiKit.WARN_INK))
		var case_data: Dictionary = row.get("case", {})
		var case_id := str(case_data.get("id", ""))
		var appeal := UiKit.button("Khiếu nại ngay · cọc 100 INK", false, 8)
		appeal.custom_minimum_size = Vector2(0, 32)
		appeal.pressed.connect(func() -> void: _open_case_appeal(case_id))
		box.add_child(appeal)
	else:
		box.add_child(UiKit.wrap("Hồ sơ đang trong phễu xét duyệt 48h. Chưa thể gửi thêm khiếu nại cho vụ này.", 7, UiKit.MUTED))
	return card


func _confirm_delete_story(story_id: String) -> void:
	var row := _work_row(story_id)
	if row.is_empty():
		app.toast("Không tìm thấy tác phẩm cần xóa.")
		return
	var story: Dictionary = row.get("story", {})
	var preview: Dictionary = CREATOR_WORKS.delete_preview(app.store, app.report_center, story, row.get("escrow", {}))
	var sheet: Dictionary = app.open_sheet("Xóa tác phẩm", 720.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label("Xóa “%s” khỏi InkBay?" % str(row.get("title", "Tác phẩm")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("%s · %s · %d chương" % [str(row.get("format_label", "NOVEL")), str(row.get("genre", "")), int(row.get("chapters", 0))], 9, UiKit.MUTED))
	var warn := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	var warn_box := VBoxContainer.new()
	warn_box.add_theme_constant_override("separation", 5)
	warn.add_child(warn_box)
	warn_box.add_child(UiKit.label("Quy tắc dòng tiền khi xóa", 10, UiKit.WARN_INK, true))
	for line in CREATOR_WORKS.delete_warning(preview):
		warn_box.add_child(UiKit.wrap(str(line), 8, UiKit.INK_2))
	box.add_child(warn)
	if int(preview.get("reporter_count", 0)) > 0:
		var refund := UiKit.panel(UiKit.OK_SOFT, 12, UiKit.OK, 1, Vector4(11, 9, 11, 9))
		refund.add_child(UiKit.wrap("Hoàn trả ngay khi xóa: %s INK cọc tố cáo cho %d người. Không in INK ảo." % [UiKit.token(float(preview.get("reporter_refund_ink", 0.0))), int(preview.get("reporter_count", 0))], 8, UiKit.OK))
		box.add_child(refund)
	var confirm := CheckBox.new()
	if bool(preview.get("violation_established", false)):
		confirm.text = "Tôi hiểu vụ đã chốt VI PHẠM: xóa sẽ tịch thu ký quỹ và cọc khiếu nại để chia 20/80, kèm cấm đăng 10 ngày."
	else:
		confirm.text = "Tôi hiểu ký quỹ 1.000 INK vẫn khóa đủ 365 ngày và tác phẩm không thể khôi phục."
	confirm.add_theme_font_override("font", UiKit.ui_font())
	confirm.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if confirm.has_method("set_autowrap_mode"):
		confirm.call("set_autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
	box.add_child(confirm)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var cancel := UiKit.ghost_button("Hủy", 9)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.custom_minimum_size = Vector2(0, 40)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	actions.add_child(cancel)
	var remove := UiKit.button("Xóa tác phẩm", true, 9)
	remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remove.custom_minimum_size = Vector2(0, 40)
	remove.disabled = true
	confirm.toggled.connect(func(enabled: bool) -> void: remove.disabled = not enabled)
	remove.pressed.connect(func() -> void:
		var result: Dictionary = CREATOR_WORKS_STATE.delete_story(app, story_id)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể xóa tác phẩm.")))
			return
		app._close_sheets()
		app.studio_section = "works"
		app.show_studio()
		app.toast(str(result.get("message", "Đã xóa tác phẩm.")))
	)
	actions.add_child(remove)
	footer.add_child(actions)


func _escrow_overview_card() -> Control:
	var publish: AuthorPublishState = app.author_publish
	var locked_ink := publish.total_locked_ink()
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	box.add_child(UiKit.tracked("KÝ QUỸ TÁC PHẨM · 365 NGÀY", 7, UiKit.GOLD_BRIGHT, 1))
	var total := UiKit.label("%s INK" % UiKit.token(locked_ink), 22, UiKit.GOLD_BRIGHT, true)
	total.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(total)
	box.add_child(UiKit.label("Tổng số INK đang ký quỹ", 8, Color(0.96, 0.92, 0.85, 0.66)))
	var detail := UiKit.cream_button("Xem chi tiết", 10)
	detail.custom_minimum_size = Vector2(0, 36)
	detail.pressed.connect(_open_escrow_detail)
	box.add_child(detail)
	return card


func _open_escrow_appeal(escrow: Dictionary) -> void:
	var wallet: WalletState = app.wallet_state
	var available := float(wallet.available_leaf)
	var story_id := str(escrow.get("story_id", ""))
	var notice: Dictionary = escrow.get("notice", {})
	var sheet: Dictionary = app.open_sheet("Khiếu nại kết luận Cấp 1", 748.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.tracked("TÁC PHẨM · %s" % str(escrow.get("title", "")) .to_upper(), 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap(str(notice.get("summary", "Kết quả Cấp 1 đạt ngưỡng đồng thuận ≥ 90%.")), 10, UiKit.INK_2))
	var detail := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 4)
	detail.add_child(detail_box)
	detail_box.add_child(_money_line("Nhóm lỗi", str(notice.get("reason", "Đạo nhái")), UiKit.INK, true))
	detail_box.add_child(_money_line("Đồng thuận Cấp 1", "%d%%" % AuthorPublishEngine.consensus_percent(int(notice.get("consensus_permille", 900))), UiKit.ACCENT, true))
	detail_box.add_child(_money_line("Người tố cáo", "%d người" % int(notice.get("reporter_count", 0)), UiKit.INK))
	detail_box.add_child(UiKit.wrap("Hệ thống chưa chia INK ở bước này. Khiếu nại sẽ được chuyển tới Cấp 2 & Cấp 3 (hoặc 50% Cấp 1 nếu chưa có Cấp 2).", 8, UiKit.MUTED))
	box.add_child(detail)
	box.add_child(_field_label("Lý do phản biện · tối thiểu 8 ký tự"))
	var reason := _text_area("", 82, "Ví dụ: Tác phẩm được viết trước bản bị tố cáo, có nhật ký chỉnh sửa và bản thảo lưu trữ…")
	box.add_child(reason)
	box.add_child(_field_label("Bằng chứng phản biện · tối thiểu 12 ký tự"))
	var evidence := _text_area("", 82, "Liên kết bản thảo, mốc thời gian đăng tải, mã xác minh chính chủ Web2/Web3…")
	box.add_child(evidence)
	var deposit := UiKit.panel(UiKit.SURFACE, 14, UiKit.GOLD if available >= AuthorPublishTypes.APPEAL_DEPOSIT_INK else UiKit.WARN_LINE, 1, Vector4(12, 10, 12, 10))
	var deposit_box := VBoxContainer.new()
	deposit_box.add_theme_constant_override("separation", 5)
	deposit.add_child(deposit_box)
	deposit_box.add_child(UiKit.label("Cọc khiếu nại 100 INK", 11, UiKit.INK, true))
	deposit_box.add_child(_money_line("Khả dụng hiện tại", "%s INK" % UiKit.token(available), UiKit.INK))
	deposit_box.add_child(_money_line("Sau khi đặt cọc", "%s INK" % UiKit.token(maxf(0.0, available - AuthorPublishTypes.APPEAL_DEPOSIT_INK)), UiKit.OK if available >= AuthorPublishTypes.APPEAL_DEPOSIT_INK else UiKit.WARN_INK))
	deposit_box.add_child(UiKit.wrap("Thắng kiện: hoàn 100 INK và giữ nguyên chu kỳ 365 ngày. Thua kiện: 100 INK nhập vào tổng quỹ 1.100 INK để chia 20% / 80%.", 8, UiKit.MUTED))
	box.add_child(deposit)
	var footer: VBoxContainer = sheet["footer"]
	var confirm := UiKit.button("Gửi khiếu nại · cọc 100 INK", true, 10)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.disabled = available < AuthorPublishTypes.APPEAL_DEPOSIT_INK
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.author_publish.submit_appeal(story_id, reason.text, evidence.text)
		app.toast(str(result.get("message", "Không thể gửi khiếu nại.")))
		if bool(result.get("ok", false)):
			app.show_studio()
	)
	footer.add_child(confirm)
	if available < AuthorPublishTypes.APPEAL_DEPOSIT_INK:
		footer.add_child(UiKit.wrap("Cần thêm %s INK để đủ cọc khiếu nại." % UiKit.token(AuthorPublishTypes.APPEAL_DEPOSIT_INK - available), 8, UiKit.WARN_INK))


func _open_escrow_detail() -> void:
	var sheet: Dictionary = app.open_sheet("Ký quỹ tác phẩm", 780.0)
	escrow_sheet = sheet
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	box.add_child(holder)
	escrow_sheet["holder"] = holder
	_render_escrow_detail()
	var footer: VBoxContainer = sheet["footer"]
	var done := UiKit.cream_button("Xong", 10)
	done.custom_minimum_size = Vector2(0, 38)
	done.pressed.connect(func() -> void: app.close_sheet())
	footer.add_child(done)


func _render_escrow_detail() -> void:
	var holder: VBoxContainer = escrow_sheet.get("holder", null)
	if holder == null or not is_instance_valid(holder):
		return
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	var now := int(Time.get_unix_time_from_system())
	var publish: AuthorPublishState = app.author_publish
	publish.process_refunds(now)
	var rows: Array = CREATOR_OVERVIEW.escrow_detail_rows(app.store, publish.escrows(), _author(), now)
	var total := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(12, 10, 12, 10))
	var total_box := VBoxContainer.new()
	total_box.add_theme_constant_override("separation", 2)
	total.add_child(total_box)
	total_box.add_child(UiKit.tracked("TỔNG INK ĐANG KÝ QUỸ", 7, UiKit.GOLD_BRIGHT, 1))
	total_box.add_child(UiKit.label("%s INK" % UiKit.token(publish.total_locked_ink()), 20, UiKit.CREAM, true))
	holder.add_child(total)
	if rows.is_empty():
		holder.add_child(UiKit.wrap("Chưa có tác phẩm nào đã ký quỹ 1.000 INK. Ký quỹ xuất hiện khi bạn đăng truyện mới.", 9, UiKit.INK_2))
		return
	for raw in rows:
		var row: Dictionary = raw
		var escrow: Dictionary = publish.escrow_for(str(row.get("story_id", "")))
		holder.add_child(_escrow_detail_row(row, escrow))


func _escrow_detail_row(row: Dictionary, escrow: Dictionary = {}) -> Control:
	var kind := str(row.get("status_kind", "locked"))
	var accent := UiKit.GOLD
	var soft := UiKit.WARN_BG
	var border := UiKit.LINE
	if kind == "refunded":
		accent = UiKit.OK
		soft = UiKit.OK_SOFT
		border = Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.35)
	elif kind == "forfeited":
		accent = UiKit.ACCENT
		soft = UiKit.ACCENT_SOFT
		border = Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.3)
	elif kind == "deleted":
		accent = UiKit.WARN_INK
		border = UiKit.WARN_LINE
	var card := UiKit.panel(UiKit.PAPER_2, 12, border, 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var format_label := "COMIC" if bool(row.get("is_comic", str(row.get("format", "")) == "COMIC")) else "NOVEL"
	top.add_child(UiKit.badge(format_label, UiKit.INK, UiKit.PAPER_DEEP))
	top.add_child(UiKit.spacer())
	var deposit := UiKit.label(str(row.get("deposit_label", "1.000 INK")), 12, UiKit.GOLD, true)
	top.add_child(deposit)
	box.add_child(top)
	var title := UiKit.label(str(row.get("title", "Tác phẩm")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(UiKit.wrap("Thể loại: %s" % str(row.get("genre_text", row.get("genre", ""))), 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("%s · Ngôn ngữ gốc: %s" % [
		str(row.get("origin_label", "Tự sáng tác")),
		str(row.get("original_language_label", "Tiếng Việt"))
	], 8, UiKit.INK_2))
	var chapter_pricing_text := str(row.get("chapter_pricing_text", "")).strip_edges()
	if not chapter_pricing_text.is_empty():
		box.add_child(UiKit.wrap(chapter_pricing_text, 8, UiKit.INK_2))
	box.add_child(UiKit.badge(str(row.get("status_label", "")), accent, soft))
	box.add_child(UiKit.wrap(str(row.get("milestone", "")), 8, UiKit.MUTED))
	var note := str(row.get("note", "")).strip_edges()
	if not note.is_empty():
		box.add_child(UiKit.wrap(note, 8, UiKit.WARN_INK))
	if str(row.get("status", "")) == AuthorPublishTypes.STATUS_NOTICE and not escrow.is_empty():
		var appeal := UiKit.ghost_button("Gửi khiếu nại · cọc 100 INK", 8)
		appeal.custom_minimum_size = Vector2(0, 34)
		appeal.pressed.connect(_open_escrow_appeal.bind(escrow))
		box.add_child(appeal)
	if kind == "locked" or kind == "deleted":
		box.add_child(_bar(float(row.get("progress", 0.0)), 1.0, accent, 4, UiKit.PAPER_DEEP))
	return card


func _build_deposit_check_card(form: Dictionary, _editing: bool, existing_story: Dictionary) -> Control:
	var wallet: WalletState = app.wallet_state
	var story_id := str(form.get("story_id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if not story_id.is_empty() else {}
	var state := ESCROW_STATUS.state_of(escrow)
	var has_record := ESCROW_STATUS.has_record(escrow)
	var needs_deposit := ESCROW_STATUS.needs_deposit(escrow, existing_story)
	form["escrow_funded"] = has_record and state != ESCROW_STATUS.STATE_FORFEITED
	if not existing_story.is_empty() and str(existing_story.get("status", "")) != "Bản nháp":
		form["escrow_funded"] = state != ESCROW_STATUS.STATE_FORFEITED
	var accent := UiKit.GOLD
	if has_record:
		accent = UiKit.OK
	if state == ESCROW_STATUS.STATE_REPORTED or state == ESCROW_STATUS.STATE_APPEAL or state == ESCROW_STATUS.STATE_FORFEITED:
		accent = UiKit.WARN_LINE
	var card := UiKit.panel(UiKit.SURFACE, 14, accent, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var headline := UiKit.wrap("", 11, UiKit.INK, true)
	box.add_child(headline)
	var available_line := UiKit.wrap("", 9, UiKit.INK_2)
	box.add_child(available_line)
	var after_line := UiKit.wrap("", 9, UiKit.INK_2)
	box.add_child(after_line)
	var refund_line := UiKit.wrap("", 9, UiKit.INK_2)
	box.add_child(refund_line)
	var lock_note := UiKit.wrap("", 8, UiKit.WARN_INK)
	box.add_child(lock_note)
	var topup := UiKit.ghost_button("", 8)
	topup.custom_minimum_size = Vector2(0, 32)
	topup.visible = false
	box.add_child(topup)
	var fill := func() -> void:
		var now := int(Time.get_unix_time_from_system())
		var available := float(wallet.available_leaf)
		headline.text = ESCROW_STATUS.headline(escrow, now)
		lock_note.text = ESCROW_STATUS.note(escrow, now)
		topup.visible = false
		if not has_record and not needs_deposit:
			headline.text = "Tác phẩm đã xuất bản trước đây · không thu ký quỹ lại"
			headline.add_theme_color_override("font_color", UiKit.OK)
			available_line.text = "Ký quỹ 1.000 INK chỉ thu một lần cho mỗi bộ truyện."
			after_line.text = ""
			refund_line.text = ""
			lock_note.text = "Sửa truyện trực tiếp; định dạng NOVEL/COMIC vẫn khóa sau xuất bản."
			return
		if state == ESCROW_STATUS.STATE_LOCKED:
			headline.add_theme_color_override("font_color", UiKit.OK)
			available_line.text = "Trạng thái: %s · ngày %d/90" % [AuthorPublishTypes.status_label(str(escrow.get("status", ""))), AuthorPublishEngine.elapsed_days(escrow, now)]
			after_line.text = "Không trừ thêm INK khi lưu hoặc xuất bản lại."
			refund_line.text = "Hoàn 1.000 INK dự kiến: %s" % AuthorPublishEngine.refund_date_label(escrow, now)
			lock_note.text = "Huy hiệu Tác giả: %s · ký quỹ chỉ thu 1 lần." % ("đã kích hoạt" if app.store.author_badge_active() else "sẽ kích hoạt khi đăng")
			lock_note.add_theme_color_override("font_color", UiKit.OK)
			return
		if state == ESCROW_STATUS.STATE_REFUNDED:
			headline.add_theme_color_override("font_color", UiKit.OK)
			available_line.text = "Đã hoàn đủ 1.000 INK về ví khả dụng."
			after_line.text = "Sửa truyện mở trực tiếp; không cần đặt cọc lại."
			var refunded_at := int(escrow.get("refunded_at", 0))
			refund_line.text = "Đã hoàn cọc ngày %s" % (AuthorPublishEngine.date_label(refunded_at) if refunded_at > 0 else "đủ 365 ngày")
			lock_note.add_theme_color_override("font_color", UiKit.OK)
			return
		if state == ESCROW_STATUS.STATE_REPORTED or state == ESCROW_STATUS.STATE_APPEAL or state == ESCROW_STATUS.STATE_FORFEITED:
			headline.add_theme_color_override("font_color", UiKit.WARN_INK)
			available_line.text = "Ký quỹ 1.000 INK đã được ghi nhận trước đó."
			after_line.text = "Không phát sinh khoản đặt cọc mới."
			refund_line.text = ""
			lock_note.add_theme_color_override("font_color", UiKit.WARN_INK)
			return
		var ban: Dictionary = VIOLATION_PENALTY.can_publish_new(app.author_publish.escrows(), now)
		if not bool(ban.get("ok", true)):
			headline.text = "Tạm khóa đăng truyện mới"
			headline.add_theme_color_override("font_color", UiKit.WARN_INK)
			available_line.text = ""
			after_line.text = ""
			refund_line.text = ""
			lock_note.text = str(ban.get("message", "Đang trong thời hạn phạt đăng truyện mới."))
			lock_note.add_theme_color_override("font_color", UiKit.WARN_INK)
			topup.visible = false
			return
		var missing := maxf(0.0, AuthorPublishTypes.STORY_DEPOSIT_INK - available)
		var due := AuthorPublishEngine.refund_due_at(now)
		available_line.text = "Ví khả dụng: %s INK" % UiKit.token(available)
		after_line.text = "Sau khi khóa cọc: %s INK" % UiKit.token(maxf(0.0, available - AuthorPublishTypes.STORY_DEPOSIT_INK))
		refund_line.text = "Hoàn đủ 1.000 INK vào %s nếu không vi phạm" % AuthorPublishEngine.date_label(due)
		lock_note.text = "Kích hoạt Huy hiệu Tác giả sẽ khóa kiểm duyệt do xung đột lợi ích: đóng ca mới, giữ lịch sử và chỉ hoàn tất ca đang mở."
		if missing > 0.0:
			headline.add_theme_color_override("font_color", UiKit.WARN_INK)
			available_line.text += " · Thiếu %s INK" % UiKit.token(missing)
			topup.visible = wallet.pi_balance > 0.0
			topup.text = "Nạp INK để đủ cọc (cần thêm %s INK)" % UiKit.token(missing)
			topup.disabled = false
		else:
			headline.add_theme_color_override("font_color", UiKit.OK)
	var refresh := func() -> void:
		fill.call()
		available_line.visible = not available_line.text.strip_edges().is_empty()
		after_line.visible = not after_line.text.strip_edges().is_empty()
		refund_line.visible = not refund_line.text.strip_edges().is_empty()
	topup.pressed.connect(func() -> void:
		app.open_wallet_deposit()
	)
	refresh.call()
	return card


func _confirm_story_status_toggle(story: Dictionary) -> void:
	if str(story.get("status", "")) == "Đang ra":
		var result: Dictionary = AUTHOR_STORIES.toggle_status(app.store, str(story.get("id", "")))
		app.show_studio()
		app.toast(str(result.get("status", "Đã chuyển sang bản nháp.")))
		return
	var sheet: Dictionary = app.open_sheet("Xuất bản truyện", 560.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var story_id := str(story.get("id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id)
	var escrow_state := ESCROW_STATUS.state_of(escrow)
	var funded := ESCROW_STATUS.has_record(escrow) and escrow_state != ESCROW_STATUS.STATE_FORFEITED
	if str(story.get("status", "")) != "Bản nháp":
		funded = escrow_state != ESCROW_STATUS.STATE_FORFEITED
	var ban: Dictionary = VIOLATION_PENALTY.can_publish_new(app.author_publish.escrows(), int(Time.get_unix_time_from_system()))
	body.add_child(UiKit.wrap(str(story.get("title", "Tác phẩm")), 13, UiKit.INK, true))
	if funded:
		body.add_child(UiKit.wrap("Tác phẩm đã ký quỹ 1.000 INK đúng một lần. Xuất bản lại không trừ thêm INK và không đặt cọc lại.", 9, UiKit.MUTED))
	else:
		body.add_child(UiKit.wrap("Xuất bản kích hoạt Huy hiệu Tác giả và khóa 1.000 INK trong 365 ngày. Hoàn đủ nếu không vi phạm; quyền kiểm duyệt chuyển sang trạng thái khóa xung đột lợi ích.", 9, UiKit.MUTED))
		if not bool(ban.get("ok", true)):
			body.add_child(UiKit.wrap(str(ban.get("message", "")), 9, UiKit.WARN_INK))
	if not funded:
		body.add_child(_build_deposit_check_card({"story_id": story_id}, true, story))
	var rights := CheckBox.new()
	rights.text = "Tôi sở hữu hoặc có quyền sử dụng nội dung này."
	rights.button_pressed = bool(story.get("rights_confirmed", false))
	rights.add_theme_font_override("font", UiKit.ui_font())
	rights.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	rights.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if rights.has_method("set_autowrap_mode"):
		rights.call("set_autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
	body.add_child(rights)
	var confirm := UiKit.button("Xác nhận xuất bản", true, 10)
	confirm.pressed.connect(func() -> void:
		if not rights.button_pressed:
			app.toast("Cần xác nhận quyền tác giả trước khi xuất bản.")
			return
		if not funded:
			var penalty: Dictionary = VIOLATION_PENALTY.can_publish_new(app.author_publish.escrows(), int(Time.get_unix_time_from_system()))
			if not bool(penalty.get("ok", true)):
				app.toast(str(penalty.get("message", "Đang trong thời hạn phạt đăng truyện mới.")))
				return
			if float(app.wallet_state.available_leaf) + 0.000001 < AuthorPublishTypes.STORY_DEPOSIT_INK:
				app.toast("Cần đủ 1.000 INK để ký quỹ 365 ngày.")
				return
			var proof := AuthorPublishEngine.proof_payload(AuthorPublishTypes.ORIGIN_FIRST, "", "", "")
			var publish_result: Dictionary = app.author_publish.publish_story(story, proof)
			if not bool(publish_result.get("ok", false)):
				app.toast(str(publish_result.get("message", "Không thể khóa ký quỹ 1.000 INK.")))
				return
		app.store.update_story(story_id, {"status": "Đang ra", "rights_confirmed": true})
		app._close_sheets()
		app.show_studio()
		app.toast("Truyện đã chuyển sang Đang ra · ký quỹ 1.000 INK giữ nguyên." if funded else "Truyện đã chuyển sang Đang ra · ký quỹ 365 ngày đã ghi nhận.")
	)
	footer.add_child(confirm)


func _ok_button(text: String, font_size: int = 10) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiKit.ui_font())
	button.add_theme_font_size_override("font_size", UiKit.readable_font_size(font_size))
	button.add_theme_stylebox_override("normal", UiKit.box(UiKit.OK, 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("hover", UiKit.box(UiKit.OK.lightened(0.08), 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.OK.darkened(0.1), 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 9))
	button.add_theme_color_override("font_color", UITokens.TEXT_ON_DARK)
	button.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_DARK)
	button.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_DARK)
	return button


func _lang_tone(code: String) -> Color:
	return LANG_TONES.get(code, UiKit.PINE_2)


func _lang_chip(code: String, diameter: int = 36) -> Control:
	var chip := UiKit.panel(_lang_tone(code), 10, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	chip.custom_minimum_size = Vector2(diameter, diameter)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := UiKit.label(code.to_upper(), int(diameter * 0.27), UiKit.CREAM, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


func _build_finance() -> void:
	col.add_child(_section_head("Tài chính & ví", "Doanh thu gốc vào ví ngay · khóa 90 ngày chống khiếu nại", "Sao kê", _open_ledger_sheet))
	col.add_child(_finance_hero())
	col.add_child(_wallet_card())
	col.add_child(_sub_head("Trạng thái giải ngân", "Đối soát", _open_reconcile))
	col.add_child(_payout_timeline())
	col.add_child(_revenue_sources())
	col.add_child(_ledger_card())
	col.add_child(UiKit.wrap("Tác giả nhận 90% chương gốc · nền tảng 10% · bản dịch chia theo tỷ lệ tác giả chốt khi tuyển dịch giả.", 9, UiKit.MUTED))


func _finance_hero() -> Control:
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.22), 1, Vector4(16, 14, 16, 14))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.3))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(UiKit.tracked("VÍ INK · SỐ DƯ KHẢ DỤNG", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label(UiKit.money(_author_available()), 32, UiKit.CREAM, true))
	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 18)
	meta.add_theme_constant_override("v_separation", 6)
	meta.add_child(_hero_meta("ĐANG KHÓA 90 NGÀY", UiKit.money(_author_locked()), UiKit.GOLD_BRIGHT))
	meta.add_child(_hero_meta("ĐÃ MỞ KHÓA", UiKit.money(_author_released()), Color(0.97, 0.93, 0.86, 0.7)))
	meta.add_child(_hero_meta("VÍ", "INK", UiKit.CREAM))
	box.add_child(meta)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var payout := UiKit.cream_button("Thu nhập tác giả", 11)
	payout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	payout.custom_minimum_size = Vector2(0, 38)
	payout.pressed.connect(_open_payout)
	actions.add_child(payout)
	var ledger := UiKit.ghost_light("Sao kê auto-split", 11)
	ledger.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger.custom_minimum_size = Vector2(0, 38)
	ledger.pressed.connect(_open_ledger_sheet)
	actions.add_child(ledger)
	box.add_child(actions)
	box.add_child(UiKit.wrap("90% mỗi chương gốc vào ví tác giả ngay · khóa 90 ngày chống khiếu nại.", 7, Color(0.97, 0.93, 0.86, 0.5)))
	return card


func _wallet_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var badge := UiKit.panel(UiKit.PINE, 10, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	badge.custom_minimum_size = Vector2(34, 34)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glyph := UiKit.label("◈", 14, UiKit.GOLD_BRIGHT)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(glyph)
	row.add_child(badge)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 1)
	info.add_child(UiKit.tracked("VÍ NHẬN TIỀN", 7, UiKit.MUTED, 1))
	info.add_child(UiKit.label("Chưa liên kết ví", 11, UiKit.WARN_INK))
	info.add_child(UiKit.label("Liên kết ví để nhận doanh thu INK", 8, UiKit.MUTED))
	row.add_child(info)
	var kyc_badge := UiKit.badge("Chưa KYC", UiKit.MUTED, UiKit.PAPER_DEEP)
	kyc_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	kyc_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(kyc_badge)
	return card


func _payout_timeline() -> Control:
	var rows: Array = []
	for lock_row in _author_lock_rows().slice(0, 3):
		var lock: Dictionary = lock_row
		var when := Time.get_datetime_dict_from_unix_time(int(lock.get("unlock_at", 0)))
		rows.append({
			"date": "%02d/%02d" % [int(when.get("day", 1)), int(when.get("month", 1))],
			"amount": UiKit.money(int(round(float(lock.get("amount_ink", 0.0))))) + " INK · " + str(lock.get("story_title", "Tác phẩm")),
			"status": "Mở khóa",
			"tone": UiKit.GOLD
		})
	if rows.is_empty():
		rows.append({"date": "--", "amount": "Chưa có doanh thu chờ mở khóa", "status": "Trống", "tone": UiKit.MUTED})
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.wrap("Lịch mở khóa doanh thu", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var auto_badge := UiKit.badge("Tự động", UiKit.MUTED, UiKit.PAPER_DEEP)
	auto_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	head.add_child(auto_badge)
	box.add_child(head)
	for i in rows.size():
		var item: Dictionary = rows[i]
		var tone: Color = item.get("tone", UiKit.MUTED)
		var last := i == rows.size() - 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var rail := VBoxContainer.new()
		rail.custom_minimum_size = Vector2(9, 0)
		rail.add_theme_constant_override("separation", 2)
		var dot := UiKit.dot(tone, 8)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rail.add_child(dot)
		if not last:
			var line := ColorRect.new()
			line.color = UiKit.LINE
			line.custom_minimum_size = Vector2(1, 0)
			line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			line.size_flags_vertical = Control.SIZE_EXPAND_FILL
			rail.add_child(line)
		row.add_child(rail)
		var content := VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation", 1)
		var line_row := HBoxContainer.new()
		var period := UiKit.wrap("Kỳ %s" % str(item.get("date", "")), 10, UiKit.INK)
		period.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_row.add_child(period)
		var status_badge := UiKit.badge(str(item.get("status", "")), tone, _tone_soft(tone))
		status_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
		line_row.add_child(status_badge)
		content.add_child(line_row)
		content.add_child(UiKit.wrap(str(item.get("amount", "")), 9, UiKit.MUTED))
		row.add_child(content)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 10 if not last else 6)
		pad.add_child(row)
		box.add_child(pad)
	return card


func _revenue_sources() -> Control:
	var revenue := _revenue()
	var sources := [
		{"label": "Mở khoá chương gốc", "pct": 0.64, "color": UiKit.ACCENT},
		{"label": "Mở khoá bản dịch", "pct": 0.30, "color": UiKit.OK},
		{"label": "Tip từ fan", "pct": 0.06, "color": UiKit.PINE_2}
	]
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Nguồn doanh thu · 30 ngày", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(UiKit.money(revenue), 10, UiKit.GOLD))
	box.add_child(head)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	box.add_child(body)
	var donut := Donut.new()
	donut.custom_minimum_size = Vector2(92, 92)
	donut.setup(sources)
	body.add_child(donut)
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_theme_constant_override("separation", -2)
	var center_total := UiKit.label(UiKit.money(revenue) + " INK", 11, UiKit.INK, true)
	center_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(center_total)
	var center_sub := UiKit.label("tổng", 7, UiKit.MUTED)
	center_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(center_sub)
	donut.add_child(center)

	var legend := VBoxContainer.new()
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.add_theme_constant_override("separation", 7)
	for source in sources:
		var color: Color = source.get("color", UiKit.ACCENT)
		var pct := float(source.get("pct", 0.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(color, 6))
		row.add_child(UiKit.label(str(source.get("label", "")), 9, UiKit.INK))
		var rfill := Control.new()
		rfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rfill)
		row.add_child(UiKit.label("%d%%" % int(round(pct * 100.0)), 8, color))
		legend.add_child(row)
	body.add_child(legend)
	return card


func _ledger_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Lịch sử auto-split", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var all_btn := UiKit.ghost_button("Xem tất cả", 9)
	all_btn.pressed.connect(_open_ledger_sheet)
	head.add_child(all_btn)
	box.add_child(head)
	var rows := _ledger_rows()
	for i in mini(3, rows.size()):
		var item: Dictionary = rows[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		var title_label := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(title_label)
		var sub := UiKit.label("%s · %s" % [str(item.get("story", "")), str(item.get("at", ""))], 8, UiKit.MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(sub)
		info.add_child(UiKit.label("Gốc %s · phí %s · dịch %s" % [UiKit.money(int(item.get("gross", 0))), UiKit.money(int(item.get("fee", 0))), UiKit.money(int(item.get("trans", 0)))], 7, UiKit.MUTED))
		row.add_child(info)
		var right := VBoxContainer.new()
		right.custom_minimum_size = Vector2(78, 0)
		var net := UiKit.label("+%s" % UiKit.money(int(item.get("net", 0))), 11, UiKit.OK)
		net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(net)
		var tx := UiKit.label(str(item.get("tx", "")), 7, UiKit.MUTED)
		tx.clip_text = true
		tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tx.size_flags_horizontal = Control.SIZE_SHRINK_END
		tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(tx)
		row.add_child(right)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 7)
		pad.add_theme_constant_override("margin_bottom", 7)
		pad.add_child(row)
		box.add_child(pad)
		if i < mini(3, rows.size()) - 1:
			box.add_child(UiKit.vline(1, UiKit.LINE))
	return card


func _open_chapters(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chương & giá khoá", 590.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var free := int(story.get("free_count", 3))
	var price := int(story.get("price", 0))
	var free_count := mini(free, chapters.size())
	box.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
	box.add_child(UiKit.wrap("%d chương · %d miễn phí · %d trả phí" % [chapters.size(), free_count, maxi(0, chapters.size() - free_count)], 9, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER, 14, UiKit.LINE, 1, Vector4(11, 4, 11, 4))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	for i in chapters.size():
		var chapter: Dictionary = chapters[i]
		var index_value := int(chapter.get("index", i + 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		var title := UiKit.label("Chương %d · %s" % [index_value, str(chapter.get("title", ""))], 10, UiKit.INK)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(title)
		var is_free := index_value <= free
		info.add_child(UiKit.label("%s lượt đọc · %s" % [MobileUi.compact(int(chapter.get("reads", 0))), "Miễn phí" if is_free else "Trả phí"], 8, UiKit.MUTED))
		row.add_child(info)
		row.add_child(_mini_chip("Miễn phí" if is_free else UiKit.money(price), UiKit.OK if is_free else UiKit.GOLD, UiKit.OK_SOFT if is_free else UiKit.WARN_BG))
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 7)
		pad.add_theme_constant_override("margin_bottom", 7)
		pad.add_child(row)
		list.add_child(pad)
		if i < chapters.size() - 1:
			list.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(panel)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var publish := UiKit.button("Đăng chương mới", true, 11)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.pressed.connect(func() -> void: _open_write_chapter(story_ref))
	actions.add_child(publish)
	var pricing := UiKit.ghost_button("Cấu hình giá khoá", 10)
	pricing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pricing.pressed.connect(func() -> void: _open_pricing(story_ref))
	actions.add_child(pricing)
	box.add_child(actions)


func _open_pricing(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Giá khoá chương", 500.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	var form := {
		"free_count": str(int(story.get("free_count", story.get("free_chapters_count", 3)))),
		"price": str(int(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK)))
	}
	box.add_child(UiKit.wrap("Thiết lập mặc định cho “%s”. Giá riêng từng chương đã chỉnh sẽ được giữ nguyên." % str(story.get("title", "")), 9, UiKit.MUTED))
	box.add_child(_field_label("Số chương đầu miễn phí"))
	var free_input := _line_edit(str(form["free_count"]))
	free_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	free_input.max_length = 5
	box.add_child(free_input)
	var free_preset_values := ["0", "1", "3", "5", "10"]
	var free_choices := _choice_row("Chọn nhanh số chương miễn phí", [["0", "0"], ["1", "1"], ["3", "3"], ["5", "5"], ["10", "10"]], form["free_count"], func(value: String) -> void:
		form["free_count"] = value
		free_input.text = value
	)
	box.add_child(free_choices)
	free_input.text_changed.connect(func(value: String) -> void:
		form["free_count"] = value
		var chips := free_choices.get_child(1) as Control
		for index in range(chips.get_child_count()):
			UiKit.set_chip_state(chips.get_child(index) as Button, free_preset_values[index] == value.strip_edges())
	)
	box.add_child(_field_label("Giá mở khoá mặc định · INK mỗi chương"))
	var price_input := _line_edit(str(form["price"]))
	price_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	price_input.max_length = 6
	box.add_child(price_input)
	var price_preset_values := ["0", "5", "8", "10", "12", "15"]
	var price_choices := _choice_row("Giá gợi ý", [["0", "Miễn phí"], ["5", "5 INK"], ["8", "8 INK"], ["10", "10 INK"], ["12", "12 INK"], ["15", "15 INK"]], form["price"], func(value: String) -> void:
		form["price"] = value
		price_input.text = value
	)
	box.add_child(price_choices)
	price_input.text_changed.connect(func(value: String) -> void:
		form["price"] = value
		var chips := price_choices.get_child(1) as Control
		for index in range(chips.get_child_count()):
			UiKit.set_chip_state(chips.get_child(index) as Button, price_preset_values[index] == value.strip_edges())
	)
	var info := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 3)
	info.add_child(info_box)
	info_box.add_child(UiKit.label("Tác giả nhận 90% mỗi chương gốc", 10, UiKit.OK))
	info_box.add_child(UiKit.wrap("Nền tảng luôn nhận 10%. Với bản dịch, tác giả và dịch giả chia theo tỷ lệ đã đăng tuyển, nền tảng vẫn 10%.", 8, UiKit.MUTED))
	box.add_child(info)
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Lưu giá"
	save.pressed.connect(func() -> void:
		var free_text := str(form["free_count"]).strip_edges()
		var price_text := str(form["price"]).strip_edges()
		if not free_text.is_valid_int() or free_text.to_int() < 0 or free_text.to_int() > 10000:
			app.toast("Số chương miễn phí phải là số nguyên từ 0 đến 10.000.")
			return
		if not price_text.is_valid_int() or price_text.to_int() < 0 or price_text.to_int() > 100000:
			app.toast("Giá mở khóa phải là số nguyên từ 0 đến 100.000 INK.")
			return
		var free_count := free_text.to_int()
		var leaf := float(price_text.to_int())
		app.store.update_story(str(story_ref.get("id", "")), {
			"free_chapters_count": free_count,
			"default_chapter_price_leaf": leaf,
			"price": int(leaf)
		})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã lưu %d chương miễn phí và giá mở khóa %s INK." % [free_count, UiKit.token(leaf)])
	)
	_sheet_footer(sheet).add_child(actions["row"])


func _open_languages(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Phiên bản ngôn ngữ", 590.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	box.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
	box.add_child(UiKit.wrap("Bản gốc và các bản dịch cộng đồng. Doanh thu bản dịch được chia tự động theo tỷ lệ dự án.", 9, UiKit.MUTED))
	for version in _languages_for(story):
		box.add_child(_language_row(version))
	var add := UiKit.button("＋ Thêm ngôn ngữ", true, 11)
	add.pressed.connect(func() -> void:
		_add_language(story_ref)
		app._close_sheets()
		_open_languages(story_ref)
	)
	box.add_child(add)
	var manage := UiKit.ghost_button("Quản lý tỷ lệ chia bản dịch", 10)
	manage.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translation_tab("author")
	)
	box.add_child(manage)


func _language_row(version: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var code := str(version.get("code", "vi"))
	row.add_child(_lang_chip(code, 32))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	info.add_child(UiKit.label(str(version.get("name", "")), 11, UiKit.INK, true))
	var sub := UiKit.label("%s · %s" % [str(version.get("translator", "")), str(version.get("status", ""))], 8, UiKit.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(sub)
	var progress := int(version.get("progress", 0))
	if progress > 0 and progress < 100:
		info.add_child(_bar(float(progress), 100.0, UiKit.ACCENT, 4))
	row.add_child(info)
	var badge_text := "%d%%" % progress
	var badge_fg := UiKit.GOLD
	var badge_bg := UiKit.WARN_BG
	if progress >= 100:
		badge_text = AppLanguage.t("Gốc") if code == "vi" else AppLanguage.t("Đủ")
		badge_fg = UiKit.OK
		badge_bg = UiKit.OK_SOFT
	var badge := UiKit.badge(badge_text, badge_fg, badge_bg)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	return card


func _add_language(story: Dictionary) -> void:
	var versions := _languages_for(story)
	var existing := {}
	for version in versions:
		existing[str(version.get("code", ""))] = true
	for code in LANG_ORDER:
		if existing.has(code):
			continue
		versions.append({"code": str(code), "name": str(LANG_NAMES.get(code, code)), "translator": "Chưa gán", "progress": 0, "status": "Chờ dịch giả"})
		app.toast("Đã thêm bản dịch %s — chờ gán dịch giả" % str(LANG_NAMES.get(code, code)))
		return
	app.toast("Đã bật đủ 12 ngôn ngữ cho tác phẩm")


func _open_split(project: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Tỷ lệ chia bản dịch", 500.0)
	var box: VBoxContainer = sheet["box"]
	var split := _split_of(project)
	var current := int(split[0])
	var project_ref := project
	var form := {"author": current}
	box.add_child(UiKit.label("%s · %s" % [str(project.get("name", "")), str(project.get("story", {}).get("title", ""))], 10, UiKit.MUTED))
	var bar := SplitBar.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.setup([
		{"weight": float(current), "color": UiKit.ACCENT},
		{"weight": float(90 - current), "color": UiKit.OK},
		{"weight": 10.0, "color": UiKit.GOLD}
	])
	box.add_child(bar)
	var legend := UiKit.label("Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [current, 90 - current], 9, UiKit.INK_2)
	box.add_child(legend)
	var money_line := UiKit.label(_split_preview(current), 10, UiKit.OK)
	box.add_child(money_line)
	box.add_child(_choice_row("Tác giả nhận", [["80", "80 / 10"], ["70", "70 / 20"], ["60", "60 / 30"], ["50", "50 / 40"]], str(current), func(value: String) -> void:
		var author_share := int(value)
		form["author"] = author_share
		bar.setup([
			{"weight": float(author_share), "color": UiKit.ACCENT},
			{"weight": float(90 - author_share), "color": UiKit.OK},
			{"weight": 10.0, "color": UiKit.GOLD}
		])
		bar.queue_redraw()
		legend.text = "Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [author_share, 90 - author_share]
		money_line.text = _split_preview(author_share)
	))
	box.add_child(UiKit.wrap("Tự động chia mỗi lượt mở khoá bản dịch. Dịch giả nhận phần của mình ngay khi giao dịch được xác nhận trên chuỗi.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Lưu tỷ lệ"
	save.pressed.connect(func() -> void:
		var author_share := int(form["author"])
		project_splits[str(project_ref.get("id", "p1"))] = [author_share, 90 - author_share]
		app._close_sheets()
		app.show_studio()
		app.toast("Đã lưu tỷ lệ %d / %d / 10 cho bản dịch" % [author_share, 90 - author_share])
	)
	_sheet_footer(sheet).add_child(actions["row"])


func _split_preview(author_share: int) -> String:
	var translator_share := 90 - author_share
	return "Trên 100 INK: tác giả %s INK · dịch giả %s INK · nền tảng 10 INK" % [UiKit.money(author_share), UiKit.money(translator_share)]


func _open_ledger_sheet() -> void:
	var sheet: Dictionary = app.open_sheet("Sao kê auto-split", 620.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Mỗi giao dịch được chia ngay: nền tảng 10%, phần dịch giả theo tỷ lệ dự án, phần còn lại vào ví tác giả.", 9, UiKit.MUTED))
	for row_data in _ledger_rows():
		var item: Dictionary = row_data
		var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var box2 := VBoxContainer.new()
		box2.add_theme_constant_override("separation", 4)
		card.add_child(box2)
		var top := HBoxContainer.new()
		var title := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top.add_child(title)
		top.add_child(UiKit.label("+%s" % UiKit.money(int(item.get("net", 0))), 11, UiKit.OK))
		box2.add_child(top)
		box2.add_child(UiKit.label("%s · %s · %s" % [str(item.get("story", "")), str(item.get("at", "")), str(item.get("tx", ""))], 8, UiKit.MUTED))
		var share := SplitBar.new()
		share.custom_minimum_size = Vector2(0, 5)
		var gross := maxi(1, int(item.get("gross", 1)))
		share.setup([
			{"weight": float(int(item.get("fee", 0))), "color": UiKit.LINE_STRONG},
			{"weight": float(int(item.get("trans", 0))), "color": UiKit.OK},
			{"weight": float(int(item.get("net", 0))), "color": UiKit.ACCENT}
		])
		box2.add_child(share)
		box2.add_child(UiKit.label("Gốc %s · phí %s · dịch %s" % [UiKit.money(gross), UiKit.money(int(item.get("fee", 0))), UiKit.money(int(item.get("trans", 0)))], 7, UiKit.MUTED))
		box.add_child(card)
	box.add_child(UiKit.wrap("Doanh thu gốc vào ví tác giả ngay khi chương được mở khóa và khóa 90 ngày để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


func _open_payout() -> void:
	var sheet: Dictionary = app.open_sheet("Doanh thu tác giả · khóa 90 ngày", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.tracked("DOANH THU ĐANG KHÓA", 7, UiKit.ACCENT, 2))
	box.add_child(UiKit.label(UiKit.money(_author_locked()), 30, UiKit.INK, true))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	for row_data in [["Khóa", "90 ngày kể từ khi chương mở khóa"], ["Mở khóa", "Tự động khi đủ hạn"], ["Nhận về", "Ví INK khả dụng"], ["Phí", "0 INK"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var row_title := UiKit.label(str(row_data[0]), 10, UiKit.MUTED)
		row_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(row_title)
		var value := UiKit.label(str(row_data[1]), 10, UiKit.INK_2)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(value)
		box.add_child(row)
	var locks := _author_lock_rows()
	if locks.is_empty():
		box.add_child(UiKit.wrap("Chưa có khoản doanh thu nào đang khóa.", 9, UiKit.MUTED))
	else:
		box.add_child(UiKit.vline(1, UiKit.LINE))
		for lock_row in locks:
			var lock: Dictionary = lock_row
			var item := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
			var item_box := VBoxContainer.new()
			item_box.add_theme_constant_override("separation", 2)
			item.add_child(item_box)
			var top := HBoxContainer.new()
			var title := UiKit.label(str(lock.get("story_title", "Tác phẩm")), 10, UiKit.INK)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			top.add_child(title)
			var lock_amount := UiKit.label("+" + UiKit.money(int(round(float(lock.get("amount_ink", 0.0))))) + " INK", 10, UiKit.GOLD)
			lock_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lock_amount.size_flags_horizontal = Control.SIZE_SHRINK_END
			top.add_child(lock_amount)
			item_box.add_child(top)
			var when := Time.get_datetime_dict_from_unix_time(int(lock.get("unlock_at", 0)))
			var chapter := str(lock.get("chapter_label", ""))
			var sub := "Mở khóa %02d/%02d/%04d" % [int(when.get("day", 1)), int(when.get("month", 1)), int(when.get("year", 1970))]
			if not chapter.is_empty():
				sub += " · " + chapter
			item_box.add_child(UiKit.label(sub, 8, UiKit.MUTED))
			box.add_child(item)
	box.add_child(UiKit.wrap("Doanh thu cộng ngay vào ví khi chương gốc được mở khóa và tự mở khóa sau 90 ngày. Rút INK thực hiện tại Ví.", 9, UiKit.MUTED))
	var close := UiKit.button("Đóng", false, 12)
	close.pressed.connect(func() -> void: app._close_sheets())
	_sheet_footer(sheet).add_child(close)


func _open_reconcile() -> void:
	var sheet: Dictionary = app.open_sheet("Đối soát doanh thu", 460.0)
	var box: VBoxContainer = sheet["box"]
	var revenue := _revenue()
	var platform := int(round(float(revenue) / 0.90 * 0.10))
	box.add_child(UiKit.label("Kỳ 01–20/11 · %s" % _author(), 10, UiKit.MUTED))
	for row_data in [["Tổng người đọc trả", UiKit.money(revenue + platform) + " INK", UiKit.INK], ["Nền tảng 10%", "−" + UiKit.money(platform) + " INK", UiKit.WARN_INK], ["Tác giả 90%", "+" + UiKit.money(revenue) + " INK", UiKit.OK], ["Đang khóa 90 ngày", UiKit.money(_author_locked()) + " INK", UiKit.GOLD]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var row_title := UiKit.label(str(row_data[0]), 11, UiKit.MUTED)
		row_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(row_title)
		var row_value := UiKit.label(str(row_data[1]), 12, row_data[2])
		row_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(row_value)
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Mọi giao dịch mở khoá đều có bút toán đối ứng. INK khả dụng được rút về ví trong ứng dụng.", 9, UiKit.MUTED))


func _open_edit(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id)
	var open_case := {}
	for raw in CREATOR_WORKS.report_cases(app.report_center, story_id):
		if typeof(raw) == TYPE_DICTIONARY and ReportCenterTypes.is_confirmed_violation(raw):
			open_case = raw
			break
	var gate: Dictionary = STORY_EDIT_GATE.evaluate(story, escrow, int(Time.get_unix_time_from_system()), open_case)
	if not bool(gate.get("allowed", false)):
		_open_edit_blocked(story, escrow, gate, open_case)
		return
	app.open_edit_story(story_id)


func _open_edit_blocked(story: Dictionary, escrow: Dictionary, gate: Dictionary, open_case: Dictionary = {}) -> void:
	var sheet: Dictionary = app.open_sheet("Không thể sửa truyện", 560.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_theme_constant_override("separation", 9)
	box.add_child(UiKit.tracked("TÁC PHẨM ĐANG KHÓA CHỈNH SỬA", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 14, UiKit.INK, true))
	var reason := str(gate.get("reason", "Không thể sửa truyện lúc này."))
	var warn := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	warn.add_child(UiKit.wrap(reason, 9, UiKit.INK_2))
	box.add_child(warn)
	if str(gate.get("mode", "")) == STORY_EDIT_GATE.MODE_APPEAL:
		box.add_child(UiKit.wrap("Định dạng NOVEL/COMIC và ký quỹ 1.000 INK giữ nguyên; không cần đặt cọc lại.", 8, UiKit.MUTED))
		if not open_case.is_empty():
			var case_id := str(open_case.get("id", ""))
			var stage := str(app.report_center.case_stage(open_case))
			var appeal: Dictionary = app.report_center.appeal_of(open_case)
			if stage == ReportCenterTypes.STAGE_APPEAL and str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
				var appeal_button := UiKit.button("Gửi khiếu nại · cọc 100 INK", true, 9)
				appeal_button.custom_minimum_size = Vector2(0, 40)
				appeal_button.pressed.connect(func() -> void: _open_case_appeal(case_id))
				box.add_child(appeal_button)
			else:
				box.add_child(UiKit.wrap("Hồ sơ đang trong phễu xét duyệt. Chỉ khi có kết quả Cấp 1 mới mở được khiếu nại 100 INK.", 8, UiKit.MUTED))
		elif not escrow.is_empty() and str(escrow.get("status", "")) == AuthorPublishTypes.STATUS_NOTICE:
			var escrow_appeal := UiKit.button("Gửi khiếu nại · cọc 100 INK", true, 9)
			escrow_appeal.custom_minimum_size = Vector2(0, 40)
			escrow_appeal.pressed.connect(func() -> void: _open_escrow_appeal(escrow))
			box.add_child(escrow_appeal)
	var close := UiKit.cream_button("Đã hiểu", 10)
	close.custom_minimum_size = Vector2(0, 38)
	close.pressed.connect(func() -> void: app.close_sheet())
	footer.add_child(close)


func _style_option(option: OptionButton) -> void:
	option.fit_to_longest_item = false
	option.clip_text = true
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.ready.connect(func() -> void:
		if option.selected >= 0 and option.selected < option.item_count:
			option.tooltip_text = option.get_item_text(option.selected)
	)
	option.item_selected.connect(func(index: int) -> void:
		option.tooltip_text = option.get_item_text(index)
	)
	option.add_theme_font_override("font", UiKit.ui_font())
	option.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	option.add_theme_color_override("font_color", UiKit.INK)
	option.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	option.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER, 9, UiKit.LINE_STRONG, 1, Vector4(9, 6, 9, 6)))
	option.add_theme_stylebox_override("pressed", UiKit.box(UiKit.PAPER, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))


## Mở màn Viết chương dùng chung cho NOVEL và COMIC. Giá mở khóa do tác giả
## nhập ngay trên màn đó; không đặt cọc lại và không phát sinh INK.
func _open_write_chapter(story: Dictionary) -> void:
	if not _content_edit_allowed(story):
		return
	app.open_write_chapter(str(story.get("id", "")))


func _content_edit_allowed(story: Dictionary) -> bool:
	var story_id := str(story.get("id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id)
	var open_case := {}
	for raw in CREATOR_WORKS.report_cases(app.report_center, story_id):
		if typeof(raw) == TYPE_DICTIONARY and ReportCenterTypes.is_confirmed_violation(raw):
			open_case = raw
			break
	var gate: Dictionary = STORY_EDIT_GATE.evaluate(story, escrow, int(Time.get_unix_time_from_system()), open_case)
	if bool(gate.get("allowed", false)):
		return true
	_open_edit_blocked(story, escrow, gate, open_case)
	return false


func _form_actions() -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var cancel := UiKit.button("Huỷ", false, 12)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var save := UiKit.button("Lưu", true, 12)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(save)
	return {"row": row, "cancel": cancel, "save": save}


func _sheet_footer(sheet: Dictionary) -> VBoxContainer:
	var footer = sheet.get("footer", null)
	if footer is VBoxContainer and is_instance_valid(footer):
		return footer
	return sheet["box"]


func _field_label(text: String) -> Control:
	return UiKit.label(text, 10, UiKit.MUTED)


func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_color_override("caret_color", UiKit.ACCENT)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 11, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	return input


func _text_area(text: String, height: float, placeholder: String) -> TextEdit:
	var area := TextEdit.new()
	area.text = text
	area.placeholder_text = placeholder
	area.custom_minimum_size = Vector2(0, height)
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_override("font", UiKit.serif_font())
	area.add_theme_font_size_override("font_size", UiKit.readable_font_size(13))
	area.add_theme_color_override("font_color", UiKit.INK)
	area.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	area.add_theme_color_override("caret_color", UiKit.ACCENT)
	area.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	area.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 11, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	return area


func _choice_row(label_text: String, options: Array, current: String, on_pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.label(label_text, 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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


func _story_revenue(story: Dictionary) -> int:
	return int(round(float(int(story.get("reads", 0))) * 9.0))


func _author() -> String:
	return str(app.store.current_author_name())


func _my_stories() -> Array:
	return app.store.stories_by_author(_author())


func _story_title(index: int) -> String:
	var stories := _my_stories()
	if stories.is_empty():
		return "Truyện của bạn"
	var safe_index := clampi(index, 0, stories.size() - 1)
	return str(stories[safe_index].get("title", ""))


func _languages_for(story: Dictionary) -> Array:
	var story_id := str(story.get("id", ""))
	var total := maxi(1, app.store.chapters_of(story_id).size())
	var out: Array = [{"code": "vi", "name": "Tiếng Việt", "translator": "Bản gốc", "progress": 100, "status": "Đang xuất bản"}]
	var hub: Dictionary = AuthorTranslationState.ensure(app.store, _author())
	for translation in hub.get("translations", []):
		if str(translation.get("story_id", "")) != story_id:
			continue
		var code := str(translation.get("target_language", "en"))
		var published := int(translation.get("published_chapters", 0))
		out.append({
			"code": code,
			"name": str(LANG_NAMES.get(code, code)),
			"translator": str(translation.get("pen_name", translation.get("translator", "Dịch giả"))),
			"progress": clampi(int(round(float(published) * 100.0 / float(total))), 0, 100),
			"status": str(translation.get("status", "Đang dịch"))
		})
	return out


func _lang_total() -> int:
	var total := 0
	for story in _my_stories():
		total += _languages_for(story).size()
	return total


func _projects() -> Array:
	var out: Array = []
	var hub: Dictionary = AuthorTranslationState.ensure(app.store, _author())
	for translation in hub.get("translations", []):
		var story_id := str(translation.get("story_id", ""))
		var story: Dictionary = app.store.story_by_id(story_id)
		if story.is_empty():
			continue
		var total := maxi(1, app.store.chapters_of(story_id).size())
		var published := int(translation.get("published_chapters", 0))
		var code := str(translation.get("target_language", "en"))
		out.append({
			"id": str(translation.get("id", "%s_%s" % [story_id, code])),
			"story": story, "code": code,
			"name": str(LANG_NAMES.get(code, code)),
			"translator": str(translation.get("pen_name", translation.get("translator", "Dịch giả"))),
			"progress": clampi(int(round(float(published) * 100.0 / float(total))), 0, 100),
			"status": str(translation.get("status", "Đang dịch")),
			"author_pct": int(translation.get("author_pct", 60)),
			"translator_pct": int(translation.get("translator_pct", 30)),
			"platform_pct": int(translation.get("platform_pct", 10))
		})
	return out


func _split_of(project: Dictionary) -> Array:
	return [int(project.get("author_pct", 60)), int(project.get("translator_pct", 30))]


func _pending_requests() -> int:
	var count := 0
	for candidate in RECRUITMENT.author_candidates(app.store, _author()):
		if str(candidate.get("status", "")) in [RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR, RECRUITMENT_TYPES.SESSION_WAITLISTED]:
			count += 1
	return count


func _ledger_rows() -> Array:
	var out: Array = []
	var author := _author()
	if author.is_empty():
		return out
	for entry in app.store.ledger:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = entry
		var label := str(row.get("label", ""))
		if not label.contains(author):
			continue
		var amount := int(row.get("payout", row.get("amount", 0)))
		out.append({
			"title": label, "story": author, "at": str(row.get("at", "")),
			"gross": amount, "fee": 0, "trans": 0, "net": amount, "tx": ""
		})
	return out


func _build_gate() -> void:
	col.add_child(_author_onboarding_card())
	var escrow := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.42), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	escrow.add_child(box)
	box.add_child(UiKit.tracked("KÝ QUỸ THEO TÁC PHẨM", 7, UiKit.GOLD, 2))
	box.add_child(UiKit.label("1.000 INK · 365 ngày", 17, UiKit.INK, true))
	box.add_child(UiKit.wrap("Mỗi tác phẩm đăng bán được ký quỹ 1.000 INK trong 365 ngày, hoàn lại khi tác phẩm đủ điều kiện.", 9, UiKit.INK_2))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(UiKit.badge("Chương gốc: tác giả 90% · nền tảng 10%", UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("Bản dịch: tác giả chọn tỷ lệ tuyển dịch", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(chips)
	col.add_child(escrow)
	col.add_child(UiKit.wrap("INK là đơn vị duy nhất trong ứng dụng; Pi chỉ dùng ở cổng nạp, quy đổi và rút. Mọi khoản là INK thật, không có INK thưởng ảo.", 8, UiKit.MUTED))


func _role_gate_card() -> Control:
	return _author_onboarding_card()


## Thẻ hướng dẫn thay cho cổng chặn: độc giả vẫn dùng đủ bốn tab Studio.
## Huy hiệu chỉ bật sau khi xuất bản tác phẩm và ký quỹ 1.000 INK / 365 ngày.
func _author_onboarding_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.wrap("Đăng tác phẩm đầu tiên để nhận Huy hiệu Tác giả", 14, UiKit.INK, true)
	head.add_child(title)
	head.add_child(UiKit.badge("SÁNG TÁC ĐANG MỞ", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)
	var wallet: WalletState = app.wallet_state
	var available := float(wallet.available_leaf) if wallet != null else 0.0
	var requirement := "Ví khả dụng %s INK · cần đủ %s INK cho lần đăng đầu tiên, hoàn đủ sau 365 ngày nếu không vi phạm." % [UiKit.token(available), UiKit.token(1000.0)]
	box.add_child(UiKit.wrap("Vai hiện tại là %s. Sáng tác, tác phẩm, dịch thuật và cộng đồng đều dùng được ngay. %s" % [app.store.role_name(), requirement], 9, UiKit.INK_2))
	var btn := UiKit.button("Đăng tác phẩm đầu tiên", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void: app.show_publish_story())
	box.add_child(btn)
	return card


func _money_line(label_text: String, value: String, tone: Color, strong: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := UiKit.wrap(label_text, 9 if not strong else 10, UiKit.INK_2)
	row.add_child(label)
	row.add_child(UiKit.label(value, 11 if strong else 10, tone, strong))
	return row


class Donut:
	extends Control

	var segments: Array = []

	func setup(p_segments: Array) -> Donut:
		segments = p_segments
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 6.0
		draw_arc(center, radius, 0.0, TAU, 80, UiKit.PAPER_DEEP, 10.0, true)
		var total := 0.0
		for seg in segments:
			total += float(seg.get("pct", 0.0))
		if total <= 0.0:
			return
		var start := -PI / 2.0
		var gap := 0.07
		for seg in segments:
			var sweep := TAU * float(seg.get("pct", 0.0)) / total
			var color: Color = seg.get("color", UiKit.ACCENT)
			draw_arc(center, radius, start + gap * 0.5, start + sweep - gap * 0.5, 64, color, 10.0, true)
			start += sweep


class SplitBar:
	extends Control

	var segments: Array = []

	func setup(p_segments: Array) -> SplitBar:
		segments = p_segments
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()
		return self

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if size.y <= 0.0:
			return
		var radius := int(maxf(2.0, size.y / 2.0))
		draw_style_box(UiKit.box(UiKit.PAPER_DEEP, radius, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)), Rect2(Vector2.ZERO, size))
		var total := 0.0
		for seg in segments:
			total += float(seg.get("weight", 0.0))
		if total <= 0.0:
			return
		var gap := 2.0
		var x := 0.0
		for seg in segments:
			var frac := float(seg.get("weight", 0.0)) / total
			var w := maxf(4.0, (size.x - gap * float(segments.size() - 1)) * frac)
			if x + w > size.x:
				w = size.x - x
			if w <= 0.0:
				break
			var color: Color = seg.get("color", UiKit.ACCENT)
			draw_style_box(UiKit.box(color, radius, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)), Rect2(Vector2(x, 0), Vector2(w, size.y)))
			x += w + gap


class PollOption:
	extends Control

	var ratio := 0.0
	var selected := false

	func setup(p_ratio: float, p_selected: bool) -> PollOption:
		ratio = p_ratio
		selected = p_selected
		return self

	func _draw() -> void:
		var radius := int(maxf(4.0, minf(size.y / 2.0, 10.0)))
		var bg := UiKit.ACCENT_SOFT if selected else UiKit.PAPER
		draw_style_box(UiKit.box(bg, radius, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)), Rect2(Vector2.ZERO, size))
		if ratio > 0.0:
			var w := maxf(6.0, size.x * clampf(ratio, 0.0, 1.0))
			var fill := Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.16 if selected else 0.10)
			draw_style_box(UiKit.box(fill, radius, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)), Rect2(Vector2.ZERO, Vector2(w, size.y)))
		if selected:
			draw_style_box(UiKit.box(Color(0, 0, 0, 0), radius, UiKit.ACCENT, 1, Vector4(0, 0, 0, 0)), Rect2(Vector2.ZERO, size))
		else:
			draw_style_box(UiKit.box(Color(0, 0, 0, 0), radius, UiKit.LINE, 1, Vector4(0, 0, 0, 0)), Rect2(Vector2.ZERO, size))
