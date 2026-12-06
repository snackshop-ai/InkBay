/* Local state for non-financial reading preferences. Authentication and money
   operations stay unavailable until their real services are connected. */
(function () {
  const KEY = 'inkbay.production.v8';
  const LEGACY_KEYS = [
    'inkbay.production.v7', 'inkbay.production.v6',
    'netchu.demo.v5', 'netchu.demo.v4',
    'inkbay.languageExam.v1', 'inkbay.languageExam.v2'
  ];
  const listeners = [];

  let db = null;

  const uid = (p) => p + '-' + Math.random().toString(36).slice(2, 9);
  const day = 86400000;
  const now = () => Date.now();
  const round = (n) => Math.round(n);

  function freshState() {
    return {
      version: 8,
      createdAt: now(),
      users: [],
      authors: [],
      stories: [],
      chapters: [],
      unlocks: [],
      memberships: [],
      tips: [],
      follows: [],
      comments: [],
      progress: {},
      settings: { theme: 'light', fontSize: 19, lineHeight: 1.85, measure: 66, justify: true },
      session: null,
      ledger: { accounts: [], transactions: [] },
      payouts: [],
      reports: [],
      notifications: [],
      config: {
        authorShare: 0.9, inviteShare: 0.01, platformShare: 0.09,
        gatewayFee: 0, holdingDays: 90, minPayout: 1000, tipAuthorShare: 0.9
      },
      idempotency: {},
      audit: []
    };
  }

  function save() {
    try { localStorage.setItem(KEY, JSON.stringify(db)); } catch (e) { /* bỏ qua khi trình duyệt chặn */ }
  }

  function emit() {
    listeners.forEach((fn) => { try { fn(db); } catch (e) { console.error(e); } });
  }

  function touch() { save(); emit(); }

  function isCleanEmptyState(state) {
    if (!state || state.version !== 8) return false;
    const emptyArrays = [
      'users', 'authors', 'stories', 'chapters', 'unlocks', 'memberships', 'tips',
      'follows', 'comments', 'payouts', 'reports', 'notifications', 'audit'
    ];
    if (emptyArrays.some((key) => !Array.isArray(state[key]) || state[key].length !== 0)) return false;
    if (!state.ledger || !Array.isArray(state.ledger.accounts) || state.ledger.accounts.length !== 0 ||
        !Array.isArray(state.ledger.transactions) || state.ledger.transactions.length !== 0) return false;
    if (!state.idempotency || Object.keys(state.idempotency).length !== 0) return false;
    if (!state.progress || Object.keys(state.progress).length !== 0) return false;
    return state.session == null;
  }

  function seedDemoState() {
    db = freshState();

    const readerId = 'reader-demo';
    const authorId = 'author-havu';
    db.users.push({
      id: readerId,
      name: 'Ngọc Hân',
      handle: '@ngochan',
      avatar: 'NH',
      role: 'reader'
    });
    db.users.push({
      id: authorId,
      name: 'Hạ Vũ',
      handle: '@havu',
      avatar: 'HV',
      role: 'author'
    });
    db.authors.push({
      userId: authorId,
      penName: 'Hạ Vũ',
      bio: 'Viết truyện đô thị, trinh thám và ký ức miền ven biển.',
      followers: 2840,
      featured: true,
      kyc: 'approved',
      bank: 'Ví Pi demo'
    });
    db.session = { userId: readerId };

    const stories = [
      {
        id: 'story-lantern',
        slug: 'nguoi-giu-den-bien',
        title: 'Người Giữ Đèn Biển',
        authorId: authorId,
        genre: 'Trinh thám',
        tags: ['Biển', 'Bí ẩn', 'Đô thị'],
        status: 'ongoing',
        visibility: 'published',
        featured: true,
        synopsis: 'Một người gác đèn cuối hòn đảo nhận được những lá thư viết từ tương lai và phải tìm ra ai đang điều khiển ngọn hải đăng.',
        c1: '#6c7f86',
        c2: '#1f2d32',
        glyph: 'Đ',
        reads: 184000,
        rating: 4.8,
        ratingCount: 1264,
        freeCount: 2,
        price: 100,
        hero: 'Người gác đèn',
        place: 'Hòn đảo cuối tỉnh',
        updated: '2026-12-05',
        chapterTitles: ['Ngọn đèn mười hai giờ', 'Lá thư dưới chân tháp', 'Chỗ cũ của dấu chân', 'Giờ thủy triều']
      },
      {
        id: 'story-rain',
        slug: 'hoa-mua-cuoi-he',
        title: 'Hoa Mưa Cuối Hè',
        authorId: authorId,
        genre: 'Lãng mạn',
        tags: ['Tuổi trẻ', 'Lãng mạn', 'Thành phố'],
        status: 'ongoing',
        visibility: 'published',
        featured: true,
        synopsis: 'Hai người từng hứa gặp lại sau cơn mưa quyết định viết thư cho nhau trong suốt một mùa hè cuối cùng ở thành phố.',
        c1: '#a9aaa1',
        c2: '#566b62',
        glyph: 'M',
        reads: 93700,
        rating: 4.7,
        ratingCount: 820,
        freeCount: 1,
        price: 80,
        hero: 'Mai',
        place: 'Thành phố mưa',
        updated: '2026-12-04',
        chapterTitles: ['Cơn mưa thứ nhất', 'Phong bì không ghi tên', 'Phía sau cơn bão']
      },
      {
        id: 'story-library',
        slug: 'thu-vien-trong-chieu',
        title: 'Thư Viện Trong Chiều',
        authorId: authorId,
        genre: 'Giả tưởng',
        tags: ['Giả tưởng', 'Thư viện', 'Ký ức'],
        status: 'ongoing',
        visibility: 'published',
        featured: false,
        synopsis: 'Mỗi chiều, thư viện mở một cửa sổ khác nhau tới những ký ức đang bị quên lãng.',
        c1: '#9d7c5a',
        c2: '#392e25',
        glyph: 'T',
        reads: 64200,
        rating: 4.6,
        ratingCount: 518,
        freeCount: 1,
        price: 120,
        hero: 'Người thủ thư',
        place: 'Thư viện cuối phố',
        updated: '2026-12-03',
        chapterTitles: ['Từ đến chiều', 'Cánh cửa không tên', 'Dấu vết trên trang giấy']
      }
    ];
    db.stories.push(...stories);

    const chapterBodies = [
      [
        'Lúc mười hai giờ đêm, đèn biển tắt trong ba giây.',
        'Trong khoảnh khắc tối lơ lửng đó, ai đó gõ ba nhịp lên cửa tháp. Ba nhịp nhẹ, đều đặn, như một quy tắc đã tồn tại từ lâu.',
        'Người gác đèn nhìn xuống con thang gỗ. Không có ai. Chỉ có một phong bì trắng để trên tay nắm cửa.',
        'Mặt ngoài phong bì không ghi địa chỉ. Bên trong là một dòng chữ: “Đừng để đèn tắt vào đêm mai.”'
      ],
      [
        'Cửa thư viện chỉ mở vào lúc hoàng hôn.',
        'Mai bước qua ngưỡng cửa mang theo một cuốn sổ không tên. Trang đầu tiên ghi ngày họ hứa gặp lại, trang cuối cùng ghi mưa.',
        'Trong góc phòng, một người phụ nữ đang xếp lại những lá thư theo mùa.',
        '“Có những lời chưa kịp nói,” bà thì thầm, “thư viện sẽ giữ thay cho người.”'
      ],
      [
        'Dấu chân xuất hiện trên bụi cửa sổ đúng lúc chạng vạng.',
        'Người thủ thư nhặt bút lên. Một trang giấy mới mở ra, không còn dòng chữ nào ngoài ba từ: “Mở khi trời mưa.”',
        'Bên ngoài phố, tiếng mưa bắt đầu rơi trên mái ngói.',
        'Cánh cửa phía sau thư viện tự mở.'
      ]
    ];

    for (const story of stories) {
      const count = story.chapterTitles.length;
      for (let i = 0; i < count; i++) {
        db.chapters.push({
          id: story.id + '-c' + (i + 1),
          storyId: story.id,
          index: i + 1,
          title: story.chapterTitles[i],
          price: i < story.freeCount ? 0 : story.price,
          status: 'published',
          publishedAt: new Date(now() - (count - i) * day).toISOString(),
          body: chapterBodies[(i + story.id.length) % chapterBodies.length].slice(),
          manual: false
        });
      }
    }

    const readerWallet = account('user', readerId, 'reader_wallet');
    const cashIn = account('external', null, 'cash_in');
    post('demo_opening', 'demo-opening:' + readerId, [
      { account: readerWallet, amount: 1840 },
      { account: cashIn, amount: -1840 }
    ], { memo: 'Số dư mô phỏng công khai 1.840 INK', at: new Date().toISOString() });

    db.progress[readerId + ':story-lantern'] = {
      chapterId: 'story-lantern-c1',
      ratio: 0.42,
      at: new Date().toISOString()
    };
    save();
  }

  /* ---------------- sổ cái kép ---------------- */
  function account(ownerType, ownerId, code) {
    const found = db.ledger.accounts.find(
      (a) => a.ownerType === ownerType && a.ownerId === (ownerId || null) && a.code === code
    );
    if (found) return found;
    const acc = { id: 'acc-' + (db.ledger.accounts.length + 1), ownerType, ownerId: ownerId || null, code };
    db.ledger.accounts.push(acc);
    return acc;
  }

  function balanceOf(ownerType, ownerId, code) {
    const acc = db.ledger.accounts.find(
      (a) => a.ownerType === ownerType && a.ownerId === (ownerId || null) && a.code === code
    );
    if (!acc) return 0;
    return db.ledger.transactions.reduce((sum, tx) => {
      return sum + tx.entries.reduce((s, e) => (e.accountId === acc.id ? s + e.amount : s), 0);
    }, 0);
  }

  function post(kind, key, entries, meta) {
    meta = meta || {};
    if (db.idempotency[key]) {
      const existing = db.ledger.transactions.find((t) => t.id === db.idempotency[key]);
      return { tx: existing, duplicate: true };
    }
    const total = entries.reduce((s, e) => s + e.amount, 0);
    if (total !== 0) throw new Error('Sổ cái không cân bằng: lệch ' + total);
    const tx = {
      id: 'tx-' + (db.ledger.transactions.length + 1),
      kind: kind,
      key: key,
      at: meta.at || new Date().toISOString(),
      memo: meta.memo || '',
      ref: meta.ref || null,
      shareRate: meta.shareRate == null ? null : meta.shareRate,
      entries: entries.map((e) => ({ accountId: e.account.id, amount: e.amount }))
    };
    db.ledger.transactions.push(tx);
    db.idempotency[key] = tx.id;
    return { tx, duplicate: false };
  }

  // Phí nền tảng 10% mỗi giao dịch mở khoá / hội viên được tách thành 1% cho
  // người mời và 9% nền tảng. Chưa có người mời thật thì phần 1% nằm ở tài
  // khoản invite_reserve của nền tảng; không tạo và không in thêm INK.
  function feeSplit(price) {
    const authorCut = round(price * db.config.authorShare);
    const inviteCut = round(price * db.config.inviteShare);
    const platformCut = Math.max(0, price - authorCut - inviteCut);
    return { authorCut, inviteCut, platformCut };
  }

  const A = {
    wallet: (userId) => account('user', userId, 'reader_wallet'),
    pending: (authorId) => account('author', authorId, 'author_pending'),
    available: (authorId) => account('author', authorId, 'author_available'),
    frozen: (authorId) => account('author', authorId, 'author_frozen'),
    revenue: () => account('platform', null, 'platform_revenue'),
    inviteReserve: () => account('platform', null, 'invite_reserve'),
    gatewayFee: () => account('platform', null, 'gateway_fee_expense'),
    transit: () => account('platform', null, 'payout_in_transit'),
    cashIn: () => account('external', null, 'cash_in'),
    cashOut: () => account('external', null, 'cash_out')
  };

  /* ---------------- nghiệp vụ ---------------- */
  const api = {
    get db() { return db; },
    subscribe(fn) { listeners.push(fn); return () => listeners.splice(listeners.indexOf(fn), 1); },
    uid: uid,

    init() {
      LEGACY_KEYS.forEach((key) => { try { localStorage.removeItem(key); } catch (e) { /* storage may be disabled */ } });
      try {
        for (let index = sessionStorage.length - 1; index >= 0; index -= 1) {
          const key = sessionStorage.key(index) || '';
          if (key.startsWith('inkbay.') || key.startsWith('netchu.')) sessionStorage.removeItem(key);
        }
      } catch (e) { /* session storage may be disabled */ }
      let raw = null;
      try { raw = localStorage.getItem(KEY); } catch (e) { raw = null; }
      if (raw) {
        try { db = JSON.parse(raw); } catch (e) { db = null; }
      }
      if (!isCleanEmptyState(db)) {
        db = freshState();
        save();
      }
      if (isCleanEmptyState(db)) {
        seedDemoState();
      }
      return db;
    },

    reset() {
      seedDemoState();
      touch();
    },

    /* --- người dùng --- */
    currentUser() { return db.session ? db.users.find((u) => u.id === db.session.userId) || null : null; },
    setUser(id) {
      if (!db.users.some((u) => u.id === id)) return false;
      db.session = { userId: id };
      touch();
      return true;
    },
    user(id) { return db.users.find((u) => u.id === id); },
    author(authorId) { return db.authors.find((a) => a.userId === authorId); },
    wallet(userId) { return balanceOf('user', userId, 'reader_wallet'); },
    pending(authorId) { return balanceOf('author', authorId, 'author_pending'); },
    available(authorId) { return balanceOf('author', authorId, 'author_available'); },
    frozen(authorId) {
      return db.reports.some((r) => r.status === 'open' && this.story(r.storyId) && this.story(r.storyId).authorId === authorId);
    },

    /* --- danh mục --- */
    stories() { return db.stories.filter((s) => s.visibility !== 'hidden'); },
    story(slugOrId) { return db.stories.find((s) => s.slug === slugOrId || s.id === slugOrId); },
    chapters(storyId) { return db.chapters.filter((c) => c.storyId === storyId).sort((a, b) => a.index - b.index); },
    chapter(id) { return db.chapters.find((c) => c.id === id); },
    publishedCount(storyId) { return this.chapters(storyId).filter((c) => c.status === 'published').length; },
    search(q) {
      const t = q.trim().toLowerCase();
      if (!t) return [];
      return this.stories().filter((s) => {
        const a = this.author(s.authorId);
        return (s.title + ' ' + s.synopsis + ' ' + s.tags.join(' ') + ' ' + s.genre + ' ' + (a ? a.penName : ''))
          .toLowerCase().includes(t);
      });
    },
    storiesByAuthor(authorId) { return db.stories.filter((s) => s.authorId === authorId); },

    /* --- quyền đọc --- */
    isUnlocked(chapterId, userId) {
      userId = userId || (db.session ? db.session.userId : null);
      if (!userId) return false;
      return db.unlocks.some((u) => u.userId === userId && u.chapterId === chapterId);
    },
    hasMembership(authorId, userId) {
      userId = userId || (db.session ? db.session.userId : null);
      if (!userId) return false;
      const m = db.memberships.find((x) => x.userId === userId && x.authorId === authorId);
      return !!m && Date.parse(m.expiresAt) > now();
    },
    canRead(chapter) {
      if (!chapter) return { ok: false, reason: 'missing' };
      const story = this.story(chapter.storyId);
      if (!story) return { ok: false, reason: 'missing' };
      if (chapter.status !== 'published') {
        const me = this.currentUser();
        if (!(me && (me.id === story.authorId || me.role === 'admin'))) return { ok: false, reason: 'scheduled' };
      }
      if (chapter.price === 0) return { ok: true, reason: 'free' };
      const me = this.currentUser();
      if (me && me.id === story.authorId) return { ok: true, reason: 'author' };
      if (this.isUnlocked(chapter.id)) return { ok: true, reason: 'unlocked' };
      if (this.hasMembership(story.authorId)) return { ok: true, reason: 'member' };
      return { ok: false, reason: 'locked' };
    },

    unlock(chapterId) {
      const me = this.currentUser();
      const ch = this.chapter(chapterId);
      if (!me || !ch) return { ok: false, message: 'Không tìm thấy chương.' };
      const story = this.story(ch.storyId);
      if (!story) return { ok: false, message: 'Không tìm thấy tác phẩm.' };
      const key = 'unlock:' + me.id + ':' + ch.id;
      if (db.idempotency[key]) return { ok: true, duplicate: true };
      const price = ch.price;
      const wallet = this.wallet(me.id);
      if (wallet < price) return { ok: false, message: 'Số dư không đủ. Cần thêm ' + (price - wallet) + ' INK.' };
      const share = db.config.authorShare;
      const split = feeSplit(price);
      post('chapter_unlock', key, [
        { account: A.wallet(me.id), amount: -price },
        { account: A.pending(story.authorId), amount: split.authorCut },
        { account: A.inviteReserve(), amount: split.inviteCut },
        { account: A.revenue(), amount: split.platformCut }
      ], { memo: 'Mở khoá “' + ch.title + '” — ' + story.title, ref: ch.id, shareRate: share });
      db.unlocks.push({ userId: me.id, chapterId: ch.id, price: price, at: new Date().toISOString() });
      touch();
      return { ok: true, price: price };
    },

    topup(amount) {
      return { ok: false, message: 'Cổng thanh toán INK chưa được kết nối. Không có khoản nạp nào được ghi.' };
    },

    tip(authorId, amount, message, storyId) {
      const me = this.currentUser();
      if (!me) return { ok: false, message: 'Cần đăng nhập thật để ủng hộ.' };
      const key = 'tip:' + me.id + ':' + uid('t');
      const share = db.config.tipAuthorShare;
      const cut = round(amount * share);
      post('tip', key, [
        { account: A.wallet(me.id), amount: -amount },
        { account: A.pending(authorId), amount: cut },
        { account: A.revenue(), amount: amount - cut }
      ], { memo: 'Ủng hộ ' + ((this.author(authorId) || {}).penName || 'tác giả') + (storyId && this.story(storyId) ? ' — ' + this.story(storyId).title : ''), shareRate: share });
      db.tips.push({ id: uid('tip'), from: me.id, authorId, amount, message, at: new Date().toISOString() });
      touch();
      return { ok: true };
    },

    subscribe(authorId, price, days) {
      const me = this.currentUser();
      if (!me) return { ok: false, message: 'Cần đăng nhập thật để đăng ký hội viên.' };
      const subscribedAuthor = this.author(authorId);
      if (!subscribedAuthor) return { ok: false, message: 'Không tìm thấy tác giả.' };
      const key = 'member:' + me.id + ':' + authorId + ':' + Date.now();
      if (this.wallet(me.id) < price) return { ok: false, message: 'Số dư không đủ.' };
      const cut = round(price * db.config.authorShare);
      post('membership', key, [
        { account: A.wallet(me.id), amount: -price },
        { account: A.pending(authorId), amount: cut },
        { account: A.revenue(), amount: price - cut }
      ], { memo: 'Hội viên ' + subscribedAuthor.penName + ' — ' + days + ' ngày', shareRate: db.config.authorShare });
      db.memberships = db.memberships.filter((m) => !(m.userId === me.id && m.authorId === authorId));
      db.memberships.push({ userId: me.id, authorId, expiresAt: new Date(now() + days * day).toISOString(), price });
      touch();
      return { ok: true };
    },

    toggleFollow(authorId) {
      const me = this.currentUser();
      if (!me) return false;
      const i = db.follows.findIndex((f) => f.userId === me.id && f.authorId === authorId);
      if (i >= 0) db.follows.splice(i, 1); else db.follows.push({ userId: me.id, authorId });
      touch();
      return i < 0;
    },
    isFollowing(authorId) {
      const me = this.currentUser();
      if (!me) return false;
      return db.follows.some((f) => f.userId === me.id && f.authorId === authorId);
    },

    /* --- đọc --- */
    progress(storyId) {
      const me = this.currentUser();
      if (!me) return null;
      return db.progress[me.id + ':' + storyId] || null;
    },
    bookmarks() {
      const me = this.currentUser();
      if (!me) return [];
      return Object.keys(db.progress)
        .filter((k) => k.startsWith(me.id + ':'))
        .map((k) => ({ story: this.story(k.split(':')[1]), p: db.progress[k] }))
        .filter((x) => x.story);
    },
    saveProgress(storyId, chapterId, ratio) {
      const me = this.currentUser();
      if (!me) return;
      db.progress[me.id + ':' + storyId] = { chapterId, ratio: Math.max(0, Math.min(1, ratio || 0)), at: new Date().toISOString() };
      save();
    },
    settings() { return db.settings; },
    saveSettings(patch) {
      Object.assign(db.settings, patch);
      save();
    },

    /* --- bình luận --- */
    commentsFor(chapterId) {
      return db.comments.filter((c) => c.chapterKey === chapterId).slice().reverse();
    },
    addComment(chapterId, body, parentId) {
      const me = this.currentUser();
      if (!me) return;
      db.comments.push({
        id: uid('c'), chapterKey: chapterId, userId: me.id, body: body,
        likes: 0, at: 'vừa xong', parentId: parentId || null, likedBy: []
      });
      touch();
    },
    likeComment(id) {
      const me = this.currentUser();
      if (!me) return;
      const c = db.comments.find((x) => x.id === id);
      if (!c) return;
      c.likedBy = c.likedBy || [];
      const i = c.likedBy.indexOf(me.id);
      if (i >= 0) { c.likedBy.splice(i, 1); c.likes--; } else { c.likedBy.push(me.id); c.likes++; }
      touch();
    },

    /* --- tác giả --- */
    stats(authorId) {
      const stories = this.storiesByAuthor(authorId);
      const ids = stories.map((s) => s.id);
      const chapters = db.chapters.filter((c) => ids.includes(c.storyId));
      const chIds = chapters.map((c) => c.id);
      const sales = db.ledger.transactions.filter((t) => t.kind === 'chapter_unlock');
      let unlocks = 0, revenue = 0;
      sales.forEach((t) => {
        const ch = db.chapters.find((c) => c.id === (t.ref || ''));
        if (ch && ids.includes(ch.storyId)) {
          unlocks++;
          revenue += (t.entries && t.entries[0]) ? -t.entries[0].amount : 0;
        }
      });
      const tips = db.tips.filter((t) => t.authorId === authorId);
      const series = [];
      for (let i = 6; i >= 0; i--) {
        const start = new Date(); start.setHours(0, 0, 0, 0); start.setDate(start.getDate() - i);
        const end = new Date(start.getTime() + day);
        const amount = sales.reduce((s, t) => {
          const ch = db.chapters.find((c) => c.id === (t.ref || ''));
          if (!ch || !ids.includes(ch.storyId)) return s;
          const at = Date.parse(t.at);
          if (!(t.entries && t.entries[0])) return s;
          return at >= start.getTime() && at < end.getTime() ? s + (-t.entries[0].amount) : s;
        }, 0);
        series.push({ label: start.getDate() + '/' + (start.getMonth() + 1), amount });
      }
      return {
        stories: stories.length,
        chapters: chapters.length,
        reads: stories.reduce((s, x) => s + Number(x.reads || 0), 0),
        unlocks, revenue, tips: tips.reduce((s, t) => s + t.amount, 0), series
      };
    },

    saveChapter(chapterId, patch) {
      const ch = this.chapter(chapterId);
      if (!ch) return { ok: false, message: 'Không tìm thấy chương.' };
      Object.assign(ch, patch);
      if (patch.status === 'published' && !ch.publishedAt) ch.publishedAt = new Date().toISOString();
      touch();
      return { ok: true };
    },
    createChapter(storyId, title) {
      const list = this.chapters(storyId);
      const next = list.length ? list[list.length - 1].index + 1 : 1;
      const story = this.story(storyId);
      if (!story) return null;
      const ch = {
        id: uid(story.id + '-c'), storyId, index: next, title: title || 'Chương mới',
        price: next <= story.freeCount ? 0 : story.price, status: 'draft',
        publishedAt: null, body: ['Viết nội dung chương ở đây.'], manual: true
      };
      db.chapters.push(ch);
      touch();
      return ch;
    },
    createStory(fields) {
      const me = this.currentUser();
      if (!me) return null;
      const s = {
        id: uid('s'), slug: fields.slug || uid('truyen'), title: fields.title, authorId: me.id,
        genre: fields.genre || 'Khác', tags: (fields.tags || '').split(',').map((t) => t.trim()).filter(Boolean),
        status: 'ongoing', visibility: 'draft', featured: false, synopsis: fields.synopsis || '',
        c1: '#5a6a7a', c2: '#20272e', glyph: fields.title.trim().charAt(0).toUpperCase(),
        reads: 0, rating: 0, ratingCount: 0, freeCount: Number(fields.freeCount || 3),
        price: Number(fields.price || 100), hero: 'Nhân vật', place: 'nơi bắt đầu',
        updated: new Date().toISOString().slice(0, 10), chapterTitles: []
      };
      db.stories.push(s);
      touch();
      return s;
    },
    publishStory(storyId) {
      const s = this.story(storyId);
      if (s) { s.visibility = 'published'; touch(); }
    },

    /* --- tiền của tác giả --- */
    releaseHoldings(authorId) {
      const pending = this.pending(authorId);
      if (pending <= 0) return { ok: false, message: 'Không có tiền đang giữ.' };
      if (this.frozen(authorId)) return { ok: false, message: 'Tài khoản đang bị đóng băng do có khiếu nại bản quyền.' };
      post('release', 'release:' + authorId + ':' + Date.now(), [
        { account: A.pending(authorId), amount: -pending },
        { account: A.available(authorId), amount: pending }
      ], { memo: 'Hết thời gian giữ ' + db.config.holdingDays + ' ngày — chuyển sang số dư khả dụng' });
      touch();
      return { ok: true, amount: pending };
    },
    requestPayout(amount) {
      const me = this.currentUser();
      if (!me) return { ok: false, message: 'Cần đăng nhập thật để rút tiền.' };
      const profile = db.authors.find((a) => a.userId === me.id);
      if (!profile || profile.kyc !== 'approved') return { ok: false, message: 'Cần xác minh danh tính (KYC) trước khi rút tiền.' };
      if (amount < db.config.minPayout) return { ok: false, message: 'Mức rút tối thiểu ' + db.config.minPayout.toLocaleString('vi-VN') + ' INK.' };
      const avail = this.available(me.id);
      if (amount > avail) return { ok: false, message: 'Số dư khả dụng không đủ.' };
      const key = 'payout:' + me.id + ':' + uid('p');
      post('payout_request', key, [
        { account: A.available(me.id), amount: -amount },
        { account: A.transit(), amount: amount }
      ], { memo: 'Yêu cầu rút tiền về ' + profile.bank });
      db.payouts.push({ id: uid('po'), authorId: me.id, amount, status: 'requested', at: new Date().toISOString(), key });
      touch();
      return { ok: true };
    },
    markPayoutPaid(payoutId) {
      const p = db.payouts.find((x) => x.id === payoutId);
      if (!p || p.status !== 'requested') return;
      const payoutAuthor = this.author(p.authorId);
      post('payout_paid', 'payout-paid:' + p.id, [
        { account: A.transit(), amount: -p.amount },
        { account: A.cashOut(), amount: p.amount }
      ], { memo: 'Đã chuyển khoản cho ' + (payoutAuthor ? payoutAuthor.penName : 'tác giả') });
      p.status = 'paid';
      p.paidAt = new Date().toISOString();
      touch();
    },

    /* --- kiểm duyệt --- */
    fileReport(storyId, reason, detail) {
      const me = this.currentUser();
      if (!me) return;
      const now = new Date();
      db.reports.unshift({
        id: uid('r'), storyId, chapterId: null, reporter: me.id, reason, detail,
        status: 'open', at: now.toLocaleDateString('vi-VN') + ' ' + now.toLocaleTimeString('vi-VN', { hour: '2-digit', minute: '2-digit' })
      });
      touch();
    },
    setReport(id, status) {
      const r = db.reports.find((x) => x.id === id);
      if (!r) return;
      r.status = status;
      if (status === 'upheld' && r.storyId) this.story(r.storyId).visibility = 'hidden';
      db.audit.push({ at: new Date().toISOString(), action: 'report:' + status, target: r.id, by: db.session ? db.session.userId : null });
      touch();
    },
    hideStory(storyId, hidden) {
      const s = this.story(storyId);
      if (!s) return;
      s.visibility = hidden ? 'hidden' : 'published';
      db.audit.push({ at: new Date().toISOString(), action: hidden ? 'hide_story' : 'restore_story', target: storyId, by: db.session ? db.session.userId : null });
      touch();
    },
    updateConfig(patch) {
      Object.assign(db.config, patch);
      db.audit.push({ at: new Date().toISOString(), action: 'config', target: JSON.stringify(patch), by: db.session ? db.session.userId : null });
      touch();
    },
    ledgerTransactions() {
      return db.ledger.transactions.slice().sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
    },
    accountLabel(accountId) {
      const acc = db.ledger.accounts.find((a) => a.id === accountId);
      if (!acc) return '?';
      const names = {
        reader_wallet: 'Ví độc giả', author_pending: 'Tác giả · đang giữ', author_available: 'Tác giả · khả dụng',
        platform_revenue: 'Nền tảng · doanh thu', invite_reserve: 'Nền tảng · quỹ người mời',
        gateway_fee_expense: 'Phí cổng thanh toán',
        payout_in_transit: 'Đang chuyển khoản', cash_in: 'Tiền vào từ cổng', cash_out: 'Tiền ra ngân hàng'
      };
      let who = '';
      if (acc.ownerType === 'user') who = (this.user(acc.ownerId) || {}).name || '';
      if (acc.ownerType === 'author') who = (this.author(acc.ownerId) || {}).penName || '';
      return (names[acc.code] || acc.code) + (who ? ' · ' + who : '');
    }
  };

  window.Store = api;
})();
