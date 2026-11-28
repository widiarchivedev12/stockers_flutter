import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/app.dart';
import 'app/theme_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'id_ID';
  await initializeDateFormatting('id_ID');
  // Lisensi font tampil di halaman lisensi (Pengaturan > Tentang).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'PlusJakartaSans',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final themeMode = await const ThemeStore().read();
  runApp(
    ProviderScope(
      overrides: [initialThemeModeProvider.overrideWithValue(themeMode)],
      child: const StockersApp(),
    ),
  );
}
