import 'package:event_rental_app/core/utils/app_dates.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';

export 'package:event_rental_app/core/utils/formatters.dart' show formatRupiah;

String formatDateTimeId(String isoString) {
  return formatDateTimeIdFromIso(isoString);
}

String stockMovementLabel(StockMovementType type) {
  return switch (type) {
    StockMovementType.restock => 'Restock',
    StockMovementType.damage => 'Barang Rusak',
    StockMovementType.loss => 'Barang Hilang',
    StockMovementType.correction => 'Koreksi Stok',
  };
}
