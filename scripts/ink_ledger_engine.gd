class_name InkLedgerEngine
extends RefCounted

# Toàn bộ phép tính thuần của "Lịch sử biến động INK".
# Chỉ phân loại, định dạng và mô tả tác động của bản ghi có thật; không tạo INK.

const RATE_NOTE := "100 INK = 1 Pi"


static func source_key(entry: Dictionary) -> String:
	return InkLedgerTypes.source_for_type(str(entry.get("type", "")))


static func source_label(entry: Dictionary) -> String:
	return InkLedgerTypes.source_label(source_key(entry))


static func type_label(entry: Dictionary) -> String:
	# Dòng chỉ ghi nhận mốc xử lý (mở phễu, mở phiên...) cần nhãn riêng, không
	# mượn nhãn của khoản cọc thật để tránh hiểu nhầm là tiền vừa bị trừ. Nhãn
	# kèm ghi chú "không trừ ví" vì dòng này không làm đổi số dư nào.
	var override := str(entry.get("type_label_override", "")).strip_edges()
	var base := AppLanguage.t(override) if not override.is_empty() else AppLanguage.t(InkLedgerTypes.type_label(str(entry.get("type", ""))))
	if bool(entry.get("event_only", false)) and not bool(entry.get("external", false)):
		return AppLanguage.tf("%s · không trừ ví", [base])
	return base


static func label_text(entry: Dictionary) -> String:
	var label := str(entry.get("label", "Biến động INK"))
	if str(entry.get("type", "")) == "recovery_debt":
		return AppLanguage.t(label)
	return label


static func detail_text(entry: Dictionary) -> String:
	var detail := str(entry.get("detail", ""))
	if str(entry.get("type", "")) == "recovery_debt":
		return AppLanguage.t(detail)
	return detail


## Sổ cái làm tròn XUỐNG tới 0,01 INK: hiển thị không bao giờ cao hơn số thật.
static func floor_ink(value: float) -> float:
	return floorf(maxf(0.0, value) * 100.0 + 0.000001) / 100.0


static func ink_value(entry: Dictionary) -> float:
	var change := absf(float(entry.get("change", 0.0)))
	if change > 0.000001:
		return floor_ink(change)
	if InkLedgerTypes.CREDIT_LOCK_TYPES.has(str(entry.get("type", ""))):
		var amount := absf(float(entry.get("amount_ink", 0.0)))
		if amount > 0.000001:
			return floor_ink(amount)
	var display := absf(float(entry.get("display_ink", 0.0)))
	if display > 0.000001:
		return floor_ink(display)
	return floor_ink(change)


static func ink_equiv(entry: Dictionary) -> float:
	if str(entry.get("unit", "INK")) == "Pi":
		return floor_ink(absf(float(entry.get("ink_equiv", float(entry.get("change", 0.0)) * 100.0))))
	return ink_value(entry)


## Chia đúng 100% giá mở khóa chương trả phí: 90% tác giả/dịch giả, 1% người mời
## (trích trong 10% phí nền tảng) và 9% nền tảng. Làm tròn xuống từng phần rồi
## dồn phần dư vào nền tảng để tổng luôn bằng đúng số INK độc giả đã trả.
static func allocate_unlock_price(price_ink: float) -> Dictionary:
	var price := floor_ink(price_ink)
	var author := floor_ink(price * 0.9)
	var inviter := floor_ink(price * 0.01)
	var platform := floor_ink(price - author - inviter)
	return {"price": price, "author": author, "inviter": inviter, "platform": platform}


## Dòng chỉ ghi nhận mốc xử lý (event_only, không external) không làm đổi số dư,
## nên không có quy đổi Pi: tránh cặp "0 INK ≈ 0,2 Pi" khiến người đọc tưởng
## vừa mất 20 INK.
static func has_money_movement(entry: Dictionary) -> bool:
	if bool(entry.get("event_only", false)) and not bool(entry.get("external", false)):
		return false
	return ink_value(entry) > 0.000001


static func pi_value(entry: Dictionary) -> float:
	if not has_money_movement(entry):
		return 0.0
	return WalletVaultEngine.to_pi(ink_equiv(entry))


static func pi_label(entry: Dictionary) -> String:
	return "%s Pi" % pi_token(pi_value(entry))


## Pi nhỏ hơn 1 vẫn giữ tới 4 chữ số để khoản 1,2 INK không bị làm tròn thành 0,01 Pi.
static func pi_token(pi_amount: float) -> String:
	var value := floorf(maxf(0.0, pi_amount) * 10000.0 + 0.000001) / 10000.0
	if value >= 1.0:
		return UiKit.token(floorf(value * 100.0 + 0.000001) / 100.0)
	var text := "%.4f" % value
	while text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text.replace(".", ",")


static func is_lock(entry: Dictionary) -> bool:
	var type := str(entry.get("type", ""))
	if InkLedgerTypes.is_forfeit(type):
		return true
	if InkLedgerTypes.LOCK_TYPES.has(type):
		return true
	if type == "translator_pool" or type == "review_pool":
		return float(entry.get("change", 0.0)) < -0.000001
	return false


static func is_refund(entry: Dictionary) -> bool:
	var type := str(entry.get("type", ""))
	if InkLedgerTypes.REFUND_TYPES.has(type):
		return true
	if type == "translator_pool" or type == "review_pool":
		return float(entry.get("change", 0.0)) > 0.000001
	return false


## Chuỗi biến động gọn theo đặc tả: +... INK / -... INK / Khóa ... INK.
static func amount_text(entry: Dictionary) -> String:
	var ink := ink_value(entry)
	var change := float(entry.get("change", 0.0))
	var type := str(entry.get("type", ""))
	if type == "recovery_debt" and ink > 0.000001:
		return AppLanguage.tf("Chờ đối soát · %s INK", [UiKit.token(ink)])
	if bool(entry.get("event_only", false)):
		if bool(entry.get("external", false)) and ink > 0.000001:
			return "%s INK" % UiKit.token(ink)
		return "0 INK"
	if bool(entry.get("external", false)):
		return "%s INK" % UiKit.token(ink)
	if InkLedgerTypes.is_forfeit(type):
		if ink <= 0.000001:
			return "0 INK"
		return "-%s INK" % UiKit.token(ink)
	if InkLedgerTypes.CREDIT_LOCK_TYPES.has(type):
		if ink <= 0.000001:
			return "0 INK"
		return "+%s INK" % UiKit.token(ink)
	if is_lock(entry):
		if ink <= 0.000001:
			return "0 INK"
		return AppLanguage.tf("Khóa %s INK", [UiKit.token(ink)])
	if change > 0.000001:
		return "+%s INK" % UiKit.token(ink)
	if change < -0.000001:
		return "-%s INK" % UiKit.token(ink)
	return "0 INK"


static func amount_tone(entry: Dictionary) -> String:
	var type := str(entry.get("type", ""))
	if bool(entry.get("event_only", false)) or bool(entry.get("external", false)):
		return "muted"
	if InkLedgerTypes.is_forfeit(type):
		return "out"
	if InkLedgerTypes.CREDIT_LOCK_TYPES.has(type):
		return "locked"
	if is_lock(entry):
		return "locked"
	if float(entry.get("change", 0.0)) < -0.000001:
		return "out"
	return "in"


## Tác động lên hai nhóm số dư. Tổng hai cột không sinh thêm INK:
# khóa chuyển INK khả dụng sang khóa, hoàn chuyển ngược lại.
static func impact(entry: Dictionary) -> Dictionary:
	var type := str(entry.get("type", ""))
	var ink := ink_value(entry)
	var change := float(entry.get("change", 0.0))
	if bool(entry.get("event_only", false)) or bool(entry.get("external", false)):
		return {"available": 0.0, "locked": 0.0}
	if type == "invite_commission_clawback":
		return {"available": -ink, "locked": 0.0}
	if type == "violator_recovery":
		var sources: Dictionary = entry.get("sources", {})
		return {
			"available": -absf(float(sources.get("available", ink))),
			"locked": -absf(float(sources.get("locked", 0.0)))
		}
	if InkLedgerTypes.CREDIT_LOCK_TYPES.has(type):
		return {"available": 0.0, "locked": ink}
	if type == "translation_revenue_released" or type == "author_revenue_released":
		return {"available": ink, "locked": -ink}
	if type == "translation_revenue_clawback" or type == "translation_reader_refund":
		return {"available": 0.0, "locked": -ink}
	# Khoản chia bể đánh giá là INK MỚI từ quỹ phiên, chỉ ghi có vào ngăn khả dụng.
	# Riêng cọc 2 INK của chính người chấm mới là bút toán đảo ngăn khóa.
	if type == "review_pool" and change > 0.000001:
		return {"available": ink, "locked": 0.0}
	if InkLedgerTypes.is_forfeit(type):
		return {"available": 0.0, "locked": -ink}
	if is_lock(entry):
		return {"available": -ink, "locked": ink}
	if is_refund(entry):
		return {"available": ink, "locked": -ink}
	if change > 0.000001:
		return {"available": ink, "locked": 0.0}
	if change < -0.000001:
		return {"available": change, "locked": 0.0}
	return {"available": 0.0, "locked": 0.0}


static func impact_text(value: float) -> String:
	if value > 0.000001:
		return "+%s INK" % UiKit.token(value)
	if value < -0.000001:
		return "-%s INK" % UiKit.token(absf(value))
	return AppLanguage.t("Không đổi")


## Vùng số dư bị tác động, viết đủ để người đọc hiểu tiền đi đâu.
static func balance_area_text(entry: Dictionary) -> String:
	if bool(entry.get("event_only", false)):
		return AppLanguage.t("Không đổi số dư · chỉ ghi nhận mốc xử lý")
	if bool(entry.get("external", false)):
		return AppLanguage.t("Quỹ đối soát · không vào ví của bạn")
	if InkLedgerTypes.CREDIT_LOCK_TYPES.has(str(entry.get("type", ""))):
		return AppLanguage.t("Ghi có Số dư bị khóa (khóa 90 ngày)")
	var values: Dictionary = impact(entry)
	var available := float(values.get("available", 0.0))
	var locked := float(values.get("locked", 0.0))
	if available < -0.000001 and locked > 0.000001:
		return AppLanguage.t("Số dư khả dụng → Số dư bị khóa")
	if available > 0.000001 and locked < -0.000001:
		return AppLanguage.t("Số dư bị khóa → Số dư khả dụng")
	if available > 0.000001:
		return AppLanguage.t("Ghi có Số dư khả dụng")
	if available < -0.000001:
		return AppLanguage.t("Trừ Số dư khả dụng")
	if locked > 0.000001:
		return AppLanguage.t("Ghi có Số dư bị khóa")
	if locked < -0.000001:
		return AppLanguage.t("Trừ Số dư bị khóa")
	return AppLanguage.t("Không đổi số dư")


static func balance_impact_text(entry: Dictionary) -> String:
	var values: Dictionary = impact(entry)
	return AppLanguage.tf("Khả dụng %s · Bị khóa %s", [
		impact_text(float(values.get("available", 0.0))),
		impact_text(float(values.get("locked", 0.0)))
	])


## Nhãn trạng thái chuẩn, tách khỏi chuỗi thô của từng vòng đời.
static func status_key(entry: Dictionary, now: int = 0) -> String:
	var type := str(entry.get("type", ""))
	if InkLedgerTypes.CLAW_TYPES.has(type):
		return InkLedgerTypes.STATUS_CLAWED
	if InkLedgerTypes.REFUND_VIOLATION_TYPES.has(type):
		return InkLedgerTypes.STATUS_REFUNDED_VIOLATION
	if InkLedgerTypes.ACTIVE_STAKE_TYPES.has(type) and is_lock(entry):
		return InkLedgerTypes.STATUS_STAKE
	if InkLedgerTypes.NINETY_DAY_LOCK_TYPES.has(type) and (is_lock(entry) or InkLedgerTypes.CREDIT_LOCK_TYPES.has(type)):
		return InkLedgerTypes.STATUS_LOCKED90
	if InkLedgerTypes.PENDING_TYPES.has(type):
		return InkLedgerTypes.STATUS_PENDING
	if is_lock(entry):
		return InkLedgerTypes.STATUS_PENDING
	if is_refund(entry):
		return InkLedgerTypes.STATUS_AVAILABLE
	if float(entry.get("change", 0.0)) > 0.000001:
		return InkLedgerTypes.STATUS_AVAILABLE
	return InkLedgerTypes.STATUS_COMPLETED


static func status_label(entry: Dictionary, now: int = 0) -> String:
	return InkLedgerTypes.status_label(status_key(entry, now))


static func status_tone(entry: Dictionary) -> String:
	var key := status_key(entry)
	if key == InkLedgerTypes.STATUS_AVAILABLE:
		return "ok"
	if key == InkLedgerTypes.STATUS_LOCKED90 or key == InkLedgerTypes.STATUS_STAKE:
		return "gold"
	if key == InkLedgerTypes.STATUS_PENDING:
		return "pending"
	if key == InkLedgerTypes.STATUS_REFUNDED_VIOLATION or key == InkLedgerTypes.STATUS_CLAWED:
		return "warn"
	return "muted"


## Mốc thời hạn 30 / 90 ngày hoặc 48 giờ của khoản đang chờ xử lý.
static func deadline_info(entry: Dictionary, now: int) -> Dictionary:
	var type := str(entry.get("type", ""))
	if not is_lock(entry) \
			and not InkLedgerTypes.CREDIT_LOCK_TYPES.has(type) \
			and not InkLedgerTypes.PENDING_TYPES.has(type):
		return {"has": false}
	var days := 0
	var hours := 0
	var at := 0
	var started := int(entry.get("at_unix", now))
	if entry.has("deadline_hours"):
		hours = int(entry.get("deadline_hours", 0))
		at = int(entry.get("deadline_at", started + hours * 3600))
	elif type == "review_stake" or type == "review_pool":
		days = 3
		at = int(entry.get("deadline_at", started + days * 86400))
	elif type == "appeal_deposit" or type == "appeal_deposit_locked":
		hours = 48
		at = int(entry.get("deadline_at", started + hours * 3600))
	elif type == "moderation_stake":
		hours = 48
		at = int(entry.get("deadline_at", started + hours * 3600))
	elif (type == "report_deposit" or type == "report_deposit_locked") and str(entry.get("status", "")).to_lower().contains("phễu"):
		hours = 48
		at = int(entry.get("deadline_at", int(entry.get("opened_funnel_at", started)) + hours * 3600))
	elif entry.has("deadline_at"):
		at = int(entry.get("deadline_at", 0))
		days = int(entry.get("deadline_days", 0))
	elif type == "translation_revenue_locked" or type == "author_revenue_locked":
		days = WalletVaultTypes.TRANSLATION_LOCK_DAYS
		at = int(entry.get("earned_at", started)) + days * 86400
	elif type == "story_deposit_locked" or type == "story_escrow":
		days = WalletVaultTypes.STORY_DEPOSIT_DAYS
		at = started + days * 86400
	elif type == "report_deposit_locked" or type == "report_deposit":
		days = WalletVaultTypes.REPORT_WINDOW_DAYS
		at = int(entry.get("opened_at", started)) + days * 86400
	elif type == "translator_pool" and (entry.has("application_id") or str(entry.get("label", "")).contains("ứng tuyển")):
		days = 30
		at = started + days * 86400
	elif type == "stake_locked" or type == "story_stake":
		at = int(entry.get("ends_at", 0))
		if at <= 0:
			return {"has": false}
	else:
		return {"has": false}
	if at <= 0:
		at = started + maxi(days, 1) * 86400
	if hours > 0:
		var remaining_hours := maxi(0, int(ceil(float(at - now) / 3600.0)))
		var tail_hours := AppLanguage.tf("còn %d giờ", [remaining_hours]) if remaining_hours > 0 else AppLanguage.t("đã tới hạn")
		return {
			"has": true,
			"hours": hours,
			"days": 0,
			"at": at,
			"remaining_hours": remaining_hours,
			"label": AppLanguage.tf("Thời hạn %d giờ · %s · %s", [hours, WalletVaultEngine.short_date_label(at), tail_hours])
		}
	var remaining := WalletVaultEngine.days_left(at, now)
	var tail := AppLanguage.tf("còn %d ngày", [remaining]) if remaining > 0 else AppLanguage.t("đã tới hạn")
	var prefix := AppLanguage.tf("Thời hạn %d ngày", [days]) if days > 0 else AppLanguage.t("Kỳ hạn")
	return {
		"has": true,
		"days": days,
		"at": at,
		"remaining": remaining,
		"label": "%s · %s · %s" % [prefix, WalletVaultEngine.date_label(at), tail]
	}


static func filter_entries(entries: Array, filter_key: String) -> Array:
	if filter_key == InkLedgerTypes.FILTER_ALL:
		return entries.duplicate()
	var rows: Array = []
	for entry in entries:
		var item: Dictionary = entry
		if source_key(item) == filter_key:
			rows.append(item)
	return rows


static func filter_by_status(entries: Array, status_key_value: String, now: int = 0) -> Array:
	if status_key_value == InkLedgerTypes.STATUS_ALL:
		return entries.duplicate()
	var rows: Array = []
	for entry in entries:
		var item: Dictionary = entry
		if status_key(item, now) == status_key_value:
			rows.append(item)
	return rows


static func filter_count(entries: Array, filter_key: String) -> int:
	return filter_entries(entries, filter_key).size()


## Tổng tác động RÒNG của đúng các dòng đang hiển thị. Đây không phải số dư
# hiện tại: mỗi bút toán chuyển INK thật giữa hai ngăn hoặc ghi có/ghi nợ thật.
static func summarize(entries: Array) -> Dictionary:
	var available := 0.0
	var locked := 0.0
	for row in entries:
		var values := impact(row as Dictionary)
		available += float(values.get("available", 0.0))
		locked += float(values.get("locked", 0.0))
	return {
		"available": snappedf(available, 0.01),
		"locked": snappedf(locked, 0.01)
	}


static func summary_text(entries: Array) -> String:
	var totals := summarize(entries)
	return AppLanguage.tf("Khả dụng %s · Bị khóa %s", [
		impact_text(float(totals.get("available", 0.0))),
		impact_text(float(totals.get("locked", 0.0)))
	])


static func rate_line(entry: Dictionary) -> String:
	return "%s · %s ≈ %s" % [RATE_NOTE, amount_text(entry), pi_label(entry)]


## Giải thích bút toán: vai trò, cách tính và nguồn INK thật.
static func breakdown_lines(entry: Dictionary) -> Array:
	var rows: Array = []
	var type := str(entry.get("type", ""))
	var amount := ink_value(entry)
	if bool(entry.get("event_only", false)):
		rows.append(_line("Chỉ ghi nhận mốc xử lý", "Dòng này không cộng/trừ thêm INK. Khoản cọc liên quan đã được khóa ở bút toán gốc, nên số dư không đổi lần hai."))
	if bool(entry.get("external", false)):
		rows.append(_line("Khoản ngoài ví", "Bút toán này chuyển INK vào ví độc giả hoặc quỹ đối soát; không cộng hay trừ số dư của bạn."))
	match type:
		"unlock_earning", "chapter_unlock_leaf", "author_revenue_locked", "author_revenue_released":
			rows.append(_line("Phân bổ 100%", "90% tác giả/dịch giả (khóa 90 ngày) + 1% người mời (trích từ 10% phí nền tảng) + 9% nền tảng giữ lại."))
			rows.append(_line("Nguồn tiền", "Lấy từ đúng lượt mở khóa chương trả phí của độc giả; không phát sinh INK ngoài số đã trả."))
			if type != "chapter_unlock_leaf" and amount > 0.0:
				rows.append(_line("Giá trị ghi nhận", "%s INK là phần 90%% của lượt mở khóa; phần 10%% còn lại chia 1%% người mời và 9%% nền tảng." % UiKit.token(amount)))
			if type == "author_revenue_locked":
				rows.append(_line("Vị trí số dư", "Phần 90% được ghi thẳng vào Số dư bị khóa 90 ngày, không trừ từ Số dư khả dụng của bạn."))
		"invite_commission":
			rows.append(_line("Cách tính 1%", "1% giá mở khóa chương trả phí, trích từ 10% phí nền tảng; giữ 90 ngày rà soát trước khi dùng."))
			rows.append(_line("Phạm vi", "Chỉ áp dụng lượt mở khóa chương trả phí của người được mời; không áp dụng cho Tip, cọc hay Stake."))
		"invite_commission_clawback":
			rows.append(_line("Thu hồi hoa hồng", "Lượt mở khóa bị hoàn do vi phạm nên khoản 1% của người mời bị thu hồi; phần đã dùng ghi nợ đối soát, không in INK."))
		"translation_revenue_locked", "translation_revenue_released", "author_revenue_released":
			rows.append(_line("Khóa 90 ngày", "Doanh thu bản dịch giữ đủ 90 ngày để rà soát chất lượng; Tip trực tiếp không bị khóa."))
			rows.append(_line("Tỷ lệ chia", "Theo tỷ lệ tác giả/dịch giả đã chốt trong tin tuyển; nền tảng giữ phần còn lại của phí nền tảng."))
			if type == "translation_revenue_locked":
				rows.append(_line("Vị trí số dư", "Doanh thu được ghi thẳng vào Số dư bị khóa 90 ngày; không trừ từ Số dư khả dụng của bạn."))
		"translation_revenue_clawback":
			rows.append(_line("Thu hồi vi phạm", "Doanh thu bản dịch bị hủy được hoàn lại cho độc giả đã trả tiền mở khóa."))
			rows.append(_line("Thứ tự 4 nguồn", "Số dư khả dụng → doanh thu khóa 90 ngày còn lại → ghi nợ đối soát → quỹ dự phòng vận hành (0 nếu chưa có)."))
		"translation_reader_refund", "unlock_refund", "reader_unlock_refund":
			rows.append(_line("Hoàn do vi phạm", "Độc giả được hoàn đúng số INK đã trả cho chương/bản dịch bị chốt vi phạm."))
			rows.append(_line("Không hoàn Tip", "Tip trực tiếp đã cộng vào Số dư khả dụng và không nằm trong diện hoàn phí mở khóa."))
		"story_escrow", "story_deposit_locked", "story_escrow_refund", "story_deposit_refunded":
			rows.append(_line("Ký quỹ tác phẩm", "1.000 INK khóa 90 ngày cho lần xuất bản đầu; sạch vi phạm thì hoàn đủ, không đặt cọc lại khi sửa truyện."))
			rows.append(_line("Khi vi phạm", "Quỹ tịch thu chia 20% người tố cáo đúng và 80% kiểm duyệt viên theo trọng số."))
		"story_escrow_forfeit":
			rows.append(_line("Tịch thu ký quỹ", "1.000 INK (và 100 INK cọc khiếu nại nếu có) bị tịch thu, chia 20% / 80%, không in thêm INK."))
		"translator_pool", "translator_fee":
			rows.append(_line("Cọc ứng tuyển dịch", "200 INK giữ trong hàng chờ 30 ngày; không được chọn thì hoàn đủ."))
			rows.append(_line("Chi trả", "Chỉ ứng viên được tác giả chấp nhận mới chi trả cọc cho hội đồng bản ngữ."))
		"review_stake", "review_pool":
			rows.append(_line("Cọc đánh giá", "2 INK mỗi lượt; quỹ phiên = (200 + 2N) INK, phiên 10 ngày, tối thiểu 3 lượt hợp lệ."))
			rows.append(_line("Mất cọc", "Chấm sơ sài hoặc lệch quá ±1,5 so với mặt bằng thì mất 2 INK; làm đúng thì hoàn cọc và nhận phần chia quỹ theo trọng số tầng."))
		"report_deposit", "report_deposit_locked", "report_deposit_refund", "report_deposit_refunded":
			rows.append(_line("Cọc tố cáo", "20 INK cho một vụ; gom trọn 30 ngày, hết hạn cần từ 5 độc giả khác nhau trở lên để mở phễu."))
			rows.append(_line("Phễu 48 giờ", "Tối đa 1 lần gia hạn, tối thiểu 10 phiếu; chưa đủ thì hoàn 100% cọc, đủ và đúng thì chia thưởng."))
		"report_deposit_forfeit":
			rows.append(_line("Tịch thu cọc tố cáo", "Cọc 20 INK không hoàn khi tố cáo sai; khoản thu vào quỹ đối soát, không in INK."))
		"moderation_stake", "moderation_stake_refund", "moderation_stake_forfeit":
			rows.append(_line("Cọc kiểm duyệt", "5 INK mỗi phiếu; chấm đúng thì hoàn 100% cọc và nhận phần 80% theo trọng số cấp bậc."))
			rows.append(_line("Thời hạn", "Phiên kiểm duyệt 48 giờ, tối thiểu 10 phiếu; chấm sai thì mất cọc."))
		"appeal_deposit", "appeal_deposit_locked", "appeal_deposit_refund", "appeal_deposit_refunded":
			rows.append(_line("Cọc khiếu nại", "100 INK để Cấp 2 & Cấp 3 xét lại; thắng giữ chu kỳ 90 ngày và hoàn đủ 100 INK."))
			rows.append(_line("Thời hạn", "48 giờ, tối đa 1 lần gia hạn, tối thiểu 10 phiếu; thua thì mất cọc."))
		"appeal_deposit_forfeit", "appeal_deposit_forfeited":
			rows.append(_line("Tịch thu khiếu nại", "100 INK cọc không hoàn; tổng quỹ 1.100 INK chia 20% người tố cáo đúng / 80% kiểm duyệt đúng."))
		"settlement_reporter_share", "settlement_moderator_share":
			rows.append(_line("Chia thưởng vi phạm", "20% cho người tố cáo đúng, 80% cho kiểm duyệt đúng theo trọng số 1,0x / 1,25x / 1,5x."))
			rows.append(_line("Nguồn quỹ", "Chỉ chia số INK thật đã tịch thu từ ký quỹ/cọc; không in thêm INK."))
		"stake_locked", "stake_refunded", "story_stake", "story_unstake_refund", "AUTO_UNSTAKE_REFUND":
			rows.append(_line("Stake INK", "Tăng Boost Score và mở quyền mua NFT; hoàn 100% gốc khi đáo hạn, không lãi, không INK thưởng."))
			rows.append(_line("Boost Score", "Boost Score = số INK stake × hệ số kỳ hạn (<60 ngày 1,0x; ≥60 ngày 1,5x; ≥90 ngày 2,0x; ≥180 ngày 3,0x). Quyền mua NFT mở theo tiến độ Boost, không in thêm INK."))
			rows.append(_line("Chống tự stake", "Tác giả và dịch giả của chính bộ truyện không được stake vào tác phẩm đó."))
		"tip_direct", "tip_author", "tip_translator":
			rows.append(_line("Tip trực tiếp", "Cộng thẳng vào Số dư khả dụng, dùng ngay; không khóa 90 ngày và không nằm trong diện hoàn phí mở khóa khi vi phạm."))
		"pi_deposit":
			rows.append(_line("Nạp Pi", "Pi chỉ dùng ở cổng thanh toán ngoài; nền tảng quy đổi đúng số Pi đã trả theo 100 INK = 1 Pi."))
		"pi_withdrawal", "ink_withdrawal", "swap_in", "swap_out":
			rows.append(_line("Rút / quy đổi", "Quy đổi cố định 100 INK = 1 Pi; phí rút trừ trên Pi, phần còn lại về ví Pi liên kết."))
		"recovery_debt", "violator_recovery":
			rows.append(_line("Thu hồi 4 nguồn", "Số dư khả dụng → doanh thu khóa 90 ngày còn lại → ghi nợ đối soát → quỹ dự phòng vận hành (0 nếu chưa có)."))
			rows.append(_line("Không âm ví", "Phần chưa thu đủ ghi thành nợ đối soát, tự trừ khi có INK mới; không in INK."))
	rows.append(_line("Sổ cái khép kín", "Mọi bút toán lấy từ INK thật đã có; hệ thống không in thêm INK ảo ở bất kỳ bước nào."))
	return rows


static func _line(title: String, value: String) -> Dictionary:
	return {"title": title, "value": value}
