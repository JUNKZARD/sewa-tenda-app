import '../../../shared/models/booking_status.dart';

class DashboardStats {
  const DashboardStats({
    required this.activeItemTypes,
    required this.totalStockUnits,
    required this.activeCustomers,
    required this.bookedCount,
    required this.ongoingCount,
    required this.returnedCount,
    required this.monthRevenue,
  });

  const DashboardStats.zero()
    : activeItemTypes = 0,
      totalStockUnits = 0,
      activeCustomers = 0,
      bookedCount = 0,
      ongoingCount = 0,
      returnedCount = 0,
      monthRevenue = 0;

  final int activeItemTypes;
  final int totalStockUnits;
  final int activeCustomers;
  final int bookedCount;
  final int ongoingCount;
  final int returnedCount;
  final int monthRevenue;
}

class DashboardBookingItem {
  const DashboardBookingItem({
    required this.id,
    required this.bookingCode,
    required this.customerName,
    required this.startDate,
    required this.endDate,
    required this.rentalTotal,
    required this.status,
  });

  final int id;
  final String bookingCode;
  final String customerName;
  final String startDate;
  final String endDate;
  final int rentalTotal;
  final BookingStatus status;
}
