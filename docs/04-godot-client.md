# Client đọc truyện bằng Godot (tab Game)

Ứng dụng trong project này là **client đọc truyện chạy thật** trong Summer, không phải bản web.

## Cấu trúc

- `main.tscn` - một `Control` gắn `scripts/app.gd`; mọi giao diện dựng bằng code.
- `scripts/app.gd` - khung ứng dụng mobile: header gọn, thanh tab dưới cùng 4 mục, điều hướng màn chi tiết / trình đọc, modal ví.
- `scripts/nav_icon.gd` - icon tab vẽ bằng code (nhà, la bàn, sách, bánh răng).
- `scripts/store.gd` - trạng thái: nội dung, ví, chương đã mở khoá, tiến độ đọc, bình luận; lưu tại `user://netchu_save.json`.
- `scripts/ui_kit.gd` - bảng màu, font (Literata cho chữ đọc, Segoe UI cho giao diện), StyleBox, nút, badge.
- `scripts/cover.gd` - bìa truyện vẽ bằng gradient + glyph.
- `scripts/views/` - `home.gd` (Trang chủ), `discover.gd` (Khám phá), `library.gd` (Thư viện), `settings.gd` (Cài đặt), `story.gd`, `reader.gd`.
- `content/library.json` - truyện, thể loại, giá, tiêu đề chương, nội dung chương 1; các chương sau sinh từ mẫu.
- `fonts/Literata.ttf` - font serif có đủ dấu tiếng Việt (SIL OFL).

## Điều hướng kiểu mobile

Bốn tab dưới cùng: **Trang chủ** (đang đọc, nổi bật, mới cập nhật, gợi ý), **Khám phá** (tìm kiếm, lọc thể loại,
lưới bìa), **Thư viện** (tiến độ đọc, chương đã mở khoá), **Cài đặt** (nền đọc, cỡ chữ, giãn dòng, ví, xoá dữ liệu).
Trang truyện và trình đọc là màn chi tiết: ẩn tab bar, có nút quay lại riêng.

## Thêm truyện mới

Thêm một object vào `content/library.json` với các khoá: `id`, `slug`, `title`, `author`, `genre`, `tags`,
`synopsis`, `c1`, `c2` (màu bìa), `glyph`, `reads`, `rating`, `free_count`, `price`, `updated`,
`hero`, `place`, `chapters` (mảng tiêu đề), `body` (mảng đoạn văn của chương 1).

## Ví và mở khoá (mô phỏng)

`NetStore.unlock()` trừ ví và ghi một dòng sổ cái; `topup()` cộng ví sau khi trừ phí cổng 1,65%.
Chưa có backend: mọi số liệu nằm trong save cục bộ, xoá file save là về dữ liệu gốc.
