import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

final periodsProvider = StreamProvider<List<Period>>(
  (ref) => ref.watch(databaseProvider).periodsDao.watchAll(),
);
