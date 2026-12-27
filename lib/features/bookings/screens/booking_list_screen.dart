import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/models/booking_status.dart';
import '../../customers/providers/customer_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/booking_providers.dart';
import '../services/booking_service.dart';
import '../widgets/booking_status_badge.dart';
import 'booking_detail_screen.dart';
import 'booking_form_screen.dart';

class BookingListScreen extends ConsumerStatefulWidget {
  const BookingListScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  ConsumerState<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends ConsumerState<BookingListScreen> {
  Future<void> _openCreate() async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const BookingFormScreen()),
    );
    if (saved == true && mounted) {
      ref.invalidate(bookingListProvider);
    }
  }

  Future<void> _openDetail(int id) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(bookingId: id),
      ),
    );
    if (mounted) {
      ref.invalidate(bookingListProvider);
    }
  }

  Future<void> _deleteBooking(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus booking?'),
        content: Text(
          'Booking ${booking.bookingCode} yang sudah dibatalkan akan dihapus '
          'permanen beserta daftar barangnya. Tindakan ini tidak dapat '
          'dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('booking-delete-list-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await ref
          .read(bookingServiceProvider)
          .deleteCancelledBooking(booking.id!);
      if (!mounted) {
        return;
      }
      ref.invalidate(bookingListProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking berhasil dihapus.')),
      );
    } on BookingValidationException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus booking: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(bookingStatusFilterProvider);
    final bookingsAsync = ref.watch(bookingListProvider);
    final notifier = ref.read(bookingStatusFilterProvider.notifier);

    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: const Text('Booking')) : null,
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('booking-add-fab'),
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Buat Booking'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              children: [
                _FilterChip(
                  key: const ValueKey('booking-filter-all'),
                  label: 'Semua',
                  selected: filter == null,
                  onTap: () => notifier.setStatus(null),
                ),
                for (final status in BookingStatus.values) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    key: ValueKey('booking-filter-${status.value}'),
                    label: bookingStatusLabel(status),
                    selected: filter == status,
                    onTap: () => notifier.setStatus(status),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: bookingsAsync.when(
              loading: () => const AppLoadingView(message: 'Memuat booking...'),
              error: (error, _) => AppErrorView(
                message: 'Gagal memuat booking: $error',
                onRetry: () => ref.invalidate(bookingListProvider),
              ),
              data: (bookings) {
                if (bookings.isEmpty) {
                  return AppEmptyView(
                    title: filter == null
                        ? 'Belum ada booking'
                        : 'Tidak ada booking dengan status ini',
                    description: filter == null
                        ? 'Buat booking baru untuk mencatat penyewaan barang.'
                        : 'Coba pilih filter status lain.',
                    icon: Icons.event_available_outlined,
                    action: filter == null
                        ? FilledButton.icon(
                            onPressed: _openCreate,
                            icon: const Icon(Icons.add),
                            label: const Text('Buat Booking'),
                          )
                        : OutlinedButton(
                            onPressed: () => notifier.setStatus(null),
                            child: const Text('Lihat Semua'),
                          ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(bookingListProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      final booking = bookings[index];
                      return _BookingCard(
                        booking: booking,
                        onTap: () => _openDetail(booking.id!),
                        onDelete: booking.status == BookingStatus.cancelled
                            ? () => _deleteBooking(booking)
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({
    required this.booking,
    required this.onTap,
    this.onDelete,
  });

  final Booking booking;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final customerAsync = ref.watch(customerItemProvider(booking.customerId));
    final customerName = customerAsync.value?.name ?? 'Pelanggan';

    return Card(
      key: ValueKey('booking-card-${booking.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.bookingCode,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  BookingStatusBadge(status: booking.status, compact: true),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(customerName)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.date_range_outlined,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${formatDateIdFromIso(booking.startDate)} – '
                      '${formatDateIdFromIso(booking.endDate)} '
                      '(${booking.durationDays} hari)',
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Sewa', style: theme.textTheme.bodySmall),
                        Text(
                          formatRupiah(booking.rentalTotal),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Deposit', style: theme.textTheme.bodySmall),
                      Text(
                        formatRupiah(booking.depositAmount),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (booking.status == BookingStatus.rejected &&
                  booking.rejectionReason != null) ...[
                const SizedBox(height: 8),
                Text(
                  booking.rejectionReason!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              if (onDelete != null) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: ValueKey('booking-delete-list-${booking.id}'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus Booking'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
