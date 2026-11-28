import 'item.dart';

/// Kode berikutnya `{PREFIX}-{NNN}`: nomor terbesar dari prefix kategori + 1.
///
/// Nomor dibandingkan sebagai angka, jadi tetap benar setelah lewat 999.
String nextItemCode(ItemCategory category, Iterable<String> existingCodes) {
  final pattern = RegExp('^${category.prefix}-(\\d+)\$');
  var max = 0;
  for (final code in existingCodes) {
    final match = pattern.firstMatch(code);
    if (match == null) continue;
    final number = int.parse(match.group(1)!);
    if (number > max) max = number;
  }
  return '${category.prefix}-${(max + 1).toString().padLeft(3, '0')}';
}
