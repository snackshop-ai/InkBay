extends SceneTree

const PresentationState = preload("res://scripts/presentation/presentation_state.gd")

var failures := 0
var probe_app: Node
var rebuilding_callbacks := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var source := VBoxContainer.new()
	get_root().add_child(source)
	var source_controls := _build_controls(source, "source_layout")
	await process_frame
	source_controls["scroll"].scroll_vertical = 123
	source_controls["draft"].text = "Unsaved chapter draft"
	source_controls["edition"].select(2)
	source_controls["checked"].button_pressed = true

	var state: Dictionary = PresentationState.capture(source)
	source.queue_free()
	await process_frame

	var target := VBoxContainer.new()
	get_root().add_child(target)
	var target_controls := _build_controls(target, "mobile_layout")
	await process_frame
	PresentationState.restore(target, state)
	await process_frame

	_expect(target_controls["scroll"].scroll_vertical == 123, "scroll position is restored")
	_expect(target_controls["draft"].text == "Unsaved chapter draft", "draft text is restored")
	_expect(target_controls["edition"].selected == 2, "selection is restored")
	_expect(target_controls["checked"].button_pressed, "checkbox state is restored")

	var app_scene := load("res://main.tscn") as PackedScene
	probe_app = app_scene.instantiate()
	get_root().add_child(probe_app)
	await process_frame
	probe_app.set("nav_key", "reader:probe:1")
	probe_app.set("_nav_rebuild", Callable(self, "_render_probe_view"))
	probe_app.call("_swap", _make_probe_view("initial_layout"), "tab", "explore")
	var app_draft := (probe_app.get("current_view") as Control).get_node("draft") as LineEdit
	app_draft.text = "Draft before profile change"
	var sheet: Dictionary = probe_app.call("open_sheet", "State probe", 400.0)
	var sheet_draft := LineEdit.new()
	sheet_draft.name = "sheet_draft"
	(sheet["box"] as VBoxContainer).add_child(sheet_draft)
	sheet_draft.text = "Open sheet draft"
	var original_sheet := (probe_app.get("sheet_layer") as Control).get_child(0)

	probe_app.call("_rebuild_current_screen")
	await process_frame
	var restored_draft := (probe_app.get("current_view") as Control).get_node("draft") as LineEdit
	_expect(restored_draft.text == "Draft before profile change", "app rerender restores the route draft")
	_expect(str(probe_app.get("nav_key")) == "reader:probe:1", "app rerender retains the route key")
	_expect(rebuilding_callbacks == 1, "render callback runs once during the transition")
	_expect((probe_app.get("sheet_layer") as Control).get_child(0) == original_sheet, "open sheet survives the transition")
	_expect(sheet_draft.text == "Open sheet draft", "open sheet draft remains intact")
	_expect(not bool(probe_app.get("_presentation_rebuilding")), "transition flag is cleared after rendering")
	print("PRESENTATION_STATE_PROBE failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _render_probe_view() -> void:
	if bool(probe_app.get("_presentation_rebuilding")):
		rebuilding_callbacks += 1
	probe_app.call("_swap", _make_probe_view("mobile_layout"), "tab", "explore")


func _make_probe_view(layout_name: String) -> Control:
	var view := VBoxContainer.new()
	var draft := LineEdit.new()
	draft.name = "draft"
	draft.set_meta("presentation_state_key", "route-draft")
	view.add_child(draft)
	view.name = layout_name
	return view


func _build_controls(root: Control, layout_name: String) -> Dictionary:
	var group := VBoxContainer.new()
	group.name = layout_name
	root.add_child(group)

	var scroll := ScrollContainer.new()
	scroll.name = "reader_scroll"
	scroll.custom_minimum_size = Vector2(220, 100)
	scroll.set_meta("presentation_state_key", "reader-scroll")
	var scroll_content := Control.new()
	scroll_content.custom_minimum_size = Vector2(220, 600)
	scroll.add_child(scroll_content)
	group.add_child(scroll)

	var draft := LineEdit.new()
	draft.name = "draft"
	draft.set_meta("presentation_state_key", "chapter-draft")
	group.add_child(draft)

	var edition := OptionButton.new()
	edition.name = "edition"
	edition.set_meta("presentation_state_key", "reader-edition")
	for label in ["English", "Vietnamese", "Japanese"]:
		edition.add_item(label)
	group.add_child(edition)

	var checked := CheckBox.new()
	checked.name = "remember"
	checked.set_meta("presentation_state_key", "remember-setting")
	group.add_child(checked)
	return {"scroll": scroll, "draft": draft, "edition": edition, "checked": checked}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("PRESENTATION_STATE_FAIL " + message)
