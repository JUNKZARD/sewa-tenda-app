import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/customer.dart';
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
        const SizedBox(height: 16),
        Text(
          'Pelanggan tidak dihapus permanen. Data historis booking yang '
          'menggunakan pelanggan ini tetap aman.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
