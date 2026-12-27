# CAKAR Technical Design v1.0
Status: approved discovery translated into proposed build contracts; review package before coding. ADR decisions take precedence over examples, and explicit PO corrections at end of ADR files override historical proposals. No implementation or interoperability test yet.

## System boundaries
Flutter Android (feature-first MVVM: view, viewmodel/Riverpod, repository, remote data source, immutable DTO). Dio interceptors attach Firebase ID token, build headers, request ID and safe redaction; GoRouter guards session/verification/maintenance/version/app lock. Firebase Auth only, no Firestore. Laravel 13/PHP 8.4 modular monolith, Filament 5 Console, PostgreSQL 17 (native local, container remote); R2 Standard private receipts remote, local private disk. Database queue and scheduler; local reminders, no FCM/Redis. All writes go through shared application commands from REST and Filament, never through raw Eloquent admin CRUD for financial entities.
 
```mermaid
flowchart LR
 Android[Flutter Android] --> Firebase[Firebase Auth]
 Android -->|HTTPS Bearer token| API[Laravel API v1]
 Console[Filament Console / separate auth] --> App[Application command/query services]
 API --> App
 App --> Ledger[Posting and allocation engine]
 Ledger --> PG[(PostgreSQL 17)]
 App --> PG
 App --> R2[(Private R2)]
 Jobs[DB queue + scheduler] --> App
```

Backend suggested folders app/Domain/{Identity,Ledger,Wallets,Transactions,Debts,Bills,Reports,Entitlements,Configuration,Media,Audit}/, app/Application/{Commands,Queries}/, app/Http/Controllers/Api/V1, Requests, Resources, Policies, app/Filament/{Resources,Pages,Widgets}, database/migrations/seeds, tests/{Unit,Feature,Integration}, docs/api, deploy. Domain calculations invoke integer money/date value objects (checked overflow). Controller only request validation, actor resolution, service, resource mapping. Filament has explicit owner context on every user data action; canonical commands use ActorContext (mobile or admin ID, owner ID, request ID, reason for sensitive admin operation). 
Mobile lib/core/{auth,network,config,storage,theme,icons,localization,routing}, lib/features/{onboarding,wallets,transactions,categories,debts,bills,reports,reminders,settings}/, each presentation/viewmodels/domain/data; inject dependencies in providers, no raw HTTP in widgets. Server is financial truth. Store only credentials using secure SDK/storage, settings and minimal secure unresolved operation key/fingerprint; no persistent history or offline queue. Form data in memory only. Receipt can be temporarily staged in app private cache and purged on logout/lock/success; after app death may need reselect.

## Posting matrix
D = debit; C = credit, signed wallet net = D minus C. Internal accounts: wallet asset, receivable asset, debt liability, income/expense by category, opening equity, adjustment offset. Per event one owner/currency and balanced positive lines. Effective date from user timezone today or earlier. Reversal swaps sides, original effective date, replacement date chosen by user. Original remains posted forever until privacy lifecycle, no exclusion from sums.
| Event | Debit | Credit | Classification |
|---|---|---|---|
| Opening positive | Wallet | Opening offset | not income |
| Opening negative | Opening offset | Wallet | not expense |
| Income | Wallet | Income category | income |
| Expense | Expense category | Wallet | expense |
| Transfer | Destination wallet | Origin wallet | neither |
| Transfer fee | Expense fee | Origin wallet | expense; same event |
| Adjustment up/down | Wallet / adjustment | Adjustment / wallet | neither |
| New debt | Wallet | Debt principal | cash inflow, not income |
| Existing debt | Opening offset | Debt principal | no cash |
| New receivable | Receivable principal | Wallet | cash outflow, not expense |
| Existing receivable | Receivable principal | Opening offset | no cash |
| Debt principal payment | Debt principal | Wallet | no expense |
| Receivable principal receipt | Wallet | Receivable principal | no income |
| Fee paid / interest received | Expense / wallet | Wallet / income | separate classification |
| Standalone bill | Expense | Wallet | expense |
| Linked debt bill | Debt principal | Wallet | no expense for principal, fee separate |
| Link existing expense | none | none | allocation only |
| Cancel/unlink | reversal or none | reversal or none | generated payment reverses; manual linkage unlink only |

## Transaction algorithm
1. Verify Firebase revoked token, email verification, internal user status, app gates, entitlement and owner. Admin uses secure session/MFA and reason; admin bypasses only mobile commercial and operational gates.
2. Parse canonical decimal string (no float), date, revision, idempotency key; canonicalize body + route + owner/action fingerprint. Atomic dedup row unique (owner, action, key), matching committed result replay after current authorization; mismatch 409. In-progress conflict retry same key. Do not expire unresolved committed finance keys into new writes.
3. Begin DB transaction (idempotency row same transaction). Lock all affected source/owners and ledger accounts ascending UUID order; lock allocated occurrences and debt first in consistent documented order; revalidate current source revision, dates, status, principal and targets. Bounded deadlock retry same key. If negative cash risk return 422 NEGATIVE_BALANCE_CONFIRMATION_REQUIRED with opaque short-lived signed challenge bound to actor, request fingerprint, observed state and expiry. No posting yet; re-submit same key with confirmation separate from fingerprint; recheck under lock, stale challenge => new warning.
4. Insert journal header, lines, update logical source/version, payment allocation and audit; deferred constraint trigger on posted event and lines verifies at commit >=2 lines and exact side totals; constraints require positive amount, one side, same owner and currency, immutable lines except controlled privacy purge. Recompute chronological principal for corrections, reject negative. Commit once, return authoritative result; no optimistic balances.
5. Update is correction not destructive mutation: reversal unique per original, replacement + source revision atomic. Metadata-only nonfinancial audit changes (merchant/note/icon). Payment correction through source flow, undo allocations, recompute status; unlink manual leaves original event. Archiving preserves entries; no new selection. Opening date correction through domain service; adjustment delta fixed even after backdating.
 
## Queries & scheduling
Current wallet balance sum of posted lines through today; include archived residual. Historical closing balance through calendar month last day. Reports from ledger expense/income accounts, not raw wallet movements; category current label. Query aggregated totals across period on server. Negative balance visible. Estimate current free cash = current wallet total minus known/estimated remaining current month obligations; exclude unknown from estimate and flag; previous arrears separate; count linked debt bill once. Dashboard selected month income/expense and current balance explicitly labeled. 
Bill occurrences unique template+period; scheduler hourly and on relevant reads safely backfills missed eligible periods and next period. Clamp short months due day; generate no beyond N; preserve prior overdue, pause future generation only; recurring one-time/finite schedule generation. Occurrence actual target nullable, estimate separate; paid only confirmed target equals allocations and valid closure, partial when positive but not complete, unpaid zero, overdue independent. Early payoff explicit per-period allocations and confirmed unknown targets; reverse source atomically. No arbitrary paid flag. 
Reminder local Android: due H-3/H-1/H, default 09:00 opted in; daily 21:00 off default, user choice, privacy on by default. Reschedule on refresh/preference/logout/settlement, stable notification IDs; OS permission and delivery best effort.
 
## API & gate behavior
Read 06-API/openapi.v1.yaml plus ADR-008. Headers X-App-Platform Android, X-App-Build monotonic integer, Authorization Bearer token; private no-store; X-Request-ID returned. Bootstrap public even maintenance/old build; no private data. Private auth then account, operational gates, global feature deny > platform/plan/override, quota and owner permission. Admin separate session/CSRF/TOTP, not Firebase. Config versioned draft/preview/publish, typed whitelist, atomic rollback by republish. No custom code or secrets. Maintenance server clock [start,end), admin recovery available if DB healthy; missing config fails closed. Config refresh foreground/startup/5 min; offline after validated session read-only in-memory + stale label, no new protected view or write. Force update only after distribution verified. Plans Free all MVP unlimited, no billing, feature history retained through safe independent history surfaces. Announcements localized and targeted server-side.
 
## Media, privacy and operations
Receipt one optional JPEG/PNG <=10 MB validated content type and decoded dimensions (proposed cap 20 megapixels, verify at implementation), reencode strip EXIF, random immutable object key; stage upload then atomically swap DB reference, old object cleanup queued after commit, reconcile orphans, failed receipt never rollback transaction. Retrieve through authorized backend stream (no public URL), owner scoped, admin view audit. Delete/replace separately idempotent; account purge removes objects and user data with durable tombstones. Logs redacted, request correlation, operational 30d/audit 180d per approved policy; account deletion revoke immediately, live purge target 7 days, backup expiry 30d, tombstones replay before restore goes online. No plaintext passwords/PIN; PIN 6 digit device secure verifier, 0/1/5 min, 5 failures reauth, task switcher masking. Private admin MFA + audit, immutable audit normal CRUD. RLS not in personal MVP, revisit public. Backup encrypted daily off-VPS, restore isolated before personal release; RPO24h/RTO4h target, verify not promise. DB least privilege, dedicated migration role, HTTPS, per-env credentials, no prod data in nonprod.
 
## Admin capability map
Console routes grouped under /admin (Filament). Users/detail/identity actions, dashboards and global activity, user wallet/transfer/adjustment, transactions/corrections/receipt private viewer, categories/templates/merchant, debts/payments, bills/templates/occurrences/allocations/early payoff, plans/features/user assignments/overrides, app config revisions/maintenance/version/flags, announcements/targets, audit and health. All CRUD permitted where consistent with entity lifecycle; no direct setting of wallet balance, arbitrary ledger write, deletion of audit or access to password. Filters owner/period/status, owner context prominent, confirm sensitive actions with reason, call same command and audit actor. Admin list summaries show explicitly aggregate across users (not a single owner's money); no public admin API needed.
 
## Bootstrap gates and constraints
Pin exact dependency versions/lockfiles, confirm Flutter/plugin minimum API26, PHP/Laravel/Filament compatibility and Firebase SDK revocation, R2 auth and region, admin MFA, PostgreSQL17 migrations/trigger test and Android signed build. Use approved colors/fonts and registry adapter, no external CDN necessary. Domain cakar.id and Android package id.cakar.app selected, ownership/availability not verified; no provisioning assumed. App IDs local/dev/staging suffix. Public release requires separate legal/privacy/store/trademark/provider and security review.

## B02-R

Bootstrap, routing, dan pengambilan data bertahap mengikuti [Addendum Mobile UX & Performance v1.1](CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](../development/B02-R-PHASE-REVIEW.md).

## B05-003 · Keputusan PO untuk versi jadwal

- Setiap periode membawa nama, kategori, dompet bawaan dan catatan saat dibuat. Server memilih metadata melalui daftar tetap. Kolom JSONB internal tidak diterima dari klien. Identitas kategori pengeluaran dan dompet diperiksa terpisah dengan pemilik, lalu referensi aktif divalidasi saat perubahan dan pembayaran. Riwayat tetap dapat dibaca sesudah arsip.
- Berlaku mulai bulan berikut menurut zona pengguna. Kunci pemilik, kunci jadwal, validasi revisi, pembekuan data lama, pengisian bulan yang terlewat, revisi periode mendatang, audit dan idempotensi berada di satu transaksi. Tanpa snapshot, wajib ada revisi awal dan hasil bill.create identik milik pengguna. Konflik 409 SCHEDULE_HISTORY_UNVERIFIED membatalkan perubahan jika asal metadata tidak terbukti.
- Periode berjalan, tunggakan, alokasi termasuk yang dibatalkan dan koreksi eksplisit tetap utuh. Periode mendatang buatan scheduler yang memenuhi syarat ikut berubah. Estimasi khusus dan target aktual dipertahankan. Jeda dan lanjut disimpan berdasarkan revisi dan bulan efektif dalam audit. Perbaikan kalender mengecualikan interval jeda.
- Pelunasan dini memerlukan seluruh sisa, konfirmasi nominal belum pasti dan satu jurnal dengan alokasi per periode. Pokok terkait melewati command pembayaran utang. Pembatalan memakai reversal sumber. Pelepasan tautan hanya menonaktifkan alokasi dan tautan. Purge akun menghapus occurrence, rekaman idempotensi dan audit terkait pemilik.
