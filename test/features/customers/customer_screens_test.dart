import 'dart:io';

import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/core/theme/app_theme.dart';
import 'package:event_rental_app/features/customers/providers/customer_providers.dart';
import 'package:event_rental_app/features/customers/screens/customer_list_screen.dart';
import 'package:event_rental_app/features/customers/services/customer_service.dart';
import 'package:event_rental_app/shared/models/customer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FailingCustomerService extends CustomerService {
  _FailingCustomerService(super.database);

  @override
  Future<List<Customer>> getCustomers({String? query, bool? isActive}) async {
    throw Exception('database error');
  }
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

  Widget buildApp({CustomerService? serviceOverride}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(appDatabase),
        if (serviceOverride != null)
          customerServiceProvider.overrideWithValue(serviceOverride),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const CustomerListScreen(),
      ),
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'eventrent_customer_widget_test_',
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

  testWidgets('alur tambah, detail, ubah, dan arsipkan pelanggan', (
    tester,
  ) async {
    useLargeSurface(tester);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pelanggan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer-add-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Pelanggan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Nama pelanggan wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor telepon wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('customer-name-field')),
      'Nadia Putri',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer-phone-field')),
      '081234567890',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer-address-field')),
      'Denpasar',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer-notes-field')),
      'Pelanggan tetap',
    );
    await tester.tap(find.byKey(const ValueKey('customer-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);

    await tester.tap(find.text('Nadia Putri'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Pelanggan'), findsOneWidget);
    expect(find.text('Nomor telepon'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Denpasar'), findsOneWidget);
    expect(find.text('Pelanggan tetap'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer-edit-button')));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Pelanggan'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('customer-name-field')),
      'Nadia Putri Baru',
    );
    await tester.tap(find.byKey(const ValueKey('customer-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Detail Pelanggan'), findsOneWidget);
    expect(find.text('Nadia Putri Baru'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer-archive-button')));
    await tester.pumpAndSettle();
    expect(find.text('Arsipkan pelanggan?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('customer-archive-confirm-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arsip'), findsOneWidget);
    expect(find.byKey(const ValueKey('customer-archive-button')), findsNothing);

    final stored = await CustomerService(appDatabase).getCustomers();
    expect(stored, hasLength(1));
    expect(stored.single.name, 'Nadia Putri Baru');
    expect(stored.single.phone, '081234567890');
    expect(stored.single.isActive, isFalse);
  });

  testWidgets('menghapus permanen pelanggan tanpa riwayat booking', (
    tester,
  ) async {
    useLargeSurface(tester);
    final service = CustomerService(appDatabase);
    await service.createCustomer(
      name: 'Citra Lestari',
      phone: '082222222222',
      address: 'Ubud',
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Citra Lestari'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('customer-delete-button')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pelanggan?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('customer-delete-confirm-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pelanggan'), findsOneWidget);
    expect(await service.getCustomers(), isEmpty);
  });

  testWidgets('mencari dan memfilter daftar pelanggan', (tester) async {
    useLargeSurface(tester);
    final service = CustomerService(appDatabase);
    await service.createCustomer(
      name: 'Nadia Putri',
      phone: '081234567890',
      address: 'Denpasar',
    );
    final budi = await service.createCustomer(
      name: 'Budi Santoso',
      phone: '081111111111',
      address: 'Kuta',
    );
    await service.archiveCustomer(budi.id!);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('customer-search-field')),
      'kuta',
    );
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('customer-search-field')),
      '',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('customer-filter-archived')));
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsNothing);
  });

  testWidgets('menampilkan error state saat gagal memuat pelanggan', (
    tester,
  ) async {
    useLargeSurface(tester);
    await tester.pumpWidget(
      buildApp(serviceOverride: _FailingCustomerService(appDatabase)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat pelanggan:'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
