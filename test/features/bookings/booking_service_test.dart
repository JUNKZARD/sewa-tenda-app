import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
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
  late RentalItem kursi;
  late int customerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_booking_service_test_',
    );
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    final fixedNow = DateTime(2026, 3, 1, 8);
    inventoryService = InventoryService(appDatabase, clock: () => fixedNow);
    customerService = CustomerService(appDatabase, clock: () => fixedNow);
    bookingService = BookingService(appDatabase, clock: () => fixedNow);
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

  test(
    'acceptance dosen: 100 kursi 2 hari = 1.000.000 deposit 200.000',
    () async {
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-UAS-2H',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 11),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 100)],
      );

      expect(booking.status, BookingStatus.booked);
      expect(booking.durationDays, 2);
      expect(booking.rentalSubtotal, 1000000);
      expect(booking.discountPercent, 0);
      expect(booking.discountAmount, 0);
      expect(booking.rentalTotal, 1000000);
      expect(booking.depositAmount, 200000);
      expect(booking.startDate, '2026-03-10');
      expect(booking.endDate, '2026-03-11');

      final storedItem = await inventoryService.getRentalItemById(kursi.id!);
      expect(storedItem!.totalStock, 300);
    },
  );

  test(
    'acceptance dosen: 100 kursi 3 hari = 1.350.000 deposit 270.000',
    () async {
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-UAS-3H',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 12),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 100)],
      );

      expect(booking.durationDays, 3);
      expect(booking.rentalSubtotal, 1500000);
      expect(booking.discountPercent, 10);
      expect(booking.discountAmount, 150000);
      expect(booking.rentalTotal, 1350000);
      expect(booking.depositAmount, 270000);
    },
  );

  test(
    'acceptance dosen: stok 300, 250 disewa 10-11, minta 100 pada 11-12 ditolak',
    () async {
      await bookingService.createBooking(
        bookingCode: 'BKG-PERTAMA',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 11),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 250)],
      );

      final second = await bookingService.createBooking(
        bookingCode: 'BKG-KEDUA',
        customerId: customerId,
        startDate: DateTime(2026, 3, 11),
        endDate: DateTime(2026, 3, 12),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 100)],
      );

      expect(second.status, BookingStatus.rejected);
      expect(second.rejectionReason, contains('2026-03-11'));
      expect(second.rejectionReason, contains('tersedia 50'));
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 10),
        ),
        50,
      );
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 11),
        ),
        50,
      );
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 12),
        ),
        300,
      );

      final items = await bookingService.getBookingItems(second.id!);
      expect(items, hasLength(1));
      expect(items.single.quantity, 100);

      final stored = await inventoryService.getRentalItemById(kursi.id!);
      expect(stored!.totalStock, 300);
    },
  );

  test('BKG-06 validasi tanggal tidak valid dan masa lalu', () async {
    final db = await appDatabase.database;
    expect(
      () => bookingService.createBooking(
        bookingCode: 'BKG-BALIK',
        customerId: customerId,
        startDate: DateTime(2026, 3, 12),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      ),
      throwsA(isA<BookingValidationException>()),
    );
    expect(
      () => bookingService.createBooking(
        bookingCode: 'BKG-LALU',
        customerId: customerId,
        startDate: DateTime(2026, 2, 28),
        endDate: DateTime(2026, 3, 2),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      ),
      throwsA(isA<BookingValidationException>()),
    );
    expect(await db.query('bookings'), isEmpty);
  });

  test(
    'validasi kode kosong, pelanggan tidak ada, item kosong, qty nol',
    () async {
      expect(
        () => bookingService.createBooking(
          bookingCode: '  ',
          customerId: customerId,
          startDate: DateTime(2026, 3, 10),
          endDate: DateTime(2026, 3, 10),
          items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
        ),
        throwsA(isA<BookingValidationException>()),
      );
      expect(
        () => bookingService.createBooking(
          bookingCode: 'BKG-NOCUST',
          customerId: 9999,
          startDate: DateTime(2026, 3, 10),
          endDate: DateTime(2026, 3, 10),
          items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
        ),
        throwsA(isA<BookingValidationException>()),
      );
      expect(
        () => bookingService.createBooking(
          bookingCode: 'BKG-NOITEM',
          customerId: customerId,
          startDate: DateTime(2026, 3, 10),
          endDate: DateTime(2026, 3, 10),
          items: const [],
        ),
        throwsA(isA<BookingValidationException>()),
      );
      expect(
        () => bookingService.createBooking(
          bookingCode: 'BKG-ZERO',
          customerId: customerId,
          startDate: DateTime(2026, 3, 10),
          endDate: DateTime(2026, 3, 10),
          items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 0)],
        ),
        throwsA(isA<BookingValidationException>()),
      );
    },
  );

  test('kode booking duplikat ditolak', () async {
    await bookingService.createBooking(
      bookingCode: 'BKG-SAMA',
      customerId: customerId,
      startDate: DateTime(2026, 3, 10),
      endDate: DateTime(2026, 3, 10),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    expect(
      () => bookingService.createBooking(
        bookingCode: 'BKG-SAMA',
        customerId: customerId,
        startDate: DateTime(2026, 3, 11),
        endDate: DateTime(2026, 3, 11),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      ),
      throwsA(isA<BookingValidationException>()),
    );
  });

  test(
    'BKG-09 kekurangan pada satu tanggal di rentang menolak seluruh booking',
    () async {
      await bookingService.createBooking(
        bookingCode: 'BKG-PENUH',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 298)],
      );
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-TENGAH',
        customerId: customerId,
        startDate: DateTime(2026, 3, 9),
        endDate: DateTime(2026, 3, 12),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 5)],
      );
      expect(booking.status, BookingStatus.rejected);
      expect(booking.rejectionReason, contains('2026-03-10'));
      final range = await bookingService.getAvailabilityForRange(
        kursi.id!,
        DateTime(2026, 3, 9),
        DateTime(2026, 3, 12),
      );
      expect(range.keys, [
        '2026-03-09',
        '2026-03-10',
        '2026-03-11',
        '2026-03-12',
      ]);
      expect(range['2026-03-09'], 300);
      expect(range['2026-03-10'], 2);
      expect(range['2026-03-11'], 300);
      expect(range['2026-03-12'], 300);
    },
  );

  test(
    'BKG-10 multi-item: satu item kurang menolak seluruh booking tanpa reservasi parsial',
    () async {
      final tenda = await inventoryService.createRentalItem(
        name: 'Tenda',
        totalStock: 10,
        dailyRentPrice: 50000,
        replacementPrice: 500000,
      );
      await bookingService.createBooking(
        bookingCode: 'BKG-EXISTING',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: tenda.id!, quantity: 8)],
      );
      final rejected = await bookingService.createBooking(
        bookingCode: 'BKG-MULTI',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [
          BookingItemInput(rentalItemId: kursi.id!, quantity: 50),
          BookingItemInput(rentalItemId: tenda.id!, quantity: 5),
        ],
      );
      expect(rejected.status, BookingStatus.rejected);
      expect(rejected.rejectionReason, contains('Tenda'));
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 10),
        ),
        300,
      );
      expect(
        await bookingService.getAvailableStock(
          tenda.id!,
          DateTime(2026, 3, 10),
        ),
        2,
      );
    },
  );

  test('BKG-11 booking tidak tumpang tindih diterima', () async {
    final first = await bookingService.createBooking(
      bookingCode: 'BKG-A',
      customerId: customerId,
      startDate: DateTime(2026, 3, 10),
      endDate: DateTime(2026, 3, 11),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 10)],
    );
    final second = await bookingService.createBooking(
      bookingCode: 'BKG-B',
      customerId: customerId,
      startDate: DateTime(2026, 3, 12),
      endDate: DateTime(2026, 3, 13),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 10)],
    );
    expect(first.status, BookingStatus.booked);
    expect(second.status, BookingStatus.booked);
    final rangeA = await bookingService.getAvailabilityForRange(
      kursi.id!,
      DateTime(2026, 3, 10),
      DateTime(2026, 3, 11),
    );
    expect(rangeA.values, everyElement(290));
  });

  test('item duplikat dalam input digabung kuantitasnya', () async {
    final booking = await bookingService.createBooking(
      bookingCode: 'BKG-GABUNG',
      customerId: customerId,
      startDate: DateTime(2026, 3, 10),
      endDate: DateTime(2026, 3, 10),
      items: [
        BookingItemInput(rentalItemId: kursi.id!, quantity: 2),
        BookingItemInput(rentalItemId: kursi.id!, quantity: 3),
      ],
    );
    final items = await bookingService.getBookingItems(booking.id!);
    expect(items, hasLength(1));
    expect(items.single.quantity, 5);
    expect(booking.rentalSubtotal, 25000);
  });

  test(
    'BKG-12 cancel melepas reservasi dan BKG-13 cancel ongoing ditolak',
    () async {
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-CANCEL',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 50)],
      );
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 10),
        ),
        250,
      );
      final cancelled = await bookingService.cancelBooking(booking.id!);
      expect(cancelled.status, BookingStatus.cancelled);
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 10),
        ),
        300,
      );

      final ongoingBooking = await bookingService.createBooking(
        bookingCode: 'BKG-ONGOING',
        customerId: customerId,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 2),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 5)],
      );
      final ongoing = await bookingService.markAsOngoing(ongoingBooking.id!);
      expect(ongoing.status, BookingStatus.ongoing);
      expect(
        () => bookingService.cancelBooking(ongoingBooking.id!),
        throwsA(isA<BookingValidationException>()),
      );
    },
  );

  test(
    'BKG-14 transisi ganda dan markAsOngoing sebelum tanggal mulai ditolak',
    () async {
      final future = await bookingService.createBooking(
        bookingCode: 'BKG-FUTURE',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      );
      expect(
        () => bookingService.markAsOngoing(future.id!),
        throwsA(isA<BookingValidationException>()),
      );

      final today = await bookingService.createBooking(
        bookingCode: 'BKG-TODAY',
        customerId: customerId,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 2),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      );
      await bookingService.markAsOngoing(today.id!);
      expect(
        () => bookingService.markAsOngoing(today.id!),
        throwsA(isA<BookingValidationException>()),
      );
      await bookingService.cancelBooking(future.id!);
      expect(
        () => bookingService.cancelBooking(future.id!),
        throwsA(isA<BookingValidationException>()),
      );
    },
  );

  test('ongoing tetap menahan stok setelah tanggal akhir', () async {
    final booking = await bookingService.createBooking(
      bookingCode: 'BKG-LATE',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 2),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 10)],
    );
    await bookingService.markAsOngoing(booking.id!);
    expect(
      await bookingService.getAvailableStock(kursi.id!, DateTime(2026, 3, 20)),
      290,
    );
  });

  test(
    'BKG-15 perubahan harga inventaris tidak mengubah snapshot booking lama',
    () async {
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-SNAP',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 4)],
      );
      await inventoryService.updateRentalItem(
        id: kursi.id!,
        name: 'Kursi Plastik Baru',
        category: 'Kursi',
        dailyRentPrice: 7000,
        replacementPrice: 99000,
        description: null,
      );
      final items = await bookingService.getBookingItems(booking.id!);
      expect(items.single.itemNameSnapshot, 'Kursi Plastik');
      expect(items.single.dailyRentPriceSnapshot, 5000);
      expect(items.single.replacementPriceSnapshot, 35000);
      expect(items.single.lineSubtotal, 20000);
      final reloaded = await bookingService.getBookingById(booking.id!);
      expect(reloaded!.rentalTotal, 20000);
    },
  );

  test('BKG-16 barang arsip ditolak', () async {
    final archived = await inventoryService.createRentalItem(
      name: 'Meja Lama',
      totalStock: 5,
      dailyRentPrice: 10000,
      replacementPrice: 50000,
    );
    await inventoryService.archiveRentalItem(archived.id!);
    expect(
      () => bookingService.createBooking(
        bookingCode: 'BKG-ARCHIVED',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: archived.id!, quantity: 1)],
      ),
      throwsA(isA<BookingValidationException>()),
    );
  });

  test('getBookings terbaru dulu dan filter status/customer', () async {
    final first = await bookingService.createBooking(
      bookingCode: 'BKG-1',
      customerId: customerId,
      startDate: DateTime(2026, 3, 10),
      endDate: DateTime(2026, 3, 10),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    final second = await bookingService.createBooking(
      bookingCode: 'BKG-2',
      customerId: customerId,
      startDate: DateTime(2026, 3, 11),
      endDate: DateTime(2026, 3, 11),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
    );
    await bookingService.cancelBooking(first.id!);

    final all = await bookingService.getBookings();
    expect(all.map((b) => b.bookingCode), ['BKG-2', 'BKG-1']);
    final cancelled = await bookingService.getBookings(
      status: BookingStatus.cancelled,
    );
    expect(cancelled.map((b) => b.bookingCode), ['BKG-1']);
    final byCustomer = await bookingService.getBookings(customerId: customerId);
    expect(byCustomer, hasLength(2));
    expect(second.status, BookingStatus.booked);
  });

  test(
    'admin dapat menghapus permanen booking cancelled beserta itemnya',
    () async {
      final booking = await bookingService.createBooking(
        bookingCode: 'BKG-HAPUS',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 11),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 50)],
      );
      await bookingService.cancelBooking(booking.id!);
      await bookingService.deleteCancelledBooking(booking.id!);

      expect(await bookingService.getBookingById(booking.id!), isNull);
      expect(await bookingService.getBookingItems(booking.id!), isEmpty);
      final db = await appDatabase.database;
      expect(
        await db.query('bookings', where: 'id = ?', whereArgs: [booking.id]),
        isEmpty,
      );
      expect(
        await db.query(
          'booking_items',
          where: 'booking_id = ?',
          whereArgs: [booking.id],
        ),
        isEmpty,
      );
      expect(
        await bookingService.getAvailableStock(
          kursi.id!,
          DateTime(2026, 3, 10),
        ),
        300,
      );
    },
  );

  test(
    'hapus booking ditolak untuk status selain cancelled dan id tidak ada',
    () async {
      final booked = await bookingService.createBooking(
        bookingCode: 'BKG-HAPUS-BOOKED',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      );
      await expectLater(
        bookingService.deleteCancelledBooking(booked.id!),
        throwsA(isA<BookingValidationException>()),
      );
      expect(await bookingService.getBookingById(booked.id!), isNotNull);

      final ongoing = await bookingService.createBooking(
        bookingCode: 'BKG-HAPUS-ONGOING',
        customerId: customerId,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 1),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      );
      await bookingService.markAsOngoing(ongoing.id!);
      await expectLater(
        bookingService.deleteCancelledBooking(ongoing.id!),
        throwsA(isA<BookingValidationException>()),
      );

      final rejected = await bookingService.createBooking(
        bookingCode: 'BKG-HAPUS-REJECTED',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 999)],
      );
      expect(rejected.status, BookingStatus.rejected);
      await expectLater(
        bookingService.deleteCancelledBooking(rejected.id!),
        throwsA(isA<BookingValidationException>()),
      );

      await expectLater(
        bookingService.deleteCancelledBooking(999999),
        throwsA(isA<BookingValidationException>()),
      );

      final cancelled = await bookingService.createBooking(
        bookingCode: 'BKG-HAPUS-DUA-KALI',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 10),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 1)],
      );
      await bookingService.cancelBooking(cancelled.id!);
      await bookingService.deleteCancelledBooking(cancelled.id!);
      await expectLater(
        bookingService.deleteCancelledBooking(cancelled.id!),
        throwsA(isA<BookingValidationException>()),
      );
    },
  );

  test(
    'persistence booking setelah database ditutup dan dibuka kembali',
    () async {
      final created = await bookingService.createBooking(
        bookingCode: 'BKG-PERSIST',
        customerId: customerId,
        startDate: DateTime(2026, 3, 10),
        endDate: DateTime(2026, 3, 11),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 10)],
      );
      await appDatabase.close();

      final reopened = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
      addTearDown(() async {
        await reopened.close();
      });
      final service = BookingService(
        reopened,
        clock: () => DateTime(2026, 3, 1, 8),
      );
      final booking = await service.getBookingById(created.id!);
      expect(booking, isNotNull);
      expect(booking!.bookingCode, 'BKG-PERSIST');
      expect(booking.rentalTotal, 100000);
      expect(await service.getBookingItems(created.id!), hasLength(1));
      expect(
        await service.getAvailableStock(kursi.id!, DateTime(2026, 3, 10)),
        290,
      );
    },
  );
}
