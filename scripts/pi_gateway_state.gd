class_name PiGatewayState
extends RefCounted

## Cầu nối giữa GDScript và Pi SDK chạy ở realm trang của bản export web.
## Đường ưu tiên là JavaScriptBridge.eval: page JS (webapp/pi/pi_shell.js) xếp sự kiện
## vào window.InkBayPi.drain(); máy chủ game gọi eval để lấy hàng đợi và để gọi
## login/checkout. Bản web của Summer đã cắt bỏ eval (mọi lời gọi trả null), nên cầu
## nối dự phòng là hai tệp tin trong user:// — cùng một IndexedDB "/userfs" mà trang
## đọc được: game ghi pi_request.json, trang ghi pi_bridge.json. Ngoài nền tảng web
## không có cả hai nên mọi hàm trả về "không khả dụng" thay vì báo lỗi — giao diện vẫn
## hiển thị hướng dẫn mở bằng Trình duyệt Pi.
## Kinh tế khép kín: tỷ giá 100 INK = 1 Pi nằm ở WalletTypes, ở đây không nhân chia.

const BRIDGE_NAME := "JavaScriptBridge"
const POLL_SECONDS := 0.4
# Hai tệp tin trong user:// là cầu nối thật giữa máy chủ game và bảng Pi bên trang:
# IndexedDB "/userfs" mà Godot mount cho user:// thì pi_shell.js đọc được ngay.
const REQUEST_FILE := "user://pi_request.json"
const SETTLE_FILE := "user://pi_bridge.json"
const ACK_FILE := "user://pi_bridge_ack.json"
const EVENT_NAMES := [
	"pi-ready", "pi-login", "pi-logout", "pi-invite",
	"pi-wallet", "pi-payment-ready", "pi-payment-completed",
	"pi-payment-cancelled", "pi-error", "ui-device-profile"
]

var _bridge: Object = null
var _bridge_checked := false
var _alive := false
var _sdk_ready := false
var _sandbox := false
var _user: Dictionary = {}
var _last_error := ""
var _last_poll_unix := 0.0
var _seen_payments: Dictionary = {}
var _file_channel := false


func web_runtime() -> bool:
	return OS.has_feature("web")


func _bridge_ref() -> Object:
	if _bridge_checked:
		return _bridge
	_bridge_checked = true
	if not web_runtime():
		return null
	if not Engine.has_singleton(BRIDGE_NAME):
		print("[PIBRIDGE] web=1 JavaScriptBridge absent -> kênh tệp tin user://")
		_file_channel = true
		return null
	_bridge = Engine.get_singleton(BRIDGE_NAME)
	var probe: Variant = _bridge.call("eval", "1+1", false)
	if probe == null:
		# Bản web của Summer cắt bỏ JavaScriptBridge.eval: không gọi được JS của trang.
		# Cầu nối thay thế là tệp tin trong user:// (IndexedDB) mà cả hai phía đọc được.
		_file_channel = true
		print("[PIBRIDGE] web=1 eval=stub -> kênh tệp tin user://")
		return _bridge
	print("[PIBRIDGE] web=1 eval=ok")
	return _bridge


## Có thể phát yêu cầu sang trang hay không: eval trực tiếp hoặc tệp tin cầu nối.
func file_channel() -> bool:
	return _file_channel


func post_request(action: String, payload: Dictionary) -> bool:
	var handle := FileAccess.open(REQUEST_FILE, FileAccess.WRITE)
	if handle == null:
		return false
	handle.store_string(JSON.stringify({
		"v": 1,
		"nonce": int(Time.get_unix_time_from_system() * 1000.0),
		"action": action,
		"payload": payload
	}))
	handle.close()
	return true


## Bảng Pi bên trang ghi các sự kiện đã chốt vào tệp tin này; đọc một lần rồi xoá
# để không bao giờ nhập lại cùng một sự kiện.
func drain_settlements() -> Array:
	if not FileAccess.file_exists(SETTLE_FILE):
		return []
	var raw := FileAccess.get_file_as_string(SETTLE_FILE)
	DirAccess.remove_absolute(SETTLE_FILE)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var listed: Variant = (parsed as Dictionary).get("events", [])
	if typeof(listed) != TYPE_ARRAY:
		return []
	var events: Array = []
	var max_seq := 0
	for item in listed:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = item
		var detail: Variant = event.get("detail", {})
		if typeof(detail) != TYPE_DICTIONARY:
			detail = {}
		max_seq = maxi(max_seq, int(event.get("seq", 0)))
		var normalized_event := {
			"name": str(event.get("name", "")),
			"detail": _normalize_detail(detail)
		}
		_apply(normalized_event)
		events.append(normalized_event)
	_ack_seq(max_seq)
	return events


## Báo lại cho trang số thứ tự sự kiện cuối cùng đã tiêu thụ để trang xoá gương.
func _ack_seq(seq: int) -> void:
	if seq <= 0:
		return
	var handle := FileAccess.open(ACK_FILE, FileAccess.WRITE)
	if handle == null:
		return
	handle.store_string(JSON.stringify({"v": 1, "seq": seq}))
	handle.close()


## pi_shell.js đặt tên khoá theo kiểu JS (paymentId); máy chủ game dùng snake_case.
func _normalize_detail(detail: Dictionary) -> Dictionary:
	var out := detail.duplicate(true)
	if out.has("paymentId") and not out.has("payment_id"):
		out["payment_id"] = out["paymentId"]
	if typeof(out.get("amount", 0.0)) != TYPE_FLOAT:
		out["amount"] = float(out.get("amount", 0.0))
	return out


func _js(code: String, fallback: Variant = null) -> Variant:
	var bridge := _bridge_ref()
	if bridge == null:
		return fallback
	var result: Variant = bridge.call("eval", code, false)
	if result == null:
		return fallback
	return result


func _js_text(code: String) -> String:
	var raw: Variant = _js(code, "")
	if typeof(raw) == TYPE_STRING:
		return String(raw)
	return ""


## Kết nối khả dụng nghĩa là realm trang nhận được yêu cầu: ping trực tiếp bằng eval,
## hoặc cầu nối tệp tin user:// khi bản web cắt bỏ JavaScriptBridge.eval.
func available() -> bool:
	return _alive or _file_channel


func runtime_status() -> Dictionary:
	if not web_runtime():
		return {"state": "native", "label": "Cổng Pi chỉ hoạt động trong bản web/Pi Browser.", "sandbox": false, "ready": false}
	var bridge: Object = _bridge_ref()
	if _file_channel:
		return {
			"state": "file",
				"label": "Cổng Pi Testnet chạy qua Pi Browser; INK cộng sau khi Pi Server API xác nhận.",
			"sandbox": _sandbox,
			"ready": true
		}
	if bridge == null:
		return {"state": "no_bridge", "label": "Trình chạy web không có JavaScriptBridge.", "sandbox": false, "ready": false}
	if not _alive:
		return {"state": "silent", "label": "Chưa nghe thấy Pi SDK từ trang…", "sandbox": false, "ready": false}
	if not _sdk_ready:
		return {"state": "loading", "label": "Pi SDK: đang tải…", "sandbox": _sandbox, "ready": false}
	return {
		"state": "ready",
		"label": "Pi SDK: sẵn sàng · " + ("Sandbox" if _sandbox else "Mainnet web"),
		"sandbox": _sandbox,
		"ready": true
	}


func is_sandbox() -> bool:
	return _sandbox


func user() -> Dictionary:
	return _user.duplicate()


func signed_in() -> bool:
	return not str(_user.get("uid", "")).is_empty()


func last_error() -> String:
	return _last_error


func login() -> Dictionary:
	if not available():
		return {"ok": false, "message": runtime_status().label}
	if _alive:
		_js("window.InkBayPi && window.InkBayPi.login();")
	else:
		post_request("login", {})
	return {"ok": true, "message": "Đang mở Pi Login…"}


func logout() -> Dictionary:
	if not available():
		return {"ok": false, "message": runtime_status().label}
	if _alive:
		_js("window.InkBayPi && window.InkBayPi.logout();")
	else:
		post_request("logout", {})
	_user = {}
	return {"ok": true, "message": "Đã huỷ đăng nhập Pi trên phiên này."}


func refresh_wallet() -> Dictionary:
	if not signed_in():
		return {"ok": false, "message": "Hãy đăng nhập Pi trước khi tải số dư."}
	if not available():
		return {"ok": false, "message": runtime_status().label}
	if _alive:
		_js("window.InkBayPi && window.InkBayPi.refreshWallet();")
	elif not post_request("wallet", {}):
		return {"ok": false, "message": "Không ghi được yêu cầu tải ví Pi."}
	return {"ok": true, "message": "Đang tải số dư từ Pi Testnet."}


## reference là mã tham chiếu do game sinh ra (mỗi lần nạp một giá trị) để đối soát
## sự kiện trả về và chống ghi INK hai lần cho cùng một payment_id.
func pay(pi_amount: float, memo: String, reference: String, account_id: String = "") -> Dictionary:
	if not available():
		return {"ok": false, "message": runtime_status().label}
	if _file_channel and not _alive:
		if not post_request("pay", {"amount": pi_amount, "memo": memo, "reference": reference, "account_id": account_id}):
			return {"ok": false, "message": "Không ghi được yêu cầu thanh toán Pi."}
		return {
			"ok": true,
			"reference": reference,
			"message": "Bảng Pi bên trình duyệt đang mở cửa thanh toán — INK cộng vào tài khoản ngay khi ứng dụng nạp lại."
		}
	var payload := JSON.stringify({
		"amount": pi_amount, "memo": memo, "reference": reference, "account_id": account_id
	})
	var raw: Variant = _js("JSON.stringify(window.InkBayPi ? window.InkBayPi.pay(%s) : {ok:false,message:'Pi SDK chưa sẵn sàng.'})" % payload, "")
	var parsed: Variant = JSON.parse_string(raw) if not String(raw).is_empty() else null
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": true, "message": "Đang mở cửa thanh toán Pi…"}
	var out: Dictionary = parsed
	out["reference"] = reference
	return out


func invite_link(code: String) -> String:
	var raw := _js_text("window.InkBayPi ? window.InkBayPi.inviteUrl(%s) : ''" % JSON.stringify(code))
	if not raw.is_empty():
		return raw
	return "https://inkbay.pinet.com/invite/" + code


## Cho phép thử lại một payment_id sau khi lần ghi trước thất bại vì lý do đầu vào.
func release_payment(payment_id: String) -> void:
	_seen_payments.erase(payment_id.strip_edges())


func copy_to_clipboard(text: String) -> void:
	if _file_channel and not _alive:
		post_request("copy", {"text": text})
		return
	_js("window.InkBayPi && window.InkBayPi.copyText(%s);" % JSON.stringify(text))


func open_link(url: String) -> bool:
	if _file_channel and not _alive:
		return post_request("open", {"url": url})
	var raw: Variant = _js("window.InkBayPi && window.InkBayPi.openExternal(%s)" % JSON.stringify(url), false)
	return bool(raw)


## Một vòng poll: xác nhận cầu nối còn sống rồi chuyển hàng đợi sự kiện thành
## mảng {name, detail}. Ngoài web trả về mảng rỗng, không phát sinh lỗi.
func poll() -> Array:
	if _bridge_ref() == null:
		return []
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_poll_unix < POLL_SECONDS - 0.001:
		return []
	_last_poll_unix = now
	if _js_text("window.InkBayPi && window.InkBayPi.ping() ? 'pong' : ''") != "pong":
		_alive = false
		return []
	_alive = true
	_js("window.__inkbayBridgeAlive = true;")
	var raw := _js_text("JSON.stringify(window.InkBayPi ? window.InkBayPi.drain() : [])")
	var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else []
	if typeof(parsed) != TYPE_ARRAY:
		return []
	var events: Array = []
	for item in parsed:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = item
		events.append(event)
		_apply(event)
	return events


func _apply(event: Dictionary) -> void:
	var name := str(event.get("name", ""))
	var detail: Variant = event.get("detail", {})
	var data: Dictionary = detail if typeof(detail) == TYPE_DICTIONARY else {}
	match name:
		"pi-ready":
			_sdk_ready = true
			_sandbox = bool(data.get("sandbox", false))
		"pi-login":
			_sandbox = bool(data.get("sandbox", _sandbox))
			_user = {"uid": str(data.get("uid", "")), "username": str(data.get("username", ""))}
		"pi-logout":
			_user = {}
		"pi-error":
			_last_error = str(data.get("message", ""))
		_:
			pass


## Chỉ cho phép một payment_id được ghi INK một lần, kể cả khi SDK bắn lại sự kiện.
func claim_payment(payment_id: String) -> bool:
	var key := payment_id.strip_edges()
	if key.is_empty():
		return false
	if _seen_payments.has(key):
		return false
	_seen_payments[key] = Time.get_ticks_msec()
	return true


func payment_already_claimed(payment_id: String) -> bool:
	return _seen_payments.has(payment_id.strip_edges())


## Chẩn đoán nhanh để Hồ sơ hiển thị khi người dùng báo không thanh toán được.
func diagnose() -> String:
	var parts: Array = []
	parts.append("web=%s" % web_runtime())
	parts.append("bridge=%s" % (_bridge_ref() != null))
	parts.append("alive=%s" % _alive)
	parts.append("sdk=%s" % _sdk_ready)
	parts.append("sandbox=%s" % _sandbox)
	parts.append("user=%s" % (_user.get("username", "") if signed_in() else "-"))
	return " · ".join(parts)
