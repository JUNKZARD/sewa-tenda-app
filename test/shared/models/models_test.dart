import 'package:event_rental_app/shared/models/booking.dart';
import 'package:event_rental_app/shared/models/booking_item.dart';
import 'package:event_rental_app/shared/models/booking_status.dart';
import 'package:event_rental_app/shared/models/customer.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:event_rental_app/shared/models/return_item.dart';
import 'package:event_rental_app/shared/models/return_record.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RentalItem', () {
    test('fromMap/toMap round-trip with all fields', () {
      final map = <String, Object?>{
        'id': 1,
        'name': 'Kursi Plastik',
        'category': 'Kursi',
        'total_stock': 300,
        'daily_rent_price': 5000,
        'replacement_price': 35000,
        'description': 'Kursi plastik warna putih',
        'is_active': 1,
        'created_at': '2026-01-15T08:30:00.000Z',
        'updated_at': '2026-01-16T09:00:00.000Z',
      };

      final model = RentalItem.fromMap(map);

      expect(model.id, 1);
      expect(model.name, 'Kursi Plastik');
      expect(model.category, 'Kursi');
      expect(model.totalStock, 300);
      expect(model.dailyRentPrice, 5000);
      expect(model.replacementPrice, 35000);
      expect(model.isActive, isTrue);
      expect(model.toMap(), map);
    });

    test('handles nullable fields and archived flag', () {
      final map = <String, Object?>{
        'id': null,
        'name': 'Tenda',
        'category': null,
        'total_stock': 0,
        'daily_rent_price': 0,
        'replacement_price': 0,
        'description': null,
        'is_active': 0,
        'created_at': '2026-01-15T08:30:00.000Z',
        'updated_at': '2026-01-15T08:30:00.000Z',
      };

      final model = RentalItem.fromMap(map);

      expect(model.id, isNull);
      expect(model.category, isNull);
      expect(model.description, isNull);
      expect(model.isActive, isFalse);
      expect(model.toMap(), map);
    });
  });

  group('Customer', () {
    test('fromMap/toMap round-trip and nullable fields', () {
      final map = <String, Object?>{
        'id': 2,
        'name': 'Nadia Putri',
        'phone': '081234567890',
        'address': null,
        'notes': null,
        'is_active': 1,
        'created_at': '2026-01-15T08:30:00.000Z',
        'updated_at': '2026-01-15T08:30:00.000Z',
      };

      final model = Customer.fromMap(map);

      expect(model.name, 'Nadia Putri');
      expect(model.phone, '081234567890');
      expect(model.address, isNull);
      expect(model.notes, isNull);
      expect(model.toMap(), map);
    });
  });

  group('BookingStatus', () {
    test('serializes every status as explicit string', () {
      for (final status in BookingStatus.values) {
        expect(status.value, status.name);
        expect(BookingStatus.fromValue(status.value), status);
      }
    });

    test('rejects unknown status', () {
      expect(() => BookingStatus.fromValue('unknown'), throwsArgumentError);
    });
  });

  group('Booking', () {
    test('fromMap/toMap round-trip with nullable fields', () {
      final map = <String, Object?>{
        'id': 10,
        'booking_code': 'BKG-20260210-001',
        'customer_id': 2,
        'start_date': '2026-02-10',
        'end_date': '2026-02-12',
        'duration_days': 3,
        'rental_subtotal': 1500000,
        'discount_percent': 10,
        'discount_amount': 150000,
        'rental_total': 1350000,
        'deposit_amount': 270000,
        'status': 'returned',
        'rejection_reason': null,
        'notes': 'Ambil pagi',
        'actual_return_date': '2026-02-12',
        'created_at': '2026-02-01T08:30:00.000Z',
        'updated_at': '2026-02-12T10:00:00.000Z',
      };

      final model = Booking.fromMap(map);

      expect(model.status, BookingStatus.returned);
      expect(model.actualReturnDate, '2026-02-12');
      expect(model.depositAmount, 270000);
      expect(model.toMap(), map);
    });

    test('serializes rejected status and rejection reason', () {
      final model = Booking(
        bookingCode: 'BKG-REJECTED',
        customerId: 2,
        startDate: '2026-02-11',
        endDate: '2026-02-12',
        durationDays: 2,
        rentalSubtotal: 1000000,
        discountPercent: 0,
        discountAmount: 0,
        rentalTotal: 1000000,
        depositAmount: 200000,
        status: BookingStatus.rejected,
        rejectionReason: 'Stok tidak cukup pada 2026-02-11',
        createdAt: '2026-02-01T08:30:00.000Z',
        updatedAt: '2026-02-01T08:30:00.000Z',
      );

      final map = model.toMap();

      expect(map['status'], 'rejected');
      expect(map['rejection_reason'], 'Stok tidak cukup pada 2026-02-11');
      expect(Booking.fromMap(map).status, BookingStatus.rejected);
    });
  });

  group('BookingItem', () {
    test('fromMap/toMap round-trip with price snapshots', () {
      final map = <String, Object?>{
        'id': 5,
        'booking_id': 10,
        'rental_item_id': 1,
        'item_name_snapshot': 'Kursi Plastik',
        'daily_rent_price_snapshot': 5000,
        'replacement_price_snapshot': 35000,
        'quantity': 100,
        'line_subtotal': 1500000,
      };

      final model = BookingItem.fromMap(map);

      expect(model.rentalItemId, 1);
      expect(model.quantity, 100);
      expect(model.replacementPriceSnapshot, 35000);
      expect(model.toMap(), map);
    });
  });

  group('ReturnRecord', () {
    test('fromMap/toMap round-trip with nullable notes', () {
      final map = <String, Object?>{
        'id': 3,
        'booking_id': 10,
        'actual_return_date': '2026-02-12',
        'damage_penalty_total': 105000,
        'notes': null,
        'created_at': '2026-02-12T10:00:00.000Z',
      };

      final model = ReturnRecord.fromMap(map);

      expect(model.damagePenaltyTotal, 105000);
      expect(model.notes, isNull);
      expect(model.toMap(), map);
    });
  });

  group('ReturnItem', () {
    test('fromMap/toMap round-trip', () {
      final map = <String, Object?>{
        'id': 7,
        'return_record_id': 3,
        'booking_item_id': 5,
        'good_quantity': 97,
        'damaged_quantity': 2,
        'lost_quantity': 1,
        'replacement_price_snapshot': 35000,
        'penalty_amount': 105000,
      };

      final model = ReturnItem.fromMap(map);

      expect(model.goodQuantity, 97);
      expect(model.damagedQuantity, 2);
      expect(model.lostQuantity, 1);
      expect(model.penaltyAmount, 105000);
      expect(model.toMap(), map);
    });
  });

  group('StockMovement', () {
    test('fromMap/toMap round-trip with nullable reference and notes', () {
      final map = <String, Object?>{
        'id': 8,
        'rental_item_id': 1,
        'movement_type': 'damage',
        'quantity_delta': -2,
        'reference_booking_id': null,
        'notes': null,
        'created_at': '2026-02-12T10:00:00.000Z',
      };

      final model = StockMovement.fromMap(map);

      expect(model.movementType, StockMovementType.damage);
      expect(model.quantityDelta, -2);
      expect(model.referenceBookingId, isNull);
      expect(model.toMap(), map);
    });

    test('serializes every movement type as explicit string', () {
      for (final type in StockMovementType.values) {
        expect(type.value, type.name);
        expect(StockMovementType.fromValue(type.value), type);
      }
      expect(() => StockMovementType.fromValue('invalid'), throwsArgumentError);
    });
  });
}
