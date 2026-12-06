extends SceneTree

## Probe headless cho tuyen buoc "an bia Comic mo Chi tiet truyen + mo dung anh da dang":
## show_story(khong con redirect) -> MStoryDetailView; show_reader -> man doc comic
## moi, hien TextureRect that cho anh co "path", panel khoa cho chuong chua mo.

var _fails := 0


func _init() -> void:
	call_deferred("_run")


func _check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		print("PASS ", name)
	else:
		_fails += 1
		print("FAIL ", name, " :: ", detail)


func _count_nodes(node: Node, cls: String) -> int:
	var found := 0
	if node.get_class() == cls:
		found += 1
	for child in node.get_children():
		found += _count_nodes(child, cls)
	return found


func _script_of(node: Node) -> String:
	var script: Script = node.get_script()
	return str(script.resource_path) if script != null else ""


func _run() -> void:
	var page_path := "user://probe_page.png"
	var img := Image.create(1080, 1620, false, Image.FORMAT_RGB8)
	img.fill(Color(0.75, 0.55, 0.4))
	img.save_png(page_path)
	var scene: PackedScene = load("res://main.tscn")
	var app := scene.instantiate()
	get_root().add_child(app)
	await process_frame
	await process_frame
	var story := {
		"id": "probe-comic", "slug": "probe-comic", "title": "Me Cung Den",
		"author": "Thu Si", "genre": "Huyen bi", "format": "COMIC", "is_comic": true,
		"origin": "ORIGINAL_CREATION", "source_language": "vi", "status": "Dang ra",
		"reads": 0, "price": 0, "free_count": 1, "free_chapters_count": 1,
		"default_chapter_price_leaf": 10.0, "synopsis": "Do va dem.", "tags": ["Truyen tranh"],
		"cover_preset_id": "harbor", "cover_url": "", "art": "#a04e34", "c1": "#8a5c48", "c2": "#3a2a22", "glyph": "M"
	}
	app.store.stories.append(story)
	app.store.chapters.append({
		"id": "probe-comic-1", "story_id": "probe-comic", "index": 1, "title": "Chuong 1",
		"price": 0, "body": [], "format": "COMIC",
		"images": [
			{"id": "p1", "label": "Trang 01", "width": 1080, "height": 1620, "size_kb": 200.0, "format": "PNG", "path": page_path},
			{"id": "p2", "label": "Trang 02", "width": 1080, "height": 1620, "size_kb": 200.0, "format": "PNG", "tone": "#4a3f35"}
		]
	})
	app.store.chapters.append({
		"id": "probe-comic-2", "story_id": "probe-comic", "index": 2, "title": "Chuong 2",
		"price": 10, "body": [], "format": "COMIC",
		"images": [{"id": "p3", "label": "Trang 03", "width": 1080, "height": 1620, "size_kb": 200.0, "format": "PNG", "path": page_path}]
	})

	# 1. An bia -> chi tiet truyen nhu novel (khong con ve Comic Studio demo).
	app.show_story("probe-comic")
	await process_frame
	_check("detail_opens_for_comic", _script_of(app.current_view).ends_with("m_story_detail.gd"), _script_of(app.current_view))
	_check("detail_no_comic_studio", not _script_of(app.current_view).contains("m_comic.gd"), _script_of(app.current_view))

	# 2. Mo chuong mien phi -> man doc comic that, co TextureRect cho anh co path.
	app.show_reader("probe-comic", 1)
	await process_frame
	var reader: Control = app.current_view
	_check("comic_reader_opens", _script_of(reader).ends_with("m_comic_reader.gd"), _script_of(reader))
	_check("real_texture_rendered", _count_nodes(reader, "TextureRect") >= 1, _count_nodes(reader, "TextureRect"))

	# 3. Che do lat trang: chi 1 TextureRect + bo dem.
	app.store.settings["comic_reading_mode"] = "page"
	app.show_reader("probe-comic", 1)
	await process_frame
	_check("page_mode_single_texture", _count_nodes(app.current_view, "TextureRect") == 1, _count_nodes(app.current_view, "TextureRect"))
	app.store.settings["comic_reading_mode"] = "scroll"

	# 4. Chuong khoa INK -> panel mo khoa, khong hien anh.
	app.show_reader("probe-comic", 2)
	await process_frame
	_check("locked_chapter_no_texture", _count_nodes(app.current_view, "TextureRect") == 0, _count_nodes(app.current_view, "TextureRect"))
	_check("locked_chapter_unlock_button", _count_nodes(app.current_view, "Button") >= 3, _count_nodes(app.current_view, "Button"))

	print("PROBE_FAILED=", _fails)
	quit(0)
