extends RefCounted

## Kiểm thử cơ chế thống kê tổng lượt đọc & xếp hạng Đọc nhiều nhất.
## Hàm thuần + state tạm, không đọc/ghi user:// và không phát sinh INK.


class StubStore extends RefCounted:
	var stories: Array = [
		{"id": "s1", "slug": "a", "title": "A", "author": "Tác giả A", "status": "Đang ra", "reads": 1000, "origin": "ORIGINAL_CREATION"},
		{"id": "s2", "slug": "b", "title": "B", "author": "Tác giả B", "status": "Đang ra", "reads": 1500, "origin": "ORIGINAL_CREATION"},
		{"id": "s3", "slug": "c", "title": "C", "author": "Tác giả C", "status": "Bản nháp", "reads": 9000, "origin": "ORIGINAL_CREATION"},
		{"id": "s4", "slug": "d", "title": "D", "author": "Tác giả D", "status": "Đang ra", "reads": 5000, "origin": "WEB2_SOURCE"}
	]

	func story_by_id(story_id: String) -> Dictionary:
		for story in stories:
			if str(story.get("id", "")) == story_id:
				return story
		return {}

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"}]
		if story_id == "s1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
		return out

	var read_stats_data: Dictionary = {}
	var save_calls := 0

	func save_read_stats() -> void:
		save_calls += 1


const NOW := 1764000000


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_format(out)
	_check_engine(out)
	_check_duplicate(out)
	_check_ranking(out)
	_check_state(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_format(out: Dictionary) -> void:
	_check(out, "format_48250", ReadStatsEngine.format_reads(48250) == "48.250")
	_check(out, "format_128400", ReadStatsEngine.format_reads(128400) == "128.400")
	_check(out, "format_zero", ReadStatsEngine.format_reads(0) == "0")
	_check(out, "format_label", ReadStatsEngine.reads_label(48250) == "48.250 lượt đọc")
	_check(out, "economy_note_mentions_no_ink", ReadStatsEngine.economy_note().contains("không phát sinh INK"))
	_check(out, "pi_ratio_100", is_equal_approx(ReadStatsEngine.pi_from_ink(200.0), 2.0))


func _check_engine(out: Dictionary) -> void:
	var base := ReadStatsEngine.empty_stats("s1", 1000)
	_check(out, "empty_total", int(base.get("total_reads", 0)) == 1000)
	var with_translation := ReadStatsEngine.with_translation_reads("s1", 1000, {"en": 250, "ja": 0})
	_check(out, "translation_breakdown_total", int(with_translation.get("total_reads", 0)) == 1250 and ReadStatsEngine.translation_total(with_translation) == 250)
	var grown := ReadStatsEngine.add_reads(with_translation, "en", 5)
	_check(out, "add_translation_read", int((grown.get("translation_reads", {}) as Dictionary).get("en", 0)) == 255 and int(grown.get("total_reads", 0)) == 1255)
	var original_grown := ReadStatsEngine.add_reads(with_translation, "vi", 5)
	_check(out, "add_original_read", int(original_grown.get("original_reads", 0)) == 1005 and int(original_grown.get("total_reads", 0)) == 1255)


func _check_duplicate(out: Dictionary) -> void:
	var stats := ReadStatsEngine.empty_stats("s1", 100)
	var event := {"story_id": "s1", "edition_code": "vi", "chapter_id": "s1-1", "reader_id": "reader_a"}
	var first := ReadStatsEngine.record(stats, [], event, NOW, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_check(out, "first_read_counted", bool(first.get("counted", false)) and int(first.get("stats", {}).get("total_reads", 0)) == 101)
	var second := ReadStatsEngine.record(first["stats"], first["events"], event, NOW + 30, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_check(out, "repeat_within_120s_blocked", not bool(second.get("counted", true)) and bool(second.get("duplicate", false)) and int(second.get("stats", {}).get("total_reads", 0)) == 101)
	var third := ReadStatsEngine.record(second["stats"], second["events"], event, NOW + 121, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_check(out, "repeat_after_120s_counted", bool(third.get("counted", false)) and int(third.get("stats", {}).get("total_reads", 0)) == 102)
	var other_reader := {"story_id": "s1", "edition_code": "vi", "chapter_id": "s1-1", "reader_id": "reader_b"}
	var fourth := ReadStatsEngine.record(first["stats"], first["events"], other_reader, NOW + 5, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_check(out, "other_reader_counts", bool(fourth.get("counted", false)) and int(fourth.get("stats", {}).get("total_reads", 0)) == 102)
	var other_chapter := {"story_id": "s1", "edition_code": "vi", "chapter_id": "s1-2", "reader_id": "reader_a"}
	var fifth := ReadStatsEngine.record(first["stats"], first["events"], other_chapter, NOW + 5, ReadStatsTypes.DUPLICATE_WINDOW_SECONDS)
	_check(out, "other_chapter_counts", bool(fifth.get("counted", false)))


func _check_ranking(out: Dictionary) -> void:
	var entries := [
		{"story_id": "a", "title": "A", "total_reads": 120},
		{"story_id": "b", "title": "B", "total_reads": 900},
		{"story_id": "c", "title": "C", "total_reads": 120},
		{"story_id": "d", "title": "D", "total_reads": 500}
	]
	var ranked := ReadStatsEngine.rank(entries)
	_check(out, "rank_sorted_desc", int(ranked[0].get("total_reads", 0)) == 900 and int(ranked[3].get("total_reads", 0)) == 120)
	_check(out, "rank_positions", int(ranked[0].get("rank", 0)) == 1 and int(ranked[1].get("rank", 0)) == 2 and int(ranked[3].get("rank", 0)) == 4)
	_check(out, "rank_tie_by_title", str(ranked[2].get("title", "")) == "A" and str(ranked[3].get("title", "")) == "C")


func _check_state(out: Dictionary) -> void:
	var store := StubStore.new()
	var state := ReadStatsState.new()
	state.initialize(store)
	var s1: Dictionary = state.stats_for_story("s1")
	var seeded_translation := int((s1.get("translation_reads", {}) as Dictionary).get("en", 0))
	_check(out, "state_seeds_translation_reads", seeded_translation > 0 and int(s1.get("total_reads", 0)) == 1000 + seeded_translation)
	var first: Dictionary = state.record_read("s1", "en", "s1-1", "reader_a", NOW)
	_check(out, "state_record_counts", bool(first.get("counted", false)))
	var second: Dictionary = state.record_read("s1", "en", "s1-1", "reader_a", NOW + 10)
	_check(out, "state_record_dedup", bool(second.get("duplicate", false)) and not bool(second.get("counted", true)))
	_check(out, "state_writes_original_back", int(store.story_by_id("s1").get("reads", 0)) == 1000)
	var before_total := state.total_of("s1")
	var sim: Dictionary = state.simulate_reads("s1", "vi", 1000, NOW + 1000)
	_check(out, "simulate_adds_1000", bool(sim.get("ok", false)) and state.total_of("s1") == before_total + 1000)
	_check(out, "simulate_writes_original", int(store.story_by_id("s1").get("reads", 0)) == 2000)
	_check(out, "no_ink_awarded", is_equal_approx(state.ink_awarded(), 0.0))
	var snapshot: Dictionary = state.snapshot()
	_check(out, "snapshot_has_stats", snapshot.has("stats") and not (snapshot.get("stats", {}) as Dictionary).is_empty())
	_check(out, "persist_state_written", not store.read_stats_data.is_empty() and store.save_calls > 0)
	var reloaded := ReadStatsState.new()
	reloaded.initialize(store)
	_check(out, "persist_reload_total", reloaded.total_of("s1") == state.total_of("s1"))
	_check(out, "persist_reload_breakdown", ReadStatsEngine.translation_total(reloaded.stats_for_story("s1")) == ReadStatsEngine.translation_total(state.stats_for_story("s1")))
	var ranking: Array = state.ranking(10)
	_check(out, "ranking_excludes_draft", ranking.size() == 3)
	_check(out, "ranking_order_after_simulate", str((ranking[0] as Dictionary).get("story_id", "")) == "s4" or str((ranking[0] as Dictionary).get("story_id", "")) == "s1")
	var top_ids: Array = []
	for row in ranking:
		top_ids.append(str(row.get("story_id", "")))
	_check(out, "ranking_no_draft_id", not top_ids.has("s3"))
	var breakdown: Array = state.breakdown_of("s1")
	_check(out, "breakdown_original_first", str((breakdown[0] as Dictionary).get("channel", "")) == ReadStatsTypes.CHANNEL_ORIGINAL)
	_check(out, "breakdown_has_translation_row", breakdown.size() == 2 and str((breakdown[1] as Dictionary).get("channel", "")) == ReadStatsTypes.CHANNEL_TRANSLATION)
	_check(out, "total_equals_parts", int(state.stats_for_story("s1").get("original_reads", 0)) + ReadStatsEngine.translation_total(state.stats_for_story("s1")) == state.total_of("s1"))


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

