# QA plan and scenario matrix
All cases NOT RUN until implementation. Acceptance gates: all feature IDs complete; 100% AC pass; no critical/high defects; actual Android PO device + admin web; restore and security; no pretend test run. Use original PRD QA-01–25 plus updated cases below. Test isolated PostgreSQL 17, never production. Tests per layer: pure ledger/math dates, DB transaction/constraint/ownership/concurrency, API schema, Flutter widget/DTO/accessibility, Filament session and action, E2E Android + web, deployment/restore.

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



## Additional concrete cases
| Case | Fixture / action | Expected |
|---|---|---|
| QA-26a | Save manual Rp15.000 without receipt; attach PNG; replace; delete | one event, same balance, one active private image, old object cleaned |
| QA-26b | Oversize/invalid image, network fail, retry same key, other owner attempts GET | safe rejection, transaction remains saved; no duplicate; 404 cross-owner; no public URL; EXIF stripped |
| QA-27a | Provision both seed sets; custom category picker rename/archive | every category nonnull valid icon, same icon across form, suggestion, detail, report, admin; archive preserves history |
| QA-27b | Legacy missing key, invalid new key; dark theme/TalkBack/keyboard | tag fallback/migrate; API reject invalid; contrast, accessible labels, no icon-only status |
| QA-28a | Concurrent same-key and two different payments over cap | one replay or conflict; exactly balanced, remaining nonnegative |
| QA-28b | Same key different payload, timeout, stale revision, negative confirmation | 409 mismatch/stale; retry original; only confirmed fresh state posts |
| QA-28c | Backdated edit after adjustment, repayment before origin, future actual | reversal on origin date, fixed adjustment delta; invalid dates rejected |
| QA-28d | Unknown target estimate then partial, February day31, early payoff | partial not paid until confirmed; clamp; no >N generation; allocations exact |
| QA-28e | Account deletion + restore backup containing account | revoke immediately; tombstones reapplied, no resurrection; data/objects purged |
| QA-29 | 2 of 6 installments, overdue previous occurrence, current estimate with unknown target | period n/N distinct from paid count; arrears visible separate; unknown flagged; no double debt subtraction |
| QA-30 | Admin MFA, target owner, maintenance recovery, flag overrides | admin authenticated separate, audit reason, mobile denied, config reachable only safe public fields |
| QA-31 | Disable notification, logout, OS denied, changed due date | no stale/sensitive notifications; no failure of finance flow |
| QA-32 | Android system theme, Indonesian/English, offline cold start, app lock | no stale private cold start; localized UI and storage privacy; no offline posting |
| QA-33 | Remote release digest rollback + restore drill | same image manifest promotion, health/smoke, no volume deletion; documented actual RPO/RTO |

## Record evidence
For each test store commit SHA, environment, build, run date, result and sanitized artifact; defect severity/owner/retest. Manual QA checklist all 71 screens, loading-empty-error-offline/maintenance/update/locked states as applicable. Evidence in private repo without actual personal data.

## B02-R

Kriteria B02-R-Q01–13 mengikuti [Addendum Mobile UX & Performance v1.1](../architecture/CAKAR-Mobile-UX-Performance-Addendum-v1.1.md). [Bukti dan kriteria review](../development/B02-R-PHASE-REVIEW.md).

## B05-003 · Kriteria tambahan BIL-06, BIL-08 dan QA-13

1. Jadwal berikutnya memperbarui periode scheduler yang memenuhi syarat. Nama, catatan, kategori, wallet dan pembayaran tetap sama pada periode lalu, parsial, lunas dan koreksi manual. Perbaikan setelah jeda tidak mengisi bulan jeda.
2. JSONB memuat persis empat kunci metadata. Tolak snapshot lintas pemilik, dompet pembayaran arsip dan sumber lama tanpa bukti. Konflik revisi dengan pembayaran paralel tidak memindahkan uang. Purge menghapus snapshot satu akun tanpa mengubah akun lain.
3. Tolak pelunasan ganda, tidak lengkap atau nominal tidak pasti. Pembatalan membuka kembali alokasi dan membalik mutasi tepat sekali. Unlink mempertahankan pengeluaran manual. Konfirmasi jeda dan pelunasan harus eksplisit.
4. Bukti PostgreSQL dan Flutter ada pada DEVELOPMENT-STATUS.md. Verifikasi APK, aksesibilitas dan alur lengkap ada di B09-MOBILE.md.
