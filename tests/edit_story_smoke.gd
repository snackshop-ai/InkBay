extends RefCounted

## Kiểm thử thuần cho màn Chỉnh sửa truyện (EditStoryScreen) — Mục 04 "Lựa chọn chương":
## - giữ nguyên hành vi cũ: nạp sẵn dữ liệu, khóa định dạng, không đặt cọc lại,
##   không bài test, không audio, cổng chặn truyện bị tố cáo / thu hồi quỹ;
## - bộ chọn chương liệt kê đủ số chương, tên chương, Miễn phí / N INK;
## - chọn chương nào nạp đúng tiêu đề, giá mở khóa và nội dung NOVEL/COMIC chương đó;
## - chặn lưu khi thiếu tiêu đề, sai giá INK, thiếu nội dung chữ, thiếu/sai trang tranh;
## - lưu riêng chương đang chọn, không đụng giá chương khác và không in INK (100 INK = 1 Pi).

const ENGINE := preload("res://scripts/publish_story_engine.gd")
const GATE := preload("res://scripts/story_edit_gate_engine.gd")
const ESCROW := preload("res://scripts/escrow_status_engine.gd")
const TYPES := preload("res://scripts/author_publish_types.gd")
const COMIC := preload("res://scripts/comic_engine.gd")
const CHAPTER_TYPES := preload("res://scripts/chapter_editor_types.gd")
const EDIT_TYPES := preload("res://scripts/edit_story_chapter_types.gd")
const VALIDATE := preload("res://scripts/validate_chapter_update.gd")
const STRINGS := preload("res://scripts/edit_story_chapter_strings.gd")
const SAMPLES := preload("res://tests/sample_drafts.gd")

const SECTION_PATH := "res://scripts/mobile/edit_chapter_section.gd"
const EDIT_VIEW_PATH := "res://scripts/mobile/m_edit_story.gd"
const TYPES_PATH := "res://scripts/edit_story_chapter_types.gd"
const VALIDATE_PATH := "res://scripts/validate_chapter_update.gd"
const STRINGS_PATH := "res://scripts/edit_story_chapter_strings.gd"
const PICKER_PATH := "res://scripts/mobile/chapter_picker_sheet.gd"

const DAY := 86400
const NOW := 1760000000
const NOVEL_ID := "s1"
const COMIC_ID := "c2"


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


func run() -> Dictionary:
	var t := TestRun.new()
	_check_draft_prefill(t)
	_check_validate_edit(t)
	_check_gate(t)
	_check_chapter_rows(t)
	_check_chapter_validation(t)
	_check_chapter_save(t)
	_check_price_restore(t)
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


func _novel_story(synopsis_length: int = 80) -> Dictionary:
	return {
		"id": "c7",
		"title": "Ngọn Đèn Bên Cửa Sông",
		"synopsis": "N".repeat(synopsis_length),
		"genre": ENGINE.GENRES[3],
		"primary_genre": ENGINE.GENRES[3],
		"format": "NOVEL",
		"is_comic": false,
		"status": "Đang ra",
		"free_chapters_count": 4,
		"free_count": 4,
		"default_chapter_price_leaf": 9.0,
		"price": 9,
		"cover_preset_id": "harbor",
		"cover_url": "",
		"source_language": "vi",
		"origin": TYPES.ORIGINAL_CREATION
	}


func _comic_story() -> Dictionary:
	return {
		"id": "c9",
		"title": "Cánh Cửa Gỗ Bên Kênh",
		"synopsis": "C".repeat(70),
		"genre": ENGINE.GENRES[0],
		"primary_genre": ENGINE.GENRES[0],
		"format": "COMIC",
		"is_comic": true,
		"status": "Đang ra",
		"free_chapters_count": 1,
		"default_chapter_price_leaf": 6.0,
		"cover_preset_id": "harbor",
		"origin": TYPES.ORIGINAL_CREATION
	}


func _escrow(status: String, started_at: int) -> Dictionary:
	return {
		"story_id": "c7",
		"title": "Ngọn Đèn Bên Cửa Sông",
		"deposit_ink": 1000.0,
		"started_at": started_at,
		"refund_due_at": started_at + 90 * DAY,
		"status": status
	}


func _page(width: int, height: int, size_kb: float = 1800.0, format: String = "PNG", page_id: String = "p1") -> Dictionary:
	return {"id": page_id, "label": page_id, "width": width, "height": height, "size_kb": size_kb, "format": format}


func _long_body() -> String:
	return "Đoạn mở đầu của chương sau khi sửa, đủ dài để độc giả đọc thử và vượt ngưỡng tối thiểu \n\n" \
		+ "Đoạn thứ hai giữ nguyên nhịp kể chậm rãi của bản gốc, không thêm bất kỳ tệp âm thanh nào.\n\n" \
		+ "Đoạn thứ ba khép lại cảnh bằng một câu hỏi nhỏ, để chương sau tiếp tục mạch truyện."


func _check_draft_prefill(t: TestRun) -> void:
	var story := _novel_story()
	var escrow := _escrow(TYPES.STATUS_SAFE, NOW - 120 * DAY)
	var draft := ENGINE.draft_from_story(story, escrow)
	t.check("prefill_title", str(draft.get("title", "")) == story["title"], str(draft.get("title", "")))
	t.check("prefill_genre", str(draft.get("genre", "")) == story["primary_genre"], str(draft.get("genre", "")))
	t.check("prefill_format", str(draft.get("format", "")) == ENGINE.NOVEL, str(draft.get("format", "")))
	t.check("prefill_free", int(draft.get("free_chapters_count", 0)) == 4, str(draft.get("free_chapters_count", 0)))
	t.check("prefill_price", int(draft.get("chapter_price_ink", 0)) == 9, str(draft.get("chapter_price_ink", 0)))
	t.check("prefill_format_locked", ENGINE.format_locked(draft), "published key must lock format")
	var published: Dictionary = draft.get("published", {})
	t.check("prefill_story_id", str(published.get("story_id", "")) == "c7", str(published.get("story_id", "")))
	var escrow_out: Dictionary = published.get("escrow", {})
	t.check("prefill_escrow_read_only", is_equal_approx(float(escrow_out.get("deposit_ink", 0.0)), 1000.0), str(escrow_out))
	t.check("prefill_escrow_status", str(escrow_out.get("status", "")) == TYPES.STATUS_SAFE, str(escrow_out.get("status", "")))
	t.check("prefill_no_deposit_field", not draft.has("deposit_leaf"), "edit draft must not carry a deposit")
	var comic_story := _comic_story()
	var pages: Array = SAMPLES.comic_pages().slice(0, 2)
	var comic_draft := ENGINE.draft_from_story(comic_story, _escrow(TYPES.STATUS_SAFE, NOW - 10 * DAY), pages, "Chương 1: Bến")
	t.check("prefill_comic_format", str(comic_draft.get("format", "")) == ENGINE.COMIC, str(comic_draft.get("format", "")))
	t.check("prefill_comic_pages", (comic_draft.get("comic_images", []) as Array).size() == 2, str((comic_draft.get("comic_images", []) as Array).size()))
	t.check("prefill_comic_chapter", str(comic_draft.get("comic_chapter_title", "")) == "Chương 1: Bến", str(comic_draft.get("comic_chapter_title", "")))
	t.check("prefill_comic_locked", ENGINE.format_locked(comic_draft), "comic edit locks format")
	t.check("prefill_web2_kept", str(ENGINE.draft_from_story({"id": "c8", "title": "Nguồn", "synopsis": "x".repeat(60), "format": "NOVEL", "origin": TYPES.WEB2_SOURCE, "web2_source": {"platform": "Wattpad", "url": "https://wattpad.com/s/1", "original_author": "A", "rights_status": TYPES.WEB2_RIGHTS_STATUSES[0]}, "web2_code": "abc"}).get("origin", "")) == ENGINE.WEB2, "web2 origin kept")


func _check_validate_edit(t: TestRun) -> void:
	var story := _novel_story()
	var draft := ENGINE.draft_from_story(story, _escrow(TYPES.STATUS_SAFE, NOW - 5 * DAY))
	var ok := ENGINE.validate_edit(draft)
	t.check("edit_valid_ok", bool(ok.get("ok", false)), str(ok.get("message", "")))
	t.check("edit_no_rights_checkbox", not bool(draft.get("rights_confirmed", false)) and bool(ok.get("ok", false)), "edit needs no rights toggle")
	t.check("edit_no_chapter_body", not draft.has("chapter_body") or str(draft.get("chapter_body", "")).is_empty(), "edit needs no chapter body")
	draft["title"] = "ab"
	t.check("edit_short_title", str(ENGINE.validate_edit(draft).get("code", "")) == "title", str(ENGINE.validate_edit(draft)))
	draft = ENGINE.draft_from_story(_novel_story(20), _escrow(TYPES.STATUS_SAFE, NOW - 5 * DAY))
	t.check("edit_short_synopsis", str(ENGINE.validate_edit(draft).get("code", "")) == "synopsis", str(ENGINE.validate_edit(draft)))
	draft = ENGINE.draft_from_story(_novel_story(), _escrow(TYPES.STATUS_SAFE, NOW - 5 * DAY))
	draft["genre"] = "Thể Loại Không Có"
	t.check("edit_bad_genre", str(ENGINE.validate_edit(draft).get("code", "")) == "genre", str(ENGINE.validate_edit(draft)))
	var comic_draft := ENGINE.draft_from_story(_comic_story(), _escrow(TYPES.STATUS_SAFE, NOW - 5 * DAY))
	t.check("edit_comic_no_new_images_ok", bool(ENGINE.validate_edit(comic_draft).get("ok", false)), str(ENGINE.validate_edit(comic_draft)))
	comic_draft["comic_images"] = [{"id": "bad", "label": "Trang 1", "width": 640, "height": 960, "size_kb": 180.0, "format": "JPG"}]
	var bad := ENGINE.validate_edit(comic_draft)
	t.check("edit_comic_bad_image_blocked", not bool(bad.get("ok", true)), str(bad.get("message", "")))
	t.check("edit_comic_bad_image_code", str(bad.get("code", "")) == "image_spec", str(bad.get("code", "")))
	comic_draft["comic_images"] = SAMPLES.comic_pages()
	t.check("edit_comic_good_images_ok", bool(ENGINE.validate_edit(comic_draft).get("ok", false)), str(ENGINE.validate_edit(comic_draft)))
	t.check("edit_images_helper_ok", bool(COMIC.validate_images(SAMPLES.comic_pages()).get("ok", false)), "sample pages must pass")


func _check_gate(t: TestRun) -> void:
	var story := _novel_story()
	var locked := GATE.evaluate(story, _escrow(TYPES.STATUS_SAFE, NOW - 30 * DAY), NOW)
	t.check("gate_locked_allowed", bool(locked.get("allowed", false)), str(locked.get("reason", "")))
	t.check("gate_locked_no_deposit", not bool(locked.get("needs_deposit", true)), "no re-deposit")
	var refunded := GATE.evaluate(story, _escrow(TYPES.STATUS_REFUNDED, NOW - 200 * DAY), NOW)
	t.check("gate_refunded_allowed", bool(refunded.get("allowed", false)), str(refunded.get("reason", "")))
	t.check("gate_refunded_no_deposit", not bool(refunded.get("needs_deposit", true)), "no re-deposit")
	t.check("gate_no_test", not bool(refunded.get("requires_publish_test", true)), "no test")
	t.check("gate_elapsed_allowed", bool(GATE.evaluate(story, _escrow(TYPES.STATUS_SAFE, NOW - 120 * DAY), NOW).get("allowed", false)), "90 days elapsed")
	t.check("gate_forfeited_blocked", not bool(GATE.evaluate(story, _escrow(TYPES.STATUS_FORFEITED, NOW - 5 * DAY), NOW).get("allowed", true)), "forfeited blocks")
	t.check("gate_reported_blocked", not bool(GATE.evaluate(story, _escrow(TYPES.STATUS_NOTICE, NOW - 5 * DAY), NOW).get("allowed", true)), "reported blocks")
	t.check("gate_deleted_blocked", not bool(GATE.evaluate({}, _escrow(TYPES.STATUS_REFUNDED, NOW - 200 * DAY), NOW).get("allowed", true)), "deleted story blocks")
	var head := ESCROW.headline(_escrow(TYPES.STATUS_REFUNDED, NOW - 200 * DAY), NOW)
	t.check("escrow_refunded_headline", head.contains("Đã hoàn cọc"), head)
	var edit_head := ESCROW.edit_headline({}, NOW)
	t.check("escrow_edit_headline_no_deposit", edit_head.contains("không thu lại"), edit_head)
	var locked_head := ESCROW.edit_headline(_escrow(TYPES.STATUS_SAFE, NOW - 30 * DAY), NOW)
	t.check("escrow_edit_headline_locked", locked_head.contains("Đã ký quỹ"), locked_head)
	t.check("escrow_edit_note_no_charge", ESCROW.edit_note({}, NOW).contains("không trừ thêm"), ESCROW.edit_note({}, NOW))


func _check_chapter_rows(t: TestRun) -> void:
	var store := InMemoryStore.new()
	var rows: Array = EDIT_TYPES.rows(store.chapters_of(NOVEL_ID))
	t.check("rows_listed", rows.size() >= 2, str(rows.size()))
	t.check("rows_sorted", int((rows[0] as Dictionary).get("index", 0)) == 1, str((rows[0] as Dictionary).get("index", 0)))
	var status_ok := true
	for raw in rows:
		var row: Dictionary = raw
		var label := EDIT_TYPES.row_label(row, "en")
		if not label.begins_with("%02d" % int(row.get("index", 0))):
			status_ok = false
		if bool(row.get("free", false)) != (int(row.get("price", -1)) <= 0):
			status_ok = false
	t.check("row_status_flags", status_ok)
	t.check("row_label_vi_free", EDIT_TYPES.row_label({"index": 2, "title": "Mở đầu", "price": 0}, "vi").contains("Miễn phí"))
	t.check("row_label_en_free", EDIT_TYPES.row_label({"index": 2, "title": "Mở đầu", "price": 0}, "en").contains("Free"))
	t.check("row_label_en_paid", EDIT_TYPES.row_label({"index": 2, "title": "Mở đầu", "price": 8}, "en").contains("8 INK"))
	t.check("row_label_vi_paid", EDIT_TYPES.row_label({"index": 2, "title": "Mở đầu", "price": 18}, "vi").contains("18 INK"))
	t.check("rows_skip_bad_index", EDIT_TYPES.rows([{"index": 0, "title": "x"}]).is_empty())
	t.check("rows_dedupe_index", EDIT_TYPES.rows([
		{"index": 1, "title": "Chương 1 · Một"},
		{"index": 1, "title": "Chương 1 · Hai"}
	]).size() == 1, "one record per chapter number")

	var plain := EDIT_TYPES.display_title("Đèn không tắt", 1, "vi")
	t.check("display_title_plain", plain == "Chương 1 · Đèn không tắt", plain)
	var prefixed := EDIT_TYPES.display_title("Chương 2 · Tô mì cuối ngày", 2, "vi")
	t.check("display_title_prefixed", prefixed == "Chương 2 · Tô mì cuối ngày", prefixed)
	var twice := EDIT_TYPES.display_title("Chương 2 · Chương 2 · Tô mì cuối ngày", 2, "vi")
	t.check("display_title_twice", twice == "Chương 2 · Tô mì cuối ngày", twice)
	var number_only := EDIT_TYPES.display_title("Chương 3", 3, "vi")
	t.check("display_title_number_only", number_only == "Chương 3", number_only)
	var english := EDIT_TYPES.display_title("Chapter 2: The Last Bowl", 2, "en")
	t.check("display_title_en", english == "Chapter 2 · The Last Bowl", english)
	var other_number := EDIT_TYPES.display_title("Chương 5 · Khác", 2, "vi")
	t.check("display_title_other_number", other_number == "Chương 2 · Chương 5 · Khác", other_number)
	var plain_comic := EDIT_TYPES.plain_title("Chương 1 · Bàn số bảy", 1, "vi")
	t.check("plain_title_comic", plain_comic == "Bàn số bảy", plain_comic)

	var story := store.story_by_id(NOVEL_ID)
	var last_row: Dictionary = rows[rows.size() - 1]
	var chapter := store.get_chapter(NOVEL_ID, int(last_row.get("index", 1)))
	var draft := EDIT_TYPES.draft_for_chapter(story, chapter)
	t.check("draft_index", int(draft.get("index", 0)) == int(chapter.get("index", 0)), str(draft.get("index", 0)))
	t.check("draft_title", str(draft.get("title", "")) == str(chapter.get("title", "")), str(draft.get("title", "")))
	t.check("draft_price", int(draft.get("unlock_price_ink", -1)) == EDIT_TYPES.price_of(chapter), str(draft.get("unlock_price_ink", -1)))
	t.check("draft_price_text", str(draft.get("price_text", "")) == str(EDIT_TYPES.price_of(chapter)), str(draft.get("price_text", "")))
	t.check("draft_format_novel", str(draft.get("format", "")) == CHAPTER_TYPES.NOVEL, str(draft.get("format", "")))
	t.check("draft_body", str(draft.get("body_text", "")) == CHAPTER_TYPES.body_text(chapter), "body text follows the chapter")
	t.check("draft_clean", not EDIT_TYPES.is_dirty(draft, chapter), "loaded chapter starts clean")

	var dirty_title := draft.duplicate(true)
	dirty_title["title"] = "Tên khác"
	t.check("dirty_after_title", EDIT_TYPES.is_dirty(dirty_title, chapter))
	var dirty_price := draft.duplicate(true)
	dirty_price["price_text"] = "21"
	dirty_price["unlock_price_ink"] = 21
	t.check("dirty_after_price", EDIT_TYPES.is_dirty(dirty_price, chapter))
	var dirty_body := draft.duplicate(true)
	dirty_body["body_text"] = str(dirty_body.get("body_text", "")) + "\n\nThêm một đoạn thử."
	t.check("dirty_after_body", EDIT_TYPES.is_dirty(dirty_body, chapter))
	t.check("dirty_blank_no_chapter", not EDIT_TYPES.is_dirty(EDIT_TYPES.blank_draft(story), {}))

	var price_matrix := {
		"0": true,
		"6": true,
		" 18 ": true,
		"100000": true,
		"-1": false,
		"6.5": false,
		"100001": false,
		"": false,
		"abc": false
	}
	for text in price_matrix.keys():
		var parsed := EDIT_TYPES.parsed_price({"price_text": str(text), "unlock_price_ink": 0})
		t.check("price_parse_%s" % str(text).strip_edges().replace(" ", "_"), bool(parsed.get("ok", false)) == bool(price_matrix[text]), str(parsed))
	t.check("price_parse_value", int(EDIT_TYPES.parsed_price({"price_text": "18"}).get("value", -1)) == 18)
	t.check("price_parse_reject_value", int(EDIT_TYPES.parsed_price({"price_text": "6.5"}).get("value", 0)) == -1)
	t.check("price_label_free_en", EDIT_TYPES.price_label({"price_text": "0"}, "en") == "Free")
	t.check("price_label_paid_en", EDIT_TYPES.price_label({"price_text": "18"}, "en").contains("18 INK"))
	t.check("pi_label_100", EDIT_TYPES.pi_label({"price_text": "100"}, "en") == "= 1 Pi")
	t.check("pi_label_250", EDIT_TYPES.pi_label({"price_text": "250"}, "en") == "= 2.50 Pi")
	t.check("pi_label_vi_250", EDIT_TYPES.pi_label({"price_text": "250"}, "vi") == "= 2,50 Pi")
	t.check("price_label_invalid", EDIT_TYPES.price_label({"price_text": "x"}, "en") == "—")

	var comic_story := store.story_by_id(COMIC_ID)
	var comic_rows: Array = EDIT_TYPES.rows(store.chapters_of(COMIC_ID))
	t.check("comic_rows_listed", comic_rows.size() >= 1, str(comic_rows.size()))
	for raw in comic_rows:
		var comic_row: Dictionary = raw
		var shown := EDIT_TYPES.display_title(str(comic_row.get("title", "")), int(comic_row.get("index", 0)), "vi")
		t.check("comic_title_single_number_%d" % int(comic_row.get("index", 0)), shown.count("Chương") == 1, shown)
	var comic_chapter := store.get_chapter(COMIC_ID, int((comic_rows[0] as Dictionary).get("index", 1)))
	var comic_draft := EDIT_TYPES.draft_for_chapter(comic_story, comic_chapter)
	t.check("comic_draft_format", str(comic_draft.get("format", "")) == CHAPTER_TYPES.COMIC, str(comic_draft.get("format", "")))
	t.check("comic_draft_pages", (comic_draft.get("images", []) as Array).size() == (comic_chapter.get("images", []) as Array).size(), str((comic_draft.get("images", []) as Array).size()))
	t.check("comic_draft_clean", not EDIT_TYPES.is_dirty(comic_draft, comic_chapter))
	var comic_dirty := comic_draft.duplicate(true)
	comic_dirty["images"] = SAMPLES.chapter_comic_pages()
	t.check("comic_dirty_after_pages", EDIT_TYPES.is_dirty(comic_dirty, comic_chapter))


func _novel_chapter_draft() -> Dictionary:
	return {
		"story_id": NOVEL_ID,
		"index": 1,
		"title": "Chương thử hợp lệ",
		"format": CHAPTER_TYPES.NOVEL,
		"unlock_price_ink": 0,
		"price_text": "0",
		"body_text": _long_body(),
		"images": []
	}


func _check_chapter_validation(t: TestRun) -> void:
	var draft := _novel_chapter_draft()
	t.check("valid_novel_free", bool(VALIDATE.validate(draft, true, "en").get("ok", false)), str(VALIDATE.validate(draft, true, "en")))
	t.check("valid_novel_steps", int(VALIDATE.validate(draft, true, "en").get("step", 0)) == 4)
	t.check("valid_novel_no_extra_keys", VALIDATE.validate(draft, true, "en").keys().size() == 4)
	var paid := draft.duplicate(true)
	paid["price_text"] = "18"
	paid["unlock_price_ink"] = 18
	t.check("valid_novel_paid", bool(VALIDATE.validate(paid, true, "en").get("ok", false)))
	var no_title := draft.duplicate(true)
	no_title["title"] = "   "
	t.check("block_missing_title", str(VALIDATE.validate(no_title, true, "en").get("code", "")) == "title")
	t.check("missing_title_en", str(VALIDATE.validate(no_title, true, "en").get("message", "")) == "The chapter title is missing.")
	t.check("missing_title_vi", str(VALIDATE.validate(no_title, true, "vi").get("message", "")) == "Thiếu tiêu đề chương.")
	var short_title := draft.duplicate(true)
	short_title["title"] = "ab"
	t.check("block_short_title", str(VALIDATE.validate(short_title, true, "en").get("code", "")) == "title")
	var long_title := draft.duplicate(true)
	long_title["title"] = "T".repeat(121)
	t.check("block_long_title", str(VALIDATE.validate(long_title, true, "en").get("code", "")) == "title")
	var zero_index := draft.duplicate(true)
	zero_index["index"] = 0
	t.check("block_zero_index", str(VALIDATE.validate(zero_index, true, "en").get("code", "")) == "index")
	var negative := draft.duplicate(true)
	negative["price_text"] = "-1"
	negative["unlock_price_ink"] = -1
	t.check("block_negative_price", str(VALIDATE.validate(negative, true, "en").get("code", "")) == "price")
	var decimal := draft.duplicate(true)
	decimal["price_text"] = "6.5"
	t.check("block_decimal_price", str(VALIDATE.validate(decimal, true, "en").get("code", "")) == "price")
	var too_high := draft.duplicate(true)
	too_high["price_text"] = str(CHAPTER_TYPES.MAX_UNLOCK_INK + 1)
	t.check("block_too_high_price", str(VALIDATE.validate(too_high, true, "en").get("code", "")) == "price")
	var short_body := draft.duplicate(true)
	short_body["body_text"] = "Quá ngắn."
	var body_check := VALIDATE.validate(short_body, true, "en")
	t.check("block_short_novel", str(body_check.get("code", "")) == "novel_body", str(body_check))
	t.check("short_novel_vi", str(VALIDATE.validate(short_body, true, "vi").get("message", "")).contains("tối thiểu 80 ký tự"))
	var with_audio := draft.duplicate(true)
	with_audio["audio_path"] = "res://voice/ch1.mp3"
	t.check("block_audio_key", str(VALIDATE.validate(with_audio, true, "en").get("code", "")) == "audio")
	with_audio = draft.duplicate(true)
	with_audio["audio_tracks"] = [{"id": "a"}]
	t.check("block_audio_array", str(VALIDATE.validate(with_audio, true, "en").get("code", "")) == "audio")
	t.check("block_deleted_story", str(VALIDATE.validate(draft, false, "en").get("code", "")) == "story")
	t.check("deleted_story_en", str(VALIDATE.validate(draft, false, "en").get("message", "")).contains("upheld violation report"))

	var comic := draft.duplicate(true)
	comic["format"] = CHAPTER_TYPES.COMIC
	t.check("block_comic_no_pages", str(VALIDATE.validate(comic, true, "en").get("code", "")) == "comic_pages")
	comic["images"] = [_page(640, 960, 180.0, "JPG", "small")]
	t.check("block_comic_small_page", str(VALIDATE.validate(comic, true, "en").get("code", "")) == "comic_spec")
	comic["images"] = [_page(1080, 1620, 1800.0, "PNG", "good")]
	var comic_ok := VALIDATE.validate(comic, true, "en")
	t.check("comic_good_pages_ok", bool(comic_ok.get("ok", false)), str(comic_ok.get("message", "")))
	t.check("comic_ok_has_page_check", comic_ok.has("page_check"))
	comic["images"] = [_page(1080, 1620, 5120.0, "PNG", "heavy")]
	t.check("block_comic_heavy_page", str(VALIDATE.validate(comic, true, "en").get("code", "")) == "comic_spec")
	comic["images"] = [_page(1080, 1620, 1800.0, "GIF", "gif")]
	t.check("block_comic_format", str(VALIDATE.validate(comic, true, "en").get("code", "")) == "comic_spec")
	t.check("comic_no_audio", not bool(VALIDATE.has_audio(comic)))


func _check_chapter_save(t: TestRun) -> void:
	var store := InMemoryStore.new()
	var story := store.story_by_id(NOVEL_ID)
	var chapters: Array = store.chapters_of(NOVEL_ID)
	t.check("save_has_two_chapters", chapters.size() >= 2, str(chapters.size()))
	if chapters.size() < 2:
		return
	var target_index := 2
	var other_index := 1
	var other_before := JSON.stringify(store.get_chapter(NOVEL_ID, other_index).duplicate(true))
	var count_before := chapters.size()
	var wallet_before := store.wallet
	var ledger_before := store.ledger.size()
	var creator_before := JSON.stringify(store.creator)
	var platform_before := float(store.platform_revenue_ink)
	var draft := EDIT_TYPES.draft_for_chapter(story, store.get_chapter(NOVEL_ID, target_index))
	draft["title"] = "Chương hai đã sửa"
	draft["price_text"] = "21"
	draft["unlock_price_ink"] = 21
	draft["body_text"] = _long_body()
	var result: Dictionary = EDIT_TYPES.save(store, NOVEL_ID, draft)
	t.check("save_ok", bool(result.get("ok", false)), str(result))
	t.check("save_not_created", not bool(result.get("created", true)), str(result))
	t.check("save_index", int(result.get("index", 0)) == target_index, str(result.get("index", 0)))
	var saved: Dictionary = store.get_chapter(NOVEL_ID, target_index)
	t.check("save_title", str(saved.get("title", "")) == "Chương hai đã sửa", str(saved.get("title", "")))
	t.check("save_price", int(saved.get("price", -1)) == 21, str(saved.get("price", -1)))
	t.check("save_unlock_price", int(saved.get("unlock_price_ink", -1)) == 21, str(saved.get("unlock_price_ink", -1)))
	t.check("save_price_source", str(saved.get("price_source", "")) == "chapter", str(saved.get("price_source", "")))
	t.check("save_format", str(saved.get("format", "")) == CHAPTER_TYPES.NOVEL, str(saved.get("format", "")))
	t.check("save_body", (saved.get("body", []) as Array).size() >= 3, str((saved.get("body", []) as Array).size()))
	t.check("save_no_images_on_novel", not saved.has("images"), "novel chapters carry no images")
	t.check("save_other_chapter_untouched", JSON.stringify(store.get_chapter(NOVEL_ID, other_index).duplicate(true)) == other_before, "older chapter keeps its title and price")
	t.check("save_no_new_chapter", store.chapters_of(NOVEL_ID).size() == count_before, str(store.chapters_of(NOVEL_ID).size()))
	t.check("save_no_wallet_change", store.wallet == wallet_before, "%s -> %s" % [wallet_before, store.wallet])
	t.check("save_no_ledger_entries", store.ledger.size() == ledger_before, str(store.ledger.size()))
	t.check("save_no_creator_revenue", JSON.stringify(store.creator) == creator_before)
	t.check("save_no_platform_ink", is_equal_approx(float(store.platform_revenue_ink), platform_before))
	t.check("save_clears_selected_only", store.chapter_drafts_of(NOVEL_ID).is_empty())
	t.check("save_missing_story", not bool(EDIT_TYPES.save(store, "missing", draft).get("ok", true)))

	var free_draft := EDIT_TYPES.draft_for_chapter(story, store.get_chapter(NOVEL_ID, target_index))
	free_draft["title"] = "Mở miễn phí"
	free_draft["price_text"] = "0"
	free_draft["unlock_price_ink"] = 0
	free_draft["body_text"] = _long_body()
	EDIT_TYPES.save(store, NOVEL_ID, free_draft)
	t.check("save_free_price", int(store.get_chapter(NOVEL_ID, target_index).get("unlock_price_ink", -1)) == 0)
	t.check("save_free_no_wallet_change", store.wallet == wallet_before)

	var comic_story := store.story_by_id(COMIC_ID)
	var comic_chapters: Array = store.chapters_of(COMIC_ID)
	t.check("comic_save_has_chapters", comic_chapters.size() >= 1, str(comic_chapters.size()))
	if comic_chapters.is_empty():
		return
	var comic_target := int((comic_chapters[comic_chapters.size() - 1] as Dictionary).get("index", 1))
	var comic_other := 0
	for raw in comic_chapters:
		if int((raw as Dictionary).get("index", 0)) != comic_target:
			comic_other = int((raw as Dictionary).get("index", 0))
			break
	var comic_other_before := JSON.stringify(store.get_chapter(COMIC_ID, comic_other).duplicate(true)) if comic_other > 0 else ""
	var comic_draft := EDIT_TYPES.draft_for_chapter(comic_story, store.get_chapter(COMIC_ID, comic_target))
	comic_draft["title"] = "Chương tranh đã sửa"
	comic_draft["price_text"] = "9"
	comic_draft["unlock_price_ink"] = 9
	comic_draft["images"] = SAMPLES.chapter_comic_pages()
	var comic_result: Dictionary = EDIT_TYPES.save(store, COMIC_ID, comic_draft)
	t.check("comic_save_ok", bool(comic_result.get("ok", false)), str(comic_result))
	var saved_comic: Dictionary = store.get_chapter(COMIC_ID, comic_target)
	t.check("comic_save_format", str(saved_comic.get("format", "")) == CHAPTER_TYPES.COMIC, str(saved_comic.get("format", "")))
	t.check("comic_save_pages", (saved_comic.get("images", []) as Array).size() == 3, str((saved_comic.get("images", []) as Array).size()))
	t.check("comic_save_price", int(saved_comic.get("unlock_price_ink", -1)) == 9, str(saved_comic.get("unlock_price_ink", -1)))
	t.check("comic_save_title", str(saved_comic.get("title", "")) == "Chương tranh đã sửa", str(saved_comic.get("title", "")))
	if comic_other > 0:
		t.check("comic_save_other_untouched", JSON.stringify(store.get_chapter(COMIC_ID, comic_other).duplicate(true)) == comic_other_before)
	t.check("comic_save_no_wallet_change", store.wallet == wallet_before)


func _check_price_restore(t: TestRun) -> void:
	var store := InMemoryStore.new()
	var story := store.story_by_id(NOVEL_ID)
	t.check("price_restore_story", not story.is_empty())
	if story.is_empty():
		return
	var target := 2
	var chapters: Array = store.chapters_of(NOVEL_ID)
	t.check("price_restore_chapters", chapters.size() >= 2, str(chapters.size()))
	if chapters.size() < 2:
		return
	var before := {}
	for chapter in chapters:
		before[int(chapter.get("index", 0))] = JSON.stringify(chapter.duplicate(true))
	var snapshot := EDIT_TYPES.price_snapshot(store, NOVEL_ID, target)
	for chapter in chapters:
		if int(chapter.get("index", 0)) == target:
			continue
		chapter["price"] = 9999
		chapter["unlock_price_ink"] = 9999
		chapter["price_source"] = "chapter"
	store.get_chapter(NOVEL_ID, target)["unlock_price_ink"] = 5
	EDIT_TYPES.restore_prices(snapshot)
	t.check("price_restore_target_untouched", int(store.get_chapter(NOVEL_ID, target).get("unlock_price_ink", -1)) == 5)
	for chapter in store.chapters_of(NOVEL_ID):
		var index := int(chapter.get("index", 0))
		if index == target:
			continue
		t.check("price_restore_%d" % index, JSON.stringify(chapter.duplicate(true)) == str(before.get(index, "")))
	var live := InMemoryStore.new()
	var live_story := live.story_by_id(NOVEL_ID)
	var live_before := {}
	for chapter in live.chapters_of(NOVEL_ID):
		live_before[int(chapter.get("index", 0))] = JSON.stringify(chapter.duplicate(true))
	var live_snapshot := EDIT_TYPES.price_snapshot(live, NOVEL_ID, target)
	live.update_story(NOVEL_ID, {
		"price": 777,
		"default_chapter_price_leaf": 777,
		"free_chapters_count": int(live_story.get("free_chapters_count", 3))
	})
	EDIT_TYPES.restore_prices(live_snapshot)
	for chapter in live.chapters_of(NOVEL_ID):
		var index := int(chapter.get("index", 0))
		if index == target:
			continue
		t.check("price_restore_store_%d" % index, JSON.stringify(chapter.duplicate(true)) == str(live_before.get(index, "")))


func _check_strings(t: TestRun) -> void:
	t.check("strings_en_default", STRINGS.t("en", "Lựa chọn chương") == "Chapter to edit", STRINGS.t("en", "Lựa chọn chương"))
	t.check("strings_vi_keeps", STRINGS.t("vi", "Lựa chọn chương") == "Lựa chọn chương", STRINGS.t("vi", "Lựa chọn chương"))
	t.check("strings_other_defaults_en", STRINGS.t("ja", "Lựa chọn chương") != "Lựa chọn chương" and STRINGS.t("de", "Lựa chọn chương") != "Lựa chọn chương" and STRINGS.t("en", "Lựa chọn chương") == "Chapter to edit", "%s | %s" % [STRINGS.t("ja", "Lựa chọn chương"), STRINGS.t("de", "Lựa chọn chương")])
	t.check("strings_code_upper", STRINGS.code_or_default("VI") == "vi")
	t.check("strings_code_blank", STRINGS.code_or_default("") == "en")
	t.check("strings_warn_en", STRINGS.t("en", "Chuyển chương") == "Switch chapter")
	t.check("strings_unsaved_en", STRINGS.t("en", "Có thay đổi chưa lưu") == "Unsaved changes")
	t.check("strings_free_en", STRINGS.t("en", "Miễn phí") == "Free")
	var missing := _missing_string_keys()
	t.check("strings_complete", missing.is_empty(), str(missing))


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_source_wiring(t: TestRun) -> void:
	var studio := _read("res://scripts/mobile/m_studio.gd")
	t.check("studio_opens_edit_view", studio.contains("app.open_edit_story(story_id)"), "Quản lý must open the edit screen")
	t.check("studio_legacy_form_removed", not studio.contains("func _open_story_form"), "old sheet removed")
	t.check("studio_legacy_save_removed", not studio.contains("func _save_author_story"), "old sheet save removed")
	var components := _read("res://scripts/mobile/publish_story_components.gd")
	t.check("components_edit_panel", components.contains("_edit_save_panel"), "shared edit panel")
	var panel_body := ""
	var index := components.find("static func _edit_save_panel")
	if index >= 0:
		var rest := components.substr(index)
		var next_index := rest.find("static func ", 10)
		panel_body = rest if next_index < 0 else rest.substr(0, next_index)
	t.check("edit_panel_no_deposit_button", not panel_body.contains("Xuất bản & Ký quỹ"), "edit panel must not charge escrow")
	t.check("edit_panel_saves", panel_body.contains("Lưu thay đổi"), "edit panel save button")
	t.check("edit_panel_no_rekyquy", panel_body.contains("không đặt cọc lại"), "edit panel states no re-deposit")
	t.check("edit_panel_uses_screen_rows", panel_body.contains("edit_summary_rows"), "panel asks the screen for chapter rows")
	t.check("edit_panel_uses_screen_notice", panel_body.contains("fill_edit_notice"), "panel asks the screen for the notice")
	var edit_view := _read(EDIT_VIEW_PATH)
	t.check("edit_view_saves_selected_chapter", edit_view.contains("EDIT_TYPES.save("), "saves through the chapter store API")
	t.check("edit_view_no_first_chapter_overwrite", not edit_view.contains("_first_comic_chapter"), "no first-chapter rebuild")
	t.check("edit_view_no_legacy_saves", not edit_view.contains("func _save_novel") and not edit_view.contains("func _save_comic"), "legacy save branches removed")
	t.check("edit_view_no_register_comic", not edit_view.contains("register_comic"), "comic record rebuild removed")
	t.check("edit_view_no_escrow_charge", not edit_view.contains("publish_story("), "editing must not publish/charge again")
	t.check("edit_view_loads_story", edit_view.contains("ENGINE.draft_from_story"), "prefills draft from story")
	t.check("edit_view_selector", edit_view.contains("func select_chapter("), "chapter selector entry point")
	t.check("edit_view_confirms_switch", edit_view.contains("UI.confirm(") and edit_view.contains("func chapter_is_dirty("), "warns before switching with unsaved edits")
	t.check("edit_view_price_chip", edit_view.contains("func set_chapter_price("), "price can be changed freely")
	t.check("edit_view_gate", edit_view.contains("func edit_gate(") and edit_view.contains("GATE.evaluate("), "reported/deleted stories are blocked")
	t.check("edit_view_summary", edit_view.contains("func edit_summary_rows("), "chapter summary rows")
	t.check("edit_view_notice", edit_view.contains("func fill_edit_notice("), "save notice")
	t.check("edit_view_meta_before_chapter", edit_view.find("var meta_result := _save_story_meta()") < edit_view.find("EDIT_TYPES.save("), "story meta saved before the chapter")
	t.check("edit_view_price_snapshot", edit_view.contains("EDIT_TYPES.price_snapshot(") and edit_view.contains("EDIT_TYPES.restore_prices("), "other chapters keep their own prices")
	var app_root := _read("res://scripts/app.gd")
	t.check("edit_view_default_en", edit_view.contains("AppLanguage.code()") \
			and not edit_view.contains("ui_code") \
			and not edit_view.contains("AppLanguage.normalize") \
			and app_root.contains("AppLanguage.set_code(str(store.settings.get(\"app_language\", AppLanguage.DEFAULT_CODE)))") \
			and AppLanguage.DEFAULT_CODE == "en" and AppLanguage.normalize("") == "en", "UI language follows the global appLanguage (default en) synced from the store without a local helper")
	t.check("edit_view_language_switch", edit_view.contains("AppLanguage.set_code") and edit_view.contains("app_language"), "language follows Profile settings")
	t.check("edit_view_no_audio", not _has_audio(edit_view), "no audio wiring")
	t.check("edit_view_no_first_chapter_label", not edit_view.contains("Tiêu đề chương đầu"), "Mục 04 no longer edits a first chapter title")
	t.check("section_selector_label", _read(SECTION_PATH).contains("Lựa chọn chương"), "selector label")
	t.check("section_no_first_chapter_label", not _read(SECTION_PATH).contains("Tiêu đề chương đầu"), "first chapter title field removed")
	t.check("section_no_audio", not _has_audio(_read(SECTION_PATH)))
	t.check("types_no_audio", not _has_audio(_read(TYPES_PATH)))
	t.check("validate_no_audio_props", not _has_audio(_read(VALIDATE_PATH)))
	t.check("strings_no_audio", not _has_audio(_read(STRINGS_PATH)))
	t.check("types_uses_store_save", _read(TYPES_PATH).contains("store.publish_chapter("), "single chapter save")
	t.check("types_no_ink_mint", not _read(TYPES_PATH).contains("wallet"), "no wallet writes in the chapter types")
	t.check("section_calls_screen_selector", _read(SECTION_PATH).contains("screen.call(\"select_chapter\""), "chips switch chapters")
	t.check("section_no_language_chips", not _read(SECTION_PATH).contains("_chip(\"EN\"") and not _read(SECTION_PATH).contains("_chip(\"VI\""), "EN/VI chips removed from the chapter section")
	t.check("section_opens_picker", _read(SECTION_PATH).contains("PICKER.open("), "chapter section opens the searchable picker")
	var picker := _read(PICKER_PATH)
	t.check("picker_sheet_class", picker.contains("class_name ChapterPickerSheet"))
	t.check("picker_sheet_search", picker.contains("text_changed.connect") and picker.contains("LineEdit.new()"), "search field filters chapters")
	t.check("picker_sheet_no_audio", not _has_audio(picker))
	t.check("app_opens_edit_story", _read("res://scripts/app.gd").contains("func open_edit_story("))


func _missing_string_keys() -> Array:
	var files := [SECTION_PATH, EDIT_VIEW_PATH, TYPES_PATH, VALIDATE_PATH, PICKER_PATH]
	var call := RegEx.new()
	call.compile("_t\\(\"([^\"]+)\"\\)")
	var module := RegEx.new()
	module.compile("STRINGS\\.t\\(code, \"([^\"]+)\"\\)")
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
