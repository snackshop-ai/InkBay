class_name ReportCenterState
extends RefCounted

signal changed

const SAVE_PATH := "user://report_center.json"

var store: Variant
var wallet: Variant
var rank: ModeratorRankState
var moderator_cert: ModeratorCertState
var current_user_id := "reader_demo"
var cases: Array = []
var last_result: Dictionary = {}
var seed_version := 0
var accepting_shifts := true
var ledger: Array = []
var persist_enabled := true


## Trạng thái sạch dùng riêng cho bài kiểm thử: không đọc/ghi user://report_center.json
# và không đụng tới hồ sơ tố cáo đang mở của người dùng.
func new_for_test(p_store: Variant, p_wallet: Variant, p_user_id: String = "reader_demo") -> void:
	store = p_store
	wallet = p_wallet
	current_user_id = p_user_id
	cases = []
	last_result = {}
	ledger = []
	accepting_shifts = true
	seed_version = -1
	persist_enabled = false


func initialize(p_store: Variant, p_wallet: Variant, p_user_id: String = "reader_demo") -> void:
	store = p_store
	wallet = p_wallet
	current_user_id = p_user_id
	_load()
	if seed_version != ReportCenterData.SEED_VERSION:
		_reseed()
		seed_version = ReportCenterData.SEED_VERSION
	_migrate_store_reports()
	_save()


func set_current_user(user_id: String) -> void:
	current_user_id = user_id
	if rank != null:
		rank.set_user(user_id)


func set_rank_state(p_rank: ModeratorRankState) -> void:
	rank = p_rank
	if rank != null:
		rank.set_user(current_user_id)


func set_moderator_cert(state: ModeratorCertState) -> void:
	moderator_cert = state


func cert_lock_reason() -> String:
	if moderator_cert == null:
		return ""
	if moderator_cert.status() == ModeratorCertTypes.STATUS_NONE:
		return "Chưa có Chứng chỉ Kiểm duyệt viên. Thi bài cấp chứng chỉ (45/30/25) để mở quyền nhận ca kiểm duyệt."
	if moderator_cert.status() == ModeratorCertTypes.STATUS_SUSPENDED:
		return "Chứng chỉ kiểm duyệt đang SUSPENDED. Không nhận ca mới cho đến khi được phục hồi."
	return ""


func has_moderator_cert() -> bool:
	return moderator_cert != null and moderator_cert.has_active_cert()


func sync_from_store() -> void:
	_migrate_store_reports()
	_save()


# ---------------------------------------------------------------- hồ sơ & quyền

func profile(user_id: String = "") -> Dictionary:
	var target := current_user_id if user_id.is_empty() else user_id
	return ReportCenterData.profile(target)


func current_name() -> String:
	return str(profile().get("name", "Độc giả"))


func current_tier() -> int:
	if rank != null:
		return rank.tier()
	return int(profile().get("tier", 1))


func accuracy_percent() -> int:
	if rank != null:
		return rank.accuracy_percent()
	return int(round(float(profile().get("accuracy", 0.0)) * 100.0))


func completed_votes() -> int:
	if rank != null:
		return rank.total_resolved()
	return int(profile().get("votes", 0))


func has_author_badge() -> bool:
	if store != null and store.has_method("has_author_badge_flag"):
		return bool(store.has_author_badge_flag())
	return bool(profile().get("author", false))


func has_translator_badge() -> bool:
	if store != null and store.has_method("has_translator_badge_flag"):
		return bool(store.has_translator_badge_flag())
	return bool(profile().get("translator", false))


func badge_lock_reason() -> String:
	if has_author_badge():
		return "Huy hiệu Tác giả Xác thực: tác giả không thể tham gia kiểm duyệt để tránh xung đột lợi ích."
	if has_translator_badge():
		return "Huy hiệu Dịch giả: dịch giả không thể tham gia kiểm duyệt để tránh xung đột lợi ích."
	return ""


func can_moderate() -> bool:
	if not badge_lock_reason().is_empty():
		return false
	if not cert_lock_reason().is_empty():
		return false
	if rank != null and not rank.can_moderate():
		return false
	return true


func moderation_lock_reason() -> String:
	var role_reason := badge_lock_reason()
	if not role_reason.is_empty():
		return role_reason
	var cert_reason := cert_lock_reason()
	if not cert_reason.is_empty():
		return cert_reason
	if rank != null:
		var rank_status := rank.status()
		if rank_status == ModeratorRankTypes.STATUS_LOCKED_CONFLICT or rank_status == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
			return rank.lock_reason()
	return ""


func moderation_notice() -> String:
	var lock_reason := moderation_lock_reason()
	if not lock_reason.is_empty():
		return lock_reason
	if rank != null and rank.is_paused():
		return rank.lock_reason()
	return ""


func moderation_status() -> String:
	if rank != null:
		return rank.status()
	if not badge_lock_reason().is_empty():
		return ModeratorRankTypes.STATUS_INELIGIBLE_ROLE
	return ModeratorRankTypes.STATUS_ACTIVE


func rank_public_code(case_id: String) -> String:
	if rank != null:
		return rank.public_code(case_id)
	return ModeratorRankEngine.session_code(case_id, current_user_id, current_tier())


func accepting() -> bool:
	if not can_moderate():
		return false
	if rank != null:
		return rank.accepting()
	return accepting_shifts


func set_accepting_shifts(value: bool) -> Dictionary:
	if rank != null:
		var result := rank.set_accepting(value)
		accepting_shifts = rank.accepting()
		changed.emit()
		return result
	accepting_shifts = value
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã %s nhận ca kiểm duyệt mới." % ("bật" if value else "tắt")}


func convert_moderator_role(role: String) -> Dictionary:
	if rank == null:
		return {"ok": false, "message": "Chưa khởi tạo hồ sơ kiểm duyệt."}
	var result := rank.convert_role(role)
	_save()
	changed.emit()
	return result


func convert_moderator_role_for(user_id: String, role: String) -> Dictionary:
	if rank == null:
		return {"ok": false, "message": "Chưa khởi tạo hồ sơ kiểm duyệt."}
	var result := rank.convert_role_for(user_id, role)
	_save()
	changed.emit()
	return result


func moderator_profile_for(user_id: String) -> Dictionary:
	if rank == null:
		return {}
	var profile := rank.profile_for(user_id)
	var status_value := rank.status_for(user_id)
	return {
		"user_id": user_id,
		"status": status_value,
		"tier": int(profile.get("tier", 1)),
		"conflict_role": str(profile.get("conflict_role", "")),
		"open_assignments": (profile.get("assignments", {}) as Dictionary).size(),
		"label": rank.lock_reason_for(user_id) if status_value == ModeratorRankTypes.STATUS_LOCKED_CONFLICT else ModeratorRankTypes.status_label(status_value),
	}


# ---------------------------------------------------------------- ví

func wallet_available() -> float:
	if wallet == null:
		return 0.0
	return float(wallet.available_leaf)


func wallet_locked() -> float:
	if wallet == null:
		return 0.0
	return float(wallet.report_deposit_locked_leaf) + float(wallet.moderation_stake_locked_leaf) + float(wallet.appeal_deposit_locked_leaf)


# ---------------------------------------------------------------- truy vấn vụ việc

func get_case(case_id: String) -> Dictionary:
	for case_data in cases:
		if typeof(case_data) == TYPE_DICTIONARY and str(case_data.get("id", "")) == case_id:
			return case_data
	return {}


func case_for(story_id: String, reason: String) -> Dictionary:
	return _find_case(story_id, reason)


func open_count() -> int:
	var count := 0
	for case_data in cases:
		if not ReportCenterTypes.is_resolved(case_data):
			count += 1
	return count


func collecting_count() -> int:
	var count := 0
	for case_data in cases:
		if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
			count += 1
	return count


func l1_count() -> int:
	var count := 0
	for case_data in cases:
		if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
			count += 1
	return count


func appeal_count() -> int:
	var count := 0
	for case_data in cases:
		var stage := case_stage(case_data)
		if stage == ReportCenterTypes.STAGE_APPEAL or stage == ReportCenterTypes.STAGE_REVIEW:
			count += 1
	return count


func case_stage(case_data: Dictionary) -> String:
	return ReportCenterTypes.stage_of(case_data)


func stage_tier(stage: String) -> int:
	if stage == ReportCenterTypes.STAGE_L1:
		return 1
	if stage == ReportCenterTypes.STAGE_REVIEW:
		return 2
	return 0


func l1_of(case_data: Dictionary) -> Dictionary:
	var raw: Variant = case_data.get("l1", {})
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return {"opened_at": 0, "deadline": 0, "votes": [], "result": "", "consensus_permille": 0, "extension_count": 0}


func appeal_of(case_data: Dictionary) -> Dictionary:
	var raw: Variant = case_data.get("appeal", {})
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return ReportCenterData._empty_appeal()


func l1_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	for vote in l1_of(case_data).get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


func review_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	for vote in appeal_of(case_data).get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


func all_votes(case_data: Dictionary) -> Array:
	var out: Array = l1_votes(case_data)
	out.append_array(review_votes(case_data))
	return out


func reporter_count(case_data: Dictionary, valid_only: bool = true) -> int:
	return ReportCenterEngine.distinct_reader_count(case_data.get("reporters", []), valid_only)


func collection_progress(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.window_progress(reporter_count(case_data, true), int(case_data.get("window_started_at", 0)), _now())


func consensus(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.consensus(l1_votes(case_data))


func consensus_percent(case_data: Dictionary) -> int:
	return int(round(float(consensus(case_data).get("ratio_permille", 0)) / 10.0))


func approval(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.approval(l1_votes(case_data))


func approval_percent(case_data: Dictionary) -> int:
	return int(round(float(approval(case_data).get("ratio_permille", 0)) / 10.0))


func funnel_state(case_data: Dictionary) -> Dictionary:
	var l1 := l1_of(case_data)
	var votes := l1_votes(case_data)
	var gate := approval(case_data)
	return ReportCenterEngine.funnel_tick(
		votes.size(),
		ReportCenterEngine.funnel_extension_count(l1),
		int(l1.get("deadline", 0)),
		_now(),
		bool(gate.get("met", false))
	)


func review_outcome(case_data: Dictionary) -> Dictionary:
	var fallback := str(l1_of(case_data).get("result", ""))
	if fallback != ReportCenterTypes.VERDICT_VIOLATION and fallback != ReportCenterTypes.VERDICT_CLEAN:
		fallback = ReportCenterTypes.VERDICT_VIOLATION
	return ReportCenterEngine.review_outcome(review_votes(case_data), fallback)


func status_label(case_data: Dictionary) -> String:
	var status := str(case_data.get("status", ReportCenterTypes.STATUS_COLLECTING))
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		return "%s · %d/%d độc giả" % [status, reporter_count(case_data, true), ReportCenterTypes.REPORT_THRESHOLD]
	return status


func status_tone_key(case_data: Dictionary) -> String:
	var status := str(case_data.get("status", ""))
	if status == ReportCenterTypes.STATUS_VIOLATION:
		return "violation"
	if status == ReportCenterTypes.STATUS_CLEAN:
		return "clean"
	if status == ReportCenterTypes.STATUS_EXPIRED or status == ReportCenterTypes.STATUS_DISMISSED:
		return "expired"
	if status == ReportCenterTypes.STATUS_APPEAL_REVIEW or status == ReportCenterTypes.STATUS_L1_APPROVED:
		return "appeal"
	return "review"


func has_reported(case_id: String, user_id: String = "") -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return false
	var target := current_user_id if user_id.is_empty() else user_id
	return _has_reporter(case_data, target)


func has_voted(case_id: String, user_id: String = "") -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return false
	var target := current_user_id if user_id.is_empty() else user_id
	for vote in all_votes(case_data):
		if str(vote.get("user_id", "")) == target:
			return true
	return false


func my_vote(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {}
	return my_vote_in(case_data)


func my_vote_in(case_data: Dictionary) -> Dictionary:
	for vote in all_votes(case_data):
		if str(vote.get("user_id", "")) == current_user_id:
			return vote
	return {}


func is_author_of(case_data: Dictionary) -> bool:
	var author_id := str(case_data.get("author_user_id", ""))
	if not author_id.is_empty():
		return author_id == current_user_id
	return false


func ledger_rows() -> Array:
	var out: Array = ledger.duplicate(true)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("at", 0)) > int(b.get("at", 0))
	)
	return out


func filter_cases(status_filter: String, reason_filter: String) -> Array:
	var rows: Array = []
	for case_data in cases:
		if status_filter != "Tất cả" and str(case_data.get("status", "")) != status_filter:
			continue
		if reason_filter != "Tất cả" and str(case_data.get("reason", "")) != reason_filter:
			continue
		rows.append(case_data)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _sort_deadline(a) < _sort_deadline(b)
	)
	return rows


func countdown_text(case_data: Dictionary) -> String:
	var now := _now()
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_DONE:
		if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
			return "Đã hoàn 20 INK cho từng người gửi"
		if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED:
			return "Đã gỡ vụ · hoàn cọc tố cáo và cọc kiểm duyệt"
		var final: Dictionary = case_data.get("final", {})
		return "Đã chốt %s" % _date_text(int(final.get("at", 0)))
	if stage == ReportCenterTypes.STAGE_COLLECT:
		var progress := collection_progress(case_data)
		return "Còn %s · %d/%d độc giả trong 30 ngày" % [_duration(int(progress.get("remaining_seconds", 0))), int(progress.get("count", 0)), ReportCenterTypes.REPORT_THRESHOLD]
	if stage == ReportCenterTypes.STAGE_L1:
		var l1 := l1_of(case_data)
		var funnel := funnel_state(case_data)
		var extension_count := int(funnel.get("extension_count", 0))
		var round_text := "vòng chính" if extension_count == 0 else "gia hạn %d/%d" % [extension_count, ReportCenterTypes.FUNNEL_MAX_EXTENSIONS]
		return "Còn %s · %s · %d/%d phiếu · đồng thuận %d%% (cần ≥90%%)" % [
			_duration(maxi(0, int(l1.get("deadline", 0)) - now)),
			round_text,
			l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			approval_percent(case_data)
		]
	if stage == ReportCenterTypes.STAGE_APPEAL:
		var appeal := appeal_of(case_data)
		return "Tác giả còn %s để khiếu nại · cọc 100 INK" % _duration(maxi(0, int(appeal.get("deadline", 0)) - now))
	var appeal2 := appeal_of(case_data)
	var assigned: Array = appeal2.get("reviewer_ids", [])
	return "Hạn xét lại: %s · %d/%d phiếu" % [_duration(maxi(0, int(appeal2.get("deadline", 0)) - now)), review_votes(case_data).size(), assigned.size()]


func deposit_days_left(case_data: Dictionary) -> int:
	var due_at := int(case_data.get("deposit_due_at", 0))
	if due_at <= 0:
		return 0
	return maxi(0, int(float(due_at - _now()) / 86400.0))


# ---------------------------------------------------------------- ca kiểm duyệt

func _reviewer_assigned(case_data: Dictionary, user_id: String) -> bool:
	var appeal := appeal_of(case_data)
	for reviewer_id in appeal.get("reviewer_ids", []):
		if str(reviewer_id) == user_id:
			return true
	return false


func can_vote_case(case_id: String) -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
		return false
	var eligibility := ReportCenterEngine.can_vote(_engine_user(), case_data, all_votes(case_data))
	if not bool(eligibility.get("ok", false)):
		return false
	var finalizing := rank != null and rank.has_open_assignment(case_id)
	if not finalizing:
		if not can_moderate() or not accepting():
			return false
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_L1:
		if _l1_ready_to_close(case_data):
			return false
		return finalizing or current_tier() == 1
	if stage == ReportCenterTypes.STAGE_REVIEW:
		return _reviewer_assigned(case_data, current_user_id)
	return false


func _engine_user() -> Dictionary:
	return {
		"id": current_user_id,
		"hasAuthorBadge": has_author_badge(),
		"hasTranslatorBadge": has_translator_badge()
	}


func _l1_ready_to_close(case_data: Dictionary) -> bool:
	if l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES:
		return false
	return bool(approval(case_data).get("met", false))


func can_finish_assignment(case_id: String) -> bool:
	return rank != null and rank.has_open_assignment(case_id)


func open_assignment_cases() -> Array:
	var out: Array = []
	if rank == null:
		return out
	for case_id_value in rank.open_assignment_ids():
		var case_data := get_case(str(case_id_value))
		if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
			continue
		if not my_vote_in(case_data).is_empty():
			continue
		out.append(case_data)
	return out


func my_shift_cases() -> Array:
	var out: Array = []
	if not can_moderate() or not accepting():
		return out
	var seen := {}
	for case_data in open_assignment_cases():
		seen[str(case_data.get("id", ""))] = true
		out.append(case_data)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		var case_id := str(case_data.get("id", ""))
		if seen.has(case_id) or ReportCenterTypes.is_resolved(case_data):
			continue
		if _has_reporter(case_data, current_user_id) or not my_vote_in(case_data).is_empty():
			continue
		var stage := case_stage(case_data)
		var eligible := false
		if stage == ReportCenterTypes.STAGE_L1 and current_tier() == 1:
			eligible = not _l1_ready_to_close(case_data)
		elif stage == ReportCenterTypes.STAGE_REVIEW:
			eligible = _reviewer_assigned(case_data, current_user_id)
		if eligible:
			out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _stage_deadline(a) < _stage_deadline(b)
	)
	_register_shift_assignments(out)
	return out


func _register_shift_assignments(rows: Array) -> void:
	if rank == null:
		return
	for case_data in rows:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		var stage := case_stage(case_data)
		var tier := current_tier()
		if stage == ReportCenterTypes.STAGE_L1:
			tier = 1
		var deadline := _stage_deadline(case_data)
		if deadline <= 0:
			deadline = _now() + 86400
		rank.register_assignment(str(case_data.get("id", "")), tier, deadline)


func my_active_votes() -> Array:
	var out: Array = []
	for case_data in cases:
		if ReportCenterTypes.is_resolved(case_data):
			continue
		if not my_vote_in(case_data).is_empty():
			out.append(case_data)
	return out


func my_report_cases() -> Array:
	var out: Array = []
	for case_data in cases:
		if _has_reporter(case_data, current_user_id):
			out.append(case_data)
	return out


# ---------------------------------------------------------------- gửi tố cáo

func submit_report(story: Dictionary, reason: String, evidence: String, chapters: String, scope: String, user_name: String = "Độc giả", source: String = "") -> Dictionary:
	if store == null or wallet == null or story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện để gửi tố cáo."}
	var reason_code := StoryOriginEngine.normalize_reason(reason)
	if reason_code.is_empty():
		return {"ok": false, "message": "Chọn nhóm lỗi hợp lệ."}
	var story_origin := StoryOriginEngine.origin_of_story(story)
	if not StoryOriginEngine.reason_allowed(story_origin, reason_code):
		return {"ok": false, "message": StoryOriginEngine.blocked_reason_text(story_origin, reason_code)}
	var reason_label := StoryOriginEngine.reason_filter_label(reason_code)
	var clean_evidence := evidence.strip_edges()
	if clean_evidence.length() < 12:
		return {"ok": false, "message": "Bằng chứng cần ít nhất 12 ký tự để hội đồng đối chiếu."}
	if reason_code == StoryOriginEngine.REASON_FAKE_SOURCE and clean_evidence.length() < 30:
		return {"ok": false, "message": "Tố cáo khai man nguồn cần bằng chứng cụ thể (ít nhất 30 ký tự) để đối chiếu chủ sở hữu Web2."}
	var clean_chapters := chapters.strip_edges()
	if scope == "chapter" and clean_chapters.is_empty():
		return {"ok": false, "message": "Chọn chương cụ thể cần tố cáo."}
	var story_id := str(story.get("id", ""))
	var case_data := _find_case(story_id, reason_code)
	if not case_data.is_empty() and ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc này đã có kết luận cuối cùng; không thể gửi thêm tố cáo cùng nhóm lỗi."}
	if not case_data.is_empty() and _has_reporter(case_data, current_user_id):
		return {"ok": false, "message": "Bạn đã có một suất tố cáo cho vụ việc này. Mỗi tài khoản chỉ một lượt độc lập."}
	if not case_data.is_empty() and case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": false, "message": "Vụ việc đã đủ 5 độc giả và chuyển lên phễu 48h; không nhận thêm tố cáo."}
	if not case_data.is_empty() and _now() >= int(case_data.get("window_deadline", 0)):
		_expire_collection(case_data, _now())
		_save()
		changed.emit()
		return {"ok": false, "message": "Cửa sổ gom 30 ngày của vụ này đã đóng và cọc đã được hoàn cho người gửi trước đó."}
	var deposit := ReportCenterTypes.REPORT_DEPOSIT_INK
	if wallet_available() < deposit - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc tố cáo; số dư khả dụng không đủ. Hãy nạp thêm INK vào ví." % UiKit.token(deposit)}
	if case_data.is_empty():
		case_data = _new_case(story, reason_code, clean_evidence, clean_chapters, scope, source)
		cases.push_front(case_data)
	var case_id := str(case_data.get("id", ""))
	var lock: Dictionary = wallet.lock_report_deposit(deposit, "Cọc tố cáo · %s" % str(story.get("title", "Tác phẩm")), "Cọc 20 INK · cửa sổ gom 30 ngày, ngưỡng 5 độc giả.", case_id)
	if not bool(lock.get("ok", false)):
		return lock
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	case_data["reporters"].append({
		"user_id": current_user_id,
		"name": user_name,
		"valid": true,
		"deposit_ink": deposit,
		"locked": true,
		"settled": false,
		"refunded": false,
		"at": _now()
	})
	store.report(story_id, reason_label, {
		"deposit_leaf": deposit,
		"evidence": clean_evidence,
		"chapter_numbers": clean_chapters,
		"scope": scope,
		"reporter": user_name,
		"reporter_user_id": current_user_id,
		"report_center_case_id": case_id,
		"reason_code": reason_code,
		"reason_label": StoryOriginEngine.reason_label(reason_code),
		"status": "Đang gom tố cáo 30 ngày"
	})
	_append_ledger("report_deposit", "Khóa cọc tố cáo · %s" % str(story.get("title", "")), 0.0, case_id, "Đã khóa %s INK." % UiKit.token(deposit))
	var opened := _maybe_open_l1(case_data, _now())
	_save()
	changed.emit()
	var count := reporter_count(case_data, true)
	if opened:
		return {"ok": true, "message": "Đã đủ 5/5 độc giả · vụ việc mở phễu 48h. Cọc %s INK của bạn đang được giữ." % UiKit.token(deposit), "case": case_data}
	return {"ok": true, "message": "Đã gửi tố cáo · %d/%d độc giả · cọc %s INK đang giữ trong hạn 30 ngày." % [count, ReportCenterTypes.REPORT_THRESHOLD, UiKit.token(deposit)], "case": case_data}


# ---------------------------------------------------------------- xóa tác phẩm

## Tác giả xóa tác phẩm: hoàn trả 100% cọc của từng người tố cáo.
# Chỉ chuyển tiền đã khóa thật trong ví của chính tài khoản đang đăng nhập;
# cọc của người khác được ghi hoàn vào hồ sơ vụ việc và sổ cái của họ,
# không cộng vào ví hiện tại và không in thêm INK.
func refund_reporters_for_deleted_story(story_id: String, story_title: String = "", at: int = 0) -> Dictionary:
	var now := at if at > 0 else _now()
	var total := 0.0
	var credited := 0.0
	var reporter_count := 0
	var case_count := 0
	var appeal_refund := 0.0
	var entries: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		case_count += 1
		var case_id := str(case_data.get("id", ""))
		var title := story_title if not story_title.is_empty() else str(case_data.get("story_title", "Tác phẩm"))
		for raw in case_data.get("reporters", []):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var reporter: Dictionary = raw
			if bool(reporter.get("settled", false)) or bool(reporter.get("refunded", false)):
				continue
			var deposit := snappedf(float(reporter.get("deposit_ink", 0.0)), 0.01)
			if deposit <= 0.0:
				continue
			reporter["settled"] = true
			reporter["refunded"] = true
			reporter["refunded_at"] = now
			reporter["refund_ink"] = deposit
			reporter["refund_reason"] = "Tác phẩm bị tác giả xóa"
			total = snappedf(total + deposit, 0.01)
			reporter_count += 1
			var reporter_name := str(reporter.get("name", "Người tố cáo"))
			if str(reporter.get("user_id", "")) == current_user_id and wallet != null and wallet.has_method("release_report_deposit"):
				var release: Dictionary = wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo · %s" % title, "Tác phẩm bị tác giả xóa: hoàn 100% cọc tố cáo.", case_id)
				if bool(release.get("ok", false)):
					credited = snappedf(credited + deposit, 0.01)
			entries.append({"user_id": str(reporter.get("user_id", "")), "name": reporter_name, "deposit_ink": deposit})
			_append_ledger("report_refund", "Hoàn cọc tố cáo · %s" % title, deposit, case_id, "%s · tác phẩm đã xóa, hoàn 100%% cọc." % reporter_name)
		var appeal_raw: Variant = case_data.get("appeal", {})
		if typeof(appeal_raw) == TYPE_DICTIONARY:
			var appeal: Dictionary = appeal_raw
			if bool(appeal.get("deposit_paid", false)) and not bool(appeal.get("settled", false)):
				var appeal_ink := snappedf(float(appeal.get("deposit_ink", 0.0)), 0.01)
				appeal["settled"] = true
				appeal["settled_at"] = now
				appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
				appeal["note"] = "Tác phẩm đã bị tác giả xóa; hủy xét lại và hoàn cọc khiếu nại."
				if appeal_ink > 0.0 and str(appeal.get("payer_user_id", "")) == current_user_id and wallet != null and wallet.has_method("release_appeal_deposit"):
					var back: Dictionary = wallet.release_appeal_deposit(appeal_ink, "Hoàn cọc khiếu nại · %s" % title, "Tác phẩm đã bị xóa nên vụ xét lại đóng lại.", case_id)
					if bool(back.get("ok", false)):
						appeal_refund = snappedf(appeal_refund + appeal_ink, 0.01)
					_append_ledger("appeal_refund", "Hoàn cọc khiếu nại · %s" % title, appeal_ink, case_id, "Tác phẩm đã xóa; hoàn 100% cọc khiếu nại.")
		case_data["story_deleted_at"] = now
		case_data["story_deleted_by_author"] = true
		case_data["stage"] = ReportCenterTypes.STAGE_DONE
		case_data["status"] = "Tác phẩm đã xóa · đã hoàn cọc tố cáo"
		case_data["settled_at"] = now
		case_data["final"] = {"verdict": "", "at": now, "deleted": true}
		_append_ledger("story_deleted", "Tác phẩm bị xóa · %s" % title, 0.0, case_id, "Đóng vụ việc và hoàn 100% cọc cho người tố cáo.")
	_save()
	if case_count > 0:
		changed.emit()
	return {
		"ok": true,
		"case_count": case_count,
		"reporter_count": reporter_count,
		"refund_ink": snappedf(total, 0.01),
		"credited_ink": snappedf(credited, 0.01),
		"appeal_refund_ink": snappedf(appeal_refund, 0.01),
		"entries": entries
	}


# ---------------------------------------------------------------- bỏ phiếu

func place_vote(case_id: String, verdict: String, note: String, stake_ink: float = ReportCenterTypes.MODERATION_STAKE_INK, user_name: String = "Độc giả") -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã có kết luận cuối cùng."}
	var stage := case_stage(case_data)
	if stage != ReportCenterTypes.STAGE_L1 and stage != ReportCenterTypes.STAGE_REVIEW:
		return {"ok": false, "message": "Vụ việc chưa mở phiên bỏ phiếu."}
	if verdict != ReportCenterTypes.VERDICT_VIOLATION and verdict != ReportCenterTypes.VERDICT_CLEAN:
		return {"ok": false, "message": "Chọn kết luận: Đúng vi phạm hoặc Không vi phạm."}
	var finalizing_open_shift := rank != null and rank.has_open_assignment(case_id)
	if not finalizing_open_shift:
		var lock_reason := moderation_lock_reason()
		if not lock_reason.is_empty():
			return {"ok": false, "message": lock_reason}
		if rank != null and rank.is_paused():
			return {"ok": false, "message": rank.lock_reason()}
		if not accepting():
			return {"ok": false, "message": "Bạn đang tắt nhận ca kiểm duyệt mới. Bật lại để nhận ca."}
	var tier := current_tier()
	if stage == ReportCenterTypes.STAGE_L1:
		if tier != 1 and not finalizing_open_shift:
			return {"ok": false, "message": "Vòng duyệt sơ bộ chỉ dành cho kiểm duyệt Cấp 1; cấp của bạn là Cấp %d." % tier}
		tier = 1
		if _l1_ready_to_close(case_data):
			return {"ok": false, "message": "Vòng Cấp 1 đã đủ 10 phiếu và đạt ≥90% đồng thuận; vòng đóng để chuyển tác giả."}
	else:
		if not _reviewer_assigned(case_data, current_user_id):
			return {"ok": false, "message": "Bạn không nằm trong nhóm được bốc xét lại hồ sơ khiếu nại này."}
		if _has_reporter(case_data, current_user_id):
			return {"ok": false, "message": "Người tố cáo trong vụ việc không thể bỏ phiếu xét lại."}
	if _has_reporter(case_data, current_user_id):
		return {"ok": false, "message": "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt."}
	if not my_vote_in(case_data).is_empty():
		return {"ok": false, "message": "Bạn đã bỏ phiếu cho vụ này. Mỗi tài khoản một phiếu và không thể sửa."}
	var stake := snappedf(stake_ink, 0.01)
	if stake < 1.0:
		return {"ok": false, "message": "Cọc kiểm duyệt tối thiểu 1 INK."}
	if stake > wallet_available() + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ cho cọc kiểm duyệt %s INK." % UiKit.token(stake)}
	var clean_note := note.strip_edges()
	if clean_note.length() < 4:
		return {"ok": false, "message": "Nhập ghi chú kiểm duyệt ngắn (ít nhất 4 ký tự)."}
	var lock: Dictionary = wallet.lock_moderation_stake(stake, "Cọc kiểm duyệt · %s" % str(case_data.get("story_title", "Tác phẩm")), "Phiếu Cấp %d: %s." % [tier, ReportCenterTypes.verdict_label(verdict)], case_id)
	if not bool(lock.get("ok", false)):
		return lock
	var round_key := "l1" if stage == ReportCenterTypes.STAGE_L1 else "review"
	var deadline := _stage_deadline(case_data)
	var vote := {
		"user_id": current_user_id,
		"name": user_name,
		"tier": tier,
		"weight_permille": ReportCenterTypes.weight_permille(tier),
		"anon_code": ModeratorRankEngine.session_code(case_id, current_user_id, tier),
		"deadline": deadline,
		"verdict": verdict,
		"note": clean_note,
		"stake_ink": stake,
		"locked": true,
		"settled": false,
		"correct": false,
		"rank_recorded": false,
		"round": round_key,
		"at": _now(),
		"simulated": false
	}
	if round_key == "l1":
		var l1 := l1_of(case_data)
		var votes: Array = l1.get("votes", [])
		votes.append(vote)
		l1["votes"] = votes
		case_data["l1"] = l1
	else:
		var appeal := appeal_of(case_data)
		var votes: Array = appeal.get("votes", [])
		votes.append(vote)
		appeal["votes"] = votes
		case_data["appeal"] = appeal
	_append_ledger("moderation_stake", "Khóa cọc kiểm duyệt · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Cấp %d · đã khóa %s INK." % [tier, UiKit.token(stake)])
	var now := _now()
	var resolved_message := ""
	if round_key == "l1":
		if _l1_ready_to_close(case_data):
			_close_l1(case_data, ReportCenterTypes.VERDICT_VIOLATION, now)
			if ReportCenterTypes.is_resolved(case_data):
				resolved_message = " Vụ việc đã chốt vì không đủ căn cứ vi phạm."
	elif _review_ready(case_data):
		_finalize(case_data, str(review_outcome(case_data).get("verdict", ReportCenterTypes.VERDICT_VIOLATION)), now)
		resolved_message = " Hội đồng xét lại đã chốt kết luận cuối cùng."
	_save()
	changed.emit()
	if not resolved_message.is_empty():
		return {"ok": true, "message": "Phiếu đã ghi nhận.%s" % resolved_message, "case": case_data, "resolved": true}
	return {"ok": true, "message": "Đã gửi phiếu Cấp %d · cọc %s INK đang giữ." % [tier, UiKit.token(stake)], "case": case_data}


# ---------------------------------------------------------------- khiếu nại của tác giả

func author_appeal(case_id: String, reason: String, evidence: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_APPEAL:
		return {"ok": false, "message": "Vụ việc không ở bước chờ tác giả khiếu nại."}
	var appeal := appeal_of(case_data)
	if str(appeal.get("state", "")) != ReportCenterTypes.APPEAL_OPEN:
		return {"ok": false, "message": "Khiếu nại đã được gửi hoặc hồ sơ đã chuyển bước."}
	if _now() >= int(appeal.get("deadline", 0)):
		return {"ok": false, "message": "Đã hết hạn khiếu nại; hệ thống giữ kết luận Cấp 1."}
	if not is_author_of(case_data):
		return {"ok": false, "message": "Chỉ tác giả của tác phẩm mới có thể khiếu nại quyết định này."}
	var clean_reason := reason.strip_edges()
	var clean_evidence := evidence.strip_edges()
	if clean_reason.length() < 8:
		return {"ok": false, "message": "Nêu lý do phản biện ít nhất 8 ký tự."}
	if clean_evidence.length() < 12:
		return {"ok": false, "message": "Bổ sung bằng chứng phản biện ít nhất 12 ký tự."}
	var deposit := ReportCenterTypes.APPEAL_DEPOSIT_INK
	if wallet_available() < deposit - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc khiếu nại; số dư khả dụng không đủ." % UiKit.token(deposit)}
	var lock: Dictionary = wallet.lock_appeal_deposit(deposit, "Cọc khiếu nại · %s" % str(case_data.get("story_title", "Tác phẩm")), "Cọc 100 INK để mở xét duyệt lại.", case_id)
	if not bool(lock.get("ok", false)):
		return lock
	appeal["reason"] = clean_reason
	appeal["evidence"] = clean_evidence
	appeal["deposit_ink"] = deposit
	appeal["deposit_paid"] = true
	appeal["payer_user_id"] = current_user_id
	appeal["wallet_locked"] = true
	appeal["requested_at"] = _now()
	case_data["appeal"] = appeal
	_append_ledger("appeal_deposit", "Khóa cọc khiếu nại · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Đã khóa %s INK." % UiKit.token(deposit))
	_start_review(case_data, _now(), false)
	_save()
	changed.emit()
	var assigned: Array = appeal_of(case_data).get("reviewer_ids", [])
	return {"ok": true, "message": "Đã nhận khiếu nại · cọc 100 INK · %s (%d người xét lại)." % [ReportCenterTypes.route_label(str(appeal_of(case_data).get("route", ""))), assigned.size()], "case": case_data}


# ---------------------------------------------------------------- chốt & phân bổ

func resolve_case(case_id: String, verdict: String = "") -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã được chốt trước đó."}
	var final_verdict := verdict
	if final_verdict != ReportCenterTypes.VERDICT_VIOLATION and final_verdict != ReportCenterTypes.VERDICT_CLEAN:
		var stage := case_stage(case_data)
		if stage == ReportCenterTypes.STAGE_REVIEW:
			final_verdict = str(review_outcome(case_data).get("verdict", ""))
		elif stage == ReportCenterTypes.STAGE_L1:
			var result := consensus(case_data)
			final_verdict = str(result.get("leading_verdict", "")) if bool(result.get("met", false)) else ""
		elif stage == ReportCenterTypes.STAGE_APPEAL:
			final_verdict = ReportCenterTypes.VERDICT_VIOLATION
		else:
			return {"ok": false, "message": "Vụ việc còn trong cửa sổ gom tố cáo; chưa thể chốt."}
	if final_verdict == "":
		return {"ok": false, "message": "Chưa có kết luận đồng thuận để chốt."}
	return _finalize(case_data, final_verdict, _now())


## Chủ sở hữu duy nhất của khoản tịch thu: Trung tâm Tố cáo chốt VI PHẠM bản gốc.
# 1) Tịch thu đúng một lần 1.000 INK ký quỹ truyện còn trong ví.
# 2) Áp dụng Phương án A cho doanh thu bản dịch đang khóa 90 ngày của truyện.
# 3) Ghi biên lai ngược vào hồ sơ ký quỹ để Studio không tất toán lần hai.
func _settle_story_violation(case_data: Dictionary, plan: Dictionary, now: int) -> Dictionary:
	var story_id := str(case_data.get("story_id", ""))
	var title := str(case_data.get("story_title", "Tác phẩm"))
	var result := {
		"story_forfeit_ink": 0.0,
		"story_forfeit_ok": false,
		"story_forfeit_skipped": false,
		"option_a_entries": 0,
		"option_a_refund_ink": 0.0,
		"option_a_plan": {}
	}
	if bool(case_data.get("story_forfeited", false)):
		result["story_forfeit_skipped"] = true
		result["story_forfeit_ok"] = bool(case_data.get("story_forfeit_ok", false))
		result["story_forfeit_ink"] = float(case_data.get("story_forfeit_ink", 0.0))
		result["option_a_entries"] = int(case_data.get("option_a_entries", 0))
		result["option_a_refund_ink"] = float(case_data.get("option_a_refund_ink", 0.0))
		return result
	var forfeited_ink := 0.0
	var forfeit_ok := false
	if wallet != null and wallet.has_method("forfeit_story_escrow"):
		var forfeit: Dictionary = wallet.forfeit_story_escrow(
			story_id,
			"Tịch thu ký quỹ · %s" % title,
			"Trung tâm Tố cáo chốt VI PHẠM bản gốc: tịch thu 1.000 INK và chia 20% / 80%.",
			str(case_data.get("id", ""))
		)
		forfeit_ok = bool(forfeit.get("ok", false))
		if forfeit_ok:
			forfeited_ink = ReportCenterTypes.STORY_DEPOSIT_INK
			_append_ledger("story_escrow_forfeit", "Tịch thu ký quỹ truyện · %s" % title, 0.0, str(case_data.get("id", "")), "Tịch thu 1.000 INK cọc 90 ngày; khoản này tài trợ quỹ 20% / 80%.")
	for escrow in (wallet.story_escrows if wallet != null else []):
		if str(escrow.get("story_id", "")) != story_id:
			continue
		escrow["status"] = AuthorPublishTypes.STATUS_FORFEITED
		escrow["settlement"] = plan.duplicate(true)
		escrow["resolution"] = {
			"verdict": ReportCenterTypes.VERDICT_VIOLATION,
			"at": now,
			"message": "Trung tâm Tố cáo chốt VI PHẠM: tịch thu ký quỹ 90 ngày và chia quỹ 20% / 80%."
		}
		escrow["resolved_at"] = now
	var option_a_entries := 0
	var option_a_refund := 0.0
	var vault: Variant = wallet.wallet_vault if wallet != null else null
	if vault != null and vault.has_method("violate_translation"):
		for entry in vault.translation.duplicate():
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			if str(entry.get("story_id", "")) != story_id:
				continue
			if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
				continue
			var applied: Dictionary = vault.violate_translation(str(entry.get("id", "")))
			if bool(applied.get("ok", false)):
				option_a_entries += 1
				option_a_refund += float(applied.get("plan", {}).get("refund_total_ink", 0.0))
				result["option_a_plan"] = applied.get("plan", {})
	result["story_forfeit_ok"] = forfeit_ok
	result["story_forfeit_ink"] = forfeited_ink
	result["option_a_entries"] = option_a_entries
	result["option_a_refund_ink"] = snappedf(option_a_refund, 0.01)
	case_data["story_forfeited"] = true
	case_data["story_forfeit_ok"] = forfeit_ok
	case_data["story_forfeit_ink"] = forfeited_ink
	case_data["option_a_entries"] = option_a_entries
	case_data["option_a_refund_ink"] = snappedf(option_a_refund, 0.01)
	if option_a_entries > 0:
		_append_ledger("option_a_refund", "Hoàn INK mở khóa (Phương án A) · %s" % title, 0.0, str(case_data.get("id", "")), "%d khoản doanh thu bản dịch bị hủy; hoàn %s INK cho độc giả đã mở khóa." % [option_a_entries, UiKit.token(option_a_refund)])
	_save()
	return result


func _finalize(case_data: Dictionary, verdict: String, now: int) -> Dictionary:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var resolution := ReportCenterData.resolution_for(case_data, verdict, now)
	var plan: Dictionary = resolution.get("plan", {})
	var lines: Array = []
	var payout := 0.0
	var with_appeal := bool(plan.get("with_appeal", false))
	var violation_settlement: Dictionary = {}
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		violation_settlement = _settle_story_violation(case_data, plan, now)
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var reporter_name := str(reporter.get("name", "Độc giả"))
		var valid := bool(reporter.get("valid", true))
		var deposit := float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))
		var is_local := reporter_user == current_user_id
		if verdict == ReportCenterTypes.VERDICT_VIOLATION and valid:
			if is_local:
				var refund: Dictionary = wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo · %s" % case_title, "Tố cáo đúng trong vụ %s." % str(case_data.get("reason", "")), case_id)
				if bool(refund.get("ok", false)):
					payout += deposit
					lines.append({"label": "Hoàn cọc tố cáo · %s" % reporter_name, "amount_ink": deposit})
					_append_ledger("report_refund", "Hoàn cọc tố cáo · %s" % case_title, deposit, case_id, "%s · tố cáo đúng." % reporter_name)
				var reward := float(plan.get("reporter_share_ink", 0.0))
				if reward > 0.0:
					var paid: Dictionary = wallet.pay_report_center_reward(reward, "Chia 20%% · %s" % case_title, "Phần của %d người tố cáo đúng." % int(plan.get("reporter_count", 0)), "report_reward", case_id)
					if bool(paid.get("ok", false)):
						payout += reward
						lines.append({"label": "Chia 20%% quỹ · %s" % reporter_name, "amount_ink": reward})
						_append_ledger("report_reward", "Chia 20%% quỹ · %s" % case_title, reward, case_id, "%s · %d người tố cáo đúng." % [reporter_name, int(plan.get("reporter_count", 0))])
			reporter["refunded"] = true
		else:
			if is_local:
				var forfeit: Dictionary = wallet.forfeit_report_deposit(deposit, "Tịch thu cọc tố cáo · %s" % case_title, "Tố cáo không đủ căn cứ trong vụ %s." % str(case_data.get("reason", "")), case_id)
				if bool(forfeit.get("ok", false)):
					lines.append({"label": "Mất cọc tố cáo · %s" % reporter_name, "amount_ink": -deposit})
					_append_ledger("report_forfeit", "Tịch thu cọc tố cáo · %s" % case_title, 0.0, case_id, "%s · mất %s INK đã khóa." % [reporter_name, UiKit.token(deposit)])
			reporter["refunded"] = false
		reporter["settled"] = true
	var rank_updates: Array = []
	for vote in all_votes(case_data):
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		var voter_user := str(vote.get("user_id", ""))
		var vote_tier := int(vote.get("tier", 1))
		var correct := str(vote.get("verdict", "")) == verdict
		if not bool(vote.get("settled", false)):
			var voter_name := str(vote.get("name", "Kiểm duyệt viên"))
			var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
			var is_local_vote := voter_user == current_user_id
			if correct:
				if is_local_vote:
					var stake_refund: Dictionary = wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt · %s" % case_title, "Phiếu Cấp %d đúng kết luận." % vote_tier, case_id)
					if bool(stake_refund.get("ok", false)):
						payout += stake
						lines.append({"label": "Hoàn cọc kiểm duyệt · %s" % voter_name, "amount_ink": stake})
						_append_ledger("moderation_refund", "Hoàn cọc kiểm duyệt · %s" % case_title, stake, case_id, "%s · Cấp %d đúng kết luận." % [voter_name, vote_tier])
				var share := _share_for(plan, voter_user)
				if share > 0.0 and is_local_vote:
					var share_title := "Chia 80% quỹ" if verdict == ReportCenterTypes.VERDICT_VIOLATION else "Chia cọc tố cáo sai"
					var paid_vote: Dictionary = wallet.pay_report_center_reward(share, "%s · %s" % [share_title, case_title], "Phiếu Cấp %d đúng kết luận, chia theo trọng số %s." % [vote_tier, ReportCenterTypes.weight_x(vote_tier)], "moderation_reward", case_id)
					if bool(paid_vote.get("ok", false)):
						payout += share
						lines.append({"label": "%s · %s" % [share_title, voter_name], "amount_ink": share})
						_append_ledger("moderation_reward", "%s · %s" % [share_title, case_title], share, case_id, "%s · Cấp %d · trọng số %s." % [voter_name, vote_tier, ReportCenterTypes.weight_x(vote_tier)])
			else:
				if is_local_vote:
					var forfeit_vote: Dictionary = wallet.forfeit_moderation_stake(stake, "Tịch thu cọc kiểm duyệt · %s" % case_title, "Phiếu Cấp %d sai kết luận." % vote_tier, case_id)
					if bool(forfeit_vote.get("ok", false)):
						lines.append({"label": "Mất cọc kiểm duyệt · %s" % voter_name, "amount_ink": -stake})
						_append_ledger("moderation_forfeit", "Tịch thu cọc kiểm duyệt · %s" % case_title, 0.0, case_id, "%s · mất %s INK đã khóa." % [voter_name, UiKit.token(stake)])
			vote["settled"] = true
		vote["correct"] = correct
		if rank != null and voter_user == current_user_id and not bool(vote.get("rank_recorded", false)):
			var vote_deadline := int(vote.get("deadline", 0))
			var on_time := vote_deadline <= 0 or int(vote.get("at", 0)) <= vote_deadline
			var recorded := rank.record_resolution(case_id, vote_tier, str(vote.get("verdict", "")), verdict, on_time, now)
			if bool(recorded.get("ok", false)):
				vote["rank_recorded"] = true
				rank_updates.append({
					"tier": vote_tier,
					"correct": bool(recorded.get("correct", false)),
					"events": recorded.get("events", []),
					"message": str(recorded.get("message", ""))
				})
	var appeal := appeal_of(case_data)
	if bool(appeal.get("deposit_paid", false)) and not bool(appeal.get("settled", false)):
		var payer := str(appeal.get("payer_user_id", ""))
		if payer.is_empty():
			payer = str(case_data.get("author_user_id", ""))
		if payer == current_user_id and bool(appeal.get("wallet_locked", false)):
			var appeal_ink := float(appeal.get("deposit_ink", ReportCenterTypes.APPEAL_DEPOSIT_INK))
			if verdict == ReportCenterTypes.VERDICT_VIOLATION:
				var lost: Dictionary = wallet.forfeit_appeal_deposit(appeal_ink, "Tịch thu cọc khiếu nại · %s" % case_title, "Khiếu nại không được chấp nhận.", case_id)
				if bool(lost.get("ok", false)):
					lines.append({"label": "Mất cọc khiếu nại 100 INK", "amount_ink": -appeal_ink})
					_append_ledger("appeal_forfeit", "Tịch thu cọc khiếu nại · %s" % case_title, 0.0, case_id, "Mất %s INK đã khóa." % UiKit.token(appeal_ink))
			else:
				var back: Dictionary = wallet.release_appeal_deposit(appeal_ink, "Hoàn cọc khiếu nại · %s" % case_title, "Khiếu nại được chấp nhận.", case_id)
				if bool(back.get("ok", false)):
					payout += appeal_ink
					lines.append({"label": "Hoàn cọc khiếu nại", "amount_ink": appeal_ink})
					_append_ledger("appeal_refund", "Hoàn cọc khiếu nại · %s" % case_title, appeal_ink, case_id, "Khiếu nại được chấp nhận.")
		appeal["settled"] = true
		appeal["refunded"] = verdict == ReportCenterTypes.VERDICT_CLEAN
		if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
			appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
		if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_REVIEWING:
			appeal["state"] = ReportCenterTypes.APPEAL_ACCEPTED if verdict == ReportCenterTypes.VERDICT_CLEAN else ReportCenterTypes.APPEAL_REJECTED
		appeal["decided_at"] = now
		case_data["appeal"] = appeal
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.status_label_for_verdict(verdict)
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		case_data["story_deposit_ink"] = 0.0
		case_data["deposit_state"] = "Đã tịch thu · hủy hoàn trả 90 ngày"
	else:
		case_data["story_deposit_ink"] = ReportCenterTypes.STORY_DEPOSIT_INK
		case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	var record := {
		"verdict": verdict,
		"at": now,
		"with_appeal": with_appeal,
		"plan": plan,
		"story_settlement": violation_settlement,
		"agreement_permille": int(resolution.get("agreement_permille", 0)),
		"user_payout_ink": snappedf(payout, 0.01),
		"user_lines": lines
	}
	case_data["final"] = record
	case_data["resolution"] = record
	var payout_text := "+%s INK" % UiKit.token(payout) if payout > 0.0 else "không có khoản nhận"
	last_result = {
		"case_id": case_id,
		"user_id": current_user_id,
		"story_title": case_title,
		"verdict": verdict,
		"with_appeal": with_appeal,
		"at": now,
		"user_payout_ink": snappedf(payout, 0.01),
		"rank_updates": rank_updates,
		"story_settlement": violation_settlement,
		"message": "Vụ %s · %s · phiên này %s." % [case_title, ReportCenterTypes.verdict_label(verdict), payout_text]
	}
	_save()
	return {
		"ok": true,
		"message": _final_message(case_title, verdict, plan, payout_text, violation_settlement),
		"case": case_data,
		"plan": plan,
		"story_settlement": violation_settlement,
		"payout_ink": snappedf(payout, 0.01),
		"lines": lines
	}


func _final_message(case_title: String, verdict: String, plan: Dictionary, payout_text: String, story_settlement: Dictionary) -> String:
	if verdict != ReportCenterTypes.VERDICT_VIOLATION:
		return "Đã chốt vụ %s: %s. Giữ nguyên ký quỹ 90 ngày; phiên này %s." % [case_title, ReportCenterTypes.verdict_label(verdict), payout_text]
	var text := "Đã chốt vụ %s: VI PHẠM. Quỹ %s INK chia 20%% / 80%%. Phiên này %s." % [case_title, UiKit.token(float(plan.get("total_ink", 0.0))), payout_text]
	if bool(story_settlement.get("story_forfeit_ok", false)):
		text += " Đã tịch thu 1.000 INK ký quỹ."
	if int(story_settlement.get("option_a_entries", 0)) > 0:
		text += " Phương án A hoàn %s INK mở khóa cho độc giả." % UiKit.token(float(story_settlement.get("option_a_refund_ink", 0.0)))
	return text


func current_last_result() -> Dictionary:
	if last_result.is_empty():
		return {}
	if str(last_result.get("user_id", "")) != current_user_id:
		return {}
	return last_result


func reset_demo() -> Dictionary:
	cases = ReportCenterData.seed_cases(store)
	last_result = {}
	ledger = []
	accepting_shifts = true
	seed_version = int(ReportCenterData.SEED_VERSION)
	_migrate_store_reports()
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã đặt lại dữ liệu mẫu Trung tâm tố cáo · 9 hồ sơ đủ trạng thái."}


func _share_for(plan: Dictionary, user_id: String) -> float:
	for share in plan.get("moderator_shares", []):
		if typeof(share) == TYPE_DICTIONARY and str(share.get("id", "")) == user_id:
			return float(share.get("share_ink", 0.0))
	return 0.0


# ---------------------------------------------------------------- vòng đời & hẹn giờ

func process_due() -> int:
	var changes := 0
	var now := _now()
	if rank != null:
		if rank.refresh():
			changes += 1
		changes += _process_rank_timeouts(now)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or ReportCenterTypes.is_resolved(case_data):
			continue
		var stage := case_stage(case_data)
		if stage == ReportCenterTypes.STAGE_COLLECT:
			if _maybe_open_l1(case_data, now):
				changes += 1
			elif now >= int(case_data.get("window_deadline", 0)):
				_expire_collection(case_data, now)
				changes += 1
		elif stage == ReportCenterTypes.STAGE_L1:
			var l1 := l1_of(case_data)
			var gate := approval(case_data)
			var tick := ReportCenterEngine.funnel_tick(
				l1_votes(case_data).size(),
				ReportCenterEngine.funnel_extension_count(l1),
				int(l1.get("deadline", 0)),
				now,
				bool(gate.get("met", false))
			)
			match str(tick.get("action", "waiting")):
				"close":
					var verdict := ReportCenterTypes.VERDICT_VIOLATION if bool(gate.get("met", false)) else ReportCenterTypes.VERDICT_CLEAN
					_close_l1(case_data, verdict, now)
					changes += 1
				"extend":
					_extend_funnel(case_data, int(tick.get("next_deadline", 0)), now)
					changes += 1
				"dismiss":
					_dismiss_low_votes(case_data, now)
					changes += 1
		elif stage == ReportCenterTypes.STAGE_APPEAL:
			var appeal := appeal_of(case_data)
			if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN and now >= int(appeal.get("deadline", 0)):
				appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
				case_data["appeal"] = appeal
				_finalize(case_data, ReportCenterTypes.VERDICT_VIOLATION, now)
				changes += 1
		elif stage == ReportCenterTypes.STAGE_REVIEW:
			var appeal2 := appeal_of(case_data)
			if _review_ready(case_data) or now >= int(appeal2.get("deadline", 0)):
				var outcome := review_outcome(case_data)
				var verdict := str(outcome.get("verdict", ReportCenterTypes.VERDICT_VIOLATION))
				_finalize(case_data, verdict, now)
				changes += 1
	if changes > 0:
		_save()
		changed.emit()
	return changes


func _process_rank_timeouts(now: int) -> int:
	var changes := 0
	if rank == null:
		return changes
	for case_id_value in rank.open_assignment_ids():
		var case_id := str(case_id_value)
		var case_data := get_case(case_id)
		if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
			rank.close_assignment(case_id, "closed")
			continue
		var assignment := rank.assignment(case_id)
		var deadline := int(assignment.get("deadline", 0))
		if deadline <= 0:
			continue
		var tier := int(assignment.get("tier", 1))
		var stage_deadline := _stage_deadline(case_data)
		if stage_deadline > deadline and tier == stage_tier(case_stage(case_data)):
			rank.register_assignment(case_id, tier, stage_deadline)
			continue
		if now < deadline:
			continue
		if not my_vote_in(case_data).is_empty():
			rank.close_assignment(case_id, "voted")
			continue
		rank.record_timeout(case_id, now, false)
		changes += 1
	return changes


func _maybe_open_l1(case_data: Dictionary, now: int) -> bool:
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return false
	if reporter_count(case_data, true) < ReportCenterTypes.REPORT_THRESHOLD:
		return false
	var l1 := l1_of(case_data)
	l1["opened_at"] = now
	l1["deadline"] = now + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600
	l1["votes"] = []
	l1["result"] = ""
	l1["consensus_permille"] = 0
	l1["extension_count"] = 0
	l1["closed_at"] = 0
	case_data["l1"] = l1
	case_data["stage"] = ReportCenterTypes.STAGE_L1
	case_data["status"] = ReportCenterTypes.STATUS_L1_REVIEW
	_append_ledger("l1_open", "Mở phễu 48h · %s" % str(case_data.get("story_title", "")), 0.0, str(case_data.get("id", "")), "Đủ 5 độc giả tố cáo trong 30 ngày · cần ≥10 phiếu hợp lệ trong 48h.")
	return true


func _close_l1(case_data: Dictionary, result_verdict: String, now: int) -> void:
	var l1 := l1_of(case_data)
	l1["closed_at"] = now
	l1["result"] = result_verdict
	l1["consensus_permille"] = int(approval(case_data).get("ratio_permille", 0))
	case_data["l1"] = l1
	if result_verdict == ReportCenterTypes.VERDICT_VIOLATION:
		case_data["stage"] = ReportCenterTypes.STAGE_APPEAL
		case_data["status"] = ReportCenterTypes.STATUS_L1_APPROVED
		var appeal := appeal_of(case_data)
		if str(appeal.get("state", ReportCenterTypes.APPEAL_NONE)) == ReportCenterTypes.APPEAL_NONE:
			appeal["state"] = ReportCenterTypes.APPEAL_OPEN
			appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
			appeal["requested_at"] = now
			appeal["deadline"] = now + ReportCenterTypes.APPEAL_WINDOW_HOURS * 3600
			case_data["appeal"] = appeal
		_append_ledger("l1_approved", "Cấp 1 chấp thuận · %s" % str(case_data.get("story_title", "")), 0.0, str(case_data.get("id", "")), "Đồng thuận %d%% · đã gửi tác giả, chưa chia INK." % int(l1["consensus_permille"] / 10))
	else:
		_finalize(case_data, ReportCenterTypes.VERDICT_CLEAN, now)


func _extend_funnel(case_data: Dictionary, next_deadline: int, now: int) -> void:
	var l1 := l1_of(case_data)
	var extension_count := ReportCenterEngine.funnel_extension_count(l1) + 1
	l1["extension_count"] = extension_count
	l1["deadline"] = next_deadline
	case_data["l1"] = l1
	case_data["status"] = ReportCenterTypes.STATUS_L1_EXTENDED
	_append_ledger(
		"l1_extend",
		"Gia hạn phễu 48h · %s" % str(case_data.get("story_title", "")),
		0.0,
		str(case_data.get("id", "")),
		"Sau 48h mới có %d/%d phiếu hợp lệ · gia hạn lần %d/%d (duy nhất), giữ nguyên phiếu đã bỏ." % [
			l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			extension_count,
			ReportCenterTypes.FUNNEL_MAX_EXTENSIONS
		]
	)


func _dismiss_low_votes(case_data: Dictionary, now: int) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var votes := l1_votes(case_data)
	var plan := ReportCenterEngine.dismissal_plan(case_data.get("reporters", []), votes)
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var reporter_name := str(reporter.get("name", "Độc giả"))
		var deposit := float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))
		if reporter_user == current_user_id:
			wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo · %s" % case_title, "Vụ bị gỡ vì thiếu phiếu kiểm duyệt sau 48h và một lần gia hạn.", case_id)
		_append_ledger("report_refund", "Hoàn cọc tố cáo (thiếu phiếu) · %s" % case_title, deposit, case_id, "%s · hoàn 100%% cọc 20 INK." % reporter_name)
		reporter["settled"] = true
		reporter["refunded"] = true
	for vote in votes:
		if bool(vote.get("settled", false)):
			continue
		var voter_user := str(vote.get("user_id", ""))
		var tier := int(vote.get("tier", 1))
		var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		if voter_user == current_user_id:
			wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt · %s" % case_title, "Vụ bị gỡ vì thiếu phiếu; hoàn 100%% cọc kiểm duyệt.", case_id)
		_append_ledger("moderation_refund", "Hoàn cọc kiểm duyệt (thiếu phiếu) · %s" % case_title, stake, case_id, "%s · Cấp %d · vụ gỡ trước khi chốt." % [str(vote.get("anon_code", "ẩn danh")), tier])
		vote["settled"] = true
	var l1 := l1_of(case_data)
	l1["closed_at"] = now
	l1["result"] = ""
	case_data["l1"] = l1
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_DISMISSED
	case_data["dismissed_at"] = now
	case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	var record := {
		"verdict": "",
		"dismissed": true,
		"at": now,
		"plan": {},
		"user_lines": [],
		"vote_count": votes.size(),
		"refund_total_ink": float(plan.get("total_refund_ink", 0.0))
	}
	case_data["final"] = record
	case_data["resolution"] = record
	_append_ledger(
		"funnel_dismissed",
		"Gỡ vụ khỏi trung tâm · %s" % case_title,
		0.0,
		case_id,
		"Chỉ %d/%d phiếu sau 48h + gia hạn 48h · hoàn cọc tố cáo và cọc kiểm duyệt, không chốt vi phạm." % [votes.size(), ReportCenterTypes.FUNNEL_MIN_VOTES]
	)


func _expire_collection(case_data: Dictionary, now: int) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var deposit := float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))
		if reporter_user == current_user_id:
			wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo · %s" % case_title, "Quá 30 ngày chưa đủ 5 độc giả tố cáo.", case_id)
		_append_ledger("report_refund", "Hoàn cọc do quá hạn gom · %s" % case_title, deposit, case_id, "%s · chưa đủ 5 độc giả trong 30 ngày." % str(reporter.get("name", "Độc giả")))
		reporter["settled"] = true
		reporter["refunded"] = true
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_EXPIRED
	case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	case_data["final"] = {"verdict": "", "expired": true, "at": now, "plan": {}, "user_lines": []}
	case_data["resolution"] = case_data["final"]


func _review_ready(case_data: Dictionary) -> bool:
	var appeal := appeal_of(case_data)
	var assigned: Array = appeal.get("reviewer_ids", [])
	return ReportCenterEngine.panel_ready(review_votes(case_data).size(), assigned.size())


func _start_review(case_data: Dictionary, now: int, force_tier1: bool) -> void:
	var appeal := appeal_of(case_data)
	var tier2 := ReportCenterData.reviewer_ids(2)
	var tier3 := ReportCenterData.reviewer_ids(3)
	var route := ""
	var assigned: Array = []
	if not force_tier1 and not tier2.is_empty() and not tier3.is_empty():
		route = ReportCenterTypes.ROUTE_TIER23
		assigned = tier2 + tier3
	else:
		route = ReportCenterTypes.ROUTE_TIER1_HALF
		var excluded := {}
		for reporter in case_data.get("reporters", []):
			excluded[str(reporter.get("user_id", ""))] = true
		for vote in l1_votes(case_data):
			excluded[str(vote.get("user_id", ""))] = true
		var pool: Array = []
		for reviewer_id in ReportCenterData.reviewer_ids(1):
			if not excluded.has(reviewer_id):
				pool.append(reviewer_id)
		assigned = ReportCenterEngine.select_half(pool, absi(str(case_data.get("id", "")).hash()))
	appeal["state"] = ReportCenterTypes.APPEAL_REVIEWING
	appeal["route"] = route
	appeal["reviewer_ids"] = assigned
	appeal["votes"] = []
	appeal["deadline"] = now + ReportCenterTypes.REVIEW_WINDOW_HOURS * 3600
	case_data["appeal"] = appeal
	case_data["stage"] = ReportCenterTypes.STAGE_REVIEW
	case_data["status"] = ReportCenterTypes.STATUS_APPEAL_REVIEW


# ---------------------------------------------------------------- mô phỏng

func simulate_add_reports(case_id: String, count: int = 1) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": false, "message": "Vụ việc đã qua cửa sổ gom tố cáo."}
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	var added := 0
	var index := reporter_count(case_data, false) + 1
	var guard := 0
	while added < count and guard < 50:
		guard += 1
		var reporter_id := "sim_rep_%02d" % index
		index += 1
		if _has_reporter(case_data, reporter_id):
			continue
		case_data["reporters"].append({
			"user_id": reporter_id,
			"name": "Độc giả mô phỏng %d" % index,
			"valid": true,
			"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
			"locked": true,
			"settled": false,
			"refunded": false,
			"at": _now()
		})
		added += 1
	var opened := _maybe_open_l1(case_data, _now())
	_save()
	changed.emit()
	var count_now := reporter_count(case_data, true)
	if opened:
		return {"ok": true, "message": "Đã thêm %d tố cáo · đủ 5 độc giả · mở phễu 48h." % added, "case": case_data}
	return {"ok": true, "message": "Đã thêm %d tố cáo · hiện %d/%d độc giả." % [added, count_now, ReportCenterTypes.REPORT_THRESHOLD], "case": case_data}


func simulate_expire_window(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": false, "message": "Chỉ vụ đang gom tố cáo mới tua hạn 30 ngày."}
	var now := _now()
	case_data["window_started_at"] = now - (ReportCenterTypes.COLLECTION_WINDOW_DAYS + 1) * 86400
	case_data["window_deadline"] = int(case_data["window_started_at"]) + ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400
	if reporter_count(case_data, true) >= ReportCenterTypes.REPORT_THRESHOLD:
		_maybe_open_l1(case_data, now)
	else:
		_expire_collection(case_data, now)
	_save()
	changed.emit()
	if case_stage(case_data) == ReportCenterTypes.STAGE_DONE:
		return {"ok": true, "message": "Đã tua quá 30 ngày · chưa đủ 5 độc giả · hoàn 20 INK cho %d người gửi." % reporter_count(case_data, false), "case": case_data}
	return {"ok": true, "message": "Đã tua cửa sổ 30 ngày.", "case": case_data}


func simulate_funnel_tick(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Vụ việc không ở phễu Cấp 1 để tua 48h."}
	var now := _now()
	var l1 := l1_of(case_data)
	l1["deadline"] = now
	case_data["l1"] = l1
	var tick := funnel_state(case_data)
	var action := str(tick.get("action", "waiting"))
	var vote_count := l1_votes(case_data).size()
	match action:
		"close":
			var verdict := ReportCenterTypes.VERDICT_VIOLATION if bool(approval(case_data).get("met", false)) else ReportCenterTypes.VERDICT_CLEAN
			_close_l1(case_data, verdict, now)
		"extend":
			_extend_funnel(case_data, int(tick.get("next_deadline", now + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600)), now)
		"dismiss":
			_dismiss_low_votes(case_data, now)
	_save()
	changed.emit()
	var message := "Tua 48h · %d/%d phiếu." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
	match action:
		"close":
			message = "Tua 48h · đủ %d phiếu · chốt %s theo đồng thuận %d%%." % [vote_count, ReportCenterTypes.verdict_label(str(l1_of(case_data).get("result", ""))), approval_percent(case_data)]
		"extend":
			message = "Tua 48h · mới %d/%d phiếu · tự gia hạn thêm 48h (lần 1/1), giữ phiếu đã bỏ." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
		"dismiss":
			message = "Tua 48h · vẫn %d/%d phiếu sau gia hạn · gỡ vụ, hoàn cọc tố cáo và cọc kiểm duyệt." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
	return {"ok": true, "message": message, "action": action, "case": case_data}


func simulate_dismiss_low_votes(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Chỉ vụ đang ở phễu Cấp 1 mới gỡ được vì thiếu phiếu."}
	var now := _now()
	var l1 := l1_of(case_data)
	if ReportCenterEngine.funnel_extension_count(l1) == 0:
		_extend_funnel(case_data, now + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600, now)
	var votes := l1_votes(case_data).size()
	_dismiss_low_votes(case_data, now)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã gỡ vụ sau 48h + gia hạn · %d/%d phiếu · hoàn 20 INK cho người tố cáo và 100%% cọc kiểm duyệt." % [votes, ReportCenterTypes.FUNNEL_MIN_VOTES], "case": case_data}


func simulate_l1_consensus(case_id: String, verdict: String = ReportCenterTypes.VERDICT_VIOLATION) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Vụ việc không ở vòng duyệt Cấp 1."}
	var used := {}
	for vote in l1_votes(case_data):
		used[str(vote.get("user_id", ""))] = true
	var pool := ReportCenterData.reviewer_ids(1)
	var guard := 0
	while l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES and guard < 40:
		guard += 1
		var picked := ""
		for reviewer_id in pool:
			if str(reviewer_id) != current_user_id and not used.has(reviewer_id):
				picked = str(reviewer_id)
				break
		if picked.is_empty():
			picked = "sim_mod_%02d" % guard
		used[picked] = true
		var l1 := l1_of(case_data)
		var votes: Array = l1.get("votes", [])
		votes.append(_sim_vote(case_data, picked, 1, verdict, "l1"))
		l1["votes"] = votes
		case_data["l1"] = l1
	if verdict == ReportCenterTypes.VERDICT_VIOLATION and bool(approval(case_data).get("met", false)):
		_close_l1(case_data, ReportCenterTypes.VERDICT_VIOLATION, _now())
	elif l1_votes(case_data).size() >= ReportCenterTypes.FUNNEL_MIN_VOTES:
		_close_l1(case_data, ReportCenterTypes.VERDICT_CLEAN, _now())
	_save()
	changed.emit()
	return {"ok": true, "message": "Phễu đủ %d phiếu · đồng thuận vi phạm %d%% · %s." % [l1_votes(case_data).size(), approval_percent(case_data), "chuyển tác giả khiếu nại" if case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL else "chốt không vi phạm"], "case": case_data}


func simulate_appeal(case_id: String, route_hint: String = "") -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
		simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	if case_stage(case_data) != ReportCenterTypes.STAGE_APPEAL:
		return {"ok": false, "message": "Vụ việc chưa ở bước chờ tác giả khiếu nại."}
	if is_author_of(case_data) and wallet_available() >= ReportCenterTypes.APPEAL_DEPOSIT_INK:
		var real := author_appeal(case_id, "Hai tác phẩm khác nhau về cốt truyện và mốc thời gian đăng tải.", "Bản thảo lưu trữ và nhật ký chỉnh sửa kèm mốc thời gian xác thực.")
		if bool(real.get("ok", false)):
			return real
	var appeal := appeal_of(case_data)
	appeal["reason"] = "Tác giả cho rằng chỉ trùng ý tưởng, không sao chép câu chữ."
	appeal["evidence"] = "Bản thảo lưu trữ 2020, nhật ký chỉnh sửa và hợp đồng xuất bản."
	appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	appeal["deposit_paid"] = true
	appeal["payer_user_id"] = str(case_data.get("author_user_id", ""))
	appeal["requested_at"] = _now()
	case_data["appeal"] = appeal
	_append_ledger("appeal_deposit", "Cọc khiếu nại mô phỏng · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Cọc 100 INK từ tác giả trong phiên mô phỏng.")
	_start_review(case_data, _now(), route_hint == "tier1")
	_save()
	changed.emit()
	var assigned: Array = appeal_of(case_data).get("reviewer_ids", [])
	return {"ok": true, "message": "Đã nhận khiếu nại 100 INK · %s · %d người xét lại." % [ReportCenterTypes.route_label(str(appeal_of(case_data).get("route", ""))), assigned.size()], "case": case_data}


func simulate_review(case_id: String, verdict: String = ReportCenterTypes.VERDICT_VIOLATION) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_REVIEW:
		return {"ok": false, "message": "Vụ việc không ở vòng xét duyệt lại."}
	var appeal := appeal_of(case_data)
	var assigned: Array = appeal.get("reviewer_ids", [])
	var used := {}
	for vote in review_votes(case_data):
		used[str(vote.get("user_id", ""))] = true
	var need := int(ceil(float(assigned.size()) / 2.0))
	var guard := 0
	while review_votes(case_data).size() < need and guard < 40:
		guard += 1
		var picked := ""
		for reviewer_id in assigned:
			if str(reviewer_id) != current_user_id and not used.has(str(reviewer_id)):
				picked = str(reviewer_id)
				break
		if picked.is_empty():
			break
		used[picked] = true
		var tier := 2
		if picked.begins_with("mod_l3"):
			tier = 3
		elif picked.begins_with("mod_l1"):
			tier = 1
		var votes: Array = appeal.get("votes", [])
		votes.append(_sim_vote(case_data, picked, tier, verdict, "review"))
		appeal["votes"] = votes
		case_data["appeal"] = appeal
	var outcome := review_outcome(case_data)
	_finalize(case_data, str(outcome.get("verdict", verdict)), _now())
	changed.emit()
	return {"ok": true, "message": "Hội đồng xét lại đã chốt: %s." % ReportCenterTypes.verdict_label(str(outcome.get("verdict", verdict))), "case": case_data}


func simulate_final(case_id: String, verdict: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã chốt."}
	var result := _finalize(case_data, verdict, _now())
	changed.emit()
	return result


func simulate_case(case_id: String, verdict: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã chốt."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
		simulate_l1_consensus(case_id, verdict)
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": true, "message": "Đã chốt vụ việc theo kết luận %s." % ReportCenterTypes.verdict_label(verdict), "case": case_data}
	if case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL:
		simulate_appeal(case_id, "")
	if case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW:
		return simulate_review(case_id, verdict)
	var result := _finalize(case_data, verdict, _now())
	changed.emit()
	return result


func _sim_vote(case_data: Dictionary, reviewer_id: String, tier: int, verdict: String, round_key: String) -> Dictionary:
	var note := "Đối chiếu đủ căn cứ, giữ kết luận vi phạm." if verdict == ReportCenterTypes.VERDICT_VIOLATION else "Bằng chứng chưa đủ, giữ kết luận không vi phạm."
	return {
		"user_id": reviewer_id,
		"name": str(ReportCenterData.REVIEWER_NAMES.get(reviewer_id, "Kiểm duyệt viên mô phỏng")),
		"anon_code": ModeratorRankEngine.session_code(str(case_data.get("id", "")), reviewer_id, tier),
		"tier": tier,
		"weight_permille": ReportCenterTypes.weight_permille(tier),
		"verdict": verdict,
		"note": note,
		"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
		"locked": true,
		"settled": false,
		"correct": false,
		"rank_recorded": false,
		"round": round_key,
		"deadline": _stage_deadline(case_data),
		"at": _now(),
		"simulated": true
	}


# ---------------------------------------------------------------- lưu trữ

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var saved_cases: Variant = parsed.get("cases", [])
	if typeof(saved_cases) == TYPE_ARRAY:
		cases = saved_cases
		_migrate_case_origins()
	var saved_result: Variant = parsed.get("last_result", {})
	if typeof(saved_result) == TYPE_DICTIONARY:
		last_result = saved_result
	var saved_ledger: Variant = parsed.get("ledger", [])
	if typeof(saved_ledger) == TYPE_ARRAY:
		ledger = saved_ledger
	accepting_shifts = bool(parsed.get("accepting_shifts", true))
	seed_version = int(parsed.get("seed_version", 0))


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"cases": cases,
		"last_result": last_result,
		"ledger": ledger,
		"accepting_shifts": accepting_shifts,
		"seed_version": seed_version
	}))
	file.close()


func _reseed() -> void:
	var kept: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if bool(case_data.get("seeded", false)):
			continue
		if typeof(case_data.get("l1", null)) != TYPE_DICTIONARY:
			continue
		if typeof(case_data.get("appeal", null)) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("stage", "")).is_empty():
			continue
		kept.append(case_data)
	cases = ReportCenterData.seed_cases(store) + kept


func _migrate_case_origins() -> void:
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		var code := StoryOriginEngine.normalize_reason(case_data.get("reason_code", case_data.get("reason", "")))
		if not code.is_empty():
			case_data["reason_code"] = code
			if not case_data.has("reason_label"):
				case_data["reason_label"] = StoryOriginEngine.reason_label(code)
		if not case_data.has("origin") and store != null and store.has_method("story_by_id"):
			var story: Dictionary = store.story_by_id(str(case_data.get("story_id", "")))
			if not story.is_empty():
				case_data["origin"] = StoryOriginEngine.origin_of_story(story)
				case_data["web2_source"] = StoryOriginEngine.source_of_story(story)


func _migrate_store_reports() -> void:
	if store == null:
		return
	var reports: Array = store.reports
	var touched := false
	for report in reports:
		if str(report.get("report_center_case_id", "")) != "":
			continue
		var reason := StoryOriginEngine.normalize_reason(report.get("reason", ""))
		if reason.is_empty():
			continue
		var story: Dictionary = store.story_by_id(str(report.get("story_id", "")))
		if story.is_empty():
			continue
		var case_data := _find_case(str(story.get("id", "")), reason)
		if case_data.is_empty():
			case_data = _new_case(story, reason, str(report.get("evidence", "")), str(report.get("chapter_numbers", "")), str(report.get("scope", "story")), "")
			cases.push_front(case_data)
		if not _has_reporter(case_data, "reader_demo"):
			case_data["reporters"].append({
				"user_id": "reader_demo",
				"name": "Độc giả thường",
				"valid": true,
				"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
				"locked": true,
				"settled": false,
				"refunded": false,
				"at": _now()
			})
		report["report_center_case_id"] = str(case_data.get("id", ""))
		touched = true
	if touched:
		store.call("_save")


func _new_case(story: Dictionary, reason: String, evidence: String, chapters: String, scope: String, source: String) -> Dictionary:
	var now := _now()
	var reason_code := StoryOriginEngine.normalize_reason(reason)
	var story_origin := StoryOriginEngine.origin_of_story(story)
	var story_source := StoryOriginEngine.source_of_story(story)
	var case_id := "case_%s_%d_%d" % [str(story.get("id", "story")).replace("story_", ""), absi(reason_code.hash()) % 997, now]
	return {
		"id": case_id,
		"story_id": str(story.get("id", "")),
		"story_slug": str(story.get("slug", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"author": str(story.get("author", "Tác giả")),
		"author_user_id": ReportCenterData.author_user_id_for(str(story.get("author", ""))),
		"reason": StoryOriginEngine.reason_filter_label(reason_code),
		"reason_code": reason_code,
		"reason_label": StoryOriginEngine.reason_label(reason_code),
		"origin": story_origin,
		"web2_source": story_source,
		"scope": scope,
		"chapters": chapters if scope == "chapter" else "Cả bộ truyện",
		"evidence": evidence,
		"source": source,
		"window_started_at": now,
		"window_deadline": ReportCenterEngine.window_deadline(now),
		"reporters": [],
		"stage": ReportCenterTypes.STAGE_COLLECT,
		"status": ReportCenterTypes.STATUS_COLLECTING,
		"l1": ReportCenterData._empty_l1(),
		"appeal": ReportCenterData._empty_appeal(),
		"final": {},
		"resolution": {},
		"story_deposit_ink": ReportCenterTypes.STORY_DEPOSIT_INK,
		"deposit_started_at": now,
		"deposit_due_at": now + ReportCenterTypes.STORY_DEPOSIT_DAYS * 86400,
		"deposit_state": "Đang giữ · chu kỳ 90 ngày",
		"seeded": false
	}


func _find_case(story_id: String, reason: String) -> Dictionary:
	var wanted := StoryOriginEngine.normalize_reason(reason)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		var existing := StoryOriginEngine.normalize_reason(case_data.get("reason_code", case_data.get("reason", "")))
		if existing == wanted:
			return case_data
	return {}


func _has_reporter(case_data: Dictionary, user_id: String) -> bool:
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) == TYPE_DICTIONARY and str(reporter.get("user_id", "")) == user_id:
			return true
	return false


func _stage_deadline(case_data: Dictionary) -> int:
	match case_stage(case_data):
		ReportCenterTypes.STAGE_COLLECT:
			return int(case_data.get("window_deadline", 0))
		ReportCenterTypes.STAGE_L1:
			return int(l1_of(case_data).get("deadline", 0))
		ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STAGE_REVIEW:
			return int(appeal_of(case_data).get("deadline", 0))
	return 0


func _sort_deadline(case_data: Dictionary) -> int:
	var deadline := _stage_deadline(case_data)
	return deadline if deadline > 0 else 4102444800


func _append_ledger(kind: String, label_text: String, amount_ink: float, case_id: String, detail: String) -> void:
	ledger.append({
		"at": _now(),
		"kind": kind,
		"label": label_text,
		"amount_ink": snappedf(amount_ink, 0.01),
		"case_id": case_id,
		"detail": detail
	})
	if ledger.size() > 160:
		ledger = ledger.slice(ledger.size() - 160, ledger.size())


func _duration(seconds_left: int) -> String:
	if seconds_left <= 0:
		return "0 phút"
	var hours := floori(float(seconds_left) / 3600.0)
	var minutes := floori(float(seconds_left % 3600) / 60.0)
	if hours >= 24:
		return "%d ngày %d giờ" % [floori(float(hours) / 24.0), hours % 24]
	if hours <= 0:
		return "%d phút" % minutes
	return "%d giờ %d phút" % [hours, minutes]


func _date_text(ts: int) -> String:
	if ts <= 0:
		return "—"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(ts + bias)
	return "%02d/%02d · %02d:%02d" % [int(d.get("day", 1)), int(d.get("month", 1)), int(d.get("hour", 0)), int(d.get("minute", 0))]


func _now() -> int:
	return int(Time.get_unix_time_from_system())
