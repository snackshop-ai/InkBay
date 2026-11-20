class_name MStudioView
extends Control

const CHART := [140000, 220000, 180000, 320000, 260000, 410000, 380000]
const DAYS := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

const SEGMENTS := [
	{"key": "dashboard", "label": "Tổng quan", "index": "01 — SỨC KHỎE KÊNH"},
	{"key": "works", "label": "Tác phẩm", "index": "02 — TÁC PHẨM & CHƯƠNG"},
	{"key": "localization", "label": "Dịch thuật", "index": "03 — TRUNG TÂM DỊCH THUẬT"},
	{"key": "finance", "label": "Tài chính", "index": "04 — TÀI CHÍNH & VÍ"},
	{"key": "community", "label": "Cộng đồng", "index": "05 — CỘNG ĐỒNG & BẢN QUYỀN"}
]

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
const LANG_ORDER := ["en", "ja", "ko", "es", "fr", "th", "zh"]

static var _seeded := false
static var lang_versions := {}
static var project_splits := {}
static var translator_requests: Array = []
static var votes := {}
static var extra_polls: Array = []
static var replies := {}
static var stamps := {}

var app: Control
var col: VBoxContainer


func build(p_app: Control) -> void:
	app = p_app
	_seed_demo()
	_ensure_stamps()

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var head_wrap := MarginContainer.new()
	head_wrap.add_theme_constant_override("margin_left", 20)
	head_wrap.add_theme_constant_override("margin_right", 20)
	head_wrap.add_theme_constant_override("margin_top", 6)
	head_wrap.add_theme_constant_override("margin_bottom", 3)
	head_wrap.add_child(_header())
	root.add_child(head_wrap)

	var seg_wrap := MarginContainer.new()
	seg_wrap.add_theme_constant_override("margin_left", 14)
	seg_wrap.add_theme_constant_override("margin_right", 14)
	seg_wrap.add_theme_constant_override("margin_bottom", 6)
	seg_wrap.add_child(_segments())
	root.add_child(seg_wrap)

	var page: Dictionary = MobileUi.page(20, 2, 30)
	var scroll: ScrollContainer = page["scroll"]
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	col = page["col"]
	col.add_theme_constant_override("separation", 15)
	col.add_child(_author_strip())
	col.add_child(_section_intro())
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


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", -1)
	text.add_child(UiKit.tracked("CREATOR STUDIO", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Sáng tác", 26, UiKit.INK, true))
	var profile: Dictionary = app.store.author_profile(_author())
	text.add_child(UiKit.label("%s · %d truyện · %s theo dõi" % [_author(), _my_stories().size(), MobileUi.followers(int(profile.get("followers", 0)))], 8, UiKit.MUTED))
	row.add_child(text)
	var kyc := UiKit.badge("KYC ✓", UiKit.OK, UiKit.OK_SOFT)
	kyc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(kyc)
	return row


func _segments() -> Control:
	var strip := MobileUi.strip(34, 6)
	var box: HBoxContainer = strip["box"]
	for seg in SEGMENTS:
		var key := str(seg.get("key", ""))
		var active: bool = str(app.studio_section) == key
		var chip := Button.new()
		chip.text = str(seg.get("label", ""))
		chip.focus_mode = Control.FOCUS_NONE
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", 9)
		chip.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if active else UiKit.SURFACE, 999, UiKit.ACCENT if active else UiKit.LINE_STRONG, 1, Vector4(10, 6, 10, 6)))
		chip.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_DARK if active else UiKit.PAPER_2, 999, UiKit.ACCENT_DARK if active else UiKit.INK_2, 1, Vector4(10, 6, 10, 6)))
		chip.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_DARK, 999, UiKit.ACCENT_DARK, 1, Vector4(10, 6, 10, 6)))
		chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 999))
		chip.add_theme_color_override("font_color", Color("#fff8f2") if active else UiKit.INK_2)
		chip.add_theme_color_override("font_hover_color", Color("#fff8f2") if active else UiKit.INK)
		chip.add_theme_color_override("font_pressed_color", Color("#fff8f2"))
		var target := key
		chip.pressed.connect(func() -> void: _go(target))
		box.add_child(chip)
	return strip["scroll"]


func _section_intro() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var meta := _segment_meta()
	row.add_child(UiKit.tracked(str(meta.get("index", "01 — SỨC KHỎE KÊNH")), 8, UiKit.ACCENT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	var cap := UiKit.label(_caption(), 8, UiKit.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(cap)
	return row


func _segment_meta() -> Dictionary:
	for seg in SEGMENTS:
		if str(seg.get("key", "")) == str(app.studio_section):
			return seg
	return SEGMENTS[0]


func _caption() -> String:
	match str(app.studio_section):
		"works":
			var chapters := 0
			for story in _my_stories():
				chapters += app.store.chapters_of(str(story.get("id", ""))).size()
			return "%d truyện · %d chương" % [_my_stories().size(), chapters]
		"localization":
			return "%d dự án · %d chờ duyệt" % [_projects().size(), _pending_requests()]
		"finance":
			return "Kỳ 15/11 đang xử lý"
		"community":
			return "%d bình luận mới" % _comments().size()
		_:
			return "30 ngày · %s" % _author()


func _go(key: String) -> void:
	if str(app.studio_section) == key:
		return
	app.studio_section = key
	app.show_studio()


func _author_strip() -> Control:
	var strip := MobileUi.strip(32, 7)
	var box: HBoxContainer = strip["box"]
	for author in app.store.authors():
		var author_name := str(author.get("name", ""))
		var chip := UiKit.chip(author_name, author_name == app.store.creator_author, 10)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.pressed.connect(func() -> void:
			if app.store.creator_author == author_name:
				return
			app.store.creator_author = author_name
			app.store.save_settings()
			app.show_studio()
		)
		box.add_child(chip)
	return strip["scroll"]


func _build_dashboard() -> void:
	col.add_child(_dash_hero())
	col.add_child(_dash_kpis())
	col.add_child(_tasks_card())
	col.add_child(_quick_actions())
	col.add_child(_reward_card())


func _dash_hero() -> Control:
	var stats: Dictionary = app.store.creator_stats(_author())
	var revenue := int(stats.get("revenue", 0))
	var holding := int(stats.get("holding", 0))
	var pending := int(round(float(revenue) * 0.4 / 1000.0)) * 1000
	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 258)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 22, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(0, 0, 0, 0)))
	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(Color("#2b3d34"), Color("#18231e"))
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(wash)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 13)
	card.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	pad.add_child(box)

	var top := HBoxContainer.new()
	top.add_child(UiKit.tracked("DOANH THU ĐÃ CHỐT · 30 NGÀY", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("+18%", UiKit.PINE, UiKit.OK_SOFT))
	box.add_child(top)
	box.add_child(UiKit.label(UiKit.money(revenue), 30, UiKit.CREAM, true))

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	meta.add_child(UiKit.label("Khả dụng %s" % UiKit.money(holding), 8, Color(0.96, 0.92, 0.85, 0.66)))
	var mfill := Control.new()
	mfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mfill)
	meta.add_child(UiKit.label("Chờ chốt %s" % UiKit.money(pending), 8, UiKit.GOLD_BRIGHT))
	box.add_child(meta)

	var chart_head := HBoxContainer.new()
	var chart_label := UiKit.label("Dòng tiền 7 ngày", 8, Color(0.96, 0.92, 0.85, 0.45))
	chart_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_head.add_child(chart_label)
	var total := 0
	for value in CHART:
		total += int(value)
	chart_head.add_child(UiKit.label(MobileUi.short_money(total) + "đ", 9, UiKit.GOLD_BRIGHT))
	box.add_child(chart_head)

	var max_value := 1
	for value in CHART:
		max_value = maxi(max_value, int(value))
	var bars := HBoxContainer.new()
	bars.custom_minimum_size = Vector2(0, 50)
	bars.add_theme_constant_override("separation", 7)
	box.add_child(bars)
	for i in CHART.size():
		var value := int(CHART[i])
		var bar_col := VBoxContainer.new()
		bar_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_col.alignment = BoxContainer.ALIGNMENT_END
		bar_col.add_theme_constant_override("separation", 3)
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bar_col.add_child(gap)
		var bar := PanelContainer.new()
		bar.custom_minimum_size = Vector2(12, 4.0 + 34.0 * float(value) / float(max_value))
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tone := UiKit.GOLD_BRIGHT if i == CHART.size() - 1 else Color(0.96, 0.92, 0.85, 0.24)
		bar.add_theme_stylebox_override("panel", UiKit.box(tone, 3, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		bar_col.add_child(bar)
		var day := UiKit.label(str(DAYS[i]), 7, Color(0.96, 0.92, 0.85, 0.38))
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_col.add_child(day)
		bars.add_child(bar_col)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var payout := UiKit.cream_button("Giải ngân", 11)
	payout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	payout.pressed.connect(_open_payout)
	actions.add_child(payout)
	var reconcile := UiKit.ghost_light("Đối soát", 11)
	reconcile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reconcile.pressed.connect(_open_reconcile)
	actions.add_child(reconcile)
	box.add_child(actions)
	return card


func _dash_kpis() -> Control:
	var stats: Dictionary = app.store.creator_stats(_author())
	var reads := 0
	for story in _my_stories():
		reads += int(story.get("reads", 0))
	var profile: Dictionary = app.store.author_profile(_author())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(_stat_tile("LƯỢT ĐỌC · 30 NGÀY", MobileUi.compact(reads), "+12% tuần này", UiKit.INK))
	grid.add_child(_stat_tile("NGƯỜI THEO DÕI", MobileUi.followers(int(profile.get("followers", 0))), "+128 trong tuần", UiKit.INK))
	grid.add_child(_stat_tile("TỶ LỆ MỞ KHOÁ", "7,4%", "+0,8 điểm", UiKit.ACCENT))
	grid.add_child(_stat_tile("XP TUẦN", UiKit.group_int(int(stats.get("xp", 0))), str(stats.get("rank", "Mới")) + " tuần này", UiKit.GOLD))
	return grid


func _stat_tile(title: String, value: String, delta: String, color: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 10, 11, 10))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 7, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 19, color, true))
	box.add_child(UiKit.label(delta, 8, UiKit.MUTED))
	return card


func _tasks_card() -> Control:
	var pending := _pending_requests()
	var unstamped := 0
	for story in _my_stories():
		if not bool(_stamp_for(story).get("verified", false)):
			unstamped += 1
	var pending_title := "%d dịch giả chờ duyệt" % pending
	var pending_badge := str(pending)
	if pending == 0:
		pending_title = "Không còn hồ sơ dịch chờ duyệt"
		pending_badge = "✓"
	var stamp_title := "%d truyện chưa có dấu thời gian" % unstamped
	var stamp_badge := str(unstamped)
	if unstamped == 0:
		stamp_title = "Bản quyền đã được ghi nhận"
		stamp_badge = "✓"
	var rows := [
		{"title": pending_title, "sub": "Duyệt hồ sơ để mở bản dịch mới", "badge": pending_badge, "tone": UiKit.GOLD, "go": "localization"},
		{"title": "Kỳ giải ngân 15/11 đang xử lý", "sub": "980.000đ · dự kiến 17/11", "badge": "1", "tone": UiKit.OK, "go": "finance"},
		{"title": "3 bình luận chưa trả lời", "sub": "Tương tác 24 giờ tăng 18%", "badge": "3", "tone": UiKit.ACCENT, "go": "community"},
		{"title": stamp_title, "sub": "Hash on-chain bảo vệ nội dung", "badge": stamp_badge, "tone": UiKit.GOLD, "go": "community"}
	]
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Cần bạn xử lý", 16, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge(str(rows.size()), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(head)
	for i in rows.size():
		var item: Dictionary = rows[i]
		var tone: Color = item.get("tone", UiKit.MUTED)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		row.add_child(UiKit.dot(tone, 7))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 1)
		var t := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(t)
		var sub := UiKit.label(str(item.get("sub", "")), 8, UiKit.MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(sub)
		row.add_child(text)
		row.add_child(UiKit.badge(str(item.get("badge", "")), tone, UiKit.PAPER_DEEP))
		var chevron := UiKit.label("›", 15, UiKit.MUTED)
		chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chevron)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 7)
		pad.add_theme_constant_override("margin_bottom", 7)
		pad.add_child(row)
		var target := str(item.get("go", "dashboard"))
		MobileUi.press(pad, func() -> void: _go(target))
		box.add_child(pad)
		if i < rows.size() - 1:
			box.add_child(UiKit.vline(1, UiKit.LINE))
	return card


func _quick_actions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var create := UiKit.button("＋ Truyện mới", true, 11)
	create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create.custom_minimum_size = Vector2(0, 40)
	create.pressed.connect(_open_create)
	row.add_child(create)
	var publish := UiKit.ghost_button("Đăng chương", 11)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 40)
	publish.pressed.connect(func() -> void:
		var stories := _my_stories()
		if stories.is_empty():
			_open_create()
		else:
			_open_publish(stories[0])
	)
	row.add_child(publish)
	return row


func _reward_card() -> Control:
	var stats: Dictionary = app.store.creator_stats(_author())
	var xp := int(stats.get("xp", 0))
	var goal := 2500
	var card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.4), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Điểm thưởng sáng tác", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge(str(stats.get("rank", "Mới")) + " tuần này", UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(head)
	box.add_child(UiKit.progress(float(xp), float(goal), UiKit.GOLD, 6))
	var left := maxi(0, goal - xp)
	box.add_child(UiKit.label("%s / %s XP · còn %s XP tới mốc thưởng" % [UiKit.group_int(xp), UiKit.group_int(goal), UiKit.group_int(left)], 9, UiKit.MUTED))
	box.add_child(UiKit.label("Mỗi 100 XP đổi 1 READ · thưởng chốt vào thứ Hai.", 8, UiKit.MUTED))
	return card

func _build_works() -> void:
	var stories := _my_stories()
	var chapters := 0
	var langs := 0
	for story in stories:
		chapters += app.store.chapters_of(str(story.get("id", ""))).size()
		langs += _languages_for(story).size()
	col.add_child(_works_summary(stories.size(), chapters, langs))
	col.add_child(MobileUi.section("Tác phẩm của bạn", "＋ Truyện mới", _open_create, 17))
	if stories.is_empty():
		col.add_child(MobileUi.empty_card("Chưa có truyện nào", "Bắt đầu bằng một chương ngắn. Bạn có thể đặt giá mở khoá và bán Story Pass ngay.", "Tạo truyện đầu tiên", _open_create))
	else:
		for story in stories:
			col.add_child(_story_card(story))
	col.add_child(UiKit.wrap("Chương ngoài số chương miễn phí bán theo giá truyện. Bản dịch chia doanh thu tự động theo tỷ lệ ở tab Dịch thuật.", 9, UiKit.MUTED))


func _works_summary(story_count: int, chapter_count: int, lang_count: int) -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.2), 1, Vector4(12, 11, 12, 11))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.add_child(_dark_stat("TRUYỆN", str(story_count)))
	row.add_child(_dark_rule())
	row.add_child(_dark_stat("CHƯƠNG", str(chapter_count)))
	row.add_child(_dark_rule())
	row.add_child(_dark_stat("BẢN DỊCH", str(lang_count)))
	card.add_child(row)
	return card


func _dark_stat(title: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var v := UiKit.label(value, 20, UiKit.CREAM, true)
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


func _story_card(story: Dictionary) -> Control:
	var story_ref := story
	var story_id := str(story.get("id", ""))
	var chapters_count: int = app.store.chapters_of(story_id).size()
	var langs := _languages_for(story).size()
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 11)
	box.add_child(top)
	top.add_child(MobileUi.cover(story, 44, 58, 14, 9, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	top.add_child(info)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	var title := UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(title)
	var done := str(story.get("status", "")) == "Hoàn thành"
	title_row.add_child(UiKit.badge("Hoàn thành" if done else "Đang ra", UiKit.OK if done else UiKit.ACCENT, UiKit.OK_SOFT if done else UiKit.ACCENT_SOFT))
	info.add_child(title_row)
	var meta_line := UiKit.label("%d chương · %d bản dịch · %s lượt đọc" % [chapters_count, langs, MobileUi.compact(int(story.get("reads", 0)))], 8, UiKit.MUTED)
	meta_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta_line)
	var revenue := UiKit.label("≈ " + MobileUi.short_money(_story_revenue(story)), 11, UiKit.GOLD)
	revenue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(revenue)

	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 6)
	meta.add_theme_constant_override("v_separation", 5)
	var price := int(story.get("price", 0))
	meta.add_child(UiKit.badge("Mở khoá " + ("miễn phí" if price == 0 else UiKit.money(price)), UiKit.INK_2, UiKit.PAPER_DEEP))
	var pass_price := float(story.get("pass_price", 0.0))
	if pass_price > 0.0:
		meta.add_child(UiKit.badge("Pass %.1f USDC" % pass_price, UiKit.GOLD, UiKit.WARN_BG))
	meta.add_child(UiKit.badge("On-chain ✓", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(meta)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var edit := UiKit.button("Sửa truyện", false, 10)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 34)
	edit.pressed.connect(func() -> void: _open_edit(story_ref))
	actions.add_child(edit)
	var publish := UiKit.button("Đăng chương", true, 10)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 34)
	publish.pressed.connect(func() -> void: _open_publish(story_ref))
	actions.add_child(publish)
	box.add_child(actions)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	tools.add_child(_small_action("Chương · %d" % chapters_count, func() -> void: _open_chapters(story_ref)))
	tools.add_child(_small_action("Ngôn ngữ · %d" % langs, func() -> void: _open_languages(story_ref)))
	tools.add_child(_small_action("Giá & Pass", func() -> void: _open_pricing(story_ref)))
	box.add_child(tools)
	return card


func _small_action(text: String, callback: Callable) -> Button:
	var btn := UiKit.button(text, false, 9)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 30)
	btn.clip_text = true
	btn.pressed.connect(callback)
	return btn


func _open_chapters(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chương & giá khoá", 560.0)
	var box: VBoxContainer = sheet["box"]
	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var free := int(story.get("free_count", 3))
	var price := int(story.get("price", 0))
	var free_count := mini(free, chapters.size())
	box.add_child(UiKit.wrap("%d chương · %d miễn phí · %d trả phí" % [chapters.size(), free_count, maxi(0, chapters.size() - free)], 10, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER, 14, UiKit.LINE, 1, Vector4(12, 4, 12, 4))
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
		row.add_child(UiKit.badge("Miễn phí" if is_free else UiKit.money(price), UiKit.OK if is_free else UiKit.GOLD, UiKit.OK_SOFT if is_free else UiKit.WARN_BG))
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
	var story_ref := story
	publish.pressed.connect(func() -> void: _open_publish(story_ref))
	actions.add_child(publish)
	var pricing := UiKit.ghost_button("Cấu hình giá khoá", 11)
	pricing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pricing.pressed.connect(func() -> void: _open_pricing(story_ref))
	actions.add_child(pricing)
	box.add_child(actions)


func _open_pricing(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Giá khoá & Story Pass", 470.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	var form := {"price": str(int(story.get("price", 0))), "pass": str(float(story.get("pass_price", 0.0)))}
	box.add_child(UiKit.wrap("Áp dụng cho mọi chương ngoài %d chương miễn phí của “%s”." % [int(story.get("free_count", 3)), str(story.get("title", ""))], 10, UiKit.MUTED))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void: form["price"] = value))
	box.add_child(_choice_row("Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"], ["5.9", "5,9 USDC"]], form["pass"], func(value: String) -> void: form["pass"] = value))
	var info := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 3)
	info.add_child(info_box)
	info_box.add_child(UiKit.label("Tác giả nhận 88% mỗi giao dịch", 10, UiKit.OK))
	info_box.add_child(UiKit.wrap("Phí nền tảng 12%. Bản dịch được chia theo tỷ lệ dự án và trừ từ phần tác giả.", 8, UiKit.MUTED))
	box.add_child(info)
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Lưu giá"
	save.pressed.connect(func() -> void:
		app.store.update_story(str(story_ref.get("id", "")), {"price": int(form["price"]), "pass_price": float(form["pass"])})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã cập nhật giá khoá và Story Pass")
	)
	box.add_child(actions["row"])


func _open_languages(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Phiên bản ngôn ngữ", 560.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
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
		_go("localization")
	)
	box.add_child(manage)


func _language_row(version: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var code := str(version.get("code", "vi"))
	var tone := UiKit.ACCENT if code == "vi" else UiKit.PINE_2
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(34, 34)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UiKit.box(tone, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var code_label := UiKit.label(code.to_upper(), 9, UiKit.CREAM, true)
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(code_label)
	row.add_child(chip)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	info.add_child(UiKit.label(str(version.get("name", "")), 11, UiKit.INK, true))
	var sub := UiKit.label("%s · %s" % [str(version.get("translator", "")), str(version.get("status", ""))], 8, UiKit.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(sub)
	var progress := int(version.get("progress", 0))
	if progress > 0 and progress < 100:
		info.add_child(UiKit.progress(float(progress), 100.0, UiKit.ACCENT, 3))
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


func _build_localization() -> void:
	var projects := _projects()
	var pending := _pending_requests()
	var share_total := int(round(float(app.store.creator_stats(_author()).get("revenue", 0)) * 0.18))
	var summary := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.2), 1, Vector4(12, 11, 12, 11))
	var srow := HBoxContainer.new()
	srow.add_child(_dark_stat("DỰ ÁN", str(projects.size())))
	srow.add_child(_dark_rule())
	srow.add_child(_dark_stat("CHỜ DUYỆT", str(pending)))
	srow.add_child(_dark_rule())
	srow.add_child(_dark_stat("CHIA DỊCH GIẢ", UiKit.money(share_total)))
	summary.add_child(srow)
	col.add_child(summary)
	col.add_child(MobileUi.section("Duyệt dịch giả", "", Callable(), 16))
	for i in translator_requests.size():
		col.add_child(_request_card(translator_requests[i], i))
	col.add_child(MobileUi.section("Dự án bản dịch", "＋ Mời dịch giả", _open_invite, 16))
	for project in projects:
		col.add_child(_project_card(project))
	col.add_child(UiKit.wrap("Dịch giả nhận phần chia trên mỗi lượt mở khoá bản dịch, tự động ghi nhận on-chain.", 9, UiKit.MUTED))


func _request_card(req: Dictionary, index: int) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var status := str(req.get("status", "pending"))
	var name := str(req.get("name", ""))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var colors := [UiKit.ACCENT, UiKit.PINE_2, UiKit.GOLD]
	top.add_child(MobileUi.avatar(name, colors[index % colors.size()], 36, 13))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	info.add_child(UiKit.label(name, 12, UiKit.INK, true))
	var quality := ("%.1f" % float(req.get("quality", 0.0))).replace(".", ",")
	var meta := UiKit.label("%s → %s · %s★ · %d chương mẫu" % [str(req.get("from", "VI")), str(req.get("to", "EN")), quality, int(req.get("chapters", 0))], 8, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta)
	top.add_child(info)
	if status == "pending":
		top.add_child(UiKit.badge("Chờ duyệt", UiKit.WARN_INK, UiKit.WARN_BG))
	elif status == "approved":
		top.add_child(UiKit.badge("Đã duyệt", UiKit.OK, UiKit.OK_SOFT))
	else:
		top.add_child(UiKit.badge("Đã từ chối", UiKit.MUTED, UiKit.PAPER_DEEP))
	box.add_child(top)
	if status == "pending":
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 8)
		var approve := UiKit.button("Duyệt dịch giả", true, 10)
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
		box.add_child(UiKit.label("Đủ điều kiện nhận chia doanh thu bản dịch · thanh toán theo kỳ.", 8, UiKit.MUTED))
	return card


func _review_request(req_id: String, status: String) -> void:
	for req in translator_requests:
		if str(req.get("id", "")) == req_id:
			req["status"] = status
	app.show_studio()
	app.toast("Đã duyệt dịch giả" if status == "approved" else "Đã từ chối hồ sơ dịch giả")


func _project_card(project: Dictionary) -> Control:
	var story: Dictionary = project.get("story", {})
	var split := _split_of(project)
	var progress := int(project.get("progress", 0))
	var total: int = app.store.chapters_of(str(story.get("id", ""))).size()
	var approved := int(round(float(progress) / 100.0 * float(total)))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	var code := str(project.get("code", "en")).to_upper()
	var tone := UiKit.PINE_2
	if code == "JA":
		tone = UiKit.GOLD
	elif code == "ES":
		tone = UiKit.ACCENT
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(34, 34)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UiKit.box(tone, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var code_label := UiKit.label(code, 9, UiKit.CREAM, true)
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(code_label)
	top.add_child(chip)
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
	line.add_child(UiKit.label("%d%% hoàn thành" % progress, 8, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(fill)
	line.add_child(UiKit.label("%d/%d chương" % [approved, total], 8, UiKit.MUTED))
	box.add_child(line)
	box.add_child(UiKit.progress(float(progress), 100.0, UiKit.OK if progress >= 100 else UiKit.ACCENT, 5))

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	bottom.add_child(UiKit.badge("Tác giả %d · Dịch giả %d" % [int(split[0]), int(split[1])], UiKit.INK_2, UiKit.PAPER_DEEP))
	var bfill := Control.new()
	bfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(bfill)
	var project_ref := project
	var ratio := UiKit.button("Tỷ lệ", false, 9)
	ratio.custom_minimum_size = Vector2(0, 28)
	ratio.pressed.connect(func() -> void: _open_split(project_ref))
	bottom.add_child(ratio)
	var chapters := UiKit.button("Chương dịch", false, 9)
	chapters.custom_minimum_size = Vector2(0, 28)
	chapters.pressed.connect(func() -> void: _open_translation_chapters(project_ref))
	bottom.add_child(chapters)
	box.add_child(bottom)
	return card


func _open_split(project: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Tỷ lệ chia bản dịch", 430.0)
	var box: VBoxContainer = sheet["box"]
	var split := _split_of(project)
	var current := int(split[0])
	var project_ref := project
	var form := {"author": current}
	box.add_child(UiKit.label("%s · %s" % [str(project.get("name", "")), str(project.get("story", {}).get("title", ""))], 10, UiKit.MUTED))
	var preview := UiKit.label(_split_preview(current), 11, UiKit.OK)
	box.add_child(_choice_row("Tác giả nhận", [["80", "80 / 20"], ["70", "70 / 30"], ["60", "60 / 40"], ["50", "50 / 50"]], str(current), func(value: String) -> void:
		form["author"] = int(value)
		preview.text = _split_preview(int(value))
	))
	box.add_child(preview)
	box.add_child(UiKit.wrap("Tự động chia mỗi lượt mở khoá bản dịch. Dịch giả nhận phần của mình ngay khi giao dịch được xác nhận trên chuỗi.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.text = "Lưu tỷ lệ"
	save.pressed.connect(func() -> void:
		var author_share := int(form["author"])
		project_splits[str(project_ref.get("id", "p1"))] = [author_share, 100 - author_share]
		app._close_sheets()
		app.show_studio()
		app.toast("Đã lưu tỷ lệ %d / %d cho bản dịch" % [author_share, 100 - author_share])
	)
	box.add_child(actions["row"])


func _split_preview(author_share: int) -> String:
	var translator_share := 100 - author_share
	return "Trên 100.000đ: tác giả %s · dịch giả %s" % [UiKit.money(author_share * 1000), UiKit.money(translator_share * 1000)]


func _open_invite() -> void:
	var sheet: Dictionary = app.open_sheet("Mời dịch giả", 470.0)
	var box: VBoxContainer = sheet["box"]
	var form := {"code": "en"}
	box.add_child(UiKit.wrap("Mời cộng tác viên dịch truyện của bạn. Dịch giả được duyệt sẽ thấy chương trong không gian làm việc riêng.", 9, UiKit.MUTED))
	box.add_child(_choice_row("Ngôn ngữ cần dịch", [["en", "English"], ["ja", "日本語"], ["ko", "한국어"], ["es", "Español"], ["fr", "Français"]], form["code"], func(value: String) -> void: form["code"] = value))
	box.add_child(UiKit.label("Tài khoản hoặc email dịch giả", 10, UiKit.MUTED))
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
		app.toast("Đã gửi lời mời dịch %s" % str(LANG_NAMES.get(str(form["code"]), str(form["code"])).to_upper()))
	)
	box.add_child(send)
	var note := UiKit.ghost_button("Huỷ", 10)
	note.pressed.connect(func() -> void: app._close_sheets())
	box.add_child(note)


func _open_translation_chapters(project: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chương dịch", 540.0)
	var box: VBoxContainer = sheet["box"]
	var story: Dictionary = project.get("story", {})
	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var progress := int(project.get("progress", 0))
	var approved := int(round(float(progress) / 100.0 * float(chapters.size())))
	box.add_child(UiKit.wrap("%s · %s · %d/%d chương đã duyệt" % [str(project.get("name", "")), str(project.get("translator", "")), approved, chapters.size()], 9, UiKit.MUTED))
	var panel := UiKit.panel(UiKit.PAPER, 14, UiKit.LINE, 1, Vector4(12, 4, 12, 4))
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
	var note := UiKit.wrap("Bản dịch đã duyệt sẽ xuất bản cùng chương gốc và chia doanh thu theo tỷ lệ dự án.", 9, UiKit.MUTED)
	box.add_child(note)

func _build_finance() -> void:
	var stats: Dictionary = app.store.creator_stats(_author())
	var revenue := int(stats.get("revenue", 0))
	var holding := int(stats.get("holding", 0))
	var pending := int(round(float(revenue) * 0.4 / 1000.0)) * 1000
	var paid := maxi(0, revenue - holding - pending)
	col.add_child(_finance_hero(holding, pending, paid))
	col.add_child(_payout_timeline(holding, pending, paid))
	col.add_child(_revenue_sources(revenue))
	col.add_child(_ledger_card())
	col.add_child(UiKit.wrap("Tác giả nhận 88% mỗi giao dịch · phần dịch chia theo tỷ lệ dự án · giữ 10 ngày để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


func _finance_hero(holding: int, pending: int, paid: int) -> Control:
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.22), 1, Vector4(16, 14, 16, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("SỐ DƯ KHẢ DỤNG", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label(UiKit.money(holding), 30, UiKit.CREAM, true))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	meta.add_child(UiKit.label("Chờ chốt %s" % UiKit.money(pending), 8, Color(0.96, 0.92, 0.85, 0.66)))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(fill)
	meta.add_child(UiKit.label("Đã nhận %s" % UiKit.money(paid), 8, Color(0.96, 0.92, 0.85, 0.66)))
	box.add_child(meta)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var payout := UiKit.cream_button("Giải ngân", 11)
	payout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	payout.pressed.connect(_open_payout)
	actions.add_child(payout)
	var ledger := UiKit.ghost_light("Sao kê", 11)
	ledger.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger.pressed.connect(_open_ledger_sheet)
	actions.add_child(ledger)
	box.add_child(actions)
	return card


func _payout_timeline(holding: int, pending: int, paid: int) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Trạng thái giải ngân", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge("2 kỳ / tháng", UiKit.MUTED, UiKit.PAPER_DEEP))
	box.add_child(head)
	var rows := [
		{"date": "01/11", "amount": UiKit.money(paid), "status": "Đã chuyển", "tone": UiKit.OK, "bg": UiKit.OK_SOFT},
		{"date": "15/11", "amount": UiKit.money(pending), "status": "Đang xử lý", "tone": UiKit.GOLD, "bg": UiKit.WARN_BG},
		{"date": "01/12", "amount": "Dự kiến " + UiKit.money(maxi(holding, pending)), "status": "Sắp tới", "tone": UiKit.MUTED, "bg": UiKit.PAPER_DEEP}
	]
	for i in rows.size():
		var item: Dictionary = rows[i]
		var tone: Color = item.get("tone", UiKit.MUTED)
		var bg: Color = item.get("bg", UiKit.PAPER_DEEP)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		row.add_child(UiKit.dot(tone, 8))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		info.add_child(UiKit.label("Kỳ %s" % str(item.get("date", "")), 10, UiKit.INK))
		info.add_child(UiKit.label(str(item.get("amount", "")), 9, UiKit.MUTED))
		row.add_child(info)
		row.add_child(UiKit.badge(str(item.get("status", "")), tone, bg))
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 6)
		pad.add_child(row)
		box.add_child(pad)
		if i < rows.size() - 1:
			box.add_child(UiKit.vline(1, UiKit.LINE))
	return card


func _revenue_sources(revenue: int) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Nguồn doanh thu · 30 ngày", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.label(UiKit.money(revenue), 10, UiKit.GOLD))
	box.add_child(head)
	var sources := [
		{"label": "Mở khoá chương", "pct": 0.58, "color": UiKit.ACCENT},
		{"label": "Story Pass", "pct": 0.27, "color": UiKit.GOLD},
		{"label": "Bản dịch", "pct": 0.11, "color": UiKit.OK},
		{"label": "Tip từ fan", "pct": 0.04, "color": UiKit.PINE_2}
	]
	for source in sources:
		var color: Color = source.get("color", UiKit.ACCENT)
		var pct := float(source.get("pct", 0.0))
		var amount := int(round(float(revenue) * pct))
		var line := HBoxContainer.new()
		line.add_child(UiKit.label(str(source.get("label", "")), 10, UiKit.INK))
		var lfill := Control.new()
		lfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(lfill)
		line.add_child(UiKit.label(UiKit.money(amount), 9, UiKit.MUTED))
		line.add_child(UiKit.label("  %d%%" % int(round(pct * 100.0)), 9, color))
		box.add_child(line)
		box.add_child(UiKit.progress(pct * 100.0, 100.0, color, 4))
	return card


func _ledger_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Lịch sử auto-split", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var all := UiKit.ghost_button("Xem tất cả", 9)
	all.pressed.connect(_open_ledger_sheet)
	head.add_child(all)
	box.add_child(head)
	var rows := _ledger_rows()
	for i in mini(3, rows.size()):
		var item: Dictionary = rows[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		var name := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(name)
		var sub := UiKit.label("%s · %s" % [str(item.get("story", "")), str(item.get("at", ""))], 8, UiKit.MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(sub)
		row.add_child(info)
		var right := VBoxContainer.new()
		right.custom_minimum_size = Vector2(132, 0)
		right.add_theme_constant_override("separation", 1)
		var net := UiKit.label("+%s" % UiKit.money(int(item.get("net", 0))), 11, UiKit.OK)
		net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(net)
		var split_text := UiKit.label("%s · phí %s · dịch %s" % [UiKit.money(int(item.get("gross", 0))), UiKit.money(int(item.get("fee", 0))), UiKit.money(int(item.get("trans", 0)))], 7, UiKit.MUTED)
		split_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		split_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(split_text)
		row.add_child(right)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 6)
		pad.add_child(row)
		box.add_child(pad)
		if i < 2:
			box.add_child(UiKit.vline(1, UiKit.LINE))
	return card


func _ledger_rows() -> Array:
	var t1 := _story_title(0)
	var t2 := _story_title(1)
	return [
		{"title": "Mở khoá chương 5", "story": t1, "at": "18/11 · 21:04", "gross": 2500, "fee": 300, "trans": 660, "net": 1540, "tx": "0x7f4a…a2c1"},
		{"title": "Story Pass", "story": t1, "at": "18/11 · 18:22", "gross": 124000, "fee": 14880, "trans": 32736, "net": 76384, "tx": "0x2d9e…5b03"},
		{"title": "Mở khoá chương 3", "story": t2, "at": "18/11 · 09:47", "gross": 2500, "fee": 300, "trans": 0, "net": 2200, "tx": "0x9c31…e48f"},
		{"title": "Tip từ fan", "story": t2, "at": "17/11 · 22:10", "gross": 20000, "fee": 2400, "trans": 0, "net": 17600, "tx": "0x51ab…7d92"},
		{"title": "Mở khoá chương 4", "story": t2, "at": "17/11 · 20:33", "gross": 2500, "fee": 300, "trans": 0, "net": 2200, "tx": "0xa3d7…10bc"},
		{"title": "Bản dịch chương 2 · EN", "story": t1, "at": "17/11 · 16:08", "gross": 4000, "fee": 480, "trans": 1056, "net": 2464, "tx": "0x68ef…9a4d"}
	]


func _open_ledger_sheet() -> void:
	var sheet: Dictionary = app.open_sheet("Sao kê auto-split", 600.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Mỗi giao dịch được chia ngay: phí nền tảng 12%, phần dịch giả theo tỷ lệ dự án, phần còn lại vào ví tác giả.", 9, UiKit.MUTED))
	var rows := _ledger_rows()
	for row_data in rows:
		var item: Dictionary = row_data
		var card := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
		var box2 := VBoxContainer.new()
		box2.add_theme_constant_override("separation", 2)
		card.add_child(box2)
		var top := HBoxContainer.new()
		var title := UiKit.label(str(item.get("title", "")), 10, UiKit.INK)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top.add_child(title)
		top.add_child(UiKit.label("+%s" % UiKit.money(int(item.get("net", 0))), 11, UiKit.OK))
		box2.add_child(top)
		box2.add_child(UiKit.label("%s · %s" % [str(item.get("story", "")), str(item.get("at", ""))], 8, UiKit.MUTED))
		box2.add_child(UiKit.label("Gốc %s · phí %s · dịch %s · %s" % [UiKit.money(int(item.get("gross", 0))), UiKit.money(int(item.get("fee", 0))), UiKit.money(int(item.get("trans", 0))), str(item.get("tx", ""))], 7, UiKit.MUTED))
		box.add_child(card)
	box.add_child(UiKit.wrap("Số dư đang giữ 10 ngày trước khi khả dụng để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


func _open_payout() -> void:
	var stats: Dictionary = app.store.creator_stats(_author())
	var holding := int(stats.get("holding", 0))
	var sheet: Dictionary = app.open_sheet("Giải ngân", 470.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.tracked("SỐ TIỀN CÓ THỂ RÚT", 8, UiKit.ACCENT, 2))
	box.add_child(UiKit.label(UiKit.money(holding), 30, UiKit.INK, true))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	for row_data in [["Ngưỡng tối thiểu", "200.000đ"], ["Phí giải ngân", "0đ"], ["Tài khoản nhận", "VCB ••1234 · chính chủ"], ["Thời gian", "1–2 ngày làm việc"]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 10, UiKit.INK_2))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var confirm := UiKit.button("Xác nhận giải ngân", true, 12)
	confirm.disabled = holding < 200000
	confirm.pressed.connect(func() -> void:
		var error: String = app.store.request_payout(_author())
		if error.is_empty():
			app._close_sheets()
			app.show_studio()
			app.toast("Đã tạo lệnh giải ngân, đối soát trong 1–2 ngày")
		else:
			app.toast(error)
	)
	box.add_child(confirm)
	if holding < 200000:
		box.add_child(UiKit.wrap("Số dư khả dụng cần đạt 200.000đ để tạo lệnh giải ngân.", 9, UiKit.MUTED))
	else:
		box.add_child(UiKit.wrap("Tiền về tài khoản đã KYC. Mọi khoản chia dịch giả được xử lý riêng và hiển thị trong sao kê.", 9, UiKit.MUTED))


func _open_reconcile() -> void:
	var stats: Dictionary = app.store.creator_stats(_author())
	var sheet: Dictionary = app.open_sheet("Đối soát doanh thu", 430.0)
	var box: VBoxContainer = sheet["box"]
	var revenue := int(stats.get("revenue", 0))
	var platform := int(round(float(revenue) / 0.88 * 0.12))
	box.add_child(UiKit.label("Kỳ 01–20/11 · %s" % _author(), 10, UiKit.MUTED))
	for row_data in [["Tổng người đọc trả", UiKit.money(revenue + platform), UiKit.INK], ["Nền tảng 12%", "−" + UiKit.money(platform), UiKit.WARN_INK], ["Tác giả 88%", "+" + UiKit.money(revenue), UiKit.OK], ["Đang giữ 10 ngày", UiKit.money(int(stats.get("holding", 0))), UiKit.GOLD]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 11, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 12, row_data[2]))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Mọi giao dịch mở khoá và Pass đều có bút toán đối ứng. Số dư khả dụng chuyển về VCB ••1234 sau 1–2 ngày làm việc.", 9, UiKit.MUTED))

func _open_create() -> void:
	var sheet: Dictionary = app.open_sheet("Truyện mới", 660.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label("Tiêu đề", 10, UiKit.MUTED))
	var title := _line_edit("")
	box.add_child(title)
	box.add_child(UiKit.label("Tóm tắt", 10, UiKit.MUTED))
	var synopsis := _text_area("", 84, "Một đoạn ngắn để người đọc hiểu câu chuyện…")
	box.add_child(synopsis)
	var form := {"genre": "Trinh thám", "price": "2000", "pass": "3.9"}
	box.add_child(_choice_row("Thể loại", [["Trinh thám", "Trinh thám"], ["Lãng mạn", "Lãng mạn"], ["Phiêu lưu", "Phiêu lưu"], ["Khoa học viễn tưởng", "Khoa học viễn tưởng"], ["Đời thường", "Đời thường"]], form["genre"], func(value: String) -> void: form["genre"] = value))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void: form["price"] = value))
	box.add_child(_choice_row("Giá Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"]], form["pass"], func(value: String) -> void: form["pass"] = value))
	box.add_child(UiKit.label("Chương 1", 10, UiKit.MUTED))
	var body := _text_area("", 130, "Viết đoạn mở đầu. Cách nhau một dòng trống giữa các đoạn…")
	box.add_child(body)
	box.add_child(UiKit.wrap("Truyện được ghi nhận bản quyền on-chain khi đăng. Chương đầu tiên luôn miễn phí.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.pressed.connect(func() -> void:
		var story_title := title.text.strip_edges()
		if story_title.is_empty():
			app.toast("Cần có tiêu đề truyện")
			return
		var first := body.text.strip_edges()
		if first.is_empty():
			first = "Chương đầu tiên đã được đăng. Tác giả sẽ sớm cập nhật phần tiếp theo."
		var story: Dictionary = app.store.add_story(app.store.creator_author, story_title, synopsis.text.strip_edges(), str(form["genre"]), int(form["price"]), float(form["pass"]), first)
		app._close_sheets()
		app.studio_section = "works"
		app.show_studio()
		app.toast("Đã tạo truyện “%s”" % str(story.get("title", story_title)))
	)
	box.add_child(actions["row"])


func _open_edit(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Sửa truyện", 610.0)
	var box: VBoxContainer = sheet["box"]
	var story_id := str(story.get("id", ""))
	box.add_child(UiKit.label("Tiêu đề", 10, UiKit.MUTED))
	var title := _line_edit(str(story.get("title", "")))
	box.add_child(title)
	box.add_child(UiKit.label("Tóm tắt", 10, UiKit.MUTED))
	var synopsis := _text_area(str(story.get("synopsis", "")), 104, "Tóm tắt ngắn về truyện…")
	box.add_child(synopsis)
	var form := {"status": str(story.get("status", "Đang ra")), "price": str(int(story.get("price", 0))), "pass": str(float(story.get("pass_price", 0.0)))}
	box.add_child(_choice_row("Trạng thái", [["Đang ra", "Đang ra"], ["Hoàn thành", "Hoàn thành"]], form["status"], func(value: String) -> void: form["status"] = value))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void: form["price"] = value))
	box.add_child(_choice_row("Giá Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"], ["5.9", "5,9 USDC"]], form["pass"], func(value: String) -> void: form["pass"] = value))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
	save.pressed.connect(func() -> void:
		var new_title := title.text.strip_edges()
		if new_title.is_empty():
			app.toast("Tiêu đề không được để trống")
			return
		app.store.update_story(story_id, {
			"title": new_title,
			"synopsis": synopsis.text.strip_edges(),
			"status": form["status"],
			"price": int(form["price"]),
			"pass_price": float(form["pass"])
		})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã cập nhật truyện")
	)
	box.add_child(actions["row"])


func _open_publish(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Đăng chương mới", 650.0)
	var box: VBoxContainer = sheet["box"]
	var story_id := str(story.get("id", ""))
	var next_index: int = app.store.chapters_of(story_id).size() + 1
	box.add_child(UiKit.label("%s · chương %d" % [str(story.get("title", "")), next_index], 10, UiKit.MUTED))
	var title := _line_edit("Chương %d: " % next_index)
	box.add_child(title)
	var body := _text_area("", 250, "Viết hoặc dán nội dung chương. Cách nhau một dòng trống giữa các đoạn…")
	box.add_child(body)
	box.add_child(UiKit.wrap("Chương sẽ đăng ngay. Chương nằm ngoài số chương miễn phí sẽ bán theo giá truyện.", 9, UiKit.MUTED))
	var actions := _form_actions()
	var cancel: Button = actions["cancel"]
	cancel.pressed.connect(func() -> void: app._close_sheets())
	var save: Button = actions["save"]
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
	box.add_child(actions["row"])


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


func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 12)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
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
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.label(label_text, 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array = []
	for option in options:
		var value: String = str(option[0])
		var chip := UiKit.chip(str(option[1]), value == current, 9)
		var reference := chip
		chip.pressed.connect(func() -> void:
			for entry in buttons:
				UiKit.set_chip_state(entry[0], str(entry[1]) == value)
			on_pick.call(value)
		)
		buttons.append([reference, value])
		row.add_child(chip)
	box.add_child(row)
	return box


func _story_revenue(story: Dictionary) -> int:
	return int(round(float(int(story.get("reads", 0))) * 9.0))

func _build_community() -> void:
	col.add_child(MobileUi.section("Tương tác fan", "Kiểm tra đạo văn", _open_scan, 16))
	var comments := _comments()
	for i in comments.size():
		col.add_child(_comment_card(comments[i], i))
	col.add_child(MobileUi.section("Bình chọn cốt truyện", "＋ Bình chọn mới", _open_new_poll, 16))
	col.add_child(_poll_card(_seed_poll()))
	for poll in extra_polls:
		col.add_child(_poll_card(poll))
	col.add_child(MobileUi.section("Bản quyền on-chain", "", Callable(), 16))
	for story in _my_stories():
		col.add_child(_stamp_card(story))
	col.add_child(UiKit.wrap("Dấu thời gian ghi hash nội dung lên Polygon PoS, xác minh công khai mà không lộ bản thảo.", 9, UiKit.MUTED))


func _comment_card(comment: Dictionary, index: int) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var colors := [UiKit.ACCENT, UiKit.PINE_2, UiKit.GOLD]
	row.add_child(MobileUi.avatar(str(comment.get("name", "")), colors[index % colors.size()], 32, 12))
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 3)
	row.add_child(main)
	var head := HBoxContainer.new()
	var name := UiKit.label(str(comment.get("name", "")), 11, UiKit.INK, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(UiKit.label(str(comment.get("time", "")), 8, UiKit.MUTED))
	main.add_child(head)
	main.add_child(UiKit.label(str(comment.get("story", "")), 8, UiKit.ACCENT))
	main.add_child(UiKit.wrap(str(comment.get("text", "")), 11, UiKit.INK_2))
	var foot := HBoxContainer.new()
	foot.add_child(UiKit.label("♡ %d" % int(comment.get("likes", 0)), 8, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	var reply := UiKit.chip("Trả lời", false, 8)
	reply.custom_minimum_size = Vector2(0, 26)
	var comment_ref := comment
	reply.pressed.connect(func() -> void: _open_reply(comment_ref))
	foot.add_child(reply)
	main.add_child(foot)
	var cid := str(comment.get("id", ""))
	if replies.has(cid):
		var rp := PanelContainer.new()
		rp.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 10, Color(0, 0, 0, 0), 0, Vector4(10, 7, 10, 7)))
		rp.add_child(UiKit.wrap("Tác giả: " + str(replies[cid]), 10, UiKit.INK))
		main.add_child(rp)
	return card


func _open_reply(comment: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Trả lời fan", 440.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("%s · %s" % [str(comment.get("name", "")), str(comment.get("story", ""))], 9, UiKit.MUTED))
	box.add_child(UiKit.wrap("“%s”" % str(comment.get("text", "")), 11, UiKit.INK_2, true))
	var body := _text_area("", 96, "Viết trả lời ngắn, thân thiện…")
	box.add_child(body)
	var send := UiKit.button("Gửi trả lời", true, 11)
	var cid := str(comment.get("id", ""))
	send.pressed.connect(func() -> void:
		var text := body.text.strip_edges()
		if text.is_empty():
			app.toast("Cần nhập nội dung trả lời")
			return
		replies[cid] = text
		app._close_sheets()
		app.show_studio()
		app.toast("Đã gửi trả lời tới fan")
	)
	box.add_child(send)
	box.add_child(UiKit.wrap("Trả lời công khai dưới bình luận. Fan nhận thông báo ngay.", 8, UiKit.MUTED))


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
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 13))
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
		var option: Dictionary = options[i]
		var count := int(option.get("count", 0))
		if chosen == i:
			count += 1
		var pct := int(round(100.0 * float(count) / float(maxi(1, effective))))
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT if chosen == i else UiKit.PAPER, 10, UiKit.ACCENT if chosen == i else UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 4)
		var line := HBoxContainer.new()
		line.add_child(UiKit.label(str(option.get("label", "")), 10, UiKit.INK))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(fill)
		line.add_child(UiKit.label("%d%%" % pct, 9, UiKit.ACCENT if chosen == i else UiKit.MUTED))
		line.add_child(UiKit.label(" · %d" % count, 8, UiKit.MUTED))
		row_box.add_child(line)
		row_box.add_child(UiKit.progress(float(pct), 100.0, UiKit.ACCENT if chosen == i else UiKit.LINE_STRONG, 4))
		row.add_child(row_box)
		MobileUi.ignore_mouse(row)
		var option_index := i
		MobileUi.press(row, func() -> void: _vote(pid, option_index))
		box.add_child(row)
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
	var sheet: Dictionary = app.open_sheet("Bình chọn mới", 540.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Hỏi fan về hướng đi tiếp theo. Kết quả hiển thị công khai trong truyện.", 9, UiKit.MUTED))
	box.add_child(UiKit.label("Câu hỏi", 10, UiKit.MUTED))
	var question := _line_edit("")
	question.placeholder_text = "Ví dụ: Nhân vật nên gặp ai tiếp theo?"
	box.add_child(question)
	box.add_child(UiKit.label("Lựa chọn (ít nhất 2)", 10, UiKit.MUTED))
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
		var options: Array = []
		for input in option_inputs:
			var text: String = str(input.text).strip_edges()
			if not text.is_empty():
				options.append({"label": text, "count": 0})
		if q.is_empty() or options.size() < 2:
			app.toast("Cần câu hỏi và ít nhất 2 lựa chọn")
			return
		extra_polls.append({"id": "extra_%d" % extra_polls.size(), "question": q, "days": int(form["days"]), "options": options})
		app._close_sheets()
		app.show_studio()
		app.toast("Đã mở bình chọn mới cho fan")
	)
	box.add_child(create)


func _stamp_card(story: Dictionary) -> Control:
	var stamp := _stamp_for(story)
	var verified := bool(stamp.get("verified", false))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(title)
	top.add_child(UiKit.badge("Đã xác minh" if verified else "Chưa ghi", UiKit.OK if verified else UiKit.WARN_INK, UiKit.OK_SOFT if verified else UiKit.WARN_BG))
	box.add_child(top)
	if verified:
		box.add_child(UiKit.label("%s · block %s · %s" % [str(stamp.get("hash", "")), str(stamp.get("block", "")), str(stamp.get("time", ""))], 8, UiKit.MUTED))
	else:
		box.add_child(UiKit.wrap("Chưa có dấu thời gian. Ghi hash nội dung ngay để có bằng chứng bản quyền công khai.", 9, UiKit.MUTED))
	var foot := HBoxContainer.new()
	foot.add_child(UiKit.label("Polygon PoS", 8, UiKit.MUTED))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	if verified:
		var check := UiKit.ghost_button("Xác minh", 9)
		check.custom_minimum_size = Vector2(0, 30)
		check.pressed.connect(func() -> void:
			app.toast("Hash khớp trên Polygon · block %s" % str(stamp.get("block", "")))
		)
		foot.add_child(check)
	else:
		var create := UiKit.button("Tạo dấu thời gian", true, 9)
		create.custom_minimum_size = Vector2(0, 30)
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
	var sheet: Dictionary = app.open_sheet("Kiểm tra đạo văn", 500.0)
	var box: VBoxContainer = sheet["box"]
	var hero := UiKit.panel(UiKit.OK_SOFT, 14, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.25), 1, Vector4(14, 12, 14, 12))
	var hero_box := VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 2)
	hero.add_child(hero_box)
	hero_box.add_child(UiKit.tracked("KẾT QUẢ QUÉT", 7, UiKit.OK, 1))
	hero_box.add_child(UiKit.label("0 trùng lặp", 24, UiKit.OK, true))
	hero_box.add_child(UiKit.label("12.408 nguồn đã đối chiếu · độ tin cậy 99,2%", 9, UiKit.INK_2))
	box.add_child(hero)
	box.add_child(UiKit.label("Nguồn gần nhất", 10, UiKit.MUTED))
	for row_data in [["blogtruyen archive", "1,2%", "Không đáng kể"], ["archive.org/text", "0,8%", "Không đáng kể"], ["facebook.com/posts", "0,3%", "Không đáng kể"]]:
		var row := HBoxContainer.new()
		row.add_child(UiKit.label(str(row_data[0]), 10, UiKit.INK))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 9, UiKit.MUTED))
		box.add_child(row)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Hệ thống đối chiếu toàn văn với kho nội dung công khai và các truyện đã đăng trên Nét Chữ. Kết quả lưu vào hồ sơ bản quyền.", 9, UiKit.MUTED))
	var rescan := UiKit.button("Quét lại", true, 11)
	rescan.pressed.connect(func() -> void: app.toast("Đã bắt đầu quét lại · khoảng 2 phút"))
	box.add_child(rescan)

static func _seed_demo() -> void:
	if _seeded:
		return
	_seeded = true
	project_splits = {"p1": [70, 30], "p2": [80, 20], "p3": [70, 30]}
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
	replies = {}
	stamps = {}


func _ensure_stamps() -> void:
	var stories := _my_stories()
	for i in stories.size():
		var story_id := str(stories[i].get("id", ""))
		if stamps.has(story_id):
			continue
		if i == 0:
			stamps[story_id] = {"verified": true, "hash": "0x8a3f…c19d", "block": "61.842.310", "time": "18/11 · 09:12", "chain": "Polygon"}
		else:
			stamps[story_id] = {"verified": false, "hash": "", "block": "", "time": "", "chain": "Polygon"}


func _stamp_for(story: Dictionary) -> Dictionary:
	var story_id := str(story.get("id", ""))
	if not stamps.has(story_id):
		stamps[story_id] = {"verified": false, "hash": "", "block": "", "time": "", "chain": "Polygon"}
	return stamps[story_id]


func _author() -> String:
	return str(app.store.creator_author)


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
	if not lang_versions.has(story_id):
		lang_versions[story_id] = []
	var out: Array = lang_versions[story_id]
	var has_vi := false
	for version in out:
		if str(version.get("code", "")) == "vi":
			has_vi = true
	if not has_vi:
		out.push_front({"code": "vi", "name": "Tiếng Việt", "translator": "Bản gốc", "progress": 100, "status": "Đang xuất bản"})
		lang_versions[story_id] = out
	return out


func _projects() -> Array:
	var stories := _my_stories()
	if stories.is_empty():
		return []
	var first: Dictionary = stories[0]
	var second: Dictionary = stories[0]
	if stories.size() > 1:
		second = stories[1]
	return [
		{"id": "p1", "story": first, "code": "en", "name": "English", "translator": "Minh Anh", "progress": 82, "status": "Đang dịch"},
		{"id": "p2", "story": second, "code": "ja", "name": "日本語", "translator": "Sora", "progress": 34, "status": "Đang dịch"},
		{"id": "p3", "story": first, "code": "es", "name": "Español", "translator": "Chưa gán", "progress": 0, "status": "Chờ dịch giả"}
	]


func _split_of(project: Dictionary) -> Array:
	var project_id := str(project.get("id", "p1"))
	if not project_splits.has(project_id):
		project_splits[project_id] = [70, 30]
	return project_splits[project_id]


func _pending_requests() -> int:
	var count := 0
	for req in translator_requests:
		if str(req.get("status", "")) == "pending":
			count += 1
	return count


func _comments() -> Array:
	var t1 := _story_title(0)
	var t2 := _story_title(1)
	return [
		{"id": "c1", "name": "Minh Thư", "story": t1, "time": "12 phút", "text": "Chương 5 đọc xong mà nổi da gà. Chi tiết chiếc phong bì xanh khiến mình đọc lại từ đầu.", "likes": 24},
		{"id": "c2", "name": "Quỳnh Anh", "story": t2, "time": "1 giờ", "text": "Tác giả ơi, nhân vật chính có phải đã biết bí mật từ chương 2 không? Mong chương mới quá.", "likes": 11},
		{"id": "c3", "name": "Gia Bảo", "story": t1, "time": "3 giờ", "text": "Nhịp truyện chậm mà cuốn, mấy đoạn tả biển đọc rất đã. Ủng hộ tác giả!", "likes": 8}
	]
