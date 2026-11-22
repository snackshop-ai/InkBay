class_name StoryDetailEngine
extends RefCounted

const CURRENT_ACCOUNT := StoryStakingData.CURRENT_ACCOUNT

var store: Variant
var wallet: WalletState
var staking: StoryStakingEngine

func initialize(p_store: Variant, p_wallet: WalletState, p_staking: StoryStakingEngine) -> void:
	store = p_store
	wallet = p_wallet
	staking = p_staking

func editions_for_story(story_id: String) -> Array:
	var source_chapters: Array = store.chapters_of(story_id)
	var editions: Array = [{
		"id": "vi",
		"code": "vi",
		"language_label": "Tiếng Việt",
		"is_original": true,
		"status_label": "Bản gốc",
		"chapters": source_chapters
	}]
	for language in store.translator_languages_for_story(story_id):
		var code := str(language.get("code", ""))
		if code == "vi" or str(language.get("status", "")) != "Đã xuất bản":
			continue
		var count := _translation_chapter_count(story_id, code, language, source_chapters.size())
		var translated_chapters: Array = []
		for index in mini(count, source_chapters.size()):
			var chapter: Dictionary = source_chapters[index].duplicate(true)
			chapter["edition_code"] = code
			chapter["edition_name"] = str(language.get("name", code.to_upper()))
			chapter["title"] = StoryDetailData.translation_title(story_id, code, int(chapter.get("index", index + 1)), str(chapter.get("title", "Chương mới")))
			var translated_body := StoryDetailData.translation_body(story_id, code, int(chapter.get("index", index + 1)))
			if not translated_body.is_empty(): chapter["body"] = translated_body
			translated_chapters.append(chapter)
		editions.append({
			"id": code,
			"code": code,
			"language_label": str(language.get("name", code.to_upper())),
			"is_original": false,
			"status_label": "Bản dịch",
			"translator": str(language.get("translator", "Cộng tác viên")),
			"chapters": translated_chapters
		})
	return editions

func _translation_chapter_count(story_id: String, code: String, language: Dictionary, source_count: int) -> int:
	var count := int(language.get("chapters", language.get("chapters_done", 0)))
	if count <= 0:
		for translation in store.translator_author_translations():
			if str(translation.get("story_id", "")) == story_id and str(translation.get("code", "")) == code:
				count = int(translation.get("chapters", translation.get("chapters_done", 0)))
				break
	if count <= 0:
		for project in store.translator_projects():
			if str(project.get("story_id", "")) == story_id and str(project.get("code", "")) == code:
				count = int(project.get("chapters_done", project.get("chapters_total", 0)))
				break
	if count <= 0:
		count = StoryDetailData.translation_chapter_count(story_id, code)
	return clampi(count if count > 0 else source_count, 0, source_count)

func edition_by_code(story_id: String, language_code: String) -> Dictionary:
	for edition in editions_for_story(story_id):
		if str(edition.get("code", "")) == language_code:
			return edition
	return editions_for_story(story_id)[0]

func next_chapter_index(story_id: String, edition: Dictionary) -> int:
	var chapters: Array = edition.get("chapters", [])
	if chapters.is_empty():
		return 0
	var progress: Dictionary = store.progress_of(story_id)
	var index := int(progress.get("chapter", 1)) if not progress.is_empty() else 1
	if not progress.is_empty() and float(progress.get("ratio", 0.0)) >= 0.98:
		index += 1
	return clampi(index, 1, chapters.size())

func has_position(story_id: String) -> bool:
	for position in wallet.story_staking_positions:
		if str(position.get("actor_id", "")) == CURRENT_ACCOUNT and str(position.get("story_id", "")) == story_id and str(position.get("status", "")) == "active":
			return true
	return false

func active_stake_leaf(story_id: String) -> float:
	var total := 0.0
	for position in wallet.story_staking_positions:
		if str(position.get("actor_id", "")) == CURRENT_ACCOUNT and str(position.get("story_id", "")) == story_id and str(position.get("status", "")) == "active":
			total += float(position.get("amount_leaf", 0.0))
	return total

func effective_chapter_price(story: Dictionary, chapter: Dictionary) -> int:
	if int(chapter.get("price", 0)) <= 0:
		return 0
	var base := float(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK))
	if base <= 0.0:
		base = StoryDetailData.DEFAULT_CHAPTER_PRICE_INK
	if has_position(str(story.get("id", ""))):
		base = ceilf(base * (1.0 - StoryDetailData.STAKE_UNLOCK_DISCOUNT))
	return maxi(1, int(base))

func chapter_access(story: Dictionary, chapter: Dictionary) -> String:
	if int(chapter.get("price", 0)) <= 0:
		return "free"
	if store.is_unlocked(str(chapter.get("id", ""))):
		return "unlocked"
	return "locked"

func unlock_chapter(story: Dictionary, chapter: Dictionary) -> Dictionary:
	if chapter_access(story, chapter) != "locked":
		return {"ok": true, "message": "Chương này đã sẵn sàng để đọc."}
	return wallet.unlock_chapter_leaf(chapter, float(effective_chapter_price(story, chapter)))

func nft_points(story_id: String) -> float:
	var seen: Dictionary = {}
	var total := 0.0
	var positions: Array = wallet.story_staking_positions.duplicate()
	for position in wallet.story_staking_history:
		positions.append(position)
	for position in positions:
		var position_id := str(position.get("id", ""))
		if position_id.is_empty() or seen.has(position_id):
			continue
		if str(position.get("actor_id", "")) != CURRENT_ACCOUNT or str(position.get("story_id", "")) != story_id:
			continue
		seen[position_id] = true
		var amount := float(position.get("amount_leaf", 0.0))
		var days := int(position.get("duration_days", 1))
		total += float(position.get("nft_points_earned", staking.boost_score(amount, days)))
	return total

func owned_nft(story_id: String) -> Dictionary:
	for pass_item in store.passes:
		if str(pass_item.get("kind", "")) == "nft" and str(pass_item.get("story_id", "")) == story_id:
			return pass_item
	return {}

func stake_eligibility(story_id: String) -> Dictionary:
	return staking.can_stake_story(story_id)

func create_stake(story_id: String, amount_leaf: float, days: int) -> Dictionary:
	return staking.create_stake(story_id, amount_leaf, days, "reader", str(store.creator_author))

func purchase_nft(story_id: String) -> Dictionary:
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty() or not StoryDetailData.has_nft_drop(story_id):
		return {"ok": false, "message": "Truyện này chưa mở bán NFT phiên bản giới hạn."}
	if nft_points(story_id) < StoryDetailData.NFT_ALLOWLIST_POINTS:
		return {"ok": false, "message": "Bạn chưa đạt mốc Allowlist 500 điểm."}
	return wallet.purchase_story_nft_leaf(story, StoryDetailData.NFT_REFERENCE_PRICE_INK, nft_points(story_id))
