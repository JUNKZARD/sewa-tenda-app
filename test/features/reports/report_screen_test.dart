import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/theme/app_theme.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/features/reports/screens/report_screen.dart';
import 'package:event_rental_app/features/returns/services/return_service.dart';
import 'package:fl_chart/fl_chart.dart';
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
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_report_widget_test_',
    );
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

  Widget buildApp() {
    return ProviderScope(
      overrides: [databaseProvider.overrideWithValue(appDatabase)],
      child: MaterialApp(theme: AppTheme.light(), home: const ReportScreen()),
    );
  }

  testWidgets('laporan kosong menampilkan total nol dan empty state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pendapatan pada periode ini'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('report-total-revenue')))
          .data,
      'Rp 0',
    );
    expect(find.byKey(const ValueKey('report-rental-revenue')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('report-penalty-revenue')),
      findsOneWidget,
    );
  });

  testWidgets('laporan membaca SQLite nyata dan menampilkan grafik', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final inventory = InventoryService(appDatabase);
    final customers = CustomerService(appDatabase);
    final bookings = BookingService(appDatabase);
    final returns = ReturnService(appDatabase);
    final item = await inventory.createRentalItem(
      name: 'Tenda Garuda',
      totalStock: 10,
      dailyRentPrice: 50000,
      replacementPrice: 750000,
    );
    final customer = await customers.createCustomer(
      name: 'Nadia Putri',
      phone: '081234567890',
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final booking = await bookings.createBooking(
      bookingCode: 'BKG-WIDGET-REP',
      customerId: customer.id!,
      startDate: today,
      endDate: today,
      items: [BookingItemInput(rentalItemId: item.id!, quantity: 2)],
    );
    await bookings.markAsOngoing(booking.id!);
    final bookingItems = await bookings.getBookingItems(booking.id!);
    await returns.completeReturn(
      bookingId: booking.id!,
      actualReturnDate: today,
      items: [
        ReturnItemInput(
          bookingItemId: bookingItems.single.id!,
          goodQuantity: 1,
          damagedQuantity: 1,
          lostQuantity: 0,
        ),
      ],
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // 2 tenda x 50.000 x 1 hari = 100.000; denda 1 x 750.000 = 750.000.
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('report-total-revenue')))
          .data,
      'Rp 850.000',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('report-rental-revenue')))
          .data,
      'Rp 100.000',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('report-penalty-revenue')))
          .data,
      'Rp 750.000',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('report-returned-count')))
          .data,
      '1 booking',
    );
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Tenda Garuda'), findsWidgets);
    expect(find.text('2 unit'), findsOneWidget);
  });
}
