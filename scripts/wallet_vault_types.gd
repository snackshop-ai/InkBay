class_name WalletVaultTypes
extends RefCounted

# ---------------------------------------------------------------- tỷ giá & kinh tế

const RATE_INK_PER_PI := 100.0
const TRANSLATION_LOCK_DAYS := 90
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 90
const REPORT_DEPOSIT_INK := 20.0
const REPORT_WINDOW_DAYS := 30
const REPORT_MIN_READERS := 5
const APPEAL_DEPOSIT_INK := 100.0
const REPORTER_REFUND_INK := 20.0
const MODERATION_STAKE_INK := 5.0
const REPORTER_POOL_RATIO := 0.20
const MODERATOR_POOL_RATIO := 0.80

# ---------------------------------------------------------------- nhóm số dư

const BUCKET_TIP := "tip"
const BUCKET_TRANSLATION := "translation_90d"
const BUCKET_STORY := "story_deposit_90d"
const BUCKET_REPORT := "report_deposit_30d"
const BUCKET_APPEAL := "appeal_100"
const BUCKET_STAKE := "stake_ink"

const BUCKET_LABELS := {
	BUCKET_TIP: "Tip trực tiếp · dùng ngay",
	BUCKET_TRANSLATION: "Mở khóa bản dịch · khóa 90 ngày",
	BUCKET_STORY: "Ký quỹ tác phẩm · 90 ngày",
	BUCKET_REPORT: "Cọc tố cáo · 30 ngày",
	BUCKET_APPEAL: "Cọc khiếu nại · 100 INK",
	BUCKET_STAKE: "Stake INK · hoàn 100% gốc"
}

# ---------------------------------------------------------------- trạng thái

const TX_LOCKED := "TRANSLATION_LOCKED"
const TX_RELEASED := "TRANSLATION_RELEASED"
const TX_CLAWED := "TRANSLATION_CLAWED_BACK"

const REPORT_COLLECTING := "REPORT_COLLECTING"
const REPORT_OPEN := "REPORT_FUNNEL_OPEN"
const REPORT_EXPIRED := "REPORT_EXPIRED_REFUNDED"

const APPEAL_PENDING := "APPEAL_PENDING"
const APPEAL_WON := "APPEAL_WON"
const APPEAL_LOST := "APPEAL_LOST"

const STAKE_ACTIVE := "STAKE_ACTIVE"
const STAKE_REFUNDED := "STAKE_REFUNDED"

const STATUS_LABELS := {
	TX_LOCKED: "Đang khóa 90 ngày",
	TX_RELEASED: "Đã mở khóa",
	TX_CLAWED: "Hủy · vi phạm",
	REPORT_COLLECTING: "Đang gom tố cáo",
	REPORT_OPEN: "Đã mở phễu tố cáo",
	REPORT_EXPIRED: "Quá hạn · đã hoàn 20 INK",
	APPEAL_PENDING: "Chờ Cấp 2 & Cấp 3",
	APPEAL_WON: "Khiếu nại thắng · hoàn 100 INK",
	APPEAL_LOST: "Khiếu nại thất bại · tịch thu",
	STAKE_ACTIVE: "Đang stake",
	STAKE_REFUNDED: "Đã hoàn 100% gốc"
}

# ---------------------------------------------------------------- sổ cái

const FILTER_ALL := "all"
const FILTER_AVAILABLE := "available"
const FILTER_LOCKED90 := "locked90"
const FILTER_DEPOSITS := "deposits"
const FILTER_SPLIT := "split"
const FILTER_STAKE := "stake"

const FILTERS := [
	[FILTER_ALL, "Tất cả"],
	[FILTER_AVAILABLE, "Khả dụng & Tip"],
	[FILTER_LOCKED90, "Khóa 90 ngày"],
	[FILTER_DEPOSITS, "Cọc & khiếu nại"],
	[FILTER_SPLIT, "Chia 20% / 80%"],
	[FILTER_STAKE, "Stake INK"]
]

const TYPE_TIP := "tip_direct"
const TYPE_TRANSLATION_LOCK := "translation_revenue_locked"
const TYPE_TRANSLATION_RELEASE := "translation_revenue_released"
const TYPE_TRANSLATION_CLAWBACK := "translation_revenue_clawback"
const TYPE_READER_REFUND := "translation_reader_refund"
const TYPE_STORY_LOCK := "story_deposit_locked"
const TYPE_STORY_REFUND := "story_deposit_refunded"
const TYPE_REPORT_LOCK := "report_deposit_locked"
const TYPE_REPORT_REFUND := "report_deposit_refunded"
const TYPE_APPEAL_LOCK := "appeal_deposit_locked"
const TYPE_APPEAL_REFUND := "appeal_deposit_refunded"
const TYPE_APPEAL_FORFEIT := "appeal_deposit_forfeited"
const TYPE_REPORTER_SHARE := "settlement_reporter_share"
const TYPE_MODERATOR_SHARE := "settlement_moderator_share"
const TYPE_STAKE_LOCK := "stake_locked"
const TYPE_STAKE_REFUND := "stake_refunded"


static func status_label(status: String) -> String:
	return str(STATUS_LABELS.get(status, status))


static func bucket_label(bucket: String) -> String:
	return str(BUCKET_LABELS.get(bucket, bucket))
