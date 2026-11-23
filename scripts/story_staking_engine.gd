class_name StoryStakingEngine
extends RefCounted

const CURRENT_ACCOUNT := StoryStakingData.CURRENT_ACCOUNT
const MIN_DURATION_DAYS := 1
const MAX_DURATION_DAYS := 90
const AUTHOR_SCORE_SHARE_CAP := 0.40

var store: Variant
var wallet: WalletState
var simulated_now := 0

func initialize(p_store: Variant, p_wallet: WalletState) -> void:
	store = p_store
	wallet = p_wallet
	simulated_now = maxi(int(Time.get_unix_time_from_system()), int(wallet.story_staking_time))
	if not wallet.story_staking_seeded:
		_seed_positions()
	_refund_ineligible_current_positions()
	process_due()

func duration_multiplier(duration_days: int) -> float:
	if duration_days >= 30:
		return 2.0
	if duration_days >= 14:
		return 1.5
	if duration_days >= 7:
		return 1.2
	return 1.0

func boost_score(amount_leaf: float, duration_days: int) -> float:
	return maxf(0.0, amount_leaf) * duration_multiplier(duration_days)

func normalize_amount(amount_leaf: float) -> float:
	return maxf(0.0, floorf(amount_leaf * 100.0 + 0.000001) / 100.0)

func _position_score(position: Dictionary) -> float:
	return boost_score(float(position.get("amount_leaf", 0.0)), int(position.get("duration_days", 1)))

func _seed_positions() -> void:
	var fixtures: Array = StoryStakingData.sample_positions(store.stories, simulated_now)
	wallet.story_staking_seeded = true
	wallet.story_staking_positions = []
	for fixture in fixtures:
		var position: Dictionary = fixture.duplicate(true)
		if str(position.get("actor_id", "")) == CURRENT_ACCOUNT:
			var amount := float(position.get("amount_leaf", 0.0))
			if amount > wallet.available_leaf:
				continue
			var result: Dictionary = wallet.stake_story_position(position)
			if not bool(result.get("ok", false)): continue
		else:
			wallet.story_staking_positions.append(position)
	wallet.story_staking_time = simulated_now
	wallet._save()

func can_stake_story(story_id: String, current_user_id: String = "") -> Dictionary:
	if store == null:
		return {"ok": false, "message": "Không thể kiểm tra quyền stake lúc này."}
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy bộ truyện."}
	if not current_user_id.is_empty():
		if current_user_id == "reader_demo":
			return {"ok": true, "message": "Đủ điều kiện stake với vai trò Độc giả.", "role": "reader"}
		if _is_context_author(story, current_user_id) or _is_context_translator(story_id, story, current_user_id):
			return {"ok": false, "message": "Tác giả và dịch giả phụ trách của truyện không thể tự stake; chỉ người đọc mới có thể stake để đảm bảo tính khách quan."}
		return {"ok": true, "message": "Đủ điều kiện stake với vai trò Độc giả.", "role": "reader"}
	if str(story.get("author", "")) == str(store.creator_author) or str(story.get("author_account_id", "")) == CURRENT_ACCOUNT:
		return {"ok": false, "message": "Tác giả không được stake vào truyện mình phát hành."}
	if _is_current_account_translator(story_id, story):
		return {"ok": false, "message": "Dịch giả không được stake vào truyện mình đang phát hành bản dịch."}
	return {"ok": true, "message": "Đủ điều kiện stake với vai trò Độc giả.", "role": "reader"}

func _is_context_author(story: Dictionary, current_user_id: String) -> bool:
	if str(story.get("author_account_id", "")) == current_user_id:
		return true
	return current_user_id == "author_havu" and str(story.get("author", "")) == "Hạ Vũ"

func _is_context_translator(story_id: String, story: Dictionary, current_user_id: String) -> bool:
	var translator_ids: Array = story.get("translator_ids", [])
	if translator_ids.has(current_user_id):
		return true
	var expected_name := "Minh Anh" if current_user_id == "translator_minhanh" else ""
	if expected_name.is_empty():
		return false
	for language in store.translator_languages_for_story(story_id):
		if str(language.get("translator", "")) == expected_name:
			return true
	for translation in store.translator_author_translations():
		if str(translation.get("story_id", "")) == story_id and str(translation.get("translator", translation.get("name", ""))) == expected_name:
			return true
	return false

func _is_current_account_translator(story_id: String, story: Dictionary) -> bool:
	if typeof(store.translator) == TYPE_DICTIONARY:
		for contract in store.translator.get("translator_contracts", []):
			if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
				continue
			if str(contract.get("story_id", "")) == story_id:
				return true
		for project in store.translator.get("projects", []):
			if str(project.get("story_id", "")) == story_id:
				return true
			var project_title := str(project.get("story", project.get("story_title", "")))
			if not project_title.is_empty() and project_title == str(story.get("title", "")):
				return true
		for application in store.translator.get("my_applications", []):
			if str(application.get("status", "")) not in ["approved", "Đã duyệt", "Đang dịch", "Hoàn thành"]:
				continue
			if str(application.get("story_id", "")) == story_id:
				return true
			if str(application.get("story", application.get("story_title", ""))) == str(story.get("title", "")):
				return true
	return false

func _refund_ineligible_current_positions() -> Array:
	var refunds: Array = []
	for position in wallet.story_staking_positions:
		if str(position.get("actor_id", "")) != CURRENT_ACCOUNT or str(position.get("status", "")) != "active":
			continue
		var eligibility := can_stake_story(str(position.get("story_id", "")))
		if bool(eligibility.get("ok", false)):
			continue
		position["status"] = "refunded"
		position["refunded_at"] = simulated_now
		position["refund_reason"] = str(eligibility.get("message", "Vị thế stake không còn đủ điều kiện."))
		var in_history := false
		for historical in wallet.story_staking_history:
			if str(historical.get("id", "")) == str(position.get("id", "")):
				in_history = true
				break
		if not in_history:
			wallet.story_staking_history.push_front(position.duplicate(true))
		if wallet.auto_refund_story_position(position, simulated_now):
			refunds.append(position)
	if not refunds.is_empty():
		wallet._save()
		wallet.changed.emit()
	return refunds

func create_stake(story_id: String, amount_leaf: float, duration_days: int, role: String, actor_name: String, current_user_id: String = "") -> Dictionary:
	if store == null or wallet == null:
		return {"ok": false, "message": "Engine stake chưa được khởi tạo."}
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy bộ truyện."}
	if role != "reader":
		return {"ok": false, "message": "Chỉ độc giả mới được stake; tác giả và dịch giả không thể stake vào truyện mình phát hành."}
	var eligibility := can_stake_story(story_id, current_user_id)
	if not bool(eligibility.get("ok", false)):
		return eligibility
	var stake_amount := normalize_amount(amount_leaf)
	if stake_amount <= 0.0:
		return {"ok": false, "message": "Số INK stake phải lớn hơn 0."}
	if duration_days < MIN_DURATION_DAYS or duration_days > MAX_DURATION_DAYS:
		return {"ok": false, "message": "Kỳ hạn stake hợp lệ từ 1 đến 90 ngày."}
	if stake_amount > wallet.available_leaf:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ."}
	var current_positions: Array = wallet.story_staking_positions
	var position_id := "story_%d_%04d" % [simulated_now, randi() % 10000]
	while _has_position_id(current_positions, position_id):
		position_id = "story_%d_%04d" % [simulated_now, randi() % 10000]
	var started := maxi(simulated_now, int(Time.get_unix_time_from_system()))
	var position := {
		"id": position_id,
		"story_id": story_id,
		"story_title": str(story.get("title", "Tác phẩm")),
		"author": str(story.get("author", "Tác giả")),
		"actor_id": CURRENT_ACCOUNT,
		"role": role,
		"amount_leaf": stake_amount,
		"duration_days": duration_days,
		"start_at": started,
		"unlock_at": started + duration_days * 86400,
		"status": "active",
		"refunded_at": 0
	}
	var score := _position_score(position)
	position["boost_score"] = score
	position["boost_points_earned"] = score
	var stake_result: Dictionary = wallet.stake_story_position(position)
	if not bool(stake_result.get("ok", false)): return stake_result
	wallet.story_staking_time = simulated_now
	wallet._save()
	return {"ok": true, "position": position, "boost_score": score, "rank": projected_rank(story_id, stake_amount, duration_days, role)}

func _has_position_id(positions: Array, position_id: String) -> bool:
	for position in positions:
		if str(position.get("id", "")) == position_id:
			return true
	return false

func rankings() -> Array:
	var result: Array = []
	for story in store.stories:
		result.append(ranking_for(str(story.get("id", ""))))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a := float(a.get("effective_boost_score", 0.0))
		var score_b := float(b.get("effective_boost_score", 0.0))
		if not is_equal_approx(score_a, score_b):
			return score_a > score_b
		return float(a.get("community_staked_leaf", 0.0)) > float(b.get("community_staked_leaf", 0.0))
	)
	for index in result.size():
		result[index]["rank"] = index + 1
	return result

func ranking_for(story_id: String) -> Dictionary:
	var story: Dictionary = store.story_by_id(story_id)
	var community_score := 0.0
	var author_score := 0.0
	var community_leaf := 0.0
	var author_leaf := 0.0
	for position in wallet.story_staking_positions:
		if str(position.get("story_id", "")) != story_id or str(position.get("status", "")) != "active":
			continue
		var score := _position_score(position)
		var amount := float(position.get("amount_leaf", 0.0))
		if str(position.get("role", "reader")) == "author":
			author_score += score
			author_leaf += amount
		else:
			community_score += score
			community_leaf += amount
	var author_cap := community_score * (AUTHOR_SCORE_SHARE_CAP / (1.0 - AUTHOR_SCORE_SHARE_CAP))
	var effective_author_score := minf(author_score, author_cap)
	var total_score := community_score + effective_author_score
	return {
		"story": story,
		"story_id": story_id,
		"community_staked_leaf": community_leaf,
		"author_staked_leaf": author_leaf,
		"community_raw_score": community_score,
		"author_raw_score": author_score,
		"author_effective_score": effective_author_score,
		"author_score_capped": author_score > author_cap,
		"effective_boost_score": total_score,
		"total_staked_leaf": community_leaf + author_leaf
	}

func projected_rank(story_id: String, amount_leaf: float, duration_days: int, role: String) -> int:
	var hypothetical: Array = []
	for entry in rankings():
		var copy: Dictionary = entry.duplicate(true)
		if str(copy.get("story_id", "")) == story_id:
			var addition := boost_score(amount_leaf, duration_days)
			if role == "author":
				copy["author_raw_score"] = float(copy.get("author_raw_score", 0.0)) + addition
				copy["author_staked_leaf"] = float(copy.get("author_staked_leaf", 0.0)) + amount_leaf
			else:
				copy["community_raw_score"] = float(copy.get("community_raw_score", 0.0)) + addition
				copy["community_staked_leaf"] = float(copy.get("community_staked_leaf", 0.0)) + amount_leaf
			var community_score := float(copy.get("community_raw_score", 0.0))
			var author_score := float(copy.get("author_raw_score", 0.0))
			var author_cap := community_score * (AUTHOR_SCORE_SHARE_CAP / (1.0 - AUTHOR_SCORE_SHARE_CAP))
			copy["effective_boost_score"] = community_score + minf(author_score, author_cap)
			copy["total_staked_leaf"] = float(copy.get("community_staked_leaf", 0.0)) + float(copy.get("author_staked_leaf", 0.0))
		hypothetical.append(copy)
	hypothetical.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_score := float(a.get("effective_boost_score", 0.0))
		var b_score := float(b.get("effective_boost_score", 0.0))
		if not is_equal_approx(a_score, b_score): return a_score > b_score
		return float(a.get("community_staked_leaf", 0.0)) > float(b.get("community_staked_leaf", 0.0))
	)
	for index in hypothetical.size():
		if str(hypothetical[index].get("story_id", "")) == story_id:
			return index + 1
	return 0

func my_active_positions() -> Array:
	var result: Array = []
	for position in wallet.story_staking_positions:
		if str(position.get("actor_id", "")) == CURRENT_ACCOUNT and str(position.get("status", "")) == "active":
			result.append(position)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("unlock_at", 0)) < int(b.get("unlock_at", 0)))
	return result

func my_refund_history() -> Array:
	return wallet.story_staking_history

func total_staked_leaf() -> float:
	return wallet.story_staked_leaf

func process_due() -> Array:
	simulated_now = maxi(simulated_now, int(Time.get_unix_time_from_system()))
	var refunds: Array = []
	var any_expired := false
	for position in wallet.story_staking_positions:
		if str(position.get("status", "")) != "active" or int(position.get("unlock_at", 0)) > simulated_now:
			continue
		any_expired = true
		position["status"] = "refunded"
		position["refunded_at"] = simulated_now
		if str(position.get("actor_id", "")) == CURRENT_ACCOUNT:
			var already_recorded := false
			for historical in wallet.story_staking_history:
				if str(historical.get("id", "")) == str(position.get("id", "")): already_recorded = true
			if not already_recorded: wallet.story_staking_history.push_front(position.duplicate(true))
			if wallet.auto_refund_story_position(position, simulated_now): refunds.append(position)
	wallet.story_staking_time = simulated_now
	if any_expired:
		wallet._save()
	if not refunds.is_empty():
		wallet.changed.emit()
	return refunds

func advance_days(days: int) -> Array:
	if days <= 0: return []
	simulated_now = maxi(simulated_now, int(Time.get_unix_time_from_system())) + days * 86400
	var refunds: Array = process_due()
	wallet.story_staking_time = simulated_now
	wallet._save()
	return refunds

func advance_to_nearest_due() -> Array:
	var earliest := 0
	for position in my_active_positions():
		var due := int(position.get("unlock_at", 0))
		if earliest == 0 or due < earliest: earliest = due
	if earliest == 0: return []
	simulated_now = maxi(simulated_now, earliest)
	return process_due()

func force_position_due(position_id: String) -> Array:
	for position in my_active_positions():
		if str(position.get("id", "")) == position_id:
			simulated_now = maxi(simulated_now, int(position.get("unlock_at", simulated_now)))
			return process_due()
	return []

func time_label(timestamp: int) -> String:
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d · %02d:%02d" % [int(date.day), int(date.month), int(date.year), int(date.hour), int(date.minute)]

func remaining_label(timestamp: int) -> String:
	var seconds := maxi(0, timestamp - simulated_now)
	var days := int(float(seconds) / 86400.0)
	var hours := int(float(seconds % 86400) / 3600.0)
	var minutes := int(float(seconds % 3600) / 60.0)
	if days > 0: return "%d ngày %d giờ" % [days, hours]
	if hours > 0: return "%d giờ %d phút" % [hours, minutes]
	return "%d phút" % minutes
