extends RefCounted


static func capture(root: Node) -> Dictionary:
	var state: Dictionary = {}
	if root != null:
		_capture_tree(root, root, state)
	return state


static func restore(root: Node, state: Dictionary) -> void:
	if root == null:
		return
	var controls: Dictionary = {}
	_index_tree(root, root, controls)
	for key in state:
		var entry: Variant = state[key]
		if typeof(entry) != TYPE_DICTIONARY or not controls.has(key):
			continue
		var record: Dictionary = entry
		var control := controls[key] as Control
		if control.get_class() != str(record.get("class", "")):
			continue
		_restore_control(control, record.get("values", {}))


static func _capture_tree(root: Node, node: Node, state: Dictionary) -> void:
	if node is Control:
		var values := _control_values(node as Control)
		if not values.is_empty():
			state[_state_key(root, node)] = {
				"class": node.get_class(),
				"values": values
			}
	for child in node.get_children():
		_capture_tree(root, child, state)


static func _index_tree(root: Node, node: Node, controls: Dictionary) -> void:
	if node is Control and not _control_values(node as Control).is_empty():
		controls[_state_key(root, node)] = node
	for child in node.get_children():
		_index_tree(root, child, controls)


static func _state_key(root: Node, node: Node) -> String:
	var semantic_key := str(node.get_meta("presentation_state_key", ""))
	if not semantic_key.is_empty():
		return "semantic:" + semantic_key
	return "path:" + str(root.get_path_to(node))


static func _control_values(control: Control) -> Dictionary:
	if control is ScrollContainer:
		return {"scroll_vertical": (control as ScrollContainer).scroll_vertical}
	if control is LineEdit:
		var line_edit := control as LineEdit
		return {"text": line_edit.text, "caret_column": line_edit.caret_column}
	if control is TextEdit:
		var text_edit := control as TextEdit
		return {
			"text": text_edit.text,
			"scroll_vertical": text_edit.scroll_vertical,
			"scroll_horizontal": text_edit.scroll_horizontal
		}
	if control is OptionButton:
		return {"selected": (control as OptionButton).selected}
	if control is CheckBox or control is CheckButton:
		return {"button_pressed": (control as BaseButton).button_pressed}
	if control is ItemList:
		return {"selected_items": (control as ItemList).get_selected_items()}
	if control is Range:
		return {"value": (control as Range).value}
	return {}


static func _restore_control(control: Control, values: Dictionary) -> void:
	if control is ScrollContainer and values.has("scroll_vertical"):
		(control as ScrollContainer).scroll_vertical = int(values["scroll_vertical"])
	elif control is LineEdit:
		var line_edit := control as LineEdit
		line_edit.text = str(values.get("text", line_edit.text))
		line_edit.caret_column = clampi(int(values.get("caret_column", line_edit.caret_column)), 0, line_edit.text.length())
	elif control is TextEdit:
		var text_edit := control as TextEdit
		text_edit.text = str(values.get("text", text_edit.text))
		text_edit.scroll_vertical = float(values.get("scroll_vertical", text_edit.scroll_vertical))
		text_edit.scroll_horizontal = int(values.get("scroll_horizontal", text_edit.scroll_horizontal))
	elif control is OptionButton:
		var option := control as OptionButton
		var selected := int(values.get("selected", option.selected))
		if selected >= -1 and selected < option.item_count:
			option.select(selected)
	elif control is CheckBox or control is CheckButton:
		(control as BaseButton).button_pressed = bool(values.get("button_pressed", (control as BaseButton).button_pressed))
	elif control is ItemList:
		var item_list := control as ItemList
		item_list.deselect_all()
		var selected_items: Variant = values.get("selected_items", PackedInt32Array())
		if selected_items is PackedInt32Array:
			for index in selected_items:
				if index >= 0 and index < item_list.item_count:
					item_list.select(index)
	elif control is Range and values.has("value"):
		var range_control := control as Range
		range_control.value = clampf(float(values["value"]), range_control.min_value, range_control.max_value)
