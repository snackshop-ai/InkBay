extends SceneTree

const PROFILE_BLOCKS := [
	"LoginProfileBlock",
	"InviteCodeBlock",
	"CertificatesBlock",
	"AboutPlatformBlock",
	"SettingsBlock"
]

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	if packed == null:
		_expect(false, "main scene loads")
		_finish()
		return

	var app := packed.instantiate() as Control
	get_root().add_child(app)
	for _frame in 10:
		await process_frame

	for profile in ["mobile", "desktop"]:
		app.call("_on_device_profile_changed", profile)
		await process_frame
		app.call("show_profile")
		await process_frame
		await process_frame
		_check_profile_order(app.get("current_view") as Control, profile)

	app.queue_free()
	await process_frame
	_finish()


func _check_profile_order(view: Control, profile: String) -> void:
	if view == null:
		_expect(false, "%s profile view is present" % profile)
		return

	var section_parent: Node
	var last_index := -1
	for block_name in PROFILE_BLOCKS:
		var block := view.find_child(block_name, true, false)
		if block == null:
			_expect(false, "%s contains %s" % [profile, block_name])
			return
		if section_parent == null:
			section_parent = block.get_parent()
		if block.get_parent() != section_parent:
			_expect(false, "%s sections share one vertical column" % profile)
			return
		var block_index: int = section_parent.get_children().find(block)
		if block_index <= last_index:
			_expect(false, "%s sections follow the requested order" % profile)
			return
		last_index = block_index
	_expect(true, "%s sections follow the requested order" % profile)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("PROFILE_LAYOUT_FAIL " + message)


func _finish() -> void:
	print("PROFILE_LAYOUT_PROBE failures=%d" % failures)
	call_deferred("quit", 1 if failures > 0 else 0)
