class_name MExploreView
extends Control

const TYPES := preload("res://scripts/explore_types.gd")
const RANKING := preload("res://scripts/explore_ranking_engine.gd")
const CARD := preload("res://scripts/explore_story_card.gd")

## Màn Khám phá của InkBay: header + tìm kiếm, lọc định dạng & 8 thể loại chuẩn,
## Top Stake, Đọc nhiều nhất và danh sách đề cử dùng chung thẻ truyện 5 dòng.
## Kinh tế khép kín 100 INK = 1 Pi; màn này chỉ đọc số liệu, không phát INK.

var app: Control
var current_user_id := "reader_demo"
var format_filter := TYPES.FORMAT_ALL
var active_genre := ""
var translation_filter := ""
var query := ""

var search_input: LineEdit
var wallet_available_label: Label
var wallet_pi_label: Label
var result_count_label: Label
var clear_filter_button: Button
var format_buttons: Array[Button] = []
var genre_buttons: Array[Button] = []
var language_buttons: Array[Button] = []
var top_stake_content: VBoxContainer
var most_read_content: VBoxContainer
var discover_content: VBoxContainer


func build(p_app: Control) -> void:
	app = p_app
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 18)

	var page_scroll: ScrollContainer = get_child(0)
	page_scroll.offset_left = 6
	page_scroll.offset_right = -6
	page_scroll.clip_contents = true

	col.add_child(_header())
	col.add_child(_search_row())
	col.add_child(_discovery_controls())
	col.add_child(_top_stake_section())
	col.add_child(_most_read_section())
	col.add_child(_discover_section())

	var foot := UiKit.tracked("INKBAY · BẢN DEMO WEB3 · VÍ MÔ PHỎNG TRÊN MÁY", 7, UiKit.MUTED, 1)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)

	_refresh_all()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(36, 36)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 10, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var letter := UiKit.label("I", 17, UiKit.CREAM, true)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(letter)
	row.add_child(seal)

	var brand := VBoxContainer.new()
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_theme_constant_override("separation", -3)
	brand.add_child(UiKit.label("InkBay", 18, UiKit.INK, true))
	brand.add_child(UiKit.tracked("ĐỌC · VIẾT · SỞ HỮU", 6, UiKit.MUTED, 1))
	row.add_child(brand)
	row.add_child(UiKit.spacer())

	var wallet := UiKit.panel(UiKit.PINE, 12, Color("#526658"), 1, Vector4(9, 5, 9, 5))
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet.tooltip_text = "Mở Ví InkBay · 100 INK = 1 Pi"
	var wallet_col := VBoxContainer.new()
	wallet_col.add_theme_constant_override("separation", -2)
	wallet.add_child(wallet_col)
	wallet_col.add_child(UiKit.tracked("INK KHẢ DỤNG", 6, Color(0.96, 0.92, 0.85, 0.62), 1))
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 4)
	wallet_available_label = UiKit.label("%s INK" % UiKit.token(app.wallet_state.available_leaf), 10, UiKit.CREAM, true)
	wallet_row.add_child(wallet_available_label)
	wallet_col.add_child(wallet_row)
	wallet_pi_label = UiKit.label("~%s Pi · 100 INK = 1 Pi" % MobileUi.pi_text(TYPES.pi_from_ink(app.wallet_state.available_leaf)), 6, Color(0.96, 0.92, 0.85, 0.68))
	wallet_col.add_child(wallet_pi_label)
	MobileUi.press(wallet, func() -> void: app.go_tab("wallet"))
	row.add_child(wallet)
	return row


func _search_row() -> Control:
	var bar := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE_STRONG, 1, Vector4(12, 4, 5, 4))
	bar.custom_minimum_size = Vector2(0, 46)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	bar.add_child(row)

	var icon := NavIcon.new().setup("search", UiKit.MUTED)
	icon.custom_minimum_size = Vector2(17, 17)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	search_input = LineEdit.new()
	search_input.custom_minimum_size = Vector2(0, 0)
	search_input.placeholder_text = "Tìm tên truyện hoặc tác giả…"
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.add_theme_font_override("font", UiKit.ui_font())
	search_input.add_theme_font_size_override("font_size", 12)
	search_input.add_theme_color_override("font_color", UiKit.INK)
	search_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search_input.add_theme_color_override("caret_color", UiKit.ACCENT)
	var blank := UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	search_input.add_theme_stylebox_override("normal", blank)
	search_input.add_theme_stylebox_override("focus", blank)
	search_input.text_changed.connect(func(text: String) -> void:
		query = text.strip_edges()
		_refresh_all()
	)
	search_input.text_submitted.connect(func(text: String) -> void:
		query = text.strip_edges()
		_refresh_all()
		search_input.release_focus()
	)
	row.add_child(search_input)

	var clear_query := UiKit.ghost_button("×", 14)
	clear_query.custom_minimum_size = Vector2(24, 30)
	clear_query.pressed.connect(func() -> void:
		search_input.clear()
		query = ""
		_refresh_all()
	)
	row.add_child(clear_query)
	return bar


func _discovery_controls() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)

	var formats := HBoxContainer.new()
	formats.add_theme_constant_override("separation", 6)
	format_buttons.clear()
	for option in [["Tất cả", TYPES.FORMAT_ALL], ["Truyện chữ", TYPES.FORMAT_NOVEL], ["Truyện tranh", TYPES.FORMAT_COMIC]]:
		var value := str(option[1])
		var chip := UiKit.chip(str(option[0]), format_filter == value, 9)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.set_meta("filter_value", value)
		chip.pressed.connect(func() -> void:
			format_filter = value
			_refresh_all()
		)
		format_buttons.append(chip)
		formats.add_child(chip)
	box.add_child(formats)

	var genres := MobileUi.strip(34, 6)
	genre_buttons.clear()
	var all_chip := UiKit.chip("Tất cả thể loại", active_genre.is_empty(), 8)
	all_chip.custom_minimum_size = Vector2(0, 30)
	all_chip.set_meta("filter_value", "")
	all_chip.pressed.connect(func() -> void:
		active_genre = ""
		_refresh_all()
	)
	genre_buttons.append(all_chip)
	genres["box"].add_child(all_chip)
	for index in TYPES.GENRES.size():
		var genre := str(TYPES.GENRES[index])
		var chip := UiKit.chip(genre, active_genre == genre, 8)
		chip.custom_minimum_size = Vector2(0, 30)
		chip.set_meta("filter_value", genre)
		chip.pressed.connect(func() -> void:
			active_genre = "" if active_genre == genre else genre
			_refresh_all()
		)
		genre_buttons.append(chip)
		genres["box"].add_child(chip)
	box.add_child(genres["scroll"])

	var language_box := VBoxContainer.new()
	language_box.add_theme_constant_override("separation", 4)
	var language_caption := UiKit.tracked("NGÔN NGỮ BẢN DỊCH", 7, UiKit.MUTED, 1)
	language_caption.custom_minimum_size = Vector2(0, 12)
	language_box.add_child(language_caption)
	var languages := MobileUi.strip(30, 6)
	language_buttons.clear()
	var all_language := UiKit.chip("Tất cả ngôn ngữ", translation_filter.is_empty(), 8)
	all_language.custom_minimum_size = Vector2(0, 30)
	all_language.set_meta("filter_value", "")
	all_language.pressed.connect(func() -> void:
		translation_filter = ""
		_refresh_all()
	)
	language_buttons.append(all_language)
	languages["box"].add_child(all_language)
	for option in RANKING.catalog_translation_languages(app.store):
		var code := str((option as Dictionary).get("code", ""))
		var language_chip := UiKit.chip(str((option as Dictionary).get("label", code)), translation_filter == code, 8)
		language_chip.custom_minimum_size = Vector2(0, 30)
		language_chip.set_meta("filter_value", code)
		language_chip.pressed.connect(func() -> void:
			translation_filter = "" if translation_filter == code else code
			_refresh_all()
		)
		language_buttons.append(language_chip)
		languages["box"].add_child(language_chip)
	language_box.add_child(languages["scroll"])
	box.add_child(language_box)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	result_count_label = UiKit.label("", 8, UiKit.MUTED)
	result_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(result_count_label)
	foot.add_child(UiKit.spacer())
	clear_filter_button = UiKit.ghost_button("Xóa lọc", 9)
	clear_filter_button.add_theme_color_override("font_color", UiKit.ACCENT)
	clear_filter_button.pressed.connect(_clear_filters)
	foot.add_child(clear_filter_button)
	box.add_child(foot)
	return box


func _top_stake_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(MobileUi.section("Top Stake", "Bảng stake ›", func() -> void: app.open_story_staking(), 17))
	section.add_child(UI.rule_note("Xếp theo tổng INK Stake cao nhất · 100 INK = 1 Pi · đáo hạn hoàn đủ 100% gốc, không sinh INK thưởng.", "info"))
	top_stake_content = VBoxContainer.new()
	top_stake_content.add_theme_constant_override("separation", 8)
	section.add_child(top_stake_content)
	return section


func _most_read_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(MobileUi.section("Đọc nhiều nhất", "", Callable(), 17))
	section.add_child(UI.rule_note("Xếp theo tổng lượt đọc hợp lệ, đã chống đếm trùng trong 2 phút · lượt đọc không sinh INK.", "info"))
	most_read_content = VBoxContainer.new()
	most_read_content.add_theme_constant_override("separation", 8)
	section.add_child(most_read_content)
	return section


func _discover_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(MobileUi.section("Khám phá & Đề cử", "", Callable(), 17))
	section.add_child(UI.rule_note("Chạm thẻ để mở Chi tiết truyện · Lưu truyện · Stake (cấm tự stake truyện mình) · Cộng đồng.", "info"))
	discover_content = VBoxContainer.new()
	discover_content.add_theme_constant_override("separation", 8)
	section.add_child(discover_content)
	return section


func _refresh_all() -> void:
	_refresh_wallet_chip()
	_sync_controls()
	_refresh_top_stake()
	_refresh_most_read()
	_refresh_discover()
	app.set_sim_groups(self, _sim_groups())


func _refresh_wallet_chip() -> void:
	var available := float(app.wallet_state.available_leaf)
	if is_instance_valid(wallet_available_label):
		wallet_available_label.text = "%s INK" % UiKit.token(available)
	if is_instance_valid(wallet_pi_label):
		wallet_pi_label.text = "~%s Pi · 100 INK = 1 Pi" % MobileUi.pi_text(TYPES.pi_from_ink(available))


func _sync_controls() -> void:
	for chip in format_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", TYPES.FORMAT_ALL)) == format_filter)
	for chip in genre_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", "")) == active_genre)
	for chip in language_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", "")) == translation_filter)
	if is_instance_valid(result_count_label):
		var total := _matching().size()
		result_count_label.text = ("%d truyện · đang lọc" % total) if _filters_active() else ("%d truyện phù hợp" % total)
	if is_instance_valid(clear_filter_button):
		clear_filter_button.visible = _filters_active()


func _filters_active() -> bool:
	return format_filter != TYPES.FORMAT_ALL or not active_genre.is_empty() or not translation_filter.is_empty() or not query.is_empty()


func _matching() -> Array:
	return RANKING.matching_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, translation_filter)


func _refresh_top_stake() -> void:
	if not is_instance_valid(top_stake_content):
		return
	_clear(top_stake_content)
	var entries := RANKING.top_stake_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, 5, translation_filter)
	if entries.is_empty():
		top_stake_content.add_child(_muted_note("Chưa có truyện khớp bộ lọc để xếp Top Stake."))
		return
	for entry in entries:
		top_stake_content.add_child(CARD.build(app, entry, {"rank": int(entry.get("rank", 0))}))


func _refresh_most_read() -> void:
	if not is_instance_valid(most_read_content):
		return
	_clear(most_read_content)
	var entries := RANKING.most_read_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, 5, translation_filter)
	if entries.is_empty():
		most_read_content.add_child(_muted_note("Chưa có lượt đọc hợp lệ khớp bộ lọc."))
		return
	for entry in entries:
		most_read_content.add_child(CARD.build(app, entry, {"rank": int(entry.get("rank", 0))}))


func _refresh_discover() -> void:
	if not is_instance_valid(discover_content):
		return
	_clear(discover_content)
	var entries := RANKING.discover_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, translation_filter)
	if entries.is_empty():
		discover_content.add_child(_empty_discover())
		return
	for entry in entries:
		discover_content.add_child(CARD.build(app, entry))


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _muted_note(text: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	card.add_child(UiKit.wrap(text, 9, UiKit.MUTED))
	return card


func _empty_discover() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label("Không có truyện phù hợp", 12, UiKit.INK, true))
	var message := "Chưa có truyện khớp bộ lọc hiện tại."
	if not query.is_empty():
		message = "Không tìm thấy truyện khớp “%s”." % query
	elif not translation_filter.is_empty():
		message = "Chưa có bản dịch %s khớp bộ lọc hiện tại." % TYPES.language_label(translation_filter)
	col.add_child(UiKit.wrap(message, 9, UiKit.MUTED))
	var clear := UiKit.ghost_button("Xóa bộ lọc", 9)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	clear.add_theme_color_override("font_color", UiKit.ACCENT)
	clear.pressed.connect(_clear_filters)
	col.add_child(clear)
	return card


func _clear_filters() -> void:
	format_filter = TYPES.FORMAT_ALL
	active_genre = ""
	translation_filter = ""
	query = ""
	if is_instance_valid(search_input) and not search_input.text.is_empty():
		search_input.text = ""
	_refresh_all()


func _sim_groups() -> Array:
	var role_items: Array = []
	for item in app.demo_account_list():
		role_items.append({
			"label": str(item[0]),
			"run": Callable(self, "set_current_user_context").bind(str(item[1])),
			"active": str(item[1]) == current_user_id
		})
	return [
		{
			"title": "Stake & thời gian",
			"tag": app.story_staking.time_label(app.story_staking.simulated_now),
			"note": "Tua ngày để kiểm tra hết kỳ stake và hoàn 100% INK gốc. Không phát sinh lãi hay INK thưởng.",
			"items": [
				{"label": "+1 ngày", "run": Callable(self, "_advance_staking_time").bind(1)},
				{"label": "+7 ngày", "run": Callable(self, "_advance_staking_time").bind(7)},
				{"label": "+30 ngày", "run": Callable(self, "_advance_staking_time").bind(30)}
			]
		},
		{
			"title": "Vai thử nghiệm",
			"tag": "PHÂN QUYỀN",
			"note": "Đổi tài khoản để kiểm tra quyền stake và rào chắn huy hiệu Tác giả / Dịch giả.",
			"items": role_items
		},
		{
			"title": "Lượt đọc & Đọc nhiều nhất",
			"tag": "KHÔNG INK",
			"note": "Tăng lượt đọc mô phỏng rồi xem Đọc nhiều nhất ngay dưới Top Stake cập nhật theo thời gian thực. Lượt đọc không phát sinh INK thưởng; cùng một người đọc lại cùng chương trong 2 phút chỉ tính 1 lượt.",
			"items": _read_sim_items()
		}
	]


func _read_sim_items() -> Array:
	var items: Array = []
	for entry in app.read_stats.ranking(6):
		var row: Dictionary = entry
		var short_title := str(row.get("title", "Truyện"))
		if short_title.length() > 16:
			short_title = short_title.substr(0, 15) + "…"
		items.append({
			"label": "+1.000 · %s" % short_title,
			"run": Callable(self, "_simulate_reads").bind(str(row.get("story_id", "")), 1000)
		})
	items.append({
		"label": "Thử chống spam (2 lượt trùng)",
		"run": Callable(self, "_test_duplicate_read")
	})
	return items


func set_current_user_context(user_id: String) -> void:
	var found := false
	for item in app.demo_account_list():
		if str(item[1]) == user_id:
			found = true
			break
	if not found:
		return
	current_user_id = user_id
	app.set_current_user_context(user_id)
	var label := str(app.current_user_label())
	_refresh_all()
	app.toast("Đang xem với vai trò %s · quyền stake được kiểm tra lại." % label)


func can_user_stake_story(story_id: String) -> Dictionary:
	return app.story_staking.can_stake_story(story_id, current_user_id)


func _advance_staking_time(days: int) -> void:
	var refunds: Array = app.story_staking.advance_days(days)
	_refresh_all()
	app.toast("Đã tua +%d ngày · hoàn %d vị thế, trả đủ INK gốc." % [days, refunds.size()])


func _simulate_reads(story_id: String, amount: int) -> void:
	var story: Dictionary = app.store.story_by_id(story_id)
	if story.is_empty():
		app.toast("Không tìm thấy truyện để mô phỏng.")
		return
	app.read_stats.simulate_reads(story_id, "vi", amount)
	app.refresh_read_stats()
	app.toast("Đã ghi +%s lượt đọc · %s · không phát sinh INK." % [ReadStatsEngine.format_reads(amount), str(story.get("title", ""))])


func _test_duplicate_read() -> void:
	var entries: Array = app.read_stats.ranking(1)
	if entries.is_empty():
		app.toast("Chưa có truyện để thử chống spam.")
		return
	var story_id := str((entries[0] as Dictionary).get("story_id", ""))
	var first: Dictionary = app.read_stats.record_read(story_id, "vi", "spam-test", "spam_demo")
	var second: Dictionary = app.read_stats.record_read(story_id, "vi", "spam-test", "spam_demo")
	app.refresh_read_stats()
	if bool(second.get("duplicate", false)) and not bool(second.get("counted", true)):
		app.toast("Chống spam: lần 1 được tính, lần 2 trong 2 phút bị bỏ qua · tổng %s lượt đọc." % ReadStatsEngine.format_reads(int(second.get("total_reads", 0))))
	elif bool(first.get("counted", false)):
		app.toast("Đã ghi 1 lượt đọc · chưa phát hiện lượt trùng.")
	else:
		app.toast("Lượt đọc trùng trong 2 phút đã bị bỏ qua.")


func refresh_read_stats() -> void:
	_refresh_all()
