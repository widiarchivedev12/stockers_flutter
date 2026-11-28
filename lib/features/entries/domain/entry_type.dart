enum EntryType {
  opening('Opening Stock', isIncoming: true),
  productionIn('Masuk (produksi)', isIncoming: true),
  salesOut('Keluar (penjualan)', isIncoming: false),
  adjustmentIn('Adjustment masuk', isIncoming: true),
  adjustmentOut('Adjustment keluar', isIncoming: false);

  const EntryType(this.label, {required this.isIncoming});

  final String label;

  /// Menentukan kolom yang diisi: `qtyIn` atau `qtyOut`.
  final bool isIncoming;
}
