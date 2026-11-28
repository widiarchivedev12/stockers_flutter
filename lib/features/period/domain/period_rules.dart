import 'period.dart';

/// Pelanggaran aturan periode; [message] siap ditampilkan ke pengguna.
class PeriodException implements Exception {
  const PeriodException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Boleh melompati bulan, tetapi tidak boleh mundur dari periode terakhir.
void ensureCanOpen(
  String label,
  Iterable<({String label, PeriodStatus status})> existing,
) {
  if (existing.any((p) => p.status == PeriodStatus.open)) {
    throw const PeriodException(
      'Masih ada periode yang terbuka. Tutup buku dulu.',
    );
  }
  // Label `YYYY-MM` urut secara leksikografis.
  if (existing.any((p) => p.label.compareTo(label) >= 0)) {
    throw const PeriodException('Periode baru harus setelah periode terakhir.');
  }
}

void ensureOpen(PeriodStatus status) {
  if (status != PeriodStatus.open) {
    throw const PeriodException('Periode ini sudah ditutup.');
  }
}

/// Bulan yang ditawarkan saat membuka periode; yang pertama adalah default.
///
/// Periode pertama: bulan ini, bulan depan, lalu 12 bulan ke belakang.
/// Berikutnya: bulan setelah [lastLabel] sampai paling tidak bulan depan.
List<String> openableLabels(String? lastLabel, DateTime today) {
  String label(int year, int month) => periodLabelOf(DateTime(year, month));

  if (lastLabel == null) {
    return [
      label(today.year, today.month),
      label(today.year, today.month + 1),
      for (var i = 1; i <= 12; i++) label(today.year, today.month - i),
    ];
  }

  final last = DateTime.parse('$lastLabel-01');
  final nextMonth = label(today.year, today.month + 1);
  final result = <String>[];
  for (var i = 1; ; i++) {
    final candidate = label(last.year, last.month + i);
    if (i > 12 && candidate.compareTo(nextMonth) > 0) break;
    result.add(candidate);
  }
  return result;
}
