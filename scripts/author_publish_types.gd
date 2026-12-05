class_name AuthorPublishTypes
extends RefCounted

# ---------------------------------------------------------------- kinh tế

const INK_PER_PI := 100.0
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 365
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

const ORIGINAL_CREATION := "ORIGINAL_CREATION"
const WEB2_SOURCE := "WEB2_SOURCE"

# Giữ tên cũ để các màn hình đang dùng không vỡ; giá trị đã chuẩn hoá.
const ORIGIN_FIRST := ORIGINAL_CREATION
const ORIGIN_MULTI := WEB2_SOURCE

const ORIGIN_LABELS := {
	ORIGINAL_CREATION: "Tự sáng tác",
	WEB2_SOURCE: "Nguồn Web2"
}

const ORIGIN_DESCRIPTIONS := {
	ORIGINAL_CREATION: "Tác phẩm do bạn sáng tác mới, chưa lấy từ nguồn Web2 khác.",
	WEB2_SOURCE: "Khai báo đầy đủ nền tảng, liên kết, tác giả gốc và tình trạng quyền đăng."
}

const LEGACY_ORIGIN_MAP := {
	"first_written": ORIGINAL_CREATION,
	"web2_web3": WEB2_SOURCE,
	"original": ORIGINAL_CREATION,
	"web2": WEB2_SOURCE
}

const WEB2_RIGHTS_STATUSES := [
	"Tác giả tự đăng lại từ kênh Web2 của mình",
	"Đăng theo nguồn Web2 đã khai báo",
	"Đã được chủ sở hữu cho phép đăng lại"
]

const WEB2_REQUIRED_FIELDS := ["platform", "url", "original_author", "rights_status"]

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

static func normalize_origin(origin: Variant) -> String:
	var raw := str(origin).strip_edges()
	if raw == WEB2_SOURCE:
		return WEB2_SOURCE
	if raw == ORIGINAL_CREATION:
		return ORIGINAL_CREATION
	var lowered := raw.to_lower()
	if LEGACY_ORIGIN_MAP.has(lowered):
		return str(LEGACY_ORIGIN_MAP[lowered])
	return ORIGINAL_CREATION

static func is_web2(origin: Variant) -> bool:
	return normalize_origin(origin) == WEB2_SOURCE

static func origin_label(origin: String) -> String:
	return str(ORIGIN_LABELS.get(normalize_origin(origin), ORIGIN_LABELS[ORIGINAL_CREATION]))

static func origin_description(origin: String) -> String:
	return str(ORIGIN_DESCRIPTIONS.get(normalize_origin(origin), ORIGIN_DESCRIPTIONS[ORIGINAL_CREATION]))

static func verdict_label(verdict: String) -> String:
	return str(VERDICT_LABELS.get(verdict, verdict))

static func is_active(status: String) -> bool:
	return ACTIVE_STATUSES.has(status)
