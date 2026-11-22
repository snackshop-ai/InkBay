class_name AuthorPublishData
extends RefCounted

const AUTHOR_NAME := "Hạ Vũ"
const AUTHOR_USER_ID := "author_havu"
const SEED_STORY_ID := "s1"
const SEED_STORY_TITLE := "Người Giữ Đèn Biển"
const SEED_DAYS_ELAPSED := 37

const REPORTER_NAMES := [
	"Ngọc Hân", "Minh Quân", "Thu Trang", "Bảo Long", "Hà My",
	"Đức Anh", "Phương Linh", "Gia Bảo", "Khánh Vy", "Tuấn Kiệt"
]

const MODERATOR_ANON_CODES := ["C1-A7F", "C1-K2M", "C1-P9Q", "C2-M3K", "C2-T7V", "C2-D4R", "C3-X9P", "C3-N6B", "C3-H2L"]
const MODERATOR_TIERS := [1, 1, 1, 2, 2, 2, 3, 3, 3]

static func reporters() -> Array:
	var out: Array = []
	for index in REPORTER_NAMES.size():
		out.append({"name": str(REPORTER_NAMES[index]), "deposit_ink": AuthorPublishTypes.REPORT_DEPOSIT_INK})
	return out

static func moderators() -> Array:
	var out: Array = []
	for index in MODERATOR_ANON_CODES.size():
		var tier := int(MODERATOR_TIERS[index])
		out.append({
			"anon_code": str(MODERATOR_ANON_CODES[index]),
			"tier": tier,
			"weight_permille": _tier_weight_permille(tier),
			"stake_ink": AuthorPublishTypes.MODERATION_STAKE_INK
		})
	return out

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

static func seed_escrow(now: int) -> Dictionary:
	var proof := {
		"origin": AuthorPublishTypes.ORIGIN_FIRST,
		"verified": true,
		"label": "Đã xác thực tác giả gốc",
		"web2_title": "",
		"web2_url": "",
		"code": ""
	}
	return AuthorPublishEngine.new_escrow(
		SEED_STORY_ID,
		SEED_STORY_TITLE,
		AUTHOR_NAME,
		AUTHOR_USER_ID,
		proof,
		now - SEED_DAYS_ELAPSED * 86400
	)