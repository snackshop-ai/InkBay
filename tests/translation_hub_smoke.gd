extends RefCounted

## Smoke test cho cổng Dịch thuật 2 vai trò trong Sáng tác:
## tab chỉ có 2 nút vai trò và mỗi nút mở đúng màn hình đích.

const HUB := preload("res://scripts/translation_hub_data.gd")


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_cards(out)
	_check_navigation(out)
	_check_targets(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_cards(out: Dictionary) -> void:
	_check(out, "hub_author_title", HUB.card_title(HUB.ROLE_AUTHOR) == "Dành cho tác giả", HUB.card_title(HUB.ROLE_AUTHOR))
	_check(out, "hub_portal_title", HUB.card_title(HUB.ROLE_PORTAL) == "Dành cho dịch giả và độc giả", HUB.card_title(HUB.ROLE_PORTAL))
	_check(out, "hub_unknown_title_empty", HUB.card_title("unknown").is_empty(), HUB.card_title("unknown"))
	_check(out, "hub_author_screen", HUB.screen_for(HUB.ROLE_AUTHOR) == HUB.SCREEN_CREATOR, HUB.screen_for(HUB.ROLE_AUTHOR))
	_check(out, "hub_portal_screen", HUB.screen_for(HUB.ROLE_PORTAL) == HUB.SCREEN_PORTAL, HUB.screen_for(HUB.ROLE_PORTAL))
	_check(out, "hub_unknown_screen_empty", HUB.screen_for("unknown").is_empty(), HUB.screen_for("unknown"))


func _check_navigation(out: Dictionary) -> void:
	var tab := _read("res://scripts/mobile/creator_translation_tab.gd")
	var studio := _read("res://scripts/mobile/m_studio.gd")
	var translator := _read("res://scripts/mobile/m_translator.gd")
	_check(out, "nav_tab_two_roles", tab.contains("[DATA.ROLE_AUTHOR, DATA.ROLE_PORTAL]"), "2 vai trò")
	_check(out, "nav_tab_author_target", tab.contains("app.show_creator_translation()"), "author target")
	_check(out, "nav_tab_portal_target", tab.contains("app.show_translator_portal(\"overview\")"), "portal target")
	_check(out, "nav_tab_no_inline", not tab.contains("build_inline") and not tab.contains("CreatorTranslationScreen.new().build"), "inline view")
	_check(out, "nav_tab_no_detail_sheet", not tab.contains("Xem chi tiết") and not tab.contains("_open_detail"), "detail sheet")
	_check(out, "nav_studio_mounts_tab", studio.contains("CreatorTranslationTab.new().build(app, col)"), "mount")
	_check(out, "nav_translator_inline_removed", not translator.contains("func build_inline") and not translator.contains("inline_mode"), "build_inline")


func _check_targets(out: Dictionary) -> void:
	var app_source := _read("res://scripts/app.gd")
	var creator_view := _read("res://scripts/mobile/creator_translation_view.gd")
	_check(out, "target_app_creator", app_source.contains("func show_creator_translation"), "show_creator_translation")
	_check(out, "target_app_portal", app_source.contains("func show_translator_portal"), "show_translator_portal")
	_check(out, "target_creator_view_mounts", creator_view.contains("CreatorTranslationScreen.new().build(app, col)"), "creator view")
	_check(out, "target_creator_view_back", creator_view.contains("app.go_back()"), "back")
	_check(out, "target_no_dead_hub_screen", not FileAccess.file_exists("res://scripts/mobile/m_translation_hub.gd"), "m_translation_hub.gd")


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed
