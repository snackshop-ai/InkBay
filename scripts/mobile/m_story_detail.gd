class_name MStoryDetailView
extends Control

var app: Control
var slug := ""
var story: Dictionary = {}
var edition_code := "vi"
var detail_engine := StoryDetailEngine.new()

func build(p_app: Control, p_slug: String, p_edition_code: String = "vi") -> void:
	app = p_app
	slug = p_slug
	story = app.store.story_by_slug(slug)
	edition_code = p_edition_code
	detail_engine.initialize(app.store, app.wallet_state, app.story_staking)
	if story.is_empty():
		add_child(UiKit.label("Không tìm thấy truyện.", 15, UiKit.MUTED))
		return
	var edition := detail_engine.edition_by_code(_story_id(), edition_code)
	edition_code = str(edition.get("code", "vi"))
	_render()

func _render() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var back := UiKit.ghost_button("‹  Quay lại", 11)
	back.custom_minimum_size = Vector2(0, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.back_to_tab())
	column.add_child(back)
	for section in [_build_header(), _build_edition_switcher(), _build_actions(), _build_nft_stake_card(), _build_translations(), _build_chapters(), _build_report()]:
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(section)

func _build_header() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var cover := MobileUi.cover(story, 100, 150, 22, 10, true)
	cover.custom_minimum_size = Vector2(100, 150)
	row.add_child(cover)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	var badges := HFlowContainer.new()
	badges.add_theme_constant_override("h_separation", 5)
	badges.add_theme_constant_override("v_separation", 5)
	badges.add_child(UiKit.badge(str(story.get("genre", "Truyện chữ")), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	badges.add_child(UiKit.badge(_publication_label(), UiKit.OK, UiKit.OK_SOFT))
	var source_chapters: Array = app.store.chapters_of(_story_id())
	var free_count := 0
	for chapter in source_chapters:
		if int(chapter.get("price", 0)) <= 0: free_count += 1
	badges.add_child(UiKit.badge("%d chương miễn phí" % free_count, UiKit.OK, UiKit.OK_SOFT))
	if StoryDetailData.has_nft_drop(_story_id()):
		badges.add_child(UiKit.badge("NFT giới hạn", UiKit.GOLD, UiKit.WARN_BG))
	info.add_child(badges)
	var title := UiKit.label(str(story.get("title", "")), 21, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	var author_row := HBoxContainer.new()
	author_row.add_theme_constant_override("separation", 6)
	var profile: Dictionary = app.store.author_profile(str(story.get("author", "")))
	author_row.add_child(UiKit.label(str(story.get("author", "Tác giả")), 10, UiKit.INK_2))
	if bool(profile.get("verified", false)):
		author_row.add_child(MobileUi.verified_badge("XÁC THỰC", 6))
	info.add_child(author_row)
	var edition := detail_engine.edition_by_code(_story_id(), edition_code)
	var chapters: Array = edition.get("chapters", [])
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 16)
	for pair in [[str(chapters.size()), "chương"], [_compact(int(story.get("reads", 0))), "lượt đọc"], ["%.1f ★" % float(story.get("rating", 0.0)), "đánh giá"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 12, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 8, UiKit.MUTED))
		stats.add_child(item)
	info.add_child(stats)
	var nft := detail_engine.owned_nft(_story_id())
	if not nft.is_empty():
		info.add_child(UiKit.badge("NFT ĐÃ SỞ HỮU · %s" % str(nft.get("serial", "")), UiKit.GOLD, UiKit.WARN_BG))
	var synopsis := UiKit.wrap(str(story.get("synopsis", "")), 10, UiKit.INK_2)
	synopsis.max_lines_visible = 4
	box.add_child(synopsis)
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 5)
	tags.add_theme_constant_override("v_separation", 5)
	for tag in story.get("tags", []): tags.add_child(UiKit.badge("#" + str(tag), UiKit.MUTED, UiKit.PAPER_2))
	box.add_child(tags)
	return box

func _publication_label() -> String:
	var status := str(story.get("status", ""))
	if status.to_lower() in ["complete", "completed", "hoàn thành", "hoan thanh"]:
		return "Hoàn thành"
	return "Đang ra"

func _build_edition_switcher() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	column.add_child(UiKit.label("Phiên bản đọc", 10, UiKit.INK, true))
	var choices := HFlowContainer.new()
	choices.add_theme_constant_override("h_separation", 5)
	choices.add_theme_constant_override("v_separation", 5)
	for edition in detail_engine.editions_for_story(_story_id()):
		var code := str(edition.get("code", "vi"))
		var label := "%s · %s · %d ch." % [str(edition.get("language_label", "")), str(edition.get("status_label", "")), (edition.get("chapters", []) as Array).size()]
		var chip := UiKit.chip(label, code == edition_code, 8)
		chip.pressed.connect(func() -> void: _select_edition(code))
		choices.add_child(chip)
	column.add_child(choices)
	var current := detail_engine.edition_by_code(_story_id(), edition_code)
	if not bool(current.get("is_original", false)):
		column.add_child(UiKit.label("Bản dịch bởi %s" % str(current.get("translator", "Cộng tác viên")), 8, UiKit.MUTED))
	return card

func _select_edition(code: String) -> void:
	var edition := detail_engine.edition_by_code(_story_id(), code)
	var progress: Dictionary = app.store.progress_of(_story_id())
	var chapters: Array = edition.get("chapters", [])
	if not progress.is_empty() and int(progress.get("chapter", 1)) > chapters.size() and not chapters.is_empty():
		app.toast("Bản dịch mới có %d chương · đã đưa vị trí đọc về chương %d." % [chapters.size(), chapters.size()])
	app.show_story(slug, code)

func _build_actions() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	var edition := detail_engine.edition_by_code(_story_id(), edition_code)
	var chapters: Array = edition.get("chapters", [])
	var next_index := detail_engine.next_chapter_index(_story_id(), edition)
	var next_chapter: Dictionary = {}
	if next_index > 0:
		next_chapter = chapters[next_index - 1]
	var progress: Dictionary = app.store.progress_of(_story_id())
	var access := detail_engine.chapter_access(story, next_chapter) if not next_chapter.is_empty() else "done"
	var action_text := "Đã đọc hết bản hiện tại"
	if not next_chapter.is_empty():
		if access == "locked":
			action_text = "Mở khóa chương %d · %d INK" % [next_index, detail_engine.effective_chapter_price(story, next_chapter)]
		elif progress.is_empty():
			action_text = "Bắt đầu đọc chương %d" % next_index
		else:
			action_text = "Đọc tiếp chương %d" % next_index
	var primary := UiKit.button(action_text, true, 11)
	primary.custom_minimum_size = Vector2(0, 40)
	primary.disabled = next_chapter.is_empty()
	primary.pressed.connect(func() -> void: _read_or_unlock(next_chapter))
	column.add_child(primary)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var save := UiKit.button("Đã lưu" if app.store.is_saved(_story_id()) else "Lưu truyện", false, 9)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func() -> void:
		var now_saved: bool = app.store.toggle_save(_story_id())
		app.toast("Đã lưu vào Tủ sách" if now_saved else "Đã bỏ lưu truyện")
		app.show_story(slug, edition_code)
	)
	row.add_child(save)
	var eligibility: Dictionary = detail_engine.stake_eligibility(_story_id())
	var stake := UiKit.button("Stake INK", true, 9)
	stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake.disabled = not bool(eligibility.get("ok", false))
	if stake.disabled:
		stake.text = "Stake"
		stake.tooltip_text = str(eligibility.get("message", "Không đủ điều kiện stake."))
	else:
		stake.pressed.connect(_open_stake_sheet)
	row.add_child(stake)
	column.add_child(row)
	if stake.disabled:
		column.add_child(UiKit.wrap(str(eligibility.get("message", "Không đủ điều kiện stake.")), 8, UiKit.WARN_INK))
	return column

func _read_or_unlock(chapter: Dictionary) -> void:
	if chapter.is_empty(): return
	if detail_engine.chapter_access(story, chapter) == "locked":
		_open_unlock_sheet(chapter)
	else:
		app.show_reader(slug, int(chapter.get("index", 1)), false, edition_code)

func _build_nft_stake_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 15, Color("#526658"), 1, Vector4(12, 10, 12, 10))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	column.add_child(UiKit.tracked("NGƯỜI BẢO TRỢ · NFT", 7, UiKit.GOLD_BRIGHT, 1))
	var nft := detail_engine.owned_nft(_story_id())
	if not nft.is_empty():
		column.add_child(UiKit.label("Bạn đang sở hữu %s · %s" % [str(nft.get("name", "NFT truyện")), str(nft.get("serial", ""))], 10, UiKit.CREAM, true))
	else:
		column.add_child(UiKit.label("Tích điểm Stake mở quyền mua NFT giới hạn", 12, UiKit.CREAM, true))
	var points := detail_engine.nft_points(_story_id())
	var allowlist := StoryDetailData.NFT_ALLOWLIST_POINTS
	var guaranteed := StoryDetailData.NFT_GUARANTEED_POINTS
	column.add_child(UiKit.wrap("Điểm tích lũy %s · Allowlist %s · Suất đảm bảo %s" % [UiKit.token(points), UiKit.token(allowlist), UiKit.token(guaranteed)], 8, Color(0.96, 0.92, 0.85, 0.78)))
	column.add_child(UiKit.progress(points, allowlist, UiKit.GOLD_BRIGHT, 6))
	column.add_child(UiKit.wrap("NFT tham chiếu %s INK · ≈ %.2f Pi. Điểm không phải INK thưởng; stake hoàn 100%% gốc khi đáo hạn." % [UiKit.token(StoryDetailData.NFT_REFERENCE_PRICE_INK), StoryDetailData.NFT_REFERENCE_PRICE_INK / StoryDetailData.INK_PER_PI], 8, Color(0.96, 0.92, 0.85, 0.68)))
	if StoryDetailData.has_nft_drop(_story_id()) and nft.is_empty() and points >= allowlist:
		var buy := UiKit.ghost_light("Mua NFT bằng INK", 9)
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy.pressed.connect(_open_nft_purchase)
		column.add_child(buy)
	else:
		var eligibility: Dictionary = detail_engine.stake_eligibility(_story_id())
		if bool(eligibility.get("ok", false)):
			var stake := UiKit.ghost_light("Stake để tích điểm NFT", 9)
			stake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stake.pressed.connect(_open_stake_sheet)
			column.add_child(stake)
		else:
			column.add_child(UiKit.wrap(str(eligibility.get("message", "Tác giả và dịch giả không thể stake truyện mình phát hành.")), 8, Color(0.96, 0.92, 0.85, 0.68)))
	var active_leaf := detail_engine.active_stake_leaf(_story_id())
	if active_leaf > 0.0:
		column.add_child(UiKit.wrap("Đang stake %s INK · ưu đãi mở khóa 15%%" % UiKit.token(active_leaf), 8, UiKit.OK_SOFT))
		var due := _nearest_due()
		if due > 0: column.add_child(UiKit.wrap("Tự hoàn 100%% gốc vào %s" % app.story_staking.time_label(due), 8, UiKit.OK_SOFT))
	column.add_child(_time_simulator_bar())
	return card

func _time_simulator_bar() -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 4)
	row.add_child(UiKit.label("Mô phỏng:", 8, Color(0.96, 0.92, 0.85, 0.72)))
	for item in [[1, "+1 ngày"], [7, "+7 ngày"], [30, "+30 ngày"]]:
		var days := int(item[0])
		var button := UiKit.chip(str(item[1]), false, 8)
		button.pressed.connect(func() -> void: _advance_staking(days))
		row.add_child(button)
	return row

func _advance_staking(days: int) -> void:
	var refunds: Array = app.story_staking.advance_days(days)
	if refunds.is_empty():
		app.toast("Đã tua +%d ngày · chưa có vị thế đến hạn." % days)
	else:
		var total := 0.0
		for refund in refunds: total += float(refund.get("amount_leaf", 0.0))
		app.toast("Đã tự hoàn %s INK · 100%% gốc." % UiKit.token(total))
	app.show_story(slug, edition_code)

func _build_translations() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var heading := HBoxContainer.new()
	heading.add_child(UiKit.label("Bản dịch cộng đồng", 13, UiKit.INK, true))
	box.add_child(heading)
	var language_flow := HFlowContainer.new()
	language_flow.add_theme_constant_override("h_separation", 5)
	language_flow.add_theme_constant_override("v_separation", 5)
	var published_codes: Array = []
	for edition in detail_engine.editions_for_story(_story_id()):
		var code := str(edition.get("code", ""))
		if code == "vi": continue
		published_codes.append(code)
		var button := UiKit.chip("%s · %d chương" % [str(edition.get("language_label", code.to_upper())), (edition.get("chapters", []) as Array).size()], code == edition_code, 8)
		button.pressed.connect(func() -> void: _select_edition(code))
		language_flow.add_child(button)
	if language_flow.get_child_count() == 0:
		language_flow.add_child(UiKit.label("Chưa có bản dịch đã xuất bản.", 8, UiKit.MUTED))
	box.add_child(language_flow)
	var open_codes := _available_translation_codes()
	var busy: Array = []
	for language in app.store.translator_languages_for_story(_story_id()):
		if str(language.get("status", "")) in ["Đang thẩm định", "Chờ tác giả duyệt"]:
			busy.append(str(language.get("name", language.get("code", ""))))
	if not busy.is_empty(): box.add_child(UiKit.label("Đang tuyển/kiểm duyệt: %s" % ", ".join(busy), 8, UiKit.MUTED))
	if open_codes.is_empty():
		box.add_child(UiKit.label("Các ngôn ngữ ưu tiên hiện đã có người phụ trách.", 8, UiKit.MUTED))
	else:
		var open_languages: Array = []
		for code in open_codes: open_languages.append(_language_name(str(code)))
		box.add_child(UiKit.wrap("Đang mở tuyển: %s" % ", ".join(open_languages), 8, UiKit.MUTED))
		var apply := UiKit.ghost_button("Ứng tuyển dịch giả ›", 13)
		apply.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		apply.custom_minimum_size = Vector2(0, 36)
		apply.add_theme_color_override("font_color", UiKit.ACCENT)
		apply.add_theme_color_override("font_hover_color", UiKit.ACCENT_DARK)
		apply.add_theme_color_override("font_pressed_color", UiKit.ACCENT_DARK)
		apply.add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0), 9, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		apply.add_theme_stylebox_override("hover", UiKit.box(UiKit.ACCENT_SOFT, 9, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		apply.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT_SOFT, 9, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
		apply.pressed.connect(_open_application_brief)
		box.add_child(apply)
	box.add_child(UiKit.wrap("Bài test 500–800 từ · cọc 100 INK · hội đồng bản ngữ chấm mù 3 ngày, quỹ (100 + N) INK · tác giả phê duyệt cuối.", 8, UiKit.MUTED))
	return box

func _available_translation_codes() -> Array:
	var available: Array = []
	var statuses: Dictionary = {}
	for language in app.store.translator_languages_for_story(_story_id()):
		statuses[str(language.get("code", ""))] = str(language.get("status", ""))
	for code in ["en", "ja", "ko", "es", "fr", "zh"]:
		var status := str(statuses.get(code, ""))
		if status.is_empty() or status == "Đã từ chối": available.append(code)
	return available

func _open_application_brief() -> void:
	open_application_flow()

func open_application_flow() -> void:
	app.show_translator_center("overview")
	app.toast("Chọn tin tuyển dụng tại Trung tâm Dịch giả để hoàn tất hồ sơ và bài dịch thử.")

func _build_chapters() -> Control:
	var edition := detail_engine.edition_by_code(_story_id(), edition_code)
	var chapters: Array = edition.get("chapters", [])
	var free_count := 0
	for chapter in chapters:
		if int(chapter.get("price", 0)) <= 0: free_count += 1
	var panel := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var head := MarginContainer.new()
	for key in ["margin_left", "margin_right"]: head.add_theme_constant_override(key, 14)
	for key in ["margin_top", "margin_bottom"]: head.add_theme_constant_override(key, 12)
	var title := UiKit.label("Mục lục · %s" % str(edition.get("language_label", "Tiếng Việt")), 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var summary := UiKit.label("%d chương · %d miễn phí" % [chapters.size(), free_count], 8, UiKit.MUTED)
	var row := HBoxContainer.new()
	row.add_child(title)
	row.add_child(summary)
	head.add_child(row)
	box.add_child(head)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	if chapters.is_empty():
		box.add_child(UiKit.wrap("Bản dịch này chưa có chương khả dụng.", 9, UiKit.MUTED))
	else:
		for chapter in chapters: box.add_child(_chapter_row(chapter))
	return panel

func _chapter_row(chapter: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector4(14, 10, 14, 10)))
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5)
	row.add_child(content)
	var line := HBoxContainer.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override("separation", 8)
	content.add_child(line)
	line.add_child(UiKit.label("%02d" % int(chapter.get("index", 0)), 10, UiKit.MUTED, true))
	var title := UiKit.wrap(str(chapter.get("title", "Chương")), 10, UiKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var access := detail_engine.chapter_access(story, chapter)
	var price := detail_engine.effective_chapter_price(story, chapter)
	var state: PanelContainer
	match access:
		"free": state = UiKit.badge("Miễn phí", UiKit.OK, UiKit.OK_SOFT)
		"unlocked": state = UiKit.badge("Đã mở khóa", UiKit.OK, UiKit.OK_SOFT)
		_: state = UiKit.badge("%s INK · ≈ %.2f Pi" % [UiKit.token(price), float(price) / StoryDetailData.INK_PER_PI], UiKit.WARN_INK, UiKit.WARN_BG)
	content.add_child(state)
	var chapter_copy := chapter.duplicate(true)
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_read_or_unlock(chapter_copy)
	)
	return row

func _open_unlock_sheet(chapter: Dictionary) -> void:
	var price := detail_engine.effective_chapter_price(story, chapter)
	var sheet: Dictionary = app.open_sheet("Mở khóa chương bằng INK", 430.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label("Chương %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", "Chương mới"))], 13, UiKit.INK, true))
	box.add_child(UiKit.label("%s INK · ≈ %.2f Pi" % [UiKit.token(price), float(price) / StoryDetailData.INK_PER_PI], 19, UiKit.ACCENT, true))
	if detail_engine.has_position(_story_id()):
		var base := int(ceilf(float(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK))))
		box.add_child(UiKit.label("Đã áp dụng ưu đãi stake 15% · giá gốc %s INK." % UiKit.token(base), 8, UiKit.OK))
	var balance := UiKit.label("Khả dụng %s INK · %.2f Pi" % [UiKit.token(app.wallet_state.available_leaf), app.wallet_state.pi_balance], 8, UiKit.MUTED)
	box.add_child(balance)
	var confirm := UiKit.button("Xác nhận mở khóa", true, 10)
	confirm.disabled = app.wallet_state.available_leaf < price
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = detail_engine.unlock_chapter(story, chapter)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không mở khóa được chương.")))
			return
		app._close_sheets()
		app.toast(str(result.get("message", "Đã mở khóa chương.")))
		app.show_reader(slug, int(chapter.get("index", 1)), false, edition_code)
	)
	footer.add_child(confirm)
	if app.wallet_state.available_leaf < price:
		var shortage: float = price - app.wallet_state.available_leaf
		var swap := UiKit.ghost_button("Đổi %.2f Pi → %s INK" % [shortage / StoryDetailData.INK_PER_PI, UiKit.token(shortage)], 9)
		swap.pressed.connect(func() -> void:
			var result: Dictionary = app.wallet_state.swap("pi_to_leaf", shortage / StoryDetailData.INK_PER_PI)
			balance.text = "Khả dụng %s INK · %.2f Pi" % [UiKit.token(app.wallet_state.available_leaf), app.wallet_state.pi_balance]
			confirm.disabled = app.wallet_state.available_leaf < price
			app.toast(str(result.get("message", "Không đổi được Pi.")))
		)
		box.add_child(swap)

func _open_stake_sheet() -> void:
	var eligibility: Dictionary = detail_engine.stake_eligibility(_story_id())
	if not bool(eligibility.get("ok", false)):
		app.toast(str(eligibility.get("message", "Không đủ điều kiện stake.")))
		return
	var amount_input := _line_edit("100")
	var days_input := _line_edit("7")
	var sheet: Dictionary = app.open_sheet("Stake INK vào truyện", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.badge("Độc giả ủng hộ · chỉ stake truyện không do bạn phát hành/dịch", UiKit.ACCENT, UiKit.ACCENT_SOFT))
	box.add_child(UiKit.label("Số INK stake · quy đổi tham chiếu 100 INK = 1 Pi", 8, UiKit.MUTED))
	box.add_child(amount_input)
	var amount_presets := HFlowContainer.new()
	for value in [50, 100, 250, 500]:
		var button := UiKit.chip("%d INK" % int(value), false, 8)
		button.pressed.connect(func() -> void: amount_input.text = str(int(value)))
		amount_presets.add_child(button)
	box.add_child(amount_presets)
	box.add_child(UiKit.label("Kỳ hạn stake · 1–90 ngày", 8, UiKit.MUTED))
	box.add_child(days_input)
	var duration_presets := HFlowContainer.new()
	for value in [3, 7, 14, 30]:
		var days := int(value)
		var chip := UiKit.chip("%d ngày · %.1fx" % [days, app.story_staking.duration_multiplier(days)], false, 8)
		chip.pressed.connect(func() -> void: days_input.text = str(days))
		duration_presets.add_child(chip)
	box.add_child(duration_presets)
	var quote := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var quote_box := VBoxContainer.new()
	quote_box.add_theme_constant_override("separation", 4)
	quote.add_child(quote_box)
	var pi_label := UiKit.label("", 8, UiKit.MUTED)
	var score_label := UiKit.label("", 9, UiKit.ACCENT, true)
	var rank_label := UiKit.label("", 8, UiKit.INK_2)
	var due_label := UiKit.label("", 8, UiKit.OK)
	for label in [pi_label, score_label, rank_label, due_label, UiKit.label("Hoàn lại 100% INK gốc · không lãi, không thưởng ảo.", 8, UiKit.OK)]: quote_box.add_child(label)
	box.add_child(quote)
	var active: Array = app.story_staking.my_active_positions()
	for position in active:
		if str(position.get("story_id", "")) == _story_id():
			box.add_child(UiKit.wrap("Đang khóa %s INK · tự hoàn %s" % [UiKit.token(float(position.get("amount_leaf", 0.0))), app.story_staking.time_label(int(position.get("unlock_at", 0)))], 8, UiKit.MUTED))
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var result: Dictionary = detail_engine.create_stake(_story_id(), amount, days)
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · tự hoàn đủ sau %d ngày." % [UiKit.token(amount), days])
		app.show_story(slug, edition_code)
	)
	footer.add_child(confirm)
	var swap_pi := _line_edit("1")
	var update_quote: Callable
	var swap := UiKit.ghost_button("Đổi Pi → INK", 9)
	swap.pressed.connect(func() -> void:
		var result: Dictionary = app.wallet_state.swap("pi_to_leaf", WalletTypes.parse_amount(swap_pi.text))
		app.toast(str(result.get("message", "Không đổi được Pi.")))
		update_quote.call()
	)
	box.add_child(UiKit.wrap("Thiếu INK khả dụng? Nhập Pi để đổi theo tỷ giá 1 Pi = 100 INK.", 8, UiKit.MUTED))
	box.add_child(swap_pi)
	box.add_child(swap)
	update_quote = func(_value: String = "") -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var valid: bool = amount > 0.0 and days >= 1 and days <= 90
		var multiplier: float = app.story_staking.duration_multiplier(clampi(days, 1, 90))
		var boost: float = app.story_staking.boost_score(amount, days)
		var due: int = app.story_staking.simulated_now + clampi(days, 1, 90) * 86400
		pi_label.text = "≈ %.2f Pi · tỷ giá 100 INK = 1 Pi" % (amount / StoryDetailData.INK_PER_PI)
		score_label.text = "Boost Score +%.1f · điểm NFT sau stake %.1f" % [boost, detail_engine.nft_points(_story_id()) + boost]
		rank_label.text = "Hệ số %.1fx · thứ hạng dự kiến #%d" % [multiplier, app.story_staking.projected_rank(_story_id(), amount, clampi(days, 1, 90), "reader")]
		due_label.text = "Tự động hoàn 100%% %s INK · %s" % [UiKit.token(amount), app.story_staking.time_label(due)]
		confirm.disabled = not valid or amount > app.wallet_state.available_leaf
	amount_input.text_changed.connect(update_quote)
	days_input.text_changed.connect(update_quote)
	update_quote.call()

func _open_nft_purchase() -> void:
	var price := StoryDetailData.NFT_REFERENCE_PRICE_INK
	var sheet: Dictionary = app.open_sheet("Quyền mua NFT phiên bản giới hạn", 400.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "")), 14, UiKit.INK, true))
	box.add_child(UiKit.wrap("Bạn đã đạt mốc Allowlist. Giá mua %s INK · ≈ %.2f Pi; số INK được chuyển vào quỹ đối soát NFT, không có INK mới được phát hành." % [UiKit.token(price), price / StoryDetailData.INK_PER_PI], 9, UiKit.MUTED))
	var balance := UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED)
	box.add_child(balance)
	var confirm := UiKit.button("Mua NFT · %s INK" % UiKit.token(price), true, 10)
	confirm.disabled = app.wallet_state.available_leaf < price
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = detail_engine.purchase_nft(_story_id())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không mua được NFT.")))
			return
		app._close_sheets()
		app.toast(str(result.get("message", "Đã mua NFT.")))
		app.show_story(slug, edition_code)
	)
	footer.add_child(confirm)
	if app.wallet_state.available_leaf < price:
		var shortage: float = price - app.wallet_state.available_leaf
		var swap := UiKit.ghost_button("Đổi %.2f Pi → %s INK" % [shortage / StoryDetailData.INK_PER_PI, UiKit.token(shortage)], 9)
		swap.pressed.connect(func() -> void:
			var result: Dictionary = app.wallet_state.swap("pi_to_leaf", shortage / StoryDetailData.INK_PER_PI)
			balance.text = "Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf)
			confirm.disabled = app.wallet_state.available_leaf < price
			app.toast(str(result.get("message", "Không đổi được Pi.")))
		)
		box.add_child(swap)

func _build_report() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var report := UiKit.ghost_button("Báo cáo vi phạm bản quyền / nội dung", 9)
	report.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	report.pressed.connect(func() -> void: _open_legacy_report())
	box.add_child(report)
	box.add_child(UiKit.label("Nội dung có watermark theo phiên đọc.", 8, UiKit.MUTED))
	return box

func _open_legacy_report() -> void:
	var legacy := StoryView.new()
	legacy.app = app
	legacy.slug = slug
	legacy._open_report(story)

func _line_edit(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 36)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 10)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	return input

func _nearest_due() -> int:
	var nearest := 0
	for position in app.story_staking.my_active_positions():
		if str(position.get("story_id", "")) != _story_id(): continue
		var due := int(position.get("unlock_at", 0))
		if nearest == 0 or due < nearest: nearest = due
	return nearest

func _story_id() -> String:
	return str(story.get("id", ""))

func _language_name(code: String) -> String:
	return str({"en": "English", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "zh": "中文"}.get(code, code.to_upper()))

func _compact(value: int) -> String:
	if value >= 1000000: return "%.1fM" % (float(value) / 1000000.0)
	if value >= 1000: return "%.1fk" % (float(value) / 1000.0)
	return str(value)
