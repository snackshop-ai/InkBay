class_name ExploreRankingEngine
extends RefCounted

const TYPES := preload("res://scripts/explore_types.gd")

## Hàm thuần cho Khám phá: chuẩn hóa 8 thể loại, dựng mô hình thẻ 5 dòng,
## xếp Top Stake theo tổng INK và Đọc nhiều nhất theo lượt đọc hợp lệ.
## Không đọc/ghi state, không cộng hay in INK.


static func canonical_genre(story: Dictionary) -> String:
	var candidates: Array = [str(story.get("genre", ""))]
	for tag in story.get("tags", []):
		candidates.append(str(tag))
	for candidate in candidates:
		var index := TYPES.genre_index(str(candidate))
		if index >= 0:
			return TYPES.genre_at(index)
	return str(TYPES.DEFAULT_GENRE)


static func format_of(story: Dictionary) -> String:
	if str(story.get("format", "")).to_upper() == TYPES.FORMAT_COMIC or bool(story.get("is_comic", false)):
		return TYPES.FORMAT_COMIC
	return TYPES.FORMAT_NOVEL


static func origin_of(story: Dictionary) -> String:
	return TYPES.ORIGIN_WEB2 if str(story.get("origin", TYPES.ORIGIN_ORIGINAL)) == TYPES.ORIGIN_WEB2 else TYPES.ORIGIN_ORIGINAL


static func source_language(story: Dictionary) -> String:
	var code := TYPES.normalize_language(str(story.get("source_language", "")))
	return code if not code.is_empty() else TYPES.LANGUAGE_ORIGINAL


static func format_matches(story: Dictionary, format_filter: String) -> bool:
	if format_filter == TYPES.FORMAT_ALL or format_filter.is_empty():
		return true
	return format_of(story) == format_filter


static func genre_matches(story: Dictionary, genre_filter: String) -> bool:
	if genre_filter.is_empty():
		return true
	return canonical_genre(story) == genre_filter


static func matches_query(story: Dictionary, query: String) -> bool:
	var needle := query.strip_edges().to_lower()
	if needle.is_empty():
		return true
	var haystack := "%s %s %s" % [str(story.get("title", "")), str(story.get("author", "")), canonical_genre(story)]
	for tag in story.get("tags", []):
		haystack += " " + str(tag)
	return haystack.to_lower().contains(needle)


## Chỉ trả về bản dịch đã xuất bản (bỏ bản gốc tiếng Việt và bản đang thẩm định).
static func published_translation_languages(store: Variant, story_id: String) -> Array:
	var out: Array = []
	if store == null or not store.has_method("translator_languages_for_story"):
		return out
	var seen := {}
	for row in store.translator_languages_for_story(story_id):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var language: Dictionary = row
		var code := TYPES.normalize_language(str(language.get("code", "")))
		if code.is_empty() or code == TYPES.LANGUAGE_ORIGINAL:
			continue
		if str(language.get("status", "")) == "Đã xuất bản":
			if seen.has(code):
				continue
			seen[code] = true
			out.append({"code": code, "label": TYPES.language_label(code)})
	return out


static func published_translation_count(store: Variant, story_id: String) -> int:
	return published_translation_languages(store, story_id).size()


## Toàn bộ ngôn ngữ bản dịch được hỗ trợ, theo thứ tự ổn định.
## `count` cho biết số truyện hiện có bản dịch đã xuất bản ở ngôn ngữ đó;
## người dùng vẫn chọn được ngôn ngữ chưa có bản dịch để thấy trạng thái rỗng rõ ràng.
static func catalog_translation_languages(store: Variant) -> Array:
	var counts := {}
	if store != null and store.get("stories") != null:
		for story in store.stories:
			if typeof(story) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = story
			if str(row.get("status", "")) == "Bản nháp":
				continue
			for language in published_translation_languages(store, str(row.get("id", ""))):
				var code := str((language as Dictionary).get("code", ""))
				counts[code] = int(counts.get(code, 0)) + 1
	var out: Array = []
	for code in TYPES.TRANSLATION_LANGUAGE_ORDER:
		out.append({
			"code": code,
			"label": TYPES.language_label(code),
			"native_label": TYPES.native_language_label(code),
			"count": int(counts.get(code, 0))
		})
	return out


static func stake_ink(staking: Variant, story_id: String) -> float:
	if staking == null or not staking.has_method("ranking_for"):
		return 0.0
	return float(staking.ranking_for(story_id).get("total_staked_leaf", 0.0))


static func reads_total(read_stats: Variant, story_id: String, story: Dictionary = {}) -> int:
	if read_stats != null and read_stats.has_method("total_of"):
		return int(read_stats.total_of(story_id))
	return int(story.get("reads", 0))


static func build_entry(store: Variant, staking: Variant, read_stats: Variant, story: Dictionary) -> Dictionary:
	var story_id := str(story.get("id", ""))
	var total_stake := stake_ink(staking, story_id)
	var translation_languages := published_translation_languages(store, story_id)
	var translations := translation_languages.size()
	var reads := reads_total(read_stats, story_id, story)
	var boost_score: float = 0.0
	if staking != null and staking.has_method("ranking_for"):
		var ranking: Dictionary = staking.call("ranking_for", story_id)
		boost_score = float(ranking.get("effective_boost_score", 0.0))
	var genre := canonical_genre(story)
	var format_value := format_of(story)
	var origin_value := origin_of(story)
	var original_language := source_language(story)
	return {
		"story": story,
		"story_id": story_id,
		"slug": str(story.get("slug", "")),
		"title": str(story.get("title", "Tác phẩm")),
		"author": str(story.get("author", "Tác giả")),
		"genre": genre,
		"format": format_value,
		"format_label": TYPES.format_label(format_value),
		"origin": origin_value,
		"origin_label": TYPES.origin_label(origin_value),
		"original_language": original_language,
		"original_language_label": TYPES.language_label(original_language),
		"featured": bool(story.get("featured", false)),
		"stake_ink": total_stake,
		"stake_pi": TYPES.pi_from_ink(total_stake),
		"reads": reads,
		"boost_score": boost_score,
		"available_translation_languages": translation_languages,
		"translation_count": translations,
		"translation_text": TYPES.translation_label(translations),
		"rank": 0
	}


static func matching_entries(store: Variant, staking: Variant, read_stats: Variant, format_filter: String = TYPES.FORMAT_ALL, genre_filter: String = "", query: String = "", translation_filter: String = "") -> Array:
	var entries: Array = []
	if store == null:
		return entries
	for story in store.stories:
		if typeof(story) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = story
		if str(row.get("status", "")) == "Bản nháp":
			continue
		if not format_matches(row, format_filter):
			continue
		if not genre_matches(row, genre_filter):
			continue
		if not matches_query(row, query):
			continue
		var entry := build_entry(store, staking, read_stats, row)
		if not TYPES.translation_language_matches(entry, translation_filter):
			continue
		entries.append(entry)
	return entries


static func _by_stake(a: Dictionary, b: Dictionary) -> bool:
	var left := float(a.get("stake_ink", 0.0))
	var right := float(b.get("stake_ink", 0.0))
	if not is_equal_approx(left, right):
		return left > right
	var left_reads := int(a.get("reads", 0))
	var right_reads := int(b.get("reads", 0))
	if left_reads != right_reads:
		return left_reads > right_reads
	return str(a.get("title", "")) < str(b.get("title", ""))


# Top Stake ở Khám phá xếp theo boost score (INK × hệ số thời lượng, đã trừ
# trần 40% điểm tác giả) thay vì INK thô; hòa boost mới tới lượt đọc rồi A–Z.
static func _by_boost(a: Dictionary, b: Dictionary) -> bool:
	var left := float(a.get("boost_score", 0.0))
	var right := float(b.get("boost_score", 0.0))
	if not is_equal_approx(left, right):
		return left > right
	var left_reads := int(a.get("reads", 0))
	var right_reads := int(b.get("reads", 0))
	if left_reads != right_reads:
		return left_reads > right_reads
	return str(a.get("title", "")) < str(b.get("title", ""))


static func _by_reads(a: Dictionary, b: Dictionary) -> bool:
	var left := int(a.get("reads", 0))
	var right := int(b.get("reads", 0))
	if left != right:
		return left > right
	# Hòa lượt đọc: tách bằng tên A–Z thuần, không dùng stake (yêu cầu 2026-12-03).
	return str(a.get("title", "")) < str(b.get("title", ""))


static func _by_recommendation(a: Dictionary, b: Dictionary) -> bool:
	var left_featured := bool(a.get("featured", false))
	var right_featured := bool(b.get("featured", false))
	if left_featured != right_featured:
		return left_featured
	return _by_stake(a, b)


static func _ranked(entries: Array, limit: int, sorter: Callable) -> Array:
	var sorted := entries.duplicate()
	sorted.sort_custom(sorter)
	var out: Array = []
	var count := sorted.size() if limit <= 0 else mini(limit, sorted.size())
	for index in count:
		var row: Dictionary = (sorted[index] as Dictionary).duplicate(true)
		row["rank"] = index + 1
		out.append(row)
	return out


static func top_stake_entries(store: Variant, staking: Variant, read_stats: Variant, format_filter: String = TYPES.FORMAT_ALL, genre_filter: String = "", query: String = "", limit: int = 5, translation_filter: String = "") -> Array:
	var entries := matching_entries(store, staking, read_stats, format_filter, genre_filter, query, translation_filter)
	return _ranked(entries, limit, func(a: Dictionary, b: Dictionary) -> bool: return _by_boost(a, b))


static func most_read_entries(store: Variant, staking: Variant, read_stats: Variant, format_filter: String = TYPES.FORMAT_ALL, genre_filter: String = "", query: String = "", limit: int = 5, translation_filter: String = "") -> Array:
	var entries := matching_entries(store, staking, read_stats, format_filter, genre_filter, query, translation_filter)
	return _ranked(entries, limit, func(a: Dictionary, b: Dictionary) -> bool: return _by_reads(a, b))


static func discover_entries(store: Variant, staking: Variant, read_stats: Variant, format_filter: String = TYPES.FORMAT_ALL, genre_filter: String = "", query: String = "", translation_filter: String = "") -> Array:
	var entries := matching_entries(store, staking, read_stats, format_filter, genre_filter, query, translation_filter)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _by_recommendation(a, b))
	return entries

