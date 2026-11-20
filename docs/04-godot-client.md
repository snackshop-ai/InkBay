# Client đọc truyện bằng Godot (tab Game)

Ứng dụng trong project này là **client đọc truyện chạy thật** trong Summer, không phải bản web.

## Cấu trúc

- `main.tscn` - một `Control` gắn `scripts/app.gd`; mọi giao diện dựng bằng code.
- `scripts/app.gd` - shell mobile 390 × 844: khung máy, thanh trạng thái, thanh tab nổi dưới cùng, điều hướng màn chi tiết / trình đọc, toast và bottom sheet.
- `scripts/mobile/` - `m_ui.gd` (helper mobile), `m_explore.gd`, `m_library.gd`, `m_studio.gd`, `m_wallet.gd` — bốn tab chính.
- `scripts/nav_icon.gd` - icon tab vẽ bằng code (la bàn, sách, bút, ví; thêm icon tìm kiếm).
- `scripts/store.gd` - trạng thái: nội dung, ví, chương đã mở khoá, tiến độ đọc, bình luận; lưu tại `user://netchu_save.json`.
- `scripts/ui_kit.gd` - bảng màu, font (Literata cho chữ đọc, Segoe UI cho giao diện), StyleBox, nút, badge.
- `scripts/cover.gd` - bìa truyện vẽ bằng gradient + glyph.
- `scripts/views/` - `discover.gd` (tìm kiếm), `settings.gd` (cài đặt), `story.gd` (trang truyện), `reader.gd` (trình đọc). Các view desktop cũ vẫn giữ trong repo nhưng không nằm trên luồng chính.
- `content/library.json` - truyện, thể loại, giá, tiêu đề chương, nội dung chương 1; các chương sau sinh từ mẫu.
- `fonts/Literata.ttf` - font serif có đủ dấu tiếng Việt (SIL OFL).

## Điều hướng kiểu mobile

Bốn tab dưới cùng, tối ưu cho một tay:

- **Khám phá** — tìm kiếm, thể loại, truyện đang hot, tác giả nổi bật, Story Pass / Read-to-Earn, mới cập nhật và lưới gợi ý.
- **Tủ sách & Pass** — đang đọc, đã lưu, Story Pass / NFT hội viên và chương tải offline.
- **Sáng tác** — chọn tài khoản tác giả, doanh thu 7 ngày, XP / hạng tuần, tạo truyện, sửa truyện, đăng chương, đặt giá mở khoá & Pass, yêu cầu rút tiền và đối soát.
- **Ví & Thưởng** — số dư READ / USDC / ví mua chương, chuỗi đọc 7 ngày, XP chờ chốt và nút Claim, lịch sử giao dịch, cài đặt đọc.

Trang truyện, tìm kiếm, cài đặt và trình đọc là màn chi tiết: ẩn thanh tab, có nút quay lại riêng. Trình đọc dùng chrome giấy ấm cố định và bốn nền đọc (giấy sáng, sepia, tối, đêm).

## Thêm truyện mới

Thêm một object vào `content/library.json` với các khoá: `id`, `slug`, `title`, `author`, `genre`, `tags`,
`synopsis`, `c1`, `c2` (màu bìa), `glyph`, `reads`, `rating`, `free_count`, `price`, `updated`,
`hero`, `place`, `chapters` (mảng tiêu đề), `body` (mảng đoạn văn của chương 1).

## Ví và mở khoá (mô phỏng)

`NetStore.unlock()` trừ ví và ghi một dòng sổ cái; `topup()` cộng ví sau khi trừ phí cổng 1,65%.
Chưa có backend: mọi số liệu nằm trong save cục bộ, xoá file save là về dữ liệu gốc.

## Tác giả tự đăng

`NetStore.add_story()` thêm truyện mới (lưu trong `custom_stories` của save), `add_chapter()` đăng chương,
`update_story()` đổi tiêu đề / tóm tắt / giá mở khoá / giá Pass. Tác giả nhận 88% mỗi giao dịch; phần còn lại
được giữ 10 ngày để đối soát trước khi rút.

Dữ liệu mẫu đầu tiên có 3 truyện đang đọc, 2 truyện đã lưu, 3 Story Pass / NFT, 3 chương offline, 1.240 READ,
18,50 USDC và 4.820 XP chờ chốt để mọi tab có nội dung ngay khi mở.
