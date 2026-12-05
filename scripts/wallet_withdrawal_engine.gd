class_name WalletWithdrawalEngine
extends RefCounted

## Cơ chế "Rút Pi về ví của tôi" theo kinh tế khép kín 100 INK = 1 Pi.
# Toàn bộ là hàm thuần: không đọc/ghi user://, không tự tạo INK. Số Pi quy đổi
# lấy từ INK khả dụng đã có; phí rút 0,01 Pi trừ thẳng vào số Pi quy đổi.

const RATE_INK_PER_PI := 100.0
const MIN_WITHDRAW_INK := 10.0
const WITHDRAW_FEE_PI := 0.01

const MESSAGE_EMPTY := "Nhập số INK lớn hơn 0."
const MESSAGE_MIN := "Ngưỡng rút tối thiểu là 10 INK"
const MESSAGE_OVER := "Số INK rút vượt quá số dư INK khả dụng (INK đang bị khóa không thể rút)"
const MESSAGE_WALLET := "Chỉ có thể gửi Pi về ví đang liên kết với tài khoản này."
const MESSAGE_NO_WALLET := "Chưa liên kết ví Pi cho tài khoản này. Hãy liên kết ví Pi trước khi rút."

const STATUS_COMPLETED := "Hoàn thành"
const STATUS_PENDING := "Đang chờ xử lý"
const STATUS_FAILED := "Thất bại / Hoàn lại"

const FILTER_ALL := "all"
const FILTER_DEPOSIT := "deposit"
const FILTER_WITHDRAW := "withdraw"
const FILTER_LABEL_ALL := "Tất cả"
const FILTER_LABEL_DEPOSIT := "Nạp INK"
const FILTER_LABEL_WITHDRAW := "Rút Pi"
const FILTERS := [
	[FILTER_ALL, FILTER_LABEL_ALL],
	[FILTER_DEPOSIT, FILTER_LABEL_DEPOSIT],
	[FILTER_WITHDRAW, FILTER_LABEL_WITHDRAW]
]


static func round_ink(value: float) -> float:
	return snappedf(maxf(0.0, value), 0.01)


static func round_pi(value: float) -> float:
	return snappedf(maxf(0.0, value), 0.0001)


static func gross_pi(ink_amount: float) -> float:
	return round_pi(round_ink(ink_amount) / RATE_INK_PER_PI)


static func net_pi(ink_amount: float) -> float:
	return round_pi(maxf(0.0, gross_pi(ink_amount) - WITHDRAW_FEE_PI))


static func pi_text(pi_amount: float) -> String:
	return ("%.2f" % maxf(0.0, pi_amount)).replace(".", ",")


## Ràng buộc rút: tối thiểu 10 INK và không vượt INK khả dụng. INK đang khóa
## (ký quỹ, doanh thu 90 ngày, cọc ứng tuyển...) không nằm trong available_ink.
static func validate(ink_amount: float, available_ink: float) -> String:
	var ink := round_ink(ink_amount)
	if ink <= 0.0:
		return MESSAGE_EMPTY
	if ink < MIN_WITHDRAW_INK - 0.000001:
		return MESSAGE_MIN
	if ink > round_ink(available_ink) + 0.000001:
		return MESSAGE_OVER
	return ""


static func destination_error(destination: String) -> String:
	if WalletTypes.PI_WALLET_ADDRESS.strip_edges().is_empty():
		return MESSAGE_NO_WALLET
	if destination.strip_edges() != WalletTypes.PI_WALLET_ADDRESS:
		return MESSAGE_WALLET
	return ""


static func quote(ink_amount: float, available_ink: float) -> Dictionary:
	var ink := round_ink(ink_amount)
	var gross := gross_pi(ink)
	var net := round_pi(maxf(0.0, gross - WITHDRAW_FEE_PI))
	var error := validate(ink, available_ink)
	return {
		"ink": ink,
		"gross_pi": gross,
		"fee_pi": WITHDRAW_FEE_PI,
		"net_pi": net,
		"error": error,
		"valid": error.is_empty()
	}


## Tiền tố mã giao dịch: WD cho lần rút Pi, DP cho lần nạp INK, còn lại theo loại.
static func id_prefix(type: String) -> String:
	match type:
		WalletTypes.TYPE_INK_WITHDRAWAL, WalletTypes.TYPE_PI_WITHDRAWAL:
			return "WD"
		WalletTypes.TYPE_PI_DEPOSIT:
			return "DP"
		_:
			return type.substr(0, 2).to_upper()


static func status_kind(status: String) -> String:
	var text := status.to_lower()
	if text.contains("hoàn thành"):
		return "done"
	if text.contains("chờ") or text.contains("pending"):
		return "pending"
	if text.contains("thất bại") or text.contains("hoàn lại") or text.contains("hoàn"):
		return "failed"
	return "pending"


static func is_deposit(entry: Dictionary) -> bool:
	return str(entry.get("type", "")) == WalletTypes.TYPE_PI_DEPOSIT


static func is_withdrawal(entry: Dictionary) -> bool:
	var type := str(entry.get("type", ""))
	return type == WalletTypes.TYPE_INK_WITHDRAWAL or type == WalletTypes.TYPE_PI_WITHDRAWAL


static func funding_entries(ledger: Array, filter_key: String) -> Array:
	var rows: Array = []
	for entry in ledger:
		var item: Dictionary = entry
		var deposit := is_deposit(item)
		var withdrawal := is_withdrawal(item)
		if filter_key == FILTER_DEPOSIT and not deposit:
			continue
		if filter_key == FILTER_WITHDRAW and not withdrawal:
			continue
		if filter_key == FILTER_ALL and not (deposit or withdrawal):
			continue
		rows.append(item)
	return rows


static func type_label(entry: Dictionary) -> String:
	return "Nạp INK" if is_deposit(entry) else "Rút Pi về ví"


static func deposited_pi(entry: Dictionary) -> float:
	if entry.has("pi_paid"):
		return float(entry.get("pi_paid", 0.0))
	var change := absf(float(entry.get("change", 0.0)))
	if str(entry.get("unit", "INK")) == "Pi":
		return change
	return round_pi(change / RATE_INK_PER_PI)


static func withdrawn_ink(entry: Dictionary) -> float:
	if entry.has("ink_amount"):
		return round_ink(float(entry.get("ink_amount", 0.0)))
	var change := absf(float(entry.get("change", 0.0)))
	if str(entry.get("unit", "INK")) == "Pi":
		return 0.0
	return round_ink(change)


static func withdrawn_gross_pi(entry: Dictionary) -> float:
	if entry.has("gross_pi"):
		return round_pi(float(entry.get("gross_pi", 0.0)))
	var change := absf(float(entry.get("change", 0.0)))
	if str(entry.get("unit", "INK")) == "Pi":
		return round_pi(change)
	return gross_pi(change)


static func withdrawn_fee_pi(entry: Dictionary) -> float:
	if entry.has("fee_pi"):
		return round_pi(float(entry.get("fee_pi", 0.0)))
	return WITHDRAW_FEE_PI if is_withdrawal(entry) else 0.0


static func withdrawn_net_pi(entry: Dictionary) -> float:
	if entry.has("net_pi"):
		return round_pi(float(entry.get("net_pi", 0.0)))
	return round_pi(maxf(0.0, withdrawn_gross_pi(entry) - withdrawn_fee_pi(entry)))


static func amount_summary(entry: Dictionary) -> String:
	if is_deposit(entry):
		var ink := absf(float(entry.get("change", 0.0)))
		return "+%s INK · nạp %s Pi" % [UiKit.token(ink), pi_text(deposited_pi(entry))]
	var ink := withdrawn_ink(entry)
	if ink <= 0.0:
		return "−%s Pi" % pi_text(withdrawn_gross_pi(entry))
	return "−%s INK · quy đổi %s Pi" % [UiKit.token(ink), pi_text(withdrawn_gross_pi(entry))]


static func fee_summary(entry: Dictionary) -> String:
	if not is_withdrawal(entry):
		return ""
	return "Phí rút %s Pi · thực nhận %s Pi" % [pi_text(withdrawn_fee_pi(entry)), pi_text(withdrawn_net_pi(entry))]
