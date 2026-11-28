import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('dashboard, kartu stok, laporan, dan export', (tester) async {
    // Layar HP kecil.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shared = <String>[];
    final saved = <String>[];

    Future<void> tap(Finder finder) async {
      await tester.pumpAndSettle();
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> tab(String label) =>
        tap(find.widgetWithText(NavigationDestination, label));

    await pumpApp(
      tester,
      onShare: (fileName, bytes) async {
        expect(bytes, isNotEmpty);
        shared.add(fileName);
        return true;
      },
      onSave: (fileName, bytes) async {
        expect(bytes, isNotEmpty);
        saved.add(fileName);
        return true;
      },
    );
    await tap(find.text('Ke Periode'));
    await tap(find.text('Buka Periode Pertama'));
    await tap(find.text('Buka'));

    await tab('Beranda');
    expect(find.text('Belum ada mutasi di periode ini.'), findsOneWidget);

    await tap(find.text('Tambah mutasi'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama bean'),
      'Gayo',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah'),
      '12,5',
    );
    await tap(find.widgetWithText(FilledButton, 'Simpan'));

    // Saldo di dashboard mengikuti data.
    await tab('Beranda');
    // Sekali di panel total, sekali di baris barang.
    expect(find.text('12,5 kg'), findsNWidgets(2));

    await tap(find.text('Gayo'));
    expect(find.text('Kartu Stok GB-001'), findsOneWidget);
    expect(find.text('+12,5'), findsOneWidget);
    expect(find.text('Saldo 12,5 kg'), findsOneWidget);
    await tap(find.byType(BackButton));

    await tab('Laporan');
    expect(find.text('Total kg'), findsOneWidget);
    expect(find.text('Total pcs'), findsNothing);
    expect(find.text('GB-001 · Gayo (kg)'), findsOneWidget);
    await tap(find.text('Export Excel'));
    await tap(find.text('Bagikan'));

    await tab('Mutasi');
    await tap(find.byTooltip('Export Excel'));
    await tap(find.text('Simpan ke HP'));
    expect(find.text('File tersimpan.'), findsOneWidget);

    final label = periodLabelOf(DateTime.now());
    expect(shared, ['laporan-$label.xlsx']);
    expect(saved, ['mutasi-stok-$label.xlsx']);
    expect(tester.takeException(), isNull);
  });
}
