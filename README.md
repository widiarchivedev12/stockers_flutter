# Stockers Mobile

Aplikasi stock opname roastery untuk Android. Berjalan offline: semua data
tersimpan di HP, tanpa server dan tanpa akun. Rancangan ada di
[stockers-flutter-plan.md](stockers-flutter-plan.md).

Versi saat ini: **1.2.0**.

## Fitur

- Periode bulanan: buka, tutup buku, dan carry-over saldo akhir.
- Mutasi Masuk, Keluar, dan Opening Stock dalam kg, dengan kode barang otomatis
  (GB-001, RB-001). Saldo tidak pernah bisa negatif.
- Beranda, kartu stok, laporan periode, dan export Excel (simpan ke HP atau
  bagikan).
- Backup, pulihkan, dan reset semua data.
- Tema terang, gelap, atau mengikuti sistem.

Cara pemakaian ada di aplikasi: Pengaturan, lalu Panduan.

## Struktur

```
lib/app/        tema, router, kerangka aplikasi
lib/core/       database (Drift) dan format angka/tanggal
lib/features/   satu folder per fitur: data, domain, presentation
lib/shared/     widget bersama
```

## Menjalankan dan menguji

```
flutter pub get
flutter run
flutter analyze
flutter test
```

Jangan jalankan `flutter run` di HP yang berisi data asli dari APK rilis:
kuncinya berbeda, sehingga aplikasi bisa terhapus beserta datanya.

## Rilis APK

1. Naikkan versi di `pubspec.yaml`, misalnya `1.2.0+3` menjadi `1.2.1+4`.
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
