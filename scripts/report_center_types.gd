class_name ReportCenterTypes
extends RefCounted

# ---------------------------------------------------------------- cọc & mốc

const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 90
const REPORT_DEPOSIT_INK := 20.0
const APPEAL_DEPOSIT_INK := 100.0
const MODERATION_STAKE_INK := 5.0

# ---------------------------------------------------------------- gom tố cáo

const COLLECTION_WINDOW_DAYS := 30
const REPORT_THRESHOLD := 5
const FUNNEL_MIN_VOTES := 10
const FUNNEL_ROUND_HOURS := 48
const FUNNEL_MAX_EXTENSIONS := 1
const L1_CONSENSUS_PERMILLE := 900
const APPEAL_WINDOW_HOURS := 168
const REVIEW_WINDOW_HOURS := 48

# ---------------------------------------------------------------- quỹ

const REPORTER_POOL_RATIO := 0.20
const MODERATOR_POOL_RATIO := 0.80

# ---------------------------------------------------------------- cấp bậc

const TIER_WEIGHT_PERMILLE := {1: 1000, 2: 1250, 3: 1500}
const TIER_LABELS := {1: "Cấp 1 · Tập sự", 2: "Cấp 2 · Tin cậy", 3: "Cấp 3 · Tinh hoa"}
const TIER_SHORT := {1: "Cấp 1", 2: "Cấp 2", 3: "Cấp 3"}

const REASONS := ["Nội dung cấm", "Đạo nhái", "Vi phạm bản quyền"]

# Mã lý do ổn định cho luồng bản gốc. Nhãn hiển thị nằm ở StoryOriginEngine.
const REASON_CONTENT_POLICY := "CONTENT_POLICY_VIOLATION"
const REASON_COPYRIGHT := "COPYRIGHT_PLAGIARISM"
const REASON_FAKE_SOURCE := "FAKE_WEB2_IMPERSONATION"


static func reason_code(value: Variant) -> String:
	return StoryOriginEngine.normalize_reason(value)


static func reason_display(value: Variant) -> String:
	return StoryOriginEngine.reason_label(value)


static func reasons_for_story(story: Dictionary) -> Array:
	return StoryOriginEngine.reasons_for_story(story)


static func reason_labels_for_story(story: Dictionary) -> Array:
	var labels: Array = []
	for code in StoryOriginEngine.reasons_for_story(story):
		labels.append(StoryOriginEngine.reason_label(code))
	return labels

# ---------------------------------------------------------------- giai đoạn

const STAGE_COLLECT := "collect"
const STAGE_L1 := "l1"
const STAGE_APPEAL := "appeal"
const STAGE_REVIEW := "review"
const STAGE_DONE := "done"

const STAGE_LABELS := {
	STAGE_COLLECT: "Gom tố cáo 30 ngày",
	STAGE_L1: "Phễu Cấp 1 · 48h",
	STAGE_APPEAL: "Tác giả khiếu nại",
	STAGE_REVIEW: "Xét duyệt lại",
	STAGE_DONE: "Đã chốt"
}

# ---------------------------------------------------------------- trạng thái

const STATUS_COLLECTING := "Đang gom tố cáo"
const STATUS_EXPIRED := "Quá hạn 30 ngày · đã hoàn cọc"
const STATUS_L1_REVIEW := "Phễu Cấp 1 · 48h"
const STATUS_L1_EXTENDED := "Phễu gia hạn 48h · thiếu phiếu"
const STATUS_DISMISSED := "Đã gỡ · thiếu phiếu kiểm duyệt"
const STATUS_L1_APPROVED := "Cấp 1 chấp thuận · chờ tác giả"
const STATUS_APPEAL_REVIEW := "Đang xét lại khiếu nại"
const STATUS_VIOLATION := "Đã chốt · Vi phạm"
const STATUS_CLEAN := "Đã chốt · Không vi phạm"

const STATUS_FILTERS := ["Tất cả", STATUS_COLLECTING, STATUS_L1_REVIEW, STATUS_L1_EXTENDED, STATUS_APPEAL_REVIEW, STATUS_VIOLATION, STATUS_CLEAN, STATUS_DISMISSED]
const REASON_FILTERS := ["Tất cả", "Nội dung cấm", "Đạo nhái", "Vi phạm bản quyền", "Nguồn giả / mạo danh"]

const VERDICT_VIOLATION := "violation"
const VERDICT_CLEAN := "clean"

const APPEAL_NONE := "none"
const APPEAL_OPEN := "open"
const APPEAL_REVIEWING := "reviewing"
const APPEAL_ACCEPTED := "accepted"
const APPEAL_REJECTED := "rejected"
const APPEAL_NOT_FILED := "not_filed"

const ROUTE_TIER23 := "tier23"
const ROUTE_TIER1_HALF := "tier1_half"


static func weight_permille(tier: int) -> int:
	return int(TIER_WEIGHT_PERMILLE.get(tier, 1000))


static func weight_x(tier: int) -> String:
	return "%.2fx" % (float(weight_permille(tier)) / 1000.0)


static func tier_label(tier: int) -> String:
	return str(TIER_LABELS.get(tier, TIER_LABELS[1]))


static func tier_short(tier: int) -> String:
	return str(TIER_SHORT.get(tier, TIER_SHORT[1]))


static func stage_of(case_data: Dictionary) -> String:
	return str(case_data.get("stage", STAGE_COLLECT))


static func stage_label(stage: String) -> String:
	return str(STAGE_LABELS.get(stage, STAGE_LABELS[STAGE_COLLECT]))


static func is_resolved(case_data: Dictionary) -> bool:
	return stage_of(case_data) == STAGE_DONE


static func verdict_label(verdict: String) -> String:
	if verdict == VERDICT_VIOLATION:
		return "Đúng vi phạm"
	if verdict == VERDICT_CLEAN:
		return "Không vi phạm"
	return "Chưa có kết luận"


static func status_label_for_verdict(verdict: String) -> String:
	return STATUS_VIOLATION if verdict == VERDICT_VIOLATION else STATUS_CLEAN


static func route_label(route: String) -> String:
	if route == ROUTE_TIER23:
		return "Cấp 2 & Cấp 3 xét lại"
	if route == ROUTE_TIER1_HALF:
		return "50% kiểm duyệt Cấp 1 bốc ngẫu nhiên"
	return "Chưa mở xét lại"
