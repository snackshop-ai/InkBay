(function () {
  const V = (window.Views = window.Views || {});

  V.comments = function (key, title) {
    const me = Store.currentUser();
    const items = Store.commentsFor(key);
    const roots = items.filter((c) => !c.parentId);
    const row = (c, isReply) => {
      const u = Store.user(c.userId) || { name: 'Ẩn danh', hue: '#888' };
      const liked = (c.likedBy || []).includes(me.id);
      return '<div class="comment ' + (isReply ? 'comment--reply' : '') + '">' + UI.avatar(u, 32) +
        '<div class="comment__body"><div class="comment__head"><span class="comment__name">' + UI.esc(u.name) + '</span><span>' + UI.esc(c.at || '') + '</span></div>' +
        '<div class="comment__text">' + UI.esc(c.body) + '</div>' +
        '<div class="comment__actions"><button data-action="like-comment" data-id="' + c.id + '">' + (liked ? '♥' : '♡') + ' ' + c.likes + '</button>' +
        '<button data-action="reply-comment" data-id="' + c.id + '">Trả lời</button></div></div></div>';
    };
    return '<div class="reader-comments"><h3>' + UI.esc(title || 'Bình luận') + ' <span class="muted" style="font-size:13px;font-family:var(--font-ui)">' + items.length + '</span></h3>' +
      '<form class="comment-form" data-form="comment" data-key="' + key + '">' +
        UI.avatar(me, 32) +
        '<input name="body" placeholder="Chia sẻ cảm nhận của bạn…" maxlength="2000" autocomplete="off">' +
        '<button class="btn btn--sm btn--primary" type="submit">Gửi</button>' +
      '</form>' +
      (roots.length ? roots.map((c) => row(c, false) + items.filter((r) => r.parentId === c.id).map((r) => row(r, true)).join('')).join('')
        : '<div class="empty" style="padding:24px 0">Chưa có bình luận. Hãy là người đầu tiên.</div>') +
      '</div>';
  };

  V.story = function (slug) {
    const story = Store.story(slug);
    if (!story) return { html: UI.shell('home', '<div class="wrap empty">Không tìm thấy truyện.</div>') };
    const author = Store.author(story.authorId) || { penName: '—' };
    const authorUser = Store.user(story.authorId);
    const chapters = Store.chapters(story.id);
    const me = Store.currentUser();
    const isOwner = me.id === story.authorId;
    const progress = Store.progress(story.id);
    const progressChapter = progress ? Store.chapter(progress.chapterId) : null;
    const first = chapters[0];
    const following = Store.isFollowing(story.authorId);
    const member = Store.hasMembership(story.authorId);
    const visible = chapters.filter((c) => c.status === 'published' || isOwner);
    const freeCount = chapters.filter((c) => c.price === 0).length;

    const chaptersHtml = visible.map((c) => {
      const can = Store.canRead(c);
      const badge = c.status !== 'published'
        ? '<span class="badge badge--draft">Hẹn giờ</span>'
        : c.price === 0 ? '<span class="badge badge--free">Miễn phí</span>'
          : can.ok ? '<span class="badge badge--free">Đã mở</span>'
            : '<span class="badge badge--lock">' + UI.icon('lock') + ' ' + UI.money(c.price) + '</span>';
      return '<a class="chapter-row" href="#/doc/' + story.slug + '/' + c.index + '">' +
        '<span class="chapter-row__no">Ch. ' + c.index + '</span>' +
        '<span class="chapter-row__title">' + UI.esc(c.title) + '</span>' + badge +
        '<span class="chapter-row__date small muted">' + (c.status === 'published' ? UI.date(c.publishedAt) : 'chưa đăng') + '</span></a>';
    }).join('');

    const storyComments = V.comments('s:' + story.id, 'Bình luận về truyện');

    const html = UI.shell('home',
      '<div class="wrap story-hero">' +
        UI.cover(story, 'cover--card') +
        '<div>' +
          '<div class="row-gap"><span class="eyebrow">' + UI.esc(story.genre) + '</span>' +
            '<span class="badge ' + (story.status === 'completed' ? 'badge--live' : 'badge--free') + '">' + (story.status === 'completed' ? 'Hoàn thành' : 'Đang ra') + '</span>' +
            (member ? '<span class="badge badge--live">Hội viên</span>' : '') +
            (story.visibility === 'hidden' ? '<span class="badge badge--draft">Đang bị ẩn</span>' : '') + '</div>' +
          '<h1>' + UI.esc(story.title) + '</h1>' +
          '<div class="row-gap" style="margin-bottom:4px">' + UI.avatar(authorUser, 28) +
            '<a href="#/tim-kiem?q=' + encodeURIComponent(author.penName) + '" style="font-weight:600;font-size:14px">' + UI.esc(author.penName) + '</a>' +
            '<span class="small muted">' + UI.compact(author.followers) + ' người theo dõi</span>' +
            '<button class="btn btn--sm ' + (following ? '' : 'btn--primary') + '" data-action="follow" data-id="' + story.authorId + '">' + (following ? 'Đang theo dõi' : 'Theo dõi') + '</button>' +
          '</div>' +
          '<div class="story-stats">' +
            '<div><strong>' + visible.length + '</strong>chương</div>' +
            '<div><strong>' + UI.compact(story.reads) + '</strong>lượt đọc</div>' +
            '<div><strong>' + story.rating.toFixed(1) + ' ★</strong>' + story.ratingCount + ' đánh giá</div>' +
            '<div><strong>' + freeCount + '</strong>chương miễn phí</div>' +
          '</div>' +
          '<div class="story-actions">' +
            '<a class="btn btn--primary" href="#/doc/' + story.slug + '/' + (progressChapter ? progressChapter.index : (first ? first.index : 1)) + '">' +
              (progress && progressChapter ? 'Đọc tiếp chương ' + progressChapter.index : 'Đọc từ chương 1') + '</a>' +
            '<button class="btn" data-action="tip" data-id="' + story.authorId + '" data-story="' + story.id + '">Ủng hộ tác giả</button>' +
            '<button class="btn" data-action="membership" data-id="' + story.authorId + '">Hội viên</button>' +
            '<button class="btn btn--ghost" data-action="report" data-id="' + story.id + '">Báo cáo vi phạm</button>' +
          '</div>' +
          '<p class="synopsis" style="margin-top:22px">' + UI.esc(story.synopsis) + '</p>' +
          '<div class="row-gap" style="margin-top:14px">' + story.tags.map((t) => '<span class="tag">' + UI.esc(t) + '</span>').join('') + '</div>' +
        '</div>' +
      '</div>' +

      '<div class="wrap" style="display:grid;grid-template-columns:1.6fr .9fr;gap:26px;padding-bottom:46px;align-items:start">' +
        '<div class="panel"><div class="panel__head"><h3>Mục lục</h3>' +
          '<span class="small muted">' + freeCount + ' chương miễn phí · từ chương ' + (freeCount + 1) + ' mở khoá ' + UI.money(story.price) + '</span></div>' +
          '<div class="panel__body">' + (chaptersHtml || '<div class="empty">Tác giả chưa đăng chương nào.</div>') + '</div></div>' +
        '<div class="stack">' +
          '<div class="panel"><div class="panel__head"><h3>Về tác giả</h3></div><div class="panel__body">' +
            '<div class="row-gap" style="margin-bottom:10px">' + UI.avatar(authorUser, 42) +
            '<div><strong>' + UI.esc(author.penName) + '</strong>' +
            '<div class="small muted">' + (author.kyc === 'approved' ? 'Đã xác minh danh tính' : 'Chưa xác minh KYC') + '</div></div></div>' +
            '<p class="small" style="margin:0;color:var(--ink-2)">' + UI.esc(author.bio) + '</p></div></div>' +
          '<div class="panel" style="padding:20px">' +
            '<div class="eyebrow">Hội viên tác giả</div>' +
            '<div class="display" style="font-size:24px;margin:6px 0 4px">49.000đ <span style="font-size:13px;font-family:var(--font-ui);font-weight:400;color:var(--muted)">/ 30 ngày</span></div>' +
            '<p class="small muted" style="margin:0 0 12px">Đọc sớm và mở toàn bộ chương trả phí của ' + UI.esc(author.penName) + '.</p>' +
            '<button class="btn btn--primary btn--wide" data-action="membership" data-id="' + story.authorId + '">' + (member ? 'Gia hạn hội viên' : 'Đăng ký hội viên') + '</button>' +
          '</div>' +
          '<div class="pill-note"><p style="margin:0">Phát hiện nội dung sao chép? Báo cáo giúp tác giả được bảo vệ và tiền của truyện bị tạm giữ cho tới khi xử lý.</p></div>' +
        '</div>' +
      '</div>' +
      '<div class="wrap wrap--narrow" style="padding-bottom:40px">' + storyComments + '</div>');

    return { html };
  };
})();
