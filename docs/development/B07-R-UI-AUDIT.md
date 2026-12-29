# B07-R · Inventaris UI mobile

[Inventaris per layar dan issue utama](B07-R-SCREEN-INDEX.md) mencatat cakupan review dan acceptance.

Audit 46 layar mobile dari screen contracts v1.1. Mobile Design Preview menjadi acuan komposisi. Token, component contracts, IA, CR-001/002 dan Addendum v1.1 menentukan perilaku, aksesibilitas dan state.

| Screen ID | Implementasi yang diperiksa | Hasil audit dan status |
|---|---|---|
| M-00–M-08, M-90 | Identity, bootstrap, device lock dan native launch | Alur dan gerbang tersedia. Wordmark asli kini digunakan pada layar identitas. Hierarki splash native dan onboarding perlu perbandingan visual. |
| M-10, M-11, M-30, M-80 | Home shell, dashboard, pengumuman | Periode, kartu graphite, privacy toggle, arus kas, estimasi, shortcut dan Catat disusun ulang. Empat tab menyimpan state saat berpindah. Pratinjau dompet dan tagihan memakai data halaman pertama melalui provider yang sudah ada. Ketuk baris untuk membuka detail. |
| M-20–M-25, M-81 | Riwayat, pencatatan, katalog, editor foto | Foto opsional menampilkan kartu dengan thumbnail, preview yang bisa diperbesar, penggantian dan penghapusan. Draft transaksi tetap bisa disimpan tanpa foto, dan kegagalan unggah dapat dicoba ulang secara terpisah. Review visual editor dan detail kartu pada Android masih terbuka. |
| M-40–M-44 | Wallet screen dan dialog mutasi | Pembuatan, arsip, riwayat, transfer dan adjustment memakai alur yang ada. Total dan saldo per dompet memiliki hierarki terpisah. Form dan keadaan kosong memakai komponen bersama. |
| M-50–M-53 | Daftar dan detail utang/piutang, form dan pembayaran | Tab/filter status, detail serta mutasi tersedia. Tipografi nominal, badge status eksplisit dan empty state diterapkan. Ringkasan pokok tersisa menggunakan angka server yang sama dengan dashboard. |
| M-60–M-66 | Checklist, jadwal, detail, pembayaran dan pelunasan dini | Tipografi nominal dan empty state diterapkan. Review visual progres, grup periode dan alokasi masih terbuka. |
| M-70–M-73 | Laporan | M-70 memisahkan ringkasan periode dari saldo aktual dan estimasi bulan berjalan. Grafik kategori dan tren memiliki label angka, warna semantik dan drilldown atau rincian. Rekonsiliasi tetap memakai angka dari API. |
| M-82–M-86 | Profil, pengaturan, pengingat, PIN, penghapusan | Tema input, dialog dan tipografi bersama diterapkan. Pengingat jatuh tempo, harian dan privasi memiliki kartu tersendiri. Audit visual dan fokus perangkat masih terbuka. |

Flutter analyze bersih. Regresi widget pada batch UI lulus 25 tes. Empat tes utang/piutang terakhir lulus setelah ringkasan pokok ditambahkan. Kandidat sebelum perbaikan navigasi berhasil dibangun dengan minSdk 26 dan targetSdk 36. Bukti APK dan smoke setelah perbaikan tercatat di bawah. Gate visual seluruh layar B07-R masih terbuka.

Kartu foto bukti [B07-R-001](https://github.com/ingGhost/cakar-mobile/issues/31) lulus Flutter analyze dan enam tes transaksi. Regresi mencakup preview, ganti/hapus draf, retry unggah tanpa transaksi ganda, serta revisi yang sama setelah refresh autentikasi. Bukti visual Android akan diambil bersama batch B07-R.

Review mutasi [B07-R-002](https://github.com/ingGhost/cakar-mobile/issues/39) memakai kartu konfirmasi terpisah dari input. Ringkasan transfer memisahkan dompet, nominal dan biaya. Penyesuaian memakai nilai dari server. Flutter analyze dan dua tes widget mutasi lulus, termasuk verifikasi token konfirmasi dan idempotensi. Verifikasi visual Android masih terbuka.

Review tagihan [B07-R-003](https://github.com/ingGhost/cakar-mobile/issues/40) merangkum wallet, tanggal efektif, nominal aktual, pembayaran, biaya, dan dampak tautan atau reversal. Pelunasan memisahkan alokasi per periode dari total debit. Flutter analyze dan sembilan tes tagihan lulus, termasuk alokasi besar, input yang belum lengkap, dan pengiriman payload pembayaran setelah konfirmasi. Bukti visual Android masih terbuka.

## Regresi APK normal · navigasi bawah

[B07-R-BUG-001](https://github.com/ingGhost/cakar-mobile/issues/44) ditemukan saat smoke APK pada AVD Android 8/API 26. Setelah autentikasi dan onboarding, kolom label dan ikon mengisi seluruh tinggi layar, sehingga area konten kehilangan ruang. Flutter test mereproduksi navigasi setinggi 600 dp pada viewport 600 dp. Setelah ukuran minimum kolom diterapkan, Flutter analyze dan 51 tes lulus. Runner login kini menangani onboarding awal pada flavor lokal.

APK flavor local berukuran 207.186.826 byte dengan SHA-256 `c8dc78637f689d939e981f49e404c52aab2b6119e0b691764621b59d509862a4`. Build ini terpasang pada AVD API 26 dan memulihkan sesi sintetis saat cold restart. Dashboard tampil dan navigasi kembali di bawah layar. Layanan uji menggunakan Firebase Auth Emulator dan origin Laravel UAT dengan PostgreSQL cakar_test.

Smoke perangkat meluluskan daftar dompet, histori ledger dan transaksi, daftar utang dan piutang, checklist tagihan serta cicilan, rekonsiliasi laporan dan rute pengingat. Rekonsiliasi fixture API cakar_test lulus dengan saldo penutupan Rp 1.902.500 dan selisih Rp 0. [Screenshot aktual sebelum dan sesudah](https://github.com/ingGhost/cakar-mobile/issues/44#issuecomment-8159264580). Mutasi lengkap melalui UI, dark mode, aksesibilitas perangkat serta seluruh layar Console masih memerlukan bukti terpisah.

[B07-R-BUG-002](https://github.com/ingGhost/cakar-mobile/issues/46) memperbaiki label tab Inggris yang pecah dan format angka rupiah pada pratinjau pembayaran, pelunasan dan mutasi. Flutter analyze dan 12 tes terfokus lulus. APK final batch mengulang cold restart, dashboard, tinjau pembayaran (Rp 150,000) dan tinjau transfer (Rp 25,000) pada API 26 dengan data sintetis. Kedua dialog ditutup sebelum posting. SHA-256 kandidat `302411950484c845b2990da7fce80c60c6d339e63318e2972331e06083b103f5`, ukuran 207.186.826 byte.

## Spot check QA lokal

APK terakhir memulihkan sesi dan menampilkan dashboard [light dan dark mode pada API 26](https://github.com/ingGhost/cakar-mobile/issues/38). [Thumbnail privat sintetis](https://github.com/ingGhost/cakar-mobile/issues/31) dirender dari adapter penyimpanan privat lokal. Setelah tinjau transfer, transfer Rp 25.000 melalui UI mengurangi dan menambah saldo dompet dengan jumlah yang sama. Setelah tinjau pembayaran, satu periode cicilan Rp 150.000 menjadi lunas dan dompet berkurang sesuai jumlah. Keduanya diverifikasi melalui API cakar_test dengan selisih rekonsiliasi Rp 0.

Bukti ini tidak mencakup kamera perangkat, penyelesaian setiap jenis E2E keuangan, TalkBack, ukuran layar lain, serta verifikasi performa lengkap. VPS, Compose target, HTTPS permanen dan R2 tetap DEFERRED.

Pada [uji pelunasan dini API 26](https://github.com/ingGhost/cakar-mobile/issues/40), lima periode yang belum memiliki nominal aktual dikonfirmasi masing-masing Rp 10.000 melalui APK. API membaca kelima periode lunas, satu debit Rp 50.000 dan selisih rekonsiliasi Rp 0. Kasus memakai fixture cakar_test dari batch yang sama.

Input nominal pada M-66 kini menyebut periode langsung pada label. Flutter analyze bersih dan sembilan tes tagihan lulus, termasuk label periode dan validasi nominal yang belum diisi. Bukti APK lima periode sebelumnya tetap berlaku untuk perhitungan dan posting pelunasan. Kandidat APK local API 26 menampilkan label berbeda untuk dua periode sintetis yang belum memiliki nominal aktual. Tampilan diverifikasi tanpa memposting pembayaran. SHA-256 `1baef55dad89d85696076833be18c3ac6a42f673582db3e9797e6e9e81323116`. [Issue bukti](https://github.com/ingGhost/cakar-mobile/issues/40).

Pada lebar 320 dp, deretan kontrol M-60 sebelumnya memotong tombol bulan berikutnya dan menyembunyikan filter tunggakan hingga digeser. Kontrol kini membungkus ke baris berikutnya. M-66 memakai kartu untuk konteks jadwal, formatter rupiah bersama untuk nilai periode, dan petunjuk konfirmasi hanya saat ada nominal yang belum diketahui. Flutter analyze dan 10 tes tagihan lulus, termasuk regresi akses kedua kontrol pada 320 dp.

APK local API 37 dengan SHA-256 `fe652e597d5339e7e527100d04969180e0a7212ddc6aecb8b0e02ae10c25e946` lulus pelunasan fixture tiga periode dengan sisa Rp 3.000, Rp 6.000 dan Rp 7.000 ditambah biaya Rp 250. Semua periode menjadi lunas, dan saldo dompet tersisa Rp 31.750. Pembatalan lewat histori periode kedua mengembalikan periode pertama ke parsial dan dua lainnya belum lunas, saldo menjadi Rp 48.000. Selisih rekonsiliasi Rp 0 pada kedua tahap. [Bukti aktual](https://github.com/ingGhost/cakar-mobile/issues/40).

### Pratinjau pencatatan utang dan piutang

M-53 meminta konfirmasi sebelum menyimpan pembayaran, penerimaan atau koreksi. Ringkasan menampilkan pihak, pokok, biaya atau bunga, dompet, tanggal efektif dan catatan jika diisi. Menutup dialog mengembalikan pengguna ke formulir. Autentikasi ulang untuk perubahan berisiko tetap berlaku.

Flutter analyze dan empat tes utang/piutang lulus. Tes widget memeriksa bahwa koreksi mengirim pokok dan biaya terpisah setelah konfirmasi, sedangkan membatalkan dialog tidak memanggil repository. APK local API 26 pada akun sintetis menampilkan pratinjau pembayaran dengan dompet pilihan dan kembali ke formulir tanpa posting. SHA-256 kandidat `e2d34232dd5d4b04b33f8d649a9a4eb5726765312bda04962d4a2f413fb5498d`. Mutasi lengkap melalui perangkat dan state lain tetap terbuka. [Checklist dan bukti](https://github.com/ingGhost/cakar-mobile/issues/52).

### Ringkasan, tren, dan status rekonsiliasi

M-70 membedakan bulan laporan dari bulan untuk saldo dan estimasi saat ini. M-72 membuka ringkasan bulan yang dipilih dan memakai empty state saat seri tidak tersedia. M-73 menampilkan status sesuai atau selisih dari nilai rekonsiliasi server tanpa mengubah perhitungan. Panel laporan menggunakan komponen error yang menyediakan retry.

Flutter analyze dan empat tes laporan lulus, termasuk paginasi kategori, perpindahan periode historis, empty state dan presisi selisih. APK local API 26 lulus pilihan bulan tren, kembali ke ringkasan periode yang benar, dan kondisi rekonsiliasi tanpa selisih. Kandidat: SHA-256 `bb3b053506617051cd406e361105a50b58d1e25428465bc69a8f645785d8b710`, 206.031.527 byte. [Bukti dan checklist](https://github.com/ingGhost/cakar-mobile/issues/53).

### Profil dan konfirmasi logout M-82

Profil menampilkan nama tampilan, email, status dan zona waktu yang diberikan Laravel. Pengguna bisa mengubah nama dan zona waktu melalui kontrak `PATCH /api/v1/me`, membuka pengaturan, dan mengonfirmasi logout. Validasi server yang gagal mempertahankan draf. Menghapus akun tetap memakai alur autentikasi ulang yang terpisah.

Flutter analyze dan delapan tes profil serta akses identitas lulus, termasuk konfirmasi logout. APK local API 26 memprovisi akun sintetis, menolak zona waktu yang tidak valid, mempertahankan nama yang dimasukkan, dan menyimpan nama serta zona waktu setelah diperbaiki. `GET /api/v1/me` mengonfirmasi hasil di cakar_test. Screenshot dan bukti dicatat pada [issue profil](https://github.com/ingGhost/cakar-mobile/issues/54). Bukti APK batch ini mencakup edit profil. Snapshot kontrak 1.0.12 menyediakan kunci paket opsional. APK API 26 menampilkan Free dari backend, mempertahankan sesi saat logout dibatalkan, lalu menunjukkan login setelah logout yang dikonfirmasi dan restart. SHA-256 APK QA `180098bf77907183910ccbd79d00a88dd43f654cafde7aea215dad79d235285b`.

### Izin notifikasi M-84

Saat Android memblokir notifikasi, Pengingat membuka halaman pengaturan notifikasi untuk flavor aplikasi yang sedang digunakan. Kembali ke aplikasi memeriksa ulang izin. Preferensi tersimpan tetap tersedia dan kegagalan membuka pengaturan mempunyai pesan yang dapat ditindaklanjuti.

Flutter analyze serta tiga tes widget dan penjadwalan lulus. APK local API 26 meluluskan pengaturan izin dimatikan, CTA membuka pengaturan Android, izin diaktifkan, dan status diperbarui saat kembali. API memastikan preferensi pengingat sintetis tetap tersimpan. Nilai awal preferensi dipulihkan setelah uji. SHA-256 APK QA `29aa89cd8875d549673e7049d46c78eacd4d8198ad225dd8bb768cf7a818d936`. [Bukti visual](https://github.com/ingGhost/cakar-mobile/issues/54).
