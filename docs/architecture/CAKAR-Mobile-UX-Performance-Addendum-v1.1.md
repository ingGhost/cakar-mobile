# CAKAR — Mobile UX & Performance Addendum v1.1

**Tanggal:** 27 Desember 2026 · **Owner:** Product Owner CAKAR  
**Status:** Addendum untuk review dan persetujuan PO; berlaku sebagai instruksi implementasi setelah disetujui.  
**Baseline:** CAKAR Master Product Package v1.0 (PRD v1.1, IA v1.1, Design System, ADR-003/007/008/010/013/017, QA Plan dan roadmap).  
**Checkpoint:** B02 Phase Review & Mobile Foundation Hardening (B02-R), sebelum B03.

## 1. Tujuan, cakupan dan kedudukan

Aplikasi Android local harus dapat digunakan secara normal dari cold launch, autentikasi, pemulihan sesi, onboarding sampai alur wallet/ledger/mutasi yang sudah menjadi scope B02. Aplikasi tidak boleh berhenti di starter screen tanpa informasi pemulihan. Performa, loading dan error states harus konsisten untuk fitur yang sudah dibuat dan menjadi standar bagi modul berikutnya.

Addendum ini memperjelas AUTH-01/02/04, ADM-05–09, UX-01, NFR-05/06/07/08/09/11, WAL/BR yang terkait B02. Tidak mengganti keputusan PO, aturan ledger, kontrak API yang sudah disetujui, brand assets atau urutan roadmap. Bila bertentangan dengan keputusan PO/ADR terbaru, hentikan bagian yang konflik dan ajukan keputusan; jangan menebak.

**Termasuk sekarang:** M-00–07, M-90, logout/session lifecycle (M-82), shell/landing yang benar-benar dapat diakses, M-40–44 dan wallet history sejauh telah menjadi scope B02, integrasi design system serta standar reusable untuk loading/pagination. Regression untuk M-08 bila PIN sudah diimplementasikan; implementasi PIN penuh tetap B07. Dashboard/landing B02 boleh menampilkan ringkasan wallet yang sudah tersedia melalui API B02, tanpa angka rekaan; dashboard analitik final tetap B06.  
**Tidak termasuk:** input income/expense, general transaction history, merchant, kategori lanjutan, foto struk (B03); debt/bill, full reports, seluruh UX B07, fitur Future, release produksi.

## 2. Konteks review (berdasarkan laporan PO, belum diaudit ulang)

- B02-001 ledger, B02-002 wallet, B02-003 transfer/adjustment telah di-merge ke branch development; backend 8317a83, mobile b83ada6. main tidak diubah.
- Dilaporkan lulus: Laravel 33 tes/149 assertion; PostgreSQL 15 tes/283 assertion; Flutter 11 tes; dua skenario Android API26 dengan Firebase Auth Emulator, Laravel dan cakar_test. APK debug local biasa berhasil dibangun.
- Saat PO menjalankan mobile, tampil kartu CAKAR — Daily Finance Tracker saja. Ini belum membuktikan penyebab; starter route, bootstrap, flavor, atau instalasi APK lama harus dibedakan melalui log dan jalur eksekusi.
- cakar_local tertahan: migrator ditolak sebelum perubahan skema; hanya cakar.migrations milik admin_cdc teramati, wallets/transactions belum ditemukan. Migrasi ke-44 dilaporkan lulus di cakar_test. Recovery baseline local menunggu keputusan PO.
- B01 masih memiliki verifikasi HTTPS Development, Firebase/R2 purge, dan restore yang tertunda. Jangan menghapus catatan itu atau mengklaim seluruh B01 lulus. devtools_options.yaml untracked di mobile: pertahankan kecuali PO meminta perubahan.

## 3. Kontrak UX startup, auth dan routing (UXP-01)

### 3.1 Native launch screen dan Flutter splash (M-00)

Native Android launch menggunakan brand mark CAKAR yang resmi, background token sesuai tema/platform, termasuk Android API26 dan Android 12+; gunakan aset lokal, bukan ikon wallet generik atau gambar dari jaringan. Native splash hanya menjembatani proses render awal; Flutter bootstrap menampilkan progress riil, status yang dapat dipahami dan akses retry jika gagal. Tidak boleh ada timer dekoratif yang menahan pengguna atau halaman start statis permanen.

Gunakan GoRouter sebagai sumber navigasi dan Riverpod sebagai sumber status bootstrap/auth; state eksplisit: initializing, checkingConfig, maintenance, forceUpdate, signedOut, unverified, provisioning, suspended/denied, onboardingRequired, locked (jika tersedia), ready, offline/recoverableError. Optional update merupakan notice yang dapat ditunda, tidak menggantikan state autentikasi. Render route sesuai status, lindungi deep link, cegah redirect loop, race, stale result dan duplicate bootstrap; jangan tampilkan layar privat selama keputusan belum sah.

### 3.2 Urutan keputusan cold launch

1. Render native launch → Flutter M-00. Validasi flavor dan konfigurasi wajib; inisialisasi dependency minimum. Ambil public app-config menurut OpenAPI aktual dengan header platform/build. Restore status Firebase tanpa membocorkan data privat.
2. Gate konfigurasi: config gagal/timeout → M-90 offline/service unavailable + Coba lagi; jangan menganggap gate off. Maintenance → M-01; jika bukan maintenance dan build di bawah minimum → M-02 wajib; optional update boleh ditunda. Public bootstrap harus tersedia meskipun maintenance/versi lama.
3. Jika tidak ada sesi valid → M-03. Jika ada, verifikasi Firebase/token dan status akun Laravel; email belum verified → M-05; token expired yang tidak dapat direfresh → login ulang; suspended/denied → pesan aman, logout/support sesuai kontrak. Registration off hanya melarang aktivasi baru, bukan login akun lama.
4. Provision profile secara idempotent sesuai kontrak aktual; jangan membuat ulang user/default data saat retry. Ambil profile dan entitlements sesuai kebutuhan, cek onboarding dan PIN bila aktif/tersedia. Jangan membuka data privat sebelum guard selesai.
5. User baru → M-07; user eligible → landing B02 yang nyata dan wallet (M-40–44). Jika onboarding belum selesai ikuti kebijakan PO yang berlaku; jangan memaksa atau melewati keputusan. Navigasi ke modul belum tersedia harus dinyatakan belum tersedia, bukan angka dummy atau fake success.
6. Logout/change account: batalkan/abaikan request lama, clear cache account-scoped dan history stack privat; kembali M-03 setelah gate publik. Resume: refresh config sesuai ADR-010 (foreground/resume/gate error dan interval yang berlaku), session/entitlement sesuai kontrak. Gate server tetap otoritatif. Tidak ada protected data di balik lock, maintenance atau force update.

### 3.3 Batas waktu, error dan pemulihan (UXP-02)

Usulan standar awal yang perlu diukur: Dio connect timeout 5 detik, receive timeout 10 detik, batas total satu percobaan bootstrap 15 detik (termasuk init/session/config yang blocking; boleh dituning melalui perubahan terdokumentasi). Timeout tampilkan status yang jujur dan aksi retry; jika task lama selesai setelah timeout, abaikan hasil stale. Retry single-flight; tidak ada endless spinner atau infinite retry. Jangan tambahkan network blocking task non-kritis ke splash. Error konfigurasi local tunjukkan petunjuk aman bagi developer tanpa secret/stack trace; release gunakan pesan yang mudah dimengerti. Tampilkan request ID bila tersedia. Refresh token secara terkontrol; tidak ada retry otomatis tak terbatas.

### 3.4 Auth UX (UXP-03)

M-03 email/password, validasi inline, toggle visibility, pending state, Daftar dan Lupa password. M-04 register, M-05 verify/resend (rate limit), M-06 reset dengan respons generik; M-07 onboarding nyata. Ikuti daftar layar dan kontrak, tidak ada guest/social login baru. Keyboard tidak menutupi action, aksesibilitas dan localizations EN/ID mengikuti baseline. Gunakan Firebase Auth hanya pada environment yang ditentukan; tidak ada logging password, ID token, PIN atau service credentials.

## 4. Standar loading dan performa lintas fitur

| ID | Aturan wajib |
|---|---|
| UXP-04 Startup minimum | Config/session/gate yang diperlukan saja; dashboard/lists/detail/report bukan dependency splash. Public config hanya data publik. Authenticated data fetch sesudah guard. |
| UXP-05 On-demand fetch | Query feature ketika halaman diperlukan; hindari fetch semua tab saat startup. Riverpod controller/repository explicit lifecycle, parameter owner/filter; single-flight untuk query sama, abaikan response lama pada filter/owner berubah. Preserve scroll/filter ketika kembali jika aman. |
| UXP-06 Pagination | Ikuti ADR-008 dan kontrak actual per collection. Default per_page=20, max 100; cursor untuk transaksi/activity dengan urutan stabil, offset jika kontrak list kecil memerlukannya. Infinite scroll/load more, hentikan pada has_more=false atau terminal cursor. Jangan fetch semua halaman sebagai default. ListView.builder/SliverList atau equivalent untuk lazy rendering. |
| UXP-07 Loading state | Initial load: skeleton sesuai layout, tidak menampilkan saldo palsu. Refresh: data server sebelumnya tetap terlihat jika masih sah dan diberi indikasi refresh/stale; next page: footer progress; error next page: retry di footer dengan rows yang sah tetap ada. Pisahkan loading, empty, no results, offline, forbidden, error dan conflict. |
| UXP-08 Cache & invalidation | In-memory account-scoped saja untuk data privat; tidak menyimpan histori finansial offline. Clear/mask pada logout/account switch/lock sesuai ADR; stale read-only setelah bootstrap online sesuai ADR-010. Invalidasi targeted list/detail/balance setelah commit server; pull-to-refresh reset cursor dan query. Jangan concatenate duplicate ID. |
| UXP-09 Safe writes | Disable submit ganda dan pertahankan draft saat error. Saldo/status hanya server-confirmed. Timeout hasil tidak pasti → rekonsiliasi dan reuse idempotency key logical operation; tidak membuat posting optimistis, offline queue atau replay buta. |
| UXP-10 Visual consistency | Pakai token, brand mark asli, Manrope/Inter, graphite/teal, light/dark, semantic icons dan accessible labels. Loading/error/empty komponent reusable M-90. Touch target min 48 sesuai desain, text scale, kontras, keyboard, reduced motion. |
| UXP-11 Observability | Sanitized log per stage dan duration, route transition, environment/build, status/error code/request ID; tanpa token/email penuh, nomor saldo personal mentah atau data user nyata. |

Untuk B02: implementasikan lazy loading pada wallet/history atau koleksi yang memang didukung saat ini, sesuai kontrak aktual. Bila endpoint wallet kecil tidak mempunyai pagination, jangan membuat response/cursor palsu atau perubahan API breaking; gunakan lazy rendering dan catat gap kontrak/risiko. General history (M-20) dan photo lazy loading diterapkan di B03; laporan filter-driven di B06. B03+ wajib mengikuti standar ini.

## 5. Ukuran keberhasilan dan bukti

Usulan target engineering awal (bukan SLA produksi): startup cold healthy dari activity launch sampai layar actionable ≤3 detik median, p95 ≤5 detik; ukur setidaknya 20 cold launches pada perangkat/AVD API26 dengan environment, koneksi, cache, tipe build dan kondisi uji dicatat. Jika resource terbatas laporkan jumlah aktual dan target yang belum terverifikasi; jangan menyamakan APK debug dengan release profile. Existing NFR-05 p95 API utama ≤800 ms dan dashboard ≤2 detik tetap berlaku pada scope/fase yang sesuai. Tidak ada infinite loading; semua fail state memiliki exit/retry. Catat request count sebelum/sesudah, contoh startup tidak fetch fitur belum dikunjungi, pagination satu request per cursor, dan tidak memuat semua histori. Ukur tanpa data pribadi; bila target meleset, profiling dan defect disposition sebelum gate.

## 6. QA dan acceptance matrix (tambahan QA Plan)

| Case | Skenario | Expected / bukti |
|---|---|---|
| B02-R-Q01 | Install/launch APK local biasa pada AVD API26, fresh install test profile | Artifact SHA/build/flavor benar; native splash → bootstrap → actionable login atau alasan block konkret. Screenshot/log/screen recording. Bukan hanya test entrypoint. |
| B02-R-Q02 | Local HTTP/API routing/Firebase setup sesuai kebijakan nonprod yang sudah disetujui | Koneksi normal; konfigurasi salah tidak hang; tidak ada override global cleartext/TLS atau secret di APK. Jika belum ada izin/credentials, BLOCKED. |
| B02-R-Q03 | Backend mati, offline, config failure/timeout, retry setelah sehat | M-90 dan recovery; tidak bypass gate, tidak terlihat data privat, satu bootstrap per retry. |
| B02-R-Q04 | Fresh auth, invalid credential, registration toggle, verification, forgot password | Route dan pesan sesuai status; verifikasi/pemulihan menggunakan test environment; login lama tidak ditutup oleh registration off. |
| B02-R-Q05 | Valid session, cold relaunch, expiry/revocation, logout/account switch | Restore tanpa login ulang ketika sah; forced reauth bila invalid; tak ada private data/route/cache antar owner; deep link guarded. |
| B02-R-Q06 | Maintenance dan minimum/latest version | Maintenance prioritas; forced update tidak bypass; optional bisa ditunda; backend enforce; public config tetap bisa diakses. |
| B02-R-Q07 | User eligible onboarding dan wallet list/form/detail | Flow M-07 → shell/landing → M-40/41/42, data autentik, empty/loading/error sesuai desain. |
| B02-R-Q08 | Multiple wallets, history/scroll/filter/refresh, perubahan cepat dan network fail | Lazy rendering/fetch, no duplicate/skipped items untuk dataset stabil, cursor stop sesuai contract, refresh benar, filter change membatalkan/abaikan stale response dan retry aman. |
| B02-R-Q09 | Opening balance, correction, archive/restore/quota, transfer+fee, adjustment preview/confirm/correction/cancel | Server-confirmed exact rupiah; ledger balanced; no fake optimistic values; owner isolate; Console shares domain command dengan reauth. |
| B02-R-Q10 | Historical correction sebelum adjustment, target lama dan delta ledger, idempotency/reversal/rollback/concurrency | Konfirmasi balance_target tetap terpisah dari delta; posting lama tidak otomatis berubah; koreksi hanya via domain command/rules yang disetujui; tes non-regression QA-28c dan test PG aktual. |
| B02-R-Q11 | Light/dark, ID/EN, keyboard, screen comparison | Approved visual baseline + CR icon/receipt applicable; no mock amounts; UI states konsisten dan tidak overflow; smoke accessibility. |
| B02-R-Q12 | Safe local baseline & migrations, rerun suites | Metadata owner/role/schema/migration benar; migrations tidak destructive; backend PostgreSQL, Laravel, contract checks, Flutter analyze/tests, actual app run evidence. |
| B02-R-Q13 | Startup timing dan request count | Laporkan hasil ukur UXP-04–11, target §5 serta dev/profiling caveat. |

Status per case: PASS / FAIL / BLOCKED / NOT RUN / N/A (alasan, scope, evidence). Record environment, revision, command, test result, commit SHA, APK hash, sanitized screenshot/log, defect severity, owner, remediation/retest. Gunakan fixture nonprod; tidak menghapus data pengguna. Test emulator + test DB tidak menggantikan Q01 local normal.

## 7. Local DB recovery and privilege boundary (B02-R-DB)

Audit read-only terlebih dahulu: current database/user, PostgreSQL version, search_path, schema/table owners, effective privileges, migrations metadata/history dan tabel actual. Bedakan admin_cdc, migrator yang sah, cakar_local runtime dan cakar_test runtime. Cek apakah salah database/schema, baseline belum dipasang atau migration tracking tidak konsisten. Jangan menjalankan migrate:fresh, reset/rollback, drop/truncate, edit manual migration history, grant luas, change owner atau seed destructive.

Jika baseline perlu dipulihkan, minta persetujuan PO/DBA dengan bukti diagnosis, pilihan recovery (termasuk baseline bersih terisolasi jika sesuai), target spesifik, backup terverifikasi dan rollback/restore plan, daftar minimum privilege serta verifikasi setelahnya. Jangan mengubah cakar_local sebelum keputusan; migrasi harus lewat migrator yang sah, bukan runtime app. Boleh meneruskan perbaikan mobile dan test isolated cakar_test yang sudah diotorisasi selama blocker local dilaporkan. Jangan membuat fallback diam-diam dari local ke test.

Keputusan adjustment sebelumnya dibatasi UPDATE pada cakar_test.transactions.balance_target untuk cakar_test_app; tidak menjadikan izin ke cakar_local atau akses mengubah posting jurnal. Kolom aditif nullable kompatibel data lama; tidak mengisi target lama dengan nilai yang ditebak. Periksa grant aktual secara read-only, jangan grant baru tanpa PO/DBA. Koreksi ledger tetap atomic, idempotent, audited via command, bukan SQL langsung.

## 8. Gate B02-R sebelum B03

| Task | Owner execution | Gate |
|---|---|---|
| B02-R-01 | Audit actual two repos, installed APK, local flavor path, DB metadata | Root cause + evidence dan daftar verified gaps. |
| B02-R-02 | Perbaiki native splash/bootstrap/auth/routing/error states | Q01–Q07 dan Q11 lulus untuk scope B01/B02; tidak menutupi blocker dengan stub. |
| B02-R-03 | Loading/pagination/performance & reusable components | Q08, Q13 + tests; standar B03+ tercatat. |
| B02-R-04 | Regression wallet/ledger/mutation & Console | Q09–Q10, existing suites; adjustment target preservation. |
| B02-R-05 | Local baseline recovery approval + validation | Q12, local run nyata; bila menunggu PO tandai BLOCKED. |
| B02-R-06 | Phase report + PO review | Evidence lengkap, blocker & known deferred B01 disposition, no critical/high issue, keputusan tertulis PO. |

B02-R PASS hanya jika local ordinary app benar-benar berjalan, regression lulus, local baseline terverifikasi, relevant acceptance lulus dan PO menyetujui. Jika B01 item lain (HTTPS Development, Firebase/R2 purge, restore) belum dapat diverifikasi, tulis status, alasan, owner/next action dan minta PO menentukan apakah gate tetap ditahan atau ada deferral spesifik; jangan mengklaim PASS seluruh B01. B03 hanya setelah explicit PO go-ahead. Tidak otomatis merge, push, deploy atau release; ikuti workflow Git PO.

## 9. Cara memasukkan addendum ke baseline

Simpan file ini sebagai 04-Architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md di paket dokumentasi yang dipakai kedua repositori. Tambahkan rujukan (bukan ganti baseline) di PRD NFR, TDD bootstrap, Design System (M-00/M-90), IA MF-01, QA Plan dan Roadmap di antara B02/B03; tautkan di AGENTS-mobile.md dan START-PROMPT untuk B02-R. Gunakan UXP-01–11 dan B02-R-Q01–13 dalam traceability. Perubahan canonical docs di repo harus dilakukan bersama source yang relevan, dengan changelog, review dan contract snapshot yang konsisten. Tidak mengubah manifest/arsip master lama diam-diam; ini addendum terpisah.
