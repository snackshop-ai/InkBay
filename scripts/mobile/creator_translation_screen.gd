class_name CreatorTranslationScreen
extends RefCounted

## Tab Dịch thuật trong Sáng tác — góc nhìn tác giả.
## Quản lý bản dịch chính thức (tối đa 1 dịch giả/ngôn ngữ), hàng chờ 30 ngày
## giữ nguyên kết quả đánh giá, chốt cọc 200 INK của người được chọn và bắt
## buộc đăng tin tuyển mới kèm bài test khi hàng chờ đã hết.
## Kinh tế khép kín 100 INK = 1 Pi: màn hình này không tạo thêm INK.

const ENGINE := preload("res://scripts/creator_translation_engine.gd")
const STATE := preload("res://scripts/author_translation_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const REC_TYPES := preload("res://scripts/recruitment_flow_types.gd")
const TYPES := preload("res://scripts/author_translation_types.gd")
const DATA := preload("res://scripts/author_translation_data.gd")
const COMIC_ENGINE := preload("res://scripts/comic_engine.gd")
const COMIC_TYPES := preload("res://scripts/comic_types.gd")
const CREATOR_OVERVIEW := preload("res://scripts/creator_overview_engine.gd")
const CREATOR_OVERVIEW_STATE := preload("res://scripts/creator_overview_state.gd")

static var selected_story_id := ""
static var pending_language := ""

var app
var store: NetStore
var author := ""
var host: VBoxContainer
var section_host: VBoxContainer
var options_cache: Array = []


func build(p_app, p_host: VBoxContainer) -> void:
	app = p_app
	store = app.store
	author = str(store.current_author_name())
	host = p_host
	STATE.ensure(store, author)
	RECRUITMENT.ensure(store, author)
	CREATOR_OVERVIEW_STATE.ensure_quality_demo(store, author)
	ENGINE.ensure_waitlist_demo(store, author)
	_render()


func open_job_form(preferred_story_id: String = "", preferred_language: String = "") -> void:
	if not preferred_story_id.is_empty():
		selected_story_id = preferred_story_id
	if not preferred_language.is_empty():
		pending_language = preferred_language
	_render()


func _render() -> void:
	for child in host.get_children():
		child.queue_free()
	var hub: Dictionary = STATE.ensure(store, author)
	var wallet: Dictionary = ENGINE.wallet_rows(app.wallet_vault.totals())
	options_cache = ENGINE.story_options(store, app.story_staking, app.read_stats, author, hub, app.comic_state)
	host.add_child(_hero(wallet))
	if options_cache.is_empty():
		host.add_child(MobileUi.empty_card(
			"Chưa có tác phẩm để tuyển dịch giả",
			"Huy hiệu Tác giả tự kích hoạt khi bạn đăng tác phẩm đầu tiên kèm ký quỹ 1.000 INK trong 90 ngày. Sau đó bạn có thể tuyển dịch giả cho từng ngôn ngữ.",
			"Mở Tác phẩm Sáng tác",
			_open_works
		))
		return
	if ENGINE.story_option_by_id(options_cache, selected_story_id).is_empty():
		selected_story_id = str((options_cache[0] as Dictionary).get("id", ""))
	host.add_child(_story_picker(options_cache))
	section_host = VBoxContainer.new()
	section_host.add_theme_constant_override("separation", 10)
	host.add_child(section_host)
	_render_story_body()
	host.add_child(_simulator_card())
	host.add_child(UiKit.wrap(ENGINE.economy_note(), 8, UiKit.MUTED))


func _open_works() -> void:
	app.studio_section = "works"
	app.show_studio()


func _hero(wallet: Dictionary) -> Control:
	var badges: Dictionary = CREATOR_OVERVIEW.badge_summary(store)
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.26), 1, Vector4(14, 13, 14, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.add_child(UiKit.tracked("DỊCH THUẬT SÁNG TÁC", 7, UiKit.GOLD_BRIGHT, 2))
	head.add_child(UiKit.spacer())
	if bool(badges.get("has_author", false)):
		head.add_child(MobileUi.role_badge("author", 7))
	if bool(badges.get("has_translator", false)):
		head.add_child(MobileUi.role_badge("translator", 7))
	box.add_child(head)
	box.add_child(UiKit.label("Quản lý bản dịch & tuyển dịch giả", 20, UiKit.CREAM, true))
	box.add_child(UiKit.wrap("Chọn dịch giả trực tiếp từ hàng chờ 30 ngày. Kết quả đánh giá trước đó được giữ nguyên, mỗi ngôn ngữ chỉ nhận 1 dịch giả.", 8, Color(0.96, 0.92, 0.85, 0.72)))
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 8)
	money.add_child(_wallet_box("INK KHẢ DỤNG", str(wallet.get("available_text", "")), str(wallet.get("available_pi_text", ""))))
	money.add_child(_wallet_box("INK ĐANG BỊ KHÓA", str(wallet.get("locked_text", "")), str(wallet.get("locked_pi_text", ""))))
	box.add_child(money)
	box.add_child(UiKit.wrap("Trong INK đang bị khóa có %s INK ký quỹ tác phẩm và doanh thu bản dịch khóa 90 ngày — chỉ về INK khả dụng khi đủ 90 ngày." % UiKit.token(float(wallet.get("locked_90_ink", 0.0))), 7, Color(0.96, 0.92, 0.85, 0.55)))
	var add := UiKit.cream_button("＋ Đăng tin tuyển dịch giả mới", 9)
	add.custom_minimum_size = Vector2(0, 40)
	add.pressed.connect(_open_hiring_picker)
	box.add_child(add)
	return card


func _wallet_box(title: String, ink_text: String, pi_text: String) -> Control:
	var card := UiKit.panel(Color(1, 1, 1, 0.05), 12, Color(1, 1, 1, 0.1), 1, Vector4(10, 9, 10, 9))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	box.add_child(UiKit.tracked(title, 6, Color(0.96, 0.92, 0.85, 0.6), 1))
	box.add_child(UiKit.label(ink_text, 13, UiKit.GOLD_BRIGHT, true))
	box.add_child(UiKit.label("≈ %s" % pi_text, 8, Color(0.96, 0.92, 0.85, 0.7)))
	return card


func _story_picker(options: Array) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(UiKit.label("Tác phẩm đang quản lý", 13, UiKit.INK, true))
	var select := OptionButton.new()
	_style_option(select)
	select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selected_index := 0
	for index in options.size():
		var option: Dictionary = options[index]
		select.add_item("%s · %s · %s" % [str(option.get("title", "")), str(option.get("format_label", "")), str(option.get("translation_text", ""))])
		select.set_item_metadata(index, str(option.get("id", "")))
		if str(option.get("id", "")) == selected_story_id:
			selected_index = index
	select.select(selected_index)
	select.item_selected.connect(func(index: int) -> void:
		selected_story_id = str(select.get_item_metadata(index))
		pending_language = ""
		_render()
	)
	box.add_child(select)
	var option_row := ENGINE.story_option_by_id(options, selected_story_id)
	box.add_child(UiKit.wrap("%s · %s · Ngôn ngữ gốc: %s · %s · %s" % [
		str(option_row.get("format_locked_text", "")),
		str(option_row.get("origin_label", "")),
		str(option_row.get("original_language_label", "")),
		str(option_row.get("genre", "")),
		str(option_row.get("translation_text", ""))
	], 8, UiKit.MUTED))
	return card


func _render_story_body() -> void:
	if not is_instance_valid(section_host):
		return
	for child in section_host.get_children():
		child.queue_free()
	var option := ENGINE.story_option_by_id(options_cache, selected_story_id)
	var hub: Dictionary = STATE.ensure(store, author)
	var quality_cases: Array = RECRUITMENT.author_quality_history(store, author)
	var official: Array = ENGINE.official_rows(store, author, hub, selected_story_id, quality_cases, app.comic_state)
	var groups: Array = ENGINE.waitlist_groups(store, author, selected_story_id, hub, quality_cases, app.comic_state)

	section_host.add_child(MobileUi.section("Bản dịch chính thức", "Tối đa 1 dịch giả / ngôn ngữ · doanh thu khóa 90 ngày"))
	if official.is_empty():
		section_host.add_child(_note_card("Chưa có bản dịch chính thức", "Ngôn ngữ chưa có dịch giả sẽ nằm ở hàng chờ bên dưới, hoặc cần đăng tin tuyển mới kèm bài test."))
	else:
		for raw in official:
			section_host.add_child(_official_card(raw))

	section_host.add_child(MobileUi.section("Hàng chờ dịch giả · 30 ngày", "Giữ nguyên kết quả đánh giá trước đó"))
	if groups.is_empty():
		section_host.add_child(_note_card("Chưa có ngôn ngữ nào cần tuyển", "Đăng tin tuyển dịch giả mới để mở hàng chờ cho tác phẩm này."))
	for raw in groups:
		section_host.add_child(_waitlist_group_card(raw, option))
	if not pending_language.is_empty() and _language_is_known(groups, official, pending_language) == false:
		var synthetic := {
			"language": pending_language,
			"language_name": REC_TYPES.language_name(pending_language),
			"media": str(option.get("media", ENGINE.MEDIA_NOVEL)),
			"is_empty": true,
			"requires_new_job": true,
			"has_official": false,
			"candidates": [],
			"expired_count": 0,
			"note": "Đăng tin tuyển mới cho ngôn ngữ %s." % REC_TYPES.language_name(pending_language),
			"message": "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."
		}
		section_host.add_child(_job_panel(synthetic, option, true))


func _language_is_known(groups: Array, official: Array, code: String) -> bool:
	for raw in groups:
		if str((raw as Dictionary).get("language", "")).to_lower() == code.to_lower():
			return true
	for raw in official:
		if str((raw as Dictionary).get("language", "")).to_lower() == code.to_lower():
			return true
	return false


func _official_card(raw: Dictionary) -> Control:
	var terminated := bool(raw.get("terminated", false))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_badge(str(raw.get("language", "en")), str(raw.get("language_name", ""))))
	var name := UiKit.label(str(raw.get("translator", "Dịch giả")), 12, UiKit.INK, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(UiKit.badge(str(raw.get("status", "")), UiKit.MUTED if terminated else UiKit.OK, UiKit.PAPER_DEEP if terminated else UiKit.OK_SOFT))
	box.add_child(head)
	box.add_child(UiKit.label(str(raw.get("progress_text", "")), 8, UiKit.INK_2))
	box.add_child(UiKit.progress(float(raw.get("progress_pct", 0.0)), 100.0, UiKit.MUTED if terminated else UiKit.ACCENT, 4))
	box.add_child(UiKit.label("Doanh thu tác giả đang khóa: %s" % str(raw.get("locked_text", "")), 8, UiKit.MUTED if terminated else UiKit.GOLD, true))
	box.add_child(UiKit.wrap(str(raw.get("lock_text", "")), 7, UiKit.MUTED))
	box.add_child(UiKit.wrap(str(raw.get("split_text", "")), 7, UiKit.MUTED))
	if bool(raw.get("has_warning", false)):
		var warn := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(9, 8, 9, 8))
		var wbox := VBoxContainer.new()
		wbox.add_theme_constant_override("separation", 4)
		warn.add_child(wbox)
		wbox.add_child(UiKit.label("Bản dịch bị tố cáo vi phạm", 9, UiKit.WARN_INK, true))
		wbox.add_child(UiKit.label(str(raw.get("quality_meta", "")), 7, UiKit.WARN_INK))
		wbox.add_child(UiKit.wrap(str(raw.get("quality_note", "")), 8, UiKit.INK_2))
		wbox.add_child(UiKit.wrap("Dịch máy / sơ sài / lệch nghĩa: không hoàn tiền mở chương. Tác giả xem xét chấm dứt hợp đồng.", 7, UiKit.MUTED))
		if bool(raw.get("can_terminate", false)):
			var review := UiKit.ghost_button("Xem xét chấm dứt hợp đồng", 8)
			var case_id := str((raw.get("quality_case", {}) as Dictionary).get("id", ""))
			var row_copy := raw.duplicate(true)
			review.pressed.connect(func() -> void: _open_quality_sheet(case_id, row_copy))
			wbox.add_child(review)
		box.add_child(warn)
	return card


func _open_quality_sheet(case_id: String, row: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Báo cáo chất lượng bản dịch", 620.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.wrap("%s · %s · %s" % [str(row.get("story_title", "")), str(row.get("language_name", "")), str(row.get("translator", ""))], 9, UiKit.INK_2))
	body.add_child(UiKit.label(str(row.get("quality_meta", "")), 8, UiKit.MUTED))
	var note_card := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	note_card.add_child(UiKit.wrap(str(row.get("quality_note", "")), 9, UiKit.WARN_INK))
	body.add_child(note_card)
	body.add_child(UiKit.wrap("Cả hai lựa chọn đều không hoàn tiền mở chương đã trả. Doanh thu bản dịch đang khóa vẫn theo dõi đủ 90 ngày.", 8, UiKit.MUTED))
	body.add_child(_field_label("Ghi chú xử lý"))
	var note := _text_area("", 96, "Ghi chú xử lý (tối thiểu 8 ký tự)…")
	body.add_child(note)
	var footer: VBoxContainer = sheet["footer"]
	var terminate := UiKit.button("Chấm dứt hợp đồng", true, 10)
	terminate.pressed.connect(func() -> void:
		_finish_sheet(RECRUITMENT.author_quality_decision(store, author, case_id, true, note.text))
	)
	footer.add_child(terminate)
	var retain := UiKit.ghost_button("Giữ lại kèm cảnh cáo", 9)
	retain.pressed.connect(func() -> void:
		_finish_sheet(RECRUITMENT.author_quality_decision(store, author, case_id, false, note.text))
	)
	footer.add_child(retain)


func _finish_sheet(result: Dictionary) -> void:
	app.toast(str(result.get("message", "Đã xử lý.")))
	if bool(result.get("ok", false)):
		app._close_sheets()
		_render()


func _waitlist_group_card(group: Dictionary, option: Dictionary) -> Control:
	var has_official := bool(group.get("has_official", false))
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_lang_badge(str(group.get("language", "en")), str(group.get("language_name", ""))))
	head.add_child(UiKit.spacer())
	if has_official:
		head.add_child(UiKit.badge("ĐÃ CÓ DỊCH GIẢ", UiKit.OK, UiKit.OK_SOFT))
	elif int(group.get("selectable_count", 0)) > 0:
		head.add_child(UiKit.badge("SẴN SÀNG CHỌN", UiKit.GOLD, UiKit.WARN_BG))
	elif int(group.get("reviewing_count", 0)) > 0:
		head.add_child(UiKit.badge("ĐANG CHẤM MÙ", UiKit.WARN_INK, UiKit.WARN_BG))
	box.add_child(head)
	var counts := UiKit.label("%d trong hàng chờ · %d chọn được" % [int(group.get("waitlist_count", 0)), int(group.get("selectable_count", 0))], 10, UiKit.INK, true)
	counts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	counts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(counts)
	var note := str(group.get("note", ""))
	if not note.is_empty():
		var tone := UiKit.WARN_INK if int(group.get("expired_count", 0)) > 0 else UiKit.MUTED
		box.add_child(UiKit.wrap(note, 8, tone))
	var rows: Array = group.get("candidates", [])
	for raw in rows:
		box.add_child(_candidate_card(raw))
	if not has_official and bool(group.get("is_empty", true)):
		box.add_child(_job_panel(group, option, false))
	return card


func _candidate_card(raw: Dictionary) -> Control:
	var status := str(raw.get("status", ""))
	var evaluation: Dictionary = raw.get("evaluation", {})
	var card := UiKit.panel(UiKit.PAPER_2, 11, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.label(str(raw.get("pen_name", "Ứng viên")), 11, UiKit.INK, true))
	head.add_child(UiKit.spacer())
	var tone := UiKit.OK
	var bg := UiKit.OK_SOFT
	if status == ENGINE.STATUS_EXPIRED:
		tone = UiKit.MUTED
		bg = UiKit.PAPER_DEEP
	elif status == ENGINE.STATUS_REVIEWING:
		tone = UiKit.WARN_INK
		bg = UiKit.WARN_BG
	head.add_child(UiKit.badge(str(raw.get("status_text", "")), tone, bg))
	box.add_child(head)
	var days := str(raw.get("days_text", ""))
	if not days.is_empty():
		box.add_child(UiKit.label(days, 8, UiKit.GOLD if status in [ENGINE.STATUS_WAITLISTED, ENGINE.STATUS_WAITING_AUTHOR] else UiKit.MUTED, true))
	box.add_child(UiKit.label(str(raw.get("deposit_text", "")), 8, UiKit.INK_2))
	if bool(evaluation.get("has_scores", false)):
		box.add_child(UiKit.label("Kết quả đánh giá trước đó được giữ nguyên", 7, UiKit.MUTED))
		for line in evaluation.get("lines", []):
			box.add_child(UiKit.wrap(str(line), 8, UiKit.INK_2))
	else:
		box.add_child(UiKit.wrap("Chưa có kết quả đánh giá đã chốt; hồ sơ đang chờ hội đồng bản ngữ.", 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Chia dự kiến: Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%" % [
		int(raw.get("author_pct", 60)), int(raw.get("translator_pct", 30)), int(raw.get("platform_pct", 10))
	], 7, UiKit.MUTED))
	var can_select := bool(raw.get("can_select", false))
	var select := UiKit.button(str(raw.get("select_label", "Chọn dịch giả")), can_select, 8)
	select.disabled = not can_select
	var row_copy := raw.duplicate(true)
	select.pressed.connect(func() -> void: _open_select_sheet(row_copy))
	box.add_child(select)
	if not can_select and not str(raw.get("block_reason", "")).is_empty():
		box.add_child(UiKit.wrap(str(raw.get("block_reason", "")), 7, UiKit.WARN_INK))
	return card


func _open_select_sheet(raw: Dictionary) -> void:
	var sheet: Dictionary = app.open_sheet("Chọn dịch giả từ hàng chờ", 600.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.label(str(raw.get("pen_name", "Ứng viên")), 16, UiKit.INK, true))
	body.add_child(UiKit.label("%s · %s" % [str(raw.get("language_name", "")), str(raw.get("status_text", ""))], 9, UiKit.MUTED))
	body.add_child(UiKit.wrap("Kết quả đánh giá trước đó được giữ nguyên; ứng viên không phải làm lại bài test.", 8, UiKit.INK_2))
	var evaluation: Dictionary = raw.get("evaluation", {})
	for line in evaluation.get("lines", []):
		body.add_child(UiKit.wrap(str(line), 9, UiKit.INK_2))
	var escrow := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(10, 8, 10, 8))
	var escrow_box := VBoxContainer.new()
	escrow_box.add_theme_constant_override("separation", 3)
	escrow.add_child(escrow_box)
	escrow_box.add_child(UiKit.label(str(raw.get("deposit_text", "")), 9, UiKit.WARN_INK, true))
	escrow_box.add_child(UiKit.wrap("Chốt chọn sẽ trừ đúng 200 INK cọc đang giữ trong ESCROW (100 INK = 1 Pi), không trừ thêm ví tác giả và không in INK mới.", 8, UiKit.INK_2))
	body.add_child(escrow)
	var footer: VBoxContainer = sheet["footer"]
	var confirm := UiKit.button("Xác nhận chọn dịch giả", true, 10)
	confirm.pressed.connect(func() -> void:
		var result: Dictionary = ENGINE.select_candidate(store, author, raw, app.wallet_state, app.comic_state)
		app.toast(str(result.get("message", "Đã chọn dịch giả.")))
		if bool(result.get("ok", false)):
			app._close_sheets()
			pending_language = ""
			_render()
	)
	footer.add_child(confirm)
	var cancel := UiKit.ghost_button("Huỷ", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)


func _job_panel(group: Dictionary, option: Dictionary, standalone: bool) -> Control:
	var media := str(group.get("media", ENGINE.MEDIA_NOVEL))
	var background := UiKit.PAPER_2 if standalone else UiKit.WARN_BG
	var border := UiKit.LINE if standalone else UiKit.WARN_LINE
	var panel := UiKit.panel(background, 12, border, 1, Vector4(11, 10, 11, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := "Đăng tin tuyển dịch giả mới" if standalone else "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới"
	box.add_child(UiKit.label(title, 10, UiKit.WARN_INK if not standalone else UiKit.INK, true))
	var message := ""
	if standalone:
		message = str(group.get("message", ""))
		if message.is_empty():
			message = str(group.get("note", ""))
		if message == "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới.":
			message = ""
	if not message.is_empty():
		box.add_child(UiKit.wrap(message, 8, UiKit.INK_2))
	box.add_child(UiKit.label("Bài test dịch giả bắt buộc · %s" % str(group.get("language_name", "")), 9, UiKit.INK, true))
	for line in ENGINE.test_rule_lines(media):
		box.add_child(UiKit.wrap("• %s" % str(line), 8, UiKit.MUTED))
	box.add_child(UiKit.wrap("Tác giả không thể tự ứng tuyển dịch truyện của chính mình.", 7, UiKit.MUTED))
	if media == ENGINE.MEDIA_COMIC:
		box.add_child(_comic_form(group, option))
	else:
		box.add_child(_novel_form(group, option))
	return panel


func _novel_form(group: Dictionary, option: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var story_id := str(option.get("id", ""))
	var chapter_count := int(option.get("chapters", 0))
	if chapter_count <= 0:
		box.add_child(UiKit.wrap("Tác phẩm chưa có chương nào. Hãy đăng chương đầu tiên trong Tác phẩm Sáng tác trước khi tuyển dịch giả.", 8, UiKit.WARN_INK))
		return box
	var source_language := str(option.get("original_language", "vi"))
	var target_language := str(group.get("language", "en"))
	box.add_child(UiKit.label("Cặp ngôn ngữ: %s → %s · chia 60 / 30 / 10%%" % [REC_TYPES.language_name(source_language), REC_TYPES.language_name(target_language)], 8, UiKit.INK_2))
	var chapter_row := HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 5)
	chapter_row.add_child(_field_label("Chương test"))
	var start := _spin(1, 1, chapter_count)
	var finish := _spin(chapter_count, 1, chapter_count)
	chapter_row.add_child(start)
	chapter_row.add_child(_field_label("đến"))
	chapter_row.add_child(finish)
	box.add_child(chapter_row)
	var ongoing := CheckBox.new()
	ongoing.text = "Từ chương này trở đi"
	_style_check(ongoing)
	ongoing.toggled.connect(func(on: bool) -> void: finish.editable = not on)
	box.add_child(ongoing)
	box.add_child(_field_label("Đoạn văn gốc làm bài test · 200–500 từ"))
	var sample := _text_area(DATA.excerpt_from_story(store, story_id), 118, "Dán đoạn văn gốc 200–500 từ…")
	box.add_child(sample)
	var words := UiKit.label("", 8, UiKit.MUTED)
	box.add_child(words)
	box.add_child(_field_label("Tiêu chí chấm · chọn 2–3"))
	var checks: Array = []
	for index in TYPES.REVIEW_CRITERIA.size():
		var check := CheckBox.new()
		check.text = str(TYPES.REVIEW_CRITERIA[index])
		check.button_pressed = index < 2
		_style_check(check)
		box.add_child(check)
		checks.append(check)
	var money_row := HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 5)
	money_row.add_child(_field_label("Giá mở khóa dự kiến"))
	var price := _spin(10, 1, 1000)
	price.suffix = " INK"
	money_row.add_child(price)
	box.add_child(money_row)
	var pace := _line("Tối thiểu 2 chương/tuần")
	box.add_child(_field_label("Nhịp độ cập nhật"))
	box.add_child(pace)
	var deadline := _line(_deadline_default())
	box.add_child(_field_label("Hạn nhận hồ sơ · ngày/tháng/năm"))
	box.add_child(deadline)
	var blind := CheckBox.new()
	blind.text = "Kiểm duyệt mù bắt buộc bởi người bản ngữ"
	blind.button_pressed = true
	blind.disabled = true
	_style_check(blind)
	box.add_child(blind)
	var error := UiKit.wrap("", 8, UiKit.WARN_INK)
	var submit := UiKit.button("Đăng tin tuyển cho %s" % REC_TYPES.language_name(target_language), true, 9)
	box.add_child(submit)
	box.add_child(error)
	sample.text_changed.connect(func() -> void: _novel_word_state(sample, words, submit))
	_novel_word_state(sample, words, submit)
	submit.pressed.connect(func() -> void:
		var selected: Array = []
		for check in checks:
			if check.button_pressed:
				selected.append(check.text)
		var result: Dictionary = STATE.create_job(store, author, {
			"story_id": story_id,
			"chapter_start": int(start.value),
			"chapter_end": 0 if ongoing.button_pressed else int(finish.value),
			"source_language": source_language,
			"target_language": target_language,
			"sample_source": sample.text,
			"criteria": selected,
			"author_pct": 60.0,
			"translator_pct": 30.0,
			"platform_pct": 10.0,
			"allow_negotiation": false,
			"unlock_price_leaf": float(price.value),
			"weekly_pace": pace.text.strip_edges(),
			"deadline": deadline.text.strip_edges(),
			"blind_review": true
		})
		if bool(result.get("ok", false)):
			pending_language = ""
			app.toast("Đã đăng tin tuyển %s → %s · chờ ứng viên nộp bài test." % [REC_TYPES.language_name(source_language), REC_TYPES.language_name(target_language)])
			_render()
		else:
			error.text = str(result.get("message", "Không thể đăng tin."))
			app.toast(error.text)
	)
	return box


func _novel_word_state(sample: TextEdit, words: Label, submit: Button) -> void:
	var check: Dictionary = ENGINE.novel_test_check(sample.text)
	words.text = str(check.get("message", ""))
	words.add_theme_color_override("font_color", UiKit.OK if bool(check.get("ok", false)) else UiKit.WARN_INK)
	submit.disabled = not bool(check.get("ok", false))


func _comic_form(group: Dictionary, option: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var story_id := str(option.get("id", ""))
	var story: Dictionary = store.story_by_id(story_id)
	var target := str(story.get("translation_target", story.get("translation_target_language", "en"))).to_lower()
	if str(group.get("language", "")).to_lower() != target:
		box.add_child(UiKit.wrap("Truyện tranh chỉ mở tuyển một ngôn ngữ đích (%s). Không thể tạo tin cho %s." % [REC_TYPES.language_name(target), str(group.get("language_name", ""))], 8, UiKit.WARN_INK))
		return box
	var chapter_count := int(option.get("chapters", 0))
	if chapter_count <= 0:
		box.add_child(UiKit.wrap("Truyện tranh chưa có chương ảnh nào để chọn bài test.", 8, UiKit.WARN_INK))
		return box
	var chapter_row := HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 5)
	chapter_row.add_child(_field_label("Chương test"))
	var chapter_select := OptionButton.new()
	_style_option(chapter_select)
	chapter_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selection: Dictionary = app.comic_state.selection_for(story_id)
	var default_index := 0
	for index in chapter_count:
		var number := index + 1
		chapter_select.add_item("Chương %d" % number)
		chapter_select.set_item_metadata(index, number)
		if int(selection.get("chapter_index", 0)) == number:
			default_index = index
	chapter_select.select(default_index)
	chapter_row.add_child(chapter_select)
	box.add_child(chapter_row)
	box.add_child(_field_label("Chọn đúng 10 ảnh đạt chuẩn kích thước"))
	var images_host := VBoxContainer.new()
	images_host.add_theme_constant_override("separation", 2)
	box.add_child(images_host)
	var count_label := UiKit.label("", 8, UiKit.MUTED)
	box.add_child(count_label)
	var message := UiKit.wrap("", 8, UiKit.WARN_INK)
	var submit := UiKit.button("Đăng tin tuyển 10 ảnh", true, 9)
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
				"" if valid else " · KHÔNG ĐẠT CHUẨN"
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
			message.text = str(check.get("message", ""))
			app.toast(message.text)
			return
		var chapter_index := int(chapter_select.get_item_metadata(chapter_select.selected))
		var result: Dictionary = app.comic_state.set_selection(story_id, chapter_index, ids)
		if bool(result.get("ok", false)):
			pending_language = ""
			app.toast("Đã đăng tin tuyển 10 ảnh đạt chuẩn cho %s." % REC_TYPES.language_name(target))
			_render()
		else:
			message.text = str(result.get("message", "Không thể đăng tin."))
			app.toast(message.text)
	)
	return box


func _toggle_comic_image(on: bool, image_id: String, state: Dictionary, count_label: Label, message: Label, submit: Button) -> void:
	if on:
		(state["checked"] as Dictionary)[image_id] = true
	else:
		(state["checked"] as Dictionary).erase(image_id)
	_update_comic_state(state, count_label, message, submit)


func _update_comic_state(state: Dictionary, count_label: Label, message: Label, submit: Button) -> void:
	var ids: Array = (state["checked"] as Dictionary).keys()
	var check: Dictionary = ENGINE.comic_test_check(state.get("images", []), ids)
	count_label.text = "Đã chọn %s ảnh · cần đúng %d ảnh" % [str(check.get("progress_label", "0/10")), int(ENGINE.TEST_IMAGE_COUNT)]
	message.text = str(check.get("message", ""))
	message.add_theme_color_override("font_color", UiKit.OK if bool(check.get("ok", false)) else UiKit.WARN_INK)
	submit.disabled = not bool(check.get("ok", false))


func _simulator_card() -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(11, 9, 11, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(UiKit.tracked("MÔ PHỎNG NHANH", 6, UiKit.MUTED, 2))
	box.add_child(UiKit.wrap("Tua hết 30 ngày để kiểm tra ứng viên quá hạn bị xóa khỏi hàng chờ và hoàn đủ 200 INK; hàng chờ trống sẽ bắt buộc đăng tin tuyển mới.", 8, UiKit.MUTED))
	var sweep := UiKit.ghost_button("Tua 30 ngày · quét hết hạn hàng chờ", 9)
	sweep.name = "SweepWaitlistButton"
	sweep.custom_minimum_size = Vector2(0, 34)
	sweep.pressed.connect(func() -> void:
		var result: Dictionary = ENGINE.run_waitlist_sweep(store, app.wallet_state, app.comic_state)
		app.toast(str(result.get("message", "Đã quét hàng chờ.")))
		_render()
	)
	box.add_child(sweep)
	return card


func _open_hiring_picker() -> void:
	if options_cache.is_empty():
		app.toast("Bạn cần có ít nhất một tác phẩm để đăng tin tuyển.")
		return
	var sheet: Dictionary = app.open_sheet("Đăng tin tuyển dịch giả mới", 560.0)
	var body: VBoxContainer = sheet["box"]
	body.add_child(UiKit.wrap("Chọn tác phẩm và ngôn ngữ đích. Bài test dịch giả là bắt buộc: truyện chữ 200–500 từ, truyện tranh đúng 10 ảnh đạt chuẩn kích thước.", 8, UiKit.MUTED))
	var story_select := OptionButton.new()
	_style_option(story_select)
	story_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in options_cache.size():
		var option: Dictionary = options_cache[index]
		story_select.add_item("%s · %s" % [str(option.get("title", "")), str(option.get("format_label", ""))])
		story_select.set_item_metadata(index, str(option.get("id", "")))
		if str(option.get("id", "")) == selected_story_id:
			story_select.select(index)
	body.add_child(_field_label("Tác phẩm"))
	body.add_child(story_select)
	var language_select := OptionButton.new()
	_style_option(language_select)
	language_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_field_label("Ngôn ngữ đích"))
	body.add_child(language_select)
	var rule := UiKit.wrap("", 8, UiKit.MUTED)
	body.add_child(rule)
	var footer: VBoxContainer = sheet["footer"]
	var open := UiKit.button("Mở form đăng tin", true, 10)
	open.pressed.connect(func() -> void:
		if language_select.item_count <= 0:
			app.toast("Mọi ngôn ngữ của tác phẩm này đã có dịch giả chính thức.")
			return
		selected_story_id = str(story_select.get_item_metadata(story_select.selected))
		pending_language = str(language_select.get_item_metadata(language_select.selected))
		app._close_sheets()
		_render()
	)
	footer.add_child(open)
	var cancel := UiKit.ghost_button("Huỷ", 9)
	cancel.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(cancel)
	var refresh := func() -> void:
		_rebuild_hiring_languages(story_select, language_select)
		var option := ENGINE.story_option_by_id(options_cache, str(story_select.get_item_metadata(story_select.selected)))
		rule.text = ENGINE.test_rule_text(str(option.get("media", ENGINE.MEDIA_NOVEL)))
	story_select.item_selected.connect(func(_index: int) -> void: refresh.call())
	refresh.call()


func _rebuild_hiring_languages(story_select: OptionButton, language_select: OptionButton) -> void:
	language_select.clear()
	var option := ENGINE.story_option_by_id(options_cache, str(story_select.get_item_metadata(story_select.selected)))
	var taken: Array = []
	for raw in option.get("translation_languages", []):
		taken.append(str((raw as Dictionary).get("code", "")).to_lower())
	for raw in TYPES.TARGET_LANGUAGES:
		var language: Dictionary = raw
		var code := str(language.get("code", ""))
		if taken.has(code):
			continue
		language_select.add_item(str(language.get("label", "")))
		language_select.set_item_metadata(language_select.item_count - 1, code)
	if language_select.item_count <= 0:
		language_select.add_item("Đã có dịch giả cho mọi ngôn ngữ")


func _note_card(title: String, text: String) -> Control:
	var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.label(title, 10, UiKit.INK, true))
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


func _style_option(option: OptionButton) -> void:
	option.fit_to_longest_item = false
	option.clip_text = true
	option.custom_minimum_size = Vector2(0, 0)
	option.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER_2, 8, UiKit.LINE, 1, Vector4(8, 5, 8, 5)))
	option.add_theme_color_override("font_color", UiKit.INK)
	option.add_theme_font_override("font", UiKit.ui_font())
	option.add_theme_font_size_override("font_size", 8)


func _style_check(check: CheckBox) -> void:
	check.add_theme_font_override("font", UiKit.ui_font())
	check.add_theme_font_size_override("font_size", 9)
	check.add_theme_color_override("font_color", UiKit.INK_2)
	check.add_theme_color_override("font_pressed_color", UiKit.INK)
	check.add_theme_color_override("font_hover_color", UiKit.INK)
	check.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
	check.add_theme_color_override("font_focus_color", UiKit.INK)
	check.add_theme_color_override("font_disabled_color", UiKit.MUTED)
	check.add_theme_constant_override("h_separation", 6)
	check.custom_minimum_size = Vector2(0, 24)


func _lang_badge(code: String, label: String) -> Control:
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
	var text := code.to_upper() if label.is_empty() else "%s · %s" % [label, code.to_upper()]
	badge.add_child(UiKit.label(text, 7, foreground, true))
	return badge


func _deadline_default() -> String:
	var date := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + 14 * 86400)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
