class_name CreatorTranslationScreen
extends RefCounted

## Man Dich thuat vai tro Tac gia (CreatorTranslationScreen): 3 tab
## Tin cua toi / Ung vien / To cao, ke thua dung token man Sang tac.
## Moi ngon ngu chi nhan 1 dich gia, hang cho giu ket qua danh gia 30 ngay,
## doanh thu chi tinh tu INK doc gia da chi de mo khoa chuong ban dich.
## Kinh te khep kin 100 INK = 1 Pi: man hinh khong in them INK va khong co audio.

const ENGINE := preload("res://scripts/creator_translation_engine.gd")
const STATE := preload("res://scripts/author_translation_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const REC_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const TYPES := preload("res://scripts/author_translation_types.gd")
const CT := preload("res://scripts/creator_translation_types.gd")
const LOGIC := preload("res://scripts/waitlist30_days_logic.gd")
const DATA := preload("res://scripts/author_translation_data.gd")
const COMIC_ENGINE := preload("res://scripts/comic_engine.gd")
const COMIC_TYPES := preload("res://scripts/comic_types.gd")
const CREATOR_OVERVIEW := preload("res://scripts/creator_overview_engine.gd")
const CREATOR_OVERVIEW_STATE := preload("res://scripts/creator_overview_state.gd")
const CaseUi := preload("res://scripts/mobile/translation_case_ui.gd")

static var selected_story_id := ""
static var pending_language := ""
static var section := CT.TAB_MINE
static var mine_story_filter := ""

var app: Control
var store: NetStore
var author := ""
var host: VBoxContainer
var body_host: VBoxContainer
var options_cache: Array = []
var tab_buttons: Dictionary = {}
var ui := "en"


func build(p_app: Control, p_host: VBoxContainer) -> void:
	app = p_app
	store = app.store
	author = str(store.current_author_name())
	host = p_host
	STATE.ensure(store, author)
	RECRUITMENT.ensure(store, author)
	_render()


func open_job_form(preferred_story_id: String = "", preferred_language: String = "") -> void:
	if not preferred_story_id.is_empty():
		selected_story_id = preferred_story_id
	if not preferred_language.is_empty():
		pending_language = preferred_language
	section = CT.TAB_APPLICANTS
	_render()


func select_section(key: String) -> void:
	if key not in [CT.TAB_MINE, CT.TAB_APPLICANTS, CT.TAB_COMPLAINTS, CT.TAB_STATS]:
		return
	if section == key:
		return
	section = key
	_render()


func t(text: String) -> String:
	return CT.t(ui, text)


func _render() -> void:
	for child in host.get_children():
		child.queue_free()
	ui = CT.ui_code(store)
	var hub: Dictionary = STATE.ensure(store, author)
	options_cache = ENGINE.story_options(store, app.story_staking, app.read_stats, author, hub, app.comic_state)
	var guide_row := HBoxContainer.new()
	guide_row.name = "CreatorTranslationGuide"
	var guide_fill := Control.new()
	guide_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_row.add_child(guide_fill)
	guide_row.add_child(ExplainComponents.info_button(app, "hiring"))
	host.add_child(guide_row)
	host.add_child(_tabs())
	if options_cache.is_empty():
		host.add_child(MobileUi.empty_card(
			t("Chưa có tác phẩm để tuyển dịch giả"),
			t("Huy hiệu Tác giả tự kích hoạt khi bạn đăng tác phẩm đầu tiên kèm ký quỹ 1.000 INK trong 90 ngày. Sau đó bạn có thể tuyển dịch giả cho từng ngôn ngữ."),
			t("Mở Tác phẩm Sáng tác"),
			_open_works
		))
		return
	if ENGINE.story_option_by_id(options_cache, selected_story_id).is_empty():
		selected_story_id = str((options_cache[0] as Dictionary).get("id", ""))
	body_host = VBoxContainer.new()
	body_host.add_theme_constant_override("separation", 12)
	host.add_child(body_host)
	_render_body()


func _open_works() -> void:
	app.studio_section = "works"
	app.show_studio()


func _tabs() -> Control:
	var shell := UiKit.panel(CT.FIELD_BG, 14, CT.LINE, 1, Vector4(3, 3, 3, 3))
	shell.name = "CreatorTranslationTabs"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	shell.add_child(row)
	tab_buttons = {}
	for pair in CT.tab_labels(ui):
		var key := str(pair[0])
		var chip := Button.new()
		chip.name = "CreatorTab_" + key
		chip.text = str(pair[1])
		chip.focus_mode = Control.FOCUS_NONE
		chip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.custom_minimum_size = Vector2(0, 34)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_override("font", UiKit.ui_font())
		chip.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
		_style_tab(chip, key == section)
		var target := key
		chip.pressed.connect(func() -> void: select_section(target))
		tab_buttons[key] = chip
		row.add_child(chip)
	return shell


func _style_tab(chip: Button, active: bool) -> void:
	chip.add_theme_stylebox_override("normal", UiKit.box(CT.ACCENT if active else Color(0, 0, 0, 0), 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("hover", UiKit.box(CT.ACCENT_DARK if active else CT.PAPER_DEEP, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("pressed", UiKit.box(CT.ACCENT_DARK, 11, Color(0, 0, 0, 0), 0, Vector4(4, 4, 4, 4)))
	chip.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 11))
	chip.add_theme_color_override("font_color", CT.ON_ACCENT if active else CT.MUTED_STRONG)
	chip.add_theme_color_override("font_hover_color", CT.ON_ACCENT if active else CT.TEXT)
	chip.add_theme_color_override("font_pressed_color", CT.ON_ACCENT)
	chip.add_theme_constant_override("outline_size", 0)


func _render_body() -> void:
	if not is_instance_valid(body_host):
		return
	for child in body_host.get_children():
		child.queue_free()
	var option := ENGINE.story_option_by_id(options_cache, selected_story_id)
	var hub: Dictionary = STATE.ensure(store, author)
	var quality_cases: Array = _quality_rows()
	var official: Array = ENGINE.official_rows(store, author, hub, selected_story_id, quality_cases, app.comic_state)
	var groups: Array = ENGINE.waitlist_groups(store, author, selected_story_id, hub, quality_cases, app.comic_state)
	match section:
		CT.TAB_APPLICANTS:
			_build_applicants(option, official, groups)
		CT.TAB_COMPLAINTS:
			_build_complaints()
		CT.TAB_STATS:
			_build_stats(official, groups)
		_:
			_build_mine(hub, option, official, groups)


## Chỉ vụ bản dịch đã đi qua hội đồng kiểm duyệt mới được coi là báo cáo chất
## lượng ở mục Dịch thuật / Sáng tác: còn gom 30 ngày hay đang trong phễu 48h thì
## chưa đẩy yêu cầu Nhắc nhở / Chấm dứt hợp đồng về tác giả.
func _quality_rows() -> Array:
	var out: Array = []
	for raw in app.report_center.translation_quality_rows(author):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if str(row.get("status", "")).is_empty():
			continue
		out.append(row)
	return out


func _section(title: String, meta_text: String = "", action_text: String = "", callback: Callable = Callable()) -> Control:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := UiKit.label(title, 19, CT.TEXT, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if not action_text.is_empty() and callback.is_valid():
		var more := UiKit.button(action_text, true, 9)
		more.custom_minimum_size = Vector2(0, 32)
		more.pressed.connect(callback)
		row.add_child(more)
	stack.add_child(row)
	if not meta_text.is_empty():
		var meta := UiKit.label(meta_text, 8, CT.MUTED)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(meta)
	return stack


## Tab Tin của tôi: chỉ liệt kê những tin tuyển dịch giả chính tác giả đã đăng,
## kèm bộ lọc chọn theo bộ truyện.
func _build_mine(hub: Dictionary, _option: Dictionary, _official: Array, _groups: Array) -> void:
	body_host.add_child(_section(t("Tin tuyển theo ngôn ngữ"), t("Mỗi ngôn ngữ một tin mở · tỷ lệ chia khóa theo hợp đồng"), t("Đăng tin mới"), _open_hiring_picker))
	body_host.add_child(_field_label(t("Bộ lọc theo bộ truyện")))
	var filter := OptionButton.new()
	_style_option_field(filter)
	filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter.add_item(t("Tất cả bộ truyện"))
	filter.set_item_metadata(0, "")
	for raw in options_cache:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw
		filter.add_item(str(item.get("title", "")))
		filter.set_item_metadata(filter.item_count - 1, str(item.get("id", "")))
	for index in filter.item_count:
		if str(filter.get_item_metadata(index)) == mine_story_filter:
			filter.select(index)
	body_host.add_child(filter)
	var list_host := VBoxContainer.new()
	list_host.add_theme_constant_override("separation", 8)
	body_host.add_child(list_host)
	var paint := func(story_id: String) -> void:
		mine_story_filter = story_id
		for child in list_host.get_children():
			list_host.remove_child(child)
			child.queue_free()
		_fill_job_list(list_host, hub, story_id)
	filter.item_selected.connect(func(index: int) -> void:
		paint.call(str(filter.get_item_metadata(index)))
	)
	paint.call(mine_story_filter)


func _fill_job_list(target: VBoxContainer, hub: Dictionary, story_id: String) -> void:
	var jobs: Array = []
	for raw in hub.get("jobs", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		if not story_id.is_empty() and str(job.get("story_id", "")) != story_id:
			continue
		jobs.append(job)
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("created_at_epoch", 0)) > int(b.get("created_at_epoch", 0))
	)
	if jobs.is_empty():
		target.add_child(_note_card(t("Chưa có tin tuyển nào"), t("Bấm Đăng tin mới để tuyển dịch giả cho tác phẩm của bạn.")))
		return
	for raw in jobs:
		target.add_child(_job_row_card(raw))


func _job_row_card(job: Dictionary) -> Control:
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var language := str(job.get("target_language", "en"))
	head.add_child(_lang_badge(language, CT.language_name(language, ui)))
	var open := str(job.get("status", "")) == TYPES.JOB_OPEN
	head.add_child(UiKit.badge(t("Đang tuyển") if open else t("Đã đóng"), CT.GOLD if open else CT.MUTED_STRONG, CT.WARN_BG if open else CT.PAPER_DEEP))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label(str(job.get("created_at", "")), 7, CT.MUTED))
	box.add_child(head)
	box.add_child(UiKit.wrap(str(job.get("story_title", "")), 12, CT.TEXT, true))
	var chapter_start := int(job.get("chapter_start", 1))
	var chapter_end := int(job.get("chapter_end", 0))
	var range_text := t("Từ chương %d trở đi") % chapter_start if chapter_end <= 0 else t("Chương %d–%d") % [chapter_start, chapter_end]
	box.add_child(UiKit.wrap("%s · %s" % [range_text, CT.ink_text(float(job.get("unlock_price_leaf", 0.0)), ui)], 8, CT.MUTED_STRONG))
	box.add_child(UiKit.wrap(t("Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%") % [
		int(job.get("author_pct", 60.0)), int(job.get("translator_pct", 30.0)), int(job.get("platform_pct", 10.0))
	], 8, CT.MUTED))
	var deadline := str(job.get("deadline", ""))
	if not deadline.is_empty():
		box.add_child(UiKit.wrap(t("Hạn nhận hồ sơ: %s") % deadline, 7, CT.MUTED))
	return card


## Tab Thống kê: tổng hợp bản dịch, ứng viên, lượt mở khóa và doanh thu của tác phẩm.
func _build_stats(official: Array, groups: Array) -> void:
	var total_ink := 0.0
	var total_unlocks := 0
	for raw in official:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		total_ink += float((raw as Dictionary).get("author_ink", 0.0))
		total_unlocks += int((raw as Dictionary).get("unlock_count", 0))
	var open_languages := 0
	var waiting := 0
	for raw in groups:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = raw
		if bool(group.get("has_official", false)):
			continue
		open_languages += 1
		waiting += int(group.get("waitlist_count", 0))
	body_host.add_child(_section(t("Thống kê"), t("Tổng hợp bản dịch, ứng viên và doanh thu của tác phẩm")))
	var grid := HFlowContainer.new()
	grid.name = "CreatorStatsGrid"
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	grid.add_child(_stat_tile(t("Bản dịch chính thức"), str(official.size()), t("Tối đa 1 dịch giả / ngôn ngữ / truyện")))
	grid.add_child(_stat_tile(t("Ngôn ngữ đang tuyển"), str(open_languages), t("Chưa có dịch giả chính thức")))
	grid.add_child(_stat_tile(t("Ứng viên trong danh sách chờ"), str(waiting), t("Kết quả đánh giá giữ 30 ngày")))
	grid.add_child(_stat_tile(t("Lượt mở khóa chương bản dịch"), str(total_unlocks), t("Chương đã mở khóa")))
	body_host.add_child(grid)
	body_host.add_child(_stat_tile(t("Doanh thu bản dịch thực nhận"), CT.ink_text(total_ink, ui), CT.pi_text(total_ink, ui)))
	body_host.add_child(_note_card(t("Kinh tế khép kín 100 INK = 1 Pi"), t("Màn hình chỉ tổng hợp số liệu của tác phẩm đang chọn; không in thêm INK.")))


func _stat_tile(title: String, value: String, note_text: String) -> Control:
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(10, 10, 10, 11))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(152, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var title_label := UiKit.tracked(title.to_upper(), 6, CT.MUTED, 1)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.clip_text = false
	box.add_child(title_label)
	var value_label := UiKit.label(value, 15, CT.GOLD, true)
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value_label.clip_text = false
	box.add_child(value_label)
	var note := UiKit.label(note_text, 7, CT.MUTED)
	note.clip_text = false
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	return card


func _language_card(group: Dictionary, option: Dictionary, hub: Dictionary, official: Array) -> Control:
	var language := str(group.get("language", ""))
	var job := _job_for_language(hub, selected_story_id, language)
	var official_raw := LOGIC.official_for_language(official, language)
	var has_official := bool(group.get("has_official", false))
	var is_open := _language_open(group, option, job)
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(13, 11, 13, 11))
	card.name = "CreatorLanguageCard_" + language
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_badge(language, CT.language_name(language, ui)))
	head.add_child(UiKit.spacer())
	var status_text := t("Chưa có tin")
	var tone := CT.MUTED_STRONG
	var bg := CT.PAPER_DEEP
	if has_official:
		status_text = t("Đang có dịch giả")
		tone = CT.OK
		bg = CT.OK_SOFT
	elif is_open:
		status_text = t("Đang tuyển")
		tone = CT.GOLD
		bg = CT.WARN_BG
	elif not job.is_empty():
		status_text = t("Đã đóng")
	head.add_child(UiKit.badge(status_text, tone, bg))
	box.add_child(head)
	var unlock_count := 0
	if not official_raw.is_empty():
		unlock_count = int(official_raw.get("unlock_count", 0))
	box.add_child(UiKit.wrap("%s · %s" % [
		t("%d hồ sơ") % int(group.get("waitlist_count", 0)),
		t("%d lượt mở khóa") % unlock_count
	], 8, CT.MUTED))
	if not official_raw.is_empty():
		var accepted := LOGIC.accepted_row(official_raw, ui)
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		var name := UiKit.label(str(accepted.get("translator", t("Dịch giả"))), 12, CT.TEXT, true)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(name)
		name_row.add_child(UiKit.label(str(accepted.get("progress_text", "")), 8, CT.MUTED_STRONG))
		box.add_child(name_row)
		box.add_child(UiKit.progress(float(accepted.get("progress_pct", 0.0)), 100.0, CT.ACCENT if not bool(accepted.get("terminated", false)) else CT.MUTED, 4))
		box.add_child(UiKit.wrap(t("Doanh thu bản dịch thực nhận"), 7, CT.MUTED))
		box.add_child(UiKit.wrap(str(accepted.get("revenue_text", "")), 11, CT.GOLD, true))
		box.add_child(UiKit.wrap(str(accepted.get("split_text", "")), 7, CT.MUTED))
		if bool(accepted.get("has_warning", false)):
			var warn := HBoxContainer.new()
			warn.add_theme_constant_override("separation", 6)
			var warn_text := UiKit.wrap(t("Bản dịch bị tố cáo vi phạm"), 8, CT.WARN_INK)
			warn_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			warn.add_child(warn_text)
			var view_reports := _ghost(t("Xem tố cáo"), 8)
			view_reports.add_theme_color_override("font_color", CT.ACCENT)
			view_reports.pressed.connect(func() -> void: select_section(CT.TAB_COMPLAINTS))
			warn.add_child(view_reports)
			box.add_child(warn)
	else:
		box.add_child(UiKit.wrap(t("Tỷ lệ chia INK mở khóa"), 7, CT.MUTED))
		var comic_post := _comic_post_for(language) if str(option.get("media", ENGINE.MEDIA_NOVEL)) == ENGINE.MEDIA_COMIC else {}
		if not comic_post.is_empty() and comic_post.has("translator_pct"):
			var comic_story_id := selected_story_id
			var comic_pct := float(comic_post.get("translator_pct", 30.0))
			box.add_child(UiKit.wrap(t("Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%") % [
				int(comic_post.get("author_pct", 90.0 - comic_pct)), int(comic_pct), int(comic_post.get("platform_pct", 10.0))
			], 9, CT.MUTED_STRONG, true))
			var comic_row := HBoxContainer.new()
			comic_row.add_theme_constant_override("separation", 6)
			var comic_spin := _spin(comic_pct, CT.MIN_TRANSLATOR_PCT, CT.MAX_TRANSLATOR_PCT)
			comic_spin.suffix = "%"
			comic_row.add_child(comic_spin)
			var comic_save := _ghost(t("Lưu tỷ lệ"), 8)
			comic_save.pressed.connect(func() -> void:
				var saved: Dictionary = app.comic_state.set_split(comic_story_id, float(comic_spin.value))
				if bool(saved.get("ok", false)):
					app.toast(t("Đã lưu tỷ lệ chia %d%% cho dịch giả.") % int(saved.get("translator_pct", comic_spin.value)))
					_render()
				else:
					app.toast(CT.t(ui, str(saved.get("message", "Không tìm thấy tin tuyển này."))))
			)
			comic_row.add_child(comic_save)
			comic_row.add_child(UiKit.spacer())
			box.add_child(comic_row)
		elif job.is_empty():
			box.add_child(UiKit.wrap(t("Chưa đặt tỷ lệ · đăng tin tuyển để tác giả chọn tỷ lệ chia cho dịch giả."), 8, CT.MUTED_STRONG))
		else:
			var author_pct := int(job.get("author_pct", 60))
			var translator_pct := int(job.get("translator_pct", 30))
			var platform_pct := int(job.get("platform_pct", 10))
			box.add_child(UiKit.wrap(t("Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%") % [author_pct, translator_pct, platform_pct], 9, CT.MUTED_STRONG, true))
			var split_row := HBoxContainer.new()
			split_row.add_theme_constant_override("separation", 6)
			var spin := _spin(float(translator_pct), CT.MIN_TRANSLATOR_PCT, CT.MAX_TRANSLATOR_PCT)
			spin.suffix = "%"
			split_row.add_child(spin)
			var save := _ghost(t("Lưu tỷ lệ"), 8)
			var job_id := str(job.get("id", ""))
			save.pressed.connect(func() -> void: _save_split(job_id, float(spin.value)))
			split_row.add_child(save)
			split_row.add_child(UiKit.spacer())
			box.add_child(split_row)
			box.add_child(UiKit.wrap("%s: %s" % [t("Giá mở khóa mỗi chương"), CT.ink_text(float(job.get("unlock_price_leaf", 0.0)), ui)], 8, CT.MUTED_STRONG))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	actions.add_child(UiKit.spacer())
	if not job.is_empty():
		var toggle := _ghost(t("Tạm đóng") if is_open else t("Mở tuyển"), 9)
		var job_id := str(job.get("id", ""))
		toggle.pressed.connect(func() -> void: _toggle_job(job_id, is_open))
		actions.add_child(toggle)
	var post := _ghost(t("Đăng tin mới"), 9)
	post.add_theme_color_override("font_color", CT.ACCENT)
	post.pressed.connect(_open_hiring_picker)
	actions.add_child(post)
	box.add_child(actions)
	return card


func _save_split(job_id: String, translator_pct: float) -> void:
	var result: Dictionary = STATE.update_job_split(store, author, job_id, translator_pct)
	if bool(result.get("ok", false)):
		app.toast(t("Đã lưu tỷ lệ chia %d%% cho dịch giả.") % int(result.get("translator_pct", translator_pct)))
		_render()
		return
	app.toast(CT.t(ui, str(result.get("message", "Không tìm thấy tin tuyển này."))))


func _toggle_job(job_id: String, was_open: bool) -> void:
	var ok := STATE.set_job_status(store, author, job_id, TYPES.JOB_CLOSED if was_open else TYPES.JOB_OPEN)
	if ok:
		app.toast(t("Tin tuyển đã tạm đóng.") if was_open else t("Tin tuyển đã mở lại."))
		_render()


func _job_for_language(hub: Dictionary, story_id: String, language: String) -> Dictionary:
	var latest := {}
	var open := {}
	for raw in hub.get("jobs", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		if str(job.get("story_id", "")) != story_id:
			continue
		if str(job.get("target_language", "")).to_lower() != str(language).to_lower():
			continue
		if str(job.get("status", "")) == TYPES.JOB_OPEN:
			if open.is_empty() or int(job.get("created_at_epoch", 0)) > int(open.get("created_at_epoch", 0)):
				open = job
		if latest.is_empty() or int(job.get("created_at_epoch", 0)) > int(latest.get("created_at_epoch", 0)):
			latest = job
	if not open.is_empty():
		return open
	return latest


func _comic_post_for(language: String) -> Dictionary:
	if app.comic_state == null:
		return {}
	return app.comic_state.post_by_id("cp_%s_%s" % [selected_story_id, language])


func _language_open(group: Dictionary, option: Dictionary, job: Dictionary) -> bool:
	if bool(group.get("has_official", false)):
		return false
	if str(option.get("media", ENGINE.MEDIA_NOVEL)) == ENGINE.MEDIA_COMIC:
		return not _comic_post_for(str(group.get("language", ""))).is_empty()
	return not job.is_empty() and str(job.get("status", "")) == TYPES.JOB_OPEN


func _build_applicants(option: Dictionary, official: Array, groups: Array) -> void:
	body_host.add_child(_field_label(t("Bộ lọc theo bộ truyện")))
	var filter := OptionButton.new()
	_style_option_field(filter)
	filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in options_cache.size():
		var item: Dictionary = options_cache[index]
		filter.add_item(str(item.get("title", "")))
		filter.set_item_metadata(index, str(item.get("id", "")))
		if str(item.get("id", "")) == selected_story_id:
			filter.select(index)
	filter.item_selected.connect(func(index: int) -> void:
		selected_story_id = str(filter.get_item_metadata(index))
		pending_language = ""
		_render()
	)
	body_host.add_child(filter)
	body_host.add_child(_section(t("Đã nhận"), t("Tối đa 1 dịch giả / ngôn ngữ / truyện")))
	if official.is_empty():
		body_host.add_child(_note_card(t("Chưa có bản dịch chính thức"), t("Ngôn ngữ chưa có dịch giả sẽ nằm ở hàng chờ bên dưới, hoặc cần đăng tin tuyển mới kèm bài test.")))
	else:
		for raw in official:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			body_host.add_child(_accepted_card(LOGIC.accepted_row(raw, ui), raw))

	body_host.add_child(_section(t("Danh sách chờ")))
	if groups.is_empty():
		body_host.add_child(_note_card(t("Chưa có ngôn ngữ nào cần tuyển"), t("Đăng tin tuyển dịch giả mới để mở hàng chờ cho tác phẩm này.")))
	for raw in groups:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		body_host.add_child(_waitlist_group_card(raw, option))


func _accepted_card(display: Dictionary, raw: Dictionary) -> Control:
	var terminated := bool(raw.get("terminated", false))
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_badge(str(raw.get("language", "en")), CT.language_name(str(raw.get("language", "en")), ui)))
	var name := UiKit.label(str(display.get("translator", t("Dịch giả"))), 12, CT.TEXT, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(UiKit.badge(str(display.get("status_text", "")), CT.MUTED_STRONG if terminated else CT.OK, CT.PAPER_DEEP if terminated else CT.OK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.wrap(t("Tiến độ chương đã dịch"), 7, CT.MUTED))
	box.add_child(UiKit.wrap(str(display.get("progress_text", "")), 9, CT.MUTED_STRONG, true))
	box.add_child(UiKit.progress(float(display.get("progress_pct", 0.0)), 100.0, CT.MUTED if terminated else CT.ACCENT, 4))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	stats.add_child(_mini_stat(t("Chương đã mở khóa"), str(display.get("unlock_text", "")), CT.TEXT))
	stats.add_child(_mini_stat(t("Thực nhận"), str(display.get("revenue_text", "")), CT.GOLD))
	box.add_child(stats)
	box.add_child(UiKit.wrap(str(display.get("split_text", "")), 7, CT.MUTED))
	box.add_child(UiKit.wrap(str(display.get("lock_text", "")), 7, CT.MUTED))
	if bool(display.get("has_warning", false)):
		var warn := UiKit.panel(CT.WARN_BG, 10, CT.WARN_LINE, 1, Vector4(10, 8, 10, 8))
		var wbox := VBoxContainer.new()
		wbox.add_theme_constant_override("separation", 3)
		warn.add_child(wbox)
		wbox.add_child(UiKit.wrap(t("Bản dịch bị tố cáo vi phạm"), 9, CT.WARN_INK, true))
		wbox.add_child(UiKit.wrap(str(raw.get("quality_meta", "")), 7, CT.WARN_INK))
		wbox.add_child(UiKit.wrap(str(raw.get("quality_note", "")), 8, CT.MUTED_STRONG))
		box.add_child(warn)
	var end := _ghost(t("Xử lý tố cáo"), 9)
	end.disabled = not bool(display.get("can_terminate", false))
	if bool(display.get("can_terminate", false)):
		end.add_theme_color_override("font_color", CT.ACCENT)
		end.add_theme_color_override("font_hover_color", CT.ACCENT_DARK)
		var case_id := str(display.get("case_id", ""))
		end.pressed.connect(func() -> void: CaseUi.open_author_case(app, case_id, func() -> void: _render()))
	box.add_child(end)
	if terminated:
		box.add_child(UiKit.wrap(t("Hợp đồng đã chấm dứt"), 8, CT.MUTED))
	elif not bool(display.get("can_terminate", false)):
		box.add_child(UiKit.wrap(t("Chấm dứt hợp đồng chỉ mở khi có báo cáo chất lượng đang chờ xử lý."), 7, CT.MUTED))
	if bool(display.get("has_warning", false)):
		var view_reports := _ghost(t("Xem tố cáo"), 8)
		view_reports.add_theme_color_override("font_color", CT.ACCENT)
		view_reports.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		view_reports.pressed.connect(func() -> void: select_section(CT.TAB_COMPLAINTS))
		box.add_child(view_reports)
	return card


func _mini_stat(title: String, value: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.tracked(title.to_upper(), 6, CT.MUTED, 1))
	box.add_child(UiKit.wrap(value, 10, color, true))
	return box


func _waitlist_group_card(group: Dictionary, _option: Dictionary) -> Control:
	var view := LOGIC.group_row(group, ui)
	var has_official := bool(view.get("has_official", false))
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_badge(str(view.get("language", "en")), CT.language_name(str(view.get("language", "en")), ui)))
	head.add_child(UiKit.spacer())
	if has_official:
		head.add_child(UiKit.badge(t("ĐÃ CÓ DỊCH GIẢ"), CT.OK, CT.OK_SOFT))
	elif int(view.get("selectable_count", 0)) > 0:
		head.add_child(UiKit.badge(t("SẴN SÀNG CHỌN"), CT.GOLD, CT.WARN_BG))
	elif int(view.get("reviewing_count", 0)) > 0:
		head.add_child(UiKit.badge(t("ĐANG CHẤM MÙ"), CT.WARN_INK, CT.WARN_BG))
	box.add_child(head)
	box.add_child(UiKit.wrap(str(view.get("counts_text", "")), 9, CT.TEXT, true))
	var note := str(view.get("note", ""))
	if not note.is_empty():
		box.add_child(UiKit.wrap(note, 8, CT.WARN_INK if int(view.get("expired_count", 0)) > 0 else CT.MUTED))
	for raw in group.get("candidates", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = raw
		box.add_child(_candidate_card(LOGIC.candidate_row(candidate, has_official, ui), candidate))
	return card


func _candidate_card(display: Dictionary, raw: Dictionary) -> Control:
	var status := str(display.get("status", ""))
	var card := UiKit.panel(CT.FIELD_BG, 11, CT.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var name := UiKit.label(str(display.get("pen_name", t("Dịch giả"))), 11, CT.TEXT, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	var tone := CT.OK
	var bg := CT.OK_SOFT
	if status == ENGINE.STATUS_EXPIRED:
		tone = CT.MUTED_STRONG
		bg = CT.PAPER_DEEP
	elif status == ENGINE.STATUS_REVIEWING:
		tone = CT.WARN_INK
		bg = CT.WARN_BG
	head.add_child(UiKit.badge(str(display.get("status_text", "")), tone, bg))
	box.add_child(head)
	var days := str(display.get("days_text", ""))
	if not days.is_empty():
		box.add_child(UiKit.wrap(days, 8, CT.GOLD if LOGIC.is_waitlist_status(status) else CT.MUTED, true))
	box.add_child(UiKit.wrap(str(display.get("deposit_text", "")), 8, CT.MUTED_STRONG))
	if bool(display.get("has_scores", false)):
		box.add_child(UiKit.wrap(t("Kết quả đánh giá trước đó được giữ nguyên"), 7, CT.MUTED))
		for line in display.get("evaluation_lines", []):
			box.add_child(UiKit.wrap(str(line), 8, CT.MUTED_STRONG))
	else:
		box.add_child(UiKit.wrap(str(display.get("review_waiting_text", "")), 8, CT.MUTED))
	box.add_child(UiKit.wrap(str(display.get("split_text", "")), 7, CT.MUTED))
	var can_select := bool(display.get("can_select", false))
	var pick := UiKit.button(str(display.get("select_label", t("Chọn dịch giả này"))), can_select, 8)
	pick.disabled = not can_select
	var row_copy := raw.duplicate(true)
	var view_copy := display.duplicate(true)
	pick.pressed.connect(func() -> void: _open_select_sheet(row_copy, view_copy))
	box.add_child(pick)
	if status == ENGINE.STATUS_EXPIRED or (LOGIC.is_waitlist_status(status) and int(display.get("days_left", 0)) <= 0):
		var renew := UiKit.button(t("Đăng tuyển mới"), true, 9)
		renew.name = "RenewJobButton"
		renew.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		renew.custom_minimum_size = Vector2(0, 32)
		var language_code := str(display.get("language", ""))
		renew.pressed.connect(func() -> void:
			_open_test_sheet(ENGINE.story_option_by_id(options_cache, selected_story_id), language_code)
		)
		box.add_child(renew)
	return card


func _open_select_sheet(raw: Dictionary, display: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet(t("Chọn dịch giả từ hàng chờ"), 600.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.wrap(str(display.get("pen_name", t("Dịch giả"))), 16, CT.TEXT, true))
	body.add_child(UiKit.wrap("%s · %s" % [CT.language_name(str(display.get("language", "")), ui), str(display.get("status_text", ""))], 9, CT.MUTED))
	body.add_child(UiKit.wrap(t("Kết quả đánh giá trước đó được giữ nguyên; ứng viên không phải làm lại bài test."), 8, CT.MUTED_STRONG))
	for line in display.get("evaluation_lines", []):
		body.add_child(UiKit.wrap(str(line), 9, CT.MUTED_STRONG))
	body.add_child(UiKit.wrap(t("Nhận xét gốc của hội đồng được lưu bằng ngôn ngữ đích và không hiển thị cho tác giả; bạn chỉ cần điểm số và kết luận."), 8, CT.MUTED))
	var escrow := UiKit.panel(CT.WARN_BG, 10, CT.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var escrow_box := VBoxContainer.new()
	escrow_box.add_theme_constant_override("separation", 3)
	escrow.add_child(escrow_box)
	escrow_box.add_child(UiKit.wrap(str(display.get("deposit_text", "")), 9, CT.WARN_INK, true))
	escrow_box.add_child(UiKit.wrap(t("Chốt chọn sẽ trừ đúng 200 INK cọc đang giữ trong ESCROW (100 INK = 1 Pi), không trừ thêm ví tác giả và không in INK mới."), 8, CT.MUTED_STRONG))
	body.add_child(escrow)
	var footer: VBoxContainer = sheet["footer"]
	var confirm := UiKit.button(t("Xác nhận chọn dịch giả"), true, 10)
	confirm.disabled = not bool(display.get("can_select", false))
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = ENGINE.select_candidate(store, author, raw, app.wallet_state, app.comic_state)
		if bool(result.get("ok", false)):
			app.toast(t("Đã chọn dịch giả."))
			app._close_sheets()
			pending_language = ""
			_render()
			return
		app.toast(str(display.get("block_reason", t("Không thể chọn dịch giả."))))
	)
	footer.add_child(confirm)
	var cancel := _ghost(t("Huỷ"), 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _build_complaints() -> void:
	var reports: Array = []
	var handled: Array = []
	for raw in app.report_center.translation_quality_rows(author):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var status := str(row.get("status", ""))
		if status.is_empty():
			continue
		if status == REC_TYPES.QUALITY_PENDING:
			reports.append(row)
		elif handled.size() < 6:
			handled.append(row)
	# Mọi tác phẩm của tác giả đều hiện ở đây, không phụ thuộc bộ truyện đang
	# chọn: vụ việc đã kết luận vi phạm không được phép bị ẩn.
	body_host.add_child(_section(t("Bản dịch đang bị tố cáo"), t("Đồng bộ với Việc cần xử lý ngay ở Tổng quan Sáng tác")))
	if reports.is_empty():
		body_host.add_child(_note_card(t("Không có báo cáo nào đang chờ xử lý"), t("Chỉ vụ việc đã được hội đồng kết luận đúng vi phạm mới về đây để tác giả chọn Nhắc nhở hoặc Chấm dứt hợp đồng.")))
	else:
		for raw in reports:
			body_host.add_child(_report_card(raw))
	if not handled.is_empty():
		body_host.add_child(_section(t("Đã xử lý gần đây"), "", "", Callable()))
		for raw in handled:
			body_host.add_child(_history_row(raw))


func _report_card(raw: Dictionary) -> Control:
	var card := UiKit.panel(CT.SURFACE, 14, CT.LINE, 1, Vector4(13, 11, 13, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.tracked(t("Bản dịch bị tố cáo vi phạm").to_upper(), 6, CT.ACCENT, 1))
	var story_title := str(raw.get("story_title", "")).strip_edges()
	if not story_title.is_empty():
		box.add_child(UiKit.wrap(story_title, 11, CT.TEXT, true))
	box.add_child(UiKit.wrap(t("Chương %d · %s") % [int(raw.get("chapter_index", 0)), CT.language_name(str(raw.get("language", "")), ui)], 13, CT.TEXT, true))
	box.add_child(UiKit.wrap("%s · %s" % [
		t("Dịch giả: %s") % str(raw.get("translator", t("Dịch giả"))),
		t("Báo cáo %s · người tố cáo: %s") % [str(raw.get("reported_label", t("gần đây"))), str(raw.get("reporter", t("Độc giả ẩn danh")))]
	], 8, CT.MUTED))
	var note := UiKit.panel(CT.WARN_BG, 10, CT.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	note.add_child(UiKit.wrap(str(raw.get("note", "")), 9, CT.WARN_INK))
	box.add_child(note)
	var detail := UiKit.button(t("Xem chi tiết"), false, 9)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.custom_minimum_size = Vector2(0, 34)
	var row_copy := raw.duplicate(true)
	detail.pressed.connect(func() -> void: _open_report_detail(row_copy))
	box.add_child(detail)
	return card


func _handled_reports() -> Array:
	var out: Array = []
	for raw in _quality_rows():
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) != selected_story_id:
			continue
		if str(case_data.get("status", "")).is_empty() or str(case_data.get("status", "")) == REC_TYPES.QUALITY_PENDING:
			continue
		out.append(case_data)
		if out.size() >= 6:
			break
	return out


func _history_row(raw: Dictionary) -> Control:
	var card := UiKit.panel(CT.FIELD_BG, 11, CT.LINE, 1, Vector4(10, 8, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := UiKit.label(t("Chương %d · %s") % [int(raw.get("chapter_index", 0)), CT.language_name(str(raw.get("language", "")), ui)], 10, CT.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var terminated := str(raw.get("status", "")) == REC_TYPES.QUALITY_TERMINATED
	head.add_child(UiKit.badge(t("Đã chấm dứt") if terminated else t("Đã nhắc nhở · giữ hợp đồng"), CT.MUTED_STRONG if terminated else CT.WARN_INK, CT.PAPER_DEEP if terminated else CT.WARN_BG))
	box.add_child(head)
	box.add_child(UiKit.wrap("%s · %s" % [str(raw.get("translator", t("Dịch giả"))), str(raw.get("reported_label", ""))], 7, CT.MUTED))
	var note := str(raw.get("decision_note", raw.get("note", "")))
	if not note.is_empty():
		box.add_child(UiKit.wrap(note, 8, CT.MUTED_STRONG))
	var detail := _ghost(t("Xem chi tiết"), 8)
	detail.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row_copy := raw.duplicate(true)
	detail.pressed.connect(func() -> void: _open_report_detail(row_copy))
	box.add_child(detail)
	return card


## Chi tiết một vụ tố cáo: mở sheet chuẩn của Trung tâm tố cáo. Tác giả luôn có
# đủ hai lựa chọn Nhắc nhở và Chấm dứt hợp đồng, kể cả lần vi phạm thứ hai.
func _open_report_detail(raw: Dictionary) -> void:
	var case_id := str(raw.get("case_id", raw.get("id", "")))
	CaseUi.open_author_case(app, case_id, func() -> void: _render())
	return




func _test_rule_lines(media: String) -> Array:
	if str(media) == ENGINE.MEDIA_COMIC:
		return [
			t("Chọn đúng chương và đúng %d ảnh làm bài test dịch giả.") % int(ENGINE.TEST_IMAGE_COUNT),
			t("Ảnh phải đạt chuẩn: rộng ≥ %dpx (khuyến nghị %dpx), cao ≥ %dpx, tỷ lệ %.2f–%.2f, định dạng %s, tối đa %s KB.") % [
				int(COMIC_TYPES.SPEC_MIN_WIDTH), int(COMIC_TYPES.SPEC_TARGET_WIDTH), int(COMIC_TYPES.SPEC_MIN_HEIGHT),
				float(COMIC_TYPES.SPEC_RATIO_MIN), float(COMIC_TYPES.SPEC_RATIO_MAX),
				" / ".join(PackedStringArray(COMIC_TYPES.SPEC_FORMATS)), UiKit.token(float(COMIC_TYPES.SPEC_MAX_KB))
			]
		]
	return [
		t("Chọn đoạn hoặc chương văn bản gốc làm bài test dịch giả (%d–%d từ).") % [int(ENGINE.NOVEL_MIN_WORDS), int(ENGINE.NOVEL_MAX_WORDS)],
		t("Ứng viên nộp bản dịch thử; hội đồng bản ngữ chấm mù 10 ngày trước khi tác giả quyết định.")
	]


func _novel_form(group: Dictionary, option: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var story_id := str(option.get("id", ""))
	var chapter_count := int(option.get("chapters", 0))
	if chapter_count <= 0:
		box.add_child(UiKit.wrap(t("Tác phẩm chưa có chương nào. Hãy đăng chương đầu tiên trong Tác phẩm Sáng tác trước khi tuyển dịch giả."), 8, CT.WARN_INK))
		return box
	var source_language := str(option.get("original_language", "vi"))
	var target_language := str(group.get("language", "en"))
	box.add_child(UiKit.wrap(t("Cặp ngôn ngữ: %s → %s") % [
		CT.language_name(source_language, ui), CT.language_name(target_language, ui)
	], 8, CT.MUTED_STRONG))
	var chapters: Array = store.chapters_of(story_id)
	box.add_child(_field_label(t("Lựa chọn chương")))
	var chapter_select := OptionButton.new()
	_style_option_field(chapter_select)
	chapter_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in chapters.size():
		var chapter: Dictionary = chapters[index]
		var number := int(chapter.get("index", index + 1))
		chapter_select.add_item(t("Chương %d") % number)
		chapter_select.set_item_metadata(index, number)
	chapter_select.select(0)
	box.add_child(chapter_select)
	box.add_child(_field_label(t("Đoạn văn gốc làm bài test · 200–500 từ")))
	var sample := _text_area(_chapter_text(story_id, int(chapter_select.get_item_metadata(0))), 118, t("Dán đoạn văn gốc 200–500 từ…"))
	box.add_child(sample)
	var words := UiKit.wrap("", 8, CT.MUTED)
	box.add_child(words)
	box.add_child(_field_label(t("Tiêu chí chấm · chọn 2–3")))
	var checks: Array = []
	var criteria_values: Array = []
	for index in TYPES.REVIEW_CRITERIA.size():
		var criterion := str(TYPES.REVIEW_CRITERIA[index])
		var check := CheckBox.new()
		check.text = t(criterion)
		check.button_pressed = index < 2
		_style_check(check)
		box.add_child(check)
		checks.append(check)
		criteria_values.append(criterion)
	var price := {"ink": 10}
	box.add_child(_price_block(price))
	var share := {"author": 60.0, "translator": 30.0}
	box.add_child(_split_block(share))
	var pace := _line(t("Tối thiểu 2 chương/tuần"))
	box.add_child(_field_label(t("Nhịp độ cập nhật")))
	box.add_child(pace)
	var deadline := _line(_deadline_default())
	box.add_child(_field_label(t("Hạn nhận hồ sơ · ngày/tháng/năm")))
	box.add_child(deadline)
	var blind := CheckBox.new()
	blind.text = t("Kiểm duyệt mù bắt buộc bởi người bản ngữ")
	blind.button_pressed = true
	blind.disabled = true
	_style_check(blind)
	box.add_child(blind)
	var error := UiKit.wrap("", 8, CT.WARN_INK)
	var submit := UiKit.button(t("Đăng tin tuyển cho %s") % CT.language_name(target_language, ui), true, 9)
	box.add_child(submit)
	box.add_child(error)
	sample.text_changed.connect(func() -> void: _novel_word_state(sample, words, submit))
	_novel_word_state(sample, words, submit)
	chapter_select.item_selected.connect(func(index: int) -> void:
		sample.text = _chapter_text(story_id, int(chapter_select.get_item_metadata(index)))
		_novel_word_state(sample, words, submit)
	)
	submit.pressed.connect(func() -> void:
		var check: Dictionary = ENGINE.novel_test_check(sample.text)
		if not bool(check.get("ok", false)):
			error.text = _novel_message(check)
			app.toast(error.text)
			return
		var selected: Array = []
		for index in checks.size():
			if (checks[index] as CheckBox).button_pressed:
				selected.append(str(criteria_values[index]))
		var result: Dictionary = STATE.create_job(store, author, {
			"story_id": story_id,
			"chapter_start": int(chapter_select.get_item_metadata(chapter_select.selected)),
			"chapter_end": 0,
			"source_language": source_language,
			"target_language": target_language,
			"sample_source": sample.text,
			"criteria": selected,
			"author_pct": float(share.get("author", 60.0)),
			"translator_pct": float(share.get("translator", 30.0)),
			"platform_pct": 10.0,
			"allow_negotiation": false,
			"unlock_price_leaf": float(int(price.get("ink", 0))),
			"weekly_pace": pace.text.strip_edges(),
			"deadline": deadline.text.strip_edges(),
			"blind_review": true
		})
		if bool(result.get("ok", false)):
			pending_language = ""
			section = CT.TAB_APPLICANTS
			app.toast(t("Đã đăng tin tuyển %s → %s · chờ ứng viên nộp bài test.") % [
				CT.language_name(source_language, ui), CT.language_name(target_language, ui)
			])
			app._close_sheets()
			_render()
			return
		error.text = t("Mọi ngôn ngữ của tác phẩm này đã có dịch giả chính thức.") if str(result.get("message", "")).contains("đã có dịch giả") else t("Không thể đăng tin.")
		app.toast(error.text)
	)
	return box


func _novel_message(check: Dictionary) -> String:
	var words := int(check.get("words", 0))
	var minimum := int(check.get("min", ENGINE.NOVEL_MIN_WORDS))
	var maximum := int(check.get("max", ENGINE.NOVEL_MAX_WORDS))
	if words <= 0:
		return t("Chưa có đoạn văn bản nào cho bài test dịch giả.")
	if words < minimum:
		return t("Đoạn test cần ít nhất %d từ (đang có %d từ).") % [minimum, words]
	if words > maximum:
		return t("Đoạn test tối đa %d từ (đang có %d từ).") % [maximum, words]
	return t("%d từ · đạt yêu cầu %d–%d từ.") % [words, minimum, maximum]


func _novel_word_state(sample: TextEdit, words: Label, submit: Button) -> void:
	var check: Dictionary = ENGINE.novel_test_check(sample.text)
	words.text = _novel_message(check)
	words.add_theme_color_override("font_color", CT.OK if bool(check.get("ok", false)) else CT.WARN_INK)
	submit.disabled = not bool(check.get("ok", false))


## Nội dung thật của chương đã chọn, cắt về giới hạn từ của bài test dịch thuật.
func _chapter_text(story_id: String, chapter_index: int) -> String:
	var chapter: Dictionary = store.get_chapter(story_id, chapter_index)
	var parts: Array = []
	for raw in chapter.get("body", []):
		var text := str(raw).strip_edges()
		if not text.is_empty():
			parts.append(text)
	var joined := "\n\n".join(PackedStringArray(parts))
	var maximum := int(ENGINE.NOVEL_MAX_WORDS)
	if DATA.count_words(joined) > maximum:
		joined = DATA.trim_words(joined, maximum)
	return joined


## Khối "Giá mở khóa" đồng bộ với phần chỉnh sửa chương: ô INK, quy đổi Pi và chip giá.
func _price_block(state: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_field_label(t("Giá mở khóa")))
	head.add_child(UiKit.spacer())
	var pi_inline := UiKit.wrap("", 8, CT.MUTED)
	head.add_child(pi_inline)
	box.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var field := _line(str(int(state.get("ink", 10))))
	field.custom_minimum_size = Vector2(92, 40)
	field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(field)
	row.add_child(UiKit.label("INK", 10, CT.GOLD, true))
	row.add_child(UiKit.spacer())
	var pi_value := UiKit.wrap("", 11, CT.TEXT, true)
	row.add_child(pi_value)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	box.add_child(chips)
	_sync_price(str(int(state.get("ink", 10))), state, field, pi_inline, pi_value, chips)
	field.text_changed.connect(func(text: String) -> void: _sync_price(text, state, field, pi_inline, pi_value, chips))
	box.add_child(UiKit.wrap(t("1 Pi = 100 INK"), 7, CT.MUTED))
	return box


func _sync_price(text: String, state: Dictionary, field: LineEdit, pi_inline: Label, pi_value: Label, chips: HFlowContainer) -> void:
	state["ink"] = maxi(0, int(text.strip_edges()))
	var pi_text := "= %s" % CT.pi_text(float(state["ink"]), ui)
	pi_inline.text = pi_text
	pi_value.text = pi_text
	for child in chips.get_children():
		child.queue_free()
	for raw in [6, 8, 10, 18]:
		var amount := int(raw)
		var chip := UiKit.chip("%d INK" % amount, int(state["ink"]) == amount, 8)
		chip.custom_minimum_size = Vector2(0, 28)
		chip.pressed.connect(func() -> void:
			field.text = str(amount)
			_sync_price(str(amount), state, field, pi_inline, pi_value, chips)
		)
		chips.add_child(chip)


## Cài đặt tỷ lệ chia lợi nhuận bản dịch: cùng nhịp thị giác với khối Giá mở khóa
## (tiêu đề + phụ chú, ba ô tỷ lệ, hàng chip chọn nhanh, dòng ghi chú).
## Nền tảng cố định 10%, tác giả + dịch giả = 90%.
func _split_block(state: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_field_label(t("Cài đặt tỷ lệ chia lợi nhuận bản dịch")))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.wrap(t("Tổng 100%"), 8, CT.MUTED))
	box.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var author_field := _share_box(row, t("Tác giả"), int(round(float(state.get("author", 60.0)))))
	var translator_field := _share_box(row, t("Dịch giả"), int(round(float(state.get("translator", 30.0)))))
	_share_static(row, t("Nền tảng"), "10%")
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	box.add_child(chips)
	_sync_share(state, author_field, translator_field, chips)
	author_field.text_changed.connect(func(text: String) -> void:
		state["author"] = clampf(float(int(text.strip_edges())), CT.MIN_TRANSLATOR_PCT, CT.MAX_TRANSLATOR_PCT)
		state["translator"] = 90.0 - float(state["author"])
		_sync_share(state, author_field, translator_field, chips)
	)
	translator_field.text_changed.connect(func(text: String) -> void:
		state["translator"] = clampf(float(int(text.strip_edges())), CT.MIN_TRANSLATOR_PCT, CT.MAX_TRANSLATOR_PCT)
		state["author"] = 90.0 - float(state["translator"])
		_sync_share(state, author_field, translator_field, chips)
	)
	box.add_child(UiKit.wrap(t("Dịch giả 10–80% theo bước 1% · tác giả nhận phần còn lại của 90% · nền tảng cố định 10%"), 7, CT.MUTED))
	return box


func _share_box(row: HBoxContainer, caption: String, value: int) -> LineEdit:
	var card := UiKit.panel(CT.FIELD_BG, 10, CT.LINE, 1, Vector4(9, 7, 9, 7))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	card.add_child(col)
	col.add_child(UiKit.wrap(caption, 7, CT.MUTED))
	var line_row := HBoxContainer.new()
	line_row.add_theme_constant_override("separation", 4)
	col.add_child(line_row)
	var field := _line(str(value))
	field.custom_minimum_size = Vector2(46, 30)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_stylebox_override("normal", UiKit.box(CT.SURFACE, 8, CT.LINE, 1, Vector4(6, 4, 6, 4)))
	field.add_theme_stylebox_override("focus", UiKit.box(CT.SURFACE, 8, CT.ACCENT, 1, Vector4(6, 4, 6, 4)))
	line_row.add_child(field)
	line_row.add_child(UiKit.label("%", 9, CT.MUTED_STRONG, true))
	row.add_child(card)
	return field


func _share_static(row: HBoxContainer, caption: String, value: String) -> Control:
	var card := UiKit.panel(CT.PAPER_DEEP, 10, CT.LINE, 1, Vector4(9, 7, 9, 7))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	card.add_child(col)
	col.add_child(UiKit.wrap(caption, 7, CT.MUTED))
	var value_row := HBoxContainer.new()
	value_row.custom_minimum_size = Vector2(0, 30)
	value_row.add_theme_constant_override("separation", 4)
	col.add_child(value_row)
	value_row.add_child(UiKit.wrap(value, 10, CT.MUTED_STRONG, true))
	row.add_child(card)
	return card


func _sync_share(state: Dictionary, author_field: LineEdit, translator_field: LineEdit, chips: HFlowContainer) -> void:
	var author := int(round(float(state.get("author", 60.0))))
	var translator := int(round(float(state.get("translator", 30.0))))
	if author_field.text != str(author):
		author_field.text = str(author)
	if translator_field.text != str(translator):
		translator_field.text = str(translator)
	for child in chips.get_children():
		child.queue_free()
	for raw in [[60, 30], [70, 20], [50, 40]]:
		var pair: Array = raw
		var chip := UiKit.chip("%d / %d" % [int(pair[0]), int(pair[1])], author == int(pair[0]), 8)
		chip.custom_minimum_size = Vector2(0, 28)
		chip.pressed.connect(func() -> void:
			state["author"] = float(pair[0])
			state["translator"] = float(pair[1])
			_sync_share(state, author_field, translator_field, chips)
		)
		chips.add_child(chip)


func _comic_form(group: Dictionary, option: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var story_id := str(option.get("id", ""))
	var story: Dictionary = store.story_by_id(story_id)
	var target := str(story.get("translation_target", story.get("translation_target_language", "en"))).to_lower()
	if str(group.get("language", "")).to_lower() != target:
		box.add_child(UiKit.wrap(t("Truyện tranh chỉ mở tuyển một ngôn ngữ đích (%s). Không thể tạo tin cho %s.") % [
			CT.language_name(target, ui), CT.language_name(str(group.get("language", "")), ui)
		], 8, CT.WARN_INK))
		return box
	var chapter_count := int(option.get("chapters", 0))
	if chapter_count <= 0:
		box.add_child(UiKit.wrap(t("Truyện tranh chưa có chương ảnh nào để chọn bài test."), 8, CT.WARN_INK))
		return box
	var chapter_row := HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 5)
	chapter_row.add_child(_field_label(t("Chương test")))
	var chapter_select := OptionButton.new()
	_style_option(chapter_select)
	chapter_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selection: Dictionary = app.comic_state.selection_for(story_id)
	var default_index := 0
	for index in chapter_count:
		var number := index + 1
		chapter_select.add_item(t("Chương %d") % number)
		chapter_select.set_item_metadata(index, number)
		if int(selection.get("chapter_index", 0)) == number:
			default_index = index
	chapter_select.select(default_index)
	chapter_row.add_child(chapter_select)
	box.add_child(chapter_row)
	box.add_child(_field_label(t("Chọn đúng 10 ảnh đạt chuẩn kích thước")))
	var images_host := VBoxContainer.new()
	images_host.add_theme_constant_override("separation", 2)
	box.add_child(images_host)
	var count_label := UiKit.wrap("", 8, CT.MUTED)
	box.add_child(count_label)
	var share := {"author": 60.0, "translator": 30.0}
	box.add_child(_split_block(share))
	var message := UiKit.wrap("", 8, CT.WARN_INK)
	var submit := UiKit.button(t("Đăng tin tuyển 10 ảnh"), true, 9)
	var state := {"checked": {}, "images": []}
	if not selection.is_empty():
		for raw_id in selection.get("image_ids", []):
			(state["checked"] as Dictionary)[str(raw_id)] = true
	box.add_child(submit)
	box.add_child(message)
	var refresh := func() -> void:
		for child in images_host.get_children():
			child.queue_free()
		var chapter_index := int(chapter_select.get_item_metadata(chapter_select.selected))
		var images: Array = store.comic_chapter_images(story_id, chapter_index)
		state["images"] = images
		for raw in images:
			var image: Dictionary = raw
			var check: Dictionary = COMIC_ENGINE.validate_image(image, COMIC_TYPES.SPEC)
			var image_id := str(image.get("id", ""))
			var valid := bool(check.get("ok", false))
			var item := CheckBox.new()
			item.text = "%s · %d×%d · %s%s" % [
				image_id, int(image.get("width", 0)), int(image.get("height", 0)),
				str(image.get("format", "")).to_upper(),
				"" if valid else " · " + t("KHÔNG ĐẠT CHUẨN")
			]
			_style_check(item)
			if not valid:
				item.disabled = true
				item.button_pressed = false
				(state["checked"] as Dictionary).erase(image_id)
			else:
				item.button_pressed = bool((state["checked"] as Dictionary).get(image_id, false))
				item.toggled.connect(func(on: bool) -> void: _toggle_comic_image(on, image_id, state, count_label, message, submit))
			images_host.add_child(item)
		_update_comic_state(state, count_label, message, submit)
	chapter_select.item_selected.connect(func(_index: int) -> void:
		state["checked"] = {}
		refresh.call()
	)
	refresh.call()
	submit.pressed.connect(func() -> void:
		var ids: Array = (state["checked"] as Dictionary).keys()
		var check: Dictionary = ENGINE.comic_test_check(state.get("images", []), ids)
		if not bool(check.get("ok", false)):
			message.text = _comic_message(check)
			app.toast(message.text)
			return
		var chapter_index := int(chapter_select.get_item_metadata(chapter_select.selected))
		var result: Dictionary = app.comic_state.set_selection(story_id, chapter_index, ids)
		if bool(result.get("ok", false)):
			app.comic_state.set_split(story_id, float(share.get("translator", 30.0)))
			pending_language = ""
			section = CT.TAB_APPLICANTS
			app.toast(t("Đã đăng tin tuyển 10 ảnh đạt chuẩn cho %s.") % CT.language_name(target, ui))
			app._close_sheets()
			_render()
			return
		message.text = t("Không thể đăng tin.")
		app.toast(message.text)
	)
	return box


func _comic_message(check: Dictionary) -> String:
	var required := int(check.get("required", ENGINE.TEST_IMAGE_COUNT))
	if int(check.get("count", 0)) != required:
		return t("Đã chọn %s ảnh · cần đúng %d ảnh") % [str(check.get("progress_label", "0/%d" % required)), required]
	var invalid: Array = check.get("invalid", [])
	if not invalid.is_empty():
		return t("Có %d ảnh chưa đạt chuẩn kích thước.") % invalid.size()
	var missing: Array = check.get("missing", [])
	if not missing.is_empty():
		return t("Có %d ảnh không thuộc chương đã chọn.") % missing.size()
	return t("Đã chọn đúng %d ảnh đạt chuẩn kích thước.") % required


func _toggle_comic_image(on: bool, image_id: String, state: Dictionary, count_label: Label, message: Label, submit: Button) -> void:
	if on:
		(state["checked"] as Dictionary)[image_id] = true
	else:
		(state["checked"] as Dictionary).erase(image_id)
	_update_comic_state(state, count_label, message, submit)


func _update_comic_state(state: Dictionary, count_label: Label, message: Label, submit: Button) -> void:
	var ids: Array = (state["checked"] as Dictionary).keys()
	var check: Dictionary = ENGINE.comic_test_check(state.get("images", []), ids)
	count_label.text = t("Đã chọn %s ảnh · cần đúng %d ảnh") % [str(check.get("progress_label", "0/10")), int(ENGINE.TEST_IMAGE_COUNT)]
	message.text = _comic_message(check)
	message.add_theme_color_override("font_color", CT.OK if bool(check.get("ok", false)) else CT.WARN_INK)
	submit.disabled = not bool(check.get("ok", false))


func _open_hiring_picker() -> void:
	if options_cache.is_empty():
		app.toast(t("Bạn cần có ít nhất một tác phẩm để đăng tin tuyển."))
		return
	var sheet: Dictionary = app.open_sheet(t("Đăng tin tuyển dịch giả mới"), 560.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.wrap(t("Chọn tác phẩm và ngôn ngữ đích. Bài test dịch giả là bắt buộc: truyện chữ 200–500 từ, truyện tranh đúng 10 ảnh đạt chuẩn kích thước."), 8, CT.MUTED))
	var story_select := OptionButton.new()
	_style_option_field(story_select)
	story_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in options_cache.size():
		var option: Dictionary = options_cache[index]
		story_select.add_item("%s · %s" % [str(option.get("title", "")), CT.format_label(str(option.get("format", "")))])
		story_select.set_item_metadata(index, str(option.get("id", "")))
		if str(option.get("id", "")) == selected_story_id:
			story_select.select(index)
	body.add_child(_field_label(t("Tác phẩm")))
	body.add_child(story_select)
	body.add_child(_field_label(t("Ngôn ngữ gốc")))
	var source_row := UiKit.panel(CT.FIELD_BG, 10, CT.LINE, 1, Vector4(11, 8, 11, 8))
	source_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var source_value := UiKit.label("", 10, CT.TEXT, true)
	source_value.name = "HiringSourceLanguage"
	source_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source_row.add_child(source_value)
	body.add_child(source_row)
	var language_select := OptionButton.new()
	_style_option_field(language_select)
	language_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_field_label(t("Ngôn ngữ đích")))
	body.add_child(language_select)
	var rule := UiKit.wrap("", 8, CT.MUTED)
	body.add_child(rule)
	var footer: VBoxContainer = sheet["footer"]
	var open := UiKit.button(t("Tuyển dụng"), true, 10)
	open.pressed.connect(func() -> void:
		var picked: Variant = language_select.get_item_metadata(language_select.selected)
		var target_code := str(picked) if picked != null else ""
		if target_code.is_empty():
			app.toast(t("Mọi ngôn ngữ của tác phẩm này đã có dịch giả chính thức."))
			return
		selected_story_id = str(story_select.get_item_metadata(story_select.selected))
		pending_language = target_code
		_render()
		_open_test_sheet(ENGINE.story_option_by_id(options_cache, selected_story_id), target_code)
	)
	footer.add_child(open)
	var cancel := _ghost(t("Huỷ"), 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)
	var refresh := func() -> void:
		_rebuild_hiring_languages(story_select, language_select)
		var option := ENGINE.story_option_by_id(options_cache, str(story_select.get_item_metadata(story_select.selected)))
		source_value.text = CT.language_name(str(option.get("original_language", "vi")), ui)
		if str(option.get("media", ENGINE.MEDIA_NOVEL)) == ENGINE.MEDIA_COMIC:
			rule.text = t("Chọn đúng chương và đúng %d ảnh làm bài test dịch giả.") % int(ENGINE.TEST_IMAGE_COUNT)
		else:
			rule.text = t("Chọn đoạn hoặc chương văn bản gốc làm bài test dịch giả (%d–%d từ).") % [int(ENGINE.NOVEL_MIN_WORDS), int(ENGINE.NOVEL_MAX_WORDS)]
	story_select.item_selected.connect(func(_index: int) -> void: refresh.call())
	refresh.call()


## Giao diện Bài test dịch giả bắt buộc: chỉ chứa điều kiện bài test và form
## đăng tin cho đúng ngôn ngữ đích đã chọn, không mở tab Ứng viên.
func _open_test_sheet(option: Dictionary, target_code: String) -> void:
	var media := str(option.get("media", ENGINE.MEDIA_NOVEL))
	var language_name := CT.language_name(target_code, ui)
	var sheet: Dictionary = app.open_sheet(t("Bài kiểm tra dịch thuật · %s") % language_name, 600.0)
	var body: VBoxContainer = sheet["box"]
	for line in _test_rule_lines(media):
		body.add_child(UiKit.wrap("• %s" % str(line), 8, CT.MUTED))
	body.add_child(UiKit.wrap(t("Tác giả không thể tự ứng tuyển dịch truyện của chính mình."), 7, CT.MUTED))
	var group := {"language": target_code, "media": media}
	body.add_child(_comic_form(group, option) if media == ENGINE.MEDIA_COMIC else _novel_form(group, option))
	var footer: VBoxContainer = sheet["footer"]
	var close := _ghost(t("Đóng"), 9)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


func _rebuild_hiring_languages(story_select: OptionButton, language_select: OptionButton) -> void:
	language_select.clear()
	var option := ENGINE.story_option_by_id(options_cache, str(story_select.get_item_metadata(story_select.selected)))
	var taken := {}
	for raw in option.get("translation_languages", []):
		if typeof(raw) == TYPE_DICTIONARY:
			taken[str((raw as Dictionary).get("code", "")).to_lower()] = true
	if str(option.get("media", ENGINE.MEDIA_NOVEL)) == ENGINE.MEDIA_COMIC:
		var story: Dictionary = option.get("story", {})
		var target := str(story.get("translation_target", story.get("translation_target_language", "en"))).to_lower()
		if not target.is_empty() and not taken.has(target):
			language_select.add_item(CT.language_name(target, ui))
			language_select.set_item_metadata(0, target)
	else:
		var source := str(option.get("original_language", "vi")).to_lower()
		for raw in TYPES.TARGET_LANGUAGES:
			var language: Dictionary = raw
			var code := str(language.get("code", "")).to_lower()
			if code == source or taken.has(code):
				continue
			language_select.add_item(CT.language_name(code, ui))
			language_select.set_item_metadata(language_select.item_count - 1, code)
	if language_select.item_count <= 0:
		language_select.add_item(t("Đã có dịch giả cho mọi ngôn ngữ"))


func _note_card(title: String, text: String) -> Control:
	var card := UiKit.panel(CT.FIELD_BG, 12, CT.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.wrap(title, 10, CT.TEXT, true))
	box.add_child(UiKit.wrap(text, 8, CT.MUTED))
	return card


func _ghost(text: String, size: int = 9) -> Button:
	var button := UiKit.ghost_button(text, size)
	button.add_theme_color_override("font_color", CT.MUTED_STRONG)
	button.add_theme_color_override("font_hover_color", CT.ACCENT)
	button.add_theme_color_override("font_pressed_color", CT.ACCENT_DARK)
	button.add_theme_stylebox_override("hover", UiKit.box(CT.PAPER_DEEP, 8))
	button.add_theme_stylebox_override("pressed", UiKit.box(CT.LINE, 8))
	return button


func _field_label(text: String) -> Control:
	return UiKit.wrap(text, 8, CT.MUTED)


func _text_area(value: String, height: float, placeholder: String) -> TextEdit:
	var area := TextEdit.new()
	area.text = value
	area.placeholder_text = placeholder
	area.custom_minimum_size = Vector2(0, height)
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_override("font", UiKit.serif_font())
	area.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	area.add_theme_color_override("font_color", CT.TEXT)
	area.add_theme_color_override("font_placeholder_color", CT.MUTED)
	area.add_theme_stylebox_override("normal", UiKit.box(CT.FIELD_BG, 9, CT.LINE_STRONG, 1, Vector4(8, 7, 8, 7)))
	area.add_theme_stylebox_override("focus", UiKit.box(CT.FIELD_BG, 9, CT.ACCENT, 1, Vector4(8, 7, 8, 7)))
	return area


func _line(value: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.custom_minimum_size = Vector2(0, 34)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	input.add_theme_color_override("font_color", CT.TEXT)
	input.add_theme_stylebox_override("normal", UiKit.box(CT.FIELD_BG, 8, CT.LINE, 1, Vector4(8, 6, 8, 6)))
	input.add_theme_stylebox_override("focus", UiKit.box(CT.FIELD_BG, 8, CT.ACCENT, 1, Vector4(8, 6, 8, 6)))
	return input


func _spin(value: float, minimum: float, maximum: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = value
	spin.step = 1
	spin.custom_minimum_size = Vector2(68, 30)
	spin.add_theme_font_override("font", UiKit.ui_font())
	spin.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))
	return spin


func _style_option(option: OptionButton) -> void:
	option.fit_to_longest_item = false
	option.clip_text = true
	option.custom_minimum_size = Vector2(0, 0)
	option.ready.connect(func() -> void:
		if option.selected >= 0 and option.selected < option.item_count:
			option.tooltip_text = option.get_item_text(option.selected)
	)
	option.item_selected.connect(func(index: int) -> void: option.tooltip_text = option.get_item_text(index))
	option.add_theme_stylebox_override("normal", UiKit.box(CT.FIELD_BG, 8, CT.LINE, 1, Vector4(8, 5, 8, 5)))
	option.add_theme_color_override("font_color", CT.TEXT)
	option.add_theme_font_override("font", UiKit.ui_font())
	option.add_theme_font_size_override("font_size", UiKit.readable_font_size(8))


## Ô chọn trong form đăng tin: cùng cỡ chữ, cùng khung với dòng "Ngôn ngữ gốc".
func _style_option_field(option: OptionButton) -> void:
	_style_option(option)
	option.custom_minimum_size = Vector2(0, 34)
	option.add_theme_font_override("font", UiKit.serif_font(500))
	option.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	option.add_theme_stylebox_override("normal", UiKit.box(CT.FIELD_BG, 10, CT.LINE, 1, Vector4(11, 8, 11, 8)))
	option.add_theme_stylebox_override("hover", UiKit.box(CT.FIELD_BG, 10, CT.ACCENT, 1, Vector4(11, 8, 11, 8)))
	option.add_theme_stylebox_override("pressed", UiKit.box(CT.FIELD_BG, 10, CT.LINE, 1, Vector4(11, 8, 11, 8)))
	var popup := option.get_popup()
	popup.add_theme_font_override("font", UiKit.serif_font(500))
	popup.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))


func _style_check(check: CheckBox) -> void:
	check.add_theme_font_override("font", UiKit.ui_font())
	check.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	check.add_theme_color_override("font_color", CT.MUTED_STRONG)
	check.add_theme_color_override("font_pressed_color", CT.TEXT)
	check.add_theme_color_override("font_hover_color", CT.TEXT)
	check.add_theme_color_override("font_hover_pressed_color", CT.TEXT)
	check.add_theme_color_override("font_focus_color", CT.TEXT)
	check.add_theme_color_override("font_disabled_color", CT.MUTED)
	check.add_theme_constant_override("h_separation", 6)
	check.custom_minimum_size = Vector2(0, 24)
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if check.has_method("set_autowrap_mode"):
		check.call("set_autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)


func _lang_badge(code: String, label: String) -> Control:
	var foreground := CT.PINE
	var background := CT.OK_SOFT
	if str(code) == "ja":
		foreground = CT.GOLD
		background = CT.WARN_BG
	elif str(code) not in ["en", "vi"]:
		foreground = CT.ACCENT
		background = CT.ACCENT_SOFT
	var badge := UiKit.panel(background, 7, Color.TRANSPARENT, 0, Vector4(6, 3, 6, 3))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var text := str(code).to_upper() if label.is_empty() else "%s · %s" % [label, str(code).to_upper()]
	badge.add_child(UiKit.label(text, 7, foreground, true))
	return badge


func _deadline_default() -> String:
	var date := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + 14 * 86400)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
