class_name ReaderView
extends Control

const THEMES := {
	"light": {"bg": "#f7f2e8", "ink": "#241f19", "muted": "#7d7062", "line": "#e3d7c5", "surface": "#fffdf8"},
	"sepia": {"bg": "#efe2c9", "ink": "#35281a", "muted": "#7d6a51", "line": "#dcc9a6", "surface": "#f8efdc"},
	"dark": {"bg": "#0f0d15", "ink": "#ece7f6", "muted": "#9a91ab", "line": "#2a2538", "surface": "#181422"},
	"night": {"bg": "#08070c", "ink": "#d7d0e4", "muted": "#857d94", "line": "#221d2c", "surface": "#121019"}
}

var app: Control
var story: Dictionary
var chapter: Dictionary
var slug: String
var index: int
var settings_open := false
var palette: Dictionary

var scroll: ScrollContainer
var column: VBoxContainer
var prose: RichTextLabel
var progress_fill: ColorRect
var settings_panel: Control
var settings_scrim: ColorRect
var save_timer: Timer
var toast_layer: Control


func build(p_app: Control, p_slug: String, p_index: int, p_settings_open: bool = false) -> void:
	app = p_app
	slug = p_slug
	index = p_index
	settings_open = p_settings_open
	story = app.store.story_by_slug(slug)
	chapter = app.store.get_chapter(str(story.get("id", "")), index)
	palette = THEMES.get(str(app.store.settings.get("theme", "sepia")), THEMES["sepia"])

	var bg := ColorRect.new()
	bg.color = Color.from_string(str(palette["bg"]), UiKit.PAPER)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_build_top_bar()
	_build_scroll()
	add_child(_build_watermark())
	_build_settings()
	if app.store.can_read(chapter).get("ok", false):
		var award: Dictionary = app.store.mark_read(chapter)
		if bool(award.get("new", false)):
			call_deferred("_show_award", award)
			app.refresh_wallet()

	toast_layer = Control.new()
	toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_layer)

	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 1.0
	add_child(save_timer)
	save_timer.timeout.connect(_flush_progress)

	call_deferred("_restore_deferred")


func _build_top_bar() -> void:
	var bar := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PAPER
	sb.border_width_bottom = 1
	sb.border_color = UiKit.LINE
	bar.add_theme_stylebox_override("panel", sb)
	bar.anchor_right = 1.0
	bar.offset_bottom = 56.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)

	var top_cover := ColorRect.new()
	top_cover.color = UiKit.PAPER
	top_cover.anchor_right = 1.0
	top_cover.offset_bottom = 57.0
	top_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_cover)

	var hair := ColorRect.new()
	hair.color = UiKit.LINE
	hair.anchor_right = 1.0
	hair.offset_top = 57.0
	hair.offset_bottom = 58.0
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hair)

	var row := HBoxContainer.new()
	row.anchor_right = 1.0
	row.offset_bottom = 56.0
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 8)
	add_child(row)

	var back := UiKit.ghost_button("‹  Mục lục", 11)
	back.custom_minimum_size = Vector2(0, 36)
	back.add_theme_color_override("font_color", UiKit.INK_2)
	back.pressed.connect(func() -> void: app.show_story(slug))
	row.add_child(back)

	var title := UiKit.label("%s  ·  Ch. %d" % [str(story.get("title", "")), index], 11, UiKit.MUTED, true)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)

	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var download := UiKit.ghost_button("Tải", 10)
	download.custom_minimum_size = Vector2(0, 36)
	download.add_theme_color_override("font_color", UiKit.INK_2)
	download.tooltip_text = "Tải chương để đọc offline"
	download.pressed.connect(_toggle_download)
	row.add_child(download)

	var settings_button := UiKit.ghost_button("Aa", 13)
	settings_button.custom_minimum_size = Vector2(0, 36)
	settings_button.add_theme_color_override("font_color", UiKit.INK_2)
	settings_button.tooltip_text = "Tuỳ chỉnh đọc"
	settings_button.pressed.connect(_toggle_settings)
	row.add_child(settings_button)

	var track := Control.new()
	track.anchor_right = 1.0
	track.offset_top = 55.0
	track.offset_bottom = 57.0
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(track)
	progress_fill = ColorRect.new()
	progress_fill.color = UiKit.ACCENT
	progress_fill.anchor_right = 0.0
	progress_fill.anchor_bottom = 1.0
	progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(progress_fill)


func _build_scroll() -> void:
	scroll = ScrollContainer.new()
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_top = 58.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 70)
	scroll.add_child(margin)

	var center_row := HBoxContainer.new()
	margin.add_child(center_row)
	var left_gap := Control.new()
	left_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_row.add_child(left_gap)

	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(0, 0)
	col.add_theme_constant_override("separation", 10)
	center_row.add_child(col)
	column = col
	resized.connect(_update_measure)
	_update_measure.call_deferred()

	var right_gap := Control.new()
	right_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_row.add_child(right_gap)

	var kicker := UiKit.label("CHƯƠNG %d · %s" % [index, str(story.get("genre", "")).to_upper()], 10, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kicker)

	var title := UiKit.label(str(chapter.get("title", "")), 30, Color.from_string(str(palette["ink"]), UiKit.INK), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)

	var words := 0
	for paragraph in chapter.get("body", []):
		words += str(paragraph).split(" ", false).size()
	var meta := UiKit.label("%s · %s chữ · khoảng %d phút đọc" % [str(story.get("author", "")), str(words), maxi(1, int(round(float(words) / 220.0)))], 11, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(meta)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 22)
	col.add_child(gap)

	var readable: Dictionary = app.store.can_read(chapter)
	if readable.get("ok", false):
		var campaign: Dictionary = app.store.earn_campaign(story)
		if not campaign.is_empty():
			var earn_row := HBoxContainer.new()
			earn_row.alignment = BoxContainer.ALIGNMENT_CENTER
			earn_row.add_child(UiKit.badge("◈ %d READ / chương · hôm nay %d/%d" % [app.store.earn_rate(story), app.store.earned_today(str(story.get("id", ""))), app.store.earn_cap(story)], UiKit.WARN_INK, UiKit.WARN_BG))
			col.add_child(earn_row)
		prose = RichTextLabel.new()
		prose.bbcode_enabled = false
		prose.fit_content = true
		prose.scroll_active = false
		prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prose.custom_minimum_size = Vector2(0, 0)
		prose.add_theme_font_override("normal_font", UiKit.serif_font())
		prose.add_theme_color_override("default_color", Color.from_string(str(palette["ink"]), UiKit.INK))
		prose.selection_enabled = false
		prose.context_menu_enabled = false
		prose.text = "\n\n".join(chapter.get("body", []))
		col.add_child(prose)
		_apply_typography()
	else:
		col.add_child(_build_locked())

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap2)

	col.add_child(_build_nav())
	if readable.get("ok", false):
		var gap3 := Control.new()
		gap3.custom_minimum_size = Vector2(0, 30)
		col.add_child(gap3)
		var translation := _build_translation_card()
		if translation != null:
			col.add_child(translation)
			var gap4 := Control.new()
			gap4.custom_minimum_size = Vector2(0, 22)
			col.add_child(gap4)
		col.add_child(_build_comments())


func _build_locked() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)

	var body: Array = chapter.get("body", [])
	var teaser_text := ""
	for i in mini(2, body.size()):
		teaser_text += str(body[i]) + "\n\n"
	var teaser := RichTextLabel.new()
	teaser.bbcode_enabled = false
	teaser.fit_content = true
	teaser.scroll_active = false
	teaser.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	teaser.text = teaser_text
	teaser.add_theme_font_override("normal_font", UiKit.serif_font())
	teaser.add_theme_font_size_override("normal_font_size", int(app.store.settings.get("size", 18)))
	teaser.add_theme_color_override("default_color", Color.from_string(str(palette["muted"]), UiKit.MUTED))
	teaser.modulate.a = 0.35
	box.add_child(teaser)

	var card := UiKit.panel(Color.from_string(str(palette["surface"]), UiKit.SURFACE), 18, Color.from_string(str(palette["line"]), UiKit.LINE), 1, Vector4(28, 24, 28, 24))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	card.add_child(inner)

	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_child(UiKit.badge("Chương trả phí", UiKit.WARN_INK, UiKit.WARN_BG))
	inner.add_child(badge_row)

	var heading := UiKit.label("Mở khoá để đọc tiếp", 22, Color.from_string(str(palette["ink"]), UiKit.INK), true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(heading)

	var price := UiKit.label(UiKit.money(int(chapter.get("price", 0))), 30, Color.from_string(str(palette["ink"]), UiKit.INK), true)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(price)

	var note := UiKit.wrap("Một lần mở khoá, đọc lại mãi mãi. Ví của bạn: %s." % UiKit.money(app.store.wallet), 12, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(note)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	var unlock := UiKit.button("Mở khoá chương", true)
	unlock.pressed.connect(_on_unlock)
	actions.add_child(unlock)
	var topup := UiKit.button("Nạp thêm tiền")
	topup.pressed.connect(func() -> void: app.open_wallet())
	actions.add_child(topup)
	inner.add_child(actions)

	var fine_text := "Tác giả nhận 88% · nền tảng 12% · tiền được giữ 10 ngày để xử lý khiếu nại bản quyền."
	var pass_price := float(story.get("pass_price", 0.0))
	if pass_price > 0.0 and not app.store.owns_pass(str(story.get("id", ""))):
		fine_text += " Hoặc mua Story Pass %.1f USDC ở trang truyện để mở toàn bộ." % pass_price
	var fine := UiKit.wrap(fine_text, 11, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	fine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(fine)

	box.add_child(card)
	return box


func _build_comments() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.add_child(UiKit.vline(1, Color.from_string(str(palette["line"]), UiKit.LINE)))
	var items: Array = app.store.comments_for(str(chapter.get("id", "")))
	box.add_child(UiKit.label("Bình luận (%d)" % items.size(), 17, Color.from_string(str(palette["ink"]), UiKit.INK), true))
	for item in items:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		head.add_child(UiKit.label(str(item.get("name", "Ẩn danh")), 12, Color.from_string(str(palette["ink"]), UiKit.INK)))
		head.add_child(UiKit.label(str(item.get("at", "")), 11, Color.from_string(str(palette["muted"]), UiKit.MUTED)))
		row.add_child(head)
		row.add_child(UiKit.wrap(str(item.get("text", "")), 13, Color.from_string(str(palette["ink"]), UiKit.INK)))
		box.add_child(row)
	var entry := HBoxContainer.new()
	entry.add_theme_constant_override("separation", 10)
	var input := LineEdit.new()
	input.placeholder_text = "Chia sẻ cảm nhận của bạn…"
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 13)
	input.add_theme_color_override("font_color", Color.from_string(str(palette["ink"]), UiKit.INK))
	input.add_theme_color_override("font_placeholder_color", Color.from_string(str(palette["muted"]), UiKit.MUTED))
	input.add_theme_stylebox_override("normal", UiKit.box(Color.from_string(str(palette["surface"]), UiKit.SURFACE), 10, Color.from_string(str(palette["line"]), UiKit.LINE), 1, Vector4(14, 8, 14, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(Color.from_string(str(palette["surface"]), UiKit.SURFACE), 10, UiKit.ACCENT, 1, Vector4(14, 8, 14, 8)))
	entry.add_child(input)
	var send := UiKit.button("Gửi", true)
	var submit := func() -> void:
		var text := input.text.strip_edges()
		if text.is_empty():
			return
		app.store.add_comment(str(chapter.get("id", "")), text)
		app.show_reader(slug, index)
	send.pressed.connect(submit)
	input.text_submitted.connect(func(_text: String) -> void: submit.call())
	entry.add_child(send)
	box.add_child(entry)
	return box


func _build_nav() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var prev: Dictionary = {}
	var next: Dictionary = {}
	for chapter_item in chapters:
		if int(chapter_item.get("index", 0)) == index - 1:
			prev = chapter_item
		if int(chapter_item.get("index", 0)) == index + 1:
			next = chapter_item

	if not prev.is_empty():
		var prev_button := UiKit.button("<  Chương %d" % int(prev.get("index", 0)))
		prev_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prev_button.clip_text = true
		var prev_index := int(prev.get("index", 1))
		prev_button.pressed.connect(func() -> void: app.show_reader(slug, prev_index))
		row.add_child(prev_button)

	if not next.is_empty():
		var next_button := UiKit.button("Chương %d  >" % int(next.get("index", 0)))
		next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next_button.clip_text = true
		var next_index := int(next.get("index", 1))
		next_button.pressed.connect(func() -> void: app.show_reader(slug, next_index))
		row.add_child(next_button)
	return row


func _build_watermark() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not app.store.can_read(chapter).get("ok", false):
		layer.visible = false
		return layer
	var token := "minhanh · %s" % str(chapter.get("id", ""))
	var spots := [Vector2(0.12, 0.22), Vector2(0.52, 0.14), Vector2(0.26, 0.48), Vector2(0.66, 0.4), Vector2(0.1, 0.72), Vector2(0.44, 0.78), Vector2(0.7, 0.66)]
	for spot in spots:
		var mark := UiKit.label(token, 10, Color.from_string(str(palette["ink"]), UiKit.INK))
		mark.modulate.a = 0.035
		mark.rotation_degrees = -18.0
		mark.anchor_left = spot.x
		mark.anchor_top = spot.y
		mark.anchor_right = spot.x
		mark.anchor_bottom = spot.y
		layer.add_child(mark)
	return layer


func _build_settings() -> void:
	settings_scrim = ColorRect.new()
	settings_scrim.color = Color(0.05, 0.04, 0.03, 0.45)
	settings_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_scrim.visible = settings_open
	settings_scrim.gui_input.connect(_on_scrim_input)
	add_child(settings_scrim)

	settings_panel = PanelContainer.new()
	settings_panel.anchor_left = 0.0
	settings_panel.anchor_right = 1.0
	settings_panel.anchor_top = 1.0
	settings_panel.anchor_bottom = 1.0
	settings_panel.offset_left = 12
	settings_panel.offset_right = -12
	settings_panel.offset_top = -320
	settings_panel.offset_bottom = 0
	var panel_style := UiKit.box(Color.from_string(str(palette["surface"]), UiKit.SURFACE), 22, Color.from_string(str(palette["line"]), UiKit.LINE), 1, Vector4(18, 16, 18, 18))
	panel_style.shadow_color = Color(0.06, 0.05, 0.04, 0.28)
	panel_style.shadow_size = 24
	panel_style.shadow_offset = Vector2(0, 10)
	settings_panel.add_theme_stylebox_override("panel", panel_style)
	settings_panel.visible = settings_open
	add_child(settings_panel)
	_rebuild_settings()


func _rebuild_settings() -> void:
	for child in settings_panel.get_children():
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	settings_panel.add_child(box)

	box.add_child(UiKit.label("TUỲ CHỈNH ĐỌC", 10, Color.from_string(str(palette["muted"]), UiKit.MUTED)))

	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 8)
	size_row.add_child(UiKit.label("Cỡ chữ", 13, Color.from_string(str(palette["ink"]), UiKit.INK)))
	var size_fill := Control.new()
	size_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_row.add_child(size_fill)
	var minus := UiKit.button("A-", false, 12)
	minus.custom_minimum_size = Vector2(40, 30)
	minus.pressed.connect(func() -> void: _change_size(-1))
	size_row.add_child(minus)
	size_row.add_child(UiKit.label(str(int(app.store.settings.get("size", 18))), 12, Color.from_string(str(palette["muted"]), UiKit.MUTED)))
	var plus := UiKit.button("A+", false, 12)
	plus.custom_minimum_size = Vector2(40, 30)
	plus.pressed.connect(func() -> void: _change_size(1))
	size_row.add_child(plus)
	box.add_child(size_row)

	var spacing_row := HBoxContainer.new()
	spacing_row.add_theme_constant_override("separation", 8)
	spacing_row.add_child(UiKit.label("Giãn dòng", 13, Color.from_string(str(palette["ink"]), UiKit.INK)))
	var spacing_fill := Control.new()
	spacing_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacing_row.add_child(spacing_fill)
	for option in [[1.6, "Gọn"], [1.9, "Vừa"], [2.2, "Rộng"]]:
		var value: float = option[0]
		var b := UiKit.button(str(option[1]), false, 11)
		b.custom_minimum_size = Vector2(52, 30)
		b.pressed.connect(func() -> void: _change_spacing(value))
		spacing_row.add_child(b)
	box.add_child(spacing_row)

	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 8)
	theme_row.add_child(UiKit.label("Nền", 13, Color.from_string(str(palette["ink"]), UiKit.INK)))
	var theme_fill := Control.new()
	theme_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_row.add_child(theme_fill)
	for key in ["light", "sepia", "dark", "night"]:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(34, 28)
		swatch.focus_mode = Control.FOCUS_NONE
		var bg_key: String = THEMES[key]["bg"]
		var style := UiKit.box(Color.from_string(bg_key, UiKit.PAPER), 7, Color.from_string(str(THEMES[key]["line"]), UiKit.LINE), 1, Vector4(0, 0, 0, 0))
		swatch.add_theme_stylebox_override("normal", style)
		swatch.add_theme_stylebox_override("hover", style)
		swatch.add_theme_stylebox_override("pressed", style)
		var mark_text := UiKit.label("Aa", 9, Color.from_string(str(THEMES[key]["ink"]), UiKit.INK))
		mark_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_child(mark_text)
		var key_copy: String = key
		swatch.pressed.connect(func() -> void: _change_theme(key_copy))
		theme_row.add_child(swatch)
	box.add_child(theme_row)

	box.add_child(UiKit.vline(1, Color.from_string(str(palette["line"]), UiKit.LINE)))
	var hint := UiKit.wrap("Tiến độ và tuỳ chỉnh được lưu cho tài khoản này. Nội dung có watermark phiên đọc để truy vết khi bị phát tán.", 10, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	box.add_child(hint)


func _toggle_settings() -> void:
	settings_open = not settings_open
	settings_panel.visible = settings_open
	settings_scrim.visible = settings_open


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		settings_open = false
		settings_panel.visible = false
		settings_scrim.visible = false


func _toggle_download() -> void:
	_toast(app.toggle_download_chapter(slug, index))


func _show_award(award: Dictionary) -> void:
	if toast_layer == null:
		return
	var parts: Array = ["+%d XP" % int(award.get("xp", 0))]
	var read := int(award.get("read", 0))
	if read > 0:
		parts.append("+%d READ" % read)
	var panel := UiKit.panel(UiKit.ACCENT_SOFT, 999, UiKit.ACCENT, 1, Vector4(16, 7, 16, 7))
	panel.add_child(UiKit.label("Đã nhận %s" % "  ·  ".join(PackedStringArray(parts)), 11, UiKit.ACCENT_LIGHT))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_top = 66
	panel.offset_bottom = 100
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_layer.add_child(panel)
	var tw := panel.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(panel.queue_free)


func _change_size(delta: int) -> void:
	var current := int(app.store.settings.get("size", 18))
	app.store.settings["size"] = clampi(current + delta, 14, 26)
	app.store.save_settings()
	_apply_typography()
	_rebuild_settings()


func _change_spacing(value: float) -> void:
	app.store.settings["spacing"] = value
	app.store.save_settings()
	_apply_typography()
	_rebuild_settings()


func _change_theme(key: String) -> void:
	app.store.settings["theme"] = key
	app.store.save_settings()
	app.show_reader(slug, index, true)


func _apply_typography() -> void:
	if prose == null:
		return
	var font_size := int(app.store.settings.get("size", 18))
	var spacing := float(app.store.settings.get("spacing", 1.9))
	prose.add_theme_font_size_override("normal_font_size", font_size)
	prose.add_theme_constant_override("line_separation", int(round((spacing - 1.0) * float(font_size) * 0.85)))


func _update_measure() -> void:
	if column == null:
		return
	var measure := clampf(size.x - 44.0, 280.0, 700.0)
	column.custom_minimum_size.x = measure
	if prose != null:
		prose.custom_minimum_size.x = measure


func _on_unlock() -> void:
	var error: String = app.store.unlock(chapter)
	if not error.is_empty():
		_toast(error)
		return
	app.refresh_wallet()
	app.show_reader(slug, index)


func _on_scroll() -> void:
	if scroll == null:
		return
	var bar := scroll.get_v_scroll_bar()
	var span := maxf(1.0, bar.max_value - bar.page)
	var ratio := clampf(bar.value / span, 0.0, 1.0)
	progress_fill.anchor_right = ratio
	if save_timer:
		save_timer.start()


func _restore_scroll() -> void:
	var saved: Dictionary = app.store.progress_of(str(story.get("id", "")))
	if saved.is_empty() or int(saved.get("chapter", 0)) != index:
		return
	var ratio := float(saved.get("ratio", 0.0))
	if ratio <= 0.0:
		return
	var bar := scroll.get_v_scroll_bar()
	bar.value = ratio * maxf(0.0, bar.max_value - bar.page)


func _restore_deferred() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_restore_scroll()
	_on_scroll()


func _flush_progress() -> void:
	if scroll == null:
		return
	var bar := scroll.get_v_scroll_bar()
	var span := maxf(1.0, bar.max_value - bar.page)
	app.store.save_progress(str(story.get("id", "")), index, clampf(bar.value / span, 0.0, 1.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and scroll != null:
		_flush_progress()


func _toast(text: String) -> void:
	var panel := UiKit.panel(UiKit.INK, 999, UiKit.INK, 0, Vector4(18, 10, 18, 10))
	var label := UiKit.label(text, 12, Color("#f8f2e8"))
	panel.add_child(label)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -60
	panel.offset_bottom = -24
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_layer.add_child(panel)
	var tw := panel.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(panel.queue_free)


func _build_translation_card() -> Control:
	var entries: Array = []
	for entry in app.store.translator_languages_for_story(str(story.get("id", ""))):
		if str(entry.get("code", "")) != "vi":
			entries.append(entry)
	if entries.is_empty():
		return null
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.add_child(UiKit.tracked("BẢN DỊCH CỘNG ĐỒNG", 7, UiKit.GOLD, 1))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("HẬU KIỂM", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	for entry in entries:
		var status := str(entry.get("status", ""))
		var fg := UiKit.OK if status == "Đã xuất bản" else UiKit.GOLD
		var bg := UiKit.OK_SOFT if status == "Đã xuất bản" else UiKit.WARN_BG
		chips.add_child(UiKit.badge("%s · %s" % [str(entry.get("name", "")), status], fg, bg))
	box.add_child(chips)
	var first := str(entries[0].get("code", "en"))
	var report := UiKit.button("Bôi đen & báo lỗi bản dịch", true, 10)
	report.custom_minimum_size = Vector2(0, 34)
	report.pressed.connect(func() -> void: _open_translation_report(first))
	box.add_child(report)
	box.add_child(UiKit.label("Báo lỗi hợp lệ được ghi nhận +1 điểm đóng góp cho độc giả.", 8, UiKit.MUTED))
	return card


func _open_translation_report(code: String) -> void:
	var lang_names := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}
	var lang_name := str(lang_names.get(code, code.to_upper()))
	var sheet: Dictionary = app.open_sheet("Báo lỗi bản dịch · %s" % lang_name, 640.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap("Bôi đen đúng câu sai trên bản dịch, bấm “Lấy câu đã chọn”, rồi mô tả lỗi. Khi dịch giả xác nhận hoặc nhiều độc giả đồng thuận, bản dịch được cập nhật.", 9, UiKit.MUTED))
	var translated := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var translated_box := VBoxContainer.new()
	translated_box.add_theme_constant_override("separation", 4)
	translated.add_child(translated_box)
	translated_box.add_child(UiKit.tracked("BẢN DỊCH · CHƯƠNG %d" % index, 6, UiKit.MUTED, 1))
	var text_scroll := ScrollContainer.new()
	text_scroll.custom_minimum_size = Vector2(0, 150)
	text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	text_scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	translated_box.add_child(text_scroll)
	var body_text := RichTextLabel.new()
	body_text.bbcode_enabled = false
	body_text.fit_content = true
	body_text.scroll_active = false
	body_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_text.selection_enabled = true
	body_text.context_menu_enabled = true
	body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_text.add_theme_font_override("normal_font", UiKit.serif_font())
	body_text.add_theme_font_size_override("normal_font_size", 11)
	body_text.add_theme_color_override("default_color", UiKit.INK_2)
	body_text.text = str(app.store.translator_demo.get("sample_target", ""))
	text_scroll.add_child(body_text)
	box.add_child(translated)
	box.add_child(UiKit.label("Câu cần sửa", 9, UiKit.MUTED))
	var quote_row := HBoxContainer.new()
	quote_row.add_theme_constant_override("separation", 6)
	var quote := LineEdit.new()
	quote.placeholder_text = "Chọn câu ở trên hoặc nhập tay"
	quote.custom_minimum_size = Vector2(0, 38)
	quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quote.add_theme_font_override("font", UiKit.ui_font())
	quote.add_theme_font_size_override("font_size", 10)
	quote.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	quote.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	quote_row.add_child(quote)
	var grab := UiKit.ghost_button("Lấy câu đã chọn", 9)
	grab.custom_minimum_size = Vector2(0, 38)
	grab.pressed.connect(func() -> void:
		var picked := body_text.get_selected_text().strip_edges()
		if picked.is_empty():
			app.toast("Bôi đen một câu trên bản dịch trước")
			return
		quote.text = picked.left(140)
	)
	quote_row.add_child(grab)
	box.add_child(quote_row)
	box.add_child(UiKit.label("Mô tả lỗi", 9, UiKit.MUTED))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 74)
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text = "Sai nghĩa, sai xưng hô, lỗi chính tả, không đúng glossary…"
	note.add_theme_font_override("font", UiKit.ui_font())
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	note.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	box.add_child(note)
	box.add_child(UiKit.label("Người báo lỗi đúng nhận +1 điểm đóng góp khi dịch giả xác nhận.", 8, UiKit.MUTED))
	var send := UiKit.button("Gửi báo lỗi", true, 11)
	send.custom_minimum_size = Vector2(0, 40)
	var story_id := str(story.get("id", ""))
	var chapter_index := index
	var lang_code := code
	send.pressed.connect(func() -> void:
		var picked := quote.text.strip_edges()
		if picked.is_empty():
			var sample := str(app.store.translator_demo.get("sample_target", "")).strip_edges()
			picked = sample.split(".")[0] + "."
		if note.text.strip_edges().length() < 5:
			app.toast("Mô tả lỗi ngắn giúp dịch giả sửa đúng")
			return
		var result: Dictionary = app.store.translator_report_error(story_id, chapter_index, lang_code, picked, note.text.strip_edges())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Chưa gửi được báo lỗi")))
			return
		app._close_sheets()
		_toast("Đã gửi báo lỗi · +1 điểm đóng góp khi lỗi được xác nhận")
	)
	footer.add_child(send)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)
