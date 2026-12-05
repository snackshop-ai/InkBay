extends RefCounted

# Ngữ liệu NOVEL nguồn cho kho đề Chứng chỉ Dịch giả: 10 đoạn văn mỗi ngôn ngữ
# nguồn, gắn trục rubric (fidelity / tone / address / names). 12 × 10 = 120 đoạn;
# mỗi đoạn sinh 2 câu Nhóm A cho từng chiều dịch đi ra từ ngôn ngữ đó.

const PACKS := {
	"en": [
		{"id": "n01", "tag": "Novel · third person", "axis": "fidelity", "excerpt": "The lighthouse had been dark for three nights. On the fourth, Mira rowed out alone with a lantern tied to the bow and did not look back at the shore."},
		{"id": "n02", "tag": "Family saga · restrained", "axis": "tone", "excerpt": "Grandmother never raised her voice. She would simply set down her cup, and the whole kitchen would fall silent around the sound of the porcelain."},
		{"id": "n03", "tag": "Sea story · dialogue", "axis": "address", "excerpt": "You may call me Captain, boy, but not until you have earned the salt on your hands and the ache in your back."},
		{"id": "n04", "tag": "Village chronicle", "axis": "names", "excerpt": "Old Fairhaven Bridge was renamed twice by the council, yet everyone in the valley still called it the Miller Crossing, after a man who had drowned there."},
		{"id": "n05", "tag": "Market scene · irony", "axis": "fidelity", "excerpt": "He counted the coins twice, slipped two into his sleeve, and smiled at the widow as though he had done her a considerable favour."},
		{"id": "n06", "tag": "Weather · lyrical", "axis": "tone", "excerpt": "The rain did not fall that afternoon; it arrived, like a creditor who had waited long enough and had brought his papers."},
		{"id": "n07", "tag": "River crossing · siblings", "axis": "address", "excerpt": "Listen, little sister, the river does not care whether we are afraid of it. It only cares that we keep our feet moving."},
		{"id": "n08", "tag": "Letter · formal", "axis": "names", "excerpt": "Doctor Beatrix Okonkwo signed the letter with a single initial, as she always did when she was too angry to write her own name."},
		{"id": "n09", "tag": "Return home · quiet", "axis": "tone", "excerpt": "There was nothing heroic in the way he carried the child home, only the slow, stubborn rhythm of a man who had decided not to stop."},
		{"id": "n10", "tag": "Court room · archaic", "axis": "address", "excerpt": "If you address the magistrate as thou, he will remember your face for a year and your name for a decade."}
	],
	"vi": [
		{"id": "n01", "tag": "Tiểu thuyết · ngôi thứ ba", "axis": "fidelity", "excerpt": "Ngọn hải đăng đã tắt ba đêm liền. Đêm thứ tư, Mira tự chèo thuyền ra khơi, buộc chiếc đèn lồng ở mũi thuyền và không một lần ngoảnh lại nhìn bờ."},
		{"id": "n02", "tag": "Gia đình · tiết chế", "axis": "tone", "excerpt": "Bà chưa từng nâng giọng. Bà chỉ đặt chiếc tách xuống, và cả gian bếp lặng đi quanh cái tiếng sứ chạm bàn."},
		{"id": "n03", "tag": "Truyện biển · đối thoại", "axis": "address", "excerpt": "Cậu có thể gọi ta là Thuyền trưởng, nhưng chưa phải lúc này, khi bàn tay cậu còn chưa mặn vị muối và lưng cậu chưa ê."},
		{"id": "n04", "tag": "Biên niên làng", "axis": "names", "excerpt": "Cầu Fairhaven cũ đã bị hội đồng đổi tên hai lần, vậy mà cả thung lũng vẫn gọi nó là Bến Ông Xay, theo tên người đã chết đuối ở đó."},
		{"id": "n05", "tag": "Chợ quê · mỉa mai", "axis": "fidelity", "excerpt": "Hắn đếm tiền hai lượt, luồn hai đồng vào ống tay áo, rồi cười với bà góa như thể vừa ban cho bà một ân huệ lớn lao."},
		{"id": "n06", "tag": "Thời tiết · trữ tình", "axis": "tone", "excerpt": "Chiều hôm ấy mưa không rơi; mưa đến, như một chủ nợ đã chờ đủ lâu và mang theo giấy tờ."},
		{"id": "n07", "tag": "Qua sông · chị em", "axis": "address", "excerpt": "Nghe này em, con sông không bận tâm chúng ta có sợ nó hay không. Nó chỉ bận tâm chúng ta có còn bước tiếp hay không."},
		{"id": "n08", "tag": "Lá thư · trang trọng", "axis": "names", "excerpt": "Bác sĩ Beatrix Okonkwo ký lá thư bằng đúng một chữ cái đầu, như bà vẫn làm mỗi khi giận đến mức không muốn viết trọn tên mình."},
		{"id": "n09", "tag": "Trở về · lặng lẽ", "axis": "tone", "excerpt": "Chẳng có gì anh hùng trong cách ông bế đứa nhỏ về nhà, chỉ có nhịp chậm và bướng bỉnh của một người đã quyết là không dừng lại."},
		{"id": "n10", "tag": "Công đường · cổ", "axis": "address", "excerpt": "Nếu ngươi xưng hô với quan phủ như thế, ông ta sẽ nhớ mặt ngươi cả năm và nhớ tên ngươi cả chục năm."}
	],
	"zh": [
		{"id": "n01", "tag": "小说 · 第三人称", "axis": "fidelity", "excerpt": "灯塔已经暗了三个夜晚。第四个夜晚，米拉独自划船出海，把一盏灯笼绑在船头，一次也没有回头看岸。"},
		{"id": "n02", "tag": "家族 · 克制", "axis": "tone", "excerpt": "祖母从不提高声音。她只是把茶杯放下，整间厨房便在那一声瓷响里静了下来。"},
		{"id": "n03", "tag": "海上传奇 · 对白", "axis": "address", "excerpt": "你可以叫我船长，孩子，但要等你的手掌沾满盐味、后背酸痛之后再说。"},
		{"id": "n04", "tag": "村庄志", "axis": "names", "excerpt": "议会两次改掉了旧费尔黑文桥的名字，可山谷里的人依旧叫它磨坊主渡口，因为有个磨坊主在那里淹死了。"},
		{"id": "n05", "tag": "集市 · 反讽", "axis": "fidelity", "excerpt": "他把钱数了两遍，把两枚铜板塞进袖口，然后对寡妇笑了笑，仿佛刚刚赐给她一份天大的恩惠。"},
		{"id": "n06", "tag": "天气 · 抒情", "axis": "tone", "excerpt": "那天下午雨不是落下来的；它是到来了，像一位等得足够久、还带着账本的债主。"},
		{"id": "n07", "tag": "渡河 · 兄妹", "axis": "address", "excerpt": "听着，妹妹，河水不在乎我们怕不怕它，它只在乎我们的脚还肯不肯往前走。"},
		{"id": "n08", "tag": "书信 · 正式", "axis": "names", "excerpt": "贝娅特丽克丝·奥孔科沃医生只签了一个首字母，每当她气得不愿写全名时，她就是这样签的。"},
		{"id": "n09", "tag": "归家 · 安静", "axis": "tone", "excerpt": "他抱孩子回家的样子一点也不英勇，只有一种缓慢而固执的节奏，像一个决定不再停下的人。"},
		{"id": "n10", "tag": "公堂 · 古语", "axis": "address", "excerpt": "你若这样对县令说话，他会记住你的脸一年，记住你的名字十年。"}
	]
,
	"ja": [
		{"id": "n01", "tag": "小説 · 三人称", "axis": "fidelity", "excerpt": "灯台はもう三晩も消えていた。四晩目、ミラは一人で小舟を漕ぎ出し、船首に提灯を結びつけて、岸を一度も振り返らなかった。"},
		{"id": "n02", "tag": "家族 · 抑制", "axis": "tone", "excerpt": "祖母は決して声を荒げなかった。ただ茶碗を置くだけで、台所じゅうがその陶器の音のまわりで静まり返った。"},
		{"id": "n03", "tag": "海の物語 · 対話", "axis": "address", "excerpt": "船長と呼んでもいい、坊や。だが、手のひらに塩がしみて背中が痛くなるまではな。"},
		{"id": "n04", "tag": "村の年代記", "axis": "names", "excerpt": "古いフェアヘイヴン橋は議会に二度も名前を変えられたが、谷の者は今でも、そこで溺れた粉ひきの名をとって粉ひき渡しと呼んでいる。"},
		{"id": "n05", "tag": "市場 · 皮肉", "axis": "fidelity", "excerpt": "彼は硬貨を二度数え、二枚を袖に滑り込ませ、それから未亡人に向かって、まるで大きな恩を施したかのように微笑んだ。"},
		{"id": "n06", "tag": "天気 · 叙情", "axis": "tone", "excerpt": "その午後、雨は降ったのではない。雨が来たのだ。十分に待ち、証書を持って現れた債権者のように。"},
		{"id": "n07", "tag": "川渡り · 兄妹", "axis": "address", "excerpt": "聞いてくれ、妹よ。川はこちらの恐怖など気にしない。足を止めないことだけを気にしている。"},
		{"id": "n08", "tag": "手紙 · 格式", "axis": "names", "excerpt": "ベアトリクス・オコンクウォ医師は頭文字を一つだけ書いて署名した。怒りのあまり自分の名前を書き切れないとき、彼女はいつもそうする。"},
		{"id": "n09", "tag": "帰郷 · 静けさ", "axis": "tone", "excerpt": "子どもを抱いて帰る彼の姿には何の英雄性もなく、ただ、もう止めないと決めた人間の、ゆっくりとした頑固なリズムがあった。"},
		{"id": "n10", "tag": "公廷 · 古語", "axis": "address", "excerpt": "役人にそのような言葉づかいをすれば、彼は一年お前の顔を覚え、十年お前の名を覚えるだろう。"}
	],
	"ko": [
		{"id": "n01", "tag": "소설 · 3인칭", "axis": "fidelity", "excerpt": "등대는 사흘 밤이나 꺼져 있었다. 나흘째 밤, 미라는 혼자 노를 저어 바다로 나가며 뱃머리에 등불을 묶고는 한 번도 해안을 돌아보지 않았다."},
		{"id": "n02", "tag": "가족 · 절제", "axis": "tone", "excerpt": "할머니는 절대 목소리를 높이지 않았다. 그저 찻잔을 내려놓을 뿐이었고, 부엌 전체가 그 사기 소리 둘레에서 조용해졌다."},
		{"id": "n03", "tag": "바다 이야기 · 대화", "axis": "address", "excerpt": "선장님이라고 불러도 좋다, 꼬마야. 하지만 손바닥에 소금기가 배고 허리가 아플 때까지는 안 된다."},
		{"id": "n04", "tag": "마을 연대기", "axis": "names", "excerpt": "옛 페어헤이븐 다리는 의회에서 두 번이나 이름이 바뀌었지만, 골짜기 사람들은 여전히 그곳에서 익사한 방앗간 주인의 이름을 따서 방앗간 나루라고 불렀다."},
		{"id": "n05", "tag": "시장 · 반어", "axis": "fidelity", "excerpt": "그는 동전을 두 번 세고, 두 닢을 소매에 밀어 넣은 뒤, 마치 큰 은혜라도 베푼 것처럼 과부에게 미소 지었다."},
		{"id": "n06", "tag": "날씨 · 서정", "axis": "tone", "excerpt": "그날 오후 비는 내리지 않았다. 비가 도착한 것이다. 충분히 기다린 끝에 서류를 들고 온 채권자처럼."},
		{"id": "n07", "tag": "강 건너기 · 남매", "axis": "address", "excerpt": "들어 봐, 여동생아. 강은 우리가 무서워하는지 따지지 않아. 우리 발이 계속 움직이는지만 따질 뿐이야."},
		{"id": "n08", "tag": "편지 · 격식", "axis": "names", "excerpt": "베아트릭스 오콘쿼 박사는 늘 그렇듯 이니셜 하나만 써서 서명했다. 너무 화가 나서 자기 이름을 다 쓰고 싶지 않을 때마다 그렇게 했다."},
		{"id": "n09", "tag": "귀향 · 고요", "axis": "tone", "excerpt": "아이를 업고 집으로 돌아가는 그의 모습에는 영웅적인 것이 없었다. 그저 멈추지 않기로 결심한 사람의 느리고 고집스러운 리듬뿐이었다."},
		{"id": "n10", "tag": "관청 · 고어", "axis": "address", "excerpt": "관리에게 그런 말투를 쓰면, 그는 네 얼굴을 일 년 기억하고 네 이름을 십 년 기억할 것이다."}
	],
	"es": [
		{"id": "n01", "tag": "Novela · tercera persona", "axis": "fidelity", "excerpt": "El faro llevaba tres noches apagado. La cuarta, Mira salió sola a remar con un farol atado a la proa y no volvió a mirar la costa."},
		{"id": "n02", "tag": "Saga familiar · contenida", "axis": "tone", "excerpt": "La abuela nunca levantaba la voz. Solo dejaba la taza sobre la mesa, y toda la cocina enmudecía alrededor del sonido de la porcelana."},
		{"id": "n03", "tag": "Relato de mar · diálogo", "axis": "address", "excerpt": "Puedes llamarme Capitán, muchacho, pero no hasta que te hayas ganado la sal en las manos y el dolor en la espalda."},
		{"id": "n04", "tag": "Crónica del valle", "axis": "names", "excerpt": "El viejo puente de Fairhaven fue rebautizado dos veces por el concejo, pero en el valle todos seguían llamándolo el Paso del Molinero, por el hombre que se ahogó allí."},
		{"id": "n05", "tag": "Mercado · ironía", "axis": "fidelity", "excerpt": "Contó las monedas dos veces, se deslizó dos en la manga y le sonrió a la viuda como si le hubiera hecho un favor enorme."},
		{"id": "n06", "tag": "Clima · lírico", "axis": "tone", "excerpt": "Aquella tarde la lluvia no cayó: llegó, como un acreedor que había esperado lo suficiente y traía sus papeles."},
		{"id": "n07", "tag": "Cruce del río · hermanos", "axis": "address", "excerpt": "Escucha, hermanita, al río no le importa si tenemos miedo. Solo le importa que sigamos moviendo los pies."},
		{"id": "n08", "tag": "Carta · formal", "axis": "names", "excerpt": "La doctora Beatrix Okonkwo firmó la carta con una sola inicial, como hacía siempre que estaba demasiado furiosa para escribir su nombre completo."},
		{"id": "n09", "tag": "Regreso · silencio", "axis": "tone", "excerpt": "No había nada heroico en cómo llevó al niño a casa: solo el ritmo lento y testarudo de un hombre que había decidido no detenerse."},
		{"id": "n10", "tag": "Juzgado · arcaico", "axis": "address", "excerpt": "Si le hablas al magistrado de tú, recordará tu cara un año y tu nombre una década."}
	]
,
	"fr": [
		{"id": "n01", "tag": "Roman · troisième personne", "axis": "fidelity", "excerpt": "Le phare était éteint depuis trois nuits. La quatrième, Mira sortit seule en barque, une lanterne nouée à l'étrave, sans jamais regarder la côte."},
		{"id": "n02", "tag": "Saga familiale · retenue", "axis": "tone", "excerpt": "La grand-mère n'élevait jamais la voix. Elle posait simplement sa tasse, et toute la cuisine se taisait autour du bruit de la porcelaine."},
		{"id": "n03", "tag": "Récit de mer · dialogue", "axis": "address", "excerpt": "Tu peux m'appeler Capitaine, mon garçon, mais pas avant d'avoir gagné le sel sur tes mains et la douleur dans ton dos."},
		{"id": "n04", "tag": "Chronique du val", "axis": "names", "excerpt": "Le vieux pont de Fairhaven fut rebaptisé deux fois par le conseil, mais dans la vallée on l'appelait toujours le Gué du Meunier, du nom de l'homme qui s'y était noyé."},
		{"id": "n05", "tag": "Marché · ironie", "axis": "fidelity", "excerpt": "Il compta les pièces deux fois, en glissa deux dans sa manche, puis sourit à la veuve comme s'il lui avait accordé une faveur immense."},
		{"id": "n06", "tag": "Météo · lyrique", "axis": "tone", "excerpt": "Cet après-midi-là, la pluie ne tomba pas : elle arriva, comme un créancier qui avait assez attendu et qui apportait ses papiers."},
		{"id": "n07", "tag": "Passage du fleuve · fratrie", "axis": "address", "excerpt": "Écoute, petite sœur, la rivière ne se soucie pas de notre peur. Elle se soucie seulement que nos pieds continuent d'avancer."},
		{"id": "n08", "tag": "Lettre · formel", "axis": "names", "excerpt": "La docteure Beatrix Okonkwo signa la lettre d'une seule initiale, comme elle le faisait toujours lorsqu'elle était trop en colère pour écrire son nom entier."},
		{"id": "n09", "tag": "Retour · silence", "axis": "tone", "excerpt": "Il n'y avait rien d'héroïque dans sa façon de porter l'enfant jusqu'à la maison : seulement le rythme lent et têtu d'un homme qui avait décidé de ne pas s'arrêter."},
		{"id": "n10", "tag": "Tribunal · archaïque", "axis": "address", "excerpt": "Si tu tutoies le magistrat, il se souviendra de ton visage un an et de ton nom dix ans."}
	],
	"de": [
		{"id": "n01", "tag": "Roman · dritte Person", "axis": "fidelity", "excerpt": "Der Leuchtturm war seit drei Nächten dunkel. In der vierten Nacht ruderte Mira allein hinaus, eine Laterne am Bug festgebunden, und blickte kein einziges Mal zurück zum Ufer."},
		{"id": "n02", "tag": "Familiensaga · verhalten", "axis": "tone", "excerpt": "Die Großmutter erhob nie die Stimme. Sie stellte nur die Tasse ab, und die ganze Küche verstummte um das Geräusch des Porzellans."},
		{"id": "n03", "tag": "Seegeschichte · Dialog", "axis": "address", "excerpt": "Du darfst mich Kapitän nennen, Junge, aber erst wenn du dir das Salz an den Händen und den Schmerz im Rücken verdient hast."},
		{"id": "n04", "tag": "Chronik des Tals", "axis": "names", "excerpt": "Die alte Fairhaven-Brücke wurde vom Rat zweimal umbenannt, doch im Tal hieß sie weiterhin die Mühlenfurt, nach dem Mann, der dort ertrunken war."},
		{"id": "n05", "tag": "Markt · Ironie", "axis": "fidelity", "excerpt": "Er zählte die Münzen zweimal, ließ zwei in seinen Ärmel gleiten und lächelte die Witwe an, als hätte er ihr eine gewaltige Gunst erwiesen."},
		{"id": "n06", "tag": "Wetter · lyrisch", "axis": "tone", "excerpt": "An diesem Nachmittag fiel der Regen nicht; er kam an, wie ein Gläubiger, der lange genug gewartet hatte und seine Papiere mitbrachte."},
		{"id": "n07", "tag": "Flussübergang · Geschwister", "axis": "address", "excerpt": "Hör zu, kleine Schwester, der Fluss kümmert sich nicht darum, ob wir Angst haben. Er kümmert sich nur darum, dass unsere Füße weitergehen."},
		{"id": "n08", "tag": "Brief · förmlich", "axis": "names", "excerpt": "Doktor Beatrix Okonkwo unterschrieb den Brief mit einem einzigen Anfangsbuchstaben, wie sie es immer tat, wenn sie zu wütend war, um ihren ganzen Namen zu schreiben."},
		{"id": "n09", "tag": "Heimkehr · still", "axis": "tone", "excerpt": "Es lag nichts Heldenhaftes darin, wie er das Kind nach Hause trug, nur der langsame, sture Rhythmus eines Mannes, der beschlossen hatte, nicht anzuhalten."},
		{"id": "n10", "tag": "Gericht · altertümlich", "axis": "address", "excerpt": "Wenn du den Magistrat duzt, wird er sich dein Gesicht ein Jahr und deinen Namen ein Jahrzehnt merken."}
	],
	"pt": [
		{"id": "n01", "tag": "Romance · terceira pessoa", "axis": "fidelity", "excerpt": "O farol estava apagado havia três noites. Na quarta, Mira saiu sozinha a remar com uma lanterna amarrada na proa e não olhou de novo para a costa."},
		{"id": "n02", "tag": "Saga familiar · contida", "axis": "tone", "excerpt": "A avó nunca levantava a voz. Apenas pousava a xícara, e a cozinha inteira emudecia em volta do som da porcelana."},
		{"id": "n03", "tag": "História de mar · diálogo", "axis": "address", "excerpt": "Pode me chamar de Capitão, rapaz, mas só depois de ganhar o sal nas mãos e a dor nas costas."},
		{"id": "n04", "tag": "Crônica do vale", "axis": "names", "excerpt": "A velha ponte de Fairhaven foi rebatizada duas vezes pela câmara, mas no vale todos continuavam a chamá-la de Passagem do Moleiro, por causa do homem que se afogou ali."},
		{"id": "n05", "tag": "Mercado · ironia", "axis": "fidelity", "excerpt": "Ele contou as moedas duas vezes, deslizou duas para a manga e sorriu para a viúva como se lhe tivesse feito um grande favor."},
		{"id": "n06", "tag": "Clima · lírico", "axis": "tone", "excerpt": "Naquela tarde a chuva não caiu: chegou, como um credor que esperara o suficiente e trazia os seus papéis."},
		{"id": "n07", "tag": "Travessia do rio · irmãos", "axis": "address", "excerpt": "Escuta, irmãzinha, o rio não se importa se temos medo. Só se importa que os nossos pés continuem andando."},
		{"id": "n08", "tag": "Carta · formal", "axis": "names", "excerpt": "A doutora Beatrix Okonkwo assinou a carta com uma única inicial, como sempre fazia quando estava furiosa demais para escrever o nome completo."},
		{"id": "n09", "tag": "Regresso · silêncio", "axis": "tone", "excerpt": "Não havia nada de heroico no modo como ele levou a criança para casa: apenas o ritmo lento e teimoso de um homem que decidira não parar."},
		{"id": "n10", "tag": "Tribunal · arcaico", "axis": "address", "excerpt": "Se você tratar o magistrado por tu, ele vai lembrar do seu rosto por um ano e do seu nome por uma década."}
	]
,
	"ru": [
		{"id": "n01", "tag": "Роман · третье лицо", "axis": "fidelity", "excerpt": "Маяк не горел уже три ночи. На четвёртую Мира вышла в море одна, привязав фонарь к носу лодки, и ни разу не обернулась к берегу."},
		{"id": "n02", "tag": "Семейная сага · сдержанно", "axis": "tone", "excerpt": "Бабушка никогда не повышала голоса. Она просто ставила чашку на стол, и вся кухня затихала вокруг звука фарфора."},
		{"id": "n03", "tag": "Морская история · диалог", "axis": "address", "excerpt": "Можешь называть меня капитаном, мальчик, но только когда руки у тебя просолятся, а спина заболит."},
		{"id": "n04", "tag": "Хроника долины", "axis": "names", "excerpt": "Старый Фэрхейвенский мост дважды переименовывали в совете, но в долине его по-прежнему звали Мельничьим бродом, в честь человека, который там утонул."},
		{"id": "n05", "tag": "Рынок · ирония", "axis": "fidelity", "excerpt": "Он дважды пересчитал монеты, две сунул в рукав и улыбнулся вдове так, будто оказал ей великую милость."},
		{"id": "n06", "tag": "Погода · лирично", "axis": "tone", "excerpt": "В тот вечер дождь не пошёл: он пришёл, как кредитор, который достаточно ждал и принёс с собой бумаги."},
		{"id": "n07", "tag": "Переправа · брат и сестра", "axis": "address", "excerpt": "Послушай, сестрёнка, реке всё равно, боимся мы её или нет. Ей важно только, чтобы наши ноги продолжали идти."},
		{"id": "n08", "tag": "Письмо · официально", "axis": "names", "excerpt": "Доктор Беатрикс Оконкво подписала письмо одной буквой, как всегда делала, когда была слишком зла, чтобы написать своё имя целиком."},
		{"id": "n09", "tag": "Возвращение · тихо", "axis": "tone", "excerpt": "В том, как он нёс ребёнка домой, не было ничего героического, только медленный и упрямый ритм человека, решившего не останавливаться."},
		{"id": "n10", "tag": "Суд · архаично", "axis": "address", "excerpt": "Если ты обратишься к судье на ты, он запомнит твоё лицо на год, а имя на десять лет."}
	],
	"id": [
		{"id": "n01", "tag": "Novel · orang ketiga", "axis": "fidelity", "excerpt": "Mercusuar itu sudah tiga malam mati. Pada malam keempat, Mira mendayung sendirian dengan lentera diikat di haluan dan tidak sekali pun menoleh ke pantai."},
		{"id": "n02", "tag": "Saga keluarga · tertahan", "axis": "tone", "excerpt": "Nenek tidak pernah meninggikan suara. Ia hanya meletakkan cangkirnya, dan seluruh dapur menjadi sunyi di sekitar bunyi porselen itu."},
		{"id": "n03", "tag": "Kisah laut · dialog", "axis": "address", "excerpt": "Kau boleh memanggilku Kapten, Nak, tetapi belum sebelum garam meresap ke tanganmu dan punggungmu pegal."},
		{"id": "n04", "tag": "Kronik lembah", "axis": "names", "excerpt": "Jembatan Fairhaven lama sudah dua kali diganti nama oleh dewan, tetapi orang lembah tetap menyebutnya Tambangan Pak Penggiling, menurut nama orang yang tenggelam di sana."},
		{"id": "n05", "tag": "Pasar · ironi", "axis": "fidelity", "excerpt": "Ia menghitung koin dua kali, menyelipkan dua ke lengan bajunya, lalu tersenyum kepada janda itu seolah baru memberinya kebaikan besar."},
		{"id": "n06", "tag": "Cuaca · liris", "axis": "tone", "excerpt": "Sore itu hujan tidak turun; hujan datang, seperti penagih utang yang sudah cukup lama menunggu dan membawa surat-suratnya."},
		{"id": "n07", "tag": "Menyeberang sungai · kakak adik", "axis": "address", "excerpt": "Dengar, Adikku, sungai tidak peduli apakah kita takut. Sungai hanya peduli apakah kaki kita terus melangkah."},
		{"id": "n08", "tag": "Surat · resmi", "axis": "names", "excerpt": "Dokter Beatrix Okonkwo menandatangani surat itu dengan satu huruf awal, seperti biasa ketika ia terlalu marah untuk menulis namanya lengkap."},
		{"id": "n09", "tag": "Pulang · sunyi", "axis": "tone", "excerpt": "Tidak ada yang heroik dalam cara ia menggendong anak itu pulang, hanya irama lambat dan keras kepala dari orang yang sudah memutuskan untuk tidak berhenti."},
		{"id": "n10", "tag": "Pengadilan · kuno", "axis": "address", "excerpt": "Kalau kau menyapa hakim dengan kau, ia akan mengingat wajahmu setahun dan namamu sepuluh tahun."}
	],
	"th": [
		{"id": "n01", "tag": "นวนิยาย · บุรุษที่สาม", "axis": "fidelity", "excerpt": "ประภาคารดับมาสามคืนแล้ว คืนที่สี่ มีราพายเรือออกไปคนเดียว ผูกตะเกียงไว้ที่หัวเรือ และไม่หันกลับไปมองฝั่งเลย"},
		{"id": "n02", "tag": "ครอบครัว · เก็บงำ", "axis": "tone", "excerpt": "ยายไม่เคยขึ้นเสียง ท่านเพียงวางถ้วยลง แล้วครัวทั้งห้องก็เงียบลงรอบเสียงกระเบื้องนั้น"},
		{"id": "n03", "tag": "เรื่องทะเล · บทสนทนา", "axis": "address", "excerpt": "เจ้าเรียกข้าว่ากัปตันได้ แต่ต้องรอให้มือเจ้าเค็มด้วยเกลือและหลังเจ้าเจ็บเสียก่อน"},
		{"id": "n04", "tag": "บันทึกหมู่บ้าน", "axis": "names", "excerpt": "สะพานแฟร์เฮเวนเก่าถูกสภาตั้งชื่อใหม่ถึงสองครั้ง แต่คนในหุบเขายังเรียกมันว่าท่าข้ามของคนสีข้าว ตามชื่อคนที่จมน้ำตายที่นั่น"},
		{"id": "n05", "tag": "ตลาด · เสียดสี", "axis": "fidelity", "excerpt": "เขานับเหรียญสองรอบ ซ่อนสองเหรียญไว้ในแขนเสื้อ แล้วยิ้มให้หญิงหม้ายราวกับเพิ่งให้บุญคุณใหญ่หลวงแก่เธอ"},
		{"id": "n06", "tag": "อากาศ · กวีลักษณ์", "axis": "tone", "excerpt": "บ่ายวันนั้นฝนไม่ได้ตกลงมา ฝนมาถึง ราวกับเจ้าหนี้ที่รอจนพอแล้วและถือเอกสารมาด้วย"},
		{"id": "n07", "tag": "ข้ามแม่น้ำ · พี่น้อง", "axis": "address", "excerpt": "ฟังนะน้องสาว แม่น้ำไม่สนหรอกว่าเรากลัวหรือไม่ มันสนแค่ว่าเท้าเรายังก้าวต่อไปไหม"},
		{"id": "n08", "tag": "จดหมาย · เป็นทางการ", "axis": "names", "excerpt": "หมอเบียทริกซ์ โอคอนคโว เซ็นจดหมายด้วยอักษรตัวแรกเพียงตัวเดียว อย่างที่เธอทำเสมอเมื่อโกรธจนไม่อยากเขียนชื่อเต็ม"},
		{"id": "n09", "tag": "กลับบ้าน · เงียบ", "axis": "tone", "excerpt": "ไม่มีอะไรเป็นวีรบุรุษในการอุ้มเด็กคนนั้นกลับบ้าน มีเพียงจังหวะช้าและดื้อรั้นของคนที่ตัดสินใจจะไม่หยุด"},
		{"id": "n10", "tag": "ศาล · โบราณ", "axis": "address", "excerpt": "ถ้าเจ้าเรียกผู้พิพากษาด้วยคำว่าเจ้า เขาจะจำหน้าเจ้าได้หนึ่งปี และจำชื่อเจ้าได้สิบปี"}
	]
}
