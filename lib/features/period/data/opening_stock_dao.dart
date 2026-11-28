import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../entries/data/entries_dao.dart';
import '../../entries/domain/entry_type.dart';
import '../../entries/domain/stock_balance.dart';
import '../domain/period_rules.dart';

part 'opening_stock_dao.g.dart';

typedef OpeningStock = ({Item item, StockEntry entry});

/// Opening Stock manual, hanya untuk periode pertama. Periode berikutnya
/// mendapatkannya dari carry-over.
@DriftAccessor(tables: [Periods, StockEntries, Items, EntryAudit])
class OpeningStockDao extends DatabaseAccessor<AppDatabase>
    with _$OpeningStockDaoMixin {
  OpeningStockDao(super.db);

  Stream<List<OpeningStock>> watch(int periodId) {
    final query =
        select(stockEntries)
            .join([innerJoin(items, items.id.equalsExp(stockEntries.itemId))])
          ..where(
            stockEntries.periodId.equals(periodId) &
                stockEntries.type.equalsValue(EntryType.opening),
          )
          ..orderBy([OrderingTerm(expression: items.code)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (item: row.readTable(items), entry: row.readTable(stockEntries)),
      ],
    );
  }

  /// Isi atau ubah saldo awal satu barang.
  Future<void> setOpening({
    required int periodId,
    required int itemId,
    required int qty,
  }) {
    return transaction(() async {
      final period = await _editablePeriod(periodId);
      final entries = await db.entriesDao.entriesFor(
        itemId: itemId,
        periodId: periodId,
      );
      final current = entries
          .where((e) => e.type == EntryType.opening)
          .firstOrNull;

      ensureNonNegative([
        for (final e in entries)
          if (e.id != current?.id) e.toMovement(),
        StockMovement(id: current?.id, date: period.startDate, qtyIn: qty),
      ]);

      if (current == null) {
        final created = await into(stockEntries).insertReturning(
          StockEntriesCompanion.insert(
            itemId: itemId,
            periodId: periodId,
            date: period.startDate,
            type: EntryType.opening,
            qtyIn: Value(qty),
          ),
        );
        await _audit(AuditAction.create, after: created);
      } else {
        final updated = current.copyWith(qtyIn: qty, updatedAt: DateTime.now());
        await update(stockEntries).replace(updated);
        await _audit(AuditAction.update, before: current, after: updated);
      }
    });
  }

  Future<void> removeOpening(StockEntry entry) {
    return transaction(() async {
      await _editablePeriod(entry.periodId);
      final entries = await db.entriesDao.entriesFor(
        itemId: entry.itemId,
        periodId: entry.periodId,
      );
      ensureNonNegative([
        for (final e in entries)
          if (e.id != entry.id) e.toMovement(),
      ]);
      await delete(stockEntries).delete(entry);
      await _audit(AuditAction.delete, before: entry);
    });
  }

  Future<Period> _editablePeriod(int periodId) async {
    final all = await select(periods).get();
    final period = all.singleWhere((p) => p.id == periodId);
    ensureOpen(period.status);
    if (all.length > 1) {
      throw const PeriodException(
        'Opening Stock manual hanya untuk periode pertama.',
      );
    }
    return period;
  }

  Future<void> _audit(
    AuditAction action, {
    StockEntry? before,
    StockEntry? after,
  }) {
    return into(entryAudit).insert(
      EntryAuditCompanion.insert(
        entryId: (after ?? before)!.id,
        action: action,
        beforeJson: Value(before == null ? null : jsonEncode(before.toJson())),
        afterJson: Value(after == null ? null : jsonEncode(after.toJson())),
      ),
    );
  }
}
