class_name Cover
extends Control

var story: Dictionary
var cover_image: TextureRect

func setup(p_story: Dictionary, glyph_size: int = 58, title_size: int = 16, show_author: bool = true) -> Cover:
	story = p_story
	var compact := custom_minimum_size.x > 0.0 and custom_minimum_size.x < 130.0
	var c1 := Color.from_string(str(story.get("c1", "#445566")), Color("#445566"))
	var c2 := Color.from_string(str(story.get("c2", "#1a1f26")), Color("#1a1f26"))

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([c1, c2])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 128
	tex.height = 180
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(1.0, 1.0)

	var back := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = c2
	sb.shadow_color = Color(0.1, 0.08, 0.06, 0.28)
	sb.shadow_size = 0 if compact else 14
	sb.shadow_offset = Vector2(0, 6)
	back.add_theme_stylebox_override("panel", sb)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	var bg := TextureRect.new()
	cover_image = bg
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var cover_url := str(story.get("cover_url", "")).strip_edges()
	var has_custom_cover := false
	if not cover_url.is_empty():
		if cover_url.begins_with("user://") and FileAccess.file_exists(cover_url):
			var image := Image.new()
			if image.load(cover_url) == OK:
				bg.texture = ImageTexture.create_from_image(image)
				has_custom_cover = true
		elif ResourceLoader.exists(cover_url):
			bg.texture = load(cover_url)
			has_custom_cover = true
		elif cover_url.begins_with("https://"):
			var request := HTTPRequest.new()
			request.timeout = 10.0
			add_child(request)
			request.request_completed.connect(_on_cover_downloaded)
			request.request(cover_url)
			has_custom_cover = true

	if compact:
		if has_custom_cover:
			return self
		var compact_margin := MarginContainer.new()
		compact_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		compact_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(compact_margin)
		var glyph_only := UiKit.label(str(story.get("glyph", "N")), glyph_size, Color(1, 1, 1, 0.92), true)
		glyph_only.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph_only.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		compact_margin.add_child(glyph_only)
		return self

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)

	if not has_custom_cover:
		var glyph := UiKit.label(str(story.get("glyph", "N")), glyph_size, Color(1, 1, 1, 0.9), true)
		box.add_child(glyph)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(filler)

	var title := UiKit.label(str(story.get("title", "")), title_size, Color(0.98, 0.96, 0.92), true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_constant_override("line_spacing", 2)
	box.add_child(title)

	if show_author:
		var author := UiKit.label(str(story.get("author", "")), maxi(12, int(title_size * 0.68)), Color(1, 1, 1, 0.75))
		box.add_child(author)
	return self


func _on_cover_downloaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		return
	var image := Image.new()
	var error := image.load_png_from_buffer(body)
	if error != OK:
		error = image.load_jpg_from_buffer(body)
	if error != OK:
		error = image.load_webp_from_buffer(body)
	if error == OK and is_instance_valid(cover_image):
		cover_image.texture = ImageTexture.create_from_image(image)
