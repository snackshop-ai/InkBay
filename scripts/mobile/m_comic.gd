class_name MComicView
extends Control

## Phân hệ Truyện tranh: chuẩn kích thước ảnh, bài test dịch 10 ảnh do tác giả chọn,
## cọc 200 INK, chốt tối đa 1 dịch giả/ngôn ngữ, hàng chờ 30 ngày, trình đọc,
## thống kê lượt đọc và tố cáo tách 2 luồng. Không nhánh nào tự tạo INK.

const TYPES = preload("res://scripts/comic_types.gd")
const ENGINE = preload("res://scripts/comic_engine.gd")
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const ORIGIN = preload("res://scripts/story_origin_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")
const RECRUIT = preload("res://scripts/recruitment_flow_state.gd")

const SECTIONS := [
	["upload", "Đăng ảnh"],
	["test", "Chọn 10 ảnh"],
	["jobs", "Ứng tuyển"],
	["review", "Duyệt"],
	["waitlist", "Hàng chờ"],
	["reader", "Trình đọc"]
]

var app: Control
var state: ComicState
var section := "upload"
var page_scroll: ScrollContainer
var test_story_id := "c1"
var test_chapter := 1
var reader_story_id := "c1"
var reader_chapter := 1
var apply_note := ""


func build(p_app: Control, tab: String = "upload", slug: String = "", chapter: int = 1) -> void:
	app = p_app
	state = app.comic_state
	if app.report_center != null:
		app.report_center.set_current_user(str(app.current_user_id))
	section = tab
	if not _is_section(section):
		section = "upload"
	if not slug.is_empty():
		var story: Dictionary = app.store.comic_by_slug(slug)
		if not story.is_empty():
			reader_story_id = str(story.get("id", "c1"))
			test_story_id = reader_story_id
			reader_chapter = maxi(1, chapter)
			test_chapter = maxi(1, chapter)
	_render()


func _is_section(key: String) -> bool:
	for entry in SECTIONS:
		if str(entry[0]) == key:
			return true
	return false


# ---------------------------------------------------------------- khung màn hình

func _render() -> void:
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 8, 30)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
	col.add_child(_header_card())
	col.add_child(_tab_bar())
	match section:
		"test":
			col.add_child(ComicComponents.test_panel(app, state, self))
		"jobs":
			col.add_child(ComicComponents.job_feed(app, state, self))
		"review":
			col.add_child(ComicComponents.review_panel(app, state, self))
		"waitlist":
			col.add_child(ComicComponents.waitlist_tracker(app, state, self))
		"reader":
			_build_reader(col)
		_:
			col.add_child(ComicComponents.upload_panel(app, state, self))
	col.add_child(UI.rule_note(TYPES.ECONOMY_NOTE + " Lượt đọc, bài test và tố cáo không tạo INK mới.", "gold"))
	app.set_sim_groups(self, ComicComponents.simulator_groups(app, state, self))
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var back := UiKit.ghost_button("‹  Studio", 10)
	back.pressed.connect(func() -> void: app.show_studio())
	row.add_child(back)
	row.add_child(UiKit.spacer())
	var center := UiKit.ghost_button("Trung tâm Dịch giả", 9)
	center.pressed.connect(func() -> void: app.show_translator_center("overview"))
	row.add_child(center)
	return row


func _header_card() -> Control:
	var badges: Dictionary = state.badge_state()
	var pairs: Array = state.active_pairs()
	var card := UiKit.panel(UiKit.PINE, 16, Color("#536b5c"), 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("TRUYỆN TRANH", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("%d bộ · %d đơn" % [state.comics().size(), state.posts().size()], 8, Color(0.96, 0.92, 0.85, 0.7)))
	col.add_child(head)
	col.add_child(UiKit.wrap("Phân hệ Truyện tranh", 19, UiKit.CREAM, true))
	col.add_child(UiKit.label("Ảnh chuẩn 1080px · bài test 10 ảnh · cọc 200 INK · hàng chờ 30 ngày", 8, Color(0.96, 0.92, 0.85, 0.7)))
	var role_flow := HFlowContainer.new()
	role_flow.add_theme_constant_override("h_separation", 5)
	role_flow.add_theme_constant_override("v_separation", 5)
	var author_on := bool(badges.get("author", false))
	var translator_on := bool(badges.get("translator", false))
	var moderation_locked := bool(badges.get("moderation_locked", false))
	role_flow.add_child(UiKit.badge("TÁC GIẢ: ĐANG HOẠT ĐỘNG" if author_on else "TÁC GIẢ: CHƯA BẬT", UiKit.GOLD_BRIGHT if author_on else UiKit.CREAM, Color(1, 1, 1, 0.08)))
	role_flow.add_child(UiKit.badge("DỊCH GIẢ: %s" % str(badges.get("pairs_label", "CHƯA CÓ CHỨNG CHỈ")), UiKit.CREAM, Color(1, 1, 1, 0.08)))
	role_flow.add_child(UiKit.badge("KIỂM DUYỆT: ĐÃ KHÓA" if moderation_locked else "KIỂM DUYỆT: MỞ", UiKit.WARN_BG if moderation_locked else Color("#9fd4b4"), Color(1, 1, 1, 0.08)))
	col.add_child(role_flow)
	if pairs.is_empty():
		col.add_child(UiKit.wrap("Bạn chưa có Chứng chỉ Dịch giả ACTIVE nên danh sách đơn đang trống. Thi chứng chỉ trong Trung tâm Dịch giả để mở đơn khớp ngôn ngữ.", 8, Color(0.96, 0.88, 0.78, 0.9)))
	else:
		col.add_child(UiKit.wrap("Chỉ hiển thị đơn ứng tuyển khớp với ngôn ngữ trên chứng chỉ của bạn.", 8, Color(0.96, 0.92, 0.85, 0.72)))
	return card


func _tab_bar() -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for entry in SECTIONS:
		var key := str(entry[0])
		var chip := UiKit.chip(str(entry[1]), key == section, 8)
		chip.pressed.connect(func() -> void: go(key))
		flow.add_child(chip)
	return flow

# ---------------------------------------------------------------- trình đọc

func _build_reader(col: VBoxContainer) -> void:
	var comics: Array = state.comics()
	if comics.is_empty():
		col.add_child(UI.empty_state("Chưa có truyện tranh", "Đăng truyện tranh ở tab Đăng ảnh để mở trình đọc truyện tranh."))
		return
	var pick := UI.card(Vector4(12, 10, 12, 10), UITokens.SURFACE_ALT)
	var pick_col := VBoxContainer.new()
	pick_col.add_theme_constant_override("separation", 6)
	pick.add_child(pick_col)
	pick_col.add_child(UiKit.tracked("CHỌN BỘ TRUYỆN TRANH", 7, UiKit.MUTED, 1))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for raw in comics:
		var story: Dictionary = raw
		var story_slug := str(story.get("slug", ""))
		var chip := UiKit.chip(str(story.get("title", "")), str(story.get("id", "")) == reader_story_id, 8)
		chip.pressed.connect(func() -> void: open_comic_reader(story_slug, 1))
		flow.add_child(chip)
	pick_col.add_child(flow)
	col.add_child(pick)
	var story: Dictionary = state.comic(reader_story_id)
	if story.is_empty():
		var first: Dictionary = comics[0]
		reader_story_id = str(first.get("id", "c1"))
		story = first
	col.add_child(ComicComponents.reader_view(app, state, self, story, reader_chapter))


# ---------------------------------------------------------------- điều hướng & đăng truyện

func go(key: String) -> void:
	section = key
	if not _is_section(section):
		section = "upload"
	_render()


func refresh() -> void:
	_render()


func set_origin(key: String) -> void:
	state.draft_origin = key
	_render()


func remove_upload_image(image_id: String) -> void:
	state.remove_upload_image(image_id)
	_render()


func check_upload() -> void:
	var check: Dictionary = state.upload_check()
	app.toast(str(check.get("message", "")))
	_render()


func fix_upload() -> void:
	state.fix_upload_images()
	var spec: Dictionary = state.image_spec()
	app.toast("Đã đưa toàn bộ ảnh lỗi về chuẩn %dpx, dưới %.0f MB." % [int(spec.get("target_width", 1080)), float(spec.get("max_kb", 4096)) / 1024.0])
	_render()


func add_bad_image() -> void:
	state.add_bad_upload_image()
	app.toast("Đã thêm ảnh 640×960 để kiểm tra bộ chặn kích thước.")
	_render()


func publish_now() -> void:
	var res: Dictionary = state.publish()
	app.toast(str(res.get("message", "")))
	if bool(res.get("ok", false)):
		app.refresh_wallet()
		var comic_data: Dictionary = res.get("comic", {})
		if not comic_data.is_empty():
			reader_story_id = str(comic_data.get("id", reader_story_id))
			reader_chapter = 1
		section = "reader"
	_render()


func sim_deposit() -> void:
	var res: Dictionary = app.wallet_state.deposit_from_pi(5.0)
	app.toast(str(res.get("message", "Đã nạp 5 Pi vào ví.")))
	app.refresh_wallet()
	_render()


func open_comic_reader(slug: String, chapter_index: int) -> void:
	var story: Dictionary = app.store.comic_by_slug(slug)
	if story.is_empty():
		app.toast("Không tìm thấy truyện tranh.")
		return
	reader_story_id = str(story.get("id", ""))
	reader_chapter = maxi(1, chapter_index)
	section = "reader"
	_render()


# ---------------------------------------------------------------- bài test 10 ảnh

func select_comic(story_id: String, chapter_index: int) -> void:
	test_story_id = story_id
	test_chapter = maxi(1, chapter_index)
	_render()


func select_chapter(index: int) -> void:
	test_chapter = maxi(1, index)
	_render()


func toggle_test_image(image_id: String) -> void:
	state.toggle_test_image(test_story_id, test_chapter, image_id)
	_render()


func save_selection() -> void:
	var ids: Array = ComicComponents.selection_ids(state, test_story_id, test_chapter)
	var res: Dictionary = state.set_selection(test_story_id, test_chapter, ids)
	app.toast(str(res.get("message", "")))
	_render()


func clear_selection() -> void:
	var res: Dictionary = state.clear_selection(test_story_id, test_chapter)
	app.toast(str(res.get("message", "")))
	_render()


func select_reader_chapter(index: int) -> void:
	reader_chapter = maxi(1, index)
	_render()


func record_read() -> void:
	var chapter: Dictionary = state.chapter(reader_story_id, reader_chapter)
	if chapter.is_empty():
		app.toast("Chưa có chương để ghi lượt đọc.")
		return
	var res: Dictionary = app.read_stats.record_read(reader_story_id, "vi", str(chapter.get("id", "")), str(app.current_user_id))
	if bool(res.get("counted", false)):
		app.toast("Đã ghi 1 lượt đọc · tổng %s lượt." % ReadStatsEngine.format_reads(int(res.get("total_reads", 0))))
	else:
		app.toast("Bỏ qua lượt đọc trùng trong 120 giây để chống spam tải lại.")
	_render()


func unlock_chapter(chapter_index: int) -> void:
	var chapter: Dictionary = state.chapter(reader_story_id, chapter_index)
	if chapter.is_empty():
		app.toast("Không tìm thấy chương cần mở khóa.")
		return
	var res: Dictionary = app.wallet_state.unlock_chapter_leaf(chapter, float(chapter.get("price", 0)))
	app.toast(str(res.get("message", "")))
	if bool(res.get("ok", false)):
		app.refresh_wallet()
	_render()


# ---------------------------------------------------------------- hàng chờ & chất lượng

func advance_days(days: int) -> void:
	var expired: Array = state.advance_days(days)
	var refunded := 0.0
	for raw in expired:
		var row: Dictionary = raw
		refunded += float(row.get("refunded_ink", 0.0))
	if expired.is_empty():
		app.toast("Đã tua %d ngày · chưa có hồ sơ nào chạm hạn %d ngày." % [days, TYPES.WAITLIST_DAYS])
	else:
		app.toast("Đã tua %d ngày · %d hồ sơ hết hạn hàng chờ, hoàn %s INK." % [days, expired.size(), UiKit.token(refunded)])
	app.refresh_wallet()
	_render()


func quality_decision(case_id: String, terminate: bool) -> void:
	var note := "Chấm dứt hợp đồng do bản dịch dịch máy/lệch nghĩa kéo dài." if terminate else "Giữ hợp đồng kèm cảnh cáo và yêu cầu hiệu đính bản dịch."
	var res: Dictionary = RECRUIT.author_quality_decision(app.store, str(app.store.creator_author), case_id, terminate, note)
	app.toast(str(res.get("message", "")))
	_render()


func reset_demo() -> void:
	for raw in state.my_applications():
		var application: Dictionary = raw
		var app_id := str(application.get("id", ""))
		if str(application.get("status", "")) == TYPES.STATUS_ACCEPTED:
			continue
		if app.wallet_state.translator_application_stakes.has(app_id):
			app.wallet_state.refund_translator_application(app_id, "demo_reset")
	state.reset_demo()
	state.set_demo_cert("en-vi")
	app.refresh_wallet()
	app.toast("Đã đặt lại dữ liệu mẫu truyện tranh.")
	_render()

# ---------------------------------------------------------------- nộp bài & chấp nhận

func open_apply_sheet(post_id: String) -> void:
	var post: Dictionary = state.post_by_id(post_id)
	if post.is_empty():
		app.toast("Đơn tuyển dịch không còn tồn tại.")
		return
	var story_id := str(post.get("story_id", ""))
	var language := str(post.get("target_language", ""))
	var accepted := not state.accepted_name(story_id, language).is_empty()
	var check: Dictionary = ENGINE.validate_application(post, state.active_pairs(), app.wallet_state.available_leaf, state.viewer(), state.has_my_pending(post_id), accepted)
	apply_note = ""
	var sheet: Dictionary = app.open_sheet("Nộp bài test 10 ảnh · cọc %s INK" % UiKit.token(TYPES.APPLICANT_STAKE_INK), 650.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	var story: Dictionary = state.comic(story_id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge(ComicComponents.pair_label(post), UiKit.ACCENT, UiKit.ACCENT_SOFT))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.badge("BÀI TEST 10 ẢNH", UiKit.GOLD, UiKit.WARN_BG))
	body.add_child(head)
	body.add_child(UiKit.label(str(post.get("story_title", "")), 13, UiKit.INK, true))
	body.add_child(UiKit.label("Tác giả %s · %s" % [str(post.get("author", "")), ComicComponents.chapter_label(story, int(post.get("chapter_index", 1)))], 8, UiKit.MUTED))
	body.add_child(UiKit.tracked("10 ẢNH THỬ THÁCH DO TÁC GIẢ CHỌN", 7, UiKit.MUTED, 1))
	var chapter_images: Array = ENGINE.chapter_images(story, int(post.get("chapter_index", 1)))
	var selected_ids: Array = post.get("test_image_ids", [])
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for raw in chapter_images:
		var image: Dictionary = raw
		if not selected_ids.has(str(image.get("id", ""))):
			continue
		var tile := UiKit.panel(ComicComponents.tone_of(image), 7, UiKit.ACCENT_SOFT, 1, Vector4(2, 4, 2, 4))
		tile.custom_minimum_size = Vector2(0, 62)
		var mark := UiKit.label(str(image.get("label", "Trang")).replace("Trang ", "P"), 8, UiKit.CREAM, true)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(mark)
		grid.add_child(tile)
	body.add_child(grid)
	body.add_child(ComicComponents.field_label("Ghi chú bài test cho hội đồng bản ngữ (tối thiểu 12 ký tự)"))
	body.add_child(ComicComponents.text_edit("", "Cách xử lý thoại, xưng hô, sắc thái và thuật ngữ trên 10 ảnh…", 78, func(text: String) -> void: apply_note = text))
	body.add_child(UI.notice("Trừ %s INK từ Số dư khả dụng vào Cọc ứng tuyển (ESCROW_200_INK). Được nhận → khấu trừ vĩnh viễn để trả công hội đồng. Vào hàng chờ %d ngày → hết hạn hoàn đủ %s INK." % [UiKit.token(TYPES.APPLICANT_STAKE_INK), TYPES.WAITLIST_DAYS, UiKit.token(TYPES.APPLICANT_STAKE_INK)], "gold"))
	body.add_child(UI.notice(str(check.get("message", "")), "ok" if bool(check.get("ok", false)) else "warn"))
	var confirm := UiKit.button("Xác nhận nộp bài & cọc %s INK" % UiKit.token(TYPES.APPLICANT_STAKE_INK), true, 10)
	confirm.custom_minimum_size = Vector2(0, 40)
	confirm.disabled = not bool(check.get("ok", false))
	confirm.pressed.connect(func() -> void: _submit_application(post_id))
	footer.add_child(confirm)


func _submit_application(post_id: String) -> void:
	var res: Dictionary = state.apply(post_id, apply_note)
	app.toast(str(res.get("message", "")))
	if not bool(res.get("ok", false)):
		return
	app.close_sheet()
	app.refresh_wallet()
	section = "waitlist"
	_render()


func confirm_accept(application_id: String) -> void:
	var application: Dictionary = state.find_application(application_id)
	if application.is_empty():
		app.toast("Không tìm thấy hồ sơ ứng viên.")
		return
	var story_id := str(application.get("story_id", ""))
	var language := str(application.get("language", ""))
	var name := str(application.get("pen_name", "Ứng viên"))
	var candidates: Array = state.candidates(story_id, language)
	var sibling_count := maxi(0, candidates.size() - 1)
	var lines: Array = ENGINE.accept_preview(name, sibling_count)
	var from_waitlist := str(application.get("status", "")) == TYPES.STATUS_WAITLISTED
	var sheet_title := "Chọn từ hàng chờ · %s" if from_waitlist else "Chấp nhận 1 dịch giả · %s"
	var sheet: Dictionary = app.open_sheet(sheet_title % MARKET.language_short(language), 560.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label("%s · %s" % [str(application.get("story_title", "")), name], 13, UiKit.INK, true))
	for line in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiKit.label("◆", 8, UiKit.GOLD))
		row.add_child(UiKit.wrap(str(line), 9, UiKit.INK_2))
		body.add_child(row)
	body.add_child(UI.notice("Chỉ tối đa 1 dịch giả cho mỗi ngôn ngữ của bộ truyện tranh. Khoản cọc của người không được chọn vẫn nằm nguyên trong ESCROW cho tới khi hết hạn hàng chờ.", "warn"))
	if from_waitlist:
		body.add_child(UI.notice("Báo cáo đánh giá trước đó được giữ nguyên. Cọc 200 INK đã nằm trong ESCROW nên chỉ chốt trừ đúng một lần; không trừ thêm ví tác giả và không phát thêm INK.", "ok"))
	var confirm_label := "Chọn từ hàng chờ %s · chốt 200 INK ESCROW" if from_waitlist else "Chấp nhận %s · khấu trừ %s INK"
	var confirm := UiKit.button(confirm_label % ([name] if from_waitlist else [name, UiKit.token(TYPES.APPLICANT_STAKE_INK)]), true, 10)
	confirm.custom_minimum_size = Vector2(0, 40)
	confirm.pressed.connect(func() -> void: _execute_accept(application_id))
	footer.add_child(confirm)


func _execute_accept(application_id: String) -> void:
	var res: Dictionary = state.accept(application_id)
	app.toast(str(res.get("message", "")))
	app.close_sheet()
	if bool(res.get("ok", false)):
		app.refresh_wallet()
	_render()


# ---------------------------------------------------------------- tố cáo 2 luồng

func open_report_sheet(kind: String) -> void:
	var story: Dictionary = state.comic(reader_story_id)
	if story.is_empty():
		app.toast("Chọn một bộ truyện tranh trước khi tố cáo.")
		return
	if kind == "translation":
		_open_translation_report(story)
	else:
		_open_origin_report(story)


func _open_origin_report(story: Dictionary) -> void:
	var origin := ORIGIN.origin_of_story(story)
	var web2 := ORIGIN.is_web2_story(story)
	var picked := {"reason": ""}
	var picker: Dictionary = StoryOriginComponents.origin_reason_picker(origin, "", func(code: String) -> void: picked["reason"] = code)
	picked["reason"] = str((picker.get("state", {}) as Dictionary).get("reason", ""))
	var sheet: Dictionary = app.open_sheet("Tố cáo bản gốc · cọc %s INK" % UiKit.token(TYPES.REPORT_DEPOSIT_INK), 660.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
	body.add_child(UI.notice("Cọc %s INK khi gửi. Gom tối thiểu 5 độc giả trong 30 ngày rồi mở phễu 48h; quá hạn cửa sổ gom thì hoàn cọc." % UiKit.token(TYPES.REPORT_DEPOSIT_INK), "info"))
	var picker_root: Control = picker["root"]
	body.add_child(picker_root)
	if web2:
		body.add_child(StoryOriginComponents.source_card(story, true))
	body.add_child(ComicComponents.field_label("Bằng chứng (tối thiểu 12 ký tự)"))
	var evidence := ComicComponents.text_edit("", "Chương trùng, nội dung vi phạm, hoặc dấu hiệu mạo danh nguồn Web2 có bằng chứng cụ thể…", 78, func(_text: String) -> void: pass)
	body.add_child(evidence)
	body.add_child(ComicComponents.field_label("Chương liên quan"))
	var chapters_input := ComicComponents.line_edit("Chương %d" % reader_chapter, "Ví dụ: Chương 3, 4", func(_text: String) -> void: pass)
	body.add_child(chapters_input)
	var submit := UiKit.button("Gửi tố cáo bản gốc · khóa %s INK" % UiKit.token(TYPES.REPORT_DEPOSIT_INK), true, 10)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.pressed.connect(func() -> void: _submit_origin_report(story, str(picked.get("reason", "")), evidence.text, chapters_input.text))
	footer.add_child(submit)


func _submit_origin_report(story: Dictionary, reason: String, evidence: String, chapters: String) -> void:
	var res: Dictionary = app.report_center.submit_report(story, reason, evidence, chapters, "story", str(app.store.creator_author))
	app.toast(str(res.get("message", "")))
	if not bool(res.get("ok", false)):
		return
	app.close_sheet()
	app.refresh_wallet()
	_render()


func _open_translation_report(story: Dictionary) -> void:
	var story_id := str(story.get("id", ""))
	var contracts: Array = state.accepted_languages(story_id)
	if contracts.is_empty():
		app.toast("Bộ truyện tranh chưa có hợp đồng dịch đang hiệu lực; luồng tố cáo bản dịch chỉ mở sau khi tác giả đã chốt dịch giả.")
		return
	var first: Dictionary = contracts[0]
	var selected := {"language": str(first.get("language", "")), "translator": str(first.get("translator", ""))}
	var sheet: Dictionary = app.open_sheet("Tố cáo bản dịch · không hoàn tiền mở chương", 610.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label(str(story.get("title", "")), 13, UiKit.INK, true))
	body.add_child(UiKit.tracked("NGÔN NGỮ ĐANG CÓ HỢP ĐỒNG", 7, UiKit.MUTED, 1))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for raw in contracts:
		var row: Dictionary = raw
		var code := str(row.get("language", ""))
		var translator_name := str(row.get("translator", ""))
		var chip := UiKit.chip("%s · %s" % [MARKET.language_short(code), translator_name], code == str(selected.get("language", "")), 8)
		chip.set_meta("lang", code)
		chip.pressed.connect(func() -> void:
			selected["language"] = code
			selected["translator"] = translator_name
			for node in flow.get_children():
				UiKit.set_chip_state(node, str(node.get_meta("lang", "")) == code)
		)
		flow.add_child(chip)
	body.add_child(flow)
	body.add_child(ComicComponents.field_label("Lỗi chất lượng bản dịch (tối thiểu 12 ký tự)"))
	var note := ComicComponents.text_edit("", "Trang nào dịch máy, sơ sài hoặc lệch nghĩa; xưng hô/sắc thái sai ra sao…", 78, func(_text: String) -> void: pass)
	body.add_child(note)
	body.add_child(ComicComponents.field_label("Chương bị báo lỗi"))
	var chapter_input := ComicComponents.line_edit("Chương %d" % reader_chapter, "Ví dụ: Chương 2", func(_text: String) -> void: pass)
	body.add_child(chapter_input)
	body.add_child(UI.rule_note("Luồng bản dịch tách hoàn toàn khỏi luồng bản gốc: không hoàn tiền mở chương (tôn trọng công sức các chương trước) và gửi kết quả cho tác giả xem xét giữ lại kèm cảnh cáo hoặc chấm dứt hợp đồng.", "gold"))
	var submit := UiKit.button("Gửi báo cáo chất lượng tới tác giả", true, 10)
	submit.custom_minimum_size = Vector2(0, 40)
	submit.pressed.connect(func() -> void:
		var chapter_index := _parse_chapter(chapter_input.text)
		_submit_translation_report(story_id, str(selected.get("language", "")), chapter_index, note.text)
	)
	footer.add_child(submit)


func _submit_translation_report(story_id: String, language: String, chapter_index: int, note: String) -> void:
	var res: Dictionary = RECRUIT.report_translation_quality(app.store, story_id, language, chapter_index, note, str(app.store.creator_author))
	app.toast(str(res.get("message", "")))
	if not bool(res.get("ok", false)):
		return
	var case_data: Dictionary = res.get("case", {})
	var refund := float(case_data.get("chapter_refund_ink", 0.0))
	app.close_sheet()
	section = "review"
	_render()
	app.toast("Đã gửi báo cáo chất lượng. Hoàn tiền mở chương: %s INK (giữ nguyên quy tắc không hoàn)." % UiKit.token(refund))


func _parse_chapter(text: String) -> int:
	var digits := ""
	for index in range(text.length()):
		var ch := text.substr(index, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits.is_empty():
		return maxi(1, reader_chapter)
	return maxi(1, int(digits))

# ---------------------------------------------------------------- ngăn mô phỏng

func sim_cert(pair: String) -> void:
	state.set_demo_cert(pair)
	app.toast("Chứng chỉ Dịch giả mô phỏng: %s · %d đơn hiển thị." % [state.cert_label(), state.visible_posts().size()])
	_render()


func sim_self_apply() -> void:
	var post: Dictionary = {}
	for raw in state.own_posts():
		post = raw
		break
	if post.is_empty():
		app.toast("Chưa có đơn nào thuộc tác phẩm của bạn. Tạo bài test ở tab Chọn 10 ảnh cho truyện của bạn trước.")
		return
	var before: float = app.wallet_state.available_leaf
	var res: Dictionary = state.apply(str(post.get("id", "")), "Thử tự ứng tuyển cho chính truyện tranh của mình.")
	var after: float = app.wallet_state.available_leaf
	app.toast("%s · số dư trước/sau: %s / %s INK." % [str(res.get("message", "")), UiKit.token(before), UiKit.token(after)])
	_render()


func sim_apply_other() -> void:
	var post: Dictionary = {}
	for raw in state.visible_posts():
		var entry: Dictionary = raw
		if bool(entry.get("self_owned", false)):
			continue
		if not str(entry.get("accepted", "")).is_empty():
			continue
		post = entry.get("post", {})
		break
	if post.is_empty():
		app.toast("Không có đơn của tác giả khác khớp chứng chỉ. Đổi chứng chỉ mô phỏng trước.")
		return
	var post_id := str(post.get("id", ""))
	if not state.my_application_for(post_id).is_empty():
		app.toast("Bạn đã có hồ sơ cho đơn này. Dùng Đặt lại dữ liệu mẫu để nộp lại.")
		return
	var res: Dictionary = state.apply(post_id, "Bản dịch thử 10 ảnh: giữ đúng xưng hô, sắc thái thoại và không dùng dịch máy.")
	app.toast(str(res.get("message", "")))
	if bool(res.get("ok", false)):
		app.refresh_wallet()
		section = "waitlist"
	_render()


func sim_accept_me_c1() -> void:
	var mine: Dictionary = {}
	for raw in state.my_applications():
		var application: Dictionary = raw
		if str(application.get("story_id", "")) != "c1":
			continue
		if str(application.get("status", "")) != TYPES.STATUS_APPLIED:
			continue
		mine = application
		break
	if mine.is_empty():
		app.toast("Chưa có hồ sơ của bạn cho c1. Bấm Ứng tuyển truyện tác giả khác trước.")
		return
	_execute_accept(str(mine.get("id", "")))


func sim_accept_competitor_c1() -> void:
	var target: Dictionary = {}
	for raw in state.candidates("c1", "en"):
		var application: Dictionary = raw
		if bool(application.get("mine", false)):
			continue
		target = application
		break
	if target.is_empty():
		app.toast("Không còn hồ sơ mẫu đang chờ cho c1 (EN).")
		return
	_execute_accept(str(target.get("id", "")))


func sim_select_count(count: int) -> void:
	var story: Dictionary = state.comic(test_story_id)
	if story.is_empty():
		app.toast("Chưa chọn bộ truyện tranh để tạo bài test.")
		return
	var images: Array = ENGINE.chapter_images(story, test_chapter)
	var valid: Array = []
	for raw in images:
		var image: Dictionary = raw
		if bool(ENGINE.validate_image(image, state.image_spec()).get("ok", false)):
			valid.append(str(image.get("id", "")))
	var ids: Array = []
	for index in range(mini(count, valid.size())):
		ids.append(str(valid[index]))
	var res: Dictionary = state.force_selection(test_story_id, test_chapter, ids)
	app.toast("Chọn %d ảnh · %s" % [ids.size(), str(res.get("message", ""))])
	_render()


func sim_reads() -> void:
	var res: Dictionary = app.read_stats.simulate_reads(reader_story_id, "vi", 1000)
	app.toast("Đã cộng %s lượt đọc cho %s · tổng %s lượt, không phát sinh INK." % [ReadStatsEngine.format_reads(int(res.get("counted", 0))), reader_story_id, ReadStatsEngine.format_reads(int(res.get("total_reads", 0)))])
	_render()


func sim_open_discover() -> void:
	app.show_discover()
