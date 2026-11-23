class_name ReaderView
extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")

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
var edition_code := "vi"
var settings_open := false
var palette: Dictionary
var detail_engine := StoryDetailEngine.new()

var scroll: ScrollContainer
var column: VBoxContainer
var prose: RichTextLabel
var progress_fill: ColorRect
var settings_panel: Control
var settings_scrim: ColorRect
var save_timer: Timer
var toast_layer: Control
var top_height := 58.0
var session_code := ""


func build(p_app: Control, p_slug: String, p_index: int, p_settings_open: bool = false, p_edition_code: String = "vi") -> void:
	app = p_app
	slug = p_slug
	index = p_index
	edition_code = p_edition_code
	settings_open = p_settings_open
	story = app.store.story_by_slug(slug)
	detail_engine.initialize(app.store, app.wallet_state, app.story_staking)
	chapter = app.store.get_chapter(str(story.get("id", "")), index)
	session_code = "%04X" % (randi() % 65536)
	if edition_code != "vi":
		var edition := detail_engine.edition_by_code(str(story.get("id", "")), edition_code)
		for translated_chapter in edition.get("chapters", []):
			if int(translated_chapter.get("index", 0)) == index:
				chapter = translated_chapter
				break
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
		app.store.mark_read(chapter)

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
	var editions: Array = detail_engine.editions_for_story(str(story.get("id", "")))
	var has_switcher := editions.size() > 1
	top_height = 92.0 if has_switcher else 58.0

	var bar := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PAPER
	sb.border_width_bottom = 1
	sb.border_color = UiKit.LINE
	bar.add_theme_stylebox_override("panel", sb)
	bar.anchor_right = 1.0
	bar.offset_bottom = top_height
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)

	var top_cover := ColorRect.new()
	top_cover.color = UiKit.PAPER
	top_cover.anchor_right = 1.0
	top_cover.offset_bottom = top_height + 1.0
	top_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_cover)

	var hair := ColorRect.new()
	hair.color = UiKit.LINE
	hair.anchor_right = 1.0
	hair.offset_top = top_height
	hair.offset_bottom = top_height + 1.0
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hair)

	var row := HBoxContainer.new()
	row.anchor_right = 1.0
	row.offset_bottom = 56.0
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 8)
	add_child(row)

	var back := UiKit.ghost_button("‹  Quay lại", 11)
	back.custom_minimum_size = Vector2(0, 36)
	back.add_theme_color_override("font_color", UiKit.INK_2)
	back.pressed.connect(func() -> void: app.show_story(slug, edition_code))
	row.add_child(back)

	var edition_name := "" if edition_code == "vi" else " · %s" % _language_name(edition_code)
	var title := UiKit.label("%s%s · Ch. %d" % [str(story.get("title", "")), edition_name, index], 10, UiKit.MUTED, true)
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

	if has_switcher:
		var strip := UiKit.hscroll(34)
		strip.anchor_right = 1.0
		strip.offset_top = 56.0
		strip.offset_bottom = 90.0
		add_child(strip)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 14)
		pad.add_theme_constant_override("margin_right", 14)
		strip.add_child(pad)
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 6)
		pad.add_child(chips)
		for edition in editions:
			var code_copy := str(edition.get("code", "vi"))
			var chip := UiKit.chip("%s · %s" % [str(edition.get("language_label", code_copy.to_upper())), str(edition.get("status_label", "Bản dịch"))], code_copy == edition_code, 9)
			chip.custom_minimum_size = Vector2(0, 28)
			chip.pressed.connect(func() -> void: _switch_edition(code_copy))
			chips.add_child(chip)

	var track := Control.new()
	track.anchor_right = 1.0
	track.offset_top = top_height - 3.0
	track.offset_bottom = top_height - 1.0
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
	scroll.offset_top = top_height + 2.0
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
	var edition_now := detail_engine.edition_by_code(str(story.get("id", "")), edition_code)
	var credit := str(story.get("author", ""))
	if edition_code != "vi":
		credit = "Dịch: %s · %s" % [str(edition_now.get("translator", "Cộng tác viên")), _language_name(edition_code)]
	var meta := UiKit.label("%s · %s chữ · khoảng %d phút đọc" % [credit, str(words), maxi(1, int(round(float(words) / 220.0)))], 11, Color.from_string(str(palette["muted"]), UiKit.MUTED))
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(meta)

	if StoryOriginEngine.is_web2_story(story):
		var reader_theme := {
			"bg": Color.from_string(str(palette["surface"]), UiKit.SURFACE),
			"surface": Color.from_string(str(palette["bg"]), UiKit.PAPER_2),
			"border": Color.from_string(str(palette["line"]), UiKit.LINE),
			"line": Color.from_string(str(palette["line"]), UiKit.LINE),
			"ink": Color.from_string(str(palette["ink"]), UiKit.INK),
			"ink2": Color.from_string(str(palette["muted"]), UiKit.INK_2),
			"muted": Color.from_string(str(palette["muted"]), UiKit.MUTED),
			"accent": Color.from_string(str(palette["ink"]), UiKit.ACCENT),
			"warn": Color.from_string(str(palette["muted"]), UiKit.WARN_INK)
		}
		var source_note := StoryOriginComponents.source_card(story, true, reader_theme)
		source_note.custom_minimum_size = Vector2(0, 0)
		col.add_child(source_note)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 22)
	col.add_child(gap)

	var readable: Dictionary = app.store.can_read(chapter)
	if readable.get("ok", false):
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
		var gap_after_nav := Control.new()
		gap_after_nav.custom_minimum_size = Vector2(0, 24)
		col.add_child(gap_after_nav)
		col.add_child(_build_actions())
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
	box.add_theme_constant_override("separation", 14)
	var price := detail_engine.effective_chapter_price(story, chapter)
	var card := UiKit.panel(UiKit.SURFACE, 17, UiKit.LINE, 1, Vector4(18, 16, 18, 16))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	card.add_child(content)
	content.add_child(UiKit.badge("Chương trả phí", UiKit.WARN_INK, UiKit.WARN_BG))
	content.add_child(UiKit.label("Mở khóa bằng INK", 20, UiKit.INK, true))
	content.add_child(UiKit.label("%s INK" % UiKit.token(price), 18, UiKit.ACCENT, true))
	var balance := UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 9, UiKit.MUTED)
	content.add_child(balance)
	var unlock := UiKit.button("Mở khóa ngay · %s INK" % UiKit.token(price), true, 10)
	unlock.custom_minimum_size = Vector2(0, 40)
	unlock.disabled = app.wallet_state.available_leaf < price
	unlock.pressed.connect(_on_unlock)
	content.add_child(unlock)
	if app.wallet_state.available_leaf < price:
		var shortage: float = price - app.wallet_state.available_leaf
		content.add_child(UiKit.label("Còn thiếu %s INK" % UiKit.token(shortage), 9, UiKit.WARN_INK))
		var deposit_button := UiKit.button("Nạp thêm INK", false, 9)
		deposit_button.pressed.connect(func() -> void: app.go_tab("wallet"))
		content.add_child(deposit_button)
	content.add_child(UiKit.label("Một lần mở khóa, đọc lại mãi mãi · không phát sinh INK thưởng.", 8, UiKit.MUTED))

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	if index > 1:
		var previous := UiKit.ghost_button("‹  Chương %d" % (index - 1), 9)
		previous.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		previous.pressed.connect(func() -> void: app.show_reader(slug, index - 1, false, edition_code))
		nav_row.add_child(previous)
	var toc := UiKit.ghost_button("Mục lục truyện", 9)
	toc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toc.pressed.connect(func() -> void: app.show_story(slug, edition_code))
	nav_row.add_child(toc)
	box.add_child(card)
	box.add_child(nav_row)
	return box

func _build_locked_legacy() -> Control:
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

	var note := UiKit.wrap("Một lần mở khoá, đọc lại mãi mãi. Ví của bạn: %s INK." % UiKit.token(app.wallet_state.available_leaf), 12, Color.from_string(str(palette["muted"]), UiKit.MUTED))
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

	var fine_text := "Tác giả nhận 90% chương gốc · nền tảng 10% · tiền được giữ 10 ngày để xử lý khiếu nại bản quyền."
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
		app.show_reader(slug, index, false, edition_code)
	send.pressed.connect(submit)
	input.text_submitted.connect(func(_text: String) -> void: submit.call())
	entry.add_child(send)
	box.add_child(entry)
	return box


func _build_nav() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var edition := detail_engine.edition_by_code(str(story.get("id", "")), edition_code)
	var chapters: Array = edition.get("chapters", [])
	var prev_index := 0
	var next_index := 0
	for item in chapters:
		var chapter_index := int(item.get("index", 0))
		if chapter_index == index - 1: prev_index = chapter_index
		if chapter_index == index + 1: next_index = chapter_index
	if prev_index > 0:
		var previous := UiKit.button("‹  Chương %d" % prev_index, false, 9)
		previous.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		previous.pressed.connect(func() -> void: app.show_reader(slug, prev_index, false, edition_code))
		row.add_child(previous)
	if next_index > 0:
		var next_chapter: Dictionary = chapters[next_index - 1] if next_index - 1 < chapters.size() else {}
		var next_label := "Chương %d  ›" % next_index
		if not next_chapter.is_empty() and detail_engine.chapter_access(story, next_chapter) == "locked":
			next_label = "Chương %d · khoá  ›" % next_index
		var next := UiKit.button(next_label, false, 9)
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next.pressed.connect(func() -> void: app.show_reader(slug, next_index, false, edition_code))
		row.add_child(next)
	elif not chapters.is_empty():
		var done := UiKit.label("Đã hết bản này", 9, Color.from_string(str(palette["muted"]), UiKit.MUTED))
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(done)
	return row

func _build_nav_legacy() -> Control:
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
		prev_button.pressed.connect(func() -> void: app.show_reader(slug, prev_index, false, edition_code))
		row.add_child(prev_button)

	if not next.is_empty():
		var next_button := UiKit.button("Chương %d  >" % int(next.get("index", 0)))
		next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next_button.clip_text = true
		var next_index := int(next.get("index", 1))
		next_button.pressed.connect(func() -> void: app.show_reader(slug, next_index, false, edition_code))
		row.add_child(next_button)
	return row


func _build_watermark() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not app.store.can_read(chapter).get("ok", false):
		layer.visible = false
		return layer
	var token := "%s · #%s · %s" % [str(app.current_user_id), session_code, str(chapter.get("id", ""))]
	var spots := [Vector2(0.08, 0.16), Vector2(0.48, 0.1), Vector2(0.2, 0.34), Vector2(0.62, 0.3), Vector2(0.06, 0.52), Vector2(0.44, 0.5), Vector2(0.66, 0.62), Vector2(0.14, 0.74), Vector2(0.52, 0.82), Vector2(0.3, 0.92)]
	for spot in spots:
		var mark := UiKit.label(token, 10, Color.from_string(str(palette["ink"]), UiKit.INK))
		mark.modulate.a = 0.045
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
	settings_panel.offset_top = -366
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
	theme_row.add_child(UiKit.label("Nền đọc", 13, Color.from_string(str(palette["ink"]), UiKit.INK)))
	var theme_fill := Control.new()
	theme_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_row.add_child(theme_fill)
	box.add_child(theme_row)
	var theme_chips := HFlowContainer.new()
	theme_chips.add_theme_constant_override("h_separation", 6)
	theme_chips.add_theme_constant_override("v_separation", 6)
	for entry in [["light", "Sáng kem"], ["sepia", "Giấy vàng"], ["dark", "Tối dịu"], ["night", "Đêm sâu"]]:
		var key_copy := str(entry[0])
		var chip := UiKit.chip(str(entry[1]), str(app.store.settings.get("theme", "sepia")) == key_copy, 9)
		chip.custom_minimum_size = Vector2(0, 28)
		chip.pressed.connect(func() -> void: _change_theme(key_copy))
		theme_chips.add_child(chip)
	box.add_child(theme_chips)

	box.add_child(UiKit.vline(1, Color.from_string(str(palette["line"]), UiKit.LINE)))
	var hint := UiKit.wrap("Mã phiên đọc #%s · nội dung có watermark tài khoản để truy vết khi bị phát tán. Chặn sao chép và menu chuột phải trên vùng chữ." % session_code, 10, Color.from_string(str(palette["muted"]), UiKit.MUTED))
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
	app.show_reader(slug, index, true, edition_code)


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
	var result: Dictionary = detail_engine.unlock_chapter(story, chapter)
	if not bool(result.get("ok", false)):
		_toast(str(result.get("message", "Không mở khóa được chương.")))
		return
	app.refresh_wallet()
	app.show_reader(slug, index, false, edition_code)

func _on_unlock_legacy() -> void:
	var error: String = app.store.unlock(chapter)
	if not error.is_empty():
		_toast(error)
		return
	app.refresh_wallet()
	app.show_reader(slug, index, false, edition_code)

func _language_name(code: String) -> String:
	return str({"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}.get(code, code.to_upper()))


func _switch_edition(code: String) -> void:
	if code == edition_code:
		return
	var edition := detail_engine.edition_by_code(str(story.get("id", "")), code)
	var chapters: Array = edition.get("chapters", [])
	var target := index
	if not chapters.is_empty():
		target = clampi(index, 1, int(chapters[chapters.size() - 1].get("index", chapters.size())))
	app.show_reader(slug, target, false, code)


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
	if edition_code == "vi":
		return null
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
	var report := UiKit.button("Bôi đen & báo lỗi bản dịch", true, 10)
	report.custom_minimum_size = Vector2(0, 34)
	report.pressed.connect(func() -> void: _open_translation_report(edition_code))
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
	translated_box.add_child(UiKit.tracked("BẢN DỊCH · CHƯƠNG %d · %s" % [index, str(chapter.get("title", ""))], 6, UiKit.MUTED, 1))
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
	var chapter_body: Array = chapter.get("body", [])
	var chapter_text := "\n\n".join(chapter_body) if not chapter_body.is_empty() else "Chương này chưa có nội dung bản dịch."
	body_text.text = chapter_text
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
			var sample := str(chapter_body[0]).strip_edges() if not chapter_body.is_empty() else ""
			if not sample.is_empty():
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


func _build_actions() -> Control:
	var story_id := str(story.get("id", ""))
	var edition := detail_engine.edition_by_code(story_id, edition_code)
	var is_translation := edition_code != "vi"
	var author := str(story.get("author", "Tác giả"))
	var translator := str(edition.get("translator", "Cộng tác viên"))
	var surface := Color.from_string(str(palette["surface"]), UiKit.SURFACE)
	var line := Color.from_string(str(palette["line"]), UiKit.LINE)
	var ink := Color.from_string(str(palette["ink"]), UiKit.INK)
	var muted := Color.from_string(str(palette["muted"]), UiKit.MUTED)

	var card := UiKit.panel(surface, 16, line, 1, Vector4(14, 13, 14, 13))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.add_child(UiKit.tracked("ỦNG HỘ & MINH BẠCH", 7, UiKit.GOLD, 1))
	var head_fill := Control.new()
	head_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_fill)
	head.add_child(UiKit.badge("VÍ INK", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	box.add_child(UiKit.label("Tip trực tiếp bằng INK", 15, ink, true))
	box.add_child(UiKit.wrap("INK chuyển thẳng vào số dư người nhận và ghi vào lịch sử ví; không phát sinh INK thưởng.", 9, muted))

	if is_translation:
		var tip_row := HBoxContainer.new()
		tip_row.add_theme_constant_override("separation", 7)
		var to_author := UiKit.button("Tip Tác giả · %s" % author, true, 9)
		to_author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		to_author.clip_text = true
		to_author.pressed.connect(func() -> void: _open_tip_sheet("author"))
		tip_row.add_child(to_author)
		var to_translator := UiKit.button("Tip Dịch giả · %s" % translator, false, 9)
		to_translator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		to_translator.clip_text = true
		to_translator.pressed.connect(func() -> void: _open_tip_sheet("translator"))
		tip_row.add_child(to_translator)
		box.add_child(tip_row)
		box.add_child(UiKit.label("Đang đọc %s · bản dịch của %s" % [_language_name(edition_code), translator], 8, muted))
	else:
		var to_author := UiKit.button("Tip Tác giả · %s" % author, true, 10)
		to_author.custom_minimum_size = Vector2(0, 38)
		to_author.pressed.connect(func() -> void: _open_tip_sheet("author"))
		box.add_child(to_author)

	box.add_child(UiKit.vline(1, line))
	var stake_head := HBoxContainer.new()
	stake_head.add_theme_constant_override("separation", 7)
	stake_head.add_child(UiKit.tracked("STAKE INK ĐẨY HẠNG", 7, UiKit.GOLD, 1))
	var stake_fill := Control.new()
	stake_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake_head.add_child(stake_fill)
	stake_head.add_child(UiKit.badge("Chỉ người đọc", UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(stake_head)
	box.add_child(UiKit.wrap("Stake giữ nguyên 100% gốc, tự hoàn khi đáo hạn 1–90 ngày. Tác giả và dịch giả phụ trách không thể tự stake.", 9, muted))

	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id, app.current_user_id)
	var active_leaf := detail_engine.active_stake_leaf(story_id)
	var stake := UiKit.button("Stake INK", true, 10)
	stake.custom_minimum_size = Vector2(0, 40)
	stake.disabled = not bool(eligibility.get("ok", false))
	if stake.disabled:
		stake.text = "Stake INK · đang khoá"
	else:
		stake.text = "Stake INK · đang stake %s INK" % UiKit.token(active_leaf) if active_leaf > 0.0 else "Stake INK"
		stake.pressed.connect(_open_stake_sheet)
	box.add_child(stake)
	if not bool(eligibility.get("ok", false)):
		box.add_child(UiKit.wrap(str(eligibility.get("message", "Tác giả và dịch giả phụ trách của truyện không thể tự stake.")), 9, UiKit.WARN_INK))
	elif active_leaf > 0.0:
		var due := _nearest_story_due(story_id)
		box.add_child(UiKit.label("Đang stake %s INK · tự hoàn 100%% %s" % [UiKit.token(active_leaf), app.story_staking.time_label(due)], 8, UiKit.OK))

	box.add_child(UiKit.vline(1, line))
	var reported: bool = app.store.is_reported(story_id)
	var report_text := "Đã gửi tố cáo · đang xem xét" if reported else "Tố cáo truyện · cọc 20 INK"
	var report := UiKit.ghost_button(report_text, 9) if reported else UiKit.button(report_text, false, 9)
	report.custom_minimum_size = Vector2(0, 38)
	report.pressed.connect(_open_report_sheet)
	box.add_child(report)
	box.add_child(UiKit.wrap("Tố cáo đúng: hoàn 20 INK và nhận 200 INK từ cọc 1.000 INK của tác phẩm vi phạm. Tố cáo sai: mất cọc 20 INK.", 8, muted))
	return card


func _open_tip_sheet(initial_role: String) -> void:
	var story_id := str(story.get("id", ""))
	var edition := detail_engine.edition_by_code(story_id, edition_code)
	var is_translation := edition_code != "vi"
	var author := str(story.get("author", "Tác giả"))
	var translator := str(edition.get("translator", "Cộng tác viên"))
	var state := {"role": "author"}
	if is_translation and initial_role == "translator":
		state["role"] = "translator"

	var sheet: Dictionary = app.open_sheet("Tip trực tiếp bằng INK", 600.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]

	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Tip chuyển thẳng INK vào số dư người nhận và ghi vào lịch sử ví; không phát sinh INK thưởng.", 9, UiKit.MUTED))

	var recipient := UiKit.label("", 13, UiKit.ACCENT, true)
	var recipient_meta := UiKit.label("", 8, UiKit.MUTED)
	var recipient_total := UiKit.label("", 8, UiKit.OK)
	var recipient_history := UiKit.wrap("", 8, UiKit.MUTED)
	var refresh_recipient := func() -> void:
		var role := str(state["role"])
		var name := translator if role == "translator" else author
		if str(state["role"]) == "translator":
			recipient.text = "Dịch giả · %s" % translator
			recipient_meta.text = "Nhận tip cho bản %s của chương %d" % [_language_name(edition_code), index]
		else:
			recipient.text = "Tác giả · %s" % author
			recipient_meta.text = "Nhận tip cho bản gốc của chương %d" % index
		var total: float = app.wallet_state.recipient_tip_total(role, name)
		recipient_total.text = "Bạn đã tip cho người này %s INK · chuyển thẳng vào số dư người nhận" % UiKit.token(total)
		var history: Array = app.wallet_state.recipient_tip_history(role, name, 2)
		if history.is_empty():
			recipient_history.text = "Chưa có lịch sử tip cho người nhận này."
		else:
			var lines: PackedStringArray = []
			for tip in history:
				var stamp := Time.get_datetime_dict_from_unix_time(int(tip.get("at", 0)))
				lines.append("%s INK · %s · %02d/%02d %02d:%02d" % [UiKit.token(float(tip.get("amount_leaf", 0.0))), str(tip.get("story_title", "")), int(stamp.get("day", 1)), int(stamp.get("month", 1)), int(stamp.get("hour", 0)), int(stamp.get("minute", 0))])
			recipient_history.text = "Gần đây: " + "  ·  ".join(lines)

	if is_translation:
		box.add_child(UiKit.label("Chọn người nhận", 8, UiKit.MUTED))
		var role_row := HBoxContainer.new()
		role_row.add_theme_constant_override("separation", 7)
		for entry in [["Tác giả", author, "author"], ["Dịch giả", translator, "translator"]]:
			var role_key := str(entry[2])
			var chip := UiKit.chip("%s · %s" % [str(entry[0]), str(entry[1])], str(state["role"]) == role_key, 9)
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip.clip_text = true
			chip.set_meta("role", role_key)
			chip.pressed.connect(func() -> void:
				state["role"] = role_key
				for other in role_row.get_children():
					if other is Button:
						UiKit.set_chip_state(other, str(other.get_meta("role", "")) == role_key)
				refresh_recipient.call()
			)
			role_row.add_child(chip)
		box.add_child(role_row)
	box.add_child(recipient)
	box.add_child(recipient_meta)
	box.add_child(recipient_total)
	box.add_child(recipient_history)

	box.add_child(UiKit.label("Số INK muốn tip", 8, UiKit.MUTED))
	var amount_input := _sheet_line_edit("25")
	box.add_child(amount_input)
	var preset_row := HFlowContainer.new()
	preset_row.add_theme_constant_override("h_separation", 6)
	preset_row.add_theme_constant_override("v_separation", 6)
	for preset in StoryDetailData.TIP_PRESETS_INK:
		var value := int(preset)
		var chip := UiKit.chip("%d INK" % value, false, 9)
		chip.pressed.connect(func() -> void: amount_input.text = str(value))
		preset_row.add_child(chip)
	box.add_child(preset_row)

	var balance := UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED)
	box.add_child(balance)

	var confirm := UiKit.button("Tip", true, 11)
	var refresh := func() -> void:
		var amount := snappedf(WalletTypes.parse_amount(amount_input.text), 0.01)
		var role := str(state["role"])
		var name := translator if role == "translator" else author
		var role_label := "Dịch giả" if role == "translator" else "Tác giả"
		confirm.text = "Tip %s INK cho %s · %s" % [UiKit.token(amount), role_label, name]
		confirm.disabled = amount <= 0.0 or amount > app.wallet_state.available_leaf
		confirm.tooltip_text = ""
		if amount <= 0.0:
			confirm.tooltip_text = "Nhập số INK lớn hơn 0."
		elif amount > app.wallet_state.available_leaf:
			confirm.tooltip_text = "Số dư INK không đủ; hãy nạp thêm INK."
	amount_input.text_changed.connect(func(_value: String) -> void: refresh.call())

	var deposit_button := UiKit.button("Nạp thêm INK", false, 9)
	deposit_button.pressed.connect(func() -> void:
		app._close_sheets()
		app.go_tab("wallet")
	)
	box.add_child(deposit_button)

	confirm.pressed.connect(func() -> void:
		var amount := snappedf(WalletTypes.parse_amount(amount_input.text), 0.01)
		var role := str(state["role"])
		var name := translator if role == "translator" else author
		var result: Dictionary = app.wallet_state.tip_content(story, role, name, amount)
		if not bool(result.get("ok", false)):
			_toast(str(result.get("message", "Chưa gửi được tip.")))
			return
		app._close_sheets()
		app.refresh_wallet()
		app.toast(str(result.get("message", "Đã gửi tip.")))
	)
	refresh_recipient.call()
	refresh.call()
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _open_stake_sheet() -> void:
	var story_id := str(story.get("id", ""))
	var sheet: Dictionary = app.open_sheet("Stake INK", 720.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chỉ dành cho người đọc. Stake là khoản giữ nguyên, hoàn 100% gốc khi đáo hạn; không lãi, không thưởng ảo.", 9, UiKit.MUTED))

	box.add_child(UiKit.label("Xem với vai trò", 8, UiKit.MUTED))
	var account_row := HBoxContainer.new()
	account_row.add_theme_constant_override("separation", 6)
	for account in app.DEMO_ACCOUNTS:
		var account_id := str(account[1])
		var chip := UiKit.chip(str(account[0]), app.current_user_id == account_id, 8)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.clip_text = true
		chip.pressed.connect(func() -> void:
			if app.set_current_user_context(account_id):
				app._close_sheets()
				_open_stake_sheet()
		)
		account_row.add_child(chip)
	box.add_child(account_row)

	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id, app.current_user_id)
	var eligible := bool(eligibility.get("ok", false))
	box.add_child(UiKit.badge("Đủ điều kiện · vai trò Độc giả" if eligible else "Không thể stake", UiKit.OK if eligible else UiKit.WARN_INK, UiKit.OK_SOFT if eligible else UiKit.WARN_BG))
	box.add_child(UiKit.wrap(str(eligibility.get("message", "")), 9, UiKit.MUTED))

	box.add_child(UiKit.label("Số INK stake", 8, UiKit.MUTED))
	var amount_input := _sheet_line_edit("100")
	amount_input.editable = eligible
	box.add_child(amount_input)
	var amount_presets := HFlowContainer.new()
	amount_presets.add_theme_constant_override("h_separation", 6)
	amount_presets.add_theme_constant_override("v_separation", 6)
	for preset in [50, 100, 250, 500]:
		var value := int(preset)
		var chip := UiKit.chip("%d INK" % value, false, 8)
		chip.pressed.connect(func() -> void: amount_input.text = str(value))
		amount_presets.add_child(chip)
	box.add_child(amount_presets)

	box.add_child(UiKit.label("Kỳ hạn · 1–90 ngày", 8, UiKit.MUTED))
	var days_input := _sheet_line_edit("7")
	days_input.editable = eligible
	box.add_child(days_input)
	var day_presets := HFlowContainer.new()
	day_presets.add_theme_constant_override("h_separation", 6)
	day_presets.add_theme_constant_override("v_separation", 6)
	for preset in [3, 7, 14, 30]:
		var days := int(preset)
		var chip := UiKit.chip("%d ngày · %.1fx" % [days, app.story_staking.duration_multiplier(days)], false, 8)
		chip.pressed.connect(func() -> void: days_input.text = str(days))
		day_presets.add_child(chip)
	box.add_child(day_presets)

	var quote := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var quote_box := VBoxContainer.new()
	quote_box.add_theme_constant_override("separation", 4)
	quote.add_child(quote_box)
	var amount_label := UiKit.label("", 8, UiKit.MUTED)
	var score_label := UiKit.label("", 9, UiKit.ACCENT, true)
	var rank_label := UiKit.label("", 8, UiKit.INK_2)
	var due_label := UiKit.label("", 8, UiKit.OK)
	for label in [amount_label, score_label, rank_label, due_label, UiKit.label("Tự động hoàn 100% INK gốc · không lãi, không thưởng ảo.", 8, UiKit.OK)]:
		quote_box.add_child(label)
	box.add_child(quote)
	box.add_child(UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED))

	for position in app.story_staking.my_active_positions():
		if str(position.get("story_id", "")) == story_id:
			box.add_child(UiKit.wrap("Đang khoá %s INK · kỳ hạn %d ngày · tự hoàn %s" % [UiKit.token(float(position.get("amount_leaf", 0.0))), int(position.get("duration_days", 1)), app.story_staking.time_label(int(position.get("unlock_at", 0)))], 8, UiKit.OK))

	var confirm := UiKit.button("Xác nhận stake", true, 11)
	confirm.disabled = not eligible
	var refresh := func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var raw_days := int(round(WalletTypes.parse_amount(days_input.text)))
		var days := clampi(raw_days, 1, 90)
		var valid: bool = amount > 0.0 and raw_days >= 1 and raw_days <= 90
		var multiplier: float = app.story_staking.duration_multiplier(days)
		var boost: float = app.story_staking.boost_score(amount, days)
		amount_label.text = "Khóa %s INK trong %d ngày" % [UiKit.token(maxf(amount, 0.0)), days]
		score_label.text = "Hệ số %.1fx · Boost Score +%.1f" % [multiplier, boost]
		rank_label.text = "Thứ hạng dự kiến: #%d" % app.story_staking.projected_rank(story_id, amount, days, "reader")
		var due: int = int(app.story_staking.simulated_now) + days * 86400
		due_label.text = "Tự động hoàn 100%% %s INK vào %s" % [UiKit.token(amount), app.story_staking.time_label(due)]
		confirm.disabled = not eligible or not valid or amount > app.wallet_state.available_leaf
	amount_input.text_changed.connect(func(_value: String) -> void: refresh.call())
	days_input.text_changed.connect(func(_value: String) -> void: refresh.call())
	refresh.call()

	var deposit_button := UiKit.button("Nạp thêm INK", false, 9)
	deposit_button.pressed.connect(func() -> void:
		app._close_sheets()
		app.go_tab("wallet")
	)
	box.add_child(deposit_button)

	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var result: Dictionary = app.story_staking.create_stake(story_id, amount, days, "reader", str(app.store.creator_author), app.current_user_id)
		if not bool(result.get("ok", false)):
			_toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.refresh_wallet()
		app.show_reader(slug, index, false, edition_code)
		app.toast("Đã stake %s INK · tự hoàn 100%% sau %d ngày." % [UiKit.token(amount), days])
	)
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _open_report_sheet() -> void:
	var story_id := str(story.get("id", ""))
	var deposit := StoryDetailData.REPORT_DEPOSIT_INK
	var sheet: Dictionary = app.open_sheet("Tố cáo truyện · cọc 20 INK", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))

	if app.store.is_reported(story_id):
		box.add_child(UiKit.badge("Đã gửi · đang xem xét", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Tố cáo trước đó đang được hội đồng xử lý; bạn không cần đặt cọc thêm.", 9, UiKit.MUTED))
		var close := UiKit.button("Đóng", true, 11)
		close.pressed.connect(func() -> void: app._close_sheets())
		footer.add_child(close)
		return

	var origin_panel := VBoxContainer.new()
	origin_panel.add_theme_constant_override("separation", 8)
	var translation_panel := VBoxContainer.new()
	translation_panel.add_theme_constant_override("separation", 8)
	translation_panel.visible = false
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 7)
	var origin_tab := UiKit.chip("Tố cáo Bản gốc", true, 9)
	origin_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var translation_tab := UiKit.chip("Tố cáo Bản dịch", false, 9)
	translation_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(origin_tab)
	tabs.add_child(translation_tab)
	box.add_child(tabs)
	box.add_child(origin_panel)
	box.add_child(translation_panel)
	origin_tab.pressed.connect(func() -> void:
		UiKit.set_chip_state(origin_tab, true)
		UiKit.set_chip_state(translation_tab, false)
		origin_panel.visible = true
		translation_panel.visible = false
	)
	translation_tab.pressed.connect(func() -> void:
		UiKit.set_chip_state(origin_tab, false)
		UiKit.set_chip_state(translation_tab, true)
		origin_panel.visible = false
		translation_panel.visible = true
	)

	origin_panel.add_child(StoryOriginComponents.source_card(story, true))
	origin_panel.add_child(UiKit.label("Nhóm lỗi bản gốc", 8, UiKit.MUTED))
	var state := {"reason": str(StoryOriginEngine.reasons_for_story(story)[0]), "scope": "story", "chapter": index}
	var picker := StoryOriginComponents.origin_reason_picker(StoryOriginEngine.origin_of_story(story), str(state["reason"]), func(code: String) -> void: state["reason"] = code)
	origin_panel.add_child(picker["root"])

	origin_panel.add_child(UiKit.label("Phạm vi tố cáo", 8, UiKit.MUTED))
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 7)
	var scope_chips: Array = []
	for scope_entry in [["story", "Cả bộ truyện"], ["chapter", "Chỉ một chương"]]:
		var scope_key := str(scope_entry[0])
		var scope_chip := UiKit.chip(str(scope_entry[1]), str(state["scope"]) == scope_key, 9)
		scope_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scope_chip.set_meta("scope", scope_key)
		scope_row.add_child(scope_chip)
		scope_chips.append(scope_chip)
	origin_panel.add_child(scope_row)

	var chapter_panel := VBoxContainer.new()
	chapter_panel.add_theme_constant_override("separation", 5)
	chapter_panel.visible = false
	chapter_panel.add_child(UiKit.label("Chương bị tố cáo", 8, UiKit.MUTED))
	var chapter_row := HFlowContainer.new()
	chapter_row.add_theme_constant_override("h_separation", 6)
	chapter_row.add_theme_constant_override("v_separation", 6)
	var chapter_chips: Array = []
	for chapter_item in app.store.chapters_of(story_id):
		var chapter_number := int(chapter_item.get("index", 0))
		if chapter_number <= 0:
			continue
		var chapter_chip := UiKit.chip("Ch. %d" % chapter_number, int(state["chapter"]) == chapter_number, 9)
		chapter_chip.set_meta("chapter", chapter_number)
		chapter_row.add_child(chapter_chip)
		chapter_chips.append(chapter_chip)
	chapter_panel.add_child(chapter_row)
	origin_panel.add_child(chapter_panel)

	origin_panel.add_child(UiKit.label("Số chương / vị trí vi phạm", 8, UiKit.MUTED))
	var chapters_input := _sheet_line_edit("Cả bộ truyện")
	origin_panel.add_child(chapters_input)

	var refresh_scope := func() -> void:
		var whole_story := str(state["scope"]) == "story"
		for scope_chip in scope_chips:
			UiKit.set_chip_state(scope_chip, str(scope_chip.get_meta("scope", "")) == str(state["scope"]))
		for chapter_chip in chapter_chips:
			UiKit.set_chip_state(chapter_chip, int(chapter_chip.get_meta("chapter", 0)) == int(state["chapter"]))
		chapter_panel.visible = not whole_story
		chapters_input.text = "Cả bộ truyện" if whole_story else "Chương %d" % int(state["chapter"])
	for scope_chip in scope_chips:
		var scope_chip_copy: Button = scope_chip
		scope_chip.pressed.connect(func() -> void:
			state["scope"] = str(scope_chip_copy.get_meta("scope", "story"))
			refresh_scope.call()
		)
	for chapter_chip in chapter_chips:
		var chapter_chip_copy: Button = chapter_chip
		chapter_chip.pressed.connect(func() -> void:
			state["chapter"] = int(chapter_chip_copy.get_meta("chapter", 1))
			refresh_scope.call()
		)
	refresh_scope.call()
	origin_panel.add_child(UiKit.label("Bằng chứng", 8, UiKit.MUTED))
	var evidence := TextEdit.new()
	evidence.custom_minimum_size = Vector2(0, 96)
	evidence.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	evidence.placeholder_text = "Dán link nguồn, mô tả đoạn trùng lặp, thời điểm đăng…"
	evidence.add_theme_font_override("font", UiKit.ui_font())
	evidence.add_theme_font_size_override("font_size", 10)
	evidence.add_theme_color_override("font_color", UiKit.INK)
	evidence.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	evidence.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	evidence.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(10, 8, 10, 8)))
	origin_panel.add_child(evidence)
	var evidence_min := 30 if StoryOriginEngine.is_web2_story(story) else 12
	origin_panel.add_child(UiKit.label("Cần ít nhất %d ký tự mô tả hoặc link bằng chứng." % evidence_min, 8, UiKit.MUTED))

	var deposit_panel := UiKit.panel(UiKit.WARN_BG, 11, UiKit.WARN_LINE, 1, Vector4(10, 9, 10, 9))
	var deposit_box := VBoxContainer.new()
	deposit_box.add_theme_constant_override("separation", 4)
	deposit_panel.add_child(deposit_box)
	deposit_box.add_child(UiKit.label("Cọc %s INK" % UiKit.token(deposit), 12, UiKit.ACCENT, true))
	deposit_box.add_child(UiKit.wrap("Tố cáo đúng: hoàn 20 INK và chia 20% (200 INK) từ cọc 1.000 INK của tác phẩm vi phạm. Tố cáo sai: mất cọc 20 INK.", 8, UiKit.INK_2))
	deposit_box.add_child(UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED))
	origin_panel.add_child(deposit_panel)

	var confirm := UiKit.button("Gửi tố cáo · cọc %s INK" % UiKit.token(deposit), true, 11)
	confirm.disabled = app.wallet_state.available_leaf < deposit
	var refresh := func() -> void:
		confirm.disabled = app.wallet_state.available_leaf < deposit or evidence.text.strip_edges().length() < 12
	evidence.text_changed.connect(refresh)
	refresh.call()

	if app.wallet_state.available_leaf < deposit:
		var deposit_button := UiKit.button("Nạp thêm INK", false, 9)
		deposit_button.pressed.connect(func() -> void:
			app._close_sheets()
			app.go_tab("wallet")
		)
		origin_panel.add_child(deposit_button)

	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.submit_report(story, str(state["reason"]), evidence.text, chapters_input.text, str(state["scope"]), str(app.current_user_label()))
		if not bool(result.get("ok", false)):
			_toast(str(result.get("message", "Chưa gửi được tố cáo.")))
			return
		app._close_sheets()
		app.refresh_wallet()
		app.show_reader(slug, index, false, edition_code)
		app.toast(str(result.get("message", "Đã gửi tố cáo.")))
	)
	origin_panel.add_child(confirm)
	_build_reader_translation_report_tab(translation_panel)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _active_translation_contracts_reader() -> Array:
	var out: Array = []
	var story_id := str(story.get("id", ""))
	for contract in app.store.translator_contracts():
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(contract.get("story_id", "")) != story_id:
			continue
		out.append(contract)
	return out


func _build_reader_translation_report_tab(panel: VBoxContainer) -> void:
	var contracts := _active_translation_contracts_reader()
	panel.add_child(UiKit.wrap("Luồng bản dịch độc lập với bản gốc: bản dịch dịch máy / sơ sài / lệch nghĩa không hoàn tiền mở chương; kết quả gửi về tác giả để giữ lại kèm cảnh cáo hoặc chấm dứt hợp đồng.", 9, UiKit.INK_2))
	if contracts.is_empty():
		panel.add_child(UiKit.wrap("Tác phẩm chưa có hợp đồng dịch đang hiệu lực để báo lỗi chất lượng. Các bản dịch đang chờ duyệt chưa nhận báo cáo chất lượng.", 9, UiKit.MUTED))
		return
	var language_pick := OptionButton.new()
	language_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for contract in contracts:
		language_pick.add_item("%s · %s" % [str(contract.get("language_name", contract.get("language", ""))), str(contract.get("translator", "Dịch giả"))])
	panel.add_child(language_pick)
	var chapter_pick := SpinBox.new()
	chapter_pick.min_value = 1
	chapter_pick.max_value = maxi(1, app.store.chapters_of(str(story.get("id", ""))).size())
	chapter_pick.step = 1
	chapter_pick.value = index
	chapter_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(chapter_pick)
	panel.add_child(UiKit.label("Lý do: dịch máy / sơ sài / lệch nghĩa / sai xưng hô", 8, UiKit.MUTED))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 88)
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text = "Nêu câu gốc, câu dịch và vì sao chưa đạt…"
	note.add_theme_font_override("font", UiKit.ui_font())
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	panel.add_child(note)
	panel.add_child(UiKit.label("Tối thiểu 12 ký tự. Tiền mở chương các chương trước được giữ nguyên.", 8, UiKit.MUTED))
	var send := UiKit.button("Gửi tố cáo bản dịch tới tác giả", true, 10)
	panel.add_child(send)
	send.pressed.connect(func() -> void:
		var picked := language_pick.selected
		if picked < 0 or picked >= contracts.size():
			return
		var contract: Dictionary = contracts[picked]
		var result: Dictionary = RecruitmentFlow.report_translation_quality(
			app.store, str(contract.get("story_id", "")), str(contract.get("language", "")),
			int(chapter_pick.value), note.text, str(app.current_user_label())
		)
		app.toast(str(result.get("message", "Không thể gửi tố cáo bản dịch.")))
		if bool(result.get("ok", false)):
			app._close_sheets()
	)


func _sheet_line_edit(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 36)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 10)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_uneditable_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(10, 7, 10, 7)))
	input.add_theme_stylebox_override("read_only", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	return input


func _nearest_story_due(story_id: String) -> int:
	var nearest := 0
	for position in app.story_staking.my_active_positions():
		if str(position.get("story_id", "")) != story_id:
			continue
		var due := int(position.get("unlock_at", 0))
		if nearest == 0 or due < nearest:
			nearest = due
	return nearest
