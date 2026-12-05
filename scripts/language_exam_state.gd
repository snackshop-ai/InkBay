class_name LanguageExamState
extends RefCounted

# Trạng thái chứng chỉ ngôn ngữ bản địa theo TỪNG ngôn ngữ ISO, độc lập:
#   NOT_STARTED -> nộp bài -> PASS: ACTIVE (hoặc PENDING_REVIEW khi bật hậu kiểm)
#                            -> FAIL/điểm liệt/anomaly: NOT_STARTED + chờ 72 giờ.
# Mỗi hồ sơ lưu danh sách item_id đã làm để lượt sau ưu tiên câu chưa gặp.
# Bài thi miễn phí: tuyệt đối không phát INK, sổ cái giữ 100 INK = 1 Pi.

signal changed

const SAVE_PREFIX := "user://language_exam_"
const SAVE_VERSION := 2
const T = preload("res://scripts/language_exam_types.gd")
const Bank = preload("res://scripts/language_exam_question_bank.gd")
const Grader = preload("res://scripts/language_exam_grader.gd")
const World := preload("res://scripts/world_languages_catalog.gd")

const SEEDED_LANGUAGES := ["en", "vi", "ja"]

var records: Dictionary = {}
var current_user_id := ""
var persist := true
var now_override := 0
var last_event := ""
var save_prefix := SAVE_PREFIX
var allow_legacy_import := true


func initialize(user_id: String = "", _seed_preview: bool = false) -> void:
	current_user_id = user_id
	records = {}
	if not _load():
		_seed()


func now() -> int:
	if now_override > 0:
		return now_override
	return int(Time.get_unix_time_from_system())


func set_now_override(value: int) -> void:
	now_override = value


func set_current_user(user_id: String) -> void:
	if current_user_id == user_id:
		return
	current_user_id = user_id
	records = {}
	if not _load():
		_seed()
	changed.emit()


func _seed() -> void:
	records = {}
	last_event = "Sẵn sàng ngân hàng đề 12 ngôn ngữ · hồ sơ sạch."
	_save()


func _empty_record(language: String) -> Dictionary:
	return {"language": language, "status": T.STATUS_NOT_STARTED, "retry_available_at": 0, "attempts": [], "seen": []}


func _paper_ids(paper: Dictionary) -> Array:
	var ids: Array = []
	for question in paper.get("questions", []):
		ids.append(str((question as Dictionary).get("id", "")))
	return ids


func _wrong_answer(question: Dictionary) -> Variant:
	if str(question.get("kind", "")) == "rubric":
		var picks: Array = (question.get("correct_picks", []) as Array).duplicate()
		for index in picks.size():
			picks[index] = (int(picks[index]) + 1) % 3
		return picks
	var correct := str(question.get("correct_option_id", ""))
	for option in question.get("options", []):
		var row: Dictionary = option
		if str(row.get("id", "")) != correct:
			return str(row.get("id", ""))
	return correct


func record_for(language: String) -> Dictionary:
	var canonical := World.canonicalize(language)
	if canonical.is_empty():
		canonical = language.to_lower()
	if records.has(canonical):
		return records[canonical]
	return _empty_record(canonical)


func status(language: String) -> String:
	return str(record_for(language).get("status", T.STATUS_NOT_STARTED))


func latest_attempt(language: String) -> Dictionary:
	var attempts: Array = record_for(language).get("attempts", [])
	if attempts.is_empty():
		return {}
	return attempts[0]


## Trạng thái NATIVE có bằng chứng thật cho cổng MODERATOR/REVIEWER. Dữ liệu
# demo/QA preview không bao giờ trả ACTIVE; PENDING_REVIEW vẫn khóa cổng.
func native_evidence_status(language: String) -> String:
	var canonical := World.canonicalize(language)
	if canonical.is_empty():
		return T.STATUS_NOT_STARTED
	var record := record_for(canonical)
	var raw := str(record.get("status", T.STATUS_NOT_STARTED))
	if raw == T.STATUS_PENDING_REVIEW:
		return T.STATUS_PENDING_REVIEW
	if raw != T.STATUS_ACTIVE:
		return T.STATUS_NOT_STARTED
	if bool(record.get("qa_preview", false)):
		return T.STATUS_NOT_STARTED
	var attempts: Array = record.get("attempts", [])
	if attempts.is_empty():
		return T.STATUS_NOT_STARTED
	var latest: Dictionary = attempts[0]
	if bool(latest.get("qa_preview", false)):
		return T.STATUS_NOT_STARTED
	var attempt_id := str(latest.get("id", ""))
	if attempt_id.begins_with("demo-") or attempt_id.begins_with("qa-"):
		return T.STATUS_NOT_STARTED
	var passed := false
	var report: Variant = latest.get("report", {})
	if typeof(report) == TYPE_DICTIONARY:
		passed = bool((report as Dictionary).get("passed", false))
	if str(latest.get("review_outcome", "")) == T.OUTCOME_PASS:
		passed = true
	if not passed:
		return T.STATUS_NOT_STARTED
	if str(latest.get("certificate_code", "")).is_empty():
		return T.STATUS_NOT_STARTED
	if int(latest.get("resolved_at", 0)) <= 0:
		return T.STATUS_NOT_STARTED
	return T.STATUS_ACTIVE


func seeded_items(language: String) -> Array:
	return (record_for(language).get("seen", []) as Array).duplicate()


func cooldown_remaining(language: String) -> int:
	var target := int(record_for(language).get("retry_available_at", 0))
	if target <= 0:
		return 0
	return maxi(0, target - now())


func can_start(language: String) -> Dictionary:
	var canonical := World.canonicalize(language)
	if canonical.is_empty() or not Bank.has_bank(canonical):
		return {"ok": false, "error": T.ERROR_BANK_UNAVAILABLE}
	var record := record_for(canonical)
	if str(record.get("status", T.STATUS_NOT_STARTED)) != T.STATUS_NOT_STARTED:
		return {"ok": false, "error": T.ERROR_STATUS_LOCKED}
	if cooldown_remaining(canonical) > 0:
		return {"ok": false, "error": T.ERROR_RETRY_COOLDOWN}
	return {"ok": true, "language": canonical}


func start_attempt(language: String, paper_seed: int = 0) -> Dictionary:
	var check := can_start(language)
	if not bool(check.get("ok", false)):
		return check
	var canonical := str(check.get("language", ""))
	var exclude: Array = seeded_items(canonical)
	var paper := Bank.build_paper(canonical, now(), paper_seed, exclude)
	if paper.is_empty():
		return {"ok": false, "error": T.ERROR_BANK_UNAVAILABLE}
	paper["excluded_count"] = exclude.size()
	return {"ok": true, "paper": paper, "language": canonical}


func submit(language: String, paper: Dictionary, answers: Dictionary, signals: Dictionary, total_threshold: int = T.TOTAL_PASS_PERCENT, group_threshold: int = T.GROUP_PASS_PERCENT) -> Dictionary:
	var canonical := World.canonicalize(language)
	var record := record_for(canonical)
	if str(record.get("status", T.STATUS_NOT_STARTED)) != T.STATUS_NOT_STARTED:
		return {"ok": false, "error": T.ERROR_STATUS_LOCKED}
	if str(paper.get("language", "")) != canonical:
		return {"ok": false, "error": T.ERROR_WRONG_LANGUAGE}
	var report := Grader.grade(paper, answers, signals, total_threshold, group_threshold)
	var at := int(signals.get("submitted_at", now()))
	var passed := bool(report.get("passed", false))
	var next := T.status_after_pass() if passed else T.STATUS_NOT_STARTED
	var attempt := {
		"id": "attempt-%s-%d-%d" % [canonical, at, int(paper.get("seed", 0))],
		"language": canonical,
		"paper": paper,
		"answers": answers.duplicate(true),
		"report": report,
		"submitted_at": at,
		"resolved_at": at if (passed and next == T.STATUS_ACTIVE) else 0,
		"review_outcome": T.OUTCOME_PASS if (passed and next == T.STATUS_ACTIVE) else (T.OUTCOME_FAIL if not passed else ""),
		"certificate_code": make_certificate_code(canonical, at, "attempt-%s-%d" % [canonical, at]) if (passed and next == T.STATUS_ACTIVE) else "",
	}
	var seen: Array = (record.get("seen", []) as Array).duplicate()
	for item_id in _paper_ids(paper):
		if not seen.has(item_id):
			seen.append(item_id)
	var attempts: Array = record.get("attempts", []).duplicate()
	attempts.push_front(attempt)
	records[canonical] = {
		"language": canonical,
		"status": next,
		"retry_available_at": 0 if passed else at + T.RETRY_COOLDOWN_HOURS * 3600,
		"attempts": attempts,
		"seen": seen,
	}
	if passed and next == T.STATUS_PENDING_REVIEW:
		last_event = "%s đạt điểm · chờ hậu kiểm." % canonical.to_upper()
	elif passed:
		last_event = "%s đạt · ACTIVE, mở chứng chỉ dịch thuật cùng ngôn ngữ." % canonical.to_upper()
	elif str(report.get("decision", "")) == T.DECISION_CRITICAL:
		last_event = "%s sai câu điểm liệt · thi lại sau %d giờ." % [canonical.to_upper(), T.RETRY_COOLDOWN_HOURS]
	elif str(report.get("decision", "")) == T.DECISION_ANOMALY:
		last_event = "%s bị gắn cờ thời gian · thi lại sau %d giờ." % [canonical.to_upper(), T.RETRY_COOLDOWN_HOURS]
	else:
		last_event = "%s chưa đạt · thi lại sau %d giờ." % [canonical.to_upper(), T.RETRY_COOLDOWN_HOURS]
	_save()
	changed.emit()
	return {"ok": true, "attempt": attempt, "report": report, "status": next}


func resolve_review(language: String, outcome: String) -> Dictionary:
	var canonical := World.canonicalize(language)
	var record := record_for(canonical)
	if str(record.get("status", "")) != T.STATUS_PENDING_REVIEW:
		return {"ok": false, "error": T.ERROR_STATUS_LOCKED}
	var attempts: Array = record.get("attempts", []).duplicate(true)
	if attempts.is_empty():
		return {"ok": false, "error": T.ERROR_NO_ATTEMPT}
	var attempt: Dictionary = attempts[0]
	var at := now()
	attempt["resolved_at"] = at
	attempt["review_outcome"] = outcome
	if outcome == T.OUTCOME_PASS:
		if str(attempt.get("certificate_code", "")).is_empty():
			attempt["certificate_code"] = make_certificate_code(canonical, at, str(attempt.get("id", "")))
		records[canonical] = {
			"language": canonical,
			"status": T.STATUS_ACTIVE,
			"retry_available_at": 0,
			"attempts": attempts,
			"seen": record.get("seen", []),
		}
		last_event = "%s đã ACTIVE · mở chứng chỉ dịch thuật cho %s." % [canonical.to_upper(), canonical.to_upper()]
	else:
		records[canonical] = {
			"language": canonical,
			"status": T.STATUS_NOT_STARTED,
			"retry_available_at": at + T.RETRY_COOLDOWN_HOURS * 3600,
			"attempts": attempts,
			"seen": record.get("seen", []),
		}
		last_event = "%s chưa đạt · thi lại sau %d giờ." % [canonical.to_upper(), T.RETRY_COOLDOWN_HOURS]
	_save()
	changed.emit()
	return {"ok": true, "attempt": attempt}


func set_preview_status(language: String, next_status: String) -> void:
	if not T.is_status(next_status):
		return
	var canonical := World.canonicalize(language)
	var record := record_for(canonical).duplicate(true)
	record["status"] = next_status
	record["qa_preview"] = true
	if not record.has("seen"):
		record["seen"] = []
	if next_status == T.STATUS_NOT_STARTED:
		record["retry_available_at"] = 0
	# QA/preview only changes the display status: it creates no attempt or certificate code,
	# and native_evidence_status ignores it, so preview can never open the NATIVE gate.
	records[canonical] = record
	last_event = "%s → %s (QA)." % [canonical.to_upper(), next_status]
	_save()
	changed.emit()


func clear_cooldown(language: String) -> void:
	var canonical := World.canonicalize(language)
	var record := record_for(canonical).duplicate(true)
	record["retry_available_at"] = 0
	records[canonical] = record
	_save()
	changed.emit()


func reset_progress() -> void:
	_seed()
	changed.emit()


func active_languages() -> Array:
	var out: Array = []
	for language in records.keys():
		if str(records[language].get("status", "")) == T.STATUS_ACTIVE:
			out.append(str(language))
	out.sort()
	return out


func pending_languages() -> Array:
	var out: Array = []
	for language in records.keys():
		if str(records[language].get("status", "")) == T.STATUS_PENDING_REVIEW:
			out.append(str(language))
	out.sort()
	return out


func make_certificate_code(language: String, at: int, attempt_id: String) -> String:
	var date := Time.get_datetime_dict_from_unix_time(at)
	var suffix := ""
	for i in attempt_id.length():
		var ch := attempt_id.substr(i, 1).to_lower()
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			suffix += ch
	suffix = suffix.substr(maxi(0, suffix.length() - 4)).to_upper()
	while suffix.length() < 4:
		suffix = "0" + suffix
	return "IB-%s-%04d%02d%02d-%s" % [language.to_upper(), int(date.get("year", 1970)), int(date.get("month", 1)), int(date.get("day", 1)), suffix]


func _save_path() -> String:
	var safe := ""
	var raw_id := current_user_id.strip_edges()
	for index in raw_id.length():
		var ch := raw_id.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			safe += ch
		else:
			safe += "_"
	if safe.is_empty():
		safe = "anonymous"
	return save_prefix + safe + ".json"


func _save() -> void:
	if not persist:
		return
	var payload := {
		"version": SAVE_VERSION,
		"user_id": current_user_id,
		"updated_at": now(),
		"records": records,
	}
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()


func _load() -> bool:
	if not persist:
		return false
	var path := _save_path()
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var raw := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	if str(data.get("user_id", "")) != current_user_id:
		return false
	var version := int(data.get("version", 0))
	if version != SAVE_VERSION and version != 1:
		return false
	var stored: Variant = data.get("records", {})
	if not (stored is Dictionary):
		return false
	records = {}
	for language in SEEDED_LANGUAGES:
		records[language] = _empty_record(language)
	for language in (stored as Dictionary).keys():
		var canonical := World.canonicalize(str(language))
		if canonical.is_empty():
			continue
		var row: Variant = stored[language]
		if not (row is Dictionary):
			continue
		var record: Dictionary = row
		if not T.is_status(str(record.get("status", ""))):
			continue
		var seen: Array = record.get("seen", []) if record.get("seen", []) is Array else []
		records[canonical] = {
			"language": canonical,
			"status": str(record.get("status", T.STATUS_NOT_STARTED)),
			"retry_available_at": int(record.get("retry_available_at", 0)),
			"attempts": record.get("attempts", []) if record.get("attempts", []) is Array else [],
			"seen": seen,
		}
	return true
