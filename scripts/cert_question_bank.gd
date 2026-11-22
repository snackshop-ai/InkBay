class_name TranslatorCertBank
extends RefCounted

# Ngân hàng đề Chứng chỉ Dịch giả theo từng cặp ngôn ngữ.
# Mỗi câu có 2 biến thể dùng chung nội dung: hỏi bản dịch đúng nhất, hoặc hỏi bản sai sắc thái.

const T = preload("res://scripts/translator_cert_types.gd")

const PAIR_EN := "en-vi"
const PAIR_ZH := "zh-vi"
const PAIR_JA := "ja-vi"
const PAIR_KO := "ko-vi"
const PAIR_FR := "fr-vi"


static func pairs() -> Array:
	return [
		{"code": PAIR_EN, "label": "Anh → Việt", "short": "EN→VI", "open": true, "note": "Giọng văn hiện đại, trinh thám và kỳ ảo."},
		{"code": PAIR_ZH, "label": "Trung → Việt", "short": "ZH→VI", "open": true, "note": "Tiên hiệp, cổ trang, đô thị."},
		{"code": PAIR_JA, "label": "Nhật → Việt", "short": "JA→VI", "open": true, "note": "Kính ngữ, khẩu khí học đường và trinh thám."},
		{"code": PAIR_KO, "label": "Hàn → Việt", "short": "KO→VI", "open": false, "note": "Chưa mở đề trong bản mô phỏng."},
		{"code": PAIR_FR, "label": "Pháp → Việt", "short": "FR→VI", "open": false, "note": "Chưa mở đề trong bản mô phỏng."}
	]


static func is_open(pair: String) -> bool:
	for entry in pairs():
		if str(entry.get("code", "")) == pair:
			return bool(entry.get("open", false))
	return false


static func pair_meta(pair: String) -> Dictionary:
	for entry in pairs():
		if str(entry.get("code", "")) == pair:
			return entry
	return {"code": pair, "label": T.pair_label(pair), "short": T.pair_short(pair), "open": false, "note": ""}


static func items_for(pair: String) -> Array:
	match pair:
		PAIR_EN:
			return _en_items()
		PAIR_ZH:
			return _zh_items()
		PAIR_JA:
			return _ja_items()
	return []


static func item_by_id(pair: String, item_id: String) -> Dictionary:
	for item in items_for(pair):
		if str(item.get("id", "")) == item_id:
			return item
	return {}


static func variants_for(item: Dictionary) -> Array:
	var options: Array = item.get("options", [])
	var prompt := "Bản dịch nào giữ đúng sắc thái và xưng hô nhất?"
	if str(item.get("part", "")) == T.PART_MACHINE:
		prompt = "Bản sửa nào đúng nhất?"
	return [
		{"id": "best", "prompt": prompt, "answer": int(item.get("best", 0)), "tag": "Chọn bản đúng"},
		{"id": "worst", "prompt": "Bản nào sai sắc thái hoặc còn lỗi dịch máy?", "answer": int(item.get("worst", 0)), "tag": "Chỉ ra bản lỗi"}
	]


static func _ctx(id: String, pair: String, genre: String, source: String, note: String, options: Array, best: int, worst: int, explain: String) -> Dictionary:
	return {
		"id": id, "pair": pair, "part": T.PART_CONTEXT, "genre": genre,
		"source": source, "note": note, "options": options,
		"best": best, "worst": worst, "explain": explain
	}


static func _mac(id: String, pair: String, genre: String, source: String, machine: String, options: Array, best: int, worst: int, explain: String) -> Dictionary:
	return {
		"id": id, "pair": pair, "part": T.PART_MACHINE, "genre": genre,
		"source": source, "machine": machine, "options": options,
		"best": best, "worst": worst, "explain": explain
	}


static func _pra(id: String, pair: String, title: String, genre: String, source: String, min_words: int, key_terms: Array, tone_terms: Array, guide: String) -> Dictionary:
	return {
		"id": id, "pair": pair, "part": T.PART_PRACTICE, "title": title, "genre": genre,
		"source": source, "min_words": min_words, "key_terms": key_terms,
		"tone_terms": tone_terms, "guide": guide
	}


static func _en_items() -> Array:
	return [
		_ctx("en_ctx_1", PAIR_EN, "Tiên hiệp",
			"The elder cupped his hands and said, \"This old one has failed you.\"",
			"Bậc trưởng bối nói với đệ tử, không khí trang trọng của môn phái.",
			["Lão phu đã phụ ngươi rồi.", "Ông già này có lỗi với bạn.", "Người lớn tuổi đã thất bại với bạn.", "Bậc trưởng bối đã thua bạn."],
			0, 2, "“Lão phu/ngươi” giữ đúng ngôi xưng cổ trang; “thất bại với bạn” là dịch máy và sai nghĩa."),
		_ctx("en_ctx_2", PAIR_EN, "Hiện đại",
			"\"Don't you dare look at me like that.\"",
			"Cãi vã giữa hai người từng thân, câu nói mang sắc thái giận dữ.",
			["Đừng có mà nhìn tôi kiểu đó.", "Bạn không dám nhìn tôi như vậy.", "Xin đừng nhìn em như thế.", "Đừng dám nhìn vào tôi giống như vậy."],
			0, 3, "“Don't you dare” là lời cảnh cáo, không phải phủ định “không dám”; bản cuối lặp cấu trúc máy."),
		_ctx("en_ctx_3", PAIR_EN, "Trinh thám",
			"You're barking up the wrong tree, detective.",
			"Nhân vật chính chế giễu một thám tử đang nghi sai người.",
			["Anh đang đi sai hướng rồi, thám tử ạ.", "Anh đang sủa nhầm cây đấy, thám tử.", "Anh đang tìm nhầm người, thám tử.", "Anh đang chặt nhầm cây, thám tử."],
			0, 1, "Thành ngữ phải chuyển nghĩa; “sủa nhầm cây” là dịch từng chữ và sai hình ảnh."),
		_ctx("en_ctx_4", PAIR_EN, "Kỳ ảo",
			"He was walking on thin ice and he knew it.",
			"Nhân vật đang ở thế nguy hiểm, tự nhận thức được điều đó.",
			["Hắn biết mình đang như đứng trên băng mỏng.", "Hắn đang đi trên băng mỏng và hắn biết điều đó.", "Hắn đang bước trên lớp băng mỏng và hắn biết nó.", "Hắn biết mình đang gặp nguy hiểm."],
			0, 2, "“and he knew it” phải thành “và hắn biết điều đó”; để “biết nó” là lỗi đại từ dịch máy."),
		_ctx("en_ctx_5", PAIR_EN, "Cổ trang",
			"\"Your Grace, the northern road is no longer safe,\" the messenger whispered.",
			"Sứ giả báo tin cho một nhân vật quyền quý trong triều.",
			["“Điện hạ, đường phía bắc không còn an toàn nữa,” sứ giả thì thầm.", "“Ân điển của ngài, con đường phía bắc không còn an toàn,” người đưa tin thì thầm.", "“Thưa ngài, đường phía bắc không còn an toàn,” sứ giả nói nhỏ.", "“Đức ngài, đường bắc đã hết an toàn,” sứ giả khẽ nói."],
			0, 1, "“Your Grace” là tước xưng “Điện hạ”; dịch “Ân điển của ngài” là chuyển nghĩa sai hoàn toàn."),
		_mac("en_mac_1", PAIR_EN, "Hiện đại",
			"She gave him a piece of her mind.",
			"Cô ấy đưa cho anh ta một mảnh tâm trí.",
			["Cô ấy đưa cho anh ta một mảnh tâm trí.", "Cô ấy thẳng thừng mắng anh ta một trận.", "Cô ấy chia sẻ suy nghĩ của mình cho anh ta.", "Cô ấy đưa anh ta một mảnh giấy ghi ý."],
			1, 0, "“Give someone a piece of your mind” là mắng thẳng; bản máy dịch từng từ nên vô nghĩa."),
		_mac("en_mac_2", PAIR_EN, "Kinh doanh",
			"The deal fell through at the last minute.",
			"Thỏa thuận đã rơi qua vào phút cuối.",
			["Thỏa thuận đã rơi qua vào phút cuối.", "Thương vụ đổ bể ngay phút chót.", "Thỏa thuận đã thất bại vào phút cuối.", "Giao kèo đã rơi xuống phút cuối."],
			1, 0, "“Fall through” là đổ bể; “rơi qua” là dịch máy từng chữ, sai nghĩa hoàn toàn."),
		_mac("en_mac_3", PAIR_EN, "Trinh thám",
			"He is a loose cannon on this case.",
			"Anh ta là một khẩu pháo lỏng lẻo trong vụ án này.",
			["Anh ta là một khẩu pháo lỏng lẻo trong vụ án này.", "Anh ta là kẻ khó lường, dễ gây chuyện trong vụ này.", "Anh ta là một người tự do trong vụ án này.", "Anh ta là người nóng tính trong vụ án này."],
			1, 0, "“Loose cannon” chỉ người khó kiểm soát, dễ gây họa; bản máy giữ nguyên hình ảnh khẩu pháo."),
		_pra("en_pra_1", PAIR_EN, "Ngọn hải đăng cuối bờ", "Kỳ ảo",
			"The lighthouse had been dark for three nights. On the fourth, Mira rowed out alone, her lantern tied to the bow with a strip of red cloth. The sea was flat as slate, and the fog pressed close enough to taste. She counted the strokes aloud, the way her father had taught her, and the counting kept the fear behind her teeth. When the tower rose out of the mist, its windows were open. Someone had lit a candle in the keeper's room. Mira shipped the oars, took the iron key from around her neck, and climbed. The door was already unlocked. On the table lay a logbook with her own name written on the last page, dated tomorrow.",
			80,
			["hải đăng", "đèn", "sương", "mái chèo", "chìa khóa", "nhật ký", "ngày mai"],
			["nàng", "cô", "cha", "bố"],
			"Giọng trầm, câu ngắn dồn dần; giữ hình ảnh biển, sương và cuốn nhật ký."),
		_pra("en_pra_2", PAIR_EN, "Phòng làm việc số bốn", "Trinh thám",
			"The office smelled of cold coffee and wet wool. Detective Renn set the file on the desk and turned it so I could read the name at the top. I did not touch it. Outside, a bus sighed at the corner and pulled away, and the room seemed to lean after it. \"You knew her,\" he said. It was not a question. I told him I had never seen the woman in my life, which was true in the way that all careful sentences are true. He wrote something down, slowly, and asked me to say it again.",
			80,
			["văn phòng", "cà phê", "hồ sơ", "tên", "xe buýt", "câu hỏi", "lặp lại"],
			["tôi", "anh ta", "cô ta"],
			"Giọng kể ngôi thứ nhất, lạnh và kìm nén; câu thoại phải dứt khoát."),
	]


static func _zh_items() -> Array:
	return [
		_ctx("zh_ctx_1", PAIR_ZH, "Tiên hiệp",
			"老者拱手道：「老朽辜负了你。」",
			"Trưởng lão nhận lỗi với hậu bối trong môn phái.",
			["Lão phu đã phụ ngươi rồi.", "Người già chắp tay nói: “Ông già này đã phụ lòng bạn.”", "Lão già chắp tay nói: “Người già đã thất bại với bạn.”", "Trưởng lão nói: “Ta đã bỏ rơi ngươi.”"],
			0, 2, "“老朽” là tự xưng khiêm nhượng của bậc lão; “thất bại với bạn” sai nghĩa và sai vai."),
		_ctx("zh_ctx_2", PAIR_ZH, "Cổ trang",
			"「放肆！」",
			"Bậc trên quát kẻ dưới dám vô lễ trước mặt mọi người.",
			["Láo xược!", "Buông thả!", "To gan!", "Thả lỏng đi!"],
			0, 1, "“放肆” là quát mắng vô lễ; “buông thả” là nghĩa từ điển, sai hoàn toàn ngữ cảnh."),
		_ctx("zh_ctx_3", PAIR_ZH, "Đô thị",
			"「你算什么东西？」",
			"Xung đột trong quán ăn, một bên khinh miệt đối phương.",
			["Ngươi là cái thá gì?", "Bạn tính là đồ vật gì?", "Anh nghĩ anh là ai?", "Ngươi được coi là gì?"],
			0, 1, "“什么东西” là lời miệt thị; dịch “đồ vật gì” là chuyển từng chữ, mất sắc thái."),
		_ctx("zh_ctx_4", PAIR_ZH, "Tiên hiệp",
			"「江湖险恶，你我都要小心。」",
			"Hai người lần đầu đồng hành, nhắc nhau về hiểm nguy ngoài giang hồ.",
			["Giang hồ hiểm ác, ngươi và ta đều phải cẩn thận.", "Sông hồ nguy hiểm, bạn và tôi đều phải cẩn thận.", "Chốn giang hồ hiểm ác, chúng ta phải cẩn trọng.", "Xã hội nguy hiểm, hai ta phải đề phòng."],
			0, 1, "“江湖” là giang hồ, không phải sông hồ; dịch từng chữ làm mất thể loại."),
		_ctx("zh_ctx_5", PAIR_ZH, "Cổ trang",
			"「在下林某，敢问阁下尊姓大名？」",
			"Lần gặp đầu giữa hai người lạ, một bên xưng danh theo lối khiêm nhường.",
			["Tại hạ họ Lâm, dám hỏi quý danh các hạ?", "Ở dưới họ Lâm, dám hỏi ngài tên lớn là gì?", "Tôi họ Lâm, xin hỏi anh tên gì?", "Kẻ hèn này họ Lâm, xin hỏi đại danh của ngài?"],
			0, 1, "“在下” là “tại hạ”; “ở dưới” là dịch từng chữ và phá vỡ lễ độ."),
		_mac("zh_mac_1", PAIR_ZH, "Đô thị",
			"他跑了三条街才追上我。",
			"Anh ta chạy ba con đường mới đuổi kịp tôi.",
			["Anh ta chạy ba con đường mới đuổi kịp tôi.", "Anh ta chạy qua ba dãy phố mới đuổi kịp tôi.", "Anh ta chạy ba đường mới bắt kịp tôi.", "Anh ta chạy ba con phố mới đuổi tôi."],
			1, 0, "“三条街” là ba dãy phố; “ba con đường” là dịch máy và sai đơn vị không gian."),
		_mac("zh_mac_2", PAIR_ZH, "Đô thị",
			"别给我装蒜。",
			"Đừng giả tỏi cho tôi.",
			["Đừng giả tỏi cho tôi.", "Đừng có giả vờ với tôi.", "Đừng tỏ ra ngây thơ với tôi.", "Đừng cho tôi tỏi giả."],
			1, 0, "“装蒜” là giả vờ; “giả tỏi” là dịch từng chữ, vô nghĩa trong tiếng Việt."),
		_mac("zh_mac_3", PAIR_ZH, "Trinh thám",
			"这件事有蹊跷。",
			"Chuyện này có kỳ quái.",
			["Chuyện này có kỳ quái.", "Chuyện này có uẩn khúc.", "Chuyện này có gì đó lạ.", "Chuyện này có đường tắt."],
			1, 0, "“有蹊跷” là có uẩn khúc, đáng ngờ; “có kỳ quái” là dịch máy, sai sắc thái."),
		_pra("zh_pra_1", PAIR_ZH, "Đêm mưa ở khách điếm", "Tiên hiệp",
			"夜雨落在青石板上，客栈的灯笼被风打得东倒西歪。沈砚把剑横在膝上，任雨水顺着斗笠滴进领口。掌柜探头看了一眼，又缩回去，把门闩轻轻落下。楼上传来一声极轻的咳嗽，像是有人把呼吸含在喉咙里。沈砚没有抬头，只把剑鞘往左挪了半寸。他知道，今夜来的人不是来喝酒的，也不是来投宿的。门外第三声马蹄停下时，他终于笑了。那不是笑，是刀要出鞘前的一口气。",
			90,
			["mưa", "đèn", "kiếm", "quán", "ho", "ngựa", "cười"],
			["hắn", "y", "chàng"],
			"Không khí lạnh, nhịp chậm; giữ nguyên hình ảnh khách điếm, vỏ kiếm và tiếng ngựa."),
		_pra("zh_pra_2", PAIR_ZH, "Người ở ga cuối", "Đô thị",
			"地铁到站时，车厢里只剩三个人。林晓把耳机摘下来，听见对面那个男人在数窗外的灯。他数得很慢，每数一盏就停顿一下，像在等谁回答。她本来不该开口，可还是问了：你在数什么？男人抬起头，眼神干净得让人心里发凉。他说，我在数还有几盏灯没灭。到下一站，灯全灭了。门开的时候，他先走了出去，背影和广告牌上的影子重叠了一瞬。林晓没有跟上去，她低头看手机，屏幕上多了一条陌生号码的短信：谢谢你没有跟来。",
			90,
			["tàu điện", "tai nghe", "đèn", "cửa", "điện thoại", "tin nhắn", "bóng"],
			["cô", "anh ta", "hắn"],
			"Giọng trinh thám đô thị, câu ngắn; giữ chi tiết đếm đèn và tin nhắn cuối."),
	]


static func _ja_items() -> Array:
	return [
		_ctx("ja_ctx_1", PAIR_JA, "Học đường",
			"先輩、お先に失礼します。",
			"Học sinh nói với đàn anh trong câu lạc bộ, cần giữ kính ngữ.",
			["Tiền bối, em xin phép về trước ạ.", "Người đi trước, tôi xin thất lễ đi trước.", "Anh/chị khóa trên, em về trước nhé.", "Tiền bối, tôi đi trước đây."],
			0, 1, "“先輩” là tiền bối; “người đi trước” là dịch từng chữ và mất lễ độ."),
		_ctx("ja_ctx_2", PAIR_JA, "Học đường",
			"「お前、何やってんだよ！」",
			"Bạn thân quát nhau trong giờ nghỉ, giọng nam thô và thân mật.",
			["Mày đang làm cái gì đấy hả!", "Bạn đang làm gì vậy!", "Ngươi, đang làm cái gì đó!", "Cậu làm gì thế hả!"],
			0, 2, "“お前/何やってんだよ” mang khẩu khí suồng sã; bản ba là dịch máy, sai hoàn toàn giọng."),
		_ctx("ja_ctx_3", PAIR_JA, "Đời thường",
			"猫の手も借りたいほど忙しい。",
			"Nhân vật than thở vì quá bận, câu nói mang hình ảnh thành ngữ.",
			["Bận đến mức chỉ muốn mượn cả tay mèo.", "Bận đến mức muốn vay bàn tay của mèo.", "Bận đến mức muốn mượn tay của con mèo.", "Bận rộn như mèo."],
			0, 3, "Thành ngữ Nhật phải giữ hình ảnh nhưng viết tự nhiên; “bận rộn như mèo” mất nghĩa."),
		_ctx("ja_ctx_4", PAIR_JA, "Đời thường",
			"「いらっしゃいませ。ご注文はお決まりでしょうか。」",
			"Nhân viên nhà hàng đón khách bằng kính ngữ.",
			["Chào mừng quý khách. Quý khách đã chọn món chưa ạ?", "Mời vào. Bạn đã quyết định gọi món chưa?", "Xin chào. Ngài gọi gì?", "Đến ạ. Đơn hàng của bạn đã quyết định chưa?"],
			0, 3, "Kính ngữ phải giữ được sắc thái phục vụ; “đến ạ” là dịch máy vô nghĩa."),
		_ctx("ja_ctx_5", PAIR_JA, "Đời thường",
			"彼は空気を読めない人だ。",
			"Nhận xét một người thiếu tinh ý trong giao tiếp.",
			["Anh ta là kẻ kém tinh ý.", "Anh ta là người không đọc được không khí.", "Anh ta là người không biết ý người khác.", "Anh ta là người thiếu tinh tế."],
			0, 1, "Tiếng Việt không dùng “đọc không khí”; đó là chuyển nghĩa từng chữ."),
		_mac("ja_mac_1", PAIR_JA, "Đời thường",
			"話がこじれた。",
			"Câu chuyện bị xoắn.",
			["Câu chuyện bị xoắn.", "Câu chuyện rối ren mất rồi.", "Cuộc nói chuyện bị rối.", "Câu chuyện bị xoắn lại."],
			1, 0, "“こじれる” là rối ren; “bị xoắn” là dịch máy từng chữ, sai nghĩa."),
		_mac("ja_mac_2", PAIR_JA, "Đời thường",
			"彼女は肚を決めた。",
			"Cô ấy đã quyết định bụng.",
			["Cô ấy đã quyết định bụng.", "Cô ấy đã hạ quyết tâm.", "Cô ấy đã quyết định.", "Cô ấy đã quyết bụng."],
			1, 0, "“肚を決める” là hạ quyết tâm; giữ chữ “bụng” là dịch máy."),
		_mac("ja_mac_3", PAIR_JA, "Đời thường",
			"今日は雨が降ったりやんだりしている。",
			"Hôm nay trời mưa rơi và dừng.",
			["Hôm nay trời mưa rơi và dừng.", "Hôm nay trời mưa lúc có lúc tạnh.", "Hôm nay mưa rồi tạnh.", "Hôm nay trời mưa và dừng lại."],
			1, 0, "“降ったりやんだり” là mưa lúc có lúc tạnh; bản máy bỏ mất cấu trúc lặp."),
		_pra("ja_pra_1", PAIR_JA, "Tiếng chuông thứ tư", "Kỳ ảo",
			"雪は夕方から降りはじめ、村の灯りを一つずつ消していった。トウマは納屋の戸を半分だけ開けて、白い息を細く吐いた。奥には古い自転車が一台、錆びた鎖で柱にくくりつけてある。誰かがそれを外そうとした跡があった。鎖の輪は、まるで爪で引っかいたように歪んでいた。彼は手袋をしたまま、その歪みを指でなぞった。遠くで鐘が鳴った。三つ、間をあけて、もう一つ。村の鐘は四つしか鳴らないはずだった。",
			90,
			["tuyết", "đèn", "chuồng", "xe đạp", "xích", "chuông", "làng"],
			["cậu", "hắn", "anh ta"],
			"Không khí lạnh và chậm; giữ chi tiết sợi xích bị cạy và tiếng chuông thứ tư."),
		_pra("ja_pra_2", PAIR_JA, "Sau giờ học", "Học đường",
			"放課後の教室は、窓を開けてもまだ熱を持っていた。ミナは黒板を消しながら、後ろの席で誰かが椅子を引く音を聞いた。振り返ると、ユウが窓辺に立って、消しゴムを指先で転がしている。何も言わないまま、二人のあいだを風が通っていった。やがて彼は、今日の放課後、一緒に帰らないかと、ほとんど聞こえない声で言った。ミナは黒板消しを置いて、うなずいた。夕日が床に長い影を伸ばしていた。",
			90,
			["lớp học", "cửa sổ", "bảng", "ghế", "gió", "hoàng hôn", "bóng"],
			["cô", "cậu", "anh"],
			"Giọng trong trẻo, tiết chế; giữ khoảng lặng giữa hai nhân vật và ánh hoàng hôn."),
	]
