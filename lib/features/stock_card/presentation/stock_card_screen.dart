import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/item_row.dart';
import '../../../shared/widgets/period_dropdown.dart';
import '../../entries/data/entries_dao.dart';
import '../../entries/domain/entry_filter.dart';
import '../../entries/domain/stock_balance.dart';
import '../../entries/presentation/entry_providers.dart';
import '../../period/presentation/period_providers.dart';

/// Riwayat mutasi satu barang pada satu periode beserta saldo berjalan.
class StockCardScreen extends ConsumerStatefulWidget {
  const StockCardScreen({super.key, required this.code, this.periodId});

  final String code;

  /// `null` berarti periode terbaru.
  final int? periodId;

  @override
  ConsumerState<StockCardScreen> createState() => _StockCardScreenState();
}

class _StockCardScreenState extends ConsumerState<StockCardScreen> {
  late int? _periodId = widget.periodId;

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(periodsProvider).value;
    final items = ref.watch(itemsProvider).value;
    final item = items?.where((i) => i.code == widget.code).firstOrNull;
    final periodId = _periodId ?? periods?.firstOrNull?.id;

    return Scaffold(
      appBar: AppBar(title: Text('Kartu Stok ${widget.code}')),
      body: periods == null || items == null
          ? const Center(child: CircularProgressIndicator())
          : item == null
          ? const EmptyState(message: 'Barang tidak ditemukan.')
          : periodId == null
          ? const EmptyState(message: 'Belum ada periode.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Row(
                        spacing: 14,
                        children: [
                          CategoryBadge(item.category),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  '${item.category.label} · '
                                  '${item.variety.label}',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      PeriodDropdown(
                        periods: periods,
                        value: periodId,
                        onChanged: (value) => setState(() => _periodId = value),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _Ledger(item: item, periodId: periodId),
                ),
              ],
            ),
    );
  }
}

class _Ledger extends ConsumerWidget {
  const _Ledger({required this.item, required this.periodId});

  final Item item;
  final int periodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(
      entryListProvider((
        periodId: periodId,
        itemId: item.id,
        type: null,
        search: '',
        sort: EntrySort.oldest,
      )),
    );

    return list.when(
      data: (entries) {
        if (entries.isEmpty) {
          return const EmptyState(
            message: 'Tidak ada mutasi pada periode ini.',
          );
        }
        final rows = runningBalances(entries.map((d) => d.entry.toMovement()));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            CardList(
              children: [
                // Urutan `oldest` sama dengan urutan saldo berjalan.
                for (final (index, detail) in entries.indexed)
                  _LedgerRow(
                    entry: detail.entry,
                    balance: rows[index].balance,
                    unit: item.unit.name,
                  ),
              ],
            ),
          ],
        );
      },
      error: (error, _) => Center(child: Text('Gagal memuat: $error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.entry,
    required this.balance,
    required this.unit,
  });

  final StockEntry entry;
  final int balance;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incoming = entry.type.isIncoming;
    return ItemRow(
      title: formatDate(entry.date),
      subtitle: [entry.type.label, ?entry.note].join('\n'),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${incoming ? '+' : '−'}'
            '${formatQty(entry.qtyIn + entry.qtyOut)}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: incoming
                  ? AppColors.of(context).incoming
                  : theme.colorScheme.error,
            ),
          ),
          Text(
            'Saldo ${formatQty(balance)} $unit',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
