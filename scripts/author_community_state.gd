class_name AuthorCommunityState
extends RefCounted

const DATA := preload("res://scripts/author_community_data.gd")

static var _seeded := false
static var _posts: Array = []
static var _glossary: Array = []
static var _author := ""
static var _accounts: Dictionary = {}
static var _store: Variant = null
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


## Mỗi tài khoản có feed và thuật ngữ riêng. Chỉ tài khoản mẫu mới nhận bài
## minh hoạ; tác giả thật chỉ thấy bình luận thật trên chính tác phẩm của mình.
static func ensure_demo(store: NetStore, author: String, stories: Array, saved_terms: Array = []) -> void:
	var selected := author.strip_edges()
	if selected != _author:
		_author = selected
		_store = store
		var saved_bucket: Variant = _accounts.get(selected, {})
		if typeof(saved_bucket) == TYPE_DICTIONARY:
			_posts = (saved_bucket as Dictionary).get("posts", [])
			_glossary = (saved_bucket as Dictionary).get("glossary", [])
			_seeded = bool((saved_bucket as Dictionary).get("seeded", false))
		else:
			_posts = []
			_glossary = []
			_seeded = false
	elif _store == null:
		_store = store
	if _seeded:
		_remember()
		return
	_seeded = true
	if store != null and store.is_seeded_author(selected):
		_posts = DATA.seed_posts(stories)
		_glossary = DATA.seed_glossary(stories)
	else:
		_posts = _posts_from_store_comments(store, stories)
		_glossary = []
	for term in saved_terms:
		var saved: Dictionary = term.duplicate(true)
		saved["status"] = "saved"
		_glossary.push_front(saved)
	_remember()


static func _remember() -> void:
	_accounts[_author] = {"posts": _posts, "glossary": _glossary, "seeded": _seeded}


static func _posts_from_store_comments(store: NetStore, stories: Array) -> Array:
	var out: Array = []
	if store == null:
		return out
	for story in stories:
		var story_id := str(story.get("id", ""))
		for chapter in store.chapters_of(story_id):
			var chapter_id := str(chapter.get("id", ""))
			for comment in store.comments_for(chapter_id):
				var text := str(comment.get("text", "")).strip_edges()
				if text.is_empty():
					continue
				out.append({
					"id": "comment-%s-%d" % [chapter_id, out.size()],
					"kind": "chapter", "name": str(comment.get("name", "Độc giả")), "role": "Độc giả",
					"story_id": story_id, "story": str(story.get("title", "Tác phẩm")),
					"language": "vi", "language_name": "Tiếng Việt", "original": true,
					"chapter": int(chapter.get("index", 0)), "time": str(comment.get("at", "mới đây")),
					"text": text, "tag": "", "likes": 0, "replies": [], "pinned": false, "hidden": false
				})
	return out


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
	var followers := 0
	if _store != null and not _author.is_empty():
		followers = int(_store.author_profile(_author).get("new_followers", 0))
	return {
		"new_followers": followers,
		"follower_change": ("+%d so với 7 ngày" % followers) if followers > 0 else "Chưa ghi nhận biến động",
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
