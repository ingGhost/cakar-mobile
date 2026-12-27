# Roadmap eksekusi CAKAR B00–B10

Dokumen ini identik di kedua repositori. Edit di backend lalu salin ke mobile dalam perubahan yang sama. [Urutan otoritas](DOCUMENTATION-AUTHORITY.md), [roadmap yang disetujui](Implementation-Roadmap.md) dan [backlog serta acceptances](Backlog-and-Traceability.csv) tetap berlaku. ID di sini mengatur urutan kerja, bukan menambah requirement. Status otoritatif dan bukti eksekusi ada di [DEVELOPMENT-STATUS.md](DEVELOPMENT-STATUS.md).

**Gate fase.** Selesaikan baris fase beserta bukti dan minta review sesuai [Review Gate](Review-Gate.md) serta ADR-017 sebelum membuka fase berikutnya. Dalam satu fase kerjakan tugas siap menurut urutan tabel. Jika satu tugas menunggu perangkat atau persetujuan, lanjutkan tugas independen dalam fase yang sama. Bagi tugas dua repo menjadi checkpoint backend dan mobile jika API menjadi prasyarat. Seluruh MVP harus selesai sebelum B10.

**DoD per baris.** Implementasi absah pada jalur normal, semua acceptance baris dan acceptance ID pada CSV tercakup, pemeriksaan repositori dan tes spesifik lulus, bukti/status/kontrak diperbarui, review keamanan dilakukan dan checkpoint lokal dicatat. Perangkat atau layanan yang belum diverifikasi tetap tercatat tertunda.

Backend = BE; mobile = MO. Dependensi pada `Gate Bxx` memerlukan penerimaan fase tersebut. Referensi angka ADR menunjuk berkas di indeks arsitektur; baseline rilis tetap ADR-015–017.

## B00 — Fondasi

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B00-001 | Awal | BE + MO | Roadmap fondasi · ADR 001–004, 015–017 | Audit dokumen, repository dan toolchain | Batas MVP, toolchain dan keputusan tercatat | Inspeksi versi dan dokumentasi | Terverifikasi; lihat status |
| B00-002 | B00-001 | MO | Roadmap fondasi · ADR 003, 015 | SDK Flutter dan Android native | Baseline Flutter, JDK dan SDK cocok; API min 26 dipisah dari target | Flutter doctor, versi, lisensi resmi | Terverifikasi; lihat status |
| B00-003 | B00-002 | BE | Roadmap fondasi · ADR 001–002, 007, 017 | Laravel, Filament tertutup, Vite dan smoke test | Panel fail-closed dan build lokal lulus | Pint, Composer, PHPUnit, build Vite | Terverifikasi; lihat status |
| B00-004 | B00-003 | MO | Roadmap fondasi · ADR 003, 007, 017 | Scaffold Android, empat flavor, MVVM dan konfigurasi | Empat ID flavor dapat diinstal bersamaan dan diluncurkan; tanpa Firebase aktif | Dart format, analyze, widget/unit, APK dan uji berdampingan | Terverifikasi; lihat status |
| B00-005 | B00-004 | BE + MO | Roadmap fondasi · ADR 016–017 | Dokumentasi versi, traceability dan checkpoint Git | Dua repo, status dan referensi dapat ditelusuri | Review diff, lockfile, smoke | Terverifikasi; lihat status |
| B00-006 | B00-005 | BE | Roadmap fondasi · ADR 004–006, 013, 017 | Relasi PostgreSQL, ledger dan grants | 41 migrasi; katalog cocok; role terisolasi | Suite PostgreSQL, rollback hanya test, status lokal | Terverifikasi; lihat status |
| B00-007 | B00-004; B00-005 | MO | UX-01; CR-002; token dan kontrak desain · ADR 003, 017 | Theme dan tipografi lokal, adapter Lucide, komponen primitif, ARB id/en | Starter memakai tema, komponen dan label semantik; semua key registry valid | Widget tema/skala/locale, tes registry, build dan device | Emulator lulus; uji fisik B00 dikecualikan |
| B00-008 | B00-005; B00-006 | BE + MO | OpenAPI dan snapshot · ADR 008, 017 | Validasi OAS/fixtures, aturan versi dan sinkronisasi snapshot | Semua operasi yang disetujui unik dan snapshot cocok dengan sumber | Lint OpenAPI, validasi contoh dan bukti hash | Terverifikasi lokal |
| B00-009 | B00-006; B00-007; B00-008 | BE + MO | Review Gate · ADR 015–017 | Konsolidasikan bukti fondasi, kontrak, dan smoke lintas repo | Tinjau tes tertunda termasuk bukti Android dan penyedia untuk tahap berikutnya | Matriks bukti; build dasar; analisis statis; verifikasi gate arsitek/PO | PO mengizinkan B01 lokal; review akhir B00-006 tertunda |
## B01 — Identitas dan kontrol aplikasi

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B01-001 | Kelanjutan B00 diizinkan PO | BE | ADM-01 (fondasi) · ADR 007, 009–010, 013, 017 | Fondasi guard Super Admin terpisah dan MFA sesuai ADR; tetap tertutup sampai verifikasi | Sesi admin terpisah, autentikasi ulang untuk aksi sensitif | Feature auth dan ACL, uji MFA negatif dan recovery PostgreSQL | Login sintetis/MFA dan recovery lulus di PostgreSQL; Console terkunci |
| B01-002 | B01-001 | BE + MO | AUTH-01, AUTH-02 · ADR 007, 009–010, 013, 017 | Integrasi Firebase, provisioning token dan profil | Sesi invalid atau email belum terverifikasi tidak membuka data privat | Feature token/owner, widget auth, Android sesi | Firebase Development/API dan login Auth Emulator API 26 lulus; APK dev dibangun |
| B01-003 | B01-002 | BE + MO | ADM-05, ADM-06, ADM-07, ADM-08, ADM-09 · ADR 007, 009–010, 013, 017 | Seed katalog/plans dan kontrol config, maintenance, versi serta entitlement | Gating server dan status mobile menerapkan keputusan D-08/D-11 | Feature precedence dan kontrak, widget status | Pengelolaan paket, penugasan, override dan guard kuota lulus uji terisolasi; guard dipasang di operasi dompet B02 |
| B01-004 | B01-003 | BE + MO | AUTH-04 · ADR 007, 009–010, 013, 017 | Onboarding dan kategori awal; siapkan entry point wallet B02 | Provisioning ulang tidak menggandakan data; alur pencatatan diverifikasi kembali di B03 | Provisioning idempoten dan widget resume | Provisioning API idempoten lulus; onboarding lanjutan terbuka |
| B01-005 | B01-004 | BE + MO | AUTH-03 · ADR 007, 009–010, 013, 017 | Konfirmasi, autentikasi ulang, pencabutan akses dan alur purge | Retry purge aman; penutupan tidak memberi akses kembali | Queue retry, feature auth, integrasi data/media saat layanan disetujui | HTTP dan purge sintetis lulus; role request, provider nyata dan restore tertunda |
## B02 — Ledger dan dompet

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B02-001 | Gate B01 | BE | BR-01, BR-02, BR-03, BR-04, BR-05, BR-06, BR-07, BR-08, BR-09, BR-10 · ADR 004–008, 017 | Command posting/reversal, klasifikasi, idempotensi, otorisasi dan rekonsiliasi; integrasikan rule lintas fitur pada fase pemiliknya | Constraint dan command konsisten; proyeksi eksak, tidak ada posting parsial | Unit finansial, PostgreSQL commit/rollback, konkurensi dan tenant negatif | Lulus PostgreSQL dan di-merge ke development |
| B02-002 | B02-001 | BE + MO | WAL-01, WAL-02, WAL-05 · ADR 004–008, 017 | Dompet, saldo awal, detail dan arsip/restore | Saldo server; arsip aman untuk histori | Feature, integrasi PG dan widget picker | API, Console dan Android API 26 lulus |
| B02-003 | B02-002 | BE + MO | WAL-03, WAL-04 · ADR 004–008, 017 | Transfer, biaya dan adjustment dengan koreksi | Tidak dihitung sebagai income/expense biasa; efek atomik | Races, dua kaki, biaya, reversal dan device | REST, Console dan Android API 26 lulus; baseline lokal pulih di B02-R |
### B02-R — Phase Review & Mobile Foundation Hardening

B02-R-01–06 harus ditinjau sebelum B03. Lihat [addendum](../architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md), [prompt eksekusi](START-PROMPT-B02-R.md) dan [hasil review](B02-R-PHASE-REVIEW.md).

## B03 — Transaksi dan bukti

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B03-001 | Gate B02 | BE + MO | TRX-04, TRX-05, UX-06 · ADR 005–008, 012–013, 017; CR-001/002 | Kategori dan merchant per owner, picker dan semantic icons | Key registry tervalidasi; item arsip tetap tampil di histori | Policy, kontrak, widget picker dan fallback | Implementasi selesai, QA perangkat B09 |
| B03-002 | B03-001 | BE + MO | TRX-01, TRX-02, TRX-03 · ADR 005–008, 012–013, 017; CR-001/002 | Posting manual, riwayat/date filter, koreksi sumber dan pembatalan | Satu sumber per posting; linked source lewat alur pemilik; selesai verifikasi onboarding AUTH-04 | PG racy retry, effective date, widget dan Android end-to-end | Implementasi selesai, QA perangkat B09 |
| B03-003 | B03-002 | BE + MO | TRX-06 · ADR 005–008, 012–013, 017; CR-001/002 | Bukti foto opsional R2, hapus dan retry independen | Kegagalan upload tidak membatalkan transaksi; akses objek privat | Uji MIME/ukuran/ACL/retry, perangkat picker dan service test berizin | Implementasi selesai, QA perangkat B09 |
## B04 — Utang dan piutang

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B04-001 | Gate B03 | BE + MO | DEB-01, DEB-03 · ADR 005–008, 017 | Buat saldo utang/piutang dan histori | Opening tanpa kas atau origin transaksi sesuai aturan; saldo diturunkan | PG owner/klasifikasi, widget histori | Implementasi selesai, QA perangkat B09 |
| B04-002 | B04-001 | BE + MO | DEB-02, DEB-04 · ADR 005–008, 017 | Cicilan, biaya, pelunasan dan koreksi atomik | Cegah overpayment dan batalkan lewat reversal sumber | PG konkurensi dan rollback, Android partial/paid | Implementasi selesai, QA perangkat B09 |
## B05 — Tagihan dan jadwal

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B05-001 | Gate B04 | BE + MO | BIL-01, BIL-02, BIL-03, BIL-05, BIL-09 · ADR 005–008, 011, 017 | Template, occurrence, cicilan terbatas, nominal dinamis dan checklist | Generator idempoten; estimasi dan unknown berbeda; state diturunkan | PG period/month edge dan race scheduler, widget filter | Implementasi selesai, QA perangkat B09 |
| B05-002 | B05-001 | BE + MO | BIL-04, BIL-07 · ADR 005–008, 011, 017 | Pembayaran langsung/link dan integrasi utang | Alokasi tepat dan tanpa expense duplikat | PG lock/race, integrasi lintas domain dan Android | Implementasi selesai, QA perangkat B09 |
| B05-003 | B05-002 | BE + MO | BIL-06, BIL-08 · ADR 005–008, 011, 017 | Pelunasan dini, koreksi, lifecycle dan unlink | Snapshot atomik, histori dan tunggakan utuh, periode eligible diperbarui, konflik revisi aman | PG reversal dan cumulative allocation, widget konfirmasi | Implementasi selesai, QA perangkat B09 |
## B06 — Dashboard dan laporan

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B06-001 | Gate B05 | BE + MO | REP-01, REP-02 · ADR 005–006, 008, 017 | Dashboard periode, saldo kini dan estimasi bebas | Unknown/overdue eksplisit, saldo kini terpisah dari periode | Unit formula, PG effective_date, widget state | Implementasi selesai, QA perangkat B09 |
| B06-002 | B06-001 | BE + MO | REP-03, REP-04, REP-05 · ADR 005–006, 008, 017 | Grafik kategori, tren/filter dan rekonsiliasi | Drilldown cocok dengan angka dan alternatif aksesibel | Rekonsiliasi fixture lintas domain, zona waktu, widget/Android | Implementasi selesai, QA perangkat B09 |
## B07 — UX mobile dan pengingat

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B07-001 | Gate B06 | MO | UX-01, UX-02, UX-03, UX-04, UX-05 · ADR 003, 011, 013, 017 | Integrasikan navigasi, Catat, suggestion, tema/bahasa dan app lock | Seluruh screen terkait berfungsi; jumlah tersembunyi juga tidak tampil di semantics | Widget route, locale, scaling, privacy, Android lock | Implementasi selesai, QA perangkat B09 |
| B07-002 | B07-001 | BE + MO | REM-01, REM-02, REM-03, REM-04 · ADR 003, 011, 013, 017 | Preferensi dan notifikasi lokal jatuh tempo/harian | Jadwal pulih dan permission denial aman; konten privat | Unit scheduler, preference contract, device reboot/timezone | Implementasi selesai, QA perangkat B09 |
## B08 — Super Admin Console

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B08-001 | Gate B07 | BE | ADM-01, ADM-02 · ADR 001–002, 007, 010–011, 013–014, 017 | Aktifkan alur admin ber-MFA yang terverifikasi dan dashboard global | Guard fail-closed; angka global dari query yang terotorisasi | MFA/session feature, audit, UI keyboard | PostgreSQL dan MFA lulus, review keyboard tertunda |
| B08-002 | B08-001 | BE | ADM-03, ADM-04 · ADR 001–002, 007, 010–011, 013–014, 017 | User management dan finansial global lewat command domain | Owner eksplisit; koreksi dengan alasan dan audit, tanpa direct CRUD ledger | Policy tenant, PG command parity, UI review | Lulus uji terisolasi, aktivasi dan UI nyata tertunda |
| B08-003 | B08-002 | BE + MO | ADM-10, ADM-11, ADM-12 · ADR 001–002, 007, 010–011, 013–014, 017 | Announcement publish/preview, audit, job health dan monitoring | Konfigurasi invalid tidak menimpa yang aktif; log teredaksi | Feature, job/retry, tes mobile announcement dan dashboard | Uji terisolasi lulus, verifikasi UI dan operasional menyusul |
## B09 — Hardening dan kesiapan rilis

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B09-001 | Gate B08 | BE + MO | NFR-01, NFR-02, NFR-03, NFR-07 · ADR 013–017 | Uji keamanan, privasi, failure mode dan konsistensi lintas sistem | Matriks negatif, purge, race dan offline memenuhi baseline | PostgreSQL, HTTP retries, uji device offline dan privacy | Verifikasi terisolasi lulus sebagian, gate terbuka |
| B09-002 | B09-001 | BE + MO | NFR-04, NFR-05, NFR-06, NFR-08, NFR-09 · ADR 013–017 | Uji budget kinerja/reliabilitas, aksesibilitas dan kompatibilitas | Ambang QA terukur pada konfigurasi dan perangkat yang disetujui | Load dengan data sintetis, API 26 dan target device, TalkBack | Bukti API 26/37 dan aksesibilitas widget tersedia, gate terbuka |
| B09-003 | B09-002 | BE + MO | NFR-10, NFR-11, NFR-12 · ADR 013–017 | Runbook remote Docker Compose manual, observability dan restore drill | Restore terisolasi bisa merekonsiliasi jurnal; seluruh QA MVP ditinjau | Restore drill terotorisasi, smoke deploy lingkungan yang disetujui, matriks QA | Restore dan smoke lokal lulus, replay serta kesiapan remote terbuka |
## B10 — Rilis personal

| ID | Dependensi | Repo | Requirement / ADR | Implementasi | Acceptance tambahan | Tes wajib | Status baseline |
|---|---|---|---|---|---|---|---|
| B10-001 | Gate B09 | BE + MO |  · ADR 015–017 | Siapkan kandidat signed Android dan rilis manual setelah approval | Semua fitur dan QA sebelumnya diterima; sign-off PO pada perangkat target | Verifikasi artefak, upgrade/install, smoke device dan checklist rilis | Antre |

## Di luar MVP

Rujuk bagian Future pada [Implementation-Roadmap.md](Implementation-Roadmap.md). Kelompok keluarga, iOS, OCR, siklus kustom, pembayaran premium, penulisan offline, integrasi bank dan CI/CD tidak menjadi task MVP. Rilis publik memerlukan keputusan terpisah.

Traceability baseline: 77 baris backlog, SHA-256 `f8e82e64758c03634181183ca655fc164e1b361f5d53216e1702fb5454ed4032`.
