/// Prefix kode barang mengikuti kategori; tidak ada prefix bebas.
enum ItemCategory {
  greenBean('GB', 'Green Bean'),
  roastedBean('RB', 'Roasted Bean');

  const ItemCategory(this.prefix, this.label);

  final String prefix;
  final String label;
}

enum ItemVariety {
  arabica('Arabica'),
  robusta('Robusta'),
  blend('Blend');

  const ItemVariety(this.label);

  final String label;
}

/// Barang baru selalu kg. `g` dan `pcs` tinggal untuk membaca data dan backup
/// lama; menghapusnya membuat baris itu tidak terbaca.
enum ItemUnit { kg, g, pcs }
