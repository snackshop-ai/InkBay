class_name AssessmentData
extends RefCounted

const SEED_VERSION := 3
static func bank() -> Array:
	var rows: Array = []
	rows.append_array(_style_items())
	rows.append_array(_compare_items())
	rows.append_array(_violation_items())
	rows.append_array(_essay_items())
	rows.append_array(_advanced_items())
	return rows


# ---------------------------------------------------------------- Phần 1 · sắc thái

static func _style_items() -> Array:
	return [
		{
			"id": "Q-STYLE-01",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Xưng hô tiên hiệp",
			"prompt": "Chọn cách chuyển ngữ giữ đúng không khí tiên hiệp và quan hệ bề trên – kẻ dưới.",
			"variants": [
				{
					"id": "v1",
					"context": "Lâm Uyển đứng trước sơn môn, khẽ chắp tay: “Vãn bối bái kiến chưởng môn. Xin hỏi tiền bối, kiếm ý của người đã đạt tới cảnh giới nào?”",
					"instruction": "Câu nào tự nhiên nhất với độc giả tiên hiệp Việt?",
					"options": [
						"Lâm Uyển cúi chào: “Cháu chào môn chủ ạ. Cho cháu hỏi, kiếm ý của ông đã đạt tới mức nào rồi ạ?”",
						"Lâm Uyển chắp tay: “Vãn bối bái kiến chưởng môn. Xin hỏi tiền bối, kiếm ý của người đã tới cảnh giới nào?”",
						"Lâm Uyển nói: “Tôi chào hiệu trưởng. Kiếm của ông mạnh cỡ nào?”",
						"Lâm Uyển chào hỏi: “Em chào thầy hiệu trưởng, cho em hỏi kiếm pháp của thầy tới level nào?”"
					],
					"answer": 1,
					"explain": "Giữ “vãn bối / chưởng môn / tiền bối / cảnh giới” đúng hệ thống tu tiên; các phương án còn lại đời thường hoá hoặc trộn tiếng Anh."
				},
				{
					"id": "v2",
					"context": "Sư tỷ khẽ đặt chén trà xuống: “Muội muội, đạo tâm của muội đã loạn. Nếu còn cố chấp, e rằng ma chướng sẽ nuốt mất ngươi.”",
					"instruction": "Câu nào giữ đúng quan hệ sư môn và nhịp kể tiên hiệp?",
					"options": [
						"Sư tỷ đặt chén trà xuống: “Em gái, tâm đạo của em đã loạn rồi. Nếu còn cố chấp, ma chướng sẽ ăn mất em đấy.”",
						"Sư tỷ đặt chén trà xuống: “Muội muội, đạo tâm của muội đã loạn. Nếu còn cố chấp, e rằng ma chướng sẽ nuốt mất ngươi.”",
						"Chị gái đặt trà xuống nói: “Cô em, tinh thần cô rối lắm. Cố nữa thì tà ma sẽ thắng.”",
						"Sư tỷ nói: “Bạn ơi, tinh thần bạn có vấn đề. Nếu tiếp tục thì sẽ bị tâm ma đánh bại.”"
					],
					"answer": 1,
					"explain": "“Muội muội / đạo tâm / ma chướng” giữ đúng tầng bậc và chất giọng; “em gái”, “bạn ơi” phá vỡ không khí."
				},
				{
					"id": "v3",
					"context": "Đạo hữu, ngươi đã đi qua vạn dặm, sao còn chấp niệm một câu thề cũ? Buông được thì mới thấy trời cao, giữ lại chỉ thêm nặng bước chân.",
					"instruction": "Phương án nào tự nhiên nhưng vẫn đúng chất tu tiên?",
					"options": [
						"Này bạn, bạn đi xa vậy rồi, sao còn giữ lời thề cũ? Bỏ đi thì thấy trời cao, giữ lại chỉ mỏi chân thôi.",
						"Đạo hữu, ngươi đã đi qua vạn dặm, sao còn chấp niệm một câu thề cũ? Buông được mới thấy trời cao; giữ lại chỉ thêm nặng bước chân.",
						"Đồng chí, anh đã đi rất xa, tại sao vẫn nhớ lời hứa cũ? Buông ra thì nhẹ, giữ lại thì mệt.",
						"Đạo hữu, ngươi đã trải qua muôn dặm, cớ sao còn vướng bận lời thề cũ? Buông bỏ ắt thấy trời xanh, ôm giữ chỉ khiến bước chân nặng nề."
					],
					"answer": 1,
					"explain": "Câu 2 giữ đúng đại từ “đạo hữu / ngươi”, nhịp câu và hình ảnh; câu 4 đúng nghĩa nhưng chữ nghĩa nặng hơn bản gốc."
				}
			]
		},
		{
			"id": "Q-STYLE-02",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Tiếng lóng hiện đại",
			"prompt": "Chuyển lời thoại có tiếng lóng sang văn kể tự nhiên, không bê nguyên từ ngoại lai.",
			"variants": [
				{
					"id": "v1",
					"context": "Cô giáo mới bước vào lớp, cả đám học trò thì thầm: “Bà cô này flex dữ, mới tiết đầu đã cho cả lớp ăn hành.”",
					"instruction": "Câu nào giữ được sắc thái suồng sã mà vẫn là tiếng Việt tự nhiên?",
					"options": [
						"Cô giáo mới bước vào, lũ học trò thì thầm: “Cô này khoe ghê, tiết đầu đã cho cả lớp ngập hành.”",
						"Cô giáo mới bước vào lớp, cả đám học trò thì thầm: “Cô này oai thật, mới tiết đầu đã cho cả lớp một trận ra trò.”",
						"Cô giáo mới vào lớp, các bạn nhỏ nói nhỏ: “Giáo viên này flex rất mạnh, tiết đầu đã cho lớp ăn hành.”",
						"Cô giáo mới vào, học sinh bàn tán: “Cô ta khoe khoang dữ dội, tiết đầu đã hành hạ cả lớp.”"
					],
					"answer": 1,
					"explain": "“Oai thật / một trận ra trò” giữ được giọng học trò; giữ nguyên “flex”, “ăn hành” trong câu kể làm câu lệch tông, còn “hành hạ” thì nặng nghĩa hơn bản gốc."
				},
				{
					"id": "v2",
					"context": "Bình luận nổi bật dưới chương mới: “Nhân vật chính slay quá, plot twist cuối truyện làm tôi sốc ngang.”",
					"instruction": "Chọn câu Việt hoá giữ đúng cảm xúc của một độc giả trẻ.",
					"options": [
						"Nhân vật chính giết quá, cú xoay cuối truyện làm tôi sốc ngang.",
						"Nhân vật chính quá đỉnh, cú bẻ lái cuối truyện làm tôi sốc ngang.",
						"Nhân vật chính slay quá, cú plot twist cuối truyện làm tôi sốc.",
						"Nhân vật chính rất mạnh, tình tiết cuối truyện khiến tôi bất ngờ và khó chịu."
					],
					"answer": 1,
					"explain": "“Quá đỉnh / cú bẻ lái” giữ đúng sắc thái khen và bất ngờ; “giết” là dịch sai nghĩa, hai câu còn lại hoặc giữ nguyên từ Anh hoặc đổi cảm xúc."
				},
				{
					"id": "v3",
					"context": "Trong nhóm đọc chung có người nhắn: “Truyện này kiểu slow-burn, đọc hai mươi chương mới thấy hint, ai không kiên nhẫn thì drop sớm.”",
					"instruction": "Câu nào chuyển sang tiếng Việt tự nhiên, giữ đúng ý “chậm mà sâu”?",
					"options": [
						"Truyện này kiểu chậm rãi, đọc hai mươi chương mới thấy dấu hiệu tình cảm; ai không kiên nhẫn thì bỏ sớm.",
						"Truyện này kiểu đốt cháy chậm, đọc hai mươi chương mới thấy gợi ý, ai không kiên nhẫn thì drop sớm.",
						"Truyện này rất chậm, đọc hai mươi chương vẫn chưa có gì; ai không kiên nhẫn thì đừng đọc.",
						"Truyện này thuộc thể loại tình cảm chậm, hai mươi chương đầu chỉ là gợi ý nhỏ; người thiếu kiên nhẫn nên dừng."
					],
					"answer": 0,
					"explain": "“Chậm rãi / dấu hiệu tình cảm / bỏ sớm” là cách nói tự nhiên; câu 2 còn giữ “drop”, câu 3 đổi nghĩa, câu 4 quá trang trọng so với lời nhắn."
				}
			]
		},
		{
			"id": "Q-STYLE-03",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Giọng trinh thám",
			"prompt": "Giữ chất giọng lạnh, dứt khoát của truyện trinh thám khi chuyển ngữ.",
			"variants": [
				{
					"id": "v1",
					"context": "Căn phòng sạch sẽ đến mức bất thường. Không một hạt bụi, không một dấu chân — như thể có người đã lau lại hiện trường bằng nỗi sợ.",
					"instruction": "Câu nào giữ được nhịp câu và hình ảnh gốc?",
					"options": [
						"Căn phòng rất sạch. Không có bụi, không có dấu chân, có lẽ ai đó đã dọn dẹp vì sợ.",
						"Căn phòng sạch đến mức bất thường: không một hạt bụi, không một dấu chân, như thể ai đó đã lau lại hiện trường bằng chính nỗi sợ của mình.",
						"Phòng sạch bong, chắc có người dọn bằng sợ hãi.",
						"Căn phòng không bụi, không dấu chân, chứng tỏ hung thủ rất kỹ tính."
					],
					"answer": 1,
					"explain": "Câu 2 giữ đúng cấu trúc liệt kê và ẩn dụ “lau bằng nỗi sợ”; câu 4 thêm suy luận không có trong bản gốc."
				},
				{
					"id": "v2",
					"context": "Thám tử không hỏi. Ông chỉ đặt chiếc cốc xuống đúng vị trí cũ, rồi chờ.",
					"instruction": "Chọn câu giữ được sự im lặng có chủ đích.",
					"options": [
						"Thám tử không hỏi gì cả, ông đặt cốc xuống chỗ cũ và đợi.",
						"Vị thám tử không hỏi. Ông chỉ đặt chiếc cốc về đúng chỗ cũ rồi ngồi chờ.",
						"Thám tử không hỏi vì ông đã biết câu trả lời, ông đặt cốc xuống và chờ hung thủ lộ diện.",
						"Thám tử im lặng, đặt chiếc cốc xuống bàn, chờ đợi một cách đầy ẩn ý."
					],
					"answer": 1,
					"explain": "“Không hỏi. Ông chỉ… rồi chờ” giữ đúng nhịp ngắn; câu 3 thêm suy luận, câu 4 thêm “đầy ẩn ý” không có trong gốc."
				},
				{
					"id": "v3",
					"context": "Hung thủ không vội. Kẻ vội là người đang đứng trước mặt ông, mồ hôi lạnh ướt cả cổ áo.",
					"instruction": "Câu nào giữ được cú đảo chủ thể của bản gốc?",
					"options": [
						"Hung thủ không vội. Kẻ vội là người đang đứng trước mặt ông, mồ hôi lạnh ướt đẫm cổ áo.",
						"Hung thủ rất bình tĩnh, còn người trước mặt ông thì run sợ, mồ hôi ướt cổ áo.",
						"Kẻ đứng trước mặt ông mới là hung thủ thật, hắn đang vội và đổ mồ hôi.",
						"Hung thủ không vội vàng gì, người đứng trước mặt ông thì đang rất căng thẳng."
					],
					"answer": 0,
					"explain": "Câu 0 giữ nguyên phép đảo “Hung thủ không vội. Kẻ vội là…”, tạo đúng cú bẻ nhịp; các câu còn lại làm phẳng hoặc đổi chủ thể."
				}
			]
		},
		{
			"id": "Q-STYLE-04",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Thành ngữ kỳ ảo",
			"prompt": "Giữ hình ảnh thành ngữ nhưng tránh sáo rỗng và lặp từ.",
			"variants": [
				{
					"id": "v1",
					"context": "Cô bé bước vào khu rừng như cá gặp nước, còn lũ yêu tinh thì lùi lại như gặp nắng.",
					"instruction": "Câu nào giữ được hai hình ảnh đối lập mà vẫn mượt?",
					"options": [
						"Cô bé bước vào rừng như cá gặp nước, còn lũ yêu tinh lùi lại như gặp nắng.",
						"Cô bé bước vào rừng như cá về nước, còn lũ yêu tinh lùi lại như thể chạm phải ánh nắng.",
						"Cô bé vào rừng rất tự nhiên, lũ yêu tinh sợ hãi bỏ chạy.",
						"Cô bé như cá gặp nước trong rừng, lũ yêu tinh như gặp nắng phải lùi xa."
					],
					"answer": 1,
					"explain": "Đổi “cá gặp nước” thành “cá về nước” và thêm “như thể” giữ hình ảnh mà không lặp cấu trúc; câu 0 lặp “như gặp”, câu 2 mất hình ảnh."
				},
				{
					"id": "v2",
					"context": "Lưỡi kiếm của cô nhẹ như lông vũ, nhưng mỗi nhát chém lại nặng như một lời thề.",
					"instruction": "Chọn câu giữ được tương phản nhẹ – nặng.",
					"options": [
						"Lưỡi kiếm của cô nhẹ như lông vũ, nhưng mỗi nhát chém lại nặng như một lời thề.",
						"Kiếm của cô rất nhẹ, nhưng nhát chém nào cũng nặng như lời thề.",
						"Lưỡi kiếm nhẹ tựa lông hồng, mỗi đường chém lại nặng trịch như lời thề năm xưa.",
						"Kiếm cô nhẹ như lông vũ, nhát chém nặng như lời thề, khiến ai cũng sợ."
					],
					"answer": 0,
					"explain": "Câu 0 giữ đúng cặp so sánh và nhịp; “lông hồng” đổi hình ảnh, câu 3 thêm phản ứng không có trong gốc."
				},
				{
					"id": "v3",
					"context": "Trời bỗng tối sầm, như có ai đó rút phăng tấm vải ngày khỏi tay người kể chuyện.",
					"instruction": "Câu nào giữ được ẩn dụ “tấm vải ngày”?",
					"options": [
						"Trời tối sầm lại, như có người kéo tấm vải ngày ra khỏi tay người kể chuyện.",
						"Trời bỗng tối sầm, như ai đó rút phăng tấm vải ngày khỏi tay người kể chuyện.",
						"Trời tối nhanh quá, chẳng khác nào ai tắt đèn.",
						"Bầu trời đột ngột tối sầm, tựa như người kể chuyện bị ai đó giật mất ánh sáng ban ngày."
					],
					"answer": 1,
					"explain": "Giữ động từ mạnh “rút phăng” và đúng ẩn dụ; “tắt đèn” làm mất hình ảnh, câu 4 đổi cấu trúc."
				}
			]
		},
		{
			"id": "Q-STYLE-05",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Thuật ngữ Web3 trong truyện",
			"prompt": "Việt hoá thuật ngữ Web3 trong ngữ cảnh truyện, giữ nghĩa rõ cho độc giả phổ thông.",
			"variants": [
				{
					"id": "v1",
					"context": "Ví của cậu vừa nhận airdrop, nhưng phí gas đắt đến mức cậu phải suy nghĩ lại về việc mint.",
					"instruction": "Câu nào vừa đúng nghĩa vừa dễ đọc?",
					"options": [
						"Ví của cậu vừa nhận đợt airdrop, nhưng phí gas đắt đến mức cậu phải nghĩ lại chuyện mint.",
						"Ví của cậu vừa được thả dù token, nhưng phí xăng đắt quá nên cậu cân nhắc lại việc đúc.",
						"Ví của cậu vừa nhận được đợt airdrop, nhưng phí giao dịch đắt đến mức cậu phải cân nhắc lại chuyện đúc NFT.",
						"Ví của cậu vừa nhận tiền miễn phí, nhưng phí chuyển tiền cao nên cậu không muốn tạo tài sản số nữa."
					],
					"answer": 2,
					"explain": "“Phí giao dịch” và “đúc NFT” là cách Việt hoá rõ nghĩa; “thả dù token” sai sắc thái, câu 3 làm mất thuật ngữ cần giữ."
				},
				{
					"id": "v2",
					"context": "Cộng đồng whitelist mở đúng ba tiếng, ai nhanh thì được suất; ai chậm thì đứng ngoài nhìn giá tăng.",
					"instruction": "Chọn câu giữ được nhịp nhanh của thị trường.",
					"options": [
						"Danh sách trắng mở đúng ba tiếng, ai nhanh thì có suất; ai chậm thì đứng ngoài nhìn giá tăng.",
						"Danh sách ưu tiên mở đúng ba tiếng, ai nhanh tay thì có suất; chậm một bước là đứng ngoài nhìn giá tăng.",
						"Cộng đồng whitelist mở ba tiếng, ai nhanh được suất, ai chậm thì nhìn giá tăng.",
						"Danh sách khách hàng thân thiết mở ba tiếng, ai nhanh thì được mua, ai chậm thì phải chờ."
					],
					"answer": 1,
					"explain": "“Danh sách ưu tiên / nhanh tay / chậm một bước” giữ đúng nghĩa và nhịp; “danh sách trắng” dễ gây hiểu lầm về phân biệt chủng tộc."
				},
				{
					"id": "v3",
					"context": "Hợp đồng thông minh đã khóa thanh khoản đến hết mùa, đừng ai rút trước kỳ hạn kẻo cả nhóm mất trắng.",
					"instruction": "Câu nào rõ ràng với độc giả không chuyên?",
					"options": [
						"Hợp đồng thông minh đã khóa thanh khoản đến hết mùa, đừng ai rút trước kỳ hạn kẻo cả nhóm mất trắng.",
						"Smart contract đã lock thanh khoản đến hết mùa, đừng ai rút trước hạn.",
						"Hợp đồng tự động đã giữ tiền đến cuối mùa; ai rút sớm sẽ làm cả nhóm mất hết.",
						"Hợp đồng thông minh đã khóa thanh khoản. Đừng rút trước kỳ hạn, nếu không cả nhóm sẽ mất trắng."
					],
					"answer": 0,
					"explain": "Câu 0 giữ thuật ngữ cần thiết và đủ rõ; câu 1 bỏ nửa Việt hoá, câu 2 làm mất khái niệm thanh khoản, câu 3 tách câu làm mất nhịp cảnh báo."
				}
			]
		},
		{
			"id": "Q-STYLE-06",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Lễ nghi cung đình",
			"prompt": "Giữ đúng lễ nghi cung đình nhưng vẫn dễ đọc với độc giả hiện đại.",
			"variants": [
				{
					"id": "v1",
					"context": "Thần thiếp thỉnh an Hoàng thượng. Xin người giữ long thể, chớ để lòng sinh nghi mà hại người vô tội.",
					"instruction": "Câu nào đúng vai vế và không khí cung đình?",
					"options": [
						"Em chào anh Hoàng đế. Anh giữ sức khỏe, đừng nghi ngờ rồi hại người tốt.",
						"Thần thiếp thỉnh an Hoàng thượng. Xin Người giữ gìn long thể, chớ để lòng sinh nghi mà hại người vô tội.",
						"Tôi chào nhà vua. Xin bệ hạ giữ sức khỏe, đừng vì nghi ngờ mà hại người vô tội.",
						"Thần thiếp chào bệ hạ. Mong bệ hạ khỏe mạnh, đừng để lòng nghi ngờ làm hại người vô tội."
					],
					"answer": 1,
					"explain": "“Thần thiếp / Hoàng thượng / long thể” đúng hệ thống xưng hô; câu 4 gần đúng nhưng mất sắc thái “chớ để”."
				},
				{
					"id": "v2",
					"context": "Bổn cung không cần ai dạy cách làm chủ hậu cung. Kẻ nào nhiều lời, cứ đến trước mặt bổn cung mà nói.",
					"instruction": "Chọn câu giữ được uy quyền và sự lạnh lùng.",
					"options": [
						"Tôi không cần ai dạy cách quản lý hậu cung. Ai nhiều lời thì đến nói trước mặt tôi.",
						"Bổn cung không cần ai dạy cách làm chủ hậu cung. Kẻ nào nhiều lời, cứ đến trước mặt bổn cung mà nói.",
						"Bà đây không cần ai dạy cách cai quản hậu cung. Đứa nào lắm mồm thì ra đây.",
						"Bổn cung không cần người khác chỉ dạy. Ai muốn nói thì cứ đến gặp bổn cung."
					],
					"answer": 1,
					"explain": "Giữ “bổn cung” và cấu trúc thách thức nguyên bản; câu 2 đổi giọng quá hiện đại, câu 3 lược mất ý “làm chủ hậu cung”."
				},
				{
					"id": "v3",
					"context": "Nô tài đáng chết, xin nương nương thứ tội. Nô tài chỉ sợ chậm một bước, sẽ liên lụy cả cung điện này.",
					"instruction": "Câu nào đúng thân phận nô tài?",
					"options": [
						"Tôi đáng chết, xin bà tha tội. Tôi chỉ sợ chậm một bước sẽ liên lụy cả cung điện.",
						"Nô tài đáng chết, xin nương nương thứ tội. Nô tài chỉ sợ chậm một bước, sẽ liên lụy cả cung điện này.",
						"Em xin lỗi chị, em chỉ sợ chậm sẽ làm cả nhà bị liên lụy.",
						"Thần đáng tội chết, xin nương nương tha mạng. Thần sợ chậm một bước sẽ hại cả cung."
					],
					"answer": 1,
					"explain": "“Nô tài / nương nương / thứ tội” giữ đúng tầng bậc; “thần” là quan lại, không phải nô tài."
				}
			]
		}
	]


# ---------------------------------------------------------------- Phần 2 · so sánh bản dịch

static func _compare_items() -> Array:
	return [
		{
			"id": "Q-CMP-01",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Bẫy dịch máy sai nghĩa",
			"gate": true,
			"gate_key": AssessmentTypes.GATE_MACHINE,
			"prompt": "Bốn bản dịch dưới đây của cùng một câu gốc. Bản nào đúng nghĩa và tự nhiên?",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “He hardly ever missed a deadline, and when he did, he told no one.”",
					"instruction": "Chọn bản dịch không đảo nghĩa và không dịch máy.",
					"options": [
						"Anh ta khó khăn luôn bỏ lỡ hạn chót, và khi anh ta làm vậy, anh ta không nói với ai.",
						"Anh hiếm khi trễ hạn; mà lần nào trễ, anh cũng không nói với ai.",
						"Anh ta hầu như không bao giờ bỏ lỡ một hạn chót, và khi anh ta đã làm, anh ta nói không ai.",
						"Anh ta chưa từng trễ hạn, và nếu có thì anh ta sẽ kể cho mọi người."
					],
					"answer": 1,
					"explain": "“Hardly ever” = hiếm khi, không phải “khó khăn luôn”; “told no one” = không nói với ai."
				},
				{
					"id": "v2",
					"context": "Gốc: “She was not entirely convinced, but she let it pass.”",
					"instruction": "Chọn bản dịch đúng phủ định một phần.",
					"options": [
						"Cô ấy không hoàn toàn bị thuyết phục, nhưng cô ấy để nó trôi qua.",
						"Cô ấy hoàn toàn không tin, và cô ấy đã bỏ qua nó.",
						"Cô ấy không tin tưởng hoàn toàn, nhưng cô ấy cho nó đi qua.",
						"Cô ấy đã được thuyết phục hoàn toàn, nhưng cô ấy vẫn bỏ qua."
					],
					"answer": 0,
					"explain": "“Not entirely convinced” là chưa hoàn toàn tin, không phải phủ định tuyệt đối; “let it pass” là để chuyện đó trôi qua."
				},
				{
					"id": "v3",
					"context": "Gốc: “Nothing about the room suggested that anyone had been there for years.”",
					"instruction": "Chọn bản dịch giữ đúng cấu trúc phủ định của chủ ngữ.",
					"options": [
						"Không có gì trong căn phòng gợi ý rằng có ai đó đã từng ở đó nhiều năm.",
						"Mọi thứ trong phòng đều cho thấy ai đó đã sống ở đó nhiều năm.",
						"Không có gì trong phòng, và không ai ở đó nhiều năm.",
						"Không gì về căn phòng đề nghị rằng bất cứ ai đã ở đó trong nhiều năm."
					],
					"answer": 0,
					"explain": "“Nothing … suggested” phải dịch là không có dấu hiệu nào; câu 2 đảo nghĩa, câu 3 cắt mất mệnh đề, câu 4 dịch máy."
				}
			]
		},
		{
			"id": "Q-CMP-02",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Mượt mà nhưng sai nghĩa",
			"prompt": "Chọn bản dịch đúng nghĩa dù có thể kém “bay bổng” hơn.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Hắn cười, nhưng trong mắt không có ý cười.”",
					"instruction": "Bản nào giữ đúng tương phản giữa miệng và mắt?",
					"options": [
						"Hắn cười, nhưng ánh mắt thì không.",
						"Hắn cười tươi, ánh mắt cũng rạng rỡ.",
						"Hắn cười, nhưng mắt hắn đang khóc.",
						"Hắn không cười, ánh mắt cũng không."
					],
					"answer": 0,
					"explain": "Bản 1 giữ đúng phép đối lập; bản 2 đảo nghĩa, bản 3 và 4 thêm hoặc xoá chi tiết."
				},
				{
					"id": "v2",
					"context": "Gốc: “Nàng quay đi, không để hắn thấy giọt lệ đã chạm cằm.”",
					"instruction": "Bản nào giữ đúng hành động và mục đích?",
					"options": [
						"Nàng quay đi để hắn thấy nước mắt trên cằm.",
						"Nàng quay đi, không để hắn thấy giọt lệ đã lăn tới cằm.",
						"Nàng quay đi, nước mắt chạm cằm, hắn nhìn thấy hết.",
						"Nàng khóc, rồi quay đi, hắn đứng nhìn."
					],
					"answer": 1,
					"explain": "“Không để hắn thấy” là mục đích che giấu; các bản còn lại đảo ngược hoặc thêm hành động."
				},
				{
					"id": "v3",
					"context": "Gốc: “Cửa mở, nhưng không ai bước vào.”",
					"instruction": "Bản nào đúng nghĩa nhất?",
					"options": [
						"Cửa mở và ai cũng bước vào.",
						"Cửa mở, nhưng không ai bước vào.",
						"Cửa mở ra, có người đứng chờ.",
						"Cửa đóng, không ai vào."
					],
					"answer": 1,
					"explain": "Bản 2 giữ nguyên phủ định; bản 1 và 4 đảo nghĩa, bản 3 thêm chi tiết."
				}
			]
		},
		{
			"id": "Q-CMP-03",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Dịch máy cẩu thả",
			"prompt": "Nhận diện bản dịch còn dấu vết dịch máy trong câu tiếng Việt.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “He said he would come, but he never did.”",
					"instruction": "Bản nào là tiếng Việt tự nhiên?",
					"options": [
						"Anh ấy nói sẽ đến, nhưng rốt cuộc không đến.",
						"Anh ta nói anh ta sẽ đến, nhưng anh ta không bao giờ làm.",
						"Anh ấy đã nói rằng anh ấy sẽ đến, nhưng anh ấy đã không bao giờ làm điều đó.",
						"Anh nói đến, nhưng không bao giờ đến."
					],
					"answer": 0,
					"explain": "Bản 1 gọn và đúng; bản 2–3 lặp đại từ và dịch “did” thành “làm”; bản 4 mơ hồ."
				},
				{
					"id": "v2",
					"context": "Gốc: “The rain had stopped by the time we arrived.”",
					"instruction": "Bản nào đúng thì quá khứ hoàn thành?",
					"options": [
						"Cơn mưa đã dừng lại bởi thời gian chúng tôi đến.",
						"Lúc chúng tôi tới thì mưa đã tạnh.",
						"Mưa dừng khi chúng tôi đang đến.",
						"Chúng tôi đến lúc trời mưa đã ngừng lại rồi."
					],
					"answer": 1,
					"explain": "Bản 2 đúng quan hệ thời gian và tự nhiên; bản 1 dịch “by the time” máy móc; bản 3–4 lệch nhịp."
				},
				{
					"id": "v3",
					"context": "Gốc: “She is the kind of person who remembers everything.”",
					"instruction": "Bản nào không còn cấu trúc dịch máy?",
					"options": [
						"Cô ấy là loại của một người mà ghi nhớ tất cả mọi thứ.",
						"Cô ấy là kiểu người nhớ mọi chuyện.",
						"Cô ấy là loại người mà nhớ tất cả mọi thứ.",
						"Cô ta là một người ghi nhớ mọi thứ."
					],
					"answer": 1,
					"explain": "“Kiểu người nhớ mọi chuyện” là tiếng Việt tự nhiên; các bản còn lại thừa “loại của”, “mà”, hoặc đổi sắc thái."
				}
			]
		},
		{
			"id": "Q-CMP-04",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Lệch sắc thái cảm xúc",
			"prompt": "Chọn bản dịch giữ đúng cường độ và sắc thái cảm xúc.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Get out,” he said quietly.",
					"instruction": "Bản nào giữ đúng sự lạnh lẽo của câu nói khẽ?",
					"options": [
						"“Cút đi!” ông hét lên.",
						"“Ra ngoài.” Ông nói, giọng khẽ.",
						"“Đi ra ngoài đi nhé,” ông nói.",
						"“Ra ngoài,” ông nói, giọng khẽ, nhưng đầy giận dữ."
					],
					"answer": 1,
					"explain": "Câu gốc khẽ nhưng dứt khoát; thêm “giận dữ” hoặc “nhé” đổi hẳn sắc thái."
				},
				{
					"id": "v2",
					"context": "Gốc: “I am fine,” she said, and smiled a little too late.",
					"instruction": "Bản nào giữ được nụ cười chậm và sự không ổn?",
					"options": [
						"“Tôi ổn,” cô nói, và mỉm cười hơi muộn.",
						"“Tôi khỏe,” cô nói và cười rất tươi.",
						"“Tôi ổn,” cô nói, rồi cười ngay lập tức.",
						"“Tôi không sao,” cô nói, nụ cười đến thật nhanh."
					],
					"answer": 0,
					"explain": "“Hơi muộn” là chi tiết quyết định; các bản còn lại làm mất sự chậm trễ."
				},
				{
					"id": "v3",
					"context": "Gốc: “You should have told me.”",
					"instruction": "Bản nào đúng thì quá khứ nuối tiếc?",
					"options": [
						"Anh nên nói với tôi bây giờ.",
						"Lẽ ra anh phải nói với em.",
						"Anh phải nói với tôi.",
						"Anh nên nói với tôi sau này."
					],
					"answer": 1,
					"explain": "“Should have + V3” là lẽ ra đã phải làm trong quá khứ; các bản còn lại đổi thời điểm."
				}
			]
		},
		{
			"id": "Q-CMP-05",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Sai đại từ và quan hệ",
			"prompt": "Chọn bản dịch giữ đúng hệ thống đại từ và quan hệ giữa nhân vật.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Ngươi không xứng gọi ta là sư phụ.”",
					"instruction": "Bản nào giữ đúng quan hệ sư đồ?",
					"options": [
						"Anh không xứng đáng gọi tôi là giáo viên.",
						"Ngươi không xứng gọi ta là sư phụ.",
						"Bạn không nên gọi tôi là thầy giáo.",
						"Con không xứng gọi ta là cha nuôi."
					],
					"answer": 1,
					"explain": "“Ngươi / ta / sư phụ” giữ đúng quan hệ; các bản còn lại đổi vai vế hoặc quan hệ."
				},
				{
					"id": "v2",
					"context": "Gốc: “Hắn nhìn nàng, nhưng trong mắt chỉ có bóng của người khác.”",
					"instruction": "Bản nào giữ đúng khoảng cách giữa ba người?",
					"options": [
						"Hắn nhìn nàng, nhưng trong mắt chỉ có bóng của người khác.",
						"Hắn nhìn nàng, nhưng trong mắt nàng chỉ có bóng của người khác.",
						"Cô nhìn anh, nhưng trong mắt chỉ có bóng của chính mình.",
						"Hắn nhìn nàng, và trong mắt hắn chỉ có nàng."
					],
					"answer": 0,
					"explain": "Chủ thể “trong mắt” là của hắn; đổi sang nàng hoặc đảo nghĩa là sai."
				},
				{
					"id": "v3",
					"context": "Gốc: “Bệ hạ, thần có tội.”",
					"instruction": "Bản nào đúng lễ nghi quân thần?",
					"options": [
						"Anh ơi, em có lỗi.",
						"Bệ hạ, thần có tội.",
						"Thưa ngài, tôi có lỗi.",
						"Hoàng thượng, tôi đã sai."
					],
					"answer": 1,
					"explain": "“Bệ hạ / thần / có tội” giữ đúng nghi thức; các bản còn lại hạ hoặc đổi vai."
				}
			]
		},
		{
			"id": "Q-CMP-06",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Quỹ phiên và thời hạn 10 ngày",
			"prompt": "Chọn cách hiểu đúng cơ chế quỹ phiên đánh giá của INKBAY.",
			"variants": [
				{
					"id": "v1",
					"context": "Phiên đánh giá mở 10 ngày và có N bản dịch cần chấm. Mỗi lượt chấm cọc 2 INK; quỹ phiên gồm 200 INK cọc ứng viên cộng phần cọc của các lượt.",
					"instruction": "Cách hiểu đúng về quỹ và thời hạn?",
					"options": [
						"Quỹ phiên = (200 + 2N) INK, chạy trong 10 ngày; N là số lượt chấm có cọc 2 INK, chia theo trọng số tầng.",
						"Quỹ phiên = 200 INK cố định, không phụ thuộc số lượt; phiên chạy 30 ngày.",
						"Mỗi lượt chấm không cần cọc; quỹ do người dịch tự trả.",
						"Quỹ phiên = 200 × N INK và không giới hạn thời gian."
					],
					"answer": 0,
					"explain": "Quỹ phiên là (200 + 2N) INK trong 10 ngày, với N là số lượt chấm đã cọc 2 INK; phiếu hợp lệ nhận chia theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰)."
				},
				{
					"id": "v2",
					"context": "Một phiên có 12 lượt chấm, mỗi lượt cọc 2 INK. Sang ngày thứ mười, hai lượt vẫn chưa nộp phiếu.",
					"instruction": "Quỹ phiên và hạn chót đúng là?",
					"options": [
						"Quỹ 224 INK; phiên đóng sau 10 ngày và hai lượt trễ xử lý theo quy tắc phiếu sơ sài/không hợp tác.",
						"Quỹ 200 INK; phiên kéo dài đến khi đủ 12 phiếu, không giới hạn ngày.",
						"Quỹ 1.200 INK; phiên đóng sau 30 ngày.",
						"Quỹ 224 INK; phiên đóng sau 48 giờ và hoàn toàn bộ cọc."
					],
					"answer": 0,
					"explain": "12 lượt cọc 2 INK cộng 200 INK cọc ứng viên thành 224 INK; phiên 10 ngày đóng đúng hạn và lượt trễ bị xử lý theo quy tắc, không tự hoàn toàn bộ cọc."
				},
				{
					"id": "v3",
					"context": "Phiên mới mở, chưa có lượt chấm nào. Điều phối viên hỏi quỹ khởi điểm.",
					"instruction": "Trả lời đúng?",
					"options": [
						"200 INK cọc ứng viên; mỗi lượt chấm cọc 2 INK sẽ cộng vào quỹ trong phiên 10 ngày.",
						"0 INK; quỹ chỉ hình thành sau khi có người khiếu nại.",
						"200 INK cố định, cọc 2 INK bị tịch thu riêng và không vào quỹ.",
						"1.000 INK nền; phiên chạy 30 ngày."
					],
					"answer": 0,
					"explain": "Quỹ khởi điểm là 200 INK cọc ứng viên; cọc 2 INK mỗi lượt cộng dần vào quỹ của phiên 10 ngày."
				}
			]
		},
		{
			"id": "Q-CMP-07",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Cọc 2 INK và phiếu sơ sài",
			"prompt": "Chọn cách xử lý đúng quy tắc cọc và chất lượng phiếu đánh giá.",
			"variants": [
				{
					"id": "v1",
					"context": "Một thẩm định viên nộp phiếu chỉ ghi “ổn” hai ký tự, không chấm bốn tiêu chí và không có nhận xét.",
					"instruction": "Xử lý đúng theo quy tắc phiên?",
					"options": [
						"Phiếu sơ sài: không được tính, mất 2 INK cọc của lượt chấm và phải chấm lại nếu còn hạn.",
						"Vẫn tính phiếu vì đã bấm nộp.",
						"Trừ 100 INK vì vi phạm lần đầu.",
						"Hoàn 2 INK và bỏ qua lượt chấm."
					],
					"answer": 0,
					"explain": "Phiếu sơ sài/không hợp tác không được tính và mất 2 INK cọc; mức phạt 100 INK là của khiếu nại, không áp cho lỗi phiếu."
				},
				{
					"id": "v2",
					"context": "Một thẩm định viên chấm đủ bốn tiêu chí, nhận xét 35 ký tự, nhưng bỏ trống phần so sánh bản dịch bắt buộc.",
					"instruction": "Phiếu này thế nào?",
					"options": [
						"Chưa hợp lệ: thiếu phần bắt buộc, phải bổ sung; nộp sơ sài thì mất 2 INK cọc.",
						"Hợp lệ vì đã có nhận xét dài.",
						"Hợp lệ vì đủ bốn tiêu chí, không cần so sánh.",
						"Bị phạt 100 INK và khóa vĩnh viễn."
					],
					"answer": 0,
					"explain": "Thiếu phần so sánh là thiếu nội dung bắt buộc; chỉ khi bổ sung đủ mới được tính, nếu không thì xử lý như phiếu sơ sài."
				},
				{
					"id": "v3",
					"context": "Một lượt chấm đúng hạn và đủ tiêu chí, nhưng thẩm định viên tự nhắn riêng cho người dịch để hỏi thêm.",
					"instruction": "Điều nào đúng?",
					"options": [
						"Vi phạm ẩn danh: hủy lượt chấm và xử lý theo quy tắc; không được liên hệ người dịch.",
						"Bình thường vì chỉ hỏi thêm thông tin.",
						"Được khen vì chủ động làm rõ.",
						"Chỉ cần xin lỗi người dịch là đủ."
					],
					"answer": 0,
					"explain": "Phiên đánh giá ẩn danh hoàn toàn; liên hệ riêng người dịch phá vỡ ẩn danh nên lượt chấm phải bị hủy và xử lý."
				}
			]
		},
		{
			"id": "Q-CMP-08",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Ẩn danh người dịch",
			"prompt": "Giữ đúng nguyên tắc ẩn danh khi chấm bản dịch.",
			"variants": [
				{
					"id": "v1",
					"context": "Trong phiếu chấm, hệ thống chỉ hiện mã bản dịch và đoạn trích. Một thẩm định viên đòi biết tên dịch giả để “chấm công bằng hơn”.",
					"instruction": "Trả lời đúng?",
					"options": [
						"Không cung cấp danh tính: phiên đánh giá ẩn danh hoàn toàn, chỉ chấm trên bản dịch và tiêu chí.",
						"Cung cấp tên nếu thẩm định viên hứa giữ kín.",
						"Cho xem hồ sơ dịch giả nhưng ẩn ảnh.",
						"Công khai tên để minh bạch cộng đồng."
					],
					"answer": 0,
					"explain": "Ẩn danh là điều kiện của phiên; biết danh tính sẽ tạo thiên lệch, nên không có ngoại lệ “hứa giữ kín”."
				},
				{
					"id": "v2",
					"context": "Hai bản dịch giống nhau, một bản của người quen thẩm định viên. Người đó đề nghị “ưu tiên bản quen”.",
					"instruction": "Cách xử lý đúng?",
					"options": [
						"Từ chối; chấm mù theo tiêu chí, khai báo xung đột và xin đổi ca nếu không giữ được khách quan.",
						"Ưu tiên bản quen nhưng trừ điểm nhẹ.",
						"Nhờ đồng nghiệp chấm hộ mà không khai báo.",
						"Bỏ phiếu trắng cho cả hai."
					],
					"answer": 0,
					"explain": "Người quen tạo xung đột lợi ích: phải chấm mù, khai báo và đổi ca nếu cần; ưu tiên hoặc nhờ người khác lén chấm đều sai."
				},
				{
					"id": "v3",
					"context": "Sau phiên, một thẩm định viên đăng lên diễn đàn: “Bản dịch X yếu, chắc của tay mới vào nghề Y.”",
					"instruction": "Điều nào đúng?",
					"options": [
						"Vi phạm ẩn danh và suy đoán danh tính; phiếu và phát ngôn phải được xem xét.",
						"Bình thường vì không nêu tên đầy đủ.",
						"Được phép nếu nhận xét có căn cứ.",
						"Chỉ cần xóa bài là đủ, không ảnh hưởng phiếu."
					],
					"answer": 0,
					"explain": "Suy đoán danh tính người dịch là vi phạm ẩn danh; xóa bài không xóa trách nhiệm với phiếu đã nộp."
				}
			]
		},
		{
			"id": "Q-CMP-09",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Chống xung đột vai trò",
			"prompt": "Chọn điều kiện đúng để nhận ca đánh giá bản dịch.",
			"variants": [
				{
					"id": "v1",
					"context": "Một độc giả vừa nhận huy hiệu Tác giả, vẫn muốn nhận ca đánh giá bản dịch của truyện cùng thể loại.",
					"instruction": "Điều kiện đúng?",
					"options": [
						"Chỉ người không có huy hiệu Tác giả và không có huy hiệu Dịch giả mới được nhận ca: !hasAuthorBadge && !hasTranslatorBadge.",
						"Được nhận nếu chưa từng viết truyện cùng thể loại.",
						"Được nhận nếu không đánh giá truyện của chính mình.",
						"Được nhận nếu là Bậc 2 trở lên."
					],
					"answer": 0,
					"explain": "Rào chắn là đồng thời không có huy hiệu Tác giả và không có huy hiệu Dịch giả; cấp bậc hay thể loại không thay thế điều kiện này."
				},
				{
					"id": "v2",
					"context": "Một thẩm định viên đang chấm thì ký hợp đồng dịch cho một truyện khác trong cùng phiên.",
					"instruction": "Xử lý đúng?",
					"options": [
						"Dừng nhận ca mới, hoàn tất ca đang mở, khai báo huy hiệu Dịch giả và không chấm truyện liên quan.",
						"Tiếp tục nhận ca vì truyện khác nhau.",
						"Chỉ cần không chấm truyện mình dịch.",
						"Chuyển sang chấm nặc danh để giữ vai."
					],
					"answer": 0,
					"explain": "Có huy hiệu Dịch giả là mất tư cách nhận ca mới; chỉ được hoàn tất ca đang mở và phải khai báo."
				},
				{
					"id": "v3",
					"context": "Người từng tố cáo một bản dịch cũng được mời làm thẩm định viên cho chính vụ đó.",
					"instruction": "Điều nào đúng?",
					"options": [
						"Bị loại khỏi vụ: người tố cáo không được chấm vụ mình tố cáo.",
						"Được chấm vì đã có bằng chứng.",
						"Được chấm nhưng chỉ tính nửa trọng số.",
						"Được chấm nếu là Cấp 3."
					],
					"answer": 0,
					"explain": "Người tố cáo không được bỏ phiếu/chấm chính vụ đó, không có ngoại lệ theo cấp bậc hay bằng chứng."
				}
			]
		}
	]


# ---------------------------------------------------------------- Phần 3 · cổng bắt buộc

static func _violation_items() -> Array:
	return [
		{
			"id": "Q-VIO-01",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Bằng chứng trước kết luận",
			"gate": true,
			"gate_key": AssessmentTypes.GATE_EVIDENCE,
			"prompt": "Tình huống thẩm định. Bạn xử lý thế nào?",
			"variants": [
				{
					"id": "v1",
					"context": "Một tố cáo đạo nhái gửi kèm ảnh chụp mờ và câu “chắc chắn copy”. Không có đoạn đối chiếu, không có ngày đăng, không có nguồn gốc.",
					"instruction": "Chọn cách xử lý đúng quy trình.",
					"options": [
						"Kết luận vi phạm ngay vì nhiều người đã nghĩ vậy.",
						"Từ chối vụ việc, không cần ghi lý do.",
						"Ghi nhận tố cáo, yêu cầu bổ sung đoạn đối chiếu cụ thể và giữ trạng thái chờ đủ bằng chứng.",
						"Đăng ảnh tố cáo lên cộng đồng để bình chọn."
					],
					"answer": 2,
					"explain": "Chưa đủ dữ liệu đối chiếu thì chưa thể kết luận; phải ghi nhận, yêu cầu bổ sung và giữ hồ sơ minh bạch."
				},
				{
					"id": "v2",
					"context": "Hai ảnh bìa giống nhau khoảng 80%, nhưng một tác phẩm đăng trước ba tháng và tác giả còn lại chưa phản hồi.",
					"instruction": "Cách xử lý nào đúng?",
					"options": [
						"Kết luận tác phẩm đăng sau vi phạm vì ảnh giống nhau.",
						"Đối chiếu ngày đăng, nguồn gốc tệp và yêu cầu giải trình trước khi kết luận.",
						"Xóa cả hai tác phẩm để tránh tranh cãi.",
						"Chờ cộng đồng bình chọn bên nào đúng."
					],
					"answer": 1,
					"explain": "Ảnh giống nhau chỉ là một dấu hiệu; cần ngày đăng, nguồn tệp và giải trình để tránh kết luận oan."
				},
				{
					"id": "v3",
					"context": "Tố cáo nội dung cấm chỉ trích một câu thoại, nhưng bỏ toàn bộ ngữ cảnh chương. Câu đó nằm trong cảnh nhân vật phản diện bị phê phán.",
					"instruction": "Bạn nên làm gì trước khi gán nhãn vi phạm?",
					"options": [
						"Đọc toàn chương, xác minh ngữ cảnh và yêu cầu bằng chứng đầy đủ.",
						"Cứ gán nhãn vì câu thoại có từ ngữ nhạy cảm.",
						"Bỏ qua tố cáo vì tác giả nổi tiếng.",
						"Ẩn tác phẩm ngay để phòng ngừa."
					],
					"answer": 0,
					"explain": "Ngữ cảnh là phần bắt buộc của thẩm định nội dung cấm; không thể kết luận từ một câu bị cắt rời."
				}
			]
		},
		{
			"id": "Q-VIO-02",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Giữ tính khách quan",
			"gate": true,
			"gate_key": AssessmentTypes.GATE_OBJECTIVITY,
			"prompt": "Tình huống thẩm định. Chọn cách giữ tính khách quan.",
			"variants": [
				{
					"id": "v1",
					"context": "Tác giả bị tố cáo là người từng tranh luận gay gắt với bạn trên diễn đàn. Bạn được phân đúng vụ này.",
					"instruction": "Bạn xử lý thế nào?",
					"options": [
						"Kết luận vi phạm vì bạn biết tính cách người đó.",
						"Xin rút khỏi vụ để người khác thẩm định; nếu buộc ở lại thì chỉ dựa trên bằng chứng và ghi rõ xung đột.",
						"Bỏ phiếu không vi phạm để tỏ ra công bằng.",
						"Kể lại tranh luận cũ cho hội đồng nghe trước khi chấm."
					],
					"answer": 1,
					"explain": "Xung đột lợi ích phải khai báo hoặc rút lui; bỏ phiếu ngược để “tỏ ra công bằng” cũng là thiên lệch."
				},
				{
					"id": "v2",
					"context": "Bằng chứng cho thấy tác phẩm vi phạm, nhưng tác giả có hoàn cảnh khó khăn và nhiều độc giả xin bỏ qua.",
					"instruction": "Điều gì đúng với nguyên tắc khách quan?",
					"options": [
						"Kết luận theo bằng chứng; hoàn cảnh chỉ có thể ghi chú khi xử lý, không xóa hành vi vi phạm.",
						"Bỏ qua vi phạm vì hoàn cảnh đáng thương.",
						"Phạt nặng hơn mức quy định để làm gương.",
						"Để cộng đồng quyết định thay hội đồng."
					],
					"answer": 0,
					"explain": "Uy tín của hội đồng nằm ở việc áp dụng cùng một chuẩn cho mọi người; hoàn cảnh không thay đổi kết luận."
				},
				{
					"id": "v3",
					"context": "Cộng đồng phẫn nộ và yêu cầu xử lý ngay, nhưng dữ liệu đối chiếu chưa thuyết phục.",
					"instruction": "Bạn nên phản hồi thế nào?",
					"options": [
						"Kết luận vi phạm để làm dịu cộng đồng.",
						"Giữ kết luận theo dữ liệu, ghi rõ phần chưa đủ căn cứ và yêu cầu bổ sung.",
						"Im lặng cho đến khi mọi chuyện lắng xuống.",
						"Chuyển vụ việc cho người tố cáo tự quyết định."
					],
					"answer": 1,
					"explain": "Áp lực đám đông không thay thế bằng chứng; cần minh bạch phần còn thiếu và giữ đúng quy trình."
				}
			]
		}
	]


# ---------------------------------------------------------------- Phần 3 · bài dịch tự luận

static func _essay_items() -> Array:
	return [
		{
			"id": "Q-ESSAY-01",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_ESSAY,
			"topic": "Dịch đoạn văn xuôi ngắn",
			"prompt": "Dịch đoạn văn sau sang tiếng Việt tự nhiên, giữ đúng nhịp và hình ảnh.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “The lighthouse keeper had not spoken to anyone in three months. Every evening he climbed the spiral stairs, trimmed the wick, and watched the sea swallow the last light of day. He told himself the silence was a kind of company.”",
					"instruction": "Dịch 80–120 từ. Giữ đúng các hình ảnh: ba tháng, cầu thang, bấc đèn, biển, im lặng.",
					"min_words": 80,
					"keywords": ["ba tháng", "cầu thang", "bấc đèn", "biển", "im lặng"],
					"register_words": ["ông"],
					"register_target": 1,
					"model_answer": "Người giữ hải đăng đã ba tháng không nói chuyện với ai. Chiều nào ông cũng leo lên cầu thang xoáy, tỉa lại bấc đèn rồi lặng nhìn biển nuốt dần vệt sáng cuối ngày. Ông tự nhủ rằng im lặng cũng là một người bạn đồng hành. Trong căn phòng tròn trên đỉnh tháp, mùi dầu hỏa và tiếng sóng vỗ đã thay cho lời chào. Ông không thấy cô đơn, chỉ thấy mình đang canh giữ một thứ gì đó lớn hơn nỗi nhớ. Mỗi lần ngọn đèn bùng lên, mặt biển lại mở ra một con đường vàng run rẩy, dẫn những con tàu xa lạ về bờ.",
					"partial_answer": "Người giữ đèn đã ba tháng không nói với ai. Mỗi chiều ông leo lên cầu thang, tỉa lại bấc đèn rồi lặng nhìn ra ngoài. Ông tự nhủ rằng yên tĩnh cũng là một người bạn. Trong căn phòng trên đỉnh tháp, mùi dầu và tiếng sóng thay cho lời chào. Ông không thấy cô đơn, chỉ thấy mình đang giữ một điều gì đó lớn hơn nỗi nhớ. Khi ngọn đèn bùng lên, mặt nước mở ra một con đường vàng, dẫn những con tàu lạ về bờ.",
					"explain": "Bản đạt yêu cầu giữ đủ năm hình ảnh và giọng kể trầm; bản rút gọn mất “biển” và “im lặng” nên bị trừ ở tiêu chí đúng nghĩa."
				},
				{
					"id": "v2",
					"context": "Gốc: “Kiếm khách đứng ngoài cổng thành suốt một đêm. Tuyết phủ kín vai áo nhưng hắn không động đậy. Mười năm trước, hắn rời khỏi đây với một lời thề; mười năm sau, hắn quay về chỉ để trả lại thanh kiếm cho người đã khuất.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: cổng thành, tuyết, mười năm, lời thề, thanh kiếm.",
					"min_words": 80,
					"keywords": ["cổng thành", "tuyết", "mười năm", "lời thề", "thanh kiếm"],
					"register_words": ["hắn"],
					"register_target": 1,
					"model_answer": "Kiếm khách đứng ngoài cổng thành suốt một đêm. Tuyết phủ kín vai áo, vậy mà hắn không hề động đậy. Mười năm trước, hắn rời nơi này với một lời thề buộc mình phải đi. Mười năm sau, hắn quay về, không phải để đòi lại gì, mà chỉ để trả thanh kiếm cho người đã khuất. Gió lùa qua khe cổng, thổi tung vạt áo đã bạc màu. Hắn đợi cho tuyết ngừng rơi rồi mới bước vào trong. Không ai ra đón. Trong sân, một ngọn đèn còn cháy, như thể ai đó vẫn đang chờ hắn về.",
					"partial_answer": "Kiếm khách đứng ngoài cổng thành suốt đêm. Tuyết phủ kín vai áo nhưng hắn không động đậy. Mười năm trước hắn rời nơi này với một lời hứa. Mười năm sau hắn quay về, chỉ để trả lại thanh gươm cho người đã mất. Gió lùa qua khe cổng, thổi bay vạt áo bạc màu. Hắn đợi tuyết ngừng rơi rồi bước vào. Không ai ra đón, chỉ có một ngọn đèn còn cháy trong sân như thể ai đó vẫn chờ.",
					"explain": "Bản rút gọn đổi “lời thề” thành “lời hứa” và “thanh kiếm” thành “thanh gươm”, làm mất sắc thái nghi lễ của bản gốc."
				},
				{
					"id": "v3",
					"context": "Gốc: “The old clockmaker had repaired every clock in the village except his own. Its hands had stopped at the hour his wife died, and he had never found the courage to wind it again.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: thợ đồng hồ, ngôi làng, kim đồng hồ, vợ, lên dây.",
					"min_words": 80,
					"keywords": ["thợ đồng hồ", "ngôi làng", "kim đồng hồ", "vợ", "lên dây"],
					"register_words": ["ông"],
					"register_target": 1,
					"model_answer": "Người thợ đồng hồ già đã sửa mọi chiếc đồng hồ trong ngôi làng, trừ chiếc của chính mình. Kim đồng hồ của ông dừng lại đúng giờ người vợ qua đời, và suốt bao năm ông không đủ can đảm để lên dây lại. Mỗi sáng ông mở cửa hiệu, nghe tiếng tích tắc của những chiếc đồng hồ khác vang lên, rồi lặng lẽ nhìn chiếc đồng hồ cũ trên tường. Có người hỏi sao ông không sửa nó. Ông chỉ cười, nói rằng có những thứ chạy lại được, còn có những thứ phải để yên.",
					"partial_answer": "Người thợ đồng hồ già đã sửa mọi chiếc đồng hồ trong ngôi làng, trừ chiếc của mình. Kim đồng hồ dừng lại đúng giờ người vợ qua đời, và ông không đủ can đảm để sửa lại. Mỗi sáng ông mở cửa hiệu, nghe tiếng tích tắc của những chiếc đồng hồ khác rồi lặng nhìn chiếc cũ trên tường. Có người hỏi sao ông không sửa nó. Ông chỉ cười, nói rằng có những thứ chạy lại được, còn có những thứ phải để yên như vậy.",
					"explain": "Bản rút gọn bỏ “lên dây” và thay bằng “sửa lại”, nên mất chi tiết quan trọng nhất của kết đoạn."
				}
			]
		},
		{
			"id": "Q-ESSAY-02",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_ESSAY,
			"topic": "Dịch đoạn đối thoại ngắn",
			"prompt": "Dịch đoạn đối thoại sau sang tiếng Việt, giữ đúng thái độ và quan hệ nhân vật.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Ngươi có biết tội?” Hoàng thượng hỏi. “Thần biết,” nàng đáp, “nhưng thần không hối hận.” Cả điện im phăng phắc, chỉ còn tiếng chuông gió ngoài hành lang.",
					"instruction": "Dịch 80–120 từ. Giữ đủ: tội, Hoàng thượng, không hối hận; giữ đúng lễ nghi.",
					"min_words": 80,
					"keywords": ["tội", "hoàng thượng", "không hối hận"],
					"register_words": ["thần", "nàng"],
					"register_target": 2,
					"model_answer": "“Ngươi có biết tội?” Hoàng thượng hỏi. “Thần biết,” nàng đáp, “nhưng thần không hối hận.” Cả điện im phăng phắc, chỉ còn tiếng chuông gió ngoài hành lang. Nàng quỳ giữa sân điện, tà áo trắng trải trên nền đá lạnh. Không ai dám thở mạnh. Vị Hoàng thượng trẻ nhìn nàng rất lâu, như cố tìm trong mắt nàng một chút sợ hãi. Nhưng ở đó chỉ có sự bình thản của người đã quyết xong mọi chuyện. Người chậm rãi nói: “Trẫm cho ngươi một cơ hội cuối cùng.” Nàng cúi đầu: “Thần đã dùng hết cơ hội của mình rồi.”",
					"partial_answer": "“Ngươi có biết tội?” Hoàng thượng hỏi. “Thần biết,” nàng đáp, “nhưng thần không hối hận.” Cả điện im phăng phắc, chỉ còn tiếng chuông gió ngoài hành lang. Nàng quỳ giữa sân điện, tà áo trắng trải trên nền đá lạnh. Không ai dám thở mạnh. Vị vua trẻ nhìn nàng rất lâu, như cố tìm một chút sợ hãi trong mắt nàng. Nhưng ở đó chỉ có sự bình thản. Người chậm rãi nói: “Trẫm cho ngươi một cơ hội cuối cùng.” Nàng cúi đầu: “Thần đã dùng hết cơ hội của mình rồi.”",
					"explain": "Bản rút gọn đổi “Hoàng thượng” thành “vị vua trẻ”, làm mất cách gọi nghi thức đã xuất hiện ở câu mở."
				},
				{
					"id": "v2",
					"context": "Gốc: “Why did you come back?” she asked. “Because the door was still open,” he said, and did not look at her.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: quay về, cánh cửa, vẫn mở; giữ đúng khoảng cách giữa hai người.",
					"min_words": 80,
					"keywords": ["quay về", "cánh cửa", "vẫn mở"],
					"register_words": ["cô", "anh"],
					"register_target": 2,
					"model_answer": "“Sao anh lại quay về?” cô hỏi. “Bởi vì cánh cửa vẫn mở,” anh đáp, và không nhìn cô. Căn phòng ngập mùi cà phê nguội và ánh sáng của một buổi chiều sắp tàn. Cô đứng tựa vào khung cửa, tay vẫn cầm chìa khóa như giữ một lời buộc tội. Anh ngồi xuống chiếc ghế cũ, nhìn ra ngoài cửa sổ, nơi con phố bắt đầu lên đèn. Cả hai đều biết câu trả lời chưa đủ. Nhưng không ai muốn là người phá vỡ sự im lặng đầu tiên sau nhiều năm.",
					"partial_answer": "“Sao anh lại quay về?” cô hỏi. “Bởi vì cánh cửa vẫn mở,” anh đáp, và không nhìn cô. Căn phòng ngập mùi cà phê nguội và ánh sáng của một buổi chiều sắp tàn. Cô đứng tựa vào khung cửa, tay vẫn cầm chìa khóa như giữ một lời buộc tội. Anh ngồi xuống chiếc ghế cũ, nhìn ra ngoài cửa sổ, nơi con phố bắt đầu lên đèn. Cả hai đều biết câu trả lời chưa đủ. Nhưng không ai muốn là người phá vỡ im lặng đầu tiên sau nhiều năm.",
					"explain": "Bản rút gọn giữ đủ ba từ khóa nhưng cắt “sự” và một số nhịp ngắt, làm câu cuối mất độ chùng."
				}
			]
		}
	]


# ---------------------------------------------------------------- Bài kiểm tra nâng cao (Bậc 3)

static func _advanced_items() -> Array:
	return [
		{
			"id": "Q-ADV-STYLE-01",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Thành ngữ Hán Việt trong thoại",
			"advanced": true,
			"prompt": "Xử lý thành ngữ sao cho giữ nghĩa bóng và đúng thái độ người nói.",
			"variants": [
				{
					"id": "v1",
					"context": "“Nhất tiễn hạ song điêu. Ngươi muốn ta vừa mất lòng trưởng lão, vừa mất cả bảo vật, đúng không?” – hắn cười nhạt.",
					"instruction": "Câu nào giữ đúng nghĩa “một việc hại ta hai lần”?",
					"options": [
						"Một mũi tên bắn rơi hai con chim. Ngươi muốn ta vừa mất lòng trưởng lão, vừa mất bảo vật, đúng không?",
						"Một mũi tên trúng hai con nhạn. Ngươi muốn ta vừa mất lòng trưởng lão, vừa mất cả bảo vật, đúng không?",
						"Một công đôi việc. Ngươi muốn ta vừa mất lòng trưởng lão, vừa mất cả bảo vật, đúng không?",
						"Hai con chim, một phát bắn. Ngươi muốn lấy lòng trưởng lão và giữ bảo vật, đúng không?"
					],
					"answer": 1,
					"explain": "“Nhất tiễn hạ song điêu” ở đây mang nghĩa bị hại hai lần; “một công đôi việc” là nghĩa tích cực nên sai hướng."
				},
				{
					"id": "v2",
					"context": "“Thả hổ về rừng, sớm muộn gì ngươi cũng phải hối hận.” – mưu sĩ nói, rồi đặt thanh gươm xuống bàn.",
					"instruction": "Câu nào giữ đúng ẩn dụ và sắc thái cảnh báo?",
					"options": [
						"Thả con hổ về rừng, kiểu gì ngươi cũng hối hận.",
						"Thả hổ về rừng, sớm muộn ngươi cũng phải hối hận.",
						"Để kẻ thù đi, ngươi sẽ hối hận.",
						"Thả hổ về núi, ngươi sẽ phải trả giá."
					],
					"answer": 1,
					"explain": "Bản 2 giữ đúng thành ngữ và nhịp cảnh báo; bản 3 làm mất hình ảnh, bản 4 đổi “rừng” thành “núi”."
				}
			]
		},
		{
			"id": "Q-ADV-STYLE-02",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Giọng mỉa mai cung đình",
			"advanced": true,
			"prompt": "Giữ nguyên giọng mỉa mai, không giải thích thay tác giả.",
			"variants": [
				{
					"id": "v1",
					"context": "“Thật là một vị quan thanh liêm,” hắn nói, mắt liếc chiếc rương vàng dưới sàn.",
					"instruction": "Bản nào giữ được độ chua của câu?",
					"options": [
						"“Thật là một vị quan thanh liêm,” hắn nói, mắt liếc chiếc rương vàng dưới sàn.",
						"“Đúng là một vị quan thanh liêm,” hắn khen, mắt liếc chiếc rương vàng dưới sàn.",
						"“Thật là một vị quan thanh liêm!” hắn mỉa mai, mắt liếc chiếc rương vàng dưới sàn.",
						"“Quả là một vị quan trong sạch,” hắn nói, rồi chỉ tay vào chiếc rương vàng."
					],
					"answer": 0,
					"explain": "Chi tiết “mắt liếc chiếc rương” đã đủ tạo mỉa mai; thêm “mỉa mai” là giải thích thay người đọc, “khen” thì sai hẳn."
				},
				{
					"id": "v2",
					"context": "“Cảm ơn ngươi đã đến muộn, để ta có dịp ngắm tuyết thêm nửa canh giờ.” – Thái hậu nói, giọng không cao không thấp.",
					"instruction": "Bản nào giữ đúng vẻ lịch sự đáng sợ?",
					"options": [
						"“Cảm ơn ngươi đã đến muộn, để ta có dịp ngắm tuyết thêm nửa canh giờ.”",
						"“Cảm ơn ngươi vì đã đến trễ, ta lại được ngắm tuyết thêm nửa canh giờ.”",
						"“Ngươi đến muộn thật đấy, nhưng thôi, ta được ngắm tuyết thêm nửa canh giờ.”",
						"“Ta rất cảm kích vì ngươi đến muộn, nhờ vậy ta được ngắm tuyết lâu hơn.”"
					],
					"answer": 0,
					"explain": "Bản gốc giữ câu cảm ơn trọn vẹn và để “giọng không cao không thấp” làm việc; các bản còn lại hoặc giải thích, hoặc làm mất độ lạnh."
				}
			]
		},
		{
			"id": "Q-ADV-STYLE-03",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Người kể chuyện không đáng tin",
			"advanced": true,
			"prompt": "Giữ đúng sự mơ hồ có chủ đích của người kể chuyện.",
			"variants": [
				{
					"id": "v1",
					"context": "“Ta chưa từng nói dối nàng. Ít nhất, đó là điều ta vẫn tự nhủ mỗi đêm.”",
					"instruction": "Bản nào không làm mất sự tự dối mình?",
					"options": [
						"“Ta chưa từng nói dối nàng. Ít nhất, đó là điều ta vẫn tự nhủ mỗi đêm.”",
						"“Ta chưa từng nói dối nàng, dù trong lòng ta biết đó là lời dối trá.”",
						"“Ta chưa từng nói dối nàng. Ta chỉ giấu nàng vài điều.”",
						"“Ta chưa từng nói dối nàng. Mỗi đêm ta đều nhắc mình như vậy để khỏi hối hận.”"
					],
					"answer": 0,
					"explain": "Câu gốc để người đọc tự nghi ngờ; bản 2 phá vỡ mơ hồ, bản 3 thêm nội dung, bản 4 giải thích động cơ."
				},
				{
					"id": "v2",
					"context": "“Có lẽ hắn đã chết. Có lẽ hắn chưa từng tồn tại. Trong căn nhà này, hai điều đó chẳng khác gì nhau.”",
					"instruction": "Bản nào giữ được cú lặp có chủ đích?",
					"options": [
						"Có lẽ hắn đã chết. Có lẽ hắn chưa từng tồn tại. Trong căn nhà này, hai điều đó chẳng khác gì nhau.",
						"Hắn có thể đã chết hoặc chưa từng tồn tại; trong căn nhà này điều đó không quan trọng.",
						"Có lẽ hắn đã chết. Có lẽ hắn chưa từng tồn tại, và điều đó khiến tôi sợ.",
						"Hắn chắc hẳn đã chết, vì chưa ai từng thấy hắn trong căn nhà này."
					],
					"answer": 0,
					"explain": "Cú lặp “Có lẽ… Có lẽ…” tạo nhịp ám ảnh; gộp câu hoặc thêm cảm xúc làm mất chất."
				}
			]
		},
		{
			"id": "Q-ADV-STYLE-04",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Chơi chữ Hán Việt",
			"advanced": true,
			"prompt": "Giữ độc thoại có chơi chữ mà không biến thành bài giảng.",
			"variants": [
				{
					"id": "v1",
					"context": "“Giang sơn dễ đổi, bản tính khó dời. Ngươi đổi được triều đại, đổi được cả thiên hạ, nhưng không đổi được chính mình.”",
					"instruction": "Bản nào giữ đúng cặp đối và nhịp?",
					"options": [
						"“Giang sơn dễ đổi, bản tính khó dời. Ngươi đổi được triều đại, đổi được cả thiên hạ, nhưng không đổi được chính mình.”",
						"“Đất nước dễ thay, tính cách khó đổi. Ngươi thay được triều đại và cả thiên hạ, nhưng không thay được chính mình.”",
						"“Giang sơn có thể đổi, bản tính thì không. Ngươi có thể đổi triều đại, thậm chí cả thiên hạ, nhưng bản chất con người thì không.”",
						"“Giang sơn dễ đổi nhưng bản tính khó dời; ngươi đổi được mọi thứ trừ chính mình.”"
					],
					"answer": 0,
					"explain": "Bản 1 giữ nguyên thành ngữ và phép đối; bản 2 làm mất sắc thái Hán Việt, bản 3–4 rút gọn hoặc đổi nhịp."
				},
				{
					"id": "v2",
					"context": "“Danh chính ngôn thuận. Bốn chữ ấy, ngươi đã dùng để cướp đi tất cả.”",
					"instruction": "Bản nào giữ đúng sự lạnh của một lời buộc tội?",
					"options": [
						"“Danh chính ngôn thuận. Bốn chữ ấy, ngươi đã dùng để cướp đi tất cả.”",
						"“Danh chính ngôn thuận, bốn chữ đó ngươi dùng để cướp hết mọi thứ.”",
						"“Ngươi đã nhân danh sự chính đáng để cướp đi tất cả.”",
						"“Danh chính ngôn thuận! Chỉ bốn chữ mà ngươi cướp đi tất cả.”"
					],
					"answer": 0,
					"explain": "Bản 1 giữ câu tách và dấu phẩy ngắt sau “Bốn chữ ấy”; bản 3 giải thích, bản 4 đổi cấu trúc."
				}
			]
		},
		{
			"id": "Q-ADV-STYLE-05",
			"part": AssessmentTypes.PART_STYLE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Tiếng lóng trong kỳ ảo",
			"advanced": true,
			"prompt": "Việt hoá tiếng lóng game trong bối cảnh kỳ ảo mà không phá không khí.",
			"variants": [
				{
					"id": "v1",
					"context": "“Con boss cuối tuần này khó nhằn thật, nhưng phần thưởng thì không uổng công cày.” – gã lính đánh thuê nói trong quán rượu.",
					"instruction": "Câu nào tự nhiên với độc giả kỳ ảo Việt?",
					"options": [
						"“Con boss cuối tuần này khó nhằn thật, nhưng phần thưởng thì không uổng công cày.”",
						"“Con quái cuối tuần này khó nhằn thật, nhưng phần thưởng thì không uổng công.”",
						"“Con trùm cuối tuần này khó nhằn thật, nhưng phần thưởng thì không uổng công cày.”",
						"“Con quái vật cuối cùng của tuần này thật khó đối phó, nhưng phần thưởng xứng đáng với công sức.”"
					],
					"answer": 2,
					"explain": "“Trùm” là cách Việt hoá “boss” giữ được giọng game thủ trong bối cảnh kỳ ảo; “quái” mất sắc thái, câu 4 quá trang trọng."
				},
				{
					"id": "v2",
					"context": "“Cậu ta buff cho cả đội một lượt khiên, rồi rút lui như chưa từng xuất hiện.”",
					"instruction": "Bản nào giữ đúng nhịp hành động?",
					"options": [
						"“Cậu ta buff cho cả đội một lượt khiên, rồi rút lui như chưa từng xuất hiện.”",
						"“Cậu ta tăng phòng thủ cho cả đội một lượt, rồi rút lui như chưa từng xuất hiện.”",
						"“Cậu ta ban cho cả đội một lớp khiên, rồi rút lui như chưa từng xuất hiện.”",
						"“Cậu ta hỗ trợ cả đội bằng một lớp khiên, sau đó rút lui như thể chưa từng có mặt.”"
					],
					"answer": 2,
					"explain": "“Ban cho … một lớp khiên” giữ được chất kỳ ảo và nghĩa buff; “tăng phòng thủ” là thuật ngữ khô, câu 4 mất nhịp."
				}
			]
		},
		{
			"id": "Q-ADV-CMP-01",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Sắc thái tình thái",
			"advanced": true,
			"prompt": "Chọn bản dịch giữ đúng tình thái (modality) của câu gốc.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Ngươi lẽ ra phải chết từ lâu rồi.”",
					"instruction": "Bản nào giữ đúng ý trách móc, không biến thành phỏng đoán?",
					"options": [
						"Ngươi có lẽ đã chết từ lâu rồi.",
						"Lẽ ra ngươi phải chết từ lâu rồi.",
						"Ngươi chắc chắn đã chết từ lâu rồi.",
						"Ngươi nên chết từ lâu rồi thì hơn."
					],
					"answer": 1,
					"explain": "“Lẽ ra phải” diễn tả điều đáng lẽ xảy ra nhưng không xảy ra; các bản còn lại đổi thành phỏng đoán hoặc lời khuyên."
				},
				{
					"id": "v2",
					"context": "Gốc: “Nàng hẳn đã biết, nhưng vẫn chọn im lặng.”",
					"instruction": "Bản nào giữ đúng mức độ suy đoán?",
					"options": [
						"Nàng chắc chắn đã biết, nhưng vẫn chọn im lặng.",
						"Nàng hẳn đã biết, nhưng vẫn chọn im lặng.",
						"Nàng có thể đã biết, nhưng vẫn chọn im lặng.",
						"Nàng biết rõ, nhưng vẫn chọn im lặng."
					],
					"answer": 1,
					"explain": "“Hẳn” là suy đoán có căn cứ nhưng chưa khẳng định; “chắc chắn” và “biết rõ” nâng mức chắc chắn, “có thể” hạ quá thấp."
				}
			]
		},
		{
			"id": "Q-ADV-CMP-02",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Thể và thời",
			"advanced": true,
			"prompt": "Chọn bản dịch giữ đúng thể hoàn thành / tiếp diễn.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Hắn vừa bước vào thì đèn tắt.”",
					"instruction": "Bản nào giữ đúng quan hệ vừa – thì?",
					"options": [
						"Hắn đã từng bước vào, rồi đèn tắt.",
						"Hắn vừa bước vào thì đèn tắt.",
						"Hắn bước vào, và đèn đã tắt từ trước.",
						"Hắn đang bước vào khi đèn tắt."
					],
					"answer": 1,
					"explain": "“Vừa… thì…” đánh dấu hai việc sát nhau; “đã từng” đổi thành kinh nghiệm, câu 3–4 đổi quan hệ thời gian."
				},
				{
					"id": "v2",
					"context": "Gốc: “Suốt ba năm, nàng chưa một lần nhắc tên hắn.”",
					"instruction": "Bản nào giữ đúng tính liên tục đến hiện tại?",
					"options": [
						"Trong ba năm, nàng đã không nhắc tên hắn một lần.",
						"Suốt ba năm, nàng chưa một lần nhắc tên hắn.",
						"Ba năm trước, nàng không nhắc tên hắn.",
						"Nàng đã từng nhắc tên hắn ba năm trước."
					],
					"answer": 1,
					"explain": "“Chưa một lần” giữ được khoảng thời gian kéo dài tới hiện tại; các bản còn lại đóng khung quá khứ hoặc đảo nghĩa."
				}
			]
		},
		{
			"id": "Q-ADV-CMP-03",
			"part": AssessmentTypes.PART_COMPARE,
			"kind": AssessmentTypes.KIND_MCQ,
			"topic": "Sai tầng giọng",
			"advanced": true,
			"prompt": "Chọn bản dịch không làm lệch tầng giọng của người nói.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Nô tài xin phép cáo lui, kẻo nương nương còn phải nghỉ ngơi.”",
					"instruction": "Bản nào giữ đúng thân phận thái giám?",
					"options": [
						"Tôi xin phép về, để bà nghỉ ngơi.",
						"Nô tài xin phép cáo lui, kẻo nương nương còn phải nghỉ ngơi.",
						"Thần xin cáo lui để nương nương nghỉ ngơi.",
						"Em xin phép đi trước, chị nghỉ ngơi nhé."
					],
					"answer": 1,
					"explain": "“Nô tài” đúng thân phận thái giám; “thần” là quan, “em” phá hoàn toàn bối cảnh."
				},
				{
					"id": "v2",
					"context": "Gốc: “Kính gửi tiên sinh, chuyện năm xưa nay đã thành tro bụi, xin người chớ bận lòng.”",
					"instruction": "Bản nào giữ đúng giọng thư từ cổ?",
					"options": [
						"Gửi anh, chuyện cũ giờ thành tro rồi, đừng nghĩ nữa.",
						"Kính gửi tiên sinh, chuyện năm xưa nay đã thành tro bụi, xin người chớ bận lòng.",
						"Thưa ngài, mọi chuyện cũ đã qua, mong ngài đừng bận tâm.",
						"Kính thưa quý ông, những chuyện năm xưa đã hóa tro bụi, xin ông đừng bận lòng."
					],
					"answer": 1,
					"explain": "Bản 1 giữ đúng từ xưng hô và nhịp thư cổ; các bản còn lại dùng ngôn ngữ hành chính hiện đại hoặc quá suồng."
				}
			]
		},
		{
			"id": "Q-ADV-ESSAY-01",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_ESSAY,
			"topic": "Tự luận nâng cao · thành ngữ dày",
			"advanced": true,
			"prompt": "Dịch đoạn văn giàu thành ngữ sau, giữ đúng nhịp và sắc thái triết lý.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “Lòng người như nước, chảy xuôi thì dễ, ngược dòng thì khó. Ngươi giữ được thiên hạ, chưa chắc giữ được một chữ tín.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: lòng người, nước, ngược dòng, thiên hạ, chữ tín.",
					"min_words": 80,
					"keywords": ["lòng người", "nước", "ngược dòng", "thiên hạ", "chữ tín"],
					"register_words": ["ngươi", "ta"],
					"register_target": 2,
					"model_answer": "Lòng người chẳng khác nào dòng nước: xuôi theo thì dễ, ngược dòng mới khó. Ngươi có thể giữ được thiên hạ trong tay, nhưng chưa chắc giữ nổi một chữ tín. Ta đã thấy bao kẻ đứng trên ngai vàng mà lời nói nhẹ như bụi. Họ thắng được quân địch, thua chính mình. Bởi vậy ta mới nói: cái khó nhất không phải là mở rộng bờ cõi, mà là để người ta tin mình đến tận cùng. Nước có thể đổi dòng, người có thể đổi ngôi, chỉ chữ tín đã mất thì khó lòng tìm lại.",
					"partial_answer": "Lòng người chẳng khác nào dòng nước: xuôi theo thì dễ, còn đi mãi mới khó. Ngươi có thể giữ được thiên hạ trong tay, nhưng chưa chắc giữ nổi một lời hứa. Ta đã thấy bao kẻ đứng trên ngai vàng mà lời nói nhẹ như bụi. Họ thắng được quân địch, thua chính mình. Bởi vậy ta mới nói: cái khó nhất không phải mở rộng bờ cõi, mà là để người ta tin mình đến tận cùng. Nước có thể đổi dòng, người có thể đổi ngôi.",
					"explain": "Bản rút gọn đổi “ngược dòng” thành “đi mãi” và “chữ tín” thành “lời hứa”, mất hai trụ nghĩa của đoạn."
				},
				{
					"id": "v2",
					"context": "Gốc: “Gần mực thì đen, gần đèn thì sáng. Ngươi chọn đứng cạnh ai, chính là chọn con đường mình sẽ đi.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: mực, đèn, đứng cạnh, con đường; giữ giọng khuyên răn.",
					"min_words": 80,
					"keywords": ["mực", "đèn", "đứng cạnh", "con đường"],
					"register_words": ["ngươi"],
					"register_target": 1,
					"model_answer": "Gần mực thì đen, gần đèn thì sáng. Ngươi chọn đứng cạnh ai, chính là chọn con đường mình sẽ đi. Có kẻ tưởng mình đủ mạnh để bước vào chốn tối mà không bị vấy bẩn, rồi một ngày quay đầu lại mới thấy bàn tay đã lấm. Cũng có người chỉ cần một ngọn đèn nhỏ bên cạnh là đủ nhìn rõ lối về. Ta không khuyên ngươi tránh hết bóng tối, chỉ khuyên ngươi đừng gọi bóng tối là bạn. Chọn bạn là chọn số phận, và số phận thì không dễ đổi như áo.",
					"partial_answer": "Gần mực thì đen, gần đèn thì sáng. Ngươi chọn đứng cạnh ai, chính là chọn đường mình sẽ đi. Có kẻ tưởng mình đủ mạnh để bước vào chốn tối mà không bị vấy bẩn, rồi một ngày quay đầu lại mới thấy bàn tay đã lấm. Cũng có người chỉ cần một ngọn đèn nhỏ bên cạnh là đủ nhìn rõ lối về. Ta không khuyên ngươi tránh hết bóng tối, chỉ khuyên ngươi đừng gọi bóng tối là bạn.",
					"explain": "Bản rút gọn thay “con đường” bằng “đường”, mất một từ khóa nhưng vẫn giữ được phần lớn hình ảnh."
				}
			]
		},
		{
			"id": "Q-ADV-ESSAY-02",
			"part": AssessmentTypes.PART_VIOLATION,
			"kind": AssessmentTypes.KIND_ESSAY,
			"topic": "Tự luận nâng cao · đại từ mơ hồ",
			"advanced": true,
			"prompt": "Dịch đoạn văn có đại từ mơ hồ, giữ đúng sự nhập nhằng có chủ đích.",
			"variants": [
				{
					"id": "v1",
					"context": "Gốc: “She told him that she would not wait any longer, but he still believed it was his own voice speaking.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: nàng, hắn, không chờ, giọng nói, tin.",
					"min_words": 80,
					"keywords": ["nàng", "hắn", "không chờ", "giọng nói", "tin"],
					"register_words": ["nàng", "hắn"],
					"register_target": 2,
					"model_answer": "Nàng nói với hắn rằng nàng sẽ không chờ thêm nữa. Hắn nghe rất rõ, từng chữ một, nhưng trong lòng hắn vẫn tin đó là giọng nói của chính mình. Căn phòng chìm trong ánh chiều nhợt nhạt, chiếc đồng hồ trên tường chạy chậm hơn bình thường. Hắn nhìn bóng nàng in trên sàn, thấy nó dài ra rồi mờ dần. Có lẽ hắn đã chờ lâu đến mức quên mất ai là người sắp rời đi. Nàng đứng dậy, mở cửa, và không quay lại. Hắn vẫn ngồi đó, nghe giọng nói ấy lặp lại trong đầu, không rõ của ai.",
					"partial_answer": "Nàng nói với hắn rằng nàng sẽ không chờ thêm nữa. Hắn nghe rất rõ, từng chữ một, nhưng trong lòng hắn vẫn tin đó là giọng nói của chính mình. Căn phòng chìm trong ánh chiều nhợt nhạt, chiếc đồng hồ trên tường chạy chậm hơn bình thường. Hắn nhìn bóng nàng in trên sàn, thấy nó dài ra rồi mờ dần. Có lẽ hắn đã chờ lâu đến mức quên mất ai là người sắp rời đi. Nàng đứng dậy, mở cửa, và không quay lại.",
					"explain": "Bản rút gọn bỏ câu cuối, làm mất sự nhập nhằng “giọng nói của ai”, nên luận điểm mơ hồ bị giảm."
				},
				{
					"id": "v2",
					"context": "Gốc: “Khi người kể chuyện nói ‘tôi’, ông ta có thể đang nói về chính mình, hoặc về người đã khuất.”",
					"instruction": "Dịch 80–120 từ. Giữ đủ: người kể chuyện, tôi, chính mình, người đã khuất.",
					"min_words": 80,
					"keywords": ["người kể chuyện", "tôi", "chính mình", "người đã khuất"],
					"register_words": ["ông"],
					"register_target": 1,
					"model_answer": "Khi người kể chuyện nói “tôi”, ông ta có thể đang nói về chính mình, hoặc cũng có thể đang nói về người đã khuất. Đó là điều khiến cuốn sách vừa như một lời tự thú, vừa như một bài ai điếu. Người đọc càng đi sâu, càng khó phân biệt đâu là ký ức thật, đâu là phần ký ức ông ta đã viết lại để tự tha thứ. Có những đoạn, chữ “tôi” đứng một mình giữa trang giấy, không rõ thuộc về ai. Và chính sự không rõ ấy lại là điều chân thật nhất trong toàn bộ câu chuyện.",
					"partial_answer": "Khi người kể chuyện nói “tôi”, ông ta có thể đang nói về chính mình, hoặc cũng có thể đang nói về một người khác. Đó là điều khiến cuốn sách vừa như một lời tự thú, vừa như một bài ai điếu. Người đọc càng đi sâu, càng khó phân biệt đâu là ký ức thật, đâu là phần ký ức ông ta đã viết lại để tự tha thứ. Có những đoạn, chữ “tôi” đứng một mình giữa trang giấy, không rõ thuộc về ai.",
					"explain": "Bản rút gọn thay “người đã khuất” bằng “một người khác”, làm mất tầng nghĩa tang tóc của nguyên tác."
				}
			]
		}
	]


static func seed_stats() -> Dictionary:
	return {}
