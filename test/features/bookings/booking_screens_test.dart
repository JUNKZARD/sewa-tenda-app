import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/theme/app_theme.dart';
import 'package:event_rental_app/features/bookings/screens/booking_form_screen.dart';
import 'package:event_rental_app/features/bookings/screens/booking_list_screen.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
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
  late RentalItem kursi;
  late int customerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_booking_widget_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, 'eventrent_test.db'),
    );
    await appDatabase.database;
    inventoryService = InventoryService(appDatabase);
    customerService = CustomerService(appDatabase);
    bookingService = BookingService(appDatabase);
    kursi = await inventoryService.createRentalItem(
      name: 'Kursi Plastik',
      category: 'Kursi',
      totalStock: 300,
      dailyRentPrice: 5000,
      replacementPrice: 35000,
    );
    final customer = await customerService.createCustomer(
      name: 'Nadia Putri',
      phone: '081234567890',
    );
    customerId = customer.id!;
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void useLargeSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget buildWith(Widget home) {
    return ProviderScope(
      overrides: [databaseProvider.overrideWithValue(appDatabase)],
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );
  }

  testWidgets('membuat booking, melihat detail, dan memulai sewa', (
    tester,
  ) async {
    useLargeSurface(tester);

    await tester.pumpWidget(buildWith(const BookingListScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada booking'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('booking-add-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Buat Booking'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('booking-customer-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nadia Putri').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('booking-item-add-${kursi.id}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tersedia minimal 300 unit'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('booking-item-inc-${kursi.id}')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('booking-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Booking'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-confirm-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Booking Berhasil'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-result-close-button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('BKG-'), findsWidgets);
    final bookings = await bookingService.getBookings();
    expect(bookings, hasLength(1));
    final created = bookings.single;
    expect(created.status, BookingStatus.booked);
    expect(created.rentalSubtotal, 10000);

    await tester.tap(find.byKey(ValueKey('booking-card-${created.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Detail Booking'), findsOneWidget);
    expect(find.text('Kursi Plastik'), findsOneWidget);
    expect(find.text('Rp 10.000'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('booking-start-button')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('booking-start-confirm-button')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Barang sedang disewa'), findsOneWidget);
    final updated = await bookingService.getBookingById(created.id!);
    expect(updated!.status, BookingStatus.ongoing);
  });

  testWidgets(
    'jumlah booking dapat diketik langsung dan booking cancelled dapat dihapus',
    (tester) async {
      useLargeSurface(tester);

      await tester.pumpWidget(buildWith(const BookingListScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('booking-add-fab')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('booking-customer-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nadia Putri').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ValueKey('booking-item-add-${kursi.id}')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(ValueKey('booking-item-qty-${kursi.id}')),
        '300',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Tersedia minimal 300 unit'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('booking-save-button')));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Booking'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('booking-confirm-save-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('booking-result-close-button')),
      );
      await tester.pumpAndSettle();

      final bookings = await bookingService.getBookings();
      expect(bookings, hasLength(1));
      final created = bookings.single;
      expect(created.rentalSubtotal, 1500000);
      final createdItems = await bookingService.getBookingItems(created.id!);
      expect(createdItems.single.quantity, 300);

      await tester.tap(find.byKey(ValueKey('booking-card-${created.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('booking-cancel-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('booking-cancel-confirm-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking-delete-button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('booking-delete-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('booking-delete-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada booking'), findsOneWidget);
      expect(await bookingService.getBookingById(created.id!), isNull);
      expect(await bookingService.getBookings(), isEmpty);
    },
  );

  testWidgets('tombol hapus pada kartu booking cancelled berfungsi', (
    tester,
  ) async {
    useLargeSurface(tester);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cancelled = await bookingService.createBooking(
      bookingCode: 'BKG-LIST-HAPUS',
      customerId: customerId,
      startDate: today,
      endDate: today,
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 2)],
    );
    await bookingService.cancelBooking(cancelled.id!);

    await tester.pumpWidget(buildWith(const BookingListScreen()));
    await tester.pumpAndSettle();
    final deleteButton = find.byKey(
      ValueKey('booking-delete-list-${cancelled.id}'),
    );
    expect(deleteButton, findsOneWidget);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('booking-delete-list-confirm-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada booking'), findsOneWidget);
    expect(await bookingService.getBookingById(cancelled.id!), isNull);
  });

  testWidgets('form menampilkan peringatan stok tidak cukup', (tester) async {
    useLargeSurface(tester);
    final kecil = await inventoryService.createRentalItem(
      name: 'Meja Kecil',
      totalStock: 3,
      dailyRentPrice: 10000,
      replacementPrice: 50000,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await bookingService.createBooking(
      bookingCode: 'BKG-PENUH-WIDGET',
      customerId: customerId,
      startDate: today,
      endDate: today,
      items: [BookingItemInput(rentalItemId: kecil.id!, quantity: 3)],
    );

    await tester.pumpWidget(buildWith(const BookingFormScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('booking-customer-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nadia Putri').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('booking-item-add-${kecil.id}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stok tidak cukup: tersedia 0'), findsOneWidget);
  });
}
