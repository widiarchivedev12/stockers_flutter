import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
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
                      Text(
                        '${item.name}\n'
                        '${item.category.label} · ${item.variety.label}',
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
    final theme = Theme.of(context);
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
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            // Urutan `oldest` sama dengan urutan saldo berjalan.
            final entry = entries[index].entry;
            final incoming = entry.type.isIncoming;
            return ListTile(
              title: Text(formatDate(entry.date)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text([entry.type.label, ?entry.note].join('\n')),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        '${incoming ? '+' : '−'}'
                        '${formatQty(entry.qtyIn + entry.qtyOut)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: incoming
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                      Text(
                        'Saldo ${formatQty(rows[index].balance)} '
                        '${item.unit.name}',
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
      error: (error, _) => Center(child: Text('Gagal memuat: $error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}
