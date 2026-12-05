class_name TranslatorCertState
extends RefCounted

# Hồ sơ Chứng chỉ Dịch giả theo TỪNG CHIỀU (sourceLang -> targetLang).
# "en->vi" và "vi->en" là hai hồ sơ độc lập: câu đã gặp, cooldown và trạng thái
# đều tách riêng. Không phát INK, không đụng ví, không audio.

signal changed

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")
const Gate = preload("res://scripts/validate_translator_cert_eligibility.gd")
const AssessTypes = preload("res://scripts/assessment_types.gd")
const C = preload("res://scripts/certified_languages.gd")

const SAVE_PREFIX := "user://translator_cert_"
const LEGACY_SAVE_PATH := "user://translator_cert_save.json"
const SAVE_VERSION := 2

var records: Dictionary = {}
var seen: Dictionary = {}
var ledger: Array = []
var user_id := ""
var assessment_state: Variant = null
var native_exam_state: Variant = null
var persist := true
var save_prefix := SAVE_PREFIX
var allow_legacy_import := true


func initialize(p_user_id: String = "") -> void:
	user_id = p_user_id
	_load()


func set_user(p_user_id: String) -> void:
	if user_id == p_user_id:
		return
	user_id = p_user_id
	records = {}
	seen = {}
	ledger = []
	_load()
	changed.emit()


func bind_assessment(state: Variant) -> void:
	assessment_state = state
	changed.emit()


func bind_native_exam(state: Variant) -> void:
	native_exam_state = state
	changed.emit()


# ---------------------------------------------------------------- chiều dịch

func normalize(value: Variant) -> String:
	return T.normalize_direction(value)


func source_of(value: Variant) -> String:
	return T.direction_source(normalize(value))


func target_of(value: Variant) -> String:
	return T.direction_target(normalize(value))


func language_of(value: Variant) -> String:
	return target_of(value)


func record_key(value: Variant) -> String:
	return normalize(value)


# ---------------------------------------------------------------- ngôn ngữ bản địa

## Chỉ đọc trạng thái NATIVE có BẰNG CHỨNG thật. Dữ liệu seed/preview/QA và
# appLanguage không bao giờ mở cổng; kho chưa bind thì fail-closed.
func _store_evidence(store: Variant, code: String) -> String:
	if store == null:
		return "NONE"
	if store.has_method("native_evidence_status"):
		return C.normalize_status(store.call("native_evidence_status", code))
	if store.has_method("language_status"):
		return C.normalize_status(store.call("language_status", code))
	if store.has_method("status"):
		return C.normalize_status(store.call("status", code))
	return "NONE"


func native_status_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty():
		return AssessTypes.LANG_NOT_STARTED
	var old_status := _store_evidence(assessment_state, code)
	var new_status := _store_evidence(native_exam_state, code)
	if old_status == AssessTypes.LANG_ACTIVE or new_status == AssessTypes.LANG_ACTIVE:
		return AssessTypes.LANG_ACTIVE
	if old_status == AssessTypes.LANG_PENDING_REVIEW or new_status == AssessTypes.LANG_PENDING_REVIEW:
		return AssessTypes.LANG_PENDING_REVIEW
	return AssessTypes.LANG_NOT_STARTED


## Cổng NATIVE của một ngôn ngữ làm ĐÍCH: chỉ ACTIVE thật mới mở.
func native_gate_for(language: String) -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {"ok": false, "code": "missing_target", "reason": "Thiếu ngôn ngữ đích của chiều dịch."}
	if assessment_state == null and native_exam_state == null:
		return {"ok": false, "code": "native_store_unbound", "reason": "Chưa nạp kho Chứng chỉ ngôn ngữ bản địa: không thể xác minh NATIVE ACTIVE cho %s." % code.to_upper()}
	var value := native_status_for(code)
	if value == AssessTypes.LANG_ACTIVE:
		return {"ok": true, "code": "native_active", "reason": ""}
	if value == AssessTypes.LANG_PENDING_REVIEW:
		return {"ok": false, "code": "native_pending", "reason": "Bài đánh giá ngôn ngữ %s đang chờ duyệt: tạm khóa làm ngôn ngữ đích." % T.language_label(code)}
	return {"ok": false, "code": "native_required", "reason": "Cần Chứng chỉ ngôn ngữ bản địa ACTIVE của %s trước khi dùng %s làm ngôn ngữ đích." % [T.language_label(code), code.to_upper()]}


func target_allowed(language: String) -> bool:
	return native_status_for(language) == AssessTypes.LANG_ACTIVE


## Danh sách targetLang hợp lệ của đúng user_id hiện tại, giữ thứ tự chuẩn.
func active_native_targets() -> Array:
	var out: Array = []
	for entry in T.language_codes():
		var code := str(entry)
		if not code.is_empty() and target_allowed(code):
			out.append(code)
	return out


func first_active_target() -> String:
	var codes := active_native_targets()
	return str(codes[0]) if not codes.is_empty() else ""


func language_status(value: Variant) -> String:
	return native_status_for(target_of(value))


## Cổng mở bài thi theo NATIVE ACTIVE của đúng ngôn ngữ ĐÍCH.
func language_gate(value: Variant) -> Dictionary:
	return Gate.language_gate(target_of(value), language_status(value))


func native_active(value: Variant) -> bool:
	return native_status_for(target_of(value)) == AssessTypes.LANG_ACTIVE


## Kiểm tra đảo chiều: ngôn ngữ mới làm targetLang phải có NATIVE ACTIVE.
func swap_result(value: Variant) -> Dictionary:
	var key := normalize(value)
	if key.is_empty():
		return {"ok": false, "code": "bad_direction", "direction": "", "reason": "Chiều dịch không hợp lệ."}
	var next := T.swap(key)
	if next.is_empty():
		return {"ok": false, "code": "bad_direction", "direction": "", "reason": "Không thể đảo chiều khi hai ngôn ngữ trùng nhau."}
	var gate := native_gate_for(T.direction_target(next))
	if not bool(gate.get("ok", false)):
		return {"ok": false, "code": "native_inactive", "direction": "", "reason": "Không thể đảo chiều: " + str(gate.get("reason", ""))}
	return {"ok": true, "code": "ok", "direction": next, "reason": ""}


## Cổng duy nhất cho mở bài thi/nộp bài/cấp chứng chỉ. Fail-closed.
func exam_guard(value: Variant, now: int = -1) -> Dictionary:
	var key := normalize(value)
	if key.is_empty():
		return {"ok": false, "code": "bad_direction", "reason": "Chiều dịch không hợp lệ."}
	var gate := native_gate_for(target_of(key))
	if not bool(gate.get("ok", false)):
		return {"ok": false, "code": "native_inactive", "reason": str(gate.get("reason", ""))}
	if not Bank.is_open(key):
		return {"ok": false, "code": "bank_unavailable", "reason": "Chưa có ngân hàng đề cho chiều %s." % T.direction_short(key)}
	var state := status(key)
	if state == T.STATUS_ACTIVE:
		return {"ok": false, "code": "already_active", "reason": "Chiều %s đã có chứng chỉ ACTIVE." % T.direction_short(key)}
	if state == T.STATUS_PENDING_REVIEW:
		return {"ok": false, "code": "pending_review", "reason": "Chiều %s đang chờ hậu kiểm." % T.direction_short(key)}
	var wait := cooldown_remaining(key, now)
	if wait > 0:
		return {"ok": false, "code": "cooldown", "reason": "Thi lại sau %s." % CertEngine.format_remaining(wait)}
	return {"ok": true, "code": "ok", "reason": ""}


# ---------------------------------------------------------------- hồ sơ

func record_for(value: Variant) -> Dictionary:
	var key := normalize(value)
	if key.is_empty():
		return {}
	return records.get(key, {})


func status(value: Variant) -> String:
	return _norm_status(record_for(value).get("status", T.STATUS_NONE))


func best_score(value: Variant) -> float:
	return float(record_for(value).get("best_score", 0.0))


func attempts(value: Variant) -> int:
	return int(record_for(value).get("attempts", 0))


func cert_code(value: Variant) -> String:
	return str(record_for(value).get("cert_code", ""))


func cooldown_remaining(value: Variant, now: int = -1) -> int:
	var stamp := int(record_for(value).get("cooldown_until", 0))
	var current := CertEngine.now_unix() if now < 0 else now
	return maxi(0, stamp - current)


func has_active(value: Variant) -> bool:
	return status(value) == T.STATUS_ACTIVE


func pending_for(value: Variant) -> bool:
	return status(value) == T.STATUS_PENDING_REVIEW


## Đủ điều kiện mở bài thi cho đúng chiều: NATIVE ACTIVE thật của đích, chưa
# ACTIVE/PENDING_REVIEW, có ngân hàng đề và hết cooldown. Fail-closed.
func can_start(value: Variant, now: int = -1) -> bool:
	return bool(exam_guard(value, now).get("ok", false))


## Nhận việc dịch chỉ khi chứng chỉ đúng chiều (source -> target) ACTIVE.
func can_apply(value: Variant) -> bool:
	return status(value) == T.STATUS_ACTIVE


func can_translate_into(source: String, target: String) -> bool:
	return can_apply(T.direction(source, target))


# ---------------------------------------------------------------- tổng hợp theo đích

func record_for_target(language: String) -> Dictionary:
	var target := C.normalize_language(language)
	if target.is_empty():
		return {}
	var active_row: Dictionary = {}
	var pending_row: Dictionary = {}
	for key in records.keys():
		if target_of(str(key)) != target:
			continue
		var row: Dictionary = records[key]
		var state := _norm_status(row.get("status", T.STATUS_NONE))
		if state == T.STATUS_ACTIVE:
			active_row = row
		elif state == T.STATUS_PENDING_REVIEW and pending_row.is_empty():
			pending_row = row
	return active_row if not active_row.is_empty() else pending_row


func status_for_target(language: String) -> String:
	var target := C.normalize_language(language)
	if target.is_empty():
		return T.STATUS_NONE
	var active := false
	var pending := false
	for key in records.keys():
		if target_of(str(key)) != target:
			continue
		var state := _norm_status(records[key].get("status", T.STATUS_NONE))
		if state == T.STATUS_ACTIVE:
			active = true
		elif state == T.STATUS_PENDING_REVIEW:
			pending = true
	if active:
		return T.STATUS_ACTIVE
	if pending:
		return T.STATUS_PENDING_REVIEW
	return T.STATUS_NONE


func cooldown_for_target(language: String, now: int = -1) -> int:
	var stamp := int(record_for_target(language).get("cooldown_until", 0))
	var current := CertEngine.now_unix() if now < 0 else now
	return maxi(0, stamp - current)


func can_take_certificate(language: String) -> bool:
	var code := C.normalize_language(language)
	return can_start(T.direction(T.DEFAULT_SOURCE, code))


func active_pairs() -> Array:
	var out: Array = []
	for key in records.keys():
		if _norm_status(records[key].get("status", "")) == T.STATUS_ACTIVE and T.is_valid_direction(key):
			out.append(str(key))
	out.sort()
	return out


func active_targets() -> Array:
	var out: Array = []
	for key in active_pairs():
		var target := target_of(key)
		if not target.is_empty() and not out.has(target):
			out.append(target)
	out.sort()
	return out


## Danh sách chiều ACTIVE dạng "en->vi" (giữ cho cổng chỉ đọc danh sách chiều).
func active_target_pairs() -> Array:
	return active_pairs()


func has_active_cert() -> bool:
	return not active_pairs().is_empty()


func pending_review_pairs() -> Array:
	var out: Array = []
	for key in records.keys():
		if _norm_status(records[key].get("status", "")) == T.STATUS_PENDING_REVIEW and T.is_valid_direction(key):
			out.append(str(key))
	out.sort()
	return out


func pending_targets() -> Array:
	var out: Array = []
	for key in pending_review_pairs():
		var target := target_of(key)
		if not target.is_empty() and not out.has(target):
			out.append(target)
	out.sort()
	return out


func pending_languages() -> Array:
	return pending_targets()


# ---------------------------------------------------------------- câu đã gặp

func seen_keys(value: Variant) -> Array:
	var keys: Array = seen.get(normalize(value), [])
	return keys.duplicate()


func remember(value: Variant, keys: Array) -> void:
	var key := normalize(value)
	if key.is_empty():
		return
	var current: Array = seen.get(key, [])
	var known: Dictionary = {}
	for entry in current:
		known[str(entry)] = true
	for entry in keys:
		if not known.has(str(entry)):
			current.append(str(entry))
			known[str(entry)] = true
	seen[key] = current
	_save()


func next_seed(value: Variant) -> int:
	var key := normalize(value)
	var base := CertEngine.now_unix() + attempts(key) * 7919 + key.hash()
	return absi(base)


# ---------------------------------------------------------------- ghi kết quả

func apply_result(value: Variant, result: Dictionary, now: int = -1) -> Dictionary:
	var current := CertEngine.now_unix() if now < 0 else now
	var key := normalize(value)
	if key.is_empty():
		return {"activated": false, "cooldown_until": 0, "record": {}}
	var decision := str(result.get("decision", T.DECISION_FAIL))
	if decision == T.DECISION_PASS:
		var guard := exam_guard(key, current)
		if not bool(guard.get("ok", false)):
			return {
				"activated": false,
				"blocked": true,
				"reason": str(guard.get("reason", "")),
				"cooldown_until": cooldown_remaining(key, current),
				"record": record_for(key).duplicate(true),
				"status": status(key)
			}
	var record := _blank_record(key)
	if records.has(key):
		record = (records[key] as Dictionary).duplicate(true)
	var score := float(result.get("score", 0.0))
	record["attempts"] = int(record.get("attempts", 0)) + 1
	record["last_score"] = score
	record["last_decision"] = decision
	record["last_at"] = current
	record["best_score"] = maxf(float(record.get("best_score", 0.0)), score)
	var activated := false
	if decision == T.DECISION_PASS:
		record["status"] = T.status_after_pass()
		record["cooldown_until"] = 0
		if int(record.get("issued_at", 0)) == 0 or str(record.get("cert_code", "")).is_empty():
			record["issued_at"] = current
			record["cert_code"] = CertEngine.cert_code(key, current)
		activated = true
		ledger.push_front({
			"kind": "cert_issued",
			"pair": key,
			"label": "Đạt chứng chỉ %s · %s/100" % [T.direction_short(key), UiKit.token(score)],
			"at": current
		})
	else:
		record["cooldown_until"] = current + T.COOLDOWN_SECONDS
		ledger.push_front({
			"kind": "exam_failed",
			"pair": key,
			"label": "Chưa đạt %s · %s/100 · chờ 72 giờ" % [T.direction_short(key), UiKit.token(score)],
			"at": current
		})
	records[key] = record
	ledger = ledger.slice(0, 40)
	_save()
	changed.emit()
	return {"activated": activated, "cooldown_until": int(record.get("cooldown_until", 0)), "record": record, "status": str(record.get("status", ""))}


func set_status(value: Variant, status_key: String, reason: String = "") -> Dictionary:
	var key := normalize(value)
	if key.is_empty():
		return {}
	var record := _blank_record(key)
	if records.has(key):
		record = (records[key] as Dictionary).duplicate(true)
	record["status"] = _norm_status(status_key)
	if record["status"] == T.STATUS_ACTIVE and str(record.get("cert_code", "")).is_empty():
		record["cert_code"] = CertEngine.cert_code(key, CertEngine.now_unix())
		record["issued_at"] = CertEngine.now_unix()
	if record["status"] in [T.STATUS_REVOKED, T.STATUS_NONE]:
		record["cooldown_until"] = 0
	records[key] = record
	ledger.push_front({
		"kind": "status_change",
		"pair": key,
		"label": "%s → %s%s" % [T.direction_short(key), T.status_label(str(record["status"])), (" · " + reason) if not reason.is_empty() else ""],
		"at": CertEngine.now_unix()
	})
	ledger = ledger.slice(0, 40)
	_save()
	changed.emit()
	return record


func set_status_for(language: String, status_key: String, reason: String = "") -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {}
	return set_status(T.direction(T.DEFAULT_SOURCE, code), status_key, reason)


func reset_progress() -> void:
	records = {}
	seen = {}
	ledger = []
	_save()
	changed.emit()


func snapshot() -> Dictionary:
	return {
		"records": records.duplicate(true),
		"seen": seen.duplicate(true),
		"ledger": ledger.duplicate(true)
	}


func restore_snapshot(data: Dictionary) -> void:
	if data.is_empty():
		return
	records = {}
	seen = {}
	ledger = []
	var raw_records: Variant = data.get("records", {})
	if typeof(raw_records) == TYPE_DICTIONARY:
		_records_into(records, raw_records)
	var raw_seen: Variant = data.get("seen", {})
	if typeof(raw_seen) == TYPE_DICTIONARY:
		for key in (raw_seen as Dictionary).keys():
			var mapped := normalize(key)
			if mapped.is_empty():
				continue
			seen[mapped] = (raw_seen as Dictionary)[key]
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
	_save()
	changed.emit()


# ---------------------------------------------------------------- lưu trữ

func _blank_record(key: String) -> Dictionary:
	return {
		"status": T.STATUS_NONE,
		"source_language": T.direction_source(key),
		"target_language": T.direction_target(key),
		"best_score": 0.0,
		"attempts": 0,
		"last_score": 0.0,
		"last_decision": "",
		"last_at": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	}


func _norm_status(value: Variant) -> String:
	var raw := str(value).strip_edges()
	var upper := raw.to_upper()
	if upper == "ACTIVE":
		return T.STATUS_ACTIVE
	if upper == "PENDING_REVIEW":
		return T.STATUS_PENDING_REVIEW
	if upper == "REVOKED" or upper == "REVOKED_SUSPENDED":
		return T.STATUS_REVOKED
	if upper == "PROBATION":
		return T.STATUS_PROBATION
	if raw.is_empty() or upper == "NONE" or upper == "NOT_STARTED":
		return T.STATUS_NONE
	return raw.to_lower()


func _records_into(target: Dictionary, source: Dictionary) -> void:
	for raw_key in source.keys():
		var row: Variant = source[raw_key]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var key := normalize(raw_key)
		if key.is_empty():
			continue
		var copy: Dictionary = (row as Dictionary).duplicate(true)
		copy["status"] = _norm_status(copy.get("status", T.STATUS_NONE))
		copy["source_language"] = T.direction_source(key)
		copy["target_language"] = T.direction_target(key)
		if target.has(key):
			var existing: Dictionary = target[key]
			if _rank(copy) <= _rank(existing):
				continue
		target[key] = copy


func _rank(record: Dictionary) -> int:
	var state := _norm_status(record.get("status", T.STATUS_NONE))
	if state == T.STATUS_ACTIVE:
		return 4
	if state == T.STATUS_PENDING_REVIEW:
		return 3
	if state == T.STATUS_PROBATION:
		return 2
	if state == T.STATUS_REVOKED:
		return 1
	return 0


func _save() -> void:
	if not persist:
		return
	var payload := {
		"version": SAVE_VERSION,
		"user_id": user_id,
		"records": records,
		"seen": seen,
		"ledger": ledger
	}
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
		file.close()


## Bài thi Dịch giả lưu riêng theo user_id: đổi tài khoản không đọc nhầm hồ sơ
# của tài khoản khác. Tên tệp chỉ giữ ký tự an toàn như LanguageExamState.
func _save_path() -> String:
	var safe := ""
	var raw_id := user_id.strip_edges()
	for index in raw_id.length():
		var ch := raw_id.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			safe += ch
		else:
			safe += "_"
	if safe.is_empty():
		safe = "anonymous"
	return save_prefix + safe + ".json"


func _read_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func _load() -> void:
	if not persist:
		return
	var data := _read_payload(_save_path())
	if data.is_empty():
		# Bản lưu cũ dùng chung một tệp: chỉ nhận khi đúng user_id, rồi tách ra tệp riêng.
		if allow_legacy_import and _adopt_payload(_read_payload(LEGACY_SAVE_PATH)):
			_save()
		return
	_adopt_payload(data)


## Chỉ nạp bản lưu của ĐÚNG user_id hiện tại; hồ sơ tài khoản khác bị bỏ qua.
func _adopt_payload(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	if str(data.get("user_id", "")) != user_id:
		return false
	_apply_payload(data)
	return true


func _apply_payload(data: Dictionary) -> void:
	records = {}
	seen = {}
	var raw_records: Variant = data.get("records", {})
	if typeof(raw_records) == TYPE_DICTIONARY:
		_records_into(records, raw_records)
	var raw_seen: Variant = data.get("seen", {})
	if typeof(raw_seen) == TYPE_DICTIONARY:
		for key in (raw_seen as Dictionary).keys():
			var mapped := normalize(key)
			if mapped.is_empty():
				continue
			seen[mapped] = (raw_seen as Dictionary)[key]
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
