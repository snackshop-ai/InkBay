class_name WalletState
extends RefCounted

signal changed

const SAVE_PATH := "user://leaf_wallet.json"
const DAILY_LIMIT_PI := 10.0
const APPLICANT_STAKE_INK := 200.0

var store: Variant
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
var persist_enabled := true


func initialize(p_store: Variant) -> void:
	store = p_store
	var initial_data := WalletMockData.balances()
	available_leaf = float(initial_data.available_leaf)
	locked_leaf = float(initial_data.locked_leaf)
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
	unlock_earnings_leaf = float(initial_data.unlock_earnings_leaf)
	reserve_pi = float(initial_data.reserve_pi)
	reserve_leaf = float(initial_data.reserve_leaf)
	daily_limit_pi = float(initial_data.daily_limit_pi)
	daily_used_pi = float(initial_data.daily_used_pi)
	daily_key = str(initial_data.daily_key)
	ledger = WalletMockData.ledger()
	sync_pi_from_store()
	_load()
	_seed_funding_history()
	_reset_daily_if_needed()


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
	return copy


## Tổng INK đang nằm trong ví (khả dụng + khóa), dùng cho kiểm tra bảo toàn.
func ink_on_hand() -> float:
	return snappedf(available_leaf + locked_leaf + reserve_leaf, 0.01)


func sync_pi_from_store() -> void:
	if store != null:
		pi_balance = float(store.tokens.get("PI", pi_balance))


func rate_label() -> String:
	return "1 Pi = %s INK · 1 INK = 0,01 Pi" % UiKit.group_int(int(WalletTypes.RATE_INK_PER_PI))


func remaining_daily_pi() -> float:
	return maxf(0.0, daily_limit_pi - daily_used_pi)


func validate_swap(direction: String, amount: float) -> String:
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
		return "Nhập số Pi đã thanh toán lớn hơn 0."
	if pi_amount > 100000.0:
		return "Mỗi lượt nạp tối đa 100.000 Pi trong bản mô phỏng."
	return ""


func deposit_from_pi(pi_amount: float) -> Dictionary:
	# Pi chỉ tồn tại ở cổng nạp. Khi giao dịch Pi bên ngoài hoàn tất, nền tảng
	# ghi có đúng số INK theo tỷ giá và giữ Pi trong quỹ đối ứng.
	var error := validate_pi_deposit(pi_amount)
	if not error.is_empty():
		return {"ok": false, "message": error}
	var credit := snappedf(pi_amount * WalletTypes.RATE_INK_PER_PI, 0.01)
	available_leaf = snappedf(available_leaf + credit, 0.01)
	reserve_pi = snappedf(reserve_pi + pi_amount, 0.0001)
	var entry := _entry(
		"pi_deposit",
		"Nạp %s INK từ thanh toán Pi" % UiKit.token(credit),
		credit,
		"INK",
		"Hoàn tất",
		"Giao dịch Pi đã hoàn tất và được quy đổi đúng %s INK theo tỷ giá 1 Pi = %s INK." % [UiKit.token(credit), UiKit.token(WalletTypes.RATE_INK_PER_PI)]
	)
	entry["pi_paid"] = pi_amount
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã nạp %s INK từ %s Pi." % [UiKit.token(credit), UiKit.token(pi_amount)], "ink": credit, "pi": pi_amount, "entry": entry}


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
	if amount <= 0.0:
		return "Nhập số Pi lớn hơn 0."
	if amount > pi_balance + 0.000001:
		return "Số dư Pi khả dụng không đủ."
	if destination.strip_edges() != WalletTypes.PI_WALLET_ADDRESS:
		return "Chỉ có thể gửi Pi về ví đang liên kết với tài khoản này."
	return ""


func request_pi_withdrawal(amount: float, destination: String) -> Dictionary:
	var error := validate_pi_withdrawal(amount, destination)
	if not error.is_empty():
		return {"ok": false, "message": error}
	pi_balance = snappedf(pi_balance - amount, 0.000001)
	pending_withdraw_pi = snappedf(pending_withdraw_pi + amount, 0.000001)
	var entry := _entry(
		WalletTypes.TYPE_PI_WITHDRAWAL,
		"Yêu cầu rút %s Pi về ví liên kết" % UiKit.token(amount),
		-amount,
		"Pi",
		"Chờ xử lý · mô phỏng",
		"Pi đã được giữ khỏi số dư khả dụng. Đây chỉ là yêu cầu mô phỏng trên thiết bị, chưa gửi giao dịch lên Pi Network."
	)
	entry["destination"] = destination
	entry["pending"] = true
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tạo yêu cầu rút Pi.", "entry": entry}


## Rút Pi về ví của tôi: chỉ trừ INK khả dụng, quy đổi 100 INK = 1 Pi,
# phí rút 0,01 Pi và thực nhận net_pi. INK đang khóa không bị đụng tới.
func validate_ink_withdrawal(ink_amount: float, destination: String) -> String:
	var error := WalletWithdrawalEngine.validate(ink_amount, available_leaf)
	if not error.is_empty():
		return error
	return WalletWithdrawalEngine.destination_error(destination)


func request_ink_withdrawal(ink_amount: float, destination: String) -> Dictionary:
	var error := validate_ink_withdrawal(ink_amount, destination)
	if not error.is_empty():
		return {"ok": false, "message": error}
	var quote := WalletWithdrawalEngine.quote(ink_amount, available_leaf)
	var ink := float(quote.get("ink", 0.0))
	var gross_pi := float(quote.get("gross_pi", 0.0))
	var fee_pi := float(quote.get("fee_pi", WalletTypes.WITHDRAW_FEE_PI))
	var net_pi := float(quote.get("net_pi", 0.0))
	available_leaf = snappedf(available_leaf - ink, 0.01)
	var entry := _entry(
		WalletTypes.TYPE_INK_WITHDRAWAL,
		"Rút %s INK → %s Pi về ví của tôi" % [UiKit.token(ink), WalletWithdrawalEngine.pi_text(net_pi)],
		-ink,
		"INK",
		WalletTypes.WITHDRAW_STATUS_PENDING,
		"Trừ %s INK khả dụng; quy đổi %s Pi theo 100 INK = 1 Pi, phí rút %s Pi, thực nhận %s Pi. INK đang khóa và ký quỹ không bị ảnh hưởng." % [
			UiKit.token(ink),
			WalletWithdrawalEngine.pi_text(gross_pi),
			WalletWithdrawalEngine.pi_text(fee_pi),
			WalletWithdrawalEngine.pi_text(net_pi)
		]
	)
	entry["ink_amount"] = ink
	entry["gross_pi"] = gross_pi
	entry["fee_pi"] = fee_pi
	entry["net_pi"] = net_pi
	entry["destination"] = destination
	entry["pending"] = true
	_append(entry)
	_save()
	return {
		"ok": true,
		"message": "Đã trừ %s INK · thực nhận %s Pi." % [UiKit.token(ink), WalletWithdrawalEngine.pi_text(net_pi)],
		"ink": ink,
		"net_pi": net_pi,
		"entry": entry
	}


func funding_entries(filter_key: String = WalletWithdrawalEngine.FILTER_ALL) -> Array:
	return WalletWithdrawalEngine.funding_entries(ledger, filter_key)


## Bổ sung lịch sử Nạp/Rút mẫu cho bản lưu cũ chưa từng có khoản nạp/rút nào.
# Chỉ ghi bản ghi lịch sử, không đổi số dư và không phát sinh INK.
func _seed_funding_history() -> void:
	for entry in ledger:
		var item: Dictionary = entry
		if WalletWithdrawalEngine.is_deposit(item) or WalletWithdrawalEngine.is_withdrawal(item):
			return
	var demo := WalletMockData.funding_history()
	if demo.is_empty():
		return
	for index in range(demo.size() - 1, -1, -1):
		ledger.push_front(demo[index])
	_save()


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


## Rút đúng một phần quỹ 200 INK đã khóa để trả thưởng đánh giá.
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
	if not translator_application_stakes.has(application_id) or recruitment_pool_stakes.has(session_id):
		return false
	var amount := float(translator_application_stakes[application_id])
	translator_application_stakes.erase(application_id)
	translator_application_locked_leaf = maxf(0.0, translator_application_locked_leaf - amount)
	recruitment_pool_locked_leaf = snappedf(recruitment_pool_locked_leaf + amount, 0.0001)
	recruitment_pool_stakes[session_id] = amount
	for entry in ledger:
		if str(entry.get("application_id", "")) != application_id:
			continue
		entry["status"] = "Được chấp nhận · cọc đã dùng, không hoàn lại"
		entry["detail"] = "%s INK cọc của hồ sơ được chấp nhận đã chuyển sang quỹ thưởng của phiên đánh giá mù 3 ngày và không hoàn lại." % UiKit.token(amount)
		entry["recruitment_session_id"] = session_id
		break
	_save()
	changed.emit()
	return true


func stake_recruitment_review(session_id: String, reviewer_id: String) -> Dictionary:
	var stake_key := "%s|%s" % [session_id, reviewer_id]
	if recruitment_review_stakes.has(stake_key):
		return {"ok": false, "message": "Bạn đã đặt cọc cho suất đánh giá này."}
	if available_leaf < 1.0:
		return {"ok": false, "message": "Cần 1 INK khả dụng để nhận nhiệm vụ đánh giá."}
	available_leaf = snappedf(available_leaf - 1.0, 0.01)
	locked_leaf = snappedf(locked_leaf + 1.0, 0.01)
	review_locked_leaf = snappedf(review_locked_leaf + 1.0, 0.01)
	recruitment_pool_locked_leaf = snappedf(recruitment_pool_locked_leaf + 1.0, 0.0001)
	recruitment_review_stakes[stake_key] = 1.0
	var entry := _entry(WalletTypes.TYPE_REVIEW_STAKE, "Cọc đánh giá bản dịch tuyển dụng", -1.0, "INK", "Đang khóa · phiên 72 giờ", "Cọc 1 INK được hoàn riêng nếu lượt đánh giá hợp lệ và mất nếu không gửi hoặc đánh giá sơ sài. Thưởng đánh giá chia đều từ đúng quỹ 200 INK cọc của ứng viên được tác giả chấp nhận.")
	entry["recruitment_session_id"] = session_id
	entry["reviewer_id"] = reviewer_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã cọc 1 INK cho phiên đánh giá 3 ngày.", "entry": entry}


func settle_recruitment_review(session_id: String, reviewer_id: String, valid: bool, reward_leaf: float, reason: String) -> bool:
	var stake_key := "%s|%s" % [session_id, reviewer_id]
	if not recruitment_review_stakes.has(stake_key):
		return false
	var amount := float(recruitment_review_stakes[stake_key])
	recruitment_review_stakes.erase(stake_key)
	locked_leaf = maxf(0.0, locked_leaf - amount)
	review_locked_leaf = maxf(0.0, review_locked_leaf - amount)
	recruitment_pool_locked_leaf = maxf(0.0, recruitment_pool_locked_leaf - amount)
	for entry in ledger:
		if str(entry.get("recruitment_session_id", "")) != session_id or str(entry.get("reviewer_id", "")) != reviewer_id:
			continue
		entry["status"] = "Đạt chuẩn · đã chia quỹ" if valid else "Không đạt · mất cọc"
		entry["detail"] = reason
		break
	var funded_reward := 0.0
	if valid:
		# Hoàn đúng 1 INK cọc của lượt đạt chuẩn, rồi trả thưởng bằng quỹ 200 INK.
		available_leaf = snappedf(available_leaf + amount, 0.01)
		funded_reward = consume_recruitment_pool(session_id, reward_leaf)
		available_leaf = snappedf(available_leaf + funded_reward, 0.0001)
	if valid and funded_reward > 0.0:
		var reward_entry := _entry(WalletTypes.TYPE_REVIEW_POOL, "Nhận chia quỹ phiên đánh giá 3 ngày", funded_reward, "INK", "Đã chốt", "Đánh giá đúng chuẩn · %s. Nhận phần chia đều từ quỹ cọc 200 INK của ứng viên được chọn." % reason)
		reward_entry["recruitment_session_id"] = session_id
		_append(reward_entry)
	else:
		var forfeiture := _entry(WalletTypes.TYPE_REVIEW_POOL, "Mất cọc đánh giá tuyển dụng", 0.0, "INK", "Đã quyết toán · không hoàn", "Cọc 1 INK đã bị mất: %s" % reason)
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
	var entry := _entry(WalletTypes.TYPE_REVIEW_POOL, "Chốt quỹ ứng tuyển còn lại", 0.0, "INK", "Đã đối soát", "Phần còn lại %s INK của cọc 200 INK được chuyển vào quỹ dự phòng đánh giá; không phát sinh INK mới." % UiKit.token(amount))
	entry["recruitment_session_id"] = session_id
	entry["unallocated_leaf"] = amount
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
	locked_leaf = maxf(0.0, locked_leaf - 1.0)
	review_locked_leaf = maxf(0.0, review_locked_leaf - 1.0)
	if on_time:
		available_leaf = snappedf(available_leaf + 1.0 + reward_leaf, 0.01)
		stake_entry["status"] = "Đúng hạn · hoàn cọc"
		stake_entry["detail"] = "Đánh giá được gửi trong SLA; cọc 1 INK đã hoàn lại. Thưởng phiên: %s INK." % UiKit.token(reward_leaf)
		if reward_leaf > 0.0:
			_append(_entry(WalletTypes.TYPE_REVIEW_POOL, "Nhận thưởng phiên đánh giá", reward_leaf, "INK", "Đã chốt", "Thưởng chia từ quỹ 200 INK cọc của ứng viên được chọn sau khi phiên đóng."))
	else:
		review_bonus_pool_leaf = snappedf(review_bonus_pool_leaf + 1.0, 0.01)
		stake_entry["status"] = "Quá SLA · chuyển vào bể"
		stake_entry["detail"] = "Không gửi trong SLA 3 giờ; cọc 1 INK được chuyển vào quỹ thưởng lượt hợp lệ và suất đã được phân phối lại."
		_append(_entry(WalletTypes.TYPE_REVIEW_POOL, "Cọc trễ chuyển vào bể thưởng", -1.0, "INK", "Đã xử lý", "Hết SLA 3 giờ; suất đánh giá được mở lại cho người bản ngữ kế tiếp."))
	_save()
	changed.emit()


func cancel_review_stake(session_id: String) -> void:
	for entry in ledger:
		if str(entry.get("type", "")) != WalletTypes.TYPE_REVIEW_STAKE or str(entry.get("session_id", "")) != session_id or str(entry.get("status", "")) != "Chờ chốt phiên":
			continue
		locked_leaf = maxf(0.0, locked_leaf - 1.0)
		review_locked_leaf = maxf(0.0, review_locked_leaf - 1.0)
		available_leaf = snappedf(available_leaf + 1.0, 0.01)
		entry["status"] = "Đã hủy · hoàn cọc"
		entry["detail"] = "Nhận suất không thành công; cọc 1 INK được hoàn lại."
		_append(_entry(WalletTypes.TYPE_REVIEW_STAKE, "Hoàn cọc suất đánh giá", 1.0, "INK", "Đã hoàn", "Lời mời không còn khả dụng nên cọc được trả lại."))
		_save()
		return


func stake_review(session_id: String = "") -> Dictionary:
	if available_leaf < 1.0:
		return {"ok": false, "message": "Cần 1 INK khả dụng để cọc phiên đánh giá."}
	available_leaf = snappedf(available_leaf - 1.0, 0.01)
	locked_leaf = snappedf(locked_leaf + 1.0, 0.01)
	review_locked_leaf = snappedf(review_locked_leaf + 1.0, 0.01)
	var entry := _entry(WalletTypes.TYPE_REVIEW_STAKE, "Cọc đánh giá bản dịch", -1.0, "INK", "Chờ chốt phiên", "1 INK chuyển sang số dư đang khóa và được hoàn riêng nếu hợp lệ. Thưởng đánh giá chia từ quỹ 200 INK cọc của ứng viên được chọn.")
	entry["session_id"] = session_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã cọc 1 INK; khoản cọc đang khóa đến khi chốt phiên.", "entry": entry}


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
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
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
	review_bonus_pool_leaf = float(parsed.get("review_bonus_pool_leaf", review_bonus_pool_leaf))
	var saved_ledger: Variant = parsed.get("ledger", ledger)
	if typeof(saved_ledger) == TYPE_ARRAY:
		ledger = saved_ledger


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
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
	var amount := snappedf(maxf(0.0, price_leaf), 0.01)
	if amount <= 0.0:
		return {'ok': false, 'message': 'Chương này không cần mở khóa bằng INK.'}
	if amount > available_leaf + 0.000001:
		return {'ok': false, 'message': 'Số dư INK khả dụng không đủ.'}
	available_leaf = snappedf(available_leaf - amount, 0.01)
	unlock_earnings_leaf = snappedf(unlock_earnings_leaf + amount, 0.01)
	store.unlocks[chapter_id] = true
	var story: Dictionary = store.story_by_id(str(chapter.get('story_id', '')))
	var split := chapter_revenue_split(chapter)
	var chapter_label := "Chương %d · %s" % [int(chapter.get('index', 0)), str(chapter.get('title', 'Bản dịch'))]
	_credit_chapter_revenue(story, amount, split, chapter_label)
	var entry := _entry('chapter_unlock_leaf', 'Mở khóa chương %d · %s' % [int(chapter.get('index', 0)), str(story.get('title', 'Tác phẩm'))], -amount, 'INK', 'Đã mở khóa', split_detail_text(amount, split))
	entry['chapter_id'] = chapter_id
	entry['story_id'] = str(chapter.get('story_id', ''))
	entry['split'] = split
	entry['editor'] = split_detail_text(amount, split)
	_append(entry)
	store.call('_save')
	_save()
	changed.emit()
	return {'ok': true, 'message': 'Đã mở khóa chương bằng %s INK.' % UiKit.token(amount), 'entry': entry}


func chapter_revenue_split(chapter: Dictionary) -> Dictionary:
	var edition := str(chapter.get('edition_code', 'vi'))
	if edition.is_empty() or edition == 'vi':
		return {'author_pct': 90.0, 'translator_pct': 0.0, 'platform_pct': 10.0, 'edition': 'vi', 'translator': ''}
	var story_id := str(chapter.get('story_id', ''))
	if store != null:
		for translation in store.translator_author_translations():
			if str(translation.get('story_id', '')) != story_id or str(translation.get('code', '')) != edition:
				continue
			var locked_split: Dictionary = translation.get('revenue_split', {})
			if locked_split.is_empty():
				locked_split = translation
			return _normalized_chapter_split(
				float(locked_split.get('author_pct', 60.0)),
				float(locked_split.get('translator_pct', 30.0)),
				edition,
				str(translation.get('translator', ''))
			)
		for language in store.translator_languages_for_story(story_id):
			if str(language.get('code', '')) != edition:
				continue
			return _normalized_chapter_split(
				float(language.get('author_pct', 60.0)),
				float(language.get('translator_pct', language.get('share', 30.0))),
				edition,
				str(language.get('translator', ''))
			)
		for post in store.translator_hiring_posts():
			if str(post.get('story_id', '')) != story_id or str(post.get('code', '')) != edition:
				continue
			var share := float(post.get('translator_pct', post.get('share', 30.0)))
			return _normalized_chapter_split(float(post.get('author_pct', 90.0 - share)), share, edition, '')
	return _normalized_chapter_split(60.0, 30.0, edition, '')


func _normalized_chapter_split(author_pct: float, translator_pct: float, edition: String, translator_name: String) -> Dictionary:
	# Nền tảng luôn 10%; 90% còn lại chia cho tác giả và dịch giả theo tỷ lệ tác giả đã chốt khi tuyển.
	var translator_share := clampf(translator_pct, 0.0, 90.0)
	var author_share := 90.0 - translator_share
	if author_pct > 0.0 and translator_pct > 0.0 and is_equal_approx(author_pct + translator_pct, 90.0):
		author_share = author_pct
		translator_share = translator_pct
	return {
		'author_pct': snappedf(author_share, 0.01),
		'translator_pct': snappedf(translator_share, 0.01),
		'platform_pct': 10.0,
		'edition': edition,
		'translator': translator_name
	}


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


func _credit_chapter_revenue(story: Dictionary, amount: float, split: Dictionary, chapter_label: String = "") -> void:
	if store == null or story.is_empty() or amount <= 0.0:
		return
	var author_ink := snappedf(amount * float(split.get('author_pct', 90.0)) / 100.0, 0.01)
	var translator_ink := snappedf(amount * float(split.get('translator_pct', 0.0)) / 100.0, 0.01)
	var platform_ink := snappedf(amount * float(split.get('platform_pct', 10.0)) / 100.0, 0.01)
	var translator_name := str(split.get('translator', '')).strip_edges()
	if translator_ink > 0.0 and should_lock_translation_revenue(story, translator_name):
		if store.has_method('credit_chapter_revenue'):
			store.call('credit_chapter_revenue', story, author_ink, translator_name, 0.0, platform_ink)
		wallet_vault.lock_translation_revenue(story, translator_name, translator_ink, chapter_label)
		return
	if store.has_method('credit_chapter_revenue'):
		store.call('credit_chapter_revenue', story, author_ink, translator_name, translator_ink, platform_ink)


func split_detail_text(amount: float, split: Dictionary) -> String:
	var author_pct := float(split.get('author_pct', 90.0))
	var translator_pct := float(split.get('translator_pct', 0.0))
	var platform_pct := float(split.get('platform_pct', 10.0))
	var parts := PackedStringArray()
	parts.append("Tác giả %s%% (%s INK)" % [UiKit.token(author_pct), UiKit.token(amount * author_pct / 100.0)])
	if translator_pct > 0.0:
		parts.append("Dịch giả %s%% (%s INK)" % [UiKit.token(translator_pct), UiKit.token(amount * translator_pct / 100.0)])
	parts.append("Nền tảng %s%% (%s INK)" % [UiKit.token(platform_pct), UiKit.token(amount * platform_pct / 100.0)])
	return "Đã trừ %s INK từ số dư khả dụng. Chia doanh thu: %s." % [UiKit.token(amount), " · ".join(parts)]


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
	if store.is_reported(story_id):
		return {"ok": false, "message": "Bạn đã gửi tố cáo cho truyện này; chờ hội đồng kết luận."}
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


func release_report_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), report_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc tố cáo đang giữ để hoàn."}
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf - amount, 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("report_deposit_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK cọc tố cáo." % UiKit.token(amount), "entry": entry}


func release_moderation_stake(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), moderation_stake_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc kiểm duyệt đang giữ để hoàn."}
	moderation_stake_locked_leaf = snappedf(moderation_stake_locked_leaf - amount, 0.01)
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry("moderation_stake_refund", label, amount, "INK", "Đã hoàn cọc", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã hoàn %s INK cọc kiểm duyệt." % UiKit.token(amount), "entry": entry}


func forfeit_report_deposit(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), report_deposit_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc tố cáo để tịch thu."}
	report_deposit_locked_leaf = snappedf(report_deposit_locked_leaf - amount, 0.01)
	var entry := _entry("report_deposit_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc tố cáo." % UiKit.token(amount), "entry": entry}


func forfeit_moderation_stake(amount_leaf: float, label: String, detail: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(minf(snappedf(amount_leaf, 0.01), moderation_stake_locked_leaf), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có cọc kiểm duyệt để tịch thu."}
	moderation_stake_locked_leaf = snappedf(moderation_stake_locked_leaf - amount, 0.01)
	var entry := _entry("moderation_stake_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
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
	var entry := _entry("appeal_deposit_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK cọc khiếu nại." % UiKit.token(amount), "entry": entry}


func pay_report_center_reward(amount_leaf: float, label: String, detail: String, kind: String, case_id: String = "") -> Dictionary:
	var amount := snappedf(amount_leaf, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Không có khoản chia nào để nhận."}
	available_leaf = snappedf(available_leaf + amount, 0.01)
	var entry := _entry(kind, label, amount, "INK", "Đã nhận", detail)
	entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã nhận %s INK." % UiKit.token(amount), "entry": entry}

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
	if not existing.is_empty() and AuthorPublishTypes.is_active(str(existing.get("status", ""))):
		return {"ok": false, "message": "Tác phẩm này đã có ký quỹ đang hoạt động."}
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


func forfeit_story_escrow(story_id: String, label: String, detail: String, case_id: String = "") -> Dictionary:
	var record := escrow_record(story_id)
	if record.is_empty():
		return {"ok": false, "message": "Không tìm thấy ký quỹ của tác phẩm."}
	if bool(record.get("forfeited", false)) or str(record.get("status", "")) == AuthorPublishTypes.STATUS_FORFEITED:
		return {"ok": false, "message": "Ký quỹ tác phẩm đã bị tịch thu trước đó."}
	var amount := snappedf(float(record.get("deposit_ink", 0.0)), 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Ký quỹ tác phẩm đã được xử lý."}
	story_escrow_locked_leaf = snappedf(maxf(0.0, story_escrow_locked_leaf - amount), 0.01)
	record["deposit_ink"] = 0.0
	record["forfeited"] = true
	record["forfeited_at"] = int(Time.get_unix_time_from_system())
	record["status"] = AuthorPublishTypes.STATUS_FORFEITED
	if not case_id.is_empty():
		record["report_case_id"] = case_id
	var entry := _entry("story_escrow_forfeit", label, 0.0, "INK", "Đã tịch thu", detail)
	entry["story_id"] = story_id
	if not case_id.is_empty():
		entry["case_id"] = case_id
	_append(entry)
	_save()
	return {"ok": true, "message": "Đã tịch thu %s INK ký quỹ." % UiKit.token(amount), "entry": entry}
