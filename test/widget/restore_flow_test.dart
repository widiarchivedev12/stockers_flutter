import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:stockers_flutter/app/app.dart';
import 'package:stockers_flutter/core/database/app_database.dart';
import 'package:stockers_flutter/core/database/database_provider.dart';
import 'package:stockers_flutter/features/backup/data/backup_service.dart';
import 'package:stockers_flutter/features/backup/presentation/backup_providers.dart';
import 'package:stockers_flutter/features/items/domain/item.dart';
import 'package:stockers_flutter/features/report/presentation/file_share.dart';

import 'test_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('backup dan restore dari Pengaturan', (tester) async {
    late Directory directory;
    late String live;
    late Uint8List backup;

    AppDatabase open() => AppDatabase(
      DatabaseConnection(
        NativeDatabase(File(live)),
        closeStreamsSynchronously: true,
      ),
    );

    Future<void> addItem(AppDatabase db, String name) => db.itemsDao.createItem(
      name: name,
      variety: ItemVariety.arabica,
      category: ItemCategory.greenBean,
      unit: ItemUnit.kg,
    );

    // Berkas sungguhan butuh event loop asli.
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('stockers_restore');
      live = p.join(directory.path, 'live.sqlite');
      final db = open();
      await addItem(db, 'Gayo');
      backup = Uint8List.fromList(await exportDatabase(db));
      await addItem(db, 'Toraja');
      await db.close();
    });

    late AppDatabase current;
    final shared = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            current = open();
            ref.onDispose(current.close);
            return current;
          }),
          backupLogProvider.overrideWithValue(MemoryBackupLog()),
          backupPickerProvider.overrideWithValue(() async => backup),
          databasePathProvider.overrideWithValue(() async => live),
          fileSharerProvider.overrideWithValue((fileName, bytes) async {
            expect(bytes, isNotEmpty);
            shared.add(fileName);
            return true;
          }),
        ],
        child: const StockersApp(),
      ),
    );

    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    final before = current;
    await tester.tap(find.byTooltip('Pengaturan'));
    await settle();

    expect(find.text('Belum pernah backup'), findsOneWidget);
    await tester.tap(find.text('Backup data'));
    await settle();
    await tester.tap(find.text('Bagikan'));
    await settle();
    expect(shared.single, startsWith('stockers-backup-'));
    expect(find.textContaining('Terakhir '), findsOneWidget);

    // Batal tidak mengubah apa pun.
    await tester.tap(find.text('Pulihkan dari backup'));
    await settle();
    await tester.tap(find.text('Batal'));
    await settle();
    expect(current, same(before));

    await tester.tap(find.text('Pulihkan dari backup'));
    await settle();
    await tester.tap(find.text('Timpa'));
    await settle();

    expect(find.text('Data berhasil dipulihkan.'), findsOneWidget);
    expect(current, isNot(same(before)));
    // Aplikasi mulai lagi dari Beranda.
    expect(find.text('Pengaturan'), findsNothing);
    await tester.runAsync(() async {
      final names = [for (final i in await current.itemsDao.getAll()) i.name];
      expect(names, ['Gayo']);
    });
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await settle();
    await tester.runAsync(() => directory.delete(recursive: true));
  });
}
