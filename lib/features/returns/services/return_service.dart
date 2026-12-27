import '../../../core/database/app_database.dart';
import '../../../core/database/reservation_queries.dart';
import '../../../core/utils/app_dates.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/models/booking_item.dart';
import '../../../shared/models/booking_status.dart';
import '../../../shared/models/return_item.dart';
import '../../../shared/models/return_record.dart';
import '../models/return_item_input.dart';

export '../models/return_item_input.dart';

class ReturnValidationException implements Exception {
  const ReturnValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ReturnService {
  ReturnService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  String get _now => _clock().toUtc().toIso8601String();

  Future<ReturnRecord> completeReturn({
    required int bookingId,
    required DateTime actualReturnDate,
    required List<ReturnItemInput> items,
    String? notes,
  }) async {
    final normalizedReturnDate = normalizeDateOnly(actualReturnDate);
    final normalizedNotes = _normalizeOptional(notes);

    return _database.transaction((txn) async {
      final bookingRows = await txn.query(
        'bookings',
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (bookingRows.isEmpty) {
        throw const ReturnValidationException('Booking tidak ditemukan.');
      }
      final booking = Booking.fromMap(bookingRows.single);
      if (booking.status != BookingStatus.ongoing) {
        throw ReturnValidationException(
          'Pengembalian hanya dapat diproses untuk booking berstatus '
          'sedang disewa (ongoing). Status saat ini: ${booking.status.value}.',
        );
      }
      if (normalizedReturnDate.compareTo(booking.startDate) < 0) {
        throw const ReturnValidationException(
          'Tanggal pengembalian tidak boleh sebelum tanggal mulai sewa.',
        );
      }

      final existingReturn = await txn.query(
        'return_records',
        columns: <String>['id'],
        where: 'booking_id = ?',
        whereArgs: <Object?>[bookingId],
        limit: 1,
      );
      if (existingReturn.isNotEmpty) {
        throw const ReturnValidationException(
          'Booking ini sudah memiliki catatan pengembalian final.',
        );
      }

      final bookingItemRows = await txn.query(
        'booking_items',
        where: 'booking_id = ?',
        whereArgs: <Object?>[bookingId],
        orderBy: 'id ASC',
      );
      final bookingItems = bookingItemRows
          .map(BookingItem.fromMap)
          .toList(growable: false);
      if (bookingItems.isEmpty) {
        throw const ReturnValidationException(
          'Booking tidak memiliki barang yang dapat dikembalikan.',
        );
      }
      if (items.isEmpty) {
        throw const ReturnValidationException(
          'Detail pengembalian barang wajib diisi.',
        );
      }

      final inputByBookingItemId = <int, ReturnItemInput>{};
      for (final item in items) {
        if (inputByBookingItemId.containsKey(item.bookingItemId)) {
          throw const ReturnValidationException(
            'Terdapat barang pengembalian yang duplikat.',
          );
        }
        inputByBookingItemId[item.bookingItemId] = item;
      }

      final knownIds = bookingItems
          .map((item) => item.id)
          .whereType<int>()
          .toSet();
      for (final id in inputByBookingItemId.keys) {
        if (!knownIds.contains(id)) {
          throw const ReturnValidationException(
            'Terdapat barang pengembalian yang bukan milik booking ini.',
          );
        }
      }
      if (inputByBookingItemId.length != bookingItems.length) {
        throw const ReturnValidationException(
          'Setiap barang booking wajib memiliki detail pengembalian.',
        );
      }

      var damagePenaltyTotal = 0;
      final drafts = <_ReturnItemDraft>[];

      for (final bookingItem in bookingItems) {
        final input = inputByBookingItemId[bookingItem.id]!;
        if (input.goodQuantity < 0 ||
            input.damagedQuantity < 0 ||
            input.lostQuantity < 0) {
          throw ReturnValidationException(
            'Kuantitas pengembalian ${bookingItem.itemNameSnapshot} '
            'tidak boleh negatif.',
          );
        }
        final total =
            input.goodQuantity + input.damagedQuantity + input.lostQuantity;
        if (total != bookingItem.quantity) {
          throw ReturnValidationException(
            'Jumlah baik + rusak + hilang untuk '
            '${bookingItem.itemNameSnapshot} harus sama dengan '
            '${bookingItem.quantity} unit (saat ini $total).',
          );
        }

        final penaltyAmount =
            (input.damagedQuantity + input.lostQuantity) *
            bookingItem.replacementPriceSnapshot;
        damagePenaltyTotal += penaltyAmount;
        drafts.add(
          _ReturnItemDraft(
            bookingItemId: bookingItem.id!,
            rentalItemId: bookingItem.rentalItemId,
            itemName: bookingItem.itemNameSnapshot,
            goodQuantity: input.goodQuantity,
            damagedQuantity: input.damagedQuantity,
            lostQuantity: input.lostQuantity,
            replacementPriceSnapshot: bookingItem.replacementPriceSnapshot,
            penaltyAmount: penaltyAmount,
          ),
        );
      }

      final now = _now;
      final returnRecordId = await txn
          .insert('return_records', <String, Object?>{
            'booking_id': bookingId,
            'actual_return_date': normalizedReturnDate,
            'damage_penalty_total': damagePenaltyTotal,
            'notes': normalizedNotes,
            'created_at': now,
          });

      for (final draft in drafts) {
        await txn.insert('return_items', <String, Object?>{
          'return_record_id': returnRecordId,
          'booking_item_id': draft.bookingItemId,
          'good_quantity': draft.goodQuantity,
          'damaged_quantity': draft.damagedQuantity,
          'lost_quantity': draft.lostQuantity,
          'replacement_price_snapshot': draft.replacementPriceSnapshot,
          'penalty_amount': draft.penaltyAmount,
        });

        final stockReduction = draft.damagedQuantity + draft.lostQuantity;
        if (stockReduction > 0) {
          final affected = await txn.rawUpdate(
            'UPDATE rental_items '
            'SET total_stock = total_stock - ?, updated_at = ? '
            'WHERE id = ? AND total_stock >= ?',
            <Object?>[stockReduction, now, draft.rentalItemId, stockReduction],
          );
          if (affected == 0) {
            throw ReturnValidationException(
              'Stok ${draft.itemName} tidak mencukupi untuk dikurangi '
              '$stockReduction unit akibat kerusakan/kehilangan.',
            );
          }
        }

        if (draft.damagedQuantity > 0) {
          await txn.insert('stock_movements', <String, Object?>{
            'rental_item_id': draft.rentalItemId,
            'movement_type': 'damage',
            'quantity_delta': -draft.damagedQuantity,
            'reference_booking_id': bookingId,
            'notes': 'Barang rusak pada pengembalian ${booking.bookingCode}',
            'created_at': now,
          });
        }
        if (draft.lostQuantity > 0) {
          await txn.insert('stock_movements', <String, Object?>{
            'rental_item_id': draft.rentalItemId,
            'movement_type': 'loss',
            'quantity_delta': -draft.lostQuantity,
            'reference_booking_id': bookingId,
            'notes': 'Barang hilang pada pengembalian ${booking.bookingCode}',
            'created_at': now,
          });
        }
      }

      await txn.update(
        'bookings',
        <String, Object?>{
          'status': BookingStatus.returned.value,
          'actual_return_date': normalizedReturnDate,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: <Object?>[bookingId],
      );

      return ReturnRecord(
        id: returnRecordId,
        bookingId: bookingId,
        actualReturnDate: normalizedReturnDate,
        damagePenaltyTotal: damagePenaltyTotal,
        notes: normalizedNotes,
        createdAt: now,
      );
    });
  }

  Future<ReturnRecord?> getReturnByBookingId(int bookingId) async {
    final db = await _database.database;
    final rows = await db.query(
      'return_records',
      where: 'booking_id = ?',
      whereArgs: <Object?>[bookingId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ReturnRecord.fromMap(rows.single);
  }

  Future<List<ReturnItem>> getReturnItems(int returnRecordId) async {
    final db = await _database.database;
    final rows = await db.query(
      'return_items',
      where: 'return_record_id = ?',
      whereArgs: <Object?>[returnRecordId],
      orderBy: 'id ASC',
    );
    return rows.map(ReturnItem.fromMap).toList(growable: false);
  }

  /// Booking berstatus ongoing yang belum memiliki return record.
  Future<List<Booking>> getReturnableBookings() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT b.*
      FROM bookings b
      LEFT JOIN return_records r ON r.booking_id = b.id
      WHERE b.status = 'ongoing' AND r.id IS NULL
      ORDER BY b.start_date ASC, b.id ASC
      ''');
    return rows.map(Booking.fromMap).toList(growable: false);
  }

  /// Riwayat booking yang sudah selesai dikembalikan.
  Future<List<Booking>> getReturnedBookings() async {
    final db = await _database.database;
    final rows = await db.query(
      'bookings',
      where: 'status = ?',
      whereArgs: <Object?>[BookingStatus.returned.value],
      orderBy: 'actual_return_date DESC, id DESC',
    );
    return rows.map(Booking.fromMap).toList(growable: false);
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

  /// Peringatan konflik stok untuk booking mendatang setelah pengurangan
  /// stok akibat barang rusak/hilang. Tidak mengubah booking lain.
  Future<List<String>> getStockConflictWarnings(int bookingId) async {
    final db = await _database.database;
    final returnRows = await db.query(
      'return_records',
      where: 'booking_id = ?',
      whereArgs: <Object?>[bookingId],
      limit: 1,
    );
    if (returnRows.isEmpty) {
      return const <String>[];
    }
    final returnId = returnRows.single['id'] as int;

    final reducedRows = await db.rawQuery(
      '''
      SELECT bi.rental_item_id AS rental_item_id,
             ri.name AS item_name,
             ri.total_stock AS total_stock,
             SUM(rii.damaged_quantity + rii.lost_quantity) AS reduced
      FROM return_items rii
      INNER JOIN booking_items bi ON bi.id = rii.booking_item_id
      INNER JOIN rental_items ri ON ri.id = bi.rental_item_id
      WHERE rii.return_record_id = ?
      GROUP BY bi.rental_item_id
      HAVING reduced > 0
      ''',
      <Object?>[returnId],
    );

    final warnings = <String>[];
    final today = normalizeDateOnly(_clock());
    for (final row in reducedRows) {
      final itemId = row['rental_item_id'] as int;
      final itemName = row['item_name'] as String;
      final totalStock = row['total_stock'] as int;
      final dateRows = await db.rawQuery(
        '''
        SELECT start_date, end_date
        FROM bookings
        WHERE status IN ('booked', 'ongoing')
          AND id <> ?
          AND end_date >= ?
        ORDER BY start_date ASC
        ''',
        <Object?>[bookingId, today],
      );
      String? conflictDate;
      var conflictReserved = 0;
      for (final dateRow in dateRows) {
        final start = dateRow['start_date'] as String;
        final end = dateRow['end_date'] as String;
        final from = laterDate(start, today);
        for (final date in dateStringsInclusive(
          parseDateOnly(from),
          parseDateOnly(end),
        )) {
          final reserved = await ReservationQueries.reservedQuantity(
            db,
            itemId: itemId,
            date: date,
          );
          if (reserved > totalStock) {
            conflictDate = date;
            conflictReserved = reserved;
            break;
          }
        }
        if (conflictDate != null) {
          break;
        }
      }
      if (conflictDate != null) {
        warnings.add(
          'Stok $itemName tersisa $totalStock, tetapi booking mendatang '
          'pada $conflictDate membutuhkan $conflictReserved unit. '
          'Segera tindak lanjuti konflik stok ini.',
        );
      }
    }
    return warnings;
  }

  String laterDate(String a, String b) => a.compareTo(b) >= 0 ? a : b;

  String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}

class _ReturnItemDraft {
  const _ReturnItemDraft({
    required this.bookingItemId,
    required this.rentalItemId,
    required this.itemName,
    required this.goodQuantity,
    required this.damagedQuantity,
    required this.lostQuantity,
    required this.replacementPriceSnapshot,
    required this.penaltyAmount,
  });

  final int bookingItemId;
  final int rentalItemId;
  final String itemName;
  final int goodQuantity;
  final int damagedQuantity;
  final int lostQuantity;
  final int replacementPriceSnapshot;
  final int penaltyAmount;
}
