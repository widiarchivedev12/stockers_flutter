import 'dart:io';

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

/// Bagikan workbook dan beri tahu pengguna bila gagal.
Future<void> shareWorkbook(
  BuildContext context,
  WidgetRef ref,
  String fileName,
  List<int> Function() build,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final share = ref.read(fileSharerProvider);
  try {
    await share(fileName, build());
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Gagal export: $e')));
  }
}
