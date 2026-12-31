# B07-R · Penyelarasan visual mobile

**31 Desember 2026 · #38 · PARTIAL**. Acuan komposisi adalah [46 layar HTML](../design/visual/CAKAR-Mobile-Design-Preview-v1.0.html) dengan SHA-256 `4952426ddd42daefe49f5501f779c2b7d83cac74efc86e9ed154a59caa8a2bd8`, identik dengan berkas 02-Brand-and-Visual paket master. [Kontrak layar](../design/screen-contracts.json), [token](../design/design-tokens.json), [ikon](../design/icon-registry.json) dan [CR-001/002](../design/CR-001-002-Visual-Delta.md) mengatur detail. Semua layar referensi dirender untuk perbandingan. Bukti Android di bawah hanya untuk sampel yang dibuka.

| Layar | Implementasi yang ditinjau | Batas verifikasi |
|---|---|---|
| M-00–08 | Identitas, bootstrap, status akses dan kunci perangkat. Hierarki judul, logo dan kontrol masuk. | M-03 diperiksa di APK. Varian akun, pemeliharaan, update dan PIN terkunci perlu perbandingan tersendiri. |
| M-10–11 | Sapaan dari profil, akses pengumuman, periode, saldo, estimasi dan pintasan. Nama kosong memakai judul ringkasan. | Beranda dan halaman pengumuman kosong diperiksa. |
| M-20–25, M-30 | Riwayat per tanggal, ringkasan server, detail, dua jenis transaksi, nominal, kategori, dompet, tanggal dan opsi tambahan. Tujuh aksi di panel Catat. | Penambahan dari riwayat dipindah ke header agar tidak menutup baris. Pemilih kategori dan dompet dibuka tanpa menyimpan. Bukti privat tetap memerlukan cakupan visual per state. |
| M-40–44 | Total termasuk arsip, kartu adaptif, aksi transfer melalui pemilih dompet aktif dan pemeriksaan akses yang sama, detail, nominal dan penyesuaian. | Daftar dan detail dilihat di Android. Periksa dialog edit, konflik dan kuota di semua ukuran. |
| M-50–53 | Pilihan utang/piutang, pasangan total, aksi utama di bawah daftar, detail dan nominal pembayaran. | Layar daftar kosong diperiksa. Skenario berisi data dan konfirmasi perlu pembandingan lanjutan. |
| M-60–66 | Checklist, status dan progres, pembayaran dan jadwal. Progres bulanan hanya untuk daftar lengkap. Posisi cicilan berasal dari periode yang cocok pada halaman, jumlah lunas dari server. | Checklist dan detail cicilan dengan pembayaran parsial diperiksa. Widget membedakan periode 2/6 dari lunas 1/6. M-61 → M-65 → M-66 diperiksa dalam mode gelap sampai formulir, tanpa mengirim pembayaran. |
| M-70–73 | Periode terpilih, saldo kini dan kewajiban. Grafik berpasangan pada tren ketika ada beberapa bulan dan nilai nonnol. Grafik disembunyikan saat saldo disamarkan. | Ringkasan dan grafik tren diperiksa. Rincian tren dimuat saat dibuka untuk mempertahankan lazy loading. HTML meletakkan pratinjau tren di ringkasan. |
| M-80–86, M-90 | Menu dengan ikon berlabel, pintasan PIN ke pengaturan yang sama, katalog, profil, tampilan, pengingat, hapus akun dan kondisi sistem. | Menu, katalog, pengaturan, pengingat dan formulir PIN diperiksa. Tidak menghapus akun untuk pembandingan visual. |

## Verifikasi lokal

- Flutter analyze tanpa temuan. Regresi awal 109 tes lulus. Setelah perbaikan visual, 55 tes terkait lulus, lalu 29 tes laporan/tagihan lulus. Pada penyesuaian terakhir 25 dari 26 tes transaksi, pinjaman dan dompet lulus pada putaran pertama. Tes transaksi pertama diperbaiki untuk menggulir ke tombol Simpan lalu lulus saat dijalankan kembali. Kelompok tes beririsan.
- Periksa ulang dengan `flutter analyze --no-pub` dan `flutter test --no-pub`. Build UAT memakai `flutter build apk --debug --flavor local --no-pub --dart-define-from-file=config/local.emulator.json --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true`. Gunakan Auth Emulator, API UAT dan akun sintetis khusus di cakar_test.
- AVD API 37 read-only. Ukuran logis 320 × 640 dan 390 × 844. Login, beranda, navigasi dan modul di atas diperiksa bertahap. Bukti lintas iterasi tidak menjamin semua layar cocok pada APK terakhir.
- Tetap buka MQA-04 untuk perbandingan visual semua state, terang/gelap, ID/EN, pembesaran teks dan TalkBack. Status penerimaan akhir tetap menunggu bukti.

## Pemeriksaan lanjutan pada APK lokal

- M-65 sebelumnya hanya menampilkan Pelunasan dini bila halaman dibuka dari Kelola Jadwal. Rute dari detail tagihan sekarang membaca satu jadwal melalui kontrak getBillTemplate saat diperlukan. Respons harus cocok dengan ID, jenis, jumlah periode dan revisi. Jadwal yang sudah berakhir atau lunas tidak mendapat aksi ini. Alokasi dan validasi tetap di alur pelunasan yang sudah ada.
- `flutter test --no-pub test/bills_test.dart` lulus 19 tes termasuk navigasi, revisi basi dan jadwal berakhir. `flutter analyze --no-pub` bersih. Pemeriksaan format 36 berkas Dart lulus.
- APK local debug berukuran 206150342 byte, SHA-256 `c73624de689ad6ba36760213af8d17eb524ba3dab411aada144f37d0a3409941`. Tanda tangan debug diverifikasi. Hash paket terpasang cocok. AVD API 37 memulihkan sesi sintetis setelah pembaruan. Fokus aplikasi diperiksa sebelum mengambil gambar beranda, tagihan, detail, daftar cicilan, formulir pelunasan, menu Lainnya, pengaturan, pengingat dan PIN. Tidak ada pembayaran dikirim.
- Bukti lokal terpisah dari Git. `ui-preview-20261231/light.jpg` berasal dari iterasi sebelum perbaikan navigasi M-65. `ui-preview-20261231/instalment.jpg` dan `ui-preview-20261231/settings.jpg` berasal dari APK di atas. Gambar yang memuat launcher Android dikecualikan.
