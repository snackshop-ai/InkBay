class_name ComicEngine
extends RefCounted

## Hàm thuần cho phân hệ truyện tranh: chuẩn kích thước ảnh, bài test đúng 10 ảnh,
## lọc đơn theo chứng chỉ, cọc 100 INK, khóa 1 dịch giả/ngôn ngữ và hàng chờ 30 ngày.
## Không đọc/ghi state, không phát INK.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")


static func image_format(image: Dictionary) -> String:
	return str(image.get("format", "")).strip_edges().to_upper()


static func image_ratio(image: Dictionary) -> float:
	var width := maxi(1, int(image.get("width", 0)))
	var height := maxi(1, int(image.get("height", 0)))
	return float(width) / float(height)


## Kiểm tra một ảnh theo chuẩn đăng truyện. Trả về đủ cờ con để giao diện chỉ rõ lỗi.
static func validate_image(image: Dictionary, spec: Dictionary = ComicTypes.SPEC) -> Dictionary:
	var width := maxi(0, int(image.get("width", 0)))
	var height := maxi(0, int(image.get("height", 0)))
	var size_kb := maxf(0.0, float(image.get("size_kb", 0.0)))
	var format := image_format(image)
	var formats: Array = spec.get("formats", ComicTypes.SPEC_FORMATS)
	var ratio := float(width) / float(maxi(1, height))
	var ok_format := not format.is_empty() and formats.has(format)
	var ok_width := width >= int(spec.get("min_width", ComicTypes.SPEC_MIN_WIDTH))
	var ok_height := height >= int(spec.get("min_height", ComicTypes.SPEC_MIN_HEIGHT))
	var ok_size := size_kb > 0.0 and size_kb <= float(spec.get("max_kb", ComicTypes.SPEC_MAX_KB))
	var ok_ratio := ratio >= float(spec.get("ratio_min", ComicTypes.SPEC_RATIO_MIN)) and ratio <= float(spec.get("ratio_max", ComicTypes.SPEC_RATIO_MAX))
	var problems: Array = []
	if not ok_width:
		problems.append("rộng %dpx dưới mức tối thiểu %dpx (khuyến nghị %dpx)" % [width, int(spec.get("min_width", 800)), int(spec.get("target_width", 1080))])
	if not ok_height:
		problems.append("cao %dpx dưới mức tối thiểu %dpx" % [height, int(spec.get("min_height", 1000))])
	if not ok_ratio:
		problems.append("tỷ lệ rộng/cao %.2f ngoài khoảng %.2f–%.2f" % [ratio, float(spec.get("ratio_min", 0.4)), float(spec.get("ratio_max", 1.6))])
	if not ok_format:
		problems.append("định dạng %s không nằm trong %s" % [format if not format.is_empty() else "trống", " / ".join(PackedStringArray(formats))])
	if not ok_size:
		if size_kb <= 0.0:
			problems.append("chưa có dung lượng ảnh")
		else:
			problems.append("dung lượng %s KB vượt tối đa %s KB" % [UiKit.token(size_kb), UiKit.token(float(spec.get("max_kb", 4096.0)))])
	var ok := problems.is_empty()
	var label := str(image.get("label", image.get("id", "Ảnh")))
	return {
		"ok": ok,
		"id": str(image.get("id", "")),
		"label": label,
		"width": width,
		"height": height,
		"size_kb": size_kb,
		"format": format,
		"ratio": ratio,
		"ok_format": ok_format,
		"ok_width": ok_width,
		"ok_height": ok_height,
		"ok_size": ok_size,
		"ok_ratio": ok_ratio,
		"problems": problems,
		"message": "" if ok else "%s (%d×%d · %s) không đạt: %s." % [label, width, height, format if not format.is_empty() else "không rõ định dạng", "; ".join(PackedStringArray(problems))],
		"summary": "%d×%d · %s KB · %s" % [width, height, UiKit.token(size_kb), format]
	}


static func validate_images(images: Array, spec: Dictionary = ComicTypes.SPEC) -> Dictionary:
	var rows: Array = []
	var failed: Array = []
	for image in images:
		if typeof(image) != TYPE_DICTIONARY:
			continue
		var row := validate_image(image, spec)
		rows.append(row)
		if not bool(row.get("ok", false)):
			failed.append(row)
	var ok := not rows.is_empty() and failed.is_empty()
	var message := ""
	if rows.is_empty():
		message = "Chưa có ảnh nào để kiểm tra. Cần ít nhất một ảnh đạt chuẩn."
	elif not ok:
		message = str((failed[0] as Dictionary).get("message", "Có ảnh không đạt chuẩn kích thước."))
		if failed.size() > 1:
			message += " Còn %d ảnh khác chưa đạt." % (failed.size() - 1)
	return {
		"ok": ok,
		"rows": rows,
		"failed": failed,
		"passed_count": rows.size() - failed.size(),
		"failed_count": failed.size(),
		"message": message,
		"label": "Đạt chuẩn kích thước" if ok else "Không đạt chuẩn kích thước"
	}


static func chapter_images(comic: Dictionary, chapter_index: int) -> Array:
	for chapter in comic.get("chapters", []):
		if int(chapter.get("index", 0)) == chapter_index:
			return chapter.get("images", [])
	return []


static func chapter(comic: Dictionary, chapter_index: int) -> Dictionary:
	for item in comic.get("chapters", []):
		if int(item.get("index", 0)) == chapter_index:
			return item
	return {}


static func dedupe_ids(ids: Array) -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for raw in ids:
		var id := str(raw).strip_edges()
		if id.is_empty() or seen.has(id):
			continue
		seen[id] = true
		out.append(id)
	return out


## Bài test phải đúng 10 ảnh, không trùng, và mọi ảnh phải thuộc chương đã chọn.
static func validate_test_selection(images: Array, ids: Array) -> Dictionary:
	var clean := dedupe_ids(ids)
	var known: Dictionary = {}
	for image in images:
		known[str(image.get("id", ""))] = true
	var missing: Array = []
	for id in clean:
		if not known.has(id):
			missing.append(id)
	var count := clean.size()
	var ok := count == ComicTypes.TEST_IMAGE_COUNT and missing.is_empty()
	var message := ""
	if count < ComicTypes.TEST_IMAGE_COUNT:
		message = "Cần chọn đúng %d ảnh làm bài test; hiện có %d/%d ảnh. Còn thiếu %d ảnh." % [ComicTypes.TEST_IMAGE_COUNT, count, ComicTypes.TEST_IMAGE_COUNT, ComicTypes.TEST_IMAGE_COUNT - count]
	elif count > ComicTypes.TEST_IMAGE_COUNT:
		message = "Chỉ được chọn đúng %d ảnh; đang chọn %d ảnh. Hãy bỏ %d ảnh." % [ComicTypes.TEST_IMAGE_COUNT, count, count - ComicTypes.TEST_IMAGE_COUNT]
	elif not missing.is_empty():
		message = "Có %d ảnh không thuộc chương đã chọn." % missing.size()
	else:
		message = "Đã chọn đúng %d/%d ảnh của chương làm bài test dịch." % [count, ComicTypes.TEST_IMAGE_COUNT]
	return {
		"ok": ok,
		"count": count,
		"ids": clean,
		"missing_from_chapter": missing,
		"message": message,
		"progress_label": "%d/%d" % [count, ComicTypes.TEST_IMAGE_COUNT]
	}


static func toggle_selection(ids: Array, image_id: String) -> Array:
	var out := dedupe_ids(ids)
	var id := image_id.strip_edges()
	if id.is_empty():
		return out
	if out.has(id):
		out.erase(id)
		return out
	if out.size() >= ComicTypes.TEST_IMAGE_COUNT:
		return out
	out.append(id)
	return out


static func validate_publish(draft: Dictionary, available_ink: float, already_funded: bool = false) -> Dictionary:
	var title := str(draft.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return {"ok": false, "code": "title", "message": "Tên truyện tranh cần từ 3 đến 120 ký tự."}
	var synopsis := str(draft.get("synopsis", "")).strip_edges()
	if synopsis.length() < 40:
		return {"ok": false, "code": "synopsis", "message": "Tóm tắt truyện tranh cần ít nhất 40 ký tự để độc giả nắm nội dung."}
	if not bool(draft.get("rights_confirmed", false)):
		return {"ok": false, "code": "rights", "message": "Cần xác nhận quyền đăng và quy tắc nguồn gốc trước khi xuất bản."}
	var images: Array = draft.get("chapter_images", [])
	var spec := validate_images(images)
	if not bool(spec.get("ok", false)):
		return {"ok": false, "code": "image_spec", "message": str(spec.get("message", "Ảnh chưa đạt chuẩn kích thước."))}
	var source_error := AuthorPublishEngine.validate_publish_source(
		str(draft.get("origin", AuthorPublishTypes.ORIGINAL_CREATION)),
		draft.get("web2_source", {})
	)
	if not source_error.is_empty():
		return {"ok": false, "code": "web2_source", "message": source_error}
	if not already_funded and available_ink + 0.000001 < ComicTypes.STORY_DEPOSIT_INK:
		var shortfall := ComicTypes.STORY_DEPOSIT_INK - available_ink
		return {
			"ok": false, "code": "insufficient_balance",
			"message": "Cần đủ %s INK ký quỹ %d ngày. Thiếu %s INK." % [
				UiKit.token(ComicTypes.STORY_DEPOSIT_INK), ComicTypes.STORY_DEPOSIT_DAYS, UiKit.token(shortfall)
			]
		}
	return {
		"ok": true, "code": "ok",
		"message": "Ảnh đạt chuẩn. Sẵn sàng khóa %s INK ký quỹ %d ngày." % [UiKit.token(ComicTypes.STORY_DEPOSIT_INK), ComicTypes.STORY_DEPOSIT_DAYS]
	}


static func make_post(comic: Dictionary, chapter_index: int, image_ids: Array, language: String, language_name: String, split: Dictionary = {}) -> Dictionary:
	var post := {
		"id": "cp_%s_%s" % [str(comic.get("id", "c")), MARKET.normalize_code(language)],
		"story_id": str(comic.get("id", "")),
		"story_title": str(comic.get("title", "")),
		"author": str(comic.get("author", "")),
		"author_id": str(comic.get("author_id", "")),
		"format": ComicTypes.MEDIA_COMIC,
		"source_language": "vi",
		"target_language": MARKET.normalize_code(language),
		"code": MARKET.normalize_code(language),
		"name": language_name,
		"chapter_index": maxi(1, chapter_index),
		"test_image_ids": image_ids.duplicate(),
		"status": "Đang mở"
	}
	# Tỷ lệ chia do tác giả đặt trong form đăng tin: nền tảng 10%, dịch giả
	# nhận đúng phần tác giả chọn, tác giả nhận 90% còn lại. Không có tỷ lệ
	# thì bài dịch chưa được phép mở khóa (lớp ví trả split_unset).
	if not split.is_empty() and split.has("translator_pct"):
		var translator_pct := clampf(snappedf(float(split.get("translator_pct", 0.0)), 1.0), 10.0, 80.0)
		post["translator_pct"] = translator_pct
		post["author_pct"] = 90.0 - translator_pct
		post["platform_pct"] = 10.0
	return post


static func job_cert_ok(post: Dictionary, active_pairs: Array) -> bool:
	return MARKET.job_matches_cert(post, active_pairs)


static func job_self_owned(post: Dictionary, viewer: Dictionary) -> bool:
	return MARKET.is_self_translation(post, viewer)


static func validate_application(post: Dictionary, active_pairs: Array, available_ink: float, viewer: Dictionary, already_applied: bool = false, accepted: bool = false) -> Dictionary:
	if post.is_empty():
		return {"ok": false, "code": "missing_job", "message": "Không tìm thấy đơn tuyển dịch truyện tranh."}
	if job_self_owned(post, viewer):
		return {"ok": false, "code": "self_translation", "message": ComicTypes.SELF_TRANSLATION_MESSAGE}
	if str(post.get("status", "Đang mở")) != "Đang mở":
		return {"ok": false, "code": "job_closed", "message": "Đơn tuyển dịch này đã đóng."}
	if accepted:
		return {"ok": false, "code": "language_taken", "message": "Ngôn ngữ này của bộ truyện tranh đã có 1 dịch giả được nhận."}
	if not job_cert_ok(post, active_pairs):
		return {"ok": false, "code": "cert_mismatch", "message": "Đơn %s không khớp chứng chỉ Dịch giả ACTIVE của bạn." % MARKET.job_pair_display(post)}
	if already_applied:
		return {"ok": false, "code": "already_applied", "message": "Bạn đã gửi bài test cho đơn này rồi."}
	if available_ink + 0.000001 < ComicTypes.APPLICANT_STAKE_INK:
		return {"ok": false, "code": "insufficient_balance", "message": "Số dư khả dụng cần tối thiểu %s INK để đặt cọc ứng tuyển." % UiKit.token(ComicTypes.APPLICANT_STAKE_INK)}
	return {"ok": true, "code": "ok", "message": "Đủ điều kiện nộp bài %d ảnh và khóa %s INK vào ESCROW." % [ComicTypes.TEST_IMAGE_COUNT, UiKit.token(ComicTypes.APPLICANT_STAKE_INK)]}


static func waitlist_days_left(application: Dictionary, now: int) -> int:
	if str(application.get("status", "")) != ComicTypes.STATUS_WAITLISTED:
		return 0
	var until := int(application.get("waitlist_until", 0))
	return maxi(0, int(ceil(float(until - now) / 86400.0)))


static func waitlist_label(application: Dictionary, now: int) -> String:
	if str(application.get("status", "")) != ComicTypes.STATUS_WAITLISTED:
		return str(application.get("status", ""))
	return "%s · còn %d ngày" % [ComicTypes.STATUS_WAITLISTED, waitlist_days_left(application, now)]


static func status_label(application: Dictionary, now: int) -> String:
	match str(application.get("status", "")):
		ComicTypes.STATUS_ACCEPTED:
			return ComicTypes.STATUS_ACCEPTED
		ComicTypes.STATUS_WAITLISTED:
			return waitlist_label(application, now)
		ComicTypes.STATUS_EXPIRED:
			if float(application.get("refunded_ink", 0.0)) > 0.0:
				return ComicTypes.STATUS_EXPIRED
			return ComicTypes.STATUS_EXPIRED_UNSTAKED
		_:
			return ComicTypes.STATUS_APPLIED


static func accept_preview(accepted_name: String, siblings: int) -> Array:
	return [
		"%s được nhận cho ngôn ngữ này và mất vĩnh viễn %s INK cọc để trả công hội đồng đánh giá." % [accepted_name, UiKit.token(ComicTypes.APPLICANT_STAKE_INK)],
		"Mỗi ngôn ngữ trên một bộ truyện tranh chỉ nhận tối đa 1 dịch giả; nút Chấp nhận của các ứng viên khác sẽ khóa.",
		"%d ứng viên còn lại chuyển vào hàng chờ %d ngày." % [siblings, ComicTypes.WAITLIST_DAYS],
		"Hết %d ngày không được gọi thay thế, hồ sơ tự xóa khỏi hàng chờ và hoàn đủ %s INK về số dư khả dụng." % [ComicTypes.WAITLIST_DAYS, UiKit.token(ComicTypes.APPLICANT_STAKE_INK)]
	]


static func violation_split() -> Dictionary:
	var reporter := ComicTypes.VIOLATION_POOL_INK * ComicTypes.REPORTER_RATIO
	var moderator := ComicTypes.VIOLATION_POOL_INK * ComicTypes.MODERATOR_RATIO
	return {
		"total_ink": ComicTypes.VIOLATION_POOL_INK,
		"reporter_ink": reporter,
		"moderator_ink": moderator,
		"reporter_label": "%s INK (20%%) + hoàn %s INK cọc tố cáo" % [UiKit.token(reporter), UiKit.token(ComicTypes.REPORT_DEPOSIT_INK)],
		"moderator_label": "%s INK (80%%) chia theo trọng số + hoàn cọc kiểm duyệt" % UiKit.token(moderator)
	}


static func ink_to_pi(ink: float) -> float:
	return ink / ComicTypes.INK_PER_PI
