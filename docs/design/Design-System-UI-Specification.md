# CAKAR — Design System & UI Specification v1.0

**Tanggal:** 26 Desember 2026  
**Status:** Rancangan spesifikasi untuk review Product Owner; high-fidelity mobile dan Console sudah disetujui sebagai arah desain.  
**Cakupan:** Complete MVP, Flutter Android-first dan Laravel Super Admin Panel (desktop-first, responsive).  
**Acuan:** PRD v1.0, IA & User Flow v1.0, Brand Guidelines v1.0, Wireframe v1.0 mobile/admin, prototipe HTML mobile/admin v1.0, Product Decision Register. Dokumentasi akan dikonsolidasikan sebelum development. Tidak termasuk code production.

## 1. Kontrak implementasi dan source of truth

1. Keputusan PO terbaru tercatat > requirement dan business rule PRD > IA/flow disetujui > spesifikasi ini setelah review. TDD/API mendetailkan implementasi, tidak mengubah aturan produk.
2. Logo master dari brand kit; token warna asli menjadi sumber exact values. Prototipe referensi layout, bukan data model, formula saldo, endpoint, atau kebenaran status. Jika prototype hanya memberikan aksi demo, implementasi wajib mengikuti flow PRD/IA, bukan menyalin toast simulasi.
3. design-tokens.json adalah aturan visual machine-readable. component-contracts.json berisi kontrak komponen reusable. screen-contracts.json memetakan 46 screen mobile dan 25 screen admin ke requirement/flow, komponen, field/konteks, tindakan, state dan acceptance. Screen IDs stabil, bukan route atau endpoint teknis final.
4. Jangan salin angka, email, nama merchant, chart, status, tanggal contoh ke database/runtime. Semua financial values berasal server. No unnecessary decoration; fokus pada informasi dan aksi.
5. Keputusan OPEN dari IA §8 tetap terbuka kecuali PO eksplisit mengunci. Review spesifikasi tidak otomatis menyelesaikan kebijakan finansial, retensi, framework, hosting, auth security, feature gating, atau release.
6. High-fidelity preview telah dicek syntax dan rendering string via VM; belum ada browser/device visual QA. Sebelum release, implementasi harus diuji visual, accessibility dan end-to-end. Flutter/Laravel repository belum dibuat.

## 2. Brand assets & penggunaan

- Logotype lowercase cakar (Ledger C), master SVG path; jangan ganti font wordmark. Primary pada surface terang, reverse pada graphite/dark; mono bila konteks perlu. Brand kit menentukan clear space dan launcher/adaptive foreground. Logo untuk auth/mobile, Console sidebar/login/header; bukan setiap app bar.
- Product name CAKAR; Console diterima sebagai arah desain panel. Tagline usulan “Catat. Kelola. Kendalikan.” Domain pilihan cakar.id belum bukti kepemilikan.
- Manrope 700 heading; Inter 400/700 body dan data. Font lokal dengan izin OFL; fallback sistem saat asset gagal, bukan remote CDN.
- Iconography: outline, stroke 1.75–2 px, 24 dp mobile / 20 px desktop, 16 px compact. Satu icon set konsisten saat TDD; label/TalkBack/aria. Icon alone hanya bila makna umum jelas (back, close, visibility, search). Ikon bank/wallet netral.

## 3. Color tokens — exact brand palette

| Semantic role | Light | Dark | Penggunaan |
|---|---|---|---|
| background | #F7FAF9 | #111B1A | Canvas |
| surface | #FFFFFF | #222B2A | Card, form, table, dialog |
| surfaceTint | #ECF7F3 | #193933 | Highlight, selected, chip |
| primary | #222B2A | #43D1AC | Primary CTA adaptif |
| accent | #43D1AC | #43D1AC | CTA catat, progress |
| text | #162D2A | #ECF7F3 | Text utama |
| textSecondary | #526662 | #B7C9C3 | Label, helper, metadata |
| border | #DCE8E4 | #3A4C48 | Divider dekoratif |
| onPrimary | #FFFFFF | #162D2A | Label primary CTA |
| onAccent | #162D2A | #162D2A | Label CTA teal |
| accentText | #08745C | #43D1AC | Link, selected, focus |
| income | #127149 | #75E2B0 | Masuk/success |
| expense | #B83F44 | #FFB1B2 | Keluar/destructive |
| warning | #8B5C0B | #F1C475 | Overdue, warning, unknown |
| transfer | #3565A8 | #9EC3FF | Internal movement/info |

- Dark balance card dan console sidebar fixed graphite #222B2A, white/Mint text, dim #B7C9C3, divider #3A4C48, teal action dan dark ink. Dark theme memerlukan boundary yang terlihat.
- Target WCAG AA body >=4.5:1, large >=3:1; essential control boundary/focus >=3:1 terhadap adjacent colors. Border dekoratif bukan satu-satunya indikator input. Teal pada putih ~1.92:1; jangan gunakan sebagai teks/icon penting pada light surface. Dark Ink pada Teal ~7.59:1; white pada graphite ~14.51:1. Validasi actual widget, disabled, overlay, charts.
- Status tidak hanya warna: label/ikon, sign (+/−), status unpaid/partial/paid/overdue, unknown “Belum diketahui” bukan nol. Neutral untuk non-income/expense; transfer token untuk transfer.
- Light/Dark/System mobile, Light/Dark web; follow-system web usulan. Persist preference, tidak mengubah data. Default theme/language terbuka D-10. Theme switch tidak menghilangkan draft/filter atau membuka saldo yang disembunyikan.
- Destructive: expense token untuk teks/border + label, dialog impact. Success toast text+check, server-confirmed only.

## 4. Typography, scale, spacing

| Style | Family / weight | Mobile sp / line height | Web px / line height |
|---|---|---|---|
| display / balance | Manrope 700 | 32 / 40 | 32 / 40 |
| page title | Manrope 700 | 24 / 32 | 30 / 38 |
| section title | Manrope 700 | 20 / 28 | 20 / 28 |
| card title | Manrope 700 | 16 / 24 | 16 / 24 |
| body large | Inter 400 | 16 / 24 | 16 / 24 |
| body | Inter 400 | 14 / 20 | 14 / 20 |
| emphasis | Inter 700 | 14 / 20 | 14 / 20 |
| caption/label | Inter 400/700 | 12 / 16 | 12 / 18 |
| amount entry | Manrope 700 | 32 / 40 | 32 / 40 |

- Tabular figures financial, align right numeric columns; format long Rupiah tanpa cut digit signifikan; grow/wrap. Respect system text scaling and scroll.
- Spacing base 4; 4,8,12,16,20,24,32,40,48. Mobile page padding 16, form gap 12–16, section 16–24, card inner 16. Web page 24–32 (12–16 compact), table row 48–56 min, gap 16–24, card inner 16–20.
- Radius 8 small, 12 input/buttons, 16 card, 20 balance, sheet top 24 (extension), pill 999. Subtle border/shadow. 
- Minimum mobile interactive 48×48 dp (glyph 20–24); web standard button min 40px and accessible touch 44–48. Focus visible. Jangan copy dimensi 38/42px prototype ke Flutter jika melanggar touch minimum.
- Motion proposal 150–250 ms, respect reduced motion. Loading based on actual status.

## 5. Layout and responsive specification

### Flutter mobile
- Safe areas for bars/keyboard. Portrait body scrollable; review 320,360,390,412 dp widths and 2x font scaling; preview device frame bukan UI.
- Four destinations Beranda M-10, Transaksi M-20, Tagihan M-60, Lainnya M-80. Catat (+) M-30 opens bottom sheet, not tab. Persist per-tab scroll/filter; back restores previous; detail/form in navigation stack. App lock/bootstrap outside private shell; no private data behind lock.
- App bar title, back if detail, relevant action. Dashboard hierarchy: period → current total balance and income/expense → estimate free balance with uncertainty → shortcuts → wallets → bills/debt → recent tx. Current balance not period historical.
- Form vertical, required and optional labels, inline error. CTA above keyboard/nav or scroll into view. Routine expense no extra review; review transfer/adjustment/destructive/high impact. Pickers/search sheet or full screen; preserve draft when create/pick category/wallet/merchant; return ID, not label. Empty create CTA. Suggestions personal algorithm D-10, optional photo excluded MVP per PRD pending D-17.
- Charts legend, values, drilldown filtered list, accessible list/table alternative; empty chart safe. Unknown amount and overdue separately.
- Platform back closes sheet before previous screen; unsaved abandon confirmation. No direct financial mutation from checkbox.

### Laravel web — CAKAR Console
- Desktop-first; >=1200 permanent sidebar ~248px, topbar 72, content max 1600 fluid; 950–1199 compact sidebar ~210–248; <=950 stack multi-column; <=730 drawer with backdrop, topbar 64. Table scroll within table, not body. Proposed breakpoints reflect prototype; verify keyboard and 200% zoom.
- Sidebar groups Dashboard, Users, Financial Data, App Management, Plans & Entitlements, Audit & Monitoring, Admin Account. Active label+indicator, breadcrumb, title and global role. Login separate from mobile; unauthorized screens no private data.
- Dashboard global counts, financial aggregates, app status and audit activity. Period/definitions from PRD; active 30 days proposal only.
- Lists page title/create where supported, filter owner/period/status/type, table sticky header, right numeric, pagination/total. Server-side filter/sort/pagination per TDD; preserve filters. Empty vs no result distinct. Avoid unnecessary sensitive payloads.
- Owner ID and identity visible list/detail/form/confirm. User drilldown carries owner context. Create requires owner selection; edit/correction owner immutable. Server revalidate resource/owner. No impersonation or raw DB edits.
- Drawer/dialog desktop 480–520, full compact, focus trap/restore, Esc if safe. Before/after, date, reason, source reference for corrections. Never edit derived totals/status or delete ledger legs. Confirm action, owner, impact, mandatory reason for sensitive/destructive. Submit lock, error preserves input, stale conflict re-review. Real audit backend only.
- All 25 screen modules share domain with mobile. Super Admin global not limited by package; auth, validation, audit still apply. Maintenance/version/flag mobile gate not admin recovery. Feature flags separate plan/entitlement, all MVP Free, no billing UI.
- Config/version/maintenance/flag/announcement: draft → preview scope/effective values → validate → confirm → publish → show active config and audit. Invalid publish cannot overwrite active; remote config no executable content. Precedence D-08/11.
- System states skeleton, empty reset filters, validation, forbidden generic, conflict refresh/review, retry, expired reauth. Request ID if available, no stack trace/private token.

## 6. Reusable component catalogue

Exact component contracts in component-contracts.json. Logical IDs stable; class names/library choices TDD. All take typed view models rather than raw payloads.

| ID | Component | Use |
|---|---|---|
| C01 | AppShell / Navigation | Four destinations, Catat modal, web sidebar + breadcrumb |
| C02 | Header / Toolbar | Title, back, contextual actions, period |
| C03 | Text / Currency | Labels, tabular IDR, sign, status |
| C04 | Button / IconButton | Primary, teal, secondary, ghost, destructive |
| C05 | Input / AmountField | Required, optional, validation, numeric, mask |
| C06 | Select / SearchPicker | Type/wallet/category/merchant/owner |
| C07 | Segmented / Tabs / Toggle / Checkbox | Accessible selection, no paid without review |
| C08 | Card / StatCard / BalanceCard | Current balance distinction, KPIs, shortcut |
| C09 | ListRow / History / WalletCard | List summary and source navigation |
| C10 | StatusBadge / Progress | Semantic status, counts, unknown |
| C11 | BottomSheet / Dialog / Drawer | Quick Action, confirm, review |
| C12 | DataTable / FilterBar / Pagination | Admin data, audit, stable owner/filter |
| C13 | Chart / Legend / DataAlternative | Distribution, trend, accessible values |
| C14 | SystemState / Banner / Toast | Loading, empty, error, conflict, offline, success, gates |
| C15 | Security/AuthForm / PIN | Mobile/admin auth, app lock, reset |
| C16 | CommitReview / AuditDetail | Impact, before/after, owner, reason, source |
| C17 | SettingsForm / EntitlementMatrix | Draft/publish, plan+flag effective access |
| C18 | Date/PeriodPicker | Effective date, calendar month/year, timezone D-06 |

## 7. Financial UI invariants

- IDR integer display: Rp 1.250.000, −Rp 25.000. Exact integer/decimal server contract, no float for storage/calculation. Numeric input positive, separator display, server validation. Unknown != Rp0; signed domain context. Wallet archived with balance counts in current total but excluded from new picker. Category archive retains history.
- Dashboard actual balance all wallets, not income minus expense; period controls report/liabilities, current balance unchanged. Estimation separate; overdue/unknown D-04. Hide amounts where approved D-10; no leak via semantics/tooltips. 
- Transfer source != destination, fee separate expense, two legs atomically related. Adjustment specified target balance, server delta; not income/expense. Manual edit/void via source; linked transaction redirects, not arbitrary deletion.
- Debt/receivable new vs already existing, wallet only when new; principal not ordinary income/expense; separate fee/interest. Payment <= remaining principal, paid only zero. Linked installment updates loan and occurrence together.
- Bill checkbox opens payment review, create or link matching existing. Existing link no second debit. Unknown actual amount confirmed; individual period amounts, preserve history. Ordinary partial policy OPEN D-02. No auto-payment. Finite installment displays period 2/6 separately from 1 of 6 paid, no month 7, completed iff all obligations closed, overdue preserved. Early payoff allocations and unknowns must be confirmed, not guessed.
- No client-derived authoritative balance/paid status. Success only after server commit, timeout uncertain until reconcile. Idempotency key per logical mutation until final confirmation. Exact API codes/policy TDD.

## 8. UI acceptance criteria

| ID | Criterion |
|---|---|
| UI-QA-01 | All 71 screen IDs accessible only through authorized paths and mapped to flow/requirement. |
| UI-QA-02 | Theme retains draft/filter/focus; contrast/icons legible; fonts licensed. |
| UI-QA-03 | Mobile 320/360/390/412 widths and font scaling, keyboard/system gestures safe; 48dp targets. Web 360/730/950/1200/1440 and 200% zoom, no accidental body horizontal scroll. |
| UI-QA-04 | Keyboard-only web and TalkBack mobile, status announced, dialog focus restore/Esc and reduced motion. |
| UI-QA-05 | Tab state, Quick Action modal, back/pickers restore context/draft; optional fields skippable; quick entry median <=10 sec under test conditions. |
| UI-QA-06 | Inline validation and retry preserve draft; double submit, timeout, stale edit no duplicate or premature success. |
| UI-QA-07 | Empty/offline/loading/forbidden/auth expired/maintenance/version states consistent; no fake saved offline. |
| UI-QA-08 | IDR, long amounts, unknown vs zero, signs, current vs period, hide balance no leakage. |
| UI-QA-09 | Existing bill link no extra debit; paid/partial/overdue authoritative; installment progress and early payoff accurate. |
| UI-QA-10 | Archived wallet/category not offered for new entry; history persists, correct type and personal suggestions. |
| UI-QA-11 | Admin owner visible/selected; scoped filter retained; sensitive/destructive impact/reason; no DB or credential exposure. |
| UI-QA-12 | Config preview/validation/publish; maintenance recovery; version, flag, plan effective access; server enforcement; no future feature UI. |
| UI-QA-13 | Audit read-only, sanitized errors, request correlation; global role no bypass domain. |
| UI-QA-14 | Compare implementation screenshots to reference, both themes, content/loading/empty/error/critical flows; record visual acceptance. |
| UI-QA-15 | PRD QA-01–25 unchanged; cross-repo regression and PO device validation before release. |

## 9. Engineering handoff

Flutter: semantic ThemeData/extensions and shared components; Material principles, local fonts, safe areas, approved logo. Exact library/navigation/state TDD; do not assume Riverpod. Use screen IDs in test metadata, tokens not raw hex, localization-ready strings, no formula in widget, server DTO and state.

Laravel: shared CSS variables or Tailwind/theme integration (library decision TDD); desktop density. Admin shell, typed components, action presenter and shared domain services with REST. No direct DB action or financial formula in Blade/JS; no secrets/client log. Filament not locked.

Both repos carry same token version and screen contracts. Work items/tests/screenshots reference requirement, flow, screen, component IDs. Review token/layout changes and resolve business conflict with PO. Prototype HTML is visual reference only, not copy-to-production or replacement tech stack.

## 10. Documentation and remaining decisions

PO wants one master package before development: Human PDFs/Word (full PRD/IA/brand/wireframe/UI spec/TDD/ERD/API/backlog/QA) + Codex Markdown/JSON/OpenAPI/diagrams/design assets/previews/test matrix/AGENTS. This checkpoint not final package. D-18 approved visual direction; tagline and device QA still pending; all other OPEN items unchanged. Before TDD resolve D-01–08, D-10–11, D-13–17 and D-09/12 where applicable. No app repo started.

## Mandatory iconography and receipts — revision 1.1
CR-002: icon-registry.json is canonical for all navigations, categories, wallet types, transaction types, merchant (store), obligations, actions, status and states. Category picker displays whitelist in grid with labels/search and selected state; icon_key required on create/update; tag default. Show icon + label for semantic rows, chips, graphs legends and menu. Fallback for missing legacy data; validate at backend. 24dp/20px standard; 48dp touch target; labels TalkBack/ARIA, never convey status only via color. CR-001: optional camera/gallery, preview, upload retry, delete in manual transaction form/detail; admin private viewer and audit. Old mockups are visual references; these contracts override omissions.

## B02-R

Layar awal M-00, pemulihan M-90, dan komponen status mengikuti [Addendum Mobile UX & Performance v1.1](../architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](../development/B02-R-PHASE-REVIEW.md).
