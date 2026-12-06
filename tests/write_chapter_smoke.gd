extends RefCounted

## Kiểm thử thuần cho màn Viết chương (WriteChapterScreen) của InkBay:
## - giá gợi ý lấy từ chương trước (unlockPriceInk ?? 0), tác giả sửa được, kể cả 0;
## - NOVEL cần nội dung, COMIC cần trang ảnh đúng chuẩn kích thước;
## - chặn thiếu tiêu đề, sai số chương và truyện đã bị xóa do tố cáo;
## - xuất bản không in INK, không đặt cọc lại, không bài test, không audio;
## - NOVEL và COMIC dùng chung một màn; định dạng và ngôn ngữ gốc chỉ đọc;
## - chuỗi giao diện đủ English (mặc định) và Tiếng Việt.
## Chỉ dùng NetStore trong bộ nhớ: không đọc ghi user:// và không phát sinh INK.

const TYPES := preload("res://scripts/chapter_editor_types.gd")
const SUGGEST := preload("res://scripts/get_suggested_chapter_unlock_price.gd")
const PAGES := preload("res://scripts/validate_comic_page_dimensions.gd")
const VALIDATE := preload("res://scripts/write_chapter_validation.gd")
const STRINGS := preload("res://scripts/write_chapter_strings.gd")
const SAMPLES := preload("res://tests/sample_drafts.gd")
const DETAIL := preload("res://scripts/story_detail_engine.gd")
const DETAIL_DATA := preload("res://scripts/story_detail_data.gd")

const STORY_ID := "s1"
const COMIC_ID := "c3"

const SCREEN_PATH := "res://scripts/mobile/write_chapter_screen.gd"


class TestRun extends RefCounted:
	var total := 0
	var failed := 0
	var failures: Array = []

	func check(id: String, ok: bool, detail: String = "") -> void:
		total += 1
		if not ok:
			failed += 1
			failures.append("%s :: %s" % [id, detail])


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


func run() -> Dictionary:
	var t := TestRun.new()
	_check_suggestion(t)
	_check_drafts(t)
	_check_validation(t)
	_check_comic_pages(t)
	_check_economy(t)
	_check_store_flow(t)
	_check_reader_price(t)
	_check_strings(t)
	_check_source_wiring(t)
	var out := {
		"smoke_total": t.total,
		"smoke_failed_count": t.failed,
		"smoke_passed": t.failed == 0
	}
	for index in range(t.failures.size()):
		out["failed_%d" % index] = t.failures[index]
	return out


func _story(format: String = "NOVEL", language: String = "vi") -> Dictionary:
	return {
		"id": STORY_ID,
		"title": "Người Giữ Đèn Biển",
		"hero": "Linh",
		"format": format,
		"is_comic": format == "COMIC",
		"original_language": language,
		"source_language": language,
		"status": "Đang ra",
		"free_count": 2,
		"price": 8,
		"default_chapter_price_leaf": 8
	}


func _chapter(index: int, ink: int) -> Dictionary:
	return {
		"id": "%s-%d" % [STORY_ID, index],
		"story_id": STORY_ID,
		"index": index,
		"title": "Chương %d" % index,
		"price": ink,
		"unlock_price_ink": ink
	}


func _page(width: int, height: int, size_kb: float = 1800.0, format: String = "PNG", page_id: String = "p1") -> Dictionary:
	return {"id": page_id, "label": page_id, "width": width, "height": height, "size_kb": size_kb, "format": format}


func _price_map(chapters: Array) -> Dictionary:
	var out: Dictionary = {}
	for raw in chapters:
		if typeof(raw) == TYPE_DICTIONARY:
			out[int(raw.get("index", 0))] = int(raw.get("price", 0))
	return out


func _check_suggestion(t: TestRun) -> void:
	t.check("suggest_from_previous_ink", SUGGEST.from_chapter(_chapter(2, 8)) == 8)
	t.check("suggest_empty_chapter_zero", SUGGEST.from_chapter({}) == 0)
	t.check("suggest_legacy_price_field", SUGGEST.from_chapter({"price": 12}) == 12)
	var chapters: Array = [_chapter(1, 8), _chapter(2, 10), _chapter(3, 0)]
	t.check("suggest_previous_zero", SUGGEST.suggest(chapters, 4) == 0)
	t.check("suggest_previous_ten", SUGGEST.suggest(chapters, 3) == 10)
	t.check("suggest_first_chapter_zero", SUGGEST.suggest(chapters, 1) == 0)
	t.check("initial_new_uses_previous", SUGGEST.initial_for(chapters, 3, {}) == 10)
	t.check("initial_first_chapter_zero", SUGGEST.initial_for(chapters, 1, {}) == 0)
	t.check("initial_existing_keeps_own_price", SUGGEST.initial_for(chapters, 1, _chapter(1, 42)) == 42)
	var draft: Dictionary = TYPES.blank_draft(_story(), _chapter(2, 10), 3)
	t.check("blank_draft_prefills_previous", int(draft.get("unlock_price_ink", -1)) == 10)
	t.check("blank_draft_first_zero", int(TYPES.blank_draft(_story(), {}, 1).get("unlock_price_ink", -1)) == 0)
	t.check("blank_draft_keeps_story_format", str(TYPES.blank_draft(_story("COMIC"), {}, 1).get("format", "")) == "COMIC")
	t.check("blank_draft_no_body_mint", str(TYPES.blank_draft(_story(), _chapter(2, 10), 3).get("body_text", "")) == "")


func _check_drafts(t: TestRun) -> void:
	var novel: Dictionary = SAMPLES.editor_novel_draft(_story(), _chapter(2, 8), 3)
	t.check("sample_novel_has_title", str(novel.get("title", "")).strip_edges().length() > 0)
	t.check("sample_novel_has_body", TYPES.word_count(TYPES.body_text(novel)) > 40)
	t.check("sample_novel_paragraphs", TYPES.paragraphs(TYPES.body_text(novel)).size() >= 3)
	t.check("sample_novel_price_from_previous", int(novel.get("unlock_price_ink", -1)) == 8)
	var comic: Dictionary = SAMPLES.editor_comic_draft(_story("COMIC"), _chapter(2, 6), 3)
	t.check("sample_comic_three_pages", (comic.get("images", []) as Array).size() == 3)
	t.check("sample_comic_pages_pass", bool(PAGES.validate_pages(comic.get("images", []), "en").get("ok", false)))
	t.check("sample_comic_no_body", TYPES.body_text(comic).strip_edges().is_empty())
	t.check("char_count_trims", TYPES.char_count("  ab  ") == 2)
	t.check("pi_text_one", TYPES.pi_text(100) == "1")
	t.check("pi_text_fraction", TYPES.pi_text(250) == "2,50")
	t.check("pi_text_zero", TYPES.pi_text(0) == "0")
	t.check("price_label_free_en", TYPES.price_label(0, "en") == "Free")
	t.check("price_label_free_vi", TYPES.price_label(0, "vi") == "Miễn phí")
	t.check("price_label_pi", TYPES.price_label(1000, "en").contains("10 Pi"))
	t.check("number_text_en_group", TYPES.number_text(1000.0, "en") == "1,000")
	t.check("number_text_vi_group", TYPES.number_text(1000.0, "vi") == "1.000")
	t.check("number_text_pi_en", TYPES.number_text(21.0 / 100.0, "en", 2) == "0.21")
	t.check("number_text_pi_vi", TYPES.number_text(21.0 / 100.0, "vi", 2) == "0,21")
	t.check("pi_text_en_fraction", TYPES.pi_text(250, "en") == "2.50")
	t.check("price_label_pi_en", TYPES.price_label(1000, "en") == "1,000 INK · 10 Pi")
	t.check("size_text_mb_en", PAGES.size_text(1840.0, "en") == "1.8 MB")
	t.check("size_text_mb_vi", PAGES.size_text(1840.0, "vi") == "1,8 MB")
	t.check("size_text_kb_en", PAGES.size_text(640.0, "en") == "640 KB")
	t.check("size_text_max_mb", PAGES.size_text(4096.0, "en") == "4 MB")
	t.check("format_of_comic", TYPES.format_of({"format": "COMIC"}) == TYPES.COMIC)
	t.check("format_of_flag", TYPES.format_of({"is_comic": true}) == TYPES.COMIC)
	t.check("format_of_default_novel", TYPES.format_of({}) == TYPES.NOVEL)
	t.check("original_language_kept", TYPES.original_language_of({"original_language": "ja"}) == "ja")
	t.check("original_language_fallback", TYPES.original_language_of({"source_language": "en"}) == "en")


func _check_validation(t: TestRun) -> void:
	var story: Dictionary = _story()
	var draft: Dictionary = TYPES.blank_draft(story, _chapter(2, 8), 3)
	draft["story_status_choice"] = "Đang ra"
	draft["title"] = "Chương mới"
	draft["body_text"] = "Một đoạn văn.\n\nĐoạn thứ hai."
	t.check("novel_valid", bool(VALIDATE.validate(draft, 2, true, "en").get("ok", false)))
	var no_title: Dictionary = draft.duplicate(true)
	no_title["title"] = "   "
	t.check("missing_title_blocked", not bool(VALIDATE.validate(no_title, 2, true, "en").get("ok", false)))
	t.check("missing_title_en_message", str(VALIDATE.validate(no_title, 2, true, "en").get("message", "")) == "The chapter title is missing.")
	t.check("missing_title_vi_message", VALIDATE.validate(no_title, 2, true, "vi").get("message", "") == "Thiếu tiêu đề chương.")
	var empty_body: Dictionary = draft.duplicate(true)
	empty_body["body_text"] = "   \n  "
	t.check("empty_novel_blocked", not bool(VALIDATE.validate(empty_body, 2, true, "en").get("ok", false)))
	t.check("empty_novel_en_message", str(VALIDATE.validate(empty_body, 2, true, "en").get("message", "")) == "A NOVEL chapter needs content.")
	var zero_index: Dictionary = draft.duplicate(true)
	zero_index["index"] = 0
	t.check("index_zero_blocked", not bool(VALIDATE.validate(zero_index, 2, true, "en").get("ok", false)))
	var gap: Dictionary = draft.duplicate(true)
	gap["index"] = 5
	t.check("index_gap_blocked", not bool(VALIDATE.validate(gap, 2, true, "en").get("ok", false)))
	var appended: Dictionary = draft.duplicate(true)
	appended["index"] = 3
	t.check("index_next_allowed", bool(VALIDATE.validate(appended, 2, true, "en").get("ok", false)))
	var free: Dictionary = draft.duplicate(true)
	free["unlock_price_ink"] = 0
	t.check("price_zero_allowed", bool(VALIDATE.validate(free, 2, true, "en").get("ok", false)))
	var custom: Dictionary = draft.duplicate(true)
	custom["unlock_price_ink"] = 23
	t.check("price_custom_allowed", bool(VALIDATE.validate(custom, 2, true, "en").get("ok", false)))
	var too_high: Dictionary = draft.duplicate(true)
	too_high["unlock_price_ink"] = TYPES.MAX_UNLOCK_INK + 1
	t.check("price_too_high_blocked", not bool(VALIDATE.validate(too_high, 2, true, "en").get("ok", false)))
	t.check("deleted_story_blocked", not bool(VALIDATE.validate(draft, 2, false, "en").get("ok", false)))
	t.check("deleted_story_en_message", str(VALIDATE.validate(draft, 2, false, "en").get("message", "")).contains("upheld violation report"))
	t.check("draft_allows_empty_body", bool(VALIDATE.can_save_draft(empty_body, true, "en").get("ok", false)))
	t.check("draft_requires_index", not bool(VALIDATE.can_save_draft(zero_index, true, "en").get("ok", false)))
	t.check("draft_requires_story", not bool(VALIDATE.can_save_draft(draft, false, "en").get("ok", false)))
	t.check("no_quiz_gate", VALIDATE.validate(draft, 2, true, "en").keys().size() == 4)


func _check_comic_pages(t: TestRun) -> void:
	var good := _page(1080, 1620, 1800.0, "PNG", "good")
	var small := _page(640, 960, 900.0, "PNG", "small")
	var bad_format := _page(1080, 1620, 1500.0, "GIF", "gif")
	var wide := _page(1080, 400, 1200.0, "PNG", "wide")
	t.check("comic_good_page_passes", bool(PAGES.validate_page(good, "en").get("ok", false)))
	t.check("comic_small_page_fails", not bool(PAGES.validate_page(small, "en").get("ok", false)))
	t.check("comic_small_page_width_message", str(PAGES.validate_page(small, "en").get("message", "")).contains("width 640px"))
	t.check("comic_bad_format_fails", not bool(PAGES.validate_page(bad_format, "en").get("ok", false)))
	t.check("comic_ratio_fails", not bool(PAGES.validate_page(wide, "en").get("ok", false)))
	t.check("comic_empty_pages_fail", not bool(PAGES.validate_pages([], "en").get("ok", false)))
	t.check("comic_all_pages_pass", bool(PAGES.validate_pages([good, good], "en").get("ok", false)))
	var mixed: Dictionary = PAGES.validate_pages([good, small], "en")
	t.check("comic_mixed_fails", not bool(mixed.get("ok", false)))
	t.check("comic_mixed_counts", int(mixed.get("passed_count", -1)) == 1 and int(mixed.get("failed_count", -1)) == 1)
	t.check("comic_spec_en_lines", (PAGES.spec_lines("en") as Array).size() == 3 and str(PAGES.spec_lines("en")[0]).begins_with("Min width"))
	t.check("comic_spec_vi_lines", str(PAGES.spec_lines("vi")[0]).begins_with("Rộng tối thiểu"))
	var comic_draft: Dictionary = TYPES.blank_draft(_story("COMIC"), {}, 1)
	comic_draft["story_status_choice"] = "Đang ra"
	comic_draft["title"] = "Trang 1"
	t.check("comic_no_pages_blocked", not bool(VALIDATE.validate(comic_draft, 0, true, "en").get("ok", false)))
	comic_draft["images"] = [good]
	t.check("comic_good_page_unblocks", bool(VALIDATE.validate(comic_draft, 0, true, "en").get("ok", false)))
	comic_draft["images"] = [small]
	t.check("comic_bad_page_blocks", not bool(VALIDATE.validate(comic_draft, 0, true, "en").get("ok", false)))


func _check_economy(t: TestRun) -> void:
	t.check("ink_per_pi_100", TYPES.INK_PER_PI == 100.0)
	t.check("deposit_ink_once", TYPES.STORY_DEPOSIT_INK == 1000.0)
	t.check("deposit_days_90", TYPES.STORY_DEPOSIT_DAYS == 90)
	t.check("max_unlock_ink", TYPES.MAX_UNLOCK_INK == 100000)


func _check_store_flow(t: TestRun) -> void:
	var store := InMemoryStore.new()
	t.check("store_has_novel_story", not store.story_by_id(STORY_ID).is_empty())
	t.check("store_has_comic_story", not store.story_by_id(COMIC_ID).is_empty())
	var novel_before: Array = store.chapters_of(STORY_ID)
	var prices_before := _price_map(novel_before)
	var wallet_before := store.wallet
	var ledger_before := store.ledger.size()
	var creator_before := JSON.stringify(store.creator)

	var next_index := novel_before.size() + 1
	var draft: Dictionary = TYPES.blank_draft(store.story_by_id(STORY_ID), novel_before[novel_before.size() - 1], next_index)
	draft["story_status_choice"] = "Đang ra"
	draft["title"] = "Chương mới"
	draft["body_text"] = "Đoạn một.\n\nĐoạn hai."
	draft["unlock_price_ink"] = 15

	var saved: Dictionary = store.save_chapter_draft(STORY_ID, draft)
	t.check("draft_saved", bool(saved.get("ok", false)))
	t.check("draft_listed", store.chapter_drafts_of(STORY_ID).size() == 1)
	t.check("draft_read_back", str(store.chapter_draft(STORY_ID, next_index).get("title", "")) == "Chương mới")
	store.save_chapter_draft(STORY_ID, draft)
	t.check("draft_replaces", store.chapter_drafts_of(STORY_ID).size() == 1)

	var published: Dictionary = store.publish_chapter(STORY_ID, draft)
	t.check("publish_ok", bool(published.get("ok", false)))
	t.check("publish_created", bool(published.get("created", false)))
	var chapter: Dictionary = store.get_chapter(STORY_ID, next_index)
	t.check("publish_price_kept", int(chapter.get("price", -1)) == 15)
	t.check("publish_unlock_price_ink", int(chapter.get("unlock_price_ink", -1)) == 15)
	t.check("publish_price_source", str(chapter.get("price_source", "")) == "chapter")
	t.check("publish_body_paragraphs", (chapter.get("body", []) as Array).size() == 2)
	t.check("publish_clears_draft", store.chapter_drafts_of(STORY_ID).is_empty())
	t.check("publish_no_wallet_change", store.wallet == wallet_before)
	t.check("publish_no_ledger_entries", store.ledger.size() == ledger_before)
	t.check("publish_no_creator_revenue", JSON.stringify(store.creator) == creator_before)
	var prices_after := _price_map(store.chapters_of(STORY_ID))
	var older_ok := true
	for index in prices_before.keys():
		if int(prices_after.get(index, -1)) != int(prices_before[index]):
			older_ok = false
	t.check("publish_leaves_older_prices", older_ok)

	var count_after_create := store.chapters_of(STORY_ID).size()
	draft["unlock_price_ink"] = 22
	draft["title"] = "Chương mới sửa"
	var updated: Dictionary = store.publish_chapter(STORY_ID, draft)
	t.check("publish_updates_existing", not bool(updated.get("created", true)))
	t.check("publish_update_no_duplicate", store.chapters_of(STORY_ID).size() == count_after_create)
	t.check("publish_update_new_price", int(store.get_chapter(STORY_ID, next_index).get("price", -1)) == 22)
	t.check("publish_update_title", str(store.get_chapter(STORY_ID, next_index).get("title", "")) == "Chương mới sửa")
	t.check("publish_update_no_wallet_change", store.wallet == wallet_before)

	var comic_before: Array = store.chapters_of(COMIC_ID)
	var comic_index := comic_before.size() + 1
	var comic_draft: Dictionary = SAMPLES.editor_comic_draft(store.story_by_id(COMIC_ID), comic_before[comic_before.size() - 1], comic_index)
	var comic_result: Dictionary = store.publish_chapter(COMIC_ID, comic_draft)
	t.check("comic_publish_ok", bool(comic_result.get("ok", false)))
	var comic_chapter: Dictionary = store.get_chapter(COMIC_ID, comic_index)
	t.check("comic_publish_format", str(comic_chapter.get("format", "")) == "COMIC")
	t.check("comic_publish_pages", (comic_chapter.get("images", []) as Array).size() == 3)
	t.check("comic_publish_price_from_previous", int(comic_chapter.get("price", -1)) == int(comic_draft.get("unlock_price_ink", -2)))
	t.check("comic_publish_no_wallet_change", store.wallet == wallet_before)

	var free_index := store.chapters_of(STORY_ID).size() + 1
	var free_draft: Dictionary = TYPES.blank_draft(store.story_by_id(STORY_ID), store.chapters_of(STORY_ID).back(), free_index)
	free_draft["story_status_choice"] = "Đang ra"
	free_draft["title"] = "Chương miễn phí"
	free_draft["body_text"] = "Một đoạn."
	free_draft["unlock_price_ink"] = 0
	store.publish_chapter(STORY_ID, free_draft)
	t.check("free_chapter_price_zero", int(store.get_chapter(STORY_ID, free_index).get("price", -1)) == 0)
	t.check("delete_missing_draft_false", not store.delete_chapter_draft(STORY_ID, 999))
	var draft_index := store.chapters_of(STORY_ID).size() + 1
	store.save_chapter_draft(STORY_ID, {"index": draft_index, "title": "Nháp", "body_text": "x", "unlock_price_ink": 0})
	t.check("draft_delete_ok", store.delete_chapter_draft(STORY_ID, draft_index))
	t.check("draft_gone", store.chapter_drafts_of(STORY_ID).is_empty())


func _check_reader_price(t: TestRun) -> void:
	var store := InMemoryStore.new()
	var wallet := InMemoryWallet.new()
	wallet.initialize(store)
	var engine := DETAIL.new()
	engine.initialize(store, wallet, null)
	var story: Dictionary = store.story_by_id(STORY_ID)
	var index := store.chapters_of(STORY_ID).size() + 1
	var draft: Dictionary = TYPES.blank_draft(story, store.chapters_of(STORY_ID).back(), index)
	draft["story_status_choice"] = "Đang ra"
	draft["title"] = "Chương giá riêng"
	draft["body_text"] = "Một đoạn."
	draft["unlock_price_ink"] = 42
	store.publish_chapter(STORY_ID, draft)
	var chapter: Dictionary = store.get_chapter(STORY_ID, index)
	t.check("reader_uses_author_price", engine.effective_chapter_price(story, chapter) == 42)
	t.check("reader_legacy_default_price", engine.effective_chapter_price(story, {"index": 1, "price": 8}) == int(DETAIL_DATA.DEFAULT_CHAPTER_PRICE_INK))
	t.check("reader_free_price", engine.effective_chapter_price(story, {"index": 2, "price": 0}) == 0)


func _check_strings(t: TestRun) -> void:
	t.check("en_default_save", STRINGS.t("en", "Lưu nháp") == "Save draft")
	t.check("vi_keeps_vietnamese", STRINGS.t("vi", "Lưu nháp") == "Lưu nháp")
	t.check("unknown_language_defaults_en", STRINGS.t("ja", "Lưu nháp") != "Lưu nháp" and STRINGS.t("en", "Lưu nháp") == "Save draft", STRINGS.t("ja", "Lưu nháp"))
	t.check("language_code_normalized", STRINGS.code_or_default("VI") == "vi")
	t.check("language_code_blank_en", STRINGS.code_or_default("") == "en")
	var missing := _missing_string_keys()
	t.check("en_dictionary_complete", missing.is_empty(), str(missing))
	t.check("en_publish_string", STRINGS.t("en", "Xuất bản chương") == "Publish chapter")
	t.check("en_deposit_note", STRINGS.t("en", "Ký quỹ %s INK một lần · không đặt cọc lại khi thêm chương").contains("escrow once"))
	t.check("en_removed_story", STRINGS.t("en", "Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận.").contains("removed from the app"))
	t.check("en_auto_price_note", STRINGS.t("en", "Tự nhận diện %s INK từ chương %d").begins_with("Auto-filled"))


func _check_source_wiring(t: TestRun) -> void:
	var app_source := _read("res://scripts/app.gd")
	t.check("app_opens_write_chapter", app_source.contains("func open_write_chapter("))
	t.check("app_swaps_detail_view", app_source.contains("MWriteChapterView.new()"))
	var studio := _read("res://scripts/mobile/m_studio.gd")
	t.check("studio_works_button", studio.contains("_open_write_chapter(story)"))
	t.check("studio_chapters_button", studio.contains("_open_write_chapter(story_ref)"))
	t.check("studio_opens_screen", studio.contains("app.open_write_chapter("))
	t.check("studio_single_write_chapter_label", studio.contains("＋ Viết chương") and not studio.contains("Thêm ảnh chương"))
	t.check("studio_old_chapter_sheet_removed", not studio.contains("func _open_publish("))
	t.check("studio_old_comic_upload_removed", not studio.contains("func _open_comic_upload("))
	var screen := _read(SCREEN_PATH)
	t.check("screen_class", screen.contains("class_name MWriteChapterView"))
	t.check("screen_uses_suggestion", screen.contains("SUGGEST.from_chapter("))
	t.check("screen_locked_chip", screen.contains("_locked_chip("))
	t.check("screen_locked_original_language", screen.contains("original_language_of("))
	t.check("screen_price_custom_flag", screen.contains("price_custom"))
	t.check("screen_no_legacy_add_chapter", not screen.contains(".add_chapter("))
	t.check("screen_no_story_default_price", not screen.contains("default_chapter_price_leaf"))
	t.check("screen_no_quiz", not screen.to_lower().contains("quiz") and not screen.contains("assessment"))
	t.check("screen_no_audio", not _has_audio(screen))
	t.check("types_no_audio", not _has_audio(_read("res://scripts/chapter_editor_types.gd")))
	t.check("pages_no_audio", not _has_audio(_read("res://scripts/validate_comic_page_dimensions.gd")))
	t.check("validation_no_audio", not _has_audio(_read("res://scripts/write_chapter_validation.gd")))
	t.check("strings_no_audio", not _has_audio(_read("res://scripts/write_chapter_strings.gd")))
	t.check("suggest_no_audio", not _has_audio(_read("res://scripts/get_suggested_chapter_unlock_price.gd")))
	t.check("screen_reads_app_language", screen.contains("app_language") and not screen.contains("AppLanguage.set_code"), "write screen follows the Profile language without its own switch")
	t.check("screen_no_language_chips", not screen.contains("_chip(\"EN\"") and not screen.contains("_chip(\"VI\""), "EN/VI switch chips removed")
	t.check("screen_no_original_language_write", not screen.contains("[\"original_language\"] =") and not screen.contains("original_language\"] ="))


func _missing_string_keys() -> Array:
	var files := [
		SCREEN_PATH,
		"res://scripts/write_chapter_validation.gd",
		"res://scripts/validate_comic_page_dimensions.gd",
		"res://scripts/chapter_editor_types.gd"
	]
	var call := RegEx.new()
	call.compile("_t\\(\"([^\"]+)\"\\)")
	var module := RegEx.new()
	module.compile("t\\(code, \"([^\"]+)\"\\)")
	var missing: Array = []
	for path in files:
		var source := _read(path)
		for found in call.search_all(source):
			_note_missing(missing, found.get_string(1))
		for found in module.search_all(source):
			_note_missing(missing, found.get_string(1))
	return missing


func _note_missing(missing: Array, key: String) -> void:
	if not STRINGS.EN.has(key) and not missing.has(key):
		missing.append(key)


func _has_audio(source: String) -> bool:
	return source.contains("AudioStreamPlayer") or source.contains("AudioServer") or source.contains("play_sound") or source.contains("sound_effect")


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)
