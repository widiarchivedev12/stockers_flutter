import 'package:drift/drift.dart';

import '../../features/entries/domain/entry_type.dart';
import '../../features/items/domain/item.dart';
import '../../features/period/domain/period.dart';
import 'converters.dart';

enum AuditAction { create, update, delete }

class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().unique()();
  TextColumn get name => text().withLength(min: 1)();
  TextColumn get variety => textEnum<ItemVariety>()();
  TextColumn get category => textEnum<ItemCategory>()();
  TextColumn get unit => textEnum<ItemUnit>()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// Menjamin hanya satu periode open, sekalipun domain terlewat.
@TableIndex.sql(
  "CREATE UNIQUE INDEX periods_single_open ON periods (status) "
  "WHERE status = 'open'",
)
class Periods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get label => text().unique()();
  TextColumn get startDate => text().map(const DateOnlyConverter())();
  TextColumn get closedDate =>
      text().map(const DateOnlyConverter()).nullable()();
  TextColumn get status => textEnum<PeriodStatus>()();
  TextColumn get closedBy => text().nullable()();
}

@TableIndex(
  name: 'stock_entries_item_period_date',
  columns: {#itemId, #periodId, #date, #id},
)
@DataClassName('StockEntry')
class StockEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(Items, #id)();
  IntColumn get periodId => integer().references(Periods, #id)();
  TextColumn get date => text().map(const DateOnlyConverter())();
  TextColumn get type => textEnum<EntryType>()();
  IntColumn get qtyIn => integer().withDefault(const Constant(0))();
  IntColumn get qtyOut => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    // Tepat satu dari qty_in / qty_out yang positif.
    'CHECK ((qty_in > 0 AND qty_out = 0) OR (qty_in = 0 AND qty_out > 0))',
  ];
}

class ClosingSnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get periodId => integer().references(Periods, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  IntColumn get closingQty => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {periodId, itemId},
  ];
}

class EntryAudit extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Sengaja tanpa foreign key: jejak tetap ada setelah entrinya dihapus.
  IntColumn get entryId => integer()();
  TextColumn get action => textEnum<AuditAction>()();
  TextColumn get beforeJson => text().nullable()();
  TextColumn get afterJson => text().nullable()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();
}
