class_name LibraryEngine
extends RefCounted

const TYPES := preload("res://scripts/explore_types.gd")
const RANKING := preload("res://scripts/explore_ranking_engine.gd")

## Hàm thuần cho Tủ sách InkBay: tab, bộ lọc định dạng/ngôn ngữ/tìm kiếm,
## thứ tự hiển thị, vị thế stake và tab "Tác phẩm của tôi".
## Chỉ đọc dữ liệu sẵn có; không tạo, không cộng và không in thêm INK.

const TAB_SAVED := "saved"
const TAB_READING := "reading"
const TAB_STAKED := "staked"
const TAB_ROLES := "roles"
const TABS := [TAB_SAVED, TAB_READING, TAB_STAKED, TAB_ROLES]

const SORT_RECENT := "recent"
const SORT_NEW_CHAPTERS := "new_chapters"
const SORT_SAVED := "saved"
const SORT_HIGHEST_STAKE := "highest_stake"
const SORTS := [SORT_RECENT, SORT_NEW_CHAPTERS, SORT_SAVED, SORT_HIGHEST_STAKE]

const TRANSLATOR_DEPOSIT_INK := 200.0
const WAITLIST_DAYS := 30
const STORY_ESCROW_INK := 1000.0
const STORY_ESCROW_DAYS := 90

## Thẻ truyện trong Tủ sách chỉ có đúng ba thao tác, dùng chung một nguồn nhãn.
const CARD_ACTION_DETAIL := "Chi tiết"
const CARD_ACTION_STAKE := "Stake"
const CARD_ACTION_UNSAVE := "Bỏ lưu"
const CARD_ACTIONS := [CARD_ACTION_DETAIL, CARD_ACTION_STAKE, CARD_ACTION_UNSAVE]


## Nhãn bộ lọc định dạng của Tủ sách: không kèm mã NOVEL/COMIC trên nhãn.
static func format_filter_options() -> Array:
	return [
		["Tất cả", TYPES.FORMAT_ALL],
		["Truyện chữ", TYPES.FORMAT_NOVEL],
		["Truyện tranh", TYPES.FORMAT_COMIC]
	]


static func normalize_tab(value: String) -> String:
	var key := value.strip_edges()
	if key in TABS:
		return key
	if key == "all" or key == "unlocked":
		return TAB_SAVED
	return TAB_SAVED


static func tab_label(tab: String) -> String:
	match normalize_tab(tab):
		TAB_READING:
			return "Đang đọc"
		TAB_STAKED:
			return "Đã Stake"
		TAB_ROLES:
			return "Tác phẩm của tôi"
		_:
			return "Đã lưu"


## Mã ngôn ngữ đọc được của một truyện: ngôn ngữ gốc khác tiếng Việt và
## các bản dịch đã xuất bản. Tiếng Việt là ngôn ngữ nền nên không lặp trong bộ lọc.
static func story_languages(store: Variant, story: Dictionary) -> Array:
	var found := {}
	var source := RANKING.source_language(story)
	if not source.is_empty() and source != TYPES.LANGUAGE_ORIGINAL:
		found[source] = true
	for row in RANKING.published_translation_languages(store, str(story.get("id", ""))):
		var code := str((row as Dictionary).get("code", ""))
		if not code.is_empty() and code != TYPES.LANGUAGE_ORIGINAL:
			found[code] = true
	var out: Array = []
	for code in TYPES.TRANSLATION_LANGUAGE_ORDER:
		if found.has(code):
			out.append(str(code))
	var extra: Array = found.keys()
	extra.sort()
	for code in extra:
		if not out.has(str(code)):
			out.append(str(code))
	return out


## Các ngôn ngữ có thể lọc trong Tủ sách, theo thứ tự ổn định.
static func language_options(store: Variant, stories: Array) -> Array:
	var present := {}
	for row in stories:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		for code in story_languages(store, row):
			present[str(code)] = true
	var out: Array = []
	for code in TYPES.TRANSLATION_LANGUAGE_ORDER:
		if present.has(code):
			out.append({"code": str(code), "label": TYPES.language_label(str(code))})
	var extra: Array = present.keys()
	extra.sort()
	for code in extra:
		if str(code) in TYPES.TRANSLATION_LANGUAGE_ORDER:
			continue
		out.append({"code": str(code), "label": TYPES.language_label(str(code))})
	return out


static func language_matches(store: Variant, story: Dictionary, language_filter: String) -> bool:
	var code := language_filter.strip_edges()
	if code.is_empty() or code == TYPES.LANGUAGE_ALL:
		return true
	return story_languages(store, story).has(code)


static func matches_filters(store: Variant, story: Dictionary, format_filter: String, language_filter: String, query: String) -> bool:
	if not RANKING.format_matches(story, format_filter):
		return false
	if not language_matches(store, story, language_filter):
		return false
	if not RANKING.matches_query(story, query):
		return false
	return true


static func filter_stories(stories: Array, store: Variant, format_filter: String, language_filter: String, query: String, hidden: Dictionary = {}) -> Array:
	var out: Array = []
	for row in stories:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var story: Dictionary = row
		if hidden.has(str(story.get("id", ""))):
			continue
		if not matches_filters(store, story, format_filter, language_filter, query):
			continue
		out.append(story)
	return out


static func new_chapters_count(progress: Dictionary, total_chapters: int) -> int:
	if progress.is_empty():
		return 0
	return maxi(0, total_chapters - int(progress.get("chapter", 0)))


static func sort_stories(stories: Array, progress_by_id: Dictionary, chapter_counts: Dictionary, staking: Variant, sort_mode: String) -> Array:
	var out: Array = stories.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var id_a := str(a.get("id", ""))
		var id_b := str(b.get("id", ""))
		var progress_a: Dictionary = progress_by_id.get(id_a, {})
		var progress_b: Dictionary = progress_by_id.get(id_b, {})
		match sort_mode:
			SORT_NEW_CHAPTERS:
				return new_chapters_count(progress_a, int(chapter_counts.get(id_a, 0))) > new_chapters_count(progress_b, int(chapter_counts.get(id_b, 0)))
			SORT_HIGHEST_STAKE:
				return RANKING.stake_ink(staking, id_a) > RANKING.stake_ink(staking, id_b)
			SORT_SAVED:
				return str(a.get("title", "")).nocasecmp_to(str(b.get("title", ""))) < 0
			_:
				return int(progress_a.get("last_read_at", 0)) > int(progress_b.get("last_read_at", 0))
	)
	return out


static func staked_story_ids(positions: Array, account_id: String) -> Array:
	var ids := {}
	for row in positions:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var position: Dictionary = row
		if str(position.get("actor_id", "")) != account_id:
			continue
		if str(position.get("status", "")) != "active":
			continue
		var story_id := str(position.get("story_id", ""))
		if story_id.is_empty():
			continue
		ids[story_id] = float(ids.get(story_id, 0.0)) + float(position.get("amount_leaf", 0.0))
	var out: Array = ids.keys()
	out.sort()
	return out


static func active_stake_total(positions: Array, account_id: String, story_id: String = "") -> float:
	var total := 0.0
	for row in positions:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var position: Dictionary = row
		if str(position.get("actor_id", "")) != account_id:
			continue
		if str(position.get("status", "")) != "active":
			continue
		if not story_id.is_empty() and str(position.get("story_id", "")) != story_id:
			continue
		total += float(position.get("amount_leaf", 0.0))
	return total


static func progress_summary(progress: Dictionary, total_chapters: int) -> Dictionary:
	if progress.is_empty():
		return {"started": false, "chapter": 0, "ratio": 0.0, "percent": 0, "label": "Chưa đọc", "total": maxi(0, total_chapters)}
	var chapter := maxi(1, int(progress.get("chapter", 1)))
	var ratio := clampf(float(progress.get("ratio", 0.0)), 0.0, 1.0)
	return {
		"started": true,
		"chapter": chapter,
		"ratio": ratio,
		"percent": int(round(ratio * 100.0)),
		"label": AppLanguage.tf("Đang đọc Ch.%d / %d · %d%%", [chapter, maxi(0, total_chapters), int(round(ratio * 100.0))]),
		"total": maxi(0, total_chapters)
	}


static func reading_language_label(story: Dictionary, progress: Dictionary) -> String:
	var code := str(progress.get("edition", "")).strip_edges()
	if code.is_empty() or code == RANKING.source_language(story):
		return "Bản gốc"
	return "Bản dịch %s" % TYPES.language_label(code)


static func shelf_counts(saved_ids: Array, reading_ids: Array, staked_ids: Array, role_items: int) -> Dictionary:
	var saved := {}
	for id in saved_ids:
		if not str(id).is_empty():
			saved[str(id)] = true
	var reading := {}
	for id in reading_ids:
		if not str(id).is_empty():
			reading[str(id)] = true
	var staked := {}
	for id in staked_ids:
		if not str(id).is_empty():
			staked[str(id)] = true
	return {
		TAB_SAVED: saved.size(),
		TAB_READING: reading.size(),
		TAB_STAKED: staked.size(),
		TAB_ROLES: maxi(0, role_items)
	}


static func _escrow_for(escrows: Array, story_id: String) -> Dictionary:
	for row in escrows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var escrow: Dictionary = row
		if str(escrow.get("story_id", "")) == story_id:
			return escrow.duplicate(true)
	return {}


## Tóm tắt "Vai trò của tôi" theo đúng tài khoản đang đăng nhập.
## Tác giả: truyện đã đăng + nguồn gốc + ngôn ngữ gốc + ký quỹ 1.000 INK / 90 ngày.
## Dịch giả: dự án/hợp đồng đang tham gia + ngôn ngữ đích + cọc 100 INK / hàng chờ 30 ngày.
static func role_summary(store: Variant, author_name: String, escrows: Array = []) -> Dictionary:
	var out := {
		"has_author": false,
		"has_translator": false,
		"author_stories": [],
		"projects": [],
		"contracts": []
	}
	if store == null:
		return out
	if store.has_method("has_author_badge_flag"):
		out["has_author"] = bool(store.has_author_badge_flag())
	if store.has_method("has_translator_badge_flag"):
		out["has_translator"] = bool(store.has_translator_badge_flag())
	if store.has_method("stories_by_author"):
		for row in store.stories_by_author(author_name):
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var story: Dictionary = row
			if str(story.get("status", "")) == "Bản nháp":
				continue
			var entry := RANKING.build_entry(store, null, null, story)
			entry["status"] = str(story.get("status", "Đang ra"))
			entry["escrow"] = _escrow_for(escrows, str(story.get("id", "")))
			out["author_stories"].append(entry)
	if store.has_method("translator_projects"):
		for row in store.translator_projects():
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var project: Dictionary = row
			var code := str(project.get("code", ""))
			out["projects"].append({
				"title": str(project.get("story", "Dự án dịch")),
				"author": str(project.get("author", "")),
				"language": code,
				"language_label": TYPES.language_label(code),
				"status": str(project.get("status", "Đang dịch")),
				"progress": "%d/%d chương" % [int(project.get("chapters_done", 0)), int(project.get("chapters_total", 0))],
				"deposit_ink": TRANSLATOR_DEPOSIT_INK,
				"waitlist_days": WAITLIST_DAYS
			})
	if store.has_method("translator_contracts"):
		for row in store.translator_contracts():
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var contract: Dictionary = row
			if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
				continue
			out["contracts"].append({
				"title": str(contract.get("story_title", "Hợp đồng dịch")),
				"author": str(contract.get("author", "")),
				"language_label": str(contract.get("language_name", TYPES.language_label(str(contract.get("language", ""))))),
				"status": "Đang dịch",
				"deposit_ink": float(contract.get("deposit_ink", TRANSLATOR_DEPOSIT_INK)),
				"revenue_lock_days": int(contract.get("revenue_lock_days", 90))
			})
	return out
