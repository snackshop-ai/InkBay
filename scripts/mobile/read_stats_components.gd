class_name ReadStatsComponents
extends RefCounted

## Thành phần giao diện dùng chung cho thống kê lượt đọc:
## nhãn nguồn gốc nhỏ và dòng xếp hạng "Đọc nhiều nhất".


static func small_badge(text: String, fg: Color, bg: Color, font_size: int = 7) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", UiKit.box(bg, 5, Color(0, 0, 0, 0), 0, Vector4(6, 2, 6, 2)))
	panel.add_child(UiKit.label(text, font_size, fg, true))
	return panel


static func origin_badge(story: Dictionary) -> Control:
	var web2 := StoryOriginEngine.is_web2_story(story)
	return small_badge(
		AuthorPublishTypes.origin_label(StoryOriginEngine.origin_of_story(story)),
		UiKit.GOLD if web2 else UiKit.OK,
		UiKit.WARN_BG if web2 else UiKit.OK_SOFT
	)


static func summary_chip(text: String, tone: Color = UiKit.MUTED) -> PanelContainer:
	return small_badge(text, tone, UiKit.PAPER_2)


static func ranking_row(entry: Dictionary, on_open: Callable) -> Control:
	var rank := int(entry.get("rank", 0))
	var leader := rank == 1
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG if leader else Color(0, 0, 0, 0), 10, Color(0, 0, 0, 0), 0, Vector4(8, 6, 8, 6)))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)

	var medal := UiKit.panel(UiKit.GOLD if leader else UiKit.PAPER_2, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	medal.custom_minimum_size = Vector2(24, 24)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rank_label := UiKit.label(str(rank), 10, UiKit.CREAM if leader else UiKit.ACCENT, true)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(rank_label)
	line.add_child(medal)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(info)
	var title := UiKit.label(str(entry.get("title", "Tác phẩm")), 10, UiKit.INK, true)
	title.max_lines_visible = 1
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 5)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var author := UiKit.label(str(entry.get("author", "Tác giả")), 7, UiKit.MUTED)
	author.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meta.add_child(author)
	var story: Dictionary = entry.get("story", {})
	meta.add_child(origin_badge(story))
	info.add_child(meta)

	var right := VBoxContainer.new()
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_theme_constant_override("separation", -1)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(right)
	var value := UiKit.label(ReadStatsEngine.format_reads(int(entry.get("total_reads", 0))), 12, UiKit.GOLD if leader else UiKit.ACCENT, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(value)
	var caption := UiKit.label("lượt đọc", 6, UiKit.MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(caption)

	if on_open.is_valid():
		row.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				on_open.call(str(entry.get("story_id", "")))
		)
	return row

