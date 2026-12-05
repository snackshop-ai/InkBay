class_name ReportCenterData
extends RefCounted

const SEED_VERSION := 11
const REVIEWER_NAMES := {}

static func profile(_user_id: String) -> Dictionary:
	return {"tier": ModeratorRankTypes.TIER_APPRENTICE, "accuracy": 0.0, "votes": 0, "author": false, "translator": false, "name": "Độc giả"}

static func reviewer_pool(_tier: int) -> Array:
	return []

static func author_user_id_for(_author_name: String) -> String:
	return ""

static func reviewer_ids(_tier: int) -> Array:
	# The production reviewer directory is server owned. Fail closed when absent.
	return []

static func _empty_l1() -> Dictionary:
	return {"opened_at": 0, "deadline": 0, "closed_at": 0, "votes": [], "result": "", "consensus_permille": 0, "extension_count": 0}

static func _empty_appeal() -> Dictionary:
	return {
		"state": ReportCenterTypes.APPEAL_NONE,
		"requested_at": 0,
		"deadline": 0,
		"reason": "",
		"evidence": "",
		"deposit_ink": 0.0,
		"deposit_paid": false,
		"wallet_locked": false,
		"route": "",
		"review_mode": "",
		"reviewer_ids": [],
		"votes": [],
		"decided_at": 0,
		"refunded": false
	}

static func resolution_for(case_data: Dictionary, verdict: String, at: int) -> Dictionary:
	var entries: Array = []
	var wrong_stake := 0.0
	for vote in all_votes(case_data):
		var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		if str(vote.get("verdict", "")) == verdict:
			entries.append({
				"id": str(vote.get("user_id", "")),
				"anon_code": str(vote.get("anon_code", "")),
				"tier": int(vote.get("tier", 1)),
				"weight_permille": ReportCenterEngine.vote_weight(vote),
				"stake_ink": stake
			})
		else:
			wrong_stake += stake
	var valid := 0
	var invalid := 0
	for reporter in case_data.get("reporters", []):
		if bool(reporter.get("valid", true)):
			valid += 1
		else:
			invalid += 1
	var appeal: Dictionary = case_data.get("appeal", {})
	var with_appeal := bool(appeal.get("deposit_paid", false))
	var plan := ReportCenterEngine.plan(verdict, with_appeal, valid, invalid, entries, wrong_stake)
	var gate := ReportCenterEngine.consensus(ReportCenterEngine.valid_votes(case_data.get("l1", {}).get("votes", [])))
	return {
		"verdict": verdict,
		"at": at,
		"with_appeal": with_appeal,
		"plan": plan,
		"agreement_permille": int(gate.get("ratio_permille", 0)),
		"user_payout_ink": 0.0,
		"user_lines": []
	}

static func all_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	var l1: Dictionary = case_data.get("l1", {})
	for vote in l1.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	var appeal: Dictionary = case_data.get("appeal", {})
	for vote in appeal.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	var independent_review: Dictionary = case_data.get("independent_review", {})
	for vote in independent_review.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out

static func seed_cases(_store: Variant) -> Array:
	return []