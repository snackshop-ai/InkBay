# INKBAY — Đặc tả cơ chế, dòng tiền và giao diện (bản đối chiếu code/UI)

Tài liệu này là bảng chuẩn để đối chiếu từng mục với code và giao diện đang chạy.
Mỗi mục ghi kèm tệp nguồn để tra chéo.

## 0. Nguyên tắc bất biến

1. Nội dung: chỉ `NOVEL` (truyện chữ) và `COMIC` (truyện tranh). Không có bất kỳ thành phần audio nào
   (không `AudioStream`, không `AudioServer`, không TTS, không nút nghe). `scripts/validate_chapter_update.gd`
   từ chối `AUDIO_KEYS`.
2. Tiền: tỷ giá cố định `100 INK = 1 Pi` (`WalletVaultTypes.RATE_INK_PER_PI = 100.0`). Không in INK thưởng ảo;
   mọi khoản chia, hoàn, thu hồi đều lấy từ INK thật đã có trên sổ cái.
3. Làm tròn: `floor` ở mức quỹ và mức từng phần; phần dư ghi vào "Quỹ dư đối soát" kèm mã `RCN-*`;
   kết quả chia luôn `balanced = true`.
4. Màu: nền `#071120` / `#0B192C`, chữ `#FFFFFF`, nhấn vàng `#F5C542`.
5. Ngôn ngữ: mặc định `en`; `appLanguage` là ngữ cảnh toàn cục đổi tại Hồ sơ; 3 lớp tách biệt
   (`appLanguage` / chứng chỉ ngôn ngữ bản địa + dịch thuật + đánh giá / `originalLanguage` + `targetLanguage` của tác phẩm).
6. Điều hướng: `nav_history` trong `scripts/app.gd`; nút Quay lại trả về đúng màn trước đó.

## 1. Ví 3 phần, Tip, khóa 90 ngày, cọc 1.000 INK, chia 20% / 80%

### 1.1 Thẻ tổng tài sản (`scripts/mobile/wallet_vault_components.gd`)

| Phần | Hiển thị | Nút |
|---|---|---|
| 1. Tổng tài sản | khả dụng + bị khóa, kèm ẩn/hiện | ẩn/hiện số dư |
| 2. Số dư khả dụng | số INK + `≈ x Pi · rút được ngay` | `＋ Nạp INK`, `↗ Rút Pi về ví của tôi` |
| 3. Số dư bị khóa | tổng INK đang giữ + số khoản | `Xem chi tiết` |

- Ngăn khóa (`WalletVaultTypes.BUCKET_*`): `tip`, `translation_90d`, `story_deposit_90d`,
  `report_deposit_30d`, `appeal_100`, `stake_ink`. Mỗi dòng: nhãn, số INK, hạn, trạng thái.
- Nạp: nhập INK → xem trước quy đổi Pi → `Xác nhận đã thanh toán · Nạp INK`.
- Quy đổi: `Xác nhận quy đổi`. Rút: phí `0,01 Pi` → `Xác nhận rút Pi về ví của tôi`.
- Lịch sử biến động INK (`scripts/mobile/ink_ledger_history.gd`, `scripts/ink_ledger_engine.gd`):
  - Hai lớp lọc: 5 nhóm nguồn (Tất cả / Mở khóa & Mã mời 1% / Tip & Nạp rút / Cọc, Đánh giá & Tố cáo / Stake & 90 ngày)
    và 8 trạng thái (Tất cả / Khả dụng / Đang khóa 90 ngày / Chờ đối soát bổ sung / Đã hoàn trả do vi phạm / Đã thu hồi / Hoàn tất / Đang stake).
  - Mỗi dòng: loại giao dịch, số INK (`+` / `−` / `Khóa`), quy đổi Pi, vùng số dư bị tác động (khả dụng / bị khóa), thời điểm và mã giao dịch;
    bấm cả dòng hoặc `Xem chi tiết` mở sheet giải thích cách tính, nguồn INK thật, mốc 90 ngày / 24 giờ và trạng thái.
  - Làm tròn XUỐNG 0,01 INK. Doanh thu tác giả/dịch giả ghi thẳng vào Số dư bị khóa 90 ngày (không trừ khả dụng);
    dòng chỉ ghi mốc xử lý và dòng ngoài ví không đổi số dư. `Biến động ròng của các dòng đang xem` không phải số dư hiện tại.
  - Bản TypeScript độc lập trong `webapp/exam/src/wallet/` (`inkLedgerTypes.ts`, `inkLedgerEngine.ts`, `inkLedgerData.ts`,
    `WalletInkHistorySection.tsx`) áp dụng cùng quy tắc và hỗ trợ `en` / `vi`.
- Khối "Chờ đối soát bổ sung" (`wallet_funding_components.gd`): tổng INK còn thiếu phải hoàn cho độc giả.

### 1.2 Tip trực tiếp

- Nguồn: nút `Ủng hộ` ở trình đọc (`scripts/views/reader.gd`) và trang truyện.
- Luồng: chọn số INK → `Tip` → cộng ngay vào Số dư khả dụng.
- Quy tắc: không khóa 90 ngày, không nằm trong diện hoàn trả khi tác phẩm/bản dịch vi phạm.

### 1.3 Mở khóa chương & doanh thu khóa 90 ngày

- Giá mở khóa từng chương (`Giá mở khóa`, 0 = miễn phí). CTA: `Mở khóa ngay · x INK`; thiếu tiền → `Nạp thêm INK`.
- Doanh thu mở khóa vào ngăn `translation_90d`, khóa 90 ngày. Tỷ lệ chia do **tác giả đặt trong tin tuyển**:
  nền tảng cố định 10%, dịch giả 10–80% theo bước 1%, tác giả nhận 90% còn lại (bản gốc 90/10, không có dịch giả).
- Bản dịch chưa có tin tuyển/hợp đồng kèm tỷ lệ → chặn mở khóa (`split_unset`), không tự áp 60/30.
- Làm tròn xuống 0,01 INK cho dịch giả và nền tảng, phần dư cộng cho tác giả để tổng luôn bằng giá chương.
- Tip trực tiếp: người nhận nhận 100%, không chia tỷ lệ và không trừ 10% nền tảng.
- Đủ 90 ngày, không vi phạm → giải phóng về Số dư khả dụng (`TRANSLATION_RELEASED`).

### 1.4 Vi phạm ≤ 90 ngày và > 90 ngày

| Trường hợp | Xử lý |
|---|---|
| Phát hiện trong 90 ngày | Hủy giải phóng, thu hồi phần liên quan, hoàn đúng số INK mở khóa (`Rᵢ`) về khả dụng của từng độc giả (`TRANSLATION_CLAWED_BACK`) |
| Chốt muộn sau 90 ngày | Gỡ nội dung; hoàn theo tỷ lệ `floor(S × Rᵢ / T)` từ quỹ thực thu `S`; phần thiếu ghi nợ + "Chờ đối soát bổ sung", tự trả tiếp khi thu thêm được |
| Thu hồi cọc 1.000 INK của tác giả | Theo đúng 4 nguồn: (1) số dư khả dụng, (2) doanh thu đang khóa 90 ngày, (3) ghi nợ đối soát, (4) quỹ dự phòng vận hành |

- Hàm: `wallet_state.refund_story_purchases()`, `recover_violator_ink()`, `collect_recovery_debt()`,
  `settle_pending_reader_refunds()`; UI: khối chờ đối soát trong Ví.

### 1.5 Chia thưởng 20% / 80%

- Quỹ chia = cọc 1.000 INK (+ 100 INK cọc khiếu nại nếu khiếu nại thất bại).
- 20% cho người tố cáo đúng (mỗi người hoàn thêm 20 INK cọc gốc); 80% cho kiểm duyệt viên đúng.
- Trọng số cấp bậc: cấp 1 `1x`, cấp 2 `1.25x`, cấp 3 `1.5x` (`TIER_WEIGHT_PERMILLE {1:1000, 2:1250, 3:1500}`).
- Phiếu đúng hoàn 100% cọc kiểm duyệt; phiếu sai mất cọc.
- Làm tròn xuống từng phần; phần dư ghi "Quỹ dư đối soát · <truyện>" + `RCN-<case>` (`wallet_vault_engine.violation_split`).

## 2. Tuyển dụng dịch giả, Trung tâm đánh giá phân tầng

### 2.1 Đăng tin tuyển dịch giả

- Vào: Sáng tác → Dịch thuật → tab `Tin của tôi` → `Đăng tin mới` (đỏ).
- Trường: Tác phẩm (chọn trong tác phẩm của mình) · Ngôn ngữ gốc (đọc từ tác phẩm, cùng cỡ chữ với các trường khác) ·
  Ngôn ngữ đích (bộ chọn) · Giá mở khóa dự kiến (cùng kiểu khối với Giá mở khóa ở Chỉnh sửa truyện) ·
  Lựa chọn chương cho bài test · Tỷ lệ chia lợi nhuận bản dịch (dịch giả 10–80%, bước 1%; nền tảng 10%).
- Tỷ lệ đã đặt sửa được ở `Tin của tôi` khi ngôn ngữ chưa có dịch giả chính thức; khi đã có dịch giả thì khóa sửa.
- `Tuyển dụng` mở thẳng **Bài kiểm tra dịch thuật** (không mở danh sách ứng viên).
- Tab `Tin của tôi` chỉ liệt kê tin của chính tài khoản, có bộ lọc theo bộ truyện.

### 2.2 Bài kiểm tra dịch thuật

- `Lựa chọn chương` lấy từ các chương đã có của bộ truyện; đoạn văn gốc hiển thị đúng nội dung chương đã chọn.
- `Nộp bài & Cọc 200 INK` (hoặc `Nộp bài test & khóa 200 INK`).
- Điều kiện: Chứng chỉ Dịch giả `ACTIVE` đúng chiều ngôn ngữ (ZH → VI khác VI → ZH); cấm tự ứng tuyển tác phẩm của mình
  ("Tác phẩm của bạn — Không thể tự ứng tuyển dịch"); thiếu cọc → `Nạp thêm INK`.
- Hàng chờ 30 ngày; hết hạn tự rời hàng chờ và hoàn đủ 200 INK; có nút `Rút đơn và hoàn 200 INK`.

### 2.3 Tab Ứng viên

- Bộ lọc theo bộ truyện; mỗi bộ hiển thị ai đang được nhận, ai trong danh sách chờ và số người đang chờ.
- `Chọn dịch giả này` chốt đúng 200 INK đang giữ trong ESCROW, không trừ thêm ví tác giả.
- Ứng viên quá 30 ngày → có thêm nút đỏ `Đăng tuyển mới` cho bộ truyện đó.
- Báo cáo kết quả đánh giá của Trung tâm đánh giá hiển thị tại đây để tác giả duyệt.

### 2.4 Phiên đánh giá (Trung tâm đánh giá)

- 4 tab: Tổng quan · Ca của tôi · Cấp bậc · Thống kê.
- Tổng quan: mọi bản dịch do dịch giả ứng tuyển gửi lên.
- Ca của tôi: chỉ bản dịch đúng ngôn ngữ của chứng chỉ đánh giá đã đạt.
- Phiên 10 ngày, ẩn danh hoàn toàn người dịch; cọc `2 INK`/lượt; quỹ `(200 + 2N) INK`;
  4 tiêu chí bắt buộc (ngữ nghĩa 35%, tự nhiên 30%, sắc thái 20%, không dịch máy 15%), nhận xét ≥ 20 ký tự,
  lệch chuẩn 1.25σ; chia quỹ floor theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰), phần dư vào "Quỹ dư đối soát"; phiếu sơ sài/không hợp tác mất 2 INK.
- Tầng 1 "bản địa tiêu chuẩn" và Tầng 2 "đối chiếu chuyên sâu" (ngưỡng tin cậy 90).
- Lên/hạ cấp đánh giá (tách biệt với cấp kiểm duyệt): B2 ≥ 25 ca & ≥ 88%; B3 ≥ 50 ca (≥ 25 tại bậc) & ≥ 93%;
  hạ B3 khi < 90%, hạ B2 khi < 84%; cooldown thi 24h lần đầu, 72h lần sau.
- Chứng chỉ đánh giá: 10 câu / 900 giây; 3 phần 40/35/25; đạt 80 (75–79 là borderline);
  bài luận ≥ 80 từ; 3 cổng (dịch máy, bằng chứng, khách quan); cờ too_fast / inconsistent / incomplete.
- Điều kiện tiên quyết: phải đạt **Chứng chỉ ngôn ngữ bản địa** trước khi thi Chứng chỉ đánh giá.

### 2.5 Chứng chỉ dịch giả và kiểm duyệt

- Dịch giả: 3 phần 35/25/40 (4/2/1 câu), đạt 80, borderline 75, tối thiểu 150 giây, bài thực hành ≥ 60 từ,
  4 rubric × 25 điểm, hai tiêu chí trọng yếu (trung thành, không dịch máy) dưới 12 điểm là loại.
- Chứng chỉ theo từng ngôn ngữ: `NOT_STARTED` / `PENDING_REVIEW` / `ACTIVE`; `PENDING_REVIEW` khóa thi lại;
  mỗi chứng chỉ có `Xem chi tiết` và `Thi ngay`.
- Kiểm duyệt: 9 câu (3/3/3) trọng số 45/30/25, đạt 80, cooldown 72h, tối đa 3 ngôn ngữ; trạng thái
  `none` / `level_1..3` / `suspended`.

## 3. Tố cáo, khiếu nại, kiểm duyệt phân tầng

### 3.1 Báo cáo từ độc giả

- Nút `Tố cáo` (trình đọc, trang truyện) → chọn lý do: Nội dung cấm · Đạo nhái · Vi phạm bản quyền → `Gửi báo cáo`.
- Cổng ngôn ngữ: Trung tâm tố cáo của một ngôn ngữ chỉ hoạt động khi có ≥ **20** kiểm duyệt viên đạt
  chứng chỉ kiểm duyệt **đơn ngữ** ACTIVE cho đúng ngôn ngữ đó (chứng chỉ cặp en-vi, zh-ja… chỉ thuộc
  Trung tâm dịch giả, không được đếm). Hàm kiểm kê `moderator_census(language)` đếm số lượng và cấp theo ngôn ngữ.
- Chưa đủ 20: đơn vào **hàng chờ treo đơn** (`Treo đơn · chờ mở Trung tâm`), **chưa thu cọc 20 INK**,
  truyện vẫn hiển thị; tự kích hoạt khi đạt ngưỡng (sweep), lúc đó mới khóa cọc — người tố cáo thiếu
  dư có 14 ngày nạp đủ. Đủ 20 thì tố cáo bình thường.
- Cọc `20 INK`; gom đủ 5 độc giả khác nhau trong 30 ngày (tính từ lượt hợp lệ đầu tiên, kể từ lúc kích hoạt)
  mới vào hội đồng; quá 30 ngày chưa đủ 5 → `Quá hạn 30 ngày · đã hoàn cọc`.

### 3.2 Trung tâm tố cáo (4 tab)

- **Tổng quan**: danh sách vụ việc, lọc theo trạng thái và lý do; badge trạng thái
  (`Treo đơn · chờ mở Trung tâm`, `Đang gom tố cáo`, `Hội đồng mù Cấp 1 · 24h/phiếu`, `Đang xét lại khiếu nại`,
  `Đã chốt · Vi phạm`, `Đã chốt · Không vi phạm`, `Treo vụ · không đủ hội đồng kết luận`, `Cấp 1 chấp thuận · chờ tác giả`).
- **Ca của tôi**: vụ được **phân theo hội đồng mù** vào Ca của tôi, không tự nhận bừa:
  số suất = `floor(40%·|C1|) + floor(30%·|C2|) + floor(10%|C3|)`; nếu không còn C2 và C3 thì
  `floor(60%·|C1|)`; luôn floor, không đảm bảo tối thiểu. SLA mỗi suất `24h`. Quá hạn → suất giao người khác
  (tối đa 3 lần/vụ) và **treo Ca của tôi** của người bỏ lỡ `7` ngày/lần, tích lũy tối đa `30` ngày
  (không trừ uy tín, không tịch thu stake). Tác giả, người tố cáo và dịch giả liên quan bị loại khỏi hội đồng;
  danh tính ẩn hai chiều (chỉ hiện mã C1-XXX). Nút `Đối chiếu & bỏ phiếu` (mỗi suất một phiếu, `Đã bỏ phiếu · không sửa`).
- **Cấp bậc**: cấp 1–3, trọng số 1000/1250/1500‰ (chỉ dùng chia thưởng), điều kiện lên/hạ cấp kiểm duyệt.
- **Thống kê**: tỷ lệ hội đồng 40/30/10, SLA 24h, số suất treo Ca, phần dư đối soát,
  số INK đang chờ hoàn; cuối tab có nút trắng `Tìm hiểu lưu trình tố cáo`.

### 3.3 Chống xung đột & minh bạch

- Tài khoản mang huy hiệu Tác giả hoặc Dịch giả bị khóa khỏi kiểm duyệt và đánh giá.
- Người đã tố cáo vụ việc không được bỏ phiếu chính vụ đó.
- Kiểm duyệt viên hiển thị bằng mã ẩn danh; cọc kiểm duyệt `5 INK`/lượt, phiếu hợp lệ được hoàn.
- Người tố cáo xem được lưu trình chấp thuận/từ chối và kết luận cuối.

### 3.4 Phân tầng và chốt kết quả

- Kết luận khi **100% suất hội đồng đã bỏ phiếu**; phương án dự phòng: số phiếu `ĐÚNG` đạt
  `≥ ceil(2/3·số suất)` **và** `≥ 60%` phiếu hợp lệ. Không đạt cả hai → **treo vụ**
  (`Treo vụ · không đủ hội đồng kết luận`), hoàn cọc 20 INK cho mọi người tố cáo,
  vụ đóng, mỗi người được tố cáo lại tác phẩm đó sau `30` ngày.
- Đạt đồng thuận vi phạm (≥ 90% theo trọng số cấp) → chấp thuận sơ bộ, gửi hồ sơ cho tác giả;
  INK chỉ chia khi chốt. Hòa phiếu: tầng cao hơn quyết định; vẫn hòa → `NO_VIOLATION`.

### 3.5 Khiếu nại bản dịch 100 INK

- Chỉ sau khi `MODERATOR` hợp lệ kết luận bản dịch **ĐÚNG VI PHẠM**, dịch giả nhận thông báo tại Phụ trách và có `72h` để Chấp nhận tố cáo hoặc Khiếu nại.
- Khiếu nại cọc `100 INK`; thắng hoàn đủ `100 INK` và xóa trạng thái vi phạm, không chuyển tác giả.
- Thua hoặc quá `72h` không phản hồi: xác nhận vi phạm, tịch thu `100 INK`, chia `20% / 80%` theo trọng số cấp bậc và chuyển vụ việc về mục Dịch thuật / Sáng tác của tác giả.

### 3.6 Phía tác giả trong Dịch thuật sáng tác

- Mỗi bộ dịch bị tố cáo có `Xem chi tiết`: thông tin tố cáo, kết quả kiểm duyệt và toàn bộ quá trình xử lý, luôn có đủ hai nút `Nhắc nhở` và `Chấm dứt hợp đồng`, kể cả vụ tố cáo lần sau.
- `Nhắc nhở` gửi lời nhắc ẩn danh đúng `translator_user_id`, hiển thị ở hộp thông báo và không gian Phụ trách, hoàn `100 INK` cọc chất lượng và giữ nguyên hợp đồng.
- `Chấm dứt hợp đồng` đặt hợp đồng `(work_id, targetLanguage)` thành `TERMINATED_QUALITY_BREACH`, mở lại suất `1 dịch giả / 1 ngôn ngữ / 1 tác phẩm`, tịch thu/chia `100 INK` theo `20% / 80%` và không hoàn tiền mở khóa chương trước đó.

## 4. Stake INK, Boost Score, NFT

- Chống tự stake ở cả engine lẫn giao diện: `stakerId !== story.authorId` và người stake không nằm trong danh sách dịch giả đang hợp tác của bộ truyện (`author_account_id`, `author_id`, `authorId`, mã suy ra từ bút danh; `translator_ids`, bản dịch đã công bố, hợp đồng đang hiệu lực, dự án dịch và đơn đã duyệt).
- Quyền stake luôn xét tài khoản đang đăng nhập (`app.current_user_id`), không theo góc nhìn mô phỏng của phòng chat.
- Khi tác giả mở trang truyện của mình, nút Stake bị vô hiệu hóa kèm ghi chú: "Tác giả không được tự stake vào tác phẩm của chính mình để đảm bảo tính khách quan cho bảng xếp hạng Nổi bật từ Stake INK" (mặc định tiếng Anh, hỗ trợ `vi`). Dịch giả của truyện nhận ghi chú tương ứng.
- Hệ số kỳ hạn: < 60 ngày `1.0x`, ≥ 60 `1.5x`, ≥ 90 `2.0x`, ≥ 180 `3.0x`; `Boost Score = số INK × hệ số`.
- Đáo hạn hoàn 100% gốc INK; không lãi, không thưởng ảo (`m_story_staking.gd`).
- Khám phá: khối `Top Stake` + `Bảng stake ›`, thẻ hiện hạng, số INK stake, lượt đọc.
- NFT: hiện là thẻ trạng thái "Đang phát triển", không có nút Mint/Mua/Bán và không phát sinh INK.
  Đặc tả đích (chưa triển khai): tiến độ Boost Score → mở quyền mua NFT của bộ truyện, không in INK.

## 5. Danh mục màn hình, thành phần và nút

| # | Màn hình | Vào từ | Khối chính | Nút / thao tác | Trạng thái |
|---|---|---|---|---|---|
| 1 | Khám phá | thanh dưới | INK khả dụng + chuông thông báo, tìm kiếm, chip Tất cả/Truyện chữ/Truyện tranh, chip thể loại, chip ngôn ngữ, Top Stake, Đọc nhiều nhất, Khám phá & Đề cử | thanh tìm kiếm, chip lọc, `Bảng stake ›`, chuông | thẻ truyện 5 dòng; chuông rỗng: "Chưa có thông báo phù hợp với cài đặt của bạn." |
| 2 | Tủ sách | thanh dưới | truyện đã lưu, đang đọc dở | `Gỡ khỏi tủ sách`, `Mở Sáng tác`, `Mở Trung tâm Dịch giả`, `Xác nhận mở khóa`, `Xác nhận stake` | trống / có dữ liệu |
| 3 | Trang truyện | thẻ truyện | bìa, mô tả, mục lục chương, giá mở khóa | `Đọc`, `Lưu truyện`/`Đã lưu`, `Ứng tuyển làm Dịch giả`, `Xác nhận mở khóa`, `Xác nhận stake`, `Gửi báo cáo` | chương khóa/mở, đã lưu |
| 4 | Trình đọc | trang truyện | nội dung chương, chuyển chương, cỡ chữ A-/A+ | `Mở khóa ngay · x INK`, `Nạp thêm INK`, `Ủng hộ`, `Stake`, `Tố cáo`, `Bôi đen & báo lỗi bản dịch`, `Gửi báo lỗi` | 3 nút trên một hàng ngang dưới phần chuyển chương |
| 5 | Ví | thanh dưới | 3 phần tài sản, Kiếm INK (4 thẻ vai trò), Lịch sử biến động INK | `Nạp INK`, `Rút Pi về ví của tôi`, `Xem chi tiết`, `Xem chi tiết` (thẻ vai), bộ lọc sổ cái | khóa/hạn, chờ đối soát |
| 6 | Hồ sơ | thanh dưới | danh tính, Chứng chỉ của tôi, Cài đặt (ngôn ngữ, trình đọc, 4 tiêu chí thông báo), đổi tài khoản | `Xem chi tiết`, `Thi ngay`, đổi ngôn ngữ, bật/tắt tiêu chí | ACTIVE / PENDING_REVIEW / NOT_STARTED |
| 7 | Sáng tác | thanh dưới | tiêu đề "Sáng tác" + 4 tab Tổng quan/Tác phẩm/Dịch thuật/NFT, không badge số trên tab | `＋ Đăng truyện mới`, `＋ Viết chương`, `＋ Thêm ngôn ngữ`, `Xuất bản` | có/không tác phẩm |
| 8 | Đăng truyện mới | Sáng tác | định dạng, thể loại, ảnh bìa 2:3, ngôn ngữ gốc, nội dung, ký quỹ | `Xuất bản & Ký quỹ 1.000 INK (90 ngày)` | nháp/hợp lệ/ảnh sai chuẩn |
| 9 | Chỉnh sửa truyện | Tác phẩm | 4 mục, Mục 04 `Lựa chọn chương`, giá mở khóa, ngôn ngữ gốc (khóa) | `Lưu`, `Xóa tác phẩm`, `Gửi khiếu nại · cọc 100 INK` | chương chọn đúng nội dung, không lặp "Chương 1" |
| 10 | Viết chương | Sáng tác / Phụ trách | soạn thảo, lưu nháp, nộp | `Lưu nháp`, `Nộp chương %d` | nháp được giữ cho lần sau |
| 11 | Dịch thuật sáng tác | Sáng tác → Dịch thuật | 4 tab Tin của tôi/Ứng viên/Tố cáo/Thống kê; bộ lọc theo bộ truyện | `Đăng tin mới` (đỏ), `Tuyển dụng`, `Chọn dịch giả này`, `Đăng tuyển mới` (đỏ) | tin đang mở/đã chốt/hết hạn |
| 12 | Bài kiểm tra dịch thuật | Tuyển dụng | ngôn ngữ gốc → đích, chọn chương, đoạn văn gốc, cọc 200 INK, tỷ lệ chia | `Nộp bài & Cọc 200 INK` | thiếu chứng chỉ / thiếu INK / đã nộp |
| 13 | Trung tâm dịch giả | Ví → Kiếm INK | 3 tab Tuyển dụng/Phụ trách/Thống kê | lọc theo cặp chứng chỉ, `Nhận suất · cọc 2 INK`, `Viết chương`, `Mở Ví` | có/không ca |
| 14 | Trung tâm tố cáo | Ví → Kiếm INK | 4 tab Tổng quan/Ca của tôi/Cấp bậc/Thống kê | `Đối chiếu & bỏ phiếu Cấp n`, `Xem chi tiết truyện`, `Tìm hiểu lưu trình tố cáo` | 9 trạng thái vụ việc |
| 15 | Trung tâm đánh giá | Ví → Kiếm INK | 4 tab Tổng quan/Ca của tôi/Cấp bậc/Thống kê, dải phiên 10 ngày | `Nhận suất · cọc 2 INK`, `Chấm bản dịch`, `Gửi đánh giá ẩn danh` | đúng ngôn ngữ chứng chỉ |
| 16 | Bài thi ngôn ngữ bản địa | Hồ sơ / thẻ vai trò | 4 nhóm: dò dịch máy (5), sắc thái (6), đọc hiểu (5), thành ngữ (4); 25 phút | nộp bài, xem kết quả | đạt ≥ 85% tổng và ≥ 70% mỗi nhóm; chờ duyệt 48h |
| 17 | Chứng chỉ dịch giả / kiểm duyệt / đánh giá | Hồ sơ → Thi ngay | đề nhiều phần theo rubric | nộp bài | đạt/không đạt/cooldown |
| 18 | Sheet: Chọn ngôn ngữ | Hồ sơ | 12 ngôn ngữ ghim, ô tìm kiếm toàn bộ ngôn ngữ thế giới | chọn ngôn ngữ | chuẩn / ít phổ biến |
| 19 | Sheet: Cảnh báo dịch AI | chọn ngôn ngữ ít phổ biến | tên bản ngữ + tên tiếng Anh + mã, cảnh báo độ chính xác | `Dùng bản dịch AI`, `Chuyển sang tiếng Anh (en)` | bắt buộc chọn 1 trong 2 |
| 20 | Sheet: Chi tiết khóa / giao dịch / rút Pi / nạp / quy đổi / chọn chương / chi tiết chứng chỉ / stake / lưu trình | nhiều nơi | bảng số liệu + ghi chú quy tắc | xác nhận / đóng | theo từng loại |

## 6. Bộ trạng thái chuẩn

- Ví: `TRANSLATION_LOCKED`, `TRANSLATION_RELEASED`, `TRANSLATION_CLAWED_BACK`, `REPORT_COLLECTING`,
  `REPORT_FUNNEL_OPEN`, `REPORT_EXPIRED_REFUNDED`, `APPEAL_PENDING`, `APPEAL_WON`, `APPEAL_LOST`,
  `STAKE_ACTIVE`, `STAKE_REFUNDED`.
- Vụ việc: 9 trạng thái ở mục 3.2.
- Chứng chỉ: `NOT_STARTED` / `PENDING_REVIEW` / `ACTIVE`; kiểm duyệt thêm `suspended`.
- Tin tuyển: đang mở / đã chốt / hết hạn 30 ngày; ứng viên: trong hàng chờ / được nhận / bị từ chối (hoàn 200 INK).

## 7. Điểm lệch đã biết so với đặc tả (cần chốt)

1. Thẻ "Kiếm INK" trong Ví: mỗi thẻ hiện chỉ có `Xem chi tiết` + 1 nút trung tâm khớp vai
   (`role_gateway_components.gd`). Đặc tả ban đầu yêu cầu 2 nút và 4 nút trung tâm trên mỗi mục.
2. NFT: chưa có logic tiến độ/quyền mua, chỉ có thẻ trạng thái.
3. Chia lợi nhuận bản dịch: đã chốt — nền tảng luôn 10%, dịch giả do tác giả đặt trong tin tuyển (10–80%, bước 1%),
   tác giả nhận 90% còn lại; tip trực tiếp 100% cho người nhận; không có tỷ lệ thì chặn mở khóa.
