# Stockers Mobile

Aplikasi stock opname roastery untuk Android, berjalan offline. Rancangan ada di
[stockers-flutter-plan.md](stockers-flutter-plan.md).

## Menjalankan dan menguji

```
flutter pub get
flutter run
flutter analyze
flutter test
```

## Rilis APK

1. Naikkan versi di `pubspec.yaml`, misalnya `1.0.0+1` menjadi `1.0.1+2`.
   Angka sesudah `+` harus selalu naik. Samakan juga `applicationVersion` di
   `lib/features/backup/presentation/settings_screen.dart`.
2. Build:

   ```
   flutter build apk --release --target-platform android-arm,android-arm64
   ```

3. Hasilnya `build/app/outputs/flutter-apk/app-release.apk`.

### Kunci tanda tangan

Build rilis membaca `android/key.properties` (tidak masuk git):

```
storeFile=C:/lokasi/stockers-release.jks
storePassword=...
keyAlias=stockers
keyPassword=...
```

Simpan salinan file `.jks` dan `key.properties` di luar komputer ini. Bila
hilang, APK baru tidak bisa dipasang menimpa yang lama: aplikasi harus dihapus
dulu dan datanya ikut terhapus. Jangan pernah memasukkan keduanya ke repo.

## Mengubah tabel database

Ikuti petunjuk di `test/data/migration_test.dart`. Tes itu gagal bila tabel
berubah tanpa versi skema baru.
