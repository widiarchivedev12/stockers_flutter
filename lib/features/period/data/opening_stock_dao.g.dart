// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opening_stock_dao.dart';

// ignore_for_file: type=lint
mixin _$OpeningStockDaoMixin on DatabaseAccessor<AppDatabase> {
  $PeriodsTable get periods => attachedDatabase.periods;
  $ItemsTable get items => attachedDatabase.items;
  $StockEntriesTable get stockEntries => attachedDatabase.stockEntries;
  $EntryAuditTable get entryAudit => attachedDatabase.entryAudit;
  OpeningStockDaoManager get managers => OpeningStockDaoManager(this);
}

class OpeningStockDaoManager {
  final _$OpeningStockDaoMixin _db;
  OpeningStockDaoManager(this._db);
  $$PeriodsTableTableManager get periods =>
      $$PeriodsTableTableManager(_db.attachedDatabase, _db.periods);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db.attachedDatabase, _db.items);
  $$StockEntriesTableTableManager get stockEntries =>
      $$StockEntriesTableTableManager(_db.attachedDatabase, _db.stockEntries);
  $$EntryAuditTableTableManager get entryAudit =>
      $$EntryAuditTableTableManager(_db.attachedDatabase, _db.entryAudit);
}
