class_name ReadStatsEngine
extends RefCounted

## Hàm thuần cho thống kê tổng lượt đọc.
## Không đọc/ghi state, không phát INK; chỉ tính toán trên dữ liệu truyền vào.


static func empty_stats(story_id: String, original_reads: int = 0) -> Dictionary:
	var base := maxi(0, original_reads)
	return {
		"story_id": story_id,
		"original_reads": base,
		"translation_reads": {},
		"total_reads": base,
		"updated_at": 0
	}


static func with_translation_reads(story_id: String, original_reads: int, translation_reads: Dictionary) -> Dictionary:
	var result := empty_stats(story_id, original_reads)
	var clean: Dictionary = {}
	for code in translation_reads.keys():
		var value := maxi(0, int(translation_reads[code]))
		var key := str(code)
		if value > 0 and not key.is_empty() and key != ReadStatsTypes.ORIGINAL_CODE:
			clean[key] = value
	result["translation_reads"] = clean
	result["total_reads"] = total_of(result)
	return result


static func total_of(stats: Dictionary) -> int:
	return maxi(0, int(stats.get("original_reads", 0))) + translation_total(stats)


static func translation_total(stats: Dictionary) -> int:
	var total := 0
	var breakdown: Dictionary = stats.get("translation_reads", {})
	for code in breakdown.keys():
		total += maxi(0, int(breakdown[code]))
	return total


static func add_reads(stats: Dictionary, edition_code: String, amount: int) -> Dictionary:
	var next: Dictionary = stats.duplicate(true)
	if edition_code.is_empty() or edition_code == ReadStatsTypes.ORIGINAL_CODE:
		next["original_reads"] = maxi(0, int(next.get("original_reads", 0)) + amount)
	else:
		var breakdown: Dictionary = next.get("translation_reads", {})
		breakdown[edition_code] = maxi(0, int(breakdown.get(edition_code, 0)) + amount)
		next["translation_reads"] = breakdown
	next["total_reads"] = total_of(next)
	return next


static func event_key(story_id: String, edition_code: String, chapter_id: String, reader_id: String) -> String:
	return "%s|%s|%s|%s" % [story_id, edition_code, chapter_id, reader_id]


static func is_duplicate(events: Array, event: Dictionary, now: int, window_seconds: int) -> bool:
	var key := event_key(
		str(event.get("story_id", "")),
		str(event.get("edition_code", "")),
		str(event.get("chapter_id", "")),
		str(event.get("reader_id", ""))
	)
	for row in events:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = row
		if now - int(item.get("at", 0)) > window_seconds:
			continue
		var other := event_key(
			str(item.get("story_id", "")),
			str(item.get("edition_code", "")),
			str(item.get("chapter_id", "")),
			str(item.get("reader_id", ""))
		)
		if other == key:
			return true
	return false


static func prune_events(events: Array, now: int, window_seconds: int) -> Array:
	var kept: Array = []
	for row in events:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = row
		if now - int(item.get("at", 0)) > window_seconds * 4:
			continue
		kept.append(item)
	return kept


static func record(stats: Dictionary, events: Array, event: Dictionary, now: int, window_seconds: int) -> Dictionary:
	var pruned := prune_events(events, now, window_seconds)
	if is_duplicate(pruned, event, now, window_seconds):
		return {"counted": false, "duplicate": true, "stats": stats, "events": pruned, "reason": "DUPLICATE_WINDOW"}
	var next := add_reads(stats, str(event.get("edition_code", ReadStatsTypes.ORIGINAL_CODE)), 1)
	next["updated_at"] = now
	var stored: Dictionary = event.duplicate(true)
	stored["at"] = now
	pruned.push_front(stored)
	return {"counted": true, "duplicate": false, "stats": next, "events": pruned, "reason": ""}


static func rank(entries: Array) -> Array:
	var sorted := entries.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := int(a.get("total_reads", 0))
		var right := int(b.get("total_reads", 0))
		if left == right:
			return str(a.get("title", "")) < str(b.get("title", ""))
		return left > right
	)
	var ranked: Array = []
	for index in sorted.size():
		var row: Dictionary = (sorted[index] as Dictionary).duplicate(true)
		row["rank"] = index + 1
		ranked.append(row)
	return ranked


static func format_reads(value: int) -> String:
	var negative := value < 0
	var digits := str(absi(value))
	var grouped := ""
	var count := 0
	for index in range(digits.length() - 1, -1, -1):
		grouped = digits[index] + grouped
		count += 1
		if count % 3 == 0 and index > 0:
			grouped = "." + grouped
	return ("-" if negative else "") + grouped


static func reads_label(value: int) -> String:
	return "%s lượt đọc" % format_reads(value)


static func percent_of(part: int, total: int) -> float:
	if total <= 0:
		return 0.0
	return float(part) * 100.0 / float(total)


static func pi_from_ink(ink: float) -> float:
	return ink / ReadStatsTypes.INK_PER_PI


static func economy_note() -> String:
	return ReadStatsTypes.ECONOMY_NOTE

