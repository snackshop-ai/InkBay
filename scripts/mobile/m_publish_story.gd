class_name MPublishStoryView
extends Control

## Màn hình Đăng Truyện Mới phân biệt định dạng NOVEL / COMIC.
## Mọi khoản ký quỹ đi qua PublishStoryState → AuthorPublishState (không phát INK).

const ENGINE = preload("res://scripts/publish_story_engine.gd")
const COMP = preload("res://scripts/mobile/publish_story_components.gd")
const EDIT_SECTION = preload("res://scripts/mobile/edit_chapter_section.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")

var app: Control
var state: PublishStoryState
var draft: Dictionary = {}
var page_scroll: ScrollContainer
var pricing_summary_box: VBoxContainer
var _comic_dialog: FileDialog
var mode := "create"
var story: Dictionary = {}
var story_id := ""
var save_button: Button
var save_notice_box: VBoxContainer
var _refresh_queued := false
var summary_syncs: Array = []


func is_editing() -> bool:
	return mode == "edit"


func edit_check() -> Dictionary:
	return ENGINE.validate_edit(draft)


func save_edit() -> void:
	app.toast("Chưa mở được trình chỉnh sửa cho tác phẩm này.")


func reload_story() -> void:
	pass


func go_works() -> void:
	app.studio_section = "works"
	app.show_studio()


func build(p_app: Control) -> void:
	app = p_app
	mode = "create"
	story = {}
	story_id = ""
	var author := str(app.store.creator_author)
	state = PublishStoryState.new()
	state.initialize(app.store, app.wallet_state, app.author_publish, author)
	draft = ENGINE.empty_draft(ENGINE.NOVEL)
	_render()


func refresh() -> void:
	# Ô nhập phát focus_exited khi cây node còn đang dựng con; gọi add_child()
	# ngay lúc đó bị Godot từ chối và cả trang trắng. Dựng lại ở khung kế tiếp.
	if not is_inside_tree():
		_render()
		return
	_refresh_queued = true
	_flush_refresh.call_deferred()


func _flush_refresh() -> void:
	if not _refresh_queued:
		return
	_refresh_queued = false
	_render()


func _process(_delta: float) -> void:
	# Ô nhập có thể đổi chữ mà không phát text_changed (bộ gõ IME, dán, chèn
	# bằng API). Nhịp này chỉ so hai chuỗi nên rất nhẹ và giữ bảng xác nhận
	# luôn khớp với những gì người dùng đang thấy trong ô.
	if summary_syncs.is_empty() or not is_visible_in_tree():
		return
	_sync_summary_fields()


func _sync_summary_fields() -> void:
	for sync in summary_syncs:
		var callable := sync as Callable
		if not callable.is_null():
			callable.call()


func register_summary_sync(sync: Callable) -> void:
	summary_syncs.append(sync)


func refresh_pricing_summary() -> void:
	if is_instance_valid(pricing_summary_box):
		COMP.refresh_summary_rows(pricing_summary_box, draft)


func _render() -> void:
	pricing_summary_box = null
	summary_syncs.clear()
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 6, 28)
	var scroll: Control = page["scroll"]
	add_child(scroll)
	if scroll.get_parent() != self:
		# Cây node vẫn bận nên add_child bị từ chối: gắn lại và dựng lại nội dung
		# ở khung sau thay vì để màn hình trống.
		scroll.queue_free()
		_refresh_queued = true
		_flush_refresh.call_deferred()
		return
	page_scroll = scroll
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
	col.add_child(_header_card())
	if ENGINE.format_locked(draft) and not is_editing():
		col.add_child(COMP.published_card(app, self, draft))
	col.add_child(COMP.format_switcher(app, self, draft))
	col.add_child(COMP.identity_panel(app, self, draft))
	col.add_child(COMP.language_panel(app, self, draft))
	col.add_child(COMP.origin_panel(app, self, draft))
	if is_editing():
		col.add_child(EDIT_SECTION.build(app, self, draft))
	elif str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC:
		col.add_child(COMP.comic_panel(app, self, draft))
	else:
		col.add_child(COMP.novel_panel(app, self, draft))
	col.add_child(COMP.escrow_panel(app, self, draft))
	if is_editing():
		col.add_child(UI.rule_note("Lưu chỉnh sửa không đặt cọc lại, không kèm bài test. Định dạng NOVEL/COMIC giữ nguyên sau khi xuất bản. Bài test dịch nằm ở mục Đăng tin tuyển dịch giả.", "neutral"))
	else:
		col.add_child(UI.rule_note("Sau khi xuất bản, định dạng bị khóa cứng. Bài test dịch nằm ở mục Đăng tin tuyển dịch giả. Tác giả có thể đi dịch truyện của tác giả khác nếu có Chứng chỉ Dịch giả ACTIVE, nhưng không bao giờ được tự làm dịch giả cho chính tác phẩm này.", "neutral"))
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var back := UiKit.ghost_button("‹ Tác phẩm" if is_editing() else "‹ Studio", 10)
	back.pressed.connect(func() -> void:
		if is_editing():
			go_works()
		else:
			app.show_studio()
	)
	row.add_child(back)
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.tracked("ĐANG CHỈNH SỬA" if is_editing() else "BẢN NHÁP CỤC BỘ", 6, UiKit.MUTED, 1))
	return row


func _header_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 16, Color("#536b5c"), 1, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("CHỈNH SỬA TRUYỆN" if is_editing() else "ĐĂNG TRUYỆN MỚI", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	head.add_child(UiKit.spacer())
	col.add_child(head)
	col.add_child(UiKit.wrap("Cập nhật truyện & giá mở khóa" if is_editing() else "Phát hành truyện & đặt giá", 20, UiKit.CREAM, true))
	col.add_child(UiKit.wrap("Sửa bìa, thể loại, mô tả và giá mở chương; định dạng đã khóa." if is_editing() else "Đăng chương hoặc trang ảnh, đặt số chương miễn phí và giá mở khóa.", 8, Color(0.96, 0.92, 0.85, 0.72)))
	if ENGINE.format_locked(draft):
		var published_status := HFlowContainer.new()
		published_status.add_child(UiKit.badge("ĐÃ XUẤT BẢN", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
		col.add_child(published_status)
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 6)
	if is_editing():
		var escrow: Dictionary = app.author_publish.escrow_for(story_id) if app.author_publish != null else {}
		wallet_row.add_child(UiKit.wrap(EscrowStatusEngine.edit_headline(escrow), 8, Color(0.96, 0.92, 0.85, 0.7)))
	else:
		wallet_row.add_child(UiKit.wrap("Ký quỹ %s INK · %d ngày" % [UiKit.token(ENGINE.ESCROW_INK), ENGINE.ESCROW_DAYS], 8, Color(0.96, 0.92, 0.85, 0.7)))
	col.add_child(wallet_row)
	return card

# ---------------------------------------------------------------- hành động

func set_format(format: String) -> void:
	if ENGINE.format_locked(draft):
		app.toast("Định dạng đã khóa sau khi xuất bản. Hãy tạo tác phẩm mới để đổi định dạng.")
		return
	draft = ENGINE.with_format(draft, format)
	# with_format returns a deep copy. Rebuild controls so every input callback
	# and the escrow summary use the new active draft rather than the old one.
	_render()


func set_genre(genre: String) -> void:
	draft["genre"] = genre
	_render()


func set_cover_preset(preset_id: String) -> void:
	draft["cover_preset_id"] = preset_id
	draft["cover_url"] = ""
	_render()
	app.toast("Đã chọn bìa mẫu cho tác phẩm.")


func set_origin(origin: String) -> void:
	if ENGINE.format_locked(draft):
		app.toast("Tác phẩm đã xuất bản; nguồn gốc được giữ nguyên trong hồ sơ ký quỹ.")
		return
	draft["origin"] = PUBLISH_TYPES.normalize_origin(origin)
	_render()


func set_source_language(code: String) -> void:
	var clean := str(code).strip_edges().to_lower()
	if clean.is_empty():
		return
	draft["source_language"] = clean
	_render()
	app.toast("Đã chọn ngôn ngữ gốc của truyện.")


func set_rights_status(status: String) -> void:
	var source: Dictionary = draft.get("web2", {})
	source["rights_status"] = status
	draft["web2"] = source
	_render()


func set_free_chapters(count: int) -> void:
	if ENGINE.format_locked(draft) and not is_editing():
		app.toast("Tác phẩm đã xuất bản; số chương miễn phí được quản lý trong Studio.")
		return
	draft["free_chapters_count"] = maxi(0, count)
	draft["free_chapters_input"] = str(draft["free_chapters_count"])
	_render()
	var price := int(draft.get("chapter_price_ink", 0))
	if price <= 0:
		app.toast("Đã đặt %d chương miễn phí; toàn bộ chương miễn phí đọc." % count)
	else:
		app.toast("Đã đặt %d chương miễn phí; từ chương %d mở với %s INK." % [count, count + 1, UiKit.token(float(price))])


func set_chapter_price(ink: int) -> void:
	if ENGINE.format_locked(draft) and not is_editing():
		app.toast("Tác phẩm đã xuất bản; giá mở chương được quản lý trong Studio.")
		return
	draft["chapter_price_ink"] = maxi(0, ink)
	draft["chapter_price_input"] = str(draft["chapter_price_ink"])
	_render()
	if ink <= 0:
		app.toast("Giá 0 INK: toàn bộ chương miễn phí đọc.")
	else:
		app.toast("Giá mở chương %s INK; chỉ áp dụng cho chương ngoài số chương miễn phí." % UiKit.token(float(ink)))

func add_bad_image() -> void:
	if str(draft.get("format", ENGINE.NOVEL)) != ENGINE.COMIC:
		app.toast("Chuyển sang Truyện tranh để kiểm tra chuẩn ảnh.")
		return
	var images: Array = draft.get("comic_images", [])
	var stamp := int(Time.get_unix_time_from_system()) % 10000
	images.append({
		"id": "page-bad-%d" % stamp,
		"label": "Trang lỗi %d" % (images.size() + 1),
		"width": 640,
		"height": 960,
		"size_kb": 180.0,
		"format": "JPG",
		"tone": "#7d6448"
	})
	draft["comic_images"] = images
	_render()
	app.toast("Đã thêm ảnh 640×960: hệ thống đánh dấu sai kích thước và chặn xuất bản.")


func fix_images() -> void:
	var fixed: Array = []
	for raw in draft.get("comic_images", []):
		var image: Dictionary = (raw as Dictionary).duplicate(true)
		if not bool(COMIC_ENGINE.validate_image(image).get("ok", false)):
			image["width"] = 1080
			image["height"] = 1620
			image["size_kb"] = 2240.0
			image["format"] = "PNG"
		fixed.append(image)
	draft["comic_images"] = fixed
	_render()
	app.toast("Đã đưa toàn bộ ảnh lỗi về chuẩn 1080×1620 PNG.")


func pick_comic_images() -> void:
	if str(draft.get("format", ENGINE.NOVEL)) != ENGINE.COMIC:
		app.toast("Chuyển sang Truyện tranh để tải ảnh chương.")
		return
	if ENGINE.format_locked(draft) and not is_editing():
		app.toast("Tác phẩm đã xuất bản; ảnh chương được quản lý trong Studio.")
		return
	if is_instance_valid(_comic_dialog):
		_comic_dialog.grab_focus()
		return
	var dialog := FileDialog.new()
	dialog.title = "Tải ảnh chương truyện tranh"
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = false
	dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp", "Ảnh đúng chuẩn của ứng dụng")
	dialog.files_selected.connect(func(paths: PackedStringArray) -> void:
		dialog.queue_free()
		_import_comic_files(paths)
	)
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	_comic_dialog = dialog
	get_tree().root.add_child(dialog)
	dialog.popup_centered_ratio(0.9)


func _import_comic_files(paths: PackedStringArray) -> void:
	var images: Array = draft.get("comic_images", [])
	var added := 0
	var rejected: Array = []
	var stamp := int(Time.get_unix_time_from_system()) % 100000
	for path in paths:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			rejected.append("%s: không mở được tệp" % path.get_file())
			continue
		var size_kb := float(file.get_length()) / 1024.0
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty():
			rejected.append("%s: không đọc được ảnh" % path.get_file())
			continue
		var image := {
			"id": "page-%d-%d" % [stamp, images.size()],
			"label": "Trang %02d" % (images.size() + 1),
			"width": pixels.get_width(),
			"height": pixels.get_height(),
			"size_kb": size_kb,
			"format": _comic_format_from_path(path),
			"path": path
		}
		var check: Dictionary = COMIC_ENGINE.validate_image(image)
		if not bool(check.get("ok", false)):
			rejected.append("%s: %s" % [path.get_file(), str(check.get("message", "sai kích thước"))])
			continue
		images.append(image)
		added += 1
	draft["comic_images"] = images
	_render()
	if added == 0 and rejected.is_empty():
		return
	var parts: Array = []
	if added > 0:
		parts.append("Đã tải %d ảnh đạt chuẩn." % added)
	if not rejected.is_empty():
		parts.append("Bỏ qua %d ảnh: %s" % [rejected.size(), str(rejected[0])])
	app.toast(" ".join(PackedStringArray(parts)))


func _comic_format_from_path(path: String) -> String:
	match path.get_extension().to_lower():
		"png":
			return "PNG"
		"jpg", "jpeg":
			return "JPG"
		"webp":
			return "WEBP"
	return ""


func check_content() -> void:
	if is_editing():
		var edit_result := edit_check()
		var edit_message := str(edit_result.get("message", "")).strip_edges()
		app.toast(edit_message if not edit_message.is_empty() else "Nội dung hợp lệ.")
		_render()
		return
	if str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC:
		app.toast(str(COMIC_ENGINE.validate_images(draft.get("comic_images", [])).get("message", "")))
	else:
		var check: Dictionary = ENGINE.validate_novel(draft)
		app.toast(str(check.get("message", "")) if not str(check.get("message", "")).is_empty() else "Nội dung hợp lệ.")
	_render()


func publish_now() -> void:
	if is_editing():
		save_edit()
		return
	_sync_summary_fields()
	if ENGINE.format_locked(draft):
		app.toast("Tác phẩm này đã xuất bản; định dạng bị khóa.")
		return
	var result: Dictionary = state.publish(draft)
	if not bool(result.get("ok", false)):
		app.toast(str(result.get("message", "Không thể xuất bản.")))
		_render()
		return
	var escrow: Dictionary = result.get("escrow", {})
	var now := int(Time.get_unix_time_from_system())
	draft["published"] = {
		"story_id": str(result.get("story_id", "")),
		"title": str(draft.get("title", "")),
		"format": str(result.get("format", draft.get("format", ENGINE.NOVEL))),
		"genre": str(draft.get("genre", "")),
		"escrow": {
			"deposit_ink": float(escrow.get("deposit_ink", ENGINE.ESCROW_INK)),
			"status": str(escrow.get("status", "")),
			"refund_label": AuthorPublishEngine.refund_date_label(escrow, now)
		},
		"free_chapters_count": int(result.get("free_chapters_count", 0)),
		"chapter_price_ink": float(result.get("chapter_price_ink", 0.0)),
		"at": now
	}
	app.refresh_wallet()
	app.toast(str(result.get("message", "Đã xuất bản.")))
	_render()


func go_studio() -> void:
	app.show_studio()


func reset_draft() -> void:
	if is_editing():
		reload_story()
		app.toast("Đã nạp lại dữ liệu gốc của tác phẩm.")
		return
	draft = ENGINE.empty_draft(ENGINE.NOVEL)
	_render()
	app.toast("Đã đặt lại bản nháp trống. Định dạng mở khóa cho tác phẩm mới.")
