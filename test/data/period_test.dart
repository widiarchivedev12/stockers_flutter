import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/entries/domain/stock_balance.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';
import 'package:stockers_flutter/features/period/domain/period_rules.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  final rejected = throwsA(isA<PeriodException>());
  final today = DateTime(2026, 2, 1);

  Future<Item> addItem(String name) => db.itemsDao.createItem(
    name: name,
    variety: ItemVariety.arabica,
    category: ItemCategory.greenBean,
    unit: ItemUnit.kg,
  );

  Future<void> addEntry(
    Item item,
    Period period,
    int day, {
    int qtyIn = 0,
    int qtyOut = 0,
  }) async {
    await db
        .into(db.stockEntries)
        .insert(
          StockEntriesCompanion.insert(
            itemId: item.id,
            periodId: period.id,
            date: DateTime(period.startDate.year, period.startDate.month, day),
            type: qtyIn > 0 ? EntryType.productionIn : EntryType.salesOut,
            qtyIn: Value(qtyIn),
            qtyOut: Value(qtyOut),
          ),
        );
  }

  Future<void> setOpening(Period period, Item item, int qty) => db
      .openingStockDao
      .setOpening(periodId: period.id, itemId: item.id, qty: qty);

  Future<Map<String, int>> balances(Period period) async => {
    for (final s in await db.periodsDao.summaries(period.id))
      s.item.code: s.closing,
  };

  Future<List<Period>> allPeriods() => db.select(db.periods).get();

  test('skenario golden: 3 barang, 2 periode, entri mundur tanggal', () async {
    final a = await addItem('Gayo');
    final b = await addItem('Toraja');
    final c = await addItem('Flores');
    final january = await db.periodsDao.openPeriod('2026-01');
    await setOpening(january, a, 10000);
    await setOpening(january, b, 5000);
    await addEntry(a, january, 20, qtyOut: 4000);
    await addEntry(a, january, 10, qtyIn: 2500); // mundur tanggal
    await addEntry(b, january, 15, qtyOut: 5000); // habis
    await addEntry(c, january, 25, qtyIn: 750);

    await db.periodsDao.closePeriod(january.id, today: today);
    final february = await db.periodsDao.openPeriod('2026-02');

    expect(await balances(january), {
      'GB-001': 8500,
      'GB-002': 0,
      'GB-003': 750,
    });
    // Saldo nol tidak dibawa.
    expect(await balances(february), {'GB-001': 8500, 'GB-003': 750});
    final carried = await (db.select(
      db.stockEntries,
    )..where((t) => t.periodId.equals(february.id))).get();
    expect(carried.map((e) => (e.type, e.date)).toSet(), {
      (EntryType.opening, DateTime(2026, 2, 1)),
    });
    final snapshots = await db.select(db.closingSnapshots).get();
    expect([for (final s in snapshots) s.closingQty], [8500, 0, 750]);
  });

  test('tutup buku menandai periode dan ditolak bila diulang', () async {
    final january = await db.periodsDao.openPeriod('2026-01');

    await db.periodsDao.closePeriod(january.id, today: today);

    final closed = (await allPeriods()).single;
    expect(closed.status, PeriodStatus.closed);
    expect(closed.closedDate, today);
    expect(closed.closedBy, 'pemilik');
    await expectLater(
      db.periodsDao.closePeriod(january.id, today: today),
      rejected,
    );
  });

  test('tutup buku atomik: gagal di tengah tidak menyisakan apa pun', () async {
    final a = await addItem('Gayo');
    final b = await addItem('Toraja');
    final january = await db.periodsDao.openPeriod('2026-01');
    await setOpening(january, a, 1000);
    await setOpening(january, b, 1000);
    // Snapshot barang kedua sudah ada, jadi penulisannya akan gagal.
    await db
        .into(db.closingSnapshots)
        .insert(
          ClosingSnapshotsCompanion.insert(
            periodId: january.id,
            itemId: b.id,
            closingQty: 1,
          ),
        );

    await expectLater(
      db.periodsDao.closePeriod(january.id, today: today),
      throwsA(isA<SqliteException>()),
    );

    final snapshots = await db.select(db.closingSnapshots).get();
    expect([for (final s in snapshots) s.itemId], [b.id]);
    expect((await allPeriods()).single.status, PeriodStatus.open);
  });

  test('buka periode ditolak tanpa menyisakan baris', () async {
    await db.periodsDao.openPeriod('2026-01');

    await expectLater(db.periodsDao.openPeriod('2026-02'), rejected);

    expect(await allPeriods(), hasLength(1));
  });

  test('carry-over dari periode terakhir, bukan snapshot terbaru', () async {
    final a = await addItem('Gayo');
    final january = await db.periodsDao.openPeriod('2026-01');
    await setOpening(january, a, 1000);
    await db.periodsDao.closePeriod(january.id, today: today);
    final february = await db.periodsDao.openPeriod('2026-02');
    await addEntry(a, february, 5, qtyIn: 2000);
    await db.periodsDao.closePeriod(february.id, today: today);

    final april = await db.periodsDao.openPeriod('2026-04');

    expect(await balances(april), {'GB-001': 3000});
  });

  test('opening stock bisa diubah dan dihapus, tercatat di audit', () async {
    final a = await addItem('Gayo');
    final january = await db.periodsDao.openPeriod('2026-01');

    await setOpening(january, a, 1000);
    await setOpening(january, a, 2500);
    final opening = (await db.openingStockDao.watch(january.id).first).single;
    expect(opening.entry.qtyIn, 2500);
    await db.openingStockDao.removeOpening(opening.entry);

    expect(await db.openingStockDao.watch(january.id).first, isEmpty);
    final audit = await db.select(db.entryAudit).get();
    expect(
      [for (final row in audit) row.action.name],
      ['create', 'update', 'delete'],
    );
    expect(audit.last.afterJson, isNull);
  });

  test('opening yang sudah terpakai tidak bisa dikurangi', () async {
    final a = await addItem('Gayo');
    final january = await db.periodsDao.openPeriod('2026-01');
    await setOpening(january, a, 5000);
    await addEntry(a, january, 3, qtyOut: 4000);
    final opening = (await db.openingStockDao.watch(january.id).first).single;

    final negative = throwsA(isA<NegativeBalanceException>());
    await expectLater(setOpening(january, a, 3999), negative);
    await expectLater(
      db.openingStockDao.removeOpening(opening.entry),
      negative,
    );

    expect(await balances(january), {'GB-001': 1000});
  });

  test('opening manual ditolak di periode closed dan periode kedua', () async {
    final a = await addItem('Gayo');
    final january = await db.periodsDao.openPeriod('2026-01');
    await db.periodsDao.closePeriod(january.id, today: today);

    await expectLater(setOpening(january, a, 1000), rejected);
    final february = await db.periodsDao.openPeriod('2026-02');
    await expectLater(setOpening(february, a, 1000), rejected);
  });
}
