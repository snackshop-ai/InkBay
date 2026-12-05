class_name ModCertBank
extends RefCounted

# Sinh kho đề Chứng chỉ Người kiểm duyệt (MODERATOR) từ 9 gói ngữ liệu:
# mỗi ngôn ngữ 10 tình huống quy chế (20 câu A), 10 tình huống sổ cái INK
# (20 câu B) và 10 hồ sơ NOVEL/COMIC (20 mục rubric C). Tổng 60 mục/ngôn ngữ,
# 720 mục cho 12 ngôn ngữ. Toàn bộ là văn bản; không có audio, không phát INK.

const T = preload("res://scripts/moderator_cert_types.gd")

const PACK_SCRIPTS := [
	preload("res://scripts/mod_cert_packs_en_vi.gd"),
	preload("res://scripts/mod_cert_packs_zh_ja.gd"),
	preload("res://scripts/mod_cert_packs_ja.gd"),
	preload("res://scripts/mod_cert_packs_ko.gd"),
	preload("res://scripts/mod_cert_packs_es.gd"),
	preload("res://scripts/mod_cert_packs_fr.gd"),
	preload("res://scripts/mod_cert_packs_de.gd"),
	preload("res://scripts/mod_cert_packs_pt_ru.gd"),
	preload("res://scripts/mod_cert_packs_id_th.gd")
]

static var _packs_cache: Dictionary = {}
static var _items_cache: Dictionary = {}


static func packs() -> Dictionary:
	if not _packs_cache.is_empty():
		return _packs_cache
	var out: Dictionary = {}
	for script in PACK_SCRIPTS:
		var data: Dictionary = script.PACKS
		for key in data.keys():
			out[str(key)] = data[key]
	_packs_cache = out
	return out


static func languages() -> Array:
	return T.LANGUAGES.duplicate(true)


static func language_codes() -> Array:
	var out: Array = []
	for entry in T.LANGUAGES:
		out.append(str((entry as Dictionary).get("code", "")))
	return out


static func pack_for(code: String) -> Dictionary:
	return packs().get(code, {})


static func all_items(lang: String) -> Array:
	var code := T.normalize_language(lang)
	if code.is_empty():
		return []
	if _items_cache.has(code):
		return _items_cache[code]
	var pack: Dictionary = pack_for(code)
	if pack.is_empty():
		_items_cache[code] = []
		return []
	var prompts: Dictionary = pack.get("prompts", {})
	var out: Array = []
	for row in pack.get("rules", []):
		out.append_array(_rule_items(code, row as Dictionary, T.GROUP_A, str(prompts.get("rules_right", "")), str(prompts.get("rules_breach", ""))))
	for row in pack.get("economy", []):
		out.append_array(_rule_items(code, row as Dictionary, T.GROUP_B, str(prompts.get("economy_right", "")), str(prompts.get("economy_breach", ""))))
	for row in pack.get("cases", []):
		out.append_array(_case_items(code, row as Dictionary, prompts))
	_items_cache[code] = out
	return out


static func rules_items(lang: String) -> Array:
	return _items_in_group(lang, T.GROUP_A)


static func economy_items(lang: String) -> Array:
	return _items_in_group(lang, T.GROUP_B)


static func case_items(lang: String) -> Array:
	return _items_in_group(lang, T.GROUP_C)


static func _items_in_group(lang: String, group: String) -> Array:
	var out: Array = []
	for entry in all_items(lang):
		if str((entry as Dictionary).get("group", "")) == group:
			out.append(entry)
	return out


static func item_by_id(lang: String, item_id: String) -> Dictionary:
	for entry in all_items(lang):
		if str((entry as Dictionary).get("id", "")) == item_id:
			return entry
	return {}


static func _mcq(item_id: String, group: String, code: String, tag: String, scenario: String, prompt: String, right: String, wrongs: Array, why: String, critical_kind: String) -> Dictionary:
	var options: Array = [right]
	for wrong in wrongs:
		options.append(str(wrong))
	return {
		"id": item_id,
		"group": group,
		"lang": code,
		"kind": "",
		"tag": tag,
		"title": tag,
		"context": scenario,
		"note": "",
		"prompt": prompt,
		"options": options,
		"answer": 0,
		"criteria": [],
		"critical": not critical_kind.is_empty(),
		"critical_kind": critical_kind,
		"explain": why,
		"points": T.group_points(group)
	}


## Hai câu cho mỗi tình huống: chọn kết luận đúng, và chỉ ra kết luận vi phạm.
static func _rule_items(code: String, row: Dictionary, group: String, right_prompt: String, breach_prompt: String) -> Array:
	var tag := str(row.get("tag", ""))
	var scenario := str(row.get("scenario", ""))
	var right := str(row.get("right", ""))
	var why := str(row.get("why", ""))
	var critical := str(row.get("critical_kind", ""))
	var wrongs: Array = [str(row.get("wrong1", "")), str(row.get("wrong2", "")), str(row.get("wrong3", ""))]
	var base := "mod_%s_%s_%s" % ["a" if group == T.GROUP_A else "b", code, str(row.get("id", ""))]
	var out: Array = []
	out.append(_mcq(base + "_ok", group, code, tag, scenario, right_prompt, right, wrongs, why, critical))
	out.append(_mcq(base + "_bad", group, code, tag, scenario, breach_prompt, str(wrongs[0]), [right, str(wrongs[1]), str(wrongs[2])], why, critical))
	return out


static func _case_items(code: String, row: Dictionary, prompts: Dictionary) -> Array:
	var rubric: Array = prompts.get("rubric", [])
	if rubric.size() < T.RUBRIC_CRITERIA:
		return []
	var base := "mod_c_%s_%s" % [code, str(row.get("id", ""))]
	var out: Array = []
	out.append(_case_item(base + "_ok", code, row, rubric, str(prompts.get("case_prompt", "")), row.get("answers", [2, 2, 2]), str(row.get("note", "")), str(row.get("why", ""))))
	out.append(_case_item(base + "_alt", code, row, rubric, str(prompts.get("case_prompt", "")), row.get("alt_answers", [1, 1, 1]), str(row.get("alt_note", "")), str(row.get("alt_why", row.get("why", "")))))
	return out


static func _case_item(item_id: String, code: String, row: Dictionary, rubric: Array, case_prompt: String, answers: Variant, note: String, why: String) -> Dictionary:
	var answer_list: Array = answers if typeof(answers) == TYPE_ARRAY else [2, 2, 2]
	var criteria: Array = []
	for index in T.RUBRIC_CRITERIA:
		var axis: Dictionary = rubric[index]
		var levels: Array = axis.get("levels", [])
		var answer := int(answer_list[index]) if index < answer_list.size() else 0
		criteria.append({
			"key": str(axis.get("key", "")),
			"label": str(axis.get("title", "")),
			"prompt": str(axis.get("prompt", "")),
			"options": levels,
			"answer": clampi(answer, 0, maxi(0, levels.size() - 1)),
			"explain": why
		})
	return {
		"id": item_id,
		"group": T.GROUP_C,
		"lang": code,
		"kind": str(row.get("kind", T.CASE_KIND_NOVEL)),
		"tag": str(row.get("tag", "")),
		"title": str(row.get("title", "")),
		"excerpt": str(row.get("excerpt", "")),
		"note": note,
		"prompt": case_prompt,
		"options": [],
		"answer": -1,
		"criteria": criteria,
		"critical": false,
		"critical_kind": "",
		"explain": why,
		"points": T.group_points(T.GROUP_C)
	}


static func coverage_issues() -> Array:
	var issues: Array = []
	var seen_ids: Dictionary = {}
	var total := 0
	for code in language_codes():
		var items := all_items(str(code))
		total += items.size()
		var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
		var novel := 0
		var comic := 0
		var criticals := {}
		for entry in items:
			var item: Dictionary = entry
			var group := str(item.get("group", ""))
			counts[group] = int(counts.get(group, 0)) + 1
			if not str(item.get("critical_kind", "")).is_empty():
				criticals[str(item.get("critical_kind", ""))] = true
			if group == T.GROUP_C:
				if str(item.get("kind", "")) == T.CASE_KIND_NOVEL:
					novel += 1
				elif str(item.get("kind", "")) == T.CASE_KIND_COMIC:
					comic += 1
			var item_id := str(item.get("id", ""))
			if item_id.is_empty():
				issues.append("%s: thiếu id" % code)
			elif seen_ids.has(item_id):
				issues.append("%s: trùng id %s" % [code, item_id])
			else:
				seen_ids[item_id] = true
			issues.append_array(_item_issues(code, item))
		if items.size() < 60:
			issues.append("%s: chỉ có %d mục (<60)" % [code, items.size()])
		if int(counts[T.GROUP_A]) < 20:
			issues.append("%s: nhóm A chỉ có %d (<20)" % [code, int(counts[T.GROUP_A])])
		if int(counts[T.GROUP_B]) < 20:
			issues.append("%s: nhóm B chỉ có %d (<20)" % [code, int(counts[T.GROUP_B])])
		if int(counts[T.GROUP_C]) < 20:
			issues.append("%s: nhóm C chỉ có %d (<20)" % [code, int(counts[T.GROUP_C])])
		if novel < 8 or comic < 8:
			issues.append("%s: hồ sơ NOVEL/COMIC thiếu (%d/%d)" % [code, novel, comic])
		for kind in ["anonymity", "conflict", "mint"]:
			if not criticals.has(kind):
				issues.append("%s: thiếu câu điểm liệt %s" % [code, kind])
		if pack_for(str(code)).is_empty():
			issues.append("%s: thiếu gói ngữ liệu" % code)
	if total < 720:
		issues.append("tổng kho chỉ có %d mục (<720)" % total)
	return issues


static func _item_issues(code: String, item: Dictionary) -> Array:
	var out: Array = []
	var item_id := str(item.get("id", ""))
	if str(item.get("lang", "")) != code:
		out.append("%s: %s sai lang" % [code, item_id])
	var required: Array = ["tag", "prompt", "explain"]
	if str(item.get("group", "")) == T.GROUP_C:
		required.append("excerpt")
	else:
		required.append("context")
	for field in required:
		if str(item.get(field, "")).strip_edges().is_empty():
			out.append("%s: %s thiếu %s" % [code, item_id, field])
	if str(item.get("group", "")) == T.GROUP_C:
		var criteria: Array = item.get("criteria", [])
		if criteria.size() != T.RUBRIC_CRITERIA:
			out.append("%s: %s rubric không đủ 3 tiêu chí" % [code, item_id])
		for row in criteria:
			var criterion: Dictionary = row
			var options: Array = criterion.get("options", [])
			var answer := int(criterion.get("answer", -1))
			if options.size() < 3:
				out.append("%s: %s tiêu chí thiếu lựa chọn" % [code, item_id])
			if answer < 0 or answer >= options.size():
				out.append("%s: %s đáp án rubric ngoài phạm vi" % [code, item_id])
	else:
		var options: Array = item.get("options", [])
		var answer := int(item.get("answer", -1))
		if options.size() < 4:
			out.append("%s: %s thiếu phương án" % [code, item_id])
		if answer < 0 or answer >= options.size():
			out.append("%s: %s đáp án ngoài phạm vi" % [code, item_id])
		var distinct: Dictionary = {}
		for option in options:
			distinct[str(option)] = true
		if distinct.size() != options.size():
			out.append("%s: %s có phương án trùng" % [code, item_id])
	return out
