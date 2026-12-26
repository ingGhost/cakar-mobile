# Urutan otoritas dokumentasi

1. Keputusan eksplisit terbaru Product Owner.
2. ADR dan Change Request yang diterima, termasuk koreksi PO di akhir ADR.
3. PRD yang disetujui.
4. UX dan Design System yang disetujui.
5. Technical Design dan kontrak implementasi.

Roadmap, backlog, dan QA menerapkan baseline tersebut. Laporkan kontradiksi yang masih berpengaruh ke PO dan tunggu keputusan sebelum mengerjakan bagian yang terdampak. Dokumen sumber terdaftar di [indeks dokumentasi](../README.md).

## Klarifikasi yang berlaku pada B00-005

| Topik | Keputusan yang berlaku | Rujukan |
|---|---|---|
| Lokal | Menurut koreksi eksplisit PO di B00-002 dan B00-003, PostgreSQL 17 sudah berjalan di Docker lokal. Laravel dan Flutter dijalankan native. Klien PostgreSQL native tidak menjadi prasyarat setup mobile. | Keputusan PO B00-002/003 mengoreksi asumsi instalasi database pada ADR-015 dan TDD. |
| Remote | DEV, STAGING, dan PROD memakai Docker Compose. CI/CD otomatis ditunda. Pengujian dan review tetap berlaku. | [ADR-015](../architecture/adr/ADR-015.md), [ADR-016](../architecture/adr/ADR-016.md). Koreksi ADR-016 mengendalikan penerapan CI yang disebut PRD NFR-10. |
| Foto bukti | Satu foto opsional untuk transaksi manual termasuk MVP. | [CR-001](../architecture/adr/CR-001-receipt-mvp.md), [delta visual](../design/CR-001-002-Visual-Delta.md). |
| Ikon | Ikon semantik wajib pada mobile dan Console sesuai registry dan kontrak. | [CR-002](../architecture/adr/CR-002-icons.md), [registry](../design/icon-registry.json). |
| Personal release | Seluruh fitur MVP dan kriteria penerimaannya wajib selesai sebelum personal release. | [ADR-017](../architecture/adr/ADR-017.md), [PRD](../product/PRD-v1.1.md). |
| Autentikasi | Identitas Super Admin, guard, dan MFA terpisah dari identitas mobile Firebase Auth. | [ADR-007](../architecture/adr/ADR-007.md). |

## Klarifikasi kelanjutan B00 ke B01

PO meminta melewati pemeriksaan pada perangkat fisik untuk fondasi B00 dan melanjutkan pengembangan. Bukti Android B00 berasal dari emulator API 26 dan API 37. Pemeriksaan manual TalkBack dan syarat perangkat untuk rilis personal pada ADR-017 tetap tercatat. Penerimaan akhir B00-006 oleh Software Architect belum dicatat sebagai diberikan.

## Otorisasi tetap database pengembangan

- **`cakar_test`.** PO mengizinkan migrasi, rollback, reset skema uji yang terisolasi, fixture sintetis, seeder, dan tes otomatis. Gunakan role uji khusus. Sebelum operasi destruktif, pastikan target aktual adalah skema uji yang terisolasi dari data lokal dan lingkungan lain.
- **`cakar_local`.** PO mengizinkan migrasi maju non-destruktif setelah perubahan lulus di `cakar_test`, termasuk tabel, kolom, indeks dan constraint kompatibel yang mempertahankan data. Seeder data referensi harus idempoten. Lindungi data pengguna dan finansial. Periksa status migrasi dan akses runtime sesudahnya. Dilarang menjalankan rollback, migrasi destruktif, `db:wipe`, `migrate:fresh`, atau fixture uji di sini.
- Selalu verifikasi server aktual, nama database, skema dan role sebelum eksekusi. Pakai role migrasi dan runtime terpisah, serta hormati constraint ledger. Persetujuan tambahan tidak diperlukan untuk operasi yang tercakup di atas.
- Perluasan privilege, perubahan destruktif data lokal, database lain, infrastruktur Docker, staging, production, dan provisioning kredensial nyata memerlukan persetujuan eksplisit.
