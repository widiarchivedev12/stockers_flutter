import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/items/domain/item.dart';

/// Lencana "GB" / "RB" di depan baris barang.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key});

  final ItemCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final green = category == ItemCategory.greenBean;
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: green ? colors.greenBean : colors.roastedBean,
        borderRadius: BorderRadius.circular(14),
      ),
      // Teks besar tidak boleh keluar dari lencana.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          category.prefix,
          semanticsLabel: category.label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: green ? colors.onGreenBean : colors.onRoastedBean,
          ),
        ),
      ),
    );
  }
}

/// Baris barang: judul dan keterangan di kiri, angka di kanan. Angka turun ke
/// baris sendiri bila tidak muat (angka panjang atau teks diperbesar).
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.leading,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          spacing: 14,
          children: [
            ?leading,
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    trailing,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Angka stok dengan satuan yang lebih kecil, contoh "124,5 kg".
class Quantity extends StatelessWidget {
  const Quantity(this.value, this.unit, {super.key, this.style});

  /// Sudah diformat.
  final String value;
  final String unit;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleLarge!;
    return Text.rich(
      TextSpan(
        text: value,
        children: [
          TextSpan(
            text: ' $unit',
            style: TextStyle(
              fontSize: base.fontSize! * 0.65,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      style: base,
    );
  }
}

/// Judul bagian di atas daftar.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

/// Beberapa baris dalam satu kartu, dipisah garis tipis.
class CardList extends StatelessWidget {
  const CardList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      // Material transparan agar efek tap terlihat di atas warna kartu.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(indent: 16, endIndent: 16),
            child,
          ],
        ],
      ),
    );
  }
}
