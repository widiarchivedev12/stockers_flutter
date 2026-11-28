import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/app/app.dart';
import 'package:stockers_flutter/app/theme_mode.dart';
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

/// Pilihan tema di memori, tanpa file.
class MemoryThemeStore implements ThemeStore {
  ThemeMode mode = ThemeMode.system;

  @override
  Future<ThemeMode> read() async => mode;

  @override
  Future<void> write(ThemeMode value) async => mode = value;
}

Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  FileSharer? onShare,
  FileSaver? onSave,
  ThemeStore? themeStore,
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
        themeStoreProvider.overrideWithValue(themeStore ?? MemoryThemeStore()),
        if (onShare != null) fileSharerProvider.overrideWithValue(onShare),
        if (onSave != null) fileSaverProvider.overrideWithValue(onSave),
      ],
      child: const StockersApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}
