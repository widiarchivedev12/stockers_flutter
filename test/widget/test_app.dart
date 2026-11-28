import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/app/app.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/core/database/database_provider.dart';
import 'package:stockers_flutter/features/backup/presentation/backup_providers.dart';
import 'package:stockers_flutter/features/report/presentation/file_share.dart';

/// Menjalankan aplikasi utuh dengan database in-memory.
/// Catatan backup di memori, tanpa file.
class MemoryBackupLog implements BackupLog {
  DateTime? last;

  @override
  Future<DateTime?> read() async => last;

  @override
  Future<void> write(DateTime time) async => last = time;
}

Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  FileSharer? onShare,
  FileSaver? onSave,
}) async {
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      // Tanpa ini stream Drift meninggalkan timer setelah tes selesai.
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        backupLogProvider.overrideWithValue(MemoryBackupLog()),
        if (onShare != null) fileSharerProvider.overrideWithValue(onShare),
        if (onSave != null) fileSaverProvider.overrideWithValue(onSave),
      ],
      child: const StockersApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}
