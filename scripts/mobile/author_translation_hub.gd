class_name AuthorTranslationHub
extends RefCounted

const TYPES = preload("res://scripts/author_translation_types.gd")
const STATE = preload("res://scripts/author_translation_state.gd")
const DATA = preload("res://scripts/author_translation_data.gd")
const RECRUITMENT = preload("res://scripts/recruitment_flow_state.gd")
const RECRUITMENT_TYPES = preload("res://scripts/recruitment_flow_types.gd")
const ANALYTICS = preload("res://scripts/translation_analytics_state.gd")

static var active_tab := "jobs"
static var job_filter := "all"
static var status_filter := "all"
static var search_query := ""
static var story_filter := "all"
static var language_filter := "all"
static var period_filter := "all"
static var analytics_sort := "revenue"
static var analytics_descending := true

var app: Control
var store: NetStore
var author := ""
var host: VBoxContainer

func build(p_app: Control, p_host: VBoxContainer) -> void:
	app = p_app
	store = app.store
	author = str(store.current_author_name())
	host = p_host
	STATE.ensure(store, author)
	RECRUITMENT.ensure(store, author)
	ANALYTICS.ensure(store, author)
	_render()

func open_job_form(preferred_story_id: String = "", preferred_language: String = "") -> void:
	_open_job_form(preferred_story_id, preferred_language)

func _render() -> void:
	for child in host.get_children():
		child.queue_free()
	var hub: Dictionary = STATE.ensure(store, author)
	host.add_child(_hero(hub))
	host.add_child(_tabs())
	match active_tab:
		"applications": _applications_view(hub.get("jobs", []))
		"analytics": _analytics_view()
		_: _jobs_view(hub.get("jobs", []))

func _hero(hub: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PINE, 18, Color(0.9, 0.72, 0.42, 0.26), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("AUTHOR TRANSLATION HUB", 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label("Dịch thuật cho Tác giả", 17, UiKit.CREAM, true))
	box.add_child(UiKit.wrap("Đăng tin tuyển, duyệt bài dịch thử và theo dõi doanh thu INK theo từng ngôn ngữ.", 8, Color(0.96, 0.92, 0.84, 0.72)))
	var row := HBoxContainer.new()
	var open_jobs := 0
	for job in hub.get("jobs", []):
		if str(job.get("status", "")) == TYPES.JOB_OPEN:
			open_jobs += 1
	row.add_child(_metric("TIN ĐANG MỞ", str(open_jobs)))
	row.add_child(_metric("ỨNG VIÊN", str(RECRUITMENT.author_candidates(store, author).size())))
	row.add_child(_metric("BẢN DỊCH", str(hub.get("translations", []).size())))
	box.add_child(row)
	return card

func _metric(label_text: String, value: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number := UiKit.label(value, 15, UiKit.CREAM, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(number)
	var label := UiKit.tracked(label_text, 6, UiKit.GOLD_BRIGHT, 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box

func _tabs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for tab in [["jobs", "Tin tuyển"], ["applications", "Ứng viên"], ["analytics", "Thống kê"]]:
		var key := str(tab[0])
		var button := UiKit.chip(str(tab[1]), active_tab == key, 9)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 34)
		button.pressed.connect(func() -> void:
			active_tab = key
			_render()
		)
		row.add_child(button)
	return row

func _jobs_view(jobs: Array) -> void:
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("Tin tuyển dịch giả", 15, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	var add := UiKit.button("＋ Đăng tin", true, 9)
	add.pressed.connect(_open_job_form)
	head.add_child(add)
	host.add_child(head)
	for job in jobs:
		host.add_child(_job_card(job))
	if jobs.is_empty():
		host.add_child(_note("Chưa có tin tuyển", "Tạo tin đầu tiên để nhận hồ sơ dịch giả."))
	host.add_child(UiKit.wrap("Tỷ lệ chia được khóa khi duyệt ứng viên. Phí nền tảng cố định 10%.", 8, UiKit.MUTED))

func _job_card(job: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_child(_lang_badge(str(job.get("target_language", "en"))))
	var title := UiKit.label(str(job.get("story_title", "Tác phẩm")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	var open := str(job.get("status", "")) == TYPES.JOB_OPEN
	row.add_child(UiKit.badge(str(job.get("status", TYPES.JOB_OPEN)), UiKit.OK if open else UiKit.MUTED, UiKit.OK_SOFT if open else UiKit.PAPER_DEEP))
	box.add_child(row)
	box.add_child(UiKit.label("%s · %s → %s" % [_chapter_range(job), STATE.language_name(str(job.get("source_language", "vi"))), STATE.language_name(str(job.get("target_language", "en")))], 8, UiKit.MUTED))
	box.add_child(UiKit.label("%s · Mở khóa %s INK · Chia %d / %d / %d%%" % [str(job.get("genre", "")), UiKit.token(float(job.get("unlock_price_leaf", 10))), int(job.get("author_pct", 60)), int(job.get("translator_pct", 30)), int(job.get("platform_pct", 10))], 8, UiKit.INK_2))
	var count := STATE.filtered_applications(store, author, str(job.get("id", "")), "all", "").size()
	box.add_child(UiKit.label("%s · Hạn %s · %d hồ sơ" % [str(job.get("weekly_pace", "")), str(job.get("deadline", "")), count], 8, UiKit.MUTED))
	var actions := HBoxContainer.new()
	var view := UiKit.button("Xem ứng viên (%d)" % count, true, 8)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var job_id := str(job.get("id", ""))
	view.pressed.connect(func() -> void:
		job_filter = job_id
		active_tab = "applications"
		_render()
	)
	actions.add_child(view)
	var toggle := UiKit.ghost_button("Đóng tin" if open else "Mở lại", 8)
	toggle.pressed.connect(func() -> void:
		STATE.set_job_status(store, author, job_id, TYPES.JOB_CLOSED if open else TYPES.JOB_OPEN)
		_render()
	)
	actions.add_child(toggle)
	box.add_child(actions)
	return card

func _open_job_form(preferred_story_id: String = "", preferred_language: String = "") -> void:
	var stories: Array = store.stories_by_author(author)
	if stories.is_empty():
		app.toast("Bạn cần có ít nhất một tác phẩm để đăng tin tuyển.")
		return
	var sheet: Dictionary = app.open_sheet("Đăng tin tuyển dịch giả", 755.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.wrap("Chọn tác phẩm, phạm vi chương và cặp ngôn ngữ. Bài test được chuyển cho ứng viên; người chấm bản ngữ không thấy danh tính.", 8, UiKit.MUTED))
	var story_select := OptionButton.new()
	story_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(story_select)
	var selected_index := 0
	for story_index in stories.size():
		var story: Dictionary = stories[story_index]
		var story_label := str(story.get("title", "Tác phẩm"))
		if store.is_comic(story):
			story_label = "%s · Truyện tranh" % story_label
		story_select.add_item(story_label)
		story_select.set_item_metadata(story_select.item_count - 1, str(story.get("id", "")))
		if str(story.get("id", "")) == preferred_story_id:
			selected_index = story_index
	story_select.select(selected_index)
	var selected_story_ref: Dictionary = {"story": stories[selected_index]}
	var selected_story: Dictionary = selected_story_ref["story"]
	body.add_child(_field_label("Tác phẩm gốc"))
	body.add_child(story_select)
	var story_meta := UiKit.label(_story_meta(selected_story), 8, UiKit.MUTED)
	body.add_child(story_meta)
	var total_chapters := maxi(1, store.chapters_of(str(selected_story.get("id", ""))).size())
	var range_card := _form_card("Phạm vi chương")
	var range_row := HBoxContainer.new()
	var start := _spin(1, 1, total_chapters)
	var finish := _spin(total_chapters, 1, total_chapters)
	range_row.add_child(_field_label("Từ"))
	range_row.add_child(start)
	range_row.add_child(_field_label("đến"))
	range_row.add_child(finish)
	range_card["box"].add_child(range_row)
	var ongoing := CheckBox.new()
	ongoing.text = "Từ chương này trở đi"
	_style_check(ongoing)
	ongoing.toggled.connect(func(on: bool) -> void: finish.editable = not on)
	range_card["box"].add_child(ongoing)
	body.add_child(range_card["card"])
	var source_lang := _language_option(TYPES.SOURCE_LANGUAGES, "vi")
	var target_default := preferred_language if not preferred_language.is_empty() else "en"
	var target_lang := _language_option(TYPES.TARGET_LANGUAGES, target_default)
	var pair := _form_card("Cặp ngôn ngữ")
	pair["box"].add_child(_field_label("Ngôn ngữ nguồn"))
	pair["box"].add_child(source_lang)
	pair["box"].add_child(_field_label("Ngôn ngữ bản địa / dịch sang"))
	pair["box"].add_child(target_lang)
	body.add_child(pair["card"])
	var ui_ref: Dictionary = {"story_ref": selected_story_ref}
	var sample_card := _form_card("Đoạn văn gốc làm bài test", "Truyện chữ: 200–500 từ; có thể sửa trích đoạn trước khi đăng.")
	var sample := _text_area(DATA.excerpt_from_story(store, str(selected_story.get("id", ""))), 126, "Dán đoạn văn gốc 200–500 từ…")
	var count := UiKit.label("%d từ" % DATA.count_words(sample.text), 8, UiKit.MUTED)
	sample.text_changed.connect(func() -> void:
		var words := DATA.count_words(sample.text)
		count.text = "%d từ%s" % [words, " · đạt yêu cầu" if words >= 200 and words <= 500 else " · cần 200–500 từ"]
	)
	var excerpt := UiKit.ghost_button("Lấy trích đoạn mẫu từ truyện", 8)
	excerpt.pressed.connect(func() -> void: sample.text = DATA.excerpt_from_story(store, str(selected_story.get("id", ""))))
	sample_card["box"].add_child(sample)
	sample_card["box"].add_child(count)
	sample_card["box"].add_child(excerpt)
	body.add_child(sample_card["card"])
	ui_ref["novel_card"] = sample_card["card"]
	var comic_card := _form_card("Bài test 10 ảnh · truyện tranh", "Truyện tranh không dùng đoạn văn; tác giả chọn chương và đúng 10 ảnh cho bài test.")
	var comic_note := UiKit.wrap("", 9, UiKit.MUTED)
	comic_card["box"].add_child(comic_note)
	var comic_open := UiKit.ghost_button("Mở Comic Studio · chọn đủ 10 ảnh", 8)
	comic_open.pressed.connect(func() -> void:
		var chosen_comic: Dictionary = selected_story_ref["story"]
		app._close_sheets()
		app.show_comic_studio("test", str(chosen_comic.get("slug", "")), 1)
	)
	comic_card["box"].add_child(comic_open)
	body.add_child(comic_card["card"])
	ui_ref["comic_card"] = comic_card["card"]
	ui_ref["comic_note"] = comic_note
	var criteria_card := _form_card("Tiêu chí ưu tiên · chọn 2–3")
	var checks: Array[CheckBox] = []
	for i in range(TYPES.REVIEW_CRITERIA.size()):
		var check := CheckBox.new()
		check.text = str(TYPES.REVIEW_CRITERIA[i])
		check.button_pressed = i < 2
		_style_check(check)
		criteria_card["box"].add_child(check)
		checks.append(check)
	body.add_child(criteria_card["card"])
	var split_card := _form_card("Chia doanh thu mở khóa · P INK", "Phí nền tảng cố định 10%; phần còn lại tự cân bằng giữa tác giả và dịch giả.")
	var split_label := UiKit.label("Tác giả 60% · Dịch giả 30% · Nền tảng 10%", 9, UiKit.ACCENT, true)
	split_card["box"].add_child(split_label)
	var share := HSlider.new()
	share.min_value = 10
	share.max_value = 80
	share.step = 5
	share.value = 30
	share.value_changed.connect(func(value: float) -> void: split_label.text = "Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [90 - int(value), int(value)])
	split_card["box"].add_child(share)
	var negotiable := CheckBox.new()
	negotiable.text = "Cho phép ứng viên đề xuất tỷ lệ thương lượng"
	negotiable.button_pressed = true
	_style_check(negotiable)
	split_card["box"].add_child(negotiable)
	var price_row := HBoxContainer.new()
	price_row.add_child(_field_label("Giá mở khóa dự kiến"))
	var price := _spin(10, 1, 1000)
	price.suffix = " INK"
	price_row.add_child(price)
	split_card["box"].add_child(price_row)
	body.add_child(split_card["card"])
	var plan := _form_card("Tiến độ & kiểm duyệt")
	var pace := _line("Tối thiểu 2 chương/tuần")
	var deadline := _line(_deadline_default())
	plan["box"].add_child(_field_label("Nhịp độ cập nhật"))
	plan["box"].add_child(pace)
	plan["box"].add_child(_field_label("Hạn nhận hồ sơ · ngày/tháng/năm"))
	plan["box"].add_child(deadline)
	var blind := CheckBox.new()
	blind.text = "Xác nhận kiểm duyệt mù ngẫu nhiên bởi người dùng bản địa"
	blind.button_pressed = true
	_style_check(blind)
	plan["box"].add_child(blind)
	body.add_child(plan["card"])
	story_select.item_selected.connect(func(index: int) -> void:
		selected_story_ref["story"] = store.story_by_id(str(story_select.get_item_metadata(index)))
		var chosen_story: Dictionary = selected_story_ref["story"]
		var chapters := maxi(1, store.chapters_of(str(chosen_story.get("id", ""))).size())
		start.max_value = chapters
		finish.max_value = chapters
		finish.value = chapters
		story_meta.text = _story_meta(chosen_story)
		if not store.is_comic(chosen_story):
			sample.text = DATA.excerpt_from_story(store, str(chosen_story.get("id", "")))
		_sync_job_format(ui_ref)
	)
	var submit := UiKit.button("Đăng tin tuyển", true, 10)
	submit.custom_minimum_size = Vector2(0, 40)
	ui_ref["submit"] = submit
	submit.pressed.connect(func() -> void:
		var comic_story: Dictionary = selected_story_ref["story"]
		if store.is_comic(comic_story):
			app._close_sheets()
			app.show_comic_studio("test", str(comic_story.get("slug", "")), 1)
			return
		var selected_criteria: Array[String] = []
		for check in checks:
			if check.button_pressed:
				selected_criteria.append(check.text)
		var chosen_story: Dictionary = selected_story_ref["story"]
		var source_code := _selected_language(source_lang)
		var target_code := _selected_language(target_lang)
		var translator_pct := int(share.value)
		var result: Dictionary = STATE.create_job(store, author, {
			"story_id": str(chosen_story.get("id", "")), "chapter_start": int(start.value),
			"chapter_end": 0 if ongoing.button_pressed else int(finish.value),
			"source_language": source_code, "target_language": target_code,
			"sample_source": sample.text, "criteria": selected_criteria,
			"author_pct": 90 - translator_pct, "translator_pct": translator_pct, "platform_pct": 10,
			"allow_negotiation": negotiable.button_pressed, "unlock_price_leaf": price.value,
			"weekly_pace": pace.text.strip_edges(), "deadline": deadline.text.strip_edges(), "blind_review": blind.button_pressed
		})
		if not bool(result.get("ok", false)):
			app.toast(str(result.get("message", "Không thể đăng tin.")))
			return
		app._close_sheets()
		app.show_studio()
		app.toast("Tin tuyển đã đăng · %s → %s" % [STATE.language_name(source_code), STATE.language_name(target_code)])
	)
	footer.add_child(submit)
	_sync_job_format(ui_ref)
	var cancel := UiKit.ghost_button("Huỷ", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)

func _applications_view(jobs: Array) -> void:
	host.add_child(UiKit.label("Ứng viên dịch giả", 15, UiKit.INK, true))
	host.add_child(_rule_card())
	var gaps: Array = RECRUITMENT.queue_gaps(store, author)
	if job_filter != "all":
		var scoped: Array = []
		var selected_job := _find_job(job_filter)
		if not selected_job.is_empty():
			for gap in gaps:
				if str(gap.get("story_id", "")) == str(selected_job.get("story_id", "")) and str(gap.get("language", "")) == str(selected_job.get("target_language", "")):
					scoped.append(gap)
		gaps = scoped
	if not gaps.is_empty():
		host.add_child(_empty_waitlist_panel(gaps))
	var recruiting: Array = RECRUITMENT.recruiting_pairs(store, author)
	if job_filter != "all":
		var scoped_open: Array = []
		var open_job := _find_job(job_filter)
		if not open_job.is_empty():
			for pair in recruiting:
				if str(pair.get("story_id", "")) == str(open_job.get("story_id", "")) and str(pair.get("language", "")) == str(open_job.get("target_language", "")):
					scoped_open.append(pair)
		recruiting = scoped_open
	if not recruiting.is_empty():
		host.add_child(_recruiting_panel(recruiting))
	var quality_cases := RECRUITMENT.author_quality_cases(store, author)
	if not quality_cases.is_empty():
		host.add_child(_quality_cases_card(quality_cases))
	var job_select := OptionButton.new()
	job_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(job_select)
	job_select.add_item("Tất cả tin")
	job_select.set_item_metadata(0, "all")
	var selected_index := 0
	for i in range(jobs.size()):
		var job: Dictionary = jobs[i]
		job_select.add_item("%s · %s" % [str(job.get("story_title", "")), STATE.language_name(str(job.get("target_language", "en")))])
		job_select.set_item_metadata(i + 1, str(job.get("id", "")))
		if str(job.get("id", "")) == job_filter:
			selected_index = i + 1
	job_select.select(selected_index)
	job_select.item_selected.connect(func(index: int) -> void:
		job_filter = str(job_select.get_item_metadata(index))
		_render()
	)
	host.add_child(job_select)
	var search := _line(search_query)
	search.placeholder_text = "Tìm theo bút danh…"
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	search.text_changed.connect(func(value: String) -> void:
		search_query = value
		_render_candidate_cards(list)
	)
	host.add_child(search)
	var status_row := HFlowContainer.new()
	status_row.add_theme_constant_override("h_separation", 5)
	status_row.add_theme_constant_override("v_separation", 5)
	var allowed_filters := ["all", RECRUITMENT_TYPES.SESSION_REVIEWING, RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR, RECRUITMENT_TYPES.SESSION_ACCEPTED, RECRUITMENT_TYPES.SESSION_WAITLISTED, RECRUITMENT_TYPES.SESSION_EXPIRED, RECRUITMENT_TYPES.SESSION_REJECTED]
	if status_filter not in allowed_filters:
		status_filter = "all"
	for filter in [["all", "Tất cả"], [RECRUITMENT_TYPES.SESSION_REVIEWING, "Đang đánh giá"], [RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR, "Chờ tác giả duyệt"], [RECRUITMENT_TYPES.SESSION_ACCEPTED, "Đã chấp nhận"], [RECRUITMENT_TYPES.SESSION_WAITLISTED, "Hàng chờ 30 ngày"], [RECRUITMENT_TYPES.SESSION_EXPIRED, "Hết hạn"], [RECRUITMENT_TYPES.SESSION_REJECTED, "Đã từ chối"]]:
		var key := str(filter[0])
		var chip := UiKit.chip(str(filter[1]), status_filter == key, 8)
		chip.pressed.connect(func() -> void:
			status_filter = key
			_render()
		)
		status_row.add_child(chip)
	host.add_child(status_row)
	host.add_child(list)
	_render_candidate_cards(list)
	host.add_child(UiKit.wrap("Chỉ hồ sơ đã hoàn tất phiên kiểm duyệt mù 72 giờ mới mở quyền Chấp nhận / Từ chối. N là số lượt hoàn chỉnh; K là số lượt đồng thuận đạt chuẩn. Cọc của lượt bỏ dở hoặc thiếu căn cứ được đưa vào dự phòng.", 8, UiKit.MUTED))


## Rào chắn hiển thị thành một thẻ riêng, không lặp lại trong từng hồ sơ.
func _rule_card() -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.tracked("QUY TẮC KHÓA ĐỘC QUYỀN", 7, UiKit.WARN_INK, 1))
	box.add_child(UiKit.wrap("Mỗi tác phẩm chỉ nhận đúng 1 dịch giả cho mỗi cặp ngôn ngữ đích. Cọc 200 INK của ứng viên đã nằm trong ESCROW từ lúc nộp bài; khi bạn chọn, khoản cọc đó được chốt trừ đúng một lần — không trừ thêm ví tác giả và không phát thêm INK. Toàn bộ ứng viên còn lại của đúng tác phẩm và ngôn ngữ đó chuyển sang hàng chờ 30 ngày và được hoàn đủ 200 INK khi hết hạn.", 8, UiKit.INK_2))
	return card


## Báo cáo chất lượng bản dịch sau khi ký hợp đồng: độc giả gửi, tác giả
# quyết định giữ hợp đồng kèm cảnh cáo hoặc chấm dứt. Không hoàn tiền mở chương.
## Hàng chờ đã cạn cho một cặp tác phẩm + ngôn ngữ: chặn chọn tiếp và mở ngay
## luồng đăng tin tuyển mới (không tốn INK, cọc vẫn do ứng viên tự khóa).
func _empty_waitlist_panel(gaps: Array) -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("HÀNG CHỜ ĐÃ HẾT · BẮT BUỘC TUYỂN MỚI", 7, UiKit.WARN_INK, 1))
	box.add_child(UiKit.wrap("Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới.", 11, UiKit.INK, true))
	box.add_child(UiKit.wrap("Không còn ứng viên còn hạn trong 30 ngày và chưa có dịch giả nào được nhận cho cặp ngôn ngữ này. Nút chọn từ hàng chờ đã bị vô hiệu hoá. Đăng tin tuyển mới miễn phí; mỗi ứng viên tự khóa 200 INK cọc vào ESCROW khi nộp bài.", 8, UiKit.INK_2))
	for item in gaps:
		var gap: Dictionary = item
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var gap_label := UiKit.label("%s · %s" % [str(gap.get("story_title", "Tác phẩm")), str(gap.get("language_name", ""))], 9, UiKit.INK, true)
		gap_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(gap_label)
		var story_id := str(gap.get("story_id", ""))
		var gap_language := str(gap.get("language", ""))
		var open := UiKit.button("Đăng tin tuyển mới", true, 8)
		open.pressed.connect(func() -> void: _open_job_form(story_id, gap_language))
		row.add_child(open)
		box.add_child(row)
	return card
	
	
## Tin tuyển mới đã đăng nhưng chưa nhận hồ sơ nào: trạng thái đang tuyển,
# khác với hàng chờ đã hết nên không mở lại lời nhắc đăng tin trùng.
func _recruiting_panel(pairs: Array) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.tracked("TIN TUYỂN ĐANG MỞ · CHỜ ỨNG VIÊN", 7, UiKit.ACCENT, 1))
	box.add_child(UiKit.wrap("Đã đăng tin cho các cặp dưới đây. Hàng chờ trống vì chưa có ứng viên nộp bài test — không cần đăng tin trùng.", 8, UiKit.INK_2))
	for item in pairs:
		var pair: Dictionary = item
		box.add_child(UiKit.label("%s · %s" % [str(pair.get("story_title", "Tác phẩm")), str(pair.get("language_name", ""))], 9, UiKit.INK, true))
	return card


func _quality_cases_card(cases: Array) -> Control:
	var card := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("BÁO CÁO CHẤT LƯỢNG CHỜ TÁC GIẢ · %d" % cases.size(), 7, UiKit.WARN_INK, 1))
	box.add_child(UiKit.wrap("Quy tắc: bản dịch vi phạm KHÔNG hoàn tiền mở chương. Tác giả chọn giữ hợp đồng kèm cảnh cáo hoặc chấm dứt hợp đồng.", 8, UiKit.INK_2))
	for item in cases:
		var case: Dictionary = item
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var text := UiKit.label("%s · Chương %d · %s" % [str(case.get("story_title", "Tác phẩm")), int(case.get("chapter_index", 1)), str(case.get("translator", "Dịch giả"))], 9, UiKit.INK, true)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(text)
		var open := UiKit.button("Xem xét", true, 8)
		var case_id := str(case.get("id", ""))
		open.pressed.connect(func() -> void: _open_quality_case(case_id))
		line.add_child(open)
		box.add_child(line)
	return card


func _open_quality_case(case_id: String) -> void:
	var case: Dictionary = {}
	for item in RECRUITMENT.author_quality_cases(store, author):
		if str(item.get("id", "")) == case_id:
			case = item
			break
	if case.is_empty():
		app.toast("Báo cáo này đã được xử lý.")
		_render()
		return
	var sheet: Dictionary = app.open_sheet("Xem xét chất lượng bản dịch", 560.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label("%s · Chương %d" % [str(case.get("story_title", "Tác phẩm")), int(case.get("chapter_index", 1))], 13, UiKit.INK, true))
	box.add_child(UiKit.label("Dịch giả %s · Ngôn ngữ %s · Người báo: %s" % [str(case.get("translator", "")), str(case.get("language_name", case.get("language", ""))), str(case.get("reporter", "Độc giả"))], 8, UiKit.MUTED))
	var note_card := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	note_card.add_child(UiKit.wrap(str(case.get("note", "")), 9, UiKit.INK_2))
	box.add_child(note_card)
	box.add_child(UiKit.wrap("Không hoàn tiền mở chương trong cả hai lựa chọn. Hợp đồng chấm dứt sẽ gỡ huy hiệu Dịch giả nếu không còn hợp đồng ACTIVE nào khác; doanh thu đang khóa 90 ngày vẫn theo dõi.", 8, UiKit.WARN_INK))
	var decision_note := _line("")
	decision_note.placeholder_text = "Ghi chú quyết định cho hồ sơ…"
	box.add_child(decision_note)
	var terminate := UiKit.button("Chấm dứt hợp đồng", true, 9)
	terminate.pressed.connect(func() -> void: _save_quality_decision(case_id, true, decision_note.text))
	footer.add_child(terminate)
	var retain := UiKit.ghost_button("Giữ hợp đồng + cảnh cáo", 9)
	retain.pressed.connect(func() -> void: _save_quality_decision(case_id, false, decision_note.text))
	footer.add_child(retain)


func _save_quality_decision(case_id: String, terminate: bool, note: String) -> void:
	var result: Dictionary = RECRUITMENT.author_quality_decision(store, author, case_id, terminate, note)
	app.toast(str(result.get("message", "Không thể cập nhật báo cáo chất lượng.")))
	if bool(result.get("ok", false)):
		app._close_sheets()
		_render()

func _render_candidate_cards(list: VBoxContainer) -> void:
	for child in list.get_children():
		child.queue_free()
	var matches: Array = []
	for item in RECRUITMENT.author_candidates(store, author):
		if job_filter != "all" and str(item.get("job_id", "")) != job_filter:
			continue
		if status_filter != "all" and str(item.get("status", "")) != status_filter:
			continue
		if not search_query.strip_edges().is_empty() and not str(item.get("pen_name", "")).to_lower().contains(search_query.strip_edges().to_lower()):
			continue
		matches.append(item)
	for item in matches:
		list.add_child(_candidate_card(item))
	if matches.is_empty():
		list.add_child(_note("Chưa có ứng viên trong trạng thái này", "Hồ sơ sẽ xuất hiện sau khi ứng viên gửi bài test và phiên 72 giờ được mở."))

func _candidate_card(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_child(_lang_badge(str(item.get("target_language", "en"))))
	var title := UiKit.label(str(item.get("pen_name", "Ứng viên")), 11, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var candidate_status := str(item.get("status", RECRUITMENT_TYPES.SESSION_REVIEWING))
	var is_live := candidate_status == RECRUITMENT_TYPES.SESSION_REVIEWING
	row.add_child(UiKit.badge(_candidate_status_label(item), UiKit.WARN_INK if is_live else UiKit.OK, UiKit.WARN_BG if is_live else UiKit.OK_SOFT))
	box.add_child(row)
	box.add_child(UiKit.label("%s → %s · %d từ" % [RECRUITMENT_TYPES.language_name(str(item.get("source_language", "vi"))), RECRUITMENT_TYPES.language_name(str(item.get("target_language", "en"))), int(item.get("word_count", 0))], 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Chia dự kiến: Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%" % [int(item.get("author_pct", 60)), int(item.get("translator_pct", 30)), int(item.get("platform_pct", 10))], 8, UiKit.INK_2))
	var report: Dictionary = item.get("report", {})
	if not report.is_empty():
		box.add_child(UiKit.label("Median %.2f / 5 · %d/%d lượt đạt chuẩn · quỹ %s INK" % [float(report.get("median_score", 0.0)), int(report.get("k_valid", 0)), int(report.get("n_reviews", 0)), UiKit.token(float(report.get("pool_leaf", 0.0)))], 8, UiKit.OK))
	else:
		box.add_child(UiKit.label("Phiên 72 giờ · còn %s" % _recruitment_time_left(int(item.get("review_expires_at", 0))), 8, UiKit.WARN_INK))
	var open := UiKit.button("Xem báo cáo & đối chiếu", not is_live, 8)
	open.disabled = is_live
	open.pressed.connect(func() -> void: _open_candidate_detail(str(item.get("id", ""))))
	if is_live:
		var live_details := UiKit.ghost_button("Theo dõi phiên / mô phỏng chốt", 8)
		live_details.pressed.connect(func() -> void: _open_candidate_detail(str(item.get("id", ""))))
		box.add_child(live_details)
	else:
		box.add_child(open)
	var select_status := str(item.get("status", ""))
	if select_status == RECRUITMENT_TYPES.SESSION_WAITLISTED or select_status == RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR:
		var guard := RECRUITMENT.waitlist_selection_preview(store, author, str(item.get("id", "")), app.wallet_state)
		var can_select := bool(guard.get("ok", false))
		var select_label := "Chọn từ hàng chờ" if select_status == RECRUITMENT_TYPES.SESSION_WAITLISTED else "Chọn dịch giả này"
		var select := UiKit.button(select_label, can_select, 8)
		select.disabled = not can_select
		var select_id := str(item.get("id", ""))
		select.pressed.connect(func() -> void: _confirm_accept_candidate(select_id, str(item.get("decision_note", ""))))
		box.add_child(select)
		if not can_select:
			box.add_child(UiKit.wrap(str(guard.get("message", "")), 8, UiKit.WARN_INK))
	return card

func _candidate_status_label(item: Dictionary) -> String:
	match str(item.get("status", "")):
		RECRUITMENT_TYPES.SESSION_REVIEWING:
			return "Đang đánh giá"
		RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR:
			return "Chờ tác giả duyệt"
		RECRUITMENT_TYPES.SESSION_ACCEPTED:
			return "Được nhận · Đã dùng 200 INK"
		RECRUITMENT_TYPES.SESSION_WAITLISTED:
			return "Trong hàng chờ · Còn %d ngày" % int(item.get("waitlist_days_left", 30))
		RECRUITMENT_TYPES.SESSION_EXPIRED:
			return "Hết 30 ngày · Đã hoàn 200 INK"
		RECRUITMENT_TYPES.SESSION_REJECTED:
			return "Bị từ chối · Đã hoàn 200 INK"
	return "Đang xử lý"

func _open_candidate_detail(application_id: String) -> void:
	var candidate: Dictionary = {}
	for item in RECRUITMENT.author_candidates(store, author):
		if str(item.get("id", "")) == application_id:
			candidate = item
			break
	if candidate.is_empty():
		app.toast("Không tìm thấy hồ sơ ứng viên.")
		return
	var report: Dictionary = candidate.get("report", {})
	var is_live := str(candidate.get("status", "")) == RECRUITMENT_TYPES.SESSION_REVIEWING
	var sheet: Dictionary = app.open_sheet("Báo cáo ứng viên", 755.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label(str(candidate.get("story_title", "Tác phẩm")), 14, UiKit.INK, true))
	body.add_child(UiKit.label("%s · %s → %s · %d từ" % [str(candidate.get("pen_name", "Ứng viên")), RECRUITMENT_TYPES.language_name(str(candidate.get("source_language", "vi"))), RECRUITMENT_TYPES.language_name(str(candidate.get("target_language", "en"))), int(candidate.get("word_count", 0))], 8, UiKit.MUTED))
	body.add_child(_reading_block("Đoạn văn gốc của tác giả", str(candidate.get("sample_source", ""))))
	body.add_child(_reading_block("Bản dịch thử của ứng viên", str(candidate.get("sample_translation", ""))))
	if is_live:
		body.add_child(_note("Đang đánh giá mù 3 ngày", "Còn %s. Chỉ sau khi phiên được chốt mới có thể xem điểm và quyết định." % _recruitment_time_left(int(candidate.get("review_expires_at", 0)))))
	else:
		body.add_child(_settlement_summary_card(report))
		body.add_child(_note("Tỷ lệ chia khóa khi chấp nhận", "Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%" % [int(candidate.get("author_pct", 60)), int(candidate.get("translator_pct", 30)), int(candidate.get("platform_pct", 10))]))
		body.add_child(UiKit.label("Nhận xét bản ngữ · đã ẩn danh", 11, UiKit.INK, true))
		for feedback in report.get("comments", []):
			body.add_child(_note("“%s”" % str(feedback.get("text", "")), "Kết luận %s · điểm %.1f/5" % [str(feedback.get("decision", "")), float(feedback.get("score", 0.0))]))
		if report.get("comments", []).is_empty():
			body.add_child(_note("Chưa có nhận xét đạt chuẩn", "Các lượt không đạt chuẩn không được đưa vào phần nhận xét tổng hợp."))
		var detail_status := str(candidate.get("status", ""))
		if detail_status == RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR or detail_status == RECRUITMENT_TYPES.SESSION_WAITLISTED:
			if detail_status == RECRUITMENT_TYPES.SESSION_WAITLISTED:
				body.add_child(_note("Chọn từ hàng chờ 30 ngày", "Kết quả đánh giá bên trên được giữ nguyên từ đợt tuyển trước. Cọc 200 INK của ứng viên đang nằm trong ESCROW; khi bạn chọn, khoản cọc này được chốt trừ đúng một lần, không trừ thêm ví tác giả và không phát thêm INK."))
			var reason := _text_area(str(candidate.get("decision_note", "")), 68, "Lý do từ chối (tối thiểu 8 ký tự)…")
			body.add_child(_field_label("Ghi chú quyết định · bắt buộc nếu từ chối"))
			body.add_child(reason)
			var accept_text := "Chọn từ hàng chờ · chốt cọc 200 INK" if detail_status == RECRUITMENT_TYPES.SESSION_WAITLISTED else "Chấp nhận & khóa tỷ lệ chia"
			var accept := UiKit.button(accept_text, true, 9)
			accept.pressed.connect(func() -> void: _confirm_accept_candidate(application_id, reason.text))
			footer.add_child(accept)
			var reject := UiKit.ghost_button("Từ chối dịch giả", 9)
			reject.pressed.connect(func() -> void: _save_candidate_decision(application_id, false, reason.text))
			footer.add_child(reject)
		else:
			body.add_child(UiKit.badge(str(candidate.get("status", "")), UiKit.OK, UiKit.OK_SOFT))

func _settlement_summary_card(report: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PINE, 14, Color(0.72, 0.65, 0.4, 0.35), 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked("KẾT QUẢ HỘI ĐỒNG BẢN NGỮ", 7, UiKit.GOLD_BRIGHT, 1))
	box.add_child(UiKit.label("Kết luận: %s · Median %.2f / 5" % [str(report.get("decision", "Chưa chấm")), float(report.get("median_score", 0.0))], 11, UiKit.CREAM, true))
	box.add_child(UiKit.label("Sát nghĩa %.2f · Tự nhiên %.2f" % [float(report.get("fidelity_median", 0.0)), float(report.get("naturalness_median", 0.0))], 8, UiKit.CREAM))
	box.add_child(UiKit.label("Xưng hô / sắc thái %.2f · Không dịch máy %.2f" % [float(report.get("voice_median", 0.0)), float(report.get("no_machine_median", 0.0))], 8, UiKit.CREAM))
	box.add_child(UiKit.label("N = %d lượt hoàn chỉnh · K = %d đồng thuận · %d mất cọc" % [int(report.get("n_reviews", 0)), int(report.get("k_valid", 0)), int(report.get("forfeited_count", 0))], 8, UiKit.CREAM))
	box.add_child(UiKit.label("Quỹ thù lao đúng %s INK từ cọc 200 INK của dịch giả được chọn · mỗi người đạt chuẩn nhận %s INK" % [UiKit.token(float(report.get("pool_leaf", 0.0))), UiKit.token(float(report.get("share_each_leaf", 0.0)))], 8, UiKit.GOLD_BRIGHT))
	return card


## Bước xác nhận bắt buộc trước khi khấu trừ vĩnh viễn 200 INK và đẩy
# các ứng viên cùng ngôn ngữ vào hàng chờ 30 ngày.
func _confirm_accept_candidate(application_id: String, note: String) -> void:
	var preview: Dictionary = RECRUITMENT.accept_preview(store, author, application_id)
	if not bool(preview.get("ok", false)):
		app.toast(str(preview.get("message", "Không thể chấp nhận hồ sơ này.")))
		return
	var consequences: Dictionary = preview.get("consequences", {})
	var sheet: Dictionary = app.open_sheet(str(consequences.get("title", "Chấp nhận dịch giả?")), 650.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	box.add_child(UiKit.label(str(consequences.get("story", "Tác phẩm")), 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Hãy đọc kỹ các hệ quả không thể hoàn tác dưới đây.", 9, UiKit.MUTED))
	var warning := UiKit.panel(UiKit.WARN_BG, 12, Color(0.82, 0.66, 0.34, 0.45), 1, Vector4(10, 8, 10, 8))
	var warning_box := VBoxContainer.new()
	warning_box.add_theme_constant_override("separation", 5)
	warning.add_child(warning_box)
	for line in consequences.get("lines", []):
		warning_box.add_child(UiKit.wrap("• %s" % str(line), 9, UiKit.INK_2))
	box.add_child(warning)
	var from_waitlist := bool(preview.get("from_waitlist", false))
	if from_waitlist:
		box.add_child(UiKit.wrap("Hồ sơ này đến từ hàng chờ 30 ngày. Báo cáo đánh giá trước đó được giữ nguyên; cọc 200 INK đã nằm trong ESCROW nên chỉ chốt trừ một lần.", 8, UiKit.OK))
	var confirm_label := "Xác nhận chọn từ hàng chờ · chốt 200 INK đang giữ" if from_waitlist else "Xác nhận · khấu trừ vĩnh viễn 200 INK"
	var confirm := UiKit.button(confirm_label, true, 9)
	confirm.pressed.connect(func() -> void: _save_candidate_decision(application_id, true, note))
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Quay lại kiểm tra", 9)
	cancel.pressed.connect(func() -> void: _open_candidate_detail(application_id))
	footer.add_child(cancel)

func _save_candidate_decision(application_id: String, accept: bool, note: String) -> void:
	var status := ""
	for item in RECRUITMENT.author_candidates(store, author):
		if str(item.get("id", "")) == application_id:
			status = str(item.get("status", ""))
			break
	var result: Dictionary = {}
	if accept and status == RECRUITMENT_TYPES.SESSION_WAITLISTED:
		result = RECRUITMENT.select_waitlisted(store, author, application_id, app.wallet_state, note)
	else:
		result = RECRUITMENT.author_decision(store, author, application_id, accept, note, app.wallet_state)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể cập nhật hồ sơ.")))
		return
	app._close_sheets()
	app.show_studio()
	app.toast(str(result.get("message", "Đã cập nhật hồ sơ.")))

func _recruitment_time_left(timestamp: int) -> String:
	var seconds := maxi(0, timestamp - int(Time.get_unix_time_from_system()))
	var days := floori(float(seconds) / 86400.0)
	var hours := floori(float(seconds % 86400) / 3600.0)
	var minutes := floori(float(seconds % 3600) / 60.0)
	return "%dd %02dh %02dm" % [days, hours, minutes]

func _render_application_cards(list: VBoxContainer) -> void:
	for child in list.get_children():
		child.queue_free()
	var matches := STATE.filtered_applications(store, author, job_filter, status_filter, search_query)
	for item in matches:
		list.add_child(_application_card(item))
	if matches.is_empty():
		list.add_child(_note("Không có hồ sơ phù hợp", "Thử đổi trạng thái, tin tuyển hoặc từ khóa bút danh."))

func _application_card(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(_lang_badge(str(item.get("target_language", "en"))))
	var pen := UiKit.label(str(item.get("pen_name", "Ứng viên")), 11, UiKit.INK, true)
	pen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(pen)
	var status := str(item.get("status", TYPES.APPLICATION_PENDING))
	head.add_child(UiKit.badge(status, _status_color(status), _status_bg(status)))
	box.add_child(head)
	box.add_child(UiKit.label("%s → %s · %d từ" % [STATE.language_name(str(item.get("source_language", "vi"))), STATE.language_name(str(item.get("target_language", "en"))), int(item.get("word_count", 0))], 8, UiKit.MUTED))
	box.add_child(UiKit.label("Đề xuất: Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%" % [int(item.get("proposed_author_pct", 60)), int(item.get("proposed_translator_pct", 30)), int(item.get("platform_pct", 10))], 8, UiKit.INK_2))
	var open := UiKit.ghost_button("Đọc bài dịch thử & chấm", 8)
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var app_id := str(item.get("id", ""))
	open.pressed.connect(func() -> void: _open_application_detail(app_id))
	box.add_child(open)
	return card

func _open_application_detail(app_id: String) -> void:
	var item := _find_application(app_id)
	if item.is_empty():
		app.toast("Không tìm thấy hồ sơ.")
		return
	var job := _find_job(str(item.get("job_id", "")))
	var sheet: Dictionary = app.open_sheet("Chấm bài dịch thử", 755.0)
	var body: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]
	body.add_child(UiKit.label(str(item.get("story_title", "Tác phẩm")), 14, UiKit.INK, true))
	body.add_child(UiKit.label("%s · %s → %s · %d từ" % [str(item.get("pen_name", "")), STATE.language_name(str(item.get("source_language", "vi"))), STATE.language_name(str(item.get("target_language", "en"))), int(item.get("word_count", 0))], 8, UiKit.MUTED))
	body.add_child(_reading_block("Đoạn văn gốc", str(item.get("sample_source", job.get("sample_source", "")))))
	body.add_child(_reading_block("Bản dịch thử", str(item.get("sample_translation", ""))))
	body.add_child(_note("Thuật ngữ / xưng hô", str(item.get("glossary_notes", "Ứng viên chưa thêm ghi chú."))))
	var scores: Dictionary = item.get("review_scores", {})
	var rating := _form_card("Chấm điểm · 1–5")
	var natural := _spin(int(scores.get("natural", 3)), 1, 5)
	var voice := _spin(int(scores.get("voice", 3)), 1, 5)
	rating["box"].add_child(_score_row("Sát nghĩa & mạch truyện", natural))
	rating["box"].add_child(_score_row("Văn phong tự nhiên", voice))
	body.add_child(rating["card"])
	var share_card := _form_card("Tỷ lệ chốt · nền tảng cố định 10%")
	var translator_pct := int(item.get("proposed_translator_pct", job.get("translator_pct", 30)))
	var preview := UiKit.label("Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [90 - translator_pct, translator_pct], 9, UiKit.ACCENT, true)
	share_card["box"].add_child(preview)
	var earn_preview := UiKit.label("", 8, UiKit.MUTED)
	share_card["box"].add_child(earn_preview)
	var slider := HSlider.new()
	slider.min_value = 10
	slider.max_value = 80
	slider.step = 5
	slider.value = translator_pct
	var update_split := func(value: float) -> void:
		var price := float(job.get("unlock_price_leaf", 10.0))
		preview.text = "Tác giả %d%% · Dịch giả %d%% · Nền tảng 10%%" % [90 - int(value), int(value)]
		earn_preview.text = "Mỗi lượt %s INK: tác giả %s · dịch giả %s · nền tảng %s INK" % [UiKit.token(price), UiKit.token(price * float(90 - int(value)) / 100.0), UiKit.token(price * value / 100.0), UiKit.token(price * 0.1)]
	slider.value_changed.connect(update_split)
	update_split.call(slider.value)
	share_card["box"].add_child(slider)
	body.add_child(share_card["card"])
	var note := _text_area(str(item.get("review_note", "")), 68, "Nhận xét xét duyệt…")
	body.add_child(_field_label("Nhận xét cho ứng viên"))
	body.add_child(note)
	var terminal := str(item.get("status", "")) in [TYPES.APPLICATION_APPROVED, TYPES.APPLICATION_REJECTED]
	var approve := UiKit.button("Duyệt & Khóa tỷ lệ chia", true, 9)
	approve.disabled = terminal
	approve.pressed.connect(func() -> void: _save_decision(item, "approve", note.text, int(natural.value), int(voice.value), int(slider.value)))
	footer.add_child(approve)
	var row := HBoxContainer.new()
	var more := UiKit.button("Yêu cầu bổ sung", false, 8)
	more.disabled = terminal
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more.pressed.connect(func() -> void: _save_decision(item, "more", note.text, int(natural.value), int(voice.value), int(slider.value)))
	row.add_child(more)
	var reject := UiKit.button("Từ chối", false, 8)
	reject.disabled = terminal
	reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reject.pressed.connect(func() -> void: _save_decision(item, "reject", note.text, int(natural.value), int(voice.value), int(slider.value)))
	row.add_child(reject)
	footer.add_child(row)

func _save_decision(item: Dictionary, action: String, note: String, natural: int, voice: int, translator_pct: int) -> void:
	var result: Dictionary = STATE.review_application(store, author, str(item.get("id", "")), action, {
		"note": note, "natural_score": natural, "voice_score": voice,
		"translator_pct": translator_pct, "author_pct": 90 - translator_pct
	})
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể cập nhật hồ sơ.")))
		return
	var stake_id := str(result.get("forfeit_stake_id", ""))
	if not stake_id.is_empty() and app.wallet_state != null:
		app.wallet_state.forfeit_translator_application(stake_id)
	app._close_sheets()
	app.show_studio()
	match action:
		"approve": app.toast("Đã duyệt · tỷ lệ chia được khóa cho bản dịch.")
		"more": app.toast("Đã yêu cầu bổ sung bài dịch.")
		"reject": app.toast("Đã từ chối · cọc ứng tuyển không hoàn lại.")

func _analytics_view() -> void:
	var stories: Array = store.stories_by_author(author)
	var hub: Dictionary = ANALYTICS.ensure(store, author)
	var filter_card := UiKit.panel(UiKit.PAPER_2, 13, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var filter_box := VBoxContainer.new()
	filter_box.add_theme_constant_override("separation", 6)
	filter_card.add_child(filter_box)
	filter_box.add_child(UiKit.tracked("BỘ LỌC THỐNG KÊ", 7, UiKit.ACCENT, 1))
	var field_grid := GridContainer.new()
	field_grid.columns = 1
	field_grid.add_theme_constant_override("h_separation", 7)
	field_grid.add_theme_constant_override("v_separation", 5)
	var story_field := VBoxContainer.new()
	story_field.add_child(_field_label("Tác phẩm"))
	var story_select := OptionButton.new()
	story_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(story_select)
	story_select.add_item("Tất cả tác phẩm")
	story_select.set_item_metadata(0, "all")
	var selected_story := 0
	for i in range(stories.size()):
		var story: Dictionary = stories[i]
		story_select.add_item(str(story.get("title", "")))
		story_select.set_item_metadata(i + 1, str(story.get("id", "")))
		if str(story.get("id", "")) == story_filter:
			selected_story = i + 1
	story_select.select(selected_story)
	story_select.item_selected.connect(func(index: int) -> void:
		story_filter = str(story_select.get_item_metadata(index))
		_render()
	)
	story_field.add_child(story_select)
	field_grid.add_child(story_field)
	var language_field := VBoxContainer.new()
	language_field.add_child(_field_label("Ngôn ngữ bản địa"))
	var language_select := OptionButton.new()
	language_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(language_select)
	language_select.add_item("Tất cả ngôn ngữ")
	language_select.set_item_metadata(0, "all")
	var language_keys := {}
	for translation in STATE.ensure(store, author).get("translations", []):
		language_keys[str(translation.get("target_language", "en"))] = true
	var codes: Array = language_keys.keys()
	codes.sort()
	var selected_language := 0
	for i in range(codes.size()):
		var code := str(codes[i])
		language_select.add_item(STATE.language_name(code))
		language_select.set_item_metadata(i + 1, code)
		if code == language_filter:
			selected_language = i + 1
	language_select.select(selected_language)
	language_select.item_selected.connect(func(index: int) -> void:
		language_filter = str(language_select.get_item_metadata(index))
		_render()
	)
	language_field.add_child(language_select)
	field_grid.add_child(language_field)
	filter_box.add_child(field_grid)
	var period_row := HBoxContainer.new()
	period_row.add_theme_constant_override("separation", 5)
	for option in [["7d", "7 ngày"], ["30d", "30 ngày"], ["all", "Tất cả"]]:
		var key := str(option[0])
		var period_button := UiKit.chip(str(option[1]), period_filter == key, 8)
		period_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		period_button.custom_minimum_size = Vector2(0, 30)
		period_button.pressed.connect(func() -> void:
			period_filter = key
			_render()
		)
		period_row.add_child(period_button)
	filter_box.add_child(period_row)
	if story_filter != "all" or language_filter != "all" or period_filter != "all":
		var reset := UiKit.ghost_button("Đặt lại bộ lọc", 8)
		reset.pressed.connect(func() -> void:
			story_filter = "all"
			language_filter = "all"
			period_filter = "all"
			_render()
		)
		filter_box.add_child(reset)
	host.add_child(filter_card)
	var stats: Dictionary = ANALYTICS.calculate(store, author, story_filter, language_filter, period_filter)
	var trends: Dictionary = stats.get("trends", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.add_child(_analytics_kpi("DOANH THU TÁC GIẢ", "%s INK" % UiKit.token(float(stats.get("author_leaf", 0))), "doanh thu mở khóa chương bản dịch", float(trends.get("revenue", 0)), UiKit.OK, str(trends.get("label", ""))))
	grid.add_child(_analytics_kpi("LƯỢT MỞ KHÓA", UiKit.group_int(int(stats.get("unlock_count", 0))), "TB %s lượt/chương · giữ chân %.0f%%" % [UiKit.token(float(stats.get("avg_unlocks_per_chapter", 0))), float(stats.get("retention_rate", 0))], float(trends.get("unlocks", 0)), UiKit.ACCENT, str(trends.get("label", ""))))
	grid.add_child(_analytics_kpi("ĐẠT KIỂM DUYỆT MÙ 3 NGÀY", "%.0f%%" % float(stats.get("review_pass_rate", 0)), "%d phiên đã chốt" % int(stats.get("reviewed_sessions", 0)), float(trends.get("pass_rate", 0)), UiKit.GOLD, str(trends.get("label", ""))))
	grid.add_child(_analytics_kpi("ĐIỂM TRUNG VỊ", "%.1f / 5" % float(stats.get("median_score", 0)), "Hội đồng người dùng bản địa", float(trends.get("median_score", 0)), UiKit.INK, str(trends.get("label", ""))))
	host.add_child(grid)
	host.add_child(UiKit.label("Hiệu quả theo ngôn ngữ bản địa", 14, UiKit.INK, true))
	var languages: Array = stats.get("languages", [])
	if languages.is_empty():
		host.add_child(_note("Chưa có hiệu quả theo ngôn ngữ", "Thử đặt lại bộ lọc hoặc chọn khung thời gian rộng hơn."))
	else:
		for language_row in languages:
			host.add_child(_language_performance(language_row, languages))
	host.add_child(UiKit.label("Hiệu quả theo dịch giả", 14, UiKit.INK, true))
	var translators: Array = stats.get("translators", [])
	if translators.is_empty():
		host.add_child(_note("Chưa có dịch giả trong bộ lọc", "Các cộng tác viên đã được chấp nhận sẽ xuất hiện tại đây."))
	else:
		for translator in translators:
			host.add_child(_translator_performance(translator))
	host.add_child(_review_funnel_card(stats.get("funnel", {})))
	var table_head := HBoxContainer.new()
	table_head.add_child(UiKit.label("Chi tiết theo bản dịch", 14, UiKit.INK, true))
	table_head.add_child(UiKit.spacer())
	table_head.add_child(UiKit.label("%d bản dịch" % stats.get("translations", []).size(), 8, UiKit.MUTED))
	host.add_child(table_head)
	host.add_child(_translation_sort_bar())
	var sorted_rows: Array = ANALYTICS.sorted_translations(stats.get("translations", []), analytics_sort, analytics_descending)
	for translation in sorted_rows:
		host.add_child(_translation_row(translation))
	if sorted_rows.is_empty():
		host.add_child(_note("Chưa có số liệu", "Bản dịch được duyệt và có chương phát hành sẽ xuất hiện tại đây."))
	host.add_child(UiKit.wrap("Toàn bộ doanh thu tính bằng INK. Số liệu trong bản demo được mô phỏng.", 8, UiKit.MUTED))


func _analytics_kpi(title: String, value: String, note: String, change: float, tone: Color, trend_label: String) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 6, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 17, tone, true))
	var detail := UiKit.label(note, 7, UiKit.MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	var delta_text := ("+%.1f%%" % change) if change >= 0.0 else ("%.1f%%" % change)
	box.add_child(UiKit.label("%s · %s" % [delta_text, trend_label], 7, UiKit.OK if change >= 0.0 else UiKit.ACCENT))
	return card


func _language_performance(item: Dictionary, all_languages: Array) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(_lang_badge(str(item.get("code", "en"))))
	var name := UiKit.label(str(item.get("language", "Ngôn ngữ")), 10, UiKit.INK, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(UiKit.label("%s lượt" % UiKit.group_int(int(item.get("unlocks", 0))), 8, UiKit.ACCENT, true))
	box.add_child(head)
	var peak := 1
	for language_row in all_languages:
		peak = maxi(peak, int(language_row.get("unlocks", 0)))
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = peak
	bar.value = int(item.get("unlocks", 0))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	box.add_child(bar)
	box.add_child(UiKit.label("%d chương · Median %.1f / 5 · Tác giả +%s INK" % [int(item.get("chapters", 0)), float(item.get("median_score", 0)), UiKit.token(float(item.get("author_leaf", 0)))], 7, UiKit.MUTED))
	return card


func _translator_performance(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	var name := UiKit.label(str(item.get("pen_name", "Dịch giả")), 10, UiKit.INK, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(_lang_badge(str(item.get("language_code", "en"))))
	head.add_child(UiKit.badge(str(item.get("status", "Đang duy trì")), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.label("Chia Tác giả / Dịch giả / Nền tảng: %d / %d / %d%%" % [int(item.get("author_pct", 60)), int(item.get("translator_pct", 30)), int(item.get("platform_pct", 10))], 7, UiKit.MUTED))
	box.add_child(UiKit.label("%d chương · TB %s lượt/chương · Median %.1f / 5" % [int(item.get("chapters", 0)), UiKit.token(float(item.get("avg_unlocks_per_chapter", 0))), float(item.get("median_score", 0))], 7, UiKit.MUTED))
	box.add_child(UiKit.label("Tác giả +%s INK" % UiKit.token(float(item.get("author_leaf", 0))), 8, UiKit.OK, true))
	return card


func _review_funnel_card(funnel: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.24), 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.tracked("PHỄU TUYỂN DỊCH · ĐÁNH GIÁ MÙ 72 GIỜ", 7, UiKit.GOLD_BRIGHT, 1))
	var funnel_grid := GridContainer.new()
	funnel_grid.columns = 2
	funnel_grid.add_theme_constant_override("h_separation", 6)
	funnel_grid.add_theme_constant_override("v_separation", 6)
	funnel_grid.add_child(_funnel_step("Tin tuyển đang mở", str(funnel.get("open_jobs", 0)), UiKit.GOLD_BRIGHT))
	funnel_grid.add_child(_funnel_step("Ứng viên · cọc 200 INK", str(funnel.get("applicants", 0)), UiKit.CREAM))
	funnel_grid.add_child(_funnel_step("Phiên 3 ngày đã chốt", str(funnel.get("completed", 0)), UiKit.CREAM))
	funnel_grid.add_child(_funnel_step("Được chấp nhận", str(funnel.get("accepted", 0)), Color("#a8d6bd")))
	funnel_grid.add_child(_funnel_step("Bị từ chối", str(funnel.get("rejected", 0)), Color("#e4a093")))
	box.add_child(funnel_grid)
	box.add_child(UiKit.wrap("Mỗi lượt chấm cọc 1 INK, hoàn riêng nếu hợp lệ và mất nếu sơ sài / không hợp tác. Trung bình N = %.1f lượt · K = %d lượt đúng chia đều quỹ thù lao đúng 200 INK từ cọc ứng viên được chọn · Tổng quỹ ≈ %s INK, không in thêm INK." % [float(funnel.get("avg_n", 0)), int(funnel.get("k_total", 0)), int(funnel.get("forfeited_count", 0)), UiKit.token(float(funnel.get("pool_leaf", 0)))], 7, Color(0.96, 0.92, 0.84, 0.74)))
	var action := UiKit.button("Xem ứng viên chờ duyệt (%d)" % int(funnel.get("waiting_author", 0)), int(funnel.get("waiting_author", 0)) > 0, 8)
	action.disabled = int(funnel.get("waiting_author", 0)) <= 0
	action.pressed.connect(func() -> void:
		job_filter = "all"
		status_filter = RECRUITMENT_TYPES.SESSION_WAITING_AUTHOR
		active_tab = "applications"
		_render()
	)
	box.add_child(action)
	return card


func _funnel_step(label_text: String, value: String, tone: Color) -> Control:
	var item := UiKit.panel(Color(0.08, 0.16, 0.13, 0.52), 9, Color(1, 1, 1, 0.12), 1, Vector4(7, 6, 7, 6))
	var box := VBoxContainer.new()
	box.add_child(UiKit.label(value, 13, tone, true))
	var label := UiKit.label(label_text, 7, Color(0.96, 0.92, 0.84, 0.72))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	item.add_child(box)
	return item


func _translation_sort_bar() -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 5)
	for option in [["revenue", "Doanh thu INK"], ["unlocks", "Lượt mở khóa"], ["median", "Điểm trung vị"]]:
		var key := str(option[0])
		var active := analytics_sort == key
		var label := str(option[1])
		if active:
			label += " ↓" if analytics_descending else " ↑"
		var button := UiKit.chip(label, active, 7)
		button.pressed.connect(func() -> void:
			if analytics_sort == key:
				analytics_descending = not analytics_descending
			else:
				analytics_sort = key
				analytics_descending = true
			_render()
		)
		row.add_child(button)
	return row


func _translation_row(item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 13, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_child(_lang_badge(str(item.get("target_language", "en"))))
	var title := UiKit.label(str(item.get("story_title", "")), 10, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	row.add_child(UiKit.badge(str(item.get("status", "Đang duy trì")), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(row)
	box.add_child(UiKit.label("Dịch giả %s · Chia %d / %d / %d%%" % [str(item.get("pen_name", "")), int(item.get("author_pct", 60)), int(item.get("translator_pct", 30)), int(item.get("platform_pct", 10))], 7, UiKit.MUTED))
	box.add_child(UiKit.label("%d chương · %s lượt mở khóa · TB %s/chương · Median %.1f / 5" % [int(item.get("published_chapters", 0)), UiKit.group_int(int(item.get("unlocks", 0))), UiKit.token(float(item.get("avg_unlocks_per_chapter", 0))), float(item.get("median_score", 0))], 7, UiKit.MUTED))
	box.add_child(UiKit.label("Tác giả +%s INK" % UiKit.token(float(item.get("author_leaf", 0))), 8, UiKit.OK, true))
	var id := str(item.get("id", ""))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_open_chapter_details(id)
	)
	return card

func _open_chapter_details(translation_id: String) -> void:
	var item: Dictionary = {}
	var current_stats: Dictionary = ANALYTICS.calculate(store, author, story_filter, language_filter, period_filter)
	for translation in current_stats.get("translations", []):
		if str(translation.get("id", "")) == translation_id:
			item = translation
			break
	if item.is_empty():
		return
	var sheet: Dictionary = app.open_sheet("Doanh thu theo chương", 620.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.label(str(item.get("story_title", "")), 14, UiKit.INK, true))
	body.add_child(UiKit.label("%s · %s · Chia %d / %d / %d%%" % [str(item.get("pen_name", "")), STATE.language_name(str(item.get("target_language", "en"))), int(item.get("author_pct", 60)), int(item.get("translator_pct", 30)), int(item.get("platform_pct", 10))], 8, UiKit.MUTED))
	for chapter in item.get("chapters", []):
		var card := UiKit.panel(UiKit.PAPER_2, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
		var row := HBoxContainer.new()
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_child(UiKit.label(str(chapter.get("chapter", "Chương")), 9, UiKit.INK, true))
		var date_text := _analytics_date(int(chapter.get("published_at", 0)))
		detail.add_child(UiKit.label("%s lượt · Median %.1f / 5 · %s · %s" % [UiKit.group_int(int(chapter.get("unlocks", 0))), float(chapter.get("median_score", 0)), "Đạt lần đầu" if bool(chapter.get("first_pass", false)) else "Cần sửa / chưa chấm", date_text], 8, UiKit.MUTED))
		row.add_child(detail)
		var author_leaf := float(chapter.get("gross_leaf", 0)) * float(item.get("author_pct", 60)) / 100.0
		row.add_child(UiKit.label("+%s INK" % UiKit.token(author_leaf), 8, UiKit.OK, true))
		card.add_child(row)
		body.add_child(card)


func _analytics_date(timestamp: int) -> String:
	if timestamp <= 0:
		return "Chưa có ngày"
	var date := Time.get_date_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]

func _find_application(id: String) -> Dictionary:
	for item in STATE.applications_for(store, author):
		if str(item.get("id", "")) == id:
			return item
	return {}

func _find_job(id: String) -> Dictionary:
	for job in STATE.ensure(store, author).get("jobs", []):
		if str(job.get("id", "")) == id:
			return job
	return {}
func _author_earnings(item: Dictionary) -> float:
	var total := 0.0
	for chapter in item.get("chapters", []):
		total += float(chapter.get("gross_leaf", 0)) * float(item.get("author_pct", 60)) / 100.0
	return total

func _reading_block(title: String, text: String) -> Control:
	var card := _form_card(title)
	var display := RichTextLabel.new()
	display.text = text
	display.fit_content = false
	display.scroll_active = true
	display.selection_enabled = true
	display.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	display.custom_minimum_size = Vector2(0, 118)
	display.add_theme_font_override("font", UiKit.serif_font())
	display.add_theme_font_size_override("font_size", 10)
	display.add_theme_color_override("default_color", UiKit.INK_2)
	display.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 8, UiKit.LINE, 1, Vector4(8, 7, 8, 7)))
	card["box"].add_child(display)
	return card["card"]

func _score_row(title: String, value: SpinBox) -> Control:
	var row := HBoxContainer.new()
	row.add_child(UiKit.label(title, 8, UiKit.INK_2))
	row.add_child(UiKit.spacer())
	row.add_child(value)
	return row

func _kpi(title: String, value: String, note: String, tone: Color) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 6, UiKit.MUTED, 1))
	box.add_child(UiKit.label(value, 14, tone, true))
	box.add_child(UiKit.label(note, 7, UiKit.MUTED))
	return card

func _form_card(title: String, subtitle: String = "") -> Dictionary:
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.label(title, 9, UiKit.INK, true))
	if not subtitle.is_empty():
		box.add_child(UiKit.wrap(subtitle, 7, UiKit.MUTED))
	return {"card": card, "box": box}

func _note(title: String, text: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.label(title, 9, UiKit.INK, true))
	box.add_child(UiKit.wrap(text, 8, UiKit.MUTED))
	return card

func _field_label(text: String) -> Control:
	return UiKit.label(text, 8, UiKit.MUTED)

func _text_area(value: String, height: float, placeholder: String) -> TextEdit:
	var area := TextEdit.new()
	area.text = value
	area.placeholder_text = placeholder
	area.custom_minimum_size = Vector2(0, height)
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_override("font", UiKit.serif_font())
	area.add_theme_font_size_override("font_size", 10)
	area.add_theme_color_override("font_color", UiKit.INK)
	area.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	area.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 9, UiKit.LINE_STRONG, 1, Vector4(8, 7, 8, 7)))
	area.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 9, UiKit.ACCENT, 1, Vector4(8, 7, 8, 7)))
	return area

func _line(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.custom_minimum_size = Vector2(0, 34)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", 9)
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 8, UiKit.LINE, 1, Vector4(8, 6, 8, 6)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER_2, 8, UiKit.ACCENT, 1, Vector4(8, 6, 8, 6)))
	return input

func _spin(value: float, minimum: float, maximum: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = value
	spin.step = 1
	spin.custom_minimum_size = Vector2(68, 30)
	spin.add_theme_font_override("font", UiKit.ui_font())
	spin.add_theme_font_size_override("font_size", 8)
	return spin

func _language_option(languages: Array, selected: String) -> OptionButton:
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(option)
	for language in languages:
		option.add_item(str(language.get("label", "")))
		option.set_item_metadata(option.item_count - 1, str(language.get("code", "")))
		if str(language.get("code", "")) == selected:
			option.select(option.item_count - 1)
	return option

func _selected_language(option: OptionButton) -> String:
	return str(option.get_item_metadata(option.selected)) if option.selected >= 0 else ""

func _style_option(option: OptionButton) -> void:
	option.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 8, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	option.add_theme_color_override("font_color", UiKit.INK)
	option.add_theme_font_override("font", UiKit.ui_font())
	option.add_theme_font_size_override("font_size", 8)

func _style_check(check: CheckBox) -> void:
	check.add_theme_font_override("font", UiKit.ui_font())
	check.add_theme_font_size_override("font_size", 9)
	check.add_theme_color_override("font_color", UiKit.INK_2)
	# Ô đánh dấu mặc định dùng màu chữ pressed rất sáng, gần như tàng hình
	# trên nền giấy. Ghi đè mọi trạng thái để nhãn luôn đọc được.
	check.add_theme_color_override("font_pressed_color", UiKit.INK)
	check.add_theme_color_override("font_hover_color", UiKit.INK)
	check.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
	check.add_theme_color_override("font_focus_color", UiKit.INK)
	check.add_theme_color_override("font_disabled_color", UiKit.MUTED)
	check.add_theme_constant_override("h_separation", 6)
	check.custom_minimum_size = Vector2(0, 24)

func _story_meta(story: Dictionary) -> String:
	var kind := "Truyện tranh" if store.is_comic(story) else "Truyện chữ"
	return "%s · %s · %d chương" % [kind, str(story.get("genre", "")), store.chapters_of(str(story.get("id", ""))).size()]

func _sync_job_format(ui: Dictionary) -> void:
	var story: Dictionary = ui["story_ref"]["story"]
	var comic := store.is_comic(story)
	var novel_card: Control = ui["novel_card"]
	var comic_card: Control = ui["comic_card"]
	if is_instance_valid(novel_card):
		novel_card.visible = not comic
	if is_instance_valid(comic_card):
		comic_card.visible = comic
	var submit: Button = ui.get("submit", null)
	if submit != null and is_instance_valid(submit):
		submit.text = "Mở Comic Studio · chọn 10 ảnh" if comic else "Đăng tin tuyển"
	if not comic:
		return
	var note: Label = ui["comic_note"]
	if not is_instance_valid(note):
		return
	var selection: Dictionary = app.comic_state.selection_for(str(story.get("id", "")))
	var ids: Array = selection.get("image_ids", [])
	if ids.size() == 10:
		note.text = "Đã có bài test 10/10 ảnh ở chương %d · cọc 200 INK, tối đa 1 dịch giả mỗi ngôn ngữ, hàng chờ 30 ngày." % int(selection.get("chapter_index", 1))
	else:
		note.text = "Chưa đủ 10 ảnh cho truyện này. Mở Comic Studio, chọn chương và tích đúng 10 ảnh trước khi đăng tin."

func _chapter_range(job: Dictionary) -> String:
	var start := int(job.get("chapter_start", 1))
	var finish := int(job.get("chapter_end", 0))
	return "Từ chương %d trở đi" % start if finish <= 0 else "Chương %d–%d" % [start, finish]

func _lang_badge(code: String) -> Control:
	var foreground := UiKit.PINE
	var background := UiKit.OK_SOFT
	if code == "en":
		foreground = Color("#3d5570")
		background = Color("#e7edf5")
	elif code == "ja":
		foreground = UiKit.GOLD
		background = UiKit.WARN_BG
	elif code == "ko":
		foreground = Color("#8a4b5e")
		background = Color("#f3e1e5")
	var badge := UiKit.panel(background, 7, Color.TRANSPARENT, 0, Vector4(6, 3, 6, 3))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_child(UiKit.label(code.to_upper(), 7, foreground, true))
	return badge

func _status_color(status: String) -> Color:
	match status:
		TYPES.APPLICATION_APPROVED: return UiKit.OK
		TYPES.APPLICATION_REJECTED: return UiKit.ACCENT
		TYPES.APPLICATION_MORE: return UiKit.WARN_INK
	return UiKit.GOLD

func _status_bg(status: String) -> Color:
	match status:
		TYPES.APPLICATION_APPROVED: return UiKit.OK_SOFT
		TYPES.APPLICATION_REJECTED: return UiKit.ACCENT_SOFT
		TYPES.APPLICATION_MORE: return UiKit.WARN_BG
	return UiKit.PAPER_DEEP

func _deadline_default() -> String:
	var date := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + 14 * 86400)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
