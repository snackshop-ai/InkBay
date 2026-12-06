extends SceneTree

const DesktopShellScript = preload("res://scripts/presentation/desktop_shell.gd")
const TAB_KEYS := ["explore", "library", "studio", "wallet", "profile"]

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	if packed == null:
		_expect(false, "main.tscn loads")
		_finish()
		return

	var app := packed.instantiate() as Control
	get_root().add_child(app)
	await process_frame
	app.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var store = app.get("store")
	store.set("stories", [])

	await _check_mobile(app, Vector2(390.0, 844.0))
	await _check_mobile(app, Vector2(360.0, 780.0))
	await _check_desktop(app)
	await _check_wide_touch_mobile(app)
	app.call("_on_device_profile_changed", "desktop")

	app.call("go_tab", "profile")
	await process_frame
	_expect(str(app.get("active_tab")) == "profile", "Profile tab remains routable")
	app.call("go_tab", "explore")
	await process_frame
	app.queue_free()
	await process_frame
	_finish()


func _check_mobile(app: Control, viewport: Vector2) -> void:
	app.call("_on_device_profile_changed", "mobile")
	app.size = viewport
	app.call("_layout")
	await process_frame

	var nav := app.get("nav") as Control
	var phone := app.get("phone") as Control
	var scale_factor := phone.scale.x
	var row := nav.get_child(0) as HBoxContainer
	var entries: Dictionary = app.get("tab_items")

	_expect(nav.size.x * scale_factor >= viewport.x - 30.0, "mobile dock matches the near-full CiDi phone width")
	_expect(nav.size.x * scale_factor <= viewport.x - 18.0, "mobile dock keeps a visible side inset")
	_expect(nav.size.y * scale_factor >= 88.0 and nav.size.y * scale_factor <= 100.0, "mobile dock matches the CiDi phone height")
	_expect(row.get_child_count() == TAB_KEYS.size(), "all five tab items are present")
	var active_item := entries["explore"]["item"] as PanelContainer
	var active_style := active_item.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(active_style.bg_color == UiKit.ACCENT_SOFT, "active mobile tab highlights its full target")

	for index in range(TAB_KEYS.size()):
		var item := row.get_child(index) as Control
		var entry: Dictionary = entries[TAB_KEYS[index]]
		var label := entry["label"] as Label
		var icon := entry["icon"] as NavIcon
		_expect(item.custom_minimum_size.y * scale_factor >= 88.0, "%s has a large mobile touch target" % TAB_KEYS[index])
		_expect(label.visible and label.get_theme_font_size("font_size") >= 21, "%s label is prominent" % TAB_KEYS[index])
		var label_font := label.get_theme_font("font")
		var label_width := label_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
		_expect(label_width <= label.size.x + 1.0, "%s label fits its mobile tab" % TAB_KEYS[index])
		_expect(icon.custom_minimum_size.x >= 42.0 and icon.custom_minimum_size.y >= 42.0, "%s icon is prominent" % TAB_KEYS[index])
		_expect(icon.draw_scale >= 1.9, "%s icon drawing scales with its slot" % TAB_KEYS[index])

	var before := nav.size
	app.call("go_tab", "explore")
	await process_frame
	_expect((nav.size - before).length() < 0.1, "empty Explore state does not resize the dock")
	var sheet: Dictionary = app.call("open_sheet", "Layout probe", 260.0)
	var sheet_panel := sheet["panel"] as Control
	await process_frame
	_expect(is_equal_approx(sheet_panel.size.x, nav.size.x), "mobile sheets match the five-tab display width")
	app.call("_close_sheets")


func _check_desktop(app: Control) -> void:
	app.call("_on_device_profile_changed", "desktop")
	app.size = Vector2(1280.0, 800.0)
	app.call("_layout")
	await process_frame

	var nav := app.get("nav") as Control
	var entries: Dictionary = app.get("tab_items")
	var explore_label := (entries["explore"] as Dictionary)["label"] as Label
	var explore_icon := (entries["explore"] as Dictionary)["icon"] as NavIcon
	var active_item := entries["explore"]["item"] as PanelContainer
	var active_style := active_item.get_theme_stylebox("panel") as StyleBoxFlat
	var content := app.get("content") as Control
	_expect(is_equal_approx(nav.size.x, DesktopShellScript.CONTENT_MAX_WIDTH), "desktop dock matches the content column width")
	_expect(is_equal_approx(content.size.x, DesktopShellScript.CONTENT_MAX_WIDTH), "desktop content uses the centered narrow column")
	_expect(is_equal_approx(nav.position.x, content.position.x), "desktop dock aligns with the content column")
	_expect(is_equal_approx(nav.size.y, 72.0), "desktop dock uses the enlarged height")
	_expect(is_equal_approx(nav.position.x, 260.0), "desktop dock remains centered")
	_expect(explore_label.get_theme_font_size("font_size") >= 20, "desktop labels are prominent")
	_expect(explore_icon.custom_minimum_size.x >= 28.0 and explore_icon.custom_minimum_size.y >= 28.0, "desktop icons are prominent")
	_expect(active_style.bg_color == UiKit.ACCENT_SOFT, "active desktop tab highlights its full target")
	_expect(explore_icon.draw_scale >= 1.45, "desktop icon drawing scales with its slot")
	for key in TAB_KEYS:
		var item := (entries[key] as Dictionary)["item"] as Control
		_expect(item.custom_minimum_size.y >= 60.0, "%s has an enlarged desktop target" % key)
	var sheet: Dictionary = app.call("open_sheet", "Layout probe", 260.0)
	var sheet_panel := sheet["panel"] as Control
	await process_frame
	_expect(is_equal_approx(sheet_panel.size.x, nav.size.x), "desktop sheets match the five-tab display width")
	app.size = Vector2(700.0, 800.0)
	app.call("_layout")
	await process_frame
	_expect(is_equal_approx(sheet_panel.size.x, nav.size.x), "open desktop sheets stay bounded after resizing")
	app.call("_close_sheets")


func _check_wide_touch_mobile(app: Control) -> void:
	app.size = Vector2(1280.0, 800.0)
	var profile_service := app.get("device_profile") as Node
	profile_service.call("update_web_hints", {})
	app.call("_on_device_profile_changed", str(profile_service.get("profile")))
	profile_service.call("update_web_hints", {"coarse_pointer": true})
	await process_frame
	app.call("_layout")
	await process_frame

	var nav := app.get("nav") as Control
	_expect(str(app.get("presentation_profile")) == "mobile", "wide touch input selects Mobile presentation")
	_expect(nav.size.y >= 92.0, "wide touch input keeps the enlarged Mobile dock")
	_expect(nav.size.x <= 720.0, "wide touch input keeps the Mobile dock comfortably bounded")
	var entries: Dictionary = app.get("tab_items")
	for key in TAB_KEYS:
		var item := (entries[key] as Dictionary)["item"] as Control
		_expect(item.custom_minimum_size.y * (app.get("phone") as Control).scale.y >= 48.0, "%s keeps a touch target on wide Mobile" % key)
	var sheet: Dictionary = app.call("open_sheet", "Layout probe", 260.0)
	var sheet_panel := sheet["panel"] as Control
	await process_frame
	_expect(is_equal_approx(sheet_panel.size.x, nav.size.x), "wide-touch mobile sheets match the dock width")
	_expect(sheet_panel.position.y + sheet_panel.size.y <= float(app.get("shell_h")) + 1.0, "wide-touch mobile sheets stay inside the logical screen")
	app.call("_close_sheets")


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("MOBILE_NAV_FAIL " + message)


func _finish() -> void:
	print("MOBILE_NAV_PROBE failures=%d" % failures)
	call_deferred("quit", 1 if failures > 0 else 0)
