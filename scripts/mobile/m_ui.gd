class_name MobileUi
extends RefCounted

## Chế độ rộng: máy tính để bàn dựng full-width với lưới card nhiều cột;
## khung điện thoại (Pi Sandbox) giữ cột logic 390 như cũ.
static var wide_mode := false

const DESKTOP_CONTENT_MAX_WIDTH := 1440.0
const DESKTOP_CONTENT_WIDTH := 1240.0


static func set_wide_mode(value: bool) -> void:
	wide_mode = value


static func is_wide_mode() -> bool:
	return wide_mode


static func grid(cell_w: float = 300.0, sep: int = 12) -> GridFlowContainer:
	var g := GridFlowContainer.new()
	g.cell_min_width = cell_w
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


## Bọc card vào ô lưới: PanelContainer lấy chiều cao tối thiểu từ card bên
## trong, custom_minimum_size.x đặt chiều rộng tối thiểu của ô.
static func grid_cell(inner: Control, cell_w: float = 320.0) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(cell_w, 0)
	cell.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	cell.add_child(inner)
	return cell


static func page(margin_left: float = 20.0, margin_top: float = 6.0, margin_bottom: float = 26.0, readable: bool = false) -> Dictionary:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Trang dọc: tắt cuộn ngang để nội dung không kéo lệch sang bên và mọi
	# phần tử quá rộng lộ ra ngay thay vì bị đẩy khỏi màn hình.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	var outer := MarginContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("margin_left", int(margin_left))
	outer.add_theme_constant_override("margin_right", int(margin_left))
	outer.add_theme_constant_override("margin_top", int(margin_top))
	outer.add_theme_constant_override("margin_bottom", int(margin_bottom))
	scroll.add_child(outer)
	var host: Control = outer
	var wide_center: CenterContainer
	if wide_mode:
		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(center)
		host = center
		wide_center = center
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wide_mode:
		if readable:
			# Màn đọc và chi tiết giữ cột chữ hẹp, dễ đọc trên desktop.
			col.custom_minimum_size = Vector2(420, 0)
		else:
			col.custom_minimum_size = Vector2(DESKTOP_CONTENT_WIDTH, 0)
		col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.add_child(col)
	if wide_center != null:
		wide_center.resized.connect(func() -> void:
			if not is_instance_valid(col) or wide_center.size.x <= 0.0:
				return
			var content_width := 420.0 if readable else minf(maxf(wide_center.size.x - 4.0, 0.0), DESKTOP_CONTENT_MAX_WIDTH)
			if not is_equal_approx(col.custom_minimum_size.x, content_width):
				col.custom_minimum_size.x = content_width
		)
	col.add_theme_constant_override("separation", 18)
	return {"scroll": scroll, "col": col}


static func section(title: String, action: String = "", callback: Callable = Callable(), size: int = 19) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	# Tiêu đề mục nhận phần rộng còn lại và tự xuống dòng: nhãn dài ở tiếng
	# Indonesia/Đức/Nga không còn đẩy cả trang rộng hơn màn hình.
	var title_label := UiKit.label(title, size, UiKit.INK, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	if not action.is_empty() and callback.is_valid():
		var more := UiKit.ghost_button(action, 10)
		more.add_theme_color_override("font_color", UiKit.MUTED)
		more.add_theme_color_override("font_hover_color", UiKit.ACCENT)
		more.pressed.connect(callback)
		head.add_child(more)
	return head


static func strip(height: float, separation: int = 12) -> Dictionary:
	var scroll := UiKit.hscroll(height)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	scroll.add_child(box)
	return {"scroll": scroll, "box": box}


## Dải ngang cho bảng xếp hạng ở bản desktop: các ô poster cao đều nhau, cuộn
# ngang hết chiều rộng cửa sổ. Điện thoại vẫn dùng lưới một cột.
static func rail(height: float, separation: int = 14) -> Dictionary:
	var scroll := UiKit.hscroll(height)
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.custom_minimum_size = Vector2(0, height)
	scroll.add_child(box)
	return {"scroll": scroll, "box": box}


static func avatar(name: String, color: Color, diameter: int = 38, font_size: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(diameter, diameter)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UiKit.box(color, int(diameter / 2.0), Color(1, 1, 1, 0.12), 1, Vector4(0, 0, 0, 0)))
	var initial := UiKit.label(name.substr(0, 1).to_upper(), font_size, UiKit.CREAM, true)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(initial)
	return p


static func verified_badge(text: String = "TÁC GIẢ XÁC THỰC", size: int = 7, fg: Color = UiKit.GOLD_BRIGHT, bg: Color = UiKit.PINE) -> Control:
	var badge := UiKit.panel(bg, 999, Color(fg.r, fg.g, fg.b, 0.55), 1, Vector4(7, 3, 8, 3))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := UiKit.label("✓", size + 1, fg, true)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var label := UiKit.tracked(text, size, fg, 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	badge.add_child(row)
	return badge


static func role_badge(role: String, size: int = 7) -> Control:
	match role:
		"author":
			return verified_badge("TÁC GIẢ", size, UiKit.GOLD_BRIGHT, UiKit.PINE)
		"translator":
			return verified_badge("DỊCH GIẢ", size, UiKit.CREAM, UiKit.ACCENT_DARK)
		_:
			return UiKit.badge("NGƯỜI ĐỌC", UiKit.MUTED, UiKit.PAPER_DEEP)


static func pi_text(value: float) -> String:
	if absf(value - roundf(value)) < 0.001:
		return str(int(roundf(value)))
	return ("%.2f" % value).replace(".", ",")


static func circle_button(glyph: String, callback: Callable, diameter: int = 34, fg: Color = UiKit.CREAM, bg: Color = UiKit.ACCENT) -> Button:
	var b := UiKit.button(glyph, false, 16)
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", UiKit.box(bg, int(diameter / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", UiKit.box(bg.lightened(0.08), int(diameter / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	b.add_theme_stylebox_override("pressed", UiKit.box(bg.darkened(0.1), int(diameter / 2.0), Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.pressed.connect(callback)
	return b


static func icon_button(kind: String, callback: Callable, diameter: int = 36, fg: Color = UiKit.INK, bg: Color = UiKit.SURFACE) -> PanelContainer:
	var p := UiKit.panel(bg, int(diameter / 2.0), UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	p.custom_minimum_size = Vector2(diameter, diameter)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var icon := NavIcon.new().setup(kind, fg)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(icon)
	p.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)
	return p


static func cover(story: Dictionary, width: float, height: float, glyph: int = 30, title_size: int = 12, show_author: bool = false) -> Cover:
	var c := Cover.new()
	c.custom_minimum_size = Vector2(width, height)
	c.setup(story, glyph, title_size, show_author)
	return c


static func press(node: Control, callback: Callable) -> Control:
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			callback.call()
	)
	return node


static func ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ignore_mouse(child)


static func divider(color: Color = UiKit.LINE) -> ColorRect:
	return UiKit.vline(1, color)


static func compact(n: int) -> String:
	if n >= 1000000:
		return "%.1ftr" % (float(n) / 1000000.0)
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)


static func followers(n: int) -> String:
	if n >= 1000:
		return ("%.1fk" % (float(n) / 1000.0)).replace(".", ",")
	return str(n)


static func short_money(n: int) -> String:
	if n >= 1000000:
		return ("%.2ftr" % (float(n) / 1000000.0)).replace(".", ",")
	if n >= 1000:
		return "%dk" % int(float(n) / 1000.0)
	return str(n)


static func usdc(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


static func gradient(c1: Color, c2: Color, horizontal: bool = false) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([c1, c2])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill_from = Vector2.ZERO if horizontal else Vector2(0.0, 0.0)
	t.fill_to = Vector2(1.0, 0.0) if horizontal else Vector2(0.6, 1.0)
	return t


static func empty_card(title: String, body: String, action: String, callback: Callable) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(18, 20, 18, 20))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var title_label := UiKit.label(title, 15, UiKit.INK, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	box.add_child(UiKit.wrap(body, 11, UiKit.MUTED))
	var b := UiKit.button(action, true, 11)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(callback)
	box.add_child(b)
	return card


static func stat(value: String, label_text: String, color: Color = UiKit.INK) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var v := UiKit.label(value, 18, color, true)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	var l := UiKit.label(label_text, 9, UiKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


static func stake_ink(app: Control, story_id: String) -> float:
	if app == null or story_id.is_empty():
		return 0.0
	return float(app.story_staking.ranking_for(story_id).get("total_staked_leaf", 0.0))


static func stake_short(app: Control, story_id: String) -> String:
	return "%s INK đã stake" % UiKit.token(stake_ink(app, story_id))


static func stake_text(app: Control, story_id: String) -> String:
	return "◈ " + stake_short(app, story_id)


static func stake_line(app: Control, story_id: String, size: int = 7, tone: Color = Color(0, 0, 0, 0)) -> Label:
	var color := UiKit.GOLD if tone.a <= 0.0 else tone
	return UiKit.label(stake_text(app, story_id), size, color)
