class_name LanguageResolver
extends RefCounted

# Ba lớp ngôn ngữ tách biệt:
#   appLanguage      - nhãn giao diện, fallback về English nếu chưa có bộ dịch đầy đủ
#   certifiedLanguages - mỗi ngôn ngữ ISO lowercase giữ riêng 4 loại chứng chỉ
#   original/target  - ngôn ngữ truyện và slot dịch, không bao giờ bị ghi đè
# Lớp này chỉ đọc danh mục; nó không sửa dữ liệu truyện hay chứng chỉ.

const World := preload("res://scripts/world_languages_catalog.gd")
const EXAM_LANGUAGES := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]


static func resolve_ui_language(code: String) -> String:
	var canonical := World.canonicalize(code)
	return canonical if World.has_full_ui(canonical) else World.FALLBACK_UI_LANGUAGE


static func normalize_app_language(code: String) -> String:
	var canonical := World.canonicalize(code)
	return canonical if not canonical.is_empty() else World.DEFAULT_APP_LANGUAGE


static func is_known(code: String) -> bool:
	return not World.canonicalize(code).is_empty()


static func is_exam_language(code: String) -> bool:
	return EXAM_LANGUAGES.has(World.canonicalize(code))


static func exam_support(code: String) -> Dictionary:
	var canonical := World.canonicalize(code)
	if canonical.is_empty():
		return {"status": "UNKNOWN_LANGUAGE", "ready": false}
	if is_exam_language(canonical):
		return {"status": "READY", "ready": true, "code": canonical}
	return {"status": "BANK_PENDING", "ready": false, "code": canonical}


static func language_name(code: String, ui_language: String = "vi") -> String:
	var row := World.find(code)
	if row.is_empty():
		var canonical := World.canonicalize(code)
		return canonical.to_upper() if not canonical.is_empty() else "—"
	if ui_language == "vi":
		return str(row.get("vi", row.get("en", "")))
	return str(row.get("en", ""))


static func english_name(code: String) -> String:
	var row := World.find(code)
	return str(row.get("en", World.canonicalize(code).to_upper()))


static func native_name(code: String) -> String:
	return str(World.find(code).get("native", ""))


static func flag(code: String) -> String:
	return str(World.find(code).get("flag", ""))


static func bcp47(code: String) -> String:
	var row := World.find(code)
	return str(row.get("bcp47", World.canonicalize(code)))


static func text_direction(code: String) -> String:
	return str(World.find(code).get("dir", "ltr"))


static func is_rtl(code: String) -> bool:
	return text_direction(code) == "rtl"


static func describe_layers(app_language: String, certified_languages: Array, original_language: String, target_language: String = "", exam_language: String = "") -> Dictionary:
	var requested := World.canonicalize(app_language)
	var ui := resolve_ui_language(requested)
	var out := {
		"app": {
			"code": requested if not requested.is_empty() else World.DEFAULT_APP_LANGUAGE,
			"name": language_name(requested, ui),
			"fallback": ui != requested,
			"ui_language": ui,
		},
		"certified": [],
		"exam": {"code": World.canonicalize(exam_language), "name": language_name(exam_language, ui)},
		"original": {"code": World.canonicalize(original_language), "name": language_name(original_language, ui)},
	}
	for entry in certified_languages:
		var code := World.canonicalize(str(entry))
		if code.is_empty():
			continue
		out["certified"].append({"code": code, "name": language_name(code, ui)})
	if not target_language.is_empty():
		out["target"] = {"code": World.canonicalize(target_language), "name": language_name(target_language, ui)}
	return out
