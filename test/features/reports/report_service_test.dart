import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/features/reports/models/report_models.dart';
import 'package:event_rental_app/features/reports/services/report_service.dart';
import 'package:event_rental_app/features/returns/services/return_service.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late InventoryService inventoryService;
  late CustomerService customerService;
  late BookingService bookingService;
  late ReturnService returnService;
  late ReportService reportService;
  late RentalItem kursi;
  late RentalItem tenda;
  late int customerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_report_service_test_',
    );
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    final bookingNow = DateTime(2026, 3, 1, 8);
    final returnNow = DateTime(2026, 3, 15, 8);
    inventoryService = InventoryService(appDatabase, clock: () => bookingNow);
    customerService = CustomerService(appDatabase, clock: () => bookingNow);
    bookingService = BookingService(appDatabase, clock: () => bookingNow);
    returnService = ReturnService(appDatabase, clock: () => returnNow);
    reportService = ReportService(appDatabase);
    kursi = await inventoryService.createRentalItem(
      name: 'Kursi Plastik',
      category: 'Kursi',
      totalStock: 300,
      dailyRentPrice: 5000,
      replacementPrice: 35000,
    );
    tenda = await inventoryService.createRentalItem(
      name: 'Tenda Garuda',
      category: 'Tenda',
      totalStock: 20,
      dailyRentPrice: 50000,
      replacementPrice: 750000,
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

  Future<void> createReturnedBooking({
    required String code,
    required DateTime actualReturnDate,
    required RentalItem item,
    required int quantity,
    required int endDayOffset,
    int damaged = 0,
    int lost = 0,
  }) async {
    final booking = await bookingService.createBooking(
      bookingCode: code,
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 1).add(Duration(days: endDayOffset - 1)),
      items: [BookingItemInput(rentalItemId: item.id!, quantity: quantity)],
    );
    await bookingService.markAsOngoing(booking.id!);
    final items = await bookingService.getBookingItems(booking.id!);
    await returnService.completeReturn(
      bookingId: booking.id!,
      actualReturnDate: actualReturnDate,
      items: [
        ReturnItemInput(
          bookingItemId: items.single.id!,
          goodQuantity: quantity - damaged - lost,
          damagedQuantity: damaged,
          lostQuantity: lost,
        ),
      ],
    );
  }

  Future<void> seedReportData() async {
    // Returned 2026-03-10: 100 kursi x 2 hari = 1.000.000 (deposit 200.000).
    await createReturnedBooking(
      code: 'BKG-RET-1',
      actualReturnDate: DateTime(2026, 3, 10),
      item: kursi,
      quantity: 100,
      endDayOffset: 2,
    );
    // Returned 2026-03-12: 10 tenda x 3 hari = 1.350.000, 1 tenda rusak.
    await createReturnedBooking(
      code: 'BKG-RET-2',
      actualReturnDate: DateTime(2026, 3, 12),
      item: tenda,
      quantity: 10,
      endDayOffset: 3,
      damaged: 1,
    );
    // Booked (tidak dihitung).
    await bookingService.createBooking(
      bookingCode: 'BKG-BOOKED',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 1),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    // Ongoing (tidak dihitung).
    final ongoing = await bookingService.createBooking(
      bookingCode: 'BKG-ONGOING',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 1),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    await bookingService.markAsOngoing(ongoing.id!);
    // Cancelled (tidak dihitung).
    final cancelled = await bookingService.createBooking(
      bookingCode: 'BKG-CANCELLED',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 1),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    await bookingService.cancelBooking(cancelled.id!);
    // Rejected (tidak dihitung).
    final rejected = await bookingService.createBooking(
      bookingCode: 'BKG-REJECTED',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 1),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 999)],
    );
    expect(rejected.status.value, 'rejected');
  }

  test(
    'REP-01..06 ringkasan hanya menghitung returned dan memisahkan denda/deposit',
    () async {
      await seedReportData();

      final summary = await reportService.getRevenueSummary(
        DateTime(2026, 3, 1),
        DateTime(2026, 3, 31),
      );
      expect(summary.rentalRevenue, 2350000);
      expect(summary.penaltyRevenue, 750000);
      expect(summary.totalRevenue, 3100000);
      expect(summary.returnedBookingCount, 2);

      // Deposit 100 kursi 2 hari = 200.000 tidak boleh masuk pendapatan.
      final firstDay = await reportService.getRevenueSummary(
        DateTime(2026, 3, 10),
        DateTime(2026, 3, 10),
      );
      expect(firstDay.rentalRevenue, 1000000);
      expect(firstDay.penaltyRevenue, 0);
      expect(firstDay.totalRevenue, 1000000);
      expect(firstDay.returnedBookingCount, 1);
    },
  );

  test('REP-07 filter tanggal awal dan akhir inklusif', () async {
    await seedReportData();
    final first = await reportService.getRevenueSummary(
      DateTime(2026, 3, 10),
      DateTime(2026, 3, 11),
    );
    expect(first.rentalRevenue, 1000000);
    expect(first.penaltyRevenue, 0);
    expect(first.returnedBookingCount, 1);

    final last = await reportService.getRevenueSummary(
      DateTime(2026, 3, 12),
      DateTime(2026, 3, 12),
    );
    expect(last.rentalRevenue, 1350000);
    expect(last.penaltyRevenue, 750000);
    expect(last.totalRevenue, 2100000);
    expect(last.returnedBookingCount, 1);

    final both = await reportService.getRevenueSummary(
      DateTime(2026, 3, 10),
      DateTime(2026, 3, 12),
    );
    expect(both.returnedBookingCount, 2);
    expect(both.totalRevenue, 3100000);

    final none = await reportService.getRevenueSummary(
      DateTime(2026, 3, 13),
      DateTime(2026, 3, 20),
    );
    expect(none.rentalRevenue, 0);
    expect(none.penaltyRevenue, 0);
    expect(none.totalRevenue, 0);
    expect(none.returnedBookingCount, 0);
  });

  test(
    'REP-08 periode kosong menghasilkan nol dan series/popular kosong',
    () async {
      await seedReportData();
      final start = DateTime(2026, 4, 1);
      final end = DateTime(2026, 4, 30);
      final summary = await reportService.getRevenueSummary(start, end);
      expect(summary.totalRevenue, 0);
      expect(
        await reportService.getRevenueSeries(start, end, ReportGroupBy.daily),
        isEmpty,
      );
      expect(await reportService.getMostRentedItems(start, end), isEmpty);
    },
  );

  test(
    'REP-05/06 series harian dan bulanan berisi sewa, denda, total',
    () async {
      await seedReportData();
      final daily = await reportService.getRevenueSeries(
        DateTime(2026, 3, 1),
        DateTime(2026, 3, 31),
        ReportGroupBy.daily,
      );
      expect(daily.map((point) => point.periodKey), [
        '2026-03-10',
        '2026-03-12',
      ]);
      expect(daily[0].rentalRevenue, 1000000);
      expect(daily[0].penaltyRevenue, 0);
      expect(daily[0].totalRevenue, 1000000);
      expect(daily[0].label, isNotEmpty);
      expect(daily[1].rentalRevenue, 1350000);
      expect(daily[1].penaltyRevenue, 750000);
      expect(daily[1].totalRevenue, 2100000);

      final monthly = await reportService.getRevenueSeries(
        DateTime(2026, 3, 1),
        DateTime(2026, 3, 31),
        ReportGroupBy.monthly,
      );
      expect(monthly, hasLength(1));
      expect(monthly.single.periodKey, '2026-03');
      expect(monthly.single.label, contains('2026'));
      expect(monthly.single.rentalRevenue, 2350000);
      expect(monthly.single.penaltyRevenue, 750000);
      expect(monthly.single.totalRevenue, 3100000);
    },
  );

  test('REP-09 barang terlaris berdasarkan total quantity returned', () async {
    await seedReportData();
    final items = await reportService.getMostRentedItems(
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 31),
    );
    expect(items, hasLength(2));
    expect(items[0].rentalItemId, kursi.id);
    expect(items[0].itemName, 'Kursi Plastik');
    expect(items[0].totalQuantity, 100);
    expect(items[1].rentalItemId, tenda.id);
    expect(items[1].itemName, 'Tenda Garuda');
    expect(items[1].totalQuantity, 10);

    final limited = await reportService.getMostRentedItems(
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 31),
      limit: 1,
    );
    expect(limited, hasLength(1));
    expect(limited.single.rentalItemId, kursi.id);
  });

  test('validasi rentang laporan terbalik', () async {
    expect(
      () => reportService.getRevenueSummary(
        DateTime(2026, 3, 10),
        DateTime(2026, 3, 1),
      ),
      throwsA(isA<ReportValidationException>()),
    );
    expect(
      () => reportService.getRevenueSeries(
        DateTime(2026, 3, 10),
        DateTime(2026, 3, 1),
        ReportGroupBy.daily,
      ),
      throwsA(isA<ReportValidationException>()),
    );
    expect(
      () => reportService.getMostRentedItems(
        DateTime(2026, 3, 10),
        DateTime(2026, 3, 1),
      ),
      throwsA(isA<ReportValidationException>()),
    );
  });

  test('REP-10 query laporan tidak mengubah data', () async {
    await seedReportData();
    final db = await appDatabase.database;
    Future<Map<String, Object?>> snapshot() async {
      final bookings = await db.query('bookings', orderBy: 'id ASC');
      final records = await db.query('return_records', orderBy: 'id ASC');
      final items = await db.query('rental_items', orderBy: 'id ASC');
      final movements = await db.query('stock_movements', orderBy: 'id ASC');
      return {
        'bookings': bookings,
        'records': records,
        'items': items,
        'movements': movements,
      };
    }

    final before = await snapshot();
    await reportService.getRevenueSummary(
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 31),
    );
    await reportService.getRevenueSeries(
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 31),
      ReportGroupBy.daily,
    );
    await reportService.getMostRentedItems(
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 31),
    );
    final after = await snapshot();
    expect(after.toString(), before.toString());
  });
}
