class_name RecruitmentFlowTypes
extends RefCounted

const SESSION_SECONDS := 72 * 60 * 60
const CANDIDATE_STAKE_INK := 100.0
const REVIEWER_STAKE_INK := 1.0
const PLATFORM_PERCENT := 10.0
const INVITE_MIN := 30
const INVITE_MAX := 40
const MIN_COMMENT_LENGTH := 20
const CONSENSUS_DEVIATION := 1.25
const SESSION_REVIEWING := "Đang đánh giá (3 ngày)"
const SESSION_WAITING_AUTHOR := "Chờ tác giả duyệt"
const SESSION_ACCEPTED := "Đã chấp nhận"
const SESSION_REJECTED := "Đã từ chối"
const REVIEW_DECISIONS := ["Đạt", "Cần sửa", "Không đạt"]

const LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt"},
	{"code": "en", "label": "Tiếng Anh"},
	{"code": "ja", "label": "Tiếng Nhật"},
	{"code": "ko", "label": "Tiếng Hàn"},
	{"code": "zh", "label": "Tiếng Trung"},
	{"code": "fr", "label": "Tiếng Pháp"},
	{"code": "es", "label": "Tiếng Tây Ban Nha"}
]

static func language_name(code: String) -> String:
	for language in LANGUAGES:
		if str(language.get("code", "")) == code:
			return str(language.get("label", code.to_upper()))
	return code.to_upper()
