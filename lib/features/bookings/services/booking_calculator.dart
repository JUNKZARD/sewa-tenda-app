import '../../../core/utils/app_dates.dart' as dates;

/// Normalisasi ke date-only `YYYY-MM-DD`.
String normalizeDate(DateTime date) => dates.normalizeDateOnly(date);

/// Rentang inklusif: endDate - startDate + 1 hari (berbasis date-only).
int calculateRentalDays(DateTime startDate, DateTime endDate) {
  final start = DateTime.utc(startDate.year, startDate.month, startDate.day);
  final end = DateTime.utc(endDate.year, endDate.month, endDate.day);
  if (end.isBefore(start)) {
    throw ArgumentError('Tanggal selesai tidak boleh sebelum tanggal mulai.');
  }
  return end.difference(start).inDays + 1;
}

/// quantity * dailyRentPrice * rentalDays.
int calculateLineSubtotal({
  required int quantity,
  required int dailyRentPrice,
  required int rentalDays,
}) {
  if (quantity < 0) {
    throw ArgumentError.value(quantity, 'quantity', 'Tidak boleh negatif');
  }
  if (dailyRentPrice < 0) {
    throw ArgumentError.value(
      dailyRentPrice,
      'dailyRentPrice',
      'Tidak boleh negatif',
    );
  }
  if (rentalDays < 1) {
    throw ArgumentError.value(rentalDays, 'rentalDays', 'Minimal 1 hari');
  }
  return quantity * dailyRentPrice * rentalDays;
}

/// 0 untuk 1-2 hari; 10 untuk >= 3 hari.
int calculateDiscountPercent(int rentalDays) => rentalDays >= 3 ? 10 : 0;

/// (rentalSubtotal * 10) ~/ 100 jika rentalDays >= 3, selain itu 0.
int calculateDiscount({required int rentalSubtotal, required int rentalDays}) {
  if (rentalSubtotal < 0) {
    throw ArgumentError.value(
      rentalSubtotal,
      'rentalSubtotal',
      'Tidak boleh negatif',
    );
  }
  if (rentalDays < 3) {
    return 0;
  }
  return (rentalSubtotal * 10) ~/ 100;
}

/// rentalSubtotal - discountAmount.
int calculateRentalTotal({
  required int rentalSubtotal,
  required int discountAmount,
}) {
  if (rentalSubtotal < 0 || discountAmount < 0) {
    throw ArgumentError('Subtotal dan diskon tidak boleh negatif.');
  }
  if (discountAmount > rentalSubtotal) {
    throw ArgumentError('Diskon tidak boleh melebihi subtotal.');
  }
  return rentalSubtotal - discountAmount;
}

/// 20% dari rentalTotal, dibulatkan ke atas ke kelipatan Rp1.000.
/// rentalTotal == 0 -> 0.
int calculateDeposit(int rentalTotal) {
  if (rentalTotal < 0) {
    throw ArgumentError.value(
      rentalTotal,
      'rentalTotal',
      'Tidak boleh negatif',
    );
  }
  if (rentalTotal == 0) {
    return 0;
  }
  return ((rentalTotal + 4999) ~/ 5000) * 1000;
}
