# Changelog CAKAR Mobile

## B10 · Development harian

Dev debug mendukung reverse ADB ke API 8002 dengan Firebase Development. Profil UAT local tetap terisolasi. Flutter analyze bersih dan 156 tes lulus dengan penghapusan akun diaktifkan untuk pengujian.

B10 · M-07 dan M-90 kini menempatkan judul panjang di area gulir ketika toolbar tidak cukup. Flutter analyze bersih. 50 tes identitas, desain dan permukaan lulus, termasuk 14 kombinasi terang/gelap pada 320 × 640 dan teks 180%. Reproduksi dengan `flutter test --dart-define=CAKAR_VISUAL_EVIDENCE=true --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true test/mobile_surfaces_test.dart test/identity_access_test.dart test/design_system_test.dart`. Hasil render widget ada di build/visual-evidence. [Status QA dan batas pengujian](https://github.com/ingGhost/cakar-backend/blob/development/docs/development/B10-NATIVE-QA.md).


## 2027-01-01

Sinkronisasi status B09 dengan backend dan panduan APK B10. Tidak ada perubahan runtime.

## Belum dirilis

- B08-003. Pengumuman bertarget, audit Console dan pemantauan antrean.

- B08-002. Pengelolaan akun dan keuangan melalui Console.

- B08-001. Dashboard Console baca-saja dan verifikasi MFA di PostgreSQL uji.

- B07-002. Pengingat lokal dan preferensi akun.

- B07-001. Navigasi, privasi tampilan dan PIN perangkat.

- B06-002. Grafik kategori, tren dan rekonsiliasi kas.

- B06-001. Dashboard periode dan estimasi saldo bebas.

- B05-003. Pelunasan dini, pembatalan dan histori jadwal.

- B05-002. Pembayaran tagihan, tautan transaksi dan cicilan utang.

- B05-001. Jadwal dan checklist tagihan per bulan.

- B04-002. Cicilan dan pelunasan, koreksi dan reversal.

- B04-001. Pokok utang dan piutang, status dan histori.

- B03-003. Bukti privat dan retry terpisah.

- B03-002. Transaksi manual, koreksi ledger dan riwayat.

- B03-001. Kategori berikon, tempat per pengguna, pencarian bertahap dan saran pribadi. Kontrak v1.0.1.

- B02-R. Verifikasi APK local dengan dua akun sintetis, 22 dompet dan mode pesawat. Tambahkan skeleton, pemulihan sesi kedaluwarsa dan penyesuaian logo splash Android 12+.

- B02-R. Perbaiki APK local dengan layar pemulihan konfigurasi, splash resmi, bootstrap/gate sesi, onboarding wallet dan pagination bertahap.
- B00-005 menambahkan snapshot dokumentasi yang dapat dibaca dari clone, indeks sumber SHA-256, keputusan PO, status pekerjaan, serta panduan Git dan kepemilikan API.
- B00-004 menginisialisasi Flutter Android, empat flavor, layar fondasi, dan smoke test. APK debug local berhasil dibangun.

## B10 · Android
Build lokal dan signing opt-in melalui bin/apk, verifikasi sertifikat dan manifest. Lihat docs/development/B10-ANDROID.md.
