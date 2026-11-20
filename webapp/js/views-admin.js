(function () {
  const V = (window.Views = window.Views || {});

  function accBalance(code, ownerId) {
    const acc = Store.db.ledger.accounts.find((a) => a.code === code && a.ownerId === (ownerId || null));
    if (!acc) return 0;
    return Store.db.ledger.transactions.reduce((sum, tx) =>
      sum + tx.entries.reduce((s, e) => (e.accountId === acc.id ? s + e.amount : s), 0), 0);
  }

  function txTotal(tx) {
    return tx.entries.reduce((s, e) => s + e.amount, 0);
  }

  V.admin = function () {
    const me = Store.currentUser();
    if (me.role !== 'admin') {
      return { html: UI.shell('home', '<div class="wrap empty" style="padding:100px 0">Trang này dành cho quản trị viên. Chuyển tài khoản để xem.<br><button class="btn" data-action="account" style="margin-top:14px">Đổi tài khoản</button></div>') };
    }
    const open = Store.db.reports.filter((r) => r.status === 'open' || r.status === 'reviewing');
    const hidden = Store.db.stories.filter((s) => s.visibility === 'hidden');
    const payouts = Store.db.payouts.filter((p) => p.status === 'requested');
    const platform = accBalance('platform_revenue');
    const breaks = [
      { provider: 'VNPay', date: '2026-11-19', kind: 'amount_mismatch', expected: 1250000, actual: 1246500, ref: 'VNP-88123' },
      { provider: 'MoMo', date: '2026-11-19', kind: 'missing_in_db', expected: 300000, actual: 300000, ref: 'MMO-4471' }
    ];

    const reportRows = Store.db.reports.map((r) => {
      const story = Store.story(r.storyId);
      const closed = r.status === 'upheld' || r.status === 'dismissed';
      return '<tr><td class="title">' + (story ? UI.esc(story.title) : '—') +
        '<div class="small muted">' + UI.esc(r.detail) + '</div></td>' +
        '<td>' + (r.reason === 'copyright' ? 'Bản quyền' : r.reason === 'other' ? 'Khác' : r.reason) + '</td>' +
        '<td class="small muted">' + UI.esc(r.at) + '</td>' +
        '<td><span class="badge ' + (r.status === 'open' ? 'badge--lock' : r.status === 'upheld' ? 'badge--draft' : 'badge--free') + '">' +
          (r.status === 'open' ? 'Chờ xử lý' : r.status === 'upheld' ? 'Đã xử lý' : r.status === 'dismissed' ? 'Bỏ qua' : 'Đang xem') + '</span></td>' +
        '<td style="text-align:right;white-space:nowrap">' +
          (closed ? '<span class="small muted">—</span>' :
            '<button class="btn btn--sm" data-action="report-upheld" data-id="' + r.id + '">Ẩn truyện</button> ' +
            '<button class="btn btn--sm btn--ghost" data-action="report-dismissed" data-id="' + r.id + '">Bỏ qua</button>') +
        '</td></tr>';
    }).join('');

    const payoutRows = payouts.length ? payouts.map((p) => {
      const a = Store.author(p.authorId);
      return '<div class="row-gap" style="padding:12px 0;border-bottom:1px solid var(--line)">' +
        UI.avatar(Store.user(p.authorId), 34) +
        '<div style="flex:1"><strong style="font-size:14px">' + UI.esc(a.penName) + '</strong>' +
        '<div class="small muted">' + UI.money(p.amount) + ' · ' + UI.dateTime(p.at) + ' · ' + UI.esc(a.bank || 'chưa có tài khoản') + '</div></div>' +
        '<button class="btn btn--sm btn--primary" data-action="payout-paid" data-id="' + p.id + '">Duyệt chuyển khoản</button></div>';
    }).join('') : '<div class="empty" style="padding:18px 0">Không có lệnh rút nào đang chờ.</div>';

    const html = UI.shell('admin',
      '<div class="wrap" style="padding:34px 0 6px">' +
        '<div class="eyebrow">Kiểm duyệt & vận hành</div>' +
        '<h1 class="display" style="font-size:36px;margin:8px 0 6px">Bảng điều khiển</h1>' +
        '<p class="muted small" style="margin:0">Khiếu nại bản quyền, đối soát thanh toán và cấu hình chia sẻ doanh thu.</p>' +
      '</div>' +
      '<section class="wrap" style="padding:20px 0 0"><div class="kpi-row">' +
        '<div class="kpi"><div class="kpi__label">Báo cáo mở</div><div class="kpi__value">' + open.length + '</div><div class="kpi__foot">Ưu tiên bản quyền</div></div>' +
        '<div class="kpi"><div class="kpi__label">Truyện đang ẩn</div><div class="kpi__value">' + hidden.length + '</div><div class="kpi__foot">Tiền của tác giả bị giữ</div></div>' +
        '<div class="kpi"><div class="kpi__label">Lệnh rút chờ</div><div class="kpi__value">' + payouts.length + '</div><div class="kpi__foot">Cần duyệt tay</div></div>' +
        '<div class="kpi kpi--accent"><div class="kpi__label">Doanh thu nền tảng</div><div class="kpi__value mono">' + UI.money(platform) + '</div><div class="kpi__foot">Sau chia sẻ tác giả</div></div>' +
      '</div></section>' +

      '<section class="wrap" style="padding:22px 0 0"><div class="panel">' +
        '<div class="panel__head"><h3>Báo cáo vi phạm</h3><span class="small muted">Ẩn truyện sẽ đóng băng tiền đang giữ của tác giả</span></div>' +
        '<div class="panel__body" style="padding-top:0"><table class="table"><thead><tr><th>Truyện / nội dung</th><th>Lý do</th><th>Thời điểm</th><th>Trạng thái</th><th></th></tr></thead>' +
        '<tbody>' + (reportRows || '<tr><td colspan="5" class="empty">Không có báo cáo nào.</td></tr>') + '</tbody></table></div></div>' +
      '</section>' +

      '<section class="wrap" style="padding:20px 0 0;display:grid;grid-template-columns:1fr 1fr;gap:20px;align-items:start">' +
        '<div class="panel"><div class="panel__head"><h3>Đối soát với cổng thanh toán</h3><span class="small muted">19/11/2026</span></div>' +
          '<div class="panel__body" style="padding-top:0"><table class="table"><thead><tr><th>Cổng</th><th>Loại lệch</th><th class="num">Chênh lệch</th><th>Tham chiếu</th></tr></thead><tbody>' +
          breaks.map((b) => '<tr><td>' + b.provider + '</td><td>' + (b.kind === 'amount_mismatch' ? 'Sai số tiền' : 'Có ở cổng, thiếu trong DB') + '</td>' +
            '<td class="num" style="color:var(--accent-dark)">' + UI.money(b.actual - b.expected) + '</td><td class="small muted">' + b.ref + '</td></tr>').join('') +
          '</tbody></table><p class="small muted" style="margin:12px 0 0">Không tự sửa số dư. Mỗi lệch tạo một bản ghi để người vận hành xử lý và ghi audit.</p></div></div>' +
        '<div class="panel"><div class="panel__head"><h3>Duyệt lệnh rút</h3></div><div class="panel__body">' + payoutRows + '</div></div>' +
      '</section>' +

      '<section class="wrap" style="padding:20px 0 46px"><div class="panel">' +
        '<div class="panel__head"><h3>Cấu hình chia sẻ doanh thu</h3><span class="small muted">Chỉ áp dụng cho giao dịch mới</span></div>' +
        '<div class="panel__body"><form data-form="config"><div class="field-row" style="grid-template-columns:repeat(4,1fr)">' +
          '<div class="field"><label>Tác giả nhận (%)</label><input type="number" name="share" min="50" max="100" value="' + Math.round(Store.db.config.authorShare * 100) + '"></div>' +
          '<div class="field"><label>Giữ tiền (ngày)</label><input type="number" name="holding" min="0" max="60" value="' + Store.db.config.holdingDays + '"></div>' +
          '<div class="field"><label>Rút tối thiểu (đ)</label><input type="number" name="minPayout" step="10000" value="' + Store.db.config.minPayout + '"></div>' +
          '<div class="field"><label>Phí cổng (%)</label><input type="number" name="fee" step="0.01" value="' + (Store.db.config.gatewayFee * 100).toFixed(2) + '"></div>' +
        '</div><div class="row-gap" style="justify-content:flex-end"><button class="btn btn--primary" type="submit">Lưu cấu hình</button></div></form>' +
        '<div class="pill-note" style="margin-top:6px">Mỗi transaction lưu tỷ lệ chia tại thời điểm phát sinh, nên đổi cấu hình không làm sai lịch sử doanh thu đã ghi.</div>' +
        '</div></div></section>');
    return { html };
  };

  V.ledger = function () {
    const txs = Store.ledgerTransactions();
    const revenue = accBalance('platform_revenue');
    const pending = Store.db.authors.reduce((s, a) => s + Store.pending(a.userId), 0);
    const available = Store.db.authors.reduce((s, a) => s + Store.available(a.userId), 0);
    const cashIn = accBalance('cash_in');

    const rows = txs.slice(0, 60).map((tx) => {
      const total = txTotal(tx);
      const story = tx.ref && Store.chapter(tx.ref) ? Store.story(Store.chapter(tx.ref).storyId) : null;
      const entries = tx.entries.map((e) => {
        const acc = Store.db.ledger.accounts.find((a) => a.id === e.accountId) || {};
        return '<div class="ledger-entry"><span>' + UI.esc(Store.accountLabel(e.accountId)) + '</span>' +
          '<span class="amt ' + (e.amount > 0 ? 'amt--pos' : 'amt--neg') + '">' + (e.amount > 0 ? '+' : '') + UI.money(e.amount) + '</span></div>';
      }).join('');
      const kindLabel = {
        topup: 'Nạp tiền', chapter_unlock: 'Mở khoá', tip: 'Ủng hộ', membership: 'Hội viên',
        payout_request: 'Yêu cầu rút', payout_paid: 'Đã chuyển khoản', release: 'Giải phóng tiền'
      }[tx.kind] || tx.kind;
      return '<details class="ledger-tx"><summary class="ledger-tx__head">' +
        '<span class="ledger-tx__kind">' + UI.esc(kindLabel) + '</span>' +
        '<span>' + UI.esc(tx.memo || '—') + '</span>' +
        '<span class="small muted hide-sm">' + UI.dateTime(tx.at) + '</span>' +
        '<span class="mono small" style="text-align:right;color:' + (total === 0 ? 'var(--ok)' : 'var(--accent-dark)') + '">Σ ' + total + '</span>' +
        '<span class="small muted">›</span></summary>' +
        '<div class="ledger-entries">' + entries +
        '<div class="ledger-entry" style="border-top:1px solid var(--line);margin-top:4px;padding-top:8px"><span class="small muted">Tổng (phải bằng 0)</span>' +
        '<span class="amt mono small">' + total + '</span></div></div></details>';
    }).join('');

    const html = UI.shell('ledger',
      '<div class="wrap" style="padding:34px 0 10px">' +
        '<div class="eyebrow">Minh bạch tài chính</div>' +
        '<h1 class="display" style="font-size:36px;margin:8px 0 6px">Sổ cái</h1>' +
        '<p class="muted small" style="max-width:70ch;margin:0">Mỗi giao dịch là một bộ bút toán ghi nợ và ghi có có tổng bằng 0. Không có cột số dư nào được cập nhật trực tiếp — số dư luôn là tổng của các bút toán.</p>' +
      '</div>' +
      '<section class="wrap" style="padding:20px 0 0"><div class="kpi-row">' +
        '<div class="kpi"><div class="kpi__label">Tiền nạp vào</div><div class="kpi__value mono">' + UI.money(-cashIn) + '</div><div class="kpi__foot">Qua cổng thanh toán (mô phỏng)</div></div>' +
        '<div class="kpi"><div class="kpi__label">Đang giữ của tác giả</div><div class="kpi__value mono">' + UI.money(pending) + '</div><div class="kpi__foot">Chưa rút được</div></div>' +
        '<div class="kpi"><div class="kpi__label">Khả dụng của tác giả</div><div class="kpi__value mono">' + UI.money(available) + '</div><div class="kpi__foot">Có thể tạo lệnh rút</div></div>' +
        '<div class="kpi kpi--accent"><div class="kpi__label">Doanh thu nền tảng</div><div class="kpi__value mono">' + UI.money(revenue) + '</div><div class="kpi__foot">' + txs.length + ' transaction</div></div>' +
      '</div></section>' +
      '<section class="wrap" style="padding:22px 0 46px"><div class="panel"><div class="panel__head"><h3>Giao dịch gần nhất</h3>' +
        '<span class="small muted">Bấm để xem các bút toán</span></div>' +
        '<div style="padding:0 0 4px">' + rows + '</div></div>' +
        '<p class="small muted" style="margin-top:14px">Trong bản thật: transaction chạy ở isolation SERIALIZABLE, khoá idempotency unique, và trigger deferred từ chối COMMIT nếu tổng bút toán khác 0.</p></section>');
    return { html };
  };
})();
