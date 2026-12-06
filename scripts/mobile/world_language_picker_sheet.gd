class_name WorldLanguagePickerSheet
extends RefCounted

# Bộ chọn ngôn ngữ toàn cầu: tìm theo mã, tên tiếng Anh, tên bản ngữ hoặc
# không dấu ("tieng nhat"). Chế độ "ui" đổi ngôn ngữ giao diện; chế độ "exam"
# cho mỗi ngôn ngữ một nút "Mở phòng thi". Ngôn ngữ chưa có bộ đề (hoặc đang
# chờ duyệt / còn thời gian chờ thi lại) hiển thị thông báo thay vì mở phòng thi.

const World := preload("res://scripts/world_languages_catalog.gd")
const S := preload("res://scripts/language_exam_strings.gd")
const Bank := preload("res://scripts/language_exam_question_bank.gd")
const T := preload("res://scripts/language_exam_types.gd")

# Danh mục hiện có gần 100 ngôn ngữ: hiển thị trọn bộ khi duyệt để không ngôn
# ngữ nào (ví dụ Tiếng Việt ở cuối bảng chữ cái) bị cắt khỏi danh sách.
const MAX_ROWS := 200


static func open(app: Control, current: String, ui: String, on_pick: Callable, mode: String = "exam") -> void:
	var title_key := "picker_ui_title" if mode == "ui" else "picker_title"
	var title := S.t(title_key, ui)
	if mode == "story":
		title = "Chọn ngôn ngữ gốc của truyện"
	var sheet: Dictionary = app.open_sheet(title, 660.0)
	var box: VBoxContainer = sheet["box"]
	var search := LineEdit.new()
	search.placeholder_text = S.t("picker_search", ui)
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_stylebox_override("normal", UiKit.box(UiKit.SURFACE, 10, UiKit.LINE, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_stylebox_override("focus", UiKit.box(UiKit.SURFACE, 10, UiKit.ACCENT, 1, Vector4(12, 8, 12, 8)))
	search.add_theme_color_override("font_color", UiKit.INK)
	search.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	search.add_theme_font_size_override("font_size", UiKit.readable_font_size(13))
	box.add_child(search)
	var notice := UiKit.wrap("", 9, UiKit.WARN_INK)
	notice.visible = false
	box.add_child(notice)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	box.add_child(list)

	var render := func(query: String) -> void:
		notice.visible = false
		for child in list.get_children():
			child.queue_free()
		var rows: Array = World.search(query)
		if rows.is_empty():
			list.add_child(UiKit.wrap(S.t("picker_empty", ui), 11, UiKit.MUTED))
			return
		var shown := 0
		for item in rows:
			if shown >= MAX_ROWS:
				break
			shown += 1
			list.add_child(_row(item, current, ui, app, on_pick, mode, notice))
	search.text_changed.connect(render)
	render.call("")
	search.grab_focus.call_deferred()


static func _row(item: Dictionary, current: String, ui: String, app: Control, on_pick: Callable, mode: String, notice: Label) -> Control:
	var code := str(item.get("code", ""))
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.ACCENT if code == current else UiKit.LINE, 1, Vector4(12, 9, 12, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var title_row := HFlowContainer.new()
	title_row.add_theme_constant_override("h_separation", 6)
	title_row.add_theme_constant_override("v_separation", 4)
	text.add_child(title_row)
	if not str(item.get("flag", "")).is_empty():
		title_row.add_child(UiKit.label(str(item.get("flag", "")), 14, UiKit.INK))
	title_row.add_child(UiKit.label(AppLanguage.label(ui, str(item.get("vi", "")), str(item.get("en", ""))), 13, UiKit.INK, true))
	title_row.add_child(UI.status_pill(code.to_upper(), "neutral", 7))
	var meta := "%s · %s" % [str(item.get("native", "")), str(item.get("script", ""))]
	text.add_child(UiKit.wrap(meta, 8, UiKit.MUTED))
	if mode != "story":
		var ready := World.has_full_ui(code) if mode == "ui" else Bank.has_bank(code)
		var state_key := ("picker_ui_full" if ready else "picker_ui_fallback") if mode == "ui" else ("picker_ready" if ready else "picker_pending")
		text.add_child(UI.status_pill(S.t(state_key, ui), "ok" if ready else "warning", 7))
	var pick_label := S.t("picker_use", ui) if mode == "ui" else S.t("picker_open_exam", ui)
	if mode == "story":
		pick_label = S.t("picker_use", ui)
	var pick := UiKit.button(pick_label, false, 10)
	pick.custom_minimum_size = Vector2(0, 34)
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.disabled = (mode == "ui" or mode == "story") and code == current
	pick.pressed.connect(func() -> void:
		if mode == "ui" or mode == "story":
			app._close_sheets()
			on_pick.call(code)
			return
		var blocked := _exam_block(app, code, ui)
		if not blocked.is_empty():
			notice.text = blocked
			notice.visible = true
			app.toast(blocked)
			return
		notice.visible = false
		app._close_sheets()
		on_pick.call(code)
	)
	row.add_child(pick)
	return card


static func _exam_block(app: Control, code: String, ui: String) -> String:
	if not Bank.has_bank(code):
		return S.t("exam_unsupported", ui)
	if app.language_exam == null:
		return ""
	if str(app.language_exam.status(code)) == T.STATUS_PENDING_REVIEW:
		return S.t("locked_pending", ui)
	var wait := int(app.language_exam.cooldown_remaining(code))
	if wait > 0:
		return S.format_text("cooldown", ui, [T.format_remaining(wait)])
	return ""
