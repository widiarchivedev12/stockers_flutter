enum EntryType {
  opening(isIncoming: true),
  productionIn(isIncoming: true),
  salesOut(isIncoming: false),
  adjustmentIn(isIncoming: true),
  adjustmentOut(isIncoming: false);

  const EntryType({required this.isIncoming});

  /// Menentukan kolom yang diisi: `qtyIn` atau `qtyOut`.
  final bool isIncoming;
}
