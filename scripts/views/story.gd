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
		author.add_child(UiKit.label("✓", 10, UiKit.ACCENT_LIGHT))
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
