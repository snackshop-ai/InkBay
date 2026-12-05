class_name ReviewerCertState
extends RefCounted

# Hồ sơ Chứng chỉ Đánh giá theo TỪNG ngôn ngữ. Quyền thi đọc Chứng chỉ ngôn ngữ
# bản địa ACTIVE của đúng `lang`, không đọc appLanguage. Không phát INK.

signal changed

const T = preload("res://scripts/reviewer_cert_types.gd")
const Bank = preload("res://scripts/reviewer_cert_bank.gd")
const CertEngine = preload("res://scripts/reviewer_cert_engine.gd")
const C = preload("res://scripts/certified_languages.gd")

const SAVE_PREFIX := "user://reviewer_cert_"
const LEGACY_SAVE_PATH := "user://reviewer_cert_save.json"
const SAVE_VERSION := 1

var records: Dictionary = {}
var seen: Dictionary = {}
var ledger: Array = []
var seed_counter := 0
var user_id := ""
var assessment_state: Variant = null
var native_exam_state: Variant = null
var cert_store: Variant = null
var persist := true
var save_prefix := SAVE_PREFIX
var allow_legacy_import := true


func initialize(p_user_id: String = "") -> void:
	user_id = p_user_id
	records = {}
	seen = {}
	ledger = []
	seed_counter = 0
	_load()


func set_user(p_user_id: String) -> void:
	if user_id == p_user_id:
		return
	user_id = p_user_id
	records = {}
	seen = {}
	ledger = []
	seed_counter = 0
	_load()
	changed.emit()


func bind_assessment(state: Variant) -> void:
	assessment_state = state
	changed.emit()


func bind_native_exam(state: Variant) -> void:
	native_exam_state = state
	changed.emit()


## Nối kho chứng chỉ Đánh giá đang dùng cho Hồ sơ để đỗ bài thi cập nhật đúng
# dòng ngôn ngữ ở màn Chứng chỉ của tôi, không tạo nguồn quyền thứ hai.
func bind_cert_store(state: Variant) -> void:
	cert_store = state
	changed.emit()


func now() -> int:
	return CertEngine.now_unix()


## Chứng chỉ ngôn ngữ bản địa của ĐÚNG ngôn ngữ cần thi: ACTIVE ưu tiên hơn
# PENDING_REVIEW. Không suy từ appLanguage hay ngôn ngữ khác.
func native_status_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty():
		return T.STATUS_NONE
	var old_status := _store_evidence(assessment_state, code)
	var new_status := _store_evidence(native_exam_state, code)
	if old_status == T.STATUS_ACTIVE or new_status == T.STATUS_ACTIVE:
		return T.STATUS_ACTIVE
	if old_status == T.STATUS_PENDING or new_status == T.STATUS_PENDING:
		return T.STATUS_PENDING
	return T.STATUS_NONE


## Chỉ đọc trạng thái NATIVE có bằng chứng thật; preview/seed không mở cổng.
func _store_evidence(store: Variant, code: String) -> String:
	if store == null:
		return T.STATUS_NONE
	if store.has_method("native_evidence_status"):
		return C.normalize_status(store.call("native_evidence_status", code))
	if store.has_method("language_status"):
		return C.normalize_status(store.call("language_status", code))
	if store.has_method("status"):
		return C.normalize_status(store.call("status", code))
	return T.STATUS_NONE


func native_gate_for(language: String) -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {"ok": false, "reason": "Thiếu ngôn ngữ cần thi."}
	if assessment_state == null and native_exam_state == null:
		return {"ok": false, "reason": "Chưa nạp kho Chứng chỉ ngôn ngữ bản địa: không thể xác minh điều kiện ACTIVE cho %s." % code.to_upper()}
	var value := native_status_for(code)
	if value == T.STATUS_ACTIVE:
		return {"ok": true, "reason": ""}
	if value == T.STATUS_PENDING:
		return {"ok": false, "reason": "Chứng chỉ ngôn ngữ bản địa %s đang chờ xét duyệt: tạm khóa bài thi Đánh giá." % code.to_upper()}
	return {"ok": false, "reason": "Cần đạt Chứng chỉ ngôn ngữ bản địa %s (ACTIVE) trước khi thi Chứng chỉ Đánh giá %s." % [T.language_label(code), T.language_short(code)]}


func _blank_record(language: String) -> Dictionary:
	return {
		"language": C.normalize_language(language),
		"status": T.STATUS_NONE,
		"best_score": 0.0,
		"last_score": 0.0,
		"last_decision": "",
		"attempts": 0,
		"last_at": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	}


func record_for(language: String) -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {}
	if not records.has(code):
		records[code] = _blank_record(code)
	return records[code]


## Trạng thái hiển thị: hồ sơ bài thi mới, hợp với chứng chỉ Đánh giá đã có
# trong Hồ sơ (dữ liệu cũ không bị mất quyền).
func status_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty():
		return T.STATUS_NONE
	var own := T.STATUS_NONE
	if records.has(code):
		own = C.normalize_status(records[code].get("status", T.STATUS_NONE))
	if own == T.STATUS_ACTIVE:
		return T.STATUS_ACTIVE
	if cert_store != null and cert_store.has_method("status_for"):
		var stored := C.normalize_status(cert_store.status_for(code))
		if stored == T.STATUS_ACTIVE:
			return T.STATUS_ACTIVE
		if stored == T.STATUS_PENDING:
			own = T.STATUS_PENDING
	return own


func best_score_for(language: String) -> float:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return 0.0
	return float(records[code].get("best_score", 0.0))


func last_score_for(language: String) -> float:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return 0.0
	return float(records[code].get("last_score", 0.0))


func attempts_for(language: String) -> int:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return 0
	return int(records[code].get("attempts", 0))


func last_decision_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return ""
	return str(records[code].get("last_decision", ""))


func cert_code_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return ""
	return str(records[code].get("cert_code", ""))


func cooldown_until_for(language: String) -> int:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return 0
	return int(records[code].get("cooldown_until", 0))


func cooldown_remaining_for(language: String) -> int:
	return maxi(0, cooldown_until_for(language) - now())


func active_languages() -> Array:
	var out: Array = []
	for code in T.LANGS:
		if status_for(str(code)) == T.STATUS_ACTIVE:
			out.append(str(code))
	return out


func pending_languages() -> Array:
	var out: Array = []
	for code in T.LANGS:
		if status_for(str(code)) == T.STATUS_PENDING:
			out.append(str(code))
	return out


func has_active_for(language: String) -> bool:
	return status_for(language) == T.STATUS_ACTIVE


func has_active_cert() -> bool:
	return not active_languages().is_empty()


func seen_keys() -> Array:
	var out: Array = seen.keys()
	out.sort()
	return out


func next_seed() -> int:
	seed_counter += 1
	return int(now()) + seed_counter * 7919


func remember(ids: Array) -> void:
	var touched := false
	for entry in ids:
		var key := str(entry)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		touched = true
	if touched:
		_save()
		changed.emit()


## Cổng mở bài thi cho đúng ngôn ngữ: NATIVE ACTIVE thật, chưa ACTIVE/PENDING,
# hết cooldown. Giao diện và apply_result_for dùng cùng điều kiện fail-closed.
func can_start_for(language: String) -> bool:
	return start_block_reason_for(language).is_empty()


func start_block_reason_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty():
		return "Thiếu ngôn ngữ cần thi."
	var current := status_for(code)
	if current == T.STATUS_ACTIVE:
		return "Chứng chỉ Đánh giá %s đã ACTIVE." % code.to_upper()
	if current == T.STATUS_PENDING:
		return "Bài thi Đánh giá %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % code.to_upper()
	var gate := native_gate_for(code)
	if not bool(gate.get("ok", false)):
		return str(gate.get("reason", ""))
	var wait := cooldown_remaining_for(code)
	if wait > 0:
		return "Lần trượt gần nhất khóa thi lại thêm %s." % CertEngine.format_remaining(wait)
	return ""


## Áp kết quả cho ĐÚNG một ngôn ngữ. Đỗ cập nhật ACTIVE (hoặc PENDING_REVIEW
# nếu bật hậu kiểm); trượt chỉ đặt cooldown 72 giờ, không thu hồi chứng chỉ cũ.
func apply_result_for(language: String, result: Dictionary) -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {"ok": false}
	var row := record_for(code)
	var decision := str(result.get("decision", T.DECISION_FAIL))
	var score := float(result.get("score", 0.0))
	var stamp := now()
	var current_status := status_for(code)
	if current_status == T.STATUS_ACTIVE or current_status == T.STATUS_PENDING:
		return {
			"ok": false,
			"blocked": true,
			"reason": "Chứng chỉ Đánh giá %s đã ACTIVE hoặc đang chờ duyệt: không mở lại bài thi." % code.to_upper(),
			"status": current_status,
			"record": row.duplicate(true)
		}
	if decision == T.DECISION_PASS:
		var gate := native_gate_for(code)
		if not bool(gate.get("ok", false)):
			return {
				"ok": false,
				"blocked": true,
				"reason": str(gate.get("reason", "")),
				"status": current_status,
				"record": row.duplicate(true)
			}
	row["attempts"] = int(row.get("attempts", 0)) + 1
	row["last_score"] = score
	row["last_decision"] = decision
	row["last_at"] = stamp
	row["best_score"] = maxf(float(row.get("best_score", 0.0)), score)
	var activated := false
	if decision == T.DECISION_PASS:
		var desired := T.status_after_pass()
		row["status"] = desired
		row["cooldown_until"] = 0
		if int(row.get("issued_at", 0)) <= 0:
			row["issued_at"] = stamp
		if str(row.get("cert_code", "")).is_empty():
			row["cert_code"] = CertEngine.cert_code(stamp + int(row.get("attempts", 0)))
		activated = desired == T.STATUS_ACTIVE
		if cert_store != null and cert_store.has_method("set_status"):
			cert_store.set_status(code, desired, "reviewer_exam")
	else:
		row["cooldown_until"] = stamp + T.COOLDOWN_SECONDS
	records[code] = row
	var label := "REVIEWER · %s · %.1f/100 · %s · không phát INK" % [code.to_upper(), score, T.decision_label(decision)]
	_append("reviewer_exam", label)
	_save()
	changed.emit()
	return {
		"ok": true,
		"language": code,
		"activated": activated,
		"status": str(row.get("status", T.STATUS_NONE)),
		"cooldown_until": int(row.get("cooldown_until", 0)),
		"cert_code": str(row.get("cert_code", ""))
	}


func reset_progress() -> void:
	records = {}
	seen = {}
	ledger = []
	seed_counter = 0
	_save()
	changed.emit()


func snapshot() -> Dictionary:
	return {
		"records": records.duplicate(true),
		"seen": seen.duplicate(true),
		"ledger": ledger.duplicate(true),
		"seed_counter": seed_counter
	}


func restore_snapshot(data: Dictionary) -> void:
	if data.is_empty():
		return
	var raw: Variant = data.get("records", {})
	records = _normalised(raw if typeof(raw) == TYPE_DICTIONARY else {})
	var raw_seen: Variant = data.get("seen", {})
	seen = (raw_seen as Dictionary).duplicate(true) if raw_seen is Dictionary else {}
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = (raw_ledger as Array).duplicate(true) if raw_ledger is Array else []
	seed_counter = int(data.get("seed_counter", 0))
	_save()
	changed.emit()


func languages_text() -> String:
	var parts: Array = []
	for code in active_languages():
		parts.append(T.language_short(str(code)))
	return " · ".join(PackedStringArray(parts))


func _append(kind: String, label: String) -> void:
	ledger.push_front({"kind": kind, "label": label, "at": now()})
	ledger = ledger.slice(0, 40)

func _save() -> void:
	if not persist:
		return
	var payload := {
		"version": SAVE_VERSION,
		"user_id": user_id,
		"records": records,
		"seen": seen,
		"ledger": ledger,
		"seed_counter": seed_counter
	}
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
		file.close()


## Bài thi Đánh giá lưu riêng theo user_id: đổi tài khoản không đọc nhầm hồ sơ.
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
	var raw: Variant = data.get("records", {})
	records = _normalised(raw if typeof(raw) == TYPE_DICTIONARY else {})
	var raw_seen: Variant = data.get("seen", {})
	seen = (raw_seen as Dictionary).duplicate(true) if raw_seen is Dictionary else {}
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = (raw_ledger as Array).duplicate(true) if raw_ledger is Array else []
	seed_counter = int(data.get("seed_counter", 0))
	return true


func _normalised(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key in source.keys():
		var code := C.normalize_language(key)
		if code.is_empty():
			continue
		var row: Variant = source[key]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var copy: Dictionary = (row as Dictionary).duplicate(true)
		copy["language"] = code
		copy["status"] = C.normalize_status(copy.get("status", T.STATUS_NONE))
		out[code] = copy
	return out
