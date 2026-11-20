class_name NetStore
extends RefCounted

const SAVE_PATH := "user://netchu_save.json"
const CONTENT_PATH := "res://content/library.json"

const AUTHOR_PROFILES := {
	"Hạ Vũ": {"handle": "@havu", "followers": 12400, "verified": true, "color": "#3f5a52", "bio": "Trinh thám ở những nơi có muối trong gió."},
	"Trần Mộc": {"handle": "@tranmoc", "followers": 9800, "verified": true, "color": "#c58a6a", "bio": "Thanh xuân, thư chưa gửi, mùa hạ không mưa."},
	"Linh San": {"handle": "@linsan", "followers": 15600, "verified": true, "color": "#4d6a7a", "bio": "Bản đồ ký ức và học viện mở cổng lúc nửa đêm."},
	"Đỗ Nam": {"handle": "@donam", "followers": 7300, "verified": false, "color": "#8a7a4a", "bio": "Quán trà cuối hẻm, mở lúc bốn giờ sáng."}
}

const CREATOR_SEED := {
	"Hạ Vũ": {"revenue": 2450000, "holding": 620000, "xp": 1850, "rank": "Top 3"},
	"Trần Mộc": {"revenue": 1680000, "holding": 340000, "xp": 1220, "rank": "Top 8"},
	"Linh San": {"revenue": 3120000, "holding": 890000, "xp": 2410, "rank": "Top 1"},
	"Đỗ Nam": {"revenue": 940000, "holding": 180000, "xp": 760, "rank": "Top 15"}
}

var stories: Array = []
var chapters: Array = []
var wallet: int = 160000
var unlocks: Dictionary = {}
var progress: Dictionary = {}
var ledger: Array = []
var settings := {"theme": "sepia", "size": 18, "spacing": 1.9}
var comments: Dictionary = {}

var tokens := {"READ": 0.0, "USDC": 0.0}
var streak := 0
var last_read_day := ""
var xp_pending := 0.0
var xp_lifetime := 0.0
var xp_cycle_cap := 5000.0
var saved: Dictionary = {}
var offline: Dictionary = {}
var passes: Array = []
var read_log: Dictionary = {}
var earn_today: Dictionary = {}
var follows: Dictionary = {}
var reports: Array = []
var edits: Dictionary = {}
var extra_chapters: Array = []
var creator: Dictionary = {}
var creator_author := "Hạ Vũ"
var custom_stories: Array = []


func _init() -> void:
	_load_content()
	_seed_defaults()
	_load_save()
	_apply_edits()
	_apply_extra_chapters()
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


func _seed_defaults() -> void:
	tokens = {"READ": 1240.0, "USDC": 18.50}
	streak = 12
	last_read_day = _today()
	xp_pending = 4820.0
	xp_lifetime = 17620.0
	settings = {"theme": "sepia", "size": 18, "spacing": 1.9}
	creator = CREATOR_SEED.duplicate(true)
	saved = {"s2": true, "s5": true}
	offline = {"s1-1": true, "s1-2": true, "s4-1": true}
	follows = {"Hạ Vũ": true, "Linh San": true}
	progress = {
		"s1": {"chapter": 2, "ratio": 0.38},
		"s2": {"chapter": 3, "ratio": 0.61},
		"s5": {"chapter": 1, "ratio": 0.16}
	}
	passes = [
		{"id": "p1", "kind": "pass", "story_id": "s1", "name": "Hội viên Vàng", "tier": "GOLD", "serial": "#0042", "since": "12/09/2025", "expires": "12/12/2025", "color": "#3f5a52", "perks": ["Đọc sớm 3 ngày", "500 READ mỗi tháng", "Huy hiệu vàng ở bình luận"]},
		{"id": "p2", "kind": "nft", "story_id": "s3", "name": "Người Dẫn Đường", "tier": "EDITION 1/500", "serial": "#0117", "since": "02/10/2025", "expires": "Không hết hạn", "color": "#4d6a7a", "perks": ["Bìa giới hạn", "Chương ngoại truyện", "1.000 XP sáng tác"]},
		{"id": "p3", "kind": "pass", "story_id": "s6", "name": "Hội viên Bạc", "tier": "SILVER", "serial": "#0311", "since": "20/11/2025", "expires": "20/12/2025", "color": "#5a3a6a", "perks": ["Đọc sớm 24 giờ", "Read-to-Earn x2 cuối tuần", "Huy hiệu bạc"]}
	]
	ledger = _sample_ledger()


func _sample_ledger() -> Array:
	return [
		{"label": "Chia doanh thu chương 4 · Người Giữ Đèn Biển", "amount": 42500, "at": "19/11 · 21:04"},
		{"label": "Read-to-Earn 5 chương · Học Viện Bóng Đêm", "amount": 0, "read": 60, "at": "19/11 · 20:12"},
		{"label": "Mua Story Pass · Bản Đồ Những Ngày Đã Mất", "amount": 0, "usdc": -4.90, "at": "18/11 · 09:30"},
		{"label": "Mở khoá chương 4 · Người Giữ Đèn Biển", "amount": -2500, "at": "17/11 · 22:41"},
		{"label": "Nạp tiền qua VNPay (mô phỏng)", "amount": 100000, "at": "15/11 · 08:20"}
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
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out


func get_chapter(story_id: String, index: int) -> Dictionary:
	for chapter in chapters:
		if chapter.get("story_id", "") == story_id and int(chapter.get("index", 0)) == index:
			return chapter
	return {}


func chapter_by_id(id: String) -> Dictionary:
	for chapter in chapters:
		if str(chapter.get("id", "")) == id:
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
		"amount": -price,
		"at": _now()
	})
	_credit_creator(story, price)
	_save()
	return ""


func topup(amount: int) -> void:
	var fee := int(round(float(amount) * 0.0165))
	wallet += amount - fee
	ledger.push_front({
		"label": "Nạp tiền qua VNPay (mô phỏng) · phí %s" % UiKit.money(fee),
		"story": "",
		"amount": amount - fee,
		"at": _now()
	})
	_save()


func progress_of(story_id: String) -> Dictionary:
	return progress.get(story_id, {})


func set_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	progress[story_id] = {"chapter": chapter_index, "ratio": clampf(ratio, 0.0, 1.0)}


func save_progress(story_id: String, chapter_index: int, ratio: float) -> void:
	set_progress(story_id, chapter_index, ratio)
	_save()


func reading_stories() -> Array:
	var out: Array = []
	for story in stories:
		var entry: Dictionary = progress_of(str(story.get("id", "")))
		if entry.is_empty():
			continue
		out.append({"story": story, "progress": entry})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["progress"].get("chapter", 1)) > int(b["progress"].get("chapter", 1)))
	return out


func _save() -> void:
	var data := {
		"version": 2,
		"wallet": wallet,
		"unlocks": unlocks.keys(),
		"progress": progress,
		"settings": settings,
		"ledger": ledger,
		"comments": comments,
		"tokens": tokens,
		"streak": streak,
		"last_read_day": last_read_day,
		"xp_pending": xp_pending,
		"xp_lifetime": xp_lifetime,
		"saved": saved.keys(),
		"offline": offline.keys(),
		"passes": passes,
		"read_log": read_log.keys(),
		"earn_today": earn_today,
		"follows": follows.keys(),
		"reports": reports,
		"edits": edits,
		"extra_chapters": extra_chapters,
		"creator": creator,
		"creator_author": creator_author,
		"custom_stories": custom_stories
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
	ledger = parsed.get("ledger", ledger)
	var saved_comments: Dictionary = parsed.get("comments", {})
	for key in saved_comments.keys():
		comments[str(key)] = saved_comments[key]
	var saved_tokens: Dictionary = parsed.get("tokens", {})
	for key in saved_tokens.keys():
		tokens[str(key)] = float(saved_tokens[key])
	streak = int(parsed.get("streak", streak))
	last_read_day = str(parsed.get("last_read_day", last_read_day))
	xp_pending = float(parsed.get("xp_pending", xp_pending))
	xp_lifetime = float(parsed.get("xp_lifetime", xp_lifetime))
	for id in parsed.get("saved", []):
		saved[str(id)] = true
	for id in parsed.get("offline", []):
		offline[str(id)] = true
	if parsed.has("passes"):
		passes = parsed.get("passes", passes)
	for id in parsed.get("read_log", []):
		read_log[str(id)] = true
	var saved_earn: Dictionary = parsed.get("earn_today", {})
	for key in saved_earn.keys():
		earn_today[str(key)] = saved_earn[key]
	for name in parsed.get("follows", []):
		follows[str(name)] = true
	reports = parsed.get("reports", reports)
	var saved_edits: Dictionary = parsed.get("edits", {})
	for key in saved_edits.keys():
		edits[str(key)] = saved_edits[key]
	extra_chapters = parsed.get("extra_chapters", extra_chapters)
	var saved_creator: Dictionary = parsed.get("creator", {})
	for key in saved_creator.keys():
		creator[str(key)] = saved_creator[key]
	creator_author = str(parsed.get("creator_author", creator_author))
	for custom in parsed.get("custom_stories", []):
		if typeof(custom) != TYPE_DICTIONARY:
			continue
		custom_stories.append(custom)
		if story_by_id(str(custom.get("id", ""))).is_empty():
			stories.append(custom)
	if int(parsed.get("version", 0)) < 2:
		if str(settings.get("theme", "")) == "light":
			settings["theme"] = "dark"
		_migrate_ledger()


func _migrate_ledger() -> void:
	var existing := {}
	for entry in ledger:
		existing[str(entry.get("label", ""))] = true
	for entry in _sample_ledger():
		if not existing.has(str(entry.get("label", ""))):
			ledger.append(entry)


func _apply_edits() -> void:
	for story_id in edits.keys():
		var story := story_by_id(str(story_id))
		if story.is_empty():
			continue
		var data: Dictionary = edits[story_id]
		for key in ["title", "synopsis", "status"]:
			if data.has(key):
				story[key] = data[key]
		if data.has("price"):
			story["price"] = int(data["price"])
		if data.has("pass_price"):
			story["pass_price"] = float(data["pass_price"])
		_sync_chapter_prices(story)


func _sync_chapter_prices(story: Dictionary) -> void:
	var price := int(story.get("price", 0))
	var free_count := int(story.get("free_count", 0))
	for chapter in chapters:
		if str(chapter.get("story_id", "")) != str(story.get("id", "")):
			continue
		if int(chapter.get("index", 0)) > free_count:
			chapter["price"] = price


func _apply_extra_chapters() -> void:
	for extra in extra_chapters:
		var story := story_by_id(str(extra.get("story_id", "")))
		if story.is_empty():
			continue
		var index := int(extra.get("index", 0))
		if index <= 0 or not get_chapter(str(story.get("id", "")), index).is_empty():
			continue
		var body: Array = extra.get("body", [])
		chapters.append({
			"id": "%s-%d" % [story.get("id", ""), index],
			"story_id": story.get("id", ""),
			"index": index,
			"title": str(extra.get("title", "Chương mới")),
			"price": int(extra.get("price", 0)),
			"body": body
		})
		var titles: Array = story.get("chapters", [])
		while titles.size() < index:
			titles.append("Chương mới")
		story["chapters"] = titles


func save_settings() -> void:
	_save()


func comments_for(chapter_id: String) -> Array:
	return comments.get(chapter_id, [])


func add_comment(chapter_id: String, text: String) -> void:
	var list: Array = comments.get(chapter_id, [])
	list.append({"name": "Minh Anh", "text": text, "at": "vừa xong"})
	comments[chapter_id] = list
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


func unlocked_chapters() -> Array:
	var out: Array = []
	for id in unlocks.keys():
		var chapter: Dictionary = chapter_by_id(str(id))
		if not chapter.is_empty():
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0)))
	return out


func authors() -> Array:
	var out: Array = []
	var seen := {}
	for story in stories:
		var name := str(story.get("author", ""))
		if name.is_empty() or seen.has(name):
			continue
		seen[name] = true
		out.append(author_profile(name))
	return out


func author_profile(name: String) -> Dictionary:
	var profile: Dictionary = AUTHOR_PROFILES.get(name, {}).duplicate(true)
	if profile.is_empty():
		profile = {"handle": "", "followers": 0, "verified": false, "color": "#4b4a63", "bio": "Tác giả trên Nét Chữ."}
	profile["name"] = name
	var count := 0
	var reads := 0
	for story in stories:
		if str(story.get("author", "")) == name:
			count += 1
			reads += int(story.get("reads", 0))
	profile["stories"] = count
	profile["reads"] = reads
	return profile


func stories_by_author(name: String) -> Array:
	var out: Array = []
	for story in stories:
		if str(story.get("author", "")) == name:
			out.append(story)
	return out


func is_following(name: String) -> bool:
	return follows.has(name)


func toggle_follow(name: String) -> bool:
	if follows.has(name):
		follows.erase(name)
		_save()
		return false
	follows[name] = true
	_save()
	return true


func is_saved(story_id: String) -> bool:
	return saved.has(story_id)


func toggle_save(story_id: String) -> bool:
	if saved.has(story_id):
		saved.erase(story_id)
		_save()
		return false
	saved[story_id] = true
	_save()
	return true


func saved_stories() -> Array:
	var out: Array = []
	for story in stories:
		if saved.has(str(story.get("id", ""))):
			out.append(story)
	return out


func is_downloaded(chapter_id: String) -> bool:
	return offline.has(chapter_id)


func download_chapter(chapter: Dictionary) -> void:
	var id := str(chapter.get("id", ""))
	if id.is_empty():
		return
	offline[id] = true
	_save()


func remove_download(chapter_id: String) -> void:
	offline.erase(chapter_id)
	_save()


func offline_chapters() -> Array:
	var out: Array = []
	for chapter in chapters:
		if offline.has(str(chapter.get("id", ""))):
			out.append(chapter)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if str(a.get("story_id", "")) == str(b.get("story_id", "")):
			return int(a.get("index", 0)) < int(b.get("index", 0))
		return str(a.get("story_id", "")) < str(b.get("story_id", "")))
	return out


func offline_size_mb() -> String:
	return "%.1f MB" % (float(offline.size()) * 0.18)


func owns_pass(story_id: String) -> bool:
	for pass_item in passes:
		if str(pass_item.get("story_id", "")) == story_id:
			return true
	return false


func pass_for(story_id: String) -> Dictionary:
	for pass_item in passes:
		if str(pass_item.get("story_id", "")) == story_id:
			return pass_item
	return {}


func buy_pass(story: Dictionary) -> String:
	var story_id := str(story.get("id", ""))
	if owns_pass(story_id):
		return "Bạn đã sở hữu Pass của truyện này."
	var price := float(story.get("pass_price", 0.0))
	if price <= 0.0:
		return "Truyện này chưa mở bán Story Pass."
	var balance := float(tokens.get("USDC", 0.0))
	if balance < price:
		return "Không đủ USDC. Cần thêm %.2f USDC." % (price - balance)
	tokens["USDC"] = snappedf(balance - price, 0.01)
	var serial := "#%04d" % (400 + randi() % 600)
	passes.push_front({
		"id": "p_%d" % Time.get_ticks_msec(),
		"kind": "pass",
		"story_id": story_id,
		"name": "Hội viên Độc giả",
		"tier": "PASS",
		"serial": serial,
		"since": _date_label(),
		"expires": "Sau 30 ngày",
		"color": str(story.get("c1", "#4b4a63")),
		"perks": ["Đọc sớm chương mới", "Đọc lại miễn phí toàn bộ", "Huy hiệu độc giả trung thành"]
	})
	ledger.push_front({"label": "Mua Story Pass · %s" % str(story.get("title", "")), "amount": 0, "usdc": -price, "at": _now()})
	_credit_creator(story, int(round(price * 26000.0)))
	_save()
	return ""


func earn_campaign(story: Dictionary) -> Dictionary:
	var campaign: Variant = story.get("read_earn", {})
	if typeof(campaign) != TYPE_DICTIONARY:
		return {}
	return campaign


func earn_rate(story: Dictionary) -> int:
	return int(earn_campaign(story).get("rate", 0))


func earn_cap(story: Dictionary) -> int:
	return int(earn_campaign(story).get("cap", 0))


func earned_today(story_id: String) -> int:
	var entry: Dictionary = earn_today.get(story_id, {})
	if str(entry.get("day", "")) != _today():
		return 0
	return int(entry.get("amount", 0))


func mark_read(chapter: Dictionary) -> Dictionary:
	var result := {"new": false, "xp": 0, "read": 0, "streak": streak}
	var id := str(chapter.get("id", ""))
	if id.is_empty():
		return result
	var story := story_by_id(str(chapter.get("story_id", "")))
	var today := _today()
	if last_read_day != today:
		if last_read_day == _yesterday() or last_read_day.is_empty():
			streak += 1
		else:
			streak = 1
		last_read_day = today
	result["streak"] = streak
	if read_log.has(id):
		return result
	read_log[id] = true
	var xp := 120
	xp_pending += float(xp)
	xp_lifetime += float(xp)
	result["new"] = true
	result["xp"] = xp
	var campaign := earn_campaign(story)
	if not campaign.is_empty():
		var story_id := str(story.get("id", ""))
		var last := earned_today(story_id)
		var cap := int(campaign.get("cap", 0))
		var gain := mini(int(campaign.get("rate", 0)), maxi(0, cap - last))
		if gain > 0:
			tokens["READ"] = float(tokens.get("READ", 0.0)) + float(gain)
			earn_today[story_id] = {"day": today, "amount": last + gain}
			result["read"] = gain
			ledger.push_front({"label": "Read-to-Earn · %s" % str(story.get("title", "")), "amount": 0, "read": gain, "at": _now()})
	_save()
	return result


func claim_reward() -> Dictionary:
	if xp_pending < 1.0:
		return {"ok": false, "message": "Chưa có XP để chốt kỳ này."}
	var claimed := xp_pending
	var reward := snappedf(claimed / 100.0, 0.01)
	var bonus := 25.0 if claimed >= xp_cycle_cap else 0.0
	tokens["READ"] = float(tokens.get("READ", 0.0)) + reward + bonus
	xp_pending = 0.0
	ledger.push_front({
		"label": "Chốt chu kỳ XP · %s XP%s" % [UiKit.group_int(int(round(claimed))), " + thưởng chu kỳ" if bonus > 0.0 else ""],
		"amount": 0,
		"read": reward + bonus,
		"at": _now()
	})
	_save()
	return {"ok": true, "read": reward + bonus, "xp": claimed}


func read_today() -> bool:
	return last_read_day == _today() and not last_read_day.is_empty()


func creator_stats(author: String) -> Dictionary:
	var stats: Dictionary = creator.get(author, {})
	if stats.is_empty():
		stats = {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"}
	return stats


func _credit_creator(story: Dictionary, gross: int) -> void:
	if story.is_empty() or gross <= 0:
		return
	var author := str(story.get("author", ""))
	var stats: Dictionary = creator.get(author, {"revenue": 0, "holding": 0, "xp": 0, "rank": "Mới"})
	var share := int(round(float(gross) * 0.88))
	stats["revenue"] = int(stats.get("revenue", 0)) + share
	stats["holding"] = int(stats.get("holding", 0)) + share
	stats["xp"] = int(stats.get("xp", 0)) + 12
	creator[author] = stats


func request_payout(author: String) -> String:
	var stats: Dictionary = creator.get(author, {})
	var holding := int(stats.get("holding", 0))
	if holding <= 0:
		return "Chưa có số dư khả dụng để rút."
	stats["holding"] = 0
	creator[author] = stats
	ledger.push_front({"label": "Rút tiền về VCB ••1234 · %s" % author, "amount": 0, "payout": holding, "at": _now()})
	_save()
	return ""


func update_story(story_id: String, data: Dictionary) -> void:
	var story := story_by_id(story_id)
	if story.is_empty():
		return
	for key in ["title", "synopsis", "status"]:
		if data.has(key):
			story[key] = data[key]
	if data.has("price"):
		story["price"] = int(data["price"])
	if data.has("pass_price"):
		story["pass_price"] = float(data["pass_price"])
	edits[story_id] = {
		"title": str(story.get("title", "")),
		"synopsis": str(story.get("synopsis", "")),
		"status": str(story.get("status", "")),
		"price": int(story.get("price", 0)),
		"pass_price": float(story.get("pass_price", 0.0))
	}
	_sync_chapter_prices(story)
	_save()


func add_story(author: String, title: String, synopsis: String, genre: String, price: int, pass_price: float, first_chapter: String) -> Dictionary:
	var number := stories.size() + 1
	var story_id := "c%d" % number
	while not story_by_id(story_id).is_empty():
		number += 1
		story_id = "c%d" % number
	var palette := [
		["#3f5a52", "#16241f"],
		["#c58a6a", "#7a3f38"],
		["#4d6a7a", "#1e2c38"],
		["#8a7a4a", "#3c3524"],
		["#6a5478", "#2a2032"],
		["#7a4a4a", "#301c1c"]
	]
	var tone: Array = palette[number % palette.size()]
	var story := {
		"id": story_id,
		"slug": "truyen-moi-%d" % number,
		"title": title,
		"author": author,
		"genre": genre,
		"tags": [genre],
		"status": "Đang ra",
		"featured": false,
		"synopsis": synopsis,
		"c1": tone[0],
		"c2": tone[1],
		"glyph": title.substr(0, 1).to_upper(),
		"reads": 0,
		"rating": 5.0,
		"free_count": 1,
		"price": price,
		"pass_price": pass_price,
		"read_earn": {"rate": 8, "cap": 40},
		"updated": "vừa xong",
		"hero": "Nhân vật",
		"place": "nơi câu chuyện bắt đầu",
		"chapters": [],
		"body": []
	}
	stories.append(story)
	custom_stories.append(story)
	_save()
	add_chapter(story_id, "Chương 1: Mở đầu", first_chapter)
	return story


func add_chapter(story_id: String, title: String, body_text: String) -> Dictionary:
	var story := story_by_id(story_id)
	if story.is_empty():
		return {}
	var existing: Array = chapters_of(story_id)
	var index := existing.size() + 1
	var paragraphs: Array = []
	for block in body_text.split("\n", false):
		var paragraph := block.strip_edges()
		if not paragraph.is_empty():
			paragraphs.append(paragraph)
	if paragraphs.is_empty():
		paragraphs.append("Chương mới vừa được đăng. Nội dung sẽ được cập nhật tiếp.")
	var is_free := index <= int(story.get("free_count", 0)) or int(story.get("price", 0)) == 0
	var chapter := {
		"id": "%s-%d" % [story_id, index],
		"story_id": story_id,
		"index": index,
		"title": title,
		"price": 0 if is_free else int(story.get("price", 0)),
		"body": paragraphs
	}
	chapters.append(chapter)
	var titles: Array = story.get("chapters", [])
	titles.append(title)
	story["chapters"] = titles
	story["updated"] = "vừa xong"
	extra_chapters.append({"story_id": story_id, "index": index, "title": title, "body": paragraphs, "price": chapter["price"]})
	_save()
	return chapter


func report(story_id: String, reason: String) -> void:
	reports.push_front({"story_id": story_id, "reason": reason, "at": _now(), "status": "Đang xem xét"})
	_save()


func is_reported(story_id: String) -> bool:
	for item in reports:
		if str(item.get("story_id", "")) == story_id:
			return true
	return false


func _today() -> String:
	return Time.get_date_string_from_system()


func _yesterday() -> String:
	var now := int(Time.get_unix_time_from_system())
	return Time.get_date_string_from_unix_time(now - 86400)


func _now() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%02d/%02d · %02d:%02d" % [int(d.day), int(d.month), int(d.hour), int(d.minute)]


func _date_label() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%02d/%02d/%04d" % [int(d.day), int(d.month), int(d.year)]


func reset_all() -> void:
	wallet = 160000
	unlocks.clear()
	progress.clear()
	comments.clear()
	ledger.clear()
	settings = {"theme": "sepia", "size": 18, "spacing": 1.9}
	tokens = {"READ": 0.0, "USDC": 0.0}
	streak = 0
	last_read_day = ""
	xp_pending = 0.0
	xp_lifetime = 0.0
	saved.clear()
	offline.clear()
	passes.clear()
	read_log.clear()
	earn_today.clear()
	follows.clear()
	reports.clear()
	edits.clear()
	extra_chapters.clear()
	creator.clear()
	custom_stories.clear()
	creator_author = "Hạ Vũ"
	chapters.clear()
	stories.clear()
	_load_content()
	_seed_defaults()
	_seed_comments()
	_save()
