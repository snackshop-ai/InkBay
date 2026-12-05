class_name AuthorTranslationData
extends RefCounted

static func seed(_store: NetStore, _author: String) -> Dictionary:
	return {"jobs": [], "applications": [], "translations": [], "seeded": false}

static func excerpt_from_story(store: NetStore, story_id: String) -> String:
	var gathered := ""
	for chapter in store.chapters_of(story_id):
		for paragraph in chapter.get("body", []):
			if not gathered.is_empty():
				gathered += "\n\n"
			gathered += str(paragraph)
			if count_words(gathered) >= 220:
				return trim_words(gathered, 300)
	return trim_words(gathered, 300)

static func count_words(text: String) -> int:
	var count := 0
	var normalized := text.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	for word in normalized.strip_edges().split(" ", false):
		if not word.strip_edges().is_empty():
			count += 1
	return count

static func trim_words(text: String, max_words: int) -> String:
	var words := text.strip_edges().split(" ", false)
	if words.size() <= max_words:
		return text
	return " ".join(words.slice(0, max_words))