class_name TranslatorStatsTab
extends RefCounted

## Tab Thống kê của Trung tâm Dịch giả: tổng INK thực nhận (kèm quy đổi Pi),
## lượt mở khóa chương và chi tiết từng bộ truyện. Chỉ đọc dữ liệu ví thật.

const TYPES = preload("res://scripts/translator_portal_types.gd")
const STRINGS = preload("res://scripts/translator_portal_strings.gd")
const STATS = preload("res://scripts/translator_stats_engine.gd")


func build(app: Control, host: Control) -> void:
	var col := host as VBoxContainer
	if col == null or app == null:
		return
	var code := TYPES.ui_code(app.store)
	var data: Dictionary = STATS.build(app, app.store)
	col.add_child(_section_head(code))
	col.add_child(_hero(code, data))
	col.add_child(_metrics(code, data))
	col.add_child(UiKit.tracked(_t(code, "Theo từng bộ truyện").to_upper(), 7, TYPES.ACCENT, 1))
	var rows: Array = data.get("rows", [])
	if rows.is_empty():
		col.add_child(_note(_t(code, "Chưa có thu nhập từ bản dịch.")))
	for row in rows:
		col.add_child(_row_card(code, row))
	col.add_child(UiKit.wrap(_t(code, "INK ghi nhận từ giao dịch thật của độc giả, chia theo tỷ lệ hợp đồng; không in thêm INK."), 8, TYPES.MUTED))


func _section_head(code: String) -> Control:
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.label(_t(code, "Thống kê thu nhập"), 21, TYPES.TEXT, true))
	var meta := UiKit.label(_t(code, "INK thực nhận từ chương bản dịch độc giả đã mở khóa; quy đổi 100 INK = 1 Pi."), 9, TYPES.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(meta)
	return text


func _hero(code: String, data: Dictionary) -> Control:
	var card := UiKit.panel(TYPES.PINE, 20, Color(TYPES.GOLD_ON_DARK.r, TYPES.GOLD_ON_DARK.g, TYPES.GOLD_ON_DARK.b, 0.24), 1, Vector4(16, 14, 16, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.tracked(_t(code, "Tổng INK thực nhận").to_upper(), 7, TYPES.GOLD_ON_DARK, 2))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("100 INK = 1 Pi", TYPES.GOLD_ON_DARK, TYPES.ON_DARK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.label(TYPES.ink_text(float(data.get("total_ink", 0.0)), code), 30, TYPES.ON_DARK, true))
	var pi_row := HBoxContainer.new()
	pi_row.add_theme_constant_override("separation", 8)
	pi_row.add_child(UiKit.label(TYPES.pi_text(float(data.get("total_ink", 0.0)), code), 13, TYPES.GOLD_ON_DARK, true))
	pi_row.add_child(UiKit.label("·", 11, TYPES.ON_DARK_MUTED))
	pi_row.add_child(UiKit.label("%s %s" % [TYPES.group_int(int(data.get("total_unlocks", 0))), _t(code, "Lượt mở khóa chương").to_lower()], 10, TYPES.ON_DARK_MUTED))
	box.add_child(pi_row)
	return card


func _metrics(code: String, data: Dictionary) -> Control:
	var card := UiKit.panel(TYPES.SURFACE, 16, TYPES.LINE, 1, Vector4(14, 12, 14, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	row.add_child(_metric_cell(code, "Doanh thu gộp", TYPES.ink_text(float(data.get("gross_ink", 0.0)), code), TYPES.TEXT))
	row.add_child(_metric_cell(code, "Đang khóa 90 ngày", TYPES.ink_text(float(data.get("locked_gross_ink", 0.0)), code), TYPES.GOLD))
	row.add_child(_metric_cell(code, "Đã mở khóa", TYPES.ink_text(float(data.get("released_gross_ink", 0.0)), code), TYPES.OK))
	return card


func _metric_cell(code: String, title: String, value: String, color: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	var caption := UiKit.tracked(_t(code, title).to_upper(), 6, TYPES.MUTED, 1)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(caption)
	var amount := UiKit.label(value, 9, color, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(amount)
	return col


func _row_card(code: String, row: Dictionary) -> Control:
	var card := UiKit.panel(TYPES.SURFACE, 15, TYPES.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.badge(TYPES.format_label(str(row.get("format", TYPES.FORMAT_NOVEL))), TYPES.MUTED_STRONG, TYPES.PAPER_DEEP))
	var language := str(row.get("language", ""))
	var pair := TYPES.pair_text(TYPES.original_language(row), language) if not language.is_empty() else _t(code, "Không rõ ngôn ngữ")
	top.add_child(UiKit.badge(pair, TYPES.TEXT, TYPES.FIELD_BG))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(TYPES.contract_label(str(row.get("status", "")), code), 8, TYPES.MUTED_STRONG))
	box.add_child(top)
	var title := UiKit.label(str(row.get("title", "")), 13, TYPES.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var author := str(row.get("author", "")).strip_edges()
	if author.is_empty():
		author = _t(code, "Không rõ tác giả")
	var meta := UiKit.wrap("%s %s · %s" % [
		_t(code, "Tác giả"), author,
		_t(code, "Tỷ lệ %s") % TYPES.share_text(float(row.get("share_pct", TYPES.UNSET_SHARE_PCT)), code)
	], 8, TYPES.MUTED)
	box.add_child(meta)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	grid.add_child(_mini(code, "Lượt mở khóa chương", TYPES.group_int(int(row.get("unlocks", 0))), TYPES.TEXT))
	grid.add_child(_mini(code, "Doanh thu gộp", TYPES.ink_text(float(row.get("gross_ink", 0.0)), code), TYPES.MUTED_STRONG))
	grid.add_child(_mini(code, "Thực nhận", TYPES.ink_pi_text(float(row.get("translator_ink", 0.0)), code), TYPES.GOLD))
	grid.add_child(_mini(code, "Tip bản dịch", TYPES.ink_text(float(row.get("tip_ink", 0.0)), code), TYPES.OK))
	box.add_child(grid)
	return card


func _mini(code: String, title: String, value: String, color: Color) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	col.add_child(UiKit.tracked(_t(code, title).to_upper(), 6, TYPES.MUTED, 1))
	var amount := UiKit.label(value, 9, color, true)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(amount)
	return col


func _note(text: String) -> Control:
	var card := UiKit.panel(TYPES.FIELD_BG, 14, TYPES.LINE, 1, Vector4(13, 11, 13, 11))
	card.add_child(UiKit.wrap(text, 9, TYPES.MUTED_STRONG))
	return card


func _t(code: String, vi_text: String) -> String:
	return STRINGS.t(code, vi_text)
