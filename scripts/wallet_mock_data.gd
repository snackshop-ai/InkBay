class_name WalletMockData
extends RefCounted

static func balances() -> Dictionary:
	return {
		"available_leaf": 2840.0,
		"locked_leaf": 1.0,
		"unlock_earnings_leaf": 1280.5,
		"reserve_pi": 125.0,
		"reserve_leaf": 25000.0,
		"daily_limit_pi": 10.0,
		"daily_used_pi": 0.0,
		"daily_key": Time.get_date_string_from_system()
	}

## Lịch sử Nạp INK / Rút Pi mẫu: có đủ Hoàn thành, Đang chờ xử lý và
# Thất bại / Hoàn lại. Đây là bản ghi lịch sử, không cộng/trừ số dư khi nạp lại.
static func funding_history() -> Array:
	return [
		{
			"id": "WD-4D92", "type": WalletTypes.TYPE_INK_WITHDRAWAL,
			"label": "Rút 500 INK → 4,99 Pi về ví của tôi", "change": -500.0, "unit": "INK",
			"at": "23/11 · 09:15", "status": "Đang chờ xử lý",
			"detail": "Đã trừ 500 INK khả dụng; quy đổi 5,00 Pi, phí rút 0,01 Pi, thực nhận 4,99 Pi. Yêu cầu đang chờ cổng Pi xác nhận.",
			"ink_amount": 500.0, "gross_pi": 5.0, "fee_pi": 0.01, "net_pi": 4.99,
			"destination": WalletTypes.PI_WALLET_ADDRESS, "pending": true
		},
		{
			"id": "DP-5A72", "type": WalletTypes.TYPE_PI_DEPOSIT,
			"label": "Nạp 5 Pi → 500 INK", "change": 500.0, "unit": "INK",
			"at": "22/11 · 19:05", "status": "Hoàn thành",
			"detail": "Cổng Pi xác nhận 5 Pi và ghi có đúng 500 INK theo tỷ giá cố định 100 INK = 1 Pi.",
			"pi_paid": 5.0
		},
		{
			"id": "WD-9B41", "type": WalletTypes.TYPE_INK_WITHDRAWAL,
			"label": "Rút 200 INK → 1,99 Pi về ví của tôi", "change": -200.0, "unit": "INK",
			"at": "21/11 · 14:20", "status": "Hoàn thành",
			"detail": "Đã trừ 200 INK khả dụng; quy đổi 2,00 Pi, phí rút 0,01 Pi, thực nhận 1,99 Pi về ví Pi liên kết.",
			"ink_amount": 200.0, "gross_pi": 2.0, "fee_pi": 0.01, "net_pi": 1.99,
			"destination": WalletTypes.PI_WALLET_ADDRESS, "pending": false
		},
		{
			"id": "WD-2E07", "type": WalletTypes.TYPE_INK_WITHDRAWAL,
			"label": "Rút 50 INK → 0,49 Pi về ví của tôi", "change": -50.0, "unit": "INK",
			"at": "19/11 · 22:40", "status": "Thất bại / Hoàn lại",
			"detail": "Cổng Pi từ chối lệnh rút; 50 INK đã được hoàn đủ về số dư khả dụng, không phát sinh INK mới.",
			"ink_amount": 50.0, "gross_pi": 0.5, "fee_pi": 0.01, "net_pi": 0.49,
			"destination": WalletTypes.PI_WALLET_ADDRESS, "pending": false
		},
		{
			"id": "DP-1C38", "type": WalletTypes.TYPE_PI_DEPOSIT,
			"label": "Nạp 1 Pi → 100 INK", "change": 100.0, "unit": "INK",
			"at": "18/11 · 08:30", "status": "Hoàn thành",
			"detail": "Cổng Pi xác nhận 1 Pi và ghi có đúng 100 INK theo tỷ giá cố định 100 INK = 1 Pi.",
			"pi_paid": 1.0
		}
	]


static func ledger() -> Array:
	return funding_history() + [
		{"id": "SW-4C91", "type": WalletTypes.TYPE_SWAP_IN, "label": "Đổi 2 Pi → 200 INK", "change": 200.0, "unit": "INK", "at": "Hôm nay · 09:12", "status": "Hoàn tất", "detail": "Đã quy đổi 2 Pi theo tỷ giá cố định 1 Pi = 100 INK."},
		{"id": "SW-2A10", "type": WalletTypes.TYPE_SWAP_OUT, "label": "Đổi 500 INK → 5 Pi", "change": -500.0, "unit": "INK", "at": "Hôm qua · 21:06", "status": "Hoàn tất", "detail": "500 INK được quy đổi thành 5 Pi. Quỹ đối ứng đã xác nhận."},
		{"id": "TR-931B", "type": WalletTypes.TYPE_TRANSLATOR_FEE, "label": "Trả trước dịch giả", "change": -100.0, "unit": "INK", "at": "Hôm qua · 16:34", "status": "Hoàn tất", "detail": "Phí xét duyệt hồ sơ và bản dịch thử. Tỷ lệ chia được thỏa thuận riêng với tác giả gốc."},
		{"id": "RV-7B12", "type": WalletTypes.TYPE_REVIEW_STAKE, "label": "Cọc đánh giá bản dịch", "change": -1.0, "unit": "INK", "at": "Hôm qua · 13:20", "status": "Chờ chốt phiên", "detail": "1 INK đang tạm khóa đến khi phiên đánh giá ẩn danh được chốt."},
		{"id": "RV-6A02", "type": WalletTypes.TYPE_REVIEW_POOL, "label": "Nhận chia bể đánh giá", "change": 7.5, "unit": "INK", "at": "20/11 · 11:18", "status": "Hoàn tất", "detail": "Phiên gồm bể thưởng cơ sở 200 INK và phần N INK đóng góp thêm; chia theo lượt đánh giá hợp lệ."},
		{"id": "UN-54DA", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Mở khóa chương truyện", "change": 12.0, "unit": "INK", "at": "20/11 · 09:42", "status": "Hoàn tất", "story": "Người Giữ Đèn Biển · Chương 8", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."},
		{"id": "UN-48BC", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Mở khóa chương bản dịch", "change": 8.5, "unit": "INK", "at": "19/11 · 20:15", "status": "Hoàn tất", "story": "Bản Đồ Những Ngày Đã Mất · Chương 4", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."},
		{"id": "SW-116F", "type": WalletTypes.TYPE_SWAP_IN, "label": "Đổi 5 Pi → 500 INK", "change": 500.0, "unit": "INK", "at": "19/11 · 10:05", "status": "Hoàn tất", "detail": "Đã quy đổi 5 Pi theo tỷ giá cố định 1 Pi = 100 INK."},
		{"id": "RV-18E3", "type": WalletTypes.TYPE_REVIEW_POOL, "label": "Thù lao đánh giá · 1 phần chia", "change": 5.0, "unit": "INK", "at": "18/11 · 14:50", "status": "Hoàn tất", "detail": "Một phần chia từ quỹ thù lao đúng 200 INK lấy từ cọc ứng viên được chọn; cọc 1 INK của người chấm hoàn/mất riêng, không in thêm INK."},
		{"id": "UN-09C1", "type": WalletTypes.TYPE_UNLOCK_EARNING, "label": "Doanh thu mở khóa bản dịch", "change": 15.0, "unit": "INK", "at": "17/11 · 22:30", "status": "Hoàn tất", "story": "Học Viện Bóng Đêm · Chương 12", "detail": "Doanh thu được chia theo thỏa thuận của bản dịch."}
	]
