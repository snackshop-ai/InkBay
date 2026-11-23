extends RefCounted

## Dữ liệu mẫu tiếng Việt cho phòng chat cộng đồng theo từng bộ truyện.
## Mỗi phòng có thông báo ghim của tác giả, hội thoại hằng ngày và danh sách
## thành viên mẫu. Không có phần thưởng INK nào được tạo ở đây.

const TYPES := preload("res://scripts/story_chat_types.gd")

const FAN_NAMES := ["Minh Thư", "Quang Dũng", "Thảo Vy", "Hoài Nam", "Lan Chi", "Gia Bảo", "Hải Yến", "Duy Võ"]

const FAN_TEXTS := [
	"Chương mới đọc xong mà vẫn còn vương, mình phải quay lại đọc đoạn cuối thêm lần nữa.",
	"Cho mình hỏi nhỏ: chi tiết ở đầu chương trước có phải là manh mối cho chương sau không ạ?",
	"Cảm ơn tác giả vì một chương rất chắc tay. Nhịp truyện chậm mà vẫn giữ được sức căng.",
	"Mình thích cách xưng hô giữa hai nhân vật ở chương này, nghe rất tự nhiên và đúng quan hệ.",
	"Ai đang đọc bản dịch thì cho mình hỏi câu thoại cuối chương được chuyển thế nào với ạ?",
	"Đọc xong phần này mình mới thấy mấy chi tiết nhỏ ở chương 2 đều có lý do, tác giả gài kỹ thật."
]

const SEED_BY_STORY := {
	"s1": [
		{
			"name": "Hạ Vũ", "sender_id": "author_havu", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 185,
			"text": "Tối thứ Sáu tuần này mình lên chương 7 — chương cuối của hồi “Dấu triều”. Cảm ơn cả nhà đã kiên nhẫn chờ cùng Hà. Mình sẽ ghim lịch ở đây nếu có thay đổi.",
			"pinned": true
		},
		{
			"name": "Ngọc Hân", "sender_id": "reader_demo", "role": TYPES.ROLE_READER, "minutes_ago": 96,
			"text": "Mình vừa đọc lại chương 2. Chi tiết đôi giày ướt của người đàn ông làm mình để ý: anh ta đến từ phía bến tàu, nhưng áo lại có mùi mưa ở một nơi rất xa."
		},
		{
			"name": "Hạ Vũ", "sender_id": "author_havu", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 88,
			"text": "Đúng hướng rồi. Mình cố ý để mùi mưa lệch với bến tàu vì người đó đã đi qua một vùng khác trước khi về thị trấn. Chi tiết này sẽ quay lại ở hồi sau.",
			"reply_to_index": 1
		},
		{
			"name": "Minh Anh", "sender_id": "translator_minhanh", "role": TYPES.ROLE_TRANSLATOR, "minutes_ago": 70,
			"text": "Bản tiếng Anh chương 4 đã lên. Mình giữ “the tide mark” cho “dấu triều” để hình ảnh xuyên suốt từ đầu truyện, cả nhà đọc bản dịch thấy có tự nhiên không?"
		},
		{
			"name": "Minh Thư", "sender_id": "chat_minhthu", "role": TYPES.ROLE_READER, "minutes_ago": 54,
			"text": "Chương 5 kết thúc đúng lúc mình chuẩn bị đi ngủ, giờ thì không ngủ được nữa. Câu cuối chương ám ảnh thật."
		},
		{
			"name": "Hạ Vũ", "sender_id": "author_havu", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 38,
			"text": "Mai mình sẽ trả lời các câu hỏi về nhân vật người cha ở đây nhé. Bạn nào muốn hỏi trước thì để lại trong phòng, mình đọc hết.",
			"reply_to_index": 4
		},
		{
			"name": "Quang Dũng", "sender_id": "chat_quangdung", "role": TYPES.ROLE_READER, "minutes_ago": 16,
			"text": "Có ai để ý chi tiết chiếc đồng hồ dừng ở 4 giờ 12 trong ảnh bìa không? Mình vừa đối chiếu với chương 3 thấy trùng đúng lúc Hà xuống xe."
		}
	],
	"s2": [
		{
			"name": "Trần Mộc", "sender_id": "author_tranmoc", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 240,
			"text": "Chương mới dự kiến lên tối thứ Năm. Hồi này mình viết chậm hơn một chút để giữ đúng nhịp mùa mưa của truyện, cả nhà chờ mình nhé.",
			"pinned": true
		},
		{
			"name": "Thảo Vy", "sender_id": "chat_thaovy", "role": TYPES.ROLE_READER, "minutes_ago": 120,
			"text": "Đoạn An đứng chờ ở hiên nhà trong chương 3 đọc mà nghe được cả tiếng mưa. Mình thích cách tác giả tả im lặng hơn tả lời thoại."
		},
		{
			"name": "Trần Mộc", "sender_id": "author_tranmoc", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 105,
			"text": "Cảm ơn bạn. Mình cố ý để khoảng lặng dài hơn ở các cảnh đó, vì nhân vật chưa nói được điều cô ấy muốn nói.",
			"reply_to_index": 1
		},
		{
			"name": "Hoài Nam", "sender_id": "chat_hoainam", "role": TYPES.ROLE_READER, "minutes_ago": 58,
			"text": "Mọi người nghĩ chi tiết lá thư chưa gửi ở chương 2 có liên quan đến cái kết không? Mình sợ tác giả lại làm mình khóc lần nữa."
		},
		{
			"name": "Lan Chi", "sender_id": "chat_lanchi", "role": TYPES.ROLE_READER, "minutes_ago": 22,
			"text": "Mình đọc bản gốc trước rồi mới đọc bản dịch, thấy giọng kể được giữ rất ổn. Mong chương sau ra đúng hẹn!"
		}
	],
	"s4": [
		{
			"name": "Đỗ Nam", "sender_id": "author_donam", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 300,
			"text": "Truyện đăng lại theo thoả thuận với tác giả gốc trên Web2. Link, bút danh tác giả gốc và ghi chú đối chiếu nằm ở đầu trang truyện; mọi người xem trước khi góp ý nhé.",
			"pinned": true
		},
		{
			"name": "Ngọc Hân", "sender_id": "reader_demo", "role": TYPES.ROLE_READER, "minutes_ago": 130,
			"text": "Mình đã mở link gốc để đối chiếu, thấy phần chú thích nguồn ghi rất rõ. Cách công khai thế này giúp người đọc yên tâm hơn nhiều."
		},
		{
			"name": "Đỗ Nam", "sender_id": "author_donam", "role": TYPES.ROLE_AUTHOR, "minutes_ago": 110,
			"text": "Cảm ơn bạn. Nếu thấy chỗ nào lệch với bản gốc trên Web2, mọi người để lại chương và đoạn cụ thể để mình đối chiếu.",
			"reply_to_index": 1
		},
		{
			"name": "Hải Yến", "sender_id": "chat_haiyen", "role": TYPES.ROLE_READER, "minutes_ago": 48,
			"text": "Chương 2 giữ được không khí quán trà rất đúng với bản gốc. Mình thích cả phần ghi chú đối chiếu ở đầu truyện."
		}
	]
}


static func seed_room(story: Dictionary, author_id: String, now_min: int) -> Dictionary:
	var story_id := str(story.get("id", "story"))
	var raw: Array = _raw_messages(story, author_id)
	var prefix := "%s-chat" % story_id
	var messages: Array = []
	for index in raw.size():
		var entry: Dictionary = (raw[index] as Dictionary).duplicate(true)
		entry["id"] = "%s-m%d" % [prefix, index + 1]
		entry["story_id"] = story_id
		entry["at_minute"] = now_min - int(entry.get("minutes_ago", 30))
		entry.erase("minutes_ago")
		var reply_index := int(entry.get("reply_to_index", -1))
		entry.erase("reply_to_index")
		entry["reply_to"] = ""
		if reply_index >= 0 and reply_index < messages.size():
			entry["reply_to"] = str((messages[reply_index] as Dictionary).get("id", ""))
		entry["pinned"] = bool(entry.get("pinned", false))
		messages.append(entry)
	if not messages.is_empty():
		var has_pinned := false
		for message in messages:
			if bool((message as Dictionary).get("pinned", false)):
				has_pinned = true
				break
		if not has_pinned:
			(messages[0] as Dictionary)["pinned"] = true
	var members := _members_for(story, author_id, messages)
	return {
		"story_id": story_id,
		"story_title": str(story.get("title", "Tác phẩm")),
		"story_author": str(story.get("author", "Tác giả")),
		"author_id": author_id,
		"origin": str(story.get("origin", "ORIGINAL_CREATION")),
		"messages": messages,
		"members": members,
		"member_count": _base_members(story_id),
		"active_today": _base_active(story_id),
		"last_active_day": floori(float(now_min) / 1440.0),
		"next_seq": messages.size() + 1
	}


static func fan_sender(index: int) -> Dictionary:
	var name := str(FAN_NAMES[posmod(index, FAN_NAMES.size())])
	return {
		"id": TYPES.account_id_for_name(name),
		"name": name,
		"role": TYPES.ROLE_READER
	}


static func fan_text(index: int) -> String:
	return str(FAN_TEXTS[posmod(index, FAN_TEXTS.size())])


static func _raw_messages(story: Dictionary, author_id: String) -> Array:
	var story_id := str(story.get("id", ""))
	if SEED_BY_STORY.has(story_id):
		var custom: Array = []
		for entry in SEED_BY_STORY[story_id]:
			custom.append((entry as Dictionary).duplicate(true))
		for entry in custom:
			var message: Dictionary = entry
			if str(message.get("sender_id", "")) == author_id or str(message.get("role", "")) == TYPES.ROLE_AUTHOR:
				message["sender_id"] = author_id
				message["name"] = str(story.get("author", message.get("name", "Tác giả")))
		return custom
	var title := str(story.get("title", "Tác phẩm"))
	var author := str(story.get("author", "Tác giả"))
	var translator := _first_translator_name(story)
	var welcome := "Chào mừng mọi người đến phòng của “%s”. Mình sẽ ghim lịch ra chương và trả lời câu hỏi về nội dung ở đây." % title
	var reader_one := "Mình vừa đọc lại phần mở đầu của “%s”. Không khí truyện rất riêng, càng đọc lại càng thấy nhiều chi tiết nhỏ được gài sẵn." % title
	var author_reply := "Cảm ơn bạn đã đọc kỹ. Những chi tiết đó sẽ được nối lại ở các chương sau, mình cố ý để chúng xuất hiện thật nhẹ trước."
	var reader_two := "Có ai muốn cùng lập sổ tay manh mối cho bộ này không? Mình có thể tổng hợp theo từng chương rồi ghim lại để cả nhà cùng đối chiếu."
	var translator_text := "Mình đang giữ đúng giọng kể gốc và sẽ hỏi tác giả trước khi chốt các từ khoá riêng của truyện. Bạn đọc bản dịch thấy chỗ nào chưa tự nhiên thì để lại giúp mình nhé."
	var reader_three := "Đọc xong chương mới mình phải quay lại chương trước để kiểm tra một chi tiết. Tác giả gài kỹ thật, mong chương sau ra đúng hẹn!"
	var messages: Array = [
		{"name": author, "sender_id": author_id, "role": TYPES.ROLE_AUTHOR, "minutes_ago": 210, "text": welcome, "pinned": true},
		{"name": "Ngọc Hân", "sender_id": "reader_demo", "role": TYPES.ROLE_READER, "minutes_ago": 118, "text": reader_one},
		{"name": author, "sender_id": author_id, "role": TYPES.ROLE_AUTHOR, "minutes_ago": 104, "text": author_reply, "reply_to_index": 1},
		{"name": "Minh Thư", "sender_id": "chat_minhthu", "role": TYPES.ROLE_READER, "minutes_ago": 64, "text": reader_two}
	]
	if not translator.is_empty():
		messages.append({
			"name": translator,
			"sender_id": TYPES.account_id_for_name(translator),
			"role": TYPES.ROLE_TRANSLATOR,
			"minutes_ago": 40,
			"text": translator_text
		})
	messages.append({"name": "Quang Dũng", "sender_id": "chat_quangdung", "role": TYPES.ROLE_READER, "minutes_ago": 18, "text": reader_three})
	return messages


static func _first_translator_name(story: Dictionary) -> String:
	for language in story.get("translator_languages", []):
		var name := str((language as Dictionary).get("translator", ""))
		if not name.is_empty():
			return name
	return ""


static func _members_for(_story: Dictionary, _author_id: String, messages: Array) -> Array:
	var members: Array = []
	var seen: Dictionary = {}
	for message in messages:
		var entry: Dictionary = message
		var sender_id := str(entry.get("sender_id", ""))
		if sender_id.is_empty() or seen.has(sender_id):
			continue
		seen[sender_id] = true
		members.append({
			"id": sender_id,
			"name": str(entry.get("name", "Thành viên")),
			"role": TYPES.normalize_role(entry.get("role", TYPES.ROLE_READER))
		})
	return members


static func _base_members(story_id: String) -> int:
	match story_id:
		"s1": return 128
		"s2": return 86
		"s3": return 54
		"s4": return 64
		"s5": return 143
		"s6": return 210
		"s7": return 47
		"s8": return 73
		_: return 50 + absi(story_id.hash()) % 120


static func _base_active(story_id: String) -> int:
	match story_id:
		"s1": return 37
		"s2": return 22
		"s3": return 13
		"s4": return 9
		"s5": return 41
		"s6": return 66
		"s7": return 11
		"s8": return 18
		_: return 8 + absi(story_id.hash()) % 40