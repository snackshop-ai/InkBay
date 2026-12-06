extends RefCounted

## Kiểm thử cơ chế phân hệ truyện tranh: chuẩn kích thước ảnh, bài test đúng 10 ảnh,
## chặn tuyệt đối tự dịch, cọc 200 INK, khóa 1 dịch giả/ngôn ngữ, hàng chờ 30 ngày
## hoàn đủ 200 INK, chia quỹ vi phạm 20% / 80% và kinh tế khép kín 100 INK = 1 Pi.
## Dùng stub trong bộ nhớ: không đọc/ghi user:// và không phát sinh INK.

const ENGINE = preload("res://scripts/comic_engine.gd")
const TYPES = preload("res://scripts/comic_types.gd")
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")
const FIXTURE = preload("res://tests/comic_demo_fixture.gd")


class StubStore extends RefCounted:
	const T = preload("res://scripts/comic_types.gd")

	var tokens := {"PI": 12.5}
	var creator_author := "Hạ Vũ"
	var translator := {"profile": {}, "translator_contracts": []}
	var stories: Array = []
	var comics_data: Array = []
	var upload_demo: Array = []
	var spec: Dictionary = {}
	var registered: Array = []
	var saves := 0
	var author_badge := false
	var read_stats_data: Dictionary = {}
	var save_calls := 0
	var simulation_mode := false
	var simulation_user_profiles: Dictionary = {}
	var simulation_active_profile := ""
	var cert_pairs: Array = ["en-vi"]

	func _init() -> void:
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/comics.json"))
		if typeof(raw) == TYPE_DICTIONARY:
			var raw_spec: Variant = (raw as Dictionary).get("image_spec", {})
			if typeof(raw_spec) == TYPE_DICTIONARY:
				spec = (raw_spec as Dictionary).duplicate(true)
		# Ứng dụng thật không còn dữ liệu mẫu; comic dùng fixture riêng của test.
		comics_data = FIXTURE.comics()
		upload_demo = FIXTURE.upload_demo()
		stories = comics_data.duplicate()
		stories.append({
			"id": "novel1", "slug": "truyen-chu", "title": "Truyện chữ đối chiếu", "author": "Đỗ Nam",
			"status": "Đang ra", "reads": 1200, "origin": "ORIGINAL_CREATION", "format": "NOVEL"
		})

	func comics() -> Array:
		var out: Array = comics_data.duplicate()
		out.append_array(registered)
		return out

	func comic_by_id(id: String) -> Dictionary:
		for comic in comics():
			if str(comic.get("id", "")) == id:
				return comic
		return {}

	func comic_by_slug(slug: String) -> Dictionary:
		for comic in comics():
			if str(comic.get("slug", "")) == slug:
				return comic
		return {}

	func register_comic(comic: Dictionary) -> bool:
		registered.append(comic)
		stories.append(comic)
		return true

	func comic_upload_demo() -> Array:
		return upload_demo.duplicate(true)

	func comic_image_spec() -> Dictionary:
		var merged: Dictionary = T.SPEC.duplicate(true)
		for key in spec.keys():
			merged[key] = spec[key]
		return merged

	func active_cert_pairs() -> Array:
		return cert_pairs.duplicate()

	func translator_viewer_identity() -> Dictionary:
		return {"author": creator_author, "author_id": "author_havu"}

	func author_account_id(name: String) -> String:
		return "author_havu" if name == creator_author else "author_other"

	func activate_story_author_badge() -> void:
		author_badge = true

	func get_chapter(story_id: String, index: int) -> Dictionary:
		for chapter in comic_by_id(story_id).get("chapters", []):
			if int(chapter.get("index", 0)) == index:
				return chapter
		return {}

	func story_by_id(id: String) -> Dictionary:
		for story in stories:
			if str(story.get("id", "")) == id:
				return story
		return {}

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"}]
		if story_id == "c1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
		return out

	func save_read_stats() -> void:
		save_calls += 1

	func _save() -> void:
		saves += 1


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_contracts(out)
	_check_image_spec(out)
	_check_test_selection(out)
	_check_publish_rules(out)
	_check_application_rules(out)
	_check_state_flow(out)
	_check_real_forfeit(out)
	_check_publish_state(out)
	_check_read_stats(out)
	_check_economy(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out
func _check_contracts(out: Dictionary) -> void:
	_check(out, "deposit_1000_ink_90_days", is_equal_approx(TYPES.STORY_DEPOSIT_INK, 1000.0) and TYPES.STORY_DEPOSIT_DAYS == 90)
	_check(out, "deposit_is_10_pi", is_equal_approx(TYPES.ink_to_pi(TYPES.STORY_DEPOSIT_INK), 10.0))
	_check(out, "stake_200_ink_2_pi", is_equal_approx(TYPES.APPLICANT_STAKE_INK, 200.0) and is_equal_approx(TYPES.ink_to_pi(200.0), 2.0))
	_check(out, "waitlist_30_days", TYPES.WAITLIST_DAYS == 30 and TYPES.WAITLIST_SECONDS == 30 * 86400)
	_check(out, "test_exactly_10_images", TYPES.TEST_IMAGE_COUNT == 10)
	_check(out, "violation_pool_1100", is_equal_approx(TYPES.VIOLATION_POOL_INK, 1100.0))
	_check(out, "deposits_20_and_100", is_equal_approx(TYPES.REPORT_DEPOSIT_INK, 20.0) and is_equal_approx(TYPES.APPEAL_DEPOSIT_INK, 100.0))
	_check(out, "revenue_lock_90_days", TYPES.UNLOCK_REVENUE_LOCK_DAYS == 90)
	_check(out, "economy_note_no_bonus", TYPES.ECONOMY_NOTE.contains("không phát sinh INK thưởng"))
	_check(out, "self_message_exact", TYPES.SELF_TRANSLATION_MESSAGE == "Không thể đăng ký làm dịch giả cho chính bộ truyện tranh của mình.")


func _img(width: int, height: int, size_kb: float, format: String = "JPG") -> Dictionary:
	return {"id": "i-%dx%d" % [width, height], "label": "Trang thử", "width": width, "height": height, "size_kb": size_kb, "format": format}


func _check_image_spec(out: Dictionary) -> void:
	var good: Dictionary = ENGINE.validate_image(_img(1080, 1620, 2380.0))
	_check(out, "spec_good_ok", bool(good.get("ok", false)))
	_check(out, "spec_good_summary", str(good.get("summary", "")) == "1080×1620 · 2.380 KB · JPG")
	var narrow: Dictionary = ENGINE.validate_image(_img(720, 1280, 900.0))
	_check(out, "spec_720_fails", not bool(narrow.get("ok", true)))
	_check(out, "spec_720_message_names_size", str(narrow.get("message", "")).contains("720×1280") and str(narrow.get("message", "")).contains("800px"))
	var short: Dictionary = ENGINE.validate_image(_img(900, 900, 600.0))
	_check(out, "spec_short_height_fails", not bool(short.get("ok_height", true)))
	var heavy: Dictionary = ENGINE.validate_image(_img(1080, 1620, 5120.0))
	_check(out, "spec_over_4096kb_fails", not bool(heavy.get("ok_size", true)) and str(heavy.get("message", "")).contains("dung lượng"))
	var gif: Dictionary = ENGINE.validate_image(_img(1080, 1620, 900.0, "GIF"))
	_check(out, "spec_gif_format_fails", not bool(gif.get("ok_format", true)))
	var unset: Dictionary = ENGINE.validate_image(_img(1080, 1620, 0.0))
	_check(out, "spec_missing_size_fails", not bool(unset.get("ok_size", true)))
	var bad_set: Dictionary = ENGINE.validate_images([_img(1080, 1620, 2000.0), _img(720, 1280, 900.0)])
	_check(out, "spec_set_bad_label", str(bad_set.get("label", "")) == "Không đạt chuẩn kích thước")
	_check(out, "spec_set_bad_counts", int(bad_set.get("failed_count", 0)) == 1 and int(bad_set.get("passed_count", 0)) == 1)
	var good_set: Dictionary = ENGINE.validate_images([_img(1080, 1620, 2000.0), _img(1080, 1440, 1800.0, "WEBP")])
	_check(out, "spec_set_good_label", str(good_set.get("label", "")) == "Đạt chuẩn kích thước" and bool(good_set.get("ok", false)))
	_check(out, "spec_width_min_is_800", int(TYPES.SPEC.get("min_width", 0)) == 800 and int(TYPES.SPEC.get("target_width", 0)) == 1080)


func _chapter_ids(store: StubStore, story_id: String, chapter_index: int) -> Array:
	var ids: Array = []
	for image in store.get_chapter(story_id, chapter_index).get("images", []):
		ids.append(str(image.get("id", "")))
	return ids


func _check_test_selection(out: Dictionary) -> void:
	var store := StubStore.new()
	var ids := _chapter_ids(store, "c1", 1)
	_check(out, "c1_chapter_has_enough_images", ids.size() >= 11)
	var ten: Dictionary = ENGINE.validate_test_selection(store.get_chapter("c1", 1).get("images", []), ids.slice(0, 10))
	_check(out, "select_10_ok", bool(ten.get("ok", false)) and str(ten.get("progress_label", "")) == "10/10")
	var nine: Dictionary = ENGINE.validate_test_selection(store.get_chapter("c1", 1).get("images", []), ids.slice(0, 9))
	_check(out, "select_9_blocked", not bool(nine.get("ok", true)) and str(nine.get("message", "")).contains("thiếu 1 ảnh"))
	var eleven: Dictionary = ENGINE.validate_test_selection(store.get_chapter("c1", 1).get("images", []), ids.slice(0, 11))
	_check(out, "select_11_blocked", not bool(eleven.get("ok", true)) and int(eleven.get("count", 0)) == 11)
	var foreign := ids.slice(0, 9)
	foreign.append(_chapter_ids(store, "c2", 1)[0])
	var mixed: Dictionary = ENGINE.validate_test_selection(store.get_chapter("c1", 1).get("images", []), foreign)
	_check(out, "select_foreign_image_blocked", not bool(mixed.get("ok", true)) and int(mixed.get("missing_from_chapter", []).size()) == 1)
	var duplicated := ids.slice(0, 10)
	duplicated.append(ids[0])
	var dup: Dictionary = ENGINE.validate_test_selection(store.get_chapter("c1", 1).get("images", []), duplicated)
	_check(out, "select_duplicate_collapses", int(dup.get("count", 0)) == 10 and bool(dup.get("ok", false)))
	var picked: Array = []
	var pool := _chapter_ids(store, "c1", 2)
	for id in pool:
		picked = ENGINE.toggle_selection(picked, id)
	_check(out, "toggle_caps_at_10", picked.size() == 10)
	_check(out, "toggle_removes_existing", ENGINE.toggle_selection(picked, picked[0]).size() == 9)


func _draft(images: Array, overrides: Dictionary = {}) -> Dictionary:
	var draft := {
		"title": "Chợ Đêm Vỉa Hè · Tập mới",
		"synopsis": "Tập mới của Chợ Đêm Vỉa Hè: bàn số bảy đón thêm một vị khách lạ và câu chuyện về tô mì cuối ngày bắt đầu.",
		"origin": PUBLISH_TYPES.ORIGINAL_CREATION,
		"web2_source": {},
		"rights_confirmed": true,
		"chapter_images": images
	}
	for key in overrides.keys():
		draft[key] = overrides[key]
	return draft


func _check_publish_rules(out: Dictionary) -> void:
	var images: Array = [_img(1080, 1620, 2000.0), _img(1080, 1440, 1800.0, "PNG")]
	var no_rights: Dictionary = ENGINE.validate_publish(_draft(images, {"rights_confirmed": false}), 5000.0)
	_check(out, "publish_requires_rights", str(no_rights.get("code", "")) == "rights")
	var bad_images: Dictionary = ENGINE.validate_publish(_draft([_img(720, 1280, 900.0)]), 5000.0)
	_check(out, "publish_blocks_bad_images", str(bad_images.get("code", "")) == "image_spec")
	var web2_empty: Dictionary = ENGINE.validate_publish(_draft(images, {"origin": PUBLISH_TYPES.WEB2_SOURCE}), 5000.0)
	_check(out, "publish_web2_needs_source", str(web2_empty.get("code", "")) == "web2_source")
	var poor: Dictionary = ENGINE.validate_publish(_draft(images), 999.99)
	_check(out, "publish_needs_1000_ink", str(poor.get("code", "")) == "insufficient_balance")
	var ok: Dictionary = ENGINE.validate_publish(_draft(images), 1000.0)
	_check(out, "publish_ok_at_1000", bool(ok.get("ok", false)))
	_check(out, "publish_message_mentions_90_days", str(ok.get("message", "")).contains("90 ngày"))


func _post(overrides: Dictionary = {}) -> Dictionary:
	var post := {
		"id": "cp_c1_en", "story_id": "c1", "story_title": "Sương Mù Trên Mái Ngói",
		"author": "Trần Mộc", "author_id": "author_tranmoc", "format": "COMIC",
		"source_language": "vi", "target_language": "en", "code": "en", "name": "English",
		"status": "Đang mở", "chapter_index": 1, "share": 20
	}
	for key in overrides.keys():
		post[key] = overrides[key]
	return post


func _check_application_rules(out: Dictionary) -> void:
	var viewer := {"author": "Hạ Vũ", "author_id": "author_havu"}
	var own: Dictionary = ENGINE.validate_application(_post({"author": "Hạ Vũ", "author_id": "author_havu"}), ["en-vi"], 5000.0, viewer)
	_check(out, "self_translation_blocked", str(own.get("code", "")) == "self_translation")
	_check(out, "self_translation_message", str(own.get("message", "")) == TYPES.SELF_TRANSLATION_MESSAGE)
	var self_poor: Dictionary = ENGINE.validate_application(_post({"author": "Hạ Vũ", "author_id": "author_havu"}), ["en-vi"], 0.0, viewer, true)
	_check(out, "self_blocked_before_balance", str(self_poor.get("code", "")) == "self_translation")
	var mismatch: Dictionary = ENGINE.validate_application(_post({"code": "ja", "target_language": "ja"}), ["en-vi"], 5000.0, viewer)
	_check(out, "cert_mismatch_blocked", str(mismatch.get("code", "")) == "cert_mismatch")
	var taken: Dictionary = ENGINE.validate_application(_post(), ["en-vi"], 5000.0, viewer, false, true)
	_check(out, "one_translator_per_language", str(taken.get("code", "")) == "language_taken")
	var dup: Dictionary = ENGINE.validate_application(_post(), ["en-vi"], 5000.0, viewer, true)
	_check(out, "duplicate_application_blocked", str(dup.get("code", "")) == "already_applied")
	var poor: Dictionary = ENGINE.validate_application(_post(), ["en-vi"], 99.99, viewer)
	_check(out, "stake_needs_200", str(poor.get("code", "")) == "insufficient_balance")
	var ok: Dictionary = ENGINE.validate_application(_post(), ["en-vi"], 200.0, viewer)
	_check(out, "stake_ok_at_200", bool(ok.get("ok", false)) and str(ok.get("message", "")).contains("10 ảnh"))
	var lines: Array = ENGINE.accept_preview("Minh Anh", 2)
	var text := " ".join(PackedStringArray(lines))
	_check(out, "accept_preview_rules", text.contains("200 INK") and text.contains("30 ngày") and text.contains("tối đa 1 dịch giả"))
	var split: Dictionary = ENGINE.violation_split()
	_check(out, "split_220_880", is_equal_approx(float(split.get("reporter_ink", 0.0)), 220.0) and is_equal_approx(float(split.get("moderator_ink", 0.0)), 880.0))
	_check(out, "split_refunds_report_deposit", str(split.get("reporter_label", "")).contains("hoàn 20 INK"))
func _fresh_state() -> Dictionary:
	var store := StubStore.new()
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 5000.0
	wallet.locked_leaf = 0.0
	wallet.translator_application_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.story_escrows = []
	var state := ComicState.new()
	state.persist_enabled = false
	state.initialize(store, wallet, null)
	state.reset_progress()
	return {"store": store, "wallet": wallet, "state": state}


func _visible_for(rows: Array, story_id: String) -> Dictionary:
	for raw in rows:
		var entry: Dictionary = raw
		var post: Dictionary = entry.get("post", {})
		if str(post.get("story_id", "")) == story_id:
			return entry
	return {}


func _demo_application(state: ComicState, id: String, story_id: String, name: String, language: String, language_name: String, score: int) -> Dictionary:
	var comic_data: Dictionary = state.comic(story_id)
	return {
		"id": id, "post_id": "cp_%s_%s" % [story_id, language], "story_id": story_id,
		"story_title": str(comic_data.get("title", "")), "author": str(comic_data.get("author", "")),
		"language": language, "language_name": language_name,
		"applicant": name, "applicant_id": "demo_" + id, "pen_name": name,
		"test_image_count": TYPES.TEST_IMAGE_COUNT,
		"note": "Bài test 10 ảnh đã đối chiếu thoại, giữ đúng sắc thái và không dùng dịch máy.",
		"status": TYPES.STATUS_APPLIED, "mine": false,
		"applied_at": state.now() - 3600, "decided_at": 0,
		"waitlist_started_at": 0, "waitlist_until": 0, "refunded_at": 0,
		"deposit_ink": TYPES.APPLICANT_STAKE_INK, "deposit_consumed": false,
		"review": {
			"meaning": score, "naturalness": score - 1, "voice": score - 2,
			"no_machine": mini(100, score + 3), "reviewers": 5,
			"reviewer_payout_ink": TYPES.APPLICANT_STAKE_INK / 5.0, "review_days": 10
		},
		"has_translator_badge": false
	}


func _check_state_flow(out: Dictionary) -> void:
	var ctx := _fresh_state()
	var store: StubStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var state: ComicState = ctx["state"]
	for spec in [
		["capp_demo_c1_minhanh", "c1", "Minh Anh", "en", "English", 94],
		["capp_demo_c1_quochuy", "c1", "Quốc Huy", "en", "English", 87],
		["capp_demo_c1_baotran", "c1", "Bảo Trân", "en", "English", 84],
		["capp_demo_c2_daonhi", "c2", "Đào Nhi", "en", "English", 83],
		["capp_demo_c3_hatrang", "c3", "Hà Trang", "ja", "日本語", 90],
	]:
		state.applications.append(_demo_application(
			state, str(spec[0]), str(spec[1]), str(spec[2]), str(spec[3]), str(spec[4]), int(spec[5])))
	var start_total: float = wallet.available_leaf + wallet.locked_leaf
	_check(out, "state_cert_is_en_vi", state.active_pairs() == ["en-vi"])
	_check(out, "state_posts_three_comics", state.posts().size() == 3)
	var visible: Array = state.visible_posts()
	var c1: Dictionary = _visible_for(visible, "c1")
	var c2: Dictionary = _visible_for(visible, "c2")
	_check(out, "c1_visible_other_author", not c1.is_empty() and not bool(c1.get("self_owned", true)))
	_check(out, "c2_visible_but_own", not c2.is_empty() and bool(c2.get("self_owned", false)))
	_check(out, "c3_hidden_by_cert", state.hidden_post_count() == 1)

	var available_before: float = wallet.available_leaf
	var self_apply: Dictionary = state.apply("cp_c2_en", "Bài dịch 10 ảnh cho chính truyện của tôi.")
	_check(out, "self_apply_rejected", str(self_apply.get("code", "")) == "self_translation")
	_check(out, "self_apply_no_charge", is_equal_approx(wallet.available_leaf, available_before) and wallet.translator_application_stakes.is_empty())

	store.cert_pairs = ["ja-vi"]
	var ja_rows: Array = state.visible_posts()
	_check(out, "ja_cert_shows_only_c3", ja_rows.size() == 1 and str((ja_rows[0] as Dictionary).get("post", {}).get("story_id", "")) == "c3")
	_check(out, "ja_cert_hides_two", state.hidden_post_count() == 2)
	store.cert_pairs = ["en-vi"]

	var applied: Dictionary = state.apply("cp_c1_en", "Bài dịch 10 ảnh, giữ đúng sắc thái và xưng hô của nhân vật.")
	_check(out, "apply_ok", bool(applied.get("ok", false)))
	var my_app: Dictionary = applied.get("application", {})
	_check(out, "apply_stakes_200", is_equal_approx(wallet.available_leaf, available_before - 200.0))
	_check(out, "apply_escrow_recorded", wallet.translator_application_stakes.has(str(my_app.get("id", ""))))
	_check(out, "apply_status_reviewing", str(my_app.get("status", "")) == TYPES.STATUS_APPLIED)
	_check(out, "apply_test_has_10_images", int(my_app.get("test_image_count", 0)) == 10)
	_check(out, "apply_jury_share_40", is_equal_approx(float((my_app.get("review", {}) as Dictionary).get("reviewer_payout_ink", 0.0)), 40.0))
	_check(out, "apply_total_unchanged", is_equal_approx(wallet.available_leaf + wallet.locked_leaf, start_total))
	var repeat: Dictionary = state.apply("cp_c1_en", "Nộp lại lần hai để kiểm tra chặn trùng.")
	_check(out, "apply_twice_blocked", str(repeat.get("code", "")) == "already_applied")

	var accepted: Dictionary = state.accept("capp_demo_c1_minhanh")
	_check(out, "accept_ok", bool(accepted.get("ok", false)))
	_check(out, "accept_demo_has_no_real_stake", is_equal_approx(float(accepted.get("forfeited_ink", 0.0)), 0.0) and not wallet.translator_application_stakes.has("capp_demo_c1_minhanh"))
	_check(out, "accept_total_unchanged_by_demo", is_equal_approx(wallet.available_leaf + wallet.locked_leaf, start_total))
	_check(out, "accept_one_name_per_language", state.accepted_name("c1", "en") == "Minh Anh")
	_check(out, "accept_siblings_waitlisted", int((accepted.get("siblings", []) as Array).size()) >= 2)
	var mine: Dictionary = state.find_application(str(my_app.get("id", "")))
	_check(out, "my_app_waitlisted_30d", str(mine.get("status", "")) == TYPES.STATUS_WAITLISTED and int(mine.get("waitlist_until", 0)) > state.now())
	var contract: Dictionary = accepted.get("contract", {})
	_check(out, "contract_badge_and_lock", bool(contract.get("has_translator_badge", false)) and int(contract.get("revenue_lock_days", 0)) == 90)
	_check(out, "contract_deposit_not_refundable", not bool(contract.get("deposit_refundable", true)) and bool(contract.get("deposit_consumed", false)))
	_check(out, "contract_quality_no_refund", str(contract.get("chapter_refund_policy", "")) == "NO_REFUND")
	_check(out, "contract_media_comic_10_images", str(contract.get("media_format", "")) == "COMIC" and int(contract.get("test_image_count", 0)) == 10)
	_check(out, "accept_second_candidate_blocked", not bool(state.accept("capp_demo_c1_quochuy").get("ok", true)))
	var c1_after: Dictionary = _visible_for(state.visible_posts(), "c1")
	_check(out, "c1_locked_after_accept", bool(c1_after.get("locked", false)) and str(c1_after.get("accepted", "")) == "Minh Anh")

	var available_after_accept: float = wallet.available_leaf
	var early: Array = state.advance_days(29)
	_check(out, "day_29_no_expiry", early.is_empty() and str(state.find_application(str(my_app.get("id", ""))).get("status", "")) == TYPES.STATUS_WAITLISTED)
	_check(out, "day_29_no_refund", is_equal_approx(wallet.available_leaf, available_after_accept) and wallet.translator_application_stakes.has(str(my_app.get("id", ""))))
	var expired: Array = state.advance_days(1)
	var mine_expired: Dictionary = state.find_application(str(my_app.get("id", "")))
	_check(out, "day_30_removed_from_waitlist", expired.size() >= 1 and str(mine_expired.get("status", "")) == TYPES.STATUS_EXPIRED and bool(mine_expired.get("removed_from_waitlist", false)))
	_check(out, "day_30_full_refund_200", is_equal_approx(float(mine_expired.get("refunded_ink", 0.0)), 200.0) and is_equal_approx(wallet.available_leaf, available_after_accept + 200.0))
	_check(out, "day_30_stake_cleared", not wallet.translator_application_stakes.has(str(my_app.get("id", ""))))
	_check(out, "day_30_back_to_start", is_equal_approx(wallet.available_leaf, start_total))
	_check(out, "day_30_event_logged", _events_contain(state.events, "hoàn đủ"))
	_check(out, "state_still_has_accepted_language", _language_row(state.accepted_languages("c1"), "en"))
	_check(out, "state_persist_disabled_in_test", not state.persist_enabled)
	var demo_expired := 0
	var demo_fake_refund := 0
	var demo_label_ok := true
	for raw_row in expired:
		var row: Dictionary = raw_row
		if not str(row.get("id", "")).begins_with("capp_demo_"):
			continue
		demo_expired += 1
		if float(row.get("refunded_ink", 0.0)) > 0.0:
			demo_fake_refund += 1
		if ENGINE.status_label(row, state.now()) != TYPES.STATUS_EXPIRED_UNSTAKED:
			demo_label_ok = false
	_check(out, "demo_siblings_expired", demo_expired >= 1)
	_check(out, "demo_expiry_no_fake_refund", demo_fake_refund == 0)
	_check(out, "demo_expiry_label_no_refund", demo_label_ok)
	_check(out, "staked_expiry_label_refund", ENGINE.status_label(mine_expired, state.now()) == TYPES.STATUS_EXPIRED)


func _events_contain(events: Array, needle: String) -> bool:
	for raw in events:
		if str((raw as Dictionary).get("label", "")).contains(needle):
			return true
	return false


func _language_row(rows: Array, code: String) -> bool:
	for raw in rows:
		if str((raw as Dictionary).get("language", "")) == code:
			return true
	return false


func _check_real_forfeit(out: Dictionary) -> void:
	var ctx := _fresh_state()
	var wallet: WalletState = ctx["wallet"]
	var state: ComicState = ctx["state"]
	var start_total: float = wallet.available_leaf + wallet.locked_leaf
	var applied: Dictionary = state.apply("cp_c1_en", "Bài dịch 10 ảnh để kiểm tra khấu trừ cọc thật.")
	var my_id := str((applied.get("application", {}) as Dictionary).get("id", ""))
	_check(out, "real_apply_before_accept", bool(applied.get("ok", false)) and wallet.translator_application_stakes.has(my_id))
	var accepted: Dictionary = state.accept(my_id)
	_check(out, "real_accept_forfeits_200", bool(accepted.get("ok", false)) and is_equal_approx(float(accepted.get("forfeited_ink", 0.0)), 200.0))
	_check(out, "real_accept_total_minus_200", is_equal_approx(wallet.available_leaf + wallet.locked_leaf, start_total - 200.0))
	_check(out, "real_accept_badge_and_contract", state.accepted_name("c1", "en") == "Hạ Vũ" and bool((accepted.get("contract", {}) as Dictionary).get("has_translator_badge", false)))
	_check(out, "real_accept_not_refundable", not wallet.translator_application_stakes.has(my_id) and is_equal_approx(wallet.translator_application_locked_leaf, 0.0))
	_check(out, "real_accept_no_second_accept", not bool(state.accept(my_id).get("ok", true)))

func _check_publish_state(out: Dictionary) -> void:
	var ctx := _fresh_state()
	var store: StubStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var state: ComicState = ctx["state"]
	state.upload_images = store.comic_upload_demo()
	state.rights_confirmed = true
	var initial: Dictionary = state.upload_check()
	_check(out, "publish_demo_starts_invalid", not bool(initial.get("ok", true)) and int(initial.get("failed_count", 0)) == 2)
	var available_before: float = wallet.available_leaf
	var total_before: float = wallet.available_leaf + wallet.locked_leaf
	state.fix_upload_images()
	var fixed: Dictionary = state.upload_check()
	_check(out, "publish_fixed_images_ok", bool(fixed.get("ok", false)) and int(fixed.get("failed_count", 0)) == 0)
	state.add_bad_upload_image()
	_check(out, "publish_new_bad_image_blocks", int(state.upload_check().get("failed_count", 0)) == 1)
	state.fix_upload_images()
	state.draft_origin = PUBLISH_TYPES.WEB2_SOURCE
	state.draft_web2 = {}
	_check(out, "publish_state_web2_needs_metadata", str(state.publish_validation().get("code", "")) == "web2_source")
	state.draft_origin = PUBLISH_TYPES.ORIGINAL_CREATION
	var published: Dictionary = state.publish()
	_check(out, "publish_ok", bool(published.get("ok", false)))
	_check(out, "publish_locks_1000", is_equal_approx(wallet.available_leaf, available_before - 1000.0))
	_check(out, "publish_escrow_90_days", is_equal_approx(wallet.story_escrow_locked_leaf, 1000.0))
	_check(out, "publish_no_ink_created", is_equal_approx(wallet.available_leaf + wallet.locked_leaf + wallet.story_escrow_locked_leaf, total_before))
	_check(out, "publish_sets_author_badge", store.author_badge)
	var new_id := str((published.get("comic", {}) as Dictionary).get("id", ""))
	var comic: Dictionary = store.comic_by_id(new_id)
	_check(out, "publish_registers_comic", not comic.is_empty() and str(comic.get("format", "")) == "COMIC" and str(comic.get("origin", "")) == "ORIGINAL_CREATION")
	_check(out, "publish_images_pass_spec", bool(ENGINE.validate_images(comic.get("chapters", [{}])[0].get("images", [])).get("ok", false)))
	state.now_offset += 2
	var second: Dictionary = state.publish()
	_check(out, "publish_second_work_allowed", bool(second.get("ok", false)) and str((second.get("comic", {}) as Dictionary).get("id", "")) != new_id)


func _check_read_stats(out: Dictionary) -> void:
	var store := StubStore.new()
	var stats := ReadStatsState.new()
	stats.initialize(store)
	var base := stats.total_of("c1")
	var first: Dictionary = stats.record_read("c1", "vi", "c1-ch1-p01", "reader_a", 1000)
	var second: Dictionary = stats.record_read("c1", "vi", "c1-ch1-p01", "reader_a", 1001)
	_check(out, "reads_count_first", bool(first.get("counted", false)) and int(first.get("total_reads", 0)) == base + 1)
	_check(out, "reads_block_reload_spam", not bool(second.get("counted", true)) and bool(second.get("duplicate", false)))
	_check(out, "reads_duplicate_keeps_total", int(second.get("total_reads", 0)) == base + 1)
	stats.simulate_reads("c1", "vi", 48249, 2000)
	_check(out, "reads_total_base_plus_48250", stats.total_of("c1") == base + 48250)
	var ranking: Array = stats.ranking(10)
	_check(out, "reads_ranking_comic_first", not ranking.is_empty() and str((ranking[0] as Dictionary).get("story_id", "")) == "c1")
	_check(out, "reads_ranking_labels_reads", str((ranking[0] as Dictionary).get("title", "")) == "Sương Mù Trên Mái Ngói" and int((ranking[0] as Dictionary).get("total_reads", 0)) == base + 48250)
	var descending := true
	for index in range(1, ranking.size()):
		if int((ranking[index - 1] as Dictionary).get("total_reads", 0)) < int((ranking[index] as Dictionary).get("total_reads", 0)):
			descending = false
	_check(out, "reads_ranking_descending", descending)
	_check(out, "reads_no_fake_ink", is_equal_approx(stats.ink_awarded(), 0.0))

func _check_economy(out: Dictionary) -> void:
	_check(out, "pi_label_1000_is_10", TYPES.pi_label(1000.0) == "10 Pi")
	_check(out, "pi_label_200_is_2", TYPES.pi_label(200.0) == "2 Pi")
	_check(out, "pi_ratio_split", is_equal_approx(ENGINE.ink_to_pi(220.0), 2.2))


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
