# B02-R — Phase review CAKAR

**IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED.** Persetujuan lanjutan PO mencakup bootstrap lokal, workflow PR ke development dan implementasi B03. [Pengujian B09](../qa/B09-MOBILE.md) tetap diperlukan sebelum rilis.

## Temuan dan perubahan

| Prioritas | Temuan | Bukti atau tindakan |
|---|---|---|
| Tinggi, diperbaiki | APK biasa tanpa Dart defines menampilkan kartu permanen “CAKAR / Daily Finance Tracker / Wallet”. | APK lama diluncurkan dengan `adb install -r` dan `am start -W`, API 26, activity OK dan 4.099 ms waktu tunggu. UIAutomator menampilkan tiga label tersebut. `CakarApp` memilih `FoundationScreen` ketika konfigurasi identitas kosong. Runner tes menyuplai defines sebelum memanggil entrypoint yang sama. |
| Tinggi, dipulihkan | Kondisi awal `cakar_local` sebelum recovery. | PostgreSQL 17.11, schema `cakar` milik migrator, satu tabel `migrations` milik `admin_cdc` dan nol baris. Migrator tidak memperoleh SELECT/INSERT pada tabel tersebut. Wallets, transactions dan jurnal absen. Penyebab hilangnya baseline atau riwayat tidak dapat ditentukan dari katalog. |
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
| M-08 / M-82 | PIN di luar scope B02. Logout, pergantian akun dan pemulihan sesi diuji di API 26. |
| M-90 | Pemulihan konfigurasi, error/timeout bootstrap, retry daftar dan detail. Skeleton bersama untuk daftar dan detail, indikator footer dan retry. |
| Shell / M-40–44 | Landing profil, daftar/filter, detail/riwayat, edit, arsip, koreksi, transfer dan adjustment. Tidak ada nilai saldo mock. |

## Matriks checkpoint

| Tugas | Status | Bukti |
|---|---|---|
| B02-R-01 | PASS | Audit Git, distribusi APK, repro API 26, config/native/route dan SQL metadata baca-saja. |
| B02-R-02 | PASS | Auth, guard, cold restore, pemulihan error dan visual terverifikasi di AVD dengan target uji terisolasi. Bukti lokal penuh bergantung pada R-05. |
| B02-R-03 | PASS | Skeleton bersama, lazy render, 22 dompet, retry, filter, pull-to-refresh, deduplikasi dan 20 startup. |
| B02-R-04 | PASS | PostgreSQL 15 tes / 283 assertion dan 33 unit tests / 149 assertion. |
| B02-R-05 | PASS | Recovery, pemeriksaan ACL, seeder idempoten dan HTTP lokal terverifikasi. |
| B02-R-06 | PASS | Bukti implementasi dan backlog B09 ditautkan. QA akhir belum diterima. |

## Acceptance criteria

| ID | Status | Bukti dan batasan |
|---|---|---|
| Q01 | PASS | Instalasi biasa API 26 pada AVD baru via flutter run --no-resident --use-application-binary. Proses pembungkus berakhir 143 setelah sinkronisasi. UiAutomator terpisah memverifikasi login dan reset sandi. SHA-256 base.apk di AVD sama dengan APK terbaru di host. |
| Q02 | PASS | HTTP 200 public config; Laravel native 19080, Auth Emulator 19099, klien hanya localDebug untuk 10.0.2.2. Build tanpa defines menunjukkan cara pemulihan. |
| Q03 | PASS | API yang terhenti menghasilkan timeout dan retry di API 26. Mode pesawat aktif pada AVD API 37 menghasilkan layar error tanpa data privat. Setelah koneksi dipulihkan, retry kembali ke login dengan satu GET app-config. Widget memeriksa jumlah request dan prioritas gate setelah retry. |
| Q04 | PASS | APK biasa menolak login invalid. Registrasi, gerbang email, cooldown resend, verifikasi OOB dan reset sandi lulus melalui Auth Emulator. Saat registrasi dinonaktifkan pada fixture, tombol hilang dan login akun lama berhasil. |
| Q05 | PASS | Sesi sah pulih saat cold launch. Setelah reset password di Auth Emulator, sesi lama kembali ke login. Data dompet akun pertama tidak muncul pada akun kedua. Android intent VIEW /wallets ketika logout menampilkan login. |
| Q06 | PASS | Widget memverifikasi prioritas maintenance, update wajib dan versi opsional. PostgreSQL memverifikasi endpoint publik dan akun tunduk pada gate. |
| Q07 | PASS | APK API 26 melalui onboarding → daftar kosong → form → simpan QADompet → detail dan riwayat dengan IDR 150000 dari Laravel. Cache rute Laravel lama menyebabkan 404. Setelah php artisan route:clear, lima rute dompet tersedia dan retry berhasil. |
| Q08 | PASS | 22 dompet sintetis melalui WalletCommand, satu GET per halaman, terminal tanpa tombol lanjut, filter arsip dan pull-to-refresh masing-masing satu GET. Widget membuktikan respons lama diabaikan saat filter berubah, skeleton tanpa saldo palsu, deduplikasi, dan retry footer. |
| Q09 | PASS | PostgreSQL memverifikasi opening/correction/archive/restore/quota, transfer + fee, adjustment, scope owner, dan Console command dengan step-up. |
| Q10 | PASS | Riwayat delta tidak ditulis ulang; target absolut terpisah. Uji aktual mencakup reversal, retry konkuren, perhitungan eksak, dan kegagalan atomik. Migrasi 44 nullable; hanya `cakar_test_app` memiliki UPDATE kolom tambahan tersebut pada target uji, tanpa UPDATE jurnal. |
| Q11 | PASS | Smoke visual API 26/37, login terang/gelap, keyboard saat login dan pengisian form, label semantik, registry Lucide, Manrope/Inter. Integrasi Android API 26 lulus untuk ID terang dan EN gelap 2×. Uji narasi TalkBack manual tetap backlog aksesibilitas. |
| Q12 | PASS | Backup/restore, 44 migrasi, ownership, ACL, integritas dan HTTP 200 app-config dengan runtime lokal. E2E APK ke database lokal dipulihkan ditunda ke B09. |
| Q13 | PASS | 20 cold launches, median 2.089 ms, p95 2.419 ms dan satu request API tiap peluncuran pada APK debug. |

## Bukti uji

- Baseline `origin/development` backend `8317a83`, mobile `b83ada6`; cabang lokal `fix/b02-r-foundation`.
- Backend `composer validate --strict`, Pint, `composer analyse`, `npm run api:lint` lulus. 70 operasi OpenAPI, 70 terpetakan dan lima validasi contoh. Snapshot kedua repo SHA-256 `3c7c683bf3be01641262b7bb839c23e18bc08159b066dc85f79332548a3ed8ad`.
- PHPUnit 12.5.51 / PHP 8.4.28. 33 tes unit / 149 assertion. `MobileProfilePostgresTest` dan `LedgerCommandPostgresTest` pada PostgreSQL 17.11, total 15 tes / 283 assertion, role uji terisolasi. Katalog menunjukkan 40 tabel, 44 catatan migrasi dan migrasi balance_target ke-44 pada batch 4.
- Flutter 3.50.4 / Dart 3.14.4. Format, analyze tanpa temuan, 14 tes unit/widget dan dua tes Android. AVD CAKAR_API_26 Android 8.0, `emulator-5580`; satu host, PHP native, Firebase Auth Emulator dan `pgsql_test` yang dipilih eksplisit. Data sintetis saja.
- APK awal SHA-256 `8c314bff4ff28bf3e952ada12329f058ba1cea3e98dfcbb1d6a114bb6263634f`. APK fix pertama SHA-256 `02d1f24ab33f4651d60925e45513d08b9c1f4d3dff48223518f6cbd627434946`, 235.477.086 byte. Artefak awal review `cakar-mobile/build/app/outputs/flutter-apk/app-local-debug.apk`, SHA-256 `9853ff1cbef51c17a59452e6e6fcb7642fdedb7df63fe0fe08b2c562f5e5a026`, 235.475.367 byte. Build dengan `flutter build apk --debug --flavor local --dart-define-from-file=config/local.emulator.json`.
- APK biasa, pengujian manual terotomasi via UiAutomator tanpa test entrypoint. API mencatat `GET /api/v1/app-config` ketika signed out, `GET /api/v1/me` dan `POST /api/v1/me/provision` setelah login, `GET /api/v1/me` pada relaunch, dan `GET /api/v1/wallets` hanya ketika dompet dibuka. APK log hanya tahap dan durasi. Tidak ada email/password atau header auth yang dicatat pada bukti.
- Bukti lokal tersanitasi tersedia untuk [APK sebelum fix](../qa/b02-r/before.png), [login](../qa/b02-r/after-login.png), [onboarding](../qa/b02-r/after-onboarding.png), [recovery tanpa konfigurasi](../qa/b02-r/after-recovery.png), [timeout](../qa/b02-r/timeout.png), [daftar dompet](../qa/b02-r/after-wallet.png) dan [data startup](../qa/b02-r/cold-start.txt). Instruksi build/run biasa ada pada README mobile.

### Bukti lanjutan

- APK debug local terbaru `id.cakar.app.local` berukuran 235478069 byte dengan SHA-256 `8f49643101ee58e7ff678594c64fe7a7eb1b2b9c3f372a71e32b926771d05780`. Konfigurasi publik `config/local.emulator.json`, Android minSdk 26, target 36. APK sebelumnya 9853ff1c memverifikasi registrasi, reset, pergantian pemilik dan simpan dompet. APK 8024ad02 memverifikasi guard, pagination, filter dan mode pesawat. Perubahan berikutnya hanya menyesuaikan inset splash native API 31 ke atas.
- `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze`, `flutter test` dan `flutter test --no-pub -d emulator-5580 --flavor local integration_test/foundation_android_test.dart` lulus. Tes Android auth dan wallet yang sebelumnya langsung menunggu profil telah diperbarui agar bisa melewati onboarding; bukti interaksi akun dan dompet berasal dari UiAutomator di APK biasa. Skenario transfer/adjustment pada APK berasal dari verifikasi B02 sebelumnya.
- Pengamatan performa API 37. Pada boot pertama emulator dengan render perangkat lunak dan host sibuk, dua `am start -W` mencatat timeout (12.494 dan 13.751 ms). UiAutomator kemudian menemukan layar login atau pemulihan sesuai konektivitas. Ini risiko startup pada emulator tersebut, terpisah dari sampel API 26. Verifikasi release/perangkat fisik tetap tertunda.

Bukti AVD mencakup [instalasi baru API 26](../qa/b02-r/fresh26.png), [splash dengan inset](../qa/b02-r/splash37.png), [login gelap](../qa/b02-r/dark-login.png), [mode pesawat](../qa/b02-r/offline37.png), [detail dompet sintetis](../qa/b02-r/detail.png), dan [halaman kedua](../qa/b02-r/page-two.png).

## Pengukuran startup

20 proses cold start dengan `am force-stop` lalu `am start -W`, sesi signed out, debug APK 9853ff1c, AVD API 26, backend host sehat dan cache OS tidak dikosongkan. Ukur dari pengiriman perintah launch sampai observasi marker aman `CAKAR boot login` pada PID baru. Marker terjadi setelah keputusan bootstrap; pengamatan lewat ADB menambah overhead dan tidak setara benchmark release/profile dari presentasi frame. Median **2.089 ms**, p95 nearest rank **2.419 ms**, rentang 1.835–2.447 ms. Setiap launch menghasilkan tepat satu `GET /api/v1/app-config` dan tidak memanggil dompet. APK lama tidak mengambil API karena berhenti pada starter; pencapaian readiness tidak bisa dibandingkan langsung.

## Pemulihan cakar_local dan bukti PostgreSQL

**Migrasi maju selesai.** Target PostgreSQL 17.11 di `cdc_postgres-17`, `127.0.0.1:15432`, database `cakar_local`, search path Laravel `cakar`. Database tetap dimiliki `admin_cdc`. Preflight READ ONLY menemukan satu tabel aplikasi kosong, `migrations`, sequence belum dipakai, empat fungsi trigger tanpa tabel jurnal, nol large object, foreign table, transaksi prepared atau sesi lain. Tidak ditemukan record pengguna atau keuangan yang perlu dipertahankan. Riwayat sebelum keadaan tersebut tidak dapat direkonstruksi dari katalog saat ini.

- Backup sebelum perubahan berupa custom dump privat di luar Git, `~/.local/share/cakar-backups/b02-r-WeONmzLg/local.dump`, SHA-256 `4a11a3fcb2630a50048be50a05bded36d7ee1dfe4ff358271819e874db689762`. Restore memakai `pg_restore --exit-on-error --single-transaction` ke `cakar_restore_b02r_weonmzlg`, dengan batas koneksi 0 dan akses PUBLIC dicabut. Dump SQL sumber dan hasil restore identik setelah normalisasi token acak restrict. SHA-256 keduanya `25b3086768bcf463aecd75d128afeb8c00388c996e1161348b2d0517ea96d175`. Target restore dipertahankan untuk review.
- DBA mentransfer ownership hanya pada `cakar.migrations` setelah pengecekan ulang dan lock eksklusif. PostgreSQL menyertakan indeks dan sequence yang bergantung pada tabel tersebut. Koneksi `pgsql_local_migrate` menggunakan `cakar_local_migrate`. Pemulihan memakai salinan sementara migrasi dalam satu transaksi luar. Pada nomor 40 saja, empat pernyataan pembuatan fungsi yang sudah ada dilewati setelah pemeriksaan byte-per-byte body, pemilik, signature, bahasa, mode invoker, search path dan ACL runtime. Enam trigger dan pencabutan EXECUTE publik tetap dijalankan. Sumber asli dan riwayat migrasi dipelihara oleh Laravel. Nomor 41 menerapkan grant bawaan sesuai persetujuan terpisah PO.
- `php artisan migrate:status --database=pgsql_local_migrate` mencatat 44 Ran, 44 nama unik dalam batch 1. Nama, kolom termasuk tipe/nullability/default, definisi constraint dan indeks cocok dengan `cakar_test` yang memiliki empat batch. Tidak ada objek relasi salah pemilik, indeks tidak valid, atau constraint belum tervalidasi.
- 40 tabel termasuk migrations, 58 FK (27 komposit), 42 UNIQUE, 68 CHECK, 42 indeks reguler, 5 indeks unik parsial, empat fungsi, enam trigger aktif dengan dua deferred. Dua fungsi dan dua trigger tambahan pada target uji berasal dari provisioning privasi B01. `balance_target` BIGINT nullable. Seeder idempoten IdentityReferenceSeeder dan WalletReferenceSeeder menghasilkan 1 paket, 18 template kategori, 3 fitur dan 3 pemetaan.
- Runtime terverifikasi `cakar_local_app` tanpa CREATE, akses migrations, koneksi cakar_test atau UPDATE balance_target. USAGE untuk sequence jobs dan failed_jobs, jurnal SELECT/INSERT saja. Ada nol pengguna, dompet, event, baris jurnal dan pelanggaran keseimbangan. Pemeriksaan lokal ini hanya mencakup metadata dan rekonsiliasi kosong. Uji commit/rollback memakai fixture sintetis di `cakar_test`.
- Uji tambahan PostgreSQL pada `PostgresFoundationTest` dan `LedgerCommandPostgresTest` lulus 18 tes / 126 assertion. Dua metode yang mencoba TRUNCATE atau DML langsung atas histori tidak dijalankan sesuai batas operasi. Lima tes command tumpang tindih dengan suite 15 tes sebelumnya. Pemeriksaan fungsi semula mengasumsikan hanya empat fungsi dan gagal saat menemukan provisioning B01. Tes sekarang menguji juga identitas owner, jalur pencarian, keamanan invoker/definer dan larangan EXECUTE bagi runtime serta PUBLIC pada kedua fungsi privasi.
- Awalnya runtime ditolak dengan SQLSTATE 42501. PO kemudian menyetujui grant terbatas B01/B02 dalam database/provisioning/local-mobile.sql. LocalMobileBootstrapSeeder memeriksa environment, koneksi, schema dan role, lalu memakai PublishMobileConfig dengan aktor audit suspended tanpa login yang dapat digunakan. Registrasi lokal aktif, maintenance mati, build minimum dan terbaru 1. Dua eksekusi menghasilkan satu revisi, satu audit publikasi dan nol admin aktif. Hak UPDATE balance_target lokal kini tersedia. Akses baca admins, perubahan konfigurasi, UPDATE/DELETE jurnal dan koneksi lintas DB tetap ditolak.
- Uji langsung melalui bin/serve-local pada 127.0.0.1:19080 menghasilkan /up 200, /api/v1/app-config 200 (runtime melihat revisi 1), /api/v1/wallets 401 tanpa token, /admin 403 dan /admin/login 503 sesuai Console nonaktif. Tidak ada pengguna atau jurnal lokal. Jalankan melalui wrapper agar override host dan username .env tidak mengarahkan proses ke identitas yang salah.
- Setelah penambahan guard, PHP unit/feature 34 tes / 151 assertion. MobileConfigPublicationPostgresTest pada cakar_test 7 tes / 107 assertion termasuk smoke Livewire. Laravel Pint, composer validate --strict, composer analyse dan npm run api:lint lulus. Bukti APK dan angka startup di atas berasal dari sebelum instruksi penundaan QA perangkat dan menggunakan cakar_test.

## Backlog verifikasi B01 dan gate

| Sisa | Owner dan langkah |
|---|---|
| HTTPS Development | PO/infra menetapkan URL HTTPS nonproduksi. Tim mobile menguji APK dev dan Firebase auth end-to-end. |
| Firebase/R2 purge dan aktivasi role request | PO/DBA menentukan akun service dan grant terpisah. Tim backend menguji revoke dan purge yang retry-safe terhadap provider nonproduksi. |
| Restore/replay tombstone | PO/DBA menyetujui target restore terisolasi dan backup; tim backend menjalankan dan mencatat bukti. |

Implementasi berlanjut melalui PR ke development. Keputusan personal release dan production tetap milik PO.
