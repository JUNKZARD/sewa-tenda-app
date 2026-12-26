import 'package:flutter/material.dart';

import '../../../shared/models/rental_item.dart';
import 'formatting.dart';

class InventoryItemCard extends StatelessWidget {
  const InventoryItemCard({super.key, required this.item, required this.onTap});

  final RentalItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(item.name, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(item.isActive ? 'Aktif' : 'Arsip'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (item.category != null) ...[
                const SizedBox(height: 4),
                Text(
                  item.category!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text('Stok: ${item.totalStock}'),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sewa ${formatRupiah(item.dailyRentPrice)}/hari · '
                      'Ganti ${formatRupiah(item.replacementPrice)}',
                    ),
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
