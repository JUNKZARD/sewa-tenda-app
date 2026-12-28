import 'package:event_rental_app/core/database/app_database.dart';
import 'package:event_rental_app/shared/models/customer.dart';

class CustomerValidationException implements Exception {
  const CustomerValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CustomerService {
  CustomerService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  String get _now => _clock().toUtc().toIso8601String();

  Future<Customer> createCustomer({
    required String name,
    required String phone,
    String? address,
    String? notes,
  }) async {
    final normalizedName = _validateName(name);
    final normalizedPhone = _validatePhone(phone);

    final now = _now;
    final customer = Customer(
      name: normalizedName,
      phone: normalizedPhone,
      address: _normalizeOptional(address),
      notes: _normalizeOptional(notes),
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _database.database;
    final id = await db.insert('customers', customer.toMap());

    return Customer(
      id: id,
      name: customer.name,
      phone: customer.phone,
      address: customer.address,
      notes: customer.notes,
      isActive: customer.isActive,
      createdAt: customer.createdAt,
      updatedAt: customer.updatedAt,
    );
  }

  Future<List<Customer>> getCustomers({String? query, bool? isActive}) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];

    final search = query?.trim();
    if (search != null && search.isNotEmpty) {
      final pattern = '%$search%';
      where.add(
        "(name LIKE ? OR phone LIKE ? OR COALESCE(address, '') LIKE ? "
        "OR COALESCE(notes, '') LIKE ?)",
      );
      args.addAll(<Object?>[pattern, pattern, pattern, pattern]);
    }

    if (isActive != null) {
      where.add('is_active = ?');
      args.add(isActive ? 1 : 0);
    }

    final rows = await db.query(
      'customers',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'is_active DESC, name COLLATE NOCASE ASC',
    );
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getCustomerById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Customer.fromMap(rows.single);
  }

  Future<Customer> updateCustomer({
    required int id,
    required String name,
    required String phone,
    String? address,
    String? notes,
  }) async {
    final normalizedName = _validateName(name);
    final normalizedPhone = _validatePhone(phone);

    final existing = await getCustomerById(id);
    if (existing == null) {
      throw const CustomerValidationException('Pelanggan tidak ditemukan.');
    }

    final updated = Customer(
      id: existing.id,
      name: normalizedName,
      phone: normalizedPhone,
      address: _normalizeOptional(address),
      notes: _normalizeOptional(notes),
      isActive: existing.isActive,
      createdAt: existing.createdAt,
      updatedAt: _now,
    );

    final db = await _database.database;
    await db.update(
      'customers',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return updated;
  }

  Future<Customer> archiveCustomer(int id) async {
    final existing = await getCustomerById(id);
    if (existing == null) {
      throw const CustomerValidationException('Pelanggan tidak ditemukan.');
    }
    if (!existing.isActive) {
      return existing;
    }

    final updated = Customer(
      id: existing.id,
      name: existing.name,
      phone: existing.phone,
      address: existing.address,
      notes: existing.notes,
      isActive: false,
      createdAt: existing.createdAt,
      updatedAt: _now,
    );

    final db = await _database.database;
    await db.update(
      'customers',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return updated;
  }

  /// Menghapus permanen pelanggan yang belum memiliki riwayat booking.
  ///
  /// Pelanggan dengan booking harus diarsipkan agar data historis dan laporan
  /// tetap utuh.
  Future<void> deleteCustomer(int id) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        'customers',
        columns: <String>['id'],
        where: 'id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const CustomerValidationException('Pelanggan tidak ditemukan.');
      }

      final bookingRows = await txn.query(
        'bookings',
        columns: <String>['id'],
        where: 'customer_id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (bookingRows.isNotEmpty) {
        throw const CustomerValidationException(
          'Pelanggan tidak dapat dihapus permanen karena memiliki riwayat '
          'booking. Gunakan Arsipkan agar riwayat tetap tersimpan.',
        );
      }

      await txn.delete('customers', where: 'id = ?', whereArgs: <Object?>[id]);
    });
  }

  String _validateName(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      throw const CustomerValidationException('Nama pelanggan wajib diisi.');
    }
    return normalized;
  }

  String _validatePhone(String phone) {
    final normalized = phone.trim();
    if (normalized.isEmpty) {
      throw const CustomerValidationException(
        'Nomor telepon pelanggan wajib diisi.',
      );
    }
    return normalized;
  }

  String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}
