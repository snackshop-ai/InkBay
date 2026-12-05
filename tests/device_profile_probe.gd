extends SceneTree

const DeviceProfile = preload("res://scripts/presentation/device_profile.gd")

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(DeviceProfile.resolve(959.0, false, false, false, false) == "mobile", "959px selects Mobile")
	_expect(DeviceProfile.resolve(960.0, false, false, false, false) == "desktop", "960px without mobile signals selects Desktop")
	_expect(DeviceProfile.resolve(1280.0, true, false, false, false) == "mobile", "coarse pointer selects Mobile")
	_expect(DeviceProfile.resolve(1280.0, false, true, false, false) == "mobile", "touch availability selects Mobile")
	_expect(DeviceProfile.resolve(1280.0, false, false, true, false) == "mobile", "mobile UA selects Mobile")
	_expect(DeviceProfile.resolve(1280.0, false, false, false, true) == "mobile", "Pi Browser selects Mobile")
	_expect(DeviceProfile.resolve(1280.0, false, false, false, false) == "desktop", "wide fine-pointer browser selects Desktop")
	var packed := load("res://main.tscn") as PackedScene
	var app := packed.instantiate() as Node
	get_root().add_child(app)
	await process_frame
	app.call("_handle_pi_event", "ui-device-profile", {
		"mobile_user_agent": false,
		"pi_browser": true,
		"coarse_pointer": false,
		"touch_available": false
	})
	var profile_service := app.get("device_profile") as Node
	var web_hints: Dictionary = profile_service.get("_web_hints")
	_expect(bool(web_hints.get("pi_browser", false)), "Pi browser event reaches the device profile service")
	print("DEVICE_PROFILE_PROBE failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("DEVICE_PROFILE_FAIL " + message)
