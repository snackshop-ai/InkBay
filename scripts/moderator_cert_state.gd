class_name ModeratorCertState
extends RefCounted

# Lưu hồ sơ Chứng chỉ Người kiểm duyệt theo TỪNG ngôn ngữ (vi, en, zh, ja...).
# Mỗi ngôn ngữ giữ trạng thái, cấp bậc, điểm, cooldown và mã chứng chỉ riêng.
# `profile` chỉ là bản tổng hợp để hiển thị; quyền kiểm duyệt luôn đọc đúng
# ngôn ngữ của nội dung. Không đọc appLanguage, không phát INK, không đụng ví.

signal changed

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")
const CertEngine = preload("res://scripts/moderator_cert_engine.gd")
const C = preload("res://scripts/certified_languages.gd")

const SAVE_PREFIX := "user://moderator_cert_"
const LEGACY_SAVE_PATH := "user://moderator_cert_save.json"
const SAVE_VERSION := 2
const STATUS_PENDING := "PENDING_REVIEW"
const ACTIVE_STATUSES := [T.STATUS_ACTIVE, T.STATUS_LEVEL_1, T.STATUS_LEVEL_2, T.STATUS_LEVEL_3]
const DEFAULT_LANGUAGE := "vi"

var profile: Dictionary = {}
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
    profile = _blank()
    records = {}
    seen = {}
    ledger = []
    _load()


## Đổi tài khoản: nạp đúng hồ sơ của người dùng, không giữ chứng chỉ tài khoản cũ.
func set_user(p_user_id: String) -> void:
    if user_id == p_user_id:
        return
    user_id = p_user_id
    profile = _blank()
    records = {}
    seen = {}
    ledger = []
    _load()
    changed.emit()


## Gắn kho đánh giá ngôn ngữ bản địa của phiên để kiểm tra điều kiện tiên quyết
# theo đúng ngôn ngữ cần thi. Không đọc appLanguage.
func bind_assessment(state: Variant) -> void:
    assessment_state = state
    changed.emit()


## Nối thêm kho bài thi ngôn ngữ bản địa mới (LanguageExamState).
func bind_native_exam(state: Variant) -> void:
    native_exam_state = state
    changed.emit()


## Trạng thái chứng chỉ bản địa của đúng ngôn ngữ: hợp của hai kho, ACTIVE ưu
# tiên hơn PENDING_REVIEW. Không suy từ ngôn ngữ khác hay ngôn ngữ giao diện.
func native_status_for(language: String) -> String:
    var code := C.normalize_language(language)
    if code.is_empty():
        return "NONE"
    var old_status := _store_evidence(assessment_state, code)
    var new_status := _store_evidence(native_exam_state, code)
    if old_status == "ACTIVE" or new_status == "ACTIVE":
        return "ACTIVE"
    if old_status == "PENDING_REVIEW" or new_status == "PENDING_REVIEW":
        return "PENDING_REVIEW"
    return "NONE"


## Chỉ chấp nhận trạng thái NATIVE có bằng chứng thật; kho cũ không có hàm
# native_evidence_status thì đọc trạng thái thường nhưng vẫn không suy từ appLanguage.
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


## Cổng điều kiện tiên quyết: chỉ Chứng chỉ ngôn ngữ bản địa ACTIVE của chính
# ngôn ngữ cần thi mới mở bài thi Kiểm duyệt; PENDING_REVIEW khóa lại.
func native_gate_for(language: String) -> Dictionary:
    var code := C.normalize_language(language)
    if code.is_empty():
        return {"ok": false, "reason": "Thiếu ngôn ngữ cần thi."}
    if assessment_state == null and native_exam_state == null:
        return {"ok": false, "reason": "Chưa nạp kho Chứng chỉ ngôn ngữ bản địa: không thể xác minh điều kiện ACTIVE cho %s." % code.to_upper()}
    var value := native_status_for(code)
    if value == "ACTIVE":
        return {"ok": true, "reason": ""}
    if value == "PENDING_REVIEW":
        return {"ok": false, "reason": "Bài đánh giá ngôn ngữ %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % code.to_upper()}
    return {"ok": false, "reason": "Cần đạt Chứng chỉ ngôn ngữ bản địa %s trước khi thi Chứng chỉ Kiểm duyệt %s." % [T.language_label(code), T.language_short(code)]}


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


func _blank_record(language: String) -> Dictionary:
    return {
        "language": C.normalize_language(language),
        "status": T.STATUS_NONE,
        "tier": T.TIER_NONE,
        "best_score": 0.0,
        "last_score": 0.0,
        "last_decision": "",
        "attempts": 0,
        "last_at": 0,
        "issued_at": 0,
        "cooldown_until": 0,
        "cert_code": ""
    }


# ---------------------------------------------------------------- đọc theo ngôn ngữ

func record_for(language: String) -> Dictionary:
    var code := C.normalize_language(language)
    if code.is_empty():
        return {}
    if not records.has(code):
        records[code] = _blank_record(code)
    return records[code]


func status_for(language: String) -> String:
    var code := C.normalize_language(language)
    if code.is_empty() or not records.has(code):
        return T.STATUS_NONE
    return str(records[code].get("status", T.STATUS_NONE))


func tier_for(language: String) -> int:
    var code := C.normalize_language(language)
    if code.is_empty() or not records.has(code):
        return T.TIER_NONE
    return int(records[code].get("tier", T.TIER_NONE))


func has_active_for(language: String) -> bool:
    return status_for(language) in ACTIVE_STATUSES


func pending_for(language: String) -> bool:
    return status_for(language) == T.STATUS_PENDING_REVIEW


## Trạng thái ACTIVE / PENDING_REVIEW / NONE dùng cho certifiedLanguages.
func moderation_status_for(language: String) -> String:
    var value := status_for(language)
    if value == T.STATUS_ACTIVE:
        return "ACTIVE"
    if value in ACTIVE_STATUSES:
        return "ACTIVE"
    if value == T.STATUS_PENDING_REVIEW:
        return "PENDING_REVIEW"
    return "NONE"


func languages_with(status_key: String) -> Array:
    var out: Array = []
    for code in records.keys():
        if str(records[code].get("status", T.STATUS_NONE)) == status_key:
            out.append(str(code))
    out.sort()
    return out


func active_languages() -> Array:
    var out: Array = []
    for code in records.keys():
        if str(records[code].get("status", T.STATUS_NONE)) in ACTIVE_STATUSES:
            out.append(str(code))
    out.sort()
    return out


func pending_languages() -> Array:
    return languages_with(T.STATUS_PENDING_REVIEW)


func cooldown_remaining_for(language: String, now: int = -1) -> int:
    var code := C.normalize_language(language)
    if code.is_empty() or not records.has(code):
        return 0
    var stamp := int(records[code].get("cooldown_until", 0))
    var current := CertEngine.now_unix() if now < 0 else now
    return maxi(0, stamp - current)


# ---------------------------------------------------------------- tương thích hiển thị

func status() -> String:
    return str(profile.get("status", T.STATUS_NONE))


func tier() -> int:
    return int(profile.get("tier", T.TIER_NONE))


func tier_label() -> String:
    return T.tier_label(tier())


func languages() -> Array:
    var found := active_languages()
    if found.is_empty() and records.is_empty():
        return (profile.get("languages", []) as Array).duplicate()
    return found


func languages_text() -> String:
    var out: Array = []
    for code in languages():
        out.append(T.language_short(str(code)))
    for code in pending_languages():
        out.append("%s · chờ duyệt" % T.language_short(str(code)))
    return " · ".join(PackedStringArray(out)) if not out.is_empty() else "—"


func has_active_cert() -> bool:
    return not active_languages().is_empty()


func cert_code() -> String:
    return str(profile.get("cert_code", ""))


func best_score() -> float:
    return float(profile.get("best_score", 0.0))


func attempts() -> int:
    return int(profile.get("attempts", 0))


func cooldown_remaining(now: int = -1) -> int:
    var current := CertEngine.now_unix() if now < 0 else now
    var wait := 0
    for code in records.keys():
        var stamp := maxi(0, int(records[code].get("cooldown_until", 0)) - current)
        if stamp <= 0:
            continue
        if wait == 0 or stamp < wait:
            wait = stamp
    return wait


func eligible(has_author: bool, has_translator: bool) -> Dictionary:
    return CertEngine.eligible(has_author, has_translator)


func can_start(has_author: bool, has_translator: bool, now: int = -1) -> bool:
    var codes := _exam_languages()
    for code in codes:
        if can_start_for(str(code), has_author, has_translator, now):
            return true
    return false


func can_start_for(language: String, has_author: bool, has_translator: bool, now: int = -1) -> bool:
    var code := C.normalize_language(language)
    if code.is_empty():
        return false
    if not bool(eligible(has_author, has_translator).get("ok", false)):
        return false
    if status_for(code) in ACTIVE_STATUSES or pending_for(code):
        return false
    if not bool(native_gate_for(code).get("ok", false)):
        return false
    return cooldown_remaining_for(code, now) <= 0


func start_block_reason(has_author: bool, has_translator: bool) -> String:
    var codes := _exam_languages()
    for code in codes:
        var reason := start_block_reason_for(str(code), has_author, has_translator)
        if reason.is_empty():
            return ""
    if codes.is_empty():
        return start_block_reason_for(DEFAULT_LANGUAGE, has_author, has_translator)
    return start_block_reason_for(str(codes[0]), has_author, has_translator)


func start_block_reason_for(language: String, has_author: bool, has_translator: bool) -> String:
    var code := C.normalize_language(language)
    var check: Dictionary = eligible(has_author, has_translator)
    if not bool(check.get("ok", false)):
        return str(check.get("reason", ""))
    if code.is_empty():
        return "Thiếu ngôn ngữ cần thi."
    if pending_for(code):
        return "Bài thi kiểm duyệt %s đang chờ xét duyệt: tạm khóa mở lại bài thi." % code.to_upper()
    if status_for(code) in ACTIVE_STATUSES:
        return "Chứng chỉ Kiểm duyệt %s đã ACTIVE." % code.to_upper()
    var native_check := native_gate_for(code)
    if not bool(native_check.get("ok", false)):
        var native_reason := str(native_check.get("reason", ""))
        if not native_reason.is_empty():
            return native_reason
    var wait := cooldown_remaining_for(code)
    if wait > 0:
        return "Lần trượt gần nhất khóa thi lại thêm %s." % CertEngine.format_remaining(wait)
    return ""


func _exam_languages() -> Array:
    var codes := active_languages()
    for code in pending_languages():
        if not codes.has(code):
            codes.append(code)
    for language in T.LANGUAGES:
        var code := str((language as Dictionary).get("code", ""))
        if not codes.has(code):
            codes.append(code)
    return codes


# ---------------------------------------------------------------- sổ câu đã gặp

func seen_keys() -> Array:
    return seen.keys()


## Danh sách item_id đã gặp của ĐÚNG ngôn ngữ: id mang tiền tố ngôn ngữ
# (mod_a_<lang>_..., mod_b_<lang>_..., mod_c_<lang>_...).
func seen_items(language: String) -> Array:
    var code := C.normalize_language(language)
    if code.is_empty():
        return []
    var mid := "_%s_" % code
    var out: Array = []
    for key in seen.keys():
        var item_id := str(key)
        if item_id.begins_with("mod_") and item_id.contains(mid):
            out.append(item_id)
    return out


func remember(keys: Array) -> void:
    for entry in keys:
        seen[str(entry)] = true
    _save()


func next_seed() -> int:
    return absi(CertEngine.now_unix() + attempts() * 7919 + user_id.hash())


# ---------------------------------------------------------------- nộp bài

func apply_result_for(language: String, result: Dictionary, now: int = -1) -> Dictionary:
    var code := C.normalize_language(language)
    if code.is_empty():
        return {}
    var current := CertEngine.now_unix() if now < 0 else now
    var row := record_for(code)
    var score := float(result.get("score", 0.0))
    var decision := str(result.get("decision", T.DECISION_FAIL))
    var current_status := status_for(code)
    if current_status in ACTIVE_STATUSES or pending_for(code):
        return {
            "activated": false,
            "blocked": true,
            "reason": "Chứng chỉ Kiểm duyệt %s đã ACTIVE hoặc đang chờ duyệt: không mở lại bài thi." % code.to_upper(),
            "status": current_status,
            "record": row.duplicate(true)
        }
    if decision == T.DECISION_PASS:
        var gate := native_gate_for(code)
        if not bool(gate.get("ok", false)):
            return {
                "activated": false,
                "blocked": true,
                "reason": str(gate.get("reason", "")),
                "status": current_status,
                "record": row.duplicate(true)
            }
    row["attempts"] = int(row.get("attempts", 0)) + 1
    row["last_score"] = score
    row["last_decision"] = decision
    row["last_at"] = current
    row["best_score"] = maxf(float(row.get("best_score", 0.0)), score)
    var activated := false
    if decision == T.DECISION_PASS:
        activated = true
        var next_tier := maxi(T.TIER_1, int(row.get("tier", T.TIER_NONE)))
        row["tier"] = next_tier
        row["status"] = T.status_after_pass()
        row["cooldown_until"] = 0
        if int(row.get("issued_at", 0)) == 0 or str(row.get("cert_code", "")).is_empty():
            row["issued_at"] = current
            row["cert_code"] = CertEngine.cert_code(current)
        _append("cert_issued", "Đạt Chứng chỉ Kiểm duyệt viên · %s · %s · %s/100" % [T.tier_label(next_tier), code.to_upper(), UiKit.token(score)], current)
    else:
        row["cooldown_until"] = current + T.COOLDOWN_SECONDS
        _append("exam_failed", "Chưa đạt · %s · %s/100 · chờ 72 giờ" % [code.to_upper(), UiKit.token(score)], current)
    records[code] = row
    _sync_profile_from_records()
    _save()
    changed.emit()
    return {
        "activated": activated,
        "status": str(row.get("status", T.STATUS_NONE)),
        "tier": int(row.get("tier", T.TIER_NONE)),
        "language": code,
        "cooldown_until": int(row.get("cooldown_until", 0)),
        "record": row.duplicate(true)
    }


## Phiên bản cũ: áp kết quả cho các ngôn ngữ trong result["languages"].
func apply_result(result: Dictionary, now: int = -1) -> Dictionary:
    var codes: Array = []
    var raw: Variant = result.get("languages", [])
    if typeof(raw) == TYPE_ARRAY:
        for entry in raw:
            var code := C.normalize_language(str(entry))
            if not code.is_empty() and not codes.has(code):
                codes.append(code)
    if codes.is_empty():
        codes = languages()
    if codes.is_empty():
        codes = [DEFAULT_LANGUAGE]
    var applied: Dictionary = {}
    for code in codes:
        applied = apply_result_for(str(code), result, now)
    return applied


func set_status_for(language: String, status_key: String, reason: String = "") -> Dictionary:
    var code := C.normalize_language(language)
    if code.is_empty():
        return {}
    var row := record_for(code)
    row["status"] = status_key
    if status_key in ACTIVE_STATUSES:
        var next_tier := maxi(T.TIER_1, int(row.get("tier", T.TIER_NONE)))
        row["tier"] = next_tier
        row["cooldown_until"] = 0
        if str(row.get("cert_code", "")).is_empty():
            row["cert_code"] = CertEngine.cert_code(CertEngine.now_unix())
            row["issued_at"] = CertEngine.now_unix()
    elif status_key == T.STATUS_NONE:
        row["tier"] = T.TIER_NONE
        row["cooldown_until"] = 0
    records[code] = row
    _append("status_change", "%s → %s%s" % [code.to_upper(), str(T.STATUS_LABELS.get(status_key, status_key)), (" · " + reason) if not reason.is_empty() else ""], CertEngine.now_unix())
    _sync_profile_from_records()
    _save()
    changed.emit()
    return row.duplicate(true)


func set_active_for(language: String, enabled: bool = true, reason: String = "") -> Dictionary:
    return set_status_for(language, T.STATUS_ACTIVE if enabled else T.STATUS_NONE, reason)


func set_tier(tier_value: int, reason: String = "") -> Dictionary:
    var clamped := clampi(tier_value, T.TIER_1, T.TIER_MAX)
    var codes := languages()
    if codes.is_empty():
        codes = [DEFAULT_LANGUAGE]
    for code in codes:
        var row := record_for(str(code))
        row["tier"] = clamped
        row["status"] = T.STATUS_ACTIVE
        row["cooldown_until"] = 0
        if str(row.get("cert_code", "")).is_empty():
            row["cert_code"] = CertEngine.cert_code(CertEngine.now_unix())
            row["issued_at"] = CertEngine.now_unix()
        records[str(code)] = row
    _append("promotion", "Chuyển %s%s" % [T.tier_label(clamped), (" · " + reason) if not reason.is_empty() else ""], CertEngine.now_unix())
    _sync_profile_from_records()
    _save()
    changed.emit()
    return profile.duplicate(true)


func suspend(reason: String = "") -> Dictionary:
    for code in records.keys():
        records[code]["status"] = T.STATUS_SUSPENDED
        records[code]["cooldown_until"] = 0
    profile["status"] = T.STATUS_SUSPENDED
    profile["cooldown_until"] = 0
    _append("suspended", "Tạm đình chỉ chứng chỉ kiểm duyệt%s" % ((" · " + reason) if not reason.is_empty() else ""), CertEngine.now_unix())
    _save()
    changed.emit()
    return profile.duplicate(true)


func set_languages(codes: Array) -> Dictionary:
    var wanted: Array = []
    for entry in codes:
        var code := C.normalize_language(str(entry))
        if code.is_empty() or wanted.has(code):
            continue
        wanted.append(code)
    for code in records.keys():
        if str(code) not in wanted:
            records[code]["status"] = T.STATUS_NONE
            records[code]["tier"] = T.TIER_NONE
    for code in wanted:
        var row := record_for(str(code))
        if not (str(row.get("status", T.STATUS_NONE)) in ACTIVE_STATUSES):
            row["status"] = T.STATUS_ACTIVE
            row["tier"] = maxi(T.TIER_1, int(row.get("tier", T.TIER_NONE)))
    _sync_profile_from_records()
    _save()
    changed.emit()
    return profile.duplicate(true)


func snapshot() -> Dictionary:
    return {
        "profile": profile.duplicate(true),
        "records": records.duplicate(true),
        "seen": seen.duplicate(true),
        "ledger": ledger.duplicate(true)
    }


func restore_snapshot(data: Dictionary) -> void:
    if data.is_empty():
        return
    var raw_profile: Variant = data.get("profile", {})
    if typeof(raw_profile) == TYPE_DICTIONARY:
        var merged := _blank()
        for key in (raw_profile as Dictionary).keys():
            merged[key] = (raw_profile as Dictionary)[key]
        profile = merged
    var raw_records: Variant = data.get("records", {})
    records = _normalised_records(raw_records if typeof(raw_records) == TYPE_DICTIONARY else {})
    var raw_seen: Variant = data.get("seen", {})
    seen = raw_seen if typeof(raw_seen) == TYPE_DICTIONARY else {}
    var raw_ledger: Variant = data.get("ledger", [])
    ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
    _migrate_records()
    _save()
    changed.emit()


func reset_progress() -> void:
    profile = _blank()
    records = {}
    seen = {}
    ledger = []
    _save()
    changed.emit()


func _sync_profile_from_records() -> void:
    var active := active_languages()
    var pending := pending_languages()
    var best_tier := T.TIER_NONE
    var best_code := ""
    var total_attempts := 0
    var best := 0.0
    for code in records.keys():
        var row: Dictionary = records[code]
        total_attempts += int(row.get("attempts", 0))
        best = maxf(best, float(row.get("best_score", 0.0)))
        if str(row.get("status", T.STATUS_NONE)) in ACTIVE_STATUSES:
            var row_tier := int(row.get("tier", T.TIER_NONE))
            if row_tier > best_tier:
                best_tier = row_tier
                best_code = str(code)
    profile["languages"] = active
    profile["attempts"] = total_attempts
    profile["best_score"] = best
    if best_tier > 0:
        profile["tier"] = best_tier
        profile["status"] = T.STATUS_ACTIVE
        var row: Dictionary = records.get(best_code, {})
        profile["cert_code"] = str(row.get("cert_code", profile.get("cert_code", "")))
        profile["issued_at"] = int(row.get("issued_at", profile.get("issued_at", 0)))
        profile["last_score"] = float(row.get("last_score", profile.get("last_score", 0.0)))
        profile["last_decision"] = str(row.get("last_decision", profile.get("last_decision", "")))
        profile["last_at"] = int(row.get("last_at", profile.get("last_at", 0)))
        profile["cooldown_until"] = 0
    elif not pending.is_empty():
        profile["tier"] = T.TIER_NONE
        profile["status"] = T.STATUS_PENDING_REVIEW
        profile["cooldown_until"] = 0
    else:
        profile["tier"] = T.TIER_NONE
        profile["status"] = T.STATUS_NONE
        profile["cooldown_until"] = 0


## Hồ sơ cũ chỉ có profile.languages: chuyển sang bản ghi từng ngôn ngữ một lần.
func _migrate_records() -> void:
    if records.is_empty():
        var value := status()
        var active := value in ACTIVE_STATUSES
        var tier_value := maxi(T.TIER_1, tier())
        var codes: Array = profile.get("languages", [])
        for entry in codes:
            var code := C.normalize_language(str(entry))
            if code.is_empty():
                continue
            var row := _blank_record(code)
            if active:
                row["status"] = T.STATUS_ACTIVE
                row["tier"] = tier_value
                row["best_score"] = best_score()
                row["attempts"] = attempts()
                row["cert_code"] = cert_code()
                row["issued_at"] = int(profile.get("issued_at", 0))
            records[code] = row
    _sync_profile_from_records()


func _normalised_records(source: Dictionary) -> Dictionary:
    var out: Dictionary = {}
    for key in source.keys():
        var row: Variant = source[key]
        if typeof(row) != TYPE_DICTIONARY:
            continue
        var code := C.normalize_language(str(key))
        if code.is_empty():
            continue
        var copy: Dictionary = (row as Dictionary).duplicate(true)
        copy["language"] = code
        out[code] = copy
    return out


func _append(kind: String, label: String, at: int) -> void:
    ledger.push_front({"kind": kind, "label": label, "at": at})
    ledger = ledger.slice(0, 40)


func _save() -> void:
    if not persist:
        return
    var payload := {
        "version": SAVE_VERSION,
        "user_id": user_id,
        "profile": profile,
        "records": records,
        "seen": seen,
        "ledger": ledger
    }
    var file := FileAccess.open(_save_path(), FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(payload))
        file.close()


## Hồ sơ Kiểm duyệt lưu riêng theo user_id: đổi tài khoản không kế thừa chứng chỉ.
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
    var raw_profile: Variant = data.get("profile", {})
    if typeof(raw_profile) == TYPE_DICTIONARY:
        var merged := _blank()
        for key in (raw_profile as Dictionary).keys():
            merged[key] = (raw_profile as Dictionary)[key]
        profile = merged
    var raw_records: Variant = data.get("records", {})
    records = _normalised_records(raw_records if typeof(raw_records) == TYPE_DICTIONARY else {})
    var raw_seen: Variant = data.get("seen", {})
    seen = raw_seen if typeof(raw_seen) == TYPE_DICTIONARY else {}
    var raw_ledger: Variant = data.get("ledger", [])
    ledger = raw_ledger if typeof(raw_ledger) == TYPE_ARRAY else []
    _migrate_records()
    return true
