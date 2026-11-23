class_name AuthorOverviewData
extends RefCounted

## Không còn bảng số mẫu dùng chung. Mọi thống kê Tổng quan đọc trực tiếp từ
## tài khoản đang đăng nhập; tài khoản mới hiển thị đúng 0.
const INK_PER_PI := 100.0


static func pi_from_ink(ink: float) -> float:
	return maxf(0.0, ink) / INK_PER_PI
