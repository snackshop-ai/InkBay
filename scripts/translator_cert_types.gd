class_name TranslatorCertTypes
extends RefCounted

# Hằng số & từ vựng dùng chung cho module Chứng chỉ Dịch giả Ngôn ngữ.

const RATE_INK_PER_PI := 100.0

# ---------------------------------------------------------------- ba phần thi

const PART_CONTEXT := "context"
const PART_MACHINE := "machine"
const PART_PRACTICE := "practice"
const PART_ORDER := [PART_CONTEXT, PART_MACHINE, PART_PRACTICE]
const PART_WEIGHTS := {PART_CONTEXT: 35.0, PART_MACHINE: 25.0, PART_PRACTICE: 40.0}
const PART_COUNTS := {PART_CONTEXT: 4, PART_MACHINE: 2, PART_PRACTICE: 1}
const PART_LABELS := {
	PART_CONTEXT: "Sắc thái, xưng hô & thành ngữ",
	PART_MACHINE: "Sửa lỗi dịch máy & lỗi sơ sài",
	PART_PRACTICE: "Thực hành dịch đoạn văn"
}
const PART_SHORT := {PART_CONTEXT: "Phần 1", PART_MACHINE: "Phần 2", PART_PRACTICE: "Phần 3"}
const PART_HINTS := {
	PART_CONTEXT: "Chọn cách chuyển ngữ đúng ngôi xưng, sắc thái nhân vật và thể loại.",
	PART_MACHINE: "Chỉ ra câu còn thô cứng, thiếu ý hoặc sai nghĩa rồi chọn bản sửa đúng.",
	PART_PRACTICE: "Dịch trọn đoạn văn nguồn sang tiếng Việt, giữ đúng khẩu khí."
}

# ---------------------------------------------------------------- rubric 4 tiêu chí

const RUBRIC_FIDELITY := "fidelity"
const RUBRIC_NATURAL := "natural"
const RUBRIC_VOICE := "voice"
const RUBRIC_NO_MACHINE := "no_machine"
const RUBRIC_ORDER := [RUBRIC_FIDELITY, RUBRIC_NATURAL, RUBRIC_VOICE, RUBRIC_NO_MACHINE]
const RUBRIC_MAX := 25
const RUBRIC_LABELS := {
	RUBRIC_FIDELITY: "Độ sát nghĩa & đầy đủ ý",
	RUBRIC_NATURAL: "Tính tự nhiên & nhịp điệu ngôn ngữ đích",
	RUBRIC_VOICE: "Đúng xưng hô, ngôi kể & sắc thái thể loại",
	RUBRIC_NO_MACHINE: "Không dịch máy thô cứng"
}
const RUBRIC_HINTS := {
	RUBRIC_FIDELITY: "Bám sát nội dung gốc, không bịa thêm hay bỏ ý quan trọng.",
	RUBRIC_NATURAL: "Câu chữ trôi chảy như văn viết bản địa.",
	RUBRIC_VOICE: "Giữ đúng khẩu khí nhân vật và không khí truyện.",
	RUBRIC_NO_MACHINE: "Không để lại cấu trúc dịch máy ngang phè, sai ngữ pháp."
}
const CRITICAL_CRITERIA := [RUBRIC_FIDELITY, RUBRIC_NO_MACHINE]
const CRITICAL_LIMIT := 12

# ---------------------------------------------------------------- ngưỡng phán quyết

const PASS_SCORE := 80.0
const BORDERLINE_MIN := 75.0
const FAIL_BELOW := 75.0
const MIN_EXAM_SECONDS := 150
const MIN_PRACTICE_WORDS := 60
const MAX_WORDS_PER_SECOND := 6.0

const COOLDOWN_HOURS := 72
const COOLDOWN_SECONDS := COOLDOWN_HOURS * 3600

# ---------------------------------------------------------------- trạng thái chứng chỉ

const STATUS_NONE := "none"
const STATUS_ACTIVE := "active"
const STATUS_PROBATION := "probation"
const STATUS_REVOKED := "revoked_suspended"
const STATUS_LABELS := {
	STATUS_NONE: "Chưa thi",
	STATUS_ACTIVE: "ACTIVE",
	STATUS_PROBATION: "PROBATION",
	STATUS_REVOKED: "REVOKED · TẠM ĐÌNH CHỈ"
}
const STATUS_LONG := {
	STATUS_NONE: "Chưa có chứng chỉ cho cặp ngôn ngữ này.",
	STATUS_ACTIVE: "Đã đạt · được ứng tuyển bài test thử thách của tác giả.",
	STATUS_PROBATION: "Đang theo dõi chất lượng bản dịch thực tế.",
	STATUS_REVOKED: "Tạm đình chỉ quyền ứng tuyển mới cho đến khi thi lại đạt."
}
const STATUS_TONES := {
	STATUS_NONE: "neutral",
	STATUS_ACTIVE: "ok",
	STATUS_PROBATION: "warning",
	STATUS_REVOKED: "danger"
}

# ---------------------------------------------------------------- phán quyết

const DECISION_PASS := "pass"
const DECISION_FAIL := "fail"
const DECISION_CRITICAL := "critical"
const DECISION_BORDERLINE := "borderline"
const DECISION_PANEL_PASS := "panel_pass"
const DECISION_PANEL_FAIL := "panel_fail"
const DECISION_ANOMALY := "anomaly"
const DECISION_LABELS := {
	DECISION_PASS: "ĐẠT NGAY",
	DECISION_FAIL: "CHƯA ĐẠT",
	DECISION_CRITICAL: "CHƯA ĐẠT · ĐIỂM LIỆT",
	DECISION_BORDERLINE: "VÙNG BIÊN · CHUYỂN THẨM ĐỊNH CHÉO",
	DECISION_PANEL_PASS: "ĐẠT SAU THẨM ĐỊNH CHÉO",
	DECISION_PANEL_FAIL: "CHƯA ĐẠT SAU THẨM ĐỊNH CHÉO",
	DECISION_ANOMALY: "CHƯA ĐẠT · THỜI GIAN BẤT THƯỜNG"
}

const SOURCE_NAMES := {"en": "Tiếng Anh", "zh": "Tiếng Trung", "ja": "Tiếng Nhật", "ko": "Tiếng Hàn", "fr": "Tiếng Pháp"}


static func pair_code(source: String) -> String:
	return "%s-vi" % source


static func pair_source(pair: String) -> String:
	var parts := pair.split("-")
	return str(parts[0]) if not parts.is_empty() else ""


static func pair_short(pair: String) -> String:
	return "%s→VI" % pair_source(pair).to_upper()


static func pair_label(pair: String) -> String:
	return "%s → Việt" % str(SOURCE_NAMES.get(pair_source(pair), pair_source(pair).to_upper()))


static func status_label(status: String) -> String:
	return str(STATUS_LABELS.get(status, STATUS_LABELS[STATUS_NONE]))


static func status_long(status: String) -> String:
	return str(STATUS_LONG.get(status, STATUS_LONG[STATUS_NONE]))


static func status_tone(status: String) -> String:
	return str(STATUS_TONES.get(status, "neutral"))


static func decision_label(decision: String) -> String:
	return str(DECISION_LABELS.get(decision, decision))


static func part_weight(part: String) -> int:
	return int(PART_WEIGHTS.get(part, 0.0))
