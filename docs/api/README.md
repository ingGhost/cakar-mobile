# Kontrak API CAKAR

Repo `cakar-backend` adalah pemilik kanonik pada `docs/api/openapi.v1.yaml`. Berkas [openapi.v1.yaml](openapi.v1.yaml) di repo mobile adalah snapshot konsumen awal dari baseline perencanaan yang sama.

- Paket sumber **CAKAR Master Product Package v1.0**, jalur `06-API/openapi.v1.yaml`.
- SHA-256 baseline `3c7c683bf3be01641262b7bb839c23e18bc08159b066dc85f79332548a3ed8ad`.
- [Katalog endpoint](Endpoint-Catalog.md) mendeskripsikan kontrak perencanaan. Keberadaan endpoint dalam dokumen belum membuktikan implementasi runtime.

B00-008 mencakup lint standar OpenAPI, kebijakan versi, dan sinkronisasi. Saat memperbarui snapshot, catat versi kontrak, commit backend yang telah direview, dan SHA-256. Sampai tahap itu, identitas snapshot ditetapkan oleh versi paket dan SHA-256 di atas.
