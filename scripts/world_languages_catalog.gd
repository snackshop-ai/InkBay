class_name WorldLanguages
extends RefCounted

# Danh mục ngôn ngữ toàn cầu (ISO 639 / BCP-47). Dữ liệu nằm trong
# world_languages_data.gd (sinh từ bản web). Lớp này chỉ tra cứu, tìm kiếm
# và chuẩn hoá mã ngôn ngữ, không đọc/ghi trạng thái nào của người dùng.

const DATA := preload("res://scripts/world_languages_data.gd")
const DEFAULT_APP_LANGUAGE := "en"
const FALLBACK_UI_LANGUAGE := "en"

const ACCENTS := {
	"à": "a", "á": "a", "ạ": "a", "ả": "a", "ã": "a", "â": "a", "ầ": "a", "ấ": "a",
	"ậ": "a", "ẩ": "a", "ẫ": "a", "ă": "a", "ằ": "a", "ắ": "a", "ặ": "a", "ẳ": "a",
	"ẵ": "a", "ä": "a", "å": "a", "ā": "a", "è": "e", "é": "e", "ẹ": "e", "ẻ": "e",
	"ẽ": "e", "ê": "e", "ề": "e", "ế": "e", "ệ": "e", "ể": "e", "ễ": "e", "ë": "e",
	"ē": "e", "ę": "e", "ì": "i", "í": "i", "ị": "i", "ỉ": "i", "ĩ": "i", "î": "i",
	"ï": "i", "ī": "i", "ò": "o", "ó": "o", "ọ": "o", "ỏ": "o", "õ": "o", "ô": "o",
	"ồ": "o", "ố": "o", "ộ": "o", "ổ": "o", "ỗ": "o", "ơ": "o", "ờ": "o", "ớ": "o",
	"ợ": "o", "ở": "o", "ỡ": "o", "ö": "o", "ō": "o", "ø": "o", "ù": "u", "ú": "u",
	"ụ": "u", "ủ": "u", "ũ": "u", "ư": "u", "ừ": "u", "ứ": "u", "ự": "u", "ử": "u",
	"ữ": "u", "ü": "u", "ū": "u", "ỳ": "y", "ý": "y", "ỵ": "y", "ỷ": "y", "ỹ": "y",
	"ÿ": "y", "đ": "d", "ñ": "n", "ç": "c", "ß": "ss", "æ": "ae", "œ": "oe", "ş": "s",
	"ğ": "g", "ı": "i", "ł": "l", "ř": "r", "č": "c", "š": "s", "ž": "z", "ě": "e",
	"ů": "u", "ą": "a", "ć": "c", "ń": "n", "ś": "s", "ź": "z", "ż": "z"
}

# ISO 639-2/3 aliases mapped to the current BCP-47 code.
const LEGACY_ALIASES := {
	"iw": "he", "in": "id", "ji": "yi", "mo": "ro", "fil": "tl", "nb": "no", "nn": "no",
	"cmn": "zh", "zho": "zh", "chi": "zh", "jpn": "ja", "kor": "ko", "vie": "vi", "eng": "en",
	"deu": "de", "ger": "de", "fra": "fr", "fre": "fr", "spa": "es", "por": "pt", "rus": "ru",
	"ara": "ar", "hin": "hi", "tha": "th", "ind": "id", "zsm": "ms", "zhcn": "zh",
	"zhhans": "zh", "zhhant": "zh"
}

static var _rows: Array = []
static var _by_code: Dictionary = {}
static var _index: Array = []


static func _ensure() -> void:
	if not _by_code.is_empty():
		return
	_rows = []
	_by_code = {}
	_index = []
	for item in DATA.LANGUAGES:
		var row: Dictionary = item
		var code := str(row.get("code", "")).to_lower()
		if code.is_empty():
			continue
		_rows.append(row)
		_by_code[code] = row
		_index.append({
			"code": code,
			"bcp47": str(row.get("bcp47", code)).to_lower(),
			"en": normalize_search_text(str(row.get("en", ""))),
			"native": normalize_search_text(str(row.get("native", ""))),
			"vi": normalize_search_text(str(row.get("vi", ""))),
			"aliases": _normalised_aliases(row.get("aliases", [])),
		})


static func _normalised_aliases(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for alias in raw:
			var text := normalize_search_text(str(alias))
			if not text.is_empty():
				out.append(text)
	return out


static func normalize_search_text(value: String) -> String:
	var lowered := value.strip_edges().to_lower()
	var out := ""
	for i in lowered.length():
		var ch := lowered.substr(i, 1)
		out += str(ACCENTS.get(ch, ch))
	return out.strip_edges()


static func all() -> Array:
	_ensure()
	return _rows.duplicate()


static func count() -> int:
	_ensure()
	return _rows.size()


static func find(code: String) -> Dictionary:
	_ensure()
	return _by_code.get(canonicalize(code), {})


static func has(code: String) -> bool:
	_ensure()
	return _by_code.has(canonicalize(code))


static func _legacy_target(key: String) -> String:
	var data_legacy: Dictionary = DATA.LEGACY
	if data_legacy.has(key):
		return str(data_legacy[key])
	if LEGACY_ALIASES.has(key):
		return str(LEGACY_ALIASES[key])
	return ""


static func canonicalize(code: String) -> String:
	_ensure()
	var value := code.strip_edges().to_lower().replace("_", "-")
	if value.is_empty():
		return ""
	if _by_code.has(value):
		return value
	var mapped := _legacy_target(value)
	if not mapped.is_empty() and _by_code.has(mapped):
		return mapped
	var primary := value.split("-")[0]
	if _by_code.has(primary):
		return primary
	var mapped_primary := _legacy_target(primary)
	if not mapped_primary.is_empty() and _by_code.has(mapped_primary):
		return mapped_primary
	for row in _rows:
		var bcp := str(row.get("bcp47", "")).to_lower()
		if bcp == value:
			return str(row.get("code", ""))
	return ""


static func has_full_ui(code: String) -> bool:
	var row := find(code)
	return bool(row.get("has_ui", false))


static func ui_codes() -> Array:
	_ensure()
	var out: Array = []
	for row in _rows:
		if bool(row.get("has_ui", false)):
			out.append(str(row.get("code", "")))
	return out


static func search(query: String) -> Array:
	_ensure()
	var needle := normalize_search_text(query)
	if needle.is_empty():
		var sorted := _rows.duplicate()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return str(a.get("en", "")).naturalnocasecmp_to(str(b.get("en", ""))) < 0
		)
		return sorted
	var scored: Array = []
	var exact_code := canonicalize(query)
	for entry in _index:
		var row: Dictionary = entry
		var score := _score(row, needle)
		if not exact_code.is_empty() and str(row.get("code", "")) == exact_code:
			score = 0
		if score < 99:
			scored.append({"score": score, "row": row, "code": str(row.get("code", ""))})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) < int(b["score"])
		return str(a["code"]) < str(b["code"])
	)
	var out: Array = []
	for item in scored:
		out.append(_by_code[str(item["code"])])
	return out


static func _score(entry: Dictionary, needle: String) -> int:
	if str(entry.get("code", "")) == needle:
		return 0
	if str(entry.get("code", "")).begins_with(needle):
		return 1
	if str(entry.get("bcp47", "")) == needle:
		return 2
	if str(entry.get("en", "")).begins_with(needle):
		return 3
	if str(entry.get("native", "")).begins_with(needle):
		return 4
	if str(entry.get("vi", "")).begins_with(needle):
		return 5
	for alias in entry.get("aliases", []):
		if str(alias).begins_with(needle):
			return 6
	var haystack := " ".join([
		str(entry.get("code", "")),
		str(entry.get("bcp47", "")),
		str(entry.get("en", "")),
		str(entry.get("native", "")),
		str(entry.get("vi", "")),
		" ".join(entry.get("aliases", [])),
	])
	return 7 if haystack.contains(needle) else 99
