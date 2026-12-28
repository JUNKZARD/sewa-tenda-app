import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/features/customers/providers/customer_providers.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late CustomerService service;
  late DateTime currentTime;

  DateTime clock() {
    final value = currentTime;
    currentTime = currentTime.add(const Duration(minutes: 1));
    return value;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_customer_service_test_',
    );
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    currentTime = DateTime.utc(2026, 4, 1, 9);
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    service = CustomerService(appDatabase, clock: clock);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Map<String, Object?> bookingMap(int customerId) {
    return <String, Object?>{
      'booking_code': 'BKG-20260410-001',
      'customer_id': customerId,
      'start_date': '2026-04-10',
      'end_date': '2026-04-12',
      'duration_days': 3,
      'rental_subtotal': 1500000,
      'discount_percent': 10,
      'discount_amount': 150000,
      'rental_total': 1350000,
      'deposit_amount': 270000,
      'status': 'booked',
      'rejection_reason': null,
      'notes': null,
      'actual_return_date': null,
      'created_at': currentTime.toIso8601String(),
      'updated_at': currentTime.toIso8601String(),
    };
  }

  group('CustomerService CRUD', () {
    test(
      'createCustomer menyimpan pelanggan dengan data ternormalisasi',
      () async {
        final customer = await service.createCustomer(
          name: '  Nadia Putri  ',
          phone: ' 081234567890 ',
          address: ' Denpasar ',
          notes: ' Pelanggan tetap ',
        );

        expect(customer.id, isNotNull);
        expect(customer.name, 'Nadia Putri');
        expect(customer.phone, '081234567890');
        expect(customer.address, 'Denpasar');
        expect(customer.notes, 'Pelanggan tetap');
        expect(customer.isActive, isTrue);
        expect(DateTime.tryParse(customer.createdAt), isNotNull);
        expect(DateTime.tryParse(customer.updatedAt), isNotNull);

        final db = await appDatabase.database;
        expect(await db.query('customers'), hasLength(1));
      },
    );

    test(
      'createCustomer menyimpan field opsional kosong sebagai null',
      () async {
        final customer = await service.createCustomer(
          name: 'Budi',
          phone: '081111111111',
          address: '   ',
          notes: '',
        );

        expect(customer.address, isNull);
        expect(customer.notes, isNull);
      },
    );

    test('get, update, dan archive mempertahankan data pelanggan', () async {
      final created = await service.createCustomer(
        name: 'Nadia Putri',
        phone: '081234567890',
        address: 'Denpasar',
        notes: 'Pelanggan tetap',
      );

      final allCustomers = await service.getCustomers();
      expect(allCustomers.map((customer) => customer.id), contains(created.id));

      final found = await service.getCustomerById(created.id!);
      expect(found, isNotNull);
      expect(found!.name, 'Nadia Putri');

      final updated = await service.updateCustomer(
        id: created.id!,
        name: '  Nadia Putri Baru  ',
        phone: ' 081299999999 ',
        address: ' Kuta ',
        notes: ' Alamat baru ',
      );

      expect(updated.id, created.id);
      expect(updated.name, 'Nadia Putri Baru');
      expect(updated.phone, '081299999999');
      expect(updated.address, 'Kuta');
      expect(updated.notes, 'Alamat baru');
      expect(updated.isActive, isTrue);
      expect(updated.createdAt, created.createdAt);
      expect(
        DateTime.parse(
          updated.updatedAt,
        ).isAfter(DateTime.parse(created.updatedAt)),
        isTrue,
      );

      final archived = await service.archiveCustomer(created.id!);
      expect(archived.isActive, isFalse);
      expect(archived.name, updated.name);
      expect(archived.phone, updated.phone);

      final db = await appDatabase.database;
      final rawRows = await db.query(
        'customers',
        where: 'id = ?',
        whereArgs: <Object?>[created.id],
      );
      expect(rawRows, hasLength(1));
      expect(rawRows.single['is_active'], 0);

      expect(await service.getCustomers(isActive: true), isEmpty);
      final archivedCustomers = await service.getCustomers(isActive: false);
      expect(archivedCustomers, hasLength(1));
      expect(archivedCustomers.single.id, created.id);

      final archivedAgain = await service.archiveCustomer(created.id!);
      expect(archivedAgain.isActive, isFalse);
    });

    test(
      'pelanggan yang tidak ditemukan mengembalikan null atau error',
      () async {
        expect(await service.getCustomerById(999), isNull);

        await expectLater(
          service.updateCustomer(
            id: 999,
            name: 'Tidak Ada',
            phone: '080000000000',
          ),
          throwsA(isA<CustomerValidationException>()),
        );
        await expectLater(
          service.archiveCustomer(999),
          throwsA(isA<CustomerValidationException>()),
        );
        await expectLater(
          service.deleteCustomer(999),
          throwsA(isA<CustomerValidationException>()),
        );
      },
    );

    test('deleteCustomer menghapus pelanggan tanpa riwayat booking', () async {
      final created = await service.createCustomer(
        name: 'Citra Lestari',
        phone: '082222222222',
        address: 'Ubud',
      );
      await service.archiveCustomer(created.id!);

      await service.deleteCustomer(created.id!);

      expect(await service.getCustomerById(created.id!), isNull);
      final db = await appDatabase.database;
      expect(await db.query('customers'), isEmpty);
    });

    test('deleteCustomer menolak pelanggan yang memiliki booking', () async {
      final customer = await service.createCustomer(
        name: 'Nadia Putri',
        phone: '081234567890',
        address: 'Denpasar',
      );
      final db = await appDatabase.database;
      await db.insert('bookings', bookingMap(customer.id!));

      await expectLater(
        service.deleteCustomer(customer.id!),
        throwsA(
          isA<CustomerValidationException>().having(
            (error) => error.message,
            'message',
            contains('riwayat booking'),
          ),
        ),
      );

      expect(await service.getCustomerById(customer.id!), isNotNull);
      expect(await db.query('bookings'), hasLength(1));
    });
  });

  group('CustomerService validasi', () {
    test('menolak nama dan telepon kosong saat membuat pelanggan', () async {
      await expectLater(
        service.createCustomer(name: '   ', phone: '081234567890'),
        throwsA(isA<CustomerValidationException>()),
      );
      await expectLater(
        service.createCustomer(name: 'Nadia', phone: '   '),
        throwsA(isA<CustomerValidationException>()),
      );

      final db = await appDatabase.database;
      expect(await db.query('customers'), isEmpty);
    });

    test('update menolak input tidak valid dan tidak mengubah data', () async {
      final customer = await service.createCustomer(
        name: 'Nadia Putri',
        phone: '081234567890',
        address: 'Denpasar',
        notes: 'Awal',
      );

      await expectLater(
        service.updateCustomer(
          id: customer.id!,
          name: '   ',
          phone: '081299999999',
        ),
        throwsA(isA<CustomerValidationException>()),
      );
      await expectLater(
        service.updateCustomer(
          id: customer.id!,
          name: 'Nadia Baru',
          phone: '   ',
        ),
        throwsA(isA<CustomerValidationException>()),
      );

      final stored = await service.getCustomerById(customer.id!);
      expect(stored!.name, 'Nadia Putri');
      expect(stored.phone, '081234567890');
      expect(stored.address, 'Denpasar');
      expect(stored.notes, 'Awal');
    });
  });

  group('CustomerService pencarian dan filter', () {
    test(
      'mendukung query nama, telepon, alamat, catatan, dan status',
      () async {
        final nadia = await service.createCustomer(
          name: 'Nadia Putri',
          phone: '081234567890',
          address: 'Denpasar',
          notes: 'Pelanggan tetap',
        );
        final budi = await service.createCustomer(
          name: 'Budi Santoso',
          phone: '081111111111',
          address: 'Kuta',
          notes: 'Sering sewa tenda',
        );
        final citra = await service.createCustomer(
          name: 'Citra Lestari',
          phone: '082222222222',
          address: 'Ubud',
          notes: 'Pelanggan arsip',
        );
        await service.archiveCustomer(citra.id!);

        final byName = await service.getCustomers(query: 'nadia');
        expect(byName.single.id, nadia.id);

        final byPhone = await service.getCustomers(query: '0811');
        expect(byPhone.single.id, budi.id);

        final byAddress = await service.getCustomers(query: 'ubud');
        expect(byAddress.single.id, citra.id);

        final byNotes = await service.getCustomers(query: 'tenda');
        expect(byNotes.single.id, budi.id);

        final activeCustomers = await service.getCustomers(isActive: true);
        expect(activeCustomers.map((customer) => customer.id).toSet(), <int?>{
          nadia.id,
          budi.id,
        });

        final archivedCustomers = await service.getCustomers(isActive: false);
        expect(archivedCustomers.single.id, citra.id);

        final combined = await service.getCustomers(
          query: 'kuta',
          isActive: true,
        );
        expect(combined.single.id, budi.id);
        expect(await service.getCustomers(query: 'tidak-ada'), isEmpty);
      },
    );
  });

  group('CustomerService integritas relasi dan riwayat booking', () {
    test('foreign key menolak booking dengan pelanggan tidak valid', () async {
      final db = await appDatabase.database;
      await expectLater(
        db.insert('bookings', bookingMap(999)),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('bookings'), isEmpty);
    });

    test(
      'archive pelanggan mempertahankan booking historis dan menolak hapus fisik',
      () async {
        final customer = await service.createCustomer(
          name: 'Nadia Putri',
          phone: '081234567890',
          address: 'Denpasar',
        );

        final db = await appDatabase.database;
        final bookingId = await db.insert('bookings', bookingMap(customer.id!));

        final archived = await service.archiveCustomer(customer.id!);
        expect(archived.isActive, isFalse);

        final bookings = await db.query(
          'bookings',
          where: 'id = ?',
          whereArgs: <Object?>[bookingId],
        );
        expect(bookings, hasLength(1));
        expect(bookings.single['customer_id'], customer.id);
        expect(bookings.single['booking_code'], 'BKG-20260410-001');
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);

        await expectLater(
          db.delete(
            'customers',
            where: 'id = ?',
            whereArgs: <Object?>[customer.id],
          ),
          throwsA(isA<DatabaseException>()),
        );

        final customerRows = await db.query(
          'customers',
          where: 'id = ?',
          whereArgs: <Object?>[customer.id],
        );
        expect(customerRows, hasLength(1));
        expect(await db.query('bookings'), hasLength(1));
      },
    );
  });

  group('CustomerService persistensi dan provider', () {
    test('data pelanggan bertahan setelah database dibuka ulang', () async {
      final created = await service.createCustomer(
        name: 'Nadia Putri',
        phone: '081234567890',
        address: 'Denpasar',
        notes: 'Pelanggan tetap',
      );
      await service.updateCustomer(
        id: created.id!,
        name: 'Nadia Putri Update',
        phone: '081299999999',
        address: 'Kuta',
        notes: 'Alamat baru',
      );
      await service.archiveCustomer(created.id!);
      await appDatabase.close();

      appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
      service = CustomerService(appDatabase, clock: clock);

      final loaded = await service.getCustomerById(created.id!);
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Nadia Putri Update');
      expect(loaded.phone, '081299999999');
      expect(loaded.address, 'Kuta');
      expect(loaded.notes, 'Alamat baru');
      expect(loaded.isActive, isFalse);
    });

    test('provider Riverpod memakai database yang sama', () async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(appDatabase)],
      );
      addTearDown(container.dispose);

      final providerService = container.read(customerServiceProvider);
      final created = await providerService.createCustomer(
        name: 'Pelanggan Provider',
        phone: '081234567890',
      );

      final customers = await service.getCustomers();
      expect(customers.single.id, created.id);
      expect(customers.single.name, 'Pelanggan Provider');
    });

    test('CustomerFilterNotifier menjaga dan mereset filter', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(customerFilterProvider.notifier);

      notifier.setQuery('nadia');
      notifier.setActiveFilter(true);

      var filter = container.read(customerFilterProvider);
      expect(filter.query, 'nadia');
      expect(filter.isActive, isTrue);

      notifier.setQuery('');
      filter = container.read(customerFilterProvider);
      expect(filter.query, isEmpty);
      expect(filter.isActive, isTrue);

      notifier.clear();
      filter = container.read(customerFilterProvider);
      expect(filter.query, isEmpty);
      expect(filter.isActive, isNull);
    });
  });
}
