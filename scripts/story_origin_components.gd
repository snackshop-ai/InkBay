class_name StoryOriginComponents
extends RefCounted

# Thành phần giao diện dùng chung cho nhãn nguồn gốc, Khối Minh Bạch Nguồn Gốc
# và bộ chọn lý do tố cáo khóa theo nguồn gốc tác phẩm.

const SOURCE_BLOCK_NOTE := "Tố cáo bản quyền thông thường đã khóa vì nguồn Web2 được khai báo công khai. Chỉ nhận tố cáo quy chuẩn nội dung hoặc khai man/mạo danh nguồn có bằng chứng."

static func origin_color(story: Dictionary) -> Color:
	return UiKit.GOLD if StoryOriginEngine.is_web2_story(story) else UiKit.OK


static func origin_background(story: Dictionary) -> Color:
	return UiKit.WARN_BG if StoryOriginEngine.is_web2_story(story) else UiKit.OK_SOFT


static func origin_border(story: Dictionary) -> Color:
	return UiKit.WARN_LINE if StoryOriginEngine.is_web2_story(story) else Color("#c6ddcf")


static func origin_badge(story: Dictionary) -> PanelContainer:
	return UiKit.badge(
		AuthorPublishTypes.origin_label(StoryOriginEngine.origin_of_story(story)),
		origin_color(story),
		UiKit.SURFACE
	)


## Khối nguồn gốc hiển thị trên trang giới thiệu và trong trình đọc.
## theme (tùy chọn) nhận các khóa bg, surface, border, line, ink, ink2, muted, accent
## để hòa vào bảng màu của trình đọc (kể cả nền tối).
static func source_card(story: Dictionary, compact: bool = false, theme: Dictionary = {}) -> PanelContainer:
	var web2 := StoryOriginEngine.is_web2_story(story)
	var bg: Color = theme.get("bg", origin_background(story))
	var border: Color = theme.get("border", origin_border(story))
	var line_color: Color = theme.get("line", origin_border(story))
	var ink: Color = theme.get("ink", UiKit.INK)
	var ink2: Color = theme.get("ink2", UiKit.INK_2)
	var muted: Color = theme.get("muted", UiKit.MUTED)
	var accent: Color = theme.get("accent", origin_color(story))
	var warn_color: Color = theme.get("warn", UiKit.WARN_INK)
	var pad := Vector4(10, 8, 10, 8) if compact else Vector4(13, 11, 13, 11)
	var card := UiKit.panel(bg, 12, border, 1, pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5 if compact else 7)
	card.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var badge := UiKit.panel(theme.get("surface", UiKit.SURFACE), 999, accent, 1, Vector4(10, 4, 10, 4))
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.add_child(UiKit.label(AuthorPublishTypes.origin_label(StoryOriginEngine.origin_of_story(story)), 8, accent, true))
	head.add_child(badge)
	var head_text := VBoxContainer.new()
	head_text.add_theme_constant_override("separation", 1)
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_text.add_child(UiKit.label("Nguồn gốc minh bạch", 8 if compact else 9, accent, true))
	head_text.add_child(UiKit.wrap(AuthorPublishTypes.origin_description(StoryOriginEngine.origin_of_story(story)), 8, ink2))
	head.add_child(head_text)
	box.add_child(head)

	if not web2:
		var rule := UiKit.wrap("Tác phẩm có thể bị tố cáo vi phạm bản quyền / sao chép trái phép hoặc vi phạm quy chuẩn nội dung.", 8, muted)
		box.add_child(rule)
		return card

	var source := StoryOriginEngine.source_of_story(story)
	if source.is_empty():
		box.add_child(UiKit.wrap("Chưa có dữ liệu nguồn Web2. Hãy xem lại khai báo của tác giả trước khi tương tác.", 8, UiKit.WARN_INK))
		return card

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	box.add_child(grid)
	for row in StoryOriginEngine.source_rows(source):
		var key := UiKit.label(str(row.get("label", "")), 8, muted)
		key.custom_minimum_size = Vector2(104, 0)
		key.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		grid.add_child(key)
		var value_text := str(row.get("value", ""))
		if str(row.get("label", "")) == "Liên kết gốc":
			var link := LinkButton.new()
			link.text = value_text
			link.uri = value_text
			link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
			link.add_theme_font_override("font", UiKit.ui_font())
			link.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))
			link.add_theme_color_override("font_color", accent)
			link.add_theme_color_override("font_hover_color", ink)
			link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			link.tooltip_text = value_text
			link.pressed.connect(func() -> void: OS.shell_open(value_text))
			grid.add_child(link)
		else:
			var value := UiKit.wrap(value_text, 8, ink)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(value)

	box.add_child(UiKit.vline(1, line_color))
	box.add_child(UiKit.wrap(SOURCE_BLOCK_NOTE, 8, warn_color))
	return card


## Bộ chọn lý do bản gốc: hiện đủ ba lý do, nhưng lý do bị khóa
## được vô hiệu hóa (không ẩn) kèm giải thích đúng quy tắc nguồn gốc.
static func origin_reason_picker(origin: String, selected: String, on_change: Callable) -> Dictionary:
	var normalized := AuthorPublishTypes.normalize_origin(origin)
	var allowed := StoryOriginEngine.reasons_for_origin(normalized)
	var start_code := StoryOriginEngine.normalize_reason(selected)
	if not allowed.has(start_code):
		start_code = str(allowed[0])
	var state := {"reason": start_code}
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	holder.add_child(row)
	var chips: Array = []
	for code in StoryOriginEngine.REASON_ORDER:
		var code_copy := str(code)
		var is_allowed := allowed.has(code)
		var chip := UiKit.chip(StoryOriginEngine.reason_short_label(code_copy), str(state["reason"]) == code_copy, 9)
		chip.disabled = not is_allowed
		chip.set_meta("reason", code_copy)
		if not is_allowed:
			chip.tooltip_text = StoryOriginEngine.blocked_reason_text(normalized, code)
			chip.add_theme_color_override("font_disabled_color", UiKit.MUTED)
		chip.pressed.connect(func() -> void:
			if chip.disabled:
				return
			state["reason"] = code_copy
			for other in chips:
				UiKit.set_chip_state(other, str(other.get_meta("reason", "")) == code_copy)
			on_change.call(code_copy)
		)
		row.add_child(chip)
		chips.append(chip)

	if normalized == AuthorPublishTypes.WEB2_SOURCE:
		holder.add_child(UiKit.wrap("Đã khóa lý do bản quyền: " + StoryOriginEngine.WEB2_BLOCKED_COPYRIGHT_TEXT + ".", 8, UiKit.WARN_INK))
	else:
		holder.add_child(UiKit.wrap(StoryOriginEngine.origin_report_rule(normalized), 8, UiKit.MUTED))
	return {"root": holder, "state": state, "buttons": chips}
