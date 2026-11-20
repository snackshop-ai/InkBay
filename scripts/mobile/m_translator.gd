class_name MTranslatorView
extends Control

const LANG_NAMES := {"vi": "Tiếng Việt", "en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
const SEGMENTS := [
	["overview", "Tổng quan"],
	["applications", "Hồ sơ thử"],
	["review", "Đánh giá"],
	["workspace", "Không gian"],
	["earnings", "Thu nhập"]
]

var app: Control
var store: NetStore
var section := "overview"
var current_project := ""
var current_review := ""
var content_host: Control
var seg_buttons := {}

var review_scores := {"natural": 4, "voice": 4, "glossary": 4}
var review_comment: TextEdit
var comment_count: Label
var star_buttons: Array = []
var score_labels := {}
var review_result := {}

var editor_draft: TextEdit
var editor_count: Label
var editor_mode := "prose"
var bubble_editors: Array = []


func build(p_app: Control, p_section: String = "overview", p_project: String = "") -> void:
	app = p_app
	store = app.store
	section = p_section if p_section in ["overview", "applications", "review", "workspace", "earnings"] else "overview"
	current_project = p_project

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
	_render()


func _header() -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	var back := UiKit.ghost_button("‹  Hồ sơ", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(0, 26)
	back.pressed.connect(func() -> void: app.show_profile())
	stack.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := UiKit.label("Trung tâm Dịch giả", 25, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(MobileUi.verified_badge("HUY HIỆU", 6))
	stack.add_child(row)

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 7)
	meta.add_child(UiKit.tracked("3 LỚP THẨM ĐỊNH · BLIND REVIEW", 7, UiKit.ACCENT, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(fill)
	meta.add_child(UiKit.label("Uy tín %d · %d truyện" % [int(store.translator_profile().get("reputation", 0)), int(store.translator_profile().get("completed", 0))], 8, UiKit.MUTED))
	stack.add_child(meta)
	return stack


func _segments() -> Control:
	var strip := MobileUi.strip(36, 5)
	var box: HBoxContainer = strip["box"]
	var counts := {"review": _reviewable_count()}
	for seg in SEGMENTS:
		var key := str(seg[0])
		var label_text := str(seg[1])
		if counts.has(key) and int(counts[key]) > 0:
			label_text += " %d" % int(counts[key])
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


func _render() -> void:
	if content_host == null:
		return
	for child in content_host.get_children():
		child.queue_free()
	if section == "workspace" and not current_project.is_empty():
		content_host.add_child(_editor_page())
		return
	if section == "review" and not current_review.is_empty():
		content_host.add_child(_review_detail())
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


func _overview(col: VBoxContainer) -> void:
	col.add_child(_tier_hero())
	col.add_child(_review_cta())
	col.add_child(_head_row("Truyện đang dịch", "Không gian", func() -> void: _select("workspace")))
	for project in store.translator_projects():
		col.add_child(_project_mini(project))
	col.add_child(_head_row("Thu nhập bản dịch", "Chi tiết", func() -> void: _select("earnings")))
	col.add_child(_earn_mini())
	col.add_child(_head_row("Phân cấp dịch giả", "", Callable()))
	col.add_child(_tier_ladder())
	col.add_child(UiKit.wrap("Bản dịch thử ẩn danh với tác giả. Hội đồng bản ngữ chấm 3 tiêu chí, tác giả quyết định cuối cùng. Mọi khoản chia ghi nhận theo phiên bản ngôn ngữ.", 8, UiKit.MUTED))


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


func _review_cta() -> Control:
	var reviewable := _reviewable_count()
	var card := UiKit.panel(UiKit.SURFACE, 18, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.42), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var seal := UiKit.panel(UiKit.WARN_BG, 12, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(38, 38)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glyph := UiKit.label("◍", 18, UiKit.GOLD, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(glyph)
	row.add_child(seal)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label("Trung tâm đánh giá ẩn danh", 14, UiKit.INK, true))
	text.add_child(UiKit.label("%d bản dịch đúng ngôn ngữ của bạn · %d phiên chờ chốt" % [reviewable, store.translator_pending_count()], 8, UiKit.MUTED))
	row.add_child(text)
	box.add_child(row)
	var quota := HBoxContainer.new()
	quota.add_theme_constant_override("separation", 8)
	var used := int(store.translator_profile().get("reviews_today", 0))
	var limit := int(store.translator_profile().get("review_limit", 5))
	quota.add_child(_bar(float(used), float(limit), UiKit.GOLD, 5))
	quota.add_child(UiKit.label("%d/%d lượt hôm nay" % [used, limit], 8, UiKit.MUTED))
	box.add_child(quota)
	var open := UiKit.button("Chấm bản dịch %d" % reviewable if reviewable > 0 else "Mở trung tâm đánh giá", true, 11)
	open.custom_minimum_size = Vector2(0, 34)
	open.pressed.connect(func() -> void: _select("review"))
	box.add_child(open)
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
	col.add_child(_head_block("Phiên thử của tôi", "Bản dịch thử 500–800 từ đầu Chương 1, ẩn danh với hội đồng đánh giá."))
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
		col.add_child(_my_application_card(item))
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


func _reviewable_count() -> int:
	var total := 0
	for item in store.translator_review_queue():
		if store.translator_can_review_lang(str(item.get("lang", ""))):
			total += 1
	return total


func _hours_left(ts: int) -> int:
	return maxi(0, int(ceil(float(ts - int(Time.get_unix_time_from_system())) / 3600.0)))


func _pct(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


func _review_center(col: VBoxContainer) -> void:
	col.add_child(_head_block("Trung tâm Đánh giá Cộng đồng", "Bản dịch thử được ẩn danh và chỉ người đọc đúng ngôn ngữ đích mới chấm được."))
	col.add_child(_review_pipeline())
	col.add_child(_review_quota_card())
	if not review_result.is_empty():
		col.add_child(_review_result_card())

	var open_count := 0
	var locked := 0
	var queue := store.translator_review_queue()
	for item in queue:
		if store.translator_can_review_lang(str(item.get("lang", ""))):
			open_count += 1
	col.add_child(_head_row("Hàng chờ đúng ngôn ngữ · %d" % open_count, "Làm mới", func() -> void: _render()))
	for item in queue:
		if store.translator_can_review_lang(str(item.get("lang", ""))):
			col.add_child(_review_card(item, true))
	if open_count == 0:
		col.add_child(_note_card("Không còn bản chờ bạn", "Bản dịch mới sẽ xuất hiện khi có ứng viên nộp cho ngôn ngữ bạn đã khai báo. Lượt đánh giá làm mới mỗi ngày."))

	var locked_items: Array = []
	for item in store.translator_applications():
		if str(item.get("status", "")) != "reviewing":
			continue
		if bool(item.get("reviewed_by_me", false)) or bool(item.get("is_mine", false)):
			continue
		if not store.translator_can_review_lang(str(item.get("lang", ""))):
			locked_items.append(item)
	if not locked_items.is_empty():
		locked += locked_items.size()
		col.add_child(_head_row("Phiên ngoài ngôn ngữ của bạn · %d" % locked, "", Callable()))
		for item in locked_items:
			col.add_child(_review_card(item, false))
	col.add_child(UiKit.wrap("Quy tắc đồng thuận: lượt chấm chỉ được tính đầy đủ khi nằm trong biên ±1,5 so với mặt bằng hội đồng. Mỗi tài khoản tối đa 5 lượt/ngày.", 8, UiKit.MUTED))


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
	var before := float(store.translator_application(target_id).get("community_score", 0.0))
	var result: Dictionary = store.translator_review_application(target_id, review_scores, review_comment.text)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Chưa gửi được đánh giá")))
		return
	review_result = result
	review_result["before"] = before
	current_review = ""
	review_scores = {"natural": 4, "voice": 4, "glossary": 4}
	_render()
	app.toast("Đánh giá hợp lệ · +2 điểm đóng góp" if bool(result.get("valid", false)) else "Đã ghi nhận · chưa tính do lệch mặt bằng")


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
	col.add_child(_head_row("Lịch sử đối soát", "", Callable()))
	var ledger: Array = store.translator.get("ledger", [])
	if ledger.is_empty():
		col.add_child(UiKit.wrap("Chưa có giao dịch.", 9, UiKit.MUTED))
	for entry in ledger:
		col.add_child(_ledger_row(entry))
	col.add_child(UiKit.wrap("Ví nhận thu nhập sau khi đối soát. Bản dịch hoàn thành trước khi quyền bị thu hồi vẫn được hưởng doanh thu các chương đã xuất bản.", 8, UiKit.MUTED))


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
	gradient.offsets = PackedFloat32Array([0.0, 0.699, 0.7, 0.899, 0.9, 1.0])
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
	for pair in [["Tác giả 70%", UiKit.ACCENT], ["Dịch giả 20%", UiKit.OK], ["Nền tảng 10%", UiKit.GOLD]]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.add_child(UiKit.dot(pair[1], 6))
		item.add_child(UiKit.label(str(pair[0]), 8, UiKit.MUTED))
		legend.add_child(item)
	box.add_child(legend)
	box.add_child(UiKit.wrap("Áp dụng cho mở khóa chương, Story Pass gắn bản dịch và Tip riêng cho dịch giả. Tỷ lệ do tác giả đặt trong tin tuyển.", 8, UiKit.MUTED))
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


