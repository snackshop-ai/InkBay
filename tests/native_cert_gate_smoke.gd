extends SceneTree

# Cổng NATIVE cho MODERATOR/REVIEWER phải fail-closed: không nhận dữ liệu demo,
# preview hay appLanguage; bài thi lưu theo user_id; resolver ẩn mã/điểm khi chưa
# ACTIVE thật; 12 ngôn ngữ không tràn bề ngang thẻ chứng chỉ.

const L = preload("res://scripts/language_exam_types.gd")
const State = preload("res://scripts/language_exam_state.gd")
const Assess = preload("res://scripts/assessment_state.gd")
const Mod = preload("res://scripts/moderator_cert_state.gd")
const Rev = preload("res://scripts/reviewer_cert_state.gd")
const Bank = preload("res://scripts/language_exam_question_bank.gd")
const Resolver = preload("res://scripts/certificate_details_resolver.gd")
const Sheet = preload("res://scripts/mobile/certificate_details_sheet.gd")

var failures: Array = []


func _init() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	failures.append(message)


func _check(key: String, ok: bool, detail: Variant = null) -> void:
	if not ok:
		_fail("%s: %s" % [key, str(detail)])


func _run() -> void:
	var exam := State.new()
	exam.persist = false
	exam.initialize("gate_fresh", false)
	var mod := Mod.new()
	mod.bind_native_exam(exam)
	var rev := Rev.new()
	rev.bind_native_exam(exam)

	_check("fresh_reviewer_closed", not bool(rev.native_gate_for("vi").get("ok", true)), rev.native_gate_for("vi"))
	_check("fresh_moderator_closed", not bool(mod.native_gate_for("vi").get("ok", true)), mod.native_gate_for("vi"))
	var unbound := Rev.new()
	_check("reviewer_unbound_fail_closed", not bool(unbound.native_gate_for("vi").get("ok", true)), unbound.native_gate_for("vi"))

	AppLanguage.set_code("vi")
	_check("ui_language_not_proof_reviewer", not bool(rev.native_gate_for("vi").get("ok", true)))
	_check("ui_language_not_proof_moderator", not bool(mod.native_gate_for("vi").get("ok", true)))
	AppLanguage.set_code("en")

	exam.set_preview_status("vi", L.STATUS_ACTIVE)
	_check("preview_display_active", exam.status("vi") == L.STATUS_ACTIVE, exam.status("vi"))
	_check("preview_not_evidence", exam.native_evidence_status("vi") != L.STATUS_ACTIVE, exam.native_evidence_status("vi"))
	_check("preview_does_not_open_reviewer", not bool(rev.native_gate_for("vi").get("ok", true)))
	_check("preview_does_not_open_moderator", not bool(mod.native_gate_for("vi").get("ok", true)))
	var preview_row := Resolver.language_row(exam, "vi", 0)
	_check("preview_hides_code", str(preview_row.get("certificate_code", "")).is_empty(), preview_row)
	_check("preview_hides_score", float(preview_row.get("score_percent", 0.0)) <= 0.0, preview_row)
	exam.reset_progress()

	var seeded := AssessmentData.seed_profiles(exam.now())
	for row in seeded:
		_check("seed_profile_not_passed", not bool((row as Dictionary).get("exam_passed", true)), row)

	var started := exam.start_attempt("vi", 24680)
	_check("vi_start_ok", bool(started.get("ok", false)), started)
	var paper: Dictionary = started.get("paper", {})
	var stamp: int = exam.now()
	var submitted := exam.submit("vi", paper, Bank.all_correct_answers(paper), {
		"started_at": stamp - 1200,
		"submitted_at": stamp,
		"completion_duration_seconds": 1200,
		"tab_or_screen_blur_count": 0,
		"submitted_by_timeout": false,
	})
	_check("vi_pass_ok", bool(submitted.get("ok", false)) and exam.status("vi") == L.STATUS_ACTIVE, submitted)
	_check("vi_evidence_active", exam.native_evidence_status("vi") == L.STATUS_ACTIVE, exam.native_evidence_status("vi"))
	_check("vi_opens_reviewer", bool(rev.native_gate_for("vi").get("ok", false)), rev.native_gate_for("vi"))
	_check("vi_opens_moderator", bool(mod.native_gate_for("vi").get("ok", false)), mod.native_gate_for("vi"))
	var active_row := Resolver.language_row(exam, "vi", 0)
	_check("active_shows_code", not str(active_row.get("certificate_code", "")).is_empty(), active_row)
	_check("active_shows_score", float(active_row.get("score_percent", 0.0)) > 0.0, active_row)

	exam.set_current_user("gate_other")
	_check("switch_user_no_status_leak", exam.status("vi") == L.STATUS_NOT_STARTED, exam.status("vi"))
	_check("switch_user_no_evidence_leak", exam.native_evidence_status("vi") != L.STATUS_ACTIVE, exam.native_evidence_status("vi"))
	_check("switch_user_reviewer_closed", not bool(rev.native_gate_for("vi").get("ok", true)))
	_check("switch_user_moderator_closed", not bool(mod.native_gate_for("vi").get("ok", true)))
	_check("switch_user_active_empty", (exam.active_languages() as Array).is_empty(), exam.active_languages())

	for entry in L.LANGUAGES:
		var code := str((entry as Dictionary).get("code", ""))
		exam.set_preview_status(code, L.STATUS_ACTIVE)
		var row := Resolver.language_row(exam, code, 0)
		_check("preview_hidden_%s" % code, str(row.get("status", "")) != L.STATUS_ACTIVE and str(row.get("certificate_code", "")).is_empty() and float(row.get("score_percent", 0.0)) <= 0.0, row)

	# Legacy migration: no implied "vi" fallback, and demo flags or bare ACTIVE rows never become a certificate.
	var assess := Assess.new()
	var legacy_unnamed := {"exam_passed": true, "last": {"score": 91.0, "at": exam.now()}, "language_exams": {}}
	assess._bootstrap_languages(legacy_unnamed, true)
	_check("legacy_no_vi_fallback", (legacy_unnamed.get("language_exams", {}) as Dictionary).is_empty(), legacy_unnamed)
	var legacy_named := {"exam_passed": true, "last_language": "ja", "last": {"score": 91.0, "at": exam.now()}, "language_exams": {}}
	assess._bootstrap_languages(legacy_named, true)
	var legacy_ja: Dictionary = (legacy_named.get("language_exams", {}) as Dictionary).get("ja", {})
	_check("legacy_uses_named_language", str(legacy_ja.get("language", "")) == "ja", legacy_named)
	_check("legacy_evidence_kept", str(legacy_ja.get("status", "")) == L.STATUS_ACTIVE, legacy_ja)
	var legacy_fake := {"exam_passed": true, "language_exams": {"vi": {"status": "ACTIVE", "attempts": 0, "at": 0, "score": 0.0}}}
	assess._bootstrap_languages(legacy_fake, true)
	var fake_vi: Dictionary = (legacy_fake.get("language_exams", {}) as Dictionary).get("vi", {})
	_check("legacy_fake_active_downgraded", str(fake_vi.get("status", "")) == L.STATUS_NOT_STARTED, legacy_fake)

	var host := Control.new()
	host.custom_minimum_size = Vector2(360, 720)
	host.size = Vector2(360, 720)
	get_root().add_child(host)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(360, 720)
	col.size = Vector2(360, 720)
	host.add_child(col)
	for entry in L.LANGUAGES:
		var code := str((entry as Dictionary).get("code", ""))
		_grant(exam, code)
		var row := Resolver.language_row(exam, code, 0)
		col.add_child(Sheet._language_row(row, "vi"))
	for i in range(4):
		await process_frame
	for card in col.get_children():
		var control := card as Control
		if control == null:
			continue
		if control.size.x > 360.5 or control.get_combined_minimum_size().x > 360.5:
			_fail("overflow card size=%.1f min=%.1f" % [control.size.x, control.get_combined_minimum_size().x])
	host.queue_free()

	if failures.is_empty():
		print("NATIVE_GATE_SMOKE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr("NATIVE_GATE_FAIL " + str(failure))
		quit(1)


func _grant(exam, code: String) -> void:
	var stamp: int = exam.now()
	var attempt_id := "attempt-%s-smoke" % code
	var record: Dictionary = exam.record_for(code).duplicate(true)
	record["language"] = code
	record["status"] = L.STATUS_ACTIVE
	record["retry_available_at"] = 0
	record["attempts"] = [{
		"id": attempt_id,
		"language": code,
		"paper": {},
		"answers": {},
		"report": {"passed": true, "total_percent": 88.0},
		"submitted_at": stamp,
		"resolved_at": stamp,
		"review_outcome": L.OUTCOME_PASS,
		"certificate_code": exam.make_certificate_code(code, stamp, attempt_id),
	}]
	exam.records[code] = record