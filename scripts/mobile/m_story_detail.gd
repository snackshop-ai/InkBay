class_name MStoryDetailView
extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")
const CHAT_TYPES := preload("res://scripts/story_chat_types.gd")
const CHAT_DATA := preload("res://scripts/story_chat_data.gd")
const CHAT_ENGINE := preload("res://scripts/story_chat_engine.gd")
const CHAT_STATE := preload("res://scripts/story_chat_state.gd")
const CHAT_UI := preload("res://scripts/mobile/story_chat_components.gd")

var app: Control
var slug := ""
var story: Dictionary = {}
var edition_code := "vi"
var detail_engine := StoryDetailEngine.new()
var read_total_label: Label
var read_breakdown_box: VBoxContainer
var read_chip_col: VBoxContainer
var chat_room: Dictionary = {}
var chat_viewer_id := ""
var chat_author_id := ""
var chat_header_box: VBoxContainer
var chat_messages_box: VBoxContainer
var chat_pinned_box: VBoxContainer
var chat_reply_box: VBoxContainer
var chat_reply_id := ""
var chat_input: LineEdit
var chat_scroll: ScrollContainer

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

func open_community_only(p_app: Control, p_story: Dictionary) -> void:
	app = p_app
	story = p_story
	slug = str(story.get("slug", ""))
	detail_engine.initialize(app.store, app.wallet_state, app.story_staking)
	_open_community_chat()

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
	for section in [_build_header(), _build_origin_card(), _build_read_stats(), _build_edition_switcher(), _build_actions(), _build_translations(), _build_chapters(), _build_report()]:
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(section)
	app.set_sim_groups(self, _sim_groups())

func _build_origin_card() -> Control:
	return StoryOriginComponents.source_card(story, false)


func _build_read_stats() -> Control:
	var totals: Dictionary = app.read_stats.stats_for_story(_story_id())
	var card := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label("Thống kê lượt đọc", 12, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	head.add_child(ReadStatsComponents.small_badge("KHÔNG INK THƯỞNG", UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)

	var total_row := HBoxContainer.new()
	total_row.add_theme_constant_override("separation", 10)
	box.add_child(total_row)
	var value_col := VBoxContainer.new()
	value_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_col.add_theme_constant_override("separation", -2)
	total_row.add_child(value_col)
	read_total_label = UiKit.label(ReadStatsEngine.format_reads(int(totals.get("total_reads", 0))), 24, UiKit.INK, true)
	value_col.add_child(read_total_label)
	value_col.add_child(UiKit.label("tổng lượt đọc · bản gốc + bản dịch", 8, UiKit.MUTED))
	read_chip_col = VBoxContainer.new()
	read_chip_col.add_theme_constant_override("separation", 4)
	read_chip_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	total_row.add_child(read_chip_col)
	_fill_read_chips()

	box.add_child(UiKit.vline(1, UiKit.LINE))
	read_breakdown_box = VBoxContainer.new()
	read_breakdown_box.add_theme_constant_override("separation", 4)
	box.add_child(read_breakdown_box)
	_fill_read_breakdown()

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	var record := UiKit.button("Ghi nhận 1 lượt đọc", true, 8)
	record.pressed.connect(func() -> void: _record_read_click())
	actions.add_child(record)
	var simulate := UiKit.ghost_button("Mô phỏng +1.000", 8)
	simulate.pressed.connect(func() -> void: _simulate_reads(edition_code, 1000))
	actions.add_child(simulate)
	box.add_child(actions)
	box.add_child(UiKit.wrap("Chống trùng: cùng một người đọc lại cùng chương trong 2 phút chỉ tính 1 lượt. Lượt đọc không tạo INK thưởng.", 7, UiKit.MUTED))
	return card


func _fill_read_breakdown() -> void:
	if not is_instance_valid(read_breakdown_box):
		return
	for child in read_breakdown_box.get_children():
		child.queue_free()
	var total: int = int(app.read_stats.total_of(_story_id()))
	for row in app.read_stats.breakdown_of(_story_id()):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var caption := UiKit.label(str(row.get("label", "")), 8, UiKit.MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		var percent := ReadStatsEngine.percent_of(int(row.get("reads", 0)), total)
		line.add_child(UiKit.label("%.0f%%" % percent, 7, UiKit.MUTED))
		var value := UiKit.label(ReadStatsEngine.format_reads(int(row.get("reads", 0))), 9, UiKit.INK, true)
		value.custom_minimum_size = Vector2(64, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		read_breakdown_box.add_child(line)


func _fill_read_chips() -> void:
	if not is_instance_valid(read_chip_col):
		return
	for child in read_chip_col.get_children():
		child.queue_free()
	var totals: Dictionary = app.read_stats.stats_for_story(_story_id())
	read_chip_col.add_child(ReadStatsComponents.small_badge("%s gốc" % ReadStatsEngine.format_reads(int(totals.get("original_reads", 0))), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	var translation_total := ReadStatsEngine.translation_total(totals)
	if translation_total > 0:
		read_chip_col.add_child(ReadStatsComponents.small_badge("%s dịch" % ReadStatsEngine.format_reads(translation_total), UiKit.GOLD, UiKit.WARN_BG))
	read_chip_col.add_child(ReadStatsComponents.small_badge("100 INK = 1 Pi", UiKit.MUTED, UiKit.PAPER_2))


func refresh_read_stats() -> void:
	if not is_instance_valid(read_total_label):
		return
	var totals: Dictionary = app.read_stats.stats_for_story(_story_id())
	read_total_label.text = ReadStatsEngine.format_reads(int(totals.get("total_reads", 0)))
	_fill_read_breakdown()
	_fill_read_chips()
	app.set_sim_groups(self, _sim_groups())


func _read_chapter_ref() -> Dictionary:
	var progress: Dictionary = app.store.progress_of(_story_id())
	var index := int(progress.get("chapter", 1))
	var chapter: Dictionary = app.store.get_chapter(_story_id(), index)
	if chapter.is_empty():
		var chapters: Array = app.store.chapters_of(_story_id())
		if not chapters.is_empty():
			chapter = chapters[0]
	return chapter


func _record_read_click() -> void:
	var chapter := _read_chapter_ref()
	if chapter.is_empty():
		app.toast("Chưa có chương để ghi nhận lượt đọc.")
		return
	var result: Dictionary = app.read_stats.record_read(_story_id(), edition_code, str(chapter.get("id", "")), app.current_user_id)
	app.refresh_read_stats()
	if bool(result.get("counted", false)):
		app.toast("Đã ghi nhận 1 lượt đọc · tổng %s lượt · không phát sinh INK." % ReadStatsEngine.format_reads(int(result.get("total_reads", 0))))
	elif bool(result.get("duplicate", false)):
		app.toast("Bỏ qua lượt trùng: cùng chương trong 2 phút chỉ tính 1 lượt.")
	else:
		app.toast("Không ghi nhận được lượt đọc.")


func _simulate_reads(code: String, amount: int) -> void:
	var result: Dictionary = app.read_stats.simulate_reads(_story_id(), code, amount)
	app.refresh_read_stats()
	var channel := "bản gốc" if code == "vi" else "bản dịch %s" % ReadStatsTypes.language_label(code)
	app.toast("Đã mô phỏng +%s lượt đọc %s · tổng %s · không phát sinh INK." % [
		ReadStatsEngine.format_reads(amount), channel, ReadStatsEngine.format_reads(int(result.get("total_reads", 0)))
	])


func _test_duplicate_read() -> void:
	var chapter := _read_chapter_ref()
	if chapter.is_empty():
		app.toast("Chưa có chương để thử chống spam.")
		return
	var first: Dictionary = app.read_stats.record_read(_story_id(), edition_code, str(chapter.get("id", "")), "dup_demo")
	var second: Dictionary = app.read_stats.record_read(_story_id(), edition_code, str(chapter.get("id", "")), "dup_demo")
	app.refresh_read_stats()
	if bool(second.get("duplicate", false)):
		app.toast("Chống spam: lần 1 được tính (%s), lần 2 bị bỏ qua." % ("có" if bool(first.get("counted", false)) else "không"))
	else:
		app.toast("Chưa phát hiện lượt trùng.")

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
	for pair in [[str(chapters.size()), "chương"], [_compact(app.read_stats.total_of(_story_id())), "lượt đọc"], ["%.1f ★" % float(story.get("rating", 0.0)), "đánh giá"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 12, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 8, UiKit.MUTED))
		stats.add_child(item)
	info.add_child(stats)
	info.add_child(MobileUi.stake_line(app, _story_id(), 8, UiKit.GOLD))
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
	var eligibility: Dictionary = app.story_staking.can_stake_story(_story_id(), _viewer_id())
	var stake_ok := bool(eligibility.get("ok", false))
	var stake_note := str(eligibility.get("message", "Không đủ điều kiện stake."))
	column.add_child(CHAT_UI.action_row(
		app.store.is_saved(_story_id()),
		stake_ok,
		stake_note,
		func() -> void: _toggle_save_story(),
		func() -> void: _open_stake_sheet(),
		func() -> void: _open_community_chat()
	))
	column.add_child(CHAT_UI.community_line(_chat_room()))
	if not stake_ok:
		column.add_child(UiKit.wrap(stake_note, 8, UiKit.WARN_INK))
	return column


func _toggle_save_story() -> void:
	var now_saved: bool = app.store.toggle_save(_story_id())
	app.toast("Đã lưu vào Tủ sách" if now_saved else "Đã bỏ lưu truyện")
	app.show_story(slug, edition_code)


func _viewer_id() -> String:
	return CHAT_STATE.viewer_id(str(app.current_user_id))


func _viewer_name() -> String:
	return CHAT_TYPES.display_name(_viewer_id())


func _chat_author_id() -> String:
	return app.store.author_account_id(str(story.get("author", "")))


func _translator_ids() -> Array:
	var ids: Array = []
	for language in app.store.translator_languages_for_story(_story_id()):
		var translator_name := str((language as Dictionary).get("translator", ""))
		if translator_name.is_empty():
			continue
		var account_id := CHAT_TYPES.account_id_for_name(translator_name)
		if not account_id.is_empty() and not ids.has(account_id):
			ids.append(account_id)
	return ids


func _viewer_role() -> String:
	return CHAT_ENGINE.role_for_viewer(story, _viewer_id(), _chat_author_id(), _translator_ids())


func _chat_room() -> Dictionary:
	if story.is_empty():
		return {}
	return CHAT_STATE.ensure_story(story, _chat_author_id(), _translator_ids())


func _read_or_unlock(chapter: Dictionary) -> void:
	if chapter.is_empty(): return
	if detail_engine.chapter_access(story, chapter) == "locked":
		_open_unlock_sheet(chapter)
	else:
		app.show_reader(slug, int(chapter.get("index", 1)), false, edition_code)

func _sim_groups() -> Array:
	if story.is_empty():
		return []
	var read_items: Array = [
		{"label": "Ghi 1 lượt (chống trùng)", "run": Callable(self, "_record_read_click")},
		{"label": "+100 bản gốc", "run": Callable(self, "_simulate_reads").bind("vi", 100)},
		{"label": "+1.000 bản gốc", "run": Callable(self, "_simulate_reads").bind("vi", 1000)}
	]
	for code in app.read_stats.translation_codes(_story_id()):
		read_items.append({
			"label": "+100 %s" % ReadStatsTypes.language_label(str(code)),
			"run": Callable(self, "_simulate_reads").bind(str(code), 100)
		})
	read_items.append({"label": "Thử ghi trùng 2 lần", "run": Callable(self, "_test_duplicate_read")})
	var author_id := _chat_author_id()
	var author_name := str(story.get("author", "Tác giả"))
	var viewer := _viewer_id()
	var author_active := viewer == author_id
	var chat_items: Array = [
		{
			"label": "Góc nhìn độc giả Ngọc Hân",
			"run": Callable(self, "_set_chat_perspective").bind("reader_demo"),
			"active": not author_active
		},
		{
			"label": "Góc nhìn tác giả %s" % author_name,
			"run": Callable(self, "_set_chat_perspective").bind(author_id),
			"active": author_active
		},
		{"label": "Mở phòng chat cộng đồng", "run": Callable(self, "_open_community_chat")},
		{"label": "Fan gửi tin mới", "run": Callable(self, "_simulate_fan_message")},
		{"label": "Ghim/bỏ ghim tin tác giả", "run": Callable(self, "_pin_latest_author")},
		{"label": "Thử Stake với vai tác giả", "run": Callable(self, "_check_author_stake"), "tone": "danger"},
		{"label": "Lưu / bỏ lưu truyện", "run": Callable(self, "_toggle_save_story")}
	]
	return [
		{
			"title": "Cộng đồng & Stake",
			"tag": _viewer_role(),
			"note": "Đổi góc nhìn chỉ trong màn hình này: tác giả vẫn vào phòng chat được nhưng bị chặn tự Stake vào truyện của mình. Gửi tin, ghim thông báo và mô phỏng fan nhắn đều không phát sinh INK.",
			"items": chat_items
		},
		{
			"title": "Stake & hoàn 100% gốc",
			"tag": app.story_staking.time_label(app.story_staking.simulated_now),
			"note": "Tua ngày để kiểm tra tự hoàn đủ INK gốc của vị thế stake trên truyện này. Không có lãi, không in thêm INK.",
			"items": [
				{"label": "+1 ngày", "run": Callable(self, "_advance_staking").bind(1)},
				{"label": "+7 ngày", "run": Callable(self, "_advance_staking").bind(7)},
				{"label": "+30 ngày", "run": Callable(self, "_advance_staking").bind(30)}
			]
		},
		{
			"title": "Lượt đọc & xếp hạng",
			"tag": ReadStatsEngine.format_reads(app.read_stats.total_of(_story_id())),
			"note": "Ghi lượt đọc thật (chặn trùng 2 phút) hoặc mô phỏng để xem bảng Đọc nhiều nhất ở Khám phá đổi thứ hạng ngay. Lượt đọc không phát sinh INK thưởng.",
			"items": read_items
		}
	]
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
	box.add_child(UiKit.wrap("Bài test 500–800 từ · cọc 200 INK · hội đồng bản ngữ chấm mù 3 ngày, thù lao đánh giá lấy đúng từ 200 INK cọc của người được chọn · tác giả phê duyệt cuối.", 8, UiKit.MUTED))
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
		_: state = UiKit.badge("%s INK" % UiKit.token(price), UiKit.WARN_INK, UiKit.WARN_BG)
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
	box.add_child(UiKit.label("%s INK" % UiKit.token(price), 19, UiKit.ACCENT, true))
	if detail_engine.has_position(_story_id()):
		var base := int(ceilf(float(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK))))
		box.add_child(UiKit.label("Đã áp dụng ưu đãi stake 15% · giá gốc %s INK." % UiKit.token(base), 8, UiKit.OK))
	var balance := UiKit.label("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED)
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
		box.add_child(UiKit.label("Thiếu %s INK" % UiKit.token(shortage), 8, UiKit.MUTED))
		var swap := UiKit.ghost_button("Nạp thêm INK", 9)
		swap.pressed.connect(func() -> void:
			app._close_sheets()
			app.open_wallet_deposit()
		)
		box.add_child(swap)

func _open_community_chat() -> void:
	chat_room = _chat_room()
	chat_viewer_id = _viewer_id()
	chat_author_id = _chat_author_id()
	chat_reply_id = ""
	var viewer_role := _viewer_role()
	var sheet: Dictionary = app.open_sheet("Cộng đồng · %s" % str(story.get("title", "")), 800.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	chat_scroll = box.get_parent() as ScrollContainer
	chat_header_box = VBoxContainer.new()
	box.add_child(chat_header_box)
	chat_pinned_box = VBoxContainer.new()
	box.add_child(chat_pinned_box)
	var section := HBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	section.add_child(UiKit.label("Tin nhắn gần đây", 10, UiKit.INK, true))
	section.add_child(UiKit.spacer())
	section.add_child(UiKit.label("Vai của bạn: %s" % viewer_role, 8, UiKit.MUTED))
	box.add_child(section)
	chat_messages_box = VBoxContainer.new()
	chat_messages_box.add_theme_constant_override("separation", 9)
	box.add_child(chat_messages_box)
	chat_reply_box = VBoxContainer.new()
	chat_reply_box.visible = false
	footer.add_child(chat_reply_box)
	var composer := HBoxContainer.new()
	composer.add_theme_constant_override("separation", 7)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Nhắn cho cộng đồng…"
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.custom_minimum_size = Vector2(0, 38)
	chat_input.add_theme_font_override("font", UiKit.ui_font())
	chat_input.add_theme_font_size_override("font_size", 10)
	chat_input.add_theme_color_override("font_color", UiKit.INK)
	chat_input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	chat_input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	chat_input.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 9, UiKit.ACCENT, 1, Vector4(9, 6, 9, 6)))
	chat_input.text_submitted.connect(func(text: String) -> void: _send_chat_message(text))
	composer.add_child(chat_input)
	var send := UiKit.button("Gửi", true, 9)
	send.custom_minimum_size = Vector2(56, 38)
	send.pressed.connect(func() -> void: _send_chat_message(chat_input.text))
	composer.add_child(send)
	footer.add_child(composer)
	footer.add_child(UiKit.label("Tin nhắn chỉ để giao lưu cộng đồng, không phát sinh INK.", 7, UiKit.MUTED))
	_refresh_chat()
	_scroll_chat_to_end()


func _refresh_chat() -> void:
	if not is_instance_valid(chat_messages_box):
		return
	chat_room = _chat_room()
	var role := _viewer_role()
	if is_instance_valid(chat_header_box):
		for child in chat_header_box.get_children():
			child.queue_free()
		chat_header_box.add_child(CHAT_UI.room_header(story, chat_room, role, Callable(self, "_simulate_fan_message")))
	if is_instance_valid(chat_pinned_box):
		for child in chat_pinned_box.get_children():
			child.queue_free()
		var pinned := CHAT_UI.pinned_cards(chat_room, role == CHAT_TYPES.ROLE_AUTHOR, func(message_id: String) -> void: _toggle_pin(message_id, false))
		if pinned.get_child_count() > 0:
			chat_pinned_box.add_child(pinned)
		else:
			pinned.free()
	for child in chat_messages_box.get_children():
		child.queue_free()
	chat_messages_box.add_child(CHAT_UI.messages_list(chat_room, chat_viewer_id, role, Callable(self, "_start_chat_reply"), Callable(self, "_toggle_pin_from_entry")))
	_refresh_chat_reply()


func _refresh_chat_reply() -> void:
	if not is_instance_valid(chat_reply_box):
		return
	for child in chat_reply_box.get_children():
		child.queue_free()
	var target := CHAT_ENGINE.find_message(chat_room, chat_reply_id)
	if target.is_empty():
		chat_reply_id = ""
		chat_reply_box.visible = false
		return
	chat_reply_box.visible = true
	chat_reply_box.add_child(CHAT_UI.reply_bar(chat_room, chat_reply_id, Callable(self, "_cancel_chat_reply")))


func _start_chat_reply(entry: Dictionary) -> void:
	chat_reply_id = str(entry.get("id", ""))
	_refresh_chat_reply()
	if is_instance_valid(chat_input):
		chat_input.grab_focus()


func _cancel_chat_reply() -> void:
	chat_reply_id = ""
	_refresh_chat_reply()


func _toggle_pin_from_entry(entry: Dictionary) -> void:
	_toggle_pin(str(entry.get("id", "")), not bool(entry.get("pinned", false)))


func _toggle_pin(message_id: String, pinned: bool) -> void:
	var result: Dictionary = CHAT_ENGINE.set_pinned(chat_room, chat_viewer_id, chat_author_id, message_id, pinned)
	app.toast(str(result.get("message", "Không đổi được trạng thái ghim.")))
	if bool(result.get("ok", false)):
		_refresh_chat()


func _send_chat_message(text: String) -> void:
	if chat_room.is_empty():
		chat_room = _chat_room()
	if chat_viewer_id.is_empty():
		chat_viewer_id = _viewer_id()
	var sender := {
		"id": chat_viewer_id,
		"name": CHAT_TYPES.display_name(chat_viewer_id),
		"role": _viewer_role()
	}
	var result: Dictionary = CHAT_ENGINE.send_message(chat_room, sender, text, chat_reply_id, CHAT_STATE.now_minute())
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không gửi được tin nhắn.")))
		return
	if is_instance_valid(chat_input):
		chat_input.text = ""
	chat_reply_id = ""
	_refresh_chat()
	_scroll_chat_to_end()
	app.toast("Đã gửi tin nhắn · không phát sinh INK.")


func _simulate_fan_message() -> void:
	var room := _chat_room()
	var index := int(room.get("next_seq", 1))
	var sender := CHAT_DATA.fan_sender(index)
	var result: Dictionary = CHAT_ENGINE.simulate_incoming(room, sender, CHAT_DATA.fan_text(index), CHAT_STATE.now_minute())
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không mô phỏng được tin nhắn.")))
		return
	if is_instance_valid(chat_messages_box):
		_refresh_chat()
		_scroll_chat_to_end()
	app.toast("Tin nhắn mới từ %s · %d hoạt động hôm nay." % [str(sender.get("name", "fan")), CHAT_ENGINE.active_today(room)])


func _pin_latest_author() -> void:
	var room := _chat_room()
	var latest := CHAT_ENGINE.latest_author_message(room, _chat_author_id())
	if latest.is_empty():
		app.toast("Chưa có tin nhắn nào của tác giả để ghim.")
		return
	var result: Dictionary = CHAT_ENGINE.set_pinned(room, _viewer_id(), _chat_author_id(), str(latest.get("id", "")), not bool(latest.get("pinned", false)))
	app.toast(str(result.get("message", "Không đổi được trạng thái ghim.")))
	if bool(result.get("ok", false)) and is_instance_valid(chat_messages_box):
		_refresh_chat()


func _set_chat_perspective(user_id: String) -> void:
	CHAT_STATE.set_perspective(user_id)
	app.toast("Góc nhìn mô phỏng: %s." % CHAT_TYPES.display_name_for(user_id, "Bạn đọc"))
	app.show_story(slug, edition_code)


func _check_author_stake() -> void:
	var result: Dictionary = app.story_staking.can_stake_story(_story_id(), _chat_author_id())
	if bool(result.get("ok", false)):
		app.toast("Kiểm tra lỗi: tác giả vẫn stake được vào truyện của mình.")
	else:
		app.toast("Đã chặn tự Stake: %s" % str(result.get("message", "không đủ điều kiện.")))


func _scroll_chat_to_end() -> void:
	await app.get_tree().process_frame
	if is_instance_valid(chat_scroll):
		chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)


func _open_stake_sheet() -> void:
	var eligibility: Dictionary = app.story_staking.can_stake_story(_story_id(), _viewer_id())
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
	box.add_child(UiKit.label("Số INK stake", 8, UiKit.MUTED))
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
	var amount_label := UiKit.label("", 8, UiKit.MUTED)
	var score_label := UiKit.label("", 9, UiKit.ACCENT, true)
	var rank_label := UiKit.label("", 8, UiKit.INK_2)
	var due_label := UiKit.label("", 8, UiKit.OK)
	for label in [amount_label, score_label, rank_label, due_label, UiKit.label("Hoàn lại 100% INK gốc · không lãi, không thưởng ảo.", 8, UiKit.OK)]: quote_box.add_child(label)
	box.add_child(quote)
	var active: Array = app.story_staking.my_active_positions()
	for position in active:
		if str(position.get("story_id", "")) == _story_id():
			box.add_child(UiKit.wrap("Đang khóa %s INK · tự hoàn %s" % [UiKit.token(float(position.get("amount_leaf", 0.0))), app.story_staking.time_label(int(position.get("unlock_at", 0)))], 8, UiKit.MUTED))
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var result: Dictionary = app.story_staking.create_stake(_story_id(), amount, days, "reader", _viewer_name(), _viewer_id())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · tự hoàn đủ sau %d ngày." % [UiKit.token(amount), days])
		app.show_story(slug, edition_code)
	)
	footer.add_child(confirm)
	var update_quote: Callable
	var topup := UiKit.ghost_button("Nạp thêm INK", 9)
	topup.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_wallet_deposit()
	)
	box.add_child(UiKit.wrap("Thiếu INK khả dụng? Nạp thêm INK vào ví để tiếp tục stake.", 8, UiKit.MUTED))
	box.add_child(topup)
	update_quote = func(_value: String = "") -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var valid: bool = amount > 0.0 and days >= 1 and days <= 90
		var multiplier: float = app.story_staking.duration_multiplier(clampi(days, 1, 90))
		var boost: float = app.story_staking.boost_score(amount, days)
		var due: int = app.story_staking.simulated_now + clampi(days, 1, 90) * 86400
		amount_label.text = "Khóa %s INK trong %d ngày" % [UiKit.token(amount), clampi(days, 1, 90)]
		score_label.text = "Boost Score +%.1f sau stake" % boost
		rank_label.text = "Hệ số %.1fx · thứ hạng dự kiến #%d" % [multiplier, app.story_staking.projected_rank(_story_id(), amount, clampi(days, 1, 90), "reader")]
		due_label.text = "Tự động hoàn 100%% %s INK · %s" % [UiKit.token(amount), app.story_staking.time_label(due)]
		confirm.disabled = not valid or amount > app.wallet_state.available_leaf
	amount_input.text_changed.connect(update_quote)
	days_input.text_changed.connect(update_quote)
	update_quote.call()

func _build_report() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var report := UiKit.ghost_button("Tố cáo bản gốc · cọc 20 INK", 9)
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report.pressed.connect(func() -> void: _open_origin_report_sheet())
	row.add_child(report)
	var contracts := _active_translation_contracts()
	if not contracts.is_empty():
		var quality := UiKit.ghost_button("Tố cáo bản dịch", 9)
		quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quality.pressed.connect(func() -> void: _open_quality_report_sheet(contracts))
		row.add_child(quality)
	box.add_child(row)
	box.add_child(UiKit.label("Nội dung có watermark theo phiên đọc.", 8, UiKit.MUTED))
	return box


func _open_origin_report_sheet() -> void:
	var story_id := str(story.get("id", ""))
	var deposit := StoryDetailData.REPORT_DEPOSIT_INK
	var sheet: Dictionary = app.open_sheet("Tố cáo truyện · cọc 20 INK", 720.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(story.get("title", "")), 15, UiKit.INK, true))
	var close := UiKit.ghost_button("Đóng", 9)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)
	if app.store.is_reported(story_id):
		box.add_child(UiKit.badge("Đã gửi · đang xem xét", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Tố cáo bản gốc trước đó đang được hội đồng xử lý; bạn không cần đặt cọc thêm.", 9, UiKit.MUTED))
		return

	var origin_panel := VBoxContainer.new()
	origin_panel.add_theme_constant_override("separation", 8)
	var translation_panel := VBoxContainer.new()
	translation_panel.add_theme_constant_override("separation", 8)
	translation_panel.visible = false
	var tab_state := {"tab": "origin"}
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 7)
	var origin_tab := UiKit.chip("Tố cáo Bản gốc", true, 9)
	origin_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var translation_tab := UiKit.chip("Tố cáo Bản dịch", false, 9)
	translation_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(origin_tab)
	tabs.add_child(translation_tab)
	box.add_child(tabs)
	box.add_child(origin_panel)
	box.add_child(translation_panel)

	origin_tab.pressed.connect(func() -> void:
		tab_state["tab"] = "origin"
		UiKit.set_chip_state(origin_tab, true)
		UiKit.set_chip_state(translation_tab, false)
		origin_panel.visible = true
		translation_panel.visible = false
	)
	translation_tab.pressed.connect(func() -> void:
		tab_state["tab"] = "translation"
		UiKit.set_chip_state(origin_tab, false)
		UiKit.set_chip_state(translation_tab, true)
		origin_panel.visible = false
		translation_panel.visible = true
	)

	origin_panel.add_child(StoryOriginComponents.source_card(story, true))
	origin_panel.add_child(UiKit.label("Nhóm lỗi bản gốc", 8, UiKit.MUTED))
	var reason_state := {"reason": str(StoryOriginEngine.reasons_for_story(story)[0])}
	var picker := StoryOriginComponents.origin_reason_picker(StoryOriginEngine.origin_of_story(story), str(reason_state["reason"]), func(code: String) -> void: reason_state["reason"] = code)
	origin_panel.add_child(picker["root"])

	var scope_state := {"scope": "story", "chapter": 1}
	origin_panel.add_child(UiKit.label("Phạm vi tố cáo", 8, UiKit.MUTED))
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 7)
	var scope_chips: Array = []
	for scope_entry in [["story", "Cả bộ truyện"], ["chapter", "Một chương"]]:
		var scope_chip := UiKit.chip(str(scope_entry[1]), str(scope_entry[0]) == "story", 9)
		scope_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scope_chip.set_meta("scope", str(scope_entry[0]))
		scope_row.add_child(scope_chip)
		scope_chips.append(scope_chip)
	origin_panel.add_child(scope_row)
	var chapters_input := LineEdit.new()
	chapters_input.text = "Cả bộ truyện"
	chapters_input.custom_minimum_size = Vector2(0, 36)
	chapters_input.add_theme_font_override("font", UiKit.ui_font())
	chapters_input.add_theme_font_size_override("font_size", 10)
	chapters_input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	origin_panel.add_child(chapters_input)
	for scope_chip in scope_chips:
		var chip_ref: Button = scope_chip
		chip_ref.pressed.connect(func() -> void:
			scope_state["scope"] = str(chip_ref.get_meta("scope", "story"))
			for other in scope_chips:
				UiKit.set_chip_state(other, str(other.get_meta("scope", "")) == str(scope_state["scope"]))
			chapters_input.text = "Cả bộ truyện" if str(scope_state["scope"]) == "story" else "Chương %d" % int(scope_state["chapter"])
		)
	origin_panel.add_child(UiKit.label("Bằng chứng đối chiếu", 8, UiKit.MUTED))
	var evidence := TextEdit.new()
	evidence.custom_minimum_size = Vector2(0, 88)
	evidence.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	evidence.placeholder_text = "Dán link nguồn, mô tả đoạn trùng lặp, thời điểm đăng…"
	evidence.add_theme_font_override("font", UiKit.ui_font())
	evidence.add_theme_font_size_override("font_size", 10)
	evidence.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	origin_panel.add_child(evidence)
	var min_chars := 30 if StoryOriginEngine.is_web2_story(story) else 12
	var hint := UiKit.wrap("Cần ít nhất %d ký tự bằng chứng%s." % [min_chars, " để đối chiếu chủ sở hữu Web2" if StoryOriginEngine.is_web2_story(story) else ""], 8, UiKit.MUTED)
	origin_panel.add_child(hint)
	var deposit_panel := UiKit.panel(UiKit.WARN_BG, 11, UiKit.WARN_LINE, 1, Vector4(10, 9, 10, 9))
	var deposit_box := VBoxContainer.new()
	deposit_box.add_theme_constant_override("separation", 4)
	deposit_panel.add_child(deposit_box)
	deposit_box.add_child(UiKit.label("Cọc %s INK" % UiKit.token(deposit), 12, UiKit.ACCENT, true))
	deposit_box.add_child(UiKit.wrap("Đủ 5 độc giả trong 30 ngày mới mở phễu 48h. Tố cáo đúng hoàn 20 INK và chia 20%% từ 1.100 INK; tố cáo sai mất cọc.", 8, UiKit.INK_2))
	origin_panel.add_child(deposit_panel)
	var submit := UiKit.button("Gửi tố cáo bản gốc · cọc %s INK" % UiKit.token(deposit), true, 11)
	submit.disabled = app.wallet_state.available_leaf < deposit
	origin_panel.add_child(submit)
	submit.pressed.connect(func() -> void:
		var result: Dictionary = app.report_center.submit_report(story, str(reason_state["reason"]), evidence.text, chapters_input.text, str(scope_state["scope"]), str(app.current_user_label()))
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Chưa gửi được tố cáo.")))
			return
		app._close_sheets()
		app.refresh_wallet()
		app.show_story(slug, edition_code)
		app.toast(str(result.get("message", "Đã gửi tố cáo.")))
	)

	var contracts := _active_translation_contracts()
	translation_panel.add_child(UiKit.wrap("Luồng bản dịch độc lập với bản gốc: không hoàn tiền mở chương, kết quả gửi về tác giả để giữ lại kèm cảnh cáo hoặc chấm dứt hợp đồng.", 9, UiKit.INK_2))
	if contracts.is_empty():
		translation_panel.add_child(UiKit.wrap("Tác phẩm chưa có hợp đồng dịch đang hiệu lực để báo lỗi chất lượng.", 9, UiKit.MUTED))
		return
	var language_pick := OptionButton.new()
	language_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for contract in contracts:
		language_pick.add_item("%s · %s" % [str(contract.get("language_name", contract.get("language", ""))), str(contract.get("translator", "Dịch giả"))])
	translation_panel.add_child(language_pick)
	translation_panel.add_child(UiKit.label("Lý do: dịch máy / sơ sài / lệch nghĩa / sai xưng hô", 8, UiKit.MUTED))
	var quality_note := TextEdit.new()
	quality_note.custom_minimum_size = Vector2(0, 88)
	quality_note.placeholder_text = "Nêu câu gốc, câu dịch và vì sao chưa đạt…"
	quality_note.add_theme_font_override("font", UiKit.ui_font())
	quality_note.add_theme_font_size_override("font_size", 10)
	quality_note.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(10, 8, 10, 8)))
	translation_panel.add_child(quality_note)
	var send_quality := UiKit.button("Gửi tố cáo bản dịch tới tác giả", true, 10)
	translation_panel.add_child(send_quality)
	send_quality.pressed.connect(func() -> void:
		var picked := language_pick.selected
		if picked < 0 or picked >= contracts.size():
			return
		var contract: Dictionary = contracts[picked]
		var result: Dictionary = RecruitmentFlow.report_translation_quality(
			app.store, str(contract.get("story_id", "")), str(contract.get("language", "")),
			1, quality_note.text, str(app.current_user_label())
		)
		app.toast(str(result.get("message", "Không thể gửi báo cáo chất lượng.")))
		if bool(result.get("ok", false)):
			app._close_sheets()
	)


func _active_translation_contracts() -> Array:
	var out: Array = []
	for contract in app.store.translator_contracts():
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(contract.get("story_id", "")) != _story_id():
			continue
		out.append(contract)
	return out


func _open_quality_report_sheet(contracts: Array) -> void:
	var sheet: Dictionary = app.open_sheet("Báo lỗi chất lượng bản dịch", 540.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap("Báo cáo đi thẳng tới tác giả giữ hợp đồng để xem xét giữ lại kèm cảnh cáo hoặc chấm dứt hợp đồng. Bản dịch vi phạm không hoàn tiền mở chương.", 9, UiKit.INK_2))
	var language_pick := OptionButton.new()
	language_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for contract in contracts:
		language_pick.add_item("%s · %s" % [str(contract.get("language_name", contract.get("language", ""))), str(contract.get("translator", "Dịch giả"))])
	box.add_child(language_pick)
	var chapter_row := HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 8)
	chapter_row.add_child(UiKit.label("Chương", 9, UiKit.MUTED))
	var chapter_input := SpinBox.new()
	chapter_input.min_value = 1
	chapter_input.max_value = maxi(1, app.store.chapters_of(_story_id()).size())
	chapter_input.step = 1
	chapter_input.value = 1
	chapter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapter_row.add_child(chapter_input)
	box.add_child(chapter_row)
	box.add_child(UiKit.label("Mô tả lỗi: sai nghĩa, xưng hô, câu máy, thuật ngữ…", 9, UiKit.MUTED))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 96)
	note.placeholder_text = "Nêu câu gốc, câu dịch và vì sao chưa đạt…"
	box.add_child(note)
	var submit := UiKit.button("Gửi báo cáo tới tác giả", true, 10)
	submit.pressed.connect(func() -> void:
		var index := language_pick.selected
		if index < 0 or index >= contracts.size():
			return
		var contract: Dictionary = contracts[index]
		var result: Dictionary = RecruitmentFlow.report_translation_quality(
			app.store, str(contract.get("story_id", "")), str(contract.get("language", "")),
			int(chapter_input.value), note.text, "Độc giả"
		)
		app.toast(str(result.get("message", "Không thể gửi báo cáo chất lượng.")))
		if bool(result.get("ok", false)):
			app._close_sheets()
	)
	footer.add_child(submit)
	var cancel := UiKit.ghost_button("Huỷ", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)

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
