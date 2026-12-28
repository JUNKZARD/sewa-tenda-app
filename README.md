# Sewa Tenda App

Aplikasi mobile untuk usaha penyewaan perlengkapan acara (tenda, kursi, meja, dekorasi). Dipakai admin untuk mengelola barang, pelanggan, booking, pengembalian, dan laporan pendapatan. Seluruh data tersimpan lokal di SQLite dan aplikasi berjalan tanpa internet.

Tugas mata kuliah Pemrograman Mobile — Kelompok 5 (UMKM).

## Penjelasan aplikasi

Sewa Tenda App adalah aplikasi administrasi penyewaan barang acara yang berjalan sepenuhnya offline di Android. Semua data (barang, pelanggan, booking, pengembalian, dan transaksi stok) disimpan di database SQLite lokal perangkat, sehingga tetap tersedia setelah aplikasi ditutup dan dibuka kembali tanpa memerlukan server atau koneksi internet.

Alur penggunaan aplikasi:

1. **Inventaris** — admin mencatat barang yang disewakan beserta stok total, harga sewa per hari, dan harga ganti.
2. **Pelanggan** — admin mencatat data pelanggan yang akan menyewa.
3. **Booking** — admin memilih pelanggan, rentang tanggal sewa, dan barang beserta jumlahnya. Aplikasi memeriksa ketersediaan stok untuk seluruh barang pada seluruh tanggal sewa, lalu menghitung subtotal, diskon, total sewa, dan deposit secara otomatis.
4. **Pengembalian** — untuk booking yang sedang berjalan (`ongoing`), admin mencatat jumlah barang yang kembali baik, rusak, atau hilang. Aplikasi menghitung denda berdasarkan snapshot harga ganti saat booking dan mengurangi stok total untuk barang rusak/hilang.
5. **Laporan** — admin melihat pendapatan sewa dan denda dari booking yang sudah selesai (`returned`) pada periode tertentu, lengkap dengan grafik dan barang terlaris.

### Penjelasan modul

- **Dashboard:** menampilkan ringkasan jumlah jenis barang aktif, total unit stok, pelanggan aktif, jumlah booking per status, pendapatan bulan berjalan, aksi cepat, dan daftar booking terbaru.
- **Inventaris:** tambah/ubah barang, penyesuaian stok (restock/koreksi), riwayat pergerakan stok, arsip barang, hapus permanen barang yang belum memiliki riwayat booking, serta cek ketersediaan stok per tanggal.
- **Pelanggan:** tambah/ubah pelanggan, pencarian/filter, arsip pelanggan, hapus permanen pelanggan yang belum memiliki riwayat booking, dan riwayat penyewaan pelanggan.
- **Booking:** membuat booking multi-item, mengecek stok per tanggal secara inklusif, menghitung diskon dan deposit otomatis, memulai sewa (`booked` → `ongoing`), membatalkan booking (`booked` → `cancelled`), dan menghapus permanen booking yang sudah dibatalkan.
- **Pengembalian:** memproses pengembalian final satu kali per booking, mencatat barang baik/rusak/hilang, menghitung denda, mengurangi stok, mencatat pergerakan stok negatif, dan memberi peringatan jika stok berkurang memengaruhi booking mendatang.
- **Laporan:** ringkasan pendapatan sewa dan denda, filter periode (hari ini, 7 hari, 30 hari, bulan ini, atau kustom), grafik harian/bulanan, dan daftar barang terlaris berdasarkan total kuantitas yang dikembalikan.

### Status booking

| Status | Arti | Menahan stok? |
|---|---|---|
| `booked` | Booking diterima, belum berjalan | Ya, pada `start_date..end_date` |
| `ongoing` | Barang sudah diserahkan/sedang disewa | Ya, dari `start_date` sampai barang dikembalikan |
| `returned` | Barang sudah dikembalikan dan final | Ya, pada `start_date..actual_return_date` |
| `cancelled` | Booking belum berjalan lalu dibatalkan admin | Tidak |
| `rejected` | Booking ditolak karena stok tidak mencukupi | Tidak |

Transisi status yang valid:

```text
booked -> ongoing -> returned
booked -> cancelled
booked -> rejected (hasil pengecekan stok saat booking dibuat)
```

## Aturan bisnis

- **Rentang tanggal inklusif:** `durationDays = endDate - startDate + 1`. Contoh: 10–11 berarti 2 hari; 10–12 berarti 3 hari.
- **Stok tersedia per tanggal:** `available(item, tanggal) = total_stock - reserved_quantity(item, tanggal)`.
- **Penolakan booking:** booking baru diterima hanya jika `available >= requested` untuk seluruh barang pada seluruh tanggal dalam rentang sewa. Jika satu barang pada satu tanggal kurang, seluruh booking ditolak (tidak ada reservasi sebagian).
- **Booking tidak mengurangi `total_stock`:** booking hanya menahan stok lewat status dan rentang tanggal.
- **Subtotal item:** `quantity × dailyRentPriceSnapshot × durationDays`.
- **Diskon:** 10% dari `rentalSubtotal` jika durasi ≥ 3 hari; 0% jika 1–2 hari.
- **Total sewa:** `rentalTotal = rentalSubtotal - discountAmount`.
- **Deposit:** 20% dari `rentalTotal` setelah diskon, dibulatkan ke atas ke kelipatan Rp1.000:
  `rentalTotal == 0 ? 0 : ((rentalTotal + 4999) ~/ 5000) * 1000`.
- **Deposit bukan pendapatan tambahan:** deposit adalah bagian dari total sewa dan tidak boleh dihitung dua kali.
- **Snapshot harga:** nama barang, harga sewa harian, dan harga ganti disimpan saat booking dibuat sehingga perubahan harga inventaris tidak mengubah booking lama.
- **Pengembalian:** `good + damaged + lost == quantity` untuk setiap barang booking; jumlah tidak boleh negatif.
- **Denda:** `(damaged + lost) × replacementPriceSnapshot` per barang; total denda adalah jumlah seluruh barang.
- **Stock movement:** barang baik tidak menambah `total_stock`; barang rusak/hilang mengurangi `total_stock` dan dicatat sebagai pergerakan stok negatif (`damage`/`loss`).
- **Laporan:** hanya menghitung booking berstatus `returned`; pendapatan sewa = `rental_total`, pendapatan denda = `damage_penalty_total`; filter periode inklusif berdasarkan `actual_return_date`.

### Contoh perhitungan wajib

- 100 kursi × Rp5.000 × 2 hari = **Rp1.000.000**, deposit 20% = **Rp200.000**.
- 100 kursi × Rp5.000 × 3 hari = Rp1.500.000 − diskon 10% Rp150.000 = **Rp1.350.000**, deposit = **Rp270.000**.
- Total setelah diskon Rp1.001.000 → deposit 20% Rp200.200 dibulatkan ke atas menjadi **Rp201.000**.
- Stok 300, tersewa 250 pada tanggal 10–11, lalu ada permintaan 100 pada tanggal 11–12 → ditolak karena pada tanggal 11 tersedia hanya 50.

## Fitur

- [x] Dashboard ringkasan statistik, aksi cepat, dan booking terbaru
- [x] Inventaris barang: nama, kategori, stok total, harga sewa per hari, harga ganti, penyesuaian stok, riwayat pergerakan stok, arsip, dan hapus permanen barang tanpa riwayat booking
- [x] Ketersediaan stok per tanggal pada detail barang
- [x] Pelanggan: tambah, ubah, arsip, hapus permanen pelanggan tanpa riwayat booking, pencarian/filter, dan riwayat penyewaan
- [x] Booking dengan pengecekan stok per tanggal untuk setiap barang
- [x] Hitung diskon dan deposit otomatis
- [x] Jumlah barang booking dapat diubah dengan tombol +/- atau diketik langsung
- [x] Status booking: booked, ongoing, returned, cancelled, rejected
- [x] Admin dapat menghapus permanen booking yang sudah dibatalkan (cancelled)
- [x] Pengembalian barang dan denda kerusakan atau kehilangan
- [x] Laporan pendapatan: ringkasan, grafik harian/bulanan, filter periode, dan barang terlaris

## Teknologi

- Flutter stable (Dart), target Android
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

## Build dan instalasi APK

```bash
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/sewa-tenda-app-v1.0.0.apk
```

Salin APK ke HP Android, izinkan instalasi dari sumber tidak dikenal, lalu pasang. Panduan singkat tersedia di `release/README-INSTALL.txt`. Aplikasi tidak memerlukan koneksi internet dan data tetap tersimpan setelah aplikasi ditutup.

---

# Panduan pengujian

Naskah lengkap demo video beserta pembagian peran Pandu, Diktu, dan Krisna tersedia di [`docs/NASKAH_DEMO_VIDEO.md`](docs/NASKAH_DEMO_VIDEO.md) dan versi PDF siap bagikan di [`docs/Naskah_Demo_Video_Sewa_Tenda_App.pdf`](docs/Naskah_Demo_Video_Sewa_Tenda_App.pdf).

Pengujian dapat dilakukan dengan dua cara: pengujian otomatis melalui terminal dan pengujian manual langsung di HP Android.

## A. Pengujian otomatis

Jalankan dari root repository:

```bash
dart format lib test
flutter analyze
flutter test
```

Hasil yang diharapkan:

- `dart format`: tidak ada error format.
- `flutter analyze`: `No issues found!`.
- `flutter test`: seluruh test lulus (`+129: All tests passed!` pada versi terakhir).

Cakupan test otomatis:

| Area | Lokasi test | Cakupan utama |
|---|---|---|
| Database & model | `test/core/`, `test/shared/` | Schema 7 tabel, foreign key, constraint, rollback, persistence |
| Inventaris | `test/features/inventory/` | INV-01..09, stok, movement, arsip, hapus permanen, widget form/detail |
| Pelanggan | `test/features/customers/` | CUS-01..06, validasi, arsip, hapus permanen, widget form/detail |
| Booking | `test/features/bookings/` | BKG-01..16, contoh dosen, multi-item, transaksi, widget ketik jumlah, hapus cancelled |
| Pengembalian | `test/features/returns/` | RET-01..11, denda snapshot, rollback, konflik stok, widget form |
| Laporan | `test/features/reports/` | REP-01..10, filter inklusif, series, barang terlaris, widget grafik |
| Dashboard | `test/features/dashboard/` | Statistik SQLite nyata dan booking terbaru |
| Aplikasi | `test/widget_test.dart` | Dashboard, navigasi 5 tab, modul nyata |

Menjalankan test tertentu:

```bash
flutter test test/features/bookings
flutter test test/features/returns
flutter test test/features/reports
flutter test test/features/dashboard
flutter test test/widget_test.dart
```

## B. Pengujian manual di HP Android

### Persiapan

1. Pasang APK terbaru dari `release/sewa-tenda-app-v1.0.0.apk`.
2. Untuk memulai dari data kosong: **Setelan → Aplikasi → Sewa Tenda App → Penyimpanan → Hapus Data** (atau uninstall lalu install ulang).
3. Matikan WiFi/data seluler setelah aplikasi terbuka untuk memastikan aplikasi berjalan offline.
4. **Catatan tanggal:** booking dengan tanggal mulai di masa lalu ditolak aplikasi. Gunakan tanggal mulai hari ini atau setelahnya. Untuk kasus “tanggal 10–11”, gunakan tanggal 10–11 pada bulan berikutnya.

### Skenario 1 — Inventaris

1. Buka tab **Inventaris** → **Tambah Barang**.
2. Tambah `Kursi Uji`: stok `300`, harga sewa `5000`, harga ganti `35000`.
3. Tambah `Tenda Uji`: stok `20`, harga sewa `50000`, harga ganti `750000`.
4. Buka detail `Kursi Uji` → **Sesuaikan Stok** `+20` → stok menjadi 320 → sesuaikan `-20` → kembali 300. Pastikan riwayat pergerakan stok mencatat keduanya.
5. Cek **Ketersediaan Stok per Tanggal** → tersedia 300, disewa 0.
6. Coba tambah barang dengan harga/stok negatif → harus ditolak dengan pesan validasi.
7. Buka detail barang tanpa riwayat booking → **Hapus Barang** → **Hapus Permanen** → barang hilang permanen. Barang yang sudah dipakai booking akan ditolak dan harus diarsipkan.

**Hasil yang diharapkan:** barang tersimpan, stok dan movement benar, ketersediaan per tanggal tampil, delete permanen bekerja sesuai perlindungan riwayat booking.

### Skenario 2 — Pelanggan

1. Tekan ikon **Pelanggan** di AppBar/drawer.
2. Tambah `Nadia Putri` dengan nomor `081234567890`.
3. Coba simpan nama kosong → harus ditolak.
4. Buka detail pelanggan → bagian **Riwayat Penyewaan** tampil.
5. Pelanggan tanpa riwayat booking dapat dihapus permanen melalui **Hapus Pelanggan** → **Hapus Permanen**. Pelanggan yang memiliki booking akan ditolak dan harus diarsipkan.

**Hasil yang diharapkan:** pelanggan tersimpan, validasi berjalan, riwayat tampil, delete permanen bekerja sesuai perlindungan riwayat booking.

### Skenario 3 — Booking 2 hari (kasus dosen)

1. Tab **Booking** → **Buat Booking**.
2. Pilih pelanggan `Nadia Putri`.
3. Pilih tanggal mulai **10 bulan berikutnya** dan selesai **11 bulan berikutnya** (2 hari).
4. Pilih `Kursi Uji` → ketik jumlah `100` langsung di kolom angka atau gunakan tombol **+**.
5. Periksa ringkasan:
   - Subtotal **Rp1.000.000**
   - Diskon **0%**
   - Total sewa **Rp1.000.000**
   - Deposit **Rp200.000**
6. **Simpan Booking** → konfirmasi → **Simpan Booking**.

**Hasil yang diharapkan:** dialog **Booking Berhasil**, booking muncul berstatus `Booked`, total dan deposit sesuai. Stok total barang tetap 300.

### Skenario 4 — Booking 3 hari dan diskon (kasus dosen)

> Gunakan barang baru atau batalkan/hapus booking uji sebelumnya agar stok tidak bentrok.

1. Buat booking barang dengan stok 300, sewa Rp5.000/hari.
2. Pilih tanggal mulai **10 bulan berikutnya**, selesai **12 bulan berikutnya** (3 hari).
3. Ketik jumlah `100`.

**Hasil yang diharapkan:** subtotal Rp1.500.000, diskon **10% = Rp150.000**, total sewa **Rp1.350.000**, deposit **Rp270.000**.

### Skenario 5 — Stok tidak cukup pada salah satu tanggal (kasus dosen)

Gunakan barang baru `Kursi Stok Uji` stok 300, sewa Rp5.000, ganti Rp35.000.

1. Booking pertama: tanggal **10–11 bulan berikutnya**, jumlah **250** (ketik langsung `250`). Simpan → status harus `Booked`.
2. Booking kedua untuk barang yang sama: tanggal **11–12 bulan berikutnya**, jumlah **100**. Simpan.

**Hasil yang diharapkan:**

- Muncul dialog **Booking Ditolak** dengan alasan menyebut `2027-01-11` (atau tanggal 11 sesuai bulan yang dipilih) dan **tersedia 50, diminta 100**.
- Booking kedua tercatat berstatus `Rejected`, tidak menahan stok.
- Detail barang menunjukkan tanggal 10 tersedia 50, tanggal 11 tersedia 50, tanggal 12 tersedia 300.
- `total_stock` barang tetap 300.

### Skenario 6 — Ketik jumlah langsung dan tombol +/− (revisi)

1. Di form **Buat Booking**, pilih pelanggan lalu tambahkan sebuah barang.
2. Pastikan muncul label **Jumlah (bisa diketik langsung)**, tombol **−**, kolom angka, dan tombol **+**.
3. Ketik `300` langsung di kolom angka → ringkasan stok, subtotal, total, dan deposit harus langsung menyesuaikan.
4. Tekan **+** → jumlah 301; tekan **−** → kembali 300.
5. Kosongkan kolom lalu tap area lain → pilihan barang pada item tersebut batal (kembali ke tombol **Tambah**).
6. Coba ketik huruf → tidak boleh masuk (hanya angka).

**Hasil yang diharapkan:** jumlah dapat diubah lewat tombol maupun diketik langsung, perhitungan otomatis selalu sinkron.

### Skenario 7 — Multi-item dan penolakan seluruh booking

1. Buat booking berisi `Kursi Stok Uji` dan `Tenda Uji` dengan stok cukup pada tanggal yang sama → booking diterima.
2. Buat booking lain dengan `Kursi Stok Uji` cukup tetapi `Tenda Uji` melebihi stok pada salah satu tanggal → seluruh booking harus ditolak.
3. Pastikan tidak ada reservasi sebagian untuk kursi dan alasan penolakan menyebut nama barang yang kurang beserta tanggalnya.

**Hasil yang diharapkan:** booking multi-item valid diterima; jika satu item kurang, seluruh booking ditolak.

### Skenario 8 — Batalkan dan hapus booking cancelled (revisi)

1. Buat booking biasa berstatus `Booked`.
2. Buka detail booking → **Batalkan Booking** → konfirmasi.
3. Pastikan status berubah menjadi `Cancelled` dan stok tanggal sewa dilepas.
4. Setelah cancelled, pastikan ada tombol **Hapus Booking** di halaman detail dan di kartu daftar Booking.
5. Tekan **Hapus Booking** → dialog **Hapus Permanen** → setujui.

**Hasil yang diharapkan:** booking cancelled hilang dari daftar dan tidak muncul lagi setelah aplikasi dibuka ulang. Booking berstatus `Booked`, `Ongoing`, `Returned`, atau `Rejected` tidak menampilkan tombol hapus.

### Skenario 9 — Pengembalian, denda, dan pengurangan stok

Untuk memulai sewa, gunakan booking dengan tanggal mulai **hari ini**.

1. Tambah barang `Kursi Denda`: stok `10`, sewa `5000`, ganti `35000`.
2. Buat booking `Kursi Denda` jumlah `3`, tanggal mulai **hari ini**, tanggal selesai **hari ini**.
3. Buka detail booking → **Mulai Sewa** → konfirmasi → status menjadi `Ongoing`.
4. Buka tab **Pengembalian** → pilih booking tersebut.
5. Uji validasi: isi baik `1`, rusak `0`, hilang `0` → harus muncul error bahwa jumlah harus sama dengan 3 unit.
6. Isi valid: baik `0`, rusak `2`, hilang `1`.
   - **Denda otomatis:** 3 × Rp35.000 = **Rp105.000**.
7. Simpan → konfirmasi → **Pengembalian Berhasil**.

**Hasil yang diharapkan:**

- Status booking menjadi `Returned`.
- Stok `Kursi Denda` berkurang dari 10 menjadi **7**.
- Riwayat pergerakan stok mencatat `damage -2` dan `loss -1`.
- Booking tidak muncul lagi di daftar **Perlu Dikembalikan** dan tidak bisa direturn dua kali.

### Skenario 10 — Laporan pendapatan

1. Buka tab **Laporan**.
2. Pilih periode yang mencakup tanggal pengembalian (misalnya preset **Hari Ini** atau **Bulan Ini**).

**Hasil yang diharapkan:**

- Pendapatan sewa = total sewa booking `returned` (deposit tidak dihitung sebagai pendapatan).
- Pendapatan denda = **Rp105.000**, terpisah dari pendapatan sewa.
- Total pendapatan = sewa + denda.
- Grafik batang tampil dan daftar **Barang Terlaris** memuat `Kursi Denda` dengan kuantitas benar.
- Booking `booked`, `ongoing`, `cancelled`, dan `rejected` tidak dihitung.
- Pilih periode tanpa transaksi → total **Rp0** dan muncul empty state.
- Filter tanggal awal = tanggal akhir = tanggal pengembalian tetap menghitung data (inklusif).
- Ubah mode **Harian/Bulanan** → grafik berubah sesuai pengelompokan.

### Skenario 11 — Offline dan persistensi

1. Aktifkan mode pesawat/matikan WiFi dan data seluler.
2. Tutup paksa aplikasi lalu buka kembali.
3. Buka semua menu dan cek data barang, pelanggan, booking, pengembalian, dan laporan.

**Hasil yang diharapkan:** semua data masih tersimpan, tidak ada error koneksi, dan seluruh fitur tetap berjalan offline.

### Checklist ringkas pengujian manual

- [ ] Barang 300 tersimpan, stok bisa disesuaikan, movement tercatat.
- [ ] 100 kursi × Rp5.000 × 2 hari = Rp1.000.000, deposit Rp200.000.
- [ ] 100 kursi × Rp5.000 × 3 hari = Rp1.350.000, deposit Rp270.000.
- [ ] Stok 300, 250 disewa tanggal 10–11, permintaan 100 tanggal 11–12 ditolak (tersedia 50).
- [ ] Jumlah booking bisa diketik langsung, misalnya 300.
- [ ] Booking cancelled bisa dihapus permanen dari daftar/detail.
- [ ] 2 rusak + 1 hilang didenda Rp105.000, stok berkurang 3, movement negatif tercatat.
- [ ] Laporan hanya menghitung booking `returned`, deposit tidak double count, denda terpisah.
- [ ] Data persisten setelah aplikasi ditutup dan dibuka kembali.
- [ ] Semua fitur berjalan offline.

---

## Struktur folder

```text
lib/
  main.dart, app.dart
  core/
    database/   AppDatabase + databaseProvider + query reservasi stok
    router/     go_router + AppRoutes + shell
    theme/      AppTheme Material 3
    utils/      format Rupiah/tanggal Indonesia
    widgets/    common loading/empty/error widgets
  shared/
    models/     model bersama (fromMap/toMap)
  features/
    dashboard/  ringkasan dan aksi cepat
    inventory/  Pandu
    customers/  Pandu
    bookings/   I Putu Hendrika Sastra Wiguna
    returns/    Gede Krisna Citha Dharma Wacika
    reports/    Gede Krisna Citha Dharma Wacika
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

## Status implementasi

Seluruh modul (fondasi, tema/navigasi, Dashboard, Inventaris, Pelanggan, Booking, Pengembalian, Laporan) sudah terimplementasi dengan database SQLite lokal versi 1 (7 tabel) dan test otomatis. Test matrix INV, CUS, BKG, RET, dan REP serta skenario wajib dosen tercakup dalam `test/`.

## Tim PONG

| Nama | NIM | Tanggung jawab |
|---|---|---|
| Anak Agung Gde Agung Pandu Aria Putra | 2401020090 | Fondasi, database, Inventaris, Pelanggan |
| I Putu Hendrika Sastra Wiguna | 2401020093 | Booking dan pengecekan stok |
| Gede Krisna Citha Dharma Wacika | 2401020079 | Pengembalian, denda, dan laporan |

## Alur kerja Git

Setiap fitur dikerjakan di branch `feat/<nama>-<fitur>`, lalu digabung ke `main` lewat pull request setelah ditinjau anggota lain.
