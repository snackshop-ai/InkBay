class_name StoryChatTypes
extends RefCounted

## Hằng số và nhãn dùng chung cho phòng chat cộng đồng theo từng bộ truyện.
## Tệp này không đọc/ghi state và không phát sinh INK.

const ROLE_AUTHOR := "Tác giả"
const ROLE_TRANSLATOR := "Dịch giả"
const ROLE_READER := "Độc giả"
const ROLES := [ROLE_AUTHOR, ROLE_TRANSLATOR, ROLE_READER]

const MAX_MESSAGE_CHARS := 500
const MAX_PINNED := 1
const INK_PER_PI := 100.0

const ERROR_EMPTY := "EMPTY_MESSAGE"
const ERROR_TOO_LONG := "MESSAGE_TOO_LONG"
const ERROR_REPLY_MISSING := "REPLY_TARGET_MISSING"
const ERROR_MESSAGE_MISSING := "MESSAGE_MISSING"
const ERROR_NOT_AUTHOR := "PIN_AUTHOR_ONLY"

const KNOWN_IDS := {
	"Hạ Vũ": "author_havu",
	"Trần Mộc": "author_tranmoc",
	"Linh San": "author_linhsan",
	"Đỗ Nam": "author_donam",
	"Minh Anh": "translator_minhanh",
	"Ngọc Hân": "reader_demo",
	"Bảo Trân": "reader_tier2",
	"Quốc Huy": "reader_tier3"
}

const DISPLAY_NAMES := {
	"reader_demo": "Ngọc Hân",
	"reader_tier2": "Bảo Trân",
	"reader_tier3": "Quốc Huy",
	"author_havu": "Hạ Vũ",
	"author_tranmoc": "Trần Mộc",
	"author_linhsan": "Linh San",
	"author_donam": "Đỗ Nam",
	"translator_minhanh": "Minh Anh"
}


static func normalize_role(raw: Variant) -> String:
	var value := str(raw).strip_edges()
	if value == ROLE_AUTHOR or value.to_lower() == "author":
		return ROLE_AUTHOR
	if value == ROLE_TRANSLATOR or value.to_lower() == "translator":
		return ROLE_TRANSLATOR
	return ROLE_READER


static func role_key(role: String) -> String:
	match normalize_role(role):
		ROLE_AUTHOR:
			return "author"
		ROLE_TRANSLATOR:
			return "translator"
		_:
			return "reader"


static func role_color(role: String) -> Color:
	match normalize_role(role):
		ROLE_AUTHOR:
			return UiKit.PINE
		ROLE_TRANSLATOR:
			return UiKit.ACCENT
		_:
			return UiKit.INK_2


static func role_chip_bg(role: String) -> Color:
	match normalize_role(role):
		ROLE_AUTHOR:
			return UiKit.WARN_BG
		ROLE_TRANSLATOR:
			return UiKit.ACCENT_SOFT
		_:
			return UiKit.PAPER_DEEP


static func role_chip_fg(role: String) -> Color:
	match normalize_role(role):
		ROLE_AUTHOR:
			return UiKit.GOLD
		ROLE_TRANSLATOR:
			return UiKit.ACCENT_DARK
		_:
			return UiKit.MUTED


static func account_id_for_name(name: String) -> String:
	var clean := name.strip_edges()
	if KNOWN_IDS.has(clean):
		return str(KNOWN_IDS[clean])
	if clean.is_empty():
		return ""
	return "chat_%d" % absi(clean.hash())


static func display_name(user_id: String) -> String:
	var clean := user_id.strip_edges()
	if DISPLAY_NAMES.has(clean):
		return str(DISPLAY_NAMES[clean])
	if clean.is_empty():
		return "Bạn đọc"
	return "Bạn đọc"


static func display_name_for(user_id: String, fallback: String = "Bạn đọc") -> String:
	var clean := user_id.strip_edges()
	if DISPLAY_NAMES.has(clean):
		return str(DISPLAY_NAMES[clean])
	return fallback


static func pi_from_ink(ink: float) -> float:
	return maxf(0.0, ink) / INK_PER_PI


static func ink_from_pi(pi: float) -> float:
	return maxf(0.0, pi) * INK_PER_PI