import 'package:excel/excel.dart';

import '../../entries/data/entries_dao.dart';
import '../../period/data/periods_dao.dart';

/// Qty ditulis sebagai angka agar bisa dijumlah di Excel.
CellValue _qty(int qty) => DoubleCellValue(qty / 1000);

/// Workbook daftar mutasi, urutannya mengikuti [entries].
List<int> buildEntriesWorkbook(List<EntryDetail> entries) => _workbook(
  'Mutasi',
  [
    'Tanggal',
    'Periode',
    'Kode',
    'Nama',
    'Jenis',
    'Masuk',
    'Keluar',
    'Satuan',
    'Catatan',
  ],
  [
    for (final (:entry, :item, :period, editable: _) in entries)
      [
        DateCellValue(
          year: entry.date.year,
          month: entry.date.month,
          day: entry.date.day,
        ),
        TextCellValue(period.label),
        TextCellValue(item.code),
        TextCellValue(item.name),
        TextCellValue(entry.type.label),
        _qty(entry.qtyIn),
        _qty(entry.qtyOut),
        TextCellValue(item.unit.name),
        TextCellValue(entry.note ?? ''),
      ],
  ],
);

List<int> buildReportWorkbook(List<ItemSummary> summaries) => _workbook(
  'Laporan',
  [
    'Kode',
    'Nama',
    'Kategori',
    'Varietas',
    'Satuan',
    'Stok Awal',
    'Masuk',
    'Keluar',
    'Saldo Akhir',
  ],
  [
    for (final s in summaries)
      [
        TextCellValue(s.item.code),
        TextCellValue(s.item.name),
        TextCellValue(s.item.category.label),
        TextCellValue(s.item.variety.label),
        TextCellValue(s.item.unit.name),
        _qty(s.opening),
        _qty(s.incoming),
        _qty(s.outgoing),
        _qty(s.closing),
      ],
  ],
);

List<int> _workbook(
  String sheetName,
  List<String> headers,
  List<List<CellValue>> rows,
) {
  final excel = Excel.createExcel();
  excel.rename(excel.getDefaultSheet()!, sheetName);
  final sheet = excel[sheetName];
  sheet.appendRow([for (final h in headers) TextCellValue(h)]);
  for (final row in rows) {
    sheet.appendRow(row);
  }
  return excel.encode()!;
}
