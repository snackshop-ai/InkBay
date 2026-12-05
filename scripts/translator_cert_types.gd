class_name TranslatorCertTypes
extends RefCounted

# Hằng số & từ vựng của module Chứng chỉ Dịch giả INKBAY.
# Chứng chỉ được quản lý theo TỪNG CHIỀU cụ thể (sourceLang -> targetLang):
# "en->vi" và "vi->en" là hai chứng chỉ độc lập. Điều kiện dự thi là Chứng chỉ
# ngôn ngữ bản địa NATIVE của targetLang ở trạng thái ACTIVE.
# Đề 13 mục / 100 điểm: A 5×7 đoạn văn NOVEL, B 5×7 thoại COMIC, C 3×10 quy chế.
# Toàn bộ là văn bản NOVEL/COMIC; không có audio, không phát INK.

const RATE_INK_PER_PI := 100.0

const LANGUAGES := [
	{"code": "en", "label": "Tiếng Anh", "short": "EN"},
	{"code": "vi", "label": "Tiếng Việt", "short": "VI"},
	{"code": "zh", "label": "Tiếng Trung", "short": "ZH"},
	{"code": "ja", "label": "Tiếng Nhật", "short": "JA"},
	{"code": "ko", "label": "Tiếng Hàn", "short": "KO"},
	{"code": "es", "label": "Tiếng Tây Ban Nha", "short": "ES"},
	{"code": "fr", "label": "Tiếng Pháp", "short": "FR"},
	{"code": "de", "label": "Tiếng Đức", "short": "DE"},
	{"code": "pt", "label": "Tiếng Bồ Đào Nha", "short": "PT"},
	{"code": "ru", "label": "Tiếng Nga", "short": "RU"},
	{"code": "id", "label": "Tiếng Indonesia", "short": "ID"},
	{"code": "th", "label": "Tiếng Thái", "short": "TH"}
]

const SOURCE_NAMES := {
	"vi": "Tiếng Việt",
	"en": "Tiếng Anh",
	"zh": "Tiếng Trung",
	"ja": "Tiếng Nhật",
	"ko": "Tiếng Hàn",
	"es": "Tiếng Tây Ban Nha",
	"fr": "Tiếng Pháp",
	"de": "Tiếng Đức",
	"pt": "Tiếng Bồ Đào Nha",
	"ru": "Tiếng Nga",
	"id": "Tiếng Indonesia",
	"th": "Tiếng Thái"
}

const SEP := "->"
const DEFAULT_SOURCE := "en"

const GROUP_A := "novel"
const GROUP_B := "comic"
const GROUP_C := "policy"
const GROUP_ORDER := [GROUP_A, GROUP_B, GROUP_C]
const GROUP_WEIGHTS := {GROUP_A: 35.0, GROUP_B: 35.0, GROUP_C: 30.0}
const GROUP_ITEM_COUNTS := {GROUP_A: 5, GROUP_B: 5, GROUP_C: 3}
const GROUP_ITEM_POINTS := {GROUP_A: 7.0, GROUP_B: 7.0, GROUP_C: 10.0}
const GROUP_LABELS := {
	GROUP_A: "Nhóm A · Dịch & thẩm định đoạn văn NOVEL",
	GROUP_B: "Nhóm B · Dịch & thẩm định thoại/khung truyện COMIC",
	GROUP_C: "Nhóm C · Quy chế dịch thuật INKBAY"
}
const GROUP_SHORT := {GROUP_A: "NHÓM A", GROUP_B: "NHÓM B", GROUP_C: "NHÓM C"}
const GROUP_HINTS := {
	GROUP_A: "Đúng chiều sourceLang -> targetLang: ngữ nghĩa, sắc thái và giọng kể, tên riêng, cách xưng hô.",
	GROUP_B: "Đúng chiều sourceLang -> targetLang: khẩu ngữ tự nhiên, vừa khung thoại, biểu cảm nhân vật; chỉ dùng chữ, không audio.",
	GROUP_C: "1 dịch giả / 1 ngôn ngữ / 1 tác phẩm, cọc ứng viên 200 INK, phiên đánh giá 10 ngày, ẩn danh người dịch, chống xung đột vai trò, cọc 2 INK mỗi lượt, quỹ (200 + 2N) INK từ nguồn thực có chia theo trọng số tầng, chia 90/1/9, khóa 90 ngày, 100 INK = 1 Pi."
}
const EXAM_QUESTION_COUNT := 13

const AXIS_FIDELITY := "fidelity"
const AXIS_TONE := "tone"
const AXIS_ADDRESS := "address"
const AXIS_NAMES := "names"
const AXIS_COLLOQUIAL := "colloquial"
const AXIS_BREVITY := "brevity"
const AXIS_EXPRESSION := "expression"
const AXIS_PANEL := "panel"

const NOVEL_AXES := {
	AXIS_FIDELITY: "Độ sát nghĩa",
	AXIS_TONE: "Sắc thái và giọng kể",
	AXIS_ADDRESS: "Cách xưng hô",
	AXIS_NAMES: "Tên riêng"
}
const COMIC_AXES := {
	AXIS_COLLOQUIAL: "Khẩu ngữ tự nhiên",
	AXIS_BREVITY: "Vừa khung thoại",
	AXIS_EXPRESSION: "Biểu cảm nhân vật",
	AXIS_PANEL: "Chỉ dùng chữ, không audio"
}
const NOVEL_AXIS_ORDER := [AXIS_FIDELITY, AXIS_TONE, AXIS_ADDRESS, AXIS_NAMES]
const COMIC_AXIS_ORDER := [AXIS_COLLOQUIAL, AXIS_BREVITY, AXIS_EXPRESSION, AXIS_PANEL]
const CRITICAL_KINDS := ["direction", "identity", "conflict", "mint"]

const KIND_NOVEL := "NOVEL"
const KIND_COMIC := "COMIC"

const CANDIDATE_STAKE_INK := 200.0
const EVALUATION_DAYS := 3
const EVALUATION_DEPOSIT_INK := 2.0
const SHALLOW_REVIEW_LOSS_INK := 1.0
const WORK_LOCK_DAYS := 90
const TRANSLATOR_SHARE := 0.90
const INVITER_SHARE := 0.01
const PLATFORM_SHARE := 0.09

const PASS_SCORE := 80.0
const MIN_EXAM_SECONDS := 120
const COOLDOWN_HOURS := 72
const COOLDOWN_SECONDS := COOLDOWN_HOURS * 3600
const EXAM_LIMIT_SECONDS := 2700

const POST_REVIEW_ENABLED := false

const STATUS_NONE := "none"
const STATUS_ACTIVE := "ACTIVE"
const STATUS_PENDING_REVIEW := "PENDING_REVIEW"
const STATUS_PROBATION := "probation"
const STATUS_REVOKED := "revoked_suspended"
const STATUS_LABELS := {
	STATUS_NONE: "CHƯA THI",
	STATUS_ACTIVE: "ACTIVE",
	STATUS_PENDING_REVIEW: "PENDING_REVIEW",
	STATUS_PROBATION: "PROBATION",
	STATUS_REVOKED: "REVOKED · TẠM ĐÌNH CHỈ"
}
const STATUS_LONG := {
	STATUS_NONE: "Chưa có chứng chỉ cho chiều dịch này.",
	STATUS_ACTIVE: "Đã đạt · được ứng tuyển đúng chiều dịch này.",
	STATUS_PENDING_REVIEW: "Đã nộp bài, đang chờ hậu kiểm — chưa thể mở bài thi mới.",
	STATUS_PROBATION: "Đang theo dõi chất lượng bản dịch thực tế.",
	STATUS_REVOKED: "Tạm đình chỉ quyền ứng tuyển chiều dịch này."
}
const STATUS_TONES := {
	STATUS_NONE: "neutral",
	STATUS_ACTIVE: "ok",
	STATUS_PENDING_REVIEW: "warning",
	STATUS_PROBATION: "warning",
	STATUS_REVOKED: "danger"
}

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_BLOCKED := "blocked"
const DECISION_ANOMALY := "anomaly"
const DECISION_LABELS := {
	DECISION_PASS: "ĐẠT · CẤP CHỨNG CHỈ DỊCH GIẢ",
	DECISION_FAIL: "CHƯA ĐẠT",
	DECISION_CRITICAL: "CHƯA ĐẠT · SAI CÂU ĐIỂM LIỆT",
	DECISION_BLOCKED: "KHÔNG ĐỦ TƯ CÁCH DỰ THI",
	DECISION_ANOMALY: "CHƯA ĐẠT · THỜI GIAN BẤT THƯỜNG"
}

static func normalize_language(value: Variant) -> String:
	var raw := str(value).strip_edges().to_lower().replace("_", "-")
	if raw.is_empty():
		return ""
	var base := raw.split("-")[0]
	if not is_known_language(base):
		return ""
	return base

static func is_known_language(code: String) -> bool:
	for entry in LANGUAGES:
		if str((entry as Dictionary).get("code", "")) == code:
			return true
	return false

static func language_codes() -> Array:
	var out: Array = []
	for entry in LANGUAGES:
		out.append(str((entry as Dictionary).get("code", "")))
	return out

static func language_label(code: String) -> String:
	for entry in LANGUAGES:
		if str((entry as Dictionary).get("code", "")) == code:
			return str((entry as Dictionary).get("label", code))
	return code.to_upper()

static func language_short(code: String) -> String:
	for entry in LANGUAGES:
		if str((entry as Dictionary).get("code", "")) == code:
			return str((entry as Dictionary).get("short", code.to_upper()))
	return code.to_upper()

## Khóa chiều dịch chuẩn: "en->vi". Trả về "" nếu chiều không hợp lệ.
static func direction(source: String, target: String) -> String:
	var src := normalize_language(source)
	var tgt := normalize_language(target)
	if src.is_empty() or tgt.is_empty() or src == tgt:
		return ""
	return "%s%s%s" % [src, SEP, tgt]

## Phân giải khóa di sản ("en-vi", "en|vi", "ja") về chiều chuẩn mà KHÔNG gọi
# direction_source/direction_target (tránh đệ quy). Đây là nơi duy nhất hiểu
# dữ liệu cũ cấp chứng chỉ theo ngôn ngữ đích thành "vi-><đích>".
static func legacy_direction(key: Variant) -> String:
	var text := str(key).strip_edges().to_lower().replace("–", "-").replace("—", "-")
	var parts := text.replace("|", "-").split("-", false)
	if parts.size() < 2:
		var single := normalize_language(text)
		if single.is_empty():
			return ""
		return direction(DEFAULT_SOURCE, single)
	var first := normalize_language(str(parts[0]))
	var second := normalize_language(str(parts[1]))
	if first.is_empty() or second.is_empty() or first == second:
		return ""
	var cert_language := second
	if second == "vi" and first != "vi":
		cert_language = first
	return direction("vi" if cert_language != "vi" else DEFAULT_SOURCE, cert_language)

static func direction_source(key: Variant) -> String:
	var text := str(key).strip_edges().to_lower().replace("→", SEP)
	if not text.contains(SEP):
		text = legacy_direction(text)
		if text.is_empty():
			return ""
	return normalize_language(text.split(SEP)[0])

static func direction_target(key: Variant) -> String:
	var text := str(key).strip_edges().to_lower().replace("→", SEP)
	if not text.contains(SEP):
		text = legacy_direction(text)
		if text.is_empty():
			return ""
	var parts := text.split(SEP)
	if parts.size() < 2:
		return ""
	return normalize_language(parts[1])

static func is_valid_direction(key: Variant) -> bool:
	return not direction(direction_source(key), direction_target(key)).is_empty()

## Chuẩn hóa mọi dạng khóa cũ ("en-vi", "en|vi") về chiều hợp lệ.
# Bản mô phỏng cũ cấp chứng chỉ theo ngôn ngữ đích khi ứng tuyển, nên dữ liệu
# di sản được hiểu là chiều "vi-><ngôn ngữ đích>" và không tự cấp chiều ngược.
static func normalize_direction(key: Variant) -> String:
	var text := str(key).strip_edges().to_lower().replace("–", "-").replace("—", "-").replace("→", SEP)
	if text.contains(SEP):
		return direction(direction_source(text), direction_target(text))
	return legacy_direction(text)

## Đảo chiều: "en->vi" thành "vi->en".
static func swap(key: Variant) -> String:
	return direction(direction_target(key), direction_source(key))

static func direction_short(key: Variant) -> String:
	return "%s → %s" % [language_short(direction_source(key)), language_short(direction_target(key))]

static func direction_label(key: Variant) -> String:
	var src := direction_source(key)
	var tgt := direction_target(key)
	if src.is_empty() or tgt.is_empty():
		return str(key)
	return "%s → %s" % [AppLanguage.t(language_label(src)), AppLanguage.t(language_label(tgt))]

static func target_inline(key: Variant) -> String:
	var name := language_label(direction_target(key))
	if name.is_empty():
		return direction_target(key)
	return name.substr(0, 1).to_lower() + name.substr(1)

static func source_inline(key: Variant) -> String:
	var name := language_label(direction_source(key))
	if name.is_empty():
		return direction_source(key)
	return name.substr(0, 1).to_lower() + name.substr(1)

static func all_directions() -> Array:
	var out: Array = []
	for source in language_codes():
		for target in language_codes():
			var key := direction(str(source), str(target))
			if not key.is_empty():
				out.append(key)
	return out

static func directions_from(source: String) -> Array:
	var out: Array = []
	var src := normalize_language(source)
	for target in language_codes():
		var key := direction(src, str(target))
		if not key.is_empty():
			out.append(key)
	return out

static func directions_into(target: String) -> Array:
	var out: Array = []
	var tgt := normalize_language(target)
	for source in language_codes():
		var key := direction(str(source), tgt)
		if not key.is_empty():
			out.append(key)
	return out

## Khóa chiều tương ứng với một ngôn ngữ đích (tương thích dữ liệu cũ "xx-vi").
# "en" -> "vi->en", "vi" -> "en->vi", "ja" -> "en->ja".
static func pair_code(source: String) -> String:
	var code := normalize_language(source)
	if code.is_empty():
		return ""
	if code == DEFAULT_SOURCE:
		return direction("vi", DEFAULT_SOURCE)
	return direction(DEFAULT_SOURCE, code)

static func pair_source(pair: Variant) -> String:
	return direction_source(normalize_direction(pair))

static func pair_target(pair: Variant) -> String:
	return direction_target(normalize_direction(pair))

static func pair_target_name(pair: Variant) -> String:
	return language_label(pair_target(pair))

static func pair_foreign(pair: Variant) -> String:
	var key := normalize_direction(pair)
	var src := direction_source(key)
	var tgt := direction_target(key)
	if tgt == "vi" and src != "vi":
		return src
	if src == "vi" and tgt != "vi":
		return tgt
	return src

static func pair_short(pair: Variant) -> String:
	return direction_short(pair)

static func pair_label(pair: Variant) -> String:
	return direction_label(pair)

static func group_weight(group: String) -> int:
	return int(GROUP_WEIGHTS.get(group, 0.0))

static func group_points(group: String) -> float:
	return float(GROUP_ITEM_POINTS.get(group, 0.0))

static func group_count(group: String) -> int:
	return int(GROUP_ITEM_COUNTS.get(group, 0))

static func group_label(group: String) -> String:
	return str(GROUP_LABELS.get(group, ""))

static func group_short(group: String) -> String:
	return str(GROUP_SHORT.get(group, group.to_upper()))

static func group_hint(group: String) -> String:
	return str(GROUP_HINTS.get(group, ""))

static func axis_label(group: String, axis: String) -> String:
	if group == GROUP_B:
		return str(COMIC_AXES.get(axis, axis))
	return str(NOVEL_AXES.get(axis, axis))

static func axis_order(group: String) -> Array:
	return COMIC_AXIS_ORDER if group == GROUP_B else NOVEL_AXIS_ORDER

static func status_label(status: String) -> String:
	return str(STATUS_LABELS.get(status, STATUS_LABELS[STATUS_NONE]))

static func status_long(status: String) -> String:
	return str(STATUS_LONG.get(status, STATUS_LONG[STATUS_NONE]))

static func status_tone(status: String) -> String:
	return str(STATUS_TONES.get(status, "neutral"))

static func decision_label(decision: String) -> String:
	return str(DECISION_LABELS.get(decision, decision))

static func status_after_pass() -> String:
	return STATUS_PENDING_REVIEW if POST_REVIEW_ENABLED else STATUS_ACTIVE
