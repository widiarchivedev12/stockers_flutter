import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/entries_dao.dart';
import '../domain/entry_filter.dart';

final itemsProvider = StreamProvider<List<Item>>(
  (ref) => ref.watch(databaseProvider).itemsDao.watchAll(),
);

final balancesProvider = StreamProvider.family<Map<int, int>, int>(
  (ref, periodId) =>
      ref.watch(databaseProvider).entriesDao.watchBalances(periodId),
);

final entryListProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, EntryFilter>(
      (ref, filter) => ref.watch(databaseProvider).entriesDao.watchList(filter),
    );

final entryProvider = FutureProvider.autoDispose.family<EntryDetail?, int>(
  (ref, id) => ref.watch(databaseProvider).entriesDao.find(id),
);
