# B09 — Verifikasi QA lokal dan origin HTTPS

## Catat dan Beranda

Catat mengikuti tujuh aksi kontrak M-30. Utang dan piutang berbagi form. Bayar tagihan membuka checklist dan penyesuaian saldo memakai pemilih dompet serta hak server. Penyimpanan memuat ulang data Beranda, dompet dan riwayat yang terpengaruh. Membatalkan form tidak lagi memuat ulang seluruh modul.

APK local API 26 pada cakar_test. Belanja Rp137 dari Catat mengubah saldo Rp8.765 menjadi Rp8.628 tanpa pindah tab. Pembatalan dari M-21 memulihkan saldo dan pengeluaran nol. API mengonfirmasi selisih rekonsiliasi nol sebelum dan setelah pembatalan. Bukti ini diambil sebelum perbaikan jarak label M-44. Verifikasi ulang M-44 pada APK dcd86268 menunjukkan nama dan label utuh. Analisis terarah bersih, 44 tes batch lulus dan uji ulang terfokus setelah penyesuaian lulus. Tes waktu simulasi membuktikan pengumuman pulih setelah lima menit dari kegagalan pertama. Bukti polling ini terbatas pada widget.

## Kelola jadwal

APK debug local SHA-256 `50daf88d8b53cffe6a097cbb4ec4b089d911b413392029c57c6828ea1425ecfe`. APK local API 26 dengan data sintetis cakar_test. Jeda dan lanjut melalui konfirmasi. Edit nama QA Monthly menjadi QA Future serta estimasi Rp321 menjadi Rp456 berlaku pada Januari 2027. Tunggakan Desember 2026 tetap QA Monthly Rp321. Setelah jadwal diakhiri, hanya tunggakan lama yang masih tampil. API mengonfirmasi status ended, revisi 5 dan satu periode. Bukti ini khusus M-64, tidak mencakup TalkBack atau seluruh kombinasi alokasi. Terkait #40.

## Dompet dan hak akses

- WAL-03/04 · APK local API 26, SHA-256 `8d1236c41df8284c9788368fb2b00d79efd156df60baab165906adc11bd71703`. Catat → Transfer pada akun sintetis di cakar_test. Rp123 dan biaya Rp7 mendebit asal Rp130. Beranda langsung menunjukkan Rp8.758 dan pengeluaran Rp7, sebelumnya total tetap Rp8.765. API mengonfirmasi Rp8.635 dan Rp123. Pembatalan dari riwayat menghasilkan reversal Rp130 dan saldo Rp8.765 dan Rp0. Selisih rekonsiliasi Desember 2026 nol pada kedua tahap. [Koreksi dan adjustment API 37](https://github.com/ingGhost/cakar-mobile/issues/39#issuecomment-8197067207).
- WAL-01/02/05. [Regresi awal](https://github.com/ingGhost/cakar-backend/blob/ceb1b33/docs/development/B02-002-WALLETS.md#bukti) mencakup saldo awal, koreksi, kuota konkuren dan akses lintas akun. Pada APK local 8dade42 di API 26, [ubah nama dan jenis](https://github.com/ingGhost/cakar-mobile/issues/39#issuecomment-8218629196) tidak mengubah saldo. [Arsip dan pemulihan](https://github.com/ingGhost/cakar-mobile/issues/39#issuecomment-8218608004) mempertahankan saldo total Rp8.765 dan riwayat. Dompet arsip tidak ditawarkan untuk transfer baru.
- [Override A-52](https://github.com/ingGhost/cakar-backend/issues/76#issuecomment-8218555935). Pada akun sintetis dengan dua dompet aktif, batas dua mengubah hasil API menjadi QUOTA_EXCEEDED dan tombol tambah menjadi pesan kuota pada resume. Mengakhiri override memulihkan akses dari Console sampai APK. Analisis Flutter bersih. Dari 21 kasus, satu menemukan permintaan berulang. Setelah perbaikan, kelima tes layar dompet lulus. Dua tes PostgreSQL untuk flag dan override lulus 34 asersi.
- [Publikasi Console](https://github.com/ingGhost/cakar-backend/issues/75#issuecomment-8218314426) dan [hasil di Android](https://github.com/ingGhost/cakar-mobile/issues/50#issuecomment-8218313776). Revisi 696 mengaktifkan maintenance. Revisi 697 menutup registrasi dan menawarkan pembaruan opsional. Revisi 698 memulihkan payload 695 secara persis. View audit menampilkan tiga transisi. Uji penolakan kanal distribusi lulus 11 asersi. Pembaruan wajib dengan kanal distribusi nyata belum diuji pada APK.

Semua perubahan data terbatas pada fixture cakar_test. Tidak ada ekspansi privilege atau perubahan produksi.

## Laporan dan rekonsiliasi

- REP-01/02. [Fixture B06](https://github.com/ingGhost/cakar-backend/blob/8aa77d6/docs/development/DEVELOPMENT-STATUS.md#b06-001--dashboard-periode-dan-estimasi-saldo-bebas) mencakup batas bulan Jakarta, dompet arsip, saldo Rp7.500.000, kewajiban bulan berjalan Rp2.250.000 dan estimasi Rp5.250.000. Pengujian terpisah mencakup nilai negatif. [PR mobile #90](https://github.com/ingGhost/cakar-mobile/pull/90) menyamakan rincian tunggakan, estimasi dan nominal belum diketahui di M-70 dengan Beranda. Empat tes terarah lulus termasuk penyembunyian nilai di pohon semantik.
- REP-03. [Kategori dan angka](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8218026617) menunjukkan Rp120 dan Rp80 dari Rp200, label 60% dan 40% serta kategori bersih nol. Detail Rp120 memuat reversal bertanda negatif. Kedua fixture ditutup lewat command pembatalan. Saldo kembali Rp8.765 dan selisih Rp0. [API 37](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8195672384) melengkapi bukti skala 130%, pemulihan koneksi dan kategori. [Periode kosong](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8195731071) tidak membawa data bulan sebelumnya.
- REP-04/05. [Android API 26](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8215544810) dan [rincian dua dompet](https://github.com/ingGhost/cakar-backend/issues/57#issuecomment-8215459206) melengkapi regresi PostgreSQL B06-002 yang memisahkan biaya, transfer, pokok dan adjustment. Pada 30 Desember, tren, rekonsiliasi dan dashboard memberi pemasukan November Rp0 dan Desember Rp8.765, selisih Rp0 untuk kedua bulan. Periode historis mempertahankan saldo kini Rp8.765 serta estimasi Desember −Rp491.235. [PR mobile #89](https://github.com/ingGhost/cakar-mobile/pull/89) menolak ringkasan salah bulan dan menyediakan retry terpisah. Delapan tes laporan lulus.

[APK lokal c116a84](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8218102465) sesudah PR mobile #89–90 menunjukkan estimasi negatif, tunggakan terpisah dan pendapatan bersih. Bukti interval bulan dan kategori memakai 7d176de. Cakupan di sini adalah fungsi REP-01–05. Audit TalkBack lintas layar tetap di [#63](https://github.com/ingGhost/cakar-backend/issues/63).

## Kunci aplikasi dan Console

- UX-05. [Android API 26](https://github.com/ingGhost/cakar-mobile/issues/54#issuecomment-8217816099) pada APK local 7d176de. Kunci 1 menit membedakan 3 dan 63 detik di latar. Kunci 5 menit membedakan 65 detik dan 5 menit 27 detik. Sandi Firebase salah ditolak. Reset valid mengembalikan PIN off. [API 37](https://github.com/ingGhost/cakar-mobile/issues/54#issuecomment-8196601092) melengkapi bukti restart dan PIN salah. DevicePin memakai Android Keystore. Tes device_lock_test.dart memakai penyimpanan uji untuk batas lima percobaan dan penguncian langsung.
- ADM-01. Login keyboard dan TOTP mencapai Ringkasan CAKAR. [Batal, logout dan kunjungan ulang](https://github.com/ingGhost/cakar-backend/issues/74#issuecomment-8177874451) melengkapi verifikasi guard, sesi dan modul. Permintaan HTTPS ke /admin hanya dengan bearer Auth Emulator mendapat 302 ke /admin/login tanpa dashboard. AdminIdentityTest dengan provider uji membuktikan percobaan keenam dibatasi sebelum pemeriksaan kredensial, 1 tes dan 22 asersi. Tidak ada akun admin nyata.
- ADM-02. [Bukti A-10](https://github.com/ingGhost/cakar-backend/issues/74#issuecomment-8217780342) mencakup 390 dan 1440 px. PR backend #119 menolak UUID 0 tanpa menampilkan agregat global. Satu tes PostgreSQL dan 33 asersi lulus. Jumlah akun, transaksi, dompet, utang, piutang, jadwal dan periode cocok dengan hitungan baca-saja atas fixture yang sama. UUID serta batas periode ikut dibawa tautan detail.

Cakupan ini tidak menutup seluruh pengujian lifecycle akun, tema, navigasi dan privasi lintas halaman.

PO memilih `cakar_local`, Firebase Development, dan disk privat lokal untuk B09. Skenario finansial sintetis serta pengujian purge tetap dijalankan pada `cakar_test`. VPS, Compose, HTTPS permanen, bucket R2 dan pengujian pemulihan remote berstatus **DEFERRED**.

| Cakupan | Hasil aktual |
|---|---|
| HTTPS origin | Proses Laravel sebelumnya memakai superuser. Origin tunnel kini menjalankan `bin/serve-local serve-https-origin` di 127.0.0.1:8001. Preflight memverifikasi PostgreSQL 17, `cakar_local.cakar`, dan `cakar_local_app` non-superuser. Smoke publik mengembalikan 200/200/401 dengan header yang diwajibkan. |
| Firebase nyata pada HTTPS | Dev APK API 26 lulus login, provisioning profil kosong, onboarding, cold restart dan penghapusan akun sintetis. API mengembalikan 202 untuk permintaan autentikasi ulang, 403 setelah permintaan, dan 401 setelah worker menghapus akun. Restart APK setelah permintaan tetap menampilkan layar masuk. |
| Android alur tulis | Integrasi pada API 26 membuat dua dompet, mentransfer Rp 5.000 dengan biaya Rp 1.000, memverifikasi saldo asal Rp 94.000, membaca delta adjustment −Rp 4.000 dari server dan mengonfirmasi saldo Rp 90.000. Skenario lulus setelah harness menunggu dan mengisi dialog adjustment yang terlihat. |
| Catat pengeluaran rutin | APK local API 26 menyimpan Rp 1.234 melalui tombol Catat dalam 9,70 detik dari tap pertama sampai kembali ke beranda. Waktu mencakup interaksi ADB dan UIAutomator pada satu skenario. Riwayat APK menampilkan pengeluaran baru. PostgreSQL pada `cakar_test` mengonfirmasi satu transaksi, tanggal bisnis default, serta catatan dan tempat kosong. |
| Penghapusan akun pada Android | APK local debug reguler dengan flag purge lulus batal, konfirmasi dengan sandi dan pemulihan ke layar masuk setelah restart. Worker terpisah menghapus data dan foto privat pada `cakar_test` serta identitas di Auth Emulator. Token lama mendapat 401. |
| Periode dan zona waktu | PostgreSQL lulus 1 tes dan 28 asersi untuk QA-15. Transaksi 31 Desember dan 1 Januari dipisahkan menurut tanggal efektif. Koreksi Desember memperbarui penutupan Desember dan saldo pembuka Januari. Default bulan mengikuti zona akun pada batas UTC. |
| Console browser | Chrome melalui HTTPS loopback di `cakar_test` menguji password, penolakan TOTP salah, dan penerimaan TOTP benar. Sebelas halaman dapat dibuka. Filter audit menolak UUID invalid. Pratinjau konfigurasi dapat dibuka dan modal publikasi meminta autentikasi sensitif. Keyboard memfokuskan tautan Skip to content. Pengujian setiap aksi mutasi dan tinjauan aksesibilitas lengkap masih terbuka. |
| Pemeriksaan backend | Laravel 97 tes dan 473 asersi, Pint dan Larastan lulus pada batch ini. |
| Migrasi | `2026_12_28_000015_add_announcement_revision` maju di `cakar_local` sebagai batch 13 setelah verifikasi status `cakar_test`. Grant lokal belum bertambah. |

## Defect

- **B09-MVP-06 · Cache Console.** Browser berhasil melalui MFA, tetapi dashboard yang dirender kosong karena cache Filament diwarisi dari mode Console nonaktif. Mode aktif dan nonaktif kini mempunyai direktori cache berbeda. Tes kedua mode memeriksa path. Browser kemudian menampilkan 11 menu dan membuka seluruh halamannya.
- **B09-MVP-07 · Origin HTTPS memakai role terlalu luas.** Perintah origin mematok role runtime lokal yang sudah ada, memverifikasi bahwa role bukan superuser, membandingkan proyek Firebase server/klien dan hanya bind ke loopback. Tunnel dan URL yang sama berhasil digunakan kembali.
- **B09-MVP-08 · Aktivasi rilis lokal.** Role LOGIN terpisah, fungsi purge, dan hak baca pengumuman sudah diverifikasi di `cakar_local`. Origin HTTPS tetap memakai `cakar_local_app`. Worker permanen dan admin nyata masih terbuka.

## APK debug

| Flavor | SHA-256 | Lokasi |
|---|---|---|
| local | `ff96b30b2bd29ca7184e86b88867668c62ff18f2c4150ff012c8831f7734ebc3` | `build/app/outputs/flutter-apk/app-local-debug.apk` |
| dev | `0f8d0ffa3ab2faa9c3fd9a42017ef3e2742d58fffa3dd1b326d58b7772db21d6` | `build/app/outputs/flutter-apk/app-dev-debug.apk` |
| dev QA purge | `1ae309713e0d8031b52a1baaf40251b74c2f89ac9614baea7afca1ca362f1f4f` | APK QA terpisah, 227.387.240 byte |

Artefak debug lokal dibangun kembali tanpa fixture autentikasi setelah Flutter integration. Gate personal release masih terbuka untuk kriteria fungsional, aksesibilitas, visual, dan provisioning lokal yang belum memperoleh bukti penuh.

## Reproduksi QA penghapusan

Dengan origin penerimaan sintetis pada port 19081 sesuai panduan backend B09, salin template emulator ke file sementara dan isi `API_BASE_URL` dengan `http://10.0.2.2:19081`. Bangun APK memakai `flutter build apk --debug --flavor local --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true --dart-define-from-file=<konfigurasi-uji>`. Instal pada AVD API 26 yang khusus disiapkan untuk QA, lalu jalankan `python3 tool/qa_android_mvp.py <serial> <fixture-privat> --deletion`. Gunakan helper backend `mobile-deletion-smoke.php <fixture-privat> --already-accepted` untuk memverifikasi dan memproses job. SHA-256 APK debug purge `cee4c213fd3ff641f8ad20f46ab79d158ec702a347a5f26951ec1541ac168e56`, ukuran 207.186.620 byte.

Untuk skenario dev, gunakan opsi `--flavor dev`, URL HTTPS yang diotorisasi, dan konfigurasi Firebase Development untuk Android `id.cakar.app.dev`. Aktifkan flag purge pada build QA dan gunakan `python3 tool/qa_android_mvp.py <serial> <fixture-privat> --dev-deletion`. Aktivasi purge origin QA dibatasi ke UID fixture. Verifikasi cleanup dengan helper backend sebelum menghapus fixture.

Untuk pengeluaran rutin, gunakan APK local reguler dan fixture finansial sintetis yang diisi oleh helper `mobile-finance-smoke.py`. Pertahankan kategori `QA Expense` dan akun berbahasa English atau Indonesia pada instalasi AVD yang bersih, lalu jalankan `python3 tool/qa_android_mvp.py <serial> <fixture-privat> --quick-expense`.

### Mutasi utang dan piutang dari APK

Siapkan fixture finansial dari `tests/Integration/Support/mobile-finance-smoke.py` pada backend, dengan `QA Source`, `QA Payable`, dan `QA Receivable`. Gunakan Firebase Auth Emulator, backend `bin/uat api`, akun sintetis yang sama pada APK, serta AVD API 26. Runner memerlukan sisa pokok minimal Rp 8.001 pada dua pinjaman dan saldo memadai pada dompet sumber.

```bash
python3 tool/qa_android_mvp.py <serial-emulator> <fixture-privat> --loan-payment
python3 tool/qa_android_mvp.py <serial-emulator> <fixture-privat> --loan-collection
```

Isi `CAKAR_QA_SCREENSHOTS` dengan direktori artefak yang sudah tersedia jika perlu screenshot. Kedua mode meluluskan pencatatan pokok Rp 8.001 dan biaya atau bunga Rp 10, koreksi menjadi Rp 7.001 dan Rp 20, lalu reversal melalui UI. API mengonfirmasi perubahan saldo dua arah sesuai jenis pinjaman, revisi pembayaran, pemulihan saldo dan pokok tersisa, serta selisih rekonsiliasi Rp 0 setiap tahap. Reversal mempertahankan histori posting sintetis. [Issue utang dan piutang](https://github.com/ingGhost/cakar-mobile/issues/52).

## Regresi pinjaman API 26

[Manifest dan prosedur](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Manual-Release-Runbook.md#apk-debug-terbaru-untuk-qa-lokal) · [profil UAT](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Local-UAT.md). Gunakan APK local dan Auth Emulator. Semua nominal di bawah merupakan fixture PostgreSQL cakar_test.

- [Utang baru pada 531dae8](https://github.com/ingGhost/cakar-mobile/issues/52#issuecomment-8215691505). Saldo Rp8.765 menjadi Rp11.965 untuk pokok Rp3.200. Pembayaran Rp3.201 ditolak. Pembayaran Rp1.200 dan biaya Rp50, koreksi ke Rp1.300, lalu pembatalan pembayaran dan pinjaman menghasilkan saldo berturut-turut Rp10.715, Rp10.615, Rp11.965 dan Rp8.765.
- [Penerimaan dan reversal pada 446d0bd](https://github.com/ingGhost/cakar-mobile/issues/52#issuecomment-8215832975). Piutang lama Rp2.100 tidak mengubah saldo awal. Penerimaan penuh dengan bunga Rp60 menampilkan status lunas serta histori. Dari total Rp2.160, API mengklasifikasikan Rp60 sebagai pendapatan. Pada piutang Rp1 juta, penerimaan Rp400 ribu menghasilkan saldo Rp408.765 dan sisa Rp600 ribu. Pembatalan mengembalikan saldo Rp8.765 serta sisa Rp1 juta.
- [Utang lama dan piutang baru](https://github.com/ingGhost/cakar-mobile/issues/52#issuecomment-8215992261). Utang lama Rp7.000 tidak memutasi kas. Piutang baru Rp1 juta meminta konfirmasi saldo negatif. Saldo menjadi −Rp991.235 dan arus pokok −Rp1 juta, tanpa dampak pada pendapatan atau pengeluaran. Pembatalan memulihkan saldo Rp8.765 dan arus pokok nol.
- [Ubah tenggat dan catatan](https://github.com/ingGhost/cakar-backend/issues/51#issuecomment-8215853421). Detail menunjukkan perubahan dan histori mengikuti status pembayaran. Pemeriksaan API tiap tahap menunjukkan selisih rekonsiliasi Rp0.
- Flutter analyze serta 17 tes pembayaran dan tagihan lulus setelah PR #79. [Verifikasi backend](https://github.com/ingGhost/cakar-backend/blob/development/docs/development/B09-ACTIVE-REVIEW.md#b04--regresi-pinjaman) melengkapi bukti aturan pokok, keterlambatan, konkurensi dan isolasi pemilik. AC-DEB-01–04 lulus pada cakupan fungsional. Verifikasi lintas state termasuk TalkBack masih mengikuti #52.

Pada APK 531dae8, [laporan](https://github.com/ingGhost/cakar-mobile/issues/53#issuecomment-8215544810) juga mempertahankan bulan November saat membuka riwayat dari ringkasan dan rekonsiliasi. Tab aktif terlihat pada lebar 320 dan nilai nol memakai latar netral. Tujuh tes laporan dan sembilan tes transaksi lulus. [Pembuatan dompet dari draf](https://github.com/ingGhost/cakar-mobile/issues/31#issuecomment-8215292920) diuji pada API 37 dan APK 1685957.

## Transaksi dan tagihan

- [Koreksi dan filter](https://github.com/ingGhost/cakar-backend/issues/49#issuecomment-8216372753) di API 26. Pengeluaran Rp50.000 menjadi Rp70.000 mengurangi saldo tambahan Rp20.000. Filter gabungan menunjukkan satu catatan dan keadaan kosong saat kueri diubah. PR #82 dan #83 memperbaiki label terpotong dan pesan hasil pembatalan. [Snackbar sesudah koreksi](https://github.com/ingGhost/cakar-backend/issues/49#issuecomment-8216462864).
- [Pembayaran langsung dan pembatalan](https://github.com/ingGhost/cakar-mobile/issues/40#issuecomment-8216133954) Rp350.000, lalu [tautan pengeluaran dan pelepasan](https://github.com/ingGhost/cakar-backend/issues/54#issuecomment-8216314499) Rp70.000 tanpa debit ganda. PR #81 membuka tinjauan dari centang dan menghilangkan duplikasi estimasi. Flutter analyze bersih, 14 tes tagihan dan 12 tes transaksi lulus.
- [Cicilan terhubung utang](https://github.com/ingGhost/cakar-mobile/issues/40#issuecomment-8216444237) memakai dua periode dari Desember 2026. Pada APK 0adf3c1, pembayaran pokok Rp150.000 dari utang lama Rp300.000 plus biaya Rp1.000 menghasilkan saldo −Rp142.235 dari Rp8.765. Pokok tersisa Rp150.000, pengeluaran hanya Rp1.000. Satu periode dari dua lunas. Pembatalan memulihkan utang Rp300.000, status 0/2 lunas, saldo Rp8.765 dan pengeluaran Rp0. Selisih rekonsiliasi Rp0 di ketiga tahap.
- [Bukti backend dan integrasi](https://github.com/ingGhost/cakar-backend/blob/development/docs/development/B09-ACTIVE-REVIEW.md#transaksi-dan-tagihan). AC-TRX-01–03 serta AC-BIL-04 dan 07 lulus. Pemeriksaan state lintas layar mengikuti #31 dan #40.

## Pengingat Android

[AC-REM-01–04](https://github.com/ingGhost/cakar-backend/issues/58#issuecomment-8217514007) lulus pada API 26 dengan profil UAT. [M-84](https://github.com/ingGhost/cakar-mobile/issues/54#issuecomment-8217482626) memuat screenshot. PR #85 dan #86 memperbaiki bentuk tunggal H−1, pesan kegagalan izin dan bahasa notifikasi. Flutter analyze bersih dan empat tes widget lulus.

Gunakan APK local dengan pengingat harian aktif. Pada AVD API 26, cocokkan jumlah dan waktu baris RTC_WAKEUP untuk id.cakar.app.local dari `adb -s <serial> shell dumpsys alarm`. Ubah jam dari 21.00 ke 22.00 dan matikan untuk memeriksa 30 → 30 → 0 tanpa duplikasi. Untuk piutang atau cicilan, gunakan tempo enam hari ke depan. Sesudah sinkronisasi periksa H−3, H−1, hari H, pemindahan tenggat, pelunasan dan reversal. Periksa juga perubahan zona profil dan logout.

Dengan APK `7d176de`, pengingat pukul 17.11 WIB benar-benar muncul sesudah reboot AVD. Ketukan memulihkan sesi dan membuka riwayat. Izin ditolak tetap mengizinkan pencatatan. Pelunasan, logout dan penghentian pengingat mengosongkan alarm yang relevan. Pengiriman inexact dan perilaku OEM tetap mengikuti batas OS.
