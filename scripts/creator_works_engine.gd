class_name CreatorWorksEngine
extends RefCounted

## Hàm thuần cho tab Tác phẩm trong Sáng tác của InkBay.
## Kinh tế khép kín 100 INK = 1 Pi: lớp này chỉ đọc, lọc và tổng hợp dữ liệu.
## Không cộng, in hay hoàn bất kỳ INK nào.

const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")
const TYPES := preload("res://scripts/explore_types.gd")
const REPORT_TYPES := preload("res://scripts/report_center_types.gd")
const PUBLISH_TYPES := preload("res://scripts/author_publish_types.gd")
const PUBLISH_ENGINE := preload("res://scripts/author_publish_engine.gd")

const INK_PER_PI := 100.0
const FILTER_ALL := "all"
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 365
const REPORT_DEPOSIT_INK := 20.0
const APPEAL_DEPOSIT_INK := 100.0

const STATUS_DRAFT := "Bản nháp"
const STATUS_ONGOING := "Đang ra"
const STATUS_DONE := "Hoàn thành"


static func default_filters() -> Dictionary:
	return {"format": FILTER_ALL, "genre": FILTER_ALL, "origin": FILTER_ALL, "query": ""}


static func genres() -> Array:
	return TYPES.GENRES.duplicate()


static func format_options() -> Array:
	return [
		{"key": FILTER_ALL, "label": "Tất cả"},
		{"key": TYPES.FORMAT_NOVEL, "label": "NOVEL"},
		{"key": TYPES.FORMAT_COMIC, "label": "COMIC"}
	]


static func origin_options() -> Array:
	return [
		{"key": FILTER_ALL, "label": "Tất cả nguồn"},
		{"key": TYPES.ORIGIN_ORIGINAL, "label": "Tự sáng tác"},
		{"key": TYPES.ORIGIN_WEB2, "label": "Nguồn Web2"}
	]


static func pi_text(ink: float) -> String:
	var value := maxf(0.0, ink) / INK_PER_PI
	if absf(value - roundf(value)) < 0.005:
		return "%d Pi" % int(roundf(value))
	return ("%.2f Pi" % value).replace(".", ",")


static func status_tone(status: String) -> String:
	if status == STATUS_DRAFT:
		return "draft"
	if status == STATUS_DONE:
		return "done"
	return "ongoing"


static func report_cases(report_center: Variant, story_id: String) -> Array:
	var out: Array = []
	if report_center == null or story_id.is_empty():
		return out
	var raw_cases: Variant = report_center.get("cases")
	if typeof(raw_cases) != TYPE_ARRAY:
		return out
	for raw in raw_cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if str(case_data.get("story_id", "")) == story_id:
			out.append(case_data)
	return out


static func locked_reporters(case_data: Dictionary) -> Array:
	var out: Array = []
	for raw in case_data.get("reporters", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw
		if bool(reporter.get("settled", false)) or bool(reporter.get("refunded", false)):
			continue
		if float(reporter.get("deposit_ink", 0.0)) <= 0.0:
			continue
		out.append(reporter)
	return out


static func refundable_report_ink(cases: Array) -> float:
	var total := 0.0
	for raw in cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		for reporter in locked_reporters(raw):
			total += float((reporter as Dictionary).get("deposit_ink", 0.0))
	return snappedf(total, 0.01)


## Chỉ vụ việc đã được kiểm duyệt xác nhận vi phạm mới được coi là "đang bị tố cáo"
## ở giao diện tác giả. Vụ còn gom (chưa đủ 5 độc giả), vụ quá hạn hoặc đã hoàn cọc
## không được hiển thị như một lời tố cáo đã được xác nhận.
static func confirmed_violation_case(cases: Array) -> Dictionary:
	for raw in cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		if REPORT_TYPES.is_confirmed_violation(case_data):
			return case_data
	return {}


static func rows(store: Variant, staking: Variant, read_stats: Variant, author: String, escrows: Array = [], report_center: Variant = null, available_ink: float = 0.0) -> Array:
	var out: Array = []
	if store == null or author.is_empty():
		return out
	var escrow_by_story := {}
	for raw in escrows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var escrow: Dictionary = raw
		escrow_by_story[str(escrow.get("story_id", ""))] = escrow
	var now := int(Time.get_unix_time_from_system())
	for raw_story in store.stories_by_author(author):
		if typeof(raw_story) != TYPE_DICTIONARY:
			continue
		var story: Dictionary = raw_story
		var entry: Dictionary = EXPLORE.build_entry(store, staking, read_stats, story)
		var story_id := str(entry.get("story_id", ""))
		var escrow: Dictionary = escrow_by_story.get(story_id, {})
		var escrow_active := false
		var escrow_short := "Chưa ký quỹ"
		var escrow_label := "Chưa ghi nhận ký quỹ 365 ngày"
		var escrow_days_left := -1
		var escrow_refund_date := ""
		if not escrow.is_empty():
			var escrow_status := str(escrow.get("status", ""))
			escrow_active = PUBLISH_TYPES.is_active(escrow_status)
			escrow_short = PUBLISH_TYPES.short_status_label(escrow_status)
			escrow_label = PUBLISH_TYPES.status_label(escrow_status)
			if escrow_active:
				escrow_days_left = PUBLISH_ENGINE.remaining_days(escrow, now)
				escrow_refund_date = PUBLISH_ENGINE.refund_date_label(escrow, now)
		var cases: Array = report_cases(report_center, story_id)
		var case_data: Dictionary = confirmed_violation_case(cases)
		var reporter_count := 0
		var refund_ink := 0.0
		var can_appeal := false
		var case_label := ""
		if not case_data.is_empty():
			reporter_count = locked_reporters(case_data).size()
			refund_ink = refundable_report_ink([case_data])
			case_label = str(report_center.status_label(case_data)) if report_center != null and report_center.has_method("status_label") else str(case_data.get("status", ""))
			if report_center != null and report_center.has_method("case_stage") and report_center.has_method("appeal_of"):
				var stage := str(report_center.case_stage(case_data))
				var appeal: Dictionary = report_center.appeal_of(case_data)
				can_appeal = stage == REPORT_TYPES.STAGE_APPEAL and str(appeal.get("state", "")) == REPORT_TYPES.APPEAL_OPEN and available_ink + 0.000001 >= APPEAL_DEPOSIT_INK
		out.append({
			"story": story,
			"story_id": story_id,
			"slug": str(entry.get("slug", "")),
			"title": str(entry.get("title", "Tác phẩm")),
			"author": str(entry.get("author", author)),
			"genre": str(entry.get("genre", TYPES.DEFAULT_GENRE)),
			"format": str(entry.get("format", TYPES.FORMAT_NOVEL)),
			"format_label": str(entry.get("format_label", TYPES.FORMAT_NOVEL)),
			"origin": str(entry.get("origin", TYPES.ORIGIN_ORIGINAL)),
			"origin_label": str(entry.get("origin_label", "Tự sáng tác")),
			"original_language": str(entry.get("original_language", TYPES.LANGUAGE_ORIGINAL)),
			"original_language_label": str(entry.get("original_language_label", "Tiếng Việt")),
			"status": str(story.get("status", STATUS_ONGOING)),
			"chapters": store.chapters_of(story_id).size() if store.has_method("chapters_of") else 0,
			"stake_ink": float(entry.get("stake_ink", 0.0)),
			"stake_pi": float(entry.get("stake_pi", 0.0)),
			"reads": int(entry.get("reads", 0)),
			"translation_count": int(entry.get("translation_count", 0)),
			"translation_text": str(entry.get("translation_text", "0 bản dịch")),
			"escrow": escrow,
			"escrow_active": escrow_active,
			"escrow_short": escrow_short,
			"escrow_label": escrow_label,
			"escrow_days_left": escrow_days_left,
			"escrow_refund_date": escrow_refund_date,
			"reported": not case_data.is_empty(),
			"case": case_data,
			"case_label": case_label,
			"reporter_count": reporter_count,
			"refund_ink": refund_ink,
			"can_appeal": can_appeal
		})
	return out


static func matches(row: Dictionary, filters: Dictionary) -> bool:
	var format_filter := str(filters.get("format", FILTER_ALL))
	if format_filter != FILTER_ALL and str(row.get("format", "")) != format_filter:
		return false
	var genre_filter := str(filters.get("genre", FILTER_ALL))
	if genre_filter != FILTER_ALL and str(row.get("genre", "")) != genre_filter:
		return false
	var origin_filter := str(filters.get("origin", FILTER_ALL))
	if origin_filter != FILTER_ALL and str(row.get("origin", "")) != origin_filter:
		return false
	var query := str(filters.get("query", "")).strip_edges().to_lower()
	if not query.is_empty():
		var haystack := "%s %s" % [str(row.get("title", "")), str(row.get("author", ""))]
		if not haystack.to_lower().contains(query):
			return false
	return true


static func visible(rows_in: Array, filters: Dictionary) -> Array:
	var out: Array = []
	for raw in rows_in:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if matches(raw, filters):
			out.append(raw)
	return out


static func summary(rows_in: Array) -> Dictionary:
	var reads := 0
	var drafts := 0
	for raw in rows_in:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		reads += int(row.get("reads", 0))
		if str(row.get("status", "")) == STATUS_DRAFT:
			drafts += 1
	return {
		"story_count": rows_in.size(),
		"draft_count": drafts,
		"total_reads": reads
	}


## Tổng INK độc giả đã trả để mở khóa chương, gộp mọi bộ truyện của tác giả
## (100 INK = 1 Pi). Store ghi nhận đúng tổng gross tại thời điểm mở khóa, kể
## cả chương gốc chia 90/10 và bản dịch chia theo tỷ lệ tác giả đặt trong tin tuyển,
## nên chỉ cần quy đổi
## sang Pi. Hàm thuần: không đọc/ghi state, không in thêm INK.
static func unlock_ink_total(gross_ink_total: float) -> Dictionary:
	var gross := snappedf(maxf(0.0, gross_ink_total), 0.01)
	return {
		"gross_ink": gross,
		"gross_pi": snappedf(gross / INK_PER_PI, 0.01)
	}


## Dữ liệu dùng cho hộp xác nhận xóa: hoàn cọc người tố cáo, ký quỹ còn khóa
## bao nhiêu ngày và các vụ việc sẽ đóng theo tác phẩm.
static func delete_preview(store: Variant, report_center: Variant, story: Dictionary, escrow: Dictionary, now: int = 0) -> Dictionary:
	var at := now if now > 0 else int(Time.get_unix_time_from_system())
	var story_id := str(story.get("id", ""))
	var cases: Array = report_cases(report_center, story_id)
	var reporter_count := 0
	var refund_ink := 0.0
	var open_cases := 0
	var appeal_ink := 0.0
	var violation_cases := 0
	var forfeit_appeal_ink := 0.0
	for raw in cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		var violation_established := false
		if report_center != null and report_center.has_method("violation_verdict_for_deletion"):
			violation_established = str(report_center.violation_verdict_for_deletion(case_data, at)) == REPORT_TYPES.VERDICT_VIOLATION
		if violation_established:
			violation_cases += 1
		reporter_count += locked_reporters(case_data).size()
		refund_ink += refundable_report_ink([case_data])
		if not REPORT_TYPES.is_resolved(case_data):
			open_cases += 1
		var appeal_raw: Variant = case_data.get("appeal", {})
		if typeof(appeal_raw) == TYPE_DICTIONARY:
			var appeal: Dictionary = appeal_raw
			if bool(appeal.get("deposit_paid", false)) and not bool(appeal.get("settled", false)):
				if violation_established:
					forfeit_appeal_ink += float(appeal.get("deposit_ink", APPEAL_DEPOSIT_INK))
				else:
					appeal_ink += float(appeal.get("deposit_ink", APPEAL_DEPOSIT_INK))
	var escrow_active := false
	var escrow_days_left := -1
	var escrow_refund_date := ""
	var escrow_ink := 0.0
	if not escrow.is_empty():
		escrow_active = PUBLISH_TYPES.is_active(str(escrow.get("status", "")))
		if escrow_active:
			escrow_ink = float(escrow.get("deposit_ink", STORY_DEPOSIT_INK))
			escrow_days_left = PUBLISH_ENGINE.remaining_days(escrow, at)
			escrow_refund_date = PUBLISH_ENGINE.refund_date_label(escrow, at)
	var chapters := 0
	if store != null and store.has_method("chapters_of"):
		chapters = store.chapters_of(story_id).size()
	return {
		"story_id": story_id,
		"title": str(story.get("title", "Tác phẩm")),
		"chapters": chapters,
		"case_count": cases.size(),
		"open_case_count": open_cases,
		"reporter_count": reporter_count,
		"reporter_refund_ink": snappedf(refund_ink, 0.01),
		"appeal_deposit_ink": snappedf(appeal_ink, 0.01),
		"violation_case_count": violation_cases,
		"violation_established": violation_cases > 0,
		"forfeit_appeal_ink": snappedf(forfeit_appeal_ink, 0.01),
		"escrow_active": escrow_active,
		"escrow_ink": snappedf(escrow_ink, 0.01),
		"escrow_days_left": escrow_days_left,
		"escrow_refund_date": escrow_refund_date
	}


static func delete_warning(preview: Dictionary) -> Array:
	var lines: Array = []
	var violation := bool(preview.get("violation_established", false))
	if int(preview.get("reporter_count", 0)) > 0:
		lines.append("Tác phẩm đang có %d vụ tố cáo với %d người tố cáo. Khi xóa, hoàn trả nguyên vẹn %s INK cọc tố cáo (100%% cho từng người) — không in INK ảo." % [
			int(preview.get("case_count", 0)),
			int(preview.get("reporter_count", 0)),
			UiKit.token(float(preview.get("reporter_refund_ink", 0.0)))
		])
	else:
		lines.append("Tác phẩm hiện không có cọc tố cáo nào đang giữ.")
	if violation:
		var forfeit := float(preview.get("forfeit_appeal_ink", 0.0))
		if bool(preview.get("escrow_active", false)):
			forfeit += float(preview.get("escrow_ink", STORY_DEPOSIT_INK))
		lines.append("Vụ đã có kết luận VI PHẠM: xóa tác phẩm không xóa được án phạt. Tịch thu %s INK (ký quỹ + cọc khiếu nại) lập quỹ chia 20%% người tố cáo / 80%% kiểm duyệt; tài khoản bị cấm đăng mới 10 ngày." % UiKit.token(forfeit))
	if float(preview.get("appeal_deposit_ink", 0.0)) > 0.0:
		lines.append("Cọc khiếu nại %s INK còn đang giữ cũng được hoàn 100%% vì vụ việc đóng theo tác phẩm." % UiKit.token(float(preview.get("appeal_deposit_ink", 0.0))))
	if bool(preview.get("escrow_active", false)):
		if violation:
			lines.append("Ký quỹ %s INK sẽ bị tịch thu thay vì hoàn sau 90 ngày vì vụ đã chốt VI PHẠM." % UiKit.token(float(preview.get("escrow_ink", STORY_DEPOSIT_INK))))
		else:
			lines.append("Ký quỹ %s INK vẫn bị khóa đủ %d ngày: còn %d ngày, hoàn ngày %s. Xóa truyện không giải phóng sớm và không in thêm INK." % [
				UiKit.token(float(preview.get("escrow_ink", STORY_DEPOSIT_INK))),
				STORY_DEPOSIT_DAYS,
				int(preview.get("escrow_days_left", 0)),
				str(preview.get("escrow_refund_date", ""))
			])
	else:
		lines.append("Tác phẩm không còn ký quỹ 365 ngày đang hoạt động.")
	lines.append("%d chương, bình luận, tiến độ đọc, lượt lưu, lượt đọc và số liệu của tác phẩm sẽ bị gỡ khỏi InkBay. Định dạng đã xuất bản không thể khôi phục." % int(preview.get("chapters", 0)))
	return lines


static func delete_result_text(result: Dictionary) -> String:
	var text := "Đã xóa “%s” khỏi danh sách tác phẩm." % str(result.get("title", "Tác phẩm"))
	var reporters := int(result.get("reporter_count", 0))
	var refund_ink := float(result.get("refund_ink", 0.0))
	if bool(result.get("violation_settled", false)):
		var forfeit := float(result.get("forfeit_fund_ink", 0.0))
		if forfeit > 0.005:
			text = "Đã xóa “%s” · vụ đã chốt VI PHẠM: tịch thu %s INK (ký quỹ + cọc khiếu nại) chia quỹ 20%% người tố cáo / 80%% kiểm duyệt; cấm đăng tác phẩm mới 10 ngày." % [
				str(result.get("title", "Tác phẩm")),
				UiKit.token(forfeit)
			]
		else:
			text = "Đã xóa “%s” · vụ đã chốt VI PHẠM: khoản tịch thu đang ghi nợ đối soát theo hồ sơ vụ việc; cấm đăng tác phẩm mới 10 ngày." % str(result.get("title", "Tác phẩm"))
		if reporters > 0:
			text += " Đã hoàn %s INK cọc tố cáo cho %d người." % [UiKit.token(refund_ink), reporters]
		return text
	if reporters > 0:
		text += " Đã hoàn đủ %s INK cọc tố cáo cho %d người tố cáo." % [UiKit.token(refund_ink), reporters]
	if float(result.get("appeal_refund_ink", 0.0)) > 0.0:
		text += " Đã hoàn %s INK cọc khiếu nại." % UiKit.token(float(result.get("appeal_refund_ink", 0.0)))
	if bool(result.get("escrow_active", false)):
		text += " Ký quỹ %s INK vẫn khóa, còn %d ngày và sẽ hoàn đúng hạn." % [UiKit.token(float(result.get("escrow_ink", STORY_DEPOSIT_INK))), int(result.get("escrow_days_left", 0))]
	return text
