extends RefCounted

## Smoke test cho Trung tâm Dịch giả (góc nhìn Độc giả & Dịch giả) của InkBay.
## - Engine thuần: nhãn định dạng/nguồn gốc/ngôn ngữ gốc/thể loại, bộ lọc, tiến độ.
## - Kết quả đánh giá của hàng chờ được giữ nguyên, không đánh giá lại.
## - Cổng chứng chỉ ACTIVE, cấm tự dịch, cọc đúng 200 INK từ INK khả dụng.
## - Khiếu nại 100 INK: thắng hoàn đủ + gỡ cảnh báo; thua tịch thu + giữ cảnh báo.
## Chỉ dùng NetStore/Ví trong bộ nhớ: không đọc ghi user:// và không phát sinh INK.

const PORTAL := preload("res://scripts/translator_portal_engine.gd")
const RECRUIT := preload("res://scripts/recruitment_flow_state.gd")
const TYPES := preload("res://scripts/recruitment_flow_types.gd")
const MARKET := preload("res://scripts/translator_marketplace_engine.gd")
const VAULT_TYPES := preload("res://scripts/wallet_vault_types.gd")
const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")

const AUTHOR := "Hạ Vũ"
const DAY := 86400


class InMemoryStore extends NetStore:
	func _save() -> void:
		pass

	func _load_save() -> void:
		pass


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class StubStore extends RefCounted:
	var translator: Dictionary = {}

	func story_is_web2_source(story: Dictionary) -> bool:
		return str(story.get("origin", "")).to_upper() == "WEB2_SOURCE" or bool(story.get("web2_source", false))

	func chapters_of(story_id: String) -> Array:
		if story_id == "s1":
			return range(1, 13)
		return []


func run() -> Dictionary:
	var out: Dictionary = {}
	var now := int(Time.get_unix_time_from_system())
	_check_labels(out)
	_check_filters(out)
	_check_cert(out)
	_check_wallet(out)
	_check_evaluation(out, now)
	_check_progress(out, now)
	_check_translation_lock(out, now)
	_check_self_and_gate(out)
	_check_appeal_flow(out, now)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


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


func _check_labels(out: Dictionary) -> void:
	_check(out, "money_deposit_200_is_2_pi", PORTAL.pi_text(PORTAL.DEPOSIT_INK) == "2 Pi", PORTAL.pi_text(PORTAL.DEPOSIT_INK))
	_check(out, "money_appeal_100_is_1_pi", PORTAL.pi_text(PORTAL.APPEAL_INK) == "1 Pi", PORTAL.pi_text(PORTAL.APPEAL_INK))
	_check(out, "rules_waitlist_30_days", int(PORTAL.WAITLIST_DAYS) == 30, PORTAL.WAITLIST_DAYS)
	_check(out, "rules_deposit_200", is_equal_approx(float(PORTAL.DEPOSIT_INK), 200.0), PORTAL.DEPOSIT_INK)
	_check(out, "format_comic_label", PORTAL.format_label("comic") == "COMIC", PORTAL.format_label("comic"))
	_check(out, "format_novel_name", PORTAL.format_name("NOVEL") == "Truyện chữ", PORTAL.format_name("NOVEL"))
	_check(out, "format_of_comic_flag", PORTAL.format_of({"is_comic": true}) == PORTAL.FORMAT_COMIC)
	_check(out, "format_of_novel_default", PORTAL.format_of({"format": "NOVEL"}) == PORTAL.FORMAT_NOVEL)
	var stub := StubStore.new()
	_check(out, "origin_web2", PORTAL.origin_label(stub, {"origin": "WEB2_SOURCE"}) == "Nguồn Web2")
	_check(out, "origin_self", PORTAL.origin_label(stub, {"origin": "ORIGINAL_CREATION"}) == "Tự sáng tác")
	var chinese := {"original_language": "zh"}
	_check(out, "original_language_code", PORTAL.original_language_code(chinese) == "zh", PORTAL.original_language_code(chinese))
	_check(out, "original_language_label", PORTAL.original_language_label(chinese) == "Tiếng Trung", PORTAL.original_language_label(chinese))
	var genre := PORTAL.genre_label({"genre": "Trinh thám"})
	_check(out, "genre_canonical_8", genre == "Trinh Thám / Kinh Dị", genre)
	_check(out, "genre_falls_back", PORTAL.genre_label({"genre": "Không có"}) == str(EXPLORE.canonical_genre({"genre": "Không có"})), PORTAL.genre_label({"genre": "Không có"}))
	_check(out, "test_novel_requirement", PORTAL.test_requirement("NOVEL").contains("chương"), PORTAL.test_requirement("NOVEL"))
	_check(out, "test_comic_requirement", PORTAL.test_requirement("COMIC").contains("10 ảnh"), PORTAL.test_requirement("COMIC"))
	_check(out, "deposit_line_rules", PORTAL.deposit_line().contains("200 INK") and PORTAL.deposit_line().contains("30 ngày"), PORTAL.deposit_line())


func _check_filters(out: Dictionary) -> void:
	var rows := [
		{"title": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San", "genre": "Hành Động / Phiêu Lưu", "format": "NOVEL", "language": "en", "language_name": "Tiếng Anh"},
		{"title": "Học Viện Bóng Đêm", "author": "Linh San", "genre": "Tiên Hiệp / Huyền Huyễn", "format": "COMIC", "language": "ja", "language_name": "Tiếng Nhật"},
		{"title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "genre": "Ngôn Tình / Lãng Mạn", "format": "NOVEL", "language": "ko", "language_name": "Tiếng Hàn"}
	]
	_check(out, "filter_all_default", PORTAL.filter_rows(rows, "", "", "").size() == 3)
	_check(out, "filter_all_sentinel", PORTAL.filter_rows(rows, "", "all", "all").size() == 3)
	_check(out, "filter_language_en", PORTAL.filter_rows(rows, "", "en", "").size() == 1)
	_check(out, "filter_format_comic", PORTAL.filter_rows(rows, "", "", PORTAL.FORMAT_COMIC).size() == 1)
	_check(out, "filter_query_author", PORTAL.filter_rows(rows, "linh san", "", "").size() == 2)
	_check(out, "filter_query_genre", PORTAL.filter_rows(rows, "lãng mạn", "", "").size() == 1)
	_check(out, "filter_combined", PORTAL.filter_rows(rows, "học viện", "ja", PORTAL.FORMAT_COMIC).size() == 1)
	_check(out, "filter_none", PORTAL.filter_rows(rows, "không có gì", "", "").is_empty())


func _check_cert(out: Dictionary) -> void:
	var empty := PORTAL.cert_status([])
	_check(out, "cert_empty_inactive", not bool(empty.get("active", true)), empty)
	_check(out, "cert_empty_label", str(empty.get("label", "")) == "Chưa có chứng chỉ dịch giả", empty.get("label", ""))
	var active := PORTAL.cert_status(["en-vi", "ja-vi"])
	_check(out, "cert_active", bool(active.get("active", false)), active)
	_check(out, "cert_pairs_text", str(active.get("pairs_text", "")).contains("EN") and str(active.get("pairs_text", "")).contains("JA"), active.get("pairs_text", ""))


func _check_wallet(out: Dictionary) -> void:
	var rows := PORTAL.wallet_rows({"available": 1234.5, "locked_total": 600.0})
	_check(out, "wallet_available_ink", is_equal_approx(float(rows.get("available_ink", 0.0)), 1234.5), rows.get("available_ink", 0.0))
	_check(out, "wallet_locked_ink", is_equal_approx(float(rows.get("locked_ink", 0.0)), 600.0), rows.get("locked_ink", 0.0))
	_check(out, "wallet_available_text", str(rows.get("available_text", "")).contains("INK") and str(rows.get("available_text", "")).contains("12,35 Pi"), rows.get("available_text", ""))
	_check(out, "wallet_locked_text", str(rows.get("locked_text", "")).contains("INK") and str(rows.get("locked_text", "")).contains("6 Pi"), rows.get("locked_text", ""))


func _check_evaluation(out: Dictionary, now: int) -> void:
	var session := {
		"report": {
			"k_valid": 4, "median_score": 4.6,
			"fidelity_median": 4.5, "naturalness_median": 4.4,
			"voice_median": 4.2, "no_machine_median": 4.8,
			"decision": "Đạt", "settled_at": now - DAY,
			"comments": [
				{"text": "Giữ đúng sắc thái và xưng hô của đoạn gốc."},
				{"text": "Câu văn tự nhiên, không còn cấu trúc dịch máy."}
			]
		},
		"sample_source": "Đoạn văn mẫu rất dài để kiểm tra phần trích hiển thị trong hàng chờ 30 ngày mà không bị cắt mất nội dung quan trọng."
	}
	var summary := PORTAL.evaluation_summary(session)
	_check(out, "eval_preserved_flag", bool(summary.get("preserved", false)), summary)
	_check(out, "eval_has_value", bool(summary.get("has_evaluation", false)), summary)
	_check(out, "eval_score", is_equal_approx(float(summary.get("score", 0.0)), 4.6), summary.get("score", 0.0))
	_check(out, "eval_reviewers", int(summary.get("reviewers", 0)) == 4, summary.get("reviewers", 0))
	_check(out, "eval_criteria", is_equal_approx(float(summary.get("fidelity", 0.0)), 4.5) and is_equal_approx(float(summary.get("no_machine", 0.0)), 4.8), summary)
	_check(out, "eval_comments_kept", (summary.get("comments", []) as Array).size() == 2, summary.get("comments", []))
	_check(out, "eval_empty_report", not bool(PORTAL.evaluation_summary({}).get("has_evaluation", true)))
	var excerpt := PORTAL.sample_excerpt(session, 40)
	_check(out, "eval_sample_excerpt", excerpt.length() <= 41 and excerpt.ends_with("…"), excerpt)
	var meta := PORTAL.case_meta({"chapter_index": 4, "reported_at": now - 3 * DAY, "reporter": "Độc giả Linh Chi"})
	_check(out, "case_meta_chapter", meta.contains("Chương 4"), meta)
	_check(out, "case_meta_reporter", meta.contains("Linh Chi"), meta)


func _check_progress(out: Dictionary, now: int) -> void:
	var stub := StubStore.new()
	stub.translator = {
		"author_translation_hubs": {
			"Linh San": {"translations": [
				{"story_id": "s1", "target_language": "en", "published_chapters": 4},
				{"story_id": "s1", "target_language": "ja", "published_chapters": 9}
			]}
		}
	}
	var progress := PORTAL.progress_for(stub, "s1", "en")
	_check(out, "progress_published", int(progress.get("published", 0)) == 4, progress)
	_check(out, "progress_total", int(progress.get("total", 0)) == 12, progress)
	_check(out, "progress_text", str(progress.get("text", "")).contains("4/12 chương"), progress.get("text", ""))
	_check(out, "progress_language_isolated", int(PORTAL.progress_for(stub, "s1", "ko").get("published", -1)) == 0)
	var case_progress := PORTAL.case_progress({"story_id": "s1", "language": "en", "published_chapters": 6, "total_chapters": 12}, stub)
	_check(out, "progress_case_override", int(case_progress.get("published", 0)) == 6 and int(case_progress.get("total", 0)) == 12, case_progress)
	var contract := {"revenue_lock_until": now + 40 * DAY}
	_check(out, "progress_lock_days_left", PORTAL.revenue_lock_days_left(contract, now) == 40, PORTAL.revenue_lock_days_left(contract, now))
	_check(out, "progress_lock_expired", PORTAL.revenue_lock_days_left({"revenue_lock_until": now - 1}, now) == 0)


func _check_translation_lock(out: Dictionary, now: int) -> void:
	var entries := [
		{"story_id": "s1", "amount_ink": 100.0, "earned_at": now - 10 * DAY, "status": VAULT_TYPES.TX_LOCKED},
		{"story_id": "s1", "amount_ink": 50.0, "earned_at": now - 10 * DAY, "status": VAULT_TYPES.TX_LOCKED},
		{"story_id": "s1", "amount_ink": 30.0, "earned_at": now - 100 * DAY, "status": VAULT_TYPES.TX_RELEASED},
		{"story_id": "s2", "amount_ink": 70.0, "earned_at": now - 5 * DAY, "status": VAULT_TYPES.TX_LOCKED}
	]
	var lock := PORTAL.translation_lock(entries, "s1", now)
	_check(out, "lock_story_count", int(lock.get("count", 0)) == 2, lock)
	_check(out, "lock_story_ink", is_equal_approx(float(lock.get("locked_ink", 0.0)), 150.0), lock.get("locked_ink", 0.0))
	_check(out, "lock_story_days", int(lock.get("days_left", 0)) == 80, lock.get("days_left", 0))
	var all_lock := PORTAL.translation_lock(entries, "", now)
	_check(out, "lock_all_count", int(all_lock.get("count", 0)) == 3, all_lock)
	_check(out, "lock_all_ink", is_equal_approx(float(all_lock.get("locked_ink", 0.0)), 220.0), all_lock.get("locked_ink", 0.0))
	_check(out, "lock_empty_flag", not bool(PORTAL.translation_lock(entries, "s9", now).get("has_lock", true)))


func _check_self_and_gate(out: Dictionary) -> void:
	var own_job := {
		"id": "job_own", "author": AUTHOR, "author_id": "author_havu",
		"story_id": "s1", "source_language": "vi", "target_language": "en",
		"status": "Đang mở"
	}
	var self_gate := MARKET.validate_deposit(own_job, ["vi-en"], 5000.0, false, {"author": AUTHOR, "author_id": "author_havu"})
	_check(out, "gate_self_blocked", not bool(self_gate.get("ok", true)) and str(self_gate.get("code", "")) == "self_translation", self_gate)
	var other_job := {
		"id": "job_other", "author": "Linh San", "author_id": "author_linh",
		"story_id": "s3", "source_language": "vi", "target_language": "en",
		"status": "Đang mở"
	}
	var cert_gate := MARKET.validate_deposit(other_job, [], 5000.0, false, {"author": AUTHOR, "author_id": "author_havu"})
	_check(out, "gate_cert_required", not bool(cert_gate.get("ok", true)) and str(cert_gate.get("code", "")) == "cert_mismatch", cert_gate)
	var allowed := MARKET.validate_deposit(other_job, ["vi-en"], 5000.0, false, {"author": AUTHOR, "author_id": "author_havu"})
	_check(out, "gate_allowed_with_cert", bool(allowed.get("ok", false)), allowed)
	var poor := MARKET.validate_deposit(other_job, ["vi-en"], 199.0, false, {"author": AUTHOR, "author_id": "author_havu"})
	_check(out, "gate_insufficient", str(poor.get("code", "")) == "insufficient_balance", poor)
	var ctx := _build_state()
	var wallet: WalletState = ctx["wallet"]
	var before_total := _ink_total(wallet)
	var before_available := wallet.available_leaf
	var stake: Dictionary = wallet.stake_translator_application("app_gate", "Bản Đồ Những Ngày Đã Mất")
	_check(out, "gate_stake_ok", bool(stake.get("ok", false)), stake)
	_check(out, "gate_stake_200", is_equal_approx(wallet.available_leaf, before_available - 200.0), wallet.available_leaf)
	_check(out, "gate_stake_pool_200", is_equal_approx(wallet.translator_application_locked_leaf, 200.0), wallet.translator_application_locked_leaf)
	_check(out, "gate_stake_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])


func _check_appeal_flow(out: Dictionary, now: int) -> void:
	var ctx := _build_state()
	var store: InMemoryStore = ctx["store"]
	var wallet: InMemoryWallet = ctx["wallet"]
	var cases: Array = RECRUIT.translator_quality_cases(store)
	_check(out, "appeal_only_own_cases", cases.size() == 2, cases.size())
	var ids: Array = []
	for case_data in cases:
		ids.append(str((case_data as Dictionary).get("id", "")))
	_check(out, "appeal_foreign_case_hidden", not ids.has("q_other"), ids)
	var before_total := _ink_total(wallet)
	var before_available := wallet.available_leaf
	var short_note: Dictionary = RECRUIT.file_translator_appeal(store, wallet, "q_won", "quá ngắn")
	_check(out, "appeal_note_minimum", not bool(short_note.get("ok", true)) and str(short_note.get("message", "")).contains("12"), short_note)
	_check(out, "appeal_note_no_charge", is_equal_approx(wallet.available_leaf, before_available) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0))
	var filed: Dictionary = RECRUIT.file_translator_appeal(store, wallet, "q_won", "Đề nghị đối chiếu lại đoạn 12 đến 18 với nguyên tác tiếng Việt.")
	_check(out, "appeal_file_ok", bool(filed.get("ok", false)), filed)
	_check(out, "appeal_lock_100", is_equal_approx(wallet.available_leaf, before_available - 100.0) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 100.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_conserved_lock", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	var twice: Dictionary = RECRUIT.file_translator_appeal(store, wallet, "q_won", "Thử gửi khiếu nại lần hai cho cùng báo cáo.")
	_check(out, "appeal_second_blocked", not bool(twice.get("ok", true)), twice)
	_check(out, "appeal_second_no_charge", is_equal_approx(wallet.appeal_deposit_locked_leaf, 100.0), wallet.appeal_deposit_locked_leaf)
	var case_open := _case_by_id(store, "q_won")
	_check(out, "appeal_state_open", PORTAL.appeal_state(case_open) == "open", PORTAL.appeal_state(case_open))
	_check(out, "appeal_reason_open", str(PORTAL.appeal_reason(case_open, wallet.available_leaf)).contains("đang xét"), PORTAL.appeal_reason(case_open, wallet.available_leaf))
	var won: Dictionary = RECRUIT.resolve_translator_appeal(store, wallet, "q_won", true)
	_check(out, "appeal_won_ok", bool(won.get("ok", false)), won)
	_check(out, "appeal_won_refund", is_equal_approx(wallet.available_leaf, before_available) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_won_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	var won_case := _case_by_id(store, "q_won")
	_check(out, "appeal_won_warning_cleared", bool(won_case.get("warning_cleared", false)) and PORTAL.appeal_state(won_case) == "won", won_case.get("appeal", {}))
	var contract_a := _contract_by_id(store, "contract_a")
	_check(out, "appeal_won_contract_clean", int(contract_a.get("warning_count", 99)) == 0 and str(contract_a.get("quality_breach_status", "")) == "none", contract_a)
	var filed_lost := RECRUIT.file_translator_appeal(store, wallet, "q_lost", "Đề nghị đối chiếu lại ba đoạn thoại bị cho là sát mẫu máy.")
	_check(out, "appeal_lost_file_ok", bool(filed_lost.get("ok", false)), filed_lost)
	var lost: Dictionary = RECRUIT.resolve_translator_appeal(store, wallet, "q_lost", false)
	_check(out, "appeal_lost_ok", bool(lost.get("ok", false)), lost)
	_check(out, "appeal_lost_forfeit", is_equal_approx(wallet.available_leaf, before_available - 100.0) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_lost_conserved", is_equal_approx(_ink_total(wallet), before_total - 100.0), "%s -> %s" % [before_total, _ink_total(wallet)])
	var lost_case := _case_by_id(store, "q_lost")
	_check(out, "appeal_lost_warning_kept", not bool(lost_case.get("warning_cleared", true)) and PORTAL.appeal_state(lost_case) == "lost", lost_case.get("appeal", {}))
	var contract_b := _contract_by_id(store, "contract_b")
	_check(out, "appeal_lost_contract_warning", int(contract_b.get("warning_count", 0)) == 1 and str(contract_b.get("quality_breach_status", "")) == TYPES.QUALITY_RETAINED, contract_b)
	_check(out, "appeal_lost_no_chapter_refund", is_equal_approx(float(lost_case.get("chapter_refund_ink", -1.0)), 0.0) and str(lost_case.get("chapter_refund_policy", "")) == TYPES.CHAPTER_REFUND_NO, lost_case.get("chapter_refund_policy", ""))
	var results: Array = RECRUIT.appeal_results_for_translator(store)
	_check(out, "appeal_results_recorded", results.size() == 2 and int(results[0].get("chapter_refund_ink", -1)) == 0, results)
	var council: Array = PORTAL.council_for("en")
	_check(out, "appeal_council_three", council.size() == 3, council.size())
	var eligible := true
	for member in council:
		if not PORTAL.council_eligible(member):
			eligible = false
	_check(out, "appeal_council_no_badges", eligible, council)
	_check(out, "appeal_terms_100_72h", PORTAL.appeal_terms().contains("100 INK") and PORTAL.appeal_terms().contains("72 giờ"), PORTAL.appeal_terms())
	_check(out, "appeal_reason_needs_100", str(PORTAL.appeal_reason(_case_by_id(store, "q_other"), 99.0)).contains("100 INK"))


func _build_state() -> Dictionary:
	var store := InMemoryStore.new()
	store.current_account_id = "author_havu"
	var now := int(Time.get_unix_time_from_system())
	store.translator = {
		"profile": {},
		"reviewer": {},
		"hiring_posts": [],
		"hiring_applications": [],
		"author_translation_hubs": {},
		"author_translations": [],
		"translator_contracts": [
			_contract("contract_a", "s1", "Người Giữ Đèn Biển", 1),
			_contract("contract_b", "s3", "Bản Đồ Những Ngày Đã Mất", 1)
		],
		"projects": [],
		"recruitment_flow": {
			"seeded": true,
			"marketplace_demo_seeded": true,
			"portal_quality_demo_seeded": true,
			"sessions": {},
			"quality_cases": {
				"q_won": _case("q_won", "contract_a", "s1", "Người Giữ Đèn Biển", 4, 1),
				"q_lost": _case("q_lost", "contract_b", "s3", "Bản Đồ Những Ngày Đã Mất", 3, 1),
				"q_other": _case("q_other", "contract_x", "s4", "Quán Trà Của Bà Ngoại", 2, 1, "Minh Anh")
			},
			"quality_results": [],
			"appeal_results": [],
			"reviewer_balances": {},
			"treasury_leaf": 0.0
		}
	}
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 5000.0
	wallet.locked_leaf = 0.0
	wallet.reserve_leaf = 0.0
	wallet.translator_application_locked_leaf = 0.0
	wallet.recruitment_pool_locked_leaf = 0.0
	wallet.translator_application_stakes = {}
	wallet.recruitment_pool_stakes = {}
	wallet.story_escrow_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.report_deposit_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.ledger = []
	return {"store": store, "wallet": wallet, "now": now}


func _contract(contract_id: String, story_id: String, title: String, warnings: int) -> Dictionary:
	return {
		"id": contract_id, "application_id": "", "story_id": story_id,
		"story_title": title, "author": "Linh San", "translator": AUTHOR,
		"language": "en", "language_name": "Tiếng Anh",
		"status": "ACCEPTED_ACTIVE_CONTRACT", "deposit_ink": 200.0,
		"deposit_refundable": false, "revenue_lock_days": 90,
		"revenue_lock_until": int(Time.get_unix_time_from_system()) + 60 * DAY,
		"quality_breach_status": TYPES.QUALITY_RETAINED if warnings > 0 else "none",
		"warning_count": warnings, "last_warning_note": ""
	}


func _case(case_id: String, contract_id: String, story_id: String, title: String, chapter: int, warnings: int, translator: String = AUTHOR) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	return {
		"id": case_id, "contract_id": contract_id, "application_id": "",
		"story_id": story_id, "story_title": title, "author": "Linh San",
		"translator": translator, "language": "en", "language_name": "Tiếng Anh",
		"chapter_index": chapter,
		"note": "Nhiều đoạn giữ cấu trúc dịch máy và cách xưng hô lệch vai nhân vật.",
		"reporter": "Độc giả Linh Chi", "reported_at": now - 3 * DAY,
		"status": TYPES.QUALITY_RETAINED,
		"decision_note": "Giữ hợp đồng kèm cảnh cáo, yêu cầu biên tập lại chương.",
		"decided_at": now - 2 * DAY,
		"chapter_refund_policy": TYPES.CHAPTER_REFUND_NO,
		"chapter_refund_ink": 0.0, "reader_refunded": false,
		"warning_cleared": warnings == 0, "appeal": {}
	}


func _case_by_id(store: NetStore, case_id: String) -> Dictionary:
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	var cases: Dictionary = state.get("quality_cases", {})
	return cases.get(case_id, {})


func _contract_by_id(store: NetStore, contract_id: String) -> Dictionary:
	for contract in store.translator.get("translator_contracts", []):
		if str((contract as Dictionary).get("id", "")) == contract_id:
			return contract
	return {}


func _ink_total(wallet: WalletState) -> float:
	return snappedf(
		wallet.available_leaf + wallet.locked_leaf + wallet.report_deposit_locked_leaf
		+ wallet.appeal_deposit_locked_leaf + wallet.moderation_stake_locked_leaf
		+ wallet.story_escrow_locked_leaf,
		0.01
	)