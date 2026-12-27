import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';

class BookingPriceSummary extends StatelessWidget {
  const BookingPriceSummary({
    super.key,
    required this.durationDays,
    required this.rentalSubtotal,
    required this.discountPercent,
    required this.discountAmount,
    required this.rentalTotal,
    required this.depositAmount,
  });

  final int durationDays;
  final int rentalSubtotal;
  final int discountPercent;
  final int discountAmount;
  final int rentalTotal;
  final int depositAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mutedStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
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
                  Icons.receipt_long_outlined,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text('Ringkasan Biaya', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            _Row(
              label: 'Durasi sewa',
              value: '$durationDays hari (inklusif)',
              valueStyle: mutedStyle,
            ),
            const SizedBox(height: 8),
            _Row(
              label: 'Subtotal sewa',
              value: formatRupiah(rentalSubtotal),
              valueStyle: mutedStyle,
            ),
            const SizedBox(height: 8),
            _Row(
              label: 'Diskon ($discountPercent%)',
              value: discountAmount == 0
                  ? 'Rp 0'
                  : '-${formatRupiah(discountAmount)}',
              valueStyle: mutedStyle?.copyWith(
                color: discountAmount > 0
                    ? theme.colorScheme.tertiary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            _Row(
              label: 'Total Sewa',
              value: formatRupiah(rentalTotal),
              valueStyle: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _Row(
              label: 'Deposit 20% (dibulatkan)',
              value: formatRupiah(depositAmount),
              valueStyle: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Deposit merupakan bagian dari total sewa, bukan biaya tambahan.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(value, textAlign: TextAlign.right, style: valueStyle),
        ),
      ],
    );
  }
}
