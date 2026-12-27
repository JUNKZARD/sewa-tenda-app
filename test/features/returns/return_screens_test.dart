import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/theme/app_theme.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/features/returns/screens/return_list_screen.dart';
import 'package:event_rental_app/features/returns/services/return_service.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;
  late InventoryService inventoryService;
  late CustomerService customerService;
  late BookingService bookingService;
  late ReturnService returnService;
  late int bookingId;
  late int bookingItemId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_return_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, 'eventrent_test.db'),
    );
    await appDatabase.database;
    inventoryService = InventoryService(appDatabase);
    customerService = CustomerService(appDatabase);
    bookingService = BookingService(appDatabase);
    returnService = ReturnService(appDatabase);
    final item = await inventoryService.createRentalItem(
      name: 'Kursi Plastik',
      totalStock: 10,
      dailyRentPrice: 5000,
      replacementPrice: 35000,
    );
    final customer = await customerService.createCustomer(
      name: 'Nadia Putri',
      phone: '081234567890',
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final booking = await bookingService.createBooking(
      bookingCode: 'BKG-WIDGET-RET',
      customerId: customer.id!,
      startDate: today,
      endDate: today,
      items: [BookingItemInput(rentalItemId: item.id!, quantity: 3)],
    );
    await bookingService.markAsOngoing(booking.id!);
    final items = await bookingService.getBookingItems(booking.id!);
    bookingId = booking.id!;
    bookingItemId = items.single.id!;
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('form pengembalian memvalidasi jumlah dan menyimpan denda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(appDatabase)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ReturnListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BKG-WIDGET-RET'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('return-process-$bookingId')));
    await tester.pumpAndSettle();
    expect(find.text('Form Pengembalian'), findsOneWidget);

    await tester.enterText(
      find.byKey(ValueKey('return-damaged-$bookingItemId')),
      '2',
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('return-validation-error')),
      findsOneWidget,
    );
    expect(find.textContaining('harus 3 unit'), findsOneWidget);

    await tester.enterText(
      find.byKey(ValueKey('return-good-$bookingItemId')),
      '1',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('return-validation-error')), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('return-penalty-total')))
          .data,
      'Rp 70.000',
    );

    await tester.tap(find.byKey(const ValueKey('return-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Pengembalian'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('return-confirm-button')));
    await tester.pumpAndSettle();
    expect(find.text('Pengembalian Berhasil'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('return-result-close-button')));
    await tester.pumpAndSettle();

    expect(find.text('Perlu Dikembalikan'), findsWidgets);
    final booking = await bookingService.getBookingById(bookingId);
    expect(booking!.status, BookingStatus.returned);
    final record = await returnService.getReturnByBookingId(bookingId);
    expect(record!.damagePenaltyTotal, 70000);
    expect((await inventoryService.getRentalItemById(1))!.totalStock, 8);
  });
}
