class_name NetStore
extends RefCounted

const SAVE_PATH := "user://netchu_save.json"
const CONTENT_PATH := "res://content/library.json"

var stories: Array = []
var chapters: Array = []
var wallet: int = 160000
var unlocks: Dictionary = {}
var progress: Dictionary = {}
var ledger: Array = []
var settings := {"theme": "light", "size": 18, "spacing": 1.8}
var comments: Dictionary = {}


func _init() -> void:
	_load_content()
	_load_save()
	if comments.is_empty():
		_seed_comments()


func _load_content() -> void:
	var text := FileAccess.get_file_as_string(CONTENT_PATH)
	if text.is_empty():
		push_error("Không đọc được nội dung truyện: " + CONTENT_PATH)
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("library.json không hợp lệ")
		return
	stories = parsed.get("stories", [])
	for story in stories:
		var titles: Array = story.get("chapters", [])
		var opening: Array = story.get("body", [])
		for i in titles.size():
			var is_free: bool = i < int(story.get("free_count", 0)) or int(story.get("price", 0)) == 0
			var body: Array = opening if i == 0 else _continuation(story, i + 1, titles[i])
			chapters.append({
				"id": "%s-%d" % [story.get("id", "s"), i + 1],
				"story_id": story.get("id", ""),
				"index": i + 1,
				"title": titles[i],
				"price": 0 if is_free else int(story.get("price", 0)),
				"body": body
			})


func _continuation(story: Dictionary, number: int, title: String) -> Array:
	var hero: String = story.get("hero", "Nhân vật")
	var place: String = story.get("place", "nơi bắt đầu")
	return [
		"%s quay lại %s vào lúc trời chưa quyết định nổi là sáng hay tối. Sau những gì đã xảy ra, mọi thứ ở đây vẫn giữ nguyên một cách kỳ lạ, như thể nơi này không biết chuyện gì đã đổi thay." % [hero, place],
		"Chương %d bắt đầu bằng một chi tiết rất nhỏ: một dấu vết ai đó để lại đêm qua. %s đứng rất lâu trước nó, và hiểu rằng mình không thể giả vờ đi ngang qua thêm một lần nào nữa." % [number, hero],
		"Có những câu hỏi chỉ mở ra khi người ta chịu ở lại lâu hơn một chút. “%s” không phải là câu trả lời, mà là cái cửa đầu tiên trong một hành lang dài hơn %s tưởng." % [title, hero],
		"Trước khi rời đi, %s viết lại một dòng vào sổ tay. Dòng chữ ấy sẽ còn quay lại ở những chương sau, như một lời hứa đã cũ." % hero
	]


func story_by_slug(slug: String) -> Dictionary:
	for story in stories:
		if story.get("slug", "") == slug:
			return story
	return {}


func story_by_id(id: String) -> Dictionary:
	for story in stories:
		if story.get("id", "") == id:
			return story
	return {}


func chapters_of(story_id: String) -> Array:
	var out: Array = []
	for chapter in chapters:
		if chapter.get("story_id", "") == story_id:
			out.append(chapter)
	return out


func get_chapter(story_id: String, index: int) -> Dictionary:
	for chapter in chapters:
		if chapter.get("story_id", "") == story_id and int(chapter.get("index", 0)) == index:
			return chapter
	return {}


func is_unlocked(chapter_id: String) -> bool:
	return unlocks.has(chapter_id)


func can_read(chapter: Dictionary) -> Dictionary:
	if chapter.is_empty():
		return {"ok": false, "reason": "missing"}
	if int(chapter.get("price", 0)) == 0:
		return {"ok": true, "reason": "free"}
	if is_unlocked(str(chapter.get("id", ""))):
		return {"ok": true, "reason": "unlocked"}
	return {"ok": false, "reason": "locked"}


func unlock(chapter: Dictionary) -> String:
	var id := str(chapter.get("id", ""))
	if is_unlocked(id):
		return ""
	var price := int(chapter.get("price", 0))
	if wallet < price:
		return "Số dư không đủ. Cần nạp thêm %s." % UiKit.money(price - wallet)
	wallet -= price
	unlocks[id] = true
	var story := story_by_id(str(chapter.get("story_id", "")))
	ledger.push_front({
		"label": "Mở khoá chương %d — %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))],
		"story": str(story.get("title", "")),
		"amount": -price
	})
	_save()
	return ""


func topup(amount: int) -> void:
	var fee := int(round(float(amount) * 0.0165))
	wallet += amount - fee
	ledger.push_front({
		"label": "Nạp tiền qua VNPay (mô phỏng) · phí %s" % UiKit.money(fee),
		"story": "",
		"amount": amount - fee
	})
	_save()


func progress_of(story_id: String) -> Dictionary:
	return progress.get(story_id, {})


func set_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	progress[story_id] = {"chapter": chapter_index, "ratio": clampf(ratio, 0.0, 1.0)}


func save_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	set_progress(story_id, chapter_index, ratio)
	_save()


func _save() -> void:
	var data := {
		"wallet": wallet,
		"unlocks": unlocks.keys(),
		"progress": progress,
		"settings": settings,
		"ledger": ledger,
		"comments": comments
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	wallet = int(parsed.get("wallet", wallet))
	for id in parsed.get("unlocks", []):
		unlocks[str(id)] = true
	var saved_progress: Dictionary = parsed.get("progress", {})
	for key in saved_progress.keys():
		progress[str(key)] = saved_progress[key]
	var saved_settings: Dictionary = parsed.get("settings", {})
	for key in saved_settings.keys():
		settings[key] = saved_settings[key]
	ledger = parsed.get("ledger", [])
	var saved_comments: Dictionary = parsed.get("comments", {})
	for key in saved_comments.keys():
		comments[str(key)] = saved_comments[key]


func save_settings() -> void:
	_save()


func _seed_comments() -> void:
	comments["s1-1"] = [
		{"name": "Hoàng Nam", "text": "Đoạn phong bì ở bậc thềm đọc mà nổi da gà. Tác giả giữ nhịp rất chắc.", "at": "2 giờ trước"},
		{"name": "Thảo Vy", "text": "Mình đọc chương này lúc một giờ sáng, sai lầm lớn. Hóng chương sau.", "at": "4 giờ trước"},
		{"name": "Đỗ Nam", "text": "Chi tiết chiếc ghế gỗ không ai sửa rất hay — nhỏ thôi mà đủ thấy mười năm.", "at": "5 giờ trước"}
	]
	comments["s1-4"] = [
		{"name": "Lan Chi", "text": "Chương này mình mua rồi, đáng từng đồng.", "at": "hôm qua"}
	]

func comments_for(chapter_id: String) -> Array:
	return comments.get(chapter_id, [])

func add_comment(chapter_id: String, text: String) -> void:
	var list: Array = comments.get(chapter_id, [])
	list.append({"name": "Minh Anh", "text": text, "at": "vừa xong"})
	comments[chapter_id] = list
	_save()


func chapter_by_id(id: String) -> Dictionary:
	for chapter in chapters:
		if str(chapter.get("id", "")) == id:
			return chapter
	return {}

func unlocked_chapters() -> Array:
	var out: Array = []
	for id in unlocks.keys():
		var chapter: Dictionary = chapter_by_id(str(id))
		if not chapter.is_empty():
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out

func reset_all() -> void:
	wallet = 160000
	unlocks.clear()
	progress.clear()
	comments.clear()
	ledger.clear()
	settings = {"theme": "light", "size": 18, "spacing": 1.8}
	_seed_comments()
	_save()
