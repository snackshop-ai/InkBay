class_name AssessmentState
extends RefCounted

# Lớp trạng thái của Đánh giá Ngôn ngữ Bản địa.
# Mọi phép tính nằm trong AssessmentEngine (hàm thuần). Lớp này chỉ giữ dữ liệu,
# gọi engine, ghi lịch sử và lưu xuống user://. Không có phần thưởng INK nào:
# bậc thẩm định chỉ mở quyền hạn và trọng số trong các quỹ có sẵn.

signal changed

const SAVE_PATH := "user://language_assessment.json"
const SAVE_VERSION := 1
const T = preload("res://scripts/assessment_types.gd")
const C = preload("res://scripts/certified_languages.gd")

var bank: Array = []
var stats: Dictionary = {}
var profiles: Dictionary = {}
var current_user_id := ""
var session: Dictionary = {}
var last_result: Dictionary = {}
var now_override := 0
var role_author := false
var role_translator := false
var native_language := T.DEFAULT_EXAM_LANGUAGE
var last_event := ""
var _seq := 0
var _seed_version := 0
var save_path := SAVE_PATH


func initialize() -> void:
	var at := _system_now()
	_seed(at)
	var had_save := FileAccess.file_exists(save_path)
	_load()
	if not had_save:
		_save()


func _system_now() -> int:
	return int(Time.get_unix_time_from_system())


func now() -> int:
	if now_override > 0:
		return now_override
	return _system_now()


func _seed(at: int) -> void:
	bank = AssessmentData.bank()
	stats = {}
	profiles = {}
	session = {}
	last_result = {}
	last_event = "Ngân hàng đề %d câu đã sẵn sàng; hồ sơ bắt đầu trống." % bank.size()
	_seed_version = AssessmentData.SEED_VERSION


# ---------------------------------------------------------------- người dùng & vai trò

func set_current_user(user_id: String) -> void:
	current_user_id = user_id.strip_edges()
	if current_user_id.is_empty():
		session = {}
		last_result = {}
		role_author = false
		role_translator = false
		last_event = "Chưa có tài khoản đăng nhập; hồ sơ và lịch sử vẫn trống."
		changed.emit()
		return
	if not profiles.has(current_user_id):
		profiles[current_user_id] = _fresh_profile(current_user_id, now())
	session = {}
	last_result = {}
	last_event = "Đã chuyển hồ sơ ngôn ngữ sang %s." % profile_name()
	_save()
	changed.emit()


func set_role(has_author: bool, has_translator: bool) -> void:
	var changed_role := role_author != has_author or role_translator != has_translator
	role_author = has_author
	role_translator = has_translator
	if changed_role:
		if not pure_reader():
			last_event = "Huy hiệu Tác giả/Dịch giả đã khóa quyền nhận ca thẩm định chéo mới; phiên đang mở vẫn được hoàn tất."
		elif session.is_empty():
			last_event = "Đã trở về độc giả thuần túy: mở lại quyền nhận ca thẩm định chéo."
		changed.emit()


func pure_reader() -> bool:
	return not role_author and not role_translator


func lock_reason() -> String:
	if role_author:
		return "Huy hiệu Tác giả đang khóa quyền thẩm định chéo và xét lên Bậc 2 / Bậc 3. Không nhận ca mới; nốt ca đang mở được hoàn tất."
	if role_translator:
		return "Huy hiệu Dịch giả đang khóa quyền thẩm định chéo để tránh đánh trượt đối thủ cạnh tranh doanh thu bản dịch."
	return ""


func profile() -> Dictionary:
	if not profiles.has(current_user_id):
		profiles[current_user_id] = _fresh_profile(current_user_id, now())
	return profiles[current_user_id]


func profile_name() -> String:
	var display := str(profile().get("name", "")).strip_edges()
	if display.is_empty():
		return "Người đánh giá"
	return display


## Hồ sơ thẩm định mới bắt đầu trống: không cấp bậc, không ca đã chấm, không chứng chỉ.
# Mọi số liệu chỉ tăng từ chính các phiên chấm thật của tài khoản này.
func _fresh_profile(user_id: String, at: int) -> Dictionary:
	var profile := {
		"user_id": user_id,
		"name": "",
		"tier": T.TIER_NONE,
		"cases_total": 0,
		"cases_correct": 0,
		"cases_in_tier": 0,
		"cases_assigned": 0,
		"cases_missed": 0,
		"consecutive_timeouts": 0,
		"timeout_lock_until": 0,
		"exam_fail_count": 0,
		"cooldown_until": 0,
		"exam_passed": false,
		"advanced_passed": false,
		"seen": [],
		"history": [],
		"last": {},
		"pending_review": {},
		"created_at": at
	}
	profile["language_exams"] = {}
	return profile


func accuracy() -> float:
	return AssessmentEngine.accuracy(profile())


func tier() -> int:
	return int(profile().get("tier", T.TIER_NONE))


# ---------------------------------------------------------------- chứng chỉ theo từng ngôn ngữ

## Nạp trường language_exams cho hồ sơ cũ, KHÔNG tự cấp NATIVE từ exam_passed hay dữ
# liệu demo. Chỉ giữ bản ghi có bằng chứng thật (attempts > 0, at > 0, score > 0);
# bản ghi ACTIVE không có bằng chứng bị hạ về NOT_STARTED để không mở cổng vai trò.
func _bootstrap_languages(target: Dictionary, _legacy_exam_passed: bool = false) -> void:
	var raw: Variant = target.get("language_exams", {})
	var exams: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var clean: Dictionary = {}
	for key in exams.keys():
		var code := normalize_language(str(key))
		var row: Variant = exams[key]
		if code.is_empty() or typeof(row) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = (row as Dictionary).duplicate(true)
		record["language"] = code
		var status := T.language_status_key(str(record.get("status", T.LANG_NOT_STARTED)))
		var attempts := int(record.get("attempts", 0))
		var at := int(record.get("at", 0))
		var score := float(record.get("score", record.get("best_score", 0.0)))
		var evidenced := attempts > 0 and at > 0 and score > 0.0
		if status == T.LANG_ACTIVE and not evidenced:
			record["status"] = T.LANG_NOT_STARTED
		clean[code] = record
	target["language_exams"] = clean
	var last: Dictionary = target.get("last", {})
	var migrated := normalize_language(str(last.get("language", "")))
	if migrated.is_empty():
		migrated = normalize_language(str(target.get("last_language", "")))
	if migrated.is_empty() or clean.has(migrated):
		return
	var last_score := float(last.get("score", 0.0))
	var last_at := int(last.get("at", 0))
	if last_score <= 0.0 or last_at <= 0:
		return
	clean[migrated] = {
		"language": migrated,
		"status": T.LANG_ACTIVE,
		"score": last_score,
		"best_score": last_score,
		"attempts": int(target.get("exam_fail_count", 0)) + 1,
		"at": last_at
	}


## Chuẩn hóa về mã ISO lowercase. Chuỗi rỗng trả về rỗng, không bao giờ
# tự thay bằng một ngôn ngữ bản địa duy nhất.
func normalize_language(code: String) -> String:
	return C.normalize_language(code)


func language_exams() -> Dictionary:
	var raw: Variant = profile().get("language_exams", {})
	if typeof(raw) != TYPE_DICTIONARY:
		profile()["language_exams"] = {}
	return profile().get("language_exams", {})


func language_record(code: String) -> Dictionary:
	return language_exams().get(normalize_language(code), {})


func language_status(code: String) -> String:
	return T.language_status_key(str(language_record(code).get("status", T.LANG_NOT_STARTED)))


func has_active_language(code: String) -> bool:
	return language_status(code) == T.LANG_ACTIVE


## Trạng thái NATIVE có bằng chứng thật, dùng cho cổng MODERATOR/REVIEWER.
# PENDING_REVIEW vẫn khóa; ACTIVE chỉ khi có lần thi thật đã chấm, có điểm > 0.
func native_evidence_status(code: String) -> String:
	var record := language_record(code)
	var status := T.language_status_key(str(record.get("status", T.LANG_NOT_STARTED)))
	if status == T.LANG_PENDING_REVIEW:
		return status
	if status != T.LANG_ACTIVE:
		return T.LANG_NOT_STARTED
	if int(record.get("attempts", 0)) <= 0 or int(record.get("at", 0)) <= 0:
		return T.LANG_NOT_STARTED
	if float(record.get("score", record.get("best_score", 0.0))) <= 0.0:
		return T.LANG_NOT_STARTED
	return T.LANG_ACTIVE


func active_languages() -> Array:
	var out: Array = []
	var exams := language_exams()
	for key in exams.keys():
		if T.language_status_key(str((exams[key] as Dictionary).get("status", ""))) == T.LANG_ACTIVE:
			out.append(str(key))
	out.sort()
	return out


func pending_languages() -> Array:
	var out: Array = []
	var exams := language_exams()
	for key in exams.keys():
		if T.language_status_key(str((exams[key] as Dictionary).get("status", ""))) == T.LANG_PENDING_REVIEW:
			out.append(str(key))
	out.sort()
	return out


func language_label(code: String, ui_code: String = "en") -> String:
	return T.language_name(normalize_language(code), ui_code)


func language_status_label(code: String, ui_code: String = "en") -> String:
	return T.language_status_label(language_status(code), ui_code)


func language_lock_reason(code: String) -> String:
	if lock_remaining() > 0:
		return blocked_reason()
	if language_status(code) == T.LANG_PENDING_REVIEW:
		return "Bài đánh giá ngôn ngữ đang chờ xét duyệt: tạm khóa mở lại bài thi."
	if language_cooldown_remaining(code) > 0:
		return "Thi lại ngôn ngữ này còn %s sau lần trượt gần nhất." % AssessmentEngine.format_span(language_cooldown_remaining(code))
	if not session.is_empty() and normalize_language(str(session.get("language", ""))) != normalize_language(code):
		return "Đang có phiên thi của ngôn ngữ khác mở."
	return ""


func language_cooldown_remaining(code: String) -> int:
	return maxi(0, int(language_record(code).get("cooldown_until", 0)) - now())


func language_can_start(code: String) -> bool:
	if normalize_language(code).is_empty():
		return false
	if language_status(code) == T.LANG_PENDING_REVIEW:
		return false
	if not session.is_empty():
		return false
	if language_cooldown_remaining(code) > 0:
		return false
	return lock_remaining() <= 0


## Ghi trạng thái ngôn ngữ cho kiểm thử. Không phát INK.
func set_language_status(code: String, status_key: String, score: float = 0.0) -> Dictionary:
	var key := normalize_language(code)
	var exams := language_exams()
	var record: Dictionary = exams.get(key, {"attempts": 0, "best_score": 0.0, "at": 0})
	record["status"] = T.language_status_key(status_key)
	record["score"] = score
	record["best_score"] = maxf(float(record.get("best_score", 0.0)), score)
	record["at"] = now()
	exams[key] = record
	profile()["language_exams"] = exams
	last_event = "Ngôn ngữ %s: %s." % [language_label(key), T.language_status_label(str(record["status"]))]
	_save()
	changed.emit()
	return record


func promotion(detailed: bool = true) -> Dictionary:
	return AssessmentEngine.promotion_status(profile(), pure_reader(), detailed)


func on_time_rate() -> float:
	var assigned := int(profile().get("cases_assigned", 0))
	if assigned <= 0:
		return 100.0
	var missed := int(profile().get("cases_missed", 0))
	return AssessmentEngine.round1(float(assigned - missed) / float(assigned) * 100.0)


func cooldown_remaining() -> int:
	return maxi(0, int(profile().get("cooldown_until", 0)) - now())


func lock_remaining() -> int:
	return maxi(0, int(profile().get("timeout_lock_until", 0)) - now())


func can_start() -> bool:
	if not session.is_empty():
		return false
	return cooldown_remaining() <= 0 and lock_remaining() <= 0


func blocked_reason() -> String:
	if lock_remaining() > 0:
		return "Bị tạm khóa nhận ca thẩm định còn %s (bỏ hạn 2 ca liên tiếp)." % AssessmentEngine.format_span(lock_remaining())
	if cooldown_remaining() > 0:
		return "Cooldown thi lại còn %s sau lần trượt gần nhất." % AssessmentEngine.format_span(cooldown_remaining())
	return ""


# ---------------------------------------------------------------- làm bài

func start_exam(advanced: bool = false) -> Dictionary:
	return start_exam_for(native_language, advanced)


func start_exam_for(code: String, advanced: bool = false) -> Dictionary:
	var language := normalize_language(code)
	if language_status(language) == T.LANG_PENDING_REVIEW:
		return {"ok": false, "message": "Bài đánh giá %s đang chờ xét duyệt — chưa thể mở lại bài thi." % language_label(language)}
	if not session.is_empty():
		return {"ok": false, "message": "Đang có một phiên thi mở; hãy hoàn tất hoặc huỷ trước khi đổi ngôn ngữ."}
	if lock_remaining() > 0:
		return {"ok": false, "message": blocked_reason()}
	if language_cooldown_remaining(language) > 0:
		return {"ok": false, "message": language_lock_reason(language)}
	if advanced and tier() < T.TIER_2:
		return {"ok": false, "message": "Bài kiểm tra nâng cao chỉ mở cho thẩm định viên Bậc 2 trở lên."}
	if advanced and not pure_reader():
		return {"ok": false, "message": "Cần là độc giả thuần túy để thi nâng cao thẩm định ngôn ngữ."}
	_seq += 1
	var seed := int(now() / 60) + _seq * 977 + current_user_id.hash() + language.hash()
	var drawn := AssessmentEngine.draw_exam(bank, profile().get("seen", []), stats, seed, advanced)
	if not bool(drawn.get("complete", false)):
		return {"ok": false, "message": "Ngân hàng đề chưa đủ 10 câu cho cấu hình này."}
	session = drawn
	session["started_at"] = now()
	session["deadline"] = now() + T.EXAM_DURATION_SECONDS
	session["prefix"] = AssessmentEngine.exam_code(seed)
	session["advanced"] = advanced
	session["language"] = language
	last_result = {}
	last_event = "Đã bốc đề %s cho ngôn ngữ %s: 10 câu, 15 phút, %d biến thể tái sử dụng." % [
		str(session.get("prefix", "")), language_label(language), int(drawn.get("recycled", 0))
	]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func session_remaining() -> int:
	if session.is_empty():
		return 0
	return maxi(0, int(session.get("deadline", 0)) - now())


func cancel_session() -> void:
	if session.is_empty():
		return
	session = {}
	last_event = "Đã hủy phiên thi đang mở; không tính là một lần trượt."
	_save()
	changed.emit()


func exam_seconds_left() -> int:
	return session_remaining()


func submit(answers: Array, essay: String, elapsed_seconds: int) -> Dictionary:
	if session.is_empty():
		return {"ok": false, "message": "Chưa có phiên thi nào đang mở."}
	var exam_language := normalize_language(str(session.get("language", "")))
	var target := profile()
	# Số lần trượt tính riêng cho từng ngôn ngữ, không dùng bộ đếm chung.
	var prior_fails := int(language_record(exam_language).get("attempts", 0))
	var result := AssessmentEngine.grade(session, answers, essay, elapsed_seconds, prior_fails)
	result["prefix"] = str(session.get("prefix", ""))
	result["advanced"] = bool(session.get("advanced", false))
	result["seed"] = int(session.get("seed", 0))
	result["at"] = now()
	_record_question_stats(result)
	_record_seen()
	target["last"] = {
		"language": exam_language,
		"score": float(result.get("score", 0.0)),
		"verdict": str(result.get("verdict", "")),
		"prefix": str(result.get("prefix", "")),
		"at": now()
	}
	var verdict := str(result.get("verdict", T.VERDICT_FAIL))
	var cooldown := int(result.get("cooldown_hours", 0))
	_record_language_verdict(exam_language, verdict, float(result.get("score", 0.0)), cooldown)
	if verdict == T.VERDICT_PASS:
		var promotion := _apply_pass(result)
		result["promotion"] = promotion
		last_event = "Đạt bài đánh giá ngôn ngữ %s (%.1f%%). %s" % [
			language_label(exam_language), float(result.get("score", 0.0)), last_event
		]
	elif verdict == T.VERDICT_BORDERLINE:
		var plan := AssessmentEngine.cross_review_plan(result, int(result.get("seed", 0)) + _seq, 0)
		target["pending_review"] = {
			"score": float(result.get("score", 0.0)),
			"seed": int(result.get("seed", 0)),
			"prefix": str(result.get("prefix", "")),
			"language": exam_language,
			"created_at": now(),
			"reviews": plan
		}
		result["review"] = {"plan": plan, "status": "pending"}
		last_event = "Bài %s · %s rơi vùng biên %.1f%%: đã ẩn danh chuyển Thẩm định Bậc 2 / Bậc 3." % [
			str(result.get("prefix", "")), language_label(exam_language), float(result.get("score", 0.0))
		]
	else:
		# Cooldown đã được ghi riêng cho đúng ngôn ngữ trong _record_language_verdict.
		last_event = "Bài %s · %s chưa đạt: %s" % [str(result.get("prefix", "")), language_label(exam_language), str(result.get("reason", ""))]
	_append_history(result)
	last_result = result
	session = {}
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "result": result}


## Ghi kết quả vào đúng ngôn ngữ vừa thi; không đụng trạng thái ngôn ngữ khác.
func _record_language_verdict(language: String, verdict: String, score: float, cooldown_hours: int) -> void:
	var key := normalize_language(language)
	var exams := language_exams()
	var record: Dictionary = exams.get(key, {"attempts": 0, "best_score": 0.0, "at": 0})
	record["attempts"] = int(record.get("attempts", 0)) + 1
	record["score"] = score
	record["best_score"] = maxf(float(record.get("best_score", 0.0)), score)
	record["at"] = now()
	record["cooldown_until"] = 0
	if verdict == T.VERDICT_PASS:
		record["status"] = T.LANG_ACTIVE
	elif verdict == T.VERDICT_BORDERLINE:
		record["status"] = T.LANG_PENDING_REVIEW
	else:
		if str(record.get("status", "")) != T.LANG_ACTIVE:
			record["status"] = T.LANG_NOT_STARTED
		if cooldown_hours > 0:
			record["cooldown_until"] = now() + cooldown_hours * 3600
	exams[key] = record
	profile()["language_exams"] = exams


func _apply_pass(result: Dictionary) -> Dictionary:
	var target := profile()
	var advanced := bool(result.get("advanced", false))
	target["exam_passed"] = true
	if advanced:
		target["advanced_passed"] = true
	target["pending_review"] = {}
	var outcome := _evaluate_tier(target, advanced)
	if str(outcome.get("action", "none")) == "promote":
		target["tier"] = int(outcome.get("to", target.get("tier", T.TIER_NONE)))
		target["cases_in_tier"] = 0
		last_event = "Thăng %s. %s" % [T.tier_short(int(target.get("tier", T.TIER_1))), str(outcome.get("reason", ""))]
	else:
		last_event = "Đạt bài đánh giá (%.1f%%). Hồ sơ giữ %s." % [float(result.get("score", 0.0)), T.tier_short(tier())]
	return outcome


func _evaluate_tier(target: Dictionary, advanced_just_passed: bool = false) -> Dictionary:
	return AssessmentEngine.evaluate_tier(target, pure_reader(), now(), advanced_just_passed)


func _record_question_stats(result: Dictionary) -> void:
	var gate_rows: Array = result.get("gate_rows", [])
	var gate_correct := 0
	for row in gate_rows:
		var item: Dictionary = row
		if bool(item.get("correct", false)):
			gate_correct += 1
	var gate_wrong := gate_rows.size() - gate_correct
	var correct_left := int(result.get("mcq_correct", 0)) - gate_correct
	var wrong_left := int(result.get("mcq_total", 0)) - int(result.get("mcq_correct", 0)) - gate_wrong
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			continue
		var question_id := str(question.get("question_id", ""))
		if bool(question.get("gate", false)):
			var gate_ok := false
			for row in gate_rows:
				var gate_row: Dictionary = row
				if str(gate_row.get("key", "")) == str(question.get("gate_key", "")) and bool(gate_row.get("correct", false)):
					gate_ok = true
					break
			_bump_stat(question_id, gate_ok)
			continue
		var ok := correct_left > 0
		if ok:
			correct_left -= 1
		elif wrong_left > 0:
			wrong_left -= 1
		_bump_stat(question_id, ok)


func _bump_stat(question_id: String, correct: bool) -> void:
	if question_id.is_empty():
		return
	var stat: Dictionary = stats.get(question_id, {"exposure": 0, "correct": 0})
	stat["exposure"] = int(stat.get("exposure", 0)) + 1
	if correct:
		stat["correct"] = int(stat.get("correct", 0)) + 1
	stats[question_id] = stat


func _record_seen() -> void:
	var target := profile()
	var seen: Array = target.get("seen", [])
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		var key := AssessmentEngine.variant_key(str(question.get("question_id", "")), str(question.get("variant_id", "")))
		if not seen.has(key):
			seen.append(key)
	target["seen"] = seen


func _append_history(result: Dictionary) -> void:
	var target := profile()
	var history: Array = target.get("history", [])
	history.append({
		"at": now(),
		"label": "%s · bài %s" % [str(result.get("verdict_label", "")), str(result.get("prefix", ""))],
		"score": float(result.get("score", 0.0))
	})
	if history.size() > 20:
		history = history.slice(history.size() - 20, history.size())
	target["history"] = history


# ---------------------------------------------------------------- thẩm định chéo

func pending_review() -> Dictionary:
	return profile().get("pending_review", {})


func has_pending_review() -> bool:
	return not pending_review().is_empty()


func resolve_pending_review(bias: int = 0) -> Dictionary:
	var target := profile()
	var pending: Dictionary = target.get("pending_review", {})
	if pending.is_empty():
		return {"ok": false, "message": "Không có bài nào đang chờ thẩm định chéo."}
	if not pure_reader():
		return {"ok": false, "message": "Hồ sơ đang mang huy hiệu Tác giả/Dịch giả nên không thể tham gia hội đồng chéo."}
	var plan := AssessmentEngine.cross_review_plan({"score": float(pending.get("score", 0.0))}, int(pending.get("seed", 0)) + 7, bias)
	var resolved := AssessmentEngine.resolve_cross_review(plan)
	var verdict := str(resolved.get("final_verdict", T.VERDICT_FAIL))
	var language := normalize_language(str(pending.get("language", "")))
	var score := float(pending.get("score", 0.0))
	var outcome: Dictionary = {}
	if verdict == T.VERDICT_PASS:
		_record_language_verdict(language, verdict, score, 0)
		target["exam_passed"] = true
		outcome = _evaluate_tier(target)
		if str(outcome.get("action", "none")) == "promote":
			target["tier"] = int(outcome.get("to", target.get("tier", T.TIER_1)))
			target["cases_in_tier"] = 0
	else:
		_record_language_verdict(language, verdict, score, T.COOLDOWN_FIRST_HOURS)
	target["pending_review"] = {}
	last_result = {
		"verdict": verdict,
		"verdict_label": str(T.VERDICT_LABELS.get(verdict, verdict)),
		"reason": str(resolved.get("note", "")),
		"score": float(pending.get("score", 0.0)),
		"prefix": str(pending.get("prefix", "")),
		"review": resolved,
		"flags": [],
		"part_scores": {},
		"gate_rows": [],
		"gate_passed": true,
		"rubric": {},
		"promotion": outcome
	}
	last_event = "Hội đồng chéo %s · %s: %s" % [language_label(language), str(T.VERDICT_LABELS.get(verdict, verdict)), str(resolved.get("note", ""))]
	_append_history(last_result)
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "result": last_result}


# ---------------------------------------------------------------- ca thẩm định

func record_case(correct: bool, on_time: bool = true, in_tier: bool = true) -> Dictionary:
	var target := profile()
	target["cases_total"] = int(target.get("cases_total", 0)) + 1
	target["cases_assigned"] = int(target.get("cases_assigned", 0)) + 1
	if correct:
		target["cases_correct"] = int(target.get("cases_correct", 0)) + 1
	if in_tier and tier() >= T.TIER_1:
		target["cases_in_tier"] = int(target.get("cases_in_tier", 0)) + 1
	if on_time:
		target["consecutive_timeouts"] = 0
	else:
		target["cases_missed"] = int(target.get("cases_missed", 0)) + 1
	var outcome := _evaluate_tier(target)
	var action := str(outcome.get("action", "none"))
	if action == "promote":
		target["tier"] = int(outcome.get("to", target.get("tier", T.TIER_1)))
		target["cases_in_tier"] = 0
		last_event = "Thăng %s sau ca thẩm định thứ %d." % [T.tier_short(int(target.get("tier", T.TIER_1))), int(target.get("cases_total", 0))]
	elif action == "demote":
		target["tier"] = int(outcome.get("to", target.get("tier", T.TIER_1)))
		target["cases_in_tier"] = 0
		last_event = "Hạ xuống %s: %s" % [T.tier_short(int(target.get("tier", T.TIER_1))), str(outcome.get("reason", ""))]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "tier": outcome}


func record_timeout() -> Dictionary:
	var target := profile()
	target["cases_missed"] = int(target.get("cases_missed", 0)) + 1
	target["cases_assigned"] = int(target.get("cases_assigned", 0)) + 1
	target["consecutive_timeouts"] = int(target.get("consecutive_timeouts", 0)) + 1
	var lock := AssessmentEngine.suspension_for(target, now())
	if lock > 0:
		target["timeout_lock_until"] = lock
		last_event = "Bỏ hạn %d ca liên tiếp: tự động tắt nhận ca 24 giờ để tránh tắc phễu thẩm định." % int(target.get("consecutive_timeouts", 0))
	else:
		last_event = "Bỏ hạn 1 ca: thu hồi ca, giảm tỷ lệ đúng hạn, chuyển ca cho người khác."
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func pass_advanced_exam() -> Dictionary:
	if tier() < T.TIER_2:
		return {"ok": false, "message": "Cần đạt Bậc 2 trước khi làm bài kiểm tra nâng cao."}
	if not pure_reader():
		return {"ok": false, "message": lock_reason()}
	profile()["advanced_passed"] = true
	var outcome := _evaluate_tier(profile(), true)
	if str(outcome.get("action", "none")) == "promote":
		profile()["tier"] = int(outcome.get("to", T.TIER_3))
		profile()["cases_in_tier"] = 0
		last_event = "Đạt bài nâng cao sắc thái/thành ngữ và thăng Bậc 3 Cấp cao."
	else:
		last_event = "Đã qua bài nâng cao; cần đủ 50 ca và 93% độ chính xác để lên Bậc 3."
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "tier": outcome}


func reset_progress() -> Dictionary:
	now_override = 0
	_seed(_system_now())
	last_event = "Hồ sơ thẩm định đã trở về trạng thái trống."
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func reset_current_user_progress() -> Dictionary:
	if current_user_id.is_empty():
		return {"ok": false, "message": "Chưa chọn tài khoản sandbox."}
	profiles[current_user_id] = _fresh_profile(current_user_id, now())
	session = {}
	last_result = {}
	last_event = "Hồ sơ ngôn ngữ sandbox hiện tại đã được đặt lại."
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func bank_anomalies() -> Array:
	return AssessmentEngine.bank_anomalies(bank, stats)


func seen_count() -> int:
	return profile().get("seen", []).size()


func total_variants() -> int:
	var total := 0
	for item in bank:
		total += int(item.get("variants", []).size())
	return total


# ---------------------------------------------------------------- lưu trữ

func _save() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	var rows: Array = []
	for key in profiles.keys():
		rows.append(profiles[key])
	var payload := {
		"version": SAVE_VERSION,
		"seed_version": _seed_version,
		"current_user_id": current_user_id,
		"now_override": now_override,
		"seq": _seq,
		"last_event": last_event,
		"stats": stats,
		"profiles": rows
	}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return
	if int(data.get("seed_version", 0)) != AssessmentData.SEED_VERSION:
		return
	var stored_profiles: Variant = data.get("profiles", [])
	if typeof(stored_profiles) == TYPE_ARRAY and not stored_profiles.is_empty():
		profiles = {}
		for row in stored_profiles:
			var item: Dictionary = row
			var key := str(item.get("user_id", ""))
			if key.is_empty():
				continue
			if not item.has("seen"):
				item["seen"] = []
			_bootstrap_languages(item)
			profiles[key] = item
	var stored_stats: Variant = data.get("stats", {})
	if typeof(stored_stats) == TYPE_DICTIONARY and not stored_stats.is_empty():
		stats = stored_stats
	current_user_id = str(data.get("current_user_id", current_user_id))
	now_override = int(data.get("now_override", 0))
	_seq = int(data.get("seq", _seq))
	last_event = str(data.get("last_event", last_event))
