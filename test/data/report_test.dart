import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/entries/domain/entry_filter.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/report/data/excel_export.dart';

void main() {
  late AppDatabase db;
  late Period january;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final gayo = await db.itemsDao.createItem(
      name: 'Gayo',
      variety: ItemVariety.arabica,
      category: ItemCategory.greenBean,
      unit: ItemUnit.kg,
    );
    january = await db.periodsDao.openPeriod('2026-01');
    for (final (type, qty, day) in [
      (EntryType.opening, 10000, 1),
      (EntryType.productionIn, 2500, 5),
      (EntryType.salesOut, 4000, 9),
    ]) {
      await db.entriesDao.createEntry(
        itemId: gayo.id,
        type: type,
        qty: qty,
        date: DateTime(2026, 1, day),
        note: type == EntryType.salesOut ? '=1+1' : null,
      );
    }
  });
  tearDown(() => db.close());

  List<List<Object?>> read(List<int> bytes, String sheet) => [
    for (final row in Excel.decodeBytes(bytes)[sheet].rows)
      [
        for (final cell in row)
          switch (cell?.value) {
            TextCellValue(:final value) => value.toString(),
            IntCellValue(:final value) => value,
            DoubleCellValue(:final value) => value,
            DateCellValue(:final month, :final day) => '$day/$month',
            DateTimeCellValue(:final month, :final day) => '$day/$month',
            null => null,
            final other => other.toString(),
          },
      ],
  ];

  test('ringkasan memisahkan stok awal dari mutasi masuk', () async {
    final s = (await db.periodsDao.summaries(january.id)).single;

    expect(
      (s.opening, s.incoming, s.outgoing, s.closing),
      (10000, 2500, 4000, 8500),
    );
  });

  test('workbook laporan berisi angka yang bisa dijumlah', () async {
    final rows = read(
      buildReportWorkbook(await db.periodsDao.summaries(january.id)),
      'Laporan',
    );

    expect(rows.first.last, 'Saldo Akhir');
    expect(rows[1].take(5), ['GB-001', 'Gayo', 'Green Bean', 'Arabica', 'kg']);
    expect(rows[1].skip(5), [10, 2.5, 4, 8.5]);
  });

  test('workbook mutasi mengikuti urutan daftar', () async {
    final entries = await db.entriesDao.watchList((
      periodId: january.id,
      itemId: null,
      type: null,
      search: '',
      sort: EntrySort.newest,
    )).first;

    final rows = read(buildEntriesWorkbook(entries), 'Mutasi');

    expect(rows, hasLength(4));
    expect([for (final row in rows.skip(1)) row[0]], ['9/1', '5/1', '1/1']);
    expect(rows[1][4], 'Keluar');
    expect(rows[1][6], 4);
    // Catatan tetap teks, bukan formula.
    expect(rows[1][8], '=1+1');
  });
}
