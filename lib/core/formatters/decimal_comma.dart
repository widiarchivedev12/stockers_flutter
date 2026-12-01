import 'package:flutter/services.dart';

/// Banyak keyboard angka Android hanya punya titik, sedangkan desimal di
/// aplikasi memakai koma: titik yang diketik langsung diganti koma.
///
/// Hanya karakter yang baru diketik yang diubah, jadi teks tempelan seperti
/// `1.250` tetap terbaca sebagai ribuan.
final decimalComma = TextInputFormatter.withFunction((oldValue, newValue) {
  final cursor = newValue.selection.end;
  if (cursor < 1 || newValue.text[cursor - 1] != '.') return newValue;

  // Panjang teks bila tepat satu karakter menggantikan pilihan sebelumnya.
  final selected = oldValue.selection.isValid
      ? oldValue.selection.end - oldValue.selection.start
      : 0;
  if (newValue.text.length != oldValue.text.length - selected + 1) {
    return newValue;
  }
  return newValue.copyWith(
    text: newValue.text.replaceRange(cursor - 1, cursor, ','),
  );
});
