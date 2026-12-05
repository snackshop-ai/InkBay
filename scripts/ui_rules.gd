class_name UIRules
extends RefCounted

## Nguồn duy nhất cho các khối quy định dài.
## Màn hình chỉ hiển thị rule_note ngắn gắn với hành động, phần đầy đủ mở từ đây.

const TOPICS := {
	"economy": {
		"title": "Quy định kinh tế & chia quỹ",
		"intro": "Hệ thống khép kín: mọi khoản hoàn, chia và mở khóa đều lấy từ cọc/doanh thu thật. Không in thêm INK.",
		"rows": [
			["Đơn vị tiền tệ", "INK là đơn vị duy nhất trong toàn bộ ứng dụng."],
			["Tip trực tiếp", "Cộng thẳng vào số dư khả dụng, dùng ngay."],
			["Doanh thu mở khóa bản dịch", "Khóa 90 ngày để rà soát; vi phạm thì Phương án A hoàn INK cho độc giả đã trả tiền mở khóa."],
			["Ký quỹ tác phẩm", "1.000 INK trong 90 ngày; sạch vi phạm hoàn đủ, vi phạm tịch thu."],
			["Cọc tố cáo", "20 INK mỗi người; cần ≥5 độc giả khác nhau trong 30 ngày; quá hạn hoàn 100%."],
			["Cọc khiếu nại", "100 INK; thắng hoàn đủ 100, thua tịch thu cùng 1.000 INK ký quỹ."],
			["Chia quỹ vi phạm", "Tổng 1.100 INK: 20% (220 INK) chia đều người tố cáo đúng + hoàn 20 INK mỗi người; 80% (880 INK) chia kiểm duyệt viên đúng theo trọng số 1.0x / 1.25x / 1.5x + hoàn cọc kiểm duyệt."],
			["Stake INK", "Không lãi; hoàn 100% gốc khi hết kỳ hoặc rút hợp lệ."]
		]
	},
	"moderation": {
		"title": "Quy trình tố cáo & phân xử",
		"intro": "Phễu 3 → 1 → 3 → 1 giữ kết luận minh bạch; mọi phiếu hiển thị bằng mã ẩn danh.",
		"rows": [
			["Cọc & cửa sổ gom", "20 INK, tối đa 1 lượt/tài khoản/vụ; mở cửa sổ 30 ngày tính từ lượt hợp lệ đầu tiên."],
			["Ngưỡng mở phễu", "Cửa sổ gom luôn đủ 30 ngày; hết hạn từ 5 độc giả khác nhau trở lên → mở phễu 48h; dưới 5 → hoàn 20 INK."],
			["Phễu 48h", "Cần ≥10 phiếu hợp lệ; thiếu thì tự gia hạn đúng 1 lần 48h; hết gia hạn vẫn thiếu → gỡ vụ và hoàn cọc."],
			["Rào chắn", "Người đã tố cáo không được bỏ phiếu vụ đó; huy hiệu Tác giả/Dịch giả không được kiểm duyệt."],
			["Đồng thuận ≥90%", "Kết quả sơ bộ; chưa chia INK, hệ thống gửi chi tiết cho tác giả."],
			["Khiếu nại 100 INK", "Tác giả phản biện kèm bằng chứng; xét lại bởi Cấp 2 & Cấp 3, hoặc toàn bộ Cấp 1 còn lại (≤4 người) nếu thiếu Cấp 2/3. Không đủ người xét thì báo lỗi, không khóa 100 INK."],
			["Kết luận cuối", "Vi phạm: chia 20% / 80% trên 1.100 INK. Không vi phạm: hoàn 100 INK cọc khiếu nại, giữ ký quỹ 90 ngày."],
			["Ẩn danh", "Phiếu chỉ hiện mã LA-XXX / C1-A7F kèm cấp bậc và trọng số; ánh xạ userId nội bộ để chấm điểm và trả INK."]
		]
	},
	"assessment": {
		"title": "Quy chế đánh giá ngôn ngữ",
		"intro": "Bài thi mở quyền thẩm định, không phát INK thưởng; chỉ mở trọng số trong các quỹ phân xử có sẵn.",
		"rows": [
			["Cấu trúc đề", "10 câu / 15 phút: 40% sắc thái & thành ngữ, 35% so sánh bản dịch, 25% vi phạm + tự luận 80–120 từ."],
			["Điều kiện đạt", "Tổng ≥80% và đúng 100% câu bắt buộc; sai cổng là chưa đạt dù điểm cao."],
			["Vùng biên 75–79%", "Đủ cổng thì ẩn danh chuyển hội đồng Bậc 2/Bậc 3; 2/3 phiếu đồng thuận là đạt."],
			["Chống gian lận", "Nộp dưới 90 giây bị gắn cờ quá nhanh; cooldown 24h, từ lần trượt thứ hai là 72h."],
			["Lộ trình bậc", "Bậc 1 khi vượt bài; Bậc 2: 25 ca + 88% đồng thuận; Bậc 3 Cấp cao: 50 ca (25 ca ở Bậc 2) + 93% + bài nâng cao."],
			["Rào chắn vai trò", "Chỉ độc giả thuần túy được thẩm định chéo và lên Bậc 2/Bậc 3."],
			["Chống trùng lặp", "Đề loại biến thể đã gặp, ưu tiên câu ít phơi sáng và xáo phương án theo seed riêng."]
		]
	},
	"translator_cert": {
		"title": "Quy chế Chứng chỉ Dịch giả",
		"intro": "Thi theo từng cặp ngôn ngữ, miễn phí, không phát INK thưởng. Chứng chỉ chỉ mở quyền ứng tuyển đúng cặp đã thi đạt.",
		"rows": [
			["Cấu trúc đề", "35% sắc thái – xưng hô – thành ngữ, 25% sửa lỗi dịch máy, 40% thực hành dịch đoạn văn 100–150 chữ."],
			["Rubric Phần 3", "Bốn tiêu chí 0–25: sát nghĩa, tự nhiên, đúng xưng hô/sắc thái, không dịch máy. Tổng 100 điểm phần dịch."],
			["Điều kiện đạt", "Tổng ≥80/100 và hai tiêu chí Sát nghĩa, Không dịch máy đều trên 12/25."],
			["Vùng biên 75–79", "Không dính điểm liệt thì ẩn danh chuyển Nhóm Thẩm định Ngôn ngữ Bậc 2–3 là độc giả thuần túy chấm chéo."],
			["Chống trùng đề", "Bốc theo seed riêng, loại biến thể đã gặp; thi lại ưu tiên câu chưa làm."],
			["Cooldown", "Mọi lần trượt đều chờ 72 giờ mới được thi lại; bài nộp quá nhanh bị gắn cờ bất thường."],
			["Vòng đời", "ACTIVE mới được ứng tuyển; PROBATION khi chất lượng thực tế bị đánh giá thấp; REVOKED_SUSPENDED khi bị thu hồi."],
			["Rào chắn", "Người có huy hiệu Tác giả/Dịch giả không được kiểm duyệt hay thẩm định chéo; không tự Stake vào tác phẩm của mình."]
		]
	},
	"moderator_cert": {
		"title": "Quy chế Chứng chỉ Kiểm duyệt viên",
		"intro": "Thi 3 nhóm năng lực 45% / 30% / 25%, miễn phí, không phát INK. Chứng chỉ mở quyền nhận ca đúng ngôn ngữ bản địa đã đạt.",
		"rows": [
			["Tư cách dự thi", "Chỉ độc giả thuần túy: không huy hiệu Tác giả và không huy hiệu Dịch giả. Có huy hiệu thì khóa thi và tự dừng phân ca mới."],
			["Nhóm 1 · 45%", "Quy chuẩn tác phẩm, xác thực chính chủ Web2–Web3, phân biệt sao chép trái phép; nhận diện dịch máy, dịch sơ sài và sai lệch nghĩa theo ngôn ngữ đã đăng ký."],
			["Nhóm 2 · 30%", "Gom tố cáo cọc 20 INK: ≥5 độc giả trong 30 ngày; phễu 48h gia hạn tối đa 1 lần, cần ≥10 phiếu, ngưỡng ≥90% ở Cấp 1; khiếu nại cọc 100 INK."],
			["Nhóm 3 · 25%", "Đạo đức kiểm duyệt: bảo mật ẩn danh, không bỏ phiếu cho vụ mình tố cáo, không nhận tiền ngoài luồng, giữ 100 INK = 1 Pi."],
			["Điều kiện đạt", "Tổng ≥80/100 và đúng 100% câu bắt buộc về chống xung đột lợi ích. Sai câu bắt buộc là trượt dù điểm cao."],
			["Cooldown", "Mọi lần trượt khóa thi lại 72 giờ; bài dưới 90 giây bị gắn cờ bất thường. Không có phúc khảo."],
			["Cấp bậc", "Đỗ → LEVEL_1. Chấm chuẩn xác ổn định qua ca thật → LEVEL_2 (xét khiếu nại 100 INK) → LEVEL_3 (trọng tài, trọng số 80% cao nhất)."],
			["Ngôn ngữ & phân ca", "Chứng chỉ ghi danh sách ngôn ngữ đã thi đạt; ca kiểm duyệt/đánh giá bản dịch chỉ giao đúng ngôn ngữ đó để tránh đánh giá cảm tính."],
			["Hậu quả khi chốt VI PHẠM", "Bản gốc: tịch thu 1.100 INK, chia 20% tố cáo đúng (hoàn 20 INK) và 80% kiểm duyệt đúng, hoàn INK mở khóa theo Phương án A. Bản dịch: không hoàn tiền mở chương, gửi tác giả xem xét chấm dứt hợp đồng."]
		]
	}
}


static func open(app: Control, topic: String) -> void:
	var data: Dictionary = TOPICS.get(topic, TOPICS["economy"])
	var sheet: Dictionary = app.open_sheet(str(data.get("title", "Quy định")), 560.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UI.rule_note(str(data.get("intro", "")), "info"))
	for row in data.get("rows", []):
		var entry: Array = row
		var panel := UI.card(Vector4(11, 9, 11, 9), UITokens.SURFACE_ALT)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		col.add_child(UiKit.label(str(entry[0]), UITokens.T_BODY - 1, UITokens.TEXT, true))
		col.add_child(UiKit.wrap(str(entry[1]), UITokens.T_MICRO + 1, UITokens.TEXT_MUTED))
		box.add_child(panel)
	var footer: VBoxContainer = sheet["footer"]
	var go := UiKit.button("Mở Ví để xem số dư & cọc", false, UITokens.T_META + 1)
	go.pressed.connect(func() -> void:
		app.close_sheet()
		app.show_wallet_tab()
	)
	footer.add_child(go)
