import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/return_record.dart';
import '../providers/return_providers.dart';

class ReturnDetailScreen extends ConsumerWidget {
  const ReturnDetailScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordAsync = ref.watch(returnRecordProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pengembalian')),
      body: recordAsync.when(
        loading: () => const AppLoadingView(message: 'Memuat pengembalian...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat pengembalian: $error',
          onRetry: () => ref.invalidate(returnRecordProvider(bookingId)),
        ),
        data: (record) {
          if (record == null) {
            return const AppEmptyView(
              title: 'Pengembalian tidak ditemukan',
              description: 'Belum ada catatan pengembalian untuk booking ini.',
              icon: Icons.search_off,
            );
          }
          return _ReturnDetailBody(record: record, bookingId: bookingId);
        },
      ),
    );
  }
}

class _ReturnDetailBody extends ConsumerWidget {
  const _ReturnDetailBody({required this.record, required this.bookingId});

  final ReturnRecord record;
  final int bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final itemsAsync = ref.watch(returnItemsProvider(record.id!));
    final bookingItemsAsync = ref.watch(returnBookingItemsProvider(bookingId));
    final warningsAsync = ref.watch(stockConflictWarningsProvider(bookingId));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tanggal Kembali', style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  formatDateIdFromIso(record.actualReturnDate),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text('Total Denda', style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(record.damagePenaltyTotal),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (record.notes != null) ...[
                  const SizedBox(height: 12),
                  Text('Catatan', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(record.notes!),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Rincian Barang', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        itemsAsync.when(
          loading: () => const AppLoadingView(message: 'Memuat rincian...'),
          error: (error, _) => AppErrorView(
            message: 'Gagal memuat rincian: $error',
            onRetry: () => ref.invalidate(returnItemsProvider(record.id!)),
          ),
          data: (returnItems) {
            final bookingNames = <int, String>{
              for (final item in bookingItemsAsync.value ?? const [])
                if (item.id != null) item.id!: item.itemNameSnapshot,
            };
            if (returnItems.isEmpty) {
              return const AppEmptyView(
                title: 'Tidak ada rincian',
                description: 'Rincian barang pengembalian tidak tersedia.',
                icon: Icons.inventory_2_outlined,
              );
            }
            return Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var index = 0; index < returnItems.length; index++) ...[
                    if (index > 0) const Divider(),
                    ListTile(
                      title: Text(
                        bookingNames[returnItems[index].bookingItemId] ??
                            'Barang #${returnItems[index].bookingItemId}',
                      ),
                      subtitle: Text(
                        'Baik ${returnItems[index].goodQuantity} · '
                        'Rusak ${returnItems[index].damagedQuantity} · '
                        'Hilang ${returnItems[index].lostQuantity}\n'
                        'Harga ganti ${formatRupiah(returnItems[index].replacementPriceSnapshot)}',
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        formatRupiah(returnItems[index].penaltyAmount),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        warningsAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (warnings) {
            if (warnings.isEmpty) {
              return const SizedBox.shrink();
            }
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peringatan Konflik Stok',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final warning in warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $warning'),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
