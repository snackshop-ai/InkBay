class_name MockRecruitmentData
extends RefCounted

const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const ENGINE = preload("res://scripts/review_settlement_engine.gd")

static func seed(_store: NetStore, author: String, author_hub: Dictionary) -> Dictionary:
	var applications: Array = author_hub.get("applications", [])
	var jobs_by_id := {}
	for job in author_hub.get("jobs", []):
		jobs_by_id[str(job.get("id", ""))] = job
	var completed_app := _find_demo_application(applications, "app_demo_01")
	var active_app := _find_demo_application(applications, "app_demo_02")
	var completed_job: Dictionary = jobs_by_id.get(str(completed_app.get("job_id", "")), {})
	var active_job: Dictionary = jobs_by_id.get(str(active_app.get("job_id", "")), {})
	var now := int(Time.get_unix_time_from_system())
	var completed_votes := [
		_vote("demo_native_01", 5, 5, "Đoạn dịch giữ được nhịp căng thẳng; cách dùng từ tự nhiên và nhất quán.", "Đạt"),
		_vote("demo_native_02", 4, 5, "Ý chính được chuyển tải chính xác, câu văn đọc trôi chảy.", "Đạt"),
		_vote("demo_native_03", 4, 4, "Giọng kể ổn định; có thể tinh chỉnh một vài lựa chọn từ ngữ.", "Đạt"),
		_vote("demo_native_04", 5, 4, "Bản dịch tự nhiên và không làm mất không khí của đoạn gốc.", "Đạt"),
		_vote("demo_native_05", 1, 2, "Không thấy ổn.", "Không đạt")
	]
	var completed_stakes := ["demo_native_01", "demo_native_02", "demo_native_03", "demo_native_04", "demo_native_05"]
	var report := ENGINE.settle(completed_votes, completed_stakes, TYPES.CANDIDATE_STAKE_INK)
	var completed_session := _make_session(completed_app, completed_job, completed_votes, completed_stakes, now - 4 * TYPES.SESSION_SECONDS, now - TYPES.SESSION_SECONDS, false)
	completed_session["status"] = TYPES.SESSION_WAITING_AUTHOR
	completed_session["report"] = report
	completed_session["settled_at"] = report.get("settled_at", now)
	var invitees := _reviewer_invitees("en", 34)
	var active_session := _make_session(active_app, active_job, [], [], now - 3600, now + TYPES.SESSION_SECONDS - 3600, false)
	active_session["review_assignments"] = invitees
	active_session["invite_cohort_size"] = invitees.size()
	return {
		"sessions": {
			str(completed_app.get("id", "app_demo_01")): completed_session,
			str(active_app.get("id", "app_demo_02")): active_session
		},
		"reviewer_balances": {},
		"treasury_leaf": 0.0,
		"seeded": true,
		"author": author,
		"seeded_at": now
	}

static func _find_demo_application(applications: Array, application_id: String) -> Dictionary:
	for application in applications:
		if str(application.get("id", "")) == application_id:
			return application.duplicate(true)
	return {}

static func _vote(reviewer_id: String, fidelity: int, naturalness: int, comment: String, decision: String) -> Dictionary:
	return {
		"reviewer_id": reviewer_id,
		"fidelity": fidelity,
		"naturalness": naturalness,
		"comment": comment,
		"decision": decision,
		"cooperated": true,
		"authenticated": true,
		"trust_score": 90,
		"careless_flags": 0,
		"submitted_at": int(Time.get_unix_time_from_system())
	}

static func _reviewer_invitees(language_code: String, count: int) -> Array:
	var pool: Array = [{"reviewer_id": "native_current", "status": "invited", "invited_at": int(Time.get_unix_time_from_system())}]
	for index in range(48):
		pool.append({"reviewer_id": "native_%s_%02d" % [language_code, index], "status": "invited", "invited_at": int(Time.get_unix_time_from_system())})
	pool.shuffle()
	var output: Array = []
	for invite in pool:
		if output.size() >= count:
			break
		output.append(invite)
	var has_current := false
	for invite in output:
		if str(invite.get("reviewer_id", "")) == "native_current":
			has_current = true
			break
	if not has_current and not output.is_empty():
		output[output.size() - 1] = {"reviewer_id": "native_current", "status": "invited", "invited_at": int(Time.get_unix_time_from_system())}
	return output

static func _make_session(application: Dictionary, job: Dictionary, votes: Array, staked_reviewer_ids: Array, started_at: int, expires_at: int, demo: bool) -> Dictionary:
	var target_code := str(application.get("target_language", application.get("lang", job.get("target_language", job.get("code", "en")))))
	var source_text := str(application.get("sample_source", job.get("sample_source", "")))
	var translated_text := str(application.get("sample_translation", application.get("sample_target", "")))
	return {
		"id": "recruit3_%s" % str(application.get("id", "demo")),
		"application_id": str(application.get("id", "")),
		"job_id": str(application.get("job_id", job.get("id", ""))),
		"target_language": target_code,
		"language_name": TYPES.language_name(target_code),
		"genre": str(job.get("genre", "Văn học")),
		"sample_source": source_text,
		"sample_translation": translated_text,
		"started_at": started_at,
		"expires_at": expires_at,
		"status": TYPES.SESSION_REVIEWING if expires_at > int(Time.get_unix_time_from_system()) else TYPES.SESSION_WAITING_AUTHOR,
		"base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
		"review_assignments": [],
		"staked_reviewer_ids": staked_reviewer_ids.duplicate(),
		"votes": votes.duplicate(true),
		"report": {},
		"demo": demo
	}
