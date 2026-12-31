# Android · kandidat B10

Dari direktori kosong, jalankan `git clone -b development https://github.com/ingGhost/cakar-mobile.git` lalu `cd cakar-mobile`. Siapkan [layanan lokal](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Fresh-Clone.md) untuk login. Tetapkan SERIAL dari adb devices sebelum menginstal APK.

Versi dan checksum terakhir tercantum di [manifest backend](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/b10-local.json). Untuk membangun ulang, gunakan commit mobileSource yang dicatat. Perbedaan sertifikat debug lokal dan toolchain dapat mengubah hash. Untuk UAT gunakan bin/local start pada backend dan konfigurasi emulator yang dilacak Git. Android Emulator menjangkau API host melalui 10.0.2.2. Perangkat fisik memerlukan konfigurasi jaringan tersendiri.

Gunakan checkout development bersih. Di Ubuntu 24.04 pasang Git, curl, unzip, xz-utils, zip, libglu1-mesa dan unduh Flutter stable 3.50.4 dari arsip resmi Flutter (Dart 3.14.4 sudah disertakan). Pasang JDK 25 terpisah dan Android Studio dari developer.android.com. Di SDK Manager pilih command-line tools, platform-tools, emulator, platform 34 untuk plugin, platform dan build-tools 36.0.0 untuk aplikasi, serta image Google APIs 26 dan 37 jika tersedia. Terima lisensi setelah peninjauan. Siapkan JAVA_HOME, ANDROID_HOME dan PATH hanya untuk terminal proyek. Contoh setelah SDK aktif di PATH.

```bash
flutter --version
flutter doctor -v
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
bin/apk local
adb devices
adb -s "$SERIAL" install -r build/app/outputs/flutter-apk/app-local-debug.apk
adb -s "$SERIAL" shell monkey -p id.cakar.app.local 1
```

Pilih SERIAL dari emulator uji. Bila signature berbeda, hentikan dan gunakan AVD baru. Jangan hapus aplikasi pengguna. Mulai [layanan UAT](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Local-UAT.md) dahulu, termasuk worker purge. Build ini mengaktifkan penghapusan akun sintetis. Harapkan login atau sesi pulih tanpa crash, akses dompet dan pengaturan. Log diagnostik tidak boleh memuat token.

## Signing produksi · setelah persetujuan

Gunakan mesin privat dengan checkout bersih. Simpan keystore, cadangan terenkripsi dan berkas konfigurasi di luar repo. Jangan membuat kunci pengganti untuk aplikasi yang sudah dirilis. Berkas Java properties mode 0600 berisi storeFile (jalur absolut ke keystore privat), keyAlias, storePassword dan keyPassword. Simpan nilai lewat pengelola rahasia. Salin config/prod.example.json ke direktori privat mode berkas 0600. Isi URL HTTPS terverifikasi serta konfigurasi klien aplikasi Firebase Android id.cakar.app, tidak pernah Admin SDK. Aktifkan penghapusan hanya sesudah worker teruji. Gunakan sidik jari SHA-256 sertifikat dari inventaris signing yang disetujui (64 digit heksadesimal tanpa pemisah).

```bash
export CAKAR_SIGNING_PROPERTIES="$HOME/.config/cakar/signing.properties"
export CAKAR_CERT_SHA256="$(cat "$HOME/.config/cakar/release-cert.sha256")"
bin/apk prod "$HOME/.config/cakar/prod.json"
unset CAKAR_SIGNING_PROPERTIES CAKAR_CERT_SHA256
```

Skrip memverifikasi signature, sertifikat, application ID, minSdk 26, targetSdk 36 dan INTERNET. Manifest berdampingan dengan APK mencatat Git SHA, ukuran dan SHA-256. Simpan juga versi dari output aapt, provenance SDK, catatan perubahan, persetujuan dan hasil install/update. Naikkan build number di pubspec.yaml melalui PR sebelum distribusi berikutnya. Jangan menaikkan minimum sebelum kanal unduhan nyata terverifikasi. Jika verifikasi gagal, jangan mendistribusikan keluaran. APK debug lokal tidak dapat menguji upgrade id.cakar.app.

## Development dengan Firebase nyata

Gunakan langkah README dan file klien privat mode 0600. Hanya dev debug menerima origin HTTP persis 127.0.0.1 port 8002. Reverse ADB meneruskan trafik ke host tanpa membuka Console ke LAN. Ulangi reverse setelah koneksi putus. Untuk APK mandiri jalankan perintah berikut setelah reverse aktif.

```bash
bin/apk dev
adb -s "$SERIAL" install -r build/app/outputs/flutter-apk/app-dev-debug.apk
sha256sum build/app/outputs/flutter-apk/app-dev-debug.apk
```

Setelah selesai gunakan `adb -s "$SERIAL" reverse --remove tcp:8002`. Untuk ponsel melalui Wi-Fi gunakan wireless debugging yang dipasangkan secara privat dan reverse yang sama. Tanpa ADB gunakan origin HTTPS Development tepercaya yang hanya meneruskan API, lalu ganti API_BASE_URL saat flutter run. Jangan membuka Console, menggunakan HTTP LAN atau menonaktifkan validasi TLS. Prod dan staging tetap HTTPS. UAT local hanya memakai Auth Emulator serta API 10.0.2.2 port 19080.
