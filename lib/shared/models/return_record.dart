class ReturnRecord {
  const ReturnRecord({
    this.id,
    required this.bookingId,
    required this.actualReturnDate,
    required this.damagePenaltyTotal,
    this.notes,
    required this.createdAt,
  });

  final int? id;
  final int bookingId;
  final String actualReturnDate;
  final int damagePenaltyTotal;
  final String? notes;
  final String createdAt;

  factory ReturnRecord.fromMap(Map<String, Object?> map) {
    return ReturnRecord(
      id: map['id'] as int?,
      bookingId: map['booking_id'] as int,
      actualReturnDate: map['actual_return_date'] as String,
      damagePenaltyTotal: map['damage_penalty_total'] as int,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'booking_id': bookingId,
      'actual_return_date': actualReturnDate,
      'damage_penalty_total': damagePenaltyTotal,
      'notes': notes,
      'created_at': createdAt,
    };
  }
}
