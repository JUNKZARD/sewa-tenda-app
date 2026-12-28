import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/theme/app_theme.dart';
import 'package:event_rental_app/features/inventory/providers/inventory_providers.dart';
import 'package:event_rental_app/features/inventory/screens/inventory_list_screen.dart';
import 'package:event_rental_app/features/inventory/services/inventory_service.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FailingInventoryService extends InventoryService {
  _FailingInventoryService(super.database);

  @override
  Future<List<RentalItem>> getRentalItems({
    String? query,
    String? category,
    bool? isActive,
  }) async {
    throw Exception('database error');
  }

  @override
  Future<List<String>> getCategories() async => const <String>[];
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase appDatabase;

  void useLargeSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget buildApp({InventoryService? serviceOverride}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(appDatabase),
        if (serviceOverride != null)
          inventoryServiceProvider.overrideWithValue(serviceOverride),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const InventoryListScreen(),
      ),
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_inventory_widget_test_',
    );
    final dbPath = p.join(tempDir.path, 'eventrent_test.db');
    appDatabase = AppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: dbPath,
    );
    await appDatabase.database;
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('alur tambah, detail, sesuaikan stok, dan arsipkan barang', (
    tester,
  ) async {
    useLargeSurface(tester);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada barang'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('inventory-add-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Barang'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('inventory-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
    expect(find.text('Harga sewa wajib diisi.'), findsOneWidget);
    expect(find.text('Harga ganti wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('inventory-name-field')),
      'Tenda Garuda',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-category-field')),
      'Tenda',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-stock-field')),
      '10',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-daily-price-field')),
      '25000',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-replacement-price-field')),
      '350000',
    );
    await tester.enterText(
      find.byKey(const ValueKey('inventory-description-field')),
      'Tenda kapasitas 4 orang',
    );
    await tester.tap(find.byKey(const ValueKey('inventory-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Tenda Garuda'), findsOneWidget);
    expect(find.text('Stok: 10'), findsOneWidget);
    expect(find.textContaining('Rp 25.000'), findsOneWidget);

    await tester.tap(find.text('Tenda Garuda'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.text('Stok Layak Sewa'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('inventory-adjust-stock-button')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AlertDialog, 'Sesuaikan Stok'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('stock-adjust-quantity-field')),
      '5',
    );
    await tester.tap(find.byKey(const ValueKey('stock-adjust-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('15'), findsWidgets);
    expect(find.text('+5'), findsOneWidget);
    expect(find.text('Restock'), findsNWidgets(2));

    await tester.tap(find.byKey(const ValueKey('inventory-archive-button')));
    await tester.pumpAndSettle();
    expect(find.text('Arsipkan barang?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('inventory-archive-confirm-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arsip'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('inventory-archive-button')),
      findsNothing,
    );

    final stored = await InventoryService(appDatabase).getRentalItems();
    expect(stored, hasLength(1));
    expect(stored.single.name, 'Tenda Garuda');
    expect(stored.single.totalStock, 15);
    expect(stored.single.isActive, isFalse);
  });

  testWidgets('menghapus permanen barang tanpa riwayat booking', (
    tester,
  ) async {
    useLargeSurface(tester);
    final service = InventoryService(appDatabase);
    final created = await service.createRentalItem(
      name: 'Meja Lipat',
      category: 'Meja',
      totalStock: 12,
      dailyRentPrice: 15000,
      replacementPrice: 150000,
    );
    await service.adjustStock(
      itemId: created.id!,
      quantityDelta: 3,
      movementType: StockMovementType.restock,
      notes: 'Tambah stok',
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meja Lipat'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('inventory-delete-button')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus barang?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('inventory-delete-confirm-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada barang'), findsOneWidget);
    expect(await service.getRentalItems(), isEmpty);
    expect(await service.getStockMovements(created.id!), isEmpty);
  });

  testWidgets('mencari dan memfilter daftar inventaris', (tester) async {
    useLargeSurface(tester);
    final service = InventoryService(appDatabase);
    await service.createRentalItem(
      name: 'Tenda Merah',
      category: 'Tenda',
      totalStock: 10,
      dailyRentPrice: 50000,
      replacementPrice: 750000,
    );
    await service.createRentalItem(
      name: 'Tenda Biru',
      category: 'Tenda',
      totalStock: 8,
      dailyRentPrice: 45000,
      replacementPrice: 700000,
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

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.text('Tenda Merah'), findsOneWidget);
    expect(find.text('Tenda Biru'), findsOneWidget);
    expect(find.text('Kursi Plastik'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('inventory-search-field')),
      'tenda',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tenda Merah'), findsOneWidget);
    expect(find.text('Tenda Biru'), findsOneWidget);
    expect(find.text('Kursi Plastik'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('inventory-search-field')),
      '',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inventory-filter-archived')));
    await tester.pumpAndSettle();
    expect(find.text('Kursi Plastik'), findsOneWidget);
    expect(find.text('Tenda Merah'), findsNothing);
    expect(find.text('Tenda Biru'), findsNothing);
  });

  testWidgets('menampilkan error state saat gagal memuat inventaris', (
    tester,
  ) async {
    useLargeSurface(tester);
    await tester.pumpWidget(
      buildApp(serviceOverride: _FailingInventoryService(appDatabase)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat inventaris:'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
