import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('reset semua data butuh konfirmasi ketik HAPUS', (tester) async {
    final db = await pumpApp(tester);
    Future<Item> addItem() => db.itemsDao.createItem(
      name: 'Gayo',
      variety: ItemVariety.arabica,
      category: ItemCategory.greenBean,
      unit: ItemUnit.kg,
    );
    final item = await addItem();
    // Periode tertutup ikut membuat snapshot, jadi semua tabel terisi.
    final period = await db.periodsDao.openPeriod(
      periodLabelOf(DateTime.now()),
    );
    await db.entriesDao.createEntry(
      itemId: item.id,
      type: EntryType.productionIn,
      qty: 5000,
      date: period.startDate,
    );
    await db.periodsDao.closePeriod(period.id, today: DateTime.now());
    await tester.pumpAndSettle();

    Future<void> openDialog() async {
      await tester.tap(find.byTooltip('Pengaturan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset semua data'));
      await tester.pumpAndSettle();
    }

    final confirm = find.widgetWithText(FilledButton, 'Hapus semua');
    bool enabled() => tester.widget<FilledButton>(confirm).onPressed != null;

    await openDialog();
    expect(enabled(), isFalse);
    await tester.enterText(find.byType(TextField), 'hapu');
    await tester.pump();
    expect(enabled(), isFalse);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(await db.select(db.items).get(), hasLength(1));

    await tester.tap(find.text('Reset semua data'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'HAPUS');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    for (final table in db.allTables) {
      expect(
        await db.select(table).get(),
        isEmpty,
        reason: table.actualTableName,
      );
    }
    expect(find.text('Semua data sudah dihapus.'), findsOneWidget);
    // Kembali ke Beranda dalam keadaan kosong.
    expect(find.text('Buka periode dulu untuk melihat saldo.'), findsOneWidget);
    // Kode barang mulai lagi dari awal.
    expect((await addItem()).code, 'GB-001');
    expect(tester.takeException(), isNull);
  });
}
