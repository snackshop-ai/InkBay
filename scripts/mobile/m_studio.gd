class_name MStudioView
extends Control

const CHART := [140000, 220000, 180000, 320000, 260000, 410000, 380000]
const DAYS := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
const WALLET_ADDRESS := "0x7a3F8bE2c1D94aF0b3C5d7E19F2B6c84A0d1E3F7"

const SEGMENTS := [
	{"key": "dashboard", "label": "Tổng quan", "index": "01 — SỨC KHỎE KÊNH"},
	{"key": "works", "label": "Tác phẩm", "index": "02 — TÁC PHẨM & CHƯƠNG"},
	{"key": "localization", "label": "Dịch thuật", "index": "03 — TRUNG TÂM DỊCH THUẬT"},
	{"key": "finance", "label": "Tài chính", "index": "04 — TÀI CHÍNH & VÍ"},
	{"key": "community", "label": "Cộng đồng", "index": "05 — CỘNG ĐỒNG & BẢN QUYỀN"}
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
static var replies := {}
static var stamps := {}
static var chart_range := "7d"
static var works_filter := "all"
static var loc_filter := "pending"
static var comment_filter := "unread"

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
	head_wrap.add_theme_constant_override("margin_top", 5)
	head_wrap.add_theme_constant_override("margin_bottom", 8)
	head_wrap.add_child(_studio_head())
	root.add_child(head_wrap)

	if not app.store.author_badge_active():
		var gate_page: Dictionary = MobileUi.page(18, 6, 30)
		var gate_scroll: ScrollContainer = gate_page["scroll"]
		gate_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(gate_scroll)
		col = gate_page["col"]
		col.add_theme_constant_override("separation", 16)
		_build_gate()
		return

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
		top.add_child(MobileUi.verified_badge("ĐÃ XÁC THỰC", 7))
	else:
		top.add_child(UiKit.badge("CHƯA KÝ QUỸ", UiKit.WARN_INK, UiKit.WARN_BG))
	stack.add_child(top)

	if not app.store.author_badge_active():
		var copy := "Huy hiệu đã bị thu hồi. Quyền đăng bài đang tạm khoá."
		if app.store.author_status() != "revoked":
			copy = "Huy hiệu và toàn bộ công cụ sáng tác mở sau khi ký quỹ 100 Pi."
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
	return int(round(float(_revenue()) * 0.4 / 1000.0)) * 1000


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
	col.add_child(_escrow_card())
	col.add_child(_health_hero())
	col.add_child(_kpi_grid())
	col.add_child(_tasks_card())
	col.add_child(_quick_actions())
	col.add_child(_reward_card())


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
	chart_head.add_child(UiKit.label(MobileUi.short_money(_chart_total()) + " đ", 9, UiKit.GOLD_BRIGHT))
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
			"glyph": "₫", "title": "Kỳ giải ngân 15/11 đang xử lý", "sub": "%s · dự kiến 17/11" % UiKit.money(_pending_amount()),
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


func _quick_actions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var create := UiKit.button("＋ Truyện mới", true, 11)
	create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create.custom_minimum_size = Vector2(0, 42)
	create.pressed.connect(_open_create)
	row.add_child(create)
	var publish := UiKit.ghost_button("Đăng chương", 11)
	publish.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE_STRONG, 1, Vector4(14, 9, 14, 9)))
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 42)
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
	box.add_child(UiKit.label("Mỗi 100 XP đổi 1 READ · thưởng chốt vào thứ Hai.", 8, UiKit.MUTED))
	return card


func _build_works() -> void:
	var stories := _my_stories()
	var chapters := 0
	var langs := 0
	for story in stories:
		chapters += app.store.chapters_of(str(story.get("id", ""))).size()
		langs += _languages_for(story).size()
	col.add_child(_section_head("Tác phẩm của bạn", "%d truyện · %d chương · %d bản dịch đang phát hành" % [stories.size(), chapters, langs], "＋ Truyện mới", _open_create))
	col.add_child(_works_summary(stories.size(), chapters, langs))
	col.add_child(_filter_row([
		["all", "Tất cả %d" % stories.size()],
		["ongoing", "Đang ra"],
		["done", "Hoàn thành"],
		["translated", "Có bản dịch"]
	], works_filter, func(key: String) -> void:
		works_filter = key
		app.show_studio()
	))
	var shown := _filtered_stories()
	if stories.is_empty():
		col.add_child(MobileUi.empty_card("Chưa có truyện nào", "Bắt đầu bằng một chương ngắn. Bạn có thể đặt giá mở khoá và bán Story Pass ngay.", "Tạo truyện đầu tiên", _open_create))
	elif shown.is_empty():
		col.add_child(UiKit.wrap("Không có truyện nào trong bộ lọc này.", 10, UiKit.MUTED))
	else:
		for story in shown:
			col.add_child(_story_card(story))
	col.add_child(UiKit.wrap("Chương ngoài số chương miễn phí bán theo giá truyện. Bản dịch chia doanh thu tự động theo tỷ lệ ở mục Dịch thuật.", 9, UiKit.MUTED))


func _filtered_stories() -> Array:
	var out: Array = []
	for story in _my_stories():
		var done := str(story.get("status", "")) == "Hoàn thành"
		match works_filter:
			"ongoing":
				if not done:
					out.append(story)
			"done":
				if done:
					out.append(story)
			"translated":
				if _languages_for(story).size() > 1:
					out.append(story)
			_:
				out.append(story)
	return out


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


func _story_card(story: Dictionary) -> Control:
	var story_ref := story
	var story_id := str(story.get("id", ""))
	var chapters: Array = app.store.chapters_of(story_id)
	var langs := _languages_for(story).size()
	var verified := bool(_stamp_for(story).get("verified", false))
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 11)
	box.add_child(top)
	top.add_child(MobileUi.cover(story, 50, 66, 17, 10, false))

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
	var done := str(story.get("status", "")) == "Hoàn thành"
	title_row.add_child(UiKit.badge("Hoàn thành" if done else "Đang ra", UiKit.OK if done else UiKit.ACCENT, UiKit.OK_SOFT if done else UiKit.ACCENT_SOFT))
	info.add_child(title_row)

	var meta := UiKit.label("%d chương · %d bản dịch · %s lượt đọc" % [chapters.size(), langs, MobileUi.compact(int(story.get("reads", 0)))], 8, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta)

	var stamp_line := HBoxContainer.new()
	stamp_line.add_theme_constant_override("separation", 5)
	stamp_line.add_child(UiKit.dot(UiKit.OK if verified else UiKit.GOLD, 5))
	stamp_line.add_child(UiKit.label("Đã ghi dấu thời gian" if verified else "Chưa có dấu thời gian", 8, UiKit.OK if verified else UiKit.WARN_INK))
	info.add_child(stamp_line)

	var revenue := VBoxContainer.new()
	revenue.custom_minimum_size = Vector2(64, 0)
	revenue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var amount := UiKit.label("≈ " + MobileUi.short_money(_story_revenue(story)), 12, UiKit.GOLD)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	revenue.add_child(amount)
	var per := UiKit.label("30 ngày", 8, UiKit.MUTED)
	per.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	revenue.add_child(per)
	top.add_child(revenue)

	var prices := HBoxContainer.new()
	prices.add_theme_constant_override("separation", 6)
	var price := int(story.get("price", 0))
	prices.add_child(_mini_chip("Mở khoá " + ("miễn phí" if price == 0 else UiKit.money(price)), UiKit.INK_2, UiKit.PAPER_DEEP))
	var pass_price := float(story.get("pass_price", 0.0))
	if pass_price > 0.0:
		prices.add_child(_mini_chip("Pass " + ("%.1f" % pass_price).replace(".", ",") + " USDC", UiKit.GOLD, UiKit.WARN_BG))
	var pfill := Control.new()
	pfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prices.add_child(pfill)
	prices.add_child(_mini_chip("On-chain ✓" if verified else "On-chain", UiKit.OK if verified else UiKit.MUTED, UiKit.OK_SOFT if verified else UiKit.PAPER_DEEP))
	box.add_child(prices)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var publish := UiKit.button("Đăng chương", true, 11)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.custom_minimum_size = Vector2(0, 38)
	publish.pressed.connect(func() -> void: _open_publish(story_ref))
	actions.add_child(publish)
	var more := UiKit.button("⋯", false, 14)
	more.custom_minimum_size = Vector2(44, 38)
	more.pressed.connect(func() -> void: _open_story_menu(story_ref))
	actions.add_child(more)
	box.add_child(actions)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	tools.add_child(_small_action("Chương %d" % chapters.size(), func() -> void: _open_chapters(story_ref)))
	tools.add_child(_small_action("Ngôn ngữ %d" % langs, func() -> void: _open_languages(story_ref)))
	tools.add_child(_small_action("Giá & Pass", func() -> void: _open_pricing(story_ref)))
	box.add_child(tools)
	return card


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
	box.add_child(_menu_row("Giá & Story Pass", "Giá mở khoá và gói đọc trọn truyện", func() -> void:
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
	var ready: Array = []
	var reviewing := 0
	for item in app.store.translator_applications():
		if str(item.get("author", "")) != _author():
			continue
		if str(item.get("status", "")) == "ready" and bool(item.get("summary_ready", false)):
			ready.append(item)
		elif str(item.get("status", "")) == "reviewing":
			reviewing += 1
	var published: Array = app.store.translator_author_translations()
	var posts: Array = app.store.translator_hiring_posts()
	col.add_child(_section_head("Trung tâm dịch thuật", "%d bản dịch đã phát hành · %d phiên đang thẩm định · %d thẻ chờ duyệt" % [published.size(), reviewing, ready.size()], "＋ Đăng tin tuyển", _open_hiring))
	col.add_child(_author_loc_hero(ready.size(), reviewing, posts.size()))
	col.add_child(_sub_head("Thẻ thẩm định chờ bạn", "", Callable(), ready.size()))
	if ready.is_empty():
		col.add_child(UiKit.wrap("Chưa có thẻ thẩm định nào. Phiên đánh giá tự chốt khi đủ 10 lượt hợp lệ, hoặc hết 48 giờ với tối thiểu 3 lượt.", 9, UiKit.MUTED))
	for item in ready:
		col.add_child(_summary_card(item))
	col.add_child(_sub_head("Tin tuyển đang mở", "＋ Tin tuyển", _open_hiring, posts.size()))
	for post in posts:
		col.add_child(_hiring_row(post))
	col.add_child(_sub_head("Bản dịch đã phát hành", "", Callable(), published.size()))
	if published.is_empty():
		col.add_child(UiKit.wrap("Chưa có bản dịch nào được phát hành.", 9, UiKit.MUTED))
	for item in published:
		col.add_child(_published_row(item))
	col.add_child(UiKit.wrap("Duyệt dịch giả = cấp quyền dịch chính thức và hợp nhất bản dịch thử vào Chương 1. Mỗi giao dịch của phiên bản ngôn ngữ chia 70% tác giả · 20% dịch giả · 10% nền tảng.", 9, UiKit.MUTED))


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
	var form := {"story": str(stories[0].get("id", "")), "code": "en", "share": "20%", "pace": "2 chương/tuần"}
	box.add_child(_choice_row("Bộ truyện", story_options, form["story"], func(value: String) -> void: form["story"] = value))
	box.add_child(_choice_row("Ngôn ngữ cần dịch", [["en", "English"], ["ja", "日本語"], ["ko", "한국어"], ["es", "Español"], ["fr", "Français"], ["zh", "中文"]], form["code"], func(value: String) -> void: form["code"] = value))
	box.add_child(_choice_row("Chia doanh thu cho dịch giả", [["15%", "15%"], ["20%", "20%"], ["25%", "25%"], ["30%", "30%"]], form["share"], func(value: String) -> void: form["share"] = value))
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
		{"weight": float(split[1]), "color": UiKit.OK}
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
	col.add_child(UiKit.wrap("Tác giả nhận 88% mỗi giao dịch · phần dịch chia theo tỷ lệ dự án · giữ 10 ngày để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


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
	meta.add_child(_hero_meta("VÍ", "USDC", UiKit.CREAM))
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
	box.add_child(UiKit.label("88% mỗi giao dịch về ví tác giả · giữ 10 ngày chống khiếu nại.", 7, Color(0.97, 0.93, 0.86, 0.5)))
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
	info.add_child(UiKit.label("Polygon PoS · USDC", 8, UiKit.MUTED))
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
		{"label": "Mở khoá chương", "pct": 0.58, "color": UiKit.ACCENT},
		{"label": "Story Pass", "pct": 0.27, "color": UiKit.GOLD},
		{"label": "Bản dịch", "pct": 0.11, "color": UiKit.OK},
		{"label": "Tip từ fan", "pct": 0.04, "color": UiKit.PINE_2}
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
	var center_total := UiKit.label(MobileUi.short_money(revenue) + "đ", 11, UiKit.INK, true)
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
	var comments := _comments()
	var unread := _unread_comments()
	var stamped := 0
	for story in _my_stories():
		if bool(_stamp_for(story).get("verified", false)):
			stamped += 1
	col.add_child(_section_head("Cộng đồng & bản quyền", "%d bình luận mới · %d/%d truyện đã ghi dấu on-chain" % [unread, stamped, _my_stories().size()], ))
	col.add_child(_ip_hero(stamped))
	col.add_child(_escrow_link_row())
	col.add_child(_sub_head("Tương tác fan", "", Callable(), unread))
	col.add_child(_filter_row([
		["unread", "Chưa trả lời %d" % unread],
		["all", "Tất cả %d" % comments.size()]
	], comment_filter, func(key: String) -> void:
		comment_filter = key
		app.show_studio()
	))
	var shown := 0
	for i in comments.size():
		var comment: Dictionary = comments[i]
		if comment_filter == "unread" and replies.has(str(comment.get("id", ""))):
			continue
		shown += 1
		col.add_child(_comment_card(comment, i))
	if shown == 0:
		col.add_child(UiKit.wrap("Bạn đã trả lời hết bình luận. Tương tác 24 giờ tăng 18%.", 9, UiKit.MUTED))
	col.add_child(_sub_head("Bình chọn cốt truyện", "＋ Bình chọn mới", _open_new_poll))
	col.add_child(_poll_card(_seed_poll()))
	for poll in extra_polls:
		col.add_child(_poll_card(poll))
	col.add_child(_sub_head("Bản quyền on-chain", "", Callable(), _my_stories().size()))
	for story in _my_stories():
		col.add_child(_stamp_card(story))
	col.add_child(UiKit.wrap("Dấu thời gian ghi hash nội dung lên Polygon PoS, xác minh công khai mà không lộ bản thảo.", 9, UiKit.MUTED))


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


func _comment_card(comment: Dictionary, index: int) -> Control:
	var cid := str(comment.get("id", ""))
	var answered: bool = replies.has(cid)
	var colors := [UiKit.ACCENT, UiKit.PINE_2, UiKit.GOLD]
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(12, 11, 12, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var avatar := MobileUi.avatar(str(comment.get("name", "")), colors[index % colors.size()], 32, 12)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(avatar)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 3)
	row.add_child(main)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(str(comment.get("name", "")), 11, UiKit.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	head.add_child(UiKit.label(str(comment.get("time", "")), 8, UiKit.MUTED))
	main.add_child(head)
	main.add_child(UiKit.label(str(comment.get("story", "")), 8, UiKit.ACCENT))
	main.add_child(UiKit.wrap(str(comment.get("text", "")), 10, UiKit.INK_2))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	foot.add_child(UiKit.label("♡ %d" % int(comment.get("likes", 0)), 8, UiKit.MUTED))
	if answered:
		foot.add_child(_mini_chip("Đã trả lời", UiKit.OK, UiKit.OK_SOFT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	var reply := UiKit.chip("Trả lời", false, 8)
	reply.custom_minimum_size = Vector2(0, 26)
	var comment_ref := comment
	reply.pressed.connect(func() -> void: _open_reply(comment_ref))
	foot.add_child(reply)
	main.add_child(foot)
	if answered:
		var answer := UiKit.panel(UiKit.ACCENT_SOFT, 10, Color(0, 0, 0, 0), 0, Vector4(9, 6, 9, 6))
		answer.add_child(UiKit.wrap(str(replies[cid]), 9, UiKit.INK))
		main.add_child(answer)
	return card


func _open_reply(comment: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Trả lời fan", 450.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("%s · %s" % [str(comment.get("name", "")), str(comment.get("story", ""))], 9, UiKit.MUTED))
	var quote := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	quote.add_child(UiKit.wrap("“%s”" % str(comment.get("text", "")), 10, UiKit.INK_2, true))
	box.add_child(quote)
	box.add_child(_field_label("Trả lời"))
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
	_sheet_footer(sheet).add_child(send)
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
		box.add_child(UiKit.label("%s · block %s · %s" % [str(stamp.get("hash", "")), str(stamp.get("block", "")), str(stamp.get("time", ""))], 8, UiKit.MUTED))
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
	box.add_child(UiKit.wrap("Hệ thống đối chiếu toàn văn với kho nội dung công khai và các truyện đã đăng trên Nét Chữ. Kết quả lưu vào hồ sơ bản quyền.", 9, UiKit.MUTED))
	var rescan := UiKit.button("Quét lại", true, 11)
	rescan.pressed.connect(func() -> void: app.toast("Đã bắt đầu quét lại · khoảng 2 phút"))
	box.add_child(rescan)


func _open_author() -> void:
	var sheet: Dictionary = app.open_sheet("Tác giả đang xem", 460.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Studio hiển thị dữ liệu của tác giả đang chọn. Đổi để xem nhanh kênh khác trong bản demo.", 9, UiKit.MUTED))
	for author in app.store.authors():
		var author_name := str(author.get("name", ""))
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
		info.add_child(UiKit.label(author_name, 11, UiKit.INK, true))
		info.add_child(UiKit.label("%s · %d truyện · %s theo dõi" % [str(profile.get("handle", "")), int(profile.get("stories", 0)), MobileUi.followers(int(profile.get("followers", 0)))], 8, UiKit.MUTED))
		row.add_child(info)
		if author_name == _author():
			row.add_child(UiKit.badge("Đang xem", UiKit.ACCENT, UiKit.ACCENT_SOFT))
		var target := author_name
		MobileUi.press(card, func() -> void:
			if app.store.creator_author == target:
				app._close_sheets()
				return
			app.store.creator_author = target
			app.store.save_settings()
			app._close_sheets()
			app.show_studio()
			app.toast("Đang xem studio của %s" % target)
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
	var sheet: Dictionary = app.open_sheet("Giá khoá & Story Pass", 500.0)
	var box: VBoxContainer = sheet["box"]
	var story_ref := story
	var form := {"price": str(int(story.get("price", 0))), "pass": str(float(story.get("pass_price", 0.0)))}
	box.add_child(UiKit.wrap("Áp dụng cho mọi chương ngoài %d chương miễn phí của “%s”." % [int(story.get("free_count", 3)), str(story.get("title", ""))], 9, UiKit.MUTED))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void: form["price"] = value))
	box.add_child(_choice_row("Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"], ["5.9", "5,9 USDC"]], form["pass"], func(value: String) -> void: form["pass"] = value))
	var info := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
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
		{"weight": float(100 - current), "color": UiKit.OK}
	])
	box.add_child(bar)
	var legend := UiKit.label("Tác giả %d%% · Dịch giả %d%%" % [current, 100 - current], 9, UiKit.INK_2)
	box.add_child(legend)
	var money_line := UiKit.label(_split_preview(current), 10, UiKit.OK)
	box.add_child(money_line)
	box.add_child(_choice_row("Tác giả nhận", [["80", "80 / 20"], ["70", "70 / 30"], ["60", "60 / 40"], ["50", "50 / 50"]], str(current), func(value: String) -> void:
		var author_share := int(value)
		form["author"] = author_share
		bar.setup([
			{"weight": float(author_share), "color": UiKit.ACCENT},
			{"weight": float(100 - author_share), "color": UiKit.OK}
		])
		bar.queue_redraw()
		legend.text = "Tác giả %d%% · Dịch giả %d%%" % [author_share, 100 - author_share]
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
		project_splits[str(project_ref.get("id", "p1"))] = [author_share, 100 - author_share]
		app._close_sheets()
		app.show_studio()
		app.toast("Đã lưu tỷ lệ %d / %d cho bản dịch" % [author_share, 100 - author_share])
	)
	_sheet_footer(sheet).add_child(actions["row"])


func _split_preview(author_share: int) -> String:
	var translator_share := 100 - author_share
	return "Trên 100.000đ: tác giả %s · dịch giả %s" % [UiKit.money(author_share * 1000), UiKit.money(translator_share * 1000)]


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
	box.add_child(UiKit.wrap("Mỗi giao dịch được chia ngay: phí nền tảng 12%, phần dịch giả theo tỷ lệ dự án, phần còn lại vào ví tác giả.", 9, UiKit.MUTED))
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
	_sheet_footer(sheet).add_child(confirm)
	if holding < 200000:
		box.add_child(UiKit.wrap("Số dư khả dụng cần đạt 200.000đ để tạo lệnh giải ngân.", 9, UiKit.MUTED))
	else:
		box.add_child(UiKit.wrap("Tiền về tài khoản đã KYC. Mọi khoản chia dịch giả được xử lý riêng và hiển thị trong sao kê.", 9, UiKit.MUTED))


func _open_reconcile() -> void:
	var sheet: Dictionary = app.open_sheet("Đối soát doanh thu", 460.0)
	var box: VBoxContainer = sheet["box"]
	var revenue := _revenue()
	var platform := int(round(float(revenue) / 0.88 * 0.12))
	box.add_child(UiKit.label("Kỳ 01–20/11 · %s" % _author(), 10, UiKit.MUTED))
	for row_data in [["Tổng người đọc trả", UiKit.money(revenue + platform), UiKit.INK], ["Nền tảng 12%", "−" + UiKit.money(platform), UiKit.WARN_INK], ["Tác giả 88%", "+" + UiKit.money(revenue), UiKit.OK], ["Đang giữ 10 ngày", UiKit.money(_holding()), UiKit.GOLD]]:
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
	box.add_child(_field_label("Tiêu đề"))
	var title := _line_edit("")
	box.add_child(title)
	box.add_child(_field_label("Tóm tắt"))
	var synopsis := _text_area("", 84, "Một đoạn ngắn để người đọc hiểu câu chuyện…")
	box.add_child(synopsis)
	var form := {"genre": "Trinh thám", "price": "2000", "pass": "3.9"}
	box.add_child(_choice_row("Thể loại", [["Trinh thám", "Trinh thám"], ["Lãng mạn", "Lãng mạn"], ["Phiêu lưu", "Phiêu lưu"], ["Khoa học viễn tưởng", "Khoa học viễn tưởng"], ["Đời thường", "Đời thường"]], form["genre"], func(value: String) -> void: form["genre"] = value))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void: form["price"] = value))
	box.add_child(_choice_row("Giá Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"]], form["pass"], func(value: String) -> void: form["pass"] = value))
	box.add_child(_field_label("Chương 1"))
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
	_sheet_footer(sheet).add_child(actions["row"])


func _open_edit(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Sửa truyện", 610.0)
	var box: VBoxContainer = sheet["box"]
	var story_id := str(story.get("id", ""))
	box.add_child(_field_label("Tiêu đề"))
	var title := _line_edit(str(story.get("title", "")))
	box.add_child(title)
	box.add_child(_field_label("Tóm tắt"))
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
	_sheet_footer(sheet).add_child(actions["row"])


func _open_publish(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Đăng chương mới", 660.0)
	var box: VBoxContainer = sheet["box"]
	var story_id := str(story.get("id", ""))
	var next_index: int = app.store.chapters_of(story_id).size() + 1
	var free := int(story.get("free_count", 3))
	box.add_child(UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chương %d · %s" % [next_index, "Miễn phí" if next_index <= free else "Trả phí " + UiKit.money(int(story.get("price", 0)))], 9, UiKit.MUTED))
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


func _story_revenue(story: Dictionary) -> int:
	return int(round(float(int(story.get("reads", 0))) * 9.0))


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


func _lang_total() -> int:
	var total := 0
	for story in _my_stories():
		total += _languages_for(story).size()
	return total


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


func _unread_comments() -> int:
	var count := 0
	for comment in _comments():
		if not replies.has(str(comment.get("id", ""))):
			count += 1
	return count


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


func _comments() -> Array:
	var t1 := _story_title(0)
	var t2 := _story_title(1)
	return [
		{"id": "c1", "name": "Minh Thư", "story": t1, "time": "12 phút", "text": "Chương 5 đọc xong mà nổi da gà. Chi tiết chiếc phong bì xanh khiến mình đọc lại từ đầu.", "likes": 24},
		{"id": "c2", "name": "Quỳnh Anh", "story": t2, "time": "1 giờ", "text": "Tác giả ơi, nhân vật chính có phải đã biết bí mật từ chương 2 không? Mong chương mới quá.", "likes": 11},
		{"id": "c3", "name": "Gia Bảo", "story": t1, "time": "3 giờ", "text": "Nhịp truyện chậm mà cuốn, mấy đoạn tả biển đọc rất đã. Ủng hộ tác giả!", "likes": 8}
	]


func _build_gate() -> void:
	if app.store.author_status() == "revoked":
		_build_revoked()
		return
	col.add_child(_join_hero())
	col.add_child(_join_benefits())
	col.add_child(_join_steps())
	col.add_child(_policy_card())
	col.add_child(UiKit.wrap("Bản mô phỏng trên máy. Giao dịch Pi trong demo không dùng tiền thật.", 8, UiKit.MUTED))


func _join_hero() -> Control:
	var card := UiKit.panel(UiKit.PINE, 22, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.34), 1, Vector4(16, 15, 16, 15))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.3))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("CHƯƠNG TRÌNH TÁC GIẢ", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("HUY HIỆU ✓", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	box.add_child(top)
	var title := UiKit.label("Viết trên giấy\ncủa mình.", 29, UiKit.CREAM, true)
	title.add_theme_constant_override("line_spacing", 2)
	box.add_child(title)
	box.add_child(UiKit.wrap("Ký quỹ 100 Pi để mở toàn bộ Creator Studio và nhận huy hiệu tác giả ngay khi giao dịch xác nhận. Đây là tiền cọc hoàn lại, không phải phí nền tảng.", 10, Color(0.96, 0.92, 0.85, 0.72)))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("KÝ QUỸ", "100 Pi"))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("THỬ THÁCH", "45 ngày"))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("TỐI THIỂU", "10 chương"))
	box.add_child(stats)
	var cta := UiKit.cream_button("Bắt đầu — ký quỹ 100 Pi", 12)
	cta.custom_minimum_size = Vector2(0, 42)
	cta.pressed.connect(open_author_join)
	box.add_child(cta)
	var note := UiKit.label("Đọc cam kết bản quyền trong bước tiếp theo", 8, Color(0.96, 0.92, 0.85, 0.45))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	return card


func _join_benefits() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	box.add_child(UiKit.tracked("BẠN NHẬN ĐƯỢC", 7, UiKit.MUTED, 2))
	box.add_child(UiKit.label("Một huy hiệu. Cả studio.", 17, UiKit.INK, true))
	box.add_child(_benefit_row("✓", "Huy hiệu xác thực ngay", "Hiện trên hồ sơ, trang truyện và bình luận.", UiKit.OK))
	box.add_child(_benefit_row("✎", "Mở toàn bộ Creator Studio", "Đăng truyện, đặt giá chương, bật chia sẻ dịch thuật.", UiKit.ACCENT))
	box.add_child(_benefit_row("π", "88% doanh thu + Tip", "Nhận tiền trực tiếp, kể cả trong 45 ngày thử thách.", UiKit.GOLD))
	return card


func _benefit_row(glyph: String, title_text: String, body: String, tone: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var square := UiKit.panel(_tone_soft(tone), 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	square.custom_minimum_size = Vector2(30, 30)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var mark := UiKit.label(glyph, 12, tone, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	square.add_child(mark)
	row.add_child(square)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title_text, 10, UiKit.INK))
	text.add_child(UiKit.wrap(body, 8, UiKit.MUTED))
	row.add_child(text)
	return row


func _join_steps() -> Control:
	var steps := [
		["Đăng ký & khóa 100 Pi", "Chuyển vào ví ký quỹ của ứng dụng."],
		["Cấp huy hiệu tức thì", "Giao dịch xác nhận là studio mở ngay."],
		["Thử thách 45 ngày", "Viết đều, nhận doanh thu và Tip bình thường."],
		["Xét duyệt hoàn cọc", "Đủ 10 chương, đủ ngày, không vi phạm."],
		["Rút cọc hoặc tái ký quỹ", "Giữ huy hiệu dù rút; để lại quỹ để tăng uy tín."]
	]
	var card := UiKit.panel(UiKit.PAPER_2, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(UiKit.tracked("NĂM BƯỚC", 7, UiKit.MUTED, 2))
	box.add_child(UiKit.label("Từ ký quỹ đến hoàn cọc", 17, UiKit.INK, true))
	for i in steps.size():
		box.add_child(_join_step(i + 1, str(steps[i][0]), str(steps[i][1])))
	return card


func _join_step(index: int, title_text: String, body: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var num := UiKit.panel(UiKit.PINE, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	num.custom_minimum_size = Vector2(24, 24)
	num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var num_label := UiKit.label(str(index), 9, UiKit.GOLD_BRIGHT, true)
	num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_child(num_label)
	row.add_child(num)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title_text, 10, UiKit.INK))
	text.add_child(UiKit.wrap(body, 8, UiKit.MUTED))
	row.add_child(text)
	return row


func _policy_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Khi vi phạm", 17, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge("CÔNG KHAI", UiKit.PINE, UiKit.GOLD_BRIGHT))
	box.add_child(head)
	box.add_child(_policy_row("!", "Vi phạm nhẹ", "Cảnh báo và lùi ngày hoàn cọc thêm 7–14 ngày: chậm cập nhật, sai nhãn ngôn ngữ, lỗi định dạng.", UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(_policy_row("×", "Vi phạm nghiêm trọng", "Thu hồi huy hiệu, khoá quyền đăng bài và tịch thu một phần hoặc toàn bộ 100 Pi: đạo văn, re-up, nội dung cấm.", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked("PHÂN BỔ TIỀN TỊCH THU", 7, UiKit.MUTED, 1))
	var split := SplitBar.new()
	split.custom_minimum_size = Vector2(0, 7)
	split.setup([
		{"weight": 50, "color": UiKit.ACCENT},
		{"weight": 30, "color": UiKit.GOLD},
		{"weight": 20, "color": UiKit.PINE_2}
	])
	box.add_child(split)
	box.add_child(_alloc_row(UiKit.ACCENT, "Người tố cáo đúng", "50%"))
	box.add_child(_alloc_row(UiKit.GOLD, "Tác giả gốc đã xác minh", "30%"))
	box.add_child(_alloc_row(UiKit.PINE_2, "Quỹ vận hành & kiểm duyệt", "20%"))
	box.add_child(UiKit.wrap("Nếu tác giả gốc chưa tham gia nền tảng, phần 30% được giữ chờ xác minh, không chuyển cho bên khác.", 8, UiKit.MUTED))
	return card


func _policy_row(glyph: String, title_text: String, body: String, fg: Color, bg: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var square := UiKit.panel(bg, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	square.custom_minimum_size = Vector2(28, 28)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var mark := UiKit.label(glyph, 13, fg, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	square.add_child(mark)
	row.add_child(square)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(title_text, 10, UiKit.INK))
	text.add_child(UiKit.wrap(body, 8, UiKit.INK_2))
	row.add_child(text)
	return row


func _alloc_row(color: Color, label_text: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_child(UiKit.dot(color, 7))
	var label := UiKit.label(label_text, 9, UiKit.INK_2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(UiKit.label(value, 9, color, true))
	return row


func _build_revoked() -> void:
	var severe: Dictionary = app.store.author_last_severe()
	var hero := UiKit.panel(UiKit.PINE, 22, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.6), 1, Vector4(16, 15, 16, 15))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.65, 0.2, 0.16, 0.3))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	hero.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	var seal := UiKit.panel(UiKit.ACCENT, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(38, 38)
	var mark := UiKit.label("!", 18, UiKit.CREAM, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	top.add_child(seal)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("KÝ QUỸ TÁC GIẢ · TẠM KHOÁ", 7, UiKit.GOLD_BRIGHT, 2))
	text.add_child(UiKit.label("Quyền đăng bài đã khoá", 18, UiKit.CREAM, true))
	top.add_child(text)
	box.add_child(top)
	box.add_child(UiKit.wrap("%s. Huy hiệu tác giả đã bị thu hồi theo quy chế bản quyền." % str(severe.get("label", "Vi phạm nghiêm trọng")), 10, Color(0.96, 0.92, 0.85, 0.74)))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("CÒN TRONG QUỸ", "%s Pi" % MobileUi.pi_text(app.store.author_escrow())))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("ĐIỂM UY TÍN", str(app.store.author_reputation())))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("VI PHẠM", str(app.store.author_severe_count())))
	box.add_child(stats)
	col.add_child(hero)

	var info := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 9)
	info.add_child(info_box)
	info_box.add_child(UiKit.label("Điều gì đang xảy ra", 16, UiKit.INK, true))
	info_box.add_child(_benefit_row("×", "Huy hiệu đã thu hồi", "Tên tác giả không còn dấu xác thực trên hồ sơ và trang truyện.", UiKit.ACCENT))
	info_box.add_child(_benefit_row("✎", "Đăng bài bị khoá", "Không thể đăng truyện mới, chương mới hoặc mở dự án dịch thuật.", UiKit.ACCENT))
	info_box.add_child(_benefit_row("π", "Cọc bị tịch thu một phần", "Số Pi còn lại được giữ để xử lý kháng nghị và khiếu nại của tác giả gốc.", UiKit.GOLD))
	col.add_child(info)

	var history: Array = app.store.author_program.get("slash_history", [])
	if not history.is_empty():
		var last: Dictionary = history[history.size() - 1]
		var alloc := UiKit.panel(UiKit.PAPER_2, 18, UiKit.LINE, 1, Vector4(14, 13, 14, 13))
		var alloc_box := VBoxContainer.new()
		alloc_box.add_theme_constant_override("separation", 8)
		alloc.add_child(alloc_box)
		alloc_box.add_child(UiKit.tracked("PHÂN BỔ KHOẢN TỊCH THU", 7, UiKit.MUTED, 1))
		alloc_box.add_child(UiKit.label("%s Pi đã được phân bổ" % MobileUi.pi_text(float(last.get("amount", 0.0))), 15, UiKit.INK, true))
		alloc_box.add_child(_alloc_row(UiKit.ACCENT, "Thưởng người tố cáo đúng", "%s Pi" % MobileUi.pi_text(float(last.get("whistleblower", 0.0)))))
		alloc_box.add_child(_alloc_row(UiKit.GOLD, "Tác giả gốc (giữ chờ nếu chưa xác minh)", "%s Pi" % MobileUi.pi_text(float(last.get("original", 0.0)))))
		alloc_box.add_child(_alloc_row(UiKit.PINE_2, "Quỹ vận hành & kiểm duyệt", "%s Pi" % MobileUi.pi_text(float(last.get("platform", 0.0)))))
		col.add_child(alloc)

	var appeal := UiKit.button("Gửi kháng nghị", true, 11)
	appeal.custom_minimum_size = Vector2(0, 40)
	appeal.pressed.connect(_open_appeal)
	col.add_child(appeal)
	var rules := UiKit.ghost_button("Xem quy chế ký quỹ", 10)
	rules.pressed.connect(open_author_policy)
	col.add_child(rules)
	var reset := UiKit.ghost_button("Đặt lại bản demo", 9)
	reset.add_theme_color_override("font_color", UiKit.MUTED)
	reset.pressed.connect(app.author_demo_reset)
	col.add_child(reset)


func _escrow_card() -> Control:
	var status: String = app.store.author_status()
	if status in ["withdrawn", "committed"]:
		return _escrow_settled_card(status)
	var chapters: int = app.store.author_chapters_logged()
	var days: int = app.store.author_days_logged()
	var required_days: int = app.store.author_required_days()
	var open: int = app.store.author_open_violations()
	var eligible: bool = app.store.author_eligible()
	var card := UiKit.panel(UiKit.PINE, 22, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.34), 1, Vector4(16, 15, 16, 14))
	var glow := TextureRect.new()
	glow.texture = UiKit.radial_glow(Color(0.95, 0.75, 0.45, 0.24))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glow)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("KÝ QUỸ TÁC GIẢ · ESCROW", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge("ĐỦ ĐIỀU KIỆN" if eligible else "ĐANG THỬ THÁCH", UiKit.PINE, UiKit.OK_SOFT if eligible else UiKit.WARN_BG))
	box.add_child(top)
	box.add_child(UiKit.label("Tiến độ hoàn 100 Pi ký quỹ", 16, UiKit.CREAM, true))
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 12)
	metrics.add_child(_escrow_metric("%d/%d" % [chapters, 10], "CHƯƠNG", float(chapters) / 10.0, UiKit.GOLD_BRIGHT))
	metrics.add_child(_escrow_metric("%d/%d" % [days, required_days], "NGÀY", float(days) / float(maxi(1, required_days)), UiKit.CREAM))
	metrics.add_child(_escrow_metric(str(open), "VI PHẠM", 1.0 if open == 0 else 0.0, Color("#9ed3b8") if open == 0 else Color("#e79a8c")))
	box.add_child(metrics)
	box.add_child(UiKit.wrap(app.store.author_progress_text(), 8, Color(0.96, 0.91, 0.84, 0.52)))
	box.add_child(UiKit.wrap(app.store.author_next_hint(), 9, Color(0.96, 0.92, 0.85, 0.8)))
	if eligible:
		var withdraw := UiKit.cream_button("Rút lại 100 Pi ký quỹ", 11)
		withdraw.custom_minimum_size = Vector2(0, 38)
		withdraw.pressed.connect(open_withdraw)
		box.add_child(withdraw)
	else:
		var locked := UiKit.cream_button("Rút lại 100 Pi ký quỹ", 11)
		locked.disabled = true
		locked.custom_minimum_size = Vector2(0, 38)
		locked.add_theme_stylebox_override("disabled", UiKit.box(Color(1, 1, 1, 0.07), 10, Color(1, 1, 1, 0.12), 1, Vector4(16, 9, 16, 9)))
		locked.add_theme_color_override("font_disabled_color", Color(0.96, 0.92, 0.85, 0.52))
		box.add_child(locked)
		var unlock := UiKit.label("Mở khoá khi đủ 10 chương · 45 ngày · 0 vi phạm", 7, Color(0.96, 0.92, 0.85, 0.4))
		unlock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(unlock)
	var link := HBoxContainer.new()
	link.add_theme_constant_override("separation", 4)
	link.add_child(UiKit.label("Chi tiết ký quỹ & quy chế vi phạm", 9, UiKit.GOLD_BRIGHT))
	var lfill := Control.new()
	lfill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link.add_child(lfill)
	link.add_child(UiKit.label("›", 13, UiKit.GOLD_BRIGHT))
	MobileUi.ignore_mouse(link)
	MobileUi.press(link, open_author_escrow)
	box.add_child(link)
	return card


func _escrow_metric(value: String, caption: String, ratio: float, tone: Color) -> Control:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 3)
	stack.add_child(UiKit.label(value, 19, tone, true))
	stack.add_child(UiKit.tracked(caption, 7, Color(0.96, 0.92, 0.85, 0.56), 1))
	stack.add_child(UiKit.progress(clampf(ratio, 0.0, 1.0), 1.0, tone, 4))
	return stack


func _escrow_settled_card(status: String) -> Control:
	var kept := status == "committed"
	var card := UiKit.panel(UiKit.OK_SOFT, 18, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.34), 1, Vector4(15, 13, 15, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	var seal := UiKit.panel(UiKit.OK, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(34, 34)
	var mark := UiKit.label("✓", 14, UiKit.CREAM, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	top.add_child(seal)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("KÝ QUỸ TÁC GIẢ", 7, UiKit.OK, 2))
	text.add_child(UiKit.label("100 Pi đang duy trì quỹ" if kept else "Đã hoàn 100 Pi ký quỹ", 15, UiKit.INK, true))
	top.add_child(text)
	top.add_child(UiKit.badge("ƯU TIÊN" if kept else "ĐÃ HOÀN", UiKit.OK, UiKit.CREAM))
	box.add_child(top)
	box.add_child(UiKit.wrap("Huy hiệu Tác giả Xác thực vẫn còn. Điểm uy tín %d/100%s." % [app.store.author_reputation(), " · hồ sơ được ưu tiên đề xuất" if kept else ""], 9, UiKit.INK_2))
	var link := UiKit.ghost_button("Chi tiết ký quỹ", 9)
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	link.pressed.connect(open_author_escrow)
	box.add_child(link)
	return card


func _escrow_link_row() -> Control:
	var status: String = app.store.author_status()
	if status in ["withdrawn", "committed"]:
		var done := UiKit.panel(UiKit.OK_SOFT, 13, Color(0, 0, 0, 0), 0, Vector4(12, 9, 12, 9))
		var done_row := HBoxContainer.new()
		done_row.add_theme_constant_override("separation", 7)
		done_row.add_child(UiKit.dot(UiKit.OK, 7))
		done_row.add_child(UiKit.label("Ký quỹ đã hoàn tất · huy hiệu vẫn còn", 9, UiKit.OK))
		done.add_child(done_row)
		return done
	var row := UiKit.panel(UiKit.SURFACE, 13, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.42), 1, Vector4(12, 9, 12, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiKit.tracked("KÝ QUỸ BẢN QUYỀN", 7, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(fill)
	line.add_child(UiKit.label("Xem quy chế ›", 8, UiKit.ACCENT))
	box.add_child(line)
	box.add_child(UiKit.label("%s Pi đang bảo chứng · %d vi phạm" % [MobileUi.pi_text(app.store.author_escrow()), app.store.author_open_violations()], 10, UiKit.INK))
	MobileUi.ignore_mouse(row)
	MobileUi.press(row, open_author_escrow)
	return row


func open_author_policy() -> void:
	var sheet: Dictionary = app.open_sheet("Quy chế ký quỹ", 724.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Khoản ký quỹ 100 Pi bảo vệ người đọc và tác giả gốc. Quy chế áp dụng cho mọi tác giả, mọi ngôn ngữ, kể cả bản dịch.", 10, UiKit.INK_2))
	box.add_child(_policy_card())
	box.add_child(UiKit.tracked("QUY TRÌNH XÉT DUYỆT", 7, UiKit.MUTED, 1))
	for i in 3:
		var steps := ["Hồ sơ được đối chiếu chương, ngày hoạt động và khiếu nại.", "Nút hoàn cọc mở khi cả ba điều kiện đạt.", "Rút 100 Pi vẫn giữ huy hiệu; để lại quỹ tăng điểm uy tín."]
		box.add_child(UiKit.wrap("• " + steps[i], 9, UiKit.INK_2))
	var close := UiKit.button("Đã hiểu", true, 11)
	close.pressed.connect(app._close_sheets)
	_sheet_footer(sheet).add_child(close)


func open_author_escrow() -> void:
	var sheet: Dictionary = app.open_sheet("Ký quỹ tác giả", 762.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(_vault_card())
	box.add_child(_criteria_card())
	box.add_child(_violations_card())
	box.add_child(_policy_card())
	if app.store.author_badge_active():
		box.add_child(_demo_card())
	var footer := _sheet_footer(sheet)
	if app.store.author_eligible():
		var withdraw := UiKit.button("Rút lại 100 Pi ký quỹ", true, 11)
		withdraw.custom_minimum_size = Vector2(0, 40)
		withdraw.pressed.connect(open_withdraw)
		footer.add_child(withdraw)
	elif app.store.author_status() == "revoked":
		var appeal := UiKit.button("Gửi kháng nghị", true, 11)
		appeal.custom_minimum_size = Vector2(0, 40)
		appeal.pressed.connect(_open_appeal)
		footer.add_child(appeal)
	elif app.store.author_status() in ["withdrawn", "committed"]:
		var note := UiKit.label("Huy hiệu tác giả vẫn còn hiệu lực.", 9, UiKit.OK)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		footer.add_child(note)
	else:
		var locked := UiKit.button("Rút lại 100 Pi ký quỹ", false, 11)
		locked.disabled = true
		locked.custom_minimum_size = Vector2(0, 40)
		footer.add_child(locked)
		var unlock := UiKit.label("Chưa đủ điều kiện · %s" % app.store.author_next_hint(), 8, UiKit.MUTED)
		unlock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		unlock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		footer.add_child(unlock)


func _vault_card() -> Control:
	var status: String = app.store.author_status()
	var label := "ĐANG KHÓA"
	var tone := UiKit.GOLD_BRIGHT
	if status == "withdrawn":
		label = "ĐÃ HOÀN"
		tone = UiKit.OK
	elif status == "committed":
		label = "ĐANG DUY TRÌ"
		tone = UiKit.OK
	elif status == "revoked":
		label = "TẠM KHOÁ"
		tone = Color("#e79a8c")
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.3), 1, Vector4(15, 14, 15, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiKit.tracked("VÍ KÝ QUỸ · ESCROW POOL", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(UiKit.badge(label, UiKit.PINE, tone))
	box.add_child(top)
	var amount := HBoxContainer.new()
	amount.add_theme_constant_override("separation", 6)
	amount.add_child(UiKit.label(MobileUi.pi_text(app.store.author_escrow()), 34, UiKit.CREAM, true))
	var unit := UiKit.label("Pi", 14, tone)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	amount.add_child(unit)
	box.add_child(amount)
	box.add_child(UiKit.label("Escrow Pool · Nét Chữ", 8, Color(0.96, 0.92, 0.85, 0.55)))
	box.add_child(UiKit.vline(1, Color(1, 1, 1, 0.12)))
	var rows := [
		["Khóa từ", _program_date()],
		["Ví nhận hoàn", str(app.store.author_program.get("payout_wallet", "pi1havu…c4a2"))],
		["Giao dịch", str(app.store.author_program.get("tx", "—"))],
		["Điểm uy tín", "%d/100" % app.store.author_reputation()]
	]
	for pair in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label_node := UiKit.label(str(pair[0]), 8, Color(0.96, 0.92, 0.85, 0.5))
		label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label_node)
		row.add_child(UiKit.label(str(pair[1]), 9, UiKit.CREAM))
		box.add_child(row)
	var pool := HBoxContainer.new()
	pool.add_theme_constant_override("separation", 6)
	pool.add_child(UiKit.label("Pool", 8, Color(0.96, 0.92, 0.85, 0.5)))
	var address := UiKit.label(NetStore.ESCROW_POOL_ADDRESS.substr(0, 10) + "…" + NetStore.ESCROW_POOL_ADDRESS.substr(NetStore.ESCROW_POOL_ADDRESS.length() - 4, 4), 8, UiKit.GOLD_BRIGHT)
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pool.add_child(address)
	var copy := UiKit.ghost_light("Sao chép", 8)
	copy.custom_minimum_size = Vector2(0, 26)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(NetStore.ESCROW_POOL_ADDRESS)
		app.toast("Đã sao chép địa chỉ ví ký quỹ")
	)
	pool.add_child(copy)
	box.add_child(pool)
	return card


func _program_date() -> String:
	var locked_at := int(app.store.author_program.get("locked_at", 0))
	if locked_at <= 0:
		return "—"
	var d := Time.get_datetime_dict_from_unix_time(locked_at)
	return "%02d/%02d/%04d" % [int(d.day), int(d.month), int(d.year)]


func _criteria_card() -> Control:
	var chapters: int = app.store.author_chapters_logged()
	var days: int = app.store.author_days_logged()
	var required_days: int = app.store.author_required_days()
	var open: int = app.store.author_open_violations()
	var disputes: int = app.store.author_open_disputes()
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Điều kiện hoàn cọc", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.badge("ĐÃ ĐẠT" if app.store.author_eligible() else "ĐANG XÉT", UiKit.OK if app.store.author_eligible() else UiKit.WARN_INK, UiKit.OK_SOFT if app.store.author_eligible() else UiKit.WARN_BG))
	box.add_child(head)
	box.add_child(_criterion_row("Chương đã đăng trong thời gian thử thách", "%d/10" % chapters, float(chapters) / 10.0, chapters >= 10))
	box.add_child(_criterion_row("Thời gian hoạt động", "%d/%d ngày" % [days, required_days], float(days) / float(maxi(1, required_days)), days >= required_days))
	box.add_child(_criterion_row("Vi phạm chưa khắc phục", "%d" % open, 1.0 if open == 0 else 0.0, open == 0))
	box.add_child(_criterion_row("Khiếu nại bản quyền đang mở", "%d" % disputes, 1.0 if disputes == 0 else 0.0, disputes == 0))
	box.add_child(UiKit.wrap("Vi phạm nhẹ đã khắc phục không chặn hoàn cọc, nhưng thời gian lùi 7–14 ngày vẫn được giữ.", 8, UiKit.MUTED))
	return card


func _criterion_row(title_text: String, value: String, ratio: float, met: bool) -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var mark := UiKit.panel(UiKit.OK_SOFT if met else UiKit.PAPER_DEEP, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	mark.custom_minimum_size = Vector2(18, 18)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glyph := UiKit.label("✓" if met else "·", 8, UiKit.OK if met else UiKit.MUTED, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(glyph)
	row.add_child(mark)
	var label := UiKit.label(title_text, 9, UiKit.INK_2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	row.add_child(UiKit.label(value, 9, UiKit.OK if met else UiKit.INK, true))
	stack.add_child(row)
	stack.add_child(_bar(clampf(ratio, 0.0, 1.0), 1.0, UiKit.OK if met else UiKit.GOLD, 4))
	return stack


func _violations_card() -> Control:
	var violations: Array = app.store.author_program.get("violations", [])
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	var title := UiKit.label("Lịch sử vi phạm", 15, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_count_chip(app.store.author_open_violations()))
	box.add_child(head)
	if violations.is_empty():
		var clean := UiKit.panel(UiKit.OK_SOFT, 10, Color(0, 0, 0, 0), 0, Vector4(10, 8, 10, 8))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 7)
		line.add_child(UiKit.dot(UiKit.OK, 7))
		line.add_child(UiKit.label("Không có vi phạm. Hồ sơ đang sạch.", 9, UiKit.OK))
		clean.add_child(line)
		box.add_child(clean)
	else:
		for violation in violations:
			box.add_child(_violation_row(violation))
	return card


func _violation_row(violation: Dictionary) -> Control:
	var severe := str(violation.get("kind", "")) == "severe"
	var resolved := str(violation.get("status", "open")) == "resolved"
	var tone := UiKit.ACCENT if severe else UiKit.WARN_INK
	var bg := UiKit.ACCENT_SOFT if severe else UiKit.WARN_BG
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var square := UiKit.panel(bg, 8, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	square.custom_minimum_size = Vector2(26, 26)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var mark := UiKit.label("×" if severe else "!", 11, tone, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	square.add_child(mark)
	row.add_child(square)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(str(violation.get("label", "Vi phạm")), 9, UiKit.INK))
	var meta := "%s · %s" % ["Nghiêm trọng" if severe else "Nhẹ", str(violation.get("at", ""))]
	if severe:
		meta += " · tịch thu %s Pi" % MobileUi.pi_text(float(violation.get("slash", 0.0)))
	else:
		meta += " · lùi %d ngày" % int(violation.get("days", 0))
	meta += " · Đã khắc phục" if resolved else " · Đang mở"
	var meta_label := UiKit.label(meta, 7, tone if not resolved else UiKit.MUTED)
	meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(meta_label)
	row.add_child(text)
	stack.add_child(row)
	if not severe and not resolved:
		var fix := UiKit.ghost_button("Đánh dấu đã khắc phục", 8)
		fix.size_flags_horizontal = Control.SIZE_SHRINK_END
		var vid := str(violation.get("id", ""))
		fix.pressed.connect(func() -> void:
			app.store.author_resolve_violation(vid)
			open_author_escrow()
			app.toast("Đã ghi nhận khắc phục · thời gian lùi vẫn giữ")
		)
		stack.add_child(fix)
	return stack


func _demo_card() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("CÔNG CỤ MÔ PHỎNG · DEMO", 7, UiKit.MUTED, 1))
	box.add_child(UiKit.wrap("Chỉ để xem trước các trạng thái. Không ảnh hưởng dữ liệu thật.", 8, UiKit.MUTED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var eligible_btn := UiKit.chip("Đủ điều kiện", false, 9)
	eligible_btn.custom_minimum_size = Vector2(0, 30)
	eligible_btn.pressed.connect(func() -> void:
		app._close_sheets()
		app.author_demo_eligible()
	)
	flow.add_child(eligible_btn)
	var light_btn := UiKit.chip("Vi phạm nhẹ +7 ngày", false, 9)
	light_btn.custom_minimum_size = Vector2(0, 30)
	light_btn.pressed.connect(func() -> void:
		app.author_demo_light()
	)
	flow.add_child(light_btn)
	var severe_btn := UiKit.chip("Tịch thu 50%", false, 9)
	severe_btn.custom_minimum_size = Vector2(0, 30)
	severe_btn.pressed.connect(func() -> void:
		app.author_demo_severe()
	)
	flow.add_child(severe_btn)
	var full_btn := UiKit.chip("Tịch thu 100%", false, 9)
	full_btn.custom_minimum_size = Vector2(0, 30)
	full_btn.pressed.connect(func() -> void:
		app.author_demo_severe_full()
	)
	flow.add_child(full_btn)
	var reset_btn := UiKit.chip("Về người đọc mới", false, 9)
	reset_btn.custom_minimum_size = Vector2(0, 30)
	reset_btn.pressed.connect(func() -> void:
		app._close_sheets()
		app.author_demo_reset()
	)
	flow.add_child(reset_btn)
	var seed_btn := UiKit.chip("Khôi phục mẫu 7/10", false, 9)
	seed_btn.custom_minimum_size = Vector2(0, 30)
	seed_btn.pressed.connect(func() -> void:
		app._close_sheets()
		app.author_demo_seed()
	)
	flow.add_child(seed_btn)
	box.add_child(flow)
	return card


func _step_track(current: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for i in 3:
		var seg := PanelContainer.new()
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.custom_minimum_size = Vector2(0, 4)
		var color := UiKit.ACCENT if i < current else UiKit.LINE
		seg.add_theme_stylebox_override("panel", UiKit.box(color, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		row.add_child(seg)
	return row


func open_author_join() -> void:
	if app.store.author_badge_active():
		open_author_escrow()
		return
	var sheet: Dictionary = app.open_sheet("Trở thành Tác giả", 762.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 12)
	box.add_child(_step_track(1))
	box.add_child(UiKit.tracked("BƯỚC 1/3 · CAM KẾT BẢN QUYỀN", 7, UiKit.ACCENT, 2))
	box.add_child(UiKit.label("Viết trên giấy của mình.", 24, UiKit.INK, true))
	box.add_child(UiKit.wrap("Đọc và xác nhận bốn cam kết dưới đây. Khoản 100 Pi là tiền cọc hoàn lại, không phải phí nền tảng.", 10, UiKit.INK_2))
	var escrow := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(13, 11, 13, 11))
	var escrow_row := HBoxContainer.new()
	escrow_row.add_theme_constant_override("separation", 8)
	escrow.add_child(escrow_row)
	var amount := VBoxContainer.new()
	amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	amount.add_theme_constant_override("separation", 0)
	amount.add_child(UiKit.tracked("KÝ QUỸ VÀO ESCROW POOL", 7, UiKit.GOLD_BRIGHT, 1))
	amount.add_child(UiKit.label("100 Pi", 24, UiKit.CREAM, true))
	amount.add_child(UiKit.label("Hoàn lại sau 45 ngày · 10 chương · 0 vi phạm", 8, Color(0.96, 0.92, 0.85, 0.6)))
	escrow_row.add_child(amount)
	var seal := UiKit.badge("π", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08))
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	escrow_row.add_child(seal)
	box.add_child(escrow)
	var ui_state := {"checks": [false, false, false, false], "squares": [], "ticks": [], "next": null}
	var refresh := func() -> void:
		var checks: Array = ui_state["checks"]
		var all := true
		for i in checks.size():
			var on := bool(checks[i])
			var square: Panel = ui_state["squares"][i]
			var tick: Label = ui_state["ticks"][i]
			square.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT if on else Color(0, 0, 0, 0), 6, UiKit.ACCENT if on else UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
			tick.visible = on
			if not on:
				all = false
		var next_node: Button = ui_state["next"]
		if next_node != null and is_instance_valid(next_node):
			next_node.disabled = not all
			next_node.text = "Đọc cam kết & tiếp tục" if all else "Đánh dấu đủ 4 cam kết"
			next_node.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT if all else UiKit.PAPER_DEEP, 10, UiKit.ACCENT if all else UiKit.LINE_STRONG, 1, Vector4(16, 10, 16, 10)))
			next_node.add_theme_color_override("font_color", Color("#fff8f2") if all else UiKit.MUTED)
	var pledges := [
		"Tôi là tác giả của nội dung mình đăng, hoặc có quyền chuyển ngữ hợp pháp.",
		"Tôi không đăng lại, re-up hay dịch lậu truyện của người khác.",
		"Tôi chấp nhận bị lùi hoàn cọc 7–14 ngày khi vi phạm nhẹ.",
		"Tôi hiểu vi phạm nghiêm trọng có thể bị thu hồi huy hiệu và tịch thu cọc."
	]
	for i in pledges.size():
		box.add_child(_pledge_row(str(pledges[i]), i, ui_state, refresh))
	box.add_child(UiKit.wrap("Quy chế đầy đủ áp dụng cho truyện gốc và mọi bản dịch. Khiếu nại được xử lý trong 24 giờ.", 8, UiKit.MUTED))
	var footer := _sheet_footer(sheet)
	var next := UiKit.button("Đánh dấu đủ 4 cam kết", false, 11)
	next.disabled = true
	next.custom_minimum_size = Vector2(0, 42)
	next.pressed.connect(open_author_escrow_confirm)
	footer.add_child(next)
	ui_state["next"] = next
	refresh.call()


func _pledge_row(text: String, index: int, ui_state: Dictionary, refresh: Callable) -> Control:
	var row := UiKit.panel(UiKit.PAPER, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 9)
	row.add_child(line)
	var box := Panel.new()
	box.custom_minimum_size = Vector2(20, 20)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 6, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
	var tick := UiKit.label("✓", 11, UiKit.CREAM, true)
	tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tick.visible = false
	box.add_child(tick)
	line.add_child(box)
	var label := UiKit.wrap(text, 10, UiKit.INK_2)
	line.add_child(label)
	ui_state["squares"].append(box)
	ui_state["ticks"].append(tick)
	MobileUi.ignore_mouse(row)
	MobileUi.press(row, func() -> void:
		var checks: Array = ui_state["checks"]
		checks[index] = not bool(checks[index])
		refresh.call()
	)
	return row


func open_author_escrow_confirm() -> void:
	var balance := float(app.store.tokens.get("PI", 0.0))
	var sheet: Dictionary = app.open_sheet("Xác nhận ký quỹ", 720.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 11)
	box.add_child(_step_track(2))
	box.add_child(UiKit.tracked("BƯỚC 2/3 · GIAO DỊCH KÝ QUỸ", 7, UiKit.ACCENT, 2))
	box.add_child(UiKit.label("Chuyển 100 Pi vào quỹ.", 23, UiKit.INK, true))
	box.add_child(UiKit.wrap("Khoản này nằm trong hợp đồng ký quỹ, chỉ hoàn về ví của bạn khi đạt điều kiện.", 10, UiKit.INK_2))
	var wallet := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var wallet_box := VBoxContainer.new()
	wallet_box.add_theme_constant_override("separation", 9)
	wallet.add_child(wallet_box)
	wallet_box.add_child(UiKit.tracked("VÍ PI CỦA BẠN", 7, UiKit.MUTED, 1))
	wallet_box.add_child(_money_line("Số dư hiện tại", "%s Pi" % MobileUi.pi_text(balance), UiKit.INK))
	wallet_box.add_child(_money_line("Ký quỹ vào Escrow Pool", "−100 Pi", UiKit.ACCENT, true))
	wallet_box.add_child(_money_line("Phí mạng (ước tính)", "0,01 Pi", UiKit.MUTED))
	wallet_box.add_child(UiKit.vline(1, UiKit.LINE))
	wallet_box.add_child(_money_line("Còn lại trong ví", "%s Pi" % MobileUi.pi_text(maxf(0.0, balance - 100.0)), UiKit.OK, true))
	box.add_child(wallet)
	var pool := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var pool_box := VBoxContainer.new()
	pool_box.add_theme_constant_override("separation", 3)
	pool.add_child(pool_box)
	pool_box.add_child(UiKit.tracked("VÍ KÝ QUỸ NHẬN TIỀN", 7, UiKit.MUTED, 1))
	pool_box.add_child(UiKit.label("Nét Chữ Escrow Pool", 10, UiKit.INK))
	var addr := UiKit.label(NetStore.ESCROW_POOL_ADDRESS.substr(0, 12) + "…" + NetStore.ESCROW_POOL_ADDRESS.substr(NetStore.ESCROW_POOL_ADDRESS.length() - 6, 6), 8, UiKit.MUTED)
	addr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pool_box.add_child(addr)
	box.add_child(pool)
	var note := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(11, 9, 11, 9))
	note.add_child(UiKit.wrap("Giao dịch mô phỏng trên máy này. Không có Pi thật bị chuyển. Trong bản phát hành, giao dịch được ký bằng ví Pi của bạn.", 8, UiKit.WARN_INK))
	box.add_child(note)
	var footer := _sheet_footer(sheet)
	var confirm := UiKit.button("Xác nhận & ký quỹ 100 Pi", true, 11)
	confirm.custom_minimum_size = Vector2(0, 42)
	confirm.pressed.connect(_confirm_escrow.bind(confirm))
	footer.add_child(confirm)
	var back := UiKit.ghost_button("‹ Quay lại cam kết", 9)
	back.pressed.connect(open_author_join)
	footer.add_child(back)


func _money_line(label_text: String, value: String, tone: Color, strong: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := UiKit.label(label_text, 9 if not strong else 10, UiKit.INK_2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(UiKit.label(value, 11 if strong else 10, tone, strong))
	return row


func _confirm_escrow(button: Button) -> void:
	button.disabled = true
	button.text = "Đang chờ mạng xác nhận…"
	await get_tree().create_timer(1.1).timeout
	if not is_instance_valid(button):
		return
	var result: Dictionary = app.store.join_author_program()
	if not bool(result.get("ok", false)):
		button.disabled = false
		button.text = "Xác nhận & ký quỹ 100 Pi"
		app.toast(str(result.get("message", "Không thể ký quỹ.")))
		return
	app._close_sheets()
	open_author_success()


func open_author_success() -> void:
	var sheet: Dictionary = app.open_sheet("Đã cấp huy hiệu", 762.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 12)
	box.add_child(_step_track(3))
	box.add_child(UiKit.tracked("BƯỚC 3/3 · ĐÃ CẤP QUYỀN", 7, UiKit.OK, 2))
	var seal_wrap := CenterContainer.new()
	var seal := Panel.new()
	seal.custom_minimum_size = Vector2(94, 94)
	var seal_style := UiKit.box(UiKit.PINE, 47, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.7), 2, Vector4(0, 0, 0, 0))
	seal_style.shadow_color = Color(0.1, 0.08, 0.05, 0.28)
	seal_style.shadow_size = 16
	seal_style.shadow_offset = Vector2(0, 7)
	seal.add_theme_stylebox_override("panel", seal_style)
	var mark := UiKit.label("✓", 40, UiKit.GOLD_BRIGHT, true)
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	seal_wrap.add_child(seal)
	box.add_child(seal_wrap)
	var title := UiKit.label("Bạn là Tác giả Xác thực.", 23, UiKit.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var badge_wrap := CenterContainer.new()
	badge_wrap.add_child(MobileUi.verified_badge("VERIFIED AUTHOR · ĐÃ XÁC THỰC", 8))
	box.add_child(badge_wrap)
	box.add_child(UiKit.wrap("Huy hiệu có hiệu lực ngay và vẫn còn khi bạn hoàn cọc. Giao dịch đã được ghi nhận trên mạng Pi.", 9, UiKit.INK_2))
	var tx := UiKit.label("TX  " + str(app.store.author_program.get("tx", "—")), 8, UiKit.MUTED)
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tx)
	var probation := UiKit.panel(UiKit.PINE, 16, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(13, 12, 13, 12))
	var probation_box := VBoxContainer.new()
	probation_box.add_theme_constant_override("separation", 6)
	probation.add_child(probation_box)
	probation_box.add_child(UiKit.tracked("GIAI ĐOẠN THỬ THÁCH BẮT ĐẦU", 7, UiKit.GOLD_BRIGHT, 1))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats.add_child(_dark_stat("THỜI GIAN", "45 ngày"))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("TỐI THIỂU", "10 chương"))
	stats.add_child(_dark_rule())
	stats.add_child(_dark_stat("VI PHẠM", "0"))
	probation_box.add_child(stats)
	probation_box.add_child(UiKit.label("Bạn vẫn nhận 88% doanh thu bán chương và Tip trong suốt thời gian này.", 8, Color(0.96, 0.92, 0.85, 0.65)))
	box.add_child(probation)
	var unlocked := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var unlocked_box := VBoxContainer.new()
	unlocked_box.add_theme_constant_override("separation", 8)
	unlocked.add_child(unlocked_box)
	unlocked_box.add_child(UiKit.label("Đã mở khoá", 13, UiKit.INK, true))
	unlocked_box.add_child(_benefit_row("✎", "Đăng truyện & chương mới", "Kèm nhãn ngôn ngữ, giá chương và lịch cập nhật.", UiKit.OK))
	unlocked_box.add_child(_benefit_row("π", "Đặt giá chương & nhận Tip", "88% doanh thu về ví tác giả.", UiKit.OK))
	unlocked_box.add_child(_benefit_row("文", "Bật chia sẻ dịch thuật", "Duyệt dịch giả và tỷ lệ chia cho từng dự án.", UiKit.OK))
	box.add_child(unlocked)
	var rules := UiKit.ghost_button("Xem quy chế ký quỹ", 9)
	rules.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rules.pressed.connect(open_author_policy)
	box.add_child(rules)
	var footer := _sheet_footer(sheet)
	var go := UiKit.button("Mở Creator Studio", true, 12)
	go.custom_minimum_size = Vector2(0, 42)
	go.pressed.connect(func() -> void:
		app._close_sheets()
		app.studio_section = "dashboard"
		app.show_studio()
	)
	footer.add_child(go)


func open_withdraw() -> void:
	if not app.store.author_eligible():
		app.toast("Chưa đủ điều kiện hoàn cọc")
		return
	var sheet: Dictionary = app.open_sheet("Hoàn cọc tác giả", 742.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 12)
	var badge_wrap := CenterContainer.new()
	badge_wrap.add_child(MobileUi.verified_badge("HUY HIỆU ĐƯỢC GIỮ NGUYÊN", 8))
	box.add_child(badge_wrap)
	box.add_child(UiKit.label("Lấy lại 100 Pi.", 24, UiKit.INK, true))
	box.add_child(UiKit.wrap("Bạn đã hoàn tất thử thách. Chọn rút cọc về ví hoặc để lại quỹ. Huy hiệu tác giả không bị ảnh hưởng.", 10, UiKit.INK_2))
	var withdraw_card := UiKit.panel(UiKit.PINE, 16, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.32), 1, Vector4(14, 13, 14, 13))
	var withdraw_box := VBoxContainer.new()
	withdraw_box.add_theme_constant_override("separation", 5)
	withdraw_card.add_child(withdraw_box)
	withdraw_box.add_child(UiKit.tracked("RÚT VỀ VÍ PI CÁ NHÂN", 7, UiKit.GOLD_BRIGHT, 1))
	var amount_row := HBoxContainer.new()
	amount_row.add_theme_constant_override("separation", 6)
	amount_row.add_child(UiKit.label("100", 30, UiKit.CREAM, true))
	var unit := UiKit.label("Pi", 13, UiKit.GOLD_BRIGHT)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	amount_row.add_child(unit)
	withdraw_box.add_child(amount_row)
	withdraw_box.add_child(UiKit.label("Ví pi1havu…c4a2 · về trong 1–2 phút", 8, Color(0.96, 0.92, 0.85, 0.6)))
	withdraw_box.add_child(UiKit.label("Điểm uy tín giữ nguyên %d/100." % app.store.author_reputation(), 8, Color(0.96, 0.92, 0.85, 0.6)))
	box.add_child(withdraw_card)
	var keep_card := UiKit.panel(UiKit.SURFACE, 16, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.34), 1, Vector4(14, 13, 14, 13))
	var keep_box := VBoxContainer.new()
	keep_box.add_theme_constant_override("separation", 5)
	keep_card.add_child(keep_box)
	keep_box.add_child(UiKit.tracked("HOẶC ĐỂ LẠI TRONG QUỸ", 7, UiKit.OK, 1))
	keep_box.add_child(UiKit.label("+12 điểm uy tín", 18, UiKit.INK, true))
	keep_box.add_child(UiKit.wrap("Hồ sơ được ưu tiên đề xuất, hiển thị nổi bật hơn trong khám phá và đề xuất truyện.", 9, UiKit.INK_2))
	keep_box.add_child(UiKit.label("100 Pi vẫn thuộc về bạn và có thể rút sau.", 8, UiKit.MUTED))
	box.add_child(keep_card)
	var footer := _sheet_footer(sheet)
	var withdraw := UiKit.button("Rút 100 Pi về ví", true, 11)
	withdraw.custom_minimum_size = Vector2(0, 42)
	withdraw.pressed.connect(_do_withdraw.bind(withdraw))
	footer.add_child(withdraw)
	var keep := UiKit.ghost_button("Để lại 100 Pi trong quỹ", 10)
	keep.custom_minimum_size = Vector2(0, 34)
	keep.pressed.connect(_do_keep.bind(keep))
	footer.add_child(keep)


func _do_withdraw(button: Button) -> void:
	button.disabled = true
	button.text = "Đang hoàn cọc…"
	await get_tree().create_timer(0.9).timeout
	if not is_instance_valid(button):
		return
	var result: Dictionary = app.store.author_withdraw()
	if not bool(result.get("ok", false)):
		button.disabled = false
		button.text = "Rút 100 Pi về ví"
		app.toast(str(result.get("message", "Không thể hoàn cọc.")))
		return
	app._close_sheets()
	open_withdraw_success(result)


func _do_keep(button: Button) -> void:
	button.disabled = true
	var result: Dictionary = app.store.author_keep_escrow()
	if not bool(result.get("ok", false)):
		button.disabled = false
		app.toast(str(result.get("message", "Không thể tái ký quỹ.")))
		return
	app._close_sheets()
	app.studio_section = "dashboard"
	app.show_studio()
	app.toast("Đã để lại 100 Pi · uy tín tăng lên %d" % int(result.get("reputation", 0)))


func open_withdraw_success(result: Dictionary) -> void:
	var amount := float(result.get("amount", 100.0))
	var sheet: Dictionary = app.open_sheet("Hoàn cọc thành công", 700.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 11)
	var seal_wrap := CenterContainer.new()
	var seal := Panel.new()
	seal.custom_minimum_size = Vector2(88, 88)
	seal.add_theme_stylebox_override("panel", UiKit.box(UiKit.OK, 44, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var mark := UiKit.label("✓", 38, UiKit.CREAM, true)
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	seal_wrap.add_child(seal)
	box.add_child(seal_wrap)
	var title := UiKit.label("Đã hoàn %s Pi." % MobileUi.pi_text(amount), 23, UiKit.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiKit.wrap("Huy hiệu Tác giả Xác thực vẫn còn trên hồ sơ và mọi truyện của bạn.", 10, UiKit.INK_2))
	var wallet := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var wallet_box := VBoxContainer.new()
	wallet_box.add_theme_constant_override("separation", 9)
	wallet.add_child(wallet_box)
	wallet_box.add_child(_money_line("Ví Pi của bạn", "%s Pi" % MobileUi.pi_text(float(app.store.tokens.get("PI", 0.0))), UiKit.OK, true))
	wallet_box.add_child(_money_line("Điểm uy tín", "%d/100" % app.store.author_reputation(), UiKit.INK))
	wallet_box.add_child(_money_line("Huy hiệu tác giả", "Đang hiệu lực", UiKit.OK))
	box.add_child(wallet)
	box.add_child(UiKit.wrap("Muốn tăng độ ưu tiên? Bạn có thể tái ký quỹ bất cứ lúc nào từ Creator Studio.", 8, UiKit.MUTED))
	var footer := _sheet_footer(sheet)
	var done := UiKit.button("Xong", true, 11)
	done.custom_minimum_size = Vector2(0, 42)
	done.pressed.connect(func() -> void:
		app._close_sheets()
		app.studio_section = "dashboard"
		app.show_studio()
	)
	footer.add_child(done)


func open_slash_result(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể xử lý vi phạm.")))
		return
	var amount := float(result.get("amount", 0.0))
	var sheet: Dictionary = app.open_sheet("Xử lý vi phạm nghiêm trọng", 730.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 11)
	var hero := UiKit.panel(UiKit.PINE, 16, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.6), 1, Vector4(14, 13, 14, 13))
	var hero_box := VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 6)
	hero.add_child(hero_box)
	hero_box.add_child(UiKit.tracked("QUYẾT ĐỊNH KIỂM DUYỆT", 7, Color("#e79a8c"), 2))
	hero_box.add_child(UiKit.label("Đã tịch thu %s Pi." % MobileUi.pi_text(amount), 22, UiKit.CREAM, true))
	hero_box.add_child(UiKit.wrap("Huy hiệu tác giả đã bị thu hồi và quyền đăng bài đã khoá. Số Pi còn lại %s được giữ để xử lý kháng nghị." % MobileUi.pi_text(float(result.get("remaining", 0.0))), 9, Color(0.96, 0.92, 0.85, 0.7)))
	box.add_child(hero)
	var alloc := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var alloc_box := VBoxContainer.new()
	alloc_box.add_theme_constant_override("separation", 8)
	alloc.add_child(alloc_box)
	alloc_box.add_child(UiKit.tracked("PHÂN BỔ %s PI" % MobileUi.pi_text(amount).to_upper(), 7, UiKit.MUTED, 1))
	alloc_box.add_child(_alloc_row(UiKit.ACCENT, "Người tố cáo đúng · 50%", "%s Pi" % MobileUi.pi_text(float(result.get("whistleblower", 0.0)))))
	alloc_box.add_child(_alloc_row(UiKit.GOLD, "Tác giả gốc · 30%", "%s Pi" % MobileUi.pi_text(float(result.get("original", 0.0)))))
	alloc_box.add_child(_alloc_row(UiKit.PINE_2, "Quỹ vận hành & kiểm duyệt · 20%", "%s Pi" % MobileUi.pi_text(float(result.get("platform", 0.0)))))
	if bool(result.get("original_held", false)):
		alloc_box.add_child(UiKit.wrap("Tác giả gốc chưa xác minh trên nền tảng: phần 30% được giữ chờ, không chuyển cho bên khác.", 8, UiKit.WARN_INK))
	box.add_child(alloc)
	box.add_child(UiKit.wrap("Đạo văn, re-up truyện của người khác và nội dung cấm đều bị xử lý theo cùng quy chế. Bạn có thể gửi kháng nghị trong 7 ngày.", 9, UiKit.MUTED))
	var rules := UiKit.ghost_button("Xem quy chế ký quỹ", 9)
	rules.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rules.pressed.connect(open_author_policy)
	box.add_child(rules)
	var footer := _sheet_footer(sheet)
	var done := UiKit.button("Đã hiểu", true, 11)
	done.custom_minimum_size = Vector2(0, 42)
	done.pressed.connect(func() -> void:
		app._close_sheets()
		app.studio_section = "dashboard"
		app.show_studio()
	)
	footer.add_child(done)


func _open_appeal() -> void:
	var sheet: Dictionary = app.open_sheet("Kháng nghị quyết định", 640.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Bạn có 7 ngày để gửi bằng chứng. Trong thời gian xem xét, số Pi còn lại trong quỹ được giữ nguyên, huy hiệu tạm thu hồi.", 10, UiKit.INK_2))
	box.add_child(_field_label("Nội dung kháng nghị"))
	var body := _text_area("", 150, "Trình bày ngắn gọn và đính kèm đường dẫn bằng chứng nếu có…")
	box.add_child(body)
	box.add_child(UiKit.label("Hội đồng kiểm duyệt phản hồi trong 5 ngày làm việc.", 8, UiKit.MUTED))
	var send := UiKit.button("Gửi kháng nghị", true, 11)
	send.pressed.connect(func() -> void:
		var text := body.text.strip_edges()
		if text.length() < 20:
			app.toast("Cần ít nhất 20 ký tự để gửi kháng nghị")
			return
		app._close_sheets()
		app.toast("Đã gửi kháng nghị · hồ sơ đang được xem xét")
	)
	_sheet_footer(sheet).add_child(send)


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
