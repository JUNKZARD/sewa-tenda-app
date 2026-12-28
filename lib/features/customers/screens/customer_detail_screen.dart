import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/customer.dart';
import '../../bookings/providers/booking_providers.dart';
import '../../bookings/screens/booking_detail_screen.dart';
import '../../bookings/widgets/booking_status_badge.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/customer_providers.dart';
import '../services/customer_service.dart';
import 'customer_form_screen.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final int customerId;

  @override
  ConsumerState<CustomerDetailScreen> createState() =>
      _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  bool _isProcessing = false;

  void _invalidate() {
    ref.invalidate(customerListProvider);
    ref.invalidate(customerItemProvider(widget.customerId));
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

  Future<void> _openEdit(Customer customer) async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CustomerFormScreen(customer: customer),
      ),
    );
    if (saved == true) {
      _invalidate();
    }
  }

  Future<void> _deleteCustomer(Customer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pelanggan?'),
        content: Text(
          'Pelanggan "${customer.name}" akan dihapus permanen. Tindakan ini '
          'tidak dapat dikembalikan. Pelanggan yang memiliki riwayat booking '
          'tidak dapat dihapus dan harus diarsipkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('customer-delete-confirm-button'),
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
      await ref.read(customerServiceProvider).deleteCustomer(customer.id!);
      if (!mounted) {
        return;
      }
      _invalidate();
      _showMessage('Pelanggan berhasil dihapus.');
      Navigator.of(context).pop();
    } on CustomerValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal menghapus pelanggan: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _archiveCustomer(Customer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan pelanggan?'),
        content: Text(
          'Pelanggan "${customer.name}" akan diarsipkan dan tidak tampil '
          'sebagai pelanggan aktif. Data pelanggan dan booking historisnya '
          'tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('customer-archive-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Arsipkan'),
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
      await ref.read(customerServiceProvider).archiveCustomer(customer.id!);
      if (!mounted) {
        return;
      }
      _invalidate();
      _showMessage('Pelanggan berhasil diarsipkan.');
    } on CustomerValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal mengarsipkan pelanggan: $error');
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
    final customerAsync = ref.watch(customerItemProvider(widget.customerId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pelanggan')),
      body: customerAsync.when(
        loading: () =>
            const AppLoadingView(message: 'Memuat detail pelanggan...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat pelanggan: $error',
          onRetry: () =>
              ref.invalidate(customerItemProvider(widget.customerId)),
        ),
        data: (customer) {
          if (customer == null) {
            return const AppEmptyView(
              title: 'Pelanggan tidak ditemukan',
              description: 'Data pelanggan tidak tersedia.',
              icon: Icons.person_off_outlined,
            );
          }
          return _buildContent(context, customer);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, Customer customer) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(customer.name, style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(width: 8),
            Chip(label: Text(customer.isActive ? 'Aktif' : 'Arsip')),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Nomor telepon'),
                subtitle: Text(customer.phone),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Alamat'),
                subtitle: Text(customer.address ?? 'Belum diisi'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notes_outlined),
                title: const Text('Catatan'),
                subtitle: Text(customer.notes ?? 'Tidak ada catatan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                key: const ValueKey('customer-edit-button'),
                onPressed: _isProcessing ? null : () => _openEdit(customer),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah Pelanggan'),
              ),
            ),
            if (customer.isActive) ...[
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('customer-archive-button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _isProcessing
                      ? null
                      : () => _archiveCustomer(customer),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Arsipkan'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('customer-delete-button'),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: _isProcessing ? null : () => _deleteCustomer(customer),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus Pelanggan'),
          ),
        ),
        const SizedBox(height: 20),
        Text('Riwayat Penyewaan', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _CustomerBookingHistory(customerId: widget.customerId),
        const SizedBox(height: 16),
        Text(
          'Pelanggan dengan riwayat booking tidak dihapus permanen. Data '
          'historis booking yang menggunakan pelanggan ini tetap aman.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CustomerBookingHistory extends ConsumerWidget {
  const _CustomerBookingHistory({required this.customerId});

  final int customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bookingsAsync = ref.watch(customerBookingsProvider(customerId));
    return bookingsAsync.when(
      loading: () => const AppLoadingView(message: 'Memuat riwayat sewa...'),
      error: (error, _) => AppErrorView(
        message: 'Gagal memuat riwayat sewa: $error',
        onRetry: () => ref.invalidate(customerBookingsProvider(customerId)),
      ),
      data: (bookings) {
        if (bookings.isEmpty) {
          return Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Pelanggan ini belum memiliki riwayat penyewaan.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final booking in bookings)
              Card(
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
                      const SizedBox(width: 8),
                      BookingStatusBadge(status: booking.status, compact: true),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${formatDateIdFromIso(booking.startDate)} – '
                      '${formatDateIdFromIso(booking.endDate)} '
                      '(${booking.durationDays} hari)\n'
                      'Total ${formatRupiah(booking.rentalTotal)}',
                    ),
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          BookingDetailScreen(bookingId: booking.id!),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
