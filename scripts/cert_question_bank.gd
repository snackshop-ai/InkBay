class_name TranslatorCertBank
extends RefCounted

# Kho de Chung chi Dich gia theo TUNG CHIEU (sourceLang -> targetLang).
# Moi chieu co 60 muc: 20 Nhom A (NOVEL) + 20 Nhom B (COMIC) + 20 Nhom C
# (quy che). Ngu lieu nam trong ngon ngu NGUON, cau hoi va phuong an nam trong
# ngon ngu DICH, nen doi chieu se doi ca ngu lieu lan dap an. 132 chieu hop le
# = 7.920 muc; tat ca deu la van ban, khong co audio.

const T = preload("res://scripts/translator_cert_types.gd")
const NovelPacks = preload("res://scripts/tr_cert_packs_novel.gd")
const ComicPacks = preload("res://scripts/tr_cert_packs_comic.gd")
const Phrases = preload("res://scripts/tr_cert_packs_phrases.gd")
const Policy = preload("res://scripts/tr_cert_packs_policy.gd")

const ITEMS_PER_GROUP := 20

const POLICY := {
	"works_per_lang": {"options": ["1", "2", "3", "∞"], "answer": 0, "critical": "identity"},
	"cand_stake": {"options": ["100 INK", "10 INK", "1,000 INK", "0 INK"], "answer": 0},
	"eval_days": {"options": ["3", "7", "14", "30"], "answer": 0},
	"eval_deposit": {"options": ["1 INK", "5 INK", "10 INK", "100 INK"], "answer": 0},
	"shallow_loss": {"options": ["1 INK", "0 INK", "10 INK", "100 INK"], "answer": 0},
	"pool": {"options": ["100 + N INK", "100 × N INK", "N INK", "100 − N INK"], "answer": 0},
	"author_share": {"options": ["90%", "80%", "70%", "95%"], "answer": 0},
	"inviter_share": {"options": ["1%", "5%", "10%", "9%"], "answer": 0},
	"platform_share": {"options": ["9%", "10%", "1%", "5%"], "answer": 0},
	"share_sum": {"options": ["100%", "90%", "91%", "110%"], "answer": 0},
	"lock_days": {"options": ["90", "30", "60", "180"], "answer": 0},
	"rate": {"options": ["100 INK = 1 Pi", "10 INK = 1 Pi", "1 INK = 1 Pi", "1,000 INK = 1 Pi"], "answer": 0, "critical": "mint"},
	"mint": {"bool": true, "answer": 1, "critical": "mint"},
	"conflict_author": {"bool": true, "answer": 1, "critical": "conflict"},
	"direction": {"direction": true, "answer": 0, "critical": "direction"},
	"pass_mark": {"options": ["80", "70", "60", "90"], "answer": 0},
	"cooldown": {"options": ["72", "24", "48", "168"], "answer": 0},
	"anon": {"bool": true, "answer": 0},
	"audio": {"bool": true, "answer": 1},
	"token": {"bool": true, "answer": 1, "critical": ""}
}

static var _cache: Dictionary = {}
static var _pairs_cache: Array = []


static func pairs() -> Array:
	if not _pairs_cache.is_empty():
		return _pairs_cache.duplicate()
	var out: Array = []
	for key in T.all_directions():
		out.append(pair_meta(str(key)))
	_pairs_cache = out
	return out.duplicate()


static func is_open(direction_key: String) -> bool:
	return T.is_valid_direction(direction_key)


static func pair_meta(direction_key: String) -> Dictionary:
	var key := T.normalize_direction(direction_key)
	if key.is_empty():
		return {"code": str(direction_key), "label": str(direction_key), "short": str(direction_key), "open": false, "note": "", "source": "", "target": ""}
	var source := T.direction_source(key)
	var target := T.direction_target(key)
	return {
		"code": key,
		"label": T.direction_label(key),
		"short": T.direction_short(key),
		"open": true,
		"note": "%s · %s" % [T.language_label(source), T.language_label(target)],
		"source": source,
		"target": target
	}


static func items_for(direction_key: String) -> Array:
	return all_items(direction_key)


## Bo dem 60 muc cua mot chieu, da sap theo A/B/C va sinh mot lan.
static func all_items(direction_key: String) -> Array:
	var key := T.normalize_direction(direction_key)
	if key.is_empty():
		return []
	if _cache.has(key):
		return (_cache[key] as Array).duplicate()
	var items: Array = []
	items.append_array(_group_novel(key))
	items.append_array(_group_comic(key))
	items.append_array(_group_policy(key))
	_cache[key] = items
	return items.duplicate()


static func group_items(direction_key: String, group: String) -> Array:
	var out: Array = []
	for entry in all_items(direction_key):
		if str((entry as Dictionary).get("group", "")) == group:
			out.append(entry)
	return out


static func item_by_id(direction_key: String, item_id: String) -> Dictionary:
	for entry in all_items(direction_key):
		if str((entry as Dictionary).get("id", "")) == item_id:
			return entry
	return {}


static func count_for(direction_key: String, group: String = "") -> int:
	var total := 0
	for entry in all_items(direction_key):
		if group.is_empty() or str((entry as Dictionary).get("group", "")) == group:
			total += 1
	return total


static func _group_novel(key: String) -> Array:
	return _translation_group(key, T.GROUP_A, T.KIND_NOVEL, NovelPacks.PACKS)


static func _group_comic(key: String) -> Array:
	return _translation_group(key, T.GROUP_B, T.KIND_COMIC, ComicPacks.PACKS)


## Hai bien the moi ngu lieu: cung ngu lieu nguon, khac bo cau nhan dinh.
static func _translation_group(key: String, group: String, kind: String, packs: Dictionary) -> Array:
	var source := T.direction_source(key)
	var target := T.direction_target(key)
	var rows: Array = packs.get(source, [])
	var axes: Array = T.axis_order(group)
	var out: Array = []
	var prefix := "A" if group == T.GROUP_A else "B"
	for entry in rows:
		var row: Dictionary = entry
		var axis := str(row.get("axis", ""))
		if not axes.has(axis):
			continue
		var correct_axis := axes.find(axis)
		for variant in 2:
			var options: Array = []
			for other in axes:
				options.append(Phrases.statement(target, group, str(other), variant))
			var item: Dictionary = {
				"id": "%s#%s#%s#v%d" % [key, prefix, str(row.get("id", "")), variant + 1],
				"group": group,
				"kind": kind,
				"axis": axis,
				"tag": str(row.get("tag", "")),
				"source_lang": source,
				"target_lang": target,
				"context": str(row.get("excerpt", row.get("panel", ""))),
				"note": "%s → %s" % [source.to_upper(), target.to_upper()],
				"prompt": Phrases.prompt(target, variant),
				"options": options,
				"answer": correct_axis,
				"critical": false,
				"critical_kind": "",
				"explain": "%s · %s → %s" % [T.axis_label(group, axis), source.to_upper(), target.to_upper()]
			}
			out.append(item)
	return out


static func _group_policy(key: String) -> Array:
	var target := T.direction_target(key)
	var source := T.direction_source(key)
	var out: Array = []
	for policy_key in Policy.KEYS:
		var spec: Dictionary = POLICY.get(str(policy_key), {})
		if spec.is_empty():
			continue
		var options: Array = []
		if bool(spec.get("direction", false)):
			options = [key, T.direction(target, source), "%s%s%s" % [source, T.SEP, source], "%s%s%s" % [target, T.SEP, target]]
		elif bool(spec.get("bool", false)):
			options = Policy.yes_no(target).duplicate()
		else:
			options = (spec.get("options", []) as Array).duplicate()
		var answer := int(spec.get("answer", 0))
		var stem_text := Policy.stem(target, str(policy_key))
		var critical_kind := str(spec.get("critical", ""))
		out.append({
			"id": "%s#C#%s" % [key, str(policy_key)],
			"group": T.GROUP_C,
			"kind": "POLICY",
			"axis": "",
			"tag": "%s → %s" % [source.to_upper(), target.to_upper()],
			"source_lang": source,
			"target_lang": target,
			"context": "",
			"note": "",
			"prompt": stem_text,
			"options": options,
			"answer": answer,
			"critical": not critical_kind.is_empty(),
			"critical_kind": critical_kind,
			"explain": "%s → %s" % [stem_text, str(options[answer]) if answer >= 0 and answer < options.size() else ""]
		})
	return out


## Kiem tra chat luong kho de: du so luong, id duy nhat, dap an hop le, dung chieu.
static func coverage_issues() -> Array:
	var issues: Array = []
	var directions := T.all_directions()
	if directions.size() != 132:
		issues.append("direction_count=%d" % directions.size())
	for raw in directions:
		var key := str(raw)
		var items := all_items(key)
		if items.size() != 60:
			issues.append("%s:total=%d" % [key, items.size()])
		for group in T.GROUP_ORDER:
			var count := 0
			for entry in items:
				if str((entry as Dictionary).get("group", "")) == str(group):
					count += 1
			if count < ITEMS_PER_GROUP:
				issues.append("%s:%s=%d" % [key, str(group), count])
		var ids: Dictionary = {}
		var criticals := 0
		for entry in items:
			var item: Dictionary = entry
			var item_id := str(item.get("id", ""))
			if item_id.is_empty() or ids.has(item_id):
				issues.append("%s:dup_or_empty_id" % key)
			ids[item_id] = true
			if str(item.get("source_lang", "")) != T.direction_source(key) or str(item.get("target_lang", "")) != T.direction_target(key):
				issues.append("%s:wrong_direction:%s" % [key, item_id])
			var options: Array = item.get("options", [])
			var answer := int(item.get("answer", -1))
			if options.size() < 2 or answer < 0 or answer >= options.size():
				issues.append("%s:bad_answer:%s" % [key, item_id])
			var seen: Dictionary = {}
			for option in options:
				var text := str(option)
				if text.strip_edges().is_empty() or seen.has(text):
					issues.append("%s:dup_option:%s" % [key, item_id])
				seen[text] = true
			if bool(item.get("critical", false)):
				criticals += 1
			if str(item.get("group", "")) != T.GROUP_C and str(item.get("context", "")).strip_edges().is_empty():
				issues.append("%s:no_context:%s" % [key, item_id])
		if criticals < 1:
			issues.append("%s:no_critical" % key)
		if issues.size() > 40:
			break
	return issues
