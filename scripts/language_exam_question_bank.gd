class_name LanguageExamQuestionBank
extends RefCounted

# Ngân hàng đề Chứng chỉ Ngôn ngữ bản địa (NATIVE):
#   12 ngôn ngữ x 60 mục = 720 mục (>=20 Nhóm A, >=20 Nhóm B, >=20 Nhóm C mỗi
#   ngôn ngữ), toàn bộ là văn bản NOVEL/COMIC, không audio.
# Mỗi lượt bốc 12 mục: 5 A (ép đủ 2 dạng câu điểm liệt), 5 B (ép 1 câu
# native_bypass), 2 C (1 NOVEL + 1 COMIC). Ưu tiên câu chưa từng làm
# (Unseen First) theo (lang, NATIVE), rồi xáo thứ tự câu, đáp án và thứ hạng
# từng tiêu chí rubric kèm ánh xạ đáp án đúng.

const T = preload("res://scripts/language_exam_types.gd")
const BaseA := preload("res://scripts/native_cert_packs_en_vi.gd")
const BaseB := preload("res://scripts/native_cert_packs_zh_ja_ko.gd")
const BaseC := preload("res://scripts/native_cert_packs_es_fr_de.gd")
const BaseD := preload("res://scripts/native_cert_packs_pt_ru.gd")
const BaseE := preload("res://scripts/native_cert_packs_id_th.gd")
const Extras := preload("res://scripts/native_cert_packs_extras.gd")

const PACK_SCRIPTS := [BaseA, BaseB, BaseC, BaseD, BaseE]
const MIN_ITEMS_PER_LANGUAGE := 60
const MIN_ITEMS_PER_GROUP := 20
const MIN_TOTAL_ITEMS := 720

static var _packs_cache: Dictionary = {}
static var _items_cache: Dictionary = {}


static func _merge(target: Dictionary, language: String, source: Dictionary) -> void:
	if not target.has(language):
		target[language] = source.duplicate(true)
		return
	var row: Dictionary = target[language]
	for key in ["core", "nuance", "dossiers"]:
		var incoming: Variant = source.get(key, [])
		if incoming is Array:
			var bucket: Array = row.get(key, [])
			for entry in incoming:
				bucket.append((entry as Dictionary).duplicate(true))
			row[key] = bucket
	if not row.has("prompts") and source.has("prompts"):
		row["prompts"] = (source.get("prompts", {}) as Dictionary).duplicate(true)
	target[language] = row


static func packs() -> Dictionary:
	if not _packs_cache.is_empty():
		return _packs_cache
	var merged: Dictionary = {}
	for script in PACK_SCRIPTS:
		var built: Dictionary = script.build()
		for language in built.keys():
			_merge(merged, str(language), built[language])
	var extras: Dictionary = Extras.build()
	for language in extras.keys():
		_merge(merged, str(language), extras[language])
	_packs_cache = merged
	return _packs_cache


static func supported_languages() -> Array:
	var out: Array = []
	var ready := packs()
	for entry in T.LANGUAGES:
		var code := str((entry as Dictionary).get("code", ""))
		if ready.has(code):
			out.append(code)
	return out


static func has_bank(language: String) -> bool:
	return packs().has(T.normalize_language(language))


static func duration_for(_language: String) -> int:
	return T.DEFAULT_DURATION_SECONDS


static func _format_for(context: String, index: int) -> String:
	var low := context.to_lower()
	for token in ["comic", "truyện tranh", "漫画", "漫画", "cómic", "bande dessinée", "banda desenhada", "комикс", "komik", "การ์ตูน", "만화"]:
		if low.contains(token):
			return "COMIC"
	for token in ["novel", "novela", "roman", "роман", "小说", "小説", "소설", "tiểu thuyết", "นิยาย", "นวนิยาย"]:
		if low.contains(token):
			return "NOVEL"
	return "NOVEL" if index % 2 == 0 else "COMIC"


static func _choice_item(language: String, group: String, row: Dictionary, prompts: Dictionary, ok_variant: bool) -> Dictionary:
	var row_id := str(row.get("id", ""))
	var prefix := "nat_a_%s_%s" % [language, row_id] if group == T.GROUP_A else "nat_b_%s_%s" % [language, row_id]
	var answer := str(row.get("ok", ""))
	var distractors: Array = [str(row.get("b1", "")), str(row.get("b2", "")), str(row.get("b3", ""))]
	if not ok_variant:
		answer = str(row.get("b1", ""))
		distractors = [str(row.get("b2", "")), str(row.get("b3", "")), str(row.get("ok", ""))]
	var texts: Array = [answer]
	for value in distractors:
		texts.append(value)
	var options: Array = []
	for i in texts.size():
		options.append({"id": str(T.OPTION_IDS[i]), "text": str(texts[i])})
	return {
		"id": "%s_%s" % [prefix, "ok" if ok_variant else "bad"],
		"source_id": "%s:%s" % [row_id, "ok" if ok_variant else "bad"],
		"kind": "choice",
		"group": group,
		"format": _format_for(str(row.get("ctx", "")), row_id.hash()),
		"context": str(row.get("ctx", "")),
		"tag": str(row.get("tag", "")),
		"prompt": str(prompts.get("a_ok" if group == T.GROUP_A else "b_ok", "")) if ok_variant else str(prompts.get("a_bad" if group == T.GROUP_A else "b_bad", "")),
		"options": options,
		"correct_option_id": str(T.OPTION_IDS[0]),
		"critical": str(row.get("ck", "")) if ok_variant else "",
		"explanation": str(row.get("why", "")),
		"passage": "",
		"reading_seconds": 0,
	}


static func _rubric_items(language: String, dossier: Dictionary, prompts: Dictionary) -> Array:
	var dossier_id := str(dossier.get("id", ""))
	var base := {
		"kind": "rubric",
		"group": T.GROUP_C,
		"format": str(dossier.get("kind", "NOVEL")),
		"context": str(dossier.get("title", dossier.get("tag", ""))),
		"tag": str(dossier.get("tag", "")),
		"excerpt": str(dossier.get("excerpt", "")),
		"prompt": str(prompts.get("c_prompt", "")),
		"rubric": (prompts.get("rubric", []) as Array).duplicate(true),
		"critical": "",
		"options": [],
		"correct_option_id": "",
	}
	var standard: Dictionary = base.duplicate(true)
	standard["id"] = "nat_c_%s_%s_std" % [language, dossier_id]
	standard["source_id"] = "%s:std" % dossier_id
	standard["note"] = str(dossier.get("note", ""))
	standard["correct_picks"] = [2, 2, 2]
	standard["explanation"] = str(dossier.get("why", ""))
	var alternative: Dictionary = base.duplicate(true)
	alternative["id"] = "nat_c_%s_%s_alt" % [language, dossier_id]
	alternative["source_id"] = "%s:alt" % dossier_id
	alternative["note"] = str(prompts.get("alt_note_prefix", "")) + str(dossier.get("defect", ""))
	alternative["correct_picks"] = (dossier.get("alt", [1, 2, 2]) as Array).duplicate(true)
	alternative["explanation"] = str(prompts.get("alt_why", ""))
	return [standard, alternative]


static func _expand(language: String) -> Array:
	var pack: Dictionary = packs().get(language, {})
	if pack.is_empty():
		return []
	var prompts: Dictionary = pack.get("prompts", {})
	var out: Array = []
	var index := 0
	for row in pack.get("core", []):
		out.append(_choice_item(language, T.GROUP_A, row, prompts, true))
		out.append(_choice_item(language, T.GROUP_A, row, prompts, false))
		index += 1
	index = 0
	for row in pack.get("nuance", []):
		out.append(_choice_item(language, T.GROUP_B, row, prompts, true))
		out.append(_choice_item(language, T.GROUP_B, row, prompts, false))
		index += 1
	for dossier in pack.get("dossiers", []):
		for item in _rubric_items(language, dossier, prompts):
			out.append(item)
	return out


static func questions_for(language: String) -> Array:
	var code := T.normalize_language(language)
	if code.is_empty():
		return []
	if _items_cache.has(code):
		return (_items_cache[code] as Array).duplicate(true)
	var items := _expand(code)
	_items_cache[code] = items
	return items.duplicate(true)


static func estimate_reading_seconds(passage: String) -> int:
	var compact := passage.strip_edges()
	if compact.is_empty():
		return 0
	var cjk := false
	for i in compact.length():
		var code := compact.unicode_at(i)
		if (code >= 0x3040 and code <= 0x30ff) or (code >= 0x4e00 and code <= 0x9fff):
			cjk = true
			break
	if cjk:
		var compact_chars := compact.replace(" ", "").replace("\n", "").length()
		return maxi(20, int(ceil(float(compact_chars) / 6.0)) + 6)
	var words := _word_count(compact)
	return maxi(15, int(ceil(float(words) / 3.2)) + 6)


static func _word_count(text: String) -> int:
	var total := 0
	var in_word := false
	for i in text.length():
		var ch := text.substr(i, 1)
		var is_space := ch == " " or ch == "\n" or ch == "\t" or ch == "\r"
		if is_space:
			in_word = false
		elif not in_word:
			in_word = true
			total += 1
	return total


static func coverage_issues() -> Array:
	var issues: Array = []
	var total_items := 0
	var langs := supported_languages()
	if langs.size() < 12:
		issues.append("bank: only %d/12 languages" % langs.size())
	for entry in T.LANGUAGES:
		var language := str((entry as Dictionary).get("code", ""))
		var items := questions_for(language)
		if items.is_empty():
			issues.append("%s: no bank" % language)
			continue
		total_items += items.size()
		if items.size() < MIN_ITEMS_PER_LANGUAGE:
			issues.append("%s: %d items < %d" % [language, items.size(), MIN_ITEMS_PER_LANGUAGE])
		var seen: Dictionary = {}
		var group_counts: Dictionary = {}
		var criticals: Dictionary = {}
		var formats: Dictionary = {"NOVEL": 0, "COMIC": 0}
		for item in items:
			var row: Dictionary = item
			var id := str(row.get("id", ""))
			if seen.has(id):
				issues.append("%s: duplicate item id %s" % [language, id])
			seen[id] = true
			var group := str(row.get("group", ""))
			group_counts[group] = int(group_counts.get(group, 0)) + 1
			if not T.GROUPS.has(group):
				issues.append("%s/%s: unknown group %s" % [language, id, group])
			var critical := str(row.get("critical", ""))
			if not critical.is_empty():
				criticals[critical] = true
			if str(row.get("kind", "")) == "rubric":
				var rubric: Array = row.get("rubric", [])
				if rubric.size() != T.RUBRIC_CRITERIA:
					issues.append("%s/%s: rubric needs %d criteria" % [language, id, T.RUBRIC_CRITERIA])
				for criterion in rubric:
					var levels: Array = (criterion as Dictionary).get("levels", [])
					if levels.size() != 3:
						issues.append("%s/%s: criterion needs 3 levels" % [language, id])
				var picks: Array = row.get("correct_picks", [])
				if picks.size() != T.RUBRIC_CRITERIA:
					issues.append("%s/%s: needs %d picks" % [language, id, T.RUBRIC_CRITERIA])
				for pick in picks:
					var value := int(pick)
					if value < 0 or value > 2:
						issues.append("%s/%s: pick out of range" % [language, id])
				var fmt := str(row.get("format", ""))
				formats[fmt] = int(formats.get(fmt, 0)) + 1
				if str(row.get("excerpt", "")).strip_edges().is_empty():
					issues.append("%s/%s: rubric item has no excerpt" % [language, id])
			else:
				var texts: Dictionary = {}
				var options: Array = row.get("options", [])
				if options.size() != 4:
					issues.append("%s/%s: needs 4 options" % [language, id])
				for option in options:
					var text := str((option as Dictionary).get("text", "")).strip_edges()
					if text.is_empty():
						issues.append("%s/%s: empty option" % [language, id])
					texts[text] = true
				if texts.size() != 4:
					issues.append("%s/%s: duplicate option text" % [language, id])
				if not T.is_option(str(row.get("correct_option_id", ""))):
					issues.append("%s/%s: bad correct option" % [language, id])
		for group in T.GROUPS:
			if int(group_counts.get(group, 0)) < MIN_ITEMS_PER_GROUP:
				issues.append("%s/%s: %d items < %d" % [language, group, int(group_counts.get(group, 0)), MIN_ITEMS_PER_GROUP])
		for kind in T.CRITICAL_KINDS:
			if not criticals.has(kind):
				issues.append("%s: missing critical kind %s" % [language, kind])
		if int(formats.get("NOVEL", 0)) < 5 or int(formats.get("COMIC", 0)) < 5:
			issues.append("%s: needs 5 NOVEL and 5 COMIC dossiers" % language)
	if total_items < MIN_TOTAL_ITEMS:
		issues.append("bank: %d items < %d" % [total_items, MIN_TOTAL_ITEMS])
	return issues


static func item_count(language: String) -> int:
	return questions_for(language).size()


static func total_item_count() -> int:
	var total := 0
	for language in supported_languages():
		total += questions_for(str(language)).size()
	return total


static func _shuffled(items: Array, rng: RandomNumberGenerator) -> Array:
	var copy := items.duplicate(true)
	for index in range(copy.size() - 1, 0, -1):
		var swap := rng.randi_range(0, index)
		var tmp: Variant = copy[index]
		copy[index] = copy[swap]
		copy[swap] = tmp
	return copy


static func _unseen_first(items: Array, rng: RandomNumberGenerator, excluded: Dictionary) -> Array:
	var unseen: Array = []
	var seen: Array = []
	for item in items:
		var row: Dictionary = item
		if excluded.has(str(row.get("id", ""))):
			seen.append(row)
		else:
			unseen.append(row)
	return _shuffled(unseen, rng) + _shuffled(seen, rng)


static func _take_critical(pool: Array, kind: String, rng: RandomNumberGenerator, excluded: Dictionary) -> Dictionary:
	var matching: Array = []
	for item in pool:
		var row: Dictionary = item
		if str(row.get("critical", "")) == kind:
			matching.append(row)
	if matching.is_empty():
		return {}
	return (_unseen_first(matching, rng, excluded)[0] as Dictionary)


static func _materialise_choice(row: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var decorated: Array = []
	for option in row.get("options", []):
		var opt: Dictionary = option
		decorated.append({"text": str(opt.get("text", "")), "correct": str(opt.get("id", "")) == str(row.get("correct_option_id", ""))})
	var shuffled := _shuffled(decorated, rng)
	var options: Array = []
	var correct_id := "A"
	for index in shuffled.size():
		var option: Dictionary = shuffled[index]
		var option_id := str(T.OPTION_IDS[index])
		options.append({"id": option_id, "text": str(option.get("text", ""))})
		if bool(option.get("correct", false)):
			correct_id = option_id
	var out := row.duplicate(true)
	out["options"] = options
	out["correct_option_id"] = correct_id
	out["item_key"] = "%s#%d" % [str(row.get("id", "")), rng.randi()]
	return out


static func _materialise_rubric(row: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var picks: Array = row.get("correct_picks", [])
	var shown_rubric: Array = []
	var new_picks: Array = []
	var rubric: Array = row.get("rubric", [])
	for index in rubric.size():
		var criterion: Dictionary = (rubric[index] as Dictionary).duplicate(true)
		var levels: Array = criterion.get("levels", [])
		var order: Array = []
		for i in levels.size():
			order.append(i)
		order = _shuffled(order, rng)
		var shown_levels: Array = []
		var intended := int(picks[index]) if index < picks.size() else 2
		var shown_pick := 0
		for position in order.size():
			var original := int(order[position])
			shown_levels.append(str(levels[original]))
			if original == intended:
				shown_pick = position
		criterion["levels"] = shown_levels
		shown_rubric.append(criterion)
		new_picks.append(shown_pick)
	var out := row.duplicate(true)
	out["rubric"] = shown_rubric
	out["correct_picks"] = new_picks
	out["item_key"] = "%s#%d" % [str(row.get("id", "")), rng.randi()]
	return out


static func build_paper(language: String, now: int = 0, paper_seed: int = 0, exclude_ids: Array = []) -> Dictionary:
	var code := T.normalize_language(language)
	if code.is_empty() or not has_bank(code):
		return {}
	var at := now if now > 0 else int(Time.get_unix_time_from_system())
	var use_seed := paper_seed if paper_seed != 0 else (at ^ randi())
	var rng := RandomNumberGenerator.new()
	rng.seed = use_seed
	var pool := questions_for(code)
	var excluded: Dictionary = {}
	for id in exclude_ids:
		excluded[str(id)] = true
	var picked: Array = []
	var picked_ids: Dictionary = {}

	for kind in [T.CRITICAL_MACHINE, T.CRITICAL_LAYER]:
		var forced := _take_critical(pool, kind, rng, excluded)
		if not forced.is_empty():
			picked.append(forced)
			picked_ids[str(forced.get("id", ""))] = true
	var group_a: Array = []
	for item in pool:
		var row: Dictionary = item
		if str(row.get("group", "")) == T.GROUP_A and not picked_ids.has(str(row.get("id", ""))):
			group_a.append(row)
	for row in _unseen_first(group_a, rng, excluded):
		if picked.size() >= T.group_question_count(T.GROUP_A):
			break
		picked.append(row)
		picked_ids[str((row as Dictionary).get("id", ""))] = true

	var group_b: Array = []
	var bypass := _take_critical(pool, T.CRITICAL_BYPASS, rng, excluded)
	if not bypass.is_empty():
		picked.append(bypass)
		picked_ids[str(bypass.get("id", ""))] = true
	for item in pool:
		var row: Dictionary = item
		if str(row.get("group", "")) == T.GROUP_B and not picked_ids.has(str(row.get("id", ""))):
			group_b.append(row)
	var b_needed := T.group_question_count(T.GROUP_B) - (0 if bypass.is_empty() else 1)
	var b_taken := 0
	for row in _unseen_first(group_b, rng, excluded):
		if b_taken >= b_needed:
			break
		picked.append(row)
		picked_ids[str((row as Dictionary).get("id", ""))] = true
		b_taken += 1

	for format in ["NOVEL", "COMIC"]:
		var candidates: Array = []
		for item in pool:
			var row: Dictionary = item
			if str(row.get("group", "")) == T.GROUP_C and str(row.get("format", "")) == format and not picked_ids.has(str(row.get("id", ""))):
				candidates.append(row)
		var ordered := _unseen_first(candidates, rng, excluded)
		if not ordered.is_empty():
			var row: Dictionary = ordered[0]
			picked.append(row)
			picked_ids[str(row.get("id", ""))] = true

	var questions: Array = []
	for row in picked:
		var item: Dictionary = row
		if str(item.get("kind", "")) == "rubric":
			questions.append(_materialise_rubric(item, rng))
		else:
			questions.append(_materialise_choice(item, rng))
	questions = _shuffled(questions, rng)
	var group_counts: Dictionary = {}
	for group in T.GROUPS:
		var count := 0
		for question in questions:
			if str((question as Dictionary).get("group", "")) == group:
				count += 1
		group_counts[group] = count
	return {
		"id": "paper-%s-%d-%d" % [code, at, use_seed],
		"language": code,
		"duration_seconds": duration_for(code),
		"created_at": at,
		"seed": use_seed,
		"group_counts": group_counts,
		"questions": questions,
	}


static func all_correct_answers(paper: Dictionary) -> Dictionary:
	var answers: Dictionary = {}
	for question in paper.get("questions", []):
		var row: Dictionary = question
		var id := str(row.get("id", ""))
		if str(row.get("kind", "")) == "rubric":
			answers[id] = (row.get("correct_picks", []) as Array).duplicate()
		else:
			answers[id] = str(row.get("correct_option_id", ""))
	return answers