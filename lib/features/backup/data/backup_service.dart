import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup_rules.dart';

/// Salinan database yang utuh dan konsisten, tanpa menutup koneksi.
Future<List<int>> exportDatabase(AppDatabase db) async {
  final directory = await Directory.systemTemp.createTemp('stockers');
  try {
    final target = p.join(directory.path, 'backup.db');
    await db.customStatement('VACUUM INTO ?', [target]);
    return await File(target).readAsBytes();
  } finally {
    await directory.delete(recursive: true);
  }
}

/// Melempar [BackupException] bila [path] bukan backup Stockers yang bisa
/// dibuka oleh skema versi [schemaVersion].
void validateBackup(String path, {required int schemaVersion}) {
  const notBackup = BackupException('File ini bukan backup Stockers.');
  Database? candidate;
  try {
    candidate = sqlite3.open(path, mode: OpenMode.readOnly);
    final check = candidate.select('PRAGMA integrity_check').first.values.first;
    if (check != 'ok') {
      throw const BackupException('File backup rusak.');
    }
    final version =
        candidate.select('PRAGMA user_version').first.values.first as int;
    if (version > schemaVersion) {
      throw const BackupException(
        'Backup dibuat oleh versi aplikasi yang lebih baru. '
        'Perbarui aplikasi dulu.',
      );
    }
    final tables = candidate
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((row) => row['name'])
        .toSet();
    if (version < 1 ||
        !tables.containsAll(const [
          'items',
          'periods',
          'stock_entries',
          'closing_snapshots',
          'entry_audit',
        ])) {
      throw notBackup;
    }
  } on SqliteException {
    throw notBackup;
  } finally {
    candidate?.close();
  }
}

/// Mengganti file database. [target] harus sudah dilepas
/// ([AppDatabase.closeFile]).
Future<void> replaceDatabaseFile(String source, String target) async {
  // Salin dulu ke samping target agar pergantiannya cukup satu rename.
  final staged = await File(source).copy('$target.restore');
  for (final suffix in ['-wal', '-shm', '-journal']) {
    final leftover = File('$target$suffix');
    if (await leftover.exists()) await leftover.delete();
  }
  await staged.rename(target);
}
