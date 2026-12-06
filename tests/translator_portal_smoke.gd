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
const REPORT_CENTER := preload("res://scripts/report_center_state.gd")
const RCT := preload("res://scripts/report_center_types.gd")
const MARKET := preload("res://scripts/translator_marketplace_engine.gd")
const VAULT_TYPES := preload("res://scripts/wallet_vault_types.gd")
const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")
const PTYPES := preload("res://scripts/translator_portal_types.gd")
const PSTRINGS := preload("res://scripts/translator_portal_strings.gd")
const ELIG := preload("res://scripts/validate_translation_eligibility.gd")
const STATS := preload("res://scripts/translator_stats_engine.gd")
const CERT_STATE := preload("res://scripts/translator_cert_state.gd")
const ASSESS_STATE := preload("res://scripts/assessment_state.gd")
const ASSESS_TYPES := preload("res://scripts/assessment_types.gd")
const CERT_GATE := preload("res://scripts/validate_translator_cert_eligibility.gd")

const AUTHOR := "Hạ Vũ"
const DAY := 86400


class InMemoryStore extends NetStore:
	func _init() -> void:
		super(false, "res://tests/data/seed_library.json", "res://tests/data/seed_comics.json")

	func _save() -> bool:
		return true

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


class StatsStore extends RefCounted:
	var translator: Dictionary = {}

	func story_by_id(story_id: String) -> Dictionary:
		match story_id:
			"s1":
				return {"id": "s1", "title": "Người Giữ Đèn Biển", "author": "Hạ Vũ", "original_language": "vi"}
			"s2":
				return {"id": "s2", "title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "original_language": "vi"}
			"s3":
				return {"id": "s3", "title": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San", "original_language": "vi"}
			"s5":
				return {"id": "s5", "title": "Kẻ Săn Ký Ức", "author": "Hạ Vũ", "original_language": "vi"}
		return {}

	func translator_projects() -> Array:
		return [{"id": "tp3", "story_id": "s2", "story": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc", "code": "en"}]


class FakeVault extends RefCounted:
	var translation: Array = []
	var ledger: Array = []


class FakeApp extends RefCounted:
	var wallet_vault: Variant = null


class MemoryAssessment extends AssessmentState:
	func _save() -> void:
		pass

	func _load() -> void:
		pass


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
	_check_portal_tabs(out)
	_check_portal_gates(out)
	_check_application_direction_strict(out)
	_check_language_certificates(out)
	_check_portal_stats(out)
	_check_portal_copy_and_sources(out)
	_check_recruitment_filter(out)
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
	var poor := MARKET.validate_deposit(other_job, ["vi-en"], 99.0, false, {"author": AUTHOR, "author_id": "author_havu"})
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


## Khiếu nại lấy từ Trung tâm tố cáo: 72 giờ, cọc đúng 100 INK, thắng hoàn đủ và gỡ
# vi phạm; thua tịch thu 100, chia 20%/80% rồi chuyển vụ việc về tác giả, không hoàn
# tiền mở chương.
func _check_appeal_flow(out: Dictionary, now: int) -> void:
	var ctx := _build_report_center(now)
	var store: InMemoryStore = ctx["store"]
	var wallet: InMemoryWallet = ctx["wallet"]
	var center: Variant = ctx["center"]
	var own: Array = center.translator_choice_cases()
	_check(out, "appeal_only_own_cases", own.size() == 2, own.size())
	var ids: Array = []
	for case_data in own:
		ids.append(str((case_data as Dictionary).get("id", "")))
	_check(out, "appeal_foreign_case_hidden", not ids.has("q_other"), ids)
	var before_total := _ink_total(wallet)
	var before_available := wallet.available_leaf
	var short_note: Dictionary = center.file_translation_appeal("q_won", "quá ngắn")
	_check(out, "appeal_note_minimum", not bool(short_note.get("ok", true)) and str(short_note.get("message", "")).contains("12"), short_note)
	_check(out, "appeal_note_no_charge", is_equal_approx(wallet.available_leaf, before_available) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0))
	var filed: Dictionary = center.file_translation_appeal("q_won", "Đề nghị đối chiếu lại đoạn 12 đến 18 với nguyên tác tiếng Việt.")
	_check(out, "appeal_file_ok", bool(filed.get("ok", false)), filed)
	_check(out, "appeal_lock_100", is_equal_approx(wallet.available_leaf, before_available - 100.0) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 100.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_conserved_lock", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	var twice: Dictionary = center.file_translation_appeal("q_won", "Thử gửi khiếu nại lần hai cho cùng báo cáo.")
	_check(out, "appeal_second_blocked", not bool(twice.get("ok", true)), twice)
	_check(out, "appeal_second_no_charge", is_equal_approx(wallet.appeal_deposit_locked_leaf, 100.0), wallet.appeal_deposit_locked_leaf)
	var case_open: Dictionary = center.get_case("q_won")
	_check(out, "appeal_state_open", str((case_open.get("appeal", {}) as Dictionary).get("state", "")) == RCT.APPEAL_REVIEWING, str(case_open.get("appeal", {})))
	var choice: Dictionary = case_open.get("translator_choice", {})
	_check(out, "appeal_window_72h", int(choice.get("deadline", 0)) - int(choice.get("opened_at", 0)) == 72 * 3600, str(choice))
	var council: Array = PORTAL.council_for("en")
	_check(out, "appeal_council_three", council.size() == 3, council.size())
	var eligible := true
	for member in council:
		if not PORTAL.council_eligible(member):
			eligible = false
	_check(out, "appeal_council_no_badges", eligible, council)
	_check(out, "appeal_terms_100_72h", PORTAL.appeal_terms().contains("100 INK") and PORTAL.appeal_terms().contains("72 giờ"), PORTAL.appeal_terms())
	var won: Dictionary = center.simulate_review("q_won", RCT.VERDICT_CLEAN)
	_check(out, "appeal_won_ok", bool(won.get("ok", false)), won)
	_check(out, "appeal_won_refund", is_equal_approx(wallet.available_leaf, before_available) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_won_conserved", is_equal_approx(_ink_total(wallet), before_total), "%s -> %s" % [before_total, _ink_total(wallet)])
	var won_case: Dictionary = center.get_case("q_won")
	_check(out, "appeal_won_warning_cleared", str(won_case.get("status", "")) == RCT.STATUS_TRANSLATION_CLEARED and str(won_case.get("quality_breach_status", "")) == "CLEARED", str(won_case.get("status", "")))
	_check(out, "appeal_won_no_author", center.author_translation_cases("Linh San").is_empty())
	var contract_a := _contract_by_id(store, "contract_a")
	_check(out, "appeal_won_contract_clean", int(contract_a.get("warning_count", 99)) == 0 and str(contract_a.get("quality_breach_status", "")) == "CLEARED", contract_a)
	var filed_lost: Dictionary = center.file_translation_appeal("q_lost", "Đề nghị đối chiếu lại ba đoạn thoại bị cho là sát mẫu máy.")
	_check(out, "appeal_lost_file_ok", bool(filed_lost.get("ok", false)), filed_lost)
	var lost: Dictionary = center.simulate_review("q_lost", RCT.VERDICT_VIOLATION)
	_check(out, "appeal_lost_ok", bool(lost.get("ok", false)), lost)
	_check(out, "appeal_lost_forfeit", is_equal_approx(wallet.available_leaf, before_available - 100.0) and is_equal_approx(wallet.appeal_deposit_locked_leaf, 0.0), "%s / %s" % [wallet.available_leaf, wallet.appeal_deposit_locked_leaf])
	_check(out, "appeal_lost_conserved", is_equal_approx(_ink_total(wallet), before_total - 100.0), "%s -> %s" % [before_total, _ink_total(wallet)])
	var lost_case: Dictionary = center.get_case("q_lost")
	_check(out, "appeal_lost_routes_author", center.case_stage(lost_case) == RCT.STAGE_AUTHOR_REVIEW, center.case_stage(lost_case))
	_check(out, "appeal_lost_breach_confirmed", str(lost_case.get("quality_breach_status", "")) == "CONFIRMED", str(lost_case.get("quality_breach_status", "")))
	var split: Dictionary = lost_case.get("deposit_split", {})
	_check(out, "appeal_lost_split_20_80", is_equal_approx(float(split.get("reporter_pool_ink", 0.0)), 20.0) and is_equal_approx(float(split.get("moderator_pool_ink", 0.0)), 80.0), str(split))
	_check(out, "appeal_lost_split_counts", int(split.get("reporter_count", 0)) == 5 and int(split.get("moderator_count", 0)) >= 3, str(split))
	_check(out, "appeal_lost_reconciliation", str(split.get("reconciliation_id", "")).begins_with("TRCN-"), str(split.get("reconciliation_id", "")))
	var lost_rows: Array = center.translation_quality_rows("Linh San")
	_check(out, "appeal_lost_history_kept", lost_rows.size() == 1 and is_equal_approx(float((lost_rows[0] as Dictionary).get("chapter_refund_ink", -1.0)), 0.0), str(lost_rows))
	var contract_b := _contract_by_id(store, "contract_b")
	_check(out, "appeal_lost_contract_kept", str(contract_b.get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT" and str(contract_b.get("chapter_refund_policy", "")) == "NO_REFUND", contract_b)


## Vụ việc bản dịch đã được hội đồng kết luận vi phạm và đang chờ dịch giả phản hồi
# trong 72 giờ; nguồn duy nhất là Trung tâm tố cáo.
func _build_report_center(now: int) -> Dictionary:
	var store := InMemoryStore.new()
	store.current_account_id = "translator_havu"
	store.translator = {
		"profile": {"has_translator_badge": true},
		"hiring_applications": [],
		"author_translation_hubs": {},
		"author_translations": [],
		"translator_contracts": [
			_rc_contract("contract_a", "s1", "Người Giữ Đèn Biển"),
			_rc_contract("contract_b", "s3", "Bản Đồ Những Ngày Đã Mất")
		],
		"recruitment_flow": {"seeded": true, "quality_cases": {}}
	}
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 5000.0
	wallet.locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.penalty_fund_leaf = 0.0
	wallet.penalty_fund_history = []
	wallet.ledger = []
	var center: Variant = REPORT_CENTER.new()
	center.new_for_test(store, wallet, "translator_havu")
	for panel_index in 9:
		center.simulation_identities["mod_panel_%02d" % (panel_index + 1)] = {
			"primary_role": "moderator", "moderator_languages": ["en"],
		}
	center.cases = [
		_rc_case("q_won", "contract_a", "s1", "Người Giữ Đèn Biển", now),
		_rc_case("q_lost", "contract_b", "s3", "Bản Đồ Những Ngày Đã Mất", now),
		_rc_case("q_other", "contract_x", "s4", "Quán Trà Của Bà Ngoại", now, "translator_other")
	]
	return {"store": store, "wallet": wallet, "center": center}


func _rc_contract(contract_id: String, story_id: String, title: String) -> Dictionary:
	return {
		"id": contract_id, "application_id": "app_" + contract_id,
		"story_id": story_id, "story_title": title, "author": "Linh San", "author_user_id": "author_linh",
		"translator": AUTHOR, "translator_user_id": "translator_havu",
		"language": "en", "language_name": "Tiếng Anh", "status": "ACCEPTED_ACTIVE_CONTRACT",
		"deposit_ink": 100.0, "revenue_lock_days": 90, "chapter_refund_policy": "NO_REFUND",
		"chapter_refund_on_breach": false, "warning_count": 0, "quality_breach_status": "none"
	}


func _rc_case(case_id: String, contract_id: String, story_id: String, title: String, now: int, translator_user_id: String = "translator_havu") -> Dictionary:
	var reporters: Array = []
	for index in 5:
		reporters.append({
			"user_id": "reader_%s_%d" % [case_id, index + 1], "name": "Độc giả %d" % (index + 1),
			"valid": true, "deposit_ink": 20.0, "locked": true, "settled": true, "refunded": true,
			"at": now - 3 * DAY + index * 3600
		})
	var votes: Array = []
	for index in 10:
		votes.append({
			"user_id": "mod_%s_%02d" % [case_id, index + 1], "name": "Kiểm duyệt viên %d" % (index + 1),
			"anon_code": "MOD-%02d" % (index + 1), "verdict": RCT.VERDICT_VIOLATION,
			"tier": 1 + index % 3, "stake_ink": 50.0, "settled": false, "correct": true,
			"at": now - 2 * DAY + index * 600, "deadline": now - DAY
		})
	return {
		"id": case_id, "target": RCT.TARGET_TRANSLATION, "origin": "translation",
		"story_id": story_id, "story_title": title, "work_format": "NOVEL",
		"author": "Linh San", "author_user_id": "author_linh", "translator": AUTHOR,
		"translator_user_id": translator_user_id, "contract_id": contract_id,
		"application_id": "app_" + contract_id, "content_language": "en", "language": "en",
		"language_name": "Tiếng Anh", "chapter_index": 2, "note": "Nhiều đoạn dịch máy và lệch nghĩa.",
		"reporters": reporters,
		"window_started_at": now - 4 * DAY, "window_deadline": now - 3 * DAY,
		"l1": {
			"opened_at": now - 3 * DAY, "deadline": now - DAY, "votes": votes,
			"result": RCT.VERDICT_VIOLATION, "consensus_permille": 900, "extension_count": 0
		},
		"stage": RCT.STAGE_TRANSLATOR_CHOICE, "status": RCT.STATUS_TRANSLATOR_CHOICE,
		"quality_breach_status": "PENDING_TRANSLATOR",
		"translator_choice": {"state": "open", "opened_at": now, "deadline": now + 72 * 3600, "deposit_required_ink": 100.0},
		"translator_decision": "",
		"author_review": {}, "author_buttons": ["remind", "terminate"], "author_decision": "",
		"quality_deposit_required_ink": 100.0, "quality_deposit_held_ink": 0.0,
		"quality_deposit_locked": false, "quality_deposit_settled": false, "deposit_split": {},
		"chapter_refund_ink": 0.0, "reader_refunded": false,
		"appeal": {}, "timeline": []
	}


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


func _check_portal_tabs(out: Dictionary) -> void:
	var en := PTYPES.tab_labels("en")
	var vi := PTYPES.tab_labels("vi")
	_check(out, "portal_tab_count", en.size() == 3 and vi.size() == 3, en.size())
	_check(out, "portal_tab_order", str(en[0][0]) == "recruitment" and str(en[1][0]) == "managed" and str(en[2][0]) == "stats", en)
	_check(out, "portal_tab_default_recruitment", PTYPES.normalize_section("") == PTYPES.TAB_RECRUITMENT)
	_check(out, "portal_tab_en_labels", str(en[0][1]) == "Recruitment" and str(en[1][1]) == "Assigned" and str(en[2][1]) == "Statistics", en)
	_check(out, "portal_tab_vi_labels", str(vi[0][1]) == "Tuyển dụng" and str(vi[1][1]) == "Phụ trách" and str(vi[2][1]) == "Thống kê", vi)
	_check(out, "portal_tab_legacy_map", PTYPES.normalize_section("overview") == PTYPES.TAB_RECRUITMENT
		and PTYPES.normalize_section("workspace") == PTYPES.TAB_MANAGED
		and PTYPES.normalize_section("earnings") == PTYPES.TAB_STATS, "legacy")
	_check(out, "portal_tab_review_kept", PTYPES.normalize_section("review") == PTYPES.TAB_REVIEW)
	_check(out, "portal_money_rate", is_equal_approx(float(PTYPES.INK_PER_PI), 100.0) and PTYPES.pi_text(200.0) == "2 Pi", PTYPES.pi_text(200.0))
	_check(out, "portal_whole_ink_no_padding", PTYPES.ink_text(240.0, "en") == "240 INK" and PTYPES.ink_text(0.0, "vi") == "0 INK", PTYPES.ink_text(240.0, "en"))
	_check(out, "portal_ink_pi_text_en", PTYPES.ink_pi_text(131.075, "en") == "131.08 INK · 1.31 Pi", PTYPES.ink_pi_text(131.075, "en"))
	_check(out, "portal_ink_pi_text_vi", PTYPES.ink_pi_text(131.075, "vi") == "131,08 INK · 1,31 Pi", PTYPES.ink_pi_text(131.075, "vi"))
	_check(out, "portal_share_text", PTYPES.share_text(35.0, "en") == "35%" and PTYPES.share_text(30.0, "vi") == "30%", PTYPES.share_text(35.0, "en"))
	_check(out, "portal_share_unset", is_equal_approx(PTYPES.share_for(null, "", ""), PTYPES.UNSET_SHARE_PCT) and PTYPES.share_text(PTYPES.UNSET_SHARE_PCT, "vi") == "Chưa chốt", PTYPES.share_for(null, "", ""))
	_check(out, "portal_share_from_post", is_equal_approx(PTYPES.share_for(null, "", "", {"share": 20}), 20.0), PTYPES.share_for(null, "", "", {"share": 20}))
	var split_store := StatsStore.new()
	split_store.translator = {"translator_contracts": [{"story_id": "s3", "language": "en", "revenue_split": {"translator_pct": 35}}]}
	_check(out, "portal_share_from_contract", is_equal_approx(PTYPES.share_for(split_store, "s3", "en"), 35.0), PTYPES.share_for(split_store, "s3", "en"))
	_check(out, "portal_pair_text", PTYPES.pair_text("vi", "zh") == "VI → ZH", PTYPES.pair_text("vi", "zh"))
	_check(out, "portal_format_of", PTYPES.format_of({"is_comic": true}) == PTYPES.FORMAT_COMIC and PTYPES.format_of({"format": "NOVEL"}) == PTYPES.FORMAT_NOVEL)
	_check(out, "portal_contract_labels", PTYPES.contract_label("ACCEPTED_ACTIVE_CONTRACT", "en") == "Active"
		and PTYPES.contract_label("ENDED_STORY_DELETED", "en") == "Story removed"
		and PTYPES.contract_active("ENDED_STORY_DELETED") == false, PTYPES.contract_label("ENDED_STORY_DELETED", "en"))


func _check_portal_gates(out: Dictionary) -> void:
	var viewer := {"account_id": "translator_minhanh", "author": "Minh Anh"}
	var job := {
		"id": "job1", "story_id": "s6", "story_title": "Học Viện Bóng Đêm",
		"author": "Linh San", "author_id": "author_linh",
		"source_language": "vi", "target_language": "zh", "status": "Đang mở"
	}
	var ctx := {
		"viewer": viewer, "active_pairs": ["vi-zh"], "taken_keys": {},
		"job_open": true, "already_applied": false, "available_ink": 1000.0, "stake_ink": 200.0
	}
	var ok_gate := ELIG.evaluate(job, ctx)
	_check(out, "portal_gate_ok", bool(ok_gate.get("ok", false)), ok_gate)
	_check(out, "portal_gate_ok_no_reason", ELIG.reason_text(ok_gate, "en") == "" and ELIG.reason_text(ok_gate, "vi") == "")
	var zh_ctx := ctx.duplicate(true)
	zh_ctx["active_pairs"] = ["vi-zh"]
	_check(out, "market_target_zh_allowed", MARKET.job_matches_oriented(job, zh_ctx["active_pairs"]))
	var en_ctx := ctx.duplicate(true)
	en_ctx["active_pairs"] = ["en-vi"]
	_check(out, "market_target_en_blocks_zh_job", not MARKET.job_matches_oriented(job, en_ctx["active_pairs"]))
	var en_job := job.duplicate(true)
	en_job["source_language"] = "zh"
	en_job["target_language"] = "en"
	_check(out, "market_direction_zh_to_en_allowed", MARKET.job_matches_oriented(en_job, ["zh->en"]))
	_check(out, "market_reverse_direction_blocks", not MARKET.job_matches_oriented(en_job, ["en->zh"]))
	_check(out, "market_target_zh_blocks_en_job", not MARKET.job_matches_oriented(en_job, zh_ctx["active_pairs"]))

	var own := job.duplicate(true)
	own["author_id"] = "translator_minhanh"
	var self_gate := ELIG.evaluate(own, ctx)
	_check(out, "portal_gate_self_translation", str(self_gate.get("code", "")) == "self_translation", self_gate)
	_check(out, "portal_gate_reason_en", ELIG.reason_text(self_gate, "en") == "You cannot translate your own story.", ELIG.reason_text(self_gate, "en"))
	_check(out, "portal_gate_reason_vi", ELIG.reason_text(self_gate, "vi") == "Không thể tự dịch truyện của chính mình.", ELIG.reason_text(self_gate, "vi"))

	var no_cert := ctx.duplicate(true)
	no_cert["active_pairs"] = []
	_check(out, "portal_gate_cert_required", str(ELIG.evaluate(job, no_cert).get("code", "")) == "cert_required")
	var cert := CERT_STATE.new()
	cert.records = {"en-vi": {"status": "PENDING_REVIEW"}}
	_check(out, "portal_gate_pending_not_active", cert.active_pairs().is_empty(), cert.active_pairs())
	var pending_ctx := ctx.duplicate(true)
	pending_ctx["active_pairs"] = cert.active_pairs()
	_check(out, "portal_gate_pending_blocks", str(ELIG.evaluate(job, pending_ctx).get("code", "")) == "cert_required")

	var taken := ELIG.taken_keys_from([{"story_id": "s6", "language": "zh", "status": "ACCEPTED_ACTIVE_CONTRACT"}])
	var taken_ctx := ctx.duplicate(true)
	taken_ctx["taken_keys"] = taken
	_check(out, "portal_gate_language_taken", str(ELIG.evaluate(job, taken_ctx).get("code", "")) == "language_taken")
	var deleted := ELIG.taken_keys_from([{"story_id": "s6", "language": "zh", "status": "ENDED_STORY_DELETED"}])
	_check(out, "portal_gate_deleted_not_taken", not deleted.has("s6|zh"), deleted)
	var deleted_ctx := ctx.duplicate(true)
	deleted_ctx["taken_keys"] = deleted
	_check(out, "portal_gate_deleted_allows", bool(ELIG.evaluate(job, deleted_ctx).get("ok", false)))

	var poor := ctx.duplicate(true)
	poor["available_ink"] = 50.0
	_check(out, "portal_gate_insufficient", str(ELIG.evaluate(job, poor).get("code", "")) == "insufficient_balance")
	var closed := ctx.duplicate(true)
	closed["job_open"] = false
	_check(out, "portal_gate_closed", str(ELIG.evaluate(job, closed).get("code", "")) == "job_closed")
	var applied := ctx.duplicate(true)
	applied["already_applied"] = true
	_check(out, "portal_gate_applied", str(ELIG.evaluate(job, applied).get("code", "")) == "already_applied")
	_check(out, "portal_gate_missing_job", str(ELIG.evaluate({}, ctx).get("code", "")) == "missing_job")
	_check(out, "portal_gate_order_self_first", str(ELIG.evaluate(own, no_cert).get("code", "")) == "self_translation", "self before cert")


## Chứng chỉ Dịch giả khóa theo ngôn ngữ ĐÍCH: chứng chỉ EN nhận mọi việc dịch sang# EN (bất kể ngôn ngữ gốc) và bị chặn ở tầng lưu trữ khi tin nhắm ngôn ngữ khác.
func _check_application_direction_strict(out: Dictionary) -> void:
	var store := InMemoryStore.new()
	store.current_account_id = "translator_me"
	store.translator = {
		"profile": {},
		"hiring_posts": [
			{"id": "post_reverse", "story_id": "s6", "story_title": "Truyện Khác", "author": "Tác Giả Khác", "author_id": "author_khac", "source_language": "vi", "target_language": "en", "status": "Đang mở"},
			{"id": "post_forward", "story_id": "s6", "story_title": "Truyện Khác", "author": "Tác Giả Khác", "author_id": "author_khac", "source_language": "en", "target_language": "vi", "status": "Đang mở"}
		],
		"hiring_applications": [],
		"translator_contracts": [],
		"active_cert_pairs": ["en|vi"]
	}
	var draft := _valid_application()
	var blocked := store.translator_submit_hiring_application("post_forward", "2 năm", "3 chương/tuần", "Xin chào", draft.duplicate(true))
	_check(out, "apply_vi_target_rejected", str(blocked.get("code", "")) == "cert_mismatch", blocked)
	var allowed := store.translator_submit_hiring_application("post_reverse", "2 năm", "3 chương/tuần", "Xin chào", draft.duplicate(true))
	_check(out, "apply_en_target_allowed_any_source", bool(allowed.get("ok", false)) and str(allowed.get("code", "")) != "cert_mismatch", allowed)


func _valid_application() -> Dictionary:
	return {
		"pen_name": "Minh Anh",
		"native_language": "Tiếng Việt",
		"source_languages": ["Tiếng Anh"],
		"proficiency": "Thành thạo",
		"genres": ["Trinh thám / Kinh dị"],
		"sample_translation": "mot ".repeat(120).strip_edges(),
		"acknowledgements": [true, true, true]
	}


func _check_language_certificates(out: Dictionary) -> void:
	var state := MemoryAssessment.new()
	state._seed(int(Time.get_unix_time_from_system()))
	state.set_current_user("fresh_lang_user")
	_check(out, "lang_fresh_not_started", state.language_status("ja") == ASSESS_TYPES.LANG_NOT_STARTED, state.language_status("ja"))
	_check(out, "lang_fresh_no_active", state.active_languages().is_empty(), state.active_languages())
	state.set_current_user("reader_demo")
	# Demo/preview seed must not fabricate a NATIVE certificate; only a real passed exam grants ACTIVE.
	_check(out, "lang_seed_native_not_active", not state.has_active_language("vi"), state.active_languages())
	_check(out, "lang_seed_no_active_list", state.active_languages().is_empty(), state.active_languages())
	_check(out, "lang_seed_no_attempts", int(state.language_record("vi").get("attempts", 0)) == 0, state.language_record("vi"))
	_check(out, "lang_seed_no_native_evidence", state.native_evidence_status("vi") != ASSESS_TYPES.LANG_ACTIVE, state.native_evidence_status("vi"))

	state.set_current_user("fresh_lang_user")
	state.set_language_status("ja", ASSESS_TYPES.LANG_PENDING_REVIEW)
	_check(out, "lang_pending_locks_start", not state.language_can_start("ja") and not state.language_lock_reason("ja").is_empty(), state.language_lock_reason("ja"))
	_check(out, "lang_pending_listed", state.pending_languages() == ["ja"], state.pending_languages())
	_check(out, "lang_pending_exam_refused", not bool(state.start_exam_for("ja").get("ok", true)), state.start_exam_for("ja"))
	var pending_gate := CERT_GATE.language_gate("ja", ASSESS_TYPES.LANG_PENDING_REVIEW)
	_check(out, "lang_gate_pending_code", not bool(pending_gate.get("ok", true)) and str(pending_gate.get("code", "")) == "language_exam_pending", pending_gate)
	var missing_gate := CERT_GATE.language_gate("ko", ASSESS_TYPES.LANG_NOT_STARTED)
	_check(out, "lang_gate_missing_action", str(missing_gate.get("action", "")) == CERT_GATE.ACTION_START_LANGUAGE_EXAM, missing_gate)
	_check(out, "lang_gate_reason_both_languages", not CERT_GATE.reason_text(pending_gate, "en").is_empty() and not CERT_GATE.reason_text(pending_gate, "vi").is_empty())

	state.set_language_status("en", ASSESS_TYPES.LANG_ACTIVE)
	_check(out, "lang_active_listed", state.has_active_language("en") and state.active_languages() == ["en"], state.active_languages())
	var cert := CERT_STATE.new()
	cert.bind_assessment(state)
	# Cờ ACTIVE đặt tay không kèm lần thi thật không mở cổng NATIVE: cả hai chiều vẫn đóng.
	_check(out, "lang_cert_bare_status_fail_closed", not cert.can_start("en-vi") and not cert.can_start("ja-vi"), [cert.language_status("en-vi"), cert.language_status("ja-vi")])
	_check(out, "lang_cert_gate_pending", str(cert.language_gate("ja-vi").get("code", "")) == "language_exam_pending", cert.language_gate("ja-vi"))

	var rows := PORTAL.language_cert_rows({
		"active_pairs": ["en-vi"],
		"assessment_statuses": {"en": ASSESS_TYPES.LANG_ACTIVE, "ja": ASSESS_TYPES.LANG_PENDING_REVIEW},
		"ui_code": "en"
	})
	var by_lang := {}
	for row in rows:
		by_lang[str(row.get("language", ""))] = row
	_check(out, "lang_rows_cover_all", rows.size() == ASSESS_TYPES.EXAM_LANGUAGES.size() and by_lang.has("en") and by_lang.has("ja") and by_lang.has("ko"), rows.size())
	_check(out, "lang_rows_active_cert", str(by_lang.get("en", {}).get("action", "")) == "cert_active", by_lang.get("en", {}))
	_check(out, "lang_rows_pending_locked", str(by_lang.get("ja", {}).get("action", "")) == "language_pending" and not str(by_lang.get("ja", {}).get("locked_reason", "")).is_empty(), by_lang.get("ja", {}))
	_check(out, "lang_rows_not_started_nav", str(by_lang.get("ko", {}).get("action", "")) == "start_language_exam", by_lang.get("ko", {}))
	_check(out, "lang_rows_labels_en", str(by_lang.get("ja", {}).get("language_name", "")) == ASSESS_TYPES.language_name("ja", "en")
		and str(by_lang.get("ja", {}).get("assessment_label", "")) == ASSESS_TYPES.language_status_label(ASSESS_TYPES.LANG_PENDING_REVIEW, "en"), by_lang.get("ja", {}))
	var vi_rows := PORTAL.language_cert_rows({"assessment_statuses": {"ja": ASSESS_TYPES.LANG_PENDING_REVIEW}, "ui_code": "vi"})
	var vi_ja := {}
	for row in vi_rows:
		if str(row.get("language", "")) == "ja":
			vi_ja = row
	_check(out, "lang_rows_labels_vi", str(vi_ja.get("language_name", "")) == ASSESS_TYPES.language_name("ja", "vi")
		and str(vi_ja.get("locked_reason", "")).begins_with("Bài đánh giá ngôn ngữ"), vi_ja)

	var job := {
		"id": "job_lang", "story_id": "s9", "story_title": "Đêm Trắng", "author": "Linh San",
		"author_id": "author_linh", "source_language": "vi", "target_language": "ja", "status": "Đang mở"
	}
	var ctx := {
		"viewer": {"account_id": "translator_minhanh", "author": "Minh Anh"}, "active_pairs": ["vi-ja"],
		"taken_keys": {}, "job_open": true, "already_applied": false, "available_ink": 1000.0, "stake_ink": 200.0
	}
	var required_ctx := ctx.duplicate(true)
	required_ctx["language_assessment_status"] = ASSESS_TYPES.LANG_NOT_STARTED
	_check(out, "lang_elig_requires_exam", str(ELIG.evaluate(job, required_ctx).get("code", "")) == "language_exam_required")
	var pending_ctx := ctx.duplicate(true)
	pending_ctx["language_assessment_status"] = ASSESS_TYPES.LANG_PENDING_REVIEW
	_check(out, "lang_elig_pending_blocks", str(ELIG.evaluate(job, pending_ctx).get("code", "")) == "language_exam_pending")
	var active_ctx := ctx.duplicate(true)
	active_ctx["language_assessment_status"] = ASSESS_TYPES.LANG_ACTIVE
	_check(out, "lang_elig_active_ok", bool(ELIG.evaluate(job, active_ctx).get("ok", false)), ELIG.evaluate(job, active_ctx))
	var own := job.duplicate(true)
	own["author_id"] = "translator_minhanh"
	_check(out, "lang_elig_self_before_language", str(ELIG.evaluate(own, required_ctx).get("code", "")) == "self_translation")


func _check_portal_stats(out: Dictionary) -> void:
	var store := StatsStore.new()
	store.translator = {
		"translator_contracts": [
			{"story_id": "s3", "language": "en", "status": "ACCEPTED_ACTIVE_CONTRACT", "revenue_split": {"translator_pct": 30}},
			{"story_id": "s1", "language": "en", "status": "ACCEPTED_ACTIVE_CONTRACT", "revenue_split": {"translator_pct": 30}}
		],
		"author_translation_hubs": {"h5": {"translations": [{"story_id": "s5", "target_language": "ja", "translator_pct": 35}]}}
	}
	var vault := FakeVault.new()
	vault.translation = [
		{"story_id": "s3", "language": "en", "amount_ink": 240.0, "status": VAULT_TYPES.TX_LOCKED, "readers": ["r1", "r2", "r3", "r4", "r5", "r6", "r7", "r8"]},
		{"story_id": "s5", "amount_ink": 86.5, "status": VAULT_TYPES.TX_LOCKED, "readers": ["r1", "r2", "r3", "r4", "r5"]},
		{"story_id": "s1", "language": "en", "amount_ink": 96.0, "status": VAULT_TYPES.TX_RELEASED, "readers": ["r1", "r2", "r3", "r4", "r5", "r6"]}
	]
	vault.ledger = [
		{"id": "VD-TIP1", "type": VAULT_TYPES.TYPE_TIP, "amount_ink": 25.0, "story_id": "s3", "label": "Tip trực tiếp · Chương 8"},
		{"id": "VD-TIP2", "type": VAULT_TYPES.TYPE_TIP, "amount_ink": 10.0, "story_id": "s1", "language": "en", "label": "Tip bản dịch"}
	]
	var app := FakeApp.new()
	app.wallet_vault = vault
	var data: Dictionary = STATS.build(app, store)
	_check(out, "stats_rows_built", int(data.get("row_count", 0)) == 4, data.get("row_count", 0))
	_check(out, "stats_total_ink_real", is_equal_approx(float(data.get("total_ink", 0.0)), 131.075), data.get("total_ink", 0.0))
	_check(out, "stats_total_pi_fixed_rate", is_equal_approx(float(data.get("total_pi", 0.0)), 1.31075), data.get("total_pi", 0.0))
	_check(out, "stats_total_unlocks", int(data.get("total_unlocks", 0)) == 19, data.get("total_unlocks", 0))
	_check(out, "stats_gross_ink", is_equal_approx(float(data.get("gross_ink", 0.0)), 422.5), data.get("gross_ink", 0.0))
	_check(out, "stats_locked_split", is_equal_approx(float(data.get("locked_gross_ink", 0.0)), 326.5), data.get("locked_gross_ink", 0.0))
	_check(out, "stats_released_split", is_equal_approx(float(data.get("released_gross_ink", 0.0)), 96.0), data.get("released_gross_ink", 0.0))
	_check(out, "stats_tip_only_marked", is_equal_approx(float(data.get("tips_ink", 0.0)), 10.0), data.get("tips_ink", 0.0))
	var hub_row := {}
	var zero_row := {}
	for row in data.get("rows", []):
		if str(row.get("story_id", "")) == "s5":
			hub_row = row
		if str(row.get("story_id", "")) == "s2":
			zero_row = row
	_check(out, "stats_hub_share_35", is_equal_approx(float(hub_row.get("share_pct", 0.0)), 35.0), hub_row.get("share_pct", 0.0))
	_check(out, "stats_hub_translator_ink", is_equal_approx(float(hub_row.get("translator_ink", 0.0)), 30.275), hub_row.get("translator_ink", 0.0))
	_check(out, "stats_zero_row_kept", not zero_row.is_empty() and is_equal_approx(float(zero_row.get("translator_ink", -1.0)), 0.0), zero_row)
	_check(out, "stats_no_mint_footer_rate", PTYPES.INK_PER_PI == 100.0)


func _check_recruitment_filter(out: Dictionary) -> void:
	var rows: Array = [
		{"id": "a", "cert_ok": true, "self_owned": false, "accepted": false, "applied": false},
		{"id": "b", "cert_ok": true, "self_owned": true, "accepted": false, "applied": false},
		{"id": "c", "cert_ok": true, "self_owned": false, "accepted": true, "applied": false},
		{"id": "d", "cert_ok": true, "self_owned": false, "accepted": false, "applied": true},
		{"id": "e", "cert_ok": false, "self_owned": false, "accepted": false, "applied": false},
	]
	_check(out, "row_can_accept_only_cert_ok", PORTAL.row_can_accept(rows[0]) and not PORTAL.row_can_accept(rows[1]) and not PORTAL.row_can_accept(rows[2]) and not PORTAL.row_can_accept(rows[3]) and not PORTAL.row_can_accept(rows[4]))
	var matched: Array = PORTAL.filter_by_cert(rows, "match")
	_check(out, "filter_match_keeps_only_acceptables", matched.size() == 1 and str((matched[0] as Dictionary).get("id", "")) == "a", matched)
	_check(out, "filter_all_keeps_every_row", PORTAL.filter_by_cert(rows, "").size() == rows.size())
	# Chiều tuyệt đối: tin EN→VI chỉ nhận chứng chỉ en->vi; vi->en bị chặn.
	var en_vi := {"source_language": "en", "target_language": "vi"}
	var vi_en := {"source_language": "vi", "target_language": "en"}
	_check(out, "direction_en_vi_accepts_en_vi", MARKET.job_matches_cert(en_vi, ["en->vi"]))
	_check(out, "direction_en_vi_rejects_vi_en", not MARKET.job_matches_cert(en_vi, ["vi->en"]))
	_check(out, "direction_vi_en_accepts_vi_en", MARKET.job_matches_cert(vi_en, ["vi->en"]))
	_check(out, "direction_vi_en_rejects_en_vi", not MARKET.job_matches_cert(vi_en, ["en->vi"]))
	_check(out, "copy_translation_center_en", PSTRINGS.t("en", "Trung tâm dịch thuật") == "Translation Center", PSTRINGS.t("en", "Trung tâm dịch thuật"))
	_check(out, "copy_can_accept_en", PSTRINGS.t("en", "Có thể nhận") == "Can accept", PSTRINGS.t("en", "Có thể nhận"))
	_check(out, "copy_can_accept_de", PSTRINGS.t("de", "Có thể nhận") == "Annehmbar", PSTRINGS.t("de", "Có thể nhận"))
	_check(out, "copy_can_accept_vi", PSTRINGS.t("vi", "Có thể nhận") == "Có thể nhận")


func _check_portal_copy_and_sources(out: Dictionary) -> void:
	_check(out, "copy_open_editor_en", PSTRINGS.t("en", "Mở trình dịch") == "Open editor", PSTRINGS.t("en", "Mở trình dịch"))
	_check(out, "copy_vi_keeps_source", PSTRINGS.t("vi", "Mở trình dịch") == "Mở trình dịch", PSTRINGS.t("vi", "Mở trình dịch"))
	_check(out, "copy_default_en", PSTRINGS.t("", "Trung tâm dịch giả") == "Translator center", PSTRINGS.t("", "Trung tâm dịch giả"))
	var blank := 0
	for key in PSTRINGS.EN.keys():
		if str(PSTRINGS.EN[key]).strip_edges().is_empty():
			blank += 1
	_check(out, "copy_no_blank_en", blank == 0 and PSTRINGS.EN.size() >= 90, blank)

	var view_src := FileAccess.get_file_as_string("res://scripts/mobile/m_translator.gd")
	_check(out, "source_no_fake_income_toast", not view_src.contains("42.000đ") and not view_src.contains("+42"), "toast")
	_check(out, "source_apply_rechecks_gate", view_src.contains("var gate := _portal_gate(row, _portal_pairs())"), "gate")
	_check(out, "source_recruitment_cert_filter", view_src.contains("portal_cert_filter == \"match\"") and view_src.contains("func _portal_can_accept(") and view_src.contains("func _refresh_recruitment_rows("), "cert filter")
	_check(out, "source_portal_shows_all_listings", view_src.contains("Mặc định giữ MỌI tin đang mở") and view_src.contains("_portal_can_accept(listed)"), "all listings")
	_check(out, "source_blocked_reason_exact_direction", view_src.contains("Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều %s. Bạn đang có: %s."), "reason")

	var store_src := FileAccess.get_file_as_string("res://scripts/store.gd")
	var start := store_src.find("func translator_submit_chapter")
	var finish := store_src.find("func translator_set_pause")
	var slice := store_src.substr(start, finish - start) if start >= 0 and finish > start else ""
	_check(out, "source_submit_no_fake_ink", not slice.is_empty() and not slice.contains("42000"), slice.length())

	var stats_src := FileAccess.get_file_as_string("res://scripts/translator_stats_engine.gd")
	_check(out, "source_stats_reads_vault", stats_src.contains("wallet_vault"))
	_check(out, "source_stats_no_seed_earnings", not stats_src.contains("get(\"earnings\""), "earnings")

	var ui := PTYPES.UI
	_check(out, "palette_matches_studio", PTYPES.BG == ui.PAPER and PTYPES.SURFACE == ui.SURFACE and PTYPES.FIELD_BG == ui.PAPER_2 and PTYPES.TEXT == ui.INK and PTYPES.LINE == ui.LINE and PTYPES.ACCENT == ui.ACCENT and PTYPES.ACCENT_DARK == ui.ACCENT_DARK, PTYPES.BG)
	_check(out, "palette_gold_and_status", PTYPES.GOLD == ui.GOLD and PTYPES.ACCENT_SOFT == ui.ACCENT_SOFT and PTYPES.OK == ui.OK and PTYPES.DANGER == ui.ACCENT, PTYPES.GOLD)
	_check(out, "palette_dark_card", PTYPES.PINE == ui.PINE and PTYPES.ON_DARK == ui.CREAM and PTYPES.GOLD_ON_DARK == ui.GOLD_BRIGHT, PTYPES.PINE)
	var stats_tab_src := FileAccess.get_file_as_string("res://scripts/mobile/translator_stats_tab.gd")
	_check(out, "source_no_navy_hardcode", not view_src.contains("#071120") and not view_src.contains("#0B192C") and not stats_tab_src.contains("#0A1A2E"), "navy")
