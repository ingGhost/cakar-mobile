# Status pengembangan CAKAR

## B10 · Development harian

Dev debug mendukung reverse ADB ke API 8002 dengan Firebase Development. Profil UAT local tetap terisolasi. Flutter analyze bersih dan 156 tes lulus dengan penghapusan akun diaktifkan untuk pengujian.

B10 · M-07 dan M-90 kini menempatkan judul panjang di area gulir ketika toolbar tidak cukup. Flutter analyze bersih. 50 tes identitas, desain dan permukaan lulus, termasuk 14 kombinasi terang/gelap pada 320 × 640 dan teks 180%. Reproduksi dengan `flutter test --dart-define=CAKAR_VISUAL_EVIDENCE=true --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true test/mobile_surfaces_test.dart test/identity_access_test.dart test/design_system_test.dart`. Hasil render widget ada di build/visual-evidence. [Status QA dan batas pengujian](https://github.com/ingGhost/cakar-backend/blob/development/docs/development/B10-NATIVE-QA.md).


B10 · [Matriks](../qa/Requirement-Acceptance-Matrix.csv) selaras dengan backend untuk 90 kriteria. 78 PASS, 11 PARTIAL, 1 DEFERRED. [Kandidat Android dan batas bukti](B10-ANDROID.md).

**B07-R · #52 / #54** Rincian pinjaman dan profil memakai baris adaptif. Estimasi sisa pokok M-53 hanya untuk pratinjau. Analyzer bersih dan 34 tes terarah lulus. Smoke Android #108 mencakup pembuatan dompet pertama di lingkungan uji.

**B07-R · #38 / #50 · Review** Bootstrap, akses, dompet pertama, PIN, profil, preferensi, konfirmasi hapus dan status pengumuman diselaraskan. Analyzer bersih, 140 tes lulus. [Cakupan per layar dan batas bukti](../qa/B07-R-MOBILE-PREVIEW.md). Kanal pembaruan wajib belum tersedia.

**M-70 dan M-72 · #38 / #53** [PR #106](https://github.com/ingGhost/cakar-mobile/pull/106) terintegrasi di development pada 3307423. Ringkasan laporan kini memuat grafik tiga bulan saat area grafik terlihat. Detail tren membuka bagian teratas tanpa membawa posisi gulir ringkasan. Flutter analyze bersih dan 14 tes laporan lulus. [Cakupan bukti Android](../qa/B07-R-MOBILE-PREVIEW.md). MQA-04 tetap PARTIAL.

**B07-R · #38 · PARTIAL** [Penyelarasan mobile dengan 46 referensi HTML](../qa/B07-R-MOBILE-PREVIEW.md). Hierarki beranda, menu Catat, kartu keuangan, kontrol formulir dan navigasi diperbarui. Jalur detail tagihan ke pelunasan dini diverifikasi sampai formulir pada APK lokal API 37. 19 tes tagihan lulus. MQA-04 tetap terbuka.

**B09-001 · AC-NFR-07 · M-90** Kegagalan koneksi dan timeout dibedakan dari respons HTTP. Riwayat, tagihan, pinjaman, dompet, ringkasan serta laporan memakai pesan pemulihan sesuai jenis gangguan. Simpan transaksi manual tanpa respons meminta pengguna memeriksa riwayat setelah tersambung kembali. Identitas operasi, validasi server dan kebijakan akses tidak berubah.

- Flutter analyze bersih. 64 tes transaksi, retry, tagihan, pinjaman, dashboard, laporan dan dompet lulus. Dua tes klasifikasi tambahan lulus untuk Indonesia dan Inggris, termasuk pembatalan dan HTTP 401/403/409/422/503.
- APK local debug di AVD read-only API 37, Auth Emulator dan cakar_test. Radio Wi-Fi dan data AVD dimatikan. Riwayat dan tagihan menunjukkan koneksi tidak tersedia. Setelah kedua radio diaktifkan, retry memuat tagihan dan riwayat, lalu force-stop dan buka ulang memulihkan beranda tanpa login ulang, saldo Rp64.150.
- [Bukti kehilangan respons setelah commit](https://github.com/ingGhost/cakar-backend/issues/49#issuecomment-8189861654) tetap berlaku untuk jalur replay yang tidak diubah. Tidak ada antrean tulis offline.
- Koreksi sintetis Rp19 dengan catatan QAOffline07 saat kedua radio mati menunjukkan Transaction unconfirmed, mempertahankan draf setelah tersambung, lalu dibuang secara eksplisit. Saldo setelah refresh Rp64.150. PostgreSQL 17, cakar_test, skema cakar, cakar_test_app non-superuser, READ ONLY menghasilkan nol baris dengan penanda tersebut. Uji widget memeriksa satu panggilan simpan dan tanpa pesan sukses.
- SHA-256 APK terpasang dan berkas debug sama, `78474776ada8492f542369e801ff684f949a4ea68d711eff60cbd24db28dfeed`. Bukti perangkat mencakup riwayat, tagihan, koreksi manual dan sesi. Modul lain diuji otomatis. Distribusi pembaruan wajib dan QA target tetap terpisah.

**B07-R · M-20/M-90 · #50 · B09** Riwayat transaksi sekarang membedakan periode kosong dari hasil pencarian atau filter jenis, kategori dan dompet tanpa kecocokan. Aksi Hapus filter memakai reset yang sama dengan tombol silang. Pada AVD API 37, pencarian sintetis tanpa hasil sebelumnya menampilkan periode kosong. APK baru menampilkan No matches dan Clear filters, lalu mengembalikan riwayat dan total pengeluaran terfilter Rp1.650 setelah reset.

- Format dan Flutter analyze bersih. 13 tes transaksi lulus, termasuk pemulihan filter, live region, retry dan pagination. Satu tes konflik 409 tambahan lulus terpisah dengan repository uji. Draf tetap ada, tidak ada pesan berhasil atau kirim ulang dan keluar meminta konfirmasi.
- APK debug lokal memakai Auth Emulator dan cakar_test. SHA-256 berkas dan instalasi sama, `b514bfb7fb38dc8ab736e70717fef4a98c8579e4d53c75e81eca309eade39067`.
- TalkBack API 37, Tab dari pencarian ke Clear filters, This month, Today, Expense, Income, Wallet, Category, tiga baris transaksi dan New transaction. Teks keluaran TalkBack saat kembali ke baris tagihan memuat nama, dompet dan nominal sintetis. Gestur geser ADB tidak memindahkan fokus dari input, sehingga navigasi gestur dan seluruh narasi lintas layar tetap PARTIAL. Kanal pembaruan wajib DEFERRED.

**B09-002 · M-10 · AC-NFR-09** Kartu dompet dan pintasan beranda sekarang menyatakan peran tombol. Pada pembesaran 150% ke atas kedua kelompok disusun vertikal. Di 320 dp label navigasi sebelumnya terpecah di tengah kata, termasuk Transactions pada 130%. Label kini memakai satu baris dengan penyesuaian ukuran jika ruang sempit dan tooltip saat ditekan lama. Label semantik tetap lengkap.

- Flutter analyze bersih. Dashboard, navigasi dan laporan lulus 19 tes. Setelah koreksi navigasi, 4 tes navigasi dan design system lulus, termasuk pemeriksaan Inter dua bahasa pada 100%, 130%, 150% dan 200%, posisi Catat dan target sentuh 48 dp.
- Tes widget 320 dp pada 200% memeriksa bahasa Indonesia mode terang dan Inggris mode gelap, ukuran dan label target Android, peran tombol, serta penyamaran nominal.
- Setelah penambahan jarak antarlabel, dua tes navigasi lulus kembali. Pada AVD read-only Android API 26, 320×640, skala 150%, UI Automator mengenali kedua kartu dompet sebagai android.widget.Button yang dapat diketuk. Instalasi pembaruan lokal memulihkan sesi sintetis dan menu Catat terbuka. SHA-256 APK dan base.apk sama, `f10ea008aaa861fdb7f7a99773ee11e049ef65697a8a869a11e911ebf9e87578`.
- Pengujian ini memakai Auth Emulator dan cakar_test. Belum memverifikasi narasi TalkBack pada seluruh layar, perangkat fisik atau kanal pembaruan wajib. Kartu ingGhost/cakar-backend#63 dan #38 tetap terbuka.

**B07-R · M-10 · #38 #51** Logo sesuai tema, ringkasan saldo dan arus kas, estimasi, pintasan, kartu dompet serta tagihan dari API. Rasio lunas hanya tampil bila semua target diketahui dan seluruh bulan termuat. Dialog konfirmasi pembayaran dapat menumpuk tombol pada lebar 320 dp dan teks 200%. Label aksesibilitas untuk memuat ulang saat data tersedia diperbaiki dari Try again ke Refresh.

Flutter analyze bersih. Sebanyak 33 tes di dashboard, home_navigation, reports dan bills lulus. Lima tes dashboard lulus kembali setelah perubahan label. Pada APK debug lokal API 26, Auth Emulator dan cakar_test, daftar dompet serta detail tagihan terbuka dari dashboard. Nominal tersembunyi pada empat posisi gulir di hierarki Android. APK setelah koreksi label mempertahankan sesi dan penyamaran saat diperbarui, memuat ulang melalui Refresh dan menampilkan kembali saldo Rp64.150. SHA-256 berkas dan instalasi sama, `2ea200aff758c1d19098b8130d29d3a64e2d19283e5c2c2d2dbc6193f67e0297`. Kanal pembaruan wajib tetap DEFERRED.
**B09 · #35 · AC-UX-01–05** APK local debug 091c56c, Android API 26, 320 × 640, Auth Emulator dan cakar_test. Privasi ringkasan menyembunyikan teks rupiah dari hierarki aksesibilitas Android sebelum dan sesudah penghentian proses. Setelah saldo ditampilkan lagi, Catat membuka tujuh pilihan. Pengeluaran memakai dompet terakhir, chip kategori pertama dan tanggal bawaan tanpa detail opsional. Tiga percobaan otomatis dari ketukan Catat sampai saldo baru terdeteksi UI Automator memerlukan 7,43 / 7,26 / 7,01 detik (median 7,26 detik, termasuk waktu tunggu skrip, bukan ukuran kecepatan manusia). Nilai sintetis Rp13, Rp17 dan Rp19 muncul sekali masing-masing. Saldo Rp64.199 menjadi Rp64.150. LedgerRead dengan cakar_test_app dalam transaksi baca-saja menghasilkan jumlah yang sama dan nol jurnal tidak seimbang untuk pemilik ini.

Tes dashboard baru menggunakan tema gelap, bahasa Indonesia, lebar 320 dp dan teks 150%. Saat privasi aktif, tidak ada nominal di widget teks maupun semantik. Menampilkan ulang saldo tidak memuat ulang API. Flutter analyze terarah dan flutter test --no-pub test/dashboard_test.dart --plain-name 'Dashboard hides' lulus. Bukti pelengkap ada di #51 (navigasi), #54 (preferensi dan kunci), serta pengujian ranking B03-002 backend. QA perangkat lintas fitur tetap dicatat di ingGhost/cakar-backend#63.

**B09 · Pemulihan akses** M-04 dan M-90 · #50. Aksi pemulihan setelah gagal daftar mengikuti status sesi. Tanpa sesi, pengguna dapat kembali ke Masuk, tanpa menampilkan aksi keluar atau membocorkan alamat duplikat. Flutter analyze terarah bersih. Sepuluh tes identitas lulus. Regresi API 26 menolak form kosong, menampilkan pesan generik untuk alamat duplikat dan berhasil kembali ke form masuk.

**B09 · Verifikasi akun** M-03–07 · #50. Alamat tersamarkan dan hitung mundur 60 detik di M-05. Pemeriksaan ulang tidak mereset batas kirim ulang. Firebase tetap memutuskan status verifikasi.

Analisis terarah bersih dan 9 tes identitas lulus. APK lokal API 26, Auth Emulator demo-cakar dan cakar_test. Daftar, periksa ulang sebelum verifikasi tetap terkunci, kirim ulang menghasilkan kode baru, penerapan kode emulator dan pemeriksaan berikut membuka onboarding. Lewati dompet, logout, minta reset dengan respons generik, terapkan kode reset di emulator dan masuk dengan sandi baru membuka dashboard kosong. Kode diproses lewat API emulator, tanpa menguji pengiriman email nyata atau browser email.

**B09 · M-23 (#31)** Pemilih memakai tiga saran aktif sesuai jenis transaksi. Pencarian dan pagination tetap memakai katalog, tanpa pengulangan ID. Refresh dan mutasi katalog memuat ulang saran.

Analisis terarah bersih. 16 tes katalog dan transaksi lulus. APK lokal API 26 menampilkan saran, pencarian Belanja hanya satu hasil, nominal 113 tetap utuh setelah memilih dan draf dibuang tanpa menyimpan. M-25 menerima teks tempat opsional.

**B09 · M-86.** [#54](https://github.com/ingGhost/cakar-mobile/issues/54). Penghapusan akun mensyaratkan persetujuan dampak dan sandi. Analisis bersih, 11 tes dengan fitur aktif dan satu tes fitur nonaktif lulus. Pada Android API 26, konfirmasi diblokir sebelum persetujuan, sandi kosong ditolak dan Batal mereset persetujuan. Regresi ini tidak menghapus akun.

**B09 · Catat dan Beranda.** [#51](https://github.com/ingGhost/cakar-mobile/issues/51) mencakup tujuh aksi M-30 dan penyegaran setelah penyimpanan. [Tes regresi](B09-LOCAL-QA.md#catat-dan-beranda) mencakup pengeluaran dan pembatalan di Android API 26.

**B09 · M-64.** [Kartu #40](https://github.com/ingGhost/cakar-mobile/issues/40). Jenis dan riwayat jadwal terlihat di daftar. Analisis terarah bersih dan 15 tes tagihan lulus. [Regresi Android API 26](B09-LOCAL-QA.md#kelola-jadwal) mencakup jeda, lanjut, ubah dan akhiri dengan tunggakan.

**B09 · M-43/M-44.** [Kartu #39](https://github.com/ingGhost/cakar-mobile/issues/39). Tinjauan transfer menampilkan total keluar dan nilai masuk. Mutasi dompet yang sukses memuat ulang Beranda. Empat tes widget lulus, analisis terarah bersih, [regresi APK lokal](B09-LOCAL-QA.md#dompet-dan-hak-akses) lulus.

**B09 · Dompet dan hak akses.** [Bukti lokal](B09-LOCAL-QA.md#dompet-dan-hak-akses) mencakup pengarsipan bersaldo, pemulihan, penyuntingan metadata, batas hak dompet dan pemulihan konfigurasi. Matriks pada checkpoint ini memuat 52 PASS, 37 PARTIAL dan 1 DEFERRED.

**B09 · Hak dompet di Android.** Tindakan dompet, Catat dan pemilih dompet kini memeriksa hak aktif. Data yang hilang atau gagal dimuat tidak memberi akses. Analisis Flutter bersih, 20 tes lulus awal dan regresi satu permintaan berlebih selesai pada uji ulang 5 tes layar dompet. Flag dan override lulus PostgreSQL 2 tes dengan 34 asersi. Android API 26 menampilkan batas saat dua dompet aktif memenuhi kuota dua. Sesudah override diakhiri, API dan APK kembali mengizinkan penambahan. Tidak ada perubahan privilege.

**B09 · REP-01–05.** [Rekonsiliasi laporan](B09-LOCAL-QA.md#laporan-dan-rekonsiliasi) lulus secara fungsional. APK local c116a84 terpasang dan dibuka pada API 26 dengan akun sintetis. Matriks saat checkpoint ini memuat 49 PASS, 40 PARTIAL dan 1 DEFERRED.

**B09 · REP-02.** M-70 kini menyajikan kewajiban bulan kini dan tunggakan terpisah lewat komponen yang juga dipakai di Beranda. Rincian memperhitungkan privasi dan membedakan estimasi serta nominal yang belum pasti. Empat tes terarah lulus dan analisis bersih. [Bukti periode, kategori dan tren sebelum penambahan rincian](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8218026617).

**B09 · Rekonsiliasi M-73.** Baris pendapatan bersih tidak lagi hilang diam-diam jika endpoint ringkasan gagal. Bulan mengikuti respons rekonsiliasi, nilai salah periode ditolak dan tombol coba lagi hanya memuat ringkasan. Delapan tes laporan lulus dan flutter analyze modul bersih. Fixture November serta Desember 2026 di cakar_test cocok antara tren, dashboard dan rekonsiliasi dengan selisih Rp0. [Preferensi dan penyembunyian nominal di API 26](https://github.com/ingGhost/cakar-mobile/issues/54#issuecomment-8217972925) direkam sebelum perbaikan baris ini.

**B09 · Kunci dan akses Console.** UX-05, ADM-01 dan ADM-02 lulus berdasarkan bukti Android, login MFA, isolasi sesi, batas percobaan dan rekonsiliasi dashboard. [Rincian](B09-LOCAL-QA.md#kunci-aplikasi-dan-console). Matriks saat checkpoint ini memuat 44 PASS, 45 PARTIAL dan 1 DEFERRED.

**B09 · Pengingat.** [Hasil pengujian perangkat](B09-LOCAL-QA.md#pengingat-android) mendukung AC-REM-01 sampai 04. Notifikasi muncul setelah AVD dinyalakan kembali dan ketukan membuka riwayat. APK local `7d176de` khusus QA. Matriks mencatat 41 PASS, 48 PARTIAL dan 1 DEFERRED.

**B09 · Bahasa notifikasi Android.** Verifikasi alarm API 26 menemukan isi berbahasa Indonesia meski UI memakai Inggris dari sistem. Sinkronisasi kini mengikuti bahasa hasil resolusi aplikasi. Flutter analyze dan uji lifecycle lulus untuk bahasa sistem, pilihan eksplisit, kembali ke sistem, ID stabil dan logout. Pengujian perangkat dan bukti #58 dicatat terpisah.

**B09 · Pengaturan pengingat.** Flutter analyze bersih dan tiga tes widget pengingat lulus. Setelah preferensi diterima server, kegagalan izin Android memunculkan tindakan untuk membuka pengaturan perangkat. Kesalahan memuat preferensi dapat dicoba ulang. Label H−1 menggunakan bentuk tunggal dalam bahasa Inggris. Bukti jadwal Android mengikuti ingGhost/cakar-backend#58.

**B09 · Pembayaran tagihan dan transaksi.** [Bukti fungsional](B09-LOCAL-QA.md#transaksi-dan-tagihan) mencakup transaksi manual, koreksi, filter, cicilan, penautan dan pembatalan melalui APK local. Matriks kedua repo kini selaras untuk 90 ID. Tercatat 37 PASS, 52 PARTIAL dan 1 DEFERRED. QA lintas layar dan persetujuan rilis tetap terbuka.

**30 Desember 2026 · M-20 dan M-21.** Setelah pembatalan manual dari Android API 26, saldo pulih tetapi snackbar menyatakan transaksi disimpan. Konfirmasi kini menyatakan pembatalan dalam bahasa Indonesia dan Inggris. Pesan kegagalan menyebut riwayat transaksi dan dapat dicoba lagi. Flutter analyze dan 12 tes transaksi lulus, termasuk pemulihan daftar setelah kegagalan halaman awal dan berikutnya tanpa duplikasi.

**30 Desember 2026 · M-20, ingGhost/cakar-backend#49.** APK API 26 menampilkan label pencarian terpotong ketika kueri terisi. Perbaikan memberi ruang di bawah header, dengan tes posisi label pada lebar 320 dp. Flutter analyze bersih dan 10 tes transaksi lulus. Filter hari, jenis, dompet, kategori dan catatan menghasilkan satu pengeluaran Rp70.000 pada fixture. Pencarian tanpa hasil mengosongkan daftar dan mereset kedua total ke Rp0.

**30 Desember 2026 · M-60/M-61/M-63, #40.** Checklist membuka formulir peninjauan pembayaran tanpa menulis data. Status belum dibayar, sebagian dan lunas mengikuti server. Baris tetap membuka detail dan estimasi ditampilkan sekali. Flutter analyze bersih, 14 tes tagihan lulus. APK 446d0bd sebelum perubahan membuktikan pencatatan dan pembatalan Rp350.000, saldo dan selisih rekonsiliasi kembali ke awal. Verifikasi pintasan pada APK baru masih terbuka.

**30 Desember 2026 · B04 dan B09.** [Regresi Android API 26](B09-LOCAL-QA.md#regresi-pinjaman-api-26) melengkapi AC-DEB-01–04 untuk empat kombinasi utang dan piutang, pembayaran, koreksi dan pembatalan dengan selisih rekonsiliasi Rp0. QA visual dan aksesibilitas menyeluruh masih terbuka pada #52.

**B09 · M-53, M-63, M-66.** Pengujian APK 531dae8 di API 26 menemukan pesan batas lama terlihat di belakang dialog konfirmasi. Pesan kini dibersihkan setelah input valid. Dialog tagihan dan pelunasan menolak pembukaan ganda. Pembatalan pembayaran menunjukkan biaya, tanggal dan dompet asal dari pembayaran tersimpan. Konfirmasi pinjaman lama menjelaskan bahwa tidak ada perubahan kas awal. Flutter analyze bersih dan 17 tes widget/unit lulus. Tidak ada perubahan payload atau aturan ledger.

**B09 · M-70, M-72, M-73 ke M-20.** Ringkasan dan rekonsiliasi membuka riwayat sesuai bulan server dan dompet terpilih, termasuk arsip. Tab aktif mengikuti pilihan saat layar sempit. Warna latar grafik netral membedakan nilai nol. Kegagalan laporan dapat dicoba ulang dengan filter yang sama. Flutter analyze bersih, sembilan tes transaksi dan tujuh tes laporan lulus. Pada API lokal, dua periode dan dua dompet menghasilkan selisih nol. Regresi perangkat setelah perubahan masih terbuka.

**B07-R · M-22 dan M-24.** Pilihan dompet aktif memungkinkan pembuatan dompet dengan tanggal profil dan pemilihan hasil server tanpa mengirim transaksi. Keluar dari draf yang berubah meminta konfirmasi. Flutter analyze bersih, 14 pengujian terkait lulus. Verifikasi perangkat masih mengikuti #31.

**M-21/M-51 · Buka sumber yang tepat.** Detail transaksi dan pembayaran pinjaman bertaut membuka periode tagihan aktif. Pembayaran pinjaman mandiri membuka detail pinjamannya. Transfer dan adjustment membawa ID dompet. Snapshot OpenAPI 1.0.13 identik dengan backend PR #114. Flutter analyze bersih dan 13 tes Flutter lulus. QA Pending untuk alur perangkat. [Detail transaksi #31](https://github.com/ingGhost/cakar-mobile/issues/31).

**BR-05 · Tanggal profil pengguna.** Mobile mengambil zona waktu dari respons autentikasi profil dan provisioning. Perubahan zona profil memicu pembaruan sesi. Tanggal awal transaksi, transfer, adjustment, pinjaman, pembayaran, tagihan dan pemilihan periode memakai kalender akun. Penghitungan tanggal mencakup pergantian bulan Jakarta dan Makassar serta pergantian tahun New York. Flutter analyze bersih dan 31 tes terarah lulus. Uji perubahan zona di Android masuk batch QA. [Profil #54](https://github.com/ingGhost/cakar-mobile/issues/54).

**B09 · Penolakan akses dari API privat.** Ketika API mengenali maintenance, versi minimum atau akun yang diblokir, aplikasi segera memuat ulang kebijakan dan memeriksa sesi. Navigasi privat disembunyikan saat pemeriksaan ulang akibat penolakan. Respons penolakan fitur tetap ditangani di layar terkait. Flutter analyze serta 16 tes Flutter terarah lulus, termasuk respons biner pengambilan foto setelah refresh token. QA Pending untuk perangkat. [Kartu M-01/M-02](https://github.com/ingGhost/cakar-mobile/issues/50).

**B07-R M-53/M-63 · Validasi sebelum konfirmasi.** Form memeriksa batas alokasi dari respons server dengan bilangan bulat eksak. Koreksi mengganti pokok sebelumnya dan memisahkan biaya. Ringkasan pilihan dompet, utang, dan pembayaran menghormati preferensi sembunyikan saldo. Flutter analyze bersih. Dari 22 kasus, 21 lulus pada eksekusi awal dan satu tes tagihan lulus setelah langkah scroll untuk tombol di luar viewport diperbaiki. Uji perangkat dan tangkapan layar berstatus QA Pending. [Utang](https://github.com/ingGhost/cakar-mobile/issues/52) · [Tagihan](https://github.com/ingGhost/cakar-mobile/issues/40).

**B07-R M-11 · Masa tayang pengumuman.** Periode tampil dalam bahasa dan waktu perangkat, termasuk pengumuman tanpa tanggal akhir. Beranda dan detail memperbarui daftar saat batas tayang terlewati. Siklus penyegaran akses lima menit di foreground juga memuat ulang pengumuman aktif. Empat tes widget terarah serta Flutter analyze lulus. Bukti perangkat untuk perubahan ini berstatus QA Pending. [Kartu M-11](https://github.com/ingGhost/cakar-mobile/issues/51).

**B09-001 · Konfirmasi saldo dan retry.** Aplikasi memakai UUID yang sama saat pengguna menyetujui peringatan saldo. Setelah respons ambigu, penyimpanan Android yang terikat ke akun dan origin kini mencakup dompet, transfer, adjustment, pinjaman, pembayaran dan tagihan. Penyimpanan berisi UUID terenkripsi. Batas input indeks mendukung 180 alokasi. Flutter analyze dan kompilasi Kotlin lulus. Sebanyak 21 tes Flutter dan 2 tes PostgreSQL dengan 19 assertion lulus. Interupsi proses pada perangkat untuk rute tambahan berstatus QA Pending. [Kartu B09-001](https://github.com/ingGhost/cakar-backend/issues/62).

**M-02 · Pembaruan opsional saat sesi dipulihkan.** Pesan yang sebelumnya tersedia di layar identitas juga tampil pada dashboard setelah cold start dengan sesi aktif. Tombol Later menyembunyikan pesan untuk build yang sama selama proses aplikasi berjalan. Kebijakan minimum dan maintenance tetap diputuskan server. Flutter analyze bersih dan 8 tes widget terkait lulus. APK local API 37 memulihkan sesi dan menampilkan pesan dari revisi 694. Dialog dapat dilewati dan dashboard tetap dapat digunakan. Baseline uji dipulihkan ke revisi 695. Verifikasi perangkat untuk pembaruan wajib melalui kanal distribusi yang disetujui masih terbuka. [Kartu M-02](https://github.com/ingGhost/cakar-mobile/issues/50).


M-20/M-21 · #31. Daftar menampilkan transaksi manual bersama pembayaran tagihan. Label kini menjelaskan bahwa total pemasukan dan pengeluaran mengikuti transaksi manual terfilter dari API. Baris dan detail tagihan tetap menunjukkan sumber meskipun nama kategori tersedia. Tidak ada perubahan kontrak atau perhitungan di perangkat.

Enam tes transaksi dan flutter analyze lulus. APK local debug pada API 37 membuka sesi, menampilkan ringkasan dan mengarahkan transaksi tagihan ke modul asal. Periode hasil perubahan Console A-37 tampil lunas, dengan tanggal terbaru. Uji ini memakai data sintetis.

M-10 dan M-80 · Navigasi ringkas. Sebelum perbaikan, label Transactions terpotong pada lebar 320 dp. Tab berbagi ruang dengan tetangganya, tombol Catat tetap di tengah dan teks besar dapat membungkus. Tes widget Inter pada skala 100%, 130% dan 200% dalam dua bahasa menguji label, semantik serta target sentuh 48 dp. Dua tes navigasi lulus dan flutter analyze tidak menemukan masalah. APK debug lokal pada AVD API 37 berhasil dipasang, membuka sesi, berpindah ke empat tab dan menampilkan enam pilihan Catat. Pengujian ini tidak mencakup seluruh state pengumuman. [Issue #51](https://github.com/ingGhost/cakar-mobile/issues/51)

**B07-R M-71 — detail kategori laporan.** APK debug di AVD API 37 membuka rincian kategori dan menunjukkan total serta periode yang sama dengan API `cakar_test`. Judul kategori yang terpotong pada layar 320 dp dengan font 130% dipindahkan ke konten yang bisa membungkus teks dan ditandai sebagai heading. Verifikasi perangkat memperlihatkan nama kategori lengkap pada tema terang dan gelap. Ini belum mencakup semua state M-70–73 atau pengujian TalkBack penuh. [Kartu laporan #53](https://github.com/ingGhost/cakar-mobile/issues/53)

**B07-R M-21–25 — foto bukti setelah proses Android berhenti.** Saat startup aplikasi menangani hasil picker yang tertinggal dan membuang hanya salinan dalam cache privat. Jika Android tidak mengirim kembali hasilnya, penanda satu bit menyimpan fakta bahwa pemilihan belum selesai. Editor meminta pengguna memilih ulang; foto lama tidak dipratinjau, dipasang ke transaksi lain, atau diunggah otomatis. Analisis dan delapan tes terfokus lulus. Pada APK debug lokal AVD API 37, proses aplikasi dihentikan ketika picker berada di depan. Setelah picker ditutup dan aplikasi dibuka dengan PID baru, formulir menampilkan pesan memilih ulang tanpa pratinjau atau aksi unggah. Verifikasi seluruh state visual dan integrasi R2 tetap terbuka. [Kartu foto bukti #31](https://github.com/ingGhost/cakar-mobile/issues/31) · [Induk B07-R #38](https://github.com/ingGhost/cakar-mobile/issues/38)

**B07-R dan B09 lokal — bukti parsial.** APK lokal API 26 lulus pemulihan sesi, navigasi, daftar dompet, histori, utang/piutang, tagihan dan cicilan, rekonsiliasi serta pengingat. Transfer Rp 25.000 dan pembayaran cicilan Rp 150.000 dari APK menggunakan fixture sintetis, masing-masing terverifikasi sekali dari API dengan selisih rekonsiliasi Rp 0. Lihat [bukti UI](B07-R-UI-AUDIT.md) dan [board pengembangan](GITHUB-PROJECT.md). Acceptance QA menyeluruh dan B10 masih menunggu gate.

[GitHub Project dan mapping backlog](GITHUB-PROJECT.md) menyatukan status GitHub kedua repository. Inventaris B07-R dan matriks QA tetap menjadi acuan bukti.

**B02-R — IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED.** [Bukti](B02-R-PHASE-REVIEW.md) · [Backlog B09](../qa/B09-MOBILE.md). PO mengizinkan implementasi berlanjut setelah integrasi PR ke development. Belum ada penerimaan QA akhir.

**Riwayat B02 — Dompet dan financial ledger.** Kedua PR B01 sudah di-merge ke development. Pengujian perangkat fisik B00 tetap dikecualikan sesuai keputusan PO. [Roadmap eksekusi](Development-Roadmap.md) menentukan dependensi.

| Tugas | Status | Bukti |
|---|---|---|
| B00-001 | Approved | Audit dokumen dan lingkungan diterima. |
| B00-002 | Approved | Flutter 3.50.4, Dart 3.14.4, JDK mobile 25 dan Android SDK 36 diverifikasi pada setup. |
| B00-003 | Approved | Laravel/Filament bootstrap, build Vite dan tes fondasi. Panel admin fail-closed. |
| B00-004 | Approved | Empat APK debug dapat dipasang berdampingan dan diluncurkan pada AVD Android 8.0 (API 26). ID paket berbeda; compile/target API 36. |
| B00-005 | Approved | Kedua repo memiliki status, traceability dan checkpoint terpisah. |
| B00-006 | Terverifikasi, penerimaan akhir arsitek tertunda | PostgreSQL 17.11, 41 migrasi dan 40 tabel pada tiap skema. Rollback/reapply hanya di cakar_test. 15 integrasi/88 assertion dan 4 smoke/12 assertion lulus pada checkpoint backend. |
| B00-007 | Emulator lulus; uji fisik dikecualikan untuk B00 | Format/analyze dan 6 tes lokal lulus. Dua tes integrasi lulus pada masing-masing emulator API 26 dan API 37. APK debug `id.cakar.app.local` (min API 26; compile/target 36) berhasil diinstal dan diluncurkan di kedua emulator. |
| B00-008 | Terverifikasi lokal | Redocly OAS 3.1, 70 operasi, cakupan backlog dan 5 validasi contoh lulus. Hash snapshot cocok dengan backend. |
| B00-009 | Kelanjutan lokal diizinkan PO | Uji perangkat fisik B00 dikecualikan. Penerimaan akhir B00-006 oleh Software Architect masih terbuka. |
| B01-001 | Login/MFA lulus dengan admin sintetis; Console tetap terkunci | Migrasi recovery ke-42 sudah dijalankan pada kedua target CAKAR. PostgreSQL uji meluluskan login/TOTP/logout, kode recovery sekali pakai, konkurensi, dan ACL. |
| B01-002 | Firebase Development dan API terverifikasi | Token Email/Password nyata diterima untuk profil di `cakar_test`. Akses ditolak setelah identitas dinonaktifkan. UID sintetis dan fixture dibersihkan. APK dev dibangun. Login, provisioning, dan logout lulus pada emulator Android API 26 dengan Auth Emulator dan Laravel. |
| B01-003 | Metadata, penugasan, override dan guard kuota lulus di uji terisolasi | Console, profil dan resolver PostgreSQL terverifikasi. Kuota dompet diuji dengan dua sesi runtime; operasi dompet UI menyusul pada B02. |
| B01-004 | Provisioning API terverifikasi | Pembuatan profil, kategori, preferensi, dan paket Free bersifat atomik dan dapat diulang. Onboarding wallet mengikuti B02. |
| B01-005 | HTTP, worker purge sintetis dan dialog Flutter lulus | PostgreSQL menguji penutupan akses, retry, purge jurnal/foto dan isolasi owner. Aktivasi, role request, Firebase/R2 nyata, restore dan replay tombstone tertunda. |

| B02-001 | Backend di-merge | Posting, reversal, nilai rupiah eksak dan replay backend sudah diverifikasi. |
| B02-002 | REST, Console dan Android terverifikasi | Android API 26 dengan Firebase Auth Emulator membuat dompet dan membaca saldo awal/histori dari Laravel, memakai PostgreSQL cakar_test. Widget memeriksa total eksak dan histori dompet arsip. |
| B02-003 | REST, Console, widget dan Android terverifikasi | Android API 26 lulus untuk transfer IDR 5.000 dengan fee IDR 1.000, lalu penyesuaian dengan pratinjau delta server. Backend PostgreSQL lulus 15 tes/283 assertion. |

Bukti akhir B02 mencakup 11 tes Flutter, analyzer tanpa temuan, dan dua skenario Android API 26 menggunakan Firebase Auth Emulator dan Laravel di PostgreSQL `cakar_test`. Kode backend B02-003 terverifikasi pada `8317a83` di development. B03 menunggu review B02.

**B02-R** 44 migrasi, bootstrap lokal HTTP 200, 34 tes PHP, 7 tes publikasi/Console, 14 tes Flutter, 2 tes Android terdahulu dan 18 tes PostgreSQL tambahan. Verifikasi APK dengan backend lokal yang dipulihkan dijadwalkan B09.

## B03-001 · Kategori dan tempat

B02-R terintegrasi di development (backend PR #5 cb40955, mobile PR #4 7188d23). **B03-001 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**. B03 tetap berjalan. REST autentikasi mobile memiliki sepuluh operasi katalog termasuk saran. M-23 dan M-25 tersedia sebagai picker untuk form B03-002. Menu profil membuka pengelolaan. Console lintas pengguna mengikuti B08-002.

- D-10 / D-14. ID tetap saat rename. Kategori terpisah per jenis, ikon whitelist, arsip dan restore. Merchant pribadi dinormalisasi dengan spasi tunggal dan huruf kecil, tanpa penggabungan otomatis. Perubahan menyimpan snapshot sebelum dan sesudah di audit. Kunci idempotensi dipakai ulang saat retry. Saran memakai frekuensi 30 hari dan waktu pemakaian terakhir. Bukti dengan transaksi positif dan arsip dalam histori mengikuti B03-002.
- Migrasi 45 grant kolom katalog menggunakan migrator terpisah, cakar_test lalu cakar_local. ACL lokal diverifikasi. Tanpa perubahan jurnal atau akses lintas lingkungan. HTTP app-config 200 dan wallets tanpa token 401. Satu revisi konfigurasi dan nol admin aktif.
- PHP unit/feature 34 tes, 151 assertion. PostgreSQL MobileProfilePostgresTest + LedgerCommandPostgresTest 17 tes, 334 assertion. Setelah endpoint saran, dua tes katalog terarah lulus dengan 55 assertion. Termasuk icon invalid, literal %, pagination, isolasi pemilik, arsip, konflik dan replay. Pint dan Larastan lulus. OpenAPI 1.0.1 lulus lint 70 operasi dan lima contoh. Flutter analyze bersih, 17 tes lulus termasuk fallback ikon, pemilihan ikon, deduplikasi, retry kunci dan 401. [B09](../qa/B09-MOBILE.md) memuat QA perangkat yang ditunda.

## B03-002 · Transaksi manual, koreksi ledger dan riwayat

B03-001 terintegrasi di development (backend PR #6 142e9f9 dan mobile PR #5 760bb06). **B03-002 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- API dan UI transaksi manual mencakup pemasukan, pengeluaran, merchant opsional, saran 30 hari, detail, filter periode dan pencarian, cursor tanggal/ID, jumlah rupiah server, koreksi dan pembatalan. Total income/expense di sini hanya baris transaksi aktif sesuai filter. Laporan neto akuntansi mengikuti ledger di B06. Arsip tetap terbaca. Pembayaran tertaut dikunci untuk alur sumber. Hak migrasi 46 diterapkan pada uji lalu lokal. Tidak ada perubahan langsung posting.
- PostgreSQL 17.11 melalui cakar_test_app, MobileProfilePostgresTest dan LedgerCommandPostgresTest lulus 21 tes / 441 assertion. Saldo 100000 → 50000 → 30000 → 100000. Koreksi 50000 ke 70000, arsip/rename, pembatalan, pagination, validasi, ranking 30 hari, konfirmasi saldo negatif, dan retry konkuren 9007199254740993 terverifikasi. Uji provisioning yang diperluas lulus 1 tes / 23 assertion termasuk catatan pertama serta larangan membatalkan sumber tertaut. Runtime lokal terverifikasi dengan 46 migrasi dan nol pengguna/jurnal.
- PHP 35 tes / 191 assertion, Pint, Larastan, OpenAPI 1.0.2 (70 operasi / 5 contoh), Flutter analyze dan 20 unit/widget lulus. Tiga tes transaksi diulang setelah penguatan guard dan lulus. Draft dan identitas retry saat ini di memori proses. Uji interupsi dan pemulihan operasi lintas proses memerlukan hardening sebelum rilis. Bukti perangkat di B09. B03-003 berikutnya.


## B03-003 · Bukti privat dan retry terpisah

B03-002 terintegrasi ke development (backend PR #7 05e8dfe, mobile PR #6 fcdd2cf). **B03-003 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- **B03 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED.** TRX-06, CR-001, QA-26a. Foto privat opsional di formulir dan detail transaksi manual. Retry unggahan memakai kunci yang sama dan tidak memanggil posting ulang. Koreksi mempertahankan lampiran. Pembatalan dengan foto memerlukan persetujuan hapus versi yang tepat. Perubahan bukti dan akses admin dicatat di audit.
- Laravel memvalidasi MIME dan piksel, melakukan enkode ulang, membatasi anggaran dan mengantrekan pembersihan objek. Migrasi 47 lulus di cakar_test sebelum cakar_local. Verifikasi lokal menemukan 47 migrasi, 0 pengguna dan 0 event, tanpa UPDATE/DELETE jurnal atau CONNECT lintas lingkungan. HTTP /up dan app-config 200, wallets anonim 401, admin 403.
- 35 tes PHP / 206 assertion, PostgreSQL 22 / 503 termasuk isolasi dan regresi ledger. Pengulangan terarah setelah perluasan tes antrean terenkripsi 2 / 82 (tumpang tindih). Composer, Larastan, Pint, OpenAPI 70 operasi dan 5 contoh lulus. Flutter format, analyze dan 22 tes lulus termasuk retry setelah 401 dan satu kali simpan transaksi walau unggahan gagal.
- Verifikasi R2 nyata menunggu penyediaan terpisah. Kamera, pemilihan ulang setelah proses mati, privasi pada lock/logout, visual M-21–25 dan tinjauan PO perubahan visual ditunda ke B09. Pengelolaan transaksi di Console A-32/33 mengikuti B08. Tidak ada build APK baru.


## B04-001 · Pokok utang dan piutang, status dan histori

B03 terintegrasi di development melalui backend #8 b1f85bc dan mobile #7 2d9406c. **B04-001 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- DEB-01 dan DEB-03. Pinjaman baru memakai dompet. Pokok lama berpasangan dengan opening equity tanpa mengubah kas. Jurnal, pinjaman, akun dan baris debit/kredit berada dalam satu transaksi agar FK langsung dan trigger deferred tetap berlaku. Pokok tidak masuk pendapatan atau pengeluaran. Daftar per jenis dan status, detail dan riwayat pembayaran memakai paginasi server.
- Migrasi 48 di cakar_test lalu cakar_local. PostgreSQL 24 tes / 565 assertion lulus termasuk regresi ledger, retry, tanggal, pemilik, status, kas dan peringatan saldo negatif. Lokal 48 migrasi, 0 event, role dan isolasi benar, health/config 200, wallets anonim 401, Console tertutup. PHP 35 tes / 226 assertion, Larastan, Composer, Pint dan OpenAPI 70 operasi / 5 contoh lulus. Kontrak 1.0.3 tidak berubah.
- Flutter analyze dan format lulus. Dari 24 tes, 23 lulus pada putaran pertama. Tes form yang gagal mencari tombol di luar viewport diperbaiki dengan menggulir daftar. Kedua tes pinjaman lulus saat diulang. Pembayaran dan koreksi menyusul pada B04-002, keterkaitan tagihan B05, Console A-35 pada B08.


## B04-002 · Cicilan dan pelunasan, koreksi dan reversal

B04-001 terintegrasi di development melalui backend #9 f57e101 dan mobile #8 a851dfe. **B04-002 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- **B04 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED.** DEB-02/04 dan QA-07/08. Pembayaran dan koreksi memakai kunci operasi, penguncian pemilik dan pinjaman, validasi tanggal dan revisi, reversal dan posting pengganti. Bunga piutang yang diterima masuk Bunga, biaya utang yang dibayar masuk Biaya Admin & Bunga. Pokok terpisah. Perubahan jenis pinjaman memerlukan pembatalan yang sah lalu pembuatan ulang. Pembayaran tertaut memakai alur tagihan B05.
- PostgreSQL 17.11. Setelah pengujian, migrasi 49 dan 50 diterapkan ke lokal. Hak INSERT source_id yang sebelumnya hanya tersedia di test kini ditambahkan ke role lokal melalui migrasi 50. Riwayat 50/50 cocok di kedua database. Pemeriksaan katalog 282 izin kolom wajib pada 16 tabel per database menemukan 0 kesalahan. Lokal 0 pengguna dan 0 event, tanpa hak perubahan jurnal, pemilik atau CONNECT silang.
- PHP 35 tes / 251 assertion. PostgreSQL 27 / 646 termasuk dua proses membayar Rp600.000 atas sisa Rp1.000.000, hanya satu commit berhasil. Piutang Rp1 juta dengan pembayaran Rp400 ribu menyisakan Rp600 ribu. Utang Rp1 juta dibayar Rp300 ribu menyisakan Rp700 ribu. Reversal memulihkan pokok dan membalik klasifikasi bunga. Composer, Pint, Larastan, OpenAPI 70 operasi / 5 contoh, Flutter format dan analyze serta 26 unit/widget lulus. Tidak ada fixture lokal. QA-14 terkait integrasi tagihan tetap di B05. Uji perangkat B09.


## B05-001 · Jadwal dan checklist tagihan per bulan

B04 terintegrasi melalui backend #10 1322a85 dan mobile #9 941f59e. **B05-001 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- M-60–62, M-64/65, QA-11/12. PO menetapkan maksimal 15 tahun (180 bulan) khusus cicilan. Jadwal tunggal, berulang dan cicilan, nominal per bulan, utang opsional, tempo, checklist dan tunggakan. Total dari server meliputi seluruh halaman dengan jumlah estimasi dan nilai belum diketahui terpisah. Pembayaran dan lifecycle menyusul pada B05-002/003.
- Migrasi 51 selesai di test lalu lokal. Matriks 18 tabel / 339 izin kolom wajib per database lulus, proteksi jurnal dan isolasi tetap berlaku. Tiga tes PostgreSQL / 71 assertion termasuk dua proses scheduler dan refresh, 29 Februari lalu 31 Maret, batas 180/181, estimasi nol dan nilai belum diketahui. Ulang terarah 1 / 40 setelah penambahan total. Pengujian job secara langsung, belum observasi siklus scheduler satu jam.
- PHP 35 tes / 281 assertion, Composer, Pint, Larastan, OpenAPI 70 operasi dan 5 contoh lulus. Flutter format, analyze dan 28 tes lulus, dua widget checklist diulang setelah perubahan total. Tidak ada pengujian APK.


## B05-002 · Pembayaran tagihan, tautan transaksi dan cicilan utang

B05-001 terintegrasi di development melalui backend #11 a732006 dan mobile #10 5353803. **B05-002 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- BIL-04/07, QA-09/10/14. Pembayaran memerlukan target aktual atau konfirmasi eksplisit. Mendukung parsial, tanggal pembayaran berbeda dari periode, pembayaran utang melalui satu event dan fee terpisah, serta link satu pengeluaran manual seutuhnya tanpa posting kedua. API linked dipetakan ke kind link pada indeks unik database. Flutter mengirim revisi transaksi dan occurrence, meminta konfirmasi sebelum mengirim dan memperbarui saldo, utang dan checklist.
- 35 tes PHP / 296 assertion. PostgreSQL 34 tes / 801 assertion termasuk dua proses membayar Rp350.000 pada revisi yang sama, hanya satu berhasil. Cicilan utang Rp150.000 dengan biaya Rp1.000 mengurangi pokok Rp150.000, hanya biaya yang menjadi expense. Tes tautan 1 / 21 diulang sesudah penambahan validasi revisi transaksi. Migrasi 52 lulus di test lalu lokal, 361 privilege wajib pada 18 tabel diverifikasi di masing-masing database tanpa kesalahan. Lokal 0 event, 0 pengguna, proteksi jurnal tetap aktif.
- Larastan, Pint, Composer, sinkronisasi OpenAPI 70 operasi dan 5 contoh, format, analyze dan 30 tes Flutter lulus. Unlink, koreksi melalui sumber dan pelunasan dini tetap B05-003. Perangkat ditunda ke B09.


## B05-003 · Pelunasan dini, pembatalan dan histori jadwal

B05-002 terintegrasi melalui backend #12 60c160c dan mobile #11 d2c324f. **B05-003 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- **B05 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**. BIL-06/08, QA-13, M-61/63–65. Pelunasan dini per sisa dan konfirmasi nominal, pembatalan melalui sumber, unlink tanpa debit tambahan, jadwal dan jeda mulai bulan berikutnya. Metadata lama tanpa bukti menghasilkan konflik. Lihat Technical-Design dan QA-Plan untuk rincian.
- PostgreSQL 17.11. Migrasi 53 menambah schedule_snapshot dan CHECK empat kunci. Migrasi 54 mengatur hak siklus jadwal serta SELECT, INSERT dan UPDATE snapshot. Di cakar_test dan sesudah tes di cakar_local, 54/54 migrasi dan 380 pemeriksaan hak kolom pada 18 tabel, 0 kesalahan. Tidak ada hak DELETE tagihan atau perubahan jurnal. Lokal tanpa pengguna dan event. /up dan app-config 200, wallets anonim 401, admin 403, login Console 503 karena dinonaktifkan.
- PHPUnit PostgreSQL MobileProfile dan LedgerCommand 39 tes / 941 assertion termasuk dua proses bersaing, histori dan pelunasan. AccountDeletion 1/41 menghapus snapshot akun sintetis dan mempertahankan akun kedua. Laravel 35/331. Larastan, Pint, Composer, OpenAPI 70 operasi dan 5 contoh, Flutter format, analyze serta 33 tes unit/widget lulus. Pengujian perangkat dan alur APK B09 tetap DEFERRED.


## B06-001 · Dashboard periode dan estimasi saldo bebas

B05 terintegrasi melalui backend #13 82351e4 dan mobile #12 48614b6. **B06-001 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- Ringkasan beranda memakai GET /dashboard untuk saldo kini termasuk dompet arsip, arus income/expense bulan pilihan, sisa utang/piutang, tagihan, tunggakan dan lima transaksi terakhir pada bulan pilihan. PostgreSQL membaca satu snapshot konsisten. Kewajiban mendatang dan tunggakan di luar bulan berjalan terpisah dari estimasi saldo bebas, sesuai ADR-006. Nilai dan hitungan belum diketahui ditampilkan eksplisit.
- Fixture pada batas bulan Asia/Jakarta menunjukkan Rp7.500.000 − Rp2.250.000 = Rp5.250.000, termasuk saldo dompet arsip. Pemilihan bulan lampau mempertahankan saldo saat ini. Estimasi negatif Rp−750.000 tetap disajikan. Tidak ada migrasi atau tambahan privilege.
- PHPUnit 35 tes / 336 assertion (Console dinonaktifkan untuk skenario Foundation). Regresi PostgreSQL 40 / 982. Composer, Pint, Larastan, OpenAPI 70 operasi dan 5 contoh, Flutter analyze dan 34 unit/widget lulus. Laporan dan drilldown menyusul B06-002. Uji APK ditunda ke B09.


## B06-002 · Grafik kategori, tren dan rekonsiliasi kas

B06-001 terintegrasi melalui backend #14 8f09eba dan mobile #13 ff4dfa5. **B06-002 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- **B06 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**. REP-03/04/05, M-70–73. Breakdown kategori mengikuti jurnal expense termasuk biaya dan reversal. Detail posting dibaca per halaman hanya setelah kategori dibuka. Tren memberi rentang bulan berurutan dan nilai nol untuk bulan kosong. Rekonsiliasi semua wallet atau satu wallet membedakan income, expense, perpindahan internal, pokok, pembukaan dan adjustment.
- Regresi PostgreSQL 41 tes / 1.037 assertion. Fixture lintas domain menunjukkan expense Rp46.000, pokok bersih Rp200.000, kas akhir Rp1.264.000 dan selisih Rp0. Transfer Rp200.000 tampak berlawanan tanda pada wallet asal dan tujuan, dengan fee tercatat pada wallet asal. Detail kategori merekonsiliasi koreksi melalui posting positif dan negatif. ID kategori serta wallet pemilik lain menghasilkan 404. Tidak perlu migrasi atau tambahan privilege.
- Laravel 35 tes / 356 assertion (Console dimatikan khusus profil tes), Pint, Larastan, Composer dan OpenAPI 70 operasi / 5 contoh lulus. Flutter format, analyze dan 36 unit/widget lulus. Bukti perangkat, aksesibilitas dan grafik pada APK tercatat untuk B09.


## B07-001 · Navigasi, privasi tampilan dan PIN perangkat

B06 terintegrasi melalui backend #15 fdb823b dan mobile #14 58ab09f. **B07-001 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- Beranda menjadi tujuan setelah sesi tervalidasi. Tab Beranda, Transaksi, Catat, Tagihan dan Lainnya memanggil form domain yang sama. Catat mencakup pemasukan, pengeluaran, transfer, utang, piutang dan tagihan. Kategori, merchant dan dompet terakhir memakai ranking B03 yang sudah ada.
- Tema, bahasa dan privasi tampilan bertahan melalui penyimpanan preferensi Android. Nominal ringkasan memakai format Rupiah yang mempertahankan presisi. Saat disembunyikan, teks asli dan grafik tidak ikut terpasang pada ringkasan. Detail input dan konfirmasi pembayaran tetap menyediakan nominal untuk pemeriksaan pengguna.
- PIN enam digit memakai PBKDF2-HMAC-SHA256 dengan salt acak, verifier terenkripsi oleh Android Keystore, dan penghitung gagal persisten. Setelah lima gagal, pengguna harus autentikasi ulang. Batas segera, satu dan lima menit memakai waktu monotonik selama latar. Android menandai window secure. PIN berlaku per akun per instalasi. Perangkat dan perilaku Keystore fisik menunggu B09.
- Flutter analyze, 40 tes unit/widget dalam regresi dan 1 widget navigasi tambahan lulus. Kotlin DevicePin dan MainActivity terkompilasi langsung dengan Android SDK 36 dan Flutter embedding lokal. Tidak ada build APK. Backend hanya perubahan dokumentasi.


## B07-002 · Pengingat lokal dan preferensi akun

B07-001 terintegrasi melalui backend #16 ef22cd7 dan mobile #15 cb86438. **B07-002 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**.

- **B07 IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED**. Pengingat tagihan, cicilan, utang/piutang dan Catat harian memakai preferensi akun. Proyeksi jadwal minimal dan diasosiasikan dengan pemilik. H-3/H-1/H terpilih, jam jatuh tempo dan harian, izin OS kontekstual, pengiriman inexact, dan penyaringan nominal privat. Penjadwalan memakai zona IANA akun dengan batas 30 hari dan 96 alarm. Notifikasi menyimpan rute minimal dan autentikasi tetap berlaku saat membuka detail.
- Sinkronisasi mengikuti sesi, resume dan mutasi berhasil. Alarm akun lama, akses yang diketahui dicabut dan izin OS yang hilang dibersihkan. Saat offline pengingat dapat mencerminkan sinkronisasi terakhir. Tidak ada push lintas perangkat. Plugin flutter_local_notifications 22.3.3 dan timezone 0.11.2 mempertahankan minSdk 26 dan compileSdk/targetSdk 36. Gradle checkLocalDebugAarMetadata dan processLocalDebugMainManifest lulus, dengan peringatan deprecation plugin. APK dan emulator ditunda ke B09.
- Migrasi 55 diterapkan pada cakar_test, lalu cakar_local sesudah tes. 396 hak kolom pada 19 tabel lulus pemeriksaan pada masing-masing target. Tidak ada grant DELETE, perubahan owner atau hak jurnal. PostgreSQL 42 tes / 1.078 assertion dan PHP 35 / 366 lulus. Composer, Pint, Larastan, OpenAPI 70 operasi / 5 contoh, Flutter format/analyze serta 43 unit/widget lulus. Jadwal timezone/DST, deduplikasi, privasi dan penolakan payload rute invalid diuji. Izin perangkat, reboot, Doze, ketepatan pengiriman dan pengosongan notifikasi sistem diuji di B09.


## B08-001 · Ringkasan CAKAR Console

Backend lulus uji dashboard, MFA dan isolasi 5 tes / 73 assertion di cakar_test. Kode mobile dan OpenAPI tetap sama. Review keyboard melalui browser masih terbuka.

## B08-002 · Pengelolaan akun dan keuangan

Filter akun/paket, status, provisioning identitas terverifikasi, reset dan permintaan purge lulus pada fixture cakar_test. Aksi keuangan Console mengikuti perintah domain, termasuk pembatalan cicilan tertaut. PHPUnit 35/369, PostgreSQL 45/1.134, Console 6/90, purge 2/47. Firebase nyata, aktivasi role LOGIN lokal dan tinjauan keyboard belum dijalankan. Kode mobile dan kontrak API tetap sama.

## B08-003 · Pengumuman, audit dan operasional

Implementasi pengumuman bertarget, audit baca-saja dan telemetri antrean tersedia. Verifikasi scope, draf, publikasi, kedaluwarsa, revisi dan ACL menggunakan fixture cakar_test. PHPUnit 35/369, regresi PostgreSQL 46/1.152, Console PostgreSQL 7/95, Flutter analyze bersih dan 44 unit/widget lulus. OpenAPI 1.0.11 valid (70 operasi, 5 contoh). Migrasi 56 dan grant B08 hanya diterapkan di cakar_test. QA perangkat dan review Console interaktif mengikuti B09.

## B07-R · Integrasi desain mobile

Status IN PROGRESS. Wordmark, tema, navigasi, dashboard, amount entry, laporan, kartu status dan pengaturan diselaraskan dengan preview dan kontrak layar. APK debug lokal tersedia untuk peninjauan awal. [Inventaris layar dan verifikasi](B07-R-UI-AUDIT.md).

## B09 · QA dan hardening

**Retry transaksi manual setelah proses Android berhenti.** Android Keystore dan direktori `noBackupFilesDir` melindungi UUID operasi yang belum mendapat hasil, dengan indeks HMAC atas intent kanonis, akun dan origin API. Nominal, catatan dan payload tidak ditulis ke disk. Permintaan berhasil menghapus metadata. Respons ambigu mempertahankan key untuk kirim ulang eksplisit. Scope ini mencakup buat, koreksi dan batalkan transaksi manual. Bukti perangkat mencakup pembuatan transaksi. Cakupan lintas mutasi lainnya mengikuti [B09-001](https://github.com/ingGhost/cakar-backend/issues/62).

Flutter analyze dan tiga tes retry terfokus lulus. Pada APK fault-injection API 37, proxy loopback memutus satu respons setelah transaksi sintetis Rp 1.601 berhasil commit di `cakar_test`. Form menampilkan hasil belum terkonfirmasi. Setelah force-stop dan cold boot AVD, kirim ulang memakai key, ID dan hasil yang sama. PostgreSQL/API menunjukkan satu debit, saldo Rp 18.399 dan selisih rekonsiliasi Rp 0. Metadata pending kembali kosong. Lihat [kartu B03-002](https://github.com/ingGhost/cakar-backend/issues/49).

B08-003 terintegrasi melalui backend #20 `ae19b85` dan mobile #19 `fddc16d`. B09 dimulai dari kedua merge tersebut. APK local reguler lulus alur login, pemulihan sesi, timeout/retry dan kunci aplikasi di API 26. Regresi PostgreSQL dan restore terisolasi lulus rekonsiliasi. Replay tombstone di lingkungan target, QA perangkat yang tersisa dan gate rilis masih terbuka. Bukti B09-002 menambah pengukuran 20 cold launch API 26, smoke API 37, dan dua tes aksesibilitas Flutter. Checkpoint B09-001 terintegrasi melalui backend #21 `8ff0266` dan mobile #20 `36b1e1c`. Lihat [bukti B09](B09-QUALITY-EVIDENCE.md).

## B09-003 · Restore dan runbook

Restore PostgreSQL 17 dari cakar_test lulus rekonsiliasi dan isolasi. Smoke HTTPS loopback lulus, termasuk penolakan HTTP dan hostname sertifikat yang salah. Smoke runtime read-only cakar_local lulus. Replay tombstone sintetis lulus pada salinan restore terisolasi. Prosedur replay untuk lingkungan target masih terbuka. Compose remote, pengujian DEV, dan gate B09 masih terbuka. B09-002 terintegrasi melalui backend #22 `15ede75` dan mobile #21 `5eea827`.

## B09 · Regresi MVP lanjutan

Skenario lintas fitur lulus pada PostgreSQL native dan tampilan APK API 26. Restore bukti privat lokal dan purge pengguna sintetis lulus. Sebelas rute Console merender memakai role uji. APK API 26 memulihkan preferensi Indonesia/gelap/sembunyikan saldo dan membaca pengumuman privat bertarget. Tunnel HTTPS lulus smoke, tetapi terhubung ke cakar_local dengan role superuser dan belum memenuhi syarat uji login. R2 DEFERRED. Lihat [checklist dan defect QA MVP](B09-MVP-REVIEW.md).

## B09 · Verifikasi lokal dan HTTPS

Tunnel lokal memakai cakar_local_app non-superuser. Dev APK membuka login, token Firebase sintetis terverifikasi lewat HTTPS, dan akses ditolak setelah identitas dinonaktifkan dan dihapus. Pengujian tulis Android membuka dompet, transfer dan adjustment. Chrome membuka 11 modul Console uji setelah MFA. QA batas tahun dan koreksi historis lulus. Baca [bukti terbaru dan gate lokal](B09-LOCAL-QA.md).

## Bukti yang masih tertunda

- **Backlog verifikasi B01:** aktivasi, pemisahan role request dan bukti provider tetap tertunda. HTTPS Development belum tersedia. Worker tes memakai role NOLOGIN; tahap penerimaan diuji dengan migrator sesuai keputusan PO. Firebase dan storage pada tes purge memakai fixture sintetis.
- **Baseline lokal** sudah dipulihkan. Revisi awal terbit setelah persetujuan grant B01/B02 lokal. Verifikasi perangkat masih tertunda.
- **Mobile:** uji visual perangkat fisik B00 dilewati. Narasi dan urutan fokus TalkBack, signing produksi, dan pengujian APK personal tetap mengikuti gate rilis.
- **Backend:** Console aktual masih terkunci. Akses mobile B01/B02 sudah tersedia di kedua database. Queue purge dan R2 belum diverifikasi. ACL database luar CAKAR berada di luar cakupan.
- **Kontrak:** tes endpoint aktual dan parsing DTO dilakukan per fitur; OAS v1.0.1 menambah pencarian kategori. Pemeriksaan contoh saat ini mewakili alur terpilih. Runtime auth/revocation dan kontrak lengkap diverifikasi saat implementasi.
- **Rilis:** seluruh QA MVP termasuk restore drill memerlukan bukti. Pemeriksaan perangkat, provider dan batas layanan tetap terlihat di review gate. Layanan domain keuangan belum aktif.

## Bukti Android B00-007

- Android 8.0.0 API 26, AVD `CAKAR_API_26`, image Google APIs x86_64 revisi 16. Android API 37, AVD `Medium_Phone_API_37.0`, image Google Play x86_64.
- Suite `integration_test/foundation_android_test.dart` menjalankan entrypoint flavor local. Di setiap emulator, kedua skenario lulus, yaitu Indonesia/terang/1× dan Inggris/gelap/2×. Suite memeriksa label semantik, teks, skala dan tema melalui dispatcher tes.
- Empat APK debug hadir bersamaan pada AVD API 26. `adb install`, `am start -W`, hierarki UI dan inventaris package manager mengonfirmasi bootstrap untuk `id.cakar.app.local`, `id.cakar.app.dev`, `id.cakar.app.staging` dan `id.cakar.app`.
- Peluncuran APK reguler via ADB terverifikasi di kedua emulator. Hierarki aksesibilitas Android menampilkan judul, subjudul dan label ikon. Tema gelap juga diperiksa secara visual setelah mengganti mode malam Android pada API 37. TalkBack terdeteksi pada emulator API 37. Narasi dan urutan fokus lewat TalkBack serta perangkat fisik belum diuji.

## Bukti B01-001

Composer validate, Pint dan Larastan lulus. Suite backend lulus 10 tes dan 55 assertion dengan provider admin sintetis dan database default dinonaktifkan. Pemeriksaan meliputi HTTPS/cookie, isolasi identitas web dan admin, penyimpanan kredensial, login TOTP, rotasi sesi, dan penolakan sesi usang. Recovery sekali pakai, persaingan dua sesi dan ACL lulus di PostgreSQL uji. Akses Console aktual tetap dinonaktifkan.

## Quality gate backend

Larastan 3.16.0 dan PHPStan 2.4.1 ditambahkan hanya untuk development. `composer analyse` lulus pada level 5 dengan database dinonaktifkan. PHP lint lulus pada 68 file. Carbon diperbarui dari 3.16.1 ke 3.17.0; `composer audit --locked` tidak menemukan advisory setelah pembaruan. Uji regresi setelah perubahan dependensi meluluskan 4 smoke test (12 assertion) dan 15 tes PostgreSQL (88 assertion) di `cakar_test`.

## Checkpoint terverifikasi

- Backend B00-006 `c61a1ef1e74e3d23306f0cd77e862e90fe0b1a85` pada origin `chore/b00-006-database-foundation`.
- Mobile B00-005 `dab0b60401fb58838c35000d66572434a40c014c` pada origin `chore/b00-005-foundation`.
- Checkpoint workflow B00 lokal adalah `051cd9705e3888c701ffd7551e371a87557e0341` (backend) dan `39798d7de7bd3b9f9229d2ae01b39cd47aa46724` (mobile).
- Branch kerja B01 lokal adalah `feat/b01-admin-identity` (backend) dan `feat/b01-mobile-authentication` (mobile). Gunakan `git log -1 --format='%H %s'` pada branch terkait untuk hash terkini.

Bukti B09 tambahan: pembayaran utang dan penerimaan piutang melalui APK API 26 lulus pencatatan, koreksi dan reversal pada dua fixture. Runner dan pemeriksaan rekonsiliasi dicatat di [B09-LOCAL-QA.md](B09-LOCAL-QA.md).

## B10 · Android
Checkout baru 442c4aa, Flutter analyze dan build debug lokal lulus. [Prosedur](B10-ANDROID.md) dan konfigurasi signing disiapkan. Verifikasi kunci, kanal pembaruan dan rilis tetap tertunda. Backend #65 melacak hash akhir.
