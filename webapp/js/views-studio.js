(function () {
  const V = (window.Views = window.Views || {});

  function authorContext() {
    const me = Store.currentUser();
    const authorId = me && me.role === 'author' ? me.id : '';
    return { me, authorId, profile: Store.author(authorId) || {} };
  }

  function storyRevenue(storyId) {
    return Store.db.ledger.transactions.reduce((sum, t) => {
      if (t.kind !== 'chapter_unlock') return sum;
      const ch = Store.chapter(t.ref);
      if (!ch || ch.storyId !== storyId) return sum;
      return sum + ((t.entries && t.entries[0]) ? -t.entries[0].amount : 0);
    }, 0);
  }

  V.studio = function () {
    const { me, authorId, profile } = authorContext();
    const stats = Store.stats(authorId);
    const pending = Store.pending(authorId);
    const available = Store.available(authorId);
    const frozen = Store.frozen(authorId);
    const stories = Store.storiesByAuthor(authorId);
    const week = stats.series.reduce((s, x) => s + x.amount, 0);
    const max = Math.max(1, ...stats.series.map((s) => s.amount));
    const payouts = Store.db.payouts.filter((p) => p.authorId === authorId);

    const chart = stats.series.map((s) =>
      '<div class="bar-chart__col"><div class="bar-chart__bar" style="height:' + Math.max(3, (s.amount / max) * 100) + '%" title="' + UI.money(s.amount) + '"></div>' +
      '<div class="bar-chart__label">' + s.label + '</div></div>').join('');

    const rows = stories.map((s) => {
      const chs = Store.chapters(s.id);
      return '<tr><td class="title"><a href="#/truyen/' + s.slug + '">' + UI.esc(s.title) + '</a>' +
        '<div class="small muted">' + UI.esc(s.genre) + ' · ' + ({ ongoing: 'Đang ra', completed: 'Hoàn thành', hiatus: 'Tạm dừng' }[s.status] || s.status) + '</div></td>' +
        '<td><span class="badge ' + (s.visibility === 'published' ? 'badge--free' : 'badge--draft') + '">' + (s.visibility === 'published' ? 'Đang đăng' : 'Bản nháp') + '</span></td>' +
        '<td class="num">' + chs.length + '</td>' +
        '<td class="num">' + UI.compact(s.reads) + '</td>' +
        '<td class="num">' + UI.money(storyRevenue(s.id)) + '</td>' +
        '<td style="text-align:right"><a class="btn btn--sm" href="#/studio/truyen/' + s.id + '">Quản lý chương</a></td></tr>';
    }).join('');

    const payoutRows = payouts.length ? payouts.map((p) =>
      '<div class="row-gap" style="padding:10px 0;border-bottom:1px solid var(--line)">' +
      '<div style="flex:1"><strong class="mono">' + UI.money(p.amount) + '</strong>' +
      '<div class="small muted">' + UI.dateTime(p.at) + ' · ' + (p.status === 'paid' ? 'đã chuyển khoản' : 'chờ duyệt') + '</div></div>' +
      (p.status === 'paid' ? '<span class="badge badge--free">Hoàn tất</span>'
        : '<span class="badge badge--lock">Đang xử lý</span>') + '</div>').join('')
      : '<div class="empty" style="padding:22px 0">Chưa có lệnh rút tiền nào.</div>';

    const canPayout = available >= Store.db.config.minPayout && profile.kyc === 'approved';

    const kycNote = profile.kyc === 'approved'
      ? '<div class="pill-note pill-note--good">KYC đã xác minh · tài khoản nhận tiền ' + UI.esc(profile.bank) + '</div>'
      : '<div class="pill-note">Chưa xác minh KYC. Bạn vẫn theo dõi doanh thu được, nhưng cần xác minh danh tính và tài khoản ngân hàng chính chủ trước khi rút tiền.</div>';

    const html = UI.shell('studio',
      '<div class="wrap" style="padding:34px 0 10px"><div class="spread" style="align-items:flex-end">' +
        '<div><div class="eyebrow">Studio tác giả</div>' +
          '<h1 class="display" style="font-size:36px;margin:8px 0 6px">' + UI.esc(profile.penName) + '</h1>' +
          '<p class="muted small" style="margin:0">Doanh thu cập nhật theo từng giao dịch, không phải số ước tính cuối tháng.</p></div>' +
        '<div class="row-gap"><button class="btn" data-action="new-story">Tạo truyện mới</button>' +
        '<a class="btn btn--ghost" href="#/so-cai">Xem sổ cái</a></div>' +
      '</div></div>' +

      '<section class="wrap" style="padding:20px 0 0"><div class="kpi-row">' +
        '<div class="kpi"><div class="kpi__label">Đang giữ</div><div class="kpi__value mono">' + UI.money(pending) + '</div>' +
          '<div class="kpi__foot">Giữ ' + Store.db.config.holdingDays + ' ngày để xử lý khiếu nại</div></div>' +
        '<div class="kpi kpi--accent"><div class="kpi__label">Khả dụng</div><div class="kpi__value mono">' + UI.money(available) + '</div>' +
          '<div class="kpi__foot">Rút tối thiểu ' + UI.money(Store.db.config.minPayout) + '</div></div>' +
        '<div class="kpi"><div class="kpi__label">7 ngày gần nhất</div><div class="kpi__value mono">' + UI.money(week) + '</div>' +
          '<div class="kpi__foot">' + stats.unlocks + ' lượt mở khoá · ' + stats.chapters + ' chương</div></div>' +
        '<div class="kpi"><div class="kpi__label">Ủng hộ nhận được</div><div class="kpi__value mono">' + UI.money(stats.tips) + '</div>' +
          '<div class="kpi__foot">Tác giả nhận ' + Math.round(Store.db.config.tipAuthorShare * 100) + '% mỗi lần ủng hộ</div></div>' +
      '</div></section>' +

      '<section class="wrap" style="padding:22px 0 0;display:grid;grid-template-columns:1.5fr 1fr;gap:20px;align-items:start">' +
        '<div class="panel"><div class="panel__head"><h3>Doanh thu 7 ngày</h3><span class="small muted">Sau khi trừ phí nền tảng</span></div>' +
          '<div class="panel__body"><div class="bar-chart">' + chart + '</div></div></div>' +
        '<div class="panel"><div class="panel__head"><h3>Rút tiền</h3>' +
          (frozen ? '<span class="badge badge--lock">Đang đóng băng</span>' : '') + '</div>' +
          '<div class="panel__body"><div style="padding:4px 0 12px">' + kycNote + '</div>' +
            '<form data-form="payout"><div class="field"><label>Số tiền rút</label>' +
              '<input type="number" name="amount" value="' + Math.max(Store.db.config.minPayout, Math.min(available, 200000)) + '" step="10000" min="' + Store.db.config.minPayout + '">' +
              '<span class="hint">Khả dụng ' + UI.money(available) + ' · tối thiểu ' + UI.money(Store.db.config.minPayout) + '</span></div>' +
              '<button class="btn btn--primary btn--wide" type="submit"' + (canPayout ? '' : ' disabled') + '>Tạo lệnh rút</button>' +
              (canPayout ? '' : '<div class="hint" style="margin-top:8px;text-align:center">Cần đạt mức tối thiểu ' + UI.money(Store.db.config.minPayout) + ' và KYC đã xác minh để tạo lệnh.</div>') +
            '</form>' +
            '<div class="hint" style="margin-top:8px;text-align:center">Đối soát doanh thu sẽ khả dụng khi dịch vụ vận hành thực tế được kết nối.</div>' +
            '<div class="hr"></div><div class="eyebrow" style="margin-bottom:6px">Lịch sử</div>' + payoutRows +
          '</div></div>' +
      '</section>' +

      '<section class="wrap" style="padding:22px 0 46px"><div class="panel">' +
        '<div class="panel__head"><h3>Truyện của bạn</h3><span class="small muted">' + stories.length + ' truyện</span></div>' +
        '<div class="panel__body" style="padding-top:0"><table class="table"><thead><tr>' +
          '<th>Truyện</th><th>Trạng thái</th><th class="num">Chương</th><th class="num">Lượt đọc</th><th class="num">Doanh thu</th><th></th>' +
        '</tr></thead><tbody>' + rows + '</tbody></table></div>' +
      '</div></section>');

    return { html };
  };

  V.studioStory = function (storyId) {
    const { authorId } = authorContext();
    const story = Store.story(storyId);
    if (!story || (story.authorId !== authorId && Store.currentUser().role !== 'admin')) {
      return { html: UI.shell('studio', '<div class="wrap empty">Không tìm thấy truyện trong Studio.</div>') };
    }
    const chapters = Store.chapters(story.id);
    const rows = chapters.map((c) =>
      '<tr><td class="num" style="width:60px">' + c.index + '</td>' +
      '<td class="title">' + UI.esc(c.title) + '</td>' +
      '<td><span class="badge ' + (c.status === 'published' ? 'badge--free' : c.status === 'scheduled' ? 'badge--live' : 'badge--draft') + '">' +
        (c.status === 'published' ? 'Đã đăng' : c.status === 'scheduled' ? 'Hẹn giờ' : 'Nháp') + '</span></td>' +
      '<td class="num">' + (c.price ? UI.money(c.price) : 'Miễn phí') + '</td>' +
      '<td class="num">' + (c.body ? c.body.join(' ').split(/\s+/).length : 0) + '</td>' +
      '<td style="text-align:right"><a class="btn btn--sm" href="#/studio/chuong/' + c.id + '">Sửa</a></td></tr>').join('');

    const html = UI.shell('studio',
      '<div class="wrap" style="padding:34px 0 10px">' +
        '<a href="#/studio" class="small muted">← Studio</a>' +
        '<div class="spread" style="margin-top:10px;align-items:flex-end">' +
          '<div><div class="eyebrow">' + UI.esc(story.genre) + '</div>' +
            '<h1 class="display" style="font-size:34px;margin:6px 0">' + UI.esc(story.title) + '</h1>' +
            '<div class="row-gap"><span class="badge ' + (story.visibility === 'published' ? 'badge--free' : 'badge--draft') + '">' + (story.visibility === 'published' ? 'Đang đăng' : 'Bản nháp') + '</span>' +
            '<span class="small muted">' + UI.compact(story.reads) + ' lượt đọc · ' + UI.money(storyRevenue(story.id)) + ' doanh thu</span></div></div>' +
          '<div class="row-gap">' +
            (story.visibility === 'draft' ? '<button class="btn" data-action="publish-story" data-id="' + story.id + '">Đăng truyện</button>' : '') +
            '<button class="btn btn--primary" data-action="new-chapter" data-id="' + story.id + '">Viết chương mới</button></div>' +
        '</div>' +
      '</div>' +
      '<section class="wrap" style="padding:22px 0 46px"><div class="panel">' +
        '<div class="panel__head"><h3>Danh sách chương</h3><span class="small muted">' + story.freeCount + ' chương đầu miễn phí</span></div>' +
        '<div class="panel__body" style="padding-top:0"><table class="table"><thead><tr><th>#</th><th>Tên chương</th><th>Trạng thái</th><th class="num">Giá</th><th class="num">Số chữ</th><th></th></tr></thead>' +
        '<tbody>' + (rows || '<tr><td colspan="6" class="empty">Chưa có chương. Viết chương đầu tiên.</td></tr>') + '</tbody></table></div>' +
      '</div></section>');
    return { html };
  };

  V.editor = function (chapterId) {
    const ch = Store.chapter(chapterId);
    if (!ch) return { html: UI.shell('studio', '<div class="wrap empty">Không tìm thấy chương.</div>') };
    const story = Store.story(ch.storyId);
    const words = (ch.body || []).join(' ').split(/\s+/).filter(Boolean).length;

    const html = UI.shell('studio',
      '<div class="wrap" style="padding:30px 0 60px;max-width:920px">' +
        '<a href="#/studio/truyen/' + story.id + '" class="small muted">← ' + UI.esc(story.title) + '</a>' +
        '<div class="spread" style="margin:12px 0 18px">' +
          '<h1 class="display" style="font-size:30px;margin:0">Soạn chương ' + ch.index + '</h1>' +
          '<div class="row-gap"><span class="chip mono" id="wordcount">' + words + ' chữ</span>' +
          '<span class="badge ' + (ch.status === 'published' ? 'badge--free' : 'badge--draft') + '">' + (ch.status === 'published' ? 'Đã đăng' : ch.status === 'scheduled' ? 'Hẹn giờ' : 'Bản nháp') + '</span></div>' +
        '</div>' +
        '<div class="panel"><div class="panel__body" style="padding-top:18px">' +
          '<form data-form="chapter" data-id="' + ch.id + '">' +
            '<div class="field"><label>Tên chương</label><input name="title" value="' + UI.esc(ch.title) + '" maxlength="300"></div>' +
            '<div class="field"><label>Nội dung</label>' +
              '<textarea name="body" id="chapter-body" style="min-height:340px;font-family:var(--font-read);font-size:16px">' + UI.esc((ch.body || []).join('\n\n')) + '</textarea>' +
              '<span class="hint">Mỗi dòng trống ngăn cách một đoạn. Nội dung thật sẽ được lưu trên object storage và phục vụ qua CDN, không nằm trong bảng chapters.</span></div>' +
            '<div class="field-row">' +
              '<div class="field"><label>Giá mở khoá (đồng)</label><input type="number" name="price" step="500" min="0" value="' + ch.price + '">' +
                '<span class="hint">0 = miễn phí. ' + story.freeCount + ' chương đầu luôn miễn phí.</span></div>' +
              '<div class="field"><label>Trạng thái</label><select name="status">' +
                '<option value="draft"' + (ch.status === 'draft' ? ' selected' : '') + '>Bản nháp</option>' +
                '<option value="scheduled"' + (ch.status === 'scheduled' ? ' selected' : '') + '>Hẹn giờ đăng</option>' +
                '<option value="published"' + (ch.status === 'published' ? ' selected' : '') + '>Đăng ngay</option>' +
              '</select></div>' +
            '</div>' +
            '<div class="row-gap" style="justify-content:flex-end;margin-top:6px">' +
              '<a class="btn" href="#/studio/truyen/' + story.id + '">Huỷ</a>' +
              '<button class="btn btn--primary" type="submit">Lưu chương</button>' +
            '</div>' +
          '</form>' +
        '</div></div>' +
      '</div>');
    return { html };
  };
})();
