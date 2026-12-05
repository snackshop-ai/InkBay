class_name AssessmentTypes
extends RefCounted

# ---------------------------------------------------------------- kinh tế & quy đổi

const RATE_INK_PER_PI := 100.0

# ---------------------------------------------------------------- cấu trúc đề

const EXAM_QUESTION_COUNT := 10
const EXAM_DURATION_SECONDS := 900

const PART_STYLE := "style"
const PART_COMPARE := "compare"
const PART_VIOLATION := "violation"
const PART_ORDER := [PART_STYLE, PART_COMPARE, PART_VIOLATION]
const PART_WEIGHTS := {PART_STYLE: 0.40, PART_COMPARE: 0.35, PART_VIOLATION: 0.25}
const PART_COUNTS := {PART_STYLE: 4, PART_COMPARE: 3, PART_VIOLATION: 3}
const PART_LABELS := {
	PART_STYLE: "Sắc thái, tiếng lóng & thành ngữ",
	PART_COMPARE: "So sánh & chấm chất lượng bản dịch",
	PART_VIOLATION: "Đối chiếu vi phạm & thực hành dịch"
}
const PART_SHORT := {PART_STYLE: "Sắc thái", PART_COMPARE: "So sánh", PART_VIOLATION: "Vi phạm"}

const KIND_MCQ := "mcq"
const KIND_ESSAY := "essay"

# ---------------------------------------------------------------- ngưỡng phán quyết

const PASS_SCORE := 80.0
const FAIL_SCORE := 75.0
const MIN_DURATION_SECONDS := 90
const MIN_ESSAY_WORDS := 80
const ESSAY_MIN_WORDS_SPAN := 40

const COOLDOWN_FIRST_HOURS := 24
const COOLDOWN_REPEAT_HOURS := 72

# ---------------------------------------------------------------- cấp bậc

const TIER_NONE := 0
const TIER_1 := 1
const TIER_2 := 2
const TIER_3 := 3
const TIER_LABELS := {
	TIER_NONE: "Chưa đạt chuẩn",
	TIER_1: "Bậc 1 · Ngôn ngữ Cơ bản",
	TIER_2: "Bậc 2 · Thẩm định Trung cấp",
	TIER_3: "Bậc 3 · Thẩm định Cấp cao"
}
const TIER_SHORT := {
	TIER_NONE: "Chưa đạt",
	TIER_1: "Bậc 1",
	TIER_2: "Bậc 2",
	TIER_3: "Bậc 3 Cấp cao"
}
const TIER_CODES := {TIER_NONE: "—", TIER_1: "LA1", TIER_2: "LA2", TIER_3: "LA3"}

const B2_MIN_CASES := 25
const B2_MIN_ACCURACY := 88.0
const B3_MIN_CASES := 50
const B3_MIN_CASES_AT_TIER := 25
const B3_MIN_ACCURACY := 93.0
const DEMOTE_B3_ACCURACY := 90.0
const DEMOTE_B2_ACCURACY := 84.0
const TIMEOUT_LOCK_HOURS := 24
const MAX_CONSECUTIVE_TIMEOUTS := 2

# ---------------------------------------------------------------- phán quyết

const VERDICT_PASS := "PASS"
const VERDICT_FAIL := "FAIL"
const VERDICT_BORDERLINE := "BORDERLINE"
const VERDICT_LABELS := {
	VERDICT_PASS: "ĐẠT",
	VERDICT_FAIL: "CHƯA ĐẠT",
	VERDICT_BORDERLINE: "CHUYỂN THẨM ĐỊNH CHÉO"
}
const VERDICT_NOTES := {
	VERDICT_PASS: "Tổng điểm >= 80% và đúng 100% câu hỏi bắt buộc.",
	VERDICT_FAIL: "Chưa đủ điều kiện đạt toàn diện.",
	VERDICT_BORDERLINE: "Điểm 75%–79% với đủ cổng bắt buộc: ẩn danh chuyển Nhóm Thẩm định Bậc 2 / Bậc 3 chấm chéo."
}

const FLAG_TOO_FAST := "too_fast"
const FLAG_INCONSISTENT := "inconsistent"
const FLAG_INCOMPLETE := "incomplete"
const FLAG_LABELS := {
	FLAG_TOO_FAST: "Nộp quá nhanh (< 90 giây)",
	FLAG_INCONSISTENT: "Mâu thuẫn giữa trắc nghiệm và bài tự luận",
	FLAG_INCOMPLETE: "Chưa hoàn thành đủ 10 câu"
}

const GATE_MACHINE := "gate_machine_translation"
const GATE_EVIDENCE := "gate_evidence"
const GATE_OBJECTIVITY := "gate_objectivity"
const GATE_LABELS := {
	GATE_MACHINE: "Bẫy dịch máy sai nghĩa",
	GATE_EVIDENCE: "Bẫy gán nhãn vi phạm thiếu bằng chứng",
	GATE_OBJECTIVITY: "Nguyên tắc khách quan"
}

# ---------------------------------------------------------------- rubric tự luận

const RUBRIC_KEYS := ["meaning", "natural", "register", "no_machine"]
const RUBRIC_LABELS := {
	"meaning": "Đúng nghĩa gốc",
	"natural": "Tự nhiên",
	"register": "Đúng xưng hô / thể loại",
	"no_machine": "Không dịch máy thô"
}
const RUBRIC_WEIGHTS := {"meaning": 0.35, "natural": 0.30, "register": 0.20, "no_machine": 0.15}

const MACHINE_PATTERNS := [
	"được thực hiện bởi",
	"bởi vì nó là",
	"của của",
	"những cái mà",
	"rất là",
	"một cách rất",
	"thì là",
	"với việc là",
	"trong việc của"
]

# ---------------------------------------------------------------- thẩm định chéo

const REVIEW_TIER_MIN := 2
const REVIEW_MIN_REVIEWERS := 3
const REVIEW_AGREE_RATIO := 0.66
const REVIEW_PASS_SCORE := 78.0
const REVIEW_WINDOW_HOURS := 48

const CODE_PREFIX := "LA"

# ---------------------------------------------------------------- chứng chỉ theo từng ngôn ngữ

# Mỗi ngôn ngữ có một bài đánh giá riêng. Chỉ ngôn ngữ ACTIVE mới mở khóa
# bài thi / chứng chỉ dịch giả của chính ngôn ngữ đó.
const LANG_NOT_STARTED := "NOT_STARTED"
const LANG_PENDING_REVIEW := "PENDING_REVIEW"
const LANG_ACTIVE := "ACTIVE"
const DEFAULT_EXAM_LANGUAGE := "vi"
const EXAM_LANGUAGES := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]
const LANGUAGE_NAMES := {
	"en": ["Tiếng Anh", "English"],
	"vi": ["Tiếng Việt", "Vietnamese"],
	"ja": ["Tiếng Nhật", "Japanese"],
	"ko": ["Tiếng Hàn", "Korean"],
	"zh": ["Tiếng Trung", "Chinese"],
	"fr": ["Tiếng Pháp", "French"],
	"es": ["Tiếng Tây Ban Nha", "Spanish"],
	"de": ["Tiếng Đức", "German"],
	"pt": ["Tiếng Bồ Đào Nha", "Portuguese"],
	"ru": ["Tiếng Nga", "Russian"],
	"id": ["Tiếng Indonesia", "Indonesian"],
	"th": ["Tiếng Thái", "Thai"]
}


static func tier_label(tier: int) -> String:
	return str(TIER_LABELS.get(tier, TIER_LABELS[TIER_NONE]))


static func tier_short(tier: int) -> String:
	return str(TIER_SHORT.get(tier, TIER_SHORT[TIER_NONE]))


static func part_label(part: String) -> String:
	return str(PART_LABELS.get(part, part))


static func part_weight(part: String) -> float:
	return float(PART_WEIGHTS.get(part, 0.0))


static func part_count(part: String) -> int:
	return int(PART_COUNTS.get(part, 0))


static func language_status_key(raw: String) -> String:
	var key := str(raw).strip_edges().to_upper()
	if key == LANG_ACTIVE or key == LANG_PENDING_REVIEW:
		return key
	return LANG_NOT_STARTED


static func language_name(code: String, ui_code: String = "en") -> String:
	var key := str(code).strip_edges().to_lower()
	var pair: Array = LANGUAGE_NAMES.get(key, [key.to_upper(), key.to_upper()])
	return AppLanguage.label(ui_code, str(pair[0]), str(pair[1]))


static func language_status_label(status: String, ui_code: String = "en") -> String:
	match language_status_key(status):
		LANG_ACTIVE:
			return AppLanguage.label(ui_code, "Đã đạt", "Passed")
		LANG_PENDING_REVIEW:
			return AppLanguage.label(ui_code, "Đang chờ xét duyệt", "Pending review")
	return AppLanguage.label(ui_code, "Chưa thi", "Not taken")
