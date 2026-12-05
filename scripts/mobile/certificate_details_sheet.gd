class_name CertificateDetailsSheet
extends RefCounted

# Hộp thoại "Chứng chỉ của tôi": đủ 4 danh mục, trạng thái lấy từ dữ liệu thật.
# Cả bốn thẻ dùng chung một khuôn: dòng dẫn ngắn + đúng hai nút "Chi tiết" và
# "Thi ngay". Danh sách ngôn ngữ/chiều dịch đầy đủ nằm trong trang Chi tiết.
# "Thi ngay" luôn mở trang giới thiệu của đúng chứng chỉ trước, không vào thẳng
# bài thi: bản địa → bài thi ngôn ngữ, kiểm duyệt → Chứng chỉ kiểm duyệt,
# đánh giá → Chứng chỉ đánh giá, dịch giả → Chứng chỉ dịch thuật.
# Chứng chỉ vai trò chỉ cần chứng chỉ bản địa ACTIVE của CHÍNH ngôn ngữ đó,
# không đọc appLanguage.

const T := preload("res://scripts/language_exam_types.gd")
const S := preload("res://scripts/language_exam_strings.gd")
const World := preload("res://scripts/world_languages_catalog.gd")
const Resolver := preload("res://scripts/certificate_details_resolver.gd")
const Picker := preload("res://scripts/mobile/world_language_picker_sheet.gd")
const TranslatorBank := preload("res://scripts/cert_question_bank.gd")
const TranslatorTypes := preload("res://scripts/translator_cert_types.gd")

const KINDS := ["native", "moderation", "evaluation", "translator"]


static func open(app: Control, exam_language: String, ui: String, on_open_exam: Callable) -> void:
	var details := _details(app, exam_language)
	var sheet: Dictionary = app.open_sheet(S.t("cert_title", ui), 760.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	var guide_row := HBoxContainer.new()
	var guide_fill := Control.new()
	guide_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_row.add_child(guide_fill)
	guide_row.add_child(ExplainComponents.info_button(app, "certificate"))
	box.add_child(guide_row)
	var index := 0
	for kind in KINDS:
		index += 1
		box.add_child(_card(app, details, kind, index, ui, exam_language, on_open_exam))
	box.add_child(UI.rule_note(S.t("rate_note", ui), "info"))


static func _details(app: Control, exam_language: String) -> Dictionary:
	return Resolver.build(app.language_exam, exam_language, _badges(app))


static func _badges(app: Control) -> Dictionary:
	var author := false
	var translator_badge: Variant = null
	if app.report_center != null:
		author = app.report_center.has_author_badge()
		translator_badge = app.report_center.has_translator_badge()
	var evaluation_store: Variant = app.get("evaluation_cert")
	if evaluation_store == null and app.store != null:
		evaluation_store = app.store.get("evaluation_cert_state")
	return {
		"author": author,
		"translator": translator_badge,
		"translator_cert": app.get("translator_cert"),
		"evaluation_cert": evaluation_store,
		"moderator_cert": app.get("moderator_cert"),
	}


# ------------------------------------------------------------ 4 danh mục

static func _card(app: Control, details: Dictionary, kind: String, index: int, ui: String, exam_language: String, on_open_exam: Callable) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 12, 14, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var is_native := kind == "native"

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var number := UiKit.tracked("%02d" % index, 8, UiKit.GOLD, 1)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(number)
	var title := UiKit.wrap(_title(kind, ui), 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	head.add_child(_status_pill(details, kind, exam_language, ui))

	if is_native:
		col.add_child(UiKit.wrap(_meta(details, kind, exam_language, ui), 9, UiKit.MUTED))
	else:
		# Ba thẻ chứng chỉ vai trò dùng chung một khuôn: một dòng dẫn ngắn và
		# đúng hai nút Chi tiết / Thi ngay. Danh sách ngôn ngữ nằm trong trang
		# Chi tiết; nút Thi ngay mở trang giới thiệu trước, không vào thẳng đề.
		col.add_child(UiKit.wrap(_role_lead(kind, ui), 9, UiKit.MUTED))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	# Bề ngang tối thiểu thật khi bật autowrap, nếu không chiều cao nút sẽ
	# được tính theo bề ngang vài pixel và phình cao hàng trăm pixel.
	var detail_btn := UiKit.wrap_button(S.t("cert_detail", ui), false, 10, 110)
	detail_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_btn.custom_minimum_size = Vector2(110, 38)
	detail_btn.pressed.connect(func() -> void:
		_open_detail(app, kind, exam_language, ui, on_open_exam, "")
	)
	actions.add_child(detail_btn)
	var take_btn := UiKit.wrap_button(S.t("take_now", ui), true, 10, 150)
	take_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take_btn.custom_minimum_size = Vector2(150, 38)
	take_btn.pressed.connect(func() -> void:
		var focus := "" if is_native else World.canonicalize(exam_language)
		_take_now(app, details, kind, exam_language, ui, on_open_exam, focus)
	)
	actions.add_child(take_btn)
	return card


## Một dòng dẫn cho từng thẻ chứng chỉ vai trò.
static func _role_lead(kind: String, ui: String) -> String:
	match kind:
		"moderation":
			return S.t("cert_moderation_lead", ui)
		"translator":
			return S.t("cert_translator_lead", ui)
	return S.t("cert_evaluation_lead", ui)


# Chỉ hiển thị ngôn ngữ đã đạt (ACTIVE) hoặc có thể thi ngay. Ngôn ngữ bị khóa
# (thiếu chứng chỉ bản địa, không có bộ đề, xung đột vai trò, đang chờ duyệt, còn
# thời gian chờ) không hiện, nên không có nút "Thi ngay" bấm vào lại bị khóa.
static func _visible_rows(details: Dictionary, kind: String, focus: String = "") -> Array:
	var out: Array = []
	for entry in _ordered_rows(details, kind, focus):
		var row: Dictionary = entry
		var status := str(row.get("status", T.STATUS_NOT_STARTED))
		if status == T.STATUS_ACTIVE or bool(row.get("can_start_exam", false)):
			out.append(row)
	return out


## Lý do thẻ vai trò trống: nêu đúng rào cản đang khóa toàn bộ ngôn ngữ.
static func _empty_note(details: Dictionary, kind: String, ui: String) -> String:
	var missing_bank := false
	for entry in _card_rows(details, kind, ""):
		var row: Dictionary = entry
		match str(row.get("lock_reason", "")):
			Resolver.LOCK_ROLE:
				return S.t("cert_role_conflict", ui)
			Resolver.LOCK_PENDING:
				return S.t("locked_pending", ui)
			Resolver.LOCK_NO_BANK:
				missing_bank = true
	if missing_bank:
		return S.t("cert_no_bank", ui)
	return S.t("cert_role_locked_language", ui)


static func _card_rows(details: Dictionary, kind: String, _exam_language: String) -> Array:
	if kind == "native":
		return []
	return _ordered_rows(details, kind, "")


## Một dòng cho mỗi ngôn ngữ của loại chứng chỉ; ngôn ngữ trọng tâm đứng đầu.
static func _ordered_rows(details: Dictionary, kind: String, focus: String) -> Array:
	var rows: Array = []
	match kind:
		"translator":
			rows = (details.get("translator", []) as Array).duplicate()
		"evaluation":
			rows = (details.get("evaluation_languages", []) as Array).duplicate()
		"moderation":
			rows = (details.get("moderation_languages", []) as Array).duplicate()
		_:
			rows = (details.get("languages", []) as Array).duplicate()
	var code := World.canonicalize(focus)
	if code.is_empty():
		return rows
	var ordered: Array = []
	for entry in rows:
		if str((entry as Dictionary).get("language", "")) == code:
			ordered.append(entry)
	for entry in rows:
		if str((entry as Dictionary).get("language", "")) != code:
			ordered.append(entry)
	return ordered



static func _title(kind: String, ui: String) -> String:
	match kind:
		"native":
			return S.t("cert_language", ui)
		"moderation":
			return S.t("cert_moderation", ui)
		"evaluation":
			return S.t("cert_evaluation", ui)
	return S.t("cert_translator", ui)


static func _status_pill(details: Dictionary, kind: String, exam_language: String, ui: String) -> Control:
	if kind == "native":
		var row := _exam_row(details, exam_language)
		var status := str(row.get("status", T.STATUS_NOT_STARTED))
		return UI.status_pill(S.status_label(status, ui), _tone(status), 7)
	var rows := _visible_rows(details, kind)
	var active := 0
	var pending := 0
	for entry in rows:
		var status := str((entry as Dictionary).get("status", T.STATUS_NOT_STARTED))
		if status == T.STATUS_ACTIVE:
			active += 1
		elif status == T.STATUS_PENDING_REVIEW:
			pending += 1
	if pending > 0:
		return UI.status_pill(S.status_label(T.STATUS_PENDING_REVIEW, ui), "warning", 7)
	if active > 0:
		return UI.status_pill(S.t("cert_active", ui), "ok", 7)
	if not rows.is_empty():
		return UI.status_pill(S.t("cert_eligible", ui), "neutral", 7)
	return UI.status_pill(S.t("cert_locked", ui), "neutral", 7)


static func _meta(details: Dictionary, kind: String, exam_language: String, ui: String) -> String:
	if kind == "native":
		var row := _exam_row(details, exam_language)
		var code := str(row.get("language", exam_language))
		var head := "%s · %s" % [LanguageResolver.language_name(code, ui), code.to_upper()]
		return "%s · %s" % [head, _meta_text(row, ui)]
	return _role_summary(_visible_rows(details, kind), kind, ui)


static func _role_summary(rows: Array, kind: String, ui: String) -> String:
	var active := 0
	var pending := 0
	for entry in rows:
		var status := str((entry as Dictionary).get("status", T.STATUS_NOT_STARTED))
		if status == T.STATUS_ACTIVE:
			active += 1
		elif status == T.STATUS_PENDING_REVIEW:
			pending += 1
	var key := "cert_translator_summary" if kind == "translator" else "cert_role_summary"
	var line := S.format_text(key, ui, [active, rows.size()])
	if pending > 0:
		line += " · " + S.format_text("cert_pending_count", ui, [pending])
	return line


static func _exam_row(details: Dictionary, language: String) -> Dictionary:
	var code := World.canonicalize(language)
	if code.is_empty():
		code = World.canonicalize(str(details.get("exam_language", "")))
	if code.is_empty():
		return {}
	return Resolver.row_for(details, code)


static func _translator_row(details: Dictionary, language: String) -> Dictionary:
	var code := World.canonicalize(language)
	if code.is_empty():
		code = World.canonicalize(str(details.get("exam_language", "")))
	for entry in details.get("translator", []):
		var row: Dictionary = entry
		if str(row.get("language", "")) == code:
			return row
	return {}


# ------------------------------------------------------------ nút Thi ngay

static func _take_now(app: Control, details: Dictionary, kind: String, exam_language: String, ui: String, on_open_exam: Callable, focus: String = "") -> void:
	if kind == "native":
		var native_code := World.canonicalize(focus)
		if native_code.is_empty():
			native_code = World.canonicalize(str(details.get("exam_language", "")))
		if native_code.is_empty():
			_open_exam_picker(app, exam_language, ui, on_open_exam)
			return
		var native_row := Resolver.row_for(details, native_code)
		var native_lock := str(native_row.get("lock_reason", ""))
		if not native_lock.is_empty():
			# Ngôn ngữ hồ sơ đang khóa: mở bộ chọn để đổi sang ngôn ngữ thi được.
			_open_exam_picker(app, exam_language, ui, on_open_exam)
			return
		app._close_sheets()
		on_open_exam.call(native_code)
		return
	var target := World.canonicalize(focus)
	var row: Dictionary = Resolver.role_row_for(details, kind, target) if not target.is_empty() else {}
	if row.is_empty():
		row = _first_actionable(details, kind)
	if not row.is_empty():
		target = World.canonicalize(str(row.get("language", target)))
	var lock := str(row.get("lock_reason", ""))
	if lock == Resolver.LOCK_PENDING:
		_lock_notice(app, ui, S.t("locked_pending", ui))
		return
	if lock == Resolver.LOCK_ROLE:
		_lock_notice(app, ui, S.t("cert_role_conflict", ui))
		return
	if not target.is_empty() and not _native_active(details, target):
		_need_language_notice(app, target, ui, on_open_exam)
		return
	match kind:
		"moderation":
			app._close_sheets()
			app.open_moderator_cert(target)
		"evaluation":
			app._close_sheets()
			app.open_reviewer_cert(target)
		_:
			app._close_sheets()
			if not target.is_empty() and TranslatorBank.is_open(TranslatorTypes.pair_code(target)):
				app.open_translator_cert(target)
			else:
				app.open_translator_cert()


## Dòng đầu tiên còn có thể thi; ưu tiên ngôn ngữ đã có chứng chỉ bản địa ACTIVE.
static func _first_actionable(details: Dictionary, kind: String) -> Dictionary:
	var fallback: Dictionary = {}
	for entry in _visible_rows(details, kind):
		var row: Dictionary = entry
		if str(row.get("status", T.STATUS_NOT_STARTED)) == T.STATUS_ACTIVE:
			continue
		if fallback.is_empty():
			fallback = row
		var code := str(row.get("language", ""))
		if _native_active(details, code) and str(row.get("lock_reason", "")) != Resolver.LOCK_ROLE:
			return row
	return fallback


static func _lock_notice(app: Control, ui: String, text: String) -> void:
	var sheet: Dictionary = app.open_sheet(S.t("cert_lock_title", ui), 480.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	var card := UiKit.panel(UiKit.WARN_BG, 14, UiKit.WARN_LINE, 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap(text, 10, UiKit.INK_2))
	box.add_child(card)
	var footer: VBoxContainer = sheet["footer"]
	footer.add_child(UiKit.vline(1, UiKit.LINE))
	var close := UiKit.ghost_button(S.t("cert_close", ui), 10)
	close.custom_minimum_size = Vector2(0, 38)
	close.pressed.connect(func() -> void:
		app._close_sheets()
	)
	footer.add_child(close)


static func _native_active(details: Dictionary, language: String) -> bool:
	var row := _exam_row(details, language)
	return str(row.get("status", "")) == T.STATUS_ACTIVE


static func _open_exam_picker(app: Control, exam_language: String, ui: String, on_open_exam: Callable) -> void:
	var on_pick := func(code: String) -> void:
		on_open_exam.call(code)
	Picker.open(app, exam_language, ui, on_pick, "exam")


static func _needs_native_text(code: String, ui: String) -> String:
	if code.is_empty():
		return S.t("cert_req_language", ui)
	var label := "%s (%s)" % [LanguageResolver.language_name(code, ui), code.to_upper()]
	return S.format_text("cert_needs_native_for", ui, [label])


# Thông báo bắt buộc: kèm nút "Thi ngay" mở đúng bộ chọn ngôn ngữ thi như
# nút "Thi ngay" của Chứng chỉ ngôn ngữ bản địa.
static func _need_language_notice(app: Control, language: String, ui: String, on_open_exam: Callable) -> void:
	var code := World.canonicalize(language)
	var sheet: Dictionary = app.open_sheet(S.t("cert_need_language_title", ui), 540.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 10)
	var card := UiKit.panel(UiKit.WARN_BG, 14, UiKit.WARN_LINE, 1, Vector4(14, 12, 14, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.wrap(S.t("cert_need_language_body", ui), 10, UiKit.INK_2))
	col.add_child(UiKit.wrap(_needs_native_text(code, ui), 9, UiKit.MUTED))
	box.add_child(card)
	var footer: VBoxContainer = sheet["footer"]
	footer.add_child(UiKit.vline(1, UiKit.LINE))
	var take := UiKit.button(S.t("take_now", ui), true, 10)
	take.custom_minimum_size = Vector2(0, 40)
	take.pressed.connect(func() -> void:
		_open_exam_picker(app, code, ui, on_open_exam)
	)
	footer.add_child(take)
	var close := UiKit.ghost_button(S.t("cert_close", ui), 10)
	close.custom_minimum_size = Vector2(0, 38)
	close.pressed.connect(func() -> void:
		app._close_sheets()
	)
	footer.add_child(close)


# ------------------------------------------------------------ trang Chi tiết

static func _open_detail(app: Control, kind: String, exam_language: String, ui: String, on_open_exam: Callable, focus: String = "") -> void:
	var details := _details(app, exam_language)
	var sheet: Dictionary = app.open_sheet(S.format_text("cert_detail_head", ui, [_title(kind, ui)]), 700.0)
	var box: VBoxContainer = sheet["box"]
	box.add_theme_constant_override("separation", 12)
	match kind:
		"native":
			box.add_child(_native_detail(details, ui, focus))
		"translator":
			box.add_child(_translator_detail(details, ui, focus))
		_:
			box.add_child(_role_detail(details, kind, ui, focus))
	box.add_child(UI.rule_note(S.t("rate_note", ui), "info"))
	var footer: VBoxContainer = sheet["footer"]
	footer.add_child(UiKit.vline(1, UiKit.LINE))
	var back := UiKit.ghost_button(S.t("cert_back_list", ui), 10)
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(func() -> void:
		open(app, exam_language, ui, on_open_exam)
	)
	footer.add_child(back)


static func _native_detail(details: Dictionary, ui: String, focus: String = "") -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	col.add_child(UiKit.tracked(S.t("cert_languages", ui).to_upper(), 7, UiKit.ACCENT, 1))
	col.add_child(UiKit.wrap(S.t("cert_native", ui), 9, UiKit.MUTED))
	# Chỉ hiển thị ngôn ngữ đã đạt ACTIVE; khi chưa đạt ngôn ngữ nào thì vẫn hiện
	# đúng dòng ngôn ngữ của hồ sơ kèm trạng thái thật, không đổi sang ngôn ngữ khác.
	var rows: Array = []
	for entry in _ordered_rows(details, "native", focus):
		var row: Dictionary = entry
		if str(row.get("status", T.STATUS_NOT_STARTED)) != T.STATUS_ACTIVE:
			continue
		rows.append(row)
	if rows.is_empty():
		var focus_code := World.canonicalize(focus)
		if focus_code.is_empty():
			focus_code = World.canonicalize(str(details.get("native_language", "")))
		var focus_row: Dictionary = Resolver.row_for(details, focus_code)
		if not focus_row.is_empty():
			rows.append(focus_row)
	for entry in rows:
		col.add_child(_language_row(entry as Dictionary, ui))
	if rows.is_empty():
		col.add_child(UiKit.wrap(S.t("no_attempt", ui), 9, UiKit.MUTED))
	return card


static func _language_row(row: Dictionary, ui: String) -> Control:
	var code := str(row.get("language", ""))
	var status := str(row.get("status", T.STATUS_NOT_STARTED))
	var block := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	block.add_child(col)
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", 6)
	head.add_theme_constant_override("v_separation", 4)
	col.add_child(head)
	head.add_child(UiKit.label(str(World.find(code).get("flag", "")), 14, UiKit.INK))
	head.add_child(UiKit.label(LanguageResolver.language_name(code, ui), 12, UiKit.INK, true))
	head.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	head.add_child(UI.status_pill(S.status_label(status, ui), _tone(status), 7))
	col.add_child(UiKit.wrap(_meta_text(row, ui), 8, UiKit.MUTED))
	var lock := str(row.get("lock_reason", ""))
	if not lock.is_empty():
		col.add_child(UiKit.wrap(_lock_text(row, ui), 8, UiKit.MUTED if lock == Resolver.LOCK_NO_BANK else UiKit.WARN_INK))
	return block


static func _meta_text(row: Dictionary, ui: String) -> String:
	var parts: Array = []
	var active := str(row.get("status", T.STATUS_NOT_STARTED)) == T.STATUS_ACTIVE
	if active:
		var code := str(row.get("certificate_code", ""))
		if not code.is_empty():
			parts.append(S.format_text("cert_code_meta", ui, [code]))
		if int(row.get("attempts", 0)) > 0:
			parts.append(S.format_text("cert_score_meta", ui, [_num(float(row.get("score_percent", 0.0)))]))
			parts.append(S.format_text("cert_submitted_meta", ui, [_date(int(row.get("submitted_at", 0)))]))
	if parts.is_empty():
		parts.append(S.t("no_attempt", ui))
	return " · ".join(parts)


static func _lock_text(row: Dictionary, ui: String) -> String:
	match str(row.get("lock_reason", "")):
		Resolver.LOCK_PENDING:
			return S.t("locked_pending", ui)
		Resolver.LOCK_COOLDOWN:
			return S.format_text("cert_retry_on", ui, [_date(int(row.get("retry_available_at", 0)))])
		Resolver.LOCK_NO_BANK:
			return S.t("cert_no_bank", ui)
		Resolver.LOCK_NEEDS_NATIVE:
			return _needs_native_text(str(row.get("language", "")), ui)
		Resolver.LOCK_ROLE:
			return S.t("cert_role_conflict", ui)
	return S.t("cert_active_lock", ui)


static func _role_detail(details: Dictionary, kind: String, ui: String, focus: String = "") -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var title := UiKit.wrap(_title(kind, ui), 13, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	head.add_child(_status_pill(details, kind, focus, ui))
	col.add_child(UiKit.tracked(S.t("cert_languages", ui).to_upper(), 7, UiKit.ACCENT, 1))
	var rows := _visible_rows(details, kind, focus)
	if rows.is_empty():
		col.add_child(UiKit.wrap(_empty_note(details, kind, ui), 9, UiKit.MUTED))
	for entry in rows:
		col.add_child(_role_language_row(entry as Dictionary, details, ui))
	return card


## Điều kiện của TỪNG ngôn ngữ: chứng chỉ bản địa đúng ngôn ngữ đó + không xung
# đột Huy hiệu Tác giả / Dịch giả. Không đọc appLanguage.
static func _role_language_row(row: Dictionary, details: Dictionary, ui: String) -> Control:
	var code := str(row.get("language", ""))
	var status := str(row.get("status", T.STATUS_NOT_STARTED))
	var block := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	block.add_child(col)
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", 6)
	head.add_theme_constant_override("v_separation", 4)
	col.add_child(head)
	head.add_child(UiKit.label(str(World.find(code).get("flag", "")), 14, UiKit.INK))
	head.add_child(UiKit.label(LanguageResolver.language_name(code, ui), 12, UiKit.INK, true))
	head.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	head.add_child(UI.status_pill(S.status_label(status, ui), _tone(status), 7))
	col.add_child(_requirement(S.t("cert_req_language", ui), str(row.get("language_status", "")) == T.STATUS_ACTIVE, ui))
	col.add_child(_requirement(S.t("cert_req_no_author", ui), not bool(details.get("has_author_badge", false)), ui))
	col.add_child(_requirement(S.t("cert_req_no_translator", ui), not bool(details.get("has_translator_badge", false)), ui))
	var lock := str(row.get("lock_reason", ""))
	if not lock.is_empty() and status != T.STATUS_ACTIVE:
		var warn := lock == Resolver.LOCK_NEEDS_NATIVE or lock == Resolver.LOCK_NO_BANK or lock == Resolver.LOCK_ROLE
		col.add_child(UiKit.wrap(_lock_text(row, ui), 8, UiKit.WARN_INK if warn else UiKit.MUTED))
	return block


static func _requirement(label: String, met: bool, ui: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.label("✓" if met else "✕", 10, UiKit.OK if met else UiKit.ACCENT, true))
	var text := UiKit.wrap(label, 8, UiKit.INK_2 if met else UiKit.MUTED)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	row.add_child(UI.status_pill(S.t("cert_met", ui) if met else S.t("cert_missing", ui), "ok" if met else "danger", 6))
	return row


static func _role_status_label(status: String, ui: String) -> String:
	match status:
		Resolver.ROLE_ACTIVE:
			return S.t("cert_active", ui)
		Resolver.ROLE_ELIGIBLE:
			return S.t("cert_eligible", ui)
	return S.t("cert_locked", ui)


static func _role_tone(status: String) -> String:
	if status == Resolver.ROLE_ACTIVE:
		return "ok"
	if status == Resolver.ROLE_ELIGIBLE:
		return "neutral"
	return "danger"


static func _role_note(role: Dictionary, ui: String) -> String:
	var status := str(role.get("status", Resolver.ROLE_LOCKED))
	if status == Resolver.ROLE_ACTIVE:
		return S.t("cert_role_active", ui)
	if status == Resolver.ROLE_ELIGIBLE:
		return S.t("cert_role_eligible", ui)
	match str(role.get("blocking_reason", "")):
		Resolver.BLOCK_LANGUAGE:
			return S.t("cert_role_locked_language", ui)
		Resolver.BLOCK_AUTHOR:
			return S.t("cert_role_locked_author", ui)
	return S.t("cert_role_locked_translator", ui)


static func _translator_detail(details: Dictionary, ui: String, focus: String = "") -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(14, 13, 14, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.tracked(S.t("cert_translator_block", ui).to_upper(), 7, UiKit.ACCENT, 1))
	col.add_child(UiKit.wrap(S.t("cert_req_language", ui), 9, UiKit.MUTED))
	for entry in _ordered_rows(details, "translator", focus):
		var row: Dictionary = entry
		var source := str(row.get("source", ""))
		var target := str(row.get("target", row.get("language", "")))
		var direction := str(row.get("direction", ""))
		var status := str(row.get("status", T.STATUS_NOT_STARTED))
		var block := UiKit.panel(UiKit.PAPER_DEEP, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 5)
		block.add_child(body)
		var head := UiKit.flow(6)
		if not source.is_empty():
			head.add_child(UiKit.label(str(World.find(source).get("flag", "")), 14, UiKit.INK))
			head.add_child(UiKit.label(LanguageResolver.language_name(source, ui), 11, UiKit.INK, true))
			head.add_child(UiKit.label("→", 12, UiKit.ACCENT, true))
		head.add_child(UiKit.label(str(World.find(target).get("flag", "")), 14, UiKit.INK))
		head.add_child(UiKit.label(LanguageResolver.language_name(target, ui), 11, UiKit.INK, true))
		if not direction.is_empty():
			head.add_child(UI.status_pill(TranslatorTypes.direction_short(direction), "neutral", 7))
		head.add_child(UI.status_pill(S.status_label(status, ui), _tone(status), 7))
		body.add_child(head)
		body.add_child(_requirement(S.t("cert_req_language", ui), str(row.get("language_status", "")) == T.STATUS_ACTIVE, ui))
		var note := ""
		if status == T.STATUS_ACTIVE:
			note = S.format_text("cert_translator_active", ui, [TranslatorTypes.direction_short(direction)])
		elif status == T.STATUS_PENDING_REVIEW:
			note = S.format_text("cert_translator_pending", ui, [TranslatorTypes.direction_short(direction)])
		else:
			if bool(row.get("can_start_exam", false)):
				note = "%s · %s" % [TranslatorTypes.direction_short(direction), S.t("cert_eligible", ui)]
			else:
				note = S.format_text("cert_translator_locked", ui, [TranslatorTypes.direction_short(direction)])
		body.add_child(UiKit.wrap(note, 9, UiKit.OK if status == T.STATUS_ACTIVE else UiKit.MUTED))
		if status == T.STATUS_ACTIVE:
			var cert := str(row.get("certificate_code", ""))
			if not cert.is_empty():
				body.add_child(UiKit.wrap(S.format_text("cert_code_meta", ui, [cert]), 8, UiKit.MUTED))
		var lock := str(row.get("lock_reason", ""))
		if not lock.is_empty() and status != T.STATUS_ACTIVE:
			body.add_child(UiKit.wrap(_lock_text(row, ui), 8, UiKit.WARN_INK))
		col.add_child(block)
	return card
static func _tone(status: String) -> String:
	if status == T.STATUS_ACTIVE:
		return "ok"
	if status == T.STATUS_PENDING_REVIEW:
		return "warning"
	return "neutral"


static func _num(value: float) -> String:
	var rounded: float = round(value * 10.0) / 10.0
	if is_equal_approx(rounded, round(rounded)):
		return str(int(round(rounded)))
	return "%.1f" % rounded


static func _date(unix_time: int) -> String:
	if unix_time <= 0:
		return "—"
	var d := Time.get_datetime_dict_from_unix_time(unix_time)
	return "%02d/%02d/%04d" % [int(d.get("day", 1)), int(d.get("month", 1)), int(d.get("year", 1970))]
