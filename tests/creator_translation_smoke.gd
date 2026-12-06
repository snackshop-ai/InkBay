extends RefCounted

## Kiểm thử tab Dịch thuật trong Sáng tác (góc nhìn tác giả) của InkBay:
## - tác phẩm khóa định dạng, nguồn gốc, ngôn ngữ gốc, thể loại, số bản dịch;
## - bản dịch chính thức tối đa 1 dịch giả/ngôn ngữ, doanh thu khóa 90 ngày,
##   bản dịch bị tố cáo mở đúng luồng chấm dứt hợp đồng;
## - hàng chờ 30 ngày giữ nguyên kết quả đánh giá, cọc 200 INK chốt đúng 1 lần,
##   quá hạn thì xóa khỏi hàng chờ và hoàn đủ 200 INK;
## - hết hàng chờ thì bắt buộc đăng tin mới kèm bài test (NOVEL 200-500 từ,
##   COMIC đúng 10 ảnh đạt chuẩn kích thước);
## - kinh tế khép kín 100 INK = 1 Pi, không in thêm INK.
## Chỉ dùng NetStore/Ví trong bộ nhớ: không đọc ghi user:// và không phát sinh INK.

const ENGINE := preload("res://scripts/creator_translation_engine.gd")
const STATE := preload("res://scripts/author_translation_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const CREATOR_OVERVIEW_STATE := preload("res://scripts/creator_overview_state.gd")
const REPORT_CENTER := preload("res://scripts/report_center_state.gd")
const DATA := preload("res://scripts/author_translation_data.gd")
const COMIC_ENGINE := preload("res://scripts/comic_engine.gd")
const COMIC_TYPES := preload("res://scripts/comic_types.gd")
const EXPLORE_TYPES := preload("res://scripts/explore_types.gd")
const CT := preload("res://scripts/creator_translation_types.gd")
const LOGIC := preload("res://scripts/waitlist30_days_logic.gd")
const REC_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const ATTYPES := preload("res://scripts/author_translation_types.gd")
const RCT := preload("res://scripts/report_center_types.gd")
const RSE := preload("res://scripts/review_settlement_engine.gd")

const AUTHOR := "Hạ Vũ"
const STORY_ID := "s1"
const STORY_TITLE := "Người Giữ Đèn Biển"
const COMIC_ID := "c2"
const SECOND_STORY_ID := "s5"
const SECOND_STORY_TITLE := "Kẻ Săn Ký Ức"
const EMPTY_MESSAGE := "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."
const DEMO_WAITLIST_APPLICATION := "hire_demo_zh_01"
const DEMO_WAITLIST_POST := "hp2"
const EN_OFFICIAL_TRANSLATOR := "Mộc Lam"
const KO_OFFICIAL_TRANSLATOR := "Jin Park"
const EN_CONTRACT_ID := "contract_moclam_en"
const QUALITY_CASE_ID := "qcase_smoke_en"

const SAMPLE_ARCHIVE_SOURCE := "Mai dừng lại trước cánh cửa phòng lưu trữ. Tấm biển đồng ghi rằng căn phòng đã bị niêm phong từ mười năm trước, nhưng lớp bụi dưới chân cửa vừa bị xáo trộn. Cô nghe tiếng đồng hồ bên trong khẽ điểm một tiếng, rồi khoảng lặng kéo dài đến mức tưởng như cả tòa nhà đang nín thở. Khi đặt tay lên tay nắm, Mai nhận ra nó vẫn còn ấm."
const SAMPLE_TEA_SOURCE := "Bà ngoại đặt thêm một chén trà lên bàn, dù người khách chỉ gọi một chén. Ông nhìn làn khói mỏng bay lên, rồi khẽ gật đầu như vừa nhận ra điều gì đó. Ngoài hẻm, chiếc xe đạp cũ lăn qua nền gạch ướt. Phúc biết bà đang chờ ông khách nói trước, nhưng bà chưa bao giờ thúc ai phải kể câu chuyện của mình."
const SAMPLE_TRANSLATIONS := [
	"Mai stopped in front of the archive door. The brass plaque said the room had been sealed for ten years, but the dust beneath it had just been disturbed. She heard a clock strike softly inside, followed by a silence so long the whole building seemed to hold its breath. When she reached for the handle, Mai realized it was still warm.",
	"Mai paused at the archive-room door. A brass sign claimed it had been sealed a decade ago, yet someone had disturbed the dust along its threshold. A clock chimed once from within. The silence that followed made the entire building seem to stop breathing. As Mai touched the handle, she felt warmth still lingering there.",
	"祖母は、客が一杯しか頼んでいないのに、テーブルにもう一つ茶碗を置いた。男は立ちのぼる細い湯気を見つめ、何かに気づいたように小さくうなずいた。路地の外では、古い自転車が濡れたレンガ道を転がっていく。",
	"마이는 기록 보관실 문 앞에서 걸음을 멈췄다. 황동 명패에는 그 방이 십 년 전부터 봉인되어 있다고 적혀 있었지만, 문 아래 먼지는 누군가 막 흐트러뜨린 듯했다. 안쪽에서 시계가 조용히 한 번 울렸다.",
	"할머니는 손님이 차 한 잔만 주문했는데도 탁자에 찻잔을 하나 더 놓았다. 남자는 가느다란 김을 바라보다가 무언가를 알아챈 듯 작게 고개를 끄덕였다. 골목 밖에서는 낡은 자전거가 젖은 벽돌길을 지나갔다."
]


class InMemoryStore extends NetStore:
	func _init() -> void:
		super(false, "res://tests/data/seed_library.json", "res://tests/data/seed_comics.json")

	func _save() -> bool:
		return true

	func _load_save() -> void:
		pass


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class InMemoryComicState extends ComicState:
	func _load() -> void:
		pass


## Fixture hàng chờ từng nằm trong engine (đã dẹp khỏi production): một ứng viên
# tiếng Trung của "Người Giữ Đèn Biển" ở trạng thái chờ chốt, giữ nguyên báo cáo
# đánh giá đã quyết toán và cọc 200 INK.
func _seed_waitlist_demo(store: NetStore) -> void:
	var story: Dictionary = store.story_by_id("s1")
	if story.is_empty():
		return
	var state: Dictionary = RECRUITMENT.ensure(store, AUTHOR)
	var sessions: Dictionary = state.get("sessions", {})
	if sessions.has(DEMO_WAITLIST_APPLICATION):
		return
	var posts: Array = store.translator.get("hiring_posts", [])
	var post: Dictionary = {}
	for raw in posts:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == DEMO_WAITLIST_POST:
			post = raw
			break
	if post.is_empty():
		post = {
			"id": DEMO_WAITLIST_POST, "story_id": "s1", "story_title": STORY_TITLE,
			"code": "zh", "name": "中文", "share": 18, "pace": "1 chương/tuần",
			"note": "Ưu tiên người quen thuộc truyện trinh thám đô thị.",
			"status": "Đang mở", "applicants": 0, "created": "15/11",
		}
		posts.append(post)
		store.translator["hiring_posts"] = posts
	if str(post.get("author", "")).is_empty():
		post["author"] = AUTHOR
		post["author_id"] = str(store.author_account_id(AUTHOR))
	var stamp := int(Time.get_unix_time_from_system())
	var until := stamp + ENGINE.WAITLIST_DAYS * 86400
	var sample_source: String = DATA.excerpt_from_story(store, "s1")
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
		"settled_at": stamp - 5 * 86400,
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
			"author": AUTHOR, "lang": "zh", "lang_name": REC_TYPES.language_name("zh"),
			"target_language": "zh", "source_language": "vi",
			"pen_name": "Lâm Tuyết", "applicant_account_id": "translator_lamtuyet",
			"experience": "Trên 3 năm", "pace": "1 chương/tuần",
			"introduction": "Ứng viên tiếng Trung đã hoàn tất bài test và đang chờ tác giả chốt.",
			"sample_source": sample_source, "sample_translation": sample_translation,
			"application_profile": {"pen_name": "Lâm Tuyết", "sample_translation": sample_translation},
			"proposed_author_pct": 60, "proposed_translator_pct": 30, "platform_pct": 10,
			"status": ENGINE.STATUS_WAITLISTED, "stake_locked": true,
			"deposit_ink": ENGINE.CANDIDATE_STAKE_INK,
			"cert_verified": true, "demo": true,
			"submitted_at": stamp - 3 * 86400, "waitlist_started_at": stamp,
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
		"started_at": stamp - 33 * 86400, "expires_at": stamp - 30 * 86400,
		"status": ENGINE.STATUS_WAITLISTED, "base_pool_leaf": ENGINE.CANDIDATE_STAKE_INK,
		"waitlisted_at": stamp, "waitlist_until": until,
		"waitlist_deposit_ink": ENGINE.CANDIDATE_STAKE_INK,
		"waitlist_reason": "Chờ tác giả chốt trong hàng chờ 30 ngày.",
		"review_assignments": [], "invite_cohort_size": 5, "staked_reviewer_ids": [],
		"votes": [], "report": report.duplicate(true), "preserved_report": report.duplicate(true),
		"settled_at": int(report.get("settled_at", stamp)), "demo": true
	}
	state["sessions"] = sessions
	store.translator["recruitment_flow"] = state


## Hub tuyển dịch mẫu từng nằm trong AuthorTranslationData.seed (đã dẹp khỏi
# production): 3 tin đang mở, 5 ứng viên và 2 bản dịch chính thức cho s1 (en, ko).
func _seed_hub_demo(store: NetStore) -> void:
	var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
	if not hubs.has(AUTHOR):
		hubs[AUTHOR] = {
			"jobs": [
				{
					"id": "authorjob_s1_en", "author": AUTHOR, "story_id": STORY_ID, "story_title": STORY_TITLE,
					"genre": "Trinh thám", "chapter_count": store.chapters_of(STORY_ID).size(),
					"chapter_start": 1, "chapter_end": 4, "source_language": "vi", "target_language": "en",
					"sample_source": SAMPLE_ARCHIVE_SOURCE,
					"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên", "Chuẩn thuật ngữ / xưng hô"],
					"author_pct": 60, "translator_pct": 30, "platform_pct": 10, "allow_negotiation": true,
					"unlock_price_leaf": 10, "weekly_pace": "Tối thiểu 2 chương/tuần", "deadline": "15/12/2026",
					"blind_review": true, "status": ATTYPES.JOB_OPEN, "created_at": "21/11/2026", "applicant_count": 3
				},
				{
					"id": "authorjob_s5_ja", "author": AUTHOR, "story_id": SECOND_STORY_ID, "story_title": SECOND_STORY_TITLE,
					"genre": "Lãng mạn", "chapter_count": store.chapters_of(SECOND_STORY_ID).size(),
					"chapter_start": 1, "chapter_end": 0, "source_language": "vi", "target_language": "ja",
					"sample_source": SAMPLE_TEA_SOURCE,
					"criteria": ["Văn phong tự nhiên", "Chuẩn thuật ngữ / xưng hô"],
					"author_pct": 55, "translator_pct": 35, "platform_pct": 10, "allow_negotiation": false,
					"unlock_price_leaf": 12, "weekly_pace": "Tối thiểu 1 chương/tuần", "deadline": "22/12/2026",
					"blind_review": true, "status": ATTYPES.JOB_OPEN, "created_at": "19/11/2026", "applicant_count": 2
				},
				{
					"id": "authorjob_s1_ko", "author": AUTHOR, "story_id": STORY_ID, "story_title": STORY_TITLE,
					"genre": "Trinh thám", "chapter_count": store.chapters_of(STORY_ID).size(),
					"chapter_start": 5, "chapter_end": 0, "source_language": "vi", "target_language": "ko",
					"sample_source": SAMPLE_ARCHIVE_SOURCE,
					"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên"],
					"author_pct": 60, "translator_pct": 30, "platform_pct": 10, "allow_negotiation": true,
					"unlock_price_leaf": 10, "weekly_pace": "Tối thiểu 3 chương/tuần", "deadline": "30/12/2026",
					"blind_review": true, "status": ATTYPES.JOB_OPEN, "created_at": "17/11/2026", "applicant_count": 1
				}
			],
			"applications": [
				_demo_application("app_demo_01", "authorjob_s1_en", STORY_ID, STORY_TITLE, EN_OFFICIAL_TRANSLATOR, ATTYPES.APPLICATION_PENDING, 55, 4.0, 5.0, "Ưu tiên giữ nhịp câu ngắn và sắc thái căng thẳng.", SAMPLE_ARCHIVE_SOURCE, str(SAMPLE_TRANSLATIONS[0])),
				_demo_application("app_demo_02", "authorjob_s1_en", STORY_ID, STORY_TITLE, "Hà My", ATTYPES.APPLICATION_MORE, 60, 4.0, 3.0, "Có thể bổ sung bảng xưng hô theo góp ý của tác giả.", SAMPLE_ARCHIVE_SOURCE, str(SAMPLE_TRANSLATIONS[1])),
				_demo_application("app_demo_03", "authorjob_s5_ja", SECOND_STORY_ID, SECOND_STORY_TITLE, "Aki Sora", ATTYPES.APPLICATION_APPROVED, 55, 5.0, 5.0, "Giữ cách xưng hô gần gũi, bảo toàn khoảng lặng.", SAMPLE_TEA_SOURCE, str(SAMPLE_TRANSLATIONS[2])),
				_demo_application("app_demo_04", "authorjob_s1_ko", STORY_ID, STORY_TITLE, KO_OFFICIAL_TRANSLATOR, ATTYPES.APPLICATION_REJECTED, 60, 2.0, 3.0, "Bản dịch chưa theo sát sắc thái nhân vật ở đoạn kết.", SAMPLE_ARCHIVE_SOURCE, str(SAMPLE_TRANSLATIONS[3])),
				_demo_application("app_demo_05", "authorjob_s1_ko", STORY_ID, STORY_TITLE, "An Nhiên", ATTYPES.APPLICATION_PENDING, 58, 4.0, 4.0, "Đã chuẩn bị bảng thuật ngữ cho địa danh và vai vế.", SAMPLE_TEA_SOURCE, str(SAMPLE_TRANSLATIONS[4]))
			],
			"translations": [
				_demo_translation("translation_demo_01", STORY_ID, STORY_TITLE, EN_OFFICIAL_TRANSLATOR, "en", 60, 30, 10, 4, 376, 4.7, 0.82, [
					{"chapter": "Chương 1 · Đèn không tắt", "unlocks": 182, "gross_leaf": 1820, "median_score": 4.8, "first_pass": true},
					{"chapter": "Chương 2 · Người đàn ông mang giày ướt", "unlocks": 116, "gross_leaf": 1160, "median_score": 4.6, "first_pass": true},
					{"chapter": "Chương 3 · Bản danh sách năm ấy", "unlocks": 78, "gross_leaf": 780, "median_score": 4.7, "first_pass": false},
					{"chapter": "Chương 4 · Mùi muối trên giấy", "unlocks": 0, "gross_leaf": 0, "median_score": 0.0, "first_pass": false}
				]),
				_demo_translation("translation_demo_02", SECOND_STORY_ID, SECOND_STORY_TITLE, "Aki Sora", "ja", 55, 35, 10, 6, 541, 4.9, 0.93, [
					{"chapter": "Chương 1 · Mùa hạ", "unlocks": 260, "gross_leaf": 3120, "median_score": 4.9, "first_pass": true},
					{"chapter": "Chương 2 · Lá thư", "unlocks": 190, "gross_leaf": 2280, "median_score": 4.8, "first_pass": true}
				]),
				_demo_translation("translation_demo_03", STORY_ID, STORY_TITLE, KO_OFFICIAL_TRANSLATOR, "ko", 60, 30, 10, 2, 142, 4.1, 0.58, [
					{"chapter": "Chương 1 · Đèn không tắt", "unlocks": 142, "gross_leaf": 1420, "median_score": 4.1, "first_pass": false},
					{"chapter": "Chương 2 · Người đàn ông mang giày ướt", "unlocks": 0, "gross_leaf": 0, "median_score": 0.0, "first_pass": false}
				])
			],
			"seeded": true
		}
		store.translator["author_translation_hubs"] = hubs
	var contracts: Array = store.translator.get("translator_contracts", [])
	var has_contract := false
	for raw in contracts:
		if str((raw as Dictionary).get("id", "")) == EN_CONTRACT_ID:
			has_contract = true
	if not has_contract:
		contracts.push_front({
			"id": EN_CONTRACT_ID, "application_id": "app_demo_01",
			"story_id": STORY_ID, "story_title": STORY_TITLE, "author": AUTHOR,
			"author_user_id": str(store.author_account_id(AUTHOR)),
			"translator": EN_OFFICIAL_TRANSLATOR, "translator_user_id": "translator_moclam",
			"language": "en", "language_name": "Tiếng Anh", "status": "ACCEPTED_ACTIVE_CONTRACT",
			"deposit_ink": 100.0, "revenue_lock_days": 90,
			"chapter_refund_policy": REC_TYPES.CHAPTER_REFUND_NO, "chapter_refund_on_breach": false,
			"warning_count": 0, "quality_breach_status": "none"
		})
		store.translator["translator_contracts"] = contracts


func _demo_application(id: String, job_id: String, story_id: String, story_title: String, pen_name: String, status: String, translator_pct: int, natural_score: float, voice_score: float, notes: String, source_text: String, translation: String) -> Dictionary:
	return {
		"id": id, "job_id": job_id, "story_id": story_id, "story_title": story_title,
		"author": AUTHOR, "pen_name": pen_name, "source_language": "vi",
		"target_language": "en" if job_id.ends_with("_en") else ("ja" if job_id.ends_with("_ja") else "ko"),
		"status": status, "sample_source": source_text, "sample_translation": translation,
		"glossary_notes": notes, "word_count": DATA.count_words(translation),
		"proposed_author_pct": 90 - translator_pct, "proposed_translator_pct": translator_pct, "platform_pct": 10,
		"review_scores": {"natural": natural_score, "voice": voice_score}, "review_note": "",
		"submitted_at": "Hôm nay", "source": "demo"
	}


func _demo_translation(id: String, story_id: String, story_title: String, pen_name: String, language: String, author_pct: int, translator_pct: int, platform_pct: int, published_chapters: int, unlocks: int, pass_rate: float, first_pass_rate: float, chapters: Array) -> Dictionary:
	return {
		"id": id, "story_id": story_id, "story_title": story_title, "pen_name": pen_name,
		"target_language": language, "author_pct": author_pct, "translator_pct": translator_pct,
		"platform_pct": platform_pct, "published_chapters": published_chapters,
		"unlocks": unlocks, "pass_rate": pass_rate, "first_pass_rate": first_pass_rate,
		"chapters": chapters
	}


## Hai ứng viên EN cùng tác phẩm s1 (Lam Vũ pending 30 ngày, Trúc Anh điểm thấp)
# — fixture từng nằm trong RecruitmentFlowState._seed_marketplace_demo.
func _seed_marketplace_demo(store: NetStore) -> void:
	var state: Dictionary = RECRUITMENT.ensure(store, AUTHOR)
	if bool(state.get("marketplace_demo_seeded", false)):
		return
	var sessions: Dictionary = state.get("sessions", {})
	var post: Dictionary = {}
	for candidate in store.translator_hiring_posts():
		if str((candidate as Dictionary).get("id", "")) == "authorjob_s1_en":
			post = candidate
			break
	if post.is_empty():
		return
	var lam_vu_text := "Hà stepped off the bus at four in the morning. The town was still asleep; only the waves beat steadily against the stone jetty, as if someone were knocking, very patiently. Ten years on, the smell of dried fish and engine oil still refused to leave the harbour.\n\nShe walked up the familiar slope to the lighthouse. The lamp was still turning, slow and yellow, cutting a ring of light across the face of the sea and then giving the darkness back. Someone had replaced the bulb, but no one had mended the wooden chair where her father used to sit.\n\nOn the twelfth step there was an envelope. No stamp, no address, only her name written in blue ink, the strokes shaky as though the writer had been very tired."
	var truc_anh_text := "Hà got down from the car at 4 o'clock in the morning. The town is still sleeping, there is only the sound of the wave hitting the stone side like somebody knocks the door very patient. Ten years already, the smell of dry fish and machine oil still does not want to leave the wharf.\n\nShe walks on the familiar slope up the lighthouse. The light is still rotating, slow and yellow, it cuts a light circle through the sea surface then returns the dark.\n\nOn the twelve step there is an envelope. No stamp, no address, only her name written by blue ink."
	var seeds := [
		{
			"id": "hire_demo_en_01", "pen": "Lam Vũ", "tier": "senior", "reputation": 94, "completed": 17,
			"summary": [[5, 5], [5, 4], [4, 5], [4, 4], [5, 4]], "translation": lam_vu_text
		},
		{
			"id": "hire_demo_en_02", "pen": "Trúc Anh", "tier": "contributor", "reputation": 71, "completed": 4,
			"summary": [[3, 4], [4, 3], [3, 3], [4, 4]], "translation": truc_anh_text
		}
	]
	var now := int(Time.get_unix_time_from_system())
	var applications: Array = store.translator_hiring_applications()
	var added := 0
	for seed_entry in seeds:
		var seed: Dictionary = seed_entry
		var application_id := str(seed.get("id", ""))
		if not sessions.has(application_id):
			applications.push_front({
				"id": application_id, "post_id": str(post.get("id", "")),
				"story_id": str(post.get("story_id", "")), "story_title": str(post.get("story_title", "")),
				"author": AUTHOR, "lang": "en", "lang_name": "Tiếng Anh",
				"target_language": "en", "source_language": "vi",
				"translator_pct": float(post.get("translator_pct", post.get("share", 30.0))),
				"experience": "Trên 3 năm" if int(seed.get("completed", 0)) > 10 else "1–3 năm",
				"pace": "2 chương/tuần",
				"introduction": "Hồ sơ mô phỏng của ứng viên khác trong cùng ngôn ngữ, dùng để thử quy tắc một dịch giả mỗi ngôn ngữ.",
				"pen_name": str(seed.get("pen", "Ứng viên")), "native_language": "Tiếng Việt",
				"source_languages": ["Tiếng Anh"], "genres": ["Trinh thám / Kinh dị"],
				"sample_translation": str(seed.get("translation", "")),
				"application_profile": {"pen_name": str(seed.get("pen", "Ứng viên")), "sample_translation": str(seed.get("translation", ""))},
				"tier": str(seed.get("tier", "contributor")), "reputation": int(seed.get("reputation", 70)),
				"completed": int(seed.get("completed", 0)), "languages": ["Tiếng Việt", "Tiếng Anh"],
				"status": REC_TYPES.SESSION_WAITING_AUTHOR, "stake_locked": true,
				"deposit_ink": REC_TYPES.CANDIDATE_STAKE_INK,
				"submitted_at": now - 6 * REC_TYPES.SESSION_SECONDS, "waitlist_until": now + REC_TYPES.WAITLIST_SECONDS,
				"demo": true
			})
			added += 1
		if sessions.has(application_id):
			continue
		var reviewer_ids: Array = []
		var votes: Array = []
		var summary: Array = seed.get("summary", [])
		for index in range(summary.size()):
			var reviewer_id := "mkt_demo_native_%02d" % index
			reviewer_ids.append(reviewer_id)
			var vote := {
				"reviewer_id": reviewer_id,
				"fidelity": float(summary[index][0]), "naturalness": float(summary[index][1]),
				"comment": "Đối chiếu đoạn gốc và bản dịch: nhận xét ẩn danh được tổng hợp vào báo cáo cho tác giả.",
				"cooperated": true, "authenticated": true, "trust_score": 90, "careless_flags": 0,
				"submitted_at": now - 5 * REC_TYPES.SESSION_SECONDS
			}
			vote["decision"] = RSE.expected_decision(RSE.composite_score(vote))
			votes.append(vote)
		var report: Dictionary = RSE.settle(votes, reviewer_ids, REC_TYPES.CANDIDATE_STAKE_INK)
		sessions[application_id] = {
			"id": "recruit_mkt_%s" % application_id, "application_id": application_id,
			"job_id": str(post.get("id", "")), "target_language": "en",
			"language_name": REC_TYPES.language_name("en"), "genre": "Trinh thám",
			"sample_source": str(post.get("sample_source", "")),
			"sample_translation": str(seed.get("translation", "")),
			"started_at": now - 6 * REC_TYPES.SESSION_SECONDS, "expires_at": now - 3 * REC_TYPES.SESSION_SECONDS,
			"status": REC_TYPES.SESSION_WAITING_AUTHOR, "base_pool_leaf": REC_TYPES.CANDIDATE_STAKE_INK,
			"waitlisted_at": now, "waitlist_until": now + REC_TYPES.WAITLIST_SECONDS,
			"waitlist_deposit_ink": REC_TYPES.CANDIDATE_STAKE_INK,
			"review_assignments": [], "invite_cohort_size": reviewer_ids.size(),
			"staked_reviewer_ids": reviewer_ids, "votes": votes, "report": report,
			"settled_at": int(report.get("settled_at", now)), "demo": true
		}
	if added > 0:
		store.translator["hiring_applications"] = applications
		post["applicants"] = int(post.get("applicants", 0)) + added
	state["sessions"] = sessions
	state["marketplace_demo_seeded"] = true
	store.translator["recruitment_flow"] = state


## Vụ tố cáo chất lượng bản dịch EN của Mộc Lam đã được hội đồng chốt vi phạm
# và chuyển về tác giả (stage author_review) — nguồn sự thật của Trung tâm tố cáo.
func _author_quality_case(store: NetStore) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var reporters: Array = []
	for index in 5:
		reporters.append({
			"user_id": "reader_qc_%d" % (index + 1), "name": "Độc giả %d" % (index + 1),
			"valid": true, "deposit_ink": 20.0, "locked": true, "settled": true, "refunded": true,
			"at": now - 8 * 86400 + index * 3600
		})
	var votes: Array = []
	for index in 10:
		votes.append({
			"user_id": "mod_qc_%02d" % (index + 1), "name": "Kiểm duyệt viên %d" % (index + 1),
			"anon_code": "MOD-QC%02d" % (index + 1), "verdict": RCT.VERDICT_VIOLATION,
			"tier": 1 + index % 3, "stake_ink": 50.0, "settled": false, "correct": true,
			"at": now - 7 * 86400 + index * 600, "deadline": now - 6 * 86400
		})
	return {
		"id": QUALITY_CASE_ID, "target": RCT.TARGET_TRANSLATION, "origin": "translation",
		"story_id": STORY_ID, "story_title": STORY_TITLE, "work_format": "NOVEL",
		"author": AUTHOR, "author_user_id": str(store.author_account_id(AUTHOR)),
		"translator": EN_OFFICIAL_TRANSLATOR, "translator_user_id": "translator_moclam",
		"contract_id": EN_CONTRACT_ID, "application_id": "app_demo_01",
		"content_language": "en", "language": "en", "language_name": "Tiếng Anh",
		"chapter_index": 3,
		"note": "Chương 3 có nhiều đoạn sát khuôn dịch máy, lệch nghĩa và sai xưng hô so với bản gốc.",
		"reporters": reporters,
		"window_started_at": now - 9 * 86400, "window_deadline": now - 8 * 86400,
		"l1": {
			"opened_at": now - 8 * 86400, "deadline": now - 6 * 86400, "votes": votes,
			"result": RCT.VERDICT_VIOLATION, "consensus_permille": 900, "extension_count": 0
		},
		"stage": RCT.STAGE_AUTHOR_REVIEW, "status": RCT.STATUS_TRANSLATION_ROUTED,
		"quality_breach_status": "CONFIRMED",
		"author_routed_at": now - 3 * 86400,
		"author_review": {
			"routed_at": now - 3 * 86400,
			"reason": "Dịch giả không khiếu nại trong 72 giờ; vi phạm được xác nhận và chuyển tác giả.",
			"buttons": ["remind", "terminate"], "decision": ""
		},
		"author_buttons": ["remind", "terminate"], "author_decision": "",
		"quality_deposit_required_ink": 100.0, "quality_deposit_held_ink": 100.0,
		"quality_deposit_locked": true, "quality_deposit_external": true, "quality_deposit_settled": false,
		"deposit_split": {}, "chapter_refund_ink": 0.0, "reader_refunded": false,
		"appeal": {}, "timeline": []
	}


## Phần thân chương sau audit không còn body sinh sẵn; bài test 200–500 từ cần
# mẫu đủ dài nên ghép thêm phần bù từ excerpt hiện có.
func _sample_text(store: NetStore) -> String:
	var text := DATA.excerpt_from_story(store, STORY_ID)
	var missing := 240 - DATA.count_words(text)
	if missing > 0:
		text += " " + _words(missing)
	return text


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_money(out)
	var ctx := _build()
	_check_story_options(out, ctx)
	_check_official(out, ctx)
	_check_waitlist(out, ctx)
	_check_select(out, ctx)
	_check_quality_termination(out)
	_check_expiry_and_new_job(out)
	_check_comic(out)
	_check_ui_sync(out)
	_check_split_guard(out)
	_check_stats_localization(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _build() -> Dictionary:
	var store := InMemoryStore.new()
	var wallet := _wallet(store)
	var comic := _comic(store, wallet)
	_seed_hub_demo(store)
	var hub := STATE.ensure(store, AUTHOR)
	RECRUITMENT.ensure(store, AUTHOR)
	_seed_waitlist_demo(store)
	_seed_marketplace_demo(store)
	var center: Variant = REPORT_CENTER.new()
	center.new_for_test(store, wallet, "reader_demo")
	center.cases = [_author_quality_case(store)]
	hub = STATE.ensure(store, AUTHOR)
	return {"store": store, "wallet": wallet, "comic": comic, "hub": hub, "center": center}


func _wallet(store: NetStore) -> WalletState:
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 6000.0
	wallet.locked_leaf = 0.0
	wallet.reserve_leaf = 0.0
	wallet.translator_application_locked_leaf = 0.0
	wallet.translator_application_stakes = {}
	wallet.recruitment_pool_locked_leaf = 0.0
	wallet.recruitment_pool_stakes = {}
	wallet.story_escrow_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _comic(store: NetStore, wallet: WalletState) -> ComicState:
	var comic := InMemoryComicState.new()
	comic.persist_enabled = false
	comic.initialize(store, wallet, null)
	return comic


func _check_money(out: Dictionary) -> void:
	_check(out, "rate_100_ink_1_pi", is_equal_approx(ENGINE.pi_of(100.0), 1.0))
	_check(out, "rate_200_ink_2_pi", is_equal_approx(ENGINE.pi_of(200.0), 2.0))
	var note := ENGINE.economy_note()
	_check(out, "economy_note_rate", note.contains("100 INK = 1 Pi"))
	_check(out, "economy_note_no_mint", note.contains("không in INK"))
	var rows := ENGINE.wallet_rows({
		"available": 8600.0,
		"locked_total": 3200.0,
		"locked_breakdown": [
			{"key": "story", "ink": 1000.0},
			{"key": "translation", "ink": 1400.0},
			{"key": "translator", "ink": 200.0},
			{"key": "appeal", "ink": 600.0}
		]
	})
	_check(out, "wallet_available_pi", is_equal_approx(float(rows.get("available_pi", 0.0)), 86.0))
	_check(out, "wallet_locked_pi", is_equal_approx(float(rows.get("locked_pi", 0.0)), 32.0))
	_check(out, "wallet_locked_90_ink", is_equal_approx(float(rows.get("locked_90_ink", 0.0)), 2400.0))
	_check(out, "wallet_locked_90_pi", is_equal_approx(float(rows.get("locked_90_pi", 0.0)), 24.0))
	_check(out, "wallet_available_text", str(rows.get("available_text", "")).ends_with(" INK"))


func _check_story_options(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var options: Array = ENGINE.story_options(store, null, null, AUTHOR, hub, ctx["comic"])
	_check(out, "story_options_present", options.size() >= 3, "count=%d" % options.size())
	var s1 := ENGINE.story_option_by_id(options, STORY_ID)
	_check(out, "story_s1_found", not s1.is_empty())
	_check(out, "story_s1_media_novel", str(s1.get("media", "")) == ENGINE.MEDIA_NOVEL)
	_check(out, "story_s1_format_locked", str(s1.get("format_locked_text", "")).contains("định dạng đã khóa"))
	_check(out, "story_s1_origin_original", str(s1.get("origin_label", "")) == "Tự sáng tác")
	_check(out, "story_s1_original_language", str(s1.get("original_language_label", "")) == "Tiếng Việt")
	_check(out, "story_s1_standard_genre", EXPLORE_TYPES.GENRES.has(str(s1.get("genre", ""))), str(s1.get("genre", "")))
	_check(out, "story_s1_chapters", int(s1.get("chapters", 0)) > 0)
	var language_count := int(s1.get("translation_count", -1))
	_check(out, "story_s1_translation_count", language_count >= 2 and str(s1.get("translation_text", "")) == "%d bản dịch" % language_count, str(s1.get("translation_text", "")))
	var s5 := ENGINE.story_option_by_id(options, "s5")
	_check(out, "story_s5_origin_transparent", str(s5.get("origin_label", "")) in ["Tự sáng tác", "Nguồn Web2"], str(s5.get("origin_label", "")))
	var c2 := ENGINE.story_option_by_id(options, COMIC_ID)
	_check(out, "story_c2_media_comic", str(c2.get("media", "")) == ENGINE.MEDIA_COMIC)
	_check(out, "story_c2_format_locked", str(c2.get("format_locked_text", "")).contains("COMIC"))
	var chapters := ENGINE.chapter_options(store, STORY_ID)
	_check(out, "chapter_options_match", chapters.size() == int(s1.get("chapters", 0)))
	_check(out, "chapter_options_label", not chapters.is_empty() and str((chapters[0] as Dictionary).get("label", "")).begins_with("Chương 1"))


func _check_official(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = ctx["center"].translation_quality_rows(AUTHOR)
	var rows: Array = ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, cases, ctx["comic"])
	_check(out, "official_rows_present", rows.size() >= 2, "rows=%d" % rows.size())
	var seen := {}
	var unique := true
	var lock_ok := true
	var split_ok := true
	var progress_ok := true
	for raw in rows:
		var row: Dictionary = raw
		var language := str(row.get("language", ""))
		if seen.has(language):
			unique = false
		seen[language] = true
		if int(row.get("lock_days", 0)) != 90 or not str(row.get("lock_text", "")).contains("90 ngày"):
			lock_ok = false
		if not str(row.get("split_text", "")).contains("60 / 30 / 10%"):
			split_ok = false
		if not str(row.get("progress_text", "")).contains("chương") or float(row.get("progress_pct", -1.0)) < 0.0:
			progress_ok = false
	_check(out, "official_one_translator_per_language", unique)
	_check(out, "official_revenue_lock_90_days", lock_ok)
	_check(out, "official_split_60_30_10", split_ok)
	_check(out, "official_progress_text", progress_ok)
	var en := _official(rows, "en")
	_check(out, "official_en_found", not en.is_empty())
	_check(out, "official_en_translator", str(en.get("translator", "")) == "Mộc Lam", str(en.get("translator", "")))
	_check(out, "official_en_has_warning", bool(en.get("has_warning", false)))
	_check(out, "official_en_can_terminate", bool(en.get("can_terminate", false)))
	_check(out, "official_en_quality_meta", str(en.get("quality_meta", "")).contains("Chương 3"), str(en.get("quality_meta", "")))
	_check(out, "official_en_quality_note", str(en.get("quality_note", "")).contains("dịch máy"))
	_check(out, "official_en_locked_revenue", float(en.get("locked_ink", 0.0)) > 0.0)
	var ko := _official(rows, "ko")
	_check(out, "official_ko_clean", not ko.is_empty() and not bool(ko.get("has_warning", true)) and not bool(ko.get("can_terminate", true)))


func _check_waitlist(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = ctx["center"].translation_quality_rows(AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	_check(out, "waitlist_groups_present", not groups.is_empty())
	var seen := {}
	var unique := true
	for raw in groups:
		var code := str((raw as Dictionary).get("language", ""))
		if seen.has(code):
			unique = false
		seen[code] = true
	_check(out, "waitlist_one_group_per_language", unique)
	var zh := _group(groups, "zh")
	_check(out, "waitlist_zh_group", not zh.is_empty())
	_check(out, "waitlist_zh_count", int(zh.get("waitlist_count", 0)) == 1 and int(zh.get("selectable_count", 0)) == 1)
	_check(out, "waitlist_zh_not_empty", not bool(zh.get("is_empty", true)))
	var candidate := _candidate(zh, "Lâm Tuyết")
	_check(out, "waitlist_candidate_found", not candidate.is_empty())
	_check(out, "waitlist_candidate_selectable", bool(candidate.get("can_select", false)))
	_check(out, "waitlist_candidate_days", str(candidate.get("days_text", "")).contains("30"))
	_check(out, "waitlist_candidate_deposit", str(candidate.get("deposit_text", "")).contains("200 INK"))
	var evaluation: Dictionary = candidate.get("evaluation", {})
	_check(out, "waitlist_eval_has_scores", bool(evaluation.get("has_scores", false)))
	_check(out, "waitlist_eval_preserved", bool(evaluation.get("preserved", false)))
	_check(out, "waitlist_eval_median", is_equal_approx(float(evaluation.get("median", 0.0)), 4.4))
	_check(out, "waitlist_eval_fidelity", is_equal_approx(float(evaluation.get("fidelity", 0.0)), 4.6))
	_check(out, "waitlist_eval_naturalness", is_equal_approx(float(evaluation.get("naturalness", 0.0)), 4.4))
	_check(out, "waitlist_eval_voice", is_equal_approx(float(evaluation.get("voice", 0.0)), 4.2))
	_check(out, "waitlist_eval_no_machine", is_equal_approx(float(evaluation.get("no_machine", 0.0)), 4.8))
	_check(out, "waitlist_eval_reviewers", int(evaluation.get("review_count", 0)) == 5)
	_check(out, "waitlist_eval_comments", int(evaluation.get("comments", 0)) == 5)
	_check(out, "waitlist_eval_lines", (evaluation.get("lines", []) as Array).size() == 3)
	var en := _group(groups, "en")
	_check(out, "waitlist_en_has_official", bool(en.get("has_official", false)) and str(en.get("official_translator", "")) == "Mộc Lam")
	var en_blocked := true
	for raw in en.get("candidates", []):
		if bool((raw as Dictionary).get("can_select", false)):
			en_blocked = false
	_check(out, "waitlist_official_blocks_second_translator", en_blocked)
	var lam := _candidate(en, "Lam Vũ")
	_check(out, "waitlist_pending_has_countdown", not lam.is_empty() and str(lam.get("days_text", "")).contains("/30 ngày"), str(lam.get("days_text", "")))
	_check(out, "waitlist_counts_include_pending", int(en.get("waitlist_count", 0)) >= 1 and int(en.get("selectable_count", 0)) == 0,
		"queue=%d select=%d" % [int(en.get("waitlist_count", 0)), int(en.get("selectable_count", 0))])
	var zero_eval := ENGINE.evaluation_of({"report": {"median_score": 3.0, "n_reviews": 0, "decision": "Cần xử"}})
	_check(out, "evaluation_zero_reviews_no_scores", not bool(zero_eval.get("has_scores", true)))
	var no_valid_eval := ENGINE.evaluation_of({"report": {"median_score": 3.5, "n_reviews": 4, "k_valid": 0, "decision": "Cần sửa"}})
	_check(out, "evaluation_no_valid_votes_no_scores", not bool(no_valid_eval.get("has_scores", true)) and int(no_valid_eval.get("valid_reviews", -1)) == 0)
	var truc := _candidate(en, "Trúc Anh")
	if not truc.is_empty():
		var truc_eval: Dictionary = truc.get("evaluation", {})
		_check(out, "demo_scores_never_fake_zero", not bool(truc_eval.get("has_scores", false)) or (float(truc_eval.get("fidelity", 0.0)) > 0.0 and float(truc_eval.get("no_machine", 0.0)) > 0.0),
			"fidelity=%s no_machine=%s" % [truc_eval.get("fidelity", 0.0), truc_eval.get("no_machine", 0.0)])
	_check(out, "waitlist_test_rule_novel", str(ENGINE.test_rule_text(ENGINE.MEDIA_NOVEL)).contains("200–500"))


func _check_select(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = ctx["center"].translation_quality_rows(AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	var zh := _group(groups, "zh")
	var row := _candidate(zh, "Lâm Tuyết")
	var wallet_before := wallet.ink_on_hand()
	var pot_before := _review_pot(store)
	var result: Dictionary = ENGINE.select_candidate(store, AUTHOR, row, wallet, ctx["comic"])
	_check(out, "select_ok", bool(result.get("ok", false)), str(result.get("message", "")))
	_check(out, "select_from_waitlist", bool(result.get("from_waitlist", false)))
	_check(out, "select_deposit_200", is_equal_approx(float(result.get("deposit_ink", 0.0)), 200.0))
	_check(out, "select_wallet_untouched", is_equal_approx(wallet.ink_on_hand(), wallet_before))
	_check(out, "select_no_ink_printed", is_equal_approx(_review_pot(store), pot_before))
	var session: Dictionary = RECRUITMENT.session_for_application(store, DEMO_WAITLIST_APPLICATION)
	_check(out, "select_session_accepted", str(session.get("status", "")) == ENGINE.STATUS_ACCEPTED, str(session.get("status", "")))
	_check(out, "select_session_from_waitlist", bool(session.get("selected_from_waitlist", false)) and bool(session.get("deposit_committed", false)))
	var preserved: Dictionary = session.get("preserved_report", {})
	_check(out, "select_keeps_report", is_equal_approx(float(preserved.get("median_score", 0.0)), 4.4))
	_check(out, "select_contract_active", str((result.get("contract", {}) as Dictionary).get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT")
	var registered := false
	for raw in store.translator.get("author_translations", []):
		var translation: Dictionary = raw
		if str(translation.get("story_id", "")) == STORY_ID and str(translation.get("code", "")) == "zh":
			registered = true
	_check(out, "select_registers_translation", registered)
	var official_after: Array = ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, ctx["center"].author_translation_history(AUTHOR), ctx["comic"])
	_check(out, "select_keeps_other_official_en", str(_official(official_after, "en").get("translator", "")) == "Mộc Lam", str(_official(official_after, "en").get("translator", "")))
	_check(out, "select_keeps_other_official_ko", str(_official(official_after, "ko").get("translator", "")) == "Jin Park", str(_official(official_after, "ko").get("translator", "")))
	_check(out, "select_keeps_hub_jobs", (hub.get("jobs", []) as Array).size() >= 2, str((hub.get("jobs", []) as Array).size()))
	groups = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	zh = _group(groups, "zh")
	_check(out, "select_language_now_official", bool(zh.get("has_official", false)) and int(zh.get("selectable_count", 0)) == 0)
	var again: Dictionary = ENGINE.select_candidate(store, AUTHOR, row, wallet, ctx["comic"])
	_check(out, "select_second_translator_blocked", not bool(again.get("ok", true)) and str(again.get("code", "")) in ["language_taken", "not_ready"], str(again.get("code", "")))
	_check(out, "select_blocked_wallet_untouched", is_equal_approx(wallet.ink_on_hand(), wallet_before))


## Quyết định Chấm dứt hợp đồng lấy từ Trung tâm tố cáo (RecruitmentFlow.quality_cases
# đã bỏ): vụ việc phải do hội đồng kết luận vi phạm rồi mới về tác giả, có đủ 2 nút,
# chấm dứt (work_id, targetLanguage), mở lại suất dịch và không hoàn tiền mở chương.
func _check_quality_termination(out: Dictionary) -> void:
	var ctx := _build()
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var center: Variant = ctx["center"]
	var rows: Array = center.translation_quality_rows(AUTHOR)
	_check(out, "quality_case_present", rows.size() == 1, str(rows.size()))
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	var case_id := str(row.get("case_id", ""))
	_check(out, "quality_case_routed_to_author", not case_id.is_empty() and bool(row.get("can_decide", false)), str(row))
	var buttons: Array = row.get("author_buttons", [])
	_check(out, "quality_author_has_both_buttons", buttons.has("remind") and buttons.has("terminate"), str(buttons))
	var en := _official(ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, rows, ctx["comic"]), "en")
	_check(out, "quality_official_links_case", str((en.get("quality_case", {}) as Dictionary).get("id", "")) == case_id)
	var ink_before := wallet.ink_on_hand()
	center.set_current_user(store.author_account_id(AUTHOR))
	var decision: Dictionary = center.author_translation_decision(case_id, "terminate", "Dịch máy nhiều chương, chấm dứt hợp đồng.")
	_check(out, "quality_termination_ok", bool(decision.get("ok", false)), str(decision.get("message", "")))
	_check(out, "quality_termination_no_local_mint", is_equal_approx(wallet.ink_on_hand(), ink_before), "%s -> %s" % [ink_before, wallet.ink_on_hand()])
	var after := _official(ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, center.author_translation_history(AUTHOR), ctx["comic"]), "en")
	_check(out, "quality_row_terminated", bool(after.get("terminated", false)))
	_check(out, "quality_row_status_text", str(after.get("status", "")).contains("chấm dứt"), str(after.get("status", "")))
	_check(out, "quality_row_cannot_terminate_again", not bool(after.get("can_terminate", true)))
	var case_after: Dictionary = center.get_case(case_id)
	_check(out, "quality_case_status_terminated", str(case_after.get("status", "")) == "Tác giả đã chấm dứt hợp đồng", str(case_after.get("status", "")))
	var split: Dictionary = case_after.get("deposit_split", {})
	_check(out, "quality_split_20_80", is_equal_approx(float(split.get("reporter_pool_ink", 0.0)), 20.0) and is_equal_approx(float(split.get("moderator_pool_ink", 0.0)), 80.0), str(split))
	_check(out, "quality_split_reconciliation", str(split.get("reconciliation_id", "")).begins_with("TRCN-"), str(split.get("reconciliation_id", "")))
	var contract: Dictionary = {}
	for raw in store.translator.get("translator_contracts", []):
		if str((raw as Dictionary).get("id", "")) == str(case_after.get("contract_id", "")):
			contract = raw
	_check(out, "quality_contract_terminated", str(contract.get("status", "")) == "TERMINATED_QUALITY_BREACH", str(contract.get("status", "")))
	_check(out, "quality_no_chapter_refund", not bool(contract.get("chapter_refund_on_breach", true)) and is_equal_approx(float(case_after.get("chapter_refund_ink", -1.0)), 0.0), str(contract.get("chapter_refund_policy", "")))
	_check(out, "quality_history_kept", center.translation_quality_rows(AUTHOR).size() == 1 and str((center.translation_quality_rows(AUTHOR)[0] as Dictionary).get("status", "")) == "CONTRACT_TERMINATED")
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, center.author_translation_history(AUTHOR), ctx["comic"])
	var en_group := _group(groups, "en")
	_check(out, "quality_reopens_language", not bool(en_group.get("has_official", true)))
	_check(out, "quality_group_note_reopens", not str(en_group.get("note", "")).contains("đã có 1 dịch giả chính thức"), str(en_group.get("note", "")))
	var options: Array = ENGINE.story_options(store, null, null, AUTHOR, hub, ctx["comic"])
	var option := ENGINE.story_option_by_id(options, STORY_ID)
	_check(out, "quality_story_option_counts_one", int(option.get("translation_count", -1)) == 1, str(option.get("translation_text", "")))
	var en_listed := false
	for language in option.get("translation_languages", []):
		if str((language as Dictionary).get("code", "")) == "en":
			en_listed = true
	_check(out, "quality_hub_language_removed", not en_listed)


func _check_expiry_and_new_job(out: Dictionary) -> void:
	var ctx := _build()
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var application_id := DEMO_WAITLIST_APPLICATION
	var stake: Dictionary = wallet.stake_translator_application(application_id, STORY_TITLE)
	_check(out, "expiry_demo_stake_ok", bool(stake.get("ok", false)), str(stake.get("message", "")))
	_check(out, "expiry_demo_stake_200", is_equal_approx(wallet.locked_leaf, 200.0) and is_equal_approx(wallet.available_leaf, 5800.0))
	var hand_before := wallet.ink_on_hand()
	var result: Dictionary = ENGINE.run_waitlist_sweep(store, wallet, null)
	_check(out, "expiry_sweep_hit", int(result.get("count", 0)) >= 1)
	var demo_entry: Dictionary = _expired_novel(result.get("novel_expired", []), application_id)
	_check(out, "expiry_demo_refunded", not demo_entry.is_empty() and bool(demo_entry.get("refunded", false)))
	_check(out, "expiry_demo_refund_200", is_equal_approx(float(demo_entry.get("refund_ink", 0.0)), 200.0))
	_check(out, "expiry_wallet_refunded", is_equal_approx(wallet.available_leaf, 6000.0) and is_equal_approx(wallet.locked_leaf, 0.0))
	_check(out, "expiry_no_ink_printed", is_equal_approx(wallet.ink_on_hand(), hand_before))
	var cases: Array = ctx["center"].translation_quality_rows(AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	var zh := _group(groups, "zh")
	_check(out, "expiry_group_empty", bool(zh.get("is_empty", false)) and int(zh.get("selectable_count", 0)) == 0)
	_check(out, "expiry_requires_new_job", bool(zh.get("requires_new_job", false)))
	_check(out, "expiry_message", str(zh.get("message", "")) == EMPTY_MESSAGE, str(zh.get("message", "")))
	var expired_row := _candidate(zh, "Lâm Tuyết")
	_check(out, "expiry_row_status", str(expired_row.get("status", "")) == ENGINE.STATUS_EXPIRED)
	_check(out, "expiry_row_days_text_hidden", str(expired_row.get("days_text", "")).is_empty(), str(expired_row.get("days_text", "")))
	var expired_ui: Dictionary = LOGIC.candidate_row(expired_row, false, "vi")
	_check(out, "expiry_row_ui_days_text_hidden", str(expired_ui.get("days_text", "")).is_empty(), str(expired_ui.get("days_text", "")))
	_check(out, "expiry_row_not_selectable", not bool(expired_row.get("can_select", true)))
	_check(out, "expiry_group_note_refund", str(zh.get("note", "")).contains("hoàn đủ 200 INK"), str(zh.get("note", "")))
	var en_after := _group(groups, "en")
	var lam_after := _candidate(en_after, "Lam Vũ")
	_check(out, "expiry_expires_pending_author_candidates", str(lam_after.get("status", "")) == ENGINE.STATUS_EXPIRED, str(lam_after.get("status", "")))
	_check(out, "expiry_counts_pending_author_candidates", int(en_after.get("expired_count", 0)) >= 1, str(en_after.get("expired_count", 0)))
	var short_payload := _job_payload(_words(50), "zh")
	var short_result: Dictionary = STATE.create_job(store, AUTHOR, short_payload)
	_check(out, "new_job_rejects_short_test", not bool(short_result.get("ok", true)) and str(short_result.get("message", "")).contains("200"))
	var excerpt := _sample_text(store)
	var payload := _job_payload(excerpt, "zh")
	var wallet_before := wallet.ink_on_hand()
	var created: Dictionary = STATE.create_job(store, AUTHOR, payload)
	_check(out, "new_job_ok", bool(created.get("ok", false)), str(created.get("message", "")))
	var job: Dictionary = created.get("job", {})
	_check(out, "new_job_story", str(job.get("story_id", "")) == STORY_ID)
	_check(out, "new_job_languages", str(job.get("source_language", "")) == "vi" and str(job.get("target_language", "")) == "zh")
	_check(out, "new_job_test_in_range", int(ENGINE.novel_test_check(str(job.get("sample_source", ""))).get("words", 0)) >= 200)
	_check(out, "new_job_split", is_equal_approx(float(job.get("author_pct", 0.0)), 60.0) and is_equal_approx(float(job.get("translator_pct", 0.0)), 30.0) and is_equal_approx(float(job.get("platform_pct", 0.0)), 10.0))
	_check(out, "new_job_no_wallet_change", is_equal_approx(wallet.ink_on_hand(), wallet_before))
	groups = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	zh = _group(groups, "zh")
	_check(out, "new_job_makes_queue_recruiting", bool(zh.get("recruiting", false)) and not bool(zh.get("requires_new_job", true)), str(zh.get("note", "")))


func _check_comic(out: Dictionary) -> void:
	var store := InMemoryStore.new()
	var wallet := _wallet(store)
	var comic := _comic(store, wallet)
	var hub: Dictionary = STATE.ensure(store, AUTHOR)
	RECRUITMENT.ensure(store, AUTHOR)
	_check(out, "comic_test_rule_images", str(ENGINE.test_rule_text(ENGINE.MEDIA_COMIC)).contains("10 ảnh"))
	_check(out, "comic_test_rule_lines", (ENGINE.test_rule_lines(ENGINE.MEDIA_COMIC) as Array).size() >= 2)
	comic.applications.clear()
	comic.accepted.clear()
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, COMIC_ID, hub, [], comic)
	var en := _group(groups, "en")
	_check(out, "comic_group_present", not en.is_empty())
	_check(out, "comic_group_media", str(en.get("media", "")) == ENGINE.MEDIA_COMIC)
	_check(out, "comic_group_empty", bool(en.get("is_empty", false)) and int(en.get("selectable_count", 0)) == 0)
	_check(out, "comic_group_requires_new_job", bool(en.get("requires_new_job", false)) and str(en.get("message", "")) == EMPTY_MESSAGE)
	var images: Array = store.comic_chapter_images(COMIC_ID, 1)
	var valid_ids: Array = []
	var invalid_id := ""
	for raw in images:
		var image: Dictionary = raw
		if bool(COMIC_ENGINE.validate_image(image, COMIC_TYPES.SPEC).get("ok", false)):
			if valid_ids.size() < 10:
				valid_ids.append(str(image.get("id", "")))
		else:
			invalid_id = str(image.get("id", ""))
	_check(out, "comic_chapter_10_valid", valid_ids.size() == 10 and not invalid_id.is_empty(), "valid=%d" % valid_ids.size())
	_check(out, "comic_9_images_blocked", not bool(ENGINE.comic_test_check(images, valid_ids.slice(0, 9)).get("ok", true)))
	_check(out, "comic_10_images_ok", bool(ENGINE.comic_test_check(images, valid_ids).get("ok", false)))
	var eleven := valid_ids.duplicate()
	eleven.append(invalid_id)
	_check(out, "comic_11_images_blocked", not bool(ENGINE.comic_test_check(images, eleven).get("ok", true)))
	var mixed := valid_ids.duplicate()
	mixed[9] = invalid_id
	var mixed_check := ENGINE.comic_test_check(images, mixed)
	_check(out, "comic_wrong_size_blocked", not bool(mixed_check.get("ok", true)) and str(mixed_check.get("message", "")).contains("chưa đạt chuẩn kích thước"), str(mixed_check.get("message", "")))
	var stray := valid_ids.duplicate()
	stray[9] = "khong-thuoc-chuong"
	_check(out, "comic_missing_image_blocked", not bool(ENGINE.comic_test_check(images, stray).get("ok", true)))
	_check(out, "comic_set_selection_ok", bool(comic.set_selection(COMIC_ID, 1, valid_ids).get("ok", false)))
	_check(out, "comic_set_selection_blocks_wrong_size", not bool(comic.set_selection(COMIC_ID, 1, mixed).get("ok", true)))
	var now := comic.now()
	comic.applications.push_front({
		"id": "capp_expire_check", "post_id": "cp_%s_en" % COMIC_ID,
		"story_id": COMIC_ID, "story_title": "Chợ Đêm Vỉa Hè", "author": AUTHOR,
		"language": "en", "language_name": "English", "applicant": "Ngọc Hân",
		"applicant_id": "reader_demo", "pen_name": "Ngọc Hân", "test_image_count": 10,
		"note": "Bài test 10 ảnh hợp lệ để kiểm tra hoàn cọc quá hạn.",
		"status": COMIC_TYPES.STATUS_WAITLISTED, "mine": true,
		"applied_at": now - 40 * 86400, "decided_at": 0,
		"waitlist_started_at": now - 31 * 86400, "waitlist_until": now - 86400, "refunded_at": 0,
		"deposit_ink": 200.0, "deposit_consumed": false, "has_translator_badge": false
	})
	_check(out, "comic_stake_ok", bool(wallet.stake_translator_application("capp_expire_check", "Chợ Đêm Vỉa Hè").get("ok", false)))
	var hand_before := wallet.ink_on_hand()
	var sweep: Dictionary = ENGINE.run_waitlist_sweep(store, wallet, comic)
	var expired: Array = sweep.get("comic_expired", [])
	var refunded := 0.0
	for raw in expired:
		refunded += float((raw as Dictionary).get("refunded_ink", 0.0))
	_check(out, "comic_expiry_refund_200", is_equal_approx(refunded, 200.0), "refunded=%s" % str(refunded))
	_check(out, "comic_expiry_no_ink_printed", is_equal_approx(wallet.ink_on_hand(), hand_before))
	_check(out, "comic_expiry_wallet_restored", is_equal_approx(wallet.available_leaf, 6000.0) and is_equal_approx(wallet.locked_leaf, 0.0))
	groups = ENGINE.waitlist_groups(store, AUTHOR, COMIC_ID, hub, [], comic)
	en = _group(groups, "en")
	_check(out, "comic_expiry_requires_new_job", bool(en.get("is_empty", false)) and bool(en.get("requires_new_job", false)))


func _check_stats_localization(out: Dictionary) -> void:
	var codes := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]
	for code in codes:
		var title := CT.t(code, "Bản dịch chính thức")
		var waiting := CT.t(code, "Ứng viên trong danh sách chờ")
		var valid := not title.is_empty() and not waiting.is_empty()
		if code != "vi":
			valid = valid and title != "Bản dịch chính thức" and waiting != "Ứng viên trong danh sách chờ"
		_check(out, "stats_i18n_" + code, valid, "%s | %s" % [title, waiting])
	_check(out, "stats_i18n_vi_keeps_source", CT.t("vi", "Bản dịch chính thức") == "Bản dịch chính thức")
	_check(out, "stats_i18n_de_exact", CT.t("de", "Bản dịch chính thức") == "Offizielle Übersetzungen", CT.t("de", "Bản dịch chính thức"))
	_check(out, "stats_i18n_ru_exact", CT.t("ru", "Bản dịch chính thức") == "Официальные переводы", CT.t("ru", "Bản dịch chính thức"))
	var source := FileAccess.get_file_as_string("res://scripts/mobile/creator_translation_screen.gd")
	_check(out, "stats_grid_uses_flow", source.contains("CreatorStatsGrid") and source.contains("HFlowContainer"))
	_check(out, "stats_grid_no_clip", source.contains("title_label.clip_text = false") and source.contains("value_label.clip_text = false"))


func _check_ui_sync(out: Dictionary) -> void:
	var tabs: Array = CT.TABS
	_check(out, "tabs_four_in_order",
		tabs.size() == 4
			and str((tabs[0] as Dictionary).get("key", "")) == CT.TAB_MINE
			and str((tabs[1] as Dictionary).get("key", "")) == CT.TAB_APPLICANTS
			and str((tabs[2] as Dictionary).get("key", "")) == CT.TAB_COMPLAINTS
			and str((tabs[3] as Dictionary).get("key", "")) == CT.TAB_STATS)
	var vi_labels: Array = CT.tab_labels("vi")
	_check(out, "tabs_vi_labels",
		str(vi_labels[0][1]) == "Tin của tôi" and str(vi_labels[1][1]) == "Ứng viên" and str(vi_labels[2][1]) == "Tố cáo",
		str(vi_labels))
	var en_labels: Array = CT.tab_labels("en")
	_check(out, "tabs_en_labels",
		CT.tab_label(CT.TAB_MINE, "en") == "My listings" and CT.tab_label(CT.TAB_APPLICANTS, "en") == "Applicants"
			and CT.tab_label(CT.TAB_COMPLAINTS, "en") == "Reports" and CT.tab_label(CT.TAB_STATS, "en") == "Statistics",
		str(en_labels))
	_check(out, "i18n_en_default", CT.is_english("") and CT.t("en", "Chưa có tin") == "No listing", CT.t("en", "Chưa có tin"))
	_check(out, "i18n_vi_keeps_vietnamese", CT.t("vi", "Tin của tôi") == "Tin của tôi")
	_check(out, "i18n_unknown_falls_back", CT.t("en", "Chuỗi chưa dịch") == "Chuỗi chưa dịch")
	_check(out, "i18n_report_note_en",
		CT.t("en", "Báo cáo sẽ bị bác bỏ; hợp đồng và cảnh cáo chất lượng được giữ nguyên.").begins_with("The report is dismissed"))
	var money := CT.ink_pi_text(300.0, "en")
	_check(out, "money_300_ink_3_pi", money.contains("300 INK") and money.ends_with("3 Pi"), money)
	_check(out, "money_131_ink_1_31_pi", CT.ink_pi_text(131.075, "en") == "131.08 INK · 1.31 Pi", CT.ink_pi_text(131.075, "en"))
	_check(out, "money_zero", CT.ink_text(0.0, "en") == "0 INK", CT.ink_text(0.0, "en"))
	_check(out, "money_vi_decimal_comma", CT.number_text(1.5, "vi", 2) == "1,50", CT.number_text(1.5, "vi", 2))
	var source := FileAccess.get_file_as_string("res://scripts/mobile/creator_translation_screen.gd")
	_check(out, "screen_source_readable", not source.is_empty())
	_check(out, "screen_uses_ui_tokens", not source.contains("Color(\"#") and not source.contains("Color(0x"))
	_check(out, "screen_no_audio", not source.contains("AudioStream") and not source.contains("audio_"))
	_check(out, "screen_no_mint", not source.contains("mint_") and not source.contains("bonus_ink"))
	var view_source := FileAccess.get_file_as_string("res://scripts/mobile/creator_translation_view.gd")
	_check(out, "view_no_language_chips", not view_source.contains("CreatorLang_"), "language chips still present")
	_check(out, "view_keeps_screen_build", view_source.contains("CreatorTranslationScreen.new().build(app, col)"))
	_check(out, "view_back_go_back", view_source.contains("app.go_back()"))


func _check_split_guard(out: Dictionary) -> void:
	var now := int(Time.get_unix_time_from_system())
	var fresh := {"status": ENGINE.STATUS_WAITING_AUTHOR, "can_select": true, "waitlist_until": now + 10 * 86400}
	_check(out, "logic_can_select_open", LOGIC.can_select(fresh, false, now))
	_check(out, "logic_blocks_when_official", not LOGIC.can_select(fresh, true, now))
	_check(out, "logic_days_left_10", LOGIC.days_left(fresh, now) == 10, str(LOGIC.days_left(fresh, now)))
	var expired := {"status": ENGINE.STATUS_WAITING_AUTHOR, "can_select": true, "waitlist_until": now - 86400}
	_check(out, "logic_expired_not_selectable", not LOGIC.can_select(expired, false, now))
	var ctx := _build()
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var payload := _job_payload(_sample_text(store), "zh")
	var created: Dictionary = STATE.create_job(store, AUTHOR, payload)
	_check(out, "split_job_created", bool(created.get("ok", false)), str(created.get("message", "")))
	var job: Dictionary = created.get("job", {})
	var job_id := str(job.get("id", ""))
	var too_high: Dictionary = STATE.update_job_split(store, AUTHOR, job_id, 95.0)
	_check(out, "split_out_of_range_blocked", str(too_high.get("code", "")) == "out_of_range", str(too_high.get("code", "")))
	var split: Dictionary = STATE.update_job_split(store, AUTHOR, job_id, 35.0)
	_check(out, "split_update_ok", bool(split.get("ok", false)), str(split.get("message", "")))
	_check(out, "split_update_author_55",
		is_equal_approx(float(split.get("author_pct", 0.0)), 55.0) and is_equal_approx(float(split.get("translator_pct", 0.0)), 35.0),
		str(split))
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, ctx["center"].author_translation_history(AUTHOR), ctx["comic"])
	var zh := _group(groups, "zh")
	var row := _candidate(zh, "Lâm Tuyết")
	_check(out, "split_waitlist_row_ready", not row.is_empty() and bool(row.get("can_select", false)))
	var picked: Dictionary = ENGINE.select_candidate(store, AUTHOR, row, wallet, ctx["comic"])
	_check(out, "split_select_ok", bool(picked.get("ok", false)), str(picked.get("message", "")))
	var guarded: Dictionary = STATE.update_job_split(store, AUTHOR, job_id, 20.0)
	_check(out, "split_blocked_when_official",
		not bool(guarded.get("ok", true)) and str(guarded.get("code", "")) == "language_taken",
		str(guarded.get("code", "")))

func _job_payload(sample: String, language: String) -> Dictionary:
	return {
		"story_id": STORY_ID,
		"chapter_start": 1,
		"chapter_end": 1,
		"source_language": "vi",
		"target_language": language,
		"sample_source": sample,
		"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên"],
		"author_pct": 60.0,
		"translator_pct": 30.0,
		"platform_pct": 10.0,
		"allow_negotiation": false,
		"unlock_price_leaf": 10.0,
		"weekly_pace": "Tối thiểu 2 chương/tuần",
		"deadline": "30/12/2026",
		"blind_review": true
	}


func _words(count: int) -> String:
	var parts: PackedStringArray = []
	for index in range(count):
		parts.append("chữ")
	return " ".join(parts)


func _official(rows: Array, language: String) -> Dictionary:
	for raw in rows:
		if str((raw as Dictionary).get("language", "")) == language:
			return raw
	return {}


func _group(groups: Array, language: String) -> Dictionary:
	for raw in groups:
		if str((raw as Dictionary).get("language", "")) == language:
			return raw
	return {}


func _candidate(group: Dictionary, pen_name: String) -> Dictionary:
	for raw in group.get("candidates", []):
		if str((raw as Dictionary).get("pen_name", "")) == pen_name:
			return raw
	return {}


func _expired_novel(entries: Array, application_id: String) -> Dictionary:
	for raw in entries:
		if str((raw as Dictionary).get("application_id", "")) == application_id:
			return raw
	return {}


func _review_pot(store: NetStore) -> float:
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	var total := float(state.get("treasury_leaf", 0.0))
	for value in state.get("reviewer_balances", {}).values():
		total += float(value)
	return snappedf(total, 0.01)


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
