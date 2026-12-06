class_name MExploreView
extends Control

const TYPES := preload("res://scripts/explore_types.gd")
const RANKING := preload("res://scripts/explore_ranking_engine.gd")
const CARD := preload("res://scripts/explore_story_card.gd")
const NOTIFICATIONS := preload("res://scripts/notification_engine.gd")

## Màn Khám phá của InkBay: header + tìm kiếm, lọc định dạng & 8 thể loại chuẩn,
## Top Stake, Đọc nhiều nhất và danh sách đề cử dùng chung thẻ truyện 5 dòng.
## Kinh tế khép kín 100 INK = 1 Pi; màn này chỉ đọc số liệu, không phát INK.

var app: Control
var current_user_id := ""
var format_filter := TYPES.FORMAT_ALL
var active_genre := ""
var translation_filter := ""
var query := ""

var search_input: LineEdit
var wallet_available_label: Label
var result_count_label: Label
var clear_filter_button: Button
var _bell_badge: Label
var format_buttons: Array[Button] = []
var genre_buttons: Array[Button] = []
var language_buttons: Array[Button] = []
var top_stake_content: Container
var most_read_content: Container
var discover_content: Container
var top_stake_poster_grid := false
var most_read_poster_grid := false
var discover_poster_grid := false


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
	col.add_child(_greeting_block())
	col.add_child(_discovery_controls())
	col.add_child(_top_stake_section())
	col.add_child(_most_read_section())
	col.add_child(_discover_section())

	_refresh_all()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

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
	# Cột thương hiệu nhận phần rộng còn lại để nhãn in hoa chỉ xuống dòng khi
	# thật sự cần (tiếng Nga), không bị bó thành cột chữ dựng đứng.
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", -3)
	brand.add_child(UiKit.label("InkBay", 18, UiKit.INK, true))
	# Nhãn hiệu in hoa có khoảng chữ rộng (tiếng Nga/Đức dài hơn nhiều): cho
	# xuống dòng để hàng header + ví + chuông không rộng quá khung màn hình.
	var brand_kicker := UiKit.tracked("ĐỌC · VIẾT · SỞ HỮU", 6, UiKit.MUTED, 1)
	brand_kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.add_child(brand_kicker)
	row.add_child(brand)

	var wallet := UiKit.panel(UiKit.PINE, 12, Color("#526658"), 1, Vector4(9, 5, 9, 5))
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet.tooltip_text = "Mở Ví InkBay"
	var wallet_col := VBoxContainer.new()
	wallet_col.add_theme_constant_override("separation", -2)
	wallet.add_child(wallet_col)
	wallet_col.add_child(UiKit.tracked("INK KHẢ DỤNG", 6, Color(0.96, 0.92, 0.85, 0.62), 1))
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 4)
	wallet_available_label = UiKit.label("%s INK" % UiKit.token(app.wallet_state.available_leaf), 10, UiKit.CREAM, true)
	wallet_row.add_child(wallet_available_label)
	wallet_col.add_child(wallet_row)
	MobileUi.press(wallet, func() -> void: app.go_tab("wallet"))
	row.add_child(wallet)
	var bell := UiKit.ghost_button("", 12)
	bell.name = "NotificationBell"
	bell.custom_minimum_size = Vector2(38, 40)
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell.tooltip_text = "Thông báo"
	bell.focus_mode = Control.FOCUS_ALL
	var bell_icon := NavIcon.new().setup("bell", UiKit.INK_2)
	bell_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bell.add_child(bell_icon)
	bell.pressed.connect(_open_notifications)
	_bell_badge = UiKit.label("", 8, UiKit.CREAM, true)
	_bell_badge.name = "NotificationBadge"
	_bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell_badge.custom_minimum_size = Vector2(18, 17)
	_bell_badge.position = Vector2(20, -3)
	_bell_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bell_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bell_badge.add_theme_stylebox_override("normal", UiKit.box(UiKit.ACCENT, 9, Color(0, 0, 0, 0), 0, Vector4(2, 0, 2, 0)))
	bell.add_child(_bell_badge)
	row.add_child(bell)
	_refresh_notification_badge()
	return row


func _visible_notifications() -> Array:
	var entries: Array = NOTIFICATIONS.filter_entries(
		NOTIFICATIONS.collect(app.store, app.wallet_vault, app.report_center, app.author_publish),
		app.store.settings
	)
	var dismissed_raw: Variant = app.store.settings.get("notify_dismissed_ids", [])
	var dismissed: Array = dismissed_raw if typeof(dismissed_raw) == TYPE_ARRAY else []
	var out: Array = []
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if dismissed.has(str(entry.get("id", ""))):
			continue
		out.append(entry)
	return out


func _read_ids() -> Array:
	var raw: Variant = app.store.settings.get("notify_read_ids", [])
	return raw if typeof(raw) == TYPE_ARRAY else []


func _unread_notifications(entries: Array) -> int:
	var read := _read_ids()
	var count := 0
	for entry in entries:
		if not read.has(str(entry.get("id", ""))):
			count += 1
	return count


func _refresh_notification_badge() -> void:
	if _bell_badge == null or not is_instance_valid(_bell_badge):
		return
	var unread := _unread_notifications(_visible_notifications())
	_bell_badge.text = "9+" if unread > 9 else str(unread)
	_bell_badge.visible = unread > 0


func _persist_read_ids(ids: Array) -> void:
	var read := _read_ids()
	for entry_id in ids:
		if not read.has(entry_id):
			read.append(entry_id)
	app.store.settings["notify_read_ids"] = read
	app.store.save_settings()


func _dismiss_notification(entry_id: String) -> void:
	var dismissed_raw: Variant = app.store.settings.get("notify_dismissed_ids", [])
	var dismissed: Array = dismissed_raw if typeof(dismissed_raw) == TYPE_ARRAY else []
	if not dismissed.has(entry_id):
		dismissed.append(entry_id)
	app.store.settings["notify_dismissed_ids"] = dismissed
	_persist_read_ids([entry_id])
	app.store.save_settings()
	_refresh_notification_badge()


func _reopen_notifications() -> void:
	app._close_sheets()
	_open_notifications()


func _open_notification_target(raw_route: Variant) -> void:
	app._close_sheets()
	if typeof(raw_route) != TYPE_DICTIONARY:
		return
	var route: Dictionary = raw_route
	match str(route.get("kind", "")):
		NOTIFICATIONS.ROUTE_STORY:
			var slug := str(route.get("slug", ""))
			if not slug.is_empty():
				app.call("show_story", slug)
			else:
				app.go_tab("library")
		NOTIFICATIONS.ROUTE_REPORT_CENTER:
			app.call("show_report_center")
		NOTIFICATIONS.ROUTE_TAB:
			app.go_tab(str(route.get("key", "explore")))
		_:
			pass


func _open_notifications() -> void:
	_refresh_notification_badge()
	var sheet: Dictionary = app.open_sheet("Thông báo", 570)
	var box: VBoxContainer = sheet["box"]
	if app.store.settings.get("notify_all", true) == false:
		box.add_child(UiKit.wrap("Bạn đang tắt toàn bộ thông báo. Bật lại trong mục Hồ sơ.", 12, UiKit.MUTED))
		return
	var entries := _visible_notifications()
	if entries.is_empty():
		box.add_child(UiKit.wrap("Chưa có thông báo nào cho tài khoản của bạn.", 12, UiKit.MUTED))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	head.add_child(UiKit.wrap("%d thông báo chưa đọc" % _unread_notifications(entries), 10, UiKit.MUTED))
	var mark_all := UiKit.ghost_button("Đánh dấu tất cả đã đọc", 9)
	mark_all.pressed.connect(func() -> void:
		var ids: Array = []
		for entry in _visible_notifications():
			ids.append(str(entry.get("id", "")))
		_persist_read_ids(ids)
		_reopen_notifications()
	)
	head.add_child(mark_all)
	for entry in entries:
		var entry_id := str(entry.get("id", ""))
		var is_unread := not _read_ids().has(entry_id)
		var card := UiKit.panel(UiKit.CREAM, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 4)
		card.add_child(content)
		content.add_child(UiKit.wrap(AppLanguage.t(str(entry.get("title", "Thông báo"))), 12, UiKit.INK, true))
		content.add_child(UiKit.wrap(AppLanguage.t(str(entry.get("detail", ""))), 10, UiKit.INK_2))
		var time_text := AppLanguage.t(str(entry.get("time", "")))
		if not time_text.is_empty():
			content.add_child(UiKit.wrap(time_text, 9, UiKit.MUTED))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 8)
		if is_unread:
			actions.add_child(UiKit.wrap("● Chưa đọc", 9, UiKit.ACCENT, true))
		if is_unread:
			var read_btn := UiKit.ghost_button("Đánh dấu đã đọc", 9)
			read_btn.pressed.connect(func() -> void:
				_persist_read_ids([entry_id])
				_reopen_notifications()
			)
			actions.add_child(read_btn)
		var delete_btn := UiKit.ghost_button("Xóa", 9)
		delete_btn.pressed.connect(func() -> void:
			_dismiss_notification(entry_id)
			_reopen_notifications()
		)
		actions.add_child(delete_btn)
		content.add_child(actions)
		MobileUi.press(card, func() -> void:
			_persist_read_ids([entry_id])
			_refresh_notification_badge()
			_open_notification_target(entry.get("route", {}))
		)
		box.add_child(card)


## Lời chào ngắn phía trên ô tìm kiếm: tên hiển thị của tài khoản đang đăng nhập.
func _greeting() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	var display_name := str(app.store.current_author_name()).strip_edges()
	if display_name.is_empty():
		display_name = app.current_user_label()
	box.add_child(UiKit.label("Xin chào, %s" % display_name, 16, UiKit.INK, true))
	box.add_child(UiKit.label("Hôm nay bạn muốn đọc bộ truyện nào?", 9, UiKit.MUTED))
	return box


## Gom lời chào và ô tìm kiếm thành một cụm gọn, không đẩy danh sách xuống sâu.
func _greeting_block() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(_greeting())
	box.add_child(_search_row())
	return box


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
	search_input.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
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
		var language_chip := UiKit.chip(str((option as Dictionary).get("native_label", (option as Dictionary).get("label", code))), translation_filter == code, 8)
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
	var section := _board_shell("Top Stake", "Bảng stake ›", func() -> void: app.open_story_staking())
	top_stake_content = section["content"]
	top_stake_poster_grid = bool(section["poster_grid"])
	return section["root"]


func _most_read_section() -> Control:
	var section := _board_shell("Đọc nhiều nhất", "", Callable())
	most_read_content = section["content"]
	most_read_poster_grid = bool(section["poster_grid"])
	return section["root"]


func _discover_section() -> Control:
	var section := _board_shell("Khám phá & Đề cử", "", Callable())
	discover_content = section["content"]
	discover_poster_grid = bool(section["poster_grid"])
	return section["root"]


## Desktop dùng lưới poster nhiều cột; điện thoại giữ danh sách thẻ ngang dễ đọc.
func _board_shell(title: String, action: String, callback: Callable) -> Dictionary:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 7)
	section.add_child(MobileUi.section(title, action, callback, 17))
	if str(app.get("presentation_profile")) == "desktop":
		var posters := MobileUi.grid(240.0, 14)
		section.add_child(posters)
		return {"root": section, "content": posters, "poster_grid": true}
	var grid := MobileUi.grid(320.0, 8)
	section.add_child(grid)
	return {"root": section, "content": grid, "poster_grid": false}


func _fill_board(content: Container, entries: Array, poster_grid: bool, with_rank: bool, empty_message: String = "") -> void:
	_clear(content)
	if entries.is_empty():
		var note := _muted_note(empty_message)
		if poster_grid:
			note.custom_minimum_size = Vector2(240.0, 0)
		content.add_child(note)
		return
	for entry in entries:
		var rank := int(entry.get("rank", 0)) if with_rank else 0
		if poster_grid:
			content.add_child(CARD.build_poster(app, entry, {"rank": rank}))
		else:
			content.add_child(MobileUi.grid_cell(CARD.build(app, entry, {"rank": rank}), 320.0))


func _refresh_all() -> void:
	_refresh_wallet_chip()
	_sync_controls()
	_refresh_top_stake()
	_refresh_most_read()
	_refresh_discover()


func _refresh_wallet_chip() -> void:
	var available := float(app.wallet_state.available_leaf)
	if is_instance_valid(wallet_available_label):
		wallet_available_label.text = "%s INK" % UiKit.token(available)


func _sync_controls() -> void:
	for chip in format_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", TYPES.FORMAT_ALL)) == format_filter)
	for chip in genre_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", "")) == active_genre)
	for chip in language_buttons:
		UiKit.set_chip_state(chip, str(chip.get_meta("filter_value", "")) == translation_filter)
	if is_instance_valid(result_count_label):
		var total := _matching().size()
		result_count_label.text = AppLanguage.tf("%d truyện · đang lọc", [total]) if _filters_active() else AppLanguage.tf("%d truyện phù hợp", [total])
	if is_instance_valid(clear_filter_button):
		clear_filter_button.visible = _filters_active()


func _filters_active() -> bool:
	return format_filter != TYPES.FORMAT_ALL or not active_genre.is_empty() or not translation_filter.is_empty() or not query.is_empty()


func _matching() -> Array:
	return RANKING.matching_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, translation_filter)


func _refresh_top_stake() -> void:
	if not is_instance_valid(top_stake_content):
		return
	var entries := RANKING.top_stake_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, 5, translation_filter)
	_fill_board(top_stake_content, entries, top_stake_poster_grid, true, "Chưa có truyện khớp bộ lọc để xếp Top Stake.")


func _refresh_most_read() -> void:
	if not is_instance_valid(most_read_content):
		return
	var entries := RANKING.most_read_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, 5, translation_filter)
	_fill_board(most_read_content, entries, most_read_poster_grid, true, "Chưa có lượt đọc hợp lệ khớp bộ lọc.")


func _refresh_discover() -> void:
	if not is_instance_valid(discover_content):
		return
	var entries := RANKING.discover_entries(app.store, app.story_staking, app.read_stats, format_filter, active_genre, query, translation_filter)
	if entries.is_empty():
		_clear(discover_content)
		discover_content.add_child(_empty_discover())
		return
	_fill_board(discover_content, entries, discover_poster_grid, false)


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
		message = "Chưa có truyện nào có bản dịch %s (%s) khớp bộ lọc hiện tại." % [
			TYPES.native_language_label(translation_filter), TYPES.language_label(translation_filter)
		]
	col.add_child(UiKit.wrap(message, 9, UiKit.MUTED))
	if not translation_filter.is_empty():
		var quick := UiKit.button("Chọn ngôn ngữ khác", false, 10)
		quick.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		quick.pressed.connect(func() -> void:
			translation_filter = ""
			_refresh_all()
		)
		col.add_child(quick)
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


func can_user_stake_story(story_id: String) -> Dictionary:
	return app.story_staking.can_stake_story(story_id, current_user_id)


func refresh_read_stats() -> void:
	_refresh_all()
