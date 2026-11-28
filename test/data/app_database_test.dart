import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/entries/data/entries_dao.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/entries/domain/stock_balance.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  final rejected = throwsA(isA<SqliteException>());

  Future<Item> addItem([ItemCategory category = ItemCategory.greenBean]) {
    return db.itemsDao.createItem(
      name: ' Gayo ',
      variety: ItemVariety.arabica,
      category: category,
      unit: ItemUnit.kg,
    );
  }

  Future<int> addPeriod(String label, PeriodStatus status) {
    return db
        .into(db.periods)
        .insert(
          PeriodsCompanion.insert(
            label: label,
            startDate: DateTime.parse('$label-01'),
            status: status,
          ),
        );
  }

  Future<int> addEntry(
    int itemId,
    int periodId,
    int day, {
    int qtyIn = 0,
    int qtyOut = 0,
  }) {
    return db
        .into(db.stockEntries)
        .insert(
          StockEntriesCompanion.insert(
            itemId: itemId,
            periodId: periodId,
            date: DateTime(2026, 1, day),
            type: qtyIn > 0 ? EntryType.productionIn : EntryType.salesOut,
            qtyIn: Value(qtyIn),
            qtyOut: Value(qtyOut),
          ),
        );
  }

  test('kode barang di-generate berurutan per kategori', () async {
    final first = await addItem();
    final second = await addItem();
    final roasted = await addItem(ItemCategory.roastedBean);

    expect(
      [first.code, second.code, roasted.code],
      ['GB-001', 'GB-002', 'RB-001'],
    );
    expect(first.name, 'Gayo');
    expect((await db.itemsDao.findByCode('GB-002'))?.id, second.id);
    expect(await db.itemsDao.findByCode('GB-009'), isNull);
  });

  test('pembuatan bersamaan tidak menghasilkan kode ganda', () async {
    final created = await Future.wait([addItem(), addItem(), addItem()]);

    expect({for (final i in created) i.code}, hasLength(3));
  });

  test('hanya boleh satu periode open', () async {
    await addPeriod('2026-01', PeriodStatus.closed);
    await addPeriod('2026-02', PeriodStatus.closed);
    await addPeriod('2026-03', PeriodStatus.open);

    await expectLater(addPeriod('2026-04', PeriodStatus.open), rejected);
  });

  test('label periode unik', () async {
    await addPeriod('2026-01', PeriodStatus.closed);

    await expectLater(addPeriod('2026-01', PeriodStatus.open), rejected);
  });

  test('entri butuh tepat satu qty positif', () async {
    final item = await addItem();
    final period = await addPeriod('2026-01', PeriodStatus.open);

    for (final (qtyIn, qtyOut) in [(0, 0), (1, 1), (-1, 0), (0, -1)]) {
      await expectLater(
        addEntry(item.id, period, 1, qtyIn: qtyIn, qtyOut: qtyOut),
        rejected,
        reason: 'qtyIn=$qtyIn qtyOut=$qtyOut',
      );
    }
  });

  test('foreign key ditegakkan', () async {
    final period = await addPeriod('2026-01', PeriodStatus.open);

    await expectLater(addEntry(999, period, 1, qtyIn: 1), rejected);
  });

  test('snapshot unik per periode dan barang', () async {
    final item = await addItem();
    final period = await addPeriod('2026-01', PeriodStatus.closed);
    Future<int> snapshot() => db
        .into(db.closingSnapshots)
        .insert(
          ClosingSnapshotsCompanion.insert(
            periodId: period,
            itemId: item.id,
            closingQty: 1000,
          ),
        );

    await snapshot();
    await expectLater(snapshot(), rejected);
  });

  test('entri dibaca urut tanggal dan tanggalnya utuh', () async {
    final item = await addItem();
    final period = await addPeriod('2026-01', PeriodStatus.open);
    await addEntry(item.id, period, 1, qtyIn: 10000);
    await addEntry(item.id, period, 10, qtyOut: 8000);
    await addEntry(item.id, period, 5, qtyIn: 2500);

    final entries = await db.entriesDao.entriesFor(
      itemId: item.id,
      periodId: period,
    );

    expect([for (final e in entries) e.date.day], [1, 5, 10]);
    expect(entries.first.date, DateTime(2026, 1, 1));
    expect(closingBalance(entries.map((e) => e.toMovement())), 4500);
  });

  test('saldo per barang mengikuti perubahan data', () async {
    final a = await addItem();
    final b = await addItem();
    final period = await addPeriod('2026-01', PeriodStatus.open);
    await addEntry(a.id, period, 1, qtyIn: 10000);
    await addEntry(a.id, period, 2, qtyOut: 2500);
    await addEntry(b.id, period, 1, qtyIn: 500);

    final stream = db.entriesDao.watchBalances(period);
    final expectation = expectLater(
      stream,
      emitsInOrder([
        {a.id: 7500, b.id: 500},
        {a.id: 7500, b.id: 1500},
      ]),
    );
    await stream.first;
    await addEntry(b.id, period, 3, qtyIn: 1000);
    await expectation;
  });
}
