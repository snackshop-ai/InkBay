(function () {
  const app = document.getElementById('app');
  let cleanup = null;
  let currentKey = 'home';

  function parse() {
    const raw = location.hash.replace(/^#\/?/, '');
    const [pathPart, queryPart] = raw.split('?');
    const segments = pathPart.split('/').filter(Boolean);
    return { segments, params: new URLSearchParams(queryPart || '') };
  }

  const Router = {
    render() {
      const { segments, params } = parse();
      let view, key = 'home', title = 'Nét Chữ';

      const as = params.get('as');
      if (as && Store.user(as) && Store.currentUser().id !== as) Store.setUser(as);

      if (segments[0] === 'tim-kiem') { view = Views.search(params); key = 'home'; }
      else if (segments[0] === 'truyen' && segments[1]) { view = Views.story(segments[1]); key = 'home'; }
      else if (segments[0] === 'doc' && segments[1]) { view = Views.reader(segments[1], segments[2] || 1); key = 'reader'; }
      else if (segments[0] === 'tu-sach') { view = Views.library(); key = 'library'; }
      else if (segments[0] === 'studio' && segments[1] === 'truyen') { view = Views.studioStory(segments[2]); key = 'studio'; }
      else if (segments[0] === 'studio' && segments[1] === 'chuong') { view = Views.editor(segments[2]); key = 'studio'; }
      else if (segments[0] === 'studio') { view = Views.studio(); key = 'studio'; }
      else if (segments[0] === 'quan-tri') { view = Views.admin(); key = 'admin'; }
      else if (segments[0] === 'so-cai') { view = Views.ledger(); key = 'ledger'; }
      else { view = Views.home(); key = 'home'; }

      if (cleanup) { try { cleanup(); } catch (e) { console.warn(e); } cleanup = null; }
      app.innerHTML = view.html;
      if (view.mount) cleanup = view.mount(app);
      if (key !== 'reader') window.scrollTo(0, 0);
      currentKey = key;
      document.title = view.title ? view.title + ' · Nét Chữ' : 'Nét Chữ — đọc truyện của tác giả Việt';
    }
  };

  /* ---------------- báo cáo vi phạm ---------------- */
  function reportModal(storyId) {
    const story = Store.story(storyId);
    const m = UI.modal({
      title: 'Báo cáo nội dung',
      body: '<p class="small muted" style="margin-top:0">Truyện: <strong>' + UI.esc(story ? story.title : '') + '</strong>. Báo cáo bản quyền sẽ tạm giữ tiền của truyện cho tới khi quản trị xử lý.</p>' +
        '<div class="field"><label>Lý do</label><select id="report-reason">' +
          '<option value="copyright">Vi phạm bản quyền</option>' +
          '<option value="sexual">Nội dung không phù hợp</option>' +
          '<option value="violence">Bạo lực</option>' +
          '<option value="spam">Spam / quảng cáo</option>' +
          '<option value="other">Khác</option>' +
        '</select></div>' +
        '<div class="field"><label>Chi tiết</label><textarea id="report-detail" rows="4" maxlength="600" placeholder="Mô tả cụ thể để quản trị kiểm tra nhanh hơn…"></textarea></div>',
      footer: '<button class="btn" data-close>Huỷ</button><button class="btn btn--primary" data-send>Gửi báo cáo</button>'
    });
    m.root.querySelector('[data-send]').addEventListener('click', () => {
      const reason = m.root.querySelector('#report-reason').value;
      const detail = m.root.querySelector('#report-detail').value.trim() || 'Không có mô tả thêm.';
      Store.fileReport(storyId, reason, detail);
      m.close();
      UI.toast('Đã gửi báo cáo tới hàng đợi kiểm duyệt', 'ok');
      Router.render();
    });
  }

  function newStoryModal() {
    const m = UI.modal({
      title: 'Tạo truyện mới',
      body: '<form id="new-story-form">' +
        '<div class="field"><label>Tên truyện</label><input name="title" required maxlength="120" placeholder="Ví dụ: Người Giữ Đèn Biển"></div>' +
        '<div class="field-row"><div class="field"><label>Thể loại</label><input name="genre" placeholder="Trinh thám"></div>' +
        '<div class="field"><label>Tags (cách nhau bởi dấu phẩy)</label><input name="tags" placeholder="Đô thị, Bí ẩn"></div></div>' +
        '<div class="field"><label>Tóm tắt</label><textarea name="synopsis" rows="3" maxlength="500"></textarea></div>' +
        '<div class="field-row"><div class="field"><label>Số chương miễn phí</label><input type="number" name="freeCount" value="3" min="0" max="50"></div>' +
        '<div class="field"><label>Giá mỗi chương (đ)</label><input type="number" name="price" value="2000" step="500" min="0"></div></div>' +
        '</form>',
      footer: '<button class="btn" data-close>Huỷ</button><button class="btn btn--primary" data-create>Tạo truyện</button>'
    });
    m.root.querySelector('[data-create]').addEventListener('click', () => {
      const f = m.root.querySelector('#new-story-form');
      const data = Object.fromEntries(new FormData(f).entries());
      if (!data.title || !data.title.trim()) { UI.toast('Cần nhập tên truyện', 'err'); return; }
      const story = Store.createStory(data);
      m.close();
      UI.toast('Đã tạo truyện ở dạng nháp', 'ok');
      location.hash = '#/studio/truyen/' + story.id;
      Router.render();
    });
  }

  /* ---------------- actions ---------------- */
  const Actions = {
    topup: () => UI.topupModal(),
    tip: (el) => UI.tipModal(el.dataset.id, el.dataset.story),
    membership: (el) => UI.memberModal(el.dataset.id),
    account: () => UI.accountModal(),
    notifications: () => UI.notificationsModal(),
    report: (el) => reportModal(el.dataset.id),
    'reader-settings': () => {
      const r = document.getElementById('reader');
      if (r) r.dispatchEvent(new CustomEvent('toggle-settings'));
    },
    unlock: (el) => {
      const ch = Store.chapter(el.dataset.id);
      const me = Store.currentUser();
      if (!ch) return;
      if (Store.wallet(me.id) < ch.price) {
        UI.toast('Số dư không đủ — ví còn ' + UI.money(Store.wallet(me.id)) + '. Nạp thêm nhé.', 'err');
        UI.topupModal();
        return;
      }
      UI.confirmUnlock(ch);
    },
    follow: (el) => {
      const now = Store.toggleFollow(el.dataset.id);
      UI.toast(now ? 'Đã theo dõi tác giả' : 'Đã bỏ theo dõi', 'ok');
      Router.render();
    },
    unfollow: (el) => {
      Store.toggleFollow(el.dataset.id);
      Router.render();
    },
    release: () => {
      const me = Store.currentUser();
      const authorId = me.role === 'author' ? me.id : 'a-havu';
      const res = Store.releaseHoldings(authorId);
      if (!res.ok) { UI.toast(res.message, 'err'); return; }
      UI.toast('Đã giải phóng ' + UI.money(res.amount) + ' sang số dư khả dụng', 'ok');
      Router.render();
    },
    'payout-paid': (el) => {
      Store.markPayoutPaid(el.dataset.id);
      UI.toast('Đã xác nhận chuyển khoản, ghi 2 bút toán', 'ok');
      Router.render();
    },
    'report-upheld': (el) => {
      Store.setReport(el.dataset.id, 'upheld');
      UI.toast('Đã ẩn truyện và đóng băng tiền của tác giả', 'ok');
      Router.render();
    },
    'report-dismissed': (el) => {
      Store.setReport(el.dataset.id, 'dismissed');
      UI.toast('Đã bỏ qua báo cáo, khôi phục trạng thái', 'ok');
      Router.render();
    },
    'new-story': () => newStoryModal(),
    'new-chapter': (el) => {
      const ch = Store.createChapter(el.dataset.id, 'Chương mới');
      location.hash = '#/studio/chuong/' + ch.id;
      Router.render();
    },
    'publish-story': (el) => {
      Store.publishStory(el.dataset.id);
      UI.toast('Truyện đã hiển thị công khai', 'ok');
      Router.render();
    },
    'like-comment': (el) => { Store.likeComment(el.dataset.id); Router.render(); },
    'reply-comment': (el) => {
      const form = document.querySelector('form[data-form="comment"]');
      if (!form) return;
      const input = form.querySelector('input[name="body"]');
      input.value = '';
      input.placeholder = 'Trả lời bình luận…';
      input.focus();
      form.dataset.parent = el.dataset.id;
    },
    'reset-demo': () => {
      const m = UI.modal({
        title: 'Đặt lại dữ liệu demo',
        body: '<p style="margin-top:0">Mọi giao dịch, mở khoá và bình luận bạn tạo trong trình duyệt này sẽ bị xoá và nạp lại dữ liệu mẫu.</p>',
        footer: '<button class="btn" data-close>Huỷ</button><button class="btn btn--primary" data-ok>Đặt lại</button>'
      });
      m.root.querySelector('[data-ok]').addEventListener('click', () => {
        Store.reset();
        m.close();
        location.hash = '#/';
        Router.render();
        UI.toast('Đã nạp lại dữ liệu mẫu', 'ok');
      });
    }
  };

  document.addEventListener('click', (e) => {
    const el = e.target.closest('[data-action]');
    if (!el) return;
    const fn = Actions[el.dataset.action];
    if (!fn) return;
    e.preventDefault();
    fn(el, e);
  });

  document.addEventListener('submit', (e) => {
    const form = e.target;
    if (!form.dataset.form) return;
    e.preventDefault();
    const data = Object.fromEntries(new FormData(form).entries());

    if (form.dataset.form === 'search') {
      location.hash = '#/tim-kiem?q=' + encodeURIComponent(data.q || '');
      Router.render();
    }
    if (form.dataset.form === 'comment') {
      const body = (data.body || '').trim();
      if (!body) return;
      Store.addComment(form.dataset.key, body, form.dataset.parent || null);
      form.reset();
      form.dataset.parent = '';
      Router.render();
    }
    if (form.dataset.form === 'payout') {
      const res = Store.requestPayout(Number(data.amount));
      if (!res.ok) { UI.toast(res.message, 'err'); return; }
      UI.toast('Đã tạo lệnh rút — chờ quản trị duyệt', 'ok');
      Router.render();
    }
    if (form.dataset.form === 'chapter') {
      const body = (data.body || '').split(/\n{2,}/).map((p) => p.trim()).filter(Boolean);
      Store.saveChapter(form.dataset.id, {
        title: data.title, price: Number(data.price), status: data.status,
        body: body, publishedAt: data.status === 'published' ? new Date().toISOString() : null
      });
      UI.toast(data.status === 'published' ? 'Đã đăng chương' : 'Đã lưu chương', 'ok');
      const ch = Store.chapter(form.dataset.id);
      location.hash = '#/studio/truyen/' + ch.storyId;
      Router.render();
    }
    if (form.dataset.form === 'config') {
      Store.updateConfig({
        authorShare: Math.min(1, Math.max(0.5, Number(data.share) / 100)),
        holdingDays: Number(data.holding),
        minPayout: Number(data.minPayout),
        gatewayFee: Number(data.fee) / 100
      });
      UI.toast('Đã lưu cấu hình (chỉ áp dụng cho giao dịch mới)', 'ok');
      Router.render();
    }
  });

  document.addEventListener('input', (e) => {
    if (e.target.id === 'chapter-body') {
      const words = e.target.value.split(/\s+/).filter(Boolean).length;
      const c = document.getElementById('wordcount');
      if (c) c.textContent = words + ' chữ';
    }
  });

  /* chặn sao chép nội dung đọc */
  document.addEventListener('copy', (e) => {
    const prose = e.target.closest && e.target.closest('.prose');
    if (prose) { e.preventDefault(); UI.toast('Nội dung được bảo vệ — vui lòng không sao chép.'); }
  });
  document.addEventListener('contextmenu', (e) => {
    if (e.target.closest && e.target.closest('.prose')) e.preventDefault();
  });

  window.addEventListener('hashchange', () => Router.render());

  Store.init();
  if (!location.hash) location.hash = '#/';
  Router.render();
  window.Router = Router;
})();
