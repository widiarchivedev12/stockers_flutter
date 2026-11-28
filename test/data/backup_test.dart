import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/backup/data/backup_service.dart';
import 'package:stockers_flutter/features/backup/domain/backup_rules.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('stockers_test');
  });
  tearDown(() => directory.delete(recursive: true));

  String path(String name) => p.join(directory.path, name);

  AppDatabase open(String name) =>
      AppDatabase(NativeDatabase(File(path(name))));

  Future<void> addItem(AppDatabase db, String name) => db.itemsDao.createItem(
    name: name,
    variety: ItemVariety.arabica,
    category: ItemCategory.greenBean,
    unit: ItemUnit.kg,
  );

  Future<List<String>> names(AppDatabase db) async => [
    for (final item in await db.itemsDao.getAll()) item.name,
  ];

  final rejected = throwsA(isA<BackupException>());

  test('backup, ubah data, restore: kembali seperti saat backup', () async {
    var db = open('live.sqlite');
    await addItem(db, 'Gayo');
    final backup = File(path('backup.db'));
    await backup.writeAsBytes(await exportDatabase(db));

    await addItem(db, 'Toraja');
    validateBackup(backup.path, schemaVersion: db.schemaVersion);
    await db.close();
    await replaceDatabaseFile(backup.path, path('live.sqlite'));

    db = open('live.sqlite');
    expect(await names(db), ['Gayo']);
    // Hasil restore tetap bisa ditulis.
    await addItem(db, 'Flores');
    expect(await names(db), ['Gayo', 'Flores']);
    await db.close();
  });

  test('file bukan database ditolak', () async {
    final file = File(path('foto.db'));
    await file.writeAsString('bukan database ' * 100);

    expect(() => validateBackup(file.path, schemaVersion: 1), rejected);
  });

  test('database lain ditolak', () {
    sqlite3.open(path('lain.db'))
      ..execute('CREATE TABLE catatan (isi TEXT)')
      ..execute('PRAGMA user_version = 1')
      ..close();

    expect(() => validateBackup(path('lain.db'), schemaVersion: 1), rejected);
  });

  test('backup dari skema lebih baru ditolak', () async {
    final db = open('live.sqlite');
    await File(path('baru.db')).writeAsBytes(await exportDatabase(db));
    await db.close();
    sqlite3.open(path('baru.db'))
      ..execute('PRAGMA user_version = 2')
      ..close();

    expect(() => validateBackup(path('baru.db'), schemaVersion: 1), rejected);
  });

  test('nama file dan jadwal pengingat', () {
    final now = DateTime(2026, 3, 5, 9, 7);

    expect(backupFileName(now), 'stockers-backup-20260305-0907.db');
    expect(isBackupDue(null, now), true);
    expect(isBackupDue(now.subtract(const Duration(days: 6)), now), false);
    expect(isBackupDue(now.subtract(const Duration(days: 7)), now), true);
  });
}
