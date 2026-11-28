// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'periods_dao.dart';

// ignore_for_file: type=lint
mixin _$PeriodsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PeriodsTable get periods => attachedDatabase.periods;
  $ItemsTable get items => attachedDatabase.items;
  $StockEntriesTable get stockEntries => attachedDatabase.stockEntries;
  $ClosingSnapshotsTable get closingSnapshots =>
      attachedDatabase.closingSnapshots;
  PeriodsDaoManager get managers => PeriodsDaoManager(this);
}

class PeriodsDaoManager {
  final _$PeriodsDaoMixin _db;
  PeriodsDaoManager(this._db);
  $$PeriodsTableTableManager get periods =>
      $$PeriodsTableTableManager(_db.attachedDatabase, _db.periods);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db.attachedDatabase, _db.items);
  $$StockEntriesTableTableManager get stockEntries =>
      $$StockEntriesTableTableManager(_db.attachedDatabase, _db.stockEntries);
  $$ClosingSnapshotsTableTableManager get closingSnapshots =>
      $$ClosingSnapshotsTableTableManager(
        _db.attachedDatabase,
        _db.closingSnapshots,
      );
}
