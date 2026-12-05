class_name ReviewerCertTypes
extends RefCounted

# Hằng số & từ vựng của Bài thi cấp Chứng chỉ Đánh giá (REVIEWER).
# Bài thi chỉ kiểm tra hiểu biết quy chế và năng lực chấm bản dịch văn bản:
# 100% NOVEL + COMIC, không audio, không câu hỏi nghe. Bài thi không phát INK,
# không tạo quỹ và không in thưởng: các con số cọc 2 INK/lượt và quỹ
# (200 + 2N) INK phiên 10 ngày chỉ xuất hiện như TÌNH HUỐNG KIỂM TRA QUY CHẾ.

const RATE_INK_PER_PI := 100.0

# ---------------------------------------------------------------- cấu trúc đề

const GROUP_A := "A"
const GROUP_B := "B"
const GROUP_C := "C"
const GROUP_ORDER := [GROUP_A, GROUP_B, GROUP_C]
const GROUP_COUNTS := {GROUP_A: 3, GROUP_B: 5, GROUP_C: 4}
const GROUP_POINTS := {GROUP_A: 30.0, GROUP_B: 40.0, GROUP_C: 30.0}
const POINTS_A := 10.0
const POINTS_B := 8.0
const POINTS_C := 7.5
const EXAM_QUESTION_COUNT := 12
const RUBRIC_AXES := ["meaning", "natural", "verdict"]

# ---------------------------------------------------------------- ngưỡng

const PASS_SCORE := 80.0
const MIN_EXAM_SECONDS := 90
const COOLDOWN_HOURS := 72
const COOLDOWN_SECONDS := COOLDOWN_HOURS * 3600

# Bật hậu kiểm: bài đạt sẽ sang PENDING_REVIEW thay vì ACTIVE ngay.
const POST_REVIEW_ENABLED := false

# ---------------------------------------------------------------- trạng thái

const STATUS_NONE := "NONE"
const STATUS_ACTIVE := "ACTIVE"
const STATUS_PENDING := "PENDING_REVIEW"

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_ANOMALY := "anomaly"
const DECISION_LABELS := {
	DECISION_PASS: "ĐẠT · CẤP CHỨNG CHỈ",
	DECISION_FAIL: "CHƯA ĐẠT · THI LẠI SAU 72 GIỜ",
	DECISION_CRITICAL: "CHƯA ĐẠT · SAI CÂU ĐIỂM LIỆT",
	DECISION_ANOMALY: "CHƯA ĐẠT · THỜI GIAN BẤT THƯỜNG"
}
const DECISION_TONES := {
	DECISION_PASS: "ok",
	DECISION_FAIL: "danger",
	DECISION_CRITICAL: "danger",
	DECISION_ANOMALY: "warning"
}

# ---------------------------------------------------------------- ngôn ngữ

const LANGS := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]
const LANGUAGES := [
	{"code": "en", "label": "Tiếng Anh", "native": "English", "short": "EN"},
	{"code": "vi", "label": "Tiếng Việt", "native": "Tiếng Việt", "short": "VI"},
	{"code": "zh", "label": "Tiếng Trung", "native": "中文", "short": "ZH"},
	{"code": "ja", "label": "Tiếng Nhật", "native": "日本語", "short": "JA"},
	{"code": "ko", "label": "Tiếng Hàn", "native": "한국어", "short": "KO"},
	{"code": "es", "label": "Tiếng Tây Ban Nha", "native": "Español", "short": "ES"},
	{"code": "fr", "label": "Tiếng Pháp", "native": "Français", "short": "FR"},
	{"code": "de", "label": "Tiếng Đức", "native": "Deutsch", "short": "DE"},
	{"code": "pt", "label": "Tiếng Bồ Đào Nha", "native": "Português", "short": "PT"},
	{"code": "ru", "label": "Tiếng Nga", "native": "Русский", "short": "RU"},
	{"code": "id", "label": "Tiếng Indonesia", "native": "Bahasa Indonesia", "short": "ID"},
	{"code": "th", "label": "Tiếng Thái", "native": "ไทย", "short": "TH"}
]


static func normalize_language(code: String) -> String:
	var key := str(code).strip_edges().to_lower()
	return key if LANGS.has(key) else ""


static func is_known_language(code: String) -> bool:
	return not normalize_language(code).is_empty()


static func language_label(code: String) -> String:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return str(entry.get("label", code))
	return str(code).to_upper()


static func language_native(code: String) -> String:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return str(entry.get("native", code))
	return str(code).to_upper()


static func language_short(code: String) -> String:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return str(entry.get("short", code.to_upper()))
	return str(code).to_upper()


static func group_count(group: String) -> int:
	return int(GROUP_COUNTS.get(group, 0))


static func group_points(group: String) -> float:
	return float(GROUP_POINTS.get(group, 0.0))


static func item_points(group: String) -> float:
	match group:
		GROUP_A:
			return POINTS_A
		GROUP_B:
			return POINTS_B
		GROUP_C:
			return POINTS_C
	return 0.0


static func decision_label(decision: String) -> String:
	return str(DECISION_LABELS.get(decision, DECISION_FAIL))


static func decision_tone(decision: String) -> String:
	return str(DECISION_TONES.get(decision, "danger"))


static func status_after_pass() -> String:
	return STATUS_PENDING if POST_REVIEW_ENABLED else STATUS_ACTIVE
