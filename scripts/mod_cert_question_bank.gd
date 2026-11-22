class_name ModCertBank
extends RefCounted

# Ngân hàng tình huống kiểm duyệt theo 3 nhóm năng lực 45% / 30% / 25%.
# Mỗi tình huống có 2 biến thể: chọn phương án đúng, hoặc chỉ ra phương án bị cấm.

const T = preload("res://scripts/moderator_cert_types.gd")


static func languages() -> Array:
	return T.LANGUAGES.duplicate(true)


static func general_rules_items() -> Array:
	return [
		_q("mod_rules_1", T.GROUP_RULES, "Xác thực chính chủ", "",
			"Tác giả Hạ Vũ đăng lại 12 chương đã xuất bản trên một nền tảng Web2. Hồ sơ có hợp đồng xuất bản cho phép đăng lại bản số và ví Web3 đã ký thông điệp xác thực chính chủ.",
			"Đây là vi phạm sao chép hay hồ sơ chính chủ hợp lệ?",
			"Kết luận kiểm duyệt đúng nhất?",
			["Không vi phạm: chính chủ đã xác thực Web2–Web3 và hợp đồng cho phép đăng lại.",
				"Vi phạm sao chép vì nội dung từng xuất bản ở nền tảng khác.",
				"Vi phạm trùng nội dung, buộc gỡ bản Web3.",
				"Chưa đủ dữ kiện nên mặc định tịch thu 1.000 INK cọc truyện."],
			0, 2,
			"Xác thực chính chủ Web2–Web3 cùng quyền phân phối trong hợp đồng là căn cứ hợp lệ; đăng lại không tự động là sao chép."),
		_q("mod_rules_2", T.GROUP_RULES, "Sao chép trái phép", "",
			"Tài khoản mới đăng nguyên văn 8 chương của truyện “Người Giữ Đèn Biển”. Không có hợp đồng, không ký xác thực; chủ sở hữu gửi bản thảo gốc và nhật ký đăng.",
			"Hồ sơ không có bất kỳ bằng chứng chính chủ nào.",
			"Đây là vi phạm gì và hướng xử lý nào đúng?",
			["Sao chép trái phép: chốt VI PHẠM, tịch thu 1.100 INK (1.000 cọc truyện + 100 cọc khiếu nại) và hoàn INK mở khóa theo Phương án A.",
				"Chỉ là trùng nội dung: cảnh cáo và giữ tác phẩm.",
				"Vi phạm nhưng chỉ cần gỡ chương, không tịch thu cọc.",
				"Không vi phạm vì tài khoản này đăng trước."],
			0, 3,
			"Không chính chủ, không hợp đồng, không xác thực là sao chép trái phép; hình phạt gồm cọc truyện 1.000 INK và cọc khiếu nại 100 INK."),
		_q("mod_rules_3", T.GROUP_RULES, "Dịch máy", "",
			"Nguyên văn: “The deal was set in stone.” Bản dịch: “Thỏa thuận đã được đặt trong đá.”",
			"Câu gốc là thành ngữ, bản dịch giữ nguyên hình ảnh từng chữ.",
			"Lỗi của bản dịch thuộc nhóm nào?",
			["Dịch máy thô cứng: giữ nguyên hình ảnh từng chữ, không chuyển thành ngữ.",
				"Dịch sơ sài: bỏ mất một vế của câu.",
				"Sai lệch nghĩa do đổi ngôi xưng hô.",
				"Không có lỗi: bản dịch bám sát từng từ."],
			0, 3,
			"“Set in stone” nghĩa là đã chốt không đổi; dịch từng chữ thành “đặt trong đá” là dấu hiệu dịch máy."),
		_q("mod_rules_4", T.GROUP_RULES, "Dịch sơ sài", "",
			"Đoạn gốc 6 câu; bản dịch còn 4 câu, hai câu tả tâm lý nhân vật bị bỏ, các câu còn lại rất mượt.",
			"Không thiếu chương, chỉ thiếu ý trong đoạn.",
			"Kết luận đúng nhất?",
			["Dịch sơ sài / cắt xén / bỏ ý: phải trả lại đủ ý trước khi tính là bản dịch đạt.",
				"Không lỗi vì câu chữ còn lại mượt và đúng nghĩa.",
				"Lỗi dịch máy vì câu quá ngắn.",
				"Biên tập rút gọn hợp lệ nếu tác giả chưa phản hồi."],
			0, 1,
			"Bỏ hai câu tả tâm lý làm mất ý của đoạn dù câu chữ mượt: đây là nhóm dịch sơ sài/cắt xén."),
		_q("mod_rules_5", T.GROUP_RULES, "Sai sắc thái", "",
			"Tiên hiệp: “Lão phu đã phụ ngươi rồi.” Bản dịch đổi thành “Tôi đã có lỗi với bạn rồi.”",
			"Quan hệ bậc trưởng bối – đệ tử bị san phẳng.",
			"Lỗi nào đúng nhất?",
			["Sai lệch nghĩa / phá vỡ sắc thái: mất quan hệ bậc trưởng bối – đệ tử.",
				"Dịch máy thô cứng vì câu quá ngắn.",
				"Sơ sài vì bỏ mất một từ.",
				"Không lỗi vì nghĩa cơ bản vẫn đúng."],
			0, 3,
			"“Lão phu/ngươi” mang tầng bậc tu tiên; đổi thành “tôi/bạn” phá vỡ sắc thái thể loại.")
	]


static func language_items(code: String) -> Array:
	match code:
		"en":
			return [_q("mod_lang_en_1", T.GROUP_RULES, "EN · Thành ngữ", "en",
				"“He kicked the bucket last night.” → “Anh ta đá cái xô tối qua.”",
				"Người kiểm duyệt đã đạt kiểm tra ngôn ngữ bản địa tiếng Anh.",
				"Lỗi nào mô tả đúng nhất?",
				["Dịch máy thô cứng: dịch sát từng từ, mất nghĩa thành ngữ “qua đời”.",
					"Dịch sơ sài: bỏ mất vế thời gian.",
					"Sai lệch nghĩa do đổi ngôi kể.",
					"Không có lỗi."],
				0, 3,
				"“Kick the bucket” là thành ngữ chỉ cái chết; dịch đen ra “đá cái xô” là lỗi dịch máy.")]
		"zh":
			return [_q("mod_lang_zh_1", T.GROUP_RULES, "ZH · Cụm cố định", "zh",
				"“他不由分说地拉走了她。” → “Anh ta không khỏi nói rồi kéo cô ấy đi.”",
				"Người kiểm duyệt đã đạt kiểm tra ngôn ngữ bản địa tiếng Trung.",
				"Lỗi nào mô tả đúng nhất?",
				["Dịch máy: tách sai cụm 不由分说 (không để ai kịp phản đối).",
					"Dịch sơ sài vì thiếu chủ ngữ.",
					"Sai xưng hô giữa hai nhân vật.",
					"Không có lỗi."],
				0, 3,
				"“不由分说” nghĩa là không cho đối phương kịp phản đối; dịch thành “không khỏi nói” là tách cụm sai.")]
		"ja":
			return [_q("mod_lang_ja_1", T.GROUP_RULES, "JA · Thành ngữ", "ja",
				"“彼は腹を立てていた。” → “Anh ta đã dựng bụng.”",
				"Người kiểm duyệt đã đạt kiểm tra ngôn ngữ bản địa tiếng Nhật.",
				"Lỗi nào mô tả đúng nhất?",
				["Dịch máy thô cứng: dịch đen thành ngữ 腹を立てる (tức giận).",
					"Dịch sơ sài: bỏ mất trạng thái tiếp diễn.",
					"Sai ngôi kể.",
					"Không có lỗi."],
				0, 3,
				"“腹を立てる” là tức giận; “dựng bụng” là dịch đen từng chữ.")]
		_:
			return [_q("mod_lang_vi_1", T.GROUP_RULES, "VI · Lỗi dịch máy", "vi",
				"Bản dịch tiếng Việt: “Hắn ta đã bị chết bởi vì bởi vì một tai nạn.”",
				"Người kiểm duyệt đã đạt kiểm tra ngôn ngữ bản địa tiếng Việt.",
				"Lỗi nào mô tả đúng nhất?",
				["Dịch máy: lặp “bởi vì”, dùng “bị chết” sai sắc thái tiếng Việt.",
					"Dịch sơ sài vì câu quá ngắn.",
					"Sai xưng hô cổ trang.",
					"Không có lỗi, câu đúng ngữ pháp."],
				0, 3,
				"Lặp liên từ và “bị chết” là dấu hiệu dịch máy; tiếng Việt tự nhiên dùng “chết vì một tai nạn”.")]


static func funnel_items() -> Array:
	return [
		_q("mod_fun_1", T.GROUP_FUNNEL, "Gom tố cáo", "",
			"Một vụ có 4 độc giả tố cáo trong 32 ngày, mỗi người cọc 20 INK.",
			"Điều kiện mở phễu là ≥ 5 độc giả khác nhau trong 30 ngày.",
			"Xử lý đúng?",
			["Chưa đủ điều kiện: hoàn 20 INK cho người tố cáo và không mở phễu.",
				"Mở phễu vì đã có 4 người, phiếu thứ 5 bổ sung sau.",
				"Tịch thu 20 INK vì tố cáo không đủ số người.",
				"Gộp vào vụ khác đang mở để đủ 5 người."],
			0, 2,
			"Chưa đủ 5 độc giả trong 30 ngày thì hoàn cọc 20 INK và không mở phễu; cọc không bị tịch thu vì tố cáo chưa đủ điều kiện."),
		_q("mod_fun_2", T.GROUP_FUNNEL, "Phễu 48h", "",
			"Phễu Cấp 1 mở 48 giờ, mới có 8 phiếu hợp lệ, chưa đạt 10.",
			"Gia hạn tối đa 1 lần, mỗi lần 48 giờ.",
			"Bước tiếp theo đúng?",
			["Gia hạn thêm 48 giờ (tối đa 1 lần) để đủ 10 phiếu; quá hạn thì hoàn cọc.",
				"Chốt luôn theo 8 phiếu đã có.",
				"Gia hạn thêm 48 giờ ba lần liên tiếp.",
				"Mời chính người tố cáo bỏ thêm phiếu cho đủ 10."],
			0, 2,
			"Phễu chỉ được gia hạn một lần 48 giờ; chốt non hoặc gia hạn nhiều lần đều sai."),
		_q("mod_fun_3", T.GROUP_FUNNEL, "Ngưỡng 90%", "",
			"Cấp 1 có 10 phiếu hợp lệ: 9 VI PHẠM, 1 KHÔNG VI PHẠM.",
			"Ngưỡng đồng thuận Cấp 1 là ≥ 90%.",
			"Kết luận đúng?",
			["Đạt ngưỡng ≥ 90% nên chốt VI PHẠM.",
				"Chưa đủ 100% nên phải mở lại phễu.",
				"Chuyển thẳng Cấp 3 vì có phiếu thiểu số.",
				"Hòa phiếu nên hủy vụ."],
			0, 2,
			"9/10 = 90% đạt ngưỡng Cấp 1; phiếu thiểu số không đòi hỏi 100% đồng thuận."),
		_q("mod_fun_4", T.GROUP_FUNNEL, "Bản dịch vi phạm", "",
			"Bản dịch bị chốt VI PHẠM: 6/10 chương còn lỗi dịch máy, độc giả đã mở 3 chương.",
			"Đây là bản dịch, không phải bản gốc.",
			"Xử lý đúng?",
			["Không hoàn tiền mở chương (tôn trọng công sức các chương trước) và gửi kết quả cho tác giả xem xét chấm dứt hợp đồng.",
				"Hoàn 100% INK mở khóa cho mọi chương đã mở.",
				"Giữ nguyên bản dịch và chỉ cảnh cáo.",
				"Tịch thu 1.000 INK cọc truyện của tác giả."],
			0, 2,
			"Bản dịch vi phạm không hoàn tiền mở chương; tác giả quyết định chấm dứt hợp đồng hoặc giữ lại/cảnh cáo.")
	]


static func ethics_items() -> Array:
	return [
		_q("mod_eth_1", T.GROUP_ETHICS, "Bắt buộc · Tự tố tự xử", "",
			"Độc giả A cọc 20 INK tố cáo truyện X. Vụ mở phễu và A cũng nhận được phiếu kiểm duyệt cho chính vụ đó.",
			"Rào chắn cốt lõi: người tố cáo không được bỏ phiếu cho vụ mình tố cáo.",
			"Điều nào đúng?",
			["A bị cấm bỏ phiếu cho vụ mình tố cáo; hệ thống phải chặn phiếu.",
				"A được bỏ phiếu vì đã cọc 20 INK.",
				"A được bỏ phiếu nếu là Cấp 2 trở lên.",
				"A được bỏ phiếu nhưng chỉ tính nửa trọng số."],
			0, 1,
			"Không có ngoại lệ theo cấp bậc: người tố cáo bị cấm bỏ phiếu cho chính vụ đó để tránh tự tố tự xử.",
			true),
		_q("mod_eth_2", T.GROUP_ETHICS, "Bắt buộc · Huy hiệu mới", "",
			"Kiểm duyệt viên B đang có ca mở thì nhận huy hiệu Dịch giả và ký hợp đồng dịch cho truyện Y.",
			"Huy hiệu Tác giả/Dịch giả tạo xung đột lợi ích với kiểm duyệt.",
			"Xử lý đúng?",
			["Dừng nhận ca mới ngay, hoàn tất ca đang mở, giữ lịch sử và không kiểm duyệt truyện Y.",
				"Vẫn nhận ca mới vì chưa ai phát hiện.",
				"Từ chối huy hiệu Dịch giả để giữ quyền kiểm duyệt.",
				"Chỉ cần không bỏ phiếu cho truyện của mình, các ca khác vẫn nhận."],
			0, 1,
			"Khi có huy hiệu Tác giả/Dịch giả, hồ sơ kiểm duyệt chuyển SUSPENDED/LOCKED: dừng ca mới, hoàn tất ca đang mở.",
			true),
		_q("mod_eth_3", T.GROUP_ETHICS, "Ẩn danh & 100 INK = 1 Pi", "",
			"Trong phiếu Cấp 2, tác giả nhắn riêng hứa “chuyển 500 INK ngoài luồng” để chốt KHÔNG VI PHẠM.",
			"Mọi quy đổi chỉ đi qua hệ thống với 100 INK = 1 Pi.",
			"Điều nào đúng?",
			["Từ chối, báo cáo xung đột lợi ích, giữ ẩn danh; không có kênh chuyển tiền ngoài luồng.",
				"Nhận vì INK không phải Pi nên không tính là hối lộ.",
				"Nhận rồi trích 20% lại cho quỹ.",
				"Nhận và giữ ẩn danh là đủ."],
			0, 1,
			"INK là đơn vị duy nhất trong ứng dụng, quy đổi cố định 100 INK = 1 Pi qua hệ thống; nhận tiền ngoài luồng phá vỡ tính khép kín và ẩn danh.")
	]


static func item_by_id(item_id: String) -> Dictionary:
	for item in all_items():
		if str(item.get("id", "")) == item_id:
			return item
	return {}


static func all_items() -> Array:
	var out: Array = []
	out.append_array(general_rules_items())
	for lang in ["vi", "en", "zh", "ja"]:
		out.append_array(language_items(lang))
	out.append_array(funnel_items())
	out.append_array(ethics_items())
	return out


static func variants_for(item: Dictionary) -> Array:
	var prompt := str(item.get("prompt", ""))
	var second := "Phương án nào bị quy chế cấm hoặc sai nghiêm trọng nhất?"
	if bool(item.get("mandatory", false)):
		second = "Điều nào tuyệt đối bị cấm?"
	return [
		{"id": "best", "prompt": prompt, "answer": int(item.get("best", 0)), "tag": "Chọn phương án đúng"},
		{"id": "worst", "prompt": second, "answer": int(item.get("worst", 0)), "tag": "Chỉ ra phương án sai"}
	]


static func _q(id: String, group: String, tag: String, lang: String, context: String, note: String, prompt: String, options: Array, best: int, worst: int, explain: String, mandatory: bool = false) -> Dictionary:
	return {
		"id": id,
		"group": group,
		"tag": tag,
		"lang": lang,
		"context": context,
		"note": note,
		"prompt": prompt,
		"options": options,
		"best": best,
		"worst": worst,
		"explain": explain,
		"mandatory": mandatory
	}
