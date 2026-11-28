import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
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
    return ref
        .watch(summariesProvider(period.id))
        .when(
          data: (summaries) => ListView(
            // Ruang bawah agar kartu terakhir tidak tertutup tombol.
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: const Icon(Icons.calendar_month_outlined),
                  label: Text(formatPeriodLabel(period.label)),
                ),
              ),
              if (summaries.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: Text(
                    'Belum ada mutasi di periode ini.',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final s in summaries)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(s.item.name),
                    subtitle: Text('${s.item.code} · ${s.item.category.label}'),
                    trailing: Text(
                      '${formatQty(s.closing)} ${s.item.unit.name}',
                      style: theme.textTheme.titleMedium,
                    ),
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
