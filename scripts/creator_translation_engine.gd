class_name CreatorTranslationEngine
extends RefCounted

## Hàm đọc và tổng hợp cho tab Dịch thuật trong Sáng tác (InkBay), góc nhìn tác giả.
## Kinh tế khép kín 100 INK = 1 Pi: lớp này chỉ đọc dữ liệu đã có và gọi đúng các
## hàm trạng thái sẵn có; không cộng, không in thêm bất kỳ INK nào.

const TYPES := preload("res://scripts/author_translation_types.gd")
const REC_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")
const COMIC_TYPES := preload("res://scripts/comic_types.gd")
const COMIC_ENGINE := preload("res://scripts/comic_engine.gd")
const DATA := preload("res://scripts/author_translation_data.gd")
const AUTHOR_STATE := preload("res://scripts/author_translation_state.gd")

const DEMO_WAITLIST_APPLICATION := "hire_demo_zh_01"
const DEMO_WAITLIST_POST := "hp2"

const INK_PER_PI := 100.0
const CANDIDATE_STAKE_INK := 200.0
const WAITLIST_DAYS := 30
const REVENUE_LOCK_DAYS := 90
const TEST_IMAGE_COUNT := 10
const NOVEL_MIN_WORDS := 200
const NOVEL_MAX_WORDS := 500

const MEDIA_NOVEL := "NOVEL"
const MEDIA_COMIC := "COMIC"

const STATUS_REVIEWING := REC_TYPES.SESSION_REVIEWING
const STATUS_WAITING_AUTHOR := REC_TYPES.SESSION_WAITING_AUTHOR
const STATUS_WAITLISTED := REC_TYPES.SESSION_WAITLISTED
const STATUS_ACCEPTED := REC_TYPES.SESSION_ACCEPTED
const STATUS_EXPIRED := REC_TYPES.SESSION_EXPIRED
const STATUS_REJECTED := REC_TYPES.SESSION_REJECTED
const QUALITY_PENDING := REC_TYPES.QUALITY_PENDING
const QUALITY_TERMINATED := REC_TYPES.QUALITY_TERMINATED
const QUALITY_RETAINED := REC_TYPES.QUALITY_RETAINED


static func pi_of(ink: float) -> float:
	return snappedf(maxf(0.0, ink) / INK_PER_PI, 0.01)


static func pi_text(ink: float) -> String:
	return "%s Pi" % UiKit.token(pi_of(ink))


static func ink_text(ink: float) -> String:
	return "%s INK" % UiKit.token(maxf(0.0, ink))


static func economy_note() -> String:
	return "Kinh tế khép kín 100 INK = 1 Pi: chốt dịch giả, hoàn cọc 200 INK sau 30 ngày và doanh thu khóa 90 ngày chỉ chuyển INK giữa các trạng thái, không in INK mới."


## Số dư tác giả: tách rõ INK khả dụng và INK đang bị khóa, kèm phần khóa 90 ngày
## của ký quỹ tác phẩm và doanh thu bản dịch.
static func wallet_rows(totals: Dictionary) -> Dictionary:
	var available := float(totals.get("available", 0.0))
	var locked := float(totals.get("locked_total", 0.0))
	var locked_90 := 0.0
	for raw in totals.get("locked_breakdown", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw
		if str(item.get("key", "")) in ["story", "translation"]:
			locked_90 += float(item.get("ink", 0.0))
	return {
		"available_ink": snappedf(available, 0.01),
		"available_pi": pi_of(available),
		"available_text": ink_text(available),
		"available_pi_text": pi_text(available),
		"locked_ink": snappedf(locked, 0.01),
		"locked_pi": pi_of(locked),
		"locked_text": ink_text(locked),
		"locked_pi_text": pi_text(locked),
		"locked_90_ink": snappedf(locked_90, 0.01),
		"locked_90_pi": pi_of(locked_90)
	}


static func media_of(store: Variant, story: Dictionary) -> String:
	if store != null and store.has_method("is_comic") and bool(store.is_comic(story)):
		return MEDIA_COMIC
	return MEDIA_COMIC if str(story.get("format", "")).to_upper() == MEDIA_COMIC else MEDIA_NOVEL


static func _terminated(translation: Dictionary) -> bool:
	var status := str(translation.get("status", ""))
	return status.contains("chấm dứt") or status.contains("Tạm dừng")


## Ngôn ngữ đã có bản dịch chính thức (tối đa 1 dịch giả/ngôn ngữ).
static func translation_languages(hub: Dictionary, story_id: String) -> Array:
	var seen := {}
	var out: Array = []
	for raw in hub.get("translations", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var translation: Dictionary = raw
		if str(translation.get("story_id", "")) != story_id:
			continue
		if _terminated(translation):
			continue
		var code := str(translation.get("target_language", "")).strip_edges().to_lower()
		if code.is_empty() or seen.has(code):
			continue
		seen[code] = true
		out.append({"code": code, "label": REC_TYPES.language_name(code)})
	return out


static func comic_accepted_languages(comic_state: Variant, story_id: String) -> Array:
	var out: Array = []
	if comic_state == null:
		return out
	var accepted: Variant = comic_state.get("accepted")
	if typeof(accepted) != TYPE_DICTIONARY:
		return out
	for key in (accepted as Dictionary).keys():
		var parts := str(key).split("|")
		if parts.size() != 2 or str(parts[0]) != story_id:
			continue
		var code := str(parts[1]).to_lower()
		out.append({"code": code, "label": REC_TYPES.language_name(code)})
	return out


## Một dòng cho mỗi tác phẩm của tác giả, đủ dữ liệu chuẩn của bộ chọn tác phẩm:
## định dạng đã khóa, nguồn gốc, ngôn ngữ gốc, thể loại và số bản dịch hiện có.
static func story_options(store: Variant, staking: Variant, read_stats: Variant, author: String, hub: Dictionary, comic_state: Variant = null) -> Array:
	var out: Array = []
	if store == null or author.strip_edges().is_empty():
		return out
	for raw in store.stories_by_author(author):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var story: Dictionary = raw
		var entry: Dictionary = EXPLORE.build_entry(store, staking, read_stats, story)
		var story_id := str(entry.get("story_id", ""))
		var media := media_of(store, story)
		var languages: Array = translation_languages(hub, story_id) if media == MEDIA_NOVEL else comic_accepted_languages(comic_state, story_id)
		out.append({
			"id": story_id,
			"title": str(entry.get("title", "Tác phẩm")),
			"media": media,
			"format": str(entry.get("format", MEDIA_NOVEL)),
			"format_label": str(entry.get("format_label", MEDIA_NOVEL)),
			"format_locked_text": "%s · định dạng đã khóa sau xuất bản" % str(entry.get("format_label", MEDIA_NOVEL)),
			"origin": str(entry.get("origin", "")),
			"origin_label": str(entry.get("origin_label", "Tự sáng tác")),
			"original_language": str(entry.get("original_language", "vi")),
			"original_language_label": str(entry.get("original_language_label", "Tiếng Việt")),
			"genre": str(entry.get("genre", "")),
			"translation_count": languages.size(),
			"translation_text": "Chưa có bản dịch" if languages.is_empty() else "%d bản dịch" % languages.size(),
			"translation_languages": languages,
			"chapters": store.chapters_of(story_id).size(),
			"story": story
		})
	return out


static func story_option_by_id(options: Array, story_id: String) -> Dictionary:
	for raw in options:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = raw
		if str(option.get("id", "")) == story_id:
			return option
	return {}


static func chapter_options(store: Variant, story_id: String) -> Array:
	var out: Array = []
	if store == null or not store.has_method("chapters_of"):
		return out
	var chapters: Array = store.chapters_of(story_id)
	for index in chapters.size():
		var chapter: Dictionary = chapters[index]
		var number := int(chapter.get("index", index + 1))
		var title := str(chapter.get("title", "")).strip_edges()
		out.append({
			"index": number,
			"label": "Chương %d · %s" % [number, title] if not title.is_empty() else "Chương %d" % number
		})
	return out


static func comic_posts(comic_state: Variant, story_id: String) -> Array:
	var out: Array = []
	if comic_state == null or not comic_state.has_method("posts"):
		return out
	for raw in comic_state.posts():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var post: Dictionary = raw
		if str(post.get("story_id", "")) != story_id:
			continue
		out.append(post)
	return out


static func _novel_total_chapters(store: Variant, hub: Dictionary, story_id: String) -> int:
	var total := 0
	if store != null and store.has_method("chapters_of"):
		total = int(store.chapters_of(story_id).size())
	for raw in hub.get("jobs", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		if str(job.get("story_id", "")) != story_id:
			continue
		total = maxi(total, int(job.get("chapter_end", 0)))
	return total


static func _quality_case_for(quality_cases: Array, story_id: String, language: String) -> Dictionary:
	for raw in quality_cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if str(case_data.get("language", "")).to_lower() != language.to_lower():
			continue
		return case_data
	return {}


static func _quality_meta(case_data: Dictionary) -> String:
	if case_data.is_empty():
		return ""
	var reported_at := int(case_data.get("reported_at", 0))
	var when := "vừa gửi"
	if reported_at > 0:
		var date := Time.get_datetime_dict_from_unix_time(reported_at)
		when = "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
	return "Chương %d · báo cáo %s · người tố cáo: %s" % [
		int(case_data.get("chapter_index", 0)), when, str(case_data.get("reporter", "ẩn danh"))
	]


## Bản dịch chính thức theo ngôn ngữ: tối đa 1 dịch giả/ngôn ngữ, kèm tiến độ
## chương, doanh thu tác giả khóa 90 ngày và báo cáo chất lượng (nếu có).
static func official_rows(store: Variant, author: String, hub: Dictionary, story_id: String, quality_cases: Array = [], comic_state: Variant = null) -> Array:
	var out: Array = []
	var story: Dictionary = store.story_by_id(story_id) if store != null and store.has_method("story_by_id") else {}
	var media := media_of(store, story)
	if media == MEDIA_COMIC:
		return _comic_official_rows(store, story, comic_state, quality_cases)
	var total_chapters := _novel_total_chapters(store, hub, story_id)
	for raw in hub.get("translations", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var translation: Dictionary = raw
		if str(translation.get("story_id", "")) != story_id:
			continue
		var language := str(translation.get("target_language", "en")).to_lower()
		var published := int(translation.get("published_chapters", 0))
		var author_pct := int(translation.get("author_pct", 60))
		var author_ink := 0.0
		for chapter_raw in translation.get("chapters", []):
			if typeof(chapter_raw) != TYPE_DICTIONARY:
				continue
			var chapter: Dictionary = chapter_raw
			author_ink += float(chapter.get("gross_leaf", 0.0)) * float(author_pct) / 100.0
		var case_data := _quality_case_for(quality_cases, story_id, language)
		var progress_pct := 0.0
		if total_chapters > 0:
			progress_pct = clampf(float(published) / float(total_chapters) * 100.0, 0.0, 100.0)
		var quality_terminated := not case_data.is_empty() and str(case_data.get("status", "")) == QUALITY_TERMINATED
		var terminated := _terminated(translation) or quality_terminated
		var status_text := "Đã xuất bản" if published >= total_chapters and total_chapters > 0 else "Đang dịch"
		if terminated:
			status_text = "Tạm dừng · chấm dứt hợp đồng"
		out.append({
			"media": MEDIA_NOVEL,
			"translation_id": str(translation.get("id", "")),
			"story_id": story_id,
			"story_title": str(translation.get("story_title", story.get("title", ""))),
			"language": language,
			"language_name": REC_TYPES.language_name(language),
			"translator": str(translation.get("pen_name", "Dịch giả")),
			"status": status_text,
			"terminated": terminated,
			"published_chapters": published,
			"total_chapters": total_chapters,
			"progress_pct": progress_pct,
			"progress_text": "%d/%d chương · %.0f%%" % [published, total_chapters, progress_pct],
			"unlock_count": int(translation.get("unlocks", 0)),
			"author_ink": snappedf(author_ink, 0.01),
			"locked_ink": snappedf(author_ink, 0.01),
			"locked_text": "%s INK · %s" % [UiKit.token(author_ink), pi_text(author_ink)],
			"lock_days": REVENUE_LOCK_DAYS,
			"lock_text": "Doanh thu mở khóa bản dịch khóa %d ngày · chưa vào INK khả dụng." % REVENUE_LOCK_DAYS,
			"split_text": "Chia Tác giả / Dịch giả / Nền tảng: %d / %d / %d%%" % [author_pct, int(translation.get("translator_pct", 30)), int(translation.get("platform_pct", 10))],
			"quality_case": case_data,
			"quality_note": str(case_data.get("note", "")),
			"quality_meta": _quality_meta(case_data),
			"has_warning": not case_data.is_empty(),
			"can_terminate": not case_data.is_empty() and str(case_data.get("status", "")) == QUALITY_PENDING and not terminated,
			"contract_id": str(case_data.get("contract_id", ""))
		})
	return out


static func _comic_official_rows(store: Variant, story: Dictionary, comic_state: Variant, quality_cases: Array) -> Array:
	var out: Array = []
	if comic_state == null or story.is_empty():
		return out
	var story_id := str(story.get("id", ""))
	var accepted: Variant = comic_state.get("accepted")
	if typeof(accepted) != TYPE_DICTIONARY:
		return out
	var total_chapters := int(store.chapters_of(story_id).size()) if store != null and store.has_method("chapters_of") else 0
	for key in (accepted as Dictionary).keys():
		var parts := str(key).split("|")
		if parts.size() != 2 or str(parts[0]) != story_id:
			continue
		var language := str(parts[1]).to_lower()
		var record: Dictionary = {}
		if typeof((accepted as Dictionary)[key]) == TYPE_DICTIONARY:
			record = (accepted as Dictionary)[key]
		var application_id := str(record.get("application_id", ""))
		var application: Dictionary = comic_state.find_application(application_id) if comic_state.has_method("find_application") else {}
		var case_data := _quality_case_for(quality_cases, story_id, language)
		var terminated := str(application.get("status", "")).contains("chấm dứt")
		out.append({
			"media": MEDIA_COMIC,
			"translation_id": "comic_%s_%s" % [story_id, language],
			"story_id": story_id,
			"story_title": str(story.get("title", "")),
			"language": language,
			"language_name": REC_TYPES.language_name(language),
			"translator": str(record.get("name", application.get("pen_name", "Dịch giả"))),
			"status": "Tạm dừng · chấm dứt hợp đồng" if terminated else "Đang dịch bản tranh",
			"terminated": terminated,
			"published_chapters": 0,
			"total_chapters": total_chapters,
			"progress_pct": 0.0,
			"progress_text": "0/%d chương ảnh · bản dịch tranh" % total_chapters,
			"unlock_count": 0,
			"author_ink": 0.0,
			"locked_ink": 0.0,
			"locked_text": "0 INK · chưa phát sinh doanh thu mở khóa",
			"lock_days": REVENUE_LOCK_DAYS,
			"lock_text": "Doanh thu mở khóa bản dịch khóa %d ngày · chưa vào INK khả dụng." % REVENUE_LOCK_DAYS,
			"split_text": "Chia Tác giả / Dịch giả / Nền tảng theo hợp đồng đã khóa khi chọn dịch giả",
			"quality_case": case_data,
			"quality_note": str(case_data.get("note", "")),
			"quality_meta": _quality_meta(case_data),
			"has_warning": not case_data.is_empty(),
			"can_terminate": not case_data.is_empty() and str(case_data.get("status", "")) == QUALITY_PENDING and not terminated,
			"contract_id": str(case_data.get("contract_id", record.get("contract_id", "")))
		})
	return out


## Tóm tắt kết quả đánh giá đã lưu của một ứng viên. Với hàng chờ, toàn bộ điểm và
## nhận xét được giữ nguyên; không yêu cầu làm lại bài test.
static func evaluation_of(candidate: Dictionary) -> Dictionary:
	var report: Dictionary = candidate.get("report", {})
	if report.is_empty():
		var preserved: Dictionary = candidate.get("preserved_report", {})
		report = preserved if typeof(preserved) == TYPE_DICTIONARY else {}
	var comments: Array = report.get("comments", [])
	var review: Dictionary = candidate.get("review", {})
	var median := float(report.get("median_score", 0.0))
	var fidelity := float(report.get("fidelity_median", 0.0))
	var naturalness := float(report.get("naturalness_median", 0.0))
	var voice := float(report.get("voice_median", 0.0))
	var no_machine := float(report.get("no_machine_median", 0.0))
	var review_count := int(report.get("n_reviews", 0))
	if not review.is_empty():
		median = float(candidate.get("overall_score", 0.0)) / 20.0
		fidelity = float(review.get("meaning", 0)) / 20.0
		naturalness = float(review.get("naturalness", 0)) / 20.0
		voice = float(review.get("voice", 0)) / 20.0
		no_machine = float(review.get("no_machine", 0)) / 20.0
		review_count = int(review.get("reviewers", 0))
	# Chỉ coi là có kết quả đánh giá khi thật sự có phiếu hợp lệ; hồ sơ chưa có
	# phiếu hợp lệ (hoặc 0 người chấm) là đang chờ hội đồng, không phải điểm 0.
	var valid_reviews := int(report.get("k_valid", review_count))
	if not review.is_empty():
		valid_reviews = review_count
	var has_scores := review_count > 0 and valid_reviews > 0
	var preserved := str(candidate.get("status", "")) == STATUS_WAITLISTED or not (candidate.get("preserved_report", {}) as Dictionary).is_empty()
	var decision := str(report.get("decision", candidate.get("decision", "")))
	return {
		"has_scores": has_scores,
		"median": snappedf(median, 0.01),
		"fidelity": snappedf(fidelity, 0.01),
		"naturalness": snappedf(naturalness, 0.01),
		"voice": snappedf(voice, 0.01),
		"no_machine": snappedf(no_machine, 0.01),
		"review_count": review_count,
		"valid_reviews": valid_reviews,
		"comments": comments.size(),
		"decision": decision,
		"preserved": preserved,
		"summary": "Trung vị %.2f/5 · Sát nghĩa %.1f · Tự nhiên %.1f · Xưng hô %.1f · Không dịch máy %.1f" % [median, fidelity, naturalness, voice, no_machine],
		"lines": [
			"Trung vị %.2f/5 · %d người chấm · %d nhận xét" % [median, review_count, comments.size()],
			"Sát nghĩa %.1f · Tự nhiên %.1f · Xưng hô %.1f · Không dịch máy %.1f" % [fidelity, naturalness, voice, no_machine],
			"Kết luận hội đồng: %s" % (decision if not decision.is_empty() else "chưa chốt")
		]
	}


static func candidate_row(candidate: Dictionary, guard: Dictionary = {}) -> Dictionary:
	var status := str(candidate.get("status", STATUS_REVIEWING))
	var evaluation := evaluation_of(candidate)
	var can_select := status in [STATUS_WAITING_AUTHOR, STATUS_WAITLISTED] and bool(guard.get("ok", false))
	var block_reason := ""
	if status in [STATUS_WAITING_AUTHOR, STATUS_WAITLISTED] and not can_select:
		block_reason = str(guard.get("message", "Chưa thể chọn hồ sơ này."))
	elif status == STATUS_EXPIRED:
		block_reason = "Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã hoàn về ví ứng viên."
	elif status == STATUS_REVIEWING:
		block_reason = "Hội đồng bản ngữ đang chấm mù 3 ngày; chưa thể chọn."
	var days_left := int(candidate.get("waitlist_days_left", 0))
	var days_text := ""
	if status in [STATUS_WAITLISTED, STATUS_WAITING_AUTHOR] and int(candidate.get("waitlist_until", 0)) > 0:
		days_text = "Còn %d/%d ngày trong hàng chờ" % [days_left, WAITLIST_DAYS]
	elif status == STATUS_EXPIRED:
		days_text = "Đã quá %d ngày · đã hoàn %s" % [WAITLIST_DAYS, ink_text(CANDIDATE_STAKE_INK)]
	var status_text := "Trong hàng chờ"
	match status:
		STATUS_WAITING_AUTHOR:
			status_text = "Chờ tác giả chốt"
		STATUS_REVIEWING:
			status_text = "Đang chấm mù"
		STATUS_EXPIRED:
			status_text = "Hết hạn 30 ngày"
		STATUS_ACCEPTED:
			status_text = "Đã nhận"
	match status:
		STATUS_WAITLISTED:
			status_text = "Hàng chờ 30 ngày"
	return {
		"id": str(candidate.get("id", "")),
		"pen_name": str(candidate.get("pen_name", "Ứng viên")),
		"status": status,
		"status_text": status_text,
		"media": str(candidate.get("media", MEDIA_NOVEL)),
		"story_id": str(candidate.get("story_id", "")),
		"language": str(candidate.get("target_language", candidate.get("language", "en"))),
		"language_name": REC_TYPES.language_name(str(candidate.get("target_language", candidate.get("language", "en")))),
		"days_left": days_left,
		"days_text": days_text,
		"waitlist_until": int(candidate.get("waitlist_until", 0)),
		"deposit_ink": CANDIDATE_STAKE_INK,
		"deposit_text": "Cọc %s đang giữ trong ESCROW" % ink_text(CANDIDATE_STAKE_INK),
		"author_pct": int(candidate.get("author_pct", 60)),
		"translator_pct": int(candidate.get("translator_pct", 30)),
		"platform_pct": int(candidate.get("platform_pct", 10)),
		"evaluation": evaluation,
		"can_select": can_select,
		"block_reason": block_reason,
		"select_label": "Chọn dịch giả từ hàng chờ" if status == STATUS_WAITLISTED else "Chọn dịch giả này"
	}


## Dữ liệu mẫu cho hàng chờ: một ứng viên tiếng Trung của "Người Giữ Đèn Biển"
## đang chờ tác giả chốt, giữ nguyên kết quả đánh giá đã lưu và cọc 200 INK.
## Chỉ bổ sung cho tài khoản mẫu, chạy lặp lại không nhân đôi và không đụng ví.
static func ensure_waitlist_demo(store: Variant, author: String) -> bool:
	if store == null or not store.has_method("is_seeded_author") or not store.is_seeded_author(author):
		return false
	var story: Dictionary = store.story_by_id("s1")
	if story.is_empty() or str(story.get("author", "")) != author:
		return false
	var state: Dictionary = RECRUITMENT.ensure(store, author)
	var sessions: Dictionary = state.get("sessions", {})
	if sessions.has(DEMO_WAITLIST_APPLICATION):
		return false
	var post: Dictionary = {}
	for raw in store.translator_hiring_posts():
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == DEMO_WAITLIST_POST:
			post = raw
			break
	if post.is_empty():
		return false
	# Tin tuyển hp2 phải thuộc chính tác giả này: trạng thái tác giả chỉ duyệt
	# hồ sơ nằm trong tin tuyển của mình, thiếu chủ sở hữu thì thao tác chọn
	# từ hàng chờ sẽ báo "không tìm thấy hồ sơ".
	if str(post.get("author", "")).is_empty():
		post["author"] = author
		post["author_id"] = str(store.author_account_id(author))
		store._save()
		AUTHOR_STATE.ensure(store, author)
	var now := int(Time.get_unix_time_from_system())
	var until := now + WAITLIST_DAYS * 86400
	var sample_source := DATA.excerpt_from_story(store, "s1")
	var sample_translation := "阿霞在凌晨四点下了公交车。小镇还在沉睡，只有海浪一遍遍拍打石堤，像有人极有耐心地敲门。十年过去，咸鱼和机油的气味依旧不肯离开码头。\n\n她沿着熟悉的斜坡走向灯塔。灯仍然在转，缓慢而昏黄，把一圈光切过海面，又把黑暗还回来。有人换过灯泡，却没有人修好父亲常坐的那把木椅。"
	var report := {
		"median_score": 4.4,
		"fidelity_median": 4.6,
		"naturalness_median": 4.4,
		"voice_median": 4.2,
		"no_machine_median": 4.8,
		"n_reviews": 5,
		"k_valid": 5,
		"decision": "Đạt",
		"settled_at": now - 5 * 86400,
		"comments": [
			{"reviewer": "ẩn danh 01", "text": "Giữ được nhịp câu ngắn và sắc thái căng thẳng của đoạn gốc."},
			{"reviewer": "ẩn danh 02", "text": "Cách xưng hô nhất quán, đúng vai vế nhân vật."},
			{"reviewer": "ẩn danh 03", "text": "Không thấy dấu hiệu dịch máy; câu văn đọc tự nhiên."},
			{"reviewer": "ẩn danh 04", "text": "Tên địa danh và thuật ngữ giữ đúng bảng từ của tác giả."},
			{"reviewer": "ẩn danh 05", "text": "Sắc thái u tối của chương được bảo toàn tốt."}
		]
	}
	var applications: Array = store.translator_hiring_applications()
	var has_application := false
	for raw in applications:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == DEMO_WAITLIST_APPLICATION:
			has_application = true
			break
	if not has_application:
		applications.push_front({
			"id": DEMO_WAITLIST_APPLICATION, "post_id": DEMO_WAITLIST_POST,
			"story_id": "s1", "story_title": str(story.get("title", "")),
			"author": author, "lang": "zh", "lang_name": REC_TYPES.language_name("zh"),
			"target_language": "zh", "source_language": "vi",
			"pen_name": "Lâm Tuyết", "applicant_account_id": "translator_lamtuyet",
			"experience": "Trên 3 năm", "pace": "1 chương/tuần",
			"introduction": "Ứng viên tiếng Trung đã hoàn tất bài test và đang chờ tác giả chốt.",
			"sample_source": sample_source, "sample_translation": sample_translation,
			"application_profile": {"pen_name": "Lâm Tuyết", "sample_translation": sample_translation},
			"proposed_author_pct": 60, "proposed_translator_pct": 30, "platform_pct": 10,
			"status": STATUS_WAITLISTED, "stake_locked": true, "deposit_ink": CANDIDATE_STAKE_INK,
			"cert_verified": true, "demo": true,
			"submitted_at": now - 3 * 86400, "waitlist_started_at": now,
			"waitlist_until": until, "decided_at": 0, "refunded_at": 0,
			"waitlist_reason": "Chờ tác giả chốt trong hàng chờ 30 ngày."
		})
		store.translator["hiring_applications"] = applications
		post["applicants"] = int(post.get("applicants", 0)) + 1
	sessions[DEMO_WAITLIST_APPLICATION] = {
		"id": "recruit3_%s" % DEMO_WAITLIST_APPLICATION,
		"application_id": DEMO_WAITLIST_APPLICATION, "job_id": DEMO_WAITLIST_POST,
		"target_language": "zh", "language_name": REC_TYPES.language_name("zh"),
		"genre": str(story.get("genre", "")),
		"sample_source": sample_source, "sample_translation": sample_translation,
		"started_at": now - 33 * 86400, "expires_at": now - 30 * 86400,
		"status": STATUS_WAITLISTED, "base_pool_leaf": CANDIDATE_STAKE_INK,
		"waitlisted_at": now, "waitlist_until": until, "waitlist_deposit_ink": CANDIDATE_STAKE_INK,
		"waitlist_reason": "Chờ tác giả chốt trong hàng chờ 30 ngày.",
		"review_assignments": [], "invite_cohort_size": 5, "staked_reviewer_ids": [],
		"votes": [], "report": report.duplicate(true), "preserved_report": report.duplicate(true),
		"settled_at": int(report.get("settled_at", now)), "demo": true
	}
	state["sessions"] = sessions
	store.translator["recruitment_flow"] = state
	store._save()
	return true

## Gom ứng viên theo đúng ngôn ngữ của tác phẩm: mỗi nhóm biết đã có bản dịch chính
## thức chưa, còn ứng viên chọn được không, và có bắt buộc đăng tin mới không.
static func waitlist_groups(store: Variant, author: String, story_id: String, hub: Dictionary, quality_cases: Array = [], comic_state: Variant = null) -> Array:
	var out: Array = []
	if store == null:
		return out
	var story: Dictionary = store.story_by_id(story_id) if store.has_method("story_by_id") else {}
	if story.is_empty():
		return out
	var media := media_of(store, story)
	var official: Array = official_rows(store, author, hub, story_id, quality_cases, comic_state)
	var languages := _languages_for_pair(store, author, story_id, hub, comic_state, media)
	for code in languages:
		var language := str(code)
		var group := {
			"story_id": story_id,
			"story_title": str(story.get("title", "Tác phẩm")),
			"media": media,
			"language": language,
			"language_name": REC_TYPES.language_name(language),
			"candidates": [],
			"has_official": false,
			"official_translator": "",
			"waitlist_count": 0,
			"selectable_count": 0,
			"reviewing_count": 0,
			"expired_count": 0,
			"is_empty": true,
			"requires_new_job": false,
			"recruiting": false,
			"message": "",
			"open_job_id": "",
			"post_id": "",
			"note": "",
			"test_rule": test_rule_text(media)
		}
		for raw in official:
			var row: Dictionary = raw
			if str(row.get("language", "")) != language:
				continue
			if bool(row.get("terminated", false)):
				continue
			group["has_official"] = true
			group["official_translator"] = str(row.get("translator", ""))
			break
		if media == MEDIA_COMIC:
			group = _comic_group(comic_state, story, language, group)
		else:
			group = _novel_group(store, author, story_id, language, group)
		group["note"] = _group_note(group)
		out.append(group)
	return out


static func _group_note(group: Dictionary) -> String:
	if bool(group.get("has_official", false)):
		return "Ngôn ngữ %s đã có 1 dịch giả chính thức (%s). Mỗi ngôn ngữ chỉ nhận 1 dịch giả; hàng chờ chỉ dùng khi hợp đồng chấm dứt." % [str(group.get("language_name", "")), str(group.get("official_translator", ""))]
	if int(group.get("expired_count", 0)) > 0:
		return "%d ứng viên đã hết hạn 30 ngày, được xóa khỏi hàng chờ và hoàn đủ %s về ví ứng viên." % [int(group.get("expired_count", 0)), ink_text(CANDIDATE_STAKE_INK)]
	if bool(group.get("is_empty", true)):
		if bool(group.get("recruiting", false)):
			return "Tin tuyển cho ngôn ngữ này đang mở và chờ ứng viên nộp bài test."
		return ""
	return "Kết quả đánh giá trước đó của từng ứng viên được giữ nguyên, không phải làm lại bài test."


static func _languages_for_pair(store: Variant, author: String, story_id: String, hub: Dictionary, comic_state: Variant, media: String) -> Array:
	var seen := {}
	var out: Array = []
	for raw in hub.get("jobs", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		if str(job.get("story_id", "")) != story_id:
			continue
		var code := str(job.get("target_language", "")).to_lower()
		if code.is_empty() or seen.has(code):
			continue
		seen[code] = true
		out.append(code)
	if media == MEDIA_COMIC:
		for raw in comic_posts(comic_state, story_id):
			var code := str((raw as Dictionary).get("target_language", "")).to_lower()
			if code.is_empty() or seen.has(code):
				continue
			seen[code] = true
			out.append(code)
		var comic_story: Dictionary = store.story_by_id(story_id) if store != null and store.has_method("story_by_id") else {}
		var target := str(comic_story.get("translation_target", comic_story.get("translation_target_language", "en"))).to_lower()
		if not target.is_empty() and not seen.has(target):
			seen[target] = true
			out.append(target)
	else:
		for raw in RECRUITMENT.author_candidates(store, author):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var candidate: Dictionary = raw
			if str(candidate.get("story_id", "")) != story_id:
				continue
			var code := str(candidate.get("target_language", "")).to_lower()
			if code.is_empty() or seen.has(code):
				continue
			seen[code] = true
			out.append(code)
	for language in translation_languages(hub, story_id):
		var code := str((language as Dictionary).get("code", "")).to_lower()
		if code.is_empty() or seen.has(code):
			continue
		seen[code] = true
		out.append(code)
	for language in comic_accepted_languages(comic_state, story_id):
		var code := str((language as Dictionary).get("code", "")).to_lower()
		if code.is_empty() or seen.has(code):
			continue
		seen[code] = true
		out.append(code)
	var ordered: Array = []
	for language in REC_TYPES.LANGUAGES:
		var code := str((language as Dictionary).get("code", ""))
		if out.has(code):
			ordered.append(code)
	for code in out:
		if not ordered.has(code):
			ordered.append(code)
	return ordered


static func _novel_group(store: Variant, author: String, story_id: String, language: String, group: Dictionary) -> Dictionary:
	var summary: Dictionary = RECRUITMENT.waitlist_summary(store, author, story_id, language)
	group["requires_new_job"] = bool(summary.get("requires_new_job", false))
	group["recruiting"] = bool(summary.get("recruiting", false))
	group["message"] = str(summary.get("message", ""))
	group["open_job_id"] = str(summary.get("open_job_id", ""))
	group["expired_count"] = int(summary.get("expired_count", 0))
	var rows: Array = []
	for raw in RECRUITMENT.author_candidates(store, author):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = raw
		if str(candidate.get("story_id", "")) != story_id:
			continue
		if str(candidate.get("target_language", "")).to_lower() != language:
			continue
		var status := str(candidate.get("status", ""))
		if status in [STATUS_REJECTED, STATUS_ACCEPTED]:
			continue
		var guard: Dictionary = {}
		if status in [STATUS_WAITING_AUTHOR, STATUS_WAITLISTED]:
			guard = RECRUITMENT.waitlist_selection_preview(store, author, str(candidate.get("id", "")))
		var row := candidate_row(candidate, guard)
		if row["can_select"] and bool(group.get("has_official", false)):
			row["can_select"] = false
			row["block_reason"] = "Ngôn ngữ %s đã có 1 dịch giả chính thức. Mỗi ngôn ngữ chỉ nhận 1 dịch giả." % str(group.get("language_name", ""))
		rows.append(row)
		if bool(row.get("can_select", false)):
			group["selectable_count"] = int(group.get("selectable_count", 0)) + 1
		if status == STATUS_REVIEWING:
			group["reviewing_count"] = int(group.get("reviewing_count", 0)) + 1
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _status_rank(str(a.get("status", ""))) < _status_rank(str(b.get("status", "")))
	)
	group["candidates"] = rows
	group["waitlist_count"] = rows.filter(func(row: Dictionary) -> bool: return str(row.get("status", "")) != STATUS_EXPIRED).size()
	group["is_empty"] = rows.filter(func(row: Dictionary) -> bool: return str(row.get("status", "")) != STATUS_EXPIRED).is_empty()
	return group


static func _comic_group(comic_state: Variant, story: Dictionary, language: String, group: Dictionary) -> Dictionary:
	if comic_state == null:
		group["requires_new_job"] = true
		group["is_empty"] = true
		group["message"] = "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."
		return group
	var story_id := str(story.get("id", ""))
	var summary: Dictionary = comic_state.waitlist_summary(story_id, language)
	var has_official := bool(group.get("has_official", false))
	var post_id := "cp_%s_%s" % [story_id, language]
	var post_exists := not (comic_state.post_by_id(post_id) as Dictionary).is_empty()
	group["requires_new_job"] = bool(summary.get("requires_new_job", false)) and not has_official
	group["recruiting"] = not has_official and post_exists and not bool(group["requires_new_job"])
	group["message"] = ""
	if bool(group["requires_new_job"]):
		group["message"] = str(summary.get("message", "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."))
	elif bool(group["recruiting"]):
		group["message"] = "Tin tuyển 10 ảnh %s đang mở — chờ ứng viên nộp bài test." % REC_TYPES.language_name(language)
	group["post_id"] = post_id if post_exists else ""
	var rows: Array = []
	var applications: Array = []
	if comic_state != null and comic_state.has_method("get"):
		var loaded: Variant = comic_state.get("applications")
		if typeof(loaded) == TYPE_ARRAY:
			applications = loaded
	for raw in applications:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var application: Dictionary = raw
		if str(application.get("story_id", "")) != story_id:
			continue
		if str(application.get("language", "")).to_lower() != language:
			continue
		var mapped := _comic_status(str(application.get("status", "")), application)
		if mapped in [STATUS_REJECTED, STATUS_ACCEPTED]:
			continue
		var until := int(application.get("waitlist_until", 0))
		var days_left := 0
		if mapped == STATUS_WAITLISTED:
			days_left = int(ceil(maxf(0.0, float(until - comic_state.now())) / 86400.0))
		var block := ""
		var ok := mapped == STATUS_WAITLISTED and not has_official and post_exists
		if mapped == STATUS_WAITLISTED and has_official:
			block = "Ngôn ngữ %s đã có 1 dịch giả chính thức." % str(group.get("language_name", ""))
		elif mapped == STATUS_WAITLISTED and not post_exists:
			block = "Chưa có tin tuyển 10 ảnh cho ngôn ngữ này; hãy đăng tin mới trước."
		var row := candidate_row({
			"id": str(application.get("id", "")),
			"pen_name": str(application.get("pen_name", application.get("applicant", "Ứng viên"))),
			"status": mapped,
			"media": MEDIA_COMIC,
			"story_id": story_id,
			"target_language": language,
			"waitlist_days_left": days_left,
			"waitlist_until": until,
			"review": application.get("review", {}),
			"preserved_report": application.get("preserved_report", {}),
			"overall_score": comic_state.overall_score(application),
			"author_pct": 60,
			"translator_pct": 30,
			"platform_pct": 10
		}, {"ok": ok, "message": block})
		rows.append(row)
		if bool(row.get("can_select", false)):
			group["selectable_count"] = int(group.get("selectable_count", 0)) + 1
		if mapped == STATUS_REVIEWING:
			group["reviewing_count"] = int(group.get("reviewing_count", 0)) + 1
		elif mapped == STATUS_EXPIRED:
			group["expired_count"] = int(group.get("expired_count", 0)) + 1
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _status_rank(str(a.get("status", ""))) < _status_rank(str(b.get("status", "")))
	)
	group["candidates"] = rows
	group["waitlist_count"] = rows.filter(func(row: Dictionary) -> bool: return str(row.get("status", "")) != STATUS_EXPIRED).size()
	group["is_empty"] = rows.filter(func(row: Dictionary) -> bool: return str(row.get("status", "")) not in [STATUS_EXPIRED]).is_empty()
	return group


static func _comic_status(status: String, application: Dictionary) -> String:
	match status:
		COMIC_TYPES.STATUS_ACCEPTED:
			return STATUS_ACCEPTED
		COMIC_TYPES.STATUS_WAITLISTED:
			if int(application.get("waitlist_until", 0)) <= int(Time.get_unix_time_from_system()):
				return STATUS_EXPIRED
			return STATUS_WAITLISTED
		COMIC_TYPES.STATUS_EXPIRED:
			return STATUS_EXPIRED
		COMIC_TYPES.STATUS_EXPIRED_UNSTAKED:
			return STATUS_EXPIRED
	return STATUS_REVIEWING


static func _status_rank(status: String) -> int:
	match status:
		STATUS_WAITLISTED:
			return 0
		STATUS_WAITING_AUTHOR:
			return 1
		STATUS_REVIEWING:
			return 2
		STATUS_EXPIRED:
			return 4
	return 5


## Bài test dịch giả bắt buộc theo đúng định dạng đã khóa của truyện.
static func test_rule_lines(media: String) -> Array:
	if media == MEDIA_COMIC:
		return [
			"Chọn đúng chương và đúng %d ảnh làm bài test dịch giả." % TEST_IMAGE_COUNT,
			"Ảnh phải đạt chuẩn: rộng ≥ %dpx (khuyến nghị %dpx), cao ≥ %dpx, tỷ lệ %.2f–%.2f, định dạng %s, tối đa %s KB." % [
				COMIC_TYPES.SPEC_MIN_WIDTH, COMIC_TYPES.SPEC_TARGET_WIDTH, COMIC_TYPES.SPEC_MIN_HEIGHT,
				COMIC_TYPES.SPEC_RATIO_MIN, COMIC_TYPES.SPEC_RATIO_MAX,
				" / ".join(PackedStringArray(COMIC_TYPES.SPEC_FORMATS)), UiKit.token(COMIC_TYPES.SPEC_MAX_KB)
			]
		]
	return [
		"Chọn đoạn hoặc chương văn bản gốc làm bài test dịch giả (%d–%d từ)." % [NOVEL_MIN_WORDS, NOVEL_MAX_WORDS],
		"Ứng viên nộp bản dịch thử; hội đồng bản ngữ chấm mù 3 ngày trước khi tác giả quyết định."
	]


static func test_rule_text(media: String) -> String:
	if media == MEDIA_COMIC:
		return "Truyện tranh: chọn chương và đúng %d ảnh đạt chuẩn kích thước làm bài test." % TEST_IMAGE_COUNT
	return "Truyện chữ: chọn đoạn/chương văn bản (%d–%d từ) làm bài test dịch giả." % [NOVEL_MIN_WORDS, NOVEL_MAX_WORDS]


static func count_words(text: String) -> int:
	var count := 0
	var normalized := text.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	for word in normalized.strip_edges().split(" ", false):
		if not word.strip_edges().is_empty():
			count += 1
	return count


static func novel_test_check(text: String) -> Dictionary:
	var words := count_words(text)
	var ok := words >= NOVEL_MIN_WORDS and words <= NOVEL_MAX_WORDS
	var message := ""
	if words == 0:
		message = "Chưa có đoạn văn bản nào cho bài test dịch giả."
	elif words < NOVEL_MIN_WORDS:
		message = "Đoạn test cần ít nhất %d từ (đang có %d từ)." % [NOVEL_MIN_WORDS, words]
	elif words > NOVEL_MAX_WORDS:
		message = "Đoạn test tối đa %d từ (đang có %d từ)." % [NOVEL_MAX_WORDS, words]
	else:
		message = "%d từ · đạt yêu cầu %d–%d từ." % [words, NOVEL_MIN_WORDS, NOVEL_MAX_WORDS]
	return {"ok": ok, "words": words, "min": NOVEL_MIN_WORDS, "max": NOVEL_MAX_WORDS, "message": message}


## Kiểm tra bài test 10 ảnh: đúng 10 ảnh thuộc chương đã chọn và mọi ảnh đạt chuẩn.
static func comic_test_check(images: Array, ids: Array, spec: Dictionary = COMIC_TYPES.SPEC) -> Dictionary:
	var known: Dictionary = {}
	for raw in images:
		if typeof(raw) == TYPE_DICTIONARY:
			known[str((raw as Dictionary).get("id", ""))] = raw
	var unique := COMIC_ENGINE.dedupe_ids(ids)
	var selected: Array = []
	for raw_id in unique:
		if known.has(str(raw_id)):
			selected.append(str(raw_id))
	var missing: Array = []
	for raw_id in unique:
		if not known.has(str(raw_id)):
			missing.append(str(raw_id))
	var invalid: Array = []
	var valid_ids: Array = []
	for image_id in selected:
		var check := COMIC_ENGINE.validate_image(known[image_id], spec)
		if bool(check.get("ok", false)):
			valid_ids.append(image_id)
		else:
			invalid.append(check)
	var count := selected.size()
	var ok := count == TEST_IMAGE_COUNT and invalid.is_empty() and missing.is_empty()
	var message := ""
	if count != TEST_IMAGE_COUNT:
		message = "Cần chọn đúng %d ảnh cho bài test (đang chọn %d)." % [TEST_IMAGE_COUNT, count]
	elif not missing.is_empty():
		message = "Có %d ảnh không thuộc chương đã chọn." % missing.size()
	elif not invalid.is_empty():
		var first: Dictionary = invalid[0]
		message = "Có %d ảnh chưa đạt chuẩn kích thước: %s" % [invalid.size(), str(first.get("message", ""))]
	else:
		message = "Đã chọn đúng %d ảnh đạt chuẩn kích thước." % TEST_IMAGE_COUNT
	return {
		"ok": ok, "count": count, "required": TEST_IMAGE_COUNT, "invalid": invalid,
		"missing": missing, "valid_ids": valid_ids, "message": message,
		"progress_label": "%d/%d" % [count, TEST_IMAGE_COUNT]
	}


## Chốt 1 dịch giả/ngôn ngữ: hàng chờ dùng select_waitlisted (chốt 200 INK đã
## giữ trong ESCROW), hồ sơ đã chốt đánh giá dùng author_decision, truyện tranh
## dùng ComicState.accept. Không nhánh nào trừ ví tác giả hay in thêm INK.
static func select_candidate(store: Variant, author: String, row: Dictionary, wallet: Variant = null, comic_state: Variant = null) -> Dictionary:
	var application_id := str(row.get("id", ""))
	if application_id.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng viên."}
	if str(row.get("media", MEDIA_NOVEL)) == MEDIA_COMIC:
		if comic_state == null:
			return {"ok": false, "message": "Chưa có dữ liệu truyện tranh để chốt dịch giả."}
		return comic_state.accept(application_id)
	var status := str(row.get("status", ""))
	if status == STATUS_WAITLISTED:
		return RECRUITMENT.select_waitlisted(store, author, application_id, wallet)
	if status == STATUS_WAITING_AUTHOR:
		return RECRUITMENT.author_decision(store, author, application_id, true, "Chọn dịch giả sau khi giữ nguyên kết quả đánh giá.", wallet)
	return {"ok": false, "message": "Hồ sơ không ở trạng thái có thể chọn (đang chấm hoặc đã hết hạn)."}


## Mô phỏng tua hết 30 ngày: quét hết hạn hàng chờ truyện chữ và truyện tranh.
static func run_waitlist_sweep(store: Variant, wallet: Variant = null, comic_state: Variant = null) -> Dictionary:
	var forced := RECRUITMENT.expire_waitlists_now(store)
	var novel_expired: Array = RECRUITMENT.process_waitlist(store, wallet)
	var comic_expired: Array = []
	if comic_state != null and comic_state.has_method("sweep_waitlist"):
		comic_expired = comic_state.sweep_waitlist()
	var refunded_ink := 0.0
	for raw in novel_expired:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw
		var refund := float(item.get("refund_ink", 0.0))
		# Hồ sơ mẫu giữ cọc 200 INK trong ESCROW mô phỏng của ứng viên, không nằm
		# trong ví tác giả đang xem; vẫn báo đúng khoản hoàn 200 INK khi hết hạn.
		if refund <= 0.0 and bool(item.get("demo", false)):
			refund = CANDIDATE_STAKE_INK
		refunded_ink += refund
	for raw in comic_expired:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		refunded_ink += float((raw as Dictionary).get("refunded_ink", 0.0))
	var total := novel_expired.size() + comic_expired.size()
	var message := "Không có ứng viên nào trong hàng chờ để hết hạn."
	if total > 0:
		message = "Đã quét %d ứng viên quá 30 ngày: xóa khỏi hàng chờ và hoàn đủ %s về ví ứng viên (không in thêm INK)." % [total, ink_text(refunded_ink)]
	return {
		"forced": forced,
		"novel_expired": novel_expired,
		"comic_expired": comic_expired,
		"count": total,
		"refunded_ink": snappedf(refunded_ink, 0.01),
		"message": message
	}
