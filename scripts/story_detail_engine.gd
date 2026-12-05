class_name StoryDetailEngine
extends RefCounted

const CURRENT_ACCOUNT := StoryStakingData.CURRENT_ACCOUNT

const LANGUAGE_NAMES := {
	"vi": "Tiếng Việt",
	"en": "English",
	"ja": "日本語",
	"ko": "한국어",
	"es": "Español",
	"fr": "Français",
	"th": "ไทย",
	"zh": "中文"
}

var store: Variant
var wallet: WalletState
var staking: StoryStakingEngine

func initialize(p_store: Variant, p_wallet: WalletState, p_staking: StoryStakingEngine) -> void:
	store = p_store
	wallet = p_wallet
	staking = p_staking


func format_code(story: Dictionary) -> String:
	return "COMIC" if str(story.get("format", "NOVEL")).to_upper() == "COMIC" else "NOVEL"


func format_label(story: Dictionary) -> String:
	return "Truyện tranh" if format_code(story) == "COMIC" else "Truyện chữ"


func source_language_code(story: Dictionary) -> String:
	var code := str(story.get("source_language", "vi")).to_lower()
	return code if not code.is_empty() else "vi"


func source_language_label(story: Dictionary) -> String:
	var code := source_language_code(story)
	return str(LANGUAGE_NAMES.get(code, code.to_upper()))


func translation_count(story_id: String) -> int:
	var count := 0
	for edition in editions_for_story(story_id):
		if not bool(edition.get("is_original", false)):
			count += 1
	return count


func translation_count_label(story_id: String) -> String:
	var count := translation_count(story_id)
	return "Chưa có bản dịch" if count <= 0 else "%d bản dịch" % count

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
		if code == "vi" or str(language.get("status", "")) != "Đã xuất bản" or not _has_published_author_translation(story_id, code):
			continue
		var count := _translation_chapter_count(story_id, code, language, source_chapters.size())
		var translated_chapters: Array = []
		for index in mini(count, source_chapters.size()):
			var chapter: Dictionary = source_chapters[index].duplicate(true)
			chapter["edition_code"] = code
			chapter["edition_name"] = str(language.get("name", code.to_upper()))
			var chapter_index := int(chapter.get("index", index + 1))
			chapter["title"] = StoryDetailData.translation_title(story_id, code, chapter_index, str(chapter.get("title", "Chương mới")))
			var stored := ""
			if store != null and store.has_method("translator_chapter_text"):
				stored = str(store.translator_chapter_text(story_id, code, chapter_index))
			if not stored.strip_edges().is_empty():
				chapter["body"] = _paragraphs(stored)
				chapter["translated"] = true
			else:
				var translated_body := StoryDetailData.translation_body(story_id, code, chapter_index)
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


func _has_published_author_translation(story_id: String, language_code: String) -> bool:
	if store == null or not store.has_method("translator_author_translations"):
		return false
	var wanted := language_code.strip_edges().to_lower()
	var author_translation_status := ""
	for raw in store.translator_author_translations():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var translation: Dictionary = raw
		var code := str(translation.get("code", translation.get("target_language", ""))).strip_edges().to_lower()
		if str(translation.get("story_id", "")) != story_id or code != wanted:
			continue
		author_translation_status = str(translation.get("status", "Đã xuất bản"))
	return author_translation_status in ["Đã xuất bản", "Đang theo dõi chất lượng"]

func _paragraphs(text: String) -> Array:
	var out: Array = []
	for raw in text.replace("\r\n", "\n").split("\n", false):
		var line := str(raw).strip_edges()
		if not line.is_empty():
			out.append(line)
	return out


func _translation_chapter_count(story_id: String, code: String, language: Dictionary, source_count: int) -> int:
	var wanted := code.strip_edges().to_lower()
	var count := int(language.get("chapters", language.get("chapters_done", 0)))
	if count <= 0:
		for translation in store.translator_author_translations():
			if str(translation.get("story_id", "")) == story_id and str(translation.get("code", "")).strip_edges().to_lower() == wanted:
				count = int(translation.get("chapters", translation.get("chapters_done", 0)))
				break
	if count <= 0:
		count = StoryDetailData.translation_chapter_count(story_id, wanted)
	for project in store.translator_projects():
		if str(project.get("story_id", "")) != story_id:
			continue
		if str(project.get("code", "")).strip_edges().to_lower() != wanted:
			continue
		count = maxi(count, int(project.get("chapters_done", 0)))
		break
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
	var chapter_price := int(chapter.get("price", chapter.get("unlock_price_ink", 0)))
	if chapter_price <= 0:
		return 0
	var base := float(chapter_price)
	# Chương do tác giả tự đặt giá (price_source = "chapter") giữ đúng giá đó;
	# chương mẫu cũ vẫn theo giá mặc định của bộ truyện.
	if str(chapter.get("price_source", "")) != "chapter":
		base = float(story.get("default_chapter_price_leaf", StoryDetailData.DEFAULT_CHAPTER_PRICE_INK))
		if base <= 0.0:
			base = StoryDetailData.DEFAULT_CHAPTER_PRICE_INK
	if has_position(str(story.get("id", ""))):
		base = ceilf(base * (1.0 - StoryDetailData.STAKE_UNLOCK_DISCOUNT))
	return maxi(1, int(base))

func chapter_access(story: Dictionary, chapter: Dictionary) -> String:
	if store != null and store.has_method("is_story_author") and bool(store.call("is_story_author", story)):
		return "author"
	if int(chapter.get("price", 0)) <= 0:
		return "free"
	if store.is_unlocked(str(chapter.get("id", ""))):
		return "unlocked"
	return "locked"

func unlock_chapter(story: Dictionary, chapter: Dictionary) -> Dictionary:
	if chapter_access(story, chapter) != "locked":
		return {"ok": true, "message": "Chương này đã sẵn sàng để đọc."}
	return wallet.unlock_chapter_leaf(chapter, float(effective_chapter_price(story, chapter)))

func stake_eligibility(story_id: String) -> Dictionary:
	return staking.can_stake_story(story_id)

func create_stake(story_id: String, amount_leaf: float, days: int) -> Dictionary:
	return staking.create_stake(story_id, amount_leaf, days, "reader", str(store.creator_author))

