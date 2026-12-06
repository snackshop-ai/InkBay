extends RefCounted

# Fixture draft/preview mau chi dung cho TEST. Du lieu demo cua ung dung that
# (tac gia Ha Vu, danh sach truyen, mau tai len) da boc bo khoi production;
# cac smoke test van can ban mau co cau truc dat chuan nen giu o day.


static func comic_pages() -> Array:
	var tones := ["#6f5844", "#7a6350", "#5f6f66", "#8a6a52", "#6a5a72", "#7d6448", "#5c6a78", "#86704f", "#66544a", "#7b6a5c", "#586b5e", "#8a5c48"]
	var pages: Array = []
	for i in range(12):
		pages.append({
			"id": "page-%02d" % (i + 1),
			"label": "Trang %02d" % (i + 1),
			"width": 1080,
			"height": 1620,
			"size_kb": 1980.0 + float(i) * 36.0,
			"format": "PNG",
			"tone": tones[i]
		})
	return pages


# Chương editor chỉ thao tác vài trang, khác bản mẫu publish 12 trang.
static func chapter_comic_pages() -> Array:
	return comic_pages().slice(0, 3)


# --- Publish flow (PublishStoryEngine.empty_draft) ---

static func publish_novel_draft() -> Dictionary:
	var draft := PublishStoryEngine.empty_draft(PublishStoryEngine.NOVEL)
	draft["title"] = "Ngọn Đèn Bên Cửa Sông"
	draft["synopsis"] = "Một người giữ đèn biển trở về làng chài sau mười năm xa cách, tìm lại người em gái đã mất tích trong đêm bão và chọn ở lại để thắp sáng con đường về cho những con thuyền cuối cùng."
	draft["genre"] = "Đô Thị / Đời Thường"
	draft["chapter_title"] = "Chương 1: Người giữ đèn trở về"
	draft["chapter_body"] = "Trời chưa sáng hẳn, ngọn đèn trên cửa sông vẫn còn run rẩy. Ông lão kéo chiếc áo dạ lên cổ, bước ra bậc đá ướt và nhìn về phía biển, nơi những con thuyền cuối cùng đang chậm rãi tìm đường vào bờ.\n\nMười năm trước, cũng trong một đêm bão như thế, em gái ông đã rời làng và không bao giờ trở lại. Ông giữ ngọn đèn ấy mỗi đêm, không chỉ để dẫn thuyền mà còn để nhắc mình rằng vẫn còn một người đang ở đâu đó ngoài kia.\n\nHôm nay, có tiếng chân nhẹ bước lên bậc đá sau lưng ông. Ông không quay lại, chỉ siết chặt tay vào lan can sắt lạnh và hỏi khẽ: Đi đường xa vậy, con có mệt không?"
	return draft


static func publish_comic_draft() -> Dictionary:
	var draft := PublishStoryEngine.empty_draft(PublishStoryEngine.COMIC)
	draft["title"] = "Tiệm Sách Bên Dòng Kênh"
	draft["synopsis"] = "Cô gái trẻ nhận lại tiệm sách cũ của bà ngoại bên dòng kênh, dần khám phá những lá thư chưa gửi và mở lại cánh cửa cho cả khu phố sau nhiều năm im lặng."
	draft["genre"] = "Đô Thị / Đời Thường"
	draft["comic_chapter_title"] = "Chương 1: Cánh cửa gỗ bên kênh"
	draft["comic_images"] = comic_pages()
	return draft


# --- Chapter editor (ChapterEditorTypes.blank_draft) ---

static func editor_novel_draft(story: Dictionary, previous_chapter: Dictionary, index: int) -> Dictionary:
	var draft: Dictionary = ChapterEditorTypes.blank_draft(story, previous_chapter, index)
	draft["title"] = "Chương %d: Hải triều đêm" % maxi(1, index)
	draft["story_status_choice"] = "Đang ra"
	draft["body_text"] = "Gió đổi hướng từ lúc tảng sáng, mang theo mùi muối mặn và rong rêu chết dạt đầy mép nước. Cô gạt mái tóc khỏi mặt, bước qua chiếc thuyền nan úp ngược để ra tới đỉnh doi cát.\n\nNgọn hải đăng phía xa nhấp nháy hai nhịp ngắn, rồi chìm hẳn vào màn sương xám. Đó là mật hiệu họ đã thống nhất từ mùa bão năm ngoái: an toàn, cứ tiến lên.\n\nCô siết quai đèn bão trong tay và đi về phía bóng tối đang thở ngoài cửa biển."
	return draft


static func editor_comic_draft(story: Dictionary, previous_chapter: Dictionary, index: int) -> Dictionary:
	var draft: Dictionary = ChapterEditorTypes.blank_draft(story, previous_chapter, index)
	draft["title"] = "Chương %d: Cánh cửa gỗ" % maxi(1, index)
	draft["story_status_choice"] = "Đang ra"
	draft["images"] = chapter_comic_pages()
	return draft
