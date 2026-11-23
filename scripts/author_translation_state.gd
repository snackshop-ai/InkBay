class_name AuthorTranslationState
extends RefCounted

const TYPES = preload("res://scripts/author_translation_types.gd")
const DATA = preload("res://scripts/author_translation_data.gd")

static func ensure(store: NetStore, author: String) -> Dictionary:
	var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
	if not hubs.has(author):
		var hub: Dictionary = DATA.seed(store, author)
		hubs[author] = hub
		store.translator["author_translation_hubs"] = hubs
	var active_hub: Dictionary = hubs[author]
	if not bool(active_hub.get("hiring_posts_synced", false)):
		_sync_jobs_to_translator(store, active_hub)
		active_hub["hiring_posts_synced"] = true
		hubs[author] = active_hub
		store.translator["author_translation_hubs"] = hubs
		store._save()
	return active_hub

static func _save_hub(store: NetStore, author: String, hub: Dictionary) -> void:
	var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
	hubs[author] = hub
	store.translator["author_translation_hubs"] = hubs
	store._save()

static func save_glossary_term(store: NetStore, author: String, term: Dictionary) -> Dictionary:
	var source := str(term.get("source", "")).strip_edges()
	var proposal := str(term.get("proposal", "")).strip_edges()
	if source.is_empty() or proposal.is_empty():
		return {"ok": false, "message": "Thuật ngữ cần có bản gốc và đề xuất chuyển ngữ."}
	var hub := ensure(store, author)
	var glossary: Array = hub.get("glossary_terms", []).duplicate(true)
	var term_id := str(term.get("id", ""))
	var saved_term := term.duplicate(true)
	saved_term["status"] = "saved"
	var replaced := false
	for index in glossary.size():
		if str(glossary[index].get("id", "")) == term_id and not term_id.is_empty():
			glossary[index] = saved_term
			replaced = true
			break
	if not replaced:
		glossary.push_front(saved_term)
	hub["glossary_terms"] = glossary
	_save_hub(store, author, hub)
	return {"ok": true, "term": saved_term}

static func _sync_jobs_to_translator(store: NetStore, hub: Dictionary) -> void:
	var posts: Array = store.translator.get("hiring_posts", [])
	for job in hub.get("jobs", []):
		var exists := false
		for post in posts:
			if str(post.get("id", "")) == str(job.get("id", "")):
				exists = true
				post["sample_source"] = str(job.get("sample_source", ""))
				post["source_language"] = str(job.get("source_language", "vi"))
				post["target_language"] = str(job.get("target_language", "en"))
				post["author_pct"] = float(job.get("author_pct", 60.0))
				post["translator_pct"] = float(job.get("translator_pct", 30.0))
				post["platform_pct"] = float(job.get("platform_pct", TYPES.PLATFORM_PERCENT))
				post["unlock_price_leaf"] = float(job.get("unlock_price_leaf", 10.0))
				post["genre"] = str(job.get("genre", "Văn học"))
				post["author"] = str(job.get("author", ""))
				post["author_id"] = store.author_account_id(str(job.get("author", "")))
				break
		if exists:
			continue
		posts.push_front({
			"id": str(job.get("id", "")), "story_id": str(job.get("story_id", "")),
			"story_title": str(job.get("story_title", "")), "code": str(job.get("target_language", "en")),
			"sample_source": str(job.get("sample_source", "")),
			"source_language": str(job.get("source_language", "vi")), "target_language": str(job.get("target_language", "en")),
			"author_pct": float(job.get("author_pct", 60.0)), "translator_pct": float(job.get("translator_pct", 30.0)),
			"platform_pct": float(job.get("platform_pct", TYPES.PLATFORM_PERCENT)),
			"unlock_price_leaf": float(job.get("unlock_price_leaf", 10.0)),
			"genre": str(job.get("genre", "Văn học")), "author": str(job.get("author", "")),
			"author_id": store.author_account_id(str(job.get("author", ""))),
			"name": language_name(str(job.get("target_language", "en"))),
			"share": int(job.get("translator_pct", 30)), "pace": str(job.get("weekly_pace", "")),
			"note": "Tuyển dịch %s → %s · %s" % [language_name(str(job.get("source_language", "vi"))), language_name(str(job.get("target_language", "en"))), str(job.get("genre", ""))],
			"status": "Đang mở" if str(job.get("status", "")) == TYPES.JOB_OPEN else "Đã đóng",
			"applicants": int(job.get("applicant_count", 0)), "created": str(job.get("created_at", ""))
		})
	store.translator["hiring_posts"] = posts

static func create_job(store: NetStore, author: String, payload: Dictionary) -> Dictionary:
	var story_id := str(payload.get("story_id", ""))
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty() or str(story.get("author", "")) != author:
		return {"ok": false, "message": "Chọn một tác phẩm thuộc tài khoản tác giả của bạn."}
	var source_language := str(payload.get("source_language", ""))
	var target_language := str(payload.get("target_language", ""))
	if source_language.is_empty() or target_language.is_empty() or source_language == target_language:
		return {"ok": false, "message": "Hãy chọn cặp ngôn ngữ nguồn và ngôn ngữ dịch sang khác nhau."}
	var sample := str(payload.get("sample_source", "")).strip_edges()
	var word_count := DATA.count_words(sample)
	if word_count < 200 or word_count > 500:
		return {"ok": false, "message": "Đoạn bài test cần từ 200 đến 500 từ (hiện có %d)." % word_count}
	var criteria: Array = payload.get("criteria", [])
	if criteria.size() < 2 or criteria.size() > 3:
		return {"ok": false, "message": "Chọn 2 hoặc 3 tiêu chí chấm bài."}
	var author_pct := float(payload.get("author_pct", 60.0))
	var translator_pct := float(payload.get("translator_pct", 30.0))
	var platform_pct := float(payload.get("platform_pct", TYPES.PLATFORM_PERCENT))
	if not is_equal_approx(author_pct + translator_pct + platform_pct, 100.0) or not is_equal_approx(platform_pct, TYPES.PLATFORM_PERCENT):
		return {"ok": false, "message": "Tỷ lệ chia phải đủ 100%, trong đó nền tảng cố định 10%."}
	if float(payload.get("unlock_price_leaf", 0.0)) <= 0.0:
		return {"ok": false, "message": "Giá mở khóa dự kiến phải lớn hơn 0 INK."}
	if not bool(payload.get("blind_review", false)):
		return {"ok": false, "message": "Xác nhận kiểm duyệt mù ngẫu nhiên là bắt buộc."}
	if str(payload.get("deadline", "")).strip_edges().is_empty():
		return {"ok": false, "message": "Nhập hạn nhận hồ sơ."}
	var chapter_count := store.chapters_of(story_id).size()
	var chapter_start := int(payload.get("chapter_start", 1))
	var chapter_end := int(payload.get("chapter_end", 0))
	if chapter_start < 1 or chapter_start > chapter_count or (chapter_end > 0 and (chapter_end < chapter_start or chapter_end > chapter_count)):
		return {"ok": false, "message": "Phạm vi chương không nằm trong số chương hiện có."}
	var hub := ensure(store, author)
	var jobs: Array = hub.get("jobs", [])
	var job_id := "authorjob_%d_%d" % [int(Time.get_unix_time_from_system()), jobs.size()]
	var created_at_epoch := int(Time.get_unix_time_from_system())
	var job := {
		"id": job_id, "author": author, "author_id": store.author_account_id(author),
		"story_id": story_id, "story_title": str(story.get("title", "")),
		"genre": str(story.get("genre", "")), "chapter_count": chapter_count,
		"chapter_start": chapter_start, "chapter_end": chapter_end, "source_language": source_language,
		"target_language": target_language, "sample_source": sample, "criteria": criteria.duplicate(),
		"author_pct": author_pct, "translator_pct": translator_pct, "platform_pct": platform_pct,
		"allow_negotiation": bool(payload.get("allow_negotiation", false)),
		"unlock_price_leaf": float(payload.get("unlock_price_leaf", 10.0)),
		"weekly_pace": str(payload.get("weekly_pace", "Tối thiểu 2 chương/tuần")),
		"deadline": str(payload.get("deadline", "")), "blind_review": true,
		"created_at_epoch": created_at_epoch,
		"status": TYPES.JOB_OPEN, "created_at": _today_label(), "applicant_count": 0
	}
	jobs.push_front(job)
	hub["jobs"] = jobs
	var posts: Array = store.translator.get("hiring_posts", [])
	posts.push_front({
		"id": job_id, "story_id": story_id, "story_title": str(story.get("title", "")),
		"code": target_language, "name": language_name(target_language), "share": int(translator_pct),
		"sample_source": sample, "source_language": source_language, "target_language": target_language,
		"author_pct": author_pct, "translator_pct": translator_pct, "platform_pct": platform_pct,
		"unlock_price_leaf": float(job.get("unlock_price_leaf", 10.0)), "genre": str(story.get("genre", "Văn học")), "author": author,
		"author_id": store.author_account_id(author),
		"pace": str(job.get("weekly_pace", "")), "note": "%s → %s · %s" % [language_name(source_language), language_name(target_language), str(story.get("genre", ""))],
		"status": "Đang mở", "applicants": 0, "created": str(job.get("created_at", ""))
	})
	store.translator["hiring_posts"] = posts
	_save_hub(store, author, hub)
	return {"ok": true, "job": job}

static func set_job_status(store: NetStore, author: String, job_id: String, status: String) -> bool:
	var hub := ensure(store, author)
	for job in hub.get("jobs", []):
		if str(job.get("id", "")) != job_id:
			continue
		job["status"] = status
		for post in store.translator.get("hiring_posts", []):
			if str(post.get("id", "")) == job_id:
				post["status"] = "Đang mở" if status == TYPES.JOB_OPEN else "Đã đóng"
		_save_hub(store, author, hub)
		return true
	return false

static func applications_for(store: NetStore, author: String) -> Array:
	var hub := ensure(store, author)
	var result: Array = []
	var seen := {}
	for application in hub.get("applications", []):
		var item: Dictionary = application.duplicate(true)
		item["source"] = "demo"
		result.append(item)
		seen[str(item.get("id", ""))] = true
	var jobs_by_id := {}
	for job in hub.get("jobs", []):
		jobs_by_id[str(job.get("id", ""))] = job
	for item in result:
		if str(item.get("source", "")) == "demo" and jobs_by_id.has(str(item.get("job_id", ""))):
			var demo_job: Dictionary = jobs_by_id[str(item.get("job_id", ""))]
			var source_text := DATA.demo_source_for(str(item.get("id", "")))
			var sample_translation := DATA.demo_translation_for(str(item.get("id", "")))
			item["sample_source"] = source_text if not source_text.is_empty() else str(demo_job.get("sample_source", ""))
			if not sample_translation.is_empty():
				item["sample_translation"] = sample_translation
				item["word_count"] = DATA.count_words(sample_translation)
	for application in store.translator_hiring_applications():
		var post_id := str(application.get("post_id", ""))
		if not jobs_by_id.has(post_id) or str(application.get("status", "")) == "Đã rút đơn":
			continue
		var external_id := "store_%s" % str(application.get("id", ""))
		if seen.has(external_id):
			continue
		var profile: Dictionary = application.get("application_profile", {})
		var job: Dictionary = jobs_by_id[post_id]
		var status := _application_status(str(application.get("status", "")))
		result.append({
			"id": external_id, "store_application_id": str(application.get("id", "")),
			"job_id": post_id, "story_id": str(application.get("story_id", "")),
			"story_title": str(application.get("story_title", "")), "author": author,
			"pen_name": str(profile.get("pen_name", application.get("pen_name", "Ứng viên"))),
			"source_language": str(job.get("source_language", "vi")), "target_language": str(application.get("lang", "en")),
			"status": status, "sample_source": str(job.get("sample_source", "")),
			"sample_translation": str(profile.get("sample_translation", application.get("sample_translation", ""))),
			"glossary_notes": str(profile.get("glossary_notes", "")),
			"word_count": DATA.count_words(str(profile.get("sample_translation", application.get("sample_translation", "")))),
			"proposed_author_pct": int(90 - float(profile.get("translator_percent", job.get("translator_pct", 30)))),
			"proposed_translator_pct": int(float(profile.get("translator_percent", job.get("translator_pct", 30)))),
			"platform_pct": 10, "review_scores": {"natural": 0, "voice": 0},
			"review_note": str(application.get("decision_note", "")), "submitted_at": str(application.get("submitted_at", "")),
			"source": "store", "stake_id": str(application.get("id", ""))
		})
	return result

static func filtered_applications(store: NetStore, author: String, job_id: String, status: String, query: String) -> Array:
	var result: Array = []
	var normalized := query.strip_edges().to_lower()
	for item in applications_for(store, author):
		if not job_id.is_empty() and job_id != "all" and str(item.get("job_id", "")) != job_id:
			continue
		if status != "all" and str(item.get("status", "")) != status:
			continue
		if not normalized.is_empty() and not str(item.get("pen_name", "")).to_lower().contains(normalized):
			continue
		result.append(item)
	return result

static func review_application(store: NetStore, author: String, application_id: String, action: String, review_data: Dictionary) -> Dictionary:
	var hub := ensure(store, author)
	var item: Dictionary = {}
	var external := application_id.begins_with("store_")
	if external:
		for candidate in applications_for(store, author):
			if str(candidate.get("id", "")) == application_id:
				item = candidate
				break
	else:
		for candidate in hub.get("applications", []):
			if str(candidate.get("id", "")) == application_id:
				item = candidate
				break
	if item.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng tuyển."}
	if str(item.get("status", "")) in [TYPES.APPLICATION_APPROVED, TYPES.APPLICATION_REJECTED]:
		return {"ok": false, "message": "Hồ sơ này đã được chốt trước đó."}
	var note := str(review_data.get("note", "")).strip_edges()
	var author_pct := float(review_data.get("author_pct", item.get("proposed_author_pct", 60)))
	var translator_pct := float(review_data.get("translator_pct", item.get("proposed_translator_pct", 30)))
	var platform_pct := TYPES.PLATFORM_PERCENT
	if action == "approve" and not is_equal_approx(author_pct + translator_pct + platform_pct, 100.0):
		return {"ok": false, "message": "Tỷ lệ chốt phải đủ 100% (Nền tảng cố định 10%)."}
	if action in ["more", "reject"] and note.length() < 8:
		return {"ok": false, "message": "Ghi nhận xét tối thiểu 8 ký tự trước khi gửi."}
	var next_status := TYPES.APPLICATION_PENDING
	if action == "more":
		next_status = TYPES.APPLICATION_MORE
	elif action == "reject":
		next_status = TYPES.APPLICATION_REJECTED
	elif action == "approve":
		next_status = TYPES.APPLICATION_APPROVED
	var scores := {"natural": clampi(int(review_data.get("natural_score", 3)), 1, 5), "voice": clampi(int(review_data.get("voice_score", 3)), 1, 5)}
	if external:
		var actual_id := str(item.get("stake_id", ""))
		for application in store.translator_hiring_applications():
			if str(application.get("id", "")) != actual_id:
				continue
			application["status"] = "Đã duyệt" if action == "approve" else ("Từ chối" if action == "reject" else "Cần bổ sung")
			application["decision_note"] = note
			application["review_scores"] = scores
			application["stake_locked"] = action != "reject"
			application["revenue_split"] = {"author_pct": author_pct, "translator_pct": translator_pct, "platform_pct": platform_pct}
			break
	else:
		item["status"] = next_status
		item["review_note"] = note
		item["review_scores"] = scores
		item["agreed_author_pct"] = author_pct
		item["agreed_translator_pct"] = translator_pct
		item["platform_pct"] = platform_pct
		item["reviewed_at"] = _today_label()
	if action == "approve":
		_add_translation_if_missing(hub, item, author_pct, translator_pct, platform_pct)
	_save_hub(store, author, hub)
	if external:
		store._save()
	return {"ok": true, "status": next_status, "forfeit_stake_id": str(item.get("stake_id", "")) if action == "reject" and external else ""}

static func _add_translation_if_missing(hub: Dictionary, application: Dictionary, author_pct: float, translator_pct: float, platform_pct: float) -> void:
	var translations: Array = hub.get("translations", [])
	for translation in translations:
		if str(translation.get("application_id", "")) == str(application.get("id", "")):
			return
	translations.push_front({
		"id": "translation_%d" % int(Time.get_unix_time_from_system()),
		"application_id": str(application.get("id", "")), "story_id": str(application.get("story_id", "")),
		"story_title": str(application.get("story_title", "")), "pen_name": str(application.get("pen_name", "")),
		"target_language": str(application.get("target_language", "en")),
		"author_pct": author_pct, "translator_pct": translator_pct, "platform_pct": platform_pct,
		"published_chapters": 0, "unlocks": 0, "first_pass_rate": 0.0,
		"chapters": [], "status": "Chờ bản dịch đầu tiên"
	})
	hub["translations"] = translations

static func filtered_translations(store: NetStore, author: String, story_id: String, language: String) -> Array:
	var result: Array = []
	var hub := ensure(store, author)
	for item in hub.get("translations", []):
		if not story_id.is_empty() and story_id != "all" and str(item.get("story_id", "")) != story_id:
			continue
		if not language.is_empty() and language != "all" and str(item.get("target_language", "")) != language:
			continue
		result.append(item)
	return result

static func analytics(store: NetStore, author: String, story_id: String = "all", language: String = "all") -> Dictionary:
	var rows := filtered_translations(store, author, story_id, language)
	var author_leaf := 0.0
	var unlocks := 0
	var passed := 0
	var reviewed := 0
	var scores: Array[float] = []
	for translation in rows:
		for chapter in translation.get("chapters", []):
			var chapter_unlocks := int(chapter.get("unlocks", 0))
			var gross := float(chapter.get("gross_leaf", 0.0))
			unlocks += chapter_unlocks
			author_leaf += gross * float(translation.get("author_pct", 60.0)) / 100.0
			if chapter_unlocks > 0 or float(chapter.get("median_score", 0.0)) > 0.0:
				reviewed += 1
				if bool(chapter.get("first_pass", false)):
					passed += 1
				var score := float(chapter.get("median_score", 0.0))
				if score > 0.0:
					scores.append(score)
	var sorted_scores := scores.duplicate()
	sorted_scores.sort()
	var median := 0.0
	if not sorted_scores.is_empty():
		var mid := floori(float(sorted_scores.size()) / 2.0)
		median = sorted_scores[mid] if sorted_scores.size() % 2 == 1 else (sorted_scores[mid - 1] + sorted_scores[mid]) / 2.0
	return {
		"author_leaf": author_leaf,
		"unlock_count": unlocks, "first_pass_rate": float(passed) * 100.0 / float(maxi(1, reviewed)),
		"median_score": median, "reviewed_chapters": reviewed, "translations": rows
	}

static func language_name(code: String) -> String:
	for language in TYPES.SOURCE_LANGUAGES:
		if str(language.get("code", "")) == code:
			return str(language.get("label", code.to_upper()))
	for language in TYPES.TARGET_LANGUAGES:
		if str(language.get("code", "")) == code:
			return str(language.get("label", code.to_upper()))
	return code.to_upper()

static func _application_status(status: String) -> String:
	match status:
		"Chờ tác giả xem hồ sơ", "Chờ xác nhận cọc": return TYPES.APPLICATION_PENDING
		"Cần bổ sung": return TYPES.APPLICATION_MORE
		"Đã duyệt": return TYPES.APPLICATION_APPROVED
		"Từ chối": return TYPES.APPLICATION_REJECTED
	return TYPES.APPLICATION_PENDING

static func _today_label() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%02d/%02d/%04d" % [int(now.day), int(now.month), int(now.year)]
