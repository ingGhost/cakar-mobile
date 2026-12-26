# Alur kerja pengembangan

1. Gunakan `main` sebagai trunk integrasi. Buat branch singkat `feature/<id>-<topik>`, `fix/<id>-<topik>`, atau `chore/<id>-<topik>`, untuk satu perubahan yang dapat direview.
2. Ikuti [urutan otoritas](DOCUMENTATION-AUTHORITY.md) dan tautkan ID tugas serta kriteria yang terdampak. Berhenti pada kontradiksi yang memerlukan keputusan PO.
3. Jalankan pemeriksaan lokal pada [README proyek](../../README.md). Catat hasil aktual, cakupan, dan pengujian tertunda. Jalankan pengujian database pada PostgreSQL 17 uji yang telah disetujui.
4. Tinjau daftar staging, cek rahasia, dan sertakan lockfile yang diperlukan. Gunakan Conventional Commits, misalnya `chore(mobile): update development notes`.
5. Minta review sebelum merge ke `main`. B00-005 berhenti pada commit lokal terpisah per repo. Push dan merge dilakukan dengan persetujuan yang berlaku.
6. CI/CD dan deployment otomatis ditunda. Rilis remote mengikuti mekanisme Docker Compose dan promosi manual sesuai [ADR-015](../architecture/adr/ADR-015.md) dan [ADR-016](../architecture/adr/ADR-016.md).

Definisi selesai tiap tugas membutuhkan artefak, verifikasi yang berlaku, dan pelaporan keterbatasan. Personal release mengikuti seluruh kriteria MVP pada [ADR-017](../architecture/adr/ADR-017.md).

## Siklus eksekusi dan laporan

1. Buka status dan roadmap bersama. Periksa branch, checkpoint dan implementasi yang sudah ada. Ambil task siap dalam fase aktif serta acceptance dan referensi task tersebut.
2. Implementasikan pada source dan jalur penggunaan normal. Jalankan formatting, lint/static check, build dan tes yang berlaku. Bila gagal, selidiki, perbaiki dan ulangi pemeriksaan terdampak. Jangan turunkan aturan atau skip tes yang gagal.
3. Cocokkan acceptance satu per satu. Perbarui dokumentasi, status, utang teknis, tes tertunda dan bukti aktual. Sinkronkan roadmap/status bersama saat task lintas repo berubah. Pastikan snapshot paket tetap utuh.
4. Stage lingkup yang telah direview, cek rahasia, dan buat checkpoint lokal. Laporkan ID, perubahan, hasil tes dan acceptance, blocker serta commit. Lanjutkan task siap lainnya pada fase aktif. Berhenti untuk review gate sebelum fase berikutnya.
5. Eskalasi hanya untuk konflik persyaratan, perubahan arsitektur/scope, operasi database di luar [otorisasi tetap PO](DOCUMENTATION-AUTHORITY.md#otorisasi-tetap-database-pengembangan), biaya atau provisioning eksternal baru, perubahan keamanan, push/merge belum diotorisasi, serta deployment produksi atau rilis publik. Pada blocker, catat tindakan dan bukti yang masih dibutuhkan. Kerjakan bagian independen jika masih dalam fase dan otorisasi aktif.
