class_name WalletState
extends RefCounted

signal changed

const SAVE_PATH := "user://leaf_wallet.json"
const DAILY_LIMIT_PI := 10.0
const APPLICANT_STAKE_INK := 200.0
const RECRUITMENT_REVIEWER_STAKE := 2.0
const AUTHOR_REVENUE_LOCK_DAYS := 90

var store: Variant
## InviteState của ứng dụng (mã mời + hoa hồng 1%); có thể null trong bài test
# thuần sổ cái. Không có invite_state thì mọi phép chia giữ nguyên 90/10.
var invite_state: Variant = null
var wallet_vault: Variant = null
var pi_balance := 0.0
var available_leaf := 0.0
var locked_leaf := 0.0
var review_locked_leaf := 0.0
var translator_pool_locked_leaf := 0.0
var translator_application_locked_leaf := 0.0
var unlock_earnings_leaf := 0.0
var reserve_pi := 0.0
var reserve_leaf := 0.0
var daily_limit_pi := DAILY_LIMIT_PI
var daily_used_pi := 0.0
var daily_key := ""
var pending_withdraw_pi := 0.0
var ledger: Array = []
var translator_pool_credit := 0.0
var translator_pools: Dictionary = {}
var translator_application_stakes: Dictionary = {}
var review_bonus_pool_leaf := 0.0
var recruitment_pool_locked_leaf := 0.0
var recruitment_pool_stakes: Dictionary = {}
var recruitment_review_stakes: Dictionary = {}
var story_staked_leaf := 0.0
var story_staking_positions: Array = []
var story_staking_history: Array = []
var story_staking_time := 0
var story_staking_seeded := false
var tip_payout_leaf := 0.0
var content_tips: Array = []
var recipient_tip_balances: Dictionary = {}
var report_deposit_locked_leaf := 0.0
var moderation_stake_locked_leaf := 0.0
var appeal_deposit_locked_leaf := 0.0
var story_escrow_locked_leaf := 0.0
var story_escrows: Array = []
var story_escrow_seeded := false
var translator_escrow_locked_leaf := 0.0
var translator_escrows: Array = []
var penalty_fund_leaf := 0.0
var penalty_fund_history: Array = []
var recovery_debts: Array = []
var unlock_purchases: Array = []
var author_revenue_locked_leaf := 0.0
var author_revenue_locks: Array = []
var last_event := ""
var persist_enabled := true
var save_path := SAVE_PATH
var simulation_user_id := ""
var author_wallet_resolver: Callable = Callable()


func initialize(p_store: Variant) -> void:
	store = p_store
	var initial_data := {
		"available_leaf": 0.0,
		"locked_leaf": 0.0,
		"unlock_earnings_leaf": 0.0,
		"reserve_pi": 0.0,
		"reserve_leaf": 0.0,
		"daily_limit_pi": DAILY_LIMIT_PI,
		"daily_used_pi": 0.0,
		"daily_key": "",
	}
	available_leaf = 0.0
	locked_leaf = 0.0
	review_locked_leaf = locked_leaf
	translator_pool_locked_leaf = 0.0
	translator_application_locked_leaf = 0.0
	translator_application_stakes = {}
	recruitment_pool_locked_leaf = 0.0
	recruitment_pool_stakes = {}
	recruitment_review_stakes = {}
	story_staked_leaf = 0.0
	story_staking_positions = []
	story_staking_history = []
	story_staking_time = 0
	story_staking_seeded = false
	tip_payout_leaf = 0.0
	content_tips = []
	recipient_tip_balances = {}
	report_deposit_locked_leaf = 0.0
	moderation_stake_locked_leaf = 0.0
	appeal_deposit_locked_leaf = 0.0
	story_escrow_locked_leaf = 0.0
	story_escrows = []
	story_escrow_seeded = false
	translator_escrow_locked_leaf = 0.0
	translator_escrows = []
	penalty_fund_leaf = 0.0
	penalty_fund_history = []
	recovery_debts = []
	unlock_purchases = []
	author_revenue_locked_leaf = 0.0
	author_revenue_locks = []
	unlock_earnings_leaf = 0.0
	reserve_pi = 0.0
	reserve_leaf = 0.0
	daily_limit_pi = float(initial_data.daily_limit_pi)
	daily_used_pi = float(initial_data.daily_used_pi)
	daily_key = str(initial_data.daily_key)
	ledger = []
	sync_pi_from_store()
	_load()
	_reset_daily_if_needed()


func seed_simulation_balance(amount: float = 2000.0) -> void:
	if available_leaf > 0.0 or locked_leaf > 0.0 or not ledger.is_empty():
		return
	available_leaf = maxf(0.0, amount)
	last_event = "Vốn mở đầu sandbox · INK mô phỏng, tách biệt môi trường thật."
	ledger.push_front({"id": "SIM-OPENING", "kind": "simulation_opening", "label": last_event,
		"change": available_leaf, "balance_after": available_leaf, "at": int(Time.get_unix_time_from_system()), "simulation_only": true})
	_save()
	changed.emit()


func reset_simulation_wallet(amount: float = 2000.0) -> void:
	if not save_path.begins_with("user://inkbay_sandbox/"):
		return
	pi_balance = 0.0
	available_leaf = maxf(0.0, amount)
	locked_leaf = 0.0
	review_locked_leaf = 0.0
	translator_pool_locked_leaf = 0.0
	translator_application_locked_leaf = 0.0
	unlock_earnings_leaf = 0.0
	reserve_pi = 0.0
	reserve_leaf = 0.0
	daily_used_pi = 0.0
	pending_withdraw_pi = 0.0
	ledger = [{"id": "SIM-OPENING", "kind": "simulation_opening", "label": "Vốn mở đầu sandbox · INK mô phỏng, tách biệt môi trường thật.",
		"change": available_leaf, "balance_after": available_leaf, "at": int(Time.get_unix_time_from_system()), "simulation_only": true}]
	translator_pool_credit = 0.0
	translator_pools = {}
	translator_application_stakes = {}
	review_bonus_pool_leaf = 0.0
	recruitment_pool_locked_leaf = 0.0
	recruitment_pool_stakes = {}
	recruitment_review_stakes = {}
	story_staked_leaf = 0.0
	story_staking_positions = []
	story_staking_history = []
	story_staking_time = 0
	story_staking_seeded = false
	tip_payout_leaf = 0.0
	content_tips = []
	recipient_tip_balances = {}
	report_deposit_locked_leaf = 0.0
	moderation_stake_locked_leaf = 0.0
	appeal_deposit_locked_leaf = 0.0
	story_escrow_locked_leaf = 0.0
	story_escrows = []
	story_escrow_seeded = false
	translator_escrow_locked_leaf = 0.0
	translator_escrows = []
	penalty_fund_leaf = 0.0
	penalty_fund_history = []
	recovery_debts = []
	unlock_purchases = []
	author_revenue_locked_leaf = 0.0
	author_revenue_locks = []
	_save()
	changed.emit()


func reset_simulation_report_activity() -> void:
	if not save_path.begins_with("user://inkbay_sandbox/"):
		return
	var report_kinds := [
		"report_deposit", "report_deposit_refund", "report_deposit_forfeit", "report_reward",
		"moderation_stake", "moderation_stake_refund", "moderation_stake_forfeit", "moderation_reward",
		"appeal_deposit", "appeal_deposit_refund", "appeal_deposit_forfeit"
	]
	var net_change := 0.0
	var kept: Array = []
	for raw_entry in ledger:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("type", "")) in report_kinds:
			net_change += float(entry.get("change", 0.0))
		else:
			kept.append(entry)
	# Undo exactly this account's recorded report cash flows. If report rewards
	# were already spent, do not let a reset create a negative/imaginary balance.
	available_leaf = maxf(0.0, snappedf(available_leaf - net_change, 0.01))
	ledger = kept
	report_deposit_locked_leaf = 0.0
	moderation_stake_locked_leaf = 0.0
	appeal_deposit_locked_leaf = 0.0
	_save()
	changed.emit()


## Bản sao chỉ dùng cho kiểm thử: không ghi đè ví thật, không đụng tới
# user://leaf_wallet.json. Mọi khoản cọc/hoàn cọc trong bài smoke chỉ nằm ở bản sao.
func clone_for_test() -> WalletState:
	var copy := WalletState.new()
	copy.store = store
	copy.persist_enabled = false
	copy.pi_balance = pi_balance
	copy.available_leaf = available_leaf
	copy.locked_leaf = locked_leaf
	copy.review_locked_leaf = review_locked_leaf
	copy.translator_pool_locked_leaf = translator_pool_locked_leaf
	copy.translator_application_locked_leaf = translator_application_locked_leaf
	copy.unlock_earnings_leaf = unlock_earnings_leaf
	copy.reserve_pi = reserve_pi
	copy.reserve_leaf = reserve_leaf
	copy.daily_limit_pi = daily_limit_pi
	copy.daily_used_pi = daily_used_pi
	copy.daily_key = daily_key
	copy.pending_withdraw_pi = pending_withdraw_pi
	copy.ledger = ledger.duplicate(true)
	copy.translator_pool_credit = translator_pool_credit
	copy.translator_pools = translator_pools.duplicate(true)
	copy.translator_application_stakes = translator_application_stakes.duplicate(true)
	copy.review_bonus_pool_leaf = review_bonus_pool_leaf
	copy.recruitment_pool_locked_leaf = recruitment_pool_locked_leaf
	copy.recruitment_pool_stakes = recruitment_pool_stakes.duplicate(true)
	copy.recruitment_review_stakes = recruitment_review_stakes.duplicate(true)
	copy.story_staked_leaf = story_staked_leaf
	copy.story_staking_positions = story_staking_positions.duplicate(true)
	copy.story_staking_history = story_staking_history.duplicate(true)
	copy.story_staking_time = story_staking_time
	copy.story_staking_seeded = story_staking_seeded
	copy.tip_payout_leaf = tip_payout_leaf
	copy.content_tips = content_tips.duplicate(true)
	copy.recipient_tip_balances = recipient_tip_balances.duplicate(true)
	copy.report_deposit_locked_leaf = report_deposit_locked_leaf
	copy.moderation_stake_locked_leaf = moderation_stake_locked_leaf
	copy.appeal_deposit_locked_leaf = appeal_deposit_locked_leaf
	copy.story_escrow_locked_leaf = story_escrow_locked_leaf
	copy.story_escrows = story_escrows.duplicate(true)
	copy.story_escrow_seeded = story_escrow_seeded
	copy.translator_escrow_locked_leaf = translator_escrow_locked_leaf
	copy.translator_escrows = translator_escrows.duplicate(true)
	copy.penalty_fund_leaf = penalty_fund_leaf
	copy.penalty_fund_history = penalty_fund_history.duplicate(true)
	copy.recovery_debts = recovery_debts.duplicate(true)
	copy.unlock_purchases = unlock_purchases.duplicate(true)
	copy.author_revenue_locked_leaf = author_revenue_locked_leaf
	copy.author_revenue_locks = author_revenue_locks.duplicate(true)
	copy.last_event = last_event
	return copy


## Tổng INK đang nằm trong ví của người dùng (khả dụng + khóa + doanh thu tác giả
# đang khóa 90 ngày). Quỹ phạt không thuộc tài khoản nên không cộng vào đây.
func ink_on_hand() -> float:
	return snappedf(available_leaf + locked_leaf + reserve_leaf + author_revenue_locked_leaf, 0.01)


func sync_pi_from_store() -> void:
	if store != null:
		pi_balance = float(store.tokens.get("PI", pi_balance))


func rate_label() -> String:
	return "1 Pi = %s INK · 1 INK = 0,01 Pi" % UiKit.group_int(int(WalletTypes.RATE_INK_PER_PI))


func remaining_daily_pi() -> float:
	return maxf(0.0, daily_limit_pi - daily_used_pi)


func validate_swap(direction: String, amount: float) -> String:
	return AppLanguage.t("Giao dịch Pi chưa được kết nối. Số dư không thay đổi.")
	# Quote and reserve math is retained for a future server-backed adapter.
	if amount <= 0.0:
		return "Nhập số lượng lớn hơn 0."
	var amount_pi := amount if direction == "pi_to_leaf" else amount / WalletTypes.RATE_INK_PER_PI
	if amount_pi > remaining_daily_pi() + 0.000001:
		return "Vượt hạn mức hôm nay. Còn %s Pi quy đổi." % UiKit.token(remaining_daily_pi())
	if direction == "pi_to_leaf":
		if amount > pi_balance + 0.000001:
			return "Số dư Pi không đủ."
		if amount * WalletTypes.RATE_INK_PER_PI > reserve_leaf + 0.000001:
			return "Quỹ INK dự trữ không đủ cho lượt đổi này."
	else:
		if amount > available_leaf + 0.000001:
			return "INK khả dụng không đủ. INK đang khóa không thể quy đổi."
		if amount / WalletTypes.RATE_INK_PER_PI > reserve_pi + 0.000001:
			return "Quỹ Pi đối ứng hiện không đủ; vui lòng thử lại sau."
	return ""


func validate_pi_deposit(pi_amount: float) -> String:
	if pi_amount <= 0.0:
		return "Số Pi nạp phải lớn hơn 0."
	if pi_amount < WalletTypes.DEPOSIT_MIN_PI - 0.000001:
		return "Mức nạp tối thiểu là %s Pi." % WalletWithdrawalEngine.pi_text(WalletTypes.DEPOSIT_MIN_PI)
	return ""


func find_pi_deposit(payment_id: String) -> Dictionary:
	var key := payment_id.strip_edges()
	if key.is_empty():
		return {}
	for entry in ledger:
		var item: Dictionary = entry
		if str(item.get("type", "")) != WalletTypes.TYPE_PI_DEPOSIT:
			continue
		if str(item.get("payment_id", "")) == key:
			return item
	return {}


## Cổng nạp Pi: Pi người dùng trả được giữ lại làm quỹ đối ứng (reserve_pi) và INK
## lưu hành tăng đúng pi_amount × 100. Không có payment_id thì không ghi, và một
## payment_id chỉ ghi một lần kể cả khi SDK bắn lại sự kiện hoàn tất.
func record_pi_deposit(pi_amount: float, payment_id: String, memo: String = "", confirmation: String = WalletTypes.CONFIRM_SANDBOX) -> Dictionary:
	var error := validate_pi_deposit(pi_amount)
	if not error.is_empty():
		return {"ok": false, "message": error}
	var key := payment_id.strip_edges()
	if key.is_empty():
		return {"ok": false, "message": "Thiếu mã giao dịch Pi nên chưa ghi INK."}
	var existing := find_pi_deposit(key)
	if not existing.is_empty():
		return {"ok": true, "duplicate": true, "message": "Giao dịch này đã được ghi vào ví.", "entry": existing}
	var ink := WalletWithdrawalEngine.round_ink(pi_amount * WalletTypes.RATE_INK_PER_PI)
	available_leaf = snappedf(available_leaf + ink, 0.01)
	reserve_pi = snappedf(reserve_pi + pi_amount, 0.01)
	var sandbox_note := ""
	if confirmation == WalletTypes.CONFIRM_TESTNET:
		sandbox_note = " · Pi Testnet được Pi Server API xác nhận"
	elif confirmation != WalletTypes.CONFIRM_SERVER:
		sandbox_note = " · xác nhận Sandbox"
	var entry := _entry(
		WalletTypes.TYPE_PI_DEPOSIT,
		"Nạp %s Pi → %s INK" % [WalletWithdrawalEngine.pi_text(pi_amount), UiKit.token(ink)],
		ink,
		"INK",
		WalletWithdrawalEngine.STATUS_COMPLETED,
		"Pi đã nhận được ghi nhận cho tài khoản đang đăng nhập; %s INK tương ứng vào số dư khả dụng theo tỷ giá 100 INK = 1 Pi%s." % [UiKit.token(ink), sandbox_note]
	)
	entry["pi_paid"] = pi_amount
	entry["payment_id"] = key
	entry["confirmation"] = confirmation
	if not memo.strip_edges().is_empty():
		entry["memo"] = memo.strip_edges()
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã nạp %s Pi → %s INK." % [WalletWithdrawalEngine.pi_text(pi_amount), UiKit.token(ink)], "ink": ink, "entry": entry}


func swap(direction: String, amount: float) -> Dictionary:
	var error := validate_swap(direction, amount)
	if not error.is_empty():
		return {"ok": false, "message": error}
	var output := amount * WalletTypes.RATE_INK_PER_PI if direction == "pi_to_leaf" else amount / WalletTypes.RATE_INK_PER_PI
	var pi_equivalent := amount if direction == "pi_to_leaf" else output
	daily_used_pi = snappedf(daily_used_pi + pi_equivalent, 0.01)
	var entry: Dictionary
	if direction == "pi_to_leaf":
		pi_balance = snappedf(pi_balance - amount, 0.01)
		available_leaf = snappedf(available_leaf + output, 0.01)
		reserve_pi = snappedf(reserve_pi + amount, 0.01)
		reserve_leaf = snappedf(reserve_leaf - output, 0.01)
		entry = _entry(WalletTypes.TYPE_SWAP_IN, "Đổi %s Pi → %s INK" % [UiKit.token(amount), UiKit.token(output)], output, "INK", "Hoàn tất", "Quy đổi theo tỷ giá 1 Pi = 100 INK.")
	else:
		available_leaf = snappedf(available_leaf - amount, 0.01)
		pi_balance = snappedf(pi_balance + output, 0.01)
		reserve_pi = snappedf(reserve_pi - output, 0.01)
		reserve_leaf = snappedf(reserve_leaf + amount, 0.01)
		entry = _entry(WalletTypes.TYPE_SWAP_OUT, "Đổi %s INK → %s Pi" % [UiKit.token(amount), UiKit.token(output)], -amount, "INK", "Hoàn tất", "Quy đổi theo tỷ giá 100 INK = 1 Pi; Pi đối ứng được trừ từ quỹ dự trữ.")
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã quy đổi thành công.", "output": output, "entry": entry}


func validate_pi_withdrawal(amount: float, destination: String) -> String:
	return AppLanguage.t("Giao dịch Pi chưa được kết nối. Số dư không thay đổi.")


func request_pi_withdrawal(amount: float, destination: String) -> Dictionary:
	return {"ok": false, "message": "Cổng rút Pi chưa được kết nối; yêu cầu chưa được tạo."}


## Rút Pi về ví của tôi: chỉ trừ INK khả dụng, quy đổi 100 INK = 1 Pi,
# phí rút 0,01 Pi và thực nhận net_pi. INK đang khóa không bị đụng tới.
func validate_ink_withdrawal(ink_amount: float, destination: String) -> String:
	return AppLanguage.t("Giao dịch Pi chưa được kết nối. Số dư không thay đổi.")


func request_ink_withdrawal(ink_amount: float, destination: String) -> Dictionary:
	return {"ok": false, "message": AppLanguage.t("Giao dịch Pi chưa được kết nối. Số dư không thay đổi.")}


func funding_entries(filter_key: String = WalletWithdrawalEngine.FILTER_ALL) -> Array:
	return WalletWithdrawalEngine.funding_entries(ledger, filter_key)


## Tương thích lời gọi cũ; cố ý không tạo lịch sử hay thay đổi số dư.
func _seed_funding_history() -> void:
	return


func pay_translator_fee() -> Dictionary:
	return reserve_translation_pool()


func has_translation_pool_credit() -> bool:
	return translator_pool_credit >= 100.0


func reserve_translation_pool() -> Dictionary:
	if available_leaf < 100.0:
		return {"ok": false, "message": "Cần tối thiểu 100 INK khả dụng để gửi bản dịch vào bể kiểm duyệt."}
	available_leaf = snappedf(available_leaf - 100.0, 0.01)
	locked_leaf = snappedf(locked_leaf + 100.0, 0.01)
	translator_pool_locked_leaf = snappedf(translator_pool_locked_leaf + 100.0, 0.01)
	translator_pool_credit += 100.0
	var entry := _entry(WalletTypes.TYPE_TRANSLATOR_POOL, "Khóa bể kiểm duyệt bản dịch", -100.0, "INK", "Chờ gửi bản thử", "100 INK được khóa để lập bể thưởng kiểm duyệt; khoản này sẽ gắn với phiên khi gửi bản dịch.")
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã khóa 100 INK cho bể kiểm duyệt.", "entry": entry}


func stake_translator_application(application_id: String, story_title: String) -> Dictionary:
	if application_id.is_empty():
		return {"ok": false, "message": "Không tìm thấy mã hồ sơ ứng tuyển."}
	if translator_application_stakes.has(application_id):
		return {"ok": true, "message": "Cọc ứng tuyển đã được ghi nhận."}
	if available_leaf < APPLICANT_STAKE_INK:
		return {"ok": false, "message": "Hồ sơ chưa gửi. Cần tối thiểu %s INK khả dụng để cọc sau khi gửi đơn." % UiKit.token(APPLICANT_STAKE_INK)}
	available_leaf = snappedf(available_leaf - APPLICANT_STAKE_INK, 0.01)
	locked_leaf = snappedf(locked_leaf + APPLICANT_STAKE_INK, 0.01)
	translator_application_locked_leaf = snappedf(translator_application_locked_leaf + APPLICANT_STAKE_INK, 0.01)
	translator_application_stakes[application_id] = APPLICANT_STAKE_INK
	var entry := _entry(WalletTypes.TYPE_TRANSLATOR_POOL, "Cọc ứng tuyển dịch giả · %s" % story_title, -APPLICANT_STAKE_INK, "INK", "Cọc ứng tuyển · chờ tác giả", "%s INK được giữ trong cọc ứng tuyển (ESCROW) cho đến khi tác giả quyết định. Chỉ hồ sơ được chấp nhận mới dùng khoản này để trả công đánh giá." % UiKit.token(APPLICANT_STAKE_INK))
	entry["application_id"] = application_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã khóa cọc %s INK cho hồ sơ ứng tuyển." % UiKit.token(APPLICANT_STAKE_INK), "entry": entry}


func refund_translator_application(application_id: String, reason: String = "withdraw") -> bool:
	if not translator_application_stakes.has(application_id):
		return false
	var amount := float(translator_application_stakes[application_id])
	translator_application_stakes.erase(application_id)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	translator_application_locked_leaf = maxf(0.0, translator_application_locked_leaf - amount)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var status_text := "Đã rút đơn · cọc đã hoàn"
	var title_text := "Hoàn cọc ứng tuyển dịch giả"
	var detail_text := "Hồ sơ đã được rút trước khi tác giả phản hồi; %s INK trở lại số dư khả dụng." % UiKit.token(amount)
	if reason == "reject":
		status_text = "Tác giả từ chối · đã hoàn cọc"
		detail_text = "Hồ sơ không được chọn; %s INK cọc được hoàn đủ về số dư khả dụng." % UiKit.token(amount)
	elif reason == "waitlist":
		status_text = "Hết 30 ngày hàng chờ · đã hoàn cọc"
		title_text = "Hoàn cọc hàng chờ 30 ngày"
		detail_text = "Không được gọi thay thế trong 30 ngày; %s INK cọc được hoàn đủ về số dư khả dụng." % UiKit.token(amount)
	for entry in ledger:
		if str(entry.get("application_id", "")) == application_id:
			entry["status"] = status_text
			entry["detail"] = detail_text
			break
	_append(_entry(WalletTypes.TYPE_TRANSLATOR_POOL, title_text, amount, "INK", "Đã hoàn", detail_text))
	_save()
	return true


func forfeit_translator_application(application_id: String) -> bool:
	if not translator_application_stakes.has(application_id):
		return false
	var amount := float(translator_application_stakes[application_id])
	translator_application_stakes.erase(application_id)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	translator_application_locked_leaf = maxf(0.0, translator_application_locked_leaf - amount)
	for entry in ledger:
		if str(entry.get("application_id", "")) != application_id:
			continue
		entry["status"] = "Được chấp nhận · cọc đã dùng"
		entry["detail"] = "Hồ sơ được tác giả chấp nhận; %s INK cọc được dùng trả công đánh giá cho hội đồng bản ngữ và không hoàn lại." % UiKit.token(amount)
		break
	var settlement := _entry(
		WalletTypes.TYPE_TRANSLATOR_POOL,
		"Khấu trừ cọc ứng tuyển · đã chấp nhận",
		0.0,
		"INK",
		"Đã chốt",
		"%s INK cọc hồ sơ %s đã khấu trừ hoàn tất để trả công đánh giá; số dư khả dụng không thay đổi vì khoản cọc đã trừ khi nộp đơn." % [UiKit.token(amount), application_id]
	)
	settlement["application_id"] = application_id
	_append(settlement)
	_save()
	return true


## Rút đúng một phần quỹ đánh giá đã khóa để trả thưởng đánh giá.
# Không bao giờ trả quá số còn lại; phần trả về là số INK thực sự được tài trợ.
func consume_recruitment_pool(session_id: String, requested_leaf: float) -> float:
	if not recruitment_pool_stakes.has(session_id):
		return 0.0
	var available_in_pool := maxf(0.0, float(recruitment_pool_stakes[session_id]))
	var funded := snappedf(minf(maxf(0.0, requested_leaf), available_in_pool), 0.0001)
	if funded <= 0.0:
		return 0.0
	var remaining := snappedf(available_in_pool - funded, 0.0001)
	if remaining <= 0.00001:
		recruitment_pool_stakes.erase(session_id)
	else:
		recruitment_pool_stakes[session_id] = remaining
	recruitment_pool_locked_leaf = maxf(0.0, snappedf(recruitment_pool_locked_leaf - funded, 0.0001))
	locked_leaf = maxf(0.0, snappedf(locked_leaf - funded, 0.01))
	_save()
	changed.emit()
	return funded


func recruitment_pool_remaining(session_id: String) -> float:
	return maxf(0.0, float(recruitment_pool_stakes.get(session_id, 0.0)))


func commit_translator_application_to_review_pool(application_id: String, session_id: String) -> bool:
	if not translator_application_stakes.has(application_id):
		return false
	var amount := float(translator_application_stakes[application_id])
	translator_application_stakes.erase(application_id)
	translator_application_locked_leaf = maxf(0.0, translator_application_locked_leaf - amount)
	recruitment_pool_locked_leaf = snappedf(recruitment_pool_locked_leaf + amount, 0.0001)
	recruitment_pool_stakes[session_id] = snappedf(float(recruitment_pool_stakes.get(session_id, 0.0)) + amount, 0.0001)
	for entry in ledger:
		if str(entry.get("application_id", "")) != application_id:
			continue
		entry["status"] = "Được chấp nhận · cọc đã dùng, không hoàn lại"
		entry["detail"] = "%s INK cọc của hồ sơ được chấp nhận đã chuyển sang quỹ thưởng của phiên đánh giá mù 10 ngày và không hoàn lại." % UiKit.token(amount)
		entry["recruitment_session_id"] = session_id
		break
	_save()
	changed.emit()
	return true


func stake_recruitment_review(session_id: String, reviewer_id: String) -> Dictionary:
	var stake_key := "%s|%s" % [session_id, reviewer_id]
	if recruitment_review_stakes.has(stake_key):
		return {"ok": false, "message": "Bạn đã đặt cọc cho suất đánh giá này."}
	var stake := RECRUITMENT_REVIEWER_STAKE
	if available_leaf < stake:
		return {"ok": false, "message": "Cần %s INK khả dụng để nhận nhiệm vụ đánh giá." % UiKit.token(stake)}
	available_leaf = snappedf(available_leaf - stake, 0.01)
	locked_leaf = snappedf(locked_leaf + stake, 0.01)
	recruitment_pool_locked_leaf = snappedf(recruitment_pool_locked_leaf + stake, 0.0001)
	recruitment_pool_stakes[session_id] = snappedf(float(recruitment_pool_stakes.get(session_id, 0.0)) + stake, 0.0001)
	recruitment_review_stakes[stake_key] = stake
	var entry := _entry(WalletTypes.TYPE_REVIEW_STAKE, "Cọc đánh giá bản dịch tuyển dụng", -stake, "INK", "Đang khóa · phiên 10 ngày", "Cọc 2 INK gộp vào quỹ chung của phiên và được chia lại cho các lượt đánh giá hợp lệ theo trọng số tầng; mất nếu không gửi hoặc đánh giá sơ sài. Quỹ phiên = 200 INK cọc ứng viên cộng 2 INK mỗi lượt.")
	entry["recruitment_session_id"] = session_id
	entry["reviewer_id"] = reviewer_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã cọc 2 INK cho phiên đánh giá 10 ngày.", "entry": entry}


func settle_recruitment_review(session_id: String, reviewer_id: String, valid: bool, reward_leaf: float, reason: String) -> bool:
	var stake_key := "%s|%s" % [session_id, reviewer_id]
	if not recruitment_review_stakes.has(stake_key):
		return false
	var amount := float(recruitment_review_stakes[stake_key])
	recruitment_review_stakes.erase(stake_key)
	for entry in ledger:
		if str(entry.get("recruitment_session_id", "")) != session_id or str(entry.get("reviewer_id", "")) != reviewer_id:
			continue
		entry["status"] = "Đạt chuẩn · đã chia quỹ" if valid else "Không đạt · mất cọc"
		entry["detail"] = reason
		break
	var funded_reward := 0.0
	if valid:
		# Cọc 2 INK của lượt đạt chuẩn nằm trong quỹ chung; phần chia đã bao gồm nó.
		funded_reward = consume_recruitment_pool(session_id, reward_leaf)
		available_leaf = snappedf(available_leaf + funded_reward, 0.0001)
	if valid and funded_reward > 0.0:
		var reward_entry := _entry(WalletTypes.TYPE_REVIEW_POOL, "Nhận chia quỹ phiên đánh giá 10 ngày", funded_reward, "INK", "Đã chốt", "Đánh giá đúng chuẩn · %s. Nhận phần chia theo trọng số tầng từ quỹ 200 INK cọc ứng viên cộng 2 INK mỗi lượt đánh giá." % reason)
		reward_entry["recruitment_session_id"] = session_id
		_append(reward_entry)
	else:
		var forfeiture := _entry(WalletTypes.TYPE_REVIEW_POOL, "Mất cọc đánh giá tuyển dụng", 0.0, "INK", "Đã quyết toán · không hoàn", "Cọc 2 INK đã bị mất: %s" % reason)
		forfeiture["recruitment_session_id"] = session_id
		_append(forfeiture)
	_save()
	changed.emit()
	return true


func release_recruitment_review_stake(session_id: String, reviewer_id: String, status_text: String, detail_text: String) -> bool:
	var stake_key := "%s|%s" % [session_id, reviewer_id]
	if not recruitment_review_stakes.has(stake_key):
		return false
	var amount := float(recruitment_review_stakes[stake_key])
	recruitment_review_stakes.erase(stake_key)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	review_locked_leaf = maxf(0.0, review_locked_leaf - amount)
	recruitment_pool_locked_leaf = maxf(0.0, recruitment_pool_locked_leaf - amount)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	for entry in ledger:
		if str(entry.get("recruitment_session_id", "")) != session_id or str(entry.get("reviewer_id", "")) != reviewer_id:
			continue
		entry["status"] = status_text
		entry["detail"] = detail_text
		break
	var refund := _entry(WalletTypes.TYPE_REVIEW_POOL, "Hoàn cọc đánh giá bản dịch", amount, "INK", status_text, detail_text)
	refund["recruitment_session_id"] = session_id
	refund["reviewer_id"] = reviewer_id
	_append(refund)
	_save()
	changed.emit()
	return true


## Đóng quỹ ứng tuyển sau khi đã trả thưởng. Trả về phần còn lại để
# bên gọi ghi nhận vào quỹ dự phòng; không làm biến mất INK khỏi hệ thống.
func settle_recruitment_pool_base(session_id: String) -> float:
	if not recruitment_pool_stakes.has(session_id):
		return 0.0
	var amount := float(recruitment_pool_stakes[session_id])
	recruitment_pool_stakes.erase(session_id)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	recruitment_pool_locked_leaf = maxf(0.0, recruitment_pool_locked_leaf - amount)
	var entry := _entry(WalletTypes.TYPE_REVIEW_POOL, "Quỹ dư đối soát · phiên đánh giá", 0.0, "INK", "Đã đối soát", "Phần còn lại %s INK của quỹ (200 + 2N) INK được giữ ở quỹ dư đối soát; không phát sinh INK mới." % UiKit.token(amount))
	entry["recruitment_session_id"] = session_id
	entry["unallocated_leaf"] = amount
	entry["reconciliation_id"] = "RCN-RP-%s" % session_id
	_append(entry)
	_save()
	changed.emit()
	return amount


func bind_translation_pool(app_id: String) -> Dictionary:
	if translator_pools.has(app_id):
		return {"ok": true, "message": "Bể kiểm duyệt đã được gắn với phiên này."}
	if not has_translation_pool_credit():
		var result := reserve_translation_pool()
		if not bool(result.get("ok", false)):
			return result
	translator_pool_credit = maxf(0.0, translator_pool_credit - 100.0)
	translator_pools[app_id] = 100.0
	for entry in ledger:
		if str(entry.get("type", "")) == WalletTypes.TYPE_TRANSLATOR_POOL and str(entry.get("status", "")) == "Chờ gửi bản thử":
			entry["status"] = "Đang khóa bể · %s" % app_id
			entry["session_id"] = app_id
			break
	_save()
	return {"ok": true, "message": "Đã khóa bể 100 INK cho phiên dịch."}


func cancel_translation_pool_credit() -> void:
	if translator_pool_credit < 100.0:
		return
	translator_pool_credit -= 100.0
	locked_leaf = maxf(0.0, locked_leaf - 100.0)
	translator_pool_locked_leaf = maxf(0.0, translator_pool_locked_leaf - 100.0)
	available_leaf = snappedf(available_leaf + 100.0, 0.01)
	var entry := _entry(WalletTypes.TYPE_TRANSLATOR_POOL, "Hoàn cọc bể kiểm duyệt", 100.0, "INK", "Đã hoàn", "Gửi hồ sơ không thành công nên 100 INK chưa gắn phiên đã được hoàn lại.")
	_append(entry)
	_save()


func release_translation_pool(app_id: String, return_to_wallet: bool) -> void:
	if not translator_pools.has(app_id):
		return
	var amount := float(translator_pools[app_id])
	translator_pools.erase(app_id)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	translator_pool_locked_leaf = maxf(0.0, translator_pool_locked_leaf - amount)
	if return_to_wallet:
		available_leaf = snappedf(available_leaf + amount, 0.01)
	var label := "Hoàn bể kiểm duyệt · %s" % app_id if return_to_wallet else "Chốt bể kiểm duyệt · %s" % app_id
	var entry := _entry(WalletTypes.TYPE_TRANSLATOR_POOL, label, amount if return_to_wallet else -amount, "INK", "Đã chốt", "Bể 100 INK đã được đối soát theo kết quả phiên.")
	_append(entry)
	_save()


func settle_review_stake(session_id: String, on_time: bool, reward_leaf: float = 0.0) -> void:
	var stake_entry: Dictionary = {}
	for entry in ledger:
		if str(entry.get("type", "")) == WalletTypes.TYPE_REVIEW_STAKE and str(entry.get("session_id", "")) == session_id and str(entry.get("status", "")) == "Chờ chốt phiên":
			stake_entry = entry
			break
	if stake_entry.is_empty():
		return
	var stake := RECRUITMENT_REVIEWER_STAKE
	locked_leaf = maxf(0.0, locked_leaf - stake)
	review_locked_leaf = maxf(0.0, review_locked_leaf - stake)
	if on_time:
		available_leaf = snappedf(available_leaf + stake + reward_leaf, 0.01)
		stake_entry["status"] = "Đúng hạn · hoàn cọc"
		stake_entry["detail"] = "Đánh giá được gửi trong SLA; cọc 2 INK đã hoàn lại. Thưởng phiên: %s INK." % UiKit.token(reward_leaf)
		if reward_leaf > 0.0:
			_append(_entry(WalletTypes.TYPE_REVIEW_POOL, "Nhận thưởng phiên đánh giá", reward_leaf, "INK", "Đã chốt", "Thưởng chia từ quỹ 200 INK cọc ứng viên cộng 2 INK mỗi lượt đánh giá sau khi phiên đóng."))
	else:
		review_bonus_pool_leaf = snappedf(review_bonus_pool_leaf + stake, 0.01)
		stake_entry["status"] = "Quá SLA · chuyển vào bể"
		stake_entry["detail"] = "Không gửi trong SLA 3 giờ; cọc 2 INK được chuyển vào quỹ thưởng lượt hợp lệ và suất đã được phân phối lại."
		_append(_entry(WalletTypes.TYPE_REVIEW_POOL, "Cọc trễ chuyển vào bể thưởng", -stake, "INK", "Đã xử lý", "Hết SLA 3 giờ; suất đánh giá được mở lại cho người bản ngữ kế tiếp."))
	_save()
	changed.emit()


func cancel_review_stake(session_id: String) -> void:
	for entry in ledger:
		if str(entry.get("type", "")) != WalletTypes.TYPE_REVIEW_STAKE or str(entry.get("session_id", "")) != session_id or str(entry.get("status", "")) != "Chờ chốt phiên":
			continue
		var stake := RECRUITMENT_REVIEWER_STAKE
		locked_leaf = maxf(0.0, locked_leaf - stake)
		review_locked_leaf = maxf(0.0, review_locked_leaf - stake)
		available_leaf = snappedf(available_leaf + stake, 0.01)
		entry["status"] = "Đã hủy · hoàn cọc"
		entry["detail"] = "Nhận suất không thành công; cọc 2 INK được hoàn lại."
		_append(_entry(WalletTypes.TYPE_REVIEW_STAKE, "Hoàn cọc suất đánh giá", stake, "INK", "Đã hoàn", "Lời mời không còn khả dụng nên cọc được trả lại."))
		_save()
		return


func stake_review(session_id: String = "") -> Dictionary:
	var stake := RECRUITMENT_REVIEWER_STAKE
	if available_leaf < stake:
		return {"ok": false, "message": "Cần %s INK khả dụng để cọc phiên đánh giá." % UiKit.token(stake)}
	available_leaf = snappedf(available_leaf - stake, 0.01)
	locked_leaf = snappedf(locked_leaf + stake, 0.01)
	review_locked_leaf = snappedf(review_locked_leaf + stake, 0.01)
	var entry := _entry(WalletTypes.TYPE_REVIEW_STAKE, "Cọc đánh giá bản dịch", -stake, "INK", "Chờ chốt phiên", "2 INK chuyển sang số dư đang khóa và được hoàn riêng nếu hợp lệ. Thưởng đánh giá chia từ quỹ 200 INK cọc của ứng viên được chọn.")
	entry["session_id"] = session_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã cọc 2 INK; khoản cọc đang khóa đến khi chốt phiên.", "entry": entry}


func entries_for(filter_key: String) -> Array:
	var result: Array = []
	for entry in ledger:
		var type := str(entry.get("type", ""))
		var matches := filter_key == WalletTypes.FILTER_ALL
		if filter_key == WalletTypes.FILTER_SWAP:
			matches = type == WalletTypes.TYPE_SWAP_IN or type == WalletTypes.TYPE_SWAP_OUT
		elif filter_key == WalletTypes.FILTER_STAKE:
			matches = type == WalletTypes.TYPE_TRANSLATOR_FEE or type == WalletTypes.TYPE_TRANSLATOR_POOL or type == WalletTypes.TYPE_REVIEW_STAKE or type == WalletTypes.TYPE_REVIEW_POOL
		elif filter_key == WalletTypes.FILTER_EARNINGS:
			matches = type == WalletTypes.TYPE_UNLOCK_EARNING
		if matches:
			result.append(entry)
	return result


func _entry(type: String, label: String, change: float, unit: String, status: String, detail: String) -> Dictionary:
	var timestamp := Time.get_datetime_dict_from_system()
	return {
		"id": "%s-%04X" % [WalletWithdrawalEngine.id_prefix(type), randi() % 65536],
		"type": type,
		"label": label,
		"change": change,
		"unit": unit,
		"at": "%02d/%02d · %02d:%02d" % [int(timestamp.day), int(timestamp.month), int(timestamp.hour), int(timestamp.minute)],
		"at_unix": int(Time.get_unix_time_from_system()),
		"status": status,
		"detail": detail
	}


func _append(entry: Dictionary) -> void:
	ledger.push_front(entry)
	while ledger.size() > 100:
		ledger.pop_back()
	changed.emit()


func _reset_daily_if_needed() -> void:
	var today := Time.get_date_string_from_system()
	if daily_key != today:
		daily_key = today
		daily_used_pi = 0.0
		_save()


func _load() -> void:
	if not persist_enabled:
		return
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	available_leaf = float(parsed.get("available_leaf", available_leaf))
	locked_leaf = float(parsed.get("locked_leaf", locked_leaf))
	review_locked_leaf = float(parsed.get("review_locked_leaf", locked_leaf))
	translator_pool_locked_leaf = float(parsed.get("translator_pool_locked_leaf", 0.0))
	translator_application_locked_leaf = float(parsed.get("translator_application_locked_leaf", 0.0))
	recruitment_pool_locked_leaf = float(parsed.get("recruitment_pool_locked_leaf", 0.0))
	unlock_earnings_leaf = float(parsed.get("unlock_earnings_leaf", unlock_earnings_leaf))
	reserve_pi = float(parsed.get("reserve_pi", reserve_pi))
	reserve_leaf = float(parsed.get("reserve_leaf", reserve_leaf))
	daily_used_pi = float(parsed.get("daily_used_pi", daily_used_pi))
	daily_key = str(parsed.get("daily_key", daily_key))
	pending_withdraw_pi = float(parsed.get("pending_withdraw_pi", pending_withdraw_pi))
	translator_pool_credit = float(parsed.get("translator_pool_credit", translator_pool_credit))
	translator_pools = parsed.get("translator_pools", translator_pools)
	translator_application_stakes = parsed.get("translator_application_stakes", translator_application_stakes)
	recruitment_pool_stakes = parsed.get("recruitment_pool_stakes", recruitment_pool_stakes)
	recruitment_review_stakes = parsed.get("recruitment_review_stakes", recruitment_review_stakes)
	story_staked_leaf = float(parsed.get("story_staked_leaf", story_staked_leaf))
	story_staking_positions = parsed.get("story_staking_positions", story_staking_positions)
	story_staking_history = parsed.get("story_staking_history", story_staking_history)
	story_staking_time = int(parsed.get("story_staking_time", story_staking_time))
	story_staking_seeded = bool(parsed.get("story_staking_seeded", story_staking_seeded))
	tip_payout_leaf = float(parsed.get("tip_payout_leaf", tip_payout_leaf))
	content_tips = parsed.get("content_tips", content_tips)
	recipient_tip_balances = parsed.get("recipient_tip_balances", recipient_tip_balances)
	report_deposit_locked_leaf = float(parsed.get("report_deposit_locked_leaf", report_deposit_locked_leaf))
	moderation_stake_locked_leaf = float(parsed.get("moderation_stake_locked_leaf", moderation_stake_locked_leaf))
	appeal_deposit_locked_leaf = float(parsed.get("appeal_deposit_locked_leaf", appeal_deposit_locked_leaf))
	story_escrow_locked_leaf = float(parsed.get("story_escrow_locked_leaf", story_escrow_locked_leaf))
	story_escrows = parsed.get("story_escrows", story_escrows)
	story_escrow_seeded = bool(parsed.get("story_escrow_seeded", story_escrow_seeded))
	translator_escrow_locked_leaf = float(parsed.get("translator_escrow_locked_leaf", translator_escrow_locked_leaf))
	translator_escrows = parsed.get("translator_escrows", translator_escrows)
	penalty_fund_leaf = float(parsed.get("penalty_fund_leaf", penalty_fund_leaf))
	penalty_fund_history = parsed.get("penalty_fund_history", penalty_fund_history)
	recovery_debts = parsed.get("recovery_debts", recovery_debts)
	unlock_purchases = parsed.get("unlock_purchases", unlock_purchases)
	author_revenue_locked_leaf = float(parsed.get("author_revenue_locked_leaf", author_revenue_locked_leaf))
	author_revenue_locks = parsed.get("author_revenue_locks", author_revenue_locks)
	review_bonus_pool_leaf = float(parsed.get("review_bonus_pool_leaf", review_bonus_pool_leaf))
	var saved_ledger: Variant = parsed.get("ledger", ledger)
	if typeof(saved_ledger) == TYPE_ARRAY:
		ledger = saved_ledger


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({
			"available_leaf": available_leaf,
			"locked_leaf": locked_leaf,
			"review_locked_leaf": review_locked_leaf,
			"translator_pool_locked_leaf": translator_pool_locked_leaf,
			"translator_application_locked_leaf": translator_application_locked_leaf,
			"recruitment_pool_locked_leaf": recruitment_pool_locked_leaf,
			"unlock_earnings_leaf": unlock_earnings_leaf,
			"reserve_pi": reserve_pi,
			"reserve_leaf": reserve_leaf,
			"daily_used_pi": daily_used_pi,
			"daily_key": daily_key,
			"pending_withdraw_pi": pending_withdraw_pi,
			"translator_pool_credit": translator_pool_credit,
			"translator_pools": translator_pools,
			"translator_application_stakes": translator_application_stakes,
			"recruitment_pool_stakes": recruitment_pool_stakes,
			"recruitment_review_stakes": recruitment_review_stakes,
			"story_staked_leaf": story_staked_leaf,
			"story_staking_positions": story_staking_positions,
			"story_staking_history": story_staking_history,
			"story_staking_time": story_staking_time,
			"story_staking_seeded": story_staking_seeded,
			"tip_payout_leaf": tip_payout_leaf,
			"content_tips": content_tips,
			"recipient_tip_balances": recipient_tip_balances,
			"report_deposit_locked_leaf": report_deposit_locked_leaf,
			"moderation_stake_locked_leaf": moderation_stake_locked_leaf,
			"appeal_deposit_locked_leaf": appeal_deposit_locked_leaf,
			"story_escrow_locked_leaf": story_escrow_locked_leaf,
			"story_escrows": story_escrows,
			"story_escrow_seeded": story_escrow_seeded,
			"translator_escrow_locked_leaf": translator_escrow_locked_leaf,
			"translator_escrows": translator_escrows,
			"penalty_fund_leaf": penalty_fund_leaf,
			"penalty_fund_history": penalty_fund_history,
			"recovery_debts": recovery_debts,
			"unlock_purchases": unlock_purchases,
			"author_revenue_locked_leaf": author_revenue_locked_leaf,
			"author_revenue_locks": author_revenue_locks,
			"review_bonus_pool_leaf": review_bonus_pool_leaf,
			"ledger": ledger
		}))
		file.close()
	if store != null:
		store.tokens["PI"] = pi_balance
		store.call("_save")
func stake_story_position(position: Dictionary) -> Dictionary:
	var amount := float(position.get("amount_leaf", 0.0))
	var position_id := str(position.get("id", ""))
	if amount <= 0.0 or position_id.is_empty():
		return {"ok": false, "message": "Thông tin vị thế stake không hợp lệ."}
	if amount > available_leaf:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ."}
	for existing in story_staking_positions:
		if str(existing.get("id", "")) == position_id:
			return {"ok": false, "message": "Mã vị thế stake đã tồn tại."}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	locked_leaf = snappedf(locked_leaf + amount, 0.01)
	story_staked_leaf = snappedf(story_staked_leaf + amount, 0.01)
	story_staking_positions.push_front(position)
	var entry := _entry("story_stake", "Stake INK · %s" % str(position.get("story_title", "Tác phẩm")), -amount, "INK", "Đang stake", "Vai trò %s · kỳ hạn %d ngày; gốc được hoàn đủ khi đáo hạn." % ["Tác giả" if str(position.get("role", "")) == "author" else "Độc giả", int(position.get("duration_days", 1))])
	entry["stake_id"] = position_id
	entry["story_id"] = str(position.get("story_id", ""))
	_append(entry)
	_save()
	return {"ok": true, "entry": entry}

func auto_refund_story_position(position: Dictionary, refunded_at: int) -> bool:
	var position_id := str(position.get("id", ""))
	if position_id.is_empty(): return false
	for entry in ledger:
		if str(entry.get("type", "")) == "AUTO_UNSTAKE_REFUND" and str(entry.get("stake_id", "")) == position_id:
			return false
	var amount := float(position.get("amount_leaf", 0.0))
	available_leaf = snappedf(available_leaf + amount, 0.01)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	story_staked_leaf = maxf(0.0, story_staked_leaf - amount)
	var refund := _entry("AUTO_UNSTAKE_REFUND", "Tự động hoàn stake · %s" % str(position.get("story_title", "Tác phẩm")), amount, "INK", "Đã hoàn 100%", "Đã hoàn lại nguyên gốc stake; không có INK thưởng hoặc lãi phát sinh.")
	refund["stake_id"] = position_id
	refund["story_id"] = str(position.get("story_id", ""))
	refund["refunded_at"] = refunded_at
	_append(refund)
	return true

func unlock_chapter_leaf(chapter: Dictionary, price_leaf: float) -> Dictionary:
	if store == null or chapter.is_empty():
		return {'ok': false, 'message': 'Không tìm thấy chương cần mở khóa.'}
	var chapter_id := str(chapter.get('id', ''))
	if chapter_id.is_empty():
		return {'ok': false, 'message': 'Mã chương không hợp lệ.'}
	if store.is_unlocked(chapter_id):
		return {'ok': true, 'message': 'Chương đã được mở khóa trước đó.'}
	var story: Dictionary = store.story_by_id(str(chapter.get('story_id', '')))
	if store.has_method('is_story_author') and bool(store.call('is_story_author', story)):
		return {'ok': true, 'owner_access': true, 'message': 'Tác giả có thể đọc miễn phí chương này.'}
	var split := chapter_revenue_split(chapter)
	if bool(split.get('unset', false)):
		return {'ok': false, 'code': 'split_unset', 'message': 'Chưa chốt tỷ lệ chia cho bản dịch này. Bản dịch chỉ mở khóa sau khi tin tuyển có tỷ lệ và tác giả đã chọn dịch giả.'}
	var amount := snappedf(maxf(0.0, price_leaf), 0.01)
	if amount <= 0.0:
		return {'ok': false, 'message': 'Chương này không cần mở khóa bằng INK.'}
	if amount > available_leaf + 0.000001:
		return {'ok': false, 'message': 'Số dư INK khả dụng không đủ.'}
	var inviter_id := local_inviter_id()
	var has_inviter := not inviter_id.is_empty()
	available_leaf = snappedf(available_leaf - amount, 0.01)
	unlock_earnings_leaf = snappedf(unlock_earnings_leaf + amount, 0.01)
	store.unlocks[chapter_id] = true
	var chapter_label := "Chương %d · %s" % [int(chapter.get('index', 0)), str(chapter.get('title', 'Bản dịch'))]
	var purchase := record_unlock_purchase(story, chapter, chapter_label, amount)
	purchase['split'] = split.duplicate(true)
	purchase['has_inviter'] = has_inviter
	_credit_chapter_revenue(story, amount, split, chapter_label, has_inviter, str(purchase.get('id', '')), int(purchase.get('at', 0)))
	var commission: Dictionary = {}
	if has_inviter and invite_state != null and invite_state.has_method('record_purchase'):
		commission = invite_state.call('record_purchase', local_user_id(), story, chapter, str(purchase.get('id', '')), amount, int(purchase.get('at', 0)), chapter_label)
		if not commission.is_empty():
			purchase['inviter_account_id'] = inviter_id
			purchase['inviter_ink'] = float(commission.get('commission_ink', 0.0))
	var entry := _entry('chapter_unlock_leaf', 'Mở khóa chương %d · %s' % [int(chapter.get('index', 0)), str(story.get('title', 'Tác phẩm'))], -amount, 'INK', 'Đã mở khóa', split_detail_text(amount, split, has_inviter))
	entry['chapter_id'] = chapter_id
	entry['story_id'] = str(chapter.get('story_id', ''))
	entry['chapter_label'] = chapter_label
	entry['purchase_id'] = str(purchase.get('id', ''))
	entry['split'] = split
	entry['editor'] = split_detail_text(amount, split, has_inviter)
	if not commission.is_empty():
		entry['inviter_account_id'] = inviter_id
		entry['inviter_ink'] = float(commission.get('commission_ink', 0.0))
	_append(entry)
	store.call('_save')
	_save()
	changed.emit()
	return {'ok': true, 'message': 'Đã mở khóa chương bằng %s INK.' % UiKit.token(amount), 'entry': entry}


func chapter_revenue_split(chapter: Dictionary) -> Dictionary:
	var edition := str(chapter.get('edition_code', 'vi'))
	if edition.is_empty() or edition == 'vi':
		return {'author_pct': 90.0, 'translator_pct': 0.0, 'platform_pct': 10.0, 'edition': 'vi', 'translator': '', 'settled': true}
	var story_id := str(chapter.get('story_id', ''))
	if store != null:
		for translation in store.translator_author_translations():
			if str(translation.get('story_id', '')) != story_id or str(translation.get('code', '')) != edition:
				continue
			var locked_split: Dictionary = translation.get('revenue_split', {})
			if locked_split.is_empty():
				continue
			return _normalized_chapter_split(
				float(locked_split.get('author_pct', 90.0)),
				float(locked_split.get('translator_pct', 0.0)),
				edition,
				str(translation.get('translator', ''))
			)
		for post in store.translator_hiring_posts():
			if str(post.get('story_id', '')) != story_id or str(post.get('code', '')) != edition:
				continue
			if not post.has('translator_pct'):
				continue
			var share := float(post.get('translator_pct', 30.0))
			return _normalized_chapter_split(float(post.get('author_pct', 90.0 - share)), share, edition, '')
	# Bản dịch phải sinh ra từ tin tuyển có tỷ lệ đã chốt; không tự áp 60/30.
	return {'unset': true, 'edition': edition, 'translator': ''}


func _normalized_chapter_split(_author_pct: float, translator_pct: float, edition: String, translator_name: String) -> Dictionary:
	# Nền tảng luôn 10%; 90% còn lại chia cho tác giả và dịch giả theo tỷ lệ tác giả đã chốt khi tuyển.
	var translator_share := clampf(translator_pct, 0.0, 80.0)
	var author_share := 90.0 - translator_share
	return {
		'author_pct': snappedf(author_share, 0.01),
		'translator_pct': snappedf(translator_share, 0.01),
		'platform_pct': 10.0,
		'edition': edition,
		'translator': translator_name,
		'settled': true
	}


## Tỷ lệ đã chốt cho bản dịch này hay chưa; bản gốc luôn sẵn sàng (90/10).
func chapter_split_ready(chapter: Dictionary) -> bool:
	return not bool(chapter_revenue_split(chapter).get('unset', false))


## Dịch giả đang có hợp đồng ACTIVE với đúng tác phẩm và đang trong 90 ngày
# khóa doanh thu thì phần của họ phải đi vào khoản khóa, không vào khả dụng.
# Hồ sơ mô phỏng của người khác không kích hoạt khóa của tài khoản hiện tại.
func should_lock_translation_revenue(story: Dictionary, translator_name: String) -> bool:
	if store == null or wallet_vault == null or story.is_empty():
		return false
	var wanted_name := translator_name.strip_edges()
	if wanted_name.is_empty():
		return false
	var story_id := str(story.get("id", ""))
	if story_id.is_empty():
		return false
	var now := int(Time.get_unix_time_from_system())
	for contract in store.translator_contracts():
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(contract.get("story_id", "")) != story_id:
			continue
		if str(contract.get("translator", "")).strip_edges() != wanted_name:
			continue
		var lock_until := int(contract.get("revenue_lock_until", 0))
		if lock_until > 0 and now >= lock_until:
			continue
		var application_id := str(contract.get("application_id", ""))
		for application in store.translator_hiring_applications():
			if str(application.get("id", "")) != application_id:
				continue
			if bool(application.get("demo", false)):
				break
			return true
	return false


## Mã người mời của tài khoản đang đăng nhập (rỗng nếu chưa liên kết mã).
func local_inviter_id() -> String:
	if invite_state == null or not invite_state.has_method('inviter_for'):
		return ""
	return str(invite_state.call('inviter_for', local_user_id())).strip_edges()


func _credit_chapter_revenue(story: Dictionary, amount: float, split: Dictionary, chapter_label: String = "", has_inviter: bool = false, purchase_id: String = "", purchased_at: int = 0) -> void:
	if store == null or story.is_empty() or amount <= 0.0:
		return
	var shares := chapter_revenue_amounts(amount, split, has_inviter)
	var author_ink := float(shares.get('author_ink', 0.0))
	var translator_ink := float(shares.get('translator_ink', 0.0))
	var platform_ink := float(shares.get('platform_ink', 0.0))
	var platform_fee_ink := float(shares.get('platform_base_ink', platform_ink + float(shares.get('inviter_ink', 0.0))))
	var inviter_ink := float(shares.get('inviter_ink', 0.0))
	var translator_name := str(split.get('translator', '')).strip_edges()
	var story_author := str(story.get('author', '')).strip_edges()
	var author_account_id := str(story.get('author_user_id', story.get('author_account_id', story.get('author_id', '')))).strip_edges()
	if author_account_id.is_empty() and store.has_method('author_account_id'):
		author_account_id = str(store.call('author_account_id', story_author)).strip_edges()
	var author_is_local := author_ink > 0.0 and not story_author.is_empty() and story_author == local_author_name()
	var author_wallet_credited := false
	var author_wallet: Variant = null
	if author_ink > 0.0 and author_wallet_resolver.is_valid() and not author_account_id.is_empty():
		author_wallet = author_wallet_resolver.call(author_account_id)
	if author_wallet != null and author_wallet.has_method('credit_author_revenue'):
		var credit_result: Variant = author_wallet.call('credit_author_revenue', story, author_ink, chapter_label)
		author_wallet_credited = typeof(credit_result) == TYPE_DICTIONARY and bool(credit_result.get('ok', false))
		if not author_wallet_credited:
			push_warning("Không ghi được doanh thu mở khóa vào ví tác giả '%s': %s" % [
				story_author,
				str(credit_result.get('message', 'Ví tác giả từ chối khoản ghi nhận.')) if typeof(credit_result) == TYPE_DICTIONARY else "Kết quả ghi nhận không hợp lệ."
			])
	elif author_is_local:
		var credit_result := credit_author_revenue(story, author_ink, chapter_label)
		author_wallet_credited = bool(credit_result.get('ok', false))
		if not author_wallet_credited:
			push_warning("Không ghi được doanh thu mở khóa vào ví tác giả đang đăng nhập '%s': %s" % [
				story_author,
				str(credit_result.get('message', 'Ví tác giả từ chối khoản ghi nhận.'))
			])
	elif author_ink > 0.0 and author_wallet_resolver.is_valid():
		push_warning("Không tìm thấy ví mô phỏng cho tác giả '%s'; khoản chia sẽ được giữ trong holding." % story_author)
	if translator_ink > 0.0 and should_lock_translation_revenue(story, translator_name):
		if store.has_method('credit_chapter_revenue'):
			store.call('credit_chapter_revenue', story, 0.0 if author_wallet_credited else author_ink, translator_name, 0.0, platform_ink, amount, author_ink, purchase_id, chapter_label, local_user_id(), platform_fee_ink, inviter_ink, purchased_at)
		wallet_vault.lock_translation_revenue(story, translator_name, translator_ink, chapter_label)
		return
	if store.has_method('credit_chapter_revenue'):
		store.call('credit_chapter_revenue', story, 0.0 if author_wallet_credited else author_ink, translator_name, translator_ink, platform_ink, amount, author_ink, purchase_id, chapter_label, local_user_id(), platform_fee_ink, inviter_ink, purchased_at)


func split_detail_text(amount: float, split: Dictionary, has_inviter: bool = false) -> String:
	if bool(split.get('unset', false)):
		return "Chưa chốt tỷ lệ chia cho bản dịch này."
	var shares := chapter_revenue_amounts(amount, split, has_inviter)
	var author_pct := float(split.get('author_pct', 90.0))
	var translator_pct := float(split.get('translator_pct', 0.0))
	var platform_pct := float(split.get('platform_pct', 10.0))
	var parts := PackedStringArray()
	parts.append("Tác giả %s%% (%s INK)" % [UiKit.token(author_pct), UiKit.token(float(shares.get('author_ink', 0.0)))])
	if translator_pct > 0.0:
		parts.append("Dịch giả %s%% (%s INK)" % [UiKit.token(translator_pct), UiKit.token(float(shares.get('translator_ink', 0.0)))])
	if float(shares.get('inviter_ink', 0.0)) > 0.0:
		parts.append("Người mời 1%% (%s INK)" % UiKit.token(float(shares.get('inviter_ink', 0.0))))
		parts.append("Nền tảng %s%% (%s INK)" % [UiKit.token(platform_pct - 1.0), UiKit.token(float(shares.get('platform_ink', 0.0)))])
	else:
		parts.append("Nền tảng %s%% (%s INK)" % [UiKit.token(platform_pct), UiKit.token(float(shares.get('platform_ink', 0.0)))])
	return "Đã trừ %s INK từ số dư khả dụng. Chia doanh thu: %s." % [UiKit.token(amount), " · ".join(parts)]


## Chia một khoản mở khóa theo tỷ lệ đã chốt. Dịch giả và nền tảng làm tròn
# xuống 0,01 INK; phần dư cộng cho tác giả để tổng luôn đúng bằng số INK thu.
## Chia một khoản mở khóa. Khi người mua có mã mời, 1% giá mở khóa được trích
# từ đúng 10% phí nền tảng (tối đa bằng phần phí đó); phần 90% của tác giả và
# dịch giả cùng phần dư lẻ về tác giả giữ nguyên như trước, nên tổng luôn đúng.
func chapter_revenue_amounts(amount: float, split: Dictionary, has_inviter: bool = false) -> Dictionary:
	var total := snappedf(maxf(0.0, amount), 0.01)
	var total_cents := int(round(total * 100.0))
	var translator_pct := float(split.get('translator_pct', 0.0))
	var platform_pct := float(split.get('platform_pct', 10.0))
	var translator_cents := int(floor(float(total_cents) * translator_pct / 100.0))
	var platform_base_cents := int(floor(float(total_cents) * platform_pct / 100.0))
	var inviter_cents := 0
	if has_inviter:
		inviter_cents = mini(platform_base_cents, int(floor(float(total_cents) * InviteState.COMMISSION_PCT / 100.0)))
	var platform_cents := platform_base_cents - inviter_cents
	var translator_ink := float(translator_cents) / 100.0
	var inviter_ink := float(inviter_cents) / 100.0
	var platform_ink := float(platform_cents) / 100.0
	var author_ink := snappedf(maxf(0.0, total - translator_ink - float(platform_base_cents) / 100.0), 0.01)
	return {
		'amount_ink': total,
		'author_ink': author_ink,
		'translator_ink': translator_ink,
		'platform_ink': platform_ink,
		'inviter_ink': inviter_ink,
		'platform_base_ink': float(platform_base_cents) / 100.0,
		'has_inviter': has_inviter
	}


func tip_content(story: Dictionary, recipient_role: String, recipient_name: String, amount_leaf: float) -> Dictionary:
	if store == null or story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện để gửi tip."}
	if recipient_role != "author" and recipient_role != "translator":
		return {"ok": false, "message": "Chọn người nhận tip: Tác giả hoặc Dịch giả."}
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Số INK tip phải lớn hơn 0."}
	if amount > available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ để tip %s INK." % UiKit.token(amount)}
	var role_label := "Tác giả" if recipient_role == "author" else "Dịch giả"
	available_leaf = snappedf(available_leaf - amount, 0.01)
	tip_payout_leaf = snappedf(tip_payout_leaf + amount, 0.01)
	var entry := _entry("tip_" + recipient_role, "Tip %s · %s" % [role_label, str(story.get("title", "Tác phẩm"))], -amount, "INK", "Đã chuyển", "%s INK chuyển trực tiếp cho %s; không phát sinh INK thưởng." % [UiKit.token(amount), recipient_name])
	entry["story_id"] = str(story.get("id", ""))
	entry["recipient_role"] = recipient_role
	entry["recipient"] = recipient_name
	_append(entry)
	var tip_key := _tip_key(recipient_role, recipient_name)
	recipient_tip_balances[tip_key] = snappedf(float(recipient_tip_balances.get(tip_key, 0.0)) + amount, 0.01)
	content_tips.push_front({
		"id": str(entry.get("id", "")),
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"role": recipient_role,
		"recipient": recipient_name,
		"amount_leaf": amount,
		"at": int(Time.get_unix_time_from_system())
	})
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã tip %s INK cho %s." % [UiKit.token(amount), recipient_name], "entry": entry}


func _tip_key(recipient_role: String, recipient_name: String) -> String:
	return recipient_role + "|" + recipient_name


func recipient_tip_total(recipient_role: String, recipient_name: String) -> float:
	return float(recipient_tip_balances.get(_tip_key(recipient_role, recipient_name), 0.0))


func recipient_tip_history(recipient_role: String, recipient_name: String, limit: int = 3) -> Array:
	var rows: Array = []
	for tip in content_tips:
		if str(tip.get("role", "")) == recipient_role and str(tip.get("recipient", "")) == recipient_name:
			rows.append(tip)
			if rows.size() >= limit:
				break
	return rows


func deposit_report(story: Dictionary, reason: String, evidence: String, chapter_numbers: String, scope: String = "story") -> Dictionary:
	if store == null or story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện để tố cáo."}
	if reason not in ["Nội dung cấm", "Đạo nhái", "Vi phạm bản quyền"]:
		return {"ok": false, "message": "Chọn một nhóm lỗi hợp lệ."}
	if scope not in ["story", "chapter"]:
		return {"ok": false, "message": "Chọn phạm vi tố cáo: cả bộ truyện hoặc một chương."}
	if scope == "chapter" and chapter_numbers.strip_edges().is_empty():
		return {"ok": false, "message": "Chọn chương cụ thể cần tố cáo."}
	if evidence.strip_edges().length() < 12:
		return {"ok": false, "message": "Bằng chứng cần ít nhất 12 ký tự để hội đồng đối chiếu."}
	var story_id := str(story.get("id", ""))
	var user_id := local_user_id()
	if store.is_reported(story_id, user_id):
		return {"ok": false, "message": "Tài khoản này đã gửi tố cáo cho truyện này; chờ hội đồng kết luận."}
	var deposit := StoryDetailData.REPORT_DEPOSIT_INK
	if deposit > available_leaf + 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc tố cáo; số dư khả dụng không đủ." % UiKit.token(deposit)}
	available_leaf = snappedf(available_leaf - deposit, 0.01)
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf + deposit, 0.01)
	var scope_label := "cả bộ truyện" if scope == "story" else chapter_numbers.strip_edges()
	var entry := _entry("report_deposit", "Cọc tố cáo · %s" % str(story.get("title", "Tác phẩm")), -deposit, "INK", "Đang xem xét", "Phạm vi: %s. Cọc %s INK. Tố cáo đúng: hoàn cọc và chia 20%% từ cọc 1.000 INK của tác phẩm vi phạm. Tố cáo sai: mất cọc." % [scope_label, UiKit.token(deposit)])
	entry["story_id"] = story_id
	_append(entry)
	store.report(story_id, reason, {
		"deposit_leaf": deposit,
		"evidence": evidence.strip_edges(),
		"chapter_numbers": chapter_numbers.strip_edges(),
		"scope": scope,
		"reporter": StoryStakingData.CURRENT_ACCOUNT,
		"reporter_user_id": user_id,
		"status": "Đang xem xét"
	})
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã gửi tố cáo · cọc %s INK đang được giữ." % UiKit.token(deposit), "entry": entry}


func lock_report_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Mức cọc tố cáo không hợp lệ."}
	if amount > available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ để đặt cọc %s INK." % UiKit.token(amount)}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf + amount, 0.01)
	var entry := _entry("report_deposit", label, -amount, "INK", "Đang giữ cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã giữ cọc %s INK." % UiKit.token(amount), "entry": entry}


## Cọc tố cáo còn giữ cho một vụ việc, tính từ sổ cái. Dùng để đối soát khi
## trường tổng report_deposit_locked_leaf bị lệch (dữ liệu cũ hoặc tải lại ví).
func report_deposit_outstanding_for_case(case_id: String) -> float:
	if case_id.is_empty():
		return 0.0
	var locked := 0.0
	for raw in ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("case_id", "")) != case_id:
			continue
		var entry_type := str(entry.get("type", ""))
		if entry_type == "report_deposit":
			locked += absf(float(entry.get("change", 0.0)))
		elif entry_type == "report_deposit_refund":
			locked -= absf(float(entry.get("change", 0.0)))
		elif entry_type == "report_deposit_forfeit":
			locked -= absf(float(entry.get("fund_ink", entry.get("change", 0.0))))
	return snappedf(maxf(0.0, locked), 0.01)


## Tổng INK đã thực sự hoàn về ví cho một vụ việc (chỉ tính bút toán cộng tiền).
func credited_report_refund_for_case(case_id: String) -> float:
	if case_id.is_empty():
		return 0.0
	var credited := 0.0
	for raw in ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("type", "")) != "report_deposit_refund":
			continue
		if str(entry.get("case_id", "")) != case_id:
			continue
		credited += maxf(0.0, float(entry.get("change", 0.0)))
	return snappedf(credited, 0.01)


func lock_moderation_stake(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Cọc kiểm duyệt phải lớn hơn 0 INK."}
	if amount > available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ cho cọc kiểm duyệt %s INK." % UiKit.token(amount)}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	moderation_stake_locked_leaf = snappedf(moderation_stake_locked_leaf + amount, 0.01)
	var entry := _entry("moderation_stake", label, -amount, "INK", "Đang giữ cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã đặt cọc kiểm duyệt %s INK." % UiKit.token(amount), "entry": entry}


func moderation_stake_outstanding_for_case(case_id: String) -> float:
	if case_id.is_empty():
		return 0.0
	var outstanding := 0.0
	for raw in ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("case_id", "")) != case_id:
			continue
		match str(entry.get("type", "")):
			"moderation_stake":
				outstanding += absf(float(entry.get("change", 0.0)))
			"moderation_stake_refund":
				outstanding -= absf(float(entry.get("change", 0.0)))
			"moderation_stake_forfeit":
				outstanding -= absf(float(entry.get("fund_ink", entry.get("change", 0.0))))
	return snappedf(maxf(0.0, outstanding), 0.01)


func credited_moderation_refund_for_case(case_id: String) -> float:
	if case_id.is_empty():
		return 0.0
	var credited := 0.0
	for raw in ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("type", "")) == "moderation_stake_refund" and str(entry.get("case_id", "")) == case_id:
			credited += maxf(0.0, float(entry.get("change", 0.0)))
	return snappedf(credited, 0.01)


func release_report_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var requested := snappedf(amount_leaf, 0.01)
	if requested <= 0.0:
		return {"ok": false, "message": "Không có cọc tố cáo đang giữ để hoàn."}
	# Chống hoàn hai lần cho cùng một vụ việc.
	if credited_report_refund_for_case(case_id) + 0.0001 >= requested:
		return {"ok": true, "message": "Cọc tố cáo của vụ này đã được hoàn trước đó.", "amount_ink": 0.0, "already_refunded": true}
	# Tự đối soát: nếu trường tổng bị thiếu so với sổ cái (ví cũ, tải lại,
	# hoặc lần hoàn trước thất bại giữa chừng) thì khôi phục phần đang giữ
	# trước khi chuyển về số dư khả dụng. Không tạo thêm INK.
	var outstanding := report_deposit_outstanding_for_case(case_id)
	if outstanding > report_deposit_locked_leaf + 0.0001:
		report_deposit_locked_leaf = outstanding
	var amount := snappedf(minf(requested, report_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không tìm thấy cọc tố cáo đang giữ trong ví cho vụ này.", "amount_ink": 0.0}
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf - amount, 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("report_deposit_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK cọc tố cáo." % UiKit.token(amount), "entry": entry, "amount_ink": amount}


func release_moderation_stake(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var requested := snappedf(amount_leaf, 0.01)
	if requested <= 0.0:
		return {"ok": false, "message": "Không có cọc kiểm duyệt đang giữ để hoàn.", "amount_ink": 0.0}
	if not case_id.is_empty() and credited_moderation_refund_for_case(case_id) + 0.0001 >= requested:
		return {"ok": true, "message": "Cọc kiểm duyệt của vụ này đã được hoàn trước đó.", "amount_ink": 0.0, "already_refunded": true}
	var outstanding := moderation_stake_outstanding_for_case(case_id) if not case_id.is_empty() else moderation_stake_locked_leaf
	if outstanding > moderation_stake_locked_leaf + 0.0001:
		moderation_stake_locked_leaf = outstanding
	var amount := snappedf(minf(requested, minf(outstanding, moderation_stake_locked_leaf)), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không tìm thấy cọc kiểm duyệt đang giữ trong ví cho vụ này.", "amount_ink": 0.0}
	moderation_stake_locked_leaf = snappedf(moderation_stake_locked_leaf - amount, 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("moderation_stake_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK cọc kiểm duyệt." % UiKit.token(amount), "entry": entry, "amount_ink": amount}


func forfeit_report_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), report_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc tố cáo để tịch thu."}
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf - amount, 0.01)
	_fund_penalty(amount, label, case_id, "report_deposit_forfeit")
	var entry := _entry("report_deposit_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
	entry["fund_ink"] = amount
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc tố cáo." % UiKit.token(amount), "entry": entry}


func forfeit_moderation_stake(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var requested := snappedf(amount_leaf, 0.01)
	var outstanding := moderation_stake_outstanding_for_case(case_id) if not case_id.is_empty() else moderation_stake_locked_leaf
	if outstanding > moderation_stake_locked_leaf + 0.0001:
		moderation_stake_locked_leaf = outstanding
	var amount := snappedf(minf(requested, minf(outstanding, moderation_stake_locked_leaf)), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc kiểm duyệt để tịch thu."}
	moderation_stake_locked_leaf = snappedf(moderation_stake_locked_leaf - amount, 0.01)
	_fund_penalty(amount, label, case_id, "moderation_stake_forfeit")
	var entry := _entry("moderation_stake_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
	entry["fund_ink"] = amount
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc kiểm duyệt." % UiKit.token(amount), "entry": entry}


func lock_appeal_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Mức cọc khiếu nại không hợp lệ."}
	if amount > available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ để đặt cọc khiếu nại %s INK." % UiKit.token(amount)}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	appeal_deposit_locked_leaf = snappedf(appeal_deposit_locked_leaf + amount, 0.01)
	var entry := _entry("appeal_deposit", label, -amount, "INK", "Đang giữ cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã giữ cọc khiếu nại %s INK." % UiKit.token(amount), "entry": entry}


func release_appeal_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), appeal_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc khiếu nại đang giữ để hoàn."}
	appeal_deposit_locked_leaf = snappedf(appeal_deposit_locked_leaf - amount, 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("appeal_deposit_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK cọc khiếu nại." % UiKit.token(amount), "entry": entry}


func forfeit_appeal_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), appeal_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc khiếu nại để tịch thu."}
	appeal_deposit_locked_leaf = snappedf(appeal_deposit_locked_leaf - amount, 0.01)
	_fund_penalty(amount, label, case_id, "appeal_deposit_forfeit")
	var entry := _entry("appeal_deposit_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
	entry["fund_ink"] = amount
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc khiếu nại." % UiKit.token(amount), "entry": entry}


## Tịch thu cọc chất lượng bản dịch (100 INK) và đổ thẳng vào quỹ phạt để chia
# 20% người tố cáo / 80% kiểm duyệt viên ngay trong cùng một giao dịch.
func forfeit_translation_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), appeal_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc chất lượng bản dịch để tịch thu.", "amount_ink": 0.0}
	appeal_deposit_locked_leaf = snappedf(appeal_deposit_locked_leaf - amount, 0.01)
	_fund_penalty(amount, label, case_id, "translation_quality_deposit")
	var entry := _entry("translation_deposit_forfeit", label, 0.0, "INK", "Đã tịch thu vào quỹ phạt", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc chất lượng bản dịch." % UiKit.token(amount), "amount_ink": amount, "entry": entry}


func local_user_id() -> String:
	if not simulation_user_id.is_empty():
		return simulation_user_id
	if store != null:
		var value: Variant = store.get("current_account_id")
		if value != null and str(value).strip_edges() != "":
			return str(value).strip_edges()
	return ""


## Quỹ phạt: nơi nhận toàn bộ INK bị tịch thu (ký quỹ truyện, cọc khiếu nại,
# cọc tố cáo sai, cọc kiểm duyệt sai). Mọi khoản thưởng 20% / 80% và mọi khoản
# hoàn tiền mở khóa đều chi ra từ đúng quỹ này, không cộng thẳng từ hư không.
func penalty_fund_total() -> float:
	return snappedf(penalty_fund_leaf, 0.01)


func _fund_penalty(amount_leaf: float, label: String, case_id: String, source: String) -> float:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return 0.0
	penalty_fund_leaf = snappedf(penalty_fund_leaf + amount, 0.01)
	penalty_fund_history.push_front({
		"label": label,
		"amount_ink": amount,
		"case_id": case_id,
		"source": source,
		"at": int(Time.get_unix_time_from_system())
	})
	while penalty_fund_history.size() > 80:
		penalty_fund_history.pop_back()
	return amount


func pay_report_center_reward(amount_leaf: float, label: String, detail: String, kind: String, case_id: String = "", credit_available: bool = true) -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có khoản chia nào để nhận.", "amount_ink": 0.0, "shortfall_ink": 0.0}
	var funded := snappedf(minf(amount, penalty_fund_leaf), 0.01)
	if funded <= 0.0:
		return {"ok": false, "message": "Quỹ phạt đã hết INK; khoản này được ghi thành nghĩa vụ thu hồi.", "amount_ink": 0.0, "shortfall_ink": amount}
	penalty_fund_leaf = snappedf(penalty_fund_leaf - funded, 0.01)
	if credit_available:
		available_leaf = snappedf(available_leaf + funded, 0.01)
	var entry := _entry(kind, label, funded if credit_available else 0.0, "INK", "Chi từ quỹ phạt", detail)
	entry["case_id"] = case_id
	entry["fund_ink"] = funded
	if not credit_available:
		entry["external"] = true
	_append(entry)
	_save()
	var message := "Đã nhận %s INK từ quỹ phạt." % UiKit.token(funded) if credit_available else "Đã chi %s INK từ quỹ phạt cho người nhận bên ngoài." % UiKit.token(funded)
	return {"ok": true, "message": message, "amount_ink": funded, "shortfall_ink": snappedf(amount - funded, 0.01), "entry": entry}


## Nghĩa vụ thu hồi: khi quỹ phạt chưa đủ ứng trả, phần thiếu được ghi nợ theo
# đúng tài khoản vi phạm và tự khấu trừ vào các khoản INK nhận được về sau.
func add_recovery_debt(amount_leaf: float, case_id: String, story_title: String, payer_user_id: String, payer_name: String, reason: String) -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false}
	var reconciliation_id := "RCN-%s" % (case_id if not case_id.is_empty() else str(Time.get_unix_time_from_system()))
	recovery_debts.push_front({
		"case_id": case_id,
		"reconciliation_id": reconciliation_id,
		"story_title": story_title,
		"payer_user_id": payer_user_id,
		"payer_name": payer_name,
		"amount_ink": amount,
		"settled_ink": 0.0,
		"reason": reason,
		"at": int(Time.get_unix_time_from_system())
	})
	var ledger_entry := _entry("recovery_debt", "Chờ đối soát bổ sung · %s" % story_title, 0.0, "INK", "Chờ đối soát bổ sung", reason)
	ledger_entry["display_ink"] = amount
	ledger_entry["event_only"] = true
	ledger_entry["case_id"] = case_id
	ledger_entry["reconciliation_id"] = reconciliation_id
	ledger_entry["user_id"] = payer_user_id
	_append(ledger_entry)
	_save()
	changed.emit()
	return {"ok": true, "amount_ink": amount}


func recovery_debt_for(user_id: String) -> float:
	var total := 0.0
	for debt in recovery_debts:
		if str(debt.get("payer_user_id", "")) != user_id:
			continue
		total += maxf(0.0, float(debt.get("amount_ink", 0.0)) - float(debt.get("settled_ink", 0.0)))
	return snappedf(total, 0.01)


func collect_recovery_debt(user_id: String, budget_leaf: float) -> float:
	var remaining := snappedf(maxf(0.0, budget_leaf), 0.01)
	if remaining <= 0.0:
		return 0.0
	var paid := 0.0
	var case_hint := ""
	for debt in recovery_debts:
		if remaining <= 0.0:
			break
		if str(debt.get("payer_user_id", "")) != user_id:
			continue
		var left := snappedf(float(debt.get("amount_ink", 0.0)) - float(debt.get("settled_ink", 0.0)), 0.01)
		if left <= 0.0:
			continue
		var take := snappedf(minf(left, remaining), 0.01)
		debt["settled_ink"] = snappedf(float(debt.get("settled_ink", 0.0)) + take, 0.01)
		remaining = snappedf(remaining - take, 0.01)
		paid = snappedf(paid + take, 0.01)
		if case_hint.is_empty():
			case_hint = str(debt.get("case_id", ""))
	if paid > 0.0:
		# Khoản bị trích phải rời số dư khả dụng thật, nếu không ví sẽ tự sinh INK.
		if user_id == local_user_id():
			var debit := snappedf(minf(paid, available_leaf), 0.01)
			available_leaf = snappedf(available_leaf - debit, 0.01)
		var entry := _entry("recovery_debt_paid", "Khấu trừ nghĩa vụ thu hồi", -paid, "INK", "Đã khấu trừ", "Tự động trích từ khoản INK vừa nhận để trả nghĩa vụ thu hồi của tài khoản.")
		entry["user_id"] = user_id
		_append(entry)
		# INK thu hồi được phải quay về đúng quỹ phạt (không biến mất, không in
		# thêm) để trả tiếp các khoản hoàn độc giả/thưởng còn thiếu.
		_fund_penalty(paid, "Thu hồi nghĩa vụ · %s" % case_hint, case_hint, "recovery_debt")
		_save()
	return paid


## Cộng một khoản INK thật vào ví (nạp Pi, doanh thu được mở khóa...) và tự
# trích trả nghĩa vụ thu hồi còn nợ trước khi người dùng dùng được.
func credit_available_ink(amount_leaf: float, label: String, detail: String, kind: String = "credit") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Khoản cộng không hợp lệ.", "amount_ink": 0.0, "collected_ink": 0.0}
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry(kind, label, amount, "INK", "Đã cộng", detail)
	_append(entry)
	var collected := collect_recovery_debt(local_user_id(), amount)
	_save()
	changed.emit()
	return {"ok": true, "amount_ink": amount, "collected_ink": collected, "entry": entry}


func record_unlock_purchase(story: Dictionary, chapter: Dictionary, chapter_label: String, price_leaf: float) -> Dictionary:
	var amount := snappedf(price_leaf, 0.01)
	if amount <= 0.0:
		return {}
	var now := int(Time.get_unix_time_from_system())
	var purchase := {
		"id": "UP-%d-%03d" % [now, unlock_purchases.size() + 1],
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"chapter_id": str(chapter.get("id", "")),
		"chapter_label": chapter_label,
		"price_ink": amount,
		"at": now,
		"user_id": local_user_id(),
		"refunded": false
	}
	unlock_purchases.push_front(purchase)
	while unlock_purchases.size() > 400:
		unlock_purchases.pop_back()
	return purchase


func refundable_purchase_total(story_id: String) -> float:
	var total := 0.0
	for entry in unlock_purchases:
		if str(entry.get("story_id", "")) != story_id or bool(entry.get("refunded", false)):
			continue
		total += float(entry.get("price_ink", 0.0))
	return snappedf(total, 0.01)


const READER_REFUND_PENDING := "pending_reconciliation"
const READER_REFUND_DONE := "refunded"


## Các lượt mở khóa còn nợ hoàn tiền (đã chốt vi phạm nhưng quỹ phạt chưa đủ).
func _reader_refund_claims(story_id: String = "") -> Array:
	var out: Array = []
	for entry in unlock_purchases:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if not story_id.is_empty() and str(entry.get("story_id", "")) != story_id:
			continue
		if WalletVaultEngine.to_cents(float(entry.get("refund_pending_ink", 0.0))) <= 0:
			continue
		out.append(entry)
	return out


func pending_reader_refund_total() -> float:
	var cents := 0
	for entry in _reader_refund_claims():
		cents += WalletVaultEngine.to_cents(float(entry.get("refund_pending_ink", 0.0)))
	return WalletVaultEngine.from_cents(cents)


func pending_reader_refund_rows() -> Array:
	var rows: Array = []
	for entry in _reader_refund_claims():
		rows.append({
			"story_id": str(entry.get("story_id", "")),
			"story_title": str(entry.get("story_title", "Tác phẩm")),
			"chapter_label": str(entry.get("chapter_label", "Chương")),
			"case_id": str(entry.get("refund_case_id", "")),
			"paid_ink": snappedf(float(entry.get("refund_paid_ink", 0.0)), 0.01),
			"pending_ink": snappedf(float(entry.get("refund_pending_ink", 0.0)), 0.01),
			"status": READER_REFUND_PENDING
		})
	return rows


## Trả tiếp các khoản hoàn tiền mở khóa còn thiếu bằng INK thực có trong quỹ
# phạt: chia theo tỷ lệ S × (Rᵢ / T), làm tròn xuống từng độc giả. Phần dư lẻ
# của phép chia được ghi vào "Quỹ dư đối soát" kèm mã đối chiếu, không in INK.
func settle_pending_reader_refunds(only_story_id: String = "", reason: String = "", protected_ink: float = 0.0) -> Dictionary:
	var groups: Array = []
	if only_story_id.is_empty():
		for entry in _reader_refund_claims():
			var sid := str(entry.get("story_id", ""))
			if not groups.has(sid):
				groups.append(sid)
	else:
		groups.append(only_story_id)
	var paid_total_cents := 0
	var remainder_total_cents := 0
	var settled := 0
	var rows: Array = []
	var protected_cents := WalletVaultEngine.to_cents(protected_ink)
	for group_id in groups:
		var claims := _reader_refund_claims(str(group_id))
		if claims.is_empty():
			continue
		var owed_cents := 0
		for entry in claims:
			owed_cents += WalletVaultEngine.to_cents(float(entry.get("refund_pending_ink", 0.0)))
		# Phần quỹ đã cam kết cho khoản chia khác (ví dụ 20%/80% của vụ đang
		# chốt) không được dùng để hoàn tiền chương.
		var fund_cents := maxi(0, WalletVaultEngine.to_cents(penalty_fund_leaf) - protected_cents)
		var pay_cents := mini(fund_cents, owed_cents)
		if pay_cents <= 0:
			break
		var group_paid_cents := 0
		var case_hint := ""
		var title := str(claims[0].get("story_title", "Tác phẩm"))
		for entry in claims:
			var owed := WalletVaultEngine.to_cents(float(entry.get("refund_pending_ink", 0.0)))
			var share := int(floor(float(pay_cents) * float(owed) / float(owed_cents)))
			if share <= 0:
				continue
			if case_hint.is_empty():
				case_hint = str(entry.get("refund_case_id", ""))
			var already := WalletVaultEngine.to_cents(float(entry.get("refund_paid_ink", 0.0)))
			entry["refund_paid_ink"] = WalletVaultEngine.from_cents(already + share)
			entry["refund_pending_ink"] = WalletVaultEngine.from_cents(owed - share)
			entry["refund_status"] = READER_REFUND_DONE if owed - share <= 0 else READER_REFUND_PENDING
			entry["refunded"] = owed - share <= 0
			if owed - share <= 0:
				entry["refunded_at"] = int(Time.get_unix_time_from_system())
			group_paid_cents += share
			settled += 1
		if group_paid_cents <= 0:
			continue
		var paid_ink := WalletVaultEngine.from_cents(group_paid_cents)
		penalty_fund_leaf = snappedf(penalty_fund_leaf - paid_ink, 0.01)
		available_leaf = snappedf(available_leaf + paid_ink, 0.01)
		var row := _entry(
			"reader_refund",
			"Hoàn tiền mở khóa · %s" % title,
			paid_ink,
			"INK",
			"Đã hoàn %d%%" % int(round(100.0 * float(group_paid_cents) / float(maxi(1, owed_cents)))),
			"%s Hoàn %s INK cho %d lượt mở khóa đã trả." % [reason, UiKit.token(paid_ink), claims.size()]
		)
		row["case_id"] = case_hint
		row["story_id"] = str(group_id)
		row["fund_ink"] = paid_ink
		_append(row)
		rows.append({"label": str(row.get("label", "")), "amount_ink": paid_ink})
		paid_total_cents += group_paid_cents
		var group_remainder := pay_cents - group_paid_cents
		if group_remainder > 0:
			remainder_total_cents += group_remainder
			var rec := _entry(
				"reconciliation_remainder",
				"Quỹ dư đối soát · %s" % title,
				0.0,
				"INK",
				"Giữ trong quỹ phạt",
				"Phần dư %s INK của phép chia tỷ lệ hoàn tiền (làm tròn xuống) được giữ lại trong quỹ phạt để đối soát, không in thêm INK." % UiKit.token(WalletVaultEngine.from_cents(group_remainder))
			)
			rec["case_id"] = case_hint
			rec["story_id"] = str(group_id)
			rec["remainder_ink"] = WalletVaultEngine.from_cents(group_remainder)
			rec["reconciliation_id"] = "RCN-RF-%s" % str(group_id)
			_append(rec)
	var paid_total := WalletVaultEngine.from_cents(paid_total_cents)
	if paid_total > 0.0:
		last_event = "Đã hoàn %s INK cho lượt mở khóa; còn %s INK chờ đối soát bổ sung." % [UiKit.token(paid_total), UiKit.token(pending_reader_refund_total())]
		_save()
		changed.emit()
	return {
		"ok": paid_total > 0.0,
		"paid_ink": paid_total,
		"remainder_ink": WalletVaultEngine.from_cents(remainder_total_cents),
		"settled_count": settled,
		"rows": rows,
		"pending_ink": pending_reader_refund_total()
	}


## Phương án A thật: hoàn tiền độc giả đã trả để mở khóa chương của tác phẩm
# bị chốt vi phạm. Chỉ chi đúng số INK thực có trong quỹ phạt; phần chưa đủ
# được giữ ở trạng thái "Chờ đối soát bổ sung" và tự trả tiếp khi thu hồi thêm.
func refund_story_purchases(story_id: String, story_title: String, case_id: String, violator_user_id: String, violator_name: String, protected_ink: float = 0.0) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var claims: Array = []
	var total_cents := 0
	for entry in unlock_purchases:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if str(entry.get("story_id", "")) != story_id:
			continue
		var status := str(entry.get("refund_status", ""))
		if status == READER_REFUND_DONE or bool(entry.get("refunded", false)):
			continue
		if WalletVaultEngine.to_cents(float(entry.get("refund_pending_ink", 0.0))) > 0:
			continue
		var price_cents := WalletVaultEngine.to_cents(float(entry.get("price_ink", 0.0)))
		if price_cents <= 0:
			continue
		claims.append(entry)
		total_cents += price_cents
	if claims.is_empty():
		return {"ok": false, "refund_total_ink": 0.0, "pending_total_ink": pending_reader_refund_total(), "rows": [], "count": 0}
	for entry in claims:
		var price_cents := WalletVaultEngine.to_cents(float(entry.get("price_ink", 0.0)))
		entry["refund_status"] = READER_REFUND_PENDING
		entry["refund_owed_ink"] = WalletVaultEngine.from_cents(price_cents)
		entry["refund_paid_ink"] = 0.0
		entry["refund_pending_ink"] = WalletVaultEngine.from_cents(price_cents)
		entry["refunded"] = false
		entry["refunded_at"] = now
		entry["refund_case_id"] = case_id
		entry["refund_story_title"] = story_title
	# Thu hồi đồng bộ khoản hoa hồng 1% của đúng các lượt mở khóa đang được
	# hoàn tiền: khoản còn giữ đưa lại quỹ đối soát, khoản đã giải phóng bị
	# khấu trừ từ người mời (thiếu thì ghi nợ), tuyệt đối không in INK.
	var clawback: Dictionary = {}
	if invite_state != null and invite_state.has_method('clawback_purchases'):
		var purchase_ids: Array = []
		for entry in claims:
			purchase_ids.append(str(entry.get('id', '')))
		clawback = invite_state.call('clawback_purchases', purchase_ids, case_id, story_title)
		var clawback_pool := float(clawback.get('pool_ink', 0.0))
		if clawback_pool > 0.0:
			_fund_penalty(clawback_pool, "Thu hồi hoa hồng mã mời · %s" % story_title, case_id, "invite_commission_clawback")
			_save()
	var applied := settle_pending_reader_refunds(story_id, "Phương án A: hoàn tiền chương của tác phẩm bị chốt vi phạm.", protected_ink)
	var paid := snappedf(float(applied.get("paid_ink", 0.0)), 0.01)
	var pending := snappedf(WalletVaultEngine.from_cents(total_cents) - paid, 0.01)
	if pending > 0.0:
		add_recovery_debt(
			pending,
			case_id,
			story_title,
			violator_user_id,
			violator_name,
			"Hoàn tiền mở khóa cho độc giả còn thiếu %s INK; tự trả tiếp khi thu hồi được." % UiKit.token(pending)
		)
		_save()
	return {
		"ok": paid > 0.0 or pending > 0.0,
		"refund_total_ink": paid,
		"pending_total_ink": pending,
		"rows": applied.get("rows", []),
		"count": claims.size(),
		"remainder_ink": float(applied.get("remainder_ink", 0.0)),
		"reconciliation_id": "RCN-RF-%s" % story_id,
		"invite_clawed_count": int(clawback.get("clawed_count", 0)),
		"invite_clawback_ink": snappedf(float(clawback.get("pool_ink", 0.0)) + float(clawback.get("debt_ink", 0.0)) + float(clawback.get("external_ink", 0.0)), 0.01)
	}

## Thu hồi INK của tài khoản vi phạm theo đúng thứ tự 4 nguồn thực có trên sổ
# cái: (1) số dư khả dụng; (2) doanh thu khóa 90 ngày còn lại của chính truyện;
# (3) ghi nợ đối soát khấu trừ về sau; (4) quỹ dự phòng vận hành (0 nếu chưa
# có). Mọi đồng thu được đều chuyển vào quỹ phạt, tuyệt đối không in INK.
func recover_violator_ink(story_id: String, case_id: String, story_title: String, target_ink: float, payer_user_id: String, payer_name: String) -> Dictionary:
	var need := WalletVaultEngine.to_cents(target_ink)
	var sources: Array = []
	var recovered := 0
	if need > 0:
		var take := mini(need, maxi(0, WalletVaultEngine.to_cents(available_leaf)))
		if take > 0:
			available_leaf = snappedf(available_leaf - WalletVaultEngine.from_cents(take), 0.01)
			recovered += take
			sources.append({"source": "available", "amount_ink": WalletVaultEngine.from_cents(take)})
	if recovered < need:
		var clawed := 0
		for row in author_revenue_locks:
			if recovered >= need:
				break
			if typeof(row) != TYPE_DICTIONARY:
				continue
			if str(row.get("status", "")) != "locked":
				continue
			if str(row.get("story_id", "")) != story_id:
				continue
			var amount := WalletVaultEngine.to_cents(float(row.get("amount_ink", 0.0)))
			if amount <= 0:
				continue
			var take := mini(amount, need - recovered)
			row["amount_ink"] = WalletVaultEngine.from_cents(amount - take)
			row["clawed_back_ink"] = snappedf(float(row.get("clawed_back_ink", 0.0)) + WalletVaultEngine.from_cents(take), 0.01)
			if take >= amount:
				row["status"] = "clawed_back"
			recovered += take
			clawed += take
			sources.append({"source": "locked_revenue", "amount_ink": WalletVaultEngine.from_cents(take)})
		if clawed > 0:
			author_revenue_locked_leaf = snappedf(maxf(0.0, author_revenue_locked_leaf - WalletVaultEngine.from_cents(clawed)), 0.01)
	var recovered_ink := WalletVaultEngine.from_cents(recovered)
	if recovered > 0:
		_fund_penalty(recovered_ink, "Thu hồi từ tài khoản vi phạm · %s" % story_title, case_id, "violator_recovery")
	var shortfall := WalletVaultEngine.from_cents(need - recovered)
	if shortfall > 0.0:
		add_recovery_debt(shortfall, case_id, story_title, payer_user_id, payer_name, "Thu hồi %s INK theo 4 nguồn: số dư khả dụng và doanh thu khóa 90 ngày không đủ, ghi nợ đối soát." % UiKit.token(shortfall))
		sources.append({"source": "recovery_debt", "amount_ink": shortfall})
	return {
		"ok": recovered > 0,
		"target_ink": WalletVaultEngine.from_cents(need),
		"recovered_ink": recovered_ink,
		"shortfall_ink": shortfall,
		"sources": sources,
		"operating_reserve_ink": 0.0
	}


## Tên tác giả của tài khoản đang đăng nhập (người dùng hiện tại).
func local_author_name() -> String:
	if store != null and store.has_method("current_author_name"):
		return str(store.call("current_author_name")).strip_edges()
	return ""


## Ghi doanh thu vào đúng ví tác giả dưới dạng khoản khóa 90 ngày để xử lý
# khiếu nại bản quyền; không đi qua "holding" của store.
func credit_author_revenue(story: Dictionary, amount_leaf: float, chapter_label: String = "") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Doanh thu tác giả không hợp lệ."}
	var now := int(Time.get_unix_time_from_system())
	author_revenue_locked_leaf = snappedf(author_revenue_locked_leaf + amount, 0.01)
	var row := {
		"id": "ARL-%d-%d" % [now, author_revenue_locks.size() + 1],
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"chapter_label": chapter_label,
		"amount_ink": amount,
		"locked_at": now,
		"unlock_at": now + AUTHOR_REVENUE_LOCK_DAYS * 86400,
		"status": "locked"
	}
	author_revenue_locks.push_front(row)
	var entry := _entry(
		"author_revenue_locked",
		"Doanh thu tác giả · khóa %d ngày" % AUTHOR_REVENUE_LOCK_DAYS,
		0.0,
		"INK",
		"Đang khóa %d ngày" % AUTHOR_REVENUE_LOCK_DAYS,
		"%s INK từ “%s” được cộng vào ví và khóa %d ngày để xử lý khiếu nại bản quyền." % [UiKit.token(amount), str(story.get("title", "Tác phẩm")), AUTHOR_REVENUE_LOCK_DAYS]
	)
	entry["story_id"] = str(story.get("id", ""))
	entry["amount_ink"] = amount
	_append(entry)
	_save()
	changed.emit()
	return {"ok": true, "amount_ink": amount, "row": row}


func author_revenue_locked_total() -> float:
	return snappedf(author_revenue_locked_leaf, 0.01)


## Mở khóa các khoản doanh thu tác giả đã đủ 90 ngày vào số dư khả dụng.
func release_due_author_revenue(now_ts: int = 0) -> float:
	var at := now_ts if now_ts > 0 else int(Time.get_unix_time_from_system())
	var released := 0.0
	for row in author_revenue_locks:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str(row.get("status", "")) != "locked":
			continue
		if int(row.get("unlock_at", 0)) > at:
			continue
		row["status"] = "released"
		row["released_at"] = at
		released = snappedf(released + float(row.get("amount_ink", 0.0)), 0.01)
	if released <= 0.0:
		return 0.0
	author_revenue_locked_leaf = snappedf(maxf(0.0, author_revenue_locked_leaf - released), 0.01)
	credit_available_ink(released, "Doanh thu tác giả · hết khóa 90 ngày", "Khoản doanh thu mở khóa đã đủ 90 ngày và trở về số dư khả dụng.", "author_revenue_released")
	return released


func save_now() -> void:
	_save()


func escrow_record(story_id: String) -> Dictionary:
	for escrow in story_escrows:
		if str(escrow.get("story_id", "")) == story_id:
			return escrow
	return {}


func lock_story_escrow(amount_leaf: float, story_id: String, label: String, detail: String) -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Mức ký quỹ tác phẩm không hợp lệ."}
	if amount > available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ để ký quỹ %s INK." % UiKit.token(amount)}
	var existing := escrow_record(story_id)
	if not existing.is_empty():
		return {"ok": false, "message": "Tác phẩm này đã ký quỹ 1.000 INK một lần; không thu thêm."}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	story_escrow_locked_leaf = snappedf(story_escrow_locked_leaf + amount, 0.01)
	var entry := _entry("story_escrow", label, -amount, "INK", "Đang ký quỹ", detail)
	entry["story_id"] = story_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã khóa %s INK ký quỹ tác phẩm." % UiKit.token(amount), "entry": entry}


func refund_story_escrow(story_id: String, label: String, detail: String) -> Dictionary:
	var record := escrow_record(story_id)
	if record.is_empty():
		return {"ok": false, "message": "Không tìm thấy ký quỹ của tác phẩm."}
	var amount := snappedf(float(record.get("deposit_ink", 0.0)), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Ký quỹ tác phẩm đã được xử lý."}
	story_escrow_locked_leaf = snappedf(maxf(0.0, story_escrow_locked_leaf - amount), 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("story_escrow_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["story_id"] = story_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK ký quỹ." % UiKit.token(amount), "entry": entry}


## Ký quỹ dịch giả: 1.000 INK cho mỗi tác phẩm, giữ 365 ngày.
# Luồng thu/hoàn/tịch thu cùng quy tắc ký quỹ tác phẩm: sạch vi phạm hoàn đủ;
# vi phạm xác nhận chuyển phần tịch thu vào quỹ phạt 20%/80%.
func translator_escrow_record(story_id: String) -> Dictionary:
	for escrow in translator_escrows:
		if str(escrow.get("story_id", "")) == story_id:
			return escrow
	return {}


func lock_translator_escrow(story_id: String, title: String, translator_name: String, translator_user_id: String, application_id: String, now: int = 0) -> Dictionary:
	if story_id.is_empty():
		return {"ok": false, "message": "Thiếu mã tác phẩm để tạo ký quỹ dịch giả."}
	var existing := translator_escrow_record(story_id)
	if not existing.is_empty():
		return {"ok": true, "message": "Tác phẩm đã có ký quỹ dịch giả.", "record": existing}
	var amount := 1000.0
	if available_leaf + 0.000001 < amount:
		return {"ok": false, "message": "Số dư khả dụng không đủ để ký quỹ 1.000 INK trong 365 ngày."}
	var started := int(Time.get_unix_time_from_system()) if now <= 0 else now
	available_leaf = snappedf(available_leaf - amount, 0.01)
	translator_escrow_locked_leaf = snappedf(translator_escrow_locked_leaf + amount, 0.01)
	var record := {
		"id": "tr_esc_%s_%d" % [story_id, started],
		"story_id": story_id,
		"title": title,
		"translator": translator_name,
		"translator_user_id": translator_user_id,
		"application_id": application_id,
		"deposit_ink": amount,
		"started_at": started,
		"refund_due_at": started + 365 * 86400,
		"status": "SAFE_ESCROW",
		"refunded_at": 0,
		"resolved_at": 0,
		"forfeited": false
	}
	translator_escrows.append(record)
	var entry := _entry("translator_escrow", "Ký quỹ dịch giả · %s" % title, -amount, "INK", "Đang ký quỹ", "Khóa 1.000 INK trong 365 ngày theo từng tác phẩm.")
	entry["story_id"] = story_id
	entry["application_id"] = application_id
	_append(entry)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã khóa ký quỹ dịch giả 1.000 INK trong 365 ngày.", "record": record}


func refund_translator_escrow(story_id: String) -> Dictionary:
	var record := translator_escrow_record(story_id)
	if record.is_empty():
		return {"ok": false, "message": "Không tìm thấy ký quỹ dịch giả của tác phẩm."}
	var amount := snappedf(float(record.get("deposit_ink", 0.0)), 0.01)
	if amount <= 0.0 or bool(record.get("refunded", false)) or str(record.get("status", "")) == "REFUNDED":
		return {"ok": false, "message": "Ký quỹ dịch giả đã được xử lý."}
	translator_escrow_locked_leaf = snappedf(maxf(0.0, translator_escrow_locked_leaf - amount), 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	record["deposit_ink"] = 0.0
	record["refunded"] = true
	record["refunded_at"] = int(Time.get_unix_time_from_system())
	record["status"] = "REFUNDED"
	record["resolution"] = {"verdict": "clean", "message": "Hết 365 ngày sạch vi phạm: hoàn đủ 1.000 INK."}
	var entry := _entry("translator_escrow_refund", "Hoàn ký quỹ dịch giả · %s" % str(record.get("title", "Tác phẩm")), amount, "INK", "Đã hoàn cọc", "Không có vi phạm trong 365 ngày: hoàn đủ 1.000 INK.")
	entry["story_id"] = story_id
	_append(entry)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã hoàn 1.000 INK ký quỹ dịch giả.", "entry": entry}


func forfeit_translator_escrow(story_id: String, case_id: String = "", reason: String = "") -> Dictionary:
	var record := translator_escrow_record(story_id)
	if record.is_empty():
		return {"ok": false, "message": "Không tìm thấy ký quỹ dịch giả của tác phẩm."}
	var amount := snappedf(float(record.get("deposit_ink", 0.0)), 0.01)
	if amount <= 0.0 or bool(record.get("forfeited", false)) or str(record.get("status", "")) == "FORFEITED":
		return {"ok": false, "message": "Ký quỹ dịch giả đã bị tịch thu trước đó."}
	translator_escrow_locked_leaf = snappedf(maxf(0.0, translator_escrow_locked_leaf - amount), 0.01)
	record["deposit_ink"] = 0.0
	record["forfeited"] = true
	record["forfeited_at"] = int(Time.get_unix_time_from_system())
	record["status"] = "FORFEITED"
	record["report_case_id"] = case_id
	_fund_penalty(amount, "Tịch thu ký quỹ dịch giả · %s" % str(record.get("title", "Tác phẩm")), case_id, "translator_escrow")
	var entry := _entry("translator_escrow_forfeit", "Tịch thu ký quỹ dịch giả · %s" % str(record.get("title", "Tác phẩm")), 0.0, "INK", "Đã tịch thu · chuyển quỹ phạt", "%s 1.000 INK chuyển vào quỹ phạt, không in thêm." % (reason.strip_edges() if not reason.strip_edges().is_empty() else "Vi phạm xác nhận:"))
	entry["story_id"] = story_id
	entry["case_id"] = case_id
	entry["fund_ink"] = amount
	_append(entry)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã tịch thu ký quỹ dịch giả 1.000 INK.", "entry": entry}


func process_due_translator_escrows(at: int = 0) -> Array:
	var now := int(Time.get_unix_time_from_system()) if at <= 0 else at
	var refunded: Array = []
	for escrow in translator_escrows.duplicate():
		if str(escrow.get("status", "")) != "SAFE_ESCROW":
			continue
		if now < int(escrow.get("refund_due_at", 0)):
			continue
		var result := refund_translator_escrow(str(escrow.get("story_id", "")))
		if bool(result.get("ok", false)):
			refunded.append(str(escrow.get("story_id", "")))
	return refunded


func forfeit_story_escrow(story_id: String, label: String, detail: String, case_id: String = "", target_ink: float = 0.0) -> Dictionary:
	var record := escrow_record(story_id)
	if record.is_empty():
		return {"ok": false, "message": "Không tìm thấy ký quỹ của tác phẩm."}
	if bool(record.get("forfeited", false)) or str(record.get("status", "")) == AuthorPublishTypes.STATUS_FORFEITED:
		return {"ok": false, "message": "Ký quỹ tác phẩm đã bị tịch thu trước đó."}
	var amount := snappedf(float(record.get("deposit_ink", 0.0)), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Ký quỹ tác phẩm đã được xử lý."}
	var target := snappedf(maxf(amount, target_ink), 0.01)
	story_escrow_locked_leaf = snappedf(maxf(0.0, story_escrow_locked_leaf - amount), 0.01)
	record["deposit_ink"] = 0.0
	record["forfeited"] = true
	record["forfeited_at"] = int(Time.get_unix_time_from_system())
	record["status"] = AuthorPublishTypes.STATUS_FORFEITED
	if not case_id.is_empty():
		record["report_case_id"] = case_id
	_fund_penalty(amount, label, case_id, "story_escrow")
	var recovered: Dictionary = {}
	if target > amount:
		# Ký quỹ giữ trong ví không đủ 1.000 INK: thu tiếp theo đúng thứ tự
		# số dư khả dụng → doanh thu khóa 90 ngày → nợ đối soát.
		recovered = recover_violator_ink(story_id, case_id, str(record.get("title", "Tác phẩm")), target - amount, str(record.get("author_user_id", "")), str(record.get("author", "Tác giả")))
	var entry := _entry("story_escrow_forfeit", label, 0.0, "INK", "Đã tịch thu · chuyển quỹ phạt", "%s %s INK đã chuyển vào quỹ phạt, không bị in thêm." % [detail, UiKit.token(amount)])
	entry["story_id"] = story_id
	entry["fund_ink"] = amount
	if not case_id.is_empty():
		entry["case_id"] = case_id
	_append(entry)
	_save()
	return {
		"ok": true,
		"message": "Đã tịch thu %s INK ký quỹ." % UiKit.token(amount),
		"entry": entry,
		"forfeited_ink": amount,
		"recovered_ink": float(recovered.get("recovered_ink", 0.0)),
		"shortfall_ink": float(recovered.get("shortfall_ink", 0.0)),
		"sources": recovered.get("sources", [])
	}
