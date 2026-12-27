import 'package:sqflite/sqflite.dart';

/// Query ketersediaan stok berbasis reservasi tanggal.
///
/// Dipakai bersama oleh modul Booking dan Returns agar aturan reservasi
/// tidak diduplikasi di beberapa tempat.
abstract final class ReservationQueries {
  static Future<int> reservedQuantity(
    DatabaseExecutor executor, {
    required int itemId,
    required String date,
  }) async {
    final rows = await executor.rawQuery(
      '''
      SELECT COALESCE(SUM(bi.quantity), 0) AS reserved
      FROM booking_items bi
      INNER JOIN bookings b ON b.id = bi.booking_id
      WHERE bi.rental_item_id = ?
        AND (
          (b.status = 'booked' AND b.start_date <= ? AND b.end_date >= ?)
          OR (
            b.status = 'ongoing'
            AND b.start_date <= ?
            AND (b.actual_return_date IS NULL OR b.actual_return_date >= ?)
          )
          OR (
            b.status = 'returned'
            AND b.actual_return_date IS NOT NULL
            AND b.start_date <= ?
            AND b.actual_return_date >= ?
          )
        )
      ''',
      <Object?>[itemId, date, date, date, date, date, date],
    );
    return (rows.first['reserved'] as num?)?.toInt() ?? 0;
  }

  static Future<int> availableStock(
    DatabaseExecutor executor, {
    required int itemId,
    required String date,
  }) async {
    final rows = await executor.query(
      'rental_items',
      columns: <String>['total_stock'],
      where: 'id = ?',
      whereArgs: <Object?>[itemId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 0;
    }
    final totalStock = rows.first['total_stock'] as int;
    final reserved = await reservedQuantity(
      executor,
      itemId: itemId,
      date: date,
    );
    final available = totalStock - reserved;
    return available < 0 ? 0 : available;
  }

  static Future<int> totalStock(
    DatabaseExecutor executor, {
    required int itemId,
  }) async {
    final rows = await executor.query(
      'rental_items',
      columns: <String>['total_stock'],
      where: 'id = ?',
      whereArgs: <Object?>[itemId],
      limit: 1,
    );
    return rows.isEmpty ? 0 : rows.first['total_stock'] as int;
  }
}
