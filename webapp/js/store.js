/* "Máy chủ" giả lập chạy trong trình duyệt: trạng thái, sổ cái kép, nghiệp vụ tiền.
   Mọi thay đổi số dư đi qua post() và mỗi transaction phải cân bằng (tổng = 0). */
(function () {
  const KEY = 'netchu.demo.v5';
  const listeners = [];

  let db = null;

  const uid = (p) => p + '-' + Math.random().toString(36).slice(2, 9);
  const day = 86400000;
  const now = () => Date.now();
  const round = (n) => Math.round(n);

  function mulberry(seed) {
    let a = seed;
    return function () {
      a |= 0; a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  function buildChapters(stories) {
    const out = [];
    stories.forEach((s) => {
      s.chapterTitles.forEach((title, i) => {
        const idx = i + 1;
        out.push({
          id: `${s.id}-${idx}`,
          storyId: s.id,
          index: idx,
          title: title,
          price: idx <= s.freeCount ? 0 : s.price,
          status: idx === s.chapterTitles.length && s.id === 's1' ? 'scheduled' : 'published',
          publishedAt: new Date(Date.parse(s.updated) - (s.chapterTitles.length - idx) * day).toISOString(),
          body: idx === 1 ? s.body : continuation(s, idx, title)
        });
      });
    });
    return out;
  }

  function continuation(s, idx, title) {
    const name = s.hero;
    const place = s.place;
    return [
      `${name} quay lại ${place} vào lúc trời chưa quyết định nổi là sáng hay tối. Sau những gì đã xảy ra, mọi thứ ở đây vẫn giữ nguyên một cách kỳ lạ, như thể nơi này không biết chuyện gì đã đổi thay.`,
      `Chương ${idx} bắt đầu bằng một chi tiết rất nhỏ: một dấu vết ai đó để lại đêm qua. ${name} đứng rất lâu trước nó, và hiểu rằng mình không thể giả vờ đi ngang qua thêm một lần nào nữa.`,
      `Có những câu hỏi chỉ mở ra khi người ta chịu ở lại lâu hơn một chút. “${title}” không phải là câu trả lời, mà là cái cửa đầu tiên trong một hành lang dài hơn ${name} tưởng.`,
      `Trước khi rời đi, ${name} viết lại một dòng vào sổ tay. Dòng chữ ấy sẽ còn quay lại ở những chương sau, như một lời hứa đã cũ.`
    ];
  }

  function freshState() {
    const seed = window.SEED;
    const d = {
      version: 5,
      createdAt: now(),
      users: JSON.parse(JSON.stringify(seed.users)),
      authors: JSON.parse(JSON.stringify(seed.authors)),
      stories: JSON.parse(JSON.stringify(seed.stories)),
      chapters: [],
      unlocks: [],
      memberships: [],
      tips: [],
      follows: [{ userId: 'u-reader', authorId: 'a-havu' }, { userId: 'u-reader', authorId: 'a-moc' }],
      comments: JSON.parse(JSON.stringify(seed.comments)),
      progress: {},
      settings: { theme: 'light', fontSize: 19, lineHeight: 1.85, measure: 66, justify: true },
      session: { userId: 'u-reader', sessionId: uid('sess') },
      ledger: { accounts: [], transactions: [] },
      payouts: [],
      reports: JSON.parse(JSON.stringify(seed.reports)),
      notifications: JSON.parse(JSON.stringify(seed.notifications)),
      config: JSON.parse(JSON.stringify(seed.config)),
      idempotency: {},
      audit: []
    };
    d.stories.forEach((s) => { if (!s.visibility) s.visibility = 'published'; });
    d.chapters = buildChapters(d.stories);
    return d;
  }

  function save() {
    try { localStorage.setItem(KEY, JSON.stringify(db)); } catch (e) { /* bỏ qua khi trình duyệt chặn */ }
  }

  function emit() {
    listeners.forEach((fn) => { try { fn(db); } catch (e) { console.error(e); } });
  }

  function touch() { save(); emit(); }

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

  const A = {
    wallet: (userId) => account('user', userId, 'reader_wallet'),
    pending: (authorId) => account('author', authorId, 'author_pending'),
    available: (authorId) => account('author', authorId, 'author_available'),
    frozen: (authorId) => account('author', authorId, 'author_frozen'),
    revenue: () => account('platform', null, 'platform_revenue'),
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
      let raw = null;
      try { raw = localStorage.getItem(KEY); } catch (e) { raw = null; }
      if (raw) {
        try { db = JSON.parse(raw); } catch (e) { db = null; }
      }
      if (!db || db.version !== 5) {
        db = freshState();
        seedLedger();
        save();
      }
      return db;
    },

    reset() {
      db = freshState();
      seedLedger();
      touch();
    },

    /* --- người dùng --- */
    currentUser() { return db.users.find((u) => u.id === db.session.userId); },
    setUser(id) {
      if (!db.users.some((u) => u.id === id)) return;
      db.session = { userId: id, sessionId: uid('sess') };
      touch();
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
      userId = userId || db.session.userId;
      return db.unlocks.some((u) => u.userId === userId && u.chapterId === chapterId);
    },
    hasMembership(authorId, userId) {
      userId = userId || db.session.userId;
      const m = db.memberships.find((x) => x.userId === userId && x.authorId === authorId);
      return !!m && Date.parse(m.expiresAt) > now();
    },
    canRead(chapter) {
      if (!chapter) return { ok: false, reason: 'missing' };
      if (chapter.status !== 'published') {
        const story = this.story(chapter.storyId);
        const me = this.currentUser();
        if (!(me && (me.id === story.authorId || me.role === 'admin'))) return { ok: false, reason: 'scheduled' };
      }
      if (chapter.price === 0) return { ok: true, reason: 'free' };
      const me = this.currentUser();
      if (me && me.id === this.story(chapter.storyId).authorId) return { ok: true, reason: 'author' };
      if (this.isUnlocked(chapter.id)) return { ok: true, reason: 'unlocked' };
      if (this.hasMembership(this.story(chapter.storyId).authorId)) return { ok: true, reason: 'member' };
      return { ok: false, reason: 'locked' };
    },

    unlock(chapterId) {
      const me = this.currentUser();
      const ch = this.chapter(chapterId);
      if (!me || !ch) return { ok: false, message: 'Không tìm thấy chương.' };
      const story = this.story(ch.storyId);
      const key = 'unlock:' + me.id + ':' + ch.id;
      if (db.idempotency[key]) return { ok: true, duplicate: true };
      const price = ch.price;
      const wallet = this.wallet(me.id);
      if (wallet < price) return { ok: false, message: 'Số dư không đủ. Cần nạp thêm ' + (price - wallet) + 'đ.' };
      const share = db.config.authorShare;
      const authorCut = round(price * share);
      post('chapter_unlock', key, [
        { account: A.wallet(me.id), amount: -price },
        { account: A.pending(story.authorId), amount: authorCut },
        { account: A.revenue(), amount: price - authorCut }
      ], { memo: 'Mở khoá “' + ch.title + '” — ' + story.title, ref: ch.id, shareRate: share });
      db.unlocks.push({ userId: me.id, chapterId: ch.id, price: price, at: new Date().toISOString() });
      touch();
      return { ok: true, price: price };
    },

    topup(amount) {
      const me = this.currentUser();
      const key = 'topup:' + me.id + ':' + uid('t');
      const fee = round(amount * db.config.gatewayFee);
      post('topup', key, [
        { account: A.cashIn(), amount: -amount },
        { account: A.wallet(me.id), amount: amount - fee },
        { account: A.gatewayFee(), amount: fee }
      ], { memo: 'Nạp qua VNPay (mô phỏng), phí cổng ' + (db.config.gatewayFee * 100).toFixed(2) + '%' });
      touch();
      return { ok: true, credited: amount - fee, fee: fee };
    },

    tip(authorId, amount, message, storyId) {
      const me = this.currentUser();
      const key = 'tip:' + me.id + ':' + uid('t');
      const share = db.config.tipAuthorShare;
      const cut = round(amount * share);
      post('tip', key, [
        { account: A.wallet(me.id), amount: -amount },
        { account: A.pending(authorId), amount: cut },
        { account: A.revenue(), amount: amount - cut }
      ], { memo: 'Ủng hộ ' + (this.author(authorId) || {}).penName + (storyId ? ' — ' + this.story(storyId).title : ''), shareRate: share });
      db.tips.push({ id: uid('tip'), from: me.id, authorId, amount, message, at: new Date().toISOString() });
      touch();
      return { ok: true };
    },

    subscribe(authorId, price, days) {
      const me = this.currentUser();
      const key = 'member:' + me.id + ':' + authorId + ':' + Date.now();
      if (this.wallet(me.id) < price) return { ok: false, message: 'Số dư không đủ.' };
      const cut = round(price * db.config.authorShare);
      post('membership', key, [
        { account: A.wallet(me.id), amount: -price },
        { account: A.pending(authorId), amount: cut },
        { account: A.revenue(), amount: price - cut }
      ], { memo: 'Hội viên ' + this.author(authorId).penName + ' — ' + days + ' ngày', shareRate: db.config.authorShare });
      db.memberships = db.memberships.filter((m) => !(m.userId === me.id && m.authorId === authorId));
      db.memberships.push({ userId: me.id, authorId, expiresAt: new Date(now() + days * day).toISOString(), price });
      touch();
      return { ok: true };
    },

    toggleFollow(authorId) {
      const me = this.currentUser();
      const i = db.follows.findIndex((f) => f.userId === me.id && f.authorId === authorId);
      if (i >= 0) db.follows.splice(i, 1); else db.follows.push({ userId: me.id, authorId });
      touch();
      return i < 0;
    },
    isFollowing(authorId) {
      const me = this.currentUser();
      return db.follows.some((f) => f.userId === me.id && f.authorId === authorId);
    },

    /* --- đọc --- */
    progress(storyId) {
      const me = this.currentUser();
      return db.progress[me.id + ':' + storyId] || null;
    },
    bookmarks() {
      const me = this.currentUser();
      return Object.keys(db.progress)
        .filter((k) => k.startsWith(me.id + ':'))
        .map((k) => ({ story: this.story(k.split(':')[1]), p: db.progress[k] }))
        .filter((x) => x.story);
    },
    saveProgress(storyId, chapterId, ratio) {
      const me = this.currentUser();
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
      db.comments.push({
        id: uid('c'), chapterKey: chapterId, userId: me.id, body: body,
        likes: 0, at: 'vừa xong', parentId: parentId || null, likedBy: []
      });
      touch();
    },
    likeComment(id) {
      const me = this.currentUser();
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
          revenue += -t.entries[0].amount;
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
          return at >= start.getTime() && at < end.getTime() ? s + (-t.entries[0].amount) : s;
        }, 0);
        series.push({ label: start.getDate() + '/' + (start.getMonth() + 1), amount });
      }
      return {
        stories: stories.length,
        chapters: chapters.length,
        reads: stories.reduce((s, x) => s + x.reads, 0),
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
      const s = {
        id: uid('s'), slug: fields.slug || uid('truyen'), title: fields.title, authorId: me.id,
        genre: fields.genre || 'Khác', tags: (fields.tags || '').split(',').map((t) => t.trim()).filter(Boolean),
        status: 'ongoing', visibility: 'draft', featured: false, synopsis: fields.synopsis || '',
        c1: '#5a6a7a', c2: '#20272e', glyph: fields.title.trim().charAt(0).toUpperCase(),
        reads: 0, rating: 0, ratingCount: 0, freeCount: Number(fields.freeCount || 3),
        price: Number(fields.price || 2000), hero: 'Nhân vật', place: 'nơi bắt đầu',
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
      const profile = db.authors.find((a) => a.userId === me.id);
      if (!profile || profile.kyc !== 'approved') return { ok: false, message: 'Cần xác minh danh tính (KYC) trước khi rút tiền.' };
      if (amount < db.config.minPayout) return { ok: false, message: 'Mức rút tối thiểu ' + db.config.minPayout.toLocaleString('vi-VN') + 'đ.' };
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
      post('payout_paid', 'payout-paid:' + p.id, [
        { account: A.transit(), amount: -p.amount },
        { account: A.cashOut(), amount: p.amount }
      ], { memo: 'Đã chuyển khoản cho ' + this.author(p.authorId).penName });
      p.status = 'paid';
      p.paidAt = new Date().toISOString();
      touch();
    },

    /* --- kiểm duyệt --- */
    fileReport(storyId, reason, detail) {
      const me = this.currentUser();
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
      db.audit.push({ at: new Date().toISOString(), action: 'report:' + status, target: r.id, by: db.session.userId });
      touch();
    },
    hideStory(storyId, hidden) {
      const s = this.story(storyId);
      if (!s) return;
      s.visibility = hidden ? 'hidden' : 'published';
      db.audit.push({ at: new Date().toISOString(), action: hidden ? 'hide_story' : 'restore_story', target: storyId, by: db.session.userId });
      touch();
    },
    updateConfig(patch) {
      Object.assign(db.config, patch);
      db.audit.push({ at: new Date().toISOString(), action: 'config', target: JSON.stringify(patch), by: db.session.userId });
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
        platform_revenue: 'Nền tảng · doanh thu', gateway_fee_expense: 'Phí cổng thanh toán',
        payout_in_transit: 'Đang chuyển khoản', cash_in: 'Tiền vào từ cổng', cash_out: 'Tiền ra ngân hàng'
      };
      let who = '';
      if (acc.ownerType === 'user') who = (this.user(acc.ownerId) || {}).name || '';
      if (acc.ownerType === 'author') who = (this.author(acc.ownerId) || {}).penName || '';
      return (names[acc.code] || acc.code) + (who ? ' · ' + who : '');
    }
  };

  /* ---------------- dữ liệu mẫu của sổ cái ---------------- */
  function seedLedger() {
    const rand = mulberry(20261120);
    const readers = db.users.filter((u) => u.role === 'reader');
    const spenders = readers.filter((u) => u.id !== 'u-reader');
    const authors = db.authors.map((a) => a.userId);
    const at = (daysAgo, hour) => {
      const d = new Date();
      d.setDate(d.getDate() - daysAgo);
      d.setHours(hour || 9, Math.floor(rand() * 59), 0, 0);
      return d.toISOString();
    };

    readers.forEach((r, i) => {
      const amount = 200000 + i * 50000;
      const fee = round(amount * db.config.gatewayFee);
      post('topup', 'seed-topup:' + r.id, [
        { account: A.cashIn(), amount: -amount },
        { account: A.wallet(r.id), amount: amount - fee },
        { account: A.gatewayFee(), amount: fee }
      ], { at: at(30 - i, 8), memo: 'Nạp tiền ban đầu (mô phỏng)' });
    });

    const paid = db.chapters.filter((c) => c.price > 0 && c.status === 'published');
    let n = 0;
    for (let d = 13; d >= 0; d--) {
      const perDay = 3 + Math.floor(rand() * 4);
      for (let k = 0; k < perDay; k++) {
        const ch = paid[Math.floor(rand() * paid.length)];
        const reader = spenders[Math.floor(rand() * spenders.length)];
        const price = ch.price;
        const share = db.config.authorShare;
        const story = api.story(ch.storyId);
        const cut = round(price * share);
        const key = 'seed-unlock:' + (++n);
        const when = at(d, 10 + Math.floor(rand() * 11));
        post('chapter_unlock', key, [
          { account: A.wallet(reader.id), amount: -price },
          { account: A.pending(story.authorId), amount: cut },
          { account: A.revenue(), amount: price - cut }
        ], { at: when, memo: 'Mở khoá “' + ch.title + '” — ' + story.title, ref: ch.id, shareRate: share });
        db.unlocks.push({ userId: reader.id, chapterId: ch.id, price, at: when });
      }
    }

    ['a-havu', 'a-moc'].forEach((authorId, i) => {
      post('tip', 'seed-tip:' + authorId, [
        { account: A.wallet('u-3'), amount: -50000 },
        { account: A.pending(authorId), amount: 47500 },
        { account: A.revenue(), amount: 2500 }
      ], { at: at(9 - i, 20), memo: 'Ủng hộ ' + api.author(authorId).penName, shareRate: 0.95 });
      db.tips.push({ id: 'tip-seed-' + i, from: 'u-3', authorId, amount: 50000, message: 'Cảm ơn bạn đã viết.', at: at(9 - i, 20) });
    });

    /* Doanh thu lịch sử để số dư khả dụng đủ mức rút tối thiểu. */
    const older = paid.filter((c) => ['s1', 's2', 's3', 's5', 's7'].includes(c.storyId));
    for (let i = 0; i < 160; i++) {
      const ch = older[Math.floor(rand() * older.length)];
      const reader = spenders[Math.floor(rand() * spenders.length)];
      const story = api.story(ch.storyId);
      const cut = round(ch.price * db.config.authorShare);
      const when = at(14 + Math.floor(rand() * 21), 9 + Math.floor(rand() * 12));
      post('chapter_unlock', 'seed-extra:' + i, [
        { account: A.wallet(reader.id), amount: -ch.price },
        { account: A.pending(story.authorId), amount: cut },
        { account: A.revenue(), amount: ch.price - cut }
      ], { at: when, memo: 'Mở khoá “' + ch.title + '” — ' + story.title, ref: ch.id, shareRate: db.config.authorShare });
      db.unlocks.push({ userId: reader.id, chapterId: ch.id, price: ch.price, at: when });
    }

    /* Tiền của các giao dịch cũ hơn thời gian giữ đã được giải phóng. */
    authors.forEach((authorId) => {
      const profile = api.author(authorId);
      if (!profile || profile.kyc !== 'approved') return;
      const pendingTx = db.ledger.transactions.filter((t) => {
        return t.entries.some((e) => {
          const acc = db.ledger.accounts.find((a) => a.id === e.accountId);
          return acc && acc.code === 'author_pending' && acc.ownerId === authorId;
        }) && Date.parse(t.at) < now() - db.config.holdingDays * day;
      });
      if (!pendingTx.length) return;
      const amount = pendingTx.reduce((s, t) => s + t.entries.reduce((x, e) => {
        const acc = db.ledger.accounts.find((a) => a.id === e.accountId);
        return acc && acc.code === 'author_pending' && acc.ownerId === authorId ? x + e.amount : x;
      }, 0), 0);
      if (amount > 0) {
        post('release', 'seed-release:' + authorId, [
          { account: A.pending(authorId), amount: -amount },
          { account: A.available(authorId), amount: amount }
        ], { at: at(db.config.holdingDays - 1, 2), memo: 'Giải phóng tiền sau thời gian giữ (seed)' });
      }
    });

    /* Một lệnh rút đang chờ để admin duyệt trong bản demo. */
    if (api.available('a-moc') >= db.config.minPayout) {
      post('payout_request', 'seed-payout:a-moc', [
        { account: A.available('a-moc'), amount: -db.config.minPayout },
        { account: A.transit(), amount: db.config.minPayout }
      ], { at: at(1, 16), memo: 'Yêu cầu rút tiền về Techcombank •••• 7734' });
      db.payouts.push({
        id: 'po-seed', authorId: 'a-moc', amount: db.config.minPayout,
        status: 'requested', at: at(1, 16), key: 'seed-payout:a-moc'
      });
    }
  }

  window.Store = api;
})();
