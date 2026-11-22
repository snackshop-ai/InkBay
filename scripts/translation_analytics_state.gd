class_name TranslationAnalyticsState
extends RefCounted

const AUTHOR_STATE = preload("res://scripts/author_translation_state.gd")
const SAMPLE_DATA = preload("res://scripts/translation_analytics_data.gd")
const FLOW = preload("res://scripts/recruitment_flow_state.gd")
const FLOW_TYPES = preload("res://scripts/recruitment_flow_types.gd")
const RATE_INK_PER_PI := 100.0
const DAY_SECONDS := 86400


static func ensure(store: NetStore, author: String) -> Dictionary:
	var hub: Dictionary = AUTHOR_STATE.ensure(store, author)
	var translations: Array = hub.get("translations", [])
	var now := int(Time.get_unix_time_from_system())
	var changed := false
	var known_ids := {}
	for translation_index in range(translations.size()):
		var translation: Dictionary = translations[translation_index]
		var translation_id := str(translation.get("id", ""))
		known_ids[translation_id] = true
		if not translation.has("status"):
			translation["status"] = "Đang duy trì"
			changed = true
		var chapters: Array = translation.get("chapters", [])
		if translation_id == "translation_demo_02" and chapters.size() < 6:
			var extra_titles := ["Chương 4 · Cuộc gọi lúc nửa đêm", "Chương 5 · Cơn mưa đầu mùa", "Chương 6 · Một lời hẹn"]
			while chapters.size() < 6:
				var extra_index := chapters.size() - 3
				chapters.append({
					"chapter": str(extra_titles[extra_index]), "unlocks": 0, "gross_leaf": 0,
					"median_score": 4.8 if extra_index != 1 else 4.7, "first_pass": true
				})
			changed = true
		for chapter_index in range(chapters.size()):
			var chapter: Dictionary = chapters[chapter_index]
			if not chapter.has("published_at"):
				var age_days: int = [2, 8, 17, 36, 54][chapter_index % 5] + translation_index * 2
				chapter["published_at"] = now - age_days * DAY_SECONDS
				changed = true
			if not chapter.has("reviewed_at"):
				chapter["reviewed_at"] = chapter.get("published_at", now)
				changed = true
		translation["chapters"] = chapters
		translations[translation_index] = translation
	for sample in SAMPLE_DATA.sample_translations(store, author):
		var sample_id := str(sample.get("id", ""))
		if known_ids.has(sample_id):
			continue
		translations.push_back(sample)
		known_ids[sample_id] = true
		changed = true
	var jobs: Array = hub.get("jobs", [])
	for job_index in range(jobs.size()):
		var job: Dictionary = jobs[job_index]
		if not job.has("created_at_epoch"):
			job["created_at_epoch"] = now - (job_index * 3 + 1) * DAY_SECONDS
			changed = true
		jobs[job_index] = job
	if changed:
		hub["translations"] = translations
		hub["jobs"] = jobs
		var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
		hubs[author] = hub
		store.translator["author_translation_hubs"] = hubs
		store._save()
	return hub


static func calculate(store: NetStore, author: String, story_id: String = "all", language: String = "all", period: String = "all") -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var hub := ensure(store, author)
	var translations: Array = hub.get("translations", [])
	var candidates := FLOW.author_candidates(store, author)
	var current_bounds := _period_bounds(period, now)
	var rows := _filtered_rows(translations, story_id, language, int(current_bounds.start), int(current_bounds.end))
	var scoped_candidates := _filtered_candidates(candidates, story_id, language, int(current_bounds.start), int(current_bounds.end))
	var result := _summarize(rows, scoped_candidates)
	var trend_bounds := current_bounds
	if period == "all":
		trend_bounds = {"start": now - 30 * DAY_SECONDS, "end": now + 1, "label": "30 ngày gần nhất"}
	var previous_bounds := {"start": int(trend_bounds.start) - (int(trend_bounds.end) - int(trend_bounds.start)), "end": trend_bounds.start}
	var trend_rows := _filtered_rows(translations, story_id, language, int(trend_bounds.start), int(trend_bounds.end))
	var previous_rows := _filtered_rows(translations, story_id, language, int(previous_bounds.start), int(previous_bounds.end))
	var trend_candidates := _filtered_candidates(candidates, story_id, language, int(trend_bounds.start), int(trend_bounds.end))
	var previous_candidates := _filtered_candidates(candidates, story_id, language, int(previous_bounds.start), int(previous_bounds.end))
	var trend_stats := _summarize(trend_rows, trend_candidates)
	var previous_stats := _summarize(previous_rows, previous_candidates)
	result["trends"] = {
		"revenue": _percent_change(float(trend_stats.author_leaf), float(previous_stats.author_leaf)),
		"unlocks": _percent_change(float(trend_stats.unlock_count), float(previous_stats.unlock_count)),
		"pass_rate": _percent_change(float(trend_stats.review_pass_rate), float(previous_stats.review_pass_rate)),
		"median_score": _percent_change(float(trend_stats.median_score), float(previous_stats.median_score)),
		"label": str(trend_bounds.label) + " so với kỳ trước"
	}
	result["languages"] = _group_languages(rows)
	result["translators"] = _group_translators(rows)
	result["funnel"] = _review_funnel(hub.get("jobs", []), scoped_candidates, story_id, language, int(current_bounds.start), int(current_bounds.end))
	result["translations"] = rows
	result["period"] = period
	return result


static func sorted_translations(rows: Array, sort_key: String, descending: bool) -> Array:
	var result := rows.duplicate()
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_value := _sort_value(left, sort_key)
		var right_value := _sort_value(right, sort_key)
		if is_equal_approx(left_value, right_value):
			return str(left.get("story_title", "")).naturalnocasecmp_to(str(right.get("story_title", ""))) < 0
		return left_value > right_value if descending else left_value < right_value
	)
	return result


static func _period_bounds(period: String, now: int) -> Dictionary:
	match period:
		"7d":
			return {"start": now - 7 * DAY_SECONDS, "end": now + 1, "label": "7 ngày"}
		"30d":
			return {"start": now - 30 * DAY_SECONDS, "end": now + 1, "label": "30 ngày"}
		_:
			return {"start": 0, "end": now + 1, "label": "Toàn thời gian"}


static func _filtered_rows(translations: Array, story_id: String, language: String, start: int, finish: int) -> Array:
	var result: Array = []
	for source in translations:
		var translation: Dictionary = source.duplicate(true)
		if story_id != "all" and str(translation.get("story_id", "")) != story_id:
			continue
		if language != "all" and str(translation.get("target_language", "")) != language:
			continue
		var all_chapters: Array = translation.get("chapters", [])
		var visible_chapters: Array = []
		var unlocks := 0
		var gross_leaf := 0.0
		var scores: Array[float] = []
		var reviewed := 0
		var passed := 0
		for chapter in all_chapters:
			var published_at := int(chapter.get("published_at", finish))
			if published_at < start or published_at >= finish:
				continue
			visible_chapters.append(chapter)
			unlocks += int(chapter.get("unlocks", 0))
			gross_leaf += float(chapter.get("gross_leaf", 0.0))
			var score := float(chapter.get("median_score", 0.0))
			if score > 0.0:
				scores.append(score)
				reviewed += 1
				if bool(chapter.get("first_pass", false)):
					passed += 1
		if visible_chapters.is_empty():
			continue
		var author_pct := float(translation.get("author_pct", 30.0))
		translation["chapters"] = visible_chapters
		translation["unlocks"] = unlocks
		translation["gross_leaf"] = gross_leaf
		translation["author_leaf"] = gross_leaf * author_pct / 100.0
		translation["author_pi"] = float(translation.author_leaf) / RATE_INK_PER_PI
		translation["published_chapters"] = visible_chapters.size()
		translation["avg_unlocks_per_chapter"] = float(unlocks) / float(maxi(1, visible_chapters.size()))
		translation["median_score"] = _median(scores)
		translation["chapter_pass_rate"] = float(passed) * 100.0 / float(maxi(1, reviewed))
		translation["retention_rate"] = _retention_rate(all_chapters)
		result.append(translation)
	return result


static func _filtered_candidates(candidates: Array, story_id: String, language: String, start: int, finish: int) -> Array:
	var result: Array = []
	for candidate in candidates:
		if story_id != "all" and str(candidate.get("story_id", "")) != story_id:
			continue
		if language != "all" and str(candidate.get("target_language", "")) != language:
			continue
		var timestamp := int(candidate.get("sort_time", 0))
		if timestamp > 0 and (timestamp < start or timestamp >= finish):
			continue
		result.append(candidate)
	return result


static func _summarize(rows: Array, candidates: Array) -> Dictionary:
	var author_leaf := 0.0
	var unlock_count := 0
	var chapter_count := 0
	var retention_total := 0.0
	var retention_rows := 0
	var chapter_scores: Array[float] = []
	for row in rows:
		author_leaf += float(row.get("author_leaf", 0.0))
		unlock_count += int(row.get("unlocks", 0))
		chapter_count += int(row.get("published_chapters", 0))
		retention_total += float(row.get("retention_rate", 0.0))
		retention_rows += 1
		for score_chapter in row.get("chapters", []):
			var score := float(score_chapter.get("median_score", 0.0))
			if score > 0.0:
				chapter_scores.append(score)
	var completed_reviews := 0
	var passed_reviews := 0
	var review_scores: Array[float] = []
	var total_n := 0
	var total_k := 0
	var forfeited := 0
	var review_pool := 0.0
	var waiting_author := 0
	for candidate in candidates:
		var report: Dictionary = candidate.get("report", {})
		var status := str(candidate.get("status", ""))
		if status == FLOW_TYPES.SESSION_WAITING_AUTHOR:
			waiting_author += 1
		if report.is_empty() or status == FLOW_TYPES.SESSION_REVIEWING:
			continue
		completed_reviews += 1
		total_n += int(report.get("n_reviews", 0))
		total_k += int(report.get("k_valid", 0))
		forfeited += int(report.get("forfeited_count", 0))
		review_pool += float(report.get("pool_leaf", 0.0))
		if str(report.get("decision", "")) == "Đạt":
			passed_reviews += 1
		var report_score := float(report.get("median_score", 0.0))
		if report_score > 0.0:
			review_scores.append(report_score)
	var review_median := _median(review_scores) if not review_scores.is_empty() else _median(chapter_scores)
	return {
		"author_leaf": author_leaf,
		"author_pi": author_leaf / RATE_INK_PER_PI,
		"unlock_count": unlock_count,
		"chapter_count": chapter_count,
		"avg_unlocks_per_chapter": float(unlock_count) / float(maxi(1, chapter_count)),
		"retention_rate": retention_total / float(maxi(1, retention_rows)),
		"review_pass_rate": float(passed_reviews) * 100.0 / float(maxi(1, completed_reviews)),
		"reviewed_sessions": completed_reviews,
		"reviewed_chapters": chapter_scores.size(),
		"median_score": review_median,
		"n_reviews": total_n,
		"k_valid": total_k,
		"forfeited_count": forfeited,
		"review_pool_leaf": review_pool,
		"waiting_author": waiting_author
	}


static func _group_languages(rows: Array) -> Array:
	var groups := {}
	for row in rows:
		var code := str(row.get("target_language", "en"))
		if not groups.has(code):
			groups[code] = {"code": code, "chapters": 0, "unlocks": 0, "author_leaf": 0.0, "scores": []}
		var group: Dictionary = groups[code]
		group["chapters"] += int(row.get("published_chapters", 0))
		group["unlocks"] += int(row.get("unlocks", 0))
		group["author_leaf"] += float(row.get("author_leaf", 0.0))
		for chapter in row.get("chapters", []):
			var score := float(chapter.get("median_score", 0.0))
			if score > 0.0:
				group["scores"].append(score)
	var result: Array = []
	for group in groups.values():
		group["language"] = AUTHOR_STATE.language_name(str(group.get("code", "")))
		group["median_score"] = _median(group.get("scores", []))
		group["author_pi"] = float(group.get("author_leaf", 0.0)) / RATE_INK_PER_PI
		result.append(group)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.get("unlocks", 0)) > int(right.get("unlocks", 0)))
	return result


static func _group_translators(rows: Array) -> Array:
	var groups := {}
	for row in rows:
		var pen_name := str(row.get("pen_name", "Dịch giả"))
		var code := str(row.get("target_language", "en"))
		var key := pen_name + "|" + code
		if not groups.has(key):
			groups[key] = {
				"pen_name": pen_name, "language_code": code,
				"author_pct": float(row.get("author_pct", 30.0)),
				"translator_pct": float(row.get("translator_pct", 60.0)),
				"platform_pct": float(row.get("platform_pct", 10.0)),
				"chapters": 0, "unlocks": 0, "author_leaf": 0.0,
				"scores": [], "status": str(row.get("status", "Đang duy trì")), "stories": []
			}
		var group: Dictionary = groups[key]
		group["chapters"] += int(row.get("published_chapters", 0))
		group["unlocks"] += int(row.get("unlocks", 0))
		group["author_leaf"] += float(row.get("author_leaf", 0.0))
		group["stories"].append(str(row.get("story_title", "Tác phẩm")))
		for chapter in row.get("chapters", []):
			var score := float(chapter.get("median_score", 0.0))
			if score > 0.0:
				group["scores"].append(score)
	var result: Array = []
	for group in groups.values():
		group["language"] = AUTHOR_STATE.language_name(str(group.get("language_code", "")))
		group["avg_unlocks_per_chapter"] = float(group.get("unlocks", 0)) / float(maxi(1, int(group.get("chapters", 0))))
		group["median_score"] = _median(group.get("scores", []))
		group["author_pi"] = float(group.get("author_leaf", 0.0)) / RATE_INK_PER_PI
		result.append(group)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.get("author_leaf", 0.0)) > float(right.get("author_leaf", 0.0)))
	return result


static func _review_funnel(jobs: Array, candidates: Array, story_id: String, language: String, start: int, finish: int) -> Dictionary:
	var open_jobs := 0
	for job in jobs:
		if str(job.get("status", "")) != AUTHOR_STATE.TYPES.JOB_OPEN:
			continue
		if story_id != "all" and str(job.get("story_id", "")) != story_id:
			continue
		if language != "all" and str(job.get("target_language", "")) != language:
			continue
		var created_at := int(job.get("created_at_epoch", finish))
		if created_at >= start and created_at < finish:
			open_jobs += 1
	var completed := 0
	var accepted := 0
	var rejected := 0
	var waiting := 0
	var n_total := 0
	var k_total := 0
	var forfeited := 0
	var pool := 0.0
	for candidate in candidates:
		var status := str(candidate.get("status", ""))
		if status == FLOW_TYPES.SESSION_WAITING_AUTHOR:
			waiting += 1
		if status == FLOW_TYPES.SESSION_ACCEPTED:
			accepted += 1
		if status == FLOW_TYPES.SESSION_REJECTED:
			rejected += 1
		var report: Dictionary = candidate.get("report", {})
		if report.is_empty() or status == FLOW_TYPES.SESSION_REVIEWING:
			continue
		completed += 1
		n_total += int(report.get("n_reviews", 0))
		k_total += int(report.get("k_valid", 0))
		forfeited += int(report.get("forfeited_count", 0))
		pool += float(report.get("pool_leaf", 0.0))
	return {
		"open_jobs": open_jobs, "applicants": candidates.size(), "completed": completed,
		"accepted": accepted, "rejected": rejected, "waiting": waiting,
		"avg_n": float(n_total) / float(maxi(1, completed)), "n_total": n_total,
		"k_total": k_total, "forfeited_count": forfeited, "pool_leaf": pool,
		"reviewer_stakes_leaf": float(n_total), "waiting_author": waiting
	}


static func _retention_rate(chapters: Array) -> float:
	if chapters.size() < 2:
		return 100.0 if not chapters.is_empty() and int(chapters[0].get("unlocks", 0)) > 0 else 0.0
	var first := int(chapters[0].get("unlocks", 0))
	var last := int(chapters[chapters.size() - 1].get("unlocks", 0))
	return float(last) * 100.0 / float(maxi(1, first))


static func _median(values: Array) -> float:
	var ordered: Array = values.duplicate()
	ordered.sort()
	if ordered.is_empty():
		return 0.0
	var middle := floori(float(ordered.size()) / 2.0)
	if ordered.size() % 2 == 1:
		return float(ordered[middle])
	return (float(ordered[middle - 1]) + float(ordered[middle])) / 2.0


static func _percent_change(current: float, previous: float) -> float:
	if is_zero_approx(previous):
		return 0.0 if is_zero_approx(current) else 100.0
	return (current - previous) * 100.0 / absf(previous)


static func _sort_value(item: Dictionary, key: String) -> float:
	match key:
		"unlocks": return float(item.get("unlocks", 0))
		"median": return float(item.get("median_score", 0.0))
		_: return float(item.get("author_leaf", 0.0))
