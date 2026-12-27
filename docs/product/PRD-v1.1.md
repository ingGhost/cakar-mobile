# Product Requirements Document (PRD) v1.1

**CAKAR — Catat Keuangan Harian | Mobile App & Super Admin Panel**

**Tanggal:** 26 Desember 2026  
**Status:** Product discovery dan ADR disetujui; baseline handoff untuk review paket sebelum development  
**Product Owner:** Sholamul Arib  
**Nama produk:** CAKAR  
**Versi:** 1.1  
**Klasifikasi:** Internal product development

## 1. Executive summary

Produk ini membantu individu mencatat pemasukan dan pengeluaran, mengetahui posisi uang di setiap rekening atau dompet, mengelola utang dan piutang, serta memastikan kewajiban bulanan dan cicilan terbayar. Semua fungsi terintegrasi agar pengguna tidak perlu melakukan pencatatan ganda.

Produk dikembangkan dengan strategi **Personal First, Commercial Later**. Product Owner menjadi pengguna pertama setelah seluruh MVP selesai dan lulus pengujian. Rilis publik hanya dilakukan setelah evaluasi penggunaan pribadi dan persetujuan Product Owner. Seluruh fitur MVP gratis; fondasi freemium disiapkan sejak awal tanpa mengimplementasikan pembayaran atau subscription.

Sistem terdiri dari aplikasi mobile Flutter (Android terlebih dahulu) dan Laravel yang menyediakan REST API serta Web Super Admin Panel. Firebase Authentication menangani identitas pengguna mobile; PostgreSQL menjadi sumber kebenaran data keuangan.

Dokumen ini mendefinisikan ruang lingkup, perilaku produk, business rules, user stories dan acceptance criteria. Pilihan implementasi yang belum disepakati secara eksplisit ditandai sebagai usulan atau keputusan terbuka; detail kode, ERD, API contract dan deployment akan dirinci dalam TDD.

## 2. Problem statement dan product goals

**Masalah:** Pencatatan keuangan tersebar, input harian membutuhkan usaha, saldo aktual sulit direkonsiliasi, dan tagihan atau cicilan mudah terlewat. Pengguna yang meminjamkan atau meminjam uang juga perlu memisahkan saldo kas dari pendapatan dan pengeluaran konsumsi.

**Tujuan produk:**

- Mencatat transaksi harian secara cepat dan mudah, termasuk transaksi yang berulang di tempat dan kategori serupa.
- Mengetahui saldo per wallet dan total saldo yang benar.
- Melihat posisi utang, piutang, kewajiban bulanan dan estimasi dana tersedia.
- Mengurangi pencatatan ganda melalui integrasi transaksi, wallet, pinjaman dan tagihan.
- Melindungi data antar pengguna, dengan kontrol administratif penuh oleh Super Admin.
- Menyiapkan pengembangan sharing keluarga, fitur premium dan rilis lintas platform tanpa perombakan fondasi.

**Bukan tujuan MVP:** Menjadi bank, menyalurkan pinjaman, melakukan pembayaran dari aplikasi, mengakses rekening bank secara langsung atau memberikan nasihat investasi otomatis. Aplikasi mencatat aktivitas yang terjadi di luar sistem.

## 3. Pengguna dan hak akses

| Persona | Kebutuhan | Cakupan |
|---|---|---|
| Pengguna individu | Pencatatan cepat dan kendali saldo, kewajiban serta laporan pribadi | MVP |
| Super Admin | Mengelola dan memantau seluruh sistem, pengguna dan data, memperbaiki data serta konfigurasi | MVP |
| Anggota keluarga / penerima sharing | Melihat aktivitas keuangan yang dipilih oleh pemilik data berdasarkan bulan dan tahun | Future |
| Pengguna Premium | Mengakses fitur tambahan sesuai entitlement | Future |

Pengguna mobile wajib masuk akun dan hanya dapat membaca atau mengelola data miliknya pada MVP. Super Admin memiliki akses administratif global tanpa pembatasan fitur, pengguna, periode atau paket; akses ini hanya tersedia melalui autentikasi admin terpisah. Pengguna mobile tidak dapat menaikkan hak aksesnya sendiri. Akses penuh Super Admin tidak berarti melewati validasi domain, integritas data atau pencatatan audit.

Untuk sharing di masa depan, pemilik data memilih penerima atau grup keluarga dan bulan/tahun mana yang dapat dilihat. Default yang diusulkan: view-only, akses dapat dicabut, periode yang tidak dibagikan tetap privat. Sharing bukan fitur aktif dalam MVP.

## 4. Scope dan prioritas

| Epic | Deliverable MVP |
|---|---|
| E01 Identity | Registrasi, login, verifikasi email, lupa password, sesi, logout, penghapusan akun |
| E02 Wallet | Multiple wallet, saldo awal, transfer, penyesuaian, riwayat, arsip |
| E03 Transaction | Pemasukan, pengeluaran, kategori default/custom, merchant, riwayat, pencarian/filter |
| E04 Debt & Receivable | Utang dan piutang baru/lama, cicilan sebagian, pelunasan, jatuh tempo, riwayat |
| E05 Bills | Tagihan satu kali/berulang, cicilan terbatas, nominal dinamis, checklist terintegrasi |
| E06 Reports | Dashboard, ringkasan, grafik kategori dan tren, filter kalender |
| E07 Reminder | Local reminder jatuh tempo dan pencatatan harian, pengaturan, privasi |
| E08 Experience & Security | Quick Action, smart suggestions, onboarding, tema, bahasa, sembunyikan saldo, PIN |
| E09 Administration | Super Admin Panel, data global, remote config, maintenance, versi, pengumuman, audit |
| E10 Platform & Entitlement | REST API, PostgreSQL, Firebase Auth, modular monolith, feature flags dan entitlement |

Seluruh epic merupakan bagian dari Complete MVP Release. Urutan implementasi di bagian 14 bukan pembagian rilis kepada pengguna. Semua fitur di luar scope MVP ditandai Future pada bagian 15.

## 5. Definisi dan prinsip keuangan

| Istilah | Definisi |
|---|---|
| Wallet | Representasi tempat penyimpanan dana aktual; bukan rekening yang terhubung ke bank |
| Saldo wallet | Posisi kas pada wallet, termasuk saldo awal dan seluruh mutasi yang sah |
| Income / expense | Pendapatan / pengeluaran yang diklasifikasikan untuk pelaporan keuangan |
| Transfer | Mutasi dari wallet asal ke wallet tujuan; bukan income/expense |
| Adjustment | Selisih koreksi antara saldo tercatat dan aktual; bukan income/expense biasa |
| Utang / piutang | Kewajiban pokok yang harus dibayar / hak tagih kepada pihak lain |
| Bill occurrence | Satu kejadian tagihan pada satu periode kalender |
| Installment | Kewajiban dengan rangkaian periode pembayaran berjumlah terbatas |
| Feature entitlement | Hak akses fitur berdasarkan paket/override yang ditetapkan backend |

### 5.1 Aturan lintas modul (BR)

- **BR-01 — Ledger:** saldo = saldo awal + seluruh mutasi masuk − seluruh mutasi keluar, termasuk koreksi. Transaksi historis dihitung berdasarkan tanggal efektifnya, bukan tanggal input. Nilai rupiah disimpan sebagai bilangan bulat/tipe desimal eksak, tidak floating point.
- **BR-02 — Klasifikasi:** saldo awal, transfer internal, pokok utang/piutang dan adjustment tidak dihitung sebagai income/expense biasa. Biaya admin transfer, bunga atau biaya pinjaman yang memang dikeluarkan dicatat sebagai expense terpisah. Bunga yang benar-benar diterima dicatat sebagai income terpisah. Tidak ada perhitungan bunga otomatis pada MVP.
- **BR-03 — Sinkronisasi:** satu tindakan bisnis menghasilkan mutasi yang saling terkait dalam satu operasi atomik. Gagal sebagian harus rollback. Backend mencegah duplikasi akibat tap ganda, retry dan perubahan paralel (idempotency dan kontrol konkurensi).
- **BR-04 — Perubahan:** edit, pembatalan atau penghapusan transaksi memperbarui saldo, laporan dan objek sumber terkait. Sistem tidak mengizinkan penghapusan mutasi terkait secara terpisah yang merusak konsistensi; gunakan alur koreksi sumber. Jejak perubahan tetap tersedia bagi audit.
- **BR-05 — Periode:** laporan berdasarkan bulan kalender dan zona waktu pengguna (default Asia/Jakarta). Transaksi pada tanggal terakhir masuk bulan yang benar. Periode yang lalu tidak berubah kecuali ada transaksi/koreksi historis sah.
- **BR-06 — Integritas:** saldo, status pelunasan dan ringkasan dihitung dari data otoritatif, bukan nilai yang dapat diedit langsung oleh client. Perhitungan harus dapat direkonsiliasi.
- **BR-07 — Status:** unpaid/partial/paid/overdue dihitung dari jumlah yang benar-benar dibayar dan tanggal jatuh tempo; lewat waktu bukan tanda lunas.
- **BR-08 — Penyimpanan historis:** kategori dan wallet yang sudah dipakai diarsipkan alih-alih menghapus riwayat; bill, cicilan dan pinjaman yang selesai tidak hilang dari sejarah.
- **BR-09 — Satu sumber pembayaran:** satu pembayaran tidak boleh sekaligus menghasilkan dua mutasi atau dua expense. Tagihan cicilan yang terkait utang memutakhirkan sisa utang dan tagihan yang sama.
- **BR-10 — Hak akses:** backend memvalidasi autentikasi, kepemilikan atau peran admin, entitlement, feature flag dan status sistem pada operasi yang relevan. UI bukan satu-satunya pengaman.

## 6. Functional requirements — Mobile

Setiap requirement berprioritas MVP kecuali dinyatakan lain. ID digunakan dalam backlog, acceptance test dan TDD. Format: kebutuhan, kemudian acceptance criteria (AC).

### 6.1 Authentication dan onboarding (AUTH)

- **AUTH-01 — Registrasi dan login.** Email/password melalui Firebase Authentication; pengguna dapat registrasi, verifikasi email, login, lupa password, logout. Tidak tersedia guest mode. AC: email tidak valid/duplikat atau kredensial salah menghasilkan pesan aman; akun belum terverifikasi diarahkan ke verifikasi; akun valid dapat masuk.
- **AUTH-02 — Sesi dan profil.** Pertahankan sesi login, sinkronisasi data antar perangkat untuk akun yang sama, tampilkan pengaturan akun. AC: buka ulang aplikasi pada sesi valid tidak memerlukan login ulang; logout atau token invalid memblokir operasi privat; perangkat lain melihat data server yang sama setelah refresh.
- **AUTH-03 — Penutupan akun.** Pengguna dapat meminta penghapusan akun dan data pribadi melalui konfirmasi dan autentikasi ulang. AC: akun yang dihapus tidak dapat mengakses data; proses menghapus/menonaktifkan identitas dan data terkait sesuai ADR-013 (target purge live 7 hari, backup 30 hari); kegagalan sebagian dapat ditangani tanpa data yatim.
- **AUTH-04 — Onboarding.** Setelah registrasi, perkenalkan wallet dan transaksi, sediakan pembuatan wallet awal dan kategori bawaan. AC: pengguna baru dapat masuk dashboard, membuat wallet dan mencatat transaksi tanpa konfigurasi tambahan; pengguna lama tidak dipaksa onboarding ulang.

### 6.2 Wallet management (WAL)

- **WAL-01 — Wallet CRUD.** Buat dan ubah nama, tipe (tunai, bank, e-wallet, lainnya), saldo awal dan tanggal efektif saldo awal. AC: dua wallet memiliki saldo independen; saldo awal tidak menambah income; wallet dengan histori dapat diarsipkan dan tetap terlihat di riwayat.
- **WAL-02 — Informasi saldo.** Tampilkan saldo aktual per wallet, total seluruh wallet dan riwayat terkait; wallet arsip dengan saldo tersisa tetap diperhitungkan agar total dana tidak hilang. AC: total sesuai jumlah seluruh wallet milik pengguna dan histori menampilkan mutasi yang tepat.
- **WAL-03 — Transfer.** Pilih asal, tujuan, nominal, tanggal, biaya admin opsional dan catatan. AC: transfer Rp500.000 dari bank ke tunai menghasilkan debit dan kredit Rp500.000; total saldo tidak berubah, kecuali biaya admin; asal dan tujuan harus berbeda; pembatalan mengembalikan mutasi yang relevan.
- **WAL-04 — Penyesuaian saldo.** Masukkan saldo aktual, tanggal dan alasan/catatan koreksi. Sistem menghitung selisih. AC: saldo tercatat Rp100.000 dikoreksi ke Rp90.000 menghasilkan adjustment −Rp10.000; income/expense tidak berubah; histori koreksi dapat ditelusuri.
- **WAL-05 — Pengarsipan.** Wallet arsip tidak ditawarkan untuk transaksi baru; riwayat dipertahankan. AC: transaksi lama tetap dapat ditelusuri; pengarsipan tidak menghapus mutasi atau dana. Tampilkan konfirmasi apabila saldo belum nol dan izinkan aktivasi kembali.

### 6.3 Income & expense management (TRX)

- **TRX-01 — Buat transaksi.** Field wajib: jenis income/expense, nominal positif, wallet, kategori, tanggal (default hari ini). Field opsional: merchant/tempat dan catatan. AC: input valid tersimpan sekali, saldo berubah sesuai jenis dan data muncul pada riwayat serta laporan; field opsional boleh kosong; nominal nol/invalid ditolak.
- **TRX-02 — Edit/hapus.** Transaksi manual dapat diubah atau dihapus dengan konfirmasi bila diperlukan. AC: pengeluaran Rp50.000 diubah menjadi Rp70.000 mengurangi saldo tambahan Rp20.000, bukan Rp70.000 lagi; penghapusan mengembalikan dampak transaksi. Untuk mutasi terhubung, arahkan ke alur koreksi sumbernya.
- **TRX-03 — Riwayat.** Daftar harian/bulanan, detail transaksi, pencarian catatan/merchant dan filter periode, wallet, kategori serta tipe. AC: pencarian dan filter dapat digabung, hasil sesuai kriteria, total terfilter jelas; kondisi kosong dan error memiliki feedback.
- **TRX-04 — Kategori.** Kategori default tersedia terpisah untuk income dan expense; pengguna dapat membuat, mengedit dan mengarsipkan kategori. AC: kategori arsip tidak muncul untuk transaksi baru, tetapi histori dan laporan tetap tersedia; kategori income tidak dapat dipilih untuk expense.
- **TRX-05 — Merchant.** Nama tempat bebas, opsional (contoh Warung Madura, Indomaret, Alfamart); tampilkan saran berdasarkan riwayat pribadi. AC: pengguna dapat memilih saran, mengetik nama baru atau melewati field; tempat tidak memerlukan GPS/Maps; data pengguna lain tidak pernah menjadi saran.
- **TRX-06 — Foto bukti.** MVP: satu foto opsional per transaksi manual income/expense, kamera/galeri, preview, ganti/hapus. AC: transaksi tanpa foto tetap tersimpan; gagal upload tidak menggagalkan pencatatan, tampilkan retry; JPEG/PNG maks 10 MB, private R2 remote/local private storage; authorization per pemilik, admin audited. OCR Future.

### 6.4 Debt & receivable (DEB)

- **DEB-01 — Pencatatan.** Pilih utang/piutang, nama pihak, nominal pokok, tanggal, jenis pinjaman baru atau yang sudah ada; wallet wajib untuk pinjaman baru; jatuh tempo dan catatan opsional. AC: piutang baru Rp1.000.000 mengurangi saldo Rp1.000.000 dan menambah piutang; utang baru menambah saldo dan kewajiban; pinjaman lama hanya mencatat sisa pokok tanpa mutasi saldo awal.
- **DEB-02 — Cicilan dan pelunasan.** Pilih pinjaman, nominal pembayaran pokok, wallet dan tanggal; biaya/bunga dicatat terpisah bila ada. AC: penerimaan piutang Rp400.000 meningkatkan saldo Rp400.000 dan mengurangi sisa pokok; pembayaran utang melakukan kebalikannya; nominal melebihi sisa pokok ditolak/harus dipisahkan; lunas saat sisa nol.
- **DEB-03 — Detail dan histori.** Tampilkan sisa pokok, total pembayaran, jatuh tempo, status, catatan dan mutasi terkait. AC: status berubah sesuai pembayaran dan tenggat; riwayat tetap tersedia setelah lunas; dapat membedakan utang dan piutang.
- **DEB-04 — Koreksi.** Pengguna dapat memperbaiki metadata dan nominal melalui alur tervalidasi; koreksi pembayaran menyesuaikan status, saldo, sisa pokok dan tagihan terkait secara atomik. AC: pembatalan pembayaran Rp400.000 mengembalikan sisa pokok serta saldo yang benar; tidak ada sisa negatif.

### 6.5 Monthly bills dan installment (BIL)

- **BIL-01 — Pembuatan kewajiban.** Nama, kategori, jenis (recurring, installment, one-time), periode mulai, estimasi nominal, jatuh tempo opsional, wallet default opsional, catatan. Recurring dapat berakhir pada periode tertentu atau dinonaktifkan. AC: tagihan satu kali hanya muncul pada bulan yang ditentukan; recurring muncul tepat sekali per bulan yang memenuhi jadwal.
- **BIL-02 — Nominal dinamis.** Tagihan tetap atau dinamis; installment dapat memiliki nominal berbeda per periode, diisi semua di awal atau bertahap. AC: SPayLater Januari Rp150.000 dan Februari Rp120.000 tersimpan berbeda; perubahan bulan Februari tidak menimpa nilai aktual Januari.
- **BIL-03 — Checklist periode.** Tampilkan bulan/tahun, nama, nominal estimasi/aktual, jatuh tempo, status, total, sudah dibayar, belum dibayar. AC: setiap occurrence punya status dan riwayat sendiri; periode baru otomatis memiliki occurrence unpaid, bukan menyalin status paid dari bulan lalu.
- **BIL-04 — Integrated payment.** Saat centang bayar, konfirmasi jumlah aktual, tanggal dan wallet. Buat transaksi/mutasi terkait atau hubungkan transaksi yang sudah ada dan cocok. AC: bayar Wi-Fi Rp350.000 dari BCA mengurangi saldo tepat Rp350.000, menghasilkan expense Rp350.000 dan status paid; klik ulang/retry tidak menggandakan transaksi.
- **BIL-05 — Cicilan terbatas.** Tetapkan jumlah periode, progres periode ke-n/dari total dan jumlah periode lunas. AC: cicilan 2/6 ditampilkan sesuai periode; setelah 6/6 benar-benar lunas, jadwal tidak muncul pada bulan berikutnya dan histori tetap ada; jika satu periode tertunggak, status keseluruhan belum completed.
- **BIL-06 — Pelunasan dini.** Pengguna dapat menandai pelunasan lebih awal melalui pembayaran yang mengalokasikan kewajiban tersisa. AC: nilai pelunasan dikonfirmasi, semua periode yang ditutup memiliki jejak pembayaran, tidak ada jadwal baru setelah seluruh kewajiban benar-benar ditutup; periode masa depan yang nominalnya belum diketahui harus dikonfirmasi dahulu.
- **BIL-07 — Integrasi utang.** Cicilan dapat dikaitkan dengan utang yang sudah terdaftar. AC: pembayaran pokok Rp150.000 menurunkan saldo dan sisa utang serta status cicilan tanpa expense pokok atau mutasi ganda; biaya/bunga terpisah mengikuti BR-02. Cicilan yang tidak dikaitkan mengikuti klasifikasi tagihan sesuai jenis sumbernya.
- **BIL-08 — Koreksi dan pengelolaan jadwal.** Edit occurrence, ubah jadwal berikutnya, pause/akhiri recurring dan batalkan pembayaran. AC: pembatalan pembayaran buatan tagihan membalik mutasi; transaksi manual yang ditautkan tidak otomatis dihapus tanpa persetujuan koreksi eksplisit; riwayat paid tetap utuh ketika template dinonaktifkan.
- **BIL-09 — Tunggakan dan estimasi.** Tunggakan tetap dapat dibayar dari periode asal dan ditampilkan sebagai kewajiban belum lunas; nominal yang belum diketahui dibedakan dari nominal nol. AC: tanggal lewat tidak menghapus tagihan; ringkasan menunjukkan estimasi bila total belum pasti. Aturan: due day 29–31 pada bulan pendek disesuaikan ke hari terakhir bulan.

### 6.6 Dashboard dan financial reports (REP)

- **REP-01 — Dashboard.** Tampilkan total saldo wallet saat ini, income/expense bulan terpilih, ringkasan utang/piutang, kewajiban dan transaksi terakhir. AC: setiap kartu mengikuti definisi keuangan; saldo aktual diberi label waktu yang membedakannya dari data periode historis.
- **REP-02 — Estimasi saldo bebas.** Saldo aktual dikurangi kewajiban belum dibayar bulan berjalan (bukan seluruh utang jangka panjang). AC: saldo Rp7.500.000 dan tagihan tersisa Rp2.250.000 menghasilkan estimasi Rp5.250.000; nilai negatif tetap ditampilkan; estimasi diberi label dan tidak menyembunyikan tunggakan/nominal tidak diketahui. Pemilihan bulan lampau tidak mengubah arti saldo aktual.
- **REP-03 — Grafik kategori.** Tampilkan distribusi expense per kategori dan nominal/proporsi. AC: jumlah kategori sama dengan expense periode; transfer, adjustment dan pokok utang dikecualikan; grafik kosong tidak membagi dengan nol.
- **REP-04 — Tren dan filter.** Grafik income/expense lintas bulan, filter bulan dan tahun serta detail transaksi. AC: perubahan periode menyegarkan data yang relevan; tanggal 1 hingga akhir bulan digunakan, transfer antar-wallet tidak mendistorsi tren.
- **REP-05 — Rekonsiliasi.** Bedakan perubahan kas vs income/expense (karena transfer, saldo awal, pokok pinjaman dan adjustment). AC: dashboard dan daftar transaksi tidak menyiratkan income − expense selalu sama dengan perubahan saldo; rincian mutasi memungkinkan rekonsiliasi.

### 6.7 Notification & reminder (REM)

- **REM-01 — Jatuh tempo.** Local notification untuk tagihan/cicilan dan utang/piutang dengan jadwal H-3, H-1, hari H. AC: perubahan tenggat menjadwalkan ulang; pelunasan membatalkan reminder terkait; objek tanpa jatuh tempo tidak dijadwalkan.
- **REM-02 — Pencatatan harian.** Pengingat untuk mencatat transaksi pada jam pilihan. AC: jadwal dapat dinyalakan, diubah atau dimatikan secara independen.
- **REM-03 — Preferensi dan privasi.** Pengaturan tiap jenis notifikasi, waktu, pilihan sembunyikan nominal. AC: notifikasi yang dimatikan tidak muncul; ketika privasi aktif, nominal tidak ditampilkan; izin OS ditolak tidak membuat pencatatan gagal.
- **REM-04 — Reliabilitas.** Jadwal lokal diperbarui ketika data tersinkronisasi, user logout atau preferensi berubah. AC: jadwal akun sebelumnya dihapus saat logout; duplikasi jadwal dicegah. Pengiriman dapat dipengaruhi pengaturan OS dan sinkronisasi perangkat; push lintas perangkat real-time bukan janji MVP.

### 6.8 User experience dan app lock (UX)

- **UX-01 — Visual dan navigasi.** Clean/minimalist dengan halaman analitik data-driven; bottom navigation Home, Transaksi, tombol tambah, Tagihan, Lainnya. Wallet, laporan, utang/piutang, kategori, profil dan setting dapat diakses dari dashboard/menu. AC: fitur utama dapat ditemukan tanpa menu berlapis yang tidak perlu; halaman memiliki loading, empty, error dan retry state.
- **UX-02 — Quick Action.** Tombol tengah menyediakan pengeluaran, pemasukan, transfer, utang/piutang, tagihan baru. Untuk income/expense nominal mudah diinput, kategori dan wallet cepat dipilih, tanggal default hari ini; merchant/catatan berada di bagian opsional. AC: transaksi sederhana dapat disimpan tanpa mengisi field opsional; target input rutin kurang dari 10 detik (diukur pada validasi).
- **UX-03 — Smart suggestion.** Kategori populer tampil di atas, dipisah income dan expense; saran merchant personal; wallet terakhir dipakai menjadi default yang dapat diganti. AC: suggestion berubah mengikuti riwayat, kategori arsip tidak ditampilkan, pengguna baru mendapat default. Ranking: 3 kategori teratas dari frekuensi 30 hari, tie-break penggunaan terbaru; serupa untuk merchant.
- **UX-04 — Preferensi tampilan.** Light/dark/system theme, Bahasa Indonesia dan Inggris, format Rupiah IDR, sembunyikan nominal saldo. AC: preferensi bertahan setelah restart; tema dan bahasa diterapkan pada seluruh layar; saldo yang disembunyikan tidak tampil pada area ringkasan yang relevan; format angka konsisten.
- **UX-05 — Optional App Lock.** PIN 6 digit dengan opsi lock segera/setelah 1/5 menit, tersedia untuk pengguna yang memilih mengaktifkannya. AC: PIN salah tidak membuka data dan percobaan dibatasi; layar terkunci ketika interval terpenuhi; reset PIN membutuhkan autentikasi ulang; PIN tidak disimpan plaintext dan bukan pengganti login server. Fingerprint/Face ID Future.

## 7. Functional requirements — Super Admin Panel

Panel web Laravel merupakan bagian MVP dan diakses menggunakan akun admin tersendiri. Sesuai keputusan Product Owner, Super Admin memiliki akses penuh lintas pengguna: lihat, buat, ubah, koreksi, arsip, hapus, pulihkan bila tersedia, dan kelola seluruh entitas serta konfigurasi. Tidak diperlukan role admin berjenjang pada MVP. Semua operasi data keuangan menggunakan aturan domain yang sama dengan API mobile; tindakan destruktif memerlukan konfirmasi dan alasan, serta terekam audit.

- **ADM-01 — Admin authentication.** Login/logout admin terpisah dari akun mobile, sesi aman dan pembatasan percobaan login. AC: token mobile tidak dapat masuk panel admin; Super Admin dapat mengakses seluruh modul tanpa batasan paket atau kepemilikan pengguna.
- **ADM-02 — Dashboard global.** Total pengguna dan status akun, aktivitas transaksi, wallet, utang/piutang, tagihan/cicilan serta status aplikasi; filter waktu dan pengguna. AC: angka agregat dapat direkonsiliasi dengan data detail; definisi pengguna aktif (tercatat aktivitas login/keuangan dalam 30 hari) ditampilkan.
- **ADM-03 — User management.** Cari/filter pengguna, lihat profil, status identitas, status aplikasi dan paket; tambah/ubah data akun yang sah, suspend/aktifkan, hapus serta provisioning/reset sesuai integrasi Firebase. AC: suspend memblokir operasi finansial baru; pengaktifan kembali memulihkan akses yang sesuai; password pengguna tidak pernah dapat dibaca.
- **ADM-04 — Global financial management.** Akses detail semua wallet, transaksi, kategori, merchant, utang/piutang, pembayaran, recurring bill, occurrence dan installment. Super Admin dapat melakukan CRUD, transfer, adjustment, pembayaran, koreksi/pembatalan serta pengelolaan data pengguna. AC: perubahan admin memutakhirkan saldo/laporan/status pengguna seperti operasi mobile; pengguna terdampak terlihat jelas; mutasi terkait tidak dirusak oleh edit langsung.
- **ADM-05 — Remote app configuration.** Kelola konfigurasi global/platform, allow registration, pesan aplikasi, nilai default yang didukung client; publikasi perubahan tanpa APK baru untuk perilaku yang sudah diimplementasikan. AC: mobile membaca konfigurasi startup/refresh; penutupan registrasi juga ditegakkan backend; konfigurasi invalid tidak dipublikasikan.
- **ADM-06 — Maintenance mode.** Aktif/nonaktif, pesan dan periode opsional. AC: mobile menampilkan layar maintenance, backend menolak operasi terlarang saat aktif; admin dan endpoint bootstrap konfigurasi tetap tersedia untuk pemulihan; nonaktif mengembalikan layanan. Maintenance tidak menghilangkan data.
- **ADM-07 — App version management.** Atur minimum supported version, latest version, URL update dan pesan per platform. AC: versi di bawah minimum diblokir dan melihat instruksi update; versi di antara minimum dan latest mendapat optional update; versi valid tetap berjalan. Backend menegakkan minimum version pada operasi relevan.
- **ADM-08 — Feature flag management.** Aktif/nonaktif fitur yang sudah diimplementasikan secara global/platform. AC: fitur yang dimatikan tidak dapat dipakai melalui UI atau API; data historis tetap aman dan dapat diakses sesuai kebijakan fitur. Flag tidak menginstal fitur yang belum ada di APK.
- **ADM-09 — Plans & entitlements.** Kelola paket, feature key, enabled/disabled, kuota opsional, assignment pengguna dan override administratif. AC: semua fitur MVP diberikan ke Free saat peluncuran; perubahan mapping memengaruhi hak akses backend dan tampilan mobile; Super Admin dapat mengelola semuanya terlepas dari paket; tidak ada penagihan uang.
- **ADM-10 — Announcement.** Buat, edit, tampilkan/arsipkan pengumuman dengan pesan dan rentang aktif; targeting global/platform atau pengguna tertentu. AC: pengumuman aktif muncul di mobile, pengumuman kadaluarsa tidak tampil; admin dapat preview sebelum publikasi.
- **ADM-11 — Audit dan monitoring.** Riwayat tindakan admin yang mengakses/mengubah data sensitif atau mengubah konfigurasi: aktor, target user/objek, jenis tindakan, waktu, alasan untuk koreksi/destruktif, dan metadata before/after yang relevan. AC: pencarian audit tersedia; audit tidak dapat dimodifikasi/hapus melalui operasi CRUD normal, termasuk panel Super Admin; rahasia autentikasi tidak pernah ditulis ke audit. Log ini bukan pembatasan hak akses admin, melainkan kontrol akuntabilitas.
- **ADM-12 — Operational visibility.** Tampilkan kesehatan layanan, error/aktivitas yang diperlukan untuk diagnosis tanpa membocorkan token/password. AC: admin dapat melihat kegagalan operasi yang relevan dan menelusuri request ID; tidak menampilkan kredensial atau data sensitif yang tidak diperlukan untuk log.

## 8. User stories dan alur utama

| ID | Sebagai | Saya ingin | Supaya |
|---|---|---|---|
| US-01 | Pengguna | Login dan membuat wallet | Data pribadi aman dan saldo awal tersedia |
| US-02 | Pengguna | Mencatat rokok/popok dengan Quick Action | Pencatatan harian cepat |
| US-03 | Pengguna | Memilih kategori/merchant yang sering dipakai | Tidak perlu mengetik ulang |
| US-04 | Pengguna | Transfer tunai/bank serta koreksi saldo | Posisi uang per wallet akurat |
| US-05 | Pengguna | Mencatat piutang lama dan baru serta cicilan | Mengetahui sisa hak tagih |
| US-06 | Pengguna | Centang pembayaran Wi-Fi dari wallet | Checklist dan transaksi tercatat satu kali |
| US-07 | Pengguna | Mengelola SPayLater 6 periode berbeda nominal | Jadwal selesai otomatis setelah seluruh kewajiban lunas |
| US-08 | Pengguna | Filter laporan bulanan dan lihat sisa kewajiban | Memahami posisi keuangan |
| US-09 | Pengguna | Atur reminder dan PIN opsional | Tidak lupa dan menjaga privasi di perangkat |
| US-10 | Super Admin | Memantau dan memperbaiki data semua pengguna | Menangani operasional dan troubleshooting |
| US-11 | Super Admin | Mengatur maintenance, versi, announcement, registrasi | Mengendalikan perilaku aplikasi |
| US-12 | Super Admin | Mengatur entitlement fitur | Fondasi monetisasi siap tanpa hardcode paket |

**Flow 1 — First use:** Registrasi → verifikasi email → login → onboarding → tambah wallet dan saldo awal → dashboard → Quick Action → input transaksi → simpan → dashboard dan riwayat terbarui.

**Flow 2 — Pengeluaran cepat:** Quick Action → Pengeluaran → nominal → pilih kategori (saran) dan wallet (default terakhir) → opsional merchant/catatan/tanggal → simpan → konfirmasi. Jika API gagal, input tetap ada dan retry tidak menciptakan duplikasi.

**Flow 3 — Tagihan:** Tagihan → pilih bulan/kejadian → centang bayar → konfirmasi nominal/tanggal/wallet atau tautkan transaksi → simpan → status dan saldo terbarui → reminder dibatalkan.

**Flow 4 — Cicilan pinjaman:** Utang/Piutang → detail → tambah pembayaran → input pokok/wallet/tanggal → simpan → sisa pokok dan saldo terbarui → status lunas otomatis saat nol.

**Flow 5 — Admin:** Login admin → pilih pengguna/konfigurasi → lihat detail → buat perubahan tervalidasi → konfirmasi, alasan jika sensitif/destruktif → audit → perubahan tersedia di API/mobile sesuai refresh.

## 9. Navigasi dan UX scope

| Mobile | Halaman / fungsi |
|---|---|
| Authentication | Login, registrasi, verifikasi, reset password, onboarding |
| Home | Ringkasan, wallet, kewajiban, transaksi terakhir, shortcut laporan |
| Transaksi | Daftar, filter, detail, form, kategori/merchant |
| Quick Action | Expense, income, transfer, utang/piutang, tagihan |
| Tagihan | Kalender bulanan, checklist, form recurring/installment, detail dan pembayaran |
| Lainnya | Wallet, utang/piutang, laporan, kategori, pengaturan |
| Settings | Profil, bahasa, tema, privasi saldo, reminder, PIN, logout, hapus akun |
| System states | Maintenance, update wajib/opsional, registrasi ditutup, offline/error, pengumuman |

Panel web: Dashboard; Users; Financial Data (wallet/transaction/category/merchant/debt/bills/payments); App Management (config/maintenance/version/flags/announcement); Plans & Entitlements; Audit & Monitoring; Admin Account.

Desain menggunakan hierarki informasi yang sederhana, teks dan angka terbaca, state yang jelas, serta aksesibilitas warna/kontras; jangan gunakan warna saja untuk membedakan income/expense atau status. Desain final, komponen, sitemap rinci dan prototipe akan dibuat pada tahap UI/UX.

## 10. Architecture dan platform constraints

| Layer | Keputusan |
|---|---|
| Mobile | Flutter/Dart; Android first, iOS future |
| Backend/API | Laravel REST API, modular monolith |
| Admin web | Laravel-based panel, Filament 5 |
| Database | PostgreSQL 17, authoritative source |
| Mobile identity | Firebase Authentication, email/password MVP |
| Admin identity | Laravel authentication terpisah |
| State management | Riverpod |
| Reminder | Local notification |
| Version control | GitHub, dua repository terpisah |
| Infrastructure | Native local; Docker Compose remote DEV/STAGING/PROD |

**Repository 1:** cakar-mobile — source Flutter, UI, client services/repositories, state, mobile tests, configuration dan build Android.

**Repository 2:** cakar-backend — Laravel REST API, modular domain/service, Super Admin Panel, migration/seed, integration tests, API contract, deployment/config. Tidak diperlukan repository admin terpisah.

Aplikasi mobile memperoleh Firebase ID token lalu mengirim token melalui HTTPS ke Laravel. Backend memvalidasi identitas, memetakan Firebase UID ke pengguna internal, memeriksa status dan hak akses, lalu mengakses PostgreSQL. Mobile tidak mengakses PostgreSQL langsung. Panel admin menggunakan identitas admin terpisah tetapi berbagi business service yang sama, menghindari implementasi rumus ganda.

Modul konseptual: Identity, Wallet/Ledger, Transactions/Categories/Merchants, Debts/Payments, Bills/Schedules, Reports, Preferences/Reminders, Plans/Entitlements, App Configuration, Admin/Audit. Kontrak API versi (/api/v1) memungkinkan mobile dan backend dirilis terpisah. Migrations, idempotency, concurrency, audit, scheduled occurrence generation dan strategi pemulihan ditetapkan di TDD.

## 11. Freemium-ready dan remote control

Entitlement adalah kemampuan fitur, bukan sekadar boolean isPremium. Contoh key: transaction.manage, wallet.multiple, debt.manage, bill.manage, report.basic, report.advanced, family.group, family.sharing, receipt.scan.

- Plan Free mencakup seluruh fitur MVP tanpa batas kuota komersial pada personal release. Plan tambahan, feature keys, kuota dan override user dapat dimodelkan di backend sejak awal.
- Backend menghitung effective entitlement. Prioritas: maintenance/version/account gate lebih dahulu, lalu feature flag, lalu plan/override; feature flag global nonaktif tidak dapat ditimpa entitlement pengguna. Admin global tetap memiliki akses operasional sesuai ADM.
- Mobile mengambil konfigurasi dan entitlement saat bootstrap/login serta refresh terkontrol. UI mengikuti data tersebut; API tetap memverifikasi pada operasi terkait.
- Feature flag untuk rollout berbeda dari entitlement komersial; remote config untuk nilai/perilaku client; version management untuk kompatibilitas. Tidak semua perubahan UI dapat dikendalikan server: fitur baru tetap membutuhkan rilis mobile.
- Future: subscription provider, billing, renewals, grace period, restore purchase, downgrade dan pricing. Pembagian Free/Premium final ditentukan setelah validasi; contoh family sharing atau advanced reports bukan komitmen untuk dikunci berbayar.
- Downgrade kelak tidak boleh otomatis menghapus histori pengguna; kebijakan akses dan kuota ditentukan sebelum monetisasi.

## 12. Non-functional requirements (NFR)

| ID | Area | Requirement / target |
|---|---|---|
| NFR-01 | Security | HTTPS, enkripsi data at-rest/transit pada infrastruktur yang dipilih, validasi Firebase token, isolasi data, proteksi API dan admin; secrets di luar repo; input validation, rate limiting, logging aman |
| NFR-02 | Integritas | Operasi keuangan atomik, idempotent dan dapat direkonsiliasi; zero unresolved discrepancy pada QA release |
| NFR-03 | Privasi | Data pengguna privat secara default; Super Admin akses penuh tercatat; kebijakan retensi, backup, penghapusan dan disclosure akses admin ditetapkan sebelum rilis publik |
| NFR-04 | Usability | Target quick entry transaksi rutin kurang dari 10 detik pada skenario uji; field opsional tidak menghambat penyimpanan |
| NFR-05 | Performance | Usulan target p95 API utama ≤800 ms dan dashboard ≤2 detik pada koneksi/perangkat uji yang ditentukan; ukur, jangan anggap SLA produksi |
| NFR-06 | Reliability | Status loading/error/retry; gagal tulis tidak mengubah saldo sebagian; backup terjadwal dan uji restore sebelum data riil digunakan |
| NFR-07 | Offline | MVP online-first; offline menampilkan status dan mencegah klaim transaksi tersimpan bila belum dikonfirmasi server. Offline write/sync queue Future |
| NFR-08 | Compatibility | Android target pertama; minimum Android API 26, verifikasi plugin saat bootstrap. iOS dan Face ID Future |
| NFR-09 | Accessibility | Label yang jelas, kontras, text scaling yang wajar, kontrol touch nyaman, informasi status tidak hanya lewat warna |
| NFR-10 | Maintainability | Domain modular, API versioning, test otomatis, dokumentasi, review dan CI untuk kedua repo; konfigurasi per environment |
| NFR-11 | Observability | Error, request ID, health dan audit admin; jangan log password, PIN, token atau data finansial mentah yang tidak diperlukan |
| NFR-12 | Data recovery | Backup harian terenkripsi off-VPS dan uji restore nonprod; target RPO24h/RTO4h |

## 13. Acceptance criteria lintas modul dan QA gate

Tabel ini melengkapi AC per requirement; QA harus menguji happy path, boundary, error, concurrency dan permission.

| Test ID | Skenario | Hasil yang wajib |
|---|---|---|
| QA-01 | Akun A meminta wallet/transaksi akun B melalui API | Ditolak; tidak ada kebocoran data |
| QA-02 | Login admin vs login mobile | Hak admin global tersedia hanya untuk sesi admin |
| QA-03 | Saldo awal 1 jt; income 200 rb; expense 35 rb | Saldo 1.165.000; income 200 rb; expense 35 rb |
| QA-04 | Transfer 500 rb + fee 2.500 | Asal −502.500; tujuan +500 rb; expense hanya 2.500 |
| QA-05 | Adjustment 100 rb ke 90 rb | Saldo 90 rb; adjustment −10 rb; expense tetap |
| QA-06 | Edit/hapus expense historis | Saldo, histori dan periode terkait diperbarui |
| QA-07 | Piutang lama 1 jt, terima 400 rb | Saat entry saldo tetap; saat bayar saldo +400 rb, sisa 600 rb; income tidak bertambah |
| QA-08 | Utang baru 1 jt, bayar pokok 300 rb | Saldo netto +700 rb; sisa utang 700 rb; pokok bukan expense |
| QA-09 | Tagihan 350 rb, submit dua kali | Satu pembayaran dan satu mutasi |
| QA-10 | Tagihan terkait transaksi yang sudah ada | Status paid, tidak ada debit kedua |
| QA-11 | Cicilan 150 rb lalu 120 rb, 6 periode | Nominal historis tidak tertimpa, progres tepat; tidak berulang setelah semua lunas |
| QA-12 | Periode cicilan ke-6 lewat dengan tunggakan | Belum completed; tunggakan masih dapat dibayar |
| QA-13 | Pelunasan dini dan pembatalannya | Status dan jadwal/riwayat konsisten dengan nilai aktual |
| QA-14 | Pembayaran cicilan terkait utang | Satu mutasi; sisa utang dan occurrence berubah tepat |
| QA-15 | Transaksi 31 Desember dan 1 Januari | Masuk bulan yang benar sesuai tanggal efektif |
| QA-16 | Reminder yang tagihannya lunas / opt-out | Jadwal lokal dibatalkan; nominal privacy dihormati |
| QA-17 | App lock salah PIN, logout, akun suspended | Akses privat dibatasi sesuai kondisi |
| QA-18 | Maintenance dinyalakan dari panel | Mobile menerima status; operasi finansial diblokir; panel tetap aktif |
| QA-19 | Versi lama, optional update, current | Perilaku sesuai konfigurasi minimum/latest |
| QA-20 | Entitlement/flag dinonaktifkan | API menolak akses yang tidak berhak walau request langsung |
| QA-21 | Admin koreksi data user mana pun | Hak tersedia; business rules terjaga; audit lengkap |
| QA-22 | Jaringan putus atau operasi DB gagal | Tidak ada mutasi parsial; retry aman |
| QA-23 | Kategori/wallet arsip | Histori tidak hilang; pilihan input baru sesuai state |
| QA-24 | Restore backup di lingkungan uji | Saldo dan relasi kembali konsisten |
| QA-25 | Hapus akun | Akses dicabut, lifecycle data sesuai kebijakan dan tidak bocor ke user lain |

**Definition of done:** semua requirement MVP dapat digunakan end-to-end, AC lulus, tidak ada bug kritis/tinggi yang mengganggu keuangan/keamanan, audit integritas dan uji restore lulus, dokumentasi instalasi dan konfigurasi tersedia, APK Android terpasang pada perangkat PO, dan PO menyetujui personal release. Bug minor yang diterima harus dicatat.

## 14. Milestone dan release strategy

| Milestone | Fokus | Exit criteria |
|---|---|---|
| M1 Foundation | Dua repo, Flutter, Laravel, PostgreSQL, Auth, design system, entitlement/config foundation | Login, API, admin login dan environment uji bekerja |
| M2 Core Finance | Wallet, ledger, transaksi, kategori, transfer, adjustment, Quick Action dasar | Saldo dan mutasi lolos uji |
| M3 Obligations | Utang/piutang, tagihan, occurrence, cicilan, linked payment | Pembayaran dan koreksi lintas modul lolos |
| M4 Insights | Dashboard, laporan, grafik, periode | Agregasi sesuai ledger |
| M5 Experience | Suggestions, merchant, reminder, PIN, bahasa/tema | UX inti dan pengaturan bekerja |
| M6 Admin & QA | Lengkapi semua modul admin, flags/plans/versi/maintenance, security, integrasi dan regression | Seluruh exit criteria QA terpenuhi |
| M7 Personal Release | APK Android lengkap, data awal, evaluasi pribadi | PO menyetujui penggunaan nyata |

Testing dilakukan di setiap milestone. Personal release dilakukan hanya setelah seluruh MVP lengkap; tidak ada incremental use dengan data asli. Implementasi admin dimulai pada foundation dan mengikuti domain yang dibangun, bukan menunggu keseluruhan backend baru dibuat.

Tahap berikutnya: validasi personal → perbaikan → keputusan go/no-go publik. Public release memerlukan review keamanan/privasi, kebijakan data yang jelas, kesiapan operasional, persyaratan distribusi Android dan persetujuan PO. Tidak ada tanggal publik yang dijanjikan.

## 15. Roadmap di luar MVP

| Future | Keterangan |
|---|---|
| Social identity | Google Sign-In, Apple Sign-In ketika relevan; fingerprint/Face ID sebagai app lock |
| Sharing | Share individu, grup keluarga, pemilihan bulan/tahun, revoke, view-only default (usulan) |
| Bukti transaksi lanjutan | OCR otomatis; foto dasar sudah termasuk MVP |
| Laporan lanjutan | Custom financial cycle, export Excel/PDF, anggaran, target tabungan |
| Reminder lanjutan | Push/FCM bila diperlukan, laporan berkala, alert saldo rendah dan budget |
| Mobile enhancement | iOS, multi-currency, widget Android, format tanggal tambahan, offline write/sync |
| Monetisasi | Pricing, subscription, billing, premium limits, purchase lifecycle |
| Integrasi eksternal | Sinkronisasi bank dan pembayaran otomatis tidak termasuk rencana MVP; evaluasi terpisah |

## 16. Success metrics dan validasi personal

Belum ada data baseline. Angka di bawah adalah target evaluasi, bukan hasil pengujian atau SLA produksi.

| Metrik | Usulan target | Cara ukur |
|---|---|---|
| Waktu input transaksi rutin | median ≤10 detik | Uji pencatatan transaksi sederhana dari Quick Action hingga tersimpan |
| Akurasi wallet | 100% cocok pada pengujian rekonsiliasi | Bandingkan mutasi dan saldo aktual serta skenario QA |
| Duplikasi transaksi | 0 yang belum ditangani | Uji retry, double tap dan linked payment |
| Kewajiban terpantau | Seluruh kewajiban sampel tampil sesuai periode | Bandingkan daftar/tagihan aktual |
| Konsistensi pemakaian | 14–28 hari penggunaan pribadi | Catatan PO, jumlah hari penggunaan dan friction |
| Kepuasan PO | PO merasa lebih mudah daripada metode saat ini | Review terstruktur setelah penggunaan pribadi |

Keputusan public release tidak otomatis berdasarkan jumlah hari. PO meninjau manfaat, akurasi, friction, keandalan dan keamanan sebelum menyetujui rilis.

## 17. Risks, dependencies dan open decisions

| Risiko | Mitigasi |
|---|---|
| Kesalahan saldo karena banyak sumber mutasi | Ledger otoritatif, atomic operation, idempotency dan rekonsiliasi |
| Duplikasi installment/utang/tagihan | Sumber pembayaran terhubung, aturan klasifikasi pokok/biaya |
| Akses admin global berisiko tinggi | Login terpisah, least-access untuk akun mobile, audit akses admin, konfirmasi dan alasan operasi sensitif, backup; MFA admin wajib |
| Biaya infrastruktur dan waktu solo development | Modular monolith, dua repo, personal release terlebih dahulu |
| Jadwal reminder tidak selalu tepat | Pengaturan lokal, refresh/reschedule, jelaskan keterbatasan OS |
| Data historis berubah tanpa disadari | Tanggal efektif, koreksi eksplisit, audit dan laporan konsisten |
| Konfigurasi remote memblokir semua pengguna | Validasi config, fallback bootstrap, admin tetap dapat memulihkan |
| Scope meluas | Freeze baseline MVP, backlog Future terpisah, perubahan melalui PO |

**Keputusan ditutup:** lihat ADR-001–017, CR-001 dan decision register. Validasi teknis bootstrap (kompatibilitas paket/min SDK, credentials, provider, domain dan penandatanganan) dan review paket tetap gate sebelum release; tidak mengubah keputusan produk.
 
## 18. Governance dan handoff

Change request setelah baseline harus mencantumkan ID requirement terdampak, alasan, dampak scope/UX/teknis/QA dan keputusan PO. Peningkatan versi PRD dilakukan ketika perubahan disetujui. TDD menjadi tempat kontrak teknis, bukan pengganti keputusan produk. Backlog dan test plan menautkan requirement ID pada dokumen ini.

**Urutan berikutnya:** review Master Product Package → persetujuan PO → development sesuai dependency backlog → complete MVP QA → personal release → evaluasi terpisah sebelum public release.


## 19. CR-002 — Iconography wajib (MVP)
- **UX-06 — Ikon konsisten.** Setiap kategori income/expense, wallet, transaksi, merchant, jenis/status utang dan tagihan, navigasi, aksi, pengaturan, status/error/empty state memiliki ikon semantik yang sesuai di mobile dan admin. Gunakan icon registry pada Design System; kategori wajib memiliki icon_key valid, termasuk default dan custom. Pilihan ikon dari whitelist, fallback tag untuk kategori lama/custom, wallet untuk wallet, circle-help untuk unknown; jangan tampilkan slot kosong. Label dan warna tidak digantikan oleh ikon; icon-only action mempunyai accessible label. AC: semua seeded/custom category memiliki ikon pada form, suggestion, history, detail, laporan, admin; arsip/rename mempertahankan icon key; invalid API key ditolak (data lama fallback dan dimigrasi); light/dark, TalkBack, keyboard dan icon fallback diuji.
- **QA-26** Foto opsional: tanpa foto, upload valid, gagal/retry, replace/delete, akses silang dan file invalid; transaksi tetap satu, foto tidak publik.
- **QA-27** Icon registry parity: semua kategori dan item semantik berikon di kedua platform, custom picker/fallback, state/status tidak hanya warna, label aksesibilitas.
- **QA-28** Negative confirmation, race, idempotency mismatch, unknown amounts, backdated correction, expiry/tombstone restore; hasil sesuai ADR-005/006/013.

## B02-R

NFR dan kriteria performa/UX mobile mengikuti [Addendum Mobile UX & Performance v1.1](../architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](../development/B02-R-PHASE-REVIEW.md).
