import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stockers_flutter/core/formatters/qty_format.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';
import 'package:stockers_flutter/features/period/domain/period_rules.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  const closedMarch = (label: '2026-03', status: PeriodStatus.closed);
  final rejected = throwsA(isA<PeriodException>());

  test('periode pertama boleh bulan apa saja', () {
    expect(() => ensureCanOpen('2026-03', []), returnsNormally);
  });

  test('boleh lompat bulan, tidak boleh sama atau mundur', () {
    expect(() => ensureCanOpen('2026-05', [closedMarch]), returnsNormally);
    expect(() => ensureCanOpen('2026-03', [closedMarch]), rejected);
    expect(() => ensureCanOpen('2026-02', [closedMarch]), rejected);
  });

  test('ditolak selama masih ada periode terbuka', () {
    const open = (label: '2026-04', status: PeriodStatus.open);

    expect(() => ensureCanOpen('2026-05', [open, closedMarch]), rejected);
  });

  test('periode closed tidak bisa diubah atau ditutup lagi', () {
    expect(() => ensureOpen(PeriodStatus.closed), rejected);
    expect(() => ensureOpen(PeriodStatus.open), returnsNormally);
  });

  test('pilihan bulan periode pertama diawali bulan ini', () {
    final labels = openableLabels(null, DateTime(2026, 1, 15));

    expect(labels.take(4), ['2026-01', '2026-02', '2025-12', '2025-11']);
  });

  test('pilihan bulan berikutnya dimulai setelah periode terakhir', () {
    final labels = openableLabels('2026-12', DateTime(2026, 12, 30));

    expect(labels.first, '2027-01');
    expect(labels, hasLength(12));
  });

  test('setelah jeda panjang, bulan ini tetap bisa dipilih', () {
    final labels = openableLabels('2024-01', DateTime(2026, 6, 1));

    expect(labels.first, '2024-02');
    expect(labels.last, '2026-07');
  });

  test('qty dibaca dengan koma desimal dan titik ribuan', () {
    expect(parseQty('12,5'), 12500);
    expect(parseQty(' 1.250 '), 1250000);
    expect(parseQty('1250,125'), 1250125);
    expect(parseQty('0,001'), 1);
    for (final bad in ['', '12.5', '1,2345', '-1', 'abc', ',5', '1.25.000']) {
      expect(parseQty(bad), null, reason: bad);
    }
  });

  test('isian gram dikonversi ke kg', () {
    expect(parseGrams('100'), 100);
    expect(parseGrams('250'), 250);
    expect(parseGrams('1.250'), 1250);
    for (final bad in ['', '12,5', '0.25', 'abc']) {
      expect(parseGrams(bad), null, reason: bad);
    }
    expect(formatQty(parseGrams('250')!), '0,25');
  });

  test('qty ditampilkan dan bisa dibaca kembali', () {
    expect(formatQty(1250500), '1.250,5');
    expect(parseQty(formatQty(1250500)), 1250500);
    expect(formatQty(0), '0');
  });
}
