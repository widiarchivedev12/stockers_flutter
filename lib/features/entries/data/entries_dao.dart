import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../domain/stock_balance.dart';

part 'entries_dao.g.dart';

@DriftAccessor(tables: [StockEntries])
class EntriesDao extends DatabaseAccessor<AppDatabase> with _$EntriesDaoMixin {
  EntriesDao(super.db);

  /// Mutasi satu barang pada satu periode, urut `(date, id)`.
  Future<List<StockEntry>> entriesFor({
    required int itemId,
    required int periodId,
  }) {
    final query = select(stockEntries)
      ..where((t) => t.itemId.equals(itemId) & t.periodId.equals(periodId))
      ..orderBy([
        (t) => OrderingTerm(expression: t.date),
        (t) => OrderingTerm(expression: t.id),
      ]);
    return query.get();
  }

  /// Saldo akhir (x1000) per `itemId` pada satu periode.
  Stream<Map<int, int>> watchBalances(int periodId) {
    final total = stockEntries.qtyIn.sum() - stockEntries.qtyOut.sum();
    final query = selectOnly(stockEntries)
      ..addColumns([stockEntries.itemId, total])
      ..where(stockEntries.periodId.equals(periodId))
      ..groupBy([stockEntries.itemId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.read(stockEntries.itemId)!: row.read(total)!,
      },
    );
  }
}

extension StockEntryMovement on StockEntry {
  StockMovement toMovement() =>
      StockMovement(id: id, date: date, qtyIn: qtyIn, qtyOut: qtyOut);
}
