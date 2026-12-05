class_name LanguageExamBankExtra2
extends RefCounted

# Bổ sung 8 câu cho mỗi ngôn ngữ trong 9 ngôn ngữ của language_exam_bank_extra.gd
# (zh, ko, es, fr, de, pt, ru, id, th) để mỗi ngôn ngữ đủ 32 câu, chia đều
# 8 MT_DETECTION / 8 TONE_CONTEXT / 8 READING_INFERENCE / 8 IDIOM_GENRE.
# Nhờ vậy hai lượt thi liên tiếp vẫn bốc được đề không trùng câu như vi/en/ja.
# Cùng cấu trúc dữ liệu với file gốc: id, language, group, format, context,
# prompt, options (4), correctIndex, explanation; nhóm đọc có passage.

const G_MT := "MT_DETECTION"
const G_TONE := "TONE_CONTEXT"
const G_READ := "READING_INFERENCE"
const G_IDIOM := "IDIOM_GENRE"

static var _cache: Dictionary = {}


static func bank() -> Dictionary:
	if _cache.is_empty():
		_cache = {
			"zh": _zh_items(),
			"ko": _ko_items(),
			"es": _es_items(),
			"fr": _fr_items(),
			"de": _de_items(),
			"pt": _pt_items(),
			"ru": _ru_items(),
			"id": _id_items(),
			"th": _th_items()
		}
	return _cache


static func has(code: String) -> bool:
	return bank().has(str(code).strip_edges().to_lower())


static func _lang_of(id: String) -> String:
	return id.split("-")[0]


static func _q(id: String, group: String, format: String, context: String, prompt: String, options: Array, correct: int, explanation: String) -> Dictionary:
	return {
		"id": id,
		"language": _lang_of(id),
		"group": group,
		"format": format,
		"context": context,
		"prompt": prompt,
		"options": options,
		"correctIndex": correct,
		"explanation": explanation
	}


static func _r(id: String, context: String, prompt: String, options: Array, correct: int, explanation: String, passage: String) -> Dictionary:
	return {
		"id": id,
		"language": _lang_of(id),
		"group": G_READ,
		"format": "NOVEL",
		"context": context,
		"prompt": prompt,
		"passage": passage,
		"options": options,
		"correctIndex": correct,
		"explanation": explanation
	}


static func _zh_items() -> Array:
	return [
		_q("zh-mt-7", G_MT, "NOVEL", "都市 · 电话", "哪一句最自然？",
			["关于明天的会议，我已经把通知发给大家了。", "明天的会议的通知已经被我向大家发送完成。", "我已经进行了把明天的会议通知发送给大家的行为。", "明天的会议的通知，发送给大家这件事由我完成。"], 0,
			"A 是中文的主动句；其余都是照搬英文名词化结构的翻译腔。"),
		_q("zh-mt-8", G_MT, "COMIC", "武侠 · 出招", "哪句更像连载小说的写法？",
			["他剑势未尽，人已退到三步之外。", "他的剑的动作还没有结束的时候，他的人已经退到了三步以外的位置。", "人被退到了三步之外，在剑势还没有结束的时候。", "剑势还没有完全地结束，然后他后退了三步。"], 0,
			"A 短句带节奏；其余把动作拆成说明文，失去武侠的速度感。"),
		_q("zh-tone-8", G_TONE, "NOVEL", "古装 · 家宴", "哪句最符合长辈对晚辈的口吻？",
			["坐下吧，别站着。先吃口热的。", "请你立即入座，并且食用温热的食物。", "根据礼节，你应当坐下并进食。", "你被要求坐下，因为食物是热的。"], 0,
			"A 是家常的吩咐；其余是公文与被动态，不像长辈说话。"),
		_r("zh-read-7", "散文 · 晚饭之后", "这段话最可能想表现什么？",
			["她心里有事，动作放慢了。", "她很渴，所以先喝茶。", "茶是刚泡好的。", "她在等别人来收拾桌子。"], 0,
			"“才”“还是”说明她的心思不在眼前的家务上。",
			"她把碗洗完，擦了手，才在桌边坐下。桌上的茶已经凉了，她还是端起来喝了一口。"),
		_r("zh-read-8", "商号 · 查账", "小伙计为什么不敢说话？",
			["怕被追究责任。", "没听见掌柜说话。", "要去关店门。", "掌柜在夸他。"], 0,
			"“手停在半空”是心虚的动作；账不对，先被问的就是他。",
			"掌柜的把算盘打了三遍，抬头说：「这账不对。」小伙计的手停在半空，没敢应声。"),
		_q("zh-idiom-6", G_IDIOM, "NOVEL", "成语 · 说话分寸", "「他说话总留三分。」是什么意思？",
			["说话有分寸，不把话说满。", "每次只说三句话。", "说话声音很小。", "故意隐瞒全部事实。"], 0,
			"“留三分”指留余地，是分寸感，不是字数或音量。"),
		_q("zh-idiom-7", G_IDIOM, "COMIC", "口语 · 事情还没谱", "「这事八字还没一撇。」是什么意思？",
			["事情还没有眉目。", "字写得很潦草。", "事情已经办成。", "只差最后一笔。"], 0,
			"“没一撇”指连第一笔都没落，即毫无进展。"),
		_q("zh-idiom-8", G_IDIOM, "COMIC", "口语 · 误会", "「别把话听岔了。」是什么意思？",
			["不要误解意思。", "不要听得太大声。", "不要换话题。", "不要重复一遍。"], 0,
			"“听岔”是听错、理解偏了。")
	]


static func _ko_items() -> Array:
	return [
		_q("ko-mt-7", G_MT, "NOVEL", "도시 · 전화", "가장 자연스러운 문장은?",
			["내일 회의 안내는 이미 다들한테 보냈어.", "내일 회의의 안내가 나에 의해 모두에게 보내졌다.", "나는 모두에게 내일 회의 안내를 보내는 일을 수행했다.", "내일 회의에 관한 안내가 모두에게 보내진 상태이다."], 0,
			"A는 한국어의 능동 구어체이고, 나머지는 영어 명사화 구조를 그대로 옮긴 번역투다."),
		_q("ko-mt-8", G_MT, "COMIC", "무협 · 검 초식", "연재 소설 문장으로 가장 알맞은 것은?",
			["검끝이 닿기 전에 그는 이미 세 걸음 물러나 있었다.", "그의 검의 동작이 아직 끝나지 않았을 때 그는 세 걸음 뒤로 물러났다.", "세 걸음의 후퇴가 그에 의해 이루어졌다, 검의 동작이 끝나기 전에.", "검은 아직 끝나지 않았고, 그래서 그는 뒤로 갔다."], 0,
			"A는 짧고 속도감이 있다. 나머지는 동작을 설명문처럼 풀어 놓아 무협의 리듬이 죽는다."),
		_q("ko-tone-8", G_TONE, "NOVEL", "사극 · 가족 잔치", "어른이 아랫사람에게 하는 말로 알맞은 것은?",
			["앉아라, 서 있지 말고. 뜨거울 때 한 술 먹어라.", "즉시 착석하시고 따뜻한 음식을 섭취하십시오.", "예법에 따라 앉아서 식사해야 한다.", "음식이 뜨거우므로 앉는 것이 요구된다."], 0,
			"A는 집안 어른의 명령형이다. 나머지는 안내문·규정체라 가족 대화로 어색하다."),
		_r("ko-read-7", "에세이 · 저녁상", "이 문단이 보여 주려는 것은?",
			["마음에 걸리는 일이 있어 동작이 느려졌다.", "목이 말라서 차부터 마셨다.", "차를 방금 우리었다.", "누군가 치워 주기를 기다린다."], 0,
			"‘다 씻고 … 뒤에야’와 ‘그래도’가 마음이 딴 데 있는 사람의 느린 움직임을 만든다.",
			"그녀는 그릇을 다 씻고 손을 닦은 뒤에야 식탁에 앉았다. 차는 이미 식어 있었지만, 그녀는 그래도 한 모금 마셨다."),
		_r("ko-read-8", "상점 · 장부", "점원이 말을 잇지 못한 까닭은?",
			["책임을 물을까 봐 두려워서", "소리를 듣지 못해서", "가게 문을 닫아야 해서", "칭찬을 받아서"], 0,
			"‘손이 허공에서 멈췄다’는 잘못이 자기에게 돌아올까 봐 굳은 몸짓이다.",
			"주인은 주판을 세 번 튕긴 뒤 고개를 들었다. “이 장부는 안 맞아.” 점원의 손이 허공에서 멈췄고, 아무 말도 하지 못했다."),
		_q("ko-idiom-6", G_IDIOM, "NOVEL", "관용구 · 말의 결", "「말을 곱씹다」의 뜻은?",
			["말을 신중하게 되새긴다.", "같은 말을 세 번 크게 한다.", "말을 아주 빨리 한다.", "한 말을 잊어버린다."], 0,
			"곱씹다는 되새겨 생각한다는 뜻이지 소리나 횟수를 말하지 않는다."),
		_q("ko-idiom-7", G_IDIOM, "COMIC", "관용구 · 급한 상황", "「발등에 불이 떨어졌다」는 상황은?",
			["일이 급박해졌다.", "발을 다쳤다.", "날씨가 더워졌다.", "일이 다 끝났다."], 0,
			"발등에 불이 떨어지면 당장 뛰어야 하므로 일이 다급해진 상황이다."),
		_q("ko-idiom-8", G_IDIOM, "COMIC", "관용구 · 못 믿겠다", "「귀를 의심하다」의 뜻은?",
			["들은 말을 믿기 어렵다.", "귀가 아파서 못 듣는다.", "남의 말을 안 듣는다.", "소리가 아주 작다."], 0,
			"들은 내용이 믿기 어려울 때 쓰는 표현이다.")
	]


static func _es_items() -> Array:
	return [
		_q("es-mt-7", G_MT, "NOVEL", "Urbano · llamada", "¿Qué frase suena más natural?",
			["Ya les mandé el aviso de la reunión de mañana.", "El aviso de la reunión de mañana ya fue enviado por mí a todos ellos.", "Yo realicé el envío del aviso de la reunión de mañana a todos.", "En relación a la reunión de mañana, el aviso ha sido por mí enviado."], 0,
			"A es una frase activa y oral; las otras tres copian la nominalización y la pasiva del inglés."),
		_q("es-mt-8", G_MT, "COMIC", "Wuxia · estocada", "¿Qué frase se lee como una novela por entregas?",
			["Antes de que la punta lo alcanzara, ya se había echado tres pasos atrás.", "Su espada aún no había terminado cuando él retrocedió tres pasos.", "El movimiento de la espada no terminado, un retroceso de tres pasos fue realizado por él.", "La espada seguía, por eso él fue hacia atrás."], 0,
			"A tiene ritmo de escena de acción; las demás explican el movimiento como un informe."),
		_q("es-tone-8", G_TONE, "NOVEL", "Época · banquete familiar", "¿Qué frase encaja con un mayor hablando a un joven?",
			["Siéntate, no te quedes de pie. Come algo caliente.", "Proceda a sentarse de inmediato y consuma alimento caliente.", "Según la etiqueta, debe sentarse y comer.", "Se le solicita sentarse porque la comida está caliente."], 0,
			"A es una orden cariñosa de familia; las otras suenan a aviso oficial."),
		_r("es-read-7", "Costumbrismo · después de cenar", "¿Qué sugiere el texto?",
			["Tenía algo en la cabeza y se movía despacio.", "Tenía mucha sed y bebió primero.", "El té se acababa de preparar.", "Esperaba a que alguien recogiera la mesa."], 0,
			"«solo entonces» y «aun así» muestran a alguien con la cabeza en otra parte.",
			"Fregó los platos, se secó las manos y solo entonces se sentó a la mesa. El té ya estaba frío, pero aun así bebió un sorbo."),
		_r("es-read-8", "Comercio · revisión de cuentas", "¿Por qué calla el aprendiz?",
			["Teme que le echen la culpa.", "No oyó nada.", "Tiene que cerrar la tienda.", "El dueño lo está felicitando."], 0,
			"La mano suspendida en el aire es el gesto de quien se siente descubierto.",
			"El dueño contó tres veces en el ábaco y levantó la vista: —Esta cuenta no cuadra. La mano del aprendiz se quedó en el aire; no se atrevió a responder."),
		_q("es-idiom-6", G_IDIOM, "NOVEL", "Modismo · desconfianza", "«Quedarse con la mosca detrás de la oreja» significa…",
			["desconfiar de algo.", "espantar un insecto.", "tener comezón en la oreja.", "olvidar un recado."], 0,
			"La mosca detrás de la oreja es la sospecha que no se va."),
		_q("es-idiom-7", G_IDIOM, "COMIC", "Modismo · apuros", "«Estar con el agua al cuello» significa…",
			["estar en apuros.", "nadar en el mar.", "tener mucha sed.", "vivir junto a un río."], 0,
			"El agua al cuello es la imagen de verse sin salida."),
		_q("es-idiom-8", G_IDIOM, "COMIC", "Modismo · terquedad", "«No dar el brazo a torcer» significa…",
			["mantener la propia opinión.", "romperse un brazo.", "saludar con la mano.", "rendirse enseguida."], 0,
			"No dejar que te tuerzan el brazo es no ceder en lo que uno sostiene.")
	]

static func _fr_items() -> Array:
	return [
		_q("fr-mt-7", G_MT, "NOVEL", "Urbain · appel", "Quelle phrase sonne le plus naturel ?",
			["J'ai déjà envoyé l'avis de la réunion de demain à tout le monde.", "L'avis de la réunion de demain a déjà été envoyé par moi à tout le monde.", "J'ai effectué l'envoi de l'avis de la réunion de demain à tous.", "Concernant la réunion de demain, l'avis a été par moi envoyé."], 0,
			"A est une phrase active et parlée ; les trois autres gardent la nominalisation et la passive de l'anglais."),
		_q("fr-mt-8", G_MT, "COMIC", "Wuxia · botte", "Quelle phrase se lit comme un roman-feuilleton ?",
			["Avant que la pointe ne l'atteigne, il avait déjà reculé de trois pas.", "Son épée n'était pas encore finie quand il recula de trois pas.", "Le mouvement de l'épée non terminé, un recul de trois pas fut effectué par lui.", "L'épée continuait, donc il est allé en arrière."], 0,
			"A garde le rythme de la scène ; les autres décrivent le geste comme un rapport."),
		_q("fr-tone-8", G_TONE, "NOVEL", "Époque · repas de famille", "Quelle phrase convient à un aîné qui parle à un cadet ?",
			["Assieds-toi, ne reste pas debout. Mange quelque chose de chaud.", "Veuillez procéder à votre assise immédiate et consommer un aliment chaud.", "Selon l'étiquette, il convient de s'asseoir et de manger.", "Il vous est demandé de vous asseoir car le plat est chaud."], 0,
			"A est une injonction affectueuse ; les autres sonnent comme une consigne administrative."),
		_r("fr-read-7", "Chronique · après le dîner", "Que suggère ce passage ?",
			["Elle avait quelque chose en tête et ralentissait.", "Elle avait très soif et but d'abord.", "Le thé venait d'être infusé.", "Elle attendait qu'on débarrasse la table."], 0,
			"« ne s'assit qu'ensuite » et « quand même » montrent une tête ailleurs.",
			"Elle lava les bols, s'essuya les mains et ne s'assit qu'ensuite à table. Le thé était déjà froid, mais elle en but quand même une gorgée."),
		_r("fr-read-8", "Commerce · vérification des comptes", "Pourquoi le commis se tait-il ?",
			["Il craint d'être mis en cause.", "Il n'a rien entendu.", "Il doit fermer la boutique.", "Le patron le félicite."], 0,
			"La main suspendue en l'air est le geste de celui qui se sent pris.",
			"Le patron compta trois fois sur le boulier, puis leva les yeux : « Ce compte ne tombe pas juste. » La main du commis resta en l'air ; il n'osa rien dire."),
		_q("fr-idiom-6", G_IDIOM, "NOVEL", "Expression · influence", "« Avoir le bras long » signifie…",
			["avoir de l'influence.", "être très grand.", "avoir mal au bras.", "être maladroit."], 0,
			"Le bras long est l'image du pouvoir qui porte loin."),
		_q("fr-idiom-7", G_IDIOM, "COMIC", "Expression · rendez-vous", "« Poser un lapin » signifie…",
			["ne pas venir à un rendez-vous.", "offrir un animal.", "préparer un plat.", "arriver en avance."], 0,
			"Poser un lapin, c'est faire faux bond à quelqu'un."),
		_q("fr-idiom-8", G_IDIOM, "COMIC", "Expression · clarifier", "« Mettre les points sur les i » signifie…",
			["clarifier les choses.", "corriger l'orthographe.", "écrire très vite.", "changer de sujet."], 0,
			"Mettre les points sur les i, c'est lever toute ambiguïté.")
	]


static func _de_items() -> Array:
	return [
		_q("de-mt-7", G_MT, "NOVEL", "Großstadt · Anruf", "Welcher Satz klingt am natürlichsten?",
			["Ich habe allen schon die Nachricht für das Treffen morgen geschickt.", "Die Nachricht für das Treffen morgen wurde von mir bereits an alle geschickt.", "Ich habe die Durchführung des Versendens der Nachricht für morgen an alle vorgenommen.", "Was das Treffen morgen betrifft, ist die Nachricht von mir versendet worden."], 0,
			"A ist ein aktiver, gesprochener Satz; die anderen behalten die englische Nominalisierung und Passivkonstruktion."),
		_q("de-mt-8", G_MT, "COMIC", "Wuxia · Stoß", "Welcher Satz liest sich wie ein Fortsetzungsroman?",
			["Bevor die Spitze ihn erreichte, war er schon drei Schritte zurückgewichen.", "Sein Schwert war noch nicht fertig, als er drei Schritte zurückging.", "Die Bewegung des Schwertes nicht beendet, wurde ein Rückzug von drei Schritten von ihm vollzogen.", "Das Schwert ging weiter, deshalb ging er nach hinten."], 0,
			"A hat das Tempo einer Actionszene; die anderen zerlegen die Bewegung in einen Bericht."),
		_q("de-tone-8", G_TONE, "NOVEL", "Historie · Familienessen", "Welcher Satz passt zu einem Älteren, der mit einem Jüngeren spricht?",
			["Setz dich, bleib nicht stehen. Iss etwas Warmes.", "Begeben Sie sich unverzüglich zum Sitzen und konsumieren Sie warme Nahrung.", "Der Etikette entsprechend solltest du dich setzen und essen.", "Es wird von Ihnen verlangt, sich zu setzen, da die Speise warm ist."], 0,
			"A ist eine herzliche Anweisung; die anderen klingen nach Aushang."),
		_r("de-read-7", "Skizze · nach dem Abendessen", "Was deutet der Abschnitt an?",
			["Sie war in Gedanken und wurde langsam.", "Sie hatte großen Durst und trank zuerst.", "Der Tee war gerade aufgebrüht.", "Sie wartete, dass abgeräumt wird."], 0,
			"»erst dann« und »trotzdem« zeigen jemanden, der mit den Gedanken woanders ist.",
			"Sie spülte die Schüsseln, trocknete sich die Hände und setzte sich erst dann an den Tisch. Der Tee war längst kalt, trotzdem trank sie einen Schluck."),
		_r("de-read-8", "Handel · Rechnungsprüfung", "Warum schweigt der Gehilfe?",
			["Er fürchtet, beschuldigt zu werden.", "Er hat nichts gehört.", "Er muss den Laden schließen.", "Der Wirt lobt ihn."], 0,
			"Die Hand in der Luft ist die Erstarrung dessen, der sich ertappt fühlt.",
			"Der Wirt rechnete dreimal auf dem Abakus, hob den Blick und sagte: »Diese Rechnung stimmt nicht.« Die Hand des Gehilfen blieb in der Luft hängen; er wagte kein Wort."),
		_q("de-idiom-6", G_IDIOM, "NOVEL", "Redewendung · Glück", "«Daumen drücken» bedeutet…",
			["jemandem Glück wünschen.", "den Daumen verletzen.", "etwas wegwerfen.", "sehr schnell laufen."], 0,
			"Daumen drücken heißt, für jemanden zu hoffen und mitzufiebern."),
		_q("de-idiom-7", G_IDIOM, "COMIC", "Redewendung · Taktlosigkeit", "«Ins Fettnäpfchen treten» bedeutet…",
			["etwas Unpassendes sagen.", "in der Küche kochen.", "im Garten ausrutschen.", "laut singen."], 0,
			"Man tritt ins Fettnäpfchen, wenn man ungewollt danebengreift."),
		_q("de-idiom-8", G_IDIOM, "COMIC", "Redewendung · Maß halten", "«Die Kirche im Dorf lassen» bedeutet…",
			["nicht übertreiben.", "in die Kirche gehen.", "ein Dorf bauen.", "laut beten."], 0,
			"Die Kirche im Dorf lassen heißt, bei der Sache zu bleiben und nicht zu übertreiben.")
	]


static func _pt_items() -> Array:
	return [
		_q("pt-mt-7", G_MT, "NOVEL", "Urbano · ligação", "Qual frase soa mais natural?",
			["Já mandei o aviso da reunião de amanhã para todo mundo.", "O aviso da reunião de amanhã já foi enviado por mim a todos.", "Eu realizei o envio do aviso da reunião de amanhã a todos.", "Em relação à reunião de amanhã, o aviso foi por mim enviado."], 0,
			"A é uma frase ativa e falada; as outras mantêm a nominalização e a passiva do inglês."),
		_q("pt-mt-8", G_MT, "COMIC", "Wuxia · estocada", "Qual frase parece um folhetim?",
			["Antes que a ponta o alcançasse, ele já recuara três passos.", "A espada dele ainda não tinha acabado quando ele recuou três passos.", "O movimento da espada não terminado, um recuo de três passos foi realizado por ele.", "A espada continuava, por isso ele foi para trás."], 0,
			"A tem o ritmo da cena; as outras descrevem o gesto como relatório."),
		_q("pt-tone-8", G_TONE, "NOVEL", "Época · almoço de família", "Qual fala combina com um mais velho falando a um mais novo?",
			["Senta aí, não fica de pé. Come alguma coisa quente.", "Proceda ao assento imediato e consuma alimento quente.", "Conforme a etiqueta, deve-se sentar e comer.", "Solicita-se que se sente, pois o prato está quente."], 0,
			"A é uma ordem carinhosa; as outras soam como aviso de repartição."),
		_r("pt-read-7", "Crônica · depois do jantar", "O trecho sugere que…",
			["ela estava pensativa e agia devagar.", "ela estava com muita sede e bebeu primeiro.", "o chá tinha acabado de ser feito.", "ela esperava alguém tirar a mesa."], 0,
			"«Só então» e «mesmo assim» mostram alguém com a cabeça em outro lugar.",
			"Ela lavou as tigelas, enxugou as mãos e só então se sentou à mesa. O chá já estava frio, mas ela bebeu um gole mesmo assim."),
		_r("pt-read-8", "Comércio · conferência de contas", "Por que o caixeiro se cala?",
			["Teme ser responsabilizado.", "Não ouviu nada.", "Precisa fechar a loja.", "O dono o está elogiando."], 0,
			"A mão suspensa no ar é o gesto de quem se sente descoberto.",
			"O dono contou três vezes no ábaco, levantou os olhos: — Esta conta não fecha. A mão do caixeiro parou no ar; ele não ousou responder."),
		_q("pt-idiom-6", G_IDIOM, "NOVEL", "Expressão · conversa vazia", "«Encher linguiça» significa…",
			["falar muito sem dizer nada.", "fazer comida.", "comer demais.", "correr rápido."], 0,
			"Encher linguiça é prolongar a fala sem conteúdo."),
		_q("pt-idiom-7", G_IDIOM, "COMIC", "Expressão · culpa", "«Pagar o pato» significa…",
			["levar a culpa.", "comprar um animal.", "nadar no lago.", "cantar alto."], 0,
			"Pagar o pato é arcar com a culpa de outro."),
		_q("pt-idiom-8", G_IDIOM, "COMIC", "Expressão · desconfiança", "«Ficar com a pulga atrás da orelha» significa…",
			["desconfiar de algo.", "ter coceira.", "ouvir mal.", "dormir cedo."], 0,
			"A pulga atrás da orelha é a pulga da dúvida.")
	]

static func _ru_items() -> Array:
	return [
		_q("ru-mt-7", G_MT, "NOVEL", "Город · звонок", "Какая фраза звучит естественнее всего?",
			["Я уже отправил всем сообщение о завтрашней встрече.", "Сообщение о завтрашней встрече уже было отправлено мной всем.", "Мною было осуществлено отправление сообщения о завтрашней встрече всем.", "Что касается завтрашней встречи, сообщение было мной отправлено."], 0,
			"А — активная разговорная фраза; остальные сохраняют английскую номинализацию и пассив."),
		_q("ru-mt-8", G_MT, "COMIC", "Уся · выпад", "Какая фраза читается как роман с продолжением?",
			["Прежде чем остриё его достало, он уже отступил на три шага.", "Его меч ещё не закончился, когда он отступил на три шага.", "Движение меча не законченное, отступление на три шага было совершено им.", "Меч продолжался, поэтому он пошёл назад."], 0,
			"А держит темп схватки; остальные разбирают движение как протокол."),
		_q("ru-tone-8", G_TONE, "NOVEL", "Историческое · семейный обед", "Какая фраза подходит старшему, говорящему младшему?",
			["Сядь, не стой. Поешь горячего.", "Незамедлительно приступите к сидению и употребите горячую пищу.", "Согласно этикету, следует сесть и принять пищу.", "Вам предписано сесть, так как блюдо горячее."], 0,
			"А — домашнее повеление; остальные звучат как объявление."),
		_r("ru-read-7", "Очерк · после ужина", "Что передаёт этот отрывок?",
			["У неё было тяжело на душе, и движения замедлились.", "Она очень хотела пить и поэтому начала с чая.", "Чай только что заварили.", "Она ждала, когда уберут со стола."], 0,
			"«Только потом» и «всё равно» показывают человека, мысли которого заняты другим.",
			"Она вымыла чашки, вытерла руки и только потом села за стол. Чай давно остыл, но она всё равно сделала глоток."),
		_r("ru-read-8", "Торговля · проверка счетов", "Почему приказчик молчит?",
			["Боится, что вину возложат на него.", "Он ничего не слышал.", "Ему надо закрыть лавку.", "Хозяин его хвалит."], 0,
			"Замершая в воздухе рука — жест того, кто чувствует, что его поймали.",
			"Хозяин трижды пересчитал на счётах, поднял глаза: — Счёт не сходится. Рука приказчика замерла в воздухе; он не посмел ответить."),
		_q("ru-idiom-6", G_IDIOM, "NOVEL", "Поговорка · по обстановке", "«Держать нос по ветру» значит…",
			["действовать по обстановке.", "нюхать воздух.", "простудиться.", "смотреть вверх."], 0,
			"Держать нос по ветру — менять поведение вслед за обстоятельствами."),
		_q("ru-idiom-7", G_IDIOM, "COMIC", "Поговорка · помеха", "«Вставлять палки в колёса» значит…",
			["мешать делу.", "чинить телегу.", "быстро ехать.", "играть в игры."], 0,
			"Палки в колёсах останавливают движение — то есть мешают."),
		_q("ru-idiom-8", G_IDIOM, "COMIC", "Поговорка · снисхождение", "«Смотреть сквозь пальцы» значит…",
			["намеренно не замечать.", "плохо видеть.", "считать на пальцах.", "мыть руки."], 0,
			"Смотреть сквозь пальцы — сознательно пропускать мимо глаз.")
	]


static func _id_items() -> Array:
	return [
		_q("id-mt-7", G_MT, "NOVEL", "Kota · telepon", "Kalimat mana yang paling wajar?",
			["Aku sudah kirim pengumuman rapat besok ke semua orang.", "Pengumuman rapat besok sudah dikirim olehku kepada semua orang.", "Aku melakukan pengiriman pengumuman rapat besok kepada semua.", "Terkait rapat besok, pengumuman telah olehku dikirim."], 0,
			"A kalimat aktif dan lisan; tiga lainnya meniru nominalisasi dan pasif bahasa Inggris."),
		_q("id-mt-8", G_MT, "COMIC", "Wuxia · tusukan", "Kalimat mana terasa seperti novel bersambung?",
			["Sebelum ujung pedangnya sampai, ia sudah mundur tiga langkah.", "Pedangnya belum selesai ketika ia mundur tiga langkah.", "Gerakan pedang belum berakhir, kemunduran tiga langkah dilakukan olehnya.", "Pedangnya masih jalan, jadi ia pergi ke belakang."], 0,
			"A punya ritme adegan; yang lain menjelaskan gerakan seperti laporan."),
		_q("id-tone-8", G_TONE, "NOVEL", "Klasik · makan keluarga", "Kalimat mana cocok untuk orang tua kepada yang lebih muda?",
			["Duduk, jangan berdiri. Makan yang hangat dulu.", "Segera lakukan duduk dan konsumsi makanan hangat.", "Sesuai tata krama, Anda harus duduk dan makan.", "Anda diminta duduk karena makanannya panas."], 0,
			"A perintah yang hangat; yang lain terdengar seperti pengumuman kantor."),
		_r("id-read-7", "Esai · seusai makan malam", "Apa yang disiratkan kutipan ini?",
			["Ada yang mengganjal di pikirannya sehingga geraknya melambat.", "Ia sangat kehausan lalu minum lebih dulu.", "Teh baru saja diseduh.", "Ia menunggu meja dibereskan."], 0,
			"«Baru kemudian» dan «tetap» menunjukkan orang yang pikirannya ke tempat lain.",
			"Ia mencuci mangkuk, mengeringkan tangan, baru kemudian duduk di meja. Teh sudah dingin, tetapi ia tetap menyesapnya."),
		_r("id-read-8", "Dagang · pemeriksaan buku", "Mengapa pelayan itu diam?",
			["Takut disalahkan.", "Ia tidak mendengar.", "Ia harus menutup toko.", "Pemilik memujinya."], 0,
			"Tangan yang terhenti di udara adalah gerak orang yang merasa ketahuan.",
			"Pemilik toko menghitung tiga kali di sempoa, lalu mengangkat kepala: “Hitungan ini tidak cocok.” Tangan pelayannya berhenti di udara; ia tak berani menjawab."),
		_q("id-idiom-6", G_IDIOM, "NOVEL", "Ungkapan · suka mencuri", "«Panjang tangan» berarti…",
			["suka mencuri.", "tangannya panjang.", "rajin menulis.", "cepat bekerja."], 0,
			"Panjang tangan dipakai untuk orang yang suka mengambil barang orang lain."),
		_q("id-idiom-7", G_IDIOM, "COMIC", "Ungkapan · bahan bicara", "«Buah bibir» berarti…",
			["bahan pembicaraan orang.", "buah untuk dimakan.", "suara merdu.", "wajah cantik."], 0,
			"Buah bibir adalah hal yang diperbincangkan banyak orang."),
		_q("id-idiom-8", G_IDIOM, "COMIC", "Ungkapan · salah orang", "«Kambing hitam» berarti…",
			["orang yang disalahkan.", "hewan ternak hitam.", "orang pemberani.", "teman dekat."], 0,
			"Kambing hitam adalah pihak yang menanggung kesalahan orang lain.")
	]


static func _th_items() -> Array:
	return [
		_q("th-mt-7", G_MT, "NOVEL", "เมือง · โทรศัพท์", "ประโยคใดเป็นธรรมชาติที่สุด?",
			["ฉันส่งประกาศเรื่องประชุมพรุ่งนี้ให้ทุกคนแล้ว", "ประกาศเรื่องประชุมพรุ่งนี้ได้ถูกส่งโดยฉันให้ทุกคนแล้ว", "ฉันได้ดำเนินการส่งประกาศเรื่องประชุมพรุ่งนี้ให้ทุกคน", "เกี่ยวกับประชุมพรุ่งนี้ ประกาศได้ถูกส่งโดยฉัน"], 0,
			"ประโยคแรกเป็นประโยคกรรตุวาจกแบบพูดจริง ส่วนที่เหลือเลียนโครงสร้างนามวลีและกรรมวาจกของอังกฤษ"),
		_q("th-mt-8", G_MT, "COMIC", "กำลังภายใน · การแทง", "ประโยคใดอ่านเหมือนนิยายตอนต่อ?",
			["ก่อนปลายกระบี่จะถึงตัว เขาถอยไปสามก้าวแล้ว", "กระบี่ของเขายังไม่จบเมื่อเขาถอยสามก้าว", "การเคลื่อนของกระบี่ที่ยังไม่สิ้นสุด การถอยสามก้าวได้ถูกกระทำโดยเขา", "กระบี่ยังดำเนินอยู่ เขาจึงถอยไปข้างหลัง"], 0,
			"ประโยคแรกมีจังหวะของฉากต่อสู้ ที่เหลืออธิบายท่าทางเหมือนรายงาน"),
		_q("th-tone-8", G_TONE, "NOVEL", "ย้อนยุค · งานเลี้ยงครอบครัว", "ประโยคใดเหมาะกับผู้ใหญ่พูดกับผู้น้อย?",
			["นั่งสิ อย่ายืน กินของร้อน ๆ ก่อน", "กรุณาดำเนินการนั่งทันทีและบริโภคอาหารที่ร้อน", "ตามมารยาท ท่านควรนั่งและรับประทาน", "ท่านถูกขอให้นั่งเพราะอาหารร้อน"], 0,
			"ประโยคแรกเป็นคำสั่งอย่างเอ็นดู ที่เหลือฟังเหมือนประกาศราชการ"),
		_r("th-read-7", "ความเรียง · หลังมื้อเย็น", "ข้อความนี้สื่ออะไร?",
			["เธอมีเรื่องในใจ จึงเคลื่อนไหวช้าลง", "เธอกระหายน้ำมากจึงดื่มก่อน", "ชาเพิ่งชงเสร็จ", "เธอรอให้ใครมาเก็บโต๊ะ"], 0,
			"«จึงจะ» กับ «ก็ยัง» บอกว่าความคิดของเธออยู่ที่อื่น",
			"เธอล้างชาม เช็ดมือ แล้วจึงนั่งลงที่โต๊ะ น้ำชาเย็นไปนานแล้ว แต่เธอก็ยังยกขึ้นจิบหนึ่งอึก"),
		_r("th-read-8", "การค้า · ตรวจบัญชี", "ทำไมเด็กในร้านจึงไม่กล้าพูด?",
			["กลัวถูกกล่าวโทษ", "เขาไม่ได้ยิน", "เขาต้องไปปิดร้าน", "เจ้าของร้านกำลังชมเขา"], 0,
			"มือที่ค้างอยู่กลางอากาศคือท่าทางของคนที่รู้ตัวว่าถูกจับได้",
			"เจ้าของร้านคิดลูกคิดสามรอบแล้วเงยหน้า “บัญชีนี้ไม่ลงตัว” มือของเด็กในร้านค้างอยู่กลางอากาศ ไม่กล้าตอบ"),
		_q("th-idiom-6", G_IDIOM, "NOVEL", "สำนวน · พูดไม่เกรงใจ", "«ปากดี» หมายถึง…",
			["พูดจาต่อปากต่อคำไม่เกรงใจ", "พูดเพราะ", "ปากสวย", "กินเก่ง"], 0,
			"ปากดีใช้กับคนที่ชอบเถียงหรือพูดเกินหน้าเกินตา"),
		_q("th-idiom-7", G_IDIOM, "COMIC", "สำนวน · ฉวยโอกาส", "«ชุบมือเปิบ» หมายถึง…",
			["ฉวยประโยชน์จากงานของคนอื่น", "ล้างมือ", "ทำอาหาร", "เก็บเงิน"], 0,
			"ชุบมือเปิบคือเอามือที่คนอื่นทำมาหากินอยู่แล้วมาเก็บกินฟรี"),
		_q("th-idiom-8", G_IDIOM, "COMIC", "สำนวน · โอกาส", "«น้ำขึ้นให้รีบตัก» หมายถึง…",
			["รีบคว้าโอกาส", "ตักน้ำ", "ว่ายน้ำ", "รอฝนตก"], 0,
			"น้ำขึ้นคือช่วงที่ทำอะไรได้ง่าย จึงต้องรีบทำก่อนจะสาย")
	]

