class_name LanguageExamGrader
extends RefCounted

# Chấm tự động hoàn toàn bằng Code + Structured Rubric, không gọi AI:
#   Nhóm A 5 x 7đ, Nhóm B 5 x 7đ, Nhóm C 2 x 15đ (3 tiêu chí x 5đ mỗi đoạn).
# Đạt khi tổng >= 80/100, không sai câu điểm liệt và không bị hạch định gian lận
# (anomaly). Không bao giờ phát INK; chỉ trả hồ sơ điểm cho LanguageExamState.

const T = preload("res://scripts/language_exam_types.gd")
const Bank := preload("res://scripts/language_exam_question_bank.gd")


static func _round_one(value: float) -> float:
	return round(value * 10.0) / 10.0


static func _selected_letter(value: Variant) -> String:
	if typeof(value) == TYPE_INT:
		var index := int(value)
		if index >= 0 and index < T.OPTION_IDS.size():
			return str(T.OPTION_IDS[index])
		return ""
	var text := str(value).strip_edges().to_upper()
	return text if T.is_option(text) else ""


static func _picks(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for entry in value:
			if typeof(entry) == TYPE_INT or typeof(entry) == TYPE_FLOAT:
				out.append(int(entry))
			else:
				var text := str(entry).strip_edges()
				out.append(int(text) if text.is_valid_int() else -1)
	return out


static func grade(paper: Dictionary, answers: Dictionary, signals: Dictionary, total_threshold: int = T.TOTAL_PASS_PERCENT, group_threshold: int = T.GROUP_PASS_PERCENT) -> Dictionary:
	var questions: Array = paper.get("questions", [])
	var results: Array = []
	var earned_total := 0.0
	var answered := 0
	var fully_correct := 0
	var critical_failed: Array = []
	var reading_seconds := 0
	for question in questions:
		var row: Dictionary = question
		var question_id := str(row.get("id", ""))
		var group := str(row.get("group", ""))
		var max_points := T.group_points(group)
		var earned := 0.0
		var is_correct := false
		var answered_item := false
		var result := {
			"question_id": question_id,
			"group": group,
			"prompt": str(row.get("prompt", "")),
			"kind": str(row.get("kind", "choice")),
			"context": str(row.get("context", "")),
			"format": str(row.get("format", "")),
			"critical": str(row.get("critical", "")),
			"explanation": str(row.get("explanation", "")),
			"max_points": max_points,
			"earned_points": 0.0,
			"correct": false,
		}
		if str(row.get("kind", "")) == "rubric":
			reading_seconds += Bank.estimate_reading_seconds(str(row.get("excerpt", "")))
			var picks := _picks(answers.get(question_id, []))
			var correct_picks: Array = row.get("correct_picks", [])
			var matched := 0
			if picks.size() == T.RUBRIC_CRITERIA:
				answered_item = true
				for index in T.RUBRIC_CRITERIA:
					var pick := int(picks[index])
					if pick >= 0 and pick < 3 and pick == int(correct_picks[index]):
						matched += 1
			earned = float(matched) * T.RUBRIC_CRITERION_POINTS
			is_correct = matched == T.RUBRIC_CRITERIA
			result["selected_picks"] = picks
			result["correct_picks"] = correct_picks
			result["matched_criteria"] = matched
		else:
			var selected := _selected_letter(answers.get(question_id, ""))
			var correct_option := str(row.get("correct_option_id", ""))
			answered_item = not selected.is_empty()
			is_correct = answered_item and selected == correct_option
			earned = max_points if is_correct else 0.0
			result["selected_option_id"] = selected
			result["correct_option_id"] = correct_option
		if answered_item:
			answered += 1
		if is_correct:
			fully_correct += 1
		earned_total += earned
		result["earned_points"] = earned
		result["correct"] = is_correct
		results.append(result)
		if str(row.get("critical", "")) != "" and not is_correct:
			critical_failed.append({"question_id": question_id, "kind": str(row.get("critical", "")), "group": group})

	var groups: Array = []
	var group_rows: Array = []
	var groups_by_key: Dictionary = {}
	var weak_groups: Array = []
	for group in T.GROUPS:
		var max_points := 0.0
		var group_earned := 0.0
		var correct := 0
		var total := 0
		for result in results:
			var row: Dictionary = result
			if str(row.get("group", "")) != group:
				continue
			total += 1
			max_points += float(row.get("max_points", 0.0))
			group_earned += float(row.get("earned_points", 0.0))
			if bool(row.get("correct", false)):
				correct += 1
		var percent := _round_one((group_earned / max_points) * 100.0) if max_points > 0.0 else 0.0
		var met := percent >= float(group_threshold)
		var row := {
			"group": group,
			"correct": correct,
			"total": total,
			"earned": _round_one(group_earned),
			"max_points": _round_one(max_points),
			"percent": percent,
			"threshold_met": met,
			"weight_percent": T.group_weight_percent(group),
		}
		groups.append(row)
		group_rows.append(row)
		groups_by_key[group] = row
		if not met:
			weak_groups.append(group)
	var score := _round_one(earned_total)
	var total_questions := questions.size()
	var unanswered := total_questions - answered
	var total_threshold_met := score >= float(total_threshold)
	var groups_threshold_met := weak_groups.is_empty()
	var critical_ok := critical_failed.is_empty()

	var reading_floor := maxi(60, int(round(float(reading_seconds) * 0.65)))
	var elapsed := maxi(0, int(signals.get("completion_duration_seconds", 0)))
	var submitted_by_timeout := bool(signals.get("submitted_by_timeout", false))
	var switches := int(signals.get("tab_or_screen_blur_count", 0))
	var too_fast := (not submitted_by_timeout) and elapsed < reading_floor
	var below_minimum := elapsed < T.MIN_EXAM_SECONDS and not submitted_by_timeout

	var flags: Array = []
	if submitted_by_timeout:
		flags.append({"code": T.FLAG_TIMEOUT, "severity": "info", "count": 0})
	if switches >= 3:
		flags.append({"code": T.FLAG_SWITCHING, "severity": "critical" if switches >= 6 else "warning", "count": switches})
	if too_fast:
		var severity := "critical" if (elapsed < reading_floor / 2 or elapsed < 45) else "warning"
		flags.append({"code": T.FLAG_TOO_FAST, "severity": severity, "count": 0})
	if below_minimum:
		flags.append({"code": T.FLAG_MIN_DURATION, "severity": "critical", "count": 0})
	if unanswered > 0:
		flags.append({"code": T.FLAG_INCOMPLETE, "severity": "warning", "count": unanswered})

	var high_priority := not critical_failed.is_empty()
	for flag in flags:
		if str((flag as Dictionary).get("severity", "")) == "critical":
			high_priority = true
	if switches >= 3 or too_fast or unanswered > 0:
		high_priority = true

	var decision := T.DECISION_FAIL
	if below_minimum:
		decision = T.DECISION_ANOMALY
	elif not critical_ok:
		decision = T.DECISION_CRITICAL
	elif total_threshold_met and groups_threshold_met:
		decision = T.DECISION_PASS
	var passed := decision == T.DECISION_PASS

	return {
		"id": "pre-%s" % str(paper.get("id", "")),
		"version": 2,
		"graded_at": int(signals.get("submitted_at", 0)),
		"language": str(paper.get("language", "")),
		"score": score,
		"total_percent": score,
		"total_points": 100.0,
		"total_correct": fully_correct,
		"total_questions": total_questions,
		"thresholds": {"total_percent": total_threshold, "group_percent": group_threshold, "pass_score": T.PASS_SCORE},
		"total_threshold_met": total_threshold_met,
		"groups_threshold_met": groups_threshold_met,
		"critical_ok": critical_ok,
		"critical_failed": critical_failed,
		"passed": passed,
		"decision": decision,
		"anomaly": decision == T.DECISION_ANOMALY,
		"preliminary_outcome": T.OUTCOME_PASS if passed else T.OUTCOME_FAIL,
		"groups": groups,
		"group_rows": group_rows,
		"groups_by_key": groups_by_key,
		"weak_groups": weak_groups,
		"flags": flags,
		"review_priority": "high" if high_priority else "standard",
		"answered_count": answered,
		"unanswered_count": unanswered,
		"reading_floor_seconds": reading_floor,
		"signals": signals.duplicate(true),
		"question_results": results,
	}