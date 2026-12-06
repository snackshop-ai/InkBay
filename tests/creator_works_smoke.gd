extends RefCounted

## Kiểm thử thuần cho tab Tác phẩm (Sáng tác) của InkBay.
## - Engine: lọc/tổng hợp/xem trước xóa, hoàn toàn chỉ đọc.
## - State: xóa thật trên NetStore/Ví trong bộ nhớ. Vụ chưa chốt: hoàn đủ cọc tố cáo
##   + cọc khiếu nại, ký quỹ 1.000 INK vẫn khóa đủ 90 ngày. Vụ đã chốt VI PHẠM
##   (đang khiếu nại): tịch thu 1.100 INK vào quỹ phạt, cấm đăng mới 10 ngày.
##   Không in INK ảo trong mọi nhánh.

const ENGINE := preload("res://scripts/creator_works_engine.gd")
const STATE := preload("res://scripts/creator_works_state.gd")
const REPORT_TYPES := preload("res://scripts/report_center_types.gd")
const PUBLISH_TYPES := preload("res://scripts/author_publish_types.gd")
const PENALTY := preload("res://scripts/violation_penalty_engine.gd")
const TYPES := preload("res://scripts/explore_types.gd")

const AUTHOR := "Hạ Vũ"
const DAY := 86400


class InMemoryStore extends NetStore:
	func _save() -> bool:
		return true

	func _load_save() -> void:
		pass


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class StubStore extends RefCounted:
	var stories: Array = [
		{
			"id": "s1", "slug": "nguoi-giu-den-bien", "title": "Người Giữ Đèn Biển",
			"author": AUTHOR, "genre": "Trinh thám", "tags": ["Đô thị"],
			"status": "Đang ra", "format": "NOVEL", "origin": "ORIGINAL_CREATION",
			"source_language": "vi"
		},
		{
			"id": "s5", "slug": "ke-san-ky-uc", "title": "Kẻ Săn Ký Ức",
			"author": AUTHOR, "genre": "Khoa huyễn", "tags": ["Hệ thống"],
			"status": "Đang ra", "format": "NOVEL", "origin": "WEB2_SOURCE",
			"source_language": "zh"
		},
		{
			"id": "c2", "slug": "cho-dem-via-he", "title": "Chợ Đêm Vỉa Hè",
			"author": AUTHOR, "genre": "Hài hước", "tags": ["Đời vui"],
			"status": "Đang ra", "format": "COMIC", "is_comic": true,
			"origin": "ORIGINAL_CREATION", "source_language": "vi"
		},
		{
			"id": "s4", "slug": "ban-nhap", "title": "Bản Nháp",
			"author": AUTHOR, "genre": "Hài hước", "tags": [],
			"status": "Bản nháp", "format": "NOVEL", "origin": "ORIGINAL_CREATION",
			"source_language": "vi"
		}
	]

	func stories_by_author(author_name: String) -> Array:
		var out: Array = []
		for story in stories:
			if str(story.get("author", "")) == author_name:
				out.append(story)
		return out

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


class StubStaking extends RefCounted:
	var totals := {"s1": 2400.0, "s5": 900.0, "c2": 350.0, "s4": 0.0}

	func ranking_for(story_id: String) -> Dictionary:
		return {"total_staked_leaf": float(totals.get(story_id, 0.0))}


class StubReads extends RefCounted:
	var totals := {"s1": 128400, "s5": 88700, "c2": 6320, "s4": 0}

	func total_of(story_id: String) -> int:
		return int(totals.get(story_id, 0))


class StubReport extends RefCounted:
	var cases: Array = []

	func status_label(case_data: Dictionary) -> String:
		return str(case_data.get("status_label", "Đang xử lý"))

	func case_stage(case_data: Dictionary) -> String:
		return str(case_data.get("stage", REPORT_TYPES.STAGE_COLLECT))

	func appeal_of(case_data: Dictionary) -> Dictionary:
		var appeal: Variant = case_data.get("appeal", {})
		return appeal if typeof(appeal) == TYPE_DICTIONARY else {}


class StubApp extends RefCounted:
	var store: Variant
	var wallet_state: Variant
	var author_publish: Variant
	var report_center: Variant
	var comic_state: Variant = null


func run() -> Dictionary:
	var out: Dictionary = {}
	var now := int(Time.get_unix_time_from_system())
	_check_money(out)
	_check_options(out)
	_check_rows(out, now)
	_check_filters(out, now)
	_check_summary(out, now)
	_check_preview(out, now)
	_check_warnings(out, now)
	_check_state_delete(out, now)
	_check_reporter_wallet_refund(out, now)
	_check_plain_delete(out, now)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


# ---------------------------------------------------------------- tiện ích

func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed


func _reporters(settled_third: bool = true) -> Array:
	return [
		{"user_id": "reader_demo", "name": "Ngọc Hân", "deposit_ink": 20.0, "settled": false},
		{"user_id": "reader_tier2", "name": "Bảo Trân", "deposit_ink": 20.0, "settled": false},
		{"user_id": "reader_tier3", "name": "Quốc Huy", "deposit_ink": 20.0, "settled": settled_third, "refunded": settled_third}
	]


func _case(story_id: String, with_appeal: bool = true) -> Dictionary:
	var case_data := {
		"id": "case_%s" % story_id,
		"story_id": story_id,
		"story_title": "Kẻ Săn Ký Ức",
		"stage": REPORT_TYPES.STAGE_APPEAL,
		"status": REPORT_TYPES.STATUS_L1_APPROVED,
		"status_label": "Tác giả khiếu nại",
		"author": AUTHOR,
		"author_user_id": "author_havu",
		"reporters": _reporters()
	}
	if with_appeal:
		case_data["appeal"] = {
			"state": REPORT_TYPES.APPEAL_OPEN,
			"deposit_paid": true,
			"deposit_ink": 100.0,
			"payer_user_id": "author_havu",
			"wallet_locked": true,
			"settled": false
		}
	return case_data


func _escrow(story_id: String, now: int) -> Dictionary:
	return {
		"story_id": story_id,
		"title": "Kẻ Săn Ký Ức",
		"author": AUTHOR,
		"author_user_id": "author_havu",
		"status": PUBLISH_TYPES.STATUS_SAFE,
		"deposit_ink": 1000.0,
		"started_at": now - 10 * DAY,
		"refund_due_at": now + 80 * DAY
	}


func _rows(now: int) -> Array:
	var report := StubReport.new()
	report.cases = [_case("s5", true)]
	return ENGINE.rows(StubStore.new(), StubStaking.new(), StubReads.new(), AUTHOR, [_escrow("s1", now)], report, 900.0)


func _row_by_id(rows: Array, story_id: String) -> Dictionary:
	for raw in rows:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("story_id", "")) == story_id:
			return raw
	return {}


# ---------------------------------------------------------------- tiền tệ

func _check_money(out: Dictionary) -> void:
	_check(out, "money_100_ink_is_1_pi", ENGINE.pi_text(100.0) == "1 Pi", ENGINE.pi_text(100.0))
	_check(out, "money_1000_ink_is_10_pi", ENGINE.pi_text(1000.0) == "10 Pi", ENGINE.pi_text(1000.0))
	_check(out, "money_250_ink_is_2_50_pi", ENGINE.pi_text(250.0) == "2,50 Pi", ENGINE.pi_text(250.0))
	_check(out, "money_negative_is_zero", ENGINE.pi_text(-80.0) == "0 Pi", ENGINE.pi_text(-80.0))


func _check_options(out: Dictionary) -> void:
	_check(out, "options_formats_three", ENGINE.format_options().size() == 3)
	_check(out, "options_origins_three", ENGINE.origin_options().size() == 3)
	_check(out, "options_genres_eight", ENGINE.genres().size() == 8)
	_check(out, "options_genres_standard", ENGINE.genres().has("Tiên Hiệp / Huyền Huyễn") and ENGINE.genres().has("Hài Hước / Đời Vui"))


# ---------------------------------------------------------------- danh sách

func _check_rows(out: Dictionary, now: int) -> void:
	var rows := _rows(now)
	_check(out, "rows_four_including_draft", rows.size() == 4, rows.size())
	var s1 := _row_by_id(rows, "s1")
	var s5 := _row_by_id(rows, "s5")
	var c2 := _row_by_id(rows, "c2")
	var s4 := _row_by_id(rows, "s4")
	_check(out, "rows_format_labels", str(s1.get("format_label", "")) == "NOVEL" and str(c2.get("format_label", "")) == "COMIC")
	_check(out, "rows_origin_labels", str(s1.get("origin_label", "")) == "Tự sáng tác" and str(s5.get("origin_label", "")) == "Nguồn Web2", "%s/%s" % [s1.get("origin_label", ""), s5.get("origin_label", "")])
	_check(out, "rows_language_labels", str(s1.get("original_language_label", "")) == "Tiếng Việt" and str(s5.get("original_language_label", "")) == "Tiếng Trung", "%s/%s" % [s1.get("original_language_label", ""), s5.get("original_language_label", "")])
	_check(out, "rows_genre_canonical", str(s1.get("genre", "")) == "Trinh Thám / Kinh Dị", s1.get("genre", ""))
	_check(out, "rows_stake_ink_and_pi", is_equal_approx(float(s1.get("stake_ink", 0.0)), 2400.0) and is_equal_approx(float(s1.get("stake_pi", 0.0)), 24.0))
	_check(out, "rows_reads_unique_total", int(s1.get("reads", 0)) == 128400)
	_check(out, "rows_chapter_count", int(s1.get("chapters", 0)) == 5)
	_check(out, "rows_translation_text", int(s1.get("translation_count", -1)) == 1 and str(s1.get("translation_text", "")) == "1 bản dịch", "%s/%s" % [s1.get("translation_count", -1), s1.get("translation_text", "")])
	_check(out, "rows_no_translation_text", str(c2.get("translation_text", "")) == "0 bản dịch", c2.get("translation_text", ""))
	_check(out, "rows_escrow_active", bool(s1.get("escrow_active", false)) and int(s1.get("escrow_days_left", -1)) == 80, "%s/%s" % [s1.get("escrow_active", false), s1.get("escrow_days_left", -1)])
	_check(out, "rows_escrow_refund_date", not str(s1.get("escrow_refund_date", "")).is_empty())
	_check(out, "rows_draft_escrow_off", not bool(s4.get("escrow_active", true)) and int(s4.get("escrow_days_left", 0)) == -1)
	var case_data: Dictionary = s5.get("case", {})
	_check(out, "rows_reported", bool(s5.get("reported", false)) and not s5.has("missing"), str(s5.get("reported", false)))
	_check(out, "rows_reporter_count_skips_settled", int(s5.get("reporter_count", 0)) == 2, s5.get("reporter_count", 0))
	_check(out, "rows_refund_ink", is_equal_approx(float(s5.get("refund_ink", 0.0)), 40.0), s5.get("refund_ink", 0.0))
	_check(out, "rows_case_label", str(s5.get("case_label", "")) == "Tác giả khiếu nại", s5.get("case_label", ""))
	_check(out, "rows_can_appeal_with_ink", bool(s5.get("can_appeal", false)) and not case_data.is_empty())
	_check(out, "rows_unreported_clean", not bool(s1.get("reported", true)) and int(s1.get("reporter_count", -1)) == 0)


func _check_filters(out: Dictionary, now: int) -> void:
	var rows := _rows(now)
	var filters := ENGINE.default_filters()
	_check(out, "filter_default_all", ENGINE.visible(rows, filters).size() == 4)
	filters["format"] = TYPES.FORMAT_COMIC
	var comics := ENGINE.visible(rows, filters)
	_check(out, "filter_comic_one", comics.size() == 1 and str(comics[0].get("story_id", "")) == "c2")
	filters = ENGINE.default_filters()
	filters["genre"] = "Hài Hước / Đời Vui"
	_check(out, "filter_genre_two", ENGINE.visible(rows, filters).size() == 2)
	filters = ENGINE.default_filters()
	filters["origin"] = TYPES.ORIGIN_WEB2
	var web2 := ENGINE.visible(rows, filters)
	_check(out, "filter_origin_web2_one", web2.size() == 1 and str(web2[0].get("story_id", "")) == "s5")
	filters = ENGINE.default_filters()
	filters["query"] = "chợ đêm"
	var by_title := ENGINE.visible(rows, filters)
	_check(out, "filter_query_title", by_title.size() == 1 and str(by_title[0].get("story_id", "")) == "c2")
	filters = ENGINE.default_filters()
	filters["query"] = "HẠ VŨ"
	_check(out, "filter_query_author", ENGINE.visible(rows, filters).size() == 4)
	filters = ENGINE.default_filters()
	filters["format"] = TYPES.FORMAT_NOVEL
	filters["genre"] = "Trinh Thám / Kinh Dị"
	var mixed := ENGINE.visible(rows, filters)
	_check(out, "filter_combined", mixed.size() == 1 and str(mixed[0].get("story_id", "")) == "s1")


func _check_summary(out: Dictionary, now: int) -> void:
	var summary := ENGINE.summary(_rows(now))
	_check(out, "summary_story_count", int(summary.get("story_count", 0)) == 4, summary.get("story_count", 0))
	_check(out, "summary_draft_count", int(summary.get("draft_count", 0)) == 1, summary.get("draft_count", 0))
	_check(out, "summary_reads", int(summary.get("total_reads", 0)) == 223420, summary.get("total_reads", 0))
	var unlocks := ENGINE.unlock_ink_total(2722222.22)
	_check(out, "summary_unlock_gross_ink", is_equal_approx(float(unlocks.get("gross_ink", 0.0)), 2722222.22), unlocks.get("gross_ink", 0.0))
	_check(out, "summary_unlock_gross_pi", is_equal_approx(float(unlocks.get("gross_pi", 0.0)), 27222.22), unlocks.get("gross_pi", 0.0))
	_check(out, "summary_unlock_zero_floor", is_equal_approx(float(ENGINE.unlock_ink_total(-500.0).get("gross_ink", -1.0)), 0.0))


# ---------------------------------------------------------------- xem trước xóa

func _check_preview(out: Dictionary, now: int) -> void:
	var report := StubReport.new()
	report.cases = [_case("s5", true)]
	var preview := ENGINE.delete_preview(StubStore.new(), report, {"id": "s5", "title": "Kẻ Săn Ký Ức"}, _escrow("s5", now), now)
	_check(out, "preview_case_count", int(preview.get("case_count", 0)) == 1, preview.get("case_count", 0))
	_check(out, "preview_open_case", int(preview.get("open_case_count", 0)) == 1, preview.get("open_case_count", 0))
	_check(out, "preview_reporter_count", int(preview.get("reporter_count", 0)) == 2, preview.get("reporter_count", 0))
	_check(out, "preview_reporter_refund", is_equal_approx(float(preview.get("reporter_refund_ink", 0.0)), 40.0), preview.get("reporter_refund_ink", 0.0))
	_check(out, "preview_appeal_refund", is_equal_approx(float(preview.get("appeal_deposit_ink", 0.0)), 100.0), preview.get("appeal_deposit_ink", 0.0))
	_check(out, "preview_escrow_locked", bool(preview.get("escrow_active", false)) and is_equal_approx(float(preview.get("escrow_ink", 0.0)), 1000.0))
	_check(out, "preview_escrow_days", int(preview.get("escrow_days_left", 0)) == 80, preview.get("escrow_days_left", 0))
	_check(out, "preview_escrow_date", not str(preview.get("escrow_refund_date", "")).is_empty())
	var clean := ENGINE.delete_preview(StubStore.new(), StubReport.new(), {"id": "s5", "title": "Kẻ Săn Ký Ức"}, {}, now)
	_check(out, "preview_clean_no_money", int(clean.get("reporter_count", -1)) == 0 and not bool(clean.get("escrow_active", true)))


func _check_warnings(out: Dictionary, now: int) -> void:
	var report := StubReport.new()
	report.cases = [_case("s5", true)]
	var preview := ENGINE.delete_preview(StubStore.new(), report, {"id": "s5", "title": "Kẻ Săn Ký Ức"}, _escrow("s5", now), now)
	var lines: Array = ENGINE.delete_warning(preview)
	var joined := " ".join(lines)
	_check(out, "warning_has_lines", lines.size() >= 3, lines.size())
	_check(out, "warning_full_refund", joined.contains("100%") and not joined.contains("%%"), joined)
	_check(out, "warning_refund_ink", joined.contains("40 INK"), joined)
	_check(out, "warning_appeal_refund", joined.contains("100 INK") and joined.contains("khiếu nại"), joined)
	_check(out, "warning_escrow_1000", joined.contains("1.000 INK"), joined)
	_check(out, "warning_escrow_90_days", joined.contains("90 ngày") and joined.contains("còn 80 ngày"), joined)
	var clean: Array = ENGINE.delete_warning(ENGINE.delete_preview(StubStore.new(), StubReport.new(), {"id": "s5", "title": "Kẻ Săn Ký Ức"}, {}, now))
	var clean_text := " ".join(clean)
	_check(out, "warning_clean_no_reporters", clean_text.contains("không có cọc tố cáo"), clean_text)
	_check(out, "warning_clean_no_escrow", clean_text.contains("không còn ký quỹ"), clean_text)

	var result := {
		"title": "Kẻ Săn Ký Ức", "reporter_count": 2, "refund_ink": 40.0,
		"appeal_refund_ink": 100.0, "escrow_active": true, "escrow_ink": 1000.0, "escrow_days_left": 80
	}
	var text := ENGINE.delete_result_text(result)
	_check(out, "result_text_title", text.contains("Kẻ Săn Ký Ức"), text)
	_check(out, "result_text_reporter_refund", text.contains("40 INK") and text.contains("2 người"), text)
	_check(out, "result_text_appeal_refund", text.contains("100 INK") and text.contains("khiếu nại"), text)
	_check(out, "result_text_escrow_locked", text.contains("1.000 INK") and text.contains("còn 80 ngày"), text)
	_check(out, "result_text_no_placeholder", not text.contains("%%"), text)


# ---------------------------------------------------------------- xóa thật

func _build_state(now: int, user_id: String = "author_havu", report_lock: float = 0.0, appeal_lock: float = 100.0, with_escrow: bool = true) -> Dictionary:
	var store := InMemoryStore.new()
	store.current_account_id = "author_havu"
	store.stories = [{
		"id": "s_del", "slug": "truyen-xoa-thu", "title": "Truyện Xóa Thử",
		"author": AUTHOR, "genre": "Hành động", "status": "Đang ra",
		"format": "NOVEL", "origin": "ORIGINAL_CREATION", "source_language": "vi"
	}]
	store.chapters = [
		{"id": "ch_del_1", "story_id": "s_del", "title": "Chương 1", "body": "Nội dung thử."},
		{"id": "ch_del_2", "story_id": "s_del", "title": "Chương 2", "body": "Nội dung thử."},
		{"id": "ch_keep_1", "story_id": "s_one", "title": "Chương khác", "body": "Giữ nguyên."}
	]
	store.comments = {"ch_del_1": [{"user": "Ngọc Hân", "text": "Hay"}]}
	store.unlocks = {"ch_del_1": true}
	store.read_log = {"ch_del_1": [1]}
	store.progress = {"s_del": 2}
	store.saved = {"s_del": true}
	store.read_stats_data = {"s_del": {"total": 120}}

	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 5000.0
	wallet.locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = report_lock
	wallet.appeal_deposit_locked_leaf = appeal_lock
	wallet.story_escrow_locked_leaf = 1000.0 if with_escrow else 0.0
	wallet.story_escrows = [_escrow("s_del", now)] if with_escrow else []
	wallet.ledger = []

	var report_center := ReportCenterState.new()
	report_center.new_for_test(store, wallet, user_id)
	report_center.cases = [_case("s_del", true)]

	var publish := AuthorPublishState.new(wallet, store, report_center)
	var app := StubApp.new()
	app.store = store
	app.wallet_state = wallet
	app.author_publish = publish
	app.report_center = report_center
	return {"store": store, "wallet": wallet, "report_center": report_center, "publish": publish, "app": app}


func _ink_total(wallet: WalletState) -> float:
	return snappedf(wallet.available_leaf + wallet.report_deposit_locked_leaf + wallet.appeal_deposit_locked_leaf + wallet.story_escrow_locked_leaf + wallet.penalty_fund_leaf, 0.01)


func _check_state_delete(out: Dictionary, now: int) -> void:
	var ctx := _build_state(now)
	var store: InMemoryStore = ctx["store"]
	var wallet: InMemoryWallet = ctx["wallet"]
	var report_center: ReportCenterState = ctx["report_center"]
	var app: StubApp = ctx["app"]
	var before_total := _ink_total(wallet)
	var result: Dictionary = STATE.delete_story(app, "s_del", now)
	_check(out, "state_delete_ok", bool(result.get("ok", false)), result.get("message", ""))
	_check(out, "state_violation_settled", bool(result.get("violation_settled", false)) and int(result.get("violation_case_count", 0)) == 1, result)
	_check(out, "state_message_violation", str(result.get("message", "")).contains("VI PHẠM") and str(result.get("message", "")).contains("1.100 INK"), result.get("message", ""))
	_check(out, "state_reporter_count", int(result.get("reporter_count", 0)) == 2, result.get("reporter_count", 0))
	_check(out, "state_refund_ink", is_equal_approx(float(result.get("refund_ink", 0.0)), 40.0), result.get("refund_ink", 0.0))
	_check(out, "state_credited_own_zero_for_author", is_equal_approx(float(result.get("credited_ink", -1.0)), 0.0), result.get("credited_ink", -1.0))
	_check(out, "state_no_appeal_refund", is_equal_approx(float(result.get("appeal_refund_ink", -1.0)), 0.0), result.get("appeal_refund_ink", 0.0))
	_check(out, "state_forfeit_fund_1100", is_equal_approx(float(result.get("forfeit_fund_ink", 0.0)), 1100.0), result.get("forfeit_fund_ink", 0.0))
	_check(out, "state_available_after", is_equal_approx(wallet.available_leaf, 5000.0), wallet.available_leaf)
	_check(out, "state_report_lock_zero", is_equal_approx(wallet.report_deposit_locked_leaf, 0.0), wallet.report_deposit_locked_leaf)
	_check(out, "state_appeal_forfeited", is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0), wallet.appeal_deposit_locked_leaf)
	_check(out, "state_escrow_lock_zero", is_equal_approx(wallet.story_escrow_locked_leaf, 0.0), wallet.story_escrow_locked_leaf)
	_check(out, "state_penalty_fund_1100", is_equal_approx(wallet.penalty_fund_leaf, 1100.0), wallet.penalty_fund_leaf)
	_check(out, "state_ink_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	_check(out, "state_escrow_inactive_flag", not bool(result.get("escrow_active", false)), result.get("escrow_active", true))
	var escrow: Dictionary = ctx["publish"].escrow_for("s_del")
	_check(out, "state_escrow_record_forfeited", str(escrow.get("status", "")) == PUBLISH_TYPES.STATUS_FORFEITED and bool(escrow.get("violation_deleted", false)) and bool(escrow.get("story_deleted", false)), escrow)
	_check(out, "state_publish_banned", not bool(PENALTY.can_publish_new(ctx["publish"].escrows(), now).get("ok", true)), PENALTY.can_publish_new(ctx["publish"].escrows(), now))
	_check(out, "state_story_removed", store.story_by_id("s_del").is_empty())
	_check(out, "state_chapters_removed", store.chapters_of("s_del").is_empty() and int(result.get("chapters_removed", 0)) == 2, result.get("chapters_removed", 0))
	_check(out, "state_other_chapter_kept", store.chapters.size() == 1 and str(store.chapters[0].get("id", "")) == "ch_keep_1", store.chapters)
	_check(out, "state_side_data_cleared", not store.comments.has("ch_del_1") and not store.unlocks.has("ch_del_1") and not store.progress.has("s_del") and not store.saved.has("s_del") and not store.read_stats_data.has("s_del"))
	var case_data: Dictionary = report_center.cases[0] if not report_center.cases.is_empty() else {}
	_check(out, "state_case_closed", str(case_data.get("stage", "")) == REPORT_TYPES.STAGE_DONE and bool(case_data.get("story_deleted_by_author", false)), case_data.get("stage", ""))
	_check(out, "state_case_verdict_violation", str(case_data.get("final", {}).get("verdict", "")) == REPORT_TYPES.VERDICT_VIOLATION, case_data.get("final", {}))
	_check(out, "state_case_status", str(case_data.get("status", "")) == REPORT_TYPES.STATUS_VIOLATION, case_data.get("status", ""))
	var reporters: Array = case_data.get("reporters", [])
	var all_settled := reporters.size() == 3
	for raw in reporters:
		if typeof(raw) == TYPE_DICTIONARY and not bool((raw as Dictionary).get("settled", false)):
			all_settled = false
	_check(out, "state_reporters_settled", all_settled, reporters)
	var appeal: Dictionary = case_data.get("appeal", {})
	_check(out, "state_appeal_settled_forfeit", bool(appeal.get("settled", false)) and not bool(appeal.get("refunded", false)) and str(appeal.get("state", "")) == REPORT_TYPES.APPEAL_NOT_FILED, appeal)
	var ledger_types: Array = []
	for entry in report_center.ledger:
		if typeof(entry) == TYPE_DICTIONARY:
			ledger_types.append(str(entry.get("kind", "")))
	_check(out, "state_ledger_forfeit", ledger_types.has("story_escrow_forfeit") and ledger_types.has("appeal_forfeit") and ledger_types.has("story_deleted"), ledger_types)
	var again: Dictionary = STATE.delete_story(app, "s_del", now)
	_check(out, "state_second_delete_fails", not bool(again.get("ok", true)), again.get("message", ""))
	_check(out, "state_ink_still_conserved", is_equal_approx(_ink_total(wallet), before_total))


## Ví của chính người tố cáo: vụ đã chốt VI PHẠM vẫn hoàn cọc 20 INK về INK
## khả dụng (tiền đã khóa thật), không in thêm; phần tịch thu thiếu hụt thành
## nợ đối soát vì ví tác giả không truy cập được từ phiên này.
func _check_reporter_wallet_refund(out: Dictionary, now: int) -> void:
	var ctx := _build_state(now, "reader_demo", 20.0, 0.0, false)
	var wallet: InMemoryWallet = ctx["wallet"]
	var before_total := _ink_total(wallet)
	var result: Dictionary = STATE.delete_story(ctx["app"], "s_del", now)
	_check(out, "reporter_delete_ok", bool(result.get("ok", false)), result.get("message", ""))
	_check(out, "reporter_violation_settled", bool(result.get("violation_settled", false)), result)
	_check(out, "reporter_credited_20", is_equal_approx(float(result.get("credited_ink", 0.0)), 20.0), result.get("credited_ink", 0.0))
	_check(out, "reporter_refund_total_40", is_equal_approx(float(result.get("refund_ink", 0.0)), 40.0), result.get("refund_ink", 0.0))
	_check(out, "reporter_available_5020", is_equal_approx(wallet.available_leaf, 5020.0), wallet.available_leaf)
	_check(out, "reporter_lock_zero", is_equal_approx(wallet.report_deposit_locked_leaf, 0.0), wallet.report_deposit_locked_leaf)
	_check(out, "reporter_no_escrow", not bool(result.get("escrow_active", true)) and is_equal_approx(wallet.story_escrow_locked_leaf, 0.0))
	_check(out, "reporter_ink_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	var message := str(result.get("message", ""))
	_check(out, "reporter_message_no_escrow", not message.contains("Ký quỹ"), message)


## Vụ CÒN gom tố cáo (chưa chốt vi phạm): xóa phải hoàn 100% cọc tố cáo + cọc
## khiếu nại về chính ví tác giả, ký quỹ 1.000 INK vẫn khóa đủ 90 ngày, không tịch thu.
func _check_plain_delete(out: Dictionary, now: int) -> void:
	var ctx := _build_state(now)
	var store: InMemoryStore = ctx["store"]
	var wallet: InMemoryWallet = ctx["wallet"]
	var report_center: ReportCenterState = ctx["report_center"]
	var app: StubApp = ctx["app"]
	# Hạ vụ về cửa thu thập, chưa có kết luận vi phạm, nhưng đã khóa cọc khiếu nại.
	var case_data: Dictionary = report_center.cases[0]
	case_data["stage"] = REPORT_TYPES.STAGE_COLLECT
	case_data["status"] = REPORT_TYPES.STATUS_COLLECTING
	report_center.cases = [case_data]
	var before_total := _ink_total(wallet)
	var result: Dictionary = STATE.delete_story(app, "s_del", now)
	_check(out, "plain_delete_ok", bool(result.get("ok", false)), result.get("message", ""))
	_check(out, "plain_no_violation", not bool(result.get("violation_settled", false)), result)
	_check(out, "plain_no_forfeit", is_equal_approx(float(result.get("forfeit_fund_ink", -1.0)), 0.0), result.get("forfeit_fund_ink", 0.0))
	_check(out, "plain_appeal_refunded", is_equal_approx(float(result.get("appeal_refund_ink", 0.0)), 100.0) and is_equal_approx(wallet.available_leaf, 5100.0), [result.get("appeal_refund_ink", 0.0), wallet.available_leaf])
	_check(out, "plain_escrow_still_locked", is_equal_approx(wallet.story_escrow_locked_leaf, 1000.0), wallet.story_escrow_locked_leaf)
	_check(out, "plain_no_penalty", is_equal_approx(wallet.penalty_fund_leaf, 0.0), wallet.penalty_fund_leaf)
	_check(out, "plain_escrow_active_flag", bool(result.get("escrow_active", false)) and int(result.get("escrow_days_left", 0)) == 80, result)
	_check(out, "plain_ink_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	_check(out, "plain_story_removed", store.story_by_id("s_del").is_empty())
	var escrow: Dictionary = ctx["publish"].escrow_for("s_del")
	_check(out, "plain_escrow_safe_deleted", str(escrow.get("status", "")) == PUBLISH_TYPES.STATUS_SAFE and bool(escrow.get("story_deleted", false)), escrow)
	var case_after: Dictionary = report_center.cases[0]
	_check(out, "plain_case_no_verdict", str(case_after.get("final", {}).get("verdict", "")) == "", case_after.get("final", {}))
	_check(out, "plain_case_status_cleared", str(case_after.get("status", "")).contains("đã xóa"), case_after.get("status", ""))
