class_name MStoryDetailView
extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")
const CHAT_TYPES := preload("res://scripts/story_chat_types.gd")
const CHAT_ENGINE := preload("res://scripts/story_chat_engine.gd")
const CHAT_STATE := preload("res://scripts/story_chat_state.gd")
const CHAT_UI := preload("res://scripts/mobile/story_chat_components.gd")
const STAKE_LIVE := preload("res://scripts/mobile/stake_live_quote.gd")

const CHAPTERS_PER_PAGE := 10
const VISIBLE_CHAPTER_PAGES := 5

var app: Control
var slug := ""
var story: Dictionary = {}
var edition_code := "vi"
var chapter_page := 1
var detail_engine := StoryDetailEngine.new()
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
	chapter_page = 1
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
	back.pressed.connect(func() -> void: app.go_back())
	column.add_child(back)
	for section in [_build_header(), _build_edition_switcher(), _build_actions(), _build_chapters(), _build_report()]:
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
	var format_badge := UiKit.badge("%s · %s · khóa" % [detail_engine.format_code(story), detail_engine.format_label(story)], UiKit.INK_2, UiKit.PAPER_DEEP)
	format_badge.tooltip_text = "Định dạng đã khóa sau xuất bản."
	badges.add_child(format_badge)
	info.add_child(badges)
	var title := UiKit.label(str(story.get("title", "")), 21, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(_build_author_row())
	info.add_child(_build_meta_line())
	var total_reads: int = app.read_stats.total_of(_story_id())
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 16)
	for pair in [[ReadStatsEngine.format_reads(total_reads), "lượt đọc"]]:
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", 0)
		item.add_child(UiKit.label(str(pair[0]), 12, UiKit.INK, true))
		item.add_child(UiKit.label(str(pair[1]), 8, UiKit.MUTED))
		stats.add_child(item)
	info.add_child(stats)
	info.add_child(MobileUi.stake_line(app, _story_id(), 8, UiKit.GOLD))
	var synopsis := UiKit.wrap(str(story.get("synopsis", "")), 10, UiKit.INK_2)
	box.add_child(synopsis)
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 5)
	tags.add_theme_constant_override("v_separation", 5)
	for tag in story.get("tags", []): tags.add_child(UiKit.badge("#" + str(tag), UiKit.MUTED, UiKit.PAPER_2))
	box.add_child(tags)
	return box


func _build_author_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var author_name := str(story.get("author", "Tác giả"))
	var profile: Dictionary = app.store.author_profile(author_name)
	var identity := HBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 7)
	identity.tooltip_text = "Mở hồ sơ tác giả"
	identity.add_child(MobileUi.avatar(author_name, Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT), 28, 11))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 1)
	var name_row := HFlowContainer.new()
	name_row.add_theme_constant_override("h_separation", 4)
	name_row.add_theme_constant_override("v_separation", 3)
	name_row.add_child(UiKit.label(author_name, 10, UiKit.INK, true))
	if bool(profile.get("verified", false)):
		name_row.add_child(MobileUi.verified_badge("XÁC THỰC", 5))
	info.add_child(name_row)
	var handle := str(profile.get("handle", ""))
	info.add_child(UiKit.wrap("%s · %s theo dõi" % [handle if not handle.is_empty() else "InkBay", MobileUi.followers(int(profile.get("followers", 0)))], 7, UiKit.MUTED))
	identity.add_child(info)
	MobileUi.press(identity, func() -> void: _open_author_profile())
	row.add_child(identity)
	var follow := AuthorProfileSheet.follow_button(app.store, author_name)
	follow.pressed.connect(func() -> void:
		var following: bool = app.store.is_following(author_name)
		app.toast(("Đang theo dõi %s · không phát sinh INK" if following else "Đã bỏ theo dõi %s") % author_name)
	)
	row.add_child(follow)
	return row


func _build_meta_line() -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	var original := UiKit.chip("Bản gốc · %s" % detail_engine.source_language_label(story), edition_code == "vi", 7)
	original.pressed.connect(func() -> void: _select_edition("vi"))
	flow.add_child(original)
	flow.add_child(UiKit.badge(AppLanguage.t(_publication_label()), UiKit.OK, UiKit.OK_SOFT))
	flow.add_child(StoryOriginComponents.origin_badge(story))
	flow.add_child(UiKit.badge(detail_engine.translation_count_label(_story_id()), UiKit.GOLD, UiKit.WARN_BG))
	return flow


func _open_author_profile() -> void:
	var author_name := str(story.get("author", ""))
	AuthorProfileSheet.open(app, author_name, _story_id())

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
	column.add_child(UiKit.label("Ngôn ngữ bản dịch", 10, UiKit.INK, true))
	var choices := HFlowContainer.new()
	choices.add_theme_constant_override("h_separation", 5)
	choices.add_theme_constant_override("v_separation", 5)
	for edition in detail_engine.editions_for_story(_story_id()):
		if bool(edition.get("is_original", false)):
			continue
		var code := str(edition.get("code", "vi"))
		var label := AppLanguage.tf("%s · %s · %d ch.", [str(edition.get("language_label", "")), AppLanguage.t(str(edition.get("translator", "Cộng tác viên"))), (edition.get("chapters", []) as Array).size()])
		var chip := UiKit.chip(label, code == edition_code, 8)
		chip.pressed.connect(func() -> void: _select_edition(code))
		choices.add_child(chip)
	column.add_child(choices)
	if choices.get_child_count() == 0:
		column.add_child(UiKit.wrap("Chưa có bản dịch được dịch giả xuất bản.", 8, UiKit.MUTED))
	var current := detail_engine.edition_by_code(_story_id(), edition_code)
	if bool(current.get("is_original", false)):
		column.add_child(UiKit.wrap("Đang xem bản gốc · bản gốc không nằm trong danh sách bản dịch.", 8, UiKit.MUTED))
	else:
		column.add_child(UiKit.wrap("Bản dịch bởi %s" % str(current.get("translator", "Cộng tác viên")), 8, UiKit.MUTED))
	return card

func _select_edition(code: String) -> void:
	var edition := detail_engine.edition_by_code(_story_id(), code)
	var progress: Dictionary = app.store.progress_of(_story_id())
	var chapters: Array = edition.get("chapters", [])
	if not progress.is_empty() and int(progress.get("chapter", 1)) > chapters.size() and not chapters.is_empty():
		app.toast("Bản dịch mới có %d chương · đã đưa vị trí đọc về chương %d." % [chapters.size(), chapters.size()])
	chapter_page = 1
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
	var split_blocked := false
	if not next_chapter.is_empty():
		if access == "locked":
			if not app.wallet_state.chapter_split_ready(next_chapter):
				split_blocked = true
				action_text = "Chưa chốt tỷ lệ chia"
			else:
				action_text = "Mở khóa chương %d · %d INK" % [next_index, detail_engine.effective_chapter_price(story, next_chapter)]
		elif progress.is_empty():
			action_text = "Bắt đầu đọc chương %d" % next_index
		else:
			action_text = "Đọc tiếp chương %d" % next_index
	var primary := UiKit.button(action_text, true, 11)
	primary.custom_minimum_size = Vector2(0, 40)
	primary.disabled = next_chapter.is_empty() or split_blocked
	primary.pressed.connect(func() -> void: _read_or_unlock(next_chapter))
	column.add_child(primary)
	if split_blocked:
		column.add_child(UiKit.wrap("Bản dịch chưa có tỷ lệ chia do tác giả chốt trong tin tuyển nên chưa thể mở khóa.", 8, UiKit.MUTED))
	## Quyền stake theo tài khoản đang đăng nhập.
	var eligibility: Dictionary = app.story_staking.can_stake_story(_story_id(), _stake_actor_id())
	var stake_ok := bool(eligibility.get("ok", false))
	var stake_note := StoryStakingEngine.reason_text(eligibility)
	column.add_child(CHAT_UI.action_row(
		app.store.is_saved(_story_id()),
		stake_ok,
		AppLanguage.t(stake_note),
		func() -> void: _toggle_save_story(),
		func() -> void: _open_stake_sheet(),
		func() -> void: _open_community_chat()
	))
	column.add_child(CHAT_UI.community_line(_chat_room()))
	if not stake_ok:
		column.add_child(UiKit.wrap(AppLanguage.t(stake_note), 8, UiKit.WARN_INK))
	return column


func _toggle_save_story() -> void:
	var now_saved: bool = app.store.toggle_save(_story_id())
	app.toast("Đã lưu vào Tủ sách" if now_saved else "Đã bỏ lưu truyện")
	app.show_story(slug, edition_code)


func _viewer_id() -> String:
	return CHAT_STATE.viewer_id(str(app.current_user_id))


func _stake_actor_id() -> String:
	return str(app.current_user_id)


func _viewer_name() -> String:
	var viewer_id := _viewer_id()
	if viewer_id == _chat_author_id():
		return str(story.get("author", "Tác giả"))
	var account_names: Variant = app.store.get("simulation_account_names")
	if typeof(account_names) == TYPE_DICTIONARY and (account_names as Dictionary).has(viewer_id):
		return str((account_names as Dictionary)[viewer_id])
	for language in app.store.translator_languages_for_story(_story_id()):
		var translator_name := str((language as Dictionary).get("translator", ""))
		if not translator_name.is_empty() and CHAT_TYPES.account_id_for_name(translator_name) == viewer_id:
			return translator_name
	if viewer_id == str(app.current_user_id):
		var current_name := str(app.store.get("creator_author", "")).strip_edges()
		if not current_name.is_empty():
			return current_name
	return CHAT_TYPES.display_name(viewer_id)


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
	return CHAT_STATE.ensure_story(story, _chat_author_id(), _translator_ids(), app.store)


func _read_or_unlock(chapter: Dictionary) -> void:
	if chapter.is_empty(): return
	if detail_engine.chapter_access(story, chapter) == "locked":
		if not app.wallet_state.chapter_split_ready(chapter):
			app.toast("Chưa chốt tỷ lệ chia cho bản dịch này nên chưa thể mở khóa.")
			return
		_open_unlock_sheet(chapter)
	else:
		app.show_reader(slug, int(chapter.get("index", 1)), false, edition_code)

func open_application_flow() -> void:
	app.show_translator_center("overview")
	app.toast("Chọn tin tuyển dụng tại Trung tâm dịch thuật để hoàn tất hồ sơ và bài dịch thử.")

func _build_chapters() -> Control:
	var edition := detail_engine.edition_by_code(_story_id(), edition_code)
	var chapters: Array = edition.get("chapters", [])
	var page_count := maxi(1, int(ceil(float(chapters.size()) / float(CHAPTERS_PER_PAGE))))
	chapter_page = clampi(chapter_page, 1, page_count)
	var free_count := 0
	for chapter in chapters:
		if detail_engine.chapter_access(story, chapter) in ["free", "author"]: free_count += 1
	var panel := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(0, 0, 0, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var head := MarginContainer.new()
	for key in ["margin_left", "margin_right"]: head.add_theme_constant_override(key, 14)
	for key in ["margin_top", "margin_bottom"]: head.add_theme_constant_override(key, 12)
	var title := UiKit.wrap("Mục lục · %s" % str(edition.get("language_label", "Tiếng Việt")), 13, UiKit.INK, true)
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
		var first_index := (chapter_page - 1) * CHAPTERS_PER_PAGE
		var end_index := mini(first_index + CHAPTERS_PER_PAGE, chapters.size())
		for index in range(first_index, end_index):
			box.add_child(_chapter_row(chapters[index]))
		if page_count > 1:
			box.add_child(_chapter_pagination(page_count))
	return panel


func _chapter_pagination(page_count: int) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 5)
	controls.add_theme_constant_override("v_separation", 5)
	for page_number in range(1, mini(VISIBLE_CHAPTER_PAGES, page_count) + 1):
		var page_button := UiKit.chip(str(page_number), page_number == chapter_page, 8)
		page_button.custom_minimum_size = Vector2(32, 30)
		page_button.pressed.connect(Callable(self, "_set_chapter_page").bind(page_number))
		controls.add_child(page_button)
	var last := UiKit.ghost_button("Cuối", 8)
	last.custom_minimum_size = Vector2(48, 30)
	last.pressed.connect(Callable(self, "_set_chapter_page").bind(page_count))
	controls.add_child(last)
	var choose := UiKit.ghost_button("Chọn trang", 8)
	choose.custom_minimum_size = Vector2(82, 30)
	choose.pressed.connect(Callable(self, "_open_chapter_page_picker").bind(page_count))
	controls.add_child(choose)
	column.add_child(controls)
	var page_label := UiKit.label("Trang %d / %d" % [chapter_page, page_count], 8, UiKit.MUTED)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(page_label)
	return column


func _set_chapter_page(page_number: int) -> void:
	chapter_page = maxi(1, page_number)
	_render()


func _open_chapter_page_picker(page_count: int) -> void:
	var sheet: Dictionary = app.open_sheet("Chọn trang mục lục", 360.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap("Nhập số trang từ 1 đến %d." % page_count, 9, UiKit.MUTED))
	var page_input := SpinBox.new()
	page_input.min_value = 1
	page_input.max_value = page_count
	page_input.step = 1
	page_input.rounded = true
	page_input.value = chapter_page
	page_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(page_input)
	var go := UiKit.button("Đi đến trang", true, 10)
	go.pressed.connect(func() -> void:
		var target := int(page_input.value)
		app.close_sheet()
		_set_chapter_page(target)
	)
	footer.add_child(go)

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
	var images: Array = chapter.get("images", [])
	if str(story.get("format", "")).to_upper() == "COMIC" and not images.is_empty():
		content.add_child(UiKit.label("%d trang ảnh" % images.size(), 8, UiKit.MUTED))
	var state: PanelContainer
	match access:
		"free": state = UiKit.badge("Miễn phí", UiKit.OK, UiKit.OK_SOFT)
		"unlocked": state = UiKit.badge("Đã mở khóa", UiKit.OK, UiKit.OK_SOFT)
		"author": state = UiKit.badge("Tác phẩm của bạn", UiKit.OK, UiKit.OK_SOFT)
		_: state = UiKit.badge("%s INK" % UiKit.token(price), UiKit.WARN_INK, UiKit.WARN_BG)
	content.add_child(state)
	var chapter_copy := chapter.duplicate(true)
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_read_or_unlock(chapter_copy)
	)
	return row

func _open_unlock_sheet(chapter: Dictionary) -> void:
	if not app.wallet_state.chapter_split_ready(chapter):
		app.toast("Chưa chốt tỷ lệ chia cho bản dịch này nên chưa thể mở khóa.")
		return
	var price := detail_engine.effective_chapter_price(story, chapter)
	var sheet: Dictionary = app.open_sheet("Mở khóa chương bằng INK", 430.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap("Chương %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", "Chương mới"))], 13, UiKit.INK, true))
	box.add_child(UiKit.label("%s INK" % UiKit.token(price), 19, UiKit.ACCENT, true))
	if detail_engine.has_position(_story_id()):
		var base := int(ceilf(float(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK))))
		box.add_child(UiKit.wrap("Đã áp dụng ưu đãi stake 15% · giá gốc %s INK." % UiKit.token(base), 8, UiKit.OK))
	var balance := UiKit.wrap("Khả dụng %s INK" % UiKit.token(app.wallet_state.available_leaf), 8, UiKit.MUTED)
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
	section.add_child(UiKit.wrap("Tin nhắn gần đây", 10, UiKit.INK, true))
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
	chat_input.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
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
	footer.add_child(UiKit.wrap("Tin nhắn chỉ để giao lưu cộng đồng, không phát sinh INK.", 7, UiKit.MUTED))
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
		chat_header_box.add_child(CHAT_UI.room_header(story, chat_room, role))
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
	var room_before := chat_room.duplicate(true)
	var result: Dictionary = CHAT_ENGINE.set_pinned(chat_room, chat_viewer_id, chat_author_id, message_id, pinned)
	app.toast(str(result.get("message", "Không đổi được trạng thái ghim.")))
	if bool(result.get("ok", false)):
		if not CHAT_STATE.persist(app.store):
			CHAT_STATE.restore_room(_story_id(), room_before, app.store)
			app.toast("Không lưu được thay đổi ghim vào phòng chat.")
		_refresh_chat()


func _send_chat_message(text: String) -> void:
	chat_room = _chat_room()
	if chat_room.is_empty():
		app.toast("Không tìm thấy phòng cộng đồng của truyện này.")
		return
	chat_viewer_id = _viewer_id()
	chat_author_id = _chat_author_id()
	var room_before_send := chat_room.duplicate(true)
	var sender := {
		"id": chat_viewer_id,
		"name": _viewer_name(),
		"role": _viewer_role()
	}
	var result: Dictionary = CHAT_ENGINE.send_message(chat_room, sender, text, chat_reply_id, CHAT_STATE.now_minute())
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không gửi được tin nhắn.")))
		return
	if not CHAT_STATE.persist(app.store):
		CHAT_STATE.restore_room(_story_id(), room_before_send, app.store)
		app.toast("Không lưu được tin nhắn vào phòng chat. Hãy kiểm tra bộ nhớ ứng dụng rồi thử lại.")
		if is_instance_valid(chat_input):
			chat_input.text = text
		_refresh_chat()
		_scroll_chat_to_end()
		return
	if is_instance_valid(chat_input):
		chat_input.text = ""
	chat_reply_id = ""
	_refresh_chat()
	_scroll_chat_to_end()
	app.toast("Đã gửi tin nhắn · không phát sinh INK.")


func _pin_latest_author() -> void:
	var room := _chat_room()
	var room_before := room.duplicate(true)
	var latest := CHAT_ENGINE.latest_author_message(room, _chat_author_id())
	if latest.is_empty():
		app.toast("Chưa có tin nhắn nào của tác giả để ghim.")
		return
	var result: Dictionary = CHAT_ENGINE.set_pinned(room, _viewer_id(), _chat_author_id(), str(latest.get("id", "")), not bool(latest.get("pinned", false)))
	app.toast(str(result.get("message", "Không đổi được trạng thái ghim.")))
	if bool(result.get("ok", false)):
		if not CHAT_STATE.persist(app.store):
			CHAT_STATE.restore_room(_story_id(), room_before, app.store)
			app.toast("Không lưu được thay đổi ghim vào phòng chat.")
		if is_instance_valid(chat_messages_box):
			_refresh_chat()


func _scroll_chat_to_end() -> void:
	await app.get_tree().process_frame
	if is_instance_valid(chat_scroll):
		chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)


func _open_stake_sheet() -> void:
	var eligibility: Dictionary = app.story_staking.can_stake_story(_story_id(), _stake_actor_id())
	if not bool(eligibility.get("ok", false)):
		app.toast(AppLanguage.t(StoryStakingEngine.reason_text(eligibility)))
		return
	var amount_input := _line_edit("100")
	var days_input := _line_edit("30")
	var sheet: Dictionary = app.open_sheet("Stake INK vào truyện", 700.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.wrap(str(story.get("title", "")), 14, UiKit.INK, true))
	var stake_guide := HBoxContainer.new()
	var stake_fill := Control.new()
	stake_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stake_guide.add_child(stake_fill)
	stake_guide.add_child(ExplainComponents.info_button(app, "stake"))
	box.add_child(stake_guide)
	box.add_child(UiKit.label("Số INK stake", 8, UiKit.MUTED))
	box.add_child(amount_input)
	var amount_preset_entries: Array = []
	var amount_presets := HFlowContainer.new()
	for value in [50, 100, 250, 500]:
		var button := UiKit.chip("%d INK" % int(value), false, 8)
		amount_preset_entries.append({"button": button, "value": int(value)})
		amount_presets.add_child(button)
	box.add_child(amount_presets)
	box.add_child(UiKit.label("Kỳ hạn stake", 8, UiKit.MUTED))
	box.add_child(days_input)
	var duration_preset_entries: Array = []
	var duration_presets := HFlowContainer.new()
	for value in [30, 60, 90, 180]:
		var days := int(value)
		var chip := UiKit.chip("%d ngày - %.1fx" % [days, app.story_staking.duration_multiplier(days)], false, 8)
		duration_preset_entries.append({"button": chip, "value": days})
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
	for label in [amount_label, score_label, rank_label, due_label, UiKit.wrap("Hoàn lại 100% INK gốc · không lãi, không thưởng ảo.", 8, UiKit.OK)]: quote_box.add_child(label)
	box.add_child(quote)
	var active: Array = app.story_staking.my_active_positions()
	for position in active:
		if str(position.get("story_id", "")) == _story_id():
			box.add_child(UiKit.wrap("Đang khóa %s INK · tự hoàn %s" % [UiKit.token(float(position.get("amount_leaf", 0.0))), app.story_staking.time_label(int(position.get("unlock_at", 0)))], 8, UiKit.MUTED))
	var topup_notice := UiKit.wrap("Thiếu INK khả dụng? Nạp thêm INK vào ví để tiếp tục stake.", 8, UiKit.MUTED)
	topup_notice.visible = false
	box.add_child(topup_notice)
	var topup := UiKit.ghost_button("Nạp thêm INK", 9)
	topup.visible = false
	topup.pressed.connect(func() -> void:
		app._close_sheets()
		app.open_wallet_deposit()
	)
	box.add_child(topup)
	var confirm := UiKit.button("Xác nhận stake", true, 10)
	confirm.pressed.connect(func() -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var result: Dictionary = app.story_staking.create_stake(_story_id(), amount, days, "reader", app.current_user_label(), _stake_actor_id())
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không tạo được vị thế stake.")))
			return
		app._close_sheets()
		app.toast("Đã stake %s INK · tự hoàn đủ sau %d ngày." % [UiKit.token(amount), days])
		app.show_story(slug, edition_code)
	)
	footer.add_child(confirm)
	var update_quote: Callable
	update_quote = func(_value: String = "") -> void:
		var amount: float = app.story_staking.normalize_amount(WalletTypes.parse_amount(amount_input.text))
		var days := int(round(WalletTypes.parse_amount(days_input.text)))
		var safe_days: int = clampi(days, StoryStakingEngine.MIN_DURATION_DAYS, StoryStakingEngine.MAX_DURATION_DAYS)
		var valid: bool = amount > 0.0 and days >= StoryStakingEngine.MIN_DURATION_DAYS and days <= StoryStakingEngine.MAX_DURATION_DAYS
		var multiplier: float = app.story_staking.duration_multiplier(safe_days)
		var boost: float = app.story_staking.boost_score(amount, safe_days)
		var due: int = app.story_staking.simulated_now + safe_days * 86400
		amount_label.text = AppLanguage.tf("Khóa %s INK trong %d ngày", [UiKit.token(amount), safe_days])
		score_label.text = AppLanguage.tf("Boost Score +%.1f sau stake", [boost])
		rank_label.text = AppLanguage.tf("Hệ số %.1fx · thứ hạng dự kiến #%d", [multiplier, app.story_staking.projected_rank(_story_id(), amount, safe_days, "reader")])
		due_label.text = AppLanguage.tf("Tự động hoàn 100%% %s INK · %s", [UiKit.token(amount), app.story_staking.time_label(due)])
		var available_balance: float = float(app.wallet_state.available_leaf)
		var insufficient_balance: bool = amount > available_balance
		confirm.disabled = not valid or insufficient_balance
		topup_notice.visible = amount > 0.0 and insufficient_balance
		topup.visible = amount > 0.0 and insufficient_balance
	for preset_entry in amount_preset_entries:
		var button: Button = preset_entry["button"]
		button.pressed.connect(_apply_stake_preset.bind(amount_input, str(preset_entry["value"]), update_quote))
	for preset_entry in duration_preset_entries:
		var button: Button = preset_entry["button"]
		button.pressed.connect(_apply_stake_preset.bind(days_input, str(preset_entry["value"]), update_quote))
	amount_input.text_changed.connect(update_quote)
	days_input.text_changed.connect(update_quote)
	update_quote.call()
	var live_quote := STAKE_LIVE.new()
	box.add_child(live_quote)
	live_quote.setup(amount_input, days_input, update_quote)

func _apply_stake_preset(input: LineEdit, value: String, update_quote: Callable) -> void:
	input.text = value
	update_quote.call()

func _build_report() -> Control:
	var box := VBoxContainer.new()
	var contracts := _active_translation_contracts()
	if contracts.is_empty():
		box.visible = false
		return box
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var quality := UiKit.ghost_button("Tố cáo bản dịch", 9)
	quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quality.pressed.connect(func() -> void: _open_quality_report_sheet(contracts))
	row.add_child(quality)
	box.add_child(row)
	box.add_child(UiKit.wrap("Nội dung có watermark theo phiên đọc.", 8, UiKit.MUTED))
	return box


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
	box.add_child(UiKit.wrap("Tố cáo đi vào trung tâm kiểm duyệt: cọc 20 INK, gom trọn 30 ngày, hết hạn có từ 5 độc giả trở lên mới sang hội đồng mù Cấp 1 (%dh/suất). Chỉ khi hội đồng kết luận đúng vi phạm và dịch giả không khiếu nại thắng thì tác giả mới nhận vụ việc để nhắc nhở hoặc chấm dứt hợp đồng. Không hoàn tiền mở chương." % ReportCenterTypes.PANEL_ASSIGNMENT_HOURS, 9, UiKit.INK_2))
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
	box.add_child(UiKit.label("Lý do tố cáo", 9, UiKit.MUTED))
	var reason_pick := {"kind": "quality"}
	var reason_flow := HFlowContainer.new()
	var reason_holder := VBoxContainer.new()
	reason_flow.add_theme_constant_override("h_separation", 5)
	reason_flow.add_theme_constant_override("v_separation", 5)
	var quality_chip := UiKit.chip("Chất lượng bản dịch", true, 8)
	var other_chip := UiKit.chip("Khác", false, 8)
	quality_chip.pressed.connect(func() -> void:
		reason_pick["kind"] = "quality"
		UiKit.set_chip_state(quality_chip, true)
		UiKit.set_chip_state(other_chip, false)
		reason_holder.visible = false
	)
	other_chip.pressed.connect(func() -> void:
		reason_pick["kind"] = "other"
		UiKit.set_chip_state(quality_chip, false)
		UiKit.set_chip_state(other_chip, true)
		reason_holder.visible = true
	)
	reason_flow.add_child(quality_chip)
	reason_flow.add_child(other_chip)
	box.add_child(reason_flow)
	reason_holder.add_child(UiKit.label("Lý do khác · tối thiểu 8 ký tự", 9, UiKit.MUTED))
	var reason_input := _line_edit("")
	reason_input.placeholder_text = "Nêu lý do tố cáo khác ngoài chất lượng bản dịch…"
	reason_holder.add_child(reason_input)
	reason_holder.visible = false
	box.add_child(reason_holder)
	box.add_child(UiKit.label("Mô tả lỗi: sai nghĩa, xưng hô, câu máy, thuật ngữ…", 9, UiKit.MUTED))
	var note := TextEdit.new()
	note.custom_minimum_size = Vector2(0, 96)
	note.placeholder_text = "Nêu câu gốc, câu dịch và vì sao chưa đạt…"
	box.add_child(note)
	box.add_child(UiKit.wrap("Nếu vụ trước kết thúc trung lập, chỉ gửi lại sau 30 ngày với bằng chứng mới. Kiểm tra tự động chỉ phát hiện nội dung trùng sau chuẩn hóa chữ hoa/thường và khoảng trắng.", 7, UiKit.MUTED))
	var submit := UiKit.button("Gửi tố cáo bản dịch", true, 10)
	submit.pressed.connect(func() -> void:
		var index := language_pick.selected
		if index < 0 or index >= contracts.size():
			return
		var contract: Dictionary = contracts[index]
		var custom_reason := reason_input.text if str(reason_pick["kind"]) == "other" else ""
		var result: Dictionary = app.report_center.submit_translation_report(
			str(contract.get("story_id", "")), str(contract.get("language", "")),
			int(chapter_input.value), note.text, "Độc giả", "story_detail", custom_reason
		)
		app.toast(str(result.get("message", "Không thể gửi báo cáo chất lượng.")))
		if bool(result.get("ok", false)):
			app.refresh_wallet()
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
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 9, UiKit.LINE, 1, Vector4(9, 6, 9, 6)))
	return input

func _story_id() -> String:
	return str(story.get("id", ""))
