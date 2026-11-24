class_name NetStore
extends RefCounted

const SAVE_PATH := "user://netchu_save.json"
const CONTENT_PATH := "res://content/library.json"
const COMIC_PATH := "res://content/comics.json"
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")

const AUTHOR_ACCOUNT_IDS := {
	"Hạ Vũ": "author_havu",
	"Trần Mộc": "author_tranmoc",
	"Linh San": "author_linhsan",
	"Đỗ Nam": "author_donam",
	"Ngọc Hân": "reader_demo",
	"Bảo Trân": "reader_tier2",
	"Quốc Huy": "reader_tier3",
	"Minh Anh": "translator_minhanh"
}

## Danh tính hiển thị của từng tài khoản đang đăng nhập. Mọi dữ liệu Studio
# đọc theo tài khoản này, không dùng chung một tác giả mẫu.
const ACCOUNT_AUTHOR_NAMES := {
	"reader_demo": "Ngọc Hân",
	"reader_tier2": "Bảo Trân",
	"reader_tier3": "Quốc Huy",
	"author_havu": "Hạ Vũ",
	"translator_minhanh": "Minh Anh"
}

## Tài khoản mẫu đã có tác phẩm/dữ liệu cộng đồng sẵn để trình diễn.
const SEEDED_AUTHOR_NAMES := ["Hạ Vũ", "Trần Mộc", "Linh San", "Đỗ Nam"]

const WEEKLY_FOLLOWERS := {
	"Hạ Vũ": 128,
	"Trần Mộc": 86,
	"Linh San": 154,
	"Đỗ Nam": 41
}

const AUTHOR_PROFILES := {
	"Hạ Vũ": {"handle": "@havu", "followers": 12400, "verified": true, "color": "#3f5a52", "bio": "Trinh thám ở những nơi có muối trong gió."},
	"Trần Mộc": {"handle": "@tranmoc", "followers": 9800, "verified": true, "color": "#c58a6a", "bio": "Thanh xuân, thư chưa gửi, mùa hạ không mưa."},
	"Linh San": {"handle": "@linsan", "followers": 15600, "verified": true, "color": "#4d6a7a", "bio": "Bản đồ ký ức và học viện mở cổng lúc nửa đêm."},
	"Đỗ Nam": {"handle": "@donam", "followers": 7300, "verified": false, "color": "#8a7a4a", "bio": "Quán trà cuối hẻm, mở lúc bốn giờ sáng."}
}

const AUTHOR_BADGE_NAME := "Verified Author"
const TRANSLATOR_DEMO_PATH := "res://content/translator_demo.json"
const TRANSLATOR_REVIEW_TARGET := 10
const TRANSLATOR_REVIEW_MIN := 3
const TRANSLATOR_REVIEW_HOURS := 48
const TRANSLATOR_LOCK_DAYS := 14
const TRANSLATOR_ABANDON_DAYS := 21
const NATIVE_REVIEWER_ID := "native_current"
const REVIEWER_TRUST_MIN := 70
const REVIEWER_TARGET := 20
const REVIEWER_SLA_HOURS := 3
const NATIVE_ASSESSMENT_REVIEWERS := 5
const NATIVE_ASSESSMENT_APPROVALS := 3
const NATIVE_COUNTRIES := {
	"vi": [{"code": "VN", "name": "Việt Nam"}],
	"en": [{"code": "US", "name": "Hoa Kỳ"}, {"code": "GB", "name": "Vương quốc Anh"}, {"code": "CA", "name": "Canada"}, {"code": "AU", "name": "Úc"}],
	"ja": [{"code": "JP", "name": "Nhật Bản"}]
}
const REVIEWER_QUIZZES := {
	"vi": [
		{"prompt": "Trong câu: Cô khẽ thở dài, mắt vẫn hướng ra cửa. Sắc thái phù hợp nhất là gì?", "options": ["Cô đang chờ đợi hoặc còn lưu luyến.", "Cô nhìn thấy một món đồ ngoài cửa.", "Cô vừa chạy thật nhanh."], "answer": 0},
		{"prompt": "Trong gia đình, người chị lớn tuổi gọi em trai nhỏ tuổi bằng cách xưng hô nào tự nhiên?", "options": ["Tôi - ngài", "Chị - em", "Cô - bác"], "answer": 1},
		{"prompt": "Từ vương vấn trong cảnh chia tay gần nghĩa nhất với:", "options": ["Còn lưu luyến, chưa nỡ rời đi.", "Bực bội vì bị làm phiền.", "Vội vàng quên hết mọi chuyện."], "answer": 0}
	],
	"en": [
		{"prompt": "Chọn cách hiểu tự nhiên nhất: ‘A silence settled over the room.’", "options": ["Căn phòng bắt đầu trò chuyện.", "Căn phòng dần chìm vào im lặng.", "Căn phòng đặt xuống một sự im lặng."], "answer": 1},
		{"prompt": "Trong văn cảnh truyện, ‘Her voice faltered’ gần nghĩa nhất với:", "options": ["Giọng cô đi bộ ra ngoài.", "Cô ấy đổi sang một giọng khác.", "Giọng cô chững lại, hơi run."], "answer": 2},
		{"prompt": "‘He kept the memory at arm’s length’ diễn tả điều gì?", "options": ["Anh cầm ký ức bằng một cánh tay.", "Anh nhớ chính xác chiều dài cánh tay.", "Anh giữ ký ức cách xa về mặt cảm xúc."], "answer": 2}
	],
	"ja": [
		{"prompt": "「胸が詰まる」 khi đọc một cảnh xúc động thường diễn tả:", "options": ["胸の大きさを測る。", "胸がいっぱいになり、言葉が出ない。", "急いで走り出す。"], "answer": 1},
		{"prompt": "「彼女の声が震えた」 phù hợp nhất với sắc thái nào?", "options": ["声が遠くへ歩いた。", "彼女が大声で笑った。", "感情で声が揺れた。"], "answer": 2},
		{"prompt": "物語の「余韻」を大切にする訳文はどれですか。", "options": ["説明を何度も繰り返す表現。", "結末を先に明かす表現。", "読み終えた後に感情が残る表現。"], "answer": 2}
	]
}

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

var tokens := {"PI": 0.0}
var streak := 0
var last_read_day := ""
var xp_pending := 0.0
var xp_lifetime := 0.0
var xp_cycle_cap := 5000.0
var saved: Dictionary = {}
var offline: Dictionary = {}
var read_log: Dictionary = {}
var read_stats_data: Dictionary = {}
var earn_today: Dictionary = {}
var follows: Dictionary = {}
var reports: Array = []
var edits: Dictionary = {}
var extra_chapters: Array = []
var creator: Dictionary = {}
var creator_author := "Hạ Vũ"
var current_account_id := "reader_demo"
var platform_revenue_ink := 0.0
var translator_cert_state: Variant = null
var custom_stories: Array = []
var author_program: Dictionary = {}
var translator: Dictionary = {}
var translator_demo: Dictionary = {}
var current_role := "reader"
var comic_meta: Dictionary = {}


func _init() -> void:
	_load_content()
	_load_comics()
	_seed_defaults()
	_load_save()
	_ensure_native_reviewer_state()
	_ensure_native_validation_reviewers()
	_apply_edits()
	_apply_extra_chapters()
	_migrate_translator_marketplace()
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
	tokens = {"PI": 240.0}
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
	ledger = _sample_ledger()
	author_program = {"status": "inactive"}
	_seed_translator()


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
		"reviewer": {
			"id": NATIVE_REVIEWER_ID,
			"account_id": "current_account",
			"native_languages": [],
			"native_countries": {},
			"verified_languages": [],
			"native_assessments": {},
			"trust_score": 92,
			"trust_min": REVIEWER_TRUST_MIN,
			"careless_flags": 0,
			"late_reviews": 0,
			"is_active": true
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
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": false, "merged": false,
				"genre": "Trinh thám", "author_account_id": "author_havu",
				"requested_reviews": REVIEWER_TARGET, "invited_reviewer_ids": [NATIVE_REVIEWER_ID],
				"standby_reviewer_ids": [], "review_assignments": [{"reviewer_id": NATIVE_REVIEWER_ID, "status": "invited", "invited_at": now - 3600}],
				"accepted_review_count": 0, "invite_gate_closed": false, "pool_leaf": 100.0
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
				"glossary": glossary, "reviewed_by_me": false, "summary_ready": false, "merged": false,
				"genre": "Huyền bí", "author_account_id": "author_havu",
				"requested_reviews": REVIEWER_TARGET, "invited_reviewer_ids": [],
				"standby_reviewer_ids": [], "review_assignments": [],
				"accepted_review_count": 0, "invite_gate_closed": false, "pool_leaf": 100.0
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
		"hiring_applications": [],
		"native_validation_reviewers": [],
		"author_translations": [
			{"story_id": "s1", "story_title": "Người Giữ Đèn Biển", "code": "en", "name": "English", "translator": "Minh Anh", "status": "Đã xuất bản", "merged": true}
		],
		"earnings": {"total": 1840000, "available": 640000, "pending": 240000, "month": 380000},
		"ledger": [
			{"label": "Chia bản dịch EN · Bản Đồ Những Ngày Đã Mất", "amount": 42000, "at": "18/11 · 21:04"},
			{"label": "Tip riêng cho dịch giả · Học Viện Bóng Đêm", "amount": 35000, "at": "17/11 · 20:18"},
			{"label": "Doanh thu bản dịch JA · Học Viện Bóng Đêm", "amount": 68000, "at": "16/11 · 09:30"},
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
		{"label": "Chia doanh thu chương 4 · Người Giữ Đèn Biển", "amount": 9000, "unit": "INK", "at": "19/11 · 21:04"},
		{"label": "Mở khoá chương 4 · Người Giữ Đèn Biển", "amount": -10000, "unit": "INK", "at": "17/11 · 22:41"}
	]


func _load_comics() -> void:
	var text := FileAccess.get_file_as_string(COMIC_PATH)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	comic_meta = data.duplicate(true)
	for raw in data.get("comics", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var comic: Dictionary = raw
		var comic_id := str(comic.get("id", ""))
		if comic_id.is_empty():
			continue
		comic["format"] = "COMIC"
		comic["is_comic"] = true
		if story_by_id(comic_id).is_empty():
			stories.append(comic)
		for raw_chapter in comic.get("chapters", []):
			if typeof(raw_chapter) != TYPE_DICTIONARY:
				continue
			var chapter: Dictionary = raw_chapter
			var index := int(chapter.get("index", 1))
			var chapter_id := "%s-%d" % [comic_id, index]
			if not chapter_by_id(chapter_id).is_empty():
				continue
			var price := maxi(0, int(chapter.get("price", 0)))
			var images: Array = chapter.get("images", [])
			chapters.append({
				"id": chapter_id,
				"story_id": comic_id,
				"index": index,
				"title": str(chapter.get("title", "Chương %d" % index)),
				"price": price,
				"body": ["Trang %d · %s" % [index, str(chapter.get("title", "Chương"))]],
				"format": "COMIC",
				"images": images.duplicate(true)
			})


func register_comic(comic: Dictionary) -> bool:
	if comic.is_empty():
		return false
	var comic_id := str(comic.get("id", "")).strip_edges()
	if comic_id.is_empty():
		return false
	var row: Dictionary = comic.duplicate(true)
	row["format"] = "COMIC"
	row["is_comic"] = true
	if not row.has("tags"):
		row["tags"] = ["Truyện tranh", str(row.get("genre", "Đời thường"))]
	if not row.has("featured"):
		row["featured"] = false
	if not row.has("updated"):
		row["updated"] = "Hôm nay"
	if not row.has("glyph"):
		row["glyph"] = 34
	var replaced := false
	for i in range(stories.size()):
		if typeof(stories[i]) == TYPE_DICTIONARY and str((stories[i] as Dictionary).get("id", "")) == comic_id:
			stories[i] = row
			replaced = true
			break
	if not replaced:
		stories.push_front(row)
	for raw_chapter in row.get("chapters", []):
		if typeof(raw_chapter) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = raw_chapter
		var index := int(chapter.get("index", 1))
		var chapter_id := "%s-%d" % [comic_id, index]
		var price := maxi(0, int(chapter.get("price", 0)))
		var payload := {
			"id": chapter_id,
			"story_id": comic_id,
			"index": index,
			"title": str(chapter.get("title", "Chương %d" % index)),
			"price": price,
			"body": ["Trang %d · %s" % [index, str(chapter.get("title", "Chương"))]],
			"format": "COMIC",
			"images": (chapter.get("images", []) as Array).duplicate(true)
		}
		var existing := -1
		for j in range(chapters.size()):
			if typeof(chapters[j]) == TYPE_DICTIONARY and str((chapters[j] as Dictionary).get("id", "")) == chapter_id:
				existing = j
				break
		if existing >= 0:
			chapters[existing] = payload
		else:
			chapters.append(payload)
	if not comic_meta.has("comics"):
		comic_meta["comics"] = []
	var listed: Array = comic_meta.get("comics", [])
	var seen := false
	for item in listed:
		if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("id", "")) == comic_id:
			seen = true
			break
	if not seen:
		listed.append(row)
	return true

func comics() -> Array:
	var out: Array = []
	for story in stories:
		if typeof(story) == TYPE_DICTIONARY and str(story.get("format", "")) == "COMIC":
			out.append(story)
	return out


func comic_by_id(id: String) -> Dictionary:
	for story in stories:
		if str(story.get("format", "")) != "COMIC":
			continue
		if str(story.get("id", "")) == id:
			return story
	return {}


func comic_by_slug(slug: String) -> Dictionary:
	for story in stories:
		if str(story.get("format", "")) != "COMIC":
			continue
		if str(story.get("slug", "")) == slug:
			return story
	return {}


func is_comic(story: Dictionary) -> bool:
	return str(story.get("format", "")) == "COMIC"


func comic_chapter_images(story_id: String, chapter_index: int) -> Array:
	var chapter := get_chapter(story_id, chapter_index)
	return chapter.get("images", [])


func comic_upload_demo() -> Array:
	var rows: Array = comic_meta.get("upload_demo", [])
	return rows.duplicate(true)


func comic_image_spec() -> Dictionary:
	var spec: Variant = comic_meta.get("image_spec", {})
	if typeof(spec) != TYPE_DICTIONARY:
		return ComicTypes.SPEC.duplicate(true)
	var merged := ComicTypes.SPEC.duplicate(true)
	for key in (spec as Dictionary).keys():
		merged[key] = spec[key]
	return merged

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
	_credit_creator(story, price, 90.0)
	_save()
	return ""


func progress_of(story_id: String) -> Dictionary:
	return progress.get(story_id, {})


func set_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	var row := {
		"chapter": chapter_index,
		"ratio": clampf(ratio, 0.0, 1.0),
		"last_read_at": int(Time.get_unix_time_from_system())
	}
	var edition := str(progress.get(story_id, {}).get("edition", ""))
	if not edition.is_empty():
		row["edition"] = edition
	progress[story_id] = row


## Ghi ngôn ngữ đang đọc (bản gốc hoặc bản dịch) cùng vị trí mở gần nhất.
# Không phát sinh INK; chỉ phục vụ khối "Đọc tiếp" và nhãn ngôn ngữ ở Tủ sách.
func note_reading_edition(story_id: String, chapter_index: int, edition_code: String) -> void:
	if story_id.is_empty():
		return
	var current: Dictionary = progress.get(story_id, {})
	var same_chapter := int(current.get("chapter", 0)) == chapter_index
	var row := {
		"chapter": maxi(1, chapter_index),
		"ratio": clampf(float(current.get("ratio", 0.0)), 0.0, 1.0) if same_chapter else 0.0,
		"last_read_at": int(Time.get_unix_time_from_system())
	}
	var code := edition_code.strip_edges()
	if not code.is_empty():
		row["edition"] = code
	progress[story_id] = row
	_save()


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
		"tokens": {"PI": float(tokens.get("PI", 0.0))},
		"streak": streak,
		"last_read_day": last_read_day,
		"xp_pending": xp_pending,
		"xp_lifetime": xp_lifetime,
		"saved": saved.keys(),
		"offline": offline.keys(),
		"read_log": read_log.keys(),
		"read_stats": read_stats_data,
		"earn_today": earn_today,
		"follows": follows.keys(),
		"reports": reports,
		"edits": edits,
		"extra_chapters": extra_chapters,
		"creator": creator,
		"creator_author": creator_author,
		"platform_revenue_ink": platform_revenue_ink,
		"custom_stories": custom_stories,
		"author_program": author_program.duplicate(true),
		"translator": translator,
		"account_role": current_role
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
	tokens = {"PI": float(parsed.get("tokens", {}).get("PI", tokens.get("PI", 0.0)))}
	streak = int(parsed.get("streak", streak))
	last_read_day = str(parsed.get("last_read_day", last_read_day))
	xp_pending = float(parsed.get("xp_pending", xp_pending))
	xp_lifetime = float(parsed.get("xp_lifetime", xp_lifetime))
	for id in parsed.get("saved", []):
		saved[str(id)] = true
	for id in parsed.get("offline", []):
		offline[str(id)] = true
	for id in parsed.get("read_log", []):
		read_log[str(id)] = true
	var saved_read_stats: Variant = parsed.get("read_stats", {})
	if typeof(saved_read_stats) == TYPE_DICTIONARY:
		read_stats_data = (saved_read_stats as Dictionary).duplicate(true)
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
	platform_revenue_ink = float(parsed.get("platform_revenue_ink", platform_revenue_ink))
	var saved_program: Dictionary = parsed.get("author_program", {})
	author_program = saved_program.duplicate(true)
	author_program["status"] = str(author_program.get("status", "inactive"))
	author_program["badge"] = bool(author_program.get("badge", false))
	var saved_translator: Dictionary = parsed.get("translator", {})
	for key in saved_translator.keys():
		translator[str(key)] = saved_translator[key]
	current_role = str(parsed.get("account_role", current_role))
	if current_role != "reader" and current_role != "translator" and current_role != "author":
		current_role = "reader"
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
		for key in ["title", "synopsis", "status", "genre", "primary_genre", "tags", "secondary_genres", "source_language", "author_pen_name", "cover_url", "cover_preset_id", "default_chapter_price_leaf", "free_chapters_count", "open_for_translation", "translation_target_language", "author_pct", "translator_pct", "platform_pct", "rights_confirmed", "origin", "web2_source", "web2_code"]:
			if data.has(key):
				story[key] = data[key]
		if data.has("free_chapters_count"):
			story["free_count"] = int(data["free_chapters_count"])
		if data.has("price"):
			story["price"] = int(data["price"])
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
		profile = {"handle": "", "followers": 0, "verified": false, "color": "#4b4a63", "bio": "Tác giả trên InkBay."}
	profile["name"] = name
	if name == current_author_name():
		profile["verified"] = author_badge_active()
	profile["new_followers"] = int(WEEKLY_FOLLOWERS.get(name, 0))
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
	var result := {"new": false, "streak": streak}
	var id := str(chapter.get("id", ""))
	if id.is_empty():
		return result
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
	result["new"] = true
	_save()
	return result


func claim_reward() -> Dictionary:
	if xp_pending < 1.0:
		return {"ok": false, "message": "Chưa có XP để chốt kỳ này."}
	var claimed := xp_pending
	var bonus_xp := 250.0 if claimed >= xp_cycle_cap else 0.0
	xp_pending = 0.0
	xp_lifetime += claimed + bonus_xp
	ledger.push_front({
		"label": "Chốt chu kỳ đọc · %s XP%s" % [UiKit.group_int(int(round(claimed + bonus_xp))), " + thưởng chu kỳ" if bonus_xp > 0.0 else ""],
		"amount": 0,
		"unit": "XP",
		"at": _now()
	})
	_save()
	return {"ok": true, "xp": claimed + bonus_xp, "claimed": claimed}


func read_today() -> bool:
	return last_read_day == _today() and not last_read_day.is_empty()


func creator_stats(author: String) -> Dictionary:
	var stats: Dictionary = creator.get(author, {})
	if stats.is_empty():
		stats = {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"}
	return stats


func _credit_creator(story: Dictionary, gross: int, author_pct: float = 90.0) -> void:
	if story.is_empty() or gross <= 0:
		return
	var author := str(story.get("author", ""))
	var stats: Dictionary = creator.get(author, {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"})
	var share := int(round(float(gross) * author_pct / 100.0))
	stats["revenue"] = int(stats.get("revenue", 0)) + share
	stats["holding"] = int(stats.get("holding", 0)) + share
	stats["xp"] = int(stats.get("xp", 0)) + 12
	creator[author] = stats
	platform_revenue_ink = snappedf(platform_revenue_ink + float(gross) * 0.10, 0.01)


func credit_chapter_revenue(story: Dictionary, author_ink: float, translator_name: String, translator_ink: float, platform_ink: float) -> void:
	if story.is_empty():
		return
	var author := str(story.get("author", ""))
	if author_ink > 0.0 and not author.is_empty():
		var stats: Dictionary = creator.get(author, {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"})
		var gain := int(round(author_ink))
		stats["revenue"] = int(stats.get("revenue", 0)) + gain
		stats["holding"] = int(stats.get("holding", 0)) + gain
		stats["xp"] = int(stats.get("xp", 0)) + 12
		creator[author] = stats
	if translator_ink > 0.0 and not translator_name.is_empty():
		var earnings: Dictionary = translator.get("earnings", {"total": 0, "available": 0, "pending": 0, "month": 0})
		var gain := int(round(translator_ink))
		earnings["total"] = int(earnings.get("total", 0)) + gain
		earnings["available"] = int(earnings.get("available", 0)) + gain
		earnings["month"] = int(earnings.get("month", 0)) + gain
		translator["earnings"] = earnings
		var rows: Array = translator.get("ledger", [])
		rows.push_front({
			"label": "Chia doanh thu dịch · %s" % str(story.get("title", "Tác phẩm")),
			"amount": gain,
			"at": _date_label()
		})
		translator["ledger"] = rows
	platform_revenue_ink = snappedf(platform_revenue_ink + maxf(0.0, platform_ink), 0.01)
	_save()


func request_payout(author: String) -> String:
	var stats: Dictionary = creator.get(author, {})
	var holding := int(stats.get("holding", 0))
	if holding <= 0:
		return "Chưa có số dư khả dụng để rút."
	stats["holding"] = 0
	creator[author] = stats
	ledger.push_front({"label": "Rút INK về ví · %s" % author, "amount": 0, "unit": "INK", "payout": holding, "at": _now()})
	_save()
	return ""


## Danh tính của tài khoản đang đăng nhập. Mọi trang Studio đọc theo tên này.
func current_author_name() -> String:
	if ACCOUNT_AUTHOR_NAMES.has(current_account_id):
		return str(ACCOUNT_AUTHOR_NAMES[current_account_id])
	return creator_author



func set_account_identity(account_id: String) -> void:
	if account_id.strip_edges().is_empty():
		return
	current_account_id = account_id.strip_edges()
	if ACCOUNT_AUTHOR_NAMES.has(current_account_id):
		creator_author = str(ACCOUNT_AUTHOR_NAMES[current_account_id])
	_save()


func is_seeded_author(author_name: String) -> bool:
	return author_name in SEEDED_AUTHOR_NAMES


func _badge_table() -> Dictionary:
	var raw: Variant = author_program.get("accounts", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return raw


## Huy hiệu Tác giả lưu riêng cho từng tài khoản. Bản lưu cũ (một huy hiệu
# toàn cục) được quy về tài khoản Hạ Vũ để không cấp nhầm cho độc giả khác.
func account_badge_entry(account_id: String = "") -> Dictionary:
	var target := account_id if not account_id.is_empty() else current_account_id
	var table := _badge_table()
	if table.has(target) and typeof(table[target]) == TYPE_DICTIONARY:
		return (table[target] as Dictionary).duplicate(true)
	if target == "author_havu":
		return {
			"badge": bool(author_program.get("badge", false)),
			"status": str(author_program.get("status", "inactive"))
		}
	return {"badge": false, "status": "inactive"}


func _set_account_badge(account_id: String, badge: bool, status: String = "") -> void:
	var table := _badge_table()
	var entry: Dictionary = {}
	if table.has(account_id) and typeof(table[account_id]) == TYPE_DICTIONARY:
		entry = (table[account_id] as Dictionary).duplicate(true)
	entry["badge"] = badge
	entry["status"] = status if not status.is_empty() else ("active" if badge else "inactive")
	table[account_id] = entry
	author_program["accounts"] = table


func _account_has_published_story(account_id: String) -> bool:
	var name := str(ACCOUNT_AUTHOR_NAMES.get(account_id, ""))
	for story in stories:
		var status := str(story.get("status", ""))
		if status == "Bản nháp":
			continue
		if str(story.get("author_id", "")) == account_id:
			return true
		if not name.is_empty() and str(story.get("author", "")) == name:
			return true
	return false


func author_status() -> String:
	var entry := account_badge_entry()
	if str(entry.get("status", "")) == "revoked":
		return "revoked"
	return "active" if has_author_badge_flag() else "none"


func author_badge_active() -> bool:
	return has_author_badge_flag()


## Huy hiệu Tác giả chỉ có được bằng xuất bản tác phẩm + ký quỹ 1.000 INK.
# Tài khoản đang có tác phẩm đã phát hành luôn mang huy hiệu, kể cả khi bản lưu
# chưa kịp ghi cờ badge. Vai hiển thị (reader/translator) không cấp huy hiệu.
func has_author_badge_flag() -> bool:
	var entry := account_badge_entry()
	if bool(entry.get("badge", false)):
		return true
	return _account_has_published_story(current_account_id)


func has_translator_badge_flag() -> bool:
	if current_role == "translator":
		return true
	if has_translator_contract():
		return true
	return bool(translator.get("profile", {}).get("has_translator_badge", false))


## Mã tài khoản của một tác giả. Dữ liệu mẫu dùng tên hiển thị, nên quy đổi
# ổn định sang mã để luật chống tự dịch không phụ thuộc dấu tiếng Việt.
func author_account_id(author_name: String) -> String:
	var clean := author_name.strip_edges()
	if clean.is_empty():
		return ""
	if AUTHOR_ACCOUNT_IDS.has(clean):
		return str(AUTHOR_ACCOUNT_IDS[clean])
	return "author_%d" % absi(clean.hash())


func current_author_account_id() -> String:
	return current_account_id


func author_name_for_account(account_id: String) -> String:
	return str(ACCOUNT_AUTHOR_NAMES.get(account_id, ""))


## Danh tính dùng cho mọi kiểm tra "truyện của chính mình" ở Trung tâm Dịch giả.
func translator_viewer_identity() -> Dictionary:
	return {"author": current_author_name(), "author_id": current_author_account_id()}


func translator_is_own_story(post: Dictionary) -> bool:
	return MARKET.is_self_translation(post, translator_viewer_identity())


func has_active_translator_cert() -> bool:
	return not active_cert_pairs().is_empty()


## Tác giả vẫn vào được Trung tâm Dịch giả khi có chứng chỉ ACTIVE; huy hiệu
# Tác giả không còn khóa khu vực này, chỉ khóa kiểm duyệt/thẩm định chéo.
func translator_center_allowed() -> bool:
	return current_role == "translator" or has_active_translator_cert()


func review_center_allowed() -> bool:
	return current_role == "reader" and reviewer_conflict_reason().is_empty()


func story_origin(story: Dictionary) -> String:
	return AuthorPublishTypes.normalize_origin(story.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))


func story_is_web2_source(story: Dictionary) -> bool:
	return story_origin(story) == AuthorPublishTypes.WEB2_SOURCE


func story_source(story: Dictionary) -> Dictionary:
	var raw: Variant = story.get("web2_source", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return (raw as Dictionary).duplicate(true)


func account_role() -> String:
	return current_role


func role_name() -> String:
	match current_role:
		"author":
			return "Tác giả"
		"translator":
			return "Dịch giả"
		_:
			return "Độc giả"


func role_badge_label() -> String:
	match current_role:
		"author":
			return "TÁC GIẢ"
		"translator":
			return "DỊCH GIẢ"
		_:
			return "NGƯỜI ĐỌC"


func role_unlocks(role: String = "") -> Array:
	var key := role if not role.is_empty() else current_role
	match key:
		"author":
			return ["Creator Studio, đăng truyện & đặt giá", "Doanh thu 90% mỗi chương", "Huy hiệu Tác giả trên hồ sơ", "Dịch truyện của tác giả khác khi có Chứng chỉ Dịch giả ACTIVE"]
		"translator":
			return ["Nhận dự án dịch & nộp bản dịch", "Rút doanh thu bản dịch", "Huy hiệu Dịch giả trên hồ sơ", "Không bao giờ nhận dịch chính tác phẩm của mình"]
		_:
			return ["Đọc, lưu và bình luận truyện", "Mở Sáng tác để đăng tác phẩm đầu tiên", "Kiểm duyệt & xét cấp uy tín", "Thẩm định ngôn ngữ bản địa"]


func role_locks(role: String = "") -> Array:
	var key := role if not role.is_empty() else current_role
	match key:
		"author":
			return ["Tự dịch truyện của chính mình", "Kiểm duyệt & thẩm định chéo"]
		"translator":
			return ["Tự dịch truyện của chính mình", "Kiểm duyệt & thẩm định chéo"]
		_:
			return ["Trung tâm Dịch giả (cần chứng chỉ ACTIVE)"]


func role_allows(feature: String) -> bool:
	match feature:
		"moderate", "assess":
			# Rào chắn !hasAuthorBadge && !hasTranslatorBadge: huy hiệu đã kiếm
			# được vẫn khóa kiểm duyệt/thẩm định dù vai hiển thị là Độc giả.
			return reviewer_conflict_reason().is_empty()
		"translate":
			return current_role == "translator" or has_active_translator_cert() or has_translator_badge_flag()
		"create", "publish":
			# Sáng tác luôn mở cho mọi tài khoản: ai cũng có thể đăng tác phẩm
			# đầu tiên và ký quỹ 1.000 INK để nhận huy hiệu Tác giả.
			return true
		_:
			return true


func role_feature_line() -> String:
	match current_role:
		"translator":
			return "Huy hiệu Dịch giả: mở Trung tâm Dịch giả, nhận dự án và doanh thu khóa 90 ngày; khóa kiểm duyệt và thẩm định chéo."
		_:
			if has_author_badge_flag():
				return "Huy hiệu Tác giả: mở Sáng tác, đăng truyện và ký quỹ 1.000 INK trong 90 ngày; khóa kiểm duyệt/thẩm định chéo."
			return "Độc giả: mở Sáng tác bất cứ lúc nào để đăng tác phẩm đầu tiên; huy hiệu Tác giả bật sau khi xuất bản + ký quỹ 1.000 INK."


func set_account_role(role: String) -> Dictionary:
	if role == "author":
		return {
			"ok": false,
			"code": "badge_required",
			"role": current_role,
			"previous": current_role,
			"changed": false,
			"label": role_name(),
			"badge": role_badge_label(),
			"unlocks": role_unlocks(),
			"locks": role_locks(),
			"message": "Huy hiệu Tác giả chỉ kích hoạt khi xuất bản tác phẩm và ký quỹ 1.000 INK trong 90 ngày. Sáng tác vẫn mở cho mọi tài khoản."
		}
	var target := "translator" if role == "translator" else "reader"
	var previous := current_role
	current_role = target
	if target == "translator":
		var prof: Dictionary = translator.get("profile", {}).duplicate(true)
		if str(prof.get("tier", "none")) == "none":
			prof["tier"] = "verified"
			prof["badge"] = "verified"
			translator["profile"] = prof
	_save()
	return {
		"ok": true,
		"role": current_role,
		"previous": previous,
		"changed": previous != target,
		"label": role_name(),
		"badge": role_badge_label(),
		"unlocks": role_unlocks(),
		"locks": role_locks()
	}


func activate_story_author_badge() -> Dictionary:
	var already := bool(account_badge_entry().get("badge", false))
	_set_account_badge(current_account_id, true, "active")
	_save()
	return {"ok": true, "already_active": already, "status": author_status()}


## Bật/tắt huy hiệu Tác giả cho mô phỏng Trung tâm Dịch giả. Huy hiệu không
# cấp quyền kiểm duyệt; khi bật, tài khoản bị khóa kiểm duyệt/thẩm định chéo.
func set_demo_author_badge(enabled: bool) -> void:
	_set_account_badge(current_account_id, enabled, "active" if enabled else "inactive")
	_save()


func author_can_publish() -> bool:
	return true


func _ensure_native_reviewer_state() -> void:
	var reviewer: Dictionary = translator.get("reviewer", {})
	var changed := reviewer.is_empty()
	if reviewer.is_empty():
		reviewer = {"id": NATIVE_REVIEWER_ID, "account_id": "current_account", "native_languages": [], "native_countries": {}, "verified_languages": [], "native_assessments": {}, "trust_score": 92, "trust_min": REVIEWER_TRUST_MIN, "careless_flags": 0, "late_reviews": 0, "is_active": true}
	if not reviewer.has("native_countries"):
		reviewer["native_countries"] = {}
		changed = true
	if not reviewer.has("native_assessments"):
		reviewer["native_assessments"] = {}
		changed = true
	var native_countries: Dictionary = reviewer.get("native_countries", {})
	for code in reviewer.get("verified_languages", []):
		if not native_countries.has(str(code)):
			native_countries[str(code)] = _default_native_country(str(code))
	reviewer["native_countries"] = native_countries
	translator["reviewer"] = reviewer
	if changed:
		_save()
	var applications: Array = translator.get("applications", [])
	for application in applications:
		if str(application.get("status", "")) != "reviewing" or application.has("requested_reviews"):
			continue
		var invited: Array = []
		var assignments: Array = []
		if str(application.get("lang", "")) == "en" and not bool(application.get("is_mine", false)):
			invited.append(NATIVE_REVIEWER_ID)
			assignments.append({"reviewer_id": NATIVE_REVIEWER_ID, "status": "invited", "invited_at": int(Time.get_unix_time_from_system())})
		application["requested_reviews"] = REVIEWER_TARGET
		application["invite_cohort_size"] = invited.size()
		application["invited_reviewer_ids"] = invited
		application["standby_reviewer_ids"] = []
		application["review_assignments"] = assignments
		application["accepted_review_count"] = 0
		application["invite_gate_closed"] = false
		application["pool_leaf"] = 100.0
		application["genre"] = str(application.get("genre", "Văn học"))
		application["author_account_id"] = str(application.get("author_account_id", "legacy_author"))
		changed = true
	translator["applications"] = applications
	if changed:
		_save()


func _ensure_native_validation_reviewers() -> void:
	var peers: Array = translator.get("native_validation_reviewers", [])
	if not peers.is_empty():
		return
	for language in NATIVE_COUNTRIES.keys():
		for country in NATIVE_COUNTRIES[language]:
			for i in 12:
				peers.append({
					"id": "peer_%s_%s_%02d" % [str(language), str(country.code).to_lower(), i + 1],
					"language": str(language),
					"country": str(country.code),
					"trust_score": 78 + (i * 7) % 23,
					"verified": true,
					"active": i % 8 != 0
				})
	translator["native_validation_reviewers"] = peers
	_save()


func translator_profile() -> Dictionary:
	return translator.get("profile", {})


func translator_reset_demo() -> void:
	_seed_translator()
	_save()


func translator_tier() -> String:
	if current_role != "translator":
		return "none"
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


func translator_hiring_applications() -> Array:
	return translator.get("hiring_applications", [])


## Bổ sung tin tuyển mẫu của tác giả khác để Trung tâm Dịch giả luôn có đủ ba
# trường hợp: đơn của tác giả khác, đơn thuộc chính mình, và đơn sai ngôn ngữ.
func _ensure_translator_marketplace_demo() -> bool:
	var posts: Array = translator.get("hiring_posts", [])
	for post in posts:
		if str(post.get("id", "")) == "hp5":
			return false
	var story: Dictionary = story_by_id("s2")
	if story.is_empty():
		return false
	posts.push_back({
		"id": "hp5", "story_id": "s2", "story_title": str(story.get("title", "Mùa Hạ Không Có Mưa")),
		"author": str(story.get("author", "Trần Mộc")), "author_id": author_account_id(str(story.get("author", "Trần Mộc"))),
		"code": "en", "name": "English", "share": 20,
		"source_language": "vi", "target_language": "en",
		"sample_source": _translator_demo_excerpt("s2"),
		"pace": "2 chương/tuần",
		"note": "Giữ giọng thanh xuân, câu ngắn và khoảng lặng; đối chiếu bản gốc tiếng Việt trước khi nộp.",
		"status": "Đang mở", "applicants": 4, "created": "20/11",
		"author_pct": 70, "translator_pct": 20, "platform_pct": 10,
		"unlock_price_leaf": 10, "genre": str(story.get("genre", "Lãng mạn"))
	})
	translator["hiring_posts"] = posts
	return true


func _translator_demo_excerpt(story_id: String) -> String:
	var story: Dictionary = story_by_id(story_id)
	var text := ""
	for paragraph in story.get("body", []):
		if not text.is_empty():
			text += "\n\n"
		text += str(paragraph)
		if text.length() >= 800:
			break
	return text


func _normalize_hiring_post_identity(post: Dictionary) -> bool:
	var changed := false
	var name := str(post.get("author", "")).strip_edges()
	if name.is_empty():
		var story: Dictionary = story_by_id(str(post.get("story_id", "")))
		name = str(story.get("author", "")).strip_edges()
		if not name.is_empty():
			post["author"] = name
			changed = true
	var account_id := str(post.get("author_id", post.get("author_account_id", ""))).strip_edges()
	if account_id.is_empty():
		account_id = author_account_id(name)
		if not account_id.is_empty():
			post["author_id"] = account_id
			changed = true
	elif str(post.get("author_id", "")) != account_id:
		post["author_id"] = account_id
		changed = true
	return changed


func _migrate_translator_marketplace() -> void:
	var changed := _ensure_translator_marketplace_demo()
	if _seed_author_badge_from_stories():
		changed = true
	for post in translator.get("hiring_posts", []):
		if _normalize_hiring_post_identity(post):
			changed = true
	if changed:
		_save()


## Dữ liệu mẫu của Trung tâm Dịch giả: tài khoản đã sở hữu tác phẩm phải mang
# sẵn huy hiệu Tác giả ngay lần nạp đầu. Cờ đánh dấu giữ nguyên lựa chọn bật/
# tắt của người dùng ở các lần chạy sau (mô phỏng vẫn đổi được huy hiệu).
func _seed_author_badge_from_stories() -> bool:
	if bool(author_program.get("badge_seeded_from_stories", false)):
		return false
	author_program["badge_seeded_from_stories"] = true
	if stories_by_author("Hạ Vũ").is_empty():
		return true
	_set_account_badge("author_havu", true, "active")
	return true


## Chứng chỉ ACTIVE do tầng ứng dụng đồng bộ vào hồ sơ tài khoản. Bản lưu
# giữ lại để tầng lưu trữ kiểm tra độc lập với giao diện.
func sync_active_cert_pairs(pairs: Array) -> void:
	var clean: Array = []
	for pair in pairs:
		var key := MARKET.pair_key_from_label(str(pair))
		if key.is_empty():
			continue
		clean.append(key)
	translator["active_cert_pairs"] = clean
	_save()


## Gắn trực tiếp kho chứng chỉ của phiên để tầng lưu trữ luôn đọc đúng
# danh sách ACTIVE hiện tại, không phụ thuộc bản sao đã lưu.
func bind_translator_cert(cert_state: Variant) -> void:
	translator_cert_state = cert_state
	if cert_state != null and cert_state.has_method("active_pairs"):
		sync_active_cert_pairs(cert_state.active_pairs())


func active_cert_pairs() -> Array:
	if translator_cert_state != null and translator_cert_state.has_method("active_pairs"):
		return translator_cert_state.active_pairs()
	var stored: Array = translator.get("active_cert_pairs", [])
	if not stored.is_empty():
		return stored.duplicate()
	return translator.get("profile", {}).get("active_cert_pairs", []).duplicate()


func has_translator_contract() -> bool:
	for contract in translator.get("translator_contracts", []):
		if str(contract.get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT":
			return true
	return bool(translator.get("profile", {}).get("has_translator_badge", false))


func translator_contracts() -> Array:
	return translator.get("translator_contracts", []).duplicate(true)


func reviewer_conflict_reason() -> String:
	if has_author_badge_flag():
		return "Huy hiệu Tác giả: tác giả không thể bỏ phiếu kiểm duyệt hoặc thẩm định ngôn ngữ để tránh xung đột lợi ích."
	if has_translator_badge_flag():
		return "Huy hiệu Dịch giả: dịch giả đang có hợp đồng không thể bỏ phiếu kiểm duyệt hoặc thẩm định ngôn ngữ của chính tác phẩm/bản dịch."
	return ""


func translator_submit_hiring_application(post_id: String, experience: String, pace: String, introduction: String, application_data: Dictionary = {}) -> Dictionary:
	var posts: Array = translator.get("hiring_posts", [])
	var post: Dictionary = {}
	for candidate in posts:
		if str(candidate.get("id", "")) == post_id:
			post = candidate
			break
	if not post.is_empty():
		_normalize_hiring_post_identity(post)
	if not post.is_empty() and translator_is_own_story(post):
		return {"ok": false, "code": "self_translation", "message": MARKET.SELF_TRANSLATION_MESSAGE}
	if post.is_empty() or str(post.get("status", "")) != "Đang mở":
		return {"ok": false, "message": "Tin tuyển dụng này không còn mở."}
	if not MARKET.job_matches_cert(post, active_cert_pairs()):
		return {
			"ok": false, "code": "cert_mismatch",
			"message": "Đơn %s không khớp chứng chỉ Dịch giả ACTIVE của tài khoản. Không thể nộp bài hoặc khóa cọc." % MARKET.job_pair_display(post)
		}
	for existing in translator_hiring_applications():
		if bool(existing.get("demo", false)):
			continue
		if str(existing.get("post_id", "")) == post_id and str(existing.get("status", "")) != "Đã rút đơn":
			return {"ok": false, "message": "Bạn đã gửi hồ sơ cho vị trí này rồi."}
	for step in range(3):
		var errors: Dictionary = TranslatorApplicationState.validate_step(application_data, step)
		if not errors.is_empty():
			return {"ok": false, "message": str(errors.values()[0])}
	if not TranslatorApplicationState.all_acknowledged(application_data):
		return {"ok": false, "message": "Hãy xác nhận đủ ba cam kết trước khi nộp hồ sơ."}
	var profile := translator_profile()
	var story := story_by_id(str(post.get("story_id", "")))
	var now := int(Time.get_unix_time_from_system())
	var applications: Array = translator.get("hiring_applications", [])
	var application := {
		"id": "hire_%d_%d" % [now, applications.size()],
		"applicant_account_id": str(current_account_id),
		"post_id": post_id,
		"story_id": str(post.get("story_id", "")),
		"story_title": str(post.get("story_title", "")),
		"author": str(post.get("author", story.get("author", "Tác giả InkBay"))),
		"author_id": str(post.get("author_id", author_account_id(str(post.get("author", story.get("author", "")))))),
		"lang": str(post.get("code", "")),
		"lang_name": str(post.get("name", "")),
		"source_language": MARKET.job_source(post),
		"target_language": MARKET.job_target(post),
		"pair_key": MARKET.job_pair_key(post),
		"cert_pair_snapshot": active_cert_pairs(),
		"cert_verified": true,
		"deposit_ink": MARKET.STAKE_INK,
		"deposit_refunded": false,
		"revenue_share": int(post.get("share", 0)),
		"experience": experience,
		"pace": pace,
		"introduction": introduction.strip_edges(),
		"pen_name": str(application_data.get("pen_name", "")).strip_edges(),
		"native_language": str(application_data.get("native_language", "")),
		"source_languages": application_data.get("source_languages", []).duplicate(),
		"genres": application_data.get("genres", []).duplicate(),
		"sample_translation": str(application_data.get("sample_translation", "")),
		"application_profile": application_data.duplicate(true),
		"tier": str(profile.get("tier", "contributor")),
		"reputation": int(profile.get("reputation", 0)),
		"completed": int(profile.get("completed", 0)),
		"languages": profile.get("languages", []),
		"status": "Chờ tác giả xem hồ sơ",
		"stake_locked": false,
		"submitted_at": now
	}
	applications.push_front(application)
	translator["hiring_applications"] = applications
	post["applicants"] = int(post.get("applicants", 0)) + 1
	translator["hiring_posts"] = posts
	_save()
	return {"ok": true, "application": application}


func translator_remove_unstaked_hiring_application(application_id: String) -> bool:
	var applications: Array = translator.get("hiring_applications", [])
	for index in range(applications.size()):
		var application: Dictionary = applications[index]
		if str(application.get("id", "")) != application_id or bool(application.get("stake_locked", false)):
			continue
		var post_id := str(application.get("post_id", ""))
		applications.remove_at(index)
		translator["hiring_applications"] = applications
		var posts: Array = translator.get("hiring_posts", [])
		for post in posts:
			if str(post.get("id", "")) == post_id:
				post["applicants"] = maxi(0, int(post.get("applicants", 0)) - 1)
				break
		translator["hiring_posts"] = posts
		_save()
		return true
	return false

func translator_mark_hiring_application_staked(application_id: String) -> bool:
	var applications: Array = translator.get("hiring_applications", [])
	for application in applications:
		if str(application.get("id", "")) != application_id:
			continue
		application["status"] = "Chờ tác giả xem hồ sơ"
		application["stake_locked"] = true
		translator["hiring_applications"] = applications
		_save()
		return true
	return false


func translator_cancel_hiring_application(application_id: String) -> bool:
	var applications: Array = translator.get("hiring_applications", [])
	for application in applications:
		if str(application.get("id", "")) != application_id or str(application.get("status", "")) == "Đã rút đơn":
			continue
		application["status"] = "Đã rút đơn"
		application["stake_locked"] = false
		translator["hiring_applications"] = applications
		_save()
		return true
	return false


func translator_projects() -> Array:
	return translator.get("projects", [])


func translator_project(project_id: String) -> Dictionary:
	for project in translator.get("projects", []):
		if str(project.get("id", "")) == project_id:
			return project
	return {}


func translator_native_countries(code: String) -> Array:
	return NATIVE_COUNTRIES.get(code, []).duplicate(true)


func _default_native_country(code: String) -> String:
	var countries: Array = NATIVE_COUNTRIES.get(code, [])
	return str(countries[0].get("code", "")) if not countries.is_empty() else ""


func translator_reviewer_status(code: String = "", country_code: String = "") -> Dictionary:
	var reviewer: Dictionary = translator.get("reviewer", {})
	var declared: Array = reviewer.get("native_languages", [])
	var verified: Array = reviewer.get("verified_languages", [])
	var trust := int(reviewer.get("trust_score", 0))
	var careless := int(reviewer.get("careless_flags", 0))
	var active := bool(reviewer.get("is_active", false))
	var countries: Dictionary = reviewer.get("native_countries", {})
	var assessments: Dictionary = reviewer.get("native_assessments", {})
	var selected_country := str(countries.get(code, _default_native_country(code)))
	var assessment: Dictionary = assessments.get(code, {})
	var language_ok := false
	if code.is_empty():
		for language in verified:
			if language in declared:
				language_ok = true
	else:
		language_ok = code in declared and code in verified and (country_code.is_empty() or selected_country == country_code)
	var eligible := language_ok and active and trust >= REVIEWER_TRUST_MIN and careless == 0
	return {
		"id": str(reviewer.get("id", NATIVE_REVIEWER_ID)),
		"trust_score": trust,
		"trust_min": REVIEWER_TRUST_MIN,
		"careless_flags": careless,
		"declared": declared.duplicate(),
		"verified": verified.duplicate(),
		"native_country": selected_country,
		"assessment": assessment,
		"eligible": eligible,
		"active": active
	}


func translator_declare_native_language(code: String, country_code: String = "") -> Dictionary:
	var countries: Array = translator_native_countries(code)
	if countries.is_empty():
		return {"ok": false, "message": "Bài xác thực bản ngữ cho ngôn ngữ này chưa được cấu hình."}
	var selected_country := country_code if not country_code.is_empty() else _default_native_country(code)
	var country_allowed := false
	for country in countries:
		if str(country.get("code", "")) == selected_country:
			country_allowed = true
	if not country_allowed:
		return {"ok": false, "message": "Hãy chọn đúng quốc gia gắn với ngôn ngữ bản ngữ."}
	var reviewer: Dictionary = translator.get("reviewer", {})
	var languages: Array = reviewer.get("native_languages", [])
	var verified: Array = reviewer.get("verified_languages", [])
	var native_countries: Dictionary = reviewer.get("native_countries", {})
	if code in verified:
		return {"ok": true, "message": "Ngôn ngữ này đã được xác thực vĩnh viễn.", "country": str(native_countries.get(code, selected_country))}
	if code in languages and str(native_countries.get(code, selected_country)) != selected_country:
		return {"ok": false, "message": "Quốc gia đã được ghi nhận cho hồ sơ này và không thể đổi trong khi xác thực."}
	if code not in languages:
		languages.append(code)
	reviewer["native_languages"] = languages
	native_countries[code] = selected_country
	reviewer["native_countries"] = native_countries
	translator["reviewer"] = reviewer
	_save()
	return {"ok": true, "message": "Đã ghi nhận ngôn ngữ và quốc gia bản ngữ. Hãy hoàn thành bài kiểm tra để gửi đánh giá chéo.", "country": selected_country}


func translator_reviewer_quiz(code: String) -> Array:
	return REVIEWER_QUIZZES.get(code, []).duplicate(true)


func translator_submit_reviewer_quiz(code: String, answers: Array, country_code: String = "") -> Dictionary:
	var reviewer: Dictionary = translator.get("reviewer", {})
	var countries: Dictionary = reviewer.get("native_countries", {})
	var assessments: Dictionary = reviewer.get("native_assessments", {})
	var verified: Array = reviewer.get("verified_languages", [])
	if code in verified:
		return {"ok": true, "permanent": true, "message": "Ngôn ngữ này đã được xác thực vĩnh viễn; bạn không cần làm lại."}
	if code not in reviewer.get("native_languages", []):
		return {"ok": false, "message": "Hãy khai báo ngôn ngữ và quốc gia bản ngữ trước."}
	var selected_country := str(countries.get(code, ""))
	if selected_country.is_empty() or (not country_code.is_empty() and selected_country != country_code):
		return {"ok": false, "message": "Quốc gia không khớp với hồ sơ ngôn ngữ đã khai báo."}
	if int(reviewer.get("trust_score", 0)) < REVIEWER_TRUST_MIN:
		return {"ok": false, "message": "Trust Score chưa đạt ngưỡng %d." % REVIEWER_TRUST_MIN}
	if int(reviewer.get("careless_flags", 0)) > 0:
		return {"ok": false, "message": "Tài khoản đang bị tạm dừng do lịch sử trễ hạn hoặc đánh giá thiếu trách nhiệm."}
	var existing: Dictionary = assessments.get(code, {})
	if str(existing.get("status", "")) == "pending":
		return {"ok": false, "message": "Bài xác thực đang chờ người bản ngữ cùng quốc gia đánh giá."}
	var questions: Array = REVIEWER_QUIZZES.get(code, [])
	if questions.is_empty() or answers.size() != questions.size():
		return {"ok": false, "message": "Cần trả lời đủ câu hỏi trong bài xác thực."}
	var candidates := _eligible_native_validation_reviewers(code, selected_country, str(reviewer.get("id", NATIVE_REVIEWER_ID)))
	if candidates.is_empty():
		return {"ok": false, "message": "Chưa có người xác thực cùng quốc gia trong hàng chờ."}
	var cohort_size := mini(NATIVE_ASSESSMENT_REVIEWERS, candidates.size())
	var assigned_ids: Array = []
	for i in cohort_size:
		assigned_ids.append(str(candidates[i].get("id", "")))
	var attempts: Array = existing.get("attempts", [])
	if not existing.is_empty():
		attempts.append({"status": str(existing.get("status", "")), "submitted_at": int(existing.get("submitted_at", 0)), "votes": existing.get("votes", [])})
	assessments[code] = {
		"language": code,
		"country": selected_country,
		"status": "pending",
		"answers": answers.duplicate(),
		"reviewer_ids": assigned_ids,
		"reviewer_count": cohort_size,
		"required_approvals": NATIVE_ASSESSMENT_APPROVALS,
		"votes": [],
		"attempts": attempts,
		"submitted_at": int(Time.get_unix_time_from_system())
	}
	reviewer["native_assessments"] = assessments
	translator["reviewer"] = reviewer
	_save()
	return {"ok": true, "pending": true, "assigned": cohort_size, "country": selected_country, "message": "Bài xác thực đã được phân ngẫu nhiên cho %d người bản ngữ cùng quốc gia." % cohort_size}


func _eligible_native_validation_reviewers(code: String, country_code: String, applicant_id: String) -> Array:
	var candidates: Array = []
	for peer in translator.get("native_validation_reviewers", []):
		if str(peer.get("id", "")) == applicant_id:
			continue
		if str(peer.get("language", "")) != code or str(peer.get("country", "")) != country_code:
			continue
		if not bool(peer.get("verified", false)) or not bool(peer.get("active", false)):
			continue
		if int(peer.get("trust_score", 0)) < REVIEWER_TRUST_MIN:
			continue
		candidates.append(peer)
	candidates.shuffle()
	return candidates


func translator_simulate_native_peer_review(code: String, country_code: String = "") -> Dictionary:
	var reviewer: Dictionary = translator.get("reviewer", {})
	var assessments: Dictionary = reviewer.get("native_assessments", {})
	var verified: Array = reviewer.get("verified_languages", [])
	var assessment: Dictionary = assessments.get(code, {})
	if assessment.is_empty() or str(assessment.get("status", "")) != "pending":
		return {"ok": false, "message": "Không có bài xác thực nào đang chờ đánh giá chéo."}
	if not country_code.is_empty() and str(assessment.get("country", "")) != country_code:
		return {"ok": false, "message": "Quốc gia không khớp với nhóm đánh giá được phân công."}
	var questions: Array = REVIEWER_QUIZZES.get(code, [])
	var answers: Array = assessment.get("answers", [])
	var correct := 0
	for i in mini(questions.size(), answers.size()):
		if int(answers[i]) == int(questions[i].get("answer", -1)):
			correct += 1
	var reviewer_ids: Array = assessment.get("reviewer_ids", [])
	var approvals := reviewer_ids.size() if correct == questions.size() else (2 if correct == questions.size() - 1 else 0)
	var votes: Array = []
	for i in reviewer_ids.size():
		votes.append({"reviewer_id": str(reviewer_ids[i]), "approved": i < approvals, "submitted_at": int(Time.get_unix_time_from_system())})
	var passed := approvals >= int(assessment.get("required_approvals", NATIVE_ASSESSMENT_APPROVALS))
	assessment["votes"] = votes
	assessment["approval_count"] = approvals
	assessment["status"] = "verified" if passed else "failed"
	assessment["permanent"] = passed
	assessment["resolved_at"] = int(Time.get_unix_time_from_system())
	if passed:
		if code not in verified:
			verified.append(code)
		reviewer["verified_languages"] = verified
	reviewer["native_assessments"] = assessments
	translator["reviewer"] = reviewer
	_save()
	return {"ok": true, "passed": passed, "votes": votes.size(), "approvals": approvals, "message": "Đánh giá chéo đạt: đã xác thực vĩnh viễn." if passed else "Đánh giá chéo chưa đạt. Bạn có thể ôn tập và gửi lại bài xác thực."}


func translator_can_review_lang(code: String) -> bool:
	return bool(translator_reviewer_status(code).get("eligible", false))


func translator_review_remaining() -> int:
	var profile := translator_profile()
	return maxi(0, int(profile.get("review_limit", 5)) - int(profile.get("reviews_today", 0)))


func translator_review_queue() -> Array:
	var out: Array = []
	var reviewer_id := str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID))
	for app in translator.get("applications", []):
		if str(app.get("status", "")) != "reviewing":
			continue
		if not translator_can_review_lang(str(app.get("lang", ""))):
			continue
		if str(app.get("author_account_id", "")) == "current_account":
			continue
		var assignment := _review_assignment(app, reviewer_id)
		if assignment.is_empty() or str(assignment.get("status", "")) not in ["invited", "accepted"]:
			continue
		out.append(app)
	return out


func translator_review_assignment(app_id: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty():
		return {}
	return _review_assignment(app, str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID)))


func translator_accept_review_invite(app_id: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty() or str(app.get("status", "")) != "reviewing":
		return {"ok": false, "message": "Lời mời không còn hiệu lực."}
	var language := str(app.get("lang", ""))
	if not translator_can_review_lang(language):
		return {"ok": false, "message": "Bạn chưa xác thực năng lực ngôn ngữ bản ngữ này."}
	var reviewer_id := str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID))
	var assignment := _review_assignment(app, reviewer_id)
	if assignment.is_empty() or str(assignment.get("status", "")) != "invited":
		return {"ok": false, "message": "Lời mời đã hết hạn hoặc đã được nhận."}
	if translator_review_remaining() <= 0:
		return {"ok": false, "message": "Đã dùng hết 5 suất đánh giá hôm nay."}
	if bool(app.get("invite_gate_closed", false)):
		return {"ok": false, "message": "Đã đủ suất đánh giá cho phiên này."}
	var now := int(Time.get_unix_time_from_system())
	if now >= int(app.get("expires_at", 0)):
		return {"ok": false, "message": "Phiên đánh giá đã hết hạn."}
	assignment["status"] = "accepted"
	assignment["accepted_at"] = now
	assignment["sla_deadline"] = now + REVIEWER_SLA_HOURS * 3600
	assignment["stake_leaf"] = 1.0
	var assignments: Array = app.get("review_assignments", [])
	app["review_assignments"] = assignments
	app["accepted_review_count"] = _accepted_review_count(app)
	if int(app.get("review_count", 0)) + int(app.get("accepted_review_count", 0)) >= int(app.get("requested_reviews", REVIEWER_TARGET)):
		app["invite_gate_closed"] = true
	translator["accepted_invites"] = int(translator.get("accepted_invites", 0)) + 1
	_save()
	return {"ok": true, "message": "Đã nhận suất. Hãy gửi đánh giá trong 3 giờ.", "application": app, "assignment": assignment}


func translator_decline_review_invite(app_id: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty():
		return {"ok": false, "message": "Lời mời không còn hiệu lực."}
	var assignment := _review_assignment(app, str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID)))
	if assignment.is_empty() or str(assignment.get("status", "")) != "invited":
		return {"ok": false, "message": "Lời mời đã được xử lý."}
	assignment["status"] = "declined"
	app["review_assignments"] = app.get("review_assignments", [])
	_reinvite_standby(app)
	_save()
	return {"ok": true}


func translator_cancel_accepted_review(app_id: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty() or str(app.get("status", "")) != "reviewing":
		return {"ok": false, "message": "Phiên đánh giá đã đóng."}
	var assignment := _review_assignment(app, str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID)))
	if assignment.is_empty() or str(assignment.get("status", "")) != "accepted":
		return {"ok": false, "message": "Không tìm thấy suất đang nhận."}
	assignment["status"] = "withdrawn"
	assignment["withdrawn_at"] = int(Time.get_unix_time_from_system())
	app["review_assignments"] = app.get("review_assignments", [])
	app["accepted_review_count"] = _accepted_review_count(app)
	app["invite_gate_closed"] = false
	_reinvite_standby(app)
	_save()
	return {"ok": true, "message": "Đã bỏ suất; lời mời được chuyển cho người bản ngữ kế tiếp."}


func _accepted_review_count(app: Dictionary) -> int:
	var count := 0
	for assignment in app.get("review_assignments", []):
		if str(assignment.get("status", "")) == "accepted":
			count += 1
	return count


func _review_assignment(app: Dictionary, reviewer_id: String) -> Dictionary:
	for assignment in app.get("review_assignments", []):
		if str(assignment.get("reviewer_id", "")) == reviewer_id:
			return assignment
	return {}


func translator_expire_review_assignments() -> Array:
	var now := int(Time.get_unix_time_from_system())
	var expired_for_current: Array = []
	var changed := false
	for app in translator.get("applications", []):
		if str(app.get("status", "")) != "reviewing":
			continue
		var assignments: Array = app.get("review_assignments", [])
		for assignment in assignments:
			var session_expired := now >= int(app.get("expires_at", 0))
			if str(assignment.get("status", "")) != "accepted" or (now < int(assignment.get("sla_deadline", 0)) and not session_expired):
				continue
			var reviewer_id := str(assignment.get("reviewer_id", ""))
			assignment["status"] = "expired"
			assignment["expired_at"] = now
			if reviewer_id == NATIVE_REVIEWER_ID:
				expired_for_current.append({"app_id": str(app.get("id", "")), "reviewer_id": reviewer_id})
				var reviewer: Dictionary = translator.get("reviewer", {})
				reviewer["careless_flags"] = int(reviewer.get("careless_flags", 0)) + 1
				reviewer["late_reviews"] = int(reviewer.get("late_reviews", 0)) + 1
				translator["reviewer"] = reviewer
			changed = true
		app["review_assignments"] = assignments
		app["accepted_review_count"] = _accepted_review_count(app)
		if now < int(app.get("expires_at", 0)) and int(app.get("review_count", 0)) + int(app.get("accepted_review_count", 0)) < int(app.get("requested_reviews", REVIEWER_TARGET)):
			_reinvite_standby(app)
	if changed:
		_save()
	return expired_for_current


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
		"genre": str(story.get("genre", "Trinh thám")),
		"author": str(story.get("author", "")),
		"author_account_id": "current_account",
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
	_assign_review_cohort(app, code)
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


func _assign_review_cohort(app: Dictionary, lang: String) -> void:
	var candidates := _eligible_mock_reviewers(lang, str(app.get("author_account_id", "")), app.get("fraud", {}))
	var cohort_size := mini(randi_range(30, 40), candidates.size())
	var tiers := {"70–79": [], "80–89": [], "90+": []}
	for candidate in candidates:
		var trust := int(candidate.get("trust_score", 0))
		var tier := "70–79" if trust < 80 else ("80–89" if trust < 90 else "90+")
		tiers[tier].append(candidate)
	for tier in tiers.values():
		tier.shuffle()
	var invited: Array = []
	while invited.size() < cohort_size:
		var added := false
		for tier_name in ["70–79", "80–89", "90+"]:
			if not tiers[tier_name].is_empty() and invited.size() < cohort_size:
				invited.append(tiers[tier_name].pop_front())
				added = true
		if not added:
			break
	var standby: Array = []
	for tier_name in ["70–79", "80–89", "90+"]:
		standby.append_array(tiers[tier_name])
	var now := int(Time.get_unix_time_from_system())
	var ids: Array = []
	var assignments: Array = []
	for candidate in invited:
		var reviewer_id := str(candidate.get("id", ""))
		ids.append(reviewer_id)
		assignments.append({"reviewer_id": reviewer_id, "status": "invited", "invited_at": now})
	var standby_ids: Array = []
	for candidate in standby:
		standby_ids.append(str(candidate.get("id", "")))
	app["requested_reviews"] = REVIEWER_TARGET
	app["invite_cohort_size"] = cohort_size
	app["invited_reviewer_ids"] = ids
	app["standby_reviewer_ids"] = standby_ids
	app["review_assignments"] = assignments
	app["accepted_review_count"] = 0
	app["invite_gate_closed"] = false
	app["pool_leaf"] = 100.0


func _eligible_mock_reviewers(lang: String, author_account_id: String, fraud_data: Variant) -> Array:
	var candidates: Array = []
	var excluded_accounts: Array = fraud_data.get("related_account_ids", []) if typeof(fraud_data) == TYPE_DICTIONARY else []
	var excluded_devices: Array = fraud_data.get("related_device_ids", []) if typeof(fraud_data) == TYPE_DICTIONARY else []
	var excluded_ips: Array = fraud_data.get("related_ip_groups", []) if typeof(fraud_data) == TYPE_DICTIONARY else []
	var excluded_wallets: Array = fraud_data.get("related_wallet_ids", []) if typeof(fraud_data) == TYPE_DICTIONARY else []
	for i in 64:
		var account_id := "native_%s_%02d" % [lang, i]
		var device_id := "device_%d" % (i % 48)
		var ip_group := "ip_%d" % (i % 32)
		var wallet_id := "wallet_%d" % i
		var trust := 68 + (i * 7) % 33
		var active := i % 9 != 0
		var careless := 1 if i % 31 == 0 else 0
		if account_id == author_account_id or account_id in excluded_accounts:
			continue
		if device_id in excluded_devices or ip_group in excluded_ips or wallet_id in excluded_wallets:
			continue
		if trust < REVIEWER_TRUST_MIN or not active or careless > 0:
			continue
		candidates.append({"id": account_id, "account_id": account_id, "device_id": device_id, "ip_group": ip_group, "wallet_id": wallet_id, "lang": lang, "trust_score": trust})
	var reviewer: Dictionary = translator.get("reviewer", {})
	if lang in reviewer.get("verified_languages", []) and lang in reviewer.get("native_languages", []):
		var current_account := str(reviewer.get("account_id", "current_account"))
		if current_account != author_account_id and current_account not in excluded_accounts:
			candidates.append({"id": str(reviewer.get("id", NATIVE_REVIEWER_ID)), "account_id": current_account, "device_id": "current_device", "ip_group": "current_ip", "wallet_id": "current_wallet", "lang": lang, "trust_score": int(reviewer.get("trust_score", 0))})
	return candidates


func _reinvite_standby(app: Dictionary) -> void:
	if bool(app.get("invite_gate_closed", false)):
		return
	if int(app.get("review_count", 0)) + _accepted_review_count(app) >= int(app.get("requested_reviews", REVIEWER_TARGET)):
		app["invite_gate_closed"] = true
		return
	var standby: Array = app.get("standby_reviewer_ids", [])
	if standby.is_empty():
		return
	var reviewer_id := str(standby.pop_front())
	var assignments: Array = app.get("review_assignments", [])
	assignments.append({"reviewer_id": reviewer_id, "status": "invited", "invited_at": int(Time.get_unix_time_from_system()), "reassigned": true})
	app["review_assignments"] = assignments
	app["standby_reviewer_ids"] = standby
	var invited: Array = app.get("invited_reviewer_ids", [])
	invited.append(reviewer_id)
	app["invited_reviewer_ids"] = invited


func translator_review_application(app_id: String, scores: Dictionary, comment: String) -> Dictionary:
	var app := translator_application(app_id)
	if app.is_empty():
		return {"ok": false, "message": "Không tìm thấy bản dịch thử."}
	if str(app.get("status", "")) != "reviewing":
		return {"ok": false, "message": "Phiên đánh giá này đã đóng."}
	var lang := str(app.get("lang", ""))
	if not translator_can_review_lang(lang):
		return {"ok": false, "message": "Tư cách Người dùng bản ngữ chưa hợp lệ cho ngôn ngữ này."}
	var reviewer_id := str(translator_reviewer_status().get("id", NATIVE_REVIEWER_ID))
	var assignment := _review_assignment(app, reviewer_id)
	if assignment.is_empty() or str(assignment.get("status", "")) != "accepted":
		return {"ok": false, "message": "Chỉ người đã nhận lời mời và đặt cọc mới được chấm phiên này."}
	if int(Time.get_unix_time_from_system()) >= int(assignment.get("sla_deadline", 0)):
		translator_expire_review_assignments()
		return {"ok": false, "message": "Đã hết SLA 3 giờ; suất đã được phân phối lại."}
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
		assignment["status"] = "submitted"
		assignment["submitted_at"] = int(Time.get_unix_time_from_system())
		profile["review_points"] = int(profile.get("review_points", 0)) + 2
		var comments: Array = app.get("comments", [])
		comments.append({"en": comment.strip_edges(), "vi": comment.strip_edges(), "stars": int(round(mine))})
		app["comments"] = comments
		var now := int(Time.get_unix_time_from_system())
		if new_count >= int(app.get("requested_reviews", REVIEWER_TARGET)) or (new_count >= TRANSLATOR_REVIEW_MIN and now >= int(app.get("expires_at", 0))):
			app["status"] = "ready"
			app["summary_ready"] = true
			app["closed_at"] = now
			app["invite_gate_closed"] = true
	else:
		app["invalid_reviews"] = int(app.get("invalid_reviews", 0)) + 1
		assignment["status"] = "invalid"
		assignment["submitted_at"] = int(Time.get_unix_time_from_system())
		_reinvite_standby(app)
	app["review_assignments"] = app.get("review_assignments", [])
	app["accepted_review_count"] = _accepted_review_count(app)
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


func translator_close_due_sessions() -> Array:
	var changed := false
	var closed_ids: Array = []
	var now := int(Time.get_unix_time_from_system())
	var applications: Array = translator.get("applications", [])
	for app in applications:
		if str(app.get("status", "")) != "reviewing":
			continue
		if now >= int(app.get("expires_at", 0)):
			var enough_reviews := int(app.get("review_count", 0)) >= TRANSLATOR_REVIEW_MIN
			app["status"] = "ready" if enough_reviews else "cancelled"
			app["summary_ready"] = enough_reviews
			app["closed_at"] = now
			app["invite_gate_closed"] = true
			closed_ids.append(str(app.get("id", "")))
			changed = true
	if changed:
		translator["applications"] = applications
		_save()
	return closed_ids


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


func update_story(story_id: String, data: Dictionary) -> void:
	var story := story_by_id(story_id)
	if story.is_empty():
		return
	for key in ["title", "synopsis", "status", "genre", "primary_genre", "tags", "secondary_genres", "source_language", "author_pen_name", "cover_url", "cover_preset_id", "default_chapter_price_leaf", "free_chapters_count", "open_for_translation", "translation_target_language", "author_pct", "translator_pct", "platform_pct", "rights_confirmed"]:
		if data.has(key):
			story[key] = data[key]
	if data.has("primary_genre"):
		story["genre"] = data["primary_genre"]
	if data.has("free_chapters_count"):
		story["free_count"] = int(data["free_chapters_count"])
	if data.has("price"):
		story["price"] = int(data["price"])
	if data.has("origin"):
		var next_origin := AuthorPublishTypes.normalize_origin(data["origin"])
		story["origin"] = next_origin
		if next_origin == AuthorPublishTypes.WEB2_SOURCE:
			if data.has("web2_source") and typeof(data["web2_source"]) == TYPE_DICTIONARY:
				story["web2_source"] = StoryOriginEngine.source_payload(data["web2_source"], str(data.get("web2_code", story.get("web2_code", ""))))
			story["web2_code"] = str(data.get("web2_code", story.get("web2_code", ""))).strip_edges().to_upper()
		else:
			story["web2_source"] = {}
			story["web2_code"] = ""
	edits[story_id] = {}
	for key in ["title", "synopsis", "status", "genre", "primary_genre", "tags", "secondary_genres", "source_language", "author_pen_name", "cover_url", "cover_preset_id", "default_chapter_price_leaf", "free_chapters_count", "open_for_translation", "translation_target_language", "author_pct", "translator_pct", "platform_pct", "rights_confirmed"]:
		if story.has(key):
			edits[story_id][key] = story[key]
	edits[story_id]["price"] = int(story.get("price", 0))
	for key in ["origin", "web2_source", "web2_code"]:
		if story.has(key):
			var value: Variant = story[key]
			edits[story_id][key] = value.duplicate(true) if typeof(value) == TYPE_DICTIONARY else value
	_sync_chapter_prices(story)
	_save()


## Xóa một tác phẩm của tác giả hiện tại cùng toàn bộ dữ liệu phụ thuộc.
# Không đụng tới ví hay ký quỹ: CreatorWorksState giữ bản ghi ký quỹ 90 ngày
# và hoàn cọc người tố cáo trước khi gọi hàm này.
func delete_author_story(story_id: String, author: String = "") -> Dictionary:
	var story := story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm."}
	if not author.is_empty() and str(story.get("author", "")) != author:
		return {"ok": false, "message": "Chỉ tác giả sở hữu mới được xóa tác phẩm này."}
	var removed_chapters := 0
	var chapter_ids := {}
	var kept_chapters: Array = []
	for chapter in chapters:
		if typeof(chapter) == TYPE_DICTIONARY and str((chapter as Dictionary).get("story_id", "")) == story_id:
			removed_chapters += 1
			chapter_ids[str((chapter as Dictionary).get("id", ""))] = true
		else:
			kept_chapters.append(chapter)
	chapters = kept_chapters
	var kept_stories: Array = []
	for item in stories:
		if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("id", "")) == story_id:
			continue
		kept_stories.append(item)
	stories = kept_stories
	var kept_custom: Array = []
	for item in custom_stories:
		if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("id", "")) == story_id:
			continue
		kept_custom.append(item)
	custom_stories = kept_custom
	for chapter_id in chapter_ids.keys():
		comments.erase(str(chapter_id))
		unlocks.erase(str(chapter_id))
		read_log.erase(str(chapter_id))
	progress.erase(story_id)
	saved.erase(story_id)
	read_stats_data.erase(story_id)
	edits.erase(story_id)
	var kept_extra: Array = []
	for item in extra_chapters:
		if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("story_id", "")) == story_id:
			continue
		kept_extra.append(item)
	extra_chapters = kept_extra
	_save()
	return {
		"ok": true,
		"story_id": story_id,
		"title": str(story.get("title", "Tác phẩm")),
		"chapters_removed": removed_chapters
	}


func add_story(author: String, title: String, synopsis: String, genre: String, price: int, first_chapter: String) -> Dictionary:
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


func create_author_story(author: String, payload: Dictionary, publish_now: bool) -> Dictionary:
	var title := str(payload.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return {}
	var number := stories.size() + 1
	var story_id := "c%d" % number
	while not story_by_id(story_id).is_empty():
		number += 1
		story_id = "c%d" % number
	var preset_id := str(payload.get("cover_preset_id", "harbor"))
	var preset := AuthorStoriesData.cover_preset(preset_id)
	var origin := AuthorPublishTypes.normalize_origin(payload.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
	var source_raw: Variant = payload.get("web2_source", {})
	var web2_source: Dictionary = {}
	if origin == AuthorPublishTypes.WEB2_SOURCE and typeof(source_raw) == TYPE_DICTIONARY:
		web2_source = StoryOriginEngine.source_payload(source_raw, str(payload.get("web2_code", "")))
	var story := {
		"id": story_id,
		"slug": "truyen-moi-%d" % number,
		"title": title,
		"author": author,
		"author_id": author_account_id(author),
		"author_account_id": author_account_id(author),
		"author_pen_name": str(payload.get("author_pen_name", author)),
		"source_language": str(payload.get("source_language", "vi")),
		"genre": str(payload.get("primary_genre", "Đời thường")),
		"primary_genre": str(payload.get("primary_genre", "Đời thường")),
		"secondary_genres": payload.get("secondary_genres", []).duplicate(),
		"tags": payload.get("tags", []).duplicate(),
		"status": "Đang ra" if publish_now else "Bản nháp",
		"featured": false,
		"format": str(payload.get("format", "NOVEL")),
		"is_comic": bool(payload.get("is_comic", false)),
		"synopsis": str(payload.get("synopsis", "")),
		"c1": str(preset.get("top", "#637d78")),
		"c2": str(preset.get("bottom", "#1a2b2a")),
		"glyph": str(preset.get("glyph", title.substr(0, 1).to_upper())),
		"cover_preset_id": preset_id,
		"cover_url": str(payload.get("cover_url", "")),
		"reads": 0,
		"rating": 0.0,
		"free_count": int(payload.get("free_chapters_count", 3)),
		"free_chapters_count": int(payload.get("free_chapters_count", 3)),
		"price": int(payload.get("price", 0)),
		"default_chapter_price_leaf": float(payload.get("default_chapter_price_leaf", 8.0)),
		"open_for_translation": bool(payload.get("open_for_translation", false)),
		"translation_target_language": str(payload.get("translation_target_language", "en")),
		"author_pct": float(payload.get("author_pct", 60.0)),
		"translator_pct": float(payload.get("translator_pct", 30.0)),
		"platform_pct": float(payload.get("platform_pct", 10.0)),
		"rights_confirmed": bool(payload.get("rights_confirmed", false)),
		"origin": origin,
		"web2_source": web2_source,
		"web2_code": str(payload.get("web2_code", "")).strip_edges().to_upper(),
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


func report(story_id: String, reason: String, details: Dictionary = {}) -> void:
	var item := {"story_id": story_id, "reason": reason, "at": _now(), "status": "Đang xem xét"}
	for key in details:
		item[key] = details[key]
	reports.push_front(item)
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
	tokens = {"PI": 240.0}
	streak = 0
	last_read_day = ""
	xp_pending = 0.0
	xp_lifetime = 0.0
	saved.clear()
	offline.clear()
	read_log.clear()
	read_stats_data.clear()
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
	_load_comics()
	_seed_defaults()
	_seed_comments()
	_save()


func save_read_stats() -> void:
	_save()
