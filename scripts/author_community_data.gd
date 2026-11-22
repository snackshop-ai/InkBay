class_name AuthorCommunityData
extends RefCounted

static func seed_posts(stories: Array) -> Array:
	var first: Dictionary = stories[0] if not stories.is_empty() else {"id": "story-1", "title": "Mùa gió qua hiên"}
	var second: Dictionary = stories[1] if stories.size() > 1 else first
	var third: Dictionary = stories[2] if stories.size() > 2 else first
	return [
		{
			"id": "community-a2", "kind": "announcement", "name": "Bạn", "role": "Tác giả",
			"story_id": str(first.get("id", "")), "story": str(first.get("title", "Tác phẩm")),
			"language": "all", "language_name": "Tất cả độc giả", "original": false, "chapter": 0,
			"time": "35 phút", "text": "Bản dịch tiếng Anh đã lên đến chương 8. Mình và Minh Anh thống nhất dùng ‘the tide mark’ cho dấu triều, để hình ảnh này nhất quán từ đầu truyện nhé.",
			"tag": "Cập nhật bản dịch", "likes": 42, "replies": [], "pinned": true, "hidden": false
		},
		{
			"id": "community-c1", "kind": "chapter", "name": "Minh Thư", "role": "Độc giả",
			"story_id": str(first.get("id", "")), "story": str(first.get("title", "Tác phẩm")),
			"language": "vi", "language_name": "Tiếng Việt", "original": true, "chapter": 5,
			"time": "52 phút", "text": "Chi tiết chiếc phong bì xanh ở cuối chương 5 làm mình nổi da gà. Tác giả có thể hé lộ thêm về người gửi ở chương sau không ạ?",
			"tag": "", "likes": 24, "replies": [], "pinned": false, "hidden": false
		},
		{
			"id": "community-c2", "kind": "discussion", "name": "Quỳnh Anh", "role": "Độc giả",
			"story_id": str(second.get("id", "")), "story": str(second.get("title", "Tác phẩm")),
			"language": "vi", "language_name": "Tiếng Việt", "original": true, "chapter": 0,
			"time": "2 giờ", "text": "Mọi người nghĩ nhân vật An đã biết bí mật từ chương 2 chưa? Mình đọc lại mới thấy câu ‘đừng mở cửa phía đông’ có vẻ là manh mối.",
			"tag": "", "likes": 11, "replies": [{"by": "Độc giả", "text": "Mình cũng nghi vậy, nhất là đoạn chiếc chìa khóa."}], "pinned": true, "hidden": false
		},
		{
			"id": "community-c3", "kind": "chapter", "name": "Minh Anh", "role": "Dịch giả",
			"story_id": str(first.get("id", "")), "story": str(first.get("title", "Tác phẩm")),
			"language": "en", "language_name": "Tiếng Anh", "original": false, "chapter": 7,
			"time": "4 giờ", "text": "Ở câu ‘mùi nắng cũ’, mình đang cân nhắc ‘the scent of yesterday’s sun’. Nếu tác giả muốn giữ sắc thái hoài niệm hay cảm giác ấm áp nhiều hơn, cho mình xin thêm ngữ cảnh nhé.",
			"tag": "", "likes": 7, "replies": [{"by": "Tác giả", "text": "Mình muốn giữ cảm giác hoài niệm, như mùi nắng còn vương trên áo cũ. Cảm ơn bạn đã hỏi kỹ!"}], "pinned": false, "hidden": false
		},
		{
			"id": "community-c4", "kind": "discussion", "name": "Góp ý bản địa ẩn danh", "role": "anonymous",
			"story_id": str(third.get("id", "")), "story": str(third.get("title", "Tác phẩm")),
			"language": "en", "language_name": "Tiếng Anh", "original": false, "chapter": 0,
			"time": "6 giờ", "text": "In chapter 3, the honorific sounds more formal than the relationship shown in the scene. Consider a warmer form of address. (Phản hồi từ phiên rà soát bản địa.)",
			"tag": "", "likes": 3, "replies": [], "pinned": false, "hidden": false
		},
		{
			"id": "community-a1", "kind": "announcement", "name": "Bạn", "role": "Tác giả",
			"story_id": str(second.get("id", "")), "story": str(second.get("title", "Tác phẩm")),
			"language": "vi", "language_name": "Tiếng Việt", "original": false, "chapter": 0,
			"time": "Hôm qua", "text": "Chương mới dự kiến lên vào tối thứ Sáu. Cảm ơn mọi người đã cùng mình đi qua những ngày mưa trong truyện!",
			"tag": "Lịch ra chương", "likes": 31, "replies": [{"by": "Độc giả", "text": "Mình chờ chương mới ạ!"}], "pinned": false, "hidden": false
		},
		{
			"id": "community-c5", "kind": "chapter", "name": "Gia Bảo", "role": "Độc giả",
			"story_id": str(second.get("id", "")), "story": str(second.get("title", "Tác phẩm")),
			"language": "vi", "language_name": "Tiếng Việt", "original": true, "chapter": 12,
			"time": "1 ngày", "text": "Nhịp truyện chậm mà cuốn, đoạn tả con hẻm đầy nắng đọc rất đã. Mong tác giả giữ chất đời thường này nhé!",
			"tag": "", "likes": 8, "replies": [{"by": "Tác giả", "text": "Cảm ơn bạn đã đọc và động viên mình. Mình sẽ giữ nhịp kể này ở các chương tới."}], "pinned": false, "hidden": false
		},
		{
			"id": "community-c6", "kind": "discussion", "name": "Hải Yến", "role": "Độc giả",
			"story_id": str(third.get("id", "")), "story": str(third.get("title", "Tác phẩm")),
			"language": "vi", "language_name": "Tiếng Việt", "original": true, "chapter": 0,
			"time": "2 ngày", "text": "Mình thích cách tác giả gieo manh mối nhỏ. Có ai lập sơ đồ các mốc thời gian chưa? Mình sẵn lòng cùng tổng hợp!",
			"tag": "", "likes": 15, "replies": [], "pinned": false, "hidden": false
		}
	]


static func seed_glossary(stories: Array) -> Array:
	var first: Dictionary = stories[0] if not stories.is_empty() else {"id": "story-1", "title": "Mùa gió qua hiên"}
	var second: Dictionary = stories[1] if stories.size() > 1 else first
	return [
		{"id": "term-1", "story_id": str(first.get("id", "")), "story": str(first.get("title", "Tác phẩm")), "source": "dấu triều", "proposal": "the tide mark", "context": "Chương 5 · chiếc phong bì xanh", "from": "Phản hồi bản địa ẩn danh", "status": "pending"},
		{"id": "term-2", "story_id": str(first.get("id", "")), "story": str(first.get("title", "Tác phẩm")), "source": "mùi nắng cũ", "proposal": "the scent of yesterday’s sun", "context": "Chương 7 · ký ức ở hiên nhà", "from": "Minh Anh · Dịch giả", "status": "pending"},
		{"id": "term-3", "story_id": str(second.get("id", "")), "story": str(second.get("title", "Tác phẩm")), "source": "chị Hai", "proposal": "big sister", "context": "Chương 3 · xưng hô trong gia đình", "from": "Phản hồi bản địa ẩn danh", "status": "acknowledged"},
		{"id": "term-4", "story_id": str(second.get("id", "")), "story": str(second.get("title", "Tác phẩm")), "source": "bến Mơ", "proposal": "Dreamwater Pier", "context": "Chương 1 · địa danh ven sông", "from": "Lan · Độc giả", "status": "pending"}
	]
