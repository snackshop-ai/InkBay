extends RefCounted

# Thẩm định ngôn ngữ bản địa: bốc đề động, cổng bắt buộc, rubric và cấp bậc.

const MAP := {
	"THẨM ĐỊNH NGÔN NGỮ BẢN ĐỊA": "NATIVE LANGUAGE ASSESSMENT",
	"Không cấp bậc nào phát INK thưởng: bậc chỉ mở quyền chấm chéo vùng biên, phúc khảo và trọng số trong quỹ phân xử có sẵn.": "No tier hands out bonus INK: tiers only open frontier-area cross-review, second review and weight in the existing adjudication pool.",
	"Mỗi lượt bốc đề ưu tiên câu có độ phơi sáng thấp, loại trừ biến thể bạn đã gặp, rồi xáo phương án bằng seed riêng. Câu bắt buộc luôn được đưa vào trước.": "Each draw prefers low-exposure questions, excludes variants you already saw, then shuffles options with its own seed. Required questions always come first.",
	"Cờ kiểm tra chất lượng đề": "Question quality flags",
	"Không có câu nào có tỷ lệ trả lời đúng bất thường trong kỳ này.": "No question had an abnormal correct-answer rate this period.",
	"%s · đúng %.0f%% / %d lượt · %s": "%s · %.0f%% correct / %d attempts · %s",
	"Ngôn ngữ đánh giá: %s · %s": "Assessment language: %s · %s",
	"Bốc đề động từ ngân hàng %d câu, loại trừ biến thể bạn đã gặp. Ba phần tính điểm 40%% / 35%% / 25%%, kèm 3 câu bắt buộc.": "Dynamic draw from a %d-question bank, excluding variants you already saw. Three scored parts 40%% / 35%% / 25%% plus 3 required questions.",
	"Bắt đầu bài đánh giá": "Start the assessment",
	"Bài nâng cao": "Advanced paper",
	"Lần gần nhất: %s · %.1f%% · %s": "Last attempt: %s · %.1f%% · %s",
	"Câu %d/10 · %s": "Question %d/10 · %s",
	"Hủy phiên": "Cancel session",
	"Nộp bài": "Submit",
	"ĐOẠN TRÍCH / DỮ LIỆU": "EXCERPT / DATA",
	"Chưa có bài nộp. Làm bài đánh giá để xem điểm từng phần, cổng bắt buộc, Rubric tự luận và kết luận.": "No submission yet. Take the assessment to see the part scores, required gates, essay rubric and verdict.",
	"ĐIỂM TRỌNG SỐ 40/35/25": "WEIGHTED SCORE 40/35/25",
	"Bài %s · %s": "Paper %s · %s",
	"Cổng câu hỏi bắt buộc": "Required-question gate",
	"Vòng thẩm định chéo không chấm lại cổng trắc nghiệm.": "The cross-review round does not re-score the multiple-choice gate.",
	"Rubric bài dịch tự luận": "Essay translation rubric",
	"%d từ · mục tiêu %d từ · tỷ lệ từ tiếng Anh %.0f%%": "%d words · target %d words · English word share %.0f%%",
	"Hội đồng thẩm định chéo ẩn danh": "Anonymous cross-review panel",
	"Chạy hội đồng chấm chéo ẩn danh": "Run the anonymous cross-review panel",
	"Hồ sơ mang huy hiệu Tác giả/Dịch giả nên không thể ngồi trong hội đồng; bài vẫn chờ hội đồng khác.": "This profile carries the Author/Translator badge, so it cannot sit on the panel; the paper waits for another panel.",
	"Biến động cấp bậc: %s → %s. %s": "Tier movement: %s → %s. %s",
	"%.1f%% · trọng số %d%%": "%.1f%% · weight %d%%"
}
