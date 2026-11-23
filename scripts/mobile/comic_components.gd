class_name ComicComponents
extends RefCounted

## Thành phần giao diện Phân hệ Truyện tranh.
## Mọi số liệu lấy từ ComicState/WalletState; không tự tạo INK hay trạng thái song song.

const TYPES = preload("res://scripts/comic_types.gd")
const ENGINE = preload("res://scripts/comic_engine.gd")
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const ORIGIN = preload("res://scripts/story_origin_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")
const PUBLISH_ENGINE = preload("res://scripts/author_publish_engine.gd")
const RECRUIT = preload("res://scripts/recruitment_flow_state.gd")


static func tone_of(image: Dictionary) -> Color:
	var raw := str(image.get("tone", ""))
	if raw.is_empty():
		return UiKit.PAPER_DEEP
	return Color(raw)


static func pair_label(post: Dictionary) -> String:
	return MARKET.job_pair_display(post)


static func chapter_label(story: Dictionary, index: int) -> String:
	var chapter := ENGINE.chapter(story, index)
	return str(chapter.get("title", "Chương %d" % index))


static func economy_strip(app: Control, state: ComicState) -> Control:
	var card := UiKit.panel(UiKit.PINE, 14, Color("#536b5c"), 1, Vector4(12, 9, 12, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 1)
	left.add_child(UiKit.label("Kinh tế khép kín", 7, Color(0.96, 0.92, 0.85, 0.62)))
	left.add_child(UiKit.label("100 INK = 1 Pi", 14, UiKit.CREAM, true))
	row.add_child(left)
	var avail := VBoxContainer.new()
	avail.add_theme_constant_override("separation", 1)
	var value := UiKit.label("%s INK" % UiKit.token(app.wallet_state.available_leaf), 13, UiKit.GOLD_BRIGHT, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	avail.add_child(value)
	var caption := UiKit.label("khả dụng · %s Pi" % MobileUi.pi_text(app.wallet_state.available_leaf / TYPES.INK_PER_PI), 7, Color(0.96, 0.92, 0.85, 0.6))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	avail.add_child(caption)
	row.add_child(avail)
	return card


static func spec_banner(check: Dictionary) -> Control:
	var ok := bool(check.get("ok", false))
	var tone := "ok" if ok else "warn"
	var panel := UI.notice(str(check.get("message", "")), tone)
	return panel


static func spec_line(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.label("◆", 7, UiKit.GOLD))
	row.add_child(UiKit.label(text, 8, UiKit.INK_2))
	return row


static func image_row(image: Dictionary, row: Dictionary, screen: Control) -> Control:
	var ok := bool(row.get("ok", false))
	var panel := UiKit.panel(UITokens.SURFACE_ALT, 10, UiKit.OK_SOFT.darkened(0.05) if ok else UiKit.WARN_LINE, 1, Vector4(8, 7, 8, 7))
	var row_box := HBoxContainer.new()
	row_box.add_theme_constant_override("separation", 8)
	panel.add_child(row_box)
	var thumb := UiKit.panel(tone_of(image), 5, Color(0, 0, 0, 0.08), 1, Vector4(0, 0, 0, 0))
	thumb.custom_minimum_size = Vector2(28, 38)
	thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row_box.add_child(thumb)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row_box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.label(str(row.get("label", "Ảnh")), 9, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("Đạt chuẩn kích thước" if ok else "Không đạt chuẩn kích thước", UiKit.OK if ok else UiKit.WARN_INK, UiKit.OK_SOFT if ok else UiKit.WARN_BG))
	col.add_child(head)
	col.add_child(UiKit.label(str(row.get("summary", "")), 7, UiKit.MUTED))
	if not ok:
		col.add_child(UiKit.wrap(str(row.get("message", "")), 7, UiKit.WARN_INK))
	var remove := UiKit.ghost_button("✕", 9)
	remove.custom_minimum_size = Vector2(24, 24)
	remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	remove.tooltip_text = "Bỏ ảnh khỏi bản đăng"
	remove.pressed.connect(func() -> void: screen.remove_upload_image(str(row.get("id", ""))))
	row_box.add_child(remove)
	return panel


static func line_edit(value: String, placeholder: String, callback: Callable) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 34)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 9)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	input.text_changed.connect(func(text: String) -> void: callback.call(text))
	return input


static func text_edit(value: String, placeholder: String, height: int, callback: Callable) -> TextEdit:
	var input := TextEdit.new()
	input.text = value
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, height)
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 9)
	input.add_theme_color_override("font_color", UiKit.INK_2)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 7, 9, 7)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(9, 7, 9, 7)))
	input.text_changed.connect(func() -> void: callback.call(input.text))
	return input


static func option_button(options: Array, selected: String, callback: Callable) -> OptionButton:
	var control := OptionButton.new()
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	control.add_theme_stylebox_override("hover", UiKit.box(UiKit.PAPER, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	control.add_theme_color_override("font_color", UiKit.INK)
	control.add_theme_font_override("font", UiKit.ui_font())
	control.add_theme_font_size_override("font_size", 9)
	var active := 0
	for index in range(options.size()):
		control.add_item(str(options[index]))
		if str(options[index]) == selected:
			active = index
	control.select(active)
	control.item_selected.connect(func(index: int) -> void: callback.call(str(options[index])))
	return control


static func field_label(text: String) -> Label:
	return UiKit.label(text, 8, UiKit.MUTED)


static func web2_form(state: ComicState, screen: Control) -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 12, UiKit.WARN_LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.label("Khối Minh Bạch Nguồn Gốc bắt buộc", 10, UiKit.WARN_INK, true))
	box.add_child(field_label("Tên nền tảng / trang Web2 gốc"))
	box.add_child(line_edit(str(state.draft_web2.get("platform", "")), "Ví dụ: TruyenTranhWeb2", func(text: String) -> void: state.draft_web2["platform"] = text))
	box.add_child(field_label("Đường dẫn gốc trên Web2 (URL đầy đủ)"))
	box.add_child(line_edit(str(state.draft_web2.get("url", "")), "https://…", func(text: String) -> void: state.draft_web2["url"] = text))
	box.add_child(field_label("Tên tác giả gốc / bút danh trên Web2"))
	box.add_child(line_edit(str(state.draft_web2.get("original_author", "")), "Ví dụ: Mộc Tử", func(text: String) -> void: state.draft_web2["original_author"] = text))
	box.add_child(field_label("Tình trạng quyền đăng"))
	var rights: Array = PUBLISH_TYPES.WEB2_RIGHTS_STATUSES.duplicate()
	box.add_child(option_button(rights, str(state.draft_web2.get("rights_status", rights[0])), func(value: String) -> void: state.draft_web2["rights_status"] = value))
	box.add_child(field_label("Ghi chú đối chiếu cho độc giả (tùy chọn)"))
	box.add_child(text_edit(str(state.draft_web2.get("transparency_note", "")), "Phạm vi chương gốc, phần đã vẽ mới…", 60, func(text: String) -> void: state.draft_web2["transparency_note"] = text))
	var error := ORIGIN.validate_source(state.draft_web2)
	if not error.is_empty():
		box.add_child(UiKit.wrap(error, 8, UiKit.WARN_INK))
	else:
		box.add_child(UiKit.wrap("Nguồn Web2 hợp lệ. Trang truyện sẽ hiển thị đầy đủ nền tảng, link, tác giả gốc và ghi chú này ngay đầu trang; lý do tố cáo bản quyền thông thường sẽ bị khóa.", 8, UiKit.INK_2))
	return card


static func upload_panel(app: Control, state: ComicState, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.add_child(economy_strip(app, state))

	var card := UI.card(Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UI.card_title("Chuẩn ảnh đăng truyện tranh", "1080 PX", UiKit.GOLD))
	for spec in TYPES.spec_lines():
		col.add_child(spec_line(str(spec)))
	var check := state.upload_check()
	col.add_child(spec_banner(check))
	col.add_child(UiKit.vline(1, UiKit.LINE))

	col.add_child(UiKit.label("Nguồn gốc tác phẩm · bắt buộc", 9, UiKit.INK, true))
	col.add_child(UI.segmented([
		["Tự sáng tác", PUBLISH_TYPES.ORIGINAL_CREATION],
		["Lấy nguồn từ Web2", PUBLISH_TYPES.WEB2_SOURCE]
	], state.draft_origin, func(key: String) -> void: screen.set_origin(key)))
	col.add_child(UiKit.wrap(PUBLISH_TYPES.origin_description(state.draft_origin), 8, UiKit.MUTED))
	if state.draft_origin == PUBLISH_TYPES.WEB2_SOURCE:
		col.add_child(web2_form(state, screen))

	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(UI.card_title("Ảnh chương 1 · kiểm tra từng ảnh", "%d ẢNH" % state.upload_images.size(), UiKit.ACCENT))
	for image in state.upload_images:
		if typeof(image) != TYPE_DICTIONARY:
			continue
		var row := ENGINE.validate_image(image, state.image_spec())
		col.add_child(image_row(image, row, screen))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	actions.add_child(UI.tone_button("Kiểm tra ảnh", "info", func() -> void: screen.check_upload(), 9))
	actions.add_child(UI.tone_button("Sửa ảnh lỗi", "ok", func() -> void: screen.fix_upload(), 9))
	actions.add_child(UI.tone_button("Thêm ảnh sai", "warn", func() -> void: screen.add_bad_image(), 9))
	col.add_child(actions)

	var rights := CheckBox.new()
	rights.text = "Tôi xác nhận quyền đăng và khai báo nguồn gốc đúng sự thật."
	rights.button_pressed = state.rights_confirmed
	rights.add_theme_font_override("font", UiKit.ui_font())
	rights.add_theme_font_size_override("font_size", 9)
	rights.add_theme_color_override("font_color", UiKit.INK_2)
	rights.toggled.connect(func(pressed: bool) -> void:
		state.rights_confirmed = pressed
		screen.refresh()
	)
	col.add_child(rights)

	var publish_check := state.publish_validation()
	var publish := UiKit.button("Đăng truyện · khóa %s INK trong %d ngày" % [UiKit.token(TYPES.STORY_DEPOSIT_INK), TYPES.STORY_DEPOSIT_DAYS], true, 10)
	publish.custom_minimum_size = Vector2(0, 40)
	publish.disabled = not bool(publish_check.get("ok", false))
	publish.pressed.connect(func() -> void: screen.publish_now())
	col.add_child(publish)
	if not bool(publish_check.get("ok", false)):
		col.add_child(UiKit.wrap(str(publish_check.get("message", "")), 8, UiKit.MUTED))
	if app.wallet_state.available_leaf < TYPES.STORY_DEPOSIT_INK:
		var deposit := UiKit.ghost_button("Nạp thử 5 Pi → 500 INK", 9)
		deposit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		deposit.pressed.connect(func() -> void: screen.sim_deposit())
		col.add_child(deposit)
	box.add_child(card)
	box.add_child(published_card(app, state, screen))
	return box


static func published_card(app: Control, state: ComicState, screen: Control) -> Control:
	var list: Array = state.published
	if list.is_empty():
		return UiKit.wrap("Chưa có truyện tranh nào đăng trong phiên này. Ký quỹ 1.000 INK được khóa 90 ngày và hoàn đủ nếu sạch vi phạm.", 8, UiKit.MUTED)
	var card := UI.card(Vector4(14, 12, 14, 12), UiKit.OK_SOFT, UITokens.R_MD, UITokens.POSITIVE_LINE)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)
	col.add_child(UI.card_title("Truyện tranh đã đăng", "%d" % list.size(), UiKit.OK))
	for raw in list:
		var comic_data: Dictionary = raw
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(UiKit.label(str(comic_data.get("title", "")), 11, UiKit.INK, true))
		head.add_child(UiKit.spacer())
		head.add_child(UiKit.badge(PUBLISH_TYPES.origin_label(str(comic_data.get("origin", ""))), UiKit.GOLD if StoryOriginEngine.is_web2_story(comic_data) else UiKit.OK, UiKit.SURFACE))
		line.add_child(head)
		var escrow := state.escrow_for(str(comic_data.get("id", "")))
		if escrow.is_empty():
			line.add_child(UiKit.label("Ký quỹ 1.000 INK · 90 ngày", 8, UiKit.OK))
		else:
			var days := PUBLISH_ENGINE.remaining_days(escrow, state.now())
			line.add_child(UiKit.label("Ký quỹ %s INK · còn %d/%d ngày · hoàn đủ nếu sạch vi phạm" % [UiKit.token(float(escrow.get("deposit_ink", TYPES.STORY_DEPOSIT_INK))), days, TYPES.STORY_DEPOSIT_DAYS], 8, UiKit.OK))
		var open := UiKit.ghost_button("Mở trình đọc ›", 9)
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.pressed.connect(func() -> void: screen.open_comic_reader(str(comic_data.get("slug", "")), 1))
		line.add_child(open)
		col.add_child(line)
	return card

static func selection_ids(state: ComicState, story_id: String, chapter_index: int) -> Array:
	var stored: Variant = state.selections.get(story_id)
	if typeof(stored) != TYPE_DICTIONARY:
		return []
	var selection: Dictionary = stored
	if int(selection.get("chapter_index", 0)) != chapter_index:
		return []
	return (selection.get("image_ids", []) as Array).duplicate()


static func test_panel(app: Control, state: ComicState, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.add_child(economy_strip(app, state))

	var intro := UI.card(Vector4(14, 12, 14, 12))
	var intro_col := VBoxContainer.new()
	intro_col.add_theme_constant_override("separation", 6)
	intro.add_child(intro_col)
	intro_col.add_child(UI.card_title("Bài test dịch 10 ảnh", "BẮT BUỘC", UiKit.ACCENT))
	intro_col.add_child(UiKit.wrap("Tác giả chọn một chương của bộ truyện tranh và tích đúng 10 ảnh trong chương đó. Bài test chỉ được phát cho dịch giả khi đủ 10/10 ảnh; chọn 9 hoặc 11 ảnh đều bị chặn.", 9, UiKit.INK_2))
	intro_col.add_child(UI.rule_note("Dịch giả nộp bản dịch cho đúng 10 ảnh, cọc 200 INK; hội đồng bản ngữ chấm 4 tiêu chí trong 3 ngày và tác giả chốt tối đa 1 người mỗi ngôn ngữ.", "gold"))
	box.add_child(intro)

	var comics := state.comics()
	if comics.is_empty():
		box.add_child(UI.empty_state("Chưa có truyện tranh", "Cần ít nhất một bộ truyện tranh để tạo bài test."))
		return box

	var story_id: String = str(screen.test_story_id)
	var picked: Dictionary = state.comic(story_id)
	if picked.is_empty():
		picked = comics[0]
		story_id = str(picked.get("id", ""))
		screen.test_story_id = story_id

	var pick := UI.card(Vector4(12, 10, 12, 10), UITokens.SURFACE_ALT)
	var pick_col := VBoxContainer.new()
	pick_col.add_theme_constant_override("separation", 7)
	pick.add_child(pick_col)
	pick_col.add_child(UiKit.label("Bộ truyện tranh", 8, UiKit.MUTED))
	var story_flow := HFlowContainer.new()
	story_flow.add_theme_constant_override("h_separation", 5)
	story_flow.add_theme_constant_override("v_separation", 5)
	for comic_data in comics:
		var id := str(comic_data.get("id", ""))
		var own := str(comic_data.get("author_id", "")) == str(app.store.current_author_account_id())
		var chip := UiKit.chip("%s%s" % [str(comic_data.get("title", id)), "" if own else " · mô phỏng"], id == story_id, 8)
		chip.pressed.connect(func() -> void: screen.select_comic(id, 1))
		story_flow.add_child(chip)
	pick_col.add_child(story_flow)
	pick_col.add_child(UiKit.label("Chương", 8, UiKit.MUTED))
	var chapter_flow := HFlowContainer.new()
	chapter_flow.add_theme_constant_override("h_separation", 5)
	chapter_flow.add_theme_constant_override("v_separation", 5)
	for chapter in picked.get("chapters", []):
		var index := int(chapter.get("index", 1))
		var images_count := (chapter.get("images", []) as Array).size()
		var chip := UiKit.chip("Ch.%d · %d ảnh" % [index, images_count], index == screen.test_chapter, 8)
		chip.pressed.connect(func() -> void: screen.select_chapter(index))
		chapter_flow.add_child(chip)
	pick_col.add_child(chapter_flow)
	box.add_child(pick)

	var images := ENGINE.chapter_images(picked, screen.test_chapter)
	var ids := selection_ids(state, story_id, screen.test_chapter)
	var check := ENGINE.validate_test_selection(images, ids)

	var grid_card := UI.card(Vector4(12, 10, 12, 10))
	var grid_col := VBoxContainer.new()
	grid_col.add_theme_constant_override("separation", 7)
	grid_card.add_child(grid_col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label(chapter_label(picked, screen.test_chapter), 11, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label(str(check.get("progress_label", "0/10")), 12, UiKit.ACCENT, true))
	grid_col.add_child(head)
	grid_col.add_child(UiKit.progress(float(check.get("count", 0)), float(TYPES.TEST_IMAGE_COUNT), UiKit.ACCENT if not bool(check.get("ok", false)) else UiKit.OK, 5))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for image in images:
		var image_id := str(image.get("id", ""))
		var selected := ids.has(image_id)
		var row := ENGINE.validate_image(image, state.image_spec())
		var tile := UiKit.panel(tone_of(image), 8, UiKit.ACCENT if selected else UiKit.LINE, 2 if selected else 1, Vector4(3, 4, 3, 4))
		tile.custom_minimum_size = Vector2(0, 66)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tile_col := VBoxContainer.new()
		tile_col.add_theme_constant_override("separation", 1)
		tile.add_child(tile_col)
		var page := UiKit.label(str(image.get("label", "")).replace("Trang ", "P"), 9, UiKit.CREAM, true)
		page.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile_col.add_child(page)
		var mark := UiKit.label("✓" if selected else ("!" if not bool(row.get("ok", false)) else ""), 13, UiKit.CREAM if selected else UiKit.WARN_BG, true)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile_col.add_child(mark)
		if not bool(row.get("ok", false)):
			tile.tooltip_text = str(row.get("message", ""))
		MobileUi.press(tile, func() -> void: screen.toggle_test_image(image_id))
		grid.add_child(tile)
	grid_col.add_child(grid)
	grid_col.add_child(UI.notice(str(check.get("message", "")), "ok" if bool(check.get("ok", false)) else "warn"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var save := UiKit.button("Lưu bài test %d/10" % int(check.get("count", 0)), true, 9)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.custom_minimum_size = Vector2(0, 36)
	save.disabled = not bool(check.get("ok", false))
	save.pressed.connect(func() -> void: screen.save_selection())
	actions.add_child(save)
	var clear := UiKit.button("Bỏ chọn", false, 9)
	clear.custom_minimum_size = Vector2(84, 36)
	clear.pressed.connect(func() -> void: screen.clear_selection())
	actions.add_child(clear)
	grid_col.add_child(actions)
	box.add_child(grid_card)
	var stored: Variant = state.selections.get(story_id, {})
	if typeof(stored) == TYPE_DICTIONARY and int((stored as Dictionary).get("chapter_index", 0)) == screen.test_chapter and int(((stored as Dictionary).get("image_ids", []) as Array).size()) == TYPES.TEST_IMAGE_COUNT:
		box.add_child(UI.rule_note("Bài test đã lưu cho %s · %s. Dịch giả khớp chứng chỉ thấy đúng 10 ảnh này trong Trung tâm Dịch giả." % [str(picked.get("title", "")), chapter_label(picked, screen.test_chapter)], "ok"))
	return box


static func job_feed(app: Control, state: ComicState, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(economy_strip(app, state))
	var rows := state.visible_posts()
	if rows.is_empty():
		var empty := UI.empty_state("Chưa có đơn khớp chứng chỉ", "Đơn tuyển dịch truyện tranh chỉ hiện khi cặp ngôn ngữ trùng với Chứng chỉ Dịch giả ACTIVE của bạn. Đổi chứng chỉ trong ngăn Mô phỏng hoặc thi chứng chỉ để mở đơn tương ứng.", "Thi Chứng chỉ Dịch giả", func() -> void: app.open_translator_cert())
		box.add_child(empty)
	else:
		box.add_child(UiKit.tracked("%d ĐƠN KHỚP CHỨNG CHỈ · BÀI TEST 10 ẢNH" % rows.size(), 7, UiKit.ACCENT, 1))
		for entry in rows:
			box.add_child(job_card(app, state, screen, entry))
	var hidden := state.hidden_post_count()
	if hidden > 0:
		var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(11, 8, 11, 8))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)
		col.add_child(UiKit.tracked("%d ĐƠN BỊ ẨN THEO CHỨNG CHỈ" % hidden, 7, UiKit.MUTED, 1))
		col.add_child(UiKit.wrap("Các đơn khác ngôn ngữ bị ẩn hoàn toàn để tránh nộp nhầm. Thi đúng cặp ngôn ngữ để mở.", 8, UiKit.MUTED))
		box.add_child(card)
	box.add_child(UI.rule_note("Tác giả có thể nhận dịch truyện tranh của tác giả khác. Đơn thuộc chính tác phẩm của bạn luôn bị khóa: không thể tự ứng tuyển, không khóa cọc 200 INK.", "gold"))
	return box


static func job_card(app: Control, state: ComicState, screen: Control, entry: Dictionary) -> Control:
	var post: Dictionary = entry.get("post", {})
	var story: Dictionary = state.comic(str(post.get("story_id", "")))
	var card := UI.card(Vector4(13, 11, 13, 11))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge(pair_label(post), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	head.add_child(UiKit.spacer())
	if bool(entry.get("self_owned", false)):
		head.add_child(UiKit.badge("TÁC PHẨM CỦA BẠN", UiKit.WARN_INK, UiKit.WARN_BG))
	elif not str(entry.get("accepted", "")).is_empty():
		head.add_child(UiKit.badge("ĐÃ CHỐT 1 DỊCH GIẢ", UiKit.OK, UiKit.OK_SOFT))
	else:
		head.add_child(UiKit.badge("ĐANG MỞ", UiKit.OK, UiKit.OK_SOFT))
	col.add_child(head)
	col.add_child(UiKit.label(str(post.get("story_title", "")), 13, UiKit.INK, true))
	var images := ENGINE.chapter_images(story, int(post.get("chapter_index", 1)))
	var chapter := ENGINE.chapter(story, int(post.get("chapter_index", 1)))
	col.add_child(UiKit.label("Tác giả %s · %s · %d ảnh trong chương" % [str(post.get("author", "")), str(chapter.get("title", "")), images.size()], 8, UiKit.MUTED))
	col.add_child(UiKit.wrap("Bài test gồm 10 ảnh do tác giả chọn từ chương này. Nộp bản dịch 10 ảnh kèm cọc 200 INK; hội đồng bản ngữ chấm mù 3 ngày.", 8, UiKit.INK_2))
	col.add_child(UiKit.label("%d ứng viên đã nộp · %d ngày chờ tối đa" % [int(entry.get("applicant_count", 0)), TYPES.WAITLIST_DAYS], 7, UiKit.MUTED))
	if bool(entry.get("self_owned", false)):
		col.add_child(UI.notice("Tác phẩm của bạn — Không thể tự ứng tuyển dịch. Khoản cọc 200 INK không bao giờ bị khóa cho đơn này.", "warn"))
		var locked := UiKit.button("Không thể tự ứng tuyển dịch", false, 9)
		locked.custom_minimum_size = Vector2(0, 34)
		locked.disabled = true
		col.add_child(locked)
		return card
	var accepted := str(entry.get("accepted", ""))
	if not accepted.is_empty():
		var accepted_line := HBoxContainer.new()
		accepted_line.add_theme_constant_override("separation", 6)
		accepted_line.add_child(UiKit.label("Dịch giả được nhận", 8, UiKit.MUTED))
		accepted_line.add_child(UiKit.label(accepted, 10, UiKit.OK, true))
		col.add_child(accepted_line)
		col.add_child(UiKit.wrap("Ngôn ngữ này đã khóa ở 1 dịch giả. Các ứng viên còn lại đang ở hàng chờ 30 ngày và sẽ được hoàn đủ 200 INK khi hết hạn.", 7, UiKit.MUTED))
		return card
	var mine := state.my_application_for(str(post.get("id", "")))
	if not mine.is_empty():
		var status := ENGINE.status_label(mine, state.now())
		col.add_child(UiKit.badge(status, UiKit.WARN_INK, UiKit.WARN_BG))
		col.add_child(UiKit.label("ESCROW 200 INK đang giữ · hồ sơ %s" % str(mine.get("id", "")), 7, UiKit.MUTED))
		var go := UiKit.ghost_button("Theo dõi trong Hàng chờ ›", 9)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func() -> void: screen.go("waitlist"))
		col.add_child(go)
		return card
	var apply := UiKit.button("Ứng tuyển & cọc %s INK" % UiKit.token(TYPES.APPLICANT_STAKE_INK), true, 10)
	apply.custom_minimum_size = Vector2(0, 36)
	apply.pressed.connect(func() -> void: screen.open_apply_sheet(str(post.get("id", ""))))
	col.add_child(apply)
	return card


static func score_line(label_text: String, value: int) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	var name_label := UiKit.label(label_text, 7, UiKit.MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	head.add_child(UiKit.label(str(value), 8, UiKit.INK, true))
	row.add_child(head)
	row.add_child(UiKit.progress(float(value), 100.0, UiKit.OK if value >= 90 else UiKit.GOLD, 4))
	return row


static func candidate_card(app: Control, state: ComicState, screen: Control, application: Dictionary, accepted_here: bool) -> Control:
	var card := UiKit.panel(UITokens.SURFACE_ALT, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var review: Dictionary = application.get("review", {})
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label(str(application.get("pen_name", "Ứng viên")), 12, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("ĐIỂM %d" % state.overall_score(application), UiKit.OK, UiKit.OK_SOFT))
	var has_stake: bool = app.wallet_state.translator_application_stakes.has(str(application.get("id", "")))
	head.add_child(UiKit.badge("CỌC THẬT 200 INK" if has_stake else "HỒ SƠ MẪU", UiKit.GOLD if has_stake else UiKit.MUTED, UiKit.WARN_BG if has_stake else UiKit.PAPER_DEEP))
	col.add_child(head)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	bars.add_child(score_line("Sát nghĩa", int(review.get("meaning", 0))))
	bars.add_child(score_line("Tự nhiên", int(review.get("naturalness", 0))))
	bars.add_child(score_line("Xưng hô / sắc thái", int(review.get("voice", 0))))
	bars.add_child(score_line("Không dịch máy", int(review.get("no_machine", 0))))
	col.add_child(bars)
	col.add_child(UiKit.label("%d người chấm · thù lao %s INK/người · chấm mù %d ngày" % [int(review.get("reviewers", 0)), UiKit.token(float(review.get("reviewer_payout_ink", 0.0))), int(review.get("review_days", 3))], 7, UiKit.MUTED))
	col.add_child(UiKit.wrap("Nhận xét bài test: %s" % str(application.get("note", "")), 7, UiKit.INK_2))
	var status := str(application.get("status", ""))
	if status == TYPES.STATUS_ACCEPTED:
		col.add_child(UI.notice("ĐƯỢC NHẬN · đã khấu trừ 200 INK cọc để trả công hội đồng. Huy hiệu Dịch giả bật; doanh thu mở khóa bản dịch khóa 90 ngày, Tip trực tiếp dùng ngay.", "ok"))
	elif status == TYPES.STATUS_WAITLISTED:
		col.add_child(UI.countdown(ENGINE.waitlist_label(application, state.now()), "Hết hạn tự xóa + hoàn đủ 200 INK"))
		var self_blocked: bool = state.is_self_application(application)
		col.add_child(UiKit.wrap("Kết quả đánh giá bên trên được giữ nguyên từ đợt tuyển trước. Cọc 200 INK nằm trong ESCROW; chọn người này sẽ chốt trừ đúng một lần, không trừ thêm ví tác giả.", 7, UiKit.INK_2))
		var select_wait := UiKit.button("Chọn từ hàng chờ · chốt 200 INK ESCROW", true, 10)
		select_wait.custom_minimum_size = Vector2(0, 36)
		select_wait.disabled = accepted_here or self_blocked
		select_wait.pressed.connect(func() -> void: screen.confirm_accept(str(application.get("id", ""))))
		col.add_child(select_wait)
		if self_blocked:
			col.add_child(UiKit.wrap(TYPES.SELF_TRANSLATION_MESSAGE, 7, UiKit.WARN_INK))
		elif accepted_here:
			col.add_child(UiKit.wrap("Ngôn ngữ này đã có 1 dịch giả được nhận nên nút chọn từ hàng chờ đã khóa.", 7, UiKit.MUTED))
	elif status == TYPES.STATUS_EXPIRED:
		col.add_child(UI.status_pill("Hết 30 ngày · đã xóa khỏi hàng chờ", "locked"))
	else:
		var accept := UiKit.button("Chấp nhận dịch giả · dùng %s INK" % UiKit.token(TYPES.APPLICANT_STAKE_INK), true, 10)
		accept.custom_minimum_size = Vector2(0, 36)
		accept.disabled = accepted_here
		accept.pressed.connect(func() -> void: screen.confirm_accept(str(application.get("id", ""))))
		col.add_child(accept)
		if accepted_here:
			col.add_child(UiKit.wrap("Ngôn ngữ này đã có 1 dịch giả được nhận nên nút Chấp nhận đã khóa.", 7, UiKit.MUTED))
	return card


static func review_panel(app: Control, state: ComicState, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var intro := UI.card(Vector4(13, 11, 13, 11), UITokens.SURFACE_ALT)
	var intro_col := VBoxContainer.new()
	intro_col.add_theme_constant_override("separation", 5)
	intro.add_child(intro_col)
	intro_col.add_child(UI.card_title("Chốt tối đa 1 dịch giả / ngôn ngữ", "100% ĐỘC QUYỀN", UiKit.ACCENT))
	intro_col.add_child(UiKit.wrap("Bảng thống kê do Trung tâm Đánh giá tổng hợp từ 5 người chấm bản ngữ. Khi bạn chấp nhận một ứng viên: người đó mất vĩnh viễn 200 INK cọc, các ứng viên còn lại của cùng ngôn ngữ vào hàng chờ 30 ngày và được hoàn đủ 200 INK khi hết hạn.", 9, UiKit.INK_2))
	box.add_child(intro)

	var groups: Dictionary = {}
	for application in state.applications:
		var key := "%s|%s" % [str(application.get("story_id", "")), str(application.get("language", ""))]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(application)
	if groups.is_empty():
		box.add_child(UI.empty_state("Chưa có ứng viên", "Bài test 10 ảnh sẽ xuất hiện ở đây sau khi dịch giả nộp và hội đồng bản ngữ chấm xong."))
	else:
		var keys := groups.keys()
		keys.sort()
		for key in keys:
			var rows: Array = groups[key]
			var sample: Dictionary = rows[0]
			var story_id := str(sample.get("story_id", ""))
			var language := str(sample.get("language", ""))
			var story: Dictionary = state.comic(story_id)
			var accepted := state.accepted_name(story_id, language)
			var card := UI.card(Vector4(13, 11, 13, 11))
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 7)
			card.add_child(col)
			var head := HBoxContainer.new()
			head.add_theme_constant_override("separation", 6)
			head.add_child(UiKit.badge(MARKET.language_short(language).to_upper(), UiKit.ACCENT, UiKit.ACCENT_SOFT))
			var title := UiKit.label(str(sample.get("story_title", "")), 12, UiKit.INK, true)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			head.add_child(title)
			head.add_child(UiKit.badge("1/1 DỊCH GIẢ", UiKit.OK if not accepted.is_empty() else UiKit.MUTED, UiKit.OK_SOFT if not accepted.is_empty() else UiKit.PAPER_DEEP))
			col.add_child(head)
			var own_story := str(story.get("author_id", "")) == str(app.store.current_author_account_id())
			own_story = own_story or str(story.get("author", "")) == state.current_author_name()
			if not own_story:
				col.add_child(UI.notice("Mô phỏng quyền tác giả: truyện này thuộc %s. Trong ứng dụng thật, chỉ tác giả sở hữu truyện mới được bấm Chấp nhận." % str(story.get("author", sample.get("author", ""))), "info"))
			var candidates := state.candidates(story_id, language)
			var decided: Array = []
			var waitlisted: Array = []
			for application in rows:
				var row_status := str(application.get("status", ""))
				if row_status == TYPES.STATUS_WAITLISTED and int(application.get("waitlist_until", 0)) > state.now():
					waitlisted.append(application)
				elif row_status != TYPES.STATUS_APPLIED:
					decided.append(application)
			var summary := state.waitlist_summary(story_id, language)
			if bool(summary.get("requires_new_job", false)):
				col.add_child(UI.notice(str(summary.get("message", "")), "warn"))
				var new_job := UiKit.button("Đăng tin tuyển mới · chọn đúng 10 ảnh", true, 9)
				new_job.pressed.connect(func() -> void:
					screen.select_comic(story_id, 1)
					screen.go("test")
				)
				col.add_child(new_job)
			elif candidates.is_empty() and waitlisted.is_empty():
				col.add_child(UiKit.wrap("Không còn ứng viên đang chờ chấp nhận cho ngôn ngữ này.", 8, UiKit.MUTED))
			for application in candidates:
				col.add_child(candidate_card(app, state, screen, application, not accepted.is_empty()))
			if not waitlisted.is_empty():
				col.add_child(UiKit.tracked("HÀNG CHỜ 30 NGÀY · GIỮ NGUYÊN ĐÁNH GIÁ", 7, UiKit.GOLD, 1))
				for application in waitlisted:
					col.add_child(candidate_card(app, state, screen, application, not accepted.is_empty()))
			for application in decided:
				col.add_child(candidate_card(app, state, screen, application, true))
			box.add_child(card)

	var cases := RECRUIT.author_quality_cases(app.store, app.store.creator_author)
	if not cases.is_empty():
		var case_card := UI.card(Vector4(13, 11, 13, 11), UITokens.WARNING_SOFT, UITokens.R_MD, UITokens.WARNING_LINE)
		var case_col := VBoxContainer.new()
		case_col.add_theme_constant_override("separation", 7)
		case_card.add_child(case_col)
		case_col.add_child(UI.card_title("Báo cáo chất lượng bản dịch", "%d CHỜ XỬ LÝ" % cases.size(), UiKit.WARN_INK))
		case_col.add_child(UiKit.wrap("Bản dịch bị báo dịch máy / sơ sài / lệch nghĩa. Không hoàn tiền mở chương cho độc giả; bạn chọn giữ lại kèm cảnh cáo hoặc chấm dứt hợp đồng.", 8, UiKit.INK_2))
		for item in cases:
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			row.add_child(UiKit.label("%s · %s · chương %d" % [str(item.get("story_title", "")), str(item.get("translator", "")), int(item.get("chapter_index", 1))], 9, UiKit.INK, true))
			row.add_child(UiKit.wrap(str(item.get("note", "")), 8, UiKit.INK_2))
			row.add_child(UiKit.label("Người báo: %s · không hoàn tiền mở chương" % str(item.get("reporter", "")), 7, UiKit.MUTED))
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 6)
			var keep := UiKit.button("Giữ lại + cảnh cáo", false, 9)
			keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			keep.pressed.connect(func() -> void: screen.quality_decision(str(item.get("id", "")), false))
			actions.add_child(keep)
			var stop := UiKit.button("Chấm dứt hợp đồng", true, 9)
			stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stop.pressed.connect(func() -> void: screen.quality_decision(str(item.get("id", "")), true))
			actions.add_child(stop)
			row.add_child(actions)
			case_col.add_child(row)
		box.add_child(case_card)
	box.add_child(UI.rule_note("Ứng viên mẫu không giữ cọc thật, nên khấu trừ hiển thị 0 INK. Khi chính bạn nộp bài và được nhận, khoản 200 INK trong ESCROW sẽ bị khấu trừ thật trên ví.", "info"))
	return box

static func day_label(unix_seconds: int) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(unix_seconds)
	return "%02d/%02d/%04d" % [int(d.get("day", 1)), int(d.get("month", 1)), int(d.get("year", 1970))]


static func stake_badge(app: Control, application: Dictionary) -> Control:
	var staked: bool = app.wallet_state.translator_application_stakes.has(str(application.get("id", ""))) or float(application.get("refunded_ink", 0.0)) > 0.0
	return UiKit.badge("CỌC THẬT 200 INK" if staked else "HỒ SƠ MẪU", UiKit.GOLD if staked else UiKit.MUTED, UiKit.WARN_BG if staked else UiKit.PAPER_DEEP)


static func _waitlist_row(app: Control, application: Dictionary, state: ComicState, removed: bool, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(str(application.get("pen_name", "Ứng viên")), 9, UiKit.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(name_label)
	head.add_child(stake_badge(app, application))
	box.add_child(head)
	var note := "%s · %s" % [str(application.get("story_title", "")), str(application.get("language_name", ""))]
	if removed:
		note += " · đã xóa khỏi hàng chờ %s" % day_label(int(application.get("refunded_at", 0)))
	else:
		note += " · còn %d ngày" % ENGINE.waitlist_days_left(application, state.now())
	box.add_child(UiKit.wrap(note, 7, UiKit.MUTED))
	var review: Dictionary = application.get("review", {})
	box.add_child(UiKit.label("Điểm %d · Sát nghĩa %d · Tự nhiên %d · Xưng hô %d · Không máy %d" % [state.overall_score(application), int(review.get("meaning", 0)), int(review.get("naturalness", 0)), int(review.get("voice", 0)), int(review.get("no_machine", 0))], 7, UiKit.INK_2))
	box.add_child(UiKit.wrap("Nhận xét giữ nguyên: %s" % str(application.get("note", "")), 7, UiKit.MUTED))
	var refund := float(application.get("refunded_ink", 0.0))
	var real_stake: bool = app.wallet_state.translator_application_stakes.has(str(application.get("id", ""))) or refund > 0.0
	var refund_text := ""
	if not real_stake:
		refund_text = "Không giữ cọc thật · hồ sơ mẫu"
	elif removed:
		refund_text = "Đã hoàn %s INK về số dư khả dụng" % UiKit.token(refund)
	else:
		refund_text = "Chờ hoàn 200 INK khi hết hạn"
	box.add_child(UiKit.label(refund_text, 7, UiKit.OK if refund > 0.0 else UiKit.MUTED))
	if not removed:
		var story_id := str(application.get("story_id", ""))
		var language := str(application.get("language", ""))
		var own_story := str(application.get("author", "")) == state.current_author_name()
		var accepted_here := not state.accepted_name(story_id, language).is_empty()
		var self_blocked := state.is_self_application(application)
		var select_wait := UiKit.button("Chọn dịch giả này từ hàng chờ", true, 9)
		select_wait.custom_minimum_size = Vector2(0, 34)
		select_wait.disabled = not own_story or accepted_here or self_blocked
		select_wait.pressed.connect(func() -> void: screen.confirm_accept(str(application.get("id", ""))))
		box.add_child(select_wait)
		if self_blocked:
			box.add_child(UiKit.wrap(TYPES.SELF_TRANSLATION_MESSAGE, 7, UiKit.WARN_INK))
		elif accepted_here:
			box.add_child(UiKit.wrap("Ngôn ngữ này đã có 1 dịch giả được nhận nên nút chọn đã khóa.", 7, UiKit.MUTED))
	return box

static func waitlist_tracker(app: Control, state: ComicState, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.add_child(economy_strip(app, state))

	var intro := UI.card(Vector4(14, 12, 14, 12))
	var intro_col := VBoxContainer.new()
	intro_col.add_theme_constant_override("separation", 6)
	intro.add_child(intro_col)
	intro_col.add_child(UI.card_title("Hàng chờ 30 ngày & hoàn cọc 200 INK", "TỰ ĐỘNG", UiKit.ACCENT))
	intro_col.add_child(UiKit.wrap("Mỗi ngôn ngữ của một bộ truyện tranh chỉ nhận 1 dịch giả. Ứng viên không được chọn vào hàng chờ 30 ngày; hết hạn hồ sơ tự xóa khỏi hàng chờ và hoàn đủ 200 INK về số dư khả dụng, ghi rõ trên Ví Pi & INK.", 9, UiKit.INK_2))
	intro_col.add_child(UI.rule_note("Không in thêm INK: khoản hoàn lấy đúng 200 INK đang giữ trong ESCROW. Hồ sơ mẫu không giữ cọc thật nên hiển thị hoàn 0 INK.", "gold"))
	box.add_child(intro)

	var my_card := UI.card(Vector4(13, 11, 13, 11), UITokens.SURFACE_ALT)
	var my_col := VBoxContainer.new()
	my_col.add_theme_constant_override("separation", 7)
	my_card.add_child(my_col)
	var my_rows: Array = state.my_applications()
	my_col.add_child(UI.card_title("Đơn của bạn", "%d HỒ SƠ" % my_rows.size(), UiKit.ACCENT))
	if my_rows.is_empty():
		my_col.add_child(UI.empty_state("Bạn chưa nộp bài test nào", "Vào tab Ứng tuyển, chọn đơn khớp chứng chỉ rồi nộp bản dịch 10 ảnh kèm cọc 200 INK.", "Mở danh sách đơn", func() -> void: screen.go("jobs")))
	else:
		for raw in my_rows:
			var application: Dictionary = raw
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			var head := HBoxContainer.new()
			head.add_theme_constant_override("separation", 6)
			head.add_child(UiKit.label(str(application.get("story_title", "")), 10, UiKit.INK, true))
			head.add_child(UiKit.spacer())
			head.add_child(stake_badge(app, application))
			row.add_child(head)
			var status := str(application.get("status", ""))
			row.add_child(UI.status_pill(ENGINE.status_label(application, state.now()), "ok" if status == TYPES.STATUS_ACCEPTED else ("warn" if status == TYPES.STATUS_WAITLISTED else ("locked" if status == TYPES.STATUS_EXPIRED else "info"))))
			row.add_child(UiKit.label("%s · %s · nộp %s" % [str(application.get("language_name", "")), str(application.get("pen_name", "")), day_label(int(application.get("applied_at", 0)))], 8, UiKit.MUTED))
			if status == TYPES.STATUS_WAITLISTED:
				var until := int(application.get("waitlist_until", 0))
				row.add_child(UI.countdown("Còn %d ngày" % ENGINE.waitlist_days_left(application, state.now()), "Hạn %s · quá hạn tự xóa + hoàn đủ 200 INK" % day_label(until)))
			elif status == TYPES.STATUS_ACCEPTED:
				row.add_child(UiKit.wrap("Đang giữ hợp đồng dịch độc quyền ngôn ngữ này. Cọc 200 INK đã khấu trừ hoàn tất; doanh thu mở khóa bản dịch khóa 90 ngày, Tip trực tiếp dùng ngay.", 8, UiKit.INK_2))
			elif status == TYPES.STATUS_EXPIRED:
				var refund_now := float(application.get("refunded_ink", 0.0))
				if refund_now > 0.0:
					row.add_child(UiKit.wrap("Đã xóa khỏi hàng chờ lúc %s · hoàn %s INK về số dư khả dụng." % [day_label(int(application.get("refunded_at", 0))), UiKit.token(refund_now)], 8, UiKit.OK))
				else:
					row.add_child(UiKit.wrap("Đã xóa khỏi hàng chờ lúc %s · hồ sơ mẫu không giữ cọc thật nên không có khoản hoàn." % day_label(int(application.get("refunded_at", 0))), 8, UiKit.MUTED))
			my_col.add_child(row)
	box.add_child(my_card)

	var active: Array = []
	var removed: Array = []
	for raw in state.waitlist_applications():
		var application: Dictionary = raw
		if str(application.get("status", "")) == TYPES.STATUS_EXPIRED:
			removed.append(application)
		else:
			active.append(application)
	var table := UI.card(Vector4(13, 11, 13, 11))
	var table_col := VBoxContainer.new()
	table_col.add_theme_constant_override("separation", 6)
	table.add_child(table_col)
	table_col.add_child(UI.card_title("Danh sách hàng chờ 30 ngày", "%d HỒ SƠ" % active.size(), UiKit.GOLD))
	if active.is_empty():
		var gaps: Array = []
		for post in state.own_posts():
			var gap := state.waitlist_summary(str(post.get("story_id", "")), str(post.get("target_language", "")))
			if bool(gap.get("requires_new_job", false)):
				gap["story_title"] = str(post.get("story_title", ""))
				gaps.append(gap)
		if gaps.is_empty():
			table_col.add_child(UiKit.wrap("Không có hồ sơ đang chờ. Hồ sơ hết hạn đã tự xóa khỏi hàng chờ và chuyển xuống lịch sử hoàn cọc bên dưới.", 8, UiKit.MUTED))
		else:
			for gap in gaps:
				table_col.add_child(UI.notice("Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới.", "warn"))
				var gap_title := str((gap as Dictionary).get("story_title", ""))
				var gap_story := str((gap as Dictionary).get("story_id", ""))
				table_col.add_child(UiKit.label("%s · %s" % [gap_title, MARKET.language_short(str((gap as Dictionary).get("language", "")))], 8, UiKit.MUTED))
				var new_job := UiKit.button("Đăng tin tuyển mới · chọn đúng 10 ảnh", true, 9)
				new_job.pressed.connect(func() -> void:
					screen.select_comic(gap_story, 1)
					screen.go("test")
				)
				table_col.add_child(new_job)
	else:
		for raw in active:
			var application: Dictionary = raw
			table_col.add_child(_waitlist_row(app, application, state, false, screen))
	if not removed.is_empty():
		table_col.add_child(UiKit.tracked("LỊCH SỬ TỰ ĐỘNG XÓA KHỎI HÀNG CHỜ", 7, UiKit.MUTED, 1))
		for raw in removed:
			var application: Dictionary = raw
			table_col.add_child(_waitlist_row(app, application, state, true, screen))
	box.add_child(table)
	var actions:= HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	actions.add_child(UI.tone_button("Tua +29 ngày · chưa hoàn", "info", func() -> void: screen.advance_days(29), 9))
	actions.add_child(UI.tone_button("Tua +1 ngày · chạm hạn", "warn", func() -> void: screen.advance_days(1), 9))
	actions.add_child(UI.tone_button("Quét hết hạn 30 ngày", "ok", func() -> void: screen.advance_days(30), 9))
	box.add_child(actions)

	var log_card := UI.card(Vector4(13, 11, 13, 11), UITokens.SURFACE_ALT)
	var log_col := VBoxContainer.new()
	log_col.add_theme_constant_override("separation", 5)
	log_card.add_child(log_col)
	log_col.add_child(UiKit.tracked("NHẬT KÝ HÀNG CHỜ & HOÀN CỌC", 7, UiKit.MUTED, 1))
	var logged := 0
	for raw in state.events:
		var event: Dictionary = raw
		if not (str(event.get("kind", "")) in ["waitlist", "expired", "accepted", "applied"]):
			continue
		log_col.add_child(UiKit.wrap("• %s · %s" % [day_label(int(event.get("at", 0))), str(event.get("label", ""))], 8, UiKit.INK_2))
		logged += 1
		if logged >= 8:
			break
	if logged == 0:
		log_col.add_child(UiKit.label("Chưa có sự kiện hàng chờ.", 8, UiKit.MUTED))
	box.add_child(log_card)
	return box

static func reader_view(app: Control, state: ComicState, screen: Control, story: Dictionary, chapter_index: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	if story.is_empty():
		box.add_child(UI.empty_state("Không tìm thấy truyện tranh", "Chọn một bộ truyện khác trong tab Trình đọc."))
		return box
	var story_id := str(story.get("id", ""))
	var web2 := StoryOriginEngine.is_web2_story(story)

	var hero := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(14, 12, 14, 12))
	var hero_col := VBoxContainer.new()
	hero_col.add_theme_constant_override("separation", 6)
	hero.add_child(hero_col)
	var hero_head := HBoxContainer.new()
	hero_head.add_theme_constant_override("separation", 6)
	hero_head.add_child(UiKit.badge("TRUYỆN TRANH", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	hero_head.add_child(UiKit.badge(PUBLISH_TYPES.origin_label(StoryOriginEngine.origin_of_story(story)), UiKit.CREAM, Color(1, 1, 1, 0.08)))
	hero_head.add_child(UiKit.spacer())
	hero_head.add_child(UiKit.label(str(story.get("status", "Đang ra")), 8, Color(0.96, 0.92, 0.85, 0.7)))
	hero_col.add_child(hero_head)
	hero_col.add_child(UiKit.wrap(str(story.get("title", "")), 21, UiKit.CREAM, true))
	hero_col.add_child(UiKit.label("Tác giả %s · %s" % [str(story.get("author", "")), str(story.get("genre", "Đời thường"))], 9, Color(0.96, 0.92, 0.85, 0.7)))
	var total_reads := int(app.read_stats.total_of(story_id))
	hero_col.add_child(UiKit.label("%s lượt đọc · %d chương" % [ReadStatsEngine.format_reads(total_reads), (story.get("chapters", []) as Array).size()], 9, UiKit.GOLD_BRIGHT))
	box.add_child(hero)

	box.add_child(StoryOriginComponents.source_card(story, false))

	var stats_card := UI.card(Vector4(13, 11, 13, 11))
	var stats_col := VBoxContainer.new()
	stats_col.add_theme_constant_override("separation", 7)
	stats_card.add_child(stats_col)
	var stats: Dictionary = app.read_stats.stats_for_story(story_id)
	var original_reads := int(stats.get("original_reads", 0))
	var breakdown: Dictionary = stats.get("translation_reads", {})
	stats_col.add_child(UI.card_title("Lượt đọc bộ truyện", "CHỐNG ĐẾM TRÙNG 120 GIÂY", UiKit.ACCENT))
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 8)
	stat_row.add_child(UI.stat(ReadStatsEngine.format_reads(total_reads), "Tổng lượt đọc", "brand", 18))
	stat_row.add_child(UI.stat(ReadStatsEngine.format_reads(original_reads), "Bản gốc tiếng Việt", "ok", 15))
	stat_row.add_child(UI.stat(str(breakdown.size()), "Bản dịch", "info", 15))
	stats_col.add_child(stat_row)
	for code in breakdown.keys():
		var reads := int(breakdown[code])
		stats_col.add_child(UiKit.label("Bản dịch %s · %s lượt đọc" % [ReadStatsTypes.language_label(str(code)), ReadStatsEngine.format_reads(reads)], 8, UiKit.MUTED))
	var read_btn := UiKit.button("Ghi 1 lượt đọc mới", false, 9)
	read_btn.custom_minimum_size = Vector2(0, 34)
	read_btn.pressed.connect(func() -> void: screen.record_read())
	stats_col.add_child(read_btn)
	stats_col.add_child(UI.rule_note("Tip trực tiếp dùng ngay. Doanh thu mở khóa bản dịch khóa 90 ngày. Lượt đọc không phát sinh INK thưởng.", "gold"))
	box.add_child(stats_card)

	var chapters: Array = story.get("chapters", [])
	var chapter_flow := HFlowContainer.new()
	chapter_flow.add_theme_constant_override("h_separation", 5)
	chapter_flow.add_theme_constant_override("v_separation", 5)
	for raw in chapters:
		var item: Dictionary = raw
		var idx := int(item.get("index", 1))
		var price := int(item.get("price", 0))
		var label := "Ch.%d · %s" % [idx, "Miễn phí" if price == 0 else "%s INK" % UiKit.token(float(price))]
		var chip := UiKit.chip(label, idx == chapter_index, 8)
		chip.pressed.connect(func() -> void: screen.select_reader_chapter(idx))
		chapter_flow.add_child(chip)
	box.add_child(chapter_flow)

	var chapter: Dictionary = state.chapter(story_id, chapter_index)
	var access: Dictionary = state.chapter_access(story_id, chapter_index)
	var chapter_card := UI.card(Vector4(13, 11, 13, 11), UITokens.SURFACE_ALT)
	var chapter_col := VBoxContainer.new()
	chapter_col.add_theme_constant_override("separation", 8)
	chapter_card.add_child(chapter_col)
	var chapter_head := HBoxContainer.new()
	chapter_head.add_theme_constant_override("separation", 6)
	chapter_head.add_child(UiKit.label(str(chapter.get("title", "Chương %d" % chapter_index)), 13, UiKit.INK, true))
	chapter_head.add_child(UiKit.spacer())
	var price_ink := float(chapter.get("price", 0))
	chapter_head.add_child(UiKit.badge("MIỄN PHÍ" if price_ink <= 0.0 else "%s INK" % UiKit.token(price_ink), UiKit.OK if price_ink <= 0.0 else UiKit.ACCENT, UiKit.OK_SOFT if price_ink <= 0.0 else UiKit.ACCENT_SOFT))
	chapter_col.add_child(chapter_head)
	if not bool(access.get("ok", false)):
		chapter_col.add_child(UI.notice("Chương đang khóa bằng INK. Mở khóa riêng chương này để đọc %d trang tiếp theo." % state.chapter_images(story_id, chapter_index).size(), "warn"))
		var open := UiKit.button("Mở khóa chương · %s INK" % UiKit.token(price_ink), true, 10)
		open.custom_minimum_size = Vector2(0, 38)
		open.pressed.connect(func() -> void: screen.unlock_chapter(chapter_index))
		chapter_col.add_child(open)
	else:
		var images: Array = state.chapter_images(story_id, chapter_index)
		for raw in images:
			var image: Dictionary = raw
			var row := ENGINE.validate_image(image, state.image_spec())
			var ratio := float(maxi(1, int(image.get("width", 1080)))) / float(maxi(1, int(image.get("height", 1620))))
			var page_height := clampf(268.0 / maxf(0.01, ratio), 150.0, 400.0)
			var page := UiKit.panel(tone_of(image), 10, UiKit.OK_SOFT.darkened(0.05) if bool(row.get("ok", false)) else UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
			page.custom_minimum_size = Vector2(0, page_height)
			var page_col := VBoxContainer.new()
			page_col.add_theme_constant_override("separation", 4)
			page.add_child(page_col)
			var page_head := HBoxContainer.new()
			page_head.add_theme_constant_override("separation", 6)
			page_head.add_child(UiKit.label(str(image.get("label", "Trang")), 12, UiKit.CREAM, true))
			page_head.add_child(UiKit.spacer())
			page_head.add_child(UiKit.badge("ĐẠT CHUẨN" if bool(row.get("ok", false)) else "SAI KÍCH THƯỚC", UiKit.CREAM, Color(1, 1, 1, 0.16)))
			page_col.add_child(page_head)
			var fill := Control.new()
			fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
			page_col.add_child(fill)
			page_col.add_child(UiKit.label(str(row.get("summary", "")), 8, Color(0.96, 0.92, 0.85, 0.82)))
			if not bool(row.get("ok", false)):
				page_col.add_child(UiKit.wrap(str(row.get("message", "")), 7, UiKit.CREAM))
			chapter_col.add_child(page)
		chapter_col.add_child(UI.rule_note("Ảnh hiển thị theo chuẩn %dpx, tỷ lệ hợp lý cho trình đọc truyện tranh. Ảnh sai kích thước được đánh dấu thay vì hiển thị mờ.", "info"))
	box.add_child(chapter_card)

	var report_card := UI.card(Vector4(13, 11, 13, 11))
	var report_col := VBoxContainer.new()
	report_col.add_theme_constant_override("separation", 7)
	report_card.add_child(report_col)
	report_col.add_child(UI.card_title("Tố cáo tách 2 luồng", "BẢN GỐC ≠ BẢN DỊCH", UiKit.ACCENT))
	if web2:
		report_col.add_child(UI.notice("Tác phẩm đã công khai nguồn Web2 minh bạch nên không áp dụng tố cáo bản quyền thông thường. Chỉ nhận vi phạm quy chuẩn nội dung hoặc khai man/mạo danh nguồn có bằng chứng.", "warn"))
	else:
		report_col.add_child(UiKit.wrap("Truyện Tự sáng tác có thể bị tố cáo vi phạm bản quyền / sao chép trái phép hoặc vi phạm quy chuẩn nội dung.", 8, UiKit.MUTED))
	var report_actions := HBoxContainer.new()
	report_actions.add_theme_constant_override("separation", 6)
	var origin_report := UiKit.button("Tố cáo bản gốc · cọc 20 INK", true, 9)
	origin_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	origin_report.pressed.connect(func() -> void: screen.open_report_sheet("origin"))
	report_actions.add_child(origin_report)
	var contract_rows: Array = state.accepted_languages(story_id)
	var translation_report := UiKit.button("Tố cáo bản dịch", false, 9)
	translation_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	translation_report.disabled = contract_rows.is_empty()
	if contract_rows.is_empty():
		translation_report.tooltip_text = "Chưa có hợp đồng dịch đang hiệu lực cho bộ truyện tranh này."
	translation_report.pressed.connect(func() -> void: screen.open_report_sheet("translation"))
	report_actions.add_child(translation_report)
	report_col.add_child(report_actions)
	report_col.add_child(UiKit.wrap("Luồng bản dịch độc lập: tố cáo dịch máy / sơ sài / lệch nghĩa không hoàn tiền mở chương (tôn trọng các chương trước) và gửi kết quả cho tác giả xem xét chấm dứt hợp đồng.", 8, UiKit.MUTED))
	box.add_child(report_card)
	return box

# ---------------------------------------------------------------- ngăn mô phỏng nhanh

static func simulator_groups(app: Control, state: ComicState, screen: Control) -> Array:
	var spec := state.image_spec()
	var check := state.upload_check()
	var story_id := str(screen.get("test_story_id"))
	var chapter_index := int(screen.get("test_chapter"))
	var ids: Array = selection_ids(state, story_id, chapter_index)
	var groups: Array = []

	groups.append({
		"title": "Chuẩn ảnh đăng truyện",
		"tag": "%d PX" % int(spec.get("target_width", 1080)),
		"note": "Ảnh phải rộng tối thiểu %dpx và không vượt %.0f MB. Thêm ảnh sai rồi sửa để thấy bộ chặn hoạt động." % [int(spec.get("min_width", 800)), float(spec.get("max_kb", 4096)) / 1024.0],
		"items": [
			{"label": "Thêm ảnh sai kích thước", "run": Callable(screen, "add_bad_image"), "tone": "danger"},
			{"label": "Sửa toàn bộ ảnh lỗi về chuẩn 1080px", "run": Callable(screen, "fix_upload")},
			{"label": "Kiểm tra ảnh · %s" % ("ĐẠT CHUẨN" if bool(check.get("ok", false)) else "CHƯA ĐẠT"), "run": Callable(screen, "check_upload")},
			{"label": "Nạp thử 5 Pi → 500 INK", "run": Callable(screen, "sim_deposit")},
			{"label": "Đăng truyện · ký quỹ 1.000 INK / 90 ngày", "run": Callable(screen, "publish_now"), "tone": "brand"}
		]
	})

	groups.append({
		"title": "Bài test dịch 10 ảnh · %s" % str(story_id).to_upper(),
		"tag": "%d/%d" % [ids.size(), TYPES.TEST_IMAGE_COUNT],
		"note": "Chọn 9 hoặc 11 ảnh bị chặn; chỉ đúng 10 ảnh hợp lệ của cùng một chương mới lưu và phát bài cho dịch giả.",
		"items": [
			{"label": "Chọn đủ 10 ảnh", "run": Callable(screen, "sim_select_count").bind(10)},
			{"label": "Thử chọn 9 ảnh", "run": Callable(screen, "sim_select_count").bind(9)},
			{"label": "Thử chọn 11 ảnh", "run": Callable(screen, "sim_select_count").bind(11), "tone": "danger"},
			{"label": "Lưu bài test đang chọn", "run": Callable(screen, "save_selection"), "tone": "brand"}
		]
	})

	var pairs: Array = state.active_pairs()
	var cert_items: Array = []
	for entry in [["en-vi", "Chứng chỉ EN → VI"], ["ja-vi", "Chứng chỉ JA → VI"], ["", "Bỏ chứng chỉ ACTIVE"]]:
		var code := str(entry[0])
		cert_items.append({
			"label": str(entry[1]),
			"run": Callable(screen, "sim_cert").bind(code),
			"active": pairs.has(code),
			"disabled": pairs.has(code) and pairs.size() == 1
		})
	groups.append({
		"title": "Chứng chỉ Dịch giả mô phỏng",
		"tag": state.cert_label(),
		"note": "Đổi chứng chỉ để kiểm tra bộ lọc khóa cứng theo ngôn ngữ và chặn tuyệt đối tự dịch truyện của chính mình.",
		"items": cert_items
	})

	groups.append({
		"title": "Tự dịch & chốt 1 dịch giả",
		"tag": "200 INK",
		"note": "Tự ứng tuyển vào truyện của mình bị chặn trước khi trừ 200 INK. Chấp nhận 1 người đẩy người còn lại vào hàng chờ 30 ngày.",
		"items": [
			{"label": "Thử tự ứng tuyển truyện của mình", "run": Callable(screen, "sim_self_apply"), "tone": "danger"},
			{"label": "Ứng tuyển truyện tác giả khác · cọc 200 INK", "run": Callable(screen, "sim_apply_other")},
			{"label": "Chấp nhận hồ sơ của bạn ở c1", "run": Callable(screen, "sim_accept_me_c1")},
			{"label": "Chấp nhận ứng viên mẫu ở c1", "run": Callable(screen, "sim_accept_competitor_c1")},
			{"label": "Tua +29 ngày · chưa hoàn cọc", "run": Callable(screen, "advance_days").bind(29)},
			{"label": "Tua +30 ngày · xóa hàng chờ + hoàn đủ 200 INK", "run": Callable(screen, "advance_days").bind(30), "tone": "warn"}
		]
	})

	groups.append({
		"title": "Lượt đọc & Đọc nhiều nhất",
		"tag": "KHÔNG INK",
		"note": "Tăng lượt đọc không phát sinh INK thưởng; bảng Đọc nhiều nhất nằm ngay dưới Top Stake ở Khám phá.",
		"items": [
			{"label": "+1.000 lượt đọc bản gốc", "run": Callable(screen, "sim_reads")},
			{"label": "Mở Khám phá › Top Stake › Đọc nhiều nhất", "run": Callable(screen, "sim_open_discover")}
		],
		"footer": {"label": "Đặt lại dữ liệu mẫu truyện tranh", "run": Callable(screen, "reset_demo"), "tone": "brand"}
	})
	return groups
