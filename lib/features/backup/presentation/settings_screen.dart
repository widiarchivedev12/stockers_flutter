import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/formatters/date_format.dart';
import 'backup_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastBackup = ref.watch(lastBackupProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup data'),
            subtitle: Text(
              lastBackup == null
                  ? 'Belum pernah backup'
                  : 'Terakhir ${formatDate(lastBackup)}',
            ),
            onTap: () => backupNow(ref),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Pulihkan dari backup'),
            subtitle: const Text('Pilih file .db hasil backup'),
            onTap: () => restoreBackup(context, ref),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Panduan'),
            onTap: () => context.push(Routes.guide),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Tentang'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Stockers',
              applicationVersion: '1.0.0',
              children: const [
                Text(
                  'Stock opname roastery. Semua data tersimpan di HP ini, '
                  'tanpa server dan tanpa akun.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
