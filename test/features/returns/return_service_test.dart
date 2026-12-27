import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/features/bookings/services/booking_service.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/features/returns/services/return_service.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';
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
  late RentalItem kursi;
  late int customerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_return_service_test_',
    );
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    final bookingNow = DateTime(2026, 3, 1, 8);
    final returnNow = DateTime(2026, 3, 5, 8);
    inventoryService = InventoryService(appDatabase, clock: () => bookingNow);
    customerService = CustomerService(appDatabase, clock: () => bookingNow);
    bookingService = BookingService(appDatabase, clock: () => bookingNow);
    returnService = ReturnService(appDatabase, clock: () => returnNow);
    kursi = await inventoryService.createRentalItem(
      name: 'Kursi Plastik',
      category: 'Kursi',
      totalStock: 10,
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

  Future<({int bookingId, int bookingItemId})> createOngoingBooking({
    int quantity = 3,
    DateTime? startDate,
    DateTime? endDate,
    String code = 'BKG-RET',
  }) async {
    final booking = await bookingService.createBooking(
      bookingCode: code,
      customerId: customerId,
      startDate: startDate ?? DateTime(2026, 3, 1),
      endDate: endDate ?? DateTime(2026, 3, 2),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: quantity)],
    );
    await bookingService.markAsOngoing(booking.id!);
    final items = await bookingService.getBookingItems(booking.id!);
    return (bookingId: booking.id!, bookingItemId: items.single.id!);
  }

  test('RET-01 semua barang kembali baik: denda 0, stok tetap', () async {
    final booking = await createOngoingBooking(quantity: 3);
    final record = await returnService.completeReturn(
      bookingId: booking.bookingId,
      actualReturnDate: DateTime(2026, 3, 3),
      items: [
        ReturnItemInput(
          bookingItemId: booking.bookingItemId,
          goodQuantity: 3,
          damagedQuantity: 0,
          lostQuantity: 0,
        ),
      ],
    );

    expect(record.damagePenaltyTotal, 0);
    expect(record.actualReturnDate, '2026-03-03');
    final bookingAfter = await bookingService.getBookingById(booking.bookingId);
    expect(bookingAfter!.status, BookingStatus.returned);
    expect(bookingAfter.actualReturnDate, '2026-03-03');
    final item = await inventoryService.getRentalItemById(kursi.id!);
    expect(item!.totalStock, 10);
    final movements = await inventoryService.getStockMovements(kursi.id!);
    expect(
      movements.where(
        (m) =>
            m.movementType == StockMovementType.damage ||
            m.movementType == StockMovementType.loss,
      ),
      isEmpty,
    );
    expect(await returnService.getReturnableBookings(), isEmpty);
  });

  test(
    'RET-02 dan RET-11 2 rusak + 1 hilang: denda 105.000, stok -3, movement negatif',
    () async {
      final booking = await createOngoingBooking(quantity: 3);
      final record = await returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 0,
            damagedQuantity: 2,
            lostQuantity: 1,
          ),
        ],
      );

      expect(record.damagePenaltyTotal, 105000);
      final item = await inventoryService.getRentalItemById(kursi.id!);
      expect(item!.totalStock, 7);

      final returnItems = await returnService.getReturnItems(record.id!);
      expect(returnItems, hasLength(1));
      expect(returnItems.single.replacementPriceSnapshot, 35000);
      expect(returnItems.single.penaltyAmount, 105000);
      expect(returnItems.single.goodQuantity, 0);
      expect(returnItems.single.damagedQuantity, 2);
      expect(returnItems.single.lostQuantity, 1);

      final movements = await inventoryService.getStockMovements(kursi.id!);
      final damage = movements.where(
        (m) => m.movementType == StockMovementType.damage,
      );
      final loss = movements.where(
        (m) => m.movementType == StockMovementType.loss,
      );
      expect(damage, hasLength(1));
      expect(damage.single.quantityDelta, -2);
      expect(damage.single.referenceBookingId, booking.bookingId);
      expect(loss, hasLength(1));
      expect(loss.single.quantityDelta, -1);
      expect(loss.single.referenceBookingId, booking.bookingId);
    },
  );

  test(
    'RET-03 jumlah baik+rusak+hilang kurang dari quantity ditolak',
    () async {
      final booking = await createOngoingBooking(quantity: 3);
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 3, 3),
          items: [
            ReturnItemInput(
              bookingItemId: booking.bookingItemId,
              goodQuantity: 1,
              damagedQuantity: 0,
              lostQuantity: 0,
            ),
          ],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
      expect(
        await returnService.getReturnByBookingId(booking.bookingId),
        isNull,
      );
      final bookingAfter = await bookingService.getBookingById(
        booking.bookingId,
      );
      expect(bookingAfter!.status, BookingStatus.ongoing);
      expect(
        (await inventoryService.getRentalItemById(kursi.id!))!.totalStock,
        10,
      );
    },
  );

  test('RET-04 jumlah baik+rusak+hilang lebih dari quantity ditolak', () async {
    final booking = await createOngoingBooking(quantity: 3);
    await expectLater(
      returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 3,
            damagedQuantity: 1,
            lostQuantity: 0,
          ),
        ],
      ),
      throwsA(isA<ReturnValidationException>()),
    );
    expect(await returnService.getReturnByBookingId(booking.bookingId), isNull);
  });

  test('RET-05 quantity negatif ditolak', () async {
    final booking = await createOngoingBooking(quantity: 3);
    await expectLater(
      returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 4,
            damagedQuantity: -1,
            lostQuantity: 0,
          ),
        ],
      ),
      throwsA(isA<ReturnValidationException>()),
    );
  });

  test('RET-06 return booking booked ditolak', () async {
    final booking = await bookingService.createBooking(
      bookingCode: 'BKG-BOOKED',
      customerId: customerId,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 2),
      items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 3)],
    );
    final items = await bookingService.getBookingItems(booking.id!);
    await expectLater(
      returnService.completeReturn(
        bookingId: booking.id!,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: items.single.id!,
            goodQuantity: 3,
            damagedQuantity: 0,
            lostQuantity: 0,
          ),
        ],
      ),
      throwsA(isA<ReturnValidationException>()),
    );
  });

  test('RET-07 return booking ongoing valid berhasil', () async {
    final booking = await createOngoingBooking(quantity: 3);
    expect(await returnService.getReturnableBookings(), hasLength(1));
    final record = await returnService.completeReturn(
      bookingId: booking.bookingId,
      actualReturnDate: DateTime(2026, 3, 3),
      items: [
        ReturnItemInput(
          bookingItemId: booking.bookingItemId,
          goodQuantity: 2,
          damagedQuantity: 0,
          lostQuantity: 1,
        ),
      ],
      notes: '  satu hilang  ',
    );
    expect(record.damagePenaltyTotal, 35000);
    expect(record.notes, 'satu hilang');
    expect(await returnService.getReturnableBookings(), isEmpty);
  });

  test(
    'RET-08 return kedua ditolak dan stok tidak berkurang dua kali',
    () async {
      final booking = await createOngoingBooking(quantity: 3);
      await returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 2,
            damagedQuantity: 1,
            lostQuantity: 0,
          ),
        ],
      );
      expect(
        (await inventoryService.getRentalItemById(kursi.id!))!.totalStock,
        9,
      );
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 3, 3),
          items: [
            ReturnItemInput(
              bookingItemId: booking.bookingItemId,
              goodQuantity: 2,
              damagedQuantity: 1,
              lostQuantity: 0,
            ),
          ],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
      expect(
        (await inventoryService.getRentalItemById(kursi.id!))!.totalStock,
        9,
      );
    },
  );

  test(
    'RET-09 perubahan harga ganti setelah booking tidak mengubah denda',
    () async {
      final booking = await createOngoingBooking(quantity: 3);
      await inventoryService.updateRentalItem(
        id: kursi.id!,
        name: kursi.name,
        category: kursi.category,
        dailyRentPrice: kursi.dailyRentPrice,
        replacementPrice: 99000,
        description: kursi.description,
      );
      final record = await returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 2,
            damagedQuantity: 1,
            lostQuantity: 0,
          ),
        ],
      );
      expect(record.damagePenaltyTotal, 35000);
    },
  );

  test('RET-10 kegagalan update stok me-rollback seluruh transaksi', () async {
    final booking = await createOngoingBooking(quantity: 5);
    final db = await appDatabase.database;
    await db.update(
      'rental_items',
      {'total_stock': 1},
      where: 'id = ?',
      whereArgs: [kursi.id],
    );
    final movementsBefore = await db.query(
      'stock_movements',
      where: 'rental_item_id = ?',
      whereArgs: [kursi.id],
    );
    await expectLater(
      returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 2,
            damagedQuantity: 3,
            lostQuantity: 0,
          ),
        ],
      ),
      throwsA(isA<ReturnValidationException>()),
    );
    expect(await db.query('return_records'), isEmpty);
    expect(await db.query('return_items'), isEmpty);
    final movementsAfter = await db.query(
      'stock_movements',
      where: 'rental_item_id = ?',
      whereArgs: [kursi.id],
    );
    expect(movementsAfter.length, movementsBefore.length);
    final bookingAfter = await bookingService.getBookingById(booking.bookingId);
    expect(bookingAfter!.status, BookingStatus.ongoing);
    expect(
      (await inventoryService.getRentalItemById(kursi.id!))!.totalStock,
      1,
    );
  });

  test(
    'validasi item hilang, asing, duplikat, dan tanggal sebelum mulai',
    () async {
      final booking = await createOngoingBooking(quantity: 2);
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 3, 3),
          items: const [],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 3, 3),
          items: [
            ReturnItemInput(
              bookingItemId: 99999,
              goodQuantity: 2,
              damagedQuantity: 0,
              lostQuantity: 0,
            ),
          ],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 3, 3),
          items: [
            ReturnItemInput(
              bookingItemId: booking.bookingItemId,
              goodQuantity: 2,
              damagedQuantity: 0,
              lostQuantity: 0,
            ),
            ReturnItemInput(
              bookingItemId: booking.bookingItemId,
              goodQuantity: 2,
              damagedQuantity: 0,
              lostQuantity: 0,
            ),
          ],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
      await expectLater(
        returnService.completeReturn(
          bookingId: booking.bookingId,
          actualReturnDate: DateTime(2026, 2, 28),
          items: [
            ReturnItemInput(
              bookingItemId: booking.bookingItemId,
              goodQuantity: 2,
              damagedQuantity: 0,
              lostQuantity: 0,
            ),
          ],
        ),
        throwsA(isA<ReturnValidationException>()),
      );
    },
  );

  test(
    'peringatan konflik stok booking mendatang setelah stok berkurang',
    () async {
      final futureBooking = await bookingService.createBooking(
        bookingCode: 'BKG-MENDATANG',
        customerId: customerId,
        startDate: DateTime(2026, 3, 8),
        endDate: DateTime(2026, 3, 9),
        items: [BookingItemInput(rentalItemId: kursi.id!, quantity: 8)],
      );
      expect(futureBooking.status, BookingStatus.booked);
      final booking = await createOngoingBooking(quantity: 3);

      await returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 0,
            damagedQuantity: 3,
            lostQuantity: 0,
          ),
        ],
      );
      expect(
        (await inventoryService.getRentalItemById(kursi.id!))!.totalStock,
        7,
      );
      final warnings = await returnService.getStockConflictWarnings(
        booking.bookingId,
      );
      expect(warnings, hasLength(1));
      expect(warnings.single, contains('Kursi Plastik'));
      expect(warnings.single, contains('8'));
    },
  );

  test(
    'persistence return setelah database ditutup dan dibuka kembali',
    () async {
      final booking = await createOngoingBooking(quantity: 3);
      final record = await returnService.completeReturn(
        bookingId: booking.bookingId,
        actualReturnDate: DateTime(2026, 3, 3),
        items: [
          ReturnItemInput(
            bookingItemId: booking.bookingItemId,
            goodQuantity: 1,
            damagedQuantity: 1,
            lostQuantity: 1,
          ),
        ],
      );
      await appDatabase.close();

      final reopened = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
      addTearDown(() async {
        await reopened.close();
      });
      final service = ReturnService(reopened);
      final stored = await service.getReturnByBookingId(booking.bookingId);
      expect(stored, isNotNull);
      expect(stored!.id, record.id);
      expect(stored.damagePenaltyTotal, 70000);
      expect(await service.getReturnItems(stored.id!), hasLength(1));
    },
  );
}
