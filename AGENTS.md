# AGENTS.md — EventRent

Pedoman wajib seluruh agent OpenCode dan anggota tim (Pandu, Diktu, Dekrisna).

## 1. Project Identity

- **Nama aplikasi:** EventRent
- **Nama project Flutter:** `event_rental_app`
- **Organization/package:** `com.eventrent`
- **Platform:** Android
- **Bahasa UI:** Indonesia
- **Database:** SQLite lokal persisten (`eventrent.db`) melalui `sqflite`
- **Repository:** satu repository GitHub bersama; branch utama `main`

## 2. Sumber Kebenaran

Wajib baca sebelum mengubah file:

1. `docs/PRD_Team_Guide_EventRent.md` — sumber kebenaran utama.
2. `docs/DATABASE_CONTRACT.md` — schema final, index, foreign key, aturan transaksi.
3. `docs/MODULE_CONTRACT_BOOKING.md` — kontrak API modul Booking.
4. `docs/MODULE_CONTRACT_RETURNS_REPORTS.md` — kontrak API modul Returns & Reports.
5. `AGENTS.md` — aturan kerja, ownership, dan anti-duplikasi.

Jangan mengubah requirement PRD secara diam-diam. Jika implementasi bertentangan dengan PRD/kontrak, berhenti dan laporkan.

## 3. Tech Stack Aktual

Dikunci di `pubspec.yaml` / `pubspec.lock` (Flutter 3.41.9 stable, Dart 3.11.5):

| Komponen | Package | Versi |
|---|---|---|
| State management | `flutter_riverpod` | `^3.3.2` |
| Navigasi | `go_router` | `^17.5.0` |
| Database lokal | `sqflite` | `^2.4.2+1` |
| Path | `path` | `^1.9.1` |
| Grafik | `fl_chart` | `^1.3.2` |
| Format tanggal/angka | `intl` | `^0.20.3` |
| Test | `flutter_test` | SDK Flutter |
| Lint | `flutter_lints` | `^6.0.0` |
| SQLite test desktop | `sqflite_common_ffi` | `^2.4.0+3` (dev) |

Jangan menambah, menghapus, atau meng-upgrade dependency tanpa persetujuan Pandu.

## 4. Arsitektur

Feature-first:

```text
lib/
  main.dart                 # entry point, ProviderScope
  app.dart                  # MaterialApp.router
  core/
    database/               # AppDatabase + databaseProvider
    router/                 # go_router + AppRoutes + shell/placeholder
    theme/                  # AppTheme
    widgets/                # common loading/empty/error widgets
  shared/
    models/                 # model bersama + BookingStatus/StockMovementType
  features/
    inventory/              # Pandu
    customers/              # Pandu
    bookings/               # Diktu
    returns/                # Dekrisna
    reports/                # Dekrisna
```

Setiap fitur memakai folder `services/`, `providers/`, `screens/`, `widgets/`; `bookings/` dan `returns/` boleh memiliki `models/` hanya untuk input/draft model khusus modul. Logic bisnis tidak boleh berada di widget.

## 5. Aturan Anti-Duplikasi

**JANGAN:**

- Membuat project Flutter baru atau menjalankan `flutter create` lagi.
- Membuat folder project bersarang.
- Membuat database, schema, migration, atau `AppDatabase` kedua.
- Membuat model kedua untuk `RentalItem`, `Customer`, `Booking`, `BookingItem`, `BookingStatus`, `ReturnRecord`, `ReturnItem`, `StockMovement`, `StockMovementType`.
- Membuat service/provider/router/theme duplikat.
- Menyalin perhitungan harga, diskon, deposit, ketersediaan, atau denda ke modul lain.
- Mengubah file di luar ownership tanpa persetujuan Pandu.
- Menghapus file existing atau mengubah histori Git.

Semua modul wajib memakai `databaseProvider` dan model di `lib/shared/models/`.

## 6. Ownership File

| Path | Owner | Anggota lain |
|---|---|---|
| `AGENTS.md`, `README.md` | Pandu | Usul perubahan via PR |
| `pubspec.yaml`, `pubspec.lock` | Pandu | Ajukan dependency ke Pandu |
| `lib/main.dart`, `lib/app.dart` | Pandu | Jangan edit |
| `lib/core/database/**` | Pandu | Jangan edit |
| `lib/core/router/**` | Pandu | Kirim instruksi route ke Pandu |
| `lib/core/theme/**` | Pandu | Gunakan theme existing |
| `lib/core/widgets/**` | Pandu | Jangan edit |
| `lib/shared/models/**` | Pandu | Jangan edit/buat duplikat |
| `lib/features/inventory/**`, `test/features/inventory/**` | Pandu | Jangan edit |
| `lib/features/customers/**`, `test/features/customers/**` | Pandu | Jangan edit |
| `lib/features/bookings/**`, `test/features/bookings/**` | Diktu | Jangan edit |
| `lib/features/returns/**`, `test/features/returns/**` | Dekrisna | Jangan edit |
| `lib/features/reports/**`, `test/features/reports/**` | Dekrisna | Jangan edit |
| `test/shared/models/**`, `test/core/**` | Pandu | Jangan edit |
| `docs/DATABASE_CONTRACT.md` | Pandu | Usul perubahan ke Pandu |
| `docs/MODULE_CONTRACT_BOOKING.md` | Pandu + Diktu | Koordinasi |
| `docs/MODULE_CONTRACT_RETURNS_REPORTS.md` | Pandu + Dekrisna | Koordinasi |

Jika butuh perubahan di luar ownership: **berhenti**, laporkan alasan dan usulan diff. Jangan refactor lintas modul otomatis.

## 7. Database Safety Rules

- Satu-satunya akses database: `AppDatabase` di `lib/core/database/app_database.dart` lewat `databaseProvider` di `lib/core/database/database_provider.dart`.
- Schema aktif: **versi 1**, tujuh tabel: `rental_items`, `customers`, `bookings`, `booking_items`, `return_records`, `return_items`, `stock_movements`.
- Foreign key wajib aktif (`PRAGMA foreign_keys = ON` di `onConfigure`); gunakan `ON DELETE RESTRICT`.
- Jangan mengedit migration/schema lama setelah dipakai. Perubahan schema harus migration versi baru di `AppDatabase` dan diperbarui di `docs/DATABASE_CONTRACT.md`.
- Semua perubahan yang saling bergantung wajib dalam satu `AppDatabase.transaction(...)`:
  - cek ketersediaan + simpan booking/items;
  - pembatalan booking;
  - penyimpanan return + denda + update stok + stock movement + update status booking;
  - penyesuaian inventaris + stock movement.
- Jangan pernah stok negatif. Jangan pernah mengurangi `total_stock` saat booking dibuat; booking hanya menahan stok lewat status dan rentang tanggal.
- Semua uang adalah `int` rupiah. Tanggal sewa date-only `YYYY-MM-DD`. Timestamp ISO-8601.
- Test database wajib memakai SQLite nyata (`sqflite_common_ffi`), bukan mock.

## 8. Business Rules Ringkas (Sesuai PRD)

- Rentang tanggal **inklusif**: `durationDays = endDate - startDate + 1` (date-only).
- `stok tersedia(item, tanggal) = total_stock - reserved_quantity(item, tanggal)`.
- Booking baru hanya diterima jika `available >= requested` untuk **seluruh item dan seluruh tanggal** dalam rentang.
- Reservasi: `booked` menahan `start_date..end_date`; `ongoing` menahan `start_date` sampai actual return selesai; `returned` menahan `start_date..actual_return_date`; `cancelled` dan `rejected` tidak menahan.
- `lineSubtotal = quantity × dailyRentPriceSnapshot × durationDays`.
- Diskon 10% dari `rentalSubtotal` jika durasi >= 3 hari; 0% jika 1–2 hari.
- `rentalTotal = rentalSubtotal - discountAmount`.
- Deposit 20% dari `rentalTotal` setelah diskon, dibulatkan **ke atas** ke kelipatan Rp1.000: `rentalTotal == 0 ? 0 : ((rentalTotal + 4999) ~/ 5000) * 1000`.
- Deposit adalah bagian dari total sewa, bukan pendapatan tambahan; tidak boleh dihitung dua kali.
- Harga sewa, nama barang, dan harga ganti disimpan sebagai snapshot di `booking_items`.
- Return: `good + damaged + lost == quantity` untuk setiap booking item; semua kuantitas >= 0.
- Denda item = `(damaged + lost) × replacementPriceSnapshot`; denda total = jumlah seluruh item.
- Barang baik tidak menambah `total_stock`; barang rusak/hilang mengurangi `total_stock` dan dicatat sebagai stock movement negatif.
- Satu final return per booking; hanya booking `ongoing` yang bisa direturn.
- Status booking: `booked`, `ongoing`, `returned`, `cancelled`, `rejected` (disimpan sebagai string eksplisit).
- Laporan: hanya booking `returned`; pendapatan sewa = `rental_total`; pendapatan denda = `damage_penalty_total`; filter periode inklusif berdasarkan `actual_return_date`.

Detail lengkap: `docs/PRD_Team_Guide_EventRent.md`.

## 9. Testing Requirements

Sebelum selesai, wajib jalankan dan laporkan hasil aktual:

```bash
dart format lib test
flutter analyze
flutter test
```

- Setiap fitur wajib memiliki unit/integration/widget test yang relevan.
- Test database wajib memakai SQLite nyata (`sqflite_common_ffi`), bukan mock.
- Jangan menghapus test existing untuk membuat suite lulus.
- Jangan mengklaim test lulus sebelum benar-benar menjalankannya.
- Ikuti test matrix PRD (INV, CUS, BKG, RET, REP) dan database/integration tests.

## 10. Git Workflow

- Branch kerja: `feat/pandu-foundation-inventory`, `feat/diktu-booking`, `feat/dekrisna-returns-reports`.
- Jangan berpindah branch otomatis.
- Jangan `git commit`, `git push`, `git merge`, `git reset --hard`, `git clean -fd`, atau `git push --force` otomatis tanpa instruksi manusia.
- Stage hanya folder milik sendiri; jangan `git add .` membabi buta.
- Gunakan Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `refactor:`, `chore:`).
- Review `git diff` sebelum commit.

## 11. Aturan Sebelum Membuat/Mengubah File

1. Pastikan terminal di root repository yang memiliki `pubspec.yaml`.
2. Periksa `git status` dan branch aktif.
3. Baca `AGENTS.md`, PRD, dan contract terkait.
4. Periksa struktur folder existing dan file yang bisa dipakai ulang.
5. Pastikan file target berada dalam ownership.
6. Jangan membuat implementasi duplikat; ubah file existing secara minimal.
7. Jangan mengubah requirement bisnis atau schema tanpa persetujuan.
8. Setelah perubahan: format, analyze, test, lalu laporkan file yang dibuat/diubah dan hasil aktual.
