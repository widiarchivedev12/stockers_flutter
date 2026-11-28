// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entries_dao.dart';

// ignore_for_file: type=lint
mixin _$EntriesDaoMixin on DatabaseAccessor<AppDatabase> {
  $ItemsTable get items => attachedDatabase.items;
  $PeriodsTable get periods => attachedDatabase.periods;
  $StockEntriesTable get stockEntries => attachedDatabase.stockEntries;
  $EntryAuditTable get entryAudit => attachedDatabase.entryAudit;
  EntriesDaoManager get managers => EntriesDaoManager(this);
}

class EntriesDaoManager {
  final _$EntriesDaoMixin _db;
  EntriesDaoManager(this._db);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db.attachedDatabase, _db.items);
  $$PeriodsTableTableManager get periods =>
      $$PeriodsTableTableManager(_db.attachedDatabase, _db.periods);
  $$StockEntriesTableTableManager get stockEntries =>
      $$StockEntriesTableTableManager(_db.attachedDatabase, _db.stockEntries);
  $$EntryAuditTableTableManager get entryAudit =>
      $$EntryAuditTableTableManager(_db.attachedDatabase, _db.entryAudit);
}
