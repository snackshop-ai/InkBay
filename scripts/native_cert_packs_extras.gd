extends RefCounted

# Bổ sung ngân hàng NATIVE cho 10 ngôn ngữ đã có gói gốc, để mỗi ngôn ngữ đạt
# tối thiểu 20 mục Nhóm A, 20 mục Nhóm B và 20 mục Nhóm C (60 mục/ngôn ngữ).
# Chỉ thêm tình huống ngữ pháp/sắc thái; hồ sơ Nhóm C đã đủ 10/ngôn ngữ trong
# các gói gốc. 100% văn bản, không audio, không phát INK.

const B := preload("res://scripts/native_cert_pack_builder.gd")


static func build() -> Dictionary:
	return {
		"en": _en(),
		"vi": _vi(),
		"zh": _zh(),
		"ja": _ja(),
		"ko": _ko(),
		"es": _es(),
		"fr": _fr(),
		"de": _de(),
		"pt": _pt(),
		"ru": _ru(),
	}


static func _en() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Preposition patterns", "", "Novel · a note left at the front desk", "She apologised for arriving late and insisted on paying for the coffee.", "She apologised to arrive late and insisted to pay for the coffee.", "She apologised for arriving late and insisted to pay the coffee.", "She apologised about arriving late and insisted on paying to the coffee.", "“Apologise for” and “insist on” take an -ing form; B–D break the preposition pattern or the verb form."),
			B.core("x2", "Run-on sentences", "", "Comic · a chase across the rooftops", "The roof was wet, so he slowed down at the corner.", "The roof was wet, he slowed down at the corner.", "The roof was wet he slowed down at the corner.", "The roof was wet, he slowed down, at the corner.", "Two independent clauses need a conjunction, a semicolon or a full stop; B–D are comma splices or run-ons."),
		],
		"nuance": [
			B.core("y1", "Fixed expression", "", "Novel · a guard at the gate", "Keep an eye on the back door while I check the hall.", "Keep an eye at the back door while I check the hall.", "Keep the eye on the back door while I check the hall.", "Keep eyes on the back door while I check the hall.", "“Keep an eye on” is the fixed idiom; B–D change its preposition or article and stop sounding native."),
			B.core("y2", "Service register", "", "Comic · a bookshop counter", "Would you like me to gift-wrap that for you?", "You want wrap?", "Give it here, I wrap.", "I am wrapping it, yes or no?", "A shop assistant offers help with a polite modal; the other lines are abrupt or ungrammatical for the scene."),
			B.core("y3", "Formal letter", "", "Novel · a letter to a landlord", "I am writing to ask whether the boiler can be repaired this week.", "Oi, fix the boiler this week.", "I write for asking if boiler can repair this week.", "Kindly the boiler gets fixed by you this week.", "A formal request keeps a full clause and a polite frame; B–D are rude, ungrammatical or machine-shaped."),
			B.core("y4", "Breaking bad news", "", "Novel · a platform announcement", "I'm afraid the train has been cancelled.", "Bad news: no train, bye.", "The train is afraid cancelled.", "Unfortunately the train has been cancelled, which is afraid.", "“I'm afraid” softens bad news; B is dismissive, C and D misplace the phrase."),
			B.core("y5", "Pronoun reference", "", "Novel · a wake", "She took my hand and told me that my father had been kind to her.", "She took my hand and told me that my father had been kind to him.", "She took my hand and told me that my father had been kind to them.", "She took my hand and told me that my father had been kind to herself.", "The pronoun must point back to “she”; B–D switch person or use a reflexive with no antecedent."),
			B.core("y6", "Address in school", "", "Comic · a pupil speaking to the head teacher", "Excuse me, sir, may I hand this in tomorrow?", "Hey, you, I hand this tomorrow.", "Excuse me, teacher man, tomorrow I give.", "Sir, give this tomorrow, yes?", "A pupil uses a title plus a polite modal; the other lines drop the address system or the syntax."),
		],
	}


static func _vi() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Giới từ & cấu trúc", "", "Truyện · lời nhắn ở quầy lễ tân", "Cô xin lỗi vì đến muộn và nhất quyết trả tiền cà phê.", "Cô xin lỗi đến muộn và nhất quyết trả tiền cà phê.", "Cô xin lỗi vì đến muộn và nhất quyết trả tiền của cà phê.", "Cô xin lỗi vì đã đến muộn và nhất quyết sẽ trả tiền cà phê cho.", "“Xin lỗi vì…” cần giới từ nối nguyên nhân, “trả tiền cà phê” không thêm “của”, và “cho” cuối câu bỏ lửng."),
			B.core("x2", "Chính tả", "", "Truyện · con phố sau mưa", "Những giọt mưa lăn dài trên khung cửa sổ.", "Những giọt mưa lăng dài trên khung cửa sổ.", "Những giọt mưa lăn dài trên khung cửa xổ.", "Những giọt mưa lăn đài trên khung cửa sổ.", "“Lăn” và “cửa sổ” là cách viết chuẩn; B–D sai phụ âm cuối hoặc sai vần."),
		],
		"nuance": [
			B.core("y1", "Thành ngữ", "", "Truyện · một người trẻ trì hoãn việc nhà", "Đừng đợi nước đến chân mới nhảy.", "Đừng đợi nước đến chân rồi hãy nhảy.", "Đừng đợi nước chân mới nhảy.", "Đừng đợi nước tới chân thì nhảy lên.", "“Nước đến chân mới nhảy” là thành ngữ cố định; thêm bớt hoặc đổi động từ làm mất nghĩa."),
			B.core("y2", "Xưng hô với thầy cô", "", "Truyện tranh · học sinh nói với thầy hiệu trưởng", "Thưa thầy, em có thể nộp bài này vào ngày mai không ạ?", "Ê, mai em nộp cái này nhé.", "Này, mai tôi nộp cái này.", "Thầy, nộp bài này ngày mai.", "Học sinh phải dùng “thưa thầy”, “em” và tiểu từ “ạ”; B–D sai vai giao tiếp hoặc mất nghi thức."),
			B.core("y3", "Văn bản khiếu nại", "", "Truyện · thư gửi ban quản lý tòa nhà", "Tôi viết thư này để đề nghị sửa lại đường ống nước trong tuần này.", "Ông sửa ngay cái ống nước đi.", "Tôi viết thư để xin sửa đường ống nước trong tuần này được không.", "Đường ống nước cần được sửa bởi ông trong tuần này.", "Thư khiếu nại giữ câu đề nghị trọn vẹn và giọng lịch sự; B–D sai giọng hoặc lai khẩu ngữ với văn viết."),
			B.core("y4", "Báo tin buồn", "", "Truyện · bảng thông báo ở sân ga", "Tôi e là chuyến tàu đã bị hủy.", "Tàu hủy rồi, thôi.", "Tin buồn: không có tàu, chào nhé.", "Chuyến tàu sợ rằng đã bị hủy.", "“Tôi e là…” giữ phép lịch sự khi báo tin xấu; B và C cộc lốc, D đặt sai chủ ngữ cho “sợ”."),
			B.core("y5", "Đại từ hồi chỉ", "", "Truyện · đám tang của một người hàng xóm", "Cô ấy nắm tay tôi và nói rằng bố tôi đã rất tử tế với cô.", "Cô ấy nắm tay tôi và nói rằng bố tôi đã rất tử tế với ông ấy.", "Cô ấy nắm tay tôi và nói rằng bố tôi đã rất tử tế với họ.", "Cô ấy nắm tay tôi và nói rằng bố tôi đã rất tử tế với bà ấy.", "Đại từ phải quay về “cô ấy”; B–D đổi người hoặc đổi giống, làm câu sai nghĩa."),
			B.core("y6", "Lời chia buồn", "", "Truyện · gia đình có tang", "Xin chia buồn cùng gia đình. Anh ấy là người tử tế.", "Chết là hết, đừng buồn.", "Ông ấy chết rồi, vui lên.", "Chia buồn nhé, ai rồi cũng chết.", "Lời chia buồn phải giữ sự tôn trọng; B–D phủ nhận mất mát hoặc nói giảm sự đau buồn, phạm kiêng kỵ."),
		],
	}

static func _zh() -> Dictionary:
	return {
		"core": [
			B.core("x1", "补语用法", "", "小说 · 街角的一场争执", "她跑得很快，转眼就消失在街角。", "她跑的很快，转眼就消失在街角。", "她跑地很快，转眼就消失在街角。", "她跑得很快，转眼就消失地在街角。", "程度补语用“得”连接动词与补语；B、C 误用“的/地”，D 把“地”放错位置。"),
			B.core("x2", "“把”字句与补语", "", "小说 · 雨后的房间", "她把窗户擦得干干净净。", "她把窗户擦干干净净。", "她把窗户擦得干净干净。", "她把窗户擦干净得。", "“把”字句的补语需要“得”，叠词“干干净净”不能拆开；B–D 都破坏了结构。"),
		],
		"nuance": [
			B.core("y1", "成语", "", "小说 · 一件本已办妥的事", "事情已经办妥，别再画蛇添足了。", "事情已经办妥，别再画蛇加脚了。", "事情已经办妥，别再画蛇填足了。", "事情已经办妥，别再给蛇画上足了。", "“画蛇添足”是固定成语；替换任何一个字都会失去原意。"),
			B.core("y2", "称呼与敬语", "", "漫画 · 学生面对校长", "校长，请问我明天可以交这份作业吗？", "喂，明天我交这个。", "校长，明天交作业，行吧。", "老校长，作业明天给你。", "学生面对校长要用“请问”和完整的疑问句；B–D 失礼或语序散乱。"),
			B.core("y3", "书面语", "", "小说 · 写给物业的投诉信", "特此致函，恳请本周内维修楼道的水管。", "喂，这周把水管修了。", "我写信来说水管这周修一下。", "楼道水管被你们修一下。", "投诉信要用“致函”“恳请”等书面语；B–D 口语化或句式不完整。"),
			B.core("y4", "委婉告知坏消息", "", "小说 · 车站广播", "很抱歉，今天的列车已经停运。", "车没了，走吧。", "我怕列车已经停了。", "坏消息：没有车，再见。", "“很抱歉”是告知坏消息的礼貌开头；B、C 失礼或把“怕”用错，D 过于生硬。"),
			B.core("y5", "代词指代", "", "小说 · 一场葬礼", "她握住我的手，说我父亲一直对她很好。", "她握住我的手，说我父亲一直对他很好。", "她握住我的手，说我父亲一直对他们很好。", "她握住我的手，说我父亲一直对自己很好。", "代词必须指回“她”；B–D 换人、换数或换成反身代词，句意都变了。"),
			B.core("y6", "礼貌拒绝", "", "漫画 · 朋友临时邀约", "谢谢您的好意，不过今晚我恐怕不能去了。", "不去，别问了。", "谢谢，我不去，再见。", "好意我谢谢，今晚不去就对了。", "拒绝要致谢并说明难处；B–D 生硬或语序混乱。"),
		],
	}


static func _ja() -> Dictionary:
	return {
		"core": [
			B.core("x1", "助詞と文型", "", "小説 · 駅のホーム", "彼女は駅で友達を待っていた。", "彼女は駅で友達を待ってだった。", "彼女は駅に友達を待っていた。", "彼女は駅で友達が待っていった。", "待ち合わせの場所は「駅で」、目的語は「友達を」、進行は「待っていた」。B–D は助詞か活用が崩れている。"),
			B.core("x2", "「てある」と「ている」", "", "小説 · 朝の部屋", "窓が開けてある。", "窓が開けている。", "窓を開けてある。", "窓が開いてある。", "誰かが開けた結果の状態は「他動詞＋てある」で「窓が開けてある」。B–D は自動詞・他動詞や助詞を取り違えている。"),
		],
		"nuance": [
			B.core("y1", "慣用句", "", "小説 · 町の顔役", "彼はこの町で顔が広い。", "彼はこの町で顔が大きい。", "彼はこの町で顔を広い。", "彼はこの町で顔が広かった。", "「顔が広い」は人脈が広いという固定表現。B–D は語を替えたり時制をずらして意味を壊している。"),
			B.core("y2", "敬語と称呼", "", "漫画 · 生徒が校長に話す", "校長先生、明日この課題を提出してもよろしいでしょうか。", "校長、明日これ出すね。", "校長先生、明日課題を出す。", "校長先生、明日この課題を提出しますか。", "目上の人には「校長先生」と「よろしいでしょうか」が必要。B–D は敬語か視点が抜けている。"),
			B.core("y3", "書面語", "", "小説 · 管理会社への苦情", "本日は水道管の修理をお願いしたく、ご連絡いたしました。", "今日、水道管を直して。", "水道管を修理してあげてください。", "水道管が修理されていただきたい。", "苦情の手紙は「お願いしたく、ご連絡いたしました」と丁重に書く。B–D は口語・誤用で失礼。"),
			B.core("y4", "悪い知らせの伝え方", "", "小説 · 駅のアナウンス", "申し訳ございませんが、本日の列車は運休しております。", "電車ないよ、帰って。", "今日の電車は運休だと思う。", "本日の列車は運休です、ざんねんでした。", "運休の告知は「申し訳ございませんが」で始める。B–D はぞんざいか、推量・感嘆で不安を増やすだけ。"),
			B.core("y5", "代名詞の照応", "", "小説 · 葬儀のあと", "彼女は私の手を握り、父がいつも親切にしてくれたと言った。", "彼女は私の手を握り、父がいつも親切にしてあげたと言った。", "彼女は私の手を握り、父がいつも親切にしてくれたと言った、彼に。", "彼女は私の手を握り、父がいつも親切にしてやったと言った。", "「くれる」は話し手側への恩恵。B–D は授受の向きや人称を誤り、誰への親切か分からなくする。"),
			B.core("y6", "弔辞", "", "小説 · 通夜の席", "このたびはご愁傷さまです。心よりお悔やみ申し上げます。", "死んじゃったね、元気出して。", "お悔やみを言います、さようなら。", "残念でしたね、また会いましょう。", "弔辞は「ご愁傷さまです」「お悔やみ申し上げます」の定型で。B–D は不謹慎か、別れの挨拶になっている。"),
		],
	}

static func _ko() -> Dictionary:
	return {
		"core": [
			B.core("x1", "조사와 문장 성분", "", "소설 · 역 플랫폼", "그녀는 역에서 친구를 기다리고 있었다.", "그녀는 역에서 친구가 기다리고 있었다.", "그녀는 역에 친구를 기다리고 있었다.", "그녀는 역에서 친구를 기다리고 있였다.", "기다리는 장소는 ‘역에서’, 목적어는 ‘친구를’, 진행은 ‘기다리고 있었다’. B–D는 조사나 활용이 틀렸다."),
			B.core("x2", "부정 표현", "", "소설 · 아침 식탁", "그는 오늘 학교에 가지 않았다.", "그는 오늘 학교에 가지 안았다.", "그는 오늘 학교에 안 가지 않았다.", "그는 오늘 학교에 가지 않아았다.", "‘-지 않다’가 표준 부정형이다. B–D는 ‘않다/안’을 혼동하거나 활용을 깨뜨렸다."),
		],
		"nuance": [
			B.core("y1", "관용구", "", "소설 · 동네 사람들", "그는 이 동네에서 발이 넓다.", "그는 이 동네에서 발이 크다.", "그는 이 동네에서 발을 넓다.", "그는 이 동네에서 다리가 넓다.", "‘발이 넓다’는 인맥이 넓다는 고정 관용구다. B–D는 어휘를 바꿔 뜻을 잃는다."),
			B.core("y2", "높임말과 호칭", "", "만화 · 학생이 교장에게 말한다", "교장 선생님, 내일 이 과제를 제출해도 될까요?", "교장, 내일 이거 낼게.", "교장 선생님, 내일 과제를 냅니다.", "교장 선생님, 내일 이 과제를 제출하십니까?", "윗사람에게는 ‘교장 선생님’과 ‘-해도 될까요?’가 맞다. B–D는 반말이거나 청유·의문의 방향이 어긋난다."),
			B.core("y3", "문어체", "", "소설 · 관리사무소에 보내는 항의문", "수도관 수리를 부탁드리고자 글을 올립니다.", "수도관 빨리 고쳐.", "수도관이 고쳐지기를 바래요.", "수도관 수리가 되어 주세요.", "항의문은 ‘부탁드리고자 글을 올립니다’처럼 격식을 갖춘다. B–D는 구어체이거나 문장이 어색하다."),
			B.core("y4", "나쁜 소식 전하기", "", "소설 · 역 안내 방송", "죄송하지만 오늘 열차는 운행이 중단되었습니다.", "기차 없어, 가.", "오늘 기차는 아마 안 다닐 거야.", "오늘 열차가 중단됐어, 안타깝다.", "운행 중단 안내는 ‘죄송하지만 …습니다’로 정중하게 전한다. B–D는 무례하거나 추측·감탄만 남는다."),
			B.core("y5", "대명사 지시", "", "소설 · 장례식 뒤", "그녀는 내 손을 잡고 아버지가 늘 자신에게 친절했다고 말했다.", "그녀는 내 손을 잡고 아버지가 늘 그에게 친절했다고 말했다.", "그녀는 내 손을 잡고 아버지가 늘 그들에게 친절했다고 말했다.", "그녀는 내 손을 잡고 아버지가 늘 제게 친절했다고 말했다.", "대명사는 ‘그녀’를 가리켜야 한다. B–D는 인칭을 바꿔 누구에게 친절했는지 흐린다."),
			B.core("y6", "조문 인사", "", "소설 · 빈소", "삼가 고인의 명복을 빕니다.", "죽었네, 힘내.", "슬프겠어요, 안녕히.", "좋은 곳에 가셨겠죠, 바이바이.", "조문은 ‘삼가 고인의 명복을 빕니다’라는 정형 표현을 쓴다. B–D는 예의가 없거나 작별 인사가 된다."),
		],
	}


static func _es() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Subjuntivo", "", "Novela · una reunión de trabajo", "Es importante que llegues a tiempo.", "Es importante que llegas a tiempo.", "Es importante que llegarás a tiempo.", "Es importante que tú llegas a tiempo.", "«Es importante que…» exige subjuntivo (“llegues”); B–D usan indicativo o futuro."),
			B.core("x2", "Por y para", "", "Novela · una mudanza", "Gracias por ayudarme con la mudanza.", "Gracias para ayudarme con la mudanza.", "Gracias por ayudarme para la mudanza.", "Gracias para que me ayudes con la mudanza.", "La causa o el motivo lleva «por»; «para» marca finalidad, así que B–D cambian el sentido o rompen la frase."),
		],
		"nuance": [
			B.core("y1", "Locución fija", "", "Novela · una broma pesada", "¿Me estás tomando el pelo?", "¿Me estás tomando el cabello?", "¿Me estás tomando pelo?", "¿Me estás agarrando el pelo?", "«Tomar el pelo» es la locución fija para bromear; B–D la sustituyen o le quitan el artículo."),
			B.core("y2", "Tratamiento con usted", "", "Cómic · una joven atiende a una clienta mayor", "¿Le ayudo con la bolsa, señora?", "¿Te ayudo con la bolsa, vieja?", "Dame la bolsa, mujer.", "¿Ayudo con la bolsa, tú?", "El tratamiento de «usted» y el título «señora» sostienen el respeto; B–D lo rompen."),
			B.core("y3", "Registro formal", "", "Novela · carta a la administración", "Me dirijo a usted para solicitar la reparación de la tubería esta semana.", "Oye, arregla la tubería ya.", "Escribo para que arregles la tubería esta semana.", "La tubería necesita ser arreglada por usted.", "Una solicitud formal mantiene la fórmula de tratamiento y el registro escrito; B–D son coloquiales o pasivas forzadas."),
			B.core("y4", "Malas noticias", "", "Novela · anuncio en la estación", "Lo siento, el tren de hoy ha sido cancelado.", "No hay tren, adiós.", "Temo que el tren ya no está.", "Malas noticias: sin tren, hasta luego.", "«Lo siento» abre la mala noticia con cortesía; B–D son bruscos o confusos."),
			B.core("y5", "Referencia pronominal", "", "Novela · un velatorio", "Ella me tomó de la mano y dijo que mi padre siempre fue amable con ella.", "Ella me tomó de la mano y dijo que mi padre siempre fue amable con él.", "Ella me tomó de la mano y dijo que mi padre siempre fue amable con ellos.", "Ella me tomó de la mano y dijo que mi padre siempre fue amable conmigo.", "El pronombre debe referirse a «ella»; B–D cambian la persona o el número."),
			B.core("y6", "Condolencia", "", "Novela · una familia de luto", "Le acompaño en el sentimiento.", "Ya está, no llores.", "Se murió, ánimo.", "Qué pena, adiós.", "La condolencia usa una fórmula de pésame; B–D minimizan la pérdida o se despiden sin respeto."),
		],
	}

static func _fr() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Subjonctif", "", "Roman · une réunion de travail", "Il faut que tu viennes avant midi.", "Il faut que tu viens avant midi.", "Il faut que tu viendras avant midi.", "Il faut que tu venir avant midi.", "« Il faut que » exige le subjonctif (« viennes ») ; B–D emploient l'indicatif, le futur ou l'infinitif."),
			B.core("x2", "Depuis et il y a", "", "Roman · un appartement de quartier", "Elle habite ici depuis trois ans.", "Elle habite ici il y a trois ans.", "Elle habite ici depuis trois ans avant.", "Elle a habité ici depuis trois ans.", "« Depuis » marque une durée qui continue au présent ; B situe le passé, C est redondant et D rompt la concordance."),
		],
		"nuance": [
			B.core("y1", "Expression figée", "", "Roman · un dîner manqué", "Il m'a posé un lapin hier soir.", "Il m'a posé un lièvre hier soir.", "Il m'a posé le lapin hier soir.", "Il m'a donné un lapin hier soir.", "« Poser un lapin » est l'expression figée pour un rendez-vous manqué ; B–D la déforment."),
			B.core("y2", "Vouvoiement", "", "Bande dessinée · une jeune vendeuse et une cliente âgée", "Puis-je vous aider à porter ce sac, madame ?", "Tu veux que je porte ça, la vieille ?", "Donne le sac, femme.", "Je t'aide avec le sac, hein ?", "Le vouvoiement et le titre « madame » maintiennent le respect ; B–D le détruisent."),
			B.core("y3", "Registre formel", "", "Roman · lettre au syndic", "Je vous écris afin de demander la réparation de la canalisation cette semaine.", "Réparer la canalisation, maintenant.", "J'écris pour que vous réparez la canalisation.", "La canalisation doit être réparée par vous.", "Une demande écrite garde une formule complète et le vouvoiement ; B–D sont injonctifs ou fautifs."),
			B.core("y4", "Annoncer une mauvaise nouvelle", "", "Roman · annonce en gare", "Je suis désolé, le train d'aujourd'hui est supprimé.", "Plus de train, salut.", "Je crains que le train soit déjà parti.", "Mauvaise nouvelle : pas de train, à plus.", "« Je suis désolé » adoucit l'annonce ; B–D sont brusques ou décalés."),
			B.core("y5", "Reprise pronominale", "", "Roman · une veillée funèbre", "Elle m'a pris la main et m'a dit que mon père avait toujours été gentil avec elle.", "Elle m'a pris la main et m'a dit que mon père avait toujours été gentil avec lui.", "Elle m'a pris la main et m'a dit que mon père avait toujours été gentil avec eux.", "Elle m'a pris la main et m'a dit que mon père avait toujours été gentil avec moi.", "Le pronom doit renvoyer à « elle » ; B–D changent la personne ou le nombre."),
			B.core("y6", "Condoléances", "", "Roman · une famille en deuil", "Je vous présente mes sincères condoléances.", "Bon, il est mort, courage.", "Triste, au revoir.", "Il est parti, tant pis.", "Les condoléances utilisent une formule de sympathie ; B–D minimisent la perte ou prennent congé."),
		],
	}


static func _de() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Nebensatzstellung", "", "Roman · ein Gespräch im Büro", "Ich glaube, dass er morgen kommt.", "Ich glaube, dass er morgen kommen.", "Ich glaube, dass kommt er morgen.", "Ich glaube, dass er kommt morgen.", "Im dass-Satz steht das finite Verb am Ende; B–D brechen die Wortstellung oder den Modus."),
			B.core("x2", "Dativ und Akkusativ", "", "Roman · Hausaufgaben am Küchentisch", "Sie hilft ihrem Bruder mit den Hausaufgaben.", "Sie hilft ihren Bruder mit den Hausaufgaben.", "Sie hilft ihrem Bruder mit die Hausaufgaben.", "Sie hilft ihrem Bruder bei den Hausaufgabe.", "„Helfen“ steht mit Dativ, „mit“ mit Dativ; B–D setzen den falschen Fall oder eine falsche Form."),
		],
		"nuance": [
			B.core("y1", "Feste Wendung", "", "Roman · vor einer Prüfung", "Ich drücke dir die Daumen für die Prüfung.", "Ich drücke dir die Finger für die Prüfung.", "Ich drücke deine Daumen für die Prüfung.", "Ich drücke dir den Daumen für die Prüfung.", "„Jemandem die Daumen drücken“ ist fest; B–D ändern das Körperteil, den Fall oder den Numerus."),
			B.core("y2", "Höfliche Anrede", "", "Comic · eine junge Verkäuferin und eine ältere Kundin", "Kann ich Ihnen mit der Tasche helfen, gnädige Frau?", "Hey, willst du die Tasche, Oma?", "Gib die Tasche her, Frau.", "Ich helfe dir mit der Tasche, ja?", "„Ihnen“ und „gnädige Frau“ halten die Distanz; B–D sind respektlos oder zu vertraut."),
			B.core("y3", "Formeller Brief", "", "Roman · Schreiben an die Hausverwaltung", "Ich schreibe Ihnen, um die Reparatur der Wasserleitung in dieser Woche zu bitten.", "Reparieren Sie die Leitung, sofort.", "Ich schreibe, damit Sie die Leitung reparieren diese Woche.", "Die Leitung muss von Ihnen repariert werden.", "Ein formeller Brief bittet in einem vollständigen Satz; B–D sind befehlend oder grammatisch falsch."),
			B.core("y4", "Schlechte Nachricht", "", "Roman · Durchsage am Bahnhof", "Es tut mir leid, der Zug heute fällt aus.", "Kein Zug, tschüss.", "Ich fürchte, der Zug ist schon weg.", "Schlechte Nachricht: kein Zug, bis dann.", "„Es tut mir leid“ macht die Absage höflich; B–D sind schroff oder unklar."),
			B.core("y5", "Pronomenbezug", "", "Roman · nach der Trauerfeier", "Sie nahm meine Hand und sagte, mein Vater sei immer freundlich zu ihr gewesen.", "Sie nahm meine Hand und sagte, mein Vater sei immer freundlich zu ihm gewesen.", "Sie nahm meine Hand und sagte, mein Vater sei immer freundlich zu ihnen gewesen.", "Sie nahm meine Hand und sagte, mein Vater sei immer freundlich zu mir gewesen.", "Das Pronomen muss auf „sie“ zeigen; B–D wechseln Person oder Numerus."),
			B.core("y6", "Beileid", "", "Roman · eine trauernde Familie", "Mein aufrichtiges Beileid.", "Na ja, er ist tot, Kopf hoch.", "Schade, tschüss.", "Er ist weg, nicht schlimm.", "Beileid wird mit einer festen Formel ausgedrückt; B–D verharmlosen den Verlust."),
		],
	}

static func _pt() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Subjuntivo", "", "Romance · uma reunião de trabalho", "É importante que você chegue a tempo.", "É importante que você chega a tempo.", "É importante que você chegará a tempo.", "É importante que você chegar a tempo.", "«É importante que…» pede subjuntivo («chegue»); B–D usam indicativo, futuro ou infinitivo."),
			B.core("x2", "Por e para", "", "Romance · uma mudança de casa", "Obrigado por me ajudar com a mudança.", "Obrigado para me ajudar com a mudança.", "Obrigado por me ajudar para a mudança.", "Obrigado para que me ajude com a mudança.", "A causa leva «por» e a finalidade «para»; B–D trocam a preposição e mudam o sentido."),
		],
		"nuance": [
			B.core("y1", "Expressão fixa", "", "Romance · uma reunião tensa", "Ele puxou o tapete dela na reunião.", "Ele puxou o carpete dela na reunião.", "Ele puxou o tapete por ela na reunião.", "Ele puxou o tapete dela para a reunião.", "«Puxar o tapete» é a expressão fixa para trair alguém; B–D trocam a palavra ou a preposição."),
			B.core("y2", "Tratamento com a senhora", "", "Banda desenhada · uma jovem atende uma cliente idosa", "Posso ajudá-la com a sacola, senhora?", "Quer que eu leve, dona?", "Me dá a sacola, mulher.", "Ajudo você com a sacola, tá?", "«A senhora» pede o pronome «a» e um pedido cortês; B–D perdem o tratamento respeitoso."),
			B.core("y3", "Registo formal", "", "Romance · carta ao condomínio", "Escrevo-lhe para solicitar o conserto do encanamento nesta semana.", "Conserte o encanamento agora.", "Escrevo para que você conserte o encanamento esta semana.", "O encanamento precisa ser consertado por você.", "Uma solicitação escrita mantém o pronome de tratamento e o registo formal; B–D são ordens ou passivas duras."),
			B.core("y4", "Más notícias", "", "Romance · aviso na estação", "Sinto muito, o trem de hoje foi cancelado.", "Não tem trem, tchau.", "Temo que o trem já tenha ido.", "Má notícia: sem trem, até mais.", "«Sinto muito» abre a notícia com cortesia; B–D são rudes ou vagos."),
			B.core("y5", "Referência pronominal", "", "Romance · um velório", "Ela segurou minha mão e disse que meu pai sempre foi gentil com ela.", "Ela segurou minha mão e disse que meu pai sempre foi gentil com ele.", "Ela segurou minha mão e disse que meu pai sempre foi gentil com eles.", "Ela segurou minha mão e disse que meu pai sempre foi gentil comigo.", "O pronome deve retomar «ela»; B–D mudam a pessoa ou o número."),
			B.core("y6", "Pêsames", "", "Romance · uma família de luto", "Meus sentimentos sinceros à família.", "Ele morreu, anima.", "Que pena, tchau.", "Já foi, paciência.", "Os pêsames usam uma fórmula de condolência; B–D minimizam a perda ou se despedem."),
		],
	}


static func _ru() -> Dictionary:
	return {
		"core": [
			B.core("x1", "Падежи", "", "Роман · домашнее задание на кухне", "Она помогла брату с домашним заданием.", "Она помогла брата с домашним заданием.", "Она помогла брату с домашнее задание.", "Она помогла брату с домашней задании.", "«Помочь» требует дательного падежа, «с» — творительного; B–D ставят неверный падеж."),
			B.core("x2", "Вид глагола", "", "Роман · вечер за книгой", "Вчера я прочитал эту книгу за вечер.", "Вчера я читал эту книгу за вечер.", "Вчера я прочитать эту книгу за вечер.", "Вчера я прочитаю эту книгу за вечер.", "Завершённый результат передаёт совершенный вид «прочитал»; B–D нарушают вид или время."),
		],
		"nuance": [
			B.core("y1", "Устойчивый оборот", "", "Роман · утро в мастерской", "Хватит бить баклуши, пора работать.", "Хватит бить баклушу, пора работать.", "Хватит стучать баклуши, пора работать.", "Хватит бить баклушами, пора работать.", "«Бить баклуши» — неизменяемый оборот; B–D меняют форму или глагол."),
			B.core("y2", "Обращение на «вы»", "", "Комикс · молодая продавщица и пожилая покупательница", "Разрешите помочь вам с сумкой, уважаемая?", "Эй, тебе сумку помочь?", "Дай сумку, женщина.", "Я тебе с сумкой помогу, ладно?", "«Вам» и «уважаемая» держат дистанцию; B–D её разрушают."),
			B.core("y3", "Официальное письмо", "", "Роман · письмо в управляющую компанию", "Обращаюсь к вам с просьбой отремонтировать водопровод на этой неделе.", "Почините трубу немедленно.", "Я пишу, чтобы вы починили трубу на этой неделе.", "Водопровод должен быть отремонтирован вами.", "Официальная просьба оформляется полной вежливой фразой; B–D звучат как приказ или канцелярская калька."),
			B.core("y4", "Плохая новость", "", "Роман · объявление на вокзале", "К сожалению, сегодняшний поезд отменён.", "Поезда нет, пока.", "Боюсь, поезд уже ушёл.", "Плохая новость: поезда нет, до встречи.", "«К сожалению» смягчает сообщение; B–D резки или двусмысленны."),
			B.core("y5", "Местоименная отсылка", "", "Роман · после похорон", "Она взяла меня за руку и сказала, что мой отец всегда был добр к ней.", "Она взяла меня за руку и сказала, что мой отец всегда был добр к нему.", "Она взяла меня за руку и сказала, что мой отец всегда был добр к ним.", "Она взяла меня за руку и сказала, что мой отец всегда был добр ко мне.", "Местоимение должно указывать на «она»; B–D меняют лицо или число."),
			B.core("y6", "Соболезнования", "", "Роман · траур в семье", "Примите мои искренние соболезнования.", "Ну всё, не плачь.", "Он умер, держись.", "Жаль, до встречи.", "Соболезнования выражают устойчивой формулой; B–D обесценивают утрату."),
		],
	}