class_name AiUiTranslator
extends RefCounted

# Bộ dịch giao diện cho nhóm ngôn ngữ ít phổ biến. Thứ tự tra cứu:
# cache đã sinh cho đúng mã ngôn ngữ + phiên bản giao diện -> từ điển gói ưu
# tiên -> bản tiếng Anh -> chuỗi gốc tiếng Việt. Không bao giờ trả chuỗi rỗng,
# nên một khóa thiếu chỉ làm câu đó rơi về tiếng Anh chứ không vỡ bố cục.

const Glossaries := preload("res://scripts/ui_language_glossaries.gd")
const WorldUi := preload("res://scripts/world_ui_languages.gd")
const World := preload("res://scripts/world_languages_catalog.gd")

## Tăng khi gói giao diện đổi nội dung: cache cũ trong store phải bị bỏ qua thay vì
## đè lên glossary vừa sinh lại.
const UI_SCHEMA_VERSION := 2

static var _cache: Dictionary = {}


static func cache_key(code: String) -> String:
	return "%s:%d" % [code, UI_SCHEMA_VERSION]


static func hydrate(raw: Variant) -> void:
	_cache = {}
	if raw is Dictionary:
		for key in (raw as Dictionary).keys():
			var value: Variant = (raw as Dictionary)[key]
			if value is Dictionary:
				_cache[str(key)] = (value as Dictionary).duplicate(true)


static func snapshot() -> Dictionary:
	return _cache.duplicate(true)


static func cached_entry(code: String) -> Dictionary:
	if not _cache.has(cache_key(code)):
		return {}
	return (_cache[cache_key(code)] as Dictionary).duplicate(true)


static func is_cached(code: String) -> bool:
	return _cache.has(cache_key(code)) and not (_cache[cache_key(code)] as Dictionary).is_empty()


static func has_glossary(code: String) -> bool:
	return Glossaries.has_language(code)


static func translate(vi_text: String, code: String, english_map: Dictionary) -> String:
	var target := World.canonicalize(code)
	if target.is_empty() or target == "vi":
		return vi_text
	# Glossary sinh sẵn là bản chuẩn của phiên bản này, nên phải tra trước cache:
	# cache nằm trong store của người dùng và có thể do lần chạy trước ghi (lúc
	# ngôn ngữ đó chưa có gói), nếu tra cache trước thì bản cũ đè mất bản mới.
	var translated := str((Glossaries.entry(target) as Dictionary).get(vi_text, ""))
	if not translated.is_empty():
		return translated
	var key := cache_key(target)
	var entry: Dictionary = _cache.get(key, {})
	if entry.has(vi_text):
		var hit := str(entry[vi_text])
		if not hit.is_empty():
			return hit
	if translated.is_empty():
		translated = str(english_map.get(vi_text, ""))
	if translated.is_empty():
		translated = vi_text
	entry[vi_text] = translated
	_cache[key] = entry
	return translated


static func ensure_locale(vi_keys: Array, code: String, english_map: Dictionary) -> Dictionary:
	var target := World.canonicalize(code)
	if target.is_empty():
		return {}
	for vi_text in vi_keys:
		translate(str(vi_text), target, english_map)
	return cached_entry(target)
