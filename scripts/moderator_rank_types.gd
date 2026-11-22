class_name ModeratorRankTypes
extends RefCounted

# Hằng số dùng chung cho hệ thống cấp bậc & uy tín kiểm duyệt viên.
# Mọi tính toán tiền tệ đi qua đơn vị cent của INK để không làm tròn thất thoát.

const TIER_APPRENTICE := 1
const TIER_VERIFIED := 2
const TIER_ARBITER := 3

const TIER_NAMES := {
	TIER_APPRENTICE: "Tập sự",
	TIER_VERIFIED: "Tin cậy",
	TIER_ARBITER: "Tinh hoa",
}

const TIER_CODES := {
	TIER_APPRENTICE: "C1",
	TIER_VERIFIED: "C2",
	TIER_ARBITER: "C3",
}

const TIER_WEIGHT_PERMILLE := {
	TIER_APPRENTICE: 1000,
	TIER_VERIFIED: 1250,
	TIER_ARBITER: 1500,
}

const STATUS_ACTIVE := "ACTIVE"
const STATUS_LOCKED_CONFLICT := "LOCKED_CONFLICT_OF_INTEREST"
const STATUS_AUTO_PAUSED := "AUTO_PAUSED_24H"
const STATUS_INELIGIBLE_ROLE := "INELIGIBLE_ROLE"

const ROLE_AUTHOR := "author"
const ROLE_TRANSLATOR := "translator"

const ROLLING_WINDOW := 15
const DEMOTION_MIN_CASES_AT_TIER := 10
const RECHALLENGE_DAYS := 7
const RULE_VIOLATION_QUIET_DAYS := 14
const DEMOTION_QUIET_DAYS := 30
const SHIFT_DEADLINE_HOURS := 24
const AUTO_PAUSE_HOURS := 24

const PROMOTION_CASES_TIER_1 := 15
const PROMOTION_ACCURACY_TIER_1 := 0.80
const PROMOTION_ROLLING_TIER_1 := 0.80
const PROMOTION_ON_TIME_TIER_1 := 0.90

const PROMOTION_CASES_TIER_2 := 35
const PROMOTION_CASES_AT_TIER_2 := 15
const PROMOTION_ACCURACY_TIER_2 := 0.88
const PROMOTION_ROLLING_TIER_2 := 0.86
const PROMOTION_ON_TIME_TIER_2 := 0.95

const DEMOTION_ROLLING_TIER_3 := 0.82
const DEMOTION_ACCURACY_TIER_3 := 0.84
const DEMOTION_ROLLING_TIER_2 := 0.75
const DEMOTION_ACCURACY_TIER_2 := 0.76

const STORY_DEPOSIT_INK := 1000.0
const REPORTER_DEPOSIT_INK := 20.0
const REPORTER_POOL_RATIO := 0.20
const MODERATOR_POOL_RATIO := 0.80
const MIN_MODERATION_STAKE_INK := 1.0
const DEFAULT_MODERATION_STAKE_INK := 5.0

const AUTHOR_DEPOSIT_INK := 1000.0
const TRANSLATOR_DEPOSIT_INK := 100.0


static func tier_name(tier: int) -> String:
	return str(TIER_NAMES.get(tier, TIER_NAMES[TIER_APPRENTICE]))


static func tier_label(tier: int) -> String:
	return "Cấp %d · %s" % [tier, tier_name(tier)]


static func tier_code(tier: int) -> String:
	return str(TIER_CODES.get(tier, TIER_CODES[TIER_APPRENTICE]))


static func weight_permille(tier: int) -> int:
	return int(TIER_WEIGHT_PERMILLE.get(tier, 1000))


static func weight_multiplier(tier: int) -> float:
	return float(weight_permille(tier)) / 1000.0


static func weight_x(tier: int) -> String:
	return "%.2fx" % weight_multiplier(tier)


static func status_label(status: String) -> String:
	match status:
		STATUS_LOCKED_CONFLICT:
			return "Đã khóa · Xung đột lợi ích"
		STATUS_AUTO_PAUSED:
			return "Tạm dừng 24h"
		STATUS_INELIGIBLE_ROLE:
			return "Không đủ điều kiện"
		_:
			return "Đang hoạt động"
