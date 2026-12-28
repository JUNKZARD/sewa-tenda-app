import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';

class InventoryValidationException implements Exception {
  const InventoryValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InventoryService {
  InventoryService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  String get _now => _clock().toUtc().toIso8601String();

  Future<RentalItem> createRentalItem({
    required String name,
    String? category,
    required int totalStock,
    required int dailyRentPrice,
    required int replacementPrice,
    String? description,
  }) async {
    final normalizedName = _validateName(name);
    _validateNonNegative(totalStock, 'Stok');
    _validateNonNegative(dailyRentPrice, 'Harga sewa');
    _validateNonNegative(replacementPrice, 'Harga ganti');

    final now = _now;
    final item = RentalItem(
      name: normalizedName,
      category: _normalizeOptional(category),
      totalStock: totalStock,
      dailyRentPrice: dailyRentPrice,
      replacementPrice: replacementPrice,
      description: _normalizeOptional(description),
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final id = await _database.transaction((txn) async {
      final insertedId = await txn.insert('rental_items', item.toMap());
      if (totalStock > 0) {
        final movement = StockMovement(
          rentalItemId: insertedId,
          movementType: StockMovementType.restock,
          quantityDelta: totalStock,
          notes: 'Stok awal',
          createdAt: now,
        );
        await txn.insert('stock_movements', movement.toMap());
      }
      return insertedId;
    });

    return RentalItem(
      id: id,
      name: item.name,
      category: item.category,
      totalStock: item.totalStock,
      dailyRentPrice: item.dailyRentPrice,
      replacementPrice: item.replacementPrice,
      description: item.description,
      isActive: item.isActive,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt,
    );
  }

  Future<List<RentalItem>> getRentalItems({
    String? query,
    String? category,
    bool? isActive,
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];

    final search = query?.trim();
    if (search != null && search.isNotEmpty) {
      final pattern = '%$search%';
      where.add(
        "(name LIKE ? OR COALESCE(category, '') LIKE ? "
        "OR COALESCE(description, '') LIKE ?)",
      );
      args.addAll(<Object?>[pattern, pattern, pattern]);
    }

    final normalizedCategory = category?.trim();
    if (normalizedCategory != null && normalizedCategory.isNotEmpty) {
      where.add('category = ?');
      args.add(normalizedCategory);
    }

    if (isActive != null) {
      where.add('is_active = ?');
      args.add(isActive ? 1 : 0);
    }

    final rows = await db.query(
      'rental_items',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'is_active DESC, name COLLATE NOCASE ASC',
    );
    return rows.map(RentalItem.fromMap).toList();
  }

  Future<RentalItem?> getRentalItemById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'rental_items',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return RentalItem.fromMap(rows.single);
  }

  Future<List<String>> getCategories() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT category FROM rental_items "
      "WHERE category IS NOT NULL AND trim(category) <> '' "
      'ORDER BY category COLLATE NOCASE ASC',
    );
    return rows.map((row) => row['category'] as String).toList(growable: false);
  }

  Future<RentalItem> updateRentalItem({
    required int id,
    required String name,
    String? category,
    required int dailyRentPrice,
    required int replacementPrice,
    String? description,
  }) async {
    final normalizedName = _validateName(name);
    _validateNonNegative(dailyRentPrice, 'Harga sewa');
    _validateNonNegative(replacementPrice, 'Harga ganti');

    final existing = await getRentalItemById(id);
    if (existing == null) {
      throw const InventoryValidationException('Barang tidak ditemukan.');
    }

    final updated = RentalItem(
      id: existing.id,
      name: normalizedName,
      category: _normalizeOptional(category),
      totalStock: existing.totalStock,
      dailyRentPrice: dailyRentPrice,
      replacementPrice: replacementPrice,
      description: _normalizeOptional(description),
      isActive: existing.isActive,
      createdAt: existing.createdAt,
      updatedAt: _now,
    );

    final db = await _database.database;
    await db.update(
      'rental_items',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return updated;
  }

  Future<RentalItem> archiveRentalItem(int id) async {
    final existing = await getRentalItemById(id);
    if (existing == null) {
      throw const InventoryValidationException('Barang tidak ditemukan.');
    }
    if (!existing.isActive) {
      return existing;
    }

    final updated = RentalItem(
      id: existing.id,
      name: existing.name,
      category: existing.category,
      totalStock: existing.totalStock,
      dailyRentPrice: existing.dailyRentPrice,
      replacementPrice: existing.replacementPrice,
      description: existing.description,
      isActive: false,
      createdAt: existing.createdAt,
      updatedAt: _now,
    );

    final db = await _database.database;
    await db.update(
      'rental_items',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return updated;
  }

  /// Menghapus permanen barang beserta riwayat pergerakan stoknya.
  ///
  /// Barang yang pernah digunakan pada booking harus diarsipkan agar snapshot
  /// dan riwayat booking tetap utuh. Seluruh operasi berjalan dalam satu
  /// transaksi agar foreign key `ON DELETE RESTRICT` tetap terpenuhi.
  Future<void> deleteRentalItem(int id) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        'rental_items',
        columns: <String>['id'],
        where: 'id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const InventoryValidationException('Barang tidak ditemukan.');
      }

      final bookingItemRows = await txn.query(
        'booking_items',
        columns: <String>['id'],
        where: 'rental_item_id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (bookingItemRows.isNotEmpty) {
        throw const InventoryValidationException(
          'Barang tidak dapat dihapus permanen karena memiliki riwayat '
          'booking. Gunakan Arsipkan agar riwayat tetap tersimpan.',
        );
      }

      final referencedMovementRows = await txn.query(
        'stock_movements',
        columns: <String>['id'],
        where: 'rental_item_id = ? AND reference_booking_id IS NOT NULL',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (referencedMovementRows.isNotEmpty) {
        throw const InventoryValidationException(
          'Barang tidak dapat dihapus permanen karena direferensikan oleh '
          'pengembalian booking. Gunakan Arsipkan agar riwayat tetap '
          'tersimpan.',
        );
      }

      await txn.delete(
        'stock_movements',
        where: 'rental_item_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete(
        'rental_items',
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  Future<RentalItem> adjustStock({
    required int itemId,
    required int quantityDelta,
    required StockMovementType movementType,
    String? notes,
  }) async {
    if (quantityDelta == 0) {
      throw const InventoryValidationException(
        'Perubahan stok tidak boleh nol.',
      );
    }
    _validateMovementSign(movementType, quantityDelta);

    return _database.transaction((txn) async {
      final rows = await txn.query(
        'rental_items',
        where: 'id = ?',
        whereArgs: <Object?>[itemId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const InventoryValidationException('Barang tidak ditemukan.');
      }

      final current = RentalItem.fromMap(rows.single);
      final newStock = current.totalStock + quantityDelta;
      if (newStock < 0) {
        throw InventoryValidationException(
          'Stok tidak boleh negatif. Stok saat ini ${current.totalStock}.',
        );
      }

      final now = _now;
      await txn.update(
        'rental_items',
        <String, Object?>{'total_stock': newStock, 'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[itemId],
      );

      final movement = StockMovement(
        rentalItemId: itemId,
        movementType: movementType,
        quantityDelta: quantityDelta,
        notes: _normalizeOptional(notes),
        createdAt: now,
      );
      await txn.insert('stock_movements', movement.toMap());

      return RentalItem(
        id: current.id,
        name: current.name,
        category: current.category,
        totalStock: newStock,
        dailyRentPrice: current.dailyRentPrice,
        replacementPrice: current.replacementPrice,
        description: current.description,
        isActive: current.isActive,
        createdAt: current.createdAt,
        updatedAt: now,
      );
    });
  }

  Future<List<StockMovement>> getStockMovements(
    int rentalItemId, {
    StockMovementType? movementType,
  }) async {
    final db = await _database.database;
    final where = <String>['rental_item_id = ?'];
    final args = <Object?>[rentalItemId];
    if (movementType != null) {
      where.add('movement_type = ?');
      args.add(movementType.value);
    }

    final rows = await db.query(
      'stock_movements',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(StockMovement.fromMap).toList();
  }

  String _validateName(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      throw const InventoryValidationException('Nama barang wajib diisi.');
    }
    return normalized;
  }

  void _validateNonNegative(int value, String label) {
    if (value < 0) {
      throw InventoryValidationException('$label tidak boleh negatif.');
    }
  }

  void _validateMovementSign(StockMovementType type, int delta) {
    switch (type) {
      case StockMovementType.restock:
        if (delta <= 0) {
          throw const InventoryValidationException(
            'Restock harus menambah stok (lebih dari 0).',
          );
        }
      case StockMovementType.damage:
      case StockMovementType.loss:
        if (delta >= 0) {
          throw InventoryValidationException(
            '${type == StockMovementType.damage ? 'Barang rusak' : 'Barang hilang'} '
            'mengurangi stok (harus negatif).',
          );
        }
      case StockMovementType.correction:
        if (delta == 0) {
          throw const InventoryValidationException(
            'Koreksi stok tidak boleh nol.',
          );
        }
    }
  }

  String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}
