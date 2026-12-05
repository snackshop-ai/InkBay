class_name ValidateTranslationEligibility
extends RefCounted

## Cổng kiểm tra thuần cho một tin tuyển dịch. Áp đủ 3 rào chắn ở cả UI lẫn
## hàm xử lý: không tự dịch truyện của mình, bắt buộc chứng chỉ ACTIVE đúng
## ngôn ngữ đích, và độc quyền 1 dịch giả / 1 ngôn ngữ / 1 truyện.
## Không đọc/ghi bản lưu và không phát sinh INK.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const CertGate = preload("res://scripts/validate_translator_cert_eligibility.gd")
const AssessTypes = preload("res://scripts/assessment_types.gd")


static func evaluate(job: Dictionary, ctx: Dictionary) -> Dictionary:
	if job == null or job.is_empty():
		return _fail("missing_job", "Không tìm thấy tin tuyển dụng.", "This listing could not be found.")
	var viewer: Dictionary = ctx.get("viewer", {})
	if MARKET.is_self_translation(job, viewer):
		return _fail(
			"self_translation",
			"Không thể tự dịch truyện của chính mình.",
			"You cannot translate your own story."
		)
	var language_status := str(ctx.get("language_assessment_status", AssessTypes.LANG_ACTIVE))
	var language_gate := CertGate.language_gate(MARKET.job_target(job), language_status)
	if not bool(language_gate.get("ok", false)):
		return _fail(
			str(language_gate.get("code", "language_exam_required")),
			str(language_gate.get("reason_vi", "")),
			str(language_gate.get("reason_en", ""))
		)
	var active_pairs: Array = ctx.get("active_pairs", [])
	if not MARKET.job_matches_cert(job, active_pairs):
		return _fail(
			"cert_required",
			"Cần Chứng chỉ Dịch giả ACTIVE cho ngôn ngữ đích (sau khi đạt bài đánh giá ngôn ngữ đó).",
			"An ACTIVE translator certificate is required for the target language, after passing that language assessment."
		)
	var story_id := str(job.get("story_id", ""))
	var language := MARKET.job_target(job)
	var taken: Variant = ctx.get("taken_keys", {})
	if typeof(taken) == TYPE_DICTIONARY and MARKET.language_taken(taken, story_id, language):
		return _fail(
			"language_taken",
			"Ngôn ngữ đích đã có dịch giả nhận hợp đồng.",
			"A translator already holds this target language."
		)
	var default_open := str(job.get("status", "Đang mở")) == "Đang mở"
	if not bool(ctx.get("job_open", default_open)):
		return _fail("job_closed", "Tin đã đóng.", "This listing is closed.")
	if bool(ctx.get("already_applied", false)):
		return _fail(
			"already_applied",
			"Bạn đã gửi hồ sơ cho tin này rồi.",
			"You already applied to this listing."
		)
	var stake := float(ctx.get("stake_ink", MARKET.STAKE_INK))
	if float(ctx.get("available_ink", 0.0)) < stake:
		return _fail(
			"insufficient_balance",
			"Số dư INK khả dụng chưa đủ 200 INK để đặt cọc.",
			"Your available INK is below the 200 INK deposit."
		)
	return {"ok": true, "code": "ok", "reason_vi": "", "reason_en": ""}


## Gom các cặp truyện|ngôn ngữ đã có người nhận từ hợp đồng, comic đã chốt và
## hồ sơ tuyển dụng đã được chấp nhận. Khóa theo đúng MARKET.accepted_key.
static func taken_keys_from(contracts: Array, comic_accepted: Variant = {}, hiring_applications: Array = []) -> Dictionary:
	var keys: Dictionary = {}
	for raw in contracts:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		if not _accepted_status(str(contract.get("status", ""))):
			continue
		_put(keys, str(contract.get("story_id", "")), str(contract.get("language", "")))
	if typeof(comic_accepted) == TYPE_DICTIONARY:
		for key in (comic_accepted as Dictionary).keys():
			var text := str(key).strip_edges()
			if not text.is_empty():
				keys[text] = true
	for raw in hiring_applications:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var application: Dictionary = raw
		if not _accepted_status(str(application.get("status", ""))):
			continue
		_put(
			keys,
			str(application.get("story_id", "")),
			str(application.get("language", application.get("target_language", "")))
		)
	return keys


static func is_available(job: Dictionary, ctx: Dictionary) -> bool:
	return bool(evaluate(job, ctx).get("ok", false))


static func reason_text(gate: Dictionary, code: String = "en") -> String:
	if bool(gate.get("ok", false)):
		return ""
	return AppLanguage.label(code, str(gate.get("reason_vi", "")), str(gate.get("reason_en", "")))


static func _accepted_status(status: String) -> bool:
	var key := status.strip_edges().to_upper()
	return key.begins_with("ACCEPTED") or key.begins_with("ACTIVE")


static func _put(keys: Dictionary, story_id: String, language: String) -> void:
	if story_id.strip_edges().is_empty() or language.strip_edges().is_empty():
		return
	keys[MARKET.accepted_key(story_id, language)] = true


static func _fail(code: String, reason_vi: String, reason_en: String) -> Dictionary:
	return {"ok": false, "code": code, "reason_vi": reason_vi, "reason_en": reason_en}
