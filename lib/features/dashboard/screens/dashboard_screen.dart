import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../bookings/screens/booking_detail_screen.dart';
import '../../bookings/widgets/booking_status_badge.dart';
import '../models/dashboard_models.dart';
import '../providers/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(dashboardStatsProvider);
    final recentAsync = ref.watch(dashboardRecentBookingsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dashboardStatsProvider);
        ref.invalidate(dashboardRecentBookingsProvider);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat datang di Sewa Tenda App',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kelola inventaris, booking, pengembalian, dan laporan '
                  'penyewaan tenda serta kursi acara.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatDateIdLong(DateTime.now()),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          statsAsync.when(
            loading: () => const AppLoadingView(message: 'Memuat ringkasan...'),
            error: (error, _) => AppErrorView(
              message: 'Gagal memuat ringkasan: $error',
              onRetry: () => ref.invalidate(dashboardStatsProvider),
            ),
            data: (stats) => _StatsGrid(stats: stats),
          ),
          const SizedBox(height: 20),
          Text('Akses Cepat', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  key: const ValueKey('dashboard-quick-inventory'),
                  label: 'Inventaris',
                  icon: Icons.inventory_2_outlined,
                  color: AppColors.secondary,
                  onTap: () => context.go(AppRoutes.inventory),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  key: const ValueKey('dashboard-quick-customers'),
                  label: 'Pelanggan',
                  icon: Icons.people_outline,
                  color: const Color(0xFF7C3AED),
                  onTap: () => context.push(AppRoutes.customers),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  key: const ValueKey('dashboard-quick-bookings'),
                  label: 'Booking',
                  icon: Icons.event_available_outlined,
                  color: AppColors.primary,
                  onTap: () => context.go(AppRoutes.bookings),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  key: const ValueKey('dashboard-quick-returns'),
                  label: 'Pengembalian',
                  icon: Icons.assignment_return_outlined,
                  color: AppColors.warning,
                  onTap: () => context.go(AppRoutes.returns),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _QuickAction(
            key: const ValueKey('dashboard-quick-reports'),
            label: 'Laporan',
            icon: Icons.bar_chart_outlined,
            color: AppColors.success,
            onTap: () => context.go(AppRoutes.reports),
          ),
          const SizedBox(height: 20),
          Text('Booking Terbaru', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          recentAsync.when(
            loading: () => const AppLoadingView(message: 'Memuat booking...'),
            error: (error, _) => AppErrorView(
              message: 'Gagal memuat booking terbaru: $error',
              onRetry: () => ref.invalidate(dashboardRecentBookingsProvider),
            ),
            data: (bookings) {
              if (bookings.isEmpty) {
                return const AppEmptyView(
                  title: 'Belum ada booking',
                  description:
                      'Booking yang dibuat akan tampil di dashboard ini.',
                  icon: Icons.event_available_outlined,
                );
              }
              return Column(
                children: [
                  for (final booking in bookings)
                    _RecentBookingCard(booking: booking),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Jenis Barang Aktif',
                value: '${stats.activeItemTypes}',
                caption: '${stats.totalStockUnits} unit stok',
                icon: Icons.inventory_2_outlined,
                color: AppColors.secondary,
                valueKey: const ValueKey('dashboard-stat-items'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Pelanggan Aktif',
                value: '${stats.activeCustomers}',
                caption: 'Terdaftar di aplikasi',
                icon: Icons.people_outline,
                color: const Color(0xFF7C3AED),
                valueKey: const ValueKey('dashboard-stat-customers'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Sedang Disewa',
                value: '${stats.ongoingCount}',
                caption: '${stats.bookedCount} booking akan datang',
                icon: Icons.assignment_return_outlined,
                color: AppColors.warning,
                valueKey: const ValueKey('dashboard-stat-ongoing'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Pendapatan Bulan Ini',
                value: formatRupiah(stats.monthRevenue),
                caption: '${stats.returnedCount} booking selesai',
                icon: Icons.payments_outlined,
                color: AppColors.success,
                valueKey: const ValueKey('dashboard-stat-revenue'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
    required this.valueKey,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 3),
            Text(
              value,
              key: valueKey,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(caption, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentBookingCard extends StatelessWidget {
  const _RecentBookingCard({required this.booking});

  final DashboardBookingItem booking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        title: Row(
          children: [
            Expanded(
              child: Text(
                booking.bookingCode,
                style: theme.textTheme.titleSmall,
              ),
            ),
            BookingStatusBadge(status: booking.status, compact: true),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${booking.customerName}\n'
            '${formatDateIdFromIso(booking.startDate)} – '
            '${formatDateIdFromIso(booking.endDate)} · '
            '${formatRupiah(booking.rentalTotal)}',
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => BookingDetailScreen(bookingId: booking.id),
          ),
        ),
      ),
    );
  }
}
