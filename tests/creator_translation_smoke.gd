extends RefCounted

## Kiểm thử tab Dịch thuật trong Sáng tác (góc nhìn tác giả) của InkBay:
## - tác phẩm khóa định dạng, nguồn gốc, ngôn ngữ gốc, thể loại, số bản dịch;
## - bản dịch chính thức tối đa 1 dịch giả/ngôn ngữ, doanh thu khóa 90 ngày,
##   bản dịch bị tố cáo mở đúng luồng chấm dứt hợp đồng;
## - hàng chờ 30 ngày giữ nguyên kết quả đánh giá, cọc 200 INK chốt đúng 1 lần,
##   quá hạn thì xóa khỏi hàng chờ và hoàn đủ 200 INK;
## - hết hàng chờ thì bắt buộc đăng tin mới kèm bài test (NOVEL 200-500 từ,
##   COMIC đúng 10 ảnh đạt chuẩn kích thước);
## - kinh tế khép kín 100 INK = 1 Pi, không in thêm INK.
## Chỉ dùng NetStore/Ví trong bộ nhớ: không đọc ghi user:// và không phát sinh INK.

const ENGINE := preload("res://scripts/creator_translation_engine.gd")
const STATE := preload("res://scripts/author_translation_state.gd")
const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const CREATOR_OVERVIEW_STATE := preload("res://scripts/creator_overview_state.gd")
const DATA := preload("res://scripts/author_translation_data.gd")
const COMIC_ENGINE := preload("res://scripts/comic_engine.gd")
const COMIC_TYPES := preload("res://scripts/comic_types.gd")
const EXPLORE_TYPES := preload("res://scripts/explore_types.gd")

const AUTHOR := "Hạ Vũ"
const STORY_ID := "s1"
const STORY_TITLE := "Người Giữ Đèn Biển"
const COMIC_ID := "c2"
const EMPTY_MESSAGE := "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."


class InMemoryStore extends NetStore:
	func _save() -> void:
		pass

	func _load_save() -> void:
		pass


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class InMemoryComicState extends ComicState:
	func _load() -> void:
		pass


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_money(out)
	var ctx := _build()
	_check_story_options(out, ctx)
	_check_official(out, ctx)
	_check_waitlist(out, ctx)
	_check_select(out, ctx)
	_check_quality_termination(out)
	_check_expiry_and_new_job(out)
	_check_comic(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _build() -> Dictionary:
	var store := InMemoryStore.new()
	var wallet := _wallet(store)
	var comic := _comic(store, wallet)
	var hub := STATE.ensure(store, AUTHOR)
	RECRUITMENT.ensure(store, AUTHOR)
	CREATOR_OVERVIEW_STATE.ensure_quality_demo(store, AUTHOR)
	ENGINE.ensure_waitlist_demo(store, AUTHOR)
	hub = STATE.ensure(store, AUTHOR)
	return {"store": store, "wallet": wallet, "comic": comic, "hub": hub}


func _wallet(store: NetStore) -> WalletState:
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 6000.0
	wallet.locked_leaf = 0.0
	wallet.reserve_leaf = 0.0
	wallet.translator_application_locked_leaf = 0.0
	wallet.translator_application_stakes = {}
	wallet.recruitment_pool_locked_leaf = 0.0
	wallet.recruitment_pool_stakes = {}
	wallet.story_escrow_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _comic(store: NetStore, wallet: WalletState) -> ComicState:
	var comic := InMemoryComicState.new()
	comic.persist_enabled = false
	comic.initialize(store, wallet, null)
	return comic


func _check_money(out: Dictionary) -> void:
	_check(out, "rate_100_ink_1_pi", is_equal_approx(ENGINE.pi_of(100.0), 1.0))
	_check(out, "rate_200_ink_2_pi", is_equal_approx(ENGINE.pi_of(200.0), 2.0))
	var note := ENGINE.economy_note()
	_check(out, "economy_note_rate", note.contains("100 INK = 1 Pi"))
	_check(out, "economy_note_no_mint", note.contains("không in INK"))
	var rows := ENGINE.wallet_rows({
		"available": 8600.0,
		"locked_total": 3200.0,
		"locked_breakdown": [
			{"key": "story", "ink": 1000.0},
			{"key": "translation", "ink": 1400.0},
			{"key": "translator", "ink": 200.0},
			{"key": "appeal", "ink": 600.0}
		]
	})
	_check(out, "wallet_available_pi", is_equal_approx(float(rows.get("available_pi", 0.0)), 86.0))
	_check(out, "wallet_locked_pi", is_equal_approx(float(rows.get("locked_pi", 0.0)), 32.0))
	_check(out, "wallet_locked_90_ink", is_equal_approx(float(rows.get("locked_90_ink", 0.0)), 2400.0))
	_check(out, "wallet_locked_90_pi", is_equal_approx(float(rows.get("locked_90_pi", 0.0)), 24.0))
	_check(out, "wallet_available_text", str(rows.get("available_text", "")).ends_with(" INK"))


func _check_story_options(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var options: Array = ENGINE.story_options(store, null, null, AUTHOR, hub, ctx["comic"])
	_check(out, "story_options_present", options.size() >= 3, "count=%d" % options.size())
	var s1 := ENGINE.story_option_by_id(options, STORY_ID)
	_check(out, "story_s1_found", not s1.is_empty())
	_check(out, "story_s1_media_novel", str(s1.get("media", "")) == ENGINE.MEDIA_NOVEL)
	_check(out, "story_s1_format_locked", str(s1.get("format_locked_text", "")).contains("định dạng đã khóa"))
	_check(out, "story_s1_origin_original", str(s1.get("origin_label", "")) == "Tự sáng tác")
	_check(out, "story_s1_original_language", str(s1.get("original_language_label", "")) == "Tiếng Việt")
	_check(out, "story_s1_standard_genre", EXPLORE_TYPES.GENRES.has(str(s1.get("genre", ""))), str(s1.get("genre", "")))
	_check(out, "story_s1_chapters", int(s1.get("chapters", 0)) > 0)
	var language_count := int(s1.get("translation_count", -1))
	_check(out, "story_s1_translation_count", language_count >= 2 and str(s1.get("translation_text", "")) == "%d bản dịch" % language_count, str(s1.get("translation_text", "")))
	var s5 := ENGINE.story_option_by_id(options, "s5")
	_check(out, "story_s5_origin_transparent", str(s5.get("origin_label", "")) in ["Tự sáng tác", "Nguồn Web2"], str(s5.get("origin_label", "")))
	var c2 := ENGINE.story_option_by_id(options, COMIC_ID)
	_check(out, "story_c2_media_comic", str(c2.get("media", "")) == ENGINE.MEDIA_COMIC)
	_check(out, "story_c2_format_locked", str(c2.get("format_locked_text", "")).contains("COMIC"))
	var chapters := ENGINE.chapter_options(store, STORY_ID)
	_check(out, "chapter_options_match", chapters.size() == int(s1.get("chapters", 0)))
	_check(out, "chapter_options_label", not chapters.is_empty() and str((chapters[0] as Dictionary).get("label", "")).begins_with("Chương 1"))


func _check_official(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = RECRUITMENT.author_quality_cases(store, AUTHOR)
	var rows: Array = ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, cases, ctx["comic"])
	_check(out, "official_rows_present", rows.size() >= 2, "rows=%d" % rows.size())
	var seen := {}
	var unique := true
	var lock_ok := true
	var split_ok := true
	var progress_ok := true
	for raw in rows:
		var row: Dictionary = raw
		var language := str(row.get("language", ""))
		if seen.has(language):
			unique = false
		seen[language] = true
		if int(row.get("lock_days", 0)) != 90 or not str(row.get("lock_text", "")).contains("90 ngày"):
			lock_ok = false
		if not str(row.get("split_text", "")).contains("60 / 30 / 10%"):
			split_ok = false
		if not str(row.get("progress_text", "")).contains("chương") or float(row.get("progress_pct", -1.0)) < 0.0:
			progress_ok = false
	_check(out, "official_one_translator_per_language", unique)
	_check(out, "official_revenue_lock_90_days", lock_ok)
	_check(out, "official_split_60_30_10", split_ok)
	_check(out, "official_progress_text", progress_ok)
	var en := _official(rows, "en")
	_check(out, "official_en_found", not en.is_empty())
	_check(out, "official_en_translator", str(en.get("translator", "")) == "Mộc Lam", str(en.get("translator", "")))
	_check(out, "official_en_has_warning", bool(en.get("has_warning", false)))
	_check(out, "official_en_can_terminate", bool(en.get("can_terminate", false)))
	_check(out, "official_en_quality_meta", str(en.get("quality_meta", "")).contains("Chương 3"), str(en.get("quality_meta", "")))
	_check(out, "official_en_quality_note", str(en.get("quality_note", "")).contains("dịch máy"))
	_check(out, "official_en_locked_revenue", float(en.get("locked_ink", 0.0)) > 0.0)
	var ko := _official(rows, "ko")
	_check(out, "official_ko_clean", not ko.is_empty() and not bool(ko.get("has_warning", true)) and not bool(ko.get("can_terminate", true)))


func _check_waitlist(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = RECRUITMENT.author_quality_cases(store, AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	_check(out, "waitlist_groups_present", not groups.is_empty())
	var seen := {}
	var unique := true
	for raw in groups:
		var code := str((raw as Dictionary).get("language", ""))
		if seen.has(code):
			unique = false
		seen[code] = true
	_check(out, "waitlist_one_group_per_language", unique)
	var zh := _group(groups, "zh")
	_check(out, "waitlist_zh_group", not zh.is_empty())
	_check(out, "waitlist_zh_count", int(zh.get("waitlist_count", 0)) == 1 and int(zh.get("selectable_count", 0)) == 1)
	_check(out, "waitlist_zh_not_empty", not bool(zh.get("is_empty", true)))
	var candidate := _candidate(zh, "Lâm Tuyết")
	_check(out, "waitlist_candidate_found", not candidate.is_empty())
	_check(out, "waitlist_candidate_selectable", bool(candidate.get("can_select", false)))
	_check(out, "waitlist_candidate_days", str(candidate.get("days_text", "")).contains("30"))
	_check(out, "waitlist_candidate_deposit", str(candidate.get("deposit_text", "")).contains("200 INK"))
	var evaluation: Dictionary = candidate.get("evaluation", {})
	_check(out, "waitlist_eval_has_scores", bool(evaluation.get("has_scores", false)))
	_check(out, "waitlist_eval_preserved", bool(evaluation.get("preserved", false)))
	_check(out, "waitlist_eval_median", is_equal_approx(float(evaluation.get("median", 0.0)), 4.4))
	_check(out, "waitlist_eval_fidelity", is_equal_approx(float(evaluation.get("fidelity", 0.0)), 4.6))
	_check(out, "waitlist_eval_naturalness", is_equal_approx(float(evaluation.get("naturalness", 0.0)), 4.4))
	_check(out, "waitlist_eval_voice", is_equal_approx(float(evaluation.get("voice", 0.0)), 4.2))
	_check(out, "waitlist_eval_no_machine", is_equal_approx(float(evaluation.get("no_machine", 0.0)), 4.8))
	_check(out, "waitlist_eval_reviewers", int(evaluation.get("review_count", 0)) == 5)
	_check(out, "waitlist_eval_comments", int(evaluation.get("comments", 0)) == 5)
	_check(out, "waitlist_eval_lines", (evaluation.get("lines", []) as Array).size() == 3)
	var en := _group(groups, "en")
	_check(out, "waitlist_en_has_official", bool(en.get("has_official", false)) and str(en.get("official_translator", "")) == "Mộc Lam")
	var en_blocked := true
	for raw in en.get("candidates", []):
		if bool((raw as Dictionary).get("can_select", false)):
			en_blocked = false
	_check(out, "waitlist_official_blocks_second_translator", en_blocked)
	var lam := _candidate(en, "Lam Vũ")
	_check(out, "waitlist_pending_has_countdown", not lam.is_empty() and str(lam.get("days_text", "")).contains("/30 ngày"), str(lam.get("days_text", "")))
	_check(out, "waitlist_counts_include_pending", int(en.get("waitlist_count", 0)) >= 1 and int(en.get("selectable_count", 0)) == 0,
		"queue=%d select=%d" % [int(en.get("waitlist_count", 0)), int(en.get("selectable_count", 0))])
	var zero_eval := ENGINE.evaluation_of({"report": {"median_score": 3.0, "n_reviews": 0, "decision": "Cần xử"}})
	_check(out, "evaluation_zero_reviews_no_scores", not bool(zero_eval.get("has_scores", true)))
	var no_valid_eval := ENGINE.evaluation_of({"report": {"median_score": 3.5, "n_reviews": 4, "k_valid": 0, "decision": "Cần sửa"}})
	_check(out, "evaluation_no_valid_votes_no_scores", not bool(no_valid_eval.get("has_scores", true)) and int(no_valid_eval.get("valid_reviews", -1)) == 0)
	var truc := _candidate(en, "Trúc Anh")
	if not truc.is_empty():
		var truc_eval: Dictionary = truc.get("evaluation", {})
		_check(out, "demo_scores_never_fake_zero", not bool(truc_eval.get("has_scores", false)) or (float(truc_eval.get("fidelity", 0.0)) > 0.0 and float(truc_eval.get("no_machine", 0.0)) > 0.0),
			"fidelity=%s no_machine=%s" % [truc_eval.get("fidelity", 0.0), truc_eval.get("no_machine", 0.0)])
	_check(out, "waitlist_test_rule_novel", str(ENGINE.test_rule_text(ENGINE.MEDIA_NOVEL)).contains("200–500"))


func _check_select(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = RECRUITMENT.author_quality_cases(store, AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	var zh := _group(groups, "zh")
	var row := _candidate(zh, "Lâm Tuyết")
	var wallet_before := wallet.ink_on_hand()
	var pot_before := _review_pot(store)
	var result: Dictionary = ENGINE.select_candidate(store, AUTHOR, row, wallet, ctx["comic"])
	_check(out, "select_ok", bool(result.get("ok", false)), str(result.get("message", "")))
	_check(out, "select_from_waitlist", bool(result.get("from_waitlist", false)))
	_check(out, "select_deposit_200", is_equal_approx(float(result.get("deposit_ink", 0.0)), 200.0))
	_check(out, "select_wallet_untouched", is_equal_approx(wallet.ink_on_hand(), wallet_before))
	_check(out, "select_no_ink_printed", is_equal_approx(_review_pot(store), pot_before))
	var session: Dictionary = RECRUITMENT.session_for_application(store, ENGINE.DEMO_WAITLIST_APPLICATION)
	_check(out, "select_session_accepted", str(session.get("status", "")) == ENGINE.STATUS_ACCEPTED, str(session.get("status", "")))
	_check(out, "select_session_from_waitlist", bool(session.get("selected_from_waitlist", false)) and bool(session.get("deposit_committed", false)))
	var preserved: Dictionary = session.get("preserved_report", {})
	_check(out, "select_keeps_report", is_equal_approx(float(preserved.get("median_score", 0.0)), 4.4))
	_check(out, "select_contract_active", str((result.get("contract", {}) as Dictionary).get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT")
	var registered := false
	for raw in store.translator.get("author_translations", []):
		var translation: Dictionary = raw
		if str(translation.get("story_id", "")) == STORY_ID and str(translation.get("code", "")) == "zh":
			registered = true
	_check(out, "select_registers_translation", registered)
	var official_after: Array = ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, RECRUITMENT.author_quality_history(store, AUTHOR), ctx["comic"])
	_check(out, "select_keeps_other_official_en", str(_official(official_after, "en").get("translator", "")) == "Mộc Lam", str(_official(official_after, "en").get("translator", "")))
	_check(out, "select_keeps_other_official_ko", str(_official(official_after, "ko").get("translator", "")) == "Jin Park", str(_official(official_after, "ko").get("translator", "")))
	_check(out, "select_keeps_hub_jobs", (hub.get("jobs", []) as Array).size() >= 2, str((hub.get("jobs", []) as Array).size()))
	groups = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	zh = _group(groups, "zh")
	_check(out, "select_language_now_official", bool(zh.get("has_official", false)) and int(zh.get("selectable_count", 0)) == 0)
	var again: Dictionary = ENGINE.select_candidate(store, AUTHOR, row, wallet, ctx["comic"])
	_check(out, "select_second_translator_blocked", not bool(again.get("ok", true)) and str(again.get("code", "")) in ["language_taken", "not_ready"], str(again.get("code", "")))
	_check(out, "select_blocked_wallet_untouched", is_equal_approx(wallet.ink_on_hand(), wallet_before))


func _check_quality_termination(out: Dictionary) -> void:
	var ctx := _build()
	var store: NetStore = ctx["store"]
	var hub: Dictionary = ctx["hub"]
	var cases: Array = RECRUITMENT.author_quality_cases(store, AUTHOR)
	var en := _official(ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, cases, ctx["comic"]), "en")
	var case_id := str((en.get("quality_case", {}) as Dictionary).get("id", ""))
	_check(out, "quality_case_present", not case_id.is_empty())
	var decision: Dictionary = RECRUITMENT.author_quality_decision(store, AUTHOR, case_id, true, "Dịch máy nhiều chương, chấm dứt hợp đồng.")
	_check(out, "quality_termination_ok", bool(decision.get("ok", false)), str(decision.get("message", "")))
	var after := _official(ENGINE.official_rows(store, AUTHOR, hub, STORY_ID, RECRUITMENT.author_quality_history(store, AUTHOR), ctx["comic"]), "en")
	_check(out, "quality_row_terminated", bool(after.get("terminated", false)))
	_check(out, "quality_row_status_text", str(after.get("status", "")).contains("chấm dứt"), str(after.get("status", "")))
	_check(out, "quality_row_cannot_terminate_again", not bool(after.get("can_terminate", true)))
	var contract_status := ""
	for raw in store.translator.get("translator_contracts", []):
		var contract: Dictionary = raw
		if str(contract.get("id", "")) == str(after.get("contract_id", "")):
			contract_status = str(contract.get("status", ""))
	_check(out, "quality_contract_terminated", contract_status == "TERMINATED_QUALITY_BREACH", contract_status)
	var no_refund := false
	for raw in RECRUITMENT.ensure(store, AUTHOR).get("quality_cases", {}).values():
		var case_data: Dictionary = raw
		if str(case_data.get("id", "")) == case_id:
			no_refund = is_equal_approx(float(case_data.get("chapter_refund_ink", -1.0)), 0.0) and not bool(case_data.get("reader_refunded", true))
	_check(out, "quality_no_chapter_refund", no_refund)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, RECRUITMENT.author_quality_history(store, AUTHOR), ctx["comic"])
	var en_group := _group(groups, "en")
	_check(out, "quality_reopens_language", not bool(en_group.get("has_official", true)))
	_check(out, "quality_group_note_reopens", not str(en_group.get("note", "")).contains("đã có 1 dịch giả chính thức"), str(en_group.get("note", "")))
	var options: Array = ENGINE.story_options(store, null, null, AUTHOR, hub, ctx["comic"])
	var option := ENGINE.story_option_by_id(options, STORY_ID)
	_check(out, "quality_story_option_counts_one", int(option.get("translation_count", -1)) == 1, str(option.get("translation_text", "")))
	var en_listed := false
	for language in option.get("translation_languages", []):
		if str((language as Dictionary).get("code", "")) == "en":
			en_listed = true
	_check(out, "quality_hub_language_removed", not en_listed)


func _check_expiry_and_new_job(out: Dictionary) -> void:
	var ctx := _build()
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var hub: Dictionary = ctx["hub"]
	var application_id := ENGINE.DEMO_WAITLIST_APPLICATION
	var stake: Dictionary = wallet.stake_translator_application(application_id, STORY_TITLE)
	_check(out, "expiry_demo_stake_ok", bool(stake.get("ok", false)), str(stake.get("message", "")))
	_check(out, "expiry_demo_stake_200", is_equal_approx(wallet.locked_leaf, 200.0) and is_equal_approx(wallet.available_leaf, 5800.0))
	var hand_before := wallet.ink_on_hand()
	var result: Dictionary = ENGINE.run_waitlist_sweep(store, wallet, null)
	_check(out, "expiry_sweep_hit", int(result.get("count", 0)) >= 1)
	var demo_entry: Dictionary = _expired_novel(result.get("novel_expired", []), application_id)
	_check(out, "expiry_demo_refunded", not demo_entry.is_empty() and bool(demo_entry.get("refunded", false)))
	_check(out, "expiry_demo_refund_200", is_equal_approx(float(demo_entry.get("refund_ink", 0.0)), 200.0))
	_check(out, "expiry_wallet_refunded", is_equal_approx(wallet.available_leaf, 6000.0) and is_equal_approx(wallet.locked_leaf, 0.0))
	_check(out, "expiry_no_ink_printed", is_equal_approx(wallet.ink_on_hand(), hand_before))
	var cases: Array = RECRUITMENT.author_quality_cases(store, AUTHOR)
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	var zh := _group(groups, "zh")
	_check(out, "expiry_group_empty", bool(zh.get("is_empty", false)) and int(zh.get("selectable_count", 0)) == 0)
	_check(out, "expiry_requires_new_job", bool(zh.get("requires_new_job", false)))
	_check(out, "expiry_message", str(zh.get("message", "")) == EMPTY_MESSAGE, str(zh.get("message", "")))
	var expired_row := _candidate(zh, "Lâm Tuyết")
	_check(out, "expiry_row_status", str(expired_row.get("status", "")) == ENGINE.STATUS_EXPIRED)
	_check(out, "expiry_row_days_text", str(expired_row.get("days_text", "")).contains("30 ngày"))
	_check(out, "expiry_row_not_selectable", not bool(expired_row.get("can_select", true)))
	_check(out, "expiry_group_note_refund", str(zh.get("note", "")).contains("hoàn đủ 200 INK"), str(zh.get("note", "")))
	var en_after := _group(groups, "en")
	var lam_after := _candidate(en_after, "Lam Vũ")
	_check(out, "expiry_expires_pending_author_candidates", str(lam_after.get("status", "")) == ENGINE.STATUS_EXPIRED, str(lam_after.get("status", "")))
	_check(out, "expiry_counts_pending_author_candidates", int(en_after.get("expired_count", 0)) >= 1, str(en_after.get("expired_count", 0)))
	var short_payload := _job_payload(_words(50), "zh")
	var short_result: Dictionary = STATE.create_job(store, AUTHOR, short_payload)
	_check(out, "new_job_rejects_short_test", not bool(short_result.get("ok", true)) and str(short_result.get("message", "")).contains("200"))
	var excerpt := DATA.excerpt_from_story(store, STORY_ID)
	var payload := _job_payload(excerpt, "zh")
	var wallet_before := wallet.ink_on_hand()
	var created: Dictionary = STATE.create_job(store, AUTHOR, payload)
	_check(out, "new_job_ok", bool(created.get("ok", false)), str(created.get("message", "")))
	var job: Dictionary = created.get("job", {})
	_check(out, "new_job_story", str(job.get("story_id", "")) == STORY_ID)
	_check(out, "new_job_languages", str(job.get("source_language", "")) == "vi" and str(job.get("target_language", "")) == "zh")
	_check(out, "new_job_test_in_range", int(ENGINE.novel_test_check(str(job.get("sample_source", ""))).get("words", 0)) >= 200)
	_check(out, "new_job_split", is_equal_approx(float(job.get("author_pct", 0.0)), 60.0) and is_equal_approx(float(job.get("translator_pct", 0.0)), 30.0) and is_equal_approx(float(job.get("platform_pct", 0.0)), 10.0))
	_check(out, "new_job_no_wallet_change", is_equal_approx(wallet.ink_on_hand(), wallet_before))
	groups = ENGINE.waitlist_groups(store, AUTHOR, STORY_ID, hub, cases, ctx["comic"])
	zh = _group(groups, "zh")
	_check(out, "new_job_makes_queue_recruiting", bool(zh.get("recruiting", false)) and not bool(zh.get("requires_new_job", true)), str(zh.get("note", "")))


func _check_comic(out: Dictionary) -> void:
	var store := InMemoryStore.new()
	var wallet := _wallet(store)
	var comic := _comic(store, wallet)
	var hub: Dictionary = STATE.ensure(store, AUTHOR)
	RECRUITMENT.ensure(store, AUTHOR)
	_check(out, "comic_test_rule_images", str(ENGINE.test_rule_text(ENGINE.MEDIA_COMIC)).contains("10 ảnh"))
	_check(out, "comic_test_rule_lines", (ENGINE.test_rule_lines(ENGINE.MEDIA_COMIC) as Array).size() >= 2)
	comic.applications.clear()
	comic.accepted.clear()
	var groups: Array = ENGINE.waitlist_groups(store, AUTHOR, COMIC_ID, hub, [], comic)
	var en := _group(groups, "en")
	_check(out, "comic_group_present", not en.is_empty())
	_check(out, "comic_group_media", str(en.get("media", "")) == ENGINE.MEDIA_COMIC)
	_check(out, "comic_group_empty", bool(en.get("is_empty", false)) and int(en.get("selectable_count", 0)) == 0)
	_check(out, "comic_group_requires_new_job", bool(en.get("requires_new_job", false)) and str(en.get("message", "")) == EMPTY_MESSAGE)
	var images: Array = store.comic_chapter_images(COMIC_ID, 1)
	var valid_ids: Array = []
	var invalid_id := ""
	for raw in images:
		var image: Dictionary = raw
		if bool(COMIC_ENGINE.validate_image(image, COMIC_TYPES.SPEC).get("ok", false)):
			if valid_ids.size() < 10:
				valid_ids.append(str(image.get("id", "")))
		else:
			invalid_id = str(image.get("id", ""))
	_check(out, "comic_chapter_10_valid", valid_ids.size() == 10 and not invalid_id.is_empty(), "valid=%d" % valid_ids.size())
	_check(out, "comic_9_images_blocked", not bool(ENGINE.comic_test_check(images, valid_ids.slice(0, 9)).get("ok", true)))
	_check(out, "comic_10_images_ok", bool(ENGINE.comic_test_check(images, valid_ids).get("ok", false)))
	var eleven := valid_ids.duplicate()
	eleven.append(invalid_id)
	_check(out, "comic_11_images_blocked", not bool(ENGINE.comic_test_check(images, eleven).get("ok", true)))
	var mixed := valid_ids.duplicate()
	mixed[9] = invalid_id
	var mixed_check := ENGINE.comic_test_check(images, mixed)
	_check(out, "comic_wrong_size_blocked", not bool(mixed_check.get("ok", true)) and str(mixed_check.get("message", "")).contains("chưa đạt chuẩn kích thước"), str(mixed_check.get("message", "")))
	var stray := valid_ids.duplicate()
	stray[9] = "khong-thuoc-chuong"
	_check(out, "comic_missing_image_blocked", not bool(ENGINE.comic_test_check(images, stray).get("ok", true)))
	_check(out, "comic_set_selection_ok", bool(comic.set_selection(COMIC_ID, 1, valid_ids).get("ok", false)))
	_check(out, "comic_set_selection_blocks_wrong_size", not bool(comic.set_selection(COMIC_ID, 1, mixed).get("ok", true)))
	var now := comic.now()
	comic.applications.push_front({
		"id": "capp_expire_check", "post_id": "cp_%s_en" % COMIC_ID,
		"story_id": COMIC_ID, "story_title": "Chợ Đêm Vỉa Hè", "author": AUTHOR,
		"language": "en", "language_name": "English", "applicant": "Ngọc Hân",
		"applicant_id": "reader_demo", "pen_name": "Ngọc Hân", "test_image_count": 10,
		"note": "Bài test 10 ảnh hợp lệ để kiểm tra hoàn cọc quá hạn.",
		"status": COMIC_TYPES.STATUS_WAITLISTED, "mine": true,
		"applied_at": now - 40 * 86400, "decided_at": 0,
		"waitlist_started_at": now - 31 * 86400, "waitlist_until": now - 86400, "refunded_at": 0,
		"deposit_ink": 200.0, "deposit_consumed": false, "has_translator_badge": false
	})
	_check(out, "comic_stake_ok", bool(wallet.stake_translator_application("capp_expire_check", "Chợ Đêm Vỉa Hè").get("ok", false)))
	var hand_before := wallet.ink_on_hand()
	var sweep: Dictionary = ENGINE.run_waitlist_sweep(store, wallet, comic)
	var expired: Array = sweep.get("comic_expired", [])
	var refunded := 0.0
	for raw in expired:
		refunded += float((raw as Dictionary).get("refunded_ink", 0.0))
	_check(out, "comic_expiry_refund_200", is_equal_approx(refunded, 200.0), "refunded=%s" % str(refunded))
	_check(out, "comic_expiry_no_ink_printed", is_equal_approx(wallet.ink_on_hand(), hand_before))
	_check(out, "comic_expiry_wallet_restored", is_equal_approx(wallet.available_leaf, 6000.0) and is_equal_approx(wallet.locked_leaf, 0.0))
	groups = ENGINE.waitlist_groups(store, AUTHOR, COMIC_ID, hub, [], comic)
	en = _group(groups, "en")
	_check(out, "comic_expiry_requires_new_job", bool(en.get("is_empty", false)) and bool(en.get("requires_new_job", false)))


func _job_payload(sample: String, language: String) -> Dictionary:
	return {
		"story_id": STORY_ID,
		"chapter_start": 1,
		"chapter_end": 1,
		"source_language": "vi",
		"target_language": language,
		"sample_source": sample,
		"criteria": ["Sát nghĩa & mạch truyện", "Văn phong tự nhiên"],
		"author_pct": 60.0,
		"translator_pct": 30.0,
		"platform_pct": 10.0,
		"allow_negotiation": false,
		"unlock_price_leaf": 10.0,
		"weekly_pace": "Tối thiểu 2 chương/tuần",
		"deadline": "30/12/2026",
		"blind_review": true
	}


func _words(count: int) -> String:
	var parts: PackedStringArray = []
	for index in range(count):
		parts.append("chữ")
	return " ".join(parts)


func _official(rows: Array, language: String) -> Dictionary:
	for raw in rows:
		if str((raw as Dictionary).get("language", "")) == language:
			return raw
	return {}


func _group(groups: Array, language: String) -> Dictionary:
	for raw in groups:
		if str((raw as Dictionary).get("language", "")) == language:
			return raw
	return {}


func _candidate(group: Dictionary, pen_name: String) -> Dictionary:
	for raw in group.get("candidates", []):
		if str((raw as Dictionary).get("pen_name", "")) == pen_name:
			return raw
	return {}


func _expired_novel(entries: Array, application_id: String) -> Dictionary:
	for raw in entries:
		if str((raw as Dictionary).get("application_id", "")) == application_id:
			return raw
	return {}


func _review_pot(store: NetStore) -> float:
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	var total := float(state.get("treasury_leaf", 0.0))
	for value in state.get("reviewer_balances", {}).values():
		total += float(value)
	return snappedf(total, 0.01)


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
