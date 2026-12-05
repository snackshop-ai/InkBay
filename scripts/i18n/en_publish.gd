extends RefCounted

# Khối đăng truyện: ảnh bìa, giá chương, ký quỹ và huy hiệu Tác giả.

const MAP := {
	"Ảnh bìa truyện": "Story cover",
	"Bìa mẫu": "Sample cover",
	"Chọn ảnh": "Choose image",
	"%s · bắt buộc tỉ lệ 2:3, tối thiểu 400×600 px.": "%s · must be 2:3, at least 400×600 px.",
	"%d chương": "%d chapters",
	"chương": "chapters",
	"INK / chương": "INK / chapter",
	"Chuẩn kích thước ảnh của ứng dụng": "The app's image size rules",
	"Tải ảnh": "Upload image",
	"+ Ảnh mẫu": "+ Sample image",
	"Sửa ảnh lỗi": "Fix the bad image",
	"%d trang ảnh": "%d image pages",
	"Cần ≥ %dpx rộng, ≥ %dpx cao, tỉ lệ %.2f–%.2f, ≤ %s KB. %s": "Needs ≥ %dpx wide, ≥ %dpx tall, ratio %.2f–%.2f, ≤ %s KB. %s",
	"Thiếu %s INK để đủ ký quỹ. Nạp thêm Pi hoặc dùng dữ liệu mô phỏng.": "%s INK short of the escrow. Top up Pi or use simulation data.",
	"Nạp 5 Pi": "Top up 5 Pi",
	"Xuất bản sẽ bật huy hiệu Tác giả và khóa quyền bỏ phiếu kiểm duyệt của bạn.": "Publishing turns on the Author badge and locks your moderation voting rights.",
	"Xuất bản & Ký quỹ %s INK (%d ngày)": "Publish & escrow %s INK (%d days)",
	"Định dạng %s đã khóa sau khi xuất bản. Lưu chỉnh sửa không đặt cọc lại và không kèm bài test.": "The %s format is locked after publishing. Saving edits takes no new deposit and attaches no test.",
	"Lưu thay đổi": "Save changes",
	"Ký quỹ: %s INK · hoàn dự kiến %s": "Escrow: %s INK · expected refund %s",
	"%d chương miễn phí · mở khóa %s": "%d free chapters · unlock %s",
	"Mở Studio": "Open Studio",
	"Đăng truyện khác": "Publish another story",
	"Ngôn ngữ gốc của truyện": "Story source language",
	"Chọn ngôn ngữ gốc của truyện": "Choose the story's source language",
	"Chọn ngôn ngữ này": "Use this language",
	"Đã chọn ngôn ngữ gốc của truyện.": "Story source language updated.",
	"Ngôn ngữ gốc quyết định chiều dịch của tin tuyển dịch giả (ví dụ ZH → VI). Đổi ngôn ngữ giao diện ở Hồ sơ không làm thay đổi ngôn ngữ gốc của tác phẩm.": "The source language sets the translation direction of hiring posts (for example ZH → VI). Changing the app language in Profile never changes a story's source language."
}
