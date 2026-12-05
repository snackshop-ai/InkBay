class_name ReviewerQuestionBank
extends RefCounted

# Kho đề xác thực ngôn ngữ bản địa (chứng chỉ REVIEWER).
# 12 ngôn ngữ x 5 câu; câu hỏi và lựa chọn viết bằng chính ngôn ngữ đang xác thực
# để người bản ngữ đọc trực tiếp, không phải dịch qua tiếng Việt.
# Mỗi câu có 3 lựa chọn; "answer" là chỉ số đáp án đúng.

const QUESTIONS_PER_LANGUAGE := 5

const QUESTIONS := {
	"vi": [
		{"prompt": "Trong câu “Cô khẽ thở dài, mắt vẫn hướng ra cửa.”, sắc thái phù hợp nhất là gì?",
			"options": ["Cô đang chờ đợi hoặc còn lưu luyến.", "Cô nhìn thấy một món đồ ngoài cửa.", "Cô vừa chạy thật nhanh."], "answer": 0},
		{"prompt": "Từ “vương vấn” trong cảnh chia tay gần nghĩa nhất với:",
			"options": ["Còn lưu luyến, chưa nỡ rời đi.", "Bực bội vì bị làm phiền.", "Vội vàng quên hết mọi chuyện."], "answer": 0},
		{"prompt": "Người chị lớn tuổi gọi em trai nhỏ tuổi tự nhiên nhất bằng cặp xưng hô nào?",
			"options": ["Tôi – ngài", "Chị – em", "Cô – bác"], "answer": 1},
		{"prompt": "“Anh ấy cười nhạt.” thể hiện điều gì?",
			"options": ["Niềm vui sảng khoái.", "Nụ cười thiếu thiện chí hoặc chua chát.", "Tiếng cười rất to."], "answer": 1},
		{"prompt": "Câu “Ngoài kia mưa vẫn rơi, như chưa từng có ai rời đi.” nghiêng về:",
			"options": ["Tả thời tiết thuần túy.", "Gợi nỗi buồn và sự trống trải sau chia ly.", "Thông báo đường trơn trượt."], "answer": 1}
	],
	"en": [
		{"prompt": "“A silence settled over the room.” What does it feel closest to?",
			"options": ["The room grew quiet and heavy.", "The room started to talk.", "The room became unpleasantly loud."], "answer": 0},
		{"prompt": "“Her voice faltered.” means:",
			"options": ["Her voice shook and almost stopped.", "She changed her accent.", "She walked out while speaking."], "answer": 0},
		{"prompt": "Which address is most natural from a shopkeeper to a regular adult customer?",
			"options": ["Hey, kid.", "Good morning, sir.", "Oi, you."], "answer": 1},
		{"prompt": "“He kept the memory at arm’s length.” suggests:",
			"options": ["He held it emotionally distant.", "He measured it by hand.", "He wrote it down at once."], "answer": 0},
		{"prompt": "In a review, “the ending lands” means:",
			"options": ["The ending feels weak.", "The ending has real impact.", "The ending is missing."], "answer": 1}
	],
	"zh": [
		{"prompt": "“房间里一下子静了下来。”最接近哪种语气？",
			"options": ["空气变得安静而沉重。", "房间开始有人说话。", "房间吵闹得刺耳。"], "answer": 0},
		{"prompt": "“她的声音发颤。”表示什么？",
			"options": ["她说话时声音发抖。", "她换了一种口音。", "她边说边走开。"], "answer": 0},
		{"prompt": "对年长的邻居打招呼，哪一句最自然？",
			"options": ["喂，老头。", "阿姨，您好。", "你，过来。"], "answer": 1},
		{"prompt": "“他把那段记忆搁在一边。”更接近哪种意思？",
			"options": ["他刻意与这段记忆保持情感距离。", "他用尺子量了记忆。", "他立刻把记忆写下来。"], "answer": 0},
		{"prompt": "书评里说“结尾收得住”，意思是：",
			"options": ["结尾很仓促。", "结尾干净有力，情绪落点稳。", "结尾缺失。"], "answer": 1}
	],
	"ja": [
		{"prompt": "「部屋がしんと静まり返った。」に最も近いニュアンスは？",
			"options": ["空気が静かで重くなった。", "部屋で話し声が始まった。", "部屋がうるさくなった。"], "answer": 0},
		{"prompt": "「彼女の声が震えた。」が表すのは？",
			"options": ["声が揺れて途切れそうになった。", "別のなまりに変わった。", "話しながら歩き出した。"], "answer": 0},
		{"prompt": "年上の隣人への呼びかけとして自然なのは？",
			"options": ["おい、じいさん。", "佐藤さん、おはようございます。", "そこの君、来い。"], "answer": 1},
		{"prompt": "「彼はその記憶を遠ざけていた。」に近いのは？",
			"options": ["感情の面で距離を置いていた。", "手で記憶の長さを測っていた。", "すぐに書き留めていた。"], "answer": 0},
		{"prompt": "書評で「結末が効いている」と言うときの意味は？",
			"options": ["結末が急すぎる。", "結末に確かな余韻と手応えがある。", "結末が欠けている。"], "answer": 1}
	],
	"ko": [
		{"prompt": "“방 안이 순식간에 조용해졌다.”와 가장 가까운 분위기는?",
			"options": ["공기가 조용하고 무거워졌다.", "방 안에서 대화가 시작됐다.", "방이 시끄러워졌다."], "answer": 0},
		{"prompt": "“그녀의 목소리가 떨렸다.”의 의미는?",
			"options": ["목소리가 떨리며 거의 멈췄다.", "말투가 다른 사투리로 바뀌었다.", "말하면서 걸어 나갔다."], "answer": 0},
		{"prompt": "윗집 어른에게 건네는 인사로 가장 자연스러운 것은?",
			"options": ["야, 영감.", "어머니, 안녕하세요.", "거기 너, 이리 와."], "answer": 1},
		{"prompt": "“그는 그 기억을 멀리 두었다.”에 가장 가까운 뜻은?",
			"options": ["감정적으로 거리를 두었다.", "손으로 기억의 길이를 쟀다.", "즉시 기록해 두었다."], "answer": 0},
		{"prompt": "서평에서 “결말이 살아 있다”는 말은?",
			"options": ["결말이 갑작스럽다.", "결말이 단단한 여운을 남긴다.", "결말이 빠져 있다."], "answer": 1}
	],
	"es": [
		{"prompt": "«Un silencio se posó en la habitación.» ¿A qué se acerca más?",
			"options": ["La habitación se volvió silenciosa y densa.", "La habitación empezó a hablar.", "La habitación se volvió estridente."], "answer": 0},
		{"prompt": "«Su voz se quebró.» significa:",
			"options": ["Le tembló la voz y casi se detuvo.", "Cambió de acento.", "Se marchó hablando."], "answer": 0},
		{"prompt": "¿Cuál es el trato más natural de un tendero a un cliente adulto habitual?",
			"options": ["Oye, chaval.", "Buenos días, señor.", "Eh, tú."], "answer": 1},
		{"prompt": "«Mantuvo el recuerdo a distancia.» sugiere:",
			"options": ["Lo mantuvo emocionalmente lejos.", "Midió el recuerdo con la mano.", "Lo anotó de inmediato."], "answer": 0},
		{"prompt": "En una reseña, «el final funciona» quiere decir:",
			"options": ["El final es flojo.", "El final tiene verdadero impacto.", "Falta el final."], "answer": 1}
	],
	"fr": [
		{"prompt": "« Un silence s’est posé sur la pièce. » évoque plutôt :",
			"options": ["La pièce est devenue silencieuse et pesante.", "La pièce s’est mise à parler.", "La pièce est devenue stridente."], "answer": 0},
		{"prompt": "« Sa voix s’est brisée. » signifie :",
			"options": ["Sa voix a tremblé et s’est presque arrêtée.", "Elle a changé d’accent.", "Elle est partie en parlant."], "answer": 0},
		{"prompt": "Quelle formule est la plus naturelle d’un commerçant à un client adulte habituel ?",
			"options": ["Salut, gamin.", "Bonjour, monsieur.", "Hé, toi."], "answer": 1},
		{"prompt": "« Il tenait le souvenir à distance. » suggère :",
			"options": ["Il le gardait émotionnellement loin.", "Il mesurait le souvenir à la main.", "Il l’a noté aussitôt."], "answer": 0},
		{"prompt": "Dans une critique, « la fin fonctionne » veut dire :",
			"options": ["La fin est plate.", "La fin a un vrai impact.", "Il manque la fin."], "answer": 1}
	],
	"de": [
		{"prompt": "„Eine Stille legte sich über den Raum.“ Wirkt am ehesten so:",
			"options": ["Der Raum wurde still und schwer.", "Der Raum begann zu sprechen.", "Der Raum wurde grell laut."], "answer": 0},
		{"prompt": "„Ihre Stimme stockte.“ bedeutet:",
			"options": ["Ihre Stimme zitterte und stockte fast.", "Sie wechselte den Akzent.", "Sie ging sprechend hinaus."], "answer": 0},
		{"prompt": "Welche Anrede ist für einen Händler gegenüber einem Stammkunden am natürlichsten?",
			"options": ["Hey, Kleiner.", "Guten Morgen, mein Herr.", "He, du da."], "answer": 1},
		{"prompt": "„Er hielt die Erinnerung auf Abstand.“ deutet an:",
			"options": ["Er hielt sie emotional fern.", "Er maß die Erinnerung mit der Hand.", "Er schrieb sie sofort auf."], "answer": 0},
		{"prompt": "In einer Rezension heißt „das Ende sitzt“:",
			"options": ["Das Ende ist schwach.", "Das Ende hat echte Wirkung.", "Das Ende fehlt."], "answer": 1}
	],
	"pt": [
		{"prompt": "«Um silêncio pousou sobre a sala.» soa mais como:",
			"options": ["A sala ficou silenciosa e pesada.", "A sala começou a falar.", "A sala ficou estridente."], "answer": 0},
		{"prompt": "«A voz dela falhou.» significa:",
			"options": ["A voz tremeu e quase parou.", "Ela mudou de sotaque.", "Ela saiu falando."], "answer": 0},
		{"prompt": "Qual tratamento é mais natural de um comerciante para um cliente adulto habitual?",
			"options": ["E aí, moleque.", "Bom dia, senhor.", "Ei, você aí."], "answer": 1},
		{"prompt": "«Ele mantinha a lembrança à distância.» sugere:",
			"options": ["Mantinha-a emocionalmente longe.", "Media a lembrança com a mão.", "Anotava-a na hora."], "answer": 0},
		{"prompt": "Numa resenha, «o final funciona» quer dizer:",
			"options": ["O final é fraco.", "O final tem impacto real.", "Falta o final."], "answer": 1}
	],
	"ru": [
		{"prompt": "«В комнате повисла тишина.» ближе всего к:",
			"options": ["Стало тихо и тяжело.", "В комнате начали разговаривать.", "В комнате стало оглушительно шумно."], "answer": 0},
		{"prompt": "«Её голос дрогнул.» означает:",
			"options": ["Голос задрожал и почти оборвался.", "Она сменила акцент.", "Она ушла, продолжая говорить."], "answer": 0},
		{"prompt": "Какое обращение торговца к постоянному взрослому покупателю естественнее?",
			"options": ["Эй, пацан.", "Доброе утро, уважаемый.", "Эй, ты."], "answer": 1},
		{"prompt": "«Он держал это воспоминание на расстоянии.» означает:",
			"options": ["Он держал его эмоционально далеко.", "Он измерял воспоминание рукой.", "Он сразу его записал."], "answer": 0},
		{"prompt": "В рецензии «финал работает» значит:",
			"options": ["Финал слабый.", "Финал действительно срабатывает.", "Финала нет."], "answer": 1}
	],
	"id": [
		{"prompt": "“Sunyi menyelimuti ruangan.” paling dekat dengan:",
			"options": ["Ruangan menjadi hening dan berat.", "Ruangan mulai ramai dibicarakan.", "Ruangan menjadi sangat bising."], "answer": 0},
		{"prompt": "“Suaranya bergetar.” berarti:",
			"options": ["Suaranya gemetar dan hampir berhenti.", "Ia mengganti logat.", "Ia pergi sambil berbicara."], "answer": 0},
		{"prompt": "Sapaan pedagang kepada pelanggan dewasa langganan yang paling wajar:",
			"options": ["Hei, nak.", "Selamat pagi, Pak.", "Hei, kamu."], "answer": 1},
		{"prompt": "“Ia menjauhkan kenangan itu.” berarti:",
			"options": ["Ia menjaga jarak secara emosional.", "Ia mengukur kenangan dengan tangan.", "Ia langsung mencatatnya."], "answer": 0},
		{"prompt": "Dalam ulasan, “endingnya bekerja” berarti:",
			"options": ["Endingnya lemah.", "Endingnya terasa kuat dan berkesan.", "Endingnya tidak ada."], "answer": 1}
	],
	"th": [
		{"prompt": "“ความเงียบปกคลุมห้องไปทั้งห้อง” ใกล้เคียงกับความรู้สึกใดมากที่สุด",
			"options": ["ห้องเงียบและหนักอึ้ง", "ห้องเริ่มมีคนพูดคุย", "ห้องดังจนแสบหู"], "answer": 0},
		{"prompt": "“เสียงของเธอสั่นเครือ” หมายถึงข้อใด",
			"options": ["เสียงสั่นและแทบจะขาดหาย", "เธอเปลี่ยนสำเนียง", "เธอเดินออกไปพร้อมพูด"], "answer": 0},
		{"prompt": "การทักทายของพ่อค้าแม่ค้าถึงลูกค้าประจำที่เป็นผู้ใหญ่ ข้อใดเป็นธรรมชาติที่สุด",
			"options": ["นี่ เจ้าหนู", "สวัสดีครับคุณลูกค้า", "นี่ แก"], "answer": 1},
		{"prompt": "“เขาเก็บความทรงจำนั้นไว้ห่าง ๆ” ใกล้เคียงกับข้อใด",
			"options": ["เขาเว้นระยะทางอารมณ์", "เขาวัดความยาวความทรงจำด้วยมือ", "เขาจดมันทันที"], "answer": 0},
		{"prompt": "ในบทวิจารณ์ “ตอนจบทำงานได้” หมายถึงข้อใด",
			"options": ["ตอนจบอ่อนแรง", "ตอนจบส่งผลจริงและทิ้งอารมณ์ไว้", "ไม่มีตอนจบ"], "answer": 1}
	]
}


static func languages() -> Array:
	return QUESTIONS.keys()


static func questions_for(code: String) -> Array:
	var key := str(code).strip_edges().to_lower()
	if not QUESTIONS.has(key):
		return []
	return (QUESTIONS[key] as Array).duplicate(true)


static func count_for(code: String) -> int:
	return questions_for(code).size()


static func coverage_issues() -> Array:
	var issues: Array = []
	for code in languages():
		var rows: Array = QUESTIONS.get(str(code), [])
		if rows.size() != QUESTIONS_PER_LANGUAGE:
			issues.append("%s: %d câu (cần %d)" % [code, rows.size(), QUESTIONS_PER_LANGUAGE])
		var seen: Dictionary = {}
		for row in rows:
			var prompt := str((row as Dictionary).get("prompt", ""))
			if prompt.strip_edges().is_empty():
				issues.append("%s: câu hỏi rỗng" % code)
			if seen.has(prompt):
				issues.append("%s: câu hỏi trùng" % code)
			seen[prompt] = true
			var options: Array = (row as Dictionary).get("options", [])
			if options.size() < 3:
				issues.append("%s: thiếu lựa chọn" % code)
			var answer := int((row as Dictionary).get("answer", -1))
			if answer < 0 or answer >= options.size():
				issues.append("%s: đáp án ngoài phạm vi" % code)
	return issues