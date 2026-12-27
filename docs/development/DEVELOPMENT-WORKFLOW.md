# Alur kerja pengembangan

1. Setelah fetch, gunakan `origin/development` terkini sebagai dasar integrasi. Buat branch singkat `feature/<id>-<topik>`, `fix/<id>-<topik>`, atau `chore/<id>-<topik>`, untuk satu perubahan yang dapat direview.
2. Ikuti [urutan otoritas](DOCUMENTATION-AUTHORITY.md) dan tautkan ID tugas serta kriteria yang terdampak. Berhenti pada kontradiksi yang memerlukan keputusan PO.
3. Jalankan pemeriksaan lokal pada [README proyek](../../README.md). Catat hasil aktual, cakupan, dan pengujian tertunda. Jalankan pengujian database pada PostgreSQL 17 uji yang telah disetujui.
4. Tinjau daftar staging, cek rahasia, dan sertakan lockfile yang diperlukan. Gunakan Conventional Commits, misalnya `chore(mobile): update development notes`.
5. Push branch task yang sudah diperiksa dan buka review dengan target `development`. Setelah review dan merge, verifikasi hash remote dan perbarui status. Mulai task berikutnya dari `origin/development` terbaru. `main` hanya untuk checkpoint fase yang lolos review dan siap rilis.
6. CI/CD dan deployment otomatis ditunda. Rilis remote mengikuti mekanisme Docker Compose dan promosi manual sesuai [ADR-015](../architecture/adr/ADR-015.md) dan [ADR-016](../architecture/adr/ADR-016.md).

Definisi selesai tiap tugas membutuhkan artefak, verifikasi yang berlaku, dan pelaporan keterbatasan. Personal release mengikuti seluruh kriteria MVP pada [ADR-017](../architecture/adr/ADR-017.md).

## Siklus eksekusi dan laporan

1. Buka status dan roadmap bersama. Periksa branch, checkpoint dan implementasi yang sudah ada. Ambil task siap dalam fase aktif serta acceptance dan referensi task tersebut.
2. Implementasikan pada source dan jalur penggunaan normal. Jalankan formatting, lint/static check, build dan tes yang berlaku. Bila gagal, selidiki, perbaiki dan ulangi pemeriksaan terdampak. Jangan turunkan aturan atau skip tes yang gagal.
3. Cocokkan acceptance satu per satu. Perbarui dokumentasi, status, utang teknis, tes tertunda dan bukti aktual. Sinkronkan roadmap/status bersama saat task lintas repo berubah. Pastikan snapshot paket tetap utuh.
4. Stage lingkup yang telah direview, cek rahasia, dan buat commit lalu push branch task untuk review. Laporkan ID, perubahan, hasil tes dan acceptance, blocker serta commit. Lanjutkan task siap lainnya setelah merge task saat ini terverifikasi. Berhenti untuk review gate sebelum fase berikutnya.
5. Eskalasi hanya untuk konflik persyaratan, perubahan arsitektur/scope, operasi database di luar [otorisasi tetap PO](DOCUMENTATION-AUTHORITY.md#otorisasi-tetap-database-pengembangan), biaya atau provisioning eksternal baru, perubahan keamanan, push/merge belum diotorisasi, serta deployment produksi atau rilis publik. Pada blocker, catat tindakan dan bukti yang masih dibutuhkan. Kerjakan bagian independen jika masih dalam fase dan otorisasi aktif.

Jika `origin/development` belum ada atau izin/proteksi branch menghalangi merge, berhenti dan laporkan blocker sebelum mengubah pengaturan repositori. Jangan force-push atau menulis ulang riwayat. Pilih pemeriksaan yang sesuai lingkup perubahan. Perubahan finansial, database, autentikasi maupun keamanan memerlukan tes integrasi relevan. Dokumen saja tidak memerlukan pengulangan seluruh suite.

## Instruksi PO setelah B02-R

Lanjutkan implementasi MVP mengikuti dependensi roadmap dan PR ke development. Gate implementasi memerlukan source dan kontrak selesai, pemeriksaan backend, PostgreSQL terkait, keamanan dan Console, lint dan sinkronisasi OpenAPI, Flutter format/analyze serta unit/widget per batch lulus, tanpa isu kritis dan dengan status serta traceability diperbarui. Gunakan **IMPLEMENTATION COMPLETE — MOBILE QA DEFERRED** bila terpenuhi. Tunda build dan instalasi APK, emulator, Flutter integration, E2E mobile, visual, aksesibilitas perangkat, startup dan regresi perangkat ke B09. Perbarui [backlog QA](../qa/B09-MOBILE.md) per kriteria. Gate ini tidak mengizinkan rilis atau deployment.
