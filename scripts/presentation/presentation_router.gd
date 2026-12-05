extends RefCounted

const DESKTOP := "desktop"
const MOBILE := "mobile"
const DesktopShell = preload("res://scripts/presentation/desktop_shell.gd")
const MobileShell = preload("res://scripts/presentation/mobile_shell.gd")
const EXACT_ROUTES := [
	"tab:explore", "tab:library", "tab:studio", "tab:wallet", "tab:profile",
	"publish_story", "creator_translation", "story_staking", "report_center",
	"settings"
]
const ROUTE_PREFIXES := [
	"edit_story:", "write_chapter:", "comic:", "translator_center:",
	"translator_portal:", "review_center:", "assessment:", "exam:",
	"translator_cert:", "moderator_cert:", "reviewer_cert:", "search:",
	"story:", "comic_reader:", "reader:"
]


static func is_desktop(profile: String) -> bool:
	return profile == DESKTOP


static func build_nav(profile: String, tab_item_factory: Callable, tabs: Array) -> Panel:
	if is_desktop(profile):
		return DesktopShell.build_nav(tab_item_factory, tabs)
	return MobileShell.build_nav(tab_item_factory, tabs)


static func layout_nav(profile: String, nav: Control, shell_width: float, shell_height: float) -> void:
	if is_desktop(profile):
		DesktopShell.layout_nav(nav, shell_width, shell_height)
	else:
		MobileShell.layout_nav(nav, shell_width, shell_height)


static func supports_route(route_key: String) -> bool:
	if EXACT_ROUTES.has(route_key):
		return true
	for prefix in ROUTE_PREFIXES:
		if route_key.begins_with(prefix):
			return true
	return false


static func bind_view(route_key: String, profile: String, view: Control) -> bool:
	if not supports_route(route_key) or not [DESKTOP, MOBILE].has(profile):
		return false
	view.set_meta("presentation_profile", profile)
	view.set_meta("presentation_route", route_key)
	return true
