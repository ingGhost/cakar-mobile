# B07-R · Penyelarasan visual mobile

**31 Desember 2026 · #38 · PARTIAL**. Acuan komposisi adalah [46 layar HTML](../design/visual/CAKAR-Mobile-Design-Preview-v1.0.html) dengan SHA-256 `4952426ddd42daefe49f5501f779c2b7d83cac74efc86e9ed154a59caa8a2bd8`, identik dengan berkas 02-Brand-and-Visual paket master. [Kontrak layar](../design/screen-contracts.json), [token](../design/design-tokens.json), [ikon](../design/icon-registry.json) dan [CR-001/002](../design/CR-001-002-Visual-Delta.md) mengatur detail. Semua layar referensi dirender untuk perbandingan. Bukti Android di bawah hanya untuk sampel yang dibuka.

| Layar | Implementasi yang ditinjau | Batas verifikasi |
|---|---|---|
| M-00–08 | Identitas, bootstrap, status akses dan kunci perangkat. Hierarki judul, logo dan kontrol masuk. | M-00–08 dirender pada dua tema. Update wajib di perangkat menunggu kanal distribusi terverifikasi. |
| M-10–11 | Sapaan dari profil, akses pengumuman, periode, saldo, estimasi dan pintasan. Nama kosong memakai judul ringkasan. | Beranda dan halaman pengumuman kosong diperiksa. |
| M-20–25, M-30 | Riwayat per tanggal, ringkasan server, detail, dua jenis transaksi, nominal, kategori, dompet, tanggal dan opsi tambahan. Tujuh aksi di panel Catat. | Penambahan dari riwayat dipindah ke header agar tidak menutup baris. Pemilih kategori, dompet dan tempat dibuka tanpa menyimpan. Bukti privat tetap memerlukan cakupan visual per state. |
| M-40–44 | Total termasuk arsip, kartu adaptif, aksi transfer melalui pemilih dompet aktif dan pemeriksaan akses yang sama, detail, nominal dan penyesuaian. | Daftar, detail, pembuatan, transfer dan penyesuaian dilihat di Android tanpa menyimpan. Bukti di `ui-preview-20261231/wallet-forms.jpg`. Dialog edit, konflik dan kuota masih perlu cakupan visual. |
| M-50–53 | Pilihan utang/piutang, pasangan total, aksi utama di bawah daftar, detail dan nominal pembayaran. | Daftar kosong dan formulir pinjaman diperiksa. Bukti M-25, M-50 dan M-52 di `ui-preview-20261231/place-loans.jpg`. M-51 dan M-53 dirender dengan piutang parsial sintetis. Render tidak mengirim pembayaran. |
| M-60–66 | Checklist, status dan progres, pembayaran dan jadwal. Progres bulanan hanya untuk daftar lengkap. Posisi cicilan berasal dari periode yang cocok pada halaman, jumlah lunas dari server. | Checklist dan detail cicilan dengan pembayaran parsial diperiksa. Widget membedakan periode 2/6 dari lunas 1/6. M-61 → M-65 → M-66 diperiksa dalam mode gelap sampai formulir. M-62, M-63 dan M-64 juga dibuka dalam mode terang tanpa mengirim pembayaran atau menyimpan perubahan. |
| M-70–73 | Periode terpilih, saldo kini dan kewajiban. Grafik berpasangan pada tren ketika ada beberapa bulan dan nilai nonnol. Grafik disembunyikan saat saldo disamarkan. | Ringkasan dan grafik tren diperiksa. M-70 memuat pratinjau maksimal tiga bulan terbaru saat area grafik terlihat. M-72 tetap menampilkan seluruh rentang yang dikembalikan server. |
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

## M-70 → M-72 · pratinjau tren

- Tampilan M-70 mengambil maksimal tiga bulan terakhir dari laporan server. Tidak ada nominal contoh atau penambahan endpoint. Saat saldo disembunyikan, ringkasan tidak meminta tren dan tidak menampilkan grafik maupun nilai semantiknya.
- Regresi khusus laporan lulus 14 tes melalui `flutter test --no-pub test/reports_test.dart`. Cakupan mencakup penyamaran, pemilihan tiga dari empat bulan, posisi batang, permintaan saat komponen terlihat, pemakaian data yang sama saat membuka tren dan posisi gulir awal. Flutter analyze bersih.
- Pada AVD API 37, gulir M-70 sampai grafik terlihat, lalu buka tren. Percobaan awal menunjukkan grafik merapat ke sisi kanan dan M-72 mewarisi posisi gulir. Setelah perbaikan, ketiga bulan tersebar sepanjang kartu dan M-72 terbuka dari atas. M-71 dan M-73 juga dibuka pada iterasi awal.
- APK debug lokal SHA-256 `56589bf415c4e9925475a698a4e1287475e48ac47b039f09a4550561dc964593` cocok dengan APK terpasang. Bukti lokal di `ui-preview-20261231/reports.jpg`. Bukti M-62–64 pada iterasi sebelumnya di `ui-preview-20261231/bill-forms.jpg`.

## Akses, dompet pertama dan preferensi · #50, #52, #54

- M-00–08, M-51, M-53, M-82, M-83, M-86 dan M-90 menghasilkan 30 render Flutter pada ukuran logis 390 × 844. Kedua tema menggunakan font dari paket aplikasi. Gambar berasal dari widget asli dan repositori sintetis. Bukti ini tidak menguji distribusi APK, pengiriman email, penghapusan akun ataupun posting ledger.
- Onboarding memeriksa akses sebelum membuka editor pembuatan dompet. Simpan memakai jalur yang sama dengan M-42. Saat kuota habis pengguna tetap bisa melewati langkah ini. Tombol hapus digit di M-08 tidak membuka isi privat. Dialog M-86 memerlukan pengakuan dampak.
- Jalankan `flutter analyze --no-pub` dan `flutter test --no-pub --concurrency=3 --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true --dart-define=CAKAR_VISUAL_EVIDENCE=true -r expanded`. Hasil lokal bersih dan 140 tes lulus. Gambar tersimpan di `build/visual-evidence/`, di luar Git. Nama berkas mengikuti ID dan tema.
- M-02 tetap mengunci akses saat build tidak memenuhi ambang. Tombol unduh hanya muncul bila kebijakan server menyertakan URL HTTPS valid. Kanal pembaruan nyata masih DEFERRED.

## Rincian M-51, M-53 dan M-82 · #52, #54

Rincian memakai pasangan label dan nilai yang dapat membungkus ke baris berikutnya. Histori muncul sebelum aksi penerimaan atau pembayaran. Estimasi sisa pokok hanya untuk pratinjau, berdasarkan sisa server ditambah pokok yang digantikan saat koreksi, dikurangi pokok baru. Bunga tidak mengurangi pokok. Tidak ditampilkan ketika nominal disembunyikan atau input di luar batas. Hasil tersimpan tetap berdasarkan respons API.

Analyzer bersih dan 34 tes terkait lulus dengan kedua flag render di atas untuk `test/debts_test.dart test/account_profile_test.dart test/mobile_surfaces_test.dart`. Regresi membedakan baris pembayaran dari total terbayar yang nominalnya sama.

## Smoke APK #108

Pada API 37, SHA-256 APK terpasang cocok dengan build lokal development 9a18e46. Login sintetis dengan Auth Emulator dan backend uji, pengalihan tema, restart proses, pemulihan sesi dan tema, serta pengumuman kosong berhasil. Pada akun baru, M-07 membuat dompet tunai bersaldo nol. M-41 memperlihatkan nama yang sesuai dan riwayat kosong. Tidak menggunakan Firebase nyata. Percobaan pertama gagal karena koordinat input pada AVD, kemudian berhasil memakai node aksesibilitas.
