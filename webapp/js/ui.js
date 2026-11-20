(function () {
  const ICONS = {
    search: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>',
    bell: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8"/><path d="M13.7 21a2 2 0 0 1-3.4 0"/></svg>',
    settings: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1A1.7 1.7 0 0 0 8.9 19a1.7 1.7 0 0 0-1.9.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1A1.7 1.7 0 0 0 5 8.9a1.7 1.7 0 0 0-.3-1.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.9.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.9V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/></svg>',
    lock: '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><rect x="4" y="10" width="16" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/></svg>',
    back: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m15 18-6-6 6-6"/></svg>',
    arrow: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M5 12h14"/><path d="m13 6 6 6-6 6"/></svg>',
    close: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    book: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5z"/><path d="M4 18.5V21h16"/></svg>'
  };

  const UI = {
    icon(name) { return ICONS[name] || ''; },
    esc(s) {
      return String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
    },
    money(n) {
      return Math.round(n || 0).toLocaleString('vi-VN') + 'đ';
    },
    compact(n) {
      if (n >= 1000000) return (n / 1000000).toFixed(n >= 10000000 ? 0 : 1).replace('.', ',') + 'tr';
      if (n >= 1000) return Math.round(n / 1000) + 'k';
      return String(n);
    },
    date(iso) {
      if (!iso) return '';
      const d = new Date(iso);
      return d.toLocaleDateString('vi-VN', { day: '2-digit', month: '2-digit', year: 'numeric' });
    },
    dateTime(iso) {
      if (!iso) return '';
      const d = new Date(iso);
      return d.toLocaleString('vi-VN', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' });
    },
    cover(story, cls) {
      return '<div class="cover ' + (cls || '') + '" style="--c1:' + story.c1 + ';--c2:' + story.c2 + '">' +
        '<div class="cover__glyph">' + UI.esc(story.glyph) + '</div>' +
        '<div><div class="cover__title">' + UI.esc(story.title) + '</div>' +
        '<div class="cover__author">' + UI.esc((Store.author(story.authorId) || {}).penName || '') + '</div></div></div>';
    },
    avatar(user, size) {
      const s = size || 34;
      const initials = (user && user.name ? user.name : '?').split(' ').map((w) => w[0]).slice(0, 2).join('');
      return '<div class="avatar" style="width:' + s + 'px;height:' + s + 'px;background:' + (user ? user.hue : '#666') + ';font-size:' + Math.round(s * 0.36) + 'px">' + UI.esc(initials) + '</div>';
    },
    roleLabel(role) {
      return { reader: 'Độc giả', author: 'Tác giả', admin: 'Quản trị' }[role] || role;
    }
  };

  UI.header = function (active) {
    const me = Store.currentUser();
    const nav = [
      { href: '#/', label: 'Khám phá', key: 'home' },
      { href: '#/tu-sach', label: 'Tủ sách', key: 'library' },
      { href: '#/studio', label: 'Studio tác giả', key: 'studio', show: me.role === 'author' || me.role === 'admin' },
      { href: '#/quan-tri', label: 'Kiểm duyệt', key: 'admin', show: me.role === 'admin' },
      { href: '#/so-cai', label: 'Sổ cái', key: 'ledger', show: me.role === 'admin' || me.role === 'author' }
    ].filter((n) => n.show !== false);

    const money = me.role === 'author' ? Store.available(me.id) : Store.wallet(me.id);
    const unread = Store.db.notifications.filter((n) => n.userId === me.id).length;

    return '<header class="site-header"><div class="wrap site-header__inner">' +
      '<a class="brand" href="#/"><span class="brand__mark">N</span><span>Nét Chữ<small>Đọc · Viết · Ủng hộ</small></span></a>' +
      '<nav class="nav">' + nav.map((n) =>
        '<a href="' + n.href + '" class="' + (active === n.key ? 'is-active' : '') + '">' + n.label + '</a>').join('') +
      '</nav>' +
      '<div class="header-tools">' +
        '<form class="search" data-form="search">' + UI.icon('search') +
          '<input name="q" placeholder="Tìm truyện, tác giả, tag…" aria-label="Tìm kiếm">' +
        '</form>' +
        '<div class="search-wrap" style="position:relative">' +
          '<button class="btn btn--ghost btn--sm" data-action="notifications" style="height:36px;width:36px;padding:0" aria-label="Thông báo">' +
            UI.icon('bell') + (unread ? '<span style="position:absolute;top:7px;right:7px;width:6px;height:6px;border-radius:50%;background:var(--accent)"></span>' : '') +
          '</button>' +
        '</div>' +
        (me.role === 'admin' ? '' : '<span class="chip mono" title="Số dư">' + UI.money(money) + '</span>') +
        '<button class="user-chip" data-action="account">' + UI.avatar(me, 30) +
          '<span class="user-chip__meta"><strong>' + UI.esc(me.name) + '</strong><span>' + UI.roleLabel(me.role) + '</span></span>' +
        '</button>' +
      '</div></div></header>';
  };

  UI.footer = function () {
    return '<footer class="site-footer"><div class="wrap row">' +
      '<span>Nét Chữ · bản demo giao diện và luồng tiền. Dữ liệu lưu trong trình duyệt của bạn.</span>' +
      '<span class="row-gap"><span class="chip chip--demo">Thanh toán mô phỏng</span>' +
      '<button class="btn btn--ghost btn--sm" data-action="reset-demo">Đặt lại dữ liệu</button></span>' +
      '</div></footer>';
  };

  UI.shell = function (active, inner) {
    return UI.header(active) + '<main>' + inner + '</main>' + UI.footer();
  };

  UI.storyCard = function (s) {
    const a = Store.author(s.authorId);
    return '<a class="story-card" href="#/truyen/' + s.slug + '">' + UI.cover(s, 'cover--card') +
      '<div><h3 class="story-card__title">' + UI.esc(s.title) + '</h3>' +
      '<div class="story-card__sub">' + UI.esc(a.penName) + ' · ' + UI.compact(s.reads) + ' lượt đọc</div></div>' +
      '<div class="story-card__tags">' + s.tags.slice(0, 2).map((t) => '<span class="tag">' + UI.esc(t) + '</span>').join('') + '</div></a>';
  };

  UI.toast = function (msg, kind) {
    const root = document.getElementById('toast-root');
    const el = document.createElement('div');
    el.className = 'toast' + (kind ? ' toast--' + kind : '');
    el.textContent = msg;
    root.appendChild(el);
    setTimeout(() => { el.style.opacity = '0'; el.style.transition = 'opacity .3s'; }, 2600);
    setTimeout(() => el.remove(), 3000);
  };

  UI.modal = function (opts) {
    const root = document.getElementById('overlay-root');
    const wrap = document.createElement('div');
    wrap.className = 'modal-backdrop';
    wrap.innerHTML = '<div class="modal" role="dialog" aria-modal="true">' +
      '<div class="modal__head"><h3>' + UI.esc(opts.title) + '</h3>' +
      '<button class="btn btn--ghost btn--sm" data-close style="padding:0;width:30px">' + UI.icon('close') + '</button></div>' +
      '<div class="modal__body">' + opts.body + '</div>' +
      (opts.footer === null ? '' : '<div class="modal__foot">' + (opts.footer || '<button class="btn" data-close>Đóng</button>') + '</div>') +
      '</div>';
    root.appendChild(wrap);
    const close = () => wrap.remove();
    wrap.addEventListener('click', (e) => {
      if (e.target === wrap || e.target.closest('[data-close]')) close();
    });
    document.addEventListener('keydown', function onKey(e) {
      if (e.key === 'Escape') { close(); document.removeEventListener('keydown', onKey); }
    });
    return { close, root: wrap };
  };

  UI.confirmUnlock = function (chapter) {
    const me = Store.currentUser();
    const story = Store.story(chapter.storyId);
    const author = Store.author(story.authorId);
    const share = Store.db.config.authorShare;
    const m = UI.modal({
      title: 'Mở khoá chương',
      body: '<p style="margin-top:0">Chương <strong>' + chapter.index + ': ' + UI.esc(chapter.title) + '</strong> của truyện <em>' + UI.esc(story.title) + '</em>.</p>' +
        '<div class="spread" style="padding:14px 0;border-top:1px solid var(--line);border-bottom:1px solid var(--line)">' +
          '<div><div class="eyebrow">Giá chương</div><div class="display" style="font-size:24px">' + UI.money(chapter.price) + '</div></div>' +
          '<div style="text-align:right"><div class="eyebrow">Số dư ví</div><div class="mono" style="font-size:15px">' + UI.money(Store.wallet(me.id)) + '</div></div>' +
        '</div>' +
        '<p class="small" style="margin-bottom:6px">Phân chia: tác giả <strong>' + Math.round(share * 100) + '%</strong> (' + UI.money(chapter.price * share) + '), nền tảng ' + Math.round((1 - share) * 100) + '% (' + UI.money(chapter.price * (1 - share)) + ').</p>' +
        '<p class="small muted" style="margin-top:0">Tiền của tác giả (' + UI.esc(author.penName) + ') vào sổ <em>đang giữ</em> ' + Store.db.config.holdingDays + ' ngày rồi mới thành khả dụng.</p>',
      footer: '<button class="btn" data-close>Huỷ</button><button class="btn btn--primary" data-pay>Thanh toán ' + UI.money(chapter.price) + '</button>'
    });
    m.root.querySelector('[data-pay]').addEventListener('click', () => {
      const res = Store.unlock(chapter.id);
      m.close();
      if (!res.ok) { UI.toast(res.message, 'err'); return; }
      UI.toast('Đã mở khoá — ghi sổ 3 bút toán cân bằng', 'ok');
      Router.render();
    });
  };

  UI.topupModal = function () {
    const me = Store.currentUser();
    const m = UI.modal({
      title: 'Nạp tiền vào ví',
      body: '<p class="small muted" style="margin-top:0">Đây là bản demo: nút bên dưới mô phỏng webhook đã xác thực của VNPay và ghi sổ ngay lập tức.</p>' +
        '<div class="row-gap" style="margin:16px 0">' +
        [50000, 100000, 200000, 500000].map((v) => '<button class="btn" data-amount="' + v + '">' + UI.money(v) + '</button>').join('') + '</div>' +
        '<div class="pill-note">Ví hiện tại: <strong>' + UI.money(Store.wallet(me.id)) + '</strong>. Phí cổng ' + (Store.db.config.gatewayFee * 100).toFixed(2) + '% trừ vào khoản nạp và được ghi thành một bút toán riêng.</div>',
      footer: null
    });
    m.root.querySelectorAll('[data-amount]').forEach((b) => b.addEventListener('click', () => {
      const res = Store.topup(Number(b.dataset.amount));
      m.close();
      UI.toast('Đã cộng ' + UI.money(res.credited) + ' (phí cổng ' + UI.money(res.fee) + ')', 'ok');
      Router.render();
    }));
  };

  UI.tipModal = function (authorId, storyId) {
    const me = Store.currentUser();
    const a = Store.author(authorId);
    const m = UI.modal({
      title: 'Ủng hộ ' + a.penName,
      body: '<p class="small muted" style="margin-top:0">Tiền vào sổ “đang giữ” của tác giả, sau ' + Store.db.config.holdingDays + ' ngày mới rút được.</p>' +
        '<div class="row-gap" style="margin:14px 0">' +
        [20000, 50000, 100000].map((v) => '<button class="btn" data-amount="' + v + '">' + UI.money(v) + '</button>').join('') + '</div>' +
        '<div class="field"><label>Lời nhắn (không bắt buộc)</label><input id="tip-msg" maxlength="140" placeholder="Cảm ơn bạn đã viết…"></div>',
      footer: '<button class="btn" data-close>Đóng</button><button class="btn btn--primary" data-confirm>Gửi</button>'
    });
    let amount = 50000;
    m.root.querySelectorAll('[data-amount]').forEach((b) => b.addEventListener('click', () => {
      amount = Number(b.dataset.amount);
      m.root.querySelectorAll('[data-amount]').forEach((x) => x.classList.remove('btn--dark'));
      b.classList.add('btn--dark');
    }));
    m.root.querySelector('[data-confirm]').addEventListener('click', () => {
      if (Store.wallet(me.id) < amount) { UI.toast('Số dư không đủ, nạp thêm nhé.', 'err'); return; }
      const msg = m.root.querySelector('#tip-msg').value.trim();
      Store.tip(authorId, amount, msg, storyId);
      m.close();
      UI.toast('Đã gửi ' + UI.money(amount) + ' tới ' + a.penName, 'ok');
      Router.render();
    });
  };

  UI.memberModal = function (authorId) {
    const a = Store.author(authorId);
    const price = 49000;
    const m = UI.modal({
      title: 'Hội viên ' + a.penName,
      body: '<p style="margin-top:0">Đọc sớm mọi chương mới và toàn bộ chương trả phí của tác giả trong 30 ngày.</p>' +
        '<div class="spread" style="padding:16px;border:1px solid var(--line);border-radius:12px"><div><div class="eyebrow">Gói 30 ngày</div><div class="display" style="font-size:26px">' + UI.money(price) + '</div></div>' +
        '<div class="small muted" style="text-align:right">Tác giả nhận ' + Math.round(Store.db.config.authorShare * 100) + '%<br>' + UI.money(price * Store.db.config.authorShare) + '</div></div>' +
        '<p class="small muted">Đang là hội viên? Quyền đọc áp dụng ngay cho mọi chương của tác giả này.</p>',
      footer: '<button class="btn" data-close>Đóng</button><button class="btn btn--primary" data-buy>Đăng ký</button>'
    });
    m.root.querySelector('[data-buy]').addEventListener('click', () => {
      const res = Store.subscribe(authorId, price, 30);
      if (!res.ok) { UI.toast(res.message, 'err'); return; }
      m.close();
      UI.toast('Đã đăng ký hội viên 30 ngày', 'ok');
      Router.render();
    });
  };

  UI.accountModal = function () {
    const me = Store.currentUser();
    const rows = Store.db.users.map((u) => {
      const sub = u.role === 'author' ? 'Tác giả · kiếm tiền từ truyện' : u.role === 'admin' ? 'Kiểm duyệt · đối soát' : 'Độc giả';
      return '<button class="ledger-entry" style="grid-template-columns:34px 1fr auto;width:100%;background:none;border:0;border-bottom:1px solid var(--line);padding:10px 0;text-align:left;cursor:pointer" data-user="' + u.id + '">' +
        UI.avatar(u, 32) + '<span><strong style="display:block;font-size:14px">' + UI.esc(u.name) + (u.id === me.id ? ' · đang dùng' : '') + '</strong>' +
        '<span class="small muted">' + sub + '</span></span>' +
        '<span class="small mono">' + (u.role === 'author' ? UI.money(Store.available(u.id)) : u.role === 'reader' ? UI.money(Store.wallet(u.id)) : '') + '</span></button>';
    }).join('');
    const m = UI.modal({
      title: 'Đổi tài khoản demo',
      body: '<p class="small muted" style="margin-top:0">Bản demo cho phép vào thẳng từng vai trò để xem cùng một dữ liệu từ ba góc nhìn.</p>' + rows,
      footer: '<button class="btn" data-close>Đóng</button>'
    });
    m.root.querySelectorAll('[data-user]').forEach((b) => b.addEventListener('click', () => {
      Store.setUser(b.dataset.user);
      m.close();
      const u = Store.currentUser();
      location.hash = u.role === 'admin' ? '#/quan-tri' : u.role === 'author' ? '#/studio' : '#/';
      Router.render();
    }));
  };

  UI.notificationsModal = function () {
    const me = Store.currentUser();
    const list = Store.db.notifications.filter((n) => n.userId === me.id);
    const m = UI.modal({
      title: 'Thông báo',
      body: list.length ? list.map((n) =>
        '<a href="' + n.href + '" data-close style="display:block;padding:12px 0;border-bottom:1px solid var(--line)">' +
        '<div style="font-size:13.5px">' + UI.esc(n.text) + '</div><div class="small muted" style="margin-top:2px">' + UI.esc(n.at) + '</div></a>').join('')
        : '<div class="empty">Chưa có thông báo. Theo dõi tác giả để nhận tin chương mới.</div>',
      footer: '<button class="btn" data-close>Đóng</button>'
    });
    m.root.querySelectorAll('a[data-close]').forEach((a) => a.addEventListener('click', () => m.close()));
  };

  window.UI = UI;
})();
