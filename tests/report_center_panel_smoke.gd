extends RefCounted

## Bo kiem tra co che Trung tam to cao moi: cong 20 KDV don ngu, hang cho treo don,
## sweep kich hoat + nap coc 14 ngay, hoi dong mu 40/30/10 (floor), suat 24h,
## treo Ca cua toi + chuyen suat toi da 3 lan, quorum 2/3+60%, ket luan mot phia >=90%,
## treo vu thieu hoi dong + hoan coc + to cao lai sau 30 ngay.

const NOW := 1764000000
const DAY := 86400
const HOUR := 3600


class PanelStore extends RefCounted:
	var works: Dictionary = {}
	var badge := false
	var role := ""

	func story_by_id(story_id: String) -> Dictionary:
		return works.get(story_id, {})

	func comic_by_id(_story_id: String) -> Dictionary:
		return {}

	func author_account_id(_author_name: String) -> String:
		return "author_panel"

	func report(_story_id: String, _reason: String, _details: Dictionary = {}) -> void:
		pass

	func has_author_badge_flag() -> bool:
		return badge or role == "author"

	func has_translator_badge_flag() -> bool:
		return role == "translator"


class FakeCert extends ModeratorCertState:
	## Nhan ban ModeratorCertState chi de override dieu kien ng ngon, khong doc file.
	var fake_tiers := {}

	func has_active_for(code: String) -> bool:
		return fake_tiers.has(code)

	func tier_for(code: String) -> int:
		return int(fake_tiers.get(code, 1))

	func status() -> String:
		return "ACTIVE" if not fake_tiers.is_empty() else "none"

	func has_active_cert() -> bool:
		return not fake_tiers.is_empty()

	func languages() -> Array:
		return fake_tiers.keys()

	func native_gate_for(_code: String) -> Dictionary:
		return {"ok": true}


func run() -> Dictionary:
	var out: Dictionary = {}
	_probe_census(out)
	_probe_gate_pending(out)
	_probe_sweep_activation(out)
	_probe_topup_expiry(out)
	_probe_panel_ratios(out)
	_probe_panel_exclusions(out)
	_probe_timeout_suspend_quorum(out)
	_probe_close_thresholds(out)
	_probe_place_vote_panel(out)
	_probe_suspend_accumulation(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


# ---------------------------------------------------------------- tien ich

func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_DICTIONARY and str(key).begins_with("failed_"):
			continue
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_DICTIONARY and str(key).begins_with("failed_"):
			continue
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed


func _wallet(amount: float) -> WalletState:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = snappedf(amount, 0.01)
	wallet.locked_leaf = 0.0
	wallet.review_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _state(store: PanelStore, wallet: WalletState, user_id: String) -> ReportCenterState:
	var state := ReportCenterState.new()
	state.new_for_test(store, wallet, user_id)
	state.now_override = NOW
	return state


func _mod_rows(prefix: String, language: String, tier1: int, tier2: int, tier3: int) -> Dictionary:
	var rows: Array = []
	var tiers := {}
	for index in tier1:
		var id1 := "%s_c1_%02d" % [prefix, index + 1]
		rows.append({"id": id1, "name": "C1 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": [language], "native_languages": [language]})
		tiers["sim_" + id1] = 1
	for index in tier2:
		var id2 := "%s_c2_%02d" % [prefix, index + 1]
		rows.append({"id": id2, "name": "C2 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": [language], "native_languages": [language]})
		tiers["sim_" + id2] = 2
	for index in tier3:
		var id3 := "%s_c3_%02d" % [prefix, index + 1]
		rows.append({"id": id3, "name": "C3 %d" % (index + 1), "primary_role": "moderator", "moderator_languages": [language], "native_languages": [language]})
		tiers["sim_" + id3] = 3
	return {"rows": rows, "tiers": tiers}


func _seed_pool(state: ReportCenterState, extra_rows: Array, extra_tiers: Dictionary, language: String, tier1: int, tier2: int, tier3: int, prefix := "pm") -> ModeratorRankState:
	var packed := _mod_rows(prefix, language, tier1, tier2, tier3)
	var rows: Array = packed["rows"]
	var tiers: Dictionary = packed["tiers"]
	rows.append_array(extra_rows)
	for key in extra_tiers.keys():
		tiers[key] = int(extra_tiers[key])
	var rank := ModeratorRankState.new()
	rank.profiles["reader_demo"] = {"user_id": "reader_demo", "tier": 1, "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	for row in rows:
		var user_id := "sim_" + str(row.get("id", ""))
		rank.profiles[user_id] = {"user_id": user_id, "tier": int(tiers.get(user_id, 1)), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_simulation_account_roster(rows)
	state.set_rank_state(rank)
	return rank


func _story(story_id: String, language: String) -> Dictionary:
	return {"id": story_id, "slug": story_id, "title": "Truyen probe %s" % story_id, "author": "Ha Vu", "format": "NOVEL", "origin": "original", "content_language": language, "original_language": language}


func _submit_reporter(state: ReportCenterState, wallets: Dictionary, story: Dictionary, uid: String, evidence_tag: String) -> Dictionary:
	var previous := state.current_user_id
	var previous_wallet = state.wallet
	state.set_current_user(uid)
	state.wallet = wallets.get(uid, previous_wallet)
	var result: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung probe %s du dai cho hoi dong doi chieu." % evidence_tag, "Ca bo truyen", "story", "Doc gia probe")
	state.set_current_user(previous)
	state.wallet = previous_wallet
	return result


func _collect_five(state: ReportCenterState, wallets: Dictionary, story: Dictionary) -> void:
	_submit_reporter(state, wallets, story, "reader_demo", "so_0")
	for index in 4:
		_submit_reporter(state, wallets, story, "sim_reader_%02d" % (index + 1), "so_%d" % (index + 1))


func _slot_tier_counts(slots: Array) -> Dictionary:
	var counts := {1: 0, 2: 0, 3: 0}
	for slot_value in slots:
		var slot: Dictionary = slot_value
		if int(slot.get("round", 0)) > 0 and str(slot.get("state", "")) != "open":
			continue
		var tier := clampi(int(slot.get("tier", 1)), 1, 3)
		counts[tier] = int(counts[tier]) + 1
	return counts


# ---------------------------------------------------------------- A. census

func _probe_census(out: Dictionary) -> void:
	var state := _state(PanelStore.new(), _wallet(1000.0), "reader_demo")
	var packed := _mod_rows("cn", "vi", 18, 2, 1)
	var rows: Array = packed["rows"]
	var tiers: Dictionary = packed["tiers"]
	rows.append({"id": "pair_01", "name": "KDV cap doi", "primary_role": "moderator", "moderator_languages": ["en-vi"], "native_languages": ["en", "vi"]})
	tiers["sim_pair_01"] = 1
	rows.append({"id": "dual_01", "name": "KDV hai don ngu", "primary_role": "moderator", "moderator_languages": ["vi", "en"], "native_languages": ["vi"]})
	tiers["sim_dual_01"] = 1
	var rank := ModeratorRankState.new()
	for row in rows:
		var user_id := "sim_" + str(row.get("id", ""))
		rank.profiles[user_id] = {"user_id": user_id, "tier": int(tiers.get(user_id, 1)), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_simulation_account_roster(rows)
	state.set_rank_state(rank)

	var census_vi: Dictionary = state.moderator_census("vi")
	_check(out, "census_vi_total", int(census_vi.get("total", 0)) == 22, census_vi.get("total", 0))
	_check(out, "census_vi_tiers", (census_vi.get("tier1", []) as Array).size() == 19 and (census_vi.get("tier2", []) as Array).size() == 2 and (census_vi.get("tier3", []) as Array).size() == 1, census_vi)
	_check(out, "census_pair_excluded", state.active_moderator_count("en-vi") == 0, state.active_moderator_count("en-vi"))
	_check(out, "census_en_counts_single_only", state.active_moderator_count("en") == 1, state.active_moderator_count("en"))
	_check(out, "gate_open_vi", state.is_report_center_open("vi"))
	_check(out, "gate_closed_en", not state.is_report_center_open("en"))
	_check(out, "gate_notice_text", state.report_center_gate_notice("en").contains("chưa đạt đủ số lượng kiểm duyệt viên (1/20)"), state.report_center_gate_notice("en"))

	# status_of() only honours auto_pause_until / LOCKED_CONFLICT / INELIGIBLE_ROLE, so pause via auto_pause_until.
	rank.now_override = NOW
	rank.profiles["sim_cn_c1_01"]["auto_pause_until"] = NOW + 3 * 86400
	_check(out, "census_drops_suspended", state.active_moderator_count("vi") == 21, state.active_moderator_count("vi"))


# ---------------------------------------------------------------- B. cong treo don

func _probe_gate_pending(out: Dictionary) -> void:
	var store := PanelStore.new()
	var wallet := _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	_seed_pool(state, [], {}, "vi", 20, 0, 0, "gt")
	var story := _story("story_gate_en", "en")
	store.works[str(story["id"])] = story.duplicate(true)

	var result: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung ngon ngu chua mo trung tam du dai 12 ky tu.", "Ca bo truyen", "story", "Doc gia probe")
	var case_data: Dictionary = result.get("case", {})
	_check(out, "gate_pending_ok", bool(result.get("ok", false)) and bool(result.get("pending", false)), result.get("message", ""))
	_check(out, "gate_pending_notice", str(result.get("message", "")).contains("chờ mở Trung tâm"), result.get("message", ""))
	_check(out, "gate_pending_stage", state.case_stage(case_data) == ReportCenterTypes.STAGE_PENDING, case_data.get("stage", ""))
	_check(out, "gate_pending_status", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_PENDING_CENTER, case_data.get("status", ""))
	_check(out, "gate_pending_no_deposit", is_equal_approx(wallet.report_deposit_locked_leaf, 0.0) and is_equal_approx(wallet.available_leaf, 500.0), "locked=%s avail=%s" % [wallet.report_deposit_locked_leaf, wallet.available_leaf])
	var reporters: Array = case_data.get("reporters", [])
	var first: Dictionary = reporters[0] if not reporters.is_empty() else {}
	_check(out, "gate_pending_reporter_entry", bool(first.get("valid", false)) and not bool(first.get("locked", true)) and bool(first.get("deposit_pending", false)), first)
	_check(out, "gate_pending_window_zero", int(case_data.get("window_started_at", -1)) == 0, case_data.get("window_started_at", -1))

	var duplicate: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung lap lai trong hang cho phai bi chan day du.", "Ca bo truyen", "story", "Doc gia probe")
	_check(out, "gate_pending_duplicate_blocked", not bool(duplicate.get("ok", true)) and str(duplicate.get("message", "")).contains("suất chờ"), duplicate.get("message", ""))
	_check(out, "gate_pending_case_count", state.cases.size() == 1, state.cases.size())


# ---------------------------------------------------------------- C. sweep kich hoat

func _probe_sweep_activation(out: Dictionary) -> void:
	var store := PanelStore.new()
	var wallet := _wallet(500.0)
	var wallets := {"reader_demo": wallet}
	for index in 4:
		wallets["sim_reader_%02d" % (index + 1)] = _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	_seed_pool(state, [], {}, "vi", 20, 0, 0, "sw")
	var story := _story("story_sweep_en", "en")
	store.works[str(story["id"])] = story.duplicate(true)
	state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung cho kich hoat trung tam du dai ky tu.", "Ca bo truyen", "story", "Doc gia probe")
	var case_data: Dictionary = state.cases[0]
	_check(out, "sweep_pending_before", state.case_stage(case_data) == ReportCenterTypes.STAGE_PENDING, case_data.get("stage", ""))

	# Nat them 20 KDV en: roster moi tu chay sweep kich hoat don treo.
	_seed_pool(state, [], {}, "en", 20, 0, 0, "swe")
	_check(out, "sweep_activated_stage", state.case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT, case_data.get("stage", ""))
	_check(out, "sweep_activated_window", int(case_data.get("window_deadline", 0)) - int(case_data.get("window_started_at", -1)) == ReportCenterTypes.COLLECTION_WINDOW_DAYS * DAY, case_data)
	_check(out, "sweep_center_opened_at", int(case_data.get("center_opened_at", 0)) == NOW, case_data.get("center_opened_at", 0))
	var reporters: Array = case_data.get("reporters", [])
	var first: Dictionary = reporters[0] if not reporters.is_empty() else {}
	_check(out, "sweep_deposit_locked", bool(first.get("locked", false)) and is_equal_approx(wallet.report_deposit_locked_leaf, 20.0) and is_equal_approx(wallet.available_leaf, 480.0), "locked=%s entry=%s" % [wallet.report_deposit_locked_leaf, first])
	var ledger_hit := false
	for entry in state.ledger:
		if str(entry.get("kind", "")) == "center_open":
			ledger_hit = true
	_check(out, "sweep_ledger_entry", ledger_hit, state.ledger)


# ---------------------------------------------------------------- D. nap coc 14 ngay

func _probe_topup_expiry(out: Dictionary) -> void:
	var store := PanelStore.new()
	var wallet := _wallet(10.0)
	var state := _state(store, wallet, "reader_demo")
	_seed_pool(state, [], {}, "vi", 20, 0, 0, "tp")
	var story := _story("story_topup_th", "th")
	store.works[str(story["id"])] = story.duplicate(true)
	state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "Bang chung don treo cho nap coc 14 ngay du dai.", "Ca bo truyen", "story", "Doc gia probe")
	var case_data: Dictionary = state.cases[0]
	_seed_pool(state, [], {}, "th", 20, 0, 0, "tpe")
	_check(out, "topup_activated_but_broke", state.case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT, case_data.get("stage", ""))
	var reporters: Array = case_data.get("reporters", [])
	var first: Dictionary = reporters[0] if not reporters.is_empty() else {}
	_check(out, "topup_due_set", not bool(first.get("locked", false)) and int(first.get("topup_due_at", 0)) == NOW + ReportCenterTypes.PENDING_TOPUP_DAYS * DAY, first)
	state.now_override = NOW + (ReportCenterTypes.PENDING_TOPUP_DAYS + 1) * DAY
	state.process_due()
	var after: Array = case_data.get("reporters", [])
	var after_first: Dictionary = after[0] if not after.is_empty() else {}
	_check(out, "topup_expired_invalid", not bool(after_first.get("valid", true)) and bool(after_first.get("cancelled", false)), after_first)
	_check(out, "topup_wallet_untouched", is_equal_approx(wallet.available_leaf, 10.0) and is_equal_approx(wallet.report_deposit_locked_leaf, 0.0), "avail=%s locked=%s" % [wallet.available_leaf, wallet.report_deposit_locked_leaf])


# ---------------------------------------------------------------- E. ty le hoi dong

func _open_panel_case(out: Dictionary, tag: String, language: String, tier1: int, tier2: int, tier3: int) -> Dictionary:
	var store := PanelStore.new()
	var wallet := _wallet(500.0)
	var wallets := {"reader_demo": wallet}
	for index in 4:
		wallets["sim_reader_%02d" % (index + 1)] = _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	var rank := _seed_pool(state, [], {}, language, tier1, tier2, tier3, tag)
	var story := _story("story_panel_%s" % tag, language)
	store.works[str(story["id"])] = story.duplicate(true)
	_collect_five(state, wallets, story)
	var case_data: Dictionary = state.cases[0]
	state.simulate_expire_window(str(case_data.get("id", "")))
	return {"state": state, "rank": rank, "wallets": wallets, "case": case_data, "wallet": wallet}


func _probe_panel_ratios(out: Dictionary) -> void:
	var mix := _open_panel_case(out, "mix", "vi", 20, 10, 10)
	var state: ReportCenterState = mix["state"]
	var case_data: Dictionary = mix["case"]
	_check(out, "ratio_stage_l1", state.case_stage(case_data) == ReportCenterTypes.STAGE_L1, case_data.get("stage", ""))
	_check(out, "ratio_status_panel", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_L1_REVIEW, case_data.get("status", ""))
	_check(out, "ratio_has_panel", state.has_panel(case_data))
	var slots: Array = state.panel_slots(case_data)
	var l1: Dictionary = state.l1_of(case_data)
	_check(out, "ratio_panel_size", int(l1.get("panel_size", 0)) == 12 and slots.size() == 12, "%s / %s" % [l1.get("panel_size", 0), slots.size()])
	var counts := _slot_tier_counts(slots)
	_check(out, "ratio_tier_mix", int(counts.get(1, 0)) == 8 and int(counts.get(2, 0)) == 3 and int(counts.get(3, 0)) == 1, counts)
	var due_ok := true
	var seen := {}
	for slot_value in slots:
		var slot: Dictionary = slot_value
		if seen.has(str(slot.get("user_id", ""))):
			due_ok = false
		seen[str(slot.get("user_id", ""))] = true
		if int(slot.get("due_at", 0)) - int(slot.get("assigned_at", 0)) != ReportCenterTypes.PANEL_ASSIGNMENT_HOURS * HOUR:
			due_ok = false
	_check(out, "ratio_slot_due_24h_unique", due_ok, slots)

	var thin := _open_panel_case(out, "thin", "zh", 20, 2, 1)
	var thin_l1: Dictionary = thin["state"].l1_of(thin["case"])
	_check(out, "ratio_floor_thin", int(thin_l1.get("panel_size", 0)) == 8, thin_l1.get("panel_size", 0))

	var solo := _open_panel_case(out, "solo", "ja", 20, 0, 0)
	var solo_l1: Dictionary = solo["state"].l1_of(solo["case"])
	_check(out, "ratio_tier1_only_60", int(solo_l1.get("panel_size", 0)) == 12, solo_l1.get("panel_size", 0))


# ---------------------------------------------------------------- F. loai tru thanh phan

func _probe_panel_exclusions(out: Dictionary) -> void:
	var store := PanelStore.new()
	var wallet := _wallet(500.0)
	var wallets := {"reader_demo": wallet}
	for index in 4:
		wallets["sim_reader_%02d" % (index + 1)] = _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	var packed := _mod_rows("ex", "vi", 22, 0, 0)
	var rows: Array = packed["rows"]
	var tiers: Dictionary = packed["tiers"]
	var rank := ModeratorRankState.new()
	for row in rows:
		var uid := "sim_" + str(row.get("id", ""))
		rank.profiles[uid] = {"user_id": uid, "tier": int(tiers.get(uid, 1)), "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	state.set_simulation_account_roster(rows)
	state.set_rank_state(rank)
	var story := _story("story_excl", "vi")
	store.works[str(story["id"])] = story.duplicate(true)
	_collect_five(state, wallets, story)
	var case_data: Dictionary = state.cases[0]
	case_data["author_user_id"] = "sim_ex_c1_01"
	var reporters: Array = case_data.get("reporters", [])
	reporters.append({"user_id": "sim_ex_c1_02", "name": "Doc gia an danh", "valid": true, "deposit_ink": 20.0, "locked": true, "settled": false, "refunded": false, "at": NOW})
	case_data["reporters"] = reporters
	state.simulate_expire_window(str(case_data.get("id", "")))
	var slot_ids := {}
	for slot_value in state.panel_slots(case_data):
		slot_ids[str((slot_value as Dictionary).get("user_id", ""))] = true
	_check(out, "excl_author_out", not slot_ids.has("sim_ex_c1_01"), slot_ids)
	_check(out, "excl_reporter_out", not slot_ids.has("sim_ex_c1_02"), slot_ids)
	# 22 C1 tru tac gia va mot nguoi to cao (ca hai deu la KDV) -> pool 20 -> floor(60%·20) = 12.
	_check(out, "excl_panel_still_formed", state.has_panel(case_data) and state.panel_slots(case_data).size() == 12, state.panel_slots(case_data).size())


# ---------------------------------------------------------------- G. qua han, treo Ca, quorum

func _probe_timeout_suspend_quorum(out: Dictionary) -> void:
	var opened := _open_panel_case(out, "late", "vi", 20, 10, 10)
	var state: ReportCenterState = opened["state"]
	var rank: ModeratorRankState = opened["rank"]
	var wallets: Dictionary = opened["wallets"]
	var case_data: Dictionary = opened["case"]
	var case_id := str(case_data.get("id", ""))
	var timeout_at := NOW + 25 * HOUR
	state.now_override = timeout_at
	state.process_due()
	var l1: Dictionary = state.l1_of(case_data)
	var slots: Array = l1.get("panel", [])
	var open_count := 0
	var timed_out_ids: Array = []
	for slot_value in slots:
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) == "open":
			open_count += 1
			_check(out, "late_replacement_round", int(slot.get("round", 0)) > 0 and int(slot.get("due_at", 0)) == timeout_at + ReportCenterTypes.PANEL_ASSIGNMENT_HOURS * HOUR, slot)
		elif str(slot.get("state", "")) == "timed_out":
			timed_out_ids.append(str(slot.get("user_id", "")))
	_check(out, "late_first_tick_reassigned3", int(l1.get("reassignments", 0)) == ReportCenterTypes.PANEL_MAX_REASSIGNMENTS and open_count == 3, "%s / %s" % [l1.get("reassignments", 0), open_count])
	var suspended_ok := timed_out_ids.size() == 12
	for uid in timed_out_ids:
		var profile: Dictionary = rank.profiles.get(uid, {})
		if int(profile.get("shift_suspend_until", 0)) != timeout_at + ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS * DAY or int(profile.get("shift_suspend_lapses", 0)) != 1 or int(profile.get("timeouts_total", 0)) != 0:
			suspended_ok = false
	_check(out, "late_suspend_7d_no_penalty", suspended_ok, timed_out_ids)
	_check(out, "late_no_stake_forfeit", is_equal_approx(wallets["reader_demo"].moderation_stake_locked_leaf, 0.0))

	var second_at := timeout_at + 25 * HOUR
	state.now_override = second_at
	state.process_due()
	_check(out, "quorum_suspended", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED and state.case_stage(case_data) == ReportCenterTypes.STAGE_DONE, "%s / %s" % [case_data.get("status", ""), case_data.get("stage", "")])
	_check(out, "quorum_reopen_30d", int(case_data.get("reopen_after", 0)) == second_at + ReportCenterTypes.QUORUM_FAIL_REOPEN_DAYS * DAY, case_data.get("reopen_after", 0))
	var all_refunded := true
	for reporter in case_data.get("reporters", []):
		var row: Dictionary = reporter
		if not bool(row.get("settled", false)) or not bool(row.get("refunded", false)):
			all_refunded = false
	_check(out, "quorum_reporters_refunded", all_refunded, case_data.get("reporters", []))
	_check(out, "quorum_wallet_restored", is_equal_approx(wallets["reader_demo"].available_leaf, 500.0) and is_equal_approx(wallets["reader_demo"].report_deposit_locked_leaf, 0.0), "avail=%s locked=%s" % [wallets["reader_demo"].available_leaf, wallets["reader_demo"].report_deposit_locked_leaf])
	var story: Dictionary = (state.store as PanelStore).works.get("story_panel_late", {})
	var blocked: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "To cao lai truoc thiet gian cho phep phai bi chan lai.", "Ca bo truyen", "story", "Doc gia probe")
	_check(out, "quorum_reopen_blocked", not bool(blocked.get("ok", true)) and str(blocked.get("message", "")).contains("tố cáo lại sau"), blocked.get("message", ""))
	state.now_override = second_at + (ReportCenterTypes.QUORUM_FAIL_REOPEN_DAYS + 1) * DAY
	var again: Dictionary = state.submit_report(story, StoryOriginEngine.REASON_COPYRIGHT, "To cao lai sau khi mo lai cuoc cho phep hop le day du.", "Ca bo truyen", "story", "Doc gia probe")
	_check(out, "quorum_reopen_allowed", bool(again.get("ok", false)) and state.case_stage(again.get("case", {})) == ReportCenterTypes.STAGE_COLLECT, again.get("message", ""))


# ---------------------------------------------------------------- H. nguong ket luan

func _mark_slot_votes(state: ReportCenterState, case_data: Dictionary, count: int, verdict: String, invalid: bool) -> int:
	var l1: Dictionary = state.l1_of(case_data)
	var votes: Array = l1.get("votes", [])
	var marked := 0
	for slot_value in l1.get("panel", []):
		if marked >= count:
			break
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) != "open":
			continue
		var tier := clampi(int(slot.get("tier", 1)), 1, 3)
		var vote := {
			"user_id": str(slot.get("user_id", "")), "name": "KDV mô phỏng", "tier": tier,
			"weight_permille": ReportCenterTypes.weight_permille(tier),
			"anon_code": str(slot.get("anon_code", "")), "verdict": verdict,
			"note": "Ghi phiếu trực tiếp cho probe ngưỡng.", "stake_ink": 5.0, "locked": true,
			"settled": false, "correct": false, "rank_recorded": false, "round": "l1", "at": state._now(), "simulated": true
		}
		if invalid:
			vote["invalid"] = true
		votes.append(vote)
		slot["state"] = "voted"
		marked += 1
	l1["votes"] = votes
	case_data["l1"] = l1
	return marked


func _probe_close_thresholds(out: Dictionary) -> void:
	var full := _open_panel_case(out, "full", "vi", 20, 10, 10)
	var state_full: ReportCenterState = full["state"]
	var case_full: Dictionary = full["case"]
	var consensus_result: Dictionary = state_full.simulate_l1_consensus(str(case_full.get("id", "")), ReportCenterTypes.VERDICT_VIOLATION)
	_check(out, "full_all_slots_voted", state_full._panel_open_count(case_full) == 0 and state_full.l1_votes(case_full).size() == 12, consensus_result.get("message", ""))
	_check(out, "full_closes_to_appeal", state_full.case_stage(case_full) == ReportCenterTypes.STAGE_APPEAL and str(case_full.get("status", "")) == ReportCenterTypes.STATUS_L1_APPROVED, "%s / %s" % [case_full.get("stage", ""), case_full.get("status", "")])

	var fb := _open_panel_case(out, "fb", "zh", 20, 0, 0)
	var state_fb: ReportCenterState = fb["state"]
	var case_fb: Dictionary = fb["case"]
	var l1_fb: Dictionary = state_fb.l1_of(case_fb)
	# 12 suat C1: can ceil(12*2/3) = 8 phieu; 8 phieu hop le tren 8 phieu dat nguong 60%.
	_mark_slot_votes(state_fb, case_fb, 8, ReportCenterTypes.VERDICT_VIOLATION, false)
	for slot_value in state_fb.panel_slots(case_fb):
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) == "open":
			slot["state"] = "timed_out"
			slot["replaced"] = true
	l1_fb["reassignments"] = ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
	case_fb["l1"] = l1_fb
	state_fb._panel_settle_if_done(case_fb, state_fb._now())
	_check(out, "fallback_2of3_closes", state_fb.case_stage(case_fb) == ReportCenterTypes.STAGE_APPEAL and str(case_fb.get("status", "")) == ReportCenterTypes.STATUS_L1_APPROVED, "%s / %s" % [case_fb.get("stage", ""), case_fb.get("status", "")])

	var bad := _open_panel_case(out, "bad", "ja", 20, 0, 0)
	var state_bad: ReportCenterState = bad["state"]
	var case_bad: Dictionary = bad["case"]
	# 8 phieu nhưng tất cả bị đánh dấu không hợp lệ: <60% phiếu hợp lệ -> treo quorum.
	_mark_slot_votes(state_bad, case_bad, 8, ReportCenterTypes.VERDICT_VIOLATION, true)
	var l1_bad: Dictionary = state_bad.l1_of(case_bad)
	for slot_value in state_bad.panel_slots(case_bad):
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) == "open":
			slot["state"] = "timed_out"
			slot["replaced"] = true
	l1_bad["reassignments"] = ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
	case_bad["l1"] = l1_bad
	state_bad._panel_settle_if_done(case_bad, state_bad._now())
	_check(out, "invalid_votes_suspend_quorum", str(case_bad.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED, case_bad.get("status", ""))

	var under := _open_panel_case(out, "under", "ko", 20, 0, 0)
	var state_under: ReportCenterState = under["state"]
	var case_under: Dictionary = under["case"]
	var l1_under: Dictionary = state_under.l1_of(case_under)
	# 7 phiếu hợp lệ < ceil(12*2/3)=8 -> không đạt ngưỡng dự phòng.
	_mark_slot_votes(state_under, case_under, 7, ReportCenterTypes.VERDICT_CLEAN, false)
	for slot_value in state_under.panel_slots(case_under):
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) == "open":
			slot["state"] = "timed_out"
			slot["replaced"] = true
	l1_under["reassignments"] = ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
	case_under["l1"] = l1_under
	state_under._panel_settle_if_done(case_under, state_under._now())
	_check(out, "below_2of3_suspend", str(case_under.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED, case_under.get("status", ""))


# ---------------------------------------------------------------- I. place_vote theo suat

func _probe_place_vote_panel(out: Dictionary) -> void:
	var store := PanelStore.new()
	var wallet := _wallet(500.0)
	var wallets := {"reader_demo": wallet}
	for index in 5:
		wallets["sim_reader_%02d" % (index + 1)] = _wallet(500.0)
	var state := _state(store, wallet, "reader_demo")
	state.simulation_wallet_resolver = func(uid: String) -> Variant:
		return wallets.get(uid, null)
	_seed_pool(state, [], {}, "vi", 20, 10, 10, "pv")
	var story := _story("story_vote_panel", "vi")
	store.works[str(story["id"])] = story.duplicate(true)
	# Ca 5 doc gia deu la sim: reader_demo chi la KDV, khong phai nguoi to cao.
	for index in 5:
		_submit_reporter(state, wallets, story, "sim_reader_%02d" % (index + 1), "so_%d" % (index + 1))
	var case_data: Dictionary = state.cases[0]
	state.simulate_expire_window(str(case_data.get("id", "")))
	var case_id := str(case_data.get("id", ""))

	# Dat chung chi truoc: du dieu kien ngon ngu, khi bi choi ly do phai la thieu suat hoi dong.
	var cert := FakeCert.new()
	cert.user_id = "reader_demo"
	cert.fake_tiers = {"vi": 2}
	state.set_moderator_cert(cert)

	var outsider := state.place_vote(case_id, ReportCenterTypes.VERDICT_VIOLATION, "Nguoi khong co suat hoi dong mu bo phieu.", 5.0, "Doc gia probe")
	_check(out, "vote_no_slot_blocked", not bool(outsider.get("ok", true)) and str(outsider.get("message", "")).contains("suất hội đồng"), outsider.get("message", ""))
	_check(out, "vote_can_vote_false", not state.can_vote_case(case_id), state.can_vote_case(case_id))

	# Gan mot suat hoi dong cho chinh tai khoan dang dung roi bo phieu that.
	var slot: Dictionary = state.panel_slots(case_data)[0]
	slot["user_id"] = "reader_demo"
	slot["tier"] = 2
	_check(out, "vote_slot_open_visible", not state.panel_open_slot_for(case_data, "reader_demo").is_empty())
	_check(out, "vote_can_vote_true", state.can_vote_case(case_id))
	var available_before_invalid_stakes := wallet.available_leaf
	for amount in [1.0, 5.001, 10.0, 20.0]:
		var invalid_stake := state.place_vote(
			case_id,
			ReportCenterTypes.VERDICT_CLEAN,
			"Thu muc muc coc co dinh.",
			amount,
			"KDV probe"
		)
		var amount_key := str(amount).replace(".", "_")
		_check(out, "vote_rejects_nonfixed_stake_%s" % amount_key, not bool(invalid_stake.get("ok", true)) and str(invalid_stake.get("message", "")).contains("5 INK"), invalid_stake.get("message", ""))
		_check(out, "vote_nonfixed_stake_does_not_lock_%s" % amount_key, is_equal_approx(wallet.available_leaf, available_before_invalid_stakes), wallet.available_leaf)
	var voted := state.place_vote(case_id, ReportCenterTypes.VERDICT_CLEAN, "Phieu hop le trong suat hoi dong mu da phan cong.", 5.0, "KDV probe")
	_check(out, "vote_panel_ok", bool(voted.get("ok", false)), voted.get("message", ""))
	_check(out, "vote_slot_marked", str(slot.get("state", "")) == "voted", slot)
	var l1_now: Dictionary = state.l1_of(case_data)
	var found := false
	for vote in l1_now.get("votes", []):
		if str((vote as Dictionary).get("user_id", "")) == "reader_demo" and int(vote.get("tier", 0)) == 2:
			found = true
	_check(out, "vote_recorded_slot_tier", found and state.l1_votes(case_data).size() == 1, state.l1_votes(case_data).size())
	_check(out, "vote_double_blocked", not bool(state.place_vote(case_id, ReportCenterTypes.VERDICT_VIOLATION, "Bo phieu lan hai trong cung mot suat.", 5.0, "KDV probe").get("ok", true)))
	_check(out, "vote_no_reassign_after_vote", str(slot.get("state", "")) == "voted")


# ---------------------------------------------------------------- J. tich luy treo Ca

func _probe_suspend_accumulation(out: Dictionary) -> void:
	var rank := ModeratorRankState.new()
	var uid := "sim_accum_01"
	rank.profiles[uid] = {"user_id": uid, "tier": 1, "status": "ACTIVE", "records": [], "assigned_total": 0, "timeouts_total": 0}
	rank.set_user("reader_demo")
	rank.suspend_shift_for(uid, ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS, ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS, NOW)
	_check(out, "accum_first_7d", int(rank.profiles[uid].get("shift_suspend_until", 0)) == NOW + 7 * DAY and int(rank.profiles[uid].get("shift_suspend_lapses", 0)) == 1, rank.profiles[uid])
	rank.suspend_shift_for(uid, ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS, ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS, NOW + DAY)
	_check(out, "accum_stack_14d", int(rank.profiles[uid].get("shift_suspend_until", 0)) == NOW + 14 * DAY and int(rank.profiles[uid].get("shift_suspend_lapses", 0)) == 2, rank.profiles[uid].get("shift_suspend_until", 0))
	for index in 4:
		rank.suspend_shift_for(uid, ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS, ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS, NOW + DAY)
	_check(out, "accum_cap_30d", int(rank.profiles[uid].get("shift_suspend_until", 0)) == NOW + DAY + ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS * DAY and int(rank.profiles[uid].get("shift_suspend_lapses", 0)) == 6, rank.profiles[uid])
	_check(out, "accum_is_suspended", rank.is_shift_suspended(uid, NOW + 2 * DAY) and not rank.is_shift_suspended(uid, NOW + 40 * DAY))
	_check(out, "accum_remaining", rank.shift_suspend_remaining(uid, NOW + DAY) > 0 and rank.shift_suspend_remaining(uid, NOW + 40 * DAY) == 0, rank.shift_suspend_remaining(uid, NOW + DAY))
