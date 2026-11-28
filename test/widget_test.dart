import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/app/app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('bottom nav berpindah antar 5 tab', (tester) async {
    await tester.pumpWidget(const StockersApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(5));

    const tabs = {
      'Mutasi': 'Daftar mutasi belum tersedia.',
      'Input': 'Form mutasi belum tersedia.',
      'Laporan': 'Laporan periode belum tersedia.',
      'Periode': 'Panel periode belum tersedia.',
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
    await tester.pumpWidget(const StockersApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Backup dan restore belum tersedia.'), findsOneWidget);

    // pageBack() mencari tooltip bahasa Inggris, tidak cocok untuk id_ID.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Saldo periode aktif belum tersedia.'), findsOneWidget);
  });
}
