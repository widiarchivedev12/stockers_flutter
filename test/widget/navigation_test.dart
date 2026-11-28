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
      'Laporan': 'Belum ada periode.',
      'Periode': 'Buka Periode Pertama',
      'Beranda': 'Buka periode dulu untuk melihat saldo.',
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
    expect(find.text('Belum pernah backup'), findsOneWidget);

    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('1. Buka periode'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // pageBack() mencari tooltip bahasa Inggris, tidak cocok untuk id_ID.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Buka periode dulu untuk melihat saldo.'), findsOneWidget);
  });

  testWidgets('tombol tema di Beranda mengganti dan menyimpan pilihan', (
    tester,
  ) async {
    final store = MemoryThemeStore();
    await pumpApp(tester, themeStore: store);
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(NavigationBar))).brightness;
    expect(brightness(), Brightness.light);

    for (final (label, expected) in [
      ('Gelap', Brightness.dark),
      ('Terang', Brightness.light),
    ]) {
      await tester.tap(find.byTooltip('Tema'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(brightness(), expected);
    }
    expect(store.mode, ThemeMode.light);
  });
}
