class_name WhitepaperSheet
extends RefCounted

# Sheet đọc Sách trắng mở từ Hồ sơ (ngay dưới khối chọn ngôn ngữ).
# Nội dung lấy từ docs/whitepaper/<mã ngôn ngữ>.md; thiếu bản dịch thì dùng en.
# Chỉ hiển thị văn bản, không phát INK và không audio.

static func open(app: Control) -> void:
	var doc := WhitepaperDoc.load_for(AppLanguage.code())
	var sheet: Dictionary = app.open_sheet("Sách trắng INKBAY", 780.0)
	var view := View.new(app, doc)
	view.build(sheet["box"])


class View extends RefCounted:
	var app: Control
	var doc: Dictionary
	var sections: Array = []
	var toc: HBoxContainer
	var content: VBoxContainer
	var active := 0
	var bold: SystemFont

	func _init(p_app: Control, p_doc: Dictionary) -> void:
		app = p_app
		doc = p_doc

	func build(box: VBoxContainer) -> void:
		box.add_theme_constant_override("separation", 12)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var caption := UiKit.tracked("SÁCH TRẮNG · V1.0 · THÁNG 11/2026", 9, UiKit.GOLD, 2)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(caption)
		head.add_child(UiKit.badge(str(doc.get("code", "en")).to_upper(), UiKit.INK_2, UiKit.PAPER_DEEP))
		box.add_child(head)
		box.add_child(UiKit.wrap("Bản gốc tiếng Anh là bản có hiệu lực. Bản dịch đầy đủ dùng chung nút này theo ngôn ngữ giao diện.", 9, UiKit.MUTED))
		if bool(doc.get("fallback", false)):
			var missing := AppLanguage.t("Chưa có bản dịch cho %s. Đang hiển thị bản tiếng Anh.")
			box.add_child(UiKit.wrap(missing % str(doc.get("requested", "en")).to_upper(), 9, UiKit.WARN_INK))
		box.add_child(UiKit.vline(1, UiKit.LINE))

		if not bool(doc.get("ok", false)):
			box.add_child(UiKit.wrap("Không tải được tệp Sách trắng.", 11, UiKit.WARN_INK))
			return
		sections = WhitepaperDoc.sections(str(doc.get("markdown", "")))
		if sections.is_empty():
			box.add_child(UiKit.wrap("Không tải được tệp Sách trắng.", 11, UiKit.WARN_INK))
			return

		var toc_scroll := ScrollContainer.new()
		toc_scroll.name = "WhitepaperTocScroll"
		toc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		toc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		toc_scroll.custom_minimum_size = Vector2(0, 44)
		toc_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(toc_scroll)
		toc = HBoxContainer.new()
		toc.name = "WhitepaperToc"
		toc.add_theme_constant_override("separation", 6)
		toc_scroll.add_child(toc)

		content = VBoxContainer.new()
		content.name = "WhitepaperContent"
		content.add_theme_constant_override("separation", 8)
		box.add_child(content)

		active = 1 if sections.size() > 1 else 0
		render(active)

	func render(index: int) -> void:
		if sections.is_empty():
			return
		active = clampi(index, 0, sections.size() - 1)
		if toc != null:
			for child in toc.get_children():
				toc.remove_child(child)
				child.queue_free()
			for i in sections.size():
				var item: Dictionary = sections[i]
				var chip_text := str(item.get("title", ""))
				if chip_text.is_empty():
					chip_text = AppLanguage.t("Về tài liệu này")
				var idx := i
				var chip := UiKit.button(chip_text, idx == active, 9)
				chip.custom_minimum_size = Vector2(0, 34)
				chip.pressed.connect(func() -> void: call_deferred("render", idx))
				toc.add_child(chip)
		if content == null:
			return
		for child in content.get_children():
			content.remove_child(child)
			child.queue_free()
		var sec: Dictionary = sections[active]
		if str(sec.get("title", "")).is_empty():
			content.add_child(UiKit.label("Về tài liệu này", 15, UiKit.INK, true))
		var body := RichTextLabel.new()
		body.name = "WhitepaperBody"
		body.bbcode_enabled = true
		body.fit_content = true
		body.scroll_active = false
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_font_override("normal_font", UiKit.ui_font())
		if bold == null:
			bold = SystemFont.new()
			bold.font_names = PackedStringArray(["Segoe UI", "Arial", "Inter", "sans-serif"])
			bold.font_weight = 700
			bold.fallbacks = UiKit.script_fallbacks()
		body.add_theme_font_override("bold_font", bold)
		body.add_theme_font_override("italics_font", UiKit.serif_font(500))
		body.add_theme_font_override("mono_font", UiKit.ui_font())
		body.add_theme_font_size_override("normal_font_size", UiKit.readable_font_size(11))
		body.add_theme_font_size_override("bold_font_size", UiKit.readable_font_size(11))
		body.add_theme_font_size_override("mono_font_size", UiKit.readable_font_size(10))
		body.add_theme_constant_override("line_separation", 4)
		body.add_theme_color_override("default_color", UiKit.INK_2)
		body.text = WhitepaperDoc.section_bbcode(sec)
		content.add_child(body)
		var scroll := _scroll_parent(content)
		if scroll != null:
			scroll.set_deferred("scroll_vertical", 0)


	func _scroll_parent(node: Node) -> ScrollContainer:
		var current := node.get_parent()
		while current != null:
			if current is ScrollContainer:
				return current
			current = current.get_parent()
		return null
