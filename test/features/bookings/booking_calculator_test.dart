import 'package:event_rental_app/features/bookings/services/booking_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BKG-01 durasi inklusif', () {
    test('tanggal sama dihitung 1 hari', () {
      expect(
        calculateRentalDays(DateTime(2026, 3, 10), DateTime(2026, 3, 10)),
        1,
      );
    });

    test('10 sampai 11 dihitung 2 hari', () {
      expect(
        calculateRentalDays(DateTime(2026, 3, 10), DateTime(2026, 3, 11)),
        2,
      );
    });

    test('10 sampai 12 dihitung 3 hari', () {
      expect(
        calculateRentalDays(DateTime(2026, 3, 10), DateTime(2026, 3, 12)),
        3,
      );
    });

    test('tanggal selesai sebelum tanggal mulai ditolak', () {
      expect(
        () => calculateRentalDays(DateTime(2026, 3, 12), DateTime(2026, 3, 10)),
        throwsArgumentError,
      );
    });
  });

  group('BKG-02 line subtotal', () {
    test('100 kursi Rp5.000 selama 2 hari = Rp1.000.000', () {
      expect(
        calculateLineSubtotal(
          quantity: 100,
          dailyRentPrice: 5000,
          rentalDays: 2,
        ),
        1000000,
      );
    });

    test('input negatif dan durasi nol ditolak', () {
      expect(
        () => calculateLineSubtotal(
          quantity: -1,
          dailyRentPrice: 5000,
          rentalDays: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateLineSubtotal(
          quantity: 1,
          dailyRentPrice: -1,
          rentalDays: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateLineSubtotal(
          quantity: 1,
          dailyRentPrice: 5000,
          rentalDays: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('BKG-03 diskon', () {
    test('1-2 hari tanpa diskon', () {
      expect(calculateDiscountPercent(1), 0);
      expect(calculateDiscountPercent(2), 0);
      expect(calculateDiscount(rentalSubtotal: 1000000, rentalDays: 2), 0);
    });

    test('3 hari atau lebih diskon 10%', () {
      expect(calculateDiscountPercent(3), 10);
      expect(calculateDiscountPercent(7), 10);
      expect(calculateDiscount(rentalSubtotal: 1500000, rentalDays: 3), 150000);
    });

    test('pembagian integer rupiah', () {
      expect(calculateDiscount(rentalSubtotal: 1005, rentalDays: 3), 100);
    });
  });

  group('BKG-04 total sewa', () {
    test('100 kursi 3 hari: 1.500.000 - 150.000 = 1.350.000', () {
      expect(
        calculateRentalTotal(rentalSubtotal: 1500000, discountAmount: 150000),
        1350000,
      );
    });

    test('diskon melebihi subtotal ditolak', () {
      expect(
        () => calculateRentalTotal(rentalSubtotal: 100, discountAmount: 101),
        throwsArgumentError,
      );
    });
  });

  group('BKG-05 deposit 20% dibulatkan ke atas kelipatan Rp1.000', () {
    test('total 1.000.000 -> deposit 200.000', () {
      expect(calculateDeposit(1000000), 200000);
    });

    test('total 1.350.000 -> deposit 270.000', () {
      expect(calculateDeposit(1350000), 270000);
    });

    test('total 1.001.000 -> deposit 201.000', () {
      expect(calculateDeposit(1001000), 201000);
    });

    test('total nol -> deposit nol', () {
      expect(calculateDeposit(0), 0);
    });

    test('total negatif ditolak', () {
      expect(() => calculateDeposit(-1), throwsArgumentError);
    });
  });

  test('normalizeDate mengembalikan date-only YYYY-MM-DD', () {
    expect(normalizeDate(DateTime(2026, 3, 5, 17, 45)), '2026-03-05');
  });
}
