class_name RecruitmentFlowTypes
extends RefCounted

const SESSION_SECONDS := 10 * 24 * 60 * 60
const CANDIDATE_STAKE_INK := 200.0
const WAITLIST_SECONDS := 30 * 24 * 60 * 60
const REVIEWER_STAKE_INK := 2.0
const PLATFORM_PERCENT := 10.0
const INVITE_MIN := 30
const INVITE_MAX := 40
const MIN_COMMENT_LENGTH := 20
const CONSENSUS_DEVIATION := 1.25
const SESSION_REVIEWING := "Đang đánh giá (10 ngày)"
const SESSION_WAITING_AUTHOR := "Chờ tác giả duyệt"
const SESSION_ACCEPTED := "Đã chấp nhận"
const SESSION_REJECTED := "Đã từ chối"
const SESSION_WAITLISTED := "Trong hàng chờ 30 ngày"
const SESSION_EXPIRED := "Hết 30 ngày · đã hoàn 200 INK"
const REVIEW_DECISIONS := ["Đạt", "Cần sửa", "Không đạt"]

# Bốn tiêu chí bắt buộc của hội đồng bản ngữ. Khóa khớp với điểm lưu trong
# phiếu; nhãn dùng chung cho màn chấm bài và báo cáo gửi tác giả.
const CRITERION_FIDELITY := "fidelity"
const CRITERION_NATURALNESS := "naturalness"
const CRITERION_VOICE := "voice"
const CRITERION_NO_MACHINE := "no_machine"
const REVIEW_CRITERIA := [
	{"key": CRITERION_FIDELITY, "label": "Độ sát nghĩa", "hint": "Không bỏ ý, không bịa thêm so với bản gốc."},
	{"key": CRITERION_NATURALNESS, "label": "Sự tự nhiên", "hint": "Câu chữ trôi chảy như văn viết bản địa."},
	{"key": CRITERION_VOICE, "label": "Xưng hô & sắc thái", "hint": "Đúng ngôi xưng, khẩu khí nhân vật và thể loại."},
	{"key": CRITERION_NO_MACHINE, "label": "Không dịch máy", "hint": "Không còn cấu trúc máy móc, tối nghĩa hoặc sai ngữ pháp."}
]
const WAITLIST_DAYS := 30
const REVENUE_LOCK_DAYS := 90
const TRANSLATOR_ESCROW_INK := 1000.0
const TRANSLATOR_ESCROW_DAYS := 365
const TRANSLATOR_ESCROW_SECONDS := TRANSLATOR_ESCROW_DAYS * 86400

# Tầng đánh giá của một phiên 10 ngày: Tầng 1 là bản địa tiêu chuẩn, Tầng 2 là
# đối chiếu chuyên sâu dành cho người chấm có Trust Score cao. Phiếu hợp lệ
# chia quỹ (200 + 2N) theo trọng số tầng (permille), làm tròn xuống theo cent;
# phần dư về Quỹ dư đối soát, không phát thêm INK ngoài quỹ của phiên.
const REVIEW_TIER2_TRUST_MIN := 90
const REVIEWER_WEIGHTS := {1: 1000, 2: 1500}

# Vi phạm chất lượng bản dịch sau khi ký hợp đồng: độc giả báo cáo, tác giả
# xem xét giữ hợp đồng kèm cảnh cáo hoặc chấm dứt. Không hoàn tiền mở chương.
const QUALITY_PENDING := "PENDING_AUTHOR_REVIEW"
const QUALITY_TERMINATED := "CONTRACT_TERMINATED"
const QUALITY_RETAINED := "RETAINED_WITH_WARNING"
const CHAPTER_REFUND_NO := "NO_REFUND"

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


static func criterion_label(key: String) -> String:
	for criterion in REVIEW_CRITERIA:
		if str(criterion.get("key", "")) == key:
			return str(criterion.get("label", key))
	return key


static func review_tier(trust_score: int) -> int:
	return 2 if trust_score >= REVIEW_TIER2_TRUST_MIN else 1


static func review_weight(trust_score: int) -> int:
	return int(REVIEWER_WEIGHTS.get(review_tier(trust_score), 1000))


static func review_tier_label(trust_score: int) -> String:
	if review_tier(trust_score) == 2:
		return "Tầng 2 · đối chiếu chuyên sâu"
	return "Tầng 1 · bản địa tiêu chuẩn"
