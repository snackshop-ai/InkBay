class_name ReportCenterTypes
extends RefCounted

# ---------------------------------------------------------------- cọc & mốc

const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 365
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
const NEUTRAL_REOPEN_DAYS := 30
const APPEAL_WINDOW_HOURS := 72
const REVIEW_WINDOW_HOURS := 48

# ---------------------------------------------------------------- cổng trung tâm & hội đồng mù

## Một Trung tâm tố cáo ngôn ngữ chỉ mở khi có ≥ 20 kiểm duyệt viên đạt chứng chỉ
# kiểm duyệt ĐƠN NGỮ đang ACTIVE cho đúng ngôn ngữ nội dung của đơn.
const REPORT_CENTER_MIN_MODERATORS := 20
## Thành phần hội đồng mù: floor(40% Cấp 1 + 30% Cấp 2 + 10% Cấp 3);
# nếu chưa có ai Cấp 2 và Cấp 3 thì floor(60% Cấp 1). Luôn floor, không đảm bảo tối thiểu.
const PANEL_TIER1_RATIO := 0.40
const PANEL_TIER2_RATIO := 0.30
const PANEL_TIER3_RATIO := 0.10
const PANEL_TIER1_ONLY_RATIO := 0.60
## Mỗi suất hội đồng có hạn 24h để bỏ phiếu ("Ca của tôi").
const PANEL_ASSIGNMENT_HOURS := 24
## Quá hạn: đơn được chuyển người khác, tối đa 3 lần chuyển cho một vụ.
const PANEL_MAX_REASSIGNMENTS := 3
## Người bỏ lỡ hạn bị treo "Ca của tôi" 7 ngày/lần vi phạm, cộng dồn tối đa 30 ngày.
const PANEL_LATE_SUSPEND_DAYS := 7
const PANEL_LATE_SUSPEND_CAP_DAYS := 30
## Kết luận sớm khi 100% hội đồng đã bỏ phiếu; phương án dự phòng cần
# ≥ 2/3 số suất hội đồng hiện có và ≥ 60% phiếu hợp lệ.
const PANEL_FALLBACK_PARTICIPATION_NUMERATOR := 2
const PANEL_FALLBACK_PARTICIPATION_DENOMINATOR := 3
const PANEL_FALLBACK_VALID_VOTE_PERCENT := 60
## Đơn treo chờ mở trung tâm: khi kích hoạt, người tố cáo còn thiếu cọc có 14 ngày nạp thêm.
const PENDING_TOPUP_DAYS := 14
## Vụ treo vì không đủ hội đồng: cọc 20 INK hoàn về, được tố cáo lại sau 30 ngày.
const QUORUM_FAIL_REOPEN_DAYS := 30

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
const STAGE_PENDING := "pending"
const STAGE_L1 := "l1"
const STAGE_APPEAL := "appeal"
const STAGE_REVIEW := "review"
const STAGE_TRANSLATOR_CHOICE := "translator_choice"
const STAGE_AUTHOR_REVIEW := "author_review"
const STAGE_DONE := "done"

const STAGE_LABELS := {
	STAGE_COLLECT: "Gom tố cáo 30 ngày",
	STAGE_PENDING: "Treo đơn · chờ mở Trung tâm tố cáo",
	STAGE_L1: "Hội đồng mù Cấp 1",
	STAGE_APPEAL: "Tác giả khiếu nại",
	STAGE_REVIEW: "Xét duyệt lại",
	STAGE_TRANSLATOR_CHOICE: "Dịch giả Chấp nhận / Khiếu nại · 72h",
	STAGE_AUTHOR_REVIEW: "Tác giả xử lý bản dịch",
	STAGE_DONE: "Đã chốt"
}

# ---------------------------------------------------------------- trạng thái

const STATUS_COLLECTING := "Đang gom tố cáo"
const STATUS_PENDING_CENTER := "Chờ mở Trung tâm tố cáo · chưa đủ 20 kiểm duyệt viên"
const STATUS_EXPIRED := "Quá hạn 30 ngày · đã hoàn cọc"
const STATUS_L1_REVIEW := "Hội đồng mù · 24h/phiếu"
const STATUS_L1_EXTENDED := "Phễu gia hạn 48h · thiếu phiếu"
const STATUS_DISMISSED := "Đã gỡ · thiếu phiếu kiểm duyệt"
const STATUS_QUORUM_SUSPENDED := "Treo vụ · không đủ hội đồng kết luận"
const STATUS_L1_APPROVED := "Cấp 1 chấp thuận · chờ tác giả"
const STATUS_APPEAL_REVIEW := "Đang xét lại khiếu nại"
const STATUS_VIOLATION := "Đã chốt · Vi phạm"
const STATUS_CLEAN := "Đã chốt · Không vi phạm"
const STATUS_INCONCLUSIVE := "Chưa đủ căn cứ · kết thúc trung lập"
const STATUS_TRANSLATOR_CHOICE := "Kiểm duyệt kết luận vi phạm · chờ dịch giả 72h"
const STATUS_TRANSLATION_APPEAL := "Hội đồng đang xét khiếu nại dịch giả"
const STATUS_TRANSLATION_ROUTED := "Vi phạm đã chốt · chờ tác giả xử lý"
const STATUS_TRANSLATION_REMINDED := "Tác giả đã nhắc nhở · giữ hợp đồng"
const STATUS_TRANSLATION_TERMINATED := "Tác giả đã chấm dứt hợp đồng"
const STATUS_TRANSLATION_CLEARED := "Khiếu nại thắng · không vi phạm"

const STATUS_FILTERS := ["Tất cả", STATUS_COLLECTING, STATUS_PENDING_CENTER, STATUS_L1_REVIEW, STATUS_L1_EXTENDED, STATUS_APPEAL_REVIEW, STATUS_VIOLATION, STATUS_CLEAN, STATUS_INCONCLUSIVE, STATUS_DISMISSED]
const REASON_FILTERS := ["Tất cả", "Nội dung cấm", "Đạo nhái", "Vi phạm bản quyền", "Nguồn giả / mạo danh", "Lý do khác"]

const VERDICT_VIOLATION := "violation"
const VERDICT_CLEAN := "clean"
const VERDICT_INCONCLUSIVE := "inconclusive"
const REVIEW_MODE_INDEPENDENT := "independent_l1"

# ---------------------------------------------------------------- đích vụ việc

## "story" = tố cáo bản gốc; "translation" = tố cáo chất lượng bản dịch.
# Bản dịch chỉ chạy NOVEL/COMIC (100% chữ hoặc tranh), không bao giờ có audio.
const TARGET_STORY := "story"
const TARGET_TRANSLATION := "translation"

## Dịch giả có 72 giờ để Chấp nhận tố cáo hoặc Khiếu nại (cọc 100 INK).
# Hết 72 giờ mà không phản hồi thì hệ thống tự xác nhận vi phạm và chuyển tác giả.
const TRANSLATION_APPEAL_HOURS := 72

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


static func is_confirmed_violation(case_data: Dictionary) -> bool:
	if case_data.is_empty():
		return false
	var status := str(case_data.get("status", ""))
	if status == STATUS_CLEAN or status == STATUS_TRANSLATION_CLEARED or status == STATUS_DISMISSED or status == STATUS_EXPIRED:
		return false
	if is_translation(case_data):
		return status == STATUS_TRANSLATOR_CHOICE or status == STATUS_TRANSLATION_APPEAL or status == STATUS_TRANSLATION_ROUTED or status == STATUS_TRANSLATION_REMINDED or status == STATUS_TRANSLATION_TERMINATED
	return status == STATUS_L1_APPROVED or status == STATUS_APPEAL_REVIEW or status == STATUS_VIOLATION


static func is_translation(case_data: Dictionary) -> bool:
	return str(case_data.get("target", TARGET_STORY)) == TARGET_TRANSLATION


static func verdict_label(verdict: String) -> String:
	if verdict == VERDICT_VIOLATION:
		return "Đúng vi phạm"
	if verdict == VERDICT_CLEAN:
		return "Không vi phạm"
	if verdict == VERDICT_INCONCLUSIVE:
		return "Chưa đủ căn cứ · kết thúc trung lập"
	return "Chưa có kết luận"


static func status_label_for_verdict(verdict: String) -> String:
	if verdict == VERDICT_VIOLATION:
		return STATUS_VIOLATION
	if verdict == VERDICT_CLEAN:
		return STATUS_CLEAN
	return STATUS_INCONCLUSIVE


static func route_label(route: String) -> String:
	if route == ROUTE_TIER23:
		return "Cấp 2 & Cấp 3 xét lại"
	if route == ROUTE_TIER1_HALF:
		return "Cấp 1 dự phòng (giao toàn bộ khi còn <= 4 người)"
	return "Chưa mở xét lại"
