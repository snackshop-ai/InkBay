# INKBAY — Buku Putih

**Versi 2.0 — Desember 2026**

**Dokumen kanonis:** bahasa Inggris (`en`). Sebelas bahasa terpatri lainnya adalah terjemahan lengkap dari teks ini. Jika sebuah terjemahan dan dokumen ini berbeda, dokumen ini yang berlaku.

**Cakupan:** produk, mata uang, sistem escrow dan peninjauan, sistem bahasa, serta aturan operasional INKBAY.

**Yang berubah sejak v1.0:** edisi ini sesuai dengan klien yang dikirim. Perubahan utamanya adalah gerbang sensus moderator per bahasa dan antrean laporan tertunda, dewan blind dengan sif 24 jam, alasan laporan keempat `Other (self-written)`, alur laporan terjemahan, sesi evaluasi perekrutan (basis 200 INK, 2 INK per tinjauan, 10 hari), jendela banding 72 jam, dan sertifikat moderator satu bahasa.

---

## 0. Ringkasan Eksekutif

INKBAY adalah platform membaca dan berkarya untuk fiksi panjang, dibangun tepat di atas dua format konten: `NOVEL` (fiksi teks) dan `COMIC` (fiksi bergambar). Tidak ada lapisan audio dalam bentuk apa pun. Tidak ada narasi, tidak ada text-to-speech, tidak ada jalur unggah audio, tidak ada pemutar audio, dan tidak ada tombol dengar. Kontrak kontennya hanya teks dan seni berurutan.

INKBAY dibayar dengan Pi dan membukukan catatannya dalam INK pada kurs tetap **100 INK = 1 Pi**. INK bukan token platform dan tidak pernah dibagikan gratis. INK hanya tercipta saat Pi disetor (1 Pi menjadi 100 INK) dan hanya musnah saat INK ditarik (100 INK menjadi 1 Pi, dikurangi biaya jaringan 0.01 Pi). Tidak ada airdrop, tidak ada bonus selamat datang, tidak ada penambangan, tidak ada imbal hasil staking, dan tidak ada pencetakan hadiah. Setiap pengembalian dana, hadiah, pelepasan escrow, dan pembagian moderasi dibayar dari INK yang sudah ada di buku besar.

Aturan pendapatan bersifat publik dan tetap: **90% dari setiap pembukaan bab berbayar masuk ke sisi kreator, 9% ke operasi platform, dan 1% ke program undangan.** Biaya bruto platform adalah 10%, dan komisi undangan 1% diambil dari biaya itu, bukan ditambahkan di atasnya. Ketika bab tersebut milik sebuah terjemahan, penulis dan penerjemah membagi 90% milik kreator sesuai pembagian yang penulis terbitkan di pos perekrutan — bagian penerjemah dari 10% sampai 80% dengan langkah 1 poin, penulis menerima sisanya. Biaya platform 10% tidak pernah berubah.

Kepercayaan ditopang uang, bukan janji. Menerbitkan cerita mengunci **escrow 1,000 INK selama 90 hari**. Melamar menerjemahkan sebuah karya mengunci **setoran 200 INK** yang juga menjadi benih pool evaluasinya. Mengajukan laporan pembaca terhadap karya asli mengunci **20 INK**. Memberi suara moderator mengunci **5 INK**. Memberi suara penilai dalam evaluasi perekrutan mengunci **2 INK**. Mengajukan banding mengunci **100 INK**. Pelanggaran yang terkonfirmasi menghanguskan escrow cerita dan membagi pool hasilnya **20% untuk pelapor yang benar dan 80% untuk peninjau yang benar**; setiap pembaca yang membayar karya terdampak mendapat pengembalian penuh. Pendapatan pembukaan tetap terkunci selama **90 hari**, tepat jendela waktu ketika pelanggaran dapat ditemukan dan uangnya ditarik kembali.

Kapasitas moderasi adalah gerbang, bukan asumsi. Pusat Laporan sebuah bahasa hanya dibuka ketika **minimal 20 sertifikat moderator satu bahasa ACTIVE** ada untuk bahasa itu. Sampai saat itu, laporan sah menunggu dalam **antrean tertunda** — tidak ada setoran yang diambil, karya tetap sepenuhnya terlihat, dan tidak ada batas tunggu maksimum; antrean diaktifkan seketika saat sensus terpenuhi. Kasus yang dibuka diputuskan oleh **dewan blind** yang kursinya diambil menurut tingkat peringkat, dan setiap kursi memberi suara di dalam **sif 24 jam**.

Tiga lapisan bahasa dijaga terpisah secara ketat. **Lapisan 1** adalah bahasa antarmuka, dapat diganti seketika di Profil di antara dua belas bahasa terpatri. **Lapisan 2** adalah sertifikasi: sertifikat bahasa ibu, sertifikat penerjemah per pasangan bahasa berurutan, sertifikat penilai, dan sertifikat moderator satu bahasa. **Lapisan 3** adalah bahasa karya: bahasa asal yang dinyatakan penulis dan bahasa target setiap terjemahan. Mengubah satu lapisan tidak pernah mengubah lapisan lainnya.

Kualitas dihasilkan oleh orang yang telah membuktikan kemampuan bahasanya dan yang mempertaruhkan uang. Penerjemah lulus sertifikat berarah lalu menjalani sesi evaluasi anonim berbayar selama sepuluh hari. Penilai lulus sertifikat bahasa ibu sebelum boleh mengikuti ujian penilai. Moderator lulus ujian dua belas pertanyaan, memegang sertifikat tepat satu bahasa, dan diberi peringkat berdasarkan akurasi dan ketepatan waktu sif mereka di masa lalu. Penulis tidak dapat memoderasi, menilai, atau menaruh stake pada karya mereka sendiri, dan penerjemah terkontrak sebuah karya juga tidak dapat memoderasi atau menaruh stake pada karya itu.

INKBAY hadir pertama sebagai klien Godot lengkap yang menunjukkan seluruh aturan pada saldo simulasi, lalu sebagai layanan ter-hosting dengan gateway penyelesaian Pi nyata, buku besar entri ganda, dan moderasi yang diaudit. Buku putih ini menjelaskan keduanya: aturannya identik, hanya kustodi Pi yang berubah.

---

## 1. Prinsip Desain

Delapan aturan membatasi setiap keputusan produk. Aturan-aturan ini dicantumkan di sini karena setiap bagian berikutnya adalah konsekuensinya.

1. **Dua format, tanpa audio.** Hanya `NOVEL` dan `COMIC` yang ada. Setiap muatan yang membawa kunci audio ditolak oleh validator konten. Audio bukan fitur yang dinonaktifkan; audio berada di luar produk.
2. **Satu patokan, satu arah penerbitan.** 100 INK selalu 1 Pi. INK hanya dicetak terhadap setoran Pi yang terkonfirmasi dan hanya dibakar saat penarikan. Tidak ada jalur penerbitan kedua.
3. **Tidak ada hadiah yang diciptakan.** Promosi, sertifikat, ujian, rujukan, staking, dan moderasi tidak pernah menciptakan INK. Semuanya membagi ulang INK yang sudah ada, atau tidak membayar apa pun.
4. **Uang adalah buku besar, bukan kolom.** Setiap perubahan saldo adalah transaksi entri ganda seimbang dengan kunci idempotensi. Tidak ada jalur kode yang menjalankan `balance = balance + x`.
5. **Kepercayaan berbiaya setoran.** Apa pun yang dapat merugikan peserta lain — menerbitkan, menerjemahkan, melaporkan, memberi suara, mengajukan banding — memerlukan setoran yang dapat dikembalikan atau hangus. Tinjauan yang tidak berharga tidak memeriksa apa pun.
6. **Manusia memutuskan, uang menyaring, kapasitas menjadi gerbang.** Otomasi menyiapkan kasus, menganonimkan identitas, dan menegakkan tenggat; sebuah kasus tidak pernah dibuka tanpa cukup moderator tersertifikasi untuk memutuskannya; orang dengan kemampuan bahasa tersertifikasi dan taruhan nyata yang memutuskan hasil.
7. **Bahasa adalah keadaan terpisah.** Bahasa antarmuka, bahasa sertifikasi, dan bahasa karya adalah tiga hal berbeda dan tidak pernah digabung menjadi satu pengaturan.
8. **Konstanta yang diterbitkan.** Setiap kurs, setoran, tenggat, dan ambang dalam dokumen ini adalah konstanta produk, terlihat di antarmuka tempat konstanta itu berlaku. Mengubahnya adalah peristiwa tata kelola berversi, bukan penyesuaian diam-diam.

---

## 2. Ikhtisar Produk

INKBAY memiliki lima jenis peserta, dan satu akun dapat memegang beberapa peran.

- **Pembaca** menemukan karya, membaca bab gratis, membuka bab berbayar dengan INK, memberi tip kepada penulis, mengikuti cerita, melaporkan karya asli (setoran 20 INK) dan menandai terjemahan karena kualitas (tanpa setoran), serta menaruh stake INK pada karya yang mereka yakini.
- **Penulis** menerbitkan karya `NOVEL` atau `COMIC`, menetapkan harga buka per bab, menyimpan escrow 1,000 INK per karya, merekrut penerjemah, mengelola terjemahan karya mereka sendiri, dan dapat mengajukan banding atas pelanggaran terkonfirmasi satu kali per kasus.
- **Penerjemah** memegang sertifikat penerjemah berarah, melamar pos perekrutan dengan setoran 200 INK, berjalan di balik sesi evaluasi anonim, menandatangani kontrak pembagian, dan mengirimkan bab terjemahan. Penerjemah juga dapat dilaporkan atas kualitas terjemahannya dan mendapat jendela 72 jam untuk menerima temuan atau mengajukan banding.
- **Penilai** memegang sertifikat bahasa ibu ditambah sertifikat penilai, dan memberi nilai atas terjemahan kandidat dalam sesi anonim 10 hari dengan setoran 2 INK per tinjauan.
- **Moderator** memegang sertifikat moderator satu bahasa, memberi suara dalam dewan blind dengan stake 5 INK per kasus, bekerja dalam sif 24 jam, dan dipromosikan atau diturunkan berdasarkan akurasi serta ketepatan waktu riwayat keputusan mereka.

Siklus intinya: penulis menerbitkan karya dan menyetor 1,000 INK; pembaca membaca bab gratis dan membuka bab berbayar; pendapatan pembukaan terkunci 90 hari lalu dilepas ke sisi kreator; penerjemah dapat direkrut untuk bahasa lain, dan pembaca bahasa itu membuka edisi terjemahan dengan aturan yang sama; laporan, banding, dan tinjauan kualitas dapat menghentikan siklus kapan saja, dan uang hanya bergerak melalui jalur yang dijelaskan dalam dokumen ini.

Tidak ada apa pun di INKBAY yang dihargai dalam mata uang kedua. Tidak ada mata uang premium, tidak ada poin, tidak ada permata, tidak ada kredit kreator terpisah. Satu unit hitung, satu patokan.

---

## 3. Arsitektur Produk

### 3.1 Model Konten

**Karya** adalah objek tingkat teratas. Karya membawa judul, sampul berasio 2:3, genre, format konten (`NOVEL` atau `COMIC`), bahasa asal, sinopsis, dan status terbit.

Di bawah karya terdapat **bab**. Bab `NOVEL` adalah kumpulan blok teks berurutan; bab `COMIC` adalah kumpulan gambar halaman berurutan dengan lapisan teks opsional. Keduanya berbagi aturan komersial yang sama: sebuah bab memiliki harga buka dalam INK, di mana nol berarti gratis, dan sebuah bab dapat dikunci, dibuka, atau ditarik.

**Terjemahan** adalah karya turunan. Terjemahan merujuk karya sumber, menyatakan satu bahasa target, dan memiliki daftar bab sendiri, harga buka sendiri, dan hak akses sendiri. Pembaca yang membuka edisi Vietnam tidak memiliki edisi Jepang; setiap edisi adalah pembelian terpisah.

Hak akses adalah satu-satunya sumber kebenaran untuk hak membaca. Tidak ada penanda "apakah bab ini gratis" yang diperiksa saat membaca selain pemeriksaan hak akses dan harga bab. Konten itu sendiri dikirim halaman demi halaman melalui tautan bertanda tangan berumur pendek yang terikat pada akun dan sesi pembaca, dan setiap pengiriman dicatat untuk penandaan air forensik.

### 3.2 Pengalaman Pembaca

Permukaan pembaca diatur dalam lima tujuan.

**Explore** menampilkan saldo tersedia, lonceng notifikasi dengan lencana belum dibaca, pencarian, chip format (`All`, `NOVEL`, `COMIC`), chip genre, chip bahasa, blok `Top Stake`, dan blok `Most Read`. Kartu cerita menampilkan judul, penulis, bahasa, format, rentang harga, dan sinyal bacaan. Lonceng mendaftar notifikasi yang membutuhkan tindakan, menandainya telah dibaca, dan mengarahkan masing-masing ke layar tempatnya berada; entri individual dapat dibuang.

**Perpustakaan** menyimpan karya tersimpan dan bacaan yang sedang berjalan, dan menjadi tempat konfirmasi pembukaan serta konfirmasi stake ditampilkan.

**Halaman Cerita** menyajikan sampul, sinopsis, daftar bab, harga buka per bab, simpan/ikuti, `Apply as translator`, `Unlock`, `Stake`, `Report`, dan — untuk edisi terjemahan — `Report a translation problem`.

**Pembaca** menyajikan bab, navigasi bab, kontrol ukuran font `A−` dan `A+`, serta satu baris aksi di bawah navigasi bab: `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report`, dan `Highlight & report a translation error`. Penekanan salin dan tanda air per sesi selalu aktif.

**Dompet** dijelaskan di bagian 3.7.

Bab gratis dapat dibaca tanpa saldo apa pun. Bab yang terkunci menampilkan harganya dan langsung terbuka bila saldonya cukup, atau menawarkan isi ulang bila tidak cukup. Progres bacaan, ukuran font, jarak baris, latar, dan mode halaman disimpan per akun dan disinkronkan antarperangkat.

### 3.3 Studio Penulis

Studio Penulis memiliki empat tab: **Ikhtisar**, **Karya**, **Terjemahan**, dan **NFT**. Tidak ada lencana angka pada tab; jumlahnya ada di dalam masing-masing tab.

Membuat karya mengumpulkan format, genre, sampul 2:3, bahasa asal, sinopsis, dan konten, lalu menerbitkan dengan satu aksi: `Publish & lock 1,000 INK (90 days)`. Setoran diambil dari saldo tersedia penulis; ini bukan biaya dan dikembalikan penuh setelah 90 hari bersih.

Mengedit karya mencakup metadata, pemilihan bab, harga buka, dan bahasa asal. Bahasa asal dikunci setelah terbit karena sertifikat, terjemahan, dan pembagian pendapatan semuanya berkunci padanya.

Penulisan bab mendukung draf yang bertahan saat berpindah halaman, jumlah kata, penerbitan terjadwal, dan pengiriman. Setiap bab melewati validator konten, yang menolak kunci audio, isi kosong, halaman komik cacat, dan muatan terlarang.

Tab Terjemahan mendaftar pos perekrutan yang dibuat akun ini, dengan filter per karya, dan menampilkan daftar kandidat, laporan evaluasi, serta dua aksi kontrak yang dijelaskan di bagian 3.4.

### 3.4 Pasar Terjemahan

Penulis membuka pos perekrutan untuk salah satu karya mereka sendiri. Pos menyatakan karya, bahasa sumber yang dibaca dari karya, bahasa target, harga buka yang diharapkan, bab yang dipakai sebagai uji, dan pembagian pendapatan yang ditawarkan kepada penerjemah dengan langkah 1 poin dari 10% sampai 80%. Biaya platform 10% tetap dan bukan bagian dari negosiasi.

Pembagian dapat diedit selama belum ada penerjemah yang diikat secara resmi. Setelah penerjemah dipilih, pembagian dikunci untuk edisi bahasa itu.

Penerjemah melamar dengan mengirimkan bab uji bersama **setoran 200 INK**. Kelayakan memerlukan sertifikat penerjemah `ACTIVE` untuk pasangan berurutan yang tepat, dan penulis karya tidak dapat melamar untuk menerjemahkannya. Lamaran menunggu dalam antrean **30 hari**; keluar dari antrean atau membiarkannya kedaluwarsa mengembalikan penuh 200 INK. Penarikan sebelum sesi dibuka selalu tersedia.

Ketika penulis membuka sesi evaluasi, 200 INK kandidat terpilih menjadi dasar pool sesi yang dijelaskan di bagian 6.3. Penulis melihat, per kandidat: skor median agregat, keputusan konsensus (`Pass`, `Needs revision`, `Fail`), jumlah tinjauan sah, dan hasil sampel kandidat — **bukan** teks komentar bahasa ibu para penilai, karena penulis secara definisi tidak membaca bahasa itu. Penulis kemudian memilih penerjemah, yang terikat terhadap 200 INK yang sudah ditahan; tidak ada jumlah tambahan yang diambil saat pemilihan.

Memilih penerjemah mengikat tepat 200 INK yang sudah ditahan; penulis tidak membayar apa pun tambahan saat memilih. Kandidat yang telah menunggu lebih dari 30 hari meninggalkan penanda pada karya agar penulis dapat membuka pos perekrutan baru.

Setelah penandatanganan, penulis dapat **memperingatkan** penerjemah, yang mengirim pemberitahuan ke tab tanggung jawab penerjemah, atau **mengakhiri kontrak**. Jika laporan kedua terhadap terjemahan yang sama terkonfirmasi, hanya pengakhiran yang tersedia.

Membuka terjemahan untuk dijual memerlukan kontrak aktif dengan pembagian yang diterbitkan. Bab terjemahan yang edisinya tidak memiliki kontrak dan pembagian diblokir dari pembukaan dengan status `split_unset`. INKBAY tidak pernah mengarang pembagian bawaan 60/30.

### 3.5 Pusat Peninjauan (Evaluasi Perekrutan)

Pusat Peninjauan menilai terjemahan kandidat untuk pos perekrutan. Akses memerlukan sertifikat penilai untuk bahasa yang dinilai, yang pada gilirannya memerlukan sertifikat bahasa ibu aktif untuk bahasa yang sama.

Sesi berjalan **10 hari**. Identitas kandidat sepenuhnya disembunyikan dari penilai. Setiap penilai menyetor **2 INK** untuk ikut, dan setiap tinjauan yang dikirim harus menilai keempat kriteria — **kesetiaan makna, kewajaran, sapaan & nada, tanpa terjemahan mesin** — pada skala 1–5, menarik keputusan yang konsisten dengan skor median sesi, dan membawa komentar minimal 20 karakter. Tinjauan yang menyimpang lebih dari 1,25 poin dari median konsensus dinyatakan batal. Tinjauan yang dilewati, ceroboh (tidak terautentikasi atau skor kepercayaan di bawah 70), atau tidak kooperatif menghanguskan 2 INK-nya ke pool.

Pool adalah **200 INK (setoran lamaran kandidat) ditambah 2 INK per penilai yang duduk**, dan dibagikan kepada penilai sah yang cocok dengan konsensus dengan bobot tingkat penilai: Tingkat 1 pada 1,000‰ dan Tingkat 2 pada 1,500‰. Tingkat 2 memerlukan skor kepercayaan minimal 90. Bagian dibulatkan ke bawah ke sen; sisanya dicatat sebagai surplus rekonsiliasi (`RCN-RV-*`). Uang tidak pernah dicetak: sesi tanpa tinjauan sah mengembalikan setiap setoran dan membayar ulang kandidat.

Keputusan penulis — merekrut, merevisi, atau menolak — dibuat dari laporan agregat; komentar individual tetap di dalam Pusat.

### 3.6 Pusat Laporan

Pusat Laporan menaungi dua alur yang berbeda: **laporan terhadap karya asli** dan **laporan terhadap terjemahan**.

**Laporan karya asli.** Formulir laporan menawarkan empat kelompok alasan yang diambil dari asal karya. Setiap karya dapat dilaporkan karena **pelanggaran kebijakan konten** dan, ketika kasus terkonfirmasi, escrow penulis mendanai pool hadiah. Karya yang disajikan sebagai karya asli menambahkan **hak cipta / penyalinan tanpa izin**; karya yang sumber web2 yang diklaimnya dipastikan palsu menambahkan **sumber palsu / penyamaran**. Pilihan keempat, **Lainnya (ditulis sendiri)**, mewajibkan pelapor mengetik minimal 8 karakter menjelaskan pelanggaran; semua laporan `Other` terhadap satu karya digabung menjadi satu kasus `Other reason` bersama, dan teks tulisannya disimpan per pelapor. Pengiriman berbiaya **setoran 20 INK**, diambil ketika dewan kasus diduduki.

**Laporan terjemahan.** Pembaca dapat menandai bab terjemahan tertentu karena **kualitas terjemahan** atau karena **Lainnya (ditulis sendiri)** tanpa setoran apa pun. Laporan terhadap karya dan bahasa yang sama digabung menjadi satu kasus terjemahan. Pelanggaran yang terkonfirmasi di sana dialihkan lebih dulu ke penerjemah — yang punya **72 jam** untuk menerima temuan atau mengajukan banding dengan tinjauan panel — dan baru kemudian ke penulis, yang pilihannya adalah peringatan yang tetap tercatat, atau pengakhiran kontrak.

**Gerbang kapasitas.** Pusat Laporan sebuah bahasa hanya dibuka selama minimal **20 moderator memegang sertifikat satu bahasa ACTIVE dalam bahasa itu**. Laporan yang diajukan sebelum itu menunggu dalam **antrean tertunda**: tidak ada setoran yang diambil, karya tetap terlihat, dan tidak ada kedaluwarsa. Aktivasi terjadi otomatis — pada pengiriman baru, perubahan daftar, perubahan sertifikasi, atau pemrosesan terjadwal — dan jendela pengambilan 30 hari setiap laporan antrean dimulai serentak. Pelapor yang saldonya kurang saat aktivasi mendapat **masa toleransi isi ulang 14 hari**; slot yang tetap tidak dapat membayar dibatalkan dan dikecualikan dari ambang lima pembaca, tanpa uang hilang karena tidak ada yang ditahan.

**Penanganan kasus.** Lima pembaca berbeda dalam 30 hari membuka kasus, yang kemudian diputuskan oleh dewan blind (bagian 6.5). Moderator hanya melihat kasus dalam bahasa yang mereka sertifikasi, tidak pernah kasus yang mereka laporkan, tidak pernah kasus yang melibatkan karya atau kontrak mereka sendiri, dan selalu di bawah kode anonim. Moderator tersertifikasi dapat membuka daftar laporan lengkap kasus: setiap pengiriman, bukti, cakupan, dan stempel waktu, masing-masing berlabel `Anonymous #N` — identitas pelapor tidak pernah ditampilkan, bahkan kepada moderator.

Status bersifat eksplisit: `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared`, dan status penulis pasca-putusan (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Dompet

Dompet memiliki tiga bagian, selalu terlihat bersama:

1. **Total aset** — tersedia ditambah terkunci, dengan kontrol tampilkan/sembunyikan.
2. **Saldo tersedia** — INK yang dapat dibelanjakan sekarang, dengan padanan Pi dan aksi `＋ Top up INK` serta `↗ Withdraw Pi to my wallet`.
3. **Saldo terkunci** — total INK terkunci, jumlah item terkunci, dan aksi `View details`.

INK terkunci berada dalam ember bernama: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, setoran lamaran penerjemah (`translator_pool`), kursi evaluasi (`review_stake`), dan dana sesi (`review_pool`). Setiap baris menampilkan label, jumlah, tanggal buka, dan status.

Isi ulang menerima jumlah INK, menampilkan konversi Pi sebelum konfirmasi, dan hanya mengkreditkan INK setelah pembayaran Pi terverifikasi. Penarikan mengubah INK tersedia menjadi Pi pada kurs tetap, mengenakan biaya jaringan **0.01 Pi**, dan mengirimnya ke dompet tertaut.

Riwayat buku besar memiliki dua filter: lima kelompok sumber (semua; pembukaan dan undangan 1%; tip dan isi ulang/penarikan; setoran, evaluasi, dan laporan; stake dan kuncian 90 hari) dan delapan status (semua; tersedia; terkunci 90 hari; menunggu isi ulang rekonsiliasi; dikembalikan setelah pelanggaran; ditarik kembali; selesai; distake). Setiap baris menampilkan jenis transaksi, jumlah INK dengan tanda, konversi Pi, wilayah saldo yang terpengaruh, stempel waktu, dan kode transaksi. Mengetuk sebuah baris menjelaskan perhitungannya, sumber INK nyata, tonggak 90 hari atau 48 jam, dan status saat ini. Jumlah dibulatkan ke bawah ke 0.01 INK. Pendapatan penulis dan penerjemah masuk langsung ke saldo terkunci 90 hari dan tidak pernah mengurangi saldo tersedia.

### 3.8 Profil dan Pengaturan

Profil menampilkan identitas, lencana, sertifikat, pengaturan bacaan, pengaturan notifikasi, dan perpindahan akun. Nama tampilan unik di seluruh platform: menyimpan nama yang sudah dipakai ditolak, tanpa memedulikan besar-kecil huruf.

Kartu bahasa berada di Pengaturan. Kartu itu menampilkan bahasa antarmuka saat ini, nama aslinya, nama Inggrisnya, dan apakah terjemahan lengkap atau terjemahan AI, serta menawarkan `Choose language`.

**Pengaturan bahasa dan buku putih adalah dua blok terpisah.** Tepat di bawah `My certificates` ada blok `About the platform`, di atas Pengaturan, yang memuat tombol `Whitepaper`; blok itu bukan bagian dari kartu bahasa. Blok itu membuka dokumen ini dalam bahasa antarmuka saat ini, dengan pemberitahuan bahwa teks Inggris bersifat kanonis. Tombol itu ada di kedua belas bahasa terpatri dan tidak pernah mengubah bahasa antarmuka dengan sendirinya.

Pengaturan bacaan mencakup latar bawaan (terang, sepia, gelap), ukuran font, jarak baris, mode membaca (gulir vertikal atau halaman per halaman), dan catatan tanda air anti-salin. Notifikasi dikendalikan oleh satu **sakelar utama** (`Turn on notifications`, aktif secara bawaan); ketika aktif, lonceng Explore mengumpulkan rilis bab baru, pemberitahuan tonggak penulis, hasil laporan dan banding, serta pergerakan saldo INK, dengan lencana belum dibaca (dibatasi `9+`) dan per item dapat ditandai dibaca serta dihapus. Menautkan kode undangan adalah aksi sekali: setelah ditautkan, kolom input dan pintasan komisi dihapus dari Profil.

### 3.9 Arsitektur Sistem

INKBAY dibangun dari enam layanan dengan tanggung jawab sempit.

- **Klien.** Aplikasi Godot 4.5 (dikirim dalam Summer Engine) menyediakan setiap layar di atas, ditambah bacaan offline bab yang sudah dibuka. Klien tidak pernah memutuskan saldo; klien menampilkan keadaan server.
- **API katalog dan konten.** Melayani karya, metadata bab, hak akses, dan halaman bab. Isi bab berada di penyimpanan objek di balik CDN; API menerbitkan URL bertanda tangan berumur pendek yang terikat pada akun dan sesi.
- **Layanan buku besar.** Buku besar entri ganda yang hanya dapat ditambah. Setiap operasi adalah satu transaksi dengan kunci idempotensi, dan jumlah entri selalu nol. Tidak ada endpoint yang menulis saldo secara langsung.
- **Gateway Pi.** Membuat referensi setoran per akun, memverifikasi Pi masuk terhadapnya, mengkreditkan INK sebesar 100 INK per Pi, mengantrekan penarikan, memotong biaya 0.01 Pi, dan mencatat id transaksi on-chain.
- **Layanan peninjauan.** Pasar Terjemahan, Pusat Peninjauan, dan Pusat Laporan, masing-masing dengan setoran, tenggat, aturan anonimitas, dan jejak auditnya sendiri.
- **Pekerja.** Tugas terjadwal melepaskan pendapatan 90 hari, melepaskan escrow cerita, membuka dan menutup sesi evaluasi 10 hari, menjalankan sif dewan 24 jam dan corong suara 48 jam, mengakhiri jendela banding 72 jam, mengaktifkan antrean tertunda ketika sebuah bahasa mencapai sensusnya, menyelesaikan utang rekonsiliasi, dan mengirim notifikasi.

Dalam build demo yang dikirim, klien berjalan terhadap penyimpanan simulasi dengan aturan yang sama; saldo demo dan peristiwa on-chain tidak pernah melibatkan uang nyata. Build ter-hosting menggantikan penyimpanan simulasi dengan layanan di atas tanpa mengubah satu aturan pun dalam dokumen ini.

---

## 4. Tiga Lapisan Bahasa

Bahasa adalah sumber kebingungan paling umum di pasar terjemahan, sehingga INKBAY memisahkannya menjadi tiga lapisan yang tidak pernah saling menulis.

### 4.1 Lapisan 1 — Bahasa Antarmuka

Bahasa antarmuka adalah properti pembaca, bukan properti konten. Bahasa itu disimpan sebagai `app_language`, bawaannya `en`, dan berubah seketika saat pembaca memilih bahasa lain di Profil.

Dua belas bahasa terpatri dan diterjemahkan penuh: Inggris, Vietnam, Tionghoa, Jepang, Korea, Spanyol, Prancis, Jerman, Portugis, Rusia, Indonesia, dan Thai. Bahasa lain di katalog dunia ditawarkan melalui terjemahan AI, di balik peringatan eksplisit bahwa terminologi mungkin berbeda dari teks Inggris, dengan jalur kembali ke Inggris dalam satu ketukan dan cadangan per kunci ke Inggris ketika sebuah string tidak ada.

Bahasa antarmuka mengubah navigasi, tombol, penjelasan, topik bantuan, dan buku putih ini. Bahasa itu tidak mengubah apa pun tentang bahasa ibu pembaca, sertifikat mereka, bahasa yang boleh mereka terjemahkan, atau bahasa karya mana pun.

### 4.2 Lapisan 2 — Bahasa Sertifikasi

Sertifikasi adalah kumpulan kredensial berarah yang terpisah. Setiap ujian gratis, tidak membayar apa pun, dan menunggu jeda alih-alih biaya setelah gagal.

**Sertifikat bahasa ibu.** Membuktikan bahwa sebuah akun dapat membaca dan menulis suatu bahasa seperti penutur asli. Dua belas pertanyaan dalam tiga kelompok berbobot, lulus pada 80, minimum 90 detik, dan jeda percobaan ulang 72 jam. Lulus membuka ujian penilai dan lencana penilai bahasa ibu untuk bahasa itu.

**Sertifikat penerjemah.** Diterbitkan per pasangan bahasa berurutan — Tionghoa ke Vietnam adalah sertifikat berbeda dari Vietnam ke Tionghoa. Tiga belas pertanyaan dalam tiga kelompok (`NOVEL` kerajinan ×5, `COMIC` kerajinan ×5, kebijakan ×3) berbobot 35/35/30, lulus pada 80, dengan kategori kritis (arah salah, identitas, konflik kepentingan, pencetakan) yang menggagalkan percobaan terlepas dari total. Statusnya `NOT_STARTED`, `PENDING_REVIEW`, dan `ACTIVE`; tinjauan yang tertunda memblokir pengulangan.

**Sertifikat penilai.** Memerlukan sertifikat bahasa ibu aktif untuk bahasa yang sama lebih dulu. Dua belas pertanyaan dalam tiga kelompok berbobot 30/40/30 — aturan rubrik, latihan penilaian, putusan kasus — lulus pada 80, minimum 90 detik, jeda 72 jam. Sertifikat itu membuka Pusat Peninjauan hanya untuk bahasa tersebut.

**Sertifikat moderator.** Dua belas pertanyaan dalam tiga blok — aturan pelaporan dan jendela (×5, 35%), setoran dan dana 20/80 (×5, 35%), penilaian rubrik terstruktur atas berkas kasus (×2, 30%) — dalam batas waktu 45 menit, lulus pada 80 dengan pertanyaan kritis dipatuhi, minimum 90 detik, dan jeda 72 jam. **Satu sertifikat moderator mencakup tepat satu bahasa**, dan bahasa itu satu-satunya bahasa tempat pemegangnya boleh melihat atau memberi suara kasus. Statusnya `NONE`, `ACTIVE`, dan `PENDING_REVIEW`, dengan penangguhan dimungkinkan melalui aturan peringkat.

Tidak ada sertifikat yang pernah dibayar dengan INK, dan lulus sertifikat tidak pernah membayar INK. Sertifikat membuka tanggung jawab; sertifikat bukan hadiah. Jumlah sertifikat moderator ACTIVE per bahasa juga merupakan sensus yang menentukan apakah Pusat Laporan bahasa itu boleh dibuka (bagian 3.6).

### 4.3 Lapisan 3 — Bahasa Karya

Setiap karya menyatakan **bahasa asal** saat dibuat. Nilai itu tidak dapat diubah setelah terbit karena harga bab, kontrak terjemahan, sertifikat, dan pembagian pendapatan semuanya bergantung padanya.

Setiap terjemahan menyatakan tepat satu **bahasa target** dan menjadi edisinya sendiri dengan bab dan hak aksesnya sendiri. Karena itu sebuah karya memiliki satu edisi asal dan nol atau lebih edisi terjemahan, dan pembaca memilih edisi mana yang dibaca.

Antarmuka pembaca menampilkan bahasa edisi di halaman cerita dan di pembaca, dan filter di Explore bekerja pada bahasa edisi, bukan pada bahasa antarmuka.

### 4.4 Aturan yang Menjaga Lapisan Tetap Terpisah

- Mengubah bahasa antarmuka tidak pernah mengubah bahasa ibu, sertifikat, pasangan terjemahan, atau bahasa sebuah karya.
- Sertifikat bahasa ibu untuk bahasa X tidak memberi izin menerjemahkan dari X atau ke X; hanya pasangan berurutan yang tepat yang memberi izin itu.
- Sertifikat penerjemah tidak memberi izin penilaian; sertifikat bahasa ibu ditambah sertifikat penilai yang memberi izin itu.
- Sertifikat penilai tidak memberi izin moderasi; sertifikat moderator yang memberi izin itu.
- Sertifikat moderator tidak pernah memberi akses ke kasus dalam bahasa selain bahasanya sendiri, dan sertifikat pasangan bahasa tidak pernah dihitung untuk sensus.
- Bahasa asal sebuah karya tidak dapat diedit setelah terbit, dan bahasa target sebuah terjemahan tidak dapat diedit setelah pembukaan berbayar pertamanya.
- Terjemahan tidak dapat dijual tanpa kontrak aktif yang membawa pembagian terbitan.

### 4.5 Dua Belas Bahasa Terpatri

| Kode | Bahasa | Lapisan 1 | Lapisan 2 | Lapisan 3 |
|---|---|---|---|---|
| `en` | Inggris | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `vi` | Vietnam | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `zh` | Tionghoa | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `ja` | Jepang | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `ko` | Korea | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `es` | Spanyol | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `fr` | Prancis | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `de` | Jerman | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `pt` | Portugis | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `ru` | Rusia | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `id` | Indonesia | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |
| `th` | Thai | Terjemahan antarmuka penuh | Ujian bahasa ibu, penerjemah, penilai, dan moderator | Bahasa asal dan target yang sah |

---

## 5. Ekonomi: 100 INK = 1 Pi

### 5.1 Satu Unit, Satu Patokan

INK adalah unit hitung di dalam INKBAY. Satu-satunya harganya bersifat tetap: **100 INK = 1 Pi**, di kedua arah, tanpa spread dan tanpa kurs mengambang. Setiap layar yang menampilkan INK juga menampilkan padanan Pi pada kurs itu, sehingga pembaca selalu tahu berapa harga sebuah bab dalam Pi.

Tidak ada mata uang kedua. Tidak ada kredit premium, tidak ada token platform, tidak ada token tata kelola, tidak ada poin yang nanti berubah menjadi INK. Satu unit menjaga penetapan harga tetap terbaca dan membuat buku besar dapat diaudit.

### 5.2 Penciptaan dan Penghancuran

INK memiliki tepat dua operasi moneter.

**Pencetakan saat setoran.** Pembaca mengirim Pi ke alamat penyelesaian dengan referensi akun. Ketika transfer Pi terkonfirmasi, gateway mencatat penerimaan Pi di buku besar cadangan, mengkreditkan 100 INK per Pi ke saldo tersedia pembaca, dan menahan Pi yang diterima di kas penyelesaian.

**Pembakaran saat penarikan.** Pembaca meminta penarikan INK tersedia. Buku besar mendebit saldo pembaca dan mengkredit akun kliring penarikan, gateway mengirim Pi pada 100 INK per Pi dikurangi biaya jaringan **0.01 Pi**, dan INK dimusnahkan ketika transfer terkonfirmasi. Biaya dicatat dalam Pi, tidak pernah dalam INK yang baru diciptakan.

Contoh: pembaca menyetor 5 Pi dan menerima 500 INK. Kemudian pembaca menarik 500 INK dan menerima 4.99 Pi setelah biaya 0.01 Pi. 500 INK itu tidak ada lagi.

Tidak ada proses lain yang menciptakan INK. Bukan sertifikat, bukan rujukan, bukan staking, bukan hadiah moderasi, bukan promosi, bukan pengembalian dana, bukan kompensasi. Segala sesuatu yang membayar peserta memindahkan INK yang sudah ada di buku besar.

### 5.3 Buku Besar dan Pembulatan

Buku besar bersifat entri ganda dan hanya dapat ditambah. Setiap transaksi memiliki kunci idempotensi, jenis, stempel waktu, dan sekumpulan entri yang jumlahnya nol. Mengulang permintaan dengan kunci yang sama tidak pernah menghasilkan transaksi kedua. Tidak ada jalur kode yang memperbarui saldo tersimpan secara langsung.

Semua aritmetika moneter memakai jumlah titik tetap dengan dua desimal. Pembagian dibulatkan ke bawah ke **0.01 INK** pada tingkat pool dan pada setiap bagian individu. Sisa tidak pernah dibuang dan tidak pernah dibayarkan ke platform: sisa itu dicatat ke akun **Surplus Rekonsiliasi** dengan kode kasus berbentuk `RCN-<case>` (sesi evaluasi memakai `RCN-RV-*`). Karena itu setiap pembagian memenuhi `sum(shares) + surplus = pool`, dan setiap pembagian melaporkan `balanced = true`.

Tiga konsekuensi mengikuti. Pertama, tidak ada peserta yang dapat menerima lebih dari isi pool. Kedua, jumlah semua saldo ditambah semua pool ditambah semua akun surplus bersifat konstan di antara setoran dan penarikan. Ketiga, setiap selisih pembulatan terlihat, bernama, dan dapat diaudit alih-alih menghilang.

### 5.4 Alokasi Pendapatan: 90% / 1% / 9%

Setiap pembukaan bab berbayar dibagi dengan aturan yang sama.

| Penerima | Bagian dari harga buka | Catatan |
|---|---|---|
| Sisi kreator (penulis, dan penerjemah ketika edisinya terjemahan) | **90%** | Karya asli: penulis menerima seluruh 90%. Terjemahan: penulis dan penerjemah membagi 90% sesuai kontrak terbitan. |
| Program undangan | **1%** | Dibayar hanya ketika pembeli diundang dan pembukaannya adalah pembukaan bab berbayar. Diambil dari biaya platform. |
| Operasi platform | **9%** | Infrastruktur, penyelesaian pembayaran, operasi peninjauan, dukungan, dan cadangan. |

Biaya bruto platform adalah **10%**. Komisi undangan 1% diambil dari 10% itu, sehingga pembagiannya selalu 90 / 1 / 9 dan tidak pernah 90 / 1 / 10. Ketika tidak ada pengundang, platform menerima penuh 10%; kreator tetap menerima 90%.

Alokasi diterapkan per pembukaan, bukan per bulan, bukan per tingkat penulis, dan bukan per kampanye. Perubahan pada persentase ini adalah perubahan berversi pada dokumen ini dan pada jenis transaksi buku besar.

### 5.5 Pembagian Terjemahan

Edisi terjemahan memiliki biaya platform 10% yang sama dan sisi kreator 90% yang sama. 90% kreator dibagi sesuai kontrak yang diterbitkan penulis di pos perekrutan.

| Bagian penerjemah | Bagian penulis | Operasi platform | Program undangan | Total sisi kreator |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

Biaya bruto platform selalu 10%: 9% ke operasi ditambah 1% ke program undangan. Ketika pembeli tidak diundang, platform menyimpan penuh 10% dan sisi kreator tetap menerima 90%.

Bagian penerjemah dipilih dengan langkah 1 poin antara 10% dan 80%. Bagian itu dapat diedit sampai penerjemah diikat secara resmi lalu dikunci sesudahnya. Jika sebuah edisi tidak memiliki kontrak atau pembagian terbitan, pembukaan diblokir dengan `split_unset`; tidak ada bawaan implisit.

Pembulatan ke bawah per bagian berlaku untuk penerjemah, bagian operasi platform, dan komisi undangan, dan penulis menerima sisanya agar semua bagian berjumlah tepat sebesar harga bab. Karena itulah jumlah penulis bisa satu sen lebih tinggi daripada perhitungan persentase naif.

### 5.6 Tip

Tip dibayar dari INK tersedia dan dikreditkan **100% ke saldo tersedia penerima**. Tidak ada biaya platform, tidak ada komisi undangan, tidak ada kuncian 90 hari, dan tidak ada kewajiban pengembalian jika karya kemudian dinyatakan melanggar. Tip adalah pemindahan langsung INK yang sudah ada antara pembaca dan sisi kreator, dicatat sebagai transaksi buku besar.

### 5.7 Kuncian Pendapatan 90 Hari

Pendapatan pembukaan dikreditkan ke **saldo terkunci 90 hari**, bukan ke saldo tersedia. Kuncian itu ada karena satu alasan: pelanggaran yang ditemukan di dalam jendela kuncian dapat dibalik tanpa mengejar uang yang sudah ditarik penulis.

Setelah 90 hari tanpa pelanggaran terkonfirmasi, pendapatan dilepas penuh ke saldo tersedia. Pendapatan terkunci tetap milik penulis; pendapatan itu muncul di total aset, terlihat di buku besar, dan tidak dapat dibelanjakan, distake, atau ditarik sampai dilepas.

Kuncian berlaku per item pendapatan, bukan per akun. Setiap pembukaan bab menghasilkan entri bertanggal miliknya sendiri, sehingga pelepasan terjadi terus-menerus, bukan dalam satu peristiwa tahunan.

### 5.8 Program Undangan

Sebuah akun dapat membagikan kode undangan. Ketika orang yang diundang membuka bab berbayar dengan INK tersedia, pengundang memperoleh **1% dari harga buka itu**, diambil dari biaya platform. Komisi ditinjau selama **90 hari** dan ditarik kembali jika karya kemudian terkonfirmasi melanggar.

Setiap akun memegang tepat satu kode undangan pribadi: **enam karakter**, selalu memuat minimal satu huruf besar, satu huruf kecil, dan satu angka, unik di seluruh platform dan peka huruf besar-kecil. Tabrakan menghasilkan kode baru sebelum disimpan. Tautannya dibuat sekali, di Profil, lalu kolom inputnya disembunyikan bersama pintasan komisi; sebuah kode tidak pernah dapat menjadi pengundang bagi dirinya sendiri, dan tidak ada kode yang pernah menciptakan INK.

Komisi terbatas pada pembukaan bab berbayar. Tip, setoran, stake, biaya sertifikat (yang nol), dan isi ulang tidak menghasilkan komisi. Kode undangan dikunci setelah ditetapkan, dan riwayat pembukaan orang yang diundang serta komisi terakumulasi terlihat di Dompet → Earn INK.

### 5.9 Contoh Perhitungan

**Karya asli, 50 INK, pembaca diundang.** Penulis 45.00 INK, platform 4.50 INK, pengundang 0.50 INK. Jumlah penulis terkunci 90 hari; jumlah pengundang ditinjau 90 hari.

**Karya terjemahan, 50 INK, bagian penerjemah 30%, pembaca diundang.** Penerjemah 15.00 INK, penulis 30.00 INK, platform 4.50 INK, pengundang 0.50 INK. Total platform adalah 5.00 INK, yaitu biaya bruto 10%.

**Pembulatan, 10.01 INK, bagian penerjemah 33%.** Penerjemah floor(10.01 × 0.33) = 3.30 INK; platform floor(10.01 × 0.10) = 1.00 INK; penulis 10.01 − 3.30 − 1.00 = 5.71 INK. Pembagian seimbang dan tidak ada surplus yang tercipta karena penulis menyerap sisanya.

**Setoran dan penarikan.** 5 Pi disetor menjadi 500 INK. Menarik seluruh 500 INK mengembalikan 4.99 Pi setelah biaya 0.01 Pi. Total aset pembaca turun menjadi nol dan 500 INK itu dibakar.

### 5.10 Apa yang Bukan INK

INK adalah unit hitung prabayar untuk konten di INKBAY. INK bukan sekuritas, bukan saham, bukan klaim atas pendapatan platform, bukan token tata kelola, dan bukan produk investasi. INK tidak membayar bunga dan tidak memberi imbal hasil staking. Nilai Pi-nya ditetapkan oleh produk, sementara nilai pasar Pi sendiri di luar kendali INKBAY. Memegang INK mengekspos pemegangnya pada risiko yang sama dengan memegang Pi, ditambah risiko bahwa layanan menjadi tidak tersedia, dibatasi, atau dihentikan di suatu yurisdiksi.

INK berpindah antar akun hanya melalui alur yang terdokumentasi: pembukaan, tip, setoran, penarikan, escrow, pengembalian dana, pembagian, banding, pool evaluasi, dan stake. Tidak ada transfer peer-to-peer bebas.

---

## 6. Setoran, Moderasi, Peninjauan, dan Penarikan Kembali 90 Hari

### 6.1 Escrow Cerita: 1,000 INK selama 90 Hari

Menerbitkan cerita mengunci **1,000 INK** dari saldo tersedia penulis selama **90 hari**. Escrow bukan biaya. Jika tidak ada pelanggaran yang terkonfirmasi, escrow kembali penuh ke saldo tersedia pada akhir periode.

Escrow berlaku per karya, bukan per akun. Menerbitkan karya kedua mengunci 1,000 INK lagi. Kuncian terlihat di dompet sebagai item `story_deposit_90d` dengan tanggal pembuatan, tanggal buka, dan statusnya.

Jika karya terkonfirmasi melanggar, escrow dihanguskan segera — jangka 90 hari tidak harus selesai — dan menjadi pool yang dijelaskan di bagian 6.6. Jika penulis mengajukan banding dan kalah, setoran banding 100 INK masuk ke pool yang sama.

### 6.2 Setoran Lamaran Terjemahan: 200 INK dan Antrean 30 Hari

Melamar untuk menerjemahkan sebuah karya memerlukan sertifikat penerjemah `ACTIVE` untuk pasangan berurutan yang tepat dan **setoran 200 INK**. Setoran ditahan dalam escrow selama lamaran menunggu.

Antrean berlangsung **30 hari**. Keluar dari antrean atau membiarkannya kedaluwarsa mengembalikan penuh 200 INK (antarmuka menandai slot itu `Expired · 200 INK refunded`). Ketika penulis membuka sesi evaluasi, 200 INK menjadi dasar pool sesi dan tidak dikembalikan kepada pelamar; itulah biaya agar karya dinilai oleh penilai tersertifikasi.

Memilih penerjemah mengikat tepat 200 INK yang sudah ditahan; penulis tidak membayar tambahan saat memilih. Kandidat yang telah menunggu lebih dari 30 hari meninggalkan penanda pada karya agar penulis dapat membuka pos perekrutan baru.

### 6.3 Sesi Evaluasi: Pool (200 + 2N)

Sesi mendudukkan hingga dua belas penilai bahasa ibu untuk bahasa sampel; setiap penilai yang duduk mengunci **2 INK**. Sesi berjalan **10 hari** sejak pendudukan. Sebuah tinjauan sah hanya jika keempat kriteria (kesetiaan makna, kewajaran, sapaan & nada, tanpa terjemahan mesin) dinilai 1–5, keputusan penilai cocok dengan keputusan yang diturunkan dari median konsensus, skor komposit berada dalam 1.25 dari median itu, komentar minimal 20 karakter, dan penilai terautentikasi dengan skor kepercayaan minimal 70 serta kooperatif penuh.

Saat penyelesaian, pool adalah **200 + 2N INK** (N penilai yang duduk) dan dibagikan di antara penilai sah dengan bobot tingkat penilai — **Tingkat 1 pada 1,000‰, Tingkat 2 pada 1,500‰** (Tingkat 2 memerlukan skor kepercayaan ≥ 90). Lima penilai Tingkat 1 pada basis 200 INK karena itu masing-masing memperoleh sekitar 40 INK. Penilai yang kirimannya dilewati atau tidak sah kehilangan 2 INK-nya ke pool; penilai yang duduk tetapi tidak pernah mengirim juga hangus. Bagian dibulatkan ke bawah ke sen dan sisanya masuk surplus rekonsiliasi `RCN-RV-*`, menjaga `paid + remainder = pool`.

Penulis hanya menerima angka agregat — median per kriteria, keputusan konsensus, jumlah tinjauan sah — tidak pernah teks komentar.

### 6.4 Laporan Pembaca: 20 INK, Lima Pembaca, dan Gerbang Sensus

Laporan pembaca terhadap karya asli berbiaya **setoran 20 INK** dan menyebut salah satu dari empat kelompok alasan: pelanggaran kebijakan konten, hak cipta / penyalinan tanpa izin (karya ciptaan asli), sumber palsu / penyamaran (sumber web2 yang diklaim), atau `Other`, di mana pelapor menulis alasannya sendiri dalam minimal 8 karakter. Semua laporan `Other` pada satu karya digabung menjadi satu kasus; teks bebas disimpan per pelapor di dalamnya.

Satu laporan tidak membuka kasus. Dua gerbang harus keduanya terpenuhi:

1. **Ambang.** **Lima pembaca berbeda** harus melaporkan karya yang sama dalam **30 hari** sejak jendela kasus dibuka. Di bawah lima saat jendela ditutup, setiap setoran dikembalikan penuh dan kasus kedaluwarsa.
2. **Sensus.** Bahasa kasus harus memiliki **minimal 20 sertifikat moderator satu bahasa ACTIVE**. Jika tidak, kasus duduk dalam **antrean tertunda**: tidak ada setoran yang diambil, tidak ada yang diterapkan ke karya, dan tidak ada tunggu maksimum. Ketika sensus terpenuhi, pusat diaktifkan — pada pengiriman berikutnya, perubahan daftar, perubahan sertifikasi, atau sapuan terjadwal — jendela setiap pelapor antrean dimulai serentak, dan setoran 20 INK dikunci saat itu. Pelapor yang saldonya kurang punya **14 hari** untuk isi ulang; slot yang tetap tidak dapat mendanai dibatalkan dan dihapus dari hitungan lima pembaca.

Setelah kedua gerbang lolos, kasus masuk ke dewan blind.

### 6.5 Dewan Blind

Sebuah kasus diputuskan oleh dewan yang dirakit secara blind dari pool tersertifikasi untuk bahasa kasus itu — komposisi kursi dan identitas disembunyikan dari para pemilih — dan ukurannya mengikuti tingkat peringkat pool:

| Aturan | Nilai |
|---|---|
| Kursi | floor(40% Tingkat 1) + floor(30% Tingkat 2) + floor(10% Tingkat 3) |
| Cadangan | floor(60% Tingkat 1) ketika tidak ada moderator Tingkat 2 atau Tingkat 3 |
| Pembulatan ke bawah | selalu ketat — pool tipis dapat mendudukkan lebih sedikit dari yang diharapkan, tidak pernah diisi paksa |
| Sumber kursi | tangga promosi tingkat peringkat di bagian 8.5, bukan nilai ujian sertifikat |
| Sif | setiap kursi harus memberi suara dalam **24 jam** ("My shift") |
| Kursi terlambat | kasus dialihkan ulang, maksimal **3 pengalihan per kasus** |
| Penalti mangkir | kursi yang terlewat ditangguhkan **7 hari** per pelanggaran, batas kumulatif **30 hari** |

Sebuah kasus dapat disimpulkan lebih awal ketika **100% suara yang duduk masuk**; kesimpulan cadangan memerlukan minimal **2/3 kursi berpartisipasi** dan minimal **60% suara yang masuk sah**. Jika tidak, aturan corong berlaku: **minimal 10 suara sah dalam 48 jam**, satu **perpanjangan 48 jam** otomatis ketika suara kurang, dengan suara yang sudah masuk tetap disimpan.

| Hasil | Aturan |
|---|---|
| Konsensus | Suara yang cocok dengan putusan akhir yang menentukan hasilnya; kesepakatan Level-1 90%+ dapat menutup lebih awal. |
| Di bawah 10 suara setelah perpanjangan | kasus dihapus; semua setoran pelapor dan semua stake moderator dikembalikan penuh; tidak ada yang diterapkan ke karya. |
| Dewan tidak dapat menyimpulkan setelah 3 pengalihan | kasus ditangguhkan dengan setoran dikembalikan; dapat dilaporkan ulang setelah 30 hari. |
| Seri | diselesaikan secara konservatif sebagai `NO_VIOLATION`; kasus tidak pernah dibiarkan menggantung. |

Moderator hanya memberi suara dalam bahasa yang mereka sertifikasi, tidak pernah pada kasus yang mereka laporkan, dan selalu di bawah kode anonim. Suara sah mengembalikan stake **5 INK**-nya; suara di pihak kalah dari pelanggaran terkonfirmasi kehilangannya ke pool.

### 6.6 Pembagian Pelanggaran: 20% / 80%

Ketika pelanggaran terkonfirmasi, poolnya adalah jumlah yang benar-benar dihanguskan pihak yang kalah:

- escrow cerita **1,000 INK** yang dihanguskan (diambil bahkan jika jangka 90 hari belum selesai);
- setoran banding **100 INK**, jika banding diajukan dan kalah;
- **20 INK** dari setiap pelapor yang pengirimannya berada di pihak salah dari putusan;
- **5 INK** dari setiap moderator yang suaranya berada di pihak salah.

Dari pool itu:

- **20%** diberikan kepada pembaca yang laporannya benar, dibagi rata; masing-masing juga menerima kembali setoran **20 INK** mereka sendiri.
- **80%** diberikan kepada moderator yang suaranya cocok dengan putusan, berbobot menurut tingkat peringkat mereka — **Tingkat 1 = 1,000‰, Tingkat 2 = 1,250‰, Tingkat 3 = 1,500‰**; masing-masing juga menerima kembali stake **5 INK** mereka.

Bagian dihitung dalam sen utuh dengan pembagian floor; sisanya dicatat ke surplus rekonsiliasi dengan kode kasus seperti `RCN-<case>`, sehingga `paid + surplus = pool` dan tidak ada hadiah yang pernah dicetak. Jika banding berhasil sebagai gantinya (`CLEAN`), tidak ada uang penulis yang diambil: **100%** dari setoran pelapor dan total stake yang kalah mengalir ke suara yang benar dengan bobot tingkat yang sama. Pembaca yang membayar karya dikembalikan dananya secara terpisah menurut bagian 6.8 — penuh di dalam kuncian 90 hari, proporsional sesudahnya; pengembalian mereka tidak diambil dari bagian 20% pelapor.

**Contoh perhitungan.** Pool = 1,000 + 100 = 1,100 INK. Lima pelapor yang benar membagi 220 INK, atau 44.00 INK masing-masing, ditambah setoran 20 INK mereka. Enam moderator yang benar — tiga Tingkat 1, dua Tingkat 2, satu Tingkat 3 — membagi 880 INK dengan bobot 3,000 + 2,500 + 1,500 = 7,000 unit‰. Satu unit bobot bernilai 125.714…, sehingga Tingkat 1 menerima 125.71 INK, Tingkat 2 157.14 INK, dan Tingkat 3 188.57 INK. Total yang dibagikan 879.98 INK dan 0.02 INK dicatat sebagai surplus rekonsiliasi.

### 6.7 Banding: 100 INK dan 72 Jam

Ketika Level 1 menerima pelanggaran, penulis menerima berkas kasus lengkap dan dapat mengajukan banding dalam **72 jam** dengan menyetor **100 INK**. Tidak mengajukan banding di dalam jendela mengonfirmasi pelanggaran dan menyelesaikan dana.

Banding dialihkan ke panel yang tidak memberi suara pada kasus asli — peninjau tingkat lebih tinggi jika bahasa itu memilikinya, jika tidak panel acak dari moderator tersertifikasi yang abstain. Memenangkan banding mengembalikan 100 INK dan membatalkan pelanggaran; kasus diselesaikan sebagai `CLEAN` menurut bagian 6.6. Kalah membuat 100 INK dihanguskan ke pool pembagian dan mengonfirmasi hasil asli.

Penulis dapat melihat jalur penerimaan atau penolakan dan kesimpulan akhir di catatan banding karya. Pembaca pelapor dapat melihat bahwa banding diajukan, tahap pengalihannya, dan hasil akhirnya.

### 6.8 Penarikan Kembali 90 Hari

Kuncian 90 hari atas pendapatan pembukaan ada agar pelanggaran dapat dibalik tanpa mengejar uang yang sudah ditarik.

**Pelanggaran ditemukan dalam 90 hari.** Pelepasan dibatalkan, pendapatan terkait ditarik kembali, dan setiap pembaca yang membayar edisi terdampak dikembalikan tepat INK yang mereka bayar ke saldo tersedia, dicatat sebagai `TRANSLATION_CLAWED_BACK`. Pendapatan terkunci penulis yang tersisa dipakai lebih dulu; jika tidak cukup, urutan pemulihan di bagian 6.9 berlaku.

**Pelanggaran ditemukan setelah 90 hari.** Konten segera dihapus. Pengembalian dana dibayar dari dana yang benar-benar dipulihkan untuk edisi itu, `S`, secara proporsional terhadap apa yang dibayar setiap pembaca, `Rᵢ`, dibandingkan total yang dibayar semua pembaca edisi itu, `T`: `floor(S × Rᵢ / T)`, dibulatkan ke bawah ke 0.01 INK. Kekurangan apa pun dicatat sebagai utang terhadap akun pelanggar dengan status `awaiting reconciliation top-up`, dan dibayar otomatis saat lebih banyak INK dipulihkan dari akun itu. Utang terlihat oleh pembaca terdampak di blok rekonsiliasi dompet.

Tidak ada pembaca yang pernah dibayar dengan INK yang baru diciptakan. Jika pool yang dipulihkan tidak dapat menutup semua pengembalian hari ini, sisanya adalah kewajiban yang bernama dan terlacak, bukan janji.

### 6.9 Urutan Pemulihan dan Utang Rekonsiliasi

Ketika escrow 1,000 INK seorang penulis, pengembalian dana, atau penalti harus ditagih, INKBAY mengambil nilai dalam urutan tetap:

1. Saldo tersedia akun.
2. Pendapatan yang masih terkunci dalam kuncian 90 hari.
3. Utang rekonsiliasi yang dicatat terhadap akun.
4. Cadangan operasional, hanya untuk bagian yang tidak dapat ditutup oleh ketiga hal pertama.

Utang rekonsiliasi bukan pengampunan dan bukan uang baru: itu kewajiban yang diselesaikan dari penghasilan mendatang. Setiap entri membawa kode kasus, jumlah, alasan, dan status. Dompet menampilkan total terutang di blok `Awaiting reconciliation top-up`.

### 6.10 Konflik Kepentingan dan Anti-Kolusi

- Akun yang memegang lencana Penulis atau Penerjemah tidak dapat memoderasi atau menilai kasus; peringkat yang ada dijeda otomatis selama peran berkonflik aktif.
- Penulis tidak dapat melaporkan, memoderasi, menilai, atau menaruh stake pada karya mereka sendiri.
- Penerjemah yang terkontrak sebuah karya tidak dapat memoderasi atau menaruh stake pada karya itu.
- Pelapor tidak dapat memberi suara pada kasus yang mereka laporkan.
- Moderator dan penilai muncul hanya sebagai kode anonim; daftar laporan lengkap terlihat oleh moderator tersertifikasi hanya sebagai entri `Anonymous #N` — identitas akun pelapor tidak pernah ditampilkan di dalamnya.
- Setoran membuat kolusi mahal: suara yang salah kehilangan INK nyata, dan pelanggaran terkonfirmasi membagi ulang taruhan pihak yang kalah kepada peserta yang benar.
- Peran selalu mengikuti akun yang sedang masuk, tidak pernah tampilan simulasi di dalam chat atau layar pratinjau.

---

## 7. Staking INK, Boost Score, dan NFT

### 7.1 Tujuan

Staking adalah sinyal penemuan. Pembaca yang percaya sebuah karya layak diperhatikan dapat mengunci INK di belakangnya untuk jangka waktu pilihan, dan Boost Score karya itu naik. Staking bukan kontrak investasi: staking tidak membayar bunga, dividen, atau bagian pendapatan, dan tidak pernah menciptakan INK.

### 7.2 Mekanika

INK yang distake berpindah dari saldo tersedia ke ember `stake_ink` dengan tanggal jatuh tempo. Jangka waktu berjalan dari 1 sampai 180 hari. Pada jatuh tempo pokok kembali **100%** ke saldo tersedia. Penarikan dini tidak ditawarkan; jangka waktu itulah komitmennya.

Kelayakan stake mengikuti akun yang sedang masuk. Penulis tidak dapat menaruh stake pada karya mereka sendiri, dan penerjemah terkontrak tidak dapat menaruh stake pada karya yang mereka terjemahkan. Ketika penulis membuka halaman cerita mereka sendiri, aksi stake dinonaktifkan dengan penjelasan bahwa self-staking dikecualikan agar papan peringkat Stake tetap jujur; penerjemah melihat pemberitahuan yang setara.

### 7.3 Pengali Jangka Waktu

| Jangka waktu | Pengali |
|---|---|
| Kurang dari 60 hari | 1.0× |
| 60 sampai 89 hari | 1.5× |
| 90 sampai 179 hari | 2.0× |
| 180 hari atau lebih | 3.0× |

### 7.4 Boost Score

`Boost Score = INK yang distake × pengali jangka waktu`. Skor hanya masukan peringkat. Skor bukan saldo, bukan token, tidak dapat dipindahtangankan, dan tidak dapat ditukarkan. Explore menampilkan blok `Top Stake` dan papan peringkat stake lengkap, di mana setiap baris menampilkan peringkat, INK yang distake, pengali, Boost Score, dan aktivitas bacaan, sehingga stake besar tidak dapat diam-diam mengungguli karya yang benar-benar dibaca tanpa angkanya terlihat.

Contoh: 5,000 INK distake selama 120 hari menghasilkan 5,000 × 2.0 = 10,000 Boost Score dan mengembalikan 5,000 INK pada jatuh tempo.

### 7.5 Aturan yang Menjaga Staking Tetap Jujur

- Hanya INK tersedia yang dapat distake; pendapatan terkunci, escrow, dan setoran tidak dapat.
- INK yang sama tidak dapat menopang dua karya sekaligus.
- Staking tidak memberikan hak membaca, kekuasaan moderasi, atau hak terjemahan.
- Putusan pelanggaran tidak menyita stake, karena stake bukan jaminan kualitas; stake hanya berhenti dihitung untuk papan peringkat jika karya dihapus.
- Boost Score menyusut menjadi nol pada jatuh tempo, ketika pokok dikembalikan.

### 7.6 Status NFT

NFT ditampilkan di produk sebagai kartu status bertanda **Dalam pengembangan**. Hari ini tidak ada aksi cetak, aksi beli, aksi jual, dan tidak ada penerbitan INK yang melekat pada NFT.

Rancangan yang dimaksud, yang belum aktif, adalah kemajuan Boost Score sebuah karya membuka hak untuk membeli NFT karya itu. Pembeliannya akan diselesaikan dalam INK, tidak akan mencetak INK, tidak akan menjanjikan pendapatan, nilai jual kembali, atau laba, dan bersifat opsional. Setiap implementasi di masa depan akan diterbitkan sebagai versi baru dokumen ini sebelum diaktifkan, beserta analisis kontrak, kustodi, dan yurisdiksinya.

---

## 8. Peran, Lencana, dan Sertifikat

### 8.1 Pembaca

Pembaca tidak memerlukan sertifikat. Lencana pembaca mencatat bab yang telah dibaca dan rentetan bacaan saat ini, dan lencana itu terbuka dari riwayat bacaan akun itu sendiri. Membaca gratis di tempat penulis menetapkan harga nol, dan bab berbayar memerlukan hak akses yang dibeli dengan INK tersedia.

### 8.2 Penulis

Lencana penulis mencatat berapa banyak karya yang terbit dan berapa escrow yang sedang ditahan, sebesar 1,000 INK per karya. Menerbitkan memerlukan akun sah yang tertaut Pi, catatan karya yang lengkap, dan escrow. Penulis mengelola karya mereka sendiri dan terjemahan karya mereka sendiri, dan mereka dapat mengajukan banding atas pelanggaran yang terkonfirmasi satu kali per kasus.

### 8.3 Penerjemah

Lencana penerjemah mencatat jumlah pasangan bahasa dengan sertifikat `ACTIVE`. Penerjemah hanya dapat melamar pada pasangan yang mereka sertifikasi, tidak dapat melamar pada karya mereka sendiri, dan tidak dapat menerjemahkan karya yang sudah terikat kontrak ke bahasa kedua tanpa kontrak terpisah.

### 8.4 Penilai

Penilaian terjemahan kandidat memerlukan tiga hal sekaligus: **sertifikat bahasa ibu** aktif untuk bahasa yang dinilai, **sertifikat penilai** aktif untuk bahasa itu, dan status penilai (skor kepercayaan ≥ 70; pembobotan bayaran Tingkat 2 memerlukan ≥ 90). Penilai tidak pernah melihat identitas kandidat, dan penulis tidak pernah melihat komentar penilai.

### 8.5 Moderator

Moderator memegang sertifikat dalam **tepat satu bahasa** dan hanya dapat melihat kasus dalam bahasa itu. Moderasi adalah kerja sif: kasus tiba melalui dewan blind, setiap kursi membawa tenggat 24 jam, dan **tingkat peringkat** moderator — Tingkat 1 Magang, Tingkat 2 Terpercaya, Tingkat 3 Elit — diraih dari catatan keputusan, bukan dari nilai ujian.

| Aturan | Nilai |
|---|---|
| Jendela bergulir | 15 kasus terakhir yang diputus |
| Tingkat 1 → Tingkat 2 | ≥ 15 kasus, ≥ 80% kesepakatan dengan putusan akhir, ≥ 80% akurasi bergulir, ≥ 90% suara tepat waktu |
| Tingkat 2 → Tingkat 3 | ≥ 35 kasus total dengan ≥ 15 diputus di Tingkat 2, ≥ 88% kesepakatan, ≥ 86% akurasi bergulir, ≥ 95% suara tepat waktu |
| Demosi dari Tingkat 3 | akurasi bergulir di bawah 82% atau kesepakatan total di bawah 84% (minimal 10 kasus di tingkat itu) |
| Demosi dari Tingkat 2 | akurasi bergulir di bawah 75% atau kesepakatan total di bawah 76% (minimal 10 kasus di tingkat itu) |
| Tantangan ulang setelah demosi | 7 hari |
| Masa tenang | 14 hari setelah pelanggaran aturan, 30 hari setelah demosi, sebelum promosi ulang |
| Jeda otomatis | 24 jam ketika tenggat sif terlewat berulang kali |

Bobot tingkat (1,000 / 1,250 / 1,500‰) mengukur pembagian hadiah di bagian 6.6 dan komposisi dewan di bagian 6.5. Konflik kepentingan menjeda peringkat secara otomatis: memegang lencana Penulis atau Penerjemah mengunci tugas moderasi sampai peran dibersihkan.

### 8.6 Parameter Ujian

| Kredensial | Struktur | Lulus | Aturan khusus |
|---|---|---|---|
| Bahasa ibu | 12 pertanyaan / 3 kelompok berbobot | 80 | minimum 90 dtk; jeda percobaan ulang 72 jam; membuka ujian penilai |
| Penerjemah (per pasangan berurutan) | 13 pertanyaan: NOVEL ×5, COMIC ×5, kebijakan ×3; bobot 35/35/30; 7/7/10 poin | 80 | kategori kritis (arah, identitas, konflik kepentingan, pencetakan) gagal terlepas dari total; status `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Penilai | 12 pertanyaan: 3/5/4; bobot 30/40/30 | 80 | memerlukan sertifikat bahasa ibu untuk bahasa yang sama; minimum 90 dtk; jeda 72 jam |
| Moderator | 12 pertanyaan: aturan ×5, ekonomi ×5, rubrik ×2; bobot 35/35/30; 7/7/15 poin; batas 45 menit | 80 | pertanyaan kritis dipatuhi; minimum 90 dtk; jeda 72 jam; **satu bahasa per sertifikat**; sensus untuk gerbang bahasa |

Setiap ujian gratis. Tidak ada ujian yang membayar INK, dan tidak ada ujian yang dapat dibeli. Percobaan yang gagal menunggu jedanya, bukan menunggu pembayaran.

### 8.7 Pemisahan Lencana dan Peran

Lencana menjelaskan aktivitas; sertifikat menjelaskan keterampilan terverifikasi; tingkat menjelaskan keandalan peninjauan. Ketiganya adalah tiga sistem berbeda dan tidak satu pun dapat dibeli. Memegang lencana Penulis tidak menjadikan sebuah akun moderator, memegang peringkat moderasi Tingkat 3 tidak menjadikannya penilai, dan memegang sertifikat penerjemah tidak memberi wewenang penilaian.

---

## 9. Peta Jalan

Peta jalan ditulis sebagai tahap yang dapat diverifikasi, bukan daftar fitur. Setiap tahap menyebutkan apa yang harus benar sebelum tahap berikutnya dimulai.

### Tahap 0 — Fondasi (selesai di klien demo)

Model konten untuk `NOVEL` dan `COMIC`; harga bab; dompet dengan wilayah tersedia dan terkunci; buku besar entri ganda dengan kunci idempotensi; konversi tetap 100 INK = 1 Pi; antarmuka dua belas bahasa; profil, pengaturan, dan buku putih ini.

**Selesai ketika:** setiap perubahan saldo adalah transaksi buku besar yang seimbang, pengulangan tidak pernah menduplikasi transaksi, dan tidak ada layar yang dapat menampilkan saldo yang tidak ada di buku besar.

### Tahap 1 — Membaca (selesai di klien demo)

Explore, pencarian, filter, halaman cerita, pembaca bab, perpustakaan, progres bacaan, pengaturan font dan tata letak, tanda air dan penekanan salin, edisi terjemahan dengan hak aksesnya sendiri.

**Selesai ketika:** pembaca dapat berpindah dari Explore ke bab berbayar, membukanya, membacanya offline setelah dibuka, dan melihat progres yang sama di perangkat kedua.

### Tahap 2 — Ekonomi (selesai di klien demo, menunggu penyelesaian ter-hosting)

Escrow cerita, setoran lamaran terjemahan, kuncian pendapatan 90 hari, alokasi 90 / 1 / 9, pembagian terjemahan, tip, komisi undangan, setoran banding, pool evaluasi, dan pembagian pelanggaran.

**Selesai ketika:** satu tahun simulasi pembukaan, pengembalian, penarikan kembali, pembagian, dan pembulatan menghasilkan buku besar yang seimbang hingga sen terhadap berkas rekonsiliasi independen.

### Tahap 3 — Peninjauan dan Kepercayaan (sebagian besar selesai di klien demo)

Pusat Laporan dengan gerbang sensus 20 moderator, antrean tertunda, dewan blind dengan sif 24 jam dan corong suara 48 jam, penyelesaian berbobot tingkat, banding, alur laporan terjemahan dengan langkah respons 72 jam penerjemah, Pusat Peninjauan dengan sesi anonim 10 hari, tangga peringkat moderator, peringatan penulis dan pengakhiran kontrak, serta log audit untuk setiap tindakan berhak.

**Selesai ketika:** kasus pelanggaran lengkap — laporan, aktivasi sensus, kuorum, suara, putusan, banding, pengembalian dana, pembagian, dan rekonsiliasi — dapat dijalankan ujung ke ujung di antarmuka dan direkonstruksi hanya dari log audit.

### Tahap 4 — V1 Publik (ter-hosting)

Penyelesaian Pi nyata dengan setoran terverifikasi dan penarikan terantre, KYC untuk penarikan, API dan penyimpanan konten ter-hosting, pengiriman CDN dengan tautan bertanda tangan, notifikasi push, dasbor operasional, cadangan dan pemulihan titik waktu, syarat dan kebijakan privasi terbitan, tinjauan yurisdiksi atas model INK.

**Selesai ketika:** pembaca dapat menyetor Pi, membuka bab, membacanya, dan penulis dapat menarik pendapatan yang telah dilepas, dengan setiap langkah direkonsiliasi terhadap kas Pi dan rekening bank atau bursa.

### Tahap 5 — Skala

Pemisahan layanan pencarian, replika baca, cache tepi untuk bab populer, partisi log akses, pembayaran batch, QA bahasa yang diperluas, tenaga moderasi per bahasa (gerbang sensus membuat bahasa yang kekurangan tenaga menjadi terlihat sesuai rancangan), dan program NFT hanya jika tinjauan hukum dan produk di bagian 7.6 telah selesai.

**Selesai ketika:** platform mempertahankan target latensi dan rekonsiliasinya di bawah beban berkelanjutan, di setiap bahasa terpatri, tanpa menambahkan satu jalur penerbitan INK baru pun.

---

## 10. Keamanan, Kepatuhan, dan Risiko

### 10.1 Integritas Buku Besar

Saldo diturunkan dari buku besar yang hanya dapat ditambah, tidak pernah disimpan sebagai angka yang bisa diubah. Setiap operasi membawa kunci idempotensi, dan basis data menolak transaksi apa pun yang entrinya tidak berjumlah nol. Penarikan diantrekan, ditandatangani, dan direkonsiliasi terhadap kas Pi. Rekonsiliasi harian membandingkan total buku besar, total kas, dan rekening gateway; selisih memanggil operator dan membekukan penarikan sampai teratasi.

### 10.2 Kustodi dan Penyelesaian Pi

Setoran memerlukan transfer on-chain terkonfirmasi yang cocok dengan referensi akun. Penarikan memerlukan tujuan terverifikasi, permintaan bertanda tangan, dan, di atas ambang tertentu, persetujuan kedua. Biaya 0.01 Pi menutup biaya jaringan dan dicatat dalam Pi. INKBAY tidak meminjamkan, menggadaikan ulang, atau menginvestasikan Pi pelanggan; kas menahannya untuk menjamin INK yang beredar satu banding satu pada kurs tetap.

### 10.3 Perlindungan Konten

Bab dikirim halaman demi halaman melalui tautan bertanda tangan berumur pendek yang terikat pada akun dan sesi pembaca. Penekanan salin, tanda air per sesi, dan log akses mendukung pelacakan forensik atas salinan yang bocor. Hak akses diperiksa di sisi server untuk setiap halaman, sehingga menyembunyikan kontrol klien tidak pernah memberi akses.

### 10.4 Integritas Moderasi

Identitas moderator dan penilai disamarkan; bahkan daftar laporan yang dilihat moderator hanya memunculkan label `Anonymous #N`. Dewan bersifat blind: komposisi disembunyikan selama suara terbuka, dan kursi dialihkan otomatis ketika sif terlewat. Setoran membuat pemberian suara palsu menjadi mahal. Penulis, penerjemah, dan pelapor dikecualikan dari kasus yang menyangkut kepentingan mereka. Setiap putusan, suara, perpanjangan, penilaian ulang, penghapusan, dan banding ditulis ke log audit yang tidak dapat diedit oleh orang yang dijelaskannya.

### 10.5 Risiko Ekonomi

- **Risiko patokan.** Patokan 100 INK = 1 Pi adalah aturan produk, bukan harga pasar. Jika Pi sendiri kehilangan nilai, INK kehilangan nilai yang sama.
- **Risiko likuiditas.** Penarikan bergantung pada kas dan kondisi jaringan Pi. Antrean dapat memanjang saat kongesti.
- **Kekurangan pengembalian.** Pelanggaran yang terlambat dapat melebihi dana yang masih dapat dipulihkan. Kekurangan menjadi utang terlacak, bukan uang instan.
- **Konsentrasi.** Sejumlah kecil staker besar dapat mendominasi papan peringkat Boost; karena itu papan peringkat menerbitkan stake mentah dan aktivitas bacaan di samping skor.
- **Risiko permintaan.** Jika pembaca tidak membuka bab, kreator tidak memperoleh apa pun. Tidak ada subsidi yang menyembunyikan hal ini.
- **Risiko sensus.** Bahasa dengan kurang dari 20 moderator tersertifikasi menumpuk kasus tertunda alih-alih memutuskannya. Tunggakan terlihat sesuai rancangan; rekrutmen adalah satu-satunya tuas.

### 10.6 Risiko Bahasa dan AI

Terjemahan antarmuka oleh AI dapat salah menerjemahkan terminologi, itulah sebabnya dua belas bahasa terpatri diterjemahkan penuh, bahasa AI membawa peringatan, kunci yang hilang beralih ke bahasa Inggris, dan buku putih ini menyatakan bahwa teks Inggris yang berlaku. Terjemahan mesin atas konten secara eksplisit dipenalti dalam penilaian penerjemah dan penilai; terjemahan mesin bukan pengganti penerjemah tersertifikasi.

### 10.7 Risiko Regulasi dan Platform

Model INK dapat diperlakukan berbeda di berbagai yurisdiksi, dan Pi sendiri tunduk pada posisi regulasinya. Karena itu INKBAY: menjaga INK tidak dapat dipindahtangankan di luar alur yang terdokumentasi, tidak membayar imbal hasil, tidak menjual token, tidak menerbitkan ekspektasi laba, mewajibkan KYC untuk penarikan, menyimpan catatan untuk audit, dan meninjau setiap pasar sebelum peluncuran. Distribusi seluler dapat memerlukan aturan pembelian dalam aplikasi yang berbeda dari penyelesaian Pi langsung; harga per kanal akan diterbitkan terpisah bila diperlukan.

### 10.8 Risiko Operasional

Pengiriman konten, webhook pembayaran, dan tugas terjadwal adalah titik kegagalan tunggal bila tidak dipantau. INKBAY memantau latensi p95, tingkat kegagalan webhook, keterlambatan tugas, dan selisih rekonsiliasi; menjalankan cadangan dengan pemulihan titik waktu; dan melatih pemulihan layanan dari cadangan. Tugas pelepasan yang tertunda tidak pernah mengubah jumlah, hanya waktunya.

### 10.9 Apa yang Tidak Dijanjikan INKBAY

INKBAY tidak menjanjikan bahwa INK akan naik nilainya, bahwa Pi akan mempertahankan nilainya, bahwa sebuah karya akan menghasilkan, bahwa sebuah terjemahan akan dipilih, bahwa sebuah banding akan berhasil, atau bahwa sebuah NFT akan memiliki nilai jual kembali. INKBAY hanya menjanjikan aturan yang diterbitkan: kurs tetap, buku besar yang seimbang, setoran yang dapat dikembalikan bila dinyatakan, setoran yang dapat hangus bila dinyatakan, dan tenggat yang ditegakkan.

---

## 11. Lampiran Parameter

| Parameter | Nilai |
|---|---|
| Patokan | 100 INK = 1 Pi |
| Biaya penarikan | 0.01 Pi |
| Pembulatan | Bulat ke bawah ke 0.01 INK; sisa ke Surplus Rekonsiliasi (`RCN-*`) |
| Bagian kreator dari pembukaan | 90% |
| Komisi undangan | 1% dari harga buka, dari biaya platform, tinjauan 90 hari |
| Bagian platform | 9% bersih, 10% bruto |
| Rentang bagian penerjemah | 10%–80% dengan langkah 1 poin, dikunci setelah pengikatan |
| Tip | 100% ke penerima, tersedia segera |
| Kuncian pendapatan | 90 hari |
| Escrow cerita | 1,000 INK per karya, 90 hari, dihanguskan saat pelanggaran meski di tengah jangka |
| Setoran lamaran terjemahan | 200 INK, antrean 30 hari, dapat dikembalikan sampai sesi dibuka |
| Setoran tinjauan evaluasi | 2 INK per penilai yang duduk |
| Pool evaluasi | 200 + 2N INK untuk N penilai yang duduk |
| Sesi evaluasi | 10 hari, anonim, maksimal 12 penilai |
| Kriteria evaluasi | Kesetiaan makna, kewajaran, sapaan & nada, tanpa terjemahan mesin (1–5 masing-masing, bobot sama) |
| Komentar evaluasi | Minimal 20 karakter |
| Deviasi konsensus | 1.25 poin dari median membatalkan tinjauan |
| Ambang kepercayaan penilai | 70 untuk memberi suara; 90 untuk bobot Tingkat 2 |
| Bobot tingkat evaluasi | 1,000‰ / 1,500‰ |
| Sensus pusat laporan | ≥ 20 sertifikat moderator satu bahasa ACTIVE per bahasa |
| Antrean tertunda | tidak ada setoran ditahan, tidak ada kedaluwarsa, toleransi isi ulang 14 hari saat aktivasi |
| Setoran laporan pembaca | 20 INK |
| Alasan laporan | Kebijakan konten; hak cipta (karya asli); sumber palsu (karya bersumber web2); Lainnya dengan ≥ 8 karakter tulisan sendiri |
| Laporan untuk membuka kasus | 5 pembaca berbeda dalam 30 hari (setelah aktivasi) |
| Stake suara moderator | 5 INK |
| Kursi dewan | floor(40% / 30% / 10% per tingkat peringkat); cadangan floor(60% Tingkat 1) |
| Sif dewan | 24 jam per kursi, maksimal 3 pengalihan, penangguhan 7 hari per mangkir (batas 30 hari) |
| Kesimpulan dini | 100% suara yang duduk; cadangan ≥ 2/3 kursi dan ≥ 60% sah |
| Corong suara | ≥ 10 suara sah dalam 48 jam, satu perpanjangan 48 jam, di bawah itu kasus dihapus dengan pengembalian penuh |
| Kebuntuan dewan | ditangguhkan, setoran dikembalikan, dapat dilaporkan ulang setelah 30 hari |
| Seri | diselesaikan sebagai `NO_VIOLATION` |
| Bobot tingkat moderator | 1,000 / 1,250 / 1,500‰ (berdasarkan peringkat) |
| Pembagian pelanggaran | 20% pelapor benar, 80% moderator benar, dari escrow + banding + setoran kalah + stake kalah |
| Banding menang | 100% setoran pelapor dan stake kalah ke suara yang benar |
| Setoran dan jendela banding | 100 INK, 72 jam |
| Laporan terjemahan | tanpa setoran pembaca; respons penerjemah 72 jam; aksi penulis: peringatkan atau akhiri |
| Pengali stake | 1.0× / 1.5× / 2.0× / 3.0× pada 60 / 90 / 180 hari; jangka 1–180 hari |
| Boost Score | INK yang distake × pengali |
| Sertifikat moderator | satu bahasa per sertifikat; 12 pertanyaan; jeda 72 jam |
| Bahasa antarmuka | 12 terpatri, lainnya diterjemahkan AI dengan cadangan Inggris |
| Format konten | `NOVEL`, `COMIC`; tanpa audio |

---

## 12. Glosarium

**INK** — unit hitung di dalam INKBAY, tetap pada 100 INK per Pi, tercipta hanya melalui setoran dan musnah hanya melalui penarikan.

**Pi** — mata uang eksternal yang dipakai untuk mendanai setoran INK dan menerima penarikan.

**Novel** — karya berformat teks yang tersusun dari blok teks berurutan.

**Comic** — karya bergambar yang tersusun dari gambar halaman berurutan dengan lapisan teks opsional.

**Edisi** — satu versi bahasa dari sebuah karya. Edisi asal dan setiap edisi terjemahan memiliki bab, harga, dan hak akses terpisah.

**Hak akses** — hak tercatat sebuah akun untuk membaca bab tertentu dari edisi tertentu.

**Escrow** — INK yang ditahan sistem atas nama peserta untuk periode dan kondisi tertentu, seperti escrow cerita 1,000 INK atau setoran terjemahan 200 INK.

**Ember** — wilayah bernama dari saldo terkunci, seperti `translation_90d`, `story_deposit_90d`, `review_stake`, atau `stake_ink`.

**Sensus** — jumlah sertifikat moderator satu bahasa ACTIVE untuk sebuah bahasa; 20 adalah gerbang saat Pusat Laporan bahasa itu boleh membuka kasus.

**Antrean tertunda** — tahap penampungan untuk laporan sah dalam bahasa di bawah sensus: tidak ada setoran diambil, tidak ada kedaluwarsa, diaktifkan oleh peristiwa yang memenuhi syarat berikutnya.

**Dewan blind** — panel moderator untuk satu kasus, didudukkan menurut tingkat peringkat tanpa membuka komposisinya, setiap kursi terikat pada sif 24 jam.

**Sif ("My shift")** — jendela suara 24 jam sebuah kursi dewan; melewatkan satu sif mengalihkan kursi itu dan menggantungkannya untuk penjadwalan mendatang.

**Pembagian** — pembagian terbitan atas bagian kreator sebuah edisi terjemahan antara penulis dan penerjemah.

**`split_unset`** — status yang memblokir pembukaan ketika edisi terjemahan tidak memiliki kontrak dengan pembagian terbitan.

**Penarikan kembali** — pembalikan pembayaran yang telah dilepas atau terkunci setelah pelanggaran terkonfirmasi, termasuk pengembalian proporsional ketika kuncian sudah kedaluwarsa.

**Surplus Rekonsiliasi** — akun yang menerima sisa pembulatan, bertanda kode kasus `RCN-` (`RCN-RV-` untuk sesi evaluasi).

**Tingkat peringkat** — tingkat keandalan moderator (Magang, Terpercaya, Elit) yang diraih dari akurasi dan ketepatan waktu sif; ia mengukur kursi dewan dan bobot hadiah.

**Tingkat penilai** — tingkat setara di dalam sesi evaluasi perekrutan, diturunkan dari skor kepercayaan; ia memberati pembayaran (200 + 2N).

**Boost Score** — INK yang distake dikalikan pengali jangka waktu; hanya sinyal peringkat.

**Penilai bahasa ibu** — akun yang memegang sertifikat bahasa ibu ditambah sertifikat penilai untuk bahasa yang sama.

**Bahasa terpatri** — salah satu dari dua belas bahasa antarmuka yang diterjemahkan penuh: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Dokumen ini adalah versi 2.0. Setiap perubahan pada kurs, setoran, tenggat, ambang, atau alokasi diterbitkan sebagai versi baru, dengan tanggal berlaku dan jenis transaksi buku besar yang terpengaruh.*
