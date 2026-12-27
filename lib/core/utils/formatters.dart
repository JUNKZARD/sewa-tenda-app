import 'package:intl/intl.dart';

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Format integer rupiah ke tampilan Indonesia, misalnya `Rp 1.350.000`.
String formatRupiah(int amount) => _rupiahFormatter.format(amount);

/// Ringkasan nominal untuk label grafik, misalnya `Rp 1,2 jt`.
String formatCompactRupiah(int amount) {
  final absolute = amount.abs();
  final sign = amount < 0 ? '-' : '';
  if (absolute >= 1000000000) {
    return '${sign}Rp ${_compact(absolute / 1000000000)} M';
  }
  if (absolute >= 1000000) {
    return '${sign}Rp ${_compact(absolute / 1000000)} jt';
  }
  if (absolute >= 1000) {
    return '${sign}Rp ${_compact(absolute / 1000)} rb';
  }
  return '${sign}Rp $absolute';
}

String _compact(double value) {
  final text = value.toStringAsFixed(value >= 10 ? 0 : 1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

/// Label persen diskon, misalnya `10%`.
String formatPercent(int percent) => '$percent%';
