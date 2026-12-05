class_name PublishStoryEngine
extends RefCounted

## Hàm thuần cho form Đăng Truyện Mới phân biệt định dạng NOVEL / COMIC.
## Không đọc/ghi state, không tạo INK: mọi khoản cọc do AuthorPublishState khóa thật.

const PUBLISH_TYPES = preload("res://scripts/author_publish_types.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")

const NOVEL := "NOVEL"
const COMIC := "COMIC"
const ORIGINAL := "ORIGINAL_CREATION"
const WEB2 := "WEB2_SOURCE"

const ESCROW_INK := 1000.0
const ESCROW_DAYS := 90
const MIN_CHAPTER_CHARS := 80
const MIN_COMIC_IMAGES := 10

const GENRES := [
	"Tiên Hiệp / Huyền Huyễn",
	"Ngôn Tình / Lãng Mạn",
	"Hành Động / Phiêu Lưu",
	"Đô Thị / Đời Thường",
	"Trinh Thám / Kinh Dị",
	"Khoa Huyễn / Hệ Thống",
	"Lịch Sử / Kiếm Hiệp",
	"Hài Hước / Đời Vui"
]

const ECONOMY_NOTE := "Kinh tế khép kín 100 INK = 1 Pi · xuất bản chỉ khóa cọc, không phát sinh INK thưởng."


static func format_label(format: String) -> String:
	return "Truyện chữ" if format == NOVEL else "Truyện tranh"


static func format_tag(format: String) -> String:
	return "NOVEL" if format == NOVEL else "COMIC"


static func origin_label(origin: String) -> String:
	return str(PUBLISH_TYPES.ORIGIN_LABELS.get(PUBLISH_TYPES.normalize_origin(origin), "Tự sáng tác"))


static func genre_ok(genre: String) -> bool:
	return GENRES.has(genre.strip_edges())


## Ngôn ngữ gốc của tác phẩm (độc lập hoàn toàn với ngôn ngữ giao diện và
## ngôn ngữ chứng chỉ dịch giả). Mặc định tiếng Việt như dữ liệu cũ.
static func source_language(draft: Dictionary) -> String:
	var code := str(draft.get("source_language", "vi")).strip_edges().to_lower()
	return code if not code.is_empty() else "vi"


static func empty_draft(format: String = NOVEL) -> Dictionary:
	var safe_format := format if format == COMIC else NOVEL
	return {
		"format": safe_format,
		"title": "",
		"synopsis": "",
		"genre": GENRES[0],
		"source_language": "vi",
		"cover_preset_id": "harbor",
		"cover_url": "",
		"origin": ORIGINAL,
		"web2": {
			"platform": "",
			"url": "",
			"original_author": "",
			"rights_status": str(PUBLISH_TYPES.WEB2_RIGHTS_STATUSES[1]),
			"transparency_note": ""
		},
		"web2_code": "",
		"chapter_title": "Chương 1: Mở đầu",
		"chapter_body": "",
		"free_chapters_count": 1 if safe_format == COMIC else 3,
		"free_chapters_input": "1" if safe_format == COMIC else "3",
		"chapter_price_ink": 6 if safe_format == COMIC else 8,
		"chapter_price_input": "6" if safe_format == COMIC else "8",
		"comic_chapter_title": "Chương 1: Mở đầu",
		"comic_images": [],
		"rights_confirmed": false,
		"published": {}
	}


static func with_format(draft: Dictionary, format: String) -> Dictionary:
	var next := draft.duplicate(true)
	if not bool(next.get("published", {}).is_empty()):
		return next
	var safe_format := format if format == COMIC else NOVEL
	if str(next.get("format", NOVEL)) != safe_format:
		next["format"] = safe_format
		next["free_chapters_count"] = 1 if safe_format == COMIC else 3
		next["free_chapters_input"] = "1" if safe_format == COMIC else "3"
		next["chapter_price_ink"] = 6 if safe_format == COMIC else 8
		next["chapter_price_input"] = "6" if safe_format == COMIC else "8"
	return next


static func format_locked(draft: Dictionary) -> bool:
	var published: Variant = draft.get("published", {})
	return typeof(published) == TYPE_DICTIONARY and not (published as Dictionary).is_empty()


## Dựng bản nháp chỉnh sửa từ một bộ truyện đã xuất bản. Định dạng khóa vĩnh viễn,
## ký quỹ chỉ đọc (không đặt cọc lại) và giữ nguyên ngôn ngữ gốc của tác phẩm.
static func draft_from_story(story: Dictionary, escrow: Dictionary = {}, pages: Array = [], chapter_title: String = "") -> Dictionary:
	var is_comic := str(story.get("format", "")) == COMIC or bool(story.get("is_comic", false))
	var format := COMIC if is_comic else NOVEL
	var draft := empty_draft(format)
	draft["title"] = str(story.get("title", ""))
	draft["synopsis"] = str(story.get("synopsis", ""))
	var genre := str(story.get("primary_genre", story.get("genre", GENRES[0])))
	draft["genre"] = genre if genre_ok(genre) else GENRES[0]
	# source_language is the persisted edit field used throughout the app; prefer
	# it when legacy records also carry original_language so author edits survive reload.
	var source_language := str(story.get("source_language", "")).strip_edges().to_lower()
	if source_language.is_empty():
		source_language = str(story.get("original_language", "vi")).strip_edges().to_lower()
	draft["source_language"] = source_language if not source_language.is_empty() else "vi"
	draft["cover_preset_id"] = str(story.get("cover_preset_id", "harbor"))
	draft["cover_url"] = str(story.get("cover_url", ""))
	var origin := PUBLISH_TYPES.normalize_origin(story.get("origin", ORIGINAL))
	draft["origin"] = origin
	if origin == WEB2:
		var raw_source: Variant = story.get("web2_source", {})
		if typeof(raw_source) == TYPE_DICTIONARY:
			draft["web2"] = (raw_source as Dictionary).duplicate(true)
		draft["web2_code"] = str(story.get("web2_code", ""))
	var free_default := 1 if is_comic else 3
	draft["free_chapters_count"] = maxi(0, int(story.get("free_chapters_count", story.get("free_count", free_default))))
	draft["free_chapters_input"] = str(draft["free_chapters_count"])
	draft["chapter_price_ink"] = maxi(0, int(roundf(float(story.get("default_chapter_price_leaf", story.get("price", 0))))))
	draft["chapter_price_input"] = str(draft["chapter_price_ink"])
	draft["comic_chapter_title"] = chapter_title if not chapter_title.is_empty() else "Chương 1"
	draft["comic_images"] = pages.duplicate(true)
	draft["published"] = {
		"story_id": str(story.get("id", "")),
		"title": str(story.get("title", "")),
		"format": format,
		"genre": genre,
		"escrow": {
			"deposit_ink": float(escrow.get("deposit_ink", ESCROW_INK)),
			"status": str(escrow.get("status", "")),
			"refund_label": AuthorPublishEngine.refund_date_label(escrow, int(Time.get_unix_time_from_system())) if not escrow.is_empty() else ""
		},
		"free_chapters_count": int(draft["free_chapters_count"]),
		"chapter_price_ink": float(draft["chapter_price_ink"])
	}
	return draft


## Kiểm tra khi LƯU CHỈNH SỬA: không đòi ký quỹ lại, không kèm bài test,
## chỉ chặn dữ liệu công khai sai và ảnh COMIC sai chuẩn kích thước.
static func validate_edit(draft: Dictionary) -> Dictionary:
	var title := str(draft.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return _fail("title", "Tên truyện cần từ 3 đến 120 ký tự.", 2)
	var synopsis := str(draft.get("synopsis", "")).strip_edges()
	if synopsis.length() < 50:
		return _fail("synopsis", "Tóm tắt cần ít nhất 50 ký tự để độc giả nắm nội dung.", 2)
	if not genre_ok(str(draft.get("genre", ""))):
		return _fail("genre", "Hãy chọn thể loại chính trong 8 thể loại chuẩn.", 2)
	var pricing := validate_chapter_pricing(draft)
	if not bool(pricing.get("ok", false)):
		return pricing
	if str(draft.get("format", NOVEL)) == COMIC:
		var images: Array = draft.get("comic_images", [])
		if not images.is_empty():
			var spec := COMIC_ENGINE.validate_images(images)
			if not bool(spec.get("ok", false)):
				return _fail("image_spec", str(spec.get("message", "Có ảnh không đạt chuẩn.")), 4, {"failed": int(spec.get("failed_count", 0))})
	return {"ok": true, "code": "ok", "step": 4, "message": ""}


static func _origin_source(draft: Dictionary) -> Dictionary:
	var raw: Variant = draft.get("web2", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return (raw as Dictionary).duplicate(true)


static func validate_common(draft: Dictionary, available_ink: float, already_funded: bool = false) -> Dictionary:
	if format_locked(draft):
		return _fail("format_locked", "Tác phẩm đã xuất bản; định dạng đã bị khóa và không thể đổi.", 1)
	var title := str(draft.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return _fail("title", "Tên truyện cần từ 3 đến 120 ký tự.", 2)
	var synopsis := str(draft.get("synopsis", "")).strip_edges()
	if synopsis.length() < 50:
		return _fail("synopsis", "Tóm tắt cần ít nhất 50 ký tự để độc giả nắm nội dung.", 2)
	if not genre_ok(str(draft.get("genre", ""))):
		return _fail("genre", "Hãy chọn thể loại chính trong 8 thể loại chuẩn.", 2)
	var origin := PUBLISH_TYPES.normalize_origin(draft.get("origin", ORIGINAL))
	if origin == WEB2:
		var source_error := AuthorPublishEngine.validate_publish_source(origin, _origin_source(draft), str(draft.get("web2_code", "")))
		if not source_error.is_empty():
			return _fail("web2_source", source_error, 2)
	if not bool(draft.get("rights_confirmed", false)):
		return _fail("rights", "Cần xác nhận quyền đăng và quy tắc nguồn gốc trước khi xuất bản.", 4)
	if not already_funded and available_ink + 0.000001 < ESCROW_INK:
		var shortfall := ESCROW_INK - available_ink
		return _fail("insufficient_balance", "Cần đủ %s INK ký quỹ %d ngày. Thiếu %s INK." % [UiKit.token(ESCROW_INK), ESCROW_DAYS, UiKit.token(shortfall)], 4)
	return {"ok": true, "code": "ok", "step": 4, "message": ""}


static func validate_chapter_pricing(draft: Dictionary) -> Dictionary:
	var free_count := int(draft.get("free_chapters_count", 0))
	if free_count < 0:
		return _fail("free_chapters", "Số chương miễn phí không thể âm.", 4)
	if free_count > 10000:
		return _fail("free_chapters", "Số chương miễn phí tối đa 10.000 chương.", 4)
	var price := float(draft.get("chapter_price_ink", 0.0))
	if price < 0.0:
		return _fail("chapter_price", "Giá mở chương không thể âm.", 4)
	if price > 100000.0:
		return _fail("chapter_price", "Giá mở chương tối đa 100.000 INK mỗi chương.", 4)
	return {"ok": true, "code": "ok", "step": 4, "message": ""}


static func validate_novel(draft: Dictionary) -> Dictionary:
	var chapter_title := str(draft.get("chapter_title", "")).strip_edges()
	if chapter_title.length() < 3:
		return _fail("chapter_title", "Tiêu đề chương đầu cần ít nhất 3 ký tự.", 3)
	var body := str(draft.get("chapter_body", "")).strip_edges()
	if body.length() < MIN_CHAPTER_CHARS:
		return _fail("chapter_body", "Nội dung chương đầu cần ít nhất %d ký tự; hiện có %d." % [MIN_CHAPTER_CHARS, body.length()], 3)
	return {"ok": true, "code": "ok", "step": 3, "message": "Chương đầu hợp lệ."}


static func validate_comic(draft: Dictionary) -> Dictionary:
	var images: Array = draft.get("comic_images", [])
	if images.size() < MIN_COMIC_IMAGES:
		return _fail("comic_images", "Nội dung chương đầu cần tối thiểu %d ảnh; hiện có %d." % [MIN_COMIC_IMAGES, images.size()], 3)
	var spec := COMIC_ENGINE.validate_images(images)
	if not bool(spec.get("ok", false)):
		return _fail("image_spec", str(spec.get("message", "Có ảnh không đạt chuẩn.")), 3, {"failed": int(spec.get("failed_count", 0)), "passed": int(spec.get("passed_count", 0))})
	return {"ok": true, "code": "ok", "step": 3, "message": "Toàn bộ %d trang ảnh đạt chuẩn kích thước." % images.size(), "count": images.size()}

static func validate(draft: Dictionary, available_ink: float, already_funded: bool = false) -> Dictionary:
	var common := validate_common(draft, available_ink, already_funded)
	if not bool(common.get("ok", false)):
		return common
	var pricing := validate_chapter_pricing(draft)
	if not bool(pricing.get("ok", false)):
		return pricing
	if str(draft.get("format", NOVEL)) == COMIC:
		return validate_comic(draft)
	return validate_novel(draft)


static func _fail(code: String, message: String, step: int, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "code": code, "step": step, "message": message}
	for key in extra.keys():
		out[key] = extra[key]
	return out



static func word_count(text: String) -> int:
	return text.strip_edges().split(" ", false).size()


static func image_rows(draft: Dictionary) -> Array:
	return COMIC_ENGINE.validate_images(draft.get("comic_images", [])).get("rows", [])


static func image_check(draft: Dictionary) -> Dictionary:
	return COMIC_ENGINE.validate_images(draft.get("comic_images", []))



static func escrow_preview(available_ink: float, now: int = 0) -> Dictionary:
	var stamp := now if now > 0 else int(Time.get_unix_time_from_system())
	var due := stamp + ESCROW_DAYS * 86400
	return {
		"available_ink": snappedf(available_ink, 0.01),
		"deposit_ink": ESCROW_INK,
		"deposit_pi": ESCROW_INK / 100.0,
		"after_ink": snappedf(maxf(0.0, available_ink - ESCROW_INK), 0.01),
		"shortfall_ink": snappedf(maxf(0.0, ESCROW_INK - available_ink), 0.01),
		"due_at": due,
		"due_label": AuthorPublishEngine.date_label(due),
		"days": ESCROW_DAYS
	}


static func novel_payload(draft: Dictionary, author: String) -> Dictionary:
	var origin := PUBLISH_TYPES.normalize_origin(draft.get("origin", ORIGINAL))
	var source: Dictionary = _origin_source(draft) if origin == WEB2 else {}
	return {
		"title": str(draft.get("title", "")).strip_edges(),
		"synopsis": str(draft.get("synopsis", "")).strip_edges(),
		"primary_genre": str(draft.get("genre", GENRES[0])),
		"secondary_genres": [],
		"tags": [str(draft.get("genre", GENRES[0]))],
		"source_language": source_language(draft),
		"author_pen_name": author,
		"cover_preset_id": str(draft.get("cover_preset_id", "harbor")),
		"cover_url": str(draft.get("cover_url", "")).strip_edges(),
		"format": NOVEL,
		"is_comic": false,
		"free_chapters_count": int(draft.get("free_chapters_count", 3)),
		"default_chapter_price_leaf": float(draft.get("chapter_price_ink", 8.0)),
		"price": int(draft.get("chapter_price_ink", 8.0)),
		"rights_confirmed": true,
		"origin": origin,
		"web2_source": source,
		"web2_code": str(draft.get("web2_code", "")).strip_edges().to_upper()
	}


static func comic_record(story_id: String, draft: Dictionary, author: String, author_id: String) -> Dictionary:
	var origin := PUBLISH_TYPES.normalize_origin(draft.get("origin", ORIGINAL))
	var source: Dictionary = _origin_source(draft) if origin == WEB2 else {}
	var genre := str(draft.get("genre", GENRES[0]))
	var title := str(draft.get("title", "")).strip_edges()
	var free_count := maxi(0, int(draft.get("free_chapters_count", 1)))
	var price := maxi(0, int(draft.get("chapter_price_ink", 6)))
	return {
		"id": story_id,
		"slug": "%s-%s" % [slugify(title), story_id],
		"title": title,
		"author": author,
		"author_id": author_id,
		"author_pen_name": author,
		"source_language": source_language(draft),
		"format": COMIC,
		"is_comic": true,
		"origin": origin,
		"web2_source": source,
		"web2_code": str(draft.get("web2_code", "")).strip_edges().to_upper(),
		"genre": genre,
		"primary_genre": genre,
		"secondary_genres": [],
		"status": "Đang ra",
		"rating": 0.0,
		"reads": 0,
		"price": price,
		"free_count": free_count,
		"free_chapters_count": free_count,
		"default_chapter_price_leaf": float(price),
		"cover_preset_id": str(draft.get("cover_preset_id", "harbor")),
		"cover_url": str(draft.get("cover_url", "")).strip_edges(),
		"art": "#a04e34",
		"c1": "#8a5c48",
		"c2": "#3a2a22",
		"glyph": title.substr(0, 1).to_upper(),
		"synopsis": str(draft.get("synopsis", "")).strip_edges(),
		"tags": ["Truyện tranh", genre],
		"featured": false,
		"updated": "Hôm nay",
		"rights_confirmed": true,
		"chapters": [{
			"index": 1,
			"title": str(draft.get("comic_chapter_title", "Chương 1")),
			"price": 0 if free_count >= 1 else price,
			"images": (draft.get("comic_images", []) as Array).duplicate(true)
		}]
	}


static func slugify(text: String) -> String:
	var out := text.strip_edges().to_lower()
	for pair in [["đ", "d"], ["Đ", "d"], [" ", "-"], ["/", "-"], ["--", "-"]]:
		out = out.replace(str(pair[0]), str(pair[1]))
	var kept := ""
	for i in range(out.length()):
		var ch := out.substr(i, 1)
		if ch.is_valid_identifier() or ch == "-" or ch.to_int() > 0 or ch == "0":
			kept += ch
	if kept.length() > 48:
		kept = kept.substr(0, 48)
	return kept if not kept.is_empty() else "tac-pham"


static func price_label(price_ink: float) -> String:
	if price_ink <= 0.0:
		return "Miễn phí"
	return "%s INK" % UiKit.token(price_ink)


static func chapter_pricing_label(draft: Dictionary) -> String:
	var free_count := maxi(0, int(draft.get("free_chapters_count", 0)))
	var price := maxf(0.0, float(draft.get("chapter_price_ink", 0.0)))
	return "%d chương miễn phí · mở khóa %s" % [free_count, price_label(price)]


static func cover_label(draft: Dictionary) -> String:
	if not str(draft.get("cover_url", "")).strip_edges().is_empty():
		return "Ảnh tải lên"
	var preset: Dictionary = AuthorStoriesData.cover_preset(str(draft.get("cover_preset_id", "harbor")))
	return "Bìa mẫu · %s" % str(preset.get("label", "Bến sương"))


const COVER_RATIO_W := 2
const COVER_RATIO_H := 3
const COVER_MIN_WIDTH := 400
const COVER_MIN_HEIGHT := 600
const COVER_RATIO_TOLERANCE := 0.006


static func cover_ratio(width: float, height: float) -> float:
	if height <= 0.0:
		return 0.0
	return width / height


static func cover_ratio_ok(width: float, height: float) -> bool:
	return absf(cover_ratio(width, height) - float(COVER_RATIO_W) / float(COVER_RATIO_H)) <= COVER_RATIO_TOLERANCE


static func cover_ratio_label(width: float, height: float) -> String:
	if width <= 0.0 or height <= 0.0:
		return "?"
	if cover_ratio_ok(width, height):
		return "2:3"
	var ratio := cover_ratio(width, height)
	if absf(ratio - 1.0) <= 0.02:
		return "1:1"
	var divisor := _gcd(int(round(width)), int(round(height)))
	if divisor > 0 and int(round(width)) / divisor <= 24 and int(round(height)) / divisor <= 24:
		return "%d:%d" % [int(round(width)) / divisor, int(round(height)) / divisor]
	return "%.2f:1" % ratio


static func _gcd(a: int, b: int) -> int:
	var x := absi(a)
	var y := absi(b)
	while y != 0:
		var rest := x % y
		x = y
		y = rest
	return x


static func cover_check(width: float, height: float) -> Dictionary:
	if width < COVER_MIN_WIDTH or height < COVER_MIN_HEIGHT:
		return {"ok": false, "code": "cover_size", "message": "Ảnh bìa cần tối thiểu %d×%d px (chuẩn 2:3)." % [COVER_MIN_WIDTH, COVER_MIN_HEIGHT]}
	if not cover_ratio_ok(width, height):
		return {"ok": false, "code": "cover_ratio", "message": "Ảnh bìa phải đúng tỉ lệ 2:3 (ví dụ 800×1200). Ảnh này là %s · %d×%d px." % [cover_ratio_label(width, height), int(width), int(height)]}
	return {"ok": true, "code": "ok", "message": "Ảnh bìa đạt chuẩn 2:3 · %d×%d px." % [int(width), int(height)]}


const COVER_CROP_MAX_DEVIATION := 0.30


static func cover_deviation(width: float, height: float) -> float:
	var target := float(COVER_RATIO_W) / float(COVER_RATIO_H)
	if height <= 0.0:
		return 1.0
	return absf(cover_ratio(width, height) - target) / target


static func cover_resolve(width: float, height: float) -> Dictionary:
	var check := cover_check(width, height)
	var ratio_name := cover_ratio_label(width, height)
	check["ratio"] = ratio_name
	check["cropped"] = false
	if bool(check.get("ok", false)):
		check["ratio"] = "2:3"
		return check
	if str(check.get("code", "")) == "cover_size":
		return check
	if cover_deviation(width, height) > COVER_CROP_MAX_DEVIATION:
		check["message"] = "Ảnh bìa phải đúng khung dọc 2:3. Ảnh này là %s · %d×%d px, lệch quá nhiều để cắt an toàn — hãy chọn ảnh dọc (ví dụ 800×1200)." % [ratio_name, int(width), int(height)]
		return check
	return {
		"ok": true,
		"code": "cover_cropped",
		"cropped": true,
		"ratio": ratio_name,
		"message": "Ảnh %s · %d×%d px lệch tỉ lệ, đã cắt giữa về đúng chuẩn 2:3." % [ratio_name, int(width), int(height)]
	}

static func crop_to_cover_ratio(image: Image) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return image
	var target := float(COVER_RATIO_W) / float(COVER_RATIO_H)
	var current := float(width) / float(height)
	if absf(current - target) <= 0.0005:
		return image
	if current > target:
		var new_width := int(round(float(height) * target))
		var x := int((width - new_width) / 2)
		return image.get_region(Rect2i(x, 0, new_width, height))
	var new_height := int(round(float(width) / target))
	var y := int((height - new_height) / 2)
	return image.get_region(Rect2i(0, y, width, new_height))


static func summary_rows(draft: Dictionary) -> Array:
	var format := str(draft.get("format", NOVEL))
	var free_count := int(draft.get("free_chapters_count", 0))
	var free_raw := str(draft.get("free_chapters_input", str(free_count))).strip_edges()
	var free_value := "%d chương" % free_count if free_count >= 0 and free_count <= 10000 else ("Chưa nhập" if free_raw.is_empty() else "Không hợp lệ: %s" % free_raw)
	var price := float(draft.get("chapter_price_ink", 0.0))
	var price_raw := str(draft.get("chapter_price_input", str(price))).strip_edges()
	var price_value := price_label(price) if price >= 0.0 and price <= 100000.0 else ("Chưa nhập" if price_raw.is_empty() else "Không hợp lệ: %s" % price_raw)
	var rows: Array = [
		["Định dạng", format_label(format)],
		["Ảnh bìa", cover_label(draft)],
		["Chuẩn bìa", "2:3 · tối thiểu %d×%d px" % [COVER_MIN_WIDTH, COVER_MIN_HEIGHT]],
		["Thể loại", str(draft.get("genre", ""))],
		["Nguồn gốc", origin_label(str(draft.get("origin", ORIGINAL)))],
		["Ký quỹ", "%s INK · %d ngày" % [UiKit.token(ESCROW_INK), ESCROW_DAYS]],
		["Số chương miễn phí", free_value],
		["Giá mở chương", price_value]
	]
	if format == COMIC:
		var check := image_check(draft)
		rows.append(["Trang ảnh", "%d ảnh · %s" % [(draft.get("comic_images", []) as Array).size(), "đạt chuẩn" if bool(check.get("ok", false)) else "có ảnh lỗi"]])
	else:
		rows.append(["Chương đầu", str(draft.get("chapter_title", ""))])
	return rows
