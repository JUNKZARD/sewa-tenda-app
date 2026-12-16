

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
Teknologi
Flutter (Android)
SQLite (sqflite)
Cara menjalankan

## Siapkan Flutter SDK serta emulator atau HP Android.

bash
git clone <url-repo>
cd sewa-tenda-app
flutter pub get
flutter run
Pengujian
bash
flutter analyze
flutter test
Struktur folder
lib/
  core/       database, tema, format
  models/     model data
  logic/      perhitungan biaya dan stok
  data/       repository
  features/   layar per modul
test/
docs/         PRD dan rencana sprint

 Tim PONG
Nama	(NIM)	Tanggung jawab
Anak Agung Gde Agung Pandu Aria Putra (2401020090)	-	Inventaris dan database
Gede Krisna Citha Darma Wacika (2401020079)	-	Booking
Putu Hendrika Sastra Wiguna (2401020093)	-	Pengembalian dan laporan
Alur kerja Git

Setiap fitur dikerjakan di branch feat/<nama>-<fitur>, lalu digabung ke main lewat pull request setelah ditinjau anggota lain.