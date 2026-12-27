import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/booking.dart';
import '../../customers/providers/customer_providers.dart';
import '../providers/return_providers.dart';
import 'return_detail_screen.dart';
import 'return_form_screen.dart';

class ReturnListScreen extends ConsumerWidget {
  const ReturnListScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ongoingAsync = ref.watch(returnableBookingsProvider);
    final returnedAsync = ref.watch(returnedBookingsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: showAppBar
            ? AppBar(
                title: const Text('Pengembalian'),
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'Perlu Dikembalikan'),
                    Tab(text: 'Riwayat'),
                  ],
                ),
              )
            : const PreferredSize(
                preferredSize: Size.fromHeight(48),
                child: Material(
                  color: Colors.white,
                  child: TabBar(
                    tabs: [
                      Tab(text: 'Perlu Dikembalikan'),
                      Tab(text: 'Riwayat'),
                    ],
                  ),
                ),
              ),
        body: TabBarView(
          children: [
            _OngoingTab(bookingsAsync: ongoingAsync),
            _HistoryTab(bookingsAsync: returnedAsync),
          ],
        ),
      ),
    );
  }
}

class _OngoingTab extends ConsumerWidget {
  const _OngoingTab({required this.bookingsAsync});

  final AsyncValue<List<Booking>> bookingsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return bookingsAsync.when(
      loading: () =>
          const AppLoadingView(message: 'Memuat booking berjalan...'),
      error: (error, _) => AppErrorView(
        message: 'Gagal memuat booking berjalan: $error',
        onRetry: () => ref.invalidate(returnableBookingsProvider),
      ),
      data: (bookings) {
        if (bookings.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(returnableBookingsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                AppEmptyView(
                  title: 'Tidak ada barang yang perlu dikembalikan',
                  description:
                      'Booking berstatus sedang disewa (ongoing) akan muncul '
                      'di sini untuk diproses pengembaliannya.',
                  icon: Icons.assignment_return_outlined,
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(returnableBookingsProvider),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return _ReturnableBookingCard(
                booking: booking,
                onTap: () async {
                  final saved = await Navigator.of(context, rootNavigator: true)
                      .push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) =>
                              ReturnFormScreen(bookingId: booking.id!),
                        ),
                      );
                  if (saved == true && context.mounted) {
                    ref.invalidate(returnableBookingsProvider);
                    ref.invalidate(returnedBookingsProvider);
                  }
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab({required this.bookingsAsync});

  final AsyncValue<List<Booking>> bookingsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return bookingsAsync.when(
      loading: () => const AppLoadingView(message: 'Memuat riwayat...'),
      error: (error, _) => AppErrorView(
        message: 'Gagal memuat riwayat pengembalian: $error',
        onRetry: () => ref.invalidate(returnedBookingsProvider),
      ),
      data: (bookings) {
        if (bookings.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(returnedBookingsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                AppEmptyView(
                  title: 'Belum ada riwayat pengembalian',
                  description:
                      'Booking yang sudah selesai dikembalikan akan tampil '
                      'di sini.',
                  icon: Icons.history,
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(returnedBookingsProvider),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return Card(
                key: ValueKey('return-history-${booking.id}'),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: Icon(
                    Icons.assignment_turned_in_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(booking.bookingCode),
                  subtitle: Text(
                    'Kembali ${booking.actualReturnDate == null ? '-' : formatDateIdFromIso(booking.actualReturnDate!)}'
                    ' · ${booking.durationDays} hari',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ReturnDetailScreen(bookingId: booking.id!),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ReturnableBookingCard extends ConsumerWidget {
  const _ReturnableBookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final customerAsync = ref.watch(customerItemProvider(booking.customerId));
    final customerName = customerAsync.value?.name ?? 'Pelanggan';

    return Card(
      key: ValueKey('returnable-booking-${booking.id}'),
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Sedang Disewa',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.tertiary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total sewa ${formatRupiah(booking.rentalTotal)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    key: ValueKey('return-process-${booking.id}'),
                    onPressed: onTap,
                    icon: const Icon(Icons.assignment_return, size: 18),
                    label: const Text('Proses'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
