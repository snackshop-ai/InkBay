class_name EditStoryChapterStrings
extends RefCounted

## Chuỗi giao diện cho Mục 04 "Lựa chọn chương" của màn Chỉnh sửa truyện.
## Mặc định English khi Hồ sơ chưa chọn ngôn ngữ; đủ Tiếng Việt khi appLanguage = vi.
## Không chứa audio, không in INK, tỷ giá cố định 100 INK = 1 Pi.

const EN := {
	"Lựa chọn chương": "Chapter to edit",
	"Chọn chương để sửa": "Choose a chapter to edit",
	"%d chương hiện có": "%d chapters so far",
	"Đã khóa": "Locked",
	"Miễn phí": "Free",
	"Chương %d": "Chapter %d",
	"%02d · %s · %s": "%02d · %s · %s",
	"TIÊU ĐỀ CHƯƠNG": "CHAPTER TITLE",
	"Tiêu đề chương": "Chapter title",
	"GIÁ MỞ KHÓA": "UNLOCK PRICE",
	"Giá hiện tại": "Current price",
	"= %s Pi": "= %s Pi",
	"1 Pi = 100 INK": "1 Pi = 100 INK",
	"Giá chỉ áp dụng cho chương này; không in thêm INK và không đổi giá chương khác.": "The price applies to this chapter only; no extra INK is minted and other chapters keep their price.",
	"Chương này đang miễn phí đọc.": "This chapter is free to read.",
	"NỘI DUNG CHƯƠNG": "CHAPTER CONTENT",
	"Viết hoặc dán nội dung chương…": "Write or paste the chapter…",
	"%d từ · %d ký tự · %d đoạn": "%d words · %d characters · %d paragraphs",
	"TRANG TRUYỆN": "COMIC PAGES",
	"%d trang · %d đạt chuẩn": "%d pages · %d pass",
	"Chưa có trang nào. Thêm ảnh đạt chuẩn trước khi lưu.": "No pages yet. Add page images that pass the spec before saving.",
	"Thêm ảnh trang": "Add pages",
	"3 trang mẫu": "3 sample pages",
	"Đưa ảnh lỗi về chuẩn": "Fix invalid pages",
	"Chuẩn ảnh COMIC": "COMIC image spec",
	"Trang %02d": "Page %02d",
	"ĐẠT": "PASS",
	"LỖI": "FAIL",
	"Có thay đổi chưa lưu": "Unsaved changes",
	"Đã đồng bộ với bản đã lưu": "Matches the saved chapter",
	"Chuyển chương": "Switch chapter",
	"Bạn đang sửa chương %d và có thay đổi chưa lưu. Bỏ thay đổi để chuyển sang “%s”?":
		"You are editing chapter %d with unsaved changes. Discard them and switch to “%s”?",
	"Thay đổi chưa lưu sẽ mất; chương đã lưu không bị đụng tới.": "Unsaved changes are lost; the saved chapter stays untouched.",
	"Bỏ thay đổi & chuyển chương": "Discard & switch",
	"Hủy": "Cancel",
	"Chỉnh sửa hợp lệ · có thể lưu thay đổi.": "Valid edit · ready to save.",
	"Chưa thể lưu: %s": "Cannot save yet: %s",
	"Đã lưu thay đổi cho chương %d.": "Chapter %d saved.",
	"Đã lưu thay đổi cho “%s”.": "Saved “%s”.",
	"Không tìm thấy tác phẩm cần sửa.": "This work could not be found.",
	"Không tìm thấy chương %d.": "Chapter %d could not be found.",
	"Tác phẩm đã bị thu hồi ký quỹ và xóa khỏi ứng dụng.": "This work was removed from the app and its escrow forfeited.",
	"Đã nạp lại dữ liệu gốc của tác phẩm.": "Reloaded the saved work data.",
	"Lý do: %s": "Reason: %s",
	"Không thể sửa truyện lúc này": "This work can't be edited right now",
	"Ký quỹ đã đặt trước đó được giữ nguyên.": "The earlier escrow stays untouched.",
	"Không kèm bài test khi đăng hoặc cập nhật chương.": "No quiz is attached when publishing or updating a chapter.",
	"Không có âm thanh trong chương.": "Chapters carry no audio.",
	"Định dạng đã khóa sau khi xuất bản.": "The format is locked after publishing.",
	"‹ Tác phẩm": "‹ Works",
	"Chương đang sửa": "Editing",
	"Định dạng": "Format",
	"Truyện chữ": "Novel",
	"Truyện tranh": "Comic",
	"Chọn chương": "Choose a chapter",
	"Đổi chương": "Change chapter",
	"Đang sửa": "Editing",
	"Chọn chương này": "Pick this chapter",
	"Tìm theo số chương hoặc tiêu đề…": "Search by chapter number or title…",
	"Không tìm thấy chương phù hợp.": "No matching chapter.",
	"Đang hiện %d/%d chương — gõ số hoặc tên để tìm.": "Showing %d of %d chapters — type a number or title to narrow.",
	"%d từ": "%d words",
	"Ngôn ngữ gốc": "Original language",
	"Ảnh bìa": "Cover",
	"Thể loại": "Genre",
	"Nguồn gốc": "Origin",
	"Ký quỹ": "Escrow",
	"Nội dung": "Content",
	"%d trang ảnh": "%d pages",
	"Nội dung hợp lệ": "Content is valid",
	"Không audio": "No audio",
	"Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận.":
		"This work was removed from the app after an upheld violation report.",
	"Số chương không hợp lệ.": "The chapter number is invalid.",
	"Thiếu tiêu đề chương.": "The chapter title is missing.",
	"Tiêu đề chương cần ít nhất %d ký tự.": "The chapter title needs at least %d characters.",
	"Tiêu đề chương tối đa %d ký tự.": "The chapter title can be at most %d characters.",
	"Giá mở khóa phải là số nguyên không âm.": "The unlock price must be a whole number of 0 or more.",
	"Giá mở khóa tối đa %s INK.": "The unlock price can be at most %s INK.",
	"Chương chữ cần nội dung · tối thiểu %d ký tự.": "A NOVEL chapter needs text · at least %d characters.",
	"Chương tranh cần ít nhất một trang ảnh.": "A COMIC chapter needs at least one page image.",
	"Chương tranh tối đa %d trang.": "A COMIC chapter can have at most %d pages.",
	"Chương không được chứa tệp âm thanh.": "A chapter must not contain audio files.",
	"Ngôn ngữ giao diện": "Interface language",
	"Giá mở khóa": "Unlock price",
	"%s INK · %d ngày": "%s INK · %d days",
	"Đã thêm %d trang đạt chuẩn.": "%d pages added and passing the spec.",
	"Bỏ qua %d tệp: %s": "Skipped %d files: %s",
	"Không mở được tệp": "Could not open the file",
	"Không đọc được ảnh": "Could not read the image",
	"Ảnh đúng chuẩn của ứng dụng": "Images that meet the app spec",
	"Đã đưa toàn bộ ảnh lỗi về chuẩn 1080×1620 PNG.": "All invalid pages reset to the 1080×1620 PNG spec.",
	"Chương này đã đạt chuẩn ảnh.": "This chapter's pages already pass the spec.",
	"Chuyển sang Truyện tranh để kiểm tra chuẩn ảnh.": "Switch to COMIC to check the image spec.",
	"Đã thêm ảnh 640×960: hệ thống đánh dấu sai kích thước và chặn lưu.": "Added a 640×960 page: it is flagged as out of spec and blocks saving."
}


static func code_or_default(code: String) -> String:
	# Giữ đúng mã ISO của mọi ngôn ngữ giao diện; chuỗi chưa có bản riêng vẫn đi
	# qua bộ dịch AI chung chứ không bị hạ về tiếng Anh.
	return AppLanguage.normalize(code)


static func t(code: String, vi_text: String) -> String:
	var lang := code_or_default(code)
	if lang == "vi":
		return vi_text
	var english := str(EN.get(vi_text, vi_text))
	if lang == "en":
		return english
	return AppLanguage.label(lang, vi_text, english)
