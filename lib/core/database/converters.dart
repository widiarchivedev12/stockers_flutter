import 'package:drift/drift.dart';

/// Tanggal tanpa jam disimpan sebagai teks `YYYY-MM-DD`: urutannya benar dan
/// tidak bergeser bila zona waktu HP berubah.
class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromSql(String fromDb) => DateTime.parse(fromDb);

  @override
  String toSql(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
