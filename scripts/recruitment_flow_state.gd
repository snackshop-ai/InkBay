class_name RecruitmentFlowState
extends RefCounted

const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const MOCK = preload("res://scripts/mock_recruitment_data.gd")
const ENGINE = preload("res://scripts/review_settlement_engine.gd")
const AUTHOR_STATE = preload("res://scripts/author_translation_state.gd")
const AUTHOR_DATA = preload("res://scripts/author_translation_data.gd")

static func ensure(store: NetStore, author: String = "") -> Dictionary:
	var active_author := author if not author.is_empty() else str(store.creator_author)
	var author_hub := AUTHOR_STATE.ensure(store, active_author)
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	if not bool(state.get("seeded", false)):
		state = MOCK.seed(store, active_author, author_hub)
		store.translator["recruitment_flow"] = state
		store._save()
	else:
		var sessions: Dictionary = state.get("sessions", {})
		var migrated := false
		for application_id in ["app_demo_01", "app_demo_02"]:
			if not sessions.has(application_id):
				continue
			var session: Dictionary = sessions[application_id]
			if application_id == "app_demo_02" and str(session.get("status", "")) == TYPES.SESSION_REVIEWING:
				var assignments: Array = session.get("review_assignments", [])
				var assigned_current := false
				for assignment in assignments:
					if str(assignment.get("reviewer_id", "")) == "native_current":
						assigned_current = true
						break
				if not assigned_current and not assignments.is_empty():
					assignments[assignments.size() - 1] = {"reviewer_id": "native_current", "status": "invited", "invited_at": int(Time.get_unix_time_from_system())}
					session["review_assignments"] = assignments
					migrated = true
			var sample_source := AUTHOR_DATA.demo_source_for(application_id)
			var sample_translation := AUTHOR_DATA.demo_translation_for(application_id)
			if not sample_source.is_empty() and str(session.get("sample_source", "")) != sample_source:
				session["sample_source"] = sample_source
				migrated = true
			if not sample_translation.is_empty() and str(session.get("sample_translation", "")) != sample_translation:
				session["sample_translation"] = sample_translation
				migrated = true
		if not sessions.has("app_demo_05"):
			var overview_candidate := _seed_overview_candidate(author_hub)
			if not overview_candidate.is_empty():
				sessions["app_demo_05"] = overview_candidate
				migrated = true
		for outcome in [["app_demo_03", TYPES.SESSION_ACCEPTED], ["app_demo_04", TYPES.SESSION_REJECTED]]:
			var demo_id := str(outcome[0])
			if sessions.has(demo_id):
				continue
			var decided_demo := _seed_decided_session(author_hub, demo_id, str(outcome[1]))
			if not decided_demo.is_empty():
				sessions[demo_id] = decided_demo
				migrated = true
		if migrated:
			state["sessions"] = sessions
			_save(store, state)
	return state

static func _seed_overview_candidate(author_hub: Dictionary) -> Dictionary:
	var application: Dictionary = {}
	for item in author_hub.get("applications", []):
		if str(item.get("id", "")) == "app_demo_05":
			application = item
			break
	if application.is_empty():
		return {}
	var job: Dictionary = {}
	for item in author_hub.get("jobs", []):
		if str(item.get("id", "")) == str(application.get("job_id", "")):
			job = item
			break
	var reviewer_ids := ["overview_native_01", "overview_native_02", "overview_native_03", "overview_native_04", "overview_native_05"]
	var vote_specs := [[5, 5, "Bản dịch giữ được sắc thái tự nhiên và nhịp câu mạch lạc.", "Đạt"], [4, 5, "Ý chính rõ ràng, cách dùng từ phù hợp văn phong bản địa.", "Đạt"], [4, 4, "Thuật ngữ nhất quán; có thể tinh chỉnh nhẹ phần xưng hô.", "Đạt"], [5, 4, "Câu văn trôi chảy và vẫn giữ được không khí của đoạn gốc.", "Đạt"], [1, 2, "Không ổn.", "Không đạt"]]
	var votes: Array = []
	for index in reviewer_ids.size():
		var spec: Array = vote_specs[index]
		votes.append({
			"reviewer_id": reviewer_ids[index], "fidelity": float(spec[0]), "naturalness": float(spec[1]),
			"decision": str(spec[3]), "comment": str(spec[2]), "cooperated": true,
			"authenticated": true, "trust_score": 90, "careless_flags": 0,
			"submitted_at": int(Time.get_unix_time_from_system()) - 5 * TYPES.SESSION_SECONDS
		})
	var report: Dictionary = ENGINE.settle(votes, reviewer_ids, TYPES.CANDIDATE_STAKE_INK)
	var now := int(Time.get_unix_time_from_system())
	var target_code := str(application.get("target_language", "ko"))
	return {
		"id": "recruit3_app_demo_05", "application_id": "app_demo_05",
		"job_id": str(job.get("id", "")), "target_language": target_code,
		"language_name": TYPES.language_name(target_code), "genre": str(job.get("genre", "Văn học")),
		"sample_source": AUTHOR_DATA.demo_source_for("app_demo_05"),
		"sample_translation": AUTHOR_DATA.demo_translation_for("app_demo_05"),
		"started_at": now - 4 * TYPES.SESSION_SECONDS, "expires_at": now - TYPES.SESSION_SECONDS,
		"status": TYPES.SESSION_WAITING_AUTHOR, "base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
		"review_assignments": [], "invite_cohort_size": 34,
		"staked_reviewer_ids": reviewer_ids, "votes": votes, "report": report,
		"settled_at": int(report.get("settled_at", now)), "demo": true
	}


static func _seed_decided_session(author_hub: Dictionary, application_id: String, status: String) -> Dictionary:
	var application: Dictionary = {}
	for item in author_hub.get("applications", []):
		if str(item.get("id", "")) == application_id:
			application = item
			break
	if application.is_empty():
		return {}
	var job: Dictionary = {}
	for item in author_hub.get("jobs", []):
		if str(item.get("id", "")) == str(application.get("job_id", "")):
			job = item
			break
	var now := int(Time.get_unix_time_from_system())
	var reviewer_ids := ["decision_native_01", "decision_native_02", "decision_native_03", "decision_native_04", "decision_native_05"]
	var votes: Array = []
	var scores := [[5, 5], [4, 5], [4, 4], [5, 4]] if status == TYPES.SESSION_ACCEPTED else [[2, 2], [2, 3], [1, 2]]
	for index in range(scores.size()):
		votes.append({
			"reviewer_id": reviewer_ids[index], "fidelity": scores[index][0], "naturalness": scores[index][1],
			"comment": "Bản dịch có thể đối chiếu và nhận xét cụ thể từ người bản địa.",
			"decision": "Đạt" if status == TYPES.SESSION_ACCEPTED else "Không đạt",
			"cooperated": true, "authenticated": true, "trust_score": 90, "careless_flags": 0
		})
	var report := ENGINE.settle(votes, reviewer_ids, TYPES.CANDIDATE_STAKE_INK)
	var age_days := 5 if application_id == "app_demo_03" else 20
	var started := now - age_days * 86400
	return {
		"id": "recruit3_%s" % application_id, "application_id": application_id,
		"job_id": str(application.get("job_id", "")),
		"target_language": str(application.get("target_language", "en")),
		"language_name": TYPES.language_name(str(application.get("target_language", "en"))),
		"genre": str(job.get("genre", "Văn học")),
		"sample_source": str(application.get("sample_source", "")),
		"sample_translation": str(application.get("sample_translation", "")),
		"started_at": started, "expires_at": started + TYPES.SESSION_SECONDS,
		"status": status, "base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
		"review_assignments": [], "invite_cohort_size": reviewer_ids.size(),
		"staked_reviewer_ids": reviewer_ids, "votes": votes, "report": report,
		"settled_at": started + TYPES.SESSION_SECONDS, "demo": true
	}

static func _save(store: NetStore, state: Dictionary) -> void:
	store.translator["recruitment_flow"] = state
	store._save()

static func start_session(store: NetStore, wallet: WalletState, application_id: String) -> Dictionary:
	var state := ensure(store)
	var sessions: Dictionary = state.get("sessions", {})
	if sessions.has(application_id):
		return {"ok": true, "session": sessions[application_id], "message": "Phiên đánh giá 3 ngày đã được tạo."}
	var application := _hiring_application(store, application_id)
	if application.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng tuyển."}
	if not wallet.translator_application_stakes.has(application_id):
		return {"ok": false, "message": "Cọc 100 INK chưa được ghi nhận."}
	var post := _hiring_post(store, str(application.get("post_id", "")))
	if post.is_empty():
		return {"ok": false, "message": "Tin tuyển dụng không còn tồn tại."}
	var now := int(Time.get_unix_time_from_system())
	var session_id := "review3_%d_%04X" % [now, randi() % 65536]
	var language_code := str(post.get("code", application.get("lang", "en")))
	var profile: Dictionary = application.get("application_profile", {})
	var invite_count := randi_range(TYPES.INVITE_MIN, TYPES.INVITE_MAX)
	var session := {
		"id": session_id,
		"application_id": application_id,
		"job_id": str(post.get("id", "")),
		"target_language": language_code,
		"language_name": TYPES.language_name(language_code),
		"genre": str(post.get("genre", "Văn học")),
		"sample_source": str(post.get("sample_source", "")),
		"sample_translation": str(profile.get("sample_translation", application.get("sample_translation", ""))),
		"started_at": now,
		"expires_at": now + TYPES.SESSION_SECONDS,
		"status": TYPES.SESSION_REVIEWING,
		"base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
		"review_assignments": _reviewer_invitees(language_code, invite_count),
		"invite_cohort_size": invite_count,
		"staked_reviewer_ids": [],
		"votes": [],
		"report": {},
		"demo": false
	}
	if not wallet.commit_translator_application_to_review_pool(application_id, session_id):
		return {"ok": false, "message": "Không thể chuyển cọc ứng tuyển vào bể đánh giá."}
	sessions[application_id] = session
	state["sessions"] = sessions
	application["status"] = TYPES.SESSION_REVIEWING
	application["review_session_id"] = session_id
	application["review_started_at"] = now
	application["review_expires_at"] = now + TYPES.SESSION_SECONDS
	store.translator["hiring_applications"] = store.translator.get("hiring_applications", [])
	_save(store, state)
	return {"ok": true, "session": session, "message": "Đã mở phiên kiểm duyệt mù trong 72 giờ."}

static func _reviewer_invitees(language_code: String, invite_count: int) -> Array:
	var reviewer_ids: Array[String] = ["native_current"]
	for index in range(64):
		reviewer_ids.append("native_%s_%02d" % [language_code, index])
	reviewer_ids.shuffle()
	var chosen: Array = reviewer_ids.slice(0, mini(invite_count, reviewer_ids.size()))
	if "native_current" not in chosen:
		chosen[chosen.size() - 1] = "native_current"
	var now := int(Time.get_unix_time_from_system())
	var assignments: Array = []
	for reviewer_id in chosen:
		assignments.append({"reviewer_id": str(reviewer_id), "status": "invited", "invited_at": now})
	return assignments

static func reviewer_tasks(store: NetStore, language_code: String) -> Array:
	var status := store.translator_reviewer_status(language_code)
	if not bool(status.get("eligible", false)):
		return []
	var reviewer_id := str(status.get("id", "native_current"))
	var state := ensure(store)
	var tasks: Array = []
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) != TYPES.SESSION_REVIEWING or str(session.get("target_language", "")) != language_code:
			continue
		var assignment := _assignment(session, reviewer_id)
		if assignment.is_empty() or str(assignment.get("status", "")) not in ["invited", "accepted"]:
			continue
		tasks.append({
			"session_id": str(session.get("id", "")),
			"language_code": language_code,
			"language_name": TYPES.language_name(language_code),
			"genre": str(session.get("genre", "Văn học")),
			"sample_source": str(session.get("sample_source", "")),
			"sample_translation": str(session.get("sample_translation", "")),
			"expires_at": int(session.get("expires_at", 0)),
			"assignment_status": str(assignment.get("status", "invited")),
			"stake_leaf": TYPES.REVIEWER_STAKE_INK,
			"pool_leaf": float(session.get("base_pool_leaf", TYPES.CANDIDATE_STAKE_INK)) + float(session.get("staked_reviewer_ids", []).size())
		})
	tasks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("expires_at", 0)) < int(b.get("expires_at", 0)))
	return tasks

static func task_by_session(store: NetStore, session_id: String) -> Dictionary:
	var state := ensure(store)
	for session in state.get("sessions", {}).values():
		if str(session.get("id", "")) == session_id and str(session.get("status", "")) == TYPES.SESSION_REVIEWING:
			return session.duplicate(true)
	return {}

static func accept_review(store: NetStore, wallet: WalletState, session_id: String) -> Dictionary:
	var state := ensure(store)
	var session := _session_by_id(state, session_id)
	if session.is_empty() or str(session.get("status", "")) != TYPES.SESSION_REVIEWING:
		return {"ok": false, "message": "Phiên đánh giá đã đóng."}
	var language_code := str(session.get("target_language", ""))
	if not store.translator_can_review_lang(language_code):
		return {"ok": false, "message": "Bạn cần xác thực ngôn ngữ bản địa trước khi nhận nhiệm vụ."}
	if int(Time.get_unix_time_from_system()) >= int(session.get("expires_at", 0)):
		return {"ok": false, "message": "Phiên đánh giá đã hết hạn."}
	var reviewer_id := str(store.translator_reviewer_status(language_code).get("id", "native_current"))
	var assignment := _assignment(session, reviewer_id)
	if assignment.is_empty() or str(assignment.get("status", "")) != "invited":
		return {"ok": false, "message": "Lời mời không còn hiệu lực hoặc suất đã được nhận."}
	var stake_result: Dictionary = wallet.stake_recruitment_review(session_id, reviewer_id)
	if not bool(stake_result.get("ok", false)):
		return stake_result
	assignment["status"] = "accepted"
	assignment["accepted_at"] = int(Time.get_unix_time_from_system())
	var staked: Array = session.get("staked_reviewer_ids", [])
	if reviewer_id not in staked:
		staked.append(reviewer_id)
	session["staked_reviewer_ids"] = staked
	_save(store, state)
	return {"ok": true, "message": "Đã nhận nhiệm vụ và khóa cọc 1 INK trong phiên 72 giờ."}

static func submit_review(store: NetStore, session_id: String, scores: Dictionary, decision: String, comment: String) -> Dictionary:
	var state := ensure(store)
	var session := _session_by_id(state, session_id)
	if session.is_empty() or str(session.get("status", "")) != TYPES.SESSION_REVIEWING:
		return {"ok": false, "message": "Phiên đánh giá đã đóng."}
	if int(Time.get_unix_time_from_system()) >= int(session.get("expires_at", 0)):
		return {"ok": false, "message": "Đã hết thời hạn 72 giờ; cọc sẽ được quyết toán khi chốt phiên."}
	var code := str(session.get("target_language", ""))
	if not store.translator_can_review_lang(code):
		return {"ok": false, "message": "Tư cách người đánh giá bản ngữ không còn hợp lệ."}
	var reviewer_id := str(store.translator_reviewer_status(code).get("id", "native_current"))
	var assignment := _assignment(session, reviewer_id)
	if assignment.is_empty() or str(assignment.get("status", "")) != "accepted":
		return {"ok": false, "message": "Cần nhận lời mời và cọc 1 INK trước khi gửi điểm."}
	for vote in session.get("votes", []):
		if str(vote.get("reviewer_id", "")) == reviewer_id:
			return {"ok": false, "message": "Bạn đã gửi đánh giá cho phiên này."}
	var fidelity := float(scores.get("fidelity", 0.0))
	var naturalness := float(scores.get("naturalness", 0.0))
	if fidelity < 1.0 or fidelity > 5.0 or naturalness < 1.0 or naturalness > 5.0:
		return {"ok": false, "message": "Mỗi tiêu chí cần được chấm từ 1 đến 5."}
	if decision not in TYPES.REVIEW_DECISIONS:
		return {"ok": false, "message": "Chọn kết luận Đạt, Cần sửa hoặc Không đạt."}
	if comment.strip_edges().length() < TYPES.MIN_COMMENT_LENGTH:
		return {"ok": false, "message": "Nhận xét cần ít nhất %d ký tự." % TYPES.MIN_COMMENT_LENGTH}
	var votes: Array = session.get("votes", [])
	var reviewer_status: Dictionary = store.translator_reviewer_status(code)
	votes.append({
		"reviewer_id": reviewer_id,
		"fidelity": fidelity,
		"naturalness": naturalness,
		"decision": decision,
		"comment": comment.strip_edges(),
		"cooperated": true,
		"authenticated": bool(reviewer_status.get("eligible", false)),
		"trust_score": int(reviewer_status.get("trust_score", 0)),
		"careless_flags": int(reviewer_status.get("careless_flags", 0)),
		"submitted_at": int(Time.get_unix_time_from_system())
	})
	session["votes"] = votes
	assignment["status"] = "submitted"
	assignment["submitted_at"] = int(Time.get_unix_time_from_system())
	_save(store, state)
	return {"ok": true, "message": "Đánh giá đã được gửi độc lập; điểm người khác vẫn được ẩn đến khi chốt phiên."}

static func simulate_end(store: NetStore, wallet: WalletState, session_id: String) -> Dictionary:
	var state := ensure(store)
	var session := _session_by_id(state, session_id)
	if session.is_empty() or str(session.get("status", "")) != TYPES.SESSION_REVIEWING:
		return {"ok": false, "message": "Phiên đã được chốt hoặc không còn tồn tại."}
	session["expires_at"] = int(Time.get_unix_time_from_system())
	return _settle_session(store, wallet, state, session)

static func process_due_sessions(store: NetStore, wallet: WalletState) -> Array:
	var state := ensure(store)
	var closed: Array = []
	var now := int(Time.get_unix_time_from_system())
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) != TYPES.SESSION_REVIEWING or now < int(session.get("expires_at", 0)):
			continue
		var result := _settle_session(store, wallet, state, session)
		if bool(result.get("ok", false)):
			closed.append(str(session.get("id", "")))
	return closed

static func _settle_session(store: NetStore, wallet: WalletState, state: Dictionary, session: Dictionary) -> Dictionary:
	if str(session.get("status", "")) != TYPES.SESSION_REVIEWING:
		return {"ok": false, "message": "Phiên này đã được quyết toán trước đó."}
	var staked_ids: Array = session.get("staked_reviewer_ids", [])
	var report: Dictionary = ENGINE.settle(session.get("votes", []), staked_ids, float(session.get("base_pool_leaf", TYPES.CANDIDATE_STAKE_INK)))
	var current_reviewer_id := str(store.translator_reviewer_status(str(session.get("target_language", ""))).get("id", "native_current"))
	var outcomes: Dictionary = report.get("outcomes", {})
	var reviewer_balances: Dictionary = state.get("reviewer_balances", {})
	for reviewer_id_value in staked_ids:
		var reviewer_id := str(reviewer_id_value)
		var outcome: Dictionary = outcomes.get(reviewer_id, {})
		var reward := float(report.get("share_each_leaf", 0.0)) if bool(outcome.get("valid", false)) else 0.0
		if reviewer_id == current_reviewer_id:
			wallet.settle_recruitment_review(str(session.get("id", "")), reviewer_id, bool(outcome.get("valid", false)), reward, str(outcome.get("reason", "")))
		elif reward > 0.0:
			reviewer_balances[reviewer_id] = float(reviewer_balances.get(reviewer_id, 0.0)) + reward
		if reviewer_id != current_reviewer_id and not bool(outcome.get("valid", false)):
			var forfeits: Dictionary = state.get("reviewer_forfeits", {})
			forfeits[reviewer_id] = int(forfeits.get(reviewer_id, 0)) + 1
			state["reviewer_forfeits"] = forfeits
	state["reviewer_balances"] = reviewer_balances
	if not bool(session.get("demo", false)):
		wallet.settle_recruitment_pool_base(str(session.get("id", "")), float(report.get("unallocated_leaf", 0.0)))
	var sessions: Dictionary = state.get("sessions", {})
	session["status"] = TYPES.SESSION_WAITING_AUTHOR
	session["report"] = report
	session["settled_at"] = int(report.get("settled_at", Time.get_unix_time_from_system()))
	sessions[str(session.get("application_id", ""))] = session
	state["sessions"] = sessions
	state["treasury_leaf"] = float(state.get("treasury_leaf", 0.0)) + float(report.get("unallocated_leaf", 0.0)) + float(report.get("reserve_leaf", 0.0))
	var application_id := str(session.get("application_id", ""))
	var application := _hiring_application(store, application_id)
	if not application.is_empty():
		application["status"] = TYPES.SESSION_WAITING_AUTHOR
		application["review_report"] = report.duplicate(true)
		application["stake_locked"] = false
	_save(store, state)
	return {"ok": true, "message": "Phiên 72 giờ đã chốt và quỹ được đối soát.", "report": report}

static func set_demo_verification(store: NetStore, language_code: String, enabled: bool) -> Dictionary:
	var reviewer: Dictionary = store.translator.get("reviewer", {})
	var demo_languages: Array = reviewer.get("demo_verified_languages", [])
	var native_languages: Array = reviewer.get("native_languages", [])
	var verified_languages: Array = reviewer.get("verified_languages", [])
	if enabled:
		if language_code not in native_languages:
			native_languages.append(language_code)
		if language_code not in verified_languages:
			verified_languages.append(language_code)
		if language_code not in demo_languages:
			demo_languages.append(language_code)
		reviewer["trust_score"] = maxi(int(reviewer.get("trust_score", 0)), 70)
		reviewer["careless_flags"] = 0
		reviewer["is_active"] = true
	else:
		if language_code not in demo_languages:
			return {"ok": false, "message": "Không gỡ xác thực đã được cấp từ bài kiểm tra thật."}
		demo_languages.erase(language_code)
		native_languages.erase(language_code)
		verified_languages.erase(language_code)
	reviewer["demo_verified_languages"] = demo_languages
	reviewer["native_languages"] = native_languages
	reviewer["verified_languages"] = verified_languages
	store.translator["reviewer"] = reviewer
	store._save()
	return {"ok": true, "message": "Đã bật xác thực mô phỏng." if enabled else "Đã tắt xác thực mô phỏng."}

static func author_candidates(store: NetStore, author: String) -> Array:
	var hub := AUTHOR_STATE.ensure(store, author)
	var state := ensure(store, author)
	var sessions: Dictionary = state.get("sessions", {})
	var jobs_by_id := {}
	for job in hub.get("jobs", []):
		jobs_by_id[str(job.get("id", ""))] = job
	var output: Array = []
	for application in hub.get("applications", []):
		var application_id := str(application.get("id", ""))
		if not sessions.has(application_id):
			continue
		var job: Dictionary = jobs_by_id.get(str(application.get("job_id", "")), {})
		output.append(_author_candidate(application, job, sessions[application_id], "author_demo"))
	for application in store.translator_hiring_applications():
		if str(application.get("author", "")) != author:
			continue
		var application_id := str(application.get("id", ""))
		if not sessions.has(application_id):
			continue
		var job := _hiring_post(store, str(application.get("post_id", "")))
		output.append(_author_candidate(application, job, sessions[application_id], "store"))
	output.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("sort_time", 0)) > int(b.get("sort_time", 0))
	)
	return output

static func _author_candidate(application: Dictionary, job: Dictionary, session: Dictionary, source: String) -> Dictionary:
	var profile: Dictionary = application.get("application_profile", {})
	var report: Dictionary = session.get("report", {}).duplicate(true)
	report.erase("outcomes")
	var target_code := str(application.get("target_language", application.get("lang", job.get("target_language", job.get("code", "en")))))
	var translator_pct := float(application.get("proposed_translator_pct", profile.get("translator_percent", job.get("translator_pct", job.get("share", 60)))))
	var author_pct := float(application.get("proposed_author_pct", 90.0 - translator_pct))
	if application.has("agreed_translator_pct"):
		translator_pct = float(application.get("agreed_translator_pct", translator_pct))
		author_pct = float(application.get("agreed_author_pct", author_pct))
	var status := str(session.get("status", TYPES.SESSION_REVIEWING))
	if status not in [TYPES.SESSION_REVIEWING, TYPES.SESSION_WAITING_AUTHOR, TYPES.SESSION_ACCEPTED, TYPES.SESSION_REJECTED]:
		status = TYPES.SESSION_REVIEWING
	return {
		"id": str(application.get("id", "")),
		"source": source,
		"session_id": str(session.get("id", "")),
		"job_id": str(application.get("job_id", application.get("post_id", job.get("id", "")))),
		"story_id": str(application.get("story_id", job.get("story_id", ""))),
		"story_title": str(application.get("story_title", job.get("story_title", ""))),
		"author": str(application.get("author", job.get("author", ""))),
		"pen_name": str(application.get("pen_name", profile.get("pen_name", "Ứng viên"))),
		"source_language": str(application.get("source_language", job.get("source_language", "vi"))),
		"target_language": target_code,
		"sample_source": str(session.get("sample_source", application.get("sample_source", job.get("sample_source", "")))),
		"sample_translation": str(session.get("sample_translation", application.get("sample_translation", profile.get("sample_translation", "")))),
		"glossary_notes": str(application.get("glossary_notes", profile.get("glossary_notes", ""))),
		"word_count": int(application.get("word_count", _count_words(str(profile.get("sample_translation", application.get("sample_translation", "")))))),
		"status": status,
		"review_expires_at": int(session.get("expires_at", 0)),
		"author_pct": author_pct,
		"translator_pct": translator_pct,
		"platform_pct": TYPES.PLATFORM_PERCENT,
		"report": report.duplicate(true),
		"decision_note": str(application.get("decision_note", "")),
		"sort_time": int(session.get("started_at", application.get("submitted_at", 0)))
	}

static func author_decision(store: NetStore, author: String, application_id: String, accept: bool, note: String) -> Dictionary:
	var candidates := author_candidates(store, author)
	var candidate: Dictionary = {}
	for item in candidates:
		if str(item.get("id", "")) == application_id:
			candidate = item
			break
	if candidate.is_empty() or str(candidate.get("status", "")) != TYPES.SESSION_WAITING_AUTHOR:
		return {"ok": false, "message": "Chỉ có thể quyết định hồ sơ đã chốt phiên đánh giá."}
	if not accept and note.strip_edges().length() < 8:
		return {"ok": false, "message": "Nhập lý do từ chối tối thiểu 8 ký tự."}
	var action := "approve" if accept else "reject"
	var decision := AUTHOR_STATE.review_application(store, author, ("store_" if str(candidate.get("source", "")) == "store" else "") + application_id, action, {
		"note": note,
		"natural_score": int(round(float(candidate.get("report", {}).get("naturalness_median", 0.0)))),
		"voice_score": int(round(float(candidate.get("report", {}).get("fidelity_median", 0.0)))),
		"author_pct": float(candidate.get("author_pct", 30.0)),
		"translator_pct": float(candidate.get("translator_pct", 60.0)),
		"platform_pct": TYPES.PLATFORM_PERCENT
	})
	if not bool(decision.get("ok", false)):
		return decision
	var session := _session_by_application(ensure(store, author), application_id)
	if not session.is_empty():
		session["status"] = TYPES.SESSION_ACCEPTED if accept else TYPES.SESSION_REJECTED
		session["decision_note"] = note.strip_edges()
		session["decided_at"] = int(Time.get_unix_time_from_system())
	if str(candidate.get("source", "")) == "store":
		var application := _hiring_application(store, application_id)
		if not application.is_empty():
			application["status"] = TYPES.SESSION_ACCEPTED if accept else TYPES.SESSION_REJECTED
			application["stake_locked"] = false
			application["decision_note"] = note.strip_edges()
			application["revenue_split"] = {
				"author_pct": float(candidate.get("author_pct", 30.0)),
				"translator_pct": float(candidate.get("translator_pct", 60.0)),
				"platform_pct": TYPES.PLATFORM_PERCENT
			}
		if accept:
			var translations: Array = store.translator.get("author_translations", [])
			translations.push_front({
				"story_id": str(candidate.get("story_id", "")), "story_title": str(candidate.get("story_title", "")),
				"code": str(candidate.get("target_language", "")), "name": TYPES.language_name(str(candidate.get("target_language", ""))),
				"translator": str(candidate.get("pen_name", "")), "status": "Đã chấp nhận · chờ bản dịch đầu tiên",
				"merged": false, "application_id": application_id,
				"revenue_split": {"author_pct": candidate.get("author_pct", 30.0), "translator_pct": candidate.get("translator_pct", 60.0), "platform_pct": TYPES.PLATFORM_PERCENT}
			})
			store.translator["author_translations"] = translations
		store._save()
	if accept:
		_grant_translator_project(store, candidate)
	var state := ensure(store, author)
	_save(store, state)
	return {"ok": true, "message": "Đã chấp nhận dịch giả và khóa tỷ lệ chia doanh thu." if accept else "Đã từ chối hồ sơ."}

static func _grant_translator_project(store: NetStore, candidate: Dictionary) -> void:
	var application_id := str(candidate.get("id", ""))
	var projects: Array = store.translator.get("projects", [])
	for project in projects:
		if str(project.get("application_id", "")) == application_id:
			return
	var story_id := str(candidate.get("story_id", ""))
	var story: Dictionary = store.story_by_id(story_id)
	var now := int(Time.get_unix_time_from_system())
	projects.push_front({
		"id": "recruit_project_%s" % application_id,
		"application_id": application_id,
		"story_id": story_id,
		"story": str(candidate.get("story_title", story.get("title", "Tác phẩm"))),
		"author": str(candidate.get("author", story.get("author", "Tác giả"))),
		"code": str(candidate.get("target_language", "en")),
		"name": TYPES.language_name(str(candidate.get("target_language", "en"))),
		"role": "Dịch giả",
		"chapters_done": 0,
		"chapters_total": maxi(1, store.chapters_of(story_id).size()),
		"readers": 0,
		"revenue": 0,
		"status": "Đang dịch",
		"weekly_target": 2,
		"lock_until": now + 14 * 86400,
		"last_update_at": 0,
		"pause_until": 0,
		"team": [],
		"draft": "",
		"revenue_split": {
			"author_pct": float(candidate.get("author_pct", 30.0)),
			"translator_pct": float(candidate.get("translator_pct", 60.0)),
			"platform_pct": TYPES.PLATFORM_PERCENT
		}
	})
	store.translator["projects"] = projects
	store._save()

static func _session_by_id(state: Dictionary, session_id: String) -> Dictionary:
	for session in state.get("sessions", {}).values():
		if str(session.get("id", "")) == session_id:
			return session
	return {}

static func _session_by_application(state: Dictionary, application_id: String) -> Dictionary:
	var sessions: Dictionary = state.get("sessions", {})
	return sessions.get(application_id, {})

static func _assignment(session: Dictionary, reviewer_id: String) -> Dictionary:
	for assignment in session.get("review_assignments", []):
		if str(assignment.get("reviewer_id", "")) == reviewer_id:
			return assignment
	return {}

static func _hiring_application(store: NetStore, application_id: String) -> Dictionary:
	for application in store.translator_hiring_applications():
		if str(application.get("id", "")) == application_id:
			return application
	return {}

static func _hiring_post(store: NetStore, post_id: String) -> Dictionary:
	for post in store.translator_hiring_posts():
		if str(post.get("id", "")) == post_id:
			return post
	return {}

static func _count_words(text: String) -> int:
	var normalized := text.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	var count := 0
	for part in normalized.strip_edges().split(" ", false):
		if not part.strip_edges().is_empty():
			count += 1
	return count
