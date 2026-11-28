import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/features/entries/domain/entry_type.dart';
import 'package:stockers_flutter/features/entries/domain/stock_balance.dart';

DateTime day(int d) => DateTime(2026, 1, d);

void main() {
  final opening = StockMovement(id: 1, date: day(1), qtyIn: 10000);
  final sale = StockMovement(id: 2, date: day(10), qtyOut: 8000);

  List<int> balances(List<StockMovement> m) => [
    for (final row in runningBalances(m)) row.balance,
  ];

  test('saldo mengikuti urutan tanggal, bukan urutan input', () {
    final backdated = StockMovement(id: 3, date: day(5), qtyIn: 2500);

    expect(balances([opening, sale, backdated]), [10000, 12500, 4500]);
    expect(closingBalance([opening, sale, backdated]), 4500);
  });

  test('tanggal sama diurutkan menurut id, entri baru paling akhir', () {
    final draft = StockMovement(date: day(10), qtyIn: 1000);
    final later = StockMovement(id: 9, date: day(10), qtyIn: 500);

    expect(
      [
        for (final r in runningBalances([draft, later, sale])) r.movement,
      ],
      [sale, later, draft],
    );
  });

  test('saldo tepat nol diterima', () {
    final all = StockMovement(date: day(11), qtyOut: 2000);

    expect(() => ensureNonNegative([opening, sale, all]), returnsNormally);
  });

  test('keluar melebihi saldo ditolak', () {
    final tooMuch = StockMovement(date: day(11), qtyOut: 2001);

    expect(
      () => ensureNonNegative([opening, sale, tooMuch]),
      throwsA(
        isA<NegativeBalanceException>()
            .having((e) => e.date, 'date', day(11))
            .having((e) => e.balance, 'balance', -1),
      ),
    );
  });

  test('entri mundur tanggal ditolak walau saldo akhir masih positif', () {
    final backdated = StockMovement(date: day(5), qtyOut: 5000);
    final restock = StockMovement(id: 3, date: day(20), qtyIn: 9000);

    expect(
      () => ensureNonNegative([opening, sale, restock, backdated]),
      throwsA(isA<NegativeBalanceException>()),
    );
  });

  test('hapus atau edit entri masuk yang sudah terpakai ditolak', () {
    expect(
      () => ensureNonNegative([sale]),
      throwsA(isA<NegativeBalanceException>()),
    );
    final edited = StockMovement(id: 1, date: day(1), qtyIn: 7000);
    expect(
      () => ensureNonNegative([edited, sale]),
      throwsA(isA<NegativeBalanceException>()),
    );
  });

  test('arah mutasi per jenis', () {
    expect(EntryType.values.where((t) => t.isIncoming), [
      EntryType.opening,
      EntryType.productionIn,
      EntryType.adjustmentIn,
    ]);
  });
}
