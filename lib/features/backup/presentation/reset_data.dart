import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import 'backup_providers.dart';

const _confirmWord = 'HAPUS';

/// Minta konfirmasi, hapus semua data, lalu mulai lagi dari Beranda.
Future<void> resetAllData(BuildContext context, WidgetRef ref) async {
  final db = ref.read(databaseProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _ConfirmReset(),
  );
  if (confirmed != true) return;

  try {
    await db.deleteAllData();
  } catch (e) {
    rootMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('Gagal menghapus data: $e')),
    );
    return;
  }
  // Isian dan saringan yang masih menunjuk data lama ikut dibuang.
  container.read(appGenerationProvider.notifier).restart();
  rootMessengerKey.currentState?.showSnackBar(
    const SnackBar(content: Text('Semua data sudah dihapus.')),
  );
}

class _ConfirmReset extends StatefulWidget {
  const _ConfirmReset();

  @override
  State<_ConfirmReset> createState() => _ConfirmResetState();
}

class _ConfirmResetState extends State<_ConfirmReset> {
  var _typed = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Hapus semua data?'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          const Text(
            'Semua barang, mutasi, dan periode dihapus permanen. Kalau masih '
            'mungkin dibutuhkan, backup dulu.',
          ),
          TextField(
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Ketik $_confirmWord untuk melanjutkan',
            ),
            onChanged: (value) => setState(() => _typed = value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _typed.trim().toUpperCase() == _confirmWord
              ? () => Navigator.pop(context, true)
              : null,
          child: const Text('Hapus semua'),
        ),
      ],
    );
  }
}
