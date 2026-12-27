enum ReportGroupBy { daily, monthly }

class RevenueSummary {
  const RevenueSummary({
    required this.rentalRevenue,
    required this.penaltyRevenue,
    required this.totalRevenue,
    required this.returnedBookingCount,
  });

  const RevenueSummary.zero()
    : rentalRevenue = 0,
      penaltyRevenue = 0,
      totalRevenue = 0,
      returnedBookingCount = 0;

  final int rentalRevenue;
  final int penaltyRevenue;
  final int totalRevenue;
  final int returnedBookingCount;
}

class RevenueSeriesPoint {
  const RevenueSeriesPoint({
    required this.periodKey,
    required this.label,
    required this.rentalRevenue,
    required this.penaltyRevenue,
    required this.totalRevenue,
  });

  final String periodKey;
  final String label;
  final int rentalRevenue;
  final int penaltyRevenue;
  final int totalRevenue;
}

class PopularItemReport {
  const PopularItemReport({
    required this.rentalItemId,
    required this.itemName,
    required this.totalQuantity,
  });

  final int rentalItemId;
  final String itemName;
  final int totalQuantity;
}
