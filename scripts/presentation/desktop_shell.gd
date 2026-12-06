extends RefCounted

const HEIGHT := 72.0
const BOTTOM := 18.0
const SIDE := 14.0
const CONTENT_MAX_WIDTH := 760.0
const MAX_WIDTH := CONTENT_MAX_WIDTH


static func build_nav(tab_item_factory: Callable, tabs: Array) -> Panel:
	var nav := Panel.new()
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 0)
	for value in tabs:
		var tab: Dictionary = value
		row.add_child(tab_item_factory.call(str(tab["key"]), str(tab["label"]), str(tab["icon"])) as Control)
	nav.add_child(row)
	return nav


static func layout_nav(nav: Control, shell_width: float, shell_height: float) -> void:
	var width := minf(shell_width - SIDE * 2.0, MAX_WIDTH)
	nav.position = Vector2((shell_width - width) * 0.5, shell_height - BOTTOM - HEIGHT)
	nav.size = Vector2(width, HEIGHT)
	var style := UiKit.box(UiKit.SURFACE, UITokens.R_LG, UiKit.LINE_STRONG, 1, Vector4(0, 0, 0, 0))
	style.shadow_color = Color(0.15, 0.1, 0.06, 0.1)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	nav.add_theme_stylebox_override("panel", style)
