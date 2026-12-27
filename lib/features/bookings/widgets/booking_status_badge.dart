import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/booking_status.dart';

String bookingStatusLabel(BookingStatus status) {
  return switch (status) {
    BookingStatus.booked => 'Booked',
    BookingStatus.ongoing => 'Sedang Disewa',
    BookingStatus.returned => 'Selesai',
    BookingStatus.cancelled => 'Dibatalkan',
    BookingStatus.rejected => 'Ditolak',
  };
}

Color bookingStatusColor(BookingStatus status) {
  return switch (status) {
    BookingStatus.booked => AppColors.secondary,
    BookingStatus.ongoing => AppColors.warning,
    BookingStatus.returned => AppColors.success,
    BookingStatus.cancelled => AppColors.textSecondary,
    BookingStatus.rejected => AppColors.error,
  };
}

class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final BookingStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = bookingStatusColor(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        bookingStatusLabel(status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
