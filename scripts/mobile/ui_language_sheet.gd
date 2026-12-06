class_name UiLanguageSheet
extends RefCounted

# Bộ chọn ngôn ngữ giao diện tại Hồ sơ: 12 ngôn ngữ phổ biến ghim đầu (đổi
# ngay), phía dưới là kho ngôn ngữ thế giới có tìm kiếm, mỗi dòng gắn nhãn
# "Bản dịch AI". Chọn ngôn ngữ ngoài danh sách ghim sẽ gọi on_ai để mở cảnh báo
# trước khi đổi giao diện.

const WorldUi := preload("res://scripts/world_ui_languages.gd")

const MAX_WORLD_ROWS := 24


static func open(app: Control, ui: String, on_standard: Callable, on_ai: Callable) -> void:
	var sheet: Dictionary = app.open_sheet(AppLanguage.t("Ngôn ngữ giao diện"), 700.0)
	var box: VBoxContainer = sheet["box"]

	var common_head := HBoxContainer.new()
	common_head.add_theme_constant_override("separation", 8)
	var common_title := UiKit.tracked(AppLanguage.t("Ngôn ngữ phổ biến"), 8, UiKit.GOLD, 2)
	common_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	common_head.add_child(common_title)
	box.add_child(common_head)
	box.add_child(UiKit.wrap(AppLanguage.t("Mười hai ngôn ngữ phổ biến chuyển giao diện ngay lập tức."), 9, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for row in WorldUi.pinned_items():
		grid.add_child(_language_card(row, ui, true, on_standard))

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked(AppLanguage.t("Ngôn ngữ khác trên thế giới"), 8, UiKit.GOLD, 2))
	box.add_child(UiKit.wrap(AppLanguage.t("Tìm theo mã ISO, tên tiếng Anh hoặc tên bản ngữ. Những giao diện này được dịch bằng AI."), 9, UiKit.MUTED))

	var search := LineEdit.new()
	search.placeholder_text = AppLanguage.t("Tìm ngôn ngữ")
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(13))
	box.add_child(search)

	var count := UiKit.tracked(AppLanguage.t("%d ngôn ngữ trên thế giới") % WorldUi.world_count(), 7, UiKit.MUTED, 2)
	box.add_child(count)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	box.add_child(list)

	var render := func(query: String) -> void:
		for child in list.get_children():
			child.queue_free()
		var rows := WorldUi.world_items(query, MAX_WORLD_ROWS)
		if rows.is_empty():
			list.add_child(UiKit.wrap(AppLanguage.t("Không tìm thấy ngôn ngữ phù hợp."), 11, UiKit.MUTED))
			return
		for item in rows:
			list.add_child(_language_card(item, ui, false, on_ai))

	search.text_changed.connect(render)
	render.call("")


static func _language_card(row: Dictionary, ui: String, pinned: bool, on_pick: Callable) -> Control:
	var code := str(row.get("code", ""))
	var selected := code == ui
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.ACCENT if selected else UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	# Lưới 2 cột chỉ chia đều bề ngang khi thẻ có cờ mở rộng; thiếu cờ này
	# cột co về bề rộng tối thiểu của chữ và tên ngôn ngữ rơi xuống từng ký tự.
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta("lang_code", code)
	card.set_meta("lang_tier", "STANDARD" if pinned else "AI_TRANSLATED")
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 9)
	card.add_child(line)
	line.add_child(UiKit.badge(code.to_upper(), UiKit.INK_2, UiKit.PAPER_DEEP))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	text.add_child(UiKit.wrap(WorldUi.display_name(row, ui), 13, UiKit.INK, true))
	var meta := "%s · %s" % [WorldUi.secondary_name(row, ui), code.to_upper()]
	text.add_child(UiKit.wrap(meta, 8, UiKit.MUTED))
	# Nhãn trạng thái nằm dưới tên ngôn ngữ: ở lưới 2 cột trên màn 360px
	# không còn chen ngang làm tên ngôn ngữ bị bóp còn vài ký tự.
	var tag_row := UiKit.flow(5)
	text.add_child(tag_row)
	if selected:
		tag_row.add_child(UiKit.badge(AppLanguage.t("Đang chọn"), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	elif not pinned:
		tag_row.add_child(UiKit.badge(AppLanguage.t("Bản dịch AI"), UiKit.WARN_INK, UiKit.WARN_BG))
	UiKit.clickable(card, func() -> void:
		if selected:
			return
		on_pick.call(code)
	)
	return card
