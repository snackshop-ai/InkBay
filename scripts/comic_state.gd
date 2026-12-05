class_name ComicState
extends RefCounted

## Cầu nối giữa engine thuần và dữ liệu thật: truyện tranh, bài test 10 ảnh,
## ứng tuyển cọc 200 INK, chốt 1 dịch giả/ngôn ngữ, hàng chờ 30 ngày và ký quỹ 1.000 INK.
## Mọi thay đổi INK đều đi qua WalletState; không có nhánh tạo INK mới.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const ENGINE = preload("res://scripts/comic_engine.gd")
const TYPES = preload("res://scripts/comic_types.gd")

const SAVE_PATH := "user://comic_state.json"
const SAVE_VERSION := 2

var store: Variant
var wallet: WalletState
var author_publish: Variant

var applications: Array = []
var accepted: Dictionary = {}
var selections: Dictionary = {}
var published: Array = []
var events: Array = []
var now_offset := 0

var upload_images: Array = []
var draft_origin := "ORIGINAL_CREATION"
var rights_confirmed := false
var draft_web2 := {}
var persist_enabled := true
var save_path := SAVE_PATH


func initialize(p_store: Variant, p_wallet: WalletState, p_author_publish: Variant = null) -> void:
	store = p_store
	wallet = p_wallet
	author_publish = p_author_publish
	_load()
	for comic in published:
		if typeof(comic) == TYPE_DICTIONARY:
			store.register_comic(comic)


func now() -> int:
	return int(Time.get_unix_time_from_system()) + now_offset


func active_pairs() -> Array:
	return store.active_cert_pairs()


func comics() -> Array:
	return store.comics()


func comic(story_id: String) -> Dictionary:
	return store.comic_by_id(story_id)


func image_spec() -> Dictionary:
	return store.comic_image_spec()


# ---------------------------------------------------------------- bài test 10 ảnh

func selection_for(story_id: String) -> Dictionary:
	if selections.has(story_id):
		return (selections[story_id] as Dictionary).duplicate(true)
	var comic_data := comic(story_id)
	if comic_data.is_empty():
		return {}
	var chapters: Array = comic_data.get("chapters", [])
	if chapters.is_empty():
		return {}
	var chapter: Dictionary = chapters[0]
	var ids: Array = []
	for image in chapter.get("images", []):
		if not bool(ENGINE.validate_image(image, image_spec()).get("ok", false)):
			continue
		ids.append(str(image.get("id", "")))
		if ids.size() >= TYPES.TEST_IMAGE_COUNT:
			break
	if ids.size() != TYPES.TEST_IMAGE_COUNT:
		return {}
	var selection := {"chapter_index": int(chapter.get("index", 1)), "image_ids": ids}
	selections[story_id] = selection
	return selection.duplicate(true)


func set_selection(story_id: String, chapter_index: int, ids: Array) -> Dictionary:
	var comic_data := comic(story_id)
	if comic_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện tranh."}
	var images := ENGINE.chapter_images(comic_data, chapter_index)
	var result := ENGINE.validate_test_selection(images, ids)
	if bool(result.get("ok", false)):
		var spec := image_spec()
		for raw_id in result.get("ids", []):
			for image in images:
				if str(image.get("id", "")) != str(raw_id):
					continue
				var image_check := ENGINE.validate_image(image, spec)
				if not bool(image_check.get("ok", false)):
					var blocked := image_check.duplicate(true)
					blocked["ok"] = false
					blocked["message"] = "Ảnh %s chưa đạt chuẩn kích thước: %s" % [str(raw_id), str(image_check.get("message", ""))]
					return blocked
		selections[story_id] = _selection_record(story_id, chapter_index, (result.get("ids", []) as Array).duplicate())
		_save()
		result["selection"] = selections[story_id].duplicate(true)
	return result


func toggle_test_image(story_id: String, chapter_index: int, image_id: String) -> Dictionary:
	var current := selection_for(story_id)
	var ids: Array = current.get("image_ids", []) if int(current.get("chapter_index", 0)) == chapter_index else []
	var next_ids := ENGINE.toggle_selection(ids, image_id)
	var images := ENGINE.chapter_images(comic(story_id), chapter_index)
	var check := ENGINE.validate_test_selection(images, next_ids)
	selections[story_id] = _selection_record(story_id, chapter_index, next_ids)
	_save()
	check["selection"] = selections[story_id].duplicate(true)
	return check


func _selection_record(story_id: String, chapter_index: int, ids: Array) -> Dictionary:
	var record := {"chapter_index": chapter_index, "image_ids": ids}
	var previous: Dictionary = selections.get(story_id, {})
	for key in ["author_pct", "translator_pct", "platform_pct"]:
		if previous.has(key):
			record[key] = previous.get(key)
	return record


# ---------------------------------------------------------------- đơn tuyển dịch

func posts() -> Array:
	var out: Array = []
	for comic_data in comics():
		if str(comic_data.get("status", "")) == "Bản nháp":
			continue
		var selection := selection_for(str(comic_data.get("id", "")))
		if selection.is_empty():
			continue
		var chapter_index := int(selection.get("chapter_index", 1))
		var chapter_images := ENGINE.chapter_images(comic_data, chapter_index)
		var ids: Array = selection.get("image_ids", [])
		if not bool(ENGINE.validate_test_selection(chapter_images, ids).get("ok", false)):
			continue
		var target := str(comic_data.get("translation_target", "en"))
		out.append(ENGINE.make_post(comic_data, chapter_index, ids, target, str(comic_data.get("translation_name", MARKET.language_short(target))), split_for(str(comic_data.get("id", "")))))
	return out


## Tỷ lệ chia do tác giả đặt trong form đăng tin; chưa đặt thì trả {} để
# lớp ví không tự đoán 60/30.
func split_for(story_id: String) -> Dictionary:
	var record: Dictionary = selections.get(story_id, {})
	if not record.has("translator_pct"):
		return {}
	var translator_pct := float(record.get("translator_pct", 0.0))
	return {
		"author_pct": float(record.get("author_pct", 90.0 - translator_pct)),
		"translator_pct": translator_pct,
		"platform_pct": float(record.get("platform_pct", 10.0))
	}


func set_split(story_id: String, translator_pct: float) -> Dictionary:
	if not selections.has(story_id):
		return {"ok": false, "message": "Chọn chương và 10 ảnh bài test trước khi đặt tỷ lệ chia."}
	var share := clampf(snappedf(translator_pct, 1.0), 10.0, 80.0)
	var record: Dictionary = selections[story_id]
	record["translator_pct"] = share
	record["author_pct"] = 90.0 - share
	record["platform_pct"] = 10.0
	selections[story_id] = record
	_save()
	return {"ok": true, "translator_pct": share, "author_pct": 90.0 - share}


func post_by_id(post_id: String) -> Dictionary:
	for post in posts():
		if str(post.get("id", "")) == post_id:
			return post
	return {}


func viewer() -> Dictionary:
	return store.translator_viewer_identity()


func visible_posts() -> Array:
	var pairs := active_pairs()
	var out: Array = []
	for post in posts():
		if not ENGINE.job_cert_ok(post, pairs):
			continue
		var owned := ENGINE.job_self_owned(post, viewer())
		out.append({
			"post": post,
			"self_owned": owned,
			"applicant_count": applicant_count(str(post.get("id", ""))),
			"accepted": accepted_name(str(post.get("story_id", "")), str(post.get("target_language", ""))),
			"locked": owned or not accepted_name(str(post.get("story_id", "")), str(post.get("target_language", ""))).is_empty()
		})
	return out


func hidden_post_count() -> int:
	var pairs := active_pairs()
	var count := 0
	for post in posts():
		if not ENGINE.job_cert_ok(post, pairs):
			count += 1
	return count


func applicant_count(post_id: String) -> int:
	var count := 0
	for application in applications:
		if str(application.get("post_id", "")) == post_id and str(application.get("status", "")) in [TYPES.STATUS_APPLIED, TYPES.STATUS_ACCEPTED, TYPES.STATUS_WAITLISTED]:
			count += 1
	return count


func accepted_name(story_id: String, language: String) -> String:
	var row: Dictionary = accepted.get(accepted_key(story_id, language), {})
	return str(row.get("name", ""))


func accepted_key(story_id: String, language: String) -> String:
	return "%s|%s" % [story_id.strip_edges(), MARKET.normalize_code(language)]


func current_author_name() -> String:
	if store != null and store.has_method("current_author_name"):
		return str(store.current_author_name())
	return str(store.creator_author) if store != null else ""


func current_author_id() -> String:
	if store != null and store.has_method("current_author_account_id"):
		return str(store.current_author_account_id())
	return ""


func is_self_application(application: Dictionary) -> bool:
	var applicant_id := str(application.get("applicant_id", "")).strip_edges()
	var story := comic(str(application.get("story_id", "")))
	var story_author_id := str(story.get("author_id", "")).strip_edges()
	if not applicant_id.is_empty() and not story_author_id.is_empty() and applicant_id == story_author_id:
		return true
	var applicant := str(application.get("applicant", application.get("pen_name", ""))).strip_edges()
	var story_author := str(story.get("author", application.get("author", ""))).strip_edges()
	return not applicant.is_empty() and applicant == story_author


func has_my_pending(post_id: String) -> bool:
	for application in applications:
		if not bool(application.get("mine", false)):
			continue
		if str(application.get("post_id", "")) != post_id:
			continue
		if str(application.get("status", "")) in [TYPES.STATUS_APPLIED, TYPES.STATUS_WAITLISTED, TYPES.STATUS_ACCEPTED]:
			return true
	return false


func my_application_for(post_id: String) -> Dictionary:
	for application in applications:
		if bool(application.get("mine", false)) and str(application.get("post_id", "")) == post_id:
			if str(application.get("status", "")) != TYPES.STATUS_EXPIRED:
				return application
	return {}


func apply(post_id: String, note: String = "") -> Dictionary:
	var post := post_by_id(post_id)
	var check := ENGINE.validate_application(
		post, active_pairs(), wallet.available_leaf, viewer(),
		has_my_pending(post_id),
		not accepted_name(str(post.get("story_id", "")), str(post.get("target_language", ""))).is_empty()
	)
	if not bool(check.get("ok", false)):
		return check
	var clean_note := note.strip_edges()
	if clean_note.length() < 12:
		return {"ok": false, "code": "note", "message": "Ghi chú bài test cần ít nhất 12 ký tự để hội đồng đối chiếu."}
	var application_id := "capp_%d_%d" % [now(), applications.size() + 1]
	var stake := wallet.stake_translator_application(application_id, str(post.get("story_title", "Truyện tranh")))
	if not bool(stake.get("ok", false)):
		return stakeholder_error(stake)
	var application := {
		"id": application_id,
		"post_id": post_id,
		"story_id": str(post.get("story_id", "")),
		"story_title": str(post.get("story_title", "")),
		"author": str(post.get("author", "")),
		"language": str(post.get("target_language", "")),
		"language_name": str(post.get("name", "")),
		"applicant": str(viewer().get("author", store.creator_author)),
		"applicant_id": str(viewer().get("author_id", "")),
		"pen_name": str(viewer().get("author", store.creator_author)),
		"test_image_count": TYPES.TEST_IMAGE_COUNT,
		"note": clean_note,
		"status": TYPES.STATUS_APPLIED,
		"mine": true,
		"applied_at": now(),
		"decided_at": 0,
		"waitlist_started_at": 0,
		"waitlist_until": 0,
		"refunded_at": 0,
		"deposit_ink": TYPES.APPLICANT_STAKE_INK,
		"deposit_consumed": false,
		"review": review_report(true),
		"has_translator_badge": false
	}
	applications.push_front(application)
	events.push_front({"kind": "applied", "at": now(), "label": "%s nộp bài %d ảnh và cọc %s INK cho %s." % [str(application.get("pen_name", "")), TYPES.TEST_IMAGE_COUNT, UiKit.token(TYPES.APPLICANT_STAKE_INK), str(post.get("story_title", ""))]})
	_save()
	return {"ok": true, "message": "Đã nộp bài test %d ảnh và khóa %s INK vào ESCROW. Bài đã chuyển tới Trung tâm Đánh giá." % [TYPES.TEST_IMAGE_COUNT, UiKit.token(TYPES.APPLICANT_STAKE_INK)], "application": application}


func stakeholder_error(stake: Dictionary) -> Dictionary:
	return {"ok": false, "code": "stake_failed", "message": str(stake.get("message", "Không khóa được cọc ứng tuyển."))}


# ---------------------------------------------------------------- Trung tâm Đánh giá

func review_report(strong: bool = false) -> Dictionary:
	var base := 88 if strong else 78
	return {
		"meaning": base + 4,
		"naturalness": base + 1,
		"voice": base - 2,
		"no_machine": base + 6,
		"reviewers": 5,
		"reviewer_payout_ink": TYPES.APPLICANT_STAKE_INK / 5.0,
		"review_days": 10
	}


func overall_score(application: Dictionary) -> int:
	var review: Dictionary = application.get("review", {})
	var total := int(review.get("meaning", 0)) + int(review.get("naturalness", 0)) + int(review.get("voice", 0)) + int(review.get("no_machine", 0))
	return int(round(float(total) / 4.0))


func candidates(story_id: String, language: String) -> Array:
	var out: Array = []
	for application in applications:
		if str(application.get("story_id", "")) != story_id:
			continue
		if str(application.get("language", "")) != MARKET.normalize_code(language):
			continue
		if str(application.get("status", "")) != TYPES.STATUS_APPLIED:
			continue
		out.append(application)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return overall_score(a) > overall_score(b))
	return out


func accept(application_id: String) -> Dictionary:
	var application := find_application(application_id)
	if application.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng viên."}
	var status := str(application.get("status", ""))
	var from_waitlist := status == TYPES.STATUS_WAITLISTED
	if status != TYPES.STATUS_APPLIED and not from_waitlist:
		return {"ok": false, "message": "Hồ sơ này không còn ở trạng thái chờ chấp nhận."}
	if from_waitlist and int(application.get("waitlist_until", 0)) <= now():
		return {"ok": false, "code": "expired", "message": "Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã được hoàn về số dư khả dụng."}
	if is_self_application(application):
		return {"ok": false, "code": "self_translation", "message": TYPES.SELF_TRANSLATION_MESSAGE}
	var post := post_by_id(str(application.get("post_id", "")))
	if post.is_empty():
		return {"ok": false, "message": "Đơn tuyển dịch không còn tồn tại."}
	var key := accepted_key(str(post.get("story_id", "")), str(post.get("target_language", "")))
	if accepted.has(key):
		return {"ok": false, "message": "Ngôn ngữ này đã có 1 dịch giả được nhận; nút Chấp nhận bị khóa."}
	var siblings: Array = []
	for other in applications:
		if str(other.get("id", "")) == application_id:
			continue
		if str(other.get("post_id", "")) != str(application.get("post_id", "")):
			continue
		if str(other.get("status", "")) != TYPES.STATUS_APPLIED:
			continue
		siblings.append(other)
	var forfeited := 0.0
	if from_waitlist and bool(application.get("mine", false)) and not wallet.translator_application_stakes.has(application_id):
		return {"ok": false, "code": "deposit_missing", "message": "Không tìm thấy 200 INK cọc của ứng viên trong ESCROW; không thể chốt chọn."}
	if wallet.translator_application_stakes.has(application_id):
		if wallet.forfeit_translator_application(application_id):
			forfeited = TYPES.APPLICANT_STAKE_INK
	application["status"] = TYPES.STATUS_ACCEPTED
	application["decided_at"] = now()
	application["deposit_consumed"] = true
	application["deposit_committed"] = forfeited > 0.0 or not bool(application.get("mine", false))
	application["preserved_report"] = (application.get("review", {}) as Dictionary).duplicate(true)
	application["selected_from_waitlist"] = from_waitlist
	if from_waitlist:
		application["waitlist_selected_at"] = now()
		application["waitlist_released"] = true
	application["has_translator_badge"] = true
	application["revenue_lock_days"] = TYPES.UNLOCK_REVENUE_LOCK_DAYS
	application["revenue_lock_until"] = now() + TYPES.UNLOCK_REVENUE_LOCK_DAYS * 86400
	accepted[key] = {"application_id": application_id, "name": str(application.get("pen_name", "")), "at": now()}
	for sibling in siblings:
		sibling["status"] = TYPES.STATUS_WAITLISTED
		sibling["waitlist_started_at"] = now()
		sibling["waitlist_until"] = now() + TYPES.WAITLIST_SECONDS
	var contract: Dictionary = _register_contract(application, post)
	var event_label := "Đã chọn %s từ hàng chờ cho %s · chốt %s INK cọc đã giữ trong ESCROW." if from_waitlist else "Đã nhận %s cho %s · %s · khấu trừ %s INK cọc."
	var event_args: Array = [str(application.get("pen_name", "")), str(post.get("name", "")), UiKit.token(TYPES.APPLICANT_STAKE_INK)]
	if not from_waitlist:
		event_args = [str(application.get("pen_name", "")), str(post.get("story_title", "")), str(post.get("name", "")), UiKit.token(TYPES.APPLICANT_STAKE_INK)]
	events.push_front({"kind": "accepted", "at": now(), "label": event_label % event_args})
	if not siblings.is_empty():
		events.push_front({"kind": "waitlist", "at": now(), "label": "%d ứng viên còn lại vào hàng chờ %d ngày." % [siblings.size(), TYPES.WAITLIST_DAYS]})
	_save()
	var message := "Đã nhận %s cho ngôn ngữ %s. Cọc %s INK đã khấu trừ hoàn tất; %d ứng viên còn lại vào hàng chờ %d ngày." % [
		str(application.get("pen_name", "")), str(post.get("name", "")), UiKit.token(TYPES.APPLICANT_STAKE_INK), siblings.size(), TYPES.WAITLIST_DAYS
	]
	if from_waitlist:
		message = "Đã chọn %s từ hàng chờ cho ngôn ngữ %s · chốt 200 INK cọc đã giữ trong ESCROW, không trừ thêm ví tác giả." % [
			str(application.get("pen_name", "")), str(post.get("name", ""))
		]
	return {
		"ok": true,
		"message": message,
		"application": application,
		"forfeited_ink": forfeited,
		"from_waitlist": from_waitlist,
		"siblings": siblings,
		"contract": contract
	}


func _register_contract(application: Dictionary, post: Dictionary) -> Dictionary:
	var contract := {
		"id": "ccontract_%s" % str(application.get("id", "")),
		"application_id": str(application.get("id", "")),
		"story_id": str(post.get("story_id", "")),
		"story_title": str(post.get("story_title", "")),
		"author": str(post.get("author", "")),
		"translator": str(application.get("pen_name", "")),
		"language": str(post.get("target_language", "")),
		"language_name": str(post.get("name", "")),
		"status": "ACCEPTED_ACTIVE_CONTRACT",
		"accepted_at": now(),
		"deposit_ink": TYPES.APPLICANT_STAKE_INK,
		"deposit_consumed": true,
		"deposit_refundable": false,
		"deposit_committed": bool(application.get("deposit_committed", false)),
		"selected_from_waitlist": bool(application.get("selected_from_waitlist", false)),
		"preserved_report": (application.get("preserved_report", {}) as Dictionary).duplicate(true),
		"has_translator_badge": true,
		"revenue_lock_days": TYPES.UNLOCK_REVENUE_LOCK_DAYS,
		"revenue_lock_until": now() + TYPES.UNLOCK_REVENUE_LOCK_DAYS * 86400,
		"tip_policy": "direct",
		"locked_rights": ["moderation_vote", "language_assessment", "self_stake", "translation_revenue_90d"],
		"quality_breach_policy": "Không hoàn tiền mở chương; gửi kết quả cho tác giả xem xét chấm dứt hợp đồng.",
		"chapter_refund_policy": "NO_REFUND",
		"media_format": TYPES.MEDIA_COMIC,
		"test_image_count": TYPES.TEST_IMAGE_COUNT
	}
	var contracts: Array = store.translator.get("translator_contracts", [])
	contracts.push_front(contract)
	store.translator["translator_contracts"] = contracts
	var profile: Dictionary = store.translator.get("profile", {})
	profile["has_translator_badge"] = true
	profile["translation_revenue_lock_days"] = TYPES.UNLOCK_REVENUE_LOCK_DAYS
	store.translator["profile"] = profile
	store._save()
	return contract


## Chấm dứt hợp đồng dịch tranh do vi phạm chất lượng: gỡ đúng suất
# (work_id, targetLanguage) khỏi `accepted` để ngôn ngữ mở lại cho dịch giả khác,
# đánh dấu hồ sơ/hợp đồng đã chấm dứt và giữ nguyên tiền mở khóa chương trước đó.
func release_quality_contract(story_id: String, language: String, application_id: String, note: String = "") -> Dictionary:
	var code := MARKET.normalize_code(language)
	if story_id.is_empty() or code.is_empty():
		return {"ok": false, "released": false, "marked": false}
	var key := accepted_key(story_id, code)
	var released := false
	if accepted.has(key):
		var row: Variant = accepted[key]
		var row_app := ""
		if typeof(row) == TYPE_DICTIONARY:
			row_app = str((row as Dictionary).get("application_id", ""))
		if application_id.is_empty() or row_app == application_id:
			accepted.erase(key)
			released = true
	var marked := false
	for application in applications:
		if not application_id.is_empty():
			if str(application.get("id", "")) != application_id:
				continue
		elif str(application.get("story_id", "")) != story_id or MARKET.normalize_code(str(application.get("language", ""))) != code:
			continue
		if str(application.get("status", "")) != TYPES.STATUS_ACCEPTED:
			continue
		application["status"] = TYPES.STATUS_TERMINATED
		application["terminated_at"] = now()
		application["termination_reason"] = note
		application["quality_breach_status"] = "TERMINATED"
		application["chapter_refund_policy"] = "NO_REFUND"
		application["chapter_refund_on_breach"] = false
		marked = true
	if released or marked:
		events.push_front({"kind": "terminated", "at": now(), "label": "Chấm dứt hợp đồng dịch tranh %s · mở lại suất 1 dịch giả / ngôn ngữ cho %s." % [code.to_upper(), story_id]})
		_save()
	return {"ok": released or marked, "released": released, "marked": marked}


func find_application(application_id: String) -> Dictionary:
	for application in applications:
		if str(application.get("id", "")) == application_id:
			return application
	return {}


func own_posts() -> Array:
	var out: Array = []
	var me := current_author_name()
	for post in posts():
		if str(post.get("author", "")) == me:
			out.append(post)
	return out


func my_applications() -> Array:
	var out: Array = []
	for application in applications:
		if bool(application.get("mine", false)):
			out.append(application)
	return out


func waitlist_applications() -> Array:
	var out: Array = []
	for application in applications:
		if str(application.get("status", "")) in [TYPES.STATUS_WAITLISTED, TYPES.STATUS_EXPIRED]:
			out.append(application)
	return out


func waitlist_summary(story_id: String, language: String) -> Dictionary:
	var code := MARKET.normalize_code(language)
	var waiting: Array = []
	var reviewing := 0
	for application in applications:
		if str(application.get("story_id", "")) != story_id or str(application.get("language", "")) != code:
			continue
		var status := str(application.get("status", ""))
		if status == TYPES.STATUS_WAITLISTED and int(application.get("waitlist_until", 0)) > now():
			waiting.append(application)
		elif status == TYPES.STATUS_APPLIED:
			reviewing += 1
	var accepted_value := accepted_name(story_id, code)
	var requires_new := accepted_value.is_empty() and waiting.is_empty() and reviewing == 0
	return {
		"story_id": story_id, "language": code, "waitlist_count": waiting.size(),
		"reviewing_count": reviewing, "accepted": accepted_value,
		"requires_new_job": requires_new,
		"message": "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới." if requires_new else ""
	}


## Tự động quét hết hạn 30 ngày: xóa khỏi hàng chờ và hoàn đủ 200 INK.
func sweep_waitlist() -> Array:
	var now_value := now()
	var expired: Array = []
	for application in applications:
		if str(application.get("status", "")) != TYPES.STATUS_WAITLISTED:
			continue
		if int(application.get("waitlist_until", 0)) > now_value:
			continue
		application["status"] = TYPES.STATUS_EXPIRED
		application["refunded_at"] = now_value
		application["removed_from_waitlist"] = true
		var app_id := str(application.get("id", ""))
		var refunded := 0.0
		if bool(application.get("mine", false)) and wallet.translator_application_stakes.has(app_id):
			if wallet.refund_translator_application(app_id, "waitlist"):
				refunded = TYPES.APPLICANT_STAKE_INK
		application["refunded_ink"] = refunded
		expired.append(application)
		if refunded > 0.0:
			events.push_front({"kind": "expired", "at": now_value, "label": "%s hết %d ngày hàng chờ · đã xóa và hoàn đủ %s INK về số dư khả dụng." % [str(application.get("pen_name", "Ứng viên")), TYPES.WAITLIST_DAYS, UiKit.token(refunded)]})
		else:
			events.push_front({"kind": "expired", "at": now_value, "label": "%s hết %d ngày hàng chờ · đã xóa khỏi danh sách dự bị." % [str(application.get("pen_name", "Ứng viên")), TYPES.WAITLIST_DAYS]})
	if not expired.is_empty():
		_save()
	return expired


func advance_days(days: int) -> Array:
	now_offset += maxi(0, days) * 86400
	return sweep_waitlist()


# ---------------------------------------------------------------- đăng truyện tranh

func upload_check() -> Dictionary:
	return ENGINE.validate_images(upload_images, image_spec())


func remove_upload_image(image_id: String) -> void:
	var kept: Array = []
	for image in upload_images:
		if str(image.get("id", "")) != image_id:
			kept.append(image)
	upload_images = kept


func fix_upload_images() -> void:
	var fixed: Array = []
	for image in upload_images:
		var copy: Dictionary = (image as Dictionary).duplicate(true)
		if int(copy.get("width", 0)) < int(image_spec().get("min_width", 800)):
			copy["width"] = int(image_spec().get("target_width", 1080))
			copy["height"] = 1620
		if float(copy.get("size_kb", 0.0)) > float(image_spec().get("max_kb", 4096)):
			copy["size_kb"] = 2380.0
		if not (image_spec().get("formats", TYPES.SPEC_FORMATS) as Array).has(str(copy.get("format", "")).to_upper()):
			copy["format"] = "PNG"
		fixed.append(copy)
	upload_images = fixed


func add_bad_upload_image() -> void:
	upload_images.append({"id": "up-bad-%d" % now(), "label": "Trang thêm · ảnh nhỏ", "width": 640, "height": 960, "size_kb": 180.0, "format": "JPG", "tone": "#7d6448"})


func publish_validation() -> Dictionary:
	var draft := {
		"title": "Chợ Đêm Vỉa Hè · Tập mới",
		"synopsis": "Tập mới của Chợ Đêm Vỉa Hè: bàn số bảy đón thêm một vị khách lạ và câu chuyện về tô mì cuối ngày bắt đầu.",
		"origin": draft_origin,
		"web2_source": draft_web2,
		"rights_confirmed": rights_confirmed,
		"chapter_images": upload_images
	}
	return ENGINE.validate_publish(draft, wallet.available_leaf, false)


func publish() -> Dictionary:
	var check := publish_validation()
	if not bool(check.get("ok", false)):
		return check
	var new_id := "comic_%d" % now()
	var proof := AuthorPublishEngine.proof_payload_from_source(draft_origin, draft_web2)
	var comic := {
		"id": new_id,
		"slug": "comic-%d" % now(),
		"title": "Tác phẩm mới",
		"author": str(store.creator_author),
		"author_id": str(store.author_account_id(str(store.creator_author))),
		"format": "COMIC",
		"origin": draft_origin,
		"genre": "Đời thường",
		"status": "Đang ra",
		"rating": 0.0,
		"reads": 0,
		"price": 6,
		"free_count": 1,
		"default_chapter_price_leaf": 6,
		"art": "#a04e34",
		"synopsis": "",
		"web2_source": draft_web2.duplicate(true),
		"chapters": [{
			"index": 1,
			"title": "Chương 1 · Bàn số bảy",
			"price": 0,
			"images": upload_images.duplicate(true)
		}]
	}
	var funded: Dictionary = {}
	if author_publish != null:
		funded = author_publish.publish_story(comic, proof, now())
		if not bool(funded.get("ok", false)):
			return funded
	else:
		var lock := wallet.lock_story_escrow(TYPES.STORY_DEPOSIT_INK, new_id, "Ký quỹ truyện tranh · " + str(comic.get("title", "")), "Khóa 1.000 INK trong 90 ngày.")
		if not bool(lock.get("ok", false)):
			return lock
		store.activate_story_author_badge()
	store.register_comic(comic)
	published.append(comic.duplicate(true))
	events.push_front({"kind": "published", "at": now(), "label": "Đăng truyện tranh %s · ký quỹ %s INK trong %d ngày." % [str(comic.get("title", "")), UiKit.token(TYPES.STORY_DEPOSIT_INK), TYPES.STORY_DEPOSIT_DAYS]})
	_save()
	return {"ok": true, "message": "Đã đăng truyện tranh, khóa %s INK ký quỹ %d ngày và bật huy hiệu Tác giả." % [UiKit.token(TYPES.STORY_DEPOSIT_INK), TYPES.STORY_DEPOSIT_DAYS], "comic": comic, "escrow": funded.get("escrow", {})}


func chapter(story_id: String, chapter_index: int) -> Dictionary:
	if store == null:
		return {}
	return store.get_chapter(story_id, chapter_index)


func chapter_access(story_id: String, chapter_index: int) -> Dictionary:
	if store == null:
		return {"ok": false, "reason": "missing"}
	return store.can_read(chapter(story_id, chapter_index))


func chapter_images(story_id: String, chapter_index: int) -> Array:
	if store == null:
		return []
	return ENGINE.chapter_images(comic(story_id), chapter_index)


func clear_selection(story_id: String, chapter_index: int) -> Dictionary:
	selections[story_id] = {"chapter_index": chapter_index, "image_ids": []}
	_save()
	return {"ok": true, "message": "Đã bỏ chọn toàn bộ ảnh bài test."}


## Kiểm thử: lưu thô lựa chọn (kể cả sai số lượng/ảnh ngoài chương) để giao diện
## chứng minh bộ chặn 10 ảnh. Hàm trả về kết quả kiểm tra, không bao giờ phát bài.
func force_selection(story_id: String, chapter_index: int, ids: Array) -> Dictionary:
	selections[story_id] = {"chapter_index": chapter_index, "image_ids": ids.duplicate()}
	_save()
	var images := ENGINE.chapter_images(comic(story_id), chapter_index)
	return ENGINE.validate_test_selection(images, ids)


func accepted_languages(story_id: String) -> Array:
	var out: Array = []
	for key in accepted.keys():
		var parts: PackedStringArray = str(key).split("|")
		if parts.size() != 2 or str(parts[0]) != story_id:
			continue
		var lang := str(parts[1])
		var row: Dictionary = accepted[key]
		out.append({"language": lang, "name": MARKET.language_short(lang), "translator": str(row.get("name", ""))})
	return out


func contract_language(story_id: String) -> String:
	var rows := accepted_languages(story_id)
	if rows.is_empty():
		return ""
	return str((rows[0] as Dictionary).get("language", ""))

func escrow_for(story_id: String) -> Dictionary:
	if wallet == null:
		return {}
	return wallet.escrow_record(story_id)


# ---------------------------------------------------------------- phụ trợ

func badge_state() -> Dictionary:
	return {
		"author": bool(store.has_author_badge_flag()),
		"translator": bool(store.has_translator_badge_flag()),
		"moderation_locked": bool(store.has_author_badge_flag()) or bool(store.has_translator_badge_flag()),
		"moderation_reason": store.reviewer_conflict_reason(),
		"pairs": active_pairs(),
		"pairs_label": cert_label()
	}


func cert_label() -> String:
	var pairs := active_pairs()
	if pairs.is_empty():
		return "Chưa có chứng chỉ ACTIVE"
	var labels: Array = []
	for pair in pairs:
		labels.append(MARKET.oriented_pair_key_from_label(str(pair)).replace("|", " → ").to_upper())
	return ", ".join(PackedStringArray(labels))


func economy_snapshot() -> Dictionary:
	return {
		"available": wallet.available_leaf,
		"locked": wallet.locked_leaf,
		"total": wallet.ink_on_hand(),
		"ink_per_pi": TYPES.INK_PER_PI
	}


func forget_story(story_id: String) -> void:
	if story_id.is_empty():
		return
	selections.erase(story_id)
	for key in accepted.keys():
		if str(key).split("|")[0] == story_id:
			accepted.erase(key)
	var kept_apps: Array = []
	for raw in applications:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("story_id", "")) == story_id:
			continue
		kept_apps.append(raw)
	applications = kept_apps
	var kept_posts: Array = []
	for raw in published:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == story_id:
			continue
		kept_posts.append(raw)
	published = kept_posts
	_save()


func snapshot() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"applications": applications.duplicate(true),
		"accepted": accepted.duplicate(true),
		"selections": selections.duplicate(true),
		"published": published.duplicate(true),
		"events": events.slice(0, 40)
	}


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(snapshot()))
	file.close()


func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var text := FileAccess.get_file_as_string(save_path)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return
	applications = data.get("applications", [])
	accepted = data.get("accepted", {})
	selections = data.get("selections", {})
	published = data.get("published", [])
	events = data.get("events", [])


func reset_progress() -> void:
	applications.clear()
	accepted.clear()
	selections.clear()
	published.clear()
	events.clear()
	now_offset = 0
	_save()


func reset_simulation_account(user_id: String) -> void:
	if not save_path.begins_with("user://inkbay_sandbox/"):
		return
	var removed := {}
	published = published.filter(func(raw: Variant) -> bool:
		if not (raw is Dictionary): return true
		var row: Dictionary = raw
		var owner_id := str(row.get("author_user_id", row.get("author_id", "")))
		if owner_id == user_id:
			removed[str(row.get("id", row.get("story_id", "")))] = true
			return false
		return true
	)
	applications = applications.filter(func(raw: Variant) -> bool:
		return not (raw is Dictionary) or str((raw as Dictionary).get("applicant_user_id", "")) != user_id
	)
	for key in accepted.keys():
		var row: Variant = accepted[key]
		if row is Dictionary and str(row.get("applicant_user_id", "")) == user_id:
			accepted.erase(key)
	for key in selections.keys():
		var row: Variant = selections[key]
		if row is Dictionary and str(row.get("author_user_id", "")) == user_id:
			selections.erase(key)
	_save()
