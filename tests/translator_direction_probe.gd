extends SceneTree

const MTranslatorView = preload("res://scripts/mobile/m_translator.gd")
const FIXTURE_TITLE := "Direction Fixture"

var total := 0
var failed := 0

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, name: String, info: Variant = "") -> void:
	total += 1
	if not ok:
		failed += 1
		print("DIR_FAIL ", name, " | ", str(info))
	else:
		print("DIR_OK   ", name)

func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	await process_frame
	await process_frame
	AppLanguage.set_code("en")
	_seed_fixture(app)
	var view_a = await _build_view(app, {"en->vi": {"status": "ACTIVE"}})
	var row_a: Dictionary = _row(view_a, "hp_dir_en")
	_check(not row_a.is_empty(), "fixture_listed_all", view_a.portal_rows_cache.size())
	_check(str(row_a.get("original_language", "")) == "en" and str(row_a.get("language", "")) == "vi", "fixture_pair_en_vi", [row_a.get("original_language", ""), row_a.get("language", "")])
	_check(bool((row_a.get("gate", {}) as Dictionary).get("ok", false)), "en_vi_cert_accepts_en_vi_job", row_a.get("gate", {}))
	_check(bool(view_a._portal_can_accept(row_a)), "en_vi_cert_row_can_accept", row_a.get("applied", false))
	view_a.portal_cert_filter = "match"
	view_a._refresh_recruitment_rows(view_a._portal_code())
	await process_frame
	_check(_visible(view_a), "match_filter_keeps_en_vi_job", _texts(view_a))
	view_a.queue_free()
	await process_frame
	var view_b = await _build_view(app, {"vi->en": {"status": "ACTIVE"}})
	var row_b: Dictionary = _row(view_b, "hp_dir_en")
	_check(not bool((row_b.get("gate", {}) as Dictionary).get("ok", true)), "vi_en_cert_blocks_en_vi_job", row_b.get("gate", {}))
	_check(str((row_b.get("gate", {}) as Dictionary).get("code", "")) == "cert_required", "vi_en_cert_blocks_code", row_b.get("gate", {}))
	_check(not bool(view_b._portal_can_accept(row_b)), "vi_en_cert_row_cannot_accept")
	view_b.portal_cert_filter = "match"
	view_b._refresh_recruitment_rows(view_b._portal_code())
	await process_frame
	_check(not _visible(view_b), "match_filter_hides_blocked_job", _texts(view_b))
	view_b.portal_cert_filter = ""
	view_b._refresh_recruitment_rows(view_b._portal_code())
	await process_frame
	_check(_visible(view_b), "all_filter_still_shows_blocked_job", _texts(view_b))
	_check(_has_reason(view_b), "blocked_card_states_exact_direction", _card_text(view_b))
	view_b.queue_free()
	await process_frame
	var view_c = await _build_view(app, {})
	var row_c: Dictionary = _row(view_c, "hp_dir_en")
	_check(not bool((row_c.get("gate", {}) as Dictionary).get("ok", true)), "no_cert_blocks_en_vi_job", row_c.get("gate", {}))
	_check(_visible(view_c), "no_cert_still_lists_job", _texts(view_c))
	view_c.queue_free()
	await process_frame
	_cleanup(app)
	print("DIR_PROBE_TOTAL total=%d failed=%d" % [total, failed])
	quit()

func _seed_fixture(app: Node) -> void:
	var author := "Other Author"
	var stories: Array = app.store.stories
	stories.push_back({
		"id": "s_dir_en", "slug": "direction-fixture", "title": FIXTURE_TITLE,
		"author": author, "original_language": "en", "format": "NOVEL",
		"genre": "Drama", "status": "Đã đăng", "summary": "Fixture story for direction test."
	})
	var posts: Array = app.store.translator.get("hiring_posts", [])
	posts.push_back({
		"id": "hp_dir_en", "story_id": "s_dir_en", "story_title": FIXTURE_TITLE,
		"author": author, "author_id": app.store.author_account_id(author),
		"code": "vi", "name": "Vietnamese", "share": 20,
		"source_language": "en", "target_language": "vi",
		"status": "Đang mở", "created": "29/11",
		"author_pct": 70, "translator_pct": 20, "platform_pct": 10,
		"unlock_price_leaf": 10, "genre": "Drama"
	})
	app.store.translator["hiring_posts"] = posts

func _build_view(app: Node, pairs: Dictionary):
	var records := {}
	for key in pairs.keys():
		records[str(key)] = pairs[key]
	app.translator_cert.records = records
	var host := app.get("phone") as Control
	if host == null:
		host = app
	var view := MTranslatorView.new()
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.build(app, "recruitment")
	for i in range(6):
		await process_frame
	return view

func _row(view, post_id: String) -> Dictionary:
	for raw in view.portal_rows_cache:
		var row: Dictionary = raw
		if str(row.get("id", "")) == post_id:
			return row
	return {}

func _texts(view) -> Array:
	var out: Array = []
	for child in view.hiring_rows_box.get_children():
		out.append(_all_text(child))
	return out

func _visible(view) -> bool:
	for text in _texts(view):
		if str(text).contains(FIXTURE_TITLE):
			return true
	return false

func _card_text(view) -> String:
	for text in _texts(view):
		if str(text).contains(FIXTURE_TITLE):
			return str(text)
	return ""

func _has_reason(view) -> bool:
	var text := _card_text(view)
	return text.contains("ACTIVE") and text.contains("EN") and text.contains("VI")

func _all_text(node) -> String:
	var out := ""
	if node is Label:
		out += str((node as Label).text) + " | "
	if node is Button:
		out += str((node as Button).text) + " | "
	for child in node.get_children():
		out += _all_text(child)
	return out

func _cleanup(app: Node) -> void:
	var stories: Array = app.store.stories
	for i in range(stories.size() - 1, -1, -1):
		if str((stories[i] as Dictionary).get("id", "")) == "s_dir_en":
			stories.remove_at(i)
	var posts: Array = app.store.translator.get("hiring_posts", [])
	for i in range(posts.size() - 1, -1, -1):
		if typeof(posts[i]) != TYPE_DICTIONARY:
			continue
		if str((posts[i] as Dictionary).get("id", "")) == "hp_dir_en":
			posts.remove_at(i)
	app.store.translator["hiring_posts"] = posts
	app.translator_cert.records = {}
