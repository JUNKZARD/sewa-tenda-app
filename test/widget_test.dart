import 'dart:io';

import 'package:event_rental_app/app.dart';
import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/router/app_router.dart';
import 'package:event_rental_app/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('eventrent_app_test_');
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, 'eventrent_test.db'),
    );
    await appDatabase.database;
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'aplikasi menampilkan dashboard, navigasi 5 tab, dan modul nyata',
    (tester) async {
      addTearDown(() => appRouter.go(AppRoutes.dashboard));
      tester.view.physicalSize = const Size(1200, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(appDatabase)],
          child: const EventRentApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang di Sewa Tenda App'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Inventaris'), findsWidgets);
      expect(find.text('Booking'), findsWidgets);
      expect(find.text('Pengembalian'), findsWidgets);
      expect(find.text('Laporan'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('dashboard-quick-bookings')));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada booking'), findsOneWidget);
      expect(find.text('Buat Booking'), findsWidgets);

      appRouter.go(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dashboard-quick-customers')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada pelanggan'), findsOneWidget);
    },
  );
}
