# B09 — Review QA MVP, 28 Desember 2026

**Gate B09 masih terbuka.** Bukti di bawah melengkapi [bukti B09 terdahulu](B09-QUALITY-EVIDENCE.md) dan [QA Plan](../qa/QA-Plan.md). PASS berlaku per skenario dan cakupan yang disebutkan. Skenario lintas perangkat, penyedia, dan lingkungan tetap terbuka bila buktinya belum lengkap.

## Checklist acceptance

| Kriteria | Status | Bukti dan batas |
|---|---|---|
| B01 · AUTH dan pemisahan identitas · QA-02/17/25/30 | PARTIAL | APK lokal login dan membuka alur privat. HTTP kernel dengan Auth Emulator memverifikasi autentikasi baru, dua respons 202 dengan satu job, 403 segera setelah permintaan, purge akun/jurnal/bukti privat dan 401 sesudahnya. PostgreSQL Console memverifikasi MFA. Dev APK dengan Firebase nyata dan UI penghapusan pada APK masih terbuka. |
| B02 · WAL, BR · QA-03–06 | PARTIAL | API PostgreSQL menghitung Rp 1.165.000 dari saldo awal, pemasukan dan pengeluaran. Transfer menghasilkan Rp 662.500 dan Rp 500.000 setelah fee. Adjustment mengonfirmasi delta −Rp 10.000. APK menunjukkan kedua dompet dan riwayat jurnal. Regresi koreksi dan reversal tetap didukung bukti suite terdahulu. |
| B03 · TRX, katalog dan foto · QA-23/26/27 | PARTIAL | APK mengambil riwayat dari server. Pergantian halaman melakukan dua GET total, satu untuk halaman awal dan satu setelah Load more, serta mencapai entri yang semula di luar halaman. PHP native lulus unggah PNG, stream privat, 401 anonim, hapus, backup/restore arsip PNG byte-identik dan penghapusan objek oleh worker. Kamera/galeri, alur tulis UI dan R2 belum terverifikasi. |
| B04 · DEB · QA-07/08 | PARTIAL | API membuktikan sisa utang Rp 700.000 dan piutang Rp 600.000. APK membaca kedua daftar. Pembayaran, koreksi dan pelunasan melalui layar Android masih terbuka. |
| B05 · BIL · QA-09–14/29 | PARTIAL | Pembayaran tagihan Rp 350.000 yang dikirim ulang memiliki ID sama, satu debit dan status paid. API menghasilkan enam periode cicilan. APK menampilkan status tagihan dan periode 1/6. Pembayaran UI, tautan dan pelunasan dini pada APK masih terbuka. |
| B06 · REP · QA-15 | PARTIAL | Rekonsiliasi lintas fitur menghasilkan kas Rp 1.902.500, pengeluaran Rp 387.500, pokok pinjaman netto Rp 1.100.000, adjustment −Rp 10.000 dan selisih nol. APK membuka rekonsiliasi dan beralih ke tren. Uji lintas bulan, filter dan drilldown perangkat tetap terbuka. |
| B07 · UX/REM · QA-16/17/31/32 | PARTIAL | APK membuka pengaturan pengingat. APK API 26 menyimpan Indonesia, tema gelap dan hide balance di Android, lalu memulihkan ketiganya setelah cold restart. Checklist menyembunyikan nominal cicilan. Widget menutup nominal di detail tagihan, menggunakan formatter IDR bersama dan memeriksa aksesibilitas layar masuk. Uji notifikasi OS, reboot, fokus TalkBack, visual semua layar, dan waktu Catat masih terbuka. |
| B08 · ADM-01–12 · QA-18–21/30 | PARTIAL | 11 rute Console merender setelah autentikasi dengan role uji yang disetujui. Total regresi Console/konfigurasi/purge 17 tes dan 260 asersi. Publikasi bertarget melalui layanan Console dengan role konfigurasi uji muncul dalam bahasa akun di APK API 26. Interaksi browser penuh dan keyboard masih terbuka. |
| NFR keamanan, loading dan performa | PARTIAL | Flutter analyze, 48 unit/widget, build APK dan paging lulus. Flutter menolak URL HTTP untuk dev/staging/prod. Bukti timeout/retry dan startup terdahulu tetap berlaku pada kandidat yang dicatat. Profil kinerja kandidat target, visual penuh dan TalkBack terbuka. |
| QA-24/28e/33 dan HTTPS Development | PARTIAL | Smoke URL HTTPS lulus status 200/200/401. Target di balik tunnel memakai superuser pada cakar_local, sehingga uji dengan akun sintetis di situ dihentikan pada pemeriksaan read-only. Restore PostgreSQL, replay sintetis, dan restore arsip PNG lokal lulus. Compose dan restore pada lingkungan target masih terbuka. |
| R2 bucket privat, backup media dan purge R2 | DEFERRED | PO belum menyediakan R2. Pengujian berkas lokal memakai disk privat seperti baseline. Adapter R2 tetap tersedia. |

## Defect dan temuan

| ID | Hasil |
|---|---|
| B09-MVP-01 | Ringkasan tagihan, riwayat transaksi/dompet dan histori pinjaman menampilkan sebagian nominal mentah. Tampilan tersebut kini memakai formatter dan masking bersama. Widget menguji nominal tersembunyi, nol eksplisit dan presisi bilangan besar. |
| B09-MVP-02 | Parser mengizinkan HTTP pada flavor remote. Konfigurasi kini menolak HTTP untuk dev/staging/prod. Flutter memverifikasi setiap flavor terdampak. |
| B09-MVP-03 | Konfigurasi Laravel belum mendeklarasikan dua koneksi yang diminta penghapusan akun. Koneksi penerimaan dan worker sekarang dapat dikonfigurasi dengan target bersama dan kredensial terpisah. Grant maupun aktivasi lingkungan target belum dilakukan. |
| B09-MVP-04 | Target tunnel sebelumnya menjalankan Laravel memakai PostgreSQL superuser. Smoke HTTPS lulus tetapi login, write dan purge di target tersebut belum aman untuk dieksekusi. Pemilik diminta mengganti upstream. |
| B09-MVP-05 | Helper Flutter integration masih menunggu halaman profil lama setelah onboarding. Helper diperbarui untuk alur Home dan Lainnya. Kandidat APK reguler diuji melalui ADB dan suite Flutter integration tersebut belum dijalankan ulang pada Android. |

## Reproduksi

- Kandidat APK local reguler menggunakan `config/local.emulator.json`. SHA-256 `3cfd2f6214f8d508c0d0d47e91b16aab3ae05db12d5636a456c2957e750f44f1` dan ukuran 207.186.620 byte. Uji MVP di atas dijalankan pada AVD API 26 dengan Auth Emulator demo-cakar dan Laravel native yang memakai `cakar_test_app`. Log tidak membawa nilai token atau password.
- Mulai Firebase Auth Emulator proyek `demo-cakar` di loopback 19099. Jalankan Laravel native di loopback 19080 dengan `APP_ENV=local`, `DB_CONNECTION=pgsql_test`, `FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:19099`, `GOOGLE_CLOUD_PROJECT=demo-cakar`, `CAKAR_FIREBASE_PROJECT_ID=demo-cakar` dan passfile runtime uji privat. Bersihkan konfigurasi kredensial Firebase nyata dari proses uji.
- Di backend, jalankan `php tests/Integration/Support/mobile-auth-fixture.php seed <file-privat-baru>` dengan passfile migrator uji. Helper memverifikasi target PostgreSQL lalu membuat fixture dan revisi publikasi uji. Jalankan `python3 tests/Integration/Support/mobile-finance-smoke.py <file-privat>` untuk membuat data melalui API dan memverifikasi angka.
- Pasang APK di AVD yang khusus disiapkan untuk tes. Dari repo mobile, jalankan `python3 tool/qa_android_mvp.py <serial-emulator> <file-privat>` pada instalasi uji bersih. Untuk paging, tambah fixture dengan mode `--history-pages` di skrip backend dan lanjutkan mode yang sama di runner mobile pada sesi yang masih login. Mode `--private-media` memeriksa PUT/GET/DELETE melalui disk privat. Gunakan worker uji pada antrean receipts setelah memastikan tidak ada job lain.
- Untuk alur purge, siapkan media pada fixture yang sama dengan mode `--attach-privacy-fixture`, lalu jalankan `php tests/Integration/Support/mobile-deletion-smoke.php <file-privat>` dengan passfile uji yang berisi runtime dan migrator. Harness memverifikasi dua koneksi, memakai test migrator untuk penerimaan sesuai otorisasi, dan role worker NOLOGIN untuk purge. Hentikan bila ada job purge lain pada target. Terakhir jalankan helper fixture dengan argumen `remove` dan hapus artefak sementara.

- Untuk tampilan jalankan runner mobile dengan mode `--appearance` pada instalasi uji bersih. Untuk pengumuman aktifkan `CAKAR_ANNOUNCEMENTS_ENABLED=true` hanya pada proses API uji, jalankan helper fixture dengan argumen `announce`, lalu jalankan runner mobile dengan mode `--announcement` pada sesi akun itu.
