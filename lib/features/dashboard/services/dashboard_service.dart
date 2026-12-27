import '../../../core/database/app_database.dart';
import '../../../core/utils/app_dates.dart';
import '../../../shared/models/booking_status.dart';
import '../models/dashboard_models.dart';

class DashboardService {
  DashboardService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  Future<DashboardStats> getStats() async {
    final db = await _database.database;
    final itemRow = (await db.rawQuery('''
      SELECT COUNT(*) AS item_types, COALESCE(SUM(total_stock), 0) AS total_stock
      FROM rental_items
      WHERE is_active = 1
      ''')).first;
    final customerRow = (await db.rawQuery(
      'SELECT COUNT(*) AS total FROM customers WHERE is_active = 1',
    )).first;
    final bookingRows = await db.rawQuery('''
      SELECT status, COUNT(*) AS total
      FROM bookings
      GROUP BY status
      ''');
    final statusCounts = <String, int>{
      for (final row in bookingRows)
        row['status'] as String: (row['total'] as num?)?.toInt() ?? 0,
    };

    final now = _clock();
    final monthStart = normalizeDateOnly(DateTime(now.year, now.month, 1));
    final today = normalizeDateOnly(now);
    final revenueRow = (await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(b.rental_total), 0) AS rental_revenue,
        COALESCE(SUM(r.damage_penalty_total), 0) AS penalty_revenue
      FROM bookings b
      LEFT JOIN return_records r ON r.booking_id = b.id
      WHERE b.status = 'returned'
        AND b.actual_return_date IS NOT NULL
        AND b.actual_return_date >= ?
        AND b.actual_return_date <= ?
      ''',
      <Object?>[monthStart, today],
    )).first;
    final rental = (revenueRow['rental_revenue'] as num?)?.toInt() ?? 0;
    final penalty = (revenueRow['penalty_revenue'] as num?)?.toInt() ?? 0;

    return DashboardStats(
      activeItemTypes: (itemRow['item_types'] as num?)?.toInt() ?? 0,
      totalStockUnits: (itemRow['total_stock'] as num?)?.toInt() ?? 0,
      activeCustomers: (customerRow['total'] as num?)?.toInt() ?? 0,
      bookedCount: statusCounts[BookingStatus.booked.value] ?? 0,
      ongoingCount: statusCounts[BookingStatus.ongoing.value] ?? 0,
      returnedCount: statusCounts[BookingStatus.returned.value] ?? 0,
      monthRevenue: rental + penalty,
    );
  }

  Future<List<DashboardBookingItem>> getRecentBookings({int limit = 5}) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        b.id,
        b.booking_code,
        b.start_date,
        b.end_date,
        b.rental_total,
        b.status,
        c.name AS customer_name
      FROM bookings b
      INNER JOIN customers c ON c.id = b.customer_id
      ORDER BY b.created_at DESC, b.id DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (row) => DashboardBookingItem(
            id: row['id'] as int,
            bookingCode: row['booking_code'] as String,
            customerName: row['customer_name'] as String,
            startDate: row['start_date'] as String,
            endDate: row['end_date'] as String,
            rentalTotal: (row['rental_total'] as num?)?.toInt() ?? 0,
            status: BookingStatus.fromValue(row['status'] as String),
          ),
        )
        .toList(growable: false);
  }
}
