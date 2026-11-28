import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/backup/presentation/settings_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/entries/presentation/entry_form_screen.dart';
import '../features/entries/presentation/entry_list_screen.dart';
import '../features/guide/presentation/guide_screen.dart';
import '../features/period/presentation/period_screen.dart';
import '../features/report/presentation/report_screen.dart';
import '../features/stock_card/presentation/stock_card_screen.dart';
import 'app_shell.dart';

abstract final class Routes {
  static const dashboard = '/';
  static const entries = '/mutasi';
  static const entryForm = '/input';
  static const report = '/laporan';
  static const period = '/periode';
  static const settings = '/pengaturan';
  static const guide = '/panduan';
  static String editEntry(int id) => '/mutasi/edit/$id';
  static String stockCard(String code, {int? periodId}) =>
      '/stock/$code${periodId == null ? '' : '?periode=$periodId'}';
}

GoRouter createRouter() {
  return GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        // Urutan harus sama dengan destinations di AppShell.
        branches: [
          _branch(Routes.dashboard, const DashboardScreen()),
          _branch(Routes.entries, const EntryListScreen()),
          _branch(Routes.entryForm, const EntryFormScreen()),
          _branch(Routes.report, const ReportScreen()),
          _branch(Routes.period, const PeriodScreen()),
        ],
      ),
      GoRoute(
        path: '/mutasi/edit/:id',
        builder: (context, state) =>
            EntryEditScreen(entryId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/stock/:kode',
        builder: (context, state) => StockCardScreen(
          code: state.pathParameters['kode']!,
          periodId: int.tryParse(state.uri.queryParameters['periode'] ?? ''),
        ),
      ),
      GoRoute(
        path: Routes.guide,
        builder: (context, state) => const GuideScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}

StatefulShellBranch _branch(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => screen)],
  );
}
