class_name MStudioView
extends Control

const CHART := [140000, 220000, 180000, 320000, 260000, 410000, 380000]
const DAYS := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
const WALLET_ADDRESS := "0x7a3F8bE2c1D94aF0b3C5d7E19F2B6c84A0d1E3F7"
const OVERVIEW_STATE := preload("res://scripts/author_overview_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const RECRUITMENT_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const AUTHOR_STORIES := preload("res://scripts/author_stories_state.gd")
const AUTHOR_STORIES_DATA := preload("res://scripts/author_stories_data.gd")
const COMMUNITY_STATE := preload("res://scripts/author_community_state.gd")
const PUBLISH_ENGINE := preload("res://scripts/publish_story_engine.gd")

const SEGMENTS := [
	{"key": "dashboard", "label": "Tổng quan", "index": "01 — SỨC KHỎE KÊNH"},
	{"key": "works", "label": "Tác phẩm", "index": "02 — TÁC PHẨM & CHƯƠNG"},
	{"key": "localization", "label": "Dịch thuật", "index": "03 — TRUNG TÂM DỊCH THUẬT"},
	{"key": "community", "label": "Cộng đồng", "index": "04 — CỘNG ĐỒNG & BẢN QUYỀN"}
]

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
const LANG_ORDER := ["en", "ja", "ko", "es", "fr", "th", "zh"]
const LANG_TONES := {
	"vi": Color("#a6382a"), "en": Color("#263830"), "ja": Color("#9a6c24"), "ko": Color("#3f5a6a"),
	"es": Color("#8a4b5e"), "fr": Color("#3d5570"), "th": Color("#8a6a2a"), "zh": Color("#8a3a3a")
}

static var _seeded := false
static var lang_versions := {}
static var project_splits := {}
static var translator_requests: Array = []
static var votes := {}
static var extra_polls: Array = []
static var stamps := {}
static var chart_range := "7d"
static var works_filter := "all"
static var works_search := ""
static var loc_filter := "pending"

var app: Control
var col: VBoxContainer


func build(p_app: Control) -> void:
	app = p_app
	AUTHOR_STORIES.ensure_demo(app.store, _author())
	var translation_hub: Dictionary = AuthorTranslationState.ensure(app.store, _author())
	COMMUNITY_STATE.ensure_demo(app.store, _author(), _my_stories(), translation_hub.get("glossary_terms", []))
	_ensure_stamps()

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
		"community":
			_build_community()
		_:
			_build_dashboard()
	app.set_sim_groups(self, _sim_groups())


func _sim_groups() -> Array:
	var groups: Array = [
		{
			"title": "Ký quỹ & khiếu nại",
			"tag": "90 ngày",
			"note": "Kiểm tra đăng truyện trừ 1.000 INK, tua 90 ngày hoàn cọc, và luồng khiếu nại 100 INK khi tố cáo đạt ≥90% đồng thuận.",
			"items": [
				{"label": "Mở mô phỏng ký quỹ", "run": func() -> void: _open_author_simulator("")}
			]
		},
	]
	var session_items: Array = []
	for entry in RECRUITMENT.author_candidates(app.store, _author()):
		var candidate: Dictionary = entry
		if str(candidate.get("status", "")) != RECRUITMENT_TYPES.SESSION_REVIEWING:
			continue
		var label_text := "Chốt phiên · %s" % str(candidate.get("pen_name", "Ứng viên"))
		session_items.append({"label": label_text, "run": Callable(self, "_sim_close_candidate").bind(str(candidate.get("session_id", "")))})
	if not session_items.is_empty():
		groups.append({
			"title": "Phiên tuyển dịch 72 giờ",
			"tag": "%d phiên" % session_items.size(),
			"note": "Chốt phiên mù để xem điểm và chọn dịch giả; cọc 200 INK của ứng viên nằm trong ESCROW, nhận xét vẫn ẩn danh.",
			"items": session_items
		})
	var waitlist_items: Array = []
	for entry in RECRUITMENT.author_candidates(app.store, _author()):
		var waitlist_candidate: Dictionary = entry
		if str(waitlist_candidate.get("status", "")) != RECRUITMENT_TYPES.SESSION_WAITLISTED:
			continue
		waitlist_items.append({
			"label": "Chọn từ hàng chờ · %s" % str(waitlist_candidate.get("pen_name", "Ứng viên")),
			"run": Callable(self, "_sim_select_waitlist").bind(str(waitlist_candidate.get("id", "")))
		})
	waitlist_items.append({"label": "Tua hết 30 ngày · hoàn 200 INK", "run": func() -> void: _sim_expire_waitlist()})
	var sim_gaps: Array = RECRUITMENT.queue_gaps(app.store, _author())
	if not sim_gaps.is_empty():
		var sim_gap: Dictionary = sim_gaps[0]
		var sim_story_id := str(sim_gap.get("story_id", ""))
		var sim_language := str(sim_gap.get("language", ""))
		waitlist_items.append({"label": "Hàng chờ hết · mở form tuyển mới", "run": func() -> void: _open_new_recruitment(sim_story_id, sim_language)})
	groups.append({
		"title": "Hàng chờ dịch giả 30 ngày",
		"tag": "%d mục" % waitlist_items.size(),
		"note": "Chọn 1 dịch giả cho mỗi cặp tác phẩm + ngôn ngữ và giữ nguyên điểm đánh giá; hết hạn tự hoàn đủ 200 INK.",
		"items": waitlist_items
	})
	return groups


func _sim_close_candidate(session_id: String) -> void:
	var result: Dictionary = RECRUITMENT.simulate_end(app.store, app.wallet_state, session_id)
	app.toast(str(result.get("message", "Không thể chốt phiên.")))
	app.show_studio()


func _sim_select_waitlist(application_id: String) -> void:
	var result: Dictionary = RECRUITMENT.select_waitlisted(app.store, _author(), application_id, app.wallet_state, "")
	app.toast(str(result.get("message", "Không thể chọn dịch giả từ hàng chờ.")))
	app.show_studio()


func _sim_expire_waitlist() -> void:
	var touched := RECRUITMENT.expire_waitlists_now(app.store)
	var expired: Array = RECRUITMENT.process_waitlist(app.store, app.wallet_state)
	if touched <= 0:
		app.toast("Không có hồ sơ nào trong hàng chờ để tua hạn.")
	else:
		var refunded := 0
		for item in expired:
			if bool((item as Dictionary).get("refunded", false)):
				refunded += 1
		if refunded == expired.size():
			app.toast("Đã tua 30 ngày · %d hồ sơ rời hàng chờ và được hoàn đủ 200 INK." % expired.size())
		else:
			app.toast("Đã tua 30 ngày · %d hồ sơ rời hàng chờ · %d hồ sơ được hoàn đủ 200 INK (hồ sơ mẫu không giữ cọc thật trong ví)." % [expired.size(), refunded])
	app.show_studio()


func _studio_head() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 9)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", -2)
	text.add_child(UiKit.tracked("CREATOR STUDIO", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Sáng tác", 27, UiKit.INK, true))
	top.add_child(text)
	if app.store.author_status() == "revoked":
		top.add_child(UiKit.badge("ĐÃ THU HỒI", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	elif app.store.author_badge_active():
		top.add_child(MobileUi.role_badge("author", 7))
	else:
		top.add_child(UiKit.badge("CHƯA KÝ QUỸ", UiKit.WARN_INK, UiKit.WARN_BG))
	stack.add_child(top)

	if not app.store.author_badge_active():
		var copy := "Sáng tác luôn mở cho mọi tài khoản. Đăng tác phẩm đầu tiên kèm ký quỹ 1.000 INK / 90 ngày để tự động nhận Huy hiệu Tác giả."
		if app.store.author_status() == "revoked":
			copy = "Huy hiệu Tác giả đã bị thu hồi, nhưng toàn bộ Studio vẫn mở. Quyền đăng bán cần được xem xét lại."
		elif not app.store.role_allows("create"):
			copy = "Sáng tác đang mở cho mọi tài khoản. Hãy đăng tác phẩm đầu tiên để nhận Huy hiệu Tác giả."
		var note := UiKit.wrap(copy, 9, UiKit.MUTED)
		stack.add_child(note)
		return stack

	var profile: Dictionary = app.store.author_profile(_author())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)

	var chip := UiKit.panel(UiKit.PAPER_2, 999, UiKit.LINE, 1, Vector4(6, 4, 9, 4))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 7)
	chip.add_child(inner)
	inner.add_child(MobileUi.avatar(_author(), _author_tone(), 22, 10))
	inner.add_child(UiKit.label(_author(), 10, UiKit.INK))
	inner.add_child(UiKit.label("▾", 8, UiKit.MUTED))
	MobileUi.ignore_mouse(chip)
	MobileUi.press(chip, _open_author)
	row.add_child(chip)

	var meta := UiKit.label("%d truyện · %s người theo dõi · %d bản dịch" % [
		_my_stories().size(), MobileUi.followers(int(profile.get("followers", 0))), _lang_total()
	], 8, UiKit.MUTED)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(meta)
	stack.add_child(row)
	return stack


func _tabs() -> Control:
	var shell := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(3, 3, 3, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	for seg in SEGMENTS:
		var key := str(seg.get("key", ""))
		var active: bool = str(app.studio_section) == key
		var chip := Button.new()
		chip.text = str(seg.get("label", ""))
		chip.focus_mode = Control.FOCUS_NONE
		chip.clip_text = true
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 34)
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", 9)
		chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else Color(0, 0, 0, 0), 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 11))
		chip.add_theme_color_override("font_color", Color("#fff8f2") if active else UiKit.INK_2)
		chip.add_theme_color_override("font_hover_color", Color("#fff8f2") if active else UiKit.INK)
		chip.add_theme_color_override("font_pressed_color", Color("#fff8f2"))
		chip.add_theme_constant_override("outline_size", 0)
		var target := key
		chip.pressed.connect(func() -> void: _go(target))
		row.add_child(chip)
		var alert := _alert_count(key)
		if alert > 0:
			chip.text = str(seg.get("label", "")) + " " + str(alert)
	return shell


func _go(key: String) -> void:
	if str(app.studio_section) == key:
		return
	app.studio_section = key
	app.show_studio()


func _alert_count(key: String) -> int:
	match key:
		"localization":
			return _pending_requests()
		"community":
			return _unread_comments()
		"finance":
			return 1
	return 0


func _author_tone() -> Color:
	var profile: Dictionary = app.store.author_profile(_author())
	return Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT)


func _stats() -> Dictionary:
	return app.store.creator_stats(_author())


func _revenue() -> int:
	return int(_stats().get("revenue", 0))


func _holding() -> int:
	return int(_stats().get("holding", 0))


func _pending_amount() -> int:
	return 0


func _paid_amount() -> int:
	return maxi(0, _revenue() - _holding() - _pending_amount())


func _series() -> Array:
	if chart_range == "7d":
		return CHART.duplicate()
	var out: Array = []
	for i in 30:
		var t := float(i) / 29.0 * float(CHART.size() - 1)
		var a := mini(int(floor(t)), CHART.size() - 1)
		var b := mini(a + 1, CHART.size() - 1)
		var base := lerpf(float(CHART[a]), float(CHART[b]), t - float(a))
		var wobble := 0.84 + 0.17 * sin(float(i) * 1.9) + 0.06 * cos(float(i) * 0.65)
		out.append(int(round(base * wobble)))
	return out


func _chart_total() -> int:
	var total := 0
	for value in _series():
		total += int(value)
	return total


func _section_head(title: String, meta_text: String = "", action: String = "", callback: Callable = Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title, 21, UiKit.INK, true))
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
	row.add_child(UiKit.label(title, 15, UiKit.INK, true))
	if badge >= 0:
		row.add_child(_count_chip(badge))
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


func _build_dashboard() -> void:
	if not app.store.author_badge_active():
		col.add_child(_author_onboarding_card())
	col.add_child(_escrow_overview_card())
	col.add_child(_revenue_stats_card())
	col.add_child(_comic_hub_card())
	col.add_child(_action_queue_section())
	col.add_child(_stories_and_translations_summary())
	col.add_child(_community_pulse_card())
	col.add_child(_reward_card())


func _comic_hub_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("TRUYỆN TRANH", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("1080 PX · 10 ẢNH", 7, UiKit.MUTED))
	box.add_child(head)
	box.add_child(UiKit.label("Phân hệ Truyện tranh", 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Ảnh chuẩn 1080px · bài test 10 ảnh · ký quỹ 1.000 INK / 90 ngày. Chọn Tự sáng tác hoặc khai báo nguồn Web2 minh bạch.", 8, UiKit.INK_2))
	var open := UiKit.ghost_button("Mở phân hệ truyện tranh ›", 9)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	open.pressed.connect(func() -> void: app.show_comic_studio("upload"))
	box.add_child(open)
	return card

func _revenue_stats_card() -> Control:
	var summary: Dictionary = OVERVIEW_STATE.revenue(app.store, _author(), chart_range)
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.26), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	var title := UiKit.tracked("DOANH THU MỞ KHÓA · TÍCH LŨY INK", 7, UiKit.GOLD_BRIGHT, 1)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge(str(summary.get("trend", "")), UiKit.PINE, UiKit.OK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.label("%s INK" % UiKit.token(float(summary.get("total_leaf", 0.0))), 27, UiKit.CREAM, true))
	box.add_child(UiKit.label("Doanh thu ghi nhận bằng INK · nền tảng 10%", 8, Color(0.96, 0.92, 0.85, 0.65)))
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.14)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	box.add_child(_revenue_source_row("Bản gốc · lượt mở khóa", float(summary.get("original_leaf", 0.0)), UiKit.GOLD_BRIGHT))
	box.add_child(_revenue_source_row("Chia doanh thu bản dịch", float(summary.get("translation_leaf", 0.0)), Color("#a8d6bd")))
	return card


func _revenue_source_row(label_text: String, amount: float, tone: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.dot(tone, 6))
	var label := UiKit.label(label_text, 9, Color(0.96, 0.92, 0.85, 0.72))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(UiKit.label("%s INK" % UiKit.token(amount), 9, UiKit.CREAM, true))
	return row


func _action_queue_section() -> Control:
	RECRUITMENT.ensure(app.store, _author())
	var waiting: Array = []
	for candidate in RECRUITMENT.author_candidates(app.store, _author()):
		var queue_status := str(candidate.get("status", ""))
		if queue_status == RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR or queue_status == RECRUITMENT_TYPES.SESSION_WAITLISTED:
			waiting.append(candidate)
	var gaps: Array = RECRUITMENT.queue_gaps(app.store, _author())
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var meta := "%d ứng viên chờ quyết định · %d cặp tác phẩm + ngôn ngữ đã hết hàng chờ" % [waiting.size(), gaps.size()]
	box.add_child(_section_head("Chờ bạn quyết định", meta, "Dịch thuật ›", func() -> void: _go("localization")))
	if waiting.is_empty():
		box.add_child(UiKit.wrap("Không còn ứng viên để chọn. Hồ sơ chỉ xuất hiện sau khi hội đồng bản địa chốt phiên đánh giá và còn trong hạn 30 ngày.", 9, UiKit.MUTED))
	else:
		for index in mini(waiting.size(), 3):
			if index > 0:
				box.add_child(UiKit.vline(1, UiKit.LINE))
			box.add_child(_candidate_queue_row(waiting[index]))
	if not gaps.is_empty():
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.badge("HÀNG CHỜ ĐÃ HẾT", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới.", 10, UiKit.INK, true))
		for index in mini(gaps.size(), 3):
			var gap: Dictionary = gaps[index]
			var gap_row := HBoxContainer.new()
			gap_row.add_theme_constant_override("separation", 8)
			var gap_label := UiKit.label("%s · %s" % [str(gap.get("story_title", "Tác phẩm")), str(gap.get("language_name", ""))], 9, UiKit.INK, true)
			gap_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gap_row.add_child(gap_label)
			var gap_story_id := str(gap.get("story_id", ""))
			var gap_language := str(gap.get("language", ""))
			var gap_open := UiKit.button("Đăng tin tuyển mới", true, 8)
			gap_open.pressed.connect(func() -> void: _open_new_recruitment(gap_story_id, gap_language))
			gap_row.add_child(gap_open)
			box.add_child(gap_row)
	return card


func _open_new_recruitment(story_id: String, language: String = "") -> void:
	var hub := AuthorTranslationHub.new()
	hub.app = app
	hub.store = app.store
	hub.author = _author()
	hub.open_job_form(story_id, language)


func _candidate_queue_row(candidate: Dictionary) -> Control:
	var report: Dictionary = candidate.get("report", {})
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var head := HBoxContainer.new()
	var title := UiKit.label(str(candidate.get("pen_name", "Ứng viên")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge(RECRUITMENT_TYPES.language_name(str(candidate.get("target_language", "en"))), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	row.add_child(head)
	var from_waitlist := str(candidate.get("status", "")) == RECRUITMENT_TYPES.SESSION_WAITLISTED
	var meta_text := "%s · Median %.2f/5 · N=%d · K=%d · Quỹ %s INK" % [
		str(candidate.get("story_title", "Tác phẩm")),
		float(report.get("median_score", 0.0)),
		int(report.get("n_reviews", 0)),
		int(report.get("k_valid", 0)),
		UiKit.token(float(report.get("pool_leaf", 0.0)))
	]
	if from_waitlist:
		meta_text = "%s · trong hàng chờ · còn %d ngày" % [meta_text, int(candidate.get("waitlist_days_left", 30))]
	row.add_child(UiKit.wrap(meta_text, 8, UiKit.MUTED))
	var note_text := "Mỗi ngôn ngữ chỉ nhận 1 dịch giả. Ứng viên được nhận chốt đúng một lần 200 INK cọc đang giữ trong ESCROW; không trừ thêm ví tác giả."
	if from_waitlist:
		note_text = "Kết quả đánh giá trước đó được giữ nguyên. Chọn từ hàng chờ chốt đúng một lần 200 INK cọc đã nằm trong ESCROW; hồ sơ còn lại tự hết hạn sau 30 ngày và được hoàn đủ."
	row.add_child(UiKit.wrap(note_text, 8, UiKit.MUTED))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var application_id := str(candidate.get("id", ""))
	var detail := UiKit.ghost_button("Xem báo cáo", 8)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.pressed.connect(func() -> void: _open_overview_candidate_detail(application_id))
	actions.add_child(detail)
	var preview: Dictionary = RECRUITMENT.waitlist_selection_preview(app.store, _author(), application_id, app.wallet_state)
	var can_select := bool(preview.get("ok", false))
	var accept := UiKit.button("Chọn từ hàng chờ" if from_waitlist else "Chấp nhận", can_select, 8)
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accept.disabled = not can_select
	accept.pressed.connect(func() -> void: _decide_overview_candidate(application_id, true))
	actions.add_child(accept)
	var reject := UiKit.ghost_button("Từ chối", 8)
	reject.pressed.connect(func() -> void: _decide_overview_candidate(application_id, false))
	actions.add_child(reject)
	row.add_child(actions)
	if not can_select:
		row.add_child(UiKit.wrap(str(preview.get("message", "")), 8, UiKit.WARN_INK))
	return row


func _open_overview_candidate_detail(application_id: String) -> void:
	var hub := AuthorTranslationHub.new()
	hub.app = app
	hub.store = app.store
	hub.author = _author()
	hub._open_candidate_detail(application_id)


func _decide_overview_candidate(application_id: String, accept: bool) -> void:
	var from_waitlist := false
	for item in RECRUITMENT.author_candidates(app.store, _author()):
		if str(item.get("id", "")) == application_id:
			from_waitlist = str(item.get("status", "")) == RECRUITMENT_TYPES.SESSION_WAITLISTED
			break
	if accept and from_waitlist:
		_open_waitlist_accept_sheet(application_id)
		return
	if accept:
		var preview: Dictionary = RECRUITMENT.accept_preview(app.store, _author(), application_id)
		if not bool(preview.get("ok", false)):
			app.toast(str(preview.get("message", "Không thể chấp nhận hồ sơ này.")))
			return
		var consequences: Dictionary = preview.get("consequences", {})
		var sheet: Dictionary = app.open_sheet(str(consequences.get("title", "Chấp nhận dịch giả?")), 650.0)
		var body: VBoxContainer = sheet["box"]
		var footer: VBoxContainer = sheet["footer"]
		body.add_child(UiKit.label(str(consequences.get("story", "Tác phẩm")), 12, UiKit.INK, true))
		body.add_child(UiKit.wrap("Hãy đọc kỹ các hệ quả không thể hoàn tác dưới đây.", 9, UiKit.MUTED))
		var warning := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
		var warning_box := VBoxContainer.new()
		warning_box.add_theme_constant_override("separation", 5)
		warning.add_child(warning_box)
		for line in consequences.get("lines", []):
			warning_box.add_child(UiKit.wrap("• %s" % str(line), 9, UiKit.INK_2))
		body.add_child(warning)
		var confirm := UiKit.button("Xác nhận · chốt cọc 200 INK đã giữ", true, 9)
		confirm.pressed.connect(func() -> void:
			app._close_sheets()
			_accept_overview_candidate(application_id)
		)
		footer.add_child(confirm)
		var cancel := UiKit.ghost_button("Quay lại kiểm tra", 9)
		cancel.pressed.connect(func() -> void: app._close_sheets())
		footer.add_child(cancel)
		return
	var sheet: Dictionary = app.open_sheet("Từ chối ứng viên", 390.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.wrap("Ghi lý do ngắn để lưu cùng báo cáo phiên đánh giá.", 9, UiKit.MUTED))
	var reason := TextEdit.new()
	reason.custom_minimum_size = Vector2(0, 84)
	reason.placeholder_text = "Lý do từ chối (ít nhất 8 ký tự)…"
	reason.add_theme_font_override("font", UiKit.ui_font())
	reason.add_theme_font_size_override("font_size", 10)
	body.add_child(reason)
	var confirm := UiKit.button("Xác nhận từ chối", false, 9)
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = RECRUITMENT.author_decision(app.store, _author(), application_id, false, reason.text, app.wallet_state)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể cập nhật hồ sơ.")))
			return
		app._close_sheets()
		app.show_studio()
		app.toast("Đã từ chối hồ sơ ứng tuyển.")
	)
	footer.add_child(confirm)


func _open_waitlist_accept_sheet(application_id: String) -> void:
	var preview: Dictionary = RECRUITMENT.waitlist_selection_preview(app.store, _author(), application_id, app.wallet_state)
	if not bool(preview.get("ok", false)):
		app.toast(str(preview.get("message", "Không thể chọn hồ sơ này từ hàng chờ.")))
		return
	var candidate: Dictionary = preview.get("candidate", {})
	var report: Dictionary = preview.get("preserved_report", {})
	var sheet: Dictionary = app.open_sheet("Chọn dịch giả từ hàng chờ", 640.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label(str(candidate.get("story_title", "Tác phẩm")), 13, UiKit.INK, true))
	body.add_child(UiKit.label("%s · %s → %s · còn %d ngày trong hàng chờ" % [str(candidate.get("pen_name", "Ứng viên")), RECRUITMENT_TYPES.language_name(str(candidate.get("source_language", "vi"))), str(preview.get("language_name", "")), int(candidate.get("waitlist_days_left", 30))], 8, UiKit.MUTED))
	var warning := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var warning_box := VBoxContainer.new()
	warning_box.add_theme_constant_override("separation", 5)
	warning.add_child(warning_box)
	warning_box.add_child(UiKit.wrap("Kết quả đánh giá dưới đây được giữ nguyên từ đợt tuyển trước và không bị ghi đè.", 9, UiKit.INK, true))
	warning_box.add_child(UiKit.wrap("Cọc 200 INK của ứng viên đã nằm trong ESCROW từ lúc nộp bài. Khi bạn chọn, khoản cọc được chốt trừ đúng một lần — không trừ thêm ví tác giả và không phát thêm INK. Mỗi ngôn ngữ chỉ nhận 1 dịch giả.", 9, UiKit.INK_2))
	body.add_child(warning)
	var report_card := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var report_box := VBoxContainer.new()
	report_box.add_theme_constant_override("separation", 4)
	report_card.add_child(report_box)
	report_box.add_child(UiKit.label("Median %.2f / 5 · %d/%d lượt đạt chuẩn · %d lượt hoàn chỉnh" % [float(report.get("median_score", 0.0)), int(report.get("k_valid", 0)), int(report.get("n_reviews", 0)), int(report.get("n_reviews", 0))], 9, UiKit.INK, true))
	for feedback in report.get("comments", []):
		report_box.add_child(UiKit.wrap("“%s” · %.1f/5" % [str(feedback.get("text", "")), float(feedback.get("score", 0.0))], 8, UiKit.MUTED))
	body.add_child(report_card)
	var confirm := UiKit.button("Chọn từ hàng chờ · chốt 200 INK", true, 9)
	confirm.pressed.connect(func() -> void:
		app._close_sheets()
		_accept_overview_candidate(application_id)
	)
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Quay lại kiểm tra", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _accept_overview_candidate(application_id: String) -> void:
	var from_waitlist := false
	for item in RECRUITMENT.author_candidates(app.store, _author()):
		if str(item.get("id", "")) == application_id:
			from_waitlist = str(item.get("status", "")) == RECRUITMENT_TYPES.SESSION_WAITLISTED
			break
	var result: Dictionary = {}
	if from_waitlist:
		result = RECRUITMENT.select_waitlisted(app.store, _author(), application_id, app.wallet_state, "Chọn từ hàng chờ 30 ngày tại Tổng quan tác giả.")
	else:
		result = RECRUITMENT.author_decision(app.store, _author(), application_id, true, "Được chấp nhận từ Tổng quan tác giả.", app.wallet_state)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể cập nhật hồ sơ.")))
		return
	app.show_studio()
	app.toast(str(result.get("message", "Đã chốt dịch giả · cọc 200 INK đã giữ trong ESCROW.")))


func _stories_and_translations_summary() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(_section_head("Tác phẩm & bản dịch", "%d tác phẩm · tiến độ các phiên bản đang chạy" % _my_stories().size(), "Xem tất cả ›", func() -> void: _go("works")))
	var stories := _my_stories()
	for index in mini(stories.size(), 3):
		if index > 0:
			box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(_overview_story_row(stories[index]))
	var hub: Dictionary = AuthorTranslationState.ensure(app.store, _author())
	var translations: Array = hub.get("translations", [])
	box.add_child(_sub_head("Tiến độ dịch thuật", "Quản lý ›", func() -> void: _go("localization")))
	if translations.is_empty():
		box.add_child(UiKit.wrap("Chưa có bản dịch được duyệt. Xem ứng viên và tin tuyển trong phân hệ Dịch thuật.", 8, UiKit.MUTED))
	else:
		for index in mini(translations.size(), 3):
			if index > 0:
				box.add_child(UiKit.vline(1, UiKit.LINE))
			box.add_child(_overview_translation_row(translations[index]))
	return card


func _overview_story_row(story: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(story.get("title", "Tác phẩm")), 9, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(title)
	var overview_story_id := str(story.get("id", ""))
	text.add_child(UiKit.label("%d chương · %s lượt đọc · %s · ◈ %s INK đã stake" % [
		app.store.chapters_of(overview_story_id).size(),
		MobileUi.compact(AUTHOR_STORIES_DATA.story_read_count(app.store, story)),
		"Hoàn thành" if str(story.get("status", "")) == "Hoàn thành" else "Đang phát hành",
		UiKit.token(MobileUi.stake_ink(app, overview_story_id))
	], 7, UiKit.MUTED))
	row.add_child(text)
	var publish := UiKit.ghost_button("Đăng chương", 8)
	publish.pressed.connect(func() -> void: _open_publish(story))
	row.add_child(publish)
	return row


func _overview_translation_row(translation: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_lang_chip(str(translation.get("target_language", "en")), 30))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label("%s · %s" % [str(translation.get("story_title", "Tác phẩm")), str(translation.get("pen_name", "Dịch giả"))], 8, UiKit.INK, true))
	var chapters := int(translation.get("published_chapters", 0))
	var total := maxi(chapters, app.store.chapters_of(str(translation.get("story_id", ""))).size())
	text.add_child(UiKit.label("%d/%d chương · %s" % [chapters, total, str(translation.get("status", "Đang dịch"))], 7, UiKit.MUTED))
	row.add_child(text)
	row.add_child(UiKit.label("%d%%" % int(round(float(translation.get("first_pass_rate", 0.0)) * 100.0)), 8, UiKit.OK, true))
	return row


func _community_pulse_card() -> Control:
	var comments := _comments()
	var profile: Dictionary = app.store.author_profile(_author())
	var card := UiKit.panel(UiKit.PAPER_2, 17, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.2), 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(_section_head("Nhịp cộng đồng", "%s người theo dõi · %d thảo luận gần đây" % [MobileUi.followers(int(profile.get("followers", 0))), comments.size()], "Mở cộng đồng ›", func() -> void: _go("community")))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	stats.add_child(_community_metric("+%d" % int(profile.get("new_followers", 0)), "theo dõi mới · 7 ngày", UiKit.OK))
	stats.add_child(_community_metric(str(_unread_comments()), "bình luận chờ trả lời", UiKit.ACCENT))
	box.add_child(stats)
	for index in mini(comments.size(), 2):
		var item: Dictionary = comments[index]
		var quote := UiKit.label("“%s”" % str(item.get("text", "")), 8, UiKit.INK_2)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.max_lines_visible = 2
		box.add_child(quote)
		box.add_child(UiKit.label("%s · %s · %d thích" % [str(item.get("name", "Độc giả")), str(item.get("time", "mới đây")), int(item.get("likes", 0))], 7, UiKit.MUTED))
	return card


func _community_metric(value: String, caption: String, tone: Color) -> Control:
	var item := UiKit.panel(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(8, 7, 8, 7))
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	stack.add_child(UiKit.label(value, 13, tone, true))
	var label := UiKit.label(caption, 7, UiKit.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	item.add_child(stack)
	return item


func _health_hero() -> Control:
	var card := UiKit.panel(UiKit.PINE, 22, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.26), 1, Vector4(16, 14, 16, 14))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.34))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("DOANH THU ĐÃ CHỐT · 30 NGÀY", 7, UiKit.GOLD_BRIGHT, 2))
	var tfill := Control.new()
	tfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tfill)
	top.add_child(UiKit.badge("↑ 18%", UiKit.PINE, UiKit.OK_SOFT))
	box.add_child(top)

	box.add_child(UiKit.label(UiKit.money(_revenue()), 31, UiKit.CREAM, true))

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 18)
	meta.add_child(_hero_meta("KHẢ DỤNG", UiKit.money(_holding()), UiKit.CREAM))
	meta.add_child(_hero_meta("CHỜ CHỐT", UiKit.money(_pending_amount()), UiKit.GOLD_BRIGHT))
	var mfill := Control.new()
	mfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mfill)
	meta.add_child(_hero_meta("KỲ TỚI", "01/12", Color(0.97, 0.93, 0.86, 0.66)))
	box.add_child(meta)

	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.13)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)

	var chart_head := HBoxContainer.new()
	chart_head.add_theme_constant_override("separation", 8)
	chart_head.add_child(UiKit.tracked("DÒNG TIỀN", 7, Color(0.97, 0.93, 0.86, 0.45), 2))
	var chead := Control.new()
	chead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_head.add_child(chead)
	chart_head.add_child(UiKit.label(MobileUi.short_money(_chart_total()) + " INK", 9, UiKit.GOLD_BRIGHT))
	chart_head.add_child(_range_toggle())
	box.add_child(chart_head)

	var chart := TrendChart.new()
	chart.custom_minimum_size = Vector2(0, 74)
	chart.setup(_series(), UiKit.GOLD_BRIGHT)
	box.add_child(chart)
	box.add_child(_chart_labels())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var payout := UiKit.cream_button("Giải ngân", 11)
	payout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	payout.custom_minimum_size = Vector2(0, 38)
	payout.pressed.connect(_open_payout)
	actions.add_child(payout)
	var reconcile := UiKit.ghost_light("Đối soát", 11)
	reconcile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reconcile.custom_minimum_size = Vector2(0, 38)
	reconcile.pressed.connect(_open_reconcile)
	actions.add_child(reconcile)
	box.add_child(actions)
	return card


func _hero_meta(label_text: String, value: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.tracked(label_text, 7, Color(0.97, 0.93, 0.86, 0.42), 1))
	box.add_child(UiKit.label(value, 10, color))
	return box


func _range_toggle() -> Control:
	var shell := UiKit.panel(Color(1, 1, 1, 0.08), 999, Color(1, 1, 1, 0.12), 1, Vector4(2, 2, 2, 2))
	shell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	for item in [["7d", "7N"], ["30d", "30 ngày"]]:
		var key := str(item[0])
		var active: bool = chart_range == key
		var button := Button.new()
		button.text = str(item[1])
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 20)
		button.add_theme_font_override("font", UiKit.ui_font())
		button.add_theme_font_size_override("font_size", 7)
		button.add_theme_stylebox_override("normal", UiKit.box(UiKit.CREAM if active else Color(0, 0, 0, 0), 999, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3)))
		button.add_theme_stylebox_override("hover", UiKit.box(UiKit.CREAM if active else Color(1, 1, 1, 0.12), 999, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3)))
		button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.CREAM, 999, Color(0, 0, 0, 0), 0, Vector4(7, 3, 7, 3)))
		button.add_theme_color_override("font_color", UiKit.PINE if active else Color(0.97, 0.93, 0.86, 0.7))
		button.add_theme_color_override("font_hover_color", UiKit.PINE if active else UiKit.CREAM)
		button.add_theme_color_override("font_pressed_color", UiKit.PINE)
		button.add_theme_constant_override("outline_size", 0)
		var target := key
		button.pressed.connect(func() -> void:
			if chart_range == target:
				return
			chart_range = target
			app.show_studio()
		)
		row.add_child(button)
	return shell


func _chart_labels() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var labels: Array = DAYS if chart_range == "7d" else ["01", "08", "15", "22", "30"]
	for text in labels:
		var label := UiKit.label(str(text), 7, Color(0.97, 0.93, 0.86, 0.4))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(label)
	return row


func _kpi_grid() -> Control:
	var reads := 0
	for story in _my_stories():
		reads += int(story.get("reads", 0))
	var profile: Dictionary = app.store.author_profile(_author())
	var stats := _stats()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	grid.add_child(_kpi_tile("LƯỢT ĐỌC · 30N", MobileUi.compact(reads), "↑ 12%", "tuần này", UiKit.INK))
	grid.add_child(_kpi_tile("NGƯỜI THEO DÕI", MobileUi.followers(int(profile.get("followers", 0))), "↑ 128", "trong tuần", UiKit.INK))
	grid.add_child(_kpi_tile("TỶ LỆ MỞ KHOÁ", "7,4%", "↑ 0,8", "điểm %", UiKit.ACCENT))
	grid.add_child(_kpi_tile("XP TUẦN", UiKit.group_int(int(stats.get("xp", 0))), "↑ 210", str(stats.get("rank", "Mới")), UiKit.GOLD))
	return grid


func _kpi_tile(title: String, value: String, delta: String, sub: String, color: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 10, 12, 11))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 7, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 20, color, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(UiKit.label(delta, 8, UiKit.OK))
	row.add_child(UiKit.label(sub, 8, UiKit.MUTED))
	box.add_child(row)
	return card


func _tasks_card() -> Control:
	var pending := _pending_requests()
	var unstamped := 0
	for story in _my_stories():
		if not bool(_stamp_for(story).get("verified", false)):
			unstamped += 1
	var unread := _unread_comments()
	var rows := [
		{
			"glyph": "D", "title": "%d dịch giả chờ duyệt" % pending if pending > 0 else "Không còn hồ sơ dịch chờ duyệt",
			"sub": "Duyệt hồ sơ để mở bản dịch mới", "badge": str(pending) if pending > 0 else "✓",
			"tone": UiKit.GOLD, "go": "localization"
		},
		{
			"glyph": "◈", "title": "Kỳ giải ngân 15/11 đang xử lý", "sub": "%s INK · dự kiến 17/11" % UiKit.money(_pending_amount()),
			"badge": "1", "tone": UiKit.OK, "go": "finance"
		},
		{
			"glyph": "✎", "title": "%d bình luận chưa trả lời" % unread if unread > 0 else "Đã trả lời mọi bình luận",
			"sub": "Tương tác 24 giờ tăng 18%", "badge": str(unread) if unread > 0 else "✓",
			"tone": UiKit.ACCENT, "go": "community"
		},
		{
			"glyph": "◎", "title": "%d truyện chưa có dấu thời gian" % unstamped if unstamped > 0 else "Bản quyền đã được ghi nhận",
			"sub": "Hash on-chain bảo vệ nội dung", "badge": str(unstamped) if unstamped > 0 else "✓",
			"tone": UiKit.GOLD, "go": "community"
		}
	]
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(13, 12, 13, 6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Cần bạn xử lý", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_count_chip(pending + unread + unstamped + 1))
	box.add_child(head)
	for i in rows.size():
		box.add_child(_task_row(rows[i], i == rows.size() - 1))
	return card


func _task_row(item: Dictionary, last: bool) -> Control:
	var tone: Color = item.get("tone", UiKit.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var square := UiKit.panel(_tone_soft(tone), 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	square.custom_minimum_size = Vector2(30, 30)
	square.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glyph := UiKit.label(str(item.get("glyph", "•")), 11, tone, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	square.add_child(glyph)
	row.add_child(square)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(title)
	var sub := UiKit.label(str(item.get("sub", "")), 8, UiKit.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(sub)
	row.add_child(text)

	row.add_child(UiKit.badge(str(item.get("badge", "")), tone, _tone_soft(tone)))
	row.add_child(UiKit.label("›", 14, UiKit.MUTED))

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.add_child(row)
	var target := str(item.get("go", "dashboard"))
	MobileUi.ignore_mouse(pad)
	MobileUi.press(pad, func() -> void: _go(target))
	if last:
		return pad
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	stack.add_child(pad)
	stack.add_child(UiKit.vline(1, UiKit.LINE))
	return stack


func _reward_card() -> Control:
	var stats := _stats()
	var xp := int(stats.get("xp", 0))
	var goal := 2500
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.42), 1, Vector4(14, 11, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Điểm thưởng sáng tác", 14, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge(str(stats.get("rank", "Mới")), UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(head)
	box.add_child(_bar(float(xp), float(goal), UiKit.GOLD, 6))
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("%s / %s XP" % [UiKit.group_int(xp), UiKit.group_int(goal)], 9, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(fill)
	line.add_child(UiKit.label("Còn %s XP tới mốc" % UiKit.group_int(maxi(0, goal - xp)), 9, UiKit.GOLD))
	box.add_child(line)
	box.add_child(UiKit.label("XP dùng cho cấp độ và huy hiệu · chốt kỳ vào thứ Hai.", 8, UiKit.MUTED))
	return card


func _build_works() -> void:
	var stories := _my_stories()
	var chapters := 0
	var reads := 0
	for story in stories:
		chapters += app.store.chapters_of(str(story.get("id", ""))).size()
		reads += AUTHOR_STORIES_DATA.story_read_count(app.store, story)
	col.add_child(_section_head("Tác phẩm của tôi", "%d truyện · %d chương · %s lượt đọc" % [stories.size(), chapters, MobileUi.compact(reads)], "＋ Đăng truyện", _open_create))
	col.add_child(_works_summary(stories.size(), chapters, reads))
	col.add_child(_escrow_overview_card())
	var search := LineEdit.new()
	search.text = works_search
	search.placeholder_text = "Tìm theo tên truyện…"
	search.custom_minimum_size = Vector2(0, 38)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 11, UiKit.LINE, 1, Vector4(11, 7, 11, 7)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 11, UiKit.ACCENT, 1, Vector4(11, 7, 11, 7)))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	col.add_child(search)
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 5)
	filters.add_theme_constant_override("v_separation", 5)
	for filter in [["all", "Tất cả"], ["ongoing", "Đang ra"], ["draft", "Bản nháp"], ["done", "Hoàn thành"], ["translation", "Đang tuyển dịch giả"]]:
		var key := str(filter[0])
		var chip := UiKit.chip(str(filter[1]), works_filter == key, 8)
		chip.custom_minimum_size = Vector2(0, 29)
		chip.pressed.connect(func() -> void:
			works_filter = key
			app.show_studio()
		)
		filters.add_child(chip)
	col.add_child(filters)
	var story_list := VBoxContainer.new()
	story_list.add_theme_constant_override("separation", 10)
	col.add_child(story_list)
	search.text_changed.connect(func(value: String) -> void:
		works_search = value
		_render_story_cards(story_list)
	)
	_render_story_cards(story_list)
	col.add_child(UiKit.wrap("Giá mở khóa hiển thị bằng INK. Mỗi truyện mới ký quỹ 1.000 INK trong 90 ngày và được hoàn đủ nếu không vi phạm.", 8, UiKit.MUTED))


func _escrow_overview_card() -> Control:
	var publish: AuthorPublishState = app.author_publish
	var locked_ink := publish.total_locked_ink()
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("KÝ QUỸ TÁC PHẨM · 90 NGÀY", 7, UiKit.GOLD_BRIGHT, 1))
	text.add_child(UiKit.label("%s INK đang khóa" % UiKit.token(locked_ink), 13, UiKit.CREAM, true))
	head.add_child(text)
	box.add_child(head)
	var active: Array = publish.active_escrows()
	if active.is_empty():
		box.add_child(UiKit.label("Chưa có tác phẩm nào đang ký quỹ.", 9, Color(0.96, 0.92, 0.85, 0.7)))
	else:
		for escrow in active:
			box.add_child(_escrow_row(escrow))
	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.14)))
	var status_color := UiKit.GOLD_BRIGHT if publish.moderator_blocked() else Color(0.96, 0.92, 0.85, 0.72)
	box.add_child(UiKit.wrap("Kiểm duyệt: %s" % publish.moderator_status_label(), 8, status_color))
	box.add_child(UiKit.wrap("Mỗi truyện mới khóa 1.000 INK; hoàn đủ sau 90 ngày nếu sạch vi phạm.", 7, Color(0.96, 0.92, 0.85, 0.55)))
	return card


func _escrow_row(escrow: Dictionary) -> Control:
	var now := int(Time.get_unix_time_from_system())
	var status := str(escrow.get("status", ""))
	var tone := UiKit.GOLD_BRIGHT
	if status == AuthorPublishTypes.STATUS_APPEAL:
		tone = UiKit.WARN_INK
	elif status == AuthorPublishTypes.STATUS_NOTICE:
		tone = UiKit.ACCENT
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(escrow.get("title", "Tác phẩm")), 10, UiKit.CREAM, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(UiKit.badge(AuthorPublishTypes.short_status_label(status), tone, Color(1, 1, 1, 0.08)))
	row.add_child(top)
	row.add_child(_bar(AuthorPublishEngine.progress_ratio(escrow, now), 1.0, tone, 4, Color(1, 1, 1, 0.14)))
	row.add_child(UiKit.wrap("Ngày %d/90 · còn %d ngày · hoàn %s" % [AuthorPublishEngine.elapsed_days(escrow, now), AuthorPublishEngine.remaining_days(escrow, now), AuthorPublishEngine.refund_date_label(escrow, now)], 8, Color(0.96, 0.92, 0.85, 0.66)))
	var proof: Dictionary = escrow.get("proof", {})
	if bool(proof.get("verified", false)):
		row.add_child(UiKit.label("✓ " + str(proof.get("label", "Đã xác thực tác giả gốc")), 7, UiKit.OK))
	if status == AuthorPublishTypes.STATUS_NOTICE:
		var appeal := UiKit.ghost_button("Gửi khiếu nại · cọc 100 INK", 8)
		appeal.custom_minimum_size = Vector2(0, 32)
		appeal.pressed.connect(_open_escrow_appeal.bind(escrow))
		row.add_child(appeal)
	elif status == AuthorPublishTypes.STATUS_APPEAL:
		row.add_child(UiKit.wrap("Đang chờ Cấp 2 & Cấp 3 xét duyệt lại. Cọc 100 INK đang được giữ.", 7, Color(0.96, 0.92, 0.85, 0.7)))
	return row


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
	deposit_box.add_child(UiKit.wrap("Thắng kiện: hoàn 100 INK và giữ nguyên chu kỳ 90 ngày. Thua kiện: 100 INK nhập vào tổng quỹ 1.100 INK để chia 20% / 80%.", 8, UiKit.MUTED))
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


func _open_author_simulator(initial_story_id: String = "") -> void:
	var escrows: Array = app.author_publish.escrows()
	var sheet: Dictionary = app.open_sheet("Mô phỏng ký quỹ & khiếu nại", 780.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	box.add_child(UiKit.wrap("Bảng kiểm thử: đăng Tự sáng tác/Nguồn Web2, tố cáo bản quyền mẫu, đủ 5 độc giả → 48h → ≥90%, gửi khiếu nại 100 INK, xét lại và chốt VI PHẠM để xem chia 20% / 80%, hoặc tua 90 ngày để nhận hoàn cọc.", 9, UiKit.INK_2))
	if escrows.is_empty():
		box.add_child(UiKit.wrap("Chưa có ký quỹ nào. Hãy đăng một truyện mới trước.", 10, UiKit.WARN_INK))
		return
	var start_id := initial_story_id
	if start_id.is_empty() or app.author_publish.escrow_for(start_id).is_empty():
		start_id = str(escrows[0].get("story_id", ""))
	var selected := {"story_id": start_id}
	var selector := OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(selector)
	for escrow in escrows:
		selector.add_item("%s · %s" % [str(escrow.get("title", "")), AuthorPublishTypes.status_label(str(escrow.get("status", "")))])
		selector.set_item_metadata(selector.item_count - 1, str(escrow.get("story_id", "")))
		if str(escrow.get("story_id", "")) == start_id:
			selector.select(selector.item_count - 1)
	selector.item_selected.connect(func(index: int) -> void:
		selected.story_id = str(selector.get_item_metadata(index))
		_render_simulator_detail(box, selected)
	)
	box.add_child(selector)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 10)
	box.add_child(holder)
	selected["holder"] = holder
	_render_simulator_detail(box, selected)
	var footer: VBoxContainer = sheet["footer"]
	var done := UiKit.ghost_button("Xong · cập nhật trang Tác phẩm", 9)
	done.pressed.connect(func() -> void: app.show_studio())
	footer.add_child(done)


func _render_simulator_detail(_box: VBoxContainer, state: Dictionary) -> void:
	var holder: VBoxContainer = state.get("holder", null)
	if holder == null or not is_instance_valid(holder):
		return
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	var story_id := str(state.get("story_id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id)
	if escrow.is_empty():
		holder.add_child(UiKit.wrap("Không tìm thấy ký quỹ.", 9, UiKit.WARN_INK))
		return
	var now := int(Time.get_unix_time_from_system())
	var status := str(escrow.get("status", ""))
	var summary := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 4)
	summary.add_child(summary_box)
	summary_box.add_child(_money_line("Trạng thái", AuthorPublishTypes.status_label(status), UiKit.ACCENT, true))
	summary_box.add_child(_money_line("Tiến độ", "ngày %d/90 · hoàn %s" % [AuthorPublishEngine.elapsed_days(escrow, now), AuthorPublishEngine.refund_date_label(escrow, now)], UiKit.INK))
	summary_box.add_child(_money_line("Ví khả dụng", "%s INK" % UiKit.token(app.wallet_state.available_leaf), UiKit.OK, true))
	holder.add_child(summary)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 5)
	var story: Dictionary = app.store.story_by_id(story_id)
	var origin := StoryOriginEngine.origin_of_story(story)
	summary_box.add_child(_money_line("Nguồn gốc", AuthorPublishTypes.origin_label(origin), UiKit.GOLD if origin == AuthorPublishTypes.WEB2_SOURCE else UiKit.OK, true))
	var sample_reason := StoryOriginEngine.REASON_COPYRIGHT if origin == AuthorPublishTypes.ORIGINAL_CREATION else StoryOriginEngine.REASON_CONTENT_POLICY
	var sample_label := "Tố cáo bản quyền mẫu · cọc 20 INK" if origin == AuthorPublishTypes.ORIGINAL_CREATION else "Tố cáo nội dung mẫu · cọc 20 INK"
	var report_button := UiKit.chip(sample_label, false, 8)
	report_button.custom_minimum_size = Vector2(0, 30)
	report_button.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.submit_report(story, sample_reason, "Bằng chứng mô phỏng: đối chiếu nội dung, mốc đăng tải và đoạn trùng lặp của tác phẩm.", "Cả bộ truyện", "story", "Tác giả (mô phỏng)")
		app.toast(str(result.get("message", "Chưa gửi được tố cáo mẫu.")))
		_render_simulator_detail(_box, state)
	)
	actions.add_child(report_button)
	var add_readers := UiKit.chip("Thêm 4 độc giả · mở phễu 48h", false, 8)
	add_readers.custom_minimum_size = Vector2(0, 30)
	add_readers.pressed.connect(func() -> void:
		var open_case := _open_case_for_story(story_id)
		if open_case.is_empty():
			app.toast("Chưa có vụ tố cáo. Bấm “Tố cáo mẫu · cọc 20 INK” trước.")
			return
		var result: Dictionary = app.report_center.simulate_add_reports(str(open_case.get("id", "")), 4)
		app.toast(str(result.get("message", "Đã thêm độc giả mô phỏng.")))
		_render_simulator_detail(_box, state)
	)
	actions.add_child(add_readers)
	var to_appeal := UiKit.chip("Tới khiếu nại · 90% · 100 INK", false, 8)
	to_appeal.custom_minimum_size = Vector2(0, 30)
	to_appeal.pressed.connect(func() -> void:
		var open_case := _open_case_for_story(story_id)
		if open_case.is_empty():
			app.toast("Chưa có vụ tố cáo để chạy phễu.")
			return
		var case_id := str(open_case.get("id", ""))
		if app.report_center.case_stage(open_case) == ReportCenterTypes.STAGE_COLLECT:
			app.report_center.simulate_add_reports(case_id, 5)
		if app.report_center.case_stage(app.report_center.get_case(case_id)) == ReportCenterTypes.STAGE_L1:
			app.report_center.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
		var result: Dictionary = app.report_center.simulate_appeal(case_id)
		app.toast(str(result.get("message", "Đã gửi khiếu nại mô phỏng.")))
		_render_simulator_detail(_box, state)
	)
	actions.add_child(to_appeal)
	var finalize := UiKit.chip("Chốt VI PHẠM · chia 20% / 80%", false, 8)
	finalize.custom_minimum_size = Vector2(0, 30)
	finalize.pressed.connect(func() -> void:
		var open_case := _open_case_for_story(story_id)
		if open_case.is_empty():
			app.toast("Chưa có vụ tố cáo để chốt.")
			return
		var case_id := str(open_case.get("id", ""))
		var stage: String = app.report_center.case_stage(app.report_center.get_case(case_id))
		if stage == ReportCenterTypes.STAGE_COLLECT:
			app.report_center.simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
			stage = app.report_center.case_stage(app.report_center.get_case(case_id))
		if stage == ReportCenterTypes.STAGE_APPEAL:
			app.report_center.simulate_appeal(case_id)
			stage = app.report_center.case_stage(app.report_center.get_case(case_id))
		var result: Dictionary = app.report_center.simulate_review(case_id, ReportCenterTypes.VERDICT_VIOLATION) if stage == ReportCenterTypes.STAGE_REVIEW else app.report_center.simulate_final(case_id, ReportCenterTypes.VERDICT_VIOLATION)
		app.toast(str(result.get("message", "Đã chốt vi phạm.")))
		_render_simulator_detail(_box, state)
	)
	actions.add_child(finalize)
	var neutralize := UiKit.chip("Thử tố cáo bản quyền Web2 (bị chặn)", false, 8)
	neutralize.custom_minimum_size = Vector2(0, 30)
	neutralize.pressed.connect(func() -> void:
		var web2_story := _first_web2_story()
		if web2_story.is_empty():
			app.toast("Chưa có truyện Nguồn Web2. Hãy đăng truyện Nguồn Web2 demo trước.")
			return
		var result: Dictionary = app.report_center.submit_report(web2_story, StoryOriginEngine.REASON_COPYRIGHT, "Thử gửi tố cáo bản quyền thông thường trên nguồn Web2 đã khai báo minh bạch.", "Cả bộ truyện", "story", "Tác giả (mô phỏng)")
		app.toast(str(result.get("message", "Đã chặn tố cáo.")))
	)
	actions.add_child(neutralize)
	var publish_original := UiKit.chip("Đăng Tự sáng tác demo", false, 8)
	publish_original.custom_minimum_size = Vector2(0, 30)
	publish_original.pressed.connect(func() -> void: _publish_sim_origin_demo(AuthorPublishTypes.ORIGINAL_CREATION))
	actions.add_child(publish_original)
	var publish_web2 := UiKit.chip("Đăng Nguồn Web2 demo", false, 8)
	publish_web2.custom_minimum_size = Vector2(0, 30)
	publish_web2.pressed.connect(func() -> void: _publish_sim_origin_demo(AuthorPublishTypes.WEB2_SOURCE))
	actions.add_child(publish_web2)
	var open_center := UiKit.chip("Mở Trung tâm Tố cáo", false, 8)
	open_center.custom_minimum_size = Vector2(0, 30)
	open_center.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_report_center()
	)
	actions.add_child(open_center)
	var advance := UiKit.chip("Tua 90 ngày · hoàn cọc", false, 8)
	advance.custom_minimum_size = Vector2(0, 30)
	advance.pressed.connect(func() -> void:
		var result: Dictionary = app.author_publish.advance_days(90)
		app.toast(str(result.get("message", "Đã tua 90 ngày.")))
		_render_simulator_detail(_box, state)
	)
	actions.add_child(advance)
	holder.add_child(actions)
	var settlement: Dictionary = escrow.get("settlement", {})
	if not settlement.is_empty():
		holder.add_child(_settlement_panel(settlement))


func _open_case_for_story(story_id: String) -> Dictionary:
	for case_data in app.report_center.cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_resolved(case_data):
			continue
		return case_data
	return {}


func _first_web2_story() -> Dictionary:
	for story in app.store.stories:
		if StoryOriginEngine.is_web2_story(story):
			return story
	return {}


func _publish_sim_origin_demo(origin: String) -> void:
	var stamp := int(Time.get_unix_time_from_system()) % 100000
	var source := {}
	var title := "Bản thảo mô phỏng Tự sáng tác %d" % stamp
	if origin == AuthorPublishTypes.WEB2_SOURCE:
		title = "Bản thảo mô phỏng Nguồn Web2 %d" % stamp
		source = {
			"platform": "Wattpad",
			"url": "https://www.wattpad.com/story/%d-demo-nguon-web2" % stamp,
			"original_author": "Lam Vũ",
			"rights_status": AuthorPublishTypes.WEB2_RIGHTS_STATUSES[1],
			"transparency_note": "Mô phỏng: chỉ đăng lại chương 1–5; chương sau cập nhật theo lịch tác giả gốc."
		}
	var draft: Dictionary = app.store.create_author_story(_author(), {
		"title": title,
		"synopsis": "Tác phẩm mô phỏng dùng để kiểm tra ký quỹ 1.000 INK trong 90 ngày, huy hiệu Tác giả và khối minh bạch nguồn gốc.",
		"primary_genre": "Đời thường",
		"secondary_genres": [],
		"tags": ["Mô phỏng"],
		"source_language": "vi",
		"author_pen_name": _author(),
		"cover_preset_id": "harbor",
		"free_chapters_count": 3,
		"default_chapter_price_leaf": 8,
		"author_pct": 60,
		"translator_pct": 30,
		"platform_pct": 10,
		"rights_confirmed": true,
		"origin": origin,
		"web2_source": source,
		"web2_code": ""
	}, false)
	if draft.is_empty():
		app.toast("Không thể tạo bản thảo mô phỏng.")
		return
	var proof := AuthorPublishEngine.proof_payload_from_source(origin, source, "")
	var result: Dictionary = app.author_publish.publish_story(draft, proof)
	if bool(result.get("ok", false)):
		app.store.update_story(str(draft.get("id", "")), {"status": "Đang ra"})
		app.toast(str(result.get("message", "Đã đăng truyện mô phỏng.")))
		_open_author_simulator(str(draft.get("id", "")))
	else:
		app.toast(str(result.get("message", "Không thể khóa ký quỹ mô phỏng.")))


func _settlement_panel(plan: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.tracked("BIÊN LAI CHIA QUỸ", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label("Tổng %s INK · 20%% = %s INK · 80%% = %s INK" % [UiKit.token(float(plan.get("total_ink", 0.0))), UiKit.token(float(plan.get("reporter_pool_ink", 0.0))), UiKit.token(float(plan.get("moderator_pool_ink", 0.0)))], 10, UiKit.INK, true))
	box.add_child(UiKit.label("Người tố cáo đúng · nhận phần chia + hoàn 20 INK cọc", 8, UiKit.MUTED))
	for row in plan.get("reporter_rows", []):
		box.add_child(_money_line(str(row.get("name", "Người tố cáo")), "+%s + 20 = %s INK" % [UiKit.token(float(row.get("share_ink", 0.0))), UiKit.token(float(row.get("total_ink", 0.0)))], UiKit.OK))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.label("Kiểm duyệt viên chấm đúng · chia theo trọng số + hoàn cọc", 8, UiKit.MUTED))
	for row in plan.get("moderator_rows", []):
		box.add_child(_money_line("%s · C%d · %.2fx" % [str(row.get("anon_code", "C1-XXX")), int(row.get("tier", 1)), float(row.get("weight", 1.0))], "+%s + hoàn %s = %s INK" % [UiKit.token(float(row.get("share_ink", 0.0))), UiKit.token(float(row.get("stake_refund_ink", 0.0))), UiKit.token(float(row.get("total_ink", 0.0)))], UiKit.GOLD))
	return card


func _build_deposit_check_card(form: Dictionary, _editing: bool, _existing_story: Dictionary) -> Control:
	var wallet: WalletState = app.wallet_state
	var story_id := str(form.get("story_id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if not story_id.is_empty() else {}
	var funded := not escrow.is_empty() and AuthorPublishTypes.is_active(str(escrow.get("status", "")))
	form["escrow_funded"] = funded
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.GOLD if not funded else UiKit.OK, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var headline := UiKit.label("", 11, UiKit.INK, true)
	box.add_child(headline)
	var available_line := UiKit.label("", 9, UiKit.INK_2)
	box.add_child(available_line)
	var after_line := UiKit.label("", 9, UiKit.INK_2)
	box.add_child(after_line)
	var refund_line := UiKit.label("", 9, UiKit.INK_2)
	box.add_child(refund_line)
	var lock_note := UiKit.wrap("", 8, UiKit.WARN_INK)
	box.add_child(lock_note)
	var topup := UiKit.ghost_button("", 8)
	topup.custom_minimum_size = Vector2(0, 32)
	topup.visible = false
	box.add_child(topup)
	var refresh := func() -> void:
		var available := float(wallet.available_leaf)
		var missing := maxf(0.0, AuthorPublishTypes.STORY_DEPOSIT_INK - available)
		if funded:
			var now := int(Time.get_unix_time_from_system())
			headline.text = "Đã ký quỹ 1.000 INK cho tác phẩm này"
			available_line.text = "Trạng thái: %s · ngày %d/90" % [AuthorPublishTypes.status_label(str(escrow.get("status", ""))), AuthorPublishEngine.elapsed_days(escrow, now)]
			after_line.text = "Không trừ thêm INK khi lưu hoặc xuất bản lại."
			refund_line.text = "Hoàn 1.000 INK dự kiến: %s" % AuthorPublishEngine.refund_date_label(escrow, now)
			lock_note.text = "Huy hiệu Tác giả: %s" % ("đã kích hoạt" if app.store.author_badge_active() else "sẽ kích hoạt khi đăng")
			lock_note.add_theme_color_override("font_color", UiKit.WARN_INK)
			topup.visible = false
			return
		var due := AuthorPublishEngine.refund_due_at(int(Time.get_unix_time_from_system()))
		headline.text = "Ký quỹ bắt buộc 1.000 INK · giữ 90 ngày"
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
			topup.visible = false
	topup.pressed.connect(func() -> void:
		app.open_wallet_deposit()
	)
	refresh.call()
	return card


func _build_first_chapter_section(box: VBoxContainer, form: Dictionary) -> void:
	box.add_child(_form_group_title("04 · CHƯƠNG MỞ ĐẦU (TÙY CHỌN)"))
	box.add_child(UiKit.wrap("Điền chương đầu để xuất bản ngay. Có thể bỏ trống và đăng sau; nếu nhập nội dung cần tối thiểu 80 ký tự.", 8, UiKit.MUTED))
	var chapter_title := _line_edit(str(form.get("chapter_title", "")))
	chapter_title.placeholder_text = "Tên chương · ví dụ: Chương 1: Ngọn đèn đầu tiên"
	box.add_child(chapter_title)
	var chapter_body := _text_area(str(form.get("chapter_body", "")), 118, "Nội dung chương mở đầu…")
	box.add_child(chapter_body)
	var counter := UiKit.label("%d ký tự" % str(form.get("chapter_body", "")).length(), 7, UiKit.MUTED)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(counter)
	chapter_title.text_changed.connect(func(value: String) -> void: form["chapter_title"] = value)
	chapter_body.text_changed.connect(func() -> void:
		form["chapter_body"] = chapter_body.text
		counter.text = "%d ký tự" % chapter_body.text.length()
	)


func _build_proof_section(box: VBoxContainer, form: Dictionary) -> void:
	box.add_child(_form_group_title("05 · NGUỒN GỐC & MINH BẠCH NGUỒN"))
	box.add_child(UiKit.wrap("Bắt buộc chọn nguồn gốc. Tự sáng tác có thể bị tố cáo bản quyền lẫn quy chuẩn nội dung; Nguồn Web2 phải công khai đủ nền tảng, liên kết, tác giả gốc và tình trạng quyền đăng.", 8, UiKit.MUTED))
	var origin := AuthorPublishTypes.normalize_origin(form.get("origin", form.get("proof_origin", AuthorPublishTypes.ORIGINAL_CREATION)))
	form["origin"] = origin
	form["proof_origin"] = origin
	var origin_row := HBoxContainer.new()
	origin_row.add_theme_constant_override("separation", 7)
	var origin_chips: Array = []
	for key in [AuthorPublishTypes.ORIGINAL_CREATION, AuthorPublishTypes.WEB2_SOURCE]:
		var chip := UiKit.chip(AuthorPublishTypes.origin_label(key), str(key) == origin, 9)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 32)
		chip.set_meta("origin", key)
		origin_row.add_child(chip)
		origin_chips.append(chip)
	box.add_child(origin_row)

	var source_raw: Variant = form.get("web2_source", {})
	var source: Dictionary = (source_raw as Dictionary).duplicate(true) if typeof(source_raw) == TYPE_DICTIONARY else {}
	if source.is_empty():
		source = {
			"platform": str(form.get("web2_title", "")),
			"url": str(form.get("web2_url", "")),
			"original_author": "",
			"rights_status": str(AuthorPublishTypes.WEB2_RIGHTS_STATUSES[1]),
			"transparency_note": ""
		}
	form["web2_source"] = source

	var panel := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	var web2 := VBoxContainer.new()
	web2.add_theme_constant_override("separation", 7)
	panel.add_child(web2)
	box.add_child(panel)
	web2.add_child(UiKit.tracked("KHỐI MINH BẠCH NGUỒN GỐC WEB2", 7, UiKit.ACCENT, 1))
	web2.add_child(_field_label("Nền tảng / trang Web2 gốc · bắt buộc"))
	var platform_input := _line_edit(str(source.get("platform", "")))
	platform_input.placeholder_text = "Ví dụ: Wattpad, TruyenFull, FanFiction…"
	web2.add_child(platform_input)
	web2.add_child(_field_label("Đường dẫn gốc · bắt buộc, HTTPS"))
	var url_input := _line_edit(str(source.get("url", "")))
	url_input.placeholder_text = "https://… liên kết tác phẩm gốc"
	web2.add_child(url_input)
	web2.add_child(_field_label("Tác giả gốc / bút danh trên Web2 · bắt buộc"))
	var author_input := _line_edit(str(source.get("original_author", "")))
	author_input.placeholder_text = "Tên tác giả hoặc bút danh ghi trên trang gốc"
	web2.add_child(author_input)
	web2.add_child(_field_label("Tình trạng quyền đăng · bắt buộc"))
	var rights_pick := OptionButton.new()
	rights_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(rights_pick)
	for rights in AuthorPublishTypes.WEB2_RIGHTS_STATUSES:
		rights_pick.add_item(str(rights))
		if str(rights) == str(source.get("rights_status", "")):
			rights_pick.select(rights_pick.item_count - 1)
	web2.add_child(rights_pick)
	web2.add_child(_field_label("Ghi chú đối chiếu cho độc giả · tùy chọn"))
	var note_input := _text_area(str(source.get("transparency_note", "")), 64, "Ví dụ: chỉ đăng lại chương 1–12; chương 13+ sẽ cập nhật theo lịch của tác giả gốc…")
	web2.add_child(note_input)
	web2.add_child(_field_label("Mã xác minh chính chủ · tùy chọn"))
	var code_input := _line_edit(str(form.get("web2_code", "")))
	code_input.placeholder_text = "6–24 chữ/số đặt ở mô tả tài khoản Web2"
	web2.add_child(code_input)

	var verdict := UiKit.wrap("", 8, UiKit.MUTED)
	box.add_child(verdict)
	var deposit_line := UiKit.panel(UiKit.WARN_BG, 11, UiKit.WARN_LINE, 1, Vector4(10, 9, 10, 9))
	var deposit_box := VBoxContainer.new()
	deposit_box.add_theme_constant_override("separation", 4)
	deposit_line.add_child(deposit_box)
	deposit_box.add_child(UiKit.label("Ký quỹ 1.000 INK · khóa 90 ngày · kích hoạt Huy hiệu Tác giả", 10, UiKit.ACCENT, true))
	deposit_box.add_child(UiKit.wrap("Sạch vi phạm sau 90 ngày: hoàn đủ 1.000 INK. Chốt vi phạm bản gốc: tịch thu cọc và khóa quyền kiểm duyệt/thẩm định chéo.", 8, UiKit.INK_2))
	box.add_child(deposit_line)

	var refresh := func() -> void:
		var current_origin := AuthorPublishTypes.normalize_origin(form.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
		for chip in origin_chips:
			UiKit.set_chip_state(chip, str(chip.get_meta("origin", "")) == current_origin)
		web2.visible = current_origin == AuthorPublishTypes.WEB2_SOURCE
		panel.visible = web2.visible
		var declaration := AuthorPublishEngine.validate_origin_declaration(current_origin, form.get("web2_source", {}), str(form.get("web2_code", "")))
		form["proof"] = AuthorPublishEngine.proof_payload_from_source(current_origin, form.get("web2_source", {}), str(form.get("web2_code", "")))
		verdict.text = "%s · %s" % [str(declaration.get("label", "")), str(declaration.get("reason", ""))]
		verdict.add_theme_color_override("font_color", UiKit.OK if bool(declaration.get("verified", false)) else UiKit.WARN_INK)
	for chip in origin_chips:
		var chip_ref: Button = chip
		chip.pressed.connect(func() -> void:
			form["origin"] = str(chip_ref.get_meta("origin", AuthorPublishTypes.ORIGINAL_CREATION))
			form["proof_origin"] = form["origin"]
			refresh.call()
		)
	platform_input.text_changed.connect(func(value: String) -> void: form["web2_source"]["platform"] = value; refresh.call())
	url_input.text_changed.connect(func(value: String) -> void: form["web2_source"]["url"] = value; refresh.call())
	author_input.text_changed.connect(func(value: String) -> void: form["web2_source"]["original_author"] = value; refresh.call())
	rights_pick.item_selected.connect(func(index: int) -> void: form["web2_source"]["rights_status"] = rights_pick.get_item_text(index); refresh.call())
	note_input.text_changed.connect(func() -> void: form["web2_source"]["transparency_note"] = note_input.text; refresh.call())
	code_input.text_changed.connect(func(value: String) -> void: form["web2_code"] = value; refresh.call())
	refresh.call()


func _render_story_cards(story_list: VBoxContainer) -> void:
	for child in story_list.get_children():
		child.queue_free()
	var stories: Array = app.store.stories_by_author(_author())
	var shown := AUTHOR_STORIES.filtered(app.store, _author(), works_search, works_filter)
	if stories.is_empty():
		story_list.add_child(MobileUi.empty_card("Chưa có truyện nào", "Tạo bản nháp hoặc đăng truyện đầu tiên trong không gian tác giả.", "Đăng truyện mới", _open_create))
	elif shown.is_empty():
		story_list.add_child(UiKit.wrap("Không có truyện nào phù hợp với tìm kiếm và bộ lọc này.", 9, UiKit.MUTED))
	else:
		for story in shown:
			story_list.add_child(_story_card(story))


func _filtered_stories() -> Array:
	return AUTHOR_STORIES.filtered(app.store, _author(), works_search, works_filter)


func _works_summary(story_count: int, chapter_count: int, unlock_count: int) -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.2), 1, Vector4(12, 11, 12, 11))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.add_child(_dark_stat("TRUYỆN", str(story_count)))
	row.add_child(_dark_rule())
	row.add_child(_dark_stat("CHƯƠNG", str(chapter_count)))
	row.add_child(_dark_rule())
	row.add_child(_dark_stat("LƯỢT ĐỌC", MobileUi.compact(unlock_count)))
	card.add_child(row)
	return card


func _story_card(story: Dictionary) -> Control:
	var story_ref := story
	var story_id := str(story.get("id", ""))
	var chapters: Array = app.store.chapters_of(story_id)
	var langs := _languages_for(story).size()
	var verified := bool(_stamp_for(story).get("verified", false))
	var status := str(story.get("status", "Đang ra"))
	var open_for_translation := bool(story.get("open_for_translation", false))
	var reads := AUTHOR_STORIES_DATA.story_read_count(app.store, story)
	var price_leaf := float(story.get("default_chapter_price_leaf", 10.0 if int(story.get("price", 0)) > 0 else 0.0))
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 11)
	box.add_child(top)
	top.add_child(MobileUi.cover(story, 50, 75, 18, 9, false))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	top.add_child(info)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(title)
	var status_tone := UiKit.MUTED if status == "Bản nháp" else (UiKit.OK if status == "Hoàn thành" else UiKit.ACCENT)
	var status_bg := UiKit.PAPER_DEEP if status == "Bản nháp" else (UiKit.OK_SOFT if status == "Hoàn thành" else UiKit.ACCENT_SOFT)
	title_row.add_child(UiKit.badge(status, status_tone, status_bg))
	info.add_child(title_row)

	var genre := str(story.get("primary_genre", story.get("genre", "Đời thường")))
	var language := AUTHOR_STORIES_DATA.language_name(str(story.get("source_language", "vi")))
	var meta := UiKit.label("%s · %s · %d chương · %d ngôn ngữ" % [genre, language, chapters.size(), langs], 7, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta)

	var stamp_line := HBoxContainer.new()
	stamp_line.add_theme_constant_override("separation", 5)
	stamp_line.add_child(UiKit.dot(UiKit.OK if verified else UiKit.GOLD, 5))
	stamp_line.add_child(UiKit.label("Đã ghi dấu thời gian" if verified else "Chưa có dấu thời gian", 8, UiKit.OK if verified else UiKit.WARN_INK))
	info.add_child(stamp_line)
	info.add_child(MobileUi.stake_line(app, story_id, 8, UiKit.GOLD))

	var revenue := VBoxContainer.new()
	revenue.custom_minimum_size = Vector2(64, 0)
	revenue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var amount := UiKit.label(MobileUi.compact(reads), 11, UiKit.GOLD, true)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	revenue.add_child(amount)
	var per := UiKit.label("lượt đọc", 7, UiKit.MUTED)
	per.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	revenue.add_child(per)
	top.add_child(revenue)

	var prices := HFlowContainer.new()
	prices.add_theme_constant_override("h_separation", 5)
	prices.add_theme_constant_override("v_separation", 5)
	prices.add_child(_mini_chip("Mở khóa %s INK" % UiKit.token(price_leaf), UiKit.INK_2, UiKit.PAPER_DEEP))
	prices.add_child(_mini_chip("%d chương miễn phí" % int(story.get("free_chapters_count", story.get("free_count", 1))), UiKit.INK_2, UiKit.PAPER_DEEP))
	prices.add_child(_mini_chip("On-chain ✓" if verified else "On-chain", UiKit.OK if verified else UiKit.MUTED, UiKit.OK_SOFT if verified else UiKit.PAPER_DEEP))
	box.add_child(prices)

	var recruitment := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var recruitment_box := VBoxContainer.new()
	recruitment_box.add_theme_constant_override("separation", 4)
	recruitment.add_child(recruitment_box)
	var recruitment_head := HBoxContainer.new()
	recruitment_head.add_child(UiKit.label("Tuyển dịch giả", 9, UiKit.INK, true))
	var recruitment_fill := Control.new()
	recruitment_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruitment_head.add_child(recruitment_fill)
	recruitment_head.add_child(UiKit.badge("Đang mở" if open_for_translation else "Đang tắt", UiKit.OK if open_for_translation else UiKit.MUTED, UiKit.OK_SOFT if open_for_translation else UiKit.PAPER_DEEP))
	recruitment_box.add_child(recruitment_head)
	if open_for_translation:
		recruitment_box.add_child(UiKit.label("Chia %d%% / %d%% / %d%% · %s" % [int(story.get("author_pct", 60)), int(story.get("translator_pct", 30)), int(story.get("platform_pct", 10)), AUTHOR_STORIES_DATA.language_name(str(story.get("translation_target_language", "en")))], 7, UiKit.MUTED))
	box.add_child(recruitment)

	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	var publish := UiKit.button("＋ Viết chương", true, 9)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 34)
	publish.pressed.connect(func() -> void: _open_publish(story_ref))
	actions.add_child(publish)
	var edit := UiKit.ghost_button("Sửa", 9)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 34)
	edit.pressed.connect(func() -> void: _open_edit(story_ref))
	actions.add_child(edit)
	var toggle_translation := UiKit.ghost_button("Tắt tuyển" if open_for_translation else "Bật tuyển", 8)
	toggle_translation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_translation.custom_minimum_size = Vector2(0, 34)
	toggle_translation.pressed.connect(func() -> void: _toggle_story_translation(story_ref))
	actions.add_child(toggle_translation)
	var status_action := UiKit.ghost_button("Chuyển Nháp / Đang ra", 8)
	status_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_action.custom_minimum_size = Vector2(0, 34)
	status_action.pressed.connect(func() -> void: _confirm_story_status_toggle(story_ref))
	actions.add_child(status_action)
	box.add_child(actions)
	var manage := UiKit.ghost_button("Chương %d · Quản lý tuyển dịch / đánh giá 3 ngày ›" % chapters.size(), 8)
	manage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manage.pressed.connect(func() -> void: _manage_story_translation(story_ref))
	box.add_child(manage)
	return card


func _manage_story_translation(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var hub_state: Dictionary = AuthorTranslationState.ensure(app.store, _author())
	var has_job := false
	for job in hub_state.get("jobs", []):
		if str(job.get("story_id", "")) == story_id:
			has_job = true
			break
	app.studio_section = "localization"
	app.show_studio()
	if has_job:
		return
	var hub := AuthorTranslationHub.new()
	hub.app = app
	hub.store = app.store
	hub.author = _author()
	hub.open_job_form(story_id)


func _toggle_story_translation(story: Dictionary) -> void:
	var result: Dictionary = AUTHOR_STORIES.toggle_translation(app.store, str(story.get("id", "")))
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể cập nhật trạng thái tuyển dịch.")))
		return
	app.show_studio()
	app.toast(str(result.get("message", "Đã cập nhật tuyển dịch.")))


func _confirm_story_status_toggle(story: Dictionary) -> void:
	if str(story.get("status", "")) == "Đang ra":
		var result: Dictionary = AUTHOR_STORIES.toggle_status(app.store, str(story.get("id", "")))
		app.show_studio()
		app.toast(str(result.get("status", "Đã chuyển sang bản nháp.")))
		return
	var sheet: Dictionary = app.open_sheet("Xuất bản truyện", 400.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var story_id := str(story.get("id", ""))
	var escrow: Dictionary = app.author_publish.escrow_for(story_id)
	var funded := not escrow.is_empty() and AuthorPublishTypes.is_active(str(escrow.get("status", "")))
	body.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 13, UiKit.INK, true))
	body.add_child(UiKit.wrap("Xuất bản kích hoạt Huy hiệu Tác giả và khóa 1.000 INK trong 90 ngày. Hoàn đủ nếu không vi phạm; quyền kiểm duyệt chuyển sang trạng thái khóa xung đột lợi ích.", 9, UiKit.MUTED))
	if not funded:
		body.add_child(_build_deposit_check_card({"story_id": story_id}, true, story))
	var rights := CheckBox.new()
	rights.text = "Tôi sở hữu hoặc có quyền sử dụng nội dung này."
	rights.button_pressed = bool(story.get("rights_confirmed", false))
	body.add_child(rights)
	var confirm := UiKit.button("Xác nhận xuất bản · khóa 1.000 INK", true, 9)
	confirm.pressed.connect(func() -> void:
		if not rights.button_pressed:
			app.toast("Cần xác nhận quyền tác giả trước khi xuất bản.")
			return
		if not funded:
			if float(app.wallet_state.available_leaf) + 0.000001 < AuthorPublishTypes.STORY_DEPOSIT_INK:
				app.toast("Cần đủ 1.000 INK để ký quỹ 90 ngày.")
				return
			var proof := AuthorPublishEngine.proof_payload(AuthorPublishTypes.ORIGIN_FIRST, "", "", "")
			var publish_result: Dictionary = app.author_publish.publish_story(story, proof)
			if not bool(publish_result.get("ok", false)):
				app.toast(str(publish_result.get("message", "Không thể khóa ký quỹ 1.000 INK.")))
				return
		app.store.update_story(story_id, {"status": "Đang ra", "rights_confirmed": true})
		app._close_sheets()
		app.show_studio()
		app.toast("Truyện đã chuyển sang Đang ra · ký quỹ 90 ngày đã ghi nhận.")
	)
	footer.add_child(confirm)


func _small_action(text: String, callback: Callable) -> Button:
	var button := UiKit.button(text, false, 9)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 31)
	button.clip_text = true
	button.pressed.connect(callback)
	return button


func _open_story_menu(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Quản lý truyện", 480.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(_menu_row("Sửa thông tin", "Tiêu đề, tóm tắt, trạng thái phát hành", func() -> void:
		app._close_sheets()
		_open_edit(story_ref)
	))
	box.add_child(_menu_row("Chương & giá khoá", "Danh sách chương, chương miễn phí", func() -> void:
		app._close_sheets()
		_open_chapters(story_ref)
	))
	box.add_child(_menu_row("Giá khoá chương", "Giá INK mở khoá từng chương", func() -> void:
		app._close_sheets()
		_open_pricing(story_ref)
	))
	box.add_child(_menu_row("Phiên bản ngôn ngữ", "Bản gốc và bản dịch cộng đồng", func() -> void:
		app._close_sheets()
		_open_languages(story_ref)
	))
	box.add_child(_menu_row("Dấu thời gian bản quyền", "Ghi hash nội dung lên Polygon PoS", func() -> void:
		app._close_sheets()
		app.studio_section = "community"
		app.show_studio()
	))
	box.add_child(_menu_row("Sao chép liên kết", "Chia sẻ truyện với người đọc", func() -> void:
		var link := "https://netchu.app/truyen/" + str(story_ref.get("slug", story_ref.get("id", "")))
		DisplayServer.clipboard_set(link)
		app.toast("Đã sao chép liên kết truyện")
	))


func _menu_row(title: String, sub: String, callback: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title, 11, UiKit.INK))
	text.add_child(UiKit.label(sub, 8, UiKit.MUTED))
	row.add_child(text)
	row.add_child(UiKit.label("›", 15, UiKit.MUTED))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	pad.add_child(row)
	MobileUi.ignore_mouse(pad)
	MobileUi.press(pad, callback)
	return pad


func _ok_button(text: String, font_size: int = 10) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiKit.ui_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_stylebox_override("normal", UiKit.box(UiKit.OK, 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("hover", UiKit.box(UiKit.OK.lightened(0.08), 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.OK.darkened(0.1), 9, UiKit.OK, 1, Vector4(12, 8, 12, 8)))
	button.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 9))
	button.add_theme_color_override("font_color", Color("#f8f4ec"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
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


func _build_localization() -> void:
	var hub := AuthorTranslationHub.new()
	hub.build(app, col)

func _author_loc_hero(ready: int, reviewing: int, posts: int) -> Control:
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.22), 1, Vector4(16, 13, 16, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_child(UiKit.tracked("QUẢN TRỊ BẢN DỊCH", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("3 LỚP THẨM ĐỊNH", UiKit.PINE, UiKit.GOLD_BRIGHT))
	box.add_child(top)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("CHỜ DUYỆT", str(ready)))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("ĐANG THẨM ĐỊNH", str(reviewing)))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("TIN TUYỂN", str(posts)))
	box.add_child(stats)
	box.add_child(UiKit.label("Bản ngữ chấm ẩn danh trước, tác giả phê duyệt cuối cùng.", 8, Color(0.97, 0.93, 0.86, 0.62)))
	return card


func _summary_card(item: Dictionary) -> Control:
	var tier := str(item.get("tier", "contributor"))
	var comments: Array = item.get("comments", [])
	var card := UiKit.panel(UiKit.SURFACE, 18, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.5), 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	top.add_child(UiKit.tracked("THẺ BÁO CÁO THẨM ĐỊNH", 7, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(_lang_chip(str(item.get("lang", "en"))))
	box.add_child(top)
	var title := UiKit.label(str(item.get("story_title", "")), 14, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var person := HBoxContainer.new()
	person.add_theme_constant_override("separation", 9)
	person.add_child(MobileUi.avatar(str(item.get("name", "")), UiKit.PINE_2, 38, 14))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	name_row.add_child(UiKit.label(str(item.get("name", "")), 12, UiKit.INK, true))
	if tier != "contributor":
		name_row.add_child(UiKit.badge(app.store.translator_tier_name(tier), UiKit.OK, UiKit.OK_SOFT))
	info.add_child(name_row)
	info.add_child(UiKit.label("%d truyện hoàn thành · bỏ dở %s%% · uy tín %d" % [int(item.get("completed", 0)), str(item.get("abandon_rate", 0.0)).replace(".", ","), int(item.get("reputation", 0))], 8, UiKit.MUTED))
	person.add_child(info)
	box.add_child(person)

	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 10)
	var score_box := VBoxContainer.new()
	score_box.add_theme_constant_override("separation", 0)
	score_box.add_child(UiKit.label(_score_text(float(item.get("community_score", 0.0))), 26, UiKit.INK, true))
	score_box.add_child(UiKit.label("/5 · %d/10 lượt hợp lệ" % int(item.get("review_count", 0)), 8, UiKit.MUTED))
	score_row.add_child(score_box)
	var criteria := VBoxContainer.new()
	criteria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	criteria.add_theme_constant_override("separation", 4)
	var values: Dictionary = item.get("criteria", {})
	criteria.add_child(_criteria_bar("Tự nhiên", float(values.get("natural", 0.0))))
	criteria.add_child(_criteria_bar("Sắc thái", float(values.get("voice", 0.0))))
	criteria.add_child(_criteria_bar("Thuật ngữ", float(values.get("glossary", 0.0))))
	score_row.add_child(criteria)
	box.add_child(score_row)

	var tech := HFlowContainer.new()
	var fraud: Dictionary = item.get("fraud", {})
	tech.add_theme_constant_override("h_separation", 5)
	tech.add_theme_constant_override("v_separation", 5)
	tech.add_child(UiKit.badge("Glossary %d%%" % int(item.get("glossary_pct", 0)), UiKit.OK if int(item.get("glossary_pct", 0)) >= 90 else UiKit.WARN_INK, UiKit.OK_SOFT if int(item.get("glossary_pct", 0)) >= 90 else UiKit.WARN_BG))
	tech.add_child(UiKit.badge("%d cảnh báo dịch máy" % int(item.get("machine_flags", 0)), UiKit.WARN_INK, UiKit.WARN_BG))
	tech.add_child(UiKit.badge("Viết tay %d phút" % int(round(float(fraud.get("typing_seconds", 0)) / 60.0)), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(tech)
	box.add_child(UiKit.label(str(item.get("machine_note", "")), 8, UiKit.MUTED))

	if not comments.is_empty():
		box.add_child(UiKit.vline(1, UiKit.LINE))
		box.add_child(UiKit.tracked("NHẬN XÉT TIÊU BIỂU · ĐÃ DỊCH SANG TIẾNG VIỆT", 6, UiKit.MUTED, 1))
		for i in mini(2, comments.size()):
			var comment: Dictionary = comments[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			row.add_child(UiKit.label("★".repeat(int(comment.get("stars", 5))), 8, UiKit.GOLD))
			var quote := UiKit.wrap("“%s”" % str(comment.get("vi", comment.get("en", ""))), 8, UiKit.INK_2)
			quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(quote)
			box.add_child(row)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var approve := _ok_button("Phê duyệt & cấp quyền", 10)
	approve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	approve.custom_minimum_size = Vector2(0, 36)
	var app_id := str(item.get("id", ""))
	approve.pressed.connect(func() -> void: _decide(app_id, true))
	actions.add_child(approve)
	var reject := UiKit.button("Từ chối", false, 10)
	reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reject.custom_minimum_size = Vector2(0, 36)
	reject.pressed.connect(func() -> void: _decide(app_id, false))
	actions.add_child(reject)
	box.add_child(actions)
	return card


func _criteria_bar(label_text: String, value: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name := UiKit.label(label_text, 8, UiKit.MUTED)
	name.custom_minimum_size = Vector2(56, 0)
	row.add_child(name)
	row.add_child(_bar(value, 5.0, UiKit.GOLD, 5))
	var number := UiKit.label(_score_text(value), 8, UiKit.INK_2)
	number.custom_minimum_size = Vector2(24, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	return row


func _score_text(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


func _decide(app_id: String, approve: bool) -> void:
	var result: Dictionary = app.store.translator_author_decision(app_id, approve)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa thể xử lý hồ sơ")))
		return
	app.show_studio()
	if approve:
		app.toast("Đã cấp quyền dịch · bản thử đã hợp nhất vào Chương 1")
	else:
		app.toast("Đã từ chối · ngôn ngữ mở lại cho ứng viên khác")


func _hiring_row(post: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	top.add_child(_lang_chip(str(post.get("code", "en"))))
	var title := UiKit.label(str(post.get("story_title", "")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(UiKit.badge(str(post.get("status", "Đang mở")), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(top)
	box.add_child(UiKit.label("Chia %d%% · %s · %d ứng viên" % [int(post.get("share", 20)), str(post.get("pace", "")), int(post.get("applicants", 0))], 8, UiKit.MUTED))
	var note := str(post.get("note", ""))
	if not note.is_empty():
		box.add_child(UiKit.wrap(note, 8, UiKit.INK_2))
	return card


func _published_row(item: Dictionary) -> Control:
	var row := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(_lang_chip(str(item.get("code", "en"))))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(str(item.get("story_title", "")), 11, UiKit.INK, true))
	text.add_child(UiKit.label("Dịch giả %s · %s" % [str(item.get("translator", "")), str(item.get("status", ""))], 8, UiKit.MUTED))
	box.add_child(text)
	if bool(item.get("merged", false)):
		box.add_child(UiKit.badge("Ch.1 đã hợp nhất", UiKit.OK, UiKit.OK_SOFT))
	return row


func _open_hiring() -> void:
	var stories := _my_stories()
	if stories.is_empty():
		app.toast("Cần ít nhất một truyện để đăng tin tuyển")
		return
	var sheet: Dictionary = app.open_sheet("Đăng tin tuyển dịch", 640.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(UiKit.wrap("Tin tuyển hiển thị trên trang truyện. Dịch giả nộp hồ sơ và bản dịch thử; bạn nhận Thẻ thẩm định sau khi hội đồng bản ngữ chấm.", 9, UiKit.MUTED))
	var story_options: Array = []
	for story in stories:
		story_options.append([str(story.get("id", "")), str(story.get("title", ""))])
	var form := {"story": str(stories[0].get("id", "")), "code": "en", "share": "30%", "pace": "2 chương/tuần"}
	box.add_child(_choice_row("Bộ truyện", story_options, form["story"], func(value: String) -> void: form["story"] = value))
	box.add_child(_choice_row("Ngôn ngữ cần dịch", [["en", "English"], ["ja", "日本語"], ["ko", "한국어"], ["es", "Español"], ["fr", "Français"], ["zh", "中文"]], form["code"], func(value: String) -> void: form["code"] = value))
	box.add_child(_choice_row("Chia doanh thu cho dịch giả", [["20%", "20%"], ["25%", "25%"], ["30%", "30%"], ["35%", "35%"]], form["share"], func(value: String) -> void: form["share"] = value))
	box.add_child(_choice_row("Nhịp ra chương", [["1 chương/tuần", "1 chương/tuần"], ["2 chương/tuần", "2 chương/tuần"], ["3 chương/tuần", "3 chương/tuần"]], form["pace"], func(value: String) -> void: form["pace"] = value))
	box.add_child(_field_label("Ghi chú văn phong & thuật ngữ"))
	var note := _text_area("", 88, "Giọng kể, cách xưng hô, tên riêng cần giữ...")
	box.add_child(note)
	var submit := UiKit.button("Đăng tin tuyển", true, 11)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.pressed.connect(func() -> void:
		var share := int(str(form["share"]).replace("%", ""))
		var result: Dictionary = app.store.translator_create_hiring(str(form["story"]), str(form["code"]), share, str(form["pace"]), note.text.strip_edges())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Chưa đăng được tin tuyển")))
			return
		app._close_sheets()
		app.show_studio()
		app.toast("Đã đăng tin tuyển %s · chia %d%%" % [str(LANG_NAMES.get(str(form["code"]), str(form["code"]))).to_upper(), share])
	)
	footer.add_child(submit)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _build_localization_legacy() -> void:
	var projects := _projects()
	var pending := _pending_requests()
	var approved := 0
	for req in translator_requests:
		if str(req.get("status", "")) == "approved":
			approved += 1
	col.add_child(_section_head("Trung tâm dịch thuật", "%d dự án · %d hồ sơ chờ duyệt · %d bản dịch đang chạy" % [projects.size(), pending, _lang_total() - _my_stories().size()], "＋ Mời dịch giả", _open_invite))
	col.add_child(_loc_hero(projects.size(), pending))
	col.add_child(_sub_head("Duyệt dịch giả", "", Callable(), pending))
	col.add_child(_filter_row([
		["pending", "Chờ duyệt %d" % pending],
		["approved", "Đã duyệt %d" % approved],
		["rejected", "Đã từ chối"]
	], loc_filter, func(key: String) -> void:
		loc_filter = key
		app.show_studio()
	))
	var shown := 0
	for i in translator_requests.size():
		var req: Dictionary = translator_requests[i]
		if str(req.get("status", "pending")) != loc_filter:
			continue
		shown += 1
		col.add_child(_request_card(req, i))
	if shown == 0:
		col.add_child(UiKit.wrap("Không có hồ sơ trong mục này.", 9, UiKit.MUTED))
	col.add_child(_sub_head("Dự án bản dịch", "", Callable(), projects.size()))
	for project in projects:
		col.add_child(_project_card(project))
	col.add_child(UiKit.wrap("Dịch giả nhận phần chia trên mỗi lượt mở khoá bản dịch, tự động ghi nhận on-chain theo tỷ lệ dự án.", 9, UiKit.MUTED))


func _loc_hero(project_count: int, pending: int) -> Control:
	var total_share := int(round(float(_revenue()) * 0.18))
	var projects := _projects()
	var average := 0
	for project in projects:
		average += int(project.get("progress", 0))
	if not projects.is_empty():
		average = int(round(float(average) / float(projects.size())))
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.22), 1, Vector4(16, 13, 16, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_child(UiKit.tracked("SỨC KHỎE DỊCH THUẬT", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("Đa ngôn ngữ", UiKit.PINE, UiKit.GOLD_BRIGHT))
	box.add_child(top)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("DỰ ÁN", str(project_count)))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("CHỜ DUYỆT", str(pending)))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("CHIA DỊCH GIẢ", UiKit.money(total_share)))
	box.add_child(stats)
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("Tiến độ dịch tổng", 8, Color(0.97, 0.93, 0.86, 0.6)))
	var lfill := Control.new()
	lfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(lfill)
	line.add_child(UiKit.label("%d%%" % average, 9, UiKit.GOLD_BRIGHT))
	box.add_child(line)
	box.add_child(_bar(float(average), 100.0, UiKit.GOLD_BRIGHT, 6, Color(1, 1, 1, 0.16)))
	return card


func _request_card(req: Dictionary, index: int) -> Control:
	var status := str(req.get("status", "pending"))
	var translator_name := str(req.get("name", ""))
	var colors := [UiKit.ACCENT, UiKit.PINE_2, UiKit.GOLD]
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(MobileUi.avatar(translator_name, colors[index % colors.size()], 36, 13))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_row.add_child(UiKit.label(translator_name, 12, UiKit.INK, true))
	var quality := ("%.1f" % float(req.get("quality", 0.0))).replace(".", ",")
	name_row.add_child(UiKit.label("★ " + quality, 8, UiKit.GOLD))
	info.add_child(name_row)
	var meta := UiKit.label("%s → %s · %d chương mẫu" % [
		str(LANG_NAMES.get(str(req.get("from", "vi")).to_lower(), str(req.get("from", "VI")))),
		str(LANG_NAMES.get(str(req.get("to", "en")).to_lower(), str(req.get("to", "EN")))),
		int(req.get("chapters", 0))
	], 8, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta)
	top.add_child(info)
	var fg := UiKit.WARN_INK
	var bg := UiKit.WARN_BG
	var text := "Chờ duyệt"
	if status == "approved":
		fg = UiKit.OK
		bg = UiKit.OK_SOFT
		text = "Đã duyệt"
	elif status == "rejected":
		fg = UiKit.MUTED
		bg = UiKit.PAPER_DEEP
		text = "Đã từ chối"
	top.add_child(UiKit.badge(text, fg, bg))
	box.add_child(top)

	if status == "pending":
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 7)
		var approve := _ok_button("Duyệt dịch giả", 10)
		approve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		approve.custom_minimum_size = Vector2(0, 34)
		var req_id := str(req.get("id", ""))
		approve.pressed.connect(func() -> void: _review_request(req_id, "approved"))
		actions.add_child(approve)
		var reject := UiKit.button("Từ chối", false, 10)
		reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reject.custom_minimum_size = Vector2(0, 34)
		reject.pressed.connect(func() -> void: _review_request(req_id, "rejected"))
		actions.add_child(reject)
		box.add_child(actions)
	elif status == "approved":
		var note := HBoxContainer.new()
		note.add_theme_constant_override("separation", 6)
		note.add_child(UiKit.dot(UiKit.OK, 6))
		note.add_child(UiKit.label("Đủ điều kiện nhận chia doanh thu · thanh toán theo kỳ", 8, UiKit.MUTED))
		box.add_child(note)
	else:
		box.add_child(UiKit.label("Hồ sơ đã đóng · có thể mời lại sau 30 ngày", 8, UiKit.MUTED))
	return card


func _review_request(req_id: String, status: String) -> void:
	for req in translator_requests:
		if str(req.get("id", "")) == req_id:
			req["status"] = status
	if status == "approved":
		loc_filter = "approved"
	app.show_studio()
	app.toast("Đã duyệt dịch giả" if status == "approved" else "Đã từ chối hồ sơ dịch giả")


func _project_card(project: Dictionary) -> Control:
	var story: Dictionary = project.get("story", {})
	var split := _split_of(project)
	var progress := int(project.get("progress", 0))
	var total: int = app.store.chapters_of(str(story.get("id", ""))).size()
	var approved := int(round(float(progress) / 100.0 * float(total)))
	var project_ref := project
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_lang_chip(str(project.get("code", "en"))))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s" % [str(project.get("name", "")), str(project.get("translator", ""))], 8, UiKit.MUTED))
	top.add_child(info)
	var status := str(project.get("status", "Đang dịch"))
	top.add_child(UiKit.badge(status, UiKit.OK if progress >= 100 else UiKit.GOLD, UiKit.OK_SOFT if progress >= 100 else UiKit.WARN_BG))
	box.add_child(top)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(UiKit.label("%d%%" % progress, 8, UiKit.INK_2))
	line.add_child(_bar(float(progress), 100.0, UiKit.OK if progress >= 100 else UiKit.ACCENT, 5))
	line.add_child(UiKit.label("%d/%d chương" % [approved, total], 8, UiKit.MUTED))
	box.add_child(line)

	var split_bar := SplitBar.new()
	split_bar.custom_minimum_size = Vector2(0, 6)
	split_bar.setup([
		{"weight": float(split[0]), "color": UiKit.ACCENT},
		{"weight": float(split[1]), "color": UiKit.OK},
		{"weight": 10.0, "color": UiKit.GOLD}
	])
	box.add_child(split_bar)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 5)
	legend.add_child(UiKit.dot(UiKit.ACCENT, 6))
	legend.add_child(UiKit.label("Tác giả %d%%" % int(split[0]), 8, UiKit.MUTED))
	legend.add_child(UiKit.dot(UiKit.OK, 6))
	legend.add_child(UiKit.label("Dịch giả %d%%" % int(split[1]), 8, UiKit.MUTED))
	legend.add_child(UiKit.dot(UiKit.GOLD, 6))
	legend.add_child(UiKit.label("Nền tảng 10%%", 8, UiKit.MUTED))
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(legend)
	var ratio := UiKit.ghost_button("Tỷ lệ chia", 9)
	ratio.custom_minimum_size = Vector2(0, 28)
	ratio.pressed.connect(func() -> void: _open_split(project_ref))
	bottom.add_child(ratio)
	var chapters := UiKit.ghost_button("Chương dịch", 9)
	chapters.custom_minimum_size = Vector2(0, 28)
	chapters.pressed.connect(func() -> void: _open_translation_chapters(project_ref))
	bottom.add_child(chapters)
	box.add_child(bottom)
	return card


func _build_finance() -> void:
	col.add_child(_section_head("Tài chính & ví", "Kỳ 15/11 đang xử lý · giải ngân 2 kỳ mỗi tháng", "Sao kê", _open_ledger_sheet))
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
	box.add_child(UiKit.tracked("SỐ DƯ KHẢ DỤNG · CÓ THỂ RÚT", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label(UiKit.money(_holding()), 32, UiKit.CREAM, true))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 18)
	meta.add_child(_hero_meta("CHỜ CHỐT", UiKit.money(_pending_amount()), UiKit.GOLD_BRIGHT))
	meta.add_child(_hero_meta("ĐÃ NHẬN", UiKit.money(_paid_amount()), Color(0.97, 0.93, 0.86, 0.7)))
	var mfill := Control.new()
	mfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mfill)
	meta.add_child(_hero_meta("VÍ", "INK", UiKit.CREAM))
	box.add_child(meta)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var payout := UiKit.cream_button("Giải ngân", 11)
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
	box.add_child(UiKit.label("90% mỗi chương gốc về ví tác giả · giữ 10 ngày chống khiếu nại.", 7, Color(0.97, 0.93, 0.86, 0.5)))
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
	var address_text := WALLET_ADDRESS.substr(0, 6) + "…" + WALLET_ADDRESS.substr(WALLET_ADDRESS.length() - 4, 4)
	info.add_child(UiKit.label(address_text, 11, UiKit.INK))
	info.add_child(UiKit.label("INK · Polygon PoS", 8, UiKit.MUTED))
	row.add_child(info)
	row.add_child(UiKit.badge("Đã KYC ✓", UiKit.OK, UiKit.OK_SOFT))
	var copy := UiKit.ghost_button("Sao chép", 9)
	copy.custom_minimum_size = Vector2(0, 30)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(WALLET_ADDRESS)
		app.toast("Đã sao chép địa chỉ ví")
	)
	row.add_child(copy)
	return card


func _payout_timeline() -> Control:
	var paid := _paid_amount()
	var pending := _pending_amount()
	var rows := [
		{"date": "01/11", "amount": UiKit.money(paid), "status": "Đã chuyển", "tone": UiKit.OK},
		{"date": "15/11", "amount": UiKit.money(pending), "status": "Đang xử lý", "tone": UiKit.GOLD},
		{"date": "01/12", "amount": "Dự kiến " + UiKit.money(maxi(_holding(), pending)), "status": "Sắp tới", "tone": UiKit.MUTED}
	]
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Kỳ giải ngân", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge("2 kỳ / tháng", UiKit.MUTED, UiKit.PAPER_DEEP))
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
		var period := UiKit.label("Kỳ %s" % str(item.get("date", "")), 10, UiKit.INK)
		period.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_row.add_child(period)
		line_row.add_child(UiKit.badge(str(item.get("status", "")), tone, _tone_soft(tone)))
		content.add_child(line_row)
		content.add_child(UiKit.label(str(item.get("amount", "")), 9, UiKit.MUTED))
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


func _build_community() -> void:
	var community_stats: Dictionary = COMMUNITY_STATE.stats()
	var stamped := 0
	for story in _my_stories():
		if bool(_stamp_for(story).get("verified", false)):
			stamped += 1
	col.add_child(_section_head("Cộng đồng độc giả", "%d mục chưa phản hồi · %d/%d truyện đã ghi dấu on-chain" % [int(community_stats.get("unanswered", 0)), stamped, _my_stories().size()]))
	col.add_child(_community_stats_strip())
	col.add_child(_community_filter_bar())
	col.add_child(_quick_announcement_composer())
	col.add_child(_community_discussion_feed())
	col.add_child(_glossary_feedback_panel())
	col.add_child(_ip_hero(stamped))
	col.add_child(_sub_head("Bình chọn cốt truyện", "＋ Bình chọn mới", _open_new_poll))
	col.add_child(_poll_card(_seed_poll()))
	for poll in extra_polls:
		col.add_child(_poll_card(poll))
	col.add_child(_sub_head("Bản quyền on-chain", "", Callable(), _my_stories().size()))
	for story in _my_stories():
		col.add_child(_stamp_card(story))
	col.add_child(UiKit.wrap("Dấu thời gian ghi hash nội dung lên Polygon PoS, xác minh công khai mà không lộ bản thảo.", 9, UiKit.MUTED))


func _community_stats_strip() -> Control:
	var stats: Dictionary = COMMUNITY_STATE.stats()
	var grid := GridContainer.new()
	grid.columns = 2 if get_viewport_rect().size.x >= 900.0 else 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(_community_stat_tile("THEO DÕI MỚI", "+%s" % UiKit.group_int(int(stats.get("new_followers", 0))), "so với tuần trước", UiKit.OK))
	grid.add_child(_community_stat_tile("THẢO LUẬN MỚI", str(stats.get("discussions", 0)), "trong kỳ lọc", UiKit.ACCENT))
	var unanswered := _community_stat_tile("CHƯA TRẢ LỜI", str(stats.get("unanswered", 0)), "mục cần xử lý", UiKit.WARN_INK)
	var action := UiKit.ghost_button("Xử lý ›", 8)
	action.add_theme_color_override("font_color", UiKit.ACCENT)
	action.pressed.connect(func() -> void:
		COMMUNITY_STATE.feed_tab = "unanswered"
		app.show_studio()
	)
	(unanswered.get_child(0) as VBoxContainer).add_child(action)
	grid.add_child(unanswered)
	grid.add_child(_community_stat_tile("TƯƠNG TÁC", UiKit.group_int(int(stats.get("announcement_engagement", 0))), "thông báo · thích + phản hồi", UiKit.GOLD))
	return grid


func _community_stat_tile(title_text: String, value_text: String, detail_text: String, tone: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var title := UiKit.tracked(title_text, 7, UiKit.MUTED, 1)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(title)
	box.add_child(UiKit.label(value_text, 19, tone, true))
	var detail := UiKit.label(detail_text, 8, UiKit.MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	return card


func _community_select_row(label_text: String, options: Array, current: String, on_pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	box.add_child(UiKit.label(label_text, 10, UiKit.MUTED))
	var selector := OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.custom_minimum_size = Vector2(0, 36)
	selector.add_theme_font_override("font", UiKit.ui_font())
	selector.add_theme_font_size_override("font_size", 9)
	selector.add_theme_color_override("font_color", UiKit.INK)
	selector.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE_STRONG, 1, Vector4(10, 5, 10, 5)))
	selector.add_theme_stylebox_override("hover", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(10, 5, 10, 5)))
	for index in options.size():
		var option: Array = options[index]
		selector.add_item(str(option[1]))
		if str(option[0]) == current:
			selector.select(index)
	selector.item_selected.connect(func(index: int) -> void:
		if index >= 0 and index < options.size():
			on_pick.call(str(options[index][0]))
	)
	box.add_child(selector)
	return box


func _community_filter_bar() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var reset_label := ""
	var reset_callback := Callable()
	if _community_has_filters():
		reset_label = "Đặt lại"
		reset_callback = func() -> void:
			COMMUNITY_STATE.story_filter = "all"
			COMMUNITY_STATE.language_filter = "all"
			COMMUNITY_STATE.kind_filter = "all"
			COMMUNITY_STATE.search_query = ""
			app.show_studio()
	box.add_child(_section_head("Lọc cộng đồng", "Tác phẩm · ngôn ngữ · loại nội dung", reset_label, reset_callback))
	var story_options: Array = [["all", "Tất cả tác phẩm"]]
	for story in _my_stories():
		story_options.append([str(story.get("id", "")), str(story.get("title", "Tác phẩm"))])
	box.add_child(_community_select_row("Tác phẩm", story_options, COMMUNITY_STATE.story_filter, func(key: String) -> void:
		COMMUNITY_STATE.story_filter = key
		app.show_studio()
	))
	box.add_child(_community_select_row("Ngôn ngữ", [["all", "Tất cả"], ["original", "Bản gốc"], ["vi", "Tiếng Việt"], ["en", "Tiếng Anh"]], COMMUNITY_STATE.language_filter, func(key: String) -> void:
		COMMUNITY_STATE.language_filter = key
		app.show_studio()
	))
	box.add_child(_community_select_row("Loại nội dung", [["all", "Tất cả"], ["announcement", "Thông báo"], ["chapter", "Bình luận chương"], ["discussion", "Thảo luận"]], COMMUNITY_STATE.kind_filter, func(key: String) -> void:
		COMMUNITY_STATE.kind_filter = key
		app.show_studio()
	))
	var search_row := VBoxContainer.new()
	search_row.add_theme_constant_override("separation", 5)
	var search := _line_edit(COMMUNITY_STATE.search_query)
	search.placeholder_text = "Tìm nội dung hoặc tên người dùng…"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_submitted.connect(func(value: String) -> void:
		COMMUNITY_STATE.search_query = value
		app.show_studio()
	)
	search_row.add_child(search)
	var search_button := UiKit.button("Tìm trong cộng đồng", false, 9)
	search_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_button.pressed.connect(func() -> void:
		COMMUNITY_STATE.search_query = search.text
		app.show_studio()
	)
	search_row.add_child(search_button)
	box.add_child(search_row)
	return card


func _community_has_filters() -> bool:
	return COMMUNITY_STATE.story_filter != "all" or COMMUNITY_STATE.language_filter != "all" or COMMUNITY_STATE.kind_filter != "all" or not COMMUNITY_STATE.search_query.is_empty()


func _quick_announcement_composer() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 17, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.28), 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(_section_head("Thông báo nhanh", "Lịch ra chương · bản dịch · thuật ngữ · INK"))
	box.add_child(_community_select_row("Mẫu thông báo", [["Lịch ra chương", "Lịch ra chương"], ["Cập nhật bản dịch", "Cập nhật bản dịch"], ["Ghi chú thuật ngữ", "Ghi chú thuật ngữ"], ["Giao lưu độc giả", "Giao lưu độc giả"]], COMMUNITY_STATE.announcement_tag, func(key: String) -> void:
		COMMUNITY_STATE.announcement_tag = key
		app.show_studio()
	))
	var story_options: Array = [["all", "Tất cả tác phẩm"]]
	for story in _my_stories():
		story_options.append([str(story.get("id", "")), str(story.get("title", "Tác phẩm"))])
	box.add_child(_community_select_row("Gắn với", story_options, COMMUNITY_STATE.announcement_story, func(key: String) -> void:
		COMMUNITY_STATE.announcement_story = key
		app.show_studio()
	))
	box.add_child(_community_select_row("Đối tượng độc giả", [["all", "Tất cả độc giả"], ["vi", "Tiếng Việt"], ["en", "Tiếng Anh"]], COMMUNITY_STATE.announcement_language, func(key: String) -> void:
		COMMUNITY_STATE.announcement_language = key
		app.show_studio()
	))
	var body := _text_area(COMMUNITY_STATE.announcement_draft, 76, "Chia sẻ lịch chương mới, tiến độ dịch hoặc lưu ý thuật ngữ…")
	var counter := UiKit.label("%d/500 ký tự" % COMMUNITY_STATE.announcement_draft.length(), 8, UiKit.MUTED)
	body.text_changed.connect(func() -> void:
		if body.text.length() > 500:
			body.set_block_signals(true)
			body.text = body.text.substr(0, 500)
			body.set_block_signals(false)
		COMMUNITY_STATE.announcement_draft = body.text
		counter.text = "%d/500 ký tự" % body.text.length()
	)
	box.add_child(body)
	var footer := HBoxContainer.new()
	var hint := UiKit.label("Thông báo sẽ được ghim nổi bật.", 8, UiKit.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	footer.add_child(counter)
	box.add_child(footer)
	var post_button := UiKit.button("Đăng thông báo", true, 10)
	post_button.pressed.connect(func() -> void:
		var result: Dictionary = COMMUNITY_STATE.add_announcement(COMMUNITY_STATE.announcement_draft, _my_stories())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể đăng thông báo.")))
			return
		app.show_studio()
		app.toast("Thông báo đã đăng và được ghim lên đầu luồng.")
	)
	box.add_child(post_button)
	return card


func _community_discussion_feed() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var unanswered_count: int = COMMUNITY_STATE.visible_posts("unanswered").size()
	var feed_options := [
		["unanswered", "Chưa trả lời · %d" % unanswered_count],
		["all", "Tất cả thảo luận"],
		["mine", "Thông báo của tôi"],
		["pinned", "Đã ghim"]
	]
	box.add_child(_section_head("Luồng cộng đồng", "%d mục đang hiển thị" % COMMUNITY_STATE.visible_posts().size()))
	box.add_child(_community_select_row("Ưu tiên xử lý", feed_options, COMMUNITY_STATE.feed_tab, func(key: String) -> void:
		COMMUNITY_STATE.feed_tab = key
		app.show_studio()
	))
	if not COMMUNITY_STATE.last_hidden_id.is_empty():
		var undo := UiKit.panel(UiKit.OK_SOFT, 10, Color(0, 0, 0, 0), 0, Vector4(9, 6, 9, 6))
		var undo_row := HBoxContainer.new()
		var undo_text := UiKit.label("Đã ẩn nội dung khỏi luồng.", 8, UiKit.OK)
		undo_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		undo_row.add_child(undo_text)
		var undo_button := UiKit.ghost_button("Hoàn tác", 8)
		undo_button.pressed.connect(func() -> void:
			COMMUNITY_STATE.restore_last_hidden()
			app.show_studio()
			app.toast("Đã khôi phục nội dung vào luồng.")
		)
		undo_row.add_child(undo_button)
		undo.add_child(undo_row)
		box.add_child(undo)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	box.add_child(list)
	var posts: Array = COMMUNITY_STATE.visible_posts()
	if posts.is_empty():
		list.add_child(UiKit.wrap("Không có nội dung phù hợp. Thử đổi bộ lọc hoặc từ khóa tìm kiếm.", 9, UiKit.MUTED))
	else:
		for index in posts.size():
			list.add_child(_discussion_card(posts[index], index))
	return card


func _ip_hero(stamped: int) -> Control:
	var stories := _my_stories()
	var total := stories.size()
	var remaining := maxi(0, total - stamped)
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.32), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 11)
	var seal := UiKit.panel(UiKit.PINE, 12, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(42, 42)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var seal_label := UiKit.label("✓", 16, UiKit.GOLD_BRIGHT, true)
	seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(seal_label)
	top.add_child(seal)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	text.add_child(UiKit.tracked("BẢN QUYỀN NỘI DUNG", 7, UiKit.OK, 1))
	text.add_child(UiKit.label("%d/%d truyện đã ghi dấu thời gian" % [stamped, total], 14, UiKit.INK, true))
	text.add_child(UiKit.label("Polygon PoS · xác minh công khai, không lộ bản thảo", 8, UiKit.MUTED))
	top.add_child(text)
	box.add_child(top)
	box.add_child(_bar(float(stamped), float(maxi(1, total)), UiKit.OK, 6))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	if remaining > 0:
		var stamp := _ok_button("Ghi dấu %d truyện còn lại" % remaining, 10)
		stamp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stamp.custom_minimum_size = Vector2(0, 34)
		stamp.pressed.connect(func() -> void:
			for story in _my_stories():
				if not bool(_stamp_for(story).get("verified", false)):
					_stamp_story(story)
					return
		)
		actions.add_child(stamp)
	else:
		var ok := UiKit.panel(UiKit.OK_SOFT, 999, Color(0, 0, 0, 0), 0, Vector4(10, 5, 10, 5))
		ok.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		ok.add_child(UiKit.label("✓ Đã bảo vệ toàn bộ tác phẩm", 9, UiKit.OK))
		actions.add_child(ok)
	var scan := UiKit.ghost_button("Quét đạo văn", 9)
	scan.custom_minimum_size = Vector2(0, 34)
	scan.pressed.connect(_open_scan)
	actions.add_child(scan)
	box.add_child(actions)
	return card


func _discussion_card(post: Dictionary, index: int) -> Control:
	var post_id := str(post.get("id", ""))
	var kind := str(post.get("kind", "discussion"))
	var is_announcement := kind == "announcement"
	var role := str(post.get("role", "Độc giả"))
	var display_name := "Góp ý bản địa ẩn danh" if role == "anonymous" else str(post.get("name", "Độc giả"))
	var colors := [UiKit.ACCENT, UiKit.PINE_2, UiKit.GOLD, UiKit.OK]
	var card := UiKit.panel(UiKit.SURFACE if not is_announcement else UiKit.PAPER_2, 15, UiKit.ACCENT if is_announcement else UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var avatar_text := "Ẩ" if role == "anonymous" else display_name
	var avatar := MobileUi.avatar(avatar_text, colors[index % colors.size()], 31, 11)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(avatar)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 4)
	row.add_child(main)
	var head := VBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 2)
	var name_label := UiKit.label(display_name, 10, UiKit.INK, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(name_label)
	var role_tone := UiKit.GOLD if role == "Dịch giả" else (UiKit.ACCENT if role == "anonymous" else UiKit.PINE_2)
	head.add_child(UiKit.badge("Phản hồi bản địa ẩn danh" if role == "anonymous" else role, role_tone, UiKit.WARN_BG if role == "Dịch giả" else (UiKit.ACCENT_SOFT if role == "anonymous" else UiKit.PAPER_DEEP)))
	if is_announcement:
		head.add_child(UiKit.badge("Thông báo tác giả", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	if bool(post.get("pinned", false)):
		head.add_child(UiKit.badge("Đã ghim", UiKit.GOLD, UiKit.WARN_BG))
	main.add_child(head)
	var meta := UiKit.label("%s%s · %s · %s" % [
		str(post.get("story", "Tác phẩm")),
		(" · Chương %d" % int(post.get("chapter", 0))) if int(post.get("chapter", 0)) > 0 else "",
		str(post.get("language_name", "Tiếng Việt")), str(post.get("time", "mới đây"))
	], 7, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.add_child(meta)
	if is_announcement and not str(post.get("tag", "")).is_empty():
		main.add_child(_mini_chip(str(post.get("tag", "")), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	main.add_child(UiKit.wrap(str(post.get("text", "")), 9, UiKit.INK_2))
	var responses: Array = post.get("replies", [])
	var author_replied := false
	for response in responses:
		var responder := str(response.get("by", "Độc giả"))
		if responder == "Tác giả":
			author_replied = true
		var reply_box := UiKit.panel(UiKit.ACCENT_SOFT if responder == "Tác giả" else UiKit.PAPER_2, 9, Color(0, 0, 0, 0), 0, Vector4(8, 6, 8, 6))
		reply_box.add_child(UiKit.wrap("%s · %s" % [responder, str(response.get("text", ""))], 8, UiKit.INK_2))
		main.add_child(reply_box)
	if author_replied:
		main.add_child(_mini_chip("Tác giả đã phản hồi", UiKit.OK, UiKit.OK_SOFT))
	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 2)
	actions.add_child(UiKit.label("♡ %d" % int(post.get("likes", 0)), 8, UiKit.MUTED))
	var reply_button := UiKit.ghost_button("Trả lời", 8)
	reply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reply_button.pressed.connect(func() -> void:
		COMMUNITY_STATE.replying_id = "" if COMMUNITY_STATE.replying_id == post_id else post_id
		COMMUNITY_STATE.reply_draft = ""
		app.show_studio()
	)
	actions.add_child(reply_button)
	var pin_button := UiKit.ghost_button("Bỏ ghim" if bool(post.get("pinned", false)) else "Ghim", 8)
	pin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pin_button.pressed.connect(func() -> void:
		COMMUNITY_STATE.toggle_pin(post_id)
		app.show_studio()
		app.toast("Đã cập nhật trạng thái ghim.")
	)
	actions.add_child(pin_button)
	var hide_button := UiKit.ghost_button("Ẩn / báo cáo", 8)
	hide_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hide_button.add_theme_color_override("font_color", UiKit.WARN_INK)
	hide_button.pressed.connect(func() -> void: _confirm_community_hide(post_id))
	actions.add_child(hide_button)
	main.add_child(actions)
	if COMMUNITY_STATE.replying_id == post_id:
		var reply_area := _text_area(COMMUNITY_STATE.reply_draft, 68, "Viết phản hồi công khai, tôn trọng…")
		reply_area.text_changed.connect(func() -> void:
			if reply_area.text.length() > 500:
				reply_area.set_block_signals(true)
				reply_area.text = reply_area.text.substr(0, 500)
				reply_area.set_block_signals(false)
			COMMUNITY_STATE.reply_draft = reply_area.text
		)
		main.add_child(reply_area)
		var send := UiKit.button("Gửi phản hồi", true, 8)
		send.pressed.connect(func() -> void:
			var result: Dictionary = COMMUNITY_STATE.add_reply(post_id, COMMUNITY_STATE.reply_draft)
			if not bool(result.get("ok", false)):
				app.toast(str(result.get("message", "Không thể gửi phản hồi.")))
				return
			COMMUNITY_STATE.replying_id = ""
			COMMUNITY_STATE.reply_draft = ""
			app.show_studio()
			app.toast("Đã phản hồi trong luồng thảo luận.")
		)
		main.add_child(send)
	return card


func _confirm_community_hide(post_id: String) -> void:
	var sheet: Dictionary = app.open_sheet("Ẩn nội dung khỏi cộng đồng", 300.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Nội dung sẽ được ẩn khỏi luồng tác giả. Nếu là spam hoặc vi phạm, hành động này ghi nhận báo cáo trong bản mô phỏng.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.text = "Giữ lại"
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var confirm: Button = actions["save"]
	confirm.text = "Ẩn nội dung"
	confirm.pressed.connect(func() -> void:
		COMMUNITY_STATE.hide_post(post_id)
		app._close_sheets()
		app.show_studio()
		app.toast("Đã ẩn nội dung. Bạn có thể hoàn tác ngay trong luồng.")
	)
	_sheet_footer(sheet).add_child(actions["row"])


func _glossary_feedback_panel() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(_section_head("Góp ý thuật ngữ & ngữ cảnh", "Ghi nhận để đồng bộ cách dịch"))
	var add_note := UiKit.ghost_button("＋ Thêm ghi chú thuật ngữ", 9)
	add_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_note.pressed.connect(_open_glossary_note)
	box.add_child(add_note)
	var items: Array = COMMUNITY_STATE.glossary_items()
	var visible_count := 0
	for item in items:
		if str(item.get("status", "")) == "ignored":
			continue
		visible_count += 1
		var term_card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
		var term_box := VBoxContainer.new()
		term_box.add_theme_constant_override("separation", 4)
		term_card.add_child(term_box)
		var term_title := UiKit.label("%s → %s" % [str(item.get("source", "")), str(item.get("proposal", ""))], 10, UiKit.INK, true)
		term_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		term_box.add_child(term_title)
		term_box.add_child(UiKit.label("%s · %s" % [str(item.get("story", "Tác phẩm")), str(item.get("context", ""))], 8, UiKit.MUTED))
		term_box.add_child(UiKit.label("Góp ý từ %s" % str(item.get("from", "Độc giả")), 8, UiKit.ACCENT))
		var status := str(item.get("status", "pending"))
		if status == "saved":
			term_box.add_child(_mini_chip("Đã áp dụng · đã lưu vào bảng thuật ngữ", UiKit.OK, UiKit.OK_SOFT))
		elif status == "acknowledged":
			term_box.add_child(_mini_chip("Đã ghi nhận", UiKit.GOLD, UiKit.WARN_BG))
			var term_id := str(item.get("id", ""))
			var save_acknowledged := UiKit.button("Chấp nhận & lưu thuật ngữ", true, 8)
			save_acknowledged.pressed.connect(func() -> void:
				if not _commit_glossary_term(COMMUNITY_STATE.glossary_item(term_id)):
					return
				app.show_studio()
				app.toast("Thuật ngữ đã lưu để đồng bộ với dịch giả.")
			)
			term_box.add_child(save_acknowledged)
		else:
			var actions := VBoxContainer.new()
			actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			actions.add_theme_constant_override("separation", 3)
			var term_id := str(item.get("id", ""))
			var acknowledge := UiKit.ghost_button("Đánh dấu đã ghi nhận", 8)
			acknowledge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acknowledge.pressed.connect(func() -> void:
				COMMUNITY_STATE.update_glossary(term_id, "acknowledged")
				app.show_studio()
				app.toast("Đã ghi nhận góp ý thuật ngữ.")
			)
			actions.add_child(acknowledge)
			var save := UiKit.button("Chấp nhận & lưu thuật ngữ", true, 8)
			save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			save.pressed.connect(func() -> void:
				if not _commit_glossary_term(COMMUNITY_STATE.glossary_item(term_id)):
					return
				app.show_studio()
				app.toast("Thuật ngữ đã lưu để đồng bộ với dịch giả.")
			)
			actions.add_child(save)
			var ignore := UiKit.ghost_button("Bỏ qua", 8)
			ignore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ignore.pressed.connect(func() -> void:
				COMMUNITY_STATE.update_glossary(term_id, "ignored")
				app.show_studio()
			)
			actions.add_child(ignore)
			term_box.add_child(actions)
		box.add_child(term_card)
	if visible_count == 0:
		box.add_child(UiKit.wrap("Chưa có góp ý thuật ngữ nào. Bạn có thể thêm ghi chú để đồng bộ với dịch giả.", 9, UiKit.MUTED))
	return card


func _open_glossary_note() -> void:
	var sheet: Dictionary = app.open_sheet("Thêm ghi chú thuật ngữ", 470.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Ghi chú này được thêm vào bảng thuật ngữ truyện để dịch giả tham khảo.", 9, UiKit.MUTED))
	box.add_child(_field_label("Tác phẩm"))
	var story_picker := OptionButton.new()
	story_picker.custom_minimum_size = Vector2(0, 38)
	story_picker.add_theme_font_override("font", UiKit.ui_font())
	story_picker.add_theme_font_size_override("font_size", 10)
	for story in _my_stories():
		story_picker.add_item(str(story.get("title", "Tác phẩm")))
	box.add_child(story_picker)
	box.add_child(_field_label("Thuật ngữ gốc"))
	var source := _line_edit("")
	source.placeholder_text = "Ví dụ: dấu triều"
	box.add_child(source)
	box.add_child(_field_label("Đề xuất chuyển ngữ"))
	var proposal := _line_edit("")
	proposal.placeholder_text = "Ví dụ: the tide mark"
	box.add_child(proposal)
	box.add_child(_field_label("Bối cảnh chương"))
	var context := _line_edit("")
	context.placeholder_text = "Chương, cảnh hoặc sắc thái cần giữ"
	box.add_child(context)
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Lưu vào bảng thuật ngữ"
	save.pressed.connect(func() -> void:
		var stories := _my_stories()
		var story: Dictionary = stories[story_picker.selected] if not stories.is_empty() else {}
		var result: Dictionary = COMMUNITY_STATE.add_glossary_note(story, source.text, proposal.text, context.text)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể lưu ghi chú.")))
			return
		if not _commit_glossary_term(result.get("item", {})):
			return
		app._close_sheets()
		app.show_studio()
		app.toast("Đã thêm ghi chú vào bảng thuật ngữ.")
	)
	_sheet_footer(sheet).add_child(actions["row"])


func _commit_glossary_term(term: Dictionary) -> bool:
	var result: Dictionary = AuthorTranslationState.save_glossary_term(app.store, _author(), term)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể đồng bộ thuật ngữ với dịch giả.")))
		return false
	COMMUNITY_STATE.update_glossary(str(term.get("id", "")), "saved")
	return true


func _seed_poll() -> Dictionary:
	return {
		"id": "p1",
		"question": "Nhân vật chính nên gặp lại ai ở chương tiếp theo?",
		"days": 3,
		"options": [
			{"label": "Người cũ", "count": 19},
			{"label": "Đồng minh mới", "count": 14},
			{"label": "Cả hai trong một cuộc gặp", "count": 9}
		]
	}


func _poll_card(poll: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var pid := str(poll.get("id", "p1"))
	var options: Array = poll.get("options", [])
	var total := 0
	for option in options:
		total += int(option.get("count", 0))
	var chosen := int(votes.get(pid, -1))
	var effective := total + (1 if chosen >= 0 else 0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var question := UiKit.label(str(poll.get("question", "")), 13, UiKit.INK, true)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(question)
	var badge := UiKit.badge("Đang mở", UiKit.OK, UiKit.OK_SOFT)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(badge)
	box.add_child(top)
	box.add_child(UiKit.label("%d phiếu · còn %d ngày" % [effective, int(poll.get("days", 3))], 8, UiKit.MUTED))
	for i in options.size():
		var option_data: Dictionary = options[i]
		var count := int(option_data.get("count", 0))
		if chosen == i:
			count += 1
		var pct := int(round(100.0 * float(count) / float(maxi(1, effective))))
		var option := PollOption.new()
		option.custom_minimum_size = Vector2(0, 38)
		option.setup(float(pct) / 100.0, chosen == i)
		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 11)
		pad.add_theme_constant_override("margin_right", 11)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := UiKit.label(str(option_data.get("label", "")), 10, UiKit.INK)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		line.add_child(UiKit.label("%d%%" % pct, 9, UiKit.ACCENT if chosen == i else UiKit.MUTED))
		pad.add_child(line)
		option.add_child(pad)
		var option_index := i
		MobileUi.ignore_mouse(option)
		MobileUi.press(option, func() -> void: _vote(pid, option_index))
		box.add_child(option)
	if chosen >= 0:
		box.add_child(UiKit.label("Bạn đã chọn: %s" % str(options[chosen].get("label", "")), 9, UiKit.ACCENT))
	else:
		box.add_child(UiKit.label("Chạm một lựa chọn để bình chọn", 8, UiKit.MUTED))
	return card


func _vote(pid: String, index: int) -> void:
	votes[pid] = index
	app.show_studio()
	app.toast("Đã ghi nhận bình chọn của bạn")


func _open_new_poll() -> void:
	var sheet: Dictionary = app.open_sheet("Bình chọn mới", 560.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Hỏi fan về hướng đi tiếp theo. Kết quả hiển thị công khai trong truyện.", 9, UiKit.MUTED))
	box.add_child(_field_label("Câu hỏi"))
	var question := _line_edit("")
	question.placeholder_text = "Ví dụ: Nhân vật nên gặp ai tiếp theo?"
	box.add_child(question)
	box.add_child(_field_label("Lựa chọn (ít nhất 2)"))
	var option_inputs: Array = []
	for i in 3:
		var input := _line_edit("")
		input.placeholder_text = "Lựa chọn %d" % (i + 1)
		option_inputs.append(input)
		box.add_child(input)
	var form := {"days": "3"}
	box.add_child(_choice_row("Thời gian", [["3", "3 ngày"], ["5", "5 ngày"], ["7", "7 ngày"]], form["days"], func(value: String) -> void: form["days"] = value))
	var create := UiKit.button("Tạo bình chọn", true, 11)
	create.pressed.connect(func() -> void:
		var q := question.text.strip_edges()
		var poll_options: Array = []
		for input in option_inputs:
			var text: String = str(input.text).strip_edges()
			if not text.is_empty():
				poll_options.append({"label": text, "count": 0})
		if q.is_empty() or poll_options.size() < 2:
			app.toast("Cần câu hỏi và ít nhất 2 lựa chọn")
			return
		extra_polls.append({"id": "extra_%d" % extra_polls.size(), "question": q, "days": int(form["days"]), "options": poll_options})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã mở bình chọn mới cho fan")
	)
	_sheet_footer(sheet).add_child(create)


func _stamp_card(story: Dictionary) -> Control:
	var stamp := _stamp_for(story)
	var verified := bool(stamp.get("verified", false))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var title := UiKit.label(str(story.get("title", "")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(UiKit.badge("✓ Đã xác minh" if verified else "Chưa ghi", UiKit.OK if verified else UiKit.WARN_INK, UiKit.OK_SOFT if verified else UiKit.WARN_BG))
	box.add_child(top)
	if verified:
		box.add_child(UiKit.label("Mã ký quỹ %s · %s" % [str(stamp.get("hash", "")), str(stamp.get("time", ""))], 8, UiKit.MUTED))
	else:
		box.add_child(UiKit.wrap("Ghi hash nội dung ngay để có bằng chứng bản quyền công khai.", 8, UiKit.MUTED))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 5)
	foot.add_child(UiKit.dot(UiKit.GOLD, 5))
	foot.add_child(UiKit.label("Polygon PoS", 8, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	if verified:
		var check := UiKit.ghost_button("Xác minh", 9)
		check.custom_minimum_size = Vector2(0, 28)
		check.pressed.connect(func() -> void:
			app.toast("Hash khớp trên Polygon · block %s" % str(stamp.get("block", "")))
		)
		foot.add_child(check)
	else:
		var create := UiKit.button("Tạo dấu thời gian", true, 9)
		create.custom_minimum_size = Vector2(0, 28)
		var story_ref := story
		create.pressed.connect(func() -> void: _stamp_story(story_ref))
		foot.add_child(create)
	box.add_child(foot)
	return card


func _stamp_story(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	stamps[story_id] = {"verified": true, "hash": "0x9c2e…4a71", "block": "61.907.442", "time": "20/11 · 17:42", "chain": "Polygon"}
	app.show_studio()
	app.toast("Đã ghi dấu thời gian on-chain cho “%s”" % str(story.get("title", "")))


func _open_scan() -> void:
	var sheet: Dictionary = app.open_sheet("Kiểm tra đạo văn", 520.0)
	var box: VBoxContainer = sheet["box"]
	var hero := UiKit.panel(UiKit.OK_SOFT, 14, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.25), 1, Vector4(14, 12, 14, 12))
	var hero_box := VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 2)
	hero.add_child(hero_box)
	hero_box.add_child(UiKit.tracked("KẾT QUẢ QUÉT", 7, UiKit.OK, 1))
	hero_box.add_child(UiKit.label("0 trùng lặp", 24, UiKit.OK, true))
	hero_box.add_child(UiKit.label("12.408 nguồn đã đối chiếu · độ tin cậy 99,2%", 9, UiKit.INK_2))
	box.add_child(hero)
	box.add_child(_field_label("Nguồn gần nhất"))
	for row_data in [["blogtruyen archive", "1,2%", "Không đáng kể"], ["archive.org/text", "0,8%", "Không đáng kể"], ["facebook.com/posts", "0,3%", "Không đáng kể"]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.INK))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 9, UiKit.MUTED))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Hệ thống đối chiếu toàn văn với kho nội dung công khai và các truyện đã đăng trên InkDAO. Kết quả lưu vào hồ sơ bản quyền.", 9, UiKit.MUTED))
	var rescan := UiKit.button("Quét lại", true, 11)
	rescan.pressed.connect(func() -> void: app.toast("Đã bắt đầu quét lại · khoảng 2 phút"))
	box.add_child(rescan)


func _open_author() -> void:
	var sheet: Dictionary = app.open_sheet("Tài khoản đang xem", 460.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Tổng quan, Tác phẩm, Dịch thuật và Cộng đồng luôn đọc đúng tài khoản đang xem. Đổi tài khoản để kiểm tra số liệu riêng của từng người.", 9, UiKit.MUTED))
	var current_account := str(app.current_user_id)
	for account in app.demo_account_list():
		var account_id := str(account[1])
		var account_name := str(account[0])
		var author_name := str(app.store.author_name_for_account(account_id))
		var profile: Dictionary = app.store.author_profile(author_name)
		var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		row.add_child(MobileUi.avatar(author_name, Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT), 32, 12))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 1)
		info.add_child(UiKit.label(account_name, 11, UiKit.INK, true))
		info.add_child(UiKit.label("Tác giả: %s · %d truyện · %s theo dõi" % [author_name, int(profile.get("stories", 0)), MobileUi.followers(int(profile.get("followers", 0)))], 8, UiKit.MUTED))
		row.add_child(info)
		if account_id == current_account:
			row.add_child(UiKit.badge("Đang xem", UiKit.ACCENT, UiKit.ACCENT_SOFT))
		var target_id := account_id
		var target_label := author_name
		MobileUi.press(card, func() -> void:
			if target_id == str(app.current_user_id):
				app._close_sheets()
				return
			app.set_current_user_context(target_id)
			app._close_sheets()
			app.show_studio()
			app.toast("Đang xem Studio của %s" % target_label)
		)
		box.add_child(card)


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
	publish.pressed.connect(func() -> void: _open_publish(story_ref))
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
	var form := {"price": str(int(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK)))}
	box.add_child(UiKit.wrap("Áp dụng cho mọi chương ngoài %d chương miễn phí của “%s”." % [int(story.get("free_count", 3)), str(story.get("title", ""))], 9, UiKit.MUTED))
	box.add_child(_choice_row("Giá mở khoá mỗi chương", [["0", "Miễn phí"], ["5", "5 INK"], ["8", "8 INK"], ["10", "10 INK"], ["12", "12 INK"], ["15", "15 INK"]], form["price"], func(value: String) -> void: form["price"] = value))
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
		var leaf := float(form["price"])
		app.store.update_story(str(story_ref.get("id", "")), {"default_chapter_price_leaf": leaf, "price": int(leaf)})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã cập nhật giá khoá chương")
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
		app.studio_section = "localization"
		app.show_studio()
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
		badge_text = "Gốc" if code == "vi" else "Đủ"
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
	app.toast("Đã bật đủ ngôn ngữ trong danh mục demo")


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


func _open_invite() -> void:
	var sheet: Dictionary = app.open_sheet("Mời dịch giả", 500.0)
	var box: VBoxContainer = sheet["box"]
	var form := {"code": "en"}
	box.add_child(UiKit.wrap("Mời cộng tác viên dịch truyện của bạn. Dịch giả được duyệt sẽ thấy chương trong không gian làm việc riêng.", 9, UiKit.MUTED))
	box.add_child(_choice_row("Ngôn ngữ cần dịch", [["en", "English"], ["ja", "日本語"], ["ko", "한국어"], ["es", "Español"], ["fr", "Français"]], form["code"], func(value: String) -> void: form["code"] = value))
	box.add_child(_field_label("Tài khoản hoặc email dịch giả"))
	var handle := _line_edit("")
	handle.placeholder_text = "@username hoặc email"
	box.add_child(handle)
	var send := UiKit.button("Gửi lời mời", true, 11)
	send.pressed.connect(func() -> void:
		if handle.text.strip_edges().is_empty():
			app.toast("Cần nhập tài khoản hoặc email dịch giả")
			return
		app._close_sheets()
		app.show_studio()
		app.toast("Đã gửi lời mời dịch %s" % str(LANG_NAMES.get(str(form["code"]), str(form["code"]))).to_upper())
	)
	_sheet_footer(sheet).add_child(send)
	var note := UiKit.ghost_button("Huỷ", 10)
	note.pressed.connect(func() -> void: app._close_sheets())
	_sheet_footer(sheet).add_child(note)


func _open_translation_chapters(project: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chương dịch", 580.0)
	var box: VBoxContainer = sheet["box"]
	var story: Dictionary = project.get("story", {})
	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var progress := int(project.get("progress", 0))
	var approved := int(round(float(progress) / 100.0 * float(chapters.size())))
	box.add_child(UiKit.label("%s · %s" % [str(project.get("name", "")), str(project.get("translator", ""))], 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("%d/%d chương đã duyệt. Bản dịch đã duyệt xuất bản cùng chương gốc." % [approved, chapters.size()], 9, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER, 14, UiKit.LINE, 1, Vector4(11, 4, 11, 4))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	for i in chapters.size():
		var chapter: Dictionary = chapters[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var title := UiKit.label("Chương %d · %s" % [int(chapter.get("index", i + 1)), str(chapter.get("title", ""))], 10, UiKit.INK)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var ok := i < approved
		row.add_child(UiKit.badge("Đã duyệt" if ok else "Chờ duyệt", UiKit.OK if ok else UiKit.GOLD, UiKit.OK_SOFT if ok else UiKit.WARN_BG))
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 7)
		pad.add_theme_constant_override("margin_bottom", 7)
		pad.add_child(row)
		list.add_child(pad)
		if i < chapters.size() - 1:
			list.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(panel)
	box.add_child(UiKit.wrap("Chia doanh thu theo tỷ lệ dự án, ghi nhận on-chain mỗi khi chương dịch được mở khoá.", 8, UiKit.MUTED))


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
	box.add_child(UiKit.wrap("Số dư đang giữ 10 ngày trước khi khả dụng để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


func _open_payout() -> void:
	var holding := _holding()
	var sheet: Dictionary = app.open_sheet("Giải ngân", 500.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.tracked("SỐ TIỀN CÓ THỂ RÚT", 7, UiKit.ACCENT, 2))
	box.add_child(UiKit.label(UiKit.money(holding), 30, UiKit.INK, true))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	for row_data in [["Ngưỡng tối thiểu", "1.000 INK"], ["Phí giải ngân", "0 INK"], ["Ví nhận", "Ví INK · chính chủ"], ["Thời gian", "Tức thời trong bản mô phỏng"]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 10, UiKit.INK_2))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var confirm := UiKit.button("Xác nhận giải ngân", true, 12)
	confirm.disabled = holding < 1000
	confirm.pressed.connect(func() -> void:
		var error: String = app.store.request_payout(_author())
		if error.is_empty():
			app._close_sheets()
			app.show_studio()
			app.toast("Đã chuyển INK khả dụng về ví tác giả")
		else:
			app.toast(error)
	)
	_sheet_footer(sheet).add_child(confirm)
	if holding < 1000:
		box.add_child(UiKit.wrap("Số dư khả dụng cần đạt 1.000 INK để tạo lệnh giải ngân.", 9, UiKit.MUTED))
	else:
		box.add_child(UiKit.wrap("INK chuyển về ví trong ứng dụng. Phần chia dịch giả được xử lý riêng và hiển thị trong sao kê.", 9, UiKit.MUTED))


func _open_reconcile() -> void:
	var sheet: Dictionary = app.open_sheet("Đối soát doanh thu", 460.0)
	var box: VBoxContainer = sheet["box"]
	var revenue := _revenue()
	var platform := int(round(float(revenue) / 0.90 * 0.10))
	box.add_child(UiKit.label("Kỳ 01–20/11 · %s" % _author(), 10, UiKit.MUTED))
	for row_data in [["Tổng người đọc trả", UiKit.money(revenue + platform) + " INK", UiKit.INK], ["Nền tảng 10%", "−" + UiKit.money(platform) + " INK", UiKit.WARN_INK], ["Tác giả 90%", "+" + UiKit.money(revenue) + " INK", UiKit.OK], ["Đang giữ 10 ngày", UiKit.money(_holding()) + " INK", UiKit.GOLD]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 11, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 12, row_data[2]))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Mọi giao dịch mở khoá đều có bút toán đối ứng. INK khả dụng được rút về ví trong ứng dụng.", 9, UiKit.MUTED))


func _open_create() -> void:
	app.show_publish_story()


func _open_edit(story: Dictionary) -> void:
	_open_story_form(story)


func _open_story_form(existing_story: Dictionary) -> void:
	var editing := not existing_story.is_empty()
	var story_id := str(existing_story.get("id", ""))
	var form: Dictionary = {
		"story_id": story_id,
		"title": str(existing_story.get("title", "")),
		"author_pen_name": str(existing_story.get("author_pen_name", _author())),
		"source_language": str(existing_story.get("source_language", "vi")),
		"cover_preset_id": str(existing_story.get("cover_preset_id", "harbor")),
		"cover_url": str(existing_story.get("cover_url", "")),
		"primary_genre": str(existing_story.get("primary_genre", existing_story.get("genre", "Đời thường"))),
		"secondary_genres": (existing_story.get("secondary_genres", []) as Array).duplicate(),
		"tags": (existing_story.get("tags", []) as Array).duplicate(),
		"synopsis": str(existing_story.get("synopsis", "")),
		"free_chapters_count": int(existing_story.get("free_chapters_count", existing_story.get("free_count", 3))),
		"default_chapter_price_leaf": float(existing_story.get("default_chapter_price_leaf", 8.0)),
		"open_for_translation": bool(existing_story.get("open_for_translation", false)),
		"translation_target_language": str(existing_story.get("translation_target_language", "en")),
		"author_pct": float(existing_story.get("author_pct", 60.0)),
		"translator_pct": float(existing_story.get("translator_pct", 30.0)),
		"platform_pct": 10.0,
		"rights_confirmed": bool(existing_story.get("rights_confirmed", false)),
		"chapter_title": "",
		"chapter_body": "",
		"origin": AuthorPublishTypes.ORIGINAL_CREATION,
		"proof_origin": AuthorPublishTypes.ORIGINAL_CREATION,
		"web2_source": {},
		"web2_title": "",
		"web2_url": "",
		"web2_code": "",
		"proof": {},
		"escrow_funded": false
	}
	if editing:
		var story_origin := AuthorPublishTypes.normalize_origin(existing_story.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
		form["origin"] = story_origin
		form["proof_origin"] = story_origin
		var story_source: Variant = existing_story.get("web2_source", {})
		if story_origin == AuthorPublishTypes.WEB2_SOURCE and typeof(story_source) == TYPE_DICTIONARY:
			form["web2_source"] = (story_source as Dictionary).duplicate(true)
		var current_escrow: Dictionary = app.author_publish.escrow_for(story_id)
		var current_proof: Dictionary = current_escrow.get("proof", {})
		if not current_proof.is_empty():
			form["proof_origin"] = str(current_proof.get("origin", story_origin))
			form["origin"] = AuthorPublishTypes.normalize_origin(form["proof_origin"])
			form["web2_title"] = str(current_proof.get("web2_title", ""))
			form["web2_url"] = str(current_proof.get("web2_url", ""))
			form["web2_code"] = str(current_proof.get("code", ""))
			form["proof"] = current_proof.duplicate(true)
			if form["web2_source"].is_empty() and typeof(current_proof.get("web2_source", {})) == TYPE_DICTIONARY:
				form["web2_source"] = (current_proof.get("web2_source", {}) as Dictionary).duplicate(true)
	var sheet: Dictionary = app.open_sheet("Sửa thông tin truyện" if editing else "Đăng truyện mới", 755.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_theme_constant_override("separation", 9)
	box.add_child(UiKit.wrap("Bìa dọc 2:3 · thông tin truyện · chương mở đầu · xác minh chính chủ. Xuất bản lần đầu sẽ khóa 1.000 INK trong 90 ngày.", 8, UiKit.MUTED))
	var format_flow := HFlowContainer.new()
	format_flow.add_theme_constant_override("h_separation", 5)
	format_flow.add_theme_constant_override("v_separation", 5)
	var comic_story := str(existing_story.get("format", "")) == "COMIC" or bool(existing_story.get("is_comic", false))
	format_flow.add_child(UiKit.badge("ĐỊNH DẠNG: %s" % ("TRUYỆN TRANH" if comic_story else "TRUYỆN CHỮ"), UiKit.INK, UiKit.PAPER_DEEP))
	format_flow.add_child(UiKit.badge("ĐỊNH DẠNG KHÓA SAU XUẤT BẢN", UiKit.MUTED, UiKit.PAPER_DEEP))
	box.add_child(format_flow)

	box.add_child(_form_group_title("01 · BÌA & NHẬN DIỆN"))
	box.add_child(_field_label("Tên truyện · 3–120 ký tự"))
	var title := _line_edit(str(form.title))
	title.placeholder_text = "Tên truyện"
	box.add_child(title)
	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 7)
	var pen_name := _line_edit(str(form.author_pen_name))
	pen_name.placeholder_text = "Bút danh"
	pen_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(pen_name)
	var source_language := OptionButton.new()
	source_language.custom_minimum_size = Vector2(112, 36)
	_style_option(source_language)
	for language in AUTHOR_STORIES_DATA.LANGUAGES:
		source_language.add_item(str(language.label))
		source_language.set_item_metadata(source_language.item_count - 1, str(language.code))
		if str(language.code) == str(form.source_language):
			source_language.select(source_language.item_count - 1)
	source_language.item_selected.connect(func(index: int) -> void: form.source_language = str(source_language.get_item_metadata(index)))
	identity.add_child(source_language)
	box.add_child(identity)
	var cover_row := HBoxContainer.new()
	cover_row.add_theme_constant_override("separation", 10)
	var cover_frame := Panel.new()
	cover_frame.custom_minimum_size = Vector2(88, 132)
	cover_frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 5, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
	cover_frame.clip_contents = true
	var cover_image := TextureRect.new()
	cover_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover_frame.add_child(cover_image)
	var cover_glyph := UiKit.label("", 27, UiKit.CREAM, true)
	cover_glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cover_glyph.offset_left = -25
	cover_glyph.offset_right = 25
	cover_glyph.offset_top = -22
	cover_glyph.offset_bottom = 22
	cover_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover_frame.add_child(cover_glyph)
	var cover_title := UiKit.label(str(form.title), 8, UiKit.CREAM, true)
	cover_title.anchor_top = 1.0
	cover_title.anchor_bottom = 1.0
	cover_title.offset_left = 5
	cover_title.offset_right = -5
	cover_title.offset_top = -34
	cover_title.offset_bottom = -7
	cover_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover_frame.add_child(cover_title)
	cover_row.add_child(cover_frame)
	var cover_controls := VBoxContainer.new()
	cover_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover_controls.add_theme_constant_override("separation", 4)
	cover_controls.add_child(_field_label("Bìa mẫu · tỉ lệ 2:3"))
	var cover_url := _line_edit(str(form.cover_url))
	cover_url.placeholder_text = "https://… / res://… / user://…"
	var preset_holder := HFlowContainer.new()
	preset_holder.add_theme_constant_override("h_separation", 4)
	preset_holder.add_theme_constant_override("v_separation", 4)
	for preset in AUTHOR_STORIES_DATA.COVER_PRESETS:
		var preset_id := str(preset.id)
		var preset_chip := UiKit.chip(str(preset.label), str(form.cover_preset_id) == preset_id, 7)
		preset_chip.custom_minimum_size = Vector2(0, 27)
		preset_chip.pressed.connect(func() -> void:
			form.cover_preset_id = preset_id
			form.cover_url = ""
			cover_url.text = ""
			_update_story_cover_preview(form, cover_image, cover_glyph)
		)
		preset_holder.add_child(preset_chip)
	cover_controls.add_child(preset_holder)
	cover_controls.add_child(_field_label("Chọn ảnh hoặc dán URL"))
	var cover_source_row := HBoxContainer.new()
	cover_source_row.add_theme_constant_override("separation", 5)
	cover_url.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover_source_row.add_child(cover_url)
	var choose_cover := UiKit.ghost_button("Chọn ảnh", 8)
	choose_cover.custom_minimum_size = Vector2(84, 40)
	cover_source_row.add_child(choose_cover)
	cover_controls.add_child(cover_source_row)
	var cover_note := UiKit.label("Bắt buộc khung dọc 2:3 · tối thiểu 400×600 px. Ảnh lệch nhẹ sẽ tự cắt giữa.", 7, UiKit.MUTED)
	cover_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cover_controls.add_child(cover_note)
	cover_row.add_child(cover_controls)
	box.add_child(cover_row)
	var cover_dialog := FileDialog.new()
	cover_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	cover_dialog.access = FileDialog.ACCESS_FILESYSTEM
	cover_dialog.filters = PackedStringArray(["*.png ; PNG", "*.jpg, *.jpeg ; JPEG", "*.webp ; WebP"])
	add_child(cover_dialog)
	cover_dialog.file_selected.connect(func(path: String) -> void:
		_import_story_cover(path, form, cover_url, cover_note, cover_image, cover_glyph)
	)
	choose_cover.pressed.connect(func() -> void: cover_dialog.popup_centered_ratio(0.7))
	var cover_request := HTTPRequest.new()
	cover_request.timeout = 10.0
	add_child(cover_request)
	cover_request.request_completed.connect(func(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
			cover_note.text = "Không tải được URL này. Hãy kiểm tra liên kết hoặc chọn bìa mẫu."
			return
		var image := Image.new()
		var error := image.load_png_from_buffer(body)
		if error != OK:
			error = image.load_jpg_from_buffer(body)
		if error != OK:
			error = image.load_webp_from_buffer(body)
		if error != OK:
			cover_note.text = "Định dạng ảnh chưa hỗ trợ; có thể dùng PNG, JPG hoặc WebP."
			return
		var decision := PUBLISH_ENGINE.cover_resolve(image.get_width(), image.get_height())
		if not bool(decision.get("ok", false)):
			form.cover_url = ""
			cover_url.text = ""
			cover_image.texture = null
			cover_glyph.text = str(AUTHOR_STORIES_DATA.cover_preset(str(form.cover_preset_id)).get("glyph", "N"))
			cover_note.text = str(decision.get("message", "Ảnh bìa không đạt chuẩn 2:3."))
			return
		if bool(decision.get("cropped", false)):
			image = PUBLISH_ENGINE.crop_to_cover_ratio(image)
			cover_note.text = str(decision.get("message", "Đã cắt giữa ảnh về 2:3."))
		else:
			cover_note.text = "Đã tải ảnh xem trước · đạt chuẩn 2:3."
		cover_image.texture = ImageTexture.create_from_image(image)
		cover_glyph.text = ""
	)
	cover_url.text_changed.connect(func(value: String) -> void:
		form.cover_url = value.strip_edges()
		cover_note.text = "Rời ô nhập để tải ảnh xem trước." if value.begins_with("https://") else "Dùng URL HTTPS hoặc chọn bìa mẫu."
	)
	cover_url.focus_exited.connect(func() -> void:
		if cover_url.text.begins_with("https://"):
			cover_note.text = "Đang tải ảnh xem trước…"
			cover_request.request(cover_url.text.strip_edges())
		else:
			_update_story_cover_preview(form, cover_image, cover_glyph)
	)
	_update_story_cover_preview(form, cover_image, cover_glyph)
	if cover_url.text.begins_with("https://"):
		cover_note.text = "Đang tải ảnh bìa đã lưu…"
		cover_request.request(cover_url.text.strip_edges())

	box.add_child(_form_group_title("02 · THÔNG TIN CHUNG & THỂ LOẠI"))
	box.add_child(_field_label("Thể loại chính"))
	var primary_genre := OptionButton.new()
	primary_genre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(primary_genre)
	for genre in AUTHOR_STORIES_DATA.GENRES:
		primary_genre.add_item(str(genre))
		if str(genre) == str(form.primary_genre):
			primary_genre.select(primary_genre.item_count - 1)
	primary_genre.item_selected.connect(func(index: int) -> void: form.primary_genre = primary_genre.get_item_text(index))
	box.add_child(primary_genre)
	box.add_child(_field_label("Thể loại phụ · tối đa 2"))
	var secondary_holder := HFlowContainer.new()
	secondary_holder.add_theme_constant_override("h_separation", 5)
	secondary_holder.add_theme_constant_override("v_separation", 5)
	box.add_child(secondary_holder)
	_fill_story_tag_chips(secondary_holder, AUTHOR_STORIES_DATA.GENRES, form, "secondary_genres", 2)
	box.add_child(_field_label("Nhãn mô-típ"))
	var tag_holder := HFlowContainer.new()
	tag_holder.add_theme_constant_override("h_separation", 5)
	tag_holder.add_theme_constant_override("v_separation", 5)
	box.add_child(tag_holder)
	_fill_story_tag_chips(tag_holder, AUTHOR_STORIES_DATA.TAGS, form, "tags", 8)
	var custom_tag_row := HBoxContainer.new()
	var custom_tag := _line_edit("")
	custom_tag.placeholder_text = "Thêm nhãn ngắn"
	custom_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_tag_row.add_child(custom_tag)
	var add_tag := UiKit.ghost_button("＋ Thêm", 8)
	add_tag.pressed.connect(func() -> void:
		var tag := custom_tag.text.strip_edges()
		if tag.length() < 2 or tag.length() > 18:
			app.toast("Nhãn tùy chỉnh cần từ 2 đến 18 ký tự.")
			return
		var tags: Array = form.tags
		if not tags.has(tag):
			tags.append(tag)
			form.tags = tags
		_fill_story_tag_chips(tag_holder, AUTHOR_STORIES_DATA.TAGS + tags, form, "tags", 8)
		custom_tag.clear()
	)
	custom_tag_row.add_child(add_tag)
	box.add_child(custom_tag_row)
	box.add_child(_field_label("Tóm tắt · tối thiểu 50 ký tự để xuất bản"))
	var synopsis := _text_area(str(form.synopsis), 86, "Giới thiệu ngắn về nhân vật, biến cố và lời hứa của câu chuyện…")
	box.add_child(synopsis)
	var synopsis_count := UiKit.label("%d ký tự" % str(form.synopsis).length(), 7, UiKit.MUTED)
	synopsis_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(synopsis_count)
	synopsis.text_changed.connect(func() -> void:
		form.synopsis = synopsis.text
		synopsis_count.text = "%d ký tự" % synopsis.text.length()
	)

	box.add_child(_form_group_title("03 · GIÁ INK & KÝ QUỸ 1.000 INK (90 NGÀY)"))
	box.add_child(_field_label("Số chương miễn phí đầu truyện"))
	var free_row := HFlowContainer.new()
	free_row.add_theme_constant_override("h_separation", 5)
	free_row.add_theme_constant_override("v_separation", 5)
	var free_count_input := SpinBox.new()
	free_count_input.min_value = 0
	free_count_input.max_value = 10000
	free_count_input.step = 1
	free_count_input.value = int(form.free_chapters_count)
	free_count_input.custom_minimum_size = Vector2(96, 34)
	var free_chips: Array = []
	for free_count in [0, 3, 5, 10]:
		var count := int(free_count)
		var free_chip := UiKit.chip("%d chương" % count, int(form.free_chapters_count) == count, 8)
		free_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		free_chip.pressed.connect(func() -> void:
			form.free_chapters_count = count
			free_count_input.value = count
		)
		free_chips.append([free_chip, count])
		free_row.add_child(free_chip)
	free_row.add_child(free_count_input)
	box.add_child(free_row)
	free_count_input.value_changed.connect(func(value: float) -> void:
		form.free_chapters_count = int(value)
		for entry in free_chips:
			UiKit.set_chip_state(entry[0], int(value) == int(entry[1]))
	)
	box.add_child(_field_label("Giá mở khóa chương mặc định · INK · 100 INK = 1 Pi"))
	var price_leaf := SpinBox.new()
	price_leaf.min_value = 0
	price_leaf.max_value = 100000
	price_leaf.step = 1
	price_leaf.value = float(form.default_chapter_price_leaf)
	price_leaf.custom_minimum_size = Vector2(0, 34)
	box.add_child(price_leaf)
	var price_hint := UiKit.label(_chapter_price_hint(float(form.default_chapter_price_leaf)), 8, UiKit.MUTED)
	box.add_child(price_hint)
	price_leaf.value_changed.connect(func(value: float) -> void:
		form.default_chapter_price_leaf = value
		price_hint.text = _chapter_price_hint(value)
	)
	box.add_child(_build_deposit_check_card(form, editing, existing_story))
	var rights := CheckBox.new()
	rights.text = "Tôi có quyền tác giả hoặc quyền sử dụng nội dung và đồng ý quy tắc xuất bản."
	rights.button_pressed = bool(form.rights_confirmed)
	rights.add_theme_font_override("font", UiKit.ui_font())
	rights.add_theme_font_size_override("font_size", 8)
	rights.toggled.connect(func(enabled: bool) -> void: form.rights_confirmed = enabled)
	box.add_child(rights)
	if not editing:
		_build_first_chapter_section(box, form)
	_build_proof_section(box, form)

	title.text_changed.connect(func(value: String) -> void:
		form.title = value
		cover_title.text = value
		cover_glyph.text = value.substr(0, 1).to_upper() if cover_url.text.strip_edges().is_empty() else ""
	)
	pen_name.text_changed.connect(func(value: String) -> void: form.author_pen_name = value)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var cancel := UiKit.ghost_button("Hủy", 9)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void: app._close_sheets())
	actions.add_child(cancel)
	var draft_button := UiKit.button("Lưu bản nháp", false, 8)
	draft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft_button.pressed.connect(func() -> void: _save_author_story(form, false))
	actions.add_child(draft_button)
	var publish_button := UiKit.button("Xuất bản" if not editing or str(existing_story.get("status", "")) == "Bản nháp" else "Lưu thay đổi", true, 8)
	publish_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish_button.pressed.connect(func() -> void: _save_author_story(form, true))
	actions.add_child(publish_button)
	footer.add_child(actions)


func _chapter_price_hint(value: float) -> String:
	if value <= 0.0:
		return "0 INK · toàn bộ chương miễn phí đọc"
	return "%s INK mỗi chương · = %s Pi" % [UiKit.token(value), MobileUi.pi_text(value / 100.0)]


func _form_group_title(text: String) -> Control:
	var label := UiKit.tracked(text, 7, UiKit.ACCENT, 1)
	label.add_theme_constant_override("margin_top", 5)
	return label


func _style_option(option: OptionButton) -> void:
	option.fit_to_longest_item = false
	option.clip_text = true
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_override("font", UiKit.ui_font())
	option.add_theme_font_size_override("font_size", 9)
	option.add_theme_color_override("font_color", UiKit.INK)
	option.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	option.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER, 9, UiKit.LINE_STRONG, 1, Vector4(9, 6, 9, 6)))
	option.add_theme_stylebox_override("pressed", UiKit.box(UiKit.PAPER, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))


func _fill_story_tag_chips(holder: HFlowContainer, options: Array, form: Dictionary, key: String, limit: int) -> void:
	for child in holder.get_children():
		child.queue_free()
	var selected: Array = form.get(key, [])
	for option in options:
		var value := str(option)
		var chip := UiKit.chip(value, selected.has(value), 7)
		chip.custom_minimum_size = Vector2(0, 27)
		chip.pressed.connect(func() -> void:
			var current: Array = form.get(key, []).duplicate()
			if current.has(value):
				current.erase(value)
			elif current.size() < limit:
				current.append(value)
			else:
				app.toast("Chỉ chọn tối đa %d mục." % limit)
				return
			form[key] = current
			_fill_story_tag_chips(holder, options, form, key, limit)
		)
		holder.add_child(chip)


func _update_story_cover_preview(form: Dictionary, image: TextureRect, glyph: Label) -> void:
	var cover_url := str(form.get("cover_url", "")).strip_edges()
	if cover_url.begins_with("res://") and ResourceLoader.exists(cover_url):
		image.texture = load(cover_url)
		glyph.text = ""
		return
	if cover_url.begins_with("user://") and FileAccess.file_exists(cover_url):
		var local_image := Image.new()
		if local_image.load(cover_url) == OK:
			image.texture = ImageTexture.create_from_image(local_image)
			glyph.text = ""
			return
	var preset := AUTHOR_STORIES_DATA.cover_preset(str(form.get("cover_preset_id", "harbor")))
	image.texture = MobileUi.gradient(Color.from_string(str(preset.get("top", "#637d78")), UiKit.PINE), Color.from_string(str(preset.get("bottom", "#1a2b2a")), UiKit.PINE))
	glyph.text = str(preset.get("glyph", "N"))


func _import_story_cover(source_path: String, form: Dictionary, cover_url: LineEdit, note: Label, image: TextureRect, glyph: Label) -> void:
	var selected_image := Image.new()
	if selected_image.load(source_path) != OK:
		note.text = "Không đọc được ảnh này. Hãy chọn PNG, JPEG hoặc WebP."
		return
	var decision := PUBLISH_ENGINE.cover_resolve(selected_image.get_width(), selected_image.get_height())
	if not bool(decision.get("ok", false)):
		note.text = str(decision.get("message", "Ảnh bìa không đạt chuẩn 2:3."))
		return
	if bool(decision.get("cropped", false)):
		selected_image = PUBLISH_ENGINE.crop_to_cover_ratio(selected_image)
	var directory := ProjectSettings.globalize_path("user://author_covers")
	var dir_error := DirAccess.make_dir_recursive_absolute(directory)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		note.text = "Không thể lưu ảnh bìa vào thư viện cục bộ."
		return
	var destination := "user://author_covers/cover_%d.png" % Time.get_ticks_usec()
	if selected_image.save_png(destination) != OK:
		note.text = "Không thể lưu ảnh bìa đã chọn."
		return
	form.cover_url = destination
	cover_url.text = destination
	image.texture = ImageTexture.create_from_image(selected_image)
	glyph.text = ""
	note.text = str(decision.get("message", "Đã thêm ảnh bìa · đạt chuẩn 2:3."))


func _save_author_story(form: Dictionary, publish_now: bool) -> void:
	var payload := form.duplicate(true)
	for key in ["chapter_title", "chapter_body", "proof_origin", "web2_title", "web2_url", "proof"]:
		payload.erase(key)
	var origin := AuthorPublishTypes.normalize_origin(form.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
	var raw_source: Variant = form.get("web2_source", {})
	var source: Dictionary = (raw_source as Dictionary).duplicate(true) if typeof(raw_source) == TYPE_DICTIONARY else {}
	if origin == AuthorPublishTypes.WEB2_SOURCE:
		var source_error := AuthorPublishEngine.validate_publish_source(origin, source, str(form.get("web2_code", "")))
		if not source_error.is_empty():
			app.toast(source_error)
			return
	else:
		source = {}
	payload["origin"] = origin
	payload["web2_source"] = source
	payload["web2_code"] = str(form.get("web2_code", "")).strip_edges().to_upper()
	var story_id := str(payload.get("story_id", ""))
	var existing: Dictionary = app.store.story_by_id(story_id) if not story_id.is_empty() else {}
	var created := existing.is_empty()
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if not story_id.is_empty() else {}
	var funded := not escrow.is_empty() and AuthorPublishTypes.is_active(str(escrow.get("status", "")))
	payload["deposit_leaf"] = float(app.wallet_state.available_leaf)
	payload["escrow_funded"] = funded
	var first_publication := publish_now and (created or (not existing.is_empty() and str(existing.get("status", "")) == "Bản nháp"))
	if first_publication and not funded:
		var precheck := AuthorPublishEngine.validate_publish(form, float(app.wallet_state.available_leaf), false)
		if not precheck.is_empty():
			app.toast(precheck)
			return
	var result: Dictionary = AUTHOR_STORIES.save_story(app.store, _author(), payload, publish_now)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể lưu tác phẩm.")))
		return
	var story: Dictionary = result.get("story", {})
	story_id = str(story.get("id", story_id))
	var publish_message := ""
	if first_publication:
		var proof: Dictionary = AuthorPublishEngine.proof_payload_from_source(origin, source, str(form.get("web2_code", "")))
		var publish_result: Dictionary = app.author_publish.publish_story(story, proof)
		if not bool(publish_result.get("ok", false)):
			app.store.update_story(story_id, {"status": "Bản nháp"})
			app.toast(str(publish_result.get("message", "Không thể khóa ký quỹ 1.000 INK.")))
			return
		publish_message = str(publish_result.get("message", ""))
	if created:
		var chapter_body := str(form.get("chapter_body", "")).strip_edges()
		if not chapter_body.is_empty():
			var chapter_name := str(form.get("chapter_title", "")).strip_edges()
			if chapter_name.is_empty():
				chapter_name = "Chương 1: Mở đầu"
			app.store.add_chapter(story_id, chapter_name, chapter_body)
	app._close_sheets()
	app.studio_section = "works"
	app.show_studio()
	if not publish_message.is_empty():
		app.toast(publish_message)
	else:
		app.toast("Đã %s truyện “%s”." % ["xuất bản" if publish_now else "lưu bản nháp", str(story.get("title", "Tác phẩm"))])


func _open_publish(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Đăng chương mới", 660.0)
	var box: VBoxContainer = sheet["box"]
	var story_id := str(story.get("id", ""))
	var next_index: int = app.store.chapters_of(story_id).size() + 1
	var free := int(story.get("free_chapters_count", story.get("free_count", 3)))
	var price_leaf := float(story.get("default_chapter_price_leaf", 0.0))
	box.add_child(UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true))
	var pricing := "Miễn phí" if next_index <= free or price_leaf <= 0.0 else "Trả phí %s INK" % UiKit.token(price_leaf)
	box.add_child(UiKit.wrap("Chương %d · %s" % [next_index, pricing], 9, UiKit.MUTED))
	var title := _line_edit("Chương %d: " % next_index)
	box.add_child(title)
	var body := _text_area("", 250, "Viết hoặc dán nội dung chương. Cách nhau một dòng trống giữa các đoạn…")
	box.add_child(body)
	box.add_child(UiKit.wrap("Chương sẽ đăng ngay. Chương nằm ngoài số chương miễn phí sẽ bán theo giá truyện.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Đăng chương"
	save.pressed.connect(func() -> void:
		var new_title := title.text.strip_edges()
		if new_title.is_empty():
			app.toast("Chương cần có tiêu đề")
			return
		app.store.add_chapter(story_id, new_title, body.text)
		app._close_sheets()
		app.studio_section = "works"
		app.show_studio()
		app.toast("Đã đăng chương %d" % next_index)
	)
	_sheet_footer(sheet).add_child(actions["row"])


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
	input.add_theme_font_size_override("font_size", 12)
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
	area.add_theme_font_size_override("font_size", 13)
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


static func _seed_demo() -> void:
	if _seeded:
		return
	_seeded = true
	project_splits = {"p1": [70, 20], "p2": [80, 10], "p3": [70, 20]}
	translator_requests = [
		{"id": "r1", "name": "Lê Vy", "from": "VI", "to": "EN", "quality": 4.7, "chapters": 5, "status": "pending"},
		{"id": "r2", "name": "Kenji", "from": "VI", "to": "JA", "quality": 4.5, "chapters": 3, "status": "pending"},
		{"id": "r3", "name": "Thanh Hà", "from": "VI", "to": "KO", "quality": 4.9, "chapters": 12, "status": "approved"}
	]
	lang_versions = {
		"s1": [
			{"code": "en", "name": "English", "translator": "Minh Anh", "progress": 82, "status": "Đang dịch"},
			{"code": "ja", "name": "日本語", "translator": "Sora", "progress": 34, "status": "Đang dịch"}
		],
		"s5": [
			{"code": "en", "name": "English", "translator": "Linh", "progress": 18, "status": "Đang dịch"}
		],
		"s6": [
			{"code": "en", "name": "English", "translator": "Minh Anh", "progress": 64, "status": "Đang dịch"},
			{"code": "ko", "name": "한국어", "translator": "Jin", "progress": 21, "status": "Đang dịch"}
		]
	}
	votes = {}
	extra_polls = []
	stamps = {}


func _ensure_stamps() -> void:
	for story in _my_stories():
		var story_id := str(story.get("id", ""))
		var escrow: Dictionary = app.author_publish.escrow_for(story_id)
		var proof: Dictionary = escrow.get("proof", {})
		var verified := not escrow.is_empty() and AuthorPublishTypes.is_active(str(escrow.get("status", "")))
		var escrow_id := str(escrow.get("id", ""))
		stamps[story_id] = {
			"verified": verified,
			"hash": escrow_id,
			"block": str(proof.get("code", "")),
			"time": str(proof.get("label", "")),
			"chain": "Polygon"
		}


func _stamp_for(story: Dictionary) -> Dictionary:
	var story_id := str(story.get("id", ""))
	if not stamps.has(story_id):
		stamps[story_id] = {"verified": false, "hash": "", "block": "", "time": "", "chain": "Polygon"}
	return stamps[story_id]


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


func _unread_comments() -> int:
	return int(COMMUNITY_STATE.stats().get("unanswered", 0))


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


func _comments() -> Array:
	var comments: Array = []
	for post in COMMUNITY_STATE.visible_posts("all"):
		if str(post.get("kind", "")) != "announcement":
			comments.append(post)
	return comments


func _build_gate() -> void:
	col.add_child(_author_onboarding_card())
	var escrow := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.42), 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	escrow.add_child(box)
	box.add_child(UiKit.tracked("KÝ QUỸ THEO TÁC PHẨM", 7, UiKit.GOLD, 2))
	box.add_child(UiKit.label("1.000 INK · 90 ngày", 17, UiKit.INK, true))
	box.add_child(UiKit.wrap("Mỗi tác phẩm đăng bán được ký quỹ 1.000 INK trong 90 ngày, hoàn lại khi tác phẩm đủ điều kiện.", 9, UiKit.INK_2))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(UiKit.badge("Chương gốc: tác giả 90% · nền tảng 10%", UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("Bản dịch: tác giả chọn tỷ lệ tuyển dịch", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(chips)
	col.add_child(escrow)
	col.add_child(UiKit.wrap("Bản mô phỏng trên máy. INK là đơn vị duy nhất trong ứng dụng; Pi chỉ dùng ở cổng nạp, quy đổi và rút.", 8, UiKit.MUTED))


func _role_gate_card() -> Control:
	return _author_onboarding_card()


## Thẻ hướng dẫn thay cho cổng chặn: độc giả vẫn dùng đủ bốn tab Studio.
## Huy hiệu chỉ bật sau khi xuất bản tác phẩm và ký quỹ 1.000 INK / 90 ngày.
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
	var requirement := "Ví khả dụng %s INK · cần đủ %s INK cho lần đăng đầu tiên, hoàn đủ sau 90 ngày nếu không vi phạm." % [UiKit.token(available), UiKit.token(1000.0)]
	box.add_child(UiKit.wrap("Vai hiện tại là %s. Sáng tác, tác phẩm, dịch thuật và cộng đồng đều dùng được ngay. %s" % [app.store.role_name(), requirement], 9, UiKit.INK_2))
	var btn := UiKit.button("Đăng tác phẩm đầu tiên", true, 10)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.pressed.connect(func() -> void: app.show_publish_story())
	box.add_child(btn)
	return card


func _money_line(label_text: String, value: String, tone: Color, strong: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := UiKit.label(label_text, 9 if not strong else 10, UiKit.INK_2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(UiKit.label(value, 11 if strong else 10, tone, strong))
	return row


class TrendChart:
	extends Control

	var values: Array = []
	var line_color := Color("#e7c184")
	var fill_color := Color(0.91, 0.76, 0.52, 0.16)
	var grid_color := Color(1, 1, 1, 0.07)

	func setup(p_values: Array, p_line: Color) -> TrendChart:
		values = p_values.duplicate()
		line_color = p_line
		fill_color = Color(p_line.r, p_line.g, p_line.b, 0.14)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if values.size() < 2 or size.x <= 4.0 or size.y <= 8.0:
			return
		var top := 7.0
		var bottom := size.y - 2.0
		var peak := 1.0
		var low := 1.0e9
		for value in values:
			peak = maxf(peak, float(value))
			low = minf(low, float(value))
		peak *= 1.06
		low *= 0.8
		for i in 3:
			var y := lerpf(top, bottom, float(i) / 2.0)
			draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1.0, true)
		var points := _smooth_points(top, bottom, low, peak)
		if points.size() < 2:
			return
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			draw_colored_polygon(PackedVector2Array([a, b, Vector2(b.x, bottom), Vector2(a.x, bottom)]), fill_color)
		draw_polyline(points, line_color, 1.7, true)
		var last := points[points.size() - 1]
		draw_line(Vector2(last.x, top), Vector2(last.x, bottom), Color(line_color.r, line_color.g, line_color.b, 0.16), 1.0, true)
		draw_circle(last, 3.8, Color(0.12, 0.17, 0.14))
		draw_circle(last, 2.6, line_color)

	func _smooth_points(top: float, bottom: float, low: float, peak: float) -> PackedVector2Array:
		var raw: Array = []
		for i in values.size():
			var x := float(i) / float(values.size() - 1) * size.x
			var norm := (float(values[i]) - low) / maxf(1.0, peak - low)
			var y := bottom - clampf(norm, 0.0, 1.0) * (bottom - top)
			raw.append(Vector2(x, y))
		var out := PackedVector2Array()
		for i in raw.size() - 1:
			var p0: Vector2 = raw[maxi(i - 1, 0)]
			var p1: Vector2 = raw[i]
			var p2: Vector2 = raw[i + 1]
			var p3: Vector2 = raw[mini(i + 2, raw.size() - 1)]
			for step in 8:
				out.append(_catmull(p0, p1, p2, p3, float(step) / 8.0))
		out.append(raw[raw.size() - 1])
		return out

	func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
		var t2 := t * t
		var t3 := t2 * t
		return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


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


