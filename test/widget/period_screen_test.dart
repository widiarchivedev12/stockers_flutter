import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/core/formatters/date_format.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('periode pertama, opening stock, lalu tutup buku', (
    tester,
  ) async {
    final thisMonth = formatPeriodLabel(periodLabelOf(DateTime.now()));

    // Layar HP kecil.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Periode'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Periode Pertama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text(thisMonth), findsOneWidget);

    await tester.tap(find.text('Tambah Opening Stock'));
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextFormField, 'Nama bean');
    final qty = find.widgetWithText(TextFormField, 'Jumlah awal');
    final save = find.widgetWithText(FilledButton, 'Simpan');

    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Nama wajib diisi'), findsOneWidget);

    await tester.enterText(name, 'Gayo');
    await tester.enterText(qty, '12.5');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('desimal pakai koma'), findsOneWidget);

    await tester.enterText(qty, '12,5');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('GB-001'), findsOneWidget);
    expect(find.text('12,5 kg'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Tutup Buku'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialog, matching: find.text('GB-001 · Gayo')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('12,5 kg')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Tutup Buku')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada periode terbuka'), findsOneWidget);
    expect(find.text('Buka Periode Baru'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
