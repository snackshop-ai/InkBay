class_name WorldUiLanguages
extends RefCounted

# Phân loại ngôn ngữ giao diện: 12 ngôn ngữ phổ biến được ghim đầu và đổi ngay
# lập tức, phần còn lại của kho ngôn ngữ thế giới dùng bản dịch AI nên phải qua
# hộp thoại cảnh báo. Chỉ tra cứu danh mục, không giữ trạng thái người dùng.

const World := preload("res://scripts/world_languages_catalog.gd")

const TIER_STANDARD := "STANDARD"
const TIER_AI := "AI_TRANSLATED"

# 12 ngôn ngữ phổ biến ghim đầu danh sách: bộ gói dịch đầy đủ, đổi ngay khi
# chọn ở Hồ sơ. Thứ tự này là thứ tự hiển thị trong bảng chọn ngôn ngữ.
const PRIORITY_CODES := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]


static func is_pinned(code: String) -> bool:
	return PRIORITY_CODES.has(World.canonicalize(code))


static func tier_for(code: String) -> String:
	var canonical := World.canonicalize(code)
	if canonical.is_empty():
		return TIER_AI
	return TIER_STANDARD if PRIORITY_CODES.has(canonical) else TIER_AI


static func is_ai_translated(code: String) -> bool:
	return tier_for(code) == TIER_AI


static func pinned_items() -> Array:
	var out: Array = []
	for code in PRIORITY_CODES:
		var row := World.find(code)
		if row.is_empty():
			row = {"code": code, "bcp47": code, "en": code.to_upper(), "native": code.to_upper()}
		out.append(row)
	return out


static func world_items(query: String = "", limit: int = 40) -> Array:
	var out: Array = []
	for row in World.search(query):
		var code := str((row as Dictionary).get("code", ""))
		if PRIORITY_CODES.has(code):
			continue
		out.append(row)
		if limit > 0 and out.size() >= limit:
			break
	return out


static func world_count() -> int:
	return maxi(0, World.count() - PRIORITY_CODES.size())


static func display_name(row: Dictionary, ui: String) -> String:
	var native := str(row.get("native", ""))
	if ui == "vi":
		var vi_name := str(row.get("vi", ""))
		return vi_name if not vi_name.is_empty() else native
	if ui == "en":
		var en_name := str(row.get("en", ""))
		return en_name if not en_name.is_empty() else native
	return native if not native.is_empty() else str(row.get("en", ""))


static func secondary_name(row: Dictionary, ui: String) -> String:
	var native := str(row.get("native", ""))
	var en_name := str(row.get("en", ""))
	if display_name(row, ui) == native:
		return en_name
	return native
