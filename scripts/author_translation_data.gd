class_name AuthorTranslationData
extends RefCounted

const SAMPLE_ARCHIVE_SOURCE := "Mai dừng lại trước cánh cửa phòng lưu trữ. Tấm biển đồng ghi rằng căn phòng đã bị niêm phong từ mười năm trước, nhưng lớp bụi dưới chân cửa vừa bị xáo trộn. Cô nghe tiếng đồng hồ bên trong khẽ điểm một tiếng, rồi khoảng lặng kéo dài đến mức tưởng như cả tòa nhà đang nín thở. Khi đặt tay lên tay nắm, Mai nhận ra nó vẫn còn ấm."
const SAMPLE_TEA_SOURCE := "Bà ngoại đặt thêm một chén trà lên bàn, dù người khách chỉ gọi một chén. Ông nhìn làn khói mỏng bay lên, rồi khẽ gật đầu như vừa nhận ra điều gì đó. Ngoài hẻm, chiếc xe đạp cũ lăn qua nền gạch ướt. Phúc biết bà đang chờ ông khách nói trước, nhưng bà chưa bao giờ thúc ai phải kể câu chuyện của mình."
const SAMPLE_TRANSLATIONS := [
	"Mai stopped in front of the archive door. The brass plaque said the room had been sealed for ten years, but the dust beneath it had just been disturbed. She heard a clock strike softly inside, followed by a silence so long the whole building seemed to hold its breath. When she reached for the handle, Mai realized it was still warm.",
	"Mai paused at the archive-room door. A brass sign claimed it had been sealed a decade ago, yet someone had disturbed the dust along its threshold. A clock chimed once from within. The silence that followed made the entire building seem to stop breathing. As Mai touched the handle, she felt warmth still lingering there.",
	"祖母は、客が一杯しか頼んでいないのに、テーブルにもう一つ茶碗を置いた。男は立ちのぼる細い湯気を見つめ、何かに気づいたように小さくうなずいた。路地の外では、古い自転車が濡れたレンガ道を転がっていく。フックは、祖母が客のほうから話し始めるのを待っているとわかっていた。それでも祖母は、誰かに話を急かすことなど決してなかった。",
	"마이는 기록 보관실 문 앞에서 걸음을 멈췄다. 황동 명패에는 그 방이 십 년 전부터 봉인되어 있다고 적혀 있었지만, 문 아래 먼지는 누군가 막 흐트러뜨린 듯했다. 안쪽에서 시계가 조용히 한 번 울렸다. 뒤이어 긴 침묵이 흘러 건물 전체가 숨을 죽인 듯했다. 손잡이에 손을 얹은 순간, 마이는 아직 온기가 남아 있음을 깨달았다.",
	"할머니는 손님이 차 한 잔만 주문했는데도 탁자에 찻잔을 하나 더 놓았다. 남자는 가느다란 김을 바라보다가 무언가를 알아챈 듯 작게 고개를 끄덕였다. 골목 밖에서는 낡은 자전거가 젖은 벽돌길을 지나갔다. 푹은 할머니가 손님이 먼저 말하기를 기다린다는 걸 알고 있었다. 하지만 할머니는 누구에게도 이야기를 재촉하지 않았다."
]

static func seed(store: NetStore, author: String) -> Dictionary:
	# Dữ liệu tuyển dịch mẫu chỉ thuộc các tài khoản demo. Tác giả thật bắt đầu
	# với 0 tin tuyển, 0 ứng viên và 0 bản dịch.
	if not store.is_seeded_author(author):
		return {"jobs": [], "applications": [], "translations": [], "seeded": true}
	var owned: Array = store.stories_by_author(author)
	if owned.is_empty():
		return {"jobs": [], "applications": [], "translations": [], "seeded": true}
	var first: Dictionary = owned[0] if not owned.is_empty() else {}
	var second: Dictionary = owned[1] if owned.size() > 1 else first
	var first_id := str(first.get("id", "s1"))
	var second_id := str(second.get("id", first_id))
	var jobs := [
		{
			"id": "authorjob_%s_en" % first_id,
			"author": author,
			"story_id": first_id,
			"story_title": str(first.get("title", "Người Giữ Đèn Biển")),
			"genre": str(first.get("genre", "Trinh thám")),
			"chapter_count": store.chapters_of(first_id).size(),
			"chapter_start": 1,
			"chapter_end": 4,
			"source_language": "vi",
			"target_language": "en",
			"sample_source": excerpt_from_story(store, first_id),
			"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên", "Chuẩn thuật ngữ / xưng hô"],
			"author_pct": 60,
			"translator_pct": 30,
			"platform_pct": 10,
			"allow_negotiation": true,
			"unlock_price_leaf": 10,
			"weekly_pace": "Tối thiểu 2 chương/tuần",
			"deadline": "15/12/2026",
			"blind_review": true,
			"status": AuthorTranslationTypes.JOB_OPEN,
			"created_at": "21/11/2026",
			"applicant_count": 3
		},
		{
			"id": "authorjob_%s_ja" % second_id,
			"author": author,
			"story_id": second_id,
			"story_title": str(second.get("title", "Mùa Hạ Không Có Mưa")),
			"genre": str(second.get("genre", "Lãng mạn")),
			"chapter_count": store.chapters_of(second_id).size(),
			"chapter_start": 1,
			"chapter_end": 0,
			"source_language": "vi",
			"target_language": "ja",
			"sample_source": excerpt_from_story(store, second_id),
			"criteria": ["Văn phong tự nhiên", "Chuẩn thuật ngữ / xưng hô"],
			"author_pct": 55,
			"translator_pct": 35,
			"platform_pct": 10,
			"allow_negotiation": false,
			"unlock_price_leaf": 12,
			"weekly_pace": "Tối thiểu 1 chương/tuần",
			"deadline": "22/12/2026",
			"blind_review": true,
			"status": AuthorTranslationTypes.JOB_OPEN,
			"created_at": "19/11/2026",
			"applicant_count": 2
		},
		{
			"id": "authorjob_%s_ko" % first_id,
			"author": author,
			"story_id": first_id,
			"story_title": str(first.get("title", "Người Giữ Đèn Biển")),
			"genre": str(first.get("genre", "Trinh thám")),
			"chapter_count": store.chapters_of(first_id).size(),
			"chapter_start": 5,
			"chapter_end": 0,
			"source_language": "vi",
			"target_language": "ko",
			"sample_source": excerpt_from_story(store, first_id),
			"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên"],
			"author_pct": 60,
			"translator_pct": 30,
			"platform_pct": 10,
			"allow_negotiation": true,
			"unlock_price_leaf": 10,
			"weekly_pace": "Tối thiểu 3 chương/tuần",
			"deadline": "30/12/2026",
			"blind_review": true,
			"status": AuthorTranslationTypes.JOB_OPEN,
			"created_at": "17/11/2026",
			"applicant_count": 1
		}
	]
	var applications := [
		_application("app_demo_01", str(jobs[0].id), first_id, str(first.get("title", "")), author, "Mộc Lam", "vi", "en", AuthorTranslationTypes.APPLICATION_PENDING, 55, 4.0, 5.0, "Ưu tiên giữ nhịp câu ngắn và sắc thái căng thẳng. Tôi thống nhất cách dịch tên địa danh trong bảng thuật ngữ.", SAMPLE_ARCHIVE_SOURCE, SAMPLE_TRANSLATIONS[0]),
		_application("app_demo_02", str(jobs[0].id), first_id, str(first.get("title", "")), author, "Hà My", "vi", "en", AuthorTranslationTypes.APPLICATION_MORE, 60, 4.0, 3.0, "Tôi có thể bổ sung bảng xưng hô và hiệu chỉnh giọng kể theo góp ý của tác giả.", SAMPLE_ARCHIVE_SOURCE, SAMPLE_TRANSLATIONS[1]),
		_application("app_demo_03", str(jobs[1].id), second_id, str(second.get("title", "")), author, "Aki Sora", "vi", "ja", AuthorTranslationTypes.APPLICATION_APPROVED, 55, 5.0, 5.0, "Giữ cách xưng hô gần gũi, tránh giải thích thừa để bảo toàn khoảng lặng.", SAMPLE_TEA_SOURCE, SAMPLE_TRANSLATIONS[2]),
		_application("app_demo_04", str(jobs[2].id), first_id, str(first.get("title", "")), author, "Jin Park", "vi", "ko", AuthorTranslationTypes.APPLICATION_REJECTED, 60, 2.0, 3.0, "Bản dịch chưa theo sát sắc thái nhân vật ở đoạn kết.", SAMPLE_ARCHIVE_SOURCE, SAMPLE_TRANSLATIONS[3]),
		_application("app_demo_05", str(jobs[2].id), first_id, str(first.get("title", "")), author, "An Nhiên", "vi", "ko", AuthorTranslationTypes.APPLICATION_PENDING, 58, 4.0, 4.0, "Đã chuẩn bị bảng thuật ngữ cho địa danh và vai vế nhân vật.", SAMPLE_TEA_SOURCE, SAMPLE_TRANSLATIONS[4])
	]
	var translations := [
		_translation("translation_demo_01", first_id, str(first.get("title", "")), "Mộc Lam", "en", 60, 30, 10, 4, 376, 4.7, 0.82, [
			{"chapter": "Chương 1 · Đèn không tắt", "unlocks": 182, "gross_leaf": 1820, "median_score": 4.8, "first_pass": true},
			{"chapter": "Chương 2 · Người đàn ông mang giày ướt", "unlocks": 116, "gross_leaf": 1160, "median_score": 4.6, "first_pass": true},
			{"chapter": "Chương 3 · Bản danh sách năm ấy", "unlocks": 78, "gross_leaf": 780, "median_score": 4.7, "first_pass": false},
			{"chapter": "Chương 4 · Mùi muối trên giấy", "unlocks": 0, "gross_leaf": 0, "median_score": 0.0, "first_pass": false}
		]),
		_translation("translation_demo_02", second_id, str(second.get("title", "")), "Aki Sora", "ja", 55, 35, 10, 6, 541, 4.9, 0.93, [
			{"chapter": "Chương 1 · Mùa hạ", "unlocks": 260, "gross_leaf": 3120, "median_score": 4.9, "first_pass": true},
			{"chapter": "Chương 2 · Lá thư", "unlocks": 190, "gross_leaf": 2280, "median_score": 4.8, "first_pass": true},
			{"chapter": "Chương 3 · Ghế số bảy", "unlocks": 91, "gross_leaf": 1092, "median_score": 4.7, "first_pass": true},
			{"chapter": "Chương 4 · Cuộc gọi lúc nửa đêm", "unlocks": 0, "gross_leaf": 0, "median_score": 4.8, "first_pass": true},
			{"chapter": "Chương 5 · Cơn mưa đầu mùa", "unlocks": 0, "gross_leaf": 0, "median_score": 4.7, "first_pass": true},
			{"chapter": "Chương 6 · Một lời hẹn", "unlocks": 0, "gross_leaf": 0, "median_score": 4.9, "first_pass": true}
		]),
		_translation("translation_demo_03", first_id, str(first.get("title", "")), "Jin Park", "ko", 60, 30, 10, 2, 142, 4.1, 0.58, [
			{"chapter": "Chương 1 · Đèn không tắt", "unlocks": 142, "gross_leaf": 1420, "median_score": 4.1, "first_pass": false},
			{"chapter": "Chương 2 · Người đàn ông mang giày ướt", "unlocks": 0, "gross_leaf": 0, "median_score": 0.0, "first_pass": false}
		])
	]
	return {"jobs": jobs, "applications": applications, "translations": translations, "seeded": true}

static func _application(id: String, job_id: String, story_id: String, story_title: String, author: String, pen_name: String, source_language: String, target_language: String, status: String, translator_pct: int, natural_score: float, voice_score: float, notes: String, source_text: String, translation: String) -> Dictionary:
	return {
		"id": id, "job_id": job_id, "story_id": story_id, "story_title": story_title,
		"author": author, "pen_name": pen_name, "source_language": source_language, "target_language": target_language,
		"status": status, "sample_source": source_text, "sample_translation": translation,
		"glossary_notes": notes, "word_count": count_words(translation),
		"proposed_author_pct": 90 - translator_pct, "proposed_translator_pct": translator_pct, "platform_pct": 10,
		"review_scores": {"natural": natural_score, "voice": voice_score}, "review_note": "",
		"submitted_at": "Hôm nay", "source": "demo"
	}

static func demo_source_for(application_id: String) -> String:
	if application_id in ["app_demo_01", "app_demo_02", "app_demo_04"]:
		return SAMPLE_ARCHIVE_SOURCE
	if application_id in ["app_demo_03", "app_demo_05"]:
		return SAMPLE_TEA_SOURCE
	return ""

static func demo_translation_for(application_id: String) -> String:
	var index := -1
	match application_id:
		"app_demo_01": index = 0
		"app_demo_02": index = 1
		"app_demo_03": index = 2
		"app_demo_04": index = 3
		"app_demo_05": index = 4
	if index < 0:
		return ""
	return str(SAMPLE_TRANSLATIONS[index])

static func _translation(id: String, story_id: String, story_title: String, pen_name: String, language: String, author_pct: int, translator_pct: int, platform_pct: int, published_chapters: int, unlocks: int, pass_rate: float, first_pass_rate: float, chapters: Array) -> Dictionary:
	return {
		"id": id, "story_id": story_id, "story_title": story_title, "pen_name": pen_name,
		"target_language": language, "author_pct": author_pct, "translator_pct": translator_pct,
		"platform_pct": platform_pct, "published_chapters": published_chapters,
		"unlocks": unlocks, "pass_rate": pass_rate, "first_pass_rate": first_pass_rate,
		"chapters": chapters
	}

static func excerpt_from_story(store: NetStore, story_id: String) -> String:
	var gathered := ""
	var chapter_list: Array = store.chapters_of(story_id)
	for chapter in chapter_list:
		for paragraph in chapter.get("body", []):
			if not gathered.is_empty():
				gathered += "\n\n"
			gathered += str(paragraph)
			if count_words(gathered) >= 220:
				return trim_words(gathered, 300)
	return trim_words(gathered, 300)

static func count_words(text: String) -> int:
	var count := 0
	var normalized := text.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	for word in normalized.strip_edges().split(" ", false):
		if not word.strip_edges().is_empty():
			count += 1
	return count

static func trim_words(text: String, max_words: int) -> String:
	var words := text.strip_edges().split(" ", false)
	if words.size() <= max_words:
		return text
	return " ".join(words.slice(0, max_words))
