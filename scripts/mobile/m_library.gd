class_name MLibraryView
extends Control

const TYPES := preload("res://scripts/explore_types.gd")
const RANKING := preload("res://scripts/explore_ranking_engine.gd")
const ENGINE := preload("res://scripts/library_engine.gd")

## Tủ sách InkBay: Đã lưu · Đang đọc · Đã Stake · Vai trò của tôi.
## Mọi con số đọc theo đúng tài khoản đang đăng nhập; không in thêm INK.
const SEGMENTS := [
	[ENGINE.TAB_SAVED, "Đã lưu"],
	[ENGINE.TAB_READING, "Đang đọc"],
	[ENGINE.TAB_STAKED, "Đã Stake"],
	[ENGINE.TAB_ROLES, "Vai trò của tôi"]
]

var app: Control
var summary_host: VBoxContainer
var hero_host: VBoxContainer
var catalog_host: VBoxContainer
var query_input: LineEdit
var header_meta_label: Label
var wallet_available_label: Label
var wallet_pi_label: Label
var search_query := ""
var format_filter := TYPES.FORMAT_ALL
var language_filter := "all"
var sort_mode := ENGINE.SORT_RECENT

const STAKE_UNLOCK_DISCOUNT := 0.15


func build(p_app: Control) -> void:
	app = p_app
	app.library_segment = ENGINE.normalize_tab(str(app.library_segment))
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 13)

	col.add_child(_header())
	col.add_child(_search_row())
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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	text.add_child(UiKit.tracked("KHÔNG GIAN ĐỌC CỦA BẠN", 8, UiKit.ACCENT, 2))
	text.add_child(UiKit.label("Tủ sách", 27, UiKit.INK, true))
	header_meta_label = UiKit.label("", 9, UiKit.MUTED)
	text.add_child(header_meta_label)
	row.add_child(text)
	row.add_child(MobileUi.icon_button("settings", func() -> void: app.show_settings(), 36))
	box.add_child(row)

	var wallet := UiKit.panel(UiKit.PINE, 12, Color("#526658"), 1, Vector4(10, 6, 10, 6))
	wallet.tooltip_text = "Mở Ví InkBay · 100 INK = 1 Pi"
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 6)
	wallet.add_child(wallet_row)
	wallet_row.add_child(UiKit.tracked("INK KHẢ DỤNG", 6, Color(0.96, 0.92, 0.85, 0.62), 1))
	wallet_available_label = UiKit.label("", 11, UiKit.CREAM, true)
	wallet_row.add_child(wallet_available_label)
	wallet_row.add_child(UiKit.spacer())
	wallet_pi_label = UiKit.label("", 7, Color(0.96, 0.92, 0.85, 0.68))
	wallet_row.add_child(wallet_pi_label)
	MobileUi.press(wallet, func() -> void: app.show_wallet_tab())
	box.add_child(wallet)
	return box


func _search_row() -> Control:
	var bar := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE_STRONG, 1, Vector4(12, 4, 5, 4))
	bar.custom_minimum_size = Vector2(0, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var icon := NavIcon.new().setup("search", UiKit.MUTED)
	icon.custom_minimum_size = Vector2(16, 16)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	query_input = LineEdit.new()
	query_input.placeholder_text = "Tìm tên truyện hoặc tác giả…"
	query_input.text = search_query
	query_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	query_input.add_theme_font_override("font", UiKit.ui_font())
	query_input.add_theme_font_size_override("font_size", 11)
	query_input.add_theme_color_override("font_color", UiKit.INK)
	query_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	query_input.add_theme_color_override("caret_color", UiKit.ACCENT)
	var blank := UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	query_input.add_theme_stylebox_override("normal", blank)
	query_input.add_theme_stylebox_override("focus", blank)
	query_input.text_changed.connect(func(value: String) -> void:
		search_query = value.strip_edges()
		_render_library()
	)
	row.add_child(query_input)
	var clear_query := UiKit.ghost_button("×", 13)
	clear_query.custom_minimum_size = Vector2(24, 30)
	clear_query.pressed.connect(func() -> void:
		search_query = ""
		query_input.clear()
		_render_library()
	)
	row.add_child(clear_query)
	return bar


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
		var short_label := "Vai trò" if key == ENGINE.TAB_ROLES else str(pair[1])
		var b := UiKit.chip("%s · %d" % [short_label, count], active, 8)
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


func _render_library() -> void:
	if not is_instance_valid(summary_host) or not is_instance_valid(hero_host) or not is_instance_valid(catalog_host):
		return
	_clear_container(summary_host)
	_clear_container(hero_host)
	_clear_container(catalog_host)
	_refresh_header()
	_render_summary()
	hero_host.add_child(_continue_hero())
	catalog_host.add_child(_segments())
	if app.library_segment != ENGINE.TAB_ROLES:
		catalog_host.add_child(_filter_bar())
	catalog_host.add_child(_catalog_section())
	app.set_sim_groups(self, _sim_groups())


func _refresh_header() -> void:
	var saved_count: int = app.store.saved_stories().size()
	var reading_count: int = app.store.reading_stories().size()
	if is_instance_valid(header_meta_label):
		header_meta_label.text = "%d đã lưu · %d đang đọc · đồng bộ theo tài khoản" % [saved_count, reading_count]
	if is_instance_valid(wallet_available_label):
		wallet_available_label.text = "%s INK" % UiKit.token(app.wallet_state.available_leaf)
	if is_instance_valid(wallet_pi_label):
		wallet_pi_label.text = "~%s Pi · 100 INK = 1 Pi" % MobileUi.pi_text(TYPES.pi_from_ink(app.wallet_state.available_leaf))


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
	var total_stories := _all_shelf_ids().size()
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
	summary_host.add_child(UiKit.label("Ví khả dụng %s INK  |  %s" % [UiKit.token(app.wallet_state.available_leaf), due_text], 7, UiKit.MUTED))
	summary_host.add_child(UiKit.label("Đã chi %s INK cho mở khóa" % UiKit.token(total_unlocked), 7, UiKit.ACCENT))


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
	var reading_language := ENGINE.reading_language_label(story, progress)
	info.add_child(UiKit.label("%s · %s" % [str(story.get("author", "Tác giả")), reading_language], 7, Color(0.96, 0.92, 0.85, 0.68)))
	info.add_child(MobileUi.stake_line(app, story_id, 7, UiKit.GOLD_BRIGHT))
	var total: int = app.store.chapters_of(story_id).size()
	var summary := ENGINE.progress_summary(progress, total)
	var progress_text := str(summary.get("label", "Chưa đọc"))
	if not bool(summary.get("started", false)):
		progress_text = "Chưa đọc · mở Ch.%d" % chapter_index
	info.add_child(UiKit.label(progress_text, 8, Color(0.96, 0.92, 0.85, 0.82)))
	info.add_child(UiKit.progress(float(summary.get("chapter", 0)) / maxf(1.0, float(total)) * 100.0, 100.0, UiKit.GOLD_BRIGHT, 4))
	var action := UiKit.cream_button(("Mở khóa Ch.%d" if locked else "Đọc tiếp Ch.%d") % chapter_index, 9)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.custom_minimum_size = Vector2(0, 30)
	var edition := str(progress.get("edition", "vi"))
	action.pressed.connect(func() -> void: _open_or_read(story_id, chapter_index, edition))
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
	box.add_child(UiKit.tracked("BỘ LỌC ĐỊNH DẠNG", 6, UiKit.ACCENT, 1))
	var formats := HBoxContainer.new()
	formats.add_theme_constant_override("separation", 6)
	for option in [["Tất cả", TYPES.FORMAT_ALL], ["Truyện chữ (NOVEL)", TYPES.FORMAT_NOVEL], ["Truyện tranh (COMIC)", TYPES.FORMAT_COMIC]]:
		var value := str(option[1])
		var chip := UiKit.chip(str(option[0]), format_filter == value, 8)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(func() -> void:
			format_filter = value
			_render_library()
		)
		formats.add_child(chip)
	box.add_child(formats)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var language := OptionButton.new()
	language.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	language.add_theme_font_size_override("font_size", 8)
	language.add_theme_color_override("font_color", UiKit.INK)
	language.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	var language_options: Array = [["Tất cả ngôn ngữ", "all"]]
	for option in ENGINE.language_options(app.store, app.store.stories):
		language_options.append([str(option.get("label", "Ngôn ngữ")), str(option.get("code", ""))])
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
	var mode_options := [["Đọc gần đây", ENGINE.SORT_RECENT], ["Có chương mới", ENGINE.SORT_NEW_CHAPTERS], ["Đã lưu", ENGINE.SORT_SAVED], ["Stake cao nhất", ENGINE.SORT_HIGHEST_STAKE]]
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
			format_filter = TYPES.FORMAT_ALL
			language_filter = "all"
			sort_mode = ENGINE.SORT_RECENT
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
	if app.library_segment == ENGINE.TAB_ROLES:
		box.add_child(_roles_section())
		return box
	var stories := _filtered_stories()
	if stories.is_empty():
		var empty_title := "Chưa có truyện phù hợp"
		var empty_body := "Thử xóa bộ lọc hoặc tìm truyện mới trong Khám phá."
		if app.library_segment == ENGINE.TAB_STAKED:
			empty_title = "Chưa có vị thế Stake đang chạy"
			empty_body = "Stake INK vào truyện bạn ủng hộ từ thẻ truyện hoặc trang chi tiết. Đáo hạn hoàn đủ 100% gốc, không in INK thưởng."
		elif app.library_segment == ENGINE.TAB_READING:
			empty_title = "Chưa có truyện đang đọc"
			empty_body = "Mở một chương bất kỳ để truyện xuất hiện ở đây; bộ đếm lượt đọc chống trùng 2 phút."
		elif app.library_segment == ENGINE.TAB_SAVED:
			empty_title = "Chưa lưu truyện nào"
			empty_body = "Nhấn “Lưu truyện” ở trang truyện để giữ vào Tủ sách."
		box.add_child(MobileUi.empty_card(empty_title, empty_body, "Xóa bộ lọc", func() -> void:
			format_filter = TYPES.FORMAT_ALL
			language_filter = "all"
			search_query = ""
			sort_mode = ENGINE.SORT_RECENT
			if is_instance_valid(query_input): query_input.clear()
			_render_library()
		))
	else:
		for story in stories:
			box.add_child(_library_story_card(story))
	return box


func _current_tab_title() -> String:
	return ENGINE.tab_label(str(app.library_segment))


func _library_story_card(story: Dictionary) -> Control:
	var story_id := str(story.get("id", ""))
	var entry := RANKING.build_entry(app.store, app.story_staking, app.read_stats, story)
	var progress: Dictionary = app.store.progress_of(story_id)
	var total_chapters: int = app.store.chapters_of(story_id).size()
	var next_index := _next_chapter_index(story_id)
	var next_chapter: Dictionary = app.store.get_chapter(story_id, next_index)
	var is_locked: bool = not next_chapter.is_empty() and int(next_chapter.get("price", 0)) > 0 and not app.store.is_unlocked(str(next_chapter.get("id", "")))
	var unlocked_count := _unlocked_count_for(story_id)
	var spent_leaf := _spent_leaf_for(story_id)
	var active_leaf := _active_stake_for(story_id)
	var nearest_due := _nearest_refund_at(story_id)
	var new_count := _new_chapters_count(story, progress)
	var summary := ENGINE.progress_summary(progress, total_chapters)
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(9, 9, 9, 9))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	card.add_child(outer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	outer.add_child(row)
	row.add_child(MobileUi.cover(story, 60, 90, 19, 8, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var line_one := HBoxContainer.new()
	line_one.add_theme_constant_override("separation", 4)
	line_one.clip_contents = true
	var is_comic := str(entry.get("format", "")) == TYPES.FORMAT_COMIC
	line_one.add_child(_pill(str(entry.get("format_label", "NOVEL")), UiKit.CREAM, UiKit.ACCENT_DARK if is_comic else UiKit.PINE))
	var is_web2 := str(entry.get("origin", "")) == TYPES.ORIGIN_WEB2
	line_one.add_child(_pill(str(entry.get("origin_label", "Tự sáng tác")), UiKit.WARN_INK if is_web2 else UiKit.OK, UiKit.WARN_BG if is_web2 else UiKit.OK_SOFT))
	var original_pill := _pill("Gốc · %s" % str(entry.get("original_language_label", "Tiếng Việt")), UiKit.INK_2, UiKit.CREAM)
	original_pill.tooltip_text = "Ngôn ngữ gốc của bộ truyện"
	line_one.add_child(original_pill)
	info.add_child(line_one)

	var title := UiKit.label(str(entry.get("title", "Tác phẩm")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info.add_child(title)
	var author := UiKit.label("%s · %s" % [str(entry.get("author", "Tác giả")), str(entry.get("genre", TYPES.DEFAULT_GENRE))], 7, UiKit.MUTED)
	author.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(author)

	if new_count > 0:
		info.add_child(UiKit.badge("+%d chương mới" % new_count, UiKit.OK, UiKit.OK_SOFT))
	var economy := HBoxContainer.new()
	economy.add_theme_constant_override("separation", 4)
	economy.clip_contents = true
	economy.add_child(UiKit.label("◈ %s INK" % UiKit.token(float(entry.get("stake_ink", 0.0))), 8, UiKit.GOLD, true))
	economy.add_child(UiKit.label("·", 8, UiKit.MUTED))
	economy.add_child(UiKit.label("%s lượt đọc" % ReadStatsEngine.format_reads(int(entry.get("reads", 0))), 8, UiKit.INK_2))
	info.add_child(economy)
	var translations := int(entry.get("translation_count", 0))
	info.add_child(UiKit.label(str(entry.get("translation_text", TYPES.translation_label(translations))), 8, UiKit.ACCENT if translations > 0 else UiKit.MUTED, translations > 0))

	var progress_text := str(summary.get("label", "Chưa đọc"))
	if not bool(summary.get("started", false)):
		progress_text = "Chưa đọc · Ch.%d / %d" % [0, total_chapters]
	info.add_child(UiKit.label("%s · %s" % [progress_text, ENGINE.reading_language_label(story, progress)], 8, UiKit.INK_2))
	if unlocked_count > 0:
		info.add_child(UiKit.label("Đã mở %d chương · %s INK" % [unlocked_count, UiKit.token(spent_leaf)], 7, UiKit.ACCENT))
	var stake_text := MobileUi.stake_text(app, story_id)
	if active_leaf > 0.0:
		stake_text += " · bạn %s INK, hoàn %s" % [UiKit.token(active_leaf), _date_label(nearest_due)]
	info.add_child(UiKit.label(stake_text, 7, UiKit.GOLD))

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 4)
	var edition := str(progress.get("edition", "vi"))
	var read := UiKit.button(("Mở khóa Ch.%d" if is_locked else "Đọc tiếp Ch.%d") % next_index, true, 8)
	read.custom_minimum_size = Vector2(0, 29)
	read.pressed.connect(func() -> void: _open_or_read(story_id, next_index, edition))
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
	if app.store.is_saved(story_id):
		var unsave := UiKit.ghost_button("Bỏ lưu", 8)
		unsave.custom_minimum_size = Vector2(0, 29)
		unsave.pressed.connect(func() -> void:
			app.store.toggle_save(story_id)
			app.toast("Đã bỏ lưu truyện.")
			_render_library()
		)
		actions.add_child(unsave)
	else:
		var hide := UiKit.ghost_button("Ẩn khỏi tủ", 8)
		hide.custom_minimum_size = Vector2(0, 29)
		hide.pressed.connect(func() -> void: _confirm_remove(story))
		actions.add_child(hide)
	var detail := UiKit.ghost_button("Chi tiết · Cộng đồng", 8)
	detail.custom_minimum_size = Vector2(0, 29)
	detail.pressed.connect(func() -> void: app.show_story(str(story.get("slug", ""))))
	actions.add_child(detail)
	outer.add_child(actions)
	if stake.disabled: outer.add_child(UiKit.wrap(str(stake_eligibility.get("message", "Không đủ điều kiện stake.")), 7, UiKit.WARN_INK))
	return card


static func _pill(text: String, fg: Color, bg: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UiKit.box(bg, 5, Color(0, 0, 0, 0), 0, Vector4(6, 2, 7, 2)))
	var label := UiKit.tracked(text.to_upper(), 7, fg, 1)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(label)
	return pill

func _roles_section() -> Control:
	var summary := _role_summary()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_author_role_panel(summary))
	box.add_child(_translator_role_panel(summary))
	return box


func _role_panel(title: String, badge_text: String, active: bool) -> Dictionary:
	var panel := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.tracked(title, 7, UiKit.ACCENT, 1))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge(badge_text, UiKit.OK if active else UiKit.MUTED, UiKit.OK_SOFT if active else UiKit.PAPER_DEEP))
	col.add_child(head)
	return {"panel": panel, "col": col}


func _author_role_panel(summary: Dictionary) -> Control:
	var has_author := bool(summary.get("has_author", false))
	var built := _role_panel("TÁC GIẢ", "Huy hiệu đã kích hoạt" if has_author else "Chưa kích hoạt", has_author)
	var panel: Control = built["panel"]
	var col: VBoxContainer = built["col"]
	var stories: Array = summary.get("author_stories", [])
	if not has_author:
		col.add_child(UiKit.wrap("Độc giả không bị khóa giao diện Sáng tác. Đăng một tác phẩm và ký quỹ 1.000 INK trong 90 ngày là huy hiệu Tác giả tự kích hoạt; không cần xin quyền riêng.", 9, UiKit.INK_2))
	else:
		col.add_child(UiKit.wrap("Huy hiệu Tác giả đang bật theo tài khoản này. Mỗi truyện đã đăng giữ ký quỹ 1.000 INK trong 90 ngày; hoàn đủ khi không vi phạm.", 8, UiKit.MUTED))
	if stories.is_empty():
		col.add_child(UiKit.wrap("Chưa có truyện nào đã đăng trên tài khoản này. Bản nháp không kích hoạt huy hiệu.", 8, UiKit.MUTED))
	else:
		for row in stories:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = row
			var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
			var line := VBoxContainer.new()
			line.add_theme_constant_override("separation", 3)
			card.add_child(line)
			var head := HBoxContainer.new()
			head.add_theme_constant_override("separation", 5)
			head.add_child(_pill(str(entry.get("format_label", "NOVEL")), UiKit.CREAM, UiKit.PINE))
			var web2 := str(entry.get("origin", "")) == TYPES.ORIGIN_WEB2
			head.add_child(_pill(str(entry.get("origin_label", "Tự sáng tác")), UiKit.WARN_INK if web2 else UiKit.OK, UiKit.WARN_BG if web2 else UiKit.OK_SOFT))
			head.add_child(_pill("Gốc · %s" % str(entry.get("original_language_label", "Tiếng Việt")), UiKit.INK_2, UiKit.CREAM))
			line.add_child(head)
			var title := UiKit.label(str(entry.get("title", "Tác phẩm")), 11, UiKit.INK, true)
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title.max_lines_visible = 2
			line.add_child(title)
			line.add_child(UiKit.label("%s · %s · %s" % [str(entry.get("status", "Đang ra")), str(entry.get("genre", "")), _escrow_line(entry.get("escrow", {}))], 7, UiKit.MUTED))
			var story_actions := HFlowContainer.new()
			story_actions.add_theme_constant_override("h_separation", 5)
			var detail := UiKit.ghost_button("Chi tiết · Cộng đồng", 8)
			detail.pressed.connect(func() -> void: app.show_story(str(entry.get("slug", ""))))
			story_actions.add_child(detail)
			line.add_child(story_actions)
			col.add_child(card)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	var studio := UiKit.button("Mở Sáng tác", true, 8)
	studio.pressed.connect(func() -> void: app.show_studio())
	actions.add_child(studio)
	var publish := UiKit.ghost_button("Đăng truyện mới", 8)
	publish.pressed.connect(func() -> void: app.show_publish_story())
	actions.add_child(publish)
	col.add_child(actions)
	return panel


func _escrow_line(escrow: Variant) -> String:
	if typeof(escrow) != TYPE_DICTIONARY or (escrow as Dictionary).is_empty():
		return "chưa ghi nhận ký quỹ"
	var row: Dictionary = escrow
	var status := str(row.get("status", AuthorPublishTypes.STATUS_SAFE))
	var label := str(AuthorPublishTypes.STATUS_SHORT_LABELS.get(status, "Đang ký quỹ"))
	var due := int(row.get("unlock_at", 0))
	if due > 0:
		return "ký quỹ %s INK · %s · hoàn %s" % [UiKit.token(float(row.get("deposit_ink", AuthorPublishTypes.STORY_DEPOSIT_INK))), label, _date_label(due)]
	return "ký quỹ %s INK · %s" % [UiKit.token(float(row.get("deposit_ink", AuthorPublishTypes.STORY_DEPOSIT_INK))), label]


func _translator_role_panel(summary: Dictionary) -> Control:
	var has_translator := bool(summary.get("has_translator", false))
	var built := _role_panel("DỊCH GIẢ", "Huy hiệu đã kích hoạt" if has_translator else "Chưa kích hoạt", has_translator)
	var panel: Control = built["panel"]
	var col: VBoxContainer = built["col"]
	col.add_child(UiKit.wrap("Tối đa 1 dịch giả cho mỗi ngôn ngữ của một bộ truyện. Cọc ứng tuyển 200 INK; người giữ hàng chờ 30 ngày mà không được chọn sẽ được hoàn đủ 200 INK.", 8, UiKit.MUTED))
	var projects: Array = summary.get("projects", [])
	var contracts: Array = summary.get("contracts", [])
	if projects.is_empty() and contracts.is_empty():
		col.add_child(UiKit.wrap("Chưa có dự án dịch nào. Tác giả mang huy hiệu vẫn được dịch truyện của người khác nếu có Chứng chỉ Dịch giả ACTIVE khớp cặp ngôn ngữ — nhưng cấm tự dịch truyện của chính mình.", 8, UiKit.INK_2))
	for row in projects:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var project: Dictionary = row
		var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		card.add_child(line)
		line.add_child(UiKit.label("%s · bản dịch %s" % [str(project.get("title", "Dự án dịch")), str(project.get("language_label", "Tiếng Anh"))], 10, UiKit.INK, true))
		line.add_child(UiKit.label("%s · %s · %s" % [str(project.get("author", "Tác giả")), str(project.get("status", "Đang dịch")), str(project.get("progress", "0/0 chương"))], 7, UiKit.MUTED))
		line.add_child(UiKit.label("Cọc %s INK · tối đa 1 dịch giả/ngôn ngữ · hàng chờ %d ngày" % [UiKit.token(float(project.get("deposit_ink", 200.0))), int(project.get("waitlist_days", 30))], 7, UiKit.GOLD))
		col.add_child(card)
	for row in contracts:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = row
		var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		card.add_child(line)
		line.add_child(UiKit.label("%s · bản dịch %s" % [str(contract.get("title", "Hợp đồng dịch")), str(contract.get("language_label", "Tiếng Anh"))], 10, UiKit.INK, true))
		line.add_child(UiKit.label("%s · hợp đồng đang hiệu lực · cọc %s INK đã chốt" % [str(contract.get("author", "Tác giả")), UiKit.token(float(contract.get("deposit_ink", 200.0)))], 7, UiKit.MUTED))
		line.add_child(UiKit.label("Doanh thu bản dịch khóa %d ngày · chỉ chuyển vào INK khả dụng khi mở khóa" % int(contract.get("revenue_lock_days", 90)), 7, UiKit.GOLD))
		col.add_child(card)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	var center := UiKit.button("Mở Trung tâm Dịch giả", true, 8)
	center.pressed.connect(func() -> void: app.show_translator_center("overview"))
	actions.add_child(center)
	col.add_child(actions)
	return panel


func _open_or_read(story_id: String, chapter_index: int, edition: String = "vi") -> void:
	var chapter: Dictionary = app.store.get_chapter(story_id, chapter_index)
	var story: Dictionary = app.store.story_by_id(story_id)
	if story.is_empty(): return
	if chapter.is_empty():
		app.show_story(str(story.get("slug", "")))
		return
	if edition.is_empty():
		edition = "vi"
	if int(chapter.get("price", 0)) > 0 and not app.store.is_unlocked(str(chapter.get("id", ""))):
		_open_unlock_sheet(story, chapter)
		return
	app.store.save_progress(story_id, chapter_index, 0.0)
	app.show_reader(str(story.get("slug", "")), chapter_index, false, edition)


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
	box.add_child(UiKit.label("%s INK" % UiKit.token(price), 20, UiKit.ACCENT, true))
	if has_stake:
		box.add_child(UiKit.label("Ưu đãi người đang stake: giảm 15%% (giá gốc %s INK)." % UiKit.token(original_price), 8, UiKit.OK))
	var balance := UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 9, UiKit.MUTED)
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
		box.add_child(UiKit.label("Thiếu %s INK" % UiKit.token(shortage), 8, UiKit.MUTED))
		var swap := UiKit.ghost_button("Nạp thêm INK", 9)
		swap.pressed.connect(func() -> void:
			app._close_sheets()
			app.open_wallet_deposit()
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
	box.add_child(UiKit.label("Số INK stake", 9, UiKit.MUTED))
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
	var swap := UiKit.ghost_button("Nạp thêm INK", 8)
	swap.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_wallet_deposit()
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
		amount_note.text = "Số INK sẽ khóa khi stake"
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
	score_label.text = "Boost +%.2f sau stake" % boost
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


func _hidden_stories() -> Dictionary:
	var hidden: Variant = app.store.settings.get("library_hidden", {})
	return hidden if typeof(hidden) == TYPE_DICTIONARY else {}


func _stories_for_tab(tab: String) -> Array:
	var key := ENGINE.normalize_tab(tab)
	var ids := {}
	match key:
		ENGINE.TAB_SAVED:
			for story in app.store.saved_stories():
				_remember_story(ids, str(story.get("id", "")))
		ENGINE.TAB_READING:
			for entry in app.store.reading_stories():
				_remember_story(ids, str(entry.get("story", {}).get("id", "")))
		ENGINE.TAB_STAKED:
			for story_id in ENGINE.staked_story_ids(app.wallet_state.story_staking_positions, StoryStakingData.CURRENT_ACCOUNT):
				_remember_story(ids, str(story_id))
		_:
			return []
	var hidden := _hidden_stories()
	var result: Array = []
	for story in app.store.stories:
		var story_id := str(story.get("id", ""))
		if ids.has(story_id) and not hidden.has(story_id):
			result.append(story)
	return result


func _remember_story(ids: Dictionary, story_id: String) -> void:
	if not story_id.is_empty(): ids[story_id] = true


func _all_shelf_ids() -> Dictionary:
	var ids := {}
	for tab in [ENGINE.TAB_SAVED, ENGINE.TAB_READING, ENGINE.TAB_STAKED]:
		for story in _stories_for_tab(tab):
			_remember_story(ids, str(story.get("id", "")))
	return ids


func _tab_count(tab: String) -> int:
	if ENGINE.normalize_tab(tab) == ENGINE.TAB_ROLES:
		return _role_items_count()
	return _stories_for_tab(tab).size()


func _role_summary() -> Dictionary:
	var escrows: Array = []
	if app.author_publish != null:
		escrows = app.author_publish.escrows()
	return ENGINE.role_summary(app.store, app.store.current_author_name(), escrows)


func _role_items_count() -> int:
	var summary := _role_summary()
	var author_stories: Array = summary.get("author_stories", [])
	var projects: Array = summary.get("projects", [])
	var contracts: Array = summary.get("contracts", [])
	return author_stories.size() + projects.size() + contracts.size()


func _filtered_stories() -> Array:
	var stories := _stories_for_tab(app.library_segment)
	var result := ENGINE.filter_stories(stories, app.store, format_filter, language_filter, search_query, _hidden_stories())
	if sort_mode == ENGINE.SORT_SAVED:
		var saved_only: Array = []
		for story in result:
			if app.store.is_saved(str(story.get("id", ""))):
				saved_only.append(story)
		result = saved_only
	var progress_by_id := {}
	var chapter_counts := {}
	for story in result:
		var story_id := str(story.get("id", ""))
		progress_by_id[story_id] = app.store.progress_of(story_id)
		chapter_counts[story_id] = app.store.chapters_of(story_id).size()
	if sort_mode == ENGINE.SORT_NEW_CHAPTERS:
		var with_new: Array = []
		for story in result:
			var story_id := str(story.get("id", ""))
			if ENGINE.new_chapters_count(progress_by_id.get(story_id, {}), int(chapter_counts.get(story_id, 0))) > 0:
				with_new.append(story)
		result = with_new
	return ENGINE.sort_stories(result, progress_by_id, chapter_counts, app.story_staking, sort_mode)


func _active_filters_empty() -> bool:
	return format_filter == TYPES.FORMAT_ALL and language_filter == "all" and search_query.is_empty() and sort_mode == ENGINE.SORT_RECENT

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
