extends RefCounted

## Smoke test cho cổng "Nạp INK bằng Pi": đúng cơ chế đã thiết kế, không in INK ảo.
## - tỷ giá cố định 100 INK = 1 Pi, mức nạp tối thiểu 0,10 Pi;
## - chỉ ghi INK khi có payment_id, và một payment_id chỉ ghi đúng một lần;
## - Pi người dùng trả vào quỹ đối ứng reserve_pi, INK vào đúng available_leaf
##   của tài khoản đang đăng nhập; INK khóa và các quỹ khác không đổi;
## - bản ghi DP- xuất hiện trong Lịch sử Nạp & Rút với đủ số Pi/INK/trạng thái;
## - PiGatewayState chặn ghi đúp bằng claim_payment.
## Ví dùng trong bộ nhớ; chỉ nhóm cầu nối tệp tin đụng tới user:// và tự xoá sạch.


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_validation(out)
	_check_credit(out)
	_check_idempotency(out)
	_check_history(out)
	_check_gateway(out)
	_check_server_wallet_authority(out)
	_check_file_channel(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _build() -> InMemoryWallet:
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(null)
	return wallet


func _check_validation(out: Dictionary) -> void:
	var wallet := _build()
	_check(out, "deposit_rate_locked", is_equal_approx(WalletTypes.RATE_INK_PER_PI, 100.0))
	_check(out, "deposit_min_is_tenth_pi", is_equal_approx(WalletTypes.DEPOSIT_MIN_PI, 0.1))
	_check(out, "reject_zero", not wallet.validate_pi_deposit(0.0).is_empty())
	_check(out, "reject_negative", not wallet.validate_pi_deposit(-2.0).is_empty())
	_check(out, "reject_below_min", not wallet.validate_pi_deposit(0.05).is_empty())
	_check(out, "min_message_names_amount", wallet.validate_pi_deposit(0.05).contains("0,10 Pi"), wallet.validate_pi_deposit(0.05))
	_check(out, "accept_minimum", wallet.validate_pi_deposit(0.1).is_empty())
	_check(out, "accept_large", wallet.validate_pi_deposit(500.0).is_empty())
	var zero: Dictionary = wallet.record_pi_deposit(0.0, "PAY-ZERO")
	_check(out, "zero_not_recorded", not bool(zero.get("ok", true)), JSON.stringify(zero))
	var tiny: Dictionary = wallet.record_pi_deposit(0.02, "PAY-TINY")
	_check(out, "tiny_not_recorded", not bool(tiny.get("ok", true)))
	_check(out, "rejected_leave_balance", is_equal_approx(wallet.available_leaf, 0.0))
	_check(out, "rejected_leave_reserve", is_equal_approx(wallet.reserve_pi, 0.0))
	_check(out, "rejected_leave_ledger", wallet.find_pi_deposit("PAY-ZERO").is_empty())


func _check_credit(out: Dictionary) -> void:
	var wallet := _build()
	wallet.available_leaf = 1000.0
	wallet.locked_leaf = 2500.0
	var ink_before := wallet.ink_on_hand()
	_check(out, "quote_half_pi_is_50_ink", is_equal_approx(WalletWithdrawalEngine.round_ink(0.5 * WalletTypes.RATE_INK_PER_PI), 50.0))
	var result: Dictionary = wallet.record_pi_deposit(0.5, "PAY-HALF", "InkBay nạp INK · R-1")
	_check(out, "half_ok", bool(result.get("ok", false)), str(result.get("message", "")))
	_check(out, "half_ink_50", is_equal_approx(float(result.get("ink", 0.0)), 50.0))
	_check(out, "half_available_plus_50", is_equal_approx(wallet.available_leaf, 1050.0), str(wallet.available_leaf))
	_check(out, "half_reserve_plus_05", is_equal_approx(wallet.reserve_pi, 0.5), str(wallet.reserve_pi))
	_check(out, "half_locked_untouched", is_equal_approx(wallet.locked_leaf, 2500.0))
	_check(out, "half_no_extra_mint", is_equal_approx(wallet.ink_on_hand(), ink_before + 50.0), "%f/%f" % [wallet.ink_on_hand(), ink_before])
	var entry: Dictionary = result.get("entry", {})
	_check(out, "entry_type", str(entry.get("type", "")) == WalletTypes.TYPE_PI_DEPOSIT)
	_check(out, "entry_id_dp", str(entry.get("id", "")).begins_with("DP"), str(entry.get("id", "")))
	_check(out, "entry_change_ink", is_equal_approx(float(entry.get("change", 0.0)), 50.0))
	_check(out, "entry_unit_ink", str(entry.get("unit", "")) == "INK")
	_check(out, "entry_completed", str(entry.get("status", "")) == WalletWithdrawalEngine.STATUS_COMPLETED, str(entry.get("status", "")))
	_check(out, "entry_pending_flag_off", not bool(entry.get("pending", false)))
	_check(out, "entry_pi_paid", is_equal_approx(float(entry.get("pi_paid", 0.0)), 0.5))
	_check(out, "entry_payment_id", str(entry.get("payment_id", "")) == "PAY-HALF")
	_check(out, "entry_confirmation_sandbox", str(entry.get("confirmation", "")) == WalletTypes.CONFIRM_SANDBOX)
	_check(out, "entry_memo", str(entry.get("memo", "")) == "InkBay nạp INK · R-1")
	_check(out, "entry_label_both_currencies", str(entry.get("label", "")).contains("0,50 Pi") and str(entry.get("label", "")).contains("50 INK"), str(entry.get("label", "")))
	_check(out, "found_by_payment_id", str(wallet.find_pi_deposit("PAY-HALF").get("id", "")) == str(entry.get("id", "")))
	_check(out, "unknown_payment_not_found", wallet.find_pi_deposit("PAY-NOPE").is_empty())
	_check(out, "empty_payment_id_rejected", not bool(wallet.record_pi_deposit(2.0, "").get("ok", true)))
	_check(out, "blank_payment_id_rejected", not bool(wallet.record_pi_deposit(2.0, "   ").get("ok", true)))
	_check(out, "blank_payment_no_credit", is_equal_approx(wallet.available_leaf, 1050.0))
	# Xác nhận từ server: vẫn ghi, nhưng diễn giải không còn nhãn Sandbox.
	var server: Dictionary = wallet.record_pi_deposit(1.0, "PAY-SRV", "", WalletTypes.CONFIRM_SERVER)
	_check(out, "server_confirmation_ok", bool(server.get("ok", false)))
	_check(out, "server_confirmation_stored", str(server.get("entry", {}).get("confirmation", "")) == WalletTypes.CONFIRM_SERVER)
	_check(out, "server_detail_drops_sandbox_note", not str(server.get("entry", {}).get("detail", "")).contains("Sandbox"))
	_check(out, "server_available_plus_100", is_equal_approx(wallet.available_leaf, 1150.0), str(wallet.available_leaf))
	_check(out, "server_reserve_total_15", is_equal_approx(wallet.reserve_pi, 1.5), str(wallet.reserve_pi))
	var testnet: Dictionary = wallet.record_pi_deposit(0.1, "PAY-TESTNET", "", WalletTypes.CONFIRM_TESTNET)
	_check(out, "testnet_confirmation_ok", bool(testnet.get("ok", false)))
	_check(out, "testnet_confirmation_stored", str(testnet.get("entry", {}).get("confirmation", "")) == WalletTypes.CONFIRM_TESTNET)
	_check(out, "testnet_server_note", str(testnet.get("entry", {}).get("detail", "")).contains("Pi Server API"))
	_check(out, "testnet_available_plus_10", is_equal_approx(wallet.available_leaf, 1160.0), str(wallet.available_leaf))


func _check_idempotency(out: Dictionary) -> void:
	var wallet := _build()
	wallet.available_leaf = 300.0
	var first: Dictionary = wallet.record_pi_deposit(2.0, "PAY-DUP")
	_check(out, "first_recorded", bool(first.get("ok", false)) and not bool(first.get("duplicate", false)))
	_check(out, "first_balance_500", is_equal_approx(wallet.available_leaf, 500.0))
	var again: Dictionary = wallet.record_pi_deposit(2.0, "PAY-DUP")
	_check(out, "replay_ok", bool(again.get("ok", false)))
	_check(out, "replay_flagged", bool(again.get("duplicate", false)), JSON.stringify(again))
	_check(out, "replay_no_second_credit", is_equal_approx(wallet.available_leaf, 500.0), str(wallet.available_leaf))
	_check(out, "replay_reserve_single", is_equal_approx(wallet.reserve_pi, 2.0), str(wallet.reserve_pi))
	_check(out, "replay_same_entry", str(again.get("entry", {}).get("id", "")) == str(first.get("entry", {}).get("id", "")))
	var entries: Array = wallet.funding_entries(WalletWithdrawalEngine.FILTER_DEPOSIT)
	_check(out, "replay_one_ledger_row", entries.size() == 1, str(entries.size()))
	# SDK bắn lại cả hai sự kiện approved + completed cho cùng payment_id.
	var gateway := PiGatewayState.new()
	_check(out, "gateway_first_claim", gateway.claim_payment("PAY-DUP"))
	_check(out, "gateway_second_claim_blocked", not gateway.claim_payment("PAY-DUP"))
	_check(out, "gateway_marks_seen", gateway.payment_already_claimed("PAY-DUP"))
	gateway.release_payment("PAY-DUP")
	_check(out, "gateway_release_reclaims", gateway.claim_payment("PAY-DUP"))
	_check(out, "gateway_empty_id_never_claimed", not gateway.claim_payment(""))
	# Hai payment_id khác nhau là hai lượt nạp thật → cả hai được ghi.
	var second: Dictionary = wallet.record_pi_deposit(0.5, "PAY-OTHER")
	_check(out, "distinct_payment_recorded", bool(second.get("ok", false)) and not bool(second.get("duplicate", false)))
	_check(out, "distinct_credits_50", is_equal_approx(wallet.available_leaf, 550.0), str(wallet.available_leaf))


func _check_history(out: Dictionary) -> void:
	var wallet := _build()
	wallet.record_pi_deposit(0.5, "PAY-H1")
	wallet.record_pi_deposit(1.25, "PAY-H2")
	var deposits: Array = wallet.funding_entries(WalletWithdrawalEngine.FILTER_DEPOSIT)
	_check(out, "history_two_deposits", deposits.size() == 2, str(deposits.size()))
	_check(out, "history_excludes_withdrawals", WalletWithdrawalEngine.funding_entries(deposits, WalletWithdrawalEngine.FILTER_WITHDRAW).is_empty())
	var newest: Dictionary = deposits[0] if deposits.size() > 0 else {}
	_check(out, "newest_first", str(newest.get("payment_id", "")) == "PAY-H2", str(newest.get("payment_id", "")))
	var summary := WalletWithdrawalEngine.amount_summary(newest)
	_check(out, "summary_shows_ink", summary.contains("125 INK"), summary)
	_check(out, "summary_shows_pi", summary.contains("1,25 Pi"), summary)
	_check(out, "is_deposit_true", WalletWithdrawalEngine.is_deposit(newest))
	_check(out, "is_withdrawal_false", not WalletWithdrawalEngine.is_withdrawal(newest))
	_check(out, "type_label_nap_ink", WalletWithdrawalEngine.type_label(newest) == "Nạp INK", WalletWithdrawalEngine.type_label(newest))
	_check(out, "deposited_pi_row", is_equal_approx(WalletWithdrawalEngine.deposited_pi(newest), 1.25))
	_check(out, "deposited_pi_total", is_equal_approx(_pi_total(deposits), 1.75), str(_pi_total(deposits)))
	_check(out, "history_only_deposits", _only_deposit_types(deposits))


func _check_gateway(out: Dictionary) -> void:
	var gateway := PiGatewayState.new()
	_check(out, "gateway_web_flag_matches", gateway.web_runtime() == OS.has_feature("web"))
	var status: Dictionary = gateway.runtime_status()
	if not OS.has_feature("web"):
		_check(out, "native_status_reported", str(status.get("state", "")) == "native", JSON.stringify(status))
		_check(out, "native_status_not_ready", not bool(status.get("ready", true)))
		_check(out, "native_status_has_label", not str(status.get("label", "")).is_empty())
	_check(out, "invite_link_pinet", gateway.invite_link("AbC123") == "https://inkbay.pinet.com/invite/AbC123", gateway.invite_link("AbC123"))
	_check(out, "poll_off_web_empty", gateway.poll().is_empty())
	_check(out, "diagnose_text", not gateway.diagnose().is_empty())


func _check_server_wallet_authority(out: Dictionary) -> void:
	var app: Variant = preload("res://scripts/app.gd").new()
	app.store.settings["pi_uid"] = "pi-test-user"
	app.current_user_id = "pi-test-user"
	app.active_tab = "explore"
	var available_before := float(app.wallet_state.available_leaf)
	var reserve_before := float(app.wallet_state.reserve_pi)
	app._settle_pi_payment({
		"payment_id": "PAY-SERVER-ONLY",
		"confirmation": WalletTypes.CONFIRM_TESTNET,
		"server_verified": true,
		"uid": "pi-test-user",
		"account_id": "pi-test-user",
		"reference": "INKBAY-SERVER-ONLY",
		"pi_amount": 0.5,
		"ink_amount": 50.0,
		"sandbox": true
	})
	_check(out, "completion_event_does_not_credit_local_wallet",
		is_equal_approx(float(app.wallet_state.available_leaf), available_before)
		and is_equal_approx(float(app.wallet_state.reserve_pi), reserve_before))
	_check(out, "completion_waits_for_server_wallet_history",
		str(app.pi_settled["INKBAY-SERVER-ONLY"].get("state", "")) == "pending")
	app.pi_server_wallet = {"deposits": []}
	app._confirm_pi_settlements_from_wallet()
	_check(out, "missing_server_deposit_stays_pending",
		str(app.pi_settled["INKBAY-SERVER-ONLY"].get("state", "")) == "pending")
	app.pi_server_wallet = {"deposits": [{
		"payment_id": "PAY-SERVER-ONLY",
		"reference": "INKBAY-SERVER-ONLY",
		"ink_amount": 50.0
	}]}
	app._confirm_pi_settlements_from_wallet()
	_check(out, "matching_server_deposit_confirms_payment",
		str(app.pi_settled["INKBAY-SERVER-ONLY"].get("state", "")) == "done")
	app.free()


## Cầu nối tệp tin user:// <-> pi_shell.js: máy chủ game không gọi được JS của trang
# nên hai phía trao đổi qua IndexedDB mà Godot mount cho user://. Nhóm này kiểm tra
# định dạng pi_request.json, cách pi_bridge.json được nhập một lần rồi xoá, và phiếu
# ack seq. Ba tệp tin thử nghiệm bị xoá ngay cuối nhóm.
func _check_file_channel(out: Dictionary) -> void:
	var gateway := PiGatewayState.new()
	var written: bool = gateway.post_request("pay", {"amount": 0.5, "memo": "probe", "reference": "PROBE-REQ"})
	_check(out, "request_written", written)
	var req_raw := FileAccess.get_file_as_string(PiGatewayState.REQUEST_FILE)
	var parsed: Variant = JSON.parse_string(req_raw)
	var req: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	var payload_raw: Variant = req.get("payload", {})
	var payload: Dictionary = payload_raw if typeof(payload_raw) == TYPE_DICTIONARY else {}
	_check(out, "request_version_action", int(req.get("v", 0)) == 1 and str(req.get("action", "")) == "pay", req_raw)
	_check(out, "request_nonce_millis", int(req.get("nonce", 0)) > 1_700_000_000_000, str(req.get("nonce", 0)))
	_check(out, "request_payload_reference", str(payload.get("reference", "")) == "PROBE-REQ", JSON.stringify(payload))
	_check(out, "request_payload_amount", is_equal_approx(float(payload.get("amount", 0.0)), 0.5))
	var page := {
		"v": 1,
		"events": [
			{"seq": 1, "name": "pi-payment-completed", "detail": {"paymentId": "PROBE-FILE-1", "amount": 0.5, "reference": "PROBE-REF-1"}},
			{"seq": 2, "name": "pi-payment-status", "detail": {"payment_id": "PROBE-FILE-2", "status": "completed", "amount": 1.0, "reference": "PROBE-REF-2"}}
		]
	}
	var handle := FileAccess.open(PiGatewayState.SETTLE_FILE, FileAccess.WRITE)
	_check(out, "settle_file_opened", handle != null)
	if handle != null:
		handle.store_string(JSON.stringify(page))
		handle.close()
	var events: Array = gateway.drain_settlements()
	_check(out, "settle_imports_both", events.size() == 2, str(events.size()))
	var first_event: Dictionary = events[0] if events.size() > 0 else {}
	var first_raw: Variant = first_event.get("detail", {})
	var first: Dictionary = first_raw if typeof(first_raw) == TYPE_DICTIONARY else {}
	_check(out, "settle_name_kept", str(first_event.get("name", "")) == "pi-payment-completed", JSON.stringify(first_event))
	_check(out, "settle_payment_id_snake", str(first.get("payment_id", "")) == "PROBE-FILE-1", JSON.stringify(first))
	_check(out, "settle_amount_float", typeof(first.get("amount", 0)) == TYPE_FLOAT and is_equal_approx(float(first.get("amount", 0.0)), 0.5))
	_check(out, "settle_reference_kept", str(first.get("reference", "")) == "PROBE-REF-1")
	_check(out, "settle_file_consumed", not FileAccess.file_exists(PiGatewayState.SETTLE_FILE))
	_check(out, "settle_second_drain_empty", gateway.drain_settlements().is_empty())
	var ack_raw := FileAccess.get_file_as_string(PiGatewayState.ACK_FILE)
	var ack_parsed: Variant = JSON.parse_string(ack_raw)
	var ack: Dictionary = ack_parsed if typeof(ack_parsed) == TYPE_DICTIONARY else {}
	_check(out, "settle_ack_high_water", int(ack.get("seq", 0)) == 2, ack_raw)
	_cleanup_bridge_files()


func _cleanup_bridge_files() -> void:
	for file_name in ["pi_request.json", "pi_bridge.json", "pi_bridge_ack.json"]:
		DirAccess.remove_absolute("user://" + file_name)


func _pi_total(entries: Array) -> float:
	var total := 0.0
	for entry in entries:
		var item: Dictionary = entry
		total += WalletWithdrawalEngine.deposited_pi(item)
	return snappedf(total, 0.01)


func _only_deposit_types(entries: Array) -> bool:
	for entry in entries:
		var item: Dictionary = entry
		if not WalletWithdrawalEngine.is_deposit(item):
			return false
	return true


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _failed_count(out: Dictionary) -> int:
	var count := 0
	for key in out.keys():
		if str(key).begins_with("failed_"):
			count += 1
	return count


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total
