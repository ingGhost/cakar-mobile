# Status pengembangan CAKAR

**Fase aktif B00 — Fondasi.** [Roadmap eksekusi](Development-Roadmap.md) menentukan dependensi. B00-007 lulus pengujian emulator. B00-009 menunggu pemeriksaan visual pada perangkat fisik, TalkBack manual dan review fase. B01–B10 antre di belakang gate masing-masing. B00-008 sudah dapat dijalankan secara independen dan lulus.

| Tugas | Status | Bukti |
|---|---|---|
| B00-001 | Approved | Audit dokumen dan lingkungan diterima. |
| B00-002 | Approved | Flutter 3.50.4, Dart 3.14.4, JDK mobile 25 dan Android SDK 36 diverifikasi pada setup. |
| B00-003 | Approved | Laravel/Filament bootstrap, build Vite dan tes fondasi. Panel admin fail-closed. |
| B00-004 | Approved | Empat APK debug dapat dipasang berdampingan dan diluncurkan pada AVD Android 8.0 (API 26). ID paket berbeda; compile/target API 36. |
| B00-005 | Approved | Kedua repo memiliki status, traceability dan checkpoint terpisah. |
| B00-006 | Terverifikasi, penerimaan akhir arsitek tertunda | PostgreSQL 17.11, 41 migrasi dan 40 tabel pada tiap skema. Rollback/reapply hanya di cakar_test. 15 integrasi/88 assertion dan 4 smoke/12 assertion lulus pada checkpoint backend. |
| B00-007 | Emulator lulus, pemeriksaan manual tertunda | Format/analyze dan 6 tes lokal lulus. Dua tes integrasi lulus pada masing-masing emulator API 26 dan API 37. APK debug `id.cakar.app.local` (min API 26; compile/target 36) berhasil diinstal dan diluncurkan di kedua emulator. |
| B00-008 | Terverifikasi lokal | Redocly OAS 3.1, 70 operasi, cakupan backlog dan 5 validasi contoh lulus. Hash snapshot cocok dengan backend. |
| B00-009 | Dalam review fondasi | Dependensi device/review tercatat di bawah. |

## Bukti yang masih tertunda

- **Berikutnya:** pemeriksaan visual pada perangkat Android fisik dan TalkBack manual untuk B00-007. Semantik ikon sudah lulus di emulator. Setelah bukti manual dan penerimaan akhir B00-006 tersedia, selesaikan review fase B00.
- **Mobile:** coexistence empat flavor terverifikasi pada emulator API 26. Signing produksi dan verifikasi aplikasi personal dilakukan pada gate rilis.
- **Backend:** worker queue end-to-end, guard/admin MFA, Firebase dan R2 nyata mengikuti tugas pemiliknya dan persetujuan provisioning. Isolasi PostgreSQL dibuktikan antara kedua database CAKAR. ACL database lain berada di luar cakupan.
- **Kontrak:** tes endpoint aktual dan parsing DTO dilakukan per fitur; OAS v1.0.0 masih baseline. Pemeriksaan contoh saat ini mewakili alur terpilih. Runtime auth/revocation dan kontrak lengkap diverifikasi saat implementasi.
- **Rilis:** seluruh QA MVP termasuk restore drill memerlukan bukti. Pemeriksaan perangkat, provider dan batas layanan tetap terlihat di review gate. Layanan domain keuangan belum aktif.

## Bukti Android B00-007

- Android 8.0.0 API 26, AVD `CAKAR_API_26`, image Google APIs x86_64 revisi 16. Android API 37, AVD `Medium_Phone_API_37.0`, image Google Play x86_64.
- Suite `integration_test/foundation_android_test.dart` menjalankan entrypoint flavor local. Di setiap emulator, kedua skenario lulus, yaitu Indonesia/terang/1× dan Inggris/gelap/2×. Suite memeriksa label semantik, teks, skala dan tema melalui dispatcher tes.
- Empat APK debug hadir bersamaan pada AVD API 26. `adb install`, `am start -W`, hierarki UI dan inventaris package manager mengonfirmasi bootstrap untuk `id.cakar.app.local`, `id.cakar.app.dev`, `id.cakar.app.staging` dan `id.cakar.app`.
- Peluncuran APK reguler via ADB terverifikasi di kedua emulator. Hierarki aksesibilitas Android menampilkan judul, subjudul dan label ikon. Tema gelap juga diperiksa secara visual setelah mengganti mode malam Android pada API 37. TalkBack terdeteksi pada emulator API 37. Narasi dan urutan fokus lewat TalkBack serta perangkat fisik belum diuji.

## Quality gate backend

Larastan 3.16.0 dan PHPStan 2.4.1 ditambahkan hanya untuk development. `composer analyse` lulus pada level 5 dengan database dinonaktifkan. PHP lint lulus pada 68 file. Carbon diperbarui dari 3.16.1 ke 3.17.0; `composer audit --locked` tidak menemukan advisory setelah pembaruan. Uji regresi setelah perubahan dependensi meluluskan 4 smoke test (12 assertion) dan 15 tes PostgreSQL (88 assertion) di `cakar_test`.

## Checkpoint terverifikasi

- Backend B00-006 `c61a1ef1e74e3d23306f0cd77e862e90fe0b1a85` pada origin `chore/b00-006-database-foundation`.
- Mobile B00-005 `dab0b60401fb58838c35000d66572434a40c014c` pada origin `chore/b00-005-foundation`.
- Checkpoint workflow, B00-007 dan B00-008 berada pada branch lokal `chore/cakar-autonomous-workflow` di masing-masing repo. Gunakan `git log -1 --format='%H %s'` dari branch tersebut untuk hash terkini.
