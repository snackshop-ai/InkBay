class_name GetSuggestedChapterUnlockPrice
extends RefCounted

## Giá mở khóa khởi tạo của chương mới = giá của chương ngay trước đó.
## Đúng công thức previousChapter?.unlockPriceInk ?? 0: không suy ra từ giá mặc định
## của bộ truyện, không in thêm INK và không sửa giá chương cũ.


static func from_chapter(previous_chapter: Dictionary) -> int:
	return maxi(0, int(previous_chapter.get("unlock_price_ink", previous_chapter.get("price", 0))))


## Chương đứng ngay trước số chương đang chuẩn bị viết, dựa trên danh sách đã sắp xếp.
static func previous_of(chapters: Array, index: int) -> Dictionary:
	var previous: Dictionary = {}
	for raw in chapters:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = raw
		var chapter_index := int(chapter.get("index", 0))
		if chapter_index <= 0 or chapter_index >= index:
			continue
		if previous.is_empty() or chapter_index > int(previous.get("index", 0)):
			previous = chapter
	return previous


static func suggest(chapters: Array, index: int) -> int:
	return from_chapter(previous_of(chapters, index))


## Giá khởi tạo khi mở form viết chương: chương đã xuất bản giữ đúng giá hiện tại của nó,
## chương mới thì lấy giá của chương ngay trước (previousChapter?.unlockPriceInk ?? 0).
static func initial_for(chapters: Array, index: int, existing_chapter: Dictionary) -> int:
	if existing_chapter.is_empty():
		return suggest(chapters, index)
	return from_chapter(existing_chapter)
