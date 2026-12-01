import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../report/presentation/file_share.dart';
import '../data/backup_service.dart';
import '../domain/backup_rules.dart';

/// Kapan backup terakhir dibuat. Disimpan di luar database supaya restore
/// tidak mengubahnya. Ditimpa di tes.
class BackupLog {
  const BackupLog();

  Future<File> _file() async => File(
    p.join((await getApplicationDocumentsDirectory()).path, 'last_backup.txt'),
  );

  Future<DateTime?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    return DateTime.tryParse(await file.readAsString());
  }

  Future<void> write(DateTime time) async =>
      (await _file()).writeAsString(time.toIso8601String());
}

final backupLogProvider = Provider<BackupLog>((ref) => const BackupLog());

final lastBackupProvider = FutureProvider<DateTime?>(
  (ref) => ref.watch(backupLogProvider).read(),
);

/// Isi file yang dipilih pengguna, `null` bila batal. Ditimpa di tes.
final backupPickerProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    // Filter ekstensi .db tidak dikenali semua pemilih file Android.
    final file = await FilePicker.pickFile();
    return file?.readAsBytes();
  },
);

/// File database yang ditimpa saat restore. Ditimpa di tes.
final databasePathProvider = Provider<Future<String> Function()>(
  (ref) => databaseFilePath,
);

/// Naik setiap kali seluruh layar harus mulai dari awal (setelah reset data).
class AppGeneration extends Notifier<int> {
  @override
  int build() => 0;

  void restart() => state++;
}

final appGenerationProvider = NotifierProvider<AppGeneration, int>(
  AppGeneration.new,
);

/// Satu-satunya SnackBar yang bertahan saat aplikasi dibangun ulang.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

void _notify(String message) => rootMessengerKey.currentState?.showSnackBar(
  SnackBar(content: Text(message)),
);

/// Buat backup lalu simpan ke HP atau bagikan.
Future<void> backupNow(WidgetRef ref) async {
  final db = ref.read(databaseProvider);
  final log = ref.read(backupLogProvider);
  final container = ProviderScope.containerOf(ref.context, listen: false);
  try {
    final now = DateTime.now();
    final delivered = await deliverFile(
      ref.context,
      ref,
      backupFileName(now),
      () => exportDatabase(db),
    );
    if (!delivered) return;
    await log.write(now);
    container.invalidate(lastBackupProvider);
  } catch (e) {
    _notify('Gagal backup: $e');
  }
}

/// Pilih file, periksa, minta konfirmasi, lalu timpa data di HP.
Future<void> restoreBackup(BuildContext context, WidgetRef ref) async {
  final db = ref.read(databaseProvider);
  final pick = ref.read(backupPickerProvider);
  final databasePath = ref.read(databasePathProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  Directory? directory;
  try {
    final bytes = await pick();
    if (bytes == null) return;
    directory = await Directory.systemTemp.createTemp('stockers');
    final source = p.join(directory.path, 'restore.db');
    await File(source).writeAsBytes(bytes);
    validateBackup(source, schemaVersion: db.schemaVersion);

    if (!context.mounted || !await _confirmOverwrite(context)) return;

    final target = await databasePath();
    await db.closeFile();
    try {
      await replaceDatabaseFile(source, target);
    } finally {
      // Berhasil atau tidak, koneksi harus dibuka lagi.
      container.invalidate(databaseProvider);
    }
    _notify('Data berhasil dipulihkan.');
  } on BackupException catch (e) {
    _notify(e.message);
  } catch (e) {
    _notify('Gagal restore: $e');
  } finally {
    await directory?.delete(recursive: true);
  }
}

Future<bool> _confirmOverwrite(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Timpa semua data?'),
      content: const Text(
        'Data di HP ini diganti dengan isi file backup. '
        'Perubahan sesudah backup itu dibuat akan hilang.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Timpa'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
