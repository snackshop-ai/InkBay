class_name InkLedgerTypes
extends RefCounted

# Danh mục lọc và trạng thái của "Lịch sử biến động INK" (màn Ví).
# Mọi nhóm chỉ phân loại bản ghi có thật trên sổ cái; không nhóm nào sinh INK.

const FILTER_ALL := "all"
const FILTER_UNLOCK_INVITE := "unlock_invite"
const FILTER_TIP_TRANSFER := "tip_transfer"
const FILTER_ESCROW_REVIEW := "escrow_review"
const FILTER_STAKE_LOCK := "stake_lock"

const FILTERS := [
	[FILTER_ALL, "Tất cả"],
	[FILTER_UNLOCK_INVITE, "Mở khóa & Mã mời 1%"],
	[FILTER_TIP_TRANSFER, "Tip & Nạp rút"],
	[FILTER_ESCROW_REVIEW, "Cọc, Đánh giá & Tố cáo"],
	[FILTER_STAKE_LOCK, "Stake & 90 ngày"]
]

const SOURCE_LABELS := {
	FILTER_ALL: "Tất cả nguồn INK",
	FILTER_UNLOCK_INVITE: "Mở khóa & Mã mời 1%",
	FILTER_TIP_TRANSFER: "Tip & Nạp rút",
	FILTER_ESCROW_REVIEW: "Cọc, Đánh giá & Tố cáo",
	FILTER_STAKE_LOCK: "Stake & 90 ngày"
}

const STATUS_ALL := "all"
const STATUS_AVAILABLE := "available"
const STATUS_LOCKED90 := "locked90"
const STATUS_PENDING := "pending"
const STATUS_REFUNDED_VIOLATION := "refunded_violation"
const STATUS_CLAWED := "clawed"
const STATUS_COMPLETED := "completed"
const STATUS_STAKE := "stake"

const STATUS_FILTERS := [
	[STATUS_ALL, "Tất cả trạng thái"],
	[STATUS_AVAILABLE, "Khả dụng"],
	[STATUS_LOCKED90, "Đang khóa 90 ngày"],
	[STATUS_PENDING, "Chờ đối soát bổ sung"],
	[STATUS_REFUNDED_VIOLATION, "Đã hoàn trả do vi phạm"],
	[STATUS_CLAWED, "Đã thu hồi"],
	[STATUS_COMPLETED, "Hoàn tất"],
	[STATUS_STAKE, "Đang stake"]
]

const STATUS_LABELS := {
	STATUS_ALL: "Tất cả trạng thái",
	STATUS_AVAILABLE: "Khả dụng",
	STATUS_LOCKED90: "Đang khóa 90 ngày",
	STATUS_PENDING: "Chờ đối soát bổ sung",
	STATUS_REFUNDED_VIOLATION: "Đã hoàn trả do vi phạm",
	STATUS_CLAWED: "Đã thu hồi",
	STATUS_COMPLETED: "Hoàn tất",
	STATUS_STAKE: "Đang stake"
}

const PI_TYPES := ["pi_deposit", "pi_withdrawal", "ink_withdrawal", "swap_in", "swap_out"]

const UNLOCK_TYPES := [
	"chapter_unlock_leaf", "unlock_earning", "invite_commission", "invite_commission_clawback",
	"invite_commission_locked", "unlock_refund", "reader_unlock_refund", "author_revenue_locked", "author_revenue_released"
]

const TIP_TYPES := ["tip_direct", "tip_author", "tip_translator", "credit"]

const ESCROW_TYPES := [
	"story_escrow", "story_escrow_refund", "story_deposit_locked", "story_deposit_refunded",
	"story_escrow_forfeit",
	"translator_pool", "translator_fee",
	"review_stake", "review_pool",
	"report_deposit_locked", "report_deposit_refunded", "report_deposit",
	"report_deposit_refund", "report_deposit_forfeit",
	"moderation_stake", "moderation_stake_refund", "moderation_stake_forfeit",
	"appeal_deposit_locked", "appeal_deposit_refunded", "appeal_deposit",
	"appeal_deposit_refund", "appeal_deposit_forfeit", "appeal_deposit_forfeited",
	"settlement_reporter_share", "settlement_moderator_share",
	"recovery_debt", "violator_recovery"
]

const STAKE_LOCK_TYPES := [
	"stake_locked", "stake_refunded", "story_stake", "story_unstake_refund",
	"AUTO_UNSTAKE_REFUND", "translation_revenue_locked", "translation_revenue_released",
	"translation_revenue_clawback", "translation_reader_refund"
]

const LOCK_TYPES := [
	"story_deposit_locked", "story_escrow", "stake_locked", "story_stake",
	"report_deposit_locked", "report_deposit", "moderation_stake",
	"appeal_deposit_locked", "appeal_deposit", "review_stake", "translation_revenue_locked"
]

const REFUND_TYPES := [
	"story_deposit_refunded", "story_escrow_refund", "stake_refunded", "story_unstake_refund",
	"AUTO_UNSTAKE_REFUND", "report_deposit_refunded", "report_deposit_refund",
	"moderation_stake_refund", "appeal_deposit_refunded", "appeal_deposit_refund",
	"translation_revenue_released", "author_revenue_released"
]

const FORFEIT_TYPES := [
	"report_deposit_forfeit", "moderation_stake_forfeit", "appeal_deposit_forfeit",
	"appeal_deposit_forfeited", "story_escrow_forfeit"
]

const CLAW_TYPES := [
	"report_deposit_forfeit", "moderation_stake_forfeit", "appeal_deposit_forfeit",
	"appeal_deposit_forfeited", "story_escrow_forfeit",
	"translation_revenue_clawback", "invite_commission_clawback", "violator_recovery"
]

const REFUND_VIOLATION_TYPES := [
	"translation_reader_refund", "unlock_refund", "reader_unlock_refund"
]

const PENDING_TYPES := [
	"translator_pool", "translator_fee", "review_stake", "moderation_stake",
	"appeal_deposit", "appeal_deposit_locked", "report_deposit", "report_deposit_locked",
	"recovery_debt"
]

const ACTIVE_STAKE_TYPES := ["stake_locked", "story_stake"]
const NINETY_DAY_LOCK_TYPES := [
	"story_deposit_locked", "story_escrow", "translation_revenue_locked", "author_revenue_locked", "invite_commission_locked"
]

# Doanh thu được ghi THẲNG vào ngăn khóa 90 ngày (không rời Số dư khả dụng).
const CREDIT_LOCK_TYPES := ["translation_revenue_locked", "author_revenue_locked", "invite_commission_locked"]

# Nhãn loại giao dịch cụ thể, tách khỏi nhóm nguồn (5 bộ lọc).
const TYPE_LABELS := {
	"pi_deposit": "Nạp Pi",
	"pi_withdrawal": "Rút Pi",
	"ink_withdrawal": "Rút INK",
	"swap_in": "Quy đổi Pi → INK",
	"swap_out": "Quy đổi INK → Pi",
	"tip_direct": "Tip trực tiếp",
	"tip_author": "Tip cho tác giả",
	"tip_translator": "Tip cho dịch giả",
	"credit": "Ghi có INK",
	"chapter_unlock_leaf": "Mở khóa chương (độc giả trả)",
	"unlock_earning": "Doanh thu mở khóa chương",
	"author_revenue_locked": "Doanh thu tác giả khóa 90 ngày",
	"author_revenue_released": "Doanh thu tác giả mở khóa",
	"invite_commission": "Hoa hồng mã mời 1%",
	"invite_commission_locked": "Hoa hồng mã mời khóa 90 ngày",
	"invite_commission_clawback": "Thu hồi hoa hồng 1%",
	"unlock_refund": "Hoàn phí mở khóa",
	"reader_unlock_refund": "Hoàn phí mở khóa cho độc giả",
	"translation_revenue_locked": "Doanh thu dịch khóa 90 ngày",
	"translation_revenue_released": "Doanh thu dịch mở khóa",
	"translation_revenue_clawback": "Thu hồi doanh thu dịch",
	"translation_reader_refund": "Hoàn phí mở khóa cho độc giả",
	"story_escrow": "Ký quỹ tác phẩm 1.000 INK",
	"story_deposit_locked": "Ký quỹ tác phẩm 1.000 INK",
	"story_escrow_refund": "Hoàn ký quỹ tác phẩm",
	"story_deposit_refunded": "Hoàn ký quỹ tác phẩm",
	"story_escrow_forfeit": "Tịch thu ký quỹ tác phẩm",
	"translator_pool": "Cọc ứng tuyển dịch",
	"translator_fee": "Cọc ứng tuyển dịch",
	"review_stake": "Cọc đánh giá 1 INK",
	"review_pool": "Quỹ đánh giá chia thưởng",
	"report_deposit": "Cọc tố cáo 20 INK",
	"report_deposit_locked": "Cọc tố cáo 20 INK",
	"report_deposit_refund": "Hoàn cọc tố cáo",
	"report_deposit_refunded": "Hoàn cọc tố cáo",
	"report_deposit_forfeit": "Tịch thu cọc tố cáo",
	"moderation_stake": "Cọc kiểm duyệt 48 giờ",
	"moderation_stake_refund": "Hoàn cọc kiểm duyệt",
	"moderation_stake_forfeit": "Tịch thu cọc kiểm duyệt",
	"appeal_deposit": "Cọc khiếu nại 100 INK",
	"appeal_deposit_locked": "Cọc khiếu nại 100 INK",
	"appeal_deposit_refund": "Hoàn cọc khiếu nại",
	"appeal_deposit_refunded": "Hoàn cọc khiếu nại",
	"appeal_deposit_forfeit": "Tịch thu cọc khiếu nại",
	"appeal_deposit_forfeited": "Tịch thu cọc khiếu nại",
	"settlement_reporter_share": "Chia thưởng 20% cho người tố cáo",
	"settlement_moderator_share": "Chia thưởng 80% cho kiểm duyệt",
	"recovery_debt": "Ghi nợ đối soát",
	"violator_recovery": "Thu hồi vi phạm 4 nguồn",
	"stake_locked": "Stake INK",
	"story_stake": "Stake INK",
	"stake_refunded": "Hoàn stake 100%",
	"story_unstake_refund": "Hoàn stake 100%",
	"AUTO_UNSTAKE_REFUND": "Hoàn stake 100% tự động"
}


static func source_for_type(type: String) -> String:
	if TIP_TYPES.has(type) or PI_TYPES.has(type):
		return FILTER_TIP_TRANSFER
	if UNLOCK_TYPES.has(type):
		return FILTER_UNLOCK_INVITE
	if ESCROW_TYPES.has(type):
		return FILTER_ESCROW_REVIEW
	if STAKE_LOCK_TYPES.has(type):
		return FILTER_STAKE_LOCK
	return FILTER_TIP_TRANSFER


static func source_label(key: String) -> String:
	return str(SOURCE_LABELS.get(key, SOURCE_LABELS[FILTER_ALL]))


static func status_label(key: String) -> String:
	return str(STATUS_LABELS.get(key, STATUS_LABELS[STATUS_COMPLETED]))


static func type_label(type: String) -> String:
	return str(TYPE_LABELS.get(type, "Biến động INK"))


static func is_forfeit(type: String) -> bool:
	return CLAW_TYPES.has(type)
