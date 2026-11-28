import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// `false` bila pengguna menutup share sheet tanpa memilih tujuan.
typedef FileSharer = Future<bool> Function(String fileName, List<int> bytes);

/// Tulis ke direktori sementara lalu buka share sheet. Ditimpa di tes.
final fileSharerProvider = Provider<FileSharer>(
  (ref) => (fileName, bytes) async {
    final directory = await getTemporaryDirectory();
    final file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)]),
    );
    return result.status != ShareResultStatus.dismissed;
  },
);

/// Simpan ke folder pilihan pengguna; `false` bila batal.
typedef FileSaver = Future<bool> Function(String fileName, List<int> bytes);

/// Pemilih lokasi bawaan Android, tanpa izin penyimpanan. Ditimpa di tes.
final fileSaverProvider = Provider<FileSaver>(
  (ref) => (fileName, bytes) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
      mimeType: fileName.endsWith('.xlsx')
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : 'application/octet-stream',
    );
    return saved != null;
  },
);

/// Tanya tujuan file (simpan atau bagikan) lalu kirim. `false` bila batal.
Future<bool> deliverFile(
  BuildContext context,
  WidgetRef ref,
  String fileName,
  Future<List<int>> Function() build,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final save = ref.read(fileSaverProvider);
  final share = ref.read(fileSharerProvider);

  final toDevice = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Simpan ke HP'),
              subtitle: const Text('Pilih folder, misalnya Download'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Bagikan'),
              subtitle: const Text('Kirim ke Drive, WhatsApp, atau email'),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (toDevice == null) return false;

  final bytes = await build();
  if (!toDevice) return share(fileName, bytes);
  final saved = await save(fileName, bytes);
  if (saved) {
    messenger.showSnackBar(const SnackBar(content: Text('File tersimpan.')));
  }
  return saved;
}

/// Export workbook dan beri tahu pengguna bila gagal.
Future<void> exportWorkbook(
  BuildContext context,
  WidgetRef ref,
  String fileName,
  List<int> Function() build,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await deliverFile(context, ref, fileName, () async => build());
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Gagal export: $e')));
  }
}
