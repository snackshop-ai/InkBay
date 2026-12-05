class_name ComicTypes
extends RefCounted

## Hằng số dùng chung cho phân hệ truyện tranh.
## Kinh tế khép kín 100 INK = 1 Pi: mọi thao tác chỉ chuyển INK giữa các trạng thái,
## không có nhánh nào tạo thêm INK thưởng.

const MEDIA_NOVEL := "NOVEL"
const MEDIA_COMIC := "COMIC"

const INK_PER_PI := 100.0
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 365
const STORY_DEPOSIT_SECONDS := STORY_DEPOSIT_DAYS * 86400
const APPLICANT_STAKE_INK := 200.0
const WAITLIST_DAYS := 30
const WAITLIST_SECONDS := WAITLIST_DAYS * 86400
const TEST_IMAGE_COUNT := 10
const UNLOCK_REVENUE_LOCK_DAYS := 90
const REPORT_DEPOSIT_INK := 20.0
const APPEAL_DEPOSIT_INK := 100.0
const VIOLATION_POOL_INK := 1100.0
const REPORTER_RATIO := 0.20
const MODERATOR_RATIO := 0.80

const SPEC_MIN_WIDTH := 800
const SPEC_TARGET_WIDTH := 1080
const SPEC_MIN_HEIGHT := 1000
const SPEC_MAX_KB := 4096.0
const SPEC_RATIO_MIN := 0.40
const SPEC_RATIO_MAX := 1.60
const SPEC_FORMATS := ["JPG", "PNG", "WEBP"]

const SPEC := {
	"min_width": SPEC_MIN_WIDTH,
	"target_width": SPEC_TARGET_WIDTH,
	"min_height": SPEC_MIN_HEIGHT,
	"max_kb": SPEC_MAX_KB,
	"ratio_min": SPEC_RATIO_MIN,
	"ratio_max": SPEC_RATIO_MAX,
	"formats": SPEC_FORMATS
}

const STATUS_APPLIED := "Đang đánh giá"
const STATUS_ACCEPTED := "Được nhận · Đã dùng 200 INK"
const STATUS_WAITLISTED := "Trong hàng chờ"
const STATUS_EXPIRED := "Hết 30 ngày · Đã hoàn 200 INK"
const STATUS_EXPIRED_UNSTAKED := "Hết 30 ngày · Đã xóa khỏi hàng chờ"
const STATUS_TERMINATED := "Đã chấm dứt · vi phạm chất lượng bản dịch"
const SELF_TRANSLATION_MESSAGE := "Không thể đăng ký làm dịch giả cho chính bộ truyện tranh của mình."

const ECONOMY_NOTE := "100 INK = 1 Pi · không phát sinh INK thưởng ở bất kỳ bước truyện tranh nào."


static func spec_line(index: int) -> String:
	match index:
		0:
			return "Rộng tối thiểu %dpx · khuyến nghị %dpx" % [SPEC_MIN_WIDTH, SPEC_TARGET_WIDTH]
		1:
			return "Cao tối thiểu %dpx · tỷ lệ rộng/cao %.2f–%.2f" % [SPEC_MIN_HEIGHT, SPEC_RATIO_MIN, SPEC_RATIO_MAX]
		2:
			return "Định dạng %s · tối đa %s KB mỗi ảnh" % [" / ".join(PackedStringArray(SPEC_FORMATS)), UiKit.token(SPEC_MAX_KB)]
	return ""


static func spec_lines() -> Array:
	return [spec_line(0), spec_line(1), spec_line(2)]


static func ink_to_pi(ink: float) -> float:
	return ink / INK_PER_PI


static func pi_label(ink: float) -> String:
	return "%s Pi" % UiKit.token(ink_to_pi(ink))
