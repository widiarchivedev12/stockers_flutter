import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/formatters/date_format.dart';
import '../../../shared/widgets/item_row.dart';
import '../../backup/presentation/backup_providers.dart';
import '../domain/period.dart';
import '../domain/period_rules.dart';
import 'period_dialogs.dart';
import 'period_providers.dart';

class PeriodScreen extends ConsumerWidget {
  const PeriodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Periode')),
      body: ref
          .watch(periodsProvider)
          .when(
            data: (periods) => _PeriodPanel(periods: periods),
            error: (error, _) =>
                Center(child: Text('Gagal memuat periode: $error')),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
    );
  }
}

class _PeriodPanel extends ConsumerWidget {
  const _PeriodPanel({required this.periods});

  /// Terbaru lebih dulu.
  final List<Period> periods;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final label = await showOpenPeriodDialog(
      context,
      openableLabels(periods.firstOrNull?.label, DateTime.now()),
    );
    if (label == null || !context.mounted) return;
    await _guard(context, () => db.periodsDao.openPeriod(label));
  }

  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    Period period,
  ) async {
    final db = ref.read(databaseProvider);
    final summaries = await db.periodsDao.summaries(period.id);
    if (!context.mounted) return;
    final confirmed = await showClosePeriodDialog(
      context,
      label: period.label,
      summaries: summaries,
    );
    if (!confirmed || !context.mounted) return;
    await _guard(context, () async {
      await db.periodsDao.closePeriod(period.id, today: DateTime.now());
      // Tombol di SnackBar memakai ref milik layar ini.
      rootMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: const Text('Buku ditutup. Buat backup sekarang?'),
          duration: const Duration(seconds: 10),
          persist: false,
          action: SnackBarAction(
            label: 'Backup',
            onPressed: () {
              if (context.mounted) backupNow(ref);
            },
          ),
        ),
      );
    });
  }

  Future<void> _guard(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on PeriodException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final active = periods
        .where((p) => p.status == PeriodStatus.open)
        .firstOrNull;
    final closed = periods.where((p) => p.status == PeriodStatus.closed);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: colors.hero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  active == null ? 'Tidak ada periode terbuka' : 'Terbuka',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onHeroMuted,
                  ),
                ),
                if (active != null)
                  Text(
                    formatPeriodLabel(active.label),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onHero,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onHero,
                    foregroundColor: colors.hero,
                  ),
                  onPressed: () => active == null
                      ? _open(context, ref)
                      : _close(context, ref, active),
                  child: Text(
                    active != null
                        ? 'Tutup Buku'
                        : periods.isEmpty
                        ? 'Buka Periode Pertama'
                        : 'Buka Periode Baru',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (active != null && periods.length == 1) ...[
          const SizedBox(height: 16),
          const Text(
            'Punya stok awal? Catat di tab Input dengan jenis Opening Stock, '
            'sebelum tutup buku.',
          ),
        ],
        if (closed.isNotEmpty) ...[
          const SectionTitle('Riwayat'),
          CardList(
            children: [
              for (final period in closed)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(formatPeriodLabel(period.label)),
                  subtitle: Text('Ditutup ${formatDate(period.closedDate!)}'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
