import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/dashboard/services/dashboard_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/features/returns/services/return_service.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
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
  late DashboardService dashboardService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_dashboard_test_',
    );
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: p.join(tempDir.path, 'eventrent_test.db'),
    );
    await appDatabase.database;
    final now = DateTime(2026, 3, 20, 9);
    inventoryService = InventoryService(appDatabase, clock: () => now);
    customerService = CustomerService(appDatabase, clock: () => now);
    bookingService = BookingService(appDatabase, clock: () => now);
    returnService = ReturnService(appDatabase, clock: () => now);
    dashboardService = DashboardService(appDatabase, clock: () => now);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('statistik dashboard dihitung dari SQLite nyata', () async {
    final item = await inventoryService.createRentalItem(
      name: 'Kursi Plastik',
      totalStock: 100,
      dailyRentPrice: 5000,
      replacementPrice: 35000,
    );
    final archived = await inventoryService.createRentalItem(
      name: 'Meja Lama',
      totalStock: 5,
      dailyRentPrice: 10000,
      replacementPrice: 50000,
    );
    await inventoryService.archiveRentalItem(archived.id!);
    final customer = await customerService.createCustomer(
      name: 'Nadia Putri',
      phone: '081234567890',
    );

    final returnedBooking = await bookingService.createBooking(
      bookingCode: 'BKG-DASH-RET',
      customerId: customer.id!,
      startDate: DateTime(2026, 3, 20),
      endDate: DateTime(2026, 3, 20),
      items: [BookingItemInput(rentalItemId: item.id!, quantity: 10)],
    );
    await bookingService.markAsOngoing(returnedBooking.id!);
    final bookingItems = await bookingService.getBookingItems(
      returnedBooking.id!,
    );
    await returnService.completeReturn(
      bookingId: returnedBooking.id!,
      actualReturnDate: DateTime(2026, 3, 20),
      items: [
        ReturnItemInput(
          bookingItemId: bookingItems.single.id!,
          goodQuantity: 9,
          damagedQuantity: 1,
          lostQuantity: 0,
        ),
      ],
    );

    final booked = await bookingService.createBooking(
      bookingCode: 'BKG-DASH-BOOKED',
      customerId: customer.id!,
      startDate: DateTime(2026, 3, 25),
      endDate: DateTime(2026, 3, 25),
      items: [BookingItemInput(rentalItemId: item.id!, quantity: 2)],
    );
    await bookingService.createBooking(
      bookingCode: 'BKG-DASH-ONGOING',
      customerId: customer.id!,
      startDate: DateTime(2026, 3, 20),
      endDate: DateTime(2026, 3, 20),
      items: [BookingItemInput(rentalItemId: item.id!, quantity: 3)],
    );
    final ongoingList = await bookingService.getBookings(
      status: BookingStatus.booked,
    );
    final ongoing = ongoingList.firstWhere(
      (b) => b.bookingCode == 'BKG-DASH-ONGOING',
    );
    await bookingService.markAsOngoing(ongoing.id!);

    final stats = await dashboardService.getStats();
    expect(stats.activeItemTypes, 1);
    // total_stock kini 99 (barang rusak 1) dan item arsip tidak dihitung.
    expect(stats.totalStockUnits, 99);
    expect(stats.activeCustomers, 1);
    expect(stats.bookedCount, 1);
    expect(stats.ongoingCount, 1);
    expect(stats.returnedCount, 1);
    // 10 kursi x 1 hari = 50.000 sewa + 1 rusak x 35.000 = 85.000.
    expect(stats.monthRevenue, 85000);

    final recent = await dashboardService.getRecentBookings();
    expect(recent, hasLength(3));
    expect(recent.first.bookingCode, 'BKG-DASH-ONGOING');
    expect(recent.first.status, BookingStatus.ongoing);
    expect(recent.first.customerName, 'Nadia Putri');
    expect(recent.any((b) => b.id == booked.id), isTrue);
  });
}
