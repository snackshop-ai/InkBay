# Client đọc truyện bằng Godot (tab Game)

Ứng dụng trong project này là **client đọc truyện chạy thật** trong Summer, không phải bản web.

## Cấu trúc

- `main.tscn` - một `Control` gắn `scripts/app.gd`; mọi giao diện dựng bằng code.
- `scripts/app.gd` - shell mobile 390 × 844: khung máy, thanh trạng thái, thanh tab nổi dưới cùng, điều hướng màn chi tiết / trình đọc, toast và bottom sheet. Mọi bottom sheet dùng cùng bề ngang với dock/cột nội dung (desktop tối đa 760 px, mobile tối đa 720 px), căn giữa theo khung ứng dụng và cuộn nội dung khi thiếu chiều cao.
- `scripts/mobile/` - `m_ui.gd` (helper mobile), `m_explore.gd`, `m_library.gd`, `m_studio.gd`, `m_wallet.gd` — bốn tab chính.
- `scripts/nav_icon.gd` - icon tab vẽ bằng code (la bàn, sách, bút, ví; thêm icon tìm kiếm).
- `scripts/store.gd` - trạng thái: nội dung, ví, chương đã mở khoá, tiến độ đọc, bình luận; lưu tại `user://netchu_save.json`.
- `scripts/ui_kit.gd` - bảng màu, font (Literata cho chữ đọc, Segoe UI cho giao diện), StyleBox, nút, badge.
- `scripts/cover.gd` - bìa truyện vẽ bằng gradient + glyph.
- `scripts/views/` - `discover.gd` (tìm kiếm), `settings.gd` (cài đặt), `story.gd` (trang truyện), `reader.gd` (trình đọc). Các view desktop cũ vẫn giữ trong repo nhưng không nằm trên luồng chính.
- `content/library.json` - truyện, thể loại, giá, tiêu đề chương, nội dung chương 1; các chương sau sinh từ mẫu.
- `fonts/Literata.ttf` - font serif có đủ dấu tiếng Việt (SIL OFL).

## Điều hướng kiểu mobile

Năm tab dưới cùng, tối ưu cho một tay:

- **Khám phá** — tìm kiếm, thể loại, truyện đang hot, tác giả nổi bật, mới cập nhật và lưới gợi ý.
- **Tủ sách** — đang đọc, đã lưu, chương đã mở khoá và chương tải offline.
- **Sáng tác** — Creator Studio: chọn tài khoản tác giả, doanh thu 7 ngày, XP / hạng tuần, tạo truyện, sửa truyện, đăng chương, đặt giá mở khoá theo chương, tuyển dịch giả và tỷ lệ chia, yêu cầu rút INK và đối soát.
- **Ví** — tổng tài sản INK, Nạp INK, Quy đổi INK, Rút Pi về ví, Tip / Stake / Khoản cọc / Sổ cái. Pi chỉ xuất hiện ở cổng nạp, quy đổi và rút. Dưới Tổng tài sản là khu **Khu vực sáng tác & dịch thuật** với 4 thẻ vai trò (Author Studio, Trung tâm Dịch giả, Người kiểm duyệt, Người đánh giá): bấm **Xem** mở bảng Nguyên tắc / Chức năng / Phúc lợi, bấm **Đã rõ** mới vào màn hình chức năng (Tác giả → Sáng tác; Dịch giả → thi chứng chỉ nếu chưa có, ngược lại Trung tâm Dịch giả; Người kiểm duyệt → thi chứng chỉ ngôn ngữ bản địa nếu chưa có, rồi bài thi kiểm duyệt; Người đánh giá → thi chứng chỉ ngôn ngữ bản địa nếu chưa có, rồi Trung tâm Đánh giá).
- **Hồ sơ** — hồ sơ, huy hiệu vai trò, bảng mô phỏng & kiểm thử (đổi tự do Độc giả / Dịch giả / Tác giả), kiểm duyệt, thẩm định ngôn ngữ, thành tích, cài đặt.

Trang truyện, tìm kiếm, cài đặt và trình đọc là màn chi tiết: ẩn thanh tab, có nút quay lại riêng. Trình đọc dùng chrome giấy ấm cố định và bốn nền đọc (giấy sáng, sepia, tối, đêm).

## Thêm truyện mới

Thêm một object vào `content/library.json` với các khoá: `id`, `slug`, `title`, `author`, `genre`, `tags`,
`synopsis`, `c1`, `c2` (màu bìa), `glyph`, `reads`, `rating`, `free_count`, `price`, `updated`,
`hero`, `place`, `chapters` (mảng tiêu đề), `body` (mảng đoạn văn của chương 1).

## Ví và mở khoá (mô phỏng)

INK là đơn vị tiền tệ duy nhất trong ứng dụng. `WalletVaultState.unlock_chapter_leaf()` trừ INK khả dụng,
ghi một dòng sổ cái và chia doanh thu ngay khi mở khoá chương. Nạp Pi ở cổng nạp ghi có đúng
`số Pi × 100 INK` (tỷ giá cố định 1 Pi = 100 INK); quy đổi INK về Pi là chiều ngược lại; rút Pi chỉ chuyển về ví Pi đã liên kết.
Chưa có backend: mọi số liệu nằm trong save cục bộ, xoá file save là về dữ liệu gốc.

## Doanh thu và vai trò

- Nền tảng luôn nhận 10% doanh thu mở khoá chương.
- Bản gốc: tác giả 90%, nền tảng 10%.
- Bản dịch: tác giả chốt tỷ lệ khi tuyển dịch giả (mặc định 60% tác giả / 30% dịch giả), cộng 10% nền tảng.
- Ký quỹ theo từng tác phẩm: 1.000 INK trong 90 ngày; không còn ký quỹ 100 Pi ở cấp tài khoản.
- Vai trò là lựa chọn mô phỏng: đổi giữa Độc giả / Dịch giả / Tác giả không mất phí và mở đúng bộ chức năng tương ứng.
- Huy hiệu Dịch giả thật chỉ bật khi có chứng chỉ `ACTIVE` cho cặp ngôn ngữ; nếu chưa thi, hồ sơ ghi rõ "Dịch giả · mô phỏng" và "Chưa có chứng chỉ dịch".

## Chứng chỉ Dịch giả Ngôn ngữ

- Màn `MTranslatorCertView` (mở từ Hồ sơ → thẻ "Chứng chỉ Dịch giả Ngôn ngữ", hoặc từ Trung tâm Dịch giả khi bị chặn ứng tuyển).
- Ba cặp mở đề: `en-vi`, `zh-vi`, `ja-vi`; `ko-vi`, `fr-vi` để "Chưa mở đề". Đề bốc 4 câu Phần 1, 2 câu Phần 2, 1 đoạn Phần 3; `seenQuestionIds` + `shuffleSeed` loại câu đã gặp khi thi lại.
- Trọng số 35% (sắc thái, xưng hô, thành ngữ) / 25% (sửa lỗi dịch máy) / 40% (thực hành dịch, rubric 4 × 25).
- Đạt khi tổng ≥ 80/100 và hai tiêu chí Sát nghĩa, Không dịch máy đều > 12/25. Vùng biên 75–79 không dính điểm liệt được ẩn danh chuyển 3 thẩm định viên Bậc 2–3 (độc giả thuần túy) chấm chéo.
- Miễn phí, không phát INK; mọi lần trượt khoá thi lại đúng 72 giờ. Bài nộp dưới 150 giây hoặc nhập quá nhanh bị gắn cờ bất thường.
- Trạng thái: `ACTIVE` (được ứng tuyển đúng cặp), `PROBATION`, `REVOKED_SUSPENDED`. Ứng tuyển bài test của tác giả bị chặn nếu cặp đó chưa `ACTIVE`.
- Ngăn mô phỏng có sẵn: Đỗ (≥ 80), Trượt, Điểm liệt dù tổng cao, Vùng biên 77,5, PROBATION, REVOKED, xoá hồ sơ.
- Mã nguồn: `translator_cert_types.gd`, `cert_question_bank.gd`, `translator_cert_engine.gd` (hàm thuần), `translator_cert_state.gd` (lưu `user://translator_cert_save.json`), `mobile/translator_cert_components.gd`, `mobile/m_translator_cert.gd`.

## Tác giả tự đăng

`Store.add_story()` thêm truyện mới (lưu trong `custom_stories` của save), `add_chapter()` đăng chương,
`update_story()` đổi tiêu đề / tóm tắt / giá mở khoá chương. Doanh thu vào ví demo của tác giả/dịch giả và
`store.platform_revenue_ink`, rút được sau khi đối soát.

Dữ liệu mẫu đầu tiên có 3 truyện đang đọc, 2 truyện đã lưu, 3 chương offline và 1.840 INK khả dụng
để mọi tab có nội dung ngay khi mở.

## Chứng chỉ Kiểm duyệt viên

- Màn `MModeratorCertView` mở từ Hồ sơ → thẻ "Chứng chỉ Kiểm duyệt viên"; Trung tâm Tố cáo chỉ mở ca khi hồ sơ có chứng chỉ từ `LEVEL_1` và không bị đình chỉ.
- Chỉ độc giả thuần tuý dự thi: hồ sơ mang huy hiệu Tác giả hoặc Dịch giả bị khoá quyền thi; nếu đã có chứng chỉ rồi mới nhận huy hiệu thì tự động dừng nhận ca mới (`SUSPENDED`).
- Ba nhóm năng lực: 45% quy chuẩn, xác thực chính chủ và 3 nhóm lỗi bản dịch; 30% phễu tố cáo – khiếu nại; 25% đạo đức và chống xung đột lợi ích. Đề 10 câu, thêm 1 câu ngôn ngữ cho mỗi ngôn ngữ đã chọn.
- Đạt khi ≥ 80/100 và đúng 100% câu bắt buộc (không bỏ phiếu cho vụ mình tố cáo; dừng ca khi nhận huy hiệu mới); sai câu bắt buộc là trượt dù tổng điểm cao.
- Miễn phí, không phát INK thưởng; trượt khoá thi lại đúng 72 giờ; bài nộp dưới 90 giây bị gắn cờ bất thường.
- Cấp bậc `LEVEL_1 / LEVEL_2 / LEVEL_3` kèm `certifiedLanguages` để phân ca đúng ngôn ngữ; `SUSPENDED` khi vi phạm quy tắc kiểm duyệt hoặc khi trở thành Tác giả/Dịch giả.
- Ngăn mô phỏng: Đỗ, Trượt, Sai câu bắt buộc dù điểm cao, thăng Cấp 2 / Cấp 3, Đình chỉ, đổi vai trò Tác giả / Độc giả, xoá hồ sơ.
- Mã nguồn: `moderator_cert_types.gd`, `mod_cert_question_bank.gd`, `moderator_cert_engine.gd` (hàm thuần), `moderator_cert_state.gd` (lưu `user://moderator_cert_save.json`), `mobile/moderator_cert_components.gd`, `mobile/m_moderator_cert.gd`.
