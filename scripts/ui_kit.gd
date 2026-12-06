class_name UiKit
extends RefCounted

const PAPER := UITokens.CANVAS
const PAPER_2 := UITokens.SURFACE_ALT
const PAPER_DEEP := UITokens.SURFACE_SUNK
const SURFACE := UITokens.SURFACE
const INK := UITokens.TEXT
const INK_2 := UITokens.TEXT_2
const MUTED := UITokens.TEXT_MUTED
const LINE := UITokens.LINE
const LINE_STRONG := UITokens.LINE_STRONG
const ACCENT := UITokens.BRAND
const ACCENT_DARK := UITokens.BRAND_DARK
const ACCENT_SOFT := UITokens.BRAND_SOFT
const ACCENT_LIGHT := UITokens.BRAND_LIGHT
const GOLD := UITokens.GOLD
const GOLD_BRIGHT := UITokens.GOLD_BRIGHT
const OK := UITokens.POSITIVE
const OK_SOFT := UITokens.POSITIVE_SOFT
const WARN_BG := UITokens.WARNING_SOFT
const WARN_LINE := UITokens.WARNING_LINE
const WARN_INK := UITokens.WARNING
const PINE := UITokens.SURFACE_DARK
const PINE_2 := UITokens.SURFACE_DARK_2
const PINE_LINE := UITokens.SURFACE_DARK_LINE
const CREAM := UITokens.TEXT_ON_DARK

static var _ui: SystemFont
static var _serif_base: Font
static var _serif_cache := {}
static var _script_fallback: SystemFont
static var _fallbacks: Array[Font] = []


## Literata chỉ có chữ Latin: tiêu đề tiếng Trung/Nhật/Hàn/Arabic/Hindi sẽ hiện
## ô vuông nếu không khai báo font dự phòng cho từng hệ chữ.
static func script_fallback() -> SystemFont:
	if _script_fallback == null:
		_script_fallback = SystemFont.new()
		_script_fallback.font_names = PackedStringArray([
			"Segoe UI", "Nirmala UI", "Microsoft YaHei UI", "Microsoft YaHei",
			"Malgun Gothic", "Yu Gothic UI", "Noto Sans", "Noto Sans CJK SC",
			"Noto Sans Arabic", "Noto Sans Devanagari", "Leelawadee UI", "Tahoma",
			"Noto Sans Thai", "Arial Unicode MS", "sans-serif"
		])
	return _script_fallback


## Font hệ thống theo tên không phủ hết chữ Hán/Hangul/Devanagari khi vẽ, nên nạp
## thẳng tệp font của Windows (có thì dùng, thiếu thì bỏ qua) rồi mới tới
## SystemFont. Nhờ vậy tiếng Trung/Nhật/Hàn/Hindi không thành ô vuông.
static func script_fallbacks() -> Array[Font]:
	if _fallbacks.is_empty():
		for path in [
			"C:/Windows/Fonts/msyh.ttc", "C:/Windows/Fonts/malgun.ttf",
			"C:/Windows/Fonts/Nirmala.ttc", "C:/Windows/Fonts/YuGothR.ttc",
			"C:/Windows/Fonts/leelawui.ttf", "C:/Windows/Fonts/tahoma.ttf"
		]:
			if not FileAccess.file_exists(str(path)):
				continue
			var file := FontFile.new()
			# UiKit.OK là màu trạng thái, nên so với 0 (ERR_OK) thay vì hằng OK.
			if int(file.load_dynamic_font(str(path))) == 0:
				_fallbacks.append(file)
		_fallbacks.append(script_fallback())
	return _fallbacks

static func ui_font() -> Font:
	if _ui == null:
		_ui = SystemFont.new()
		_ui.font_names = PackedStringArray(["Segoe UI", "Arial", "Inter", "sans-serif"])
		_ui.fallbacks = script_fallbacks()
	return _ui

static func serif_font(weight: int = 0) -> Font:
	if _serif_base == null:
		if ResourceLoader.exists("res://fonts/Literata.ttf"):
			_serif_base = load("res://fonts/Literata.ttf")
		else:
			_serif_base = script_fallback()
		_serif_base.fallbacks = script_fallbacks()
	if weight <= 0:
		return _serif_base
	if _serif_cache.has(weight):
		return _serif_cache[weight]
	var variation := FontVariation.new()
	variation.base_font = _serif_base
	variation.variation_opentype = {"wght": weight}
	variation.fallbacks = script_fallbacks()
	_serif_cache[weight] = variation
	return variation

static func readable_font_size(size: int, minimum: int = 14) -> int:
	return maxi(ceili(float(size) * 1.2), minimum)

static func label(text: String, size: int = 15, color: Color = INK, is_serif: bool = false) -> Label:
	var l := Label.new()
	l.text = AppLanguage.t(text)
	if is_serif:
		l.add_theme_font_override("font", serif_font(600 if size >= 22 else 500))
	else:
		l.add_theme_font_override("font", ui_font())
	l.add_theme_font_size_override("font_size", readable_font_size(size))
	l.add_theme_color_override("font_color", color)
	return l


static func tracked(text: String, size: int = 9, color: Color = MUTED, tracking: int = 2) -> Label:
	var l := label(text, size, color)
	var variation := FontVariation.new()
	variation.base_font = ui_font()
	variation.spacing_glyph = tracking
	l.add_theme_font_override("font", variation)
	return l

static func wrap(text: String, size: int = 15, color: Color = INK_2, is_serif: bool = false) -> Label:
	var l := label(text, size, color, is_serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", 4)
	return l

static func box(bg: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad: Vector4 = Vector4(16, 10, 16, 10)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	if border_w > 0:
		var visible_border_w := maxi(border_w, 1)
		sb.border_width_left = visible_border_w
		sb.border_width_top = visible_border_w
		sb.border_width_right = visible_border_w
		sb.border_width_bottom = visible_border_w
		sb.border_color = border
	return sb

static func button(text: String, primary: bool = false, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 16))
	b.add_theme_constant_override("outline_size", 0)
	if primary:
		b.add_theme_stylebox_override("normal", box(ACCENT, UITokens.R_SM, ACCENT, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("hover", box(ACCENT_DARK, UITokens.R_SM, ACCENT_DARK, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("pressed", box(ACCENT_DARK, UITokens.R_SM, ACCENT_DARK, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
		b.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND)
		b.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND)
		b.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)
	else:
		b.add_theme_stylebox_override("normal", box(SURFACE, UITokens.R_SM, LINE_STRONG, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("hover", box(PAPER_2, UITokens.R_SM, INK_2, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("pressed", box(PAPER_DEEP, UITokens.R_SM, INK_2, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_stylebox_override("disabled", box(Color(1, 1, 1, 0.05), UITokens.R_SM, LINE, 1, Vector4(18, 10, 18, 10)))
	b.add_theme_color_override("font_disabled_color", MUTED)
	return b

static func ghost_button(text: String, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 16))
	b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.07), UITokens.R_SM))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.12), UITokens.R_SM))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_color_override("font_color", INK_2)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_stylebox_override("disabled", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_color_override("font_disabled_color", MUTED)
	return b


## Nút có chữ tự xuống dòng mà không bị phình chiều cao.
## Godot tính minimum size của Button autowrap theo bề ngang hiện tại, nên nếu
## custom_minimum_size.x = 0 và nút nằm trong HBox (bị ép còn vài pixel), nút sẽ
## cao hàng trăm pixel. Luôn đặt bề ngang tối thiểu thật khi bật autowrap.
static func wrap_button(text: String, primary: bool = false, font_size: int = 12, min_width: float = 140.0) -> Button:
	var b := button(text, primary, font_size)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(min_width, 42)
	return b


static func cream_button(text: String, font_size: int = 13) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 16))
	b.add_theme_stylebox_override("normal", box(CREAM, UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("hover", box(SURFACE, UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("pressed", box(PAPER_DEEP, UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_color_override("font_color", PINE)
	b.add_theme_color_override("font_hover_color", PINE)
	b.add_theme_color_override("font_pressed_color", PINE)
	return b


static func white_button(text: String, font_size: int = 13) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 16))
	b.add_theme_stylebox_override("normal", box(SURFACE, UITokens.R_SM, LINE_STRONG, 1, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("hover", box(PAPER_2, UITokens.R_SM, LINE_STRONG, 1, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("pressed", box(PAPER_DEEP, UITokens.R_SM, LINE_STRONG, 1, Vector4(16, 9, 16, 9)))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_color_override("font_color", PINE)
	b.add_theme_color_override("font_hover_color", PINE)
	b.add_theme_color_override("font_pressed_color", PINE)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.add_theme_stylebox_override("disabled", box(Color(1, 1, 1, 0.35), UITokens.R_SM, LINE, 1, Vector4(16, 9, 16, 9)))
	return b


static func ghost_light(text: String, font_size: int = 12) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 16))
	b.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.04), UITokens.R_SM, Color(1, 1, 1, 0.22), 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.1), UITokens.R_SM, Color(1, 1, 1, 0.35), 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.16), UITokens.R_SM, Color(1, 1, 1, 0.35), 1, Vector4(14, 8, 14, 8)))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), UITokens.R_SM))
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b

static func panel(bg: Color = SURFACE, radius: int = UITokens.R_LG, border: Color = LINE, border_w: int = 1, pad: Vector4 = Vector4(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(bg, radius, border, border_w, pad)
	p.add_theme_stylebox_override("panel", sb)
	return p

static func badge(text: String, fg: Color, bg: Color, wrap: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wrap else Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", box(bg, UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(8, 3, 8, 3)))
	var l := label(text, 11, fg)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(0, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(l)
	return p

static func spacer(min_width: float = 0, expand: bool = true) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(min_width, 0)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

## Flow row that wraps instead of clipping: tags, status badges and
## title + badge pairs stay fully readable in every language.
static func flow(separation: int = 6) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", separation)
	row.add_theme_constant_override("v_separation", 4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row

## Label that may wrap for long text (titles, amounts, instructions).
static func fit_label(text: String, size: int = 15, color: Color = INK, is_serif: bool = false) -> Label:
	var l := label(text, size, color, is_serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func vline(h: float = 1, color: Color = LINE) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, h)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r

static func clickable(control: Control, callback: Callable) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)
	control.mouse_entered.connect(func() -> void:
		control.modulate = Color(1.07, 1.05, 1.1)
	)
	control.mouse_exited.connect(func() -> void:
		control.modulate = Color.WHITE
	)
	return control

static func money(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if neg else "") + out + " INK"


static func group_int(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if neg else "") + out


static func token(v: float) -> String:
	var rounded := snappedf(v, 0.01)
	var whole := int(floor(absf(rounded)))
	var cents := int(round((absf(rounded) - float(whole)) * 100.0))
	if cents >= 100:
		whole += 1
		cents = 0
	var text := group_int(whole)
	if cents > 0:
		var dec := "%02d" % cents
		while dec.ends_with("0"):
			dec = dec.substr(0, dec.length() - 1)
		text += "," + dec
	return ("-" if rounded < 0.0 else "") + text


static func chip(text: String, active: bool = false, font_size: int = 12) -> Button:
	var b := Button.new()
	b.text = AppLanguage.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", readable_font_size(font_size, 15))
	set_chip_state(b, active)
	return b


static func set_chip_state(b: Button, active: bool) -> void:
	b.add_theme_stylebox_override("normal", box(ACCENT if active else SURFACE, 999, ACCENT if active else LINE_STRONG, 1, Vector4(14, 6, 14, 6)))
	b.add_theme_stylebox_override("hover", box(ACCENT_DARK if active else PAPER_2, 999, ACCENT_DARK if active else INK_2, 1, Vector4(14, 6, 14, 6)))
	b.add_theme_stylebox_override("pressed", box(ACCENT_DARK, 999, ACCENT_DARK, 1, Vector4(14, 6, 14, 6)))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 999))
	b.add_theme_color_override("font_color", UITokens.TEXT_ON_BRAND if active else INK_2)
	b.add_theme_color_override("font_hover_color", UITokens.TEXT_ON_BRAND if active else INK)
	b.add_theme_color_override("font_pressed_color", UITokens.TEXT_ON_BRAND)


static func hscroll(height: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.custom_minimum_size = Vector2(0, height)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := s.get_h_scroll_bar()
	bar.modulate = Color(1, 1, 1, 0)
	bar.custom_minimum_size = Vector2(0, 4)
	return s


static func progress(value: float, max_value: float, color: Color = ACCENT, height: int = 5) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.max_value = maxf(1.0, max_value)
	bar.value = clampf(value, 0.0, max_value)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.07), int(height / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	bar.add_theme_stylebox_override("fill", box(color, int(height / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	return bar


static func dot(color: Color, diameter: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(diameter, diameter)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", box(color, int(diameter / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	return p


static func radial_glow(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([color, Color(color.r, color.g, color.b, color.a * 0.32), Color(color.r, color.g, color.b, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 1.0)
	return t
