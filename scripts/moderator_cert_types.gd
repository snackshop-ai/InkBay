class_name ModeratorCertTypes
extends RefCounted

# Hằng số & từ vựng của module Bài thi cấp Chứng chỉ Người kiểm duyệt.
# Đề 12 mục / 100 điểm: Nhóm A 5×7đ quy chế tố cáo & phiên xử, Nhóm B 5×7đ
# kinh tế INK (cọc, chia 20/80, thu hồi), Nhóm C 2×15đ thẩm định NOVEL/COMIC
# bằng Structured Rubric. Bài thi miễn phí, không phát INK; chỉ mở quyền nhận
# ca kiểm duyệt thật đúng ngôn ngữ đã đạt.

const RATE_INK_PER_PI := 100.0

# ---------------------------------------------------------------- cấp bậc

const TIER_NONE := 0
const TIER_1 := 1
const TIER_2 := 2
const TIER_3 := 3
const TIER_MAX := 3

const TIER_LABELS := {
	TIER_NONE: "Chưa có chứng chỉ",
	TIER_1: "Cấp 1 · Kiểm duyệt viên",
	TIER_2: "Cấp 2 · Kiểm duyệt viên xét lại",
	TIER_3: "Cấp 3 · Trọng tài khiếu nại"
}
const TIER_SHORT := {TIER_NONE: "—", TIER_1: "C1", TIER_2: "C2", TIER_3: "C3"}

# ---------------------------------------------------------------- trạng thái

const STATUS_NONE := "none"
const STATUS_ACTIVE := "ACTIVE"
const STATUS_PENDING_REVIEW := "PENDING_REVIEW"
const STATUS_LEVEL_1 := "level_1"
const STATUS_LEVEL_2 := "level_2"
const STATUS_LEVEL_3 := "level_3"
const STATUS_SUSPENDED := "suspended"

const STATUS_LABELS := {
	STATUS_NONE: "CHƯA THI",
	STATUS_ACTIVE: "ACTIVE",
	STATUS_PENDING_REVIEW: "PENDING_REVIEW",
	STATUS_LEVEL_1: "LEVEL_1 · CẤP 1",
	STATUS_LEVEL_2: "LEVEL_2 · CẤP 2",
	STATUS_LEVEL_3: "LEVEL_3 · CẤP 3",
	STATUS_SUSPENDED: "SUSPENDED"
}
const STATUS_LONG := {
	STATUS_NONE: "Chưa có chứng chỉ. Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) mới được dự thi.",
	STATUS_ACTIVE: "Đã đạt Khảo sát năng lực kiểm duyệt ở đúng ngôn ngữ; được nhận ca thật của ngôn ngữ đó.",
	STATUS_PENDING_REVIEW: "Đã đạt điểm nhưng đang chờ hậu kiểm; chưa nhận ca cho đến khi được duyệt.",
	STATUS_LEVEL_1: "Được nhận ca Cấp 1 ở đúng ngôn ngữ đã đạt; phiếu đạt ngưỡng ≥ 90% mới chốt vụ.",
	STATUS_LEVEL_2: "Được xét khiếu nại cọc 100 INK cùng Cấp 3; trọng số chia quỹ 80% cao hơn Cấp 1.",
	STATUS_LEVEL_3: "Trọng tài khiếu nại, trọng số chia quỹ 80% cao nhất; vẫn phải giữ ẩn danh và tránh xung đột lợi ích.",
	STATUS_SUSPENDED: "Tạm đình chỉ: vi phạm quy tắc kiểm duyệt hoặc đã nhận huy hiệu Tác giả/Dịch giả."
}
const STATUS_TONES := {
	STATUS_NONE: "neutral",
	STATUS_ACTIVE: "ok",
	STATUS_PENDING_REVIEW: "warning",
	STATUS_LEVEL_1: "ok",
	STATUS_LEVEL_2: "info",
	STATUS_LEVEL_3: "gold",
	STATUS_SUSPENDED: "danger"
}

# ---------------------------------------------------------------- ba nhóm năng lực

const GROUP_A := "rules"
const GROUP_B := "economy"
const GROUP_C := "case"
const GROUP_ORDER := [GROUP_A, GROUP_B, GROUP_C]
const GROUP_WEIGHTS := {GROUP_A: 35.0, GROUP_B: 35.0, GROUP_C: 30.0}
const GROUP_ITEM_COUNTS := {GROUP_A: 5, GROUP_B: 5, GROUP_C: 2}
const GROUP_ITEM_POINTS := {GROUP_A: 7.0, GROUP_B: 7.0, GROUP_C: 15.0}
const GROUP_LABELS := {
	GROUP_A: "Nhóm A · Quy chế tố cáo, phiên bỏ phiếu & khiếu nại",
	GROUP_B: "Nhóm B · Cọc, chia thưởng 20/80 & sổ cái INK",
	GROUP_C: "Nhóm C · Thẩm định hồ sơ NOVEL/COMIC bằng Structured Rubric"
}
const GROUP_SHORT := {GROUP_A: "NHÓM A", GROUP_B: "NHÓM B", GROUP_C: "NHÓM C"}
const GROUP_HINTS := {
	GROUP_A: "Ngưỡng 5 độc giả trong 30 ngày, phiên 48 giờ (tối đa 1 lần gia hạn, tối thiểu 10 phiếu), chống xung đột vai trò, ẩn danh và bước dịch giả 72 giờ để Chấp nhận/Khiếu nại.",
	GROUP_B: "Cọc tố cáo 20 INK, cọc khiếu nại 100 INK, chia 20% / 80% theo trọng số cấp bậc, cọc tác phẩm 1.000 INK khóa 90 ngày, thu hồi từ 4 nguồn thực có, 100 INK = 1 Pi.",
	GROUP_C: "Mỗi hồ sơ chấm bằng 3 tiêu chí: độ xác thực bằng chứng, mức độ vi phạm & tính độc lập, phán quyết xử lý. Code đối chiếu đúng rubric chuẩn, không chấm cảm tính."
}

const EXAM_QUESTION_COUNT := 12
const RUBRIC_CRITERIA := 3
const RUBRIC_CRITERION_POINTS := 5.0
const RUBRIC_KEYS := ["evidence", "independence", "verdict"]
const RUBRIC_LABELS := [
	"Tiêu chí 1 · Độ xác thực bằng chứng",
	"Tiêu chí 2 · Mức độ vi phạm & tính độc lập",
	"Tiêu chí 3 · Phán quyết xử lý"
]
const CASE_KIND_NOVEL := "NOVEL"
const CASE_KIND_COMIC := "COMIC"

# ---------------------------------------------------------------- ngôn ngữ bản địa

const LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt", "short": "VI"},
	{"code": "en", "label": "Tiếng Anh", "short": "EN"},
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

# ---------------------------------------------------------------- ngưỡng & thời gian

const PASS_SCORE := 80.0
const MIN_EXAM_SECONDS := 90
const COOLDOWN_HOURS := 72
const COOLDOWN_SECONDS := COOLDOWN_HOURS * 3600
const EXAM_LIMIT_SECONDS := 2700

# Bật hậu kiểm: bài đạt chuyển PENDING_REVIEW thay vì ACTIVE ngay.
# Tắt: đạt là ACTIVE ngay theo đúng yêu cầu vận hành hiện tại.
const POST_REVIEW_ENABLED := false

# ---------------------------------------------------------------- quy chế tố cáo
const REPORT_READER_THRESHOLD := 5
const REPORT_WINDOW_DAYS := 30
const REPORT_DEPOSIT_INK := 20.0
const APPEAL_DEPOSIT_INK := 100.0
const APPEAL_WINDOW_HOURS := 168
const VOTE_WINDOW_HOURS := 48
const VOTE_EXTENSION_MAX := 1
const VOTE_MIN := 10
const VOTE_THRESHOLD_PERCENT := 90

# ---------------------------------------------------------------- kinh tế INK khép kín
const WORK_ESCROW_INK := 1000.0
const WORK_ESCROW_DAYS := 90
const SPLIT_REPORTER := 0.2
const SPLIT_MODERATOR := 0.8
const TIER_WEIGHT_PERMILLE := {TIER_1: 1000, TIER_2: 1250, TIER_3: 1500}

# ---------------------------------------------------------------- phán quyết

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_BLOCKED := "blocked"
const DECISION_ANOMALY := "anomaly"
const DECISION_LABELS := {
	DECISION_PASS: "ĐẠT · CẤP CHỨNG CHỈ MODERATOR",
	DECISION_FAIL: "CHƯA ĐẠT",
	DECISION_CRITICAL: "CHƯA ĐẠT · SAI CÂU ĐIỂM LIỆT",
	DECISION_BLOCKED: "KHÔNG ĐỦ TƯ CÁCH DỰ THI",
	DECISION_ANOMALY: "CHƯA ĐẠT · THỜI GIAN BẤT THƯỜNG"
}
const MAX_LANGUAGES := 1


static func status_for_tier(tier: int) -> String:
	match tier:
		1:
			return STATUS_LEVEL_1
		2:
			return STATUS_LEVEL_2
		3:
			return STATUS_LEVEL_3
		_:
			return STATUS_NONE


static func tier_for_status(status: String) -> int:
	match status:
		STATUS_ACTIVE:
			return TIER_1
		STATUS_LEVEL_1:
			return TIER_1
		STATUS_LEVEL_2:
			return TIER_2
		STATUS_LEVEL_3:
			return TIER_3
		_:
			return TIER_NONE


static func status_label(status: String) -> String:
	return str(STATUS_LABELS.get(status, STATUS_LABELS[STATUS_NONE]))


static func status_long(status: String) -> String:
	return str(STATUS_LONG.get(status, STATUS_LONG[STATUS_NONE]))


static func status_tone(status: String) -> String:
	return str(STATUS_TONES.get(status, "neutral"))


static func tier_label(tier: int) -> String:
	return str(TIER_LABELS.get(tier, TIER_LABELS[TIER_NONE]))


static func tier_short(tier: int) -> String:
	return str(TIER_SHORT.get(tier, "—"))


static func tier_weight_permille(tier: int) -> int:
	return int(TIER_WEIGHT_PERMILLE.get(tier, TIER_WEIGHT_PERMILLE[TIER_1]))


static func group_weight(group: String) -> int:
	return int(GROUP_WEIGHTS.get(group, 0.0))


static func group_points(group: String) -> float:
	return float(GROUP_ITEM_POINTS.get(group, 0.0))


static func group_count(group: String) -> int:
	return int(GROUP_ITEM_COUNTS.get(group, 0))


static func group_label(group: String) -> String:
	return str(GROUP_LABELS.get(group, ""))


static func group_hint(group: String) -> String:
	return str(GROUP_HINTS.get(group, ""))


static func group_short(group: String) -> String:
	return str(GROUP_SHORT.get(group, group.to_upper()))


static func rubric_label(index: int) -> String:
	if index < 0 or index >= RUBRIC_LABELS.size():
		return "Tiêu chí %d" % (index + 1)
	return str(RUBRIC_LABELS[index])


static func decision_label(decision: String) -> String:
	return str(DECISION_LABELS.get(decision, decision))


static func language_label(code: String) -> String:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return str(entry.get("label", code))
	return code.to_upper()


static func language_short(code: String) -> String:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return str(entry.get("short", code.to_upper()))
	return code.to_upper()


static func normalize_language(code: String) -> String:
	var value := code.strip_edges().to_lower().replace("_", "-")
	if value.is_empty():
		return ''
	var base := value.split("-")[0]
	if not is_known_language(base):
		return ''
	return base


static func status_after_pass() -> String:
	return STATUS_PENDING_REVIEW if POST_REVIEW_ENABLED else STATUS_ACTIVE


static func is_known_language(code: String) -> bool:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return true
	return false
