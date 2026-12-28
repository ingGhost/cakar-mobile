# AGENTS.md — cakar-mobile
Copy to root after PO authorization. Read same package, screen-contracts, component-contracts, icon-registry, tokens, approved visual baseline + CR-001/002 delta, OpenAPI and QA. Flutter feature-first MVVM/Riverpod/Dio/GoRouter, Firebase email/password, Android first; min API26 verify plugin compatibility. Never calculate authoritative financial balances locally or persist private finance cache. Build control/entitlements enforced backend; no offline writes. Reuse same idempotency identity after ambiguous write. All semantic UI items icon + accessible label, custom category picker required. Photo optional, independent retry; no OCR. Respect Manrope/Inter, graphite/teal, light/dark, Indonesian/English, screen IDs. Write unit/widget/integration, actual Android test. Contract snapshot pinned backend commit/hash; no secret in APK. No release until all MVP acceptance criteria pass and PO authorizes.

## In-repository references

- Start with the [documentation index](docs/README.md) and apply the [authority order and PO clarifications](docs/development/DOCUMENTATION-AUTHORITY.md) before implementing.
- Use the [API ownership notes](docs/api/README.md), [current status](docs/development/DEVELOPMENT-STATUS.md), and [workflow and completion gates](docs/development/DEVELOPMENT-WORKFLOW.md).
- Use the [README](README.md#struktur-dan-tanggung-jawab) for project structure, setup and verification. Run `flutter analyze` and `flutter test` after activating the CAKAR toolchain in the README. Record executed tests and pending checks in the task handoff.

## Kelanjutan lintas sesi

- Mulai dari [Development Status](docs/development/DEVELOPMENT-STATUS.md) dan [Roadmap B00–B10](docs/development/Development-Roadmap.md). Pilih tugas belum selesai yang dependensinya terpenuhi. Baca bagian PRD, ADR, QA, desain dan kontrak yang relevan. Berlakukan urutan pada [Documentation Authority](docs/development/DOCUMENTATION-AUTHORITY.md).
- Ikuti [workflow eksekusi](docs/development/DEVELOPMENT-WORKFLOW.md). Lanjutkan tugas siap dalam fase aktif sampai gate fase atau blocker yang nyata. Perbaiki kegagalan dan jalankan ulang tes yang terdampak. Catat bukti, deferment, hasil acceptance dan checkpoint. Jangan mengulang tugas atau migrasi yang sudah terverifikasi tanpa kebutuhan tugas baru.
- Mulai setiap task dari `origin/development` terkini pada branch pendek. Setelah pemeriksaan relevan, buat Conventional Commit, push branch task, lalu gunakan proses review repo untuk merge ke `development`. Verifikasi merge, perbarui status, dan mulai task berikutnya dari `development` hasil merge. `main` hanya untuk checkpoint fase yang selesai direview dan siap rilis. Jika branch remote tidak ada atau izin/proteksi menghalangi merge, laporkan blocker sebelum mengubah pengaturan. Jangan force-push, menulis ulang riwayat, atau merekam rahasia, data privat maupun hasil build di Git.

### Flutter

- Ikuti Effective Dart, null safety, feature-first MVVM serta batas widget–provider/ViewModel–repository–data source. Gunakan Riverpod, GoRouter dan Dio. Pakai state dan DTO immutable jika relevan. Jangan panggil API langsung dari widget atau hitung nilai finansial otoritatif di perangkat.
- Pakai komponen bersama, ARB id/en, token CAKAR, Manrope/Inter dan ikon registry dengan label aksesibel. Gunakan server sebagai otoritas untuk nilai dan akses. Perubahan state management atau arsitektur UI memerlukan persetujuan.
- Quality gate: Dart format, Flutter analyze, unit/widget/integration, build Android, dan verifikasi perangkat untuk perubahan yang memerlukannya. Catat API/flavor yang benar-benar diperiksa.

## Otorisasi tetap database pengembangan

- **`cakar_test`.** PO mengizinkan migrasi, rollback, reset skema uji yang terisolasi, fixture sintetis, seeder, dan tes otomatis. Gunakan role uji khusus. Sebelum operasi destruktif, pastikan target aktual adalah skema uji yang terisolasi dari data lokal dan lingkungan lain.
- **`cakar_local`.** PO mengizinkan migrasi maju non-destruktif setelah perubahan lulus di `cakar_test`, termasuk tabel, kolom, indeks dan constraint kompatibel yang mempertahankan data. Seeder data referensi harus idempoten. Lindungi data pengguna dan finansial. Periksa status migrasi dan akses runtime sesudahnya. Dilarang menjalankan rollback, migrasi destruktif, `db:wipe`, `migrate:fresh`, atau fixture uji di sini.
- Selalu verifikasi server aktual, nama database, skema dan role sebelum eksekusi. Pakai role migrasi dan runtime terpisah, serta hormati constraint ledger. Persetujuan tambahan tidak diperlukan untuk operasi yang tercakup di atas.
- Perluasan privilege, perubahan destruktif data lokal, database lain, infrastruktur Docker, staging, production, dan provisioning kredensial nyata memerlukan persetujuan eksplisit.

## B02-R

Ketentuan mobile dan gate B02-R mengikuti [Addendum Mobile UX & Performance v1.1](docs/architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](docs/development/B02-R-PHASE-REVIEW.md).

## Instruksi PO setelah B02-R

Lanjutkan implementasi MVP mengikuti dependensi roadmap dan PR ke development. Gate implementasi memerlukan source dan kontrak selesai, pemeriksaan backend, PostgreSQL terkait, keamanan dan Console, lint dan sinkronisasi OpenAPI, Flutter format/analyze serta unit/widget per batch lulus, tanpa isu kritis dan dengan status serta traceability diperbarui. Gunakan **IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED** bila terpenuhi. Tunda build dan instalasi APK, emulator, Flutter integration, E2E mobile, visual, aksesibilitas perangkat, startup dan regresi perangkat ke B09. Perbarui [backlog QA](docs/qa/B09-MOBILE.md) per kriteria. Gate ini tidak mengizinkan rilis atau deployment.

## GitHub Project CAKAR

- Mulai dari [board privat CAKAR](https://github.com/users/ingGhost/projects/7), [mapping Task ID](docs/development/GITHUB-PROJECT.md), status pengembangan dan roadmap. Cari marker `cakar-task-id` di kedua repository, termasuk issue tertutup, sebelum membuat issue baru.
- Perbarui kartu ke In Progress saat mulai. Catat scope sekali, lalu gunakan komentar untuk bukti baru, status, dan blocker. Jika terblokir, tulis bantuan yang diperlukan dan lanjutkan pekerjaan independen.
- Mulai task branch dari `origin/development` terbaru. Uji perubahan, commit, push branch tugas, gunakan review PR lalu verifikasi merge ke `development`. Pertahankan `main` sebagai checkpoint fase yang telah diterima.
- Gunakan Review saat implementasi siap tetapi QA atau bukti visual masih terbuka. Gunakan Done dan tutup issue setelah Definition of Done dan acceptance criteria terbukti. Import ulang tidak boleh mengembalikan progres aktual ke baseline roadmap.
- Ambil bukti visual dari aplikasi aktual dengan fixture sintetis, kumpulkan screenshot mobile per batch setelah B07-R selesai, dan tulis Visual Evidence Pending sampai tersedia. Lampirkan tanpa data pribadi, nilai finansial nyata, atau secret.
- Lanjutkan B09 lokal setelah UI B07-R selesai, lalu siapkan B10 setelah gate QA lokal. Tunggu persetujuan PO sebelum personal release atau production deployment. VPS, Compose target, HTTPS permanen dan Cloudflare R2 tetap DEFERRED.
