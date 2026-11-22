class_name TranslatorCertState
extends RefCounted

# Lưu trạng thái Chứng chỉ Dịch giả: hồ sơ theo cặp ngôn ngữ, câu đã gặp,
# cooldown thi lại và sổ cái sự kiện. Không phát INK, không đụng ví.

signal changed

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")

const SAVE_PATH := "user://translator_cert_save.json"
const SAVE_VERSION := 1

var records: Dictionary = {}
var seen: Dictionary = {}
var ledger: Array = []
var user_id := "reader_demo"


func initialize(p_user_id: String = "reader_demo") -> void:
	user_id = p_user_id
	_load()


func record_for(pair: String) -> Dictionary:
	return records.get(pair, {})


func status(pair: String) -> String:
	return str(record_for(pair).get("status", T.STATUS_NONE))


func best_score(pair: String) -> float:
	return float(record_for(pair).get("best_score", 0.0))


func attempts(pair: String) -> int:
	return int(record_for(pair).get("attempts", 0))


func cert_code(pair: String) -> String:
	return str(record_for(pair).get("cert_code", ""))


func cooldown_remaining(pair: String, now: int = -1) -> int:
	var stamp := int(record_for(pair).get("cooldown_until", 0))
	var current := CertEngine.now_unix() if now < 0 else now
	return maxi(0, stamp - current)


func can_start(pair: String, now: int = -1) -> bool:
	if not Bank.is_open(pair):
		return false
	return cooldown_remaining(pair, now) <= 0


func can_apply(pair: String) -> bool:
	return status(pair) == T.STATUS_ACTIVE


func active_pairs() -> Array:
	var out: Array = []
	for pair in records.keys():
		if str(records[pair].get("status", "")) == T.STATUS_ACTIVE:
			out.append(pair)
	return out


func has_active_cert() -> bool:
	return not active_pairs().is_empty()


func seen_keys(pair: String) -> Array:
	var keys: Array = seen.get(pair, [])
	return keys.duplicate()


func remember(pair: String, keys: Array) -> void:
	var current: Array = seen.get(pair, [])
	var known := {}
	for entry in current:
		known[str(entry)] = true
	for entry in keys:
		if not known.has(str(entry)):
			current.append(str(entry))
			known[str(entry)] = true
	seen[pair] = current
	_save()


func next_seed(pair: String) -> int:
	var base := CertEngine.now_unix() + attempts(pair) * 7919 + pair.hash()
	return absi(base)


func apply_result(pair: String, result: Dictionary, now: int = -1) -> Dictionary:
	var current := CertEngine.now_unix() if now < 0 else now
	var record: Dictionary = records.get(pair, {
		"status": T.STATUS_NONE,
		"best_score": 0.0,
		"attempts": 0,
		"last_score": 0.0,
		"last_decision": "",
		"last_at": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	})
	var score := float(result.get("score", 0.0))
	var decision := str(result.get("decision", T.DECISION_FAIL))
	record["attempts"] = int(record.get("attempts", 0)) + 1
	record["last_score"] = score
	record["last_decision"] = decision
	record["last_at"] = current
	record["best_score"] = maxf(float(record.get("best_score", 0.0)), score)
	var activated := false
	if decision == T.DECISION_PASS or decision == T.DECISION_PANEL_PASS:
		record["status"] = T.STATUS_ACTIVE
		record["cooldown_until"] = 0
		if int(record.get("issued_at", 0)) == 0 or str(record.get("cert_code", "")).is_empty():
			record["issued_at"] = current
			record["cert_code"] = CertEngine.cert_code(pair, current)
		activated = true
		ledger.push_front({
			"kind": "cert_issued",
			"pair": pair,
			"label": "Đạt chứng chỉ %s · %s/100" % [T.pair_short(pair), UiKit.token(score)],
			"at": current
		})
	else:
		record["cooldown_until"] = current + T.COOLDOWN_SECONDS
		ledger.push_front({
			"kind": "exam_failed",
			"pair": pair,
			"label": "Chưa đạt %s · %s/100 · chờ 72 giờ" % [T.pair_short(pair), UiKit.token(score)],
			"at": current
		})
	records[pair] = record
	ledger = ledger.slice(0, 40)
	_save()
	changed.emit()
	return {"activated": activated, "cooldown_until": int(record.get("cooldown_until", 0)), "record": record}


func set_status(pair: String, status_key: String, reason: String = "") -> Dictionary:
	var record: Dictionary = records.get(pair, {
		"status": T.STATUS_NONE,
		"best_score": 0.0,
		"attempts": 0,
		"last_score": 0.0,
		"last_decision": "",
		"last_at": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	})
	record["status"] = status_key
	if status_key == T.STATUS_ACTIVE and str(record.get("cert_code", "")).is_empty():
		record["cert_code"] = CertEngine.cert_code(pair, CertEngine.now_unix())
		record["issued_at"] = CertEngine.now_unix()
	if status_key == T.STATUS_REVOKED:
		record["cooldown_until"] = 0
	records[pair] = record
	ledger.push_front({
		"kind": "status_change",
		"pair": pair,
		"label": "%s → %s%s" % [T.pair_short(pair), T.status_label(status_key), (" · " + reason) if not reason.is_empty() else ""],
		"at": CertEngine.now_unix()
	})
	ledger = ledger.slice(0, 40)
	_save()
	changed.emit()
	return record


func reset_demo() -> void:
	records = {}
	seen = {}
	ledger = []
	_save()
	changed.emit()


func _save() -> void:
	var payload := {
		"version": SAVE_VERSION,
		"user_id": user_id,
		"records": records,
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
	var raw_records: Variant = data.get("records", {})
	records = raw_records if typeof(raw_records) == TYPE_DICTIONARY else {}
	var raw_seen: Variant = data.get("seen", {})
	seen = raw_seen if typeof(raw_seen) == TYPE_DICTIONARY else {}
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
	user_id = str(data.get("user_id", user_id))
