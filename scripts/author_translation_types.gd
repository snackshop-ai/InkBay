class_name AuthorTranslationTypes
extends RefCounted

const PLATFORM_PERCENT := 10.0
const MIN_TRANSLATOR_PCT := 10.0
const MAX_TRANSLATOR_PCT := 80.0
const RATE_INK_PER_PI := 100.0
const JOB_OPEN := "Đang mở tuyển"
const JOB_CLOSED := "Đã đóng"
const APPLICATION_PENDING := "Chờ chấm bài"
const APPLICATION_MORE := "Cần bổ sung"
const APPLICATION_APPROVED := "Đã duyệt"
const APPLICATION_REJECTED := "Từ chối"
const APPLICATION_STATUSES := [APPLICATION_PENDING, APPLICATION_MORE, APPLICATION_APPROVED, APPLICATION_REJECTED]
const SOURCE_LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt"}, {"code": "zh", "label": "Tiếng Trung"},
	{"code": "en", "label": "Tiếng Anh"}, {"code": "ja", "label": "Tiếng Nhật"}, {"code": "ko", "label": "Tiếng Hàn"},
	{"code": "fr", "label": "Tiếng Pháp"}, {"code": "es", "label": "Tiếng Tây Ban Nha"}
]
const TARGET_LANGUAGES := [
	{"code": "vi", "label": "Tiếng Việt"}, {"code": "en", "label": "Tiếng Anh"},
	{"code": "ja", "label": "Tiếng Nhật"}, {"code": "ko", "label": "Tiếng Hàn"},
	{"code": "zh", "label": "Tiếng Trung"}, {"code": "fr", "label": "Tiếng Pháp"},
	{"code": "es", "label": "Tiếng Tây Ban Nha"}
]
const REVIEW_CRITERIA := ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên", "Chuẩn thuật ngữ / xưng hô"]
