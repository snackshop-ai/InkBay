class_name MPublishStoryView
extends Control

## Màn hình Đăng Truyện Mới phân biệt định dạng NOVEL / COMIC.
## Mọi khoản ký quỹ đi qua PublishStoryState → AuthorPublishState (không phát INK).

const ENGINE = preload("res://scripts/publish_story_engine.gd")
const COMP = preload("res://scripts/mobile/publish_story_components.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")

var app: Control
var state: PublishStoryState
var draft: Dictionary = {}
var page_scroll: ScrollContainer


func build(p_app: Control) -> void:
	app = p_app
	var author := str(app.store.creator_author)
	state = PublishStoryState.new()
	state.initialize(app.store, app.wallet_state, app.author_publish, author)
	draft = ENGINE.sample_novel_draft()
	_render()


func refresh() -> void:
	_render()


func _render() -> void:
	var keep := 0
	if is_instance_valid(page_scroll):
		keep = int(page_scroll.scroll_vertical)
	for child in get_children():
		child.queue_free()
	var page: Dictionary = MobileUi.page(16, 6, 28)
	add_child(page["scroll"])
	page_scroll = page["scroll"]
	var col: VBoxContainer = page["col"]
	col.add_theme_constant_override("separation", 12)
	col.add_child(_back_row())
	col.add_child(_header_card())
	if ENGINE.format_locked(draft):
		col.add_child(COMP.published_card(app, self, draft))
	col.add_child(COMP.format_switcher(app, self, draft))
	col.add_child(COMP.identity_panel(app, self, draft))
	col.add_child(COMP.origin_panel(app, self, draft))
	if str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC:
		col.add_child(COMP.comic_panel(app, self, draft))
	else:
		col.add_child(COMP.novel_panel(app, self, draft))
	col.add_child(COMP.escrow_panel(app, self, draft))
	col.add_child(UI.rule_note("Sau khi xuất bản, định dạng bị khóa cứng. Bài test dịch nằm ở mục Đăng tin tuyển dịch giả. Tác giả có thể đi dịch truyện của tác giả khác nếu có Chứng chỉ Dịch giả ACTIVE, nhưng không bao giờ được tự làm dịch giả cho chính tác phẩm này.", "neutral"))
	app.set_sim_groups(self, COMP.simulator_groups(app, self))
	if keep > 0:
		_restore_scroll.call_deferred(keep)


func _restore_scroll(target: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(page_scroll):
		page_scroll.scroll_vertical = target


func _back_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var back := UiKit.ghost_button("‹ Studio", 10)
	back.pressed.connect(func() -> void: app.show_studio())
	row.add_child(back)
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.tracked("BẢN NHÁP CỤC BỘ", 6, UiKit.MUTED, 1))
	return row


func _header_card() -> Control:
	var card := UiKit.panel(UiKit.PINE, 16, Color("#536b5c"), 1, Vector4(15, 13, 15, 13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiKit.badge("ĐĂNG TRUYỆN MỚI", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("%s INK" % UiKit.token(float(app.wallet_state.available_leaf)), 10, UiKit.GOLD_BRIGHT, true))
	col.add_child(head)
	col.add_child(UiKit.wrap("Phát hành truyện & đặt giá", 20, UiKit.CREAM, true))
	col.add_child(UiKit.wrap("Đăng chương hoặc trang ảnh, đặt số chương miễn phí và giá mở khóa.", 8, Color(0.96, 0.92, 0.85, 0.72)))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	var author_on := bool(app.store.author_badge_active())
	flow.add_child(UiKit.badge("TÁC GIẢ: ĐANG HOẠT ĐỘNG" if author_on else "TÁC GIẢ: CHƯA BẬT", UiKit.GOLD_BRIGHT if author_on else UiKit.CREAM, Color(1, 1, 1, 0.08)))
	flow.add_child(UiKit.badge(ENGINE.format_label(str(draft.get("format", ENGINE.NOVEL))).to_upper(), UiKit.CREAM, Color(1, 1, 1, 0.08)))
	flow.add_child(UiKit.badge("KIỂM DUYỆT: ĐÃ KHÓA", UiKit.CREAM, Color(1, 1, 1, 0.08)))
	if ENGINE.format_locked(draft):
		flow.add_child(UiKit.badge("ĐÃ XUẤT BẢN", UiKit.GOLD_BRIGHT, Color(1, 1, 1, 0.08)))
	col.add_child(flow)
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 6)
	wallet_row.add_child(UiKit.label("Khả dụng %s INK · %s Pi" % [UiKit.token(float(app.wallet_state.available_leaf)), MobileUi.pi_text(float(app.wallet_state.available_leaf) / 100.0)], 8, Color(0.96, 0.92, 0.85, 0.7)))
	wallet_row.add_child(UiKit.spacer())
	wallet_row.add_child(UiKit.label("Ký quỹ %s INK · %d ngày" % [UiKit.token(ENGINE.ESCROW_INK), ENGINE.ESCROW_DAYS], 8, Color(0.96, 0.92, 0.85, 0.7)))
	col.add_child(wallet_row)
	return card

# ---------------------------------------------------------------- hành động

func set_format(format: String) -> void:
	if ENGINE.format_locked(draft):
		app.toast("Định dạng đã khóa sau khi xuất bản. Hãy tạo tác phẩm mới để đổi định dạng.")
		return
	draft = ENGINE.with_format(draft, format)
	if format == ENGINE.COMIC and (draft.get("comic_images", []) as Array).is_empty():
		var sample := ENGINE.sample_comic_draft()
		if str(draft.get("title", "")).strip_edges().is_empty():
			draft["title"] = sample["title"]
			draft["synopsis"] = sample["synopsis"]
			draft["genre"] = sample["genre"]
		draft["comic_chapter_title"] = sample["comic_chapter_title"]
		draft["comic_images"] = sample["comic_images"]
		draft["free_chapters_count"] = int(sample.get("free_chapters_count", 1))
		draft["chapter_price_ink"] = int(sample.get("chapter_price_ink", 6))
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


func set_rights_status(status: String) -> void:
	var source: Dictionary = draft.get("web2", {})
	source["rights_status"] = status
	draft["web2"] = source
	_render()


func set_free_chapters(count: int) -> void:
	if ENGINE.format_locked(draft):
		app.toast("Tác phẩm đã xuất bản; số chương miễn phí được quản lý trong Studio.")
		return
	draft["free_chapters_count"] = maxi(0, count)
	_render()
	var price := int(draft.get("chapter_price_ink", 0))
	if price <= 0:
		app.toast("Đã đặt %d chương miễn phí; toàn bộ chương miễn phí đọc." % count)
	else:
		app.toast("Đã đặt %d chương miễn phí; từ chương %d mở với %s INK." % [count, count + 1, UiKit.token(float(price))])


func set_chapter_price(ink: int) -> void:
	if ENGINE.format_locked(draft):
		app.toast("Tác phẩm đã xuất bản; giá mở chương được quản lý trong Studio.")
		return
	draft["chapter_price_ink"] = maxi(0, ink)
	_render()
	if ink <= 0:
		app.toast("Giá 0 INK: toàn bộ chương miễn phí đọc.")
	else:
		app.toast("Giá mở chương %s INK = %s Pi; chỉ áp dụng cho chương ngoài số chương miễn phí." % [UiKit.token(float(ink)), MobileUi.pi_text(float(ink) / 100.0)])

func add_sample_image() -> void:
	var images: Array = draft.get("comic_images", [])
	var stamp := int(Time.get_unix_time_from_system()) % 10000
	var payload: Dictionary = (ENGINE.sample_comic_pages()[0] as Dictionary).duplicate(true)
	payload["id"] = "page-%d" % stamp
	payload["label"] = "Trang %02d" % (images.size() + 1)
	images.append(payload)
	draft["comic_images"] = images
	_render()
	app.toast("Đã thêm một trang ảnh 1080×1620 đạt chuẩn.")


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


func check_content() -> void:
	if str(draft.get("format", ENGINE.NOVEL)) == ENGINE.COMIC:
		app.toast(str(COMIC_ENGINE.validate_images(draft.get("comic_images", [])).get("message", "")))
	else:
		var check: Dictionary = ENGINE.validate_novel(draft)
		app.toast(str(check.get("message", "")) if not str(check.get("message", "")).is_empty() else "Nội dung hợp lệ.")
	_render()


func sim_sample_novel() -> void:
	draft = ENGINE.sample_novel_draft()
	_render()
	app.toast("Đã nạp mẫu Truyện chữ: chương 1 và 3 chương miễn phí, mở khóa 8 INK.")


func sim_sample_comic() -> void:
	draft = ENGINE.sample_comic_draft()
	_render()
	app.toast("Đã nạp mẫu Truyện tranh: 12 trang ảnh chuẩn, 1 chương miễn phí, mở khóa 6 INK.")


func sim_valid_web2() -> void:
	draft["origin"] = ENGINE.WEB2
	draft["web2"] = {
		"platform": "Wattpad",
		"url": "https://www.wattpad.com/story/948271-nguoi-giu-den-bien",
		"original_author": "Lam Vũ",
		"rights_status": str(PUBLISH_TYPES.WEB2_RIGHTS_STATUSES[0]),
		"transparency_note": "Chỉ đăng lại chương 1–12; chương sau cập nhật theo lịch tác giả gốc."
	}
	_render()
	app.toast("Đã khai báo Nguồn Web2 hợp lệ và hiển thị công khai cho độc giả.")


func sim_bad_web2() -> void:
	draft["origin"] = ENGINE.WEB2
	draft["web2"] = {
		"platform": "Wattpad",
		"url": "",
		"original_author": "Lam Vũ",
		"rights_status": str(PUBLISH_TYPES.WEB2_RIGHTS_STATUSES[1]),
		"transparency_note": ""
	}
	_render()
	app.toast("Nguồn Web2 thiếu link gốc: xuất bản bị chặn cho tới khi khai báo đủ.")


func sim_deposit() -> void:
	var res: Dictionary = app.wallet_state.deposit_from_pi(5.0)
	app.toast(str(res.get("message", "Đã nạp 5 Pi = 500 INK.")))
	app.refresh_wallet()
	_render()


func sim_publish() -> void:
	draft["rights_confirmed"] = true
	publish_now()


func publish_now() -> void:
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
	draft = ENGINE.sample_novel_draft()
	_render()
	app.toast("Đã đặt lại bản nháp mẫu. Định dạng mở khóa cho tác phẩm mới.")