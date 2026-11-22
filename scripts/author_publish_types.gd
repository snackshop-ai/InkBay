class_name AuthorPublishTypes
extends RefCounted

# ---------------------------------------------------------------- kinh tế

const INK_PER_PI := 100.0
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 90
const STORY_DEPOSIT_SECONDS := STORY_DEPOSIT_DAYS * 86400
const APPEAL_DEPOSIT_INK := 100.0
const REPORT_DEPOSIT_INK := 20.0
const MODERATION_STAKE_INK := 5.0
const REPORTER_POOL_RATIO := 0.20
const MODERATOR_POOL_RATIO := 0.80

# ---------------------------------------------------------------- ngưỡng

const CONSENSUS_MIN_PERMILLE := 900
const MIN_CHAPTER_CHARS := 80

# ---------------------------------------------------------------- trạng thái ký quỹ

const STATUS_SAFE := "SAFE_ESCROW"
const STATUS_NOTICE := "REPORT_NOTICE_L1"
const STATUS_APPEAL := "APPEAL_REVIEW"
const STATUS_REFUNDED := "REFUNDED"
const STATUS_FORFEITED := "FORFEITED"

const ACTIVE_STATUSES := [STATUS_SAFE, STATUS_NOTICE, STATUS_APPEAL]

const STATUS_LABELS := {
	STATUS_SAFE: "An toàn · đang ký quỹ",
	STATUS_NOTICE: "Có thông báo tố cáo ≥ 90%",
	STATUS_APPEAL: "Đang khiếu nại · cọc 100 INK",
	STATUS_REFUNDED: "Đã hoàn 1.000 INK",
	STATUS_FORFEITED: "Đã tịch thu cọc"
}

const STATUS_SHORT_LABELS := {
	STATUS_SAFE: "An toàn",
	STATUS_NOTICE: "Tố cáo ≥ 90%",
	STATUS_APPEAL: "Khiếu nại",
	STATUS_REFUNDED: "Đã hoàn",
	STATUS_FORFEITED: "Tịch thu"
}

# ---------------------------------------------------------------- nguồn gốc

const ORIGIN_FIRST := "first_written"
const ORIGIN_MULTI := "web2_web3"

const ORIGIN_LABELS := {
	ORIGIN_FIRST: "Tác phẩm mới viết lần đầu",
	ORIGIN_MULTI: "Đã đăng song song Web2 và Web3"
}

# ---------------------------------------------------------------- phán quyết

const VERDICT_VIOLATION := "violation"
const VERDICT_CLEAN := "clean"

const VERDICT_LABELS := {
	VERDICT_VIOLATION: "VI PHẠM",
	VERDICT_CLEAN: "KHÔNG VI PHẠM"
}

static func status_label(status: String) -> String:
	return str(STATUS_LABELS.get(status, status))


static func short_status_label(status: String) -> String:
	return str(STATUS_SHORT_LABELS.get(status, status))

static func origin_label(origin: String) -> String:
	return str(ORIGIN_LABELS.get(origin, ORIGIN_LABELS[ORIGIN_FIRST]))

static func verdict_label(verdict: String) -> String:
	return str(VERDICT_LABELS.get(verdict, verdict))

static func is_active(status: String) -> bool:
	return ACTIVE_STATUSES.has(status)
