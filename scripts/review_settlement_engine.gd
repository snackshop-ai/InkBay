class_name ReviewSettlementEngine
extends RefCounted

const TYPES = preload("res://scripts/recruitment_flow_types.gd")

static func median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var ordered := values.duplicate()
	ordered.sort()
	var middle := floori(float(ordered.size()) / 2.0)
	if ordered.size() % 2 == 1:
		return ordered[middle]
	return (ordered[middle - 1] + ordered[middle]) / 2.0

## Điểm từng tiêu chí, có giá trị nền cho phiếu cũ đã lưu trước khi bổ sung
# hai tiêu chí Xưng hô/sắc thái và Không dịch máy.
static func criterion_score(vote: Dictionary, key: String) -> float:
	var fallback_key := TYPES.CRITERION_FIDELITY
	if key == TYPES.CRITERION_NO_MACHINE:
		fallback_key = TYPES.CRITERION_NATURALNESS
	if vote.has(key):
		return float(vote.get(key, 0.0))
	return float(vote.get(fallback_key, 0.0))


static func criteria_scores(vote: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for criterion in TYPES.REVIEW_CRITERIA:
		var key := str(criterion.get("key", ""))
		out[key] = criterion_score(vote, key)
	return out


static func composite_score(vote: Dictionary) -> float:
	var scores := criteria_scores(vote)
	if scores.is_empty():
		return 0.0
	var total := 0.0
	for value in scores.values():
		total += float(value)
	return total / float(scores.size())

static func expected_decision(score: float) -> String:
	if score >= 4.0:
		return "Đạt"
	if score >= 3.0:
		return "Cần sửa"
	return "Không đạt"

static func settle(votes: Array, staked_reviewer_ids: Array, base_pool_leaf: float = TYPES.CANDIDATE_STAKE_INK) -> Dictionary:
	var vote_by_reviewer := {}
	for vote in votes:
		var reviewer_id := str(vote.get("reviewer_id", ""))
		if reviewer_id.is_empty() or vote_by_reviewer.has(reviewer_id):
			continue
		vote_by_reviewer[reviewer_id] = vote
	var eligible_votes: Array[Dictionary] = []
	var score_values: Array[float] = []
	var base_reasons := {}
	for reviewer_id in vote_by_reviewer.keys():
		var vote: Dictionary = vote_by_reviewer[reviewer_id]
		var base_error := _base_review_error(vote)
		base_reasons[str(reviewer_id)] = base_error
		if base_error.is_empty():
			eligible_votes.append(vote)
			score_values.append(composite_score(vote))
	var initial_median := median(score_values)
	var valid_votes: Array[Dictionary] = []
	var outcomes := {}
	var comments: Array = []
	for reviewer_id_value in staked_reviewer_ids:
		var reviewer_id := str(reviewer_id_value)
		var outcome := {"valid": false, "reason": "Không nộp bài đánh giá trong thời hạn 10 ngày.", "reward_leaf": 0.0}
		if vote_by_reviewer.has(reviewer_id):
			var vote: Dictionary = vote_by_reviewer[reviewer_id]
			var comment := str(vote.get("comment", "")).strip_edges()
			var decision := str(vote.get("decision", ""))
			var score := composite_score(vote)
			var base_error := str(base_reasons.get(reviewer_id, ""))
			if not base_error.is_empty():
				outcome["reason"] = base_error
			elif absf(score - initial_median) > TYPES.CONSENSUS_DEVIATION:
				outcome["reason"] = "Điểm lệch xa đồng thuận của hội đồng."
			elif decision != expected_decision(initial_median):
				outcome["reason"] = "Kết luận không nhất quán với điểm đồng thuận."
			else:
				outcome["valid"] = true
				outcome["reason"] = "Đánh giá có căn cứ và phù hợp đồng thuận."
				var trust := int(vote.get("trust_score", 100))
				outcome["tier"] = TYPES.review_tier(trust)
				outcome["weight_permille"] = TYPES.review_weight(trust)
				valid_votes.append(vote)
				comments.append({"text": comment, "decision": decision, "score": score})
		outcomes[reviewer_id] = outcome
	var n := vote_by_reviewer.size()
	n = eligible_votes.size()
	var k := valid_votes.size()
	var excluded_stakes := maxi(0, staked_reviewer_ids.size() - n)
	# Quỹ phiên = 200 INK cọc ứng viên + 2 INK cho mỗi lượt đánh giá (200 + 2N).
	# Phiếu hợp lệ chia quỹ theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰);
	# người chấm sai mất 2 INK vào quỹ chung.
	var pool := base_pool_leaf + float(staked_reviewer_ids.size()) * TYPES.REVIEWER_STAKE_INK
	# Chia trọng số bằng phép chia LÀM TRÒN XUỐNG theo cent: tổng phần thưởng
	# không bao giờ vượt quỹ (200 + 2N) INK; phần dư lẻ về "Quỹ dư đối soát".
	var pool_cents := int(round(pool * 100.0))
	var weight_total := 0
	for reviewer_id in outcomes.keys():
		var outcome: Dictionary = outcomes[reviewer_id]
		if bool(outcome.get("valid", false)):
			weight_total += int(outcome.get("weight_permille", TYPES.REVIEWER_WEIGHTS[1]))
	var allocated_cents := 0
	for reviewer_id in outcomes.keys():
		var outcome: Dictionary = outcomes[reviewer_id]
		if not bool(outcome.get("valid", false)):
			continue
		var share_cents := int(floor(float(pool_cents * int(outcome.get("weight_permille", 1000))) / float(maxi(1, weight_total)))) if weight_total > 0 else 0
		allocated_cents += share_cents
		outcome["reward_leaf"] = float(share_cents) / 100.0
		outcome["reward_ink"] = float(share_cents) / 100.0
	var remainder_cents := pool_cents - allocated_cents
	var criterion_values := {}
	for criterion in TYPES.REVIEW_CRITERIA:
		criterion_values[str(criterion.get("key", ""))] = []
	var accepted_scores: Array[float] = []
	for vote in valid_votes:
		for criterion in TYPES.REVIEW_CRITERIA:
			var key := str(criterion.get("key", ""))
			var bucket: Array = criterion_values[key]
			bucket.append(criterion_score(vote, key))
		accepted_scores.append(composite_score(vote))
	var final_median := median(accepted_scores) if not accepted_scores.is_empty() else initial_median
	var allocated := float(allocated_cents) / 100.0
	var unallocated := float(remainder_cents) / 100.0
	var forfeited := staked_reviewer_ids.size() - k
	return {
		"n_reviews": n,
		"n_staked": staked_reviewer_ids.size(),
		"k_valid": k,
		"forfeited_count": forfeited,
		"forfeited_leaf": float(forfeited) * TYPES.REVIEWER_STAKE_INK,
		"reserve_leaf": 0.0,
		"excluded_stake_leaf": float(excluded_stakes) * TYPES.REVIEWER_STAKE_INK,
		"pool_leaf": pool,
		"weighted_split": true,
		"weight_total_permille": weight_total,
		"reviewer_weights": TYPES.REVIEWER_WEIGHTS.duplicate(true),
		"unallocated_leaf": unallocated,
		"allocated_leaf": allocated,
		"remainder_ink": unallocated,
		"reconciliation_id": "RCN-RV-%d" % pool_cents,
		"balanced": allocated_cents + remainder_cents == pool_cents,
		"criteria": TYPES.REVIEW_CRITERIA.duplicate(true),
		"min_comment_length": TYPES.MIN_COMMENT_LENGTH,
		"consensus_deviation": TYPES.CONSENSUS_DEVIATION,
		"median_score": final_median,
		"consensus_median": initial_median,
		"fidelity_median": median(criterion_values.get(TYPES.CRITERION_FIDELITY, [])),
		"naturalness_median": median(criterion_values.get(TYPES.CRITERION_NATURALNESS, [])),
		"voice_median": median(criterion_values.get(TYPES.CRITERION_VOICE, [])),
		"no_machine_median": median(criterion_values.get(TYPES.CRITERION_NO_MACHINE, [])),
		"decision": expected_decision(final_median),
		"comments": comments,
		"outcomes": outcomes,
		"settled_at": int(Time.get_unix_time_from_system())
	}

static func _base_review_error(vote: Dictionary) -> String:
	if not bool(vote.get("cooperated", true)):
		return "Đánh dấu không hợp tác trong phiên."
	if not bool(vote.get("authenticated", true)) or int(vote.get("trust_score", 100)) < 70 or int(vote.get("careless_flags", 0)) > 0:
		return "Tư cách bản ngữ hoặc Trust Score không còn đạt chuẩn."
	for criterion in TYPES.REVIEW_CRITERIA:
		var key := str(criterion.get("key", ""))
		var value := criterion_score(vote, key)
		if value < 1.0 or value > 5.0:
			return "Điểm %s nằm ngoài thang 1–5." % str(criterion.get("label", key)).to_lower()
	if str(vote.get("decision", "")) not in TYPES.REVIEW_DECISIONS:
		return "Không có kết luận đánh giá hợp lệ."
	if str(vote.get("comment", "")).strip_edges().length() < TYPES.MIN_COMMENT_LENGTH:
		return "Nhận xét quá ngắn, chưa nêu được căn cứ chấm."
	return ""
