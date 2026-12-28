import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/features/inventory/providers/inventory_providers.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late InventoryService service;
  late DateTime currentTime;

  DateTime clock() {
    final value = currentTime;
    currentTime = currentTime.add(const Duration(minutes: 1));
    return value;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_inventory_service_test_',
    );
    dbPath = p.join(tempDir.path, 'eventrent_test.db');
    currentTime = DateTime.utc(2026, 3, 1, 8);
    appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    service = InventoryService(appDatabase, clock: clock);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('InventoryService CRUD', () {
    test('createRentalItem menyimpan barang dan stok awal', () async {
      final item = await service.createRentalItem(
        name: '  Tenda Garuda  ',
        category: ' Tenda ',
        totalStock: 25,
        dailyRentPrice: 50000,
        replacementPrice: 750000,
        description: ' Tenda kapasitas 4 orang ',
      );

      expect(item.id, isNotNull);
      expect(item.name, 'Tenda Garuda');
      expect(item.category, 'Tenda');
      expect(item.totalStock, 25);
      expect(item.dailyRentPrice, 50000);
      expect(item.replacementPrice, 750000);
      expect(item.description, 'Tenda kapasitas 4 orang');
      expect(item.isActive, isTrue);
      expect(DateTime.tryParse(item.createdAt), isNotNull);
      expect(DateTime.tryParse(item.updatedAt), isNotNull);

      final db = await appDatabase.database;
      expect(await db.query('rental_items'), hasLength(1));

      final movements = await service.getStockMovements(item.id!);
      expect(movements, hasLength(1));
      expect(movements.single.movementType, StockMovementType.restock);
      expect(movements.single.quantityDelta, 25);
      expect(movements.single.notes, 'Stok awal');
    });

    test('createRentalItem dengan stok nol tidak membuat movement', () async {
      final item = await service.createRentalItem(
        name: 'Meja Lipat',
        totalStock: 0,
        dailyRentPrice: 0,
        replacementPrice: 0,
      );

      expect(item.totalStock, 0);
      expect(item.dailyRentPrice, 0);
      expect(item.replacementPrice, 0);
      expect(item.category, isNull);
      expect(item.description, isNull);
      expect(await service.getStockMovements(item.id!), isEmpty);
    });

    test('get, update, dan archive mempertahankan data historis', () async {
      final created = await service.createRentalItem(
        name: 'Kursi Plastik',
        category: 'Kursi',
        totalStock: 300,
        dailyRentPrice: 5000,
        replacementPrice: 35000,
        description: 'Kursi plastik putih',
      );

      final allItems = await service.getRentalItems();
      expect(allItems.map((item) => item.id), contains(created.id));

      final found = await service.getRentalItemById(created.id!);
      expect(found, isNotNull);
      expect(found!.name, 'Kursi Plastik');

      final updated = await service.updateRentalItem(
        id: created.id!,
        name: '  Kursi Lipat  ',
        category: ' Kursi ',
        dailyRentPrice: 7000,
        replacementPrice: 45000,
        description: ' Kursi lipat besi ',
      );

      expect(updated.id, created.id);
      expect(updated.name, 'Kursi Lipat');
      expect(updated.category, 'Kursi');
      expect(updated.totalStock, created.totalStock);
      expect(updated.dailyRentPrice, 7000);
      expect(updated.replacementPrice, 45000);
      expect(updated.description, 'Kursi lipat besi');
      expect(updated.isActive, isTrue);
      expect(updated.createdAt, created.createdAt);
      expect(
        DateTime.parse(
          updated.updatedAt,
        ).isAfter(DateTime.parse(created.updatedAt)),
        isTrue,
      );

      final archived = await service.archiveRentalItem(created.id!);
      expect(archived.isActive, isFalse);
      expect(archived.name, updated.name);
      expect(archived.totalStock, created.totalStock);

      final db = await appDatabase.database;
      final rawRows = await db.query(
        'rental_items',
        where: 'id = ?',
        whereArgs: <Object?>[created.id],
      );
      expect(rawRows, hasLength(1));
      expect(rawRows.single['is_active'], 0);

      expect(await service.getRentalItems(isActive: true), isEmpty);
      final archivedItems = await service.getRentalItems(isActive: false);
      expect(archivedItems, hasLength(1));
      expect(archivedItems.single.id, created.id);

      final archivedAgain = await service.archiveRentalItem(created.id!);
      expect(archivedAgain.isActive, isFalse);
    });

    test('barang yang tidak ditemukan mengembalikan null atau error', () async {
      expect(await service.getRentalItemById(999), isNull);

      await expectLater(
        service.updateRentalItem(
          id: 999,
          name: 'Tidak Ada',
          dailyRentPrice: 1000,
          replacementPrice: 2000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.archiveRentalItem(999),
        throwsA(isA<InventoryValidationException>()),
      );
    });

    test(
      'deleteRentalItem menghapus barang dan riwayat stok tanpa booking',
      () async {
        final created = await service.createRentalItem(
          name: 'Meja Demo',
          category: 'Meja',
          totalStock: 10,
          dailyRentPrice: 15000,
          replacementPrice: 150000,
        );
        await service.adjustStock(
          itemId: created.id!,
          quantityDelta: 5,
          movementType: StockMovementType.restock,
          notes: 'Tambah stok',
        );
        await service.archiveRentalItem(created.id!);

        await service.deleteRentalItem(created.id!);

        expect(await service.getRentalItemById(created.id!), isNull);
        expect(await service.getStockMovements(created.id!), isEmpty);
        final db = await appDatabase.database;
        expect(await db.query('rental_items'), isEmpty);
        expect(await db.query('stock_movements'), isEmpty);
      },
    );

    test(
      'deleteRentalItem menolak barang yang pernah dipakai pada booking',
      () async {
        final created = await service.createRentalItem(
          name: 'Kursi Demo',
          category: 'Kursi',
          totalStock: 10,
          dailyRentPrice: 5000,
          replacementPrice: 35000,
        );
        final db = await appDatabase.database;
        final now = DateTime.utc(2026, 3, 1, 8).toIso8601String();
        final customerId = await db.insert('customers', <String, Object?>{
          'name': 'Nadia Putri',
          'phone': '081234567890',
          'is_active': 1,
          'created_at': now,
          'updated_at': now,
        });
        final bookingId = await db.insert('bookings', <String, Object?>{
          'booking_code': 'BKG-20260310-001',
          'customer_id': customerId,
          'start_date': '2026-03-10',
          'end_date': '2026-03-11',
          'duration_days': 2,
          'rental_subtotal': 100000,
          'discount_percent': 0,
          'discount_amount': 0,
          'rental_total': 100000,
          'deposit_amount': 20000,
          'status': 'booked',
          'created_at': now,
          'updated_at': now,
        });
        await db.insert('booking_items', <String, Object?>{
          'booking_id': bookingId,
          'rental_item_id': created.id,
          'item_name_snapshot': created.name,
          'daily_rent_price_snapshot': created.dailyRentPrice,
          'replacement_price_snapshot': created.replacementPrice,
          'quantity': 1,
          'line_subtotal': 10000,
        });

        await expectLater(
          service.deleteRentalItem(created.id!),
          throwsA(
            isA<InventoryValidationException>().having(
              (error) => error.message,
              'message',
              contains('riwayat booking'),
            ),
          ),
        );

        expect(await service.getRentalItemById(created.id!), isNotNull);
        expect(await service.getStockMovements(created.id!), hasLength(1));
        expect(await db.query('booking_items'), hasLength(1));
        expect(await db.query('bookings'), hasLength(1));
      },
    );

    test('deleteRentalItem menolak id yang tidak ditemukan', () async {
      await expectLater(
        service.deleteRentalItem(999),
        throwsA(isA<InventoryValidationException>()),
      );
    });
  });

  group('InventoryService validasi', () {
    test('menolak nama kosong dan nilai negatif saat membuat barang', () async {
      await expectLater(
        service.createRentalItem(
          name: '   ',
          totalStock: 10,
          dailyRentPrice: 5000,
          replacementPrice: 35000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.createRentalItem(
          name: 'Kursi',
          totalStock: -1,
          dailyRentPrice: 5000,
          replacementPrice: 35000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.createRentalItem(
          name: 'Kursi',
          totalStock: 10,
          dailyRentPrice: -1,
          replacementPrice: 35000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.createRentalItem(
          name: 'Kursi',
          totalStock: 10,
          dailyRentPrice: 5000,
          replacementPrice: -1,
        ),
        throwsA(isA<InventoryValidationException>()),
      );

      final db = await appDatabase.database;
      expect(await db.query('rental_items'), isEmpty);
      expect(await db.query('stock_movements'), isEmpty);
    });

    test('update menolak input tidak valid dan tidak mengubah data', () async {
      final item = await service.createRentalItem(
        name: 'Kursi',
        category: 'Kursi',
        totalStock: 10,
        dailyRentPrice: 5000,
        replacementPrice: 35000,
        description: 'Awal',
      );

      await expectLater(
        service.updateRentalItem(
          id: item.id!,
          name: '   ',
          dailyRentPrice: 6000,
          replacementPrice: 40000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.updateRentalItem(
          id: item.id!,
          name: 'Kursi Baru',
          dailyRentPrice: -1,
          replacementPrice: 40000,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.updateRentalItem(
          id: item.id!,
          name: 'Kursi Baru',
          dailyRentPrice: 6000,
          replacementPrice: -1,
        ),
        throwsA(isA<InventoryValidationException>()),
      );

      final stored = await service.getRentalItemById(item.id!);
      expect(stored!.name, 'Kursi');
      expect(stored.dailyRentPrice, 5000);
      expect(stored.replacementPrice, 35000);
      expect(stored.description, 'Awal');
    });
  });

  group('InventoryService penyesuaian stok', () {
    test('adjustStock memperbarui stok dan mencatat riwayat', () async {
      final item = await service.createRentalItem(
        name: 'Kursi Plastik',
        category: 'Kursi',
        totalStock: 10,
        dailyRentPrice: 5000,
        replacementPrice: 35000,
      );

      var adjusted = await service.adjustStock(
        itemId: item.id!,
        quantityDelta: 5,
        movementType: StockMovementType.restock,
        notes: ' Tambah stok ',
      );
      expect(adjusted.totalStock, 15);

      adjusted = await service.adjustStock(
        itemId: item.id!,
        quantityDelta: -3,
        movementType: StockMovementType.correction,
        notes: 'Koreksi',
      );
      expect(adjusted.totalStock, 12);

      adjusted = await service.adjustStock(
        itemId: item.id!,
        quantityDelta: -2,
        movementType: StockMovementType.damage,
        notes: 'Rusak',
      );
      expect(adjusted.totalStock, 10);

      adjusted = await service.adjustStock(
        itemId: item.id!,
        quantityDelta: -1,
        movementType: StockMovementType.loss,
        notes: 'Hilang',
      );
      expect(adjusted.totalStock, 9);

      final stored = await service.getRentalItemById(item.id!);
      expect(stored!.totalStock, 9);

      final history = await service.getStockMovements(item.id!);
      expect(
        history.map((movement) => movement.movementType).toList(),
        <StockMovementType>[
          StockMovementType.loss,
          StockMovementType.damage,
          StockMovementType.correction,
          StockMovementType.restock,
          StockMovementType.restock,
        ],
      );
      expect(history.map((movement) => movement.quantityDelta).toList(), <int>[
        -1,
        -2,
        -3,
        5,
        10,
      ]);
      expect(history.first.notes, 'Hilang');
      expect(history[1].notes, 'Rusak');
      expect(history[2].notes, 'Koreksi');
      expect(history[3].notes, 'Tambah stok');
      expect(history.last.notes, 'Stok awal');

      final corrections = await service.getStockMovements(
        item.id!,
        movementType: StockMovementType.correction,
      );
      expect(corrections, hasLength(1));
      expect(corrections.single.quantityDelta, -3);
    });

    test('adjustStock menolak stok negatif tanpa mengubah data', () async {
      final item = await service.createRentalItem(
        name: 'Kursi Plastik',
        totalStock: 5,
        dailyRentPrice: 5000,
        replacementPrice: 35000,
      );
      final movementsBefore = await service.getStockMovements(item.id!);

      await expectLater(
        service.adjustStock(
          itemId: item.id!,
          quantityDelta: -6,
          movementType: StockMovementType.correction,
        ),
        throwsA(isA<InventoryValidationException>()),
      );
      await expectLater(
        service.adjustStock(
          itemId: item.id!,
          quantityDelta: -6,
          movementType: StockMovementType.loss,
        ),
        throwsA(isA<InventoryValidationException>()),
      );

      final stored = await service.getRentalItemById(item.id!);
      expect(stored!.totalStock, 5);
      final movementsAfter = await service.getStockMovements(item.id!);
      expect(movementsAfter, hasLength(movementsBefore.length));
      expect(movementsAfter.single.quantityDelta, 5);
    });

    test('adjustStock menolak tipe dan arah delta tidak valid', () async {
      final item = await service.createRentalItem(
        name: 'Kursi Plastik',
        totalStock: 10,
        dailyRentPrice: 5000,
        replacementPrice: 35000,
      );

      final invalidAdjustments = <({StockMovementType type, int delta})>[
        (type: StockMovementType.restock, delta: 0),
        (type: StockMovementType.restock, delta: -1),
        (type: StockMovementType.damage, delta: 1),
        (type: StockMovementType.loss, delta: 1),
        (type: StockMovementType.correction, delta: 0),
      ];

      for (final adjustment in invalidAdjustments) {
        await expectLater(
          service.adjustStock(
            itemId: item.id!,
            quantityDelta: adjustment.delta,
            movementType: adjustment.type,
          ),
          throwsA(isA<InventoryValidationException>()),
        );
      }

      await expectLater(
        service.adjustStock(
          itemId: 999,
          quantityDelta: 1,
          movementType: StockMovementType.restock,
        ),
        throwsA(isA<InventoryValidationException>()),
      );

      final stored = await service.getRentalItemById(item.id!);
      expect(stored!.totalStock, 10);
      expect(await service.getStockMovements(item.id!), hasLength(1));
    });
  });

  group('InventoryService pencarian dan filter', () {
    test(
      'mendukung query, kategori, status aktif, dan daftar kategori',
      () async {
        final tendaMerah = await service.createRentalItem(
          name: 'Tenda Merah',
          category: 'Tenda',
          totalStock: 10,
          dailyRentPrice: 50000,
          replacementPrice: 750000,
          description: 'Tenda pesta',
        );
        final tendaBiru = await service.createRentalItem(
          name: 'Tenda Biru',
          category: 'Tenda',
          totalStock: 8,
          dailyRentPrice: 45000,
          replacementPrice: 700000,
          description: 'Tenda keluarga',
        );
        final kursi = await service.createRentalItem(
          name: 'Kursi Plastik',
          category: 'Kursi',
          totalStock: 100,
          dailyRentPrice: 5000,
          replacementPrice: 35000,
          description: 'Kursi lipat',
        );
        await service.archiveRentalItem(kursi.id!);

        final byName = await service.getRentalItems(query: 'tenda');
        expect(byName.map((item) => item.id).toSet(), <int?>{
          tendaMerah.id,
          tendaBiru.id,
        });

        final byDescription = await service.getRentalItems(query: 'lipat');
        expect(byDescription.single.id, kursi.id);

        final byCategory = await service.getRentalItems(category: 'Tenda');
        expect(byCategory.map((item) => item.id).toSet(), <int?>{
          tendaMerah.id,
          tendaBiru.id,
        });

        final activeItems = await service.getRentalItems(isActive: true);
        expect(activeItems.map((item) => item.id).toSet(), <int?>{
          tendaMerah.id,
          tendaBiru.id,
        });

        final archivedItems = await service.getRentalItems(isActive: false);
        expect(archivedItems.single.id, kursi.id);

        final combined = await service.getRentalItems(
          query: 'biru',
          category: 'Tenda',
          isActive: true,
        );
        expect(combined.single.id, tendaBiru.id);

        expect((await service.getCategories()).toSet(), <String>{
          'Kursi',
          'Tenda',
        });
        expect(await service.getRentalItems(query: 'tidak-ada'), isEmpty);
      },
    );
  });

  group('InventoryService persistensi dan provider', () {
    test(
      'data barang dan riwayat stok bertahan setelah database dibuka ulang',
      () async {
        final created = await service.createRentalItem(
          name: 'Tenda Garuda',
          category: 'Tenda',
          totalStock: 10,
          dailyRentPrice: 50000,
          replacementPrice: 750000,
        );
        await service.adjustStock(
          itemId: created.id!,
          quantityDelta: 5,
          movementType: StockMovementType.restock,
          notes: 'Tambah stok',
        );
        await service.archiveRentalItem(created.id!);
        await appDatabase.close();

        appDatabase = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
        service = InventoryService(appDatabase, clock: clock);

        final loaded = await service.getRentalItemById(created.id!);
        expect(loaded, isNotNull);
        expect(loaded!.name, 'Tenda Garuda');
        expect(loaded.totalStock, 15);
        expect(loaded.isActive, isFalse);

        final movements = await service.getStockMovements(created.id!);
        expect(
          movements.map((movement) => movement.quantityDelta).toList(),
          <int>[5, 10],
        );
        expect(movements.first.notes, 'Tambah stok');
        expect(movements.last.notes, 'Stok awal');
      },
    );

    test('provider Riverpod memakai database yang sama', () async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(appDatabase)],
      );
      addTearDown(container.dispose);

      final providerService = container.read(inventoryServiceProvider);
      final created = await providerService.createRentalItem(
        name: 'Tenda Provider',
        totalStock: 4,
        dailyRentPrice: 10000,
        replacementPrice: 100000,
      );

      final items = await service.getRentalItems();
      expect(items.single.id, created.id);
      expect(items.single.name, 'Tenda Provider');
    });

    test('InventoryFilterNotifier menjaga dan mereset filter', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inventoryFilterProvider.notifier);

      notifier.setQuery('tenda');
      notifier.setCategory('Tenda');
      notifier.setActiveFilter(true);

      var filter = container.read(inventoryFilterProvider);
      expect(filter.query, 'tenda');
      expect(filter.category, 'Tenda');
      expect(filter.isActive, isTrue);

      notifier.setQuery('');
      filter = container.read(inventoryFilterProvider);
      expect(filter.query, isEmpty);
      expect(filter.category, 'Tenda');
      expect(filter.isActive, isTrue);

      notifier.clear();
      filter = container.read(inventoryFilterProvider);
      expect(filter.query, isEmpty);
      expect(filter.category, isNull);
      expect(filter.isActive, isNull);
    });
  });
}
