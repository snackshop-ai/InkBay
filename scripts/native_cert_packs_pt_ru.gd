extends RefCounted

# Gói ngữ liệu NATIVE — Bồ Đào Nha (pt) và Nga (ru).
# Mỗi ngôn ngữ: 8 tình huống Nhóm A, 5 tình huống Nhóm B, 10 hồ sơ Nhóm C
# (5 NOVEL + 5 COMIC). 100% văn bản; không audio, không phát INK.

const B := preload("res://scripts/native_cert_pack_builder.gd")


static func build() -> Dictionary:
	return {
		"pt": _pt(),
		"ru": _ru(),
	}


static func _pt() -> Dictionary:
	var prompts := B.prompts(
		"Qual frase está correta e natural em português publicado?",
		"Qual frase contém um erro de gramática ou de ortografia?",
		"Qual fala respeita o tom, a expressão e o tratamento da cena?",
		"Qual fala quebra o tom, a expressão ou o sistema de tratamento?",
		"Avalie este trecho com a rubrica estruturada de 3 critérios.",
		"Rascunho do editor, não conferido por completo com o original: ",
		"O rascunho merece apenas crédito parcial no critério sinalizado; os demais critérios continuam atendendo à rubrica.",
		[
			B.rubric("grammar", "Gramática e vocabulário nativo", "Quão exatas são a gramática, a ortografia e o vocabulário?", ["Erros que mudam o sentido", "Apenas deslizes menores", "Correto e nativo"]),
			B.rubric("natural", "Voz e diálogo naturais", "Quão natural soa a prosa ou o diálogo do quadrinho?", ["Rígido ou com cara de máquina", "Legível, mas irregular", "Natural e idiomático"]),
			B.rubric("context", "Adequação ao contexto", "Quão bem o trecho se encaixa na cena e no gênero?", ["Registro ou cena errados", "Encaixa em parte", "Encaixa na cena e no gênero"]),
		]
	)
	return {
		"prompts": prompts,
		"core": [
			B.core("mt", "Marca de tradução automática", "machine_translation", "Romance · a carta sobre a mesa", "Ela leu a carta duas vezes antes de responder.", "A carta foi lida duas vezes por ela antes da sua resposta.", "Ela realizou uma leitura da carta em duas ocasiões antes de dar uma resposta.", "Antes do momento de responder, duas leituras da carta foram concluídas por ela.", "A é uma oração ativa e direta; B–D empilham passiva e nominalização, a marca típica da tradução automática que um editor nativo precisa recusar."),
			B.core("layer", "Camada de idioma declarada", "language_layer", "Um capítulo declarado em português, com o aplicativo em vietnamita", "O mercado fecha quando a última lâmpada se apaga.", "Khu chợ đóng cửa khi ngọn đèn cuối cùng tắt.", "最后一盏灯熄灭时，市场就关门了。", "O mercado fecha quando ngọn đèn cuối cùng tắt.", "A revisão usa o idioma declarado do manuscrito (português), nunca o appLanguage; uma tradução de interface ou uma linha misturada não substitui o texto."),
			B.core("spell", "Ortografia e acentos", "", "Romance · uma rua depois da chuva", "O asfalto brilhava sob os postes.", "O asfalto brilhava sob os poste.", "O asfalto brilhava sob os pôstes.", "O asfalto brilhava sob os postes's.", "«Postes» é o plural correto; B perde o plural, C acentua errado e D traz um apóstrofo que não existe em português."),
			B.core("agree", "Concordância", "", "Quadrinho · o porto ao amanhecer", "Cada um dos barcos tem um nome pintado na proa.", "Cada um dos barcos têm um nome pintado na proa.", "Cada um dos barcos tem nome pintado na proa.", "Cada um dos barcos tem um nome pintado nas proas.", "«Cada um de…» pede verbo no singular e um referente coerente; B–D quebram a concordância ou o artigo."),
			B.core("tense", "Tempos e aspecto", "", "Romance · uma lembrança da costa", "Quando chegamos, a balsa já tinha partido.", "Quando chegamos, a balsa já partiu.", "Quando chegamos, a balsa já parte.", "Quando chegamos, a balsa já estava partir.", "O mais-que-perfeito marca a ação anterior; B–D misturam tempos ou usam uma forma impossível."),
			B.core("punc", "Pontuação do diálogo", "", "Quadrinho · duas linhas de diálogo", "— Espera — disse ela. A porta está aberta.", "— Espera, disse ela. A porta está aberta.", "«Espera» disse ela. «A porta está aberta».", "— Espera — disse ela — a porta está aberta", "O diálogo em português usa travessão, a fala seguinte começa com maiúscula e a fala não termina sem ponto."),
			B.core("order", "Estrutura e impessoais", "", "Romance · um reencontro no portão", "Faz dois anos que ele saiu da cidade.", "Fazem dois anos que ele saiu da cidade.", "Faz dois anos que ele saiu fora da cidade.", "Faz dois ano que ele saiu da cidade.", "«Fazer» indicando tempo decorrido fica no singular; B–D erram a concordância ou a forma."),
			B.core("connector", "Conectores", "", "Romance · uma reconciliação calma", "Ela ficou, embora o quarto tivesse esfriado.", "Ela ficou, embora o quarto tinha esfriado.", "Ela ficou, apesar que o quarto tivesse esfriado.", "Ela ficou, porém que o quarto tivesse esfriado.", "«Embora» pede subjuntivo e «apesar de que» exige a preposição; B–D quebram a regência ou o modo."),
		],
		"nuance": [
			B.core("honorific", "Sistema de tratamento", "native_bypass", "Quadrinho · uma jovem atende um cliente idoso", "A senhora gostaria que eu levasse isso até o carro?", "Ei, você quer isso no carro ou o quê?", "Saia da frente, senhora, estou ocupada.", "Me dá a bolsa, mulher.", "«A senhora» e o pedido cortês mantêm o respeito; as outras falas o destroem e invalidam a prova de língua nativa."),
			B.core("idiom", "Expressão fixa", "", "Romance · um detetive recusa um atalho", "Ele não ia fazer vista grossa, não neste caso.", "Ele não ia fazer a vista grossa deste caso.", "Ele não ia fazer uma vista de grosso no caso.", "Ele não ia engordar a vista deste caso.", "«Fazer vista grossa» é expressão fixa; trocar as peças destrói o sentido."),
			B.core("irony", "Tom e ironia", "", "Romance · um jantar tenso", "— Maravilhoso — disse ela, e pousou o prato um pouco forte demais.", "— Maravilhoso — disse ela, e pousou o prato com suavidade.", "— É uma notícia maravilhosa — anunciou ela com alegria sincera.", "— Maravilhoso — disse ela, e pediu o sal.", "A palavra seca e o gesto brusco sustentam a ironia; B–D a achatam ou a contradizem."),
			B.core("register", "Registro", "", "Quadrinho · um policial interroga uma testemunha", "O senhor poderia me dizer onde estava ontem à noite?", "Onde você estava ontem à noite, hein?", "Me diz onde você estava ontem à noite.", "Onde o senhor estava ontem à noite?", "Uma testemunha desconhecida exige «o senhor» e uma fórmula educada; B e C são informais demais e D quebra a sintaxe."),
			B.core("pronoun", "Pronome e ponto de vista", "", "Romance · um narrador fala da mãe", "Minha mãe nunca aprendeu a dirigir; ela ia a todos os lugares a pé.", "Minha mãe nunca aprendeu a dirigir; ele ia a todos os lugares a pé.", "Minha mãe nunca aprendeu a dirigir; isso ia a todos os lugares a pé.", "Minha mãe nunca aprendeu a dirigir; eles iam a todos os lugares a pé.", "O pronome precisa concordar com «minha mãe» e sustentar a voz do narrador."),
		],
		"dossiers": [
			B.dossier("n1", "NOVEL", "Chuva na estação", "O trem estava atrasado outra vez. Ela esperava sob o toldo, contando as gotas que escorriam pela calha, e dizia a si mesma que não esperava ninguém.", "Texto original conferido linha por linha: três orações, sem erros, ritmo uniforme.", "Sintaxe correta, prosa natural e boa adequação à cena da estação; os três critérios são cumpridos.", "trocar «toldo» por «telhado»", [1, 2, 2]),
			B.dossier("n2", "NOVEL", "A cozinha à meia-noite", "Ele abriu a geladeira, fechou-a de novo e sentou-se sem acender a luz. O relógio sobre o fogão marcava duas e dez.", "Duas orações, passado constante, sem erro.", "Tempo constante, ritmo natural e boa adequação a uma noite de insônia.", "usar «senta-se» no meio de um parágrafo no passado", [1, 2, 2]),
			B.dossier("n3", "NOVEL", "Uma carta da costa", "A carta cheirava de leve a sal. Ela a leu uma vez, dobrou-a com cuidado e guardou-a na gaveta junto das outras.", "Texto original; vocabulário preciso, sem erro.", "Gramática exata, voz natural e bom encaixe com as cartas guardadas.", "trocar «cheirava» por «fazia cheiro»", [2, 1, 2]),
			B.dossier("n4", "NOVEL", "A livraria antiga", "A poeira flutuava na luz da vitrine. Ninguém comprou nada a manhã inteira, e o dono não parecia ter pressa de mudar isso.", "Texto original; orações compostas corretas, voz seca e leve.", "Orações corretas, tom natural e boa adequação à livraria vazia.", "acrescentar «de jeito nenhum» e pesar a frase", [2, 2, 1]),
			B.dossier("n5", "NOVEL", "Neve sobre o porto", "O porto fechou antes do meio-dia. Ao anoitecer, a vila tinha perdido a estrada, a luz e também a paciência.", "Texto original; a série «perdido… perdido… perdido» é intencional.", "Série paralela correta, ritmo crescente e boa adequação à vila isolada.", "retirar um dos «perdido» e quebrar a série", [2, 2, 1]),
			B.dossier("c1", "COMIC", "O duelo", "— Puxa a arma primeiro.\n— Não. Eu só movo a mão.", "Texto original; travessões de diálogo, fala curta.", "Fala natural, pontuação correta e encaixe com o duelo.", "trocar «Eu só movo a mão.» por «Eu estou somente realizando o movimento da minha mão.»", [2, 1, 2]),
			B.dossier("c2", "COMIC", "Perseguição nos telhados", "— Pula!\n— Eu não consigo passar!\n— Você não tem escolha!", "Texto original; três tempos de diálogo, sem erro.", "Frases curtas aceleram o ritmo, naturais e adequadas à perseguição.", "trocar «Eu não consigo passar!» por «Eu não disponho da capacidade de atravessar!»", [2, 1, 2]),
			B.dossier("c3", "COMIC", "A confissão", "— Eu menti para você.\n— Sobre o quê?\n— Sobre tudo o que importa.", "Texto original; três réplicas, tom grave.", "Gramática correta, fala natural e encaixe com o clímax da confissão.", "trocar «Sobre tudo o que importa.» por «A respeito da totalidade dos assuntos relevantes.»", [2, 2, 1]),
			B.dossier("c4", "COMIC", "A banca do mercado", "— Quanto custa o vermelho?\n— Para você? Metade.\n— Não me subestime. Eu pago o preço inteiro.", "Texto original; voz de mercado, diálogo correto.", "Natural, com o tom certo de pechincha e boa adequação ao mercado.", "trocar «Não me subestime.» por «Solicito que não me subvalorize.»", [2, 1, 2]),
			B.dossier("c5", "COMIC", "O último quadrinho", "— Então acabou?\n— Acabou.\n— … Então nos vemos do outro lado.", "Texto original; reticências e ritmo curto intencionais.", "Ritmo curto, pontuação correta e encaixe com o fim da história.", "retirar as reticências e alongar a última fala", [2, 2, 1]),
		],
	}

static func _ru() -> Dictionary:
	var prompts := B.prompts(
		"Какое предложение грамматически верно и естественно для опубликованной русской прозы?",
		"В каком предложении есть грамматическая или орфографическая ошибка?",
		"Какая реплика соблюдает тон, идиому и обращение этой сцены?",
		"Какая реплика ломает тон, идиому или систему обращения?",
		"Оцените этот фрагмент по структурированной рубрике из 3 критериев.",
		"Черновик редактора, не сверенный полностью с оригиналом: ",
		"Черновик заслуживает лишь частичного балла по отмеченному критерию; остальные критерии по-прежнему соответствуют рубрике.",
		[
			B.rubric("grammar", "Грамматика и родная лексика", "Насколько точны грамматика, орфография и лексика?", ["Ошибки, меняющие смысл", "Только мелкие огрехи", "Точно и по-русски"]),
			B.rubric("natural", "Естественность речи и диалога", "Насколько естественно звучит проза или диалог комикса?", ["Жёстко или машинно", "Читается, но неровно", "Естественно и идиоматично"]),
			B.rubric("context", "Соответствие контексту", "Насколько фрагмент подходит к сцене и жанру?", ["Неверный регистр или сцена", "Подходит частично", "Подходит к сцене и жанру"]),
		]
	)
	return {
		"prompts": prompts,
		"core": [
			B.core("mt", "След машинного перевода", "machine_translation", "Роман · письмо на кухонном столе", "Она прочитала письмо дважды, прежде чем ответить.", "Письмо было прочитано ею дважды до её ответа.", "Ею было осуществлено чтение письма в двух случаях перед дачей ответа.", "До момента ответа два чтения письма были завершены ею.", "A — простой активный оборот; B–D нагромождают пассив и отглагольные существительные, типичный след машинного перевода, который native-редактор обязан отклонить."),
			B.core("layer", "Объявленный языковой слой", "language_layer", "Глава объявлена русской, а приложение переключено на вьетнамский", "Рынок закрывается, когда гаснет последняя лампа.", "Khu chợ đóng cửa khi ngọn đèn cuối cùng tắt.", "最后一盏灯熄灭时，市场就关门了。", "Рынок закрывается, когда ngọn đèn cuối cùng tắt.", "Проверка идёт по объявленному языку рукописи (русскому), а не по appLanguage; перевод интерфейса или смешанная строка не заменяют текст."),
			B.core("spell", "Орфография", "", "Роман · улица после дождя", "Асфальт блестел под фонарями.", "Асфальт блистел под фонарями.", "Асвальт блестел под фонарями.", "Асфальт блестел под фонарям.", "Верно «блестел» и «асфальт»; B и C искажают корень, D ставит неверное окончание."),
			B.core("agree", "Согласование", "", "Комикс · порт на рассвете", "Каждая из лодок носит имя, нарисованное на носу.", "Каждая из лодок носят имя, нарисованное на носу.", "Каждая из лодок носит имя, нарисованное на их носу.", "Каждая из лодок носит имя, нарисованная на носу.", "«Каждая из…» требует единственного числа и согласованного причастия; B–D нарушают согласование."),
			B.core("tense", "Время и вид", "", "Роман · воспоминание о побережье", "Когда мы приехали, паром уже ушёл.", "Когда мы приехали, паром уже уйдёт.", "Когда мы приехали, паром уже уходить.", "Когда мы приехали, паром уже был уйти.", "Предпрошедшее время отмечает более раннее действие; B–D смешивают времена или дают невозможную форму."),
			B.core("punc", "Пунктуация диалога", "", "Комикс · две строки диалога", "— Подожди, — сказала она. — Дверь открыта.", "«Подожди», — сказала она. «Дверь открыта».", "— Подожди — сказала она — дверь открыта", "— Подожди, сказала она. — дверь открыта.", "В русском диалоге ставится тире, ремарка отделяется запятой и тире, новое предложение начинается с заглавной буквы."),
			B.core("order", "Порядок и структура", "", "Роман · ссора в коридоре", "Только после того как дверь закрылась, он понял, что она имела в виду.", "Только после того как дверь закрылась, он понял, что имела в виду она.", "Только после дверь закрылась, он понял, что она имела в виду.", "Только после того как закрылась дверь, он понял, что она имела в виду бы.", "Придаточное с «после того как» и косвенный вопрос требуют твёрдого порядка слов; B–D его ломают."),
			B.core("connector", "Союзы и связки", "", "Роман · тихое примирение", "Она осталась, хотя комната уже остыла.", "Она осталась, хотя комната уже остыла бы.", "Она осталась, несмотря что комната уже остыла.", "Она осталась, хотя комната уже была остыть.", "«Хотя» вводит уступительное придаточное без частицы «бы», а «несмотря на то что» требует полной связки; B–D ошибочны."),
		],
		"nuance": [
			B.core("honorific", "Система обращения", "native_bypass", "Комикс · молодая служащая обслуживает пожилого клиента", "Разрешите мне отнести это к вашей машине, сударыня?", "Эй, тебе это в машину или как?", "Отойдите, женщина, я занята.", "Дай сумку, баба.", "Обращение на «вы» и титул «сударыня» сохраняют уважение; остальные реплики его разрушают и тем самым лишают доказательства владения родным языком."),
			B.core("idiom", "Устойчивый оборот", "", "Роман · следователь отказывается от короткого пути", "Он не собирался спускать дело на тормозах, только не в этот раз.", "Он не собирался спускать тормоза на дело в этот раз.", "Он не собирался спускать дело на тормоз.", "Он не собирался тормозить спуск дела.", "«Спускать дело на тормозах» — устойчивый оборот; замена частей уничтожает смысл."),
			B.core("irony", "Тон и ирония", "", "Роман · напряжённый ужин", "— Прекрасно, — сказала она и поставила тарелку чуть слишком резко.", "— Прекрасно, — сказала она и мягко поставила тарелку.", "— Это прекрасная новость, — объявила она с искренней радостью.", "— Прекрасно, — сказала она и попросила соль.", "Сухое слово и резкое движение держат иронию; B–D её сглаживают или противоречат ей."),
			B.core("register", "Регистр", "", "Комикс · полицейский допрашивает свидетеля", "Не могли бы вы сказать, где вы были вчера вечером?", "Где ты был вчера вечером, а?", "Скажи мне, где ты был вчера вечером.", "Где вы вчера вечером были?", "Незнакомому свидетелю нужны «вы» и вежливая формула; B и C слишком фамильярны, D ломает порядок слов."),
			B.core("pronoun", "Местоимение и точка зрения", "", "Роман · рассказчик говорит о матери", "Моя мать так и не научилась водить; она везде ходила пешком.", "Моя мать так и не научилась водить; он везде ходил пешком.", "Моя мать так и не научилась водить; оно везде ходило пешком.", "Моя мать так и не научилась водить; они везде ходили пешком.", "Местоимение должно согласоваться с «моя мать» и держать голос рассказчика."),
		],
		"dossiers": [
			B.dossier("n1", "NOVEL", "Дождь на вокзале", "Поезд снова опаздывал. Она стояла под навесом, считая капли, сбегавшие по желобу, и говорила себе, что никого не ждёт.", "Оригинал вычитан построчно: три предложения, ошибок нет, ровный ритм.", "Синтаксис верен, проза естественна и хорошо подходит к вокзальной сцене; все три критерия выполнены.", "заменить «навес» на «крышу»", [1, 2, 2]),
			B.dossier("n2", "NOVEL", "Кухня в полночь", "Он открыл холодильник, снова закрыл его и сел, не включая свет. Часы над плитой показывали десять минут третьего.", "Два предложения, ровное прошедшее время, ошибок нет.", "Время выдержано, ритм естественен и хорошо подходит к бессонной ночи.", "поставить «садится» посреди абзаца в прошедшем времени", [1, 2, 2]),
			B.dossier("n3", "NOVEL", "Письмо с побережья", "От письма слабо пахло солью. Она прочитала его один раз, аккуратно сложила и убрала в ящик к остальным.", "Оригинал; точная лексика, ошибок нет.", "Грамматика точна, голос естественен, фрагмент подходит к хранимым письмам.", "заменить «пахло» на «делало запах»", [2, 1, 2]),
			B.dossier("n4", "NOVEL", "Старая книжная лавка", "Пыль висела в свете витрины. За всё утро никто ничего не купил, и хозяин, казалось, не спешил это менять.", "Оригинал; сложные предложения верны, голос сухой и негромкий.", "Предложения верны, тон естественен и хорошо подходит к пустой лавке.", "добавить «совершенно» и утяжелить фразу", [2, 2, 1]),
			B.dossier("n5", "NOVEL", "Снег над портом", "Порт закрыли ещё до полудня. К вечеру деревня потеряла дорогу, свет и терпение.", "Оригинал; ряд «потеряла… потеряла… потеряла» намеренный.", "Параллельный ряд верен, ритм нарастает и хорошо подходит к отрезанной деревне.", "убрать одно «потеряла» и сломать ряд", [2, 2, 1]),
			B.dossier("c1", "COMIC", "Дуэль", "— Сначала достань оружие.\n— Нет. Я только двигаю рукой.", "Оригинал; тире в диалоге, краткая речь.", "Речь естественна, пунктуация верна и подходит к дуэли.", "заменить «Я только двигаю рукой.» на «Мною осуществляется исключительно движение рукой.»", [2, 1, 2]),
			B.dossier("c2", "COMIC", "Погоня по крышам", "— Прыгай!\n— Я не могу перебраться!\n— У тебя нет выбора!", "Оригинал; три реплики, ошибок нет.", "Короткие фразы ускоряют ритм, естественны и подходят к погоне.", "заменить «Я не могу перебраться!» на «У меня отсутствует возможность совершить перемещение!»", [2, 1, 2]),
			B.dossier("c3", "COMIC", "Признание", "— Я тебе соврал.\n— В чём?\n— Во всём, что важно.", "Оригинал; три реплики, серьёзный тон.", "Грамматика верна, речь естественна и подходит к кульминации признания.", "заменить «Во всём, что важно.» на «Касательно совокупности значимых обстоятельств.»", [2, 2, 1]),
			B.dossier("c4", "COMIC", "Рыночный лоток", "— Сколько стоит красное?\n— Для тебя? Половина.\n— Не недооценивай меня. Я плачу полную цену.", "Оригинал; рыночная речь, диалог верен.", "Естественно, с верным тоном торга и хорошим соответствием рынку.", "заменить «Не недооценивай меня.» на «Прошу вас не подвергать меня недооценке.»", [2, 1, 2]),
			B.dossier("c5", "COMIC", "Последний кадр", "— Значит, всё?\n— Всё.\n— … Тогда встретимся на той стороне.", "Оригинал; многоточие и короткий ритм намеренные.", "Короткий ритм, верная пунктуация и соответствие финалу истории.", "убрать многоточие и удлинить последнюю реплику", [2, 2, 1]),
		],
	}