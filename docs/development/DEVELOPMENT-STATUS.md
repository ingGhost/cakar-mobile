# Status pengembangan CAKAR

**Fase aktif B00 — Fondasi.** [Roadmap eksekusi](Development-Roadmap.md) menentukan dependensi. B00-007 masih membutuhkan pemeriksaan Android dan B00-009 menunggu penutupan bukti serta review fase. B01–B10 antre di belakang gate masing-masing. B00-008 sudah dapat dijalankan secara independen dan lulus.

| Tugas | Status | Bukti |
|---|---|---|
| B00-001 | Approved | Audit dokumen dan lingkungan diterima. |
| B00-002 | Approved | Flutter 3.50.4, Dart 3.14.4, JDK mobile 25 dan Android SDK 36 diverifikasi pada setup. |
| B00-003 | Approved | Laravel/Filament bootstrap, build Vite dan tes fondasi. Panel admin fail-closed. |
| B00-004 | Approved | Scaffold empat flavor; build debug local lulus. Bukti API 26 runtime tetap tertunda. |
| B00-005 | Approved | Kedua repo memiliki status, traceability dan checkpoint terpisah. |
| B00-006 | Terverifikasi, penerimaan akhir arsitek tertunda | PostgreSQL 17.11, 41 migrasi dan 40 tabel pada tiap skema. Rollback/reapply hanya di cakar_test. 15 integrasi/88 assertion dan 4 smoke/12 assertion lulus pada checkpoint backend. |
| B00-007 | Terverifikasi lokal, device tertunda | Tema terang/gelap, Inter/Manrope lokal, ARB id/en, adapter Lucide. Format/analyze, 6 tes dan build APK debug local lulus. APK id.cakar.app.local, min API 26, target/compile 36. |
| B00-008 | Terverifikasi lokal | Redocly OAS 3.1, 70 operasi, cakupan backlog dan 5 validasi contoh lulus. Hash snapshot cocok dengan backend. |
| B00-009 | Dalam review fondasi | Dependensi device/review tercatat di bawah. |

## Bukti yang masih tertunda

- **Berikutnya:** B00-007 verifikasi pada perangkat atau emulator Android yang tersedia, termasuk API 26, light/dark, scaling, bahasa dan TalkBack. `flutter devices` menunjukkan Linux dan Chrome. `flutter emulators` tidak menemukan AVD. Setelah bukti Android dan penerimaan B00-006 tersedia, selesaikan review fase B00.
- **Mobile:** coexistence empat flavor belum diuji pada perangkat. Signing produksi dan verifikasi aplikasi personal dilakukan pada gate rilis.
- **Backend:** worker queue end-to-end, guard/admin MFA, Firebase dan R2 nyata mengikuti tugas pemiliknya dan persetujuan provisioning. Isolasi PostgreSQL dibuktikan antara kedua database CAKAR. ACL database lain berada di luar cakupan.
- **Kontrak:** tes endpoint aktual dan parsing DTO dilakukan per fitur; OAS v1.0.0 masih baseline. Pemeriksaan contoh saat ini mewakili alur terpilih. Runtime auth/revocation dan kontrak lengkap diverifikasi saat implementasi.
- **Rilis:** seluruh QA MVP termasuk restore drill memerlukan bukti. Pemeriksaan perangkat, provider dan batas layanan tetap terlihat di review gate. Layanan domain keuangan belum aktif.

## Checkpoint terverifikasi

- Backend B00-006 `c61a1ef1e74e3d23306f0cd77e862e90fe0b1a85` pada origin `chore/b00-006-database-foundation`.
- Mobile B00-005 `dab0b60401fb58838c35000d66572434a40c014c` pada origin `chore/b00-005-foundation`.
- Checkpoint workflow, B00-007 dan B00-008 berada pada branch lokal `chore/cakar-autonomous-workflow` di masing-masing repo. Gunakan `git log -1 --format='%H %s'` dari branch tersebut untuk hash terkini.
