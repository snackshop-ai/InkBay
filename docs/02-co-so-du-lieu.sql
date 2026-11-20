-- =============================================================================
-- Nền tảng đọc truyện cộng đồng - schema PostgreSQL 16
-- Đơn vị tiền: đồng (bigint, không thập phân). Mọi ghi nợ dùng số âm.
-- Nguyên tắc: số dư KHÔNG lưu thành cột; luôn suy ra từ sổ cái kép.
-- =============================================================================

create extension if not exists pgcrypto;   -- gen_random_uuid()
create extension if not exists citext;     -- email không phân biệt hoa thường
create extension if not exists btree_gist; -- ràng buộc chồng lấn gói hội viên
create extension if not exists pg_trgm;    -- tìm kiếm tên truyện gần đúng

-- ---------------------------------------------------------------- ENUMS
create type user_role as enum ('reader', 'author', 'moderator', 'admin', 'finance');
create type user_status as enum ('active', 'suspended', 'deleted');
create type kyc_status as enum ('unverified', 'pending', 'approved', 'rejected');
create type story_status as enum ('ongoing', 'completed', 'hiatus');
create type story_visibility as enum ('draft', 'published', 'hidden', 'removed');
create type chapter_status as enum ('draft', 'scheduled', 'published', 'hidden');
create type subscription_status as enum ('active', 'canceled', 'expired', 'past_due');
create type unlock_source as enum ('purchase', 'membership', 'gift', 'author');
create type report_reason as enum ('copyright', 'sexual', 'violence', 'hate', 'spam', 'other');
create type report_status as enum ('open', 'reviewing', 'upheld', 'dismissed');
create type payout_status as enum ('requested', 'reviewing', 'approved', 'processing', 'paid', 'rejected', 'failed');
create type psp_provider as enum ('vnpay', 'momo', 'zalopay', 'apple', 'google');
create type psp_status as enum ('pending', 'succeeded', 'failed', 'refunded');
create type ledger_kind as enum ('topup', 'chapter_unlock', 'tip', 'membership', 'payout_request', 'payout_paid', 'refund', 'adjustment', 'fee');
create type account_owner as enum ('user', 'author', 'platform', 'external');
create type moderation_action as enum ('hide_content', 'restore_content', 'freeze_payouts', 'unfreeze_payouts', 'warn_user', 'ban_user', 'refund');

-- ---------------------------------------------------------------- USERS & AUTH
create table users (
  id            uuid primary key default gen_random_uuid(),
  email         citext unique,
  phone         text unique,
  password_hash text not null,
  display_name  text not null check (char_length(display_name) between 1 and 60),
  avatar_url    text,
  roles         user_role[] not null default '{reader}',
  status        user_status not null default 'active',
  locale        text not null default 'vi-VN',
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint users_contact_required check (email is not null or phone is not null)
);

create table user_devices (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null references users(id) on delete cascade,
  device_name        text,
  platform           text not null check (platform in ('web', 'ios', 'android')),
  refresh_token_hash text not null unique,
  last_seen_at       timestamptz not null default now(),
  expires_at         timestamptz not null,
  revoked_at         timestamptz,
  created_at         timestamptz not null default now()
);
create index on user_devices (user_id) where revoked_at is null;

-- ---------------------------------------------------------------- AUTHOR
create table author_profiles (
  user_id                    uuid primary key references users(id) on delete cascade,
  pen_name                   text not null unique,
  bio                        text,
  avatar_url                 text,
  kyc_status                 kyc_status not null default 'unverified',
  kyc_provider               text,
  kyc_reference              text,
  kyc_verified_at            timestamptz,
  kyc_rejection_reason       text,
  payout_bank_code           text,
  payout_account_number_enc  bytea,          -- pgp_sym_encrypt, khoá ở secret manager
  payout_account_holder      text,
  payout_account_verified_at timestamptz,
  is_featured                boolean not null default false,
  created_at                 timestamptz not null default now(),
  updated_at                 timestamptz not null default now(),
  -- không cho phép rút tiền nếu chưa xác minh danh tính + tài khoản nhận tiền
  constraint kyc_required_for_payout
    check (payout_account_verified_at is null or kyc_status = 'approved')
);

-- ---------------------------------------------------------------- STORIES
create table stories (
  id                          uuid primary key default gen_random_uuid(),
  author_id                   uuid not null references users(id) on delete restrict,
  slug                        text not null unique check (slug ~ '^[a-z0-9-]+$'),
  title                       text not null check (char_length(title) between 1 and 200),
  synopsis                    text not null default '',
  cover_url                   text,
  status                      story_status not null default 'ongoing',
  visibility                  story_visibility not null default 'draft',
  language                    text not null default 'vi',
  free_chapter_count          integer not null default 5 check (free_chapter_count >= 0),
  default_chapter_price       bigint not null default 0 check (default_chapter_price >= 0),
  membership_early_access_days integer not null default 0 check (membership_early_access_days between 0 and 30),
  chapter_count               integer not null default 0,
  word_count                  bigint not null default 0,
  rating_avg                  numeric(3,2) not null default 0,
  rating_count                integer not null default 0,
  follower_count              integer not null default 0,
  published_at                timestamptz,
  created_at                  timestamptz not null default now(),
  updated_at                  timestamptz not null default now(),
  search_vector               tsvector generated always as (
                                setweight(to_tsvector('simple', coalesce(title, '')), 'A') ||
                                setweight(to_tsvector('simple', coalesce(synopsis, '')), 'B')
                              ) stored
);
create index stories_feed_idx on stories (visibility, published_at desc)
  where visibility = 'published';
create index stories_author_idx on stories (author_id, updated_at desc);
create index stories_search_idx on stories using gin (search_vector);
create index stories_title_trgm_idx on stories using gin (title gin_trgm_ops);

create table tags (
  id   serial primary key,
  name text not null unique,
  slug text not null unique
);

create table story_tags (
  story_id uuid not null references stories(id) on delete cascade,
  tag_id   integer not null references tags(id) on delete cascade,
  primary key (story_id, tag_id)
);
create index on story_tags (tag_id);

create table follows (
  follower_id uuid not null references users(id) on delete cascade,
  author_id   uuid not null references users(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (follower_id, author_id),
  constraint no_self_follow check (follower_id <> author_id)
);
create index on follows (author_id);

-- ---------------------------------------------------------------- CHAPTERS
-- Nội dung chương nằm trên object storage; DB giữ key + hash để kiểm toàn vẹn.
create table chapters (
  id             uuid primary key default gen_random_uuid(),
  story_id       uuid not null references stories(id) on delete cascade,
  author_id      uuid not null references users(id) on delete restrict,
  index_no       integer not null check (index_no >= 1),
  title          text not null check (char_length(title) between 1 and 300),
  content_key    text,                       -- s3://.../chapter/<id>/v3.md
  content_sha256 text,
  char_count     integer not null default 0,
  page_count     integer not null default 1,
  price          bigint not null default 0 check (price >= 0),  -- 0 = miễn phí
  status         chapter_status not null default 'draft',
  version        integer not null default 1,
  publish_at     timestamptz,                -- hẹn giờ đăng
  published_at   timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (story_id, index_no),
  constraint published_needs_content
    check (status <> 'published' or (content_key is not null and published_at is not null))
);
create index chapters_story_idx on chapters (story_id, index_no);
create index chapters_schedule_idx on chapters (publish_at)
  where status = 'scheduled';
-- chương mới nhất của từng truyện (feed "vừa cập nhật")
create index chapters_latest_idx on chapters (story_id, published_at desc)
  where status = 'published';

-- Trang nội dung: client tải theo trang, không bao giờ nhận cả chương một lần.
create table chapter_pages (
  chapter_id    uuid not null references chapters(id) on delete cascade,
  page_no       integer not null check (page_no >= 1),
  content_key   text not null,
  char_count    integer not null default 0,
  primary key (chapter_id, page_no)
);

-- ---------------------------------------------------------------- QUYỀN ĐỌC
create table chapter_unlocks (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null references users(id) on delete cascade,
  chapter_id            uuid not null references chapters(id) on delete cascade,
  story_id              uuid not null references stories(id) on delete cascade,
  price_paid            bigint not null check (price_paid >= 0),
  source                unlock_source not null default 'purchase',
  ledger_transaction_id uuid,     -- FK thêm sau khi tạo ledger_transactions
  granted_at            timestamptz not null default now(),
  unique (user_id, chapter_id)
);
create index on chapter_unlocks (story_id, user_id);

create table author_membership_plans (
  id            uuid primary key default gen_random_uuid(),
  author_id     uuid not null references users(id) on delete cascade,
  name          text not null,
  price         bigint not null check (price > 0),
  duration_days integer not null check (duration_days between 7 and 365),
  perks         jsonb not null default '{}'::jsonb,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now()
);

create table author_subscriptions (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null references users(id) on delete cascade,
  author_id             uuid not null references users(id) on delete cascade,
  plan_id               uuid not null references author_membership_plans(id) on delete restrict,
  status                subscription_status not null default 'active',
  period                tstzrange not null,
  canceled_at           timestamptz,
  ledger_transaction_id uuid,
  created_at            timestamptz not null default now(),
  -- một người không thể có 2 gói active chồng thời gian cho cùng một tác giả
  constraint no_overlapping_membership exclude using gist (
    user_id with =, author_id with =, period with &&
  ) where (status = 'active')
);
create index on author_subscriptions (author_id, status);

create table tips (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null references users(id) on delete cascade,
  author_id             uuid not null references users(id) on delete cascade,
  story_id              uuid references stories(id) on delete set null,
  amount                bigint not null check (amount > 0),
  message               text check (char_length(message) <= 500),
  ledger_transaction_id uuid,
  created_at            timestamptz not null default now()
);
create index on tips (author_id, created_at desc);

-- ---------------------------------------------------------------- ĐỌC & TƯƠNG TÁC
create table reading_progress (
  user_id           uuid not null references users(id) on delete cascade,
  story_id          uuid not null references stories(id) on delete cascade,
  last_chapter_id   uuid references chapters(id) on delete set null,
  last_chapter_index integer,
  page_no           integer not null default 1,
  scroll_ratio      numeric(5,4) not null default 0 check (scroll_ratio between 0 and 1),
  device_id         uuid references user_devices(id) on delete set null,
  updated_at        timestamptz not null default now(),
  primary key (user_id, story_id)
);

create table comments (
  id          uuid primary key default gen_random_uuid(),
  story_id    uuid not null references stories(id) on delete cascade,
  chapter_id  uuid references chapters(id) on delete cascade,
  user_id     uuid not null references users(id) on delete cascade,
  parent_id   uuid references comments(id) on delete cascade,
  body        text not null check (char_length(body) between 1 and 2000),
  status      text not null default 'visible' check (status in ('visible', 'hidden', 'deleted')),
  like_count  integer not null default 0,
  reply_count integer not null default 0,
  created_at  timestamptz not null default now(),
  edited_at   timestamptz,
  deleted_at  timestamptz
);
create index comments_chapter_idx on comments (chapter_id, created_at desc, id desc)
  where status = 'visible';
create index comments_story_idx on comments (story_id, created_at desc, id desc)
  where status = 'visible' and chapter_id is null;
create index comments_parent_idx on comments (parent_id, created_at, id)
  where status = 'visible';

create table reactions (
  user_id     uuid not null references users(id) on delete cascade,
  target_type text not null check (target_type in ('story', 'chapter', 'comment')),
  target_id   uuid not null,
  kind        text not null default 'like' check (kind in ('like', 'love', 'laugh', 'sad')),
  created_at  timestamptz not null default now(),
  primary key (user_id, target_type, target_id)
);
create index on reactions (target_type, target_id);

create table notifications (
  id         bigserial primary key,
  user_id    uuid not null references users(id) on delete cascade,
  type       text not null,
  payload    jsonb not null default '{}'::jsonb,
  read_at    timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_inbox_idx on notifications (user_id, created_at desc);
create index notifications_unread_idx on notifications (user_id) where read_at is null;

create table chapter_stats_daily (
  chapter_id uuid not null references chapters(id) on delete cascade,
  day        date not null,
  reads      integer not null default 0,
  unlocks    integer not null default 0,
  revenue    bigint not null default 0,
  primary key (chapter_id, day)
);

-- ---------------------------------------------------------------- SỔ CÁI KÉP
create table ledger_accounts (
  id         bigserial primary key,
  owner_type account_owner not null,
  owner_id   uuid,                 -- users.id hoặc author_profiles.user_id
  code       text not null,        -- reader_wallet | author_pending | author_available | platform_revenue | ...
  currency   char(3) not null default 'VND',
  created_at timestamptz not null default now(),
  unique (owner_type, owner_id, code, currency)
);
create unique index ledger_accounts_platform_code_idx
  on ledger_accounts (code, currency) where owner_type in ('platform', 'external');

create table ledger_transactions (
  id                 uuid primary key default gen_random_uuid(),
  kind               ledger_kind not null,
  idempotency_key    text not null unique,
  actor_user_id      uuid references users(id) on delete set null,
  ref_type           text,                 -- 'chapter' | 'story' | 'subscription' | 'payout' | 'topup'
  ref_id             uuid,
  author_share_rate  numeric(5,4),         -- snapshot cấu hình tại thời điểm giao dịch
  memo               text,
  created_at         timestamptz not null default now(),
  posted_at          timestamptz not null default now()
);
create index on ledger_transactions (created_at desc);
create index on ledger_transactions (ref_type, ref_id);

create table ledger_entries (
  id             bigserial primary key,
  transaction_id uuid not null references ledger_transactions(id) on delete restrict,
  account_id     bigint not null references ledger_accounts(id) on delete restrict,
  amount         bigint not null check (amount <> 0),
  created_at     timestamptz not null default now()
);
create index on ledger_entries (transaction_id);
create index on ledger_entries (account_id);

-- Mỗi transaction phải cân bằng (tổng = 0), kiểm tra khi COMMIT để cho phép chèn nhiều dòng.
create or replace function assert_ledger_balanced() returns trigger
language plpgsql as $$
declare
  total bigint;
begin
  select coalesce(sum(amount), 0) into total
  from ledger_entries where transaction_id = new.transaction_id;
  if total <> 0 then
    raise exception 'Sổ cái không cân bằng cho transaction % (lệch %)', new.transaction_id, total;
  end if;
  return null;
end $$;

create constraint trigger ledger_balanced
  after insert or update or delete on ledger_entries
  deferrable initially deferred
  for each row execute function assert_ledger_balanced();

create view account_balances as
  select a.id as account_id, a.owner_type, a.owner_id, a.code, a.currency,
         coalesce(sum(e.amount), 0)::bigint as balance
  from ledger_accounts a
  left join ledger_entries e on e.account_id = a.id
  group by a.id;

alter table chapter_unlocks
  add constraint chapter_unlocks_ledger_fk
  foreign key (ledger_transaction_id) references ledger_transactions(id);
alter table tips
  add constraint tips_ledger_fk
  foreign key (ledger_transaction_id) references ledger_transactions(id);
alter table author_subscriptions
  add constraint subscriptions_ledger_fk
  foreign key (ledger_transaction_id) references ledger_transactions(id);

-- ---------------------------------------------------------------- NẠP TIỀN / PSP
create table psp_transactions (
  id             uuid primary key default gen_random_uuid(),
  provider       psp_provider not null,
  psp_txn_id     text not null,
  user_id        uuid references users(id) on delete set null,
  amount         bigint not null check (amount > 0),
  currency       char(3) not null default 'VND',
  status         psp_status not null default 'pending',
  signature_ok   boolean not null default false,
  raw_payload    jsonb not null default '{}'::jsonb,
  error_code     text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (provider, psp_txn_id)     -- chống replay webhook
);
create index on psp_transactions (user_id, created_at desc);

create table wallet_topups (
  id                     uuid primary key default gen_random_uuid(),
  user_id                uuid not null references users(id) on delete restrict,
  amount                 bigint not null check (amount > 0),
  provider               psp_provider not null,
  psp_transaction_id     uuid references psp_transactions(id),
  ledger_transaction_id  uuid references ledger_transactions(id),
  expires_at             timestamptz,
  created_at             timestamptz not null default now()
);

-- ---------------------------------------------------------------- RÚT TIỀN
create table payouts (
  id                    uuid primary key default gen_random_uuid(),
  author_id             uuid not null references users(id) on delete restrict,
  amount                bigint not null check (amount >= 100000),
  transfer_fee          bigint not null default 0 check (transfer_fee >= 0),
  tax_withheld          bigint not null default 0 check (tax_withheld >= 0),
  net_amount            bigint generated always as (amount - transfer_fee - tax_withheld) stored,
  status                payout_status not null default 'requested',
  bank_code             text not null,
  account_number_enc    bytea not null,
  account_holder        text not null,
  idempotency_key       text not null unique,
  ledger_transaction_id uuid references ledger_transactions(id),
  kyc_checked_at        timestamptz,
  reviewer_id           uuid references users(id) on delete set null,
  failure_reason        text,
  requested_at          timestamptz not null default now(),
  processed_at          timestamptz,
  constraint payout_net_positive check (amount > transfer_fee + tax_withheld)
);
create index payouts_author_idx on payouts (author_id, requested_at desc);
create index payouts_queue_idx on payouts (status, requested_at) where status in ('requested', 'reviewing', 'approved');

-- ---------------------------------------------------------------- KIỂM DUYỆT
create table copyright_reports (
  id             uuid primary key default gen_random_uuid(),
  reporter_id    uuid not null references users(id) on delete restrict,
  story_id       uuid references stories(id) on delete set null,
  chapter_id     uuid references chapters(id) on delete set null,
  reason         report_reason not null,
  detail         text not null,
  evidence_url   text,
  status         report_status not null default 'open',
  assigned_to    uuid references users(id) on delete set null,
  resolution     text,
  created_at     timestamptz not null default now(),
  resolved_at    timestamptz,
  constraint report_has_target check (story_id is not null or chapter_id is not null)
);
create index reports_open_idx on copyright_reports (status, created_at)
  where status in ('open', 'reviewing');

create table moderation_actions (
  id          bigserial primary key,
  report_id   uuid references copyright_reports(id) on delete set null,
  actor_id    uuid not null references users(id) on delete restrict,
  action      moderation_action not null,
  target_type text not null,
  target_id   uuid not null,
  reason      text not null,
  expires_at  timestamptz,
  created_at  timestamptz not null default now()
);
create index on moderation_actions (target_type, target_id);

-- Tiền của nội dung đang bị khiếu nại: đóng băng, không cho job holding giải phóng.
create table payout_freezes (
  id         uuid primary key default gen_random_uuid(),
  author_id  uuid not null references users(id) on delete cascade,
  story_id   uuid references stories(id) on delete cascade,
  report_id  uuid references copyright_reports(id) on delete set null,
  amount     bigint,                 -- null = đóng băng toàn bộ số dư đang giữ
  reason     text not null,
  created_at timestamptz not null default now(),
  released_at timestamptz
);
create index payout_freezes_open_idx on payout_freezes (author_id) where released_at is null;

-- ---------------------------------------------------------------- ĐỐI SOÁT & VẬN HÀNH
create table reconciliation_breaks (
  id              bigserial primary key,
  provider        psp_provider not null,
  business_date   date not null,
  kind            text not null check (kind in ('missing_in_psp', 'missing_in_db', 'amount_mismatch', 'status_mismatch')),
  expected_amount bigint,
  actual_amount   bigint,
  reference       text,
  status          text not null default 'open' check (status in ('open', 'resolved', 'ignored')),
  note            text,
  created_at      timestamptz not null default now(),
  resolved_at     timestamptz
);
create index on reconciliation_breaks (provider, business_date) where status = 'open';

create table platform_config (
  key        text primary key,
  value      jsonb not null,
  updated_by uuid references users(id) on delete set null,
  updated_at timestamptz not null default now()
);
insert into platform_config (key, value) values
  ('author_share_rate', '0.88'::jsonb),
  ('holding_days', '10'::jsonb),
  ('min_payout', '100000'::jsonb),
  ('tax_withholding_rate', '0'::jsonb),
  ('gateway_fee_rate', '0.0165'::jsonb);

create table audit_log (
  id          bigserial primary key,
  actor_id    uuid references users(id) on delete set null,
  action      text not null,
  target_type text not null,
  target_id   text not null,
  before      jsonb,
  after       jsonb,
  ip          inet,
  created_at  timestamptz not null default now()
);
create index on audit_log (target_type, target_id, created_at desc);

-- Nhật ký truy cập nội dung: phục vụ điều tra rò rỉ và chống cào dữ liệu.
-- Bảng lớn: partition theo tháng trên created_at khi lên production.
create table chapter_access_logs (
  id              bigserial primary key,
  user_id         uuid references users(id) on delete set null,
  session_id      uuid,
  chapter_id      uuid not null references chapters(id) on delete cascade,
  page_no         integer,
  ip              inet,
  user_agent      text,
  watermark_token text,
  created_at      timestamptz not null default now()
);
create index access_logs_user_idx on chapter_access_logs (user_id, created_at desc);
create index access_logs_chapter_idx on chapter_access_logs (chapter_id, created_at desc);

-- ---------------------------------------------------------------- QUYỀN TỐI THIỂU
-- Role riêng cho dịch vụ thanh toán: không đọc được nội dung truyện.
-- create role app_payments login password '...';
-- grant select, insert on ledger_transactions, ledger_entries, payouts, psp_transactions,
--   wallet_topups, chapter_unlocks, tips, author_subscriptions to app_payments;
-- grant select on ledger_accounts, platform_config to app_payments;
-- grant usage, select on all sequences in schema public to app_payments;
-- revoke all on chapters, chapter_pages from app_payments;

-- ---------------------------------------------------------------- BẤT BIẾN QUAN TRỌNG
-- 1. Sổ cái chỉ ghi thêm (append-only). Sửa sai bằng transaction bù, không UPDATE/DELETE entry.
-- 2. Không có cột balance: đọc từ account_balances hoặc cache Redis có TTL ngắn.
-- 3. Transaction tiền chạy ở isolation SERIALIZABLE + retry 3 lần khi lỗi 40001.
-- 4. Mọi API ghi tiền bắt buộc idempotency_key; khoá trùng trả lại kết quả cũ, không lỗi.
