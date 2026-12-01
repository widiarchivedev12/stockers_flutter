import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/formatters/date_format.dart';
import '../../../shared/widgets/item_row.dart';
import 'backup_providers.dart';
import 'reset_data.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastBackup = ref.watch(lastBackupProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const SectionTitle('Data'),
          CardList(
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
            ],
          ),
          const SizedBox(height: 8),
          // Dipisah dari Data agar tidak tertekan saat mau backup.
          CardList(
            children: [
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined),
                title: const Text('Reset semua data'),
                subtitle: const Text('Hapus permanen barang, mutasi, periode'),
                iconColor: Theme.of(context).colorScheme.error,
                textColor: Theme.of(context).colorScheme.error,
                onTap: () => resetAllData(context, ref),
              ),
            ],
          ),
          const SectionTitle('Bantuan'),
          CardList(
            children: [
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
                  applicationVersion: '1.2.0',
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
        ],
      ),
    );
  }
}
