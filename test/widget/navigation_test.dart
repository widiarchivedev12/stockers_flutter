import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('bottom nav berpindah antar 5 tab', (tester) async {
    await pumpApp(tester);

    expect(find.byType(NavigationDestination), findsNWidgets(5));

    const tabs = {
      'Mutasi': 'Tidak ada mutasi.',
      'Input': 'Buka periode dulu sebelum mencatat mutasi.',
      'Laporan': 'Laporan periode belum tersedia.',
      'Periode': 'Buka Periode Pertama',
      'Beranda': 'Saldo periode aktif belum tersedia.',
    };
    for (final MapEntry(key: label, value: message) in tabs.entries) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('Pengaturan dibuka dari Beranda dan bisa kembali', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Backup dan restore belum tersedia.'), findsOneWidget);

    // pageBack() mencari tooltip bahasa Inggris, tidak cocok untuk id_ID.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Saldo periode aktif belum tersedia.'), findsOneWidget);
  });
}
