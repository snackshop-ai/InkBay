class_name ReadStatsTypes
extends RefCounted

## Hằng số dùng chung cho thống kê tổng lượt đọc và bảng "Đọc nhiều nhất".
## Kinh tế khép kín: lượt đọc chỉ để xếp hạng, không phát sinh INK thưởng.

const CHANNEL_ORIGINAL := "ORIGINAL"
const CHANNEL_TRANSLATION := "TRANSLATION"

const ORIGINAL_CODE := "vi"
const DUPLICATE_WINDOW_SECONDS := 120
const RANK_LIMIT := 6
const INK_PER_PI := 100.0
const ECONOMY_NOTE := "Lượt đọc chỉ dùng để xếp hạng; không phát sinh INK thưởng (100 INK = 1 Pi)."

const LANGUAGE_LABELS := {
	"en": "English",
	"ja": "日本語",
	"ko": "한국어",
	"es": "Español",
	"fr": "Français",
	"zh": "中文",
	"th": "ไทย"
}


static func language_label(code: String) -> String:
	if code == ORIGINAL_CODE or code.is_empty():
		return "Tiếng Việt"
	return str(LANGUAGE_LABELS.get(code, code.to_upper()))


static func channel_of(edition_code: String) -> String:
	if edition_code == ORIGINAL_CODE or edition_code.is_empty():
		return CHANNEL_ORIGINAL
	return CHANNEL_TRANSLATION

