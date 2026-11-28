import 'package:intl/intl.dart';

final _qty = NumberFormat('#,##0.###', 'id_ID');

/// `12500` (x1000) menjadi `12,5`.
String formatQty(int qty) => _qty.format(qty / 1000);

// Titik hanya sah sebagai pemisah ribuan, jadi `12.5` ditolak alih-alih
// terbaca 125.
final _input = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,3}))?$');

/// Teks isian menjadi qty x1000; `null` bila formatnya tidak dikenali.
int? parseQty(String text) {
  final match = _input.firstMatch(text.trim());
  if (match == null) return null;
  final whole = int.tryParse(match.group(1)!.replaceAll('.', ''));
  if (whole == null || whole > 999999999) return null;
  return whole * 1000 + int.parse((match.group(2) ?? '').padRight(3, '0'));
}

/// Isian dalam gram menjadi qty x1000 kg (1 g = 1); `null` bila formatnya
/// tidak dikenali atau gramnya pecahan.
int? parseGrams(String text) {
  final grams = parseQty(text);
  if (grams == null || grams % 1000 != 0) return null;
  return grams ~/ 1000;
}
