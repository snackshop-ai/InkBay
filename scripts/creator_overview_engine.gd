class_name CreatorOverviewEngine
extends RefCounted

## Hàm thuần cho tab Tổng quan Sáng tác của InkBay.
## Kinh tế khép kín 100 INK = 1 Pi: lớp này chỉ đọc và tổng hợp dữ liệu,
## không tự cộng, in hay hoàn INK.

const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")
const TYPES := preload("res://scripts/explore_types.gd")
const REPORT_TYPES := preload("res://scripts/report_center_types.gd")
const PUBLISH_TYPES := preload("res://scripts/author_publish_types.gd")
const PUBLISH_ENGINE := preload("res://scripts/author_publish_engine.gd")

const INK_PER_PI := 100.0
const APPEAL_DEPOSIT_INK := 100.0
const STORY_DEPOSIT_INK := 1000.0
const STORY_DEPOSIT_DAYS := 90
const APPEAL_FORFEIT_TOTAL_INK := 1100.0
const REPORTER_PERCENT := 20
const MODERATOR_PERCENT := 80
const QUALITY_PENDING := "PENDING_AUTHOR_REVIEW"

const LOCKED_90_KEYS := ["story", "translation"]


static func pi_of(ink: float) -> float:
	return maxf(0.0, ink) / INK_PER_PI


static func pi_label(ink: float) -> String:
	var pi := pi_of(ink)
	if absf(pi - roundf(pi)) < 0.005:
		return "%d Pi" % int(roundf(pi))
	return ("%.2f Pi" % pi).replace(".", ",")


static func wallet_summary(vault: Variant) -> Dictionary:
	var available := 0.0
	var locked := 0.0
	var locked_90 := 0.0
	var rows: Array = []
	if vault != null and vault.has_method("totals"):
		var totals: Dictionary = vault.totals()
		available = float(totals.get("available", 0.0))
		locked = float(totals.get("locked_total", 0.0))
		rows = totals.get("locked_breakdown", [])
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw
		if LOCKED_90_KEYS.has(str(item.get("key", ""))):
			locked_90 += float(item.get("ink", 0.0))
	return {
		"available_ink": snappedf(available, 0.01),
		"available_pi": pi_of(available),
		"locked_ink": snappedf(locked, 0.01),
		"locked_pi": pi_of(locked),
		"locked_90_ink": snappedf(locked_90, 0.01),
		"locked_90_pi": pi_of(locked_90)
	}


static func badge_summary(store: Variant) -> Dictionary:
	var has_author := false
	var has_translator := false
	var status := "none"
	if store != null:
		if store.has_method("has_author_badge_flag"):
			has_author = bool(store.has_author_badge_flag())
		if store.has_method("has_translator_badge_flag"):
			has_translator = bool(store.has_translator_badge_flag())
		if store.has_method("author_status"):
			status = str(store.author_status())
	if status == "none" and has_author:
		status = "active"
	return {
		"has_author": has_author,
		"has_translator": has_translator,
		"author_status": status
	}


static func author_account_id(store: Variant, author: String) -> String:
	if store == null or author.is_empty():
		return ""
	if store.has_method("author_account_id"):
		return str(store.author_account_id(author))
	return ""


static func story_rows(store: Variant, staking: Variant, read_stats: Variant, author: String, escrows: Array = []) -> Array:
	var rows: Array = []
	if store == null or author.is_empty():
		return rows
	var escrow_by_story := {}
	for raw in escrows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var escrow: Dictionary = raw
		escrow_by_story[str(escrow.get("story_id", ""))] = escrow
	var now := int(Time.get_unix_time_from_system())
	var stories: Array = store.stories_by_author(author)
	for raw_story in stories:
		if typeof(raw_story) != TYPE_DICTIONARY:
			continue
		var story: Dictionary = raw_story
		if str(story.get("status", "")) == "Bản nháp":
			continue
		var entry: Dictionary = EXPLORE.build_entry(store, staking, read_stats, story)
		var story_id := str(entry.get("story_id", ""))
		var escrow: Dictionary = escrow_by_story.get(story_id, {})
		var escrow_active := false
		var escrow_short := "Chưa ký quỹ"
		var escrow_label := "Chưa ghi nhận ký quỹ 90 ngày"
		var escrow_days_left := -1
		if not escrow.is_empty():
			var escrow_status := str(escrow.get("status", ""))
			escrow_active = PUBLISH_TYPES.is_active(escrow_status)
			escrow_short = PUBLISH_TYPES.short_status_label(escrow_status)
			escrow_label = PUBLISH_TYPES.status_label(escrow_status)
			escrow_days_left = PUBLISH_ENGINE.remaining_days(escrow, now) if escrow_active else 0
		rows.append({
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
			"status": str(story.get("status", "Đang ra")),
			"chapters": store.chapters_of(story_id).size() if store.has_method("chapters_of") else 0,
			"stake_ink": float(entry.get("stake_ink", 0.0)),
			"stake_pi": float(entry.get("stake_pi", 0.0)),
			"reads": int(entry.get("reads", 0)),
			"translation_count": int(entry.get("translation_count", 0)),
			"translation_text": str(entry.get("translation_text", "0 bản dịch")),
			"escrow_active": escrow_active,
			"escrow_short": escrow_short,
			"escrow_label": escrow_label,
			"escrow_days_left": escrow_days_left
		})
	return rows


static func stats(rows: Array, wallet: Dictionary) -> Dictionary:
	var total_stake := 0.0
	var total_reads := 0
	var chapters := 0
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		total_stake += float(row.get("stake_ink", 0.0))
		total_reads += int(row.get("reads", 0))
		chapters += int(row.get("chapters", 0))
	return {
		"story_count": rows.size(),
		"chapter_count": chapters,
		"total_stake_ink": snappedf(total_stake, 0.01),
		"total_stake_pi": pi_of(total_stake),
		"total_reads": total_reads,
		"available_ink": float(wallet.get("available_ink", 0.0)),
		"locked_ink": float(wallet.get("locked_ink", 0.0)),
		"locked_90_ink": float(wallet.get("locked_90_ink", 0.0)),
		"locked_90_pi": float(wallet.get("locked_90_pi", 0.0))
	}


static func appeal_terms(case_data: Dictionary = {}) -> Dictionary:
	var reporter_share := APPEAL_FORFEIT_TOTAL_INK * float(REPORTER_PERCENT) / 100.0
	var moderator_share := APPEAL_FORFEIT_TOTAL_INK * float(MODERATOR_PERCENT) / 100.0
	var route := "Cấp 2 & Cấp 3 xét lại; nếu chưa đủ Cấp 2, hệ thống bốc ngẫu nhiên 50% kiểm duyệt Cấp 1."
	if not case_data.is_empty():
		var appeal: Dictionary = case_data.get("appeal", {})
		if typeof(appeal) == TYPE_DICTIONARY and str((appeal as Dictionary).get("route", "")) == REPORT_TYPES.ROUTE_TIER1_HALF:
			route = "50% kiểm duyệt Cấp 1 bốc ngẫu nhiên (chưa đủ Cấp 2)."
	return {
		"deposit_ink": APPEAL_DEPOSIT_INK,
		"story_deposit_ink": STORY_DEPOSIT_INK,
		"forfeit_total_ink": APPEAL_FORFEIT_TOTAL_INK,
		"reporter_share_ink": reporter_share,
		"moderator_share_ink": moderator_share,
		"reporter_percent": REPORTER_PERCENT,
		"moderator_percent": MODERATOR_PERCENT,
		"route": route,
		"refund_option": "Phương án A: INK mở khóa chưa tiêu được hoàn theo tỷ lệ, không in thêm INK."
	}


static func appeal_block_reason(report_center: Variant, case_data: Dictionary, available_ink: float) -> String:
	if case_data.is_empty():
		return "Không tìm thấy vụ tố cáo."
	if report_center == null:
		return "Trung tâm Tố cáo chưa sẵn sàng."
	if str(report_center.case_stage(case_data)) != REPORT_TYPES.STAGE_APPEAL:
		return "Vụ việc không ở bước chờ tác giả khiếu nại."
	var appeal: Dictionary = report_center.appeal_of(case_data)
	if str(appeal.get("state", "")) != REPORT_TYPES.APPEAL_OPEN:
		return "Khiếu nại đã được gửi hoặc hồ sơ đã chuyển bước."
	if int(Time.get_unix_time_from_system()) >= int(appeal.get("deadline", 0)):
		return "Đã hết hạn khiếu nại; hệ thống giữ kết luận Cấp 1."
	if report_center.has_method("is_author_of") and not bool(report_center.is_author_of(case_data)):
		return "Chỉ tác giả của tác phẩm mới có thể khiếu nại quyết định này."
	if available_ink + 0.000001 < APPEAL_DEPOSIT_INK:
		return "Cần ít nhất 100 INK khả dụng để đặt cọc khiếu nại."
	return ""


static func can_submit_appeal(report_center: Variant, case_data: Dictionary, available_ink: float) -> bool:
	return appeal_block_reason(report_center, case_data, available_ink).is_empty()


static func reported_stories(store: Variant, report_center: Variant, author: String, available_ink: float) -> Array:
	var out: Array = []
	if store == null or report_center == null or author.is_empty():
		return out
	var account_id := author_account_id(store, author)
	if account_id.is_empty():
		return out
	var own_ids := {}
	for raw in store.stories_by_author(author):
		if typeof(raw) == TYPE_DICTIONARY:
			own_ids[str((raw as Dictionary).get("id", ""))] = true
	for raw_case in report_center.cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(report_center.case_stage(case_data)) == REPORT_TYPES.STAGE_DONE:
			continue
		if str(case_data.get("author_user_id", "")) != account_id:
			continue
		var story_id := str(case_data.get("story_id", ""))
		if not own_ids.has(story_id):
			continue
		var story: Dictionary = store.story_by_id(story_id) if store.has_method("story_by_id") else {}
		var appeal: Dictionary = report_center.appeal_of(case_data)
		out.append({
			"case_id": str(case_data.get("id", "")),
			"story_id": story_id,
			"story_title": str(case_data.get("story_title", "Tác phẩm")),
			"reason": str(case_data.get("reason", "Tố cáo")),
			"chapters": str(case_data.get("chapters", "Cả bộ truyện")),
			"evidence": str(case_data.get("evidence", "")),
			"source": str(case_data.get("source", "")),
			"origin": str(EXPLORE.origin_of(story)) if not story.is_empty() else TYPES.ORIGIN_ORIGINAL,
			"origin_label": TYPES.origin_label(str(EXPLORE.origin_of(story))) if not story.is_empty() else "Tự sáng tác",
			"stage": str(report_center.case_stage(case_data)),
			"stage_label": str(REPORT_TYPES.stage_label(str(report_center.case_stage(case_data)))),
			"status": str(case_data.get("status", "")),
			"status_label": str(report_center.status_label(case_data)),
			"countdown": str(report_center.countdown_text(case_data)),
			"reporter_count": int(report_center.reporter_count(case_data)),
			"appeal_state": str(appeal.get("state", "")),
			"appeal_deadline": int(appeal.get("deadline", 0)),
			"can_appeal": can_submit_appeal(report_center, case_data, available_ink),
			"terms": appeal_terms(case_data)
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.get("can_appeal", false)) != bool(b.get("can_appeal", false)):
			return bool(a.get("can_appeal", false))
		return int(a.get("appeal_deadline", 0)) < int(b.get("appeal_deadline", 0))
	)
	return out


static func quality_reports(store: Variant, author: String) -> Array:
	var out: Array = []
	if store == null or author.is_empty():
		return out
	var raw_translator: Variant = store.get("translator")
	if typeof(raw_translator) != TYPE_DICTIONARY:
		return out
	var translator: Dictionary = raw_translator
	var flow: Dictionary = translator.get("recruitment_flow", {})
	var cases: Dictionary = flow.get("quality_cases", {})
	for key in cases.keys():
		var raw_case: Variant = cases[key]
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(case_data.get("author", "")) != author:
			continue
		if str(case_data.get("status", "")) != QUALITY_PENDING:
			continue
		var language := str(case_data.get("language", ""))
		var reported_at := int(case_data.get("reported_at", 0))
		out.append({
			"case_id": str(case_data.get("id", key)),
			"contract_id": str(case_data.get("contract_id", "")),
			"story_id": str(case_data.get("story_id", "")),
			"story_title": str(case_data.get("story_title", "Tác phẩm")),
			"chapter_index": int(case_data.get("chapter_index", 0)),
			"language": language,
			"language_name": str(TYPES.language_label(language)),
			"translator": str(case_data.get("translator", "Dịch giả")),
			"note": str(case_data.get("note", "")),
			"reporter": str(case_data.get("reporter", "Độc giả ẩn danh")),
			"reported_at": reported_at,
			"reported_label": PUBLISH_ENGINE.date_label(reported_at) if reported_at > 0 else "gần đây",
			"status": str(case_data.get("status", QUALITY_PENDING)),
			"chapter_refund_ink": 0.0,
			"no_refund": true
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("reported_at", 0)) > int(b.get("reported_at", 0))
	)
	return out


static func action_count(appeals: Array, quality: Array) -> int:
	var actionable := 0
	for raw in appeals:
		if typeof(raw) == TYPE_DICTIONARY and bool((raw as Dictionary).get("can_appeal", false)):
			actionable += 1
	return actionable + quality.size()
