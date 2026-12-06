extends RefCounted

## Smoke test cho Đăng Truyện Mới phân biệt định dạng (NOVEL vs COMIC).
## Chỉ dùng ví/stub trong bộ nhớ: không đọc/ghi user:// và không phát INK.

const ENGINE = preload("res://scripts/publish_story_engine.gd")
const STATE = preload("res://scripts/publish_story_state.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")
const SAMPLES := preload("res://tests/sample_drafts.gd")


class StubStore extends RefCounted:
	var stories: Array = []
	var chapters: Array = []
	var registered: Array = []
	var badge := false

	func story_by_id(id: String) -> Dictionary:
		for story in stories:
			if str((story as Dictionary).get("id", "")) == id:
				return story
		return {}

	func create_author_story(author: String, payload: Dictionary, publish_now: bool) -> Dictionary:
		var story := {
			"id": "c%d" % (stories.size() + 1),
			"slug": "truyen-moi-%d" % (stories.size() + 1),
			"title": str(payload.get("title", "")),
			"author": author,
			"author_pen_name": author,
			"genre": str(payload.get("primary_genre", "")),
			"primary_genre": str(payload.get("primary_genre", "")),
			"format": str(payload.get("format", "NOVEL")),
			"is_comic": bool(payload.get("is_comic", false)),
			"source_language": str(payload.get("source_language", "vi")),
			"free_count": int(payload.get("free_chapters_count", 3)),
			"free_chapters_count": int(payload.get("free_chapters_count", 3)),
			"price": int(payload.get("price", 0)),
			"default_chapter_price_leaf": float(payload.get("default_chapter_price_leaf", 8.0)),
			"synopsis": str(payload.get("synopsis", "")),
			"status": "Đang ra" if publish_now else "Bản nháp",
			"origin": str(payload.get("origin", PUBLISH_TYPES.ORIGINAL_CREATION)),
			"web2_source": (payload.get("web2_source", {}) as Dictionary).duplicate(true),
			"rights_confirmed": bool(payload.get("rights_confirmed", false)),
			"chapters": []
		}
		stories.append(story)
		return story

	func update_story(story_id: String, data: Dictionary) -> void:
		for i in range(stories.size()):
			if str((stories[i] as Dictionary).get("id", "")) != story_id:
				continue
			for key in data.keys():
				(stories[i] as Dictionary)[key] = data[key]
			return

	func add_chapter(story_id: String, title: String, body_text: String) -> Dictionary:
		var story := story_by_id(story_id)
		var index := chapters.size() + 1
		var price := 0 if index <= int(story.get("free_count", 0)) else int(story.get("price", 0))
		var chapter := {"story_id": story_id, "index": index, "title": title, "body": body_text, "price": price}
		chapters.append(chapter)
		for i in range(stories.size()):
			if str((stories[i] as Dictionary).get("id", "")) == story_id:
				var titles: Array = (stories[i] as Dictionary).get("chapters", [])
				titles.append(title)
				(stories[i] as Dictionary)["chapters"] = titles
		return chapter

	func register_comic(comic: Dictionary) -> bool:
		registered.append(comic.duplicate(true))
		stories.append(comic.duplicate(true))
		return true

	func author_badge_active() -> bool:
		return badge

	func activate_story_author_badge() -> Dictionary:
		var was := badge
		badge = true
		return {"ok": true, "already_active": was}

	func author_account_id(_name: String) -> String:
		return "author_havu"


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_catalog(out)
	_check_novel_rules(out)
	_check_web2_rules(out)
	_check_comic_rules(out)
	_check_escrow_preview(out)
	_check_publish_novel(out)
	_check_publish_comic(out)
	_check_blocks(out)
	_check_cover_ratio(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out



func _check_cover_ratio(out: Dictionary) -> void:
	_check(out, "cover_ok_1080x1620", bool(ENGINE.cover_check(1080.0, 1620.0).get("ok", false)))
	_check(out, "cover_ratio_square_blocked", str(ENGINE.cover_check(1080.0, 1080.0).get("code", "")) == "cover_ratio")
	_check(out, "cover_ratio_landscape_blocked", str(ENGINE.cover_check(1920.0, 1080.0).get("code", "")) == "cover_ratio")
	_check(out, "cover_size_too_small", str(ENGINE.cover_check(320.0, 480.0).get("code", "")) == "cover_size")
	_check(out, "cover_label_16_9", ENGINE.cover_ratio_label(1920.0, 1080.0) == "16:9")
	_check(out, "cover_label_square", ENGINE.cover_ratio_label(1080.0, 1080.0) == "1:1")
	var exact := ENGINE.cover_resolve(1080.0, 1620.0)
	_check(out, "cover_resolve_exact_ok", bool(exact.get("ok", false)) and not bool(exact.get("cropped", false)))
	var near := ENGINE.cover_resolve(1080.0, 1440.0)
	_check(out, "cover_resolve_near_cropped", bool(near.get("ok", false)) and bool(near.get("cropped", false)) and str(near.get("ratio", "")) == "3:4")
	var far := ENGINE.cover_resolve(1920.0, 1080.0)
	_check(out, "cover_resolve_far_blocked", not bool(far.get("ok", false)) and str(far.get("code", "")) == "cover_ratio")
	var wide := Image.create(1600, 900, false, Image.FORMAT_RGB8)
	var wide_cropped: Image = ENGINE.crop_to_cover_ratio(wide)
	_check(out, "cover_crop_wide", wide_cropped.get_width() == 600 and wide_cropped.get_height() == 900, "%dx%d" % [wide_cropped.get_width(), wide_cropped.get_height()])
	var tall := Image.create(600, 1200, false, Image.FORMAT_RGB8)
	var tall_cropped: Image = ENGINE.crop_to_cover_ratio(tall)
	_check(out, "cover_crop_tall", tall_cropped.get_width() == 600 and tall_cropped.get_height() == 900, "%dx%d" % [tall_cropped.get_width(), tall_cropped.get_height()])
	_check(out, "cover_crop_is_2_3", ENGINE.cover_ratio_ok(float(wide_cropped.get_width()), float(wide_cropped.get_height())))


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


func _wallet(amount: float) -> WalletState:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = snappedf(amount, 0.01)
	wallet.locked_leaf = 0.0
	wallet.review_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _state(store: StubStore, wallet: WalletState) -> PublishStoryState:
	var state := PublishStoryState.new()
	var publisher := AuthorPublishState.new(wallet, store, null)
	state.initialize(store, wallet, publisher, "Hạ Vũ")
	return state


func _ready_novel() -> Dictionary:
	var draft := SAMPLES.publish_novel_draft()
	draft["rights_confirmed"] = true
	return draft


func _ready_comic() -> Dictionary:
	var draft := SAMPLES.publish_comic_draft()
	draft["rights_confirmed"] = true
	return draft


func _valid_source() -> Dictionary:
	return {
		"platform": "Wattpad",
		"url": "https://www.wattpad.com/story/948271-nguoi-giu-den-bien",
		"original_author": "Lam Vũ",
		"rights_status": str(PUBLISH_TYPES.WEB2_RIGHTS_STATUSES[0]),
		"transparency_note": "Chỉ đăng lại chương 1–12; chương sau cập nhật theo lịch tác giả gốc."
	}


# ---------------------------------------------------------------- danh mục & mẫu

func _check_catalog(out: Dictionary) -> void:
	_check(out, "genres_eight", ENGINE.GENRES.size() == 8, ENGINE.GENRES)
	_check(out, "genre_first", ENGINE.GENRES[0] == "Tiên Hiệp / Huyền Huyễn")
	_check(out, "genre_last", ENGINE.GENRES[7] == "Hài Hước / Đời Vui")
	_check(out, "format_labels", ENGINE.format_label(ENGINE.NOVEL) == "Truyện chữ" and ENGINE.format_label(ENGINE.COMIC) == "Truyện tranh")
	_check(out, "origin_labels", ENGINE.origin_label(ENGINE.ORIGINAL) == "Tự sáng tác" and ENGINE.origin_label(ENGINE.WEB2) == "Nguồn Web2")
	var novel := SAMPLES.publish_novel_draft()
	_check(out, "sample_novel_complete", str(novel.get("title", "")).length() >= 3 and str(novel.get("synopsis", "")).length() >= 50 and str(novel.get("chapter_body", "")).length() >= ENGINE.MIN_CHAPTER_CHARS)
	_check(out, "sample_novel_pricing", int(novel.get("free_chapters_count", -1)) == 3 and int(novel.get("chapter_price_ink", -1)) == 8, novel.get("free_chapters_count"))
	var comic := SAMPLES.publish_comic_draft()
	_check(out, "sample_comic_twelve", (comic.get("comic_images", []) as Array).size() == 12)
	_check(out, "sample_comic_pricing", int(comic.get("free_chapters_count", -1)) == 1 and int(comic.get("chapter_price_ink", -1)) == 6, comic.get("chapter_price_ink"))
	_check(out, "sample_no_translation_challenge", not novel.has("challenge_text") and not comic.has("test_image_ids") and not novel.has("test_image_ids"))
	_check(out, "sample_comic_spec_ok", bool(ENGINE.validate_comic(comic).get("ok", false)))
	_check(out, "economy_text", ENGINE.ECONOMY_NOTE.contains("100 INK = 1 Pi"))


# ---------------------------------------------------------------- truyện chữ

func _check_novel_rules(out: Dictionary) -> void:
	var draft := _ready_novel()
	_check(out, "novel_sample_valid", bool(ENGINE.validate(draft, 5000.0).get("ok", false)), ENGINE.validate(draft, 5000.0))

	var short_title := draft.duplicate(true)
	short_title["title"] = "AB"
	_check(out, "novel_title_short", str(ENGINE.validate(short_title, 5000.0).get("code", "")) == "title")

	var short_synopsis := draft.duplicate(true)
	short_synopsis["synopsis"] = "Quá ngắn."
	_check(out, "novel_synopsis_short", str(ENGINE.validate(short_synopsis, 5000.0).get("code", "")) == "synopsis")

	var bad_genre := draft.duplicate(true)
	bad_genre["genre"] = "Thể loại tự do"
	_check(out, "novel_genre_locked", str(ENGINE.validate(bad_genre, 5000.0).get("code", "")) == "genre")

	var no_rights := draft.duplicate(true)
	no_rights["rights_confirmed"] = false
	_check(out, "novel_rights_required", str(ENGINE.validate(no_rights, 5000.0).get("code", "")) == "rights")

	var poor := draft.duplicate(true)
	_check(out, "novel_balance_required", str(ENGINE.validate(poor, 999.0).get("code", "")) == "insufficient_balance")
	_check(out, "novel_balance_exact", bool(ENGINE.validate(poor, 1000.0).get("ok", false)))

	var short_chapter := draft.duplicate(true)
	short_chapter["chapter_body"] = "Chương quá ngắn."
	_check(out, "novel_chapter_min", str(ENGINE.validate(short_chapter, 5000.0).get("code", "")) == "chapter_body")

	var negative_free := draft.duplicate(true)
	negative_free["free_chapters_count"] = -1
	_check(out, "novel_negative_free_blocked", str(ENGINE.validate(negative_free, 5000.0).get("code", "")) == "free_chapters")

	var negative_price := draft.duplicate(true)
	negative_price["chapter_price_ink"] = -5
	_check(out, "novel_negative_price_blocked", str(ENGINE.validate(negative_price, 5000.0).get("code", "")) == "chapter_price")

	var free_zero := draft.duplicate(true)
	free_zero["free_chapters_count"] = 0
	free_zero["chapter_price_ink"] = 18
	_check(out, "novel_free_zero_valid", bool(ENGINE.validate(free_zero, 5000.0).get("ok", false)), ENGINE.validate(free_zero, 5000.0))

	var payload := ENGINE.novel_payload(draft, "Hạ Vũ")
	_check(out, "novel_payload_no_split", not payload.has("open_for_translation") and not payload.has("author_pct") and not payload.has("translator_pct"))
	_check(out, "novel_payload_pricing", int(payload.get("free_chapters_count", -1)) == 3 and int(payload.get("default_chapter_price_leaf", -1)) == 8 and int(payload.get("price", -1)) == 8, payload)
	_check(out, "novel_payload_no_translation_challenge", not payload.has("translation_challenge") and not payload.has("challenge_text"))
	var lang_draft := draft.duplicate(true)
	lang_draft["source_language"] = "zh"
	_check(out, "source_language_default_vi", str(ENGINE.empty_draft(ENGINE.NOVEL).get("source_language", "")) == "vi")
	_check(out, "novel_payload_source_language", str(ENGINE.novel_payload(lang_draft, "author").get("source_language", "")) == "zh")
	_check(out, "source_language_normalised", ENGINE.source_language({"source_language": " KO "}) == "ko")
	_check(out, "draft_from_story_keeps_language", str(ENGINE.draft_from_story({"title": "S", "source_language": "ja"}).get("source_language", "")) == "ja")

	var cover_draft := draft.duplicate(true)
	cover_draft["cover_preset_id"] = "night"
	cover_draft["cover_url"] = "user://author_covers/cover_9.png"
	var cover_payload := ENGINE.novel_payload(cover_draft, "Hạ Vũ")
	_check(out, "novel_payload_cover", str(cover_payload.get("cover_preset_id", "")) == "night" and str(cover_payload.get("cover_url", "")) == "user://author_covers/cover_9.png", cover_payload.get("cover_url", ""))
	_check(out, "cover_label_custom", ENGINE.cover_label(cover_draft) == "Ảnh tải lên", ENGINE.cover_label(cover_draft))
	_check(out, "cover_label_preset", ENGINE.cover_label(draft) == "Bìa mẫu · Bến sương", ENGINE.cover_label(draft))
	var summary: Array = ENGINE.summary_rows(draft)
	var has_cover_row := false
	for row in summary:
		if str((row as Array)[0]) == "Ảnh bìa":
			has_cover_row = true
	_check(out, "summary_cover_row", has_cover_row)


# ---------------------------------------------------------------- nguồn Web2

func _check_web2_rules(out: Dictionary) -> void:
	var draft := _ready_novel()
	draft["origin"] = ENGINE.WEB2
	draft["web2"] = _valid_source()
	_check(out, "web2_valid", bool(ENGINE.validate(draft, 5000.0).get("ok", false)), ENGINE.validate(draft, 5000.0))

	var no_url := draft.duplicate(true)
	(no_url["web2"] as Dictionary)["url"] = ""
	_check(out, "web2_url_required", str(ENGINE.validate(no_url, 5000.0).get("code", "")) == "web2_source")

	var no_author := draft.duplicate(true)
	(no_author["web2"] as Dictionary)["original_author"] = ""
	_check(out, "web2_author_required", str(ENGINE.validate(no_author, 5000.0).get("code", "")) == "web2_source")

	var bad_url := draft.duplicate(true)
	(bad_url["web2"] as Dictionary)["url"] = "khong-phai-link"
	_check(out, "web2_bad_url", str(ENGINE.validate(bad_url, 5000.0).get("code", "")) == "web2_source")

	var original := _ready_novel()
	original["web2"] = {"platform": "", "url": "", "original_author": "", "rights_status": "", "transparency_note": ""}
	_check(out, "original_ignores_web2", bool(ENGINE.validate(original, 5000.0).get("ok", false)))


# ---------------------------------------------------------------- truyện tranh

func _check_comic_rules(out: Dictionary) -> void:
	var draft := _ready_comic()
	_check(out, "comic_sample_valid", bool(ENGINE.validate(draft, 5000.0).get("ok", false)), ENGINE.validate(draft, 5000.0))

	var bad := draft.duplicate(true)
	var images: Array = (bad["comic_images"] as Array).duplicate(true)
	images.append({"id": "bad-1", "label": "Trang lỗi", "width": 640, "height": 960, "size_kb": 180.0, "format": "JPG"})
	bad["comic_images"] = images
	var bad_check := ENGINE.validate(bad, 5000.0)
	_check(out, "comic_bad_image_blocked", str(bad_check.get("code", "")) == "image_spec" and str(bad_check.get("message", "")).contains("640"), bad_check)

	var fixed := bad.duplicate(true)
	var fixed_images: Array = []
	for raw in fixed.get("comic_images", []):
		var image: Dictionary = (raw as Dictionary).duplicate(true)
		if not bool(COMIC_ENGINE.validate_image(image).get("ok", false)):
			image["width"] = 1080
			image["height"] = 1620
			image["size_kb"] = 2200.0
			image["format"] = "PNG"
		fixed_images.append(image)
	fixed["comic_images"] = fixed_images
	_check(out, "comic_fixed_passes", bool(ENGINE.validate(fixed, 5000.0).get("ok", false)))

	draft["cover_preset_id"] = "ember"
	draft["cover_url"] = "user://author_covers/cover_12.png"
	var record := ENGINE.comic_record("c9", draft, "Hạ Vũ", "author_havu")
	_check(out, "comic_record_cover", str(record.get("cover_preset_id", "")) == "ember" and str(record.get("cover_url", "")) == "user://author_covers/cover_12.png", record.get("cover_url", ""))
	_check(out, "comic_record_images", int((record.get("chapters", [])[0] as Dictionary).get("images", []).size()) == 12)
	_check(out, "comic_record_no_split", not record.has("open_for_translation") and not record.has("author_pct") and not record.has("translator_pct"))
	_check(out, "comic_record_format", str(record.get("format", "")) == ENGINE.COMIC and str(record.get("origin", "")) == ENGINE.ORIGINAL)
	var free_one_record := ENGINE.comic_record("c10", draft, "Hạ Vũ", "author_havu")
	_check(out, "comic_record_first_free", int((free_one_record.get("chapters", [])[0] as Dictionary).get("price", -1)) == 0 and int(free_one_record.get("free_count", -1)) == 1)
	var free_zero := draft.duplicate(true)
	free_zero["free_chapters_count"] = 0
	free_zero["chapter_price_ink"] = 18
	var free_zero_record := ENGINE.comic_record("c11", free_zero, "Hạ Vũ", "author_havu")
	_check(out, "comic_record_first_paid", int((free_zero_record.get("chapters", [])[0] as Dictionary).get("price", -1)) == 18 and int(free_zero_record.get("free_count", -1)) == 0 and int(free_zero_record.get("price", -1)) == 18, free_zero_record.get("chapters", []))
	_check(out, "comic_record_no_translation_challenge", not record.has("translation_challenge") and not free_zero_record.has("translation_challenge"))
	var lang_comic := draft.duplicate(true)
	lang_comic["source_language"] = "zh"
	_check(out, "comic_record_source_language", str(ENGINE.comic_record("c12", lang_comic, "author", "author_1").get("source_language", "")) == "zh")


# ---------------------------------------------------------------- ký quỹ

func _check_escrow_preview(out: Dictionary) -> void:
	var preview := ENGINE.escrow_preview(5000.0, 1764000000)
	_check(out, "escrow_after", is_equal_approx(float(preview.get("after_ink", 0.0)), 4000.0))
	_check(out, "escrow_pi", is_equal_approx(float(preview.get("deposit_pi", 0.0)), 10.0))
	_check(out, "escrow_days", int(preview.get("days", 0)) == 90)
	_check(out, "escrow_due", int(preview.get("due_at", 0)) == 1764000000 + 90 * 86400)
	var poor := ENGINE.escrow_preview(600.0)
	_check(out, "escrow_shortfall", is_equal_approx(float(poor.get("shortfall_ink", 0.0)), 400.0))


# ---------------------------------------------------------------- xuất bản thật trong ví tạm

func _check_publish_novel(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(5000.0)
	var state := _state(store, wallet)
	var draft := _ready_novel()
	var result := state.publish(draft)
	_check(out, "novel_publish_ok", bool(result.get("ok", false)), result)
	_check(out, "novel_available_4000", is_equal_approx(wallet.available_leaf, 4000.0), wallet.available_leaf)
	_check(out, "novel_escrow_locked_1000", is_equal_approx(wallet.story_escrow_locked_leaf, 1000.0), wallet.story_escrow_locked_leaf)
	_check(out, "novel_no_mint", is_equal_approx(wallet.available_leaf + wallet.story_escrow_locked_leaf, 5000.0))
	_check(out, "novel_badge_on", store.author_badge_active())
	_check(out, "novel_escrow_status", str((wallet.story_escrows[0] as Dictionary).get("status", "")) == PUBLISH_TYPES.STATUS_SAFE)
	_check(out, "novel_ledger_entry", wallet.ledger.size() > 0 and is_equal_approx(float((wallet.ledger[0] as Dictionary).get("change", 0.0)), -1000.0))
	var story: Dictionary = result.get("story", {})
	_check(out, "novel_story_published", str(story.get("status", "")) == "Đang ra")
	_check(out, "novel_story_format", str(story.get("format", "")) == ENGINE.NOVEL)
	_check(out, "novel_story_genre", str(story.get("genre", "")) == "Đô Thị / Đời Thường")
	var saved_story: Dictionary = store.story_by_id(str(result.get("story_id", "")))
	_check(out, "novel_no_translation_challenge", not saved_story.has("translation_challenge"))
	_check(out, "novel_story_pricing_saved", int(saved_story.get("free_chapters_count", -1)) == 3 and int(saved_story.get("default_chapter_price_leaf", -1)) == 8 and int(saved_story.get("price", -1)) == 8, saved_story)
	_check(out, "novel_chapter_saved", store.chapters.size() == 1 and str((store.chapters[0] as Dictionary).get("title", "")).length() > 3 and int((store.chapters[0] as Dictionary).get("price", -1)) == 0)
	var lang_store := StubStore.new()
	var lang_draft := _ready_novel()
	lang_draft["source_language"] = "zh"
	var lang_result := _state(lang_store, _wallet(5000.0)).publish(lang_draft)
	_check(out, "novel_publish_source_language", bool(lang_result.get("ok", false)) and str((lang_result.get("story", {}) as Dictionary).get("source_language", "")) == "zh", lang_result)
	var paid_store := StubStore.new()
	var paid_wallet := _wallet(5000.0)
	var paid_draft := _ready_novel()
	paid_draft["free_chapters_count"] = 0
	paid_draft["chapter_price_ink"] = 18
	var paid_result := _state(paid_store, paid_wallet).publish(paid_draft)
	_check(out, "novel_first_paid_when_free_zero", bool(paid_result.get("ok", false)) and paid_store.chapters.size() == 1 and int((paid_store.chapters[0] as Dictionary).get("price", -1)) == 18, paid_result)
	_check(out, "novel_first_paid_locked_balance", is_equal_approx(paid_wallet.available_leaf, 4000.0) and is_equal_approx(paid_wallet.story_escrow_locked_leaf, 1000.0))
	var again := AuthorPublishState.new(wallet, store, null).publish_story(store.story_by_id(str(result.get("story_id", ""))), {})
	_check(out, "novel_no_double_charge", bool(again.get("ok", false)) and bool(again.get("already_funded", false)) and is_equal_approx(wallet.available_leaf, 4000.0))
	var locked := draft.duplicate(true)
	locked["published"] = {"story_id": "c1"}
	_check(out, "format_locked_after_publish", ENGINE.format_locked(locked) and str(ENGINE.validate(locked, 5000.0).get("code", "")) == "format_locked")
	_check(out, "format_switch_blocked", str((ENGINE.with_format(locked, ENGINE.COMIC) as Dictionary).get("format", "")) == ENGINE.NOVEL)


func _check_publish_comic(out: Dictionary) -> void:
	var store := StubStore.new()
	var wallet := _wallet(5000.0)
	var state := _state(store, wallet)
	var draft := _ready_comic()
	var result := state.publish(draft)
	_check(out, "comic_publish_ok", bool(result.get("ok", false)), result)
	_check(out, "comic_available_4000", is_equal_approx(wallet.available_leaf, 4000.0), wallet.available_leaf)
	_check(out, "comic_no_mint", is_equal_approx(wallet.available_leaf + wallet.story_escrow_locked_leaf, 5000.0))
	_check(out, "comic_registered_once", store.registered.size() == 1)
	var record: Dictionary = store.registered[0] if store.registered.size() > 0 else {}
	_check(out, "comic_registered_format", str(record.get("format", "")) == ENGINE.COMIC)
	_check(out, "comic_registered_images", int((record.get("chapters", [])[0] as Dictionary).get("images", []).size()) == 12)
	var comic_chapter: Dictionary = (record.get("chapters", []) as Array)[0] if not (record.get("chapters", []) as Array).is_empty() else {}
	_check(out, "comic_chapter_first_free", int(comic_chapter.get("price", -1)) == 0 and int(record.get("free_count", -1)) == 1)
	_check(out, "comic_price_saved", is_equal_approx(float(record.get("default_chapter_price_leaf", -1.0)), 6.0) and int(record.get("price", -1)) == 6)
	_check(out, "comic_no_translation_challenge", not record.has("translation_challenge"))
	_check(out, "comic_story_id", str(result.get("story_id", "")) == "c1" and not store.story_by_id("c1").is_empty())


func _check_blocks(out: Dictionary) -> void:
	var neg_store := StubStore.new()
	var neg_wallet := _wallet(5000.0)
	var neg := _ready_novel()
	neg["chapter_price_ink"] = -1
	var neg_result := _state(neg_store, neg_wallet).publish(neg)
	_check(out, "novel_negative_price_no_charge", not bool(neg_result.get("ok", false)) and str(neg_result.get("code", "")) == "chapter_price" and is_equal_approx(neg_wallet.available_leaf, 5000.0) and neg_store.stories.is_empty())

	var neg_free_store := StubStore.new()
	var neg_free_wallet := _wallet(5000.0)
	var neg_free := _ready_novel()
	neg_free["free_chapters_count"] = -1
	var neg_free_result := _state(neg_free_store, neg_free_wallet).publish(neg_free)
	_check(out, "novel_negative_free_no_charge", not bool(neg_free_result.get("ok", false)) and str(neg_free_result.get("code", "")) == "free_chapters" and is_equal_approx(neg_free_wallet.available_leaf, 5000.0) and neg_free_store.stories.is_empty())

	var bad_store := StubStore.new()
	var bad_wallet := _wallet(5000.0)
	var bad := _ready_comic()
	var images: Array = (bad["comic_images"] as Array).duplicate(true)
	images.append({"id": "bad-1", "label": "Trang lỗi", "width": 640, "height": 960, "size_kb": 180.0, "format": "JPG"})
	bad["comic_images"] = images
	var bad_result := _state(bad_store, bad_wallet).publish(bad)
	_check(out, "comic_bad_no_charge", not bool(bad_result.get("ok", false)) and str(bad_result.get("code", "")) == "image_spec" and is_equal_approx(bad_wallet.available_leaf, 5000.0))

	var web2_store := StubStore.new()
	var web2_wallet := _wallet(5000.0)
	var web2 := _ready_novel()
	web2["origin"] = ENGINE.WEB2
	web2["web2"] = {"platform": "Wattpad", "url": "", "original_author": "Lam Vũ", "rights_status": str(PUBLISH_TYPES.WEB2_RIGHTS_STATUSES[0]), "transparency_note": ""}
	var web2_result := _state(web2_store, web2_wallet).publish(web2)
	_check(out, "web2_block_no_charge", not bool(web2_result.get("ok", false)) and str(web2_result.get("code", "")) == "web2_source" and is_equal_approx(web2_wallet.available_leaf, 5000.0))

	var poor_store := StubStore.new()
	var poor_wallet := _wallet(600.0)
	var poor_result := _state(poor_store, poor_wallet).publish(_ready_novel())
	_check(out, "balance_block_no_charge", not bool(poor_result.get("ok", false)) and str(poor_result.get("code", "")) == "insufficient_balance" and is_equal_approx(poor_wallet.available_leaf, 600.0) and poor_store.stories.is_empty())
