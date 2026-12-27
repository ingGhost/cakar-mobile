# B09 — Verifikasi QA lokal dan origin HTTPS

PO memilih `cakar_local`, Firebase Development, dan disk privat lokal untuk B09. Skenario finansial sintetis serta pengujian purge tetap dijalankan pada `cakar_test`. VPS, Compose, HTTPS permanen, bucket R2 dan pengujian pemulihan remote berstatus **DEFERRED**.

| Cakupan | Hasil aktual |
|---|---|
| HTTPS origin | Proses Laravel sebelumnya memakai superuser. Origin tunnel kini menjalankan `bin/serve-local serve-https-origin` di 127.0.0.1:8001. Preflight memverifikasi PostgreSQL 17, `cakar_local.cakar`, dan `cakar_local_app` non-superuser. Smoke publik mengembalikan 200/200/401 dengan header yang diwajibkan. |
| Firebase nyata pada HTTPS | Akun sintetis terverifikasi menghasilkan token yang mencapai Laravel. `GET /me` memberi 403 ketika profil belum tersedia, 403 setelah identitas dinonaktifkan, lalu 401 setelah akun Firebase sintetis dihapus. Pemeriksaan runtime memastikan profil lokal tidak terbentuk. Dev APK Android API 26 membuka login dari tunnel dan menangani kredensial yang ditolak. Provisioning dan cold restore akun Firebase yang sah lewat dev APK masih PARTIAL. |
| Android alur tulis | Integrasi pada API 26 membuat dua dompet, mentransfer Rp 5.000 dengan biaya Rp 1.000, memverifikasi saldo asal Rp 94.000, membaca delta adjustment −Rp 4.000 dari server dan mengonfirmasi saldo Rp 90.000. Skenario lulus setelah harness menunggu dan mengisi dialog adjustment yang terlihat. |
| Periode dan zona waktu | PostgreSQL lulus 1 tes dan 28 asersi untuk QA-15. Transaksi 31 Desember dan 1 Januari dipisahkan menurut tanggal efektif. Koreksi Desember memperbarui penutupan Desember dan saldo pembuka Januari. Default bulan mengikuti zona akun pada batas UTC. |
| Console browser | Chrome melalui HTTPS loopback di `cakar_test` menguji password, penolakan TOTP salah, dan penerimaan TOTP benar. Sebelas halaman dapat dibuka. Filter audit menolak UUID invalid. Pratinjau konfigurasi dapat dibuka dan modal publikasi meminta autentikasi sensitif. Keyboard memfokuskan tautan Skip to content. Pengujian setiap aksi mutasi dan tinjauan aksesibilitas lengkap masih terbuka. |
| Pemeriksaan backend | Laravel 97 tes dan 473 asersi, Pint dan Larastan lulus pada batch ini. |
| Migrasi | `2026_12_28_000015_add_announcement_revision` maju di `cakar_local` sebagai batch 13 setelah verifikasi status `cakar_test`. Grant lokal belum bertambah. |

## Defect

- **B09-MVP-06 · Cache Console.** Browser berhasil melalui MFA, tetapi dashboard yang dirender kosong karena cache Filament diwarisi dari mode Console nonaktif. Mode aktif dan nonaktif kini mempunyai direktori cache berbeda. Tes kedua mode memeriksa path. Browser kemudian menampilkan 11 menu dan membuka seluruh halamannya.
- **B09-MVP-07 · Origin HTTPS memakai role terlalu luas.** Perintah origin mematok role runtime lokal yang sudah ada, memverifikasi bahwa role bukan superuser, membandingkan proyek Firebase server/klien dan hanya bind ke loopback. Tunnel dan URL yang sama berhasil digunakan kembali.
- **B09-MVP-08 · Rilis lokal belum mengaktifkan semua fitur.** Metadata read-only mengonfirmasi belum ada role LOGIN Console dan purge yang disetujui, fungsi purge akun, atau hak kolom pengumuman di `cakar_local`. Provisioning disiapkan dan diverifikasi bertahap di `cakar_test`, sesuai persetujuan terpisah. Backend HTTPS tetap memakai `cakar_local_app`.

## APK debug

| Flavor | SHA-256 | Lokasi |
|---|---|---|
| local | `ff96b30b2bd29ca7184e86b88867668c62ff18f2c4150ff012c8831f7734ebc3` | `build/app/outputs/flutter-apk/app-local-debug.apk` |
| dev | `0f8d0ffa3ab2faa9c3fd9a42017ef3e2742d58fffa3dd1b326d58b7772db21d6` | `build/app/outputs/flutter-apk/app-dev-debug.apk` |

Artefak debug lokal dibangun kembali tanpa fixture autentikasi setelah Flutter integration. Gate personal release masih terbuka untuk kriteria fungsional, aksesibilitas, visual, dan provisioning lokal yang belum memperoleh bukti penuh.
