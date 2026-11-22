class_name MLibraryView
extends Control

const SEGMENTS := [
	["all", "Tất cả"],
	["reading", "Đang đọc"],
	["unlocked", "Đã mở khóa INK"],
	["staked_nft", "Stake & NFT"]
]

var app: Control
var grid: GridContainer
var search_host: VBoxContainer
var summary_host: VBoxContainer
var hero_host: VBoxContainer
var catalog_host: VBoxContainer
var query_input: LineEdit
var search_open := false
var search_query := ""
var language_filter := "all"
var sort_mode := "recent"

const NFT_ALLOWLIST_SCORE := 500.0
const NFT_GUARANTEED_SCORE := 1500.0
const STAKE_UNLOCK_DISCOUNT := 0.15


func build(p_app: Control) -> void:
	app = p_app
	if app.library_segment not in ["all", "reading", "unlocked", "staked_nft"]:
		app.library_segment = "all"
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)

	col.add_child(_header())
	search_host = VBoxContainer.new()
	search_host.add_theme_constant_override("separation", 0)
	col.add_child(search_host)
	search_host.visible = false
	col.add_child(_summary())
	hero_host = VBoxContainer.new()
	hero_host.add_theme_constant_override("separation", 0)
	col.add_child(hero_host)
	catalog_host = VBoxContainer.new()
	catalog_host.add_theme_constant_override("separation", 10)
	col.add_child(catalog_host)
	_render_library()
	if not app.wallet_state.changed.is_connected(_on_wallet_changed):
		app.wallet_state.changed.connect(_on_wallet_changed)
	app.set_sim_groups(self, _sim_groups())


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("KHÔNG GIAN ĐỌC CỦA BẠN", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Tủ sách", 27, UiKit.INK, true))
	text.add_child(UiKit.label("Đọc tiếp · mở khóa · stake có kỳ hạn", 10, UiKit.MUTED))
	row.add_child(text)
	var search_toggle := UiKit.ghost_button("⌕", 20)
	search_toggle.custom_minimum_size = Vector2(38, 38)
	search_toggle.pressed.connect(func() -> void:
		search_open = not search_open
		search_host.visible = search_open
		if search_open:
			_render_search()
			if is_instance_valid(query_input): query_input.grab_focus()
	)
	row.add_child(search_toggle)
	row.add_child(MobileUi.icon_button("settings", func() -> void: app.show_settings(), 36))
	return row


func _summary() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(8, 12, 8, 12))
	summary_host = VBoxContainer.new()
	summary_host.add_theme_constant_override("separation", 8)
	card.add_child(summary_host)
	return card


func _segments() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(4, 4, 4, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	card.add_child(row)
	for pair in SEGMENTS:
		var key: String = pair[0]
		var active: bool = app.library_segment == key
		var count := _tab_count(key)
		var b := UiKit.chip("%s · %d" % [str(pair[1]), count], active, 8)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.pressed.connect(func() -> void:
			if app.library_segment == key:
				return
			app.library_segment = key
			_render_library()
		)
		row.add_child(b)
	return card


func _build_reading() -> Control:
	return _catalog_section()


func _progress_card(story: Dictionary, saved: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(MobileUi.cover(story, 52, 72, 18, 10, false))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))
	var title := UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	var progress_text := "mới bắt đầu" if ratio < 0.01 else "%d%%" % int(round(ratio * 100.0))
	info.add_child(UiKit.label("Chương %d · %s · %s" % [chapter_index, progress_text, str(story.get("author", ""))], 9, UiKit.MUTED))
	info.add_child(MobileUi.stake_line(app, str(story.get("id", "")), 7, UiKit.GOLD))
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var slug := str(story.get("slug", ""))
	row.add_child(MobileUi.circle_button("›", func() -> void: app.show_reader(slug, chapter_index), 34))
	MobileUi.press(card, func() -> void: app.show_reader(slug, chapter_index))
	return card


func _build_saved() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var list: Array = app.store.saved_stories()
	if list.is_empty():
		box.add_child(MobileUi.empty_card("Chưa lưu truyện nào", "Nhấn “Lưu truyện” ở trang truyện để đọc sau, kể cả khi ngoại tuyến.", "Tìm truyện", func() -> void: app.go_tab("explore")))
		return box
	box.add_child(MobileUi.section("Đã lưu để đọc sau"))
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 18)
	box.add_child(grid)
	for story in list:
		grid.add_child(_saved_card(story))
	return box


func _saved_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	var cover := MobileUi.cover(story, 160, 205, 34, 12, true)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.custom_minimum_size = Vector2(160, 205)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	card.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var author := UiKit.label(str(story.get("author", "")), 9, UiKit.MUTED)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(author)
	var story_id := str(story.get("id", ""))
	var remove := UiKit.ghost_button("Bỏ lưu", 8)
	remove.pressed.connect(func() -> void:
		app.store.toggle_save(story_id)
		app.toast("Đã bỏ lưu truyện")
		app.show_library()
	)
	row.add_child(remove)
	card.add_child(row)
	card.add_child(MobileUi.stake_line(app, story_id, 7, UiKit.GOLD))
	var slug := str(story.get("slug", ""))
	MobileUi.press(cover, func() -> void: app.show_story(slug))
	MobileUi.press(title, func() -> void: app.show_story(slug))
	return card


func _build_passes() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Bộ sưu tập", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d tài sản" % app.store.passes.size(), UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(head)

	if app.store.passes.is_empty():
		box.add_child(MobileUi.empty_card("Chưa sở hữu Pass nào", "Story Pass mở quyền đọc sớm và nhận READ mỗi chương của tác giả bạn yêu thích.", "Xem truyện có Pass", func() -> void: app.go_tab("explore")))
		return box
	for pass_item in app.store.passes:
		box.add_child(_pass_card(pass_item))
	var note := UiKit.wrap("Pass và NFT được xác thực on-chain. Ví demo hiển thị số serial mô phỏng trên máy này.", 9, UiKit.MUTED)
	box.add_child(note)
	return box


func _pass_card(pass_item: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(pass_item.get("story_id", "")))
	var is_nft := str(pass_item.get("kind", "pass")) == "nft"
	var tone := Color.from_string(str(pass_item.get("color", "#3a3446")), UiKit.PINE_2)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 224)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.34), 1, Vector4(0, 0, 0, 0)))

	var wash := TextureRect.new()
	wash.texture = MobileUi.gradient(Color(tone.r, tone.g, tone.b, 0.9), UiKit.PINE)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(wash)

	var glyph := UiKit.label(str(story.get("glyph", "N")), 120, Color(1, 1, 1, 0.07), true)
	glyph.anchor_left = 0.56
	glyph.anchor_right = 0.96
	glyph.anchor_top = 0.18
	glyph.anchor_bottom = 0.95
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glyph)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UiKit.tracked("NFT EDITION" if is_nft else "STORY PASS", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var serial := UiKit.label(str(pass_item.get("serial", "")), 15, UiKit.GOLD_BRIGHT, true)
	top.add_child(serial)
	col.add_child(top)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := UiKit.label(str(pass_item.get("name", "")), 20, UiKit.CREAM, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(name_label)
	name_row.add_child(UiKit.badge(str(pass_item.get("tier", "PASS")), UiKit.PINE, UiKit.GOLD_BRIGHT))
	col.add_child(name_row)
	col.add_child(UiKit.label(str(story.get("title", "")), 11, Color(0.96, 0.92, 0.85, 0.66)))
	col.add_child(UiKit.label("Từ %s · %s" % [str(pass_item.get("since", "")), str(pass_item.get("expires", ""))], 8, Color(0.96, 0.92, 0.85, 0.45)))
	col.add_child(MobileUi.stake_line(app, str(story.get("id", "")), 8, UiKit.GOLD_BRIGHT))

	var perks := VBoxContainer.new()
	perks.add_theme_constant_override("separation", 1)
	for perk in pass_item.get("perks", []):
		var line := UiKit.label("· " + str(perk), 9, Color(0.96, 0.92, 0.85, 0.75))
		perks.add_child(line)
	col.add_child(perks)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(UiKit.dot(UiKit.OK, 7))
	footer.add_child(UiKit.label("Đang hoạt động", 9, UiKit.OK))
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(fill2)
	var slug := str(story.get("slug", ""))
	var open := UiKit.cream_button("Mở truyện", 10)
	open.custom_minimum_size = Vector2(92, 30)
	open.pressed.connect(func() -> void: app.show_story(slug))
	footer.add_child(open)
	col.add_child(footer)
	return card


func _build_offline() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var chapters: Array = app.store.offline_chapters()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Chương đã tải", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	head.add_child(UiKit.badge("%d chương · %s" % [chapters.size(), app.store.offline_size_mb()], UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	if chapters.is_empty():
		box.add_child(MobileUi.empty_card("Chưa tải chương nào", "Trong trình đọc, nhấn “Tải” để giữ chương lại và đọc khi không có mạng.", "Mở tủ sách", func() -> void:
			app.library_segment = "reading"
			app.show_library()
		))
		return box

	var storage := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var storage_col := VBoxContainer.new()
	storage_col.add_theme_constant_override("separation", 6)
	storage.add_child(storage_col)
	var storage_row := HBoxContainer.new()
	storage_row.add_child(UiKit.label("Dung lượng offline", 11, UiKit.INK_2))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	storage_row.add_child(gap)
	storage_row.add_child(UiKit.label("%s / 2 GB" % app.store.offline_size_mb(), 9, UiKit.MUTED))
	storage_col.add_child(storage_row)
	storage_col.add_child(UiKit.progress(1.0, 100.0, UiKit.OK, 4))
	box.add_child(storage)

	var panel := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	for i in chapters.size():
		if i > 0:
			var sep := UiKit.vline(1, UiKit.LINE)
			var sep_pad := MarginContainer.new()
			sep_pad.add_theme_constant_override("margin_left", 10)
			sep_pad.add_theme_constant_override("margin_right", 10)
			sep_pad.add_child(sep)
			list.add_child(sep_pad)
		list.add_child(_offline_row(chapters[i]))
	box.add_child(panel)
	return box


func _offline_row(chapter: Dictionary) -> Control:
	var story: Dictionary = app.store.story_by_id(str(chapter.get("story_id", "")))
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 62)
	row.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	pad.add_child(row)
	row.add_child(MobileUi.cover(story, 34, 46, 12, 8, false))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 1)
	var line := UiKit.label("Ch. %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))], 11, UiKit.INK, true)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(line)
	text.add_child(UiKit.label("%s · 0,18 MB · %s" % [str(story.get("title", "")), MobileUi.stake_short(app, str(story.get("id", "")))], 8, UiKit.MUTED))
	row.add_child(text)
	var chapter_id := str(chapter.get("id", ""))
	var remove := UiKit.ghost_button("Xoá", 9)
	remove.pressed.connect(func() -> void:
		app.store.remove_download(chapter_id)
		app.show_library()
	)
	row.add_child(remove)
	var slug := str(story.get("slug", ""))
	var index := int(chapter.get("index", 1))
	MobileUi.ignore_mouse(text)
	MobileUi.press(text, func() -> void: app.show_reader(slug, index))
	return pad


func _render_library() -> void:
	if not is_instance_valid(summary_host) or not is_instance_valid(hero_host) or not is_instance_valid(catalog_host):
		return
	_clear_container(summary_host)
	_clear_container(hero_host)
	_clear_container(catalog_host)
	_render_summary()
	hero_host.add_child(_continue_hero())
	catalog_host.add_child(_segments())
	catalog_host.add_child(_filter_bar())
	catalog_host.add_child(_catalog_section())
	app.set_sim_groups(self, _sim_groups())


func _sim_groups() -> Array:
	return [
		{
			"title": "Vị thế stake · hoàn 100% gốc",
			"tag": app.story_staking.time_label(app.story_staking.simulated_now),
			"note": "Tua ngày để kiểm tra tự hoàn đủ INK gốc khi hết kỳ stake. Không tạo lãi và không in thêm INK.",
			"items": [
				{"label": "+1 ngày", "run": Callable(self, "_sim_advance_staking").bind(1)},
				{"label": "+7 ngày", "run": Callable(self, "_sim_advance_staking").bind(7)},
				{"label": "+30 ngày", "run": Callable(self, "_sim_advance_staking").bind(30)}
			]
		}
	]


func _sim_advance_staking(days: int) -> void:
	var refunds: Array = app.story_staking.advance_days(days)
	_render_library()
	app.toast("Đã tua %d ngày · tự hoàn %d vị thế, đủ 100%% INK gốc." % [days, refunds.size()])


func refresh_library() -> void:
	_render_library()


func _on_wallet_changed() -> void:
	_render_library()


func _clear_container(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()


func _render_summary() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var total_stories := _stories_for_tab("all").size()
	var total_unlocked := _total_unlocked_leaf()
	var total_staked := float(app.wallet_state.story_staked_leaf)
	var entries := [
		["%d" % total_stories, "truyện trong tủ", UiKit.INK],
		["%s INK" % UiKit.token(total_unlocked), "đã mở khóa", UiKit.ACCENT],
		["%s INK" % UiKit.token(total_staked), "bạn đang stake", UiKit.OK]
	]
	for index in entries.size():
		if index > 0:
			var divider := ColorRect.new()
			divider.color = UiKit.LINE
			divider.custom_minimum_size = Vector2(1, 34)
			divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(divider)
		var stat := VBoxContainer.new()
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override("separation", 1)
		var value := UiKit.label(str(entries[index][0]), 12, entries[index][2], true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat.add_child(value)
		var label := UiKit.label(str(entries[index][1]), 7, UiKit.MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat.add_child(label)
		row.add_child(stat)
	summary_host.add_child(row)
	var due := _nearest_refund_at()
	var due_text := "Chưa có kỳ stake đang chạy" if due <= 0 else "Hoàn trả 100%% gần nhất · %s" % _date_label(due)
	summary_host.add_child(UiKit.label("Ví khả dụng %s INK · ≈ %.2f Pi  |  %s" % [UiKit.token(app.wallet_state.available_leaf), app.wallet_state.available_leaf / WalletTypes.RATE_INK_PER_PI, due_text], 7, UiKit.MUTED))
	summary_host.add_child(UiKit.label("Đã chi %s INK · ≈ %.2f Pi (100 INK = 1 Pi)" % [UiKit.token(total_unlocked), total_unlocked / WalletTypes.RATE_INK_PER_PI], 7, UiKit.ACCENT))


func _render_search() -> void:
	_clear_container(search_host)
	query_input = LineEdit.new()
	query_input.placeholder_text = "Tìm tên truyện, tác giả hoặc ngôn ngữ…"
	query_input.text = search_query
	query_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	query_input.add_theme_font_override("font", UiKit.ui_font())
	query_input.add_theme_font_size_override("font_size", 11)
	query_input.add_theme_color_override("font_color", UiKit.INK)
	query_input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(12, 7, 12, 7)))
	query_input.text_changed.connect(func(value: String) -> void:
		search_query = value.strip_edges()
		_render_library()
	)
	search_host.add_child(query_input)


func _continue_hero() -> Control:
	var entry := _latest_reading_entry()
	if entry.is_empty():
		return MobileUi.empty_card("Sẵn sàng cho chương đầu tiên?", "Tiến độ đọc gần nhất sẽ xuất hiện ở đây, kèm lối tắt tới chương tiếp theo.", "Khám phá truyện", func() -> void: app.go_tab("explore"))
	var story: Dictionary = entry.get("story", {})
	var progress: Dictionary = entry.get("progress", {})
	var story_id := str(story.get("id", ""))
	var chapter_index := _next_chapter_index(story_id)
	var chapter: Dictionary = app.store.get_chapter(story_id, chapter_index)
	if chapter.is_empty():
		chapter_index = maxi(1, app.store.chapters_of(story_id).size())
		chapter = app.store.get_chapter(story_id, chapter_index)
	var locked: bool = not chapter.is_empty() and int(chapter.get("price", 0)) > 0 and not app.store.is_unlocked(str(chapter.get("id", "")))
	var new_count := _new_chapters_count(story, progress)
	var card := UiKit.panel(UiKit.PINE, 18, Color("#536457"), 1, Vector4(11, 10, 11, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	row.add_child(MobileUi.cover(story, 66, 99, 22, 9, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	var eyebrow := HBoxContainer.new()
	eyebrow.add_theme_constant_override("separation", 5)
	eyebrow.add_child(UiKit.tracked("ĐỌC TIẾP GẦN NHẤT", 6, UiKit.GOLD_BRIGHT, 1))
	if new_count > 0:
		eyebrow.add_child(UiKit.badge("+%d chương mới" % new_count, UiKit.PINE, UiKit.OK_SOFT))
	info.add_child(eyebrow)
	var title := UiKit.label(str(story.get("title", "Tác phẩm")), 14, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s" % [str(story.get("author", "Tác giả")), _language_label(story)], 7, Color(0.96, 0.92, 0.85, 0.68)))
	info.add_child(MobileUi.stake_line(app, story_id, 7, UiKit.GOLD_BRIGHT))
	var total: int = app.store.chapters_of(story_id).size()
	var current := int(progress.get("chapter", 0))
	var ratio := float(progress.get("ratio", 0.0))
	info.add_child(UiKit.label("Đang đọc Ch.%d / %d · %d%%" % [current, total, int(round(ratio * 100.0))], 8, Color(0.96, 0.92, 0.85, 0.82)))
	info.add_child(UiKit.progress(float(current) / maxf(1.0, float(total)) * 100.0, 100.0, UiKit.GOLD_BRIGHT, 4))
	var action := UiKit.cream_button(("Mở khóa Ch.%d" if locked else "Đọc tiếp Ch.%d") % chapter_index, 9)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.custom_minimum_size = Vector2(0, 30)
	action.pressed.connect(func() -> void: _open_or_read(story_id, chapter_index))
	info.add_child(action)
	return card


func _latest_reading_entry() -> Dictionary:
	var reading: Array = app.store.reading_stories()
	if not reading.is_empty():
		reading.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var progress_a: Dictionary = a.get("progress", {})
			var progress_b: Dictionary = b.get("progress", {})
			return int(progress_a.get("last_read_at", 0)) > int(progress_b.get("last_read_at", 0))
		)
		return reading[0]
	for story in app.store.saved_stories():
		return {"story": story, "progress": {}}
	return {}


func _filter_bar() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.add_child(UiKit.tracked("BỘ LỌC", 6, UiKit.ACCENT, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var language := OptionButton.new()
	language.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	language.add_theme_font_size_override("font_size", 8)
	language.add_theme_color_override("font_color", UiKit.INK)
	language.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	var language_options := [["Tất cả ngôn ngữ", "all"], ["Bản gốc", "original"], ["Tiếng Việt", "vi"], ["Tiếng Anh", "en"]]
	for option in language_options:
		language.add_item(str(option[0]))
		language.set_item_metadata(language.item_count - 1, str(option[1]))
		if str(option[1]) == language_filter: language.select(language.item_count - 1)
	language.item_selected.connect(func(index: int) -> void:
		language_filter = str(language.get_item_metadata(index))
		_render_library()
	)
	row.add_child(language)
	var mode := OptionButton.new()
	mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode.add_theme_font_size_override("font_size", 8)
	mode.add_theme_color_override("font_color", UiKit.INK)
	mode.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	var mode_options := [["Đọc gần đây", "recent"], ["Có chương mới", "new_chapters"], ["Đã lưu", "saved"], ["Stake cao nhất", "highest_stake"]]
	for option in mode_options:
		mode.add_item(str(option[0]))
		mode.set_item_metadata(mode.item_count - 1, str(option[1]))
		if str(option[1]) == sort_mode: mode.select(mode.item_count - 1)
	mode.item_selected.connect(func(index: int) -> void:
		sort_mode = str(mode.get_item_metadata(index))
		_render_library()
	)
	row.add_child(mode)
	box.add_child(row)
	if not _active_filters_empty():
		var clear := UiKit.ghost_button("Xóa bộ lọc", 8)
		clear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		clear.pressed.connect(func() -> void:
			language_filter = "all"
			sort_mode = "recent"
			search_query = ""
			if is_instance_valid(query_input): query_input.clear()
			_render_library()
		)
		box.add_child(clear)
	return box


func _catalog_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.add_child(MobileUi.section(_current_tab_title(), "", Callable(), 17))
	var stories := _filtered_stories()
	if stories.is_empty():
		box.add_child(MobileUi.empty_card("Chưa có truyện phù hợp", "Thử xóa bộ lọc hoặc tìm truyện mới trong Khám phá.", "Xóa bộ lọc", func() -> void:
			language_filter = "all"
			search_query = ""
			sort_mode = "recent"
			if is_instance_valid(query_input): query_input.clear()
			_render_library()
		))
	else:
		for story in stories:
			box.add_child(_library_story_card(story))
	return box


func _current_tab_title() -> String:
	for pair in SEGMENTS:
		if str(pair[0]) == app.library_segment:
			return str(pair[1])
	return "Tất cả"


func _library_story_card(story: Dictionary) -> Control:
	var story_id := str(story.get("id", ""))
	var progress: Dictionary = app.store.progress_of(story_id)
	var total_chapters: int = app.store.chapters_of(story_id).size()
	var next_index := _next_chapter_index(story_id)
	var next_chapter: Dictionary = app.store.get_chapter(story_id, next_index)
	var is_locked: bool = not next_chapter.is_empty() and int(next_chapter.get("price", 0)) > 0 and not app.store.is_unlocked(str(next_chapter.get("id", "")))
	var unlocked_count := _unlocked_count_for(story_id)
	var spent_leaf := _spent_leaf_for(story_id)
	var active_leaf := _active_stake_for(story_id)
	var points := _nft_points_for(story_id)
	var nearest_due := _nearest_refund_at(story_id)
	var new_count := _new_chapters_count(story, progress)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(9, 9, 9, 9))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 7)
	card.add_child(outer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	outer.add_child(row)
	row.add_child(MobileUi.cover(story, 60, 90, 19, 8, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 4)
	if new_count > 0: badges.add_child(UiKit.badge("+%d mới" % new_count, UiKit.OK, UiKit.OK_SOFT))
	if _has_owned_nft(story_id): badges.add_child(UiKit.badge("ĐÃ SỞ HỮU NFT", UiKit.GOLD, UiKit.WARN_BG))
	elif points >= NFT_ALLOWLIST_SCORE: badges.add_child(UiKit.badge("NFT READY", UiKit.PINE, UiKit.GOLD_BRIGHT))
	if badges.get_child_count() > 0: info.add_child(badges)
	var title := UiKit.label(str(story.get("title", "Tác phẩm")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info.add_child(title)
	var author := UiKit.label("%s · %s" % [str(story.get("author", "Tác giả")), _language_label(story)], 7, UiKit.MUTED)
	author.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(author)
	var current := int(progress.get("chapter", 0))
	info.add_child(UiKit.label("%s · Ch.%d / %d" % ["Đang đọc" if current > 0 else "Chưa đọc", current, total_chapters], 8, UiKit.INK_2))
	if unlocked_count > 0:
		info.add_child(UiKit.label("Đã mở %d chương · %s INK (≈ %.2f Pi)" % [unlocked_count, UiKit.token(spent_leaf), spent_leaf / WalletTypes.RATE_INK_PER_PI], 7, UiKit.ACCENT))
	var stake_text := MobileUi.stake_text(app, story_id)
	if active_leaf > 0.0:
		stake_text += " · bạn %s INK, hoàn %s" % [UiKit.token(active_leaf), _date_label(nearest_due)]
	info.add_child(UiKit.label(stake_text, 7, UiKit.GOLD))
	if points > 0.0 or _has_owned_nft(story_id):
		info.add_child(UiKit.label("Điểm NFT %s / %s" % [UiKit.token(points), UiKit.token(NFT_GUARANTEED_SCORE if points < NFT_GUARANTEED_SCORE else NFT_GUARANTEED_SCORE)], 7, UiKit.GOLD))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 4)
	var read := UiKit.button(("Mở khóa Ch.%d" if is_locked else "Đọc tiếp Ch.%d") % next_index, true, 8)
	read.custom_minimum_size = Vector2(0, 29)
	read.pressed.connect(func() -> void: _open_or_read(story_id, next_index))
	actions.add_child(read)
	if is_locked:
		var unlock := UiKit.ghost_button("Mở khóa INK", 8)
		unlock.custom_minimum_size = Vector2(0, 29)
		unlock.pressed.connect(func() -> void: _open_unlock_sheet(story, next_chapter))
		actions.add_child(unlock)
	var stake := UiKit.ghost_button("Stake thêm", 8)
	stake.custom_minimum_size = Vector2(0, 29)
	var stake_eligibility: Dictionary = app.story_staking.can_stake_story(story_id)
	stake.disabled = not bool(stake_eligibility.get("ok", false))
	if stake.disabled:
		stake.text = "Không thể stake"
		stake.tooltip_text = str(stake_eligibility.get("message", "Không đủ điều kiện stake."))
	stake.pressed.connect(func() -> void: _open_stake_sheet(story))
	actions.add_child(stake)
	var nft := UiKit.ghost_button("NFT & stake", 8)
	nft.custom_minimum_size = Vector2(0, 29)
	nft.pressed.connect(func() -> void: _open_nft_details(story))
	actions.add_child(nft)
	var remove := UiKit.ghost_button("Gỡ khỏi tủ", 8)
	remove.custom_minimum_size = Vector2(0, 29)
	remove.pressed.connect(func() -> void: _confirm_remove(story))
	actions.add_child(remove)
	outer.add_child(actions)
	if stake.disabled: outer.add_child(UiKit.wrap(str(stake_eligibility.get("message", "Không đủ điều kiện stake.")), 7, UiKit.WARN_INK))
	return card


func _open_or_read(story_id: String, chapter_index: int) -> void:
	var chapter: Dictionary = app.store.get_chapter(story_id, chapter_index)
	var story: Dictionary = app.store.story_by_id(story_id)
	if story.is_empty(): return
	if chapter.is_empty():
		app.show_story(str(story.get("slug", "")))
		return
	if int(chapter.get("price", 0)) > 0 and not app.store.is_unlocked(str(chapter.get("id", ""))):
		_open_unlock_sheet(story, chapter)
		return
	app.store.save_progress(story_id, chapter_index, 0.0)
	app.show_reader(str(story.get("slug", "")), chapter_index)


func _open_unlock_sheet(story: Dictionary, chapter: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var original_price := _chapter_price_leaf(story)
	var price := original_price
	var has_stake := _active_stake_for(story_id) > 0.0
	if has_stake: price = snappedf(original_price * (1.0 - STAKE_UNLOCK_DISCOUNT), 0.01)
	var sheet: Dictionary = app.open_sheet("Mở khóa chương bằng INK", 470.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chương %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", "Chương mới"))], 9, UiKit.MUTED))
	box.add_child(UiKit.label("%s INK · ≈ %.2f Pi" % [UiKit.token(price), price / WalletTypes.RATE_INK_PER_PI], 20, UiKit.ACCENT, true))
	if has_stake:
		box.add_child(UiKit.label("Ưu đãi người đang stake: giảm 15%% (giá gốc %s INK)." % UiKit.token(original_price), 8, UiKit.OK))
	var balance := UiKit.label("Khả dụng %s INK · %s Pi" % [UiKit.token(app.wallet_state.available_leaf), UiKit.token(app.wallet_state.pi_balance)], 9, UiKit.MUTED)
	box.add_child(balance)
	var confirm := UiKit.button("Xác nhận mở khóa", true, 10)
	confirm.disabled = app.wallet_state.available_leaf < price
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.wallet_state.unlock_chapter_leaf(chapter, price)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể mở khóa chương.")))
			return
		app._close_sheets()
		app.store.save_progress(story_id, int(chapter.get("index", 1)), 0.0)
		app.toast(str(result.get("message", "Đã mở khóa chương.")))
		app.show_reader(str(story.get("slug", "")), int(chapter.get("index", 1)))
	)
	footer.add_child(confirm)
	if app.wallet_state.available_leaf < price:
		var shortage: float = price - app.wallet_state.available_leaf
		var swap := UiKit.ghost_button("Đổi %.2f Pi → %s INK" % [shortage / WalletTypes.RATE_INK_PER_PI, UiKit.token(shortage)], 9)
		swap.pressed.connect(func() -> void:
			var result: Dictionary = app.wallet_state.swap("pi_to_leaf", shortage / WalletTypes.RATE_INK_PER_PI)
			if bool(result.get("ok", false)):
				balance.text = "Khả dụng %s INK · %s Pi" % [UiKit.token(app.wallet_state.available_leaf), UiKit.token(app.wallet_state.pi_balance)]
				confirm.disabled = app.wallet_state.available_leaf < price
			app.toast(str(result.get("message", "Không đổi được Pi.")))
		)
		box.add_child(swap)


func _open_stake_sheet(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var eligibility: Dictionary = app.story_staking.can_stake_story(story_id)
	if not bool(eligibility.get("ok", false)):
		app.toast(str(eligibility.get("message", "Không đủ điều kiện stake.")))
		return
	var amount_input := _library_line_edit("100")
	var days_input := _library_line_edit("7")
	var score_label := UiKit.label("", 9, UiKit.ACCENT, true)
	var rank_label := UiKit.label("", 8, UiKit.INK_2)
	var due_label := UiKit.label("", 8, UiKit.MUTED)
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	var sheet: Dictionary = app.open_sheet("Stake INK vào truyện", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Đang stake %s INK · xếp hạng #%d" % [UiKit.token(_active_stake_for(story_id)), _story_rank(story_id)], 8, UiKit.MUTED))
	box.add_child(UiKit.badge("Độc giả ủng hộ", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(UiKit.label("Số INK stake · 100 INK = 1 Pi", 9, UiKit.MUTED))
	box.add_child(amount_input)
	var amount_chips := HFlowContainer.new()
	for value in [50, 100, 250, 500]:
		var amount := float(value)
		var chip := UiKit.chip("%d INK" % value, false, 8)
		chip.pressed.connect(func() -> void:
			amount_input.text = str(int(amount))
			_refresh_stake_preview(story_id, amount_input, days_input, score_label, rank_label, due_label, confirm)
		)
		amount_chips.add_child(chip)
	box.add_child(amount_chips)
	var amount_note := UiKit.label("", 8, UiKit.MUTED)
	box.add_child(amount_note)
	box.add_child(UiKit.label("Kỳ hạn stake · 1–90 ngày", 9, UiKit.MUTED))
	box.add_child(days_input)
	var duration_chips := HFlowContainer.new()
	for item in [[3, 1.0], [7, 1.2], [14, 1.5], [30, 2.0]]:
		var days := int(item[0])
		var chip := UiKit.chip("%d ngày · %.1fx" % [days, float(item[1])], false, 8)
		chip.pressed.connect(func() -> void:
			days_input.text = str(days)
			_refresh_stake_preview(story_id, amount_input, days_input, score_label, rank_label, due_label, confirm)
		)
		duration_chips.add_child(chip)
	box.add_child(duration_chips)
	var preview := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var preview_col := VBoxContainer.new()
	preview_col.add_child(score_label)
	preview_col.add_child(rank_label)
	preview_col.add_child(due_label)
	preview_col.add_child(UiKit.label("Đáo hạn sẽ tự hoàn lại 100% gốc · không thưởng ảo.", 8, UiKit.OK))
	preview.add_child(preview_col)
	box.add_child(preview)
	var swap := UiKit.ghost_button("Đổi Pi → INK cho phần còn thiếu", 8)
	swap.pressed.connect(func() -> void:
		var missing := maxf(0.0, WalletTypes.parse_amount(amount_input.text) - app.wallet_state.available_leaf)
		if missing <= 0.0:
			app.toast("Số dư INK hiện đã đủ.")
			return
		var result: Dictionary = app.wallet_state.swap("pi_to_leaf", missing / WalletTypes.RATE_INK_PER_PI)
		app.toast(str(result.get("message", "Không đổi được Pi.")))
		_refresh_stake_preview(story_id, amount_input, days_input, score_label, rank_label, due_label, confirm)
	)
	box.add_child(swap)
	confirm.pressed.connect(func() -> void:
		var amount := WalletTypes.parse_amount(amount_input.text)
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var result: Dictionary = app.story_staking.create_stake(story_id, amount, days, "reader", str(app.store.creator_author))
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · tự hoàn đủ sau %d ngày." % [UiKit.token(amount), days])
		_render_library()
	)
	footer.add_child(confirm)
	var update_note := func(value: String = "") -> void:
		amount_note.text = "≈ %.2f Pi · tham chiếu 100 INK = 1 Pi" % (WalletTypes.parse_amount(value if not value.is_empty() else amount_input.text) / WalletTypes.RATE_INK_PER_PI)
		_refresh_stake_preview(story_id, amount_input, days_input, score_label, rank_label, due_label, confirm)
	amount_input.text_changed.connect(update_note)
	days_input.text_changed.connect(func(_value: String) -> void: _refresh_stake_preview(story_id, amount_input, days_input, score_label, rank_label, due_label, confirm))
	update_note.call(amount_input.text)


func _refresh_stake_preview(story_id: String, amount_input: LineEdit, days_input: LineEdit, score_label: Label, rank_label: Label, due_label: Label, confirm: Button) -> void:
	var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
	var days := int(round(WalletTypes.parse_amount(days_input.text)))
	var valid_days := days >= StoryStakingEngine.MIN_DURATION_DAYS and days <= StoryStakingEngine.MAX_DURATION_DAYS
	var multiplier: float = app.story_staking.duration_multiplier(clampi(days, 1, 90))
	var boost: float = app.story_staking.boost_score(amount, clampi(days, 1, 90))
	var rank: int = app.story_staking.projected_rank(story_id, amount, clampi(days, 1, 90), "reader")
	var due := maxi(app.story_staking.simulated_now, int(Time.get_unix_time_from_system())) + clampi(days, 1, 90) * 86400
	score_label.text = "Boost +%.2f · điểm NFT sau stake %.2f" % [boost, _nft_points_for(story_id) + boost]
	rank_label.text = "Hệ số %.1fx · thứ hạng dự kiến #%d" % [multiplier, rank]
	due_label.text = "Tự hoàn %s INK vào %s" % [UiKit.token(amount), _date_label(due)]
	confirm.disabled = amount <= 0.0 or amount > app.wallet_state.available_leaf or not valid_days


func _library_line_edit(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 11)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	return input


func _open_nft_details(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var points := _nft_points_for(story_id)
	var sheet: Dictionary = app.open_sheet("Quyền mua NFT & Stake", 520.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.label(str(story.get("title", "Tác phẩm")), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap("Điểm tích lũy %s · NFT phiên bản giới hạn tham chiếu 200 INK (2,00 Pi). Điểm stake vẫn được giữ sau khi vị thế hoàn trả." % UiKit.token(points), 9, UiKit.MUTED))
	box.add_child(UiKit.label("Mốc 1 · Allowlist %s / %s điểm" % [UiKit.token(minf(points, NFT_ALLOWLIST_SCORE)), UiKit.token(NFT_ALLOWLIST_SCORE)], 9, UiKit.GOLD))
	box.add_child(UiKit.progress(points, NFT_ALLOWLIST_SCORE, UiKit.GOLD_BRIGHT, 5))
	box.add_child(UiKit.label("Mốc 2 · Suất đảm bảo %s / %s điểm" % [UiKit.token(minf(points, NFT_GUARANTEED_SCORE)), UiKit.token(NFT_GUARANTEED_SCORE)], 9, UiKit.ACCENT))
	box.add_child(UiKit.progress(points, NFT_GUARANTEED_SCORE, UiKit.ACCENT, 5))
	if _has_owned_nft(story_id): box.add_child(UiKit.badge("NFT ĐÃ SỞ HỮU", UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(UiKit.label("Các vị thế đang chạy", 10, UiKit.INK, true))
	var found := false
	for stake_position in app.story_staking.my_active_positions():
		if str(stake_position.get("story_id", "")) != story_id: continue
		found = true
		box.add_child(UiKit.wrap("%s INK · %d ngày · còn %s · hoàn 100%% %s" % [UiKit.token(float(stake_position.get("amount_leaf", 0.0))), int(stake_position.get("duration_days", 1)), app.story_staking.remaining_label(int(stake_position.get("unlock_at", 0))), _date_label(int(stake_position.get("unlock_at", 0)))], 8, UiKit.MUTED))
	if not found: box.add_child(UiKit.label("Không có vị thế stake đang chạy cho truyện này.", 8, UiKit.MUTED))


func _confirm_remove(story: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Gỡ truyện khỏi tủ?", 290.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var story_id := str(story.get("id", ""))
	box.add_child(UiKit.wrap("“%s” sẽ bị ẩn khỏi danh sách Tủ sách. Tiến độ đọc, chương đã mở khóa và vị thế stake vẫn được giữ nguyên." % str(story.get("title", "Tác phẩm")), 10, UiKit.MUTED))
	var confirm := UiKit.button("Gỡ khỏi tủ sách", true, 10)
	confirm.pressed.connect(func() -> void:
		var hidden_stories: Dictionary = app.store.settings.get("library_hidden", {})
		hidden_stories[story_id] = true
		app.store.settings["library_hidden"] = hidden_stories
		if app.store.is_saved(story_id):
			app.store.toggle_save(story_id)
		app.store.call("_save")
		app._close_sheets()
		_render_library()
		app.toast("Đã gỡ truyện khỏi Tủ sách.")
	)
	footer.add_child(confirm)


func _stories_for_tab(tab: String) -> Array:
	var ids := {}
	if tab in ["all", "reading"]:
		for entry in app.store.reading_stories(): _remember_story(ids, str(entry.get("story", {}).get("id", "")))
	if tab == "all":
		for story in app.store.saved_stories(): _remember_story(ids, str(story.get("id", "")))
		for chapter in app.store.offline_chapters(): _remember_story(ids, str(chapter.get("story_id", "")))
	if tab in ["all", "unlocked"]:
		for chapter in app.store.unlocked_chapters():
			if int(chapter.get("price", 0)) > 0: _remember_story(ids, str(chapter.get("story_id", "")))
	if tab in ["all", "staked_nft"]:
		for stake_position in app.wallet_state.story_staking_positions:
			if str(stake_position.get("actor_id", "")) == StoryStakingData.CURRENT_ACCOUNT and (str(stake_position.get("status", "")) == "active" or _nft_points_for(str(stake_position.get("story_id", ""))) > 0.0):
				_remember_story(ids, str(stake_position.get("story_id", "")))
		for pass_item in app.store.passes:
			if str(pass_item.get("kind", "")) == "nft": _remember_story(ids, str(pass_item.get("story_id", "")))
	var hidden_stories: Dictionary = app.store.settings.get("library_hidden", {})
	var result: Array = []
	for story in app.store.stories:
		var story_id := str(story.get("id", ""))
		if ids.has(story_id) and not hidden_stories.has(story_id): result.append(story)
	return result


func _remember_story(ids: Dictionary, story_id: String) -> void:
	if not story_id.is_empty(): ids[story_id] = true


func _tab_count(tab: String) -> int:
	if tab == "reading": return app.store.reading_stories().size()
	if tab == "unlocked":
		var ids := {}
		for chapter in app.store.unlocked_chapters():
			if int(chapter.get("price", 0)) > 0: ids[str(chapter.get("story_id", ""))] = true
		return ids.size()
	if tab == "staked_nft": return _stories_for_tab(tab).size()
	return _stories_for_tab("all").size()


func _filtered_stories() -> Array:
	var result: Array = []
	for story in _stories_for_tab(app.library_segment):
		var story_id := str(story.get("id", ""))
		if sort_mode == "saved" and not app.store.is_saved(story_id):
			continue
		if sort_mode == "new_chapters" and _new_chapters_count(story, app.store.progress_of(story_id)) <= 0:
			continue
		if not _matches_filters(story): continue
		result.append(story)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		match sort_mode:
			"new_chapters": return _new_chapters_count(a, app.store.progress_of(str(a.get("id", "")))) > _new_chapters_count(b, app.store.progress_of(str(b.get("id", ""))))
			"highest_stake": return MobileUi.stake_ink(app, str(a.get("id", ""))) > MobileUi.stake_ink(app, str(b.get("id", "")))
			"saved": return str(a.get("title", "")).nocasecmp_to(str(b.get("title", ""))) < 0
			_: return int(app.store.progress_of(str(a.get("id", ""))).get("last_read_at", 0)) > int(app.store.progress_of(str(b.get("id", ""))).get("last_read_at", 0))
	)
	return result


func _matches_filters(story: Dictionary) -> bool:
	var story_id := str(story.get("id", ""))
	var progress: Dictionary = app.store.progress_of(story_id)
	if not search_query.is_empty():
		var haystack := "%s %s %s" % [str(story.get("title", "")), str(story.get("author", "")), _language_label(story)]
		if not haystack.to_lower().contains(search_query.to_lower()): return false
	if language_filter == "original" and str(story.get("source_language", "vi")) != "vi": return false
	if language_filter == "vi" and not _has_language(story, "vi"): return false
	if language_filter == "en" and not _has_language(story, "en"): return false
	return true


func _active_filters_empty() -> bool:
	return language_filter == "all" and search_query.is_empty() and sort_mode == "recent"


func _language_label(story: Dictionary) -> String:
	var code := str(story.get("source_language", "vi"))
	var original := "Tiếng Anh" if code == "en" else "Tiếng Nhật" if code == "ja" else "Tiếng Trung" if code == "zh" else "Tiếng Việt"
	var labels := ["Bản gốc · " + original]
	for language in app.store.translator_languages_for_story(str(story.get("id", ""))):
		if str(language.get("status", "")) != "Đã xuất bản": continue
		var target := str(language.get("name", "Tiếng Anh" if str(language.get("code", "")) == "en" else "Tiếng Việt"))
		if target not in labels: labels.append("Bản dịch " + target)
	return " · ".join(PackedStringArray(labels))


func _has_language(story: Dictionary, code: String) -> bool:
	if str(story.get("source_language", "vi")) == code: return true
	for language in app.store.translator_languages_for_story(str(story.get("id", ""))):
		if str(language.get("code", "")) == code and str(language.get("status", "")) == "Đã xuất bản": return true
	return false


func _new_chapters_count(story: Dictionary, progress: Dictionary) -> int:
	if progress.is_empty(): return 0
	return maxi(0, app.store.chapters_of(str(story.get("id", ""))).size() - int(progress.get("chapter", 0)))


func _next_chapter_index(story_id: String) -> int:
	var progress: Dictionary = app.store.progress_of(story_id)
	if progress.is_empty(): return 1
	var current := int(progress.get("chapter", 1))
	if float(progress.get("ratio", 0.0)) >= 0.98: return current + 1
	return maxi(1, current)


func _chapter_price_leaf(story: Dictionary) -> float:
	var price := float(story.get("default_chapter_price_leaf", 0.0))
	if price <= 0.0 and int(story.get("price", 0)) > 0: price = 10.0
	return price


func _unlocked_count_for(story_id: String) -> int:
	var count := 0
	for chapter in app.store.unlocked_chapters():
		if str(chapter.get("story_id", "")) == story_id and int(chapter.get("price", 0)) > 0: count += 1
	return count


func _spent_leaf_for(story_id: String) -> float:
	var ledger_spend := {}
	for entry in app.wallet_state.ledger:
		if str(entry.get("type", "")) == "chapter_unlock_leaf" and str(entry.get("story_id", "")) == story_id:
			ledger_spend[str(entry.get("chapter_id", ""))] = absf(float(entry.get("change", 0.0)))
	var total := 0.0
	for chapter in app.store.unlocked_chapters():
		if str(chapter.get("story_id", "")) != story_id or int(chapter.get("price", 0)) <= 0: continue
		var chapter_id := str(chapter.get("id", ""))
		if ledger_spend.has(chapter_id):
			total += float(ledger_spend[chapter_id])
		else:
			total += _chapter_price_leaf(app.store.story_by_id(story_id))
	return total


func _total_unlocked_leaf() -> float:
	var ledger_spend := {}
	for entry in app.wallet_state.ledger:
		if str(entry.get("type", "")) == "chapter_unlock_leaf":
			ledger_spend[str(entry.get("chapter_id", ""))] = absf(float(entry.get("change", 0.0)))
	var total := 0.0
	for chapter in app.store.unlocked_chapters():
		if int(chapter.get("price", 0)) <= 0: continue
		var chapter_id := str(chapter.get("id", ""))
		if ledger_spend.has(chapter_id):
			total += float(ledger_spend[chapter_id])
		else:
			total += _chapter_price_leaf(app.store.story_by_id(str(chapter.get("story_id", ""))))
	return total


func _active_positions_for(story_id: String = "") -> Array:
	var result: Array = []
	for stake_position in app.wallet_state.story_staking_positions:
		if str(stake_position.get("actor_id", "")) != StoryStakingData.CURRENT_ACCOUNT or str(stake_position.get("status", "")) != "active": continue
		if not story_id.is_empty() and str(stake_position.get("story_id", "")) != story_id: continue
		result.append(stake_position)
	return result


func _active_stake_for(story_id: String) -> float:
	var total := 0.0
	for stake_position in _active_positions_for(story_id): total += float(stake_position.get("amount_leaf", 0.0))
	return total


func _nft_points_for(story_id: String) -> float:
	var found := {}
	var total := 0.0
	var positions: Array = app.wallet_state.story_staking_positions.duplicate()
	for stake_position in app.wallet_state.story_staking_history:
		positions.append(stake_position)
	for stake_position in positions:
		var position_id := str(stake_position.get("id", ""))
		if position_id.is_empty() or found.has(position_id): continue
		if str(stake_position.get("actor_id", "")) != StoryStakingData.CURRENT_ACCOUNT or str(stake_position.get("story_id", "")) != story_id: continue
		found[position_id] = true
		var amount := float(stake_position.get("amount_leaf", 0.0))
		var days := int(stake_position.get("duration_days", 1))
		total += float(stake_position.get("nft_points_earned", app.story_staking.boost_score(amount, days)))
	return total


func _has_owned_nft(story_id: String) -> bool:
	for pass_item in app.store.passes:
		if str(pass_item.get("kind", "")) == "nft" and str(pass_item.get("story_id", "")) == story_id: return true
	return false


func _nearest_refund_at(story_id: String = "") -> int:
	var nearest := 0
	for stake_position in _active_positions_for(story_id):
		var due := int(stake_position.get("unlock_at", 0))
		if nearest == 0 or due < nearest: nearest = due
	return nearest


func _date_label(timestamp: int) -> String:
	if timestamp <= 0: return "chưa có lịch"
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]


func _story_rank(story_id: String) -> int:
	return int(app.story_staking.ranking_for(story_id).get("rank", app.story_staking.projected_rank(story_id, 0.0, 1, "reader")))
