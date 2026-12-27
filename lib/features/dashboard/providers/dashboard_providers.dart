import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard_models.dart';
import '../services/dashboard_service.dart';

final dashboardServiceProvider = Provider<DashboardService>((ref) {
  return DashboardService(ref.watch(databaseProvider));
});

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>((
  ref,
) async {
  return ref.watch(dashboardServiceProvider).getStats();
});

final dashboardRecentBookingsProvider =
    FutureProvider.autoDispose<List<DashboardBookingItem>>((ref) async {
      return ref.watch(dashboardServiceProvider).getRecentBookings();
    });
