import '../../../core/database/app_database.dart';
import '../../../core/database/reservation_queries.dart';
import '../../../core/utils/app_dates.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/models/booking_item.dart';
import '../../../shared/models/booking_status.dart';
import '../models/booking_item_input.dart';
import 'booking_calculator.dart';

export '../models/booking_item_input.dart';

class BookingValidationException implements Exception {
  const BookingValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BookingService {
  BookingService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  String get _now => _clock().toUtc().toIso8601String();

  String _today() => normalizeDate(_clock());

  /// Kode booking unik berbasis waktu lokal perangkat.
  String generateBookingCode() {
    final now = _clock();
    String two(int value) => value.toString().padLeft(2, '0');
    String three(int value) => value.toString().padLeft(3, '0');
    return 'BKG-${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}'
        '${three(now.millisecond)}';
  }

  Future<Booking> createBooking({
    required String bookingCode,
    required int customerId,
    required DateTime startDate,
    required DateTime endDate,
    required List<BookingItemInput> items,
    String? notes,
  }) async {
    final code = bookingCode.trim();
    if (code.isEmpty) {
      throw const BookingValidationException('Kode booking wajib diisi.');
    }

    final start = normalizeDate(startDate);
    final end = normalizeDate(endDate);
    if (parseDateOnly(start).isAfter(parseDateOnly(end))) {
      throw const BookingValidationException(
        'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      );
    }
    if (start.compareTo(_today()) < 0) {
      throw const BookingValidationException(
        'Tanggal mulai tidak boleh di masa lalu.',
      );
    }
    if (items.isEmpty) {
      throw const BookingValidationException(
        'Pilih minimal satu barang untuk booking.',
      );
    }

    final mergedQuantities = <int, int>{};
    for (final item in items) {
      if (item.quantity <= 0) {
        throw const BookingValidationException(
          'Jumlah setiap barang harus lebih dari nol.',
        );
      }
      mergedQuantities.update(
        item.rentalItemId,
        (value) => value + item.quantity,
        ifAbsent: () => item.quantity,
      );
    }

    final normalizedNotes = _normalizeOptional(notes);

    return _database.transaction((txn) async {
      final duplicateCode = await txn.query(
        'bookings',
        columns: <String>['id'],
        where: 'booking_code = ?',
        whereArgs: <Object?>[code],
        limit: 1,
      );
      if (duplicateCode.isNotEmpty) {
        throw const BookingValidationException(
          'Kode booking sudah digunakan. Gunakan kode lain.',
        );
      }

      final customerRows = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: <Object?>[customerId],
        limit: 1,
      );
      if (customerRows.isEmpty) {
        throw const BookingValidationException('Pelanggan tidak ditemukan.');
      }
      final customer = customerRows.single;
      if ((customer['is_active'] as int) != 1) {
        throw const BookingValidationException(
          'Pelanggan sudah diarsipkan dan tidak dapat dibuatkan booking baru.',
        );
      }

      final itemSnapshots = <_BookingItemDraft>[];
      var rentalSubtotal = 0;
      final durationDays = calculateRentalDays(startDate, endDate);

      for (final entry in mergedQuantities.entries) {
        final rows = await txn.query(
          'rental_items',
          where: 'id = ?',
          whereArgs: <Object?>[entry.key],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw BookingValidationException(
            'Barang dengan ID ${entry.key} tidak ditemukan.',
          );
        }
        final row = rows.single;
        if ((row['is_active'] as int) != 1) {
          throw BookingValidationException(
            'Barang "${row['name']}" sudah diarsipkan dan tidak dapat dipilih.',
          );
        }

        final dailyPrice = row['daily_rent_price'] as int;
        final lineSubtotal = calculateLineSubtotal(
          quantity: entry.value,
          dailyRentPrice: dailyPrice,
          rentalDays: durationDays,
        );
        rentalSubtotal += lineSubtotal;
        itemSnapshots.add(
          _BookingItemDraft(
            rentalItemId: row['id'] as int,
            itemNameSnapshot: row['name'] as String,
            dailyRentPriceSnapshot: dailyPrice,
            replacementPriceSnapshot: row['replacement_price'] as int,
            quantity: entry.value,
            lineSubtotal: lineSubtotal,
          ),
        );
      }

      final discountPercent = calculateDiscountPercent(durationDays);
      final discountAmount = calculateDiscount(
        rentalSubtotal: rentalSubtotal,
        rentalDays: durationDays,
      );
      final rentalTotal = calculateRentalTotal(
        rentalSubtotal: rentalSubtotal,
        discountAmount: discountAmount,
      );
      final depositAmount = calculateDeposit(rentalTotal);

      String? rejectionReason;
      final dates = dateStringsInclusive(startDate, endDate);
      for (final draft in itemSnapshots) {
        for (final date in dates) {
          final available = await ReservationQueries.availableStock(
            txn,
            itemId: draft.rentalItemId,
            date: date,
          );
          if (available < draft.quantity) {
            rejectionReason =
                'Stok ${draft.itemNameSnapshot} tidak cukup pada $date: '
                'tersedia $available, diminta ${draft.quantity}.';
            break;
          }
        }
        if (rejectionReason != null) {
          break;
        }
      }

      final status = rejectionReason == null
          ? BookingStatus.booked
          : BookingStatus.rejected;
      final now = _now;
      final bookingId = await txn.insert('bookings', <String, Object?>{
        'booking_code': code,
        'customer_id': customerId,
        'start_date': start,
        'end_date': end,
        'duration_days': durationDays,
        'rental_subtotal': rentalSubtotal,
        'discount_percent': discountPercent,
        'discount_amount': discountAmount,
        'rental_total': rentalTotal,
        'deposit_amount': depositAmount,
        'status': status.value,
        'rejection_reason': rejectionReason,
        'notes': normalizedNotes,
        'actual_return_date': null,
        'created_at': now,
        'updated_at': now,
      });

      for (final draft in itemSnapshots) {
        await txn.insert('booking_items', <String, Object?>{
          'booking_id': bookingId,
          'rental_item_id': draft.rentalItemId,
          'item_name_snapshot': draft.itemNameSnapshot,
          'daily_rent_price_snapshot': draft.dailyRentPriceSnapshot,
          'replacement_price_snapshot': draft.replacementPriceSnapshot,
          'quantity': draft.quantity,
          'line_subtotal': draft.lineSubtotal,
        });
      }

      return Booking(
        id: bookingId,
        bookingCode: code,
        customerId: customerId,
        startDate: start,
        endDate: end,
        durationDays: durationDays,
        rentalSubtotal: rentalSubtotal,
        discountPercent: discountPercent,
        discountAmount: discountAmount,
        rentalTotal: rentalTotal,
        depositAmount: depositAmount,
        status: status,
        rejectionReason: rejectionReason,
        notes: normalizedNotes,
        actualReturnDate: null,
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  Future<List<Booking>> getBookings({
    BookingStatus? status,
    int? customerId,
  }) async {
    final db = await _database.database;
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('status = ?');
      args.add(status.value);
    }
    if (customerId != null) {
      where.add('customer_id = ?');
      args.add(customerId);
    }
    final rows = await db.query(
      'bookings',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Booking.fromMap).toList(growable: false);
  }

  Future<Booking?> getBookingById(int bookingId) async {
    final db = await _database.database;
    final rows = await db.query(
      'bookings',
      where: 'id = ?',
      whereArgs: <Object?>[bookingId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Booking.fromMap(rows.single);
  }

  Future<List<BookingItem>> getBookingItems(int bookingId) async {
    final db = await _database.database;
    final rows = await db.query(
      'booking_items',
      where: 'booking_id = ?',
      whereArgs: <Object?>[bookingId],
      orderBy: 'id ASC',
    );
    return rows.map(BookingItem.fromMap).toList(growable: false);
  }

  Future<int> getAvailableStock(int itemId, DateTime date) async {
    final db = await _database.database;
    return ReservationQueries.availableStock(
      db,
      itemId: itemId,
      date: normalizeDate(date),
    );
  }

  /// Key = tanggal YYYY-MM-DD inklusif start..end, value = available stock.
  Future<Map<String, int>> getAvailabilityForRange(
    int itemId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final start = normalizeDate(startDate);
    final end = normalizeDate(endDate);
    if (parseDateOnly(start).isAfter(parseDateOnly(end))) {
      throw const BookingValidationException(
        'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      );
    }
    final db = await _database.database;
    final result = <String, int>{};
    for (final date in dateStringsInclusive(startDate, endDate)) {
      result[date] = await ReservationQueries.availableStock(
        db,
        itemId: itemId,
        date: date,
      );
    }
    return result;
  }

  Future<Booking> markAsOngoing(int bookingId) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        'bookings',
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const BookingValidationException('Booking tidak ditemukan.');
      }
      final booking = Booking.fromMap(rows.single);
      if (booking.status != BookingStatus.booked) {
        throw BookingValidationException(
          'Hanya booking berstatus booked yang dapat dimulai.',
        );
      }
      if (_today().compareTo(booking.startDate) < 0) {
        throw const BookingValidationException(
          'Booking belum dapat dimulai sebelum tanggal mulai sewa.',
        );
      }
      final now = _now;
      await txn.update(
        'bookings',
        <String, Object?>{
          'status': BookingStatus.ongoing.value,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
      );
      return _copyBooking(
        booking,
        status: BookingStatus.ongoing,
        updatedAt: now,
      );
    });
  }

  Future<Booking> cancelBooking(int bookingId) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        'bookings',
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const BookingValidationException('Booking tidak ditemukan.');
      }
      final booking = Booking.fromMap(rows.single);
      if (booking.status != BookingStatus.booked) {
        throw BookingValidationException(
          'Hanya booking berstatus booked yang dapat dibatalkan. '
          'Booking ongoing wajib diselesaikan lewat pengembalian.',
        );
      }
      final now = _now;
      await txn.update(
        'bookings',
        <String, Object?>{
          'status': BookingStatus.cancelled.value,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
      );
      return _copyBooking(
        booking,
        status: BookingStatus.cancelled,
        updatedAt: now,
      );
    });
  }

  /// Menghapus permanen booking berstatus `cancelled` beserta item-itemnya.
  ///
  /// Booking dengan status lain tetap disimpan untuk menjaga integritas
  /// historis dan laporan. Operasi anak (booking_items) dihapus lebih dulu
  /// di dalam transaksi agar foreign key `ON DELETE RESTRICT` tetap terpenuhi.
  Future<void> deleteCancelledBooking(int bookingId) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        'bookings',
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const BookingValidationException('Booking tidak ditemukan.');
      }
      final booking = Booking.fromMap(rows.single);
      if (booking.status != BookingStatus.cancelled) {
        throw const BookingValidationException(
          'Hanya booking berstatus cancelled yang dapat dihapus permanen.',
        );
      }

      final returnRows = await txn.query(
        'return_records',
        columns: <String>['id'],
        where: 'booking_id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (returnRows.isNotEmpty) {
        throw const BookingValidationException(
          'Booking yang memiliki catatan pengembalian tidak dapat dihapus.',
        );
      }

      final movementRows = await txn.query(
        'stock_movements',
        columns: <String>['id'],
        where: 'reference_booking_id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (movementRows.isNotEmpty) {
        throw const BookingValidationException(
          'Booking yang direferensikan riwayat pergerakan stok tidak dapat '
          'dihapus.',
        );
      }

      await txn.delete(
        'booking_items',
        where: 'booking_id = ?',
        whereArgs: <Object?>[bookingId],
      );
      await txn.delete(
        'bookings',
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
      );
    });
  }

  Booking _copyBooking(
    Booking booking, {
    required BookingStatus status,
    required String updatedAt,
  }) {
    return Booking(
      id: booking.id,
      bookingCode: booking.bookingCode,
      customerId: booking.customerId,
      startDate: booking.startDate,
      endDate: booking.endDate,
      durationDays: booking.durationDays,
      rentalSubtotal: booking.rentalSubtotal,
      discountPercent: booking.discountPercent,
      discountAmount: booking.discountAmount,
      rentalTotal: booking.rentalTotal,
      depositAmount: booking.depositAmount,
      status: status,
      rejectionReason: booking.rejectionReason,
      notes: booking.notes,
      actualReturnDate: booking.actualReturnDate,
      createdAt: booking.createdAt,
      updatedAt: updatedAt,
    );
  }

  String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}

class _BookingItemDraft {
  const _BookingItemDraft({
    required this.rentalItemId,
    required this.itemNameSnapshot,
    required this.dailyRentPriceSnapshot,
    required this.replacementPriceSnapshot,
    required this.quantity,
    required this.lineSubtotal,
  });

  final int rentalItemId;
  final String itemNameSnapshot;
  final int dailyRentPriceSnapshot;
  final int replacementPriceSnapshot;
  final int quantity;
  final int lineSubtotal;
}
