import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/shared/models/booking.dart';
import 'package:event_rental_app/shared/models/booking_item.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
import 'package:event_rental_app/shared/models/customer.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../customers/providers/customer_providers.dart';
import '../../inventory/providers/inventory_providers.dart';
import '../services/booking_service.dart';

final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(ref.watch(databaseProvider));
});

class BookingStatusFilterNotifier extends Notifier<BookingStatus?> {
  @override
  BookingStatus? build() => null;

  void setStatus(BookingStatus? status) {
    state = status;
  }
}

final bookingStatusFilterProvider =
    NotifierProvider<BookingStatusFilterNotifier, BookingStatus?>(
      BookingStatusFilterNotifier.new,
    );

final bookingListProvider = FutureProvider.autoDispose<List<Booking>>((
  ref,
) async {
  final status = ref.watch(bookingStatusFilterProvider);
  final service = ref.watch(bookingServiceProvider);
  return service.getBookings(status: status);
});

final bookingDetailProvider = FutureProvider.autoDispose.family<Booking?, int>((
  ref,
  id,
) async {
  final service = ref.watch(bookingServiceProvider);
  return service.getBookingById(id);
});

final bookingItemsProvider = FutureProvider.autoDispose
    .family<List<BookingItem>, int>((ref, bookingId) async {
      final service = ref.watch(bookingServiceProvider);
      return service.getBookingItems(bookingId);
    });

final customerBookingsProvider = FutureProvider.autoDispose
    .family<List<Booking>, int>((ref, customerId) async {
      final service = ref.watch(bookingServiceProvider);
      return service.getBookings(customerId: customerId);
    });

/// Pelanggan aktif untuk form booking.
final bookingCustomersProvider = FutureProvider.autoDispose<List<Customer>>((
  ref,
) async {
  final service = ref.watch(customerServiceProvider);
  return service.getCustomers(isActive: true);
});

/// Barang aktif untuk form booking.
final bookingCatalogProvider = FutureProvider.autoDispose<List<RentalItem>>((
  ref,
) async {
  final service = ref.watch(inventoryServiceProvider);
  return service.getRentalItems(isActive: true);
});

typedef BookingAvailabilityQuery = ({int itemId, DateTime date});

final bookingAvailabilityProvider = FutureProvider.autoDispose
    .family<int, BookingAvailabilityQuery>((ref, query) async {
      final service = ref.watch(bookingServiceProvider);
      return service.getAvailableStock(query.itemId, query.date);
    });

typedef BookingRangeAvailabilityQuery = ({
  int itemId,
  DateTime startDate,
  DateTime endDate,
});

final bookingRangeAvailabilityProvider = FutureProvider.autoDispose
    .family<Map<String, int>, BookingRangeAvailabilityQuery>((
      ref,
      query,
    ) async {
      final service = ref.watch(bookingServiceProvider);
      return service.getAvailabilityForRange(
        query.itemId,
        query.startDate,
        query.endDate,
      );
    });
