class_name WalletVaultData
extends RefCounted

const MEMBER_NAME := ""

static func reporters() -> Array:
	return []

static func moderators() -> Array:
	return []

static func seed(_now: int) -> Dictionary:
	return {"seeded": false, "translation": [], "reports": [], "appeal": {}, "stakes": [], "ledger": []}