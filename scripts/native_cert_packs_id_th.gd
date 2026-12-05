extends RefCounted

# Gói ngữ liệu NATIVE — Indonesia (id) và Thái Lan (th).
# Mỗi ngôn ngữ: 10 tình huống Nhóm A, 10 tình huống Nhóm B, 10 hồ sơ Nhóm C
# (5 NOVEL + 5 COMIC) chấm bằng Structured Rubric 3 tiêu chí x 5 điểm.
# 100% văn bản; không audio, không phát INK.

const B := preload("res://scripts/native_cert_pack_builder.gd")


static func build() -> Dictionary:
	return {"id": _id(), "th": _th()}


static func _id() -> Dictionary:
	var prompts := B.prompts(
		"Kalimat mana yang benar dan wajar dalam bahasa Indonesia terbitan?",
		"Kalimat mana yang mengandung kesalahan tata bahasa atau ejaan?",
		"Baris mana yang sesuai dengan nada, ungkapan, dan sapaan adegan ini?",
		"Baris mana yang merusak nada, ungkapan, atau sistem sapaan?",
		"Nilai kutipan ini dengan rubrik terstruktur tiga kriteria.",
		"Draf editor, belum sepenuhnya diperiksa terhadap naskah sumber: ",
		"Draf editor hanya mendapat nilai sebagian pada kriteria yang ditandai; kriteria lain tetap sesuai rubrik.",
		[
			B.rubric("grammar", "Tata bahasa & kosakata asli", "Seberapa tepat tata bahasa, ejaan, dan kosakata bahasa ini?", ["Kesalahan yang mengubah makna", "Hanya salah kecil", "Tepat dan wajar"]),
			B.rubric("natural", "Suara & dialog alami", "Seberapa alami prosa atau dialog komik ini?", ["Kaku atau terasa mesin", "Terbaca tetapi tidak rata", "Alami dan idiomatis"]),
			B.rubric("context", "Kesesuaian konteks", "Seberapa cocok kutipan ini dengan adegan dan genrenya?", ["Register atau adegan salah", "Sebagian cocok", "Cocok dengan adegan dan genre"]),
		]
	)
	return {
		"prompts": prompts,
		"core": [
			B.core("mt", "Jejak terjemahan mesin", "machine_translation", "Novel · surat di meja dapur", "Ia membaca surat itu dua kali sebelum menjawab.", "Surat itu dibaca dua kali olehnya sebelum jawabannya diberikan.", "Ia melakukan pembacaan surat itu sebanyak dua kali sebelum memberikan jawaban.", "Sebelum momen menjawab, dua pembacaan surat telah diselesaikan olehnya.", "A adalah kalimat aktif yang lugas; B–D menumpuk pasif dan nominalisasi, ciri terjemahan mesin yang harus ditolak penyunting asli."),
			B.core("layer", "Lapisan bahasa yang dinyatakan", "language_layer", "Bab dinyatakan berbahasa Indonesia, aplikasi berbahasa Vietnam", "Pasar tutup ketika lampu terakhir padam.", "Khu chợ đóng cửa khi ngọn đèn cuối cùng tắt.", "最后一盏灯熄灭时，市场就关门了。", "Pasar tutup ketika ngọn đèn cuối cùng tắt.", "Penyuntingan mengikuti bahasa naskah yang dinyatakan (Indonesia), bukan appLanguage; terjemahan antarmuka atau baris campuran tidak menggantikan teks."),
			B.core("spell", "Ejaan", "", "Novel · jalan setelah hujan", "Trotoar berkilau di bawah lampu jalan.", "Trotar berkilau di bawah lampu jalan.", "Trotoar berkilau di bawah lampu jalann.", "Trotoar berkilau di bawah lampu jalannya.", "“Trotoar” dan “lampu jalan” adalah ejaan baku; B–D salah huruf atau menambah akhiran yang mengubah frasa."),
			B.core("passive", "Kalimat pasif di-", "", "Novel · sepucuk surat di laci", "Surat itu ditulis dengan tangan.", "Surat itu menulis dengan tangan.", "Surat itu di tulis dengan tangan.", "Surat itu ditulisi dengan tangan.", "Pasif orang ketiga memakai awalan di- yang ditulis serangkai; B salah diatesis, C salah pisah, D memakai akhiran -i yang mengubah makna."),
			B.core("aspect", "Kala dan aspek", "", "Novel · pelabuhan pagi", "Ketika kami tiba, kapal feri sudah berangkat.", "Ketika kami tiba, kapal feri sudah berangkatkan.", "Ketika kami tiba, kapal feri telah berangkatkan.", "Ketika kami tiba, kapal feri berangkat sudah.", "“Sudah berangkat” menandai peristiwa yang lebih dulu; B–D memakai bentuk atau urutan yang tidak baku."),
			B.core("punc", "Tanda petik dialog", "", "Komik · dua baris dialog", "“Tunggu,” katanya. “Pintunya terbuka.”", "“Tunggu”, katanya. “Pintunya terbuka.”", "“Tunggu,” katanya “Pintunya terbuka.”", "“Tunggu,” katanya, “pintunya terbuka”.", "Koma berada di dalam tanda petik, kalimat berikut diawali huruf kapital, dan titik tetap di dalam petik."),
			B.core("comparative", "Perbandingan", "", "Novel · dua kakak beradik", "Ia lebih tinggi daripada kakaknya.", "Ia lebih tinggi dari kakaknya.", "Ia lebih tinggi dari pada kakaknya.", "Ia lebih tinggi kepada kakaknya.", "Bentuk baku perbandingan adalah “lebih … daripada”; B lisan, C salah pisah, D salah preposisi."),
			B.core("causal", "Konjungsi sebab", "", "Novel · hujan di sore hari", "Ia pulang lebih awal karena hujan deras.", "Ia pulang lebih awal karena hujan yang deras.", "Ia pulang lebih awal disebabkan karena hujan deras.", "Ia pulang lebih awal gara-gara karena hujan deras.", "“Karena” langsung diikuti klausa; B mengubahnya jadi frasa, C dan D menumpuk dua penanda sebab."),
			B.core("transitive", "Keber- dan kean-", "", "Novel · halaman rumah", "Daun-daun berguguran di halaman.", "Daun-daun menggugurkan di halaman.", "Daun-daun digugurkan di halaman.", "Daun-daun gugurkan di halaman.", "“Berguguran” menyatakan proses alami tanpa pelaku; B–D memakai bentuk transitif yang menuntut objek atau pelaku."),
			B.core("numeral", "Numeralia dan penggolongan", "", "Novel · lomba di sekolah", "Tiga siswa mengikuti lomba itu.", "Tiga orang siswa-siswa mengikuti lomba itu.", "Tiga orangnya siswa mengikuti lomba itu.", "Tiga buah siswa mengikuti lomba itu.", "Numeralia langsung diikuti nomina tanpa penggolong atau pengulangan; B–D berlebihan atau memakai penggolong yang salah."),
		],
		"nuance": [
			B.core("honorific", "Sistem sapaan", "native_bypass", "Komik · pramuniaga muda melayani pelanggan lanjut usia", "Apakah perlu saya bawakan tas itu ke mobil, Nyonya?", "Heh, mau dibawa ke mobil atau tidak?", "Minggir, Nyonya, saya sibuk.", "Beri saya tasnya, perempuan.", "Sapaan “Nyonya” dan tawaran sopan menjaga rasa hormat; B–D menghapus sapaan atau menghina, yang menggugurkan bukti penguasaan bahasa asli."),
			B.core("idiom", "Ungkapan tetap", "", "Novel · seorang detektif menolak jalan pintas", "Ia tidak mau mencari jalan pintas, bukan untuk kasus ini.", "Ia tidak mau mencari pintu pendek, bukan untuk kasus ini.", "Ia tidak mau memotong jalan pintas, bukan untuk kasus ini.", "Ia tidak mau mencari jalan yang pintas, bukan untuk kasus ini.", "“Jalan pintas” adalah ungkapan tetap; B–D mengganti atau menyisipkan kata sehingga maknanya rusak."),
			B.core("irony", "Nada dan ironi", "", "Novel · makan malam yang tegang", "“Bagus sekali,” katanya sambil meletakkan piring agak terlalu keras.", "“Bagus sekali,” katanya sambil meletakkan piring dengan lembut.", "“Ini kabar bagus,” katanya dengan gembira.", "“Bagus sekali,” katanya lalu meminta garam.", "Kata pendek dan gerakan yang terlalu keras membawa ironi; B–D meratakannya atau membantahnya."),
			B.core("register", "Register surat resmi", "", "Novel · surat kepada pengelola gedung", "Saya menulis untuk meminta perbaikan pipa air minggu ini.", "Hei, perbaiki pipanya sekarang.", "Saya menulis supaya kamu memperbaiki pipa minggu ini.", "Pipa air harus diperbaiki oleh Anda.", "Surat resmi memakai “Saya … Anda” dan kalimat permintaan yang utuh; B–D memakai sapaan akrab, perintah, atau pasif kaku."),
			B.core("pronoun", "Rujukan pronomina", "", "Novel · setelah pemakaman", "Mereka saling membantu ketika salah satu dari mereka sakit.", "Mereka saling membantu ketika salah satu dari mereka sakitnya.", "Mereka saling membantu ketika salah satu dari kita sakit.", "Mereka saling membantu ketika salah satu dari kamu sakit.", "Pronomina harus tetap pada orang ketiga jamak; B–D mengubah rujukan atau menambah akhiran."),
			B.core("condolence", "Ungkapan belasungkawa", "", "Novel · keluarga yang berduka", "Turut berduka cita atas kepergian beliau.", "Dia mati, ya sudah.", "Jangan sedih, semua juga mati.", "Ikut sedih, dia meninggal ya.", "Belasungkawa memakai bentuk hormat “turut berduka cita” dan “beliau”; B–D kasar atau meremehkan kehilangan."),
			B.core("polite", "Permintaan sopan", "", "Novel · meminjam pena di ruang rapat", "Maaf, bolehkah saya meminjam pena Anda sebentar?", "Pinjam penanya, ya.", "Kasih pena, cepat.", "Pena Anda saya pinjam sekarang.", "Permintaan kepada orang yang belum akrab memakai “maaf” dan “bolehkah”; B–D terdengar memerintah."),
			B.core("refusal", "Penolakan halus", "", "Komik · undangan mendadak", "Sepertinya saya tidak bisa ikut malam ini.", "Tidak, jangan tanya lagi.", "Saya tidak ikut, sudah.", "Saya tidak akan ikut, titik.", "Penolakan halus memakai “sepertinya” dan alasan yang lembut; B–D memutus percakapan secara kasar."),
			B.core("kinship", "Sapaan kekerabatan", "", "Komik · anak berbicara kepada ayahnya", "Pak, apakah Bapak sudah makan?", "Pak, apakah kamu sudah makan?", "Bapak, apakah dia sudah makan?", "Pak, apa Bapak sudah makan.", "Sapaan “Pak” harus konsisten dengan “Bapak”, bukan “kamu” atau orang ketiga; D juga kehilangan tanda tanya."),
			B.core("narration", "Register narasi", "", "Novel · di depan pintu", "Ia benar-benar tidak tahu harus berkata apa.", "Dia bingung banget mau bilang apa.", "Dia nggak tau harus ngomong apa.", "Dia sama sekali nggak tahu mau ngomong apa.", "Narasi sastra memakai ragam baku; B–D memakai ragam percakapan yang mengubah suara penutur."),
		],
		"dossiers": [
			B.dossier("n1", "NOVEL", "Hujan di stasiun", "Kereta kembali terlambat. Ia berdiri di bawah kanopi, menghitung tetes air yang lolos dari talang, dan berkata pada dirinya bahwa ia tidak menunggu siapa pun.", "Naskah asli diperiksa baris demi baris: tiga kalimat, tanpa kesalahan ejaan, ritme rata.", "Sintaksis benar, prosa wajar, dan cocok dengan adegan stasiun; ketiga kriteria terpenuhi.", "mengganti “kanopi” dengan “atap”", [1, 2, 2]),
			B.dossier("n2", "NOVEL", "Dapur tengah malam", "Ia membuka lemari es, menutupnya lagi, lalu duduk tanpa menyalakan lampu. Jam di atas kompor menunjukkan pukul dua lewat sepuluh.", "Dua kalimat, kala konsisten, tanpa kesalahan.", "Kala terjaga, ritme wajar, dan cocok dengan malam tanpa tidur.", "mengubah “menutupnya” menjadi “menutup” sehingga rujukan objek hilang", [1, 2, 2]),
			B.dossier("n3", "NOVEL", "Surat dari pesisir", "Surat itu berbau garam samar. Ia membacanya sekali, melipatnya dengan hati-hati, lalu menyimpannya ke laci bersama surat-surat lain.", "Naskah asli; kosakata tepat, tanpa kesalahan.", "Tata bahasa tepat, suara wajar, dan cocok dengan surat yang disimpan.", "mengganti “samar” dengan “samar-samar sekali”", [2, 1, 2]),
			B.dossier("n4", "NOVEL", "Toko buku tua", "Debu melayang di cahaya jendela. Sepanjang pagi tak ada yang membeli, dan pemilik toko tampaknya tidak buru-buru mengubah itu.", "Naskah asli; kalimat majemuk benar, suara kering dan tenang.", "Kalimat benar, nada wajar, dan cocok dengan toko yang sepi.", "menambahkan “sekali” pada “tidak buru-buru”", [2, 2, 1]),
			B.dossier("n5", "NOVEL", "Salju di pelabuhan", "Pelabuhan ditutup sebelum tengah hari. Menjelang malam, desa itu kehilangan jalan, lampu, dan kesabarannya.", "Naskah asli; deret “kehilangan… kehilangan…” disengaja.", "Deret sejajar benar, ritme meninggi, dan cocok dengan desa yang terisolasi.", "menghapus satu “kehilangan” sehingga deretnya patah", [2, 2, 1]),
			B.dossier("c1", "COMIC", "Duel", "— Keluarkan senjatamu dulu.\n— Tidak. Aku hanya menggerakkan tangan.", "Naskah asli; dialog pendek, tanda pisah benar.", "Ragam percakapan wajar, tanda baca benar, dan cocok dengan adegan duel.", "mengubah “Aku hanya menggerakkan tangan.” menjadi “Saya melakukan pergerakan tangan saja.”", [2, 1, 2]),
			B.dossier("c2", "COMIC", "Kejar-kejaran di atap", "— Lompat!\n— Aku tidak bisa menyeberang!\n— Kau tidak punya pilihan!", "Naskah asli; tiga irama dialog, tanpa kesalahan.", "Kalimat pendek mempercepat ritme, wajar, dan cocok dengan pengejaran.", "mengubah “Aku tidak bisa menyeberang!” menjadi “Saya tidak memiliki kemampuan untuk menyeberang!”", [2, 1, 2]),
			B.dossier("c3", "COMIC", "Pengakuan", "— Aku berbohong padamu.\n— Tentang apa?\n— Tentang semua yang penting.", "Naskah asli; tiga baris, nada serius.", "Tata bahasa benar, dialog wajar, dan cocok dengan puncak pengakuan.", "mengubah “Tentang semua yang penting.” menjadi “Mengenai seluruh hal yang penting.”", [2, 2, 1]),
			B.dossier("c4", "COMIC", "Lapak pasar", "— Yang merah berapa?\n— Untukmu? Setengah harga.\n— Jangan meremehkanku. Aku bayar penuh.", "Naskah asli; ragam pasar, tanda dialog benar.", "Wajar, nada tawar-menawar tepat, dan cocok dengan pasar.", "mengubah “Jangan meremehkanku.” menjadi “Mohon jangan melakukan peremehan terhadap saya.”", [2, 1, 2]),
			B.dossier("c5", "COMIC", "Panel terakhir", "— Jadi sudah selesai?\n— Sudah.\n— ...Kalau begitu sampai jumpa di sisi sana.", "Naskah asli; elipsis dan ritme pendek disengaja.", "Ritme pendek, tanda baca benar, dan cocok dengan penutup cerita.", "menghapus elipsis dan memanjangkan baris terakhir", [2, 2, 1]),
		],
	}

static func _th() -> Dictionary:
	var prompts := B.prompts(
		"ประโยคใดถูกต้องและเป็นธรรมชาติในงานเขียนภาษาไทย?",
		"ประโยคใดมีข้อผิดพลาดทางไวยากรณ์หรือการสะกด?",
		"บทใดเหมาะสมกับน้ำเสียง สำนวน และคำเรียกในฉากนี้?",
		"บทใดทำลายน้ำเสียง สำนวน หรือระบบคำเรียก?",
		"ให้คะแนนข้อความนี้ด้วยรูบริกโครงสร้างสามเกณฑ์",
		"ฉบับร่างของบรรณาธิการ ยังตรวจไม่ครบกับต้นฉบับ: ",
		"ฉบับร่างได้คะแนนบางส่วนเฉพาะเกณฑ์ที่ทำเครื่องหมาย เกณฑ์อื่นยังตรงกับรูบริก",
		[
			B.rubric("grammar", "ไวยากรณ์และคำศัพท์เจ้าของภาษา", "ไวยากรณ์ การสะกด และคำศัพท์แม่นยำเพียงใด", ["ผิดจนความหมายเปลี่ยน", "ผิดเล็กน้อยเท่านั้น", "ถูกต้องและเป็นธรรมชาติ"]),
			B.rubric("natural", "น้ำเสียงและการสนทนาที่เป็นธรรมชาติ", "ร้อยแก้วหรือบทสนทนาเป็นธรรมชาติเพียงใด", ["แข็งหรือเหมือนเครื่องแปล", "อ่านได้แต่ไม่สม่ำเสมอ", "เป็นธรรมชาติและใช่สำนวน"]),
			B.rubric("context", "ความเหมาะกับบริบท", "ข้อความนี้เข้ากับฉากและแนวเพียงใด", ["ระดับภาษาหรือฉากผิด", "เหมาะบางส่วน", "เหมาะกับฉากและแนว"]),
		]
	)
	return {
		"prompts": prompts,
		"core": [
			B.core("mt", "ร่องรอยการแปลด้วยเครื่อง", "machine_translation", "นวนิยาย · จดหมายบนโต๊ะในครัว", "เธออ่านจดหมายนั้นสองครั้งก่อนจะตอบ", "จดหมายนั้นถูกอ่านสองครั้งโดยเธอก่อนการตอบของเธอ", "เธอได้ทำการอ่านจดหมายนั้นเป็นจำนวนสองครั้งก่อนที่จะให้คำตอบ", "ก่อนช่วงเวลาของการตอบ การอ่านจดหมายสองครั้งได้ถูกทำให้เสร็จโดยเธอ", "A เป็นประโยคกรรตุวาจกที่ตรงไปตรงมา B–D ซ้อนวาจกกรรมและการเปลี่ยนคำกริยาเป็นคำนาม ซึ่งเป็นรอยแปลเครื่องที่บรรณาธิการเจ้าของภาษาต้องปฏิเสธ"),
			B.core("layer", "ชั้นภาษาที่ประกาศไว้", "language_layer", "บทที่ระบุว่าเป็นภาษาไทย แต่แอปตั้งเป็นภาษาเวียดนาม", "ตลาดปิดเมื่อไฟดวงสุดท้ายดับลง", "Khu chợ đóng cửa khi ngọn đèn cuối cùng tắt.", "最后一盏灯熄灭时，市场就关门了。", "ตลาดปิดเมื่อ ngọn đèn cuối cùng tắt", "การตรวจใช้ภาษาที่ต้นฉบับประกาศไว้ (ไทย) ไม่ใช่ appLanguage คำแปลอินเทอร์เฟซหรือบรรทัดผสมแทนข้อความต้นฉบับไม่ได้"),
			B.core("spell", "การสะกด", "", "นวนิยาย · ถนนหลังฝนตก", "ทางเท้าเป็นประกายใต้แสงไฟถนน", "ทางเท่าเป็นประกายใต้แสงไฟถนน", "ทางเท้าเป็นปรกายใต้แสงไฟถนน", "ทางเท้าเป็นประกายใต้แสงไฟถนนน์", "“ทางเท้า” และ “ประกาย” สะกดตามมาตรฐาน B–D สลับสระหรือเติมพยัญชนะเกิน"),
			B.core("classifier", "ลักษณนาม", "", "นวนิยาย · ห้องสมุดยามเช้า", "นักเรียนสามคนเดินเข้าไปในห้องสมุด", "นักเรียนสามอันเดินเข้าไปในห้องสมุด", "นักเรียนสามตัวเดินเข้าไปในห้องสมุด", "นักเรียนสามเล่มเดินเข้าไปในห้องสมุด", "นักเรียนใช้ลักษณนาม “คน”; B–D ใช้ลักษณนามของสิ่งของ สัตว์ หรือหนังสือ"),
			B.core("aspect", "กาลและลักษณะการณ์", "", "นวนิยาย · ท่าเรือยามเช้า", "เมื่อเราไปถึง เรือได้ออกไปแล้ว", "เมื่อเราไปถึง เรือได้ออกไปกำลัง", "เมื่อเราไปถึง เรือกำลังออกไปแล้ว", "เมื่อเราไปถึง เรือจะออกไปแล้ว", "“ได้…แล้ว” บอกเหตุที่เกิดก่อน; B–D วางคำบอกกาลซ้อนกันจนเหตุการณ์ขัดกัน"),
			B.core("order", "ลำดับคำขยาย", "", "นวนิยาย · ร้านหนังสือใกล้บ้าน", "เขาซื้อหนังสือเล่มที่น่าสนใจจากร้านใกล้บ้าน", "เขาซื้อหนังสือที่น่าสนใจเล่มจากร้านใกล้บ้าน", "เขาซื้อน่าสนใจหนังสือเล่มจากร้านใกล้บ้าน", "เขาซื้อหนังสือเล่มน่าสนใจที่จากร้านใกล้บ้าน", "ลักษณนาม “เล่ม” ตามหลังคำว่า “หนังสือ” และคำขยาย “ที่น่าสนใจ” ตามหลังลักษณนาม; B–D สลับจนผิดไวยากรณ์"),
			B.core("conjunction", "คำเชื่อม", "", "นวนิยาย · ฝนตกหนักตอนเช้า", "ถึงแม้ฝนจะตกหนัก เขาก็ยังไปทำงานตรงเวลา", "แม้ว่าฝนจะตกหนัก แต่เขาจึงยังไปทำงานตรงเวลา", "ถึงแม้ฝนจะตกหนัก เขาก็ยังไปทำงานตรงเวลาไหม", "เพราะฝนตกหนัก เขาก็ยังไปทำงานตรงเวลา", "“ถึงแม้…ก็” จับคู่กัน; B ใช้ “แต่…จึง” ปนกัน C เติมคำถาม และ D ใช้เหตุผลผิด"),
			B.core("benefactive", "คำบุพบทแสดงผู้รับ", "", "นวนิยาย · อาหารเช้าในบ้าน", "แม่ทำอาหารให้ฉันทุกเช้า", "แม่ทำอาหารแก่ฉันทุกเช้า", "แม่ทำอาหารต่อฉันทุกเช้า", "แม่ทำอาหารกับฉันทุกเช้า", "“ให้” บอกผู้รับประโยชน์; “แก่” ใช้กับการให้อย่างเป็นทางการหรือถวายพระ ส่วน “ต่อ” และ “กับ” เปลี่ยนความสัมพันธ์"),
			B.core("superlative", "ขั้นสุด", "", "นวนิยาย · ร้านอาหารในเมือง", "นี่คือร้านอาหารที่อร่อยที่สุดในเมือง", "นี่คือร้านอาหารที่อร่อยมากที่สุดในเมือง", "นี่คือร้านอาหารที่ที่สุดอร่อยในเมือง", "นี่คือร้านอาหารอร่อยที่สุดในเมืองนี้มาก", "“ที่สุด” แสดงขั้นสุดเพียงคำเดียว; เติม “มาก” ซ้อนหรือวาง “ที่สุด” ผิดตำแหน่งตาม B–D"),
			B.core("locative", "คำบอกสถานที่", "", "นวนิยาย · ที่ทำงานของตัวละคร", "เขาทำงานอยู่ที่กรุงเทพฯ", "เขาทำงานอยู่กรุงเทพฯ", "เขาทำงานที่อยู่กรุงเทพฯ", "เขาทำงานอยู่ที่ในกรุงเทพฯ", "“อยู่ที่ + สถานที่” เป็นรูปมาตรฐาน; B ขาด “ที่” แบบภาษาพูด C กลายเป็นคำว่า “ที่อยู่” และ D ซ้อนบุพบท"),
		],
		"nuance": [
			B.core("honorific", "ระบบคำเรียก", "native_bypass", "การ์ตูน · พนักงานสาวรับใช้ลูกค้าสูงอายุ", "ให้ฉันช่วยถือกระเป๋าไปที่รถไหมคะ คุณป้า", "เฮ้ จะให้ยกไปรถไหม", "หลบไป ป้า ฉันยุ่ง", "ส่งกระเป๋ามา ผู้หญิง", "คำว่า “คุณป้า” กับ “คะ” รักษาความสุภาพ B–D ตัดคำเรียกหรือดูหมิ่น ซึ่งทำให้หลักฐานการเป็นเจ้าของภาษาตก"),
			B.core("idiom", "สำนวนคงที่", "", "นวนิยาย · นักสืบปฏิเสธทางลัด", "อย่าจับปลาสองมือ", "อย่าจับปลาสองตัว", "อย่าถือปลาสองมือ", "อย่าจับปลาสองข้าง", "“จับปลาสองมือ” เป็นสำนวนคงที่ B–D เปลี่ยนคำจนความหมายเสีย"),
			B.core("irony", "น้ำเสียงและการประชด", "", "นวนิยาย · มื้อเย็นที่ตึงเครียด", "“ดีจังเลย” เธอพูดพร้อมวางจานลงแรงเกินไปหน่อย", "“ดีจังเลย” เธอพูดพร้อมวางจานลงเบาๆ", "“ข่าวดีจริงๆ” เธอประกาศด้วยความดีใจจริง", "“ดีจังเลย” เธอพูดแล้วขอเกลือ", "คำสั้นๆ กับการวางจานแรงถือประชด B–D ทำให้แบนหรือขัดกัน"),
			B.core("register", "ระดับภาษาจดหมาย", "", "นวนิยาย · จดหมายถึงนิติบุคคลอาคาร", "ผมเขียนมาเพื่อขอให้ซ่อมท่อน้ำภายในสัปดาห์นี้", "เฮ้ ซ่อมท่อเดี๋ยวนี้", "ผมเขียนมาให้ซ่อมท่อน้ำสัปดาห์นี้", "ท่อน้ำต้องถูกซ่อมโดยคุณ", "จดหมายทางการใช้ “ผม…คุณ” และประโยคขอที่สมบูรณ์ B–D เป็นคำสั่งหรือกรรมวาจกแข็ง"),
			B.core("pronoun", "คำสรรพนามอ้างอิง", "", "นวนิยาย · หลังงานศพ", "แม่ของฉันไม่เคยเรียนขับรถ เธอเดินไปทุกที่", "แม่ของฉันไม่เคยเรียนขับรถ มันเดินไปทุกที่", "แม่ของฉันไม่เคยเรียนขับรถ พวกเขาเดินไปทุกที่", "แม่ของฉันไม่เคยเรียนขับรถ ฉันเดินไปทุกที่", "สรรพนามต้องอ้างถึง “แม่” B–D เปลี่ยนบุคคลหรือใช้คำที่ไม่ให้เกียรติ"),
			B.core("condolence", "คำแสดงความเสียใจ", "", "นวนิยาย · ครอบครัวที่ไว้ทุกข์", "ขอแสดงความเสียใจอย่างสุดซึ้งต่อครอบครัวของผู้เสียชีวิต", "เขาตายแล้ว อย่าเศร้า", "เสียใจด้วยนะ เขาตายแล้ว", "ไม่เป็นไรหรอก ทุกคนต้องตาย", "การแสดงความเสียใจใช้ถ้อยคำสำรวม B–D หยาบหรือลดทอนความสูญเสีย"),
			B.core("polite", "การขออย่างสุภาพ", "", "นวนิยาย · ขอยืมปากกาในห้องประชุม", "ขอโทษนะคะ ขอยืมปากกาของคุณสักครู่ได้ไหม", "ส่งปากกามาเดี๋ยวนี้", "ปากกาของคุณ ฉันจะยืม", "ปากกาของคุณฉันขอยืมตอนนี้", "การขอต่อคนไม่สนิทใช้ “ขอโทษ” และ “ได้ไหม” B–D เป็นคำสั่งหรือประโยคที่แข็ง"),
			B.core("refusal", "การปฏิเสธอย่างนุ่มนวล", "", "การ์ตูน · คำเชิญกระทันหัน", "ฉันคิดว่าคืนนี้ฉันคงไปไม่ได้", "ไม่ไป อย่าถามอีก", "ฉันไม่ไป จบ", "ฉันจะไม่ไปแน่นอน", "การปฏิเสธอย่างสุภาพใช้ “คิดว่า…คง” B–D ตัดบทอย่างแข็ง"),
			B.core("kinship", "คำเรียกญาติ", "", "การ์ตูน · ลูกพูดกับพ่อ", "คุณพ่อ ท่านรับประทานข้าวแล้วหรือยัง", "คุณพ่อ คุณกินข้าวแล้วหรือยัง", "คุณพ่อ เขากินข้าวแล้วหรือยัง", "คุณพ่อ กินข้าวหรือยัง", "คำเรียก “คุณพ่อ” ต้องคู่กับ “ท่าน” และ “รับประทาน” B–D ลดระดับหรือสลับบุรุษ"),
			B.core("narration", "ระดับภาษาของคำบรรยาย", "", "นวนิยาย · หน้าประตู", "เขาหยุดอยู่หน้าประตูครู่หนึ่งก่อนจะเคาะ", "เขาหยุดอยู่หน้าประตูแป๊บนึงก่อนเคาะ", "เขาหยุดอยู่หน้าประตูครู่หนึ่งก่อนจะเคาะๆ", "เขาหยุดอยู่หน้าประตูซักพักก่อนจะเคาะ", "คำบรรยายวรรณกรรมใช้ภาษามาตรฐาน B และ D เป็นภาษาพูด C ทำคำกริยาซ้ำจนเสียจังหวะ"),
		],
		"dossiers": [
			B.dossier("n1", "NOVEL", "ฝนที่สถานี", "รถไฟมาสายอีกแล้ว เธอยืนอยู่ใต้กันสาด นับหยดน้ำที่ลอดจากรางน้ำ และบอกกับตัวเองว่าเธอไม่ได้รอใคร", "ต้นฉบับตรวจทีละบรรทัด: สามประโยค ไม่มีที่ผิดการสะกด จังหวะสม่ำเสมอ", "ไวยากรณ์ถูก สำนวนเป็นธรรมชาติ และเข้ากับฉากสถานี ครบทั้งสามเกณฑ์", "เปลี่ยน “กันสาด” เป็น “หลังคา”", [1, 2, 2]),
			B.dossier("n2", "NOVEL", "ครัวเที่ยงคืน", "เขาเปิดตู้เย็น ปิดอีกครั้ง แล้วนั่งลงโดยไม่เปิดไฟ นาฬิกาเหนือเตาบอกเวลาสองนาฬิกาสิบนาที", "สองประโยค กาลสม่ำเสมอ ไม่มีที่ผิด", "กาลสม่ำเสมอ จังหวะเป็นธรรมชาติ และเข้ากับคืนที่นอนไม่หลับ", "เปลี่ยน “ปิดอีกครั้ง” เป็น “ปิด” ทำให้กรรมหาย", [1, 2, 2]),
			B.dossier("n3", "NOVEL", "จดหมายจากชายฝั่ง", "จดหมายนั้นมีกลิ่นเกลือจางๆ เธออ่านครั้งเดียว พับอย่างระมัดระวัง แล้วเก็บใส่ลิ้นชักรวมกับฉบับอื่นๆ", "ต้นฉบับ คำศัพท์แม่นยำ ไม่มีที่ผิด", "ไวยากรณ์ถูก น้ำเสียงเป็นธรรมชาติ และเข้ากับจดหมายที่เก็บไว้", "เปลี่ยน “จางๆ” เป็น “จางมากๆ”", [2, 1, 2]),
			B.dossier("n4", "NOVEL", "ร้านหนังสือเก่า", "ฝุ่นลอยอยู่ในแสงจากหน้าต่าง ตลอดเช้าไม่มีใครซื้อ และเจ้าของร้านดูเหมือนไม่รีบเปลี่ยนสิ่งนั้น", "ต้นฉบับ ประโยคซ้อนถูก น้ำเสียงแห้งและเบา", "ประโยคถูก น้ำเสียงเป็นธรรมชาติ และเข้ากับร้านที่เงียบ", "เติม “มาก” หลัง “ไม่รีบ”", [2, 2, 1]),
			B.dossier("n5", "NOVEL", "หิมะที่ท่าเรือ", "ท่าเรือปิดก่อนเที่ยง วันนั้นตอนเย็น หมู่บ้านนั้นสูญเสียถนน ไฟ และความอดทน", "ต้นฉบับ อนุกรม “สูญเสีย… สูญเสีย…” ตั้งใจให้ซ้ำ", "อนุกรมขนานถูก จังหวะเพิ่มขึ้น และเข้ากับหมู่บ้านที่ถูกตัดขาด", "ตัด “สูญเสีย” หนึ่งคำจนเสียจังหวะ", [2, 2, 1]),
			B.dossier("c1", "COMIC", "การประลอง", "— ชักอาวุธออกมาก่อน\n— ไม่ ฉันแค่ขยับมือ", "ต้นฉบับ ใช้ขีดกลางนำบทพูด บทสั้น", "ภาษาพูดเป็นธรรมชาติ เครื่องหมายถูก และเข้ากับฉากประลอง", "เปลี่ยน “ฉันแค่ขยับมือ” เป็น “ฉันเพียงดำเนินการเคลื่อนไหวของมือ”", [2, 1, 2]),
			B.dossier("c2", "COMIC", "ไล่ล่าบนหลังคา", "— กระโดดสิ!\n— ฉันข้ามไปไม่ได้!\n— เธอไม่มีทางเลือก!", "ต้นฉบับ สามจังหวะบทพูด ไม่มีที่ผิด", "ประโยคสั้นเร่งจังหวะ เป็นธรรมชาติ และเข้ากับการไล่ล่า", "เปลี่ยน “ฉันข้ามไปไม่ได้!” เป็น “ฉันไม่มีความสามารถในการข้ามไป!”", [2, 1, 2]),
			B.dossier("c3", "COMIC", "การสารภาพ", "— ฉันโกหกเธอ\n— เรื่องอะไร\n— เรื่องทุกอย่างที่สำคัญ", "ต้นฉบับ สามบรรทัด น้ำเสียงจริงจัง", "ไวยากรณ์ถูก บทพูดเป็นธรรมชาติ และเข้ากับจุดสุดยอดของการสารภาพ", "เปลี่ยน “เรื่องทุกอย่างที่สำคัญ” เป็น “เกี่ยวกับทุกประเด็นที่มีความสำคัญ”", [2, 2, 1]),
			B.dossier("c4", "COMIC", "แผงตลาด", "— ของแดงราคาเท่าไร\n— สำหรับเธอ? ครึ่งราคา\n— อย่าดูถูกฉัน ฉันจ่ายเต็ม", "ต้นฉบับ ภาษาตลาด เครื่องหมายบทพูดถูก", "เป็นธรรมชาติ น้ำเสียงต่อรองถูก และเข้ากับตลาด", "เปลี่ยน “อย่าดูถูกฉัน” เป็น “โปรดอย่ากระทำการดูหมิ่นต่อฉัน”", [2, 1, 2]),
			B.dossier("c5", "COMIC", "ช่องสุดท้าย", "— งั้นก็จบแล้ว?\n— จบแล้ว\n— ...งั้นพบกันอีกฝั่งนะ", "ต้นฉบับ จุดไข่ปลาและจังหวะสั้นตั้งใจ", "จังหวะสั้น เครื่องหมายถูก และเข้ากับบทส่งท้าย", "ลบจุดไข่ปลาและยืดบทสุดท้ายให้ยาว", [2, 2, 1]),
		],
	}