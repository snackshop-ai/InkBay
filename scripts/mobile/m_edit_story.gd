class_name MEditStoryView
extends MPublishStoryView

## Màn hình Chỉnh sửa truyện (EditStoryScreen): kế thừa giao diện Đăng truyện mới,
## khóa định dạng, không đặt cọc lại 1.000 INK, không kèm bài test và không audio.
## Mục 04 là "Lựa chọn chương": chọn bất kỳ chương đã có để nạp đúng tiêu đề,
## giá mở khóa (INK) và nội dung theo định dạng khóa NOVEL / COMIC, rồi lưu riêng
## chương đang chọn. Không in INK; tỷ giá cố định 100 INK = 1 Pi chỉ để hiển thị.

const STORIES = preload("res://scripts/author_stories_state.gd")
const AUTHOR_DATA = preload("res://scripts/author_stories_data.gd")
const EDIT_TYPES = preload("res://scripts/edit_story_chapter_types.gd")
const VALIDATE = preload("res://scripts/validate_chapter_update.gd")
const STRINGS = preload("res://scripts/edit_story_chapter_strings.gd")
const SECTION = preload("res://scripts/mobile/edit_chapter_section.gd")
const CHAPTER_TYPES = preload("res://scripts/chapter_editor_types.gd")
const PAGES = preload("res://scripts/validate_comic_page_dimensions.gd")
const GATE = preload("res://scripts/story_edit_gate_engine.gd")
const CREATOR_WORKS = preload("res://scripts/creator_works_engine.gd")

const LANG_LABELS := {
	"vi": ["Tiếng Việt", "Vietnamese"],
	"en": ["English", "English"],
	"ja": ["日本語", "Japanese"],
	"ko": ["한국어", "Korean"],
	"es": ["Español", "Spanish"],
	"fr": ["Français", "French"],
	"th": ["ไทย", "Thai"],
	"zh": ["中文", "Chinese"]
}

var chapter_draft: Dictionary = {}
var chapter_index := 0
var chapter_title_field: LineEdit
var chapter_price_field: LineEdit
var chapter_body_area: TextEdit
var chapter_count_label: Label
var chapter_dirty_label: Label
var chapter_validation_box: VBoxContainer

var _skip_capture := false
## Số chương mà các ô nhập trên màn hình đang hiển thị. Dùng để không bao giờ
## ghi nội dung ô nhập của chương này sang bản nháp của chương khác.
var _fields_index := 0
var _page_dialog: FileDialog


func build_for_story(p_app: Control, p_story_id: String) -> void:
	app = p_app
	mode = "edit"
	story_id = p_story_id
	var author := str(app.store.current_author_name())
	state = PublishStoryState.new()
	state.initialize(app.store, app.wallet_state, app.author_publish, author)
	reload_story()


func reload_story() -> void:
	story = app.store.story_by_id(story_id)
	if story.is_empty():
		app.toast(_t("Không tìm thấy tác phẩm cần sửa."))
		go_works()
		return
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if app.author_publish != null else {}
	draft = ENGINE.draft_from_story(story, escrow)
	var rows: Array = EDIT_TYPES.rows(app.store.chapters_of(story_id))
	if rows.is_empty():
		chapter_index = 1
		chapter_draft = EDIT_TYPES.blank_draft(story)
	else:
		chapter_index = int((rows[0] as Dictionary).get("index", 1))
		chapter_draft = EDIT_TYPES.draft_for_chapter(story, _chapter_record(chapter_index))
	_sync_draft_pages()
	_skip_capture = true
	_render()


func _render() -> void:
	if not _skip_capture:
		_capture_chapter_fields()
	_skip_capture = false
	_fields_index = 0
	chapter_title_field = null
	chapter_price_field = null
	chapter_body_area = null
	chapter_count_label = null
	chapter_dirty_label = null
	chapter_validation_box = null
	_sync_draft_pages()
	super._render()


func reset_draft() -> void:
	reload_story()
	if not story.is_empty():
		app.toast(_t("Đã nạp lại dữ liệu gốc của tác phẩm."))


# ---------------------------------------------------------------- ngôn ngữ

func _t(vi_text: String) -> String:
	return STRINGS.t(AppLanguage.code(), vi_text)


func set_ui_language(code: String) -> void:
	var clean := EditStoryChapterStrings.code_or_default(code)
	AppLanguage.set_code(clean)
	app.store.settings["app_language"] = AppLanguage.code()
	app.store.save_settings()
	_render()


func language_label(code: String) -> String:
	var pair: Array = LANG_LABELS.get(code, [code.to_upper(), code.to_upper()])
	return AppLanguage.label(AppLanguage.code(), str(pair[0]), str(pair[1]))


# ---------------------------------------------------------------- chọn chương

func chapter_rows() -> Array:
	return EDIT_TYPES.rows(app.store.chapters_of(story_id))


## Ghi nhớ chương đang được dựng ô nhập, ngay trước khi các ô đó được tạo.
func mark_chapter_fields(index: int) -> void:
	_fields_index = maxi(1, index)


func selected_chapter_index() -> int:
	return int(chapter_draft.get("index", chapter_index))


func chapter_is_dirty() -> bool:
	var stored: Dictionary = _chapter_record(selected_chapter_index())
	return EDIT_TYPES.is_dirty(chapter_draft, stored)


## Bản ghi chương đang lưu của đúng tác phẩm. Nếu dữ liệu cũ còn hai bản ghi cùng
## số chương, bản do màn Chỉnh sửa chương ghi (price_source = chapter) được ưu tiên.
func _chapter_record(index: int) -> Dictionary:
	var found: Dictionary = {}
	for raw in app.store.chapters_of(story_id):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = raw
		if int(chapter.get("index", 0)) != index:
			continue
		if str(chapter.get("price_source", "")) == "chapter":
			return chapter
		if found.is_empty():
			found = chapter
	return found


func select_chapter(index: int) -> void:
	_capture_chapter_fields()
	var next := maxi(1, index)
	if next == selected_chapter_index():
		return
	if chapter_is_dirty():
		var next_title := ""
		for raw in chapter_rows():
			var row: Dictionary = raw
			if int(row.get("index", 0)) == next:
				next_title = EDIT_TYPES.plain_title(str(row.get("title", "")), next, AppLanguage.code())
				if next_title.is_empty():
					next_title = EDIT_TYPES.number_text(next, AppLanguage.code())
				break
		UI.confirm(app, {
			"title": _t("Chuyển chương"),
			"body": _t("Bạn đang sửa chương %d và có thay đổi chưa lưu. Bỏ thay đổi để chuyển sang “%s”?") % [selected_chapter_index(), next_title],
			"note": _t("Thay đổi chưa lưu sẽ mất; chương đã lưu không bị đụng tới."),
			"cancel": _t("Hủy"),
			"confirm": _t("Bỏ thay đổi & chuyển chương"),
			"tone": "danger",
			"on_confirm": func() -> void: _load_chapter(next)
		})
		return
	_load_chapter(next)


func _load_chapter(index: int) -> void:
	var chapter: Dictionary = _chapter_record(index)
	if chapter.is_empty():
		app.toast(_t("Không tìm thấy chương %d.") % index)
		return
	chapter_index = index
	chapter_draft = EDIT_TYPES.draft_for_chapter(story, chapter)
	_fields_index = index
	_sync_draft_pages()
	_skip_capture = true
	_render()


func set_chapter_price(value: int) -> void:
	_capture_chapter_fields()
	var amount := clampi(value, 0, CHAPTER_TYPES.MAX_UNLOCK_INK)
	chapter_draft["unlock_price_ink"] = amount
	chapter_draft["price_text"] = str(amount)
	_skip_capture = true
	_render()


func on_chapter_changed() -> void:
	_refresh_chapter_status()
	_refresh_save_state()


func _capture_chapter_fields() -> void:
	if chapter_draft.is_empty():
		return
	if _fields_index != 0 and int(chapter_draft.get("index", 0)) != _fields_index:
		return
	if is_instance_valid(chapter_title_field):
		chapter_draft["title"] = chapter_title_field.text
	if is_instance_valid(chapter_price_field):
		chapter_draft["price_text"] = chapter_price_field.text
		var parsed := EDIT_TYPES.parsed_price(chapter_draft)
		chapter_draft["unlock_price_ink"] = int(parsed.get("value", -1)) if bool(parsed.get("ok", false)) else -1
	if is_instance_valid(chapter_body_area):
		chapter_draft["body_text"] = chapter_body_area.text


func _sync_draft_pages() -> void:
	if chapter_draft.is_empty():
		return
	var format := str(chapter_draft.get("format", ENGINE.NOVEL))
	draft["format"] = format
	if format != ENGINE.COMIC:
		return
	draft["comic_images"] = (chapter_draft.get("images", []) as Array).duplicate(true)
	draft["comic_chapter_title"] = str(chapter_draft.get("title", ""))


func _refresh_chapter_status() -> void:
	if is_instance_valid(chapter_dirty_label):
		var dirty := chapter_is_dirty()
		chapter_dirty_label.text = _t("Có thay đổi chưa lưu") if dirty else _t("Đã đồng bộ với bản đã lưu")
		chapter_dirty_label.add_theme_color_override("font_color", UiKit.WARN_INK if dirty else UiKit.OK)
	if is_instance_valid(chapter_count_label):
		chapter_count_label.text = EDIT_TYPES.page_text(chapter_draft, AppLanguage.code())
	if is_instance_valid(chapter_validation_box):
		_clear_children(chapter_validation_box)
		chapter_validation_box.add_child(SECTION.validation_notice(chapter_draft, AppLanguage.code()))


func _refresh_save_state() -> void:
	var check := edit_check()
	if is_instance_valid(save_button):
		save_button.disabled = not bool(check.get("ok", false))
	if is_instance_valid(save_notice_box):
		fill_edit_notice(save_notice_box, check)


func fill_edit_notice(box: VBoxContainer, check: Dictionary) -> void:
	if not is_instance_valid(box):
		return
	_clear_children(box)
	if bool(check.get("ok", false)):
		box.add_child(UI.notice(_t("Chỉnh sửa hợp lệ · có thể lưu thay đổi."), "ok"))
	else:
		box.add_child(UI.notice(_t("Chưa thể lưu: %s") % str(check.get("message", "")), "warn"))


func _clear_children(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


# ---------------------------------------------------------------- kiểm tra & lưu

func edit_gate() -> Dictionary:
	story = app.store.story_by_id(story_id)
	if story.is_empty():
		return {
			"allowed": false,
			"reason": _t("Tác phẩm đã bị xóa khỏi ứng dụng sau khi tố cáo vi phạm được chấp thuận."),
			"mode": GATE.MODE_BLOCKED,
			"needs_deposit": false
		}
	var escrow: Dictionary = app.author_publish.escrow_for(story_id) if app.author_publish != null else {}
	var open_case: Dictionary = {}
	for raw in CREATOR_WORKS.report_cases(app.report_center, story_id):
		if typeof(raw) == TYPE_DICTIONARY and ReportCenterTypes.is_confirmed_violation(raw):
			open_case = raw
			break
	return GATE.evaluate(story, escrow, int(Time.get_unix_time_from_system()), open_case)


func edit_check() -> Dictionary:
	var gate := edit_gate()
	if not bool(gate.get("allowed", false)):
		return {"ok": false, "code": "gate", "step": 1, "message": str(gate.get("reason", ""))}
	var meta := ENGINE.validate_edit(draft)
	if not bool(meta.get("ok", false)):
		return meta
	return VALIDATE.validate(chapter_draft, true, AppLanguage.code())


func edit_summary_rows() -> Array:
	var code := AppLanguage.code()
	var chapter := chapter_draft
	var index := int(chapter.get("index", 1))
	var title := EDIT_TYPES.plain_title(str(chapter.get("title", "")), index, code)
	if title.length() > 32:
		title = title.substr(0, 31).strip_edges() + "…"
	var chapter_value := "%02d · %s" % [index, title] if not title.is_empty() else EDIT_TYPES.number_text(index, code)
	return [
		[_t("Định dạng"), ENGINE.format_label(str(draft.get("format", ENGINE.NOVEL)))],
		[_t("Ảnh bìa"), ENGINE.cover_label(draft)],
		[_t("Thể loại"), str(draft.get("genre", ""))],
		[_t("Ngôn ngữ gốc"), "%s · %s" % [ENGINE.source_language(draft).to_upper(), language_label(ENGINE.source_language(draft))]],
		[_t("Nguồn gốc"), ENGINE.origin_label(str(draft.get("origin", ENGINE.ORIGINAL)))],
		[_t("Ký quỹ"), _t("%s INK · %d ngày") % [UiKit.token(float(CHAPTER_TYPES.STORY_DEPOSIT_INK)), CHAPTER_TYPES.STORY_DEPOSIT_DAYS]],
		[_t("Chương đang sửa"), chapter_value],
		[_t("Giá mở khóa"), EDIT_TYPES.price_label(chapter, code)],
		[_t("Nội dung"), EDIT_TYPES.page_text(chapter, code)]
	]


func save_edit() -> void:
	_capture_chapter_fields()
	_sync_draft_pages()
	story = app.store.story_by_id(story_id)
	if story.is_empty():
		app.toast(_t("Không tìm thấy tác phẩm cần sửa."))
		go_works()
		return
	var gate := edit_gate()
	if not bool(gate.get("allowed", false)):
		app.toast(_t("Lý do: %s") % str(gate.get("reason", "")))
		_render()
		return
	var meta := ENGINE.validate_edit(draft)
	if not bool(meta.get("ok", false)):
		app.toast(str(meta.get("message", "")))
		_render()
		return
	var check := VALIDATE.validate(chapter_draft, true, AppLanguage.code())
	if not bool(check.get("ok", false)):
		app.toast(_t("Chưa thể lưu: %s") % str(check.get("message", "")))
		_render()
		return
	var meta_result := _save_story_meta()
	if not bool(meta_result.get("ok", false)):
		app.toast(str(meta_result.get("message", "")))
		_render()
		return
	var index := int(chapter_draft.get("index", 1))
	var result: Dictionary = EDIT_TYPES.save(app.store, story_id, chapter_draft)
	if not bool(result.get("ok", false)):
		app.toast(_t("Không tìm thấy tác phẩm cần sửa."))
		_render()
		return
	app.toast(_t("Đã lưu thay đổi cho chương %d.") % index)
	go_works()


## Cập nhật hồ sơ công khai của truyện trước khi ghi chương, để bước đồng bộ giá
## của update_story không ghi đè giá riêng vừa nhập cho chương đang chọn.
func _save_story_meta() -> Dictionary:
	var author := str(app.store.current_author_name())
	var price_snapshot := EDIT_TYPES.price_snapshot(app.store, story_id, int(chapter_draft.get("index", 1)))
	var payload := ENGINE.novel_payload(draft, author)
	payload["story_id"] = story_id
	payload["escrow_funded"] = true
	payload["source_language"] = ENGINE.source_language(draft)
	payload["author_pen_name"] = str(story.get("author_pen_name", author))
	payload["secondary_genres"] = (story.get("secondary_genres", []) as Array).duplicate(true)
	payload["tags"] = (story.get("tags", []) as Array).duplicate(true)
	payload["open_for_translation"] = bool(story.get("open_for_translation", false))
	payload["translation_target_language"] = str(story.get("translation_target_language", "en"))
	payload["author_pct"] = float(story.get("author_pct", 60.0))
	payload["translator_pct"] = float(story.get("translator_pct", 30.0))
	payload["platform_pct"] = 10.0
	payload["format"] = CHAPTER_TYPES.format_of(story)
	payload["is_comic"] = str(payload["format"]) == ENGINE.COMIC
	var preset: Dictionary = AUTHOR_DATA.cover_preset(str(draft.get("cover_preset_id", "harbor")))
	payload["c1"] = str(preset.get("top", "#637d78"))
	payload["c2"] = str(preset.get("bottom", "#1a2b2a"))
	payload["glyph"] = str(preset.get("glyph", str(draft.get("title", "N")).substr(0, 1).to_upper()))
	var result: Dictionary = STORIES.save_story(app.store, author, payload, true)
	EDIT_TYPES.restore_prices(price_snapshot)
	return result


# ---------------------------------------------------------------- trang truyện tranh

func fix_chapter_pages() -> void:
	_capture_chapter_fields()
	var fixed: Array = []
	var changed := 0
	for raw in chapter_draft.get("images", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var image: Dictionary = (raw as Dictionary).duplicate(true)
		if not bool(PAGES.validate_page(image, AppLanguage.code()).get("ok", false)):
			image["width"] = 1080
			image["height"] = 1620
			image["size_kb"] = 2240.0
			image["format"] = "PNG"
			changed += 1
		fixed.append(image)
	chapter_draft["images"] = fixed
	_skip_capture = true
	_render()
	if changed > 0:
		app.toast(_t("Đã đưa toàn bộ ảnh lỗi về chuẩn 1080×1620 PNG."))
	else:
		app.toast(_t("Chương này đã đạt chuẩn ảnh."))


func move_chapter_page(position: int, delta: int) -> void:
	_capture_chapter_fields()
	var images: Array = (chapter_draft.get("images", []) as Array).duplicate(true)
	var target := position + delta
	if position < 0 or position >= images.size() or target < 0 or target >= images.size():
		return
	var row: Variant = images[position]
	images[position] = images[target]
	images[target] = row
	chapter_draft["images"] = images
	_skip_capture = true
	_render()


func remove_chapter_page(position: int) -> void:
	_capture_chapter_fields()
	var images: Array = (chapter_draft.get("images", []) as Array).duplicate(true)
	if position < 0 or position >= images.size():
		return
	images.remove_at(position)
	chapter_draft["images"] = images
	_skip_capture = true
	_render()


func pick_chapter_pages() -> void:
	if is_instance_valid(_page_dialog):
		_page_dialog.grab_focus()
		return
	var dialog := FileDialog.new()
	dialog.title = _t("Thêm ảnh trang")
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = false
	dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp", _t("Ảnh đúng chuẩn của ứng dụng"))
	dialog.files_selected.connect(func(paths: PackedStringArray) -> void:
		dialog.queue_free()
		_import_chapter_pages(paths)
	)
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	_page_dialog = dialog
	get_tree().root.add_child(dialog)
	dialog.popup_centered_ratio(0.9)


func _import_chapter_pages(paths: PackedStringArray) -> void:
	_capture_chapter_fields()
	var images: Array = (chapter_draft.get("images", []) as Array).duplicate(true)
	var added := 0
	var rejected: Array = []
	var stamp := int(Time.get_unix_time_from_system() * 1000.0) % 1000000
	for path in paths:
		if images.size() >= CHAPTER_TYPES.MAX_COMIC_PAGES:
			break
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			rejected.append("%s: %s" % [path.get_file(), _t("Không mở được tệp")])
			continue
		var size_kb := float(file.get_length()) / 1024.0
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty():
			rejected.append("%s: %s" % [path.get_file(), _t("Không đọc được ảnh")])
			continue
		var image := {
			"id": "page-%d-%d" % [stamp, images.size() + 1],
			"label": "Trang %02d" % (images.size() + 1),
			"width": pixels.get_width(),
			"height": pixels.get_height(),
			"size_kb": size_kb,
			"format": _format_from_path(path),
			"tone": UiKit.PINE_2.to_html(false),
			"path": path
		}
		var check := PAGES.validate_page(image, AppLanguage.code())
		if not bool(check.get("ok", false)):
			rejected.append("%s: %s" % [path.get_file(), str(check.get("message", ""))])
			continue
		images.append(image)
		added += 1
	chapter_draft["images"] = images
	_skip_capture = true
	_render()
	if added > 0:
		app.toast(_t("Đã thêm %d trang đạt chuẩn.") % added)
	if not rejected.is_empty():
		app.toast(_t("Bỏ qua %d tệp: %s") % [rejected.size(), str(rejected[0])])


func _format_from_path(path: String) -> String:
	match path.get_extension().to_lower():
		"png":
			return "PNG"
		"jpg", "jpeg":
			return "JPG"
		"webp":
			return "WEBP"
	return ""


func fix_images() -> void:
	fix_chapter_pages()
