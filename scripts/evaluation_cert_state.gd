class_name EvaluationCertState
extends RefCounted

# Chứng chỉ Đánh giá bản dịch theo TỪNG ngôn ngữ đích. Mỗi ngôn ngữ có trạng
# thái riêng ACTIVE / PENDING_REVIEW / NONE; không suy ra từ ngôn ngữ bản địa
# hay từ appLanguage. Dữ liệu xác thực người bản ngữ cũ được nhập vào đây một
# lần để không mất chứng chỉ đã cấp trước bản cập nhật.

signal changed

const C = preload("res://scripts/certified_languages.gd")
const SAVE_PREFIX := "user://evaluation_cert_"
const LEGACY_SAVE_PATH := "user://evaluation_cert_save.json"
const SAVE_VERSION := 1

const STATUS_NONE := "NONE"
const STATUS_ACTIVE := "ACTIVE"
const STATUS_PENDING := "PENDING_REVIEW"

var records: Dictionary = {}
var ledger: Array = []
var user_id := ""
var assessment_state: Variant = null
var native_exam_state: Variant = null
var persist := true
var save_prefix := SAVE_PREFIX
var allow_legacy_import := true


func initialize(p_user_id: String = "") -> void:
	user_id = p_user_id
	records = {}
	ledger = []
	_load()


func set_user(p_user_id: String) -> void:
	if user_id == p_user_id:
		return
	user_id = p_user_id
	records = {}
	ledger = []
	_load()
	changed.emit()


## Gắn kho ngôn ngữ bản địa của phiên: điều kiện tiên quyết đọc theo ĐÚNG ngôn
# ngữ của chứng chỉ đánh giá, không đọc appLanguage.
func bind_assessment(state: Variant) -> void:
	assessment_state = state
	changed.emit()


func bind_native_exam(state: Variant) -> void:
	native_exam_state = state
	changed.emit()


## Chứng chỉ bản địa ACTIVE của đúng ngôn ngữ (hợp kho đánh giá cũ và kho bài thi
# mới), ACTIVE ưu tiên hơn PENDING_REVIEW. Thiếu bind thì trả NONE như trước.
## Chứng chỉ bản địa ACTIVE có BẰNG CHỨNG thật của đúng ngôn ngữ. Kho có
# native_evidence_status thì dùng nó; dữ liệu seed/preview không mở quyền.
func native_status_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty():
		return STATUS_NONE
	var old_status := _store_evidence(assessment_state, code)
	var new_status := _store_evidence(native_exam_state, code)
	if old_status == STATUS_ACTIVE or new_status == STATUS_ACTIVE:
		return STATUS_ACTIVE
	if old_status == STATUS_PENDING or new_status == STATUS_PENDING:
		return STATUS_PENDING
	return STATUS_NONE


## Kho mới chỉ trả ACTIVE khi có lượt thi thật; kho cũ không có hàm bằng chứng
# thì đọc trạng thái thường nhưng vẫn không suy từ appLanguage.
func _store_evidence(store: Variant, code: String) -> String:
	if store == null:
		return STATUS_NONE
	if store.has_method("native_evidence_status"):
		return C.normalize_status(store.call("native_evidence_status", code))
	if store.has_method("language_status"):
		return C.normalize_status(store.call("language_status", code))
	if store.has_method("status"):
		return C.normalize_status(store.call("status", code))
	return STATUS_NONE


func record_for(language: String) -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {}
	if not records.has(code):
		records[code] = _blank(code)
	return records[code]


func _blank(language: String) -> Dictionary:
	return {
		"language": language,
		"status": STATUS_NONE,
		"best_score": 0.0,
		"attempts": 0,
		"issued_at": 0,
		"cooldown_until": 0,
		"cert_code": ""
	}


func status_for(language: String) -> String:
	var code := C.normalize_language(language)
	if code.is_empty() or not records.has(code):
		return STATUS_NONE
	return C.normalize_status(records[code].get("status", STATUS_NONE))


func languages_with(status: String = STATUS_ACTIVE) -> Array:
	var wanted := C.normalize_status(status)
	var out: Array = []
	for code in records.keys():
		if C.normalize_status(records[code].get("status", STATUS_NONE)) == wanted:
			out.append(str(code))
	out.sort()
	return out


func active_languages() -> Array:
	return languages_with(STATUS_ACTIVE)


func pending_languages() -> Array:
	return languages_with(STATUS_PENDING)


func has_active_cert() -> bool:
	return not active_languages().is_empty()


func has_active_for(language: String) -> bool:
	return status_for(language) == STATUS_ACTIVE


func set_status(language: String, status_key: String, reason: String = "") -> Dictionary:
	var code := C.normalize_language(language)
	if code.is_empty():
		return {}
	var row := record_for(code)
	row["status"] = C.normalize_status(status_key)
	if row["status"] == STATUS_ACTIVE and str(row.get("cert_code", "")).is_empty():
		row["cert_code"] = "IB-EVAL-%s-%d" % [code.to_upper(), int(Time.get_unix_time_from_system())]
		row["issued_at"] = int(Time.get_unix_time_from_system())
	if row["status"] != STATUS_ACTIVE:
		row["cooldown_until"] = 0
	records[code] = row
	_append("status_change", "%s → %s%s" % [code.to_upper(), row["status"], (" · " + reason) if not reason.is_empty() else ""])
	_save()
	changed.emit()
	return row


## Nhập chứng chỉ xác thực người bản ngữ cũ vào đúng ngôn ngữ, chỉ một lần.
func migrate_verified_languages(codes: Array) -> void:
	var touched := false
	for entry in codes:
		var code := C.normalize_language(entry)
		if code.is_empty() or status_for(code) != STATUS_NONE:
			continue
		var row := record_for(code)
		row["status"] = STATUS_ACTIVE
		row["legacy_verified"] = true
		if str(row.get("cert_code", "")).is_empty():
			row["cert_code"] = "IB-EVAL-%s-LEGACY" % code.to_upper()
		records[code] = row
		touched = true
	if touched:
		_save()
		changed.emit()


func snapshot() -> Dictionary:
	return {"records": records.duplicate(true), "ledger": ledger.duplicate(true)}


func restore_snapshot(data: Dictionary) -> void:
	if data.is_empty():
		return
	var raw: Variant = data.get("records", {})
	records = _normalised(raw if typeof(raw) == TYPE_DICTIONARY else {})
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
	_save()


func reset_progress() -> void:
	if not persist or not save_prefix.begins_with("user://inkbay_sandbox/"):
		return
	records = {}
	ledger = []
	_save()
	changed.emit()


func _append(kind: String, label: String) -> void:
	ledger.push_front({"kind": kind, "label": label, "at": int(Time.get_unix_time_from_system())})
	ledger = ledger.slice(0, 40)


func _save() -> void:
	if not persist:
		return
	var payload := {"version": SAVE_VERSION, "user_id": user_id, "records": records, "ledger": ledger}
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
		file.close()


## Chứng chỉ Đánh giá lưu riêng theo user_id: đổi tài khoản không kế thừa hồ sơ.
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
	var raw_ledger: Variant = data.get("ledger", [])
	ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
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
		copy["status"] = C.normalize_status(copy.get("status", STATUS_NONE))
		out[code] = copy
	return out
