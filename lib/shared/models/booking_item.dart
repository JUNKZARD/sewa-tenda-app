class BookingItem {
  const BookingItem({
    this.id,
    required this.bookingId,
    required this.rentalItemId,
    required this.itemNameSnapshot,
    required this.dailyRentPriceSnapshot,
    required this.replacementPriceSnapshot,
    required this.quantity,
    required this.lineSubtotal,
  });

  final int? id;
  final int bookingId;
  final int rentalItemId;
  final String itemNameSnapshot;
  final int dailyRentPriceSnapshot;
  final int replacementPriceSnapshot;
  final int quantity;
  final int lineSubtotal;

  factory BookingItem.fromMap(Map<String, Object?> map) {
    return BookingItem(
      id: map['id'] as int?,
      bookingId: map['booking_id'] as int,
      rentalItemId: map['rental_item_id'] as int,
      itemNameSnapshot: map['item_name_snapshot'] as String,
      dailyRentPriceSnapshot: map['daily_rent_price_snapshot'] as int,
      replacementPriceSnapshot: map['replacement_price_snapshot'] as int,
      quantity: map['quantity'] as int,
      lineSubtotal: map['line_subtotal'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'booking_id': bookingId,
      'rental_item_id': rentalItemId,
      'item_name_snapshot': itemNameSnapshot,
      'daily_rent_price_snapshot': dailyRentPriceSnapshot,
      'replacement_price_snapshot': replacementPriceSnapshot,
      'quantity': quantity,
      'line_subtotal': lineSubtotal,
    };
  }
}
