import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../domain/item.dart';
import '../domain/item_code.dart';

part 'items_dao.g.dart';

@DriftAccessor(tables: [Items])
class ItemsDao extends DatabaseAccessor<AppDatabase> with _$ItemsDaoMixin {
  ItemsDao(super.db);

  /// Kode dibuat dan disimpan dalam satu transaksi agar tidak bentrok.
  Future<Item> createItem({
    required String name,
    required ItemVariety variety,
    required ItemCategory category,
    required ItemUnit unit,
  }) {
    return transaction(() async {
      return into(items).insertReturning(
        ItemsCompanion.insert(
          code: await previewNextCode(category),
          name: name.trim(),
          variety: variety,
          category: category,
          unit: unit,
        ),
      );
    });
  }

  Future<String> previewNextCode(ItemCategory category) async {
    final query = selectOnly(items)
      ..addColumns([items.code])
      ..where(items.code.like('${category.prefix}-%'));
    final codes = await query.map((row) => row.read(items.code)!).get();
    return nextItemCode(category, codes);
  }

  Future<Item?> findByCode(String code) =>
      (select(items)..where((t) => t.code.equals(code))).getSingleOrNull();

  /// Urut kode.
  Future<List<Item>> getAll() =>
      (select(items)..orderBy([(t) => OrderingTerm(expression: t.code)])).get();

  Stream<List<Item>> watchAll() => (select(
    items,
  )..orderBy([(t) => OrderingTerm(expression: t.code)])).watch();
}
