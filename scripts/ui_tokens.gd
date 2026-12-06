class_name UITokens
extends RefCounted

## Design tokens dùng chung cho toàn bộ InkBay.
## Mọi màn hình đọc màu/khoảng cách/kiểu chữ từ đây thay vì tự khai báo.

# --- Bề mặt (surface)
const CANVAS := Color("#f5efe3")
const SURFACE := Color("#fffcf5")
const SURFACE_ALT := Color("#fbf7ee")
const SURFACE_SUNK := Color("#ece2d1")
const SURFACE_DARK := Color("#241f1a")
const SURFACE_DARK_2 := Color("#352e27")
const SURFACE_DARK_LINE := Color("#5c5144")

# --- Đường viền & chữ
const LINE := Color("#cdbfa8")
const LINE_STRONG := Color("#75614a")
const TEXT := Color("#1d1915")
const TEXT_2 := Color("#4d453c")
const TEXT_MUTED := Color("#756a5b")
const TEXT_ON_DARK := Color("#f8f1e4")
const TEXT_ON_DARK_2 := Color("#d9d0c1")
const TEXT_ON_BRAND := Color("#fff8f2")

# --- Thương hiệu
const BRAND := Color("#a6382a")
const BRAND_DARK := Color("#86291e")
const BRAND_SOFT := Color("#f3e0d9")
const BRAND_LIGHT := Color("#9e3527")
const BRAND_LINE := Color("#e6c4b9")
const GOLD := Color("#9a6c24")
const GOLD_BRIGHT := Color("#e7c184")
const GOLD_SOFT := Color("#f6ecd5")
const GOLD_LINE := Color("#e9d9b6")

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
const R_SM := 4
const R_MD := 6
const R_LG := 8
const R_XL := 10
const R_PILL := 999

# --- Cỡ chữ
const T_DISPLAY := 34
const T_TITLE := 26
const T_SECTION := 18
const T_BODY := 15
const T_META := 11
const T_MICRO := 9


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
			return {"fg": BRAND, "bg": BRAND_SOFT, "line": BRAND_LINE}
		"gold":
			return {"fg": GOLD, "bg": GOLD_SOFT, "line": GOLD_LINE}
		_:
			return {"fg": TEXT_2, "bg": SURFACE_ALT, "line": LINE}


static func tone_fg(name: String) -> Color:
	return Color(tone(name).get("fg", TEXT_2))
