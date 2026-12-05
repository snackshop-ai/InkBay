extends RefCounted

# Ngu lieu COMIC nguon cho kho de Chung chi Dich gia: 10 khung truyen tranh moi
# ngon ngu nguon, gan truc rubric (colloquial / brevity / expression / panel).
# 12 x 10 = 120 khung; moi khung sinh 2 cau Nhom B cho tung chieu dich di ra.
# Chi la chu: thoai + chu thich + SFX, khong co audio.

const PACKS := {
	"en": [
		{"id": "c01", "tag": "Street scene · two speakers", "axis": "colloquial", "panel": "[PANEL 3] KAI: \"You're late.\" MIRA yanks the shutter halfway down. MIRA: \"Traffic. And no, I'm not sorry.\""},
		{"id": "c02", "tag": "Silent beat · one caption", "axis": "brevity", "panel": "[PANEL 5 · silent] A hand crushes a paper cup. CAPTION: \"Nine seconds left.\""},
		{"id": "c03", "tag": "Confrontation · close-up", "axis": "expression", "panel": "[PANEL 2 · close-up] LENA (SFX: SLAM): \"Get out.\" Her smile does not move. CAPTION: \"She had never smiled like that before.\""},
		{"id": "c04", "tag": "Old man · boy · tight frame", "axis": "panel", "panel": "[PANEL 4 · three lines max] OLD MAN: \"The key.\" BOY: \"What key?\" OLD MAN: \"The one you already used.\""},
		{"id": "c05", "tag": "Two friends · bike", "axis": "colloquial", "panel": "[PANEL 1] SAM: \"Mate, that's my bike.\" REX: \"Was.\""},
		{"id": "c06", "tag": "Countdown · no dialogue", "axis": "brevity", "panel": "[PANEL 6 · silent] SFX: TICK. CAPTION: \"One.\""},
		{"id": "c07", "tag": "Tea table · shaking hand", "axis": "expression", "panel": "[PANEL 2] AYA: \"I'm fine.\" Her hand shakes around the cup. CAPTION: \"She was not fine.\""},
		{"id": "c08", "tag": "Prison desk · two lines", "axis": "panel", "panel": "[PANEL 4 · tight frame] WARDEN: \"Name.\" PRISONER: \"You know it.\" WARDEN: \"Say it anyway.\""},
		{"id": "c09", "tag": "Kitchen · mother and son", "axis": "colloquial", "panel": "[PANEL 2] MUM: \"You eating?\" JO: \"Nah, I'm good.\" MUM: \"Sit down anyway.\""},
		{"id": "c10", "tag": "Doorway · waiting", "axis": "expression", "panel": "[PANEL 3] THEO: \"I waited.\" CAPTION: \"He had not moved from the door in six hours.\""}
	],
	"vi": [
		{"id": "c01", "tag": "Đường phố · hai người", "axis": "colloquial", "panel": "[KHUNG 3] KAI: \"Muộn thế.\" MIRA kéo cửa cuốn xuống nửa chừng. MIRA: \"Kẹt xe. Và không, tôi không xin lỗi.\""},
		{"id": "c02", "tag": "Khung lặng · một chú thích", "axis": "brevity", "panel": "[KHUNG 5 · không thoại] Một bàn tay bóp nát chiếc cốc giấy. CHÚ THÍCH: \"Còn chín giây.\""},
		{"id": "c03", "tag": "Đối mặt · cận cảnh", "axis": "expression", "panel": "[KHUNG 2 · cận cảnh] LENA (SFX: RẦM): \"Ra ngoài.\" Nụ cười của cô không hề đổi. CHÚ THÍCH: \"Cô chưa từng cười như thế bao giờ.\""},
		{"id": "c04", "tag": "Ông lão và cậu bé", "axis": "panel", "panel": "[KHUNG 4 · tối đa ba dòng] ÔNG LÃO: \"Chìa khóa.\" CẬU BÉ: \"Chìa nào?\" ÔNG LÃO: \"Cái cậu đã dùng rồi.\""},
		{"id": "c05", "tag": "Hai người bạn · xe đạp", "axis": "colloquial", "panel": "[KHUNG 1] SAM: \"Ê, xe đó của tao.\" REX: \"Của tao rồi.\""},
		{"id": "c06", "tag": "Đếm ngược · không thoại", "axis": "brevity", "panel": "[KHUNG 6 · không thoại] SFX: TÍCH. CHÚ THÍCH: \"Một.\""},
		{"id": "c07", "tag": "Bàn trà · bàn tay run", "axis": "expression", "panel": "[KHUNG 2] AYA: \"Tôi ổn.\" Bàn tay cô run quanh chiếc tách. CHÚ THÍCH: \"Cô ấy không ổn.\""},
		{"id": "c08", "tag": "Bàn ghi danh · hai dòng", "axis": "panel", "panel": "[KHUNG 4 · khung hẹp] CAI NGỤC: \"Tên.\" PHẠM NHÂN: \"Ông biết rồi.\" CAI NGỤC: \"Cứ nói.\""},
		{"id": "c09", "tag": "Bếp · mẹ và con", "axis": "colloquial", "panel": "[KHUNG 2] MẸ: \"Ăn cơm không?\" JO: \"Con no rồi.\" MẸ: \"Ngồi xuống đã.\""},
		{"id": "c10", "tag": "Cửa · chờ đợi", "axis": "expression", "panel": "[KHUNG 3] THEO: \"Tôi đã đợi.\" CHÚ THÍCH: \"Suốt sáu tiếng anh không rời khỏi cửa.\""}
	],
	"zh": [
		{"id": "c01", "tag": "街景 · 两人", "axis": "colloquial", "panel": "【第3格】凯：\"你来晚了。\" 米拉把卷帘门拉到一半。米拉：\"堵车。还有，我不道歉。\""},
		{"id": "c02", "tag": "静格 · 一句旁白", "axis": "brevity", "panel": "【第5格 · 无台词】一只手捏扁纸杯。旁白：\"还剩九秒。\""},
		{"id": "c03", "tag": "对峙 · 特写", "axis": "expression", "panel": "【第2格 · 特写】莉娜（音效：砰）：\"出去。\" 她的笑容一动不动。旁白：\"她从来没那样笑过。\""},
		{"id": "c04", "tag": "老人与少年", "axis": "panel", "panel": "【第4格 · 最多三行】老人：\"钥匙。\" 少年：\"什么钥匙？\" 老人：\"你已经用过的那把。\""},
		{"id": "c05", "tag": "两个朋友 · 自行车", "axis": "colloquial", "panel": "【第1格】山：\"喂，那是我的车。\" 雷克斯：\"以前是。\""},
		{"id": "c06", "tag": "倒数 · 无台词", "axis": "brevity", "panel": "【第6格 · 无台词】音效：滴答。旁白：\"一。\""},
		{"id": "c07", "tag": "茶桌 · 手在抖", "axis": "expression", "panel": "【第2格】绫：\"我没事。\" 她的手在茶杯周围发抖。旁白：\"她并不好。\""},
		{"id": "c08", "tag": "登记桌 · 两行", "axis": "panel", "panel": "【第4格 · 窄格】狱长：\"名字。\" 囚犯：\"你知道。\" 狱长：\"还是说出来。\""},
		{"id": "c09", "tag": "厨房 · 母子", "axis": "colloquial", "panel": "【第2格】妈妈：\"吃饭吗？\" 阿乔：\"不用了。\" 妈妈：\"先坐下。\""},
		{"id": "c10", "tag": "门口 · 等待", "axis": "expression", "panel": "【第3格】西奥：\"我等了。\" 旁白：\"六个小时里他没有离开过门口。\""}
	],
	"ja": [
		{"id": "c01", "tag": "街角 · 二人", "axis": "colloquial", "panel": "【3コマ目】カイ「遅いぞ。」ミラはシャッターを半分下ろす。ミラ「渋滞。それから、謝らないからね。」"},
		{"id": "c02", "tag": "無言のコマ · ナレーション一行", "axis": "brevity", "panel": "【5コマ目 · 台詞なし】紙コップを握りつぶす手。ナレーション「残り九秒。」"},
		{"id": "c03", "tag": "対峙 · アップ", "axis": "expression", "panel": "【2コマ目 · アップ】レナ（効果音：バン）「出て行って。」笑みは動かない。ナレーション「あんな笑い方は、したことがなかった。」"},
		{"id": "c04", "tag": "老人と少年", "axis": "panel", "panel": "【4コマ目 · 三行まで】老人「鍵を。」少年「どの鍵？」老人「お前がもう使った鍵だ。」"},
		{"id": "c05", "tag": "友人二人 · 自転車", "axis": "colloquial", "panel": "【1コマ目】サム「おい、それは俺の自転車だ。」レックス「だった。」"},
		{"id": "c06", "tag": "カウントダウン · 台詞なし", "axis": "brevity", "panel": "【6コマ目 · 台詞なし】効果音：チク。ナレーション「一。」"},
		{"id": "c07", "tag": "茶卓 · 震える手", "axis": "expression", "panel": "【2コマ目】アヤ「平気。」湯呑みを持つ手が震えている。ナレーション「平気ではなかった。」"},
		{"id": "c08", "tag": "受付 · 二行", "axis": "panel", "panel": "【4コマ目 · 狭いコマ】所長「名前。」囚人「知ってるだろう。」所長「言え。」"},
		{"id": "c09", "tag": "台所 · 母と息子", "axis": "colloquial", "panel": "【2コマ目】母「ご飯食べる？」ジョー「いいよ、平気。」母「とにかく座りなさい。」"},
		{"id": "c10", "tag": "戸口 · 待つ", "axis": "expression", "panel": "【3コマ目】テオ「待っていた。」ナレーション「六時間、彼は戸口から動かなかった。」"}
	],
	"ko": [
		{"id": "c01", "tag": "거리 · 두 사람", "axis": "colloquial", "panel": "[3컷] 카이: \"늦었네.\" 미라가 셔터를 반쯤 내린다. 미라: \"차 막혔어. 그리고 사과는 안 해.\""},
		{"id": "c02", "tag": "무음 컷 · 자막 한 줄", "axis": "brevity", "panel": "[5컷 · 대사 없음] 종이컵을 으스러뜨리는 손. 자막: \"아홉 초 남았다.\""},
		{"id": "c03", "tag": "대치 · 클로즈업", "axis": "expression", "panel": "[2컷 · 클로즈업] 레나(효과음: 쾅): \"나가.\" 미소는 움직이지 않는다. 자막: \"그런 웃음은 처음이었다.\""},
		{"id": "c04", "tag": "노인과 소년", "axis": "panel", "panel": "[4컷 · 세 줄까지] 노인: \"열쇠.\" 소년: \"무슨 열쇠요?\" 노인: \"네가 이미 쓴 열쇠.\""},
		{"id": "c05", "tag": "친구 둘 · 자전거", "axis": "colloquial", "panel": "[1컷] 샘: \"야, 그거 내 자전거야.\" 렉스: \"이제 내 거야.\""},
		{"id": "c06", "tag": "카운트다운 · 대사 없음", "axis": "brevity", "panel": "[6컷 · 대사 없음] 효과음: 째깍. 자막: \"하나.\""},
		{"id": "c07", "tag": "찻상 · 떨리는 손", "axis": "expression", "panel": "[2컷] 아야: \"괜찮아.\" 찻잔을 든 손이 떨린다. 자막: \"괜찮지 않았다.\""},
		{"id": "c08", "tag": "접수대 · 두 줄", "axis": "panel", "panel": "[4컷 · 좁은 컷] 소장: \"이름.\" 죄수: \"알잖아요.\" 소장: \"말해.\""},
		{"id": "c09", "tag": "부엌 · 엄마와 아들", "axis": "colloquial", "panel": "[2컷] 엄마: \"밥 먹을래?\" 조: \"아니, 괜찮아.\" 엄마: \"그래도 앉아.\""},
		{"id": "c10", "tag": "문가 · 기다림", "axis": "expression", "panel": "[3컷] 테오: \"기다렸어.\" 자막: \"여섯 시간 동안 그는 문가를 떠나지 않았다.\""}
	],
	"es": [
		{"id": "c01", "tag": "Calle · dos personajes", "axis": "colloquial", "panel": "[VIÑETA 3] KAI: \"Llegas tarde.\" MIRA baja la persiana a medias. MIRA: \"Tráfico. Y no, no pienso disculparme.\""},
		{"id": "c02", "tag": "Viñeta muda · una cartela", "axis": "brevity", "panel": "[VIÑETA 5 · sin diálogo] Una mano aplasta un vaso de papel. CARTELA: \"Quedan nueve segundos.\""},
		{"id": "c03", "tag": "Enfrentamiento · primer plano", "axis": "expression", "panel": "[VIÑETA 2 · primer plano] LENA (SFX: GOLPE): \"Fuera.\" Su sonrisa no se mueve. CARTELA: \"Nunca había sonreído así.\""},
		{"id": "c04", "tag": "Anciano y chico", "axis": "panel", "panel": "[VIÑETA 4 · tres líneas máximo] ANCIANO: \"La llave.\" CHICO: \"¿Qué llave?\" ANCIANO: \"La que ya usaste.\""},
		{"id": "c05", "tag": "Dos amigos · bici", "axis": "colloquial", "panel": "[VIÑETA 1] SAM: \"Tío, esa es mi bici.\" REX: \"Lo era.\""},
		{"id": "c06", "tag": "Cuenta atrás · sin diálogo", "axis": "brevity", "panel": "[VIÑETA 6 · sin diálogo] SFX: TIC. CARTELA: \"Uno.\""},
		{"id": "c07", "tag": "Mesa de té · mano temblorosa", "axis": "expression", "panel": "[VIÑETA 2] AYA: \"Estoy bien.\" La mano le tiembla alrededor de la taza. CARTELA: \"No estaba bien.\""},
		{"id": "c08", "tag": "Mostrador · dos líneas", "axis": "panel", "panel": "[VIÑETA 4 · encuadre cerrado] DIRECTOR: \"Nombre.\" PRESO: \"Ya lo sabes.\" DIRECTOR: \"Dilo igual.\""},
		{"id": "c09", "tag": "Cocina · madre e hijo", "axis": "colloquial", "panel": "[VIÑETA 2] MADRE: \"¿Comes?\" JO: \"No, estoy bien.\" MADRE: \"Siéntate igual.\""},
		{"id": "c10", "tag": "Puerta · espera", "axis": "expression", "panel": "[VIÑETA 3] THEO: \"Esperé.\" CARTELA: \"Seis horas sin moverse de la puerta.\""}
	],
	"fr": [
		{"id": "c01", "tag": "Rue · deux personnages", "axis": "colloquial", "panel": "[CASE 3] KAI : « T'es en retard. » MIRA baisse le rideau à moitié. MIRA : « Embouteillages. Et non, je ne m'excuse pas. »"},
		{"id": "c02", "tag": "Case muette · un cartouche", "axis": "brevity", "panel": "[CASE 5 · sans dialogue] Une main écrase un gobelet en carton. CARTOUCHE : « Neuf secondes restantes. »"},
		{"id": "c03", "tag": "Face-à-face · gros plan", "axis": "expression", "panel": "[CASE 2 · gros plan] LENA (SFX : CLAC) : « Sors. » Son sourire ne bouge pas. CARTOUCHE : « Elle n'avait jamais souri comme ça. »"},
		{"id": "c04", "tag": "Vieil homme et gamin", "axis": "panel", "panel": "[CASE 4 · trois lignes maximum] LE VIEIL HOMME : « La clé. » LE GAMIN : « Quelle clé ? » LE VIEIL HOMME : « Celle que tu as déjà utilisée. »"},
		{"id": "c05", "tag": "Deux amis · vélo", "axis": "colloquial", "panel": "[CASE 1] SAM : « Mec, c'est mon vélo. » REX : « C'était. »"},
		{"id": "c06", "tag": "Compte à rebours · sans dialogue", "axis": "brevity", "panel": "[CASE 6 · sans dialogue] SFX : TIC. CARTOUCHE : « Un. »"},
		{"id": "c07", "tag": "Table à thé · main tremblante", "axis": "expression", "panel": "[CASE 2] AYA : « Ça va. » Sa main tremble autour de la tasse. CARTOUCHE : « Elle n'allait pas bien. »"},
		{"id": "c08", "tag": "Guichet · deux lignes", "axis": "panel", "panel": "[CASE 4 · cadre serré] LE DIRECTEUR : « Nom. » LE PRISONNIER : « Tu le sais. » LE DIRECTEUR : « Dis-le quand même. »"},
		{"id": "c09", "tag": "Cuisine · mère et fils", "axis": "colloquial", "panel": "[CASE 2] MAMAN : « Tu manges ? » JO : « Non, ça va. » MAMAN : « Assieds-toi quand même. »"},
		{"id": "c10", "tag": "Embrasure · attente", "axis": "expression", "panel": "[CASE 3] THÉO : « J'ai attendu. » CARTOUCHE : « Six heures sans quitter la porte. »"}
	],
	"de": [
		{"id": "c01", "tag": "Straße · zwei Figuren", "axis": "colloquial", "panel": "[PANEL 3] KAI: \"Du bist spät.\" MIRA zieht den Rollladen halb herunter. MIRA: \"Verkehr. Und nein, ich entschuldige mich nicht.\""},
		{"id": "c02", "tag": "Stummer Panel · eine Textzeile", "axis": "brevity", "panel": "[PANEL 5 · stumm] Eine Hand zerdrückt einen Pappbecher. TEXT: \"Noch neun Sekunden.\""},
		{"id": "c03", "tag": "Konfrontation · Nahaufnahme", "axis": "expression", "panel": "[PANEL 2 · Nahaufnahme] LENA (SFX: KNALL): \"Raus.\" Ihr Lächeln bewegt sich nicht. TEXT: \"So hatte sie noch nie gelächelt.\""},
		{"id": "c04", "tag": "Alter Mann und Junge", "axis": "panel", "panel": "[PANEL 4 · höchstens drei Zeilen] DER ALTE: \"Der Schlüssel.\" DER JUNGE: \"Welcher Schlüssel?\" DER ALTE: \"Der, den du schon benutzt hast.\""},
		{"id": "c05", "tag": "Zwei Freunde · Fahrrad", "axis": "colloquial", "panel": "[PANEL 1] SAM: \"Alter, das ist mein Rad.\" REX: \"War.\""},
		{"id": "c06", "tag": "Countdown · ohne Dialog", "axis": "brevity", "panel": "[PANEL 6 · ohne Dialog] SFX: TICKEN. TEXT: \"Eins.\""},
		{"id": "c07", "tag": "Teetisch · zitternde Hand", "axis": "expression", "panel": "[PANEL 2] AYA: \"Mir geht es gut.\" Ihre Hand zittert um die Tasse. TEXT: \"Ihr ging es nicht gut.\""},
		{"id": "c08", "tag": "Schalter · zwei Zeilen", "axis": "panel", "panel": "[PANEL 4 · enges Bild] DER DIREKTOR: \"Name.\" DER HÄFTLING: \"Du weißt ihn.\" DER DIREKTOR: \"Sag ihn trotzdem.\""},
		{"id": "c09", "tag": "Küche · Mutter und Sohn", "axis": "colloquial", "panel": "[PANEL 2] MAMA: \"Isst du was?\" JO: \"Nee, passt schon.\" MAMA: \"Setz dich trotzdem hin.\""},
		{"id": "c10", "tag": "Tür · Warten", "axis": "expression", "panel": "[PANEL 3] THEO: \"Ich habe gewartet.\" TEXT: \"Sechs Stunden lang rührte er sich nicht von der Tür.\""}
	],
	"pt": [
		{"id": "c01", "tag": "Rua · dois personagens", "axis": "colloquial", "panel": "[QUADRINHO 3] KAI: \"Você está atrasada.\" MIRA puxa a persiana até a metade. MIRA: \"Trânsito. E não, não vou pedir desculpa.\""},
		{"id": "c02", "tag": "Quadrinho mudo · uma legenda", "axis": "brevity", "panel": "[QUADRINHO 5 · sem fala] Uma mão amassa um copo de papel. LEGENDA: \"Faltam nove segundos.\""},
		{"id": "c03", "tag": "Confronto · close", "axis": "expression", "panel": "[QUADRINHO 2 · close] LENA (SFX: BAM): \"Saia.\" O sorriso dela não se move. LEGENDA: \"Ela nunca tinha sorrido assim.\""},
		{"id": "c04", "tag": "Velho e garoto", "axis": "panel", "panel": "[QUADRINHO 4 · no máximo três linhas] O VELHO: \"A chave.\" O GAROTO: \"Que chave?\" O VELHO: \"A que você já usou.\""},
		{"id": "c05", "tag": "Dois amigos · bicicleta", "axis": "colloquial", "panel": "[QUADRINHO 1] SAM: \"Cara, essa bike é minha.\" REX: \"Era.\""},
		{"id": "c06", "tag": "Contagem · sem fala", "axis": "brevity", "panel": "[QUADRINHO 6 · sem fala] SFX: TIQUE. LEGENDA: \"Um.\""},
		{"id": "c07", "tag": "Mesa de chá · mão trêmula", "axis": "expression", "panel": "[QUADRINHO 2] AYA: \"Estou bem.\" A mão dela treme em volta da xícara. LEGENDA: \"Ela não estava bem.\""},
		{"id": "c08", "tag": "Guichê · duas linhas", "axis": "panel", "panel": "[QUADRINHO 4 · enquadramento fechado] O DIRETOR: \"Nome.\" O PRESO: \"Você sabe.\" O DIRETOR: \"Diga mesmo assim.\""},
		{"id": "c09", "tag": "Cozinha · mãe e filho", "axis": "colloquial", "panel": "[QUADRINHO 2] MÃE: \"Vai comer?\" JO: \"Não, tô de boa.\" MÃE: \"Senta aqui mesmo assim.\""},
		{"id": "c10", "tag": "Porta · espera", "axis": "expression", "panel": "[QUADRINHO 3] THEO: \"Eu esperei.\" LEGENDA: \"Seis horas sem sair da porta.\""}
	],
	"ru": [
		{"id": "c01", "tag": "Улица · двое", "axis": "colloquial", "panel": "[КАДР 3] КАЙ: \"Ты опоздала.\" МИРА опускает жалюзи до половины. МИРА: \"Пробки. И нет, я не извиняюсь.\""},
		{"id": "c02", "tag": "Немой кадр · одна подпись", "axis": "brevity", "panel": "[КАДР 5 · без реплик] Рука сминает бумажный стакан. ПОДПИСЬ: \"Осталось девять секунд.\""},
		{"id": "c03", "tag": "Противостояние · крупный план", "axis": "expression", "panel": "[КАДР 2 · крупный план] ЛЕНА (ЗВУК: ХЛОП): \"Уйди.\" Её улыбка не меняется. ПОДПИСЬ: \"Она никогда так не улыбалась.\""},
		{"id": "c04", "tag": "Старик и мальчик", "axis": "panel", "panel": "[КАДР 4 · не больше трёх строк] СТАРИК: \"Ключ.\" МАЛЬЧИК: \"Какой ключ?\" СТАРИК: \"Тот, которым ты уже пользовался.\""},
		{"id": "c05", "tag": "Двое друзей · велосипед", "axis": "colloquial", "panel": "[КАДР 1] СЭМ: \"Слушай, это мой велосипед.\" РЕКС: \"Был.\""},
		{"id": "c06", "tag": "Отсчёт · без реплик", "axis": "brevity", "panel": "[КАДР 6 · без реплик] ЗВУК: ТИК. ПОДПИСЬ: \"Один.\""},
		{"id": "c07", "tag": "Чайный стол · дрожащая рука", "axis": "expression", "panel": "[КАДР 2] АЯ: \"Я в порядке.\" Её рука дрожит вокруг чашки. ПОДПИСЬ: \"Она была не в порядке.\""},
		{"id": "c08", "tag": "Стойка · две строки", "axis": "panel", "panel": "[КАДР 4 · тесный кадр] НАЧАЛЬНИК: \"Имя.\" ЗАКЛЮЧЁННЫЙ: \"Ты его знаешь.\" НАЧАЛЬНИК: \"Всё равно скажи.\""},
		{"id": "c09", "tag": "Кухня · мать и сын", "axis": "colloquial", "panel": "[КАДР 2] МАМА: \"Будешь есть?\" ДЖО: \"Не, я в норме.\" МАМА: \"Всё равно садись.\""},
		{"id": "c10", "tag": "Дверь · ожидание", "axis": "expression", "panel": "[КАДР 3] ТЕО: \"Я ждал.\" ПОДПИСЬ: \"Шесть часов он не отходил от двери.\""}
	],
	"id": [
		{"id": "c01", "tag": "Jalan · dua tokoh", "axis": "colloquial", "panel": "[PANEL 3] KAI: \"Kamu telat.\" MIRA menarik rolling door setengah. MIRA: \"Macet. Dan tidak, aku tidak minta maaf.\""},
		{"id": "c02", "tag": "Panel hening · satu narasi", "axis": "brevity", "panel": "[PANEL 5 · tanpa dialog] Sebuah tangan meremas gelas kertas. NARASI: \"Sembilan detik lagi.\""},
		{"id": "c03", "tag": "Konfrontasi · close-up", "axis": "expression", "panel": "[PANEL 2 · close-up] LENA (SFX: BRAK): \"Keluar.\" Senyumnya tidak bergerak. NARASI: \"Dia belum pernah tersenyum seperti itu.\""},
		{"id": "c04", "tag": "Orang tua dan anak", "axis": "panel", "panel": "[PANEL 4 · maksimal tiga baris] ORANG TUA: \"Kuncinya.\" ANAK: \"Kunci apa?\" ORANG TUA: \"Yang sudah kamu pakai.\""},
		{"id": "c05", "tag": "Dua sahabat · sepeda", "axis": "colloquial", "panel": "[PANEL 1] SAM: \"Bro, itu sepedaku.\" REX: \"Dulu.\""},
		{"id": "c06", "tag": "Hitung mundur · tanpa dialog", "axis": "brevity", "panel": "[PANEL 6 · tanpa dialog] SFX: TIK. NARASI: \"Satu.\""},
		{"id": "c07", "tag": "Meja teh · tangan gemetar", "axis": "expression", "panel": "[PANEL 2] AYA: \"Aku baik-baik saja.\" Tangannya gemetar memegang cangkir. NARASI: \"Dia tidak baik-baik saja.\""},
		{"id": "c08", "tag": "Meja pendaftaran · dua baris", "axis": "panel", "panel": "[PANEL 4 · bingkai sempit] SIPIR: \"Nama.\" TAHANAN: \"Kamu tahu.\" SIPIR: \"Sebutkan saja.\""},
		{"id": "c09", "tag": "Dapur · ibu dan anak", "axis": "colloquial", "panel": "[PANEL 2] IBU: \"Mau makan?\" JO: \"Nggak, aku oke.\" IBU: \"Duduk dulu.\""},
		{"id": "c10", "tag": "Pintu · menunggu", "axis": "expression", "panel": "[PANEL 3] THEO: \"Aku menunggu.\" NARASI: \"Enam jam dia tidak beranjak dari pintu.\""}
	],
	"th": [
		{"id": "c01", "tag": "ถนน · สองตัวละคร", "axis": "colloquial", "panel": "[ช่อง 3] ไค: \"มาสายนะ\" มิรา ดึงม้วนประตูลงครึ่งหนึ่ง มิรา: \"รถติด แล้วก็ ไม่ขอโทษด้วย\""},
		{"id": "c02", "tag": "ช่องเงียบ · บรรยายบรรทัดเดียว", "axis": "brevity", "panel": "[ช่อง 5 · ไม่มีบทพูด] มือข้างหนึ่งบีบแก้วกระดาษจนยับ บรรยาย: \"เหลือเก้าวินาที\""},
		{"id": "c03", "tag": "เผชิญหน้า · โคลสอัพ", "axis": "expression", "panel": "[ช่อง 2 · โคลสอัพ] เลนา (เสียง: ปัง): \"ออกไป\" รอยยิ้มของเธอไม่ขยับ บรรยาย: \"เธอไม่เคยยิ้มแบบนั้นมาก่อน\""},
		{"id": "c04", "tag": "ชายชรากับเด็กหนุ่ม", "axis": "panel", "panel": "[ช่อง 4 · ไม่เกินสามบรรทัด] ชายชรา: \"กุญแจ\" เด็กหนุ่ม: \"กุญแจอะไร\" ชายชรา: \"ดอกที่เธอใช้ไปแล้ว\""},
		{"id": "c05", "tag": "เพื่อนสองคน · จักรยาน", "axis": "colloquial", "panel": "[ช่อง 1] แซม: \"เฮ้ย นั่นจักรยานฉัน\" เร็กซ์: \"เคยเป็น\""},
		{"id": "c06", "tag": "นับถอยหลัง · ไม่มีบทพูด", "axis": "brevity", "panel": "[ช่อง 6 · ไม่มีบทพูด] เสียง: ติ๊ก บรรยาย: \"หนึ่ง\""},
		{"id": "c07", "tag": "โต๊ะน้ำชา · มือสั่น", "axis": "expression", "panel": "[ช่อง 2] อายะ: \"ฉันไม่เป็นไร\" มือของเธอสั่นรอบถ้วย บรรยาย: \"เธอไม่สบายใจเลย\""},
		{"id": "c08", "tag": "เคาน์เตอร์ · สองบรรทัด", "axis": "panel", "panel": "[ช่อง 4 · กรอบแคบ] ผู้คุม: \"ชื่อ\" นักโทษ: \"ก็รู้อยู่\" ผู้คุม: \"บอกมาดี ๆ\""},
		{"id": "c09", "tag": "ห้องครัว · แม่กับลูก", "axis": "colloquial", "panel": "[ช่อง 2] แม่: \"จะกินข้าวไหม\" โจ: \"ไม่ล่ะ แม่ ฉันโอเค\" แม่: \"นั่งลงก่อน\""},
		{"id": "c10", "tag": "ประตู · การรอคอย", "axis": "expression", "panel": "[ช่อง 3] เทโอ: \"ฉันรอ\" บรรยาย: \"หกชั่วโมงเขาไม่ขยับจากประตูเลย\""}
	]
}
