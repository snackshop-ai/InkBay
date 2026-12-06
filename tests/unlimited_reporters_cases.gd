extends RefCounted

## Probe: 5 reports is only the threshold that opens moderation, never a cap.
## Verifies unlimited distinct reporters, one active report per account, and
## that late reporters' 20 INK deposits are still settled.


class StubStore extends RefCounted:
	var works: Dictionary = {}
	var comics: Dictionary = {}
	var reports: Array = []
	var translator: Dictionary = {}

	func story_by_id(story_id: String) -> Dictionary:
		return works.get(story_id, {})

	func comic_by_id(story_id: String) -> Dictionary:
		return comics.get(story_id, {})

	func author_account_id(author_name: String) -> String:
		return "author_probe_%d" % absi(author_name.hash())

	func report(story_id: String, reason: String, details: Dictionary = {}) -> void:
		var row := {"story_id": story_id, "reason": reason}
		for key in details:
			row[key] = details[key]
		reports.append(row)

	func _save() -> void:
		pass


const NOW := 1764000000
const MISS_PATH := "user://__probe_unlimited_reporters_missing.json"


func run() -> Dictionary:
	var out: Dictionary = {}
	_story_probe(out)
	_translation_probe(out)
	_reason_aggregation_probe(out)
	out["probe_total"] = _bool_count(out)
	out["probe_failed_count"] = _failed_count(out)
	out["probe_passed"] = _failed_count(out) == 0
	return out


func _story_probe(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := {
		"id": "story_probe_unlimited",
		"slug": "story_probe_unlimited",
		"title": "Tac pham kiem thu",
		"author": "Ha Vu",
		"origin": AuthorPublishTypes.ORIGINAL_CREATION
	}
	store.works[str(story["id"])] = story.duplicate(true)
	var wallets := {}
	for index in range(8):
		wallets["sim_reader_%02d" % index] = _wallet(500.0)
	var state := ReportCenterState.new()
	state.persist_enabled = false
	state.save_path = MISS_PATH
	state.now_override = NOW
	state.initialize(store, wallets["sim_reader_00"], "sim_reader_00")
	_seed_open_center(state)
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)

	var results: Array = []
	for index in range(8):
		var uid := "sim_reader_%02d" % index
		state.set_current_user(uid)
		state.wallet = wallets[uid]
		results.append(state.submit_report(
			story,
			StoryOriginEngine.REASON_COPYRIGHT,
			"Bang chung doc lap so %d: doan van trung khop voi ban goc va co moc thoi gian ro rang." % index,
			"Ca bo truyen",
			"story",
			"Doc gia %d" % index
		))

	var all_ok := true
	for index in range(8):
		if not bool((results[index] as Dictionary).get("ok", false)):
			all_ok = false
	_check(out, "story_eight_reports_all_ok", all_ok, _messages(results))

	var case_data: Dictionary = state.cases[0] if state.cases.size() > 0 else {}
	_check(out, "story_single_open_case", state.cases.size() == 1, state.cases.size())
	_check(out, "story_stage_collect_until_window_ends", str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT, case_data.get("stage", ""))
	_check(out, "story_reporter_count_8", state.reporter_count(case_data, true) == 8, state.reporter_count(case_data, true))
	_check(out, "story_fifth_message_opened", str((results[4] as Dictionary).get("message", "")).contains("5/5"), (results[4] as Dictionary).get("message", ""))
	_check(out, "story_sixth_message_moderation", str((results[5] as Dictionary).get("message", "")).contains("kiểm duyệt"), (results[5] as Dictionary).get("message", ""))
	_check(out, "story_eighth_still_accepted", bool((results[7] as Dictionary).get("ok", false)), (results[7] as Dictionary).get("message", ""))

	var expiry: Dictionary = state.simulate_expire_window(str(case_data.get("id", "")))
	_check(out, "story_stage_l1_after_window", bool(expiry.get("ok", false)) and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_L1, expiry.get("message", ""))

	var each_locked := true
	var total_locked := 0.0
	for index in range(8):
		var w: WalletState = wallets["sim_reader_%02d" % index]
		total_locked += w.report_deposit_locked_leaf
		if not is_equal_approx(w.available_leaf, 480.0) or not is_equal_approx(w.report_deposit_locked_leaf, 20.0):
			each_locked = false
	_check(out, "story_each_wallet_locked_20", each_locked)
	_check(out, "story_total_locked_160", is_equal_approx(total_locked, 160.0), total_locked)

	state.set_current_user("sim_reader_00")
	state.wallet = wallets["sim_reader_00"]
	var duplicate: Dictionary = state.submit_report(
		story,
		StoryOriginEngine.REASON_COPYRIGHT,
		"Bang chung doc lap so 0: doan van trung khop voi ban goc va co moc thoi gian ro rang.",
		"Ca bo truyen",
		"story",
		"Doc gia 0"
	)
	_check(out, "story_duplicate_same_account_blocked", not bool(duplicate.get("ok", false)), duplicate.get("message", ""))
	_check(out, "story_duplicate_does_not_add", state.reporter_count(case_data, true) == 8, state.reporter_count(case_data, true))

	var fresh_block := state.report_block_reason("story_probe_unlimited", StoryOriginEngine.REASON_COPYRIGHT, "sim_other_reader")
	_check(out, "story_fresh_reader_not_blocked", fresh_block.is_empty(), fresh_block)
	_check(out, "story_badge_hidden_before_confirm", CreatorWorksEngine.confirmed_violation_case(state.cases).is_empty())


func _translation_probe(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := {
		"id": "story_probe_translation",
		"slug": "story_probe_translation",
		"title": "Tac pham dich kiem thu",
		"author": "Ha Vu",
		"origin": AuthorPublishTypes.ORIGINAL_CREATION,
		"content_language": "vi"
	}
	store.works[str(story["id"])] = story.duplicate(true)
	store.translator = {
		"translator_contracts": [{
			"id": "contract_probe_1",
			"story_id": "story_probe_translation",
			"status": "ACCEPTED_ACTIVE_CONTRACT",
			"language": "en",
			"language_name": "English",
			"translator": "Dich gia probe",
			"translator_user_id": "sim_translator",
			"application_id": "app_probe_1",
			"story_title": "Tac pham dich kiem thu",
			"author": "Ha Vu",
			"warning_count": 0
		}],
		"hiring_applications": [{"id": "app_probe_1", "applicant_account_id": "sim_translator", "quality_breach_status": ""}],
		"author_translations": [],
		"author_translation_hubs": {}
	}
	var author_id := store.author_account_id("Ha Vu")
	var wallets := {"sim_translator": _wallet(500.0)}
	wallets[author_id] = _wallet(500.0)
	for index in range(7):
		wallets["sim_tr_reader_%02d" % index] = _wallet(500.0)
	var state := ReportCenterState.new()
	state.persist_enabled = false
	state.save_path = MISS_PATH + ".2"
	state.now_override = NOW
	state.initialize(store, wallets["sim_tr_reader_00"], "sim_tr_reader_00")
	_seed_open_center(state)
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)

	var results: Array = []
	for index in range(6):
		var uid := "sim_tr_reader_%02d" % index
		state.set_current_user(uid)
		state.wallet = wallets[uid]
		results.append(state.submit_translation_report(
			"story_probe_translation",
			"en",
			1,
			"Mo ta loi chat luong ban dich so %d du dai de hoi dong doi chieu." % index,
			"Doc gia %d" % index
		))

	var all_ok := true
	for index in range(6):
		if not bool((results[index] as Dictionary).get("ok", false)):
			all_ok = false
	_check(out, "translation_six_reports_all_ok", all_ok, _messages(results))
	var case_data: Dictionary = state.cases[0] if state.cases.size() > 0 else {}
	_check(out, "translation_single_case", state.cases.size() == 1, state.cases.size())
	_check(out, "translation_stage_collect_until_window_ends", str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT, case_data.get("stage", ""))
	_check(out, "translation_reporter_count_6", state.reporter_count(case_data, true) == 6, state.reporter_count(case_data, true))

	var expiry: Dictionary = state.simulate_expire_window(str(case_data.get("id", "")))
	_check(out, "translation_stage_l1_after_window", bool(expiry.get("ok", false)) and str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_L1, expiry.get("message", ""))
	state.simulate_l1_consensus(str(case_data.get("id", "")), ReportCenterTypes.VERDICT_VIOLATION)
	_check(out, "translation_confirmed_stage", str(state.case_stage(case_data)) == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE, state.case_stage(case_data))

	var late_uid := "sim_tr_reader_06"
	state.set_current_user(late_uid)
	state.wallet = wallets[late_uid]
	var late: Dictionary = state.submit_translation_report(
		"story_probe_translation",
		"en",
		1,
		"Mo ta loi chat luong ban dich so 6 du dai de hoi dong doi chieu.",
		"Doc gia 6"
	)
	_check(out, "translation_late_report_accepted", bool(late.get("ok", false)), late.get("message", ""))
	_check(out, "translation_late_count_7", state.reporter_count(case_data, true) == 7, state.reporter_count(case_data, true))
	_check(out, "translation_late_wallet_locked_20", is_equal_approx((wallets[late_uid] as WalletState).report_deposit_locked_leaf, 20.0), (wallets[late_uid] as WalletState).report_deposit_locked_leaf)

	state.set_current_user("sim_translator")
	state.wallet = wallets["sim_translator"]
	var accepted: Dictionary = state.translator_accept_case(str(case_data.get("id", "")))
	_check(out, "translation_translator_accepted", bool(accepted.get("ok", false)), accepted.get("message", ""))

	state.set_current_user(author_id)
	state.wallet = wallets[author_id]
	var decided: Dictionary = state.author_translation_decision(str(case_data.get("id", "")), "remind", "Nhac nho chat luong ban dich.")
	_check(out, "translation_author_remind_ok", bool(decided.get("ok", false)), decided.get("message", ""))

	var all_refunded := true
	for index in range(7):
		var w: WalletState = wallets["sim_tr_reader_%02d" % index]
		if not is_equal_approx(w.available_leaf, 500.0) or not is_equal_approx(w.report_deposit_locked_leaf, 0.0):
			all_refunded = false
	_check(out, "translation_late_reporters_refunded", all_refunded)
	var settled_all := true
	for reporter in case_data.get("reporters", []):
		if not bool(reporter.get("settled", false)) or not bool(reporter.get("refunded", false)):
			settled_all = false
	_check(out, "translation_reporter_flags_settled", settled_all)


func _reason_aggregation_probe(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := {
		"id": "story_reason_aggregation",
		"slug": "story_reason_aggregation",
		"title": "Tac pham gom ly do",
		"author": "Ha Vu",
		"origin": AuthorPublishTypes.ORIGINAL_CREATION,
		"work_format": "NOVEL",
		"format": "NOVEL",
		"content_language": "vi"
	}
	store.works[str(story["id"])] = story.duplicate(true)
	var wallets := {
		"reader_copyright": _wallet(500.0),
		"reader_other": _wallet(500.0)
	}
	var state := ReportCenterState.new()
	state.persist_enabled = false
	state.save_path = MISS_PATH + ".reason"
	state.now_override = NOW
	state.initialize(store, wallets["reader_copyright"], "reader_copyright")
	_seed_open_center(state)
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)

	var first := state.submit_report(
		story,
		StoryOriginEngine.REASON_COPYRIGHT,
		"Bang chung ban quyen du dai de doi chieu nguon goc.",
		"Ca bo truyen",
		"story"
	)
	var first_case: Dictionary = first.get("case", {})
	state.set_current_user("reader_other")
	state.wallet = wallets["reader_other"]
	var different_reason := state.submit_report(
		story,
		StoryOriginEngine.REASON_OTHER,
		"Bang chung dang lai noi dung khong co quyen su dung.",
		"Ca bo truyen",
		"story",
		"Doc gia khac",
		"",
		"",
		"Đăng lại nội dung không có quyền sử dụng"
	)
	_check(out, "different_reasons_share_one_case", bool(first.get("ok", false)) and bool(different_reason.get("ok", false)) and str(different_reason.get("case", {}).get("id", "")) == str(first_case.get("id", "")), different_reason.get("message", ""))
	_check(out, "different_reasons_count_toward_same_threshold", state.cases.size() == 1 and state.reporter_count(first_case, true) == 2, {"case_count": state.cases.size(), "reporters": state.reporter_count(first_case, true)})
	var reporters: Array = first_case.get("reporters", [])
	_check(out, "case_keeps_each_report_reason", reporters.size() == 2 and str(reporters[0].get("reason_code", "")) == StoryOriginEngine.REASON_COPYRIGHT and str(reporters[1].get("reason_code", "")) == StoryOriginEngine.REASON_OTHER)
	_check(out, "case_lookup_ignores_reason", str(state.case_for(str(story["id"]), StoryOriginEngine.REASON_OTHER).get("id", "")) == str(first_case.get("id", "")))
	_check(out, "reason_filter_finds_secondary_reason", state.filter_cases("Tất cả", StoryOriginEngine.reason_filter_label(StoryOriginEngine.REASON_OTHER)).has(first_case))

	state.set_current_user("reader_copyright")
	state.wallet = wallets["reader_copyright"]
	var duplicate_other_reason := state.submit_report(
		story,
		StoryOriginEngine.REASON_CONTENT_POLICY,
		"Mo ta noi dung vi pham du dai de hoi dong doi chieu.",
		"Chuong 2",
		"chapter"
	)
	_check(out, "same_reporter_cannot_split_by_reason", not bool(duplicate_other_reason.get("ok", true)), duplicate_other_reason.get("message", ""))
	_check(out, "cross_reason_duplicate_keeps_one_case_and_deposit", state.cases.size() == 1 and state.reporter_count(first_case, true) == 2 and is_equal_approx((wallets["reader_copyright"] as WalletState).report_deposit_locked_leaf, 20.0), {
		"case_count": state.cases.size(),
		"reporter_count": state.reporter_count(first_case, true),
		"locked": (wallets["reader_copyright"] as WalletState).report_deposit_locked_leaf
	})


func _wallet(amount: float) -> WalletState:
	var w := WalletState.new()
	w.persist_enabled = false
	w.available_leaf = snappedf(amount, 0.01)
	w.locked_leaf = 0.0
	w.review_locked_leaf = 0.0
	w.story_escrow_locked_leaf = 0.0
	w.report_deposit_locked_leaf = 0.0
	w.moderation_stake_locked_leaf = 0.0
	w.appeal_deposit_locked_leaf = 0.0
	w.story_escrows = []
	w.ledger = []
	return w


func _seed_open_center(state: ReportCenterState) -> void:
	var moderators: Array = []
	for index in range(ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS):
		moderators.append({
			"id": "report_center_%02d" % index,
			"name": "Probe moderator %02d" % index,
			"primary_role": "moderator",
			"moderator_languages": ["en", "vi"],
			"native_languages": ["en", "vi"]
		})
	state.set_simulation_account_roster(moderators)


func _messages(results: Array) -> String:
	var lines: Array = []
	for raw in results:
		lines.append(str((raw as Dictionary).get("message", "")))
	return " | ".join(lines)


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("probe_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("probe_") and not bool(out[key]):
			failed += 1
	return failed
