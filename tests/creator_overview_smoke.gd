extends RefCounted

## Kiểm thử thuần cho tab Tổng quan Sáng tác của InkBay.
## Chỉ dùng stub trong bộ nhớ: không đọc/ghi user://, không phát sinh INK.

const ENGINE := preload("res://scripts/creator_overview_engine.gd")
const REPORT_TYPES := preload("res://scripts/report_center_types.gd")
const PUBLISH_TYPES := preload("res://scripts/author_publish_types.gd")
const TYPES := preload("res://scripts/explore_types.gd")


class StubStore extends RefCounted:
	var author_account := "u_havu"
	var stories: Array = [
		{
			"id": "s1", "slug": "nguoi-giu-den-bien", "title": "Người Giữ Đèn Biển",
			"author": "Hạ Vũ", "genre": "Trinh thám", "tags": ["Đô thị"],
			"status": "Đang ra", "format": "NOVEL", "origin": "ORIGINAL_CREATION",
			"source_language": "vi"
		},
		{
			"id": "s5", "slug": "ke-san-ky-uc", "title": "Kẻ Săn Ký Ức",
			"author": "Hạ Vũ", "genre": "Khoa huyễn", "tags": ["Hệ thống"],
			"status": "Đang ra", "format": "NOVEL", "origin": "WEB2_SOURCE",
			"source_language": "zh"
		},
		{
			"id": "c2", "slug": "cho-dem-via-he", "title": "Chợ Đêm Vỉa Hè",
			"author": "Hạ Vũ", "genre": "Hài hước", "tags": ["Đời vui"],
			"status": "Đang ra", "format": "COMIC", "is_comic": true,
			"origin": "ORIGINAL_CREATION", "source_language": "vi"
		},
		{
			"id": "s4", "slug": "ban-nhap", "title": "Bản Nháp",
			"author": "Hạ Vũ", "genre": "Hài hước", "tags": [],
			"status": "Bản nháp", "format": "NOVEL", "origin": "ORIGINAL_CREATION",
			"source_language": "vi"
		}
	]
	var translator: Dictionary = {"recruitment_flow": {"quality_cases": {}}}

	func stories_by_author(author_name: String) -> Array:
		var out: Array = []
		for story in stories:
			if str(story.get("author", "")) == author_name:
				out.append(story)
		return out

	func story_by_id(story_id: String) -> Dictionary:
		for story in stories:
			if str(story.get("id", "")) == story_id:
				return story
		return {}

	func chapters_of(story_id: String) -> Array:
		if story_id == "s1":
			return [1, 2, 3, 4, 5]
		if story_id == "s5":
			return [1, 2, 3]
		if story_id == "c2":
			return [1, 2]
		return []

	func translator_languages_for_story(story_id: String) -> Array:
		if story_id == "s1":
			return [
				{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"},
				{"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Mộc Lam"},
				{"code": "ja", "name": "日本語", "status": "Đang thẩm định"}
			]
		if story_id == "s5":
			return [
				{"code": "zh", "name": "中文", "status": "Bản gốc"},
				{"code": "en", "name": "English", "status": "Đã xuất bản"}
			]
		return [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"}]

	func has_author_badge_flag() -> bool:
		return true

	func has_translator_badge_flag() -> bool:
		return false

	func author_status() -> String:
		return "active"

	func author_account_id(author_name: String) -> String:
		return author_account if author_name == "Hạ Vũ" else ""


class StubStaking extends RefCounted:
	var totals := {"s1": 2400.0, "s5": 900.0, "c2": 350.0, "s4": 0.0}

	func ranking_for(story_id: String) -> Dictionary:
		return {"total_staked_leaf": float(totals.get(story_id, 0.0))}


class StubReads extends RefCounted:
	var totals := {"s1": 128400, "s5": 88700, "c2": 6320, "s4": 0}

	func total_of(story_id: String) -> int:
		return int(totals.get(story_id, 0))


class StubVault extends RefCounted:
	func totals() -> Dictionary:
		return {
			"available": 8600.0,
			"locked_total": 3200.0,
			"locked_breakdown": [
				{"key": "story", "ink": 1000.0},
				{"key": "translation", "ink": 1400.0},
				{"key": "translator", "ink": 200.0},
				{"key": "appeal", "ink": 600.0}
			]
		}


class StubReport extends RefCounted:
	var cases: Array = []
	var current_author_id := "u_havu"

	func case_stage(case_data: Dictionary) -> String:
		return str(case_data.get("stage", REPORT_TYPES.STAGE_COLLECT))

	func appeal_of(case_data: Dictionary) -> Dictionary:
		var appeal: Variant = case_data.get("appeal", {})
		return appeal if typeof(appeal) == TYPE_DICTIONARY else {}

	func status_label(case_data: Dictionary) -> String:
		return str(case_data.get("status_label", "Đang xử lý"))

	func countdown_text(case_data: Dictionary) -> String:
		return str(case_data.get("countdown", ""))

	func reporter_count(case_data: Dictionary) -> int:
		return int(case_data.get("reporter_count", 0))

	func is_author_of(case_data: Dictionary) -> bool:
		return str(case_data.get("author_user_id", "")) == current_author_id

	func get_case(case_id: String) -> Dictionary:
		for case_data in cases:
			if str(case_data.get("id", "")) == case_id:
				return case_data
		return {}


func run() -> Dictionary:
	var out: Dictionary = {}
	var now := int(Time.get_unix_time_from_system())
	_check_money(out)
	_check_wallet(out)
	_check_badges(out)
	_check_stories(out, now)
	_check_terms(out)
	_check_appeal_rules(out, now)
	_check_report_list(out, now)
	_check_quality(out, now)
	_check_action_count(out, now)
	out["smoke_total"] = _bool_count(out)
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and bool(out[key]) == false:
			failed += 1
	out["smoke_failed_count"] = failed
	out["smoke_passed"] = failed == 0
	return out


func _check_money(out: Dictionary) -> void:
	out["money_100_ink_is_1_pi"] = is_equal_approx(ENGINE.pi_of(100.0), 1.0)
	out["money_1000_ink_is_10_pi"] = is_equal_approx(ENGINE.pi_of(1000.0), 10.0)
	out["money_negative_clamped"] = is_equal_approx(ENGINE.pi_of(-80.0), 0.0)
	out["money_label_whole"] = ENGINE.pi_label(1000.0) == "10 Pi"
	out["money_label_zero"] = ENGINE.pi_label(0.0) == "0 Pi"
	out["money_label_fraction"] = ENGINE.pi_label(250.0) == "2,50 Pi"


func _check_wallet(out: Dictionary) -> void:
	var wallet: Dictionary = ENGINE.wallet_summary(StubVault.new())
	out["wallet_available_ink"] = is_equal_approx(float(wallet.get("available_ink", 0.0)), 8600.0)
	out["wallet_available_pi"] = is_equal_approx(float(wallet.get("available_pi", 0.0)), 86.0)
	out["wallet_locked_ink"] = is_equal_approx(float(wallet.get("locked_ink", 0.0)), 3200.0)
	out["wallet_locked_pi"] = is_equal_approx(float(wallet.get("locked_pi", 0.0)), 32.0)
	out["wallet_locked_90_only_story_and_translation"] = is_equal_approx(float(wallet.get("locked_90_ink", 0.0)), 2400.0)
	out["wallet_locked_90_pi"] = is_equal_approx(float(wallet.get("locked_90_pi", 0.0)), 24.0)
	out["wallet_no_minted_ink"] = is_equal_approx(float(wallet.get("available_ink", 0.0)) + float(wallet.get("locked_ink", 0.0)), 11800.0)
	var empty: Dictionary = ENGINE.wallet_summary(null)
	out["wallet_null_is_zero"] = is_equal_approx(float(empty.get("available_ink", 0.0)), 0.0)


func _check_badges(out: Dictionary) -> void:
	var badges: Dictionary = ENGINE.badge_summary(StubStore.new())
	out["badge_author_active"] = bool(badges.get("has_author", false))
	out["badge_translator_absent"] = not bool(badges.get("has_translator", true))
	out["badge_status_active"] = str(badges.get("author_status", "")) == "active"
	var none: Dictionary = ENGINE.badge_summary(null)
	out["badge_null_reader"] = not bool(none.get("has_author", true)) and str(none.get("author_status", "")) == "none"


func _check_stories(out: Dictionary, now: int) -> void:
	var store := StubStore.new()
	var staking := StubStaking.new()
	var reads := StubReads.new()
	var escrows: Array = [
		{"story_id": "s1", "status": PUBLISH_TYPES.STATUS_SAFE, "started_at": now - 10 * 86400, "refund_due_at": now + 80 * 86400}
	]
	var rows: Array = ENGINE.story_rows(store, staking, reads, "Hạ Vũ", escrows)
	out["stories_excludes_draft"] = rows.size() == 3
	var by_id := {}
	for row in rows:
		by_id[str(row.get("story_id", ""))] = row
	out["stories_has_all_three"] = by_id.has("s1") and by_id.has("s5") and by_id.has("c2")
	var novel: Dictionary = by_id.get("s1", {})
	var comic: Dictionary = by_id.get("c2", {})
	var web2: Dictionary = by_id.get("s5", {})
	out["stories_novel_format"] = str(novel.get("format_label", "")) == "NOVEL"
	out["stories_comic_format"] = str(comic.get("format_label", "")) == "COMIC"
	out["stories_original_origin"] = str(novel.get("origin_label", "")) == "Tự sáng tác"
	out["stories_web2_origin"] = str(web2.get("origin_label", "")) == "Nguồn Web2"
	out["stories_original_language"] = str(novel.get("original_language_label", "")) == "Tiếng Việt"
	out["stories_web2_language"] = str(web2.get("original_language_label", "")) == "Tiếng Trung"
	out["stories_stake_from_ledger"] = is_equal_approx(float(novel.get("stake_ink", 0.0)), 2400.0)
	out["stories_stake_pi"] = is_equal_approx(float(novel.get("stake_pi", 0.0)), 24.0)
	out["stories_reads_unique"] = int(novel.get("reads", 0)) == 128400
	out["stories_chapter_count"] = int(novel.get("chapters", 0)) == 5
	out["stories_translation_count"] = int(novel.get("translation_count", -1)) == 1
	out["stories_translation_text"] = str(novel.get("translation_text", "")) == "1 bản dịch"
	out["stories_comic_zero_translations"] = str(comic.get("translation_text", "")) == "0 bản dịch"
	out["stories_escrow_active"] = bool(novel.get("escrow_active", false))
	out["stories_escrow_days_left"] = int(novel.get("escrow_days_left", -1)) == 80
	out["stories_escrow_label"] = str(novel.get("escrow_short", "")) == "An toàn"
	out["stories_no_escrow_plain"] = str(web2.get("escrow_short", "")) == "Chưa ký quỹ"
	out["stories_no_escrow_inactive"] = not bool(web2.get("escrow_active", true))
	out["stories_empty_author"] = ENGINE.story_rows(store, staking, reads, "", escrows).is_empty()
	var summary: Dictionary = ENGINE.stats(rows, ENGINE.wallet_summary(StubVault.new()))
	out["stats_story_count"] = int(summary.get("story_count", 0)) == 3
	out["stats_chapter_count"] = int(summary.get("chapter_count", 0)) == 10
	out["stats_total_stake"] = is_equal_approx(float(summary.get("total_stake_ink", 0.0)), 3650.0)
	out["stats_total_stake_pi"] = is_equal_approx(float(summary.get("total_stake_pi", 0.0)), 36.5)
	out["stats_total_reads"] = int(summary.get("total_reads", 0)) == 223420
	out["stats_locked_90"] = is_equal_approx(float(summary.get("locked_90_ink", 0.0)), 2400.0)


func _check_terms(out: Dictionary) -> void:
	var terms: Dictionary = ENGINE.appeal_terms({})
	out["terms_deposit_100"] = is_equal_approx(float(terms.get("deposit_ink", 0.0)), 100.0)
	out["terms_story_deposit_1000"] = is_equal_approx(float(terms.get("story_deposit_ink", 0.0)), 1000.0)
	out["terms_forfeit_1100"] = is_equal_approx(float(terms.get("forfeit_total_ink", 0.0)), 1100.0)
	out["terms_reporter_220"] = is_equal_approx(float(terms.get("reporter_share_ink", 0.0)), 220.0)
	out["terms_moderator_880"] = is_equal_approx(float(terms.get("moderator_share_ink", 0.0)), 880.0)
	out["terms_split_20_80"] = int(terms.get("reporter_percent", 0)) == 20 and int(terms.get("moderator_percent", 0)) == 80
	out["terms_route_tier23"] = str(terms.get("route", "")).contains("Cấp 2")
	out["terms_refund_option_a"] = str(terms.get("refund_option", "")).contains("Phương án A")
	var half: Dictionary = ENGINE.appeal_terms({"appeal": {"route": REPORT_TYPES.ROUTE_TIER1_HALF}})
	out["terms_route_tier1_half"] = str(half.get("route", "")).contains("50%")


func _check_appeal_rules(out: Dictionary, now: int) -> void:
	var report := StubReport.new()
	var valid := {
		"id": "case_open", "stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_havu",
		"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 5 * 86400}
	}
	out["appeal_valid_allowed"] = ENGINE.can_submit_appeal(report, valid, 900.0)
	out["appeal_valid_no_block"] = ENGINE.appeal_block_reason(report, valid, 900.0).is_empty()
	out["appeal_exactly_100_allowed"] = ENGINE.can_submit_appeal(report, valid, 100.0)
	out["appeal_99_blocked"] = not ENGINE.can_submit_appeal(report, valid, 99.99)
	out["appeal_99_reason_names_100"] = ENGINE.appeal_block_reason(report, valid, 99.99).contains("100 INK")
	out["appeal_empty_case_blocked"] = not ENGINE.appeal_block_reason(report, {}, 900.0).is_empty()
	out["appeal_wrong_stage_blocked"] = not ENGINE.can_submit_appeal(report, {
		"id": "x", "stage": REPORT_TYPES.STAGE_REVIEW, "author_user_id": "u_havu",
		"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 86400}
	}, 900.0)
	out["appeal_already_sent_blocked"] = not ENGINE.can_submit_appeal(report, {
		"id": "x", "stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_havu",
		"appeal": {"state": REPORT_TYPES.APPEAL_REVIEWING, "deadline": now + 86400}
	}, 900.0)
	out["appeal_expired_blocked"] = not ENGINE.can_submit_appeal(report, {
		"id": "x", "stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_havu",
		"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now - 60}
	}, 900.0)
	out["appeal_non_author_blocked"] = not ENGINE.can_submit_appeal(report, {
		"id": "x", "stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_other",
		"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 86400}
	}, 900.0)
	out["appeal_null_center_blocked"] = not ENGINE.can_submit_appeal(null, valid, 900.0)


func _check_report_list(out: Dictionary, now: int) -> void:
	var report := StubReport.new()
	report.cases = [
		{
			"id": "case_open", "story_id": "s1", "story_title": "Người Giữ Đèn Biển",
			"stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_havu",
			"reason": "Vi phạm bản quyền", "chapters": "Chương 9–12", "reporter_count": 4,
			"countdown": "Còn 5 ngày để khiếu nại", "status_label": "Cấp 1 chấp thuận · chờ tác giả",
			"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 5 * 86400, "route": REPORT_TYPES.ROUTE_TIER23}
		},
		{
			"id": "case_review", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức",
			"stage": REPORT_TYPES.STAGE_REVIEW, "author_user_id": "u_havu",
			"reason": "Đạo nhái", "chapters": "Chương 2–3", "reporter_count": 6,
			"countdown": "Đang xét lại", "status_label": "Đang xét lại khiếu nại",
			"appeal": {"state": REPORT_TYPES.APPEAL_REVIEWING, "deadline": now - 100}
		},
		{
			"id": "case_done", "story_id": "s5", "story_title": "Kẻ Săn Ký Ức",
			"stage": REPORT_TYPES.STAGE_DONE, "author_user_id": "u_havu",
			"reason": "Đạo nhái", "chapters": "Cả bộ truyện", "reporter_count": 9,
			"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 86400}
		},
		{
			"id": "case_other", "story_id": "s1", "story_title": "Người Giữ Đèn Biển",
			"stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_other",
			"reason": "Nội dung cấm", "chapters": "Chương 1", "reporter_count": 3,
			"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 86400}
		},
		{
			"id": "case_foreign_story", "story_id": "s9", "story_title": "Truyện khác",
			"stage": REPORT_TYPES.STAGE_APPEAL, "author_user_id": "u_havu",
			"reason": "Nội dung cấm", "chapters": "Chương 1", "reporter_count": 2,
			"appeal": {"state": REPORT_TYPES.APPEAL_OPEN, "deadline": now + 86400}
		}
	]
	var rows: Array = ENGINE.reported_stories(StubStore.new(), report, "Hạ Vũ", 900.0)
	out["reports_own_open_cases_only"] = rows.size() == 2
	out["reports_skips_done"] = not _has_id(rows, "case_done")
	out["reports_skips_other_author"] = not _has_id(rows, "case_other")
	out["reports_skips_foreign_story"] = not _has_id(rows, "case_foreign_story")
	var open_row := _row_by_id(rows, "case_open")
	var review_row := _row_by_id(rows, "case_review")
	out["reports_actionable_first"] = str(rows[0].get("case_id", "")) == "case_open"
	out["reports_open_can_appeal"] = bool(open_row.get("can_appeal", false))
	out["reports_review_cannot_appeal"] = not bool(review_row.get("can_appeal", true))
	out["reports_origin_label"] = str(open_row.get("origin_label", "")) == "Tự sáng tác"
	out["reports_web2_origin_label"] = str(review_row.get("origin_label", "")) == "Nguồn Web2"
	out["reports_reporter_count"] = int(open_row.get("reporter_count", 0)) == 4
	out["reports_countdown_passthrough"] = str(open_row.get("countdown", "")).contains("5 ngày")
	out["reports_terms_attached"] = is_equal_approx(float(open_row.get("terms", {}).get("deposit_ink", 0.0)), 100.0)
	out["reports_empty_author"] = ENGINE.reported_stories(StubStore.new(), report, "", 900.0).is_empty()


func _check_quality(out: Dictionary, now: int) -> void:
	var store := StubStore.new()
	var flow := {
		"quality_cases": {
			"q_pending": {
				"id": "q_pending", "contract_id": "c_demo", "story_id": "s1",
				"story_title": "Người Giữ Đèn Biển", "author": "Hạ Vũ",
				"translator": "Mộc Lam", "language": "en", "chapter_index": 3,
				"note": "Nhiều câu dịch máy và lệch nghĩa.", "reporter": "Ngọc Hà",
				"reported_at": now - 3600, "status": "PENDING_AUTHOR_REVIEW"
			},
			"q_done": {
				"id": "q_done", "contract_id": "c_done", "story_id": "s1",
				"story_title": "Người Giữ Đèn Biển", "author": "Hạ Vũ",
				"translator": "Mộc Lam", "language": "ja", "chapter_index": 1,
				"status": "TERMINATED_QUALITY_BREACH", "reported_at": now - 86400
			},
			"q_other": {
				"id": "q_other", "contract_id": "c_other", "story_id": "s1",
				"story_title": "Người Giữ Đèn Biển", "author": "Trần Mộc",
				"translator": "Lan", "language": "en", "chapter_index": 2,
				"status": "PENDING_AUTHOR_REVIEW", "reported_at": now - 7200
			}
		}
	}
	store.translator = {"recruitment_flow": flow}
	var rows: Array = ENGINE.quality_reports(store, "Hạ Vũ")
	out["quality_pending_only"] = rows.size() == 1
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	out["quality_skips_decided"] = not _has_id(rows, "q_done")
	out["quality_skips_other_author"] = not _has_id(rows, "q_other")
	out["quality_language_name"] = str(row.get("language_name", "")) == "Tiếng Anh"
	out["quality_translator"] = str(row.get("translator", "")) == "Mộc Lam"
	out["quality_chapter"] = int(row.get("chapter_index", 0)) == 3
	out["quality_no_refund_flag"] = bool(row.get("no_refund", false))
	out["quality_refund_zero"] = is_equal_approx(float(row.get("chapter_refund_ink", -1.0)), 0.0)
	out["quality_reported_label"] = not str(row.get("reported_label", "")).is_empty()
	var empty_store := StubStore.new()
	out["quality_no_dictionary_empty"] = ENGINE.quality_reports(empty_store, "Hạ Vũ").is_empty()


func _check_action_count(out: Dictionary, now: int) -> void:
	var appeals: Array = [
		{"case_id": "a", "can_appeal": true},
		{"case_id": "b", "can_appeal": false}
	]
	var quality: Array = [{"case_id": "q"}]
	out["action_counts_only_actionable"] = ENGINE.action_count(appeals, quality) == 2
	out["action_zero_when_none"] = ENGINE.action_count([], []) == 0
	var review_only: Array = [{"case_id": "b", "can_appeal": false}]
	out["action_ignores_review_rows"] = ENGINE.action_count(review_only, []) == 0
	out["action_quality_only"] = ENGINE.action_count([], quality) == 1


func _has_id(rows: Array, case_id: String) -> bool:
	for row in rows:
		if str((row as Dictionary).get("case_id", "")) == case_id:
			return true
	return false


func _row_by_id(rows: Array, case_id: String) -> Dictionary:
	for row in rows:
		if str((row as Dictionary).get("case_id", "")) == case_id:
			return row
	return {}


func _bool_count(values: Dictionary) -> int:
	var count := 0
	for key in values.keys():
		if typeof(values[key]) == TYPE_BOOL:
			count += 1
	return count