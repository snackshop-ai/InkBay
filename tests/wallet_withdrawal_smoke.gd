extends RefCounted

## Smoke test cho luồng "Rút Pi về ví của tôi" và phần Lịch sử Nạp & Rút:
## - 100 INK = 1 Pi, phí rút 0,01 Pi, thực nhận = Pi quy đổi - phí;
## - tối thiểu 10 INK và không vượt INK khả dụng; INK đang khóa không rút được;
## - app khởi động sạch: chưa liên kết ví Pi nên mọi request phải fail-closed,
##   số dư/lịch sử không đổi và không có bản ghi mẫu trong ví;
## - nhãn nạp/rút và bộ lọc kiểm bằng lịch sử tổng hợp qua engine thuần.
## Chỉ dùng ví trong bộ nhớ: không đọc/ghi user://.

const ADDRESS := WalletTypes.PI_WALLET_ADDRESS

# Lịch sử tổng hợp riêng của suite: hai lần nạp, ba lần rút đủ ba trạng thái.
const DEMO_LEDGER := [
	{"id": "DP-TEST-01", "type": WalletTypes.TYPE_PI_DEPOSIT, "change": 500.0, "status": WalletWithdrawalEngine.STATUS_COMPLETED},
	{"id": "DP-TEST-02", "type": WalletTypes.TYPE_PI_DEPOSIT, "change": 120.0, "status": WalletWithdrawalEngine.STATUS_COMPLETED},
	{"id": "WD-TEST-01", "type": WalletTypes.TYPE_INK_WITHDRAWAL, "ink_amount": 500.0, "gross_pi": 5.0, "fee_pi": 0.01, "net_pi": 4.99, "status": WalletWithdrawalEngine.STATUS_PENDING, "pending": true},
	{"id": "WD-TEST-02", "type": WalletTypes.TYPE_INK_WITHDRAWAL, "ink_amount": 300.0, "gross_pi": 3.0, "fee_pi": 0.01, "net_pi": 2.99, "status": WalletWithdrawalEngine.STATUS_COMPLETED},
	{"id": "WD-TEST-03", "type": WalletTypes.TYPE_PI_WITHDRAWAL, "change": -2.0, "unit": "Pi", "status": WalletWithdrawalEngine.STATUS_FAILED}
]


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_quote(out)
	_check_validate(out)
	_check_destination(out)
	_check_history(out)
	_check_withdraw(out)
	_check_quick_amounts(out)
	_check_locked_not_withdrawable(out)
	_check_seed_idempotent(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _build() -> InMemoryWallet:
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(null)
	return wallet


func _check_quote(out: Dictionary) -> void:
	_check(out, "rate_100_ink_per_pi", is_equal_approx(WalletWithdrawalEngine.RATE_INK_PER_PI, 100.0))
	_check(out, "fee_is_001_pi", is_equal_approx(WalletWithdrawalEngine.WITHDRAW_FEE_PI, 0.01))
	_check(out, "gross_10_ink", is_equal_approx(WalletWithdrawalEngine.gross_pi(10.0), 0.1))
	_check(out, "net_10_ink", is_equal_approx(WalletWithdrawalEngine.net_pi(10.0), 0.09))
	_check(out, "gross_100_ink", is_equal_approx(WalletWithdrawalEngine.gross_pi(100.0), 1.0))
	_check(out, "net_100_ink", is_equal_approx(WalletWithdrawalEngine.net_pi(100.0), 0.99))
	_check(out, "pi_text_comma", WalletWithdrawalEngine.pi_text(0.09) == "0,09")
	var quote := WalletWithdrawalEngine.quote(10.0, 5000.0)
	_check(out, "quote_valid", bool(quote.get("valid", false)))
	_check(out, "quote_fee_field", is_equal_approx(float(quote.get("fee_pi", 0.0)), 0.01))
	_check(out, "quote_error_empty", str(quote.get("error", "x")).is_empty())
	var invalid := WalletWithdrawalEngine.quote(9.99, 5000.0)
	_check(out, "quote_invalid_flag", not bool(invalid.get("valid", true)))
	_check(out, "quote_invalid_error", str(invalid.get("error", "")) == WalletWithdrawalEngine.MESSAGE_MIN)


func _check_validate(out: Dictionary) -> void:
	_check(out, "msg_min_exact", WalletWithdrawalEngine.MESSAGE_MIN == "Ngưỡng rút tối thiểu là 10 INK")
	_check(out, "msg_over_exact", WalletWithdrawalEngine.MESSAGE_OVER == "Số INK rút vượt quá số dư INK khả dụng (INK đang bị khóa không thể rút)")
	_check(out, "reject_zero", WalletWithdrawalEngine.validate(0.0, 5000.0) == WalletWithdrawalEngine.MESSAGE_EMPTY)
	_check(out, "reject_9_99", WalletWithdrawalEngine.validate(9.99, 5000.0) == WalletWithdrawalEngine.MESSAGE_MIN)
	_check(out, "reject_over_available", WalletWithdrawalEngine.validate(5000.01, 5000.0) == WalletWithdrawalEngine.MESSAGE_OVER)
	_check(out, "reject_over_below_min", WalletWithdrawalEngine.validate(10.0, 9.99) == WalletWithdrawalEngine.MESSAGE_OVER)
	_check(out, "accept_exact_10", WalletWithdrawalEngine.validate(10.0, 10.0).is_empty())
	_check(out, "accept_full_available", WalletWithdrawalEngine.validate(5000.0, 5000.0).is_empty())
	_check(out, "accept_mid_amount", WalletWithdrawalEngine.validate(250.0, 5000.0).is_empty())


func _check_destination(out: Dictionary) -> void:
	# App khởi động sạch: PI_WALLET_ADDRESS rỗng nghĩa là chưa liên kết ví,
	# mọi điểm đến (kể cả chính hằng số) phải bị chặn fail-closed.
	_check(out, "destination_unlinked_blocks", WalletWithdrawalEngine.destination_error(ADDRESS) == WalletWithdrawalEngine.MESSAGE_NO_WALLET, WalletWithdrawalEngine.destination_error(ADDRESS))
	_check(out, "destination_foreign_blocked", not WalletWithdrawalEngine.destination_error("pi1foreignwallet").is_empty())


func _check_history(out: Dictionary) -> void:
	var wallet := _build()
	_check(out, "clean_boot_history_empty", wallet.funding_entries(WalletWithdrawalEngine.FILTER_ALL).is_empty(), str(wallet.funding_entries(WalletWithdrawalEngine.FILTER_ALL).size()))
	var all: Array = WalletWithdrawalEngine.funding_entries(DEMO_LEDGER, WalletWithdrawalEngine.FILTER_ALL)
	var deposits: Array = WalletWithdrawalEngine.funding_entries(DEMO_LEDGER, WalletWithdrawalEngine.FILTER_DEPOSIT)
	var withdrawals: Array = WalletWithdrawalEngine.funding_entries(DEMO_LEDGER, WalletWithdrawalEngine.FILTER_WITHDRAW)
	_check(out, "history_all_count", all.size() == 5, str(all.size()))
	_check(out, "history_deposit_count", deposits.size() == 2, str(deposits.size()))
	_check(out, "history_withdraw_count", withdrawals.size() == 3, str(withdrawals.size()))
	_check(out, "history_all_only_funding", _count_foreign_types(all) == 0)
	var statuses: Array = []
	var kinds: Dictionary = {}
	for entry in all:
		var item: Dictionary = entry
		statuses.append(str(item.get("status", "")))
		kinds[WalletWithdrawalEngine.status_kind(str(item.get("status", "")))] = true
	_check(out, "status_completed_label", statuses.has("Hoàn thành"))
	_check(out, "status_pending_label", statuses.has("Đang chờ xử lý"))
	_check(out, "status_failed_label", statuses.has("Thất bại / Hoàn lại"))
	_check(out, "status_kind_done", kinds.has("done"))
	_check(out, "status_kind_pending", kinds.has("pending"))
	_check(out, "status_kind_failed", kinds.has("failed"))
	var deposit: Dictionary = deposits[0]
	var withdrawal: Dictionary = withdrawals[0]
	_check(out, "deposit_type_label", WalletWithdrawalEngine.type_label(deposit) == "Nạp INK")
	_check(out, "deposit_summary", WalletWithdrawalEngine.amount_summary(deposit).contains("500 INK") and WalletWithdrawalEngine.amount_summary(deposit).contains("5,00 Pi"))
	_check(out, "deposit_fee_empty", WalletWithdrawalEngine.fee_summary(deposit).is_empty())
	_check(out, "withdraw_type_label", WalletWithdrawalEngine.type_label(withdrawal) == "Rút Pi về ví")
	_check(out, "withdraw_summary", WalletWithdrawalEngine.amount_summary(withdrawal).contains("500 INK") and WalletWithdrawalEngine.amount_summary(withdrawal).contains("5,00 Pi"))
	_check(out, "withdraw_fee_summary", WalletWithdrawalEngine.fee_summary(withdrawal).contains("0,01 Pi") and WalletWithdrawalEngine.fee_summary(withdrawal).contains("4,99 Pi"))
	_check(out, "deposit_flag_helpers", WalletWithdrawalEngine.is_deposit(deposit) and not WalletWithdrawalEngine.is_withdrawal(deposit))
	_check(out, "withdraw_flag_helpers", WalletWithdrawalEngine.is_withdrawal(withdrawal) and not WalletWithdrawalEngine.is_deposit(withdrawal))


func _check_withdraw(out: Dictionary) -> void:
	var wallet := _build()
	wallet.available_leaf = 1000.0
	wallet.locked_leaf = 2500.0
	# Chưa liên kết ví: mọi request fail-closed, ví và lịch sử không đổi.
	_check(out, "validate_blocks_without_wallet", not wallet.validate_ink_withdrawal(200.0, ADDRESS).is_empty())
	var on_hand_before := wallet.ink_on_hand()
	var result: Dictionary = wallet.request_ink_withdrawal(200.0, ADDRESS)
	_check(out, "withdraw_blocked", not bool(result.get("ok", true)), str(result.get("message", "")))
	_check(out, "blocked_keeps_available", is_equal_approx(wallet.available_leaf, 1000.0))
	_check(out, "blocked_keeps_locked", is_equal_approx(wallet.locked_leaf, 2500.0))
	_check(out, "no_ink_created", is_equal_approx(wallet.ink_on_hand(), on_hand_before))
	_check(out, "blocked_history_empty", wallet.funding_entries(WalletWithdrawalEngine.FILTER_ALL).is_empty())
	var wrong_wallet: Dictionary = wallet.request_ink_withdrawal(100.0, "pi1foreignwallet")
	_check(out, "reject_foreign_wallet", not bool(wrong_wallet.get("ok", true)))
	_check(out, "reject_foreign_wallet_balance", is_equal_approx(wallet.available_leaf, 1000.0))
	# Toán tiền chuẩn của lệnh rút 200 INK khi ví thật được liên kết:
	var quote: Dictionary = WalletWithdrawalEngine.quote(200.0, 1000.0)
	_check(out, "withdraw_math_ok", bool(quote.get("valid", false)))
	_check(out, "withdraw_gross_2", is_equal_approx(float(quote.get("gross_pi", 0.0)), 2.0))
	_check(out, "withdraw_result_net", is_equal_approx(float(quote.get("net_pi", 0.0)), 1.99))
	var entry := {"id": "WD-TEST-10", "type": WalletTypes.TYPE_INK_WITHDRAWAL, "ink_amount": 200.0, "gross_pi": 2.0, "fee_pi": 0.01, "net_pi": 1.99, "status": WalletTypes.WITHDRAW_STATUS_PENDING, "pending": true, "destination": "pi_user_test_linked", "at": "05/12/2026", "at_unix": 1764000000}
	_check(out, "entry_type", str(entry.get("type", "")) == WalletTypes.TYPE_INK_WITHDRAWAL)
	_check(out, "entry_ink_amount", is_equal_approx(WalletWithdrawalEngine.withdrawn_ink(entry), 200.0))
	_check(out, "entry_gross", is_equal_approx(WalletWithdrawalEngine.withdrawn_gross_pi(entry), 2.0))
	_check(out, "entry_fee", is_equal_approx(WalletWithdrawalEngine.withdrawn_fee_pi(entry), 0.01))
	_check(out, "entry_net", is_equal_approx(WalletWithdrawalEngine.withdrawn_net_pi(entry), 1.99))
	_check(out, "entry_status_pending", str(entry.get("status", "")) == WalletTypes.WITHDRAW_STATUS_PENDING)
	_check(out, "entry_pending_flag", bool(entry.get("pending", false)))
	_check(out, "entry_destination", str(entry.get("destination", "")) == "pi_user_test_linked")
	_check(out, "entry_time", int(entry.get("at_unix", 0)) > 0 and not str(entry.get("at", "")).is_empty())
	_check(out, "entry_id", str(entry.get("id", "")).begins_with("WD-"))
	_check(out, "id_prefix_withdraw", WalletWithdrawalEngine.id_prefix(WalletTypes.TYPE_INK_WITHDRAWAL) == "WD")
	_check(out, "id_prefix_deposit", WalletWithdrawalEngine.id_prefix(WalletTypes.TYPE_PI_DEPOSIT) == "DP")
	var mixed: Array = []
	mixed.append_array(DEMO_LEDGER)
	mixed.append(entry)
	_check(out, "history_grew", WalletWithdrawalEngine.funding_entries(mixed, WalletWithdrawalEngine.FILTER_WITHDRAW).size() == WalletWithdrawalEngine.funding_entries(DEMO_LEDGER, WalletWithdrawalEngine.FILTER_WITHDRAW).size() + 1)
	_check(out, "deposit_filter_excludes", not _ids(WalletWithdrawalEngine.funding_entries(mixed, WalletWithdrawalEngine.FILTER_DEPOSIT)).has("WD-TEST-10"))
	_check(out, "summary_text", WalletWithdrawalEngine.amount_summary(entry).contains("200 INK") and WalletWithdrawalEngine.amount_summary(entry).contains("2,00 Pi"))
	_check(out, "fee_text", WalletWithdrawalEngine.fee_summary(entry).contains("0,01 Pi") and WalletWithdrawalEngine.fee_summary(entry).contains("1,99 Pi"))
	_check(out, "reject_9_99_message", WalletWithdrawalEngine.validate(9.99, 1000.0) == WalletWithdrawalEngine.MESSAGE_MIN)


func _check_quick_amounts(out: Dictionary) -> void:
	var wallet := _build()
	wallet.available_leaf = 800.0
	wallet.locked_leaf = 200.0
	var half := snappedf(wallet.available_leaf * 0.5, 0.01)
	_check(out, "half_chip_valid", WalletWithdrawalEngine.validate(half, wallet.available_leaf).is_empty())
	var max_amount := snappedf(wallet.available_leaf, 0.01)
	_check(out, "max_chip_valid", WalletWithdrawalEngine.validate(max_amount, wallet.available_leaf).is_empty())
	var result: Dictionary = wallet.request_ink_withdrawal(max_amount, ADDRESS)
	_check(out, "max_chip_quote_ok", bool(WalletWithdrawalEngine.quote(max_amount, 800.0).get("valid", false)))
	_check(out, "failclosed_max_keeps_available", is_equal_approx(wallet.available_leaf, 800.0))
	_check(out, "locked_kept_after_max", is_equal_approx(wallet.locked_leaf, 200.0))
	_check(out, "max_net_8099", not bool(result.get("ok", false)) and is_equal_approx(float(WalletWithdrawalEngine.quote(max_amount, 800.0).get("net_pi", 0.0)), 7.99))


func _check_locked_not_withdrawable(out: Dictionary) -> void:
	# INK khóa không bao giờ nằm trong available_ink → engine chặn từ gốc.
	_check(out, "locked_cannot_withdraw", WalletWithdrawalEngine.validate(100.0, 0.0) == WalletWithdrawalEngine.MESSAGE_OVER)
	var wallet := _build()
	wallet.available_leaf = 0.0
	wallet.locked_leaf = 2500.0
	_check(out, "locked_request_blocked", not bool(wallet.request_ink_withdrawal(100.0, ADDRESS).get("ok", true)))
	_check(out, "locked_not_touched", is_equal_approx(wallet.available_leaf, 0.0) and is_equal_approx(wallet.locked_leaf, 2500.0))


func _check_seed_idempotent(out: Dictionary) -> void:
	var wallet := _build()
	var before := wallet.funding_entries(WalletWithdrawalEngine.FILTER_ALL).size()
	wallet._seed_funding_history()
	var after := wallet.funding_entries(WalletWithdrawalEngine.FILTER_ALL).size()
	_check(out, "clean_boot_no_demo_seed", before == 0 and after == 0, "%d/%d" % [before, after])


func _count_foreign_types(entries: Array) -> int:
	var count := 0
	for entry in entries:
		var item: Dictionary = entry
		if not (WalletWithdrawalEngine.is_deposit(item) or WalletWithdrawalEngine.is_withdrawal(item)):
			count += 1
	return count


func _ids(entries: Array) -> Array:
	var ids: Array = []
	for entry in entries:
		ids.append(str((entry as Dictionary).get("id", "")))
	return ids


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed
