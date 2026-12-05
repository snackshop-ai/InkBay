class_name HelpContent
extends RefCounted

# Nội dung giải thích dùng chung cho các điểm "xem chi tiết" trong INKBAY.
# Mỗi chủ đề gồm đúng 3 phần: vai trò & tác dụng, các bước cần làm, quy tắc
# sổ cái & lưu ý. Chuỗi viết bằng tiếng Việt làm khóa; bản tiếng Anh nằm ở
# scripts/i18n/en_help.gd và được AppLanguage.t() áp dụng tự động.
# Không audio; chỉ NOVEL / COMIC; kinh tế khép kín 100 INK = 1 Pi.


static func topic(key: String) -> Dictionary:
	match key:
		"locked":
			return _locked()
		"invite":
			return _invite()
		"hiring":
			return _hiring()
		"assessment":
			return _assessment()
		"report":
			return _report()
		"stake":
			return _stake()
		"language":
			return _language()
		"certificate":
			return _certificate()
		"chapter":
			return _chapter()
		_:
			return _wallet()


static func _wallet() -> Dictionary:
	return {
		"title": "Ví 3 phần",
		"role": "Ví gom toàn bộ INK thật của bạn thành 3 phần: Tổng tài sản, Số dư khả dụng và Số dư bị khóa. Mọi số liệu đọc từ sổ cái, không có INK thưởng ảo.",
		"steps": [
			"Xem Tổng tài sản để biết toàn bộ INK: khả dụng cộng bị khóa.",
			"Dùng Nạp để ghi có INK từ Pi, Rút để đổi INK khả dụng sang Pi về ví liên kết.",
			"Tip trực tiếp cộng ngay vào Số dư khả dụng, không khóa 90 ngày.",
			"Bấm Xem chi tiết ở Số dư bị khóa để xem từng khoản, hạn mở khóa và trạng thái đối soát."
		],
		"rules": [
			"100 INK = 1 Pi; không in thêm INK ảo, phần lẻ làm tròn xuống.",
			"Doanh thu mở khóa và cọc tác phẩm 1.000 INK khóa 90 ngày; vi phạm thì hoàn 100% cho độc giả đã mua.",
			"Chỉ văn bản và truyện tranh NOVEL / COMIC; không audio."
		]
	}


static func _locked() -> Dictionary:
	return {
		"title": "Số dư bị khóa",
		"role": "Số dư bị khóa giữ những khoản chưa thể rút: doanh thu mở khóa 90 ngày, cọc tác phẩm 1.000 INK, cọc dịch giả, đánh giá, tố cáo và stake.",
		"steps": [
			"Bấm Xem chi tiết để mở danh sách từng khoản đang khóa.",
			"Đọc lý do khóa, ngày tạo, ngày dự kiến mở khóa và điều kiện mở khóa.",
			"Theo dõi dòng Chờ đối soát bổ sung; hệ thống tự trả tiếp khi thu hồi được."
		],
		"rules": [
			"Tổng từng dòng luôn khớp tổng số dư bị khóa.",
			"Vi phạm trong 90 ngày: hủy giải phóng và hoàn 100% giá mở khóa cho độc giả.",
			"Vi phạm muộn sau 90 ngày: thu hồi theo 4 nguồn thực có, không in INK."
		]
	}


static func _invite() -> Dictionary:
	return {
		"title": "Mã mời & hoa hồng 1%",
		"role": "Mỗi tài khoản liên kết đúng 1 mã mời. Người mời nhận 1% giá mở khóa chương, trích từ 10% phí nền tảng.",
		"steps": [
			"Nhập mã tại Hồ sơ và bấm Áp dụng; chỉ 1 lần và không thể tự mời.",
			"Sau khi liên kết, ô nhập được ẩn và chỉ còn mã đã liên kết cùng mã cá nhân của bạn.",
			"Mở Ví → Kiếm INK để xem mã cá nhân, bấm Sao chép và theo dõi hoa hồng.",
			"Theo dõi trạng thái Khả dụng, Rà soát 90 ngày và Đã thu hồi."
		],
		"rules": [
			"Mã cá nhân đúng 6 ký tự, luôn có chữ hoa, chữ thường và chữ số; mã trùng tự sinh lại và không đổi sau khi liên kết.",
			"Chia 100% giá mở khóa: 90% tác giả và dịch giả, 1% người mời, 9% nền tảng; 1% làm tròn xuống.",
			"Chỉ tính trên mở khóa chương trả phí; không áp dụng tip, cọc hay stake.",
			"Tác phẩm vi phạm bị hoàn 100% và hoa hồng tương ứng bị thu hồi."
		]
	}


static func _hiring() -> Dictionary:
	return {
		"title": "Tuyển dụng dịch giả",
		"role": "Tin tuyển giúp tác giả chọn đúng 1 dịch giả cho mỗi ngôn ngữ của một tác phẩm, dựa trên bài kiểm tra dịch và tỷ lệ chia do tác giả đặt.",
		"steps": [
			"Mở Sáng tác → Dịch thuật → Đăng tin mới; chọn tác phẩm, ngôn ngữ gốc và ngôn ngữ đích.",
			"Đặt tỷ lệ chia dịch giả 10–80% theo bước 1%; nền tảng luôn 10%, tác giả nhận 90% trừ tỷ lệ dịch giả.",
			"Tạo bài kiểm tra dịch từ chương có sẵn rồi đăng tin.",
			"Theo dõi Ứng viên để chọn dịch giả; kết quả đánh giá được giữ nguyên."
		],
		"rules": [
			"1 dịch giả / 1 ngôn ngữ / 1 tác phẩm; chỉ nhận người có chứng chỉ ACTIVE đúng cặp ngôn ngữ.",
			"Khi ngôn ngữ đã có dịch giả chính thức, tỷ lệ chia bị khóa.",
			"Không mở khóa bản dịch ngoài tin tuyển; hết hàng chờ phải đăng tin mới."
		]
	}


static func _assessment() -> Dictionary:
	return {
		"title": "Trung tâm đánh giá",
		"role": "Cộng đồng chấm bản dịch ứng viên một cách ẩn danh trước khi tác giả chốt dịch giả.",
		"steps": [
			"Ứng viên cọc 200 INK khi nộp bản dịch thử; mỗi lượt đánh giá cọc 2 INK.",
			"Chấm theo ngữ nghĩa, độ tự nhiên, sắc thái và dấu hiệu dịch máy; ghi nhận xét đầy đủ.",
			"Phiên chạy 10 ngày; quỹ phiên = 200 INK cọc ứng viên cộng 2 INK mỗi lượt, chia cho phiếu hợp lệ theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰); phiếu sơ sài mất 2 INK.",
			"Tác giả xem báo cáo và duyệt ứng viên."
		],
		"rules": [
			"Ẩn danh người dịch; tác giả truyện và chính dịch giả không được chấm.",
			"Chỉ nhận ca đúng chứng chỉ ngôn ngữ bản địa đã ACTIVE.",
			"Quỹ chỉ gồm cọc thật của ứng viên và người chấm; không in INK."
		]
	}


static func _report() -> Dictionary:
	return {
		"title": "Trung tâm tố cáo",
		"role": "Xử lý báo cáo vi phạm bản dịch hoặc tác phẩm theo phiên kiểm duyệt ẩn danh, minh bạch lưu trình.",
		"steps": [
			"Gửi tố cáo kèm cọc 20 INK và bằng chứng; số người tố cáo không giới hạn; hết cửa sổ 30 ngày, nếu có từ 5 độc giả khác nhau trở lên thì vụ việc vào Trung tâm tố cáo.",
			"Theo dõi lưu trình vụ việc và mã ẩn danh của kiểm duyệt viên.",
			"Cấp 1 kéo dài 48 giờ. Phễu không có hội đồng cần tối thiểu 10 phiếu và có thể gia hạn 1 lần; hội đồng mù đạt quorum khi phiếu hợp lệ đạt cả ceil(2/3 số ghế ban đầu) và 60% tổng phiếu đã gửi. Chỉ kết luận khi một phía đạt ít nhất 90% trọng số phiếu hợp lệ.",
			"Nếu Cấp 1 đủ quorum nhưng chưa bên nào đạt 90%, mở đúng 1 vòng xét độc lập 48 giờ theo cùng quorum. Nếu vòng này vẫn chưa rõ hoặc hết hạn thiếu quorum, vụ việc kết thúc trung lập: hoàn cọc, không phạt, không chia quỹ, không chấm điểm và tác phẩm vẫn hoạt động.",
			"Tác giả có thể khiếu nại với cọc 100 INK; xem kết quả và phần chia thưởng."
		],
		"rules": [
			"Hết 30 ngày chưa đủ 5 độc giả: hoàn cọc 20 INK. Sau kết luận trung lập, chỉ được tố cáo lại sau 30 ngày và phải có bằng chứng mới.",
			"Chỉ vụ kết luận vi phạm mới chia quỹ: 20% cho người tố cáo đúng và 80% cho kiểm duyệt theo trọng số 1x–3x. Kết luận trung lập hoàn cọc và không chia quỹ.",
			"Hoàn tiền mở khóa cho độc giả tách biệt với chia thưởng; không in INK."
		]
	}


static func _stake() -> Dictionary:
	return {
		"title": "Stake INK",
		"role": "Stake INK để đẩy hạng truyện, tăng Boost Score và mở quyền mua NFT; gốc hoàn 100% khi đáo hạn.",
		"steps": [
			"Mở truyện → Stake INK, chọn số INK và kỳ hạn.",
			"Xem Boost Score bằng Số INK Stake nhân Hệ số kỳ hạn trước khi xác nhận.",
			"Theo dõi vị thế ở Đẩy hạng truyện; đáo hạn nhận lại 100% gốc."
		],
		"rules": [
			"Chỉ độc giả không phát hành hoặc dịch truyện đó mới được stake.",
			"Boost Score chỉ là chỉ số xếp hạng, không sinh INK thưởng hay lãi.",
			"Stake không thuộc diện hoàn tiền mở khóa khi tác phẩm vi phạm."
		]
	}


static func _language() -> Dictionary:
	return {
		"title": "Ngôn ngữ giao diện",
		"role": "Ngôn ngữ giao diện chỉ đổi cách hiển thị; không ghi đè ngôn ngữ chứng chỉ hay ngôn ngữ gốc và ngôn ngữ đích của tác phẩm.",
		"steps": [
			"Mở Hồ sơ → Ngôn ngữ; chọn trong 12 ngôn ngữ phổ biến để đổi ngay.",
			"Ngôn ngữ khác: tìm theo mã ISO hoặc tên, đọc cảnh báo AI rồi chọn Dùng bản dịch AI hoặc Chuyển sang tiếng Anh.",
			"Kiểm tra lại Hồ sơ, Ví và các trung tâm sau khi đổi."
		],
		"rules": [
			"Mặc định en; khóa nào thiếu bản dịch thì fallback về en.",
			"Ba lớp tách biệt: ngôn ngữ giao diện, chứng chỉ ngôn ngữ, ngôn ngữ tác phẩm.",
			"Không audio."
		]
	}


static func _certificate() -> Dictionary:
	return {
		"title": "Chứng chỉ & điều kiện",
		"role": "Chứng chỉ xác thực năng lực ngôn ngữ và mở khóa đúng trung tâm vai trò.",
		"steps": [
			"Mở Hồ sơ → Chứng chỉ của tôi → Xem chi tiết để đọc điều kiện.",
			"Bấm Thi ngay khi đủ điều kiện; chứng chỉ ngôn ngữ bản địa phải ACTIVE trước.",
			"Khi PENDING_REVIEW, chờ duyệt rồi thi lại; đạt ACTIVE mới sử dụng được."
		],
		"rules": [
			"Chứng chỉ dịch giả theo từng cặp ngôn ngữ; chỉ hiện tin đúng cặp đã đạt.",
			"Chứng chỉ đánh giá cần chứng chỉ ngôn ngữ bản địa ACTIVE.",
			"Không in INK, không audio."
		]
	}


static func _chapter() -> Dictionary:
	return {
		"title": "Lựa chọn chương",
		"role": "Mục 04 giúp chọn đúng một chương đã có để sửa, tránh ghi đè nội dung của chương khác.",
		"steps": [
			"Chọn chương trong danh sách; tiêu đề, giá mở khóa và nội dung nạp đúng chương đó.",
			"Sửa nội dung chữ hoặc ảnh truyện tranh theo đúng định dạng của truyện.",
			"Lưu chương; ký quỹ đã đặt trước đó được giữ nguyên."
		],
		"rules": [
			"Mỗi lần chỉ nạp nội dung của chương đang chọn.",
			"Không kèm bài test khi đăng hoặc cập nhật chương.",
			"Không audio; chỉ NOVEL / COMIC."
		]
	}
