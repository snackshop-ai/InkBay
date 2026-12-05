extends Control

## Màn đọc truyện tranh cho tác phẩm đã xuất bản: đọc đúng chapters[].images
## từ store (không phải dữ liệu demo của Comic Studio). Ảnh có "path" hiển thị
## texture thật; ảnh mẫu chỉ có "tone" hiển thị ô placeholder.

var app: Control
var slug := ""
var story: Dictionary = {}
var chapter_index := 1
var page_index := 0
var detail_engine := StoryDetailEngine.new()
var _textures := {}


func build(p_app: Control, p_slug: String, p_chapter_index: int) -> void:
	app = p_app
	slug = p_slug
	story = app.store.story_by_slug(slug)
	chapter_index = maxi(1, p_chapter_index)
	page_index = 0
	detail_engine.initialize(app.store, app.wallet_state, app.story_staking)
	_render()


func refresh() -> void:
	_render()


func _story_id() -> String:
	return str(story.get("id", ""))


func _chapters() -> Array:
	var edition: Dictionary = detail_engine.edition_by_code(_story_id(), "vi")
	return edition.get("chapters", [])


func _chapter_at(index: int) -> Dictionary:
	for raw in _chapters():
		var chapter: Dictionary = raw
		if int(chapter.get("index", 0)) == index:
			return chapter
	return {}


func _render() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	col.add_child(_back_row())
	if story.is_empty():
		col.add_child(UiKit.wrap("Không tìm thấy truyện.", 13, UiKit.MUTED))
		return
	var chapter := _chapter_at(chapter_index)
	var images: Array = chapter.get("images", [])
	col.add_child(_header_card(chapter, images))
	if chapter.is_empty():
		col.add_child(UiKit.wrap("Chương này chưa có trang ảnh nào.", 10, UiKit.MUTED))
	elif detail_engine.chapter_access(story, chapter) == "locked":
		col.add_child(_locked_panel(chapter, images.size()))
	elif images.is_empty():
		col.add_child(UiKit.wrap("Chương này chưa tải lên trang ảnh nào.", 10, UiKit.MUTED))
	elif _page_mode():
		col.add_child(_page_panel(images))
	else:
		for raw in images:
			col.add_child(_page_card(raw as Dictionary))
	col.add_child(_chapter_nav())


func _back_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var back := UiKit.ghost_button("‹ Chi tiết truyện", 11)
	back.pressed.connect(func() -> void: app.show_story(slug, "vi"))
	row.add_child(back)
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.badge("TRUYỆN TRANH", UiKit.GOLD, UiKit.WARN_BG))
	return row


func _header_card(chapter: Dictionary, images: Array) -> Control:
	var card := UiKit.panel(UiKit.PINE, 14, Color("#536b5c"), 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	col.add_child(UiKit.wrap(str(story.get("title", "")), 8, Color(0.96, 0.92, 0.85, 0.72)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.wrap(str(chapter.get("title", "Chương %d" % chapter_index)), 15, UiKit.CREAM, true))
	head.add_child(UiKit.spacer())
	var price := detail_engine.effective_chapter_price(story, chapter)
	var access := detail_engine.chapter_access(story, chapter) if not chapter.is_empty() else "free"
	if access == "locked":
		head.add_child(UiKit.badge("%s INK" % UiKit.token(float(price)), UiKit.WARN_INK, UiKit.WARN_BG))
	elif access == "author":
		head.add_child(UiKit.badge("TÁC PHẨM CỦA BẠN", UiKit.CREAM, Color(1, 1, 1, 0.12)))
	elif access == "unlocked":
		head.add_child(UiKit.badge("ĐÃ MỞ KHÓA", UiKit.CREAM, Color(1, 1, 1, 0.12)))
	else:
		head.add_child(UiKit.badge("MIỄN PHÍ", UiKit.CREAM, Color(1, 1, 1, 0.12)))
	col.add_child(head)
	col.add_child(UiKit.label("Chương %d · %d trang ảnh" % [chapter_index, images.size()], 8, Color(0.96, 0.92, 0.85, 0.7)))
	return card


func _locked_panel(chapter: Dictionary, image_count: int) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 14, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var price := detail_engine.effective_chapter_price(story, chapter)
	col.add_child(UiKit.wrap("Chương đang khóa bằng INK. Mở khóa riêng chương này để đọc %d trang tiếp theo." % maxi(0, image_count), 10, UiKit.INK_2))
	var open := UiKit.button("Mở khóa chương · %s INK" % UiKit.token(float(price)), true, 11)
	open.custom_minimum_size = Vector2(0, 40)
	open.pressed.connect(func() -> void: _unlock_current())
	col.add_child(open)
	return card


func _unlock_current() -> void:
	var chapter := _chapter_at(chapter_index)
	if chapter.is_empty():
		return
	if not app.wallet_state.chapter_split_ready(chapter):
		app.toast("Chưa chốt tỷ lệ chia cho bản dịch này nên chưa thể mở khóa.")
		return
	var result: Dictionary = detail_engine.unlock_chapter(story, chapter)
	app.toast(str(result.get("message", "Không mở khóa được chương.")))
	if not bool(result.get("ok", false)):
		return
	app.refresh_wallet()
	_render()


func _page_mode() -> bool:
	return str(app.store.settings.get("comic_reading_mode", "scroll")) == "page"


func _page_panel(images: Array) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_index = clampi(page_index, 0, images.size() - 1)
	column.add_child(_page_card(images[page_index]))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	var prev := UiKit.ghost_button("‹", 12)
	prev.custom_minimum_size = Vector2(48, 34)
	prev.disabled = page_index <= 0
	prev.pressed.connect(func() -> void:
		page_index = maxi(0, page_index - 1)
		_render()
	)
	nav.add_child(prev)
	var counter := UiKit.label("%d / %d" % [page_index + 1, images.size()], 9, UiKit.INK_2)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(counter)
	var next := UiKit.ghost_button("›", 12)
	next.custom_minimum_size = Vector2(48, 34)
	next.disabled = page_index >= images.size() - 1
	next.pressed.connect(func() -> void:
		page_index = mini(images.size() - 1, page_index + 1)
		_render()
	)
	nav.add_child(next)
	column.add_child(nav)
	return column


func _page_card(image: Dictionary) -> Control:
	var texture := _page_texture(image)
	if texture != null:
		var frame := PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.add_theme_stylebox_override("panel", UiKit.box(Color("#14110f"), 12, UiKit.LINE, 1, Vector4(6, 6, 6, 6)))
		var rect := TextureRect.new()
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(0, _preview_height(image))
		frame.add_child(rect)
		return frame
	var ratio := float(maxi(1, int(image.get("width", 1080)))) / float(maxi(1, int(image.get("height", 1620))))
	var placeholder := UiKit.panel(Color.from_string(str(image.get("tone", "#4a3f35")), UiKit.PAPER_2), 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	placeholder.custom_minimum_size = Vector2(0, _preview_height(image))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	placeholder.add_child(col)
	col.add_child(UiKit.label(str(image.get("label", "Trang")), 11, UiKit.CREAM, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	var size_text := "%d×%d" % [int(image.get("width", 0)), int(image.get("height", 0))]
	if str(image.get("format", "")).to_upper() == "PNG":
		size_text += " PNG"
	col.add_child(UiKit.label(size_text, 8, Color(0.96, 0.92, 0.85, 0.75)))
	return placeholder


func _preview_height(image: Dictionary) -> float:
	var ratio := float(maxi(1, int(image.get("width", 1080)))) / float(maxi(1, int(image.get("height", 1620))))
	return clampf(320.0 / maxf(0.01, ratio), 180.0, 520.0)


func _page_texture(image: Dictionary) -> Texture2D:
	var path := str(image.get("path", ""))
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	if _textures.has(path):
		return _textures[path] as Texture2D
	var pixels := Image.load_from_file(path)
	if pixels == null or pixels.is_empty():
		return null
	var texture := ImageTexture.create_from_image(pixels)
	_textures[path] = texture
	return texture


func _chapter_nav() -> Control:
	var chapters := _chapters()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var indices: Array = []
	for raw in chapters:
		indices.append(int((raw as Dictionary).get("index", 0)))
	indices.sort()
	var prev_index := 0
	var next_index := 0
	for value in indices:
		var idx := int(value)
		if idx < chapter_index:
			prev_index = idx
		elif idx > chapter_index and next_index == 0:
			next_index = idx
	var prev := UiKit.button("‹ Chương trước", false, 9)
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev.disabled = prev_index <= 0
	prev.pressed.connect(func() -> void: app.show_reader(slug, prev_index))
	row.add_child(prev)
	var next := UiKit.button("Chương sau ›", false, 9)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.disabled = next_index <= 0
	next.pressed.connect(func() -> void: app.show_reader(slug, next_index))
	row.add_child(next)
	return row
