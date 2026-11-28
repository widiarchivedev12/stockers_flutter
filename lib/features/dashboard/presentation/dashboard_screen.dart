import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/item_row.dart';
import '../../backup/domain/backup_rules.dart';
import '../../backup/presentation/backup_providers.dart';
import '../../items/domain/item.dart';
import '../../period/data/periods_dao.dart';
import '../../period/domain/period.dart';
import '../../period/presentation/period_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(periodsProvider).value;
    final active = periods
        ?.where((p) => p.status == PeriodStatus.open)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          const ThemeModeButton(),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan',
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      floatingActionButton: active == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(Routes.entryForm),
              icon: const Icon(Icons.add),
              label: const Text('Tambah mutasi'),
            ),
      body: periods == null
          ? const Center(child: CircularProgressIndicator())
          : active == null
          ? EmptyState(
              message: 'Buka periode dulu untuk melihat saldo.',
              action: FilledButton(
                onPressed: () => context.go(Routes.period),
                child: const Text('Ke Periode'),
              ),
            )
          : _Balances(period: active),
    );
  }
}

class _Balances extends ConsumerWidget {
  const _Balances({required this.period});

  final Period period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lastBackup = ref.watch(lastBackupProvider);
    return ref
        .watch(summariesProvider(period.id))
        .when(
          data: (summaries) => ListView(
            // Ruang bawah agar kartu terakhir tidak tertutup tombol.
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              _Totals(period: period, summaries: summaries),
              // Tunggu catatan backup terbaca agar kartu tidak berkedip.
              if (summaries.isNotEmpty &&
                  lastBackup.hasValue &&
                  isBackupDue(lastBackup.value, DateTime.now()))
                Card(
                  margin: const EdgeInsets.only(top: 12),
                  color: theme.colorScheme.tertiaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Saatnya backup'),
                    subtitle: const Text(
                      'Data hanya ada di HP ini. Tap untuk membuat backup.',
                    ),
                    subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                    textColor: theme.colorScheme.onTertiaryContainer,
                    iconColor: theme.colorScheme.onTertiaryContainer,
                    onTap: () => backupNow(ref),
                  ),
                ),
              if (summaries.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: Text(
                    'Belum ada mutasi di periode ini.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                const SectionTitle('Stok per barang'),
              for (final s in summaries)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ItemRow(
                    leading: CategoryBadge(s.item.category),
                    title: s.item.name,
                    subtitle: '${s.item.code} · ${s.item.variety.label}',
                    trailing: Quantity(formatQty(s.closing), s.item.unit.name),
                    onTap: () => context.push(
                      Routes.stockCard(s.item.code, periodId: period.id),
                    ),
                  ),
                ),
            ],
          ),
          error: (error, _) => Center(child: Text('Gagal memuat: $error')),
          loading: () => const Center(child: CircularProgressIndicator()),
        );
  }
}

/// Panel total stok per kategori. Satuan berbeda tidak dijumlahkan.
class _Totals extends StatelessWidget {
  const _Totals({required this.period, required this.summaries});

  final Period period;
  final List<ItemSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: colors.onHeroMuted,
    );
    final figure = theme.textTheme.headlineSmall!.copyWith(
      color: colors.onHero,
    );

    return Card(
      color: colors.hero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text('Periode ${formatPeriodLabel(period.label)}', style: muted),
            if (summaries.isNotEmpty)
              Wrap(
                spacing: 32,
                runSpacing: 12,
                children: [
                  for (final category in ItemCategory.values)
                    if (summaries.any((s) => s.item.category == category))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(category.label, style: muted),
                          for (final MapEntry(key: unit, value: total)
                              in _totals(category).entries)
                            Quantity(
                              formatQty(total),
                              unit.name,
                              style: figure,
                            ),
                        ],
                      ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Map<ItemUnit, int> _totals(ItemCategory category) {
    final totals = <ItemUnit, int>{};
    for (final s in summaries) {
      if (s.item.category != category) continue;
      totals[s.item.unit] = (totals[s.item.unit] ?? 0) + s.closing;
    }
    return totals;
  }
}
