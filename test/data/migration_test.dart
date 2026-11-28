import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/core/database/app_database.dart';

import '../generated_migrations/schema.dart';

/// Pengaman update: tabel tidak boleh berubah tanpa versi skema baru, karena
/// HP yang sudah memasang aplikasi tidak akan ikut berubah.
///
/// Saat mengubah tabel: naikkan `schemaVersion`, tulis `onUpgrade`, lalu
///   dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
///   dart run drift_dev schema generate drift_schemas test/generated_migrations
/// dan tambahkan tes dari versi lama ke versi baru di sini.
void main() {
  test('skema di kode sama dengan skema yang sudah dirilis', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await SchemaVerifier(
      GeneratedHelper(),
    ).migrateAndValidate(db, db.schemaVersion);
  });
}
