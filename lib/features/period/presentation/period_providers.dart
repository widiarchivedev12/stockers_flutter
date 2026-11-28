import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/opening_stock_dao.dart';

final periodsProvider = StreamProvider<List<Period>>(
  (ref) => ref.watch(databaseProvider).periodsDao.watchAll(),
);

final openingStockProvider = StreamProvider.family<List<OpeningStock>, int>(
  (ref, periodId) =>
      ref.watch(databaseProvider).openingStockDao.watch(periodId),
);
