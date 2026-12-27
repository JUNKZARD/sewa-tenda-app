import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/shared/models/booking.dart';
import 'package:event_rental_app/shared/models/booking_item.dart';
import 'package:event_rental_app/shared/models/return_item.dart';
import 'package:event_rental_app/shared/models/return_record.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/return_service.dart';

final returnServiceProvider = Provider<ReturnService>((ref) {
  return ReturnService(ref.watch(databaseProvider));
});

final returnableBookingsProvider = FutureProvider.autoDispose<List<Booking>>((
  ref,
) async {
  return ref.watch(returnServiceProvider).getReturnableBookings();
});

final returnedBookingsProvider = FutureProvider.autoDispose<List<Booking>>((
  ref,
) async {
  return ref.watch(returnServiceProvider).getReturnedBookings();
});

final returnRecordProvider = FutureProvider.autoDispose
    .family<ReturnRecord?, int>((ref, bookingId) async {
      return ref.watch(returnServiceProvider).getReturnByBookingId(bookingId);
    });

final returnItemsProvider = FutureProvider.autoDispose
    .family<List<ReturnItem>, int>((ref, returnRecordId) async {
      return ref.watch(returnServiceProvider).getReturnItems(returnRecordId);
    });

final returnBookingItemsProvider = FutureProvider.autoDispose
    .family<List<BookingItem>, int>((ref, bookingId) async {
      return ref.watch(returnServiceProvider).getBookingItems(bookingId);
    });

final stockConflictWarningsProvider = FutureProvider.autoDispose
    .family<List<String>, int>((ref, bookingId) async {
      return ref
          .watch(returnServiceProvider)
          .getStockConflictWarnings(bookingId);
    });
