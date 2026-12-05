class_name CertificateDetailsResolver
extends RefCounted

# Suy ra đúng 4 loại chứng chỉ THEO TỪNG NGÔN NGỮ ISO (lowercase):
#   - bản địa: từ LanguageExamState của chính ngôn ngữ đó
#   - dịch giả: ngôn ngữ ĐÍCH của bản dịch (TranslatorCertState)
#   - đánh giá: ngôn ngữ ĐÍCH của bản dịch (EvaluationCertState)
#   - kiểm duyệt: ngôn ngữ NỘI DUNG bị tố cáo (ModeratorCertState)
# Không suy chứng chỉ này từ chứng chỉ khác, không đọc appLanguage và không dùng
# một nativeLanguage chuỗi đơn trị làm nguồn quyền. Trạng thái chỉ có
# ACTIVE / PENDING_REVIEW / NOT_STARTED; mỗi dòng kèm lock_reason để UI hiển thị.

const T = preload("res://scripts/language_exam_types.gd")
const World := preload("res://scripts/world_languages_catalog.gd")
const Bank := preload("res://scripts/language_exam_question_bank.gd")
const Cert := preload("res://scripts/certified_languages.gd")
const TranslatorBank := preload("res://scripts/cert_question_bank.gd")
const TranslatorTypes := preload("res://scripts/translator_cert_types.gd")

const ROLE_ACTIVE := "ACTIVE"
const ROLE_ELIGIBLE := "ELIGIBLE"
const ROLE_LOCKED := "LOCKED"

const BLOCK_LANGUAGE := "LANGUAGE_NOT_ACTIVE"
const BLOCK_AUTHOR := "AUTHOR_BADGE"
const BLOCK_TRANSLATOR := "TRANSLATOR_BADGE"

const LOCK_PENDING := "PENDING_REVIEW"
const LOCK_ACTIVE := "ACTIVE"
const LOCK_COOLDOWN := "COOLDOWN"
const LOCK_NO_BANK := "NO_BANK"
const LOCK_NEEDS_NATIVE := "NEEDS_NATIVE"
const LOCK_ROLE := "ROLE_CONFLICT"

const KIND_TRANSLATOR := "translator"
const KIND_EVALUATION := "evaluation"
const KIND_MODERATION := "moderation"


## exam_language: ngôn ngữ đang mở trong hồ sơ (lớp 2), chỉ dùng để đặt thứ tự
# và chọn dòng trọng tâm; mọi dòng quyền vẫn đọc certifiedLanguages theo từng ngôn ngữ.
static func build(exam_state: RefCounted, exam_language: String, badges: Dictionary = {}, at: int = 0) -> Dictionary:
	var now_at := at if at > 0 else int(Time.get_unix_time_from_system())
	var native := World.canonicalize(exam_language)
	var ordered := ordered_languages(exam_state, native)
	var languages: Array = []
	for code in ordered:
		languages.append(language_row(exam_state, str(code), now_at))
	var has_author := bool(badges.get("author", false))
	var translator_badge: Variant = badges.get("translator", false)
	var has_translator := bool(translator_badge) if translator_badge != null else false
	var translator := role_rows(badges.get("translator_cert"), ordered, KIND_TRANSLATOR, has_author, has_translator)
	var evaluation := role_rows(badges.get("evaluation_cert"), ordered, KIND_EVALUATION, has_author, has_translator)
	var moderation := role_rows(badges.get("moderator_cert"), ordered, KIND_MODERATION, has_author, has_translator)
	var certified: Dictionary = {}
	for row in languages:
		var code := str(row.get("language", ""))
		var entry := {
			"language": code,
			"nativeStatus": exam_status_to_cert(str(row.get("status", T.STATUS_NOT_STARTED))),
			"translatorStatus": role_status_of(translator, code),
			"evaluationStatus": role_status_of(evaluation, code),
			"moderationStatus": role_status_of(moderation, code),
		}
		certified[code] = entry
		row["certified"] = entry
	var native_row: Dictionary = {}
	for row in languages:
		if str(row.get("language", "")) == native:
			native_row = row
			break
	if native_row.is_empty() and not languages.is_empty():
		native_row = languages[0]
	var language_active := str(native_row.get("status", "")) == T.STATUS_ACTIVE
	return {
		"exam_language": str(native_row.get("language", native)),
		"native_language": str(native_row.get("language", native)),
		"has_author_badge": has_author,
		"has_translator_badge": has_translator,
		"languages": languages,
		"translator": translator,
		"evaluation_languages": evaluation,
		"moderation_languages": moderation,
		"certifiedLanguages": certified,
		"moderation": role_detail("MODERATION", role_status_of(moderation, native) == T.STATUS_ACTIVE, true, language_active, has_author, has_translator),
		"evaluation": role_detail("EVALUATION", role_status_of(evaluation, native) == T.STATUS_ACTIVE, true, language_active, has_author, has_translator),
	}


static func ordered_languages(exam_state: RefCounted, native: String) -> Array:
	var codes: Array = []
	if not native.is_empty() and World.has(native):
		codes.append(native)
	for code in ["en", "vi", "ja"]:
		if not codes.has(code):
			codes.append(code)
	var extra: Array = []
	if exam_state != null and exam_state.get("records") is Dictionary:
		for language in (exam_state.get("records") as Dictionary).keys():
			var canonical := World.canonicalize(str(language))
			if canonical.is_empty() or codes.has(canonical) or extra.has(canonical):
				continue
			extra.append(canonical)
	extra.sort()
	return codes + extra


static func language_row(exam_state: RefCounted, language: String, _at: int) -> Dictionary:
	var record: Dictionary = exam_state.record_for(language)
	var attempts: Array = record.get("attempts", [])
	var latest: Dictionary = attempts[0] if not attempts.is_empty() else {}
	var report: Dictionary = latest.get("report", {}) if not latest.is_empty() else {}
	var status := str(record.get("status", T.STATUS_NOT_STARTED))
	if exam_state.has_method("native_evidence_status"):
		status = str(exam_state.call("native_evidence_status", language))
	var valid := status == T.STATUS_ACTIVE
	var lock_reason := ""
	var check: Dictionary = exam_state.can_start(language)
	if not bool(check.get("ok", false)):
		var error := str(check.get("error", ""))
		if error == T.ERROR_BANK_UNAVAILABLE:
			lock_reason = LOCK_NO_BANK
		elif error == T.ERROR_RETRY_COOLDOWN:
			lock_reason = LOCK_COOLDOWN
		elif str(record.get("status", "")) == T.STATUS_PENDING_REVIEW:
			lock_reason = LOCK_PENDING
		else:
			lock_reason = LOCK_ACTIVE
	return {
		"language": str(record.get("language", language)),
		"status": status,
		"attempts": attempts.size() if valid else 0,
		"certificate_code": str(latest.get("certificate_code", "")) if valid else "",
		"score_percent": float(report.get("total_percent", 0.0)) if valid else 0.0,
		"submitted_at": int(latest.get("submitted_at", 0)) if valid else 0,
		"retry_available_at": int(record.get("retry_available_at", 0)),
		"can_start_exam": lock_reason.is_empty(),
		"lock_reason": lock_reason,
		"has_bank": Bank.has_bank(str(record.get("language", language))),
	}


## Tương thích tên cũ: một dòng dịch giả chính là một dòng theo ngôn ngữ đích.
static func translator_row(row: Dictionary) -> Dictionary:
	var language_status := str(row.get("status", T.STATUS_NOT_STARTED))
	var status := ROLE_LOCKED
	if language_status == T.STATUS_ACTIVE:
		status = T.STATUS_ACTIVE
	elif language_status == T.STATUS_PENDING_REVIEW:
		status = T.STATUS_PENDING_REVIEW
	return {
		"language": str(row.get("language", "")),
		"language_status": language_status,
		"status": status,
		"unlocked": status == T.STATUS_ACTIVE,
	}


## Một dòng cho mỗi ngôn ngữ của một loại chứng chỉ. Store là kho chứng chỉ thật
# của loại đó; thiếu store nghĩa là chưa có chứng chỉ nào (không suy đoán).
## Danh sách dòng vai trò. Với Dịch giả, mỗi dòng là một CHIỀU dịch thật
# (source -> target), không gộp theo ngôn ngữ đích và không tự đổi nguồn.
static func role_rows(store: Variant, codes: Array, kind: String, has_author: bool, has_translator: bool) -> Array:
	if kind == KIND_TRANSLATOR:
		return translator_rows(store, codes, has_author, has_translator)
	var out: Array = []
	for code in codes:
		out.append(role_row(store, str(code), kind, has_author, has_translator))
	return out


## Dòng Dịch giả: đọc đúng cặp ACTIVE/PENDING đã lưu của tài khoản hiện tại,
# sau đó bổ sung dòng mặc định en->target cho ngôn ngữ còn có thể thi.
static func translator_rows(store: Variant, codes: Array, has_author: bool, has_translator: bool) -> Array:
	var out: Array = []
	var covered: Dictionary = {}
	var pairs: Array = []
	if store != null:
		if store.has_method("active_pairs"):
			for entry in store.call("active_pairs"):
				var key := TranslatorTypes.normalize_direction(entry)
				if not key.is_empty() and not pairs.has(key):
					pairs.append(key)
		if store.has_method("pending_review_pairs"):
			for entry in store.call("pending_review_pairs"):
				var key := TranslatorTypes.normalize_direction(entry)
				if not key.is_empty() and not pairs.has(key):
					pairs.append(key)
	pairs.sort()
	for entry in pairs:
		var direction := str(entry)
		var row := role_row(store, TranslatorTypes.direction_target(direction), KIND_TRANSLATOR, has_author, has_translator, direction)
		out.append(row)
		covered[str(row.get("language", ""))] = true
	for code in codes:
		var key := Cert.normalize_language(str(code))
		if key.is_empty() or covered.has(key):
			continue
		var direction := TranslatorTypes.direction(TranslatorTypes.DEFAULT_SOURCE, key)
		if direction.is_empty():
			continue
		out.append(role_row(store, key, KIND_TRANSLATOR, has_author, has_translator, direction))
		covered[key] = true
	return out


static func role_row(store: Variant, language: String, kind: String, has_author: bool, has_translator: bool, direction: String = "") -> Dictionary:
	var code := Cert.normalize_language(language)
	var dir := ""
	if kind == KIND_TRANSLATOR:
		dir = TranslatorTypes.normalize_direction(direction) if not direction.is_empty() else ""
		if dir.is_empty():
			dir = TranslatorTypes.direction(TranslatorTypes.DEFAULT_SOURCE, code)
	var status := T.STATUS_NOT_STARTED
	var native_active := false
	var cooldown := 0
	var tier := 0
	var cert_code := ""
	if store != null:
		match kind:
			KIND_TRANSLATOR:
				status = cert_status(store_direction_status(store, dir, code))
				native_active = bool(store_native_active(store, code))
				cooldown = int(store_direction_cooldown(store, dir, code))
				if status == T.STATUS_ACTIVE:
					cert_code = str(store_cert_code(store, dir))
			KIND_EVALUATION:
				status = cert_status(store_status_for(store, code))
				native_active = bool(store_native_active(store, code))
				cooldown = int(store_cooldown_for(store, code))
			KIND_MODERATION:
				status = cert_status(store_moderation_status_for(store, code))
				native_active = bool(store_native_active(store, code))
				cooldown = int(store_cooldown_for(store, code))
				tier = int(store_tier_for(store, code))
	var lock_reason := ""
	if status == T.STATUS_ACTIVE:
		lock_reason = LOCK_ACTIVE
	elif status == T.STATUS_PENDING_REVIEW:
		lock_reason = LOCK_PENDING
	elif has_author or has_translator:
		lock_reason = LOCK_ROLE
	elif kind == KIND_TRANSLATOR and not TranslatorBank.is_open(dir):
		lock_reason = LOCK_NO_BANK
	elif not native_active:
		lock_reason = LOCK_NEEDS_NATIVE
	elif cooldown > 0:
		lock_reason = LOCK_COOLDOWN
	var out := {
		"language": code,
		"kind": kind,
		"status": status,
		"unlocked": status == T.STATUS_ACTIVE,
		"language_status": native_status_label(native_active),
		"can_start_exam": lock_reason.is_empty(),
		"lock_reason": lock_reason,
		"retry_available_at": int(Time.get_unix_time_from_system()) + cooldown,
		"tier": tier,
		"certificate_code": cert_code,
	}
	if kind == KIND_TRANSLATOR:
		out["source"] = TranslatorTypes.direction_source(dir)
		out["target"] = TranslatorTypes.direction_target(dir)
		out["direction"] = dir
	return out
static func role_status_of(rows: Array, language: String) -> String:
	var code := Cert.normalize_language(language)
	for entry in rows:
		var row: Dictionary = entry
		if str(row.get("language", "")) == code:
			return str(row.get("status", T.STATUS_NOT_STARTED))
	return T.STATUS_NOT_STARTED


static func role_detail(kind: String, granted: bool, requires_language: bool, language_active: bool, has_author: bool, has_translator: bool) -> Dictionary:
	var requirements_met := (not requires_language or language_active) and not has_author and not has_translator
	var status := ROLE_ACTIVE if granted else (ROLE_ELIGIBLE if requirements_met else ROLE_LOCKED)
	var blocking := ""
	if status == ROLE_LOCKED:
		if requires_language and not language_active:
			blocking = BLOCK_LANGUAGE
		elif has_author:
			blocking = BLOCK_AUTHOR
		else:
			blocking = BLOCK_TRANSLATOR
	return {
		"kind": kind,
		"status": status,
		"granted": granted,
		"requires_language": requires_language,
		"language_active": language_active,
		"no_author_badge": not has_author,
		"no_translator_badge": not has_translator,
		"blocking_reason": blocking,
	}


static func row_for(details: Dictionary, language: String) -> Dictionary:
	var canonical := World.canonicalize(language)
	for row in details.get("languages", []):
		if str((row as Dictionary).get("language", "")) == canonical:
			return row
	return {}


static func role_row_for(details: Dictionary, kind: String, language: String, direction: String = "") -> Dictionary:
	var key := "translator"
	if kind == KIND_EVALUATION:
		key = "evaluation_languages"
	elif kind == KIND_MODERATION:
		key = "moderation_languages"
	var wanted := ""
	if kind == KIND_TRANSLATOR:
		wanted = TranslatorTypes.normalize_direction(direction) if not direction.is_empty() else ""
		if wanted.is_empty() and str(language).contains("->"):
			wanted = TranslatorTypes.normalize_direction(language)
	var code := Cert.normalize_language(language)
	var fallback: Dictionary = {}
	for entry in details.get(key, []):
		var row: Dictionary = entry
		if not wanted.is_empty():
			if str(row.get("direction", "")) == wanted:
				return row
			continue
		if str(row.get("language", "")) != code:
			continue
		if str(row.get("status", "")) == T.STATUS_ACTIVE:
			return row
		if fallback.is_empty():
			fallback = row
	return fallback


static func exam_status_to_cert(status: String) -> String:
	match status:
		T.STATUS_ACTIVE:
			return "ACTIVE"
		T.STATUS_PENDING_REVIEW:
			return "PENDING_REVIEW"
	return "NONE"


static func cert_status(value: Variant) -> String:
	var key := Cert.normalize_status(value)
	if key == Cert.STATUS_ACTIVE:
		return T.STATUS_ACTIVE
	if key == Cert.STATUS_PENDING:
		return T.STATUS_PENDING_REVIEW
	return T.STATUS_NOT_STARTED


static func native_status_label(active: bool) -> String:
	return T.STATUS_ACTIVE if active else T.STATUS_NOT_STARTED


static func store_status_for_target(store: Variant, code: String) -> String:
	if store != null and store.has_method("status_for_target"):
		return str(store.call("status_for_target", code))
	return "NONE"


## Chứng chỉ Dịch giả đọc theo ĐÚNG chiều "en->vi"; kho theo chiều có
# status()/cooldown_remaining(), kho di sản theo ngôn ngữ có status_for().
static func store_direction_status(store: Variant, direction: String, target: String = "") -> String:
	var status := "NONE"
	if store != null and store.has_method("status"):
		status = str(store.call("status", direction))
	elif store != null:
		status = store_status_for(store, direction)
	if status != "NONE" and status != T.STATUS_NOT_STARTED and not status.is_empty():
		return status
	# Kho di sản chỉ biết ngôn ngữ ĐÍCH (status_for), không biết chiều: chỉ đọc
	# dự phòng khi kho KHÔNG có hàm status() theo chiều. Kho thật theo chiều luôn
	# trả về trạng thái của đúng chiều và không đi qua nhánh này.
	var tgt := target
	if tgt.is_empty():
		tgt = TranslatorTypes.direction_target(direction)
	if tgt.is_empty() or (store != null and store.has_method("status")):
		return status
	if store != null and store.has_method("status_for"):
		return store_status_for(store, tgt)
	return status


static func store_direction_cooldown(store: Variant, direction: String, target: String = "") -> int:
	if store != null and store.has_method("cooldown_remaining"):
		return int(store.call("cooldown_remaining", direction))
	if store != null and store.has_method("cooldown_for_target"):
		var tgt := target
		if tgt.is_empty():
			tgt = TranslatorTypes.direction_target(direction)
		return store_cooldown_for_target(store, tgt)
	return store_cooldown_for(store, direction)


static func store_status_for(store: Variant, code: String) -> String:
	if store != null and store.has_method("status_for"):
		return str(store.call("status_for", code))
	return "NONE"


static func store_moderation_status_for(store: Variant, code: String) -> String:
	if store != null and store.has_method("moderation_status_for"):
		return str(store.call("moderation_status_for", code))
	return "NONE"


static func store_native_active(store: Variant, code: String) -> bool:
	if store != null and store.has_method("native_status_for"):
		return str(store.call("native_status_for", code)) == T.STATUS_ACTIVE
	return false


static func store_cooldown_for_target(store: Variant, code: String) -> int:
	if store != null and store.has_method("cooldown_for_target"):
		return int(store.call("cooldown_for_target", code))
	return 0


static func store_cooldown_for(store: Variant, code: String) -> int:
	if store != null and store.has_method("cooldown_remaining_for"):
		return int(store.call("cooldown_remaining_for", code))
	return 0


static func store_tier_for(store: Variant, code: String) -> int:
	if store != null and store.has_method("tier_for"):
		return int(store.call("tier_for", code))
	return 0


static func store_cert_code(store: Variant, code: String) -> String:
	if store != null and store.has_method("cert_code"):
		return str(store.call("cert_code", code))
	return ""
