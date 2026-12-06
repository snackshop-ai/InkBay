extends SceneTree

const T = preload("res://scripts/reviewer_cert_types.gd")
const Bank = preload("res://scripts/reviewer_cert_bank.gd")
const Ex = preload("res://scripts/reviewer_cert_engine.gd")

var failures: Array = []


func _init() -> void:
	var issues := Bank.coverage_issues()
	for issue in issues:
		_fail(str(issue))
	for code in T.LANGS:
		_check_language(str(code))
	if failures.is_empty():
		print("REVIEWER_BANK_OK languages=%d" % T.LANGS.size())
		quit(0)
	else:
		for failure in failures:
			printerr("REVIEWER_BANK_FAIL " + str(failure))
		quit(1)


func _fail(message: String) -> void:
	failures.append(message)


func _check_language(code: String) -> void:
	var items := Bank.all_items(code)
	var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
	var media_hits := 0
	for entry in items:
		var item: Dictionary = entry
		counts[str(item.get("group", ""))] = int(counts.get(str(item.get("group", "")), 0)) + 1
		for field in ["prompt", "sourceText", "translatedText", "explanation"]:
			var text := str(item.get(field, "")).to_lower()
			if text.contains("data:audio") or text.contains(".mp3") or text.contains(".wav") or text.contains(".ogg"):
				media_hits += 1
	if items.size() != 76:
		_fail("%s: %d item, cần 76" % [code, items.size()])
	if int(counts[T.GROUP_A]) != 16 or int(counts[T.GROUP_B]) != 30 or int(counts[T.GROUP_C]) != 30:
		_fail("%s: A/B/C = %d/%d/%d, cần 16/30/30" % [code, int(counts[T.GROUP_A]), int(counts[T.GROUP_B]), int(counts[T.GROUP_C])])
	if media_hits > 0:
		_fail("%s: có %d trường chứa media" % [code, media_hits])
	var paper := Ex.draw_exam(code, [], 20260101 + code.hash())
	if not bool(paper.get("ok", false)):
		_fail("%s: không bốc được đề" % code)
		return
	if int(paper.get("items", []).size()) != 12:
		_fail("%s: đề có %d câu" % [code, int(paper.get("items", []).size())])
	var paper_counts: Dictionary = paper.get("counts", {})
	if int(paper_counts.get(T.GROUP_A, 0)) != 3 or int(paper_counts.get(T.GROUP_B, 0)) != 5 or int(paper_counts.get(T.GROUP_C, 0)) != 4:
		_fail("%s: đề A/B/C = %s" % [code, str(paper_counts)])
	var c_novel := 0
	var c_comic := 0
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		if str(item.get("group", "")) == T.GROUP_C:
			if str(item.get("category", "")) == "NOVEL":
				c_novel += 1
			elif str(item.get("category", "")) == "COMIC":
				c_comic += 1
		if str(item.get("type", "")) == "mcq":
			var options: Array = item.get("options", [])
			var answer := int(item.get("answer", -1))
			if answer < 0 or answer >= options.size():
				_fail("%s: %s đáp án ngoài phạm vi" % [code, str(item.get("id", ""))])
			elif str(options[answer]) != str(item.get("correctText", "")):
				_fail("%s: %s xáo đáp án sai" % [code, str(item.get("id", ""))])
	if c_novel != 2 or c_comic != 2:
		_fail("%s: nhóm C NOVEL/COMIC = %d/%d" % [code, c_novel, c_comic])
	if absf(Ex.total_points(paper.get("items", [])) - 100.0) > 0.1:
		_fail("%s: tổng điểm %.1f" % [code, Ex.total_points(paper.get("items", []))])
	var perfect := Ex.all_correct_answers(paper)
	var graded := Ex.grade(paper, perfect, 120)
	if absf(float(graded.get("score", 0.0)) - 100.0) > 0.1:
		_fail("%s: điểm hoàn hảo %.1f" % [code, float(graded.get("score", 0.0))])
	if str(graded.get("decision", "")) != T.DECISION_PASS:
		_fail("%s: hoàn hảo nhưng quyết định %s" % [code, str(graded.get("decision", ""))])
	var critical_answer := perfect.duplicate(true)
	var critical_id := ""
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		if bool(item.get("isCriticalRule", false)):
			critical_id = str(item.get("key", ""))
			var options2: Array = item.get("options", [])
			critical_answer[critical_id] = (int(item.get("answer", 0)) + 1) % options2.size()
			break
	if critical_id.is_empty():
		_fail("%s: đề không có câu điểm liệt" % code)
	else:
		var critical := Ex.grade(paper, critical_answer, 120)
		if str(critical.get("decision", "")) != T.DECISION_CRITICAL:
			_fail("%s: sai điểm liệt nhưng quyết định %s" % [code, str(critical.get("decision", ""))])
	var rubric_wrong := perfect.duplicate(true)
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		if str(item.get("type", "")) == "rubric":
			var values: Array = (rubric_wrong[str(item.get("key", ""))] as Array).duplicate()
			values[0] = (int(values[0]) + 1) % 3
			rubric_wrong[str(item.get("key", ""))] = values
			break
	var rubric_graded := Ex.grade(paper, rubric_wrong, 120)
	if float(rubric_graded.get("score", 100.0)) >= 100.0:
		_fail("%s: rubric sai một trục vẫn 100 điểm" % code)
	var seen_all: Array = []
	for entry in items:
		seen_all.append(str((entry as Dictionary).get("id", "")))
	var reused := Ex.draw_exam(code, seen_all, 777)
	if int(reused.get("recycled", 0)) != 12:
		_fail("%s: tái sử dụng %d câu, cần 12" % [code, int(reused.get("recycled", 0))])
