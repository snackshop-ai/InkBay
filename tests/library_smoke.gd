extends RefCounted

## Kiểm thử Tủ sách InkBay: tab, lọc định dạng/ngôn ngữ/tìm kiếm, thứ tự,
## vị thế Stake theo tài khoản và tóm tắt Vai trò của tôi. Chỉ dùng dữ liệu
## giả trong bộ nhớ, không đọc/ghi user:// và không phát sinh INK.

const ENGINE := preload("res://scripts/library_engine.gd")
const TYPES := preload("res://scripts/explore_types.gd")


class InMemoryAccountStore extends NetStore:
	func _load_save() -> void:
		pass

	func _save() -> bool:
		return true


class StubStore extends RefCounted:
	var stories: Array = [
		{
			"id": "s1", "slug": "nguoi-giu-den-bien", "title": "Người Giữ Đèn Biển",
			"author": "Hạ Vũ", "genre": "Trinh thám", "tags": ["Đô thị"],
			"status": "Đang ra", "format": "NOVEL", "origin": "ORIGINAL_CREATION",
			"source_language": "vi", "reads": 1200
		},
		{
			"id": "s2", "slug": "mua-ha-khong-co-mua", "title": "Mùa Hạ Không Có Mưa",
			"author": "Trần Mộc", "genre": "Lãng mạn", "tags": ["Học đường"],
			"status": "Đang ra", "origin": "WEB2_SOURCE", "format": "NOVEL",
			"source_language": "vi", "reads": 3400
		},
		{
			"id": "s3", "slug": "truyen-tranh-mau", "title": "Truyện Tranh Mẫu",
			"author": "An Nhiên", "genre": "Kỳ ảo", "tags": ["Phiêu lưu"],
			"status": "Đang ra", "format": "COMIC", "is_comic": true,
			"origin": "ORIGINAL_CREATION", "source_language": "zh", "reads": 900
		},
		{
			"id": "s4", "slug": "ban-nhap", "title": "Bản Nháp",
			"author": "Hạ Vũ", "genre": "Hài hước", "tags": [],
			"status": "Bản nháp", "origin": "ORIGINAL_CREATION", "format": "NOVEL",
			"source_language": "vi", "reads": 0
		}
	]

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"}]
		if story_id == "s1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
			out.append({"code": "ja", "name": "日本語", "status": "Đang thẩm định", "translator": "Ẩn danh"})
		elif story_id == "s2":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Lan"})
			out.append({"code": "ko", "name": "한국어", "status": "Đã xuất bản", "translator": "Hae"})
		return out

	func has_author_badge_flag() -> bool:
		return true

	func has_translator_badge_flag() -> bool:
		return true

	func stories_by_author(author_name: String) -> Array:
		var out: Array = []
		for story in stories:
			if str(story.get("author", "")) == author_name:
				out.append(story)
		return out

	func translator_projects() -> Array:
		return [{
			"id": "tp1", "story_id": "s1", "story": "Người Giữ Đèn Biển",
			"author": "Hạ Vũ", "code": "en", "name": "English",
			"chapters_done": 3, "chapters_total": 5, "status": "Đang dịch"
		}]

	func translator_contracts() -> Array:
		return [
			{"id": "c1", "story_title": "Người Giữ Đèn Biển", "author": "Hạ Vũ", "language": "en", "status": "ACCEPTED_ACTIVE_CONTRACT", "deposit_ink": 200.0, "revenue_lock_days": 90},
			{"id": "c2", "story_title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "language": "en", "status": "TERMINATED"}
		]


class StubStaking extends RefCounted:
	var totals := {"s1": 1200.0, "s2": 500.0, "s3": 2500.0, "s4": 0.0}

	func ranking_for(story_id: String) -> Dictionary:
		return {"total_staked_leaf": float(totals.get(story_id, 0.0))}


func run() -> Dictionary:
	var out: Dictionary = {}
	var store := StubStore.new()
	var staking := StubStaking.new()
	_check_tabs(out, store, staking)
	_check_languages(out, store)
	_check_filters(out, store, staking)
	_check_card_ui(out)
	_check_sorting(out, store, staking)
	_check_stakes(out)
	_check_progress(out, store)
	_check_roles(out, store)
	_check_current_author_works_and_access(out)
	out["smoke_total"] = _bool_count(out)
	var failed := 0
	for key in out.keys():
		if bool(out[key]) == false:
			failed += 1
	out["smoke_failed_count"] = failed
	out["smoke_passed"] = failed == 0
	return out


func _check_tabs(out: Dictionary, store: StubStore, staking: StubStaking) -> void:
	out["tab_all_maps_to_saved"] = ENGINE.normalize_tab("all") == ENGINE.TAB_SAVED
	out["tab_unlocked_maps_to_saved"] = ENGINE.normalize_tab("unlocked") == ENGINE.TAB_SAVED
	out["tab_reading_kept"] = ENGINE.normalize_tab("reading") == ENGINE.TAB_READING
	out["tab_roles_kept"] = ENGINE.normalize_tab("roles") == ENGINE.TAB_ROLES
	out["tab_unknown_falls_back"] = ENGINE.normalize_tab("xyz") == ENGINE.TAB_SAVED
	out["tab_labels"] = ENGINE.tab_label("staked") == "Đã Stake" and ENGINE.tab_label("roles") == "Tác phẩm của tôi"
	var counts := ENGINE.shelf_counts(["s1", "s2"], ["s2", "s3"], ["s1"], 0)
	out["shelf_counts_saved"] = int(counts.get(ENGINE.TAB_SAVED, -1)) == 2
	out["shelf_counts_reading"] = int(counts.get(ENGINE.TAB_READING, -1)) == 2
	out["shelf_counts_staked"] = int(counts.get(ENGINE.TAB_STAKED, -1)) == 1


func _check_languages(out: Dictionary, store: StubStore) -> void:
	var story: Dictionary = store.stories[0]
	var languages := ENGINE.story_languages(store, story)
	out["original_vietnamese_not_filtered"] = not languages.has("vi")
	out["published_translation_listed"] = languages.has("en")
	out["unpublished_translation_hidden"] = not languages.has("ja")
	var comic: Dictionary = store.stories[2]
	out["original_source_language_listed"] = ENGINE.story_languages(store, comic).has("zh")
	out["language_options_labels"] = _has_option(ENGINE.language_options(store, store.stories), "en", "Tiếng Anh")
	out["language_match_original_source"] = ENGINE.language_matches(store, comic, "zh")
	out["language_match_published_translation"] = ENGINE.language_matches(store, story, "en")
	out["language_reject_missing"] = not ENGINE.language_matches(store, comic, "en")
	out["language_all_matches"] = ENGINE.language_matches(store, comic, "all")


func _check_filters(out: Dictionary, store: StubStore, staking: StubStaking) -> void:
	var all_stories: Array = store.stories
	out["format_novel"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_NOVEL, "all", "").size() == 3
	out["format_comic"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_COMIC, "all", "").size() == 1
	out["format_all"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "all", "").size() == 4
	out["query_title"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "all", "Người Giữ").size() == 1
	out["query_author"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "all", "Trần Mộc").size() == 1
	out["query_no_match"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "all", "khong-ton-tai").is_empty()
	out["language_filter_vi_translation"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "ko", "").size() == 1
	out["hidden_story_removed"] = ENGINE.filter_stories(all_stories, store, TYPES.FORMAT_ALL, "all", "", {"s1": true}).size() == 3


func _check_card_ui(out: Dictionary) -> void:
	var labels: Array = []
	for row in ENGINE.format_filter_options():
		labels.append(str(row[0]))
	out["format_filter_labels"] = labels == ["Tất cả", "Truyện chữ", "Truyện tranh"]
	out["format_filter_labels_plain"] = not str(labels).contains("NOVEL") and not str(labels).contains("COMIC")
	out["story_card_action_count"] = ENGINE.CARD_ACTIONS.size() == 3
	out["story_card_action_labels"] = ENGINE.CARD_ACTIONS == ["Chi tiết", "Stake", "Bỏ lưu"]


func _check_sorting(out: Dictionary, store: StubStore, staking: StubStaking) -> void:
	var stories: Array = [store.stories[0], store.stories[2]]
	var progress := {"s1": {"chapter": 1, "ratio": 0.0, "last_read_at": 10}, "s3": {"chapter": 4, "ratio": 0.0, "last_read_at": 50}}
	var counts := {"s1": 5, "s3": 10}
	var recent := ENGINE.sort_stories(stories, progress, counts, staking, ENGINE.SORT_RECENT)
	out["sort_recent"] = str(recent[0].get("id", "")) == "s3"
	var by_stake := ENGINE.sort_stories(stories, progress, counts, staking, ENGINE.SORT_HIGHEST_STAKE)
	out["sort_highest_stake"] = str(by_stake[0].get("id", "")) == "s3"
	var by_new := ENGINE.sort_stories(stories, progress, counts, staking, ENGINE.SORT_NEW_CHAPTERS)
	out["sort_new_chapters"] = str(by_new[0].get("id", "")) == "s3"
	out["new_chapters_count"] = ENGINE.new_chapters_count(progress["s3"], 10) == 6
	var alphabetical := ENGINE.sort_stories(stories, progress, counts, staking, ENGINE.SORT_SAVED)
	out["sort_saved_alphabetical"] = str(alphabetical[0].get("id", "")) == "s1"


func _check_stakes(out: Dictionary) -> void:
	var positions := [
		{"story_id": "s1", "actor_id": "current_account", "status": "active", "amount_leaf": 120.0},
		{"story_id": "s1", "actor_id": "current_account", "status": "active", "amount_leaf": 80.0},
		{"story_id": "s2", "actor_id": "current_account", "status": "refunded", "amount_leaf": 50.0},
		{"story_id": "s3", "actor_id": "other_account", "status": "active", "amount_leaf": 900.0}
	]
	var ids := ENGINE.staked_story_ids(positions, "current_account")
	out["staked_ids_only_active_account"] = ids.size() == 1 and str(ids[0]) == "s1"
	out["staked_total_sums_positions"] = is_equal_approx(ENGINE.active_stake_total(positions, "current_account"), 200.0)
	out["staked_total_per_story"] = is_equal_approx(ENGINE.active_stake_total(positions, "current_account", "s1"), 200.0)
	out["staked_total_other_account"] = is_zero_approx(ENGINE.active_stake_total(positions, "other_account", "s1"))


func _check_progress(out: Dictionary, store: StubStore) -> void:
	var empty := ENGINE.progress_summary({}, 12)
	out["progress_empty_label"] = str(empty.get("label", "")) == "Chưa đọc"
	var summary := ENGINE.progress_summary({"chapter": 3, "ratio": 0.42}, 12)
	out["progress_chapter"] = int(summary.get("chapter", 0)) == 3
	out["progress_percent"] = int(summary.get("percent", 0)) == 42
	out["progress_label"] = str(summary.get("label", "")) == "Đang đọc Ch.3 / 12 · 42%"
	var story: Dictionary = store.stories[0]
	out["reading_language_original"] = ENGINE.reading_language_label(story, {"edition": "vi"}) == "Bản gốc"
	out["reading_language_translation"] = ENGINE.reading_language_label(story, {"edition": "en"}) == "Bản dịch Tiếng Anh"
	out["reading_language_missing_defaults"] = ENGINE.reading_language_label(story, {}) == "Bản gốc"


func _check_roles(out: Dictionary, store: StubStore) -> void:
	var escrows := [{"story_id": "s1", "deposit_ink": 1000.0, "status": "SAFE_ESCROW", "unlock_at": 2000000000}]
	var summary := ENGINE.role_summary(store, "Hạ Vũ", escrows)
	out["role_author_badge"] = bool(summary.get("has_author", false))
	out["role_translator_badge"] = bool(summary.get("has_translator", false))
	var author_stories: Array = summary.get("author_stories", [])
	out["role_author_drafts_excluded"] = author_stories.size() == 1
	if not author_stories.is_empty():
		var entry: Dictionary = author_stories[0]
		out["role_author_entry_title"] = str(entry.get("title", "")) == "Người Giữ Đèn Biển"
		out["role_author_original_language"] = str(entry.get("original_language", "")) == "vi"
		out["role_author_escrow_ink"] = is_equal_approx(float(entry.get("escrow", {}).get("deposit_ink", 0.0)), 1000.0)
	else:
		out["role_author_entry_title"] = false
		out["role_author_original_language"] = false
		out["role_author_escrow_ink"] = false
	var projects: Array = summary.get("projects", [])
	out["role_translator_projects"] = projects.size() == 1 and str(projects[0].get("language_label", "")) == "Tiếng Anh"
	var contracts: Array = summary.get("contracts", [])
	out["role_translator_active_contracts_only"] = contracts.size() == 1
	out["role_translator_deposit"] = contracts.size() == 1 and is_equal_approx(float(contracts[0].get("deposit_ink", 0.0)), 200.0)


func _check_current_author_works_and_access(out: Dictionary) -> void:
	var store := InMemoryAccountStore.new()
	store.current_account_id = "account_author"
	store.creator_author = "Hạ Vũ"
	store.stories = [
		{"id": "owned_by_id", "author": "Bút danh cũ", "author_account_id": "account_author", "status": "Đang ra"},
		{"id": "owned_by_name", "author": "Hạ Vũ", "status": "Hoàn thành"},
		{"id": "same_name_other_account", "author": "Hạ Vũ", "author_account_id": "another_account", "status": "Đang ra"},
		{"id": "owned_draft", "author": "Hạ Vũ", "author_account_id": "account_author", "status": "Bản nháp"}
	]
	store.chapters = [
		{"id": "paid_owned_chapter", "story_id": "owned_by_id", "index": 1, "price": 25}
	]
	var works := store.published_stories_by_current_author()
	var owned_ids: Array = []
	for story in works:
		owned_ids.append(str(story.get("id", "")))
	out["my_works_include_account_and_legacy_name"] = owned_ids.size() == 2 and owned_ids.has("owned_by_id") and owned_ids.has("owned_by_name")
	out["my_works_exclude_other_account_and_drafts"] = not owned_ids.has("same_name_other_account") and not owned_ids.has("owned_draft")
	var access: Dictionary = store.can_read(store.chapters[0])
	out["author_can_read_paid_chapter"] = bool(access.get("ok", false)) and str(access.get("reason", "")) == "author"
	out["author_read_does_not_record_unlock"] = store.unlocks.is_empty()


func _has_option(options: Array, code: String, label: String) -> bool:
	for row in options:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str((row as Dictionary).get("code", "")) == code and str((row as Dictionary).get("label", "")) == label:
			return true
	return false


func _bool_count(values: Dictionary) -> int:
	var count := 0
	for key in values.keys():
		if typeof(values[key]) == TYPE_BOOL:
			count += 1
	return count
