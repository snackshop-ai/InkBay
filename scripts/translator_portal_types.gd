class_name TranslatorPortalTypes
extends RefCounted

## Dinh nghia thuan cho man Trung tam Dich gia: 3 tab, bang mau ke thua dung
# token man Sang tac, dinh dang tien 100 INK = 1 Pi va nhan hop dong.
# Khong doc/ghi ban luu va khong bao gio phat sinh INK.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const UI = preload("res://scripts/ui_kit.gd")

const TAB_RECRUITMENT := "recruitment"
const TAB_MANAGED := "managed"
const TAB_STATS := "stats"
const TAB_REVIEW := "review"

const TABS := [
	{"key": TAB_RECRUITMENT, "vi": "Tuyển dụng", "en": "Recruitment"},
	{"key": TAB_MANAGED, "vi": "Phụ trách", "en": "Assigned"},
	{"key": TAB_STATS, "vi": "Thống kê", "en": "Statistics"}
]

const INK_PER_PI := 100.0
const DEFAULT_SHARE_PCT := 30.0
const UNSET_SHARE_PCT := -1.0
const HIRING_DEPOSIT_INK := 200.0
const WAITLIST_DAYS := 30
const FORMAT_NOVEL := "NOVEL"
const FORMAT_COMIC := "COMIC"

# Bang mau ke thua dung token man Sang tac: giay am, muc dam, vang anh kim
# cho tab/chi so/hanh dong chinh, the toi PINE giong the ky quy Sang tac.
const BG := UI.PAPER
const SURFACE := UI.SURFACE
const FIELD_BG := UI.PAPER_2
const LINE := UI.LINE
const TEXT := UI.INK
const MUTED := UI.MUTED
const MUTED_STRONG := UI.INK_2
const ACCENT := UI.ACCENT
const ACCENT_DARK := UI.ACCENT_DARK
const ACCENT_SOFT := UI.ACCENT_SOFT
const ON_ACCENT := UITokens.TEXT_ON_BRAND
const PAPER_DEEP := UI.PAPER_DEEP
const GOLD := UI.GOLD
const OK := UI.OK
const OK_SOFT := UI.OK_SOFT
const DANGER := UI.ACCENT
const DANGER_SOFT := UI.ACCENT_SOFT
const PINE := UI.PINE
const ON_DARK := UI.CREAM
const ON_DARK_MUTED := Color(0.96, 0.92, 0.85, 0.62)
const ON_DARK_SOFT := Color(0.97, 0.9, 0.78, 0.14)
const GOLD_ON_DARK := UI.GOLD_BRIGHT


## Ngon ngu giao dien hieu luc: appLanguage tai Ho so, mac dinh en.
static func ui_code(store: Variant) -> String:
	var stored := ""
	if store != null:
		stored = str(store.settings.get("app_language", ""))
	# Mọi mã ngôn ngữ giao diện đều được giữ để nhãn tab đi qua bộ dịch AI thay
	# vì bị hạ về tiếng Anh.
	return AppLanguage.normalize(stored)


static func tab_labels(code: String) -> Array:
	var out: Array = []
	for tab in TABS:
		out.append([str(tab.get("key", "")), AppLanguage.label(code, str(tab.get("vi", "")), str(tab.get("en", "")))])
	return out


static func tab_label(key: String, code: String) -> String:
	for tab in TABS:
		if str(tab.get("key", "")) == key:
			return AppLanguage.label(code, str(tab.get("vi", "")), str(tab.get("en", "")))
	return str(key)


## Chuan hoa section cu cua MTranslatorView sang 3 tab moi.
static func normalize_section(section: String) -> String:
	match str(section).strip_edges():
		"", "overview", "applications", TAB_RECRUITMENT:
			return TAB_RECRUITMENT
		"workspace", TAB_MANAGED:
			return TAB_MANAGED
		"earnings", TAB_STATS:
			return TAB_STATS
		TAB_REVIEW:
			return TAB_REVIEW
	return TAB_RECRUITMENT


static func group_int(value: int) -> String:
	var sign := "-" if value < 0 else ""
	var text := str(absi(value))
	var out := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		out = text[index] + out
		count += 1
		if count % 3 == 0 and index > 0:
			out = "." + out
	return sign + out


static func number_text(value: float, code: String = "en", decimals: int = 2) -> String:
	var sign := "-" if value < 0.0 else ""
	var scale := 1
	for _i in maxi(decimals, 0):
		scale *= 10
	var rounded := roundi(absf(value) * float(scale) + 0.0000001)
	var whole := rounded / scale
	var frac := rounded % scale
	var text := group_int(whole)
	if decimals <= 0:
		return sign + text
	if frac == 0:
		return sign + text
	var frac_text := str(frac).pad_zeros(decimals)
	return sign + text + ("." if code == "en" else ",") + frac_text


static func ink_text(ink: float, code: String = "en") -> String:
	return "%s INK" % number_text(ink, code, 2)


static func pi_text(ink: float, code: String = "en") -> String:
	return "%s Pi" % number_text(float(ink) / INK_PER_PI, code, 2)


static func ink_pi_text(ink: float, code: String = "en") -> String:
	return "%s · %s" % [ink_text(ink, code), pi_text(ink, code)]


static func share_text(percent: float, code: String = "en") -> String:
	if percent < 0.0:
		return "Chưa chốt"
	return "%s%%" % number_text(percent, code, 0)


static func format_of(story: Dictionary) -> String:
	if bool(story.get("is_comic", false)) or str(story.get("format", "")).to_upper() == FORMAT_COMIC:
		return FORMAT_COMIC
	return FORMAT_NOVEL


static func format_label(format: String) -> String:
	return "COMIC" if str(format).to_upper() == FORMAT_COMIC else "NOVEL"


static func format_name(format: String, code: String = "en") -> String:
	if str(format).to_upper() == FORMAT_COMIC:
		return AppLanguage.label(code, "Truyện tranh", "Comic")
	return AppLanguage.label(code, "Truyện chữ", "Novel")


static func original_language(story: Dictionary) -> String:
	var value := str(story.get("original_language", story.get("source_language", "vi"))).strip_edges().to_lower()
	return value if not value.is_empty() else "vi"


static func pair_text(source: String, target: String) -> String:
	return "%s → %s" % [str(source).to_upper(), str(target).to_upper()]


## Tỷ lệ chia INK của dịch giả: hợp đồng, hub dịch của tác giả, rồi tin tuyển.
# Không có tỷ lệ nào thì trả UNSET_SHARE_PCT: bản dịch chưa được mở khóa.
static func share_for(store: Variant, story_id: String, language: String, post: Dictionary = {}) -> float:
	if store != null and not story_id.is_empty() and not language.is_empty():
		for raw in store.translator.get("translator_contracts", []):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var contract: Dictionary = raw
			if str(contract.get("story_id", "")) != story_id:
				continue
			if str(contract.get("language", "")).to_lower() != language.to_lower():
				continue
			var split: Variant = contract.get("revenue_split", {})
			if typeof(split) == TYPE_DICTIONARY and (split as Dictionary).has("translator_pct"):
				return float((split as Dictionary).get("translator_pct", UNSET_SHARE_PCT))
		var hubs: Variant = store.translator.get("author_translation_hubs", {})
		if typeof(hubs) == TYPE_DICTIONARY:
			for hub_raw in (hubs as Dictionary).values():
				if typeof(hub_raw) != TYPE_DICTIONARY:
					continue
				for row_raw in (hub_raw as Dictionary).get("translations", []):
					if typeof(row_raw) != TYPE_DICTIONARY:
						continue
					var row: Dictionary = row_raw
					if str(row.get("story_id", "")) != story_id:
						continue
					if str(row.get("target_language", "")).to_lower() != language.to_lower():
						continue
					if row.has("translator_pct"):
						return float(row.get("translator_pct", UNSET_SHARE_PCT))
	if not post.is_empty() and post.has("translator_pct"):
		return float(post.get("translator_pct", UNSET_SHARE_PCT))
	if not post.is_empty() and post.has("share"):
		return float(post.get("share", UNSET_SHARE_PCT))
	return UNSET_SHARE_PCT


static func contract_label(status: String, code: String = "en") -> String:
	var key := str(status).to_upper()
	if key.begins_with("ACCEPTED") or key.begins_with("ACTIVE"):
		return AppLanguage.label(code, "Đang hiệu lực", "Active")
	if key.begins_with("ENDED_STORY_DELETED") or key == "DELETED":
		return AppLanguage.label(code, "Truyện đã bị xóa", "Story removed")
	if key.begins_with("ENDED") or key.begins_with("TERMINATED"):
		return AppLanguage.label(code, "Đã chấm dứt", "Ended")
	if key.begins_with("PENDING"):
		return AppLanguage.label(code, "Đang xử lý", "Pending")
	if key.begins_with("QUALITY_REVIEW_HOLD"):
		return AppLanguage.label(code, "Đang xem xét chất lượng", "Quality review")
	return AppLanguage.label(code, "Không có hợp đồng", "No contract")


static func contract_active(status: String) -> bool:
	var key := str(status).to_upper()
	return key.begins_with("ACCEPTED") or key.begins_with("ACTIVE")
