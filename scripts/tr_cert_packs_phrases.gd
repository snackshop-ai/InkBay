extends RefCounted

# Bo cau nhan dinh theo TRUC RUBRIC, viet bang chinh ngon ngu DICH cua bai thi.
# Moi truc co 2 bien the de hai cau sinh tu cung mot ngu lieu khong trung chu.
# Cau hoi: "Doan/khung nay kiem tra tieu chi bien tap nao?" - dung mot dap an
# dung theo truc da gan cho ngu lieu, ba phuong an con lai la ba truc khac.

const PACKS := {
	"en": {
		"prompt_a": "Which editorial criterion does this excerpt test? Choose the statement that names it.",
		"prompt_b": "Which of these rules decides the quality of this excerpt?",
		"novel": {
			"fidelity": [
				"The translation keeps every detail of the source: nothing added, nothing dropped.",
				"The translation keeps the source meaning exact, sentence by sentence."
			],
			"tone": [
				"The translation keeps the narrative voice and the emotional register of the source.",
				"The translation preserves the mood and the rhythm of the telling."
			],
			"address": [
				"The translation keeps the forms of address and the relationship between the speakers.",
				"The translation respects how each character addresses the other."
			],
			"names": [
				"The translation keeps proper names consistent and correctly rendered.",
				"The translation handles names, places and titles without drifting."
			]
		},
		"comic": {
			"colloquial": [
				"The dialogue sounds like natural spoken language, not written prose.",
				"The speech keeps everyday phrasing that fits the characters."
			],
			"brevity": [
				"Every line fits the speech bubble and reads at a glance.",
				"The text fits the panel without crowding the art."
			],
			"expression": [
				"The words match the character's expression and body language in the panel.",
				"The line carries the emotion the drawing shows."
			],
			"panel": [
				"The panel uses lettering only: no audio, no voice file.",
				"The panel stays readable as pure text, with no audio track."
			]
		}
	},
	"vi": {
		"prompt_a": "Đoạn này kiểm tra tiêu chí biên tập nào? Chọn câu nêu đúng tiêu chí đó.",
		"prompt_b": "Quy tắc nào dưới đây quyết định chất lượng của đoạn này?",
		"novel": {
			"fidelity": [
				"Bản dịch giữ đủ mọi chi tiết của bản gốc: không thêm, không bỏ.",
				"Bản dịch giữ đúng nghĩa câu nguồn, sát từng câu."
			],
			"tone": [
				"Bản dịch giữ đúng giọng kể và sắc thái cảm xúc của nguyên tác.",
				"Bản dịch giữ được không khí và nhịp kể của bản gốc."
			],
			"address": [
				"Bản dịch giữ đúng cách xưng hô và quan hệ giữa các nhân vật.",
				"Bản dịch tôn trọng cách từng nhân vật gọi nhân vật kia."
			],
			"names": [
				"Bản dịch giữ tên riêng nhất quán và phiên đúng chuẩn.",
				"Bản dịch xử lý tên người, tên đất và chức danh không lệch."
			]
		},
		"comic": {
			"colloquial": [
				"Lời thoại phải nghe như khẩu ngữ đời thường, không như văn viết.",
				"Câu nói giữ cách nói thường ngày đúng với nhân vật."
			],
			"brevity": [
				"Mỗi dòng vừa khung thoại và đọc được ngay trong một liếc mắt.",
				"Chữ vừa khung truyện, không lấn vào hình vẽ."
			],
			"expression": [
				"Lời thoại khớp biểu cảm và dáng điệu nhân vật trong khung.",
				"Câu chữ phải mang đúng cảm xúc mà hình vẽ thể hiện."
			],
			"panel": [
				"Khung truyện chỉ dùng chữ: không audio, không tệp giọng nói.",
				"Khung truyện đọc được như văn bản thuần, không kèm âm thanh."
			]
		}
	},
	"zh": {
		"prompt_a": "这段文字考查哪一条编辑标准？请选出说出该标准的句子。",
		"prompt_b": "下列哪一条规则决定这段文字的质量？",
		"novel": {
			"fidelity": [
				"译文保留原文的全部细节：不加，也不删。",
				"译文逐句忠实于原文意思。"
			],
			"tone": [
				"译文保留原文的叙述声音与情感色调。",
				"译文保留原文的氛围与叙述节奏。"
			],
			"address": [
				"译文保留称谓方式与人物之间的关系。",
				"译文尊重每个人物互相称呼的方式。"
			],
			"names": [
				"译文保持专有名词一致且译写正确。",
				"译文处理人名、地名与头衔不偏移。"
			]
		},
		"comic": {
			"colloquial": [
				"对白应像日常口语，而不是书面语。",
				"说话方式要符合人物的日常口吻。"
			],
			"brevity": [
				"每句都要装得进对话框，一眼能读完。",
				"文字要贴合画面，不挤占插画。"
			],
			"expression": [
				"台词要与画面中人物的表情和动作一致。",
				"文字要传达画面所表现的情绪。"
			],
			"panel": [
				"画格只用文字排版：不加音频、不加语音文件。",
				"画格以纯文字呈现，不带任何音轨。"
			]
		}
	},
	"ja": {
		"prompt_a": "この抜粋が問うている編集基準はどれですか。その基準を述べた文を選んでください。",
		"prompt_b": "次のうち、この抜粋の品質を決める規則はどれですか。",
		"novel": {
			"fidelity": [
				"訳文は原文の細部をすべて保つ：足さず、落とさない。",
				"訳文は一文ずつ原文の意味に忠実である。"
			],
			"tone": [
				"訳文は原文の語り口と情感の調子を保つ。",
				"訳文は原文の雰囲気と語りのリズムを保つ。"
			],
			"address": [
				"訳文は呼称と人物どうしの関係を保つ。",
				"訳文は人物が互いをどう呼ぶかを尊重する。"
			],
			"names": [
				"訳文は固有名詞を一貫させ、正しく表記する。",
				"訳文は人名・地名・肩書きをぶれさせない。"
			]
		},
		"comic": {
			"colloquial": [
				"台詞は書き言葉ではなく、自然な話し言葉に聞こえること。",
				"人物に合った日常的な言い回しを保つこと。"
			],
			"brevity": [
				"各行が吹き出しに収まり、一目で読めること。",
				"文字がコマに収まり、絵を圧迫しないこと。"
			],
			"expression": [
				"台詞がコマの表情としぐさに合っていること。",
				"文が絵の示す感情を運んでいること。"
			],
			"panel": [
				"コマは文字だけで構成する：音声も音声ファイルもなし。",
				"コマは音声なしの純粋な文字として読めること。"
			]
		}
	},
	"ko": {
		"prompt_a": "이 지문이 묻는 편집 기준은 무엇입니까? 그 기준을 말한 문장을 고르세요.",
		"prompt_b": "다음 중 이 지문의 품질을 결정하는 규칙은 무엇입니까?",
		"novel": {
			"fidelity": [
				"번역문은 원문의 세부를 모두 지킨다: 더하지도, 빼지도 않는다.",
				"번역문은 문장마다 원문의 뜻에 충실하다."
			],
			"tone": [
				"번역문은 원문의 서술 목소리와 정서적 어조를 지킨다.",
				"번역문은 원문의 분위기와 이야기 리듬을 살린다."
			],
			"address": [
				"번역문은 호칭과 인물 사이의 관계를 지킨다.",
				"번역문은 인물이 서로를 부르는 방식을 존중한다."
			],
			"names": [
				"번역문은 고유명사를 일관되게, 바르게 표기한다.",
				"번역문은 인명, 지명, 직함을 흔들림 없이 처리한다."
			]
		},
		"comic": {
			"colloquial": [
				"대사는 문어가 아니라 자연스러운 입말로 들려야 한다.",
				"인물에 맞는 일상적인 말투를 유지해야 한다."
			],
			"brevity": [
				"모든 대사가 말풍선에 들어가고 한눈에 읽혀야 한다.",
				"글자가 칸에 들어가 그림을 밀어내지 않아야 한다."
			],
			"expression": [
				"대사가 칸 속 인물의 표정과 몸짓에 맞아야 한다.",
				"문장이 그림이 보여 주는 감정을 담아야 한다."
			],
			"panel": [
				"칸은 글자만 쓴다: 오디오도, 음성 파일도 없다.",
				"칸은 음성 없이 순수한 텍스트로 읽혀야 한다."
			]
		}
	},
	"es": {
		"prompt_a": "¿Qué criterio editorial pone a prueba este fragmento? Elige la frase que lo nombra.",
		"prompt_b": "¿Cuál de estas reglas decide la calidad de este fragmento?",
		"novel": {
			"fidelity": [
				"La traducción conserva todos los detalles del original: no añade ni omite nada.",
				"La traducción mantiene el significado del original frase por frase."
			],
			"tone": [
				"La traducción conserva la voz narrativa y el registro emocional del original.",
				"La traducción respeta el ambiente y el ritmo del relato."
			],
			"address": [
				"La traducción conserva los tratamientos y la relación entre los personajes.",
				"La traducción respeta cómo se llaman los personajes entre sí."
			],
			"names": [
				"La traducción mantiene los nombres propios coherentes y bien escritos.",
				"La traducción trata nombres, lugares y títulos sin desviarse."
			]
		},
		"comic": {
			"colloquial": [
				"El diálogo debe sonar a habla natural, no a prosa escrita.",
				"El habla conserva expresiones cotidianas propias de los personajes."
			],
			"brevity": [
				"Cada línea cabe en el bocadillo y se lee de un vistazo.",
				"El texto cabe en la viñeta sin invadir el dibujo."
			],
			"expression": [
				"Las palabras coinciden con la expresión y el gesto del personaje.",
				"La línea transmite la emoción que muestra el dibujo."
			],
			"panel": [
				"La viñeta usa solo texto: sin audio ni archivo de voz.",
				"La viñeta se lee como texto puro, sin pista de audio."
			]
		}
	},
	"fr": {
		"prompt_a": "Quel critère éditorial cet extrait met-il à l'épreuve ? Choisissez la phrase qui le nomme.",
		"prompt_b": "Laquelle de ces règles décide de la qualité de cet extrait ?",
		"novel": {
			"fidelity": [
				"La traduction conserve chaque détail de l'original : rien n'est ajouté ni retiré.",
				"La traduction respecte le sens de l'original, phrase par phrase."
			],
			"tone": [
				"La traduction conserve la voix narrative et le registre émotionnel de l'original.",
				"La traduction préserve l'ambiance et le rythme du récit."
			],
			"address": [
				"La traduction conserve les formes d'adresse et la relation entre les personnages.",
				"La traduction respecte la manière dont chaque personnage s'adresse à l'autre."
			],
			"names": [
				"La traduction garde les noms propres cohérents et correctement rendus.",
				"La traduction traite noms, lieux et titres sans dérive."
			]
		},
		"comic": {
			"colloquial": [
				"Le dialogue doit sonner comme une parole naturelle, pas comme de la prose.",
				"Le parler garde des tournures du quotidien adaptées aux personnages."
			],
			"brevity": [
				"Chaque réplique tient dans la bulle et se lit d'un coup d'œil.",
				"Le texte tient dans la case sans écraser le dessin."
			],
			"expression": [
				"Les mots correspondent à l'expression et à l'attitude du personnage.",
				"La réplique porte l'émotion que montre le dessin."
			],
			"panel": [
				"La case n'utilise que du texte : ni audio, ni fichier vocal.",
				"La case se lit comme du texte pur, sans piste audio."
			]
		}
	},
	"de": {
		"prompt_a": "Welches redaktionelle Kriterium prüft dieser Auszug? Wähle den Satz, der es benennt.",
		"prompt_b": "Welche dieser Regeln entscheidet über die Qualität dieses Auszugs?",
		"novel": {
			"fidelity": [
				"Die Übersetzung behält jedes Detail des Originals: nichts hinzugefügt, nichts weggelassen.",
				"Die Übersetzung bleibt Satz für Satz an der Bedeutung des Originals."
			],
			"tone": [
				"Die Übersetzung behält die Erzählstimme und die emotionale Tonlage des Originals.",
				"Die Übersetzung bewahrt Stimmung und Rhythmus des Erzählens."
			],
			"address": [
				"Die Übersetzung behält die Anredeformen und die Beziehung der Figuren.",
				"Die Übersetzung achtet darauf, wie die Figuren einander ansprechen."
			],
			"names": [
				"Die Übersetzung hält Eigennamen einheitlich und korrekt.",
				"Die Übersetzung behandelt Namen, Orte und Titel ohne Abweichung."
			]
		},
		"comic": {
			"colloquial": [
				"Der Dialog muss wie natürliche gesprochene Sprache klingen, nicht wie Prosa.",
				"Die Rede behält alltägliche Wendungen, die zu den Figuren passen."
			],
			"brevity": [
				"Jede Zeile passt in die Sprechblase und ist auf einen Blick lesbar.",
				"Der Text passt ins Panel, ohne die Zeichnung zu bedrängen."
			],
			"expression": [
				"Die Worte passen zu Mimik und Haltung der Figur im Panel.",
				"Die Zeile trägt die Emotion, die die Zeichnung zeigt."
			],
			"panel": [
				"Das Panel nutzt nur Schrift: kein Audio, keine Sprachdatei.",
				"Das Panel bleibt reiner Text, ohne Tonspur."
			]
		}
	},
	"pt": {
		"prompt_a": "Qual critério editorial este trecho testa? Escolha a frase que o nomeia.",
		"prompt_b": "Qual destas regras decide a qualidade deste trecho?",
		"novel": {
			"fidelity": [
				"A tradução mantém cada detalhe do original: nada acrescentado, nada omitido.",
				"A tradução mantém o sentido do original frase por frase."
			],
			"tone": [
				"A tradução mantém a voz narrativa e o registro emocional do original.",
				"A tradução preserva o clima e o ritmo da narrativa."
			],
			"address": [
				"A tradução mantém os tratamentos e a relação entre os personagens.",
				"A tradução respeita como cada personagem se dirige ao outro."
			],
			"names": [
				"A tradução mantém os nomes próprios consistentes e bem grafados.",
				"A tradução trata nomes, lugares e títulos sem desvio."
			]
		},
		"comic": {
			"colloquial": [
				"O diálogo deve soar como fala natural, não como prosa escrita.",
				"A fala mantém expressões do dia a dia que combinam com os personagens."
			],
			"brevity": [
				"Cada fala cabe no balão e se lê num relance.",
				"O texto cabe no quadrinho sem apertar o desenho."
			],
			"expression": [
				"As palavras combinam com a expressão e o gesto do personagem.",
				"A fala carrega a emoção que o desenho mostra."
			],
			"panel": [
				"O quadrinho usa só texto: sem áudio e sem arquivo de voz.",
				"O quadrinho é lido como texto puro, sem faixa de áudio."
			]
		}
	},
	"ru": {
		"prompt_a": "Какой редакторский критерий проверяет этот отрывок? Выберите фразу, которая его называет.",
		"prompt_b": "Какое из этих правил определяет качество этого отрывка?",
		"novel": {
			"fidelity": [
				"Перевод сохраняет каждую деталь оригинала: ничего не добавлено и не убрано.",
				"Перевод точно передаёт смысл оригинала фраза за фразой."
			],
			"tone": [
				"Перевод сохраняет голос рассказчика и эмоциональный регистр оригинала.",
				"Перевод сохраняет атмосферу и ритм повествования."
			],
			"address": [
				"Перевод сохраняет формы обращения и отношения между персонажами.",
				"Перевод уважает то, как персонажи обращаются друг к другу."
			],
			"names": [
				"Перевод передаёт имена собственные последовательно и верно.",
				"Перевод передаёт имена, названия мест и титулы без сдвигов."
			]
		},
		"comic": {
			"colloquial": [
				"Диалог должен звучать как живая речь, а не как письменный текст.",
				"Речь сохраняет бытовые обороты, подходящие персонажам."
			],
			"brevity": [
				"Каждая реплика помещается в облачко и читается с одного взгляда.",
				"Текст помещается в кадр и не теснит рисунок."
			],
			"expression": [
				"Слова совпадают с выражением лица и позой персонажа в кадре.",
				"Реплика передаёт эмоцию, которую показывает рисунок."
			],
			"panel": [
				"Кадр использует только текст: без аудио и без голосового файла.",
				"Кадр читается как чистый текст, без звуковой дорожки."
			]
		}
	},
	"id": {
		"prompt_a": "Kriteria penyuntingan apa yang diuji oleh kutipan ini? Pilih kalimat yang menyebutnya.",
		"prompt_b": "Aturan mana yang menentukan mutu kutipan ini?",
		"novel": {
			"fidelity": [
				"Terjemahan mempertahankan setiap rincian sumber: tidak ditambah, tidak dihilangkan.",
				"Terjemahan menjaga makna sumber dengan tepat, kalimat demi kalimat."
			],
			"tone": [
				"Terjemahan menjaga suara penutur dan nada emosi sumber.",
				"Terjemahan mempertahankan suasana dan irama penceritaan."
			],
			"address": [
				"Terjemahan menjaga sapaan dan hubungan antartokoh.",
				"Terjemahan menghormati cara tiap tokoh menyapa tokoh lain."
			],
			"names": [
				"Terjemahan menjaga nama diri tetap konsisten dan tepat.",
				"Terjemahan menangani nama, tempat, dan gelar tanpa menyimpang."
			]
		},
		"comic": {
			"colloquial": [
				"Dialog harus terdengar seperti tutur sehari-hari, bukan prosa tertulis.",
				"Ucapan menjaga ungkapan sehari-hari yang cocok dengan tokohnya."
			],
			"brevity": [
				"Setiap baris muat di balon kata dan terbaca sekali lihat.",
				"Teks muat di panel tanpa menyesakkan gambar."
			],
			"expression": [
				"Kata-kata cocok dengan ekspresi dan gerak tokoh di panel.",
				"Baris itu membawa emosi yang ditunjukkan gambar."
			],
			"panel": [
				"Panel hanya memakai teks: tanpa audio, tanpa berkas suara.",
				"Panel terbaca sebagai teks murni, tanpa trek audio."
			]
		}
	},
	"th": {
		"prompt_a": "ข้อความนี้ทดสอบเกณฑ์บรรณาธิการข้อใด เลือกประโยคที่ระบุเกณฑ์นั้น",
		"prompt_b": "กฎข้อใดต่อไปนี้เป็นตัวกำหนดคุณภาพของข้อความนี้",
		"novel": {
			"fidelity": [
				"คำแปลคงรายละเอียดของต้นฉบับครบทุกจุด ไม่เพิ่มและไม่ตัด",
				"คำแปลคงความหมายของต้นฉบับตรงตามประโยค"
			],
			"tone": [
				"คำแปลคงเสียงเล่าและอารมณ์ของต้นฉบับ",
				"คำแปลคงบรรยากาศและจังหวะการเล่าเรื่อง"
			],
			"address": [
				"คำแปลคงคำเรียกขานและความสัมพันธ์ระหว่างตัวละคร",
				"คำแปลเคารพวิธีที่ตัวละครเรียกกัน"
			],
			"names": [
				"คำแปลใช้ชื่อเฉพาะอย่างสม่ำเสมอและถูกต้อง",
				"คำแปลจัดการชื่อคน ชื่อสถานที่ และตำแหน่งโดยไม่คลาดเคลื่อน"
			]
		},
		"comic": {
			"colloquial": [
				"บทพูดต้องฟังเหมือนภาษาพูดจริง ไม่ใช่ภาษาเขียน",
				"คำพูดคงสำนวนในชีวิตประจำวันให้เหมาะกับตัวละคร"
			],
			"brevity": [
				"ทุกบรรทัดพอดีกับบอลลูนคำพูดและอ่านเข้าใจในครั้งเดียว",
				"ข้อความพอดีกับช่องโดยไม่เบียดภาพ"
			],
			"expression": [
				"คำพูดสอดคล้องกับสีหน้าและท่าทางของตัวละครในช่อง",
				"ประโยคสื่ออารมณ์ที่ภาพแสดงออก"
			],
			"panel": [
				"ช่องใช้เพียงตัวอักษร ไม่มีเสียงและไม่มีไฟล์เสียง",
				"ช่องอ่านได้เป็นข้อความล้วน โดยไม่มีแทร็กเสียง"
			]
		}
	}
}


static func pack(language: String) -> Dictionary:
	return PACKS.get(str(language).strip_edges().to_lower(), PACKS["en"])


static func prompt(language: String, variant: int) -> String:
	var row: Dictionary = pack(language)
	return str(row.get("prompt_b" if variant == 1 else "prompt_a", ""))


static func statement(language: String, group: String, axis: String, variant: int) -> String:
	var row: Dictionary = pack(language)
	var bucket: Dictionary = row.get(group, {})
	var lines: Array = bucket.get(axis, [])
	if lines.is_empty():
		return ""
	return str(lines[clampi(variant, 0, lines.size() - 1)])
