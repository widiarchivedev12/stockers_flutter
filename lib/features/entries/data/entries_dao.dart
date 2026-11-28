import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../period/domain/period.dart';
import '../../period/domain/period_rules.dart';
import '../domain/entry_filter.dart';
import '../domain/entry_rules.dart';
import '../domain/entry_type.dart';
import '../domain/stock_balance.dart';

part 'entries_dao.g.dart';

typedef EntryDetail = ({
  StockEntry entry,
  Item item,
  Period period,
  bool editable,
});

/// Semua perubahan mutasi lewat sini: aturan periode, saldo, dan audit
/// ditegakkan dalam satu transaksi.
@DriftAccessor(tables: [StockEntries, Items, Periods, EntryAudit])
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

  Stream<List<EntryDetail>> watchList(EntryFilter filter) {
    final query = _joined();
    if (filter.periodId case final id?) {
      query.where(stockEntries.periodId.equals(id));
    }
    if (filter.itemId case final id?) {
      query.where(stockEntries.itemId.equals(id));
    }
    if (filter.type case final type?) {
      query.where(stockEntries.type.equalsValue(type));
    }
    final search = filter.search.trim();
    if (search.isNotEmpty) {
      query.where(
        items.code.contains(search) |
            items.name.contains(search) |
            stockEntries.note.contains(search),
      );
    }

    final newestFirst = [
      OrderingTerm.desc(stockEntries.date),
      OrderingTerm.desc(stockEntries.id),
    ];
    query.orderBy(switch (filter.sort) {
      EntrySort.newest => newestFirst,
      EntrySort.oldest => [
        OrderingTerm.asc(stockEntries.date),
        OrderingTerm.asc(stockEntries.id),
      ],
      EntrySort.code => [OrderingTerm.asc(items.code), ...newestFirst],
      // Salah satu kolom selalu nol.
      EntrySort.largest => [
        OrderingTerm.desc(stockEntries.qtyIn + stockEntries.qtyOut),
        ...newestFirst,
      ],
    });

    // Join ke periods membuat stream ikut berubah saat periode ditutup.
    return query.watch().asyncMap((rows) async {
      final isFirstPeriod = await _periodCount() == 1;
      return [for (final row in rows) _detail(row, isFirstPeriod)];
    });
  }

  Future<EntryDetail?> find(int id) async {
    final row = await (_joined()..where(stockEntries.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _detail(row, await _periodCount() == 1);
  }

  /// Mutasi baru selalu masuk ke periode yang sedang terbuka.
  Future<StockEntry> createEntry({
    required int itemId,
    required EntryType type,
    required int qty,
    required DateTime date,
    String? note,
  }) {
    return transaction(() async {
      final period =
          await (select(periods)
                ..where((t) => t.status.equalsValue(PeriodStatus.open)))
              .getSingleOrNull();
      if (period == null) {
        throw const PeriodException('Belum ada periode yang terbuka.');
      }
      final draft = await _validated(
        period: period,
        itemId: itemId,
        type: type,
        qty: qty,
        date: date,
      );
      final created = await into(stockEntries).insertReturning(
        StockEntriesCompanion.insert(
          itemId: itemId,
          periodId: period.id,
          date: draft.date,
          type: type,
          qtyIn: Value(draft.qtyIn),
          qtyOut: Value(draft.qtyOut),
          note: Value(_clean(note)),
        ),
      );
      await _audit(AuditAction.create, after: created);
      return created;
    });
  }

  Future<void> updateEntry(
    int id, {
    required int itemId,
    required EntryType type,
    required int qty,
    required DateTime date,
    String? note,
  }) {
    return transaction(() async {
      final (:entry, :period) = await _editable(id);
      final draft = await _validated(
        period: period,
        itemId: itemId,
        type: type,
        qty: qty,
        date: date,
        replacing: entry,
      );
      // Pindah barang: sisa mutasi barang lama juga harus tetap sah.
      if (entry.itemId != itemId) await _ensureValidWithout(entry);

      final updated = entry.copyWith(
        itemId: itemId,
        type: type,
        date: draft.date,
        qtyIn: draft.qtyIn,
        qtyOut: draft.qtyOut,
        note: Value(_clean(note)),
        updatedAt: DateTime.now(),
      );
      await update(stockEntries).replace(updated);
      await _audit(AuditAction.update, before: entry, after: updated);
    });
  }

  Future<void> deleteEntry(int id) {
    return transaction(() async {
      final (:entry, period: _) = await _editable(id);
      await _ensureValidWithout(entry);
      await delete(stockEntries).delete(entry);
      await _audit(AuditAction.delete, before: entry);
    });
  }

  JoinedSelectStatement<HasResultSet, dynamic> _joined() =>
      select(stockEntries).join([
        innerJoin(items, items.id.equalsExp(stockEntries.itemId)),
        innerJoin(periods, periods.id.equalsExp(stockEntries.periodId)),
      ]);

  EntryDetail _detail(TypedResult row, bool isFirstPeriod) {
    final entry = row.readTable(stockEntries);
    final period = row.readTable(periods);
    return (
      entry: entry,
      item: row.readTable(items),
      period: period,
      editable: isEntryEditable(
        type: entry.type,
        status: period.status,
        isFirstPeriod: isFirstPeriod,
      ),
    );
  }

  Future<int> _periodCount() async => (await select(periods).get()).length;

  Future<({StockEntry entry, Period period})> _editable(int id) async {
    final entry = await (select(
      stockEntries,
    )..where((t) => t.id.equals(id))).getSingle();
    final period = await (select(
      periods,
    )..where((t) => t.id.equals(entry.periodId))).getSingle();
    ensureOpen(period.status);
    if (entry.type == EntryType.opening && await _periodCount() > 1) {
      throw const EntryException(
        'Opening Stock hasil carry-over tidak bisa diubah.',
      );
    }
    return (entry: entry, period: period);
  }

  /// Memeriksa isian dan saldo, lalu mengembalikan nilai yang akan disimpan.
  Future<({DateTime date, int qtyIn, int qtyOut})> _validated({
    required Period period,
    required int itemId,
    required EntryType type,
    required int qty,
    required DateTime date,
    StockEntry? replacing,
  }) async {
    final item = await (select(
      items,
    )..where((t) => t.id.equals(itemId))).getSingle();
    ensureValidQty(qty, item.unit);

    final others = [
      for (final e in await entriesFor(itemId: itemId, periodId: period.id))
        if (e.id != replacing?.id) e,
    ];

    var day = DateTime(date.year, date.month, date.day);
    if (type == EntryType.opening) {
      if (await _periodCount() > 1) {
        throw const EntryException(
          'Opening Stock manual hanya untuk periode pertama.',
        );
      }
      if (others.any((e) => e.type == EntryType.opening)) {
        throw EntryException(
          '${item.code} sudah punya Opening Stock. Ubah dari tab Mutasi.',
        );
      }
      day = period.startDate;
    }
    ensureDateInPeriod(day, period.label);

    final qtyIn = type.isIncoming ? qty : 0;
    final qtyOut = type.isIncoming ? 0 : qty;
    ensureNonNegative([
      for (final e in others) e.toMovement(),
      StockMovement(id: replacing?.id, date: day, qtyIn: qtyIn, qtyOut: qtyOut),
    ]);
    return (date: day, qtyIn: qtyIn, qtyOut: qtyOut);
  }

  Future<void> _ensureValidWithout(StockEntry entry) async {
    final entries = await entriesFor(
      itemId: entry.itemId,
      periodId: entry.periodId,
    );
    ensureNonNegative([
      for (final e in entries)
        if (e.id != entry.id) e.toMovement(),
    ]);
  }

  String? _clean(String? note) {
    final trimmed = note?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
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

extension StockEntryMovement on StockEntry {
  StockMovement toMovement() =>
      StockMovement(id: id, date: date, qtyIn: qtyIn, qtyOut: qtyOut);
}
