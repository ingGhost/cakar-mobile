# Kontrak API CAKAR

Repo `cakar-backend` adalah pemilik kanonik pada `docs/api/openapi.v1.yaml`. Berkas [openapi.v1.yaml](openapi.v1.yaml) di repo mobile adalah snapshot konsumen awal dari baseline perencanaan yang sama.

- Paket sumber **CAKAR Master Product Package v1.0**, jalur `06-API/openapi.v1.yaml`.
- SHA-256 baseline `3c7c683bf3be01641262b7bb839c23e18bc08159b066dc85f79332548a3ed8ad`.
- [Katalog endpoint](Endpoint-Catalog.md) mendeskripsikan kontrak perencanaan. Keberadaan endpoint dalam dokumen belum membuktikan implementasi runtime.

## Snapshot saat ini

OpenAPI 1.0.13. Riwayat transaksi menyediakan debt_id dan bill_occurrence_id opsional. Riwayat pembayaran pinjaman juga dapat menunjuk periode tagihan aktif. Pelunasan beberapa periode membuka periode terdahulu yang dialokasikan. SHA-256 4adacc7cbd5336e5014193c930b1ec697b56b7656240e3a80a443c4446f30c08. Sumber backend bd5d9bf5ad9f219c5a98db916fe02a104c36feab.

## Snapshot sebelumnya

OpenAPI 1.0.12. Profil meminta metadata paket secara opsional melalui `GET /me?include_plan=true`. SHA-256 `9ba521ca18ff6ad7a6d7bced23acee48493fd1eb29b26e4a5ecbc8895c56c45d`. Sumber backend `1851a7abd183fd983f5ce2db71b8dbfd920ea1d5`.

## Snapshot sebelumnya

OpenAPI 1.0.11. GET /announcements memakai sesi mobile dan hanya menampilkan pengumuman aktif sesuai target. SHA-256 `3924049dbdf1296b79b9c60e59c6ac7651387806377357a4ea710a59cde527c9`. Sumber backend `f85fdea21af1abdcb164079aa2a058ddde724eaf`.

## Snapshot sebelumnya

OpenAPI 1.0.10. Preferensi menyertakan offset jatuh tempo dan proyeksi opsional dengan zona serta target terbatas. SHA-256 `cc419c9d14cd587903775ee6997b314483e5f35e7a920948dd25cda8aa44a082`. Sumber backend `3f8384c4f2d804f125bbd1a153eba4ef3f48c018`.

## Snapshot sebelumnya

OpenAPI 1.0.9. Drilldown kategori berpaginasi, tren 12 bulan maksimum dan komponen rekonsiliasi kas lengkap. SHA-256 `577ae3f2851b1490382937a9e2aa5b0fac7eaa76aa7da673f3e33070a8649d68`. Sumber backend `dd8a66bbd987e01074948a58a26e79c2d3705545`.

## Snapshot sebelumnya

OpenAPI 1.0.8. Dashboard memuat bulan berjalan, tanggal saldo dan jumlah kewajiban estimasi. SHA-256 `fc450d06317520b69e1b27a9db317efd386a2da9ba6fa9c5663012b2982e63d4`. Sumber backend `0149b7920e455bde435e45fbdcd09be0259c6826`.

## Snapshot sebelumnya

OpenAPI 1.0.7. Metadata periode mengikuti snapshot, batas perubahan jadwal dan pelunasan eksplisit, respons voided. SHA-256 `2e1144f98a217e5b5d2369f462ca8e8661c48d1416e1c2746995c8f1a7829d0f`. Sumber backend `e431ef0aac112742f69cf0cf5bf468695405be95`.

## Snapshot sebelumnya

OpenAPI 1.0.6. LinkPaymentInput menerima transaction_revision opsional untuk menolak pilihan yang telah berubah. SHA-256 `9726517366ea1f2df57be925f86522fcb21206025bad6d4ea7ffd9824f0f9992`. Sumber backend `bbbb244eb7ceb3a4c32201584690187be959648f`.

## Snapshot sebelumnya

OpenAPI 1.0.5. Batas PO 180 bulan dan tambahan metadata agregat, konteks jadwal, progres dan status. SHA-256 `180261d8a49f99328e1f06c369ef8e9fb4a3a0550243a6a47dca58b9bdcfc82e`. Sumber backend `19c32af645722c78d18ac0a400c1d181845b6de2`.

## Snapshot sebelumnya

OpenAPI 1.0.4. Menjelaskan arah fee dan menambahkan note serta voided opsional untuk detail koreksi dan pembatalan. SHA-256 `1588bfc2247f28e57203f628517ceba4339e44a88cdd266f731c6f9b920dc470`. Sumber backend `4269c9afc0744aa767d5fd51425ebba3406e8415`.

## Snapshot sebelumnya

OpenAPI 1.0.3. PUT penggantian dan DELETE mensyaratkan If-Match berupa "id:revision". Pembatalan dengan lampiran mensyaratkan remove_receipt dengan nilai identik. SHA-256 `de605ce727d42b775c8b8b8a9d39e4c1d0457ba1d37dfd74d6adf3e6c36f8980`. Sumber backend `62138be6b4950139102e25c08cc4b695ee6412f4`.

## Snapshot sebelumnya

OpenAPI 1.0.2. Tambahan opsional label, linked, voided dan total terfilter lintas halaman transaksi. SHA-256 `0ef8307f8afa3d47047f3b89ac833cd08fc38d2e9af962ebdb0f9db0b21a309f`. Sumber backend `2467bf25b04b27ea3e4dbbedfea10c45004f1825`.

## Snapshot sebelumnya

OpenAPI 1.0.1 menambahkan parameter opsional q pada GET /categories untuk pencarian M-23 lintas halaman. SHA-256 `2fc83f1a360de87e82189d05c14619f607c7c9b69766f1f62a1652ffc7dfeba0`. Sumber backend `ded9e6396af819c31df7f5a6f6f516c494543bcd`.

## Snapshot awal v1

OpenAPI `3.1.0`, kontrak `1.0.0`, base path `/api/v1`. Sumber byte-for-byte adalah `cakar-backend@c61a1ef1e74e3d23306f0cd77e862e90fe0b1a85:docs/api/openapi.v1.yaml`. SHA-256 kedua repositori sama dengan baseline paket di atas.

Untuk perubahan berikutnya, review kontrak dan diff kompatibilitas di backend. Tambahan opsional tetap di v1 dan konsumen mengabaikan field baru. Perubahan required, tipe, makna atau penghapusan yang breaking memerlukan versi dan migrasi yang disetujui sesuai [ADR-008](../architecture/adr/ADR-008.md). Build Android berversi terpisah. Nilai enum asing memakai fallback aman dan izin yang tidak dikenal ditolak. Salin YAML setelah review, pin commit backend, versi dan SHA-256 di sini, lalu verifikasi checksum pada kedua repo.

Verifikasi hash dengan `sha256sum docs/api/openapi.v1.yaml` dan bandingkan dengan hash kanonik backend. Lint struktur, coverage, dan contoh dijalankan di backend. Tes consumer DTO mengikuti implementasi tiap endpoint.
