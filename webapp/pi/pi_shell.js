(function () {
  'use strict';

  // Trang chủ Pi của ứng dụng. Liên kết mời dùng hostname .pinet.com để mở thẳng
  // trong Trình duyệt Pi; trình duyệt thường sẽ báo nếu chưa có app.
  var PI_SDK_URL = 'https://sdk.minepi.com/pi-sdk.js';
  var SCOPES = ['username', 'payments'];
  var INVITE_HOST = 'https://inkbay.pinet.com';
  var USER_KEY = 'inkbay_pi_user';
  var CONFIG = window.INKBAY_PI_CONFIG || {};
  var API_BASE = String(CONFIG.apiBaseUrl || '/api/pi').replace(/\/$/, '');
  var PI_SANDBOX = CONFIG.sandbox !== false;
  var state = {
    sdkReady: false, sandbox: PI_SANDBOX, user: null, accessToken: '',
    pending: false, paymentInFlight: false
  };
  var queue = [];
  var paymentsById = {};
  var pendingByReference = {};
  var incompletePayment = null;

  // ------------------------------------------------------------ cầu nối tệp tin
  // Bản web của Summer cắt bỏ JavaScriptBridge.eval nên GDScript không gọi được JS
  // của trang. Cầu nối thật là IndexedDB mà Godot mount cho user:// ("/userfs",
  // store FILE_DATA, bản ghi {timestamp, mode, contents}):
  //   game ghi pi_request.json       → trang đọc rồi chạy Pi SDK;
  //   trang ghi pi_bridge.json       → game nhập sự kiện theo chu kỳ;
  //   game ghi pi_bridge_ack.json    → trang biết sự kiện nào đã tiêu thụ.
  var FS_DB = '/userfs';
  var FS_VERSION = 21;
  var FS_STORE = 'FILE_DATA';
  var REQ_FILE = 'pi_request.json';
  var BRIDGE_FILE = 'pi_bridge.json';
  var ACK_FILE = 'pi_bridge_ack.json';
  var MIRROR_KEY = 'inkbay_pi_bridge_events';
  var DIR_KEY = 'inkbay_userfs_dir';
  var NONCE_KEY = 'inkbay_pi_seen_nonce';
  var BRIDGED = {
    'pi-ready': 1, 'pi-login': 1, 'pi-logout': 1, 'pi-invite': 1,
    'pi-wallet': 1,
    'pi-payment-ready': 1, 'pi-payment-completed': 1, 'pi-payment-cancelled': 1, 'pi-error': 1,
    'ui-device-profile': 1
  };
  var RELOAD_ON = { 'pi-payment-completed': 1 };
  var userDir = '';
  var fsDb = null;
  var lastNonce = Number(sessionStorage.getItem(NONCE_KEY) || 0);
  var reloadArmed = false;
  var lastDeviceProfile = '';

  function mirror() {
    try { return JSON.parse(localStorage.getItem(MIRROR_KEY) || '[]') || []; } catch (e) { return []; }
  }

  function apiRequest(path, token, body) {
    if (!token) return Promise.reject(new Error('Hãy đăng nhập lại bằng Pi trước khi tiếp tục.'));
    return fetch(API_BASE + path, {
      method: body === undefined ? 'GET' : 'POST',
      headers: {
        Authorization: 'Bearer ' + token,
        Accept: 'application/json',
        ...(body === undefined ? {} : { 'Content-Type': 'application/json' })
      },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
      redirect: 'error'
    }).then(function (response) {
      return response.json().catch(function () { return {}; }).then(function (data) {
        if (!response.ok) throw new Error(String(data.error || 'Backend Pi từ chối yêu cầu.'));
        return data;
      });
    });
  }

  function paymentRecord(payment) {
    var metadata = payment && payment.metadata && typeof payment.metadata === 'object'
      ? payment.metadata : {};
    return {
      paymentId: String((payment && (payment.identifier || payment.paymentId)) || ''),
      amount: Number((payment && payment.amount) || 0),
      memo: String((payment && payment.memo) || ''),
      reference: String(metadata.reference || ''),
      accountId: String(metadata.account_id || '')
    };
  }

  function reportPaymentError(record, where, error) {
    var message = String((error && error.message) || error || 'Không thể xác minh giao dịch với Pi.');
    setStatus(message);
    push('pi-error', {
      where: where,
      reference: record ? record.reference : '',
      message: message
    });
  }

  function emitPaymentReady(record, paymentId, verified) {
    record.paymentId = paymentId;
    record.uid = String(verified.uid || '');
    paymentsById[paymentId] = record;
    push('pi-payment-ready', {
      paymentId: paymentId,
      amount: Number(verified.amount),
      reference: record.reference,
      memo: record.memo,
      uid: record.uid,
      account_id: record.accountId
    });
  }

  function completePayment(record, paymentId, txid) {
    if (record.completionPromise) return record.completionPromise;
    record.completionPromise = apiRequest('/payments/complete', state.accessToken, {
      paymentId: paymentId,
      txid: txid
    }).then(function (receipt) {
      if (!receipt.server_verified || receipt.uid !== state.user.uid || receipt.payment_id !== paymentId) {
        throw new Error('Backend trả về xác nhận Pi không khớp tài khoản hoặc giao dịch.');
      }
      state.paymentInFlight = false;
      delete paymentsById[paymentId];
      delete pendingByReference[record.reference];
      push('pi-payment-completed', {
        paymentId: paymentId,
        amount: Number(receipt.pi_amount),
        pi_amount: Number(receipt.pi_amount),
        ink_amount: Number(receipt.ink_amount),
        balance_ink: Number(receipt.balance_ink),
        reference: String(receipt.reference || record.reference),
        uid: String(receipt.uid),
        account_id: record.accountId,
        txid: txid,
        confirmation: String(receipt.confirmation || ''),
        sandbox: Boolean(receipt.sandbox),
        server_verified: true
      });
      refreshWallet().catch(function () {});
      setStatus('Pi Testnet đã xác nhận thanh toán. INK được ghi cho tài khoản của bạn.');
      return receipt;
    }).catch(function (error) {
      reportPaymentError(record, 'complete', error);
      throw error;
    }).finally(function () {
      record.completionPromise = null;
    });
    return record.completionPromise;
  }

  function refreshWallet() {
    if (!state.user || !state.accessToken) {
      return Promise.reject(new Error('Hãy đăng nhập lại bằng Pi để tải số dư.'));
    }
    return apiRequest('/wallet', state.accessToken).then(function (wallet) {
      if (!wallet.ok || wallet.uid !== state.user.uid || wallet.sandbox !== true
          || !Number.isFinite(Number(wallet.balance_ink)) || !Array.isArray(wallet.deposits)) {
        throw new Error('Pi backend trả về ví Testnet không hợp lệ.');
      }
      wallet.server_verified = true;
      push('pi-wallet', wallet);
      setStatus('Đã tải số dư INK từ Pi Testnet.');
      return wallet;
    }).catch(function (error) {
      var message = String((error && error.message) || error || 'Không thể tải ví Pi Testnet.');
      push('pi-error', { where: 'wallet', message: message });
      setStatus(message);
      throw error;
    });
  }

  function approvePayment(record, paymentId) {
    if (record.approvalPromise) return record.approvalPromise;
    record.approvalPromise = apiRequest('/payments/approve', state.accessToken, {
      paymentId: paymentId,
      amount: record.amount,
      reference: record.reference
    }).then(function (verified) {
      if (!verified.ok || verified.uid !== state.user.uid || verified.payment_id !== paymentId) {
        throw new Error('Backend không xác nhận giao dịch thuộc tài khoản Pi hiện tại.');
      }
      emitPaymentReady(record, paymentId, verified);
      return verified;
    }).catch(function (error) {
      reportPaymentError(record, 'approve', error);
      throw error;
    }).finally(function () {
      record.approvalPromise = null;
    });
    return record.approvalPromise;
  }

  function onIncompletePaymentFound(payment) {
    if (!state.accessToken) {
      incompletePayment = payment;
      return Promise.resolve();
    }
    var record = paymentRecord(payment);
    if (!record.paymentId || !record.reference || !(record.amount > 0)) {
      return Promise.reject(new Error('Giao dịch Pi chưa hoàn tất thiếu thông tin đối soát.'));
    }
    return approvePayment(record, record.paymentId).then(function () {
      var transaction = payment && payment.transaction;
      var txid = transaction && String(transaction.txid || '');
      if (txid) return completePayment(record, record.paymentId, txid);
      setStatus('Có giao dịch Pi đang chờ. Hãy hoàn tất giao dịch này trước khi tạo lượt nạp khác.');
      return null;
    }).catch(function (error) {
      reportPaymentError(record, 'incomplete-payment', error);
      return null;
    });
  }

  function saveMirror(list) {
    try { localStorage.setItem(MIRROR_KEY, JSON.stringify(list.slice(-64))); } catch (e) {}
  }

  function snake(detail) {
    var out = {};
    for (var key in detail) {
      if (key === 'paymentId') out.payment_id = detail[key];
      else out[key] = detail[key];
    }
    return out;
  }

  function record(name, detail) {
    var payload = snake(detail);
    if (name === 'pi-error' && !String(payload.reference || '')) return;
    var list = mirror();
    var seq = 0;
    for (var i = 0; i < list.length; i++) seq = Math.max(seq, Number(list[i].seq || 0));
    list.push({ seq: seq + 1, name: name, at: Date.now(), detail: payload });
    saveMirror(list);
    if (RELOAD_ON[name] && String(payload.payment_id || payload.uid || 'x') !== '') reloadArmed = true;
    flushBridge();
  }

  function openFs() {
    if (fsDb) return Promise.resolve(fsDb);
    return new Promise(function (resolve, reject) {
      var req;
      try { req = indexedDB.open(FS_DB, FS_VERSION); } catch (e) { reject(e); return; }
      req.onupgradeneeded = function (ev) {
        var db = ev.target.result;
        var store = db.objectStoreNames.contains(FS_STORE)
          ? ev.target.transaction.objectStore(FS_STORE)
          : db.createObjectStore(FS_STORE);
        if (!store.indexNames.contains('timestamp')) {
          store.createIndex('timestamp', 'timestamp', { unique: false });
        }
      };
      req.onsuccess = function () {
        fsDb = req.result;
        fsDb.onclose = function () { fsDb = null; };
        resolve(fsDb);
      };
      req.onerror = function () { reject(req.error); };
    });
  }

  // Thư mục người dùng thật là /userfs/<tên ứng dụng>/ — đọc từ khoá đã có trong db
  // thay vì đoán, rồi ghi nhớ lại cho các lần sau.
  function findDir(db) {
    if (userDir) return Promise.resolve(userDir);
    return new Promise(function (resolve) {
      var req = db.transaction([FS_STORE], 'readonly').objectStore(FS_STORE).getAllKeys();
      req.onsuccess = function () {
        var keys = req.result || [];
        for (var i = 0; i < keys.length; i++) {
          var m = String(keys[i]).match(/^(\/userfs\/[^/]+\/)/);
          if (m) {
            userDir = m[1];
            try { localStorage.setItem(DIR_KEY, userDir); } catch (e) {}
            resolve(userDir);
            return;
          }
        }
        resolve('');
      };
      req.onerror = function () { resolve(''); };
    });
  }

  function readFs(db, name) {
    return findDir(db).then(function (dir) {
      if (!dir) return null;
      return new Promise(function (resolve) {
        var req = db.transaction([FS_STORE], 'readonly').objectStore(FS_STORE).get(dir + name);
        req.onsuccess = function () {
          var rec = req.result;
          resolve(rec && rec.contents ? new TextDecoder().decode(rec.contents) : null);
        };
        req.onerror = function () { resolve(null); };
      });
    });
  }

  function writeFs(db, name, text) {
    return findDir(db).then(function (dir) {
      if (!dir) return false;
      return new Promise(function (resolve) {
        var rec = { timestamp: new Date(), mode: 33188, contents: new TextEncoder().encode(text) };
        var tx = db.transaction([FS_STORE], 'readwrite');
        tx.objectStore(FS_STORE).put(rec, dir + name);
        tx.oncomplete = function () { resolve(true); };
        tx.onerror = function () { resolve(false); };
      });
    });
  }

  function flushBridge() {
    var list = mirror();
    if (!list.length) return Promise.resolve(false);
    return openFs().then(function (db) {
      return writeFs(db, BRIDGE_FILE, JSON.stringify({ v: 1, events: list }));
    }).then(function (ok) {
      if (ok && reloadArmed) {
        reloadArmed = false;
        setStatus('Đã nhận xác nhận Pi — ứng dụng sẽ nạp lại để cộng INK…');
        setTimeout(function () { location.reload(); }, 1400);
      }
      return ok;
    }).catch(function () { return false; });
  }

  function applyAck(db) {
    return readFs(db, ACK_FILE).then(function (text) {
      if (!text) return;
      var ack;
      try { ack = JSON.parse(text); } catch (e) { return; }
      var seq = Number(ack.seq || 0);
      if (!seq) return;
      var kept = mirror().filter(function (ev) { return Number(ev.seq || 0) > seq; });
      if (kept.length !== mirror().length) saveMirror(kept);
    });
  }

  function handleRequest(text) {
    if (!text) return;
    var req;
    try { req = JSON.parse(text); } catch (e) { return; }
    var nonce = Number(req.nonce || 0);
    if (!nonce || nonce <= lastNonce) return;
    lastNonce = nonce;
    try { sessionStorage.setItem(NONCE_KEY, String(nonce)); } catch (e) {}
    var p = req.payload || {};
    showPanel('Ứng dụng vừa gửi yêu cầu: ' + String(req.action));
    if (req.action === 'login') login();
    else if (req.action === 'logout') logout();
    else if (req.action === 'wallet') refreshWallet().catch(function () {});
    else if (req.action === 'copy') copyText(String(p.text || ''));
    else if (req.action === 'open') openExternal(String(p.url || ''));
    else if (req.action === 'pay') pay({ amount: p.amount, memo: p.memo, reference: p.reference, account_id: p.account_id });
  }

  function pollFs() {
    openFs().then(function (db) {
      return findDir(db).then(function (dir) {
        if (!dir) return null;
        return applyAck(db).then(function () { return readFs(db, REQ_FILE); }).then(handleRequest);
      });
    }).catch(function () {});
  }

  function push(name, detail) {
    queue.push({ name: name, at: Date.now(), detail: detail || {} });
    if (queue.length > 64) queue.shift();
    if (BRIDGED[name]) record(name, detail || {});
  }

  function deviceProfileDetail() {
    var ua = String(navigator.userAgent || '');
    var hostname = String(window.location.hostname || '');
    var coarsePointer = !!(window.matchMedia && window.matchMedia('(pointer: coarse)').matches);
    return {
      mobile_user_agent: /Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini|Mobile/i.test(ua),
      pi_browser: /PiBrowser|Pi Browser/i.test(ua) || /\.pinet\.com$/i.test(hostname),
      coarse_pointer: coarsePointer,
      touch_available: ('ontouchstart' in window) || Number(navigator.maxTouchPoints || 0) > 0
    };
  }

  function publishDeviceProfile() {
    var detail = deviceProfileDetail();
    var signature = JSON.stringify(detail);
    if (signature === lastDeviceProfile) return;
    lastDeviceProfile = signature;
    push('ui-device-profile', detail);
  }

  function watchPointerProfile(query) {
    if (!window.matchMedia) return;
    var media = window.matchMedia(query);
    if (media.addEventListener) media.addEventListener('change', publishDeviceProfile);
    else if (media.addListener) media.addListener(publishDeviceProfile);
  }

  function setStatus(text) {
    var el = document.getElementById('inkbay-pi-status');
    if (el) el.textContent = text;
  }

  function showPanel(reason) {
    var panel = document.getElementById('inkbay-pi-panel');
    if (panel) panel.style.display = 'none';
    if (reason) setStatus(reason);
  }

  function loadSdk() {
    if (window.Pi) return Promise.resolve();
    return new Promise(function (resolve, reject) {
      var s = document.createElement('script');
      s.id = 'pi-sdk-script';
      s.src = PI_SDK_URL;
      s.onload = resolve;
      s.onerror = function () { reject(new Error('Pi SDK load failed')); };
      document.head.appendChild(s);
    });
  }

  function readSavedUser() {
    try {
      var saved = JSON.parse(sessionStorage.getItem(USER_KEY) || 'null');
      if (saved && saved.uid) state.user = saved;
    } catch (e) {}
  }

  function saveUser() {
    try {
      if (state.user) sessionStorage.setItem(USER_KEY, JSON.stringify(state.user));
      else sessionStorage.removeItem(USER_KEY);
    } catch (e) {}
  }

  function renderSignedIn() {
    setStatus('Đã đăng nhập Pi: ' + (state.user.username || state.user.uid));
    var btn = document.getElementById('inkbay-pi-login');
    if (btn) btn.disabled = true;
  }

  function login() {
    if (!state.sdkReady) { showPanel('Pi SDK chưa sẵn sàng, thử lại sau giây lát.'); return; }
    if (state.pending) return;
    state.pending = true;
    setStatus('Đang mở Pi Login…');
    Pi.authenticate(SCOPES, onIncompletePaymentFound).then(function (r) {
      var accessToken = String((r && r.accessToken) || '');
      var sdkUser = (r && r.user) || {};
      if (!accessToken) throw new Error('Pi Login không trả access token hợp lệ.');
      return apiRequest('/auth', accessToken, {}).then(function (verified) {
        if (!verified.uid || verified.uid !== String(sdkUser.uid || '')) {
          throw new Error('Pi Server API không xác nhận được danh tính từ Pi Login.');
        }
        state.user = { uid: verified.uid, username: String(verified.username || sdkUser.username || '') };
        state.accessToken = accessToken;
        saveUser();
        renderSignedIn();
        push('pi-login', { uid: state.user.uid, username: state.user.username, sandbox: PI_SANDBOX });
        refreshWallet().catch(function () {});
        if (incompletePayment) {
          var pending = incompletePayment;
          incompletePayment = null;
          onIncompletePaymentFound(pending);
        }
      });
    }).catch(function (e) {
      var msg = String((e && (e.message || e.type)) || e);
      setStatus('Pi Login lỗi: ' + msg);
      push('pi-error', { where: 'login', message: msg });
    }).finally(function () {
      state.pending = false;
    });
  }

  function logout() {
    state.user = null;
    state.accessToken = '';
    saveUser();
    setStatus('Đã huỷ đăng nhập Pi trên phiên này.');
    var btn = document.getElementById('inkbay-pi-login');
    if (btn) btn.disabled = false;
    push('pi-logout', {});
  }

  // Thanh toán U2A trên Pi Testnet: chỉ phát sự kiện ghi INK sau server completion.
  // opts = { amount, memo, reference, account_id }
  function pay(opts) {
    opts = opts || {};
    var amount = Number(opts.amount || 0);
    if (!state.sdkReady || !window.Pi) {
      push('pi-error', { where: 'pay', message: 'Pi SDK chưa sẵn sàng.' });
      return { ok: false, message: 'Pi SDK chưa sẵn sàng.' };
    }
    if (!state.user || !state.accessToken) {
      return { ok: false, message: 'Hãy đăng nhập lại bằng Pi trước khi nạp.' };
    }
    if (!(amount > 0)) {
      push('pi-error', { where: 'pay', message: 'Số Pi phải lớn hơn 0.' });
      return { ok: false, message: 'Số Pi phải lớn hơn 0.' };
    }
    if (state.paymentInFlight) return { ok: false, message: 'Đang có một giao dịch chờ xác nhận.' };
    state.paymentInFlight = true;
    var record = {
      amount: amount,
      memo: String(opts.memo || ''),
      reference: String(opts.reference || ''),
      accountId: String(opts.account_id || ''),
      paymentId: '',
      approvalPromise: null,
      completionPromise: null
    };
    pendingByReference[record.reference] = record;
    var handlers = {
      onReadyForServerApproval: function (paymentId) {
        record.paymentId = String(paymentId || '');
        approvePayment(record, record.paymentId).catch(function () {});
      },
      onReadyForServerCompletion: function (paymentId, txid) {
        record.paymentId = String(paymentId || record.paymentId);
        completePayment(record, record.paymentId, String(txid || '')).catch(function () {});
      },
      onCancel: function (paymentId) {
        state.paymentInFlight = false;
        var id = String(paymentId || record.paymentId);
        delete paymentsById[id];
        delete pendingByReference[record.reference];
        push('pi-payment-cancelled', {
          paymentId: id, reference: record.reference, account_id: record.accountId
        });
      },
      onError: function (error, payment) {
        state.paymentInFlight = false;
        var id = String((payment && payment.identifier) || record.paymentId);
        delete paymentsById[id];
        delete pendingByReference[record.reference];
        reportPaymentError(record, 'pay', error);
      }
    };
    try {
      Pi.createPayment({
        amount: amount,
        memo: record.memo,
        metadata: { reference: record.reference, account_id: record.accountId, app: 'inkbay' }
      }, handlers);
    } catch (e) {
      state.paymentInFlight = false;
      delete pendingByReference[record.reference];
      reportPaymentError(record, 'pay', e);
      return { ok: false, message: String((e && e.message) || e) };
    }
    return { ok: true, message: 'Đang mở cửa thanh toán Pi…' };
  }

  function inviteCodeFromUrl() {
    var m = (location.search || '').match(/[?&](?:ref|invite|invite_code)=([A-Za-z0-9_-]{3,32})/);
    if (m) return m[1];
    var p = (location.pathname || '').match(/\/invite\/([A-Za-z0-9_-]{3,32})/);
    if (p) return p[1];
    var h = (location.hash || '').match(/invite\/?([A-Za-z0-9_-]{3,32})/);
    return h ? h[1] : '';
  }

  function inviteUrl(code) {
    return INVITE_HOST + '/invite/' + String(code || '').replace(/[^A-Za-z0-9_-]/g, '');
  }

  function copyText(text) {
    var value = String(text || '');
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(value).then(function () { return true; }).catch(function () { return legacyCopy(value); });
    }
    return Promise.resolve(legacyCopy(value));
  }

  function legacyCopy(value) {
    try {
      var ta = document.createElement('textarea');
      ta.value = value;
      ta.style.cssText = 'position:fixed;left:-9999px;top:0';
      document.body.appendChild(ta);
      ta.select();
      var ok = document.execCommand('copy');
      document.body.removeChild(ta);
      return ok;
    } catch (e) { return false; }
  }

  function openExternal(url) {
    try {
      window.open(String(url), '_blank');
      return true;
    } catch (e) { return false; }
  }

  function buildPanel() {
    var panel = document.getElementById('inkbay-pi-panel');
    if (panel) panel.remove();
  }

  function boot() {
    buildPanel();
    readSavedUser();
    setInterval(pollFs, 700);
    pollFs();
    publishDeviceProfile();
    window.addEventListener('resize', publishDeviceProfile);
    window.addEventListener('orientationchange', publishDeviceProfile);
    watchPointerProfile('(pointer: coarse)');
    watchPointerProfile('(pointer: fine)');
    var invite = inviteCodeFromUrl();
    if (invite) push('pi-invite', { code: invite });
    loadSdk().then(function () {
      state.sandbox = PI_SANDBOX;
      Pi.init({ version: '2.0', sandbox: PI_SANDBOX });
      state.sdkReady = true;
      setStatus(state.user ? 'Pi: Sandbox' : 'Pi SDK: sẵn sàng · ' + (state.sandbox ? 'Sandbox' : 'Web'));
      if (state.user) renderSignedIn();
      push('pi-ready', { sandbox: state.sandbox, invite: invite, username: state.user ? state.user.username : '' });
      // Nếu GDScript không kết nối được realm trang, hiện bảng nổi để người dùng vẫn login được.
      setTimeout(function () {
        if (!window.__inkbayBridgeAlive) showPanel('Pi SDK: sẵn sàng · ' + (state.sandbox ? 'Sandbox' : 'Web'));
      }, 4000);
    }).catch(function () {
      setStatus('Không tải được Pi SDK (mạng/CSP).');
      showPanel();
      push('pi-error', { where: 'sdk', message: 'Không tải được Pi SDK.' });
    });
  }

  window.InkBayPi = {
    login: login,
    authenticate: login,
    logout: logout,
    pay: pay,
    refreshWallet: refreshWallet,
    inviteUrl: inviteUrl,
    inviteCodeFromUrl: inviteCodeFromUrl,
    copyText: copyText,
    openExternal: openExternal,
    getUser: function () { return state.user; },
    isSandbox: function () { return state.sandbox; },
    isReady: function () { return state.sdkReady; },
    isPaymentInFlight: function () { return state.paymentInFlight; },
    drain: function () { var out = queue.slice(); queue.length = 0; return out; },
    ping: function () { return true; },
    // Máy đo cục bộ: thư mục user://, hàng đợi chờ giao game, số yêu cầu đã xử lý.
    bridge: function () { return { dir: userDir, events: mirror(), armed: reloadArmed, nonce: lastNonce }; },
    flush: function () { return flushBridge(); },
    writeBridge: function (name, detail) { record(name, detail || {}); return true; }
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
