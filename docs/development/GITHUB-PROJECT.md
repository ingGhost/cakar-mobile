# GitHub Project CAKAR

[CAKAR — Product Development](https://github.com/users/ingGhost/projects/7) adalah project privat milik `ingGhost`, nomor **7** dan ID GraphQL `PVT_kwHOAtlygs4Bxa6Z`. Repository sumber issue adalah `ingGhost/cakar-backend` dan `ingGhost/cakar-mobile`. Dokumen ini berlaku di kedua repo. Gunakan [status implementasi](DEVELOPMENT-STATUS.md), [roadmap](Development-Roadmap.md), dan [matriks QA](../qa/Requirement-Acceptance-Matrix.csv) untuk bukti dan dependensi.

## Tampilan dan field

| Field | Pilihan |
|---|---|
| Status | Backlog, Ready, In Progress, Blocked, Review, Done |
| Phase | B00–B10, B02-R, B07-R |
| Priority | P0, P1, P2, P3 |
| Category | Backend, Mobile, Console, Infrastructure, QA, Documentation |
| Work Type | Feature, Bug, Improvement, Task |
| QA Status | Not Run, Partial, Pass, Fail, Deferred |

Kanban merupakan tampilan pertama. Jika pengelompokan kolom belum muncul sesuai Status, pilih **Kanban → View settings → Column field → Status** dan simpan tampilan. GraphQL GitHub saat ini menyediakan pembaruan layout dan field yang terlihat. Roadmap dan Table tersedia sebagai tampilan tambahan. GitHub mencadangkan nama field `Type`, sehingga field pilihan bernama `Work Type`.

## Sinkronisasi lintas sesi

1. Siapkan GitHub CLI yang terautentikasi sebagai pemilik atau kolaborator yang berwenang, dengan scope `repo` dan `project`. Verifikasi akses dengan `gh project view 7 --owner ingGhost --format json`. Jika izin Projects hilang, jalankan `gh auth refresh -h github.com -s project` dan selesaikan otorisasi di browser. Simpan kredensial di mekanisme autentikasi CLI.
2. Cari Task ID pada mapping dan kedua repo. Gunakan judul `[TASK-ID] Judul` dan marker HTML `<!-- cakar-task-id: TASK-ID -->` sebagai kunci tetap. Cek issue terbuka dan tertutup sebelum membuat issue. Roadmap menyimpan dependensi dengan Task ID, yang dapat ditelusuri melalui mapping.
3. Gunakan `gh project item-list 7 --owner ingGhost --limit 200 --format json` untuk mengecek kartu. Tambahkan issue yang belum masuk dengan `gh project item-add 7 --owner ingGhost --url ISSUE_URL`. Ambil ID field dan opsi dengan `gh project field-list 7 --owner ingGhost --format json`, lalu gunakan `gh project item-edit` untuk memperbarui field pada kartu yang tepat.
4. Perbarui hanya status yang berubah. Catat scope saat In Progress, akar masalah saat Blocked, hasil tes dan commit/PR saat Review, lalu tutup issue saat Done. Periksa sumber bukti sebelum mencentang acceptance. Status QA dan visual yang belum diuji harus tetap tercatat.
5. Kumpulkan screenshot aktual dari aplikasi terpasang atau Console browser memakai fixture sintetis. Gunakan `gh issue comment ISSUE --repo OWNER/REPO --attach GAMBAR.png --body PESAN`. Perintah ini diverifikasi dengan GitHub CLI 2.108.0. Dialog komentar GitHub menyediakan attachment jika CLI yang terpasang belum mendukungnya. Cantumkan layar, konfigurasi, dan build. Gunakan `Visual Evidence Pending` sampai bukti siap dan redaksi lulus.
6. Untuk review gunakan PR ke `development` dan tautkan issue. Perbarui mapping bersama di kedua repo jika ada Task ID baru. Status board mengikuti hasil operasi dan QA aktual.

[Pemetaan 46 layar Android dan 25 layar Console](B07-R-SCREEN-INDEX.md) menunjukkan issue utama untuk setiap layar.

## Mapping Task ID ke issue

| Task ID | GitHub issue |
|---|---|
| B00-001 | [cakar-backend #34](https://github.com/ingGhost/cakar-backend/issues/34) |
| B00-002 | [cakar-mobile #32](https://github.com/ingGhost/cakar-mobile/issues/32) |
| B00-003 | [cakar-backend #35](https://github.com/ingGhost/cakar-backend/issues/35) |
| B00-004 | [cakar-mobile #33](https://github.com/ingGhost/cakar-mobile/issues/33) |
| B00-005 | [cakar-backend #36](https://github.com/ingGhost/cakar-backend/issues/36) |
| B00-006 | [cakar-backend #37](https://github.com/ingGhost/cakar-backend/issues/37) |
| B00-007 | [cakar-mobile #34](https://github.com/ingGhost/cakar-mobile/issues/34) |
| B00-008 | [cakar-backend #38](https://github.com/ingGhost/cakar-backend/issues/38) |
| B00-009 | [cakar-backend #39](https://github.com/ingGhost/cakar-backend/issues/39) |
| B01-001 | [cakar-backend #40](https://github.com/ingGhost/cakar-backend/issues/40) |
| B01-002 | [cakar-backend #41](https://github.com/ingGhost/cakar-backend/issues/41) |
| B01-003 | [cakar-backend #42](https://github.com/ingGhost/cakar-backend/issues/42) |
| B01-004 | [cakar-backend #43](https://github.com/ingGhost/cakar-backend/issues/43) |
| B01-005 | [cakar-backend #44](https://github.com/ingGhost/cakar-backend/issues/44) |
| B02-001 | [cakar-backend #45](https://github.com/ingGhost/cakar-backend/issues/45) |
| B02-002 | [cakar-backend #46](https://github.com/ingGhost/cakar-backend/issues/46) |
| B02-003 | [cakar-backend #47](https://github.com/ingGhost/cakar-backend/issues/47) |
| B02-R | [cakar-mobile #37](https://github.com/ingGhost/cakar-mobile/issues/37) |
| B03-001 | [cakar-backend #48](https://github.com/ingGhost/cakar-backend/issues/48) |
| B03-002 | [cakar-backend #49](https://github.com/ingGhost/cakar-backend/issues/49) |
| B03-003 | [cakar-backend #50](https://github.com/ingGhost/cakar-backend/issues/50) |
| B04-001 | [cakar-backend #51](https://github.com/ingGhost/cakar-backend/issues/51) |
| B04-002 | [cakar-backend #52](https://github.com/ingGhost/cakar-backend/issues/52) |
| B05-001 | [cakar-backend #53](https://github.com/ingGhost/cakar-backend/issues/53) |
| B05-002 | [cakar-backend #54](https://github.com/ingGhost/cakar-backend/issues/54) |
| B05-003 | [cakar-backend #55](https://github.com/ingGhost/cakar-backend/issues/55) |
| B06-001 | [cakar-backend #56](https://github.com/ingGhost/cakar-backend/issues/56) |
| B06-002 | [cakar-backend #57](https://github.com/ingGhost/cakar-backend/issues/57) |
| B07-001 | [cakar-mobile #35](https://github.com/ingGhost/cakar-mobile/issues/35) |
| B07-002 | [cakar-backend #58](https://github.com/ingGhost/cakar-backend/issues/58) |
| B07-R | [cakar-mobile #38](https://github.com/ingGhost/cakar-mobile/issues/38) |
| B07-R-001 | [cakar-mobile #31](https://github.com/ingGhost/cakar-mobile/issues/31) |
| B07-R-002 | [cakar-mobile #39](https://github.com/ingGhost/cakar-mobile/issues/39) |
| B07-R-003 | [cakar-mobile #40](https://github.com/ingGhost/cakar-mobile/issues/40) |
| B07-R-004 | [cakar-backend #66](https://github.com/ingGhost/cakar-backend/issues/66) |
| B07-R-005 | [cakar-mobile #50](https://github.com/ingGhost/cakar-mobile/issues/50) |
| B07-R-006 | [cakar-mobile #51](https://github.com/ingGhost/cakar-mobile/issues/51) |
| B07-R-007 | [cakar-mobile #52](https://github.com/ingGhost/cakar-mobile/issues/52) |
| B07-R-008 | [cakar-mobile #53](https://github.com/ingGhost/cakar-mobile/issues/53) |
| B07-R-009 | [cakar-mobile #54](https://github.com/ingGhost/cakar-mobile/issues/54) |
| B07-R-010 | [cakar-backend #74](https://github.com/ingGhost/cakar-backend/issues/74) |
| B07-R-011 | [cakar-backend #75](https://github.com/ingGhost/cakar-backend/issues/75) |
| B07-R-012 | [cakar-backend #76](https://github.com/ingGhost/cakar-backend/issues/76) |
| B07-R-BUG-001 | [cakar-mobile #44](https://github.com/ingGhost/cakar-mobile/issues/44) |
| B07-R-BUG-002 | [cakar-mobile #46](https://github.com/ingGhost/cakar-mobile/issues/46) |
| B08-001 | [cakar-backend #59](https://github.com/ingGhost/cakar-backend/issues/59) |
| B08-002 | [cakar-backend #60](https://github.com/ingGhost/cakar-backend/issues/60) |
| B08-003 | [cakar-backend #61](https://github.com/ingGhost/cakar-backend/issues/61) |
| B09-001 | [cakar-backend #62](https://github.com/ingGhost/cakar-backend/issues/62) |
| B09-002 | [cakar-backend #63](https://github.com/ingGhost/cakar-backend/issues/63) |
| B09-003 | [cakar-backend #64](https://github.com/ingGhost/cakar-backend/issues/64) |
| B09-CONSOLE | [cakar-backend #71](https://github.com/ingGhost/cakar-backend/issues/71) |
| B09-INFRA | [cakar-backend #67](https://github.com/ingGhost/cakar-backend/issues/67) |
| B10-001 | [cakar-backend #65](https://github.com/ingGhost/cakar-backend/issues/65) |
