class_name DeviceProfile
extends Node

signal profile_changed(profile: String)

const MOBILE := "mobile"
const DESKTOP := "desktop"
const MOBILE_WIDTH_LIMIT := 960.0

var profile := ""
var _viewport: Viewport
var _web_hints: Dictionary = {}


static func resolve(
		width: float,
		coarse_pointer: bool,
		touch_available: bool,
		mobile_user_agent: bool,
		pi_browser: bool
) -> String:
	if width < MOBILE_WIDTH_LIMIT or coarse_pointer or touch_available or mobile_user_agent or pi_browser:
		return MOBILE
	return DESKTOP


func configure(viewport: Viewport) -> void:
	if _viewport == viewport:
		refresh()
		return
	if _viewport != null and _viewport.size_changed.is_connected(refresh):
		_viewport.size_changed.disconnect(refresh)
	_viewport = viewport
	if _viewport != null:
		_viewport.size_changed.connect(refresh)
	refresh()


func update_web_hints(hints: Dictionary) -> void:
	_web_hints = {
		"mobile_user_agent": bool(hints.get("mobile_user_agent", false)),
		"pi_browser": bool(hints.get("pi_browser", false)),
		"coarse_pointer": bool(hints.get("coarse_pointer", false)),
		"touch_available": bool(hints.get("touch_available", false))
	}
	refresh()


func refresh() -> void:
	var target_viewport := _viewport
	if target_viewport == null:
		target_viewport = get_viewport()
	var width := target_viewport.get_visible_rect().size.x if target_viewport != null else 0.0
	var native_touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	var next_profile := resolve(
		width,
		bool(_web_hints.get("coarse_pointer", false)),
		native_touch or bool(_web_hints.get("touch_available", false)),
		bool(_web_hints.get("mobile_user_agent", false)),
		bool(_web_hints.get("pi_browser", false))
	)
	if profile == next_profile:
		return
	profile = next_profile
	profile_changed.emit(profile)
