class_name ReviewerCertBank
extends RefCounted

# Sinh toàn bộ item của Bài thi Chứng chỉ Đánh giá (REVIEWER) từ 6 gói ngữ liệu.
# Mỗi ngôn ngữ: 8 tình huống quy chế -> 16 câu nhóm A; 10 ngữ liệu NOVEL/COMIC
# -> 30 câu nhóm B và 30 tình huống rubric nhóm C. Tất cả là văn bản.

const T = preload("res://scripts/reviewer_cert_types.gd")

const PACK_SCRIPTS := [
	preload("res://scripts/reviewer_packs_en_vi.gd"),
	preload("res://scripts/reviewer_packs_zh_ja.gd"),
	preload("res://scripts/reviewer_packs_ko_es.gd"),
	preload("res://scripts/reviewer_packs_fr_de.gd"),
	preload("res://scripts/reviewer_packs_pt_ru.gd"),
	preload("res://scripts/reviewer_packs_id_th.gd")
]

const GOOD_NOTES := {
	"en": "This version preserves meaning, reads naturally and can be approved.",
	"vi": "Bản dịch giữ đúng nghĩa, đọc tự nhiên và có thể duyệt.",
	"zh": "该译文保留原意，行文自然，可以通过。",
	"ja": "意味を保ち、自然な文体で、承認できます。",
	"ko": "의미를 보존하고 자연스러워 승인할 수 있습니다.",
	"es": "Esta versión conserva el sentido, se lee con naturalidad y puede aprobarse.",
	"fr": "Cette version conserve le sens, se lit naturellement et peut être approuvée.",
	"de": "Diese Fassung erhält die Bedeutung, liest sich natürlich und kann freigegeben werden.",
	"pt": "Esta versão preserva o sentido, lê-se com naturalidade e pode ser aprovada.",
	"ru": "Этот вариант сохраняет смысл, читается естественно и может быть принят.",
	"id": "Versi ini menjaga makna, terbaca wajar, dan dapat disetujui.",
	"th": "ฉบับนี้รักษาความหมาย อ่านเป็นธรรมชาติ และอนุมัติได้"
}

static var _packs_cache: Dictionary = {}
static var _items_cache: Dictionary = {}


static func packs() -> Dictionary:
	if not _packs_cache.is_empty():
		return _packs_cache
	var out: Dictionary = {}
	for script in PACK_SCRIPTS:
		var data: Dictionary = script.PACKS
		for code in data.keys():
			out[str(code)] = data[code]
	_packs_cache = out
	return out


static func languages() -> Array:
	var out: Array = []
	for entry in T.LANGUAGES:
		out.append(str((entry as Dictionary).get("code", "")))
	return out


static func prompt_pack(lang: String) -> Dictionary:
	var code := T.normalize_language(lang)
	if code.is_empty():
		return {}
	return packs().get(code, {})


static func all_items(lang: String) -> Array:
	var code := T.normalize_language(lang)
	if code.is_empty():
		return []
	if _items_cache.has(code):
		return _items_cache[code]
	var pack: Dictionary = prompt_pack(code)
	if pack.is_empty():
		_items_cache[code] = []
		return []
	var prompts: Dictionary = pack.get("prompts", {})
	var out: Array = []
	out.append_array(_policy_items(code, pack, prompts))
	out.append_array(_excerpt_items(code, pack, prompts))
	_items_cache[code] = out
	return out


static func policy_items(lang: String) -> Array:
	var out: Array = []
	for item in all_items(lang):
		if str((item as Dictionary).get("group", "")) == T.GROUP_A:
			out.append(item)
	return out


static func novel_items(lang: String) -> Array:
	var out: Array = []
	for item in all_items(lang):
		if str((item as Dictionary).get("category", "")) == "NOVEL":
			out.append(item)
	return out


static func comic_items(lang: String) -> Array:
	var out: Array = []
	for item in all_items(lang):
		if str((item as Dictionary).get("category", "")) == "COMIC":
			out.append(item)
	return out


static func _policy_items(code: String, pack: Dictionary, prompts: Dictionary) -> Array:
	var out: Array = []
	var policies: Array = pack.get("policy", [])
	for index in policies.size():
		var row: Dictionary = policies[index]
		var number := "%02d" % (index + 1)
		out.append({
			"id": "rev_%s_a_%s_rule" % [code, number],
			"type": "mcq",
			"category": "POLICY",
			"group": T.GROUP_A,
			"language": code,
			"prompt": _policy_prompt(row, prompts.get("a_rule", "")),
			"sourceText": "",
			"translatedText": "",
			"options": [str(row.get("a", "")), str(row.get("b", "")), str(row.get("c", ""))],
			"rubricCriteria": [],
			"correctAnswer": 0,
			"correctText": str(row.get("a", "")),
			"isCriticalRule": bool(row.get("critical", false)),
			"points": T.POINTS_A,
			"explanation": str(row.get("why", ""))
		})
		out.append({
			"id": "rev_%s_a_%s_violation" % [code, number],
			"type": "mcq",
			"category": "POLICY",
			"group": T.GROUP_A,
			"language": code,
			"prompt": _policy_prompt(row, prompts.get("a_violation", "")),
			"sourceText": "",
			"translatedText": "",
			"options": [str(row.get("violation", "")), str(row.get("a", "")), str(row.get("b", ""))],
			"rubricCriteria": [],
			"correctAnswer": 0,
			"correctText": str(row.get("violation", "")),
			"isCriticalRule": bool(row.get("critical", false)),
			"points": T.POINTS_A,
			"explanation": str(row.get("why", ""))
		})
	return out


## Câu nhóm A phải kèm tình huống gốc của gói ngữ liệu, nếu không các phương án
## (vốn tham chiếu tình huống) sẽ mất ngữ cảnh khi lên màn thi.
static func _policy_prompt(row: Dictionary, question: String) -> String:
	var scenario := str(row.get("q", "")).strip_edges()
	if scenario.is_empty():
		return str(question)
	return "%s\n\n%s" % [scenario, str(question)]


static func _excerpt_items(code: String, pack: Dictionary, prompts: Dictionary) -> Array:
	var out: Array = []
	var levels: Array = prompts.get("levels", [])
	var axes: Array = prompts.get("axes", [])
	if axes.size() < 3 or levels.size() < 3:
		return out
	var problem_wrong: Array = prompts.get("problem_wrong", [])
	var note_wrong: Array = prompts.get("note_wrong", [])
	for entry in pack.get("excerpts", []):
		var row: Dictionary = entry
		var cat := str(row.get("cat", "NOVEL"))
		var excerpt_id := str(row.get("id", ""))
		var prompt_key := "c_novel" if cat == "NOVEL" else "c_comic"
		var base := "rev_%s_b_%s" % [code, excerpt_id]
		var problem_options: Array = [str(row.get("problem", ""))]
		for wrong in problem_wrong:
			if problem_options.size() >= 4:
				break
			if not problem_options.has(str(wrong)):
				problem_options.append(str(wrong))
		out.append({
			"id": base + "_problem",
			"type": "mcq",
			"category": cat,
			"group": T.GROUP_B,
			"language": code,
			"prompt": str(prompts.get("b_problem", "")),
			"sourceText": str(row.get("src", "")),
			"translatedText": str(row.get("bad", "")),
			"options": problem_options,
			"rubricCriteria": [],
			"correctAnswer": 0,
			"correctText": str(row.get("problem", "")),
			"isCriticalRule": false,
			"points": T.POINTS_B,
			"explanation": str(row.get("why", ""))
		})
		out.append({
			"id": base + "_fix",
			"type": "mcq",
			"category": cat,
			"group": T.GROUP_B,
			"language": code,
			"prompt": str(prompts.get("b_fix", "")),
			"sourceText": str(row.get("src", "")),
			"translatedText": str(row.get("bad", "")),
			"options": [str(row.get("good", "")), str(row.get("bad", "")), str(row.get("bad2", ""))],
			"rubricCriteria": [],
			"correctAnswer": 0,
			"correctText": str(row.get("good", "")),
			"isCriticalRule": false,
			"points": T.POINTS_B,
			"explanation": str(row.get("why", ""))
		})
		var note_options: Array = [str(row.get("why", ""))]
		for wrong_note in note_wrong:
			if note_options.size() >= 4:
				break
			if not note_options.has(str(wrong_note)):
				note_options.append(str(wrong_note))
		out.append({
			"id": base + "_note",
			"type": "mcq",
			"category": cat,
			"group": T.GROUP_B,
			"language": code,
			"prompt": str(prompts.get("b_note", "")),
			"sourceText": str(row.get("src", "")),
			"translatedText": str(row.get("bad", "")),
			"options": note_options,
			"rubricCriteria": [],
			"correctAnswer": 0,
			"correctText": str(row.get("why", "")),
			"isCriticalRule": false,
			"points": T.POINTS_B,
			"explanation": str(row.get("problem", "")) + " " + str(row.get("why", ""))
		})
		var criteria := _criteria_for(axes, levels)
		var base_c := "rev_%s_c_%s" % [code, excerpt_id]
		out.append(_rubric_item(base_c + "_bad", code, cat, prompt_key, prompts, row, "bad", row.get("axes", [0, 1, 0]), str(row.get("why", "")), criteria))
		out.append(_rubric_item(base_c + "_bad2", code, cat, prompt_key, prompts, row, "bad2", _axes2(row), str(row.get("why2", row.get("why", ""))), criteria))
		out.append(_rubric_item(base_c + "_good", code, cat, prompt_key, prompts, row, "good", [2, 2, 2], str(GOOD_NOTES.get(code, GOOD_NOTES["en"])), criteria))
	return out


static func _criteria_for(axes: Array, levels: Array) -> Array:
	var out: Array = []
	for axis_index in 3:
		out.append({
			"axis": str(axes[axis_index]),
			"choices": (levels[axis_index] as Array).duplicate()
		})
	return out


static func _axes2(row: Dictionary) -> Array:
	var explicit: Variant = row.get("axes2")
	if explicit is Array and (explicit as Array).size() == 3:
		return (explicit as Array).duplicate()
	var axes: Array = row.get("axes", [0, 1, 0])
	if not (axes is Array) or axes.size() < 3:
		return [1, 1, 1]
	if int(axes[0]) == 0:
		return [0, 1, 0]
	if str(row.get("cat", "")) == "COMIC":
		return [1, 0, 1]
	return [1, 1, 1]


static func _rubric_item(item_id: String, code: String, cat: String, prompt_key: String, prompts: Dictionary, row: Dictionary, candidate_key: String, answer: Array, explanation: String, criteria: Array) -> Dictionary:
	return {
		"id": item_id,
		"type": "rubric",
		"category": cat,
		"group": T.GROUP_C,
		"language": code,
		"prompt": str(prompts.get(prompt_key, "")),
		"sourceText": str(row.get("src", "")),
		"translatedText": str(row.get(candidate_key, "")),
		"options": [],
		"rubricCriteria": criteria.duplicate(true),
		"correctAnswer": [int(answer[0]), int(answer[1]), int(answer[2])],
		"isCriticalRule": false,
		"points": T.POINTS_C,
		"explanation": explanation
	}


static func coverage_issues() -> Array:
	var issues: Array = []
	var seen_ids: Dictionary = {}
	for code in T.LANGS:
		var items := all_items(code)
		var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
		var c_novel := 0
		var c_comic := 0
		for entry in items:
			var item: Dictionary = entry
			var group := str(item.get("group", ""))
			counts[group] = int(counts.get(group, 0)) + 1
			if group == T.GROUP_C:
				if str(item.get("category", "")) == "NOVEL":
					c_novel += 1
				elif str(item.get("category", "")) == "COMIC":
					c_comic += 1
			var id := str(item.get("id", ""))
			if id.is_empty():
				issues.append("%s: item thiếu id" % code)
			elif seen_ids.has(id):
				issues.append("%s: trùng id %s" % [code, id])
			else:
				seen_ids[id] = true
			issues.append_array(_item_issues(code, item))
		if items.size() < 60:
			issues.append("%s: chỉ có %d item (<60)" % [code, items.size()])
		if int(counts[T.GROUP_A]) < 15:
			issues.append("%s: nhóm A chỉ có %d (<15)" % [code, int(counts[T.GROUP_A])])
		if int(counts[T.GROUP_B]) < 25:
			issues.append("%s: nhóm B chỉ có %d (<25)" % [code, int(counts[T.GROUP_B])])
		if int(counts[T.GROUP_C]) < 20:
			issues.append("%s: nhóm C chỉ có %d (<20)" % [code, int(counts[T.GROUP_C])])
		if c_novel < 5 or c_comic < 5:
			issues.append("%s: rubric NOVEL/COMIC thiếu (%d/%d)" % [code, c_novel, c_comic])
		if prompt_pack(code).is_empty():
			issues.append("%s: thiếu gói ngữ liệu" % code)
	return issues


static func _item_issues(code: String, item: Dictionary) -> Array:
	var out: Array = []
	var id := str(item.get("id", ""))
	for field in ["id", "type", "category", "group", "language", "prompt", "correctAnswer", "points", "explanation"]:
		if not item.has(field):
			out.append("%s: %s thiếu trường %s" % [code, id, field])
	if not ["POLICY", "NOVEL", "COMIC"].has(str(item.get("category", ""))):
		out.append("%s: %s category lạ" % [code, id])
	if str(item.get("type", "")) == "mcq":
		var options: Array = item.get("options", [])
		var answer := int(item.get("correctAnswer", -1))
		if options.size() < 2:
			out.append("%s: %s thiếu phương án" % [code, id])
		if answer < 0 or answer >= options.size():
			out.append("%s: %s đáp án ngoài phạm vi" % [code, id])
		var seen_options: Dictionary = {}
		for option in options:
			seen_options[str(option)] = true
		if seen_options.size() != options.size():
			out.append("%s: %s có phương án trùng nhau" % [code, id])
		if str(item.get("group", "")) == T.GROUP_B and str(item.get("sourceText", "")) == str(item.get("translatedText", "")):
			out.append("%s: %s bản dịch trùng bản gốc" % [code, id])
	elif str(item.get("type", "")) == "rubric":
		var criteria: Array = item.get("rubricCriteria", [])
		var answer2: Variant = item.get("correctAnswer")
		if criteria.size() != 3:
			out.append("%s: %s rubric không đủ 3 trục" % [code, id])
		else:
			for row_index in criteria.size():
				var row: Dictionary = criteria[row_index]
				var choices: Array = row.get("choices", [])
				if choices.size() != 3:
					out.append("%s: %s trục %d không đủ 3 lựa chọn" % [code, id, row_index])
				var seen_choices: Dictionary = {}
				for choice in choices:
					seen_choices[str(choice)] = true
				if seen_choices.size() != choices.size():
					out.append("%s: %s trục %d có lựa chọn trùng" % [code, id, row_index])
		if not (answer2 is Array) or (answer2 as Array).size() != 3:
			out.append("%s: %s đáp án rubric không phải 3 chỉ số" % [code, id])
		else:
			for value in answer2:
				if int(value) < 0 or int(value) > 2:
					out.append("%s: %s đáp án rubric ngoài phạm vi" % [code, id])
	return out
