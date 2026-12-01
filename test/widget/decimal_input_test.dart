import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('titik dari keyboard angka menjadi koma di kolom Jumlah', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Periode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Periode Pertama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Input'));
    await tester.pumpAndSettle();

    // Barang baru selalu kg.
    expect(find.text('Satuan'), findsNothing);

    final qty = find.widgetWithText(TextFormField, 'Jumlah');
    await tester.ensureVisible(qty);
    await tester.pumpAndSettle();
    await tester.showKeyboard(qty);

    final field = find.descendant(of: qty, matching: find.byType(EditableText));
    // Satu ketukan tombol pada satu waktu, seperti keyboard sungguhan.
    for (final key in '10.5'.split('')) {
      final text = '${tester.widget<EditableText>(field).controller.text}$key';
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      await tester.pump();
    }
    expect(find.text('10,5'), findsOneWidget);

    // Tempelan utuh tidak diubah: titik ribuan tetap sah.
    await tester.enterText(qty, '1.250');
    await tester.pump();
    expect(find.text('1.250'), findsOneWidget);
  });
}
