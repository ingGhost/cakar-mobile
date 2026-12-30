# B09 — Backlog verifikasi mobile

Keputusan PO setelah B02-R. Bukti terdahulu tetap berlaku untuk versi dan target yang dicatat. Status di bawah berlaku untuk kandidat terbaru dan pengujian ulang lintas fitur MVP sebelum rilis. Simpan versi, SHA APK, API perangkat, log tersanitasi, hasil tiap alur, dan bukti perbaikan.

| ID | Status | Kriteria terkait | Verifikasi B09 |
|---|---|---|---|
| MQA-01 | PARTIAL | Q01–03, Q12 | Build APK normal local, instalasi baru dan upgrade, API 26 dan Android terbaru, koneksi ke cakar_local dengan Auth Emulator, offline dan retry. |
| MQA-02 | PARTIAL | Q04–07, AUTH-04 | Flutter integration dan E2E dari splash sampai logout, onboarding sampai transaksi pertama, auth dev HTTPS bila tersedia, owner switch, revokasi dan gerbang. |
| MQA-03 | DEFERRED | Q08–10, WAL-01–05 | Regresi mobile komprehensif tiap fitur MVP, ledger, pagination dan idempotensi pada jaringan buruk. Data sintetis finansial hanya pada target uji. |
| MQA-04 | PARTIAL | Q11, UX-06 | Visual regression terang/gelap, ID/EN, skala teks, TalkBack, keyboard, ukuran target sentuh dan kontras. |
| MQA-05 | PARTIAL | Q13, UXP-01–11 | Profil startup 20 peluncuran, hitungan request, scrolling dan memori. Investigasi ulang dua timeout API 37 dan peringatan penghentian opt-out Impeller. |
| MQA-06 | DEFERRED | TRX-04/05, UX-03/06 | M-23/25/81, simpan kategori langsung ke draft, pindah akun, arsip, pencarian, picker ikon dan tempat opsional di perangkat. |
| B03-002 | DEFERRED | TRX-01 TRX-02 TRX-03 TRX-04 TRX-05 | AUTH-04, M-20–25. Uji alur pertama, filter, jumlah besar, pemutusan koneksi, pergantian akun dan koreksi lintas periode pada APK. |
| B03-003 | DEFERRED | TRX-06 | M-21–25, QA-26a. Kamera dan galeri, hapus salinan cache, preview, kehilangan koneksi, proses mati dan retry, ganti dan hapus, review visual CR-001, uji R2 privat berizin. |
| B04-001 | DEFERRED | DEB-01 DEB-03 | M-50–52, MF-07. Cek pinjaman baru dan lama, dua jenis, status, tanggal, konfirmasi kas negatif, pemuatan detail dan presisi IDR. |
| B04-002 | DEFERRED | DEB-02 DEB-04 | M-51–53, QA-07/08. Verifikasi bunga masuk dan biaya keluar, pelunasan, dompet negatif, koreksi dan pembatalan, status setelah refresh. |
| B05-001 | DEFERRED | BIL-01 BIL-02 BIL-03 BIL-05 BIL-09 | M-60–65. Pilih bulan, tempo pendek, tunggakan dan progres. Cek 180 periode, input bertahap, performa dan sinkronisasi setelah pergantian bulan. |
| B05-002 | DEFERRED | BIL-04 BIL-07 | M-61/63, QA-09/10/14. Konfirmasi target, transaksi manual lintas bulan, bunga, tap ganda dan refresh saldo setelah gangguan koneksi. |
| B05-003 | DEFERRED | BIL-06 BIL-08 | M-61/63–65, QA-13. Verifikasi periode lama, perubahan serentak, konfirmasi seluruh sisa, pembatalan, unlink dan pemulihan jaringan pada APK. |
| B06-001 | DEFERRED | REP-01 REP-02 | M-10 dan M-70. Periksa beranda normal, perubahan bulan, kondisi kosong, jaringan, negatif, scaling dan alur navigasi. |
| B06-002 | DEFERRED | REP-03 REP-04 REP-05 | M-70–73. Uji perpindahan filter, grafik kosong dan aksesibilitas, drilldown posting dan rekonsiliasi pada APK. |
| B07-001 | PARTIAL | UX-01 UX-02 UX-03 UX-04 UX-05 | M-08, M-10, M-30, M-80–85. Ukur Catat rutin, cek tema, terjemahan, nominal dan semantics, app switcher, PIN saat restart, reauth dan timeout pada APK. |
| B07-002 | PASS lokal API 26 | REM-01 REM-02 REM-03 REM-04 | [M-84](../development/B09-LOCAL-QA.md#pengingat-android). Izin, reboot, zona profil, logout/login, konten privat dan pembukaan riwayat teruji. Perpindahan ke akun berbeda dan perilaku OEM tetap dalam QA lintas fitur. |
| B08-003 | PARTIAL | ADM-10–12, M-11, UI-QA-12/13 | Periksa publikasi, target dan expiry di APK, navigasi keyboard Console, dan korelasi audit dengan operasi aktual. |

[Hasil APK reguler dan sisa kriteria](../development/B09-QUALITY-EVIDENCE.md). PARTIAL menandai bukti API 26 yang sudah ada dan pekerjaan yang masih terbuka.

[B09 MVP review](../development/B09-MVP-REVIEW.md) mencatat APK, paging, batas pengujian media dan status tiap grup.
