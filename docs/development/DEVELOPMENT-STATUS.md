# Status pengembangan CAKAR

| Tugas | Status | Bukti atau lingkup |
|---|---|---|
| B00-001 | Approved | Review dokumentasi dan audit lokal. |
| B00-002 | Approved | Toolchain Android native terpasang. PO mengklarifikasi PostgreSQL 17 lokal di Docker. |
| B00-003 | Approved | Fondasi Laravel 13 dan Filament 5. Build aset dan smoke test tanpa database lulus. Panel terkunci sampai identitas admin tersedia. |
| B00-004 | Approved | Fondasi Flutter Android dan empat flavor. APK debug local berhasil dibangun. Empat smoke test lulus. |
| B00-005 | In progress | Audit Git, dokumentasi dan checkpoint lokal untuk review. Status persetujuan dicatat setelah review. |

## Pengujian yang masih tertunda

- **Backend:** koneksi, skema, migrasi, constraint, transaksi, serta queue PostgreSQL 17. Guard, provider, model admin, MFA, dan identitas mobile berada pada tahap identitas.
- **Mobile:** instalasi dan peluncuran pada perangkat atau emulator API 26, uji coexistence flavor, Firebase, dan signing produksi. Hanya APK debug `local` dibangun di B00-004. Tiga flavor lain diperiksa melalui merged manifest.
- **Lint dan sinkronisasi API:** standar OpenAPI, versioning kontrak, dan snapshot konsumen ditangani di B00-008.
- **Rilis:** implementasi fitur lengkap, seluruh QA MVP, restore drill, dan persetujuan PO masih diperlukan.

## Verifikasi mobile pada checkpoint B00-005

Dengan toolchain CAKAR, `flutter analyze --no-pub` dan `flutter test --no-pub` lulus. Runner melaporkan 4 tes lulus. `flutter pub get --offline --enforce-lockfile` menegaskan bahwa resolusi Dart dapat dipakai dari cache yang sudah ada. Pemeriksaan ini mencakup unit dan widget test.
