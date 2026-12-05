class_name StoryStakingEngine
extends RefCounted

const CURRENT_ACCOUNT := StoryStakingData.CURRENT_ACCOUNT
const MIN_DURATION_DAYS := 1
const MAX_DURATION_DAYS := 180
const AUTHOR_SCORE_SHARE_CAP := 0.40
const CHAT_TYPES := preload("res://scripts/story_chat_types.gd")

## Ghi chú minh bạch cho luật chống tự stake. Chuỗi gốc tiếng Việt được
## AppLanguage.t() chuyển sang tiếng Anh (mặc định) hoặc ngôn ngữ đang chọn.
const STAKE_NOTE_AUTHOR := "Tác giả không được tự stake vào tác phẩm của chính mình để đảm bảo tính khách quan cho bảng xếp hạng Nổi bật từ Stake INK"
const STAKE_NOTE_TRANSLATOR := "Dịch giả của bộ truyện không được tự stake vào tác phẩm mình đang dịch để đảm bảo tính khách quan cho bảng xếp hạng Nổi bật từ Stake INK"

var store: Variant
var wallet: WalletState
var simulated_now := 0
var stake_positions_provider := Callable()

func initialize(p_store: Variant, p_wallet: WalletState, run_startup_reconciliation: bool = true) -> void:
	store = p_store
	wallet = p_wallet
	simulated_now = maxi(int(Time.get_unix_time_from_system()), int(wallet.story_staking_time))
	if run_startup_reconciliation:
		_refund_ineligible_current_positions()
		process_due()

func duration_multiplier(duration_days: int) -> float:
	if duration_days >= 180:
		return 3.0
	if duration_days >= 90:
		return 2.0
	if duration_days >= 60:
		return 1.5
	return 1.0

func boost_score(amount_leaf: float, duration_days: int) -> float:
	return maxf(0.0, amount_leaf) * duration_multiplier(duration_days)

func normalize_amount(amount_leaf: float) -> float:
	return maxf(0.0, floorf(amount_leaf * 100.0 + 0.000001) / 100.0)

func _position_score(position: Dictionary) -> float:
	return boost_score(float(position.get("amount_leaf", 0.0)), int(position.get("duration_days", 1)))


func _positions_for_ranking() -> Array:
	var raw_positions: Variant = wallet.story_staking_positions
	if stake_positions_provider.is_valid():
		var provided: Variant = stake_positions_provider.call()
		if typeof(provided) == TYPE_ARRAY:
			raw_positions = provided
	var out: Array = []
	if typeof(raw_positions) != TYPE_ARRAY:
		return out
	for raw in raw_positions:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var position: Dictionary = raw
		if str(position.get("status", "")) != "active":
			continue
		var unlock_at := int(position.get("unlock_at", 0))
		if unlock_at > 0 and unlock_at <= simulated_now:
			continue
		out.append(position)
	return out

func _seed_positions() -> void:
	var fixtures: Array = StoryStakingData.sample_positions(store.stories, simulated_now)
	wallet.story_staking_seeded = true
	wallet.story_staking_positions = []
	for fixture in fixtures:
		var position: Dictionary = fixture.duplicate(true)
		var actor_id := str(position.get("actor_id", ""))
		## Dữ liệu mẫu cũng phải tuân luật: bỏ mọi vị thế tự stake của tác giả/dịch giả.
		if not bool(can_stake_story(str(position.get("story_id", "")), actor_id).get("ok", false)):
			continue
		if actor_id == CURRENT_ACCOUNT:
			var amount := float(position.get("amount_leaf", 0.0))
			if amount > wallet.available_leaf:
				continue
			var result: Dictionary = wallet.stake_story_position(position)
			if not bool(result.get("ok", false)): continue
		else:
			wallet.story_staking_positions.append(position)
	wallet.story_staking_time = simulated_now
	wallet._save()

## Quyền stake của một tài khoản cụ thể. Trả thêm `reason` ("author" /
## "translator") và `note` để mọi giao diện hiển thị cùng một lý do minh bạch.
func can_stake_story(story_id: String, current_user_id: String = "") -> Dictionary:
	if store == null:
		return {"ok": false, "reason": "unavailable", "message": "Không thể kiểm tra quyền stake lúc này."}
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "reason": "missing", "message": "Không tìm thấy bộ truyện."}
	var staker_id := resolve_staker_id(current_user_id)
	if is_story_author(story, staker_id):
		return {
			"ok": false,
			"reason": "author",
			"role": "author",
			"staker_id": staker_id,
			"message": "Tác giả không được stake vào truyện mình phát hành.",
			"note": STAKE_NOTE_AUTHOR
		}
	if is_story_translator(story_id, story, staker_id):
		return {
			"ok": false,
			"reason": "translator",
			"role": "translator",
			"staker_id": staker_id,
			"message": "Dịch giả không được stake vào truyện mình đang phát hành bản dịch.",
			"note": STAKE_NOTE_TRANSLATOR
		}
	return {
		"ok": true,
		"reason": "ok",
		"role": "reader",
		"staker_id": staker_id,
		"message": "Đủ điều kiện stake với vai trò Độc giả."
	}


## Mã tài khoản của người đang thao tác: mã truyền vào, rồi tài khoản đang đăng
## nhập, cuối cùng mới rơi về mã tài khoản mô phỏng của ví.
func resolve_staker_id(current_user_id: String = "") -> String:
	var value := current_user_id.strip_edges()
	## `current_account` chỉ là mã ví mô phỏng: quy về đúng tài khoản đang đăng nhập.
	if not value.is_empty() and value != CURRENT_ACCOUNT:
		return value
	if store != null and store.has_method("current_author_account_id"):
		var current := str(store.current_author_account_id()).strip_edges()
		if not current.is_empty():
			return current
	return value if not value.is_empty() else CURRENT_ACCOUNT


## Chuỗi lý do hiển thị thống nhất ở mọi giao diện: ưu tiên ghi chú chống tự stake.
static func reason_text(eligibility: Dictionary) -> String:
	var note := str(eligibility.get("note", "")).strip_edges()
	if not note.is_empty():
		return note
	return str(eligibility.get("message", "Không đủ điều kiện stake."))


## Mọi mã có thể đại diện cho tác giả của truyện: mã gán trên dữ liệu và mã suy
## ra từ bút danh, để phép so `stakerId !== story.authorId` không phụ thuộc một
## trường hay một tài khoản demo.
func story_author_ids(story: Dictionary) -> Array:
	var ids: Array = []
	for key in ["author_account_id", "author_id", "authorId"]:
		var value := str(story.get(key, "")).strip_edges()
		if not value.is_empty() and not ids.has(value):
			ids.append(value)
	var author_id := _account_id_for_name(str(story.get("author", "")))
	if not author_id.is_empty() and not ids.has(author_id):
		ids.append(author_id)
	return ids


func is_story_author(story: Dictionary, staker_id: String) -> bool:
	var target := staker_id.strip_edges()
	if target.is_empty():
		return false
	return story_author_ids(story).has(target)


## Danh sách dịch giả đang hợp tác của bộ truyện: mã gán trên truyện, bản dịch
## đã công bố và bản dịch tác giả đã duyệt.
func story_translator_ids(story_id: String, story: Dictionary) -> Array:
	var ids: Array = []
	for key in ["translator_ids", "translator_account_ids"]:
		var raw: Variant = story.get(key, [])
		if typeof(raw) != TYPE_ARRAY:
			continue
		for value in raw:
			var item := str(value).strip_edges()
			if not item.is_empty() and not ids.has(item):
				ids.append(item)
	if store == null:
		return ids
	if store.has_method("translator_languages_for_story"):
		for language in store.translator_languages_for_story(story_id):
			if typeof(language) != TYPE_DICTIONARY:
				continue
			_add_translator_name(ids, str((language as Dictionary).get("translator", "")))
	if store.has_method("translator_author_translations"):
		for translation in store.translator_author_translations():
			if typeof(translation) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = translation as Dictionary
			if str(row.get("story_id", "")) != story_id:
				continue
			_add_translator_name(ids, str(row.get("translator", row.get("name", ""))))
	if store.has_method("translator_contracts"):
		for contract in store.translator_contracts():
			if typeof(contract) != TYPE_DICTIONARY:
				continue
			var contract_row: Dictionary = contract as Dictionary
			if str(contract_row.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
				continue
			if str(contract_row.get("story_id", "")) != story_id:
				continue
			_add_translator_name(ids, str(contract_row.get("translator", "")))
	if store.has_method("translator_projects"):
		for project in store.translator_projects():
			if typeof(project) != TYPE_DICTIONARY:
				continue
			var project_row: Dictionary = project as Dictionary
			var same_story := str(project_row.get("story_id", "")) == story_id
			if not same_story:
				same_story = str(project_row.get("story", project_row.get("story_title", ""))) == str(story.get("title", ""))
			if not same_story:
				continue
			_add_translator_name(ids, str(project_row.get("translator", "")))
			var team: Variant = project_row.get("team", [])
			if typeof(team) == TYPE_ARRAY:
				for member in team:
					_add_translator_name(ids, str(member))
	return ids


func is_story_translator(story_id: String, story: Dictionary, staker_id: String) -> bool:
	var target := staker_id.strip_edges()
	if target.is_empty():
		return false
	if story_translator_ids(story_id, story).has(target):
		return true
	return _is_current_account_translator(story_id, story, target)


func _add_translator_name(ids: Array, raw_name: String) -> void:
	var name := raw_name.strip_edges()
	if name.is_empty() or name == "Ẩn danh" or name == "Bản gốc" or name == "Cộng tác viên":
		return
	var account_id := _account_id_for_name(name)
	if account_id.is_empty() or ids.has(account_id):
		return
	ids.append(account_id)


func _account_id_for_name(raw_name: String) -> String:
	var name := raw_name.strip_edges()
	if name.is_empty():
		return ""
	var resolved := ""
	if store != null and store.has_method("author_account_id"):
		resolved = str(store.author_account_id(name)).strip_edges()
	if resolved.is_empty() and CHAT_TYPES.KNOWN_IDS.has(name):
		resolved = str(CHAT_TYPES.KNOWN_IDS[name])
	return resolved


## Hợp đồng đang hiệu lực, dự án đang dịch và đơn đã duyệt của chính tài khoản
## đang đăng nhập cũng là "đang hợp tác" với bộ truyện đó.
func _is_current_account_translator(story_id: String, story: Dictionary, staker_id: String) -> bool:
	if store == null:
		return false
	var current := ""
	if store.has_method("current_author_account_id"):
		current = str(store.current_author_account_id()).strip_edges()
	if not current.is_empty() and staker_id != current:
		return false
	for contract in _store_rows("translator_contracts"):
		if typeof(contract) != TYPE_DICTIONARY:
			continue
		var contract_row: Dictionary = contract as Dictionary
		if str(contract_row.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(contract_row.get("story_id", "")) == story_id:
			return true
	for project in _store_rows("translator_projects"):
		if typeof(project) != TYPE_DICTIONARY:
			continue
		var project_row: Dictionary = project as Dictionary
		if str(project_row.get("story_id", "")) == story_id:
			return true
		var project_title := str(project_row.get("story", project_row.get("story_title", "")))
		if not project_title.is_empty() and project_title == str(story.get("title", "")):
			return true
	var translator: Variant = _store_property("translator")
	if typeof(translator) != TYPE_DICTIONARY:
		return false
	var applications: Variant = (translator as Dictionary).get("my_applications", [])
	if typeof(applications) != TYPE_ARRAY:
		return false
	for application in applications:
		if typeof(application) != TYPE_DICTIONARY:
			continue
		var application_row: Dictionary = application as Dictionary
		if str(application_row.get("status", "")) not in ["approved", "Đã duyệt", "Đang dịch", "Hoàn thành"]:
			continue
		if str(application_row.get("story_id", "")) == story_id:
			return true
		if str(application_row.get("story", application_row.get("story_title", ""))) == str(story.get("title", "")):
			return true
	return false


func _store_rows(method_name: String) -> Array:
	if store == null or not store.has_method(method_name):
		return []
	var rows: Variant = store.call(method_name)
	if typeof(rows) != TYPE_ARRAY:
		return []
	return rows


func _store_property(property_name: String) -> Variant:
	if store == null:
		return null
	if typeof(store) == TYPE_DICTIONARY:
		return (store as Dictionary).get(property_name)
	if typeof(store) != TYPE_OBJECT:
		return null
	for property in store.get_property_list():
		if str(property.get("name", "")) == property_name:
			return store.get(property_name)
	return null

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
		return {"ok": false, "message": "Kỳ hạn stake hợp lệ từ 1 đến 180 ngày."}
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
	var totals_by_story: Dictionary = {}
	for story in store.stories:
		var seed_story_id := str(story.get("id", ""))
		totals_by_story[seed_story_id] = {
			"community_staked_leaf": 0.0,
			"author_staked_leaf": 0.0,
			"community_raw_score": 0.0,
			"author_raw_score": 0.0
		}
	for position in _positions_for_ranking():
		var position_story_id := str(position.get("story_id", ""))
		if not totals_by_story.has(position_story_id):
			continue
		var totals: Dictionary = totals_by_story[position_story_id]
		var amount := float(position.get("amount_leaf", 0.0))
		var score := _position_score(position)
		if str(position.get("role", "reader")) == "author":
			totals["author_staked_leaf"] = float(totals.get("author_staked_leaf", 0.0)) + amount
			totals["author_raw_score"] = float(totals.get("author_raw_score", 0.0)) + score
		else:
			totals["community_staked_leaf"] = float(totals.get("community_staked_leaf", 0.0)) + amount
			totals["community_raw_score"] = float(totals.get("community_raw_score", 0.0)) + score
		# Dictionary values are reference types; write-back keeps this explicit for typed runtimes.
		totals_by_story[position_story_id] = totals
	for story in store.stories:
		var result_story_id := str(story.get("id", ""))
		var totals: Dictionary = totals_by_story.get(result_story_id, {})
		var community_score := float(totals.get("community_raw_score", 0.0))
		var author_score := float(totals.get("author_raw_score", 0.0))
		var community_leaf := float(totals.get("community_staked_leaf", 0.0))
		var author_leaf := float(totals.get("author_staked_leaf", 0.0))
		var author_cap := community_score * (AUTHOR_SCORE_SHARE_CAP / (1.0 - AUTHOR_SCORE_SHARE_CAP))
		var effective_author_score := minf(author_score, author_cap)
		result.append({
			"story": story,
			"story_id": result_story_id,
			"community_staked_leaf": community_leaf,
			"author_staked_leaf": author_leaf,
			"community_raw_score": community_score,
			"author_raw_score": author_score,
			"author_effective_score": effective_author_score,
			"author_score_capped": author_score > author_cap,
			"effective_boost_score": community_score + effective_author_score,
			"total_staked_leaf": community_leaf + author_leaf
		})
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
	for position in _positions_for_ranking():
		if str(position.get("story_id", "")) != story_id:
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
