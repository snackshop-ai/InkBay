class_name UserCertifications
extends RefCounted

# Nguồn duy nhất dựng `certifiedLanguages` từ các kho chứng chỉ thật của tài
# khoản: LanguageExamState + AssessmentState (bản địa), TranslatorCertState
# (dịch giả), EvaluationCertState (đánh giá), ModeratorCertState (kiểm duyệt).
# Mỗi giá trị chỉ là ACTIVE / PENDING_REVIEW / NONE theo đúng ngôn ngữ ISO.
# Tuyệt đối không đọc appLanguage và không suy chứng chỉ từ một nativeLanguage.

const C = preload("res://scripts/certified_languages.gd")
const AssessTypes = preload("res://scripts/assessment_types.gd")
const ExamTypes = preload("res://scripts/language_exam_types.gd")
const TranslatorTypes = preload("res://scripts/translator_cert_types.gd")
const ModeratorTypes = preload("res://scripts/moderator_cert_types.gd")


static func build(ctx: Dictionary) -> Dictionary:
    var map: Dictionary = {}
    _merge_native(map, ctx.get("language_assessment"), ctx.get("language_exam"), ctx.get("language_exam_statuses"))
    _merge_translator(map, ctx.get("translator_cert"), ctx.get("translator_pairs"))
    _merge_evaluation(map, ctx.get("evaluation_cert"), ctx.get("verified_languages"))
    _merge_moderation(map, ctx.get("moderator_cert"), ctx.get("moderation_languages"), bool(ctx.get("moderation_active", false)))
    return C.normalized_copy(map)


## Dựng bản đồ từ cửa sổ ứng dụng Godot (app.gd).
static func from_app(app: Variant) -> Dictionary:
    if app == null:
        return {}
    var store: Variant = app.get("store")
    var evaluation: Variant = app.get("evaluation_cert")
    if evaluation == null and store != null:
        evaluation = store.get("evaluation_cert")
    var ctx := {
        "language_assessment": app.get("language_assessment"),
        "language_exam": app.get("language_exam"),
        "translator_cert": app.get("translator_cert"),
        "evaluation_cert": evaluation,
        "moderator_cert": app.get("moderator_cert"),
    }
    if store != null and store.has_method("legacy_verified_languages"):
        ctx["verified_languages"] = store.legacy_verified_languages()
    return build(ctx)


static func has_active(cert_map: Dictionary, code: String, kind: String) -> bool:
    return C.status(cert_map, code, kind) == C.STATUS_ACTIVE


static func has_pending(cert_map: Dictionary, code: String, kind: String) -> bool:
    return C.status(cert_map, code, kind) == C.STATUS_PENDING


static func row(cert_map: Dictionary, code: String) -> Dictionary:
    return C.record(cert_map, code)


static func _put(map: Dictionary, code: Variant, kind: String, status: String) -> void:
    var normalized := C.normalize_language(code)
    if normalized.is_empty():
        return
    var current := C.status(map, normalized, kind)
    C.set_status(map, normalized, kind, C.merge_status(current, status))


static func _merge_native(map: Dictionary, assessment: Variant, exam_state: Variant, extra: Variant) -> void:
    if assessment != null:
        if assessment.has_method("active_languages"):
            for code in assessment.active_languages():
                _put(map, code, C.KIND_NATIVE, C.STATUS_ACTIVE)
        if assessment.has_method("pending_languages"):
            for code in assessment.pending_languages():
                _put(map, code, C.KIND_NATIVE, C.STATUS_PENDING)
    if exam_state != null:
        var records: Variant = exam_state.get("records")
        if typeof(records) == TYPE_DICTIONARY:
            for code in (records as Dictionary).keys():
                var record: Variant = (records as Dictionary)[code]
                if typeof(record) != TYPE_DICTIONARY:
                    continue
                var value := str((record as Dictionary).get("status", ExamTypes.STATUS_NOT_STARTED))
                if value == ExamTypes.STATUS_ACTIVE:
                    _put(map, code, C.KIND_NATIVE, C.STATUS_ACTIVE)
                elif value == ExamTypes.STATUS_PENDING_REVIEW:
                    _put(map, code, C.KIND_NATIVE, C.STATUS_PENDING)
    if typeof(extra) == TYPE_DICTIONARY:
        for code in (extra as Dictionary).keys():
            _put(map, code, C.KIND_NATIVE, (extra as Dictionary)[code])


static func _merge_translator(map: Dictionary, translator: Variant, legacy_pairs: Variant) -> void:
    if translator != null:
        if translator.has_method("active_targets"):
            for code in translator.active_targets():
                _put(map, code, C.KIND_TRANSLATOR, C.STATUS_ACTIVE)
        if translator.has_method("pending_targets"):
            for code in translator.pending_targets():
                _put(map, code, C.KIND_TRANSLATOR, C.STATUS_PENDING)
        return
    if typeof(legacy_pairs) == TYPE_ARRAY:
        for pair in (legacy_pairs as Array):
            var code := C.certified_language_of_pair(pair)
            _put(map, code, C.KIND_TRANSLATOR, C.STATUS_ACTIVE)


static func _merge_evaluation(map: Dictionary, evaluation: Variant, verified: Variant) -> void:
    if evaluation != null:
        if evaluation.has_method("languages_with"):
            for code in evaluation.languages_with("ACTIVE"):
                _put(map, code, C.KIND_EVALUATION, C.STATUS_ACTIVE)
            for code in evaluation.languages_with("PENDING_REVIEW"):
                _put(map, code, C.KIND_EVALUATION, C.STATUS_PENDING)
        return
    if typeof(verified) == TYPE_ARRAY:
        for code in (verified as Array):
            _put(map, code, C.KIND_EVALUATION, C.STATUS_ACTIVE)


static func _merge_moderation(map: Dictionary, moderator: Variant, legacy_languages: Variant, legacy_active: bool) -> void:
    if moderator != null:
        if moderator.has_method("active_languages"):
            for code in moderator.active_languages():
                _put(map, code, C.KIND_MODERATION, C.STATUS_ACTIVE)
        if moderator.has_method("pending_languages"):
            for code in moderator.pending_languages():
                _put(map, code, C.KIND_MODERATION, C.STATUS_PENDING)
        return
    if legacy_active and typeof(legacy_languages) == TYPE_ARRAY:
        for code in (legacy_languages as Array):
            _put(map, code, C.KIND_MODERATION, C.STATUS_ACTIVE)