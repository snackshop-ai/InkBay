class_name TranslationAnalyticsData
extends RefCounted

static func sample_translations(store: NetStore, author: String) -> Array:
	if not store.is_seeded_author(author):
		return []
	var stories: Array = store.stories_by_author(author)
	if stories.is_empty():
		return []
	var first: Dictionary = stories[0] if not stories.is_empty() else {}
	var second: Dictionary = stories[1] if stories.size() > 1 else first
	var third: Dictionary = stories[2] if stories.size() > 2 else first
	var now := int(Time.get_unix_time_from_system())
	return [
		{
			"id": "translation_demo_04", "story_id": str(second.get("id", "s2")),
			"story_title": str(second.get("title", "Thư gửi ngày chưa tới")), "pen_name": "Linh San",
			"target_language": "fr", "author_pct": 25, "translator_pct": 65, "platform_pct": 10,
			"published_chapters": 4, "first_pass_rate": 0.75, "status": "Đang duy trì",
			"created_at": now - 44 * 86400,
			"chapters": [
				_chapter("Chương 1 · Con hẻm đầy nắng", 98, 1176, 4.8, true, now - 3 * 86400),
				_chapter("Chương 2 · Lá thư chưa gửi", 71, 852, 4.6, true, now - 11 * 86400),
				_chapter("Chương 3 · Một buổi chiều khác", 46, 552, 4.5, false, now - 22 * 86400),
				_chapter("Chương 4 · Căn phòng nhìn ra hẻm", 0, 0, 0.0, false, now - 45 * 86400)
			]
		},
		{
			"id": "translation_demo_05", "story_id": str(third.get("id", "s3")),
			"story_title": str(third.get("title", "Học Viện Bóng Đêm")), "pen_name": "Bảo Ninh",
			"target_language": "zh", "author_pct": 40, "translator_pct": 50, "platform_pct": 10,
			"published_chapters": 3, "first_pass_rate": 1.0, "status": "Đang duy trì",
			"created_at": now - 58 * 86400,
			"chapters": [
				_chapter("Chương 1 · Cánh cổng phía Bắc", 134, 1608, 4.9, true, now - 5 * 86400),
				_chapter("Chương 2 · Hành lang không đèn", 82, 984, 4.7, true, now - 28 * 86400),
				_chapter("Chương 3 · Tiếng chuông thứ mười", 35, 420, 4.6, true, now - 57 * 86400)
			]
		},
		{
			"id": "translation_demo_06", "story_id": str(first.get("id", "s1")),
			"story_title": str(first.get("title", "Người Giữ Đèn Biển")), "pen_name": "Mai Khuê",
			"target_language": "es", "author_pct": 32, "translator_pct": 58, "platform_pct": 10,
			"published_chapters": 3, "first_pass_rate": 0.67, "status": "Đang duy trì",
			"created_at": now - 37 * 86400,
			"chapters": [
				_chapter("Chương 1 · Ngọn đèn ngoài khơi", 86, 1032, 4.5, true, now - 6 * 86400),
				_chapter("Chương 2 · Dấu chân trên cầu cảng", 52, 624, 4.3, false, now - 19 * 86400),
				_chapter("Chương 3 · Tin nhắn lúc bình minh", 24, 288, 4.2, true, now - 39 * 86400)
			]
		}
	]


static func _chapter(title: String, unlocks: int, gross_leaf: float, score: float, first_pass: bool, published_at: int) -> Dictionary:
	return {
		"chapter": title,
		"unlocks": unlocks,
		"gross_leaf": gross_leaf,
		"median_score": score,
		"first_pass": first_pass,
		"published_at": published_at,
		"reviewed_at": published_at
	}
