import '../../../core/database/app_database.dart';
import '../../../core/utils/app_dates.dart';
import '../models/report_models.dart';

class ReportValidationException implements Exception {
  const ReportValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ReportService {
  ReportService(this._database);

  final AppDatabase _database;

  String _normalizeRange(DateTime startDate, DateTime endDate) {
    final start = normalizeDateOnly(startDate);
    final end = normalizeDateOnly(endDate);
    if (start.compareTo(end) > 0) {
      throw const ReportValidationException(
        'Tanggal mulai laporan tidak boleh setelah tanggal akhir.',
      );
    }
    return '$start|$end';
  }

  Future<RevenueSummary> getRevenueSummary(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final range = _normalizeRange(startDate, endDate);
    final parts = range.split('|');
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(b.rental_total), 0) AS rental_revenue,
        COALESCE(SUM(r.damage_penalty_total), 0) AS penalty_revenue,
        COUNT(b.id) AS returned_count
      FROM bookings b
      LEFT JOIN return_records r ON r.booking_id = b.id
      WHERE b.status = 'returned'
        AND b.actual_return_date IS NOT NULL
        AND b.actual_return_date >= ?
        AND b.actual_return_date <= ?
      ''',
      <Object?>[parts[0], parts[1]],
    );
    final row = rows.first;
    final rental = (row['rental_revenue'] as num?)?.toInt() ?? 0;
    final penalty = (row['penalty_revenue'] as num?)?.toInt() ?? 0;
    final count = (row['returned_count'] as num?)?.toInt() ?? 0;
    return RevenueSummary(
      rentalRevenue: rental,
      penaltyRevenue: penalty,
      totalRevenue: rental + penalty,
      returnedBookingCount: count,
    );
  }

  Future<List<RevenueSeriesPoint>> getRevenueSeries(
    DateTime startDate,
    DateTime endDate,
    ReportGroupBy groupBy,
  ) async {
    final range = _normalizeRange(startDate, endDate);
    final parts = range.split('|');
    final db = await _database.database;

    final periodKeyExpression = groupBy == ReportGroupBy.daily
        ? 'b.actual_return_date'
        : "substr(b.actual_return_date, 1, 7)";
    final rows = await db.rawQuery(
      '''
      SELECT
        $periodKeyExpression AS period_key,
        COALESCE(SUM(b.rental_total), 0) AS rental_revenue,
        COALESCE(SUM(COALESCE(r.damage_penalty_total, 0)), 0) AS penalty_revenue
      FROM bookings b
      LEFT JOIN return_records r ON r.booking_id = b.id
      WHERE b.status = 'returned'
        AND b.actual_return_date IS NOT NULL
        AND b.actual_return_date >= ?
        AND b.actual_return_date <= ?
      GROUP BY period_key
      ORDER BY period_key ASC
      ''',
      <Object?>[parts[0], parts[1]],
    );

    return rows
        .map((row) {
          final key = row['period_key'] as String;
          final rental = (row['rental_revenue'] as num?)?.toInt() ?? 0;
          final penalty = (row['penalty_revenue'] as num?)?.toInt() ?? 0;
          return RevenueSeriesPoint(
            periodKey: key,
            label: _labelFor(key, groupBy),
            rentalRevenue: rental,
            penaltyRevenue: penalty,
            totalRevenue: rental + penalty,
          );
        })
        .toList(growable: false);
  }

  Future<List<PopularItemReport>> getMostRentedItems(
    DateTime startDate,
    DateTime endDate, {
    int limit = 10,
  }) async {
    final range = _normalizeRange(startDate, endDate);
    final parts = range.split('|');
    if (limit < 1) {
      throw const ReportValidationException('Batas jumlah item minimal 1.');
    }
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        bi.rental_item_id AS rental_item_id,
        COALESCE(ri.name, MAX(bi.item_name_snapshot)) AS item_name,
        SUM(bi.quantity) AS total_quantity
      FROM booking_items bi
      INNER JOIN bookings b ON b.id = bi.booking_id
      LEFT JOIN rental_items ri ON ri.id = bi.rental_item_id
      WHERE b.status = 'returned'
        AND b.actual_return_date IS NOT NULL
        AND b.actual_return_date >= ?
        AND b.actual_return_date <= ?
      GROUP BY bi.rental_item_id
      ORDER BY total_quantity DESC, item_name ASC
      LIMIT ?
      ''',
      <Object?>[parts[0], parts[1], limit],
    );
    return rows
        .map(
          (row) => PopularItemReport(
            rentalItemId: row['rental_item_id'] as int,
            itemName: row['item_name'] as String? ?? 'Barang',
            totalQuantity: (row['total_quantity'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList(growable: false);
  }

  String _labelFor(String periodKey, ReportGroupBy groupBy) {
    if (groupBy == ReportGroupBy.daily) {
      try {
        final date = parseDateOnly(periodKey);
        return formatDayMonthId(date);
      } on Object {
        return periodKey;
      }
    }
    final parts = periodKey.split('-');
    if (parts.length == 2) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      if (year != null && month != null && month >= 1 && month <= 12) {
        return formatMonthYearId(DateTime(year, month, 1));
      }
    }
    return periodKey;
  }
}
