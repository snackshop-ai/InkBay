extends RefCounted

## Probe tam thoi cho: cua so 30 ngay, giao toan bo C1 con lai, khong co nguoi thi khong giu coc.

const NOW := 1764000000


class ProbeStore extends RefCounted:
	var works: Dictionary = {}

	func story_by_id(story_id: String) -> Dictionary:
		return works.get(story_id, {})

	func comic_by_id(_story_id: String) -> Dictionary:
		return {}

	func author_account_id(_author_name: String) -> String:
		return "author_havu"

	func report(_story_id: String, _reason: String, _details: Dictionary = {}) -> void:
		pass


func _wallet(amount: float) -> WalletState:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = amount
	wallet.ledger = []
	return wallet


func _state(store: ProbeStore, wallet: WalletState, user_id: String) -> ReportCenterState:
	var state := ReportCenterState.new()
	state.new_for_test(store, wallet, user_id)
	state.now_override = NOW
	return state


func _story(story_id: String) -> Dictionary:
	return {"id": story_id, "slug": story_id, "title": "Truyen thu %s" % story_id, "author": "Hạ Vũ", "format": "NOVEL", "origin": AuthorPublishTypes.ORIGINAL_CREATION}


func _check(out: Dictionary, key: String, ok: bool, detail: Variant = null) -> void:
	out[key] = bool(ok)
	if not ok:
		out["failed_" + key] = str(detail) if detail != null else "false"


func run() -> Dictionary:
	var out: Dictionary = {}
	_window_probe(out, 5, true)
	_window_probe(out, 4, false)
	_reviewer_probe(out)
	out["probe_total"] = 0
	out["probe_failed_count"] = 0
	for key in out.keys():
		if typeof(out[key]) != TYPE_BOOL or str(key).begins_with("failed_"):
			continue
		out["probe_total"] = int(out["probe_total"]) + 1
		if not bool(out[key]):
			out["probe_failed_count"] = int(out["probe_failed_count"]) + 1
	out["probe_passed"] = int(out["probe_failed_count"]) == 0
	return out


func _window_probe(out: Dictionary, reporters: int, expect_open: bool) -> void:
	var tag := "open_%d" % reporters if expect_open else "short_%d" % reporters
	var store := ProbeStore.new()
	var wallets := {}
	for index in 6:
		wallets["reader_%d" % index] = _wallet(500.0)
	var state := _state(store, wallets["reader_0"], "reader_0")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	# Nat dung 20 kiem duyet vien vi de cong Trung tam to cao mo, don di vao gom 30 ngay.
	var center_rows: Array = []
	var center_tiers := {}
	for m in 20:
		var mid := "mod_center_%02d" % (m + 1)
		center_rows.append({"id": mid, "name": "C1 %d" % (m + 1), "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]})
		center_tiers["sim_" + mid] = 1
	_moderator_rows(state, center_rows, center_tiers, ["reader_0", "reader_1", "reader_2", "reader_3", "reader_4", "reader_5", "author_havu"])
	var story := _story("story_probe_%s" % tag)
	store.works[str(story["id"])] = story.duplicate(true)
	for index in reporters:
		var uid := "reader_%d" % index
		state.set_current_user(uid)
		state.wallet = wallets[uid]
		state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung doc lap so %d du dai de hoi dong doi chieu." % index, "Ca bo truyen", "story", "Doc gia %d" % index)
	var case_data: Dictionary = state.cases[0]
	var case_id := str(case_data.get("id", ""))
	_check(out, "%s_stays_collecting_before_day30" % tag, str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_COLLECT, case_data.get("stage", ""))
	var expiry: Dictionary = state.simulate_expire_window(case_id)
	var expected := ReportCenterTypes.STAGE_L1 if expect_open else ReportCenterTypes.STAGE_DONE
	_check(out, "%s_after_day30_stage" % tag, str(case_data.get("stage", "")) == expected, expiry.get("message", ""))
	if expect_open:
		_check(out, "%s_after_day30_l1" % tag, str(case_data.get("status", "")) == ReportCenterTypes.STATUS_L1_REVIEW)
	else:
		_check(out, "%s_after_day30_refunded" % tag, str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED)
		var all_refunded := true
		for reporter in case_data.get("reporters", []):
			if not bool(reporter.get("settled", false)) or not bool(reporter.get("wallet_refunded", false)):
				all_refunded = false
		_check(out, "%s_wallets_refunded" % tag, all_refunded, case_data.get("reporters", []))


func _moderator_rows(state: ReportCenterState, rows: Array, tiers: Dictionary, extra_users: Array = []) -> void:
	var rank := ModeratorRankState.new()
	for row in extra_users:
		rank.profiles[str(row)] = {"user_id": str(row), "tier": 1, "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_simulation_account_roster(rows)
	for row in rows:
		var user_id := "sim_" + str(row.get("id", ""))
		rank.profiles[user_id] = {"user_id": user_id, "tier": int(tiers.get(user_id, 1)), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_rank_state(rank)


func _appeal_case(case_id: String, voters: Array) -> Dictionary:
	return {
		"id": case_id, "story_id": "story_probe_review", "story_title": "Truyen thu",
		"target": "story", "origin": "original", "content_language": "vi",
		"author": "Hạ Vũ", "author_user_id": "author_havu",
		"stage": ReportCenterTypes.STAGE_APPEAL, "status": ReportCenterTypes.STATUS_L1_APPROVED,
		"reporters": [],
		"l1": {"votes": voters, "deadline": NOW, "closed_at": NOW, "result": ReportCenterTypes.VERDICT_VIOLATION},
		"appeal": {"state": ReportCenterTypes.APPEAL_OPEN, "deposit_ink": 100.0, "requested_at": NOW, "deadline": NOW + 72 * 3600, "votes": [], "reviewer_ids": []},
		"window_started_at": NOW - 40 * 86400, "window_deadline": NOW - 10 * 86400,
		"timeline": [], "final": {}, "resolution": {}
	}


func _reviewer_probe(out: Dictionary) -> void:
	# 12 C1, 10 da bo phieu C1, con 2: phai giao ca 2, khong boc 1.
	var store := ProbeStore.new()
	var wallets := {"author_havu": _wallet(1000.0)}
	var state := _state(store, wallets["author_havu"], "author_havu")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	var rows: Array = []
	var tiers := {}
	var voters: Array = []
	for index in 12:
		var id := "moderator_vi_%02d" % (index + 1)
		rows.append({"id": id, "name": "Moderator VI %02d" % (index + 1), "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]})
		tiers["sim_" + id] = 1
		if index < 10:
			voters.append({"user_id": "sim_" + id, "tier": 1, "verdict": ReportCenterTypes.VERDICT_VIOLATION, "round": "l1"})
	_moderator_rows(state, rows, tiers, ["author_havu"])
	state.cases.append(_appeal_case("case_fallback", voters))
	var result: Dictionary = state.author_appeal("case_fallback", "Hai tac pham khac nhau ve cot truyen.", "Ban thao luu tru co moc thoi gian xac thuc.")
	var assigned: Array = state.appeal_of(state.cases[0]).get("reviewer_ids", [])
	_check(out, "fallback_two_remaining_assigns_all", bool(result.get("ok", false)) and assigned.size() == 2, "%s / %s" % [result.get("message", ""), assigned])
	_check(out, "fallback_route_tier1", str(state.appeal_of(state.cases[0]).get("route", "")) == ReportCenterTypes.ROUTE_TIER1_HALF)
	_check(out, "fallback_deposit_locked_100", is_equal_approx(wallets["author_havu"].appeal_deposit_locked_leaf, 100.0))
	var sim: Dictionary = state.simulate_review("case_fallback")
	var sim_tiers: Array = []
	for vote in state.review_votes(state.cases[0]):
		sim_tiers.append(int(vote.get("tier", 0)))
	_check(out, "fallback_simulated_votes_tier1", bool(sim.get("ok", false)) and not sim_tiers.is_empty() and int(sim_tiers.max()) == 1, sim_tiers)

	# Khong con ai: bao loi, khong khoa 100, khong tao phien xet lai.
	var store2 := ProbeStore.new()
	var wallet2 := _wallet(1000.0)
	var state2 := _state(store2, wallet2, "author_havu")
	state2.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallet2 if uid == "author_havu" else null
	_moderator_rows(state2, rows, tiers, ["author_havu"])
	var all_voters: Array = []
	for index in 12:
		all_voters.append({"user_id": "sim_moderator_vi_%02d" % (index + 1), "tier": 1, "verdict": ReportCenterTypes.VERDICT_VIOLATION, "round": "l1"})
	state2.cases.append(_appeal_case("case_no_reviewer", all_voters))
	var blocked: Dictionary = state2.author_appeal("case_no_reviewer", "Hai tac pham khac nhau ve cot truyen.", "Ban thao luu tru co moc thoi gian xac thuc.")
	_check(out, "no_reviewer_refused", not bool(blocked.get("ok", true)) and str(blocked.get("message", "")).contains("Không khóa 100"), blocked.get("message", ""))
	_check(out, "no_reviewer_no_lock", is_equal_approx(wallet2.appeal_deposit_locked_leaf, 0.0) and is_equal_approx(wallet2.available_leaf, 1000.0))
	_check(out, "no_reviewer_stays_appeal", str(state2.cases[0].get("stage", "")) == ReportCenterTypes.STAGE_APPEAL and str(state2.cases[0].get("appeal", {}).get("state", "")) == ReportCenterTypes.APPEAL_OPEN)

	# Ngon ngu: chi C1 tieng Anh khong duoc nhan vu tieng Viet.
	var store3 := ProbeStore.new()
	var wallet3 := _wallet(1000.0)
	var state3 := _state(store3, wallet3, "author_havu")
	state3.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallet3 if uid == "author_havu" else null
	var rows3: Array = [
		{"id": "moderator_en_only", "name": "Mod EN", "primary_role": "moderator", "moderator_languages": ["en"], "native_languages": ["en"]},
		{"id": "moderator_vi_ok", "name": "Mod VI", "primary_role": "moderator", "moderator_languages": ["vi"], "native_languages": ["vi"]}
	]
	_moderator_rows(state3, rows3, {"sim_moderator_en_only": 1, "sim_moderator_vi_ok": 1}, ["author_havu"])
	state3.cases.append(_appeal_case("case_language", []))
	var lang_result: Dictionary = state3.author_appeal("case_language", "Hai tac pham khac nhau ve cot truyen.", "Ban thao luu tru co moc thoi gian xac thuc.")
	var lang_assigned: Array = state3.appeal_of(state3.cases[0]).get("reviewer_ids", [])
	_check(out, "language_en_not_assigned_to_vi", bool(lang_result.get("ok", false)) and lang_assigned == ["sim_moderator_vi_ok"], lang_assigned)
