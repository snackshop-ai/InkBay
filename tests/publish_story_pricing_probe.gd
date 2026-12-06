extends SceneTree

## Probe: mo man Dang truyen moi bang tai khoan Sim "Anh" roi doi so chuong
## mien phi / gia mo khoa, de bat loi lam mat hien thi.
## Chay: Summer.exe --headless -s res://tests/publish_story_pricing_probe.gd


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


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _click(ctrl: Control) -> void:
	var pos := ctrl.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	get_root().push_input(down)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	get_root().push_input(up)
	await process_frame


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	var app: Node = root_node
	app._switch_sandbox_account("author_anh")
	await process_frame
	print("PROBE account=%s role=%s author=%s" % [str(app.current_user_id), str(app.store.current_role), str(app.store.creator_author)])
	app.show_publish_story()
	for i in range(8):
		await process_frame
	var view := _find_view(app)
	print("PROBE view_found=%s" % str(view != null))
	if view == null:
		quit(1)
		return
	_dump(view, "TRUOC")
	view.set_free_chapters(5)
	for i in range(8):
		await process_frame
	_dump(view, "SAU_FREE")
	view.set_chapter_price(12)
	for i in range(8):
		await process_frame
	_dump(view, "SAU_PRICE")
	var chip := _find_button(view, "10 chương")
	print("PROBE chip_10_found=%s" % str(chip != null))
	if chip != null:
		await _click(chip)
	for i in range(8):
		await process_frame
	_dump(view, "CLICK_10")
	var chip_zero := _find_button(view, "0 chương")
	print("PROBE chip_0_found=%s" % str(chip_zero != null))
	if chip_zero != null:
		await _click(chip_zero)
	for i in range(8):
		await process_frame
	_dump(view, "CLICK_0")
	var free_input := _find_line_edit(view, str(view.draft.get("free_chapters_count")))
	print("PROBE free_input_found=%s" % str(free_input != null))
	if free_input != null:
		free_input.grab_focus()
		await process_frame
		free_input.text = "7"
		free_input.text_changed.emit("7")
		free_input.focus_exited.emit()
	for i in range(8):
		await process_frame
	_dump(view, "FOCUS_OUT_FREE")
	var price_input := _find_line_edit(view, str(view.draft.get("chapter_price_ink")))
	print("PROBE price_input_found=%s" % str(price_input != null))
	if price_input != null:
		price_input.grab_focus()
		await process_frame
		price_input.text = "15"
		price_input.text_changed.emit("15")
		price_input.focus_exited.emit()
	for i in range(8):
		await process_frame
	_dump(view, "FOCUS_OUT_PRICE")
	quit(0)


func _find_line_edit(node: Node, text: String) -> LineEdit:
	if node is LineEdit and (node as LineEdit).text == text:
		return node
	for child in node.get_children():
		var found := _find_line_edit(child, text)
		if found != null:
			return found
	return null


func _dump(view: Node, tag: String) -> void:
	var scroll: Control = view.page_scroll if is_instance_valid(view.page_scroll) else null
	var scroll_size := scroll.size if scroll != null else Vector2.ZERO
	var visible_children := 0
	if scroll != null:
		for child in scroll.get_children():
			if child is Control and (child as Control).visible:
				visible_children += 1
	print("PROBE %-10s visible=%s children=%d scroll=%s scroll_children=%d free=%s price=%s" % [
		tag, str(view.visible), view.get_child_count(), str(scroll_size), visible_children,
		str(view.draft.get("free_chapters_count", -1)), str(view.draft.get("chapter_price_ink", -1))])
	var names: Array[String] = []
	for child in view.get_children():
		names.append("%s/%s" % [child.name, child.get_class()])
	print("PROBE %-10s child_names=%s" % [tag, ", ".join(names)])
