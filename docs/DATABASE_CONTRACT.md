# DATABASE CONTRACT — EventRent

Sumber kebenaran schema dan aturan akses database.
Owner file/schema: **Pandu**. Anggota lain tidak boleh membuat database, schema, migration, atau model duplikat.

## 1. Ringkasan Database

- **Engine:** SQLite lokal persisten melalui `sqflite`.
- **Nama file:** `eventrent.db` (disimpan di `getDatabasesPath()`).
- **Implementasi:** `AppDatabase` di `lib/core/database/app_database.dart`.
- **Versi schema aktif:** `1` (`AppDatabase.databaseVersion`).
- **Foreign key:** aktif di setiap open melalui `PRAGMA foreign_keys = ON` pada `onConfigure`.
- **Mode delete:** `ON DELETE RESTRICT` dan `ON UPDATE RESTRICT` untuk menjaga integritas data historis (gunakan arsip/soft archive, bukan hapus fisik). **Pengecualian revisi UAS:** booking berstatus `cancelled` boleh dihapus permanen oleh admin melalui `BookingService.deleteCancelledBooking` dengan menghapus `booking_items` lalu `bookings` dalam satu transaksi; barang tanpa riwayat booking boleh dihapus permanen melalui `InventoryService.deleteRentalItem` dengan menghapus `stock_movements` lalu `rental_items` dalam satu transaksi; pelanggan tanpa riwayat booking boleh dihapus permanen melalui `CustomerService.deleteCustomer`. Status booking lain, barang/pelanggan yang direferensikan booking, dan data historis tetap tidak dihapus fisik.
- **Enum/status:** disimpan sebagai `TEXT` string eksplisit, bukan index.
- **Uang:** `INTEGER` rupiah, bukan `double`.
- **Tanggal date-only:** `TEXT` format `YYYY-MM-DD`.
- **Timestamp:** `TEXT` format ISO-8601.

## 2. Cara Mengakses Database (API Final)

Gunakan hanya `databaseProvider` (Riverpod) atau `AppDatabase` untuk test.

```dart
import 'package:event_rental_app/core/database/database_provider.dart';

// Di provider/service:
final db = ref.watch(databaseProvider);
final rows = await (await db.database).query('rental_items');

// Transaksi atomik:
await db.transaction((txn) async {
  // seluruh operasi yang saling bergantung
});
```

### `AppDatabase`

```dart
class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    String? path,
    int version = databaseVersion,
    Map<int, List<String>> migrations = const {},
  });

  static const int databaseVersion = 1;
  static const String databaseFileName = 'eventrent.db';

  bool get isOpen;
  Future<Database> get database;
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action);
  Future<void> close();
}
```

- Produksi: `AppDatabase()` memakai `databaseFactorySqflitePlugin`.
- Test SQLite nyata: `AppDatabase(factory: databaseFactoryFfi, path: tempPath)` setelah `sqfliteFfiInit()`.
- `version` dan `migrations` hanya untuk pengujian migration; produksi memakai default.
- Jangan membuka `openDatabase` langsung dari modul fitur.

### Riverpod provider

```dart
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => database.close());
  return database;
});
```

Semua modul wajib memakai provider ini:

```dart
final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(ref.watch(databaseProvider));
});
```

## 3. Schema Final (Versi 1)

### 3.1 `rental_items`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `name` | TEXT | NOT NULL, `length(trim(name)) > 0` |
| `category` | TEXT | nullable |
| `total_stock` | INTEGER | NOT NULL, `>= 0` |
| `daily_rent_price` | INTEGER | NOT NULL, `>= 0` |
| `replacement_price` | INTEGER | NOT NULL, `>= 0` |
| `description` | TEXT | nullable |
| `is_active` | INTEGER | NOT NULL DEFAULT 1, `IN (0, 1)` |
| `created_at` | TEXT | NOT NULL, ISO-8601 |
| `updated_at` | TEXT | NOT NULL, ISO-8601 |

### 3.2 `customers`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `name` | TEXT | NOT NULL, `length(trim(name)) > 0` |
| `phone` | TEXT | NOT NULL DEFAULT `''` |
| `address` | TEXT | nullable |
| `notes` | TEXT | nullable |
| `is_active` | INTEGER | NOT NULL DEFAULT 1, `IN (0, 1)` |
| `created_at` | TEXT | NOT NULL, ISO-8601 |
| `updated_at` | TEXT | NOT NULL, ISO-8601 |

### 3.3 `bookings`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `booking_code` | TEXT | NOT NULL, UNIQUE, `length(trim(booking_code)) > 0` |
| `customer_id` | INTEGER | NOT NULL, FK `customers(id)` RESTRICT |
| `start_date` | TEXT | NOT NULL, format `YYYY-MM-DD` |
| `end_date` | TEXT | NOT NULL, format `YYYY-MM-DD`, `end_date >= start_date` |
| `duration_days` | INTEGER | NOT NULL, `>= 1` |
| `rental_subtotal` | INTEGER | NOT NULL, `>= 0` |
| `discount_percent` | INTEGER | NOT NULL, `IN (0, 10)` |
| `discount_amount` | INTEGER | NOT NULL, `>= 0` |
| `rental_total` | INTEGER | NOT NULL, `>= 0` |
| `deposit_amount` | INTEGER | NOT NULL, `>= 0` |
| `status` | TEXT | NOT NULL, `IN ('booked','ongoing','returned','cancelled','rejected')` |
| `rejection_reason` | TEXT | nullable |
| `notes` | TEXT | nullable |
| `actual_return_date` | TEXT | nullable, format `YYYY-MM-DD` |
| `created_at` | TEXT | NOT NULL, ISO-8601 |
| `updated_at` | TEXT | NOT NULL, ISO-8601 |

### 3.4 `booking_items`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `booking_id` | INTEGER | NOT NULL, FK `bookings(id)` RESTRICT |
| `rental_item_id` | INTEGER | NOT NULL, FK `rental_items(id)` RESTRICT |
| `item_name_snapshot` | TEXT | NOT NULL, `length(trim(item_name_snapshot)) > 0` |
| `daily_rent_price_snapshot` | INTEGER | NOT NULL, `>= 0` |
| `replacement_price_snapshot` | INTEGER | NOT NULL, `>= 0` |
| `quantity` | INTEGER | NOT NULL, `> 0` |
| `line_subtotal` | INTEGER | NOT NULL, `>= 0` |

Unique constraint: `UNIQUE (booking_id, rental_item_id)` — satu barang hanya satu baris per booking.

### 3.5 `return_records`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `booking_id` | INTEGER | NOT NULL, UNIQUE, FK `bookings(id)` RESTRICT |
| `actual_return_date` | TEXT | NOT NULL, format `YYYY-MM-DD` |
| `damage_penalty_total` | INTEGER | NOT NULL, `>= 0` |
| `notes` | TEXT | nullable |
| `created_at` | TEXT | NOT NULL, ISO-8601 |

Unique constraint `booking_id` memastikan satu final return per booking.

### 3.6 `return_items`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `return_record_id` | INTEGER | NOT NULL, FK `return_records(id)` RESTRICT |
| `booking_item_id` | INTEGER | NOT NULL, UNIQUE, FK `booking_items(id)` RESTRICT |
| `good_quantity` | INTEGER | NOT NULL, `>= 0` |
| `damaged_quantity` | INTEGER | NOT NULL, `>= 0` |
| `lost_quantity` | INTEGER | NOT NULL, `>= 0` |
| `replacement_price_snapshot` | INTEGER | NOT NULL, `>= 0` |
| `penalty_amount` | INTEGER | NOT NULL, `>= 0` |

Validasi `good + damaged + lost == booking_items.quantity` dilakukan service dalam transaksi.

### 3.7 `stock_movements`

| Kolom | Tipe | Constraint |
|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT |
| `rental_item_id` | INTEGER | NOT NULL, FK `rental_items(id)` RESTRICT |
| `movement_type` | TEXT | NOT NULL, `IN ('restock','damage','loss','correction')` |
| `quantity_delta` | INTEGER | NOT NULL, `<> 0` |
| `reference_booking_id` | INTEGER | nullable, FK `bookings(id)` RESTRICT |
| `notes` | TEXT | nullable |
| `created_at` | TEXT | NOT NULL, ISO-8601 |

Aturan tanda yang ditegakkan CHECK:

- `restock`: `quantity_delta > 0`.
- `damage` / `loss`: `quantity_delta < 0`.
- `correction`: `quantity_delta <> 0` (positif atau negatif).

## 4. Foreign Keys

| Tabel | Kolom | Referensi | Delete/Update |
|---|---|---|---|
| `bookings` | `customer_id` | `customers(id)` | RESTRICT |
| `booking_items` | `booking_id` | `bookings(id)` | RESTRICT |
| `booking_items` | `rental_item_id` | `rental_items(id)` | RESTRICT |
| `return_records` | `booking_id` | `bookings(id)` | RESTRICT |
| `return_items` | `return_record_id` | `return_records(id)` | RESTRICT |
| `return_items` | `booking_item_id` | `booking_items(id)` | RESTRICT |
| `stock_movements` | `rental_item_id` | `rental_items(id)` | RESTRICT |
| `stock_movements` | `reference_booking_id` | `bookings(id)` | RESTRICT |

## 5. Index

Index wajib yang tersedia:

- `idx_customers_phone` pada `customers(phone)`
- `idx_bookings_status` pada `bookings(status)`
- `idx_bookings_start_date` pada `bookings(start_date)`
- `idx_bookings_end_date` pada `bookings(end_date)`
- `idx_bookings_customer_id` pada `bookings(customer_id)`
- `idx_booking_items_rental_item_id` pada `booking_items(rental_item_id)`
- `idx_return_records_actual_return_date` pada `return_records(actual_return_date)`
- `idx_return_items_return_record_id` pada `return_items(return_record_id)`
- `idx_stock_movements_rental_item_id` pada `stock_movements(rental_item_id)`
- `idx_stock_movements_reference_booking_id` pada `stock_movements(reference_booking_id)`

Unique constraint otomatis membuat index pada `bookings(booking_code)`, `return_records(booking_id)`, `booking_items(booking_id, rental_item_id)`, dan `return_items(booking_item_id)`.

## 6. Shared Models dan Mapping

Model di `lib/shared/models/` (owner: Pandu), semuanya memiliki `fromMap()` dan `toMap()`:

| File | Class | Tabel |
|---|---|---|
| `rental_item.dart` | `RentalItem` | `rental_items` |
| `customer.dart` | `Customer` | `customers` |
| `booking.dart` | `Booking` | `bookings` |
| `booking_item.dart` | `BookingItem` | `booking_items` |
| `booking_status.dart` | `BookingStatus` | kolom `bookings.status` |
| `return_record.dart` | `ReturnRecord` | `return_records` |
| `return_item.dart` | `ReturnItem` | `return_items` |
| `stock_movement.dart` | `StockMovement`, `StockMovementType` | `stock_movements` |

Aturan mapping:

- Key map = nama kolom snake_case.
- `is_active` disimpan sebagai integer `1`/`0`, di model sebagai `bool`.
- `BookingStatus` dan `StockMovementType` diserialisasi lewat `.value` (string eksplisit) dan di-parse lewat `fromValue()`; nilai tidak dikenal melempar `ArgumentError`.
- Field nullable di schema menjadi nullable di model.
- `id` nullable untuk record yang belum di-insert.

## 7. Aturan Tanggal, Reservation, dan Transaksi

### Tanggal

- Semua tanggal sewa disimpan `YYYY-MM-DD` (date-only).
- Rentang inklusif: `duration_days = end_date - start_date + 1` dalam hari.
- Perbandingan tanggal dilakukan sebagai string date-only `YYYY-MM-DD` (aman secara leksikografis).

### Reservasi stok per tanggal `D`

```text
available(item, D) = total_stock(item) - reserved_quantity(item, D)
```

Reservasi dihitung dari `booking_items.quantity`:

| Status | Rentang menahan stok |
|---|---|
| `booked` | `start_date <= D <= end_date` |
| `ongoing` | `start_date <= D` sampai actual return selesai (jika `actual_return_date` null, tahan untuk tanggal setelah `start_date`) |
| `returned` | `start_date <= D <= actual_return_date` |
| `cancelled` | tidak menahan |
| `rejected` | tidak menahan |

Booking tidak pernah mengurangi `rental_items.total_stock`. Stok hanya berkurang saat return untuk barang rusak/hilang atau penyesuaian inventaris.

### Transaksi wajib atomik

1. **Buat booking:** cek seluruh item dan seluruh tanggal, hitung harga, lalu simpan `bookings` + `booking_items` dalam satu transaction.
2. **Batalkan booking:** ubah status `booked -> cancelled` dalam transaksi.
   **Hapus booking cancelled (revisi UAS):** verifikasi status `cancelled`, hapus `booking_items` lalu `bookings` dalam transaksi.
3. **Return:** re-check status `ongoing` dan belum ada return, insert `return_records` + `return_items`, kurangi `total_stock` untuk damaged/lost, insert `stock_movements` negatif, update booking menjadi `returned` + `actual_return_date`, semua dalam satu transaksi.
4. **Penyesuaian inventaris:** update `total_stock` + insert `stock_movements` dalam satu transaksi.
5. **Hapus barang (revisi UAS):** verifikasi barang ada dan tidak direferensikan `booking_items`/`stock_movements.reference_booking_id`, hapus `stock_movements` lalu `rental_items` dalam satu transaksi.
6. **Hapus pelanggan (revisi UAS):** verifikasi pelanggan ada dan tidak direferensikan `bookings`, lalu hapus `customers` dalam satu transaksi.

Jika salah satu langkah gagal, seluruh transaksi rollback. Jangan melakukan cek stok di luar transaksi lalu insert booking setelahnya.

### Transisi status booking

```text
booked -> ongoing
booked -> cancelled
booked -> rejected (hanya hasil proses validasi/penolakan)
ongoing -> returned
```

Transisi lain dilarang. `cancelled`, `rejected`, `returned` bersifat final. `ongoing` tidak dapat dibatalkan lewat cancel biasa.

## 8. Aturan Migration

- Schema versi 1 dibuat di `onCreate` pada `AppDatabase`.
- Setelah migration dipakai/di-merge, **jangan edit migration lama**.
- Perubahan schema berikutnya:
  1. Naikkan `databaseVersion` (atau gunakan migration baru dari versi sebelumnya).
  2. Tambahkan statement SQL ke map migration di `AppDatabase` (dijalankan berurutan per versi).
  3. Perbarui `docs/DATABASE_CONTRACT.md` dan model terdampak.
  4. Tambahkan test migration yang membuktikan data lama tidak hilang.
- Downgrade dilarang dan melempar `StateError`.

## 9. Testing Database

- Unit test model: `test/shared/models/models_test.dart`.
- Test database SQLite nyata: `test/core/database/app_database_test.dart` (memakai `sqflite_common_ffi`, file database sementara, bukan mock).
- Cakupan wajib: semua tabel tersedia, foreign key aktif, unique constraint, check constraint, FK invalid ditolak, persistence setelah close/reopen, transaksi rollback/commit, migration tanpa kehilangan data, `PRAGMA foreign_key_check` kosong, `PRAGMA integrity_check` = `ok`.
