# B02-R — Phase review CAKAR

**BLOCKED.** Perbaikan mobile dan regresi backend dapat ditinjau. Verifikasi dengan `cakar_local` bergantung pada keputusan recovery. B03 menunggu sign-off tertulis PO.

## Temuan dan perubahan

| Prioritas | Temuan | Bukti atau tindakan |
|---|---|---|
| Tinggi | APK biasa tanpa Dart defines menampilkan kartu permanen “CAKAR / Daily Finance Tracker / Wallet”. | APK lama diluncurkan dengan `adb install -r` dan `am start -W`, API 26, activity OK dan 4.099 ms waktu tunggu. UIAutomator menampilkan tiga label tersebut. `CakarApp` memilih `FoundationScreen` ketika konfigurasi identitas kosong. Runner tes menyuplai defines sebelum memanggil entrypoint yang sama. |
| Tinggi | `cakar_local` kehilangan baseline skema yang diharapkan. | PostgreSQL 17.11, schema `cakar` milik migrator, satu tabel `migrations` milik `admin_cdc` dan nol baris. Migrator tidak memperoleh SELECT/INSERT pada tabel tersebut. Wallets, transactions dan jurnal absen. Penyebab hilangnya baseline atau riwayat tidak dapat ditentukan dari katalog. |
| Sedang | Pengambilan semua halaman dompet ketika membuka picker transfer. | Daftar dan picker sekarang meminta halaman bertahap, menampilkan loading/retry, menghentikan pagination pada `has_more=false`, dan deduplikasi ID. Detail merender riwayat dengan builder; endpoint detail mengembalikan maksimum 30 entri terbaru melalui kontrak existing. |
| Sedang | Bootstrap dan retry perlu keputusan eksplisit saat jaringan gagal. | Recovery konfigurasi, timeout Dio 5/10/10 detik, deadline bootstrap 15 detik, retry manual, error terlokalisasi, request ID tervalidasi jika tersedia. Native launch memakai aset CAKAR yang sama untuk Android lama/baru dan terang/gelap. |

Flutter memakai konfigurasi public app-config sebelum pemulihan sesi Firebase, lalu profil Laravel sebelum rute privat. GoRouter memberi guard dompet, Riverpod melindungi refresh/invalidasi, dan request dompet dibatalkan ketika provider dilepas. Token 401 dicoba ulang sekali sebelum kembali ke login bila sesi yang sama tetap ditolak. Pengguna baru yang baru diprovisikan dapat menuju dompet atau melewati onboarding. Onboarding saat ini disimpan di memori proses. Tidak ada PIN atau dashboard analitik dalam scope B02. Kode financial backend dan kontrak OpenAPI tetap sama.

## Matriks layar

| Layar | Implementasi pada checkpoint |
|---|---|
| M-00 | Native splash CAKAR dan progress bootstrap Flutter. |
| M-01 / M-02 | Maintenance, update wajib, dan notice versi opsional. |
| M-03 / M-04 | Form login dan registrasi, toggle kata sandi, aturan izin registrasi, error terlokalisasi. |
| M-05 / M-06 | Verifikasi dan resend dengan interval 60 detik, reset password dengan pesan generik. |
| M-07 | Onboarding setelah provisioning dan pilihan menuju dompet atau lanjut nanti. |
| M-08 / M-82 | PIN lock belum tersedia. B01 dialog penghapusan tetap di balik feature switch; uji provider nyata tertunda. |
| M-90 | Pemulihan konfigurasi, error/timeout bootstrap, retry daftar dan detail. Skeleton dengan layout penuh belum diterapkan; indikator progres tersedia. |
| Shell / M-40–44 | Landing profil, daftar/filter, detail/riwayat, edit, arsip, koreksi, transfer dan adjustment. Tidak ada nilai saldo mock. |

## Matriks checkpoint

| Tugas | Status | Bukti |
|---|---|---|
| B02-R-01 | PASS | Audit Git, distribusi APK, repro API 26, config/native/route dan SQL metadata baca-saja. |
| B02-R-02 | BLOCKED | Perbaikan berjalan dengan Laravel dan Firebase Auth Emulator; cakupan penuh Q04/Q05/Q11 tersisa. |
| B02-R-03 | BLOCKED | Lazy render, pagination dan retry lulus pada widget; 20 startup memenuhi target. Dataset besar dan isolasi pergantian filter belum lengkap di perangkat. |
| B02-R-04 | PASS | PostgreSQL 15 tes / 283 assertion dan 33 unit tests / 149 assertion. |
| B02-R-05 | BLOCKED | Baseline lokal belum dipulihkan. |
| B02-R-06 | BLOCKED | Bukti tersedia; menunggu pemulihan dan review PO. |

## Acceptance criteria

| ID | Status | Bukti dan batasan |
|---|---|---|
| Q01 | PASS | APK debug local biasa dipasang dengan ADB, menampilkan login di API 26 pada profil AVD terisolasi. Perintah `install -r` memperbarui instalasi AVD tersebut; cold launch terverifikasi tanpa menghapus data perangkat. |
| Q02 | PASS | HTTP 200 public config; Laravel native 19080, Auth Emulator 19099, klien hanya localDebug untuk 10.0.2.2. Build tanpa defines menunjukkan cara pemulihan. |
| Q03 | BLOCKED | Proses PHP uji ditahan. APK menampilkan timeout dengan retry dan menyembunyikan rute privat. Setelah proses dilanjutkan, retry kembali ke login. Mode pesawat dan kegagalan DNS belum diuji. |
| Q04 | BLOCKED | Invalid credential dan login akun verified diuji di APK biasa; registrasi/verifikasi/reset belum seluruhnya diregresi lewat APK. |
| Q05 | BLOCKED | Cold session restore dan logout diuji. Revokasi nyata, pergantian owner pada APK dan deep link Android belum dites ulang. |
| Q06 | PASS | Widget memverifikasi prioritas maintenance, update wajib dan versi opsional. PostgreSQL memverifikasi endpoint publik dan akun tunduk pada gate. |
| Q07 | BLOCKED | Provisioning, onboarding, daftar kosong dan membuka form diuji pada APK. Otomasi ADB belum dapat mencocokkan label field untuk lanjut ke penyimpanan. Pemeriksaan izin tambahan AVD gagal karena kredit workspace habis; widget dan suite API tetap lulus. |
| Q08 | BLOCKED | Widget mencakup filter arsip, total rupiah, riwayat, load more, deduplikasi, akhir pagination dan retry. Belum ada pengukuran AVD dengan lebih dari 20 dompet/scroll cepat. |
| Q09 | PASS | PostgreSQL memverifikasi opening/correction/archive/restore/quota, transfer + fee, adjustment, scope owner, dan Console command dengan step-up. |
| Q10 | PASS | Riwayat delta tidak ditulis ulang; target absolut terpisah. Uji aktual mencakup reversal, retry konkuren, perhitungan eksak, dan kegagalan atomik. Migrasi 44 nullable; hanya `cakar_test_app` memiliki UPDATE kolom tambahan tersebut pada target uji, tanpa UPDATE jurnal. |
| Q11 | BLOCKED | Widget Inggris dark 2x, bahasa Indonesia, registry Lucide, Manrope/Inter. Android API 26 menunjukkan mark dan layar login. Android 12+, review visual seluruh layar dan TalkBack belum diperiksa pada checkpoint. |
| Q12 | BLOCKED | PostgreSQL aktual, isolasi target dan check aplikasi lulus dengan `cakar_test`. Recovery `cakar_local` belum diotorisasi. |
| Q13 | PASS | 20 cold launches, median 2.089 ms, p95 2.419 ms dan satu request API tiap peluncuran pada APK debug. |

## Bukti uji

- Baseline `origin/development` backend `8317a83`, mobile `b83ada6`; cabang lokal `fix/b02-r-foundation`.
- Backend `composer validate --strict`, Pint, `composer analyse`, `npm run api:lint` lulus. 70 operasi OpenAPI, 70 terpetakan dan lima validasi contoh. Snapshot kedua repo SHA-256 `3c7c683bf3be01641262b7bb839c23e18bc08159b066dc85f79332548a3ed8ad`.
- PHPUnit 12.5.51 / PHP 8.4.28. 33 tes unit / 149 assertion. `MobileProfilePostgresTest` dan `LedgerCommandPostgresTest` pada PostgreSQL 17.11, total 15 tes / 283 assertion, role uji terisolasi. Katalog menunjukkan 40 tabel, 44 catatan migrasi dan migrasi balance_target ke-44 pada batch 4.
- Flutter 3.50.4 / Dart 3.14.4. Format, analyze tanpa temuan, 12 tes unit/widget. AVD CAKAR_API_26 Android 8.0, `emulator-5580`; satu host, PHP native, Firebase Auth Emulator dan `pgsql_test` yang dipilih eksplisit. Data sintetis saja.
- APK awal SHA-256 `8c314bff4ff28bf3e952ada12329f058ba1cea3e98dfcbb1d6a114bb6263634f`. APK fix pertama SHA-256 `02d1f24ab33f4651d60925e45513d08b9c1f4d3dff48223518f6cbd627434946`, 235.477.086 byte. Artefak final `cakar-mobile/build/app/outputs/flutter-apk/app-local-debug.apk`, SHA-256 `9853ff1cbef51c17a59452e6e6fcb7642fdedb7df63fe0fe08b2c562f5e5a026`, 235.475.367 byte. Build dengan `flutter build apk --debug --flavor local --dart-define-from-file=config/local.emulator.json`.
- APK biasa, pengujian manual terotomasi via UiAutomator tanpa test entrypoint. API mencatat `GET /api/v1/app-config` ketika signed out, `GET /api/v1/me` dan `POST /api/v1/me/provision` setelah login, `GET /api/v1/me` pada relaunch, dan `GET /api/v1/wallets` hanya ketika dompet dibuka. APK log hanya tahap dan durasi. Tidak ada email/password atau header auth yang dicatat pada bukti.
- Bukti lokal tersanitasi tersedia untuk [APK sebelum fix](../qa/b02-r/before.png), [login](../qa/b02-r/after-login.png), [onboarding](../qa/b02-r/after-onboarding.png), [recovery tanpa konfigurasi](../qa/b02-r/after-recovery.png), [timeout](../qa/b02-r/timeout.png), [daftar dompet](../qa/b02-r/after-wallet.png) dan [data startup](../qa/b02-r/cold-start.txt). Instruksi build/run biasa ada pada README mobile.

## Pengukuran startup

20 proses cold start dengan `am force-stop` lalu `am start -W`, sesi signed out, debug APK final, AVD API 26, backend host sehat dan cache OS tidak dikosongkan. Ukur dari pengiriman perintah launch sampai observasi marker aman `CAKAR boot login` pada PID baru. Marker terjadi setelah keputusan bootstrap; pengamatan lewat ADB menambah overhead dan tidak setara benchmark release/profile dari presentasi frame. Median **2.089 ms**, p95 nearest rank **2.419 ms**, rentang 1.835–2.447 ms. Setiap launch menghasilkan tepat satu `GET /api/v1/app-config` dan tidak memanggil dompet. APK lama tidak mengambil API karena berhenti pada starter; pencapaian readiness tidak bisa dibandingkan langsung.

## Recovery cakar_local, memerlukan keputusan PO

Diagnosis memakai transaksi READ ONLY. Host `127.0.0.1:15432`, container `cdc_postgres-17`, basis data `cakar_local`, PostgreSQL 17.11. Koneksi katalog `admin_cdc` mengamati search path bawaan `"$user", public`; pemeriksaan pada `cakar` dikunci ke transaksi. Laravel memilih skema `cakar` untuk koneksi khusus. Penyebab langsung error migrasi terdahulu adalah SQLSTATE 42501 pada tabel riwayat; mengatasi izin saja tidak memulihkan data atau skema.

1. PO/DBA memastikan apakah data sebelumnya harus dipulihkan. Simpan backup terverifikasi dari keadaan sekarang, cari backup terpercaya sebelum baseline hilang, dan uji restore di target terisolasi dengan persetujuan. Cocokkan histori migrasi, kepemilikan, integritas ledger serta rekonsiliasi nominal sebelum memilih restore.
2. Jika PO mengesahkan bahwa target boleh dijadikan baseline kosong, verifikasi ulang role, versi, schema, nol records, konsistensi dan sesi aktif. DBA perlu hak untuk transfer ownership **hanya** tabel `cakar.migrations` dari `admin_cdc` ke `cakar_local_migrate`. Role migrator memerlukan CONNECT, USAGE/CREATE pada skema yang dimilikinya, dan kepemilikan tabel riwayat. Runtime `cakar_local_app` cukup CONNECT, USAGE, dan grant objek per kolom/tabel yang di-review. Runtime tidak memerlukan hak riwayat migrasi, ownership atau akses mutasi jurnal.
3. Gunakan koneksi `pgsql_local_migrate` setelah verifikasi target dan identitas, jalankan forward migrations yang sudah lulus uji sampai ke-44, lalu reference seed idempoten melalui identitas yang berwenang. Review kebutuhan ACL runtime untuk fitur B01/B02 dan minta persetujuan terpisah jika perlu grant, termasuk UPDATE `transactions.balance_target`. Validasi 44 records dan metadata setara `cakar_test`, status migrasi, batas hak runtime dan smoke APK biasa melalui runtime lokal tanpa fixture finansial.
4. Risiko utama adalah kehilangan data historis bila asumsi kosong keliru, konfigurasi role tertinggal, dan diterapkannya referensi awal di atas hasil restore yang tidak cocok. Jika preflight atau migrasi gagal, hentikan, rekam batch dan metadata aktual, lalu evaluasi restore yang sudah diuji secara terpisah. Tidak ada pelaksanaan recovery pada checkpoint ini.

## Backlog verifikasi B01 dan gate

| Sisa | Owner dan langkah |
|---|---|
| HTTPS Development | PO/infra menetapkan URL HTTPS nonproduksi. Tim mobile menguji APK dev dan Firebase auth end-to-end. |
| Firebase/R2 purge dan aktivasi role request | PO/DBA menentukan akun service dan grant terpisah. Tim backend menguji revoke dan purge yang retry-safe terhadap provider nonproduksi. |
| Restore/replay tombstone | PO/DBA menyetujui target restore terisolasi dan backup; tim backend menjalankan dan mencatat bukti. |

Pemeriksaan izin otomatis untuk uji AVD berikutnya menolak eksekusi karena kredit workspace habis. Pengujian lanjutan pada APK ditunda sehingga Q04/Q05/Q07/Q08/Q11 belum terpenuhi penuh. Tidak ada push, merge, deploy, perubahan Docker atau perubahan `cakar_local`. B03 tetap di gate.
