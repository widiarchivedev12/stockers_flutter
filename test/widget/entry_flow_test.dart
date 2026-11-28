import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('input, daftar, filter, ubah, hapus, lalu tutup buku', (
    tester,
  ) async {
    // Layar HP kecil.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> tap(Finder finder) async {
      // Selesaikan dulu scroll otomatis ke field yang baru diisi.
      await tester.pumpAndSettle();
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> tab(String label) =>
        tap(find.widgetWithText(NavigationDestination, label));

    /// Pilih [option] pada dropdown berlabel [label].
    Future<void> choose(String label, String option) async {
      await tap(
        find
            .ancestor(
              of: find.text(label),
              matching: find.byType(InputDecorator),
            )
            .first,
      );
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    final qty = find.widgetWithText(TextFormField, 'Jumlah');
    final save = find.widgetWithText(FilledButton, 'Simpan');

    await pumpApp(tester);
    await tab('Input');
    await tap(find.text('Ke Periode'));
    await tap(find.text('Buka Periode Pertama'));
    await tap(find.text('Buka'));
    expect(find.textContaining('Catat di tab Input'), findsOneWidget);

    // Barang baru sekaligus Opening Stock.
    await tab('Input');
    // Satuan g tidak butuh tombol konversi.
    expect(find.byType(SegmentedButton<bool>), findsOneWidget);
    await choose('Satuan', 'g');
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    await choose('Satuan', 'kg');
    await tap(save);
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Kode otomatis: GB-001'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama bean'),
      'Gayo',
    );
    await choose('Jenis mutasi', 'Opening Stock');
    expect(find.text('Opening Stock selalu di awal periode'), findsOneWidget);
    await tester.enterText(qty, '12.5');
    await tap(save);
    expect(find.textContaining('desimal pakai koma'), findsOneWidget);
    await tester.enterText(qty, '12,5');
    await tap(save);
    expect(find.textContaining('Saldo saat ini: 12,5 kg'), findsOneWidget);

    // Barang tetap terpilih; keluar melebihi saldo ditolak.
    await choose('Jenis mutasi', 'Keluar');
    await tester.enterText(qty, '20');
    await tap(save);
    expect(find.textContaining('stok tidak cukup'), findsOneWidget);
    await tester.enterText(qty, '2,5');
    await tap(save);
    expect(find.textContaining('Saldo saat ini: 10 kg'), findsOneWidget);

    // Ketik dalam gram, tersimpan dalam kg.
    await tap(find.text('g'));
    await tester.enterText(qty, '12,5');
    await tap(save);
    expect(find.textContaining('bilangan bulat'), findsOneWidget);
    await tester.enterText(qty, '250');
    await tester.pumpAndSettle();
    expect(find.text('= 0,25 kg'), findsOneWidget);
    await tap(save);
    expect(find.textContaining('Saldo saat ini: 9,75 kg'), findsOneWidget);

    await tab('Mutasi');
    expect(find.text('+12,5 kg'), findsOneWidget);
    expect(find.text('−0,25 kg'), findsOneWidget);
    expect(find.text('−2,5 kg'), findsOneWidget);

    await tap(find.widgetWithText(ActionChip, 'Semua jenis'));
    await tap(find.widgetWithText(MenuItemButton, 'Keluar'));
    expect(find.text('+12,5 kg'), findsNothing);
    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada mutasi.'), findsOneWidget);
    await tap(find.byTooltip('Hapus pencarian'));

    // Hapus entri gram.
    await tap(find.text('−0,25 kg'));
    await tap(find.text('Hapus mutasi'));
    await tap(find.widgetWithText(FilledButton, 'Hapus'));

    // Ubah.
    await tap(find.text('−2,5 kg'));
    expect(find.text('Ubah Mutasi'), findsOneWidget);
    await tester.enterText(qty, '3');
    await tap(save);
    expect(find.text('−3 kg'), findsOneWidget);

    // Hapus.
    await tap(find.text('−3 kg'));
    await tap(find.text('Hapus mutasi'));
    await tap(find.widgetWithText(FilledButton, 'Hapus'));
    expect(find.text('Tidak ada mutasi.'), findsOneWidget);

    // Setelah tutup buku, entri terkunci.
    await tab('Periode');
    await tap(find.widgetWithText(FilledButton, 'Tutup Buku'));
    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialog, matching: find.text('12,5 kg')),
      findsOneWidget,
    );
    await tap(find.descendant(of: dialog, matching: find.text('Tutup Buku')));
    expect(find.text('Buka Periode Baru'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);

    await tab('Mutasi');
    await tap(find.widgetWithText(ActionChip, 'Keluar'));
    await tap(find.widgetWithText(MenuItemButton, 'Semua jenis'));
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    await tap(find.text('+12,5 kg'));
    expect(find.textContaining('hanya bisa dilihat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
