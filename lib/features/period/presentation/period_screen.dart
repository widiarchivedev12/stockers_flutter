import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../domain/period.dart';
import '../domain/period_rules.dart';
import 'opening_stock_sheet.dart';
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
    await _guard(
      context,
      () => db.periodsDao.closePeriod(period.id, today: DateTime.now()),
    );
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
    final active = periods
        .where((p) => p.status == PeriodStatus.open)
        .firstOrNull;
    final closed = periods.where((p) => p.status == PeriodStatus.closed);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  active == null ? 'Tidak ada periode terbuka' : 'Terbuka',
                  style: theme.textTheme.labelLarge,
                ),
                if (active != null)
                  Text(
                    formatPeriodLabel(active.label),
                    style: theme.textTheme.headlineSmall,
                  ),
                const SizedBox(height: 16),
                if (active == null)
                  FilledButton(
                    onPressed: () => _open(context, ref),
                    child: Text(
                      periods.isEmpty
                          ? 'Buka Periode Pertama'
                          : 'Buka Periode Baru',
                    ),
                  )
                else
                  FilledButton.tonal(
                    onPressed: () => _close(context, ref, active),
                    child: const Text('Tutup Buku'),
                  ),
              ],
            ),
          ),
        ),
        if (active != null && periods.length == 1)
          _OpeningStockSection(periodId: active.id),
        if (closed.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Riwayat', style: theme.textTheme.titleMedium),
          for (final period in closed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: Text(formatPeriodLabel(period.label)),
              subtitle: Text('Ditutup ${formatDate(period.closedDate!)}'),
            ),
        ],
      ],
    );
  }
}

class _OpeningStockSection extends ConsumerWidget {
  const _OpeningStockSection({required this.periodId});

  final int periodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openings =
        ref.watch(openingStockProvider(periodId)).value ?? const [];

    Future<void> add() async {
      final items = await ref.read(databaseProvider).itemsDao.getAll();
      if (!context.mounted) return;
      final filled = {for (final o in openings) o.item.id};
      await showOpeningStockSheet(
        context,
        periodId: periodId,
        availableItems: [
          for (final item in items)
            if (!filled.contains(item.id)) item,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text('Opening Stock', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text('Saldo awal tiap barang pada periode pertama.'),
        for (final opening in openings)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(opening.item.name),
            subtitle: Text(opening.item.code),
            trailing: Text(
              '${formatQty(opening.entry.qtyIn)} ${opening.item.unit.name}',
            ),
            onTap: () => showOpeningStockSheet(
              context,
              periodId: periodId,
              availableItems: const [],
              current: opening,
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: add,
          icon: const Icon(Icons.add),
          label: const Text('Tambah Opening Stock'),
        ),
      ],
    );
  }
}
