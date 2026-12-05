class_name TranslatorStatsEngine
extends RefCounted

## Tổng hợp thu nhập dịch thuật từ giao dịch THẬT trong ví: chỉ INK độc giả đã
## chi để mở khóa chương bản dịch, chia theo tỷ lệ hợp đồng. Không đọc
## store.translator.earnings/ledger và không bao giờ phát sinh INK thưởng.
## Tip chỉ được tính khi bản ghi có dấu hiệu rõ ràng thuộc về bản dịch.

const TYPES = preload("res://scripts/translator_portal_types.gd")
const VAULT = preload("res://scripts/wallet_vault_types.gd")


static func build(app: Variant, store: Variant) -> Dictionary:
	var translation: Array = []
	var ledger: Array = []
	if app != null and app.wallet_vault != null:
		translation = app.wallet_vault.translation
		ledger = app.wallet_vault.ledger
	var projects: Array = store.translator_projects() if store != null and store.has_method("translator_projects") else []
	var contracts: Array = []
	if store != null and typeof(store.get("translator")) == TYPE_DICTIONARY:
		contracts = (store.get("translator") as Dictionary).get("translator_contracts", [])
	var project_by_story := _project_languages(projects)
	var contract_by_key := _contract_index(contracts)
	var hub_languages := _hub_languages(store)
	var rows: Dictionary = {}
	var locked_gross := 0.0
	var released_gross := 0.0
	for raw in translation:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		var status := str(entry.get("status", ""))
		if status == VAULT.TX_CLAWED:
			continue
		var story_id := str(entry.get("story_id", "")).strip_edges()
		if story_id.is_empty() and store != null and store.has_method("story_by_id"):
			story_id = _story_id_for_title(store, str(entry.get("story_title", "")))
		var language := _resolve_language(entry, story_id, project_by_story, contract_by_key, hub_languages)
		var row := _ensure_row(rows, store, story_id, language, project_by_story, contract_by_key)
		var amount := float(entry.get("amount_ink", 0.0))
		var readers: Variant = entry.get("readers", [])
		var unlocks := (readers as Array).size() if typeof(readers) == TYPE_ARRAY else int(entry.get("unlock_count", 0))
		row["unlocks"] = int(row.get("unlocks", 0)) + unlocks
		row["gross_ink"] = float(row.get("gross_ink", 0.0)) + amount
		row["translator_ink"] = float(row.get("translator_ink", 0.0)) + amount * maxf(0.0, float(row.get("share_pct", TYPES.UNSET_SHARE_PCT))) / 100.0
		if status == VAULT.TX_LOCKED:
			row["locked_gross_ink"] = float(row.get("locked_gross_ink", 0.0)) + amount
			locked_gross += amount
		else:
			row["released_gross_ink"] = float(row.get("released_gross_ink", 0.0)) + amount
			released_gross += amount
	for raw in projects:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var project: Dictionary = raw
		_ensure_row(rows, store, str(project.get("story_id", "")), str(project.get("code", "")), project_by_story, contract_by_key)
	for raw in contracts:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		_ensure_row(rows, store, str(contract.get("story_id", "")), str(contract.get("language", "")), project_by_story, contract_by_key)

	var tip_total := 0.0
	for raw in ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if not is_translation_tip(entry):
			continue
		var story_id := str(entry.get("story_id", "")).strip_edges()
		if story_id.is_empty():
			continue
		var tip := absf(float(entry.get("amount_ink", entry.get("change", 0.0))))
		var language := _resolve_language(entry, story_id, project_by_story, contract_by_key, hub_languages)
		var row := _ensure_row(rows, store, story_id, language, project_by_story, contract_by_key)
		row["tip_ink"] = float(row.get("tip_ink", 0.0)) + tip
		tip_total += tip

	var list: Array = rows.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := float(a.get("translator_ink", 0.0))
		var right := float(b.get("translator_ink", 0.0))
		if not is_equal_approx(left, right):
			return left > right
		return str(a.get("title", "")) < str(b.get("title", ""))
	)
	var total_ink := 0.0
	var total_unlocks := 0
	var gross_total := 0.0
	for row in list:
		total_ink += float(row.get("translator_ink", 0.0))
		total_unlocks += int(row.get("unlocks", 0))
		gross_total += float(row.get("gross_ink", 0.0))
		row["pi"] = float(row.get("translator_ink", 0.0)) / TYPES.INK_PER_PI
	return {
		"rows": list,
		"total_ink": total_ink,
		"total_pi": total_ink / TYPES.INK_PER_PI,
		"total_unlocks": total_unlocks,
		"gross_ink": gross_total,
		"tips_ink": tip_total,
		"locked_gross_ink": locked_gross,
		"released_gross_ink": released_gross,
		"row_count": list.size()
	}


## Tip chỉ tính khi đúng bản ghi tip trực tiếp VÀ mang dấu hiệu thuộc bản dịch
## (language/translator/translation hoặc nhãn nhắc "bản dịch"/"dịch giả").
static func is_translation_tip(entry: Dictionary) -> bool:
	if str(entry.get("type", "")) != VAULT.TYPE_TIP:
		return false
	if entry.has("language") or entry.has("translator") or entry.has("translation"):
		return true
	var label := str(entry.get("label", "")).to_lower()
	return label.contains("bản dịch") or label.contains("dịch giả") or label.contains("translation")


static func convert_pi(ink: float) -> float:
	return float(ink) / TYPES.INK_PER_PI


static func _ensure_row(rows: Dictionary, store: Variant, story_id: String, language: String, project_by_story: Dictionary, contract_by_key: Dictionary) -> Dictionary:
	var story_key := story_id if not story_id.is_empty() else "unknown"
	var lang := str(language).strip_edges().to_lower()
	var key := "%s|%s" % [story_key, lang]
	if rows.has(key):
		return rows[key]
	var story: Dictionary = {}
	if store != null and not story_id.is_empty() and store.has_method("story_by_id"):
		story = store.story_by_id(story_id)
	var contract: Dictionary = contract_by_key.get(MarketplaceKey.of(story_id, lang), {})
	var project: Dictionary = project_by_story.get(story_id, {})
	var title := str(story.get("title", ""))
	if title.is_empty():
		title = str(contract.get("story_title", project.get("story", "")))
	if title.is_empty():
		title = "Truyện %s" % story_id if not story_id.is_empty() else "—"
	var author := str(story.get("author", ""))
	if author.is_empty():
		author = str(contract.get("author", project.get("author", "")))
	var row := {
		"key": key,
		"story_id": story_id,
		"language": lang,
		"title": title,
		"author": author,
		"format": TYPES.format_of(story),
		"original_language": TYPES.original_language(story),
		"share_pct": TYPES.share_for(store, story_id, lang),
		"unlocks": 0,
		"gross_ink": 0.0,
		"translator_ink": 0.0,
		"tip_ink": 0.0,
		"locked_gross_ink": 0.0,
		"released_gross_ink": 0.0,
		"status": str(contract.get("status", "")),
		"contract_id": str(contract.get("id", ""))
	}
	rows[key] = row
	return row


static func _project_languages(projects: Array) -> Dictionary:
	var out: Dictionary = {}
	for raw in projects:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var project: Dictionary = raw
		var story_id := str(project.get("story_id", ""))
		if story_id.is_empty() or out.has(story_id):
			continue
		out[story_id] = project
	return out


static func _contract_index(contracts: Array) -> Dictionary:
	var out: Dictionary = {}
	for raw in contracts:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		var key := MarketplaceKey.of(str(contract.get("story_id", "")), str(contract.get("language", "")))
		if key.is_empty() or out.has(key):
			continue
		out[key] = contract
	return out


static func _hub_languages(store: Variant) -> Dictionary:
	var out: Dictionary = {}
	if store == null or typeof(store.get("translator")) != TYPE_DICTIONARY:
		return out
	var hubs: Variant = (store.get("translator") as Dictionary).get("author_translation_hubs", {})
	if typeof(hubs) != TYPE_DICTIONARY:
		return out
	for hub_raw in (hubs as Dictionary).values():
		if typeof(hub_raw) != TYPE_DICTIONARY:
			continue
		for row_raw in (hub_raw as Dictionary).get("translations", []):
			if typeof(row_raw) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = row_raw
			var story_id := str(row.get("story_id", ""))
			var language := str(row.get("target_language", ""))
			if story_id.is_empty() or language.is_empty() or out.has(story_id):
				continue
			out[story_id] = language
	return out


static func _resolve_language(entry: Dictionary, story_id: String, project_by_story: Dictionary, contract_by_key: Dictionary, hub_languages: Dictionary) -> String:
	var direct := str(entry.get("language", entry.get("target_language", ""))).strip_edges().to_lower()
	if not direct.is_empty():
		return direct
	if project_by_story.has(story_id):
		var code := str((project_by_story[story_id] as Dictionary).get("code", "")).strip_edges().to_lower()
		if not code.is_empty():
			return code
	for key in contract_by_key.keys():
		var contract: Dictionary = contract_by_key[key]
		if str(contract.get("story_id", "")) == story_id:
			var language := str(contract.get("language", "")).strip_edges().to_lower()
			if not language.is_empty():
				return language
	if hub_languages.has(story_id):
		return str(hub_languages[story_id]).strip_edges().to_lower()
	return ""


static func _story_id_for_title(store: Variant, title: String) -> String:
	if title.strip_edges().is_empty():
		return ""
	var raw_stories: Variant = store.get("stories")
	if typeof(raw_stories) != TYPE_ARRAY:
		return ""
	for story in raw_stories:
		if typeof(story) == TYPE_DICTIONARY and str((story as Dictionary).get("title", "")) == title:
			return str((story as Dictionary).get("id", ""))
	return ""


class MarketplaceKey:
	static func of(story_id: String, language: String) -> String:
		var story := story_id.strip_edges()
		var lang := language.strip_edges().to_lower()
		if story.is_empty() or lang.is_empty():
			return ""
		return "%s|%s" % [story, lang]
