class_name SimDrawer
extends Control

## Một nút nổi nhỏ "Mô phỏng" + ngăn kéo chứa toàn bộ công cụ kiểm thử của màn hình hiện tại.
## Màn hình chỉ đăng ký danh sách hành động, không tự dựng bảng mô phỏng nữa.

const SCREEN_SIZE := Vector2(390.0, 844.0)
const NAV_TOP := 764.0

var app: Control
var fab: Button
var owner_node: Node
var groups: Array = []
var open_state := false
var _body: VBoxContainer
var _scroll: ScrollContainer


func build(p_app: Control) -> void:
	app = p_app
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fab = Button.new()
	fab.text = "◎ Mô phỏng"
	fab.focus_mode = Control.FOCUS_NONE
	fab.mouse_filter = Control.MOUSE_FILTER_STOP
	fab.tooltip_text = "Mở ngăn Mô phỏng & kiểm thử"
	fab.custom_minimum_size = Vector2(58, 26)
	fab.add_theme_font_override("font", UiKit.ui_font())
	fab.add_theme_font_size_override("font_size", 8)
	var normal := UiKit.box(UITokens.SURFACE_DARK, UITokens.R_PILL, UITokens.SURFACE_DARK_LINE, 1, Vector4(10, 5, 11, 5))
	normal.shadow_color = Color(0.07, 0.05, 0.03, 0.28)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 3)
	fab.add_theme_stylebox_override("normal", normal)
	fab.add_theme_stylebox_override("hover", UiKit.box(UITokens.SURFACE_DARK_2, UITokens.R_PILL, UITokens.GOLD, 1, Vector4(10, 5, 11, 5)))
	fab.add_theme_stylebox_override("pressed", UiKit.box(UITokens.SURFACE_DARK_2, UITokens.R_PILL, UITokens.GOLD, 1, Vector4(10, 5, 11, 5)))
	fab.add_theme_color_override("font_color", UITokens.GOLD_BRIGHT)
	fab.add_theme_color_override("font_hover_color", UITokens.GOLD_BRIGHT)
	fab.visible = false
	fab.pressed.connect(open)
	add_child(fab)
	place(false)


func place(detail: bool) -> void:
	if fab == null:
		return
	var bottom := SCREEN_SIZE.y - 34.0 if detail else NAV_TOP - 44.0
	fab.position = Vector2(SCREEN_SIZE.x - 12.0 - 58.0, bottom + 4.0)


func sync(p_owner: Node, p_groups: Array) -> void:
	owner_node = p_owner
	groups = p_groups
	var total := count_items()
	fab.text = "◎ %d" % total
	fab.visible = total > 0
	if open_state:
		refresh.call_deferred()


func count_items() -> int:
	var total := 0
	for group in groups:
		var item: Dictionary = group
		total += (item.get("items", []) as Array).size()
	return total


func notify_closed() -> void:
	open_state = false
	_body = null
	_scroll = null


func open() -> void:
	if count_items() == 0:
		return
	var sheet: Dictionary = app.open_sheet("Mô phỏng & kiểm thử", 640.0)
	open_state = true
	_body = sheet["box"]
	_scroll = sheet["box"].get_parent() as ScrollContainer
	_render()


func refresh() -> void:
	if not open_state or not is_instance_valid(_body) or not _body.is_inside_tree():
		open_state = false
		return
	var keep := 0
	if is_instance_valid(_scroll):
		keep = int(_scroll.scroll_vertical)
	for child in _body.get_children():
		child.queue_free()
	_render()
	if keep > 0 and is_instance_valid(_scroll):
		_scroll.scroll_vertical = keep


func _render() -> void:
	if not is_instance_valid(_body):
		return
	_body.add_child(UI.rule_note("Mỗi nút chạy đúng engine thật trên hồ sơ mẫu của màn hình này. Không có INK thưởng ảo: 100 INK = 1 Pi.", "info"))
	for group in groups:
		_body.add_child(_group_card(group))


func _group_card(group: Dictionary) -> Control:
	var items: Array = group.get("items", [])
	var card := UI.card(Vector4(12, 10, 12, 10), UITokens.SURFACE_ALT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UITokens.S_SM)
	card.add_child(col)
	col.add_child(UI.card_title(str(group.get("title", "Mô phỏng")), str(group.get("tag", "")), UITokens.BRAND))
	var note := str(group.get("note", ""))
	if not note.is_empty():
		col.add_child(UI.rule_note(note))
	var widest := 0
	for entry in items:
		var item: Dictionary = entry
		widest = maxi(widest, str(item.get("label", "")).length())
	var grid := GridContainer.new()
	grid.columns = 2 if widest <= 22 else 1
	grid.add_theme_constant_override("h_separation", UITokens.S_SM)
	grid.add_theme_constant_override("v_separation", UITokens.S_SM)
	for entry in items:
		var item: Dictionary = entry
		var run: Callable = item.get("run", Callable())
		var active := bool(item.get("active", false))
		var tone := "gold" if active else str(item.get("tone", ""))
		var button: Button = UI.sim_button(str(item.get("label", "")), func() -> void: _run(run))
		if active or tone == "gold":
			button = UI.tone_button(str(item.get("label", "")), "gold", func() -> void: _run(run))
		if str(item.get("tone", "")) == "danger":
			button.add_theme_color_override("font_color", UITokens.DANGER)
		button.disabled = bool(item.get("disabled", false))
		grid.add_child(button)
	col.add_child(grid)
	var footer: Dictionary = group.get("footer", {})
	if not footer.is_empty():
		col.add_child(UiKit.vline(1, UITokens.LINE))
		var run_footer: Callable = footer.get("run", Callable())
		var reset := UI.tone_button(str(footer.get("label", "Đặt lại")), str(footer.get("tone", "brand")), func() -> void: _run(run_footer))
		reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(reset)
	return card


func _run(callback: Callable) -> void:
	if callback.is_valid():
		callback.call()
	refresh.call_deferred()
