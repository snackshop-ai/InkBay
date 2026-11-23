class_name ReadStatsState
extends RefCounted

## Trạng thái tổng lượt đọc theo từng bộ truyện.
## Lượt đọc gốc cộng với lượt đọc các bản dịch đã xuất bản.
## Chống đếm trùng: cùng một người đọc lại cùng chương trong 120 giây chỉ tính 1 lượt.
## Không phát sinh INK thưởng ở bất kỳ nhánh nào.

const TRANSLATION_SHARE := {
	"en": 0.30,
	"ja": 0.18,
	"ko": 0.14,
	"zh": 0.12,
	"es": 0.10,
	"fr": 0.09,
	"th": 0.07
}

var store: Variant
var stats: Dictionary = {}
var events: Array = []


func initialize(p_store: Variant) -> void:
	store = p_store
	reset()
	if store == null:
		return
	var saved: Variant = store.get("read_stats_data")
	if typeof(saved) == TYPE_DICTIONARY and not (saved as Dictionary).is_empty():
		restore(saved)


func snapshot() -> Dictionary:
	return {"version": 1, "stats": stats.duplicate(true)}


func restore(data: Dictionary) -> void:
	var saved_stats: Variant = data.get("stats", {})
	if typeof(saved_stats) != TYPE_DICTIONARY:
		return
	var rows: Dictionary = saved_stats
	for raw_id in rows.keys():
		var story_id := str(raw_id)
		if not stats.has(story_id):
			continue
		var raw_row: Variant = rows[raw_id]
		if typeof(raw_row) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw_row
		var current: Dictionary = stats[story_id]
		var breakdown := _merge_new_channels(current.get("translation_reads", {}), row.get("translation_reads", {}))
		var merged := ReadStatsEngine.with_translation_reads(story_id, int(row.get("original_reads", 0)), breakdown)
		merged["updated_at"] = maxi(int(current.get("updated_at", 0)), int(row.get("updated_at", 0)))
		stats[story_id] = merged
	_write_back_all()


func _merge_new_channels(current: Variant, saved: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(saved) == TYPE_DICTIONARY:
		var saved_map: Dictionary = saved
		for code in saved_map.keys():
			out[str(code)] = maxi(0, int(saved_map[code]))
	if typeof(current) == TYPE_DICTIONARY:
		var current_map: Dictionary = current
		for code in current_map.keys():
			if not out.has(str(code)):
				out[str(code)] = maxi(0, int(current_map[code]))
	return out


func reset() -> void:
	stats.clear()
	events.clear()
	if store == null:
		return
	for story in store.stories:
		if typeof(story) == TYPE_DICTIONARY:
			_seed_story(story)


func _seed_story(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	if story_id.is_empty():
		return
	var original := maxi(0, int(story.get("reads", 0)))
	var breakdown: Dictionary = {}
	for language in _published_languages(story_id):
		var code := str(language.get("code", ""))
		if code.is_empty() or code == ReadStatsTypes.ORIGINAL_CODE:
			continue
		var share := float(TRANSLATION_SHARE.get(code, 0.08))
		var jitter := 0.9 + float(absi(hash(story_id + code)) % 20) / 100.0
		var value := int(round(float(original) * share * jitter))
		if value > 0:
			breakdown[code] = value
	stats[story_id] = ReadStatsEngine.with_translation_reads(story_id, original, breakdown)


func _published_languages(story_id: String) -> Array:
	var out: Array = []
	if store == null or not store.has_method("translator_languages_for_story"):
		return out
	for language in store.translator_languages_for_story(story_id):
		if typeof(language) == TYPE_DICTIONARY and str(language.get("status", "")) == "Đã xuất bản":
			out.append(language)
	return out


func _sync() -> void:
	if store == null:
		return
	for story in store.stories:
		if typeof(story) != TYPE_DICTIONARY:
			continue
		var story_id := str(story.get("id", ""))
		if story_id.is_empty() or stats.has(story_id):
			continue
		stats[story_id] = ReadStatsEngine.empty_stats(story_id, int(story.get("reads", 0)))


func stats_for_story(story_id: String) -> Dictionary:
	_sync()
	if not stats.has(story_id):
		return ReadStatsEngine.empty_stats(story_id, 0)
	return stats[story_id]


func total_of(story_id: String) -> int:
	return int(stats_for_story(story_id).get("total_reads", 0))


func record_read(story_id: String, edition_code: String, chapter_id: String, reader_id: String, now_seconds: int = 0) -> Dictionary:
	_sync()
	if not stats.has(story_id):
		return {"counted": false, "duplicate": false, "reason": "UNKNOWN_STORY", "total_reads": 0}
	var now := now_seconds if now_seconds > 0 else int(Time.get_unix_time_from_system())
	var code := edition_code if not edition_code.is_empty() else ReadStatsTypes.ORIGINAL_CODE
	var event := {
		"story_id": story_id,
		"edition_code": code,
		"chapter_id": chapter_id,
		"reader_id": reader_id,
		"at": now
	}
	var result := ReadStatsEngine.record(stats[story_id], events, event, now, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	stats[story_id] = result["stats"]
	events = result["events"]
	if bool(result.get("counted", false)):
		_write_back(story_id)
	result["stats"] = stats[story_id]
	result["total_reads"] = int(stats[story_id].get("total_reads", 0))
	return result


func simulate_reads(story_id: String, edition_code: String, amount: int, now_seconds: int = 0) -> Dictionary:
	_sync()
	if not stats.has(story_id):
		return {"ok": false, "counted": 0, "total_reads": 0}
	var now := now_seconds if now_seconds > 0 else int(Time.get_unix_time_from_system())
	var code := edition_code if not edition_code.is_empty() else ReadStatsTypes.ORIGINAL_CODE
	var count := maxi(1, amount)
	var next := ReadStatsEngine.add_reads(stats[story_id], code, count)
	next["updated_at"] = now
	stats[story_id] = next
	for index in mini(count, 12):
		events.push_front({
			"story_id": story_id,
			"edition_code": code,
			"chapter_id": "sim-%d" % index,
			"reader_id": "sim_%s_%d" % [story_id, now + index],
			"at": now
		})
	events = ReadStatsEngine.prune_events(events, now, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_write_back(story_id)
	return {"ok": true, "counted": count, "total_reads": int(stats[story_id].get("total_reads", 0))}


func breakdown_of(story_id: String) -> Array:
	var row_stats := stats_for_story(story_id)
	var rows: Array = [{
		"code": ReadStatsTypes.ORIGINAL_CODE,
		"label": "Bản gốc · Tiếng Việt",
		"reads": int(row_stats.get("original_reads", 0)),
		"channel": ReadStatsTypes.CHANNEL_ORIGINAL
	}]
	var breakdown: Dictionary = row_stats.get("translation_reads", {})
	var codes := breakdown.keys()
	codes.sort()
	for code in codes:
		rows.append({
			"code": str(code),
			"label": "Bản dịch · %s" % ReadStatsTypes.language_label(str(code)),
			"reads": int(breakdown[code]),
			"channel": ReadStatsTypes.CHANNEL_TRANSLATION
		})
	return rows


func translation_codes(story_id: String) -> Array:
	var breakdown: Dictionary = stats_for_story(story_id).get("translation_reads", {})
	var codes := breakdown.keys()
	codes.sort()
	return codes


func ranking(limit: int = ReadStatsTypes.RANK_LIMIT) -> Array:
	_sync()
	var entries: Array = []
	if store == null:
		return entries
	for story in store.stories:
		if typeof(story) != TYPE_DICTIONARY:
			continue
		var story_id := str(story.get("id", ""))
		if story_id.is_empty():
			continue
		if str(story.get("status", "")) == "Bản nháp":
			continue
		var row_stats: Dictionary = stats.get(story_id, ReadStatsEngine.empty_stats(story_id, int(story.get("reads", 0))))
		entries.append({
			"story_id": story_id,
			"story": story,
			"title": str(story.get("title", "Tác phẩm")),
			"author": str(story.get("author", "Tác giả")),
			"slug": str(story.get("slug", "")),
			"origin": StoryOriginEngine.origin_of_story(story),
			"total_reads": int(row_stats.get("total_reads", 0)),
			"original_reads": int(row_stats.get("original_reads", 0)),
			"translation_reads": (row_stats.get("translation_reads", {}) as Dictionary).duplicate(true),
			"updated_at": int(row_stats.get("updated_at", 0))
		})
	var ranked := ReadStatsEngine.rank(entries)
	if limit > 0 and ranked.size() > limit:
		return ranked.slice(0, limit)
	return ranked


func ink_awarded() -> float:
	return 0.0


func _write_back(story_id: String) -> void:
	if store == null:
		return
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return
	story["reads"] = int(stats[story_id].get("original_reads", 0))
	_persist()


func _write_back_all() -> void:
	if store == null:
		return
	for story in store.stories:
		if typeof(story) != TYPE_DICTIONARY:
			continue
		var story_id := str(story.get("id", ""))
		if story_id.is_empty() or not stats.has(story_id):
			continue
		story["reads"] = int(stats[story_id].get("original_reads", 0))


func _persist() -> void:
	if store == null or not store.has_method("save_read_stats"):
		return
	store.set("read_stats_data", snapshot())
	store.call("save_read_stats")

