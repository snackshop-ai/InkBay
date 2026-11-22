class_name MExploreView
extends Control

var app: Control
var grid: GridContainer
var genre_box: HBoxContainer
var count_label: Label
var search_input: LineEdit
var language_filter := 'all'
var sort_mode := 'stake_boost'
var filter_free := false
var filter_verified_translation := false
var filter_nft := false
var language_picker: OptionButton
var sort_picker: OptionButton
var wallet_available_label: Label
var wallet_staked_label: Label
var wallet_pi_reference_label: Label
var spotlight_content: VBoxContainer
var nft_content: VBoxContainer
var new_stories_content: HBoxContainer
var updated_stories_content: HBoxContainer
var featured_authors_content: HBoxContainer
var recently_updated_content: VBoxContainer
var random_stories_content: HBoxContainer
var current_user_picker: OptionButton
var current_user_id := "reader_demo"
var random_story_ids: Array = []
var category_filter_buttons: Array[Button] = []
var quick_filter_buttons: Array[Button] = []
var nft_target_story_id := 's3'
const NFT_DROP_STORY_IDS := ['s1', 's3', 's6']
const MOCK_UNLOCK_COUNTS := {'s1': 8640, 's2': 7280, 's3': 6100, 's4': 3280, 's5': 5510, 's6': 9200}
var active_genre := ""
var query := ""


func build(p_app: Control) -> void:
	app = p_app
	var page := MobileUi.page(20, 8, 30)
	add_child(page["scroll"])
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 21)

	var page_scroll: ScrollContainer = get_child(0)
	page_scroll.offset_left = 6
	page_scroll.offset_right = -6
	page_scroll.clip_contents = true
	col.add_child(_brand_row())
	col.add_child(_greeting())
	col.add_child(_search_row())
	col.add_child(_wallet_quick_bar())
	col.add_child(_genre_strip())
	col.add_child(_discovery_controls())
	col.add_child(_stake_spotlight())
	col.add_child(_new_stories_section())
	col.add_child(_recent_chapters_section())
	col.add_child(_authors())
	col.add_child(_random_discovery_section())

	var foot := UiKit.tracked("INKWELL · BẢN DEMO WEB3 · VÍ MÔ PHỎNG TRÊN MÁY", 7, UiKit.MUTED, 1)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)


func _brand_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(32, 32)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 9, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var letter := UiKit.label("I", 16, UiKit.CREAM, true)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(letter)
	row.add_child(seal)

	var brand := VBoxContainer.new()
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_theme_constant_override("separation", -2)
	brand.add_child(UiKit.label("Inkwell", 16, UiKit.INK, true))
	brand.add_child(UiKit.tracked("ĐỌC · VIẾT · SỞ HỮU", 7, UiKit.MUTED, 1))
	row.add_child(brand)

	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)

	var streak := PanelContainer.new()
	streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARN_BG, 999, UiKit.WARN_LINE, 1, Vector4(9, 5, 11, 5)))
	var streak_row := HBoxContainer.new()
	streak_row.add_theme_constant_override("separation", 6)
	var flame := UiKit.label("◈", 12, UiKit.GOLD)
	flame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_row.add_child(flame)
	var streak_col := VBoxContainer.new()
	streak_col.add_theme_constant_override("separation", -3)
	streak_col.add_child(UiKit.label("%d ngày" % app.store.streak, 10, UiKit.WARN_INK))
	streak_col.add_child(UiKit.label("chuỗi đọc", 7, UiKit.MUTED))
	streak_row.add_child(streak_col)
	streak.add_child(streak_row)
	MobileUi.press(streak, func() -> void: app.go_tab("wallet"))
	row.add_child(streak)

	var avatar := MobileUi.avatar("Minh Anh", UiKit.ACCENT, 30, 10)
	avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	avatar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	avatar.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			app.go_tab("wallet")
	)
	row.add_child(avatar)
	return row


func _greeting() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.label("Chào Minh Anh,", 27, UiKit.INK, true))
	box.add_child(UiKit.label("Hôm nay bạn muốn đọc gì?", 12, UiKit.MUTED))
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
	search_input.placeholder_text = "Tìm truyện, tác giả, tag…"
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
		_refresh_dynamic_explore()
	)
	search_input.text_submitted.connect(func(text: String) -> void:
		query = text.strip_edges()
		_refresh_dynamic_explore()
		search_input.release_focus()
	)
	row.add_child(search_input)
	var clear_query := UiKit.ghost_button('×', 14)
	clear_query.custom_minimum_size = Vector2(22, 30)
	clear_query.pressed.connect(func() -> void:
		search_input.clear()
		query = ''
		_refresh_dynamic_explore()
	)
	row.add_child(clear_query)

	var go := UiKit.button("Tìm", true, 11)
	go.custom_minimum_size = Vector2(34, 36)
	go.text = '⌕'
	go.visible = false
	go.pressed.connect(func() -> void:
		query = search_input.text.strip_edges()
		_refresh_dynamic_explore()
		search_input.release_focus()
	)
	row.add_child(go)
	return bar


func _wallet_quick_bar() -> Control:
	var wallet: WalletState = app.wallet_state
	var bar := UiKit.panel(UiKit.PINE, 15, Color('#526658'), 1, Vector4(10, 9, 10, 9))
	var col := VBoxContainer.new()
	col.add_theme_constant_override('separation', 6)
	bar.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	row.add_child(_wallet_pill('KHẢ DỤNG', '%s INK' % UiKit.token(wallet.available_leaf)))
	row.add_child(_wallet_pill('ĐANG STAKE', '%s INK' % UiKit.token(app.story_staking.total_staked_leaf())))
	col.add_child(row)
	var bottom := HBoxContainer.new()
	var note := UiKit.label('≈ %.2f Pi · 100 INK = 1 Pi' % (wallet.available_leaf / WalletTypes.RATE_INK_PER_PI), 8, Color(0.96, 0.92, 0.85, 0.7))
	wallet_pi_reference_label = note
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(0, 0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(note)
	var wallet_button := UiKit.ghost_light('Stake đang chạy & hoàn trả ›', 8)
	wallet_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	wallet_button.pressed.connect(func() -> void: app.open_story_staking())
	bottom.add_child(wallet_button)
	col.add_child(bottom)
	var context_row := HBoxContainer.new()
	context_row.add_theme_constant_override('separation', 6)
	context_row.add_child(UiKit.label('Tài khoản kiểm thử', 8, Color(0.96, 0.92, 0.85, 0.7)))
	current_user_picker = OptionButton.new()
	current_user_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current_user_picker.add_theme_font_size_override('font_size', 8)
	current_user_picker.add_theme_color_override('font_color', UiKit.CREAM)
	current_user_picker.add_theme_stylebox_override('normal', UiKit.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.12), 1, Vector4(7, 4, 7, 4)))
	for item in app.demo_account_list():
		current_user_picker.add_item(str(item[0]))
		current_user_picker.set_item_metadata(current_user_picker.item_count - 1, str(item[1]))
		if str(item[1]) == current_user_id:
			current_user_picker.select(current_user_picker.item_count - 1)
	current_user_picker.item_selected.connect(func(index: int) -> void:
		set_current_user_context(str(current_user_picker.get_item_metadata(index)))
	)
	context_row.add_child(current_user_picker)
	col.add_child(context_row)
	return bar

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
	if is_instance_valid(current_user_picker):
		for index in current_user_picker.item_count:
			if str(current_user_picker.get_item_metadata(index)) == user_id:
				current_user_picker.select(index)
				break
	_refresh_dynamic_explore()
	app.toast('Đang xem với vai trò %s · quyền stake được kiểm tra lại.' % label)

func can_user_stake_story(story_id: String) -> Dictionary:
	return app.story_staking.can_stake_story(story_id, current_user_id)

func _wallet_pill(title: String, value: String) -> Control:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override('panel', UiKit.box(Color(1, 1, 1, 0.07), 9, Color(1, 1, 1, 0.08), 1, Vector4(7, 5, 7, 5)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 0)
	pill.add_child(box)
	box.add_child(UiKit.tracked(title, 5, Color(0.96, 0.92, 0.85, 0.58), 1))
	var amount_label := UiKit.label(value, 9, UiKit.CREAM, true)
	if title == 'KHẢ DỤNG': wallet_available_label = amount_label
	if title == 'ĐANG STAKE': wallet_staked_label = amount_label
	box.add_child(amount_label)
	return pill

func _refresh_wallet_quick_bar() -> void:
	if is_instance_valid(wallet_available_label): wallet_available_label.text = '%s INK' % UiKit.token(app.wallet_state.available_leaf)
	if is_instance_valid(wallet_staked_label): wallet_staked_label.text = '%s INK' % UiKit.token(app.story_staking.total_staked_leaf())
	if is_instance_valid(wallet_pi_reference_label): wallet_pi_reference_label.text = '≈ %.2f Pi · 100 INK = 1 Pi' % (app.wallet_state.available_leaf / WalletTypes.RATE_INK_PER_PI)

func _discovery_controls() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 7)
	var row := VBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	var language := OptionButton.new()
	language_picker = language
	language.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	language.add_theme_font_size_override('font_size', 9)
	language.add_theme_color_override('font_color', UiKit.INK)
	language.add_theme_stylebox_override('normal', UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(8, 4, 8, 4)))
	for option in [['Tất cả ngôn ngữ', 'all'], ['Bản gốc', 'original'], ['Bản dịch Tiếng Việt', 'vi'], ['Bản dịch Tiếng Anh', 'en']]:
		language.add_item(str(option[0]))
		language.set_item_metadata(language.item_count - 1, str(option[1]))
	language.item_selected.connect(func(index: int) -> void:
		language_filter = str(language.get_item_metadata(index))
		_refresh_dynamic_explore()
	)
	row.add_child(language)
	var sort := OptionButton.new()
	sort_picker = sort
	sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort.add_theme_font_size_override('font_size', 9)
	sort.add_theme_color_override('font_color', UiKit.INK)
	sort.add_theme_stylebox_override('normal', UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(8, 4, 8, 4)))
	for option in [['Điểm Stake cao nhất', 'stake_boost'], ['Mở khóa nhiều nhất', 'most_unlocked'], ['Mới cập nhật', 'latest_update'], ['Đánh giá cao nhất', 'top_rated']]:
		sort.add_item(str(option[0]))
		sort.set_item_metadata(sort.item_count - 1, str(option[1]))
	sort.item_selected.connect(func(index: int) -> void:
		sort_mode = str(sort.get_item_metadata(index))
		_refresh_dynamic_explore()
	)
	row.add_child(sort)
	box.add_child(row)
	var categories := MobileUi.strip(32, 5)
	category_filter_buttons.clear()
	for genre in ['Tiên hiệp / Huyền huyễn', 'Đô thị', 'Ngôn tình', 'Trinh thám', 'Light Novel / Fantasy', 'Đời thường']:
		var chip := UiKit.chip(str(genre), active_genre == _genre_for_category(str(genre)), 8)
		category_filter_buttons.append(chip)
		chip.custom_minimum_size = Vector2(0, 29)
		chip.pressed.connect(func() -> void:
			active_genre = '' if active_genre == _genre_for_category(str(genre)) else _genre_for_category(str(genre))
			for child in categories['box'].get_children():
				if child is Button: UiKit.set_chip_state(child, _genre_for_category(child.text) == active_genre)
			_refresh_dynamic_explore()
		)
		categories['box'].add_child(chip)
	box.add_child(categories['scroll'])
	var quick := HFlowContainer.new()
	quick_filter_buttons.clear()
	quick.add_theme_constant_override('h_separation', 5)
	quick.add_theme_constant_override('v_separation', 4)
	quick.add_child(_filter_chip('Có chương miễn phí', 'free'))
	quick.add_child(_filter_chip('Bản dịch kiểm duyệt', 'verified'))
	quick.add_child(_filter_chip('Có mở bán NFT', 'nft'))
	var clear := UiKit.ghost_button('Xóa lọc', 8)
	clear.pressed.connect(func() -> void:
		active_genre = ''
		language_filter = 'all'
		filter_free = false
		filter_verified_translation = false
		filter_nft = false
		query = ''
		if is_instance_valid(language_picker): language_picker.select(0)
		if is_instance_valid(sort_picker): sort_picker.select(0)
		sort_mode = 'stake_boost'
		_rebuild_genres()
		if is_instance_valid(search_input): search_input.clear()
		for child in quick.get_children():
			if child is Button and child.text != 'Xóa lọc': UiKit.set_chip_state(child, false)
		for child in categories['box'].get_children():
			if child is Button: UiKit.set_chip_state(child, false)
		_refresh_dynamic_explore()
	)
	quick.add_child(clear)
	box.add_child(quick)
	return box

func _filter_chip(text: String, key: String) -> Button:
	var enabled := filter_free if key == 'free' else filter_verified_translation if key == 'verified' else filter_nft
	var chip := UiKit.chip(text, enabled, 8)
	quick_filter_buttons.append(chip)
	chip.pressed.connect(func() -> void:
		if key == 'free': filter_free = not filter_free
		elif key == 'verified': filter_verified_translation = not filter_verified_translation
		else: filter_nft = not filter_nft
		var now_enabled := filter_free if key == 'free' else filter_verified_translation if key == 'verified' else filter_nft
		UiKit.set_chip_state(chip, now_enabled)
		_refresh_dynamic_explore()
	)
	return chip

func _genre_strip() -> Control:
	var strip := MobileUi.strip(34, 8)
	genre_box = strip["box"]
	_rebuild_genres()
	return strip["scroll"]


func _rebuild_genres() -> void:
	for child in genre_box.get_children():
		child.queue_free()
	genre_box.add_child(_genre_chip("Tất cả", ""))
	for story in app.store.stories:
		var genre := str(story.get("genre", ""))
		if genre.is_empty():
			continue
		var exists := false
		for child in genre_box.get_children():
			if child is Button and child.text == genre:
				exists = true
				break
		if not exists:
			genre_box.add_child(_genre_chip(genre, genre))


func _genre_chip(text: String, genre: String) -> Button:
	var chip := UiKit.chip(text, active_genre == genre, 11)
	chip.custom_minimum_size = Vector2(0, 32)
	chip.pressed.connect(func() -> void:
		active_genre = genre
		_rebuild_genres()
		_refresh_dynamic_explore()
	)
	return chip


func _continue_card() -> Control:
	var reading: Array = app.store.reading_stories()
	if reading.is_empty():
		return null
	var entry: Dictionary = reading[0]
	var story: Dictionary = entry["story"]
	var saved: Dictionary = entry["progress"]
	var chapter_index := int(saved.get("chapter", 1))
	var ratio := float(saved.get("ratio", 0.0))

	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var cover := MobileUi.cover(story, 50, 68, 17, 10, false)
	row.add_child(cover)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	info.add_child(UiKit.tracked("TIẾP TỤC ĐỌC", 7, UiKit.ACCENT, 1))
	info.add_child(UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true))
	info.add_child(UiKit.label("Chương %d · %d%% · %s" % [chapter_index, int(round(ratio * 100.0)), str(story.get("author", ""))], 9, UiKit.MUTED))
	info.add_child(UiKit.progress(ratio * 100.0, 100.0, UiKit.ACCENT, 4))

	var slug := str(story.get("slug", ""))
	var go := MobileUi.circle_button("›", func() -> void: app.show_reader(slug, chapter_index), 34)
	row.add_child(go)
	MobileUi.press(card, func() -> void: app.show_reader(slug, chapter_index))
	return card


func _hero() -> Control:
	var story: Dictionary = app.store.story_by_slug("hoc-vien-bong-dem")
	if story.is_empty():
		story = app.store.stories[0]
	var c1 := Color.from_string(str(story.get("c1", "#445566")), UiKit.LINE_STRONG)
	var c2 := Color.from_string(str(story.get("c2", "#1a1f26")), UiKit.PINE)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(0, 238)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(c2, 24, Color(1, 1, 1, 0.08), 1, Vector4(0, 0, 0, 0)))

	var bg := TextureRect.new()
	bg.texture = MobileUi.gradient(c1, c2)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)

	var glyph := UiKit.label(str(story.get("glyph", "N")), 156, Color(1, 1, 1, 0.13), true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	glyph.anchor_left = 0.42
	glyph.anchor_right = 0.94
	glyph.anchor_top = 0.1
	glyph.anchor_bottom = 0.76
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(glyph)

	var scrim := TextureRect.new()
	scrim.texture = MobileUi.gradient(Color(0, 0, 0, 0), Color(0.06, 0.07, 0.06, 0.9))
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(scrim)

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
	col.add_theme_constant_override("separation", 4)
	pad.add_child(col)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.add_child(UiKit.badge(str(story.get("genre", "")).to_upper(), UiKit.CREAM, Color(1, 1, 1, 0.14)))
	if not app.store.earn_campaign(story).is_empty():
		badges.add_child(UiKit.badge("READ-TO-EARN", UiKit.PINE, UiKit.OK_SOFT))
	col.add_child(badges)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	var title := UiKit.label(str(story.get("title", "")), 26, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(260, 0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)

	var meta := UiKit.label("%s · %s lượt đọc · %.1f★" % [str(story.get("author", "")), MobileUi.compact(int(story.get("reads", 0))), float(story.get("rating", 0.0))], 10, Color(0.96, 0.92, 0.85, 0.72))
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta)

	var first_line := str(story.get("synopsis", "")).split("\n")[0]
	var synopsis := UiKit.label(first_line, 10, Color(0.96, 0.92, 0.85, 0.62))
	synopsis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	synopsis.max_lines_visible = 2
	synopsis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(synopsis)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slug := str(story.get("slug", ""))
	var read := UiKit.cream_button("Đọc ngay", 12)
	read.custom_minimum_size = Vector2(118, 38)
	read.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(read)
	var detail := UiKit.ghost_light("Chi tiết", 11)
	detail.custom_minimum_size = Vector2(84, 38)
	detail.pressed.connect(func() -> void: app.show_story(slug))
	actions.add_child(detail)
	col.add_child(actions)
	return card


func _stake_spotlight() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override('separation', 8)
	section.add_child(MobileUi.section('Nổi bật từ Stake INK', 'Xem tất cả ›', func() -> void: app.open_story_staking(), 17))
	section.add_child(UiKit.wrap('INK độc giả stake vào truyện quyết định Boost Score, nhân theo kỳ hạn. Tác giả và dịch giả không tự stake truyện của mình; đáo hạn hoàn 100% gốc, không phát sinh thưởng.', 8, UiKit.MUTED))
	spotlight_content = VBoxContainer.new()
	spotlight_content.add_theme_constant_override('separation', 7)
	section.add_child(spotlight_content)
	_refresh_spotlight_cards()
	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override('separation', 5)
	time_row.add_child(UiKit.label('Mô phỏng thời gian', 8, UiKit.MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_row.add_child(spacer)
	for item in [[1, '+1 ngày'], [7, '+7 ngày'], [30, '+30 ngày']]:
		var days := int(item[0])
		var button := UiKit.chip(str(item[1]), false, 8)
		button.pressed.connect(func() -> void: _advance_staking_time(days))
		time_row.add_child(button)
	section.add_child(time_row)
	return section

func _refresh_spotlight_cards() -> void:
	if not is_instance_valid(spotlight_content): return
	for child in spotlight_content.get_children(): child.queue_free()
	var rankings := _filtered_rankings()
	var count := mini(3, rankings.size())
	var top_stake := 0.0
	if count > 0: top_stake = float(rankings[0].get('total_staked_leaf', 0.0))
	for index in count:
		spotlight_content.add_child(_spotlight_card(rankings[index], top_stake))
	if count == 0:
		spotlight_content.add_child(_empty_filtered("Chưa có truyện stake khớp bộ lọc."))

func _new_stories_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override('separation', 8)
	section.add_child(MobileUi.section('Truyện mới ra mắt', 'Khám phá thêm ›', func() -> void: app.show_search(''), 16))
	var strip := MobileUi.strip(144, 8)
	new_stories_content = strip['box']
	_refresh_new_stories()
	section.add_child(strip['scroll'])
	return section

func _refresh_new_stories() -> void:
	if not is_instance_valid(new_stories_content): return
	for child in new_stories_content.get_children(): child.queue_free()
	var stories: Array = _filtered_stories()
	stories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _update_key(a) > _update_key(b))
	for index in mini(4, stories.size()):
		new_stories_content.add_child(_new_story_tile(stories[index]))
	if stories.is_empty():
		new_stories_content.add_child(_empty_filtered('Không có truyện mới phù hợp với bộ lọc.'))

func _new_story_tile(story: Dictionary) -> Control:
	var tile := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	tile.custom_minimum_size = Vector2(226, 126)
	var row := HBoxContainer.new()
	row.add_theme_constant_override('separation', 8)
	tile.add_child(row)
	row.add_child(MobileUi.cover(story, 66, 96, 15, 9, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override('separation', 3)
	info.add_child(UiKit.badge('MỚI · %d chương miễn phí' % int(story.get('free_count', 0)), UiKit.OK, UiKit.OK_SOFT))
	var title := UiKit.wrap(str(story.get('title', 'Tác phẩm')), 9, UiKit.INK, true)
	title.max_lines_visible = 2
	info.add_child(title)
	info.add_child(UiKit.wrap(_story_language_labels(str(story.get('id', ''))), 7, UiKit.MUTED))
	var price := _effective_chapter_price(story)
	info.add_child(UiKit.label('Miễn phí' if price <= 0.0 else '%s INK · ≈ %.2f Pi' % [UiKit.token(price), price / WalletTypes.RATE_INK_PER_PI], 8, UiKit.ACCENT, true))
	var open := UiKit.ghost_button('Đọc nhanh ›', 8)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var slug := str(story.get('slug', ''))
	open.pressed.connect(func() -> void: app.show_story(slug))
	info.add_child(open)
	row.add_child(info)
	MobileUi.press(tile, func() -> void: app.show_story(slug))
	return tile

func _random_discovery_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override('separation', 8)
	var header := HBoxContainer.new()
	header.add_child(UiKit.label('Gợi ý ngẫu nhiên', 16, UiKit.INK, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var shuffle := UiKit.ghost_button('Đổi ngẫu nhiên ↻', 8)
	shuffle.pressed.connect(_shuffle_random_stories)
	header.add_child(shuffle)
	section.add_child(header)
	var strip := MobileUi.strip(144, 8)
	random_stories_content = strip['box']
	_refresh_random_discovery()
	section.add_child(strip['scroll'])
	section.add_child(UiKit.wrap('Gợi ý chỉ giúp khám phá truyện; không tạo INK thưởng và không thay đổi số dư.', 7, UiKit.MUTED))
	return section

func _shuffle_random_stories() -> void:
	var stories: Array = _filtered_stories()
	stories.shuffle()
	random_story_ids.clear()
	for index in mini(3, stories.size()): random_story_ids.append(str(stories[index].get('id', '')))
	_refresh_random_discovery()

func _refresh_random_discovery() -> void:
	if not is_instance_valid(random_stories_content): return
	for child in random_stories_content.get_children(): child.queue_free()
	var matching := _filtered_stories()
	var valid_ids: Array = []
	for story in matching: valid_ids.append(str(story.get('id', '')))
	random_story_ids = random_story_ids.filter(func(id: String) -> bool: return valid_ids.has(id))
	if random_story_ids.is_empty() and not matching.is_empty():
		matching.shuffle()
		for index in mini(3, matching.size()): random_story_ids.append(str(matching[index].get('id', '')))
	for story_id in random_story_ids:
		var story: Dictionary = app.store.story_by_id(str(story_id))
		if not story.is_empty(): random_stories_content.add_child(_random_story_tile(story))
	if random_stories_content.get_child_count() == 0:
		random_stories_content.add_child(_empty_filtered('Chưa có gợi ý phù hợp.'))

func _random_story_tile(story: Dictionary) -> Control:
	var reason := 'Miễn phí đọc thử' if int(story.get('free_count', 0)) > 0 else 'Truyện mới'
	if _has_verified_translation(str(story.get('id', ''))): reason = 'Bản dịch cộng đồng'
	elif str(story.get('id', '')) in NFT_DROP_STORY_IDS: reason = 'Có NFT giới hạn'
	return _curated_tile(story, reason)

func _spotlight_card(entry: Dictionary, top_stake: float = 0.0) -> Control:
	var story: Dictionary = entry.get('story', {})
	var rank := int(entry.get('rank', 0))
	var leader := rank == 1
	var total_stake := float(entry.get('total_staked_leaf', 0.0))
	var score := float(entry.get('effective_boost_score', 0.0))

	var card_style := UiKit.box(UiKit.WARN_BG if leader else UiKit.SURFACE, 18, UiKit.WARN_LINE if leader else UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	card_style.shadow_color = Color(0.18, 0.12, 0.06, 0.08)
	card_style.shadow_size = 8
	card_style.shadow_offset = Vector2(0, 3)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override('panel', card_style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 9)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override('separation', 9)
	box.add_child(top)
	var medal := UiKit.panel(UiKit.GOLD if leader else UiKit.PAPER_2, 999, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	medal.custom_minimum_size = Vector2(32, 32)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rank_label := UiKit.label(str(rank), 14, UiKit.CREAM if leader else UiKit.ACCENT, true)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(rank_label)
	top.add_child(medal)
	top.add_child(MobileUi.cover(story, 40, 56, 13, 8, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override('separation', 2)
	top.add_child(info)
	var title := UiKit.label(str(story.get('title', 'Tác phẩm')), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info.add_child(title)
	info.add_child(UiKit.label('%s · %.1f★' % [str(story.get('author', 'Tác giả')), float(story.get('rating', 0.0))], 7, UiKit.MUTED))
	if leader: info.add_child(UiKit.tracked('DẪN ĐẦU BẢNG STAKE', 6, UiKit.GOLD, 1))

	box.add_child(UiKit.vline(1, UiKit.WARN_LINE if leader else UiKit.LINE))
	var stake_row := HBoxContainer.new()
	stake_row.add_theme_constant_override('separation', 8)
	box.add_child(stake_row)
	var stake_col := VBoxContainer.new()
	stake_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake_col.add_theme_constant_override('separation', 0)
	stake_row.add_child(stake_col)
	stake_col.add_child(UiKit.tracked('TỔNG INK ĐANG STAKE', 6, UiKit.MUTED, 1))
	var amount_row := HBoxContainer.new()
	amount_row.add_theme_constant_override('separation', 4)
	stake_col.add_child(amount_row)
	var amount := UiKit.label(UiKit.token(total_stake), 16, UiKit.GOLD if leader else UiKit.ACCENT, true)
	amount_row.add_child(amount)
	var unit := UiKit.label('INK', 8, UiKit.MUTED, true)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	amount_row.add_child(unit)
	var score_col := VBoxContainer.new()
	score_col.add_theme_constant_override('separation', 0)
	stake_row.add_child(score_col)
	var score_caption := UiKit.tracked('BOOST SCORE', 6, UiKit.MUTED, 1)
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_col.add_child(score_caption)
	var score_label := UiKit.label(UiKit.token(score), 10, UiKit.INK_2)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_col.add_child(score_label)
	box.add_child(UiKit.progress(total_stake, maxf(top_stake, 1.0), UiKit.GOLD if leader else UiKit.ACCENT, 4))

	MobileUi.ignore_mouse(card)
	UiKit.clickable(card, func() -> void: app.show_story(str(story.get('slug', ''))))
	return card

func _advance_staking_time(days: int) -> void:
	var refunds: Array = app.story_staking.advance_days(days)
	_refresh_dynamic_explore()
	app.toast('Đã tua +%d ngày · hoàn %d vị thế, trả đủ INK gốc.' % [days, refunds.size()])

func _stake_nft_banner() -> Control:
	var banner := UiKit.panel(UiKit.PINE, 18, Color('#556657'), 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 7)
	banner.add_child(box)
	box.add_child(UiKit.tracked('ĐẶC QUYỀN NGƯỜI BẢO TRỢ', 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label('Stake tích lũy · quyền mua NFT', 15, UiKit.CREAM, true))
	var selector := OptionButton.new()
	selector.add_theme_font_size_override('font_size', 9)
	selector.add_theme_color_override('font_color', UiKit.INK)
	selector.add_theme_stylebox_override('normal', UiKit.box(UiKit.CREAM, 9, Color(0, 0, 0, 0), 0, Vector4(8, 4, 8, 4)))
	for story_id in NFT_DROP_STORY_IDS:
		var story: Dictionary = app.store.story_by_id(str(story_id))
		if story.is_empty(): continue
		selector.add_item(str(story.get('title', 'Tác phẩm')))
		selector.set_item_metadata(selector.item_count - 1, str(story_id))
		if str(story_id) == nft_target_story_id: selector.select(selector.item_count - 1)
	selector.item_selected.connect(func(index: int) -> void:
		nft_target_story_id = str(selector.get_item_metadata(index))
		_refresh_nft_banner()
	)
	box.add_child(selector)
	nft_content = VBoxContainer.new()
	nft_content.add_theme_constant_override('separation', 6)
	box.add_child(nft_content)
	_refresh_nft_banner()
	return banner

func _refresh_nft_banner() -> void:
	if not is_instance_valid(nft_content): return
	for child in nft_content.get_children(): child.queue_free()
	var story: Dictionary = app.store.story_by_id(nft_target_story_id)
	if story.is_empty(): return
	var points := _my_nft_points_for_story(nft_target_story_id)
	var active_score := _my_active_boost_for(nft_target_story_id)
	var allowlist := StoryDetailData.NFT_ALLOWLIST_POINTS
	var guaranteed := StoryDetailData.NFT_GUARANTEED_POINTS
	var next_goal := allowlist if points < allowlist else guaranteed
	var tier := 'Mốc 1 · Allowlist mua NFT' if points < allowlist else 'Mốc 2 · Suất đảm bảo + huy hiệu'
	nft_content.add_child(UiKit.label('%s · %s / %s điểm' % [tier, UiKit.token(points), UiKit.token(next_goal)], 9, UiKit.CREAM, true))
	nft_content.add_child(UiKit.progress(points, next_goal, UiKit.GOLD_BRIGHT, 6))
	nft_content.add_child(UiKit.label('NFT phiên bản giới hạn · tham chiếu 2.00 Pi / 200 INK', 8, Color(0.96, 0.92, 0.85, 0.68)))
	if active_score > 0.0:
		nft_content.add_child(UiKit.label('Đang kích hoạt: giảm 15% INK mở khóa chương · đọc sớm · huy hiệu người bảo trợ.', 8, UiKit.OK_SOFT))
	elif points >= allowlist:
		nft_content.add_child(UiKit.label('Bạn đã đạt quyền mua NFT · stake cũ vẫn được hoàn đủ 100% INK gốc.', 8, UiKit.OK_SOFT))
	else:
		nft_content.add_child(UiKit.label('Stake đủ kỳ hạn sẽ được hoàn 100% gốc khi đáo hạn; điểm không phải INK thưởng.', 8, Color(0.96, 0.92, 0.85, 0.68)))
	var action := UiKit.cream_button('Stake để tích điểm NFT', 9)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var eligibility: Dictionary = can_user_stake_story(nft_target_story_id)
	action.disabled = not bool(eligibility.get('ok', false))
	if action.disabled:
		action.text = 'Không thể stake truyện này'
		action.tooltip_text = str(eligibility.get('message', 'Không đủ điều kiện stake.'))
	action.pressed.connect(func() -> void: _open_stake_sheet(nft_target_story_id))
	nft_content.add_child(action)
	if action.disabled: nft_content.add_child(UiKit.wrap(str(eligibility.get('message', 'Không đủ điều kiện stake.')), 7, UiKit.WARN_INK))

func _my_active_boost_for(story_id: String) -> float:
	if not bool(can_user_stake_story(story_id).get('ok', false)):
		return 0.0
	var score := 0.0
	for position in app.story_staking.my_active_positions():
		if str(position.get('story_id', '')) == story_id:
			score += app.story_staking.boost_score(float(position.get('amount_leaf', 0.0)), int(position.get('duration_days', 1)))
	return score

func _my_nft_points_for_story(story_id: String) -> float:
	var seen: Dictionary = {}
	var points := 0.0
	var positions: Array = app.wallet_state.story_staking_positions.duplicate(true)
	for position in app.wallet_state.story_staking_history:
		positions.append(position)
	for position in positions:
		var id := str(position.get('id', ''))
		if id.is_empty() or seen.has(id): continue
		if str(position.get('actor_id', '')) != StoryStakingData.CURRENT_ACCOUNT or str(position.get('story_id', '')) != story_id: continue
		seen[id] = true
		points += float(position.get('nft_points_earned', app.story_staking.boost_score(float(position.get('amount_leaf', 0.0)), int(position.get('duration_days', 1)))))
	return points

func _recent_chapters_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 8)
	box.add_child(MobileUi.section('Mới cập nhật chương', 'Tất cả ›', func() -> void: app.show_search(''), 16))
	var updated := MobileUi.strip(144, 8)
	updated_stories_content = updated['box']
	_refresh_recent_chapters()
	box.add_child(updated['scroll'])
	return box

func _refresh_recent_chapters() -> void:
	if not is_instance_valid(updated_stories_content): return
	for child in updated_stories_content.get_children(): child.queue_free()
	var stories: Array = _filtered_stories()
	stories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _update_key(a) > _update_key(b))
	for index in mini(4, stories.size()):
		var story: Dictionary = stories[index]
		var price := _effective_chapter_price(story)
		var new_chapters := maxi(1, int(story.get('new_chapters_count', 1)))
		var meta := '%s · +%d chương · %s INK (≈ %.2f Pi)' % [str(story.get('updated', 'Mới cập nhật')), new_chapters, UiKit.token(price), price / WalletTypes.RATE_INK_PER_PI]
		updated_stories_content.add_child(_curated_tile(story, meta))
	if stories.is_empty(): updated_stories_content.add_child(_empty_filtered('Không có cập nhật phù hợp với bộ lọc.'))

func _curated_tile(story: Dictionary, subtitle: String) -> Control:
	var tile := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	tile.custom_minimum_size = Vector2(226, 126)
	var row := HBoxContainer.new()
	row.add_theme_constant_override('separation', 8)
	tile.add_child(row)
	row.add_child(MobileUi.cover(story, 66, 96, 15, 9, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override('separation', 3)
	var title := UiKit.wrap(str(story.get('title', 'Tác phẩm')), 9, UiKit.INK, true)
	title.max_lines_visible = 2
	info.add_child(title)
	var meta := UiKit.wrap(subtitle, 7, UiKit.MUTED)
	meta.max_lines_visible = 3
	info.add_child(meta)
	var open := UiKit.ghost_button('Đọc nhanh ›', 8)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var slug := str(story.get('slug', ''))
	open.pressed.connect(func() -> void: app.show_story(slug))
	info.add_child(open)
	row.add_child(info)
	MobileUi.press(tile, func() -> void: app.show_story(slug))
	return tile

func _has_verified_translation(story_id: String) -> bool:
	for language in app.store.translator_languages_for_story(story_id):
		if str(language.get('code', '')) != 'vi' and str(language.get('status', '')) == 'Đã xuất bản': return true
	return false

func _update_key(story: Dictionary) -> int:
	var parts := str(story.get('updated', '0/0')).split('/')
	if parts.size() < 2: return 0
	return int(parts[1]) * 100 + int(parts[0])

func _pass_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Story Pass đang chạy", "Tất cả", func() -> void:
		app.library_segment = "passes"
		app.go_tab("library")
	))
	box.add_child(UiKit.label("Đọc chương mới để nhận READ mỗi ngày.", 11, UiKit.MUTED))

	var strip := MobileUi.strip(178, 12)
	var cards: HBoxContainer = strip["box"]
	for story in app.store.stories:
		if not app.store.earn_campaign(story).is_empty():
			cards.add_child(_pass_card(story))
	box.add_child(strip["scroll"])
	return box


func _pass_card(story: Dictionary) -> Control:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(232, 174)
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(0, 0, 0, 0)))

	var tint := TextureRect.new()
	tint.texture = MobileUi.gradient(Color("#28382f"), UiKit.PINE)
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.stretch_mode = TextureRect.STRETCH_SCALE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tint)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UiKit.tracked("STORY PASS", 7, UiKit.GOLD_BRIGHT, 2))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fill)
	top.add_child(UiKit.label("◈", 11, UiKit.GOLD_BRIGHT))
	col.add_child(top)

	var title := UiKit.label(str(story.get("title", "")), 16, UiKit.CREAM, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	col.add_child(UiKit.label(str(story.get("author", "")), 9, Color(0.96, 0.92, 0.85, 0.58)))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	var rate := HBoxContainer.new()
	rate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rate.add_theme_constant_override("separation", 4)
	rate.add_child(UiKit.label("◈ %d READ" % app.store.earn_rate(story), 13, UiKit.GOLD_BRIGHT))
	rate.add_child(UiKit.label("/ chương", 9, Color(0.96, 0.92, 0.85, 0.5)))
	col.add_child(rate)

	var earned: int = app.store.earned_today(str(story.get("id", "")))
	var cap := maxi(1, app.store.earn_cap(story))
	col.add_child(UiKit.progress(earned, cap, UiKit.GOLD_BRIGHT, 4))

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 6)
	var today := UiKit.label("Hôm nay %d/%d" % [earned, cap], 8, Color(0.96, 0.92, 0.85, 0.55))
	today.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(today)
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(fill2)
	var slug := str(story.get("slug", ""))
	var go := UiKit.cream_button("Đọc", 10)
	go.custom_minimum_size = Vector2(60, 28)
	go.pressed.connect(func() -> void: app.show_story(slug))
	footer.add_child(go)
	col.add_child(footer)

	MobileUi.press(card, func() -> void: app.show_story(slug))
	return card


func _authors() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Tác giả nổi bật"))
	var strip := MobileUi.strip(138, 10)
	featured_authors_content = strip["box"]
	_refresh_featured_authors()
	box.add_child(strip["scroll"])
	return box

func _refresh_featured_authors() -> void:
	if not is_instance_valid(featured_authors_content): return
	for child in featured_authors_content.get_children(): child.queue_free()
	var matching_stories: Array = _filtered_stories()
	for author in app.store.authors():
		var author_name := str(author.get('name', ''))
		var author_stories: Array = []
		for story in matching_stories:
			if str(story.get('author', '')) == author_name: author_stories.append(story)
		if author_stories.is_empty(): continue
		var entry: Dictionary = author.duplicate(true)
		entry['filtered_stories'] = author_stories
		entry['stories'] = author_stories.size()
		var staked := 0.0
		for story in author_stories:
			staked += float(app.story_staking.ranking_for(str(story.get('id', ''))).get('community_staked_leaf', 0.0))
		entry['community_staked_leaf'] = staked
		entry['featured_story'] = author_stories[0]
		featured_authors_content.add_child(_author_card(entry))
	if featured_authors_content.get_child_count() == 0:
		featured_authors_content.add_child(_empty_filtered('Chưa có tác giả phù hợp với bộ lọc.'))


func _author_card(author: Dictionary) -> Control:
	var author_name := str(author.get("name", ""))
	var card := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(12, 12, 12, 12))
	card.custom_minimum_size = Vector2(168, 164)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(MobileUi.avatar(author_name, Color.from_string(str(author.get("color", "#4b4a63")), UiKit.LINE_STRONG), 38, 13))
	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_col.add_theme_constant_override("separation", 0)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 3)
	name_row.add_child(UiKit.label(author_name, 12, UiKit.INK, true))
	if bool(author.get("verified", false)):
		name_row.add_child(UiKit.label("✓", 9, UiKit.ACCENT))
	name_col.add_child(name_row)
	name_col.add_child(UiKit.label(str(author.get("handle", "")), 8, UiKit.MUTED))
	head.add_child(name_col)
	col.add_child(head)

	col.add_child(UiKit.label("%d truyện · %s INK được stake" % [int(author.get('stories', 0)), UiKit.token(float(author.get('community_staked_leaf', 0.0)))], 7, UiKit.ACCENT))
	col.add_child(UiKit.label("%s người theo dõi · %s lượt đọc" % [MobileUi.followers(int(author.get("followers", 0))), MobileUi.compact(int(author.get('reads', 0)))], 7, UiKit.MUTED))
	var bio := UiKit.label(str(author.get("bio", "")), 9, UiKit.INK_2)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.max_lines_visible = 2
	bio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(bio)

	var following: bool = app.store.is_following(author_name)
	var follow := UiKit.chip("Đang theo dõi" if following else "Theo dõi", following, 9)
	follow.custom_minimum_size = Vector2(0, 24)
	follow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	follow.pressed.connect(func() -> void:
		var now: bool = app.store.toggle_follow(author_name)
		follow.text = "Đang theo dõi" if now else "Theo dõi"
		UiKit.set_chip_state(follow, now)
		app.toast(("Đã theo dõi %s" if now else "Đã bỏ theo dõi %s") % author_name)
	)
	col.add_child(follow)
	var representative: Dictionary = author.get('featured_story', {})
	if not representative.is_empty():
		var story_slug := str(representative.get('slug', ''))
		var open_story := UiKit.ghost_button('Đọc: %s' % str(representative.get('title', 'Tác phẩm')), 7)
		open_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_story.pressed.connect(func() -> void: app.show_story(story_slug))
		col.add_child(open_story)
	MobileUi.press(name_row, func() -> void: app.show_search(author_name))
	return card


func _updates() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(MobileUi.section("Mới cập nhật", "Tất cả", func() -> void: app.show_search("")))

	var panel := UiKit.panel(UiKit.SURFACE, 18, UiKit.LINE, 1, Vector4(6, 6, 6, 6))
	recently_updated_content = VBoxContainer.new()
	recently_updated_content.add_theme_constant_override("separation", 0)
	panel.add_child(recently_updated_content)
	_refresh_recently_updated()
	box.add_child(panel)
	return box

func _refresh_recently_updated() -> void:
	if not is_instance_valid(recently_updated_content): return
	for child in recently_updated_content.get_children(): child.queue_free()
	var stories: Array = _filtered_stories()
	stories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _update_key(a) > _update_key(b))
	for index in mini(4, stories.size()):
		if index > 0:
			var separator := UiKit.vline(1, UiKit.LINE)
			var separator_pad := MarginContainer.new()
			separator_pad.add_theme_constant_override('margin_left', 10)
			separator_pad.add_theme_constant_override('margin_right', 10)
			separator_pad.add_child(separator)
			recently_updated_content.add_child(separator_pad)
		recently_updated_content.add_child(_update_row(stories[index]))
	if stories.is_empty(): recently_updated_content.add_child(_empty_filtered('Không có chương mới phù hợp với bộ lọc.'))


func _update_row(story: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 72)
	row.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	pad.add_child(row)

	row.add_child(MobileUi.cover(story, 34, 46, 12, 8, false))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 1)
	var title := UiKit.label(str(story.get("title", "")), 12, UiKit.INK, true)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title)
	var story_id := str(story.get('id', ''))
	var new_chapters := maxi(1, int(story.get('new_chapters_count', 1)))
	var price := _effective_chapter_price(story)
	info.add_child(UiKit.label('%s · +%d chương · %s INK (≈ %.2f Pi)' % [str(story.get('author', '')), new_chapters, UiKit.token(price), price / WalletTypes.RATE_INK_PER_PI], 7, UiKit.MUTED))
	row.add_child(info)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 1)
	if not app.store.earn_campaign(story).is_empty():
		var earn := UiKit.label("+%d ◈" % app.store.earn_rate(story), 9, UiKit.GOLD)
		earn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(earn)
	var date := UiKit.label(str(story.get("updated", "")), 8, UiKit.MUTED)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(date)
	row.add_child(right)

	var slug := str(story.get("slug", ""))
	MobileUi.ignore_mouse(row)
	MobileUi.press(pad, func() -> void: app.show_story(slug))
	return pad


func _for_you() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiKit.label("Dành cho bạn", 19, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	count_label = UiKit.label("", 9, UiKit.MUTED)
	head.add_child(count_label)
	box.add_child(head)

	grid = GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 17)
	box.add_child(grid)
	_refresh_grid()
	return box


func _open_stake_sheet(story_id: String, initial_amount: float = 100.0, initial_days: int = 7) -> void:
	var eligibility: Dictionary = can_user_stake_story(story_id)
	if not bool(eligibility.get('ok', false)):
		app.toast(str(eligibility.get('message', 'Không đủ điều kiện stake.')))
		return
	var ranking: Dictionary = app.story_staking.ranking_for(story_id)
	var story: Dictionary = ranking.get('story', {})
	if story.is_empty(): return
	var sheet: Dictionary = app.open_sheet('Stake INK vào truyện', 700.0)
	var box: VBoxContainer = sheet['box']
	var footer: VBoxContainer = sheet['footer']
	box.add_child(UiKit.label(str(story.get('title', 'Tác phẩm')), 15, UiKit.INK, true))
	box.add_child(UiKit.wrap('Hạng #%d · %s INK đang stake · Cộng đồng %s / Tác giả %s INK' % [_rank_for(story_id), UiKit.token(float(ranking.get('total_staked_leaf', 0.0))), UiKit.token(float(ranking.get('community_staked_leaf', 0.0))), UiKit.token(float(ranking.get('author_staked_leaf', 0.0)))], 8, UiKit.MUTED))
	var amount_input: LineEdit
	var duration_input: LineEdit
	var score_label: Label
	var rank_label: Label
	var date_label: Label
	var confirm: Button
	box.add_child(UiKit.badge('Độc giả ủng hộ', UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(UiKit.label('Số INK stake', 9, UiKit.MUTED))
	amount_input = _explore_line_edit(str(initial_amount))
	box.add_child(amount_input)
	var amount_chips := HFlowContainer.new()
	for preset in [50, 100, 250, 500]:
		var preset_value := float(preset)
		var chip := UiKit.chip('%d INK' % preset, false, 8)
		chip.pressed.connect(func() -> void:
			amount_input.text = str(int(preset_value))
			_refresh_stake_quote(story_id, amount_input, duration_input, score_label, rank_label, date_label, confirm)
		)
		amount_chips.add_child(chip)
	box.add_child(amount_chips)
	var amount_note := UiKit.label('', 8, UiKit.MUTED)
	box.add_child(amount_note)
	box.add_child(UiKit.label('Kỳ hạn · 1–90 ngày', 9, UiKit.MUTED))
	duration_input = _explore_line_edit(str(initial_days))
	box.add_child(duration_input)
	var duration_chips := HFlowContainer.new()
	for days in [3, 7, 14, 30]:
		var preset_days := int(days)
		var chip := UiKit.chip('%d ngày · %.1fx' % [preset_days, app.story_staking.duration_multiplier(preset_days)], false, 8)
		chip.pressed.connect(func() -> void:
			duration_input.text = str(preset_days)
			_refresh_stake_quote(story_id, amount_input, duration_input, score_label, rank_label, date_label, confirm)
		)
		duration_chips.add_child(chip)
	box.add_child(duration_chips)
	var summary := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var summary_box := VBoxContainer.new()
	score_label = UiKit.label('', 9, UiKit.ACCENT, true)
	rank_label = UiKit.label('', 9, UiKit.INK_2)
	date_label = UiKit.label('', 8, UiKit.MUTED)
	for label in [score_label, rank_label, date_label, UiKit.label('Tự động hoàn lại 100% INK gốc khi đáo hạn · không lãi, không thưởng ảo.', 8, UiKit.OK)]: summary_box.add_child(label)
	summary.add_child(summary_box)
	box.add_child(summary)
	var swap_button := UiKit.ghost_button('Đổi Pi → INK theo số đang thiếu', 8)
	swap_button.pressed.connect(func() -> void:
		var missing := maxf(0.0, WalletTypes.parse_amount(amount_input.text) - app.wallet_state.available_leaf)
		if missing <= 0.0:
			app.toast('Số dư INK hiện đã đủ.')
			return
		var result: Dictionary = app.wallet_state.swap('pi_to_leaf', missing / WalletTypes.RATE_INK_PER_PI)
		app.toast(str(result.get('message', 'Không đổi được Pi.')))
		if bool(result.get('ok', false)):
			_refresh_stake_quote(story_id, amount_input, duration_input, score_label, rank_label, date_label, confirm)
	)
	box.add_child(swap_button)
	confirm = UiKit.button('Xác nhận stake', true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var duration := int(round(WalletTypes.parse_amount(duration_input.text)))
		var result: Dictionary = app.story_staking.create_stake(story_id, amount, duration, 'reader', str(app.store.creator_author), current_user_id)
		if not bool(result.get('ok', false)):
			app.toast(str(result.get('message', 'Không tạo được vị thế stake.')))
			return
		app._close_sheets()
		app.toast('Đã stake %s INK · tự hoàn 100%% sau %d ngày.' % [UiKit.token(amount), duration])
		_refresh_dynamic_explore()
	)
	footer.add_child(confirm)
	var refresh_quote := func(_value: String = '') -> void: _refresh_stake_quote(story_id, amount_input, duration_input, score_label, rank_label, date_label, confirm)
	amount_input.text_changed.connect(refresh_quote)
	duration_input.text_changed.connect(refresh_quote)
	_refresh_stake_quote(story_id, amount_input, duration_input, score_label, rank_label, date_label, confirm)
	amount_note.text = '≈ %.2f Pi · quy đổi tham chiếu 100 INK = 1 Pi' % (initial_amount / WalletTypes.RATE_INK_PER_PI)
	amount_input.text_changed.connect(func(value: String) -> void: amount_note.text = '≈ %.2f Pi · quy đổi tham chiếu 100 INK = 1 Pi' % (WalletTypes.parse_amount(value) / WalletTypes.RATE_INK_PER_PI))

func _refresh_stake_quote(story_id: String, amount_input: LineEdit, duration_input: LineEdit, score_label: Label, rank_label: Label, date_label: Label, confirm: Button) -> void:
	var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
	var days := int(round(WalletTypes.parse_amount(duration_input.text)))
	var valid: bool = amount > 0.0 and days >= 1 and days <= 90
	var multiplier: float = app.story_staking.duration_multiplier(clampi(days, 1, 90))
	var addition: float = app.story_staking.boost_score(amount, days)
	score_label.text = 'Hệ số %.1fx · Boost Score +%.1f · điểm NFT sau stake %.1f' % [multiplier, addition, _my_nft_points_for_story(story_id) + addition]
	rank_label.text = 'Thứ hạng dự kiến: #%d' % app.story_staking.projected_rank(story_id, amount, clampi(days, 1, 90), 'reader')
	date_label.text = 'Tự động hoàn %s · nhận lại %s INK' % [app.story_staking.time_label(app.story_staking.simulated_now + clampi(days, 1, 90) * 86400), UiKit.token(amount)]
	confirm.disabled = not valid or amount > app.wallet_state.available_leaf
	if amount > app.wallet_state.available_leaf: confirm.tooltip_text = 'INK khả dụng không đủ; hãy đổi Pi → INK hoặc giảm số stake.'
	elif not valid: confirm.tooltip_text = 'Nhập số INK và kỳ hạn từ 1 đến 90 ngày.'
	else: confirm.tooltip_text = ''

func _explore_line_edit(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.add_theme_font_override('font', UiKit.ui_font())
	input.add_theme_font_size_override('font_size', 11)
	input.add_theme_color_override('font_color', UiKit.INK)
	input.add_theme_stylebox_override('normal', UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 7, 10, 7)))
	return input

func _rank_for(story_id: String) -> int:
	return int(app.story_staking.ranking_for(story_id).get('rank', app.story_staking.projected_rank(story_id, 0.0, 1, 'reader')))

func _open_unlock_for_story(story: Dictionary) -> void:
	var story_id := str(story.get('id', ''))
	var chapter: Dictionary = {}
	for item in app.store.chapters_of(story_id):
		if int(item.get('price', 0)) > 0 and not app.store.is_unlocked(str(item.get('id', ''))):
			chapter = item
			break
	if chapter.is_empty():
		app.show_story(str(story.get('slug', '')))
		return
	var price := _effective_chapter_price(story)
	var sheet: Dictionary = app.open_sheet('Mở khóa chương bằng INK', 500.0)
	var box: VBoxContainer = sheet['box']
	var footer: VBoxContainer = sheet['footer']
	box.add_child(UiKit.label(str(story.get('title', 'Tác phẩm')), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap('Chương %d · %s' % [int(chapter.get('index', 0)), str(chapter.get('title', 'Chương mới'))], 9, UiKit.MUTED))
	box.add_child(UiKit.label('%s INK · ≈ %.2f Pi' % [UiKit.token(price), price / WalletTypes.RATE_INK_PER_PI], 20, UiKit.ACCENT, true))
	if _my_active_boost_for(story_id) > 0.0:
		box.add_child(UiKit.label('Đã áp ưu đãi người stake 15%% · giá gốc %s INK.' % UiKit.token(_story_leaf_price(story)), 8, UiKit.OK))
	var balance := UiKit.label('Khả dụng: %s INK · %.2f Pi' % [UiKit.token(app.wallet_state.available_leaf), app.wallet_state.pi_balance], 9, UiKit.MUTED)
	box.add_child(balance)
	var confirm := UiKit.button('Xác nhận mở khóa', true, 10)
	confirm.disabled = app.wallet_state.available_leaf < price
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = app.wallet_state.unlock_chapter_leaf(chapter, price)
		if not bool(result.get('ok', false)):
			app.toast(str(result.get('message', 'Không thể mở khóa chương.')))
			return
		app._close_sheets()
		app.toast(str(result.get('message', 'Đã mở khóa chương.')))
		app.show_reader(str(story.get('slug', '')), int(chapter.get('index', 1)))
	)
	footer.add_child(confirm)
	if app.wallet_state.available_leaf < price:
		var shortage: float = price - app.wallet_state.available_leaf
		var swap := UiKit.ghost_button('Đổi %.2f Pi → %s INK' % [shortage / WalletTypes.RATE_INK_PER_PI, UiKit.token(shortage)], 9)
		swap.pressed.connect(func() -> void:
			var result: Dictionary = app.wallet_state.swap('pi_to_leaf', shortage / WalletTypes.RATE_INK_PER_PI)
			if bool(result.get('ok', false)):
				balance.text = 'Khả dụng: %s INK · %.2f Pi' % [UiKit.token(app.wallet_state.available_leaf), app.wallet_state.pi_balance]
				confirm.disabled = app.wallet_state.available_leaf < price
			app.toast(str(result.get('message', 'Không đổi được Pi.')))
		)
		box.add_child(swap)

func _story_leaf_price(story: Dictionary) -> float:
	var price := float(story.get('default_chapter_price_leaf', 0.0))
	if price <= 0.0 and int(story.get('price', 0)) > 0: price = 10.0
	return price

func _effective_chapter_price(story: Dictionary) -> float:
	var price := _story_leaf_price(story)
	if _my_active_boost_for(str(story.get('id', ''))) > 0.0: price = snappedf(price * 0.85, 0.01)
	return price

func _refresh_dynamic_explore() -> void:
	_refresh_wallet_quick_bar()
	_refresh_spotlight_cards()
	_refresh_new_stories()
	_refresh_recent_chapters()
	_refresh_featured_authors()
	_refresh_random_discovery()

func _refresh_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	var shown := 0
	for story in _sorted_stories():
		if not _story_matches_filters(story): continue
		grid.add_child(_story_card(story))
		shown += 1
	if count_label:
		var bits: Array = []
		if not active_genre.is_empty():
			bits.append(active_genre)
		if not query.is_empty():
			bits.append("“%s”" % query)
		if bits.is_empty():
			bits.append("Tất cả")
		count_label.text = "%d truyện · %s" % [shown, " · ".join(PackedStringArray(bits))]
	if shown == 0:
		var empty := UiKit.label("Không có truyện nào khớp. Thử từ khoá khác nhé.", 10, UiKit.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(empty)


func _genre_for_category(category: String) -> String:
	match category:
		'Tiên hiệp / Huyền huyễn', 'Light Novel / Fantasy': return 'Kỳ ảo'
		'Đô thị', 'Trinh thám': return 'Trinh thám'
		'Ngôn tình': return 'Lãng mạn'
		'Đời thường': return 'Đời thường'
	return category

func _story_matches_filters(story: Dictionary) -> bool:
	if not _matches_extra_filters(story):
		return false
	if not active_genre.is_empty():
		var values: Array = [str(story.get('genre', ''))]
		for tag in story.get('tags', []): values.append(str(tag))
		var found := false
		for value in values:
			if str(value).to_lower().contains(active_genre.to_lower()):
				found = true
				break
		if not found:
			return false
	if not query.is_empty() and not _matches(story, query):
		return false
	return true

func _filtered_stories() -> Array:
	var result: Array = []
	for story in app.store.stories:
		if _story_matches_filters(story): result.append(story)
	return result

func _filtered_rankings() -> Array:
	var result: Array = []
	for entry in app.story_staking.rankings():
		if _story_matches_filters(entry.get('story', {})):
			result.append(entry)
	for index in result.size(): result[index]['rank'] = index + 1
	return result

func _empty_filtered(message: String) -> Control:
	var panel := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override('separation', 5)
	panel.add_child(box)
	box.add_child(UiKit.wrap(message, 8, UiKit.MUTED))
	var clear := UiKit.ghost_button('Xóa bộ lọc', 8)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	clear.pressed.connect(_clear_explore_filters)
	box.add_child(clear)
	return panel

func _clear_explore_filters() -> void:
	active_genre = ''
	language_filter = 'all'
	filter_free = false
	filter_verified_translation = false
	filter_nft = false
	query = ''
	sort_mode = 'stake_boost'
	if is_instance_valid(language_picker): language_picker.select(0)
	if is_instance_valid(sort_picker): sort_picker.select(0)
	if is_instance_valid(search_input): search_input.clear()
	for chip in category_filter_buttons: UiKit.set_chip_state(chip, false)
	for chip in quick_filter_buttons: UiKit.set_chip_state(chip, false)
	_rebuild_genres()
	_refresh_dynamic_explore()

func _matches_extra_filters(story: Dictionary) -> bool:
	var story_id := str(story.get('id', ''))
	if filter_free and int(story.get('free_count', 0)) <= 0: return false
	if filter_verified_translation and not _has_verified_translation(story_id): return false
	if filter_nft and story_id not in NFT_DROP_STORY_IDS: return false
	if language_filter == 'original': return str(story.get('source_language', 'vi')) == 'vi'
	if language_filter == 'vi': return str(story.get('source_language', 'vi')) == 'vi' or _story_has_language(story_id, 'vi')
	if language_filter == 'en': return _story_has_language(story_id, 'en')
	return true

func _story_has_language(story_id: String, code: String) -> bool:
	for language in app.store.translator_languages_for_story(story_id):
		if str(language.get('code', '')) == code and str(language.get('status', '')) == 'Đã xuất bản': return true
	return false

func _sorted_stories() -> Array:
	var stories: Array = app.store.stories.duplicate()
	stories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _story_sort_value(a) > _story_sort_value(b)
	)
	return stories

func _story_sort_value(story: Dictionary) -> float:
	match sort_mode:
		'most_unlocked': return float(_story_unlock_count(str(story.get('id', ''))))
		'latest_update': return float(_update_key(story))
		'top_rated': return float(story.get('rating', 0.0))
		_: return float(app.story_staking.ranking_for(str(story.get('id', ''))).get('effective_boost_score', 0.0))

func _story_unlock_count(story_id: String) -> int:
	return int(MOCK_UNLOCK_COUNTS.get(story_id, 0))

func _language_search_text(story: Dictionary) -> String:
	var names := []
	for language in app.store.translator_languages_for_story(str(story.get('id', ''))): names.append(str(language.get('name', '')))
	return ' '.join(PackedStringArray(names))

func _matches(story: Dictionary, text: String) -> bool:
	if _language_search_text(story).to_lower().contains(text.to_lower()): return true
	var needle := text.to_lower()
	var haystack := "%s %s %s %s %s" % [str(story.get("title", "")), str(story.get("author", "")), str(story.get("genre", "")), str(story.get("synopsis", "")), _story_language_labels(str(story.get('id', '')))]
	for tag in story.get("tags", []):
		haystack += " " + str(tag)
	return haystack.to_lower().contains(needle)


func _add_story_actions(card: VBoxContainer, story: Dictionary) -> void:
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override('separation', 5)
	var story_id := str(story.get('id', ''))
	var stake := UiKit.button('Stake', true, 9)
	stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake.custom_minimum_size = Vector2(0, 31)
	var eligibility: Dictionary = can_user_stake_story(story_id)
	stake.disabled = not bool(eligibility.get('ok', false))
	if stake.disabled:
		stake.text = 'Không thể stake'
		stake.tooltip_text = str(eligibility.get('message', 'Không đủ điều kiện stake.'))
	stake.pressed.connect(func() -> void: _open_stake_sheet(story_id))
	actions.add_child(stake)
	if stake.disabled: card.add_child(UiKit.wrap(str(eligibility.get('message', 'Không đủ điều kiện stake.')), 7, UiKit.WARN_INK))
	var read := UiKit.button('Đọc / mở khóa', false, 8)
	read.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	read.custom_minimum_size = Vector2(0, 31)
	read.pressed.connect(func() -> void: _open_unlock_for_story(story))
	actions.add_child(read)
	card.add_child(actions)

func _story_language_labels(story_id: String) -> String:
	var labels: Array = []
	for language in app.store.translator_languages_for_story(story_id):
		var code := str(language.get('code', ''))
		var name := str(language.get('name', code.to_upper()))
		if code == 'vi': labels.append('Bản gốc · Tiếng Việt')
		elif code == 'en': labels.append('Bản dịch Tiếng Anh')
		else: labels.append('Bản dịch %s' % name)
	return ' · '.join(PackedStringArray(labels))

func _story_card(story: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 5)
	var cover := MobileUi.cover(story, 144, 216, 36, 12, true)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.custom_minimum_size = Vector2(144, 216)
	card.add_child(cover)
	var title := UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	card.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 5)
	var author := UiKit.label(str(story.get("author", "")), 9, UiKit.MUTED)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(author)
	if not app.store.earn_campaign(story).is_empty():
		meta.add_child(UiKit.label("◈", 9, UiKit.GOLD))
	card.add_child(meta)
	var story_id := str(story.get('id', ''))
	var chapter_count: int = app.store.chapters_of(story_id).size()
	var price := _story_leaf_price(story)
	var price_label := 'Miễn phí · %d chương' % chapter_count if price <= 0.0 else '%s INK · ≈ %.2f Pi / chương' % [UiKit.token(_effective_chapter_price(story)), _effective_chapter_price(story) / WalletTypes.RATE_INK_PER_PI]
	card.add_child(UiKit.label(price_label, 8, UiKit.ACCENT, true))
	card.add_child(UiKit.label(_story_language_labels(story_id), 7, UiKit.MUTED))
	var ranking: Dictionary = app.story_staking.ranking_for(story_id)
	card.add_child(UiKit.label('%d lượt mở khóa · %.1f★' % [_story_unlock_count(story_id), float(story.get('rating', 0.0))], 7, UiKit.MUTED))
	card.add_child(UiKit.label('%s INK đang stake · %s Boost Score' % [UiKit.token(float(ranking.get('total_staked_leaf', 0.0))), UiKit.token(float(ranking.get('effective_boost_score', 0.0)))], 7, UiKit.MUTED))
	var slug := str(story.get("slug", ""))
	MobileUi.ignore_mouse(card)
	_add_story_actions(card, story)
	MobileUi.press(card, func() -> void: app.show_story(slug))
	return card
