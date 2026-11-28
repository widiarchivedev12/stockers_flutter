import 'entry_type.dart';

/// Satu-satunya urutan yang diizinkan.
enum EntrySort {
  newest('Terbaru'),
  oldest('Terlama'),
  code('Kode barang'),
  largest('Jumlah terbesar');

  const EntrySort(this.label);

  final String label;
}

/// `null` berarti tidak disaring. Record agar bisa jadi kunci provider.
typedef EntryFilter = ({
  int? periodId,
  int? itemId,
  EntryType? type,
  String search,
  EntrySort sort,
});
