class_name LanguageExamBankData
extends RefCounted

# Sinh tự động từ webapp/exam/src/languageExam/questionBank (en, vi, ja).
# Chạy lại: node webapp/exam/scripts/export-godot-bank.mjs
# Không sửa tay: mọi thay đổi nội dung đề nên bắt đầu từ phía TypeScript.

const DATA := {
 "version": 1,
 "durations": {
  "en": 1500,
  "vi": 1500,
  "ja": 1800
 },
 "bank": {
  "en": [
   {
    "id": "en-mt-1",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Novel · quiet argument in a kitchen",
    "prompt": "Which line reads like natural published prose?",
    "options": [
     "She made the decision that she would not say anything more.",
     "She decided not to say anything more.",
     "It was decided by her that nothing more would be said.",
     "The decision of not saying anything more was made by her."
    ],
    "correctIndex": 1,
    "explanation": "B uses the verb directly. A is inflated with “made the decision that”; C and D turn a simple action into a passive nominalisation, a common machine-translation trace."
   },
   {
    "id": "en-mt-2",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Comic · a detective’s line",
    "prompt": "Which line sounds like a native speaker in a noir comic?",
    "options": [
     "I have the ability to know that you are lying.",
     "I can tell you’re lying.",
     "It is possible for me to understand that you are not telling the truth.",
     "The fact that you are lying is known by me."
    ],
    "correctIndex": 1,
    "explanation": "B keeps the clipped rhythm of comic dialogue. A, C and D are grammatically possible but calque the same idea through “ability”, “possible” and a passive construction."
   },
   {
    "id": "en-mt-3",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Novel · entering an abandoned house",
    "prompt": "Choose the most natural description.",
    "options": [
     "There existed in the room a smell of old wood.",
     "The room smelled of old wood.",
     "A smell that was of old wood was present in the room.",
     "The room was having a smell of old wood inside it."
    ],
    "correctIndex": 1,
    "explanation": "English prefers “the room smelled of…”. A and C translate “there is/exists” literally; D uses a progressive form that native writers would avoid for a permanent smell."
   },
   {
    "id": "en-mt-4",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Comic · a character slips inside",
    "prompt": "Choose the line with natural verb use.",
    "options": [
     "He entered into the room without making any sound.",
     "He entered the room without a sound.",
     "He made an entrance into the room in a silent manner.",
     "The room was entered by him in silence."
    ],
    "correctIndex": 1,
    "explanation": "“Enter into” belongs to abstract phrases such as “enter into an agreement”. For a physical room, “entered the room” is the natural collocation. C and D add unnecessary nominalisation and passive voice."
   },
   {
    "id": "en-mt-5",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Novel · first-person memory",
    "prompt": "Which sentence keeps the narrator’s voice natural?",
    "options": [
     "The thing that I remember the most is the night in which it happened.",
     "What I remember most is the night it happened.",
     "The night that it happened is the thing that I remember the most.",
     "I have a memory of the night during which the event took place."
    ],
    "correctIndex": 1,
    "explanation": "B sounds like a person remembering. A and C stack relative clauses; D replaces the memory with an abstract “memory of the night” and “event took place”, which flattens the voice."
   },
   {
    "id": "en-mt-6",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Comic · a character interrupts a meeting",
    "prompt": "Which line is natural dialogue?",
    "options": [
     "May I be permitted to say one thing?",
     "Can I say something?",
     "Is it possible for me to have the opportunity to say a thing?",
     "I have a thing that I want to be saying."
    ],
    "correctIndex": 1,
    "explanation": "B is what a speaker actually says. A is over-formal, C piles up possibility and opportunity, and D uses an impossible progressive form."
   },
   {
    "id": "en-mt-7",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Novel · a reunion at the station",
    "prompt": "Choose the natural sentence.",
    "options": [
     "She gave a smile that was very bright to me.",
     "She smiled brightly at me.",
     "A very bright smile was given by her toward me.",
     "She performed a bright smile in my direction."
    ],
    "correctIndex": 1,
    "explanation": "English normally uses the verb “smile”, not “give/perform a smile”. A, C and D are literal transfers of a light-verb construction and sound translated rather than written."
   },
   {
    "id": "en-mt-8",
    "language": "en",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Comic · a captain gives an order",
    "prompt": "Which order sounds natural and authoritative?",
    "options": [
     "It is necessary that this ship should be abandoned by everyone.",
     "Everyone off the ship. Now.",
     "The abandonment of the ship is required to be done by all of you.",
     "All persons are requested to make the performance of leaving the ship."
    ],
    "correctIndex": 1,
    "explanation": "B uses the elliptical register of a real command. The other options preserve every semantic element in a way that no captain would say aloud, especially the nominalisations in C and D."
   },
   {
    "id": "en-tone-1",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · editor and novelist",
    "passage": "The editor set the manuscript down. “This is certainly one way to end a chapter,” she said, and looked at the clock.",
    "prompt": "What does the editor most likely mean?",
    "options": [
     "She loves the ending and wants to praise it.",
     "She thinks the ending is weak, but is being indirect.",
     "She wants the writer to add a clock to the scene.",
     "She has not read the ending yet."
    ],
    "correctIndex": 1,
    "explanation": "“Certainly one way” is a polite hedge, and the look at the clock signals impatience. The line avoids direct criticism while still marking the ending as unsatisfactory."
   },
   {
    "id": "en-tone-2",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · a friend checks in",
    "passage": "Mara: “I’ll be fine.” She said it before Rowan had finished asking, and turned to the window.",
    "prompt": "What does Mara’s reply reveal?",
    "options": [
     "She is calm and honestly fine.",
     "She is cutting the conversation short to hide that she is not fine.",
     "She is angry at the weather outside.",
     "She wants Rowan to keep asking until she explains."
    ],
    "correctIndex": 1,
    "explanation": "Answering before the question ends and turning away are avoidance cues. The words say “fine”; the timing and body language say the opposite."
   },
   {
    "id": "en-tone-3",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · an old servant receives a guest",
    "passage": "The old servant bowed. “The young master is welcome to use the east wing. It has been prepared… for some years.”",
    "prompt": "What does the pause before “for some years” imply?",
    "options": [
     "The wing was cleaned yesterday.",
     "The master’s return has been expected for a long time, perhaps without much hope.",
     "The servant has forgotten how long the wing has existed.",
     "The east wing was built only recently."
    ],
    "correctIndex": 1,
    "explanation": "The ellipsis lets the sentence carry the weight of waiting. “Prepared” is not neutral housekeeping here; it suggests a room kept ready for an absent person."
   },
   {
    "id": "en-tone-4",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Comic · captain and soldier after a battle",
    "passage": "Captain: “You followed my order.” Soldier: “I followed the order you gave me.” Captain: “Yes. That’s what I said.”",
    "prompt": "What is the captain’s second line doing?",
    "options": [
     "Praising the soldier for his precision.",
     "Signalling that the soldier’s wording has exposed a disagreement.",
     "Asking for clarification about which order was given.",
     "Changing the subject to avoid an argument."
    ],
    "correctIndex": 1,
    "explanation": "The captain repeats “that’s what I said” because the soldier’s correction changes the meaning: “my order” versus “the order you gave me” implies the captain’s responsibility. The repetition is pressure, not praise."
   },
   {
    "id": "en-tone-5",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · a letter arrives too late",
    "passage": "He read the letter twice, folded it along the same crease, and put it back in the envelope. “Well,” he said. “That’s that, then.”",
    "prompt": "What does “That’s that, then” most likely express?",
    "options": [
     "Excitement about a new plan.",
     "A quiet decision to stop hoping or arguing.",
     "Confusion about what the letter says.",
     "A request for more information."
    ],
    "correctIndex": 1,
    "explanation": "The folded crease and the flat phrase mark closure. It is the tone of someone accepting an outcome they cannot change, not a request or a celebration."
   },
   {
    "id": "en-tone-6",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · a critic reviews a young writer",
    "passage": "“You write like someone who is terrified of being misunderstood,” the critic said, smiling.",
    "prompt": "What is the critic implying?",
    "options": [
     "The novelist writes with unusual courage and trust in the reader.",
     "The novelist explains too much and leaves nothing for the reader to infer.",
     "The novelist is afraid of the critic personally.",
     "The novel is impossible to understand."
    ],
    "correctIndex": 1,
    "explanation": "The smile softens a real criticism. “Terrified of being misunderstood” points to over-explanation and nervous exposition, not to bold ambiguity."
   },
   {
    "id": "en-tone-7",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Novel · the same two characters, first and last chapter",
    "passage": "In the first chapter, he calls her “Miss Vale.” By the last, he calls her “Lena,” and then, when she asks why, “Miss Vale” again.",
    "prompt": "What does the shift back to “Miss Vale” most strongly suggest?",
    "options": [
     "He has forgotten her first name.",
     "He is withdrawing after having revealed too much closeness.",
     "He is being more polite because they are in public.",
     "He never knew her well in the first place."
    ],
    "correctIndex": 1,
    "explanation": "The return to the surname is a deliberate retreat. Having used “Lena”, he re-establishes distance when she asks him to explain the intimacy."
   },
   {
    "id": "en-tone-8",
    "language": "en",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Comic · a departure at night",
    "passage": "“Don’t wait up,” she said, and closed the door softly enough that it took him a moment to understand she had gone.",
    "prompt": "What does the softness of the door add to the tone?",
    "options": [
     "It shows she is trying not to wake someone else.",
     "It makes the departure feel final and deliberate rather than merely angry.",
     "It shows that she intends to come back soon.",
     "It suggests that the door is broken."
    ],
    "correctIndex": 1,
    "explanation": "A slammed door would signal temper. The soft close makes the leaving controlled and final; the silence is what makes him understand it."
   },
   {
    "id": "en-read-1",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · an empty room",
    "passage": "The cup was still warm. A coat hung on the back of the chair, one sleeve turned inside out as if pulled off in a hurry. The window was open, and the curtain lifted once, then fell.",
    "prompt": "What is the strongest evidence that someone left recently?",
    "options": [
     "The coat on the chair",
     "The warmth of the cup",
     "The open window",
     "The curtain moving"
    ],
    "correctIndex": 1,
    "explanation": "A coat can stay for days and an open window says little about time. Warmth is physical evidence that the cup was held minutes ago; the inside-out sleeve supports the same inference but is weaker.",
    "readingSeconds": 32
   },
   {
    "id": "en-read-2",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · a classroom register",
    "passage": "When the teacher called his name, no one stood. She called again, slower. At the back of the room, a hand rose a little and fell. The teacher looked at it, then at her register. “Absent,” she said.",
    "prompt": "Why does the teacher mark him absent?",
    "options": [
     "She did not see the hand.",
     "She chooses not to expose a student who does not want to be called on.",
     "The student is not in the room.",
     "The register has the wrong name."
    ],
    "correctIndex": 1,
    "explanation": "The text explicitly says she looked at the hand before saying “Absent.” The choice is deliberate protection, not a failure to notice him.",
    "readingSeconds": 30
   },
   {
    "id": "en-read-3",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · a family dinner",
    "passage": "At dinner, everyone discussed the harvest, the price of seed, the coming rain. No one said the name of the eldest son. The mother passed a plate, then stopped with it in midair. She set it down. The table went quiet.",
    "prompt": "What does the silence at the table reveal?",
    "options": [
     "The family is angry about the harvest.",
     "The eldest son’s absence is a grief everyone is avoiding.",
     "The mother has forgotten what she was doing.",
     "The plate is too heavy for her."
    ],
    "correctIndex": 1,
    "explanation": "The list of safe topics and the missing name establish what is being avoided. The mother’s frozen gesture brings the unspoken loss into the room, and the silence confirms it.",
    "readingSeconds": 34
   },
   {
    "id": "en-read-4",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · a gate after dark",
    "passage": "The gatekeeper told the traveler that the gate closed at dusk. The traveler arrived after dark. The gatekeeper stood with the key in his hand and did not use it. “You’d better go,” he said. The traveler had not taken three steps before the bolt slid open behind him.",
    "prompt": "What does the gatekeeper’s behavior suggest?",
    "options": [
     "He wants the traveler to leave for good.",
     "He is testing the traveler before letting him in.",
     "He has lost the key.",
     "He is waiting for someone else."
    ],
    "correctIndex": 1,
    "explanation": "The key is already in his hand and the gate opens as soon as the traveler turns away. The refusal is a performance, a test of whether the traveler will obey or give up.",
    "readingSeconds": 38
   },
   {
    "id": "en-read-5",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · a grandfather and two grandchildren",
    "passage": "Old Tư counted the coins in his pocket three times. Each time, they came up short. He sat still for a long while, then went to the market and bought a small bag of sweets. At home, he gave them to his two grandchildren and drank water for supper.",
    "prompt": "What does the purchase most strongly reveal?",
    "options": [
     "He cannot count.",
     "He puts his grandchildren’s pleasure before his own hunger.",
     "He has more money than he admits.",
     "He wants to impress his neighbors."
    ],
    "correctIndex": 1,
    "explanation": "The repeated counting establishes scarcity. Buying sweets instead of food, then drinking water for supper, shows a deliberate sacrifice for the children rather than confusion about money.",
    "readingSeconds": 34
   },
   {
    "id": "en-read-6",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · two bowls on an altar",
    "passage": "There were two bowls on the altar. One was empty. The other was full. The wife sat down, looked at the full bowl, and poured water into the cup beside it. “He’s busy today,” she said to the room. Outside, it began to rain.",
    "prompt": "What is implied by the full bowl and the wife’s words?",
    "options": [
     "Her husband has eaten already.",
     "She is keeping a place for someone who will not come.",
     "She has cooked too much rice.",
     "Her husband is asleep in another room."
    ],
    "correctIndex": 1,
    "explanation": "The altar setting and the untouched offering make the full bowl a place kept for the dead. “He’s busy today” is a tender excuse spoken to an empty room.",
    "readingSeconds": 30
   },
   {
    "id": "en-read-7",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · a stranger recognises a scar",
    "passage": "When the man came in, he looked at the scar on my neck before he looked at my face. Then he smiled and called me by an old name. I had never told that name to anyone in this city.",
    "prompt": "What is most strongly implied?",
    "options": [
     "He is a doctor who treated the scar.",
     "He knows the narrator’s past.",
     "He has mistaken the narrator for someone else.",
     "The narrator has forgotten her own name."
    ],
    "correctIndex": 1,
    "explanation": "The order of his glance and the private name show recognition based on prior knowledge. A doctor would know the scar, but not necessarily the old name that no one in the city has been told.",
    "readingSeconds": 28
   },
   {
    "id": "en-read-8",
    "language": "en",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Novel · an unopened letter",
    "passage": "The letter was dated three days earlier. It lay on the desk, unopened, under a clean ashtray. The maid dusted around it every morning, and every morning she put it back exactly where it had been.",
    "prompt": "What does the maid’s routine suggest?",
    "options": [
     "She is afraid the letter contains bad news.",
     "Someone wants the letter to remain visibly unanswered.",
     "The letter arrived that morning.",
     "The maid cannot read."
    ],
    "correctIndex": 1,
    "explanation": "The careful preservation of the exact position turns the letter into a display: unopened, dated, and deliberately left in view. The text gives no evidence about the maid’s literacy or fear.",
    "readingSeconds": 30
   },
   {
    "id": "en-idiom-1",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Idiom · last-minute work",
    "prompt": "Which idiom best describes someone who acts only when time is almost up?",
    "options": [
     "jump the gun",
     "leave it until the eleventh hour",
     "hit the books",
     "pass with flying colours"
    ],
    "correctIndex": 1,
    "explanation": "“The eleventh hour” is the last possible moment. “Jump the gun” means acting too early; “hit the books” means study hard; “pass with flying colours” means succeed brilliantly."
   },
   {
    "id": "en-idiom-2",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "COMIC",
    "context": "Idiom · an awkward first meeting",
    "prompt": "Which idiom means to start a conversation and make people feel less awkward?",
    "options": [
     "break the ice",
     "break the bank",
     "break a leg",
     "break the news"
    ],
    "correctIndex": 0,
    "explanation": "“Break the ice” removes social tension. “Break the bank” means spend too much; “break a leg” is a theatrical good-luck wish; “break the news” means reveal something important."
   },
   {
    "id": "en-idiom-3",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Idiom · patience runs out",
    "prompt": "Which idiom means the final small problem that makes someone lose patience?",
    "options": [
     "a storm in a teacup",
     "the last straw",
     "a blessing in disguise",
     "a chip on the shoulder"
    ],
    "correctIndex": 1,
    "explanation": "“The last straw” is the final addition that makes a burden unbearable. A storm in a teacup is an overreaction; a blessing in disguise is hidden good luck; a chip on the shoulder is a resentful attitude."
   },
   {
    "id": "en-idiom-4",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Idiom · reading what is unsaid",
    "prompt": "Which idiom means to infer a meaning that is hidden between the explicit words?",
    "options": [
     "read between the lines",
     "read the room",
     "read someone like a book",
     "read the fine print"
    ],
    "correctIndex": 0,
    "explanation": "“Read between the lines” is about implied meaning. “Read the room” means judge the mood; “read someone like a book” means understand a person easily; “read the fine print” means check the details of an agreement."
   },
   {
    "id": "en-idiom-5",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "COMIC",
    "context": "Idiom · a charming villain",
    "prompt": "Which idiom best describes a dangerous person who appears harmless?",
    "options": [
     "a dark horse",
     "a wolf in sheep’s clothing",
     "a paper tiger",
     "a snake in the grass"
    ],
    "correctIndex": 1,
    "explanation": "“A wolf in sheep’s clothing” hides a threat under an innocent appearance. A dark horse is an unknown competitor; a paper tiger only looks powerful; a snake in the grass is treacherous but not necessarily disguised as harmless."
   },
   {
    "id": "en-idiom-6",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Idiom · ending a family quarrel",
    "prompt": "Which idiom means to make peace after a long conflict?",
    "options": [
     "bury the hatchet",
     "draw a line in the sand",
     "take up arms",
     "fan the flames"
    ],
    "correctIndex": 0,
    "explanation": "“Bury the hatchet” means end a quarrel and make peace. The other options all escalate or harden a conflict."
   },
   {
    "id": "en-idiom-7",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Genre term · romance readers",
    "prompt": "In publishing, what does “slow burn” describe?",
    "options": [
     "A story with a mystery solved in the final chapter",
     "A romance whose attraction develops gradually over the story",
     "A fast-paced action plot with no romantic subplot",
     "A serial published one sentence at a time"
    ],
    "correctIndex": 1,
    "explanation": "“Slow burn” is a genre term for delayed emotional and romantic tension. It is not about pacing in general, and it is not a mystery structure."
   },
   {
    "id": "en-idiom-8",
    "language": "en",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Genre term · narrative voice",
    "prompt": "What is an “unreliable narrator”?",
    "options": [
     "A narrator who speaks in the third person",
     "A narrator whose account is compromised, so the reader must question it",
     "A narrator who appears only in the prologue",
     "A narrator who explains every character’s thoughts"
    ],
    "correctIndex": 1,
    "explanation": "The term describes a narrator whose knowledge, honesty or judgement is compromised. Third-person narration is a point of view, not a reliability judgement."
   }
  ],
  "vi": [
   {
    "id": "vi-mt-1",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Tiểu thuyết · cảnh mưa đêm",
    "prompt": "Chọn câu kể tự nhiên nhất trong đoạn mở cảnh.",
    "options": [
     "Mưa đang rơi xuống một cách rất là nặng hạt trên mái ngói.",
     "Mưa đổ xuống mái ngói, nặng hạt.",
     "Trời thì đang có mưa và nó rơi rất nặng hạt.",
     "Cơn mưa được diễn ra với cường độ nặng hạt."
    ],
    "correctIndex": 1,
    "explanation": "B dùng động từ trực tiếp, nhịp gọn. A và D là lối danh từ hoá kiểu “một cách rất là”, “được diễn ra”; C thừa đại từ “nó” và lặp chủ thể."
   },
   {
    "id": "vi-mt-2",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Truyện tranh · lời thoại nhận lỗi",
    "prompt": "Chọn lời thoại tự nhiên nhất khi nhân vật nhận lỗi.",
    "options": [
     "Tôi xin lỗi vì tôi đã là người thực hiện điều đó.",
     "Lỗi này do tôi. Tôi xin lỗi.",
     "Tôi muốn gửi đến bạn lời xin lỗi của tôi.",
     "Việc mà tôi đã làm khiến tôi phải xin lỗi bạn."
    ],
    "correctIndex": 1,
    "explanation": "B là cách nói ngắn, nhận trách nhiệm rõ. A và D vòng qua mệnh đề “người thực hiện”, “việc mà”; C trang trọng kiểu thư tín, không hợp lời thoại tranh."
   },
   {
    "id": "vi-mt-3",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Tiểu thuyết · căn phòng bỏ trống",
    "prompt": "Câu nào giàu hình ảnh và tự nhiên nhất?",
    "options": [
     "Trong căn phòng có tồn tại một mùi hương của gỗ cũ.",
     "Căn phòng nồng mùi gỗ cũ.",
     "Một mùi hương gỗ cũ đang được lưu lại trong căn phòng.",
     "Có một mùi hương mà nó là của gỗ cũ trong phòng."
    ],
    "correctIndex": 1,
    "explanation": "B để không khí của căn phòng tự nói. A dịch sát “tồn tại”; C là lối bị động “được lưu lại”; D chồng “mà nó là của”, dấu vết dịch máy rất rõ."
   },
   {
    "id": "vi-mt-4",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Truyện tranh · nhân vật bước vào phòng",
    "prompt": "Chọn câu mô tả hành động gọn và tự nhiên nhất.",
    "options": [
     "Anh ta đã thực hiện việc bước vào trong căn phòng.",
     "Anh ta bước vào phòng.",
     "Anh ta đã tiến hành bước vào bên trong căn phòng.",
     "Việc bước vào phòng đã được anh ta làm."
    ],
    "correctIndex": 1,
    "explanation": "B chỉ cần một động từ. “Thực hiện việc”, “tiến hành” và cấu trúc bị động ở D đều là lối hành chính hoá một hành động đơn giản."
   },
   {
    "id": "vi-mt-5",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Tiểu thuyết · hồi tưởng ngôi thứ nhất",
    "prompt": "Câu nào đúng giọng kể tự nhiên?",
    "options": [
     "Điều mà tôi nhớ nhất chính là cái đêm mà nó đã xảy ra.",
     "Đêm ấy là đêm tôi nhớ nhất.",
     "Cái đêm mà tôi nhớ nhất là cái đêm mà mọi chuyện đã xảy ra.",
     "Tôi có một ký ức rất rõ ràng về đêm mà mọi thứ đã diễn ra."
    ],
    "correctIndex": 1,
    "explanation": "B giữ được nhịp kể và để ký ức tự hiện ra. A, C lặp “cái… mà”, “mà nó”; D biến ký ức thành một thứ được “có”, nghe như văn báo cáo."
   },
   {
    "id": "vi-mt-6",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Truyện tranh · độc thoại nội tâm",
    "prompt": "Chọn câu độc thoại nội tâm tự nhiên nhất.",
    "options": [
     "Tôi đang ở trong một trạng thái của sự do dự.",
     "Tôi chẳng biết nên tin ai.",
     "Tôi đang được đặt vào tình huống mà tôi phải do dự.",
     "Có sự do dự đang tồn tại bên trong tôi."
    ],
    "correctIndex": 1,
    "explanation": "B là câu người ta thật sự nghĩ. A, C, D đều danh từ hoá cảm xúc (“trạng thái của sự”, “được đặt vào”, “có sự… tồn tại”), làm mất giọng nhân vật."
   },
   {
    "id": "vi-mt-7",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "Tiểu thuyết · cảnh sum họp",
    "prompt": "Chọn câu có trật tự từ tự nhiên nhất.",
    "options": [
     "Cô ấy đã thực hiện một nụ cười rất tươi dành cho tôi.",
     "Cô ấy cười tươi với tôi.",
     "Một nụ cười rất tươi đã được thực hiện bởi cô ấy.",
     "Cô ấy đã có một nụ cười mà nó rất là tươi."
    ],
    "correctIndex": 1,
    "explanation": "B dùng động từ “cười” đúng tự nhiên. “Thực hiện một nụ cười” là lối ghép động từ + danh từ từ tiếng Anh; D thừa “mà nó”, “rất là”."
   },
   {
    "id": "vi-mt-8",
    "language": "vi",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "Truyện tranh · nhân vật muốn ngắt lời",
    "prompt": "Chọn câu hỏi tự nhiên nhất khi nhân vật muốn ngắt lời.",
    "options": [
     "Tôi có thể được cho phép để nói một điều gì đó không?",
     "Cho tôi nói một câu được không?",
     "Liệu rằng tôi có khả năng nói một điều gì đó hay không?",
     "Tôi có một điều mà tôi muốn được nói ra."
    ],
    "correctIndex": 1,
    "explanation": "B đúng nhịp hội thoại. A và C dịch sát cấu trúc “may I / is it possible”; D biến lời xin phép thành một câu tuyên bố nặng nề."
   },
   {
    "id": "vi-tone-1",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Tiểu thuyết · mẹ và con trai",
    "passage": "Đồng hồ đã điểm mười một giờ. Bà nhìn nồi canh nguội trên bàn, rồi nhìn đứa con đang cởi giày ở cửa.",
    "prompt": "Câu nào là trách móc nhẹ, không gắt?",
    "options": [
     "Con về rồi đấy à.",
     "Con còn biết đường về cơ đấy.",
     "Con về muộn thế này thì mẹ biết nói gì?",
     "Con có biết mấy giờ rồi không?"
    ],
    "correctIndex": 0,
    "explanation": "A giữ bề mặt trung tính; tiếng trách nằm ở khoảng lặng và cái nhìn về nồi canh. B châm biếm nặng, C đẩy cảm giác tội lỗi, D là câu chất vấn trực diện."
   },
   {
    "id": "vi-tone-2",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Truyện tranh · cấp trên và nhân viên",
    "passage": "Nhân viên trình bản kế hoạch sai số liệu. Sếp gấp tập hồ sơ lại, đẩy về phía anh.",
    "prompt": "Câu nào là phê bình lạnh, còn giữ thể diện cho nhân viên?",
    "options": [
     "Anh làm lại đi, cái này sai hết.",
     "Anh xem lại giúp tôi phần số liệu. Sáng mai ta nói tiếp.",
     "Tôi không hiểu nổi anh làm ăn kiểu gì.",
     "Anh có chắc mình đã đọc tài liệu không?"
    ],
    "correctIndex": 1,
    "explanation": "B chỉ đúng phần sai, đưa mốc thời gian và không công kích con người. A quá nặng, C hạ thấp năng lực, D mang giọng mỉa mai buộc tội."
   },
   {
    "id": "vi-tone-3",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Tiểu thuyết · nhân vật che giấu ý định",
    "passage": "Mai biết người trước mặt đã lấy trộm lá thư. Cô rót thêm trà, giọng vẫn nhẹ.",
    "prompt": "Câu nào cho thấy Mai đang thăm dò chứ không buộc tội?",
    "options": [
     "Uống thêm chén nữa nhé. Chắc đường về xa lắm?",
     "Anh cầm nhầm thư của tôi rồi phải không?",
     "Lá thư trong túi anh là gì vậy?",
     "Anh nghĩ tôi không biết anh đã lấy gì à?"
    ],
    "correctIndex": 0,
    "explanation": "A hỏi về đường về, nhưng đặt người kia vào thế phải nói về việc ra đi và thời gian. B, C lộ ý buộc tội; D đối đầu trực diện."
   },
   {
    "id": "vi-tone-4",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Truyện tranh · hai chị em cãi nhau",
    "passage": "Chị nói: “Em cứ giữ ý mình đi.” Rồi chị quay lưng, nhưng không bước đi.",
    "prompt": "Câu nào là lời xuống thang đúng sắc thái?",
    "options": [
     "Thôi được, chị sai. Mình nói tiếp nhé.",
     "Chị chẳng bao giờ chịu hiểu em cả.",
     "Em giỏi rồi, khỏi cần chị.",
     "Tùy em, chị không có ý kiến."
    ],
    "correctIndex": 0,
    "explanation": "A nhận phần sai và mở lại cuộc nói chuyện, khớp với việc chị quay lưng nhưng không bỏ đi. B, C làm căng thêm; D là rút lui lạnh lùng."
   },
   {
    "id": "vi-tone-5",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Tiểu thuyết · vừa mất người thân",
    "passage": "Có người đến chia buồn: “Anh nhớ giữ sức khỏe.” Anh gật đầu, mắt vẫn nhìn về phía cửa.",
    "prompt": "Câu nào là lời cảm ơn đúng sắc thái của người đang tê dại vì đau?",
    "options": [
     "Cảm ơn anh, tôi ổn.",
     "Vâng… cảm ơn anh đã đến.",
     "Tôi không sao, anh đừng lo.",
     "Cảm ơn. Anh về trước đi."
    ],
    "correctIndex": 1,
    "explanation": "B có quãng ngắt và chỉ ghi nhận sự có mặt, đúng với trạng thái chưa kịp phản ứng. A và C trấn an quá trơn tru; D đuổi khách."
   },
   {
    "id": "vi-tone-6",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Truyện tranh · nhân vật phản diện chào hàng",
    "passage": "Hắn đặt chiếc hộp lên bàn, cười: “Cô có thể tin tôi. Tôi chưa từng lấy của ai thứ gì.”",
    "prompt": "Câu nào của người kể thể hiện đúng sự hoài nghi ngầm?",
    "options": [
     "Lời hắn nghe thật đáng tin.",
     "Hắn nói câu đó quá trơn, như đã tập trước gương.",
     "Hắn là người tốt, tôi chắc vậy.",
     "Tôi tin hắn vì hắn cười rất hiền."
    ],
    "correctIndex": 1,
    "explanation": "B để chi tiết “trơn” và “tập trước gương” tố cáo lời nói, mà không cần gọi hắn là kẻ xấu. A, C, D đều tin hắn một cách ngây thơ."
   },
   {
    "id": "vi-tone-7",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "Tiểu thuyết · thay đổi cách xưng hô",
    "passage": "Suốt buổi, Lâm gọi cô là “em”. Khi nghe cô nhắc đến tên người yêu cũ, anh đổi giọng: “Cô nói lại xem nào.”",
    "prompt": "Sự đổi cách xưng hô cho thấy điều gì rõ nhất?",
    "options": [
     "Lâm muốn giữ khoảng cách vì anh tôn trọng cô.",
     "Lâm đang ghen và giành lại thế chủ động bằng cách hạ thấp cô.",
     "Lâm không nhớ tên cô nên dùng từ khác.",
     "Lâm chuyển sang giọng lịch sự để xin lỗi."
    ],
    "correctIndex": 1,
    "explanation": "Từ “em” sang “cô” không phải lịch sự hơn trong ngữ cảnh này; nó tạo khoảng cách và hạ vị thế người đối thoại. Cú đổi diễn ra ngay sau khi nghe tên người yêu cũ, nên động cơ ghen rõ hơn tôn trọng."
   },
   {
    "id": "vi-tone-8",
    "language": "vi",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "Truyện tranh · lời hứa trước giờ chia tay",
    "passage": "Cô nói: “Đi đi. Em sẽ đợi.” Cô cười, nhưng tay siết chặt vạt áo.",
    "prompt": "Câu nào diễn đạt đúng điều cô thật sự muốn nói?",
    "options": [
     "Em sẽ đợi anh, dù lâu đến đâu.",
     "Anh đừng đi, nhưng em sẽ không nói ra.",
     "Em sẽ đợi, nhưng anh cũng phải hứa.",
     "Em không muốn nghe anh nói thêm gì nữa."
    ],
    "correctIndex": 1,
    "explanation": "Bắt tay siết vạt áo mâu thuẫn với nụ cười và lời “đi đi”. A chỉ lặp lời nói; C thêm điều kiện không có trong đoạn; D đọc thành giận dữ, trong khi hình ảnh là níu giữ."
   },
   {
    "id": "vi-read-1",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · căn phòng vừa có người rời đi",
    "passage": "Căn phòng còn mùi thuốc lá. Chén trà trên bàn chỉ còn cặn, nhưng thành chén vẫn ấm. Chiếc áo khoác treo trên móc đã biến mất, chỉ còn lại chiếc móc trống đung đưa. Ngoài cửa, tiếng chân bước xuống cầu thang vừa dứt.",
    "prompt": "Chi tiết nào cho thấy người rời đi không lâu trước đó?",
    "options": [
     "Mùi thuốc lá còn trong phòng.",
     "Thành chén trà vẫn còn ấm.",
     "Chiếc móc áo đung đưa.",
     "Tiếng chân đã dứt."
    ],
    "correctIndex": 1,
    "explanation": "Hơi ấm của chén là bằng chứng vật lý cho thời gian rất gần. Mùi thuốc lá có thể lưu lâu; móc trống và tiếng chân cho biết đã rời đi, nhưng không đo được khoảng thời gian.",
    "readingSeconds": 34
   },
   {
    "id": "vi-read-2",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · mẹ hỏi con có sao không",
    "passage": "Mẹ hỏi con có sao không. Nó nói “Không sao” rồi cúi xuống buộc lại dây giày. Dây đã buộc chặt từ lúc nãy. Nó buộc thêm một lần nữa, rồi một lần nữa, cho đến khi mẹ thôi nhìn.",
    "prompt": "Hành động buộc dây giày nhiều lần cho thấy điều gì?",
    "options": [
     "Nó đang vội.",
     "Nó đang cố tránh ánh mắt và giấu cảm xúc.",
     "Nó không biết buộc dây.",
     "Nó muốn mẹ giúp."
    ],
    "correctIndex": 1,
    "explanation": "Dây đã chặt sẵn, nên việc buộc lại là hành động thay thế để không phải nhìn mẹ. Nó kéo dài cho đến khi mẹ thôi nhìn, cho thấy né tránh chứ không phải vụng về.",
    "readingSeconds": 30
   },
   {
    "id": "vi-read-3",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · bữa cơm gia đình",
    "passage": "Trong bữa cơm, ai cũng nhắc đến chuyện làm ăn, chuyện học của bọn trẻ, chuyện giá điện. Không ai nhắc đến tên ông nội. Bà ngoại gắp miếng thịt bỏ vào bát của mẹ, rồi bỗng dừng lại giữa không trung. Bà đặt đũa xuống. Cả bàn im.",
    "prompt": "Vì sao cả bàn im lặng sau hành động của bà?",
    "options": [
     "Vì bà làm rơi đũa.",
     "Vì miếng thịt bị rơi.",
     "Vì hành động ấy chạm đến nỗi đau mà mọi người đang né tránh.",
     "Vì bà quên mất mình đang ăn."
    ],
    "correctIndex": 2,
    "explanation": "Các chủ đề an toàn và cái tên bị bỏ trống cho thấy gia đình đang lảng tránh một mất mát. Cử chỉ khựng lại của bà kéo nỗi đau ấy vào bữa ăn, và sự im lặng xác nhận điều không ai dám nói.",
    "readingSeconds": 36
   },
   {
    "id": "vi-read-4",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · lớp học điểm danh",
    "passage": "Cô giáo gọi tên học sinh thứ mười bảy. Không ai đứng lên. Cô gọi lại lần nữa, chậm hơn. Ở cuối lớp, một cánh tay khẽ nhấc lên rồi hạ xuống. Cô giáo nhìn cánh tay ấy, rồi nhìn xuống sổ điểm, nói: “Vắng.”",
    "prompt": "Vì sao cô giáo ghi “Vắng”?",
    "options": [
     "Vì cô không nhìn thấy cánh tay.",
     "Vì cô chọn không gọi một học sinh không muốn bị chú ý.",
     "Vì học sinh đó đã ra khỏi lớp.",
     "Vì sổ điểm ghi sai tên."
    ],
    "correctIndex": 1,
    "explanation": "Đoạn văn nói rõ cô nhìn cánh tay trước khi nói “Vắng”. Cánh tay nhấc lên rồi hạ xuống là tín hiệu không muốn bị gọi; cô ghi vắng để che cho học sinh, không phải vì không thấy.",
    "readingSeconds": 32
   },
   {
    "id": "vi-read-5",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · người gác cổng ban đêm",
    "passage": "Người gác cổng nói cổng đóng lúc chạng vạng. Khách đến khi trời đã tối. Ông ta vẫn đứng đó, chìa khóa trong tay, nhưng không mở. “Ông về đi,” ông ta nói. Khách chưa kịp quay lưng thì nghe tiếng chốt cửa lách cách sau lưng.",
    "prompt": "Hành động của người gác cổng cho thấy điều gì?",
    "options": [
     "Ông ta muốn đuổi khách đi thật.",
     "Ông ta đã cho khách vào, sau một lần thử thách.",
     "Ông ta quên cách mở cửa.",
     "Ông ta đang đợi người khác đến."
    ],
    "correctIndex": 1,
    "explanation": "Chìa khóa đã nằm trong tay và cổng mở ngay khi khách quay lưng. Lời đuổi là màn thử: khách có bỏ đi hay không. Hành động thật là mở cửa.",
    "readingSeconds": 38
   },
   {
    "id": "vi-read-6",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · ông Tư và hai đứa cháu",
    "passage": "Ông Tư đếm số tiền trong túi áo ba lần. Lần nào cũng thiếu. Ông ngồi im rất lâu, rồi đứng dậy, đi ra chợ, mua một gói kẹo nhỏ. Về đến nhà, ông chia kẹo cho hai đứa cháu, còn mình thì uống nước lã.",
    "prompt": "Chi tiết mua kẹo cho cháu dù thiếu tiền cho thấy điều gì rõ nhất?",
    "options": [
     "Ông Tư không biết tính tiền.",
     "Ông Tư đã có đủ tiền nhưng cố tình giả vờ.",
     "Ông Tư đặt niềm vui của cháu lên trước thiếu thốn của mình.",
     "Ông Tư muốn khoe mình có tiền."
    ],
    "correctIndex": 2,
    "explanation": "Việc đếm ba lần và uống nước lã cho thấy thiếu thốn có thật. Mua kẹo thay vì đồ ăn cho mình là một sự hy sinh có chủ ý, không phải nhầm lẫn hay khoe khoang.",
    "readingSeconds": 34
   },
   {
    "id": "vi-read-7",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · hai bát cơm trên bàn thờ",
    "passage": "Trên bàn thờ có hai bát cơm. Một bát đã vơi, một bát còn đầy. Người vợ ngồi xuống, nhìn bát cơm đầy, rồi rót thêm nước vào chén trà cạnh đó. “Hôm nay anh ấy bận,” cô nói với không khí. Bên ngoài, trời bắt đầu mưa.",
    "prompt": "Bát cơm đầy và câu nói của người vợ cho thấy điều gì?",
    "options": [
     "Người chồng đã ăn no.",
     "Người vợ đang chờ một người sẽ không về.",
     "Người vợ nấu ăn quá nhiều.",
     "Người chồng đang ngủ trong phòng."
    ],
    "correctIndex": 1,
    "explanation": "Bối cảnh bàn thờ và bát cơm không ai dùng cho thấy đây là lễ cúng cho người đã mất. “Hôm nay anh ấy bận” là lời an ủi nói với căn phòng trống, không phải thông tin thật về một bữa ăn.",
    "readingSeconds": 32
   },
   {
    "id": "vi-read-8",
    "language": "vi",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "Tiểu thuyết · người lạ gọi tên cũ",
    "passage": "Khi người đàn ông bước vào, anh ta nhìn thẳng vào vết sẹo trên cổ tôi trước khi nhìn mặt. Rồi anh ta cười, gọi tôi bằng một cái tên cũ. Tôi chưa từng nói cái tên đó cho ai trong thành phố này.",
    "prompt": "Điều gì được gợi ý rõ nhất?",
    "options": [
     "Người đàn ông là bác sĩ quen biết.",
     "Người đàn ông đã biết quá khứ của nhân vật.",
     "Người đàn ông bị nhầm người.",
     "Nhân vật đã quên tên mình."
    ],
    "correctIndex": 1,
    "explanation": "Ánh mắt nhìn vết sẹo trước, rồi cái tên riêng mà không ai trong thành phố biết, cho thấy anh ta nhận ra nhân vật từ quá khứ. Bác sĩ có thể biết vết sẹo nhưng không nhất thiết biết tên cũ.",
    "readingSeconds": 30
   },
   {
    "id": "vi-idiom-1",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · việc để sát hạn",
    "prompt": "“Nước đến chân mới nhảy” gần nghĩa nhất với phương án nào?",
    "options": [
     "Luôn chuẩn bị trước mọi việc.",
     "Chỉ hành động khi việc đã gấp.",
     "Thích nhảy múa khi trời mưa.",
     "Sợ nước và tránh ra xa."
    ],
    "correctIndex": 1,
    "explanation": "Thành ngữ phê phán thói chần chừ, để việc dồn đến mức không thể trì hoãn. Không nên hiểu theo nghĩa đen là hành động liên quan đến nước."
   },
   {
    "id": "vi-idiom-2",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · lòng biết ơn",
    "prompt": "“Ăn quả nhớ kẻ trồng cây” khuyên điều gì?",
    "options": [
     "Biết ơn người đã tạo ra thành quả mình đang hưởng.",
     "Phải ăn nhiều trái cây mỗi ngày.",
     "Nhớ tên người bán cây giống.",
     "Không được ăn quả khi chưa tự trồng cây."
    ],
    "correctIndex": 0,
    "explanation": "Câu tục ngữ dùng hình ảnh quả và người trồng để nói về lòng biết ơn, không phải một lời khuyên về ăn uống hay nghề trồng trọt."
   },
   {
    "id": "vi-idiom-3",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · thử thách và bản lĩnh",
    "prompt": "“Lửa thử vàng, gian nan thử sức” nhấn mạnh điều gì?",
    "options": [
     "Khó khăn bộc lộ bản lĩnh con người.",
     "Lửa có thể làm chảy mọi thứ kim loại.",
     "Gian nan làm con người yếu đi.",
     "Chỉ người giàu mới vượt qua thử thách."
    ],
    "correctIndex": 0,
    "explanation": "Hình ảnh lửa thử vàng được dùng làm ẩn dụ: hoàn cảnh khó khăn cho thấy phẩm chất thật. Câu không nói khó khăn làm con người yếu đi, càng không liên quan đến giàu nghèo."
   },
   {
    "id": "vi-idiom-4",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · một dự án hụt hơi",
    "prompt": "“Đầu voi đuôi chuột” mô tả điều gì?",
    "options": [
     "Mở đầu hoành tráng nhưng kết thúc nhỏ bé, hụt hơi.",
     "Một việc lớn lao từ đầu đến cuối.",
     "Một con vật có đầu to hơn đuôi.",
     "Kẻ mạnh bắt nạt kẻ yếu."
    ],
    "correctIndex": 0,
    "explanation": "Thành ngữ chê một việc khởi đầu rầm rộ nhưng về sau teo lại, thiếu sức. Nghĩa đen về kích thước đầu và đuôi không phải điều câu muốn nói."
   },
   {
    "id": "vi-idiom-5",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · lao động vất vả",
    "prompt": "“Một nắng hai sương” gợi tả kiểu lao động nào?",
    "options": [
     "Làm lụng vất vả ngoài đồng, chịu nắng chịu sương.",
     "Đi suốt ngày đêm không nghỉ.",
     "Sống ở nơi nhiều nắng và sương.",
     "Làm việc nhàn hạ, chỉ phơi mình một lúc."
    ],
    "correctIndex": 0,
    "explanation": "Cụm từ gắn với cảnh làm ruộng, dãi nắng dầm sương. Nó không chỉ là chuyện thời tiết hay việc đi lại suốt ngày đêm."
   },
   {
    "id": "vi-idiom-6",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · nhân quả",
    "prompt": "“Gieo gió gặt bão” nói về điều gì?",
    "options": [
     "Gây chuyện ác thì phải gánh hậu quả lớn.",
     "Gieo hạt gió sẽ thu được bão.",
     "Làm việc thiện sẽ gặp may.",
     "Thời tiết thất thường, khó dự đoán."
    ],
    "correctIndex": 0,
    "explanation": "Câu dùng hình ảnh gieo và gặt để nói luật nhân quả: hành động nhỏ nhưng sai trái có thể sinh hậu quả lớn. Các phương án còn lại hiểu theo nghĩa đen hoặc đảo ngược ý."
   },
   {
    "id": "vi-idiom-7",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thuật ngữ thể loại · kiểu nhân vật",
    "prompt": "Nhân vật “phản anh hùng” là kiểu nhân vật nào?",
    "options": [
     "Hoàn hảo, không có khuyết điểm.",
     "Có phẩm chất anh hùng nhưng cũng đầy khuyết điểm và động cơ mờ ám.",
     "Nhân vật phản diện thuần ác, không có mặt tốt.",
     "Nhân vật chỉ xuất hiện để gây cười."
    ],
    "correctIndex": 1,
    "explanation": "Phản anh hùng vẫn có thể làm việc lớn, nhưng không đạo đức hoá hoàn toàn; động cơ và cách hành xử khiến người đọc phải dè chừng. Không đồng nghĩa với phản diện thuần ác."
   },
   {
    "id": "vi-idiom-8",
    "language": "vi",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "Thành ngữ · trục lợi trong hỗn loạn",
    "prompt": "“Đục nước béo cò” chỉ hành vi nào?",
    "options": [
     "Trục lợi khi tình hình rối ren.",
     "Làm việc chăm chỉ để kiếm sống.",
     "Nuôi cò trong nước đục.",
     "Dọn dẹp hỗn độn để giúp người khác."
    ],
    "correctIndex": 0,
    "explanation": "Nước đục làm cò dễ bắt cá, nên câu nói về việc lợi dụng lúc khó khăn, rối ren để kiếm lợi. Không phải ca ngợi sự chăm chỉ hay việc dọn dẹp."
   }
  ],
  "ja": [
   {
    "id": "ja-mt-1",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "小説・雨の宿",
    "prompt": "日本語として最も自然な文を選んでください。",
    "options": [
     "雨がとてもとても強く降っている。",
     "雨が激しく降っている。",
     "雨は非常に強い状態で降下している。",
     "雨が降っているということが行われている。"
    ],
    "correctIndex": 1,
    "explanation": "Bは日本語の自然なコロケーションです。Aは「とても」の重複で幼い印象、Cは「降下」が不自然、Dは英語のthere is構文を直訳したような冗長さがあります。"
   },
   {
    "id": "ja-mt-2",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "漫画・探偵の台詞",
    "prompt": "自然な台詞はどれですか。",
    "options": [
     "私はあなたが嘘をついていることを知ることができます。",
     "あんた、嘘ついてるな。",
     "あなたが嘘をついているという事実は私によって知られています。",
     "私はあなたの嘘を認識する能力を持っています。"
    ],
    "correctIndex": 1,
    "explanation": "Bは会話のリズムと探偵らしい口調が自然です。A・C・Dは「知る」「認識する」を過剰に名詞化・受動化しており、翻訳調です。"
   },
   {
    "id": "ja-mt-3",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "小説・古い部屋の描写",
    "prompt": "最も自然な描写はどれですか。",
    "options": [
     "部屋の中には古い木の匂いが存在していた。",
     "部屋は古い木の匂いがした。",
     "古い木のものである匂いが部屋に存在していた。",
     "部屋はその中に古い木の匂いを持っていた。"
    ],
    "correctIndex": 1,
    "explanation": "Bは「匂いがする」という日本語の基本表現です。A・Cは「存在する」を直訳し、Dは「匂いを持つ」という英語的な言い方になっています。"
   },
   {
    "id": "ja-mt-4",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "漫画・人物が部屋に入る",
    "prompt": "自然な文はどれですか。",
    "options": [
     "彼は音を立てないという方法で部屋の中へ入った。",
     "彼は音もなく部屋に入った。",
     "彼によって部屋への進入が行われた。",
     "彼は部屋の中に入るという行為を実行した。"
    ],
    "correctIndex": 1,
    "explanation": "Bは短く映像的です。Aは「方法で」が説明的、Cは受動の名詞化、Dは「行為を実行する」という不要な抽象化で、いずれも翻訳機械の痕跡です。"
   },
   {
    "id": "ja-mt-5",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "小説・一人称の回想",
    "prompt": "語り手の声として自然な文はどれですか。",
    "options": [
     "私が最も覚えていることは、それが起こった夜ということです。",
     "一番覚えているのは、あの夜のことだ。",
     "あの夜に起こった出来事は、私によって最も記憶されているものです。",
     "私はあの夜の出来事について強い記憶を保持しています。"
    ],
    "correctIndex": 1,
    "explanation": "Bは回想の語りとして自然です。Aは「ということです」で説明的になり、Cは受動、Dは「記憶を保持する」という硬い言い方で、人物の声から離れています。"
   },
   {
    "id": "ja-mt-6",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "漫画・会話を遮るとき",
    "prompt": "自然な言い方はどれですか。",
    "options": [
     "私は一つのことを言うことを許可されることができますか。",
     "ちょっといい？",
     "私が何かを言う機会を持つことは可能でしょうか。",
     "私は言いたいことというものを持っています。"
    ],
    "correctIndex": 1,
    "explanation": "Bは実際の会話で使う短い割り込み方です。A・Cは許可と可能性を重ねた翻訳調、Dは「〜というもの」で不自然に距離を取っています。"
   },
   {
    "id": "ja-mt-7",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "NOVEL",
    "context": "小説・再会の場面",
    "prompt": "自然な文はどれですか。",
    "options": [
     "彼女は私に対してとても明るい笑顔を送った。",
     "彼女は私に明るく微笑んだ。",
     "とても明るい笑顔が彼女によって私へ向けて与えられた。",
     "彼女は私の方向に明るい笑顔を実行した。"
    ],
    "correctIndex": 1,
    "explanation": "Bは「微笑む」という動詞を使った自然な文です。A・C・Dは「笑顔を送る／与える／実行する」という英語のgive a smileの直訳で、日本語では不自然です。"
   },
   {
    "id": "ja-mt-8",
    "language": "ja",
    "group": "MT_DETECTION",
    "format": "COMIC",
    "context": "漫画・船長の命令",
    "prompt": "命令として自然で強い言い方はどれですか。",
    "options": [
     "この船からの全員による退船が必要とされています。",
     "総員、船を離れろ。今すぐだ。",
     "全員が船を出るという行為を実行することが要求される。",
     "皆様には退船の実施をお願い申し上げたいと思います。"
    ],
    "correctIndex": 1,
    "explanation": "Bは切迫した命令のリズムです。A・Cは受動と名詞化で迫力がなく、Dは丁寧すぎて緊急の命令になりません。"
   },
   {
    "id": "ja-tone-1",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "小説・上司と部下",
    "passage": "部下が数字を間違えた企画書を出した。上司は書類を閉じ、静かに返した。",
    "prompt": "角を立てずにやり直しを命じる言い方はどれですか。",
    "options": [
     "こんな間違い、ありえないよ。",
     "この数字、もう一度見てもらえる？ 明日の朝、続きを話そう。",
     "君は仕事ができないね。",
     "本当に読んだのか？"
    ],
    "correctIndex": 1,
    "explanation": "Bはミスを数字に限定し、期限を示して関係を壊さずにやり直させます。A・Cは人格を攻撃し、Dは皮肉で責任を問いただしています。"
   },
   {
    "id": "ja-tone-2",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "漫画・反省の台詞",
    "prompt": "自然で誠実な謝罪はどれですか。",
    "options": [
     "私はその行為を実行したことについて謝罪を送ります。",
     "ごめん、俺が悪かった。",
     "私の側に非が存在することを認めます。",
     "申し訳ないという気持ちを持っています。"
    ],
    "correctIndex": 1,
    "explanation": "Bは短く、責任を自分の側に引き受けています。A・C・Dは謝罪を「送る」「認める」「持つ」と名詞化し、誠実さより事務的な距離を感じさせます。"
   },
   {
    "id": "ja-tone-3",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "小説・相手の意図を探る",
    "passage": "真衣は、目の前の男が手紙を盗んだと知っている。それでも茶を注ぎ、穏やかな声で言った。",
    "prompt": "責めずに探る言い方はどれですか。",
    "options": [
     "もう一杯どうぞ。家まで遠いでしょう？",
     "私の手紙、持ってるよね？",
     "あなたのポケットの手紙は何？",
     "私が知らないと思ってる？"
    ],
    "correctIndex": 0,
    "explanation": "Aは帰り道と時間を話題にして、相手がどこから来たかを探ります。B・Cは盗みを直接示し、Dは対決の言い方です。"
   },
   {
    "id": "ja-tone-4",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "漫画・姉妹の口論",
    "passage": "姉は「好きにすれば」と言って背を向けた。しかし、その場を離れなかった。",
    "prompt": "仲直りへの第一歩として自然な言い方はどれですか。",
    "options": [
     "わかった、姉ちゃんが悪かった。続きを話そう。",
     "姉ちゃんはいつも私の気持ちを分かってくれない。",
     "姉ちゃんは偉いね。もういいよ。",
     "勝手にして。私も知らない。"
    ],
    "correctIndex": 0,
    "explanation": "Aは自分から折れて会話を再開し、背を向けたのに去らなかった姉の態度と響き合います。B・Cは皮肉で、Dはさらに撤退しています。"
   },
   {
    "id": "ja-tone-5",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "小説・喪失の場面",
    "passage": "「お体を大切に」と声をかけられた。彼はうなずいたが、目は扉のほうを見たままだった。",
    "prompt": "悲しみで麻痺している人物らしい礼の言い方はどれですか。",
    "options": [
     "大丈夫です。ありがとう。",
     "はい……来てくださって、ありがとうございます。",
     "心配しないでください。",
     "ありがとう。もう帰ってください。"
    ],
    "correctIndex": 1,
    "explanation": "Bは途切れと、来てくれたことだけへの反応で、まだ感情を処理できていない状態に合います。A・Cは安心させるのが滑らかすぎ、Dは追い返す響きです。"
   },
   {
    "id": "ja-tone-6",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "漫画・悪役の誘い",
    "passage": "男は箱を机に置き、笑った。「私を信じていい。私はこれまで誰からも何も奪ったことがない。」",
    "prompt": "語り手の疑いを表す文はどれですか。",
    "options": [
     "その言葉はとても信頼できるものに聞こえた。",
     "その台詞は滑らかすぎて、鏡の前で練習したように聞こえた。",
     "彼は善人だ。間違いない。",
     "彼の優しい笑顔を見て、私は信じることにした。"
    ],
    "correctIndex": 1,
    "explanation": "Bは「滑らかすぎる」「練習したよう」という細部で、言葉の信用を疑わせます。A・C・Dは語り手がそのまま信じていることになり、場面の緊張が消えます。"
   },
   {
    "id": "ja-tone-7",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "NOVEL",
    "context": "小説・呼称の変化",
    "passage": "最初から林は彼女を「君」と呼んでいた。彼女が元恋人の名を口にした瞬間、彼は「あなた」と言い直した。",
    "prompt": "呼称の変化が最も強く示すものはどれですか。",
    "options": [
     "林は礼儀を重んじるようになった。",
     "林は嫉妬し、距離を取ることで主導権を取り戻そうとしている。",
     "林は彼女の名前を忘れた。",
     "林は謝罪するために丁寧な口調に変えた。"
    ],
    "correctIndex": 1,
    "explanation": "ここでの「あなた」は丁寧さではなく距離を作る呼び方です。元恋人の名を聞いた直後に切り替わるため、嫉妬と主導権の奪い返しが最も自然に読み取れます。"
   },
   {
    "id": "ja-tone-8",
    "language": "ja",
    "group": "TONE_CONTEXT",
    "format": "COMIC",
    "context": "漫画・別れ際の約束",
    "passage": "「行って。待ってるから」と彼女は笑った。けれど、袖を握る指には力が入っていた。",
    "prompt": "彼女が本当に言いたいことに最も近いのはどれですか。",
    "options": [
     "いつまでも待つから、安心して行って。",
     "行かないで。でも、それは言わない。",
     "待つけれど、あなたも約束して。",
     "もう何も聞きたくない。"
    ],
    "correctIndex": 1,
    "explanation": "袖を握る指の力が、笑顔と「行って」に反しています。Aは言葉の繰り返し、Cは本文にない条件、Dは怒りに寄りすぎています。"
   },
   {
    "id": "ja-read-1",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・人が去った直後の部屋",
    "passage": "部屋にはまだ煙草の匂いが残っていた。机の上の茶碗には飲み殻だけがあったが、器の縁はまだ温かかった。椅子の背にかけてあった上着は消え、空のハンガーだけが揺れていた。外では、階段を下りる足音が今しがた止んだ。",
    "prompt": "誰かがつい先ほど立ち去ったことを最も直接示すのはどれですか。",
    "options": [
     "煙草の匂い",
     "茶碗の縁がまだ温かいこと",
     "ハンガーが揺れていること",
     "足音が止んだこと"
    ],
    "correctIndex": 1,
    "explanation": "茶碗の縁の温かさは、直前に人が触れたという物理的な証拠です。煙草の匂いは長く残り、ハンガーや足音は退出を示しても経過時間までは示しません。",
    "readingSeconds": 36
   },
   {
    "id": "ja-read-2",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・母と少年",
    "passage": "母が「大丈夫？」と聞いた。少年は「平気」と言って、靴ひもを結び直した。ひもはさっきから結ばれていた。彼はもう一度、もう一度と結び続け、母が目をそらすまでやめなかった。",
    "prompt": "靴ひもを何度も結び直す行動は何を表していますか。",
    "options": [
     "急いでいる。",
     "目を合わせず、感情を隠そうとしている。",
     "靴ひもの結び方を知らない。",
     "母に助けてほしい。"
    ],
    "correctIndex": 1,
    "explanation": "ひもはすでに結ばれているため、結び直しは視線を避けるための行動です。母が目をそらすまで続ける点が、感情を悟られまいとする意志を示します。",
    "readingSeconds": 32
   },
   {
    "id": "ja-read-3",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・家族の夕食",
    "passage": "夕食の席で、家族は収穫のこと、種の値段のこと、これからの雨のことを話した。長男の名前だけは、誰も口にしなかった。母が皿を隣へ回し、途中で手を止めた。皿が机に置かれると、食卓は静かになった。",
    "prompt": "食卓が静まったのはなぜですか。",
    "options": [
     "収穫の話で揉めたから。",
     "長男の不在という、皆が避けている悲しみに触れたから。",
     "母が何をしていたか忘れたから。",
     "皿が重すぎたから。"
    ],
    "correctIndex": 1,
    "explanation": "安全な話題の列挙と、長男の名前だけが出ないことが家族の回避を示します。母の手が途中で止まり、その沈黙が避けていた喪失を食卓に引き込みます。",
    "readingSeconds": 38
   },
   {
    "id": "ja-read-4",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・教室の出席確認",
    "passage": "先生が十七番目の生徒の名前を呼んだ。誰も立たなかった。先生はもう一度、今度はゆっくり呼んだ。教室の後ろで、細い腕が少し上がって、すぐ下がった。先生はその腕を見てから出席簿に目を落とし、「欠席」と言った。",
    "prompt": "先生はなぜ「欠席」と記したのですか。",
    "options": [
     "腕が見えなかったから。",
     "目立つのを望まない生徒を、あえて呼ばないようにしたから。",
     "生徒は教室の外にいたから。",
     "出席簿の名前が間違っていたから。"
    ],
    "correctIndex": 1,
    "explanation": "先生は腕を見てから出席簿を見ています。腕が上がってすぐ下がるのは「呼ばないでほしい」という合図で、先生はそれを受けて欠席と記し、生徒を守っています。",
    "readingSeconds": 34
   },
   {
    "id": "ja-read-5",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・夜の門番",
    "passage": "門番は「門は夕暮れに閉める」と言った。旅人は暗くなってから着いた。門番は鍵を手に持ったまま、開けようとしなかった。「帰ったほうがいい」と言う。旅人が三歩も歩かないうちに、背後でかんぬきの外れる音がした。",
    "prompt": "門番の行動が示すものはどれですか。",
    "options": [
     "本当に追い返したい。",
     "一度試してから中に入れようとしている。",
     "鍵の場所を忘れている。",
     "別の誰かを待っている。"
    ],
    "correctIndex": 1,
    "explanation": "鍵はすでに手にあり、旅人が背を向けた直後に門が開きます。追い返す言葉は本心ではなく、旅人が引き下がるかどうかの試しです。",
    "readingSeconds": 40
   },
   {
    "id": "ja-read-6",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・祖父と二人の孫",
    "passage": "トゥおじいさんはポケットの硬貨を三度数えた。何度数えても足りない。しばらく動かず、それから市場へ行って小さな菓子袋を買った。家に帰ると二人の孫に菓子を分け、自分は水だけで夕食を済ませた。",
    "prompt": "菓子を買ったことが最も強く示すものはどれですか。",
    "options": [
     "数え方が分からない。",
     "自分の空腹より孫の喜びを優先している。",
     "実は金を持っている。",
     "隣人に見せたい。"
    ],
    "correctIndex": 1,
    "explanation": "三度数えても足りないことと水だけの夕食が厳しい暮らしを示します。その中で菓子を選ぶのは、自分の食事を犠牲にした意図的な優先です。",
    "readingSeconds": 36
   },
   {
    "id": "ja-read-7",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・仏壇の二つの茶碗",
    "passage": "仏壇に茶碗が二つあった。一つは空で、もう一つは山盛りだった。妻は座り、山盛りの茶碗を見つめてから、隣の湯呑みに湯を注いだ。「今日は忙しいのよ」と、誰もいない部屋に言った。外では雨が降り始めていた。",
    "prompt": "山盛りの茶碗と妻の言葉が暗示するものはどれですか。",
    "options": [
     "夫はもう食べた。",
     "帰らない人のために席を用意している。",
     "ご飯を作りすぎた。",
     "夫は別の部屋で寝ている。"
    ],
    "correctIndex": 1,
    "explanation": "仏壇と手つかずの供え物が、亡くなった人への席であることを示します。「今日は忙しいのよ」は、戻らない人に向けた優しい言い訳です。",
    "readingSeconds": 34
   },
   {
    "id": "ja-read-8",
    "language": "ja",
    "group": "READING_INFERENCE",
    "format": "NOVEL",
    "context": "小説・傷跡と昔の名前",
    "passage": "男が入ってきたとき、彼は私の顔より先に、首の傷跡を見た。それから笑って、昔の名前で私を呼んだ。その名前を、この街の誰にも話したことはなかった。",
    "prompt": "最も強く暗示されていることはどれですか。",
    "options": [
     "彼は傷の治療をした医者だ。",
     "彼は私の過去を知っている。",
     "彼は私を別人と間違えている。",
     "私は自分の名前を忘れている。"
    ],
    "correctIndex": 1,
    "explanation": "傷跡を先に見てから、この街の誰も知らない昔の名前で呼ぶ。この二つが重なり、彼が過去から私を知っていることを示します。医者なら傷は知っても、その名前までは知らないはずです。",
    "readingSeconds": 30
   },
   {
    "id": "ja-idiom-1",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・忙しさ",
    "prompt": "忙しくて、誰でもいいから手伝ってほしい状況を表す慣用句はどれですか。",
    "options": [
     "猫の手も借りたい",
     "猫をかぶる",
     "猫の額",
     "猫に小判"
    ],
    "correctIndex": 0,
    "explanation": "「猫の手も借りたい」は非常に忙しく、どんな助けでも欲しい状態です。「猫をかぶる」はおとなしく装う、「猫の額」は非常に狭い、「猫に小判」は価値が分からない人に物を与えることです。"
   },
   {
    "id": "ja-idiom-2",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・人脈",
    "prompt": "知り合いが多く、付き合いが広いことを表す言い方はどれですか。",
    "options": [
     "顔が広い",
     "顔が売れる",
     "顔を出す",
     "顔が立つ"
    ],
    "correctIndex": 0,
    "explanation": "「顔が広い」は人脈が広いことです。「顔が売れる」は有名になる、「顔を出す」は出席する、「顔が立つ」は面子が保たれることです。"
   },
   {
    "id": "ja-idiom-3",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・仕事中の無駄話",
    "prompt": "仕事中に無駄話をして時間を潰すことを表す慣用句はどれですか。",
    "options": [
     "油を売る",
     "油を注ぐ",
     "油が乗る",
     "油を絞る"
    ],
    "correctIndex": 0,
    "explanation": "「油を売る」は仕事の途中で無駄話をして怠けることです。「油を注ぐ」は勢いを増す、「油が乗る」は調子が出る、「油を絞る」は厳しく叱ることです。"
   },
   {
    "id": "ja-idiom-4",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・ためらい",
    "prompt": "決断できずにためらうことを表す慣用句はどれですか。",
    "options": [
     "二の足を踏む",
     "二の腕を振るう",
     "二枚舌を使う",
     "二階から目薬"
    ],
    "correctIndex": 0,
    "explanation": "「二の足を踏む」は次の一歩を踏み出せずにためらうことです。「二枚舌」は矛盾したことを言う、「二階から目薬」は遠回しで効果が薄いことのたとえです。"
   },
   {
    "id": "ja-idiom-5",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・過去の恨み",
    "prompt": "過去の恨みや出来事をなかったことにすることを表す慣用句はどれですか。",
    "options": [
     "水に流す",
     "水を差す",
     "水を得た魚",
     "水の泡になる"
    ],
    "correctIndex": 0,
    "explanation": "「水に流す」は過去のことを帳消しにする意味です。「水を差す」は邪魔をする、「水を得た魚」は生き生きする、「水の泡になる」は努力が無駄になることです。"
   },
   {
    "id": "ja-idiom-6",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "慣用句・率直な話し合い",
    "prompt": "本心を隠さず率直に話すことを表す慣用句はどれですか。",
    "options": [
     "腹を割る",
     "腹を立てる",
     "腹が黒い",
     "腹に据えかねる"
    ],
    "correctIndex": 0,
    "explanation": "「腹を割る」は隠し事をせず本音で話すことです。「腹を立てる」は怒る、「腹が黒い」は心が悪い、「腹に据えかねる」は我慢できないことです。"
   },
   {
    "id": "ja-idiom-7",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "表現・職場の本音と建前",
    "prompt": "職場で「本音と建前」が意味するものはどれですか。",
    "options": [
     "内心の願いと、言いにくいので黙ること",
     "本当の気持ちと、外に見せる立場上の態度",
     "上司の意見と部下の意見",
     "日本語と外国語の使い分け"
    ],
    "correctIndex": 1,
    "explanation": "本音は内心の本当の気持ち、建前は社会や立場に合わせて表に出す態度です。単なる沈黙や上下関係、言語の違いではありません。"
   },
   {
    "id": "ja-idiom-8",
    "language": "ja",
    "group": "IDIOM_GENRE",
    "format": "NOVEL",
    "context": "物語用語・伏線",
    "prompt": "物語用語「伏線」の説明として正しいものはどれですか。",
    "options": [
     "後の展開を示唆するために前もって置かれる手がかり",
     "読者を驚かせるための唐突な展開",
     "登場人物の心情を説明する地の文",
     "章の最後に置かれる広告"
    ],
    "correctIndex": 0,
    "explanation": "伏線は後の展開や結末に備えて前もって置かれる手がかりです。唐突な展開や心情説明、広告とは異なります。"
   }
  ]
 }
}
