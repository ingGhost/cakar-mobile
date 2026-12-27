# CAKAR — Information Architecture & User Flow v1.0

**Tanggal:** 26 Desember 2026  
**Cakupan:** Complete MVP, Android-first Flutter + Laravel REST API / Super Admin Panel  
**Status:** Navigation approved; detail IA dan flow diajukan untuk review PO.  
**Acuan:** PRD-v1.0.md, CAKAR Brand Guidelines v1.0, keputusan discovery dan navigasi.  
**Notasi:** MUST = requirement baseline; PROPOSAL = rancangan UX yang perlu review; OPEN = keputusan belum final; FUTURE = dilarang diimplementasikan sebagai bagian MVP tanpa perubahan scope. Screen ID dan flow ID stabil untuk desain, backlog, API mapping dan QA; bukan nama route teknis final.

## 1. Ringkasan keputusan dan prinsip

- Produk CAKAR (Catat Keuangan Harian), domain pilihan cakar.id (kepemilikan dan clearance belum terkonfirmasi); logo Ledger C, Graphite & Teal D, Manrope + Inter.
- Individu, akun wajib email/password Firebase; Android pertama, seluruh MVP gratis; penggunaan pribadi hanya setelah complete MVP lulus QA. Laravel menyediakan REST API dan panel admin dalam satu repo; PostgreSQL sumber otoritatif finansial. Flutter repo terpisah.
- Navigasi yang telah disetujui: Beranda, Transaksi, Quick Action (+), Tagihan, Lainnya. Tombol + adalah aksi modal, bukan tab yang mengganti tujuan navigasi. Wallet, utang/piutang, laporan dapat diakses dari Beranda dan Lainnya.
- Super Admin memiliki akses global seluruh modul dan paket, dengan validasi domain, autentikasi admin terpisah, audit, konfirmasi dan alasan operasi sensitif/destruktif. Tidak ada batasan paket admin dan tidak ada penyamaran sebagai user yang diperlukan.
- UI berbahasa Indonesia/Inggris, bulan kalender, format IDR. Semua nominal contoh adalah ilustrasi.
- Pencatatan cepat: nominal → kategori → wallet → simpan, tanggal default hari ini, merchant/tempat dan catatan opsional. Foto struk opsional 1 gambar merupakan MVP (CR-001); upload independen, OCR Future. Saran berdasarkan riwayat sendiri.
- Tidak ada pembayaran uang dari aplikasi, akses bank, guest mode, sharing, subscription/billing, biometrik, OCR, custom cycle, atau offline write/sync pada MVP.
- Quick Action desain: tambah pengeluaran/pemasukan, transfer, utang/piutang, tagihan baru, bayar tagihan, penyesuaian saldo. Dua tambahan terakhir berasal dari mockup navigasi; semuanya fitur MVP dan menggunakan layar domain yang sama, bukan implementasi duplikat.

## 2. Arsitektur informasi mobile

```text
CAKAR
├─ Bootstrap: konfigurasi, maintenance, minimum version, optional update
├─ Auth: login, daftar, verifikasi, lupa password
├─ Onboarding: intro, wallet awal
├─ App lock (opsional)
└─ App shell
   ├─ Beranda
   │  ├─ Periode laporan + saldo aktual + estimasi saldo bebas
   │  ├─ Wallet → detail wallet / riwayat
   │  ├─ Utang & piutang → detail
   │  ├─ Tagihan → checklist / detail / bayar
   │  ├─ Laporan → kategori / tren / rincian
   │  └─ Transaksi terbaru → detail
   ├─ Transaksi
   │  ├─ Daftar, search, filter, total
   │  ├─ Detail → edit/hapus manual atau koreksi sumber
   │  └─ Form pemasukan/pengeluaran → kategori/merchant/wallet picker
   ├─ (+) Catat [modal]
   │  ├─ Pengeluaran / Pemasukan
   │  ├─ Transfer wallet / Penyesuaian saldo
   │  ├─ Utang / Piutang
   │  └─ Tagihan baru / Bayar tagihan
   ├─ Tagihan
   │  ├─ Checklist bulan/tahun + tunggakan
   │  ├─ Detail occurrence → bayar/link/koreksi
   │  ├─ Jadwal recurring/one-time/installment → create/edit/pause/end
   │  └─ Cicilan terbatas → progres, pelunasan dini, histori
   └─ Lainnya
      ├─ Wallet → buat/edit/arsip/aktifkan kembali/transfer/adjust
      ├─ Utang & piutang → daftar/detail/create/payment/correction
      ├─ Laporan → ringkasan/kategori/tren/rincian rekonsiliasi
      ├─ Kategori → income/expense, buat/edit/arsip
      ├─ Pengaturan → profil, tema, bahasa, hide balance, PIN, reminder
      └─ Akun → logout, hapus akun (reauth)
```

### 2.1 Aturan navigasi (proposed UX)
- Empat tab tetap: Beranda, Transaksi, Tagihan, Lainnya. Setiap tab mempertahankan filter dan posisi scroll selama sesi; + menutup kembali ke tab asal setelah batal atau simpan. Setelah save, refresh layar asal dan ringkasan terkait; tampilkan feedback & akses detail.
- Detail/form dibuka di atas tab; back mengembalikan konteks (bulan, filter). Jika ada perubahan form yang belum disimpan, konfirmasi buang draft. Jangan hilangkan input saat validasi/network gagal.
- Shared picker wallet, kategori, tanggal, merchant digunakan semua layar yang relevan. Wallet/kategori arsip tidak ditawarkan untuk input baru; tampilkan nama historis pada detail.
- Shortcuts menuju modul yang sama, bukan route/logic finansial paralel. Deep link notifikasi membuka detail sumber hanya setelah guard auth, lock, maintenance dan version lolos.
- Periode default bulan kalender berjalan. Filter laporan tidak mengubah saldo aktual. Reminder, detail historis dan link pembayaran mempertahankan periode asal.
- Tidak ada fake save atau angka statis untuk data real; dashboard mockup sebelumnya bukan data/rumus otoritatif.
- Accessibility: tombol sentuh min 48 (target desain), label status/ikon selain warna, kontras brand token, text scaling, focus dan error terasosiasi dengan field. Semua form menyebut field wajib vs opsional.

### 2.2 Screen inventory mobile

| Screen ID | Halaman / komponen | Entry / aksi utama | Requirement |
|---|---|---|---|
| M-00 | Splash/bootstrap | Load config, session, version, entitlement | ADM-05–09, AUTH-02 |
| M-01 | Maintenance | Pesan, cek ulang | ADM-06 |
| M-02 | Update | Update wajib/opsional, link store | ADM-07 |
| M-03 | Login | Email/password, daftar, lupa password | AUTH-01 |
| M-04 | Registrasi | Email/password, persetujuan kebijakan sesuai rilis | AUTH-01 |
| M-05 | Verifikasi email | Kirim ulang, cek status, kembali login | AUTH-01 |
| M-06 | Lupa password | Email, kirim link reset, kembali login | AUTH-01 |
| M-07 | Onboarding | Intro, buat wallet awal, lanjut dashboard | AUTH-04 |
| M-08 | App lock | PIN, reset dengan reauth | UX-05 |
| M-10 | Beranda | Periode, saldo, income/expense, estimasi, debt/bill, shortcut | REP-01–02 |
| M-11 | Pengumuman | Detail pesan aktif/target | ADM-10 |
| M-20 | Riwayat transaksi | Search, filter, total, detail | TRX-03 |
| M-21 | Detail transaksi | Edit/hapus manual atau buka sumber terhubung | TRX-02–03, BR-04 |
| M-22 | Form income/expense | Nominal, kategori, wallet, tanggal, merchant, catatan | TRX-01–02, UX-02–03 |
| M-23 | Category picker | Saran, seluruh kategori aktif, buat kategori | TRX-04, UX-03 |
| M-24 | Wallet picker | Wallet aktif, terakhir digunakan, buat wallet | WAL-01, UX-03 |
| M-25 | Merchant picker/input | Saran personal, bebas teks | TRX-05 |
| M-30 | Quick Action sheet | Entry ke form/create/payment | UX-02, WAL-03–04, DEB-01, BIL-01/04 |
| M-40 | Wallet list | Aktif/arsip, saldo dan total, create | WAL-01–02/05 |
| M-41 | Wallet detail | Saldo, histori, edit, transfer, adjust, archive | WAL-01–05 |
| M-42 | Wallet form | Nama, tipe, opening balance, tanggal | WAL-01 |
| M-43 | Transfer form/detail | Asal, tujuan, fee, koreksi | WAL-03 |
| M-44 | Adjustment form/detail | Saldo aktual, alasan, tanggal, delta | WAL-04 |
| M-50 | Utang & piutang | Tab jenis, status, pihak, jumlah tersisa | DEB-01–03 |
| M-51 | Loan detail | Pokok/sisa, timeline, bayar, koreksi | DEB-02–04 |
| M-52 | Loan form | Baru/lama, nominal, pihak, wallet bila baru | DEB-01/04 |
| M-53 | Loan payment | Pokok, wallet, tanggal, biaya terpisah | DEB-02/04 |
| M-60 | Tagihan checklist | Bulan, paid/partial/unpaid/overdue; tunggakan | BIL-03/09 |
| M-61 | Occurrence detail | Estimasi/aktual, jatuh tempo, histori pembayaran | BIL-02–04/08 |
| M-62 | Jadwal/tagihan form | One-time, recurring, installment, nominal | BIL-01–02/05/07 |
| M-63 | Bill payment | Nominal aktual, wallet/tanggal, link existing | BIL-04/07–08 |
| M-64 | Schedule detail/settings | Edit periode berikut, pause/end, histori | BIL-05/08 |
| M-65 | Installment overview | Nominal per periode, n/total, lunas/tunggak | BIL-02/05/09 |
| M-66 | Early payoff | Alokasi periode, review jumlah, konfirmasi | BIL-06 |
| M-70 | Laporan ringkasan | Periode, income/expense, saldo bebas | REP-01–02 |
| M-71 | Breakdown kategori | Grafik, nominal, proporsi, drilldown | REP-03 |
| M-72 | Tren antar bulan | Filter bulan/tahun, drilldown | REP-04 |
| M-73 | Rekonsiliasi | Perubahan kas vs income/expense | REP-05 |
| M-80 | Lainnya | Semua menu sekunder dan pengaturan | UX-01 |
| M-81 | Kategori list/form | Income/expense, buat, ubah, arsip | TRX-04 |
| M-82 | Profil & akun | Identitas, status, logout | AUTH-02 |
| M-83 | Preferensi | Tema, bahasa, privasi saldo | UX-04 |
| M-84 | Reminder settings | Tipe, jam, offset, privacy, izin OS | REM-01–04 |
| M-85 | PIN settings | Aktif/nonaktif, ubah PIN, timeout | UX-05 |
| M-86 | Hapus akun | Dampak, konfirmasi, auth ulang | AUTH-03 |
| M-90 | System states | Loading, empty, offline, error, retry, no access, suspended | UX-01, BR-10, NFR-07 |

## 3. User flow mobile

Format: **Entry → aktivitas/keputusan → hasil sukses → error/kasus tepi.** Semua perubahan finansial dikonfirmasi server dahulu, satu action bisnis atomik/idempotent; tombol submit disabled saat request berlangsung namun backend tetap menjadi pengaman.

### MF-01 — Bootstrap, auth, status sistem (M-00–08, M-90)
1. Launch → ambil config/bootstrap dan status sesi; evaluasi gate sistem (urutan maintenance vs force version masih OPEN, lihat §8).
2. Maintenance aktif → M-01, no protected write; retry tersedia. Versi di bawah minimum → M-02 wajib update; optional update boleh ditunda. Registrasi disabled hanya memblokir pendaftaran baru, bukan login user lama.
3. Tidak ada sesi valid → M-03. Login Firebase → validasi verifikasi email → Laravel validasi token, mapping UID, status akun & entitlement → onboarding jika belum selesai; jika sesi lama valid dan PIN aktif, unlock sebelum data terlihat.
4. Daftar → M-04 → validasi → verifikasi M-05 → cek kembali → login/bootstrap. Email/pw salah, offline, email belum terverifikasi, suspended atau tidak diizinkan: pesan aman dan tindakan pemulihan; tidak masuk shell.
5. Lupa password → M-06 → kirim link → reset melalui flow Firebase → login ulang. Pesan tidak mengungkap keberadaan akun.
6. Onboarding → buat wallet awal (nama, tipe, saldo awal, tanggal), kategori default tersedia → dashboard. Bila belum ada wallet, CTA create dan catat baru mengarah ke wallet creation, tanpa fake balance.
7. Sesi invalid saat protected request → reauth; logout hapus token/cache privat lokal dan reminder akun; sesi akun lain tidak boleh melihat data sebelumnya.

```mermaid
flowchart TD
 A[Launch] --> B[Bootstrap config dan session]
 B --> C{Gate sistem lolos?}
 C -- Tidak --> D[Maintenance / update / retry]
 C -- Ya --> E{Sesi valid?}
 E -- Tidak --> F[Login atau registrasi]
 F --> G[Verifikasi email dan validasi backend]
 G --> E
 E -- Ya --> H{Onboarding selesai?}
 H -- Tidak --> I[Setup wallet awal]
 H -- Ya --> J{App lock aktif?}
 I --> J
 J -- Ya --> K[Unlock PIN]
 J -- Tidak --> L[Beranda]
 K --> L
```

### MF-02 — Quick expense/income (M-30 → M-22–25 → M-20/21)
1. Tap + → pilih Pengeluaran/Pemasukan (atau shortcut terkait) → nominal positif → pilih kategori sesuai tipe → pilih wallet aktif (terakhir digunakan bila valid).
2. Default tanggal hari ini; merchant/nama tempat, catatan opsional; saran kategori populer dan merchant pribadi. Kategori baru dapat dibuat dari picker tanpa kehilangan draft. Foto struk tidak tersedia MVP.
3. Tampilkan ringkasan input → simpan → backend membuat transaksi/mutasi sekali → feedback, detail, refresh saldo aktual, histori, laporan periode efektif. Expense mengurangi saldo, income menambah. Tidak perlu layar review tambahan untuk input rutin (hasil desain usulan).
4. Invalid amount/jenis/arsip atau missing wallet/category → pesan field; kosong wallet → buat wallet. Offline/timeout → form bertahan, retry dengan identity operasi sama; jangan menyatakan gagal definitif bila hasil server belum diketahui, rekonsiliasi dulu. Negative balance policy OPEN.
5. Edit/hapus transaksi manual dari detail → review dampak → konfirmasi → hitung ulang saldo dan periode; linked transaction membuka flow sumber, tidak bisa hapus kaki mutasi langsung.

### MF-03 — Riwayat, pencarian & kategori (M-20/21, M-81)
- Transaksi → bulan/jenis/wallet/kategori + search merchant/catatan → hasil terkelompok per tanggal dan total sesuai filter. Klik detail; clear filter; kosong karena belum ada data berbeda dengan tidak ada hasil pencarian.
- Kategori → income/expense → buat/ubah nama dan atribut desain yang didukung → refresh picker; arsip dengan konfirmasi, histori tetap. Merchant bebas teks, saran berdasarkan akun sendiri, bukan GPS. Tidak menciptakan master merchant global mobile.
- Mutasi transfer, saldo awal, adjustment, pembayaran pokok dapat ditampilkan sebagai jenis mutasi tambahan (proposed) dengan label yang membedakan dari income/expense dan link sumber. Total laporan tetap sesuai klasifikasi.

### MF-04 — Wallet create/edit/archive (M-40–42)
- Wallet → tambah → nama, tipe (tunai/bank/e-wallet/lainnya), saldo awal, tanggal efektif → simpan → tampil di daftar dan total. Saldo awal tidak masuk income.
- Detail → lihat saldo dan histori → edit metadata atau lakukan koreksi saldo via MF-06 (bukan menimpa saldo aktual). Koreksi saldo awal historis harus memakai alur tervalidasi dan audit; aturan teknis di TDD.
- Arsip → review histori/saldo → konfirmasi → hilang dari picker aktif, saldo tersisa tetap diperhitungkan dalam total; riwayat tetap. Reactivate diusulkan untuk arsip. Tidak boleh arsip/CRUD menghapus riwayat.
- Error: wallet tidak ditemukan/akses ditolak, data berubah saat edit → refresh, data user lain tidak terlihat.

### MF-05 — Transfer wallet (M-43)
- + Transfer atau Wallet detail → wallet asal dan tujuan berbeda → nominal positif → tanggal → biaya admin opsional dan catatan → simpan.
- Server atomik debit sumber + fee, kredit tujuan, expense fee terpisah; total dana hanya berkurang fee. Histori kedua wallet tertaut ke satu transfer; edit/batal melalui objek transfer merekonsiliasi semua efek. Contoh 500.000 + fee 2.500; asal -502.500, tujuan +500.000, expense 2.500. Reject invalid/arsip/sama; policy saldo negatif OPEN.

### MF-06 — Penyesuaian saldo (M-44)
- Wallet detail/+ → pilih wallet → tampil saldo tercatat untuk tanggal koreksi → masukkan saldo aktual, tanggal, alasan → preview selisih → simpan.
- Delta = aktual minus saldo tercatat (server menghitung, bukan input bebas). 100.000 → 90.000 = -10.000 adjustment; income/expense tidak berubah. Koreksi historis menggunakan saldo efektif tanggal tersebut, revisi transaksi lain mengubah saldo sesuai aturan BR/TDD. Bila data berubah antara preview/save, refresh dan konfirmasi ulang. Jangan menimpa saldo langsung.

### MF-07 — Pencatatan utang/piutang (M-50–52)
- Utang/piutang dari Beranda/Lainnya/+ → pilih jenis utang (kita berutang) atau piutang (orang berutang kepada kita) → pihak, pokok positif, tanggal → pilih baru atau sudah ada → wallet wajib bila baru; tempo/catatan opsional → simpan.
- Baru: utang masuk kas + pokok dan menambah kewajiban; piutang keluar kas - pokok dan menambah hak tagih. Lama: hanya sisa pokok awal, tidak ada mutasi kas. Pokok tidak masuk laporan income/expense.
- Detail menampilkan tipe, sisa, status, pembayaran, tempo dan mutasi. Edit metadata/nominal via validasi; jangan membuat sisa negatif. Arsip/penutupan menjaga histori; tindakan pembatalan pinjaman yang sudah punya pembayaran harus menampilkan dampak dan gunakan koreksi sumber.

### MF-08 — Cicilan/pelunasan pinjaman (M-51/53)
- Detail → tambah pembayaran → input pokok positif <= sisa → pilih wallet/tanggal → biaya/bunga opsional terpisah (bukan pokok) → simpan.
- Pembayaran utang mengurangi kas dan sisa utang; penerimaan piutang menambah kas dan mengurangi sisa piutang. Saat sisa 0 status lunas otomatis; jika sisa >0 partial, terlambat jika tempo lewat. Lunas tetap muncul di histori dan reminder dibatalkan.
- Bayar Rp400.000 piutang lama Rp1 juta → sisa Rp600.000, wallet +400.000, income 0. Koreksi/batal membalik efek saldo, sisa, tagihan tertaut, dan reminder sesuai status. Overpayment ditolak atau biaya dipisahkan; jangan sisa negatif. Link installment jika ada melalui MF-11.

### MF-09 — Jadwal tagihan (M-60/62/64/65)
- Tagihan → tambah → nama, kategori, tipe satu kali/berulang/cicilan terbatas, periode mulai; due date opsional, wallet default opsional, catatan → nominal tetap atau dinamis (estimasi/nominal belum diketahui dibedakan dari 0).
- One-time: hanya periode pilihan. Recurring: setiap bulan sampai end/pause; installment: jumlah periode, nomor urut, nominal per periode boleh berbeda/diisi bertahap, opsional taut utang. Preview jadwal dan simpan; backend memastikan occurrence unik per jadwal+periode.
- Checklist pilih bulan/tahun → daftar occurrence, status, total paid, remaining, unknown; tunggakan dapat ditemukan dan diselesaikan dari bulan asal. Tidak menyalin paid ke bulan baru.
- Edit jadwal berikut tidak menimpa pembayaran/laporan historis. Edit occurrence berlaku hanya periode tersebut; pause/end tidak membuang sejarah/tunggakan. Due day 29–31 aturan OPEN.

### MF-10 — Bayar tagihan atau tautkan transaksi (M-60/61/63)
1. Pilih occurrence unpaid/partial → bayar/centang → tampil estimasi/nilai aktual dan sisa. Pilih mode **buat pembayaran** atau **tautkan transaksi existing yang cocok**.
2. Buat: konfirmasi nominal aktual/jumlah dibayar, wallet dan tanggal. Backend membuat pembayaran + mutasi sekali; tagihan biasa diklasifikasikan expense; cicilan utang pokok mengikuti MF-11. Checklist berubah sesuai jumlah, bukan tap saja.
3. Link: pilih transaksi existing milik user, arah/jenis/nominal kompatibel, belum teralokasi secara konflik; konfirmasi. Server menghubungkan tanpa debit kedua. Detail menunjukkan asal transaksi; jika tidak cocok, jangan menautkan.
4. Sukses → refresh checklist, wallet/laporan dan reminder; paid saat target aktual terpenuhi, overdue tetap bila belum lunas dan lewat tempo. Partial untuk tagihan biasa PROPOSAL menunggu keputusan; UI dan API harus konsisten.
5. Koreksi/batal: pembayaran buatan tagihan membalik mutasi; pembayaran tertaut diputus tanpa otomatis menghapus transaksi manual. Jika perlu hapus transaksi manual, konfirmasi terpisah dan validasi sumber; perhitungan ulang. Tap ulang/idempotency, concurrent modification dan nominal unknown ditangani tanpa debit ganda.

```mermaid
flowchart TD
 A[Occurrence belum lunas] --> B{Metode pembayaran}
 B -- Baru --> C[Nominal aktual, tanggal, wallet]
 B -- Existing --> D[Pilih transaksi cocok]
 C --> E[Validasi dan commit atomik]
 D --> E
 E --> F{Berhasil?}
 F -- Tidak --> G[Pertahankan input, retry aman]
 F -- Ya --> H[Refresh saldo, status, laporan, reminder]
 H --> I{Sisa nol?}
 I -- Ya --> J[Lunas]
 I -- Tidak --> K[Belum lunas / sebagian / terlambat]
```

### MF-11 — Cicilan nominal berbeda dan pelunasan dini (M-65/66)
- Contoh 6 periode SPayLater: periode 1 Rp150.000, periode 2 Rp120.000, sisanya diisi sesuai tagihan aktual (jangan asumsikan jumlah). Tiap occurrence mempunyai no. ke-n, status dan nilai sendiri.
- Label '2/6' = periode ke-2 dari 6; tampilkan '1 dari 6 lunas' terpisah agar tidak ambigu. Setelah periode terakhir tiba, tidak menambah periode ke-7. Jadwal overall completed hanya jika semua kewajiban ditutup; tunggakan tetap ditemukan dan dapat dibayar. Histori completed tetap tersedia.
- Untuk installment terkait utang: bayar pokok sekali dari wallet, update loan + occurrence bersamaan; fee/bunga expense terpisah. Tidak ada expense pokok. Cicilan tidak terkait utang: klasifikasi sumber harus ditetapkan di TDD/PO, bukan otomatis semua pokok expense.
- Pelunasan dini → tampil seluruh kewajiban tersisa termasuk unknown → user konfirmasi nominal yang belum diketahui dan alokasi → review total → commit satu operasi dengan jejak alokasi per occurrence → status completed jika seluruh kewajiban ditutup. Pembatalan mengembalikan jadwal/status/saldo sesuai aturan domain, bukan hapus histori.

### MF-12 — Dashboard, report dan rekonsiliasi (M-10, M-70–73)
- Beranda → total saldo wallet aktual (label 'saat ini', termasuk saldo wallet arsip), income/expense bulan pilihan, utang/piutang tersisa, tagihan, transaksi terbaru, estimasi saldo bebas.
- Pilih bulan/tahun → refresh hanya komponen periodik; jangan menyebut saldo saat ini sebagai saldo historis. Estimasi saldo bebas = saldo aktual - kewajiban belum dibayar bulan berjalan; nilai negatif tetap tampil, unknown/tunggakan jelas; kebijakan memasukkan tunggakan ke rumus total perlu PO/TDD.
- Laporan → grafik distribusi expense per kategori → klik kategori → daftar terfilter; tren income/expense → bulan tertentu; rekonsiliasi menunjukkan perubahan kas karena income/expense, opening, transfer, pokok, adjustment. Data kosong tidak membagi nol.
- Income - expense != saldo aktual secara umum. Total wallet dan arus kas berasal dari backend; UI tidak menghitung saldo sendiri sebagai kebenaran.
- Hide balance menyembunyikan nominal di area ringkasan yang disepakati; scope rincian lain OPEN. Riwayat/angka contoh tidak di-hardcode.

### MF-13 — Pengingat (M-84)
- Pengaturan → reminder jatuh tempo utang/piutang/tagihan (H-3,H-1,H sesuai PRD), dan catat harian → toggle, pilih waktu, privasi nominal → izin notifikasi OS bila diperlukan → simpan dan schedule lokal.
- Izin ditolak → tampil status dan opsi pengaturan OS; fitur finansial tetap berfungsi. Tempo berubah/paid → reschedule/cancel; sinkronisasi dan logout membuang jadwal lama; deduplicate. Tanpa due date jangan schedule. Tap notifikasi buka sumber setelah guard; bila hilang/arsip, informasi aman/redirect. Tidak ada janji push real-time lintas perangkat.

### MF-14 — Preferensi, PIN, akun, pengumuman (M-08/11/82–86)
- Tema light/dark/system, bahasa Indonesia/Inggris, hide balance → preferensi tersimpan dan dipakai lagi setelah restart; format Rupiah konsisten. Bahasa default/usulan TDD.
- PIN optional → reauth sesuai kebutuhan → set 6 digit dan konfirmasi → pilih timeout; salah PIN rate-limited, reset dengan reauth. PIN bukan pengganti Firebase, hash/secure storage dan lifecycle disepakati TDD. Jangan tampilkan data sensitif pada lock screen; biometrik Future.
- Profil → logout konfirmasi → bersihkan sesi lokal/pengingat; hapus akun → tampil dampak dan kebijakan → reauth → konfirmasi destruktif → server lifecycle deletion/retensi sesuai kebijakan (OPEN) → blokir akses; failure recovery tidak meninggalkan identitas/data yatim. Jangan hardcode purge policy.
- Pengumuman aktif targeted → tampil di area yang ditentukan wireframe (usulan inbox/banner); detail → dismiss bila relevan. Tidak ada inbox messaging yang tidak ada di scope. Pengumuman expired tidak muncul.

## 4. Information Architecture — Super Admin Panel

Panel desktop-first responsif, usulan nama CAKAR Console. Sidebar group sebagai berikut. Tidak ada akun mobile yang dapat mengakses panel. Global filter/cari pengguna dan periode; perubahan harus menampilkan owner, konteks objek, alasan, preview dampak bila finansial, feedback dan audit. Admin tidak terikat entitlement user tetapi tidak boleh melangkahi domain rules/integritas.

```text
Admin login (terpisah)
└─ CAKAR Console
   ├─ Dashboard global
   ├─ Users
   │  └─ Detail user: identitas/status/plan, wallet, tx, kategori, merchant, loans, bills, preferensi
   ├─ Financial Data
   │  ├─ Wallets / Ledger / Transfers / Adjustments
   │  ├─ Transactions / Categories / Merchants
   │  ├─ Debts & Receivables / Payments
   │  └─ Bills / Schedules / Occurrences / Installments / Payments
   ├─ App Management
   │  ├─ Remote Config / Registration
   │  ├─ Maintenance
   │  ├─ App Versions
   │  ├─ Feature Flags
   │  └─ Announcements
   ├─ Plans & Entitlements
   │  ├─ Plans / Feature keys / Plan mapping & quota
   │  └─ User assignment / Override / Effective access
   ├─ Audit & Monitoring
   │  ├─ Audit access and changes
   │  └─ Health / Operational errors / Request ID
   └─ Admin Account / Logout
```

### 4.1 Screen inventory admin

| Screen ID | Halaman | Aksi | Requirement |
|---|---|---|---|
| A-00 | Login & session | Auth admin terpisah, logout | ADM-01 |
| A-10 | Dashboard | Global metric, filter user/periode, drill-down | ADM-02 |
| A-20 | User list | Search, status/plan, tambah | ADM-03 |
| A-21 | User detail/form | Lihat/ubah/provision/suspend/aktif/reset/hapus; preferensi dan relasi | ADM-03/04/09 |
| A-30 | Wallet list/detail/form | Owner, saldo, histori, create/archive/reactivate | ADM-04, WAL-01–05 |
| A-31 | Ledger/transfer/adjustment | Detail relasi, koreksi sumber | ADM-04, BR-01–04 |
| A-32 | Transactions | Global list/detail/create/edit/delete | ADM-04, TRX-01–03 |
| A-33 | Categories | Default/custom sesuai rules, edit/archive | ADM-04, TRX-04 |
| A-34 | Merchants | Cari merchant per user, koreksi melalui domain | ADM-04, TRX-05 |
| A-35 | Debt & receivable | Detail/create/correct/payment/history | ADM-04, DEB-01–04 |
| A-36 | Bill schedules | Create/edit/pause/end, histori | ADM-04, BIL-01–02/08 |
| A-37 | Occurrences/installment | Periode, audit, bayar/taut/koreksi/early payoff | ADM-04, BIL-03–09 |
| A-38 | Payment detail | Sumber, alokasi, reverse/correction | ADM-04, BR-03/09 |
| A-40 | Remote config | Key/value terdaftar, platform, registration, publish | ADM-05 |
| A-41 | Maintenance | On/off, pesan, periode opsional | ADM-06 |
| A-42 | Versions | Platform, min/latest, update URL, pesan | ADM-07 |
| A-43 | Flags | Feature key global/platform, on/off | ADM-08 |
| A-44 | Announcements | Draft/edit/preview/publish/archive, masa aktif | ADM-10 |
| A-50 | Plans | CRUD plan/status | ADM-09 |
| A-51 | Feature keys & mapping | Entitlement/kuota, mapping Free/Premium | ADM-09 |
| A-52 | User entitlement | Assignment/override/effective preview | ADM-09 |
| A-60 | Audit trail | Filter actor, entity/user, action, date; detail | ADM-11 |
| A-61 | Health/monitoring | Service/error/requests, diagnosis aman | ADM-12 |
| A-70 | Admin account | Profil, sesi/logout, keamanan | ADM-01 |
| A-90 | States | Forbidden, invalid, conflict, maintenance control, no result | BR-10/ADM-11 |

### 4.2 Admin flow
**AF-01 Login & dashboard**: A-00 → kredensial/sesi admin → rate limit dan validasi → A-10. Mobile token tidak dapat login. Dashboard global count/tren status akun, transaksi, wallet, loans, bills, versi/status config; filter periode/owner → detail terkait. Definisi active user 30 hari masih usulan. Tidak log token/password.

**AF-02 User lifecycle**: A-20 → search/filter → A-21 → identitas, status, entitlement, data keuangan. Tambah/provision via Firebase yang sah; edit data akun sesuai sumber otoritatif; reset via mekanisme aman (password tak dapat dibaca). Suspend/activate → review alasan dan user → commit → server gate pada aktivitas baru. Delete → dampak dan konfirmasi/reason → lifecycle terkoordinasi sesuai kebijakan retensi (OPEN). Semua perubahan sensitif audit dan dapat ditelusuri.

**AF-03 Global finance**: A-30–38 atau detail user → pilih owner yang jelas → pilih entitas → create/edit/transfer/adjust/payment/void/archive/restore bila sesuai. Tampilkan sebelum/sesudah, jumlah dan relasi, alasan koreksi/destruktif → validasi menggunakan service domain yang sama seperti mobile → commit atomik → audit actor admin + owner + target + metadata sebelum/sesudah relevan → refresh data admin dan mobile saat sync. Tidak boleh menghapus kaki ledger, edit saldo turunan, menandai paid tanpa pembayaran, atau memutus relasi sumber secara ilegal. Historic data tetap tersedia. Konflik concurrent → refresh dan review ulang. Admin memiliki akses global, termasuk fitur disabled untuk pemeliharaan sesuai domain, bukan bypass integritas.

**AF-04 Remote config**: A-40 → pilih key terdaftar dan global/platform → edit value/default/registration → validasi tipe/schema, preview perubahan dan dampak → publish → audit. Mobile baca saat startup/refresh; API enforce pendaftaran dan behavior yang didukung. Key bukan eksekusi kode bebas; tidak dapat menciptakan UI baru tanpa build. Rollback dengan perubahan config tervalidasi dan audit.

**AF-05 Maintenance**: A-41 → toggle, pesan, optional start/end → review kapan aktif → konfirmasi → publish → mobile bootstrap tampil maintenance dan API protected menolak operasi terlarang. Admin + bootstrap tetap dapat diakses; tidak ada data dihapus. Off → layanan normal & audit. Aturan scheduled interval/TDD; selalu tersedia cara pemulihan admin.

**AF-06 Version management**: A-42 → pilih platform Android (iOS architecture-ready) → min, latest, URL update, pesan → validasi format/version ordering min <= latest dan URL → publish. App < min: force update + protected API gate; min ≤ app < latest: optional; >= latest: normal. Jangan banding string leksikografis atau menyamakan display version dengan build number tanpa kontrak TDD. Jika konfigurasi salah, admin koreksi tanpa lockout admin.

**AF-07 Feature flags**: A-43 → feature key existing → platform/global → toggle preview users impacted → confirm → server enforce dan audit; mobile refresh mengikuti efektif akses, data lama tetap utuh. Flag nonaktif mengalahkan entitlement di mobile; admin berwenang operasi support tetap sesuai BR. Aturan read/history disabled feature OPEN.

**AF-08 Plans/entitlements**: A-50/51 → buat/ubah plan + mapping feature key dan quota opsional → preview → publish. A-52 → pilih user → assign plan/override → tampil effective result termasuk alasan flag/account blocking → confirm dan audit. Semua fitur MVP Free tanpa quota komersial saat personal launch. Plan lain schema ready, tidak ada transaksi uang, checkout atau billing. Client tidak mempercayai isPremium lokal atau menentukan hak akses sendiri. Jangan menghapus histori saat plan berubah.

**AF-09 Announcement**: A-44 → tulis pesan, periode aktif, targeting (global/platform/user usulan) → preview mobile → publish → active hanya dalam waktu dan target yang cocok → edit/archive → audit. Content tidak boleh eksekusi script arbitrary. Tidak menyisipkan fitur yang belum ada.

**AF-10 Audit & monitoring**: A-60 → filter actor, user, object, action/date → baca detail audit termasuk akses sensitif, alasan dan diff relevan; immutable melalui CRUD normal, tidak berisi rahasia. A-61 → status health/error dan request ID → drill-down diagnosis yang aman; recovery menggunakan action domain/config, bukan edit raw DB. Log gagal operasi bukan bukti transaksi sukses.

```mermaid
flowchart TD
 A[Admin login terpisah] --> B[Dashboard]
 B --> C[User atau financial data]
 B --> D[App config dan maintenance]
 B --> E[Plans dan entitlement]
 C --> F[Pilih owner dan objek]
 F --> G[Review dampak dan alasan]
 D --> G
 E --> G
 G --> H[Validasi domain dan commit]
 H --> I[Audit]
 I --> J[Refresh panel dan mobile saat sync]
 B --> K[Audit dan monitoring]
```

## 5. Matriks state lintas layar

| State | Perilaku mobile | Perilaku admin/API |
|---|---|---|
| Loading read | Skeleton/spinner, jangan tampilkan saldo palsu | Loading + filter tetap |
| Empty | CTA create pertama / tidak ada hasil dengan clear filter | Empty/detail no result |
| Validating/saving | Disable submit, field tetap, status proses | Idempotency dan transaksi atomik |
| Saved | Feedback jelas dan data server refresh | Audit sesuai action, read authoritative |
| Network fail/timeout | Pertahankan draft, retry aman; bila hasil tidak pasti cek server | No partial commit; korelasi request |
| Offline | Indikator, read cache bila disetujui desain; tidak mengaku save | Online-first usulan, no offline writes |
| Validation error | Label field spesifik, fokus ke error | Kode error & field mapping (TDD) |
| Conflict/stale | Refresh, review data dan konfirmasi kembali | Concurrency guard |
| Unauthenticated/expired | Reauth, protected data terkunci | 401-class; jangan bypass |
| Suspended/forbidden | Pesan aman/arah pemulihan | 403-class tanpa bocor data |
| Feature disabled | Sembunyikan/nonaktifkan aksi; aturan histori TBD | Server gate, data tidak terhapus |
| Maintenance/force update | Layar gate system, cek lagi / update | Backend enforcement, bootstrap/admin recovery |
| Destructive action | Konfirmasi dan dampak; draft tetap bila batal | Admin reason + audit; domain integrity |
| Unknown nominal | Tampilkan 'belum diketahui' terpisah dari Rp0 | Tidak asumsikan lunas/hitung angka palsu |

## 6. Lifecycle dan invariant untuk desain

| Objek | State/transisi | Invariant |
|---|---|---|
| Wallet | active → archived → reactivate (usulan) | Arsip tidak hilangkan saldo, tidak muncul picker baru |
| Kategori | active → archived | Histori tetap; tipe income/expense cocok |
| Transaksi manual | valid → corrected/voided | Efek ledger dihitung ulang; histori audit sesuai BR |
| Pinjaman | open / paid, partial dan overdue sesuai jumlah/tempo | Sisa pokok >= 0; pokok bukan income/expense |
| Bill occurrence | unpaid / partial / paid, overdue bila lewat dan belum lunas | Status dari pembayaran & due date, bukan centang kosong |
| Installment schedule | active/paused/ended/completed (state model proposal) | Batas periode; no completed jika tunggakan; histori ada |
| Account | unverified/active/suspended/deletion lifecycle | Auth server, ownership; deletion policy OPEN |
| Announcement | draft/published/active/expired/archived (proposal) | Hanya target aktif melihat |
| Entitlement | effective dari account/version/maintenance, flag, plan/override | API enforce; admin global tidak tunduk plan |

Overdue dapat menjadi indikator terpisah dari payment status agar partial-overdue tidak hilang; skema enum akhir TDD. Nominal unknown bukan zero. Report periode menggunakan tanggal efektif; total saldo bukan income minus expense. Semua ledger mutation dari user/admin harus lewat domain service, termasuk koreksi dan linked payment.

## 7. Traceability matrix — seluruh requirement PRD

| PRD | Screen/Flow | QA PRD terhubung |
|---|---|---|
| AUTH-01–04 | M-00–07/82/86, MF-01/14 | QA-01/17/25 |
| WAL-01–05 | M-40–44, MF-04–06 | QA-03–05/23 |
| TRX-01–05 | M-20–25/81, MF-02/03 | QA-03/06/15/23 |
| TRX-06 | M-22/23/21, admin detail | Foto opsional, private, retry tanpa duplikasi |
| DEB-01–04 | M-50–53, MF-07/08/11 | QA-07/08/14 |
| BIL-01–09 | M-60–66, MF-09–11 | QA-09–14 |
| REP-01–05 | M-10/70–73, MF-12 | QA-03/04/05/15 |
| REM-01–04 | M-84, MF-13 | QA-16 |
| UX-01–05 | Shell/M-30/83/85, MF-01/02/13/14 | QA-17/23, usability timing |
| ADM-01–03 | A-00/10/20/21, AF-01/02 | QA-01/02/17/25 |
| ADM-04 | A-30–38, AF-03 | QA-03–15/21/23 |
| ADM-05–08 | A-40–43, AF-04–07 | QA-18–20 |
| ADM-09–10 | A-44/50–52, AF-08/09 | QA-20, targeted announcement test |
| ADM-11–12 | A-60/61, AF-10 | QA-21/22 |
| BR-01–10, NFR-01–12 | Semua flow, state matrix, TDD | QA-01–25 termasuk QA-24 restore |
| E10 platform | Semua protected operations, config, entitlement | QA-01/02/18–22/24 |

Tambahan acceptance UI: scroll/filter tetap saat back, field opsional dapat dilewati, create category/wallet tidak menghilangkan draft, app lock menutupi data, tidak ada fake loading/success, quick entry rutin target median <=10 detik, semua tindakan admin owner terlihat jelas dan audit.

## 8. Decision register — resolved
Lihat 01-Product/Decision-Register.md dan 04-Architecture/ADR. Semua D-01–18 telah ditutup untuk baseline, kecuali verifikasi teknis/kelayakan eksternal sebagai gate. 
 
## 9. Handoff dan release gate
- Setiap task implementasi harus menyebut PRD ID, Screen ID, Flow ID, acceptance criteria, test dan keputusan terkait. Jika konflik: keputusan PO terbaru yang terdokumentasi → PRD business rules → IA/flow yang disetujui → approved visual → TDD/API contract; TDD tidak boleh diam-diam mengubah business rules.
- Sebelum coding modul keuangan: gunakan ADR-005/006 dan kontrak data/API/QA paket; tidak menebak. Backend dan admin berbagi domain service, Flutter consume API.
- Sebelum personal release: seluruh MVP end-to-end, QA-01–25 dan DoD PRD, tidak ada saldo discrepancy/bug kritis; APK Android device PO; security/backup/restore. Release publik butuh persetujuan PO, privacy/legal, store readiness.
- Next: Review IA/flows → wireframe seluruh screens (mobile/admin) → approved high-fidelity + interaction specs → TDD/ERD/OpenAPI + repo instructions final → backlog/QA test plan → implementasi.

## 10. Delta UI yang mengikat
- MF-02: setelah field wajib, opsional merchant/catatan/foto; kamera/galeri → preview → save transaksi dahulu → upload, retry terpisah. MF-03: detail preview/ganti/hapus foto tanpa posting baru. Admin detail audited.
- MF-02/03/12 dan semua flow lain: ikon semantik sesuai registry, pilihan custom di kategori, fallback untuk data legacy; label tetap tersedia.

## B02-R

MF-01 dan alur pemulihan sesi mengikuti [Addendum Mobile UX & Performance v1.1](../architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](../development/B02-R-PHASE-REVIEW.md).
