import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/entries/data/entries_dao.dart';
import 'package:stockers_flutter/features/entries/domain/entry_filter.dart';
import 'package:stockers_flutter/features/entries/domain/entry_rules.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/entries/domain/stock_balance.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/period/domain/period_rules.dart';

void main() {
  late AppDatabase db;
  late Item gayo;
  late Period january;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    gayo = await db.itemsDao.createItem(
      name: 'Gayo',
      variety: ItemVariety.arabica,
      category: ItemCategory.greenBean,
      unit: ItemUnit.kg,
    );
    january = await db.periodsDao.openPeriod('2026-01');
  });
  tearDown(() => db.close());

  final negative = throwsA(isA<NegativeBalanceException>());
  final invalid = throwsA(isA<EntryException>());
  final locked = throwsA(isA<PeriodException>());

  Future<StockEntry> add(
    EntryType type,
    int qty, {
    int day = 1,
    Item? item,
    String? note,
  }) => db.entriesDao.createEntry(
    itemId: (item ?? gayo).id,
    type: type,
    qty: qty,
    date: DateTime(2026, 1, day),
    note: note,
  );

  Future<void> edit(
    StockEntry entry, {
    EntryType? type,
    int? qty,
    int? day,
    Item? item,
  }) => db.entriesDao.updateEntry(
    entry.id,
    itemId: item?.id ?? entry.itemId,
    type: type ?? entry.type,
    qty: qty ?? entry.qtyIn + entry.qtyOut,
    date: day == null ? entry.date : DateTime(2026, 1, day),
  );

  Future<Item> addItem(String name, [ItemUnit unit = ItemUnit.kg]) =>
      db.itemsDao.createItem(
        name: name,
        variety: ItemVariety.robusta,
        category: ItemCategory.roastedBean,
        unit: unit,
      );

  Future<List<EntryDetail>> list({
    int? periodId,
    int? itemId,
    EntryType? type,
    String search = '',
    EntrySort sort = EntrySort.oldest,
  }) => db.entriesDao.watchList((
    periodId: periodId,
    itemId: itemId,
    type: type,
    search: search,
    sort: sort,
  )).first;

  test('jenis menentukan kolom qty, catatan kosong jadi null', () async {
    final masuk = await add(EntryType.productionIn, 5000, note: '  ');
    final keluar = await add(EntryType.salesOut, 2000, note: ' kafe A ');

    expect((masuk.qtyIn, masuk.qtyOut, masuk.note), (5000, 0, null));
    expect((keluar.qtyIn, keluar.qtyOut, keluar.note), (0, 2000, 'kafe A'));
    expect(masuk.periodId, january.id);
  });

  test('keluar melebihi saldo ditolak tanpa jejak', () async {
    await add(EntryType.productionIn, 1000);

    await expectLater(add(EntryType.salesOut, 1001), negative);

    expect(await list(), hasLength(1));
    expect(await db.select(db.entryAudit).get(), hasLength(1));
  });

  test('isian tidak sah ditolak', () async {
    final pack = await addItem('Drip bag', ItemUnit.pcs);

    await expectLater(add(EntryType.productionIn, 0), invalid);
    await expectLater(add(EntryType.productionIn, 1500, item: pack), invalid);
    await expectLater(
      db.entriesDao.createEntry(
        itemId: gayo.id,
        type: EntryType.productionIn,
        qty: 1000,
        date: DateTime(2026, 2, 1),
      ),
      invalid,
    );
    expect(await list(), isEmpty);
  });

  test('barang bersatuan gram tersimpan apa adanya', () async {
    final sample = await addItem('Sampel cupping', ItemUnit.g);

    final entry = await add(EntryType.productionIn, 250000, item: sample);

    expect(entry.qtyIn, 250000);
    expect((await db.itemsDao.findByCode(sample.code))?.unit, ItemUnit.g);
  });

  test('tanpa periode terbuka tidak bisa input', () async {
    await db.periodsDao.closePeriod(january.id, today: DateTime(2026, 2, 1));

    await expectLater(add(EntryType.productionIn, 1000), locked);
  });

  test('opening: satu per barang, bertanggal awal periode', () async {
    final opening = await add(EntryType.opening, 1000, day: 20);

    expect(opening.date, DateTime(2026, 1, 1));
    await expectLater(add(EntryType.opening, 2000), invalid);
    await edit(opening, qty: 3000);
    expect((await list()).single.entry.qtyIn, 3000);
  });

  test('opening setelah periode pertama ditolak dan terkunci', () async {
    await add(EntryType.opening, 1000);
    await db.periodsDao.closePeriod(january.id, today: DateTime(2026, 2, 1));
    final february = await db.periodsDao.openPeriod('2026-02');
    final roasted = await addItem('House blend');

    await expectLater(
      db.entriesDao.createEntry(
        itemId: roasted.id,
        type: EntryType.opening,
        qty: 1000,
        date: february.startDate,
      ),
      invalid,
    );
    final carried = (await list(periodId: february.id)).single;
    expect(carried.editable, false);
    await expectLater(edit(carried.entry, qty: 9000), invalid);
    await expectLater(db.entriesDao.deleteEntry(carried.entry.id), invalid);
  });

  test('entri periode closed read-only', () async {
    final entry = await add(EntryType.productionIn, 1000);
    await db.periodsDao.closePeriod(january.id, today: DateTime(2026, 2, 1));

    await expectLater(edit(entry, qty: 2000), locked);
    await expectLater(db.entriesDao.deleteEntry(entry.id), locked);
    expect((await list()).single.editable, false);
  });

  test('edit dan hapus yang membuat saldo minus ditolak', () async {
    final masuk = await add(EntryType.productionIn, 5000, day: 2);
    await add(EntryType.salesOut, 4000, day: 10);

    await expectLater(edit(masuk, qty: 3999), negative);
    // Barang masuk dipindah ke setelah penjualan.
    await expectLater(edit(masuk, day: 11), negative);
    await expectLater(db.entriesDao.deleteEntry(masuk.id), negative);

    await edit(masuk, qty: 4000);
  });

  test('pindah barang memeriksa saldo barang lama dan baru', () async {
    final other = await addItem('House blend');
    final masuk = await add(EntryType.productionIn, 5000);
    final keluar = await add(EntryType.salesOut, 1000, day: 3);

    await expectLater(edit(masuk, item: other), negative);
    await expectLater(edit(keluar, item: other), negative);
  });

  test('buat, ubah, hapus tercatat di audit', () async {
    final entry = await add(EntryType.productionIn, 1000);
    await edit(entry, qty: 2500);
    await db.entriesDao.deleteEntry(entry.id);

    final audit = await db.select(db.entryAudit).get();
    expect(
      [for (final row in audit) row.action.name],
      ['create', 'update', 'delete'],
    );
    expect(audit[1].beforeJson, contains('1000'));
    expect(audit[1].afterJson, contains('2500'));
    expect(audit.last.afterJson, isNull);
    expect(await list(), isEmpty);
  });

  test('daftar: filter, pencarian, dan urutan', () async {
    final blend = await addItem('House blend');
    await add(EntryType.productionIn, 3000, day: 5, note: 'panen');
    await add(EntryType.productionIn, 9000, day: 2, item: blend);
    await add(EntryType.salesOut, 1000, day: 8);

    Future<List<int>> days(Future<List<EntryDetail>> result) async => [
      for (final d in await result) d.entry.date.day,
    ];

    expect(await days(list()), [2, 5, 8]);
    expect(await days(list(sort: EntrySort.newest)), [8, 5, 2]);
    expect(await days(list(sort: EntrySort.code)), [8, 5, 2]);
    expect(await days(list(sort: EntrySort.largest)), [2, 5, 8]);
    expect(await days(list(itemId: blend.id)), [2]);
    expect(await days(list(type: EntryType.salesOut)), [8]);
    expect(await days(list(periodId: january.id + 1)), isEmpty);
    expect(await days(list(search: 'house')), [2]);
    expect(await days(list(search: 'GB-001')), [5, 8]);
    expect(await days(list(search: 'panen')), [5]);
  });
}
