# B07-R · Inventaris UI mobile

Audit 46 layar mobile dari screen contracts v1.1. Mobile Design Preview menjadi acuan komposisi. Token, component contracts, IA, CR-001/002 dan Addendum v1.1 menentukan perilaku, aksesibilitas dan state.

| Screen ID | Implementasi yang diperiksa | Hasil audit dan status |
|---|---|---|
| M-00–M-08, M-90 | Identity, bootstrap, device lock dan native launch | Alur dan gerbang tersedia. Wordmark asli kini digunakan pada layar identitas. Hierarki splash native dan onboarding perlu perbandingan visual. |
| M-10, M-11, M-30, M-80 | Home shell, dashboard, pengumuman | Periode, kartu graphite, privacy toggle, arus kas, estimasi, shortcut dan Catat disusun ulang. Empat tab menyimpan state saat berpindah. Pratinjau dompet dan tagihan memakai data halaman pertama melalui provider yang sudah ada. Ketuk baris untuk membuka detail. |
| M-20–M-25, M-81 | Riwayat, pencatatan, katalog, editor foto | Foto opsional menampilkan kartu dengan thumbnail, preview yang bisa diperbesar, penggantian dan penghapusan. Draft transaksi tetap bisa disimpan tanpa foto, dan kegagalan unggah dapat dicoba ulang secara terpisah. Review visual editor dan detail kartu pada Android masih terbuka. |
| M-40–M-44 | Wallet screen dan dialog mutasi | Pembuatan, arsip, riwayat, transfer dan adjustment memakai alur yang ada. Total dan saldo per dompet memiliki hierarki terpisah. Form dan keadaan kosong memakai komponen bersama. |
| M-50–M-53 | Daftar dan detail utang/piutang, form dan pembayaran | Tab/filter status, detail serta mutasi tersedia. Tipografi nominal, badge status eksplisit dan empty state diterapkan. Ringkasan pokok tersisa menggunakan angka server yang sama dengan dashboard. |
| M-60–M-66 | Checklist, jadwal, detail, pembayaran dan pelunasan dini | Tipografi nominal dan empty state diterapkan. Review visual progres, grup periode dan alokasi masih terbuka. |
| M-70–M-73 | Laporan | M-70 memisahkan ringkasan periode dari saldo aktual dan estimasi bulan berjalan. Grafik kategori dan tren memiliki label angka, warna semantik dan drilldown atau rincian. Rekonsiliasi tetap memakai angka dari API. |
| M-82–M-86 | Profil, pengaturan, pengingat, PIN, penghapusan | Tema input, dialog dan tipografi bersama diterapkan. Pengingat jatuh tempo, harian dan privasi memiliki kartu tersendiri. Audit visual dan fokus perangkat masih terbuka. |

Flutter analyze bersih. Regresi widget pada batch UI lulus 25 tes. Empat tes utang/piutang terakhir lulus setelah ringkasan pokok ditambahkan. APK debug lokal dibangun dari source terbaru dengan minSdk 26 dan targetSdk 36. Gate visual B07-R masih terbuka. APK ini belum diluncurkan pada emulator dalam batch B07-R.

Kartu foto bukti [B07-R-001](https://github.com/ingGhost/cakar-mobile/issues/31) lulus Flutter analyze dan enam tes transaksi. Regresi mencakup preview, ganti/hapus draf, retry unggah tanpa transaksi ganda, serta revisi yang sama setelah refresh autentikasi. Bukti visual Android akan diambil bersama batch B07-R.

Review mutasi [B07-R-002](https://github.com/ingGhost/cakar-mobile/issues/39) memakai kartu konfirmasi terpisah dari input. Ringkasan transfer memisahkan dompet, nominal dan biaya. Penyesuaian memakai nilai dari server. Flutter analyze dan dua tes widget mutasi lulus, termasuk verifikasi token konfirmasi dan idempotensi. Verifikasi visual Android masih terbuka.

Review tagihan [B07-R-003](https://github.com/ingGhost/cakar-mobile/issues/40) merangkum wallet, tanggal efektif, nominal aktual, pembayaran, biaya, dan dampak tautan atau reversal. Pelunasan memisahkan alokasi per periode dari total debit. Flutter analyze dan sembilan tes tagihan lulus, termasuk alokasi besar, input yang belum lengkap, dan pengiriman payload pembayaran setelah konfirmasi. Bukti visual Android masih terbuka.
