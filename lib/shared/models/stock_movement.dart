enum StockMovementType {
  restock('restock'),
  damage('damage'),
  loss('loss'),
  correction('correction');

  const StockMovementType(this.value);

  final String value;

  static StockMovementType fromValue(String value) {
    for (final type in StockMovementType.values) {
      if (type.value == value) {
        return type;
      }
    }
    throw ArgumentError.value(
      value,
      'value',
      'Tipe stock movement tidak dikenal',
    );
  }
}

class StockMovement {
  const StockMovement({
    this.id,
    required this.rentalItemId,
    required this.movementType,
    required this.quantityDelta,
    this.referenceBookingId,
    this.notes,
    required this.createdAt,
  });

  final int? id;
  final int rentalItemId;
  final StockMovementType movementType;
  final int quantityDelta;
  final int? referenceBookingId;
  final String? notes;
  final String createdAt;

  factory StockMovement.fromMap(Map<String, Object?> map) {
    return StockMovement(
      id: map['id'] as int?,
      rentalItemId: map['rental_item_id'] as int,
      movementType: StockMovementType.fromValue(map['movement_type'] as String),
      quantityDelta: map['quantity_delta'] as int,
      referenceBookingId: map['reference_booking_id'] as int?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'rental_item_id': rentalItemId,
      'movement_type': movementType.value,
      'quantity_delta': quantityDelta,
      'reference_booking_id': referenceBookingId,
      'notes': notes,
      'created_at': createdAt,
    };
  }
}
