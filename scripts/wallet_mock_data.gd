class_name WalletMockData
extends RefCounted

static func balances() -> Dictionary:
	return {
		"available_leaf": 2840.0,
		"locked_leaf": 1.0,
		"author_deposit_leaf": 160.0,
		"required_author_deposit_leaf": 200.0,
		"unlock_earnings_leaf": 1280.5,
		"reserve_pi": 125.0,
		"reserve_leaf": 25000.0,
		"daily_limit_pi": 10.0,
		"daily_used_pi": 0.0,
		"daily_key": Time.get_date_string_from_system()
	}

static func ledger() -> Array:
	return [
		{"id": "SW-4C91", "type": WalletTypes.TYPE_SWAP_IN, "label": "Đổi 2 Pi → 200 INK", "change": 200.0, "unit": "INK", "at": "Hôm nay · 09:12", "status": "Hoàn tất", "detail": "Đã quy đổi 2 Pi theo tỷ giá cố định 1 Pi = 100 INK."},
		{"id": "SW-2A10", "type": WalletTypes.TYPE_SWAP_OUT, "label": "Đổi 500 INK → 5 Pi", "change": -500.0, "unit": "INK", "at": "Hôm qua · 21:06", "status": "Hoàn tất", "detail": "500 INK được quy đổi thành 5 Pi. Quỹ đối ứng đã xác nhận."},
		{"id": "TR-931B", "type": WalletTypes.TYPE_TRANSLATOR_FEE, "label": "Trả trước dịch giả", "change": -100.0, "unit": "INK", "at": "Hôm qua · 16:34", "status": "Hoàn tất", "detail": "Phí xét duyệt hồ sơ và bản dịch thử. Tỷ lệ chia được thỏa thuận riêng với tác giả gốc."},
		{"id": "RV-7B12", "type": WalletTypes.TYPE_REVIEW_STAKE, "label": "Cọc đánh giá bản dịch", "change": -1.0, "unit": "INK", "at": "Hôm qua · 13:20", "status": "Chờ chốt phiên", "detail": "1 INK đang tạm khóa đến khi phiên đánh giá ẩn danh được chốt."},
		{"id": "RV-6A02", "type": WalletTypes.TYPE_REVIEW_POOL, "label": "Nhận chia bể đánh giá", "change": 7.5, "unit": "INK", "at": "20/11 · 11:18", "status": "Hoàn tất", "detail": "Phiên gồm bể thưởng cơ sở 100 INK và phần N INK đóng góp thêm; chia theo lượt đánh giá hợp lệ."},
		{"id": "UN-54DA", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Mở khóa chương truyện", "change": 12.0, "unit": "INK", "at": "20/11 · 09:42", "status": "Hoàn tất", "story": "Người Giữ Đèn Biển · Chương 8", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."},
		{"id": "UN-48BC", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Mở khóa chương bản dịch", "change": 8.5, "unit": "INK", "at": "19/11 · 20:15", "status": "Hoàn tất", "story": "Bản Đồ Những Ngày Đã Mất · Chương 4", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."},
		{"id": "SW-116F", "type": WalletTypes.TYPE_SWAP_IN, "label": "Đổi 5 Pi → 500 INK", "change": 500.0, "unit": "INK", "at": "19/11 · 10:05", "status": "Hoàn tất", "detail": "Đã quy đổi 5 Pi theo tỷ giá cố định 1 Pi = 100 INK."},
		{"id": "RV-18E3", "type": WalletTypes.TYPE_REVIEW_POOL, "label": "Chia bể đánh giá · 4 lượt", "change": 5.0, "unit": "INK", "at": "18/11 · 14:50", "status": "Hoàn tất", "detail": "Bể `(100 + N) INK`; phần thưởng được mô phỏng sau khi phiên đủ lượt hợp lệ."},
		{"id": "UN-09C1", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Doanh thu mở khóa bản dịch", "change": 15.0, "unit": "INK", "at": "17/11 · 22:30", "status": "Hoàn tất", "story": "Học Viện Bóng Đêm · Chương 12", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."}
	]
