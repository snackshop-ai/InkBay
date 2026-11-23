class_name PublishStoryComponents
extends RefCounted

## Khối giao diện cho AuthorPublishStoryScreen: chọn định dạng, thông tin chung,
## nguồn minh bạch, nội dung rẽ nhánh NOVEL/COMIC, phát hành chương, số chương miễn phí, giá mở khóa và ký quỹ 1.000 INK.

const ENGINE = preload("res://scripts/publish_story_engine.gd")
const COMIC_TYPES = preload("res://scripts/comic_types.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")


static func field_label(text: String) -> Control:
	return UiKit.tracked(text.to_upper(), 7, UiKit.MUTED, 1)


static func line_edit(text: String, placeholder: String, on_change: Callable) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 12)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_color_override("caret_color", UiKit.ACCENT)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 11, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	if on_change.is_valid():
		input.text_changed.connect(on_change)
	return input


static func text_area(text: String, height: float, placeholder: String, on_change: Callable) -> TextEdit:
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
	if on_change.is_valid():
		area.text_changed.connect(on_change)
	return area


static func step_head(index: int, title: String, meta: String = "", tint: Color = UiKit.ACCENT) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var number := UiKit.panel(tint, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	number.custom_minimum_size = Vector2(22, 22)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := UiKit.label("%02d" % index, 8, UiKit.CREAM, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_child(label)
	row.add_child(number)
	var head := UiKit.label(title, 14, UiKit.INK, true)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	row.add_child(UiKit.spacer())
	if not meta.is_empty():
		var tag := UiKit.tracked(meta.to_upper(), 6, tint, 1)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
	return row


static func format_switcher(app: Control, screen: Control, draft: Dictionary) -> Control:
	var locked := ENGINE.format_locked(draft)
	var card := UI.card(Vector4(13, 11, 13, 12), UITokens.SURFACE)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(step_head(1, "Định dạng tác phẩm", "Bắt buộc"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_format_tile("NOVEL", "Truyện chữ", "Soạn chương, chọn số chương miễn phí & giá mở chương", str(draft.get("format", ENGINE.NOVEL)) == ENGINE.NOVEL, locked, screen))
	row.add_child(_format_tile("COMIC", "Truyện tranh", "Trang ảnh chuẩn 1080px, chọn chương miễn phí & giá mở chương", str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC, locked, screen))
	col.add_child(row)
	if locked:
		col.add_child(UI.notice("Định dạng đã bị khóa sau khi xuất bản: %s. Muốn đổi định dạng, hãy tạo tác phẩm mới." % ENGINE.format_label(str(draft.get("format", ENGINE.NOVEL))), "gold"))
	else:
		col.add_child(UI.rule_note("Định dạng được khóa cứng ngay sau khi xuất bản thành công.", "neutral"))
	return card


static func _format_tile(format: String, title: String, desc: String, active: bool, locked: bool, screen: Control) -> Control:
	var panel := UiKit.panel(UiKit.ACCENT_SOFT if active else UiKit.PAPER_2, 12, UiKit.ACCENT if active else UiKit.LINE, 1 if active else 1, Vector4(10, 9, 10, 9))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not locked else Control.CURSOR_FORBIDDEN
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph := UiKit.label("文" if format == ENGINE.NOVEL else "漫", 17, UiKit.ACCENT if active else UiKit.MUTED, true)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(glyph)
	head.add_child(UiKit.spacer())
	if active:
		var mark := UiKit.label("✓", 10, UiKit.ACCENT, true)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(mark)
	col.add_child(head)
	var name_label := UiKit.label(title, 12, UiKit.INK, true)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_label)
	var tag := UiKit.tracked(format, 6, UiKit.ACCENT if active else UiKit.MUTED, 1)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(tag)
	var body := UiKit.wrap(desc, 8, UiKit.MUTED)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body)
	panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			screen.set_format(format)
	)
	return panel


static func identity_panel(app: Control, screen: Control, draft: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(step_head(2, "Thông tin chung & thể loại", "Minh bạch"))
	col.add_child(_cover_block(app, screen, draft))
	col.add_child(field_label("Tên truyện · 3–120 ký tự"))
	col.add_child(line_edit(str(draft.get("title", "")), "Ví dụ: Ngọn Đèn Bên Cửa Sông", func(text: String) -> void:
		draft["title"] = text
	))
	col.add_child(field_label("Tóm tắt nội dung · tối thiểu 50 ký tự"))
	var synopsis_counter := UiKit.label("", 8, UiKit.MUTED)
	col.add_child(text_area(str(draft.get("synopsis", "")), 92, "Tóm tắt ngắn gọn để độc giả hiểu câu chuyện trước khi mở chương…", func(text: String) -> void:
		draft["synopsis"] = text
		var size := text.strip_edges().length()
		synopsis_counter.text = "%d ký tự · %s" % [size, "đạt" if size >= 50 else "còn thiếu %d" % (50 - size)]
		synopsis_counter.add_theme_color_override("font_color", UiKit.OK if size >= 50 else UiKit.WARN_INK)
	))
	var synopsis_size := str(draft.get("synopsis", "")).strip_edges().length()
	synopsis_counter.text = "%d ký tự · %s" % [synopsis_size, "đạt" if synopsis_size >= 50 else "còn thiếu %d" % (50 - synopsis_size)]
	synopsis_counter.add_theme_color_override("font_color", UiKit.OK if synopsis_size >= 50 else UiKit.WARN_INK)
	col.add_child(synopsis_counter)
	col.add_child(field_label("Thể loại chính · 8 thể loại chuẩn"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for genre in ENGINE.GENRES:
		var chip := UiKit.chip(str(genre), str(draft.get("genre", "")) == str(genre), 8)
		chip.custom_minimum_size = Vector2(0, 28)
		chip.pressed.connect(func() -> void: screen.set_genre(str(genre)))
		flow.add_child(chip)
	col.add_child(flow)
	return card


static func _cover_block(app: Control, screen: Control, draft: Dictionary) -> Control:
	var card := UI.card(Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label("Ảnh bìa truyện", 10, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("CHUẨN 2:3", UiKit.MUTED, UiKit.PAPER_DEEP))
	col.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_cover_preview(draft))
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation", 5)
	controls.add_child(UiKit.label("Bìa mẫu", 8, UiKit.MUTED))
	var presets := HFlowContainer.new()
	presets.add_theme_constant_override("h_separation", 4)
	presets.add_theme_constant_override("v_separation", 4)
	var active_preset := str(draft.get("cover_preset_id", "harbor"))
	var custom_cover := not str(draft.get("cover_url", "")).strip_edges().is_empty()
	for raw in AuthorStoriesData.COVER_PRESETS:
		var preset: Dictionary = raw
		var preset_id := str(preset.get("id", ""))
		var chip := UiKit.chip(str(preset.get("label", "")), not custom_cover and active_preset == preset_id, 8)
		chip.custom_minimum_size = Vector2(0, 27)
		chip.pressed.connect(func() -> void: screen.set_cover_preset(preset_id))
		presets.add_child(chip)
	controls.add_child(presets)
	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 5)
	var url := line_edit(str(draft.get("cover_url", "")), "Dán URL https://… hoặc chọn ảnh từ máy", func(text: String) -> void: draft["cover_url"] = text.strip_edges())
	url.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url.custom_minimum_size = Vector2(0, 36)
	url.focus_exited.connect(func() -> void:
		if url.text.strip_edges().begins_with("https://"):
			_check_cover_url(app, screen, draft, url.text, url)
		else:
			screen.refresh()
	)
	url_row.add_child(url)
	var pick := UiKit.ghost_button("Chọn ảnh", 8)
	pick.custom_minimum_size = Vector2(88, 36)
	url_row.add_child(pick)
	controls.add_child(url_row)
	var note := UiKit.label("%s · bắt buộc tỉ lệ 2:3, tối thiểu 400×600 px." % ENGINE.cover_label(draft), 7, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(note)
	row.add_child(controls)
	col.add_child(row)
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.png ; PNG", "*.jpg, *.jpeg ; JPEG", "*.webp ; WebP"])
	screen.add_child(dialog)
	dialog.file_selected.connect(func(path: String) -> void:
		var imported := _import_cover_image(path)
		if not bool(imported.get("ok", false)):
			app.toast(str(imported.get("message", "Không đọc được ảnh bìa.")))
			return
		draft["cover_url"] = str(imported.get("path", ""))
		if bool(imported.get("cropped", false)):
			app.toast(str(imported.get("message", "Đã cắt giữa ảnh bìa về đúng chuẩn 2:3.")))
		else:
			app.toast("Đã thêm ảnh bìa · đạt chuẩn 2:3.")
		screen.refresh()
	)
	pick.pressed.connect(func() -> void: dialog.popup_centered_ratio(0.72))
	return card


static func _cover_preview(draft: Dictionary) -> Control:
	var preset: Dictionary = AuthorStoriesData.cover_preset(str(draft.get("cover_preset_id", "harbor")))
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(78, 117)
	preview.clip_contents = true
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 5, UiKit.LINE, 1, Vector4(0, 0, 0, 0)))
	preview.add_child(frame)
	var title := str(draft.get("title", "")).strip_edges()
	var cover := Cover.new()
	cover.custom_minimum_size = Vector2(78, 117)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.setup({
		"title": title,
		"cover_url": str(draft.get("cover_url", "")),
		"cover_preset_id": str(draft.get("cover_preset_id", "harbor")),
		"c1": str(preset.get("top", "#637d78")),
		"c2": str(preset.get("bottom", "#1a2b2a")),
		"glyph": title.substr(0, 1).to_upper() if not title.is_empty() else str(preset.get("glyph", "N"))
	}, 22, 8, false)
	preview.add_child(cover)
	return preview


static func _import_cover_image(source_path: String) -> Dictionary:
	var image := Image.new()
	if image.load(source_path) != OK:
		return {"ok": false, "code": "cover_load", "message": "Không đọc được ảnh này. Hãy chọn PNG, JPEG hoặc WebP."}
	var decision := ENGINE.cover_resolve(image.get_width(), image.get_height())
	if not bool(decision.get("ok", false)):
		return {"ok": false, "code": str(decision.get("code", "")), "ratio": str(decision.get("ratio", "")), "message": str(decision.get("message", ""))}
	var cropped := bool(decision.get("cropped", false))
	if cropped:
		image = ENGINE.crop_to_cover_ratio(image)
	var directory := ProjectSettings.globalize_path("user://author_covers")
	var dir_error := DirAccess.make_dir_recursive_absolute(directory)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		return {"ok": false, "code": "cover_save", "message": "Không thể lưu ảnh bìa vào thư viện cục bộ."}
	var destination := "user://author_covers/cover_%d.png" % Time.get_ticks_usec()
	if image.save_png(destination) != OK:
		return {"ok": false, "code": "cover_save", "message": "Không thể lưu ảnh bìa đã chọn."}
	return {"ok": true, "path": destination, "cropped": cropped, "ratio": str(decision.get("ratio", "")), "message": str(decision.get("message", ""))}


static func _check_cover_url(app: Control, screen: Control, draft: Dictionary, raw_url: String, field: LineEdit) -> void:
	var link := raw_url.strip_edges()
	if not link.begins_with("https://"):
		return
	var request := HTTPRequest.new()
	request.timeout = 10.0
	screen.add_child(request)
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			app.toast("Không tải được ảnh bìa từ URL này. Hãy chọn ảnh từ máy.")
			return
		var image := Image.new()
		var error := image.load_png_from_buffer(body)
		if error != OK:
			error = image.load_jpg_from_buffer(body)
		if error != OK:
			error = image.load_webp_from_buffer(body)
		if error != OK:
			draft["cover_url"] = ""
			field.text = ""
			screen.refresh()
			app.toast("Link này không phải ảnh PNG, JPEG hoặc WebP.")
			return
		var decision := ENGINE.cover_resolve(image.get_width(), image.get_height())
		if not bool(decision.get("ok", false)):
			draft["cover_url"] = ""
			field.text = ""
			screen.refresh()
			app.toast(str(decision.get("message", "Ảnh bìa không đạt chuẩn 2:3.")))
			return
		screen.refresh()
		if bool(decision.get("cropped", false)):
			app.toast(str(decision.get("message", "")) + " Khung hiển thị 2:3 sẽ cắt giữa.")
		else:
			app.toast("Ảnh bìa đạt chuẩn 2:3.")
	)
	request.request(link)


static func origin_panel(app: Control, screen: Control, draft: Dictionary) -> Control:
	var origin := PUBLISH_TYPES.normalize_origin(draft.get("origin", ENGINE.ORIGINAL))
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(step_head(3, "Nguồn gốc tác phẩm", "Công khai"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_origin_chip("Tự sáng tác", origin == ENGINE.ORIGINAL, func() -> void: screen.set_origin(ENGINE.ORIGINAL)))
	row.add_child(_origin_chip("Lấy nguồn từ Web2", origin == ENGINE.WEB2, func() -> void: screen.set_origin(ENGINE.WEB2)))
	col.add_child(row)
	if origin == ENGINE.ORIGINAL:
		col.add_child(UI.notice("Nhãn Tự sáng tác: mở đầy đủ luồng tố cáo bản quyền/sao chép và vi phạm quy chuẩn nội dung.", "info"))
	else:
		var source: Dictionary = draft.get("web2", {}) if typeof(draft.get("web2", {})) == TYPE_DICTIONARY else {}
		col.add_child(UI.notice("Khối Minh Bạch Nguồn Gốc hiển thị công khai ở đầu trang truyện. Tác phẩm Nguồn Web2 không áp dụng tố cáo bản quyền thông thường; chỉ nhận tố cáo quy chuẩn nội dung hoặc khai man/mạo danh nguồn.", "gold"))
		col.add_child(field_label("Tên nền tảng / trang Web2 gốc · bắt buộc"))
		col.add_child(line_edit(str(source.get("platform", "")), "Ví dụ: Wattpad", func(text: String) -> void: source["platform"] = text))
		col.add_child(field_label("Đường dẫn gốc trên Web2 · bắt buộc, đúng định dạng URL"))
		col.add_child(line_edit(str(source.get("url", "")), "https://www.wattpad.com/story/…", func(text: String) -> void: source["url"] = text))
		col.add_child(field_label("Tên tác giả gốc / bút danh trên Web2 · bắt buộc"))
		col.add_child(line_edit(str(source.get("original_author", "")), "Ví dụ: Lam Vũ", func(text: String) -> void: source["original_author"] = text))
		col.add_child(field_label("Tình trạng quyền đăng · bắt buộc"))
		var rights_flow := HFlowContainer.new()
		rights_flow.add_theme_constant_override("h_separation", 5)
		rights_flow.add_theme_constant_override("v_separation", 5)
		for status in PUBLISH_TYPES.WEB2_RIGHTS_STATUSES:
			var chip := UiKit.chip(str(status), str(source.get("rights_status", "")) == str(status), 7)
			chip.custom_minimum_size = Vector2(0, 27)
			chip.pressed.connect(func() -> void: screen.set_rights_status(str(status)))
			rights_flow.add_child(chip)
		col.add_child(rights_flow)
		col.add_child(field_label("Ghi chú đối chiếu cho độc giả · tùy chọn"))
		col.add_child(text_area(str(source.get("transparency_note", "")), 64, "Ví dụ: Chỉ đăng lại chương 1–12; chương sau cập nhật theo lịch tác giả gốc.", func(text: String) -> void: source["transparency_note"] = text))
		var error := AuthorPublishEngine.validate_publish_source(origin, source, str(draft.get("web2_code", "")))
		var has_input := not str(source.get("platform", "")).strip_edges().is_empty() or not str(source.get("url", "")).strip_edges().is_empty()
		if not error.is_empty() and has_input:
			col.add_child(UI.notice(error, "warn"))
		elif error.is_empty():
			col.add_child(UI.notice("Khối nguồn Web2 hợp lệ và sẽ hiển thị công khai cho độc giả.", "ok"))
		draft["web2"] = source
	return card


static func _origin_chip(text: String, active: bool, callback: Callable) -> Control:
	var chip := UiKit.chip(text, active, 9)
	chip.custom_minimum_size = Vector2(0, 32)
	chip.pressed.connect(callback)
	return chip
static func novel_panel(app: Control, screen: Control, draft: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(step_head(4, "Phát hành chương & giá mở khóa", "Truyện chữ"))
	col.add_child(field_label("Tiêu đề chương đầu"))
	col.add_child(line_edit(str(draft.get("chapter_title", "")), "Chương 1: Mở đầu", func(text: String) -> void: draft["chapter_title"] = text))
	col.add_child(field_label("Nội dung chương · tối thiểu 80 ký tự"))
	var count_label := UiKit.label("", 8, UiKit.MUTED)
	col.add_child(text_area(str(draft.get("chapter_body", "")), 180, "Viết hoặc dán nội dung chương đầu…", func(text: String) -> void:
		draft["chapter_body"] = text
		count_label.text = "%s từ · %s ký tự" % [UiKit.token(float(ENGINE.word_count(text))), UiKit.token(float(text.strip_edges().length()))]
	))
	var body := str(draft.get("chapter_body", ""))
	count_label.text = "%s từ · %s ký tự" % [UiKit.token(float(ENGINE.word_count(body))), UiKit.token(float(body.strip_edges().length()))]
	col.add_child(count_label)
	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(_chapter_pricing_block(draft, screen))
	col.add_child(UI.rule_note("Chương đã phát hành hiển thị ngay trên trang truyện. Độc giả đọc miễn phí đúng số chương đầu; từ chương tiếp theo trả INK để mở khóa.", "neutral"))
	return card


static func _chapter_pricing_block(draft: Dictionary, screen: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	var free_count := maxi(0, int(draft.get("free_chapters_count", 0)))
	box.add_child(field_label("Số chương miễn phí đầu truyện"))
	var free_row := HFlowContainer.new()
	free_row.add_theme_constant_override("h_separation", 5)
	free_row.add_theme_constant_override("v_separation", 5)
	var chips: Array = []
	for raw in [0, 3, 5, 10]:
		var count := int(raw)
		var free_chip := UiKit.chip("%d chương" % count, free_count == count, 8)
		free_chip.custom_minimum_size = Vector2(0, 28)
		free_chip.pressed.connect(func() -> void: screen.set_free_chapters(count))
		chips.append([free_chip, count])
		free_row.add_child(free_chip)
	var free_input := line_edit(str(free_count), "Khác", Callable())
	free_input.custom_minimum_size = Vector2(84, 34)
	free_row.add_child(free_input)
	var free_unit := UiKit.label("chương", 8, UiKit.MUTED)
	free_unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	free_row.add_child(free_unit)
	box.add_child(free_row)
	box.add_child(field_label("Giá mở chương · INK · 100 INK = 1 Pi"))
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 7)
	var price_value := maxi(0, int(round(float(draft.get("chapter_price_ink", 0.0)))))
	var price_input := line_edit(str(price_value), "0", Callable())
	price_input.custom_minimum_size = Vector2(96, 36)
	price_row.add_child(price_input)
	var ink_tag := UiKit.label("INK / chương", 8, UiKit.MUTED)
	ink_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_row.add_child(ink_tag)
	price_row.add_child(UiKit.spacer())
	var pi_label := UiKit.label("= %s Pi" % MobileUi.pi_text(float(price_value) / 100.0), 9, UiKit.GOLD, true)
	pi_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_row.add_child(pi_label)
	box.add_child(price_row)
	var hint := UiKit.wrap(_pricing_hint_text(draft), 8, UiKit.MUTED)
	box.add_child(hint)
	free_input.text_changed.connect(func(text: String) -> void:
		var clean := text.strip_edges()
		if not clean.is_valid_int():
			return
		var value := maxi(0, clean.to_int())
		draft["free_chapters_count"] = value
		for entry in chips:
			UiKit.set_chip_state(entry[0], value == int(entry[1]))
		hint.text = _pricing_hint_text(draft)
	)
	price_input.text_changed.connect(func(text: String) -> void:
		var clean := text.strip_edges()
		if not clean.is_valid_int():
			return
		var value := maxi(0, clean.to_int())
		draft["chapter_price_ink"] = value
		pi_label.text = "= %s Pi" % MobileUi.pi_text(float(value) / 100.0)
		hint.text = _pricing_hint_text(draft)
	)
	free_input.focus_exited.connect(func() -> void: screen.refresh())
	price_input.focus_exited.connect(func() -> void: screen.refresh())
	return box


static func _pricing_hint_text(draft: Dictionary) -> String:
	var free_count := maxi(0, int(draft.get("free_chapters_count", 0)))
	var price := maxf(0.0, float(draft.get("chapter_price_ink", 0.0)))
	if price <= 0.0:
		return "Toàn bộ chương miễn phí đọc. Tip trực tiếp dùng ngay; không phát sinh INK thưởng."
	if free_count <= 0:
		return "Không có chương miễn phí: chương 1 mở khóa với %s. Tip dùng ngay; doanh thu mở khóa bản dịch khóa 90 ngày." % ENGINE.price_label(price)
	if free_count == 1:
		return "Chương 1 miễn phí; từ chương 2 mở với %s. Tip dùng ngay; doanh thu mở khóa bản dịch khóa 90 ngày." % ENGINE.price_label(price)
	return "Chương 1–%d miễn phí; từ chương %d mở với %s. Tip dùng ngay; doanh thu mở khóa bản dịch khóa 90 ngày." % [free_count, free_count + 1, ENGINE.price_label(price)]

static func comic_panel(app: Control, screen: Control, draft: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(step_head(4, "Trang ảnh & phát hành chương", "Truyện tranh"))
	var spec := UiKit.panel(UiKit.PINE, 11, Color("#536b5c"), 1, Vector4(11, 9, 11, 9))
	var spec_col := VBoxContainer.new()
	spec_col.add_theme_constant_override("separation", 4)
	spec.add_child(spec_col)
	spec_col.add_child(UiKit.label("Chuẩn kích thước ảnh của ứng dụng", 10, UiKit.CREAM, true))
	for i in range(3):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiKit.label("◆", 7, UiKit.GOLD_BRIGHT))
		line.add_child(UiKit.wrap(str(COMIC_TYPES.spec_line(i)), 8, Color(0.96, 0.92, 0.85, 0.82)))
		spec_col.add_child(line)
	col.add_child(spec)

	var images: Array = draft.get("comic_images", [])
	var check: Dictionary = COMIC_ENGINE.validate_images(images)
	var check_message := str(check.get("message", "")).strip_edges()
	if check_message.is_empty():
		check_message = "%d/%d ảnh đạt chuẩn kích thước của ứng dụng." % [int(check.get("passed_count", 0)), images.size()]
	col.add_child(UI.notice(check_message, "ok" if bool(check.get("ok", false)) else "warn"))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label("%d trang ảnh" % images.size(), 9, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("%d ĐẠT" % int(check.get("passed_count", 0)), UiKit.OK, UiKit.OK_SOFT))
	if int(check.get("failed_count", 0)) > 0:
		head.add_child(UiKit.badge("%d LỖI" % int(check.get("failed_count", 0)), UiKit.ACCENT_DARK, UiKit.ACCENT_SOFT))
	col.add_child(head)
	for row in check.get("rows", []):
		col.add_child(_image_row(row, screen))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var add_ok := UiKit.ghost_button("+ Ảnh mẫu", 8)
	add_ok.custom_minimum_size = Vector2(0, 30)
	add_ok.pressed.connect(func() -> void: screen.add_sample_image())
	actions.add_child(add_ok)
	var add_bad := UiKit.ghost_button("+ Ảnh sai", 8)
	add_bad.custom_minimum_size = Vector2(0, 30)
	add_bad.add_theme_color_override("font_color", UiKit.ACCENT_DARK)
	add_bad.pressed.connect(func() -> void: screen.add_bad_image())
	actions.add_child(add_bad)
	var fix := UiKit.ghost_button("Sửa ảnh lỗi", 8)
	fix.custom_minimum_size = Vector2(0, 30)
	fix.pressed.connect(func() -> void: screen.fix_images())
	actions.add_child(fix)
	col.add_child(actions)

	col.add_child(UiKit.vline(1, UiKit.LINE))
	col.add_child(field_label("Tiêu đề chương 1"))
	col.add_child(line_edit(str(draft.get("comic_chapter_title", "Chương 1")), "Chương 1: Mở đầu", func(text: String) -> void: draft["comic_chapter_title"] = text))
	col.add_child(_chapter_pricing_block(draft, screen))
	col.add_child(UI.rule_note("Ảnh lỗi chuẩn sẽ chặn xuất bản. Chương 1 dùng đúng số chương miễn phí và giá mở khóa bên trên.", "neutral"))
	return card


static func _image_row(row: Dictionary, screen: Control) -> Control:
	var ok := bool(row.get("ok", false))
	var panel := UiKit.panel(UiKit.OK_SOFT if ok else UiKit.ACCENT_SOFT, 9, UITokens.POSITIVE_LINE if ok else UITokens.DANGER_LINE, 1, Vector4(8, 6, 8, 6))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	panel.add_child(line)
	var tone := UiKit.panel(_tone_from_label(str(row.get("label", ""))), 5, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	tone.custom_minimum_size = Vector2(26, 34)
	tone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(tone)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 1)
	line.add_child(body)
	body.add_child(UiKit.label(str(row.get("label", "Ảnh")), 9, UiKit.INK, true))
	var detail := "%d×%d · %s KB · %s" % [int(row.get("width", 0)), int(row.get("height", 0)), UiKit.token(float(row.get("size_kb", 0.0))), str(row.get("format", ""))]
	body.add_child(UiKit.label(detail, 7, UiKit.MUTED))
	if not ok:
		body.add_child(UiKit.wrap("Cần ≥ %dpx rộng, ≥ %dpx cao, tỉ lệ %.2f–%.2f, ≤ %s KB. %s" % [
			int(COMIC_TYPES.SPEC_MIN_WIDTH), int(COMIC_TYPES.SPEC_MIN_HEIGHT), COMIC_TYPES.SPEC_RATIO_MIN, COMIC_TYPES.SPEC_RATIO_MAX,
			UiKit.token(COMIC_TYPES.SPEC_MAX_KB), "; ".join(PackedStringArray(row.get("problems", [])))
		], 7, UiKit.ACCENT_DARK))
	var badge := UiKit.badge("ĐẠT CHUẨN" if ok else "SAI KÍCH THƯỚC", UiKit.OK if ok else UiKit.ACCENT_DARK, Color(1, 1, 1, 0.6))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(badge)
	return panel


static func _tone_from_label(label: String) -> Color:
	var digits := ""
	for i in range(label.length()):
		var ch := label.substr(i, 1)
		if ch.to_int() > 0 or ch == "0":
			digits += ch
	var index := absi(digits.to_int()) % 6
	var tones := [Color("#6f5844"), Color("#7a6350"), Color("#5f6f66"), Color("#8a6a52"), Color("#6a5a72"), Color("#7d6448")]
	return tones[index]


static func escrow_panel(app: Control, screen: Control, draft: Dictionary) -> Control:
	var card := UI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(step_head(5, "Xác nhận & ký quỹ 90 ngày", "Bước cuối"))
	var summary := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var summary_col := VBoxContainer.new()
	summary_col.add_theme_constant_override("separation", 5)
	summary.add_child(summary_col)
	for row in ENGINE.summary_rows(draft):
		summary_col.add_child(_summary_line(str(row[0]), str(row[1])))
	col.add_child(summary)
	var preview := ENGINE.escrow_preview(float(app.wallet_state.available_leaf))
	var available_now := float(preview.get("available_ink", 0.0))
	var shortfall_now := float(preview.get("shortfall_ink", 0.0))
	if shortfall_now > 0.0:
		summary_col.add_child(_summary_line("Số dư khả dụng", "%s INK · thiếu %s INK" % [UiKit.token(available_now), UiKit.token(shortfall_now)]))
	else:
		summary_col.add_child(_summary_line("Số dư khả dụng", "%s INK · còn %s INK sau cọc" % [UiKit.token(available_now), UiKit.token(float(preview.get("after_ink", 0.0)))]))
	var wallet_note := "Ký quỹ %s INK (= %s Pi) trong %d ngày. Sạch vi phạm → hoàn đủ %s INK vào %s." % [
		UiKit.token(ENGINE.ESCROW_INK), MobileUi.pi_text(float(preview.get("deposit_pi", 10.0))), ENGINE.ESCROW_DAYS,
		UiKit.token(ENGINE.ESCROW_INK), str(preview.get("due_label", ""))
	]
	col.add_child(UI.notice(wallet_note, "info"))
	if float(preview.get("shortfall_ink", 0.0)) > 0.0:
		var short_row := HBoxContainer.new()
		short_row.add_theme_constant_override("separation", 6)
		short_row.add_child(UiKit.wrap("Thiếu %s INK để đủ ký quỹ. Nạp thêm Pi hoặc dùng dữ liệu mô phỏng." % UiKit.token(float(preview.get("shortfall_ink", 0.0))), 8, UiKit.WARN_INK))
		var deposit := UiKit.ghost_button("Nạp 5 Pi", 8)
		deposit.custom_minimum_size = Vector2(0, 28)
		deposit.pressed.connect(func() -> void: screen.sim_deposit())
		short_row.add_child(deposit)
		col.add_child(short_row)
	var confirm := CheckBox.new()
	confirm.text = "Tôi xác nhận quyền đăng, nguồn gốc đã khai báo và quy tắc ký quỹ 90 ngày."
	confirm.button_pressed = bool(draft.get("rights_confirmed", false))
	confirm.add_theme_font_override("font", UiKit.ui_font())
	confirm.add_theme_font_size_override("font_size", 9)
	confirm.add_theme_color_override("font_color", UiKit.INK_2)
	confirm.toggled.connect(func(pressed: bool) -> void: draft["rights_confirmed"] = pressed)
	col.add_child(confirm)
	var check := ENGINE.validate(draft, float(app.wallet_state.available_leaf))
	if not bool(check.get("ok", false)):
		col.add_child(UI.notice(str(check.get("message", "")), "warn"))
	col.add_child(UiKit.wrap("Xuất bản sẽ bật huy hiệu Tác giả và khóa quyền bỏ phiếu kiểm duyệt của bạn.", 8, UiKit.MUTED))
	var publish := UiKit.button("Xuất bản & Ký quỹ %s INK (%d ngày)" % [UiKit.token(ENGINE.ESCROW_INK), ENGINE.ESCROW_DAYS], true, 11)
	publish.custom_minimum_size = Vector2(0, 44)
	publish.disabled = bool(ENGINE.format_locked(draft))
	publish.pressed.connect(func() -> void: screen.publish_now())
	col.add_child(publish)
	col.add_child(UiKit.wrap(ENGINE.ECONOMY_NOTE, 8, UiKit.MUTED))
	return card


static func _summary_line(label_text: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var left := UiKit.label(label_text, 8, UiKit.MUTED)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(left)
	row.add_child(UiKit.spacer())
	var right := UiKit.label(value, 9, UiKit.INK, true)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.autowrap_mode = TextServer.AUTOWRAP_OFF
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	return row


static func published_card(app: Control, screen: Control, draft: Dictionary) -> Control:
	var published: Dictionary = draft.get("published", {})
	if published.is_empty():
		return Control.new()
	var card := UiKit.panel(UiKit.PINE, 14, Color("#536b5c"), 1, Vector4(13, 12, 13, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("ĐÃ XUẤT BẢN", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("ĐỊNH DẠNG KHÓA", UiKit.CREAM, Color(1, 1, 1, 0.08)))
	col.add_child(head)
	col.add_child(UiKit.wrap(str(published.get("title", "")), 15, UiKit.CREAM, true))
	col.add_child(UiKit.label("%s · %s · %s" % [str(published.get("story_id", "")), ENGINE.format_label(str(published.get("format", ENGINE.NOVEL))), str(published.get("genre", ""))], 8, Color(0.96, 0.92, 0.85, 0.72)))
	var escrow: Dictionary = published.get("escrow", {})
	col.add_child(UiKit.label("Ký quỹ: %s INK · hoàn dự kiến %s" % [UiKit.token(float(escrow.get("deposit_ink", ENGINE.ESCROW_INK))), str(escrow.get("refund_label", ""))], 8, UiKit.GOLD_BRIGHT))
	var free_published := maxi(0, int(published.get("free_chapters_count", 0)))
	var price_published := maxf(0.0, float(published.get("chapter_price_ink", 0.0)))
	col.add_child(UiKit.wrap("%d chương miễn phí · mở khóa %s" % [free_published, ENGINE.price_label(price_published)], 8, Color(0.96, 0.92, 0.85, 0.76)))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	var open := UiKit.ghost_button("Mở Studio", 9)
	open.custom_minimum_size = Vector2(0, 32)
	open.pressed.connect(func() -> void: screen.go_studio())
	buttons.add_child(open)
	var another := UiKit.ghost_button("Đăng truyện khác", 9)
	another.custom_minimum_size = Vector2(0, 32)
	another.pressed.connect(func() -> void: screen.reset_draft())
	buttons.add_child(another)
	col.add_child(buttons)
	return card


static func simulator_groups(app: Control, screen: Control) -> Array:
	var draft: Dictionary = screen.get("draft")
	var format := str(draft.get("format", ENGINE.NOVEL))
	var check: Dictionary = ENGINE.image_check(draft) if format == ENGINE.COMIC else ENGINE.validate_novel(draft)
	var groups: Array = []

	groups.append({
		"title": "Định dạng & nội dung",
		"tag": ENGINE.format_label(format).to_upper(),
		"note": "Chuyển qua lại hai định dạng để thấy form rẽ nhánh; định dạng bị khóa sau khi xuất bản. Truyện tranh chặn đăng nếu còn ảnh sai chuẩn.",
		"items": [
			{"label": "Mẫu truyện chữ", "run": Callable(screen, "sim_sample_novel"), "active": format == ENGINE.NOVEL},
			{"label": "Mẫu truyện tranh", "run": Callable(screen, "sim_sample_comic"), "active": format == ENGINE.COMIC},
			{"label": "Thêm ảnh sai kích thước", "run": Callable(screen, "add_bad_image"), "tone": "danger", "disabled": format != ENGINE.COMIC},
			{"label": "Sửa toàn bộ ảnh lỗi về 1080px", "run": Callable(screen, "fix_images"), "disabled": format != ENGINE.COMIC},
			{"label": "Kiểm tra nội dung · %s" % ("ĐẠT" if bool(check.get("ok", false)) else "CHƯA ĐẠT"), "run": Callable(screen, "check_content")}
		]
	})

	groups.append({
		"title": "Phát hành & giá chương",
		"tag": "%d miễn phí · %s" % [int(draft.get("free_chapters_count", 0)), "Miễn phí" if int(draft.get("chapter_price_ink", 0)) <= 0 else "%d INK" % int(draft.get("chapter_price_ink", 0))],
		"note": "Số chương miễn phí và giá mở chương áp dụng ngay khi xuất bản; không phát INK thưởng. Truyện tranh dùng cùng quy tắc với truyện chữ.",
		"items": [
			{"label": "0 chương miễn phí", "run": Callable(screen, "set_free_chapters").bind(0), "active": int(draft.get("free_chapters_count", 0)) == 0},
			{"label": "3 chương miễn phí", "run": Callable(screen, "set_free_chapters").bind(3), "active": int(draft.get("free_chapters_count", 0)) == 3},
			{"label": "5 chương miễn phí", "run": Callable(screen, "set_free_chapters").bind(5), "active": int(draft.get("free_chapters_count", 0)) == 5},
			{"label": "Giá 0 INK · toàn bộ miễn phí", "run": Callable(screen, "set_chapter_price").bind(0), "active": int(draft.get("chapter_price_ink", 0)) == 0},
			{"label": "Giá 6 INK / chương", "run": Callable(screen, "set_chapter_price").bind(6), "active": int(draft.get("chapter_price_ink", 0)) == 6},
			{"label": "Giá 8 INK / chương", "run": Callable(screen, "set_chapter_price").bind(8), "active": int(draft.get("chapter_price_ink", 0)) == 8},
			{"label": "Giá 18 INK / chương", "run": Callable(screen, "set_chapter_price").bind(18), "active": int(draft.get("chapter_price_ink", 0)) == 18}
		]
	})
	groups.append({
		"title": "Nguồn gốc minh bạch",
		"tag": ENGINE.origin_label(str(draft.get("origin", ENGINE.ORIGINAL))).to_upper(),
		"note": "Nguồn Web2 hợp lệ khóa tố cáo bản quyền thông thường; thiếu link hoặc tác giả gốc sẽ bị chặn xuất bản.",
		"items": [
			{"label": "Tự sáng tác", "run": Callable(screen, "set_origin").bind(ENGINE.ORIGINAL), "active": str(draft.get("origin", ENGINE.ORIGINAL)) == ENGINE.ORIGINAL},
			{"label": "Nguồn Web2 hợp lệ (Wattpad)", "run": Callable(screen, "sim_valid_web2"), "active": str(draft.get("origin", ENGINE.ORIGINAL)) == ENGINE.WEB2},
			{"label": "Nguồn Web2 thiếu link gốc", "run": Callable(screen, "sim_bad_web2"), "tone": "danger"}
		]
	})

	groups.append({
		"title": "Ký quỹ & xuất bản",
		"tag": "1.000 INK",
		"note": "Nạp mô phỏng 5 Pi = 500 INK. Xuất bản khóa đúng 1.000 INK trong 90 ngày, bật huy hiệu Tác giả và không phát INK thưởng.",
		"items": [
			{"label": "Nạp thử 5 Pi → 500 INK", "run": Callable(screen, "sim_deposit")},
			{"label": "Xác nhận quyền + xuất bản · ký quỹ 1.000 INK", "run": Callable(screen, "sim_publish"), "tone": "brand"},
			{"label": "Đặt lại bản nháp mẫu", "run": Callable(screen, "reset_draft"), "tone": "warn"}
		],
		"footer": {"label": "Mở Studio › Tác phẩm của tôi", "run": Callable(screen, "go_studio"), "tone": "brand"}
	})
	return groups