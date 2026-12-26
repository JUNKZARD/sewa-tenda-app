import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/shared/models/customer.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _createdAt = '2026-02-01T08:30:00.000Z';
const String _updatedAt = '2026-02-01T08:30:00.000Z';

Map<String, Object?> _rentalItemMap({
  Object? name = 'Kursi Plastik',
  Object? totalStock = 300,
  Object? dailyRentPrice = 5000,
  Object? replacementPrice = 35000,
  Object? isActive = 1,
}) {
  return <String, Object?>{
    'id': null,
    'name': name,
    'category': 'Kursi',
    'total_stock': totalStock,
    'daily_rent_price': dailyRentPrice,
    'replacement_price': replacementPrice,
    'description': 'Kursi plastik putih',
    'is_active': isActive,
    'created_at': _createdAt,
    'updated_at': _updatedAt,
  };
}

Map<String, Object?> _customerMap({Object? name = 'Nadia Putri'}) {
  return <String, Object?>{
    'id': null,
    'name': name,
    'phone': '081234567890',
    'address': 'Denpasar',
    'notes': null,
    'is_active': 1,
    'created_at': _createdAt,
    'updated_at': _updatedAt,
  };
}

Map<String, Object?> _bookingMap({
  int customerId = 1,
  String bookingCode = 'BKG-20260210-001',
  String startDate = '2026-02-10',
  String endDate = '2026-02-12',
  Object? durationDays = 3,
  Object? discountPercent = 10,
  Object? status = 'booked',
  Object? startDateOverride,
  Object? endDateOverride,
}) {
  return <String, Object?>{
    'id': null,
    'booking_code': bookingCode,
    'customer_id': customerId,
    'start_date': startDateOverride ?? startDate,
    'end_date': endDateOverride ?? endDate,
    'duration_days': durationDays,
    'rental_subtotal': 1500000,
    'discount_percent': discountPercent,
    'discount_amount': 150000,
    'rental_total': 1350000,
    'deposit_amount': 270000,
    'status': status,
    'rejection_reason': null,
    'notes': null,
    'actual_return_date': null,
    'created_at': _createdAt,
    'updated_at': _updatedAt,
  };
}

Map<String, Object?> _bookingItemMap({
  int bookingId = 1,
  int rentalItemId = 1,
  Object? quantity = 100,
  Object? lineSubtotal = 1500000,
}) {
  return <String, Object?>{
    'id': null,
    'booking_id': bookingId,
    'rental_item_id': rentalItemId,
    'item_name_snapshot': 'Kursi Plastik',
    'daily_rent_price_snapshot': 5000,
    'replacement_price_snapshot': 35000,
    'quantity': quantity,
    'line_subtotal': lineSubtotal,
  };
}

Map<String, Object?> _returnRecordMap({
  int bookingId = 1,
  Object? damagePenaltyTotal = 105000,
}) {
  return <String, Object?>{
    'id': null,
    'booking_id': bookingId,
    'actual_return_date': '2026-02-12',
    'damage_penalty_total': damagePenaltyTotal,
    'notes': null,
    'created_at': _createdAt,
  };
}

Map<String, Object?> _returnItemMap({
  int returnRecordId = 1,
  int bookingItemId = 1,
  Object? goodQuantity = 97,
  Object? damagedQuantity = 2,
  Object? lostQuantity = 1,
  Object? penaltyAmount = 105000,
}) {
  return <String, Object?>{
    'id': null,
    'return_record_id': returnRecordId,
    'booking_item_id': bookingItemId,
    'good_quantity': goodQuantity,
    'damaged_quantity': damagedQuantity,
    'lost_quantity': lostQuantity,
    'replacement_price_snapshot': 35000,
    'penalty_amount': penaltyAmount,
  };
}

Map<String, Object?> _stockMovementMap({
  int rentalItemId = 1,
  Object? movementType = 'restock',
  Object? quantityDelta = 20,
  Object? referenceBookingId,
}) {
  return <String, Object?>{
    'id': null,
    'rental_item_id': rentalItemId,
    'movement_type': movementType,
    'quantity_delta': quantityDelta,
    'reference_booking_id': referenceBookingId,
    'notes': null,
    'created_at': _createdAt,
  };
}

Future<void> _expectDatabaseFailure(Future<Object?> future) {
  return expectLater(future, throwsA(isA<DatabaseException>()));
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late Database sqlite;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('eventrent_db_test_');
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    sqlite = await appDatabase.database;
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> seedCore() async {
    await sqlite.insert('rental_items', _rentalItemMap());
    await sqlite.insert('customers', _customerMap());
    await sqlite.insert('bookings', _bookingMap(status: 'ongoing'));
    await sqlite.insert('booking_items', _bookingItemMap());
  }

  group('AppDatabase initialization', () {
    test('opens with version, all tables, indexes, and foreign keys', () async {
      expect(await sqlite.getVersion(), AppDatabase.databaseVersion);

      final tables = await sqlite.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%'",
      );
      expect(
        tables.map((row) => row['name']).toSet(),
        containsAll(<String>{
          'rental_items',
          'customers',
          'bookings',
          'booking_items',
          'return_records',
          'return_items',
          'stock_movements',
        }),
      );

      final indexes = await sqlite.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND name NOT LIKE 'sqlite_%'",
      );
      expect(
        indexes.map((row) => row['name']).toSet(),
        containsAll(<String>{
          'idx_customers_phone',
          'idx_bookings_status',
          'idx_bookings_start_date',
          'idx_bookings_end_date',
          'idx_booking_items_rental_item_id',
          'idx_stock_movements_rental_item_id',
        }),
      );

      expect((await sqlite.rawQuery('PRAGMA foreign_keys')).single.values, [1]);
      expect(await sqlite.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect((await sqlite.rawQuery('PRAGMA integrity_check')).single.values, [
        'ok',
      ]);
    });
  });

  group('constraints', () {
    test('foreign key invalid ditolak', () async {
      await _expectDatabaseFailure(
        sqlite.insert('bookings', _bookingMap(customerId: 999)),
      );

      await sqlite.insert('customers', _customerMap());
      await sqlite.insert('bookings', _bookingMap());
      await _expectDatabaseFailure(
        sqlite.insert('booking_items', _bookingItemMap(rentalItemId: 999)),
      );
    });

    test('booking_code unik', () async {
      await sqlite.insert('customers', _customerMap());
      await sqlite.insert('bookings', _bookingMap(bookingCode: 'BKG-UNIQUE'));

      await _expectDatabaseFailure(
        sqlite.insert('bookings', _bookingMap(bookingCode: 'BKG-UNIQUE')),
      );
    });

    test('satu barang hanya satu baris per booking', () async {
      await seedCore();
      await _expectDatabaseFailure(
        sqlite.insert('booking_items', _bookingItemMap()),
      );
    });

    test(
      'satu return record per booking dan satu return item per booking item',
      () async {
        await seedCore();
        await sqlite.insert('return_records', _returnRecordMap());
        await _expectDatabaseFailure(
          sqlite.insert('return_records', _returnRecordMap()),
        );

        await sqlite.insert('return_items', _returnItemMap());
        await _expectDatabaseFailure(
          sqlite.insert('return_items', _returnItemMap()),
        );
      },
    );

    test('check constraint rental_items menolak nilai tidak valid', () async {
      await _expectDatabaseFailure(
        sqlite.insert('rental_items', _rentalItemMap(totalStock: -1)),
      );
      await _expectDatabaseFailure(
        sqlite.insert('rental_items', _rentalItemMap(dailyRentPrice: -1)),
      );
      await _expectDatabaseFailure(
        sqlite.insert('rental_items', _rentalItemMap(replacementPrice: -1)),
      );
      await _expectDatabaseFailure(
        sqlite.insert('rental_items', _rentalItemMap(name: '   ')),
      );
      await _expectDatabaseFailure(
        sqlite.insert('rental_items', _rentalItemMap(isActive: 2)),
      );
    });

    test('check constraint customers menolak nama kosong', () async {
      await _expectDatabaseFailure(
        sqlite.insert('customers', _customerMap(name: '')),
      );
    });

    test(
      'check constraint bookings menolak status, durasi, diskon, dan tanggal tidak valid',
      () async {
        await sqlite.insert('customers', _customerMap());

        await _expectDatabaseFailure(
          sqlite.insert('bookings', _bookingMap(status: 'invalid')),
        );
        await _expectDatabaseFailure(
          sqlite.insert('bookings', _bookingMap(durationDays: 0)),
        );
        await _expectDatabaseFailure(
          sqlite.insert('bookings', _bookingMap(discountPercent: 5)),
        );
        await _expectDatabaseFailure(
          sqlite.insert(
            'bookings',
            _bookingMap(
              bookingCode: 'BKG-BAD-DATE',
              startDateOverride: '10-02-2026',
            ),
          ),
        );
        await _expectDatabaseFailure(
          sqlite.insert(
            'bookings',
            _bookingMap(
              bookingCode: 'BKG-REVERSED',
              startDateOverride: '2026-02-12',
              endDateOverride: '2026-02-10',
            ),
          ),
        );
      },
    );

    test(
      'check constraint booking_items dan return_items menolak kuantitas negatif',
      () async {
        await seedCore();
        await _expectDatabaseFailure(
          sqlite.insert(
            'booking_items',
            _bookingItemMap(rentalItemId: 2, quantity: 0),
          ),
        );

        await sqlite.insert('return_records', _returnRecordMap());
        await _expectDatabaseFailure(
          sqlite.insert('return_items', _returnItemMap(goodQuantity: -1)),
        );
        await _expectDatabaseFailure(
          sqlite.insert('return_items', _returnItemMap(penaltyAmount: -1)),
        );
      },
    );

    test(
      'check constraint stock_movements menolak tipe dan delta tidak valid',
      () async {
        await sqlite.insert('rental_items', _rentalItemMap());

        await _expectDatabaseFailure(
          sqlite.insert(
            'stock_movements',
            _stockMovementMap(movementType: 'sale'),
          ),
        );
        await _expectDatabaseFailure(
          sqlite.insert('stock_movements', _stockMovementMap(quantityDelta: 0)),
        );
        await _expectDatabaseFailure(
          sqlite.insert(
            'stock_movements',
            _stockMovementMap(movementType: 'restock', quantityDelta: -5),
          ),
        );
        await _expectDatabaseFailure(
          sqlite.insert(
            'stock_movements',
            _stockMovementMap(movementType: 'damage', quantityDelta: 2),
          ),
        );
      },
    );
  });

  group('persistence and transactions', () {
    test('data tetap ada setelah close dan reopen', () async {
      await sqlite.insert('rental_items', _rentalItemMap());
      await sqlite.insert('customers', _customerMap());
      await sqlite.insert(
        'bookings',
        _bookingMap(bookingCode: 'BKG-PERSIST', status: 'ongoing'),
      );
      await sqlite.insert('booking_items', _bookingItemMap());
      await sqlite.insert('return_records', _returnRecordMap());
      await sqlite.insert('return_items', _returnItemMap());
      await sqlite.insert(
        'stock_movements',
        _stockMovementMap(
          movementType: 'damage',
          quantityDelta: -2,
          referenceBookingId: 1,
        ),
      );

      await appDatabase.close();
      expect(appDatabase.isOpen, isFalse);

      final reopened = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
      addTearDown(reopened.close);

      final reopenedSqlite = await reopened.database;
      expect(reopened.isOpen, isTrue);

      for (final table in <String>[
        'rental_items',
        'customers',
        'bookings',
        'booking_items',
        'return_records',
        'return_items',
        'stock_movements',
      ]) {
        final count = Sqflite.firstIntValue(
          await reopenedSqlite.rawQuery('SELECT COUNT(*) FROM $table'),
        );
        expect(count, 1, reason: 'Tabel $table harus mempertahankan data');
      }

      final rentalMap = (await reopenedSqlite.query(
        'rental_items',
        where: 'id = ?',
        whereArgs: [1],
      )).single;
      final rental = RentalItem.fromMap(rentalMap);
      expect(rental.name, 'Kursi Plastik');
      expect(rental.totalStock, 300);

      final customer = Customer.fromMap(
        (await reopenedSqlite.query(
          'customers',
          where: 'id = ?',
          whereArgs: [1],
        )).single,
      );
      expect(customer.name, 'Nadia Putri');

      expect(
        await reopenedSqlite.rawQuery('PRAGMA foreign_key_check'),
        isEmpty,
      );
    });

    test('transaksi rollback saat error dan commit saat sukses', () async {
      await expectLater(
        appDatabase.transaction((txn) async {
          await txn.insert('customers', _customerMap(name: 'Rollback'));
          throw Exception('gagal');
        }),
        throwsException,
      );
      expect(
        Sqflite.firstIntValue(
          await sqlite.rawQuery('SELECT COUNT(*) FROM customers'),
        ),
        0,
      );

      await appDatabase.transaction((txn) async {
        await txn.insert('customers', _customerMap(name: 'Commit 1'));
        await txn.insert('customers', _customerMap(name: 'Commit 2'));
      });

      final rows = await sqlite.query('customers');
      expect(rows, hasLength(2));
    });

    test('migration versi baru berjalan tanpa kehilangan data', () async {
      await sqlite.insert('rental_items', _rentalItemMap());
      await appDatabase.close();

      final upgraded = AppDatabase(
        factory: databaseFactoryFfi,
        path: dbPath,
        version: 2,
        migrations: const <int, List<String>>{
          2: <String>['ALTER TABLE rental_items ADD COLUMN legacy_note TEXT'],
        },
      );
      addTearDown(upgraded.close);

      final upgradedSqlite = await upgraded.database;
      expect(await upgradedSqlite.getVersion(), 2);

      final rows = await upgradedSqlite.query('rental_items');
      expect(rows, hasLength(1));
      expect(rows.single['name'], 'Kursi Plastik');
      expect(rows.single.containsKey('legacy_note'), isTrue);
      expect(rows.single['legacy_note'], isNull);
    });
  });

  test('databaseProvider menyediakan instance AppDatabase yang sama', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final first = container.read(databaseProvider);
    final second = container.read(databaseProvider);

    expect(identical(first, second), isTrue);
    expect(first, isA<AppDatabase>());
  });
}
