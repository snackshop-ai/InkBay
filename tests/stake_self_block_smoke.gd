extends RefCounted

## Kiểm thử luật chống tự stake: tác giả và dịch giả đang hợp tác không được
## stake vào bộ truyện của mình, kể cả khi truyền mã ví mô phỏng hoặc mã rỗng.
## Không đọc/ghi user://: WalletState.persist_enabled = false.


class StubStore extends RefCounted:
	var stories: Array = [
		{"id": "s1", "title": "Người Giữ Đèn Biển", "author": "Hạ Vũ"},
		{"id": "s2", "title": "Mùa Hạ Không Có Mưa", "author": "Trần Mộc"},
		{"id": "s3", "title": "Bản Đồ Những Ngày Đã Mất", "author": "Linh San"},
		{"id": "s4", "title": "Quán Trà Của Bà Ngoại", "author": "Đỗ Nam"},
		{"id": "s5", "title": "Kẻ Săn Ký Ức", "author": "Hạ Vũ"}
	]
	var current_account := "reader_demo"
	var contracts: Array = []
	var projects: Array = []
	var translator := {"my_applications": []}

	func story_by_id(story_id: String) -> Dictionary:
		for story in stories:
			if str(story.get("id", "")) == story_id:
				return story
		return {}

	func author_account_id(author_name: String) -> String:
		var known := {
			"Hạ Vũ": "author_havu",
			"Trần Mộc": "author_tranmoc",
			"Linh San": "author_linhsan",
			"Đỗ Nam": "author_donam",
			"Ngọc Hân": "reader_demo",
			"Bảo Trân": "reader_tier2",
			"Minh Anh": "translator_minhanh"
		}
		var clean := author_name.strip_edges()
		if known.has(clean):
			return str(known[clean])
		return "author_%d" % absi(clean.hash())

	func current_author_account_id() -> String:
		return current_account

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc", "translator": "Bản gốc"}]
		if story_id == "s1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
		return out

	func translator_author_translations() -> Array:
		return []

	func translator_contracts() -> Array:
		return contracts

	func translator_projects() -> Array:
		return projects


func run() -> Dictionary:
	var checks := {}
	var store := StubStore.new()
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.available_leaf = 1000.0
	var engine := StoryStakingEngine.new()
	engine.initialize(store, wallet)

	var author: Dictionary = engine.can_stake_story("s1", "author_havu")
	checks["author_blocked"] = not bool(author.get("ok", true)) and str(author.get("reason", "")) == "author"
	checks["author_note"] = str(author.get("note", "")) == StoryStakingEngine.STAKE_NOTE_AUTHOR

	var translator: Dictionary = engine.can_stake_story("s1", "translator_minhanh")
	checks["translator_blocked"] = not bool(translator.get("ok", true)) and str(translator.get("reason", "")) == "translator"
	checks["translator_note"] = str(translator.get("note", "")) == StoryStakingEngine.STAKE_NOTE_TRANSLATOR

	checks["reader_allowed"] = bool(engine.can_stake_story("s1", "reader_demo").get("ok", false))

	store.current_account = "author_havu"
	var empty_actor: Dictionary = engine.can_stake_story("s1")
	checks["empty_actor_uses_current"] = not bool(empty_actor.get("ok", true)) and str(empty_actor.get("staker_id", "")) == "author_havu"
	var pseudo_actor: Dictionary = engine.can_stake_story("s1", StoryStakingData.CURRENT_ACCOUNT)
	checks["pseudo_actor_uses_current"] = not bool(pseudo_actor.get("ok", true)) and str(pseudo_actor.get("staker_id", "")) == "author_havu"

	var before := wallet.available_leaf
	var positions_before := wallet.story_staking_positions.size()
	var author_create: Dictionary = engine.create_stake("s1", 100.0, 30, "reader", "Hạ Vũ", "author_havu")
	checks["author_create_rejected"] = not bool(author_create.get("ok", true))
	var translator_create: Dictionary = engine.create_stake("s1", 100.0, 30, "reader", "Minh Anh", "translator_minhanh")
	checks["translator_create_rejected"] = not bool(translator_create.get("ok", true))
	checks["rejected_no_ink_change"] = is_equal_approx(wallet.available_leaf, before) and wallet.story_staking_positions.size() == positions_before
	var reader_create: Dictionary = engine.create_stake("s1", 100.0, 30, "reader", "Ngọc Hân", "reader_demo")
	checks["reader_create_ok"] = bool(reader_create.get("ok", false)) and wallet.story_staking_positions.size() == positions_before + 1

	store.current_account = "translator_minhanh"
	store.contracts = [{"status": "ACCEPTED_ACTIVE_CONTRACT", "story_id": "s2"}]
	checks["translator_contract_blocked"] = not bool(engine.can_stake_story("s2", "translator_minhanh").get("ok", true))
	checks["other_reader_allowed_s2"] = bool(engine.can_stake_story("s2", "reader_demo").get("ok", false))
	store.current_account = "reader_demo"
	store.projects = [{"story_id": "s3", "story": "Bản Đồ Những Ngày Đã Mất", "team": ["Bảo Trân"]}]
	var team_member: Dictionary = engine.can_stake_story("s3", "reader_tier2")
	checks["team_member_blocked"] = not bool(team_member.get("ok", true)) and str(team_member.get("reason", "")) == "translator"

	store.current_account = "reader_demo"
	var fresh_wallet := WalletState.new()
	fresh_wallet.persist_enabled = false
	fresh_wallet.available_leaf = 1000.0
	var fresh_engine := StoryStakingEngine.new()
	fresh_engine.initialize(store, fresh_wallet)
	var seeded_author_self_stake := false
	for position in fresh_wallet.story_staking_positions:
		if str(position.get("story_id", "")) == "s4" and str(position.get("actor_id", "")) == "author_donam":
			seeded_author_self_stake = true
	checks["seed_drops_author_self_stake"] = not seeded_author_self_stake
	var failed := 0
	for key in checks.keys():
		if not bool(checks[key]):
			failed += 1
			checks["failed_" + str(key)] = key
	checks["smoke_total"] = checks.size()
	checks["smoke_failed_count"] = failed
	checks["smoke_passed"] = failed == 0

	return checks
