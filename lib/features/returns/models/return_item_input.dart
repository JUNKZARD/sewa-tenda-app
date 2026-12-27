class ReturnItemInput {
  const ReturnItemInput({
    required this.bookingItemId,
    required this.goodQuantity,
    required this.damagedQuantity,
    required this.lostQuantity,
  });

  final int bookingItemId;
  final int goodQuantity;
  final int damagedQuantity;
  final int lostQuantity;
}
