# CAKAR Mobile

Aplikasi Android Catat Keuangan Harian. [Setup Flutter, APK, signing](docs/development/B10-ANDROID.md) · [Instalasi backend](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Fresh-Clone.md) · [Launcher dan akun uji](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/Local-UAT.md) · [Bukti B09](https://github.com/ingGhost/cakar-backend/blob/development/docs/development/B10-NATIVE-QA.md) · [Matriks](docs/qa/Requirement-Acceptance-Matrix.csv) · [Deploy dan rollback](https://github.com/ingGhost/cakar-backend/blob/development/docs/deployment/VPS.md).

## Development harian

Jalankan `composer run dev` di backend. Siapkan berkas klien Android Firebase Development seperti di bawah, tanpa kredensial Admin SDK. Pilih serial AVD atau ponsel USB yang Anda percayai.

```bash
flutter pub get --enforce-lockfile
adb devices
read -rp 'Serial Android? ' SERIAL
adb -s "$SERIAL" reverse tcp:8002 tcp:8002
flutter run -d "$SERIAL" --flavor dev --dart-define-from-file="$HOME/.config/cakar/firebase-dev-client.json" --dart-define=API_BASE_URL=http://127.0.0.1:8002
```

`bin/apk dev` menghasilkan APK debug untuk jalur yang sama. Lihat [instalasi dan jaringan](docs/development/B10-ANDROID.md). Profil ini menggunakan cakar_local dan Firebase Development nyata. Untuk fixture gunakan profil local di bawah.

## Mulai dengan data sintetis

Setelah setup PostgreSQL dan API, jalankan `bin/local start` di backend. Buka AVD dengan Android 26 atau lebih baru lalu dari root mobile gunakan SDK yang sudah aktif.

```bash
flutter pub get --enforce-lockfile
flutter run --flavor local --dart-define-from-file=config/local.emulator.json --dart-define=CAKAR_ACCOUNT_DELETION_ENABLED=true
```

Tekan q untuk menghentikan Flutter. Untuk APK debug mandiri gunakan `bin/apk local`. Hentikan backend dengan `bin/local stop`. Gunakan hanya akun fixture di direktori yang dilaporkan launcher.

## Dokumentasi repository

Mulai dari [indeks dokumen dan checksum](docs/README.md), [keputusan dan urutan otoritas](docs/development/DOCUMENTATION-AUTHORITY.md), [status pengembangan](docs/development/DEVELOPMENT-STATUS.md), [alur kerja Git](docs/development/DEVELOPMENT-WORKFLOW.md), [kepemilikan kontrak API](docs/api/README.md), dan [changelog](CHANGELOG.md).

## Toolchain native

Jalankan dari root repository pada Ubuntu 24.04. Perintah aktivasi mengatur PATH, JDK, Android SDK, dan Flutter untuk sesi shell saat ini.

```bash
# Gunakan Flutter, JAVA_HOME dan ANDROID_HOME yang aktif
flutter --version
flutter doctor -v
flutter pub get
```

| Komponen | Versi baseline |
|---|---|
| Flutter stable / Dart bawaan | 3.50.4 (fd84ba6db8) / 3.14.4 |
| Android Studio / JDK build | Rabbit 3 2026.2.3 Patch 1 / JBR 25.0.4.1 |
| Gradle Wrapper / Android Gradle Plugin | 9.5.0 / 9.3.1 |
| Kotlin Gradle Plugin / target bytecode | 2.4.20 / JVM 17 |
| Android SDK aplikasi | minSdk 26, compileSdk 36, targetSdk 36, Build Tools 36.0.0 |
| flutter_riverpod / dio / go_router | 3.5.0 / 5.11.1 / 18.2.1 |
| firebase_core / firebase_auth | 5.3.0 / 7.2.0 |
| flutter_lints | 6.0.0 |
| flutter_localizations, flutter_test, integration_test | Disertakan oleh Flutter SDK 3.50.4 |

`pubspec.lock` merekam seluruh resolusi Dart. Modul Android milik firebase_core 5.3.0 dan firebase_auth 7.2.0 juga memerlukan paket SDK `platforms;android-34` pada mesin build. Aplikasi CAKAR sendiri dikompilasi terhadap API 36.

Package Dart bernama `cakar`. Namespace Android adalah `id.cakar.app` untuk seluruh varian. `minSdk` menentukan versi Android minimum untuk instalasi. `compileSdk` memilih API saat kompilasi, sedangkan `targetSdk` mengatur perilaku platform yang ditargetkan.

## Flavor dan konfigurasi

| Flavor | Android application ID | Perintah |
|---|---|---|
| local | id.cakar.app.local | `flutter run --flavor local --dart-define-from-file=config/local.emulator.json` |
| dev | id.cakar.app.dev | `flutter run --flavor dev` |
| staging | id.cakar.app.staging | `flutter run --flavor staging` |
| prod | id.cakar.app | `flutter run --flavor prod` |

Pilih perangkat Android dari `flutter devices`. Setiap flavor mempunyai ID instalasi sendiri dan label launcher **CAKAR**. Flutter memasok nama flavor ke Dart melalui `appFlavor`. Run memakai mode debug secara default.

`config/local.emulator.json` adalah konfigurasi publik khusus AVD untuk `localDebug`. Jalankan Firebase Auth Emulator proyek `demo-cakar` di host port `19099` dan Laravel native di host port `19080`; emulator Android mengaksesnya melalui `10.0.2.2`. Laravel harus punya konfigurasi nonproduksi yang benar, role runtime yang sesuai, dan baseline skema siap. Skema `cakar_local` sudah pulih. Gunakan `bin/serve-local` di backend untuk runtime lokal dan konfigurasi terbit. Verifikasi ulang dengan APK dijadwalkan B09. Verifikasi terisolasi memakai koneksi `pgsql_test` yang dipilih secara eksplisit oleh penguji.

```bash
# Gunakan Flutter, JAVA_HOME dan ANDROID_HOME yang aktif
flutter run --flavor local --dart-define-from-file=config/local.emulator.json
bin/apk local
adb install -r build/app/outputs/flutter-apk/app-local-debug.apk
adb shell am start -W -n id.cakar.app.local/id.cakar.app.MainActivity
```

Build tanpa konfigurasi menampilkan layar pemulihan. Startup terkonfigurasi mengambil public app-config, lalu memeriksa sesi. Data dompet dimuat saat layar dompet dibuka. Setiap define dikompilasi ke APK dan hanya boleh berisi nilai publik. Lihat [phase review B02-R](docs/development/B02-R-PHASE-REVIEW.md).

Untuk Firebase Development, gunakan konfigurasi publik klien Android `id.cakar.app.dev` di `~/.config/cakar/firebase-dev-client.json`. Berkas memuat `CAKAR_FIREBASE_PROJECT_ID`, `CAKAR_FIREBASE_APP_ID`, `CAKAR_FIREBASE_API_KEY`, dan `CAKAR_FIREBASE_SENDER_ID`. Kredensial Admin SDK hanya untuk Laravel. Flavor `dev` memakai HTTPS untuk API.

```bash
flutter run --flavor dev \
  --dart-define-from-file="$HOME/.config/cakar/firebase-dev-client.json" \
  --dart-define="API_BASE_URL=$CAKAR_DEV_HTTPS_URL"
```

Integrasi lokal memakai Auth Emulator pada `10.0.2.2:19099` hanya untuk pengujian flavor `local`. Akses HTTP dari aplikasi dibatasi ke `10.0.2.2` pada varian `localDebug`. `integration_test/mobile_login_emulator_test.dart` memerlukan Auth Emulator dan Laravel dengan role `cakar_test_app`, revisi bootstrap uji yang mengizinkan registrasi, katalog kategori/Free, serta akun sintetis terverifikasi yang belum diprovisikan. Jalankan pada AVD API 26 dengan berkas define sementara menggunakan `CAKAR_FIREBASE_AUTH_EMULATOR=true`, `API_BASE_URL`, `CAKAR_TEST_EMAIL`, dan `CAKAR_TEST_PASSWORD`. Hapus akun dan berkas fixture setelah tes. APK yang dibangun oleh perintah tes mengandung fixture dan hanya untuk AVD uji.

## Struktur dan tanggung jawab

```text
android/                          Konfigurasi Gradle, flavor, manifest, dan MainActivity
config/                           Template environment tanpa secret
lib/
  main.dart                       Entry point Android
  app/                            Bootstrap ProviderScope dan rute GoRouter
  core/config/                    Parsing environment dan provider
  core/network/                   Konfigurasi serta lifecycle klien Dio
  design_system/                  Warna dasar dari token CAKAR
  features/foundation/
    presentation/                 Layar awal dan lokasi view_models/
    data/{repositories,dtos,remote}/
test/                             Unit test konfigurasi dan widget test bootstrap
```

Setiap fitur memiliki lapisan presentation dan data sendiri. ViewModel Riverpod mengelola state dan memanggil repository. Repository memetakan DTO dari remote data source menjadi data yang dibutuhkan fitur. Layar awal statis sehingga direktori ViewModel dan data masih kosong. Aturan keuangan otoritatif berada di backend.

## Pemeriksaan dan build

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter devices
bin/apk local
```

Target output lokal adalah `build/app/outputs/flutter-apk/app-local-debug.apk`. Untuk menguji peluncuran dengan perangkat yang sudah disetujui, tambahkan `-d <device-id>` pada perintah `flutter run` di atas. Verifikasi runtime Android 8.0 memerlukan perangkat atau emulator API 26.

## Hasil B00-004

Pada 26 Desember 2026, formatter memeriksa 9 file tanpa perubahan, analyzer lulus, dan keempat test lulus. Setelah platform API 34 revisi 3 ditambahkan dengan persetujuan PO untuk kompilasi FlutterFire, build local debug berhasil. Pemeriksaan langsung terhadap APK mengonfirmasi ID `id.cakar.app.local`, label CAKAR, minSdk 26, serta compileSdk dan targetSdk 36. Tanda tangan debug terverifikasi. Keempat flavor sudah diperiksa melalui merged manifest varian debug.

Verifikasi lanjutan di `CAKAR_API_26` dengan Android 8.0 x86_64 mengonfirmasi empat APK debug dapat dipasang bersamaan dan masing-masing meluncurkan layar awal. Paket `prod` diuji sebagai build debug lokal dengan konfigurasi API kosong.

## Batas implementasi

Firebase Development siap untuk flavor `dev`. Login, provisioning dan logout lulus pada Android API 26 dengan Auth Emulator dan Laravel. APK debug `dev` berhasil dibangun. Integrasi Firebase nyata dengan API lulus dari host. Uji APK `dev` melalui HTTPS Development dan signing produksi masih tertunda. Aturan repository terdapat di [AGENTS.md](AGENTS.md).


### Fondasi design system

`lib/design_system` memuat tema Material untuk warna dan tipografi CAKAR, card dasar dan adapter Lucide. Locale Indonesia dan Inggris berasal dari `lib/l10n/*.arb`. Jalankan `flutter gen-l10n` setelah mengubah ARB. Source hasil generasi diabaikan Git. Flutter 3.50.4 memakai API Material dari paket `material_ui` 1.14.0. Ikon `lucide_icons_flutter` 4.0.5 dicek terhadap seluruh registry, kategori seed dan fallback dalam unit test.

Manrope dan Inter dimuat dari asset lokal berlisensi OFL. Lisensi masing-masing ikut di APK dan tersedia melalui registry lisensi Flutter. [Manrope](https://github.com/google/fonts/tree/main/ofl/manrope) · [Inter](https://github.com/google/fonts/tree/main/ofl/inter)

```text
Manrope.ttf  3ae11c49db0455a3cc33e37d380f20fdb8c7f8b41dc07625c177e3d87a9d6ae6
Inter.ttf    29160a80ff49ddcab2c97711247e08b1fab27a484a329ce8b813d820dc559031
```


#### Smoke test Android

Aktifkan toolchain CAKAR lalu pilih serial emulator atau perangkat Android dari `adb devices -l`. Untuk verifikasi versi minimum, pastikan `adb -s <serial> shell getprop ro.build.version.sdk` mengembalikan `26`. Gunakan image x86_64 pada host ini agar ABI kompatibel dengan APK Flutter.

```sh
# Gunakan Flutter, JAVA_HOME dan ANDROID_HOME yang aktif
flutter test --no-pub -d <serial> --flavor local integration_test/foundation_android_test.dart
bin/apk local
```

Tes menjalankan entrypoint aplikasi dan memeriksa dua konfigurasi UI pada perangkat. Bahasa, brightness, dan skala teks diberikan melalui dispatcher tes. Label ikon diperiksa melalui semantik Flutter. Verifikasi narasi dan urutan fokus dengan TalkBack tetap merupakan pemeriksaan manual sesuai ADR-017. Build terakhir menghasilkan APK aplikasi reguler setelah runner integrasi memakai varian debug untuk tes.
