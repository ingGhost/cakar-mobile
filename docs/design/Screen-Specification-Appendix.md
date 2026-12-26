**Revision 1.1 overlay:** CR-001/002 delta, icon-registry.json and screen-contracts.json are authoritative; old OPEN references resolved in 01-Product/Decision-Register.md. Historical visual values are dummy.

# CAKAR — Screen Specification Appendix v1.0
71 layar; 46 mobile + 25 web. * = field wajib sesuai konteks pada rancangan; kebijakan OPEN dari IA tetap menunggu keputusan. Rute menggunakan ID logis, bukan nama endpoint.

## Mobile — Flutter
### M-00 — Splash / bootstrap
- Requirement: ADM-05–09, AUTH-02 • Flow MF-01
- Layout: guard • Komponen C02, C03, C04, C10, C14, C15
- Field / konteks: No input; config and session bootstrap
- Interaksi dan acceptance: Cache/config retry; resolve auth/maintenance/version precedence per TDD; lock private content.
- Navigasi: M-01, M-02, M-03, M-07, M-08, M-10
- State: loading, offline, maintenance, forceUpdate, authExpired
- UI QA: UI-QA-01, UI-QA-07

### M-01 — Maintenance
- Requirement: ADM-06 • Flow MF-01
- Layout: system • Komponen C02, C03, C04, C14, C15
- Field / konteks: Maintenance message and retry
- Interaksi dan acceptance: No protected write; retry bootstrap; no login/skip bypass.
- Navigasi: M-00
- State: maintenance, offline, error
- UI QA: UI-QA-07, UI-QA-12

### M-02 — Pembaruan aplikasi
- Requirement: ADM-07 • Flow MF-01
- Layout: system • Komponen C02, C03, C04, C14
- Field / konteks: Version policy and approved update link
- Interaksi dan acceptance: Mandatory hides Later; optional can dismiss; no bypass server gate.
- Navigasi: M-00
- State: forceUpdate, optionalUpdate, offline, error
- UI QA: UI-QA-07, UI-QA-12

### M-03 — Masuk
- Requirement: AUTH-01 • Flow MF-01
- Layout: auth • Komponen C02, C03, C04, C05, C14, C15
- Field / konteks: Email*, password*
- Interaksi dan acceptance: Authenticate Firebase and backend; validate format, safe generic auth error; no guest/social login MVP.
- Navigasi: M-00, M-04, M-06
- State: validation, pending, error, authExpired, registrationClosed
- UI QA: UI-QA-06, UI-QA-07

### M-04 — Daftar
- Requirement: AUTH-01 • Flow MF-01
- Layout: auth • Komponen C02, C03, C04, C05, C07, C14, C15
- Field / konteks: Email*, password*, confirm password*, acceptance per final legal policy
- Interaksi dan acceptance: Submit if registration enabled; verify next; no account-existence leak.
- Navigasi: M-05, M-03
- State: validation, pending, registrationClosed, error
- UI QA: UI-QA-06, UI-QA-07

### M-05 — Verifikasi email
- Requirement: AUTH-01 • Flow MF-01
- Layout: auth • Komponen C02, C03, C04, C05, C14, C15
- Field / konteks: Email context, verification state
- Interaksi dan acceptance: Resend with rate limit; recheck actual verified response; unverified cannot enter private shell.
- Navigasi: M-00, M-03
- State: loading, pending, unverified, error
- UI QA: UI-QA-07

### M-06 — Lupa password
- Requirement: AUTH-01 • Flow MF-01
- Layout: auth • Komponen C02, C03, C04, C05, C14, C15
- Field / konteks: Email*
- Interaksi dan acceptance: Send reset request with generic response; no account existence leakage.
- Navigasi: M-03
- State: validation, pending, success, error
- UI QA: UI-QA-06

### M-07 — Onboarding
- Requirement: AUTH-04 • Flow MF-01
- Layout: form • Komponen C02, C03, C04, C05, C06, C14, C18
- Field / konteks: Wallet name*, type*, opening amount*, effective date*; skip policy D-13
- Interaksi dan acceptance: Create first wallet; opening balance not income; no wallet means no financial entry; default categories from server.
- Navigasi: M-10, M-42
- State: validation, pending, error, empty
- UI QA: UI-QA-05, UI-QA-08

### M-08 — App lock
- Requirement: UX-05 • Flow MF-01/14
- Layout: lock • Komponen C02, C03, C04, C14, C15
- Field / konteks: Six digit PIN per proposal and secure recovery policy D-15
- Interaksi dan acceptance: No private data visible; limited retries; reauth reset; no biometric MVP.
- Navigasi: M-03, M-00
- State: locked, invalidPIN, rateLimited, authExpired
- UI QA: UI-QA-07

### M-10 — Beranda
- Requirement: REP-01–02 • Flow MF-12
- Layout: dashboard • Komponen C01, C02, C03, C04, C08, C09, C10, C13, C14, C18
- Field / konteks: Selected report month; current balance, income/expense, estimate, wallet, bills, debts, recent transactions
- Interaksi dan acceptance: Period changes report only; estimates disclose unknown/overdue; hide balance; shortcuts reuse modules.
- Navigasi: M-11, M-40, M-50, M-60, M-70, M-21, M-30
- State: loading, empty, error, offline, masked, unknown
- UI QA: UI-QA-05, UI-QA-08

### M-11 — Pengumuman
- Requirement: ADM-10 • Flow MF-14
- Layout: list • Komponen C02, C03, C04, C06, C09, C14
- Field / konteks: Active targeted announcement content and period
- Interaksi dan acceptance: No expired/unmatched announcement; dismiss/return preserves dashboard state.
- Navigasi: M-10
- State: loading, empty, error
- UI QA: UI-QA-07

### M-20 — Transaksi
- Requirement: TRX-03 • Flow MF-03
- Layout: tabList • Komponen C01, C02, C03, C04, C05, C06, C07, C08, C09, C14, C18
- Field / konteks: Search text; period, wallet, category, type filters
- Interaksi dan acceptance: Combine filters; date grouped records, totals per filter; show internal movement not expense; click source.
- Navigasi: M-21, M-43, M-30
- State: loading, empty, noResults, error, offline
- UI QA: UI-QA-05, UI-QA-08

### M-21 — Detail transaksi
- Requirement: TRX-02–03, BR-04 • Flow MF-02/03
- Layout: detail • Komponen C02, C03, C04, C08, C09, C11, C14, C16
- Field / konteks: Transaction ID and authoritative source type; amount, wallet, category, date, merchant, note
- Interaksi dan acceptance: Manual edit/void with review; linked item opens source, not arbitrary delete; source reverses effect atomically.
- Navigasi: M-22, M-43, M-44, M-51, M-61, M-63
- State: loading, error, conflict, confirm, pending
- UI QA: UI-QA-06, UI-QA-08

### M-22 — Catat transaksi
- Requirement: TRX-01–02, UX-02–03 • Flow MF-02
- Layout: form • Komponen C02, C03, C04, C05, C06, C07, C14, C18
- Field / konteks: Type*, positive amount*, valid category*, active wallet*, effective date*; merchant/note optional
- Interaksi dan acceptance: No extra review for routine save; picker preserves draft; edit vs create, duplicate protection; server success only.
- Navigasi: M-23, M-24, M-25, M-20, M-21
- State: validation, pending, uncertain, error, success, unsaved
- UI QA: UI-QA-05, UI-QA-06, UI-QA-10

### M-23 — Pilih kategori
- Requirement: TRX-04, UX-03 • Flow MF-02/03
- Layout: picker • Komponen C02, C03, C04, C05, C06, C07, C09, C14
- Field / konteks: Type context, category ID, search
- Interaksi dan acceptance: Frequent own categories first subject to D-10; correct type; exclude archive; create returns selection preserving draft.
- Navigasi: M-22, M-81
- State: loading, empty, noResults, error
- UI QA: UI-QA-05, UI-QA-10

### M-24 — Pilih wallet
- Requirement: WAL-01, UX-03 • Flow MF-02/04
- Layout: picker • Komponen C02, C03, C04, C06, C09, C14
- Field / konteks: Active wallet ID, current saldo helper
- Interaksi dan acceptance: Exclude archive, choose last valid wallet if policy; new wallet returns draft; no cross-owner data.
- Navigasi: M-22, M-42
- State: loading, empty, error
- UI QA: UI-QA-05, UI-QA-10

### M-25 — Merchant / tempat
- Requirement: TRX-05 • Flow MF-02/03
- Layout: picker • Komponen C02, C03, C04, C05, C06, C09, C14
- Field / konteks: Optional merchant name/free text and private suggestions
- Interaksi dan acceptance: Select or type, skip without blocking save; no GPS or photo.
- Navigasi: M-22
- State: loading, empty, error
- UI QA: UI-QA-05, UI-QA-10

### M-30 — Catat aktivitas
- Requirement: UX-02, WAL-03–04, DEB-01, BIL-01/04 • Flow MF-02/05/06/07/09/10
- Layout: sheet • Komponen C02, C03, C04, C09, C11, C14
- Field / konteks: Seven actions: expense, income, transfer, loan, new bill, pay bill, adjustment
- Interaksi dan acceptance: Modal over existing tab; close/back restores tab, correct form type; no state mutation until submit.
- Navigasi: M-22, M-43, M-44, M-52, M-62, M-60
- State: content, dismiss
- UI QA: UI-QA-05

### M-40 — Wallet saya
- Requirement: WAL-01–02/05 • Flow MF-04
- Layout: list • Komponen C02, C03, C04, C06, C07, C08, C09, C14
- Field / konteks: Current total incl archived balance; active/archive filter
- Interaksi dan acceptance: Archive list/history preserved; create, open detail or transfer.
- Navigasi: M-41, M-42, M-43
- State: loading, empty, error, masked
- UI QA: UI-QA-08, UI-QA-10

### M-41 — Detail wallet
- Requirement: WAL-01–05 • Flow MF-04/05/06
- Layout: detail • Komponen C02, C03, C04, C08, C09, C14, C16
- Field / konteks: Wallet ID, actual balance and ledger history
- Interaksi dan acceptance: Edit metadata, transfer, adjust, archive/restore policy; no raw saldo edit; view movements.
- Navigasi: M-42, M-43, M-44, M-20
- State: loading, error, confirm, masked
- UI QA: UI-QA-08, UI-QA-10

### M-42 — Wallet baru / edit
- Requirement: WAL-01 • Flow MF-04
- Layout: form • Komponen C02, C03, C04, C05, C06, C14, C18
- Field / konteks: Name*, wallet type*, initial amount*, initial date* for create
- Interaksi dan acceptance: Edit metadata; opening balance correction via domain; preserve caller context.
- Navigasi: M-40, M-24, M-07
- State: validation, pending, error, success
- UI QA: UI-QA-05, UI-QA-10

### M-43 — Transfer wallet
- Requirement: WAL-03 • Flow MF-05
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C08, C11, C14, C16, C18
- Field / konteks: Source wallet*, destination wallet*, amount*, date*; fee/note optional
- Interaksi dan acceptance: Different wallets; review debit/credit and fee, reverse source atomically; negative policy D-01.
- Navigasi: M-41, M-20
- State: validation, confirm, pending, uncertain, error
- UI QA: UI-QA-06, UI-QA-08

### M-44 — Penyesuaian saldo
- Requirement: WAL-04 • Flow MF-06
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C08, C11, C14, C16, C18
- Field / konteks: Wallet*, actual target amount*, effective date*, reason*
- Interaksi dan acceptance: Server delta before/after; stale review refresh; no income/expense; no direct saldo overwrite.
- Navigasi: M-41, M-20
- State: validation, confirm, pending, conflict, error
- UI QA: UI-QA-06, UI-QA-08

### M-50 — Utang & piutang
- Requirement: DEB-01–03 • Flow MF-07/08
- Layout: list • Komponen C02, C03, C04, C06, C07, C08, C09, C14
- Field / konteks: Type/status filters, total remaining and per-party amount
- Interaksi dan acceptance: Separate debt/receivable; open/paid/overdue filters; history.
- Navigasi: M-51, M-52
- State: loading, empty, error, masked
- UI QA: UI-QA-08

### M-51 — Detail piutang
- Requirement: DEB-02–04 • Flow MF-07/08
- Layout: detail • Komponen C02, C03, C04, C08, C09, C14, C16
- Field / konteks: Loan ID, party, initial and remaining principal, due date, history
- Interaksi dan acceptance: New/existing effects visible; correct payment through source; no edit derived remaining.
- Navigasi: M-52, M-53, M-20
- State: loading, error, confirm, conflict
- UI QA: UI-QA-06, UI-QA-08

### M-52 — Catat utang / piutang
- Requirement: DEB-01/04 • Flow MF-07
- Layout: form • Komponen C02, C03, C04, C05, C06, C07, C14, C18
- Field / konteks: Type*, party*, principal*, new/existing*, date*; wallet* if new; due/note optional
- Interaksi dan acceptance: New wallet movement correct direction; existing no initial mutation; principal not expense/income.
- Navigasi: M-50, M-51
- State: validation, pending, error, success
- UI QA: UI-QA-06, UI-QA-08

### M-53 — Pembayaran pinjaman
- Requirement: DEB-02/04 • Flow MF-08
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C08, C11, C14, C16, C18
- Field / konteks: Loan ID*, positive principal payment*, wallet*, date*; fee/interest optional
- Interaksi dan acceptance: Amount <= remaining; reverse linked effects; paid iff zero after authoritative commit.
- Navigasi: M-51
- State: validation, confirm, pending, uncertain, conflict, error
- UI QA: UI-QA-06, UI-QA-09

### M-60 — Tagihan
- Requirement: BIL-03/09 • Flow MF-09/10
- Layout: tabList • Komponen C01, C02, C03, C04, C06, C08, C09, C10, C14, C18
- Field / konteks: Month/year, status, known/unknown total, outstanding and overdue
- Interaksi dan acceptance: Checkbox opens review; no auto paid; each month own occurrence, unknown distinct, past due visible.
- Navigasi: M-61, M-62, M-63, M-64, M-65, M-30
- State: loading, empty, error, unknown, overdue
- UI QA: UI-QA-05, UI-QA-09

### M-61 — Detail tagihan
- Requirement: BIL-02–04/08 • Flow MF-09/10
- Layout: detail • Komponen C02, C03, C04, C08, C09, C14, C16
- Field / konteks: Occurrence ID, period, actual/estimated amount, status, due date, allocations
- Interaksi dan acceptance: Edit occurrence only per policy; view/correct payment source; no overwrite other period.
- Navigasi: M-63, M-64, M-60, M-20
- State: loading, error, unknown, conflict
- UI QA: UI-QA-09

### M-62 — Jadwal tagihan
- Requirement: BIL-01–02/05/07 • Flow MF-09/11
- Layout: form • Komponen C02, C03, C04, C05, C06, C07, C14, C18
- Field / konteks: Name*, type*, category*, start period*; amount or unknown per policy; due/wallet/note optional; count* if installment; link debt optional
- Interaksi dan acceptance: One-time one period; recurring finite/pause; separate dynamic amounts, preview before save; D-02/03/05/16.
- Navigasi: M-60, M-64, M-65
- State: validation, confirm, pending, error, unknown
- UI QA: UI-QA-06, UI-QA-09

### M-63 — Pembayaran tagihan
- Requirement: BIL-04/07–08 • Flow MF-10
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C07, C08, C11, C14, C16, C18
- Field / konteks: Occurrence*, method* create/link; actual and allocation*, wallet/date* if create; compatible transaction* if link
- Interaksi dan acceptance: Existing link no extra debit; actual unknown confirmation; partial policy D-02; correction from source.
- Navigasi: M-61, M-60, M-20
- State: validation, confirm, pending, uncertain, conflict, error
- UI QA: UI-QA-06, UI-QA-09

### M-64 — Kelola jadwal
- Requirement: BIL-05/08 • Flow MF-09/11
- Layout: detail • Komponen C02, C03, C04, C08, C09, C14, C16
- Field / konteks: Schedule ID, type, current status, next periods/history
- Interaksi dan acceptance: Edit future only, pause/end without deleting history/overdue; confirm impact.
- Navigasi: M-62, M-60, M-65
- State: loading, error, confirm, conflict
- UI QA: UI-QA-09

### M-65 — Detail cicilan
- Requirement: BIL-02/05/09 • Flow MF-11
- Layout: detail • Komponen C02, C03, C04, C08, C09, C10, C14, C16
- Field / konteks: Installment schedule ID; current n/N, paid count, period amounts/status
- Interaksi dan acceptance: Different monthly actuals and unknown; no extra period; completed only all paid; history.
- Navigasi: M-61, M-66, M-64
- State: loading, error, overdue, unknown
- UI QA: UI-QA-09

### M-66 — Pelunasan dini
- Requirement: BIL-06 • Flow MF-11
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C11, C14, C16, C18
- Field / konteks: Remaining occurrence allocation*, confirm unknown values*, wallet*, effective date*
- Interaksi dan acceptance: Review sum and per-period allocation; early payoff atomic; reverse source; no guess unknown.
- Navigasi: M-65
- State: validation, confirm, pending, uncertain, conflict, error
- UI QA: UI-QA-06, UI-QA-09

### M-70 — Ringkasan laporan
- Requirement: REP-01–02 • Flow MF-12
- Layout: dashboard • Komponen C02, C03, C04, C08, C09, C10, C13, C14, C18
- Field / konteks: Month/year and financial summary, current saldo, estimate
- Interaksi dan acceptance: Report values server; drilldown; period/current distinction; no fake chart.
- Navigasi: M-71, M-72, M-73, M-20
- State: loading, empty, error, masked, unknown
- UI QA: UI-QA-08

### M-71 — Kategori pengeluaran
- Requirement: REP-03 • Flow MF-12
- Layout: report • Komponen C02, C03, C04, C08, C09, C13, C14, C18
- Field / konteks: Month/year, expense categories, totals and proportions
- Interaksi dan acceptance: Exclude internal movements/principal; chart accessible alternative; category tap filters list.
- Navigasi: M-20, M-70
- State: loading, empty, error
- UI QA: UI-QA-08

### M-72 — Tren bulanan
- Requirement: REP-04 • Flow MF-12
- Layout: report • Komponen C02, C03, C04, C08, C09, C13, C14, C18
- Field / konteks: Year/month range and monthly income/expense values
- Interaksi dan acceptance: Drilldown period, no mixing current saldo and historic totals; legend/readable values.
- Navigasi: M-70, M-20
- State: loading, empty, error
- UI QA: UI-QA-08

### M-73 — Rekonsiliasi
- Requirement: REP-05 • Flow MF-12
- Layout: report • Komponen C02, C03, C04, C08, C09, C13, C14, C18
- Field / konteks: Period, opening/closing ledger and movement types
- Interaksi dan acceptance: Reconcilable; transfer net, principal, adjustment distinct; server authority.
- Navigasi: M-20, M-70
- State: loading, empty, error
- UI QA: UI-QA-08

### M-80 — Lainnya
- Requirement: UX-01 • Flow MF-14
- Layout: tabList • Komponen C01, C02, C03, C04, C06, C09, C14
- Field / konteks: Settings and feature shortcuts
- Interaksi dan acceptance: Only implemented accessible features; no premium upsell; routes shared.
- Navigasi: M-40, M-50, M-70, M-81, M-82, M-83, M-84, M-85, M-30
- State: loading, error
- UI QA: UI-QA-05, UI-QA-12

### M-81 — Kategori
- Requirement: TRX-04 • Flow MF-03
- Layout: listForm • Komponen C02, C03, C04, C05, C06, C07, C09, C14
- Field / konteks: Income/expense type*, category name* for create/edit; search
- Interaksi dan acceptance: Default+custom, archive preserves history; no wrong-type picker; D-14 defaults/merge.
- Navigasi: M-23, M-80
- State: loading, empty, validation, pending, error, confirm
- UI QA: UI-QA-10

### M-82 — Profil & akun
- Requirement: AUTH-02 • Flow MF-14
- Layout: settings • Komponen C02, C03, C04, C05, C07, C09, C11, C14, C17
- Field / konteks: Identity/profile/status/plan and actions
- Interaksi dan acceptance: Logout clears account local sensitive state/reminders; delete via reauth; no password display.
- Navigasi: M-83, M-86, M-03
- State: loading, error, confirm
- UI QA: UI-QA-07

### M-83 — Tampilan & bahasa
- Requirement: UX-04 • Flow MF-14
- Layout: settings • Komponen C02, C03, C04, C05, C07, C09, C14, C17
- Field / konteks: Theme, language, hide balance preference
- Interaksi dan acceptance: Persist, preserve draft/filter, locale/default and hide scope D-10; IDR only.
- Navigasi: M-80
- State: loading, error, success
- UI QA: UI-QA-02, UI-QA-08

### M-84 — Pengingat
- Requirement: REM-01–04 • Flow MF-13
- Layout: settings • Komponen C02, C03, C04, C05, C07, C14, C17
- Field / konteks: Reminder type toggle, time, offsets, permission, privacy
- Interaksi dan acceptance: Schedule local reminders, update/cancel on paid/logout/tempo; denied permission nonblocking.
- Navigasi: M-80
- State: loading, error, permissionDenied, success
- UI QA: UI-QA-07

### M-85 — App lock PIN
- Requirement: UX-05 • Flow MF-14
- Layout: settings • Komponen C02, C03, C04, C05, C07, C14, C17
- Field / konteks: Enable PIN, 6 digits confirmation, timeout proposal; reauth if reset/disable
- Interaksi dan acceptance: Secure storage and rate limit per TDD, no biometric MVP.
- Navigasi: M-08, M-03, M-80
- State: validation, pending, error, locked
- UI QA: UI-QA-07

### M-86 — Hapus akun
- Requirement: AUTH-03 • Flow MF-14
- Layout: reviewForm • Komponen C02, C03, C04, C05, C06, C07, C11, C14, C16, C18
- Field / konteks: Authenticated account, reauth*, acknowledge effect*, final confirmation
- Interaksi dan acceptance: Deletion lifecycle D-07, never hardcode purge; do not claim delete until confirmed; revoke access.
- Navigasi: M-82, M-03
- State: validation, confirm, pending, error, success
- UI QA: UI-QA-06, UI-QA-07

### M-90 — Kondisi sistem
- Requirement: UX-01, BR-10, NFR-07 • Flow MF-01–14
- Layout: system • Komponen C02, C03, C04, C09, C14
- Field / konteks: Context-specific state and safe recovery
- Interaksi dan acceptance: Loading/empty/error/offline/forbidden/conflict, preserve draft and reconcile uncertain result.
- Navigasi: M-00, M-03, M-10
- State: loading, empty, noResults, offline, error, forbidden, conflict, authExpired
- UI QA: UI-QA-06, UI-QA-07

## Super Admin — Laravel
### A-00 — Login admin
- Requirement: ADM-01 • Flow AF-01
- Layout: auth • Komponen C02, C03, C04, C05, C14, C15
- Field / konteks: Admin email*, password*
- Interaksi dan acceptance: Separate Laravel admin auth, no Firebase mobile login; rate limit, no sensitive leakage.
- Navigasi: A-10
- State: validation, pending, error, authExpired
- UI QA: UI-QA-07, UI-QA-11

### A-10 — Dashboard global
- Requirement: ADM-02 • Flow AF-01
- Layout: dashboard • Komponen C02, C03, C04, C08, C09, C10, C12, C13, C14, C18
- Field / konteks: Period/user/platform filters, aggregates/global status
- Interaksi dan acceptance: Drilldown preserves context; metrics definitions server; no fake data/credentials.
- Navigasi: A-20, A-32, A-35, A-37, A-40, A-41, A-42, A-43, A-60, A-61
- State: loading, empty, error
- UI QA: UI-QA-08, UI-QA-12

### A-20 — Daftar pengguna
- Requirement: ADM-03 • Flow AF-02
- Layout: table • Komponen C02, C03, C04, C09, C12, C14
- Field / konteks: Search email/ID, status, plan; provision email* identity*
- Interaksi dan acceptance: Global list, choose owner explicitly, provision/reset via Firebase safe lifecycle.
- Navigasi: A-21
- State: loading, empty, noResults, validation, pending, error
- UI QA: UI-QA-11

### A-21 — Detail pengguna & lifecycle
- Requirement: ADM-03/04/09 • Flow AF-02
- Layout: detailForm • Komponen C02, C03, C04, C05, C07, C08, C12, C14, C16
- Field / konteks: Selected owner ID, identity, account status, plan, prefs and related data
- Interaksi dan acceptance: Provision/edit/suspend/activate/reset/delete with impact reason, reauth policy; context passed to related data.
- Navigasi: A-20, A-30, A-32, A-35, A-37, A-52
- State: loading, error, confirm, conflict, pending
- UI QA: UI-QA-11

### A-30 — Wallets
- Requirement: ADM-04, WAL-01–05 • Flow AF-03
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Owner*, wallet type/status filters; create metadata/opening/date; transfer/adjust forms
- Interaksi dan acceptance: Owner immutable for edit; same service as M-42/43/44; archive retains ledger.
- Navigasi: A-31, A-21
- State: loading, empty, noResults, validation, confirm, pending, error, conflict
- UI QA: UI-QA-08, UI-QA-11

### A-31 — Ledger, transfer & adjustment
- Requirement: ADM-04, BR-01–04 • Flow AF-03
- Layout: tableReview • Komponen C02, C03, C04, C11, C12, C14, C16
- Field / konteks: Owner*, ledger/source reference, before/after, reason*, effective date
- Interaksi dan acceptance: No direct ledger-leg delete; transfer/adjust through source atomically; audit.
- Navigasi: A-30, A-32, A-38
- State: loading, empty, error, confirm, conflict, pending
- UI QA: UI-QA-11, UI-QA-13

### A-32 — Transactions
- Requirement: ADM-04, TRX-01–03 • Flow AF-03
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Owner*, period/type/wallet/category; transaction fields same M-22
- Interaksi dan acceptance: Create/edit/void manual; linked source redirect; reconcile and audit.
- Navigasi: A-31, A-37, A-38
- State: loading, empty, noResults, validation, confirm, pending, error
- UI QA: UI-QA-06, UI-QA-11

### A-33 — Categories
- Requirement: ADM-04, TRX-04 • Flow AF-03
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Owner*, type/status/default-custom, category name*
- Interaksi dan acceptance: Default versus custom policy D-14, archive retains history; no cross-user leak.
- Navigasi: A-32, A-21
- State: loading, empty, noResults, validation, confirm, error
- UI QA: UI-QA-10, UI-QA-11

### A-34 — Merchants
- Requirement: ADM-04, TRX-05 • Flow AF-03
- Layout: tableReview • Komponen C02, C03, C04, C11, C12, C14, C16
- Field / konteks: Owner*, merchant search, selected record, reason*
- Interaksi dan acceptance: Personal merchant history; rename/merge D-14; no global marketplace or unapproved mutation.
- Navigasi: A-32, A-21
- State: loading, empty, noResults, confirm, error
- UI QA: UI-QA-11

### A-35 — Debts & receivables
- Requirement: ADM-04, DEB-01–04 • Flow AF-03
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Owner*, loan type/status/due, loan and payment fields same M-52/53
- Interaksi dan acceptance: New/existing, principal vs expense, partial/paid rules; correct source and audit.
- Navigasi: A-31, A-38, A-21
- State: loading, empty, noResults, validation, confirm, pending, error
- UI QA: UI-QA-09, UI-QA-11

### A-36 — Bill schedules
- Requirement: ADM-04, BIL-01–02/08 • Flow AF-03
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Owner*, schedule type/period/status, fields same M-62
- Interaksi dan acceptance: Create/future edit/pause/end; no historic overwrite; audit.
- Navigasi: A-37, A-21
- State: loading, empty, noResults, validation, confirm, error
- UI QA: UI-QA-09, UI-QA-11

### A-37 — Occurrences & installments
- Requirement: ADM-04, BIL-03–09 • Flow AF-03
- Layout: tableReview • Komponen C02, C03, C04, C11, C12, C14, C16
- Field / konteks: Owner*, selected occurrence, period, payment method/allocation/actual/wallet/date or matched transaction
- Interaksi dan acceptance: Pay/link/reverse/early payoff same M-63/66; no double debit; audit and completion rules.
- Navigasi: A-38, A-36, A-35
- State: loading, empty, noResults, validation, confirm, pending, conflict, error
- UI QA: UI-QA-09, UI-QA-11

### A-38 — Payment detail
- Requirement: ADM-04, BR-03/09 • Flow AF-03
- Layout: detailReview • Komponen C02, C03, C04, C05, C08, C09, C11, C12, C14, C16
- Field / konteks: Owner*, payment reference, allocations/source, reason*
- Interaksi dan acceptance: Review before/after, reverse/correct source; manual linked txn not automatically deleted.
- Navigasi: A-31, A-37, A-35
- State: loading, error, confirm, conflict, pending
- UI QA: UI-QA-09, UI-QA-11

### A-40 — Remote configuration
- Requirement: ADM-05 • Flow AF-04
- Layout: configForm • Komponen C02, C03, C04, C05, C07, C11, C12, C14, C16, C17
- Field / konteks: Scope*, registered config key*, typed value*, registration toggle; reason* publish
- Interaksi dan acceptance: Draft/preview/validate/publish/rollback confirmation; no arbitrary code; active state from backend.
- Navigasi: A-60
- State: loading, validation, confirm, pending, conflict, error
- UI QA: UI-QA-12

### A-41 — Maintenance mode
- Requirement: ADM-06 • Flow AF-05
- Layout: configForm • Komponen C02, C03, C04, C05, C07, C08, C11, C14, C16, C17
- Field / konteks: Maintenance mode*, message* if on, optional start/end; reason*
- Interaksi dan acceptance: Preview user gate and recovery; admin/bootstrap remain; publish validated, reversible.
- Navigasi: A-60, A-10
- State: loading, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-42 — App versions
- Requirement: ADM-07 • Flow AF-06
- Layout: configForm • Komponen C02, C03, C04, C05, C07, C11, C12, C14, C16, C17
- Field / konteks: Platform*, min/latest version*, update URL*, message optional; reason*
- Interaksi dan acceptance: Validate version order per TDD, URL and force/optional preview; recovery remains.
- Navigasi: A-60
- State: loading, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-43 — Feature flags
- Requirement: ADM-08 • Flow AF-07
- Layout: configForm • Komponen C02, C03, C04, C05, C07, C11, C12, C14, C16, C17
- Field / konteks: Existing feature key*, scope*, state*, reason*
- Interaksi dan acceptance: Preview effect; flag off overrides plan mobile; history policy D-11; no data removal.
- Navigasi: A-52, A-60
- State: loading, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-44 — Announcements
- Requirement: ADM-10 • Flow AF-09
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Title*, sanitized message*, targeted scope*, active period* per policy; reason* publish
- Interaksi dan acceptance: Draft/edit/preview/publish/archive only active targeted; no executable remote content.
- Navigasi: A-60
- State: loading, empty, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-50 — Plan management
- Requirement: ADM-09 • Flow AF-08
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Plan key*, name*, status; reason*
- Interaksi dan acceptance: All MVP Free; plan metadata only, no checkout or billing; archive safeguards.
- Navigasi: A-51, A-52, A-60
- State: loading, empty, validation, confirm, error
- UI QA: UI-QA-12

### A-51 — Feature mapping
- Requirement: ADM-09 • Flow AF-08
- Layout: tableForm • Komponen C02, C03, C04, C05, C06, C11, C12, C14, C16
- Field / konteks: Plan*, registered feature key*, enabled*, quota if defined; reason*
- Interaksi dan acceptance: Preview mapping; no commercial quota MVP; key existing, validate and audit.
- Navigasi: A-50, A-52, A-60
- State: loading, empty, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-52 — User entitlement
- Requirement: ADM-09 • Flow AF-08
- Layout: configForm • Komponen C02, C03, C04, C05, C07, C11, C12, C14, C16, C17
- Field / konteks: Owner*, assigned plan*, feature override optional, reason*
- Interaksi dan acceptance: Show effective result with gate/flag/plan/override source; D-11 precedence; all MVP Free; admin global.
- Navigasi: A-20, A-51, A-43, A-60
- State: loading, validation, confirm, pending, error
- UI QA: UI-QA-12

### A-60 — Audit trail
- Requirement: ADM-11 • Flow AF-10
- Layout: table • Komponen C02, C03, C04, C09, C12, C14, C16
- Field / konteks: Actor, owner, entity/action/date filters; audit event ID and reason/diff
- Interaksi dan acceptance: Read-only detail, secure before/after and request ID; no edit/delete or secrets.
- Navigasi: A-61
- State: loading, empty, noResults, error, forbidden
- UI QA: UI-QA-13

### A-61 — Health & errors
- Requirement: ADM-12 • Flow AF-10
- Layout: table • Komponen C02, C03, C04, C08, C09, C12, C14, C16
- Field / konteks: Health, time/severity/module/request ID filters
- Interaksi dan acceptance: Sanitized diagnostics, correlate request; no raw payload; recovery via supported action.
- Navigasi: A-60
- State: loading, empty, noResults, error
- UI QA: UI-QA-13

### A-70 — Admin account
- Requirement: ADM-01 • Flow AF-01
- Layout: settings • Komponen C02, C03, C04, C05, C07, C14, C16, C17
- Field / konteks: Authenticated admin account and session status
- Interaksi dan acceptance: Logout and security actions per TDD; no impersonation/password exposure.
- Navigasi: A-00
- State: loading, error, confirm
- UI QA: UI-QA-07, UI-QA-11

### A-90 — System states
- Requirement: BR-10/ADM-11 • Flow AF-01–10
- Layout: system • Komponen C02, C03, C04, C14, C16
- Field / konteks: Context safe state and recovery
- Interaksi dan acceptance: Empty/loading/validation/conflict/forbidden; no final success until commit; mobile maintenance does not block admin.
- Navigasi: A-00, A-10
- State: loading, empty, noResults, validation, conflict, error, forbidden, authExpired
- UI QA: UI-QA-06, UI-QA-07, UI-QA-13
