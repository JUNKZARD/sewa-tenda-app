import 'package:event_rental_app/shared/models/stock_movement.dart';

String formatRupiah(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[index]);
  }
  return '${negative ? '-' : ''}Rp $buffer';
}

String formatDateTimeId(String isoString) {
  final dateTime = DateTime.tryParse(isoString)?.toLocal();
  if (dateTime == null) {
    return isoString;
  }

  const monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');

  return '${dateTime.day} ${monthNames[dateTime.month - 1]} '
      '${dateTime.year}, $hour:$minute';
}

String stockMovementLabel(StockMovementType type) {
  return switch (type) {
    StockMovementType.restock => 'Restock',
    StockMovementType.damage => 'Barang Rusak',
    StockMovementType.loss => 'Barang Hilang',
    StockMovementType.correction => 'Koreksi Stok',
  };
}
