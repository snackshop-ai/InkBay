(function () {
  const V = (window.Views = window.Views || {});

  const THEMES = [
    { id: 'light', label: 'Sáng', bg: '#f7f2e8', cls: '' },
    { id: 'sepia', label: 'Vàng', bg: '#efe2c9', cls: 'reader--sepia' },
    { id: 'dark', label: 'Tối', bg: '#14110f', cls: 'reader--dark' },
    { id: 'night', label: 'Đêm', bg: '#0b0a09', cls: 'reader--night' }
  ];

  function hash(s) {
    let h = 2166136261;
    for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); }
    return h >>> 0;
  }

  function watermark(token, seed) {
    let n = 0;
    const out = [];
    let r = hash(seed);
    for (let i = 0; i < 14; i++) {
      r = (r * 1664525 + 1013904223) >>> 0;
      const top = (r % 97) + 1;
      const left = ((r >> 7) % 78) + 2;
      out.push('<span style="top:' + top + '%;left:' + left + '%">' + UI.esc(token) + '</span>');
      n++;
    }
    return '<div class="watermark" aria-hidden="true">' + out.join('') + '</div>';
  }

  V.reader = function (slug, chapterIndex) {
    const story = Store.story(slug);
    if (!story) return { html: UI.shell('home', '<div class="wrap empty">Không tìm thấy truyện.</div>') };
    const chapters = Store.chapters(story.id).filter((c) => c.status === 'published' || c.status === 'scheduled');
    const chapter = chapters.find((c) => c.index === Number(chapterIndex)) || chapters[0];
    if (!chapter) return { html: UI.shell('home', '<div class="wrap empty">Truyện chưa có chương.</div>') };

    const settings = Store.settings();
    const can = Store.canRead(chapter);
    const me = Store.currentUser();
    const storyAuthor = Store.author(story.authorId);
    const idx = chapters.indexOf(chapter);
    const prev = chapters[idx - 1];
    const next = chapters[idx + 1];
    const theme = THEMES.find((t) => t.id === settings.theme) || THEMES[0];
    const token = (me.handle || me.name).replace(/\s+/g, '') + ' · ' + Store.db.session.sessionId.slice(-6);

    const prose = (chapter.body || []).map((p, i) =>
      '<p class="' + (i === 0 ? 'opening' : '') + '">' + UI.esc(p) + '</p>').join('');

    const lockedBody = '<div class="prose" style="filter:blur(4px);opacity:.55;pointer-events:none">' +
      '<p>' + UI.esc((chapter.body && chapter.body[0] ? chapter.body[0] : '') + ' ' + ((chapter.body && chapter.body[1]) || '') + ' ' + (chapter.body && chapter.body[2] ? chapter.body[2].slice(0, 160) : '')) + '</p></div>';

    const contentHtml = can.ok
      ? '<div class="prose" id="prose">' + prose + '</div>' + watermark(token, chapter.id) +
        '<div class="tipbar"><p>Bạn đang đọc bản hợp lệ của chương này. Nếu thấy hay, ủng hộ ' + UI.esc(storyAuthor.penName) + ' một ly cà phê?</p>' +
        '<button class="btn btn--sm" data-action="tip" data-id="' + story.authorId + '" data-story="' + story.id + '">Ủng hộ</button></div>'
      : '<div class="lockwall">' +
          '<div class="lockwall__blur">' + lockedBody + '</div><div class="lockwall__fade"></div>' +
          '<div class="lockwall__body">' +
            '<span class="badge badge--lock">' + UI.icon('lock') + ' Chương trả phí</span>' +
            '<h3>' + (can.reason === 'scheduled' ? 'Chương này chưa mở' : 'Mở khoá để đọc tiếp') + '</h3>' +
            '<p>' + (can.reason === 'scheduled'
              ? 'Tác giả đã hẹn giờ đăng chương này. Bạn sẽ nhận thông báo khi chương mở.'
              : 'Chương ' + chapter.index + ' thuộc phần trả phí. Một lần mở khoá, đọc lại mãi mãi trên mọi thiết bị.') + '</p>' +
            (can.reason === 'scheduled' ? '' :
              '<div class="lockwall__price">' + UI.money(chapter.price) + '</div>' +
              '<div class="lockwall__foot" style="margin-top:0;margin-bottom:16px">Ví của bạn: ' + UI.money(Store.wallet(me.id)) + '</div>' +
              '<div class="lockwall__actions">' +
                '<button class="btn btn--primary" data-action="unlock" data-id="' + chapter.id + '">Mở khoá chương</button>' +
                '<button class="btn" data-action="topup">Nạp thêm tiền</button>' +
                '<button class="btn btn--ghost" data-action="membership" data-id="' + story.authorId + '">Hội viên ' + UI.money(49000) + '/tháng</button>' +
              '</div>') +
            '<div class="lockwall__foot">Tác giả nhận ' + Math.round(Store.db.config.authorShare * 100) + '% · nền tảng ' + Math.round((1 - Store.db.config.authorShare) * 100) + '% · tiền được giữ ' + Store.db.config.holdingDays + ' ngày để xử lý khiếu nại</div>' +
          '</div></div>';

    const themesHtml = THEMES.map((t) =>
      '<button data-theme="' + t.id + '" class="' + (settings.theme === t.id ? 'is-on' : '') + '" style="background:' + t.bg + '" title="' + t.label + '"></button>').join('');

    const html =
      '<div class="reader ' + theme.cls + '" id="reader">' +
        '<div class="reader__top"><div class="wrap reader__top-inner">' +
          '<a class="reader__back" href="#/truyen/' + story.slug + '">' + UI.icon('back') + ' Mục lục</a>' +
          '<div class="reader__title">' + UI.esc(story.title) + ' <span>· Ch. ' + chapter.index + '</span></div>' +
          '<div class="reader__tools">' +
            '<button class="reader__tool" data-action="reader-settings" aria-label="Tuỳ chỉnh đọc">' + UI.icon('settings') + '</button>' +
            '<button class="reader__tool" data-action="report" data-id="' + story.id + '" aria-label="Báo cáo">' + UI.icon('book') + '</button>' +
          '</div>' +
        '</div><div class="reader__progress"><span></span></div></div>' +

        '<div class="reader__body"><div class="reader__col">' +
          '<div class="reader__chapter-head">' +
            '<div class="reader__chapter-kicker">' + UI.esc(story.genre) + ' · Chương ' + chapter.index + '</div>' +
            '<h1 class="reader__chapter-title">' + UI.esc(chapter.title) + '</h1>' +
            '<div class="reader__chapter-sub">' + UI.esc(storyAuthor.penName) + ' · ' + (chapter.publishedAt ? UI.date(chapter.publishedAt) : 'hẹn giờ') + ' · ' + (chapter.body ? chapter.body.join(' ').split(/\s+/).length : 0) + ' chữ</div>' +
          '</div>' +
          contentHtml +
          '<div class="reader__foot">' +
            (prev ? '<a class="reader__nav-btn" href="#/doc/' + story.slug + '/' + prev.index + '"><small>Chương trước</small><strong>' + UI.esc(prev.title) + '</strong></a>' : '<div style="flex:1"></div>') +
            (next ? '<a class="reader__nav-btn reader__nav-btn--next" href="#/doc/' + story.slug + '/' + next.index + '"><small>Chương tiếp</small><strong>' + UI.esc(next.title) + '</strong></a>' : '<div style="flex:1"></div>') +
          '</div>' +
          V.comments(chapter.id, 'Bình luận chương') +
        '</div></div>' +
      '</div>';

    return {
      html,
      title: chapter.title + ' — ' + story.title,
      mount(root) {
        const self = this;
        const readerEl = root.querySelector('.reader');
        const bar = root.querySelector('.reader__progress span');
        const apply = () => {
          const s = Store.settings();
          const th = THEMES.find((t) => t.id === s.theme) || THEMES[0];
          readerEl.className = 'reader ' + th.cls;
          readerEl.style.setProperty('--r-size', s.fontSize + 'px');
          readerEl.style.setProperty('--r-lh', s.lineHeight);
          readerEl.style.setProperty('--r-measure', s.measure + 'ch');
          const proseEl = root.querySelector('#prose');
          if (proseEl) proseEl.style.textAlign = s.justify ? 'justify' : 'left';
        };

        const holder = document.createElement('div');
        holder.innerHTML = self.settingsPanel();
        const panel = holder.firstElementChild;
        panel.style.display = 'none';
        readerEl.appendChild(panel);

        const rebuild = () => {
          const tmp = document.createElement('div');
          tmp.innerHTML = self.settingsPanel();
          panel.innerHTML = tmp.firstElementChild.innerHTML;
        };
        const toggleSettings = () => {
          panel.style.display = panel.style.display === 'none' ? 'block' : 'none';
        };
        readerEl.addEventListener('toggle-settings', toggleSettings);

        panel.addEventListener('click', (e) => {
          const b = e.target.closest('button');
          if (!b) return;
          const s = Store.settings();
          if (b.dataset.size) {
            s.fontSize = Math.min(26, Math.max(16, s.fontSize + Number(b.dataset.size) * 1));
          } else if (b.dataset.lh) {
            s.lineHeight = Number(b.dataset.lh);
          } else if (b.dataset.measure) {
            s.measure = Number(b.dataset.measure);
          } else if (b.dataset.theme) {
            s.theme = b.dataset.theme;
          } else if (b.hasAttribute('data-justify')) {
            s.justify = !s.justify;
          } else {
            return;
          }
          Store.saveSettings(s);
          apply();
          rebuild();
        });

        const saved = Store.progress(story.id);
        if (saved && saved.chapterId === chapter.id && saved.ratio > 0.02) {
          requestAnimationFrame(() => {
            window.scrollTo({ top: saved.ratio * (document.body.scrollHeight - window.innerHeight), behavior: 'auto' });
          });
        }

        let lastSave = 0;
        const onScroll = () => {
          const max = document.body.scrollHeight - window.innerHeight;
          const ratio = max > 0 ? Math.min(1, window.scrollY / max) : 0;
          if (bar) bar.style.width = (ratio * 100).toFixed(1) + '%';
          const t = Date.now();
          if (t - lastSave > 700) { lastSave = t; Store.saveProgress(story.id, chapter.id, ratio); }
        };
        window.addEventListener('scroll', onScroll, { passive: true });
        onScroll();

        const onKey = (e) => {
          if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') return;
          if (e.key === 'ArrowLeft' && prev) location.hash = '#/doc/' + story.slug + '/' + prev.index;
          if (e.key === 'ArrowRight' && next) location.hash = '#/doc/' + story.slug + '/' + next.index;
        };
        document.addEventListener('keydown', onKey);

        return () => {
          window.removeEventListener('scroll', onScroll);
          document.removeEventListener('keydown', onKey);
          readerEl.removeEventListener('toggle-settings', toggleSettings);
          const max = document.body.scrollHeight - window.innerHeight;
          Store.saveProgress(story.id, chapter.id, max > 0 ? Math.min(1, window.scrollY / max) : 0);
        };
      },
      settingsPanel() {
        return '<div class="rsettings" id="rsettings">' +
          '<h4>Tuỳ chỉnh đọc</h4>' +
          '<div class="rsettings__row"><span>Cỡ chữ</span><div class="rsettings__seg">' +
            '<button data-size="-1">A−</button><span style="padding:0 6px;font-size:12px;color:var(--r-muted)">' + settings.fontSize + '</span><button data-size="1">A+</button></div></div>' +
          '<div class="rsettings__row"><span>Giãn dòng</span><div class="rsettings__seg">' +
            [1.6, 1.85, 2.1].map((v) => '<button data-lh="' + v + '" class="' + (Math.abs(settings.lineHeight - v) < 0.01 ? 'is-on' : '') + '">' + (v === 1.6 ? 'Gọn' : v === 1.85 ? 'Vừa' : 'Rộng') + '</button>').join('') + '</div></div>' +
          '<div class="rsettings__row"><span>Độ rộng</span><div class="rsettings__seg">' +
            [52, 66, 78].map((v) => '<button data-measure="' + v + '" class="' + (settings.measure === v ? 'is-on' : '') + '">' + (v === 52 ? 'Hẹp' : v === 66 ? 'Vừa' : 'Rộng') + '</button>').join('') + '</div></div>' +
          '<div class="rsettings__row"><span>Nền</span><div class="rsettings__themes">' + themesHtml + '</div></div>' +
          '<div class="rsettings__row" style="margin-top:16px;padding-top:14px;border-top:1px solid var(--r-line)"><span class="small">Canh đều hai bên</span>' +
            '<button class="chip" data-justify style="height:26px;font-size:11.5px">' + (settings.justify ? 'Đang bật' : 'Đang tắt') + '</button></div>' +
          '<div class="small" style="color:var(--r-muted);margin-top:12px;line-height:1.5">Tiến độ và tuỳ chỉnh được lưu cho tài khoản này. Nội dung có watermark phiên đọc để truy vết khi bị phát tán.</div>' +
        '</div>';
      },
      applySettings: function () {}
    };
  };
})();
