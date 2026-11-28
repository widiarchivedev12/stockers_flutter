/// Satu mutasi milik satu barang pada satu periode. Qty dalam satuan x1000.
class StockMovement {
  const StockMovement({
    this.id,
    required this.date,
    this.qtyIn = 0,
    this.qtyOut = 0,
  });

  /// `null` untuk entri yang belum disimpan.
  final int? id;
  final DateTime date;
  final int qtyIn;
  final int qtyOut;
}

/// Urutan `(date, id)`. Entri baru jatuh paling akhir pada tanggalnya.
int compareMovements(StockMovement a, StockMovement b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  if (a.id == b.id) return 0;
  if (a.id == null) return 1;
  if (b.id == null) return -1;
  return a.id!.compareTo(b.id!);
}

/// Saldo berjalan tiap mutasi, sudah diurutkan.
List<({StockMovement movement, int balance})> runningBalances(
  Iterable<StockMovement> movements,
) {
  var balance = 0;
  return [
    for (final m in movements.toList()..sort(compareMovements))
      (movement: m, balance: balance += m.qtyIn - m.qtyOut),
  ];
}

int closingBalance(Iterable<StockMovement> movements) =>
    movements.fold(0, (sum, m) => sum + m.qtyIn - m.qtyOut);

class NegativeBalanceException implements Exception {
  const NegativeBalanceException(this.date, this.balance);

  /// Tanggal pertama saldo menjadi negatif.
  final DateTime date;
  final int balance;

  @override
  String toString() => 'NegativeBalanceException($date, $balance)';
}

/// Dipakai sebelum simpan, edit, atau hapus: berikan daftar mutasi **sesudah**
/// perubahan. Melempar [NegativeBalanceException] bila ada titik saldo < 0.
void ensureNonNegative(Iterable<StockMovement> movements) {
  for (final (:movement, :balance) in runningBalances(movements)) {
    if (balance < 0) {
      throw NegativeBalanceException(movement.date, balance);
    }
  }
}
