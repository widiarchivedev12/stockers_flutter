import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';
import '../features/backup/presentation/backup_providers.dart';

import 'router.dart';
import 'theme.dart';

class StockersApp extends ConsumerWidget {
  const StockersApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Database baru (setelah restore) berarti seluruh layar mulai dari awal.
    return _App(key: ObjectKey(ref.watch(databaseProvider)));
  }
}

class _App extends StatefulWidget {
  const _App({super.key});

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Stockers',
      scaffoldMessengerKey: rootMessengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
    );
  }
}
