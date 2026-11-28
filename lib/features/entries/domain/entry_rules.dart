import '../../items/domain/item.dart';
import '../../period/domain/period.dart';
import 'entry_type.dart';

/// Mutasi yang ditolak; [message] siap ditampilkan ke pengguna.
class EntryException implements Exception {
  const EntryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// [qty] dalam satuan x1000.
void ensureValidQty(int qty, ItemUnit unit) {
  if (qty <= 0) throw const EntryException('Jumlah harus lebih dari 0.');
  if (unit == ItemUnit.pcs && qty % 1000 != 0) {
    throw const EntryException('Satuan pcs harus bilangan bulat.');
  }
}

void ensureDateInPeriod(DateTime date, String periodLabel) {
  if (periodLabelOf(date) != periodLabel) {
    throw const EntryException('Tanggal harus di dalam bulan periode.');
  }
}

/// [date] digeser ke batas terdekat bulan periode bila berada di luarnya.
DateTime clampToPeriod(DateTime date, String periodLabel) {
  final first = DateTime.parse('$periodLabel-01');
  final last = DateTime(first.year, first.month + 1, 0);
  final day = DateTime(date.year, date.month, date.day);
  if (day.isBefore(first)) return first;
  if (day.isAfter(last)) return last;
  return day;
}

/// Entri periode closed terkunci. Opening setelah periode pertama berasal dari
/// carry-over, jadi ikut terkunci agar cocok dengan saldo akhir sebelumnya.
bool isEntryEditable({
  required EntryType type,
  required PeriodStatus status,
  required bool isFirstPeriod,
}) =>
    status == PeriodStatus.open && (type != EntryType.opening || isFirstPeriod);
