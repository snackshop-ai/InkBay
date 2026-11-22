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

var bank: Array = []
var stats: Dictionary = {}
var profiles: Dictionary = {}
var current_user_id := "reader_demo"
var session: Dictionary = {}
var last_result: Dictionary = {}
var now_override := 0
var role_author := false
var role_translator := false
var last_event := ""
var _seq := 0
var _seed_version := 0


func initialize() -> void:
	var at := _system_now()
	_seed(at)
	var had_save := FileAccess.file_exists(SAVE_PATH)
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
	stats = AssessmentData.seed_stats()
	profiles = {}
	for row in AssessmentData.seed_profiles(at):
		var item: Dictionary = row
		profiles[str(item.get("user_id", ""))] = item
	session = {}
	last_result = {}
	last_event = "Ngân hàng đề %d câu đã sẵn sàng." % bank.size()
	_seed_version = AssessmentData.SEED_VERSION


# ---------------------------------------------------------------- người dùng & vai trò

func set_current_user(user_id: String) -> void:
	current_user_id = user_id
	if not profiles.has(user_id):
		profiles[user_id] = _fresh_profile(user_id, now())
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
	return str(profile().get("name", AssessmentData.MEMBER_NAME))


func _fresh_profile(user_id: String, at: int) -> Dictionary:
	return AssessmentData._profile(user_id, AssessmentData.MEMBER_NAME, T.TIER_NONE, 0, 0, 0, 0, 0, 0, false, false, at, [])


func accuracy() -> float:
	return AssessmentEngine.accuracy(profile())


func tier() -> int:
	return int(profile().get("tier", T.TIER_NONE))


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
	if lock_remaining() > 0 or cooldown_remaining() > 0:
		return {"ok": false, "message": blocked_reason()}
	if advanced and tier() < T.TIER_2:
		return {"ok": false, "message": "Bài kiểm tra nâng cao chỉ mở cho thẩm định viên Bậc 2 trở lên."}
	if advanced and not pure_reader():
		return {"ok": false, "message": "Cần là độc giả thuần túy để thi nâng cao thẩm định ngôn ngữ."}
	_seq += 1
	var seed := int(now() / 60) + _seq * 977 + current_user_id.hash()
	var drawn := AssessmentEngine.draw_exam(bank, profile().get("seen", []), stats, seed, advanced)
	if not bool(drawn.get("complete", false)):
		return {"ok": false, "message": "Ngân hàng đề chưa đủ 10 câu cho cấu hình này."}
	session = drawn
	session["started_at"] = now()
	session["deadline"] = now() + T.EXAM_DURATION_SECONDS
	session["prefix"] = AssessmentEngine.exam_code(seed)
	session["advanced"] = advanced
	last_result = {}
	last_event = "Đã bốc đề %s: 10 câu, 15 phút, %d biến thể tái sử dụng." % [str(session.get("prefix", "")), int(drawn.get("recycled", 0))]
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
	var target := profile()
	var prior_fails := int(target.get("exam_fail_count", 0))
	var result := AssessmentEngine.grade(session, answers, essay, elapsed_seconds, prior_fails)
	result["prefix"] = str(session.get("prefix", ""))
	result["advanced"] = bool(session.get("advanced", false))
	result["seed"] = int(session.get("seed", 0))
	result["at"] = now()
	_record_question_stats(result)
	_record_seen()
	target["last"] = {
		"score": float(result.get("score", 0.0)),
		"verdict": str(result.get("verdict", "")),
		"prefix": str(result.get("prefix", "")),
		"at": now()
	}
	var verdict := str(result.get("verdict", T.VERDICT_FAIL))
	if verdict == T.VERDICT_PASS:
		result["promotion"] = _apply_pass(result)
	elif verdict == T.VERDICT_BORDERLINE:
		var plan := AssessmentEngine.cross_review_plan(result, int(result.get("seed", 0)) + _seq, 0)
		target["pending_review"] = {
			"score": float(result.get("score", 0.0)),
			"seed": int(result.get("seed", 0)),
			"prefix": str(result.get("prefix", "")),
			"created_at": now(),
			"reviews": plan
		}
		result["review"] = {"plan": plan, "status": "pending"}
		last_event = "Bài %s rơi vùng biên %.1f%%: đã ẩn danh chuyển Thẩm định Bậc 2 / Bậc 3." % [str(result.get("prefix", "")), float(result.get("score", 0.0))]
	else:
		var cooldown := int(result.get("cooldown_hours", 0))
		if cooldown > 0:
			target["exam_fail_count"] = prior_fails + 1
			target["cooldown_until"] = now() + cooldown * 3600
		target["pending_review"] = {}
		last_event = "Bài %s chưa đạt: %s" % [str(result.get("prefix", "")), str(result.get("reason", ""))]
	_append_history(result)
	last_result = result
	session = {}
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "result": result}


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
	var outcome: Dictionary = {}
	if verdict == T.VERDICT_PASS:
		target["exam_passed"] = true
		outcome = _evaluate_tier(target)
		if str(outcome.get("action", "none")) == "promote":
			target["tier"] = int(outcome.get("to", target.get("tier", T.TIER_1)))
			target["cases_in_tier"] = 0
	else:
		target["exam_fail_count"] = int(target.get("exam_fail_count", 0)) + 1
		target["cooldown_until"] = now() + T.COOLDOWN_FIRST_HOURS * 3600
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
	last_event = "Hội đồng chéo %s: %s" % [str(T.VERDICT_LABELS.get(verdict, verdict)), str(resolved.get("note", ""))]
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


# ---------------------------------------------------------------- mô phỏng

func simulate_pass() -> Dictionary:
	var opened := _ensure_session(false)
	if not bool(opened.get("ok", false)):
		return opened
	return submit(_correct_answers(), _model_essay(), 600)


func simulate_gate_fail() -> Dictionary:
	var opened := _ensure_session(false)
	if not bool(opened.get("ok", false)):
		return opened
	var answers := _correct_answers()
	var flipped := false
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		if bool(question.get("gate", false)) and int(question.get("correct_index", -1)) >= 0:
			var total := maxi(1, int(question.get("options", []).size()))
			answers[int(question.get("index", 0))] = (int(question.get("correct_index", 0)) + 1) % total
			flipped = true
			break
	if not flipped:
		return {"ok": false, "message": "Đề hiện tại không có câu bắt buộc để thử."}
	return submit(answers, _model_essay(), 720)


func simulate_too_fast() -> Dictionary:
	var opened := _ensure_session(false)
	if not bool(opened.get("ok", false)):
		return opened
	return submit(_correct_answers(), _model_essay(), 45)


func simulate_borderline() -> Dictionary:
	var opened := _ensure_session(false)
	if not bool(opened.get("ok", false)):
		return opened
	var essay := _model_essay()
	var style_indices := _indices_of_part(T.PART_STYLE)
	var compare_indices := _indices_of_part(T.PART_COMPARE)
	for style_correct in [3, 2, 4, 1]:
		for compare_correct in [2, 1, 3, 0]:
			var answers := _correct_answers()
			for offset in range(style_correct, style_indices.size()):
				answers[int(style_indices[offset])] = _wrong_option(int(style_indices[offset]))
			for offset in range(compare_correct, compare_indices.size()):
				answers[int(compare_indices[offset])] = _wrong_option(int(compare_indices[offset]))
			var probe := AssessmentEngine.grade(session, answers, essay, 600, int(profile().get("exam_fail_count", 0)))
			var score := float(probe.get("score", 0.0))
			if score >= T.FAIL_SCORE and score < T.PASS_SCORE and bool(probe.get("gate_passed", false)):
				return submit(answers, essay, 600)
	return submit(_correct_answers(), _model_essay(), 600)


func simulate_cases(count: int, correct_count: int) -> Dictionary:
	var applied := 0
	for index in maxi(0, count):
		record_case(index < correct_count, true, true)
		applied += 1
	return {"ok": true, "message": "Đã ghi %d ca thẩm định (%d đúng) cho %s." % [applied, maxi(0, correct_count), profile_name()]}


func simulate_demote() -> Dictionary:
	var before := tier()
	if before < T.TIER_2:
		return {"ok": false, "message": "Hạ cấp tự động chỉ áp dụng từ Bậc 2 trở lên."}
	for index in 16:
		record_case(false, true, true)
	last_event = "Độ chính xác tụt còn %.1f%%: %s" % [accuracy(), last_event]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "demoted": tier() < before}


func advance_hours(hours: int) -> Dictionary:
	var shift := maxi(0, hours) * 3600
	if shift <= 0:
		return {"ok": false, "message": "Số giờ tua phải lớn hơn 0."}
	now_override = now() + shift
	last_event = "Đã tua %d giờ: hết cooldown và khóa nhận ca theo mốc thời gian." % hours
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func reset_demo() -> Dictionary:
	now_override = 0
	_seed(_system_now())
	last_event = "Đã đặt lại hồ sơ và ngân hàng đề mẫu."
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func _ensure_session(advanced: bool) -> Dictionary:
	if not session.is_empty():
		return {"ok": true, "message": "Dùng phiên thi đang mở."}
	return start_exam(advanced)


func _indices_of_part(part: String) -> Array:
	var out: Array = []
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("part", "")) == part and str(question.get("kind", T.KIND_MCQ)) == T.KIND_MCQ:
			out.append(int(question.get("index", 0)))
	return out


func _wrong_option(index: int) -> int:
	var entry: Dictionary = session.get("questions", [])[index]
	var total := maxi(1, int(entry.get("options", []).size()))
	return (int(entry.get("correct_index", 0)) + 1) % total


func _correct_answers() -> Array:
	var answers: Array = []
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			answers.append(-1)
			continue
		answers.append(int(question.get("correct_index", -1)))
	return answers


func _model_essay() -> String:
	for entry in session.get("questions", []):
		var question: Dictionary = entry
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			return str(question.get("model_answer", ""))
	return ""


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
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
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
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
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
			profiles[key] = item
	var stored_stats: Variant = data.get("stats", {})
	if typeof(stored_stats) == TYPE_DICTIONARY and not stored_stats.is_empty():
		stats = stored_stats
	current_user_id = str(data.get("current_user_id", current_user_id))
	now_override = int(data.get("now_override", 0))
	_seq = int(data.get("seq", _seq))
	last_event = str(data.get("last_event", last_event))
