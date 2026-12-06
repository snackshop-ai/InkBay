extends RefCounted

## Regression probes for report-center conflicts, quorum, panel availability,
## and evidence privacy.


class StubStore extends RefCounted:
	var stories: Dictionary = {}

	func story_by_id(story_id: String) -> Dictionary:
		return stories.get(story_id, {})

	func story_by_slug(_slug: String) -> Dictionary:
		return {}

	func comic_by_id(_story_id: String) -> Dictionary:
		return {}

	func author_account_id(author_name: String) -> String:
		return "author_%d" % absi(author_name.hash())

	func report(_story_id: String, _reason: String, _details: Dictionary = {}) -> void:
		pass


class StubApp extends Control:
	var store: StubStore
	var report_center: ReportCenterState


const NOW := 1764000000


func run() -> Dictionary:
	var out: Dictionary = {}
	_vote_then_report_probe(out)
	_conflicted_reporter_settlement_probe(out)
	_review_quorum_probe(out)
	_no_panel_probe(out)
	_evidence_privacy_probe(out)
	_local_mutations_fail_closed_probe(out)
	out["probe_total"] = _bool_count(out)
	out["probe_failed_count"] = _failed_count(out)
	out["probe_passed"] = _failed_count(out) == 0
	return out


func _vote_then_report_probe(out: Dictionary) -> void:
	var store := StubStore.new()
	var story := _story("vote_then_report")
	store.stories[str(story["id"])] = story
	var wallet := _wallet(500.0)
	var state := ReportCenterState.new()
	state.new_for_test(store, wallet, "reviewer_1")
	state.now_override = NOW
	state.cases.append({
		"id": "case_vote_then_report",
		"story_id": str(story["id"]),
		"story_title": str(story["title"]),
		"reason_code": StoryOriginEngine.REASON_COPYRIGHT,
		"stage": ReportCenterTypes.STAGE_L1,
		"reporters": [],
		"l1": {"votes": [{"user_id": "reviewer_1", "verdict": ReportCenterTypes.VERDICT_CLEAN}]}
	})
	var result := state.submit_report(
		story,
		StoryOriginEngine.REASON_OTHER,
		"Bang chung doc lap du dai de hoi dong doi chieu nguon goc.",
		"Ca bo truyen",
		"story",
		"Reader",
		"",
		"",
		"Đăng lại nội dung không có quyền sử dụng"
	)
	_check(out, "voter_cannot_report_same_case", not bool(result.get("ok", false)), result.get("message", ""))


func _conflicted_reporter_settlement_probe(out: Dictionary) -> void:
	var wallet := _wallet(500.0)
	wallet.lock_report_deposit(20.0, "Coc to cao", "Probe", "case_conflicted_reporter")
	var state := ReportCenterState.new()
	state.new_for_test(null, wallet, "same_user")
	state.now_override = NOW
	var reporter := {
		"user_id": "same_user",
		"valid": true,
		"deposit_ink": 20.0,
		"locked": true,
		"settled": false,
		"refunded": false
	}
	var case_data := {
		"id": "case_conflicted_reporter",
		"story_title": "Probe",
		"author_user_id": "author",
		"reason": "copyright",
		"stage": ReportCenterTypes.STAGE_REVIEW,
		"reporters": [reporter],
		"l1": {"result": ReportCenterTypes.VERDICT_VIOLATION, "votes": [
			{"user_id": "same_user", "verdict": ReportCenterTypes.VERDICT_CLEAN, "settled": true}
		]},
		"appeal": ReportCenterData._empty_appeal()
	}
	state.cases.append(case_data)
	state._finalize(case_data, ReportCenterTypes.VERDICT_CLEAN, NOW)
	_check(out, "conflicted_reporter_excluded", not bool(reporter.get("valid", true)))
	_check(out, "conflicted_reporter_refunded", bool(reporter.get("refunded", false)) and bool(reporter.get("wallet_refunded", false)))
	_check(out, "conflicted_deposit_released", is_equal_approx(wallet.report_deposit_locked_leaf, 0.0) and is_equal_approx(wallet.available_leaf, 500.0), {
		"available": wallet.available_leaf,
		"locked": wallet.report_deposit_locked_leaf
	})


func _review_quorum_probe(out: Dictionary) -> void:
	_check(out, "review_requires_two_of_two_votes", not ReportCenterEngine.panel_ready(1, 2))
	_check(out, "review_two_of_three_votes_meet_quorum", ReportCenterEngine.panel_ready(2, 3))

	var wallet := _wallet(500.0)
	wallet.lock_appeal_deposit(100.0, "Coc khieu nai", "Probe", "case_review_quorum")
	var state := ReportCenterState.new()
	state.new_for_test(null, wallet, "author")
	state.now_override = NOW
	var case_data := {
		"id": "case_review_quorum",
		"story_title": "Probe",
		"author_user_id": "author",
		"stage": ReportCenterTypes.STAGE_REVIEW,
		"reporters": [],
		"l1": {"result": ReportCenterTypes.VERDICT_VIOLATION, "votes": []},
		"appeal": {
			"state": ReportCenterTypes.APPEAL_REVIEWING,
			"reviewer_ids": ["reviewer_1", "reviewer_2"],
			"reviewer_seat_count": 2,
			"votes": [{"user_id": "reviewer_1", "verdict": ReportCenterTypes.VERDICT_CLEAN, "tier": 1}],
			"deadline": NOW - 1,
			"deposit_paid": true,
			"wallet_locked": true,
			"deposit_ink": 100.0,
			"payer_user_id": "author"
		}
	}
	state.cases.append(case_data)
	state.process_due()
	var appeal: Dictionary = case_data.get("appeal", {})
	_check(out, "review_without_quorum_stays_open", str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_REVIEW, case_data.get("stage", ""))
	_check(out, "review_without_quorum_extends_deadline", int(appeal.get("deadline", 0)) > NOW, appeal.get("deadline", 0))
	_check(out, "review_deposit_stays_locked", is_equal_approx(wallet.appeal_deposit_locked_leaf, 100.0), wallet.appeal_deposit_locked_leaf)


func _no_panel_probe(out: Dictionary) -> void:
	var wallets: Dictionary = {}
	var reporters: Array = []
	for index in range(ReportCenterTypes.REPORT_THRESHOLD):
		var user_id := "reporter_%d" % index
		var wallet := _wallet(500.0)
		wallet.lock_report_deposit(20.0, "Coc to cao", "Probe", "case_no_panel")
		wallets[user_id] = wallet
		reporters.append({
			"user_id": user_id,
			"valid": true,
			"deposit_ink": 20.0,
			"locked": true,
			"settled": false,
			"refunded": false
		})
	var state := ReportCenterState.new()
	state.new_for_test(null, wallets["reporter_0"], "reporter_0")
	state.now_override = NOW
	state.simulation_wallet_resolver = func(user_id: String) -> Variant:
		return wallets.get(user_id, null)
	var started := NOW - ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400 - 1
	var case_data := {
		"id": "case_no_panel",
		"story_id": "story_no_panel",
		"story_title": "Probe",
		"content_language": "vi",
		"author_user_id": "author",
		"stage": ReportCenterTypes.STAGE_COLLECT,
		"window_started_at": started,
		"window_deadline": started + ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400,
		"reporters": reporters
	}
	state.cases.append(case_data)
	state.process_due()
	_check(out, "no_panel_case_is_terminal", str(case_data.get("stage", "")) == ReportCenterTypes.STAGE_DONE, case_data.get("stage", ""))
	_check(out, "no_panel_case_records_quorum_status", str(case_data.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED, case_data.get("status", ""))
	_check(out, "no_panel_deposits_refunded", _wallets_refunded(wallets), _wallet_balances(wallets))


func _evidence_privacy_probe(out: Dictionary) -> void:
	var state := ReportCenterState.new()
	state.new_for_test(null, _wallet(500.0), "unrelated_user")
	var app := StubApp.new()
	app.store = StubStore.new()
	app.report_center = state
	var components := ReportCenterComponents.new(app)
	var evidence_secret := "private report evidence phrase"
	var appeal_secret := "private appeal evidence phrase"
	var case_data := {
		"id": "case_private",
		"story_id": "story_private",
		"story_title": "Probe",
		"author": "Writer",
		"story_slug": "",
		"reason": "copyright",
		"reason_code": StoryOriginEngine.REASON_COPYRIGHT,
		"stage": ReportCenterTypes.STAGE_REVIEW,
		"evidence": evidence_secret,
		"reporters": [],
		"l1": {"votes": []},
		"appeal": {
			"state": ReportCenterTypes.APPEAL_REVIEWING,
			"reason": "private appeal reason",
			"evidence": appeal_secret,
			"reviewer_ids": [],
			"votes": []
		}
	}
	var evidence_card := components.evidence_block(case_data)
	var appeal_card := components.appeal_block(case_data)
	var case_card := components.case_card(case_data, "Open", Callable(self, "_noop"), Callable(self, "_noop"), false)
	_check(out, "evidence_block_hides_private_text", not _contains_text(evidence_card, evidence_secret))
	_check(out, "appeal_block_hides_private_text", not _contains_text(appeal_card, appeal_secret))
	_check(out, "case_card_hides_private_excerpt", not _contains_text(case_card, evidence_secret))
	state.set_current_user("author")
	case_data["author_user_id"] = "author"
	case_data["stage"] = ReportCenterTypes.STAGE_APPEAL
	var authorized_evidence := components.evidence_block(case_data)
	var report_details_button := components.reports_detail_button(case_data)
	_check(out, "author_can_view_evidence_for_appeal", _contains_text(authorized_evidence, evidence_secret))
	_check(out, "author_can_open_report_details", report_details_button.visible)
	evidence_card.free()
	appeal_card.free()
	case_card.free()
	authorized_evidence.free()
	report_details_button.free()
	app.free()


func _local_mutations_fail_closed_probe(out: Dictionary) -> void:
	var state := ReportCenterState.new()
	var story := _story("locked_local_mutations")
	var blocked_report: Dictionary = state.submit_report(
		story,
		StoryOriginEngine.REASON_COPYRIGHT,
		"Evidence details are unavailable without an authoritative server.",
		"All chapters",
		"story"
	)
	var blocked_translation := state.submit_translation_report("story_locked", "en", 1, "Evidence note")
	var blocked_vote := state.place_vote("case_locked", ReportCenterTypes.VERDICT_CLEAN, "Vote note")
	var blocked_appeal := state.author_appeal("case_locked", "Appeal reason", "Appeal evidence")
	var blocked_resolution := state.resolve_case("case_locked")
	var blocked_refund := state.refund_reporters_for_deleted_story("story_locked")
	var blocked_shift: Dictionary = state.set_accepting_shifts(true)
	_check(out, "report_submission_requires_authoritative_backend", not bool(blocked_report.get("ok", true)))
	_check(out, "translation_report_requires_authoritative_backend", not bool(blocked_translation.get("ok", true)))
	_check(out, "vote_requires_authoritative_backend", not bool(blocked_vote.get("ok", true)))
	_check(out, "appeal_requires_authoritative_backend", not bool(blocked_appeal.get("ok", true)))
	_check(out, "settlement_requires_authoritative_backend", not bool(blocked_resolution.get("ok", true)))
	_check(out, "refund_requires_authoritative_backend", not bool(blocked_refund.get("ok", true)))
	_check(out, "moderator_assignment_requires_authoritative_backend", not bool(blocked_shift.get("ok", true)))
	_check(out, "disabled_automatic_settlement_is_noop", state.process_due() == 0)


func _story(story_id: String) -> Dictionary:
	return {
		"id": "story_" + story_id,
		"slug": "story_" + story_id,
		"title": "Probe story",
		"author": "Writer",
		"origin": AuthorPublishTypes.ORIGINAL_CREATION,
		"work_format": "NOVEL",
		"format": "NOVEL"
	}


func _wallet(amount: float) -> WalletState:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = amount
	wallet.locked_leaf = 0.0
	wallet.review_locked_leaf = 0.0
	wallet.story_escrow_locked_leaf = 0.0
	wallet.report_deposit_locked_leaf = 0.0
	wallet.moderation_stake_locked_leaf = 0.0
	wallet.appeal_deposit_locked_leaf = 0.0
	wallet.story_escrows = []
	wallet.ledger = []
	return wallet


func _wallets_refunded(wallets: Dictionary) -> bool:
	for wallet_value in wallets.values():
		var wallet: WalletState = wallet_value
		if not is_equal_approx(wallet.available_leaf, 500.0) or not is_equal_approx(wallet.report_deposit_locked_leaf, 0.0):
			return false
	return true


func _wallet_balances(wallets: Dictionary) -> Dictionary:
	var balances: Dictionary = {}
	for user_id in wallets:
		var wallet: WalletState = wallets[user_id]
		balances[user_id] = {
			"available": wallet.available_leaf,
			"report_locked": wallet.report_deposit_locked_leaf
		}
	return balances


func _contains_text(node: Node, needle: String) -> bool:
	if node is Label and (node as Label).text.contains(needle):
		return true
	if node is RichTextLabel and (node as RichTextLabel).text.contains(needle):
		return true
	for child in node.get_children():
		if _contains_text(child, needle):
			return true
	return false


func _noop() -> void:
	pass


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = value
	if not value:
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out:
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("probe_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out:
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("probe_") and not bool(out[key]):
			failed += 1
	return failed
