class_name WalletTypes
extends RefCounted

const RATE_INK_PER_PI := 100.0
const FILTER_ALL := "all"
const FILTER_SWAP := "swap"
const FILTER_STAKE := "stake"
const FILTER_EARNINGS := "earnings"
const TYPE_SWAP_IN := "swap_in"
const TYPE_SWAP_OUT := "swap_out"
const TYPE_TRANSLATOR_FEE := "translator_fee"
const TYPE_TRANSLATOR_POOL := "translator_pool"
const TYPE_REVIEW_STAKE := "review_stake"
const TYPE_REVIEW_POOL := "review_pool"
const TYPE_AUTHOR_DEPOSIT := "author_deposit"
const TYPE_UNLOCK_EARNING := "unlock_earning"
const TYPE_PI_WITHDRAWAL := "pi_withdrawal"
const PI_WALLET_ADDRESS := "pi_user_7a3f19c4be82d0a7ff31c5e9b0d6a8c2f4b184k2"

static func parse_amount(text: String) -> float:
	var normalized := text.strip_edges().replace(" ", "").replace(",", ".")
	if normalized.is_empty() or not normalized.is_valid_float():
		return 0.0
	return float(normalized)

static func amount(value: float) -> String:
	return UiKit.token(value)
