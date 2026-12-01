import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  // Overflow membuat tes gagal, jadi cukup membuka setiap layar.
  testWidgets('HP kecil, teks besar, mode gelap: tanpa overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final db = await pumpApp(tester);
    final item = await db.itemsDao.createItem(
      name: 'Aceh Gayo Natural Anaerobic Lot Panjang Sekali',
      variety: ItemVariety.arabica,
      category: ItemCategory.roastedBean,
      unit: ItemUnit.kg,
    );
    final period = await db.periodsDao.openPeriod(
      periodLabelOf(DateTime.now()),
    );
    await db.entriesDao.createEntry(
      itemId: item.id,
      type: EntryType.productionIn,
      qty: 123456789,
      date: period.startDate,
      note: 'Catatan yang cukup panjang untuk memenuhi lebih dari satu baris',
    );
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: finder.toString());
    }

    Future<void> tab(String label) =>
        tap(find.widgetWithText(NavigationDestination, label));

    expect(find.text('Saatnya backup'), findsOneWidget);
    for (final label in ['Mutasi', 'Input', 'Laporan', 'Periode', 'Beranda']) {
      await tab(label);
    }

    await tab('Input');
    await tap(find.byType(DropdownButtonFormField<int?>));
    await tap(find.textContaining('RB-001').last);

    await tab('Mutasi');
    await tap(find.textContaining('RB-001'));
    await tap(find.byType(BackButton));

    await tab('Periode');
    await tap(find.widgetWithText(FilledButton, 'Tutup Buku'));
    await tap(find.text('Batal'));

    await tab('Beranda');
    // Dengan teks besar, daftar barang ada di bawah panel total.
    await tester.scrollUntilVisible(
      find.textContaining('Aceh Gayo'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(find.textContaining('Aceh Gayo'));
    await tap(find.byType(BackButton));

    await tap(find.byTooltip('Pengaturan'));
    await tap(find.text('Panduan'));
  });

  testWidgets('Panduan: akhir halaman di atas tombol navigasi HP', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();
    // Dua kali: panjang daftar baru pasti setelah bagian bawah dibangun.
    for (var i = 0; i < 2; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }

    expect(
      tester.getBottomLeft(find.textContaining('Di Pengaturan. Semua')).dy,
      lessThanOrEqualTo(640 - 48),
    );
  });
}
