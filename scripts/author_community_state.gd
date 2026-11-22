class_name AuthorCommunityState
extends RefCounted

const DATA := preload("res://scripts/author_community_data.gd")

static var _seeded := false
static var _posts: Array = []
static var _glossary: Array = []
static var story_filter := "all"
static var language_filter := "all"
static var kind_filter := "all"
static var search_query := ""
static var feed_tab := "unanswered"
static var replying_id := ""
static var reply_draft := ""
static var announcement_tag := "Lịch ra chương"
static var announcement_story := "all"
static var announcement_language := "all"
static var announcement_draft := ""
static var last_hidden_id := ""


static func ensure_demo(stories: Array, saved_terms: Array = []) -> void:
	if _seeded:
		return
	_seeded = true
	_posts = DATA.seed_posts(stories)
	_glossary = DATA.seed_glossary(stories)
	for term in saved_terms:
		var saved: Dictionary = term.duplicate(true)
		saved["status"] = "saved"
		_glossary.push_front(saved)


static func visible_posts(tab_key: String = "") -> Array:
	var result: Array = []
	var pinned: Array = []
	var regular: Array = []
	var selected_tab := tab_key if not tab_key.is_empty() else feed_tab
	var query := search_query.strip_edges().to_lower()
	for post in _posts:
		if bool(post.get("hidden", false)):
			continue
		if story_filter != "all" and str(post.get("story_id", "")) != story_filter:
			continue
		var language := str(post.get("language", ""))
		if language_filter == "original" and not bool(post.get("original", false)):
			continue
		if language_filter == "vi" and language != "vi" and language != "all":
			continue
		if language_filter == "en" and language != "en" and language != "all":
			continue
		var kind := str(post.get("kind", ""))
		if kind_filter != "all" and kind != kind_filter:
			continue
		if not query.is_empty():
			var searchable := "%s %s %s %s %s" % [
				str(post.get("name", "")), str(post.get("story", "")), str(post.get("text", "")),
				str(post.get("tag", "")), str(post.get("language_name", ""))
			]
			if not searchable.to_lower().contains(query):
				continue
		if selected_tab == "unanswered" and (kind == "announcement" or _author_replied(post)):
			continue
		if selected_tab == "mine" and kind != "announcement":
			continue
		if selected_tab == "pinned" and not bool(post.get("pinned", false)):
			continue
		if bool(post.get("pinned", false)):
			pinned.append(post)
		else:
			regular.append(post)
	for post in pinned:
		result.append(post)
	for post in regular:
		result.append(post)
	return result


static func stats() -> Dictionary:
	var posts := visible_posts("all")
	var discussions := 0
	var unanswered := 0
	var announcement_engagement := 0
	for post in posts:
		var kind := str(post.get("kind", ""))
		if kind != "announcement":
			discussions += 1
			if not _author_replied(post):
				unanswered += 1
		else:
			announcement_engagement += int(post.get("likes", 0)) + (post.get("replies", []) as Array).size()
	return {
		"new_followers": 128,
		"follower_change": "+12% so với tuần trước",
		"discussions": discussions,
		"unanswered": unanswered,
		"announcement_engagement": announcement_engagement
	}


static func add_announcement(text: String, stories: Array) -> Dictionary:
	var clean := text.strip_edges()
	if clean.is_empty():
		return {"ok": false, "message": "Hãy nhập nội dung thông báo trước khi đăng."}
	if clean.length() > 500:
		return {"ok": false, "message": "Thông báo tối đa 500 ký tự."}
	var story_id := announcement_story
	var story_title := "Tất cả tác phẩm"
	if story_id != "all":
		for story in stories:
			if str(story.get("id", "")) == story_id:
				story_title = str(story.get("title", "Tác phẩm"))
				break
	var target_language := "all" if announcement_language == "all" else announcement_language
	var language_name := "Tất cả độc giả"
	if target_language == "vi":
		language_name = "Tiếng Việt"
	elif target_language == "en":
		language_name = "Tiếng Anh"
	var post := {
		"id": "community-%d" % Time.get_unix_time_from_system(), "kind": "announcement", "name": "Bạn", "role": "Tác giả",
		"story_id": story_id, "story": story_title, "language": target_language, "language_name": language_name,
		"original": false, "chapter": 0, "time": "Vừa xong", "text": clean,
		"tag": announcement_tag, "likes": 0, "replies": [], "pinned": true, "hidden": false
	}
	_posts.push_front(post)
	announcement_draft = ""
	feed_tab = "all"
	story_filter = "all"
	language_filter = "all"
	kind_filter = "all"
	search_query = ""
	return {"ok": true, "post": post}


static func add_reply(post_id: String, text: String) -> Dictionary:
	var clean := text.strip_edges()
	if clean.is_empty():
		return {"ok": false, "message": "Hãy nhập nội dung phản hồi."}
	if clean.length() > 500:
		return {"ok": false, "message": "Phản hồi tối đa 500 ký tự."}
	for index in _posts.size():
		if str(_posts[index].get("id", "")) != post_id:
			continue
		var responses: Array = _posts[index].get("replies", []).duplicate(true)
		responses.append({"by": "Tác giả", "text": clean})
		_posts[index]["replies"] = responses
		return {"ok": true}
	return {"ok": false, "message": "Không tìm thấy thảo luận này."}


static func toggle_pin(post_id: String) -> bool:
	for index in _posts.size():
		if str(_posts[index].get("id", "")) == post_id:
			_posts[index]["pinned"] = not bool(_posts[index].get("pinned", false))
			return bool(_posts[index]["pinned"])
	return false


static func post_by_id(post_id: String) -> Dictionary:
	for post in _posts:
		if str(post.get("id", "")) == post_id:
			return post
	return {}


static func hide_post(post_id: String) -> bool:
	for index in _posts.size():
		if str(_posts[index].get("id", "")) == post_id:
			_posts[index]["hidden"] = true
			_posts[index]["reported"] = true
			last_hidden_id = post_id
			return true
	return false


static func restore_last_hidden() -> bool:
	if last_hidden_id.is_empty():
		return false
	for index in _posts.size():
		if str(_posts[index].get("id", "")) == last_hidden_id:
			_posts[index]["hidden"] = false
			last_hidden_id = ""
			return true
	return false


static func glossary_items() -> Array:
	return _glossary


static func glossary_item(term_id: String) -> Dictionary:
	for term in _glossary:
		if str(term.get("id", "")) == term_id:
			return term
	return {}


static func update_glossary(term_id: String, status: String) -> bool:
	for index in _glossary.size():
		if str(_glossary[index].get("id", "")) == term_id:
			_glossary[index]["status"] = status
			return true
	return false


static func add_glossary_note(story: Dictionary, source: String, proposal: String, context: String) -> Dictionary:
	var clean_source := source.strip_edges()
	var clean_proposal := proposal.strip_edges()
	if clean_source.is_empty() or clean_proposal.is_empty():
		return {"ok": false, "message": "Cần nhập thuật ngữ gốc và đề xuất chuyển ngữ."}
	var id := "term-%d" % Time.get_unix_time_from_system()
	var item := {
		"id": id, "story_id": str(story.get("id", "")), "story": str(story.get("title", "Tác phẩm")),
		"source": clean_source, "proposal": clean_proposal, "context": context.strip_edges(),
		"from": "Ghi chú của tác giả", "status": "saved"
	}
	_glossary.push_front(item)
	return {"ok": true, "item": item}


static func _author_replied(post: Dictionary) -> bool:
	for response in post.get("replies", []):
		if str(response.get("by", "")) == "Tác giả":
			return true
	return false
