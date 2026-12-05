extends RefCounted

# Trang chi tiết truyện: mục lục, bản dịch cộng đồng, ứng tuyển dịch giả và
# bể kiểm duyệt 100 INK.

const MAP := {
	"Không tìm thấy truyện.": "Story not found.",
	"%s lượt đọc": "%s reads",
	"Đã lưu": "Saved",
	"Mục lục": "Contents",
	"%d chương · %d miễn phí": "%d chapters · %d free",
	"Bạn đã báo cáo truyện này · đang được xem xét": "You reported this story · under review",
	"Báo cáo vi phạm bản quyền / nội dung": "Report a copyright / content violation",
	"Nội dung có watermark phiên đọc. Báo cáo được ưu tiên xử lý trong 24 giờ.": "Content carries a reading-session watermark. Reports are handled within 24 hours.",
	"Bản dịch cộng đồng": "Community translations",
	"Đang có ứng viên: %s": "Candidates in progress: %s",
	"Chưa có người phụ trách: %s": "No owner yet: %s",
	"Mọi ngôn ngữ đều đã có ứng viên hoặc bản dịch chính thức.": "Every language already has candidates or an official translation.",
	"Ứng tuyển làm Dịch giả": "Apply as a translator",
	"Bản dịch thử 500–800 từ · hội đồng bản ngữ chấm ẩn danh đủ 4 tiêu chí · tác giả phê duyệt cuối cùng.": "500–800 word sample · a native panel scores all 4 criteria anonymously · the author approves last.",
	"Khai báo cặp ngôn ngữ, kinh nghiệm và cam kết tiến độ. Hồ sơ đầy đủ mở bước bản dịch thử.": "Declare the language pair, experience and schedule commitment. A complete profile unlocks the sample translation step.",
	"CẤP BẬC TỰ ĐỘNG": "AUTOMATIC TIERS",
	"Cộng tác viên: nộp hồ sơ và bản dịch thử. Dịch giả Chính thức: 1 truyện được duyệt và 10 chương đạt đánh giá tốt. Trưởng nhóm: 3 truyện chất lượng cao, uy tín top ngôn ngữ.": "Contributor: submit a profile and a sample. Official translator: 1 approved story and 10 well-rated chapters. Team lead: 3 high-quality stories and top reputation in the language.",
	"Tiếp tục → Bản dịch thử": "Continue → Sample translation",
	"Dịch 500–800 từ đầu tiên sang %s. Bảng Story Glossary bên dưới là bắt buộc.": "Translate the first 500–800 words into %s. The Story Glossary table below is required.",
	"0 từ · mục tiêu 500–800": "0 words · target 500–800",
	"Chưa ghi nhận dán": "No paste recorded",
	"Điền bản mẫu demo": "Fill in the demo sample",
	"Bản demo nhận từ 60 từ để thử nhanh. Hệ thống ghi nhận tốc độ nhập và tỷ lệ khớp mẫu dịch máy; dán cả khối trong vài giây sẽ bị gắn cờ.": "The demo accepts from 60 words for a quick try. The system records typing speed and machine-translation match rate; pasting a whole block in seconds gets flagged.",
	"Gửi hồ sơ & bản dịch thử": "Submit profile & sample translation",
	"Khi gửi, 100 INK sẽ bị khóa vào bể thưởng kiểm duyệt. Hệ thống mời riêng 30–40 người bản ngữ đủ điều kiện để lấp 20 suất.": "On submit, 100 INK locks into the moderation reward pool. The system invites 30–40 eligible native speakers to fill 20 slots.",
	"← Hồ sơ": "← Profile",
	"Đã khóa bể kiểm duyệt": "Moderation pool locked",
	"100 INK đang khóa cho phiên %s. Hệ thống đã gửi %d lời mời riêng tới người bản ngữ đủ điều kiện để nhận tối đa 20 suất. Mỗi suất cọc 1 INK và có 3 giờ để gửi; phiên chốt khi đủ 20 lượt hợp lệ hoặc sau 48 giờ nếu đạt tối thiểu 3 lượt.": "100 INK is locked for round %s. The system sent %d private invitations to eligible native speakers for up to 20 slots. Each slot deposits 1 INK with 3 hours to submit; the round closes at 20 valid votes or after 48 hours with at least 3 votes.",
	"Xem trạng thái phiên": "See the round status",
	"Đã vào Trung tâm Đánh giá": "Moved to the Review Center",
	"Hồ sơ %s đang được hội đồng bản ngữ chấm ẩn danh. Phiên tự chốt khi đủ 10 lượt hợp lệ hoặc hết 48 giờ (tối thiểu 3 lượt).": "Application %s is under anonymous native panel review. The round closes itself at 10 valid votes or after 48 hours (at least 3 votes).",
	"Xem phiên thử": "See the sample round",
	"Đủ 5 độc giả trong 30 ngày mới mở phễu 48h. Tố cáo đúng hoàn 20 INK và chia 20% từ 1.100 INK; tố cáo sai mất cọc.": "5 readers within 30 days open the 48h funnel. A correct report refunds the 20 INK and shares 20% of the 1,100 INK; a wrong one loses the deposit.",
	"Gửi báo cáo": "Send report"
}
