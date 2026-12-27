import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/models/booking_item.dart';
import '../../../shared/models/booking_status.dart';
import '../../customers/providers/customer_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../returns/providers/return_providers.dart';
import '../providers/booking_providers.dart';
import '../services/booking_service.dart';
import '../widgets/booking_price_summary.dart';
import '../widgets/booking_status_badge.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  bool _isProcessing = false;

  void _invalidate() {
    ref.invalidate(bookingDetailProvider(widget.bookingId));
    ref.invalidate(bookingListProvider);
    ref.invalidate(returnableBookingsProvider);
    ref.invalidate(dashboardStatsProvider);
    ref.invalidate(dashboardRecentBookingsProvider);
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startRental(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mulai sewa?'),
        content: Text(
          'Serahkan barang untuk booking ${booking.bookingCode} dan tandai '
          'sebagai sedang disewa?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('booking-start-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Mulai Sewa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _runAction(() async {
      await ref.read(bookingServiceProvider).markAsOngoing(widget.bookingId);
      _showMessage('Booking ditandai sedang disewa.');
    });
  }

  Future<void> _cancelBooking(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan booking?'),
        content: Text(
          'Booking ${booking.bookingCode} akan dibatalkan dan stok yang '
          'ditahan pada tanggal sewa akan dilepas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            key: const ValueKey('booking-cancel-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Batalkan Booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _runAction(() async {
      await ref.read(bookingServiceProvider).cancelBooking(widget.bookingId);
      _showMessage('Booking berhasil dibatalkan.');
    });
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
            key: const ValueKey('booking-delete-confirm-button'),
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

    setState(() {
      _isProcessing = true;
    });
    try {
      await ref
          .read(bookingServiceProvider)
          .deleteCancelledBooking(widget.bookingId);
      if (!mounted) {
        return;
      }
      ref.invalidate(bookingListProvider);
      ref.invalidate(bookingItemsProvider(widget.bookingId));
      ref.invalidate(returnableBookingsProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
      _showMessage('Booking berhasil dihapus.');
      Navigator.of(context).pop();
    } on BookingValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal menghapus booking: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() {
      _isProcessing = true;
    });
    try {
      await action();
      if (mounted) {
        _invalidate();
      }
    } on BookingValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal memproses booking: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync = ref.watch(bookingDetailProvider(widget.bookingId));
    final itemsAsync = ref.watch(bookingItemsProvider(widget.bookingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: bookingAsync.when(
        loading: () =>
            const AppLoadingView(message: 'Memuat detail booking...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat booking: $error',
          onRetry: () =>
              ref.invalidate(bookingDetailProvider(widget.bookingId)),
        ),
        data: (booking) {
          if (booking == null) {
            return const AppEmptyView(
              title: 'Booking tidak ditemukan',
              description: 'Data booking tidak tersedia.',
              icon: Icons.search_off,
            );
          }
          return itemsAsync.when(
            loading: () =>
                const AppLoadingView(message: 'Memuat barang booking...'),
            error: (error, _) => AppErrorView(
              message: 'Gagal memuat barang booking: $error',
              onRetry: () =>
                  ref.invalidate(bookingItemsProvider(widget.bookingId)),
            ),
            data: (items) => _buildContent(context, booking, items),
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Booking booking,
    List<BookingItem> items,
  ) {
    final theme = Theme.of(context);
    final customerAsync = ref.watch(customerItemProvider(booking.customerId));
    final customerName = customerAsync.value?.name ?? 'Pelanggan';
    final customerPhone = customerAsync.value?.phone;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.bookingCode,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dibuat ${formatDateTimeIdFromIso(booking.createdAt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            BookingStatusBadge(status: booking.status),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Pelanggan'),
                subtitle: Text(
                  customerPhone == null || customerPhone.isEmpty
                      ? customerName
                      : '$customerName · $customerPhone',
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.date_range_outlined),
                title: const Text('Rentang Sewa'),
                subtitle: Text(
                  '${formatDateIdFromIso(booking.startDate)} – '
                  '${formatDateIdFromIso(booking.endDate)} '
                  '(${booking.durationDays} hari inklusif)',
                ),
              ),
              if (booking.actualReturnDate != null) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.assignment_turned_in_outlined),
                  title: const Text('Tanggal Pengembalian'),
                  subtitle: Text(
                    formatDateIdFromIso(booking.actualReturnDate!),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (booking.status == BookingStatus.rejected &&
            booking.rejectionReason != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.error.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: theme.colorScheme.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alasan penolakan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(booking.rejectionReason!),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Barang Disewa', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const Divider(),
                _BookingItemTile(item: items[index]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingPriceSummary(
          durationDays: booking.durationDays,
          rentalSubtotal: booking.rentalSubtotal,
          discountPercent: booking.discountPercent,
          discountAmount: booking.discountAmount,
          rentalTotal: booking.rentalTotal,
          depositAmount: booking.depositAmount,
        ),
        if (booking.notes != null) ...[
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.notes_outlined),
              title: const Text('Catatan'),
              subtitle: Text(booking.notes!),
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (booking.status == BookingStatus.booked) ...[
          FilledButton.icon(
            key: const ValueKey('booking-start-button'),
            onPressed: _isProcessing ? null : () => _startRental(booking),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Mulai Sewa'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('booking-cancel-button'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: _isProcessing ? null : () => _cancelBooking(booking),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Batalkan Booking'),
          ),
        ] else if (booking.status == BookingStatus.ongoing) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: theme.colorScheme.tertiary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Barang sedang disewa. Proses pengembalian dan denda '
                    'melalui menu Pengembalian.',
                  ),
                ),
              ],
            ),
          ),
        ] else if (booking.status == BookingStatus.cancelled) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: theme.colorScheme.error),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Booking ini sudah dibatalkan. Admin dapat menghapus '
                    'booking yang dibatalkan agar tidak menumpuk di daftar.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const ValueKey('booking-delete-button'),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: _isProcessing ? null : () => _deleteBooking(booking),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus Booking'),
          ),
        ],
      ],
    );
  }
}

class _BookingItemTile extends StatelessWidget {
  const _BookingItemTile({required this.item});

  final BookingItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.itemNameSnapshot,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              Text(
                '${item.quantity} unit',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${formatRupiah(item.dailyRentPriceSnapshot)}/hari · '
            'Harga ganti ${formatRupiah(item.replacementPriceSnapshot)}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Subtotal ${formatRupiah(item.lineSubtotal)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
