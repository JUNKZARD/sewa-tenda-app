# MODULE CONTRACT — Returns, Damage Penalties & Reports (Dekrisna)

Kontrak final modul Pengembalian/Denda dan Laporan Pendapatan. Owner implementasi: **Dekrisna**.
Pandu mengatur kontrak dan integrasi root/router.

## 1. Scope dan Ownership

Dekrisna hanya boleh membuat/mengubah:

- `lib/features/returns/**` (`services/`, `providers/`, `screens/`, `widgets/`, `models/`)
- `lib/features/reports/**` (`services/`, `providers/`, `screens/`, `widgets/`)
- `test/features/returns/**`
- `test/features/reports/**`
- `docs/MODULE_CONTRACT_RETURNS_REPORTS.md` (koordinasi dengan Pandu)

**Dilarang edit:** `lib/core/**`, `lib/shared/models/**`, `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/app.dart`, `lib/features/inventory/**`, `lib/features/customers/**`, `lib/features/bookings/**`.

Jika butuh perubahan schema, shared model, route, theme, atau dependency: ajukan ke Pandu. Jangan membuat `ReturnRecord`, `ReturnItem`, `Booking`, atau database kedua.

## 2. Shared Models yang Wajib Dipakai

Dari `lib/shared/models/` (jangan diduplikasi):

- `Booking`, `BookingItem`, `BookingStatus`
- `ReturnRecord`, `ReturnItem`
- `RentalItem`
- `StockMovement`, `StockMovementType`

Input khusus returns yang diizinkan di `lib/features/returns/models/`:

```dart
// lib/features/returns/models/return_item_input.dart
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
```

## 3. Database Access

Gunakan hanya `databaseProvider` dan `AppDatabase.transaction(...)`. Lihat `docs/DATABASE_CONTRACT.md`.

## 4. API `ReturnService` (Final)

```dart
class ReturnService {
  ReturnService(
    this._database, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;
}

Future<ReturnRecord> completeReturn({
  required int bookingId,
  required DateTime actualReturnDate,
  required List<ReturnItemInput> items,
  String? notes,
});

Future<ReturnRecord?> getReturnByBookingId(int bookingId);

Future<List<ReturnItem>> getReturnItems(int returnRecordId);

/// Booking berstatus ongoing yang belum memiliki return record.
Future<List<Booking>> getReturnableBookings();
```

Provider wajib:

```dart
final returnServiceProvider = Provider<ReturnService>((ref) {
  return ReturnService(ref.watch(databaseProvider));
});
```

Error validasi/status/not found: lempar `ReturnValidationException` dengan `message` berbahasa Indonesia yang jelas. Jangan menelan error dengan catch kosong.

## 5. Aturan `completeReturn`

### Validasi (sebelum/selama transaksi)

1. Booking ada.
2. Status booking wajib `ongoing`. Booking `booked`, `returned`, `cancelled`, `rejected` ditolak.
3. Belum ada `return_records` untuk `booking_id` tersebut (satu final return per booking).
4. `actualReturnDate` dinormalisasi ke date-only `YYYY-MM-DD` dan tidak boleh sebelum `booking.start_date`.
5. `items` harus mencakup **setiap** `booking_items` milik booking tepat satu kali; tidak boleh ada `bookingItemId` asing/duplikat/kurang.
6. Untuk setiap item: `goodQuantity >= 0`, `damagedQuantity >= 0`, `lostQuantity >= 0` (integer), dan `goodQuantity + damagedQuantity + lostQuantity == quantity` booking item.
7. `replacementPriceSnapshot` diambil dari `booking_items.replacement_price_snapshot` (bukan harga ganti inventaris terkini).
8. `penaltyAmount = (damagedQuantity + lostQuantity) * replacementPriceSnapshot`.
9. `damagePenaltyTotal = sum(penaltyAmount)` seluruh item.
10. Semua perhitungan integer rupiah.

### Satu SQLite transaction (atomik)

1. Re-check booking masih `ongoing`.
2. Re-check belum ada return record untuk booking tersebut.
3. Validasi seluruh detail kuantitas dan item.
4. Insert `return_records` (`booking_id`, `actual_return_date`, `damage_penalty_total`, `notes`, `created_at`).
5. Insert seluruh `return_items` (`return_record_id`, `booking_item_id`, `good_quantity`, `damaged_quantity`, `lost_quantity`, `replacement_price_snapshot`, `penalty_amount`).
6. Untuk setiap item, kurangi `rental_items.total_stock` sebesar `damagedQuantity + lostQuantity` (hanya jika > 0).
7. Insert `stock_movements` negatif dengan `reference_booking_id = bookingId`:
   - jika `damagedQuantity > 0`: `movement_type = 'damage'`, `quantity_delta = -damagedQuantity`;
   - jika `lostQuantity > 0`: `movement_type = 'loss'`, `quantity_delta = -lostQuantity`.
8. Update `bookings`: `status = 'returned'`, `actual_return_date = actualReturnDate`, `updated_at`.
9. Semua berhasil atau seluruhnya rollback.

### Aturan stok penting

- Barang kembali **baik** tidak menambah `total_stock` (stok tidak pernah dikurangi saat booking).
- Barang rusak/hilang mengurangi `total_stock`; jika stok tidak cukup sehingga melanggar CHECK `total_stock >= 0`, transaksi gagal dan rollback.
- Jangan mengubah status booking lain secara otomatis.
- Jika pengurangan stok membuat booking mendatang berpotensi kekurangan stok, tampilkan **peringatan konflik stok** di UI returns untuk diselesaikan admin. Jangan membatalkan atau mengubah booking lain diam-diam.
- Return kedua untuk booking yang sama wajib ditolak (dijaga unique constraint + pengecekan transaksi + status).

## 6. API dan Model `ReportService` (Final)

Definisi pendapatan (tidak boleh berbeda):

- Hanya booking berstatus `returned` yang diakui.
- `rentalRevenue = SUM(bookings.rental_total)` untuk booking returned pada periode.
- `penaltyRevenue = SUM(return_records.damage_penalty_total)` untuk booking returned pada periode.
- `totalRevenue = rentalRevenue + penaltyRevenue`.
- `returnedBookingCount = COUNT(bookings returned)` pada periode.
- Deposit adalah bagian dari `rental_total`; **tidak boleh ditambahkan lagi** ke pendapatan.
- `booked`, `ongoing`, `cancelled`, `rejected` tidak dihitung.
- Filter periode inklusif berdasarkan `actual_return_date` (`startDate <= actual_return_date <= endDate`, date-only `YYYY-MM-DD`).
- Query laporan read-only; tidak boleh mengubah data.

Model laporan di `lib/features/reports/models/`:

```dart
enum ReportGroupBy { daily, monthly }

class RevenueSummary {
  const RevenueSummary({
    required this.rentalRevenue,
    required this.penaltyRevenue,
    required this.totalRevenue,
    required this.returnedBookingCount,
  });

  final int rentalRevenue;
  final int penaltyRevenue;
  final int totalRevenue;
  final int returnedBookingCount;
}

class RevenueSeriesPoint {
  const RevenueSeriesPoint({
    required this.periodKey,
    required this.label,
    required this.rentalRevenue,
    required this.penaltyRevenue,
    required this.totalRevenue,
  });

  final String periodKey; // daily: YYYY-MM-DD; monthly: YYYY-MM
  final String label;
  final int rentalRevenue;
  final int penaltyRevenue;
  final int totalRevenue;
}

class PopularItemReport {
  const PopularItemReport({
    required this.rentalItemId,
    required this.itemName,
    required this.totalQuantity,
  });

  final int rentalItemId;
  final String itemName;
  final int totalQuantity;
}
```

Service:

```dart
class ReportService {
  ReportService(this._database);
  final AppDatabase _database;
}

Future<RevenueSummary> getRevenueSummary(DateTime startDate, DateTime endDate);

Future<List<RevenueSeriesPoint>> getRevenueSeries(
  DateTime startDate,
  DateTime endDate,
  ReportGroupBy groupBy,
);

Future<List<PopularItemReport>> getMostRentedItems(
  DateTime startDate,
  DateTime endDate, {
  int limit = 10,
});
```

Ketentuan laporan:

- `startDate`/`endDate` dinormalisasi ke `YYYY-MM-DD`; jika `startDate > endDate`, lempar `ReportValidationException` (atau kosongkan? gunakan exception validasi yang jelas).
- `getRevenueSummary` periode tanpa transaksi mengembalikan semua nilai `0`.
- `getRevenueSeries` mengembalikan list kosong jika tidak ada data; data diurutkan ascending berdasarkan periode. Daily group by `YYYY-MM-DD`; monthly group by `YYYY-MM`. Setiap point memuat `rentalRevenue`, `penaltyRevenue`, `totalRevenue`.
- `getMostRentedItems` dihitung dari `SUM(booking_items.quantity)` untuk booking `returned` pada periode, dikelompokkan per `rental_item_id`, diurutkan `totalQuantity DESC`, dibatasi `limit`. Nama item diambil dari `booking_items.item_name_snapshot`/`rental_items.name` yang konsisten.
- Provider wajib: `reportServiceProvider = Provider<ReportService>((ref) => ReportService(ref.watch(databaseProvider)));`
- Laporan tidak boleh memakai angka hardcoded/dummy.

## 7. UI dan Route

- Screen modul returns di `lib/features/returns/screens/`, modul reports di `lib/features/reports/screens/`.
- Root router sudah menyediakan `/returns` dan `/reports` dengan placeholder. **Dekrisna tidak mengedit router.** Serahkan nama class screen dan path ke Pandu untuk integrasi builder route.
- Gunakan `AppTheme`, common widgets `lib/core/widgets/app_state_widgets.dart`, format Rupiah `intl`, dan `fl_chart` untuk grafik laporan (data dari query SQLite, bukan dummy).
- Return form memuat kuantitas baik/rusak/hilang per item, ringkasan denda, validasi, dan dialog konfirmasi simpan.
- Loading/empty/error state wajib tersedia; tombol aksi harus berfungsi.

## 8. Test Wajib

### Returns (`test/features/returns/**`)

- Return normal semua barang baik → denda 0, `total_stock` tidak berubah (RET-01).
- 2 rusak + 1 hilang, harga ganti snapshot Rp35.000 → denda Rp105.000, stok berkurang 3, movement negatif tercatat (RET-02, RET-11).
- Good + damaged + lost kurang / lebih dari quantity → ditolak (RET-03, RET-04).
- Quantity negatif → ditolak (RET-05).
- Return booking `booked` → ditolak (RET-06).
- Return booking `ongoing` valid → berhasil (RET-07).
- Return kedua → ditolak (RET-08).
- Perubahan harga ganti inventaris setelah booking tidak mengubah denda (RET-09).
- Kegagalan DB saat update stok → seluruh transaksi rollback (RET-10).
- Persistence setelah close/reopen.

### Reports (`test/features/reports/**`)

- Booking returned masuk laporan (REP-01).
- Booked/ongoing/cancelled/rejected tidak masuk (REP-02..04).
- Denda terpisah dari pendapatan sewa (REP-05).
- Deposit tidak double count (REP-06).
- Filter tanggal awal dan akhir inklusif (REP-07).
- Periode kosong → total nol dan empty state (REP-08).
- Barang terlaris berdasarkan total quantity benar (REP-09).
- Query laporan tidak mengubah data (REP-10).
- Grafik/series membaca hasil query SQLite nyata.

Gunakan SQLite nyata via `sqflite_common_ffi`. Jalankan `dart format lib test`, `flutter analyze`, `flutter test`. Laporkan hasil aktual. Jangan commit/push otomatis.
