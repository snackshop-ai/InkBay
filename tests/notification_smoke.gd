extends RefCounted

const ENGINE := preload("res://scripts/notification_engine.gd")

class TestStore:
	var settings := {}
	var extra_chapters := [
		{"story_id": "followed", "index": 1, "title": "Mới", "published_at": 100},
		{"story_id": "followed", "index": 2, "title": "Cũ"},
		{"story_id": "other", "index": 1, "title": "Không theo dõi", "published_at": 200},
		{"story_id": "own", "index": 1, "title": "Của mình", "published_at": 300}
	]
	func story_by_id(story_id: String) -> Dictionary:
		var authors := {"followed": "A", "other": "B", "own": "Me"}
		return {"id": story_id, "title": story_id, "author": authors.get(story_id, "")}
	func is_following(author: String) -> bool:
		return author == "A" or author == "Me"
	func is_saved(_story_id: String) -> bool:
		return false
	func author_account_id(author: String) -> String:
		return author
	func current_author_account_id() -> String:
		return "Me"
	func translator_hiring_applications() -> Array:
		return []

class TestVault:
	var translation: Array = []
	func ledger_entries() -> Array:
		return [
			{"label": "Của ví", "change": 5.0, "at_unix": 10},
			{"label": "Ví khác", "change": 10.0, "external": true},
			{"label": "Giao dịch Pi", "change": 2.0, "unit": "Pi"},
			{"label": "Không đổi", "change": 0.0}
		]

class TestReports:
	var cases := [
		{"id": "mine", "story_title": "Của tôi", "window_started_at": 50},
		{"id": "other", "story_title": "Người khác"}
	]
	func is_author_of(_case_data: Dictionary) -> bool:
		return false
	func has_reported(case_id: String) -> bool:
		return case_id == "mine"
	func has_voted(_case_id: String) -> bool:
		return false
	func status_label(_case_data: Dictionary) -> String:
		return "Đang xử lý"
	func countdown_text(_case_data: Dictionary) -> String:
		return "Còn hạn"
	func case_stage(_case_data: Dictionary) -> String:
		return "done"

class TestAuthor:
	func active_escrows() -> Array:
		return []
	func escrows() -> Array:
		return []


func run() -> Dictionary:
	var result := {}
	var rows := []
	for index in ENGINE.CATEGORIES.size():
		rows.append({"category": ENGINE.CATEGORIES[index], "at": index})
	rows.append({"category": "unknown", "at": 100})
	var defaults: Array = ENGINE.filter_entries(rows, {})
	_check(result, "default_and_unknown", defaults.size() == 4 and int(defaults[0].at) == 3)
	for category in ENGINE.CATEGORIES:
		# Khóa phân loại cũ trong settings đã lưu phải bị bỏ qua hoàn toàn.
		var stale: Array = ENGINE.filter_entries(rows, {category: false})
		_check(result, "stale_" + category + "_ignored", stale.size() == 4)
	_check(result, "master_off_blocks", ENGINE.filter_entries(rows, {"notify_all": false}).is_empty())
	var store := TestStore.new()
	var vault := TestVault.new()
	var reports := TestReports.new()
	var author := TestAuthor.new()
	var entries: Array = ENGINE.collect(store, vault, reports, author)
	_check(result, "only_relevant_sources", entries.size() == 3)
	_check(result, "chapter_has_real_timestamp", entries.any(func(row: Dictionary) -> bool: return row.category == "notify_chapters" and row.at == 100))
	_check(result, "only_participating_case", entries.any(func(row: Dictionary) -> bool: return row.category == "notify_reports" and row.title.contains("Của tôi")))
	_check(result, "only_ink_wallet", entries.any(func(row: Dictionary) -> bool: return row.category == "notify_ink_balance" and row.title == "Của ví"))
	var all_have_ids := not entries.is_empty()
	for entry in entries:
		if str(entry.get("id", "")).length() != 32:
			all_have_ids = false
	_check(result, "entries_have_stable_ids", all_have_ids)
	store.settings = {"notify_all": false}
	_check(result, "collect_respects_master_switch", ENGINE.collect(store, vault, reports, author).is_empty())
	var failed := 0
	for key in result:
		if str(key).begins_with("failed_"):
			failed += 1
	result["smoke_total"] = 11
	result["smoke_failed_count"] = failed
	result["smoke_passed"] = failed == 0
	return result


func _check(result: Dictionary, name: String, passed: bool) -> void:
	if not passed:
		result["failed_" + name] = "Không đạt"
