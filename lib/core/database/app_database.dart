import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/entries/data/entries_dao.dart';
import '../../features/entries/domain/entry_type.dart';
import '../../features/items/data/items_dao.dart';
import '../../features/items/domain/item.dart';
import '../../features/period/data/periods_dao.dart';
import '../../features/period/domain/period.dart';
import 'converters.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Lokasi file database di HP; dipakai juga oleh restore.
Future<String> databaseFilePath() async {
  final directory = await getApplicationDocumentsDirectory();
  return p.join(directory.path, 'stockers.sqlite');
}

@DriftDatabase(
  tables: [Items, Periods, StockEntries, ClosingSnapshots, EntryAudit],
  daos: [ItemsDao, EntriesDao, PeriodsDao],
)
class AppDatabase extends _$AppDatabase {
  /// Tanpa [executor] memakai file database di HP; tes memberi DB in-memory.
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'stockers',
              native: const DriftNativeOptions(databasePath: databaseFilePath),
            ),
      );

  @override
  int get schemaVersion => 1;

  /// Melepas file database untuk restore. [close] tidak dipakai di sini: ia
  /// menunggu semua stream selesai, sedangkan stream milik layar yang tertutup
  /// dijeda Riverpod dan tidak pernah selesai.
  Future<void> closeFile() => executor.close();

  /// Mengosongkan semua tabel. Anak dihapus lebih dulu karena foreign key.
  Future<void> deleteAllData() => transaction(() async {
    for (final table in <TableInfo>[
      entryAudit,
      closingSnapshots,
      stockEntries,
      periods,
      items,
    ]) {
      await delete(table).go();
    }
  });

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
