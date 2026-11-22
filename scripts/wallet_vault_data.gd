class_name WalletVaultData
extends RefCounted

const MEMBER_NAME := "Hạ Vũ"


static func reporters() -> Array:
	return [
		{"name": "Ngọc Hân"},
		{"name": "Minh Quân"},
		{"name": "Thu Trang"},
		{"name": "Bảo Long"},
		{"name": "Hà My"},
		{"name": "Đức Anh"},
		{"name": "Phương Linh"},
		{"name": "Gia Bảo"},
		{"name": "Khánh Vy"},
		{"name": "Tuấn Kiệt"}
	]


static func moderators() -> Array:
	return [
		{"anon_code": "C1-A7F", "tier": 1, "weight_permille": 1000, "stake_ink": 5.0},
		{"anon_code": "C1-K2M", "tier": 1, "weight_permille": 1000, "stake_ink": 5.0},
		{"anon_code": "C1-P9Q", "tier": 1, "weight_permille": 1000, "stake_ink": 5.0},
		{"anon_code": "C2-M3K", "tier": 2, "weight_permille": 1250, "stake_ink": 5.0},
		{"anon_code": "C2-T7V", "tier": 2, "weight_permille": 1250, "stake_ink": 5.0},
		{"anon_code": "C2-D4R", "tier": 2, "weight_permille": 1250, "stake_ink": 5.0},
		{"anon_code": "C3-X9P", "tier": 3, "weight_permille": 1500, "stake_ink": 5.0},
		{"anon_code": "C3-N6B", "tier": 3, "weight_permille": 1500, "stake_ink": 5.0},
		{"anon_code": "C3-H2L", "tier": 3, "weight_permille": 1500, "stake_ink": 5.0}
	]


static func seed(now: int) -> Dictionary:
	var translation := [
		{
			"id": "tx_bando_04",
			"story_id": "s3",
			"story_title": "Bản Đồ Những Ngày Đã Mất",
			"chapter_label": "Chương 4 · bản dịch tiếng Anh",
			"amount_ink": 240.0,
			"earned_at": now - 52 * 86400,
			"status": WalletVaultTypes.TX_LOCKED,
			"readers": [
				{"name": "Ngọc Hân", "paid_ink": 30.0},
				{"name": "Minh Quân", "paid_ink": 30.0},
				{"name": "Thu Trang", "paid_ink": 30.0},
				{"name": "Bảo Long", "paid_ink": 30.0},
				{"name": "Hà My", "paid_ink": 30.0},
				{"name": "Đức Anh", "paid_ink": 30.0},
				{"name": "Phương Linh", "paid_ink": 30.0},
				{"name": "Gia Bảo", "paid_ink": 30.0}
			],
			"note": "Doanh thu 70% phần tác giả gốc từ 8 lượt mở khóa bản dịch. Khóa đủ 90 ngày để rà soát tố cáo."
		},
		{
			"id": "tx_hocvien_12",
			"story_id": "s5",
			"story_title": "Học Viện Bóng Đêm",
			"chapter_label": "Chương 12 · bản dịch tiếng Anh",
			"amount_ink": 86.5,
			"earned_at": now - 21 * 86400,
			"status": WalletVaultTypes.TX_LOCKED,
			"readers": [
				{"name": "Khánh Vy", "paid_ink": 20.0},
				{"name": "Tuấn Kiệt", "paid_ink": 20.0},
				{"name": "Lan Chi", "paid_ink": 20.0},
				{"name": "Hoài Nam", "paid_ink": 20.0},
				{"name": "Mỹ Duyên", "paid_ink": 6.5}
			],
			"note": "Bản dịch đang trong thời gian khóa 90 ngày. Nếu bị kết luận vi phạm, áp dụng Phương án A: hoàn INK mở khóa cho độc giả."
		},
		{
			"id": "tx_nguoiden_08",
			"story_id": "s1",
			"story_title": "Người Giữ Đèn Biển",
			"chapter_label": "Chương 8 · bản dịch tiếng Anh",
			"amount_ink": 96.0,
			"earned_at": now - 104 * 86400,
			"status": WalletVaultTypes.TX_RELEASED,
			"released_at": now - 14 * 86400,
			"readers": [
				{"name": "Ngọc Hân", "paid_ink": 16.0},
				{"name": "Minh Quân", "paid_ink": 16.0},
				{"name": "Thu Trang", "paid_ink": 16.0},
				{"name": "Bảo Long", "paid_ink": 16.0},
				{"name": "Hà My", "paid_ink": 16.0},
				{"name": "Đức Anh", "paid_ink": 16.0}
			],
			"note": "Đã đủ 90 ngày sạch vi phạm — doanh thu đã mở khóa sang số dư khả dụng."
		}
	]
	var reports := [
		{
			"id": "rp_suongmu",
			"story_title": "Sương Mù Trên Bến Cảng",
			"reason": "Đạo nhái",
			"deposit_ink": 20.0,
			"opened_at": now - 12 * 86400,
			"status": WalletVaultTypes.REPORT_COLLECTING,
			"readers": [
				{"name": "Ngọc Hân", "at": now - 12 * 86400},
				{"name": "Minh Quân", "at": now - 9 * 86400},
				{"name": "Thu Trang", "at": now - 4 * 86400}
			],
			"note": "Đang gom tố cáo trong cửa sổ 30 ngày. Cần 5 độc giả khác nhau để mở phễu Cấp 1."
		},
		{
			"id": "rp_kesan",
			"story_title": "Kẻ Săn Ký Ức",
			"reason": "Vi phạm bản quyền",
			"deposit_ink": 20.0,
			"opened_at": now - 9 * 86400,
			"status": WalletVaultTypes.REPORT_OPEN,
			"readers": [
				{"name": "Bảo Long", "at": now - 9 * 86400},
				{"name": "Hà My", "at": now - 8 * 86400},
				{"name": "Đức Anh", "at": now - 7 * 86400},
				{"name": "Phương Linh", "at": now - 6 * 86400},
				{"name": "Gia Bảo", "at": now - 5 * 86400}
			],
			"note": "Đã đủ 5 độc giả, hồ sơ chuyển lên Trung tâm Tố cáo và mở phễu 48 giờ."
		},
		{
			"id": "rp_thanhpho",
			"story_title": "Thành Phố Không Ngủ",
			"reason": "Nội dung cấm",
			"deposit_ink": 20.0,
			"opened_at": now - 34 * 86400,
			"status": WalletVaultTypes.REPORT_EXPIRED,
			"readers": [
				{"name": "Khánh Vy", "at": now - 34 * 86400},
				{"name": "Tuấn Kiệt", "at": now - 30 * 86400}
			],
			"note": "Quá 30 ngày mà chỉ có 2/5 độc giả. Cửa sổ đã đóng và hoàn 100% cọc 20 INK."
		}
	]
	var appeal := {
		"id": "ap_hocvien",
		"story_title": "Học Viện Bóng Đêm",
		"chapter_label": "Chương 12 · bản dịch tiếng Anh",
		"deposit_ink": 100.0,
		"story_deposit_ink": 1000.0,
		"status": WalletVaultTypes.APPEAL_PENDING,
		"consensus_permille": 920,
		"route": "Cấp 2 & Cấp 3 xét duyệt lại",
		"reason": "Tác giả chính chủ đã đăng song song trên Web2 và Inkwell, có mã xác minh trong phần mô tả tài khoản Web2.",
		"evidence": "Nhật ký chỉnh sửa bản thảo, mốc thời gian đăng tải và mã xác minh INKWELLA7F9.",
		"opened_at": now - 2 * 86400,
		"decided_at": 0,
		"settlement": {}
	}
	var stakes := [
		{"id": "st_hocvien", "story_title": "Học Viện Bóng Đêm", "amount_ink": 600.0, "started_at": now - 27 * 86400, "ends_at": now + 18 * 86400, "status": WalletVaultTypes.STAKE_ACTIVE},
		{"id": "st_kesan", "story_title": "Kẻ Săn Ký Ức", "amount_ink": 250.0, "started_at": now - 27 * 86400, "ends_at": now + 3 * 86400, "status": WalletVaultTypes.STAKE_ACTIVE}
	]
	var ledger := [
		{"id": "VD-TIP1", "type": WalletVaultTypes.TYPE_TIP, "label": "Tip trực tiếp · Chương 8", "change": 25.0, "at": "Hôm nay · 08:42", "at_unix": now - 3600, "status": "Hoàn tất", "detail": "Độc giả Ngọc Hân tip trực tiếp cho tác giả. Tip cộng thẳng vào số dư khả dụng, không khóa 90 ngày.", "story": "Người Giữ Đèn Biển"},
		{"id": "VD-TXL1", "type": WalletVaultTypes.TYPE_TRANSLATION_LOCK, "label": "Doanh thu bản dịch vào khóa 90 ngày", "change": -240.0, "at": WalletVaultEngine.date_label(now - 52 * 86400), "at_unix": now - 52 * 86400, "status": "Đang khóa", "detail": "8 lượt mở khóa bản dịch, phần tác giả gốc 240 INK bị giữ trong khóa 90 ngày để rà soát, chưa vào số dư khả dụng.", "story": "Bản Đồ Những Ngày Đã Mất", "bucket": WalletVaultTypes.BUCKET_TRANSLATION},
		{"id": "VD-TXL2", "type": WalletVaultTypes.TYPE_TRANSLATION_RELEASE, "label": "Mở khóa doanh thu bản dịch · Người Giữ Đèn Biển", "change": 96.0, "at": WalletVaultEngine.date_label(now - 14 * 86400), "at_unix": now - 14 * 86400, "status": "Đã mở khóa", "detail": "Hết 90 ngày sạch vi phạm: 96 INK từ Chương 8 chuyển từ khóa 90 ngày sang số dư khả dụng.", "story": "Người Giữ Đèn Biển", "bucket": WalletVaultTypes.BUCKET_TRANSLATION},
		{"id": "VD-RP1", "type": WalletVaultTypes.TYPE_REPORT_LOCK, "label": "Cọc tố cáo · Sương Mù Trên Bến Cảng", "change": -20.0, "at": WalletVaultEngine.date_label(now - 12 * 86400), "at_unix": now - 12 * 86400, "status": "Đang gom", "detail": "Cọc 20 INK cho vụ tố cáo đạo nhái. Cửa sổ gom 30 ngày, cần 5 độc giả khác nhau.", "story": "Sương Mù Trên Bến Cảng", "bucket": WalletVaultTypes.BUCKET_REPORT},
		{"id": "VD-RP2", "type": WalletVaultTypes.TYPE_REPORT_LOCK, "label": "Cọc tố cáo · Kẻ Săn Ký Ức", "change": -20.0, "at": WalletVaultEngine.date_label(now - 9 * 86400), "at_unix": now - 9 * 86400, "status": "Đã mở phễu", "detail": "Đủ 5 độc giả, hồ sơ vào phễu 48 giờ với tối thiểu 10 phiếu hợp lệ.", "story": "Kẻ Săn Ký Ức", "bucket": WalletVaultTypes.BUCKET_REPORT},
		{"id": "VD-RP3", "type": WalletVaultTypes.TYPE_REPORT_REFUND, "label": "Hoàn cọc tố cáo · quá 30 ngày", "change": 20.0, "at": WalletVaultEngine.date_label(now - 3 * 86400), "at_unix": now - 3 * 86400, "status": "Đã hoàn", "detail": "Thành Phố Không Ngủ chỉ đạt 2/5 độc giả trong 30 ngày. Hoàn 100% cọc 20 INK về số dư khả dụng.", "story": "Thành Phố Không Ngủ", "bucket": WalletVaultTypes.BUCKET_REPORT},
		{"id": "VD-AP1", "type": WalletVaultTypes.TYPE_APPEAL_LOCK, "label": "Cọc khiếu nại · Học Viện Bóng Đêm", "change": -100.0, "at": WalletVaultEngine.date_label(now - 2 * 86400), "at_unix": now - 2 * 86400, "status": "Chờ xét lại", "detail": "Kết quả Cấp 1 đạt 92% đồng thuận. Tác giả đặt cọc 100 INK để Cấp 2 & Cấp 3 xét duyệt lại.", "story": "Học Viện Bóng Đêm", "bucket": WalletVaultTypes.BUCKET_APPEAL},
		{"id": "VD-SPLIT1", "type": WalletVaultTypes.TYPE_REPORTER_SHARE, "label": "Chia quỹ vi phạm · người tố cáo đúng", "change": 42.0, "at": WalletVaultEngine.date_label(now - 41 * 86400), "at_unix": now - 41 * 86400, "status": "Hoàn tất", "detail": "Vụ Người Giữ Đèn Biển: 220 INK chia đều 10 người tố cáo đúng, cộng hoàn 20 INK cọc gốc mỗi người.", "story": "Người Giữ Đèn Biển"},
		{"id": "VD-SPLIT2", "type": WalletVaultTypes.TYPE_MODERATOR_SHARE, "label": "Chia quỹ vi phạm · kiểm duyệt viên", "change": 122.33, "at": WalletVaultEngine.date_label(now - 41 * 86400), "at_unix": now - 41 * 86400, "status": "Hoàn tất", "detail": "880 INK chia theo trọng số cấp bậc cho 9 phiếu đúng, kèm hoàn 100% cọc kiểm duyệt 5 INK mỗi người. Phiếu C3-X9P 1,5x nhận 117,33 + 5 INK.", "story": "Người Giữ Đèn Biển", "anon_codes": ["C1-A7F", "C1-K2M", "C1-P9Q", "C2-M3K", "C2-T7V", "C2-D4R", "C3-X9P", "C3-N6B", "C3-H2L"]},
		{"id": "VD-ST1", "type": WalletVaultTypes.TYPE_STAKE_LOCK, "label": "Stake INK · Học Viện Bóng Đêm", "change": -600.0, "at": WalletVaultEngine.date_label(now - 27 * 86400), "at_unix": now - 27 * 86400, "status": "Đang stake", "detail": "Stake 600 INK trong 45 ngày. Hết kỳ hoặc rút hợp lệ được hoàn 100% INK gốc, không in thêm thưởng.", "story": "Học Viện Bóng Đêm", "bucket": WalletVaultTypes.BUCKET_STAKE},
		{"id": "VD-ST2", "type": WalletVaultTypes.TYPE_STAKE_LOCK, "label": "Stake INK · Kẻ Săn Ký Ức", "change": -250.0, "at": WalletVaultEngine.date_label(now - 27 * 86400), "at_unix": now - 27 * 86400, "status": "Đang stake", "detail": "Stake 250 INK trong 30 ngày. Tài khoản không thể tự stake cho truyện do chính mình làm tác giả.", "story": "Kẻ Săn Ký Ức", "bucket": WalletVaultTypes.BUCKET_STAKE}
	]
	for row in ledger:
		row["category"] = WalletVaultEngine.category_for(str(row.get("type", "")))
		row["pi"] = WalletVaultEngine.to_pi(absf(float(row.get("change", 0.0))))
	return {
		"seeded": true,
		"seeded_at": now,
		"translation": translation,
		"reports": reports,
		"appeal": appeal,
		"stakes": stakes,
		"ledger": ledger
	}
