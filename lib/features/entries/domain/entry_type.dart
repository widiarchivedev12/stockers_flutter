enum EntryType {
  opening('Opening Stock', isIncoming: true),
  productionIn('Masuk', isIncoming: true),
  salesOut('Keluar', isIncoming: false);

  const EntryType(this.label, {required this.isIncoming});

  final String label;

  /// Menentukan kolom yang diisi: `qtyIn` atau `qtyOut`.
  final bool isIncoming;
}
