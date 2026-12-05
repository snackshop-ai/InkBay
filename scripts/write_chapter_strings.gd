class_name WriteChapterStrings
extends RefCounted

## Chuỗi giao diện của màn Viết chương. Tách khỏi AppLanguage.EN để không đụng
## vào từ điển dùng chung của những màn hình khác. Ngôn ngữ hiệu lực lấy từ
## appLanguage của Hồ sơ; màn này mặc định "en" khi người dùng chưa chọn.

const EN := {
	"Viết chương": "Write chapter",
	"Viết chương mới": "Write a new chapter",
	"‹ Tác phẩm": "‹ Works",
	"XƯỞNG VIẾT · INKBAY": "WRITING DESK · INKBAY",
	"Chương kế tiếp %d": "Next chapter %d",
	"Chương %d": "Chapter %d",
	"%d chương hiện có": "%d chapters so far",
	"Ngôn ngữ gốc": "Original language",
	"Định dạng": "Format",
	"Định dạng: %s": "Format: %s",
	"Ngôn ngữ gốc: %s": "Original language: %s",
	"Truyện tranh": "Comic",
	"Truyện chữ": "Novel",
	"Đã khóa": "Locked",
	"Ký quỹ %s INK một lần · không đặt cọc lại khi thêm chương": "%s INK escrow once · no new deposit for new chapters",
	"SỐ CHƯƠNG": "CHAPTER NUMBER",
	"TIÊU ĐỀ CHƯƠNG": "CHAPTER TITLE",
	"Tiêu đề chương mới": "New chapter title",
	"GIÁ MỞ KHÓA": "UNLOCK PRICE",
	"Miễn phí": "Free",
	"Tự nhận diện %s INK từ chương %d": "Auto-filled %s INK from chapter %d",
	"Chưa có chương trước · giá đề xuất 0 INK": "No previous chapter · suggested price 0 INK",
	"Bạn có thể sửa giá. Giá các chương cũ giữ nguyên, không in thêm INK.": "You can change it. Older chapters keep their price; no extra INK is minted.",
	"NỘI DUNG CHƯƠNG": "CHAPTER CONTENT",
	"%d từ · %d ký tự · %d đoạn": "%d words · %d characters · %d paragraphs",
	"Viết hoặc dán nội dung chương. Cách nhau một dòng trống giữa các đoạn…": "Write or paste the chapter. Leave a blank line between paragraphs…",
	"TRANG TRUYỆN": "COMIC PAGES",
	"%d trang · %d đạt chuẩn": "%d pages · %d pass",
	"Thêm ảnh trang": "Add pages",
	"Thêm 3 trang mẫu": "Add 3 sample pages",
	"Trang %02d": "Page %02d",
	"ĐẠT": "PASS",
	"LỖI": "FAIL",
	"Lên": "Up",
	"Xuống": "Down",
	"Xóa": "Remove",
	"Chuẩn ảnh COMIC": "COMIC image spec",
	"Chưa có trang nào. Thêm ảnh đạt chuẩn trước khi xuất bản.": "No pages yet. Add page images before publishing.",
	"BẢN NHÁP ĐÃ LƯU": "SAVED DRAFTS",
	"Lưu nháp": "Save draft",
	"Xuất bản chương": "Publish chapter",
	"Sẵn sàng xuất bản": "Ready to publish",
	"Chưa lưu gì · bản nháp chỉ nằm trên thiết bị": "Nothing saved yet · drafts stay on this device",
	"Không kèm bài test khi đăng hoặc cập nhật chương.": "No quiz is attached when publishing or updating a chapter.",
	"Chương %d đã có · xuất bản sẽ cập nhật chương này.": "Chapter %d exists · publishing updates it.",
	"Chương %d đã có giá %s INK · sửa được trước khi xuất bản": "Chapter %d already costs %s INK · editable before publishing",
	"Không tìm thấy tác phẩm cần viết chương.": "This work could not be found.",
	"Đã lưu nháp chương %d.": "Draft of chapter %d saved.",
	"Đã xuất bản chương %d.": "Chapter %d published.",
	"Đã cập nhật chương %d.": "Chapter %d updated.",
	"Đã xóa nháp chương %d.": "Draft of chapter %d removed.",
	"Chưa thể xuất bản: %s": "Not ready to publish: %s",
	"Mở": "Open",
	"Chương %d · %s": "Chapter %d · %s",
	"Chưa đặt tên": "Untitled",
	"Ngôn ngữ giao diện": "Interface language",
	"Dùng dữ liệu mẫu": "Use sample data",
	"Nhập chương đã có": "Load existing chapter",
	"Không thể viết chương lúc này": "You can't write a chapter right now",
	"Lý do: %s": "Reason: %s",
	"Bắt buộc": "Required",
	"Thiếu tiêu đề chương.": "The chapter title is missing.",
	"Số chương phải từ 1 trở lên.": "The chapter number must be 1 or higher.",
	"Số chương phải nối tiếp: tối đa là %d.": "Chapter numbers must follow on: the maximum is %d.",
	"Giá mở khóa phải từ 0 đến %s INK.": "The unlock price must be between 0 and %s INK.",
	"Chương chữ cần nội dung.": "A NOVEL chapter needs content.",
	"Chương tranh cần ít nhất một trang ảnh.": "A COMIC chapter needs at least one page image.",
	"Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận.": "This work was removed from the app after an upheld violation report.",
	"rộng %dpx dưới mức tối thiểu %dpx (khuyến nghị %dpx)": "width %dpx is below the %dpx minimum (%dpx recommended)",
	"cao %dpx dưới mức tối thiểu %dpx": "height %dpx is below the %dpx minimum",
	"tỷ lệ rộng/cao %.2f ngoài khoảng %.2f–%.2f": "width/height ratio %.2f is outside %.2f–%.2f",
	"định dạng %s không nằm trong %s": "format %s is not one of %s",
	"trống": "empty",
	"chưa có dung lượng ảnh": "the page has no file size",
	"dung lượng %s vượt tối đa %s": "size %s exceeds the %s maximum",
	"Còn %d trang khác chưa đạt.": "%d more pages fail.",
	"Rộng tối thiểu %dpx · khuyến nghị %dpx": "Min width %dpx · %dpx recommended",
	"Cao tối thiểu %dpx · tỷ lệ %.2f–%.2f": "Min height %dpx · ratio %.2f–%.2f",
	"Định dạng %s · tối đa %s mỗi ảnh": "Formats %s · max %s per page",
	"Đã thêm %d trang đạt chuẩn.": "%d pages added.",
	"Bỏ qua %d tệp: %s": "Skipped %d files: %s",
	"Không mở được tệp": "could not open the file",
	"Không đọc được ảnh": "could not read the image",
	"Thư mục ảnh": "Image files",
	"Ảnh đúng chuẩn của ứng dụng": "Images within the app spec",
	"Chương này đang ở bản nháp.": "This chapter is still a draft.",
	"Định dạng đã khóa sau khi xuất bản.": "The format is locked after publishing.",
	"Ký quỹ đã đặt trước đó được giữ nguyên.": "The earlier escrow stays untouched.",
	"Chương trước": "Previous chapter",
	"Giá khởi tạo": "Starting price",
	"Giá hiện tại": "Current price",
	"TÌNH TRẠNG TRUYỆN": "STORY STATUS",
	"Đang ra": "Ongoing",
	"Hoàn thành": "Completed",
	"Bắt buộc chọn tình trạng truyện trước khi xuất bản chương.": "Choose the story status before publishing this chapter.",
	"Hãy chọn tình trạng truyện: Đang ra hoặc Hoàn thành.": "Choose a story status: Ongoing or Completed."
}


static func code_or_default(code: String) -> String:
	return AppLanguage.normalize(code)


static func t(code: String, vi_text: String) -> String:
	var lang := code_or_default(code)
	if lang == "vi":
		return vi_text
	var english := str(EN.get(vi_text, vi_text))
	if lang == "en":
		return english
	return AppLanguage.label(lang, vi_text, english)
