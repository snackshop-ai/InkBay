(function () {
  const V = (window.Views = window.Views || {});

  function heroStory() {
    return Store.stories().find((s) => s.featured) || Store.stories()[0];
  }

  V.home = function () {
    const stories = Store.stories();
    const featured = heroStory();
    if (!featured) {
      return { html: UI.shell('home', '<div class="wrap empty">Chưa có tác phẩm nào. Hãy quay lại sau.</div>') };
    }
    const author = Store.author(featured.authorId) || { penName: '—' };
    const trending = stories.filter((s) => s.featured).slice(0, 4);
    const updated = stories.slice().sort((a, b) => Date.parse(b.updated) - Date.parse(a.updated)).slice(0, 6);
    const authors = Store.db.authors.filter((a) => a.featured);
    const genres = [...new Set(stories.map((s) => s.genre))];
    const totalReads = stories.reduce((s, x) => s + x.reads, 0);

    const genresHtml = genres.map((g) =>
      '<a class="chip" href="#/tim-kiem?q=' + encodeURIComponent(g) + '">' + UI.esc(g) + '</a>').join('');

    const html = UI.shell('home',
      '<div class="wrap hero"><div class="hero__grid">' +
        '<div>' +
          '<div class="eyebrow">Nền tảng đọc truyện của tác giả Việt</div>' +
          '<h1 class="display">Chuyện hay,<br>đến thẳng từ người viết.</h1>' +
          '<p class="hero__lede">Đọc miễn phí những chương đầu, mở khoá phần còn lại bằng một cú nhấn. ' +
            'Tác giả nhận ' + Math.round(Store.db.config.authorShare * 100) + '% mỗi giao dịch, thấy từng đồng trong sổ cái minh bạch.</p>' +
          '<div class="hero__meta">' +
            '<div><strong>' + UI.compact(totalReads) + '</strong>lượt đọc</div>' +
            '<div><strong>' + Store.db.authors.length + '</strong>tác giả đang viết</div>' +
            '<div><strong>' + Math.round(Store.db.config.authorShare * 100) + '%</strong>doanh thu về tác giả</div>' +
          '</div>' +
          '<div class="hero__actions">' +
            '<a class="btn btn--primary" href="#/truyen/' + featured.slug + '">Đọc “' + UI.esc(featured.title) + '”</a>' +
            '<a class="btn" href="#/tim-kiem?q=">Khám phá thư viện</a>' +
          '</div>' +
        '</div>' +
        '<div class="hero__art">' +
          '<a href="#/truyen/' + featured.slug + '">' + UI.cover(featured, 'cover--hero') + '</a>' +
          '<div style="position:absolute;left:-8px;bottom:22px;background:var(--surface);border:1px solid var(--line);border-radius:12px;padding:10px 14px;box-shadow:var(--shadow)">' +
            '<div class="eyebrow">Đang thịnh hành</div>' +
            '<div style="font-size:13px;font-weight:600;margin-top:2px">' + UI.esc(author.penName) + ' · ' + UI.compact(featured.reads) + ' lượt đọc</div>' +
          '</div>' +
        '</div>' +
      '</div></div>' +

      '<div class="wrap" style="padding-bottom:8px"><div class="row-gap">' +
        '<span class="eyebrow" style="margin-right:6px">Thể loại</span>' + genresHtml +
      '</div></div>' +

      '<section class="wrap section">' +
        '<div class="section-head"><div><h2 class="section-title">Đang thịnh hành</h2>' +
          '<p>Những truyện được đọc nhiều nhất tuần này, cập nhật mỗi giờ.</p></div>' +
          '<a class="btn btn--ghost btn--sm" href="#/tim-kiem?q=">Xem tất cả' + UI.icon('arrow') + '</a></div>' +
        '<div class="grid-stories">' + trending.map(UI.storyCard).join('') + '</div>' +
      '</section>' +

      '<section class="wrap section">' +
        '<div class="section-head"><div><h2 class="section-title">Vừa cập nhật</h2>' +
          '<p>Chương mới nhất từ các tác giả bạn có thể theo dõi.</p></div></div>' +
        '<div class="list-updates">' + updated.map((s) => {
          const last = Store.chapters(s.id).filter((c) => c.status === 'published').slice(-1)[0];
          return '<a class="update-row" href="#/truyen/' + s.slug + '">' + UI.cover(s, '') +
            '<div class="update-row__body"><div class="update-row__title">' + UI.esc(s.title) + '</div>' +
            '<div class="update-row__meta">' + UI.esc(Store.author(s.authorId).penName) + ' · Ch.' + (last ? last.index + ' “' + last.title + '”' : 'đang cập nhật') + '</div></div>' +
            '<span class="small muted mono">' + UI.date(s.updated) + '</span></a>';
        }).join('') + '</div>' +
      '</section>' +

      '<section class="wrap section">' +
        '<div class="section-head"><div><h2 class="section-title">Tác giả nổi bật</h2>' +
          '<p>Người viết đang được đọc nhiều, và giữ phần lớn doanh thu từ truyện của mình.</p></div></div>' +
        '<div class="grid-stories" style="grid-template-columns:repeat(3,minmax(0,1fr))">' + authors.map((a) => {
          const u = Store.user(a.userId);
          return '<div class="author-card">' + UI.avatar(u, 44) +
            '<div class="author-card__body"><div class="author-card__name">' + UI.esc(a.penName) + '</div>' +
            '<div class="small muted">' + UI.compact(a.followers) + ' người theo dõi · ' + Store.storiesByAuthor(a.userId).length + ' truyện</div>' +
            '<div class="small" style="margin-top:6px;color:var(--ink-2)">' + UI.esc(a.bio) + '</div></div></div>';
        }).join('') + '</div>' +
      '</section>' +

      '<section class="wrap" style="padding:14px 0 40px"><div class="panel" style="padding:32px;display:grid;grid-template-columns:1.3fr .7fr;gap:24px;align-items:center;background:linear-gradient(135deg,#241d16,#171310);border-color:#2b2118;color:#f4ecdf">' +
        '<div><div class="eyebrow" style="color:#b7a691">Dành cho người viết</div>' +
          '<h2 class="display" style="font-size:32px;margin:10px 0 8px;color:#fbf6ec">Bạn viết. Bạn giữ ' + Math.round(Store.db.config.authorShare * 100) + '%.</h2>' +
          '<p style="margin:0;color:#c9b9a6;max-width:52ch">Đăng truyện, hẹn giờ ra chương, đặt giá từng chương hoặc mở hội viên. Số dư đang giữ, khả dụng và từng lệnh rút đều hiện rõ trong Studio.</p></div>' +
        '<div style="display:flex;justify-content:flex-end"><a class="btn" href="#/studio" style="background:#f6efe3;border-color:#f6efe3;color:#1a1613">Mở Studio tác giả' + UI.icon('arrow') + '</a></div>' +
      '</div></section>');

    return { html };
  };

  V.search = function (params) {
    const q = params.get('q') || '';
    const results = q ? Store.search(q) : Store.stories();
    const html = UI.shell('home',
      '<div class="wrap" style="padding:38px 0 10px">' +
        '<div class="eyebrow">Thư viện</div>' +
        '<h1 class="display" style="font-size:38px;margin:8px 0 6px">' + (q ? 'Kết quả cho “' + UI.esc(q) + '”' : 'Tất cả truyện') + '</h1>' +
        '<p class="muted small">' + results.length + ' truyện · tìm theo tên, tác giả, thể loại hoặc tag</p>' +
      '</div>' +
      '<section class="wrap section" style="padding-top:22px">' +
        (results.length ? '<div class="grid-stories">' + results.map(UI.storyCard).join('') + '</div>'
          : '<div class="empty">Không tìm thấy truyện nào khớp “' + UI.esc(q) + '”. Thử “trinh thám”, “lãng mạn” hoặc tên tác giả.</div>') +
      '</section>');
    return { html };
  };

  V.library = function () {
    const me = Store.currentUser();
    const marks = Store.bookmarks();
    const following = Store.db.follows.filter((f) => f.userId === me.id).map((f) => Store.author(f.authorId)).filter(Boolean);
    const memberships = Store.db.memberships.filter((m) => m.userId === me.id && Date.parse(m.expiresAt) > Date.now());

    const rows = marks.map(({ story, p }) => {
      const ch = Store.chapter(p.chapterId);
      return '<a class="update-row" href="#/doc/' + story.slug + '/' + (ch ? ch.index : 1) + '">' + UI.cover(story, '') +
        '<div class="update-row__body"><div class="update-row__title">' + UI.esc(story.title) + '</div>' +
        '<div class="update-row__meta">Đang đọc chương ' + (ch ? ch.index : 1) + ' · ' + Math.round((p.ratio || 0) * 100) + '%</div></div>' +
        '<span class="btn btn--sm">Đọc tiếp</span></a>';
    }).join('');

    const html = UI.shell('library',
      '<div class="wrap" style="padding:38px 0 10px"><div class="spread" style="align-items:flex-end">' +
        '<div><div class="eyebrow">Tủ sách của ' + UI.esc(me.name) + '</div>' +
        '<h1 class="display" style="font-size:38px;margin:8px 0 6px">Đọc tiếp từ chỗ đã dừng</h1>' +
        '<p class="muted small">Tiến độ được lưu theo tài khoản, mở trên thiết bị khác vẫn đúng chỗ.</p></div>' +
        '<div class="row-gap"><span class="chip mono">Ví: ' + UI.money(Store.wallet(me.id)) + '</span></div>' +
      '</div></div>' +
      '<section class="wrap" style="padding:24px 0 10px">' +
        '<div class="panel"><div class="panel__head"><h3>Đang đọc</h3><span class="small muted">' + marks.length + ' truyện</span></div>' +
        '<div class="panel__body">' + (rows || '<div class="empty">Chưa có truyện nào. Mở một chương để tiến độ xuất hiện ở đây.</div>') + '</div></div>' +
      '</section>' +
      '<section class="wrap section" style="padding-top:18px"><div class="grid-stories" style="grid-template-columns:1fr 1fr;gap:20px">' +
        '<div class="panel"><div class="panel__head"><h3>Tác giả đang theo dõi</h3></div><div class="panel__body">' +
          (following.length ? following.map((a) => {
            const u = Store.user(a.userId);
            return '<div class="row-gap" style="padding:10px 0;border-bottom:1px solid var(--line)">' + UI.avatar(u, 34) +
              '<div style="flex:1"><strong style="font-size:14px">' + UI.esc(a.penName) + '</strong>' +
              '<div class="small muted">' + UI.compact(a.followers) + ' người theo dõi</div></div>' +
              '<button class="btn btn--sm" data-action="unfollow" data-id="' + a.userId + '">Bỏ theo dõi</button></div>';
          }).join('') : '<div class="empty">Bạn chưa theo dõi tác giả nào.</div>') +
        '</div></div>' +
        '<div class="panel"><div class="panel__head"><h3>Hội viên tác giả</h3></div><div class="panel__body">' +
          (memberships.length ? memberships.map((m) => {
            const a = Store.author(m.authorId);
            return '<div class="row-gap" style="padding:10px 0;border-bottom:1px solid var(--line)">' + UI.avatar(Store.user(a.userId), 34) +
              '<div style="flex:1"><strong style="font-size:14px">' + UI.esc(a.penName) + '</strong>' +
              '<div class="small muted">Còn hiệu lực đến ' + UI.date(m.expiresAt) + '</div></div><span class="badge badge--live">Đang hoạt động</span></div>';
          }).join('') : '<div class="empty">Chưa có gói hội viên. Mở trang một tác giả để đăng ký đọc sớm.</div>') +
        '</div></div>' +
      '</div></section>');

    return { html };
  };
})();
