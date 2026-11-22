class_name ModeratorCertTypes
extends RefCounted

# Hằng số & từ vựng của module Bài thi cấp Chứng chỉ Người kiểm duyệt.
# Bài thi miễn phí, không phát INK; chỉ mở quyền nhận ca kiểm duyệt thật.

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
const STATUS_LEVEL_1 := "level_1"
const STATUS_LEVEL_2 := "level_2"
const STATUS_LEVEL_3 := "level_3"
const STATUS_SUSPENDED := "suspended"

const STATUS_LABELS := {
	STATUS_NONE: "CHƯA THI",
	STATUS_LEVEL_1: "LEVEL_1 · CẤP 1",
	STATUS_LEVEL_2: "LEVEL_2 · CẤP 2",
	STATUS_LEVEL_3: "LEVEL_3 · CẤP 3",
	STATUS_SUSPENDED: "SUSPENDED"
}
const STATUS_LONG := {
	STATUS_NONE: "Chưa có chứng chỉ. Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) mới được dự thi.",
	STATUS_LEVEL_1: "Được nhận ca Cấp 1 ở đúng ngôn ngữ đã đạt; phiếu đạt ngưỡng ≥ 90% mới chốt vụ.",
	STATUS_LEVEL_2: "Được xét khiếu nại cọc 100 INK cùng Cấp 3; trọng số chia quỹ 80% cao hơn Cấp 1.",
	STATUS_LEVEL_3: "Trọng tài khiếu nại, trọng số chia quỹ 80% cao nhất; vẫn phải giữ ẩn danh và tránh xung đột lợi ích.",
	STATUS_SUSPENDED: "Tạm đình chỉ: vi phạm quy tắc kiểm duyệt hoặc đã nhận huy hiệu Tác giả/Dịch giả."
}
const STATUS_TONES := {
	STATUS_NONE: "neutral",
	STATUS_LEVEL_1: "ok",
	STATUS_LEVEL_2: "info",
	STATUS_LEVEL_3: "gold",
	STATUS_SUSPENDED: "danger"
}

# ---------------------------------------------------------------- ba nhóm năng lực

const GROUP_RULES := "rules"
const GROUP_FUNNEL := "funnel"
const GROUP_ETHICS := "ethics"
const GROUP_ORDER := [GROUP_RULES, GROUP_FUNNEL, GROUP_ETHICS]
const GROUP_WEIGHTS := {GROUP_RULES: 45.0, GROUP_FUNNEL: 30.0, GROUP_ETHICS: 25.0}
const GROUP_LABELS := {
	GROUP_RULES: "Quy chuẩn, xác thực chính chủ & lỗi bản dịch",
	GROUP_FUNNEL: "Phễu tố cáo, khiếu nại & xử lý kết quả",
	GROUP_ETHICS: "Đạo đức kiểm duyệt & chống xung đột lợi ích"
}
const GROUP_SHORT := {GROUP_RULES: "Nhóm 1", GROUP_FUNNEL: "Nhóm 2", GROUP_ETHICS: "Nhóm 3"}
const GROUP_HINTS := {
	GROUP_RULES: "Phân biệt vi phạm trên bản gốc với hồ sơ đã xác thực Web2–Web3; nhận diện dịch máy, dịch sơ sài và sai lệch nghĩa.",
	GROUP_FUNNEL: "Gom cọc 20 INK, phễu 48h, ngưỡng đồng thuận 90%, khiếu nại 100 INK và hậu quả khi chốt VI PHẠM.",
	GROUP_ETHICS: "Bảo mật ẩn danh, không bỏ phiếu cho vụ mình tố cáo, dừng ca khi nhận huy hiệu và giữ 100 INK = 1 Pi."
}

const RULES_GENERAL_COUNT := 3
const FUNNEL_COUNT := 3
const ETHICS_COUNT := 3
const MAX_LANGUAGES := 3

# ---------------------------------------------------------------- ngôn ngữ bản địa

const LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt", "short": "VI"},
	{"code": "en", "label": "Tiếng Anh", "short": "EN"},
	{"code": "zh", "label": "Tiếng Trung", "short": "ZH"},
	{"code": "ja", "label": "Tiếng Nhật", "short": "JA"}
]

# ---------------------------------------------------------------- ngưỡng & thời gian

const PASS_SCORE := 80.0
const MIN_EXAM_SECONDS := 90
const COOLDOWN_HOURS := 72
const COOLDOWN_SECONDS := COOLDOWN_HOURS * 3600
const EXAM_LIMIT_SECONDS := 2700

# ---------------------------------------------------------------- phán quyết

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_BLOCKED := "blocked"
const DECISION_ANOMALY := "anomaly"
const DECISION_LABELS := {
	DECISION_PASS: "ĐẠT · CẤP CHỨNG CHỈ CẤP 1",
	DECISION_FAIL: "CHƯA ĐẠT",
	DECISION_CRITICAL: "CHƯA ĐẠT · SAI CÂU BẮT BUỘC",
	DECISION_BLOCKED: "KHÔNG ĐỦ TƯ CÁCH DỰ THI",
	DECISION_ANOMALY: "CHƯA ĐẠT · THỜI GIAN BẤT THƯỜNG"
}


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


static func group_weight(group: String) -> int:
	return int(GROUP_WEIGHTS.get(group, 0.0))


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


static func is_known_language(code: String) -> bool:
	for entry in LANGUAGES:
		if str(entry.get("code", "")) == code:
			return true
	return false
