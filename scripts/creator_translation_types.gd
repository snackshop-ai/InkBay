class_name CreatorTranslationTypes
extends RefCounted

## Kieu du lieu thuan cho man Dich thuat vai tro Tac gia (CreatorTranslationScreen):
## 3 tab Tin cua toi / Ung vien / To cao, bang mau ke thua dung token man Sang tac,
## dinh dang tien 100 INK = 1 Pi va nhan tieng Viet / tieng Anh.
## Khong doc/ghi ban luu, khong phat sinh INK va khong co audio.

const UI := preload("res://scripts/ui_kit.gd")

const TAB_MINE := "mine"
const TAB_APPLICANTS := "applicants"
const TAB_COMPLAINTS := "complaints"
const TAB_STATS := "stats"

const TABS := [
	{"key": TAB_MINE, "vi": "Tin của tôi", "en": "My listings"},
	{"key": TAB_APPLICANTS, "vi": "Ứng viên", "en": "Applicants"},
	{"key": TAB_COMPLAINTS, "vi": "Tố cáo", "en": "Reports"},
	{"key": TAB_STATS, "vi": "Thống kê", "en": "Statistics"}
]

# Nhãn 4 tab cho 12 ngôn ngữ phổ biến. Bốn nhãn này không có trong từ điển
# chung (chuỗi quá ngắn, dễ trùng nghĩa), nên giữ bảng riêng đủ 12 ngôn ngữ;
# ngôn ngữ ngoài danh sách vẫn rơi về glossary AI.
const TAB_TEXT := {
	"en": ["My listings", "Applicants", "Reports", "Statistics"],
	"vi": ["Tin của tôi", "Ứng viên", "Tố cáo", "Thống kê"],
	"es": ["Mis anuncios", "Candidatos", "Denuncias", "Estadísticas"],
	"fr": ["Mes annonces", "Candidats", "Signalements", "Statistiques"],
	"de": ["Meine Angebote", "Bewerber", "Meldungen", "Statistik"],
	"pt": ["Meus anúncios", "Candidatos", "Denúncias", "Estatísticas"],
	"ru": ["Мои объявления", "Кандидаты", "Жалобы", "Статистика"],
	"id": ["Iklan saya", "Pelamar", "Laporan", "Statistik"],
	"th": ["ประกาศของฉัน", "ผู้สมัคร", "รายงาน", "สถิติ"],
	"ja": ["自分の募集", "応募者", "通報", "統計"],
	"ko": ["내 모집", "지원자", "신고", "통계"],
	"zh": ["我的招募", "申请者", "举报", "统计"]
}

const INK_PER_PI := 100.0
const WAITLIST_DAYS := 30
const REVENUE_LOCK_DAYS := 90
const PLATFORM_PCT := 10.0
const MIN_TRANSLATOR_PCT := 10.0
const MAX_TRANSLATOR_PCT := 80.0
const FORMAT_NOVEL := "NOVEL"
const FORMAT_COMIC := "COMIC"

# Bang mau ke thua dung token man Sang tac / Trung tam Dich gia: giay am, muc dam,
# do son cho kicker/tab/CTA, vang anh kim chi cho tien/buoc tien do, the toi PINE.
const BG := UI.PAPER
const SURFACE := UI.SURFACE
const FIELD_BG := UI.PAPER_2
const PAPER_DEEP := UI.PAPER_DEEP
const LINE := UI.LINE
const LINE_STRONG := UI.LINE_STRONG
const TEXT := UI.INK
const MUTED_STRONG := UI.INK_2
const MUTED := UI.MUTED
const ACCENT := UI.ACCENT
const ACCENT_DARK := UI.ACCENT_DARK
const ACCENT_SOFT := UI.ACCENT_SOFT
const ON_ACCENT := UITokens.TEXT_ON_BRAND
const GOLD := UI.GOLD
const GOLD_ON_DARK := UI.GOLD_BRIGHT
const OK := UI.OK
const OK_SOFT := UI.OK_SOFT
const WARN_BG := UI.WARN_BG
const WARN_LINE := UI.WARN_LINE
const WARN_INK := UI.WARN_INK
const PINE := UI.PINE
const ON_DARK := UI.CREAM
const ON_DARK_MUTED := Color(0.96, 0.92, 0.85, 0.62)
const ON_DARK_SOFT := Color(1, 1, 1, 0.05)
const ON_DARK_LINE := Color(1, 1, 1, 0.1)

const LANGUAGE_LABELS := {
	"vi": ["Tiếng Việt", "Vietnamese"],
	"en": ["Tiếng Anh", "English"],
	"ja": ["Tiếng Nhật", "Japanese"],
	"ko": ["Tiếng Hàn", "Korean"],
	"zh": ["Tiếng Trung", "Chinese"],
	"fr": ["Tiếng Pháp", "French"],
	"es": ["Tiếng Tây Ban Nha", "Spanish"],
	"th": ["Tiếng Thái", "Thai"],
	"de": ["Tiếng Đức", "German"],
	"pt": ["Tiếng Bồ Đào Nha", "Portuguese"],
	"ru": ["Tiếng Nga", "Russian"],
	"id": ["Tiếng Indonesia", "Indonesian"],
	"hi": ["Tiếng Hindi", "Hindi"],
	"ar": ["Tiếng Ả Rập", "Arabic"],
	"it": ["Tiếng Ý", "Italian"],
	"tr": ["Tiếng Thổ Nhĩ Kỳ", "Turkish"],
	"nl": ["Tiếng Hà Lan", "Dutch"],
	"pl": ["Tiếng Ba Lan", "Polish"],
	"uk": ["Tiếng Ukraina", "Ukrainian"]
}

const GENRE_LABELS := {
	"Tiên Hiệp / Huyền Huyễn": "Cultivation / Fantasy",
	"Ngôn Tình / Lãng Mạn": "Romance",
	"Hành Động / Phiêu Lưu": "Action / Adventure",
	"Đô Thị / Đời Thường": "Urban / Slice of life",
	"Trinh Thám / Kinh Dị": "Mystery / Horror",
	"Khoa Huyễn / Hệ Thống": "Sci-fi / System",
	"Lịch Sử / Kiếm Hiệp": "Historical / Wuxia",
	"Hài Hước / Đời Vui": "Comedy / Lighthearted",
	"Văn học": "Literary"
}

const EN := {
	"‹ Quay lại": "‹ Back",
	"Thống kê": "Statistics",
	"Tổng hợp bản dịch, ứng viên và doanh thu của tác phẩm": "Translations, candidates and revenue for this work",
	"Bản dịch chính thức": "Official translations",
	"Ngôn ngữ đang tuyển": "Open languages",
	"Chưa có dịch giả chính thức": "No official translator yet",
	"Ứng viên trong danh sách chờ": "Waitlist candidates",
	"Kết quả đánh giá giữ 30 ngày": "Review results kept 30 days",
	"Màn hình chỉ tổng hợp số liệu của tác phẩm đang chọn; không in thêm INK.": "This screen only totals the selected work; no extra INK is minted.",
	"Dịch thuật Sáng tác": "Creator translation",
	"Dịch Thuật Sáng Tác": "Creator translation",
	"VAI TRÒ TÁC GIẢ · HÀNG CHỜ 30 NGÀY": "AUTHOR ROLE · 30-DAY WAITLIST",
	"Ngôn ngữ giao diện": "Interface language",
	"DỊCH THUẬT SÁNG TÁC": "CREATOR TRANSLATION",
	"Quản lý bản dịch & tuyển dịch giả": "Manage translations & translators",
	"Chọn dịch giả trực tiếp từ hàng chờ 30 ngày. Kết quả đánh giá trước đó được giữ nguyên, mỗi ngôn ngữ chỉ nhận 1 dịch giả.": "Pick a translator straight from the 30-day waitlist. Saved review scores stay; each language takes one translator.",
	"INK KHẢ DỤNG": "AVAILABLE INK",
	"INK ĐANG BỊ KHÓA": "LOCKED INK",
	"Trong INK đang bị khóa có %s INK ký quỹ tác phẩm và doanh thu bản dịch khóa 90 ngày — chỉ về INK khả dụng khi đủ 90 ngày.": "%s INK of the locked balance is story escrow and translation revenue locked for 90 days — it returns to available INK only after 90 days.",
	"＋ Đăng tin tuyển dịch giả mới": "＋ Post a translation call",
	"Tác phẩm đang quản lý": "Managed story",
	"%s · %s · Ngôn ngữ gốc: %s · %s · %s": "%s · %s · Original language: %s · %s · %s",
	"định dạng đã khóa sau xuất bản": "format locked after publishing",
	"Chưa có bản dịch": "No translation yet",
	"%d bản dịch": "%d translations",
	"Tự sáng tác": "Original creation",
	"Nguồn Web2": "Web2 source",
	"Chưa có tác phẩm để tuyển dịch giả": "No story to recruit translators yet",
	"Huy hiệu Tác giả tự kích hoạt khi bạn đăng tác phẩm đầu tiên kèm ký quỹ 1.000 INK trong 90 ngày. Sau đó bạn có thể tuyển dịch giả cho từng ngôn ngữ.": "The Author badge activates when you publish your first story with a 1,000 INK escrow for 90 days. After that you can recruit translators per language.",
	"Mở Tác phẩm Sáng tác": "Open Creator works",
	"Tin tuyển theo ngôn ngữ": "Listings by language",
	"Mỗi ngôn ngữ một tin mở · tỷ lệ chia khóa theo hợp đồng": "One open listing per language · share locked into the contract",
	"Doanh thu bản dịch thực nhận": "Actual translation revenue",
	"Lượt mở khóa chương bản dịch": "Translated chapter unlocks",
	"Thực nhận": "Earned",
	"Chương đã mở khóa": "Chapters unlocked",
	"Đang có dịch giả": "Translator assigned",
	"Đang tuyển": "Recruiting",
	"Đã đóng": "Closed",
	"Chưa có tin": "No listing",
	"Chưa có tin tuyển cho ngôn ngữ này.": "No listing for this language yet.",
	"Đăng tin mới": "New listing",
	"Mở tuyển": "Open hiring",
	"Tạm đóng": "Pause hiring",
	"Tỷ lệ chia INK mở khóa": "Unlock INK share",
	"Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%": "Author %d%% · Translator %d%% · Platform %d%%",
	"Lưu tỷ lệ": "Save share",
	"Đã lưu tỷ lệ chia %d%% cho dịch giả.": "Saved a %d%% translator share.",
	"Tin tuyển đã mở lại.": "Listing reopened.",
	"Tin tuyển đã tạm đóng.": "Listing paused.",
	"Hồ sơ": "Applications",
	"%d hồ sơ": "%d applications",
	"Dịch giả": "Translator",
	"%d lượt mở khóa": "%d unlocks",
	"Chưa có doanh thu mở khóa": "No unlock revenue yet",
	"Tiến độ chương đã dịch": "Translated chapter progress",
	"Đã xuất bản": "Published",
	"Đang dịch": "Translating",
	"Tạm dừng · chấm dứt hợp đồng": "Paused · contract ended",
	"Đang dịch bản tranh": "Translating comic pages",
	"Hợp đồng đã chấm dứt": "Contract ended",
	"Giá mở khóa mỗi chương": "Unlock price per chapter",
	"Ngôn ngữ đích": "Target language",
	"Chưa có dịch giả": "No translator yet",
	"Đã nhận": "Accepted",
	"Tối đa 1 dịch giả / ngôn ngữ / truyện": "Max 1 translator per language per story",
	"Danh sách chờ · 30 ngày": "Waitlist · 30 days",
	"Danh sách chờ": "Waitlist",
	"Kết quả đánh giá được giữ nguyên": "Review scores are kept",
	"Chấm dứt hợp đồng": "End contract",
	"Chấm dứt hợp đồng chỉ mở khi có báo cáo chất lượng đang chờ xử lý.": "Contract termination unlocks only while a quality report is pending.",
	"Xem tố cáo": "View reports",
	"Còn %d/%d ngày": "%d/%d days left",
	"Đã hết 30 ngày": "30-day window ended",
	"Cọc %s đang giữ trong ESCROW": "%s deposit held in ESCROW",
	"Chia dự kiến: Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%": "Planned share: Author %d%% · Translator %d%% · Platform %d%%",
	"Chọn dịch giả từ hàng chờ": "Pick translator from waitlist",
	"Chọn dịch giả này": "Pick this translator",
	"Duyệt nhận": "Approve",
	"Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã hoàn về ví ứng viên.": "This application passed 30 days, left the waitlist and its 200 INK deposit returned to the applicant.",
	"Hội đồng bản ngữ đang chấm mù 10 ngày; chưa thể chọn.": "Native reviewers are blind-scoring for 10 days; picking is not possible yet.",
	"Ngôn ngữ %s đã có 1 dịch giả chính thức. Mỗi ngôn ngữ chỉ nhận 1 dịch giả; hàng chờ giữ đến hết 30 ngày.": "%s already has 1 official translator. Each language takes 1 translator; the waitlist stays until its 30 days end.",
	"Chưa có kết quả đánh giá đã chốt; hồ sơ đang chờ hội đồng bản ngữ.": "No settled review yet; the application is waiting for the native panel.",
	"Kết quả đánh giá trước đó được giữ nguyên; ứng viên không phải làm lại bài test.": "Earlier review scores are kept; the applicant does not retake the test.",
	"Xác nhận chọn dịch giả": "Confirm translator",
	"Huỷ": "Cancel",
	"Chốt chọn sẽ trừ đúng 200 INK cọc đang giữ trong ESCROW (100 INK = 1 Pi), không trừ thêm ví tác giả và không in INK mới.": "Confirming spends the 200 INK deposit already held in ESCROW (100 INK = 1 Pi); it never charges the author wallet or mints INK.",
	"Nhận xét gốc của hội đồng được lưu bằng ngôn ngữ đích và không hiển thị cho tác giả; bạn chỉ cần điểm số và kết luận.": "The panel's original reviews are stored in the target language and hidden from the author; scores and the verdict are all you need.",
	"Đã chọn dịch giả.": "Translator selected.",
	"MÔ PHỎNG NHANH": "QUICK SIMULATION",
	"Tua hết 30 ngày để kiểm tra ứng viên quá hạn bị xóa khỏi hàng chờ và hoàn đủ 200 INK; hàng chờ trống sẽ bắt buộc đăng tin tuyển mới.": "Jump 30 days to expire applicants off the waitlist with the full 200 INK refunded; an empty waitlist requires a new call.",
	"Tua 30 ngày · quét hết hạn hàng chờ": "Jump 30 days · expire the waitlist",
	"Đã quét hàng chờ.": "Waitlist swept.",
	"Bản dịch đang bị tố cáo": "Reported translations",
	"Đồng bộ với Việc cần xử lý ngay ở Tổng quan Sáng tác": "Synced with Needs action now on the Creator overview",
	"Không có báo cáo nào đang chờ xử lý": "No report awaiting your decision",
	"Bản dịch sạch, không có tố cáo nào cần xử lý.": "This translation is clean; no report needs action.",
	"Chấm dứt & mở lại slot": "End contract & reopen slot",
	"Bác bỏ tố cáo": "Dismiss report",
	"Chương %d": "Chapter %d",
	"Báo cáo %s · người tố cáo: %s": "Reported %s · reporter: %s",
	"Ghi chú xử lý": "Decision note",
	"Ghi chú xử lý (tối thiểu 8 ký tự)…": "Decision note (at least 8 characters)…",
	"Giữ hợp đồng kèm cảnh cáo": "Keep contract with a warning",
	"Cả hai lựa chọn đều không hoàn tiền mở chương đã trả. Doanh thu bản dịch đang khóa vẫn theo dõi đủ 90 ngày.": "Neither choice refunds paid chapter unlocks. Locked translation revenue still follows its 90 days.",
	"Báo cáo chất lượng bản dịch": "Translation quality report",
	"Đã xử lý.": "Done.",
	"Đã xử lý gần đây": "Recently handled",
	"Đã chấm dứt": "Ended",
	"Giữ kèm cảnh cáo": "Kept with warning",
	"Đăng tin tuyển dịch giả mới": "Post a translation call",
	"Chọn tác phẩm và ngôn ngữ đích. Bài test dịch giả là bắt buộc: truyện chữ 200–500 từ, truyện tranh đúng 10 ảnh đạt chuẩn kích thước.": "Pick a story and target language. A translator test is mandatory: novel 200–500 words, comic exactly 10 pages that pass the size spec.",
	"Tác phẩm": "Story",
	"Tuyển dụng": "Recruit",
	"Ngôn ngữ gốc": "Source language",
	"Mọi ngôn ngữ của tác phẩm này đã có dịch giả chính thức.": "Every language of this story already has an official translator.",
	"Đã có dịch giả cho mọi ngôn ngữ": "Every language already has a translator",
	"Bài test dịch giả bắt buộc · %s": "Translator test required · %s",
	"Bài kiểm tra dịch thuật · %s": "Translation test · %s",
	"Lựa chọn chương": "Select chapter",
	"Bộ lọc theo bộ truyện": "Filter by story",
	"Tất cả bộ truyện": "All stories",
	"Chưa có tin tuyển nào": "No listings yet",
	"Bấm Đăng tin mới để tuyển dịch giả cho tác phẩm của bạn.": "Press New listing to recruit translators for your story.",
	"Đăng tuyển mới": "Post new listing",
	"Từ chương %d trở đi": "From chapter %d onward",
	"Chương %d–%d": "Chapters %d–%d",
	"Hạn nhận hồ sơ: %s": "Application deadline: %s",
	"Giá mở khóa": "Unlock price",
	"Cài đặt tỷ lệ chia lợi nhuận bản dịch": "Translation revenue split",
	"Tác giả": "Author",
	"Nền tảng": "Platform",
	"Cặp ngôn ngữ: %s → %s": "Language pair: %s → %s",
	"Nền tảng cố định 10% · tổng 100%": "Platform fixed at 10% · total 100%",
	"Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới": "Waitlist empty — post a new translation call",
	"Tác giả không thể tự ứng tuyển dịch truyện của chính mình.": "An author can never apply to translate their own story.",
	"Chương test": "Test chapter",
	"đến": "to",
	"Từ chương này trở đi": "From this chapter onward",
	"Đoạn văn gốc làm bài test · 200–500 từ": "Source excerpt for the test · 200–500 words",
	"Dán đoạn văn gốc 200–500 từ…": "Paste a 200–500 word source excerpt…",
	"Tiêu chí chấm · chọn 2–3": "Review criteria · pick 2–3",
	"Giá mở khóa dự kiến": "Planned unlock price",
	"Nhịp độ cập nhật": "Update pace",
	"Hạn nhận hồ sơ · ngày/tháng/năm": "Application deadline · day/month/year",
	"Kiểm duyệt mù bắt buộc bởi người bản ngữ": "Blind review by native speakers is mandatory",
	"Đăng tin tuyển cho %s": "Post for %s",
	"Không thể đăng tin.": "Could not post the listing.",
	"Chọn đúng 10 ảnh đạt chuẩn kích thước": "Pick exactly 10 pages that pass the size spec",
	"Đăng tin tuyển 10 ảnh": "Post a 10-page test call",
	"Đã chọn %s ảnh · cần đúng %d ảnh": "%s pages picked · exactly %d required",
	"Đăng tin tuyển mới cho ngôn ngữ %s.": "Post a new call for %s.",
	"Chọn đúng chương và đúng %d ảnh làm bài test dịch giả.": "Pick the chapter and exactly %d pages for the translator test.",
	"Ảnh phải đạt chuẩn: rộng ≥ %dpx (khuyến nghị %dpx), cao ≥ %dpx, tỷ lệ %.2f–%.2f, định dạng %s, tối đa %s KB.": "Pages must meet the spec: width ≥ %dpx (recommended %dpx), height ≥ %dpx, ratio %.2f–%.2f, formats %s, at most %s KB.",
	"Chọn đoạn hoặc chương văn bản gốc làm bài test dịch giả (%d–%d từ).": "Pick a source excerpt or chapter for the translator test (%d–%d words).",
	"Ứng viên nộp bản dịch thử; hội đồng bản ngữ chấm mù 10 ngày trước khi tác giả quyết định.": "Applicants submit a sample translation; native reviewers blind-score it for 10 days before the author decides.",
	"Tác phẩm chưa có chương nào. Hãy đăng chương đầu tiên trong Tác phẩm Sáng tác trước khi tuyển dịch giả.": "This story has no chapter yet. Publish its first chapter in Creator works before recruiting.",
	"Truyện tranh chỉ mở tuyển một ngôn ngữ đích (%s). Không thể tạo tin cho %s.": "Comics recruit for a single target language (%s). No listing can be made for %s.",
	"Truyện tranh chưa có chương ảnh nào để chọn bài test.": "This comic has no image chapter to build a test from.",
	"KHÔNG ĐẠT CHUẨN": "FAILS SPEC",
	"Đã đăng tin tuyển %s → %s · chờ ứng viên nộp bài test.": "Posted the call %s → %s · waiting for test submissions.",
	"Đã đăng tin tuyển 10 ảnh đạt chuẩn cho %s.": "Posted the 10-page test call for %s.",
	"Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới.": "The waitlist is empty — post a new translation call.",
	"Chưa có ngôn ngữ nào cần tuyển": "No language needs recruiting",
	"Đăng tin tuyển dịch giả mới để mở hàng chờ cho tác phẩm này.": "Post a new translation call to open a waitlist for this story.",
	"Chưa có bản dịch chính thức": "No official translation yet",
	"Ngôn ngữ chưa có dịch giả sẽ nằm ở hàng chờ bên dưới, hoặc cần đăng tin tuyển mới kèm bài test.": "A language without a translator sits in the waitlist below, or needs a new call with a test.",
	"Bạn cần có ít nhất một tác phẩm để đăng tin tuyển.": "You need at least one story to post a call.",
	"Bản dịch bị tố cáo vi phạm": "Translation reported for a breach",
	"Dịch máy / sơ sài / lệch nghĩa: không hoàn tiền mở chương. Tác giả xem xét chấm dứt hợp đồng.": "Machine translation / thin / wrong meaning: chapter unlocks are not refunded. The author reviews whether to end the contract.",
	"Xem xét chấm dứt hợp đồng": "Review contract termination",
	"Kinh tế khép kín 100 INK = 1 Pi: doanh thu chỉ tính từ INK độc giả đã chi để mở khóa chương bản dịch, chia theo hợp đồng; màn hình không in thêm INK.": "Closed economy at 100 INK = 1 Pi: revenue comes only from INK readers already paid to unlock translated chapters, split by contract; this screen never mints INK.",
	"Hàng chờ %d ứng viên · %d chọn được": "%d applicants in the waitlist · %d selectable",
	"Hàng chờ %d ứng viên": "%d applicants in the waitlist",
	"Chưa có ứng viên nào trong danh sách chờ 30 ngày.": "No applicant in the 30-day waitlist yet.",
	"Trong hàng chờ": "In waitlist",
	"Chờ tác giả chốt": "Awaiting author",
	"Đang chấm mù": "Blind review",
	"Hết hạn 30 ngày": "30-day window ended",
	"Hàng chờ 30 ngày": "30-day waitlist",
	"Trong hàng chờ 30 ngày": "In the 30-day waitlist",
	"Hết 30 ngày · đã hoàn 200 INK": "30 days passed · 200 INK refunded",
	"Đang đánh giá (10 ngày)": "Under review (10 days)",
	"Chờ tác giả duyệt": "Awaiting author approval",
	"Đã chấp nhận": "Accepted",
	"Đã từ chối": "Rejected",
	"chưa chốt": "not settled",
	"Đạt": "Pass",
	"Cần sửa": "Needs work",
	"Không đạt": "Fail",
	"Trung vị %.2f/5 · %d người chấm · %d nhận xét": "Median %.2f/5 · %d reviewers · %d comments",
	"Sát nghĩa %.1f · Tự nhiên %.1f · Xưng hô %.1f · Không dịch máy %.1f": "Fidelity %.1f · Natural %.1f · Voice %.1f · No machine %.1f",
	"Kết luận hội đồng: %s": "Panel decision: %s",
	"Ngôn ngữ %s đã có 1 dịch giả chính thức (%s). Mỗi ngôn ngữ chỉ nhận 1 dịch giả; hàng chờ chỉ dùng khi hợp đồng chấm dứt.": "%s already has 1 official translator (%s). Each language takes 1 translator; the waitlist is used only when that contract ends.",
	"%d ứng viên đã hết hạn 30 ngày, được xóa khỏi hàng chờ và hoàn đủ %s về ví ứng viên.": "%d applicants passed 30 days, left the waitlist and had the full %s returned to their wallet.",
	"Tin tuyển cho ngôn ngữ này đang mở và chờ ứng viên nộp bài test.": "The call for this language is open and waiting for test submissions.",
	"Kết quả đánh giá trước đó của từng ứng viên được giữ nguyên, không phải làm lại bài test.": "Each applicant keeps their earlier review scores; nobody retakes the test.",
	"Chia Tác giả / Dịch giả / Nền tảng: %d / %d / %d%%": "Author / Translator / Platform split: %d / %d / %d%%",
	"Chia Tác giả / Dịch giả / Nền tảng theo hợp đồng đã khóa khi chọn dịch giả": "Author / Translator / Platform split per the contract locked when the translator was picked",
	"Doanh thu mở khóa bản dịch khóa %d ngày · chưa vào INK khả dụng.": "Unlock revenue stays locked for %d days · it is not available INK yet."
	,
	"Ngôn ngữ này đã có dịch giả chính thức; không thể đổi tỷ lệ của tin tuyển.": "This language already has an official translator; the listing share cannot change.",
	"Tỷ lệ dịch giả phải trong khoảng 10–80%.": "The translator share must stay between 10% and 80%.",
	"Không tìm thấy tin tuyển này.": "This listing was not found.",
	"Chưa có đoạn văn bản nào cho bài test dịch giả.": "No source text for the translator test yet.",
	"Đoạn test cần ít nhất %d từ (đang có %d từ).": "The test needs at least %d words (currently %d).",
	"Đoạn test tối đa %d từ (đang có %d từ).": "The test allows at most %d words (currently %d).",
	"%d từ · đạt yêu cầu %d–%d từ.": "%d words · meets the %d–%d word range.",
	"Cần chọn đúng %d ảnh cho bài test (đang chọn %d).": "Pick exactly %d pages for the test (%d picked).",
	"Có %d ảnh không thuộc chương đã chọn.": "%d pages do not belong to the selected chapter.",
	"Có %d ảnh chưa đạt chuẩn kích thước: %s": "%d pages fail the size spec: %s",
	"Đã chọn đúng %d ảnh đạt chuẩn kích thước.": "Exactly %d pages meet the size spec.",
	"Đã chấm dứt hợp đồng. Ngôn ngữ đã mở lại: chọn ứng viên thay thế từ danh sách chờ 30 ngày.": "Contract ended. The language is open again: pick a replacement from the 30-day waitlist.",
	"Đã giữ hợp đồng kèm cảnh cáo chất lượng.": "Contract kept with a quality warning.",
	"ĐÃ CÓ DỊCH GIẢ": "TRANSLATOR ASSIGNED",
	"SẴN SÀNG CHỌN": "READY TO PICK",
	"ĐANG CHẤM MÙ": "BLIND REVIEW",
	"Sát nghĩa & mạch truyện": "Fidelity & story flow",
	"Văn phong tự nhiên": "Natural prose",
	"Chuẩn thuật ngữ / xưng hô": "Terminology & address terms",
	"Kết quả đánh giá trước đó được giữ nguyên": "Earlier review scores are kept",
	"Không thể chọn dịch giả.": "Could not select the translator.",
	"Chương %d · %s": "Chapter %d · %s",
	"Dịch giả: %s": "Translator: %s",
	"gần đây": "recently",
	"Độc giả ẩn danh": "Anonymous reader",
	"Hợp đồng sẽ chấm dứt và ngôn ngữ mở lại để chọn ứng viên thay thế từ danh sách chờ 30 ngày.": "The contract ends and the language reopens so you can pick a replacement from the 30-day waitlist.",
	"Báo cáo sẽ bị bác bỏ; hợp đồng và cảnh cáo chất lượng được giữ nguyên.": "The report is dismissed; the contract and the quality warning stay as they are.",
	"Không thể xử lý báo cáo này.": "Could not resolve this report.",
	"Tối thiểu 2 chương/tuần": "At least 2 chapters/week",
	"Có %d ảnh chưa đạt chuẩn kích thước.": "%d pages fail the size spec.",
	"Đã quét %d ứng viên quá 30 ngày: xóa khỏi hàng chờ và hoàn đủ %s về ví ứng viên (không in thêm INK).": "Swept %d applicants past 30 days: removed from the waitlist and the full %s returned to their wallet (no INK minted).",
	"Không có ứng viên nào trong hàng chờ để hết hạn.": "No applicant in the waitlist to expire.",
	"KINH TẾ KHÉP KÍN": "CLOSED ECONOMY",
	"Chi tiết tố cáo": "Report details",
	"Thông tin tố cáo": "Report information",
	"Bản dịch bị tố cáo": "Reported translation",
	"Người tố cáo": "Reporter",
	"Thời điểm báo cáo": "Reported at",
	"Trạng thái": "Status",
	"Nội dung tố cáo": "Report content",
	"Không có nội dung kèm theo.": "No additional details.",
	"Kết quả xử lý": "Decision",
	"Đã chấm dứt hợp đồng": "Contract ended",
	"Đang chờ tác giả quyết định": "Waiting for the author's decision",
	"Chờ quyết định": "Awaiting decision",
	"Quyết định ngày": "Decided on",
	"Chưa có kết quả · đang chờ tác giả quyết định.": "No decision yet · waiting for the author.",
	"Khi nhấn Cảnh cáo, lời nhắc được gửi tới Trung tâm dịch giả → Phụ trách của dịch giả.": "Pressing Warning sends a reminder to the translator's Translator Center → Assigned.",
	"Khi nhấn Cảnh cáo, lời nhắc được gửi tới Trung tâm dịch thuật → Phụ trách của dịch giả.": "Pressing Warning sends a reminder to the translator's Translation Center → Assigned.",
	"Cảnh cáo": "Warning",
	"Chấm dứt hợp đồng dịch": "End the translation contract",
	"Bộ truyện này đã bị tố cáo thành công một lần; lần thứ hai chỉ được chấm dứt hợp đồng.": "This story already has one successful report; the second one can only end the contract.",
	"Đóng": "Close",
	"Đã gửi cảnh cáo tới Trung tâm dịch giả → Phụ trách.": "Warning sent to the Translator Center → Assigned.",
	"Đã gửi cảnh cáo tới Trung tâm dịch thuật → Phụ trách.": "Warning sent to the Translation Center → Assigned.",
	"Lý do chấm dứt": "Termination reason",
	"Lý do chấm dứt (tối thiểu 8 ký tự)…": "Termination reason (at least 8 characters)…",
	"Không hoàn tiền mở chương đã trả. Doanh thu bản dịch đang khóa vẫn theo dõi đủ 90 ngày.": "Unlocked chapters are not refunded. Locked translation revenue is still tracked for 90 days."
}


## Ngon ngu giao dien hieu luc: appLanguage tai Ho so, mac dinh en.
static func ui_code(store: Variant) -> String:
	var stored := ""
	if store != null:
		stored = str(store.settings.get("app_language", ""))
	# Giữ nguyên mã ISO của 12 ngôn ngữ phổ biến và kho ngôn ngữ thế giới; bộ
	# dịch AI của tầng giao diện sẽ lo phần chữ, không gộp về en nữa.
	return AppLanguage.normalize(stored)


static func is_english(code: String) -> bool:
	return str(code) != "vi"


static func t(code: String, vi_text: String) -> String:
	if str(code) == "vi":
		return vi_text
	var english := str(EN.get(vi_text, vi_text))
	if str(code) == "en":
		return english
	# Ngôn ngữ khác: glossary 12 ngôn ngữ; thiếu khóa thì rơi về tiếng Anh,
	# tuyệt đối không để lọt chuỗi tiếng Việt ra giao diện.
	return AppLanguage.label(code, vi_text, english)


static func tab_labels(code: String) -> Array:
	var out: Array = []
	var localized: Array = TAB_TEXT.get(str(code), [])
	for index in range(TABS.size()):
		var tab: Dictionary = TABS[index]
		var vi_label := str(tab.get("vi", ""))
		var en_label := str(tab.get("en", vi_label))
		var label := str(localized[index]) if localized.size() == TABS.size() else AppLanguage.label(code, vi_label, en_label)
		out.append([str(tab.get("key", "")), label])
	return out


static func tab_label(key: String, code: String) -> String:
	for tab in TABS:
		if str(tab.get("key", "")) == key:
			return AppLanguage.label(code, str(tab.get("vi", "")), str(tab.get("en", "")))
	return str(key)


static func group_int(value: int) -> String:
	var sign_text := "-" if value < 0 else ""
	var text := str(absi(value))
	var out := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		out = text[index] + out
		count += 1
		if count % 3 == 0 and index > 0:
			out = "." + out
	return sign_text + out


static func number_text(value: float, code: String = "en", decimals: int = 2) -> String:
	var sign_text := "-" if value < 0.0 else ""
	var scale := 1
	for _i in maxi(decimals, 0):
		scale *= 10
	var rounded := roundi(absf(value) * float(scale) + 0.0000001)
	var whole := int(float(rounded) / float(scale))
	var frac := rounded % scale
	var text := group_int(whole)
	if decimals <= 0 or frac == 0:
		return sign_text + text
	return sign_text + text + ("." if str(code) != "vi" else ",") + str(frac).pad_zeros(decimals)


static func ink_text(ink: float, code: String = "en") -> String:
	if is_zero_approx(ink):
		return "0 INK"
	return "%s INK" % number_text(ink, code, 2)


static func pi_text(ink: float, code: String = "en") -> String:
	return "%s Pi" % number_text(float(ink) / INK_PER_PI, code, 2)


static func ink_pi_text(ink: float, code: String = "en") -> String:
	return "%s · %s" % [ink_text(ink, code), pi_text(ink, code)]


static func pct_text(value: float, code: String = "en") -> String:
	return "%s%%" % number_text(value, code, 0)


static func language_name(code: String, ui: String = "en") -> String:
	var key := str(code).strip_edges().to_lower()
	var pair: Array = LANGUAGE_LABELS.get(key, [key.to_upper(), key.to_upper()])
	return AppLanguage.label(ui, str(pair[0]), str(pair[1]))


static func genre_name(value: String, ui: String = "en") -> String:
	var clean := str(value).strip_edges()
	if clean.is_empty():
		return ""
	if str(ui) == "vi":
		return clean
	return str(GENRE_LABELS.get(clean, t(ui, clean)))


static func origin_name(value: String, ui: String = "en") -> String:
	return t(ui, str(value))


static func format_label(value: String) -> String:
	return FORMAT_COMIC if str(value).to_upper() == FORMAT_COMIC else FORMAT_NOVEL


static func format_name(format: String, ui: String = "en") -> String:
	if format_label(format) == FORMAT_COMIC:
		return AppLanguage.label(ui, "Truyện tranh", "Comic")
	return AppLanguage.label(ui, "Truyện chữ", "Novel")


static func format_locked_text(format: String, ui: String = "en") -> String:
	return "%s · %s" % [format_label(format), t(ui, "định dạng đã khóa sau xuất bản")]


static func translation_count_text(count: int, ui: String = "en") -> String:
	if count <= 0:
		return t(ui, "Chưa có bản dịch")
	var unit := AppLanguage.label(ui, "bản dịch", "translation" if count == 1 else "translations")
	return "%d %s" % [count, unit]


static func status_label(status: String, ui: String = "en") -> String:
	var clean := str(status).strip_edges()
	if clean.is_empty():
		return ""
	return t(ui, clean)
