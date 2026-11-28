import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Tes menimpanya dengan database in-memory.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
