class_name UITokens
extends RefCounted

## Design tokens dùng chung cho toàn bộ Inkwell.
## Mọi màn hình đọc màu/khoảng cách/kiểu chữ từ đây thay vì tự khai báo.

# --- Bề mặt (surface)
const CANVAS := Color("#f5efe3")
const SURFACE := Color("#fffcf5")
const SURFACE_ALT := Color("#fbf7ee")
const SURFACE_SUNK := Color("#ece2d1")
const SURFACE_DARK := Color("#1d2a24")
const SURFACE_DARK_2 := Color("#263830")
const SURFACE_DARK_LINE := Color("#3b4c43")

# --- Đường viền & chữ
const LINE := Color("#e7ddcb")
const LINE_STRONG := Color("#d6c8b2")
const TEXT := Color("#1d1915")
const TEXT_2 := Color("#4d453c")
const TEXT_MUTED := Color("#8a7f71")
const TEXT_ON_DARK := Color("#f8f1e4")
const TEXT_ON_DARK_2 := Color("#d9d0c1")

# --- Thương hiệu
const BRAND := Color("#a6382a")
const BRAND_DARK := Color("#86291e")
const BRAND_SOFT := Color("#f3e0d9")
const GOLD := Color("#9a6c24")
const GOLD_BRIGHT := Color("#e7c184")
const GOLD_SOFT := Color("#f6ecd5")

# --- Trạng thái ngữ nghĩa
const POSITIVE := Color("#2c6a52")
const POSITIVE_SOFT := Color("#e2efe7")
const POSITIVE_LINE := Color("#c8dfd2")
const WARNING := Color("#8a5a15")
const WARNING_SOFT := Color("#f7ecd8")
const WARNING_LINE := Color("#ead6b0")
const DANGER := Color("#9c2f22")
const DANGER_SOFT := Color("#f9e3dd")
const DANGER_LINE := Color("#ecc4b8")
const LOCKED := Color("#6b5a3f")
const LOCKED_SOFT := Color("#efe7d7")
const LOCKED_LINE := Color("#ded0b8")
const INFO := Color("#2f5d73")
const INFO_SOFT := Color("#e4eef2")
const INFO_LINE := Color("#c9dee6")

# --- Khoảng cách (4pt grid)
const S_XS := 4
const S_SM := 6
const S_MD := 10
const S_LG := 14
const S_XL := 20
const S_XXL := 26

# --- Bán kính
const R_SM := 10
const R_MD := 14
const R_LG := 18
const R_XL := 22
const R_PILL := 999

# --- Cỡ chữ
const T_DISPLAY := 30
const T_TITLE := 22
const T_SECTION := 15
const T_BODY := 12
const T_META := 9
const T_MICRO := 7


static func tone(name: String) -> Dictionary:
	match name:
		"ok", "positive":
			return {"fg": POSITIVE, "bg": POSITIVE_SOFT, "line": POSITIVE_LINE}
		"warn", "warning":
			return {"fg": WARNING, "bg": WARNING_SOFT, "line": WARNING_LINE}
		"danger", "violation":
			return {"fg": DANGER, "bg": DANGER_SOFT, "line": DANGER_LINE}
		"locked", "pending":
			return {"fg": LOCKED, "bg": LOCKED_SOFT, "line": LOCKED_LINE}
		"info":
			return {"fg": INFO, "bg": INFO_SOFT, "line": INFO_LINE}
		"brand":
			return {"fg": BRAND, "bg": BRAND_SOFT, "line": Color("#e6c4b9")}
		"gold":
			return {"fg": GOLD, "bg": GOLD_SOFT, "line": Color("#e9d9b6")}
		_:
			return {"fg": TEXT_2, "bg": SURFACE_ALT, "line": LINE}


static func tone_fg(name: String) -> Color:
	return Color(tone(name).get("fg", TEXT_2))
