class_name PublishStoryState
extends RefCounted

## Nối engine thuần với NetStore, WalletState và AuthorPublishState.
## Một đường cọc duy nhất: AuthorPublishState.publish_story (tự chống trừ trùng).

const ENGINE = preload("res://scripts/publish_story_engine.gd")
const STORIES = preload("res://scripts/author_stories_state.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")

var store: Variant
var wallet: WalletState
var author_publish: AuthorPublishState
var author := ""


func initialize(p_store: Variant, p_wallet: WalletState, p_author_publish: AuthorPublishState, p_author: String) -> void:
	store = p_store
	wallet = p_wallet
	author_publish = p_author_publish
	author = p_author


func available_ink() -> float:
	return float(wallet.available_leaf) if wallet != null else 0.0


func escrow_preview() -> Dictionary:
	return ENGINE.escrow_preview(available_ink())


func validate(draft: Dictionary) -> Dictionary:
	return ENGINE.validate(draft, available_ink())


func publish(draft: Dictionary) -> Dictionary:
	var check := validate(draft)
	if not bool(check.get("ok", false)):
		return check
	if author_publish != null:
		var penalty: Dictionary = ViolationPenaltyEngine.can_publish_new(author_publish.escrows(), int(Time.get_unix_time_from_system()))
		if not bool(penalty.get("ok", true)):
			return {"ok": false, "code": "ban", "message": str(penalty.get("message", "Đang trong thời hạn phạt đăng truyện mới.")), "ban": penalty.get("ban", {})}
	if str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC:
		return _publish_comic(draft)
	return _publish_novel(draft)


func _proof(draft: Dictionary) -> Dictionary:
	var origin := PUBLISH_TYPES.normalize_origin(draft.get("origin", ENGINE.ORIGINAL))
	var source: Variant = draft.get("web2", {}) if origin == ENGINE.WEB2 else {}
	return AuthorPublishEngine.proof_payload_from_source(origin, source if typeof(source) == TYPE_DICTIONARY else {}, str(draft.get("web2_code", "")))


func _publish_novel(draft: Dictionary) -> Dictionary:
	var payload := ENGINE.novel_payload(draft, author)
	var story: Dictionary = store.create_author_story(author, payload, true)
	var story_id := str(story.get("id", ""))
	if story_id.is_empty():
		return {"ok": false, "code": "store", "message": "Không thể tạo tác phẩm. Hãy thử lại."}
	var chapter_body := str(draft.get("chapter_body", "")).strip_edges()
	if not chapter_body.is_empty():
		store.add_chapter(story_id, str(draft.get("chapter_title", "Chương 1: Mở đầu")), chapter_body)
	var funded: Dictionary = author_publish.publish_story(store.story_by_id(story_id), _proof(draft))
	if not bool(funded.get("ok", false)):
		store.update_story(story_id, {"status": "Bản nháp"})
		return {"ok": false, "code": "escrow", "message": str(funded.get("message", "Không thể khóa ký quỹ 1.000 INK."))}
	if wallet != null:
		wallet.save_now()
	return _published(story_id, story, funded, draft, "Đã xuất bản truyện chữ")


func _publish_comic(draft: Dictionary) -> Dictionary:
	var comic_id := _next_story_id()
	var author_id := str(store.author_account_id(author)) if store.has_method("author_account_id") else ""
	var record := ENGINE.comic_record(comic_id, draft, author, author_id)
	var funded: Dictionary = author_publish.publish_story(record, _proof(draft))
	if not bool(funded.get("ok", false)):
		return {"ok": false, "code": "escrow", "message": str(funded.get("message", "Không thể khóa ký quỹ 1.000 INK."))}
	if store.has_method("register_comic"):
		store.register_comic(record)
	else:
		return {"ok": false, "code": "store", "message": "Kho truyện không nhận truyện tranh."}
	if wallet != null:
		wallet.save_now()
	return _published(comic_id, record, funded, draft, "Đã xuất bản truyện tranh")


func _published(story_id: String, story: Dictionary, funded: Dictionary, draft: Dictionary, prefix: String) -> Dictionary:
	var escrow: Dictionary = funded.get("escrow", {})
	var message := "%s, khóa %s INK ký quỹ %d ngày. %s." % [prefix, UiKit.token(ENGINE.ESCROW_INK), ENGINE.ESCROW_DAYS, ENGINE.chapter_pricing_label(draft)]
	if bool(funded.get("already_funded", false)):
		message = "%s. %s" % [prefix, str(funded.get("message", "Ký quỹ 1.000 INK đã thu một lần; không đặt cọc lại."))]
	if bool(funded.get("badge_activated", false)):
		message += " Huy hiệu Tác giả đã bật."
	return {
		"ok": true,
		"code": "ok",
		"message": message,
		"story_id": story_id,
		"story": story,
		"escrow": escrow,
		"format": str(draft.get("format", ENGINE.NOVEL)),
		"badge_activated": bool(funded.get("badge_activated", false)),
		"free_chapters_count": maxi(0, int(draft.get("free_chapters_count", 0))),
		"chapter_price_ink": maxf(0.0, float(draft.get("chapter_price_ink", 0.0)))
	}


func _next_story_id() -> String:
	var number: int = int(store.stories.size()) + 1 if store != null else 1
	var guard := 0
	while guard < 500:
		var candidate := "c%d" % number
		if store.story_by_id(candidate).is_empty():
			return candidate
		number += 1
		guard += 1
	return "c%d" % (int(Time.get_unix_time_from_system()) % 100000)
