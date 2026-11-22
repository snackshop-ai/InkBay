class_name ReviewSettlementEngine
extends RefCounted

const TYPES = preload("res://scripts/recruitment_flow_types.gd")

static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var ordered := values.duplicate()
	ordered.sort()
	var middle := floori(float(ordered.size()) / 2.0)
	if ordered.size() % 2 == 1:
		return ordered[middle]
	return (ordered[middle - 1] + ordered[middle]) / 2.0

static func composite_score(vote: Dictionary) -> float:
	return (float(vote.get("fidelity", 0.0)) + float(vote.get("naturalness", 0.0))) / 2.0

static func expected_decision(score: float) -> String:
	if score >= 4.0:
		return "Đạt"
	if score >= 3.0:
		return "Cần sửa"
	return "Không đạt"

static func settle(votes: Array, staked_reviewer_ids: Array, base_pool_leaf: float = 100.0) -> Dictionary:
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
		var outcome := {"valid": false, "reason": "Không nộp bài đánh giá trong thời hạn 72 giờ.", "reward_leaf": 0.0}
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
				valid_votes.append(vote)
				comments.append({"text": comment, "decision": decision, "score": score})
		outcomes[reviewer_id] = outcome
	var n := vote_by_reviewer.size()
	n = eligible_votes.size()
	var k := valid_votes.size()
	var excluded_stakes := maxi(0, staked_reviewer_ids.size() - n)
	var pool := base_pool_leaf + float(n)
	var share_each := pool / float(k) if k > 0 else 0.0
	var criterion_fidelity: Array[float] = []
	var criterion_naturalness: Array[float] = []
	var accepted_scores: Array[float] = []
	for vote in valid_votes:
		criterion_fidelity.append(float(vote.get("fidelity", 0.0)))
		criterion_naturalness.append(float(vote.get("naturalness", 0.0)))
		accepted_scores.append(composite_score(vote))
	var final_median := median(accepted_scores) if not accepted_scores.is_empty() else initial_median
	var allocated := share_each * float(k)
	var unallocated := maxf(0.0, pool - allocated)
	var forfeited := staked_reviewer_ids.size() - k
	return {
		"n_reviews": n,
		"n_staked": staked_reviewer_ids.size(),
		"k_valid": k,
		"forfeited_count": forfeited,
		"forfeited_leaf": float(forfeited) * TYPES.REVIEWER_STAKE_INK,
		"reserve_leaf": float(excluded_stakes) * TYPES.REVIEWER_STAKE_INK,
		"pool_leaf": pool,
		"share_each_leaf": share_each,
		"unallocated_leaf": unallocated,
		"median_score": final_median,
		"consensus_median": initial_median,
		"fidelity_median": median(criterion_fidelity),
		"naturalness_median": median(criterion_naturalness),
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
	var fidelity := float(vote.get("fidelity", 0.0))
	var naturalness := float(vote.get("naturalness", 0.0))
	if fidelity < 1.0 or fidelity > 5.0 or naturalness < 1.0 or naturalness > 5.0:
		return "Điểm số nằm ngoài thang 1–5."
	if str(vote.get("decision", "")) not in TYPES.REVIEW_DECISIONS:
		return "Không có kết luận đánh giá hợp lệ."
	if str(vote.get("comment", "")).strip_edges().length() < TYPES.MIN_COMMENT_LENGTH:
		return "Nhận xét quá ngắn, chưa nêu được căn cứ chấm."
	return ""
