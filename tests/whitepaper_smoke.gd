extends SceneTree

# Kiểm tra Sách trắng trong bản Godot: tệp en và vi đọc được, tách đúng mục,
# nút nằm ở khối Giới thiệu về nền tảng (tách khỏi thẻ ngôn ngữ) và sheet mở đúng nội dung.

var checks: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var doc := WhitepaperDoc.load_for("en")
	_check("doc_loads", bool(doc.get("ok", false)))
	var markdown := str(doc.get("markdown", ""))
	_check("doc_fixed_peg", markdown.contains("100 INK = 1 Pi"))
	_check("doc_split_90_1_9", markdown.contains("90% / 1% / 9%"))
	_check("doc_no_audio_layer", markdown.contains("There is no audio layer of any kind"))
	_check("doc_escrow_1000", markdown.contains("1,000 INK"))
	_check("doc_stake_multipliers", markdown.contains("3.0×"))

	var sections := WhitepaperDoc.sections(markdown)
	_check("sections_count", sections.size() == 14)
	_check("section_first_about", str((sections[0] as Dictionary).get("title", "")) == "")
	_check("section_economy", str((sections[6] as Dictionary).get("title", "")).begins_with("5. The Economy"))
	var economy_bb := WhitepaperDoc.section_bbcode(sections[6])
	_check("bbcode_has_bold", economy_bb.contains("[b]"))
	_check("bbcode_no_raw_bold", not economy_bb.contains("**"))
	_check("bbcode_has_peg", economy_bb.contains("100 INK = 1 Pi"))
	_check("bbcode_table_cells", economy_bb.contains("  ·  "))
	_check("bbcode_escaped_brackets", economy_bb.contains("[lb]") or not markdown.contains("["))

	var fallback := WhitepaperDoc.load_for("zz")
	_check("fallback_to_english", bool(fallback.get("fallback", false)) and str(fallback.get("code", "")) == "en")

	var vi_doc := WhitepaperDoc.load_for("vi")
	var vi_markdown := str(vi_doc.get("markdown", ""))
	_check("vi_doc_loads", bool(vi_doc.get("ok", false)) and not bool(vi_doc.get("fallback", false)))
	_check("vi_peg", vi_markdown.contains("100 INK = 1 Pi"))
	_check("vi_split_90_1_9", vi_markdown.contains("90% / 1% / 9%"))
	var vi_sections := WhitepaperDoc.sections(vi_markdown)
	_check("vi_sections_count", vi_sections.size() == 14)
	_check("vi_section_economy", str((vi_sections[6] as Dictionary).get("title", "")).begins_with("5. Kinh tế"))
	_check("vi_no_english_body", not vi_markdown.contains("There is no audio layer of any kind"))

	var zh_doc := WhitepaperDoc.load_for("zh")
	var zh_markdown := str(zh_doc.get("markdown", ""))
	_check("zh_doc_loads", bool(zh_doc.get("ok", false)) and not bool(zh_doc.get("fallback", false)))
	_check("zh_peg", zh_markdown.contains("100 INK = 1 Pi"))
	var zh_sections := WhitepaperDoc.sections(zh_markdown)
	_check("zh_sections_count", zh_sections.size() == 14)
	_check("zh_section_economy", str((zh_sections[6] as Dictionary).get("title", "")).begins_with("5. 经济"))
	_check("zh_no_english_body", not zh_markdown.contains("There is no audio layer of any kind"))

	var ja_doc := WhitepaperDoc.load_for("ja")
	var ja_markdown := str(ja_doc.get("markdown", ""))
	_check("ja_doc_loads", bool(ja_doc.get("ok", false)) and not bool(ja_doc.get("fallback", false)))
	_check("ja_peg", ja_markdown.contains("100 INK = 1 Pi"))
	var ja_sections := WhitepaperDoc.sections(ja_markdown)
	_check("ja_sections_count", ja_sections.size() == 14)
	_check("ja_section_economy", str((ja_sections[6] as Dictionary).get("title", "")).begins_with("5. 経済"))
	_check("ja_no_english_body", not ja_markdown.contains("There is no audio layer of any kind"))

	var ko_doc := WhitepaperDoc.load_for("ko")
	var ko_markdown := str(ko_doc.get("markdown", ""))
	_check("ko_doc_loads", bool(ko_doc.get("ok", false)) and not bool(ko_doc.get("fallback", false)))
	_check("ko_peg", ko_markdown.contains("100 INK = 1 Pi"))
	var ko_sections := WhitepaperDoc.sections(ko_markdown)
	_check("ko_sections_count", ko_sections.size() == 14)
	_check("ko_section_economy", str((ko_sections[6] as Dictionary).get("title", "")).begins_with("5. 경제"))
	_check("ko_no_english_body", not ko_markdown.contains("There is no audio layer of any kind"))

	var es_doc := WhitepaperDoc.load_for("es")
	var es_markdown := str(es_doc.get("markdown", ""))
	_check("es_doc_loads", bool(es_doc.get("ok", false)) and not bool(es_doc.get("fallback", false)))
	_check("es_peg", es_markdown.contains("100 INK = 1 Pi"))
	var es_sections := WhitepaperDoc.sections(es_markdown)
	_check("es_sections_count", es_sections.size() == 14)
	_check("es_section_economy", str((es_sections[6] as Dictionary).get("title", "")).begins_with("5. La economía"))
	_check("es_no_english_body", not es_markdown.contains("There is no audio layer of any kind"))

	var fr_doc := WhitepaperDoc.load_for("fr")
	var fr_markdown := str(fr_doc.get("markdown", ""))
	_check("fr_doc_loads", bool(fr_doc.get("ok", false)) and not bool(fr_doc.get("fallback", false)))
	_check("fr_peg", fr_markdown.contains("100 INK = 1 Pi"))
	var fr_sections := WhitepaperDoc.sections(fr_markdown)
	_check("fr_sections_count", fr_sections.size() == 14)
	_check("fr_section_economy", str((fr_sections[6] as Dictionary).get("title", "")).begins_with("5. L'économie"))
	_check("fr_no_english_body", not fr_markdown.contains("There is no audio layer of any kind"))

	var de_doc := WhitepaperDoc.load_for("de")
	var de_markdown := str(de_doc.get("markdown", ""))
	_check("de_doc_loads", bool(de_doc.get("ok", false)) and not bool(de_doc.get("fallback", false)))
	_check("de_peg", de_markdown.contains("100 INK = 1 Pi"))
	var de_sections := WhitepaperDoc.sections(de_markdown)
	_check("de_sections_count", de_sections.size() == 14)
	_check("de_section_economy", str((de_sections[6] as Dictionary).get("title", "")).begins_with("5. Die Ökonomie"))
	_check("de_no_english_body", not de_markdown.contains("There is no audio layer of any kind"))

	var pt_doc := WhitepaperDoc.load_for("pt")
	var pt_markdown := str(pt_doc.get("markdown", ""))
	_check("pt_doc_loads", bool(pt_doc.get("ok", false)) and not bool(pt_doc.get("fallback", false)))
	_check("pt_peg", pt_markdown.contains("100 INK = 1 Pi"))
	var pt_sections := WhitepaperDoc.sections(pt_markdown)
	_check("pt_sections_count", pt_sections.size() == 14)
	_check("pt_section_economy", str((pt_sections[6] as Dictionary).get("title", "")).begins_with("5. A economia"))
	_check("pt_no_english_body", not pt_markdown.contains("There is no audio layer of any kind"))

	var ru_doc := WhitepaperDoc.load_for("ru")
	var ru_markdown := str(ru_doc.get("markdown", ""))
	_check("ru_doc_loads", bool(ru_doc.get("ok", false)) and not bool(ru_doc.get("fallback", false)))
	_check("ru_peg", ru_markdown.contains("100 INK = 1 Pi"))
	var ru_sections := WhitepaperDoc.sections(ru_markdown)
	_check("ru_sections_count", ru_sections.size() == 14)
	_check("ru_section_economy", str((ru_sections[6] as Dictionary).get("title", "")).begins_with("5. Экономика"))
	_check("ru_no_english_body", not ru_markdown.contains("There is no audio layer of any kind"))

	var id_doc := WhitepaperDoc.load_for("id")
	var id_markdown := str(id_doc.get("markdown", ""))
	_check("id_doc_loads", bool(id_doc.get("ok", false)) and not bool(id_doc.get("fallback", false)))
	_check("id_peg", id_markdown.contains("100 INK = 1 Pi"))
	var id_sections := WhitepaperDoc.sections(id_markdown)
	_check("id_sections_count", id_sections.size() == 14)
	_check("id_section_economy", str((id_sections[6] as Dictionary).get("title", "")).begins_with("5. Ekonomi"))
	_check("id_no_english_body", not id_markdown.contains("There is no audio layer of any kind"))

	var th_doc := WhitepaperDoc.load_for("th")
	var th_markdown := str(th_doc.get("markdown", ""))
	_check("th_doc_loads", bool(th_doc.get("ok", false)) and not bool(th_doc.get("fallback", false)))
	_check("th_peg", th_markdown.contains("100 INK = 1 Pi"))
	var th_sections := WhitepaperDoc.sections(th_markdown)
	_check("th_sections_count", th_sections.size() == 14)
	_check("th_section_economy", str((th_sections[6] as Dictionary).get("title", "")).begins_with("5. เศรษฐกิจ"))
	_check("th_no_english_body", not th_markdown.contains("There is no audio layer of any kind"))

	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	var app: Node = root_node
	var original_language := str(app.store.settings.get("app_language", "en"))
	app.store.settings["app_language"] = "en"
	AppLanguage.set_code("en")
	app.show_profile()
	for i in 3:
		await process_frame

	var button := _find(app, "WhitepaperButton")
	var chooser := _find(app, "LanguageChooseButton")
	_check("profile_button_exists", button != null)
	_check("language_chooser_exists", chooser != null)
	if button != null and chooser != null:
		var button_card := _card_of(button)
		var language_card := _card_of(chooser)
		_check("button_has_card", button_card != null)
		_check("button_separate_from_language", button_card != null and button_card != language_card)
		var about_block := _find(app, "AboutPlatformBlock")
		var cert_block := _find(app, "CertificatesBlock")
		var settings_block := _find(app, "SettingsBlock")
		_check("about_block_exists", about_block != null)
		_check("about_inside_about_block", about_block != null and about_block.is_ancestor_of(button))
		_check("about_after_certificates", _is_after(about_block, cert_block))
		_check("about_before_settings", _is_after(settings_block, about_block))
		_check("language_card_not_about_block", not (about_block != null and about_block.is_ancestor_of(chooser)))
		button.emit_signal("pressed")
	for i in 4:
		await process_frame

	var body := _find(app, "WhitepaperBody")
	var toc := _find(app, "WhitepaperToc")
	_check("sheet_body_open", body != null)
	_check("sheet_toc_open", toc != null)
	if body != null:
		var text := str(body.get("text"))
		_check("default_is_executive_summary", text.contains("INKBAY is a reading and creation platform"))
		_check("default_mentions_no_audio", text.contains("no audio layer"))
	if toc != null:
		_check("toc_has_sections", toc.get_child_count() == 14)
		var chip := toc.get_child(6) as Button
		if chip != null:
			chip.emit_signal("pressed")
	for i in 4:
		await process_frame
	body = _find(app, "WhitepaperBody")
	if body != null:
		var text := str(body.get("text"))
		_check("economy_chip_switches", text.contains("90% / 1% / 9%"))
		_check("economy_chip_has_split_table", text.contains("Creator side"))

	app._close_sheets()
	app.store.settings["app_language"] = "vi"
	AppLanguage.set_code("vi")
	app.open_whitepaper()
	for i in 4:
		await process_frame
	body = _find(app, "WhitepaperBody")
	if body != null:
		var vi_text := str(body.get("text"))
		_check("vi_sheet_opens_vietnamese", vi_text.contains("INKBAY là nền tảng đọc"))
		_check("vi_sheet_no_fallback_notice", not vi_text.contains("Đang hiển thị bản tiếng Anh"))

	app._close_sheets()
	app.store.settings["app_language"] = original_language
	AppLanguage.set_code(original_language)

	var failed := 0
	for key in checks.keys():
		if not bool(checks[key]):
			failed += 1
			print("WHITEPAPER_FAIL " + str(key))
	print("WHITEPAPER_SMOKE total=%d failed=%d" % [checks.size(), failed])
	quit(0 if failed == 0 else 1)


func _check(key: String, ok: bool) -> void:
	checks[key] = ok


func _find(node: Node, wanted: String) -> Node:
	if node.name == wanted:
		return node
	for child in node.get_children():
		var hit := _find(child, wanted)
		if hit != null:
			return hit
	return null


func _card_of(node: Node) -> Node:
	var cursor := node.get_parent() if node != null else null
	while cursor != null:
		if cursor is PanelContainer:
			return cursor
		cursor = cursor.get_parent()
	return null


func _is_after(node: Node, other: Node) -> bool:
	if node == null or other == null or node.get_parent() != other.get_parent():
		return false
	return node.get_index() > other.get_index()
