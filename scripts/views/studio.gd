class_name StudioView
extends Control

const CHART := [140000, 220000, 180000, 320000, 260000, 410000, 380000]
const DAYS := ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

var app: Control


func build(p_app: Control) -> void:
	app = p_app
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var head_text := VBoxContainer.new()
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_text.add_theme_constant_override("separation", 2)
	head_text.add_child(UiKit.label("Creator Studio", 24, UiKit.INK, true))
	head_text.add_child(UiKit.label("Đăng truyện, đặt giá và theo dõi doanh thu trực tiếp.", 11, UiKit.MUTED))
	head.add_child(head_text)
	head.add_child(UiKit.badge("KYC ✓", UiKit.OK, UiKit.OK_SOFT))
	col.add_child(head)

	col.add_child(_author_chips())
	col.add_child(_profile_card())

	var stats: Dictionary = app.store.creator_stats(app.store.creator_author)
	var kpis := HBoxContainer.new()
	kpis.add_theme_constant_override("separation", 10)
	kpis.add_child(_kpi("DOANH THU", _short_money(int(stats.get("revenue", 0))), UiKit.money(int(stats.get("revenue", 0))), UiKit.INK))
	kpis.add_child(_kpi("ĐANG GIỮ", _short_money(int(stats.get("holding", 0))), "Mở khoá sau 10 ngày", UiKit.GOLD))
	kpis.add_child(_kpi("ĐIỂM SÁNG TÁC", UiKit.group_int(int(stats.get("xp", 0))), str(stats.get("rank", "#7")) + " tuần này", UiKit.ACCENT_LIGHT))
	col.add_child(kpis)

	col.add_child(_revenue_chart())
	col.add_child(_stories_section())
	col.add_child(_payout_card())
	col.add_child(UiKit.label("Tác giả nhận 88% mỗi giao dịch · số dư giữ 10 ngày để xử lý khiếu nại bản quyền.", 9, UiKit.MUTED))


func _author_chips() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(UiKit.label("Tài khoản tác giả", 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	for author in app.store.authors():
		var author_name := str(author.get("name", ""))
		var chip := UiKit.chip(author_name, author_name == app.store.creator_author, 11)
		chip.pressed.connect(func() -> void:
			app.store.creator_author = author_name
			app.store.save_settings()
			app.show_studio()
		)
		row.add_child(chip)
	box.add_child(row)
	return box


func _profile_card() -> Control:
	var author_name: String = app.store.creator_author
	var profile: Dictionary = app.store.author_profile(author_name)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(46, 46)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", UiKit.box(Color.from_string(str(profile.get("color", "#4b4a63")), UiKit.LINE_STRONG), 23, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0)))
	var initial := UiKit.label(author_name.substr(0, 1), 18, Color("#f7f2ff"), true)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initial)
	row.add_child(avatar)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_row.add_child(UiKit.label(author_name, 16, UiKit.INK, true))
	if bool(profile.get("verified", false)):
		name_row.add_child(UiKit.badge("Đã xác minh", UiKit.OK, UiKit.OK_SOFT))
	text.add_child(name_row)
	text.add_child(UiKit.label("%s · %s người theo dõi · %d truyện" % [str(profile.get("handle", "")), _followers(int(profile.get("followers", 0))), int(profile.get("stories", 0))], 10, UiKit.MUTED))
	row.add_child(text)
	return card


func _kpi(label_text: String, value: String, sub: String, color: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	col.add_child(UiKit.label(label_text, 8, UiKit.MUTED))
	var value_label := UiKit.label(value, 19, color, true)
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(value_label)
	var sub_label := UiKit.label(sub, 9, UiKit.MUTED)
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub_label)
	return card


func _revenue_chart() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Doanh thu 7 ngày", 14, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	var total := 0
	for value in CHART:
		total += int(value)
	head.add_child(UiKit.label(_short_money(total) + "đ", 13, UiKit.GOLD))
	col.add_child(head)

	var max_value := 0
	for value in CHART:
		max_value = maxi(max_value, int(value))
	var bars := HBoxContainer.new()
	bars.custom_minimum_size = Vector2(0, 112)
	bars.add_theme_constant_override("separation", 10)
	col.add_child(bars)
	for i in CHART.size():
		var value := int(CHART[i])
		var bar_col := VBoxContainer.new()
		bar_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_col.alignment = BoxContainer.ALIGNMENT_END
		bar_col.add_theme_constant_override("separation", 6)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bar_col.add_child(spacer)
		var bar := PanelContainer.new()
		bar.custom_minimum_size = Vector2(0, 8.0 + 74.0 * float(value) / float(maxi(1, max_value)))
		var tone := UiKit.ACCENT if i == CHART.size() - 1 else Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.55)
		bar.add_theme_stylebox_override("panel", UiKit.box(tone, 5, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
		bar_col.add_child(bar)
		var day := UiKit.label(str(DAYS[i]), 8, UiKit.MUTED)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_col.add_child(day)
		bars.add_child(bar_col)
	return card


func _stories_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var stories: Array = app.store.stories_by_author(app.store.creator_author)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Truyện của bạn", 16, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d truyện" % stories.size(), UiKit.ACCENT_LIGHT, UiKit.ACCENT_SOFT))
	box.add_child(head)
	for story in stories:
		box.add_child(_story_row(story))
	return box


func _story_row(story: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(42, 56)
	cover.setup(story, 14, 9, false)
	top.add_child(cover)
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
	title_row.add_child(UiKit.badge("Đang ra" if str(story.get("status", "")) != "Hoàn thành" else "Hoàn thành", UiKit.OK if str(story.get("status", "")) == "Hoàn thành" else UiKit.ACCENT_LIGHT, UiKit.OK_SOFT if str(story.get("status", "")) == "Hoàn thành" else UiKit.ACCENT_SOFT))
	info.add_child(title_row)
	info.add_child(UiKit.label("%s chương · %s lượt đọc" % [str(app.store.chapters_of(str(story.get("id", ""))).size()), _compact(int(story.get("reads", 0)))], 10, UiKit.MUTED))
	var revenue := UiKit.label("≈ " + _short_money(_story_revenue(story)), 13, UiKit.GOLD)
	revenue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(revenue)

	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 6)
	var price := int(story.get("price", 0))
	meta.add_child(UiKit.badge("Mở khoá " + ("miễn phí" if price == 0 else UiKit.money(price)), UiKit.INK_2, UiKit.PAPER_2))
	var pass_price := float(story.get("pass_price", 0.0))
	if pass_price > 0.0:
		meta.add_child(UiKit.badge("Pass %.1f USDC" % pass_price, UiKit.GOLD, UiKit.WARN_BG))
	meta.add_child(UiKit.badge("On-chain ✓", UiKit.OK, UiKit.OK_SOFT))
	col.add_child(meta)

	var fingerprint := str(story.get("id", "")).sha256_text()
	col.add_child(UiKit.label("Bản quyền: 0x%s…%s · đã ghi nhận" % [fingerprint.substr(0, 4), fingerprint.substr(60, 4)], 9, UiKit.MUTED))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var edit := UiKit.button("Sửa truyện", false, 11)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.pressed.connect(func() -> void: _open_edit(story))
	actions.add_child(edit)
	var publish := UiKit.button("Đăng chương", true, 11)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.pressed.connect(func() -> void: _open_publish(story))
	actions.add_child(publish)
	col.add_child(actions)
	return card


func _payout_card() -> Control:
	var stats: Dictionary = app.store.creator_stats(app.store.creator_author)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 14, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UiKit.label("Kiếm tiền & đối soát", 15, UiKit.INK, true))

	var rows := [
		["Chia sẻ cho tác giả", "88%", UiKit.OK],
		["Đang giữ (holding)", UiKit.money(int(stats.get("holding", 0))), UiKit.GOLD],
		["Ngưỡng rút tối thiểu", UiKit.money(200000), UiKit.INK_2],
		["Tài khoản nhận tiền", "VCB ••1234 · chính chủ", UiKit.INK_2]
	]
	for row_data in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.label(str(row_data[0]), 11, UiKit.MUTED))
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fill)
		row.add_child(UiKit.label(str(row_data[1]), 11, row_data[2]))
		col.add_child(row)

	var request := UiKit.button("Yêu cầu rút tiền", true, 12)
	request.pressed.connect(func() -> void:
		var error: String = app.store.request_payout(app.store.creator_author)
		if error.is_empty():
			app.toast("Đã tạo lệnh rút, đối soát trong 1–2 ngày")
		else:
			app.toast(error)
		app.show_studio()
	)
	col.add_child(request)
	return card


func _open_edit(story: Dictionary) -> void:
	var sheet := _sheet("Sửa truyện")
	var box: VBoxContainer = sheet["box"]
	var overlay: Control = sheet["overlay"]
	var story_id := str(story.get("id", ""))

	box.add_child(UiKit.label("Tiêu đề", 10, UiKit.MUTED))
	var title_input := _line_edit(str(story.get("title", "")))
	box.add_child(title_input)

	box.add_child(UiKit.label("Tóm tắt", 10, UiKit.MUTED))
	var synopsis_input := _text_area(str(story.get("synopsis", "")), 84, "Tóm tắt ngắn về truyện…")
	box.add_child(synopsis_input)

	var form := {"status": str(story.get("status", "Đang ra")), "price": str(int(story.get("price", 0))), "pass_price": str(float(story.get("pass_price", 0.0)))}
	box.add_child(_choice_row("Trạng thái", [["Đang ra", "Đang ra"], ["Hoàn thành", "Hoàn thành"]], form["status"], func(value: String) -> void:
		form["status"] = value
	))
	box.add_child(_choice_row("Giá mở khoá chương", [["0", "Miễn phí"], ["1500", "1.500đ"], ["2000", "2.000đ"], ["2500", "2.500đ"], ["3000", "3.000đ"]], form["price"], func(value: String) -> void:
		form["price"] = value
	))
	box.add_child(_choice_row("Giá Story Pass", [["0", "Không bán"], ["2.9", "2,9 USDC"], ["3.9", "3,9 USDC"], ["4.9", "4,9 USDC"], ["5.9", "5,9 USDC"]], form["pass_price"], func(value: String) -> void:
		form["pass_price"] = value
	))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var cancel := UiKit.button("Huỷ", false, 12)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(overlay.queue_free)
	actions.add_child(cancel)
	var save := UiKit.button("Lưu thay đổi", true, 12)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func() -> void:
		var title := title_input.text.strip_edges()
		if title.is_empty():
			app.toast("Tiêu đề không được để trống")
			return
		app.store.update_story(story_id, {
			"title": title,
			"synopsis": synopsis_input.text.strip_edges(),
			"status": form["status"],
			"price": int(form["price"]),
			"pass_price": float(form["pass_price"])
		})
		overlay.queue_free()
		app.toast("Đã cập nhật truyện")
		app.show_studio()
	)
	actions.add_child(save)
	box.add_child(actions)


func _open_publish(story: Dictionary) -> void:
	var sheet := _sheet("Đăng chương mới")
	var box: VBoxContainer = sheet["box"]
	var overlay: Control = sheet["overlay"]
	var story_id := str(story.get("id", ""))
	var next_index: int = app.store.chapters_of(story_id).size() + 1

	box.add_child(UiKit.label("%s · chương %d" % [str(story.get("title", "")), next_index], 10, UiKit.MUTED))
	var title_input := _line_edit("Chương %d: " % next_index)
	box.add_child(title_input)
	var body_input := _text_area("", 176, "Viết hoặc dán nội dung chương. Mỗi đoạn cách nhau một dòng trống…")
	box.add_child(body_input)
	box.add_child(UiKit.wrap("Chương sẽ đăng ngay. Chương nằm ngoài số chương miễn phí sẽ bán theo giá truyện.", 10, UiKit.MUTED))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var cancel := UiKit.button("Huỷ", false, 12)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(overlay.queue_free)
	actions.add_child(cancel)
	var publish := UiKit.button("Đăng chương", true, 12)
	publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	publish.pressed.connect(func() -> void:
		var title := title_input.text.strip_edges()
		if title.is_empty():
			app.toast("Chương cần có tiêu đề")
			return
		app.store.add_chapter(story_id, title, body_input.text)
		overlay.queue_free()
		app.toast("Đã đăng chương %d" % next_index)
		app.show_studio()
	)
	actions.add_child(publish)
	box.add_child(actions)


func _sheet(title_text: String) -> Dictionary:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.7)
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
	card.custom_minimum_size = Vector2(430, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.label(title_text, 17, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := UiKit.ghost_button("Đóng", 11)
	close.pressed.connect(overlay.queue_free)
	head.add_child(close)
	box.add_child(head)

	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)
	return {"overlay": overlay, "box": box}


func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 38)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 12)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	return input


func _text_area(text: String, height: float, placeholder: String) -> TextEdit:
	var area := TextEdit.new()
	area.text = text
	area.placeholder_text = placeholder
	area.custom_minimum_size = Vector2(0, height)
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_override("font", UiKit.ui_font())
	area.add_theme_font_size_override("font_size", 12)
	area.add_theme_color_override("font_color", UiKit.INK)
	area.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	area.add_theme_color_override("caret_color", UiKit.ACCENT_LIGHT)
	area.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 10, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	area.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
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
		var chip := UiKit.chip(str(option[1]), value == current, 10)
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


func _short_money(n: int) -> String:
	if n >= 1000000:
		return ("%.2ftr" % (float(n) / 1000000.0)).replace(".", ",")
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)


func _compact(n: int) -> String:
	if n >= 1000000:
		return "%.1ftr" % (float(n) / 1000000.0)
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)


func _followers(n: int) -> String:
	if n >= 1000:
		return "%.1fk" % (float(n) / 1000.0)
	return str(n)
