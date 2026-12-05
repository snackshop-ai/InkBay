class_name LanguageExamTypes
extends RefCounted

# Hình dạng chuẩn của một lượt thi Chứng chỉ Ngôn ngữ bản địa (NATIVE):
# 12 mục / 100 điểm, 100% văn bản (NOVEL + COMIC), không audio.
#   Nhóm A 35 điểm: 5 câu x 7 điểm — ngữ pháp, chính tả, cú pháp & chuẩn mực.
#   Nhóm B 35 điểm: 5 câu x 7 điểm — sắc thái, thành ngữ, kính ngữ, xưng hô.
#   Nhóm C 30 điểm: 2 đoạn x 15 điểm — Structured Rubric 3 tiêu chí x 5 điểm.
# Đạt khi tổng >= 80/100 và không sai câu điểm liệt. Bài thi miễn phí, tuyệt
# đối không phát INK; sổ cái khép kín giữ nguyên 100 INK = 1 Pi.

const RATE_INK_PER_PI := 100.0

const STATUS_NOT_STARTED := "NOT_STARTED"
const STATUS_PENDING_REVIEW := "PENDING_REVIEW"
const STATUS_ACTIVE := "ACTIVE"
const STATUSES := [STATUS_NOT_STARTED, STATUS_PENDING_REVIEW, STATUS_ACTIVE]

const GROUP_A := "LANGUAGE_CORE"
const GROUP_B := "LANGUAGE_NUANCE"
const GROUP_C := "LANGUAGE_RUBRIC"
const GROUPS := [GROUP_A, GROUP_B, GROUP_C]

const GROUP_ITEM_COUNTS := {
	GROUP_A: 5,
	GROUP_B: 5,
	GROUP_C: 2,
}
const GROUP_WEIGHTS := {
	GROUP_A: 35.0,
	GROUP_B: 35.0,
	GROUP_C: 30.0,
}
const GROUP_ITEM_POINTS := {
	GROUP_A: 7.0,
	GROUP_B: 7.0,
	GROUP_C: 15.0,
}

const RUBRIC_CRITERIA := 3
const RUBRIC_CRITERION_POINTS := 5.0
const RUBRIC_KEYS := ["grammar", "natural", "context"]

const EXAM_QUESTION_COUNT := 12
const PASS_SCORE := 80
const TOTAL_PASS_PERCENT := 80
const GROUP_PASS_PERCENT := 0
const RETRY_COOLDOWN_HOURS := 72
const MIN_EXAM_SECONDS := 90
const DEFAULT_DURATION_SECONDS := 45 * 60

const CRITICAL_MACHINE := "machine_translation"
const CRITICAL_LAYER := "language_layer"
const CRITICAL_BYPASS := "native_bypass"
const CRITICAL_KINDS := [CRITICAL_MACHINE, CRITICAL_LAYER, CRITICAL_BYPASS]

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_ANOMALY := "anomaly"

# Bật hậu kiểm: bài đạt chuyển PENDING_REVIEW thay vì ACTIVE ngay.
const POST_REVIEW_ENABLED := false

const OPTION_IDS := ["A", "B", "C", "D"]

const TIMER_WARNING_SECONDS := 300
const TIMER_CRITICAL_SECONDS := 60

const FLAG_TIMEOUT := "SUBMITTED_BY_TIMEOUT"
const FLAG_SWITCHING := "EXCESSIVE_SCREEN_SWITCHING"
const FLAG_TOO_FAST := "TOO_FAST_FOR_READING"
const FLAG_MIN_DURATION := "BELOW_MINIMUM_DURATION"
const FLAG_INCOMPLETE := "INCOMPLETE_ANSWERS"

const ERROR_BANK_UNAVAILABLE := "BANK_UNAVAILABLE"
const ERROR_STATUS_LOCKED := "STATUS_LOCKED"
const ERROR_RETRY_COOLDOWN := "RETRY_COOLDOWN"
const ERROR_WRONG_LANGUAGE := "WRONG_LANGUAGE"
const ERROR_NO_ATTEMPT := "NO_ATTEMPT"

const OUTCOME_PASS := "PASS"
const OUTCOME_FAIL := "FAIL"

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


static func group_weight(group: String) -> float:
	return float(GROUP_WEIGHTS.get(group, 0.0))


static func group_weight_percent(group: String) -> int:
	return int(GROUP_WEIGHTS.get(group, 0.0))


static func group_points(group: String) -> float:
	return float(GROUP_ITEM_POINTS.get(group, 0.0))


static func group_count(group: String) -> int:
	return int(GROUP_ITEM_COUNTS.get(group, 0))


static func group_question_count(group: String) -> int:
	return int(GROUP_ITEM_COUNTS.get(group, 0))


static func is_status(value: String) -> bool:
	return STATUSES.has(value)


static func is_option(value: String) -> bool:
	return OPTION_IDS.has(value)


static func is_known_language(code: String) -> bool:
	for entry in LANGUAGES:
		if str((entry as Dictionary).get("code", "")) == code:
			return true
	return false


static func normalize_language(code: String) -> String:
	var value := code.strip_edges().to_lower().replace("_", "-")
	if value.is_empty():
		return ""
	var base := value.split("-")[0]
	return base if is_known_language(base) else ""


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


static func status_after_pass() -> String:
	return STATUS_PENDING_REVIEW if POST_REVIEW_ENABLED else STATUS_ACTIVE


static func decision_label(decision: String, ui_language: String = "vi") -> String:
	return LanguageExamStrings.t("decision_%s" % decision, ui_language)


static func format_clock(total_seconds: int) -> String:
	var safe := maxi(0, total_seconds)
	return "%02d:%02d" % [safe / 60, safe % 60]


static func format_remaining(total_seconds: int) -> String:
	var safe := maxi(0, total_seconds)
	var hours := safe / 3600
	var minutes := (safe % 3600) / 60
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	return "%dm %02ds" % [minutes, safe % 60]