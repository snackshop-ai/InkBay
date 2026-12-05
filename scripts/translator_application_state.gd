class_name TranslatorApplicationState
extends RefCounted

const MIN_SAMPLE_WORDS := 120

static func new_draft(post: Dictionary) -> Dictionary:
	var default_genre := "Trinh thám / Kinh dị"
	var story_name := str(post.get("story_title", "")).to_lower()
	if story_name.contains("hạ") or story_name.contains("mưa"):
		default_genre = "Đô thị / Hiện đại"
	elif story_name.contains("học viện") or story_name.contains("bóng"):
		default_genre = "Light Novel / Fantasy"
	return {
		"step": 0,
		"pen_name": "",
		"native_language": "Tiếng Việt",
		"source_languages": ["Tiếng Anh"],
		"proficiency": "Thành thạo",
		"genres": [default_genre],
		"experience": "1–3 năm",
		"portfolio_url": "",
		"sample_index": 0,
		"sample_translation": "",
		"glossary_notes": "",
		"weekly_chapters": "2 chương/tuần",
		"average_words": "2.000–3.000 từ",
		"acknowledgements": [false, false, false]
	}

static func validate_step(draft: Dictionary, step: int) -> Dictionary:
	var errors := {}
	match step:
		0:
			var pen_name := str(draft.get("pen_name", "")).strip_edges()
			if pen_name.length() < 2 or pen_name.length() > 30:
				errors["pen_name"] = "Bút danh cần từ 2 đến 30 ký tự."
			if str(draft.get("native_language", "")).is_empty():
				errors["native_language"] = "Hãy chọn ngôn ngữ bản địa."
			if draft.get("source_languages", []).is_empty():
				errors["source_languages"] = "Chọn ít nhất một ngôn ngữ nguồn."
			if str(draft.get("proficiency", "")).is_empty():
				errors["proficiency"] = "Hãy chọn mức thành thạo."
		1:
			var genres: Array = draft.get("genres", [])
			if genres.is_empty() or genres.size() > 3:
				errors["genres"] = "Chọn từ 1 đến 3 thể loại sở trường."
			if word_count(str(draft.get("sample_translation", ""))) < MIN_SAMPLE_WORDS:
				errors["sample_translation"] = "Bản dịch thử cần tối thiểu %d từ." % MIN_SAMPLE_WORDS
		2:
			# Bước kế hoạch ra chương: dịch giả chỉ chọn nhịp độ và độ dài.
			# Tỷ lệ chia và giá mở khóa do tác giả đặt trong tin tuyển.
			pass
	return errors

static func word_count(text: String) -> int:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return 0
	var count := 0
	for word in cleaned.split(" ", false):
		if not word.strip_edges().is_empty():
			count += 1
	return count

static func character_count(text: String) -> int:
	return text.length()

static func all_acknowledged(draft: Dictionary) -> bool:
	var acknowledgements: Array = draft.get("acknowledgements", [])
	if acknowledgements.size() != 3:
		return false
	for accepted in acknowledgements:
		if not bool(accepted):
			return false
	return true
