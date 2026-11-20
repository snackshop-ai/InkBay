class_name NetStore
extends RefCounted

const SAVE_PATH := "user://netchu_save.json"
const CONTENT_PATH := "res://content/library.json"

const AUTHOR_PROFILES := {
	"Hạ Vũ": {"handle": "@havu", "followers": 12400, "verified": true, "color": "#3f5a52", "bio": "Trinh thám ở những nơi có muối trong gió."},
	"Trần Mộc": {"handle": "@tranmoc", "followers": 9800, "verified": true, "color": "#c58a6a", "bio": "Thanh xuân, thư chưa gửi, mùa hạ không mưa."},
	"Linh San": {"handle": "@linsan", "followers": 15600, "verified": true, "color": "#4d6a7a", "bio": "Bản đồ ký ức và học viện mở cổng lúc nửa đêm."},
	"Đỗ Nam": {"handle": "@donam", "followers": 7300, "verified": false, "color": "#8a7a4a", "bio": "Quán trà cuối hẻm, mở lúc bốn giờ sáng."}
}

const ESCROW_AMOUNT := 100.0
const PROBATION_DAYS := 45
const PROBATION_CHAPTERS := 10
const ESCROW_POOL_ADDRESS := "pi1q7x4m2f9k8v3s6d1a5c0e7h2l9n4r6t8y"
const AUTHOR_BADGE_NAME := "Verified Author"
const TRANSLATOR_DEMO_PATH := "res://content/translator_demo.json"
const TRANSLATOR_REVIEW_TARGET := 10
const TRANSLATOR_REVIEW_MIN := 3
const TRANSLATOR_REVIEW_HOURS := 48
const TRANSLATOR_LOCK_DAYS := 14
const TRANSLATOR_ABANDON_DAYS := 21

const CREATOR_SEED := {
	"Hạ Vũ": {"revenue": 2450000, "holding": 620000, "xp": 1850, "rank": "Top 3"},
	"Trần Mộc": {"revenue": 1680000, "holding": 340000, "xp": 1220, "rank": "Top 8"},
	"Linh San": {"revenue": 3120000, "holding": 890000, "xp": 2410, "rank": "Top 1"},
	"Đỗ Nam": {"revenue": 940000, "holding": 180000, "xp": 760, "rank": "Top 15"}
}

var stories: Array = []
var chapters: Array = []
var wallet: int = 160000
var unlocks: Dictionary = {}
var progress: Dictionary = {}
var ledger: Array = []
var settings := {"theme": "sepia", "size": 18, "spacing": 1.9}
var comments: Dictionary = {}

var tokens := {"READ": 0.0, "USDC": 0.0}
var streak := 0
var last_read_day := ""
var xp_pending := 0.0
var xp_lifetime := 0.0
var xp_cycle_cap := 5000.0
var saved: Dictionary = {}
var offline: Dictionary = {}
var passes: Array = []
var read_log: Dictionary = {}
var earn_today: Dictionary = {}
var follows: Dictionary = {}
var reports: Array = []
var edits: Dictionary = {}
var extra_chapters: Array = []
var creator: Dictionary = {}
var creator_author := "Hạ Vũ"
var custom_stories: Array = []
var author_program: Dictionary = {}
var translator: Dictionary = {}
var translator_demo: Dictionary = {}


func _init() -> void:
	_load_content()
	_seed_defaults()
	_load_save()
	_apply_edits()
	_apply_extra_chapters()
	if comments.is_empty():
		_seed_comments()


func _load_content() -> void:
	var text := FileAccess.get_file_as_string(CONTENT_PATH)
	if text.is_empty():
		push_error("Không đọc được nội dung truyện: " + CONTENT_PATH)
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("library.json không hợp lệ")
		return
	stories = parsed.get("stories", [])
	for story in stories:
		var titles: Array = story.get("chapters", [])
		var opening: Array = story.get("body", [])
		for i in titles.size():
			var is_free: bool = i < int(story.get("free_count", 0)) or int(story.get("price", 0)) == 0
			var body: Array = opening if i == 0 else _continuation(story, i + 1, titles[i])
			chapters.append({
				"id": "%s-%d" % [story.get("id", "s"), i + 1],
				"story_id": story.get("id", ""),
				"index": i + 1,
				"title": titles[i],
				"price": 0 if is_free else int(story.get("price", 0)),
				"body": body
			})


func _continuation(story: Dictionary, number: int, title: String) -> Array:
	var hero: String = story.get("hero", "Nhân vật")
	var place: String = story.get("place", "nơi bắt đầu")
	return [
		"%s quay lại %s vào lúc trời chưa quyết định nổi là sáng hay tối. Sau những gì đã xảy ra, mọi thứ ở đây vẫn giữ nguyên một cách kỳ lạ, như thể nơi này không biết chuyện gì đã đổi thay." % [hero, place],
		"Chương %d bắt đầu bằng một chi tiết rất nhỏ: một dấu vết ai đó để lại đêm qua. %s đứng rất lâu trước nó, và hiểu rằng mình không thể giả vờ đi ngang qua thêm một lần nào nữa." % [number, hero],
		"Có những câu hỏi chỉ mở ra khi người ta chịu ở lại lâu hơn một chút. “%s” không phải là câu trả lời, mà là cái cửa đầu tiên trong một hành lang dài hơn %s tưởng." % [title, hero],
		"Trước khi rời đi, %s viết lại một dòng vào sổ tay. Dòng chữ ấy sẽ còn quay lại ở những chương sau, như một lời hứa đã cũ." % hero
	]


func _seed_defaults() -> void:
	tokens = {"READ": 1240.0, "USDC": 18.50, "PI": 240.0}
	streak = 12
	last_read_day = _today()
	xp_pending = 4820.0
	xp_lifetime = 17620.0
	settings = {"theme": "sepia", "size": 18, "spacing": 1.9}
	creator = CREATOR_SEED.duplicate(true)
	saved = {"s2": true, "s5": true}
	offline = {"s1-1": true, "s1-2": true, "s4-1": true}
	follows = {"Hạ Vũ": true, "Linh San": true}
	progress = {
		"s1": {"chapter": 2, "ratio": 0.38},
		"s2": {"chapter": 3, "ratio": 0.61},
		"s5": {"chapter": 1, "ratio": 0.16}
	}
	passes = [
		{"id": "p1", "kind": "pass", "story_id": "s1", "name": "Hội viên Vàng", "tier": "GOLD", "serial": "#0042", "since": "12/09/2025", "expires": "12/12/2025", "color": "#3f5a52", "perks": ["Đọc sớm 3 ngày", "500 READ mỗi tháng", "Huy hiệu vàng ở bình luận"]},
		{"id": "p2", "kind": "nft", "story_id": "s3", "name": "Người Dẫn Đường", "tier": "EDITION 1/500", "serial": "#0117", "since": "02/10/2025", "expires": "Không hết hạn", "color": "#4d6a7a", "perks": ["Bìa giới hạn", "Chương ngoại truyện", "1.000 XP sáng tác"]},
		{"id": "p3", "kind": "pass", "story_id": "s6", "name": "Hội viên Bạc", "tier": "SILVER", "serial": "#0311", "since": "20/11/2025", "expires": "20/12/2025", "color": "#5a3a6a", "perks": ["Đọc sớm 24 giờ", "Read-to-Earn x2 cuối tuần", "Huy hiệu bạc"]}
	]
	ledger = _sample_ledger()
	_seed_author_program()
	_seed_translator()


func _seed_author_program() -> void:
	var published := 0
	for story in stories_by_author(creator_author):
		published += chapters_of(str(story.get("id", ""))).size()
	author_program = {
		"status": "probation",
		"escrow": ESCROW_AMOUNT,
		"locked_at": int(Time.get_unix_time_from_system()) - 32 * 86400,
		"chapters_baseline": maxi(0, published - 7),
		"extension_days": 0,
		"violations": [],
		"reputation": 68,
		"priority": false,
		"withdrawn": false,
		"kept": false,
		"tx": "0x7c1e…9b02",
		"payout_wallet": "pi1havu…c4a2",
		"slash_history": [],
		"whistleblower_pool": 0.0,
		"original_author_pool": 0.0,
		"platform_pool": 0.0
	}


func _load_translator_demo() -> void:
	translator_demo = {}
	var text := FileAccess.get_file_as_string(TRANSLATOR_DEMO_PATH)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		translator_demo = parsed


func _seed_translator() -> void:
	_load_translator_demo()
	var now := int(Time.get_unix_time_from_system())
	var source := str(translator_demo.get("sample_source", ""))
	var target := str(translator_demo.get("sample_target", ""))
	var comments: Array = translator_demo.get("top_comments", [])
	var glossary: Array = translator_demo.get("glossary", [])
	translator = {
		"profile": {
			"tier": "lead",
			"languages": ["en", "ja"],
			"reputation": 92,
			"completed": 4,
			"chapters": 86,
			"abandon_rate": 3.5,
			"reviews_today": 1,
			"review_limit": 5,
			"review_points": 18,
			"badge": "lead"
		},
		"projects": [
			{
				"id": "tp1", "story_id": "s3", "story": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San",
				"code": "en", "name": "English", "role": "Trưởng nhóm", "chapters_done": 3, "chapters_total": 5,
				"readers": 2100, "revenue": 180000, "status": "Đang dịch", "weekly_target": 2,
				"lock_until": now + 9 * 86400, "last_update_at": now - 2 * 86400, "pause_until": 0,
				"team": ["Bảo Trân"], "draft": ""
			},
			{
				"id": "tp2", "story_id": "s6", "story": "Học Viện Bóng Đêm", "author": "Linh San",
				"code": "ja", "name": "日本語", "role": "Dịch giả", "chapters_done": 5, "chapters_total": 5,
				"readers": 8600, "revenue": 420000, "status": "Hoàn thành", "weekly_target": 2,
				"lock_until": now + 4 * 86400, "last_update_at": now - 3 * 86400, "pause_until": 0,
				"team": [], "draft": ""
			},
			{
				"id": "tp3", "story_id": "s2", "story": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc",
				"code": "en", "name": "English", "role": "Dịch giả", "chapters_done": 4, "chapters_total": 6,
				"readers": 3600, "revenue": 260000, "status": "Đang dịch", "weekly_target": 1,
				"lock_until": now - 1 * 86400, "last_update_at": now - 22 * 86400, "pause_until": 0,
				"team": [], "draft": ""
			}
		],
		"applications": [
			{
				"id": "app_linh", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức", "author": "Hạ Vũ",
				"lang": "en", "lang_name": "English", "anonymous_id": "A17", "name": "Linh Anh",
				"tier": "verified", "completed": 3, "abandon_rate": 2.0, "reputation": 88,
				"status": "reviewing", "submitted_at": now - 20 * 3600, "expires_at": now + 28 * 3600,
				"review_count": 9, "invalid_reviews": 0, "community_score": 4.78,
				"criteria": {"natural": 4.9, "voice": 4.7, "glossary": 4.75},
				"glossary_pct": 96, "machine_flags": 1,
				"machine_note": "1 câu gần mẫu dịch máy, đã được biên tập lại.",
				"comments": comments, "sample_source": source, "sample_target": target,
				"fraud": {"paste_detected": false, "typing_seconds": 1680, "similarity": 0.18},
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": false, "merged": false
			},
			{
				"id": "app_kenji", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức", "author": "Hạ Vũ",
				"lang": "ja", "lang_name": "日本語", "anonymous_id": "K09", "name": "Kenji",
				"tier": "contributor", "completed": 0, "abandon_rate": 12.0, "reputation": 61,
				"status": "ready", "submitted_at": now - 51 * 3600, "expires_at": now - 3 * 3600,
				"review_count": 3, "invalid_reviews": 0, "community_score": 4.2,
				"criteria": {"natural": 4.3, "voice": 4.0, "glossary": 4.3},
				"glossary_pct": 81, "machine_flags": 2,
				"machine_note": "2 câu nghi văn mẫu dịch máy; thuật ngữ đạt 81%.",
				"comments": comments.slice(0, 2), "sample_source": source, "sample_target": target,
				"fraud": {"paste_detected": false, "typing_seconds": 1320, "similarity": 0.26},
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": true, "merged": false
			},
			{
				"id": "app_jin", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức", "author": "Hạ Vũ",
				"lang": "ko", "lang_name": "한국어", "anonymous_id": "K22", "name": "Jin",
				"tier": "verified", "completed": 2, "abandon_rate": 5.0, "reputation": 79,
				"status": "reviewing", "submitted_at": now - 8 * 3600, "expires_at": now + 40 * 3600,
				"review_count": 4, "invalid_reviews": 0, "community_score": 4.4,
				"criteria": {"natural": 4.5, "voice": 4.3, "glossary": 4.4},
				"glossary_pct": 88, "machine_flags": 1,
				"machine_note": "1 câu cần kiểm tra lại cách xưng hô.",
				"comments": comments.slice(0, 1), "sample_source": source, "sample_target": target,
				"fraud": {"paste_detected": false, "typing_seconds": 1500, "similarity": 0.21},
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": false, "merged": false
			},
			{
				"id": "app_minhanh", "story_id": "s1", "story_title": "Người Giữ Đèn Biển", "author": "Hạ Vũ",
				"lang": "en", "lang_name": "English", "anonymous_id": "A03", "name": "Minh Anh",
				"tier": "lead", "completed": 6, "abandon_rate": 1.0, "reputation": 97,
				"status": "approved", "submitted_at": now - 90 * 86400, "expires_at": now - 88 * 86400,
				"review_count": 12, "invalid_reviews": 0, "community_score": 4.9,
				"criteria": {"natural": 4.9, "voice": 4.9, "glossary": 4.9},
				"glossary_pct": 99, "machine_flags": 0, "machine_note": "Không phát hiện mẫu dịch máy.",
				"comments": comments, "sample_source": source, "sample_target": target,
				"fraud": {"paste_detected": false, "typing_seconds": 2400, "similarity": 0.06},
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": true, "merged": true,
				"approved_at": now - 88 * 86400
			}
		],
		"my_applications": [
			{"id": "my1", "story": "Học Viện Bóng Đêm", "author": "Linh San", "lang": "ja", "status": "approved", "score": 4.8, "at": "12/10", "chapters": 5},
			{"id": "my2", "story": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San", "lang": "en", "status": "approved", "score": 4.7, "at": "02/09", "chapters": 5},
			{"id": "my3", "story": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "lang": "en", "status": "approved", "score": 4.6, "at": "18/07", "chapters": 6},
			{"id": "my4", "story": "Quán Trà Của Bà Ngoại", "author": "Đỗ Nam", "lang": "en", "status": "approved", "score": 4.9, "at": "20/05", "chapters": 5}
		],
		"hiring_posts": [
			{"id": "hp1", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức", "code": "ko", "name": "한국어", "share": 20, "pace": "2 chương/tuần", "note": "Giữ giọng trinh thám lạnh, chú ý cách xưng hô giữa Lâm và khách hàng.", "status": "Đang mở", "applicants": 2, "created": "18/11"},
			{"id": "hp2", "story_id": "s1", "story_title": "Người Giữ Đèn Biển", "code": "zh", "name": "中文", "share": 18, "pace": "1 chương/tuần", "note": "Ưu tiên người quen thuộc truyện trinh thám đô thị.", "status": "Đang mở", "applicants": 0, "created": "15/11"},
			{"id": "hp3", "story_id": "s3", "story_title": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San", "code": "fr", "name": "Français", "share": 20, "pace": "1 chương/tuần", "note": "Giữ chất huyền ảo, không Việt hoá tên địa danh.", "status": "Đang mở", "applicants": 1, "created": "19/11"},
			{"id": "hp4", "story_id": "s2", "story_title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "code": "ko", "name": "한국어", "share": 18, "pace": "2 chương/tuần", "note": "Giọng thanh xuân, câu ngắn, nhiều khoảng lặng.", "status": "Đang mở", "applicants": 3, "created": "17/11"}
		],
		"author_translations": [
			{"story_id": "s1", "story_title": "Người Giữ Đèn Biển", "code": "en", "name": "English", "translator": "Minh Anh", "status": "Đã xuất bản", "merged": true}
		],
		"earnings": {"total": 1840000, "available": 640000, "pending": 240000, "month": 380000},
		"ledger": [
			{"label": "Chia bản dịch EN · Bản Đồ Những Ngày Đã Mất", "amount": 42000, "at": "18/11 · 21:04"},
			{"label": "Tip riêng cho dịch giả · Học Viện Bóng Đêm", "amount": 35000, "at": "17/11 · 20:18"},
			{"label": "Story Pass bản dịch JA · Học Viện Bóng Đêm", "amount": 68000, "at": "16/11 · 09:30"},
			{"label": "Chia bản dịch EN · Mùa Hạ Không Có Mưa", "amount": 28000, "at": "15/11 · 22:41"}
		],
		"error_reports": [
			{"id": "er1", "story_id": "s3", "story_title": "Bản Đồ Những Ngày Đã Mất", "chapter": 2, "lang": "en", "quote": "The map only appeared when the sky turned.", "note": "“turned” nên là “shifted” để giữ nghĩa chuyển giông.", "reporters": 2, "status": "open", "at": "2 giờ trước"},
			{"id": "er2", "story_id": "s3", "story_title": "Bản Đồ Những Ngày Đã Mất", "chapter": 1, "lang": "en", "quote": "a shop without a keeper", "note": "Nên là “a shop with no keeper” cho tự nhiên hơn.", "reporters": 1, "status": "open", "at": "5 giờ trước"}
		],
		"review_history": []
	}


func _sample_ledger() -> Array:
	return [
		{"label": "Chia doanh thu chương 4 · Người Giữ Đèn Biển", "amount": 42500, "at": "19/11 · 21:04"},
		{"label": "Read-to-Earn 5 chương · Học Viện Bóng Đêm", "amount": 0, "read": 60, "at": "19/11 · 20:12"},
		{"label": "Mua Story Pass · Bản Đồ Những Ngày Đã Mất", "amount": 0, "usdc": -4.90, "at": "18/11 · 09:30"},
		{"label": "Mở khoá chương 4 · Người Giữ Đèn Biển", "amount": -2500, "at": "17/11 · 22:41"},
		{"label": "Nạp tiền qua VNPay (mô phỏng)", "amount": 100000, "at": "15/11 · 08:20"}
	]


func story_by_slug(slug: String) -> Dictionary:
	for story in stories:
		if story.get("slug", "") == slug:
			return story
	return {}


func story_by_id(id: String) -> Dictionary:
	for story in stories:
		if story.get("id", "") == id:
			return story
	return {}


func chapters_of(story_id: String) -> Array:
	var out: Array = []
	for chapter in chapters:
		if chapter.get("story_id", "") == story_id:
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out


func get_chapter(story_id: String, index: int) -> Dictionary:
	for chapter in chapters:
		if chapter.get("story_id", "") == story_id and int(chapter.get("index", 0)) == index:
			return chapter
	return {}


func chapter_by_id(id: String) -> Dictionary:
	for chapter in chapters:
		if str(chapter.get("id", "")) == id:
			return chapter
	return {}


func is_unlocked(chapter_id: String) -> bool:
	return unlocks.has(chapter_id)


func can_read(chapter: Dictionary) -> Dictionary:
	if chapter.is_empty():
		return {"ok": false, "reason": "missing"}
	if int(chapter.get("price", 0)) == 0:
		return {"ok": true, "reason": "free"}
	if is_unlocked(str(chapter.get("id", ""))):
		return {"ok": true, "reason": "unlocked"}
	return {"ok": false, "reason": "locked"}


func unlock(chapter: Dictionary) -> String:
	var id := str(chapter.get("id", ""))
	if is_unlocked(id):
		return ""
	var price := int(chapter.get("price", 0))
	if wallet < price:
		return "Số dư không đủ. Cần nạp thêm %s." % UiKit.money(price - wallet)
	wallet -= price
	unlocks[id] = true
	var story := story_by_id(str(chapter.get("story_id", "")))
	ledger.push_front({
		"label": "Mở khoá chương %d — %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))],
		"story": str(story.get("title", "")),
		"amount": -price,
		"at": _now()
	})
	_credit_creator(story, price)
	_save()
	return ""


func topup(amount: int) -> void:
	var fee := int(round(float(amount) * 0.0165))
	wallet += amount - fee
	ledger.push_front({
		"label": "Nạp tiền qua VNPay (mô phỏng) · phí %s" % UiKit.money(fee),
		"story": "",
		"amount": amount - fee,
		"at": _now()
	})
	_save()


func progress_of(story_id: String) -> Dictionary:
	return progress.get(story_id, {})


func set_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	progress[story_id] = {"chapter": chapter_index, "ratio": clampf(ratio, 0.0, 1.0)}


func save_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	set_progress(story_id, chapter_index, ratio)
	_save()


func reading_stories() -> Array:
	var out: Array = []
	for story in stories:
		var entry: Dictionary = progress_of(str(story.get("id", "")))
		if entry.is_empty():
			continue
		out.append({"story": story, "progress": entry})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["progress"].get("chapter", 1)) > int(b["progress"].get("chapter", 1)))
	return out


func _save() -> void:
	var data := {
		"version": 2,
		"wallet": wallet,
		"unlocks": unlocks.keys(),
		"progress": progress,
		"settings": settings,
		"ledger": ledger,
		"comments": comments,
		"tokens": tokens,
		"streak": streak,
		"last_read_day": last_read_day,
		"xp_pending": xp_pending,
		"xp_lifetime": xp_lifetime,
		"saved": saved.keys(),
		"offline": offline.keys(),
		"passes": passes,
		"read_log": read_log.keys(),
		"earn_today": earn_today,
		"follows": follows.keys(),
		"reports": reports,
		"edits": edits,
		"extra_chapters": extra_chapters,
		"creator": creator,
		"creator_author": creator_author,
		"custom_stories": custom_stories,
		"author_program": author_program,
		"translator": translator
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	wallet = int(parsed.get("wallet", wallet))
	for id in parsed.get("unlocks", []):
		unlocks[str(id)] = true
	var saved_progress: Dictionary = parsed.get("progress", {})
	for key in saved_progress.keys():
		progress[str(key)] = saved_progress[key]
	var saved_settings: Dictionary = parsed.get("settings", {})
	for key in saved_settings.keys():
		settings[key] = saved_settings[key]
	ledger = parsed.get("ledger", ledger)
	var saved_comments: Dictionary = parsed.get("comments", {})
	for key in saved_comments.keys():
		comments[str(key)] = saved_comments[key]
	var saved_tokens: Dictionary = parsed.get("tokens", {})
	for key in saved_tokens.keys():
		tokens[str(key)] = float(saved_tokens[key])
	streak = int(parsed.get("streak", streak))
	last_read_day = str(parsed.get("last_read_day", last_read_day))
	xp_pending = float(parsed.get("xp_pending", xp_pending))
	xp_lifetime = float(parsed.get("xp_lifetime", xp_lifetime))
	for id in parsed.get("saved", []):
		saved[str(id)] = true
	for id in parsed.get("offline", []):
		offline[str(id)] = true
	if parsed.has("passes"):
		passes = parsed.get("passes", passes)
	for id in parsed.get("read_log", []):
		read_log[str(id)] = true
	var saved_earn: Dictionary = parsed.get("earn_today", {})
	for key in saved_earn.keys():
		earn_today[str(key)] = saved_earn[key]
	for name in parsed.get("follows", []):
		follows[str(name)] = true
	reports = parsed.get("reports", reports)
	var saved_edits: Dictionary = parsed.get("edits", {})
	for key in saved_edits.keys():
		edits[str(key)] = saved_edits[key]
	extra_chapters = parsed.get("extra_chapters", extra_chapters)
	var saved_creator: Dictionary = parsed.get("creator", {})
	for key in saved_creator.keys():
		creator[str(key)] = saved_creator[key]
	creator_author = str(parsed.get("creator_author", creator_author))
	var saved_program: Dictionary = parsed.get("author_program", {})
	for key in saved_program.keys():
		author_program[str(key)] = saved_program[key]
	var saved_translator: Dictionary = parsed.get("translator", {})
	for key in saved_translator.keys():
		translator[str(key)] = saved_translator[key]
	for custom in parsed.get("custom_stories", []):
		if typeof(custom) != TYPE_DICTIONARY:
			continue
		custom_stories.append(custom)
		if story_by_id(str(custom.get("id", ""))).is_empty():
			stories.append(custom)
	if int(parsed.get("version", 0)) < 2:
		if str(settings.get("theme", "")) == "light":
			settings["theme"] = "dark"
		_migrate_ledger()


func _migrate_ledger() -> void:
	var existing := {}
	for entry in ledger:
		existing[str(entry.get("label", ""))] = true
	for entry in _sample_ledger():
		if not existing.has(str(entry.get("label", ""))):
			ledger.append(entry)


func _apply_edits() -> void:
	for story_id in edits.keys():
		var story := story_by_id(str(story_id))
		if story.is_empty():
			continue
		var data: Dictionary = edits[story_id]
		for key in ["title", "synopsis", "status"]:
			if data.has(key):
				story[key] = data[key]
		if data.has("price"):
			story["price"] = int(data["price"])
		if data.has("pass_price"):
			story["pass_price"] = float(data["pass_price"])
		_sync_chapter_prices(story)


func _sync_chapter_prices(story: Dictionary) -> void:
	var price := int(story.get("price", 0))
	var free_count := int(story.get("free_count", 0))
	for chapter in chapters:
		if str(chapter.get("story_id", "")) != str(story.get("id", "")):
			continue
		if int(chapter.get("index", 0)) > free_count:
			chapter["price"] = price


func _apply_extra_chapters() -> void:
	for extra in extra_chapters:
		var story := story_by_id(str(extra.get("story_id", "")))
		if story.is_empty():
			continue
		var index := int(extra.get("index", 0))
		if index <= 0 or not get_chapter(str(story.get("id", "")), index).is_empty():
			continue
		var body: Array = extra.get("body", [])
		chapters.append({
			"id": "%s-%d" % [story.get("id", ""), index],
			"story_id": story.get("id", ""),
			"index": index,
			"title": str(extra.get("title", "Chương mới")),
			"price": int(extra.get("price", 0)),
			"body": body
		})
		var titles: Array = story.get("chapters", [])
		while titles.size() < index:
			titles.append("Chương mới")
		story["chapters"] = titles


func save_settings() -> void:
	_save()


func comments_for(chapter_id: String) -> Array:
	return comments.get(chapter_id, [])


func add_comment(chapter_id: String, text: String) -> void:
	var list: Array = comments.get(chapter_id, [])
	list.append({"name": "Minh Anh", "text": text, "at": "vừa xong"})
	comments[chapter_id] = list
	_save()


func _seed_comments() -> void:
	comments["s1-1"] = [
		{"name": "Hoàng Nam", "text": "Đoạn phong bì ở bậc thềm đọc mà nổi da gà. Tác giả giữ nhịp rất chắc.", "at": "2 giờ trước"},
		{"name": "Thảo Vy", "text": "Mình đọc chương này lúc một giờ sáng, sai lầm lớn. Hóng chương sau.", "at": "4 giờ trước"},
		{"name": "Đỗ Nam", "text": "Chi tiết chiếc ghế gỗ không ai sửa rất hay — nhỏ thôi mà đủ thấy mười năm.", "at": "5 giờ trước"}
	]
	comments["s1-4"] = [
		{"name": "Lan Chi", "text": "Chương này mình mua rồi, đáng từng đồng.", "at": "hôm qua"}
	]


func unlocked_chapters() -> Array:
	var out: Array = []
	for id in unlocks.keys():
		var chapter: Dictionary = chapter_by_id(str(id))
		if not chapter.is_empty():
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out


func authors() -> Array:
	var out: Array = []
	var seen := {}
	for story in stories:
		var name := str(story.get("author", ""))
		if name.is_empty() or seen.has(name):
			continue
		seen[name] = true
		out.append(author_profile(name))
	return out


func author_profile(name: String) -> Dictionary:
	var profile: Dictionary = AUTHOR_PROFILES.get(name, {}).duplicate(true)
	if profile.is_empty():
		profile = {"handle": "", "followers": 0, "verified": false, "color": "#4b4a63", "bio": "Tác giả trên Nét Chữ."}
	profile["name"] = name
	if name == creator_author:
		profile["verified"] = author_badge_active()
	var count := 0
	var reads := 0
	for story in stories:
		if str(story.get("author", "")) == name:
			count += 1
			reads += int(story.get("reads", 0))
	profile["stories"] = count
	profile["reads"] = reads
	return profile


func stories_by_author(name: String) -> Array:
	var out: Array = []
	for story in stories:
		if str(story.get("author", "")) == name:
			out.append(story)
	return out


func is_following(name: String) -> bool:
	return follows.has(name)


func toggle_follow(name: String) -> bool:
	if follows.has(name):
		follows.erase(name)
		_save()
		return false
	follows[name] = true
	_save()
	return true


func is_saved(story_id: String) -> bool:
	return saved.has(story_id)


func toggle_save(story_id: String) -> bool:
	if saved.has(story_id):
		saved.erase(story_id)
		_save()
		return false
	saved[story_id] = true
	_save()
	return true


func saved_stories() -> Array:
	var out: Array = []
	for story in stories:
		if saved.has(str(story.get("id", ""))):
			out.append(story)
	return out


func is_downloaded(chapter_id: String) -> bool:
	return offline.has(chapter_id)


func download_chapter(chapter: Dictionary) -> void:
	var id := str(chapter.get("id", ""))
	if id.is_empty():
		return
	offline[id] = true
	_save()


func remove_download(chapter_id: String) -> void:
	offline.erase(chapter_id)
	_save()


func offline_chapters() -> Array:
	var out: Array = []
	for chapter in chapters:
		if offline.has(str(chapter.get("id", ""))):
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if str(a.get("story_id", "")) == str(b.get("story_id", "")):
			return int(a.get("index", 0)) < int(b.get("index", 0))
		return str(a.get("story_id", "")) < str(b.get("story_id", "")))
	return out


func offline_size_mb() -> String:
	return "%.1f MB" % (float(offline.size()) * 0.18)


func owns_pass(story_id: String) -> bool:
	for pass_item in passes:
		if str(pass_item.get("story_id", "")) == story_id:
			return true
	return false


func pass_for(story_id: String) -> Dictionary:
	for pass_item in passes:
		if str(pass_item.get("story_id", "")) == story_id:
			return pass_item
	return {}


func buy_pass(story: Dictionary) -> String:
	var story_id := str(story.get("id", ""))
	if owns_pass(story_id):
		return "Bạn đã sở hữu Pass của truyện này."
	var price := float(story.get("pass_price", 0.0))
	if price <= 0.0:
		return "Truyện này chưa mở bán Story Pass."
	var balance := float(tokens.get("USDC", 0.0))
	if balance < price:
		return "Không đủ USDC. Cần thêm %.2f USDC." % (price - balance)
	tokens["USDC"] = snappedf(balance - price, 0.01)
	var serial := "#%04d" % (400 + randi() % 600)
	passes.push_front({
		"id": "p_%d" % Time.get_ticks_msec(),
		"kind": "pass",
		"story_id": story_id,
		"name": "Hội viên Độc giả",
		"tier": "PASS",
		"serial": serial,
		"since": _date_label(),
		"expires": "Sau 30 ngày",
		"color": str(story.get("c1", "#4b4a63")),
		"perks": ["Đọc sớm chương mới", "Đọc lại miễn phí toàn bộ", "Huy hiệu độc giả trung thành"]
	})
	ledger.push_front({"label": "Mua Story Pass · %s" % str(story.get("title", "")), "amount": 0, "usdc": -price, "at": _now()})
	_credit_creator(story, int(round(price * 26000.0)))
	_save()
	return ""


func buy_nft(item: Dictionary) -> String:
	var source := str(item.get("id", ""))
	for pass_item in passes:
		if str(pass_item.get("source", "")) == source and not source.is_empty():
			return "Bạn đã sở hữu NFT này."
	var price := float(item.get("price", 0.0))
	var balance := float(tokens.get("USDC", 0.0))
	if balance < price:
		return "Không đủ USDC. Cần thêm %.2f USDC." % (price - balance)
	tokens["USDC"] = snappedf(balance - price, 0.01)
	passes.push_front({
		"id": "nft_%d" % Time.get_ticks_msec(),
		"kind": "nft",
		"source": source,
		"story_id": str(item.get("story_id", "")),
		"name": str(item.get("name", "NFT")),
		"tier": str(item.get("edition", "EDITION")),
		"serial": "#%04d" % (randi() % 400 + 1),
		"since": _date_label(),
		"expires": "Không hết hạn",
		"color": str(item.get("color", "#3f5a52")),
		"perks": item.get("perks", [])
	})
	ledger.push_front({"label": "Mua NFT · %s" % str(item.get("name", "")), "amount": 0, "usdc": -price, "at": _now()})
	_save()
	return ""


func earn_campaign(story: Dictionary) -> Dictionary:
	var campaign: Variant = story.get("read_earn", {})
	if typeof(campaign) != TYPE_DICTIONARY:
		return {}
	return campaign


func earn_rate(story: Dictionary) -> int:
	return int(earn_campaign(story).get("rate", 0))


func earn_cap(story: Dictionary) -> int:
	return int(earn_campaign(story).get("cap", 0))


func earned_today(story_id: String) -> int:
	var entry: Dictionary = earn_today.get(story_id, {})
	if str(entry.get("day", "")) != _today():
		return 0
	return int(entry.get("amount", 0))


func mark_read(chapter: Dictionary) -> Dictionary:
	var result := {"new": false, "xp": 0, "read": 0, "streak": streak}
	var id := str(chapter.get("id", ""))
	if id.is_empty():
		return result
	var story := story_by_id(str(chapter.get("story_id", "")))
	var today := _today()
	if last_read_day != today:
		if last_read_day == _yesterday() or last_read_day.is_empty():
			streak += 1
		else:
			streak = 1
		last_read_day = today
	result["streak"] = streak
	if read_log.has(id):
		return result
	read_log[id] = true
	var xp := 120
	xp_pending += float(xp)
	xp_lifetime += float(xp)
	result["new"] = true
	result["xp"] = xp
	var campaign := earn_campaign(story)
	if not campaign.is_empty():
		var story_id := str(story.get("id", ""))
		var last := earned_today(story_id)
		var cap := int(campaign.get("cap", 0))
		var gain := mini(int(campaign.get("rate", 0)), maxi(0, cap - last))
		if gain > 0:
			tokens["READ"] = float(tokens.get("READ", 0.0)) + float(gain)
			earn_today[story_id] = {"day": today, "amount": last + gain}
			result["read"] = gain
			ledger.push_front({"label": "Read-to-Earn · %s" % str(story.get("title", "")), "amount": 0, "read": gain, "at": _now()})
	_save()
	return result


func claim_reward() -> Dictionary:
	if xp_pending < 1.0:
		return {"ok": false, "message": "Chưa có XP để chốt kỳ này."}
	var claimed := xp_pending
	var reward := snappedf(claimed / 100.0, 0.01)
	var bonus := 25.0 if claimed >= xp_cycle_cap else 0.0
	tokens["READ"] = float(tokens.get("READ", 0.0)) + reward + bonus
	xp_pending = 0.0
	ledger.push_front({
		"label": "Chốt chu kỳ XP · %s XP%s" % [UiKit.group_int(int(round(claimed))), " + thưởng chu kỳ" if bonus > 0.0 else ""],
		"amount": 0,
		"read": reward + bonus,
		"at": _now()
	})
	_save()
	return {"ok": true, "read": reward + bonus, "xp": claimed}


func read_today() -> bool:
	return last_read_day == _today() and not last_read_day.is_empty()


func creator_stats(author: String) -> Dictionary:
	var stats: Dictionary = creator.get(author, {})
	if stats.is_empty():
		stats = {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"}
	return stats


func _credit_creator(story: Dictionary, gross: int) -> void:
	if story.is_empty() or gross <= 0:
		return
	var author := str(story.get("author", ""))
	var stats: Dictionary = creator.get(author, {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"})
	var share := int(round(float(gross) * 0.88))
	stats["revenue"] = int(stats.get("revenue", 0)) + share
	stats["holding"] = int(stats.get("holding", 0)) + share
	stats["xp"] = int(stats.get("xp", 0)) + 12
	creator[author] = stats


func request_payout(author: String) -> String:
	var stats: Dictionary = creator.get(author, {})
	var holding := int(stats.get("holding", 0))
	if holding <= 0:
		return "Chưa có số dư khả dụng để rút."
	stats["holding"] = 0
	creator[author] = stats
	ledger.push_front({"label": "Rút tiền về VCB ••1234 · %s" % author, "amount": 0, "payout": holding, "at": _now()})
	_save()
	return ""


func author_status() -> String:
	return str(author_program.get("status", "reader"))


func author_badge_active() -> bool:
	return author_status() in ["probation", "eligible", "withdrawn", "committed"]


func author_can_publish() -> bool:
	return author_badge_active()


func author_chapters_logged() -> int:
	var published := 0
	for story in stories_by_author(creator_author):
		published += chapters_of(str(story.get("id", ""))).size()
	return maxi(0, published - int(author_program.get("chapters_baseline", published)))


func author_days_logged() -> int:
	var locked_at := int(author_program.get("locked_at", 0))
	if locked_at <= 0:
		return 0
	return maxi(0, int((Time.get_unix_time_from_system() - locked_at) / 86400.0))


func author_required_days() -> int:
	return PROBATION_DAYS + int(author_program.get("extension_days", 0))


func author_open_violations() -> int:
	var count := 0
	for violation in author_program.get("violations", []):
		if str(violation.get("status", "open")) != "resolved":
			count += 1
	return count


func author_severe_count() -> int:
	var count := 0
	for violation in author_program.get("violations", []):
		if str(violation.get("kind", "")) == "severe":
			count += 1
	return count


func author_open_disputes() -> int:
	var count := 0
	for violation in author_program.get("violations", []):
		if str(violation.get("kind", "")) == "severe" and str(violation.get("status", "open")) != "resolved":
			count += 1
	return count


func author_escrow() -> float:
	return float(author_program.get("escrow", 0.0))


func author_reputation() -> int:
	return int(author_program.get("reputation", 0))


func author_eligible() -> bool:
	if author_status() in ["reader", "revoked", "withdrawn"]:
		return false
	if author_escrow() <= 0.0:
		return false
	return author_chapters_logged() >= PROBATION_CHAPTERS \
		and author_days_logged() >= author_required_days() \
		and author_open_violations() == 0


func author_progress_text() -> String:
	return "Tiến độ hoàn 100 Pi ký quỹ: %d/%d chương • %d/%d ngày • %d vi phạm" % [
		author_chapters_logged(), PROBATION_CHAPTERS,
		author_days_logged(), author_required_days(),
		author_open_violations()
	]


func author_next_hint() -> String:
	var status := author_status()
	if status == "revoked":
		return "Quyền đăng bài đã khoá. Huy hiệu tác giả đã bị thu hồi."
	if status == "withdrawn":
		return "Bạn đã hoàn tất ký quỹ và vẫn giữ huy hiệu tác giả."
	if status == "committed":
		return "100 Pi đang duy trì trong quỹ để tăng điểm uy tín."
	if author_eligible():
		return "Đủ điều kiện hoàn cọc. Bạn có thể rút 100 Pi hoặc để lại quỹ."
	var parts: Array = []
	var chapters_left := maxi(0, PROBATION_CHAPTERS - author_chapters_logged())
	var days_left := maxi(0, author_required_days() - author_days_logged())
	var open := author_open_violations()
	if chapters_left > 0:
		parts.append("%d chương" % chapters_left)
	if days_left > 0:
		parts.append("%d ngày" % days_left)
	if open > 0:
		parts.append("%d vi phạm chưa khắc phục" % open)
	if parts.is_empty():
		return "Đang hoàn tất bước xét duyệt cuối."
	var joined := ""
	for i in parts.size():
		if i > 0:
			joined += " và " if i == parts.size() - 1 else ", "
		joined += str(parts[i])
	return "Còn " + joined + " để mở khoá hoàn cọc."


func author_last_severe() -> Dictionary:
	var violations: Array = author_program.get("violations", [])
	for i in range(violations.size() - 1, -1, -1):
		if str(violations[i].get("kind", "")) == "severe":
			return violations[i]
	return {}


func join_author_program() -> Dictionary:
	if author_badge_active():
		return {"ok": false, "message": "Bạn đã là tác giả xác thực."}
	var balance := float(tokens.get("PI", 0.0))
	if balance < ESCROW_AMOUNT:
		return {"ok": false, "message": "Ví Pi cần tối thiểu 100 Pi để ký quỹ."}
	var published := 0
	for story in stories_by_author(creator_author):
		published += chapters_of(str(story.get("id", ""))).size()
	tokens["PI"] = balance - ESCROW_AMOUNT
	var tx := "0x%04x…%04x" % [randi() % 65536, randi() % 65536]
	author_program = {
		"status": "probation",
		"escrow": ESCROW_AMOUNT,
		"locked_at": int(Time.get_unix_time_from_system()),
		"chapters_baseline": published,
		"extension_days": 0,
		"violations": [],
		"reputation": 40,
		"priority": false,
		"withdrawn": false,
		"kept": false,
		"tx": tx,
		"payout_wallet": "pi1havu…c4a2",
		"slash_history": [],
		"whistleblower_pool": 0.0,
		"original_author_pool": 0.0,
		"platform_pool": 0.0
	}
	ledger.push_front({"label": "Ký quỹ tác giả · 100 Pi vào Escrow Pool", "amount": 0, "at": _now()})
	_save()
	return {"ok": true, "tx": tx}


func author_light_violation(label: String, days: int = 7) -> Dictionary:
	if not author_badge_active():
		return {"ok": false, "message": "Tài khoản chưa có huy hiệu tác giả."}
	var violation := {
		"id": "v%d" % int(Time.get_unix_time_from_system()),
		"kind": "light",
		"label": label,
		"days": days,
		"status": "open",
		"at": _now()
	}
	var violations: Array = author_program.get("violations", [])
	violations.append(violation)
	author_program["violations"] = violations
	author_program["extension_days"] = int(author_program.get("extension_days", 0)) + days
	ledger.push_front({"label": "Cảnh báo vi phạm nhẹ · lùi hoàn cọc %d ngày" % days, "amount": 0, "at": _now()})
	_save()
	return {"ok": true, "violation": violation}


func author_resolve_violation(violation_id: String) -> void:
	var violations: Array = author_program.get("violations", [])
	for violation in violations:
		if str(violation.get("id", "")) == violation_id:
			violation["status"] = "resolved"
			violation["resolved_at"] = _now()
	author_program["violations"] = violations
	_save()


func author_severe_violation(label: String, percent: float = 50.0, original_verified: bool = false) -> Dictionary:
	if not author_badge_active() and author_status() != "revoked":
		return {"ok": false, "message": "Tài khoản chưa có huy hiệu tác giả."}
	var escrow := author_escrow()
	if escrow <= 0.0:
		return {"ok": false, "message": "Quỹ ký quỹ đã hết, không còn khoản để tịch thu."}
	var ratio := clampf(percent, 0.0, 100.0) / 100.0
	var amount := snappedf(escrow * ratio, 0.01)
	var remaining := snappedf(escrow - amount, 0.01)
	var whistleblower := snappedf(amount * 0.5, 0.01)
	var original := snappedf(amount * 0.3, 0.01)
	var platform := snappedf(amount - whistleblower - original, 0.01)
	author_program["escrow"] = remaining
	author_program["status"] = "revoked"
	author_program["priority"] = false
	author_program["reputation"] = maxi(0, int(author_program.get("reputation", 0)) - 25)
	author_program["whistleblower_pool"] = snappedf(float(author_program.get("whistleblower_pool", 0.0)) + whistleblower, 0.01)
	author_program["original_author_pool"] = snappedf(float(author_program.get("original_author_pool", 0.0)) + original, 0.01)
	author_program["platform_pool"] = snappedf(float(author_program.get("platform_pool", 0.0)) + platform, 0.01)
	var violation := {
		"id": "s%d" % int(Time.get_unix_time_from_system()),
		"kind": "severe",
		"label": label,
		"percent": percent,
		"slash": amount,
		"status": "open",
		"at": _now(),
		"original_verified": original_verified
	}
	var violations: Array = author_program.get("violations", [])
	violations.append(violation)
	author_program["violations"] = violations
	var history: Array = author_program.get("slash_history", [])
	history.append({"label": label, "amount": amount, "whistleblower": whistleblower, "original": original, "platform": platform, "at": _now()})
	author_program["slash_history"] = history
	ledger.push_front({"label": "Tịch thu ký quỹ · %s · %s Pi" % [label, _pi_text(amount)], "amount": 0, "at": _now()})
	_save()
	return {
		"ok": true,
		"amount": amount,
		"remaining": remaining,
		"whistleblower": whistleblower,
		"original": original,
		"platform": platform,
		"original_held": not original_verified,
		"violation": violation
	}


func author_withdraw() -> Dictionary:
	if not author_eligible():
		return {"ok": false, "message": "Chưa đủ điều kiện hoàn cọc."}
	var amount := author_escrow()
	tokens["PI"] = snappedf(float(tokens.get("PI", 0.0)) + amount, 0.01)
	author_program["escrow"] = 0.0
	author_program["status"] = "withdrawn"
	author_program["withdrawn"] = true
	author_program["withdrawn_at"] = _now()
	ledger.push_front({"label": "Hoàn ký quỹ tác giả · %s Pi về ví Pi" % _pi_text(amount), "amount": 0, "at": _now()})
	_save()
	return {"ok": true, "amount": amount}


func author_keep_escrow() -> Dictionary:
	if not author_eligible():
		return {"ok": false, "message": "Chưa đủ điều kiện xét duyệt."}
	if author_status() == "committed":
		return {"ok": false, "message": "100 Pi đang được duy trì trong quỹ rồi."}
	author_program["status"] = "committed"
	author_program["kept"] = true
	author_program["priority"] = true
	author_program["reputation"] = int(author_program.get("reputation", 0)) + 12
	ledger.push_front({"label": "Tái ký quỹ 100 Pi · tăng điểm uy tín", "amount": 0, "at": _now()})
	_save()
	return {"ok": true, "reputation": int(author_program.get("reputation", 0))}


func author_simulate_eligible() -> void:
	if not author_badge_active():
		return
	var published := 0
	for story in stories_by_author(creator_author):
		published += chapters_of(str(story.get("id", ""))).size()
	author_program["chapters_baseline"] = maxi(0, published - PROBATION_CHAPTERS)
	author_program["locked_at"] = int(Time.get_unix_time_from_system()) - (author_required_days() + 1) * 86400
	var violations: Array = author_program.get("violations", [])
	for violation in violations:
		violation["status"] = "resolved"
	author_program["violations"] = violations
	_save()


func author_reset_demo() -> void:
	var escrow := author_escrow()
	tokens["PI"] = snappedf(float(tokens.get("PI", 0.0)) + escrow, 0.01)
	author_program = {
		"status": "reader",
		"escrow": 0.0,
		"locked_at": 0,
		"chapters_baseline": 0,
		"extension_days": 0,
		"violations": [],
		"reputation": 0,
		"priority": false,
		"withdrawn": false,
		"kept": false,
		"tx": "",
		"payout_wallet": "pi1havu…c4a2",
		"slash_history": [],
		"whistleblower_pool": 0.0,
		"original_author_pool": 0.0,
		"platform_pool": 0.0
	}
	_save()


func author_restore_seed() -> void:
	_seed_author_program()
	tokens["PI"] = 240.0
	_save()


func translator_profile() -> Dictionary:
	return translator.get("profile", {})


func translator_reset_demo() -> void:
	_seed_translator()
	_save()


func translator_tier() -> String:
	return str(translator_profile().get("tier", "none"))


func translator_languages() -> Array:
	return translator_profile().get("languages", [])


func translator_tier_name(tier: String = "") -> String:
	var key := tier if not tier.is_empty() else translator_tier()
	match key:
		"lead": return "Trưởng nhóm / Hiệu đính"
		"verified": return "Dịch giả Chính thức"
		"contributor": return "Cộng tác viên"
		_: return "Chưa tham gia"


func translator_word_count(text: String) -> int:
	return text.strip_edges().split(" ", false).size()


func translator_applications() -> Array:
	translator_close_due_sessions()
	return translator.get("applications", [])


func translator_pending_count() -> int:
	var count := 0
	for app in translator.get("applications", []):
		if str(app.get("status", "")) in ["reviewing", "ready"]:
			count += 1
	return count


func translator_application(app_id: String) -> Dictionary:
	for app in translator.get("applications", []):
		if str(app.get("id", "")) == app_id:
			return app
	return {}


func translator_author_translations() -> Array:
	return translator.get("author_translations", [])


func translator_hiring_posts() -> Array:
	return translator.get("hiring_posts", [])


func translator_projects() -> Array:
	return translator.get("projects", [])


func translator_project(project_id: String) -> Dictionary:
	for project in translator.get("projects", []):
		if str(project.get("id", "")) == project_id:
			return project
	return {}


func translator_can_review_lang(code: String) -> bool:
	return code in translator_languages()


func translator_review_remaining() -> int:
	var profile := translator_profile()
	return maxi(0, int(profile.get("review_limit", 5)) - int(profile.get("reviews_today", 0)))


func translator_review_queue() -> Array:
	translator_close_due_sessions()
	var out: Array = []
	for app in translator.get("applications", []):
		if str(app.get("status", "")) != "reviewing":
			continue
		if bool(app.get("reviewed_by_me", false)) or bool(app.get("is_mine", false)):
			continue
		out.append(app)
	return out


func translator_apply(story_slug: String, code: String, experience: String, pace: String, draft_text: String, flags: Dictionary) -> Dictionary:
	var story := story_by_slug(story_slug)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện."}
	if code in translator_covered_languages(str(story.get("id", ""))):
		return {"ok": false, "message": "Ngôn ngữ này đã có bản dịch chính thức."}
	var now := int(Time.get_unix_time_from_system())
	var profile := translator_profile()
	var lang_names := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
	var applications: Array = translator.get("applications", [])
	var app := {
		"id": "app_%d_%d" % [now, applications.size()],
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "")),
		"author": str(story.get("author", "")),
		"lang": code,
		"lang_name": str(lang_names.get(code, code.to_upper())),
		"anonymous_id": "A%02d" % (20 + applications.size()),
		"name": creator_author,
		"tier": str(profile.get("tier", "contributor")),
		"completed": int(profile.get("completed", 0)),
		"abandon_rate": float(profile.get("abandon_rate", 0.0)),
		"reputation": int(profile.get("reputation", 0)),
		"status": "reviewing",
		"submitted_at": now,
		"expires_at": now + TRANSLATOR_REVIEW_HOURS * 3600,
		"review_count": 0,
		"invalid_reviews": 0,
		"community_score": 0.0,
		"criteria": {"natural": 0.0, "voice": 0.0, "glossary": 0.0},
		"glossary_pct": int(flags.get("glossary_pct", 92)),
		"machine_flags": int(flags.get("machine_flags", 0)),
		"machine_note": str(flags.get("machine_note", "Chưa ghi nhận cảnh báo.")),
		"comments": [],
		"sample_source": str(translator_demo.get("sample_source", "")),
		"sample_target": draft_text,
		"fraud": flags.get("fraud", {}),
		"glossary": translator_demo.get("glossary", []),
		"reviewed_by_me": false,
		"summary_ready": false,
		"merged": false,
		"is_mine": true,
		"experience": experience,
		"pace": pace
	}
	applications.append(app)
	translator["applications"] = applications
	var mine: Array = translator.get("my_applications", [])
	mine.push_front({
		"id": str(app["id"]), "story": str(app["story_title"]), "author": str(app["author"]),
		"lang": code, "status": "reviewing", "score": 0.0, "at": _date_label(), "chapters": 0
	})
	translator["my_applications"] = mine
	_save()
	return {"ok": true, "application": app}


func translator_review_application(app_id: String, scores: Dictionary, comment: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty():
		return {"ok": false, "message": "Không tìm thấy bản dịch thử."}
	if str(app.get("status", "")) != "reviewing":
		return {"ok": false, "message": "Phiên đánh giá này đã đóng."}
	if bool(app.get("reviewed_by_me", false)):
		return {"ok": false, "message": "Bạn đã đánh giá bản dịch này rồi."}
	if translator_review_remaining() <= 0:
		return {"ok": false, "message": "Đã dùng hết lượt đánh giá hôm nay."}
	if comment.strip_edges().length() < 20:
		return {"ok": false, "message": "Nhận xét cần ít nhất 20 ký tự."}
	var n := clampf(float(scores.get("natural", 0.0)), 1.0, 5.0)
	var v := clampf(float(scores.get("voice", 0.0)), 1.0, 5.0)
	var g := clampf(float(scores.get("glossary", 0.0)), 1.0, 5.0)
	var mine := (n + v + g) / 3.0
	var count := int(app.get("review_count", 0))
	var baseline := float(app.get("community_score", 0.0))
	if count < TRANSLATOR_REVIEW_MIN:
		baseline = mine
	var delta := absf(mine - baseline)
	var valid := count < TRANSLATOR_REVIEW_MIN or delta <= 1.5
	app["reviewed_by_me"] = true
	var profile := translator_profile()
	profile["reviews_today"] = int(profile.get("reviews_today", 0)) + 1
	translator["profile"] = profile
	if valid:
		var new_count := count + 1
		app["community_score"] = snappedf((baseline * count + mine) / new_count, 0.01)
		var criteria: Dictionary = app.get("criteria", {})
		var incoming := {"natural": n, "voice": v, "glossary": g}
		for key in incoming.keys():
			var old_value: float = criteria.get(key, mine)
			var new_value: float = incoming[key]
			criteria[key] = snappedf((old_value * count + new_value) / new_count, 0.01)
		app["criteria"] = criteria
		app["review_count"] = new_count
		profile["review_points"] = int(profile.get("review_points", 0)) + 2
		var comments: Array = app.get("comments", [])
		comments.append({"en": comment.strip_edges(), "vi": comment.strip_edges(), "stars": int(round(mine))})
		app["comments"] = comments
		var now := int(Time.get_unix_time_from_system())
		if new_count >= TRANSLATOR_REVIEW_TARGET or (new_count >= TRANSLATOR_REVIEW_MIN and now >= int(app.get("expires_at", 0))):
			app["status"] = "ready"
			app["summary_ready"] = true
			app["closed_at"] = now
	else:
		app["invalid_reviews"] = int(app.get("invalid_reviews", 0)) + 1
	translator["profile"] = profile
	var history: Array = translator.get("review_history", [])
	history.push_front({"app_id": app_id, "score": snappedf(mine, 0.01), "valid": valid, "at": _now(), "delta": snappedf(delta, 0.01)})
	translator["review_history"] = history
	_save()
	return {
		"ok": true, "valid": valid, "score": snappedf(mine, 0.01), "community": float(app.get("community_score", 0.0)),
		"count": int(app.get("review_count", 0)), "delta": snappedf(delta, 0.01),
		"closed": str(app.get("status", "")) == "ready", "application": app
	}


func translator_close_due_sessions() -> void:
	var changed := false
	var now := int(Time.get_unix_time_from_system())
	var applications: Array = translator.get("applications", [])
	for app in applications:
		if str(app.get("status", "")) != "reviewing":
			continue
		if int(app.get("review_count", 0)) >= TRANSLATOR_REVIEW_MIN and now >= int(app.get("expires_at", 0)):
			app["status"] = "ready"
			app["summary_ready"] = true
			app["closed_at"] = now
			changed = true
	if changed:
		translator["applications"] = applications
		_save()


func translator_author_decision(app_id: String, approve: bool) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ."}
	if not bool(app.get("summary_ready", false)) or str(app.get("status", "")) not in ["reviewing", "ready"]:
		return {"ok": false, "message": "Phiên đánh giá chưa đủ điều kiện chốt."}
	if approve:
		app["status"] = "approved"
		app["merged"] = true
		app["approved_at"] = int(Time.get_unix_time_from_system())
		app["lock_until"] = int(Time.get_unix_time_from_system()) + TRANSLATOR_LOCK_DAYS * 86400
		var list: Array = translator.get("author_translations", [])
		list.push_front({
			"story_id": str(app.get("story_id", "")), "story_title": str(app.get("story_title", "")),
			"code": str(app.get("lang", "")), "name": str(app.get("lang_name", "")),
			"translator": str(app.get("name", "")), "status": "Đã xuất bản",
			"merged": true, "application_id": app_id
		})
		translator["author_translations"] = list
	else:
		app["status"] = "rejected"
		app["merged"] = false
		app["rejected_at"] = int(Time.get_unix_time_from_system())
	_save()
	return {"ok": true, "approved": approve, "application": app}


func translator_create_hiring(story_id: String, code: String, share: int, pace: String, note: String) -> Dictionary:
	var story := story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện."}
	var lang_names := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
	var posts: Array = translator.get("hiring_posts", [])
	var post := {
		"id": "hp_%d" % int(Time.get_unix_time_from_system()),
		"story_id": story_id, "story_title": str(story.get("title", "")),
		"code": code, "name": str(lang_names.get(code, code.to_upper())),
		"share": share, "pace": pace, "note": note, "status": "Đang mở",
		"applicants": 0, "created": _date_label()
	}
	posts.push_front(post)
	translator["hiring_posts"] = posts
	_save()
	return {"ok": true, "post": post}


func translator_languages_for_story(story_id: String) -> Array:
	var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc", "translator": "Bản gốc"}]
	var order := ["en", "ja", "ko", "es", "fr", "th", "zh"]
	var lang_names := {"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "th": "ไทย", "zh": "中文"}
	for code in order:
		var found: Dictionary = {}
		for app in translator.get("applications", []):
			if str(app.get("story_id", "")) == story_id and str(app.get("lang", "")) == code:
				found = app
		for item in translator.get("author_translations", []):
			if str(item.get("story_id", "")) == story_id and str(item.get("code", "")) == code:
				found = item
		if found.is_empty():
			continue
		var status := "Đã xuất bản"
		var person := str(found.get("translator", found.get("name", "")))
		if str(found.get("status", "")) == "reviewing":
			status = "Đang thẩm định"
			person = "Ẩn danh"
		elif str(found.get("status", "")) == "ready":
			status = "Chờ tác giả duyệt"
			person = "Ẩn danh"
		elif str(found.get("status", "")) == "rejected":
			status = "Đã từ chối"
		out.append({"code": code, "name": str(lang_names.get(code, code.to_upper())), "status": status, "translator": person})
	return out


func translator_covered_languages(story_id: String) -> Array:
	var out: Array = ["vi"]
	for item in translator.get("author_translations", []):
		if str(item.get("story_id", "")) == story_id:
			var code := str(item.get("code", ""))
			if not out.has(code):
				out.append(code)
	return out


func translator_report_error(story_id: String, chapter_index: int, lang: String, quote: String, note: String) -> Dictionary:
	var reports: Array = translator.get("error_reports", [])
	for report in reports:
		if str(report.get("story_id", "")) == story_id and int(report.get("chapter", 0)) == chapter_index and str(report.get("lang", "")) == lang and str(report.get("status", "")) == "open":
			if str(report.get("quote", "")).strip_edges().to_lower() == quote.strip_edges().to_lower():
				report["reporters"] = int(report.get("reporters", 1)) + 1
				_save()
				return {"ok": true, "merged": true, "report": report}
	var report := {
		"id": "er_%d" % int(Time.get_unix_time_from_system()),
		"story_id": story_id, "story_title": str(story_by_id(story_id).get("title", "")),
		"chapter": chapter_index, "lang": lang, "quote": quote.strip_edges(),
		"note": note.strip_edges(), "reporters": 1, "status": "open", "at": "vừa xong"
	}
	reports.push_front(report)
	translator["error_reports"] = reports
	_save()
	return {"ok": true, "merged": false, "report": report}


func translator_resolve_error(report_id: String) -> void:
	var reports: Array = translator.get("error_reports", [])
	for report in reports:
		if str(report.get("id", "")) == report_id:
			report["status"] = "resolved"
			report["resolved_at"] = _now()
	translator["error_reports"] = reports
	var profile := translator_profile()
	profile["review_points"] = int(profile.get("review_points", 0)) + 1
	translator["profile"] = profile
	_save()


func translator_project_lock_days(project: Dictionary) -> int:
	var until := int(project.get("lock_until", 0))
	if until <= 0:
		return 0
	return maxi(0, int(ceil(float(until - int(Time.get_unix_time_from_system())) / 86400.0)))


func translator_project_idle_days(project: Dictionary) -> int:
	var last := int(project.get("last_update_at", 0))
	if last <= 0:
		return 0
	return maxi(0, int((int(Time.get_unix_time_from_system()) - last) / 86400.0))


func translator_project_takeover(project: Dictionary) -> bool:
	if str(project.get("status", "")) == "Tạm nghỉ":
		return false
	if int(project.get("pause_until", 0)) > int(Time.get_unix_time_from_system()):
		return false
	return translator_project_idle_days(project) >= TRANSLATOR_ABANDON_DAYS and int(project.get("chapters_done", 0)) < int(project.get("chapters_total", 0))


func translator_save_draft(project_id: String, text: String) -> void:
	var project := translator_project(project_id)
	if project.is_empty():
		return
	project["draft"] = text
	_save()


func translator_submit_chapter(project_id: String) -> Dictionary:
	var project := translator_project(project_id)
	if project.is_empty():
		return {"ok": false, "message": "Không tìm thấy dự án."}
	var done := int(project.get("chapters_done", 0))
	var total := int(project.get("chapters_total", 0))
	if done >= total:
		return {"ok": false, "message": "Bạn đã dịch hết số chương hiện có."}
	project["chapters_done"] = done + 1
	project["revenue"] = int(project.get("revenue", 0)) + 42000
	project["readers"] = int(project.get("readers", 0)) + 120
	project["last_update_at"] = int(Time.get_unix_time_from_system())
	project["status"] = "Đang dịch"
	project["draft"] = ""
	var ledger: Array = translator.get("ledger", [])
	ledger.push_front({"label": "Chia bản dịch %s · %s" % [str(project.get("name", "")).to_upper(), str(project.get("story", ""))], "amount": 42000, "at": _now()})
	translator["ledger"] = ledger
	_save()
	return {"ok": true, "project": project}


func translator_set_pause(project_id: String, days: int = 7) -> void:
	var project := translator_project(project_id)
	if project.is_empty():
		return
	project["status"] = "Tạm nghỉ"
	project["pause_until"] = int(Time.get_unix_time_from_system()) + days * 86400
	_save()


func translator_resume(project_id: String) -> void:
	var project := translator_project(project_id)
	if project.is_empty():
		return
	project["status"] = "Đang dịch"
	project["pause_until"] = 0
	project["last_update_at"] = int(Time.get_unix_time_from_system())
	_save()


func translator_withdraw_earnings() -> Dictionary:
	var earnings: Dictionary = translator.get("earnings", {})
	var amount := int(earnings.get("available", 0))
	if amount <= 0:
		return {"ok": false, "message": "Chưa có thu nhập khả dụng."}
	earnings["available"] = 0
	translator["earnings"] = earnings
	var ledger: Array = translator.get("ledger", [])
	ledger.push_front({"label": "Rút thu nhập dịch về ví · %s" % UiKit.money(amount), "amount": 0, "payout": amount, "at": _now()})
	translator["ledger"] = ledger
	_save()
	return {"ok": true, "amount": amount}


func _pi_text(value: float) -> String:
	if absf(value - roundf(value)) < 0.001:
		return str(int(roundf(value)))
	return ("%.2f" % value).replace(".", ",")


func update_story(story_id: String, data: Dictionary) -> void:
	var story := story_by_id(story_id)
	if story.is_empty():
		return
	for key in ["title", "synopsis", "status"]:
		if data.has(key):
			story[key] = data[key]
	if data.has("price"):
		story["price"] = int(data["price"])
	if data.has("pass_price"):
		story["pass_price"] = float(data["pass_price"])
	edits[story_id] = {
		"title": str(story.get("title", "")),
		"synopsis": str(story.get("synopsis", "")),
		"status": str(story.get("status", "")),
		"price": int(story.get("price", 0)),
		"pass_price": float(story.get("pass_price", 0.0))
	}
	_sync_chapter_prices(story)
	_save()


func add_story(author: String, title: String, synopsis: String, genre: String, price: int, pass_price: float, first_chapter: String) -> Dictionary:
	var number := stories.size() + 1
	var story_id := "c%d" % number
	while not story_by_id(story_id).is_empty():
		number += 1
		story_id = "c%d" % number
	var palette := [
		["#3f5a52", "#16241f"],
		["#c58a6a", "#7a3f38"],
		["#4d6a7a", "#1e2c38"],
		["#8a7a4a", "#3c3524"],
		["#6a5478", "#2a2032"],
		["#7a4a4a", "#301c1c"]
	]
	var tone: Array = palette[number % palette.size()]
	var story := {
		"id": story_id,
		"slug": "truyen-moi-%d" % number,
		"title": title,
		"author": author,
		"genre": genre,
		"tags": [genre],
		"status": "Đang ra",
		"featured": false,
		"synopsis": synopsis,
		"c1": tone[0],
		"c2": tone[1],
		"glyph": title.substr(0, 1).to_upper(),
		"reads": 0,
		"rating": 5.0,
		"free_count": 1,
		"price": price,
		"pass_price": pass_price,
		"read_earn": {"rate": 8, "cap": 40},
		"updated": "vừa xong",
		"hero": "Nhân vật",
		"place": "nơi câu chuyện bắt đầu",
		"chapters": [],
		"body": []
	}
	stories.append(story)
	custom_stories.append(story)
	_save()
	add_chapter(story_id, "Chương 1: Mở đầu", first_chapter)
	return story


func add_chapter(story_id: String, title: String, body_text: String) -> Dictionary:
	var story := story_by_id(story_id)
	if story.is_empty():
		return {}
	var existing: Array = chapters_of(story_id)
	var index := existing.size() + 1
	var paragraphs: Array = []
	for block in body_text.split("\n", false):
		var paragraph := block.strip_edges()
		if not paragraph.is_empty():
			paragraphs.append(paragraph)
	if paragraphs.is_empty():
		paragraphs.append("Chương mới vừa được đăng. Nội dung sẽ được cập nhật tiếp.")
	var is_free := index <= int(story.get("free_count", 0)) or int(story.get("price", 0)) == 0
	var chapter := {
		"id": "%s-%d" % [story_id, index],
		"story_id": story_id,
		"index": index,
		"title": title,
		"price": 0 if is_free else int(story.get("price", 0)),
		"body": paragraphs
	}
	chapters.append(chapter)
	var titles: Array = story.get("chapters", [])
	titles.append(title)
	story["chapters"] = titles
	story["updated"] = "vừa xong"
	extra_chapters.append({"story_id": story_id, "index": index, "title": title, "body": paragraphs, "price": chapter["price"]})
	_save()
	return chapter


func report(story_id: String, reason: String) -> void:
	reports.push_front({"story_id": story_id, "reason": reason, "at": _now(), "status": "Đang xem xét"})
	_save()


func is_reported(story_id: String) -> bool:
	for item in reports:
		if str(item.get("story_id", "")) == story_id:
			return true
	return false


func _today() -> String:
	return Time.get_date_string_from_system()


func _yesterday() -> String:
	var now := int(Time.get_unix_time_from_system())
	return Time.get_date_string_from_unix_time(now - 86400)


func _now() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%02d/%02d · %02d:%02d" % [int(d.day), int(d.month), int(d.hour), int(d.minute)]


func _date_label() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%02d/%02d/%04d" % [int(d.day), int(d.month), int(d.year)]


func reset_all() -> void:
	wallet = 160000
	unlocks.clear()
	progress.clear()
	comments.clear()
	ledger.clear()
	settings = {"theme": "sepia", "size": 18, "spacing": 1.9}
	tokens = {"READ": 0.0, "USDC": 0.0}
	streak = 0
	last_read_day = ""
	xp_pending = 0.0
	xp_lifetime = 0.0
	saved.clear()
	offline.clear()
	passes.clear()
	read_log.clear()
	earn_today.clear()
	follows.clear()
	reports.clear()
	edits.clear()
	extra_chapters.clear()
	creator.clear()
	custom_stories.clear()
	creator_author = "Hạ Vũ"
	chapters.clear()
	stories.clear()
	_load_content()
	_seed_defaults()
	_seed_comments()
	_save()
