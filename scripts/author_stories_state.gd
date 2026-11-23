class_name AuthorStoriesState
extends RefCounted

const DATA = preload("res://scripts/author_stories_data.gd")

static func ensure_demo(store: NetStore, author: String) -> void:
	var marker := "author_stories_demo_seeded_%s" % author
	# Chỉ tài khoản mẫu mới có bản nháp minh hoạ. Độc giả/tác giả thật chỉ thấy
	# đúng tác phẩm do chính tài khoản đó đăng.
	if not store.is_seeded_author(author):
		_cleanup_legacy_draft(store, author)
		store.translator[marker] = true
		store._save()
		return
	if bool(store.translator.get(marker, false)):
		return
	var authored := store.stories_by_author(author)
	for story in authored:
		var defaults := {}
		if not story.has("source_language"):
			defaults["source_language"] = "vi"
		if not story.has("author_pen_name"):
			defaults["author_pen_name"] = author
		if not story.has("cover_preset_id"):
			defaults["cover_preset_id"] = "harbor"
		if not story.has("default_chapter_price_leaf"):
			defaults["default_chapter_price_leaf"] = 10 if int(story.get("price", 0)) > 0 else 0
		if not story.has("open_for_translation"):
			defaults["open_for_translation"] = str(story.get("id", "")) == str(authored[0].get("id", ""))
		if not story.has("author_pct"):
			defaults["author_pct"] = 60
		if not story.has("translator_pct"):
			defaults["translator_pct"] = 30
		if not story.has("platform_pct"):
			defaults["platform_pct"] = 10
		if not defaults.is_empty():
			store.update_story(str(story.get("id", "")), defaults)
	var draft_exists := false
	for story in authored:
		if str(story.get("status", "")) == "Bản nháp":
			draft_exists = true
			break
	if not draft_exists:
		var draft := store.create_author_story(author, {
			"title": "Thư gửi ngày chưa tới",
			"synopsis": "Trong căn phòng nhỏ nhìn ra con hẻm đầy nắng, một lá thư chưa gửi khiến An quay lại với những điều mình từng bỏ quên.",
			"primary_genre": "Đời thường",
			"secondary_genres": ["Ngôn tình"],
			"tags": ["Chữa lành", "Trọng sinh"],
			"source_language": "vi",
			"author_pen_name": author,
			"cover_preset_id": "paper",
			"free_chapters_count": 3,
			"default_chapter_price_leaf": 8,
			"open_for_translation": false,
			"author_pct": 60,
			"translator_pct": 30,
			"platform_pct": 10,
			"rights_confirmed": false
		}, false)
		if not draft.is_empty():
			authored.append(draft)
	store.translator[marker] = true
	store._save()


## Dọn bản nháp mẫu "Thư gửi ngày chưa tới" do bản cũ tự tạo cho mọi tài khoản.
static func _cleanup_legacy_draft(store: NetStore, author: String) -> void:
	var fake_synopsis := "Trong căn phòng nhỏ nhìn ra con hẻm đầy nắng, một lá thư chưa gửi"
	var keep: Array = []
	var removed: Array = []
	for story in store.stories:
		var story_id := str(story.get("id", ""))
		var is_legacy: bool = (
			str(story.get("author", "")) == author
			and str(story.get("title", "")) == "Thư gửi ngày chưa tới"
			and str(story.get("status", "")) == "Bản nháp"
			and str(story.get("synopsis", "")).begins_with(fake_synopsis)
			and store.chapters_of(story_id).is_empty()
		)
		if is_legacy:
			removed.append(story_id)
		else:
			keep.append(story)
	if removed.is_empty():
		return
	store.stories = keep
	var custom: Array = []
	for story in store.custom_stories:
		if not (str(story.get("id", "")) in removed):
			custom.append(story)
	store.custom_stories = custom

static func validate(payload: Dictionary, publish_now: bool, deposit_leaf: float, require_deposit: bool = true) -> String:
	var title := str(payload.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return "Tên truyện cần từ 3 đến 120 ký tự."
	var synopsis := str(payload.get("synopsis", "")).strip_edges()
	if publish_now and synopsis.length() < 50:
		return "Tóm tắt cần ít nhất 50 ký tự để xuất bản."
	if str(payload.get("primary_genre", "")).is_empty():
		return "Hãy chọn thể loại chính."
	if (payload.get("secondary_genres", []) as Array).size() > 2:
		return "Chỉ chọn tối đa 2 thể loại phụ."
	if float(payload.get("default_chapter_price_leaf", 0.0)) < 0.0:
		return "Giá mở khóa không thể nhỏ hơn 0 INK."
	if bool(payload.get("open_for_translation", false)):
		var author_pct := float(payload.get("author_pct", 60.0))
		var translator_pct := float(payload.get("translator_pct", 30.0))
		var platform_pct := float(payload.get("platform_pct", 10.0))
		if not is_equal_approx(author_pct + translator_pct + platform_pct, 100.0):
			return "Tỷ lệ chia Tác giả / Dịch giả / Nền tảng phải đủ 100%."
		if not is_equal_approx(platform_pct, 10.0):
			return "Phần chia nền tảng cố định ở mức 10%."
	if publish_now and not bool(payload.get("rights_confirmed", false)):
		return "Xác nhận quyền tác giả và quy tắc xuất bản trước khi đăng."
	var origin := AuthorPublishTypes.normalize_origin(payload.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
	if origin == AuthorPublishTypes.WEB2_SOURCE:
		var source_error := AuthorPublishEngine.validate_publish_source(origin, payload.get("web2_source", {}), str(payload.get("web2_code", "")))
		if not source_error.is_empty():
			return source_error
	if publish_now and require_deposit and deposit_leaf < DATA.REQUIRED_DEPOSIT_INK:
		return "Cần đủ %s INK ký quỹ 90 ngày trước khi xuất bản." % UiKit.token(DATA.REQUIRED_DEPOSIT_INK)
	return ""

static func save_story(store: NetStore, author: String, payload: Dictionary, publish_now: bool) -> Dictionary:
	var validation_payload := payload.duplicate(true)
	var story_id := str(payload.get("story_id", ""))
	var current_story := store.story_by_id(story_id) if not story_id.is_empty() else {}
	var requires_publish_validation := publish_now and (current_story.is_empty() or str(current_story.get("status", "")) == "Bản nháp")
	var escrow_funded := bool(payload.get("escrow_funded", false))
	if publish_now and not escrow_funded and float(payload.get("deposit_leaf", 0.0)) < DATA.REQUIRED_DEPOSIT_INK:
		return {"ok": false, "message": "Cần đủ %s INK ký quỹ 90 ngày trước khi xuất bản." % UiKit.token(DATA.REQUIRED_DEPOSIT_INK)}
	if not current_story.is_empty() and not requires_publish_validation:
		validation_payload["rights_confirmed"] = true
	var error := validate(validation_payload, requires_publish_validation, float(payload.get("deposit_leaf", 0.0)), not escrow_funded)
	if not error.is_empty():
		return {"ok": false, "message": error}
	if not story_id.is_empty():
		var update := payload.duplicate(true)
		update.erase("story_id")
		if not publish_now:
			update["status"] = "Bản nháp"
		elif str(current_story.get("status", "")) == "Bản nháp":
			update["status"] = "Đang ra"
		else:
			update["status"] = str(current_story.get("status", "Đang ra"))
		store.update_story(story_id, update)
		return {"ok": true, "story": store.story_by_id(story_id)}
	var story := store.create_author_story(author, payload, publish_now)
	if story.is_empty():
		return {"ok": false, "message": "Không thể lưu tác phẩm. Hãy thử lại."}
	return {"ok": true, "story": story}

static func filtered(store: NetStore, author: String, query: String, filter_key: String) -> Array:
	var result: Array = []
	var normalized := query.strip_edges().to_lower()
	for story in store.stories_by_author(author):
		var status := str(story.get("status", "Đang ra"))
		if filter_key == "ongoing" and status != "Đang ra":
			continue
		if filter_key == "draft" and status != "Bản nháp":
			continue
		if filter_key == "done" and status != "Hoàn thành":
			continue
		if filter_key == "translation" and not bool(story.get("open_for_translation", false)):
			continue
		if not normalized.is_empty() and not str(story.get("title", "")).to_lower().contains(normalized):
			continue
		result.append(story)
	return result

static func toggle_translation(store: NetStore, story_id: String) -> Dictionary:
	var story := store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện."}
	var enabled := not bool(story.get("open_for_translation", false))
	store.update_story(story_id, {"open_for_translation": enabled})
	var hub: Dictionary = AuthorTranslationState.ensure(store, str(story.get("author", store.creator_author)))
	for job in hub.get("jobs", []):
		if str(job.get("story_id", "")) == story_id:
			AuthorTranslationState.set_job_status(store, str(story.get("author", store.creator_author)), str(job.get("id", "")), AuthorTranslationTypes.JOB_OPEN if enabled else AuthorTranslationTypes.JOB_CLOSED)
	store._save()
	return {"ok": true, "enabled": enabled, "message": "Đã mở nhận hồ sơ dịch giả." if enabled else "Đã tạm dừng tuyển dịch giả."}

static func toggle_status(store: NetStore, story_id: String) -> Dictionary:
	var story := store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện."}
	var next_status := "Bản nháp" if str(story.get("status", "")) == "Đang ra" else "Đang ra"
	store.update_story(story_id, {"status": next_status})
	return {"ok": true, "status": next_status}
