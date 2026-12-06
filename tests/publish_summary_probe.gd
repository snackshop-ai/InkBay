extends SceneTree

## Probe: kiem tra the "Xac nhan & ky quy 90 ngay" co cap nhat so chuong mien phi
## va gia mo khoa khi nguoi dung go tung ky tu vao o nhap khong.
## Chay: Summer.exe --headless -s res://tests/publish_summary_probe.gd


func _init() -> void:
	call_deferred("_run")


func _find_view(node: Node) -> Node:
	var script := node.get_script() as Script
	if script != null and String(script.resource_path).ends_with("m_publish_story.gd"):
		return node
	for child in node.get_children():
		var found := _find_view(child)
		if found != null:
			return found
	return null


func _line_edits(node: Node, out: Array) -> void:
	if node is LineEdit:
		out.append(node)
	for child in node.get_children():
		_line_edits(child, out)


func _type(input: LineEdit, text: String) -> void:
	var typed := ""
	for ch in text:
		typed += ch
		input.text = typed
		input.text_changed.emit(typed)


func _row_texts(view: Node) -> Array:
	var texts: Array = []
	var box = view.get("pricing_summary_box")
	if not is_instance_valid(box):
		texts.append("<no summary box>")
		return texts
	for row in box.get_children():
		var parts: Array[String] = []
		for cell in row.get_children():
			if cell is Label:
				parts.append((cell as Label).text)
		texts.append(" | ".join(parts))
	return texts


func _print_pricing(view: Node, tag: String) -> void:
	print("PROBE %-14s draft_free=%s input_free=%s draft_price=%s input_price=%s" % [
		tag, str(view.draft.get("free_chapters_count", "?")),
		str(view.draft.get("free_chapters_input", "?")),
		str(view.draft.get("chapter_price_ink", "?")),
		str(view.draft.get("chapter_price_input", "?"))])
	for line in _row_texts(view):
		print("PROBE %-14s ROW %s" % [tag, str(line)])


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	var app: Node = root_node
	app._switch_sandbox_account("author_anh")
	await process_frame
	app.show_publish_story()
	for i in range(8):
		await process_frame
	var view := _find_view(app)
	if view == null:
		print("PROBE view_found=false")
		quit(1)
		return
	var edits: Array = []
	_line_edits(view, edits)
	var labels: Array[String] = []
	for e in edits:
		labels.append("%s|%s" % [(e as LineEdit).text, (e as LineEdit).placeholder_text])
	print("PROBE line_edits=%s" % ", ".join(labels))
	_print_pricing(view, "BAN_DAU")
	var free_input: LineEdit = null
	var price_input: LineEdit = null
	for e in edits:
		var edit := e as LineEdit
		if edit.max_length == 5 and free_input == null:
			free_input = edit
		elif edit.max_length == 6 and price_input == null:
			price_input = edit
	if free_input == null or price_input == null:
		print("PROBE missing_inputs")
		quit(1)
		return
	free_input.grab_focus()
	await process_frame
	_type(free_input, "7")
	await process_frame
	_print_pricing(view, "GO_FREE")
	price_input.grab_focus()
	await process_frame
	_type(price_input, "15")
	await process_frame
	_print_pricing(view, "GO_GIA")
	free_input.grab_focus()
	await process_frame
	price_input.grab_focus()
	await process_frame
	_print_pricing(view, "ROI_O")
	var page_text := _collect_text(view)
	print("PROBE PAGE_HAS_CHUANHAP=%s" % str(page_text.contains("Chưa nhập")))
	# Doi chu trong o nhap kieu IME/dan: doi text ma khong phat text_changed.
	free_input.text = ""
	price_input.text = ""
	for i in range(3):
		await process_frame
	_print_pricing(view, "IM_IM")
	print("PROBE IM_IM_CHUANHAP=%s" % str(_row_texts(view).size() > 0 and str(_row_texts(view)[6]).contains("Chưa nhập")))
	free_input.text = "12"
	for i in range(3):
		await process_frame
	_print_pricing(view, "IM_12")
	price_input.text = "25"
	for i in range(3):
		await process_frame
	_print_pricing(view, "IM_25")
	var title_input: LineEdit = null
	for e in edits:
		if (e as LineEdit).placeholder_text == "Chương 1: Mở đầu":
			title_input = e
	if title_input != null:
		title_input.text = "Chương 1: Khởi hành"
		for i in range(3):
			await process_frame
		print("PROBE TIEU_DE   %s" % str(_row_texts(view)[8]))
	quit(0)


func _collect_text(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is LineEdit:
		out += (node as LineEdit).text + "\n"
	for child in node.get_children():
		out += _collect_text(child)
	return out
