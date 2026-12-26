# Alur kerja pengembangan

1. Gunakan `main` sebagai trunk integrasi. Buat branch singkat `feature/<id>-<topik>`, `fix/<id>-<topik>`, atau `chore/<id>-<topik>`, untuk satu perubahan yang dapat direview.
2. Ikuti [urutan otoritas](DOCUMENTATION-AUTHORITY.md) dan tautkan ID tugas serta kriteria yang terdampak. Berhenti pada kontradiksi yang memerlukan keputusan PO.
3. Jalankan pemeriksaan lokal pada [README proyek](../../README.md). Catat hasil aktual, cakupan, dan pengujian tertunda. Jalankan pengujian database pada PostgreSQL 17 uji yang telah disetujui.
4. Tinjau daftar staging, cek rahasia, dan sertakan lockfile yang diperlukan. Gunakan Conventional Commits, misalnya `chore(mobile): update development notes`.
5. Minta review sebelum merge ke `main`. B00-005 berhenti pada commit lokal terpisah per repo. Push dan merge dilakukan dengan persetujuan yang berlaku.
6. CI/CD dan deployment otomatis ditunda. Rilis remote mengikuti mekanisme Docker Compose dan promosi manual sesuai [ADR-015](../architecture/adr/ADR-015.md) dan [ADR-016](../architecture/adr/ADR-016.md).

Definisi selesai tiap tugas membutuhkan artefak, verifikasi yang berlaku, dan pelaporan keterbatasan. Personal release mengikuti seluruh kriteria MVP pada [ADR-017](../architecture/adr/ADR-017.md).
