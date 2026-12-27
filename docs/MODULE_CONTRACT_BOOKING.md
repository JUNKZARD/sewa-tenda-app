# MODULE CONTRACT — Booking & Availability (Diktu)

Kontrak final antara modul Booking dan modul lain. Owner implementasi: **Diktu**.
Pandu hanya mengatur kontrak dan integrasi root/router.

## 1. Scope dan Ownership

Diktu hanya boleh membuat/mengubah:

- `lib/features/bookings/**`
  - `services/`
  - `providers/`
  - `screens/`
  - `widgets/`
  - `models/` (hanya input/draft model khusus booking)
- `test/features/bookings/**`
- `docs/MODULE_CONTRACT_BOOKING.md` (koordinasi dengan Pandu)

**Dilarang edit:** `lib/core/**`, `lib/shared/models/**`, `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/app.dart`, `lib/features/inventory/**`, `lib/features/customers/**`, `lib/features/returns/**`, `lib/features/reports/**`.

Jika butuh perubahan schema, shared model, route, theme, atau dependency: ajukan ke Pandu, jangan buat duplikat.

## 2. Shared Models yang Wajib Dipakai

Dari `lib/shared/models/` (jangan membuat versi kedua):

- `RentalItem` (`rental_item.dart`)
- `Customer` (`customer.dart`)
- `Booking` (`booking.dart`)
- `BookingItem` (`booking_item.dart`)
- `BookingStatus` (`booking_status.dart`)

Input khusus booking yang diizinkan di `lib/features/bookings/models/`:

```dart
// lib/features/bookings/models/booking_item_input.dart
class BookingItemInput {
  const BookingItemInput({
    required this.rentalItemId,
    required this.quantity,
  });

  final int rentalItemId;
  final int quantity;
}
```

## 3. Database Access

Gunakan hanya `databaseProvider` dari `lib/core/database/database_provider.dart` dan `AppDatabase.transaction(...)`. Lihat `docs/DATABASE_CONTRACT.md`.

Service menerima `AppDatabase` lewat constructor dan clock untuk test deterministik:

```dart
class BookingService {
  BookingService(
    this._database, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;
}
```

Provider wajib:

```dart
final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(ref.watch(databaseProvider));
});
```

## 4. Pure Domain Functions (Final Nama & Signature)

Lokasi: `lib/features/bookings/services/booking_calculator.dart` (atau file domain lain di dalam `lib/features/bookings/services/`). Tidak boleh bergantung pada UI/database.

```dart
/// Normalisasi ke date-only YYYY-MM-DD.
String normalizeDate(DateTime date);

/// Rentang inklusif: endDate - startDate + 1 hari (berbasis date-only).
int calculateRentalDays(DateTime startDate, DateTime endDate);

/// quantity * dailyRentPrice * rentalDays.
int calculateLineSubtotal({
  required int quantity,
  required int dailyRentPrice,
  required int rentalDays,
});

/// 0 untuk 1-2 hari; 10 untuk >= 3 hari.
int calculateDiscountPercent(int rentalDays);

/// (rentalSubtotal * 10) ~/ 100 jika rentalDays >= 3, selain itu 0.
int calculateDiscount({
  required int rentalSubtotal,
  required int rentalDays,
});

/// rentalSubtotal - discountAmount.
int calculateRentalTotal({
  required int rentalSubtotal,
  required int discountAmount,
});

/// 20% dari rentalTotal, dibulatkan ke atas ke kelipatan Rp1.000.
/// rentalTotal == 0 -> 0.
int calculateDeposit(int rentalTotal);
```

Contoh acceptance wajib:

- 100 × Rp5.000 × 2 hari → subtotal/total `1000000`, diskon `0`, deposit `200000`.
- 100 × Rp5.000 × 3 hari → subtotal `1500000`, diskon `150000`, total `1350000`, deposit `270000`.
- total `1001000` → deposit `201000`.
- Rumus deposit: `rentalTotal == 0 ? 0 : ((rentalTotal + 4999) ~/ 5000) * 1000`.

## 5. API `BookingService` (Final)

```dart
Future<Booking> createBooking({
  required String bookingCode,
  required int customerId,
  required DateTime startDate,
  required DateTime endDate,
  required List<BookingItemInput> items,
  String? notes,
});

Future<List<Booking>> getBookings({
  BookingStatus? status,
  int? customerId,
});

Future<Booking?> getBookingById(int bookingId);

Future<List<BookingItem>> getBookingItems(int bookingId);

Future<int> getAvailableStock(int itemId, DateTime date);

/// Key = tanggal YYYY-MM-DD inklusif start..end, value = available stock.
Future<Map<String, int>> getAvailabilityForRange(
  int itemId,
  DateTime startDate,
  DateTime endDate,
);

Future<Booking> markAsOngoing(int bookingId);

Future<Booking> cancelBooking(int bookingId);

/// Revisi UAS: admin dapat menghapus permanen booking berstatus cancelled.
Future<void> deleteCancelledBooking(int bookingId);
```

Error validasi/status/not found: lempar `BookingValidationException` (class di `lib/features/bookings/services/booking_service.dart` atau file service terkait) dengan `message` berbahasa Indonesia yang jelas. Tidak boleh menelan error dengan catch kosong.

Urutan list `getBookings`: terbaru dulu (`created_at DESC, id DESC`).

## 6. Aturan Perilaku

### `createBooking`

1. Normalisasi tanggal ke date-only `YYYY-MM-DD`.
2. Validasi: `bookingCode` tidak kosong; `customerId` ada di `customers`; `startDate <= endDate`; `startDate >= tanggal hari ini` (berdasarkan `clock`, date-only); minimal satu item.
3. Item: `quantity > 0`; `rentalItemId` ada dan `is_active = 1` (barang arsip ditolak, BKG-16). Gabungkan item dengan `rentalItemId` sama dengan menjumlahkan quantity sebelum validasi/insert; DB tetap memiliki satu baris per barang (`UNIQUE(booking_id, rental_item_id)`).
4. Ambil snapshot dari `rental_items`: `name` → `item_name_snapshot`, `daily_rent_price` → `daily_rent_price_snapshot`, `replacement_price` → `replacement_price_snapshot`.
5. Hitung `durationDays`, `lineSubtotal`, `rentalSubtotal`, `discountPercent`, `discountAmount`, `rentalTotal`, `depositAmount` dengan integer rupiah.
6. **Dalam satu `transaction`:** cek ketersediaan seluruh item pada **seluruh tanggal** `startDate..endDate` inklusif. Jika ada satu item pada satu tanggal yang `available < requested`, seluruh booking ditolak.
7. Jika stok tidak cukup: simpan `bookings` berstatus `rejected` dengan `rejection_reason` jelas dan boleh menyimpan `booking_items` snapshot untuk audit; **tidak menahan stok**; kembalikan `Booking` berstatus `rejected`. Jangan menyimpan sebagian item.
8. Jika stok cukup: simpan `bookings` berstatus `booked` + seluruh `booking_items`; **jangan kurangi `rental_items.total_stock`**; kembalikan `Booking` berstatus `booked`.
9. Jika validasi non-stok gagal: lempar `BookingValidationException` dan jangan simpan booking.

### Reservasi dan availability

Untuk item dan tanggal `D`:

```text
available = total_stock - reserved_quantity
```

`reserved_quantity` = jumlah `booking_items.quantity` dari booking dengan status:

- `booked`: `start_date <= D <= end_date` (inklusif).
- `ongoing`: `start_date <= D` dan (`actual_return_date` null atau `D <= actual_return_date`); jangan lepas reservasi hanya karena `end_date` sudah lewat.
- `returned`: `start_date <= D <= actual_return_date`.
- `cancelled`, `rejected`: tidak menahan stok.

`getAvailableStock` dan `getAvailabilityForRange` memakai aturan yang sama. Untuk range, key map harus mencakup setiap tanggal inklusif dari `startDate` sampai `endDate`.

### `markAsOngoing(bookingId)`

- Hanya dari status `booked`.
- Hanya boleh jika tanggal hari ini (clock, date-only) `>= start_date`.
- Ubah status menjadi `ongoing`, update `updated_at`, dalam transaksi; tidak mengubah stok.
- Status lain / booking tidak ada → `BookingValidationException`.

### `cancelBooking(bookingId)`

- Hanya dari status `booked`.
- Ubah status menjadi `cancelled`, update `updated_at`, dalam transaksi.
- `ongoing` wajib diselesaikan lewat return, bukan cancel.
- `cancelled`, `rejected`, `returned`, atau transisi kedua → `BookingValidationException`.
- Reservasi otomatis lepas karena status `cancelled` tidak dihitung dalam availability.

### `deleteCancelledBooking(bookingId)` (revisi UAS)

- Hanya booking berstatus `cancelled` yang boleh dihapus permanen oleh admin.
- Hapus `booking_items` lalu `bookings` dalam satu transaksi (memenuhi FK `ON DELETE RESTRICT`).
- Status lain (`booked`, `ongoing`, `returned`, `rejected`), booking yang memiliki `return_records`, atau booking yang direferensikan `stock_movements` → `BookingValidationException`.
- Tidak mengubah stok karena booking `cancelled` tidak menahan reservasi.

### Status

String eksplisit: `booked`, `ongoing`, `returned`, `cancelled`, `rejected`.

```text
booked -> ongoing
booked -> cancelled
booked -> rejected (hasil validasi/penolakan)
ongoing -> returned (hanya lewat modul Returns)
```

Transisi lain dilarang. Booking tidak boleh diproses dua kali.

## 7. UI dan Route

- Screen/wrapper modul berada di `lib/features/bookings/screens/` dan `widgets/`.
- Root router (`lib/core/router/app_router.dart`) sudah menyediakan route `/bookings` dengan placeholder. **Diktu tidak mengedit router.** Setelah screen siap, berikan nama class screen dan path ke Pandu untuk mengganti builder placeholder.
- Gunakan `AppTheme` dan common widgets `lib/core/widgets/app_state_widgets.dart`.
- Form menampilkan pelanggan, rentang tanggal, item + quantity, harga, subtotal, diskon, total, deposit, serta pesan stok tidak tersedia.
- Semua tombol aksi berfungsi; loading/empty/error state tersedia; dialog konfirmasi untuk cancel.

## 8. Test Wajib (`test/features/bookings/**`)

- Unit test kalkulasi: durasi inklusif, line subtotal, diskon, total, deposit (BKG-01..05).
- Integration test SQLite nyata via `sqflite_common_ffi` dengan clock tetap:
  - validasi tanggal (BKG-06, BKG-07);
  - stok 300, booking 250 tanggal 10–11, permintaan 100 tanggal 11–12 ditolak (BKG-08);
  - kurang di hari terakhir/tengah menolak seluruh booking (BKG-09);
  - multi-item: satu item kurang → seluruh booking ditolak, tidak ada partial reservation (BKG-10);
  - booking tidak tumpang tindih diterima (BKG-11);
  - cancel melepas reservasi, cancel ongoing ditolak (BKG-12, BKG-13);
  - transisi ganda ditolak (BKG-14);
  - perubahan harga inventaris tidak mengubah snapshot booking lama (BKG-15);
  - barang arsip ditolak (BKG-16);
  - cek stok + insert booking atomik dalam satu transaksi;
  - persistence setelah close/reopen.
- Widget test untuk form, validasi, unavailable state, dan detail booking.

Jalankan sebelum selesai: `dart format lib test`, `flutter analyze`, `flutter test`. Laporkan hasil aktual. Jangan commit/push otomatis.
