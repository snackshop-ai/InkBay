extends SceneTree

# End-to-end REVIEWER: tài khoản mới chưa đạt NATIVE "vi" bị khóa cả MODERATOR và
# REVIEWER; dữ liệu preview không mở cổng; sau khi thi thật NATIVE vi đạt ACTIVE
# thì mới vào được bài REVIEWER. Bài thi không đổi ví, không phát INK.

const T = preload("res://scripts/reviewer_cert_types.gd")
const Ex = preload("res://scripts/reviewer_cert_engine.gd")
const L = preload("res://scripts/language_exam_types.gd")
const NativeBank = preload("res://scripts/language_exam_question_bank.gd")
const ReviewerState = preload("res://scripts/reviewer_cert_state.gd")

var failures: Array = []


func _init() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	failures.append(message)


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	for i in range(4):
		await process_frame
	var review_before: Dictionary = app.reviewer_cert.snapshot()
	var cert_before: Dictionary = app.evaluation_cert.snapshot()
	var reviewer_assessment = app.reviewer_cert.assessment_state
	var moderator_assessment = app.moderator_cert.assessment_state
	app.reviewer_cert.assessment_state = null
	app.moderator_cert.assessment_state = null
	app.language_exam.persist = false
	app.language_exam.initialize("reviewer_flow_smoke", false)

	var fresh_reviewer: Dictionary = app.reviewer_cert.native_gate_for("vi")
	if bool(fresh_reviewer.get("ok", false)):
		_fail("tài khoản mới chưa đạt NATIVE vi không được mở cổng REVIEWER")
	var fresh_moderator: Dictionary = app.moderator_cert.native_gate_for("vi")
	if bool(fresh_moderator.get("ok", false)):
		_fail("tài khoản mới chưa đạt NATIVE vi không được mở cổng MODERATOR")
	var unbound := ReviewerState.new()
	if bool(unbound.native_gate_for("vi").get("ok", true)):
		_fail("ReviewerCertState chưa bind kho phải fail-closed")

	app.language_exam.set_preview_status("vi", L.STATUS_ACTIVE)
	if str(app.language_exam.status("vi")) != L.STATUS_ACTIVE:
		_fail("preview QA phải đặt được trạng thái hiển thị ACTIVE")
	if str(app.language_exam.native_evidence_status("vi")) == L.STATUS_ACTIVE:
		_fail("preview QA không được coi là bằng chứng NATIVE thật")
	if bool(app.reviewer_cert.native_gate_for("vi").get("ok", false)):
		_fail("preview QA không được mở cổng REVIEWER")
	app.language_exam.reset_progress()

	var started: Dictionary = app.language_exam.start_attempt("vi", 987654)
	if not bool(started.get("ok", false)):
		_fail("không bắt đầu được bài thi NATIVE vi: " + str(started.get("error", "")))
		_finish(app, review_before, cert_before, reviewer_assessment, moderator_assessment)
		return
	var native_paper: Dictionary = started.get("paper", {})
	var stamp: int = app.language_exam.now()
	var native_submit: Dictionary = app.language_exam.submit("vi", native_paper, NativeBank.all_correct_answers(native_paper), {
		"started_at": stamp - 1200,
		"submitted_at": stamp,
		"completion_duration_seconds": 1200,
		"tab_or_screen_blur_count": 0,
		"submitted_by_timeout": false,
	})
	if not bool(native_submit.get("ok", false)) or str(app.language_exam.status("vi")) != L.STATUS_ACTIVE:
		_fail("bài thi NATIVE vi đúng hết phải ACTIVE")
	if str(app.language_exam.native_evidence_status("vi")) != L.STATUS_ACTIVE:
		_fail("bài thi NATIVE thật phải tạo bằng chứng ACTIVE")

	var gate: Dictionary = app.reviewer_cert.native_gate_for("vi")
	if not bool(gate.get("ok", false)):
		_fail("vi đã đạt NATIVE ACTIVE thật nhưng cổng REVIEWER vẫn khóa: " + str(gate.get("reason", "")))
	var mod_gate: Dictionary = app.moderator_cert.native_gate_for("vi")
	if not bool(mod_gate.get("ok", false)):
		_fail("vi đã đạt NATIVE ACTIVE thật nhưng cổng MODERATOR vẫn khóa: " + str(mod_gate.get("reason", "")))
	var de_gate: Dictionary = app.reviewer_cert.native_gate_for("de")
	if bool(de_gate.get("ok", false)):
		_fail("de chưa có NATIVE ACTIVE không được mở cổng")

	var balance_before := float(app.wallet_state.available_leaf)
	var wallet_rows_before: int = (app.wallet_state.ledger as Array).size()
	app.open_reviewer_cert("vi")
	for i in range(6):
		await process_frame
	var view := _find_view(app)
	if view == null:
		_fail("không dựng được màn REVIEWER")
		_finish(app, review_before, cert_before, reviewer_assessment, moderator_assessment)
		return
	if str(view.mode) != "list":
		_fail("Thi ngay phải mở trang Khảo sát trước, đang là " + str(view.mode))
	if not view._eligible_languages().has("vi"):
		_fail("vi đã đạt NATIVE ACTIVE thật phải hiện trong danh sách Khảo sát")
	if view._eligible_languages().has("de"):
		_fail("de chưa đạt NATIVE ACTIVE không được hiện trong danh sách Khảo sát")
	view._begin_with("vi")
	for i in range(6):
		await process_frame
	if str(view.mode) != "exam":
		_fail("bấm Thi ngay trong trang Khảo sát phải vào bài thi, đang là " + str(view.mode))
	var items: Array = view.paper.get("items", [])
	if items.size() != T.EXAM_QUESTION_COUNT:
		_fail("đề phải có 12 câu, đang có %d" % items.size())
	var counts: Dictionary = view.paper.get("counts", {})
	if int(counts.get(T.GROUP_A, 0)) != 3 or int(counts.get(T.GROUP_B, 0)) != 5 or int(counts.get(T.GROUP_C, 0)) != 4:
		_fail("cơ cấu đề sai: " + str(counts))
	if absf(Ex.total_points(items) - 100.0) > 0.1:
		_fail("tổng điểm đề không phải 100")

	view.answers = Ex.all_correct_answers(view.paper)
	view.started_at = Ex.now_unix() - 300
	view._submit_exam()
	for i in range(6):
		await process_frame
	if str(view.mode) != "result":
		_fail("nộp bài phải sang màn kết quả")
	if absf(float(view.result.get("score", 0.0)) - 100.0) > 0.1:
		_fail("điểm bài đúng hết phải là 100, đang %.1f" % float(view.result.get("score", 0.0)))
	if str(view.result.get("decision", "")) != T.DECISION_PASS:
		_fail("quyết định phải pass, đang " + str(view.result.get("decision", "")))
	var groups: Dictionary = view.result.get("groups", {})
	for group in T.GROUP_ORDER:
		if not groups.has(group):
			_fail("thiếu điểm nhóm " + str(group))
	if app.reviewer_cert.status_for("vi") != T.STATUS_ACTIVE:
		_fail("đỗ phải cập nhật chứng chỉ REVIEWER vi = ACTIVE")
	if absf(float(app.wallet_state.available_leaf) - balance_before) > 0.001:
		_fail("bài thi làm đổi số dư INK khả dụng")
	if (app.wallet_state.ledger as Array).size() != wallet_rows_before:
		_fail("bài thi ghi thêm dòng vào sổ INK của ví")

	app.open_reviewer_cert("de")
	for i in range(6):
		await process_frame
	var de_view := _find_view(app)
	if de_view == null:
		_fail("không dựng được màn REVIEWER cho de")
	else:
		if str(de_view.mode) == "exam":
			_fail("de chưa có NATIVE ACTIVE nhưng vẫn vào được bài thi")
		if de_view._eligible_languages().has("de"):
			_fail("de chưa có NATIVE ACTIVE nhưng vẫn hiện trong danh sách")
		de_view._begin_with("de")
		for i in range(4):
			await process_frame
		if str(de_view.mode) == "exam":
			_fail("de chưa có NATIVE ACTIVE nhưng bấm Thi ngay vẫn vào bài thi")
	_finish(app, review_before, cert_before, reviewer_assessment, moderator_assessment)


func _find_view(node: Node) -> MReviewerCertView:
	if node is MReviewerCertView:
		return node as MReviewerCertView
	for child in node.get_children():
		var found := _find_view(child)
		if found != null:
			return found
	return null


func _finish(app: Node, review_before: Dictionary, cert_before: Dictionary, reviewer_assessment, moderator_assessment) -> void:
	app.reviewer_cert.restore_snapshot(review_before)
	app.evaluation_cert.restore_snapshot(cert_before)
	app.reviewer_cert.assessment_state = reviewer_assessment
	app.moderator_cert.assessment_state = moderator_assessment
	if failures.is_empty():
		print("REVIEWER_FLOW_OK")
		quit(0)
	else:
		for failure in failures:
			printerr("REVIEWER_FLOW_FAIL " + str(failure))
		quit(1)