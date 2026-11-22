class_name ModeratorCertState
extends RefCounted

# Lưu hồ sơ Chứng chỉ Người kiểm duyệt: cấp bậc, ngôn ngữ bản địa đã đạt,
# câu đã gặp, cooldown thi lại và sổ sự kiện. Không phát INK, không đụng ví.

signal changed

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")
const CertEngine = preload("res://scripts/moderator_cert_engine.gd")

const SAVE_PATH := "user://moderator_cert_save.json"
const SAVE_VERSION := 1

var profile: Dictionary = {}
var seen: Dictionary = {}
var ledger: Array = []
var user_id := "reader_demo"


func initialize(p_user_id: String = "reader_demo") -> void:
	user_id = p_user_id
	profile = _blank()
	_load()


func _blank() -> Dictionary:
	return {
		"status": T.STATUS_NONE,
		"tier": T.TIER_NONE,
		"languages": [],
		"best_score": 0.0,
		"last_score": 0.0,
		"last_decision": "",
		"attempts": 0,
		"last_at": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	}


func status() -> String:
	return str(profile.get("status", T.STATUS_NONE))


func tier() -> int:
	return int(profile.get("tier", T.TIER_NONE))


func tier_label() -> String:
	return T.tier_label(tier())


func languages() -> Array:
	var found: Array = profile.get("languages", [])
	return found.duplicate()


func languages_text() -> String:
	var out: Array = []
	for code in languages():
		out.append(T.language_short(str(code)))
	return " · ".join(PackedStringArray(out)) if not out.is_empty() else "—"


func has_active_cert() -> bool:
	return status() in [T.STATUS_LEVEL_1, T.STATUS_LEVEL_2, T.STATUS_LEVEL_3]


func cert_code() -> String:
	return str(profile.get("cert_code", ""))


func best_score() -> float:
	return float(profile.get("best_score", 0.0))


func attempts() -> int:
	return int(profile.get("attempts", 0))


func cooldown_remaining(now: int = -1) -> int:
	var stamp := int(profile.get("cooldown_until", 0))
	var current := CertEngine.now_unix() if now < 0 else now
	return maxi(0, stamp - current)


func eligible(has_author: bool, has_translator: bool) -> Dictionary:
	return CertEngine.eligible(has_author, has_translator)


func can_start(has_author: bool, has_translator: bool, now: int = -1) -> bool:
	if not bool(eligible(has_author, has_translator).get("ok", false)):
		return false
	return cooldown_remaining(now) <= 0


func start_block_reason(has_author: bool, has_translator: bool) -> String:
	var check: Dictionary = eligible(has_author, has_translator)
	if not bool(check.get("ok", false)):
		return str(check.get("reason", ""))
	var wait := cooldown_remaining()
	if wait > 0:
		return "Lần trượt gần nhất khóa thi lại thêm %s." % CertEngine.format_remaining(wait)
	return ""


func seen_keys() -> Array:
	return seen.keys()


func remember(keys: Array) -> void:
	for entry in keys:
		seen[str(entry)] = true
	_save()


func next_seed() -> int:
	return absi(CertEngine.now_unix() + attempts() * 7919 + user_id.hash())


func apply_result(result: Dictionary, now: int = -1) -> Dictionary:
	var current := CertEngine.now_unix() if now < 0 else now
	var score := float(result.get("score", 0.0))
	var decision := str(result.get("decision", T.DECISION_FAIL))
	profile["attempts"] = int(profile.get("attempts", 0)) + 1
	profile["last_score"] = score
	profile["last_decision"] = decision
	profile["last_at"] = current
	profile["best_score"] = maxf(float(profile.get("best_score", 0.0)), score)
	var activated := false
	if decision == T.DECISION_PASS:
		activated = true
		var next_tier := maxi(T.TIER_1, tier())
		profile["tier"] = next_tier
		profile["status"] = T.status_for_tier(next_tier)
		profile["languages"] = result.get("languages", ["vi"])
		profile["cooldown_until"] = 0
		if int(profile.get("issued_at", 0)) == 0 or str(profile.get("cert_code", "")).is_empty():
			profile["issued_at"] = current
			profile["cert_code"] = CertEngine.cert_code(current)
		_append("cert_issued", "Đạt Chứng chỉ Kiểm duyệt viên · %s · %s/100 · ngôn ngữ %s" % [T.tier_label(next_tier), UiKit.token(score), languages_text()], current)
	else:
		profile["cooldown_until"] = current + T.COOLDOWN_SECONDS
		_append("exam_failed", "Chưa đạt · %s/100 · chờ 72 giờ" % UiKit.token(score), current)
	_save()
	changed.emit()
	return {"activated": activated, "tier": tier(), "cooldown_until": int(profile.get("cooldown_until", 0)), "record": profile.duplicate(true)}


func set_tier(tier_value: int, reason: String = "") -> Dictionary:
	var clamped := clampi(tier_value, T.TIER_1, T.TIER_MAX)
	profile["tier"] = clamped
	profile["status"] = T.status_for_tier(clamped)
	profile["cooldown_until"] = 0
	if str(profile.get("cert_code", "")).is_empty():
		profile["cert_code"] = CertEngine.cert_code(CertEngine.now_unix())
		profile["issued_at"] = CertEngine.now_unix()
	if languages().is_empty():
		profile["languages"] = ["vi"]
	_append("promotion", "Chuyển %s%s" % [T.tier_label(clamped), (" · " + reason) if not reason.is_empty() else ""], CertEngine.now_unix())
	_save()
	changed.emit()
	return profile.duplicate(true)


func suspend(reason: String = "") -> Dictionary:
	profile["status"] = T.STATUS_SUSPENDED
	profile["cooldown_until"] = 0
	_append("suspended", "Tạm đình chỉ chứng chỉ kiểm duyệt%s" % ((" · " + reason) if not reason.is_empty() else ""), CertEngine.now_unix())
	_save()
	changed.emit()
	return profile.duplicate(true)


func reset_demo() -> void:
	profile = _blank()
	seen = {}
	ledger = []
	_save()
	changed.emit()


func _append(kind: String, label: String, at: int) -> void:
	ledger.push_front({"kind": kind, "label": label, "at": at})
	ledger = ledger.slice(0, 40)


func _save() -> void:
	var payload := {
		"version": SAVE_VERSION,
		"user_id": user_id,
		"profile": profile,
		"seen": seen,
		"ledger": ledger
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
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
	var raw_profile: Variant = data.get("profile", {})
	if typeof(raw_profile) == TYPE_DICTIONARY:
		var merged := _blank()
		for key in raw_profile.keys():
			merged[key] = raw_profile[key]
		profile = merged
	var raw_seen: Variant = data.get("seen", {})
	seen = raw_seen if typeof(raw_seen) == TYPE_DICTIONARY else {}
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
	user_id = str(data.get("user_id", user_id))
