class_name MProfileView
extends Control

const CREAM_DIM := Color(0.96, 0.92, 0.85, 0.72)
const CREAM_FAINT := Color(0.96, 0.92, 0.85, 0.55)
const INK_GLASS := Color(1, 1, 1, 0.06)
const INK_GLASS_LINE := Color(1, 1, 1, 0.12)

static var restore_scroll := -1

var app: Control
var page_scroll: ScrollContainer


func build(p_app: Control) -> void:
	app = p_app
	AppLanguage.set_code(str(app.store.settings.get("app_language", AppLanguage.DEFAULT_CODE)))
	var page := MobileUi.page(16, 8, 28)
	page_scroll = page["scroll"]
	add_child(page_scroll)
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 18)
	col.add_child(_block_identity())
	if str(app.get("presentation_profile")) == "desktop":
		var details := MobileUi.grid(440.0, 18)
		details.add_child(MobileUi.grid_cell(InviteComponents.profile_card(app), 440.0))
		details.add_child(MobileUi.grid_cell(_block_certificates(), 440.0))
		details.add_child(MobileUi.grid_cell(_block_about(), 440.0))
		details.add_child(MobileUi.grid_cell(_block_settings(), 440.0))
		col.add_child(details)
	else:
		col.add_child(InviteComponents.profile_card(app))
		col.add_child(_block_certificates())
		col.add_child(_block_about())
		col.add_child(_block_settings())
	if restore_scroll >= 0:
		var target := restore_scroll
		restore_scroll = -1
		_restore_scroll.call_deferred(target)
	else:
		_scroll_to_top.call_deferred()





func _t(text: String) -> String:
	return AppLanguage.t(text)


func _restore_scroll(target: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _scroll_to_top() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = 0
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = 0


func _refresh_keep_position() -> void:
	if is_instance_valid(page_scroll):
		restore_scroll = page_scroll.scroll_vertical
	app.show_profile()


func _profile() -> Dictionary:
	var profile: Dictionary = app.store.author_profile(str(app.store.creator_author))
	profile["name"] = str(app.store.settings.get("profile_display_name", profile.get("name", app.store.creator_author)))
	profile["handle"] = str(app.store.settings.get("profile_pen_name", profile.get("handle", "")))
	profile["bio"] = str(app.store.settings.get("profile_bio", profile.get("bio", "Người yêu truyện chữ.")))
	return profile


func _block_head(title: String, subtitle: String = "") -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var title_label := UiKit.wrap(_t(title), 17, UiKit.INK, true)
	title_label.add_theme_constant_override("line_spacing", 2)
	box.add_child(title_label)
	if not subtitle.is_empty():
		box.add_child(UiKit.wrap(_t(subtitle), 9, UiKit.MUTED))
	return box


func _earned_badges() -> Array:
	var seals: Array = []
	if app.store.has_author_badge_flag():
		seals.append(MobileUi.verified_badge(_t("TÁC GIẢ"), 7, UiKit.GOLD_BRIGHT, UiKit.PINE))
	if app.store.has_translator_badge_flag():
		seals.append(MobileUi.verified_badge(_t("DỊCH GIẢ"), 7, UiKit.CREAM, UiKit.ACCENT_DARK))
	return seals


# ---------------------------------------------------------------- khối 1

func _block_identity() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(_identity())
	return box


func _identity() -> Control:
	var profile := _profile()
	var account_name := str(profile.get("name", app.store.creator_author))
	var tone := Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT)
	var card := UiKit.panel(UiKit.PINE, 18, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28), 1, Vector4(15, 14, 15, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	top.add_child(MobileUi.avatar(account_name, tone, 56, 21))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	top.add_child(info)
	var name_row := HFlowContainer.new()
	name_row.add_theme_constant_override("h_separation", 6)
	name_row.add_theme_constant_override("v_separation", 4)
	name_row.add_child(UiKit.label(account_name, 20, UiKit.CREAM, true))
	for seal in _earned_badges():
		name_row.add_child(seal)
	name_row.add_child(_pi_account_chip())
	info.add_child(name_row)
	var handle := str(profile.get("handle", "")).strip_edges()
	if not handle.is_empty():
		info.add_child(UiKit.wrap(handle, 9, CREAM_DIM))

	var bio := str(profile.get("bio", "")).strip_edges()
	if not bio.is_empty():
		info.add_child(UiKit.wrap(bio, 9, CREAM_DIM))

	var stats_panel := UiKit.panel(INK_GLASS, 12, INK_GLASS_LINE, 1, Vector4(6, 9, 6, 9))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	stats_panel.add_child(stats)
	stats.add_child(_stat(str(app.store.follows.size()), _t("TÁC GIẢ ĐANG THEO DÕI")))
	stats.add_child(_stat_rule())
	stats.add_child(_stat(str(app.store.reading_stories().size()), _t("ĐANG ĐỌC")))
	stats.add_child(_stat_rule())
	stats.add_child(_stat(str(app.store.streak), _t("CHUỖI ĐỌC")))
	box.add_child(stats_panel)

	var edit := UiKit.ghost_light(_t("Chỉnh sửa hồ sơ"), 9)
	edit.custom_minimum_size = Vector2(0, 32)
	edit.pressed.connect(_open_profile_edit)
	box.add_child(edit)
	return card


## Nhãn trạng thái Pi đặt ngay sau tên người dùng: chưa đăng nhập thì là nút
# "Đăng nhập" mở Pi Login, rồi thì hiện tên Pi và mở bảng tài khoản Pi.
func _pi_account_chip() -> Control:
	var gateway: PiGatewayState = app.get("pi")
	var signed := gateway != null and gateway.signed_in()
	if not signed:
		signed = not str(app.store.settings.get("pi_uid", "")).is_empty()
	if not signed:
		var login := UiKit.ghost_light(_t("Đăng nhập bằng Pi"), 9)
		login.custom_minimum_size = Vector2(0, 30)
		login.name = "PiLoginButton"
		login.tooltip_text = _t("Đăng nhập bằng tài khoản Pi của bạn")
		login.pressed.connect(_on_pi_login_pressed)
		return login
	var pill := UiKit.panel(Color(1, 1, 1, 0.14), 8, Color(1, 1, 1, 0.24), 1, Vector4(9, 4, 9, 4))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.name = "PiAccountPill"
	var username := str(app.store.settings.get("pi_username", ""))
	if username.is_empty() and gateway != null:
		username = str(gateway.user().get("username", ""))
	var caption := "Pi · %s" % (username if not username.is_empty() else _t("đã liên kết"))
	var label := UiKit.tracked(caption.to_upper(), 7, UiKit.GOLD_BRIGHT, 1)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(label)
	UiKit.clickable(pill, _open_pi_account_sheet)
	pill.tooltip_text = _t("Xem tài khoản Pi và liên kết mời")
	return pill


func _on_pi_login_pressed() -> void:
	var gateway: PiGatewayState = app.get("pi")
	if gateway == null:
		app.toast(_t("Cổng Pi không khả dụng."))
		return
	var result: Dictionary = gateway.login()
	app.toast(str(result.get("message", "")))


func _open_pi_account_sheet() -> void:
	var gateway: PiGatewayState = app.get("pi")
	var sheet: Dictionary = app.open_sheet(_t("Tài khoản Pi"), 470.0)
	var box: VBoxContainer = sheet["box"]
	var info: Dictionary = gateway.runtime_status() if gateway != null else {"label": _t("Cổng Pi không khả dụng")}
	box.add_child(UiKit.wrap(str(info.get("label", "")), 9, UiKit.MUTED))
	var uid := str(app.store.settings.get("pi_uid", ""))
	var username := str(app.store.settings.get("pi_username", ""))
	if gateway != null and gateway.signed_in():
		uid = str(gateway.user().get("uid", uid))
		username = str(gateway.user().get("username", username))
	if uid.is_empty():
		box.add_child(UiKit.wrap(_t("Hồ sơ này chưa liên kết tài khoản Pi."), 10, UiKit.INK_2))
		var login := UiKit.button(_t("Đăng nhập bằng Pi"), true, 11)
		login.custom_minimum_size = Vector2(0, 42)
		login.pressed.connect(func() -> void:
			_close_sheets_and_login()
		)
		box.add_child(login)
		return
	box.add_child(UiKit.label(username if not username.is_empty() else uid, 17, UiKit.INK, true))
	box.add_child(UiKit.wrap("UID: %s" % uid, 8, UiKit.MUTED))
	box.add_child(UiKit.wrap(_t("Tài khoản Pi là chủ ví INK của bạn: mọi khoản nạp ghi cho UID này."), 9, UiKit.INK_2))
	if gateway == null or not gateway.signed_in():
		var relogin := UiKit.button(_t("Đăng nhập lại bằng Pi"), true, 10)
		relogin.custom_minimum_size = Vector2(0, 40)
		relogin.pressed.connect(func() -> void: _close_sheets_and_login())
		box.add_child(relogin)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	InviteComponents.pinet_link_block(app, box)
	var logout := UiKit.ghost_button(_t("Huỷ liên kết trên thiết bị này"), 9)
	logout.pressed.connect(func() -> void:
		if gateway != null:
			gateway.logout()
		app.store.settings["pi_uid"] = ""
		app.store.settings["pi_username"] = ""
		app.store.settings["pi_account_id"] = ""
		app.store.save_settings()
		app._close_sheets()
		app.toast(_t("Đã huỷ liên kết Pi trên thiết bị này."))
		_refresh_keep_position()
	)
	box.add_child(logout)


func _close_sheets_and_login() -> void:
	app._close_sheets()
	_on_pi_login_pressed()


func _stat(value: String, caption_text: String) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	var value_label := UiKit.label(value, 15, UiKit.CREAM, true)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(value_label)
	var caption := UiKit.wrap(caption_text, 7, CREAM_FAINT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("line_spacing", 0)
	box.add_child(caption)
	return box


func _stat_rule() -> Control:
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override("margin_left", 8)
	gutter.add_theme_constant_override("margin_right", 8)
	gutter.size_flags_vertical = Control.SIZE_FILL
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.26)
	rule.custom_minimum_size = Vector2(1, 34)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gutter.add_child(rule)
	return gutter


# ---------------------------------------------------------------- khối 2

func _block_certificates() -> Control:
	var box := VBoxContainer.new()
	box.name = "CertificatesBlock"
	box.add_theme_constant_override("separation", 10)
	box.add_child(_block_head("Chứng chỉ của tôi"))
	box.add_child(_cert_summary())
	return box


## Đếm chứng chỉ hiệu lực theo TỪNG ngôn ngữ và từng loại: bản địa, dịch giả,
# đánh giá, kiểm duyệt. Không đọc appLanguage và không gộp một nativeLanguage.
func _cert_count() -> int:
	var total := _native_active_languages().size()
	if app.translator_cert != null:
		total += app.translator_cert.active_pairs().size()
	var evaluation: Variant = app.get("evaluation_cert")
	if evaluation != null and evaluation.has_method("active_languages"):
		total += evaluation.active_languages().size()
	if app.moderator_cert != null:
		total += app.moderator_cert.active_languages().size()
	return total


## Hợp các ngôn ngữ bản địa ACTIVE có BẰNG CHỨNG THẬT của cả kho bài thi mới và
# kho đánh giá cũ, đã chuẩn hóa lowercase ISO, mỗi ngôn ngữ chỉ tính một lần.
# ACTIVE do dữ liệu seed/preview (không có lượt thi thật) không được tính.
func _native_active_languages() -> Array:
	var out: Array = []
	var stores: Array = [app.language_exam, app.get("language_assessment")]
	for store in stores:
		if store == null or not store.has_method("active_languages"):
			continue
		for code in store.active_languages():
			var key := WorldLanguages.canonicalize(str(code))
			if key.is_empty() or out.has(key):
				continue
			if _store_evidence_status(store, key) == "ACTIVE":
				out.append(key)
	out.sort()
	return out


## Trạng thái bản địa có bằng chứng của một kho; kho cũ không có hàm bằng chứng
# thì đọc trạng thái thường, vẫn không suy từ appLanguage.
func _store_evidence_status(store: Variant, code: String) -> String:
	if store != null and store.has_method("native_evidence_status"):
		return str(store.call("native_evidence_status", code))
	if store != null and store.has_method("language_status"):
		return str(store.call("language_status", code))
	return ""


func _cert_summary() -> Control:
	var count := _cert_count()
	var card := UiKit.panel(UiKit.PINE, 14, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.32), 1, Vector4(14, 12, 14, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(UiKit.tracked(_t("CHỨNG CHỈ HIỆU LỰC"), 7, UiKit.GOLD_BRIGHT, 2))
	box.add_child(UiKit.label(str(count), 26, UiKit.CREAM, true))
	box.add_child(UiKit.wrap(_t("Đang có %d chứng chỉ hiệu lực") % count if count > 0 else _t("Chưa có chứng chỉ nào hiệu lực"), 9, CREAM_DIM))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var detail := UiKit.white_button(_t("Xem chi tiết"), 10)
	detail.custom_minimum_size = Vector2(0, 38)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.pressed.connect(_open_cert_detail_sheet)
	actions.add_child(detail)
	box.add_child(actions)
	return card


func _open_cert_detail_sheet() -> void:
	var ui := AppLanguage.code()
	CertificateDetailsSheet.open(app, _certificate_language(), ui, func(language: String) -> void:
		app.open_language_exam(language)
	)


## Ngôn ngữ trọng tâm của hộp thoại chứng chỉ: ngôn ngữ bản địa ACTIVE có bằng
# chứng thật (ưu tiên đúng ngôn ngữ đang cài đặt của hồ sơ), rồi tới chính ngôn
# ngữ cài đặt khi chưa đạt, rồi ngôn ngữ có bài thi gần nhất. Không dùng
# nativeLanguage đơn trị và không lấy ngôn ngữ xếp theo chữ cái.
func _certificate_language() -> String:
	var configured := WorldLanguages.canonicalize(AppLanguage.requested_code())
	var active := _native_active_languages()
	if not configured.is_empty() and active.has(configured):
		return configured
	if not active.is_empty():
		return str(active[0])
	if not configured.is_empty():
		return configured
	var latest := _latest_attempt_language()
	if not latest.is_empty():
		return latest
	return "vi"


## Ngôn ngữ của lần thi gần nhất trong kho bài thi, chỉ dùng để đặt thứ tự hiển thị.
func _latest_attempt_language() -> String:
	if app.language_exam == null or not (app.language_exam.get("records") is Dictionary):
		return ""
	var records := app.language_exam.get("records") as Dictionary
	var best := ""
	var best_at := -1
	for language in records.keys():
		var record: Variant = records[language]
		if typeof(record) != TYPE_DICTIONARY:
			continue
		var attempts: Array = (record as Dictionary).get("attempts", [])
		if attempts.is_empty():
			continue
		var latest: Dictionary = attempts[0]
		var at := int(latest.get("submitted_at", 0))
		if at > best_at:
			best_at = at
			best = WorldLanguages.canonicalize(str(language))
	return best


# ---------------------------------------------------------------- khối 2b

func _block_about() -> Control:
	var box := VBoxContainer.new()
	box.name = "AboutPlatformBlock"
	box.add_theme_constant_override("separation", 10)
	box.add_child(_block_head("Giới thiệu về nền tảng", "Sách trắng đầy đủ về kinh tế, cọc, kiểm duyệt và stake"))
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.wrap(_t("Kinh tế INK, cọc 90 ngày, kiểm duyệt, stake và 3 lớp ngôn ngữ. Bản tiếng Anh là bản gốc."), 8, UiKit.INK_2))
	var whitepaper := UiKit.button(_t("Sách trắng INKBAY"), true, 11)
	whitepaper.name = "WhitepaperButton"
	whitepaper.custom_minimum_size = Vector2(0, 40)
	whitepaper.pressed.connect(func() -> void: app.open_whitepaper())
	col.add_child(whitepaper)
	box.add_child(card)
	return box


# ---------------------------------------------------------------- khối 3

func _block_settings() -> Control:
	var box := VBoxContainer.new()
	box.name = "SettingsBlock"
	box.add_theme_constant_override("separation", 10)
	box.add_child(_block_head("Cài đặt", "Ngôn ngữ ứng dụng · trình đọc NOVEL/COMIC · thông báo"))
	box.add_child(_language_card())
	box.add_child(_reader_controls_card())
	box.add_child(_notification_settings_card())
	box.add_child(_simulation_lab_card())
	return box


func _simulation_lab_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 16, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.32), 1, Vector4(13, 12, 13, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.wrap(_t("Sandbox toàn ứng dụng"), 15, UiKit.CREAM, true))
	col.add_child(UiKit.wrap(_t("Tài khoản đang hoạt động: %s. Bộ chọn SIM phía trên đổi danh tính trên mọi màn hình; mọi giao dịch và quy trình chỉ ghi vào dữ liệu sandbox." % app.current_user_label()), 9, CREAM_DIM))
	col.add_child(UiKit.wrap(_t("Dùng nút ↻ trên thanh SIM để đặt lại mục đang mở. Reset Simulation khôi phục toàn bộ 61 tài khoản và 2,000 INK mỗi tài khoản; không tự chạy nghiệp vụ."), 9, CREAM_DIM))
	var reset := UiKit.button(_t("Reset Simulation"), true, 11)
	reset.custom_minimum_size = Vector2(0, 42)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset.pressed.connect(func() -> void: app.confirm_reset_sandbox_all())
	col.add_child(reset)
	return card


func _language_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var lang_head := HBoxContainer.new()
	lang_head.add_theme_constant_override("separation", 8)
	var lang_title := UiKit.wrap(_t("Ngôn ngữ ứng dụng"), 13, UiKit.INK, true)
	lang_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_head.add_child(lang_title)
	box.add_child(lang_head)
	box.add_child(UiKit.wrap(_t("Đổi ngôn ngữ giao diện ngay lập tức. Ngôn ngữ bản địa và ngôn ngữ truyện không thay đổi."), 8, UiKit.INK_2))
	AppLanguage.set_code(str(app.store.settings.get("app_language", AppLanguage.DEFAULT_CODE)))
	AiUiTranslator.hydrate(app.store.settings.get("ui_translation_cache", {}))
	var current := AppLanguage.requested_code()
	var ui := AppLanguage.code()

	var found := WorldLanguages.find(current)
	var native := str(found.get("native", ""))
	if native.is_empty():
		native = current.to_upper()
	var english := str(found.get("en", current.to_upper()))
	var current_card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 9)
	current_card.add_child(line)
	line.add_child(UiKit.badge(current.to_upper(), UiKit.INK_2, UiKit.PAPER_DEEP))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	text.add_child(UiKit.wrap(native, 13, UiKit.INK))
	text.add_child(UiKit.wrap("%s · %s" % [english, current.to_upper()], 8, UiKit.MUTED))
	if WorldUiLanguages.is_ai_translated(current):
		line.add_child(UiKit.badge(_t("Bản dịch AI"), UiKit.WARN_INK, UiKit.WARN_BG))
	else:
		line.add_child(UiKit.badge(_t("Bản dịch đầy đủ"), UiKit.OK, UiKit.OK_SOFT))
	box.add_child(current_card)

	if WorldUiLanguages.is_ai_translated(current):
		var notice := UiKit.panel(UiKit.WARN_BG, 10, UiKit.WARN_LINE, 1, Vector4(12, 8, 12, 8))
		var notice_col := VBoxContainer.new()
		notice_col.add_theme_constant_override("separation", 6)
		notice.add_child(notice_col)
		notice_col.add_child(UiKit.wrap(_t("Giao diện này đang dùng bản dịch AI. Một số thuật ngữ có thể khác bản tiếng Anh."), 8, UiKit.WARN_INK))
		var to_english := UiKit.ghost_button(_t("Chuyển sang tiếng Anh (en)"), 10)
		to_english.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		to_english.pressed.connect(func() -> void: _set_app_language("en"))
		notice_col.add_child(to_english)
		box.add_child(notice)

	var choose := UiKit.button(_t("Chọn ngôn ngữ"), true, 10)
	choose.name = "LanguageChooseButton"
	choose.custom_minimum_size = Vector2(0, 40)
	choose.pressed.connect(func() -> void:
		UiLanguageSheet.open(app, ui, func(code: String) -> void: _pick_ui_language(code), func(code: String) -> void: _pick_ui_language(code))
	)
	box.add_child(choose)
	return card


func _pick_ui_language(code: String) -> void:
	var canonical := WorldLanguages.canonicalize(code)
	if canonical.is_empty():
		return
	app._close_sheets()
	if WorldUiLanguages.is_pinned(canonical):
		_set_app_language(canonical)
		return
	AiTranslationWarningSheet.open(app, canonical,
		func() -> void: _set_app_language(canonical),
		func() -> void: _set_app_language("en"),
		func() -> void: _refresh_keep_position()
	)


func _set_app_language(code: String) -> void:
	var canonical := AppLanguage.normalize(code)
	app.store.settings["app_language"] = canonical
	app.store.save_settings()
	AppLanguage.set_code(canonical)
	app.store.settings["ui_translation_cache"] = AiUiTranslator.snapshot()
	app.store.save_settings()
	app.toast(_t("Đã đổi ngôn ngữ ứng dụng"))


func _reader_controls_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(UiKit.wrap(_t("Cài đặt đọc truyện"), 13, UiKit.INK, true))
	box.add_child(UiKit.tracked(_t("TRUYỆN CHỮ · NOVEL"), 7, UiKit.GOLD, 2))
	box.add_child(_choice_row(_t("Nền đọc mặc định"), [["light", _t("Sáng")], ["sepia", "Sepia"], ["dark", _t("Tối")]], str(app.store.settings.get("theme", "sepia")), func(value: String) -> void:
		app.store.settings["theme"] = value
		app.store.save_settings()
		_refresh_keep_position()
	))
	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 8)
	var font_label := UiKit.wrap(_t("Cỡ chữ"), 10, UiKit.INK_2)
	font_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	font_row.add_child(font_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_row.add_child(fill)
	var minus := UiKit.ghost_button("A−", 10)
	minus.pressed.connect(func() -> void: _adjust_profile_font(-1))
	font_row.add_child(minus)
	font_row.add_child(UiKit.label("%d px" % int(app.store.settings.get("size", 18)), 10, UiKit.MUTED))
	var plus := UiKit.ghost_button("A+", 10)
	plus.pressed.connect(func() -> void: _adjust_profile_font(1))
	font_row.add_child(plus)
	box.add_child(font_row)
	box.add_child(_choice_row(_t("Giãn dòng"), [["1.5", _t("Thường")], ["1.9", _t("Rộng")], ["2.3", _t("Rất rộng")]], str(app.store.settings.get("spacing", 1.9)), func(value: String) -> void:
		app.store.settings["spacing"] = float(value)
		app.store.save_settings()
		_refresh_keep_position()
	))
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.tracked(_t("TRUYỆN TRANH · COMIC"), 7, UiKit.GOLD, 2))
	box.add_child(_choice_row(_t("Chế độ đọc"), [["scroll", _t("Cuộn dọc")], ["page", _t("Lật trang")]], str(app.store.settings.get("comic_reading_mode", "scroll")), func(value: String) -> void:
		app.store.settings["comic_reading_mode"] = value
		app.store.save_settings()
		app.toast(_t("Đã lưu cài đặt."))
		_refresh_keep_position()
	))
	var watermark := CheckButton.new()
	watermark.text = _t("Ghi chú chống sao chép & watermark")
	watermark.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	watermark.add_theme_color_override("font_color", UiKit.INK)
	watermark.add_theme_color_override("font_hover_color", UiKit.INK)
	watermark.add_theme_color_override("font_pressed_color", UiKit.INK)
	watermark.add_theme_color_override("font_focus_color", UiKit.INK)
	watermark.custom_minimum_size = Vector2(0, 32)
	watermark.button_pressed = bool(app.store.settings.get("reader_watermark", true))
	watermark.toggled.connect(func(enabled: bool) -> void: _save_profile_toggle("reader_watermark", enabled))
	box.add_child(watermark)
	return card


func _adjust_profile_font(delta: int) -> void:
	app.store.settings["size"] = clampi(int(app.store.settings.get("size", 18)) + delta, 14, 26)
	app.store.save_settings()
	_refresh_keep_position()


func _notification_settings_card() -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(13, 12, 13, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	box.add_child(UiKit.label(_t("Thông báo"), 13, UiKit.INK, true))
	# Một công tắc duy nhất cho toàn bộ thông báo; mặc định luôn bật.
	var toggle := CheckButton.new()
	toggle.text = _t("Bật thông báo")
	toggle.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	toggle.add_theme_color_override("font_color", UiKit.INK)
	toggle.add_theme_color_override("font_hover_color", UiKit.INK)
	toggle.add_theme_color_override("font_pressed_color", UiKit.INK)
	toggle.add_theme_color_override("font_focus_color", UiKit.INK)
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.custom_minimum_size = Vector2(0, 36)
	toggle.button_pressed = bool(app.store.settings.get("notify_all", true))
	toggle.name = "NotifyAllToggle"
	toggle.toggled.connect(func(enabled: bool) -> void: _save_profile_toggle("notify_all", enabled))
	box.add_child(toggle)
	return card


func _save_profile_toggle(key: String, enabled: bool) -> void:
	app.store.settings[key] = enabled
	app.store.save_settings()
	app.toast(_t("Đã lưu cài đặt."))


func _open_profile_edit() -> void:
	var profile := _profile()
	var sheet: Dictionary = app.open_sheet(_t("Chỉnh sửa hồ sơ"), 560.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = _sheet_footer(sheet)
	box.add_child(UiKit.wrap(_t("Thông tin này hiển thị trong hồ sơ cộng đồng của bạn."), 9, UiKit.MUTED))
	box.add_child(_field_label(_t("Tên hiển thị")))
	var display_name := _line_edit(str(profile.get("name", "")))
	display_name.placeholder_text = _t("Tên hiển thị")
	box.add_child(display_name)
	box.add_child(_field_label(_t("Bút danh")))
	var pen_name := _line_edit(str(profile.get("handle", "")))
	pen_name.placeholder_text = "@butdanh"
	box.add_child(pen_name)
	box.add_child(_field_label(_t("Giới thiệu ngắn")))
	var bio := TextEdit.new()
	bio.text = str(profile.get("bio", ""))
	bio.custom_minimum_size = Vector2(0, 96)
	bio.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	bio.add_theme_font_override("font", UiKit.ui_font())
	bio.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	bio.add_theme_color_override("font_color", UiKit.INK)
	bio.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	box.add_child(bio)
	var save := UiKit.button(_t("Lưu hồ sơ"), true, 11)
	save.pressed.connect(func() -> void:
		var candidate := display_name.text.strip_edges()
		if candidate.length() < 2:
			app.toast(_t("Tên hiển thị cần ít nhất 2 ký tự."))
			return
		if _display_name_taken(candidate, str(profile.get("name", ""))):
			app.toast(_t("Tên hiển thị đã tồn tại. Hãy chọn tên khác."))
			return
		app.store.settings["profile_display_name"] = candidate
		app.store.settings["profile_pen_name"] = pen_name.text.strip_edges()
		AppLanguage.register_proper_name(display_name.text)
		app.store.settings["profile_bio"] = bio.text.strip_edges()
		app.store.save_settings()
		app._close_sheets()
		_refresh_keep_position()
		app.toast(_t("Đã cập nhật hồ sơ."))
	)
	footer.add_child(save)


# Tên hiển thị phải duy nhất trong toàn app: roster SIM, hồ sơ đã lưu,
# tên tác giả trên truyện. So sánh sau khi bỏ khoảng trắng thừa + lowercase.
func _display_name_taken(candidate: String, own_name: String) -> bool:
	var needle := _normalize_name(candidate)
	if needle == _normalize_name(own_name):
		return false
	var taken: Array[String] = []
	if app.simulation_lab != null:
		for raw_account in app.simulation_lab.accounts.values():
			if typeof(raw_account) == TYPE_DICTIONARY:
				taken.append(str(raw_account.get("name", "")))
	for raw_label in app.store.simulation_account_names.values():
		taken.append(str(raw_label))
	for raw_profile in app.store.simulation_user_profiles.values():
		if typeof(raw_profile) == TYPE_DICTIONARY:
			taken.append(str(raw_profile.get("creator_author", "")))
			var captured_settings: Variant = raw_profile.get("settings", {})
			if typeof(captured_settings) == TYPE_DICTIONARY:
				taken.append(str(captured_settings.get("profile_display_name", "")))
	for raw_story in app.store.stories:
		if typeof(raw_story) == TYPE_DICTIONARY:
			taken.append(str(raw_story.get("author", "")))
	for name in taken:
		if _normalize_name(name) == needle:
			return true
	return false


func _normalize_name(name: String) -> String:
	return name.strip_edges().to_lower()


func _field_label(text: String) -> Control:
	return UiKit.wrap(text, 10, UiKit.MUTED)


func _line_edit(text: String) -> LineEdit:
	var input := LineEdit.new()
	input.text = text
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", UiKit.ui_font())
	input.add_theme_font_size_override("font_size", UiKit.readable_font_size(12))
	input.add_theme_color_override("font_color", UiKit.INK)
	input.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	input.add_theme_color_override("caret_color", UiKit.ACCENT)
	input.add_theme_stylebox_override("normal", UiKit.box(UiKit.PAPER, 11, UiKit.LINE_STRONG, 1, Vector4(12, 8, 12, 8)))
	input.add_theme_stylebox_override("focus", UiKit.box(UiKit.PAPER, 11, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	return input


func _choice_row(label_text: String, options: Array, current: String, on_pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.wrap(label_text, 10, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array = []
	for option in options:
		var value: String = str(option[0])
		var chip := UiKit.chip(str(option[1]), value == current, 9)
		chip.custom_minimum_size = Vector2(0, 30)
		var reference := chip
		chip.pressed.connect(func() -> void:
			for entry in buttons:
				UiKit.set_chip_state(entry[0], str(entry[1]) == value)
				entry[0].custom_minimum_size = Vector2(0, 30)
			on_pick.call(value)
		)
		buttons.append([reference, value])
		row.add_child(chip)
	box.add_child(row)
	return box


func _sheet_footer(sheet: Dictionary) -> VBoxContainer:
	var footer = sheet.get("footer", null)
	if footer is VBoxContainer and is_instance_valid(footer):
		return footer
	return sheet["box"]
