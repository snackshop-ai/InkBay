class_name CertifiedLanguages
extends RefCounted

# Lớp dữ liệu chuẩn cho certifiedLanguages: mỗi ngôn ngữ ISO (lowercase) giữ
# trạng thái độc lập của 4 loại chứng chỉ. Đây là nguồn duy nhất cho mọi cổng
# quyền thi / dịch / đánh giá / kiểm duyệt. appLanguage không bao giờ đi vào đây.

const World := preload("res://scripts/world_languages_catalog.gd")

const KIND_NATIVE := "native"
const KIND_TRANSLATOR := "translator"
const KIND_EVALUATION := "evaluation"
const KIND_MODERATION := "moderation"
const KINDS := [KIND_NATIVE, KIND_TRANSLATOR, KIND_EVALUATION, KIND_MODERATION]

const STATUS_ACTIVE := "ACTIVE"
const STATUS_PENDING := "PENDING_REVIEW"
const STATUS_NONE := "NONE"

const STATUS_FIELD := {
	KIND_NATIVE: "nativeStatus",
	KIND_TRANSLATOR: "translatorStatus",
	KIND_EVALUATION: "evaluationStatus",
	KIND_MODERATION: "moderationStatus"
}


static func normalize_language(code: Variant) -> String:
	var raw := str(code).strip_edges().to_lower().replace("_", "-")
	if raw.is_empty():
		return ""
	var canonical := World.canonicalize(raw)
	if not canonical.is_empty():
		return canonical
	return raw.split("-")[0]


static func normalize_status(raw: Variant) -> String:
	var key := str(raw).strip_edges().to_upper().replace("-", "_").replace(" ", "_")
	if key in ["ACTIVE", "PASS", "PASSED", "VERIFIED", "APPROVED", "ELIGIBLE"]:
		return STATUS_ACTIVE
	if key in ["PENDING", "PENDING_REVIEW", "UNDER_REVIEW", "WAITING", "WAITING_REVIEW"]:
		return STATUS_PENDING
	return STATUS_NONE


static func status_field(kind: String) -> String:
	return str(STATUS_FIELD.get(kind, "nativeStatus"))


static func empty_map() -> Dictionary:
	return {}


static func blank_record(language: String) -> Dictionary:
	return {
		"language": normalize_language(language),
		"nativeStatus": STATUS_NONE,
		"translatorStatus": STATUS_NONE,
		"evaluationStatus": STATUS_NONE,
		"moderationStatus": STATUS_NONE
	}


static func record(map: Dictionary, language: Variant) -> Dictionary:
	var code := normalize_language(language)
	if code.is_empty():
		return {}
	if not map.has(code):
		map[code] = blank_record(code)
	var row: Dictionary = map[code]
	row["language"] = code
	for kind in KINDS:
		var field := status_field(kind)
		row[field] = normalize_status(row.get(field, STATUS_NONE))
	return row


static func merge_status(first: Variant, second: Variant) -> String:
	var a := normalize_status(first)
	var b := normalize_status(second)
	if a == STATUS_ACTIVE or b == STATUS_ACTIVE:
		return STATUS_ACTIVE
	if a == STATUS_PENDING or b == STATUS_PENDING:
		return STATUS_PENDING
	return STATUS_NONE


static func status(map: Dictionary, language: Variant, kind: String) -> String:
	var row := record(map, language)
	if row.is_empty():
		return STATUS_NONE
	return normalize_status(row.get(status_field(kind), STATUS_NONE))


static func set_status(map: Dictionary, language: Variant, kind: String, value: Variant) -> Dictionary:
	var row := record(map, language)
	if row.is_empty():
		return {}
	row[status_field(kind)] = normalize_status(value)
	return row


static func languages_with(map: Dictionary, kind: String, value: String = STATUS_ACTIVE) -> Array:
	var out: Array = []
	var wanted := normalize_status(value)
	for key in map.keys():
		var row := record(map, str(key))
		if row.is_empty():
			continue
		if normalize_status(row.get(status_field(kind), STATUS_NONE)) == wanted:
			out.append(str(row.get("language", key)))
	out.sort()
	return out


static func pair_parts(pair: Variant) -> Array:
	var text := str(pair).strip_edges().to_lower().replace("\u2013", "-").replace("\u2014", "-").replace("\u2192", "-")
	var parts := text.split("-", false)
	if parts.size() < 2:
		parts = text.split("|", false)
	var out: Array = []
	for part in parts:
		var code := normalize_language(str(part))
		if not code.is_empty():
			out.append(code)
	return out


## Ngôn ngữ của một chứng chỉ Dịch giả: ngôn ngữ được kiểm tra trong bài thi,
# cũng là ngôn ngữ đích mà chứng chỉ cho phép nhận việc.
# Ngân hàng đề hiện ghi cặp "<ngôn ngữ>-vi" (bài thi dịch về tiếng Việt), nên
# với dạng này ngôn ngữ chứng chỉ là thành phần không phải "vi". Cặp mới ghi
# "<nguồn>-<đích>" thì ngôn ngữ chứng chỉ là ngôn ngữ đích (thành phần thứ hai).
# Luôn chuẩn hóa lowercase ISO trước khi trả về.
static func certified_language_of_pair(pair: Variant) -> String:
	var parts := pair_parts(pair)
	if parts.size() >= 2:
		var first := str(parts[0])
		var second := str(parts[1])
		if second == "vi" and first != "vi":
			return first
		return second
	if parts.size() == 1:
		return str(parts[0])
	return ""


## Ngôn ngữ đích mà một bản ghi chứng chỉ cho phép nhận việc.
static func translator_target_of_pair(pair: Variant) -> String:
	return certified_language_of_pair(pair)


static func pair_source_of(pair: Variant) -> String:
	var parts := pair_parts(pair)
	return str(parts[0]) if parts.size() >= 2 else ""


## Đọc ngôn ngữ chứng chỉ từ dữ liệu di sản (giữ tên hàm cho tương thích).
static func certified_target_from_pair(pair: Variant) -> String:
	return certified_language_of_pair(pair)


## Trả về bản sao đã chuẩn hóa, chỉ giữ ngôn ngữ có ít nhất một trạng thái khác NONE.
static func normalized_copy(map: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(map) != TYPE_DICTIONARY:
		return out
	for key in (map as Dictionary).keys():
		var row := record(out, str(key))
		var source: Variant = (map as Dictionary)[key]
		if typeof(source) != TYPE_DICTIONARY:
			continue
		for kind in KINDS:
			var field := status_field(kind)
			row[field] = merge_status(row.get(field, STATUS_NONE), (source as Dictionary).get(field, STATUS_NONE))
	var filtered: Dictionary = {}
	for code in out.keys():
		var row: Dictionary = out[code]
		var has_value := false
		for kind in KINDS:
			if normalize_status(row.get(status_field(kind), STATUS_NONE)) != STATUS_NONE:
				has_value = true
				break
		if has_value:
			filtered[code] = row
	return filtered
