class_name RecruitmentFlowState
extends RefCounted

const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const MOCK = preload("res://scripts/mock_recruitment_data.gd")
const ENGINE = preload("res://scripts/review_settlement_engine.gd")
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const AUTHOR_STATE = preload("res://scripts/author_translation_state.gd")
const AUTHOR_TYPES = preload("res://scripts/author_translation_types.gd")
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
		for session in sessions.values():
			if str(session.get("status", "")) in [TYPES.SESSION_ACCEPTED, TYPES.SESSION_REJECTED, TYPES.SESSION_EXPIRED]:
				continue
			if is_equal_approx(float(session.get("base_pool_leaf", TYPES.CANDIDATE_STAKE_INK)), TYPES.CANDIDATE_STAKE_INK):
				continue
			session["base_pool_leaf"] = TYPES.CANDIDATE_STAKE_INK
			migrated = true
		for session in sessions.values():
			var report: Dictionary = session.get("report", {})
			if report.is_empty() or report.has("voice_median") or report.has("no_machine_median"):
				continue
			if session.get("votes", []).is_empty():
				continue
			session["report"] = ENGINE.settle(session.get("votes", []), session.get("staked_reviewer_ids", []), float(session.get("base_pool_leaf", TYPES.CANDIDATE_STAKE_INK)))
			migrated = true
		if _seed_marketplace_demo(store, state, sessions):
			migrated = true
		if _seed_portal_quality_demo(store, state):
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
		"waitlisted_at": now, "waitlist_until": now + TYPES.WAITLIST_SECONDS,
		"waitlist_deposit_ink": TYPES.CANDIDATE_STAKE_INK,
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


## Hai ứng viên mô phỏng cùng tác phẩm + ngôn ngữ EN để thử quy tắc
## "chỉ 1 dịch giả / 1 ngôn ngữ" và hàng chờ 30 ngày ngay trên bản lưu cũ.
static func _seed_marketplace_demo(store: NetStore, state: Dictionary, sessions: Dictionary) -> bool:
	if bool(state.get("marketplace_demo_seeded", false)):
		return false
	var post: Dictionary = {}
	for candidate in store.translator_hiring_posts():
		if str(candidate.get("id", "")) == "authorjob_s1_en":
			post = candidate
			break
	if post.is_empty():
		return false
	var applications: Array = store.translator_hiring_applications()
	var seeds := [
		{
			"id": "hire_demo_en_01", "pen": "Lam Vũ", "tier": "senior", "reputation": 94, "completed": 17,
			"summary": [[5, 5], [5, 4], [4, 5], [4, 4], [5, 4]],
			"translation": "Hà stepped off the bus at four in the morning. The town was still asleep; only the waves beat steadily against the stone jetty, as if someone were knocking, very patiently. Ten years on, the smell of dried fish and engine oil still refused to leave the harbour.\n\nShe walked up the familiar slope to the lighthouse. The lamp was still turning, slow and yellow, cutting a ring of light across the face of the sea and then giving the darkness back. Someone had replaced the bulb, but no one had mended the wooden chair where her father used to sit.\n\nOn the twelfth step there was an envelope. No stamp, no address, only her name written in blue ink, the strokes shaky as though the writer had been very tired. Inside was a sheet of paper blurred by seawater, and one line of numbers still legible: the coordinates of this very place.\n\nHà turned back to the old lighthouse at the hour when the sky could not decide whether it was dawn or dusk. After everything that had happened, this place was still strangely unchanged, as though it did not know that anything had changed.\n\nChapter Two begins with a very small detail: a trace someone left behind last night. Hà stood before it for a long time, and understood that she could no longer pretend to walk past."
		},
		{
			"id": "hire_demo_en_02", "pen": "Trúc Anh", "tier": "contributor", "reputation": 71, "completed": 4,
			"summary": [[3, 4], [4, 3], [3, 3], [4, 4]],
			"translation": "Hà got down from the car at 4 o'clock in the morning. The town is still sleeping, there is only the sound of the wave hitting the stone side like somebody knocks the door very patient. Ten years already, the smell of dry fish and machine oil still does not want to leave the wharf.\n\nShe walks on the familiar slope up the lighthouse. The light is still rotating, slow and yellow, it cuts a light circle through the sea surface then returns the dark. Someone already changed the light bulb, but no one repaired the wooden chair where her father used to sit.\n\nOn the twelve step there is an envelope. No stamp, no address, only her name written by blue ink, the writing is shaking like the writer was very tired. Inside is a paper which is blurred by sea water, and one row of number still can read: the coordinate of this place.\n\nHà comes back the old lighthouse at the time when the sky can not decide is it morning or evening. After the things happened, everything here is still the same strangely, like this place does not know what thing already changed.\n\nChapter 2 begins by a very small detail: a trace someone left last night. Hà stands a long time in front of it, and understands that she can not pretend to go pass one more time."
		}
	]
	var now := int(Time.get_unix_time_from_system())
	var added := 0
	for seed_entry in seeds:
		var seed: Dictionary = seed_entry
		var application_id := str(seed.get("id", ""))
		if not sessions.has(application_id):
			var application := {
				"id": application_id,
				"post_id": str(post.get("id", "")),
				"story_id": str(post.get("story_id", "")),
				"story_title": str(post.get("story_title", "")),
				"author": str(post.get("author", "")),
				"lang": str(post.get("code", "en")),
				"lang_name": str(post.get("name", "Tiếng Anh")),
				"revenue_share": int(post.get("share", 60)),
				"experience": "Trên 3 năm" if int(seed.get("completed", 0)) > 10 else "1–3 năm",
				"pace": "2 chương/tuần",
				"introduction": "Hồ sơ mô phỏng của ứng viên khác trong cùng ngôn ngữ, dùng để thử quy tắc một dịch giả mỗi ngôn ngữ.",
				"pen_name": str(seed.get("pen", "Ứng viên")),
				"native_language": "Tiếng Việt",
				"source_languages": ["Tiếng Anh"],
				"genres": ["Trinh thám / Kinh dị"],
				"sample_translation": str(seed.get("translation", "")),
				"application_profile": {"pen_name": str(seed.get("pen", "Ứng viên")), "sample_translation": str(seed.get("translation", ""))},
				"tier": str(seed.get("tier", "contributor")),
				"reputation": int(seed.get("reputation", 70)),
				"completed": int(seed.get("completed", 0)),
				"languages": ["Tiếng Việt", "Tiếng Anh"],
				"status": TYPES.SESSION_WAITING_AUTHOR,
				"stake_locked": true,
				"submitted_at": now - 6 * TYPES.SESSION_SECONDS,
				"waitlist_until": now + TYPES.WAITLIST_SECONDS,
				"demo": true
			}
			applications.push_front(application)
			added += 1
		if sessions.has(application_id):
			continue
		var reviewer_ids: Array = []
		var votes: Array = []
		var summary: Array = seed.get("summary", [])
		for index in range(summary.size()):
			var reviewer_id := "mkt_demo_native_%02d" % index
			reviewer_ids.append(reviewer_id)
			var vote := {
				"reviewer_id": reviewer_id,
				"fidelity": float(summary[index][0]), "naturalness": float(summary[index][1]),
				"comment": "Đối chiếu đoạn gốc và bản dịch: nhận xét ẩn danh được tổng hợp vào báo cáo cho tác giả.",
				"cooperated": true, "authenticated": true, "trust_score": 90, "careless_flags": 0,
				"submitted_at": now - 5 * TYPES.SESSION_SECONDS
			}
			# Kết luận phải khớp đúng ngưỡng đồng thuận của hội đồng, nếu không
			# phiếu sẽ bị loại và hồ sơ hiển thị toàn điểm 0 dù đã có người chấm.
			vote["decision"] = ENGINE.expected_decision(ENGINE.composite_score(vote))
			votes.append(vote)
		var report: Dictionary = ENGINE.settle(votes, reviewer_ids, TYPES.CANDIDATE_STAKE_INK)
		sessions[application_id] = {
			"id": "recruit_mkt_%s" % application_id, "application_id": application_id,
			"job_id": str(post.get("id", "")), "target_language": str(post.get("code", "en")),
			"language_name": TYPES.language_name(str(post.get("code", "en"))),
			"genre": str(post.get("genre", "Trinh thám")),
			"sample_source": str(post.get("sample_source", "")),
			"sample_translation": str(seed.get("translation", "")),
			"started_at": now - 6 * TYPES.SESSION_SECONDS, "expires_at": now - 3 * TYPES.SESSION_SECONDS,
			"status": TYPES.SESSION_WAITING_AUTHOR, "base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
			"waitlisted_at": now, "waitlist_until": now + TYPES.WAITLIST_SECONDS,
			"waitlist_deposit_ink": TYPES.CANDIDATE_STAKE_INK,
			"review_assignments": [], "invite_cohort_size": reviewer_ids.size(),
			"staked_reviewer_ids": reviewer_ids, "votes": votes, "report": report,
			"settled_at": int(report.get("settled_at", now)), "demo": true
		}
	if added > 0:
		store.translator["hiring_applications"] = applications
		post["applicants"] = int(post.get("applicants", 0)) + added
	state["marketplace_demo_seeded"] = true
	return true

static func start_session(store: NetStore, wallet: WalletState, application_id: String) -> Dictionary:
	var state := ensure(store)
	var sessions: Dictionary = state.get("sessions", {})
	if sessions.has(application_id):
		return {"ok": true, "session": sessions[application_id], "message": "Phiên đánh giá 3 ngày đã được tạo."}
	var application := _hiring_application(store, application_id)
	if application.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng tuyển."}
	if not wallet.translator_application_stakes.has(application_id):
		return {"ok": false, "message": "Cọc %s INK chưa được ghi nhận." % UiKit.token(TYPES.CANDIDATE_STAKE_INK)}
	var post := _hiring_post(store, str(application.get("post_id", "")))
	if post.is_empty():
		return {"ok": false, "message": "Tin tuyển dụng không còn tồn tại."}
	var active_pairs: Array = store.active_cert_pairs()
	if not MARKET.job_matches_cert(post, active_pairs):
		return {
			"ok": false, "code": "cert_mismatch",
			"message": "Hồ sơ %s không khớp chứng chỉ ACTIVE hiện tại (%s). Không thể mở phiên đánh giá." % [
				MARKET.job_pair_display(post),
				", ".join(PackedStringArray(active_pairs)) if not active_pairs.is_empty() else "chưa có chứng chỉ"
			]
		}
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
	if not str(store.reviewer_conflict_reason()).is_empty():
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
	var conflict := str(store.reviewer_conflict_reason())
	if not conflict.is_empty():
		return {"ok": false, "code": "conflict_of_interest", "message": conflict}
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
	var conflict := str(store.reviewer_conflict_reason())
	if not conflict.is_empty():
		return {"ok": false, "code": "conflict_of_interest", "message": conflict}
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
	var clean_scores := {}
	for criterion in TYPES.REVIEW_CRITERIA:
		var key := str(criterion.get("key", ""))
		var value := float(scores.get(key, 0.0))
		if value < 1.0 or value > 5.0:
			return {"ok": false, "message": "Mỗi tiêu chí cần được chấm từ 1 đến 5."}
		clean_scores[key] = value
	if decision not in TYPES.REVIEW_DECISIONS:
		return {"ok": false, "message": "Chọn kết luận Đạt, Cần sửa hoặc Không đạt."}
	if comment.strip_edges().length() < TYPES.MIN_COMMENT_LENGTH:
		return {"ok": false, "message": "Nhận xét cần ít nhất %d ký tự." % TYPES.MIN_COMMENT_LENGTH}
	var votes: Array = session.get("votes", [])
	var reviewer_status: Dictionary = store.translator_reviewer_status(code)
	votes.append({
		"reviewer_id": reviewer_id,
		"fidelity": float(clean_scores.get(TYPES.CRITERION_FIDELITY, 0.0)),
		"naturalness": float(clean_scores.get(TYPES.CRITERION_NATURALNESS, 0.0)),
		"voice": float(clean_scores.get(TYPES.CRITERION_VOICE, 0.0)),
		"no_machine": float(clean_scores.get(TYPES.CRITERION_NO_MACHINE, 0.0)),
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

static func _settle_session(store: NetStore, _wallet: WalletState, state: Dictionary, session: Dictionary) -> Dictionary:
	if str(session.get("status", "")) != TYPES.SESSION_REVIEWING:
		return {"ok": false, "message": "Phiên này đã được quyết toán trước đó."}
	var staked_ids: Array = session.get("staked_reviewer_ids", [])
	var report: Dictionary = ENGINE.settle(session.get("votes", []), staked_ids, float(session.get("base_pool_leaf", TYPES.CANDIDATE_STAKE_INK)))
	var sessions: Dictionary = state.get("sessions", {})
	session["status"] = TYPES.SESSION_WAITING_AUTHOR
	session["report"] = report
	session["settled_at"] = int(report.get("settled_at", Time.get_unix_time_from_system()))
	session["payout_pending"] = true
	var application_id := str(session.get("application_id", ""))
	var language := str(session.get("target_language", ""))
	var story_id := _session_story_id(session, store)
	var waitlisted := false
	if not language.is_empty() and not story_id.is_empty():
		if not _accepted_pair_session(state, store, story_id, language, application_id).is_empty():
			var late_now := int(Time.get_unix_time_from_system())
			session["status"] = TYPES.SESSION_WAITLISTED
			session["waitlisted_at"] = late_now
			session["waitlist_until"] = late_now + TYPES.WAITLIST_SECONDS
			session["waitlist_reason"] = "Ngôn ngữ %s của tác phẩm đã có dịch giả được chấp nhận trong lúc phiên đang chấm." % MARKET.language_short(language)
			session["waitlist_deposit_ink"] = TYPES.CANDIDATE_STAKE_INK
			session["preserved_report"] = report.duplicate(true)
			session["payout_pending"] = false
			waitlisted = true
		else:
			# Hồ sơ đã chốt đánh giá và nằm trong hàng chờ tác giả chọn:
			# đếm đủ 30 ngày kể từ lúc chốt, quá hạn thì rời hàng chờ và
			# hoàn đủ 200 INK cọc (không in thêm INK).
			var settled_now := int(Time.get_unix_time_from_system())
			session["waitlisted_at"] = settled_now
			session["waitlist_until"] = settled_now + TYPES.WAITLIST_SECONDS
			session["waitlist_deposit_ink"] = TYPES.CANDIDATE_STAKE_INK
	sessions[application_id] = session
	state["sessions"] = sessions
	var application := _hiring_application(store, application_id)
	if not application.is_empty():
		application["status"] = str(session.get("status", TYPES.SESSION_WAITING_AUTHOR))
		application["review_report"] = report.duplicate(true)
		application["stake_locked"] = true
		if waitlisted:
			application["waitlist_until"] = int(session.get("waitlist_until", 0))
			application["waitlist_reason"] = str(session.get("waitlist_reason", ""))
			application["preserved_report"] = report.duplicate(true)
		else:
			application["waitlist_until"] = int(session.get("waitlist_until", 0))
	_save(store, state)
	if waitlisted:
		return {"ok": true, "waitlisted": true, "message": "Phiên 72 giờ đã chốt muộn. Ngôn ngữ này đã có dịch giả nên hồ sơ vào hàng chờ 30 ngày, giữ nguyên kết quả đánh giá.", "report": report}
	return {"ok": true, "message": "Phiên 72 giờ đã chốt. Cọc %s INK vẫn giữ trong ESCROW chờ tác giả quyết định." % UiKit.token(TYPES.CANDIDATE_STAKE_INK), "report": report}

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
	var seen_sessions := {}
	for application in hub.get("applications", []):
		var application_id := str(application.get("id", ""))
		if not sessions.has(application_id):
			continue
		var job: Dictionary = jobs_by_id.get(str(application.get("job_id", "")), {})
		output.append(_author_candidate(application, job, sessions[application_id], "author_demo"))
		seen_sessions[str(sessions[application_id].get("id", ""))] = true
	for application in store.translator_hiring_applications():
		if str(application.get("author", "")) != author:
			continue
		var application_id := str(application.get("id", ""))
		if not sessions.has(application_id):
			continue
		var job := _hiring_post(store, str(application.get("post_id", "")))
		if job.is_empty():
			job = jobs_by_id.get(str(application.get("job_id", "")), {})
		output.append(_author_candidate(application, job, sessions[application_id], "store"))
		seen_sessions[str(sessions[application_id].get("id", ""))] = true
	# Phiên tuyển còn lại không có bản ghi ứng tuyển (hồ sơ mẫu / lịch sử) vẫn phải
	# được tính: ngôn ngữ đã có người được nhận thì không được báo "hàng chờ đã hết".
	for session in sessions.values():
		var session_id := str(session.get("id", ""))
		if session_id.is_empty() or seen_sessions.has(session_id):
			continue
		var session_status := str(session.get("status", TYPES.SESSION_REVIEWING))
		if session_status not in [TYPES.SESSION_REVIEWING, TYPES.SESSION_WAITING_AUTHOR, TYPES.SESSION_ACCEPTED, TYPES.SESSION_WAITLISTED]:
			continue
		var job_id := str(session.get("job_id", ""))
		var session_job: Dictionary = jobs_by_id.get(job_id, {})
		if session_job.is_empty():
			session_job = _hiring_post(store, job_id)
		if session_job.is_empty():
			continue
		var synthetic := {
			"id": str(session.get("application_id", session_id)),
			"job_id": job_id,
			"post_id": job_id,
			"story_id": str(session_job.get("story_id", "")),
			"story_title": str(session_job.get("story_title", "")),
			"author": author,
			"target_language": str(session.get("target_language", session_job.get("target_language", ""))),
			"sample_source": str(session.get("sample_source", session_job.get("sample_source", ""))),
			"sample_translation": str(session.get("sample_translation", "")),
			"applicant_account_id": str(session.get("translator_id", session.get("applicant_account_id", ""))),
			"pen_name": str(session.get("translator", session.get("pen_name", ""))),
			"submitted_at": int(session.get("started_at", 0))
		}
		output.append(_author_candidate(synthetic, session_job, session, "session"))
	output.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("sort_time", 0)) > int(b.get("sort_time", 0))
	)
	return output

static func _author_candidate(application: Dictionary, job: Dictionary, session: Dictionary, source: String) -> Dictionary:
	var profile: Dictionary = application.get("application_profile", {})
	var report: Dictionary = session.get("report", {}).duplicate(true)
	report.erase("outcomes")
	var target_code := str(application.get("target_language", "")).strip_edges()
	if target_code.is_empty():
		target_code = str(application.get("lang", "")).strip_edges()
	if target_code.is_empty():
		target_code = str(session.get("target_language", "")).strip_edges()
	if target_code.is_empty():
		target_code = str(job.get("target_language", job.get("code", "en"))).strip_edges()
	if target_code.is_empty():
		target_code = "en"
	var translator_pct := float(application.get("proposed_translator_pct", profile.get("translator_percent", job.get("translator_pct", job.get("share", 30)))))
	var author_pct := float(application.get("proposed_author_pct", 90.0 - translator_pct))
	if application.has("agreed_translator_pct"):
		translator_pct = float(application.get("agreed_translator_pct", translator_pct))
		author_pct = float(application.get("agreed_author_pct", author_pct))
	var status := str(session.get("status", TYPES.SESSION_REVIEWING))
	if status not in [TYPES.SESSION_REVIEWING, TYPES.SESSION_WAITING_AUTHOR, TYPES.SESSION_ACCEPTED, TYPES.SESSION_REJECTED, TYPES.SESSION_WAITLISTED, TYPES.SESSION_EXPIRED]:
		status = TYPES.SESSION_REVIEWING
	return {
		"id": str(application.get("id", "")),
		"source": source,
		"applicant_account_id": str(application.get("applicant_account_id", application.get("translator_id", ""))),
		"session_id": str(session.get("id", "")),
		"waitlist_until": int(session.get("waitlist_until", 0)),
		"waitlist_days_left": waitlist_days_left(session) if str(session.get("status", "")) in [TYPES.SESSION_WAITLISTED, TYPES.SESSION_WAITING_AUTHOR] else 0,
		"contract_id": str(session.get("contract_id", "")),
		"revenue_lock_until": int(session.get("revenue_lock_until", 0)),
		"reviewing": str(session.get("status", "")) == TYPES.SESSION_REVIEWING,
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
		"demo": bool(session.get("demo", application.get("demo", source == "author_demo"))),
		"author_pct": author_pct,
		"translator_pct": translator_pct,
		"platform_pct": TYPES.PLATFORM_PERCENT,
		"report": report.duplicate(true),
		"decision_note": str(application.get("decision_note", "")),
		"sort_time": int(session.get("started_at", application.get("submitted_at", 0)))
	}

static func author_decision(store: NetStore, author: String, application_id: String, accept: bool, note: String, wallet: WalletState = null) -> Dictionary:
	var candidates := author_candidates(store, author)
	var candidate: Dictionary = {}
	for item in candidates:
		if str(item.get("id", "")) == application_id:
			candidate = item
			break
	if candidate.is_empty() or not _decidable(candidate):
		return {"ok": false, "message": "Chỉ có thể chọn hồ sơ đã chốt phiên đánh giá hoặc còn hạn trong hàng chờ 30 ngày."}
	if _candidate_is_self(store, author, candidate):
		return {"ok": false, "code": "self_translation", "message": "Không thể chọn chính bạn làm dịch giả cho tác phẩm của mình."}
	var from_waitlist := str(candidate.get("status", "")) == TYPES.SESSION_WAITLISTED
	if accept and from_waitlist:
		var waitlist_guard := waitlist_selection_preview(store, author, application_id, wallet)
		if not bool(waitlist_guard.get("ok", false)):
			return waitlist_guard
	if not accept and note.strip_edges().length() < 8:
		return {"ok": false, "message": "Nhập lý do từ chối tối thiểu 8 ký tự."}
	if accept:
		var taken_session := _accepted_session_for_language(store, author, candidate)
		if not taken_session.is_empty():
			return {"ok": false, "message": "Ngôn ngữ %s của tác phẩm đã có dịch giả được chấp nhận. Mỗi ngôn ngữ chỉ nhận 1 dịch giả; các hồ sơ còn lại sẽ vào hàng chờ 30 ngày." % TYPES.language_name(str(candidate.get("target_language", "")))}
	var action := "approve" if accept else "reject"
	var decision := AUTHOR_STATE.review_application(store, author, ("store_" if str(candidate.get("source", "")) == "store" else "") + application_id, action, {
		"note": note,
		"natural_score": int(round(float(candidate.get("report", {}).get("naturalness_median", 0.0)))),
		"voice_score": int(round(float(candidate.get("report", {}).get("fidelity_median", 0.0)))),
		"author_pct": float(candidate.get("author_pct", 60.0)),
		"translator_pct": float(candidate.get("translator_pct", 30.0)),
		"platform_pct": TYPES.PLATFORM_PERCENT
	})
	if not bool(decision.get("ok", false)):
		return decision
	var state := ensure(store, author)
	var session := _session_by_application(state, application_id)
	if not session.is_empty():
		session["status"] = TYPES.SESSION_ACCEPTED if accept else TYPES.SESSION_REJECTED
		session["decision_note"] = note.strip_edges()
		session["decided_at"] = int(Time.get_unix_time_from_system())
		session["payout_pending"] = false
		if accept and from_waitlist:
			session["selected_from_waitlist"] = true
			session["waitlist_selected_at"] = int(Time.get_unix_time_from_system())
			session["preserved_report"] = (session.get("report", {}) as Dictionary).duplicate(true)
			session["waitlist_released"] = true
			session["deposit_committed"] = true
	if str(candidate.get("source", "")) == "store":
		var application := _hiring_application(store, application_id)
		if not application.is_empty():
			application["status"] = TYPES.SESSION_ACCEPTED if accept else TYPES.SESSION_REJECTED
			application["stake_locked"] = false
			application["decision_note"] = note.strip_edges()
			application["revenue_split"] = {
				"author_pct": float(candidate.get("author_pct", 60.0)),
				"translator_pct": float(candidate.get("translator_pct", 30.0)),
				"platform_pct": TYPES.PLATFORM_PERCENT
			}
		store._save()
	var contract: Dictionary = {}
	var waitlisted_count := 0
	# Cọc chỉ được coi là đã chốt khi hồ sơ thực sự có 200 INK trong ESCROW tại
	# thời điểm tác giả quyết định; quỹ có thể đã chia hết ngay sau đó.
	var deposit_committed := bool(candidate.get("demo", false))
	if wallet != null and wallet.translator_application_stakes.has(str(candidate.get("id", ""))):
		deposit_committed = true
	if accept:
		_pay_accepted_application(store, wallet, state, session, candidate)
		_grant_translator_project(store, candidate)
		_register_translation(store, author, candidate)
		contract = _activate_translator_contract(store, candidate)
		waitlisted_count = _waitlist_other_applicants(store, author, state, candidate)
		if not session.is_empty():
			session["contract_id"] = str(contract.get("id", ""))
			session["contract_status"] = "ACCEPTED_ACTIVE_CONTRACT"
			session["revenue_lock_until"] = int(contract.get("revenue_lock_until", 0))
			session["deposit_committed"] = deposit_committed
	else:
		_refund_rejected_application(store, wallet, state, session)
	_save(store, state)
	if accept:
		return {
			"ok": true,
			"contract": contract,
			"waitlisted_count": waitlisted_count,
			"message": "Đã chấp nhận %s · chốt %s INK cọc đã giữ trong ESCROW, không trừ thêm ví tác giả · %d hồ sơ còn lại vào hàng chờ %d ngày." % [
				str(candidate.get("pen_name", "dịch giả")), UiKit.token(TYPES.CANDIDATE_STAKE_INK), waitlisted_count, TYPES.WAITLIST_DAYS
			]
		}
	return {"ok": true, "message": "Đã từ chối hồ sơ và hoàn đủ %s INK cọc." % UiKit.token(TYPES.CANDIDATE_STAKE_INK)}


## Xem trước hậu quả trước khi tác giả bấm Chấp nhận: không thay đổi dữ liệu.
static func _register_translation(store: NetStore, author: String, candidate: Dictionary) -> void:
	var story_id := str(candidate.get("story_id", ""))
	var code := str(candidate.get("target_language", ""))
	if story_id.is_empty() or code.is_empty():
		return
	var split := {
		"author_pct": float(candidate.get("author_pct", 60.0)),
		"translator_pct": float(candidate.get("translator_pct", 30.0)),
		"platform_pct": TYPES.PLATFORM_PERCENT
	}
	var translations: Array = store.translator.get("author_translations", [])
	var exists := false
	for row in translations:
		if str(row.get("story_id", "")) == story_id and str(row.get("code", row.get("target_language", ""))) == code:
			exists = true
			break
	if not exists:
		translations.push_front({
			"story_id": story_id, "story_title": str(candidate.get("story_title", "")),
			"code": code, "name": TYPES.language_name(code),
			"translator": str(candidate.get("pen_name", "")), "status": "Đã chấp nhận · chờ bản dịch đầu tiên",
			"merged": false, "application_id": str(candidate.get("id", "")),
			"revenue_split": split
		})
		store.translator["author_translations"] = translations
	# Phải lấy đúng hub dịch thuật của tác giả; ensure() ở đây là trạng thái
	# luồng tuyển dụng, ghi nhầm sẽ xóa mất bản dịch chính thức của ngôn ngữ khác.
	var hub: Dictionary = AUTHOR_STATE.ensure(store, author)
	var hub_translations: Array = hub.get("translations", [])
	var hub_exists := false
	for row in hub_translations:
		if str(row.get("story_id", "")) == story_id and str(row.get("target_language", row.get("code", ""))) == code:
			hub_exists = true
			break
	if not hub_exists:
		hub_translations.push_front({
			"id": "translation_%s_%s" % [story_id, code],
			"story_id": story_id, "story_title": str(candidate.get("story_title", "")),
			"pen_name": str(candidate.get("pen_name", "")), "target_language": code,
			"author_pct": int(round(float(candidate.get("author_pct", 60.0)))),
			"translator_pct": int(round(float(candidate.get("translator_pct", 30.0)))),
			"platform_pct": int(round(TYPES.PLATFORM_PERCENT)),
			"published_chapters": 0, "unlocks": 0, "pass_rate": 0.0, "first_pass_rate": 0.0,
			"chapters": [], "status": "Đã chấp nhận · chờ bản dịch đầu tiên"
		})
		hub["translations"] = hub_translations
		AUTHOR_STATE._save_hub(store, author, hub)


static func accept_preview(store: NetStore, author: String, application_id: String) -> Dictionary:
	var candidate: Dictionary = {}
	for item in author_candidates(store, author):
		if str(item.get("id", "")) == application_id:
			candidate = item
			break
	if candidate.is_empty():
		return {"ok": false, "message": "Không tìm thấy hồ sơ ứng viên."}
	if not _decidable(candidate):
		return {"ok": false, "message": "Chỉ có thể chấp nhận hồ sơ đã chốt phiên đánh giá hoặc còn hạn trong hàng chờ 30 ngày."}
	if _candidate_is_self(store, author, candidate):
		return {"ok": false, "code": "self_translation", "message": "Không thể chọn chính bạn làm dịch giả cho tác phẩm của mình."}
	var taken := _accepted_session_for_language(store, author, candidate)
	if not taken.is_empty():
		return {
			"ok": false, "taken": true,
			"message": "Ngôn ngữ %s của tác phẩm đã có dịch giả được chấp nhận." % MARKET.language_short(str(candidate.get("target_language", "")))
		}
	var other_count := 0
	var story_id := str(candidate.get("story_id", ""))
	var language := str(candidate.get("target_language", ""))
	for session in ensure(store, author).get("sessions", {}).values():
		if str(session.get("application_id", "")) == application_id:
			continue
		if str(session.get("target_language", "")) != language:
			continue
		var other_status := str(session.get("status", ""))
		if other_status == TYPES.SESSION_WAITLISTED:
			var until := int(session.get("waitlist_until", 0))
			if until > 0 and int(Time.get_unix_time_from_system()) >= until:
				continue
		elif other_status != TYPES.SESSION_REVIEWING and other_status != TYPES.SESSION_WAITING_AUTHOR:
			continue
		if _session_story_id(session, store) != story_id:
			continue
		other_count += 1
	return {
		"ok": true, "candidate": candidate, "other_count": other_count,
		"from_waitlist": str(candidate.get("status", "")) == TYPES.SESSION_WAITLISTED,
		"preserved_report": (candidate.get("report", {}) as Dictionary).duplicate(true),
		"consequences": MARKET.accept_consequences(candidate, other_count)
	}


static func _activate_translator_contract(store: NetStore, candidate: Dictionary) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var application_id := str(candidate.get("id", ""))
	var contracts: Array = store.translator.get("translator_contracts", [])
	for entry in contracts:
		if str(entry.get("application_id", "")) == application_id and str(entry.get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT":
			return entry
	var contract := {
		"id": "contract_%s" % application_id,
		"application_id": application_id,
		"story_id": str(candidate.get("story_id", "")),
		"story_title": str(candidate.get("story_title", "")),
		"author": str(candidate.get("author", "")),
		"translator": str(candidate.get("pen_name", "")),
		"language": str(candidate.get("target_language", "")),
		"language_name": MARKET.language_short(str(candidate.get("target_language", ""))),
		"status": "ACCEPTED_ACTIVE_CONTRACT",
		"accepted_at": now,
		"deposit_ink": TYPES.CANDIDATE_STAKE_INK,
		"deposit_consumed": true,
		"deposit_refundable": false,
		"has_translator_badge": true,
		"revenue_lock_days": 90,
		"revenue_lock_until": now + 90 * 86400,
		"tip_policy": "direct",
		"locked_rights": ["moderation_vote", "language_assessment", "self_stake", "translation_revenue_90d"],
		"quality_breach_policy": "Không hoàn tiền mở chương; báo cáo gửi tác giả xem xét chấm dứt hợp đồng.",
		"quality_breach_status": "none",
		"warning_count": 0,
		"chapter_refund_policy": TYPES.CHAPTER_REFUND_NO,
		"chapter_refund_on_breach": false
	}
	contracts.push_front(contract)
	store.translator["translator_contracts"] = contracts
	var profile: Dictionary = store.translator.get("profile", {})
	profile["has_translator_badge"] = true
	profile["translation_revenue_lock_days"] = 90
	if str(profile.get("badge", "")) in ["", "none"]:
		profile["badge"] = "verified"
	store.translator["profile"] = profile
	store._save()
	return contract


## Độc giả báo cáo chất lượng một chương của bản dịch đang có hợp đồng.
# Báo cáo đi thẳng tới tác giả giữ hợp đồng; hệ thống không hoàn tiền mở chương.
static func report_translation_quality(store: NetStore, story_id: String, language: String, chapter_index: int, note: String, reporter: String = "Độc giả ẩn danh") -> Dictionary:
	var clean_note := note.strip_edges()
	if clean_note.length() < 12:
		return {"ok": false, "message": "Mô tả lỗi chất lượng cần tối thiểu 12 ký tự để tác giả đối chiếu."}
	var contract: Dictionary = {}
	for item in store.translator.get("translator_contracts", []):
		if str(item.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(item.get("story_id", "")) != story_id or str(item.get("language", "")) != language:
			continue
		contract = item
		break
	if contract.is_empty():
		return {"ok": false, "message": "Tác phẩm chưa có hợp đồng dịch đang hiệu lực cho ngôn ngữ này."}
	var state := ensure(store)
	var cases: Dictionary = state.get("quality_cases", {})
	for existing in cases.values():
		if str(existing.get("contract_id", "")) != str(contract.get("id", "")):
			continue
		if int(existing.get("chapter_index", 0)) != chapter_index:
			continue
		if str(existing.get("status", "")) == TYPES.QUALITY_PENDING:
			return {"ok": true, "case": existing, "message": "Báo cáo cho chương này đã được gửi tới tác giả và đang chờ xem xét."}
	var now := int(Time.get_unix_time_from_system())
	var case_id := "qcase_%d_%d" % [now, cases.size() + 1]
	var case := {
		"id": case_id,
		"contract_id": str(contract.get("id", "")),
		"application_id": str(contract.get("application_id", "")),
		"story_id": story_id,
		"story_title": str(contract.get("story_title", "Tác phẩm")),
		"author": str(contract.get("author", "")),
		"translator": str(contract.get("translator", "")),
		"language": language,
		"language_name": MARKET.language_short(language),
		"chapter_index": maxi(1, chapter_index),
		"note": clean_note,
		"reporter": reporter,
		"reported_at": now,
		"status": TYPES.QUALITY_PENDING,
		"chapter_refund_policy": TYPES.CHAPTER_REFUND_NO,
		"chapter_refund_ink": 0.0,
		"reader_refunded": false,
		"decision_note": "",
		"decided_at": 0
	}
	cases[case_id] = case
	state["quality_cases"] = cases
	_save(store, state)
	return {"ok": true, "case": case, "message": "Đã gửi báo cáo chất lượng chương %d tới tác giả %s. Không hoàn tiền mở chương." % [chapter_index, str(contract.get("author", ""))]}


static func author_quality_cases(store: NetStore, author: String) -> Array:
	var state := ensure(store, author)
	var out: Array = []
	for item in state.get("quality_cases", {}).values():
		if str(item.get("author", "")) != author:
			continue
		if str(item.get("status", "")) != TYPES.QUALITY_PENDING:
			continue
		out.append(item.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("reported_at", 0)) > int(b.get("reported_at", 0)))
	return out


## Toàn bộ báo cáo chất lượng của tác giả, kể cả đã xử lý: tab Dịch thuật cần
# giữ dấu chấm dứt hợp đồng sau khi tác giả quyết định, còn danh sách việc cần
# xử lý vẫn dùng author_quality_cases (chỉ báo cáo đang chờ).
static func author_quality_history(store: NetStore, author: String) -> Array:
	var state := ensure(store, author)
	var out: Array = []
	for item in state.get("quality_cases", {}).values():
		if str(item.get("author", "")) != author:
			continue
		out.append(item.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("reported_at", 0)) > int(b.get("reported_at", 0)))
	return out


static func quality_results_for_translator(store: NetStore) -> Array:
	var state := ensure(store)
	return state.get("quality_results", []).duplicate(true)


## Toàn bộ báo cáo chất lượng thuộc chính dịch giả đang đăng nhập, dùng cho
# màn Dịch thuật ở góc nhìn Độc giả & Dịch giả. Không ghi, không phát sinh INK.
static func translator_quality_cases(store: NetStore) -> Array:
	var me := str(store.current_author_name())
	var state := ensure(store)
	var out: Array = []
	for item in state.get("quality_cases", {}).values():
		if str(item.get("translator", "")) != me:
			continue
		out.append(item.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("reported_at", 0)) > int(b.get("reported_at", 0)))
	return out


## Hợp đồng dịch đang hiệu lực của chính dịch giả đang đăng nhập.
static func translator_contracts(store: NetStore) -> Array:
	var me := str(store.current_author_name())
	var out: Array = []
	for item in store.translator.get("translator_contracts", []):
		if str(item.get("translator", "")) != me:
			continue
		out.append(item.duplicate(true))
	return out


## Dịch giả đặt cọc 100 INK để hội đồng độc giả bản ngữ xét lại cảnh cáo chất
# lượng. Chỉ mở cho báo cáo đã bị tác giả giữ hợp đồng kèm cảnh cáo và chưa
# từng khiếu nại. Cọc chuyển từ INK khả dụng sang cọc giữ, không in thêm INK.
static func file_translator_appeal(store: NetStore, wallet: WalletState, case_id: String, note: String = "") -> Dictionary:
	if wallet == null:
		return {"ok": false, "message": "Ví chưa sẵn sàng để đặt cọc khiếu nại."}
	var me := str(store.current_author_name())
	var state := ensure(store)
	var cases: Dictionary = state.get("quality_cases", {})
	if not cases.has(case_id):
		return {"ok": false, "message": "Không tìm thấy báo cáo chất lượng này."}
	var case: Dictionary = cases[case_id]
	if str(case.get("translator", "")) != me:
		return {"ok": false, "message": "Chỉ dịch giả của bản dịch này được đứng tên khiếu nại."}
	if str(case.get("status", "")) != TYPES.QUALITY_RETAINED:
		if str(case.get("status", "")) == TYPES.QUALITY_PENDING:
			return {"ok": false, "message": "Tác giả đang xem xét báo cáo; chỉ khiếu nại được sau khi có cảnh cáo."}
		return {"ok": false, "message": "Chỉ khiếu nại được báo cáo đã giữ hợp đồng kèm cảnh cáo."}
	var existing: Dictionary = case.get("appeal", {})
	if not existing.is_empty():
		return {"ok": false, "message": "Báo cáo này đã dùng lượt khiếu nại; không thể đặt cọc lần hai."}
	var clean_note := note.strip_edges()
	if clean_note.length() < 12:
		return {"ok": false, "message": "Ghi chú khiếu nại cần tối thiểu 12 ký tự để hội đồng đối chiếu."}
	var now := int(Time.get_unix_time_from_system())
	var label := str(case.get("story_title", "Bản dịch"))
	var detail := "%s · Chương %d · %s" % [label, int(case.get("chapter_index", 1)), TYPES.language_name(str(case.get("language", "")))]
	var locked: Dictionary = wallet.lock_appeal_deposit(100.0, "Cọc khiếu nại chất lượng bản dịch", detail, case_id)
	if not bool(locked.get("ok", false)):
		return {"ok": false, "message": str(locked.get("message", "Không đặt được cọc khiếu nại 100 INK."))}
	case["appeal"] = {
		"state": "open",
		"deposit_ink": 100.0,
		"requested_at": now,
		"deadline": now + 72 * 60 * 60,
		"note": clean_note,
		"verdict": "",
		"decided_at": 0,
		"refunded": false,
		"forfeited": false
	}
	case["warning_cleared"] = false
	cases[case_id] = case
	state["quality_cases"] = cases
	_save(store, state)
	return {
		"ok": true,
		"case": case.duplicate(true),
		"message": "Đã giữ cọc 100 INK và gửi hội đồng độc giả bản ngữ xét trong 72 giờ. Không in thêm INK."
	}


## Hội đồng kết luận khiếu nại. Thắng: hoàn đủ 100 INK và gỡ cảnh cáo; thua:
# tịch thu 100 INK, giữ cảnh cáo và tác giả có thể chấm dứt hợp đồng. Cả hai
# nhánh đều không hoàn tiền mở chương.
static func resolve_translator_appeal(store: NetStore, wallet: WalletState, case_id: String, won: bool) -> Dictionary:
	var state := ensure(store)
	var cases: Dictionary = state.get("quality_cases", {})
	if not cases.has(case_id):
		return {"ok": false, "message": "Không tìm thấy báo cáo chất lượng này."}
	var case: Dictionary = cases[case_id]
	var appeal: Dictionary = case.get("appeal", {})
	if str(appeal.get("state", "")) != "open":
		return {"ok": false, "message": "Báo cáo này không có khiếu nại đang chờ hội đồng."}
	var now := int(Time.get_unix_time_from_system())
	var label := str(case.get("story_title", "Bản dịch"))
	var detail := "%s · Chương %d · %s" % [label, int(case.get("chapter_index", 1)), TYPES.language_name(str(case.get("language", "")))]
	var contract_id := str(case.get("contract_id", ""))
	var contract: Dictionary = {}
	var contract_index := -1
	var contracts: Array = store.translator.get("translator_contracts", [])
	for index in range(contracts.size()):
		var row: Dictionary = contracts[index]
		if str(row.get("id", "")) == contract_id:
			contract = row
			contract_index = index
			break
	if won:
		if wallet != null:
			wallet.release_appeal_deposit(100.0, "Hoàn cọc khiếu nại · KHÔNG VI PHẠM", detail, case_id)
		appeal["state"] = "won"
		appeal["verdict"] = "KHÔNG VI PHẠM"
		appeal["refunded"] = true
		case["warning_cleared"] = true
		if not contract.is_empty():
			contract["warning_count"] = maxi(0, int(contract.get("warning_count", 1)) - 1)
			contract["warning_cleared_at"] = now
			if int(contract.get("warning_count", 0)) == 0:
				contract["quality_breach_status"] = "none"
				contract["last_warning_note"] = ""
			contracts[contract_index] = contract
			store.translator["translator_contracts"] = contracts
	else:
		if wallet != null:
			wallet.forfeit_appeal_deposit(100.0, "Tịch thu cọc khiếu nại · VI PHẠM", detail, case_id)
		appeal["state"] = "lost"
		appeal["verdict"] = "VI PHẠM"
		appeal["forfeited"] = true
		case["warning_cleared"] = false
		if not contract.is_empty():
			contract["quality_breach_status"] = TYPES.QUALITY_RETAINED
			contract["quality_breach_confirmed_at"] = now
			contracts[contract_index] = contract
			store.translator["translator_contracts"] = contracts
	appeal["decided_at"] = now
	case["appeal"] = appeal
	cases[case_id] = case
	state["quality_cases"] = cases
	var results: Array = state.get("appeal_results", [])
	results.push_front({
		"case_id": case_id,
		"contract_id": contract_id,
		"story_title": label,
		"language": str(case.get("language", "")),
		"chapter_index": int(case.get("chapter_index", 0)),
		"translator": str(case.get("translator", "")),
		"won": won,
		"deposit_ink": 100.0,
		"chapter_refund_ink": 0.0,
		"at": now
	})
	state["appeal_results"] = results
	_save(store, state)
	var message := "Hội đồng kết luận KHÔNG VI PHẠM: đã gỡ cảnh cáo và hoàn đủ 100 INK. Không hoàn tiền mở chương."
	if not won:
		message = "Hội đồng kết luận VI PHẠM: giữ nguyên cảnh cáo, tịch thu 100 INK và tác giả có thể chấm dứt hợp đồng. Không hoàn tiền mở chương."
	return {"ok": true, "won": won, "case": case.duplicate(true), "message": message}


static func appeal_results_for_translator(store: NetStore) -> Array:
	var state := ensure(store)
	var me := str(store.current_author_name())
	var out: Array = []
	for entry in state.get("appeal_results", []):
		if str(entry.get("translator", "")) != me:
			continue
		out.append(entry.duplicate(true))
	return out


## Dữ liệu mẫu cho màn Dịch thuật (Độc giả & Dịch giả): một cảnh cáo còn mở
# khiếu nại, một khiếu nại thắng đã gỡ cảnh báo và một khiếu nại thua. Chỉ chạy
# trên bản lưu có tin tuyển mẫu thật của ứng dụng và chưa từng nạp mẫu này.
static func _seed_portal_quality_demo(store: NetStore, state: Dictionary) -> bool:
	if bool(state.get("portal_quality_demo_seeded", false)):
		return false
	var real_demo := false
	for post in store.translator.get("hiring_posts", []):
		if str(post.get("id", "")) == "authorjob_s1_en":
			real_demo = true
			break
	if not real_demo:
		return false
	var me := str(store.current_author_name())
	if me.is_empty():
		return false
	var cases: Dictionary = state.get("quality_cases", {})
	if cases.has("qcase_demo_warning"):
		state["portal_quality_demo_seeded"] = true
		return false
	var now := int(Time.get_unix_time_from_system())
	var base := {
		"contract_id": "contract_demo_warning",
		"application_id": "",
		"story_id": "s3",
		"story_title": "Bản Đồ Những Ngày Đã Mất",
		"author": "Linh San",
		"translator": me,
		"language": "en",
		"language_name": "Tiếng Anh",
		"chapter_refund_policy": TYPES.CHAPTER_REFUND_NO,
		"chapter_refund_ink": 0.0,
		"reader_refunded": false,
		"demo": true
	}
	var warning: Dictionary = base.duplicate(true)
	warning.merge({
		"id": "qcase_demo_warning",
		"chapter_index": 4,
		"published_chapters": 4,
		"total_chapters": 12,
		"note": "Nhiều đoạn giữ cấu trúc dịch máy, cách xưng hô lệch vai nhân vật và một số câu lược nghĩa so với bản gốc.",
		"reporter": "Độc giả Linh Chi",
		"reported_at": now - 3 * 86400,
		"status": TYPES.QUALITY_RETAINED,
		"decision_note": "Giữ hợp đồng kèm cảnh cáo, yêu cầu biên tập lại chương 4 trong 7 ngày.",
		"decided_at": now - 2 * 86400,
		"warning_cleared": false
	}, true)
	var won: Dictionary = base.duplicate(true)
	won.merge({
		"id": "qcase_demo_won",
		"contract_id": "contract_demo_won",
		"story_id": "s6",
		"story_title": "Học Viện Bóng Đêm",
		"chapter_index": 2,
		"published_chapters": 2,
		"total_chapters": 18,
		"note": "Bị báo cáo lệch nghĩa ở đoạn đối thoại, nhưng bản dịch giữ đúng ý và sắc thái khi đối chiếu bản gốc.",
		"reporter": "Độc giả Hoàng Nam",
		"reported_at": now - 26 * 86400,
		"status": TYPES.QUALITY_RETAINED,
		"decision_note": "Giữ hợp đồng kèm cảnh cáo trong lúc chờ hội đồng bản ngữ.",
		"decided_at": now - 25 * 86400,
		"warning_cleared": true,
		"appeal": {
			"state": "won", "deposit_ink": 100.0, "requested_at": now - 24 * 86400,
			"deadline": now - 21 * 86400, "decided_at": now - 22 * 86400,
			"note": "Đề nghị đối chiếu lại đoạn 12 đến 18 với bản gốc tiếng Việt.",
			"verdict": "KHÔNG VI PHẠM", "refunded": true, "forfeited": false
		}
	}, true)
	var lost: Dictionary = base.duplicate(true)
	lost.merge({
		"id": "qcase_demo_lost",
		"contract_id": "contract_demo_lost",
		"story_id": "s2",
		"story_title": "Mùa Hạ Không Có Mưa",
		"author": "Trần Mộc",
		"chapter_index": 3,
		"published_chapters": 3,
		"total_chapters": 16,
		"note": "Ba đoạn dịch sát mẫu máy, sai đại từ nhân xưng và bỏ một câu thoại quan trọng.",
		"reporter": "Độc giả Thu Hà",
		"reported_at": now - 16 * 86400,
		"status": TYPES.QUALITY_RETAINED,
		"decision_note": "Giữ hợp đồng kèm cảnh cáo; không hoàn tiền mở chương.",
		"decided_at": now - 15 * 86400,
		"warning_cleared": false,
		"appeal": {
			"state": "lost", "deposit_ink": 100.0, "requested_at": now - 14 * 86400,
			"deadline": now - 11 * 86400, "decided_at": now - 12 * 86400,
			"note": "Cho rằng bản dịch đã bám sát nguyên tác và chỉ khác cách diễn đạt.",
			"verdict": "VI PHẠM", "refunded": false, "forfeited": true
		}
	}, true)
	cases["qcase_demo_warning"] = warning
	cases["qcase_demo_won"] = won
	cases["qcase_demo_lost"] = lost
	state["quality_cases"] = cases
	var results: Array = state.get("quality_results", [])
	for row in [warning, won, lost]:
		results.push_front({
			"case_id": str(row.get("id", "")),
			"contract_id": str(row.get("contract_id", "")),
			"story_title": str(row.get("story_title", "")),
			"translator": str(row.get("translator", "")),
			"language": str(row.get("language", "")),
			"chapter_index": int(row.get("chapter_index", 0)),
			"terminated": false,
			"status": str(row.get("status", "")),
			"note": str(row.get("decision_note", "")),
			"chapter_refund_ink": 0.0,
			"at": int(row.get("decided_at", 0)),
			"demo": true
		})
	state["quality_results"] = results
	state["portal_quality_demo_seeded"] = true
	return true


## Tác giả xem xét báo cáo chất lượng: chấm dứt hợp đồng hoặc giữ lại kèm
# cảnh cáo. Cả hai nhánh đều không hoàn tiền mở chương đã trả.
static func author_quality_decision(store: NetStore, author: String, case_id: String, terminate: bool, note: String) -> Dictionary:
	var state := ensure(store, author)
	var cases: Dictionary = state.get("quality_cases", {})
	if not cases.has(case_id):
		return {"ok": false, "message": "Không tìm thấy báo cáo chất lượng này."}
	var case: Dictionary = cases[case_id]
	if str(case.get("author", "")) != author:
		return {"ok": false, "message": "Chỉ tác giả của hợp đồng được quyết định báo cáo này."}
	if str(case.get("status", "")) != TYPES.QUALITY_PENDING:
		return {"ok": false, "message": "Báo cáo này đã được xử lý."}
	var now := int(Time.get_unix_time_from_system())
	var clean_note := note.strip_edges()
	if clean_note.length() < 8:
		clean_note = "Tác giả đã đối chiếu báo cáo chất lượng bản dịch." if not terminate else "Chấm dứt hợp đồng do vi phạm chất lượng bản dịch."
	var contract_id := str(case.get("contract_id", ""))
	var contract: Dictionary = {}
	for item in store.translator.get("translator_contracts", []):
		if str(item.get("id", "")) == contract_id:
			contract = item
			break
	if contract.is_empty():
		return {"ok": false, "message": "Hợp đồng của báo cáo này không còn trong hệ thống."}
	if terminate:
		contract["status"] = "TERMINATED_QUALITY_BREACH"
		contract["terminated_at"] = now
		contract["termination_reason"] = clean_note
		contract["quality_breach_status"] = TYPES.QUALITY_TERMINATED
		case["status"] = TYPES.QUALITY_TERMINATED
	else:
		contract["warning_count"] = int(contract.get("warning_count", 0)) + 1
		contract["last_warning_at"] = now
		contract["last_warning_note"] = clean_note
		contract["quality_breach_status"] = TYPES.QUALITY_RETAINED
		case["status"] = TYPES.QUALITY_RETAINED
	contract["chapter_refund_policy"] = TYPES.CHAPTER_REFUND_NO
	contract["chapter_refund_on_breach"] = false
	case["decision_note"] = clean_note
	case["decided_at"] = now
	case["chapter_refund_ink"] = 0.0
	case["reader_refunded"] = false
	cases[case_id] = case
	state["quality_cases"] = cases
	var results: Array = state.get("quality_results", [])
	results.push_front({
		"case_id": case_id,
		"contract_id": contract_id,
		"story_title": str(case.get("story_title", "")),
		"translator": str(case.get("translator", "")),
		"language": str(case.get("language", "")),
		"chapter_index": int(case.get("chapter_index", 0)),
		"terminated": terminate,
		"status": str(case.get("status", "")),
		"note": clean_note,
		"chapter_refund_ink": 0.0,
		"at": now
	})
	state["quality_results"] = results
	var active_contracts := 0
	for item in store.translator.get("translator_contracts", []):
		if str(item.get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT":
			active_contracts += 1
	var profile: Dictionary = store.translator.get("profile", {})
	profile["has_translator_badge"] = active_contracts > 0
	store.translator["profile"] = profile
	var session := _session_by_application(state, str(case.get("application_id", "")))
	if not session.is_empty():
		session["contract_status"] = str(contract.get("status", ""))
		session["quality_breach_status"] = str(contract.get("quality_breach_status", ""))
	for application in store.translator.get("hiring_applications", []):
		if str(application.get("id", "")) != str(case.get("application_id", "")):
			continue
		if terminate:
			application["status"] = "Hợp đồng đã chấm dứt · vi phạm chất lượng"
		application["quality_breach_status"] = str(contract.get("quality_breach_status", ""))
		break
	for translation in store.translator.get("author_translations", []):
		if str(translation.get("application_id", "")) != str(case.get("application_id", "")):
			continue
		translation["status"] = "Tạm dừng · chấm dứt hợp đồng" if terminate else "Đang theo dõi chất lượng"
		translation["quality_breach_status"] = str(contract.get("quality_breach_status", ""))
		break
	var hubs: Dictionary = store.translator.get("author_translation_hubs", {})
	if hubs.has(author) and typeof(hubs[author]) == TYPE_DICTIONARY:
		var hub: Dictionary = hubs[author]
		for translation in hub.get("translations", []):
			if typeof(translation) != TYPE_DICTIONARY:
				continue
			if str(translation.get("story_id", "")) != str(case.get("story_id", "")):
				continue
			if str(translation.get("target_language", "")).to_lower() != str(case.get("language", "")).to_lower():
				continue
			translation["status"] = "Tạm dừng · chấm dứt hợp đồng" if terminate else "Đang theo dõi chất lượng"
			translation["quality_breach_status"] = str(contract.get("quality_breach_status", ""))
			hubs[author] = hub
			store.translator["author_translation_hubs"] = hubs
			break
	_save(store, state)
	store._save()
	var result_message := "Đã chấm dứt hợp đồng của %s. Không hoàn tiền mở chương; doanh thu đang khóa tiếp tục theo dõi 90 ngày." % str(case.get("translator", "dịch giả"))
	if not terminate:
		result_message = "Đã giữ hợp đồng của %s kèm cảnh cáo chất lượng (lần %d). Không hoàn tiền mở chương." % [str(case.get("translator", "dịch giả")), int(contract.get("warning_count", 1))]
	return {"ok": true, "message": result_message, "case": case.duplicate(true), "contract": contract.duplicate(true)}


static func _accepted_session_for_language(store: NetStore, author: String, candidate: Dictionary) -> String:
	var state := ensure(store, author)
	var own_id := str(candidate.get("id", ""))
	var language := str(candidate.get("target_language", ""))
	var story_id := str(candidate.get("story_id", ""))
	if language.is_empty() or story_id.is_empty():
		return ""
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) != TYPES.SESSION_ACCEPTED:
			continue
		if str(session.get("application_id", "")) == own_id:
			continue
		if str(session.get("contract_status", "")) == "TERMINATED_QUALITY_BREACH":
			continue
		if str(session.get("target_language", "")) != language:
			continue
		if _session_story_id(session, store) != story_id:
			continue
		return str(session.get("id", ""))
	return ""


static func _session_story_id(session: Dictionary, store: NetStore) -> String:
	var application := _hiring_application(store, str(session.get("application_id", "")))
	if not application.is_empty():
		return str(application.get("story_id", ""))
	var job_id := str(session.get("job_id", ""))
	var post := _hiring_post(store, job_id)
	if not post.is_empty():
		return str(post.get("story_id", ""))
	for hub in store.translator.get("author_translation_hubs", {}).values():
		for job in (hub as Dictionary).get("jobs", []):
			if str((job as Dictionary).get("id", "")) == job_id:
				return str((job as Dictionary).get("story_id", ""))
	return ""


static func _pay_accepted_application(store: NetStore, wallet: WalletState, state: Dictionary, session: Dictionary, _candidate: Dictionary) -> void:
	if session.is_empty() or wallet == null:
		return
	var application_id := str(session.get("application_id", ""))
	var session_id := str(session.get("id", ""))
	if not wallet.translator_application_stakes.has(application_id):
		return
	if not wallet.commit_translator_application_to_review_pool(application_id, session_id):
		return
	var report: Dictionary = session.get("report", {})
	var staked: Array = session.get("staked_reviewer_ids", [])
	var outcomes: Dictionary = report.get("outcomes", {})
	var language := str(session.get("target_language", ""))
	var current_reviewer_id := str(store.translator_reviewer_status(language).get("id", "native_current"))
	var reviewer_balances: Dictionary = state.get("reviewer_balances", {})
	var treasury_gain := 0.0
	for reviewer_id_value in staked:
		var reviewer_id := str(reviewer_id_value)
		var outcome: Dictionary = outcomes.get(reviewer_id, {})
		var valid := bool(outcome.get("valid", false))
		var reward := float(report.get("share_each_leaf", 0.0)) if valid else 0.0
		if reviewer_id == current_reviewer_id:
			wallet.settle_recruitment_review(session_id, reviewer_id, valid, reward, str(outcome.get("reason", "")))
			if not valid:
				treasury_gain += float(TYPES.REVIEWER_STAKE_INK)
		else:
			if reward > 0.0:
				var funded := wallet.consume_recruitment_pool(session_id, reward)
				reviewer_balances[reviewer_id] = float(reviewer_balances.get(reviewer_id, 0.0)) + funded
			if not valid:
				var forfeits: Dictionary = state.get("reviewer_forfeits", {})
				forfeits[reviewer_id] = int(forfeits.get(reviewer_id, 0)) + 1
				state["reviewer_forfeits"] = forfeits
	state["reviewer_balances"] = reviewer_balances
	var pool_remainder := wallet.settle_recruitment_pool_base(session_id)
	treasury_gain += pool_remainder
	state["treasury_leaf"] = float(state.get("treasury_leaf", 0.0)) + treasury_gain


static func _refund_rejected_application(store: NetStore, wallet: WalletState, state: Dictionary, session: Dictionary) -> void:
	if session.is_empty() or wallet == null:
		return
	var application_id := str(session.get("application_id", ""))
	wallet.refund_translator_application(application_id, "reject")
	var session_id := str(session.get("id", ""))
	var current_reviewer_id := str(store.translator_reviewer_status(str(session.get("target_language", ""))).get("id", "native_current"))
	for reviewer_id_value in session.get("staked_reviewer_ids", []):
		if str(reviewer_id_value) != current_reviewer_id:
			continue
		wallet.release_recruitment_review_stake(session_id, current_reviewer_id, "Hồ sơ không được chọn · hoàn cọc", "Tác giả không chọn ứng viên này; cọc 1 INK đánh giá được hoàn đủ về số dư khả dụng.")
	state["treasury_leaf"] = float(state.get("treasury_leaf", 0.0))


static func _waitlist_other_applicants(store: NetStore, _author: String, state: Dictionary, accepted: Dictionary) -> int:
	var now := int(Time.get_unix_time_from_system())
	var accepted_id := str(accepted.get("id", ""))
	var language := str(accepted.get("target_language", ""))
	var story_id := str(accepted.get("story_id", ""))
	if language.is_empty() or story_id.is_empty():
		return 0
	var until := now + TYPES.WAITLIST_SECONDS
	var moved := 0
	for session in state.get("sessions", {}).values():
		var application_id := str(session.get("application_id", ""))
		if application_id == accepted_id:
			continue
		if str(session.get("status", "")) != TYPES.SESSION_WAITING_AUTHOR:
			continue
		if str(session.get("target_language", "")) != language:
			continue
		if _session_story_id(session, store) != story_id:
			continue
		session["status"] = TYPES.SESSION_WAITLISTED
		session["waitlisted_at"] = now
		session["waitlist_until"] = until
		session["waitlist_reason"] = "Ngôn ngữ %s của tác phẩm đã có dịch giả được chấp nhận." % MARKET.language_short(language)
		session["waitlist_deposit_ink"] = TYPES.CANDIDATE_STAKE_INK
		session["preserved_report"] = (session.get("report", {}) as Dictionary).duplicate(true)
		moved += 1
		var application := _hiring_application(store, application_id)
		if not application.is_empty():
			application["status"] = TYPES.SESSION_WAITLISTED
			application["stake_locked"] = true
			application["waitlist_until"] = until
			application["waitlist_reason"] = str(session.get("waitlist_reason", ""))
	return moved


static func process_waitlist(store: NetStore, wallet: WalletState) -> Array:
	var state := ensure(store)
	var expired: Array = []
	var changed := false
	var now := int(Time.get_unix_time_from_system())
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) not in [TYPES.SESSION_WAITLISTED, TYPES.SESSION_WAITING_AUTHOR]:
			continue
		var until := int(session.get("waitlist_until", 0))
		if until <= 0:
			# Hồ sơ cũ chưa có mốc hàng chờ: bắt đầu đếm đủ 30 ngày thay vì
			# xóa oan ngay lần quét đầu tiên.
			session["waitlist_until"] = now + TYPES.WAITLIST_SECONDS
			session["waitlisted_at"] = now
			changed = true
			continue
		if now < until:
			continue
		var application_id := str(session.get("application_id", ""))
		session["status"] = TYPES.SESSION_EXPIRED
		session["expired_at"] = now
		var refunded := false
		if wallet != null:
			refunded = wallet.refund_translator_application(application_id, "waitlist")
		session["expired_refunded"] = refunded
		session["refund_ink"] = TYPES.CANDIDATE_STAKE_INK if refunded else 0.0
		var application := _hiring_application(store, application_id)
		if not application.is_empty():
			application["status"] = TYPES.SESSION_EXPIRED
			application["stake_locked"] = false
			application["deposit_refunded"] = refunded
			application["refund_ink"] = session["refund_ink"]
			application["expired_at"] = now
		expired.append({
			"application_id": application_id, "session_id": str(session.get("id", "")),
			"refunded": refunded, "refund_ink": float(session.get("refund_ink", 0.0)),
			"demo": bool(session.get("demo", false))
		})
		changed = true
	if changed:
		_save(store, state)
	return expired


static func session_for_application(store: NetStore, application_id: String) -> Dictionary:
	var state := ensure(store)
	return _session_by_application(state, application_id).duplicate(true)


static func waitlist_days_left(session: Dictionary) -> int:
	var until := int(session.get("waitlist_until", 0))
	return int(ceil(maxf(0.0, float(until - int(Time.get_unix_time_from_system()))) / 86400.0))


static func expire_waitlists_now(store: NetStore) -> int:
	var state := ensure(store)
	var touched := 0
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) not in [TYPES.SESSION_WAITLISTED, TYPES.SESSION_WAITING_AUTHOR]:
			continue
		session["waitlist_until"] = int(Time.get_unix_time_from_system()) - 1
		touched += 1
	if touched > 0:
		_save(store, state)
	return touched


static func accepted_language_keys(store: NetStore, author: String) -> Dictionary:
	var out: Dictionary = {}
	for session in ensure(store, author).get("sessions", {}).values():
		if str(session.get("status", "")) != TYPES.SESSION_ACCEPTED:
			continue
		var story_id := _session_story_id(session, store)
		var language := str(session.get("target_language", ""))
		if not story_id.is_empty() and not language.is_empty():
			out["%s|%s" % [story_id, language]] = true
	return out

static func _grant_translator_project(store: NetStore, candidate: Dictionary) -> void:
	var application := _hiring_application(store, str(candidate.get("id", "")))
	if bool(application.get("demo", false)):
		return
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
			"author_pct": float(candidate.get("author_pct", 60.0)),
			"translator_pct": float(candidate.get("translator_pct", 30.0)),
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
## Hồ sơ chỉ được quyết định khi đã chốt phiên đánh giá, hoặc còn hạn 30 ngày
# trong hàng chờ. Hồ sơ quá hạn luôn bị loại để không chọn nhầm người đã được
# hoàn cọc.
static func _decidable(candidate: Dictionary) -> bool:
	var status := str(candidate.get("status", ""))
	if status not in [TYPES.SESSION_WAITING_AUTHOR, TYPES.SESSION_WAITLISTED]:
		return false
	var until := int(candidate.get("waitlist_until", 0))
	return until <= 0 or int(Time.get_unix_time_from_system()) < until


static func waitlist_expired(session: Dictionary) -> bool:
	if str(session.get("status", "")) not in [TYPES.SESSION_WAITING_AUTHOR, TYPES.SESSION_WAITLISTED]:
		return false
	var until := int(session.get("waitlist_until", 0))
	return until > 0 and int(Time.get_unix_time_from_system()) >= until


## Chặn tự chọn chính mình: so bút danh và mã tài khoản ứng viên với tác giả.
static func _candidate_is_self(store: NetStore, author: String, candidate: Dictionary) -> bool:
	var author_name := str(author).strip_edges()
	var pen := str(candidate.get("pen_name", "")).strip_edges()
	if not pen.is_empty() and not author_name.is_empty() and pen == author_name:
		return true
	var applicant_id := str(candidate.get("applicant_account_id", candidate.get("translator_id", ""))).strip_edges()
	if store == null:
		return false
	if applicant_id.is_empty():
		applicant_id = str(store.author_account_id(pen))
	if applicant_id.is_empty():
		return false
	var author_id := str(store.author_account_id(author_name))
	return not author_id.is_empty() and applicant_id == author_id


static func _accepted_pair_session(state: Dictionary, store: NetStore, story_id: String, language: String, except_application_id: String) -> Dictionary:
	for session in state.get("sessions", {}).values():
		if str(session.get("status", "")) != TYPES.SESSION_ACCEPTED:
			continue
		if str(session.get("application_id", "")) == except_application_id:
			continue
		if str(session.get("contract_status", "")) == "TERMINATED_QUALITY_BREACH":
			continue
		if str(session.get("target_language", "")) != language:
			continue
		if _session_story_id(session, store) != story_id:
			continue
		return session
	return {}


## Xem trước khi chọn từ hàng chờ: không thay đổi dữ liệu. Trả về báo cáo đánh
# giá đã lưu để giao diện hiển thị lại nguyên vẹn.
static func waitlist_selection_preview(store: NetStore, author: String, application_id: String, wallet: WalletState = null) -> Dictionary:
	var candidate: Dictionary = {}
	for item in author_candidates(store, author):
		if str(item.get("id", "")) == application_id:
			candidate = item
			break
	if candidate.is_empty():
		return {"ok": false, "code": "not_found", "message": "Không tìm thấy hồ sơ ứng viên."}
	if not _decidable(candidate):
		if str(candidate.get("status", "")) in [TYPES.SESSION_WAITLISTED, TYPES.SESSION_EXPIRED]:
			return {"ok": false, "code": "expired", "message": "Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã được hoàn về số dư khả dụng."}
		return {"ok": false, "code": "not_ready", "message": "Hồ sơ chưa chốt phiên đánh giá nên chưa thể chọn."}
	if _candidate_is_self(store, author, candidate):
		return {"ok": false, "code": "self_translation", "message": "Không thể chọn chính bạn làm dịch giả cho tác phẩm của mình."}
	if not _accepted_session_for_language(store, author, candidate).is_empty():
		return {"ok": false, "code": "language_taken", "message": "Ngôn ngữ %s của tác phẩm đã có dịch giả được chấp nhận. Mỗi ngôn ngữ chỉ nhận 1 dịch giả." % TYPES.language_name(str(candidate.get("target_language", "")))}
	var application := _hiring_application(store, application_id)
	if not application.is_empty() and not bool(application.get("demo", false)):
		if not bool(application.get("cert_verified", true)):
			return {"ok": false, "code": "cert_missing", "message": "Chứng chỉ Dịch giả ACTIVE của ứng viên không còn khớp cặp ngôn ngữ. Hãy mở tin tuyển mới."}
	var deposit_held := true
	if wallet != null:
		deposit_held = bool(candidate.get("demo", false)) or wallet.translator_application_stakes.has(application_id)
	if not deposit_held:
		return {"ok": false, "code": "deposit_missing", "message": "Không tìm thấy 200 INK cọc của ứng viên trong ESCROW. Không thể chốt chọn."}
	var report: Dictionary = (candidate.get("report", {}) as Dictionary).duplicate(true)
	report.erase("outcomes")
	var from_waitlist := str(candidate.get("status", "")) == TYPES.SESSION_WAITLISTED
	return {
		"ok": true, "code": "ready",
		"message": "Có thể chọn dịch giả từ hàng chờ." if from_waitlist else "Có thể chấp nhận hồ sơ đã chốt đánh giá.",
		"candidate": candidate,
		"from_waitlist": from_waitlist,
		"preserved_report": report,
		"deposit_ink": TYPES.CANDIDATE_STAKE_INK,
		"deposit_state": "held",
		"language": str(candidate.get("target_language", "")),
		"language_name": TYPES.language_name(str(candidate.get("target_language", ""))),
		"story_id": str(candidate.get("story_id", ""))
	}


## Chọn đúng 1 dịch giả từ hàng chờ cho tác phẩm + ngôn ngữ. Cọc 200 INK đã nằm
# trong ESCROW từ lúc nộp bài nên chỉ chốt trừ một lần; không trừ thêm ví tác
# giả và không in thêm INK.
static func select_waitlisted(store: NetStore, author: String, application_id: String, wallet: WalletState = null, note: String = "") -> Dictionary:
	var preview := waitlist_selection_preview(store, author, application_id, wallet)
	if not bool(preview.get("ok", false)):
		return preview
	if not bool(preview.get("from_waitlist", false)):
		return {"ok": false, "code": "not_waitlisted", "message": "Hồ sơ này không nằm trong hàng chờ; hãy dùng nút chấp nhận thường."}
	var decision_note := note.strip_edges()
	if decision_note.is_empty():
		decision_note = "Chọn từ hàng chờ 30 ngày sau khi giữ nguyên kết quả đánh giá."
	var result := author_decision(store, author, application_id, true, decision_note, wallet)
	if bool(result.get("ok", false)):
		result["from_waitlist"] = true
		result["preserved_report"] = preview.get("preserved_report", {})
		result["deposit_ink"] = TYPES.CANDIDATE_STAKE_INK
	return result


## Tin tuyển đang mở (mới nhất) cho đúng cặp tác phẩm + ngôn ngữ.
static func open_job_for(store: NetStore, author: String, story_id: String, language: String) -> Dictionary:
	var hub := AUTHOR_STATE.ensure(store, author)
	var best: Dictionary = {}
	var best_epoch := -1
	for job in hub.get("jobs", []):
		if str(job.get("status", "")) != AUTHOR_TYPES.JOB_OPEN:
			continue
		if str(job.get("story_id", "")) != story_id or str(job.get("target_language", "")) != language:
			continue
		var epoch := int(job.get("created_at_epoch", 0))
		if best.is_empty() or epoch > best_epoch:
			best = job
			best_epoch = epoch
	return best


## Tin tuyển đã từng nhận hồ sơ nào chưa. Tin vừa đăng mà chưa ai nộp là
# trạng thái "đang tuyển", không phải hàng chờ đã hết.
static func _job_has_any_application(store: NetStore, job_id: String) -> bool:
	if job_id.is_empty():
		return true
	for application in store.translator.get("hiring_applications", []):
		if str(application.get("post_id", application.get("job_id", ""))) == job_id:
			return true
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	for session in state.get("sessions", {}).values():
		if str(session.get("job_id", "")) == job_id:
			return true
	return false


## Trạng thái hàng chờ của đúng tác phẩm + ngôn ngữ. Không còn ứng viên nào để
# chọn (kể cả hồ sơ đang chấm), chưa có dịch giả được nhận và không còn tin
# tuyển mới nào đang chờ hồ sơ thì bắt buộc đăng tin tuyển mới.
static func waitlist_summary(store: NetStore, author: String, story_id: String, language: String) -> Dictionary:
	var available: Array = []
	var reviewing := 0
	var expired := 0
	var accepted: Dictionary = {}
	for item in author_candidates(store, author):
		if str(item.get("story_id", "")) != story_id:
			continue
		if str(item.get("target_language", "")) != language:
			continue
		var status := str(item.get("status", ""))
		if status == TYPES.SESSION_ACCEPTED:
			accepted = item
		elif status == TYPES.SESSION_WAITLISTED:
			if _decidable(item):
				available.append(item)
			else:
				expired += 1
		elif status == TYPES.SESSION_WAITING_AUTHOR:
			available.append(item)
		elif status == TYPES.SESSION_REVIEWING:
			reviewing += 1
		elif status == TYPES.SESSION_EXPIRED:
			expired += 1
	var has_accepted := not accepted.is_empty()
	var open_job := open_job_for(store, author, story_id, language)
	var open_job_id := str(open_job.get("id", ""))
	var recruiting := not has_accepted and available.is_empty() and reviewing == 0 and not open_job_id.is_empty() and not _job_has_any_application(store, open_job_id)
	var requires_new := not has_accepted and available.is_empty() and reviewing == 0 and not recruiting
	var message := ""
	if has_accepted:
		message = "Ngôn ngữ %s đã có dịch giả." % TYPES.language_name(language)
	elif recruiting:
		message = "Tin tuyển %s đang mở — chờ ứng viên nộp bài test." % TYPES.language_name(language)
	elif requires_new:
		message = "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."
	return {
		"story_id": story_id, "language": language, "language_name": TYPES.language_name(language),
		"candidates": available, "waitlist_count": available.size(),
		"reviewing_count": reviewing, "expired_count": expired,
		"accepted": accepted, "has_accepted": has_accepted, "recruiting": recruiting,
		"open_job_id": open_job_id, "requires_new_job": requires_new, "message": message
	}


## Các cặp đã đăng tin tuyển mới nhưng chưa nhận hồ sơ nào: đang tuyển, không
# được đòi đăng thêm tin trùng.
static func recruiting_pairs(store: NetStore, author: String) -> Array:
	var seen := {}
	var pairs: Array = []
	var hub := AUTHOR_STATE.ensure(store, author)
	for job in hub.get("jobs", []):
		var story_id := str(job.get("story_id", ""))
		var job_language := str(job.get("target_language", ""))
		if story_id.is_empty() or job_language.is_empty():
			continue
		var key := "%s|%s" % [story_id, job_language]
		if seen.has(key):
			continue
		seen[key] = true
		var summary := waitlist_summary(store, author, story_id, job_language)
		if bool(summary.get("recruiting", false)):
			summary["story_title"] = str(job.get("story_title", ""))
			pairs.append(summary)
	return pairs


## Mọi cặp tác phẩm + ngôn ngữ của tác giả đang thực sự cần tin tuyển mới.
static func queue_gaps(store: NetStore, author: String) -> Array:
	var seen := {}
	var pairs: Array = []
	var hub := AUTHOR_STATE.ensure(store, author)
	for job in hub.get("jobs", []):
		var job_story := str(job.get("story_id", ""))
		var job_language := str(job.get("target_language", ""))
		if job_story.is_empty() or job_language.is_empty():
			continue
		var job_key := "%s|%s" % [job_story, job_language]
		if seen.has(job_key):
			continue
		seen[job_key] = true
		var summary := waitlist_summary(store, author, job_story, job_language)
		if bool(summary.get("requires_new_job", false)):
			summary["story_title"] = str(job.get("story_title", ""))
			pairs.append(summary)
	for item in author_candidates(store, author):
		var story_id := str(item.get("story_id", ""))
		var language := str(item.get("target_language", ""))
		if story_id.is_empty() or language.is_empty():
			continue
		var key := "%s|%s" % [story_id, language]
		if seen.has(key):
			continue
		seen[key] = true
		var summary2 := waitlist_summary(store, author, story_id, language)
		if bool(summary2.get("requires_new_job", false)):
			summary2["story_title"] = str(item.get("story_title", ""))
			pairs.append(summary2)
	return pairs
