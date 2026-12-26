class ReturnItem {
  const ReturnItem({
    this.id,
    required this.returnRecordId,
    required this.bookingItemId,
    required this.goodQuantity,
    required this.damagedQuantity,
    required this.lostQuantity,
    required this.replacementPriceSnapshot,
    required this.penaltyAmount,
  });

  final int? id;
  final int returnRecordId;
  final int bookingItemId;
  final int goodQuantity;
  final int damagedQuantity;
  final int lostQuantity;
  final int replacementPriceSnapshot;
  final int penaltyAmount;

  factory ReturnItem.fromMap(Map<String, Object?> map) {
    return ReturnItem(
      id: map['id'] as int?,
      returnRecordId: map['return_record_id'] as int,
      bookingItemId: map['booking_item_id'] as int,
      goodQuantity: map['good_quantity'] as int,
      damagedQuantity: map['damaged_quantity'] as int,
      lostQuantity: map['lost_quantity'] as int,
      replacementPriceSnapshot: map['replacement_price_snapshot'] as int,
      penaltyAmount: map['penalty_amount'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'return_record_id': returnRecordId,
      'booking_item_id': bookingItemId,
      'good_quantity': goodQuantity,
      'damaged_quantity': damagedQuantity,
      'lost_quantity': lostQuantity,
      'replacement_price_snapshot': replacementPriceSnapshot,
      'penalty_amount': penaltyAmount,
    };
  }
}
