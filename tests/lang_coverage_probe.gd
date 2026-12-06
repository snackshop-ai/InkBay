extends SceneTree

# Do do phu cua mot ngon ngu giao dien bat ky: dung lai toan bo man hinh roi dem
# chuoi con tieng Viet. Chay: Summer.exe -s res://tests/lang_coverage_probe.gd -- es

# Chỉ ký tự riêng của tiếng Việt: ă đ ơ ư và các nguyên âm có dấu thanh đặc
# trưng. Không lấy â ê ô trần vì tiếng Pháp / Bồ Đào Nha cũng dùng, nếu lấy sẽ
# báo nhầm cả giao diện đã dịch đúng.
const VI := "ăđơưĂĐƠƯạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var code := "es"
	if args.size() > 0:
		code = str(args[0])
	var show_limit := 12
	if args.size() > 1 and str(args[1]) == "all":
		show_limit = 100000
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	AppLanguage.set_code(code)
	root_node.store.settings["app_language"] = code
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
	for step in steps:
		var name := str(step[0])
		var action: Callable = step[1]
		action.call()
		for i in range(5):
			await process_frame
		var texts := _collect(root_node)
		var bad: Array = []
		for entry in texts:
			for index in range(entry[1].length()):
				if VI.contains(entry[1][index]):
					bad.append(entry)
					break
		total += texts.size()
		total_bad += bad.size()
		print("LANG_PROBE %-20s total=%3d viet=%3d" % [name, texts.size(), bad.size()])
		var shown := 0
		for entry in bad:
			if shown >= show_limit:
				break
			print("   VI [%s] %s" % [entry[0], str(entry[1]).replace("\n", " / ")])
			shown += 1
	print("LANG_PROBE_ALL code=%s total=%d viet=%d" % [code, total, total_bad])
	print("LANG_SAMPLE %s | %s | %s" % [
		AppLanguage.t("Tổng quan"),
		AppLanguage.t("Ca của tôi"),
		AppLanguage.t("Thống kê")
	])
	quit(0)


func _collect(node: Node) -> Array:
	var out: Array = []
	if node is Label and not (node as Label).text.is_empty():
		out.append([str(node.get_path()), (node as Label).text])
	elif node is Button and not (node as Button).text.is_empty():
		out.append([str(node.get_path()), (node as Button).text])
	elif (node is LineEdit or node is TextEdit) and not str(node.get("placeholder_text")).is_empty():
		out.append([str(node.get_path()) + "::placeholder", str(node.get("placeholder_text"))])
	for child in node.get_children():
		out.append_array(_collect(child))
	return out
