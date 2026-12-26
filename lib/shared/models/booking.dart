import 'booking_status.dart';

class Booking {
  const Booking({
    this.id,
    required this.bookingCode,
    required this.customerId,
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    required this.rentalSubtotal,
    required this.discountPercent,
    required this.discountAmount,
    required this.rentalTotal,
    required this.depositAmount,
    required this.status,
    this.rejectionReason,
    this.notes,
    this.actualReturnDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String bookingCode;
  final int customerId;
  final String startDate;
  final String endDate;
  final int durationDays;
  final int rentalSubtotal;
  final int discountPercent;
  final int discountAmount;
  final int rentalTotal;
  final int depositAmount;
  final BookingStatus status;
  final String? rejectionReason;
  final String? notes;
  final String? actualReturnDate;
  final String createdAt;
  final String updatedAt;

  factory Booking.fromMap(Map<String, Object?> map) {
    return Booking(
      id: map['id'] as int?,
      bookingCode: map['booking_code'] as String,
      customerId: map['customer_id'] as int,
      startDate: map['start_date'] as String,
      endDate: map['end_date'] as String,
      durationDays: map['duration_days'] as int,
      rentalSubtotal: map['rental_subtotal'] as int,
      discountPercent: map['discount_percent'] as int,
      discountAmount: map['discount_amount'] as int,
      rentalTotal: map['rental_total'] as int,
      depositAmount: map['deposit_amount'] as int,
      status: BookingStatus.fromValue(map['status'] as String),
      rejectionReason: map['rejection_reason'] as String?,
      notes: map['notes'] as String?,
      actualReturnDate: map['actual_return_date'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'booking_code': bookingCode,
      'customer_id': customerId,
      'start_date': startDate,
      'end_date': endDate,
      'duration_days': durationDays,
      'rental_subtotal': rentalSubtotal,
      'discount_percent': discountPercent,
      'discount_amount': discountAmount,
      'rental_total': rentalTotal,
      'deposit_amount': depositAmount,
      'status': status.value,
      'rejection_reason': rejectionReason,
      'notes': notes,
      'actual_return_date': actualReturnDate,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
