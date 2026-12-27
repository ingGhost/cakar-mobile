# B09 — Bukti keamanan, APK lokal dan restore

Tanggal 28 Desember 2026. Dasar pengujian B08-003 adalah backend `ae19b85` dan mobile `fddc16d`. Pemeriksaan memakai fixture sintetis pada PostgreSQL 17.11 `cakar_test`, Firebase Auth Emulator `demo-cakar` di loopback, dan Android AVD khusus QA.

## B09-001

- Laravel 97 tes dengan 470 asersi dan Pint lulus. Larastan lulus. Matriks negatif memeriksa respons 401, `no-store`, dan request ID untuk endpoint privat sebelum akses basis data, termasuk pengumuman, profil, dompet dan mutasi.
- PostgreSQL mobile/ledger 46 tes dengan 1.152 asersi, Console 7 dengan 95, konfigurasi/purge 9 dengan 154. Hasil mencakup isolasi pemilik, posting/pembalikan, konflik dan idempotensi, MFA/role, metadata antrean terbatas, akun ditutup dan purge retry-safe dengan penyedia pengganti.
- Composer audit dan npm audit melaporkan nol advisory. OpenAPI 1.0.11 lulus lint, cakupan 70 operasi dan 5 contoh. Flutter analyze bersih dan 44 unit/widget lulus untuk kode Dart yang sama.
- APK debug local reguler `build/app/outputs/flutter-apk/app-local-debug.apk` sebesar 207.186.620 byte. SHA-256 `b4d42cde5669ff8f1307474f628ee0d88ae93997524be5b4c92c7257f7c40f67`. Package `id.cakar.app.local`, minSdk 26, compile/target 36. Build 146,1 detik. AVD API 26 berhasil memasang, mereset data aplikasi uji, dan menjalankan APK melalui ADB dan UI Android.
- APK lulus sandi salah, login, provisioning, onboarding, cold session restore, navigasi transaksi, histori jurnal dompet sintetis, PIN setelah proses dihentikan, unlock serta logout yang menghapus navigasi privat. Ketika API sementara dijeda, APK menampilkan timeout dan Retry. Setelah API dipulihkan, Retry kembali ke beranda dalam sesi yang sama. Uji ini mencakup gangguan layanan pada loopback. Uji radio offline, write saat putus, akses perangkat fisik dan verifikasi dev HTTPS masih terbuka.
- Smoke HTTP pada backend uji. `GET /up` mengembalikan 200, dan `GET /api/v1/announcements` tanpa token mengembalikan 401.

## Latensi loopback

Masing-masing 10 GET berurutan pada PHP development server dan Auth Emulator. Sebelum perbaikan, SDK menunggu Google Cloud Application Default Credentials ketika membuat klien Auth Emulator. Penemuan kredensial jaringan dibatasi hanya selama inisialisasi klien demo. Verifikasi token, pencocokan akun, disablement dan revokasi tetap berjalan. Klien penemuan ADC yang semula terpasang dikembalikan setelah inisialisasi. Jalur provider nyata tetap memakai konfigurasi SDK standar.

| Endpoint | Median awal | Median setelah | Maksimum setelah |
|---|---:|---:|---:|
| app-config | 20 ms | 22 ms | 26 ms |
| me | 3.059 ms | 30 ms | 44 ms |
| dashboard | 3.090 ms | 48 ms | 51 ms |
| transactions | 3.071 ms | 39 ms | 52 ms |

Angka ini bukti regresi lokal. Profil dengan pengukuran langsung layar actionable, pengukuran perangkat target, aksesibilitas, regresi visual, dan uji beban pada konfigurasi target masih terbuka.

## B09-002 · Kompatibilitas dan startup

- APK reguler dengan checksum di atas diuji pada AVD Android API 26 dan API 37. API 37 lulus instalasi, layar login mode malam 2×, login sintetis, dan pemulihan sesi setelah restart. Percobaan input awal pada API 37 dikoreksi dengan membaca ulang posisi field setelah keyboard bergeser.
- Android API 26 menjalankan 20 cold launch signed-out setelah proses dihentikan. Waktu `am start -W` median 2.065,5 ms dan p95 3.030 ms. Deteksi layar masuk melalui UIAutomator median 4.040 ms dan p95 5.029 ms. Angka kedua mencakup jeda probing dan waktu dump aksesibilitas. AVD memakai software rendering dan APK debug. Target p95 5 detik sampai layar actionable belum terverifikasi melalui metode ini.
- Flutter format dan analyze lulus. 46 unit/widget lulus, termasuk pemeriksaan baru target sentuh Android dan label semantik layar login dengan Indonesia/terang serta Inggris/gelap, lebar 320 dan skala teks 2×. Bukti ini melengkapi smoke emulator. Fokus TalkBack, kontras dan regresi visual seluruh layar tetap terbuka.
- Build Vite backend, Composer validate, dan Pint lulus. Paket debug yang sama dipakai pada kedua AVD dan tidak berisi bahan autentikasi fixture.

## Restore PostgreSQL 17

Snapshot `cakar_test` dibuat setelah posting saldo awal sintetis melalui API runtime (HTTP 201). Dump custom berukuran 1.698.312 byte, SHA-256 `26d88bb64190c34b9471961005c44c016bd8e9b3f517f1ac56f0c651611268a2`. Restore satu transaksi ke `cakar_restore_b09` berhasil. Database sementara ditandai sebelum restore, akses PUBLIC dicabut dan koneksi role runtime maupun migrator reguler ditolak. Inventaris sumber dan restore sama, dengan 56 migrasi, 40 tabel, 211 constraint, 1.730 event dengan 4.068 baris jurnal dan nol event tidak seimbang. Total debit dan kredit identik. Tombstone sintetis ikut dipulihkan. Database sementara, dump, serta baris tombstone khusus drill dibersihkan setelah verifikasi.

Replay tombstone sintetis juga lulus pada drill kedua yang diotorisasi. Restore yang belum diadaptasi menolak purge sesuai guard nama database. Di target sementara yang ditandai, tiga fungsi salinan mempertahankan kontrol role dan menggunakan nama target restore. Role worker memproses tombstone fixture dua kali. Akun dan jurnal fixture yang berstatus deleting hilang, tombstone selesai, akun pembanding beserta dua baris jurnal tetap utuh, dan permintaan purge atas akun aktif ditolak. Role aplikasi tetap tidak dapat CONNECT ke target, EXECUTE purge, atau DELETE jurnal. Database dan dump sementara dibersihkan. Hak dan fungsi pada database sumber tetap sama. Verifikasi watermark tombstone yang independen, rekonsiliasi R2/Firebase, dan replay pada prosedur pemulihan lingkungan target masih terbuka.

## Gate

Status **B09 IN PROGRESS**. Cakupan tersisa ada di [backlog mobile](../qa/B09-MOBILE.md). Review Console interaktif, pengumuman pada APK dengan grant sesuai target, worker/scheduler aktual, uji aksesibilitas dan performa target, HTTPS Development, Firebase/R2 target dan replay tombstone melalui prosedur lingkungan target tetap menahan gate rilis. Hasil lokal menggunakan build debug untuk pengujian.
