extends RefCounted

## Smoke test cho cơ chế "Quản lý hàng chờ dịch giả & tuyển mới" trên dữ liệu Godot thật:
## - giữ nguyên kết quả đánh giá khi chọn dịch giả từ hàng chờ;
## - tối đa 1 dịch giả/ngôn ngữ, cấm tự dịch truyện của mình;
## - cọc 200 INK chốt đúng một lần từ ESCROW, hàng chờ 30 ngày hoàn đủ 200 INK;
## - hết hàng chờ thì bắt buộc đăng tin tuyển mới (200-500 từ, đúng 10 ảnh chuẩn);
## - thống kê Studio đọc đúng tài khoản, Sáng tác luôn mở, huy hiệu theo tác phẩm.
## Chỉ dùng NetStore/Ví trong bộ nhớ: không đọc ghi user:// và không phát sinh INK.

const RECRUIT = preload("res://scripts/recruitment_flow_state.gd")
const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const AUTHOR_TRANSLATION = preload("res://scripts/author_translation_state.gd")
const AUTHOR_TYPES = preload("res://scripts/author_translation_types.gd")
const OVERVIEW = preload("res://scripts/author_overview_state.gd")
const AUTHOR_STORIES = preload("res://scripts/author_stories_state.gd")
const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const COMIC_TYPES = preload("res://scripts/comic_types.gd")
const PUBLISH_ENGINE = preload("res://scripts/publish_story_engine.gd")
const PUBLISH_STATE = preload("res://scripts/publish_story_state.gd")
const AUTHOR_PUBLISH = preload("res://scripts/author_publish_state.gd")

const AUTHOR := "Hạ Vũ"
const STORY_ID := "s1"
const STORY_TITLE := "Người Giữ Đèn Biển"
const EMPTY_MESSAGE := "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới."
const ACCEPTED_STATUS := "Được chấp nhận · cọc đã dùng, không hoàn lại"
const REFUND_STATUS := "Hết 30 ngày hàng chờ · đã hoàn cọc"


class InMemoryStore extends NetStore:
	func _init() -> void:
		super(false, "res://tests/data/seed_library.json", "res://tests/data/seed_comics.json")

	func _save() -> bool:
		return true

	func _load_save() -> void:
		pass

	func author_account_id(name: String) -> String:
		if name == "Ngọc Hân":
			return "reader_demo"
		if name == AUTHOR:
			return "author_havu"
		return "author_%d" % absi(name.hash())


class InMemoryWallet extends WalletState:
	func _load() -> void:
		pass


class InMemoryComicState extends ComicState:
	func _load() -> void:
		pass


func run() -> Dictionary:
	var out: Dictionary = {}
	var ctx := _build()
	_check_preview(out, ctx)
	_check_select(out, ctx)
	_check_language_taken(out, ctx)
	_check_self_blocked(out, ctx)
	_check_expiry(out, ctx)
	_check_empty_waitlist_and_job(out, ctx)
	_check_candidate_language_fallback(out)
	_check_session_only_accepted(out)
	_check_comic_rules(out, ctx)
	_check_account_stats(out, ctx)
	_check_author_access(out, ctx)
	_check_translator_escrow(out, ctx)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _build() -> Dictionary:
	var store := InMemoryStore.new()
	store.translator = _translator_seed()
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
	wallet.ledger = []
	wallet.stake_translator_application("app_a", STORY_TITLE)
	wallet.stake_translator_application("app_b", STORY_TITLE)
	return {"store": store, "wallet": wallet}


func _translator_seed() -> Dictionary:
	var hub := {
		"jobs": [_job("job_s1_en", "en"), _job("job_s1_ja", "ja"), _job("job_s1_fr", "fr")],
		"applications": [],
		"translations": [],
		"glossary_terms": [],
		"hiring_posts_synced": true,
		"seeded": true
	}
	return {
		"profile": {},
		"reviewer": {},
		"hiring_posts": [],
		"hiring_applications": [
			_application("app_a", "job_s1_en", "Minh Anh", "en", "translator_minhanh"),
			_application("app_b", "job_s1_en", "Bảo Trân", "en", "reader_tier2"),
			_application("app_c", "job_s1_en", "Quốc Huy", "en", "reader_tier3"),
			_application("app_self", "job_s1_ja", AUTHOR, "ja", "author_havu")
		],
		"author_translation_hubs": {AUTHOR: hub},
		"author_translations": [],
		"translator_contracts": [],
		"projects": [],
		"recruitment_flow": {
			"seeded": true,
			"sessions": {
				"app_a": _session("sess_a", "app_a", "job_s1_en", "en", 12),
				"app_b": _session("sess_b", "app_b", "job_s1_en", "en", -1),
				"app_c": _session("sess_c", "app_c", "job_s1_en", "en", 20),
				"app_self": _session("sess_self", "app_self", "job_s1_ja", "ja", 20)
			},
			"reviewer_balances": {},
			"treasury_leaf": 0.0
		}
	}


func _job(job_id: String, language: String) -> Dictionary:
	return {
		"id": job_id, "author": AUTHOR, "author_id": "author_havu",
		"story_id": STORY_ID, "story_title": STORY_TITLE, "genre": "Trinh thám",
		"chapter_count": 4, "chapter_start": 1, "chapter_end": 4,
		"source_language": "vi", "target_language": language,
		"sample_source": "Đoạn văn mẫu để ứng viên dịch thử và hội đồng đối chiếu.",
		"criteria": ["Độ sát nghĩa", "Sự tự nhiên", "Xưng hô & sắc thái"],
		"author_pct": 60, "translator_pct": 30, "platform_pct": 10,
		"unlock_price_leaf": 20.0, "deadline": "30/12/2026",
		"blind_review": true, "status": "Đang mở", "applicant_count": 3
	}


func _application(application_id: String, job_id: String, name: String, language: String, account_id: String) -> Dictionary:
	return {
		"id": application_id, "post_id": job_id, "story_id": STORY_ID,
		"story_title": STORY_TITLE, "author": AUTHOR,
		"lang": language, "target_language": language,
		"lang_name": TYPES.language_name(language), "revenue_share": 30,
		"pen_name": name, "applicant_account_id": account_id, "translator_id": account_id,
		"application_profile": {
			"pen_name": name,
			"sample_translation": "Bản dịch thử giữ đúng sắc thái, xưng hô và nhịp câu của đoạn gốc."
		},
		"status": TYPES.SESSION_WAITLISTED, "stake_locked": true,
		"submitted_at": int(Time.get_unix_time_from_system()) - 40 * 86400,
		"demo": false
	}


func _session(session_id: String, application_id: String, job_id: String, language: String, until_days: int) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var until := now + until_days * 86400 if until_days >= 0 else now - 86400
	return {
		"id": session_id, "application_id": application_id, "job_id": job_id,
		"target_language": language, "language_name": TYPES.language_name(language),
		"genre": "Trinh thám",
		"sample_source": "Đoạn văn mẫu để ứng viên dịch thử và hội đồng đối chiếu.",
		"sample_translation": "Bản dịch thử giữ đúng sắc thái, xưng hô và nhịp câu của đoạn gốc.",
		"started_at": now - 40 * 86400, "expires_at": now - 37 * 86400,
		"status": TYPES.SESSION_WAITLISTED, "base_pool_leaf": TYPES.CANDIDATE_STAKE_INK,
		"waitlist_until": until, "waitlisted_at": now - 10 * 86400,
		"waitlist_deposit_ink": TYPES.CANDIDATE_STAKE_INK,
		"preserved_report": _report(), "report": _report(),
		"staked_reviewer_ids": ["rw_01", "rw_02", "rw_03", "rw_04"],
		"votes": [], "settled_at": now - 37 * 86400, "demo": false
	}


func _report() -> Dictionary:
	return {
		"fidelity_median": 4.6, "naturalness_median": 4.4,
		"voice_median": 4.2, "no_machine_median": 4.8, "median_score": 4.6,
		"reviewer_count": 4, "weighted_split": true, "weight_total_permille": 4000,
		"comments": ["Độ sát nghĩa tốt, xưng hô đúng vai và giữ được sắc thái của đoạn gốc."],
		"outcomes": {
			"rw_01": {"valid": true, "reason": "Đạt chuẩn", "tier": 1, "weight_permille": 1000, "reward_leaf": 52.0},
			"rw_02": {"valid": true, "reason": "Đạt chuẩn", "tier": 1, "weight_permille": 1000, "reward_leaf": 52.0},
			"rw_03": {"valid": true, "reason": "Đạt chuẩn", "tier": 1, "weight_permille": 1000, "reward_leaf": 52.0},
			"rw_04": {"valid": true, "reason": "Đạt chuẩn", "tier": 1, "weight_permille": 1000, "reward_leaf": 52.0}
		}
	}


func _check_preview(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var preview: Dictionary = RECRUIT.waitlist_selection_preview(store, AUTHOR, "app_a", wallet)
	_check(out, "preview_ok", bool(preview.get("ok", false)), str(preview.get("code", "")))
	_check(out, "preview_from_waitlist", bool(preview.get("from_waitlist", false)))
	_check(out, "preview_deposit_held", str(preview.get("deposit_state", "")) == "held")
	_check(out, "preview_deposit_200", is_equal_approx(float(preview.get("deposit_ink", 0.0)), TYPES.CANDIDATE_STAKE_INK), preview.get("deposit_ink", 0.0))
	var report: Dictionary = preview.get("preserved_report", {})
	_check(out, "preview_keeps_fidelity", is_equal_approx(float(report.get("fidelity_median", 0.0)), 4.6))
	_check(out, "preview_keeps_naturalness", is_equal_approx(float(report.get("naturalness_median", 0.0)), 4.4))
	_check(out, "preview_keeps_score", is_equal_approx(float(report.get("median_score", 0.0)), 4.6))
	_check(out, "preview_keeps_comments", (report.get("comments", []) as Array).size() > 0)
	_check(out, "preview_hides_outcomes", not report.has("outcomes"))
	_check(out, "preview_does_not_mutate", wallet.translator_application_stakes.has("app_a"))


func _check_select(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	for reviewer_id in ["rw_01", "rw_02", "rw_03", "rw_04"]:
		wallet.stake_recruitment_review("sess_a", reviewer_id)
	var system_before := _system_total(wallet, state)
	var available_before := wallet.available_leaf
	var result: Dictionary = RECRUIT.select_waitlisted(store, AUTHOR, "app_a", wallet)
	_check(out, "select_ok", bool(result.get("ok", false)), str(result.get("message", "")))
	_check(out, "select_from_waitlist", bool(result.get("from_waitlist", false)))
	_check(out, "select_no_extra_author_charge", is_equal_approx(wallet.available_leaf, available_before))
	_check(out, "select_stake_consumed", not wallet.translator_application_stakes.has("app_a"))
	_check(out, "select_pool_closed", not wallet.recruitment_pool_stakes.has("sess_a"))
	var session: Dictionary = RECRUIT.session_for_application(store, "app_a")
	_check(out, "select_session_accepted", str(session.get("status", "")) == TYPES.SESSION_ACCEPTED)
	_check(out, "select_session_from_waitlist", bool(session.get("selected_from_waitlist", false)))
	_check(out, "select_session_deposit_committed", bool(session.get("deposit_committed", false)))
	var preserved: Dictionary = session.get("preserved_report", {})
	_check(out, "select_session_report_kept", is_equal_approx(float(preserved.get("median_score", 0.0)), 4.6))
	_check(out, "select_contract_active", str((result.get("contract", {}) as Dictionary).get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT")
	_check(out, "select_ledger_committed", _has_ledger_status(wallet, ACCEPTED_STATUS))
	var balances: Dictionary = state.get("reviewer_balances", {})
	var paid := 0.0
	for reviewer_id in balances.keys():
		paid += float(balances[reviewer_id])
	var treasury := float(state.get("treasury_leaf", 0.0))
	var expected_pool := TYPES.CANDIDATE_STAKE_INK + 4.0 * TYPES.REVIEWER_STAKE_INK
	_check(out, "select_pool_split_exact", is_equal_approx(paid + treasury, expected_pool), "%s + %s vs %s" % [paid, treasury, expected_pool])
	_check(out, "select_closed_economy", is_equal_approx(_system_total(wallet, state), system_before))


func _check_language_taken(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var preview: Dictionary = RECRUIT.waitlist_selection_preview(store, AUTHOR, "app_c", wallet)
	_check(out, "language_taken_blocked", not bool(preview.get("ok", true)) and str(preview.get("code", "")) == "language_taken", str(preview.get("code", "")))


func _check_self_blocked(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var preview: Dictionary = RECRUIT.waitlist_selection_preview(store, AUTHOR, "app_self", wallet)
	_check(out, "self_translation_blocked", not bool(preview.get("ok", true)) and str(preview.get("code", "")) == "self_translation", str(preview.get("code", "")))
	_check(out, "self_stake_untouched", not wallet.translator_application_stakes.has("app_self"))


func _check_expiry(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var state: Dictionary = store.translator.get("recruitment_flow", {})
	var available_before := wallet.available_leaf
	var locked_before := wallet.locked_leaf
	var system_before := _system_total(wallet, state)
	var expired: Array = RECRUIT.process_waitlist(store, wallet)
	var found := false
	for item in expired:
		if str((item as Dictionary).get("application_id", "")) == "app_b":
			found = true
	_check(out, "expiry_refunded_app_b", found)
	_check(out, "expiry_available_plus_200", is_equal_approx(wallet.available_leaf, available_before + TYPES.CANDIDATE_STAKE_INK))
	_check(out, "expiry_locked_minus_200", is_equal_approx(wallet.locked_leaf, locked_before - TYPES.CANDIDATE_STAKE_INK))
	_check(out, "expiry_no_ink_created", is_equal_approx(_system_total(wallet, state), system_before))
	var session: Dictionary = RECRUIT.session_for_application(store, "app_b")
	_check(out, "expiry_session_status", str(session.get("status", "")) == TYPES.SESSION_EXPIRED)
	_check(out, "expiry_session_refunded", bool(session.get("expired_refunded", false)) and is_equal_approx(float(session.get("refund_ink", 0.0)), TYPES.CANDIDATE_STAKE_INK), session.get("refund_ink", 0.0))
	var application := _store_application(store, "app_b")
	_check(out, "expiry_application_unlocked", not bool(application.get("stake_locked", true)))
	_check(out, "expiry_application_refunded", bool(application.get("deposit_refunded", false)))
	_check(out, "expiry_ledger_refund", _has_ledger_status(wallet, REFUND_STATUS))
	var preview: Dictionary = RECRUIT.waitlist_selection_preview(store, AUTHOR, "app_b", wallet)
	_check(out, "expired_cannot_be_selected", not bool(preview.get("ok", true)) and str(preview.get("code", "")) == "expired")


func _check_empty_waitlist_and_job(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var wallet: WalletState = ctx["wallet"]
	var summary: Dictionary = RECRUIT.waitlist_summary(store, AUTHOR, STORY_ID, "fr")
	_check(out, "empty_waitlist_requires_new", bool(summary.get("requires_new_job", false)))
	_check(out, "empty_waitlist_message", str(summary.get("message", "")) == EMPTY_MESSAGE, str(summary.get("message", "")))
	var accepted_summary: Dictionary = RECRUIT.waitlist_summary(store, AUTHOR, STORY_ID, "en")
	_check(out, "accepted_language_not_requires_new", bool(accepted_summary.get("has_accepted", false)) and not bool(accepted_summary.get("requires_new_job", true)))
	var available_before := wallet.available_leaf
	var locked_before := wallet.locked_leaf
	var short_payload := _job_payload(199)
	var short_result: Dictionary = AUTHOR_TRANSLATION.create_job(store, AUTHOR, short_payload)
	_check(out, "new_job_rejects_199_words", not bool(short_result.get("ok", true)))
	var long_payload := _job_payload(501)
	var long_result: Dictionary = AUTHOR_TRANSLATION.create_job(store, AUTHOR, long_payload)
	_check(out, "new_job_rejects_501_words", not bool(long_result.get("ok", true)))
	var payload := _job_payload(250)
	var created: Dictionary = AUTHOR_TRANSLATION.create_job(store, AUTHOR, payload)
	_check(out, "new_job_ok_250_words", bool(created.get("ok", false)), str(created.get("message", "")))
	var job: Dictionary = created.get("job", {})
	_check(out, "new_job_story", str(job.get("story_id", "")) == STORY_ID)
	_check(out, "new_job_languages", str(job.get("source_language", "")) == "vi" and str(job.get("target_language", "")) == "fr")
	_check(out, "new_job_criteria", (job.get("criteria", []) as Array).size() >= 2 and (job.get("criteria", []) as Array).size() <= 3)
	_check(out, "new_job_split", is_equal_approx(float(job.get("author_pct", 0.0)), 60.0) and is_equal_approx(float(job.get("translator_pct", 0.0)), 30.0) and is_equal_approx(float(job.get("platform_pct", 0.0)), 10.0))
	_check(out, "new_job_blind_review", bool(job.get("blind_review", false)))
	_check(out, "new_job_deadline", not str(job.get("deadline", "")).is_empty())
	_check(out, "new_job_unlock_price", float(job.get("unlock_price_leaf", 0.0)) > 0.0)
	_check(out, "new_job_free_no_wallet_change", is_equal_approx(wallet.available_leaf, available_before) and is_equal_approx(wallet.locked_leaf, locked_before))
	_check(out, "new_job_listed_for_translators", _has_open_post(store, "fr"))
	var fresh_summary: Dictionary = RECRUIT.waitlist_summary(store, AUTHOR, STORY_ID, "fr")
	_check(out, "fresh_post_is_recruiting", bool(fresh_summary.get("recruiting", false)) and not bool(fresh_summary.get("requires_new_job", true)), str(fresh_summary.get("message", "")))
	var second: Dictionary = AUTHOR_TRANSLATION.create_job(store, AUTHOR, payload)
	_check(out, "second_post_ok", bool(second.get("ok", false)), str(second.get("message", "")))
	var open_for_pair: int = 0
	for hub_job in AUTHOR_TRANSLATION.ensure(store, AUTHOR).get("jobs", []):
		if str(hub_job.get("story_id", "")) == STORY_ID and str(hub_job.get("target_language", "")) == "fr" and str(hub_job.get("status", "")) == AUTHOR_TYPES.JOB_OPEN:
			open_for_pair += 1
	_check(out, "new_post_supersedes_open_job", open_for_pair == 1, "open=%d" % open_for_pair)
	_check(out, "superseded_post_closed_in_market", _open_post_count(store, "fr") == 1, "posts=%d" % _open_post_count(store, "fr"))


## Hồ sơ "Chờ tác giả xem hồ sơ" lưu target_language rỗng ở application; ngôn ngữ
# phải lấy từ phiên đánh giá, nếu không hàng chờ báo hết sai trong khi vẫn còn ứng viên.
func _check_candidate_language_fallback(out: Dictionary) -> void:
	var store := InMemoryStore.new()
	var application := _application("app_no_lang", "job_x_en", "Ngọc Hân", "", "reader_demo")
	application["job_id"] = "job_x_en"
	store.translator = {
		"profile": {}, "reviewer": {}, "hiring_posts": [],
		"hiring_applications": [application],
		"author_translation_hubs": {AUTHOR: {"jobs": [_job("job_x_en", "en")], "applications": [], "translations": [], "glossary_terms": [], "seeded": true}},
		"author_translations": [], "translator_contracts": [], "projects": [],
		"recruitment_flow": {
			"seeded": true,
			"sessions": {"app_no_lang": _session("sess_no_lang", "app_no_lang", "job_x_en", "en", 10)},
			"reviewer_balances": {}, "treasury_leaf": 0.0
		}
	}
	var candidates: Array = RECRUIT.author_candidates(store, AUTHOR)
	var row: Dictionary = candidates[0] if not candidates.is_empty() else {}
	_check(out, "candidate_language_from_session", str(row.get("target_language", "")) == "en")
	var summary: Dictionary = RECRUIT.waitlist_summary(store, AUTHOR, STORY_ID, "en")
	_check(out, "candidate_keeps_queue_alive", not bool(summary.get("requires_new_job", true)))
	_check(out, "candidate_queue_message_empty", str(summary.get("message", "")) == "", str(summary.get("message", "")))


func _check_session_only_accepted(out: Dictionary) -> void:
	var store := InMemoryStore.new()
	var session := _session("sess_accepted_only", "app_accepted_only", "job_s1_ko", "ko", 20)
	session["status"] = TYPES.SESSION_ACCEPTED
	store.translator = {
		"profile": {}, "reviewer": {}, "hiring_posts": [],
		"hiring_applications": [],
		"author_translation_hubs": {AUTHOR: {"jobs": [_job("job_s1_ko", "ko")], "applications": [], "translations": [], "glossary_terms": [], "seeded": true}},
		"author_translations": [], "translator_contracts": [], "projects": [],
		"recruitment_flow": {
			"seeded": true,
			"sessions": {"app_accepted_only": session},
			"reviewer_balances": {}, "treasury_leaf": 0.0
		}
	}
	var rows: Array = RECRUIT.author_candidates(store, AUTHOR)
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	_check(out, "session_only_candidate_found", rows.size() == 1, "rows=%d" % rows.size())
	_check(out, "session_only_accepted_status", str(row.get("status", "")) == TYPES.SESSION_ACCEPTED)
	var report: Dictionary = row.get("report", {})
	_check(out, "session_only_keeps_report", is_equal_approx(float(report.get("fidelity_median", 0.0)), 4.6))
	var summary: Dictionary = RECRUIT.waitlist_summary(store, AUTHOR, STORY_ID, "ko")
	_check(out, "session_only_has_accepted", bool(summary.get("has_accepted", false)))
	_check(out, "session_only_not_requires_new", not bool(summary.get("requires_new_job", true)))

func _job_payload(word_count: int) -> Dictionary:
	return {
		"story_id": STORY_ID, "source_language": "vi", "target_language": "fr",
		"sample_source": _words(word_count),
		"criteria": ["fidelity", "naturalness", "voice"],
		"author_pct": 60.0, "translator_pct": 30.0, "platform_pct": 10.0,
		"blind_review": true, "deadline": "30/12/2026",
		"unlock_price_leaf": 20.0, "chapter_start": 1, "chapter_end": 1
	}


func _words(count: int) -> String:
	var parts: PackedStringArray = []
	for index in range(count):
		parts.append("chữ")
	return " ".join(parts)


func _check_comic_rules(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var spec: Dictionary = store.comic_image_spec()
	var c1: Dictionary = store.comic_by_id("c1")
	var ch1_images: Array = COMIC_ENGINE.chapter_images(c1, 1)
	var ten_ids: Array = []
	var eleven_ids: Array = []
	for index in range(ch1_images.size()):
		if index < 10:
			ten_ids.append(str(ch1_images[index].get("id", "")))
		if index < 11:
			eleven_ids.append(str(ch1_images[index].get("id", "")))
	_check(out, "comic_9_of_10_rejected", not bool(COMIC_ENGINE.validate_test_selection(ch1_images, ten_ids.slice(0, 9)).get("ok", true)))
	_check(out, "comic_11_rejected", not bool(COMIC_ENGINE.validate_test_selection(ch1_images, eleven_ids).get("ok", true)))
	_check(out, "comic_10_accepted", bool(COMIC_ENGINE.validate_test_selection(ch1_images, ten_ids).get("ok", false)))
	var narrow := {"id": "narrow", "label": "Ảnh hẹp", "width": 320, "height": 1620, "size_kb": 900.0, "format": "JPG"}
	var narrow_check: Dictionary = COMIC_ENGINE.validate_images([narrow], spec)
	_check(out, "comic_narrow_image_rejected", not bool(narrow_check.get("ok", true)) and int(narrow_check.get("failed_count", 0)) == 1)
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 5000.0
	wallet.locked_leaf = 0.0
	wallet.translator_application_locked_leaf = 0.0
	wallet.translator_application_stakes = {}
	wallet.ledger = []
	var state := InMemoryComicState.new()
	state.persist_enabled = false
	state.initialize(store, wallet, null)
	state.reset_progress()
	var c2: Dictionary = store.comic_by_id("c2")
	var ch2_images: Array = COMIC_ENGINE.chapter_images(c2, 1)
	var valid_ids: Array = []
	var narrow_id := ""
	for image in ch2_images:
		if bool(COMIC_ENGINE.validate_image(image, spec).get("ok", false)):
			if valid_ids.size() < 10:
				valid_ids.append(str(image.get("id", "")))
		else:
			narrow_id = str(image.get("id", ""))
	_check(out, "comic_chapter_has_10_valid", valid_ids.size() == 10 and not narrow_id.is_empty())
	var picked: Dictionary = state.set_selection("c2", 1, valid_ids)
	_check(out, "comic_set_selection_ok", bool(picked.get("ok", false)))
	var mixed: Array = valid_ids.duplicate()
	mixed[9] = narrow_id
	var blocked: Dictionary = state.set_selection("c2", 1, mixed)
	_check(out, "comic_set_selection_blocks_narrow", not bool(blocked.get("ok", true)) and str(blocked.get("message", "")).contains("chưa đạt chuẩn kích thước"))
	var empty: Dictionary = state.waitlist_summary("c3", "ko")
	_check(out, "comic_empty_waitlist_requires_new", bool(empty.get("requires_new_job", false)))
	_check(out, "comic_empty_waitlist_message", str(empty.get("message", "")) == EMPTY_MESSAGE)
	var now := state.now()
	state.applications.push_front({
		"id": "capp_self", "post_id": "cp_c3_ja", "story_id": "c3",
		"story_title": "Ký Ức Cửa Hàng Sách", "author": "Linh San",
		"language": "ja", "language_name": "日本語",
		"applicant": "Linh San", "applicant_id": "author_linhsan", "pen_name": "Linh San",
		"test_image_count": 10, "note": "Bài test tự dịch để kiểm tra rào chắn xung đột lợi ích.",
		"status": COMIC_TYPES.STATUS_APPLIED, "mine": false, "applied_at": now, "decided_at": 0,
		"waitlist_started_at": 0, "waitlist_until": 0, "refunded_at": 0,
		"deposit_ink": TYPES.CANDIDATE_STAKE_INK, "deposit_consumed": false,
		"review": _comic_review(90), "has_translator_badge": false
	})
	var self_result: Dictionary = state.accept("capp_self")
	_check(out, "comic_self_translation_blocked", str(self_result.get("code", "")) == "self_translation")
	var review := _comic_review(88)
	state.applications.push_front({
		"id": "capp_wl_01", "post_id": "cp_c3_ja", "story_id": "c3",
		"story_title": "Ký Ức Cửa Hàng Sách", "author": "Linh San",
		"language": "ja", "language_name": "日本語",
		"applicant": "Ngọc Hân", "applicant_id": "reader_demo", "pen_name": "Ngọc Hân",
		"test_image_count": 10, "note": "Bài test 10 ảnh đã đối chiếu thoại và sắc thái nhân vật.",
		"status": COMIC_TYPES.STATUS_WAITLISTED, "mine": true, "applied_at": now - 40 * 86400, "decided_at": 0,
		"waitlist_started_at": now - 5 * 86400, "waitlist_until": now + 25 * 86400, "refunded_at": 0,
		"deposit_ink": TYPES.CANDIDATE_STAKE_INK, "deposit_consumed": false,
		"review": review.duplicate(true), "has_translator_badge": false
	})
	var stake: Dictionary = wallet.stake_translator_application("capp_wl_01", "Ký Ức Cửa Hàng Sách")
	_check(out, "comic_waitlist_stake_ok", bool(stake.get("ok", false)))
	var available_before := wallet.available_leaf
	var chosen: Dictionary = state.accept("capp_wl_01")
	_check(out, "comic_waitlist_accept_ok", bool(chosen.get("ok", false)), str(chosen.get("message", "")))
	_check(out, "comic_waitlist_from_waitlist", bool(chosen.get("from_waitlist", false)))
	var chosen_app: Dictionary = chosen.get("application", {})
	_check(out, "comic_waitlist_report_preserved", int((chosen_app.get("preserved_report", {}) as Dictionary).get("meaning", 0)) == 88)
	_check(out, "comic_waitlist_no_extra_charge", is_equal_approx(wallet.available_leaf, available_before))
	_check(out, "comic_waitlist_deposit_committed", is_equal_approx(float(chosen.get("forfeited_ink", 0.0)), COMIC_TYPES.APPLICANT_STAKE_INK) and not wallet.translator_application_stakes.has("capp_wl_01"), chosen.get("forfeited_ink", 0.0))
	_check(out, "comic_waitlist_one_translator", state.accepted_name("c3", "ja") == "Ngọc Hân")
	_check(out, "comic_waitlist_summary_satisfied", not bool(state.waitlist_summary("c3", "ja").get("requires_new_job", true)))


func _comic_review(score: int) -> Dictionary:
	return {
		"meaning": score, "naturalness": score - 1, "voice": score - 2,
		"no_machine": mini(100, score + 3), "reviewers": 5,
		"reviewer_payout_ink": 40.0, "review_days": 10
	}


func _check_account_stats(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	var reader_revenue: Dictionary = OVERVIEW.revenue(store, "Ngọc Hân", "all")
	_check(out, "stats_reader_revenue_zero", is_equal_approx(float(reader_revenue.get("total_leaf", -1.0)), 0.0))
	_check(out, "stats_reader_translation_empty", (AUTHOR_TRANSLATION.ensure(store, "Ngọc Hân").get("jobs", []) as Array).is_empty())
	_check(out, "stats_reader_stories_empty", AUTHOR_STORIES.filtered(store, "Ngọc Hân", "", "all").is_empty())
	store.creator[AUTHOR] = {
		"revenue": 260, "holding": 0, "xp": 0,
		"rank": "Hạng Nhì", "unlock_gross_ink": 288.0,
	}
	var author_revenue: Dictionary = OVERVIEW.revenue(store, AUTHOR, "all")
	_check(out, "stats_author_revenue_positive", float(author_revenue.get("total_leaf", 0.0)) > 0.0)
	var owned := false
	for story in store.stories_by_author(AUTHOR):
		if str((story as Dictionary).get("id", "")) == STORY_ID:
			owned = true
	_check(out, "stats_author_owns_story", owned)


func _check_author_access(out: Dictionary, ctx: Dictionary) -> void:
	var store: NetStore = ctx["store"]
	store.current_role = "reader"
	_check(out, "author_publish_always_open", store.author_can_publish())
	_check(out, "reader_can_open_create", store.role_allows("create"))
	_check(out, "reader_can_publish", store.role_allows("publish"))
	store.set_account_identity("reader_demo")
	var wallet := InMemoryWallet.new()
	wallet.persist_enabled = false
	wallet.initialize(store)
	wallet.available_leaf = 999.0
	wallet.locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	var author_publish := AUTHOR_PUBLISH.new(wallet, store)
	var publish_state := PUBLISH_STATE.new()
	publish_state.initialize(store, wallet, author_publish, "Ngọc Hân")
	var draft: Dictionary = PUBLISH_ENGINE.empty_draft()
	draft["title"] = STORY_TITLE
	draft["synopsis"] = "Một ngọn hải đăng cuối cùng cần người giữ, và bóng tối ngoài khơi đang chậm rãi tiến vào bờ khi không còn ai nhắc tới nó nữa."
	draft["chapter_body"] = "Gió đêm quật vào mặt kính ngọn hải đăng. Cô thắp ngọn lửa lên đúng giờ, dù không còn con tàu nào đi ngang vịnh. Ngoài khơi, một ánh sáng lạ bắt đầu nhấp nháy đáp lại, gần hơn mỗi đêm."
	draft["rights_confirmed"] = true
	var poor: Dictionary = publish_state.publish(draft)
	_check(out, "publish_blocks_under_1000", not bool(poor.get("ok", true)) and str(poor.get("code", "")) == "insufficient_balance")
	_check(out, "publish_no_badge_under_1000", not store.author_badge_active())
	_check(out, "publish_no_story_under_1000", store.stories_by_author("Ngọc Hân").is_empty())
	wallet.available_leaf = 5000.0
	var published: Dictionary = publish_state.publish(draft)
	_check(out, "publish_ok_at_1000", bool(published.get("ok", false)), str(published.get("message", "")))
	_check(out, "publish_escrow_locked_1000", is_equal_approx(wallet.story_escrow_locked_leaf, 1000.0))
	_check(out, "publish_available_after_escrow", is_equal_approx(wallet.available_leaf, 4000.0))
	var escrow: Dictionary = published.get("escrow", {})
	_check(out, "publish_escrow_90_days", int(escrow.get("refund_due_at", 0)) - int(escrow.get("started_at", 0)) == 90 * 86400)
	_check(out, "publish_badge_activated", store.author_badge_active())
	store.author_program["accounts"] = {"reader_demo": {"badge": false, "status": "inactive"}}
	_check(out, "badge_follows_published_story", store.author_badge_active())
	_check(out, "badge_locks_moderation", not store.role_allows("moderate"))


func _store_application(store: NetStore, application_id: String) -> Dictionary:
	for application in store.translator_hiring_applications():
		if str((application as Dictionary).get("id", "")) == application_id:
			return application
	return {}


func _has_ledger_status(wallet: WalletState, status_text: String) -> bool:
	for entry in wallet.ledger:
		if str((entry as Dictionary).get("status", "")) == status_text:
			return true
	return false


func _has_open_post(store: NetStore, language: String) -> bool:
	for post in store.translator_hiring_posts():
		var item: Dictionary = post
		if str(item.get("author", "")) != AUTHOR:
			continue
		if str(item.get("target_language", item.get("code", ""))) == language and str(item.get("status", "")) == "Đang mở":
			return true
	return false


func _open_post_count(store: NetStore, language: String) -> int:
	var count := 0
	for raw in store.translator_hiring_posts():
		var post: Dictionary = raw
		if str(post.get("author", "")) != AUTHOR:
			continue
		if str(post.get("target_language", post.get("code", ""))) == language and str(post.get("status", "")) == "Đang mở":
			count += 1
	return count


func _system_total(wallet: WalletState, state: Dictionary) -> float:
	var total := wallet.ink_on_hand()
	var balances: Dictionary = state.get("reviewer_balances", {})
	for reviewer_id in balances.keys():
		total += float(balances[reviewer_id])
	total += float(state.get("treasury_leaf", 0.0))
	return snappedf(total, 0.01)


func _check_translator_escrow(out: Dictionary, ctx: Dictionary) -> void:
	var wallet: WalletState = ctx["wallet"]
	var now := int(Time.get_unix_time_from_system())
	var first: Dictionary = wallet.lock_translator_escrow(STORY_ID, STORY_TITLE, "Minh Anh", "translator_minhanh", "app_a", now)
	_check(out, "translator_escrow_created", bool(first.get("ok", false)), str(first.get("message", "")))
	_check(out, "translator_escrow_1000", is_equal_approx(float(wallet.translator_escrow_locked_leaf), 1000.0), str(wallet.translator_escrow_locked_leaf))
	_check(out, "translator_escrow_one_per_story", wallet.translator_escrows.size() == 1, str(wallet.translator_escrows.size()))
	var record: Dictionary = wallet.translator_escrow_record(STORY_ID)
	_check(out, "translator_escrow_365_seconds", int(record.get("refund_due_at", 0)) - int(record.get("started_at", 0)) == 365 * 86400)
	var second: Dictionary = wallet.lock_translator_escrow(STORY_ID, STORY_TITLE, "Bảo Trân", "reader_tier2", "app_b", now)
	_check(out, "translator_escrow_no_duplicate", bool(second.get("ok", false)) and wallet.translator_escrows.size() == 1)
	var refunded: Dictionary = wallet.refund_translator_escrow(STORY_ID)
	_check(out, "translator_escrow_refund_1000", bool(refunded.get("ok", false)) and is_equal_approx(float(wallet.translator_escrow_locked_leaf), 0.0), str(refunded))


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
