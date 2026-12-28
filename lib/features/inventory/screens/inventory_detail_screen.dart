import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/rental_item.dart';
import '../../../shared/models/stock_movement.dart';
import '../../bookings/providers/booking_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/inventory_providers.dart';
import '../services/inventory_service.dart';
import '../widgets/formatting.dart';
import '../widgets/stock_adjustment_dialog.dart';
import 'inventory_form_screen.dart';

class InventoryDetailScreen extends ConsumerStatefulWidget {
  const InventoryDetailScreen({super.key, required this.itemId});

  final int itemId;

  @override
  ConsumerState<InventoryDetailScreen> createState() =>
      _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends ConsumerState<InventoryDetailScreen> {
  bool _isProcessing = false;

  void _invalidate() {
    ref.invalidate(inventoryListProvider);
    ref.invalidate(inventoryCategoriesProvider);
    ref.invalidate(inventoryItemProvider(widget.itemId));
    ref.invalidate(stockMovementsProvider(widget.itemId));
    ref.invalidate(bookingAvailabilityProvider);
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

  Future<void> _openEdit(RentalItem item) async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => InventoryFormScreen(item: item)),
    );
    if (saved == true) {
      _invalidate();
    }
  }

  Future<void> _adjustStock(RentalItem item) async {
    final input = await showStockAdjustmentDialog(
      context,
      itemName: item.name,
      currentStock: item.totalStock,
    );
    if (input == null || !mounted) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });
    try {
      await ref
          .read(inventoryServiceProvider)
          .adjustStock(
            itemId: item.id!,
            quantityDelta: input.quantityDelta,
            movementType: input.movementType,
            notes: input.notes,
          );
      if (!mounted) {
        return;
      }
      _invalidate();
      _showMessage('Stok berhasil disesuaikan.');
    } on InventoryValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal menyesuaikan stok: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _deleteItem(RentalItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text(
          'Barang "${item.name}" akan dihapus permanen beserta riwayat '
          'pergerakan stoknya. Tindakan ini tidak dapat dikembalikan. Barang '
          'yang pernah dipakai pada booking tidak dapat dihapus dan harus '
          'diarsipkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('inventory-delete-confirm-button'),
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
      await ref.read(inventoryServiceProvider).deleteRentalItem(item.id!);
      if (!mounted) {
        return;
      }
      _invalidate();
      _showMessage('Barang berhasil dihapus.');
      Navigator.of(context).pop();
    } on InventoryValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal menghapus barang: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _archiveItem(RentalItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan barang?'),
        content: Text(
          'Barang "${item.name}" akan diarsipkan dan tidak ditampilkan '
          'sebagai pilihan barang aktif untuk booking baru. Data historis '
          'dan riwayat stok tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('inventory-archive-confirm-button'),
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
      await ref.read(inventoryServiceProvider).archiveRentalItem(item.id!);
      if (!mounted) {
        return;
      }
      _invalidate();
      _showMessage('Barang berhasil diarsipkan.');
    } on InventoryValidationException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Gagal mengarsipkan barang: $error');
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
    final itemAsync = ref.watch(inventoryItemProvider(widget.itemId));
    final movementsAsync = ref.watch(stockMovementsProvider(widget.itemId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Barang')),
      body: itemAsync.when(
        loading: () => const AppLoadingView(message: 'Memuat detail barang...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat barang: $error',
          onRetry: () => ref.invalidate(inventoryItemProvider(widget.itemId)),
        ),
        data: (item) {
          if (item == null) {
            return const AppEmptyView(
              title: 'Barang tidak ditemukan',
              description: 'Data barang tidak tersedia.',
              icon: Icons.search_off,
            );
          }
          return _buildContent(context, item, movementsAsync);
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    RentalItem item,
    AsyncValue<List<StockMovement>> movementsAsync,
  ) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(item.name, style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(width: 8),
            Chip(label: Text(item.isActive ? 'Aktif' : 'Arsip')),
          ],
        ),
        if (item.category != null) ...[
          const SizedBox(height: 4),
          Text(
            item.category!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (item.description != null) ...[
          const SizedBox(height: 12),
          Text(item.description!),
        ],
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Harga sewa per hari'),
                trailing: Text(
                  formatRupiah(item.dailyRentPrice),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.price_change_outlined),
                title: const Text('Harga ganti per barang'),
                trailing: Text(
                  formatRupiah(item.replacementPrice),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stok Layak Sewa', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  '${item.totalStock}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Booking tidak mengurangi stok ini. Ketersediaan pada '
                  'tanggal sewa dihitung dari reservasi booking aktif.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('inventory-adjust-stock-button'),
                  onPressed: _isProcessing ? null : () => _adjustStock(item),
                  icon: const Icon(Icons.tune),
                  label: const Text('Sesuaikan Stok'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('inventory-edit-button'),
                onPressed: _isProcessing ? null : () => _openEdit(item),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah Barang'),
              ),
            ),
            if (item.isActive) ...[
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('inventory-archive-button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _isProcessing ? null : () => _archiveItem(item),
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
            key: const ValueKey('inventory-delete-button'),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: _isProcessing ? null : () => _deleteItem(item),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus Barang'),
          ),
        ),
        const SizedBox(height: 16),
        _StockAvailabilityCard(itemId: item.id!, totalStock: item.totalStock),
        const SizedBox(height: 24),
        Text('Riwayat Pergerakan Stok', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        movementsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gagal memuat riwayat stok: $error'),
              TextButton(
                onPressed: () =>
                    ref.invalidate(stockMovementsProvider(widget.itemId)),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
          data: (movements) {
            if (movements.isEmpty) {
              return const Text('Belum ada pergerakan stok.');
            }
            return Column(
              children: [
                for (final movement in movements)
                  _StockMovementTile(movement: movement),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StockAvailabilityCard extends ConsumerStatefulWidget {
  const _StockAvailabilityCard({
    required this.itemId,
    required this.totalStock,
  });

  final int itemId;
  final int totalStock;

  @override
  ConsumerState<_StockAvailabilityCard> createState() =>
      _StockAvailabilityCardState();
}

class _StockAvailabilityCardState
    extends ConsumerState<_StockAvailabilityCard> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Pilih Tanggal Cek Stok',
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availabilityAsync = ref.watch(
      bookingAvailabilityProvider((itemId: widget.itemId, date: _selectedDate)),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.event_available_outlined,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Ketersediaan Stok per Tanggal',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('inventory-availability-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(formatDateIdShort(_selectedDate)),
            ),
            const SizedBox(height: 12),
            availabilityAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text(
                'Gagal memeriksa ketersediaan: $error',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              data: (available) {
                final reserved = widget.totalStock - available;
                return Row(
                  children: [
                    Expanded(
                      child: _AvailabilityValue(
                        label: 'Stok Total',
                        value: '${widget.totalStock}',
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Expanded(
                      child: _AvailabilityValue(
                        label: 'Disewa',
                        value: '${reserved < 0 ? 0 : reserved}',
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                    Expanded(
                      child: _AvailabilityValue(
                        label: 'Tersedia',
                        value: '$available',
                        color: theme.colorScheme.primary,
                        valueKey: const ValueKey('inventory-available-stock'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityValue extends StatelessWidget {
  const _AvailabilityValue({
    required this.label,
    required this.value,
    required this.color,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color color;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          key: valueKey,
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _StockMovementTile extends StatelessWidget {
  const _StockMovementTile({required this.movement});

  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = movement.quantityDelta > 0;
    final deltaColor = isPositive
        ? theme.colorScheme.primary
        : theme.colorScheme.error;
    final deltaText = '${isPositive ? '+' : ''}${movement.quantityDelta}';

    final icon = switch (movement.movementType) {
      StockMovementType.restock => Icons.add_box_outlined,
      StockMovementType.damage => Icons.broken_image_outlined,
      StockMovementType.loss => Icons.report_outlined,
      StockMovementType.correction => Icons.tune,
    };

    final subtitleParts = <String>[
      formatDateTimeId(movement.createdAt),
      if (movement.notes != null) movement.notes!,
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: deltaColor),
      title: Text(stockMovementLabel(movement.movementType)),
      subtitle: Text(subtitleParts.join(' · ')),
      trailing: Text(
        deltaText,
        style: theme.textTheme.titleMedium?.copyWith(
          color: deltaColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
