import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/entries/data/entries_dao.dart';
import '../../features/entries/domain/entry_type.dart';
import '../../features/items/data/items_dao.dart';
import '../../features/items/domain/item.dart';
import '../../features/period/data/opening_stock_dao.dart';
import '../../features/period/data/periods_dao.dart';
import '../../features/period/domain/period.dart';
import 'converters.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Items, Periods, StockEntries, ClosingSnapshots, EntryAudit],
  daos: [ItemsDao, EntriesDao, PeriodsDao, OpeningStockDao],
)
class AppDatabase extends _$AppDatabase {
  /// Tanpa [executor] memakai file database di HP; tes memberi DB in-memory.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'stockers'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
