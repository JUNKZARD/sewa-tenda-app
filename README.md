

# Sewa Tenda App

Aplikasi mobile untuk usaha penyewaan perlengkapan acara (tenda, kursi, meja, dekorasi). Dipakai admin untuk mengelola barang, mencatat booking, memproses pengembalian, dan melihat pendapatan. Berjalan tanpa internet.

Tugas mata kuliah Pemrograman Mobile.

## Fitur
- [ ] Inventaris barang: nama, stok total, harga sewa per hari, harga ganti
- [ ] Booking dengan pengecekan stok per tanggal
- [ ] Hitung diskon dan deposit otomatis
- [ ] Pengembalian barang dan denda kerusakan atau kehilangan
- [ ] Laporan pendapat

## Aturan bisnis
 
Stok tersedia = stok total dikurangi jumlah yang disewa pada tanggal tersebut.
Booking ditolak jika ada satu tanggal dalam rentang sewa yang stoknya tidak cukup.
Sewa 3 hari atau lebih mendapat diskon 10%.
Deposit 20% dari total, dibulatkan ke atas ke kelipatan Rp1.000.
Barang rusak atau hilang didenda sebesar harga ganti per barang.
## Teknologi

- Flutter 3.41.9 stable (Dart 3.11.5), target Android
- Riverpod (`flutter_riverpod`), `go_router`
- SQLite lokal (`sqflite`), `path`
- `fl_chart`, `intl`
- `flutter_test`, `sqflite_common_ffi` (dev, untuk test SQLite nyata)

## Cara menjalankan

Siapkan Flutter SDK serta emulator atau HP Android.

```bash
git clone <url-repo>
cd sewa-tenda-app
flutter pub get
flutter run
```

## Pengujian

```bash
dart format lib test
flutter analyze
flutter test
```

## Struktur folder

```text
lib/
  main.dart, app.dart
  core/
    database/   AppDatabase + databaseProvider
    router/     go_router + AppRoutes + shell/placeholder
    theme/      AppTheme Material 3
    widgets/    common loading/empty/error widgets
  shared/
    models/     model bersama (fromMap/toMap)
  features/
    inventory/  Pandu
    customers/  Pandu
    bookings/   Diktu
    returns/    Dekrisna
    reports/    Dekrisna
test/
  shared/models/
  core/database/
  features/
docs/
  PRD_Team_Guide_EventRent.md
  DATABASE_CONTRACT.md
  MODULE_CONTRACT_BOOKING.md
  MODULE_CONTRACT_RETURNS_REPORTS.md
```

Pedoman kerja dan ownership file: lihat `AGENTS.md`.

## Status fondasi (Phase 1)

Fondasi project, database SQLite versi 1 (7 tabel), model bersama, Riverpod database provider, router dasar, theme, dan test database/model sudah tersedia. Implementasi modul Booking, Returns, Reports, Inventory, dan Customers dikerjakan pada fase berikutnya sesuai pembagian tugas.

 Tim PONG
Nama	(NIM)	Tanggung jawab
Anak Agung Gde Agung Pandu Aria Putra (2401020090)	-	Inventaris dan database
Gede Krisna Citha Darma Wacika (2401020079)	-	Booking
Putu Hendrika Sastra Wiguna (2401020093)	-	Pengembalian dan laporan
Alur kerja Git

Setiap fitur dikerjakan di branch feat/<nama>-<fitur>, lalu digabung ke main lewat pull request setelah ditinjau anggota lain.