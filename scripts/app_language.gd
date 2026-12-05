class_name AppLanguage
extends RefCounted

const World := preload("res://scripts/world_languages_catalog.gd")
const UiWorld := preload("res://scripts/world_ui_languages.gd")
const UiTranslator := preload("res://scripts/ai_ui_translator.gd")
const ExtraMap := preload("res://scripts/app_language_extra.gd")
const LibraryLocales := preload("res://scripts/library_locale_catalog.gd")

## Ngôn ngữ giao diện. Mặc định tiếng Anh (en) cho hệ sinh thái Pi Network.
## 12 ngôn ngữ phổ biến đổi ngay lập tức; ngôn ngữ khác trên thế giới dùng bản
## dịch AI (cache theo mã + phiên bản) và fallback từng khóa về tiếng Anh.
## Ngôn ngữ bản địa (nativeLanguage) là dữ liệu riêng, không bị thay đổi ở đây.

const DEFAULT_CODE := "en"

const OPTIONS := [
	{"code": "en", "label": "English"},
	{"code": "vi", "label": "Tiếng Việt"}
]

const EN := {
	"Định danh & huy hiệu": "Identity & badges",
	"Tài khoản Pi · huy hiệu đã đạt hiển thị cạnh tên": "Pi account · earned badges show next to your name",
	"Chứng chỉ của tôi": "My certificates",
	"Xem chi tiết từng chứng chỉ · mở phòng thi": "Open each certificate's details · exam room",
	"Cài đặt ứng dụng, đọc truyện & thông báo": "App, reading & notification settings",
	"Ngôn ngữ ứng dụng · trình đọc NOVEL/COMIC · thông báo": "App language · NOVEL/COMIC reader · notifications",
	"Thành viên từ 2023": "Member since 2023",
	"PI / INKBAY ID": "PI / INKBAY ID",
	"Sao chép": "Copy",
	"Đã sao chép ID tài khoản": "Account ID copied",
	"Chỉnh sửa": "Edit",
	"TÁC GIẢ ĐANG THEO DÕI": "AUTHORS FOLLOWED",
	"ĐANG ĐỌC": "READING",
	"CHUỖI ĐỌC": "READ STREAK",
	"TÁC GIẢ": "AUTHOR",
	"DỊCH GIẢ": "TRANSLATOR",
	"NGƯỜI ĐỌC": "READER",
	"Độc giả": "Reader",
	"Độc giả thường": "Regular reader",
	"Độc giả thuần túy": "pure reader",
	"Mở theo lịch sử đọc của tài khoản": "Unlocks from this account's reading history",
	"TRẠNG THÁI HUY HIỆU": "BADGE STATUS",
	"Mô phỏng": "Simulate",
	"Huy hiệu Tác giả": "Author badge",
	"Huy hiệu Dịch giả": "Translator badge",
	"Huy hiệu Độc giả": "Reader badge",
	"%d tác phẩm đã đăng · ký quỹ 1.000 INK mỗi bộ": "%d published works · 1,000 INK escrow each",
	"%d cặp ngôn ngữ có chứng chỉ ACTIVE": "%d language pairs with an ACTIVE certificate",
	"%d chương đã đọc · chuỗi %d ngày": "%d chapters read · %d-day streak",
	"ĐÃ KÍCH HOẠT": "ACTIVE",
	"CHƯA CÓ": "NOT YET",
	"Xác thực ngôn ngữ bản địa": "Native language verification",
	"Tìm hiểu": "Learn more",
	"Đã xác thực %s": "Verified %s",
	"Xem trạng thái xác thực": "View verification status",
	"Đang chờ hội đồng bản ngữ": "Waiting for the native panel",
	"Xác thực ngôn ngữ ngay": "Verify my language",
	"Đang có %d chứng chỉ hiệu lực": "%d valid certificates",
	"Chưa có chứng chỉ nào hiệu lực": "No valid certificate yet",
	"Chứng chỉ Dịch giả": "Translator certificate",
	"Chứng chỉ Kiểm duyệt viên": "Moderator certificate",
	"Chứng chỉ thẩm định ngôn ngữ": "Language review certificate",
	"ACTIVE theo cặp ngôn ngữ": "ACTIVE per language pair",
	"Thi theo từng cặp ngôn ngữ (35/25/40), đạt 80/100 và không điểm liệt. Miễn phí, không thưởng INK; trượt chờ 72 giờ.": "Exam per language pair (35/25/40), pass with 80/100 and no fatal answer. Free, no INK reward; a failed attempt waits 72 hours.",
	"Bài thi 45/30/25, đạt 80/100 và đúng 100% câu bắt buộc. Miễn phí, không phát INK; trượt chờ 72 giờ.": "Exam 45/30/25, pass with 80/100 and 100% of required questions. Free, no INK reward; a failed attempt waits 72 hours.",
	"Mở Chứng chỉ Dịch giả": "Open translator certificate",
	"Mở bài thi Kiểm duyệt viên": "Open moderator exam",
	"Mở phòng thi chứng chỉ": "Open certificate exams",
	"Phòng thi chứng chỉ": "Certificate exams",
	"Chọn kỳ thi để mở. Mọi chứng chỉ đều miễn phí và không phát INK thưởng.": "Pick an exam. Every certificate is free and never pays INK rewards.",
	"Thi theo cặp ngôn ngữ · đạt 80/100": "Exam per language pair · pass 80/100",
	"Bài 45/30/25 · đúng 100% câu bắt buộc": "45/30/25 exam · 100% of required questions",
	"Thẩm định ngôn ngữ bản địa": "Native language review",
	"Bài 10 câu · 3 cổng bắt buộc": "10 questions · 3 mandatory gates",
	"Mở": "Open",
	"Đã xác thực": "Verified",
	"Ngôn ngữ ứng dụng": "App language",
	"Chọn ngôn ngữ": "Choose language",
	"Đổi ngôn ngữ giao diện ngay lập tức. Ngôn ngữ bản địa và ngôn ngữ truyện không thay đổi.": "Switches the interface language instantly. Your native language and story languages stay unchanged.",
	"Đã đổi ngôn ngữ ứng dụng": "App language updated",
	"Cài đặt": "Settings",
	"Cài đặt đọc truyện": "Reader settings",
	"TRUYỆN CHỮ · NOVEL": "NOVEL",
	"TRUYỆN TRANH · COMIC": "COMIC",
	"Nền đọc mặc định": "Default reading background",
	"Sáng": "Light",
	"Tối": "Dark",
	"Cỡ chữ": "Font size",
	"Giãn dòng": "Line spacing",
	"Thường": "Normal",
	"Rộng": "Wide",
	"Rất rộng": "Extra wide",
	"Chế độ đọc": "Reading mode",
	"Cuộn dọc": "Vertical scroll",
	"Lật trang": "Page by page",
	"Ghi chú chống sao chép & watermark": "Anti-copy notes & watermark",
	"Thông báo": "Notifications",
	"Chương mới từ tác giả & truyện đang theo dõi": "New chapters from followed authors & stories",
	"Mốc 30 ngày · 90 ngày & phạt 10 ngày": "30-day · 90-day deadlines & 10-day penalty",
	"Tố cáo, khiếu nại 100 INK": "Reports & 100 INK appeals",
	"Biến động số dư INK": "INK balance changes",
	"Đã lưu cài đặt.": "Settings saved.",
	"TÀI KHOẢN & DỮ LIỆU": "ACCOUNT & DATA",
	"Đăng xuất / đổi tài khoản": "Sign out / switch account",
	"Quản lý phiên trên thiết bị này": "Manage the session on this device",
	"Đặt lại dữ liệu mẫu": "Reset demo data",
	"Xoá tiến độ và tài sản demo": "Clear progress and demo assets",
	"Hồ sơ và tài sản là dữ liệu mô phỏng trên máy. Giao dịch on-chain trong bản demo không dùng tiền thật.": "Profile and assets are simulated on this device. On-chain transactions in the demo never use real money.",
	"Chỉnh sửa hồ sơ": "Edit profile",
	"Thông tin này hiển thị trong hồ sơ cộng đồng của bạn.": "This information is shown on your community profile.",
	"Tên hiển thị": "Display name",
	"Bút danh": "Pen name",
	"Giới thiệu ngắn": "Short bio",
	"Lưu hồ sơ": "Save profile",
	"Đã cập nhật hồ sơ.": "Profile updated.",
	"Xoá toàn bộ dữ liệu demo?": "Erase all demo data?",
	"Tiến độ đọc, số dư INK và truyện tự tạo trên máy này sẽ trở về dữ liệu mẫu ban đầu.": "Reading progress, INK balance and stories created on this device return to the original demo data.",
	"Đặt lại": "Reset",
	"Huỷ": "Cancel",
	"Đây là hồ sơ demo lưu cục bộ, chưa kết nối đăng nhập thật. Đăng xuất mô phỏng chỉ rời khu vực hồ sơ; dữ liệu đọc và ví vẫn được giữ trên thiết bị.": "This is a local demo profile without a real sign-in. Simulated sign-out only leaves the profile area; reading data and wallet stay on this device.",
	"Đổi tên hồ sơ demo": "Rename demo profile",
	"Rời hồ sơ demo": "Leave demo profile",
	"Đã rời hồ sơ demo · dữ liệu vẫn được lưu trên thiết bị": "Left the demo profile · data is still saved on this device",
	"Chưa xác thực ngôn ngữ bản địa": "Native language not verified",
	"Đã đổi mô phỏng Huy hiệu Tác giả.": "Author badge simulation changed.",
	"Đã đổi mô phỏng Huy hiệu Dịch giả.": "Translator badge simulation changed.",
	"Huy hiệu Độc giả theo lịch sử đọc của tài khoản.": "The reader badge follows this account's reading history.",
	"ĐÃ CẤP %d CẶP": "%d PAIRS ISSUED",
	"CHƯA CÓ CHỨNG CHỈ": "NO CERTIFICATE YET",
	"Chứng chỉ Dịch giả Ngôn ngữ": "Language Translator Certificate",
	"Áp dụng cho mọi kỳ thanh toán phí nền tảng.": "Applies to every platform-fee payout.",
	"Bài làm đã được phân ngẫu nhiên. Khi hội đồng đánh giá xong, quyền chấm phiên 3 ngày sẽ được mở nếu đạt.": "Your answers were assigned at random. When the council finishes reviewing, 3-day review access opens if you pass.",
	"Làm bài kiểm tra mẫu": "Take the sample test",
	"Mọi chứng chỉ đều miễn phí và không phát INK thưởng.": "Every certificate exam is free and never pays bonus INK.",
	"Trung tâm tố cáo": "Report center",
	"chờ %dh": "wait %dh",
	"THEO DÕI": "PROBATION",
	"TẠM ĐÌNH CHỈ": "SUSPENDED",
	"CHƯA THI": "NOT TAKEN",
	"Trust Score %d · Bài xác thực đã được hội đồng bản ngữ chốt. Danh tính người góp ý trong phiên tuyển dịch vẫn được ẩn.": "Trust Score %d · The native panel has finalized your verification. Reviewer identities stay hidden during translation recruitment.",
	"Xác thực để đủ điều kiện đặt cọc 1 INK/lượt đánh giá bản dịch. Lượt đạt chuẩn được chia quỹ thù lao 100 INK cộng 1 INK mỗi lượt đánh giá; đánh giá sơ sài hoặc không hợp tác sẽ mất cọc 1 INK.": "Verify to qualify for a 1 INK deposit per translation review. Valid reviews share a 100 INK pool plus 1 INK per review; careless reviews or non-cooperation forfeit the 1 INK deposit.",
	"Xác thực · %s": "Verification · %s",
	"Trạng thái: %s · Trust Score %d": "Status: %s · Trust Score %d",
	"Chưa xác thực": "Not verified",
	"Mỗi lượt đánh giá trong phiên mù 3 ngày cần cọc 1 INK. Lượt hợp lệ được chia đều quỹ thù lao 100 INK cộng 1 INK mỗi lượt đánh giá; danh tính các bên được giữ kín.": "Each review in the 3-day blind round needs a 1 INK deposit. Valid reviews share a 100 INK pool plus 1 INK per review; all identities stay hidden.",
	"Quyền đánh giá bản ngữ": "Native review rights",
	"Phiên đánh giá mù 10 ngày": "10-day blind review round",
	"Người dùng đã xác thực ngôn ngữ có thể nhận lượt đánh giá, cọc 1 INK mỗi lượt và được chia đều quỹ thù lao 100 INK cộng 1 INK mỗi lượt đánh giá khi nhận xét đạt chuẩn. Cọc 1 INK bị mất nếu bỏ lượt, đánh giá sơ sài hoặc không hợp tác.": "Users with a verified language can take reviews, deposit 1 INK per review, and share a 100 INK pool plus 1 INK per review when the review meets the standard. The 1 INK deposit is lost for skipped, careless or uncooperative reviews.",
	"Bài kiểm tra trong bản demo được gửi đến nhóm đánh giá chéo mô phỏng. Danh tính ứng viên và người góp ý luôn được ẩn trong phiên mù.": "In this demo the test goes to a simulated cross-review group. Candidate and reviewer identities always stay hidden in the blind round.",
	"Bài kiểm tra · %s": "Test · %s",
	"Bài kiểm tra cho ngôn ngữ này chưa sẵn sàng.": "The test for this language is not ready yet.",
	"Chọn cách hiểu tự nhiên nhất. Bài làm được gửi tới hội đồng ngẫu nhiên cùng ngôn ngữ; đây là luồng demo.": "Choose the most natural reading. Your answers go to a random panel in the same language; this is a demo flow.",
	"Gửi bài xác thực": "Submit verification",
	"Kiểm duyệt viên & uy tín": "Moderator & trust",
	"Mở Trung tâm tố cáo": "Open report center",
	"Vai %s · chỉ độc giả thuần túy được kiểm duyệt và xét cấp.": "Role %s · only pure readers can moderate and be ranked.",
	"Cấp bậc": "Tier",
	"Ngôn ngữ": "Languages",
	"Điểm cao nhất": "Best score",
	"Đang dừng nhận ca mới.": "New cases are paused.",
	"Thi lại sau %s": "Retake after %s",
	"lần trượt gần nhất": "latest failed attempt",
	"Mở bài đánh giá": "Open assessment",
	"%s · bài 10 câu, 40/35/25, 3 cổng bắt buộc; bậc thẩm định không phát INK thưởng.": "%s · 10 questions, 40/35/25, 3 mandatory gates; assessment tiers never pay INK rewards.",
	"Độ chính xác": "Accuracy",
	"Ca đã chấm": "Cases reviewed",
	"Đúng hạn": "On time",
	"Mở Đánh giá ngôn ngữ": "Open language assessment",
	"CHỨNG CHỈ HIỆU LỰC": "VALID CERTIFICATES",
	"Mọi kỳ thi đều miễn phí và không phát INK thưởng.": "Every exam is free and never pays INK rewards.",
	"Chọn kỳ thi để mở": "Pick an exam to open",
	"Chọn loại thông báo bạn muốn nhận trên thiết bị này.": "Choose which notifications you want on this device.",
	"Ví & bảo mật": "Wallet & security",
	"Kết nối ví, KYC, phiên đăng nhập": "Wallet connection, KYC, sign-in session",
	"Giới thiệu bạn đọc": "Reader referral",
	"Nhận 5% phí từ mỗi người được mời": "Earn 5% of fees from each invitee",
	"Quyền riêng tư on-chain": "On-chain privacy",
	"Điều gì công khai trên Polygon": "What is public on Polygon",
	"Điều khoản & bản quyền": "Terms & copyright",
	"Quy tắc nội dung và chống sao chép": "Content rules and anti-copy",
	"Trợ giúp & phản hồi": "Help & feedback",
	"Câu hỏi thường gặp, liên hệ": "FAQ and contact",
	"Mời bạn, nhận 5% phí": "Invite readers, earn 5% of fees",
	"Mỗi người đọc mới tham gia qua mã của bạn, bạn nhận 5% phí nền tảng bằng INK mỗi kỳ.": "For every new reader who joins with your code, you earn 5% of platform fees in INK each period.",
	"MÃ CỦA BẠN": "YOUR CODE",
	"12 người đã tham gia · +240 XP": "12 people joined · +240 XP",
	"Sao chép mã": "Copy code",
	"Đã sao chép mã giới thiệu": "Referral code copied",
	"Chỉ những gì cần cho minh bạch tài sản mới được ghi lên Polygon. Nội dung đọc và bản thảo luôn ở chế độ riêng tư.": "Only what asset transparency requires is written to Polygon. Reading content and manuscripts always stay private.",
	"Công khai trên chuỗi": "Public on chain",
	"Địa chỉ ví và chữ ký giao dịch": "Wallet address and transaction signatures",
	"Dấu thời gian bản quyền của tác phẩm": "Work copyright timestamps",
	"Lịch sử nạp, quy đổi và rút Pi": "Pi deposit, conversion and withdrawal history",
	"Riêng tư": "Private",
	"Lịch sử đọc, ghi chú và bookmark": "Reading history, notes and bookmarks",
	"Bản thảo chưa xuất bản": "Unpublished manuscripts",
	"Email, số điện thoại và thông tin KYC": "Email, phone number and KYC details",
	"Bạn có thể ngắt kết nối ví bất cứ lúc nào trong mục Ví & bảo mật.": "You can disconnect your wallet anytime in Wallet & security.",
	"INK dùng để làm gì?": "What is INK for?",
	"INK là đơn vị tiền tệ duy nhất trong ứng dụng: mở khóa chương, tip, stake và ký quỹ tác phẩm.": "INK is the only currency in the app: chapter unlocks, tips, stake and work escrow.",
	"Nạp và rút thế nào?": "How do deposits and withdrawals work?",
	"Bạn nạp Pi ở cổng nạp, hệ thống ghi có INK theo tỷ giá 1 Pi = 100 INK. Quy đổi INK về Pi rồi rút về ví Pi đã liên kết.": "Deposit Pi at the deposit gateway; the system credits INK at 1 Pi = 100 INK. Convert INK back to Pi and withdraw to your linked Pi wallet.",
	"Vì sao cần KYC?": "Why is KYC required?",
	"KYC giúp chi trả doanh thu và chống gian lận bản quyền. Thông tin KYC không được ghi lên chuỗi.": "KYC enables revenue payouts and prevents copyright fraud. KYC details are never written on chain.",
	"Muốn làm dịch giả?": "Want to become a translator?",
	"Mở mục Dịch giả trong Hồ sơ, chọn ngôn ngữ và gửi bản dịch mẫu. Hồ sơ được duyệt trong 48 giờ.": "Open the translator certificate section in your profile, pick languages and submit a sample translation. Applications are reviewed within 48 hours.",
	"Gửi phản hồi": "Send feedback",
	"Cảm ơn bạn · đội ngũ sẽ phản hồi qua email": "Thank you · the team will reply by email",
	"Tôn trọng quyền tác giả": "Respect authors' rights",
	"Chỉ đăng nội dung bạn sở hữu hoặc được cấp quyền. Bản dịch cần ghi nhận nguồn và tuân thủ thỏa thuận với tác giả gốc; không sao chép hay phát tán bản thảo chưa công bố.": "Publish only content you own or are licensed to use. Translations must credit the source and follow the original author's agreement; never copy or leak unpublished manuscripts.",
	"Watermark và ghi chú chống sao chép hỗ trợ nhắc nhở, không thay thế biện pháp bảo vệ bản quyền. Ví Pi ↔ INK và các giao dịch trong bản dựng này là dữ liệu mô phỏng trên thiết bị.": "Watermarks and anti-copy notes are reminders, not a substitute for copyright protection. The Pi ↔ INK wallet and transactions in this build are simulated on this device.",
	"Tên hiển thị cần ít nhất 2 ký tự.": "Display name needs at least 2 characters.",
	"Tên hiển thị đã tồn tại. Hãy chọn tên khác.": "That display name already exists. Please choose another one.",
	"Bật thông báo": "Turn on notifications",
	"Khác": "Other",
	"Lý do khác": "Other reason",
	"Lý do khác (tự nhập)": "Other (self-written)",
	"Nhập lý do tố cáo tự chọn ít nhất 8 ký tự.": "Enter a custom report reason of at least 8 characters.",
	"Nhập lý do tố cáo tự chọn ít nhất 8 ký tự để hội đồng đối chiếu.": "Enter a custom report reason of at least 8 characters for the panel to review.",
	"Xem chi tiết": "View details",
	"Ngôn ngữ giao diện": "Interface language",
	"Tìm ngôn ngữ": "Search languages",
	"Ngôn ngữ phổ biến": "Popular languages",
	"Mười hai ngôn ngữ phổ biến chuyển giao diện ngay lập tức.": "Twelve popular languages switch the interface instantly.",
	"Bản dịch đầy đủ": "Full translation",
	"Ngôn ngữ khác trên thế giới": "Other world languages",
	"Tìm theo mã ISO, tên tiếng Anh hoặc tên bản ngữ. Những giao diện này được dịch bằng AI.": "Search by ISO code, English name or native name. These interfaces are AI-translated.",
	"%d ngôn ngữ trên thế giới": "%d world languages",
	"Không tìm thấy ngôn ngữ phù hợp.": "No matching language found.",
	"Bản dịch AI": "AI translation",
	"Đang chọn": "Selected",
	"Giao diện này đang dùng bản dịch AI. Một số thuật ngữ có thể khác bản tiếng Anh.": "This interface uses an AI translation. Some terms may differ from the English version.",
	"Chuyển sang tiếng Anh (en)": "Switch to English (en)",
	"Cảnh báo bản dịch AI": "AI translation warning",
	"Giao diện dịch bằng AI": "AI-translated interface",
	"Bản dịch sang ngôn ngữ này sử dụng AI nên có thể không quá chính xác ở một số thuật ngữ hoặc câu lệnh. Nếu muốn trải nghiệm đầy đủ và chuẩn xác hơn, bạn có thể chuyển sang phiên bản tiếng Anh (English).": "This language is translated with AI, so some terms or instructions may be imprecise. For the complete, accurate experience you can switch to the English version.",
	"Lựa chọn này chỉ đổi nhãn giao diện và điều hướng.": "This choice only changes interface labels and navigation.",
	"Dùng bản dịch AI": "Use the AI translation",
	"Đóng": "Close"
}


## Từ điển tiếng Anh cho phần khung ứng dụng và các màn dùng chung: thanh điều
## hướng, Khám phá, Ví (tài sản, trung tâm kiếm INK, lịch sử biến động).
## Khóa là chuỗi gốc tiếng Việt; khóa thiếu rơi về nguyên văn tiếng Việt.
const EN_MORE := {
	"Khám phá": "Explore",
	"Tủ sách": "Library",
	"Sáng tác": "Studio",
	"Ví": "Wallet",
	"Hồ sơ": "Profile",
	"ĐỌC · VIẾT · SỞ HỮU": "READ · WRITE · OWN",
	"Mở Ví InkBay · 100 INK = 1 Pi": "Open the InkBay wallet · 100 INK = 1 Pi",
	"INK KHẢ DỤNG": "INK AVAILABLE",
	"Thông báo": "Notifications",
	"Chưa có thông báo phù hợp với cài đặt của bạn.": "No notifications match your settings yet.",
	"Xin chào, %s": "Hello, %s",
	"Hôm nay bạn muốn đọc bộ truyện nào?": "What do you want to read today?",
	"Tìm tên truyện hoặc tác giả…": "Search a story or author…",
	"Tất cả": "All",
	"Tất cả thể loại": "All genres",
	"NGÔN NGỮ BẢN DỊCH": "TRANSLATION LANGUAGE",
	"Tất cả ngôn ngữ": "All languages",
	"Xóa lọc": "Clear filters",
	"Bảng stake ›": "Stake board ›",
	"Đọc nhiều nhất": "Most read",
	"Khám phá & Đề cử": "Discover & Featured",
	"%d truyện · đang lọc": "%d stories · filtered",
	"%d truyện phù hợp": "%d matching stories",
	"Chưa có truyện khớp bộ lọc để xếp Top Stake.": "No story matches the filter, so there is no Top Stake ranking.",
	"Chưa có lượt đọc hợp lệ khớp bộ lọc.": "No valid reads match the filter yet.",
	"Không có truyện phù hợp": "No matching stories",
	"Chưa có truyện khớp bộ lọc hiện tại.": "No story matches the current filter.",
	"Không tìm thấy truyện khớp “%s”.": "No story matches “%s”.",
	"Chưa có truyện nào có bản dịch %s (%s) khớp bộ lọc hiện tại.": "No story has a %s (%s) edition matching the current filter.",
	"Chọn ngôn ngữ khác": "Pick another language",
	"Xóa bộ lọc": "Clear filters",
	"Tua ngày để kiểm tra hết kỳ stake và hoàn 100% INK gốc. Không phát sinh lãi hay INK thưởng.": "Jump ahead to test stake maturity and the 100% principal refund. No interest, no bonus INK.",
	"+1 ngày": "+1 day",
	"+7 ngày": "+7 days",
	"+30 ngày": "+30 days",
	"PHÂN QUYỀN": "PERMISSIONS",
	"Đổi tài khoản để kiểm tra quyền stake và rào chắn huy hiệu Tác giả / Dịch giả.": "Switch accounts to test stake rights and the Author / Translator badge gate.",
	"Lượt đọc & Đọc nhiều nhất": "Reads & Most read",
	"KHÔNG INK": "NO INK",
	"Tăng lượt đọc mô phỏng rồi xem Đọc nhiều nhất ngay dưới Top Stake cập nhật theo thời gian thực. Lượt đọc không phát sinh INK thưởng; cùng một người đọc lại cùng chương trong 2 phút chỉ tính 1 lượt.": "Add simulated reads and watch Most read (right below Top Stake) update live. Reads never mint INK; the same reader re-reading a chapter within 2 minutes counts once.",
	"Thử chống spam (2 lượt trùng)": "Test anti-spam (2 duplicate reads)",
	"Đang xem với vai trò %s · quyền stake được kiểm tra lại.": "Viewing as %s · stake rights are re-checked.",
	"Đã tua +%d ngày · hoàn %d vị thế, trả đủ INK gốc.": "Jumped +%d days · closed %d positions at full principal.",
	"Không tìm thấy truyện để mô phỏng.": "No story to simulate.",
	"Đã ghi +%s lượt đọc · %s · không phát sinh INK.": "Recorded +%s reads · %s · no INK minted.",
	"Chưa có truyện để thử chống spam.": "No story to test anti-spam.",
	"Chống spam: lần 1 được tính, lần 2 trong 2 phút bị bỏ qua · tổng %s lượt đọc.": "Anti-spam: the first read counts, the second within 2 minutes is ignored · %s reads total.",
	"Đã ghi 1 lượt đọc · chưa phát hiện lượt trùng.": "Recorded 1 read · no duplicate detected.",
	"Lượt đọc trùng trong 2 phút đã bị bỏ qua.": "The duplicate read within 2 minutes was ignored.",
	"Ví của tôi": "My wallet",
	"TỔNG TÀI SẢN · INK": "TOTAL ASSETS · INK",
	"Hiện số dư": "Show balance",
	"Ẩn số dư": "Hide balance",
	"≈ %s · số dư khả dụng + số dư bị khóa": "≈ %s · available plus locked balance",
	"SỐ DƯ KHẢ DỤNG": "AVAILABLE BALANCE",
	"≈ %s · rút được ngay": "≈ %s · withdrawable now",
	"＋  Nạp INK": "＋  Top up INK",
	"＋ Nạp INK": "＋ Top up INK",
	"↗  Rút Pi về ví của tôi": "↗  Withdraw Pi to my wallet",
	"KHÓA KIỂM DUYỆT": "REVIEW LOCK",
	"Xung đột lợi ích": "Conflict of interest",
	"Dòng tiền trong ví vẫn hoạt động bình thường: mở khóa bản dịch, hoàn cọc, chia quỹ.": "Wallet flows keep working normally: translation unlocks, deposit refunds and fund splits.",
	"DÙNG NGAY": "SPEND NOW",
	"Tip được cộng thẳng vào số dư khả dụng, không bị khóa 90 ngày và không phát sinh INK thưởng.": "Tips go straight to your available balance, are never locked for 90 days and mint no bonus INK.",
	"Doanh thu mở khóa bản dịch": "Translation unlock revenue",
	"KHÓA 90 NGÀY": "LOCKED 90 DAYS",
	"Doanh thu bản dịch bị khóa 90 ngày để rà soát tố cáo. Hết hạn sạch vi phạm mới chuyển sang khả dụng; nếu bị kết luận VI PHẠM, áp dụng Phương án A: hoàn INK cho độc giả đã trả tiền mở khóa.": "Translation revenue stays locked for 90 days while reports are reviewed. Clean revenue becomes available; if a VIOLATION is confirmed, Option A applies: refund INK to the readers who paid to unlock.",
	"Chưa có khoản doanh thu bản dịch nào.": "No translation revenue yet.",
	"Tác phẩm": "Work",
	"Đang khóa · còn %d ngày": "Locked · %d days left",
	"Đã đủ 90 ngày · sẵn sàng mở khóa": "90 days complete · ready to unlock",
	"%s · ngày mở khóa %s": "%s · unlocks %s",
	"Mở khóa": "Unlock",
	"Chốt VI PHẠM": "Confirm VIOLATION",
	"Phương án A · đã hoàn %s cho %d độc giả": "Option A · refunded %s to %d readers",
	"Đã chuyển vào số dư khả dụng · không khóa thêm.": "Moved to the available balance · no further lock.",
	"Ký quỹ tác phẩm": "Work escrow",
	"1.000 INK · 365 NGÀY": "1,000 INK · 365 DAYS",
	"Mỗi truyện đăng mới khóa 1.000 INK trong 365 ngày. Sạch vi phạm thì hoàn đủ; bị kết luận VI PHẠM thì tịch thu để chia 20% / 80%.": "Every new story locks 1,000 INK for 365 days. A clean record returns it in full; a confirmed VIOLATION forfeits it and splits 20% / 80%.",
	"Chưa có tác phẩm nào đang ký quỹ.": "No work is under escrow yet.",
	"Ký quỹ %s": "Escrow %s",
	"Đủ 365 ngày · có thể hoàn ký quỹ": "365 days complete · escrow can be refunded",
	"Còn %d ngày · mở khóa %s": "%d days left · unlocks %s",
	"Hoàn 1.000 INK về khả dụng": "Return 1,000 INK to available",
	"Cọc tố cáo": "Report deposit",
	"20 INK · 30 NGÀY": "20 INK · 30 DAYS",
	"Mỗi độc giả cọc 20 INK cho một lượt tố cáo. Gom trọn 30 ngày; hết cửa sổ nếu có từ 5 độc giả khác nhau trở lên thì mở phễu Trung tâm Tố cáo, chưa đủ thì hoàn 100% cọc.": "Each reader deposits 20 INK per report. Reports collect for the full 30 days; when the window closes, five or more different readers open the Report Center funnel, otherwise the full deposit is refunded.",
	"Không có vụ tố cáo nào trong cửa sổ gom.": "No report is inside the collection window.",
	"Nhóm lỗi: %s · cọc %s": "Issue type: %s · deposit %s",
	"%d/%d độc giả trong 30 ngày · còn %d ngày": "%d/%d readers in 30 days · %d days left",
	"Đủ 5/5 độc giả · hồ sơ đã lên Trung tâm Tố cáo, mở phễu 48 giờ": "5/5 readers reached · the case is in the Report Center, 48-hour funnel open",
	"Quá 30 ngày · đã hoàn 100% cọc 20 INK": "Past 30 days · the 20 INK deposit was fully refunded",
	"+1 độc giả tố cáo": "+1 reporting reader",
	"Cọc khiếu nại của tác giả": "Author appeal deposit",
	"Chưa có hồ sơ khiếu nại. Khi vòng Cấp 1 đạt >= 90% đồng thuận, tác giả nhận hồ sơ chi tiết và có thể đặt cọc 100 INK để xét lại.": "No appeal yet. When round 1 reaches at least 90% agreement the author receives the full case and may deposit 100 INK for a re-review.",
	"Đồng thuận vòng 1: %d%% · tuyến xét lại: %s": "Round 1 agreement: %d%% · re-review route: %s",
	"Cọc %s · ký quỹ tác phẩm %s": "Deposit %s · work escrow %s",
	"Lý do: %s": "Reason: %s",
	"Chấp nhận khiếu nại": "Accept the appeal",
	"Bác khiếu nại · VI PHẠM": "Deny the appeal · VIOLATION",
	"Kết luận KHÔNG VI PHẠM · đã hoàn 100 INK, ký quỹ 1.000 INK giữ nguyên chu kỳ 365 ngày.": "Verdict NO VIOLATION · 100 INK refunded, the 1,000 INK escrow keeps its 365-day cycle.",
	"Kết luận VI PHẠM · tịch thu 1.100 INK và chia theo bảng bên dưới.": "Verdict VIOLATION · 1,100 INK forfeited and split as shown below.",
	"Bảng chia quỹ 1.100 INK · 20% / 80%": "1,100 INK split · 20% / 80%",
	"Tổng quỹ tịch thu · %s": "Forfeited pool · %s",
	"20%% tố cáo đúng: %s  ·  80%% kiểm duyệt viên: %s": "20%% valid reports: %s  ·  80%% moderators: %s",
	"NGƯỜI TỐ CÁO ĐÚNG": "VALID REPORTERS",
	"HOÀN CỌC": "DEPOSIT REFUND",
	"KIỂM DUYỆT VIÊN · MÃ ẨN DANH": "MODERATORS · ANONYMOUS ID",
	"Tổng chia tố cáo %s · tổng chia kiểm duyệt %s · hoàn cọc tố cáo %s · hoàn cọc kiểm duyệt %s. Không có INK nào được in thêm.": "Reports paid %s · moderators paid %s · report deposits refunded %s · moderator deposits refunded %s. No INK is minted.",
	"HOÀN 100% GỐC": "100% PRINCIPAL RETURNED",
	"Stake chỉ để ủng hộ tác phẩm hợp lệ, không có lãi và không tạo INK mới. Không thể tự stake truyện do chính bạn làm tác giả.": "Stake only supports valid works; there is no interest and no new INK. You cannot stake a story you authored.",
	"ĐANG STAKE": "STAKED",
	"%s · còn %d ngày · kết thúc %s": "%s · %d days left · ends %s",
	"Rút & hoàn 100% gốc": "Withdraw & return 100% principal",
	"Không có vị thế stake đang mở.": "No open stake position.",
	"Giao dịch": "Transactions",
	"Tua 30 ngày": "Jump 30 days",
	"Tua 90 ngày": "Jump 90 days",
	"Chốt VI PHẠM bản dịch": "Confirm translation VIOLATION",
	"Khiếu nại thất bại · chia 1.100": "Failed appeal · 1,100 split",
	"Hoàn stake 100% gốc": "Stake returned at 100% principal",
	"Dòng tiền & cọc": "Flows & deposits",
	"Tip dùng ngay, doanh thu bản dịch khóa 90 ngày, Phương án A khi vi phạm, chia 20% / 80% và stake hoàn 100% gốc.": "Tips spend instantly, translation revenue locks 90 days, Option A applies on violations, splits run 20% / 80% and stakes return 100% principal.",
	"Đặt lại kịch bản ví mẫu": "Reset the demo wallet scenario",
	"Không còn vụ nào đang gom tố cáo dưới 5 độc giả.": "No case is still collecting reports below 5 readers.",
	"Không còn khoản doanh thu bản dịch nào đang khóa để chốt vi phạm.": "No translation revenue is still locked for a violation verdict.",
	"Hãy đặt lại kịch bản ví mẫu để có hồ sơ khiếu nại đang chờ.": "Reset the demo wallet scenario to get a pending appeal.",
	"Đã hoàn 100%% gốc %s từ các vị thế stake.": "Returned 100%% principal %s from stake positions.",
	"Tip cộng thẳng vào số dư khả dụng để dùng ngay, không qua chu kỳ khóa 90 ngày.": "Tips land in the available balance for instant use, outside the 90-day lock.",
	"Tip cộng ngay vào số dư INK khi xác nhận.": "Tips credit your INK balance as soon as they are confirmed.",
	"Không thể nhận Tip.": "Cannot accept the tip.",
	"Chọn tác phẩm hợp lệ để ủng hộ. Hết kỳ hoặc rút hợp lệ được hoàn 100% INK gốc; không có lãi, không tự stake truyện của chính bạn.": "Pick a valid work to support. At maturity, or on a valid withdrawal, you get 100% of the INK principal back; no interest, and never your own story.",
	"Kỳ stake mẫu: 30 ngày · hoàn đúng số gốc khi kết thúc.": "Demo stake term: 30 days · full principal returned at the end.",
	"Xác nhận stake": "Confirm stake",
	"Không thể stake.": "Cannot stake.",
	"Nạp & các khoản cọc": "Top-up & deposits",
	"Mọi khoản cọc đều khóa từ số dư khả dụng và được hoàn theo đúng quy định. Không có khoản nào tự sinh INK.": "Every deposit locks from the available balance and is refunded by the rules. No deposit mints INK.",
	"1.000 INK · 365 ngày": "1,000 INK · 365 days",
	"Hoàn đủ nếu sạch vi phạm, tịch thu nếu VI PHẠM.": "Refunded in full when clean, forfeited on a VIOLATION.",
	"20 INK · 30 ngày": "20 INK · 30 days",
	"Hết cửa sổ 30 ngày có từ 5 độc giả thì mở phễu; chưa đủ hoàn 100%.": "Five readers when the 30-day window closes open the funnel; otherwise 100% is refunded.",
	"Thắng hoàn 100 INK; thua tịch thu cùng 1.000 INK ký quỹ.": "Winning refunds 100 INK; losing forfeits it with the 1,000 INK escrow.",
	"Tùy chọn": "Optional",
	"Hoàn 100% gốc khi hết kỳ hoặc rút hợp lệ.": "100% principal back at maturity or on a valid withdrawal.",
	"Cọc kiểm duyệt nhỏ": "Small review deposit",
	"Hoàn khi chấm đúng; mất khi chấm sai.": "Refunded for a correct verdict; lost for a wrong one.",
	"Số dư khả dụng: %s": "Available balance: %s",
	"Không tìm thấy khoản doanh thu bản dịch.": "Translation revenue entry not found.",
	"Chốt VI PHẠM · Phương án A": "Confirm VIOLATION · Option A",
	"Doanh thu %s đang khóa sẽ không chuyển sang khả dụng. Toàn bộ được hoàn lại cho độc giả đã trả tiền mở khóa, theo tỷ lệ số tiền họ đã trả.": "The locked revenue %s will not become available. It is refunded to the readers who paid to unlock, in proportion to what they paid.",
	"Độc giả nhận hoàn": "Readers refunded",
	"Độc giả": "Reader",
	"đã trả %s → hoàn %s": "paid %s → refunded %s",
	"Tổng hoàn: %s · không in thêm INK.": "Total refunded: %s · no INK minted.",
	"Xác nhận vi phạm & hoàn độc giả": "Confirm violation & refund readers",
	"Không thể chốt vi phạm.": "Cannot confirm the violation.",
	"Đã cập nhật ví.": "Wallet updated.",
	"Nạp INK": "Top up INK",
	"Pi chỉ dùng ở cổng thanh toán bên ngoài. Khi giao dịch Pi hoàn tất, nền tảng quy đổi đúng số Pi đã trả thành INK và ghi có vào ví của bạn theo tỷ giá 1 Pi = 100 INK.": "Pi is only used at the external payment gateway. When a Pi payment completes, the platform converts exactly the Pi paid into INK credited to your wallet at 1 Pi = 100 INK.",
	"Tỷ giá nạp": "Top-up rate",
	"Số Pi thanh toán": "Pi paid",
	"Ví dụ: 1": "Example: 1",
	"INK nhận được": "INK credited",
	"Nhập số Pi đã thanh toán để xem số INK sẽ được ghi có.": "Enter the Pi you paid to preview the INK credited.",
	"Xác nhận đã thanh toán · Nạp INK": "Confirm payment · Top up INK",
	"Thanh toán %s Pi → ghi có đúng %s INK. Giao dịch chỉ hoàn tất khi cổng Pi xác nhận.": "Pay %s Pi → exactly %s INK credited. The transaction completes only after the Pi gateway confirms.",
	"Không thể nạp INK.": "Cannot top up INK.",
	"Giao dịch Pi hoàn tất · đã nạp %s INK": "Pi payment complete · %s INK credited",
	"Quy đổi INK": "Convert INK",
	"Đổi INK trong ví sang Pi để rút về ví liên kết. Đây là chiều quy đổi duy nhất ngoài cổng nạp; INK vẫn là đơn vị tiền tệ của ứng dụng.": "Convert wallet INK to Pi for withdrawal to your linked wallet. This is the only conversion outside the top-up gateway; INK remains the app currency.",
	"Số INK muốn đổi": "INK to convert",
	"Ví dụ: 500": "Example: 500",
	"Pi nhận được": "Pi received",
	"Xác nhận quy đổi": "Confirm conversion",
	"Tối đa": "Max",
	"Không thể hoàn tất quy đổi.": "Cannot complete the conversion.",
	"Lịch sử biến động INK": "INK activity history",
	"Nạp & rút Pi, tác phẩm & stake, dịch thuật, đánh giá & khiếu nại. Mọi khoản đều là INK thật, không có INK thưởng ảo.": "Pi top-ups and withdrawals, works & stake, translation, reviews & appeals. Every entry is real INK, never fake bonus INK.",
	"Chưa có biến động INK": "No INK activity yet",
	"Chưa có biến động INK thuộc nguồn này. Nạp/rút Pi hoặc tham gia tác phẩm, dịch thuật, đánh giá để bắt đầu ghi nhận.": "No INK activity from this source yet. Top up or withdraw Pi, or join a work, translation or review to start the record.",
	"Thu gọn": "Collapse",
	"Xem tất cả %d khoản": "See all %d entries",
	"Biến động INK": "INK activity",
	"Dành cho tác giả": "For authors",
	"Dành cho dịch giả và độc giả": "For translators and readers"
}


## Từ điển tiếng Anh cho màn Ví: thẻ số dư, khoản khóa, chi tiết biến động và
## các câu có số liệu (dịch mẫu trước rồi mới ghép số qua AppLanguage.tf()).
const EN_WALLET := {
	"Nạp & Rút Pi": "Pi deposits & withdrawals",
	"Nạp": "Top up",
	"Rút": "Withdraw",
	"Tác phẩm & Stake": "Works & staking",
	"Dịch thuật": "Translation",
	"Đánh giá & Khiếu nại": "Reviews & disputes",
	"SỐ DƯ BỊ KHÓA · KHÔNG THỂ RÚT": "LOCKED BALANCE · NOT WITHDRAWABLE",
	"Số dư khóa": "Locked balance",
	"Chi tiết số dư khóa": "Locked balance details",
	"Chi tiết số dư bị khóa": "Locked balance details",
	"Không có khoản nào đang khóa.": "No locked funds.",
	"Không có khoản nào đang khóa. Toàn bộ INK của bạn đang ở số dư khả dụng.": "No locked funds. All your INK is available.",
	"Tỷ giá cố định 100 INK = 1 Pi. Khoản khóa chỉ chuyển sang số dư khả dụng khi đủ điều kiện mở khóa.": "Fixed rate 100 INK = 1 Pi. Locked funds move to your available balance only once their unlock conditions are met.",
	"Khoản khóa chỉ chuyển sang số dư khả dụng khi đủ điều kiện mở khóa.": "Locked funds move to your available balance only once their unlock conditions are met.",
	"Tổng số dư bị khóa: %s INK. Đây là các khoản đang bị giữ, không thể rút; từng dòng dưới đây cộng lại khớp đúng tổng này.": "Total locked balance: %s INK. These funds are held and cannot be withdrawn; the rows below add up to exactly this total.",
	"Tổng số dư bị khóa": "Total locked balance",
	"Khoản khóa": "Locked funds",
	"Dự kiến mở khóa: sau 90 ngày kể từ ngày ký quỹ": "Unlocks 90 days after the deposit",
	"Chi tiết biến động INK": "INK transaction details",
	"Mã giao dịch": "Transaction ID",
	"Nguồn biến động": "Source",
	"Thời điểm": "Time",
	"Mốc thời hạn": "Deadline",
	"Tác động lên INK khả dụng": "Effect on available INK",
	"Tác động lên INK đang bị khóa": "Effect on locked INK",
	"Quy đổi tham chiếu": "Reference rate",
	"Giá trị quy đổi": "Converted value",
	"Mọi khoản khóa, hoàn và chia thưởng đều lấy từ INK thật đã có; hệ thống không in thêm INK ảo ở bất kỳ bước nào.": "Locks, refunds and reward splits all draw from real INK already held; the system never mints bonus INK at any step.",
	"Tác phẩm liên quan": "Related work",
	"Chương / bản dịch": "Chapter / translation",
	"Ngôn ngữ bản dịch": "Translation language",
	"Nội dung tố cáo": "Report content",
	"Pi đã nạp": "Pi deposited",
	"Lệnh rút Pi": "Pi withdrawal order",
	"Pi quy đổi · 100 INK = 1 Pi": "Converted Pi · 100 INK = 1 Pi",
	"Phiếu ẩn danh": "Anonymous ballot",
	"Đã ghi nhận": "Recorded",
	"Không có vị thế stake nào đang mở.": "No open staking positions.",
	"Tip trực tiếp": "Direct tip",
	"Nhận Tip trực tiếp": "Receive a direct tip",
	"Cọc khiếu nại": "Appeal deposit",
	"5 INK / phiếu": "5 INK / ballot",
	"INK là đơn vị duy nhất, quy đổi 100 INK = 1 Pi; doanh thu chỉ đến từ lượt mở khóa thật, không in thêm.": "INK is the only unit, converted at 100 INK = 1 Pi; revenue comes only from real unlocks and is never minted.",
	"Bản dịch bị tố cáo có quyền Khiếu nại ngay với cọc 100 INK; thắng hoàn đủ 100 INK, thua giữ nguyên không hoàn.": "A reported translation may appeal at once with a 100 INK deposit; winning refunds the full 100 INK, losing forfeits it.",
	"≈ %s · số dư khả dụng + số dư bị khóa": "≈ %s · available + locked balance",
	"≈ %s · rút được ngay": "≈ %s · withdrawable now",
	"≈ %s · tỷ giá 100 INK = 1 Pi": "≈ %s · fixed rate 100 INK = 1 Pi",
	"%d biến động · %s": "%d entries · %s",
	"%d khoản đang khóa · chạm Xem chi tiết để xem từng khoản.": "%d locked items · tap View details for each one.",
	"Tổng số dư bị khóa: %s INK ≈ %s. Đây là các khoản đang bị giữ, không thể rút; từng dòng dưới đây cộng lại khớp đúng tổng này.": "Total locked balance: %s INK ≈ %s. These amounts are held and cannot be withdrawn; the rows below add up to exactly this total.",
	"Tạo: %s": "Created: %s",
	"Dự kiến mở khóa: %s · còn %d ngày": "Unlocks: %s · %d days left",
	"Điều kiện mở khóa: %s": "Unlock condition: %s",
	"INK khả dụng: %s · Hạn mức còn %s Pi hôm nay": "Available INK: %s · %s Pi left today",
	"Tỷ giá 1 Pi = %s INK · phí mô phỏng 0%%": "Rate 1 Pi = %s INK · simulated fee 0%%",
	"Đổi %s INK → %s Pi · quỹ Pi đối ứng còn %s Pi.": "Convert %s INK → %s Pi · %s Pi left in the matching fund.",
	"Đã đổi %s INK → %s Pi": "Converted %s INK → %s Pi",
	"Tip %s INK · cộng ngay khi xác nhận.": "Tip %s INK · credited as soon as you confirm."
}


## Từ điển tiếng Anh cho khối "Kiếm INK" trong Ví: 4 trung tâm và điều kiện vào.
const EN_GATEWAY := {
	"Nguyên tắc": "Principles",
	"Chức năng": "Features",
	"Phúc lợi": "Benefits",
	"Tỷ giá cố định 100 INK = 1 Pi. Mọi khoản cọc, hoàn cọc và doanh thu đều là INK thật đã có; hệ thống không in thêm INK thưởng ảo.": "A fixed rate of 100 INK = 1 Pi. Every deposit, refund and payout is INK that already exists; the system never mints fake bonus INK.",
	"CẦN CHỨNG CHỈ DỊCH GIẢ ACTIVE ĐÚNG NGÔN NGỮ ĐÍCH": "AN ACTIVE TRANSLATOR CERTIFICATE IN THE TARGET LANGUAGE IS REQUIRED",
	"Bạn cần có Chứng chỉ Dịch giả ACTIVE trước khi vào trung tâm. Khi ứng tuyển, chứng chỉ còn phải khớp ngôn ngữ đích. Dùng nút bên dưới để thi chứng chỉ.": "You need an ACTIVE Translator certificate before entering the center. When you apply, it must also match the target language. Use the button below to take the exam.",
	"ĐANG CÓ HUY HIỆU TÁC GIẢ / DỊCH GIẢ": "AUTHOR / TRANSLATOR BADGE ACTIVE",
	"Rào chắn: chỉ người không mang huy hiệu Tác giả và không mang huy hiệu Dịch giả (!hasAuthorBadge && !hasTranslatorBadge) mới được kiểm duyệt hoặc đánh giá.": "Gate: only people with neither the Author nor the Translator badge (!hasAuthorBadge && !hasTranslatorBadge) may moderate or review.",
	"Thi Chứng chỉ Dịch giả": "Take the Translator certificate",
	"Đã rõ": "Got it",
	"Trung tâm sáng tác": "Creator Center",
	"Trung tâm dịch giả": "Translator Center",
	"Trung tâm dịch thuật": "Translation Center",
	"ĐANG ĐÓNG": "CLOSED",
	"Trung tâm đánh giá": "Review Center",
	"Điều kiện vào trung tâm": "Entry requirements",
	"Thi chứng chỉ": "Take the exam",
	"Xem chứng chỉ trong Hồ sơ": "See certificates in Profile",
	"Đã hiểu": "Understood",
	"Bạn cần hoàn thành Chứng chỉ Dịch giả và có ít nhất một cặp ngôn ngữ ACTIVE mới có thể vào Trung tâm dịch giả.": "Finish the Translator certificate with at least one ACTIVE language pair to enter the Translator Center.",
	"Bạn cần hoàn thành Chứng chỉ Dịch giả và có ít nhất một cặp ngôn ngữ ACTIVE mới có thể vào Trung tâm dịch thuật.": "Finish the Translator certificate with at least one ACTIVE language pair to enter the Translation Center.",
	"Trung tâm dịch thuật (cần chứng chỉ ACTIVE)": "Translation Center (ACTIVE certificate required)",
	"Huy hiệu Dịch giả: mở Trung tâm dịch thuật, nhận dự án và doanh thu khóa 90 ngày; khóa kiểm duyệt và thẩm định chéo.": "Translator badge: opens the Translation Center, takes projects and 90-day locked revenue; locks moderation and cross-review.",
	"200 INK giữ trong hàng chờ 30 ngày; không được chọn thì hoàn đủ.": "200 INK is held in the 30-day queue and refunded in full if not chosen.",
	"Chứng chỉ Kiểm duyệt đang bị đình chỉ. Bạn cần chờ chứng chỉ được phục hồi mới có thể vào Trung tâm tố cáo.": "Your Moderator certificate is suspended. Wait until it is restored to enter the Report Center.",
	"Bạn cần hoàn thành Chứng chỉ Kiểm duyệt mới có thể vào Trung tâm tố cáo. Mở Hồ sơ → Chứng chỉ của tôi để xem điều kiện và đăng ký thi.": "Finish the Moderator certificate to enter the Report Center. Open Profile → My certificates to see the requirements and register for the exam.",
	"Bạn cần hoàn thành Chứng chỉ Đánh giá mới có thể vào Trung tâm đánh giá. Mở Hồ sơ → Chứng chỉ của tôi để xem và hoàn thành điều kiện.": "Finish the Reviewer certificate to enter the Review Center. Open Profile → My certificates to see and complete the requirements.",
	"Trở thành tác giả": "Become an author",
	"Trở thành dịch giả": "Become a translator",
	"Trở thành người kiểm duyệt": "Become a moderator",
	"Trở thành người đánh giá": "Become a reviewer",
	"Trở thành đại sứ": "Become an ambassador",
	"Trung tâm giới thiệu": "Referral Center",
	"%d NGƯỜI ĐƯỢC MỜI": "%d INVITEES",
	"MỜI NGAY": "INVITE NOW",
	"Chia sẻ mã mời và nhận 1% hoa hồng từ lượt mở khóa chương trả phí của người được mời.": "Share your invite code and earn 1% commission on your invitees' paid chapter unlocks.",
	"Mã %s · %d người được mời · %s INK khả dụng · %s INK đang rà soát": "Code %s · %d invitees · %s INK available · %s INK under review",
	"Đại sứ chia sẻ mã mời cho độc giả mới; 1% hoa hồng trích từ phí nền tảng và được rà soát 90 ngày.": "Ambassadors share invite codes with new readers; the 1% commission comes from the platform fee and is reviewed for 90 days.",
	"Mỗi tài khoản liên kết đúng một mã mời và không thể tự mời chính mình.": "Each account links exactly one invite code and cannot invite itself.",
	"1% hoa hồng chỉ tính trên lượt mở khóa chương trả phí bằng INK khả dụng của người được mời, trích từ 10% phí nền tảng.": "The 1% commission applies only to paid chapter unlocks your invitees buy with available INK, taken from the 10% platform fee.",
	"Hoa hồng rà soát 90 ngày trước khi thành INK khả dụng; tác phẩm vi phạm bị hoàn tiền 100% và hoa hồng tương ứng bị thu hồi.": "Commission is reviewed for 90 days before it becomes available INK; works found in violation are refunded 100% and their commission is clawed back.",
	"Không áp dụng cho tip, cọc hay stake; hệ thống không in thêm INK và không có thưởng ảo.": "It does not apply to tips, deposits or stakes; the system never mints INK or pays fake bonuses.",
	"Mã mời dùng trong ứng dụng: người mới nhập mã ở Hồ sơ để liên kết một lần.": "The invite code works in the app: a new reader enters it in Profile to link once.",
	"Trung tâm giới thiệu: sao chép mã cá nhân và chia sẻ cho người mới.": "Referral Center: copy your personal code and share it with new readers.",
	"Theo dõi số người được mời và hoa hồng khả dụng, đang rà soát, đã thu hồi.": "Track your invitees and commission that is available, under review or clawed back.",
	"Xem lịch sử từng lượt mở khóa tạo hoa hồng.": "See the history of every unlock that produced commission.",
	"Nhận 1% giá mở khóa từ mỗi chương trả phí của người được mời.": "Earn 1% of the unlock price on every paid chapter your invitees open.",
	"Hoa hồng chuyển sang INK khả dụng sau 90 ngày rà soát.": "Commission becomes available INK after the 90-day review.",
	"Không giới hạn số người mời; mỗi người chỉ liên kết một mã.": "Invite as many people as you like; each person links one code.",
	"ĐANG MỞ": "OPEN",
	"Chưa đăng ký": "Not registered",
	"ĐÃ CÓ CHỨNG CHỈ ĐÁNH GIÁ": "REVIEWER CERTIFICATE ACTIVE",
	"CẦN CHỨNG CHỈ ĐÁNH GIÁ": "REVIEWER CERTIFICATE REQUIRED",
	"chưa có": "none",
	"Quản lý bản dịch cho truyện của mình và điều phối dịch giả.": "Manage translations for your stories and coordinate translators.",
	"Ký quỹ 365 ngày %s INK · %d tác phẩm · %d hồ sơ cần xử lý": "365-day escrow %s INK · %d works · %d applications to handle",
	"Đăng truyện, giữ ký quỹ 1.000 INK / 365 ngày và quản lý bản dịch cho chính tác phẩm của bạn.": "Publish stories, hold a 1,000 INK / 365-day escrow and manage translations of your own work.",
	"Mỗi tác phẩm ký quỹ 1.000 INK trong 365 ngày; sạch vi phạm hoàn đủ, vi phạm thì tịch thu.": "Each work holds a 1,000 INK escrow for 365 days; refunded in full when clean, forfeited on a violation.",
	"Mỗi ngôn ngữ chỉ chốt tối đa 1 dịch giả cho tác phẩm; duyệt hàng chờ 30 ngày với cọc 200 INK của dịch giả.": "One translator per language per work; the 30-day waitlist runs on a 200 INK translator deposit.",
	"Kết quả đánh giá cũ được giữ nguyên khi duyệt; quá 30 ngày chưa chọn thì hệ thống tự động hoàn đủ 200 INK.": "Earlier review results stay when approving; if nothing is chosen within 30 days the 200 INK is refunded in full.",
	"Hết hàng chờ phải đăng tin tuyển mới kèm bài test: NOVEL dùng bài test chữ, COMIC cần 10 ảnh đạt chuẩn kích thước ảnh.": "When the waitlist ends you must open a new listing with a test: NOVEL uses a text test, COMIC needs 10 images at the required size.",
	"Quản lý bản dịch cho truyện của mình: duyệt hàng chờ, chốt dịch giả và theo dõi tiến độ từng ngôn ngữ.": "Manage translations of your stories: approve the waitlist, pick translators and follow each language.",
	"Đăng bài test thử thách NOVEL hoặc 10 ảnh COMIC đạt chuẩn kích thước ảnh khi mở tin tuyển mới.": "Post a NOVEL challenge test or 10 COMIC images at the required size when opening a new listing.",
	"Xem xét chấm dứt hợp đồng nếu bản dịch bị tố cáo vi phạm dịch máy / sơ sài / lệch nghĩa.": "Consider ending the contract if a translation is reported for machine translation, carelessness or meaning drift.",
	"Nhận 90% INK mở khóa chương bản gốc, nền tảng 10%.": "Keep 90% of the INK unlocked for original chapters, the platform 10%.",
	"Tự chốt tỷ lệ chia bản dịch khi tuyển (ví dụ 60% tác giả / 30% dịch giả, nền tảng 10%).": "Set the translation split when hiring (for example 60% author / 30% translator, 10% platform).",
	"Hoàn đủ 1.000 INK ký quỹ khi hết 365 ngày mà không vi phạm.": "The 1,000 INK escrow returns in full after 365 clean days.",
	"Xem bảng tin tuyển chung, ứng tuyển và theo dõi tiến độ, doanh thu.": "Browse the shared job board, apply and follow progress and earnings.",
	"%s · %d cặp đạt · %d bản dịch chạy · cọc 200 INK": "%s · %d pairs passed · %d active translations · 200 INK deposit",
	"Cần Chứng chỉ Dịch giả ACTIVE để vào trung tâm và đúng ngôn ngữ đích để ứng tuyển.": "An ACTIVE Translator certificate opens the center, and the right target language lets you apply.",
	"Cần ít nhất một Chứng chỉ Dịch giả ACTIVE để vào trung tâm; chứng chỉ phải khớp ngôn ngữ đích khi ứng tuyển.": "At least one ACTIVE Translator certificate opens the center; it must match the target language when you apply.",
	"Đã có chứng chỉ ACTIVE — kể cả khi đang mang hasAuthorBadge — vẫn đặt cọc 200 INK vào hàng chờ 30 ngày để nhận dịch truyện của tác giả khác.": "With an ACTIVE certificate — even while holding hasAuthorBadge — you still deposit 200 INK into the 30-day waitlist to translate another author's story.",
	"Cấm tuyệt đối tự dịch truyện của chính mình; hệ thống chặn ở mọi bước ứng tuyển và ký hợp đồng.": "Translating your own story is never allowed; the system blocks it at every application and contract step.",
	"Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng; quy đổi 100 INK = 1 Pi, không in thêm INK ảo.": "Translation revenue locks for 90 days for quality review; conversion stays 100 INK = 1 Pi and no fake INK is minted.",
	"Xem bảng tin tuyển chung của các tác giả và ứng tuyển kèm bài test thử thách.": "Browse every author's job board and apply with a challenge test.",
	"Đặt cọc 200 INK vào hàng chờ 30 ngày; quá hạn chưa được chọn thì hoàn đủ 200 INK về INK khả dụng.": "Deposit 200 INK into the 30-day waitlist; if you are not chosen the 200 INK returns to your available balance.",
	"Nộp bản dịch theo chương, theo dõi tiến độ và doanh thu đang khóa 90 ngày.": "Submit translations chapter by chapter and track progress plus the 90-day locked revenue.",
	"Gửi khiếu nại với cọc 100 INK khi bản dịch bị tố cáo.": "File an appeal with a 100 INK deposit when a translation is reported.",
	"Nhận phần INK mở khóa chương bản dịch theo tỷ lệ tác giả chốt (ví dụ 30% khi chia 60/30).": "Earn the INK from translation unlocks at the author's agreed share (for example 30% of a 60/30 split).",
	"Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng.": "Translation revenue locks for 90 days for quality review.",
	"Tip trực tiếp từ độc giả vào ví dùng ngay; mọi khoản quy đổi theo 100 INK = 1 Pi.": "Reader tips land in your wallet for instant use; everything converts at 100 INK = 1 Pi.",
	"Xử lý tố cáo, phễu 48 giờ và xét khiếu nại đúng ngôn ngữ bản địa.": "Handle reports, the 48-hour funnel and appeals in your native language.",
	"Ngôn ngữ bản địa: %s · Chứng chỉ kiểm duyệt: %s · thi trượt khóa 72 giờ": "Native language: %s · Moderator certificate: %s · a failed exam locks for 72 hours",
	"Kiểm duyệt viên giữ cho kết luận công bằng: chỉ độc giả thuần tuý, đúng ngôn ngữ và không thiên vị.": "Moderators keep verdicts fair: pure readers only, the right language and no bias.",
	"Rào chắn bắt buộc: !hasAuthorBadge && !hasTranslatorBadge — đang mang huy hiệu Tác giả hoặc Dịch giả thì không được kiểm duyệt.": "Mandatory gate: !hasAuthorBadge && !hasTranslatorBadge — holding the Author or Translator badge blocks moderating.",
	"Phải có chứng chỉ ngôn ngữ bản địa trước, rồi mới thi chứng chỉ kiểm duyệt.": "You need the native language certificate first, then the moderator certificate exam.",
	"Chỉ nhận ca đúng ngôn ngữ bản địa đã đạt và đúng thể loại truyện; phiếu kiểm duyệt ẩn danh.": "Only cases in your passed native language and genre; every verdict is anonymous.",
	"Bài thi 45% quy chuẩn và lỗi bản dịch / 30% phễu tố cáo / 25% đạo đức; đạt từ 80/100 và đúng 100% câu bắt buộc.": "Exam 45% standards and translation errors / 30% report funnel / 25% ethics; pass from 80/100 with 100% of required answers.",
	"Không bỏ phiếu cho vụ mình tố cáo; mọi phiếu hiển thị bằng mã ẩn danh.": "Never vote on a case you reported; every vote shows an anonymous ID.",
	"Trung tâm Tố cáo: phễu 48 giờ, cần tối thiểu 10 phiếu, ngưỡng đồng thuận từ 90% ở Cấp 1.": "Report Center: a 48-hour funnel, at least 10 votes and a 90% round-1 agreement threshold.",
	"Xét khiếu nại cọc 100 INK ở Cấp 2–3, hoặc 50% Cấp 1 ngẫu nhiên.": "Review appeals with a 100 INK deposit at tier 2–3, or 50% of a random tier 1.",
	"Nhận ca đúng ngôn ngữ bản địa đã đạt và đúng thể loại truyện.": "Cases come in your passed native language and genre.",
	"Chia 80% quỹ 1.100 INK theo trọng số Cấp 1 / 2 / 3 (1.0x / 1.25x / 1.5x) và hoàn cọc kiểm duyệt.": "Split 80% of the 1,100 INK pool by tier weight (1.0x / 1.25x / 1.5x) and refund review deposits.",
	"Không phát INK thưởng khi thi đỗ; thu nhập chỉ đến từ vụ việc thật.": "Passing an exam pays no bonus INK; income only comes from real cases.",
	"Thi trượt khóa thi lại 72 giờ; bị đình chỉ khi vi phạm quy tắc kiểm duyệt.": "A failed exam locks retakes for 72 hours; breaking moderation rules suspends you.",
	"Chấm bản dịch đúng ngôn ngữ bản địa đã đạt và góp ý độ sát nghĩa.": "Score translations in your passed native language and comment on fidelity.",
	"Ngôn ngữ bản địa: %s · Trust Score %d/%d · cọc 2 INK mỗi lượt": "Native language: %s · Trust Score %d/%d · 2 INK deposit per review",
	"Người đánh giá giúp tác giả biết bản dịch có sát nghĩa, tự nhiên và đúng sắc thái hay không.": "Reviewers tell authors whether a translation is faithful, natural and in the right tone.",
	"Rào chắn bắt buộc: !hasAuthorBadge && !hasTranslatorBadge — đang mang huy hiệu Tác giả hoặc Dịch giả thì không được đánh giá.": "Mandatory gate: !hasAuthorBadge && !hasTranslatorBadge — holding the Author or Translator badge blocks reviewing.",
	"Cần Chứng chỉ Đánh giá và chứng chỉ ngôn ngữ bản địa; chỉ chấm bản dịch đúng ngôn ngữ mình đã đạt.": "You need the Reviewer certificate and the native language certificate; you only score translations in the language you passed.",
	"Cọc 2 INK mỗi lượt đánh giá; phiếu và danh tính người góp ý được ẩn.": "A 2 INK deposit per review; votes and reviewer identities stay hidden.",
	"Đánh giá theo độ sát nghĩa, tính tự nhiên và sắc thái thể loại, không chấm cảm tính.": "Review fidelity, naturalness and genre tone, never personal taste.",
	"Trung tâm Đánh giá: chấm phiên kiểm duyệt mù 10 ngày của ứng viên.": "Review Center: score an applicant's 10-day blind moderation round.",
	"Góp ý bản dịch và xác nhận chất lượng theo từng ngôn ngữ.": "Comment on translations and confirm quality per language.",
	"Theo dõi Trust Score, số ca đã chấm và lịch sử đánh giá.": "Track your Trust Score, reviewed cases and review history.",
	"Chia quỹ phiên (200 INK cọc ứng viên cộng 2 INK mỗi lượt) theo trọng số tầng: Tầng 1 · 1000‰, Tầng 2 · 1500‰.": "Share the session pool (200 INK candidate deposit plus 2 INK per review) by reviewer tier weight: Tier 1 · 1000‰, Tier 2 · 1500‰.",
	"Trust Score tăng khi chấm đúng và đúng hạn; ưu tiên nhận ca đúng ngôn ngữ.": "Your Trust Score rises with correct, on-time reviews; cases come in your language first.",
	"Không in thêm INK; thu nhập lấy từ cọc và quỹ phiên thật.": "No INK is minted; income comes from deposits and real round funds.",
	"ĐÃ CẤP %d CẶP": "%d LANGUAGE PAIRS GRANTED",
	"Bản dịch AI": "AI translation",
	"Kiếm INK": "Earn INK",
	"Tất cả nguồn INK": "All INK sources",
	"Đã chuyển": "Transferred",
	"Hoàn tất": "Completed",
	"Đã tịch thu": "Forfeited",
	"Đang ký quỹ": "In escrow",
	"Đang stake": "Staking",
	"Bậc 1": "Tier 1",
	"Bậc 2": "Tier 2",
	"Bậc 3": "Tier 3",
	"Cọc ứng tuyển · chờ tác giả": "Application deposit · awaiting author"
}


const EN_INVITE := {
	"Mã mời": "Invite code",
	"Mã mời chưa sẵn sàng.": "Invite code is not ready yet.",
	"1 LẦN DUY NHẤT": "ONE TIME ONLY",
	"ĐÃ LIÊN KẾT": "LINKED",
	"Nhập mã mời của người đã giới thiệu bạn. Mỗi tài khoản chỉ liên kết một mã duy nhất và không thể tự mời chính mình.": "Enter the invite code of the person who referred you. Each account links exactly one code and cannot invite itself.",
	"Ví dụ: INK-READER": "Example: INK-READER",
	"Áp dụng": "Apply",
	"Hoa hồng 1% chỉ tính trên lượt mở khóa chương trả phí của người được mời, trích từ phí nền tảng. Không áp dụng cho tip, cọc hay stake.": "The 1% commission counts only on paid chapter unlocks by your invitee and is taken from the platform fee. Tips, deposits and stakes are excluded.",
	"MÃ ĐÃ LIÊN KẾT": "LINKED CODE",
	"Người mời": "Inviter",
	"Mã mời đã khóa vì mỗi tài khoản chỉ liên kết một lần.": "The invite code is locked because each account links only once.",
	"Xem hoa hồng trong Ví": "View commission in Wallet",
	"Mã mời đã khóa. Hoa hồng 1% và lịch sử lượt mở khóa của người được mời nằm ở Ví → Kiếm INK.": "The invite code is locked. The 1% commission and your invitees' unlock history are in Wallet → Earn INK.",
	"MÃ MỜI · HOA HỒNG 1%": "INVITE CODE · 1% COMMISSION",
	"KHÉP KÍN": "CLOSED LOOP",
	"Mã mời cá nhân": "Personal invite code",
	"Chia sẻ mã này để người mới liên kết ở Hồ sơ.": "Share this code so new readers can link it in Profile.",
	"NGƯỜI ĐƯỢC MỜI": "INVITEES",
	"tài khoản hợp lệ": "valid accounts",
	"KHẢ DỤNG": "AVAILABLE",
	"RÀ SOÁT 90 NGÀY": "90-DAY REVIEW",
	"ĐÃ THU HỒI": "CLAWED BACK",
	"LỊCH SỬ HOA HỒNG": "COMMISSION HISTORY",
	"Chưa có hoa hồng. Khi người bạn mời mở khóa một chương trả phí, 1% giá mở khóa sẽ xuất hiện ở đây và được rà soát 90 ngày.": "No commission yet. When your invitee unlocks a paid chapter, 1% of the unlock price appears here and goes through a 90-day review.",
	"Xem tất cả %d giao dịch": "View all %d transactions",
	"1% được trích từ 10% phí nền tảng khi người được mời mở khóa chương trả phí bằng INK khả dụng; không áp dụng cho tip, cọc hay stake. Tác phẩm vi phạm bị hoàn tiền 100% và hoa hồng tương ứng bị thu hồi.": "1% comes out of the 10% platform fee when an invitee unlocks a paid chapter with available INK; tips, deposits and stakes are excluded. A violating work is refunded 100% and the matching commission is clawed back.",
	"giá %s INK": "price %s INK",
	"RÀ SOÁT": "REVIEW",
	"THU HỒI": "CLAWED BACK",
	"Đã sao chép mã mời": "Invite code copied",
	"Lịch sử hoa hồng mã mời": "Invite commission history",
	"Tổng hoa hồng 1% đã nhận: %s INK": "1% commission received: %s INK",
	"Đang rà soát: %s INK · Đã thu hồi: %s INK": "Under review: %s INK · Clawed back: %s INK",
	"Chưa có giao dịch mở khóa nào từ người được mời.": "No unlock transaction from your invitees yet.",
	"Giá mở khóa %s INK · hoa hồng 1%": "Unlock price %s INK · 1% commission",
	"Thống kê hoa hồng": "Commission statistics",
	"HOA HỒNG 1% KHẢ DỤNG": "1% COMMISSION AVAILABLE",
	"Đang rà soát 90 ngày trước khi thành INK khả dụng: %s": "Under 90-day review before it becomes available INK: %s",
	"Giá mở khóa": "Unlock price",
	"Hoa hồng 1%": "1% commission",
	"Ngày ghi nhận": "Recorded",
	"Mở khóa sau rà soát": "Release after review",
	"Bạn cần đăng nhập tài khoản INKBAY trước khi liên kết mã mời.": "Sign in to your INKBAY account before linking an invite code.",
	"Tài khoản đã liên kết mã mời %s và không thể đổi.": "This account already linked invite code %s and cannot change it.",
	"Hãy nhập mã mời trước khi áp dụng.": "Enter an invite code before applying.",
	"Mã mời không tồn tại. Kiểm tra lại mã và thử lại.": "This invite code does not exist. Check the code and try again.",
	"Không thể tự mời chính mình. Hãy nhập mã của người khác.": "You cannot invite yourself. Enter someone else's code.",
	"Không thể liên kết: mã này thuộc tài khoản đang được bạn giới thiệu.": "Cannot link: this code belongs to the account you are referring.",
	"Đã liên kết mã mời %s.": "Invite code %s linked."
}


## Tên người (độc giả, tác giả, dịch giả) không phải chuỗi giao diện: giữ
## nguyên ở mọi appLanguage để danh tính không bị dịch nghĩa ("Minh Anh" ->
## "Minh English") hay rơi dấu.
const PROPER_NAMES := []
static var _proper_names: Dictionary = {}
static var _proper_lower: Dictionary = {}
static var _code := DEFAULT_CODE
static var _requested := DEFAULT_CODE
static var _listeners: Array[Callable] = []
static var _en_all: Dictionary = {}
## Chỉ mục khóa không phân biệt hoa/thường: nhiều nhãn được in hoa tại chỗ
## (`title_text.to_upper()`), nếu tra đúng nguyên văn thì cả dòng rơi khỏi từ điển.
static var _ci_index: Dictionary = {}
## Chuỗi giao diện chưa có bản dịch, gom lại khi bật track_missing (dùng cho
## công cụ kiểm tra độ phủ, không ảnh hưởng lúc chạy bình thường).
static var debug_missing: Dictionary = {}
static var track_missing := false


static func normalize(value: String) -> String:
	var clean := value.strip_edges().to_lower()
	if clean.is_empty():
		return DEFAULT_CODE
	var canonical := World.canonicalize(clean)
	if canonical.is_empty():
		return DEFAULT_CODE
	return canonical


static func set_code(value: String) -> void:
	var next := normalize(value)
	if next == _requested and next == _code:
		return
	_requested = next
	_code = next
	_emit_changed()


static func code() -> String:
	return _code


## Trạng thái dịch của ngôn ngữ đang dùng: gói phổ biến (STANDARD) hay bản dịch
## AI cho ngôn ngữ ít phổ biến (AI_TRANSLATED).
static func tier() -> String:
	return "STANDARD" if UiWorld.is_pinned(_requested) else "AI_TRANSLATED"


static func is_ai_translated() -> bool:
	return tier() == "AI_TRANSLATED"


## Ngữ cảnh ngôn ngữ toàn ứng dụng: mọi màn hình đăng ký một listener và được
## dựng lại ngay khi appLanguage đổi (tương đương AppLanguageProvider bên React).
static func add_listener(listener: Callable) -> void:
	if not listener.is_valid() or _listeners.has(listener):
		return
	_listeners.append(listener)


static func remove_listener(listener: Callable) -> void:
	_listeners.erase(listener)


static func _emit_changed() -> void:
	for listener in _listeners.duplicate():
		if listener.is_valid():
			listener.call()
		else:
			_listeners.erase(listener)


static func requested_code() -> String:
	return _requested


## Lưới an toàn: một số màn hình gán thẳng `.text =` mà quên đi qua `t()`, nên
## sau khi dựng xong cây giao diện ta duyệt Label/Nút và dịch tại chỗ. Chuỗi nào
## không có trong từ điển (tên truyện, tên người, nội dung truyện) được trả lại
## nguyên vẹn, nên lưới này chỉ lấp chỗ sót chứ không sửa dữ liệu người dùng.
static func localize_tree(root: Node) -> void:
	if root == null or _code == "vi":
		return
	_localize_tree_node(root)


static func _localize_tree_node(node: Node) -> void:
	if node is Label or node is BaseButton or node is RichTextLabel:
		var current := str(node.get("text"))
		if not current.is_empty():
			var translated := t(current)
			if not translated.is_empty() and translated != current:
				node.set("text", translated)
	if node is OptionButton:
		# Ô chọn (ngôn ngữ, bộ lọc, chương) dựng danh sách mục một lần lúc build,
		# nên phải dịch từng mục chứ không chỉ nhãn đang chọn.
		var option := node as OptionButton
		for index in range(option.item_count):
			var item_text := option.get_item_text(index)
			if item_text.is_empty():
				continue
			var item_localized := t(item_text)
			if not item_localized.is_empty() and item_localized != item_text:
				option.set_item_text(index, item_localized)
	if node is LineEdit or node is TextEdit:
		# Chỉ dịch gợi ý trong ô nhập, không đụng nội dung người dùng đang gõ.
		var placeholder := str(node.get("placeholder_text"))
		if not placeholder.is_empty():
			var hint := t(placeholder)
			if not hint.is_empty() and hint != placeholder:
				node.set("placeholder_text", hint)
	for child in node.get_children():
		_localize_tree_node(child)


static func has_full_bundle() -> bool:
	return UiWorld.is_pinned(_requested)


static func is_english() -> bool:
	return _code == "en"


## Chọn nhãn giao diện ngắn gọn ở những chỗ chỉ có sẵn cặp vi/en: "vi" giữ
## nguyên, "en" dùng bản tiếng Anh đã duyệt, mọi ngôn ngữ khác đi qua glossary/AI
## của đúng mã được yêu cầu (không dựa vào ngôn ngữ đang chạy toàn cục).
static func label(ui: String, vi_text: String, en_text: String) -> String:
	var code := normalize(ui)
	if code == "vi" or vi_text == en_text:
		return vi_text
	if code == "en":
		return en_text
	var hit := UiTranslator.translate(vi_text, code, english_map())
	if hit.is_empty() or hit == vi_text:
		return en_text
	return _match_case(vi_text, hit)


static func english_map() -> Dictionary:
	if _en_all.is_empty():
		_en_all = EN.duplicate()
		for key in EN_MORE.keys():
			if not _en_all.has(key):
				_en_all[key] = EN_MORE[key]
		for key in EN_GATEWAY.keys():
			if not _en_all.has(key):
				_en_all[key] = EN_GATEWAY[key]
		for key in EN_WALLET.keys():
			if not _en_all.has(key):
				_en_all[key] = EN_WALLET[key]
		for key in EN_INVITE.keys():
			if not _en_all.has(key):
				_en_all[key] = EN_INVITE[key]
		for part in ExtraMap.parts():
			for key in (part as Dictionary).keys():
				if not _en_all.has(key):
					_en_all[key] = (part as Dictionary)[key]
	return _en_all


## Đăng ký thêm một tên người thật (hồ sơ, bút danh tác giả) để lớp dịch bỏ qua.
static func register_proper_name(value: String) -> void:
	if _proper_names.is_empty():
		for name in PROPER_NAMES:
			_proper_names[str(name)] = true
			_proper_lower[str(name).to_lower()] = true
	var clean := value.strip_edges()
	if not clean.is_empty():
		_proper_names[clean] = true
		_proper_lower[clean.to_lower()] = true


static func is_proper_name(value: String) -> bool:
	if _proper_names.is_empty():
		register_proper_name("")
	var clean := value.strip_edges()
	if _proper_names.has(clean):
		return true
	return _proper_lower.has(clean.to_lower())


static func t(vi_text: String) -> String:
	if vi_text.is_empty():
		return vi_text
	# Dòng gạch đầu dòng được ghép dấu "• " ngay trước khi dựng nhãn, nên dấu
	# phải giữ ngoài phép tra từ điển; nếu không cả câu dài sẽ rơi về bản gốc.
	for marker in ["• ", "· ", "- "]:
		if vi_text.begins_with(marker):
			var body := vi_text.substr(marker.length())
			if body.is_empty():
				return vi_text
			return marker + t(body)
	return _t_core(vi_text)


static func _t_core(vi_text: String) -> String:
	if vi_text.is_empty():
		return vi_text
	if _code == "vi":
		return vi_text
	if is_proper_name(vi_text):
		return vi_text
	var library_translation := LibraryLocales.translate(vi_text, _code)
	if not library_translation.is_empty():
		return library_translation
	var en := english_map()
	if not en.has(vi_text):
		var canonical := _ci_key(vi_text)
		if not canonical.is_empty() and canonical != vi_text:
			var cased := _t_core(canonical)
			if cased != canonical:
				return cased.to_upper() if _is_upper_text(vi_text) else cased
	if not en.has(vi_text):
		# Chuỗi đã được format trước khi tới đây ("Uy tín 12 · 3 truyện") không
		# khớp khóa mẫu, nên dò lại theo mẫu %s/%d của bộ từ điển rồi ghép số liệu.
		# Mẫu được thử TRƯỚC nhánh ghép tên riêng: nhãn "Tác giả · 1.240 chữ ·
		# khoảng 6 phút đọc" có tên riêng ở giữa, nếu ghép từng đoạn trước thì
		# phần đơn vị đếm sẽ sót tiếng Việt thay vì đi qua khóa mẫu đầy đủ.
		var hit := _match_template(vi_text)
		if not hit.is_empty():
			var key := str(hit.get("key", ""))
			var template := str(en.get(key, ""))
			if _code != "en":
				template = UiTranslator.translate(key, _code, en)
			if not template.is_empty():
				# Tham số chuỗi cũng có thể là tiếng Việt ("Nguồn: %s" với nguồn
				# "Chương 4 · bản dịch tiếng Anh"), nên dịch tham số trước khi ghép;
				# tên truyện/tên riêng đi qua t() sẽ được giữ nguyên.
				var template_args: Array = []
				for value in hit.get("args", []):
					if typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME:
						var raw_arg := str(value)
						var mapped_arg := t(raw_arg)
						template_args.append(mapped_arg if not mapped_arg.is_empty() else raw_arg)
					else:
						template_args.append(value)
				var formatted := _format_like(template, template_args)
				# Tham số truyền vào mẫu có thể vẫn là tiếng Việt ("Thuật ngữ Web3
				# trong truyện"), nên sau khi ghép vẫn phải dịch tiếp phần còn lại.
				if _has_vietnamese(formatted):
					var reseg := _translate_segments(formatted, en)
					if not reseg.is_empty():
						return reseg
					var reinline := _inline_localize(formatted, en)
					if reinline != formatted:
						return reinline
				return formatted
	# Nhãn ghép "phần giao diện · tên truyện/tác giả": dịch từng đoạn và giữ
	# nguyên tên riêng, không tra khóa ghép để bộ dịch không đụng vào tên riêng.
	if _has_proper_segment(vi_text):
		return _translate_composed(vi_text, en)
	if _code == "en":
		var english := str(en.get(vi_text, vi_text))
		if english == vi_text:
			var segmented_en := _translate_segments(vi_text, en)
			if not segmented_en.is_empty():
				return segmented_en
			var sentences_en := _translate_sentences(vi_text, en)
			if not sentences_en.is_empty():
				return sentences_en
			var inlined_en := _inline_localize(vi_text, en)
			if inlined_en != vi_text:
				return inlined_en
			if track_missing:
				debug_missing[vi_text] = int(debug_missing.get(vi_text, 0)) + 1
		return english
	var segmented := _translate_segments(vi_text, en)
	if not segmented.is_empty():
		return _match_case(vi_text, segmented)
	# Câu ghép nhiều câu ("Ký quỹ đã thu. Lưu chỉnh sửa không trừ thêm.") do
	# mã nguồn nối bằng ". ": tách từng câu, câu nào có khóa riêng thì dịch,
	# tránh trường hợp cả chuỗi rơi về tiếng Việt vì không khớp khóa ghép.
	var sentences := _translate_sentences(vi_text, en)
	if not sentences.is_empty():
		return _match_case(vi_text, sentences)
	# Ngôn ngữ khác tiếng Anh phải tra glossary trước khi thay từng cụm: câu đã có
	# bản dịch đầy đủ ("%d truyện phù hợp") không được bị ghép nửa Việt nửa bản địa.
	var result := UiTranslator.translate(vi_text, _code, en)
	if not result.is_empty() and result != vi_text:
		return _match_case(vi_text, result)
	var inlined := _inline_localize(vi_text, en)
	if inlined != vi_text and not _residual_vietnamese(inlined):
		return _match_case(vi_text, inlined)
	if track_missing and _residual_vietnamese(result):
		debug_missing[vi_text] = int(debug_missing.get(vi_text, 0)) + 1
	return result


## Google hạ chữ đầu của nhãn ngắn ("mis casos"), nên khi chuỗi gốc viết hoa thì
## bản dịch cũng phải viết hoa để nhãn tab và nút không bị lệch kiểu.
static func _match_case(source: String, result: String) -> String:
	if source.is_empty() or result.is_empty():
		return result
	if _is_upper_text(source) and not _is_upper_text(result):
		return result.to_upper()
	var source_first := source[0]
	var result_first := result[0]
	if source_first == source_first.to_upper() and source_first != source_first.to_lower() \
			and result_first == result_first.to_lower() and result_first != result_first.to_upper():
		return result_first.to_upper() + result.substr(1)
	return result


static func _is_upper_text(value: String) -> bool:
	return value == value.to_upper() and value != value.to_lower()


## Khóa gần đúng chỉ khác hoa/thường. Chỉ nhận khi duy nhất một khóa khớp để
## tránh hai nhãn khác nghĩa bị gộp.
static func _ci_key(value: String) -> String:
	if _ci_index.is_empty():
		var ambiguous := {}
		for key in english_map().keys():
			var lower := str(key).to_lower()
			if _ci_index.has(lower):
				ambiguous[lower] = true
			else:
				_ci_index[lower] = str(key)
		for lower in ambiguous.keys():
			_ci_index.erase(lower)
	return str(_ci_index.get(value.to_lower(), ""))


## Nhãn ghép kiểu "Hạ Vũ · Trinh Thám / Kinh Dị" hiếm khi nằm nguyên cụm trong
## từ điển. Tách theo " · " và " / ", dịch phần nào biết rồi ghép lại, nhờ thế
## thể loại đổi ngôn ngữ mà tên riêng của tác giả/tác phẩm vẫn giữ nguyên.
static func _translate_segments(vi_text: String, en: Dictionary) -> String:
	if vi_text.length() > 160 or not vi_text.contains(" · "):
		return ""
	var parts := vi_text.split(" · ")
	var changed := false
	var failed := false
	var out: Array = []
	for part in parts:
		# Tên tác giả / tên truyện nằm trong nhãn ghép phải giữ nguyên bản gốc,
		# kể cả khi từ điển có mục phiên âm cho riêng cái tên đó.
		if is_proper_name(str(part)):
			out.append(str(part))
			continue
		# Cả cụm có thể đã có khóa riêng ("Tiên Hiệp / Huyền Huyễn"), nên phải
		# tra nguyên cụm trước khi tách theo " / " — nếu không, nhãn ghép sẽ sót
		# tiếng Việt dù từng nửa đều dịch được.
		var whole := _lookup(str(part), en)
		if not whole.is_empty() and whole != str(part):
			changed = true
			out.append(whole)
			continue
		var sub_out: Array = []
		for piece in str(part).split(" / "):
			var unit := str(piece)
			if is_proper_name(unit):
				sub_out.append(unit)
				continue
			var translated := _translate_unit(unit, en)
			if translated.is_empty() and not unit.strip_edges().is_empty():
				failed = true
				break
			if translated != unit:
				changed = true
			sub_out.append(translated)
		if failed:
			break
		out.append(" / ".join(sub_out))
	if failed or not changed:
		return ""
	return " · ".join(out)


## Chuỗi do mã nguồn nối từ nhiều câu ("%s. %s") không có khóa trong từ điển.
## Tách tại ". " rồi dịch từng câu; chỉ nhận kết quả khi mọi câu đều dịch được,
## nếu còn câu tiếng Việt thì trả chuỗi rỗng để nhánh sau xử lý tiếp.
static func _translate_sentences(text: String, en: Dictionary) -> String:
	if text.length() > 420 or text.contains("\n") or not text.contains(". "):
		return ""
	var parts: Array = []
	var start := 0
	var index := 0
	while index < text.length() - 1:
		if text[index] == "." and text[index + 1] == " ":
			parts.append(text.substr(start, index - start + 1))
			start = index + 2
			index += 2
			continue
		index += 1
	if start >= text.length():
		return ""
	parts.append(text.substr(start))
	if parts.size() < 2:
		return ""
	var out: Array = []
	var changed := false
	for part in parts:
		var sentence := str(part)
		var translated := _t_core(sentence)
		# Nhiều nhãn trong từ điển không có dấu chấm cuối câu, nhưng mã nguồn
		# nối bằng "%s. %s" nên câu đầu tới đây kèm dấu chấm: thử lại khi bỏ dấu.
		if translated == sentence and sentence.ends_with("."):
			var bare := sentence.substr(0, sentence.length() - 1)
			var bare_hit := _t_core(bare)
			if not bare_hit.is_empty() and bare_hit != bare:
				translated = bare_hit if bare_hit.ends_with(".") else bare_hit + "."
		if translated == sentence:
			if _residual_vietnamese(sentence):
				return ""
		else:
			# Bản dịch nửa vời (còn tiếng Việt trong câu) không được ghép vào
			# câu ghép: thà để nguyên câu gốc còn hơn trộn hai ngôn ngữ.
			if _residual_vietnamese(translated):
				return ""
			changed = true
		out.append(translated.strip_edges())
	if not changed:
		return ""
	return " ".join(out)


static func _has_proper_segment(text: String) -> bool:
	if not text.contains(" · "):
		return false
	for part in text.split(" · "):
		if is_proper_name(str(part)):
			return true
	return false


## Nhãn ghép "phần giao diện · tên riêng": chỉ dịch phần giao diện, tên truyện và
## tên tác giả luôn giữ nguyên; đoạn chưa có khóa thì để nguyên thay vì làm hỏng nhãn.
static func _translate_composed(text: String, en: Dictionary) -> String:
	var out: Array = []
	for part in text.split(" · "):
		out.append(_translate_unit_soft(str(part), en))
	return " · ".join(out)


static func _translate_unit_soft(unit: String, en: Dictionary) -> String:
	if unit.is_empty() or is_proper_name(unit):
		return unit
	var word := _lookup(unit, en)
	if not word.is_empty():
		return word
	var hit := _match_template(unit)
	if not hit.is_empty():
		var key := str(hit.get("key", ""))
		var template := _lookup(key, en)
		if not template.is_empty():
			return _format_like(template, hit.get("args", []))
	if unit.contains(" / "):
		var pieces: Array = []
		for piece in unit.split(" / "):
			var one := _translate_unit(str(piece), en)
			if one.is_empty():
				return unit
			pieces.append(one)
		return " / ".join(pieces)
	# Đoạn ghép chưa có khóa riêng ("Độc giả Cấp 2") vẫn còn cụm ngắn đã dịch
	# sẵn, nên thay tại chỗ để nhãn quanh tên riêng không sót tiếng Việt.
	var inlined := _compose_inline(unit, en)
	if inlined != unit:
		return inlined
	return unit


static func _compose_inline(unit: String, en: Dictionary) -> String:
	var out := unit
	for phrase in INLINE_PHRASES:
		var word := str(phrase)
		var replacement := _lookup(word, en)
		if replacement.is_empty():
			continue
		if out.contains(word):
			out = _replace_standalone(out, word, replacement)
		# Đầu nhãn viết hoa ("Độc giả Cấp 2") phải khớp cả biến thể viết hoa.
		var capped := word.substr(0, 1).to_upper() + word.substr(1)
		if capped != word and out.contains(capped):
			var capped_hit := replacement.substr(0, 1).to_upper() + replacement.substr(1)
			out = _replace_standalone(out, capped, capped_hit)
	out = _localize_units(out, en)
	return out


## Cụm ngắn luôn xuất hiện lẫn trong câu ghép ở mã nguồn (tên ngôn ngữ, đơn vị
## đếm, nhãn trạng thái). Dịch từng cụm tại chỗ để câu ghép không còn sót
## tiếng Việt, và vẫn đi qua glossary nên 12 ngôn ngữ ưu tiên cũng đổi theo.
const INLINE_PHRASES := [
	"Tiếng Tây Ban Nha", "Ngôn ngữ Cơ bản", "ngôn ngữ bản địa", "Kiểm duyệt viên",
	"Đang gom tố cáo", "Không vi phạm", "Tây Ban Nha", "Tiếng Anh", "Tiếng Việt",
	"Tiếng Trung", "Tiếng Nhật", "Tiếng Hàn", "Tiếng Pháp", "Tiếng Thái",
	"Ca của tôi", "Tổng quan", "Thống kê", "Tác phẩm", "Dịch thuật", "Truyện chữ",
	"Truyện tranh", "Tự sáng tác", "Bìa mẫu", "Chưa thi", "vòng chính", "đã gia hạn",
	"gia hạn", "chờ tác giả", "Vi phạm", "Cấp 1", "Cấp 2", "Cấp 3", "độc giả",
	"Ngôn ngữ bản địa", "Bậc 1", "Bậc 2", "Bậc 3", "Bản dịch bị tố cáo chất lượng",
	"phiếu", "ký tự", "chương", "Chương", "truyện", "ảnh", "Việt", "Anh", "Trung",
	"Nhật", "Hàn", "Pháp", "Thái"
]

const VIETNAMESE_CHARS := "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđĐ"

const UNIT_WORDS := ["giờ", "phút", "ngày", "tuần", "truyện", "chương", "ký tự", "độc giả", "phiếu", "ảnh", "từ"]

static var _unit_patterns: Dictionary = {}


static func _inline_localize(text: String, en: Dictionary) -> String:
	if text.length() > 140 or text.contains("\n"):
		return text
	var out := text
	for phrase in INLINE_PHRASES:
		if out.contains(phrase):
			var replacement := _lookup(phrase, en)
			if not replacement.is_empty():
				out = _replace_standalone(out, str(phrase), replacement)
	out = _localize_relative(out)
	out = _localize_units(out, en)
	if _code == "en":
		out = _fix_english_plural(out)
	return out


## "2 ngày trước" -> "2 days ago". Chỉ khớp đúng cụm số + đơn vị + "trước", nên
## câu văn kiểu "trước khi xuất bản" không bị đụng tới.
static func _localize_relative(text: String) -> String:
	if not text.contains("trước"):
		return text
	var out := text
	for pair in [["ngày", "days"], ["giờ", "hours"], ["phút", "minutes"], ["tuần", "weeks"],
			["tháng", "months"], ["năm", "years"]]:
		var re := RegEx.new()
		if re.compile("(\\d[\\d.,]*)\\s?" + _escape_regex_all(str(pair[0])) + "\\s?trước") != OK:
			continue
		out = re.sub(out, "$1 " + str(pair[1]) + " ago", true)
	return out


static var _inline_phrase_patterns: Dictionary = {}


## Thay cụm theo ranh giới chữ: "Hàn" không được cắt vào giữa "Hành Động", còn
## tên riêng như "Ngọc Hân" vẫn giữ nguyên vì không khớp cụm nào.
static func _replace_standalone(text: String, phrase: String, replacement: String) -> String:
	var re: RegEx = _inline_phrase_patterns.get(phrase, null)
	if re == null:
		re = RegEx.new()
		# Ranh giới chỉ tính chữ/số Latin: tiếng Nhật/Trung không có dấu cách nên
		# "Vi phạmは…" vẫn phải thay được cụm "Vi phạm" đứng trước chữ Hán.
		var source := "(?<![A-Za-z0-9])" + _escape_regex_all(phrase) + "(?![A-Za-z0-9])"
		if re.compile(source) != OK:
			re = null
		_inline_phrase_patterns[phrase] = re
	if re == null:
		return text.replace(phrase, replacement)
	return re.sub(text, replacement.replace("$", "$$"), true)


## Chỉ đổi đơn vị đếm khi đứng ngay sau một con số ("14 giờ", "129 từ"), nên
## câu văn nội dung có chữ "chương" hay "từ" vẫn được giữ nguyên.
static func _localize_units(text: String, en: Dictionary) -> String:
	if not text.contains("0") and not text.contains("1") and not text.contains("2") and not text.contains("3") \
			and not text.contains("4") and not text.contains("5") and not text.contains("6") \
			and not text.contains("7") and not text.contains("8") and not text.contains("9"):
		return text
	var out := text
	for unit in UNIT_WORDS:
		var pattern := _unit_pattern(str(unit))
		if pattern == null:
			continue
		if pattern.search(out) == null:
			continue
		var replacement := _lookup(str(unit), en)
		if replacement.is_empty():
			continue
		out = pattern.sub(out, "$1 " + replacement, true)
	return out


static func _unit_pattern(unit: String) -> RegEx:
	if _unit_patterns.has(unit):
		return _unit_patterns[unit] as RegEx
	var re := RegEx.new()
	var source := "(\\d[\\d.,]*)\\s?" + _escape_regex_all(unit) + "(?![\\p{L}])"
	if re.compile(source) != OK:
		_unit_patterns[unit] = null
		return null
	_unit_patterns[unit] = re
	return re


static func _escape_regex_all(text: String) -> String:
	var out := ""
	for index in range(text.length()):
		out += _escape_regex(text[index])
	return out


## "1 days" -> "1 day" cho các đơn vị đếm tiếng Anh sau khi ghép cụm.
static func _fix_english_plural(text: String) -> String:
	var out := text
	for pair in [["days", "day"], ["hours", "hour"], ["minutes", "minute"], ["weeks", "week"],
			["stories", "story"], ["chapters", "chapter"], ["readers", "reader"],
			["votes", "vote"], ["characters", "character"], ["words", "word"], ["photos", "photo"]]:
		out = out.replace("1 " + str(pair[0]), "1 " + str(pair[1]))
	return out


static func _translate_unit(unit: String, en: Dictionary) -> String:
	if unit.is_empty():
		return unit
	# Cụm đã có khóa riêng phải thắng mẫu chung: "Truyện chữ" không được rơi vào
	# mẫu "Truyện %s" rồi ghép lại thành "Story chữ".
	var word := _lookup(unit, en)
	if not word.is_empty():
		return word
	var hit := _match_template(unit)
	if not hit.is_empty():
		var key := str(hit.get("key", ""))
		var template := _lookup(key, en)
		if not template.is_empty():
			return _format_like(template, hit.get("args", []))
	if _has_vietnamese(unit):
		return ""
	return unit


## Tra một khóa trong đúng ngôn ngữ đang hiển thị: tiếng Anh dùng bộ từ điển
## gốc, ngôn ngữ khác đi qua bộ dịch gói (glossary/cache) với fallback tiếng Anh.
static func _lookup(key: String, en: Dictionary) -> String:
	var english := str(en.get(key, ""))
	if _code == "en":
		return english
	var hit := UiTranslator.translate(key, _code, en)
	if hit == key or hit.is_empty():
		return english
	return hit


static func _has_vietnamese(text: String) -> bool:
	for index in range(text.length()):
		if VIETNAMESE_CHARS.contains(text[index]):
			return true
	return false


## Còn chữ Việt thật sự trong câu không tính tên riêng: nhãn kiểu
## "Leser Stufe 2 · Bảo Trân" vẫn là bản dịch hợp lệ.
static func _residual_vietnamese(text: String) -> bool:
	if not _has_vietnamese(text):
		return false
	if _proper_names.is_empty():
		register_proper_name("")
	var probe := text
	for name in _proper_names.keys():
		var raw := str(name)
		if probe.contains(raw):
			probe = probe.replace(raw, " ")
	return _has_vietnamese(probe)


## Dịch câu mẫu trước rồi mới ghép số liệu, để các dòng có %s/%d cũng đổi ngôn
## ngữ thay vì giữ nguyên tiếng Việt vì chuỗi đã được format.
static func tf(template: String, args: Array) -> String:
	# Tham số dạng chuỗi tiếng Việt ("Điều kiện mở khóa: %s") phải dịch trước khi
	# ghép, nếu không câu mẫu đổi ngôn ngữ nhưng phần nội dung vẫn là tiếng Việt.
	var localized: Array = []
	for value in args:
		if typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME:
			var raw := str(value)
			var mapped := t(raw)
			localized.append(mapped if not mapped.is_empty() else raw)
		else:
			localized.append(value)
	var out := _escape_stray_percent(t(template)) % localized
	if _code == "vi" or out.is_empty() or not _has_vietnamese(out):
		return out
	# Tham số truyền vào câu mẫu vẫn có thể là tiếng Việt ("Vi phạm", "Chương 8"),
	# nên sau khi ghép phải dịch nốt phần còn lại thay vì trả nguyên xi.
	var en := english_map()
	var segmented := _translate_segments(out, en)
	if not segmented.is_empty():
		return _match_case(out, segmented)
	var inlined := _inline_localize(out, en)
	if inlined != out:
		return _match_case(out, inlined)
	return out


## A Vietnamese source line may hold a literal % ("20% / 80%") while translations
## escape it as %%. Turn every % that is not a valid format spec into %% before
## joining, so no language raises "unsupported format character".
static func _escape_stray_percent(template: String) -> String:
	var out := ""
	var index := 0
	var length := template.length()
	while index < length:
		var ch := template[index]
		if ch != "%":
			out += ch
			index += 1
			continue
		if index + 1 < length:
			var next := template[index + 1]
			if next == "%":
				out += "%%"
				index += 2
				continue
			if next == "d" or next == "i" or next == "s" or next == "f" or next == "." or "0123456789".contains(next):
				out += ch
				index += 1
				continue
		out += "%%"
		index += 1
	return out


## Ghép số liệu vào câu mẫu đã dịch mà không phụ thuộc kiểu của từng tham số:
## %s nhận chuỗi, %d làm tròn về số nguyên, %f giữ mặc định, %% thành dấu %.
static func _format_like(template: String, args: Array) -> String:
	var out := ""
	var arg_index := 0
	var index := 0
	var length := template.length()
	while index < length:
		var ch := template[index]
		if ch != "%" or index + 1 >= length:
			out += ch
			index += 1
			continue
		var next := template[index + 1]
		if next == "%":
			out += "%"
			index += 2
			continue
		var spec_end := index + 1
		while spec_end < length and (template[spec_end] == "." or "0123456789".contains(template[spec_end])):
			spec_end += 1
		if spec_end >= length:
			out += ch
			index += 1
			continue
		var kind := template[spec_end]
		if arg_index >= args.size():
			out += template.substr(index, spec_end - index + 1)
			index = spec_end + 1
			continue
		var value: Variant = args[arg_index]
		arg_index += 1
		if kind == "d" or kind == "i":
			out += str(int(str(value).to_float()))
		elif kind == "f":
			out += str(value)
		else:
			out += str(value)
		index = spec_end + 1
	return out


static var _patterns: Array = []
static var _pattern_cache: Dictionary = {}


## Bảng mẫu dựng từ các khóa có %s/%d của bộ từ điển. Khóa dài (nhiều chữ cố
## định) được ưu tiên trước để câu cụ thể thắng câu chung.
static func _build_patterns() -> void:
	if not _patterns.is_empty():
		return
	var keys: Array = []
	for key in english_map().keys():
		if str(key).contains("%"):
			keys.append(str(key))
	keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for key in keys:
		var source := _pattern_source(key)
		if source.is_empty():
			continue
		var re := RegEx.new()
		if re.compile(source) != OK:
			continue
		_patterns.append({"re": re, "key": key})


static func _pattern_source(key: String) -> String:
	# Khóa mẫu trong mã nguồn thường có khoảng trắng ở đầu (" Còn %d ảnh khác
	# chưa đạt.") do được nối vào câu khác; khoảng trắng đó phải là tùy chọn,
	# nếu không câu đã tách sẽ không khớp mẫu và rơi về bản gốc.
	var clean := key.strip_edges()
	var out := "^\\s*"
	var literal := 0
	var index := 0
	var length := clean.length()
	while index < length:
		var ch := clean[index]
		if ch != "%" or index + 1 >= length:
			out += _escape_regex(ch)
			literal += 1
			index += 1
			continue
		var next := clean[index + 1]
		if next == "%":
			out += "%"
			literal += 1
			index += 2
			continue
		var spec_end := index + 1
		while spec_end < length and (clean[spec_end] == "." or "0123456789".contains(clean[spec_end])):
			spec_end += 1
		if spec_end >= length:
			out += "%"
			literal += 1
			index += 1
			continue
		match clean[spec_end]:
			"d", "i":
				out += "(-?[0-9][0-9.,]*)"
			"f":
				out += "(-?[0-9][0-9.,]*)"
			_:
				out += "(.+?)"
		index = spec_end + 1
	out += "\\s*$"
	return out if literal >= 4 else ""


static func _escape_regex(ch: String) -> String:
	return "\\" + ch if ".+*?^$()[]{}|\\".contains(ch) else ch


static func _match_template(formatted: String) -> Dictionary:
	if _pattern_cache.has(formatted):
		return _pattern_cache[formatted]
	_build_patterns()
	var result := {}
	var best_span := -1
	for entry in _patterns:
		var found := (entry["re"] as RegEx).search(formatted)
		if found == null:
			continue
		# Mẫu khớp dài nhất là mẫu cụ thể nhất: "…truyện phù hợp" phải thắng "…truyện".
		var span := found.get_string(0).length()
		if span <= best_span:
			continue
		best_span = span
		var args: Array = []
		for group in range(1, found.get_group_count() + 1):
			args.append(found.get_string(group))
		result = {"key": entry["key"], "args": args}
	_pattern_cache[formatted] = result
	return result
