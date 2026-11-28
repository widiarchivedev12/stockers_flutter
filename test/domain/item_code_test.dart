import 'package:flutter_test/flutter_test.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/items/domain/item_code.dart';
import 'package:stockers_flutter/features/period/domain/period.dart';

void main() {
  test('kode pertama per kategori', () {
    expect(nextItemCode(ItemCategory.greenBean, []), 'GB-001');
    expect(nextItemCode(ItemCategory.roastedBean, []), 'RB-001');
  });

  test('nomor terbesar dari prefix yang sama + 1', () {
    expect(
      nextItemCode(ItemCategory.greenBean, ['GB-002', 'GB-007', 'RB-050']),
      'GB-008',
    );
  });

  test('dibandingkan sebagai angka setelah lewat 999', () {
    expect(
      nextItemCode(ItemCategory.roastedBean, ['RB-999', 'RB-1000']),
      'RB-1001',
    );
  });

  test('label periode YYYY-MM', () {
    expect(periodLabelOf(DateTime(2026, 3, 31)), '2026-03');
  });
}
