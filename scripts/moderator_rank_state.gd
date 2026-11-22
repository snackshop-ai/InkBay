class_name ModeratorRankState
extends RefCounted

signal changed
signal rank_event(event: Dictionary)

const SAVE_PATH := "user://moderator_rank.json"
const SEED_VERSION := 2
const MAX_EVENTS := 12

var user_id := "reader_demo"
var profiles: Dictionary = {}
var last_message := ""


func initialize(p_user_id: String) -> void:
	_load()
	user_id = p_user_id
	_ensure_user(user_id)


func set_user(p_user_id: String) -> void:
	user_id = p_user_id
	_ensure_user(user_id)


func current() -> Dictionary:
	return _ensure_user(user_id)


func refresh() -> bool:
	var profile := current().duplicate(true)
	var now := _now()
	if str(profile.get("status", ModeratorRankTypes.STATUS_ACTIVE)) == ModeratorRankTypes.STATUS_AUTO_PAUSED and int(profile.get("auto_pause_until", 0)) <= now:
		profile["status"] = ModeratorRankTypes.STATUS_ACTIVE
		profile["auto_pause_until"] = 0
		profiles[user_id] = profile
		_save()
		changed.emit()
		return true
	return false


func display_name() -> String:
	return str(ReportCenterData.profile(user_id).get("name", "Độc giả"))


# ---------------------------------------------------------------- status

func status() -> String:
	return ModeratorRankEngine.status_of(current(), _now())


func tier() -> int:
	return int(current().get("tier", ModeratorRankTypes.TIER_APPRENTICE))


func weight_x() -> String:
	return ModeratorRankTypes.weight_x(tier())


func metrics() -> Dictionary:
	return ModeratorRankEngine.metrics(current())


func decision() -> Dictionary:
	return ModeratorRankEngine.evaluate(current(), _now())


func requirements() -> Dictionary:
	return ModeratorRankEngine.requirements_for(tier())


func public_code(case_id: String) -> String:
	return ModeratorRankEngine.session_code(case_id, user_id, tier())


func profile_for(target_user_id: String) -> Dictionary:
	return _ensure_user(target_user_id).duplicate(true)


func status_for(target_user_id: String, at: int = 0) -> String:
	var now := _now() if at <= 0 else at
	return ModeratorRankEngine.status_of(_ensure_user(target_user_id), now)


func convert_role_for(target_user_id: String, role: String, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var profile := _ensure_user(target_user_id).duplicate(true)
	var state := ModeratorRankEngine.status_of(profile, now)
	if state == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		return {"ok": true, "already_locked": true, "message": "Hồ sơ kiểm duyệt đã khóa do xung đột lợi ích.", "conflict_role": str(profile.get("conflict_role", ""))}
	if role != ModeratorRankTypes.ROLE_AUTHOR and role != ModeratorRankTypes.ROLE_TRANSLATOR:
		return {"ok": false, "message": "Vai trò chuyển đổi không hợp lệ."}
	profile["status"] = ModeratorRankTypes.STATUS_LOCKED_CONFLICT
	profile["conflict_role"] = role
	profile["conflict_at"] = now
	profile["accepting"] = false
	profile["auto_pause_until"] = 0
	var role_label := "Tác giả" if role == ModeratorRankTypes.ROLE_AUTHOR else "Dịch giả"
	var deposit := ModeratorRankTypes.AUTHOR_DEPOSIT_INK if role == ModeratorRankTypes.ROLE_AUTHOR else ModeratorRankTypes.TRANSLATOR_DEPOSIT_INK
	var event := {
		"type": "conflict_lock",
		"at": now,
		"from_tier": int(profile.get("tier", 1)),
		"to_tier": int(profile.get("tier", 1)),
		"title": "Đã khóa kiểm duyệt · Xung đột lợi ích",
		"body": "Bạn vừa nhận huy hiệu %s. Hệ thống chuyển sang LOCKED_CONFLICT_OF_INTEREST, đóng nhận ca mới và giữ nguyên lịch sử. Ca đang mở vẫn được hoàn tất." % role_label,
	}
	_append_events(profile, [event])
	profiles[target_user_id] = profile
	last_message = str(event["title"])
	_save()
	changed.emit()
	rank_event.emit(event)
	return {"ok": true, "already_locked": false, "message": str(event["title"]), "event": event, "conflict_role": role}


func accuracy_percent() -> int:
	return ModeratorRankEngine.ratio_percent(float(metrics().get("accuracyRate", 0.0)))


func total_resolved() -> int:
	return int(metrics().get("totalResolvedCases", 0))


func is_locked() -> bool:
	return status() == ModeratorRankTypes.STATUS_LOCKED_CONFLICT


func is_role_ineligible() -> bool:
	return status() == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE


func is_paused() -> bool:
	return status() == ModeratorRankTypes.STATUS_AUTO_PAUSED


func can_moderate() -> bool:
	return not is_locked() and not is_role_ineligible()


func accepting() -> bool:
	if not can_moderate():
		return false
	if is_paused():
		return false
	return bool(current().get("accepting", true))


func can_take_new_shift() -> bool:
	return accepting()


func pause_seconds_left() -> int:
	return maxi(0, int(current().get("auto_pause_until", 0)) - _now())


func lock_reason_for(target_user_id: String) -> String:
	var profile := _ensure_user(target_user_id)
	var state := ModeratorRankEngine.status_of(profile, _now())
	if state == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		var conflict := str(profile.get("conflict_role", ""))
		var conflict_label := "Tác giả" if conflict == ModeratorRankTypes.ROLE_AUTHOR else "Dịch giả"
		return "LOCKED_CONFLICT_OF_INTEREST · Huy hiệu %s đã khóa quyền nhận ca mới; lịch sử giữ nguyên và ca đang mở được hoàn tất." % conflict_label
	if state == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return "Chỉ độc giả thuần túy (không huy hiệu Tác giả hoặc Dịch giả) mới được kích hoạt hồ sơ Kiểm duyệt viên."
	if state == ModeratorRankTypes.STATUS_AUTO_PAUSED:
		return "AUTO_PAUSED_24H · Hồ sơ đang tạm dừng nhận ca."
	return ""


func lock_reason() -> String:
	var profile := current()
	var state := status()
	if state == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		var role := str(profile.get("conflict_role", ""))
		var role_label := "Tác giả" if role == ModeratorRankTypes.ROLE_AUTHOR else "Dịch giả"
		return "LOCKED_CONFLICT_OF_INTEREST · Bạn đã nhận huy hiệu %s. Mọi ca mới đã đóng; lịch sử kiểm duyệt được giữ nguyên và chỉ ca đang mở mới được hoàn tất." % role_label
	if state == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return "Chỉ độc giả thuần túy (không huy hiệu Tác giả hoặc Dịch giả) mới được kích hoạt hồ sơ Kiểm duyệt viên."
	if state == ModeratorRankTypes.STATUS_AUTO_PAUSED:
		return "AUTO_PAUSED_24H · Bạn đã bỏ lỡ 2 ca liên tiếp. Còn %s trước khi có thể bật lại nhận ca." % _duration(pause_seconds_left())
	return ""


func set_accepting(value: bool) -> Dictionary:
	var profile := current().duplicate(true)
	var state := status()
	if state == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		return {"ok": false, "message": lock_reason()}
	if state == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return {"ok": false, "message": lock_reason()}
	if value and state == ModeratorRankTypes.STATUS_AUTO_PAUSED:
		return {"ok": false, "message": "Công tắc nhận ca bị khóa thêm %s do bỏ lỡ 2 ca liên tiếp." % _duration(pause_seconds_left())}
	profile["accepting"] = value
	profiles[user_id] = profile
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã %s nhận ca kiểm duyệt mới." % ("bật" if value else "tắt")}


# ---------------------------------------------------------------- assignments

func register_assignment(case_id: String, tier_value: int, deadline: int, at: int = 0) -> bool:
	if case_id.is_empty() or not can_moderate():
		return false
	var profile := current().duplicate(true)
	var assignments: Dictionary = profile.get("assignments", {}).duplicate(true)
	if assignments.has(case_id):
		var existing: Dictionary = assignments[case_id]
		if str(existing.get("status", "")) == "open" and deadline > int(existing.get("deadline", 0)):
			existing["deadline"] = deadline
			existing["tier"] = tier_value
			assignments[case_id] = existing
			profile["assignments"] = assignments
			profiles[user_id] = profile
			_save()
		return false
	var now := _now() if at <= 0 else at
	assignments[case_id] = {
		"tier": tier_value,
		"assigned_at": now,
		"deadline": deadline,
		"status": "open",
	}
	profile["assignments"] = assignments
	profile["assigned_total"] = int(profile.get("assigned_total", 0)) + 1
	profiles[user_id] = profile
	_save()
	return true


func assignment(case_id: String) -> Dictionary:
	var assignments: Dictionary = current().get("assignments", {})
	var found: Variant = assignments.get(case_id, {})
	return found.duplicate(true) if typeof(found) == TYPE_DICTIONARY else {}


func has_open_assignment(case_id: String) -> bool:
	var found := assignment(case_id)
	return not found.is_empty() and str(found.get("status", "")) == "open"


func open_assignment_ids() -> Array:
	var out: Array = []
	var assignments: Dictionary = current().get("assignments", {})
	for case_id in assignments.keys():
		var entry: Variant = assignments[case_id]
		if typeof(entry) == TYPE_DICTIONARY and str(entry.get("status", "")) == "open":
			out.append(str(case_id))
	return out


func close_assignment(case_id: String, status_value: String = "closed") -> void:
	var profile := current().duplicate(true)
	var assignments: Dictionary = profile.get("assignments", {}).duplicate(true)
	if not assignments.has(case_id):
		return
	var entry: Dictionary = assignments[case_id]
	entry["status"] = status_value
	assignments[case_id] = entry
	profile["assignments"] = assignments
	profiles[user_id] = profile
	_save()


func can_vote_case(case_id: String) -> bool:
	if not can_moderate():
		return has_open_assignment(case_id)
	if has_open_assignment(case_id):
		return true
	return accepting()


# ---------------------------------------------------------------- outcomes

func record_resolution(case_id: String, tier_value: int, verdict: String, final_verdict: String, on_time: bool, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var result := ModeratorRankEngine.record_resolution(current(), {
		"case_id": case_id,
		"tier": tier_value,
		"verdict": verdict,
		"final_verdict": final_verdict,
		"on_time": on_time,
	}, now, false)
	if bool(result.get("duplicate", false)):
		return {"ok": false, "duplicate": true, "message": "Ca này đã được ghi vào hồ sơ uy tín trước đó."}
	_commit(result, now)
	close_assignment(case_id, "resolved")
	return {
		"ok": true,
		"correct": bool(result.get("correct", false)),
		"events": result.get("events", []),
		"metrics": result.get("metrics", {}),
		"tier": tier(),
		"message": last_message,
	}


func record_timeout(case_id: String = "", at: int = 0, counts_as_assignment: bool = false) -> Dictionary:
	var now := _now() if at <= 0 else at
	var result := ModeratorRankEngine.record_timeout(current(), now, counts_as_assignment)
	if not case_id.is_empty():
		close_assignment(case_id, "timed_out")
	var events: Array = result.get("events", [])
	if not events.is_empty():
		events[0]["case_id"] = case_id
	_commit(result, now, events)
	return {
		"ok": true,
		"events": events,
		"metrics": result.get("metrics", {}),
		"paused": is_paused(),
		"message": last_message,
	}


func record_rule_violation(at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var result := ModeratorRankEngine.record_rule_violation(current(), now)
	_commit(result, now)
	return {"ok": true, "message": last_message, "metrics": result.get("metrics", {})}


func clear_conflict_lock(purge_events: bool = false) -> Dictionary:
	var profile := current().duplicate(true)
	var locked := str(profile.get("status", "")) == ModeratorRankTypes.STATUS_LOCKED_CONFLICT
	var has_conflict_events := false
	for event in profile.get("events", []):
		if str(event.get("type", "")) == "conflict_lock":
			has_conflict_events = true
			break
	if not locked and not (purge_events and has_conflict_events):
		return {"ok": true, "already_clear": true}
	if locked:
		profile["status"] = ModeratorRankTypes.STATUS_ACTIVE
		profile["conflict_role"] = ""
		profile["conflict_at"] = 0
		profile["accepting"] = true
	if purge_events and has_conflict_events:
		var kept: Array = []
		for event in profile.get("events", []):
			if str(event.get("type", "")) == "conflict_lock":
				continue
			kept.append(event)
		profile["events"] = kept
	profiles[user_id] = profile
	last_message = "Đã mở lại hồ sơ kiểm duyệt cho vai Độc giả."
	_save()
	changed.emit()
	return {"ok": true, "already_clear": false, "message": last_message}


func convert_role(role: String, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var profile := current().duplicate(true)
	var state := status_of_profile(profile, now)
	if state == ModeratorRankTypes.STATUS_LOCKED_CONFLICT:
		return {"ok": false, "message": "Hồ sơ kiểm duyệt đã bị khóa do xung đột lợi ích."}
	if state == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
		return {"ok": false, "message": lock_reason()}
	if role != ModeratorRankTypes.ROLE_AUTHOR and role != ModeratorRankTypes.ROLE_TRANSLATOR:
		return {"ok": false, "message": "Vai trò chuyển đổi không hợp lệ."}
	profile["status"] = ModeratorRankTypes.STATUS_LOCKED_CONFLICT
	profile["conflict_role"] = role
	profile["conflict_at"] = now
	profile["accepting"] = false
	profile["auto_pause_until"] = 0
	var role_label := "Tác giả" if role == ModeratorRankTypes.ROLE_AUTHOR else "Dịch giả"
	var deposit := ModeratorRankTypes.AUTHOR_DEPOSIT_INK if role == ModeratorRankTypes.ROLE_AUTHOR else ModeratorRankTypes.TRANSLATOR_DEPOSIT_INK
	var event := {
		"type": "conflict_lock",
		"at": now,
		"from_tier": int(profile.get("tier", 1)),
		"to_tier": int(profile.get("tier", 1)),
		"title": "Đã khóa kiểm duyệt · Xung đột lợi ích",
		"body": "Bạn vừa đăng ký huy hiệu %s (cọc %s INK). Hệ thống chuyển sang LOCKED_CONFLICT_OF_INTEREST, đóng nhận ca mới và giữ nguyên lịch sử." % [role_label, UiKit.token(deposit)],
	}
	_append_events(profile, [event])
	profiles[user_id] = profile
	last_message = str(event["title"])
	_save()
	changed.emit()
	rank_event.emit(event)
	return {"ok": true, "message": str(event["title"]), "event": event}


func simulate_correct(at: int = 0) -> Dictionary:
	return _simulate(true, at)


func simulate_wrong(at: int = 0) -> Dictionary:
	return _simulate(false, at)


func simulate_timeout(at: int = 0) -> Dictionary:
	return record_timeout("", at, true)


func reset_current() -> Dictionary:
	profiles.erase(user_id)
	_ensure_user(user_id)
	last_message = "Đã đặt lại hồ sơ mô phỏng về dữ liệu gốc."
	_save()
	changed.emit()
	return {"ok": true, "message": last_message}


# ---------------------------------------------------------------- events

func recent_events(limit: int = 4) -> Array:
	var events: Array = current().get("events", [])
	var from_index := maxi(0, events.size() - limit)
	return events.slice(from_index, events.size())


func clear_events() -> void:
	var profile := current().duplicate(true)
	profile["events"] = []
	profiles[user_id] = profile
	_save()
	changed.emit()


func history() -> Array:
	return current().get("history", []).duplicate(true)


func status_of_profile(profile: Dictionary, now: int) -> String:
	return ModeratorRankEngine.status_of(profile, now)


# ---------------------------------------------------------------- internals

func _simulate(correct: bool, at: int) -> Dictionary:
	var now := _now() if at <= 0 else at
	if not can_moderate():
		return {"ok": false, "message": lock_reason()}
	var tier_value := tier()
	var final_verdict := "violation"
	var verdict := final_verdict if correct else "clean"
	var case_id := "sim_%s_%d_%d" % [user_id, now, randi() % 100000]
	var result := ModeratorRankEngine.record_resolution(current(), {
		"case_id": case_id,
		"tier": tier_value,
		"verdict": verdict,
		"final_verdict": final_verdict,
		"on_time": true,
	}, now, true)
	_commit(result, now)
	return {
		"ok": true,
		"correct": correct,
		"events": result.get("events", []),
		"metrics": result.get("metrics", {}),
		"tier": tier(),
		"message": last_message,
	}


func _commit(result: Dictionary, now: int, events_override: Array = []) -> void:
	var profile: Dictionary = result.get("profile", current()).duplicate(true)
	var events: Array = events_override if not events_override.is_empty() else result.get("events", [])
	_append_events(profile, events)
	var history_rows: Array = profile.get("history", []).duplicate(true)
	if not events.is_empty():
		var latest: Dictionary = events[events.size() - 1]
		history_rows.append({
			"at": now,
			"tier": int(profile.get("tier", 1)),
			"type": str(latest.get("type", "info")),
			"title": str(latest.get("title", "Cập nhật cấp bậc")),
			"metrics": ModeratorRankEngine.metrics(profile),
		})
		if history_rows.size() > 40:
			history_rows = history_rows.slice(history_rows.size() - 40, history_rows.size())
	profile["history"] = history_rows
	profiles[user_id] = profile
	if events.is_empty():
		last_message = "Đã cập nhật chỉ số: %d ca · chính xác %d%% · đúng hạn %d%%." % [
			int(profile.get("records", []).size()),
			ModeratorRankEngine.ratio_percent(float(ModeratorRankEngine.metrics(profile).get("accuracyRate", 1.0))),
			ModeratorRankEngine.ratio_percent(float(ModeratorRankEngine.metrics(profile).get("onTimeCompletionRate", 1.0))),
		]
	else:
		last_message = str(events[events.size() - 1].get("title", "Đã cập nhật cấp bậc"))
	_save()
	changed.emit()
	for event in events:
		rank_event.emit(event)


func _append_events(profile: Dictionary, events: Array) -> void:
	if events.is_empty():
		return
	var stored: Array = profile.get("events", []).duplicate(true)
	for event in events:
		if typeof(event) == TYPE_DICTIONARY:
			stored.append(event)
	if stored.size() > MAX_EVENTS:
		stored = stored.slice(stored.size() - MAX_EVENTS, stored.size())
	profile["events"] = stored


func _ensure_user(id: String) -> Dictionary:
	if not profiles.has(id):
		profiles[id] = _seed_profile(id, _now())
		_save()
	var found: Variant = profiles.get(id, {})
	if typeof(found) == TYPE_DICTIONARY:
		return found
	profiles[id] = _seed_profile(id, _now())
	return profiles[id]


func _seed_profile(id: String, now: int) -> Dictionary:
	var base := ReportCenterData.profile(id)
	var base_tier := int(base.get("tier", ModeratorRankTypes.TIER_APPRENTICE))
	var ineligible := bool(base.get("author", false)) or bool(base.get("translator", false))
	var spec := _seed_spec(id, base_tier)
	var total := int(spec.get("total", 0))
	var correct := int(spec.get("correct", 0))
	var split: Dictionary = spec.get("split", {})
	var wrong: Array = spec.get("wrong_indices", [])
	var records: Array = []
	var tier_sequence: Array = []
	for tier_key in [1, 2, 3]:
		for _i in int(split.get(tier_key, 0)):
			tier_sequence.append(tier_key)
	for index in total:
		var record_tier := int(tier_sequence[index]) if index < tier_sequence.size() else base_tier
		var is_correct := not wrong.has(index)
		var final_verdict := "violation" if index % 2 == 0 else "clean"
		var verdict := final_verdict if is_correct else ("clean" if final_verdict == "violation" else "violation")
		records.append({
			"case_id": "seed_%s_%03d" % [id, index],
			"tier": record_tier,
			"weight_permille": ModeratorRankTypes.weight_permille(record_tier),
			"verdict": verdict,
			"final_verdict": final_verdict,
			"correct": is_correct,
			"on_time": true,
			"resolved_at": now - (total - index) * 3600,
		})
	var assigned := total + int(spec.get("timeouts", 0))
	return {
		"user_id": id,
		"tier": base_tier,
		"status": ModeratorRankTypes.STATUS_INELIGIBLE_ROLE if ineligible else ModeratorRankTypes.STATUS_ACTIVE,
		"records": records,
		"assigned_total": assigned,
		"timeouts_total": int(spec.get("timeouts", 0)),
		"consecutive_timeouts": 0,
		"accepting": not ineligible,
		"auto_pause_until": 0,
		"last_timeout_at": 0,
		"last_pause_at": 0,
		"last_demotion_at": 0,
		"last_promotion_at": 0,
		"last_violation_at": 0,
		"rule_violations": 0,
		"promotion_hold_until": 0,
		"conflict_role": "",
		"conflict_at": 0,
		"assignments": {},
		"events": [],
		"history": [],
		"seeded_correct": correct,
	}


func _seed_spec(id: String, base_tier: int) -> Dictionary:
	match id:
		"reader_demo":
			return {"total": 9, "correct": 8, "split": {1: 9}, "wrong_indices": [0], "timeouts": 0}
		"reader_tier2":
			return {"total": 34, "correct": 32, "split": {1: 14, 2: 20}, "wrong_indices": [0, 20], "timeouts": 1}
		"reader_tier3":
			return {"total": 142, "correct": 138, "split": {1: 40, 2: 45, 3: 57}, "wrong_indices": [0, 10, 40, 70], "timeouts": 6}
		_:
			return {"total": 0, "correct": 0, "split": {base_tier: 0}, "wrong_indices": [], "timeouts": 0}


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	if int(parsed.get("seed_version", 0)) != SEED_VERSION:
		return
	var saved: Variant = parsed.get("profiles", {})
	if typeof(saved) == TYPE_DICTIONARY:
		profiles = saved


func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"seed_version": SEED_VERSION,
		"profiles": profiles,
	}))
	file.close()


func _duration(seconds_left: int) -> String:
	if seconds_left <= 0:
		return "0 phút"
	var hours := floori(float(seconds_left) / 3600.0)
	var minutes := floori(float(seconds_left % 3600) / 60.0)
	if hours > 0:
		return "%d giờ %d phút" % [hours, minutes]
	return "%d phút" % minutes


func _now() -> int:
	return int(Time.get_unix_time_from_system())
