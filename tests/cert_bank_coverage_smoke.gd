extends RefCounted

## Phủ đề 12 ngôn ngữ cho 3 chứng chỉ:
## REVIEWER 12 × 5 câu, MODERATOR 12 × ≥60 mục + đề 12 mục / 100 điểm, TRANSLATOR
## 132 chiều (12 × 11) × 60 mục, mỗi chiều ra đề 5 A + 5 B + 3 C = 100 điểm.
## Chạy: Summer.exe --headless --path <project> -s res://tests/run_comic_smoke.gd

const ReviewerBank := preload("res://scripts/reviewer_question_bank.gd")
const ModBank := preload("res://scripts/mod_cert_question_bank.gd")
const ModEngine := preload("res://scripts/moderator_cert_engine.gd")
const ModT := preload("res://scripts/moderator_cert_types.gd")
const Bank := preload("res://scripts/cert_question_bank.gd")

const CertEngine := preload("res://scripts/translator_cert_engine.gd")
const T := preload("res://scripts/translator_cert_types.gd")

const LANGS := ["vi", "en", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_reviewer(out)
	_check_moderator(out)
	_check_translator_bank(out)
	_check_translator_papers(out)
	_check_grade(out)
	_check_lookups(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_reviewer(out: Dictionary) -> void:
	var langs: Array = ReviewerBank.languages()
	_check(out, "reviewer_12_languages", langs.size() == 12, langs.size())
	var ids := {}
	var total_questions := 0
	for code in LANGS:
		var items: Array = ReviewerBank.questions_for(str(code))
		total_questions += items.size()
		_check(out, "reviewer_count_%s" % str(code), items.size() == ReviewerBank.QUESTIONS_PER_LANGUAGE, items.size())
		for item in items:
			var prompt := str(item.get("prompt", ""))
			var key := "%s|%s" % [str(code), prompt]
			if ids.has(key):
				_check(out, "reviewer_unique_%s" % key, false, key)
			ids[key] = true
			var options: Array = item.get("options", [])
			var answer := int(item.get("answer", -1))
			_check(out, "reviewer_options_%s" % key, options.size() >= 3 and answer >= 0 and answer < options.size(), options.size())
			_check(out, "reviewer_prompt_%s" % key, not prompt.is_empty(), key)
	_check(out, "reviewer_60_questions", total_questions == 60, total_questions)
	_check(out, "reviewer_coverage_clean", (ReviewerBank.coverage_issues() as Array).is_empty(), ReviewerBank.coverage_issues())


func _check_moderator(out: Dictionary) -> void:
	var langs: Array = ModBank.languages()
	_check(out, "moderator_12_languages", langs.size() == 12, langs.size())
	var ids := {}
	var grand_total := 0
	for code in LANGS:
		var code_s := str(code)
		var items: Array = ModBank.all_items(code_s)
		grand_total += items.size()
		_check(out, "moderator_count_%s" % code_s, items.size() >= 60, items.size())
		var counts := {ModT.GROUP_A: 0, ModT.GROUP_B: 0, ModT.GROUP_C: 0}
		var criticals := {}
		var novels := 0
		var comics := 0
		for item in items:
			var row: Dictionary = item
			var id := str(row.get("id", ""))
			if ids.has(id):
				_check(out, "moderator_unique_%s" % id, false, id)
			ids[id] = true
			_check(out, "moderator_lang_tag_%s" % id, str(row.get("lang", "")) == code_s, row.get("lang", ""))
			var group := str(row.get("group", ""))
			counts[group] = int(counts.get(group, 0)) + 1
			var critical_kind := str(row.get("critical_kind", ""))
			if not critical_kind.is_empty():
				criticals[critical_kind] = true
			if group == ModT.GROUP_C:
				if str(row.get("kind", "")) == ModT.CASE_KIND_NOVEL:
					novels += 1
				elif str(row.get("kind", "")) == ModT.CASE_KIND_COMIC:
					comics += 1
				var criteria: Array = row.get("criteria", [])
				_check(out, "moderator_rubric3_%s" % id, criteria.size() == ModT.RUBRIC_CRITERIA, criteria.size())
				for criterion in criteria:
					var axis: Dictionary = criterion
					var levels: Array = axis.get("options", [])
					var pick := int(axis.get("answer", -1))
					_check(out, "moderator_rubric_answer_%s_%s" % [id, str(axis.get("key", ""))], levels.size() >= 3 and pick >= 0 and pick < levels.size(), pick)
			else:
				var options: Array = row.get("options", [])
				var answer := int(row.get("answer", -1))
				_check(out, "moderator_answer_%s" % id, options.size() >= 4 and answer >= 0 and answer < options.size(), answer)
		_check(out, "moderator_a20_%s" % code_s, int(counts[ModT.GROUP_A]) >= 20, counts[ModT.GROUP_A])
		_check(out, "moderator_b20_%s" % code_s, int(counts[ModT.GROUP_B]) >= 20, counts[ModT.GROUP_B])
		_check(out, "moderator_c20_%s" % code_s, int(counts[ModT.GROUP_C]) >= 20, counts[ModT.GROUP_C])
		_check(out, "moderator_novel_comic_%s" % code_s, novels >= 8 and comics >= 8, [novels, comics])
		_check(out, "moderator_critical_%s" % code_s, criticals.has("anonymity") and criticals.has("conflict") and criticals.has("mint"), criticals.keys())
		_check_moderator_paper(out, code_s, items)
	_check(out, "moderator_720", grand_total >= 720, grand_total)
	_check(out, "moderator_coverage_clean", (ModBank.coverage_issues() as Array).is_empty(), ModBank.coverage_issues())


func _check_moderator_paper(out: Dictionary, code: String, items: Array) -> void:
	var paper: Dictionary = ModEngine.draw_exam([code], [], 4242 + code.length())
	var paper_items: Array = paper.get("items", [])
	_check(out, "moderator_paper_ok_%s" % code, bool(paper.get("ok", false)) and paper_items.size() == ModT.EXAM_QUESTION_COUNT, paper_items.size())
	var by_id := {}
	for item in items:
		by_id[str((item as Dictionary).get("id", ""))] = item
	var counts := {ModT.GROUP_A: 0, ModT.GROUP_B: 0, ModT.GROUP_C: 0}
	var novels := 0
	var comics := 0
	var mapping_ok := true
	for entry in paper_items:
		var row: Dictionary = entry
		var group := str(row.get("group", ""))
		counts[group] = int(counts.get(group, 0)) + 1
		var source: Dictionary = by_id.get(str(row.get("item_id", "")), {})
		if source.is_empty():
			mapping_ok = false
			continue
		if group == ModT.GROUP_C:
			if str(row.get("kind", "")) == ModT.CASE_KIND_NOVEL:
				novels += 1
			elif str(row.get("kind", "")) == ModT.CASE_KIND_COMIC:
				comics += 1
			var criteria: Array = row.get("criteria", [])
			var source_criteria: Array = source.get("criteria", [])
			if criteria.size() != ModT.RUBRIC_CRITERIA or source_criteria.size() != criteria.size():
				mapping_ok = false
				continue
			for index in criteria.size():
				var axis: Dictionary = criteria[index]
				var base_axis: Dictionary = source_criteria[index]
				var levels: Array = axis.get("options", [])
				var pick := int(axis.get("answer", -1))
				var base_levels: Array = base_axis.get("options", [])
				var base_pick := int(base_axis.get("answer", -1))
				if pick < 0 or pick >= levels.size() or base_pick < 0 or base_pick >= base_levels.size():
					mapping_ok = false
				elif str(levels[pick]) != str(base_levels[base_pick]):
					mapping_ok = false
		else:
			var options: Array = row.get("options", [])
			var answer := int(row.get("answer", -1))
			var base_options: Array = source.get("options", [])
			var base_answer := int(source.get("answer", -1))
			if answer < 0 or answer >= options.size() or base_answer < 0 or base_answer >= base_options.size():
				mapping_ok = false
			elif str(options[answer]) != str(base_options[base_answer]):
				mapping_ok = false
	_check(out, "moderator_paper_shape_%s" % code, int(counts[ModT.GROUP_A]) == 5 and int(counts[ModT.GROUP_B]) == 5 and int(counts[ModT.GROUP_C]) == 2 and novels == 1 and comics == 1 and mapping_ok, counts)
	var seen: Array = []
	for entry in paper_items:
		seen.append(str((entry as Dictionary).get("item_id", "")))
	var second: Dictionary = ModEngine.draw_exam([code], seen, 777 + code.length())
	var overlap := 0
	for entry in second.get("items", []):
		if seen.has(str((entry as Dictionary).get("item_id", ""))):
			overlap += 1
	_check(out, "moderator_unseen_first_%s" % code, bool(second.get("ok", false)) and overlap == 0, overlap)
	var all_ids: Array = []
	for item in items:
		all_ids.append(str((item as Dictionary).get("id", "")))
	var third: Dictionary = ModEngine.draw_exam([code], all_ids, 99)
	_check(out, "moderator_recycles_%s" % code, int(third.get("recycled", -1)) == ModT.EXAM_QUESTION_COUNT, third.get("recycled", -1))


func _check_translator_bank(out: Dictionary) -> void:
	var pairs: Array = Bank.pairs()
	_check(out, "translator_132_directions", pairs.size() == 132, pairs.size())
	var seen_pairs := {}
	var total_items := 0
	for entry in pairs:
		var code := str((entry as Dictionary).get("code", ""))
		_check(out, "translator_pair_open_%s" % code, bool((entry as Dictionary).get("open", false)), code)
		_check(out, "translator_pair_directed_%s" % code, T.direction_source(code) != T.direction_target(code), code)
		_check(out, "translator_pair_unique_%s" % code, not seen_pairs.has(code), code)
		seen_pairs[code] = true
		var items: Array = Bank.items_for(code)
		_check(out, "translator_items_%s" % code, items.size() == 60, items.size())
		total_items += items.size()
		var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
		var criticals := {}
		var ids := {}
		for item in items:
			var row: Dictionary = item
			var id := str(row.get("id", ""))
			var group := str(row.get("group", ""))
			counts[group] = int(counts.get(group, 0)) + 1
			if ids.has(id):
				_check(out, "translator_unique_%s_%s" % [code, id], false, id)
			ids[id] = true
			if str(row.get("critical_kind", "")) != "":
				criticals[str(row.get("critical_kind", ""))] = true
			_check(out, "translator_direction_%s_%s" % [code, id],
				str(row.get("source_lang", "")) == T.direction_source(code) and str(row.get("target_lang", "")) == T.direction_target(code), id)
			var options: Array = row.get("options", [])
			var answer := int(row.get("answer", -1))
			_check(out, "translator_answer_%s_%s" % [code, id], options.size() >= 2 and answer >= 0 and answer < options.size(), answer)
			var distinct := {}
			for option in options:
				distinct[str(option)] = true
			_check(out, "translator_distinct_%s_%s" % [code, id], distinct.size() == options.size(), options)
			if group != T.GROUP_C:
				_check(out, "translator_context_%s_%s" % [code, id], not str(row.get("context", "")).strip_edges().is_empty(), id)
		_check(out, "translator_a20_%s" % code, int(counts[T.GROUP_A]) >= 20, counts[T.GROUP_A])
		_check(out, "translator_b20_%s" % code, int(counts[T.GROUP_B]) >= 20, counts[T.GROUP_B])
		_check(out, "translator_c20_%s" % code, int(counts[T.GROUP_C]) >= 20, counts[T.GROUP_C])
		_check(out, "translator_critical_%s" % code,
			criticals.has("direction") and criticals.has("identity") and criticals.has("conflict") and criticals.has("mint"), criticals.keys())
	_check(out, "translator_7920_items", total_items == 7920, total_items)
	_check(out, "translator_coverage_clean", (Bank.coverage_issues() as Array).is_empty(), Bank.coverage_issues())


func _check_translator_papers(out: Dictionary) -> void:
	for entry in Bank.pairs():
		var code := str((entry as Dictionary).get("code", ""))
		var paper: Dictionary = CertEngine.draw_exam(code, [], 909)
		var items: Array = paper.get("items", [])
		_check(out, "translator_paper_ok_%s" % code, bool(paper.get("ok", false)) and items.size() == T.EXAM_QUESTION_COUNT, items.size())
		var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
		var points := 0.0
		var criticals := 0
		var mapping_ok := true
		for raw in items:
			var row: Dictionary = raw
			var group := str(row.get("group", ""))
			counts[group] = int(counts.get(group, 0)) + 1
			points += float(row.get("points", 0.0))
			if bool(row.get("critical", false)):
				criticals += 1
			var source: Dictionary = Bank.item_by_id(code, str(row.get("item_id", "")))
			if source.is_empty():
				mapping_ok = false
				continue
			var options: Array = row.get("options", [])
			var answer := int(row.get("answer", -1))
			var base_options: Array = source.get("options", [])
			var base_answer := int(source.get("answer", -1))
			if answer < 0 or answer >= options.size() or base_answer < 0 or base_answer >= base_options.size():
				mapping_ok = false
			elif str(options[answer]) != str(base_options[base_answer]):
				mapping_ok = false
			if str(row.get("source_lang", "")) != T.direction_source(code) or str(row.get("target_lang", "")) != T.direction_target(code):
				mapping_ok = false
		_check(out, "translator_paper_shape_%s" % code,
			int(counts[T.GROUP_A]) == 5 and int(counts[T.GROUP_B]) == 5 and int(counts[T.GROUP_C]) == 3 and is_equal_approx(points, 100.0), counts)
		_check(out, "translator_paper_critical_%s" % code, criticals >= 1, criticals)
		_check(out, "translator_paper_mapping_%s" % code, mapping_ok, code)
		var seen: Array = []
		for raw in items:
			seen.append(str((raw as Dictionary).get("item_id", "")))
		var second: Dictionary = CertEngine.draw_exam(code, seen, 777)
		var overlap := 0
		for raw in second.get("items", []):
			if seen.has(str((raw as Dictionary).get("item_id", ""))):
				overlap += 1
		_check(out, "translator_unseen_first_%s" % code, bool(second.get("ok", false)) and overlap == 0, overlap)
		var all_ids: Array = []
		for raw in Bank.items_for(code):
			all_ids.append(str((raw as Dictionary).get("id", "")))
		var third: Dictionary = CertEngine.draw_exam(code, all_ids, 99)
		_check(out, "translator_recycles_%s" % code, int(third.get("recycled", -1)) == T.EXAM_QUESTION_COUNT, third.get("recycled", -1))


func _check_grade(out: Dictionary) -> void:
	var paper: Dictionary = CertEngine.draw_exam("vi->ja", [], 4242)
	var answers: Dictionary = CertEngine.all_correct_answers(paper)
	var graded: Dictionary = CertEngine.grade(paper, answers, T.MIN_EXAM_SECONDS)
	_check(out, "grade_full_mark", is_equal_approx(float(graded.get("score", 0.0)), 100.0), graded.get("score", 0.0))
	_check(out, "grade_full_pass", str(graded.get("decision", "")) == T.DECISION_PASS, graded.get("decision", ""))
	var wrong: Dictionary = answers.duplicate()
	for raw in paper.get("items", []):
		var row: Dictionary = raw
		if bool(row.get("critical", false)):
			var other := (int(row.get("answer", 0)) + 1) % (row.get("options", []) as Array).size()
			wrong[str(row.get("key", ""))] = other
			break
	var critical_grade: Dictionary = CertEngine.grade(paper, wrong, T.MIN_EXAM_SECONDS)
	_check(out, "grade_critical_blocks", str(critical_grade.get("decision", "")) == T.DECISION_CRITICAL, critical_grade.get("decision", ""))
	var fast: Dictionary = CertEngine.grade(paper, answers, 3)
	_check(out, "grade_too_fast_anomaly", str(fast.get("decision", "")) == T.DECISION_ANOMALY, fast.get("decision", ""))


func _check_lookups(out: Dictionary) -> void:
	_check(out, "direction_distinct", T.direction("en", "vi") != T.direction("vi", "en"))
	_check(out, "swap_en_vi", T.swap("en->vi") == "vi->en", T.swap("en->vi"))
	_check(out, "swap_roundtrip", T.swap(T.swap("ja->de")) == "ja->de", T.swap(T.swap("ja->de")))
	_check(out, "swap_invalid", T.swap("en->en") == "", T.swap("en->en"))
	_check(out, "legacy_en_vi_to_vi_en", T.normalize_direction("en-vi") == "vi->en", T.normalize_direction("en-vi"))
	_check(out, "legacy_bare_ja_to_en_ja", T.normalize_direction("ja") == "en->ja", T.normalize_direction("ja"))
	_check(out, "legacy_pipe", T.normalize_direction("en|vi") == "vi->en", T.normalize_direction("en|vi"))
	var meta: Dictionary = Bank.pair_meta("ja->vi")
	_check(out, "meta_source", str(meta.get("source", "")) == "ja", meta)
	_check(out, "meta_target", str(meta.get("target", "")) == "vi", meta)
	_check(out, "meta_note_not_empty", not str(meta.get("note", "")).is_empty(), meta)
	var first: Dictionary = Bank.items_for("ja->vi")[0]
	var lookup: Dictionary = Bank.item_by_id("ja->vi", str(first.get("id", "")))
	_check(out, "item_by_id_directed", not lookup.is_empty(), first.get("id", ""))
	_check(out, "direction_short_arrow", T.direction_short("ja->vi") == "JA → VI", T.direction_short("ja->vi"))
	_check(out, "no_audio_language", not T.language_codes().is_empty() and T.language_codes().size() == 12, T.language_codes().size())

func _check(out: Dictionary, key: String, condition: bool, detail: Variant = "") -> void:
	if condition:
		out[key] = true
		return
	out["failed_%s" % key] = "expected true :: %s" % str(detail)


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if str(key).begins_with("failed_"):
			failed += 1
	return failed
