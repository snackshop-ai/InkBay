class_name StoryView
extends Control

var app: Control
var slug: String


func build(p_app: Control, p_slug: String) -> void:
	app = p_app
	slug = p_slug
	var story: Dictionary = app.store.story_by_slug(slug)
	if story.is_empty():
		add_child(UiKit.label("Không tìm thấy truyện.", 15, UiKit.MUTED))
		return

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	var back := UiKit.ghost_button("‹  Quay lại", 11)
	back.custom_minimum_size = Vector2(0, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.back_to_tab())
	col.add_child(back)

	col.add_child(_build_header(story))
	col.add_child(_build_actions(story))
	col.add_child(_build_pass(story))
	col.add_child(_build_translations(story))
	col.add_child(_build_chapters(story))
	col.add_child(_build_report(story))


func _build_header(story: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)

	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(104, 142)
	cover.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cover.setup(story, 28, 10, true)
	top.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 7)
	top.add_child(info)

	var badges := HFlowContainer.new()
	badges.add_theme_constant_override("h_separation", 6)
	badges.add_theme_constant_override("v_separation", 6)
	badges.add_child(UiKit.badge(str(story.get("genre", "")), UiKit.ACCENT_LIGHT, UiKit.ACCENT_SOFT))
	badges.add_child(UiKit.badge(str(story.get("status", "")), UiKit.OK, UiKit.OK_SOFT))
	if not app.store.earn_campaign(story).is_empty():
		badges.add_child(UiKit.badge("READ-TO-EARN", UiKit.GOLD, UiKit.WARN_BG))
	info.add_child(badges)

	var title := UiKit.label(str(story.get("title", "")), 22, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)

	var author := HBoxContainer.new()
	author.add_theme_constant_override("separation", 8)
	var profile: Dictionary = app.store.author_profile(str(story.get("author", "")))
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(26, 26)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UiKit.box(Color.from_string(str(profile.get("color", "#4b5d50")), UiKit.LINE_STRONG), 13, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
	var initial := UiKit.label(str(story.get("author", "?")).substr(0, 1), 11, Color("#f5efe4"))
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(initial)
	author.add_child(dot)
	author.add_child(UiKit.label(str(story.get("author", "")), 12, UiKit.INK))
	if bool(profile.get("verified", false)):
		author.add_child(MobileUi.verified_badge("XÁC THỰC", 6))
	author.add_child(UiKit.label("%s lượt đọc" % _compact(int(story.get("reads", 0))), 10, UiKit.MUTED))
	info.add_child(author)

	var chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 18)
	for pair in [[str(chapters.size()), "chương"], [_compact(int(story.get("reads", 0))), "lượt đọc"], ["%.1f ★" % float(story.get("rating", 0.0)), "đánh giá"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 14, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 9, UiKit.MUTED))
		stats.add_child(item)
	info.add_child(stats)

	var owned: Dictionary = app.store.pass_for(str(story.get("id", "")))
	if not owned.is_empty():
		var owned_row := HBoxContainer.new()
		owned_row.add_theme_constant_override("separation", 6)
		owned_row.add_child(UiKit.dot(UiKit.OK, 7))
		owned_row.add_child(UiKit.label("Đang sở hữu %s %s" % [str(owned.get("name", "Pass")), str(owned.get("serial", ""))], 10, UiKit.OK))
		info.add_child(owned_row)

	var synopsis := UiKit.wrap(str(story.get("synopsis", "")), 11, UiKit.INK_2)
	box.add_child(synopsis)

	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_theme_constant_override("v_separation", 6)
	for tag in story.get("tags", []):
		tags.add_child(UiKit.badge("#" + str(tag), UiKit.MUTED, UiKit.PAPER_2))
	box.add_child(tags)
	return box


func _build_actions(story: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var progress: Dictionary = app.store.progress_of(str(story.get("id", "")))
	var start_index := 1
	var start_text := "Đọc từ chương 1"
	if not progress.is_empty():
		start_index = int(progress.get("chapter", 1))
		start_text = "Đọc tiếp chương %d" % start_index
	var read_button := UiKit.button(start_text, true, 13)
	read_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	read_button.pressed.connect(func() -> void: app.show_reader(slug, start_index))
	row.add_child(read_button)

	var story_id := str(story.get("id", ""))
	var saved_now: bool = app.store.is_saved(story_id)
	var save_button := UiKit.button("Đã lưu" if saved_now else "Lưu truyện", false, 12)
	save_button.custom_minimum_size = Vector2(92, 0)
	save_button.pressed.connect(func() -> void:
		var now_saved: bool = app.store.toggle_save(story_id)
		app.toast("Đã lưu truyện vào tủ sách" if now_saved else "Đã bỏ lưu truyện")
		app.show_story(slug)
	)
	row.add_child(save_button)
	box.add_child(row)

	var campaign: Dictionary = app.store.earn_campaign(story)
	if not campaign.is_empty():
		var earn := PanelContainer.new()
		earn.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(12, 8, 12, 8)))
		var earn_row := HBoxContainer.new()
		earn_row.add_theme_constant_override("separation", 8)
		earn_row.add_child(UiKit.label("◈", 13, UiKit.GOLD))
		earn_row.add_child(UiKit.label("Đọc nhận %d READ mỗi chương" % app.store.earn_rate(story), 10, UiKit.WARN_INK))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		earn_row.add_child(fill)
		earn_row.add_child(UiKit.label("hôm nay %d/%d" % [app.store.earned_today(story_id), app.store.earn_cap(story)], 9, UiKit.MUTED))
		earn.add_child(earn_row)
		box.add_child(earn)
	return box


func _build_pass(story: Dictionary) -> Control:
	var story_id := str(story.get("id", ""))
	var owned: Dictionary = app.store.pass_for(story_id)
	if not owned.is_empty():
		var owned_card := UiKit.panel(UiKit.OK_SOFT, 14, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.5), 1, Vector4(14, 12, 14, 12))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		owned_card.add_child(row)
		var owned_col := VBoxContainer.new()
		owned_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owned_col.add_theme_constant_override("separation", 2)
		owned_col.add_child(UiKit.label("%s %s" % [str(owned.get("name", "Story Pass")), str(owned.get("serial", ""))], 13, UiKit.INK, true))
		owned_col.add_child(UiKit.label("Đang hoạt động · " + str(owned.get("expires", "")), 10, UiKit.OK))
		row.add_child(owned_col)
		var open := UiKit.button("Bộ sưu tập", false, 11)
		open.pressed.connect(func() -> void:
			app.library_segment = "passes"
			app.go_tab("library")
		)
		row.add_child(open)
		return owned_card

	var price := float(story.get("pass_price", 0.0))
	if price <= 0.0:
		return UiKit.label("", 1, UiKit.MUTED)

	var card := UiKit.panel(UiKit.SURFACE, 14, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.55), 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Story Pass", 14, UiKit.INK, true))
	head.add_child(UiKit.badge("%.1f USDC" % price, UiKit.GOLD, UiKit.WARN_BG))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	col.add_child(head)
	col.add_child(UiKit.label("Đọc sớm chương mới, mở toàn bộ chương trả phí và huy hiệu độc giả.", 10, UiKit.MUTED))
	var buy := UiKit.button("Mua Story Pass", true, 12)
	buy.pressed.connect(func() -> void:
		var error: String = app.buy_pass_for(slug)
		if error.is_empty():
			app.refresh_wallet()
			app.toast("Đã mua Story Pass")
			app.show_story(slug)
		else:
			app.toast(error)
	)
	col.add_child(buy)
	return card


func _build_chapters(story: Dictionary) -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)

	var head := MarginContainer.new()
	head.add_theme_constant_override("margin_left", 18)
	head.add_theme_constant_override("margin_right", 18)
	head.add_theme_constant_override("margin_top", 14)
	head.add_theme_constant_override("margin_bottom", 14)
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	head_row.add_child(UiKit.label("Mục lục", 15, UiKit.INK))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(fill)
	var free_count := 0
	var all_chapters: Array = app.store.chapters_of(str(story.get("id", "")))
	for chapter in all_chapters:
		if int(chapter.get("price", 0)) == 0:
			free_count += 1
	head_row.add_child(UiKit.label("%d chương · %d miễn phí" % [all_chapters.size(), free_count], 10, UiKit.MUTED))
	head.add_child(head_row)
	box.add_child(head)
	box.add_child(UiKit.vline(1, UiKit.LINE))

	for chapter in all_chapters:
		box.add_child(_chapter_row(chapter))
	return panel


func _chapter_row(chapter: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(18, 11, 18, 11)))
	row.mouse_entered.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, 0, Color(0, 0, 0, 0), 0, Vector4(18, 11, 18, 11))))
	row.mouse_exited.connect(func() -> void: row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(18, 11, 18, 11))))

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)

	var number := UiKit.label("%02d" % int(chapter.get("index", 0)), 12, UiKit.MUTED, true)
	number.custom_minimum_size = Vector2(28, 0)
	line.add_child(number)

	var title := UiKit.label(str(chapter.get("title", "")), 13, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	if app.store.is_downloaded(str(chapter.get("id", ""))):
		line.add_child(UiKit.label("⤓", 12, UiKit.OK))

	var price := int(chapter.get("price", 0))
	if price == 0:
		line.add_child(UiKit.badge("Miễn phí", UiKit.OK, UiKit.OK_SOFT))
	elif app.store.is_unlocked(str(chapter.get("id", ""))):
		line.add_child(UiKit.badge("Đã mở", UiKit.OK, UiKit.OK_SOFT))
	else:
		line.add_child(UiKit.badge(UiKit.money(price), UiKit.WARN_INK, UiKit.WARN_BG))

	var index := int(chapter.get("index", 1))
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.show_reader(slug, index)
	)
	return row


func _build_report(story: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	if app.store.is_reported(str(story.get("id", ""))):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.dot(UiKit.WARN_INK, 7))
		row.add_child(UiKit.label("Bạn đã báo cáo truyện này · đang được xem xét", 10, UiKit.WARN_INK))
		box.add_child(row)
	var report := UiKit.ghost_button("Báo cáo vi phạm bản quyền / nội dung", 10)
	report.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	report.pressed.connect(func() -> void: _open_report(story))
	box.add_child(report)
	box.add_child(UiKit.label("Nội dung có watermark phiên đọc. Báo cáo được ưu tiên xử lý trong 24 giờ.", 9, UiKit.MUTED))
	return box


func _build_translations(story: Dictionary) -> Control:
	var story_id := str(story.get("id", ""))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Bản dịch cộng đồng", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("CHO PHÉP DỊCH", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	var langs: Array = app.store.translator_languages_for_story(story_id)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for entry in langs:
		var status := str(entry.get("status", ""))
		var fg := UiKit.OK
		var bg := UiKit.OK_SOFT
		if status in ["Đang thẩm định", "Chờ tác giả duyệt"]:
			fg = UiKit.GOLD
			bg = UiKit.WARN_BG
		elif status == "Đã từ chối":
			fg = UiKit.MUTED
			bg = UiKit.PAPER_DEEP
		flow.add_child(UiKit.badge("%s · %s" % [str(entry.get("name", entry.get("code", ""))), status], fg, bg))
	box.add_child(flow)

	var open_codes: Array = []
	var busy_names: Array = []
	for code in ["en", "ja", "ko", "es", "fr", "zh"]:
		var found := ""
		for entry in langs:
			if str(entry.get("code", "")) == code:
				found = str(entry.get("status", ""))
		if found.is_empty() or found == "Đã từ chối":
			open_codes.append(code)
		elif found in ["Đang thẩm định", "Chờ tác giả duyệt"]:
			busy_names.append(str({"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}.get(code, code)))
	if not busy_names.is_empty():
		box.add_child(UiKit.label("Đang có ứng viên: %s" % ", ".join(busy_names), 8, UiKit.MUTED))
	if not open_codes.is_empty():
		var open_names: Array = []
		for code in open_codes:
			open_names.append(str({"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}.get(str(code), str(code).to_upper())))
		box.add_child(UiKit.label("Chưa có người phụ trách: %s" % ", ".join(open_names), 8, UiKit.MUTED))
	if open_codes.is_empty():
		box.add_child(UiKit.label("Mọi ngôn ngữ đều đã có ứng viên hoặc bản dịch chính thức.", 8, UiKit.MUTED))
	else:
		var apply := UiKit.button("Ứng tuyển làm Dịch giả", true, 11)
		apply.custom_minimum_size = Vector2(0, 36)
		apply.pressed.connect(open_application_flow)
		box.add_child(apply)
	box.add_child(UiKit.wrap("Bản dịch thử 500–800 từ · hội đồng bản ngữ chấm ẩn danh 3 tiêu chí · tác giả phê duyệt cuối cùng.", 8, UiKit.MUTED))
	return box


func open_application_flow() -> void:
	var story_data: Dictionary = app.store.story_by_slug(slug)
	if story_data.is_empty():
		return
	var langs: Array = app.store.translator_languages_for_story(str(story_data.get("id", "")))
	var codes: Array = []
	for code in ["en", "ja", "ko", "es", "fr", "zh"]:
		var found := ""
		for entry in langs:
			if str(entry.get("code", "")) == code:
				found = str(entry.get("status", ""))
		if found.is_empty() or found == "Đã từ chối":
			codes.append(code)
	if codes.is_empty():
		app.toast("Mọi ngôn ngữ đã có ứng viên hoặc bản dịch chính thức")
		return
	_open_apply(story_data, codes)


func _open_apply(story: Dictionary, codes: Array) -> void:
	var sheet: Dictionary = app.open_sheet("Ứng tuyển Dịch giả", 660.0)
	var form := {
		"code": str(codes[0]),
		"experience": "1–3 năm",
		"pace": "2 chương/tuần",
		"draft": "",
		"paste_flag": false,
		"started": Time.get_ticks_msec()
	}
	_apply_step_profile(sheet, story, codes, form)


func _apply_step_profile(sheet: Dictionary, story: Dictionary, codes: Array, form: Dictionary) -> void:
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	_clear(box)
	_clear(footer)
	box.add_child(UiKit.tracked("BƯỚC 1 / 2 · HỒ SƠ DỊCH GIẢ", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.label(str(story.get("title", "")), 16, UiKit.INK, true))
	box.add_child(UiKit.wrap("Khai báo cặp ngôn ngữ, kinh nghiệm và cam kết tiến độ. Hồ sơ đầy đủ mở bước bản dịch thử.", 9, UiKit.MUTED))
	var options: Array = []
	var lang_names := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}
	for code in codes:
		options.append([str(code), str(lang_names.get(str(code), str(code)))])
	box.add_child(_apply_choice("Ngôn ngữ đích", options, str(form["code"]), func(value: String) -> void: form["code"] = value))
	box.add_child(_apply_choice("Kinh nghiệm dịch", [["Dưới 1 năm", "Dưới 1 năm"], ["1–3 năm", "1–3 năm"], ["3 năm trở lên", "3 năm trở lên"]], str(form["experience"]), func(value: String) -> void: form["experience"] = value))
	box.add_child(_apply_choice("Cam kết tiến độ", [["1 chương/tuần", "1 chương/tuần"], ["2 chương/tuần", "2 chương/tuần"], ["3+ chương/tuần", "3+ chương/tuần"]], str(form["pace"]), func(value: String) -> void: form["pace"] = value))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked("CẤP BẬC TỰ ĐỘNG", 7, UiKit.GOLD, 1))
	box.add_child(UiKit.wrap("Cộng tác viên: nộp hồ sơ và bản dịch thử. Dịch giả Chính thức: 1 truyện được duyệt và 10 chương đạt đánh giá tốt. Trưởng nhóm: 3 truyện chất lượng cao, uy tín top ngôn ngữ.", 9, UiKit.INK_2))
	var next := UiKit.button("Tiếp tục → Bản dịch thử", true, 11)
	next.custom_minimum_size = Vector2(0, 40)
	next.pressed.connect(func() -> void: _apply_step_sample(sheet, story, form))
	footer.add_child(next)
	var cancel := UiKit.ghost_button("Huỷ", 10)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _apply_step_sample(sheet: Dictionary, story: Dictionary, form: Dictionary) -> void:
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	_clear(box)
	_clear(footer)
	box.add_child(UiKit.tracked("BƯỚC 2 / 2 · BẢN DỊCH THỬ CHƯƠNG 1", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap("Dịch 500–800 từ đầu tiên sang %s. Bảng Story Glossary bên dưới là bắt buộc." % str({"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}.get(str(form["code"]), str(form["code"]))), 9, UiKit.MUTED))
	var glossary: Array = app.store.translator_demo.get("glossary", [])
	var glossary_strip := MobileUi.strip(30, 5)
	var glossary_row: HBoxContainer = glossary_strip["box"]
	for entry in glossary:
		var chip := UiKit.chip("%s → %s" % [str(entry.get("source", "")), str(entry.get("target", ""))], false, 8)
		chip.custom_minimum_size = Vector2(0, 26)
		chip.tooltip_text = str(entry.get("note", ""))
		var term := str(entry.get("target", ""))
		chip.pressed.connect(func() -> void: _apply_insert(term))
		glossary_row.add_child(chip)
	box.add_child(glossary_strip["scroll"])

	var source_panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var source_box := VBoxContainer.new()
	source_box.add_theme_constant_override("separation", 4)
	source_panel.add_child(source_box)
	source_box.add_child(UiKit.tracked("BẢN GỐC · KHÓA CHỈNH SỬA", 6, UiKit.MUTED, 1))
	var source_scroll := ScrollContainer.new()
	source_scroll.custom_minimum_size = Vector2(0, 110)
	source_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	source_scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	source_box.add_child(source_scroll)
	var source_text := RichTextLabel.new()
	source_text.bbcode_enabled = false
	source_text.fit_content = true
	source_text.scroll_active = false
	source_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source_text.add_theme_font_override("normal_font", UiKit.serif_font())
	source_text.add_theme_font_size_override("normal_font_size", 10)
	source_text.add_theme_color_override("default_color", UiKit.INK_2)
	source_text.text = str(app.store.translator_demo.get("sample_source", ""))
	source_scroll.add_child(source_text)
	box.add_child(source_panel)

	var translation_label := UiKit.label("BẢN DỊCH CỦA BẠN", 8, UiKit.MUTED)
	box.add_child(translation_label)
	var draft := TextEdit.new()
	draft.custom_minimum_size = Vector2(0, 150)
	draft.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	draft.placeholder_text = "Bắt đầu dịch tại đây. Không dán toàn bộ văn bản."
	draft.add_theme_font_override("font", UiKit.serif_font())
	draft.add_theme_font_size_override("font_size", 11)
	draft.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7)))
	draft.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(9, 7, 9, 7)))
	box.add_child(draft)

	var reading := HBoxContainer.new()
	reading.add_theme_constant_override("separation", 8)
	var word_label := UiKit.label("0 từ · mục tiêu 500–800", 8, UiKit.MUTED)
	word_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reading.add_child(word_label)
	var flag_label := UiKit.label("Chưa ghi nhận dán", 8, UiKit.MUTED)
	reading.add_child(flag_label)
	box.add_child(reading)

	form["last_len"] = 0
	form["last_ms"] = 0
	draft.text_changed.connect(func() -> void:
		var length := draft.text.length()
		var now := Time.get_ticks_msec()
		var delta := length - int(form.get("last_len", 0))
		if delta > 120 and now - int(form.get("last_ms", 0)) < 900:
			form["paste_flag"] = true
		form["last_len"] = length
		form["last_ms"] = now
		var words: int = app.store.translator_word_count(draft.text)
		word_label.text = "%d từ · mục tiêu 500–800" % words
		word_label.add_theme_color_override("font_color", UiKit.OK if words >= 500 and words <= 800 else UiKit.MUTED)
		if bool(form.get("paste_flag", false)):
			flag_label.text = "⚠ Đã ghi nhận dán nhanh"
			flag_label.add_theme_color_override("font_color", UiKit.WARN_INK)
	)

	var demo := UiKit.ghost_button("Điền bản mẫu demo", 9)
	demo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	demo.pressed.connect(func() -> void:
		draft.text = str(app.store.translator_demo.get("sample_target", ""))
		form["paste_flag"] = true
		flag_label.text = "⚠ Đã ghi nhận dán nhanh"
		flag_label.add_theme_color_override("font_color", UiKit.WARN_INK)
		app.toast("Đã điền bản mẫu · hệ thống gắn cờ thao tác dán nhanh")
	)
	box.add_child(demo)
	box.add_child(UiKit.wrap("Bản demo nhận từ 60 từ để thử nhanh. Hệ thống ghi nhận tốc độ nhập và tỷ lệ khớp mẫu dịch máy; dán cả khối trong vài giây sẽ bị gắn cờ.", 8, UiKit.MUTED))

	var submit := UiKit.button("Gửi hồ sơ & bản dịch thử", true, 11)
	submit.custom_minimum_size = Vector2(0, 40)
	box.add_child(UiKit.wrap("Khi gửi, 100 INK sẽ bị khóa vào bể thưởng kiểm duyệt. Hệ thống mời riêng 30–40 người bản ngữ đủ điều kiện để lấp 20 suất.", 8, UiKit.MUTED))
	submit.pressed.connect(func() -> void: _apply_submit(sheet, story, form, draft.text))
	footer.add_child(submit)
	var back := UiKit.ghost_button("← Hồ sơ", 10)
	back.pressed.connect(func() -> void:
		_apply_step_profile(sheet, story, ["en", "ja", "ko", "es", "fr", "zh"], form)
	)
	footer.add_child(back)


func _apply_submit(sheet: Dictionary, story: Dictionary, form: Dictionary, text: String) -> void:
	var words: int = app.store.translator_word_count(text)
	if words < 60:
		app.toast("Bản demo cần tối thiểu 60 từ để gửi")
		return
	var glossary: Array = app.store.translator_demo.get("glossary", [])
	var hits := 0
	for entry in glossary:
		var term := str(entry.get("target", "")).to_lower()
		if not term.is_empty() and text.to_lower().contains(term):
			hits += 1
	var pct := int(round(100.0 * float(hits) / float(maxi(1, glossary.size()))))
	var elapsed := int((Time.get_ticks_msec() - int(form.get("started", 0))) / 1000.0)
	var flags := {
		"glossary_pct": pct,
		"machine_flags": 1 if bool(form.get("paste_flag", false)) else 0,
		"machine_note": "Ghi nhận thao tác dán nhanh, hội đồng kiểm tra lại." if bool(form.get("paste_flag", false)) else "Chưa ghi nhận cảnh báo.",
		"fraud": {"paste_detected": bool(form.get("paste_flag", false)), "typing_seconds": elapsed, "similarity": 0.0}
	}
	var had_pool_credit: bool = app.wallet_state.has_translation_pool_credit()
	if not had_pool_credit:
		var reserve_result: Dictionary = app.wallet_state.reserve_translation_pool()
		if not bool(reserve_result.get("ok", false)):
			app.toast(str(reserve_result.get("message", "Cần 100 INK để gửi bản dịch.")))
			return
	var result: Dictionary = app.store.translator_apply(slug, str(form["code"]), str(form["experience"]), str(form["pace"]), text, flags)
	if not bool(result.get("ok", false)):
		if not had_pool_credit:
			app.wallet_state.cancel_translation_pool_credit()
		app.toast(str(result.get("message", "Chưa gửi được hồ sơ")))
		return
	var application: Dictionary = result.get("application", {})
	app.wallet_state.bind_translation_pool(str(application.get("id", "")))
	_apply_assignment_done(sheet, story, application, pct)
	app.refresh_wallet()


func _apply_assignment_done(sheet: Dictionary, _story: Dictionary, application: Dictionary, pct: int) -> void:
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	_clear(box)
	_clear(footer)
	var seal := UiKit.panel(UiKit.OK_SOFT, 999, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.4), 1, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(52, 52)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mark := UiKit.label("✓", 22, UiKit.OK, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	box.add_child(seal)
	var title := UiKit.label("Đã khóa bể kiểm duyệt", 18, UiKit.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var invites := int(application.get("invite_cohort_size", 0))
	var body := UiKit.wrap("100 INK đang khóa cho phiên %s. Hệ thống đã gửi %d lời mời riêng tới người bản ngữ đủ điều kiện để nhận tối đa 20 suất. Mỗi suất cọc 1 INK và có 3 giờ để gửi; phiên chốt khi đủ 20 lượt hợp lệ hoặc sau 48 giờ nếu đạt tối thiểu 3 lượt." % [str(application.get("anonymous_id", "ẩn danh")), invites], 9, UiKit.MUTED)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(UiKit.badge("Thuật ngữ %d%%" % pct, UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("20 suất mục tiêu", UiKit.GOLD, UiKit.WARN_BG))
	chips.add_child(UiKit.badge("Double-blind", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(chips)
	var open := UiKit.button("Xem trạng thái phiên", true, 11)
	open.custom_minimum_size = Vector2(0, 40)
	open.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translator_center("applications")
	)
	footer.add_child(open)
	var close := UiKit.ghost_button("Đóng", 10)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


func _apply_step_done(sheet: Dictionary, _story: Dictionary, application: Dictionary, pct: int) -> void:
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	_clear(box)
	_clear(footer)
	var seal := UiKit.panel(UiKit.OK_SOFT, 999, Color(UiKit.OK.r, UiKit.OK.g, UiKit.OK.b, 0.4), 1, Vector4(0, 0, 0, 0))
	seal.custom_minimum_size = Vector2(52, 52)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mark := UiKit.label("✓", 22, UiKit.OK, true)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(mark)
	box.add_child(seal)
	var title := UiKit.label("Đã vào Trung tâm Đánh giá", 18, UiKit.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := UiKit.wrap("Hồ sơ %s đang được hội đồng bản ngữ chấm ẩn danh. Phiên tự chốt khi đủ 10 lượt hợp lệ hoặc hết 48 giờ (tối thiểu 3 lượt)." % str(application.get("anonymous_id", "")), 9, UiKit.MUTED)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(UiKit.badge("Thuật ngữ %d%%" % pct, UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("0/10 lượt hợp lệ", UiKit.GOLD, UiKit.WARN_BG))
	chips.add_child(UiKit.badge("48 giờ", UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(chips)
	var open := UiKit.button("Xem phiên thử", true, 11)
	open.custom_minimum_size = Vector2(0, 40)
	open.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_translator_center("applications")
	)
	footer.add_child(open)
	var close := UiKit.ghost_button("Đóng", 10)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


func _apply_choice(label_text: String, options: Array, current: String, on_pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.label(label_text, 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array = []
	for option in options:
		var value := str(option[0])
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


func _apply_insert(term: String) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is TextEdit:
		var edit := focus as TextEdit
		edit.insert_text_at_caret(term)
		edit.grab_focus()
	else:
		app.toast("Chạm vào ô bản dịch để chèn “%s”" % term)


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _open_report(story: Dictionary) -> void:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.045, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	center.add_child(margin)
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE_STRONG, 1, Vector4(18, 16, 18, 16))
	card.custom_minimum_size = Vector2(300, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UiKit.label("Báo cáo vi phạm", 17, UiKit.INK, true))
	col.add_child(UiKit.wrap("Chọn lý do phù hợp. Truyện đang bị báo cáo sẽ tạm giữ thanh toán cho tới khi quản trị viên xử lý.", 10, UiKit.MUTED))

	var reasons := ["Bản quyền / sao chép", "Nội dung không phù hợp", "Thông tin sai lệch", "Spam / quảng cáo"]
	var selected := {"value": reasons[0]}
	var buttons: Array = []
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for reason in reasons:
		var text: String = reason
		var chip := UiKit.chip(text, text == selected["value"], 10)
		var reference := chip
		chip.pressed.connect(func() -> void:
			selected["value"] = text
			for entry in buttons:
				UiKit.set_chip_state(entry[0], str(entry[1]) == text)
		)
		buttons.append([reference, text])
		row.add_child(chip)
	col.add_child(row)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var cancel := UiKit.button("Huỷ", false, 12)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(overlay.queue_free)
	actions.add_child(cancel)
	var send := UiKit.button("Gửi báo cáo", true, 12)
	send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var story_id := str(story.get("id", ""))
	send.pressed.connect(func() -> void:
		app.store.report(story_id, str(selected["value"]))
		overlay.queue_free()
		app.toast("Đã gửi báo cáo · nội dung đang được xem xét")
		app.show_story(slug)
	)
	actions.add_child(send)
	col.add_child(actions)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)


func _compact(n: int) -> String:
	if n >= 1000000:
		return "%.1ftr" % (float(n) / 1000000.0)
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)
