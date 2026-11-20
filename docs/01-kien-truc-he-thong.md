# Kiến trúc hệ thống - Nền tảng đọc truyện cộng đồng (Creator-First)

Tài liệu này là Bước 1 của đặc tả: kiến trúc tổng thể, luồng dữ liệu, luồng tiền.
Schema chi tiết nằm ở `docs/02-co-so-du-lieu.sql`, lộ trình ở `docs/03-lo-trinh.md`.

## 0. Phạm vi và nguyên tắc

Thư mục này hiện là một project Summer Engine (Godot). Một marketplace có thanh toán, KYC
và đối soát **không thể** chạy bên trong Godot: Godot chỉ là client. Vì vậy tài liệu mô tả
hệ thống thật (API + DB + worker); client đọc truyện có thể là web/mobile, hoặc một bản dựng
Godot để duyệt UI/UX.

Bốn nguyên tắc chi phối toàn bộ thiết kế:

1. **Tiền là module riêng, không phải cột trong bảng nghiệp vụ.** Mọi thay đổi số dư là một
   transaction sổ cái kép. Không có `UPDATE users SET balance = balance + x`.
2. **Idempotent ở mọi cửa vào.** Nạp tiền, mở khoá chương, webhook cổng thanh toán, lệnh rút
   tiền đều mang `idempotency_key` (unique). Retry mạng không tạo giao dịch thứ hai.
3. **Nội dung truyện không nằm trong DB chính.** Bản thảo/chương là object trên S3/R2, DB chỉ
   giữ metadata, trạng thái và version. Đọc là đọc qua CDN + cache.
4. **Mọi thứ tính bằng tiền đều truy vết được:** ai đọc, phiên nào, IP nào, watermark nào.

## 1. Tech stack đề xuất

| Lớp | Chọn | Lý do | Thay thế |
|---|---|---|---|
| API | Node.js 22 + TypeScript + Fastify (hoặc NestJS) | Hệ sinh thái thanh toán VN đầy đủ, team dễ tuyển | Go (nhanh hơn, ít lib thanh toán VN) |
| DB chính | PostgreSQL 16 | ACID, `SERIALIZABLE`, JSONB, trigger cân bằng sổ cái | - |
| Cache / rate limit | Redis 7 | Cache-aside, khoá phân tán, sliding-window rate limit | Valkey |
| Nội dung & media | S3/R2 + CDN (Cloudflare) | Tách tải tĩnh khỏi API, chi phí thấp | GCS |
| Search | Postgres `pg_trgm` + `tsvector`, Meilisearch khi >100k truyện | Tránh thêm hệ thống sớm | Elasticsearch |
| Queue/worker | BullMQ (Redis) hoặc SQS | Hẹn giờ đăng chương, đối soát, push, thống kê | Temporal |
| Web app | Next.js 15 (App Router) | SEO truyện/chương, SSR trang đọc | Remix |
| Mobile | Flutter | Một codebase iOS/Android, text tiếng Việt tốt | React Native |
| Auth | JWT access 15 phút + refresh xoay vòng trong DB | Thu hồi theo thiết bị, chống replay | OIDC provider |
| KYC | VNPT eKYC / CMC / FPT.AI | Có giấy phép, trả OCR + liveness | Tự làm (không khuyến nghị) |
| Push | FCM (Android) + APNs (iOS) | Chuẩn | OneSignal |
| Observability | OpenTelemetry + Prometheus/Grafana + Sentry | Đo p95 API, job lỗi, độ trễ CDN | Datadog |

Không dùng microservice ở MVP. Một API 3-5 instance sau load balancer + worker riêng đủ cho
vài trăm nghìn người đọc. Ranh giới module trong code là đủ để tách sau.

## 2. Thành phần

```mermaid
flowchart LR
R[Reader: Web Next.js / Flutter] --> CDN[(CDN + Object Storage<br/>chương, bìa, avatar)]
R --> GW[API Gateway / LB<br/>rate limit, auth]
A[Author Studio] --> GW
M[Admin & Moderation] --> GW
GW --> API[Core API<br/>stories, chapters, comments, reading]
GW --> PAY[Payments API<br/>wallet, unlock, membership, tip, payout]
API --> PG[(PostgreSQL primary)]
PAY --> PG
API --> RD[(Redis: cache, khoá, rate limit)]
PAY --> RD
PAY --> PSP[Cổng thanh toán<br/>VNPay / MoMo / ZaloPay]
PAY --> IAP[Apple IAP / Google Play Billing]
WK[Workers<br/>hẹn giờ đăng, holding, đối soát, push] --> PG
WK --> PSP
WK --> FCM[FCM / APNs]
PG --> RR[(Read replica)]
API --> RR
```

Tách `Payments API` khỏi `Core API` ngay từ đầu (cùng repo, khác tiến trình, khác DB role):
đây là phần duy nhất mà một lỗi nhỏ = mất tiền, nên cần quyền hẹp, audit đầy đủ, cửa sổ bảo trì.

## 3. Luồng đọc chương (đường nóng)

```mermaid
sequenceDiagram
participant C as Client
participant G as API
participant R as Redis
participant D as Postgres
participant S as CDN/S3
C->>G: GET /chapters/:id/content (Bearer token)
G->>R: GET content:{chapter}:{user} (TTL 60s)
alt cache miss
G->>D: quyền đọc: free / đã mua / membership / tác giả
G->>S: ký URL nội dung (TTL 5 phút, gắn user_id + session_id)
G->>R: SETEX
end
G-->>C: title, paragraphs[], watermarkToken, nextChapterId
C->>S: GET nội dung qua URL đã ký
```

Quy tắc đường nóng:

- Danh sách chương/mục lục **không** chứa nội dung, chỉ metadata + cờ `is_locked`.
- Nội dung trả theo **trang** (~3.000 ký tự/trang) để một request không lấy trọn chương.
- Chương công khai cache 60s; chương trả phí cache theo `user_id` hoặc đọc từ replica.
- `prefetch` chương kế tiếp do client gọi trước, server không tự đẩy.
- Chương hot: singleflight `SET NX` theo `chapter_id`; trang chủ dùng khối cache 30-60s.

Phân trang: **cursor** `(published_at, id)` cho chương và bình luận, không dùng `OFFSET`
trên bảng lớn.

## 4. Luồng tiền và đối soát

Tiền đi qua 4 trạng thái: **nạp → tiêu (unlock/tip/membership) → giữ (holding) → khả dụng → rút**.
Mỗi bước là một transaction sổ cái riêng, không gộp.

```mermaid
flowchart TD
TOPUP[Nạp qua VNPay/MoMo/ZaloPay/IAP] -->|webhook + verify chữ ký| PW[reader_wallet +]
PW -->|mua chương| AP[author_pending +]
PW -->|tip| AP
PW -->|membership tác giả| AP
AP -->|sau holding 7-14 ngày| AA[author_available +]
AA -->|tác giả tạo lệnh rút, đã KYC| PT[payout_in_transit +]
PT -->|ngân hàng xác nhận| OUT[cash_out]
AP -.->|khiếu nại bản quyền| FZ[author_pending_frozen]
AA -.->|hoàn tiền tranh chấp| PW
```

Ví dụ bút toán (đồng, sổ cái kép, mỗi transaction tổng = 0):

| Sự kiện | Ghi nợ (âm) | Ghi có (dương) | Số tiền |
|---|---|---|---|
| Nạp 100.000 qua VNPay (phí cổng 1,65%) | gateway_clearing | reader_wallet 98.350 + gateway_fee_expense 1.650 | 100.000 |
| Mở khoá chương 20.000 (tác giả 88%) | reader_wallet | author_pending 17.600 + platform_revenue 2.400 | 20.000 |
| Hết holding | author_pending | author_available | 17.600 |
| Yêu cầu rút 500.000 | author_available | payout_in_transit | 500.000 |
| Ngân hàng xác nhận | payout_in_transit | cash_out | 500.000 |

Đối soát chạy hằng ngày, ba lớp:

1. **Nội bộ:** tổng mọi `ledger_entries` = 0; số dư mỗi tài khoản = tổng entry của nó.
2. **Với cổng thanh toán:** đối chiếu `psp_transactions` (đã verify chữ ký) với sao kê ngân hàng
   theo ngày; lệch → ghi `reconciliation_breaks`, người vận hành xử lý, không tự sửa tiền.
3. **Với tác giả:** doanh thu trong Author Studio là truy vấn sổ cái, không phải bảng tự tính.

Cấu hình (`platform_config`): `author_share = 0,88`, `gateway_fee`, `holding_days = 10`,
`min_payout = 100.000`, `tax_withholding_rate` (mặc định 0, kế toán xác nhận trước khi bật).
Thay đổi cấu hình ghi audit và chỉ áp cho giao dịch mới; tỷ lệ được snapshot vào từng transaction.

## 5. Chống sao chép: hiệu quả đến đâu

Nói thẳng: **không có cách chặn sao chép nội dung chữ trên thiết bị người đọc.** Chụp màn hình,
camera chụp màn hình, OCR đều không phòng được. Mục tiêu thực tế là *giảm chi phí cào dữ liệu*
và *truy được nguồn rò rỉ*.

Làm được và nên làm:

- Tắt chọn/copy và context menu trên trình đọc; nội dung render không selectable.
- Không trả cả chương trong một call, chia trang, token ngắn hạn.
- URL nội dung có chữ ký, TTL ngắn, gắn `user_id`; kiểm origin.
- Rate limit theo `user_id` + IP + thiết bị (Redis sliding window); phát hiện một tài khoản đọc
  500 chương/phút.
- **Watermark định danh:** `watermarkToken` = HMAC(session_id, chapter_id, user_id, timestamp);
  client vẽ watermark rất mờ (opacity 0,02-0,04) ở vị trí ngẫu nhiên theo trang. Có thể chèn dấu
  Unicode zero-width mã hoá token (forensic) để truy ngược người rò rỉ từ bản sao.
- Log truy cập (`chapter_access_logs`) để điều tra: ai tải chương nào, lúc nào, IP nào.
- Captcha ở endpoint đăng ký/tìm kiếm, không ở endpoint đọc.

Không hứa "chống copy tuyệt đối"; điều khoản sử dụng + watermark + truy vết là hàng rào thật.

## 6. Tuân thủ thanh toán (điểm dễ sai nhất)

- **Web:** bán nội dung số qua VNPay/MoMo/ZaloPay hoặc ví nội bộ; cần hoá đơn, điều khoản hoàn
  tiền, lưu log giao dịch theo quy định kế toán.
- **iOS/Android:** bán chương/tip/membership là **digital goods** → bắt buộc IAP (Apple/Google
  thu 15-30%). Đọc nội dung đã mua trên app thì không cần IAP.
- Apple cấm nút/link "mua trên web" trong app (trừ reader app có entitlement đặc biệt ở vài thị
  trường). Thiết kế an toàn: app chỉ đọc, web mới bán, app không dẫn link.
- Ví coin vẫn là digital goods nếu coin đổi được sang nội dung số.

MVP nên chọn **một** hướng để không làm hai lần: web-first (VNPay + ví, app đọc thuần), hoặc
IAP-first nếu mục tiêu chính là app store. Cần bạn chốt.

## 7. Hiệu năng và chịu tải

| Vấn đề | Cách xử lý |
|---|---|
| Trang chủ hot, mọi người F5 | Cache nguyên khối trang chủ 30-60s, worker cập nhật khi có chương mới |
| Tác giả đăng chương, hàng nghìn người đọc cùng lúc | Nội dung là file tĩnh trên CDN, API chỉ trả metadata + quyền |
| Bình luận chương hot | Cursor pagination, cache 10s trang 1, ghi bất đồng bộ qua queue |
| Thống kê tác giả | Bảng `chapter_stats_daily` tổng hợp bằng job, Studio đọc bảng này |
| Đếm lượt đọc | Counter Redis, flush mỗi 30s, dedupe theo (user, chapter, ngày) |
| Tìm kiếm | `pg_trgm` + GIN; >100k truyện chuyển Meilisearch |

SLO: p95 API danh mục < 120ms, p95 nội dung chương < 200ms (cache hit < 40ms), 5xx < 0,1%,
job đối soát trễ < 1 giờ.

## 8. Bảo mật

- RBAC: `reader`, `author`, `moderator`, `admin`, `finance`; tách quyền duyệt KYC và duyệt rút tiền.
- Refresh token lưu hash, xoay vòng, thu hồi theo thiết bị; logout toàn bộ khi đổi mật khẩu.
- Role DB `payments` chỉ có quyền trên bảng sổ cái + `payouts`, không đọc nội dung.
- Webhook PSP: verify chữ ký, `psp_txn_id` unique chống replay, chỉ trả 200 sau khi ghi DB.
- Admin thao tác tiền (hoàn, freeze) là lệnh có lý do + audit log; không có "sửa số dư".
- PII (CCCD, số tài khoản) mã hoá cột (pgcrypto), che trong log, retention riêng.

## 9. Ranh giới module trong code

```
apps/api/src/
modules/auth/        # đăng nhập, phiên, thiết bị
modules/catalog/     # truyện, tag, tìm kiếm, trang chủ
modules/chapters/    # chương, lịch đăng, nội dung, quyền đọc
modules/reading/     # tiến độ đọc, đồng bộ thiết bị
modules/social/      # bình luận, reaction, theo dõi, thông báo
modules/payments/    # ví, nạp, unlock, membership, tip (role DB riêng)
modules/ledger/      # sổ cái kép: post(transaction) - chỉ module này ghi entries
modules/payouts/     # KYC, số dư khả dụng, lệnh rút, đối soát
modules/moderation/  # báo cáo, freeze nội dung/tiền, audit
modules/admin/       # cấu hình, dashboard
workers/             # hẹn giờ đăng, holding release, đối soát, push, thống kê
packages/contracts/  # zod schema + type dùng chung web/mobile
```

## 10. Điểm cần bạn chốt trước khi viết code

Client chạy thử là bản Godot hay web Next.js; cổng thanh toán VN nào; mức chia sẻ + holding mặc định.
