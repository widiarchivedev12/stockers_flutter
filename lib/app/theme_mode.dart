import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Pilihan tema, disimpan di luar database supaya restore tidak mengubahnya.
/// Ditimpa di tes.
class ThemeStore {
  const ThemeStore();

  Future<File> _file() async => File(
    p.join((await getApplicationDocumentsDirectory()).path, 'theme_mode.txt'),
  );

  Future<ThemeMode> read() async {
    final file = await _file();
    if (!await file.exists()) return ThemeMode.system;
    return ThemeMode.values.asNameMap()[await file.readAsString()] ??
        ThemeMode.system;
  }

  Future<void> write(ThemeMode mode) async =>
      (await _file()).writeAsString(mode.name);
}

final themeStoreProvider = Provider<ThemeStore>((ref) => const ThemeStore());

/// Dibaca sebelum aplikasi tampil agar tidak berkedip; diisi dari `main`.
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(initialThemeModeProvider);

  Future<void> select(ThemeMode mode) async {
    state = mode;
    await ref.read(themeStoreProvider).write(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

const _options = {
  ThemeMode.system: ('Sistem', Icons.brightness_auto_outlined),
  ThemeMode.light: ('Terang', Icons.light_mode_outlined),
  ThemeMode.dark: ('Gelap', Icons.dark_mode_outlined),
};

/// Tombol ikon di AppBar; ikonnya menunjukkan pilihan yang sedang dipakai.
class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Tema',
      icon: Icon(_options[mode]!.$2),
      initialValue: mode,
      onSelected: ref.read(themeModeProvider.notifier).select,
      itemBuilder: (context) => [
        for (final MapEntry(:key, value: (label, icon)) in _options.entries)
          PopupMenuItem(
            value: key,
            child: Row(spacing: 12, children: [Icon(icon), Text(label)]),
          ),
      ],
    );
  }
}
