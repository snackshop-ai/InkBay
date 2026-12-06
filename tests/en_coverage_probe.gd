extends SceneTree

const VI := "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđĐ"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	AppLanguage.set_code("en")
	root_node.store.settings["app_language"] = "en"
	AppLanguage.debug_missing = {}
	AppLanguage.track_missing = true
	for i in range(6):
		await process_frame
	var app: Node = root_node
	var slug := ""
	var stories: Array = app.store.stories
	if not stories.is_empty():
		slug = str((stories[0] as Dictionary).get("slug", ""))
	var steps := [
		["home", func() -> void: app.show_home()],
		["explore", func() -> void: app.show_explore()],
		["discover", func() -> void: app.show_discover()],
		["library", func() -> void: app.show_library()],
		["studio", func() -> void: app.show_studio()],
		["publish_story", func() -> void: app.show_publish_story()],
		["comic_studio", func() -> void: app.show_comic_studio()],
		["translator_center", func() -> void: app.show_translator_center()],
		["review_center", func() -> void: app.show_review_center()],
		["report_center", func() -> void: app.show_report_center()],
		["wallet", func() -> void: app.show_wallet_tab()],
		["profile", func() -> void: app.show_profile()],
		["settings", func() -> void: app.show_settings()],
		["author_center", func() -> void: app.open_author_center()],
		["story_detail", func() -> void: app.show_story(slug)],
		["reader", func() -> void: app.show_reader(slug, 0)],
		["story_staking", func() -> void: app.open_story_staking()],
		["language_exam", func() -> void: app.show_language_exam("en")],
		["translator_cert", func() -> void: app.show_translator_cert()],
		["moderator_cert", func() -> void: app.show_moderator_cert()],
		["language_assessment", func() -> void: app.show_language_assessment("en")],
		["creator_translation", func() -> void: app.show_creator_translation()],
		["translator_portal", func() -> void: app.show_translator_portal()],
	]
	var total := 0
	var total_bad := 0
	var leftovers: Dictionary = {}
	for step in steps:
		var name := str(step[0])
		var action: Callable = step[1]
		print("   [before lang=%s]" % AppLanguage.code())
		action.call()
		for i in range(5):
			await process_frame
		print("   [lang=%s sample=%s]" % [AppLanguage.code(), AppLanguage.t("Cài đặt")])
		var texts := _collect(root_node)
		var bad: Array = []
		for entry in texts:
			for index in range(entry[1].length()):
				if VI.contains(entry[1][index]):
					bad.append(entry)
					break
		total += texts.size()
		total_bad += bad.size()
		print("EN_PROBE %-20s total=%3d viet=%3d" % [name, texts.size(), bad.size()])
		var shown := 0
		for entry in bad:
			if shown >= 30:
				break
			print("   VI [%s] %s" % [entry[0], str(entry[1]).replace("\n", " / ")])
			shown += 1
		for entry in bad:
			leftovers[str(entry[1])] = true
	print("EN_PROBE_ALL total=%d viet=%d" % [total, total_bad])
	AppLanguage.track_missing = false
	var missing: Array = AppLanguage.debug_missing.keys()
	missing.sort()
	print("EN_MISSING count=%d" % missing.size())
	for key in missing:
		print("  KEY|" + str(key).replace("\n", "\\n"))
	var dump: Array = []
	for key in leftovers.keys():
		dump.append(str(key))
	dump.sort()
	var handle := FileAccess.open("res://scripts/i18n/_missing_vi.txt", FileAccess.WRITE)
	if handle != null:
		for line in dump:
			handle.store_line(line)
		handle.close()
	print("EN_DUMP count=%d" % dump.size())
	quit(0)


func _collect(node: Node) -> Array:
	var out: Array = []
	if node is Label and not (node as Label).text.is_empty():
		out.append([str(node.get_path()), (node as Label).text])
	elif node is Button and not (node as Button).text.is_empty():
		out.append([str(node.get_path()), (node as Button).text])
	for child in node.get_children():
		out.append_array(_collect(child))
	return out
