class_name UiKit
extends RefCounted

const PAPER := Color("#f4eee3")
const PAPER_2 := Color("#ece3d4")
const SURFACE := Color("#fffdf9")
const INK := Color("#1a1613")
const INK_2 := Color("#453d35")
const MUTED := Color("#7b6f62")
const LINE := Color("#e2d7c7")
const LINE_STRONG := Color("#cdbfae")
const ACCENT := Color("#a6382a")
const ACCENT_DARK := Color("#82291d")
const ACCENT_SOFT := Color("#f6e5df")
const GOLD := Color("#a97c33")
const OK := Color("#2c6b4c")
const OK_SOFT := Color("#e4efe7")
const WARN_BG := Color("#fff6e2")
const WARN_LINE := Color("#ecd7ac")
const WARN_INK := Color("#6f5116")

static var _ui: SystemFont
static var _serif_base: Font
static var _serif_cache := {}

static func ui_font() -> Font:
	if _ui == null:
		_ui = SystemFont.new()
		_ui.font_names = PackedStringArray(["Segoe UI", "Arial", "Inter", "sans-serif"])
	return _ui

static func serif_font(weight: int = 0) -> Font:
	if _serif_base == null:
		if ResourceLoader.exists("res://fonts/Literata.ttf"):
			_serif_base = load("res://fonts/Literata.ttf")
		else:
			var fallback := SystemFont.new()
			fallback.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
			_serif_base = fallback
	if weight <= 0:
		return _serif_base
	if _serif_cache.has(weight):
		return _serif_cache[weight]
	var variation := FontVariation.new()
	variation.base_font = _serif_base
	variation.variation_opentype = {"wght": weight}
	_serif_cache[weight] = variation
	return variation

static func label(text: String, size: int = 15, color: Color = INK, is_serif: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if is_serif:
		l.add_theme_font_override("font", serif_font(600 if size >= 22 else 500))
	else:
		l.add_theme_font_override("font", ui_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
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
		sb.border_width_left = border_w
		sb.border_width_top = border_w
		sb.border_width_right = border_w
		sb.border_width_bottom = border_w
		sb.border_color = border
	return sb

static func button(text: String, primary: bool = false, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_constant_override("outline_size", 0)
	if primary:
		b.add_theme_stylebox_override("normal", box(ACCENT, 10, ACCENT, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("hover", box(ACCENT_DARK, 10, ACCENT_DARK, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("pressed", box(ACCENT_DARK, 10, ACCENT_DARK, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 10))
		b.add_theme_color_override("font_color", Color("#fff8f2"))
		b.add_theme_color_override("font_hover_color", Color("#fff8f2"))
		b.add_theme_color_override("font_pressed_color", Color("#fff8f2"))
	else:
		b.add_theme_stylebox_override("normal", box(SURFACE, 10, LINE_STRONG, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("hover", box(PAPER_2, 10, INK_2, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("pressed", box(PAPER_2, 10, INK_2, 1, Vector4(18, 10, 18, 10)))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 10))
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
	return b

static func ghost_button(text: String, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), 8))
	b.add_theme_stylebox_override("hover", box(Color(0, 0, 0, 0.06), 8))
	b.add_theme_stylebox_override("pressed", box(Color(0, 0, 0, 0.1), 8))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 8))
	b.add_theme_color_override("font_color", INK_2)
	b.add_theme_color_override("font_hover_color", ACCENT_DARK)
	b.add_theme_color_override("font_pressed_color", ACCENT_DARK)
	return b

static func panel(bg: Color = SURFACE, radius: int = 16, border: Color = LINE, border_w: int = 1, pad: Vector4 = Vector4(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(bg, radius, border, border_w, pad)
	p.add_theme_stylebox_override("panel", sb)
	return p

static func badge(text: String, fg: Color, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", box(bg, 6, Color(0, 0, 0, 0), 0, Vector4(8, 3, 8, 3)))
	var l := label(text, 11, fg)
	p.add_child(l)
	return p

static func spacer(min_width: float = 0, expand: bool = true) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(min_width, 0)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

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
		control.modulate = Color(0.95, 0.92, 0.88)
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
	return ("-" if neg else "") + out + "đ"
