extends RefCounted

# Tu dien tieng Anh cho don vi dem va nhan ghep chuoi. Day la nhung manh nho
# nhat bi noi bang "%" hoac " · " trong ma nguon, nen chung khong bao gio khop
# nguyen ca cau trong tu dien chinh. Khoa la chuoi goc tieng Viet.

const MAP := {
	# Don vi dem: chi doi khi dung ngay sau mot con so (_localize_units).
	"truyện": "stories",
	"ảnh": "photos",
	"ký tự": "characters",
	"từ": "words",
	"phiếu": "votes",
	"độc giả": "readers",
	"giờ": "hours",
	"phút": "minutes",
	"ngày": "days",
	"tuần": "weeks",
	# Nhan trang thai hay bi ghep chuoi o nhieu man hinh.
	"Đã đạt": "Passed",
	"Chưa đạt": "Not passed",
	"Cấp 1": "Tier 1",
	"Cấp 2": "Tier 2",
	"Cấp 3": "Tier 3",
	"Bậc 1": "Tier 1",
	"Bậc 2": "Tier 2",
	"Bậc 3": "Tier 3",
	"Ngôn ngữ bản địa": "Native language",
	"Vi phạm": "Violation",
	"Không vi phạm": "No violation",
	"đã gia hạn": "extended",
	"chờ tác giả": "waiting for the author",
	"ứng tuyển": "applications",
	"chữ": "prose",
	"Story chữ": "Novel",
	"Hôm qua": "Yesterday",
	"Hôm nay": "Today",
	# Nhan ghep: chuoi goc da bi noi san truoc khi toi tu dien.
	"Select 10 ảnh": "Choose 10 images",
	"Chọn %d ảnh": "Choose %d images",
	"Translation ứng tuyển": "Translation applications",
	"Bản dịch ứng tuyển": "Translation applications",
	"Bản dịch bị tố cáo chất lượng": "Translation reported for a quality breach",
	"Translation bị tố cáo chất lượng": "Translation reported for quality",
	"Select cách chuyển ngữ đúng ngôi xưng, sắc thái nhân vật và thể loại.": "Choose the right register, character tone and genre for the translation.",
	"Thuật ngữ Web3 trong truyện": "Web3 terms in the story",
	"Tỷ lệ trả lời đúng bất thường · rà lại đáp án": "Unusual correct-answer rate · recheck the answers",
	"Tỷ lệ trả lời đúng bất thường": "Unusual correct-answer rate",
	"rà lại đáp án": "recheck the answers",
	# Mo ta cap nang luc trong ngan hang de thi chung chi dich gia.
	"Giọng văn hiện đại, trinh thám và kỳ ảo.": "Modern voice, detective and fantasy.",
	"Tiên hiệp, cổ trang, đô thị.": "Xianxia, historical, urban.",
	"Kính ngữ, khẩu khí học đường và trinh thám.": "Honorifics, school tone and detective.",
	"Chưa mở đề trong bản mô phỏng.": "No exam opened in this simulation."
}
