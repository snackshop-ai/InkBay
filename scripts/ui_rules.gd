class_name UIRules
extends RefCounted

## Nguồn duy nhất cho các khối quy định dài.
## Màn hình chỉ hiển thị rule_note ngắn gắn với hành động, phần đầy đủ mở từ đây.

const TOPICS := {
	"economy": {
		"title": "Quy định kinh tế & chia quỹ",
		"intro": "Hệ thống khép kín: mọi khoản hoàn, chia và mở khóa đều lấy từ cọc/doanh thu thật. Không in thêm INK.",
		"rows": [
			["Tỷ giá chuẩn", "100 INK = 1 Pi, hiển thị cạnh mọi số dư và cọc."],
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
			["Ngưỡng mở phễu", "Đủ 5 độc giả khác nhau → vào Trung tâm Tố cáo; chưa đủ trong 30 ngày → hoàn 20 INK."],
			["Phễu 48h", "Cần ≥10 phiếu hợp lệ; thiếu thì tự gia hạn đúng 1 lần 48h; hết gia hạn vẫn thiếu → gỡ vụ và hoàn cọc."],
			["Rào chắn", "Người đã tố cáo không được bỏ phiếu vụ đó; huy hiệu Tác giả/Dịch giả không được kiểm duyệt."],
			["Đồng thuận ≥90%", "Kết quả sơ bộ; chưa chia INK, hệ thống gửi chi tiết cho tác giả."],
			["Khiếu nại 100 INK", "Tác giả phản biện kèm bằng chứng; xét lại bởi Cấp 2 & Cấp 3, hoặc 50% Cấp 1 nếu chưa có Cấp 2."],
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
