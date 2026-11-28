import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../entries/data/entries_dao.dart';
import '../../entries/domain/entry_type.dart';
import '../../entries/domain/stock_balance.dart';
import '../domain/period.dart';
import '../domain/period_rules.dart';

part 'periods_dao.g.dart';

/// Ringkasan satu barang pada satu periode, qty x1000. [incoming] tidak
/// termasuk [opening].
typedef ItemSummary = ({
  Item item,
  int opening,
  int incoming,
  int outgoing,
  int closing,
});

@DriftAccessor(tables: [Periods, StockEntries, ClosingSnapshots, Items])
class PeriodsDao extends DatabaseAccessor<AppDatabase> with _$PeriodsDaoMixin {
  PeriodsDao(super.db);

  /// Terbaru lebih dulu.
  Stream<List<Period>> watchAll() =>
      (select(periods)..orderBy([(t) => OrderingTerm.desc(t.label)])).watch();

  /// Membuat periode dan membawa saldo periode terakhir sebagai entri
  /// `opening`, semuanya dalam satu transaksi.
  Future<Period> openPeriod(String label) {
    return transaction(() async {
      final existing = await (select(
        periods,
      )..orderBy([(t) => OrderingTerm.desc(t.label)])).get();
      ensureCanOpen(label, [
        for (final p in existing) (label: p.label, status: p.status),
      ]);

      final startDate = DateTime.parse('$label-01');
      final period = await into(periods).insertReturning(
        PeriodsCompanion.insert(
          label: label,
          startDate: startDate,
          status: PeriodStatus.open,
        ),
      );

      if (existing.isNotEmpty) {
        final snapshots =
            await (select(closingSnapshots)
                  ..where(
                    (t) =>
                        t.periodId.equals(existing.first.id) &
                        t.closingQty.isBiggerThanValue(0),
                  )
                  ..orderBy([(t) => OrderingTerm(expression: t.itemId)]))
                .get();
        for (final snapshot in snapshots) {
          await into(stockEntries).insert(
            StockEntriesCompanion.insert(
              itemId: snapshot.itemId,
              periodId: period.id,
              date: startDate,
              type: EntryType.opening,
              qtyIn: Value(snapshot.closingQty),
            ),
          );
        }
      }
      return period;
    });
  }

  /// Ringkasan tiap barang yang punya mutasi pada periode, urut kode.
  Future<List<ItemSummary>> summaries(int periodId) =>
      _summaryQuery(periodId).get().then(_toSummaries);

  Stream<List<ItemSummary>> watchSummaries(int periodId) =>
      _summaryQuery(periodId).watch().map(_toSummaries);

  Expression<int> get _opening => stockEntries.qtyIn.sum(
    filter: stockEntries.type.equalsValue(EntryType.opening),
  );
  Expression<int> get _totalIn => stockEntries.qtyIn.sum();
  Expression<int> get _totalOut => stockEntries.qtyOut.sum();

  JoinedSelectStatement<HasResultSet, dynamic> _summaryQuery(int periodId) {
    return select(
        items,
      ).join([innerJoin(stockEntries, stockEntries.itemId.equalsExp(items.id))])
      ..addColumns([_opening, _totalIn, _totalOut])
      ..where(stockEntries.periodId.equals(periodId))
      ..groupBy([items.id])
      ..orderBy([OrderingTerm(expression: items.code)]);
  }

  List<ItemSummary> _toSummaries(List<TypedResult> rows) => [
    for (final row in rows)
      (
        item: row.readTable(items),
        opening: row.read(_opening) ?? 0,
        incoming: row.read(_totalIn)! - (row.read(_opening) ?? 0),
        outgoing: row.read(_totalOut)!,
        closing: row.read(_totalIn)! - row.read(_totalOut)!,
      ),
  ];

  /// Tulis snapshot saldo akhir lalu kunci periode; gagal di tengah berarti
  /// tidak ada yang berubah.
  Future<void> closePeriod(
    int periodId, {
    required DateTime today,
    String closedBy = 'pemilik',
  }) {
    return transaction(() async {
      final period = await (select(
        periods,
      )..where((t) => t.id.equals(periodId))).getSingle();
      ensureOpen(period.status);

      for (final summary in await summaries(periodId)) {
        final entries = await db.entriesDao.entriesFor(
          itemId: summary.item.id,
          periodId: periodId,
        );
        ensureNonNegative(entries.map((e) => e.toMovement()));
        await into(closingSnapshots).insert(
          ClosingSnapshotsCompanion.insert(
            periodId: periodId,
            itemId: summary.item.id,
            closingQty: summary.closing,
          ),
        );
      }

      await (update(periods)..where((t) => t.id.equals(periodId))).write(
        PeriodsCompanion(
          status: const Value(PeriodStatus.closed),
          closedDate: Value(today),
          closedBy: Value(closedBy),
        ),
      );
    });
  }
}
