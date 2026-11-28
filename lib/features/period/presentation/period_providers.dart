import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/periods_dao.dart';

final periodsProvider = StreamProvider<List<Period>>(
  (ref) => ref.watch(databaseProvider).periodsDao.watchAll(),
);

final summariesProvider = StreamProvider.autoDispose
    .family<List<ItemSummary>, int>(
      (ref, periodId) =>
          ref.watch(databaseProvider).periodsDao.watchSummaries(periodId),
    );
