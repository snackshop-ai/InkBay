# Lộ trình phát triển: MVP -> V1 -> Scale

Mỗi giai đoạn có một tiêu chí "xong" kiểm chứng được, không phải danh sách tính năng.

## Giai đoạn 0 - Nền móng (1 tuần)

- Repo monorepo: `apps/api` (Fastify + TypeScript), `apps/web` (Next.js), `packages/contracts`.
- Postgres + Redis bằng docker-compose; chạy migration `docs/02-co-so-du-lieu.sql`.
- Module `ledger` với hàm duy nhất `postTransaction(kind, idempotencyKey, entries[])`; test: chèn lệch tiền phải bị COMMIT từ chối; gọi 2 lần cùng key chỉ tạo 1 giao dịch.
- Auth: đăng ký/đăng nhập, refresh token xoay vòng, RBAC.

**Xong khi:** test tích hợp chứng minh sổ cái cân bằng và idempotent; không có API nào UPDATE số dư.

## Giai đoạn 1 - MVP đọc truyện (4-6 tuần)

Phạm vi: đọc miễn phí + tài khoản + tác giả đăng truyện + bình luận cơ bản. **Chưa có tiền.**

- Catalog: truyện, thể loại, tag, trang chủ, tìm kiếm `pg_trgm`, cursor pagination.
- Author Studio: tạo truyện, soạn chương (lưu nháp, đếm chữ, hẹn giờ đăng), upload nội dung S3.
- Reader: mục lục, đọc theo trang, tuỳ chỉnh font/cỡ dòng/nền (lưu local + tài khoản), tiến độ đọc đồng bộ, preload chương kế tiếp.
- Social: bình luận 1 cấp + trả lời, reaction, theo dõi tác giả, thông báo in-app.
- Chống cào cơ bản: rate limit, chặn copy, log truy cập.

**Xong khi:** 100 người đọc đồng thời (k6) giữ p95 < 200ms; trang đọc không lỗi khi mất mạng giữa chừng; một chương 20.000 chữ mở dưới 1,5s trên 3G.

## Giai đoạn 2 - Tiền (4-6 tuần, quan trọng nhất)

- Ví: nạp qua 1 cổng (VNPay hoặc MoMo), webhook verify chữ ký, idempotent, đối soát ngày.
- Unlock chương + combo trọn bộ; entitlement là nguồn sự thật duy nhất của quyền đọc.
- Tip; hội viên tác giả (gói tháng, gia hạn hoặc nhắc gia hạn).
- Holding period: job `release_holdings` chuyển `author_pending` -> `author_available`, bỏ qua phần đang bị freeze.
- KYC tác giả; lệnh rút tiền duyệt tay ở giai đoạn đầu; sổ cái ghi ở mọi bước.
- Dashboard tác giả: doanh thu theo ngày/truyện, ba loại số dư (đang giữ / khả dụng / đang rút).

**Xong khi:** 1.000 giao dịch giả lập có retry trùng lặp không lệch một đồng; đối soát với file sao kê mẫu ra 0 break; huỷ giữa transaction không để lại số dư treo.

## Giai đoạn 3 - V1 công khai (6-8 tuần)

- Kiểm duyệt: báo cáo bản quyền, hàng đợi moderator, ẩn nội dung, đóng băng tiền, audit log.
- Mobile Flutter (hoặc React Native): đọc offline chương đã mở, push FCM/APNs, đồng bộ tiến độ.
- IAP nếu bán trên app store; tách cấu hình giá theo kênh.
- Watermark forensic + công cụ tra ngược token khi có bản sao rò rỉ.
- Vận hành: dashboard, cảnh báo (job trễ, tỉ lệ lỗi, break đối soát), backup + PITR.

**Xong khi:** một khiếu nại bản quyền đi hết vòng đời (báo cáo -> ẩn -> freeze -> xử lý -> mở) trong UI admin và có audit; khôi phục DB từ backup trong < 1 giờ (diễn tập).

## Giai đoạn 4 - Scale (liên tục)

- Tách search (Meilisearch), tách feed service, read replica cho thống kê.
- Cache phân tầng + CDN edge cho chương hot; hàng đợi ưu tiên cho webhook thanh toán.
- Partition bảng log (`chapter_access_logs`) theo tháng; archive S3.
- Multi-currency / đa ngôn ngữ; payout hàng loạt theo lô ngân hàng.

## Rủi ro lớn nhất, theo thứ tự

1. **Sai tiền khi retry.** Chặn bằng idempotency + sổ cái kép + test giả lập mất mạng; sai rồi rất khó sửa.
2. **Chính sách app store.** Bán nội dung số ngoài IAP có thể bị gỡ app; cần chốt kênh trước khi làm giá.
3. **Nội dung vi phạm bản quyền.** Cần quy trình báo cáo + freeze tiền ngay từ V1, không đợi Scale.
4. **Chi phí đọc.** Chương hot đọc qua API thay vì CDN sẽ đắt gấp nhiều lần hosting tĩnh.
5. **KYC giả.** Đối soát tên chủ tài khoản ngân hàng với CCCD; lệch thì chặn rút.

## Điều kiện kỹ thuật của máy hiện tại

Máy này chưa có `node`, `docker`, `psql`. Muốn chạy thật phần API/DB thì cần cài Node 22 và Docker Desktop (hoặc Postgres local). Bản Godot trong project thì chạy được ngay trong tab Game.
