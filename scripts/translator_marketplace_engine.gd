class_name TranslatorMarketplaceEngine
extends RefCounted

# Phép tính thuần cho Trung tâm Dịch giả: khớp cặp ngôn ngữ trên chứng chỉ,
# kiểm tra cọc 200 INK, khóa 1 dịch giả / 1 ngôn ngữ / 1 tác phẩm và nhãn
# trạng thái hàng chờ 30 ngày. Không đọc, không ghi bản lưu.

const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const CERT = preload("res://scripts/certified_languages.gd")

const STAKE_INK := 200.0
const WAITLIST_DAYS := 30
const WAITLIST_SECONDS := 30 * 24 * 60 * 60
const REVIEW_DAYS := 3

const LANGUAGE_NAMES := {
	"vi": "Việt", "en": "Anh", "zh": "Trung", "ja": "Nhật",
	"ko": "Hàn", "fr": "Pháp", "es": "Tây Ban Nha", "th": "Thái",
	"de": "Đức", "pt": "Bồ Đào Nha", "ru": "Nga", "id": "Indonesia"
}

const STATUS_REVIEWING := "Đang đánh giá"
const STATUS_WAITING_AUTHOR := "Chờ tác giả duyệt"
const STATUS_ACCEPTED := "Được nhận · Đã dùng 200 INK"
const STATUS_WAITLISTED := "Trong hàng chờ"
const STATUS_EXPIRED := "Hết 30 ngày · đã hoàn 200 INK"
const STATUS_REJECTED := "Bị từ chối · đã hoàn 200 INK"
const SELF_TRANSLATION_MESSAGE := "Không thể đăng ký làm dịch giả cho chính bộ truyện của mình."


static func normalize_code(code: String) -> String:
	return CERT.normalize_language(code)


## Khóa song ngữ không phân biệt chiều: VI–EN và EN–VI cùng một khóa.
static func pair_key(first: String, second: String) -> String:
	var a := normalize_code(first)
	var b := normalize_code(second)
	if a.is_empty() or b.is_empty() or a == b:
		return ""
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


static func pair_key_from_label(pair: String) -> String:
	var parts := pair.strip_edges().to_lower().replace("\u2013", "-").split("-", false)
	if parts.size() < 2:
		parts = pair.strip_edges().to_lower().split("|", false)
	if parts.size() < 2:
		return ""
	return pair_key(str(parts[0]), str(parts[1]))


static func oriented_pair_key(first: String, second: String) -> String:
	var a := normalize_code(first)
	var b := normalize_code(second)
	if a.is_empty() or b.is_empty() or a == b:
		return ""
	return "%s|%s" % [a, b]


## Khóa chiều dịch "nguồn|đích". Nhận "en->vi", "en → vi", "en|vi" và dạng cũ
# "xx-vi" (chứng chỉ cũ cấp cho ngôn ngữ xx, tức chiều vi->xx). Chỉ một chiều.
static func oriented_pair_key_from_label(pair: String) -> String:
	var text := pair.strip_edges().to_lower().replace("\u2192", "->").replace("\u2013", "-").replace("\u2014", "-")
	if text.contains("->"):
		var arrow := text.split("->", false)
		if arrow.size() >= 2:
			return oriented_pair_key(str(arrow[0]).strip_edges(), str(arrow[1]).strip_edges())
	var parts := text.replace("|", "-").split("-", false)
	if parts.size() < 2:
		var single := normalize_code(text)
		if single.is_empty():
			return ""
		return oriented_pair_key("en", single)
	var first := normalize_code(str(parts[0]).strip_edges())
	var second := normalize_code(str(parts[1]).strip_edges())
	if first.is_empty() or second.is_empty() or first == second:
		return ""
	if second == "vi" and first != "vi":
		return oriented_pair_key("vi", first)
	return oriented_pair_key(first, second)


static func cert_direction_label(pair: String) -> String:
	var key := oriented_pair_key_from_label(pair)
	var parts := key.split("|", false)
	if parts.size() < 2:
		return str(pair).strip_edges().to_upper()
	return "%s→%s" % [str(parts[0]).to_upper(), str(parts[1]).to_upper()]


static func job_source(job: Dictionary) -> String:
	var source := str(job.get("source_language", "")).strip_edges()
	if source.is_empty():
		source = "vi"
	return normalize_code(source)


static func job_target(job: Dictionary) -> String:
	var target := str(job.get("target_language", "")).strip_edges()
	if target.is_empty():
		target = str(job.get("code", "")).strip_edges()
	return normalize_code(target)


static func job_pair_key(job: Dictionary) -> String:
	return pair_key(job_source(job), job_target(job))


static func job_oriented_key(job: Dictionary) -> String:
	return oriented_pair_key(job_source(job), job_target(job))


static func oriented_keys(active_pairs: Array) -> Dictionary:
	var keys: Dictionary = {}
	for pair in active_pairs:
		var key := oriented_pair_key_from_label(str(pair))
		if not key.is_empty():
			keys[key] = true
	return keys


## Chứng chỉ Dịch giả gắn với ĐÚNG chiều nguồn→đích: "en->vi" chỉ nhận việc
# dịch từ tiếng Anh sang tiếng Việt, không nhận chiều ngược và không nhận
# ngôn ngữ đích khác. Không so appLanguage.
static func job_matches_oriented(job: Dictionary, active_pairs: Array) -> bool:
	return job_matches_cert(job, active_pairs)


static func language_short(code: String) -> String:
	var key := normalize_code(code)
	return str(LANGUAGE_NAMES.get(key, key.to_upper()))


static func pair_display(first: String, second: String) -> String:
	return "%s – %s" % [language_short(first), language_short(second)]


static func job_pair_display(job: Dictionary) -> String:
	return pair_display(job_source(job), job_target(job))


## Tập ngôn ngữ ĐÍCH có ít nhất một chiều ACTIVE (dùng cho bộ lọc giao diện).
static func cert_languages(active_pairs: Array) -> Dictionary:
	var languages: Dictionary = {}
	for key in oriented_keys(active_pairs).keys():
		var parts := str(key).split("|", false)
		if parts.size() >= 2:
			languages[str(parts[1])] = true
	return languages


static func job_matches_keys(job: Dictionary, keys: Dictionary) -> bool:
	var key := job_oriented_key(job)
	return not key.is_empty() and keys.has(key)


## Tin có ngôn ngữ gốc trùng ngôn ngữ đích không phải việc dịch hợp lệ.
static func job_same_language(job: Dictionary) -> bool:
	var source := job_source(job)
	var target := job_target(job)
	return not source.is_empty() and source == target


## Chứng chỉ phải khớp ĐÚNG chiều nguồn→đích; tin gốc trùng đích luôn bị khóa.
static func job_matches_cert(job: Dictionary, active_pairs: Array) -> bool:
	if job_same_language(job):
		return false
	return job_matches_keys(job, oriented_keys(active_pairs))


static func job_direction_display(job: Dictionary) -> String:
	return "%s → %s" % [language_short(job_source(job)), language_short(job_target(job))]


static func locked_reason(job: Dictionary, active_pairs: Array) -> String:
	if job_matches_cert(job, active_pairs):
		return ""
	return "Cần chứng chỉ Dịch giả ACTIVE cho đúng chiều %s" % job_direction_display(job)


static func normalize_name(value: String) -> String:
	return " ".join(value.strip_edges().to_lower().split(" ", false))


## Danh tính tác giả của tin tuyển dụng: ưu tiên mã tài khoản, giữ cả tên hiển thị
# để bản lưu cũ chỉ có trường "author" vẫn so khớp được.
static func job_author(job: Dictionary) -> Dictionary:
	var name := str(job.get("author", "")).strip_edges()
	if name.is_empty():
		name = str(job.get("creator_author", "")).strip_edges()
	var id := str(job.get("author_id", "")).strip_edges()
	if id.is_empty():
		id = str(job.get("author_account_id", "")).strip_edges()
	return {"name": name, "id": id}


static func viewer_author(viewer: Dictionary) -> Dictionary:
	var name := str(viewer.get("author", "")).strip_edges()
	if name.is_empty():
		name = str(viewer.get("author_name", "")).strip_edges()
	var id := str(viewer.get("author_id", "")).strip_edges()
	if id.is_empty():
		id = str(viewer.get("account_id", "")).strip_edges()
	return {"name": name, "id": id}


## Chặn tuyệt đối tự dịch truyện của chính mình. So khớp mã tài khoản trước,
# sau đó tới tên tác giả cho dữ liệu mẫu cũ chưa có author_id.
static func is_self_translation(job: Dictionary, viewer: Dictionary) -> bool:
	var job_owner := job_author(job)
	var viewer_owner := viewer_author(viewer)
	var job_id := str(job_owner.get("id", ""))
	var viewer_id := str(viewer_owner.get("id", ""))
	if not job_id.is_empty() and not viewer_id.is_empty() and job_id == viewer_id:
		return true
	var job_name := str(job_owner.get("name", ""))
	var viewer_name := str(viewer_owner.get("name", ""))
	if not job_name.is_empty() and not viewer_name.is_empty() and normalize_name(job_name) == normalize_name(viewer_name):
		return true
	return false


## Cổng nộp bài thử thách + cọc 200 INK. Mọi điều kiện được kiểm lại ở đây
## và một lần nữa ở tầng lưu trữ, không chỉ dựa vào giao diện.
static func validate_deposit(job: Dictionary, active_pairs: Array, available_ink: float, already_applied: bool = false, viewer: Dictionary = {}) -> Dictionary:
	if job.is_empty():
		return {"ok": false, "code": "missing_job", "message": "Không tìm thấy tin tuyển dụng."}
	if is_self_translation(job, viewer):
		return {"ok": false, "code": "self_translation", "message": SELF_TRANSLATION_MESSAGE}
	if str(job.get("status", "Đang mở")) != "Đang mở":
		return {"ok": false, "code": "job_closed", "message": "Tin tuyển dụng này không còn mở."}
	if not job_matches_cert(job, active_pairs):
		return {
			"ok": false, "code": "cert_mismatch",
			"message": "Đơn %s không khớp chứng chỉ ACTIVE cho đúng chiều %s của bạn (%s)." % [
				job_pair_display(job),
				job_direction_display(job),
				", ".join(PackedStringArray(active_pairs.map(func(p): return cert_direction_label(str(p))))) if not active_pairs.is_empty() else "chưa có chứng chỉ"
			]
		}
	if already_applied:
		return {"ok": false, "code": "already_applied", "message": "Bạn đã gửi hồ sơ cho vị trí này rồi."}
	if available_ink < STAKE_INK:
		return {"ok": false, "code": "insufficient_balance", "message": "Số dư khả dụng cần tối thiểu %s INK để đặt cọc ứng tuyển." % UiKit.token(STAKE_INK)}
	return {"ok": true, "code": "ok", "message": "Đủ điều kiện nộp bài và khóa %s INK vào ESCROW." % UiKit.token(STAKE_INK)}


static func accepted_key(story_id: String, language: String) -> String:
	return "%s|%s" % [story_id.strip_edges(), normalize_code(language)]


static func language_taken(accepted_keys: Dictionary, story_id: String, language: String) -> bool:
	return accepted_keys.has(accepted_key(story_id, language))


static func status_headline(status_key: String, days_left: int = 0, refunded: bool = true) -> String:
	match status_key:
		TYPES.SESSION_REVIEWING:
			return STATUS_REVIEWING
		TYPES.SESSION_WAITING_AUTHOR:
			return STATUS_WAITING_AUTHOR
		TYPES.SESSION_ACCEPTED:
			return STATUS_ACCEPTED
		TYPES.SESSION_WAITLISTED:
			return "%s · còn %d ngày" % [STATUS_WAITLISTED, maxi(days_left, 0)]
		TYPES.SESSION_EXPIRED:
			return STATUS_EXPIRED if refunded else "Hết 30 ngày · không giữ cọc"
		TYPES.SESSION_REJECTED:
			return STATUS_REJECTED if refunded else "Bị từ chối · không giữ cọc"
	return "Đang xử lý"


## Nội dung cảnh báo trước khi tác giả bấm Chấp nhận. Thuần dữ liệu để
# giao diện và bài kiểm thử dùng chung một nguồn chữ.
static func accept_consequences(candidate: Dictionary, other_count: int) -> Dictionary:
	var language := str(candidate.get("target_language", "en"))
	return {
		"title": "Chấp nhận %s cho ngôn ngữ %s?" % [str(candidate.get("pen_name", "ứng viên")), language_short(language)],
		"story": str(candidate.get("story_title", "Tác phẩm")),
		"lines": [
			"Ngôn ngữ %s của tác phẩm chỉ nhận duy nhất 1 dịch giả; sau bước này không thể chấp nhận thêm." % language_short(language),
			"Hồ sơ được chọn chốt trừ đúng một lần %s INK cọc đã nằm trong ESCROW từ lúc nộp bài: khoản này chi trả công hội đồng đánh giá bản ngữ, không hoàn lại và không trừ thêm ví tác giả." % UiKit.token(STAKE_INK),
			"%d hồ sơ còn lại của đúng tác phẩm và ngôn ngữ này chuyển sang hàng chờ %d ngày." % [other_count, WAITLIST_DAYS],
			"Hết %d ngày, hồ sơ trong hàng chờ tự rời danh sách và được hoàn đủ %s INK về số dư khả dụng." % [WAITLIST_DAYS, UiKit.token(STAKE_INK)],
			"Sau khi được chọn, dịch giả giữ ký quỹ 1.000 INK cho chính tác phẩm trong 365 ngày; sạch vi phạm hoàn đủ, vi phạm tịch thu và chia 20% / 80% theo cơ chế ký quỹ.",
			"Người được nhận gắn huy hiệu Dịch giả, khóa kiểm duyệt/thẩm định ngôn ngữ và tự stake vào chính tác phẩm; doanh thu mở khóa bản dịch khóa 90 ngày, tip dùng ngay."
		]
	}
