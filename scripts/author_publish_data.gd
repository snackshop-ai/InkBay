class_name AuthorPublishData
extends RefCounted

const AUTHOR_NAME := ""
const AUTHOR_USER_ID := ""
const SEED_STORY_ID := ""
const SEED_STORY_TITLE := ""
const SEED_DAYS_ELAPSED := 0
const REPORTER_NAMES: Array = []
const MODERATOR_ANON_CODES: Array = []
const MODERATOR_TIERS: Array = []

static func reporters() -> Array:
	return []

static func moderators() -> Array:
	return []

static func _tier_weight_permille(tier: int) -> int:
	match tier:
		2:
			return 1250
		3:
			return 1500
		_:
			return 1000

static func tier_weight(tier: int) -> float:
	return float(_tier_weight_permille(tier)) / 1000.0

static func seed_escrow(_now: int) -> Dictionary:
	return {}