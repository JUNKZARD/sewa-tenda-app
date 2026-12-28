# PRD & TEAM EXECUTION GUIDE
# EventRent — Aplikasi Penyewaan Tenda dan Kursi Acara

**Versi dokumen:** 1.0  
**Jenis dokumen:** Product Requirements Document (PRD), pembagian tugas, kontrak teknis, dan prompt OpenCode  
**Tim:** Pandu · Diktu · Dekrisna  
**Target platform:** Android (Flutter)  
**Bahasa aplikasi:** Indonesia  
**Model kerja:** Vibe coding terarah menggunakan OpenCode + DeepSeek Flash V4 Free  
**Status:** Dokumen acuan awal proyek

> **Nama aplikasi sementara:** `EventRent`. Nama tampilan boleh diganti berdasarkan kesepakatan kelompok. Nama package Flutter disarankan tetap `event_rental_app` setelah project dibuat agar tidak berubah-ubah.

---

# BAGIAN A — CARA MENGGUNAKAN DOKUMEN INI

Dokumen ini adalah **sumber kebenaran bersama** untuk seluruh anggota dan coding agent. Pandu, Diktu, dan Dekrisna wajib menggunakan aturan, nama entitas, kontrak database, serta batas kepemilikan file yang sama.

## Aturan kerja paling penting

1. **Pandu menjadi project integrator dan pemilik fondasi bersama.** Pandu membuat project, kontrak database, model bersama, konfigurasi aplikasi, inventori, pelanggan, dan mengintegrasikan hasil kerja anggota lain.
2. Diktu hanya mengerjakan modul **Booking & Availability** pada folder yang sudah ditentukan.
3. Dekrisna hanya mengerjakan modul **Pengembalian, Denda, dan Laporan** pada folder yang sudah ditentukan.
4. Jangan meminta OpenCode membangun seluruh aplikasi dalam satu prompt besar. Gunakan prompt per fase agar model gratis tidak kehilangan konteks dan tidak membuat perubahan terlalu luas.
5. Setiap anggota bekerja pada **branch Git sendiri** dan sebaiknya pada clone/folder lokal masing-masing. Jangan mengedit working directory yang sama secara bersamaan.
6. Diktu dan Dekrisna baru mulai implementasi setelah Pandu menggabungkan fondasi, skema database, model bersama, dan `AGENTS.md` ke `main`.
7. Anggota tidak boleh mengubah file milik anggota lain. Perubahan pada kontrak bersama harus diajukan kepada Pandu terlebih dahulu.
8. Setiap fitur wajib mempunyai unit test atau integration test yang relevan. Jangan mengklaim test lulus sebelum perintah benar-benar dijalankan.
9. Jangan commit, push, merge, atau menjalankan perintah Git destruktif melalui OpenCode tanpa persetujuan manusia.
10. Jika implementasi aktual bertentangan dengan dokumen ini, **berhenti dan laporkan perbedaannya**. Jangan diam-diam membuat schema, model, atau service kedua.

## Urutan pengerjaan tim

| Urutan | Penanggung jawab | Pekerjaan | Syarat mulai |
|---|---|---|---|
| 1 | Pandu | Fondasi project, database, model bersama, inventori, pelanggan, navigasi dasar | Mulai pertama |
| 2 | Diktu | Booking, pengecekan stok per tanggal, harga, diskon, deposit | Fondasi Pandu sudah merge ke `main` |
| 3 | Dekrisna | Pengembalian, kerusakan/kehilangan, denda, laporan pendapatan | Kontrak database sudah tersedia; idealnya booking Diktu sudah merge |
| 4 | Pandu + semua anggota | Integrasi, regression test, dokumentasi, APK release | Modul setiap anggota selesai |

Diktu dan Dekrisna boleh mengembangkan modul masing-masing secara paralel setelah fondasi Pandu digabungkan, karena folder kerja keduanya dipisahkan. Namun, integrasi akhir dilakukan Pandu secara berurutan.

---

# BAGIAN B — PRODUCT REQUIREMENTS DOCUMENT (PRD)

## 1. Ringkasan produk

**EventRent** adalah aplikasi mobile untuk membantu usaha penyewaan perlengkapan acara mengelola inventaris, pelanggan, booking berdasarkan rentang tanggal, pengembalian barang, denda kerusakan/kehilangan, dan laporan pendapatan.

Aplikasi ditujukan untuk pemilik atau staf usaha penyewaan perlengkapan acara. Aplikasi menggunakan database lokal SQLite di perangkat Android sehingga data tetap tersimpan setelah aplikasi ditutup dan dibuka kembali.

## 2. Masalah yang ingin diselesaikan

Usaha penyewaan perlengkapan acara perlu mengetahui:

- Berapa jumlah barang yang dimiliki dan berapa yang masih bisa disewakan pada tanggal tertentu.
- Apakah seluruh barang dalam sebuah booking tersedia **pada setiap tanggal** selama masa sewa.
- Berapa biaya sewa setelah aturan durasi, diskon, dan deposit diterapkan.
- Barang mana yang sudah dikembalikan, rusak, atau hilang.
- Berapa denda penggantian barang yang harus dibayar pelanggan.
- Berapa pendapatan sewa dan pendapatan denda dalam periode tertentu.

Pencatatan manual berisiko menyebabkan booking ganda, stok negatif, perhitungan deposit salah, dan laporan pendapatan tidak akurat.

## 3. Tujuan produk

1. Menyediakan inventaris barang sewa yang tersimpan secara permanen di perangkat.
2. Mencegah booking melebihi stok yang tersedia pada salah satu tanggal dalam rentang sewa.
3. Menghitung harga sewa, diskon, dan deposit secara konsisten.
4. Mencatat pengembalian, barang rusak/hilang, dan denda penggantian.
5. Menyajikan laporan pendapatan sewa dan denda.
6. Menyediakan aplikasi yang mudah diuji dan didemonstrasikan pada HP Android.

## 4. Pengguna dan peran

### Pengguna utama

**Admin/staf penyewaan** yang mengelola seluruh data melalui satu perangkat atau instalasi aplikasi.

### Batasan versi tugas

- Tidak wajib memiliki login multi-user.
- Tidak wajib sinkronisasi cloud antarperangkat.
- Tidak wajib payment gateway.
- Tidak wajib notifikasi push.
- Data disimpan lokal dengan SQLite.
- Tidak ada tarif antar/jemput karena tidak disebutkan pada soal.

Jika dosen memberikan ketentuan tambahan, catat perubahan itu sebagai perubahan requirement dan perbarui PRD sebelum implementasi.

## 5. Ruang lingkup fitur (MVP)

### Modul 1 — Inventaris barang

Data minimal setiap barang:

- Nama barang.
- Stok total barang yang layak disewakan.
- Harga sewa per hari (rupiah).
- Harga ganti per barang (rupiah).

Fitur:

- Tambah barang.
- Lihat daftar dan detail barang.
- Edit nama, harga sewa, harga ganti, dan deskripsi/kategori jika digunakan.
- Tambah stok melalui pencatatan penambahan stok.
- Arsipkan barang agar tidak dipilih untuk booking baru.
- Hapus permanen barang yang belum pernah dipakai pada booking beserta riwayat pergerakan stoknya.
- Cari dan filter barang.
- Tampilkan stok tersedia berdasarkan tanggal yang dipilih.

Validasi:

- Nama wajib diisi.
- Stok berupa bilangan bulat dan tidak boleh negatif.
- Harga sewa dan harga ganti berupa integer rupiah dan tidak boleh negatif.
- Barang yang telah dipakai pada booking historis tidak dihapus permanen (gunakan arsip).
- Perubahan stok harus tercatat di `stock_movements`.

### Modul 2 — Booking sewa

Data booking minimal:

- Kode booking unik.
- Pelanggan (nama, nomor telepon; alamat opsional jika diperlukan).
- Tanggal mulai sewa.
- Tanggal akhir sewa.
- Satu atau lebih jenis barang.
- Kuantitas setiap barang.
- Subtotal, diskon, total sewa, dan deposit.
- Status booking.
- Catatan.

Fitur:

- Membuat booking.
- Melihat daftar booking dan detail booking.
- Memeriksa stok untuk setiap tanggal dalam rentang sewa.
- Menolak booking jika satu barang saja tidak cukup pada satu tanggal saja.
- Menghitung durasi, subtotal, diskon, total, dan deposit.
- Mengubah status booking sesuai alur.
- Membatalkan booking yang belum mulai disewakan.

Validasi:

- Pelanggan wajib diisi.
- Minimal satu item barang.
- Kuantitas setiap item harus lebih dari nol.
- Tanggal mulai tidak boleh setelah tanggal akhir.
- Tanggal mulai tidak boleh di masa lalu untuk booking baru.
- Barang harus aktif.
- Barang yang sama tidak boleh muncul berulang sebagai dua baris terpisah; gabungkan kuantitasnya.
- Pemeriksaan semua tanggal dan penyimpanan booking harus berada dalam satu SQLite transaction.

### Modul 3 — Pengembalian dan denda

Fitur:

- Melihat booking yang masih berjalan.
- Memulai proses pengembalian.
- Mencatat kuantitas barang dalam kondisi baik.
- Mencatat kuantitas barang rusak.
- Mencatat kuantitas barang hilang.
- Menghitung denda penggantian secara otomatis.
- Menyimpan pengembalian dan memperbarui status booking secara atomik.
- Mencegah pengembalian ganda.

Aturan:

- Untuk setiap item booking, `baik + rusak + hilang` harus sama dengan kuantitas yang disewa.
- Kuantitas baik, rusak, dan hilang tidak boleh negatif.
- Denda = `(jumlah rusak + jumlah hilang) × harga ganti snapshot`.
- Harga ganti yang dipakai adalah harga saat booking, bukan harga inventaris terbaru.
- Barang rusak/hilang mengurangi stok layak sewa (`total_stock`) dan dicatat di stock movement.
- Barang baik tidak menambah `total_stock` karena stok tidak pernah dikurangi ketika booking dibuat; stok hanya ditahan melalui perhitungan reservasi tanggal.

### Modul 4 — Laporan pendapatan

Fitur minimal:

- Total pendapatan sewa.
- Total pendapatan denda.
- Total pendapatan keseluruhan.
- Jumlah booking yang telah selesai dikembalikan.
- Barang paling banyak disewa.
- Filter periode (harian, bulanan, rentang tanggal/custom).
- Grafik pendapatan menggunakan `fl_chart` jika sesuai.

Definisi laporan pada MVP:

- Pendapatan sewa diakui ketika booking berstatus `returned`.
- Pendapatan denda diakui dari return record yang sudah disimpan.
- Total pendapatan = pendapatan sewa + denda.
- Deposit adalah bagian pembayaran di muka dari total sewa, **bukan pendapatan tambahan** dan tidak boleh dijumlahkan sekali lagi ke total pendapatan.
- Booking `booked`, `ongoing`, `cancelled`, atau `rejected` tidak dihitung sebagai pendapatan selesai.
- Filter laporan menggunakan `actual_return_date` sebagai tanggal pengakuan pendapatan.

Jika dosen menghendaki definisi pendapatan berdasarkan tanggal booking atau uang yang benar-benar diterima, tanyakan sebelum mengubah definisi di atas.

## 6. Di luar ruang lingkup MVP

Jangan implementasikan hal berikut kecuali diminta dosen:

- Login dan role multi-user.
- Backend server/API.
- Sinkronisasi database cloud.
- Payment gateway.
- Notifikasi push.
- Pelacakan GPS.
- Tarif antar/jemput.
- Akuntansi pajak.
- Pemeliharaan/servis barang yang kompleks.

---

# BAGIAN C — ATURAN BISNIS DAN DEFINISI YANG TIDAK BOLEH BERBEDA

Bagian ini adalah kontrak wajib seluruh anggota. Implementasi Diktu dan Dekrisna harus memakai definisi yang sama.

## 1. Satuan uang

- Semua uang disimpan sebagai **integer rupiah** (`int`), bukan `double`.
- Contoh Rp1.000.000 disimpan sebagai `1000000`.
- Format Rupiah hanya dilakukan ketika menampilkan UI.
- Jangan menggunakan floating point untuk perhitungan harga, diskon, deposit, atau denda.

## 2. Definisi rentang tanggal: inklusif

Untuk proyek ini, tanggal mulai dan tanggal akhir **keduanya dihitung sebagai hari sewa**.

Contoh:

- 10 sampai 10 = 1 hari.
- 10 sampai 11 = 2 hari.
- 10 sampai 12 = 3 hari.

Rumus:

```dart
final rentalDays = endDateOnly.difference(startDateOnly).inDays + 1;
```

Alasan keputusan: contoh soal menyebut booking 10–11 bertabrakan dengan booking 11–12 pada tanggal 11. Karena itu tanggal akhir harus dianggap masih menempati stok pada tanggal tersebut.

Simpan tanggal sebagai string ISO `YYYY-MM-DD` atau representasi date-only yang konsisten. Jangan membandingkan tanggal sewa dengan jam/menit yang dapat menyebabkan tanggal yang sama terbaca berbeda.

## 3. Ketersediaan stok pada satu tanggal

Rumus dasar dari soal:

```text
stok tersedia pada tanggal D
= stok total layak sewa
- jumlah yang sedang/resmi disewa pada tanggal D
```

Untuk setiap jenis barang dan setiap tanggal yang diminta:

```text
available(item, date) = totalStock(item) - reservedQuantity(item, date)
```

Booking baru hanya dapat diterima jika:

```text
available(item, date) >= requestedQuantity
```

**untuk seluruh item dan seluruh tanggal** pada rentang booking.

Jangan hanya mengecek tanggal mulai atau tanggal akhir.

### Status yang dihitung sebagai reservasi

| Status booking | Pengaruh pada ketersediaan |
|---|---|
| `booked` | Menahan stok dari `start_date` sampai `end_date`, inklusif |
| `ongoing` | Menahan stok mulai `start_date` sampai barang benar-benar dikembalikan; jika belum ada tanggal kembali, tahan untuk tanggal setelah mulai juga |
| `returned` | Secara historis menahan stok dari `start_date` sampai `actual_return_date`, inklusif |
| `cancelled` | Tidak menahan stok |
| `rejected` | Tidak menahan stok |

Untuk booking yang sudah `ongoing`, jangan menganggap barang tersedia hanya karena `end_date` yang direncanakan sudah lewat. Barang secara fisik belum kembali sampai return record diselesaikan.

### Pengecekan setiap tanggal

Untuk rentang 10–12, periksa tanggal 10, 11, dan 12 satu per satu. Jika satu tanggal gagal, **seluruh booking ditolak**. Tidak boleh menyimpan sebagian item atau sebagian tanggal sebagai booking berhasil.

### Contoh wajib dari soal

- Stok total 300 kursi.
- Booking pertama: 250 kursi, tanggal 10 sampai 11.
- Booking kedua: 100 kursi, tanggal 11 sampai 12.
- Pada tanggal 11, sisa = 300 − 250 = 50.
- Permintaan 100 melebihi sisa 50, sehingga booking kedua **ditolak**.

## 4. Harga sewa

Untuk setiap baris item:

```text
lineSubtotal = quantity × dailyRentPriceSnapshot × rentalDays
```

Subtotal seluruh item:

```text
rentalSubtotal = sum(lineSubtotal)
```

Harga sewa per hari diambil dan disimpan sebagai snapshot ketika booking dibuat. Mengubah harga inventaris setelah booking tidak boleh mengubah booking lama.

## 5. Diskon sewa tiga hari atau lebih

- Durasi 1–2 hari: diskon 0%.
- Durasi 3 hari atau lebih: diskon 10% dari `rentalSubtotal`.
- Diskon hanya berlaku pada biaya sewa barang, bukan denda kerusakan/kehilangan.

Rumus integer:

```dart
final discountAmount = rentalDays >= 3
    ? (rentalSubtotal * 10) ~/ 100
    : 0;
final rentalTotal = rentalSubtotal - discountAmount;
```

Pembulatan diskon menggunakan pemotongan ke bawah dalam rupiah integer. Nilai contoh soal tidak menimbulkan pecahan.

### Contoh 1 — dua hari

- 100 kursi.
- Harga Rp5.000 per kursi per hari.
- Durasi 2 hari.
- Subtotal = 100 × 5.000 × 2 = Rp1.000.000.
- Diskon = Rp0.
- Total sewa = **Rp1.000.000**.

### Contoh 2 — tiga hari

- 100 kursi.
- Harga Rp5.000 per kursi per hari.
- Durasi 3 hari.
- Subtotal = 100 × 5.000 × 3 = Rp1.500.000.
- Diskon 10% = Rp150.000.
- Total sewa = **Rp1.350.000**.

## 6. Deposit 20%, dibulatkan ke atas ke kelipatan Rp1.000

Deposit dihitung dari `rentalTotal` setelah diskon, bukan dari subtotal sebelum diskon.

Deposit adalah uang muka yang merupakan bagian dari total sewa, bukan biaya tambahan.

Rumus integer yang aman:

```dart
final depositAmount = rentalTotal == 0
    ? 0
    : ((rentalTotal + 4999) ~/ 5000) * 1000;
```

Contoh:

- Total Rp1.000.000 → deposit Rp200.000.
- Total Rp1.350.000 → deposit Rp270.000.
- Total Rp1.001.000 → deposit dibulatkan ke atas menjadi Rp201.000.

Sisa pembayaran sewa jika deposit telah dibayarkan:

```text
remainingRentalPayment = rentalTotal - depositAmount
```

Untuk MVP, aplikasi menghitung **jumlah deposit yang diwajibkan**. Tidak perlu payment gateway. Jika kelompok menambahkan pencatatan status deposit, jangan menghitung deposit sebagai tambahan pendapatan.

## 7. Denda barang rusak atau hilang

Untuk setiap item:

```text
penalty = (damagedQuantity + lostQuantity) × replacementPriceSnapshot
```

Total denda:

```text
totalPenalty = sum(penalty per item)
```

Contoh:

- 2 kursi rusak.
- 1 kursi hilang.
- Harga ganti snapshot Rp35.000.
- Denda = (2 + 1) × Rp35.000 = Rp105.000.

Harga ganti harus snapshot saat booking. Perubahan harga ganti inventaris di masa depan tidak mengubah denda booking lama.

Validasi pengembalian untuk setiap item:

```text
goodQuantity + damagedQuantity + lostQuantity = rentedQuantity
```

Semua kuantitas harus integer dan tidak negatif.

### Dampak stok saat pengembalian

- Booking tidak mengurangi `total_stock`; booking hanya menahan stok melalui perhitungan reservasi tanggal.
- Barang yang kembali dalam kondisi baik tetap menjadi stok layak sewa; jangan menambah `total_stock` lagi karena akan menggandakan stok.
- Barang rusak atau hilang dikeluarkan dari stok layak sewa: `total_stock` dikurangi sebesar jumlah rusak + hilang.
- Pengurangan stok karena rusak/hilang dan pencatatan denda harus berada dalam satu SQLite transaction.
- Catat penyesuaian tersebut di `stock_movements`.
- Jika pengurangan barang rusak/hilang menyebabkan booking masa depan yang sudah diterima menjadi kekurangan stok, jangan mengubah booking lama diam-diam. Tampilkan peringatan konflik stok untuk diselesaikan admin sebelum barang diserahkan.

## 8. Status dan transisi booking

Gunakan status string eksplisit, bukan indeks enum.

Status MVP:

- `booked`: booking diterima dan stok ditahan pada tanggal terjadwal.
- `ongoing`: barang sudah diserahkan kepada pelanggan; stok tetap dianggap keluar sampai dikembalikan.
- `returned`: pengembalian sudah dicatat dan denda sudah dihitung.
- `cancelled`: booking yang belum berjalan dibatalkan; reservasi dilepas.
- `rejected`: booking ditolak karena stok atau validasi bisnis; tidak menahan stok.

Transisi yang diizinkan:

```text
booked -> ongoing
booked -> cancelled
booked -> rejected (hanya jika proses validasi awal menghasilkan penolakan; jangan ubah booking yang telah diterima secara sembarang)
ongoing -> returned
```

Transisi yang dilarang:

- `cancelled` tidak dapat diproses.
- `rejected` tidak dapat diproses.
- `returned` tidak dapat dikembalikan lagi.
- `ongoing` tidak dibatalkan melalui pembatalan biasa; selesaikan melalui proses pengembalian.
- Booking tidak boleh diproses dua kali.

Booking yang gagal stok boleh disimpan dengan status `rejected` dan `rejection_reason` agar ada jejak penolakan. Item snapshot boleh disimpan untuk audit, tetapi status rejected tidak boleh menahan stok.

## 9. Transaksi dan konsistensi

Operasi berikut wajib menggunakan SQLite transaction:

1. Membuat booking: cek stok seluruh item dan seluruh tanggal, lalu simpan booking beserta item snapshots secara atomik.
2. Membatalkan booking: ubah status menjadi cancelled dalam transaksi agar reservasi dilepas dengan konsisten.
3. Pengembalian: simpan return record dan detail, hitung denda, sesuaikan stok rusak/hilang, catat stock movements, dan ubah status booking menjadi returned dalam satu transaksi.
4. Penyesuaian inventaris: ubah stok dan buat stock movement dalam satu transaksi.

Jangan melakukan `check stock` di luar transaction lalu insert booking setelahnya. Dua permintaan yang bersamaan dapat menyebabkan overbooking.

---

# BAGIAN D — KONTRAK DATA DAN DATABASE BERSAMA

**Pandu adalah satu-satunya pemilik file database schema/migration dan model bersama.** Diktu serta Dekrisna menggunakan kontrak ini tanpa membuat tabel/model duplikat.

## 1. Tabel database yang disepakati

Nama tabel berikut menjadi kontrak awal. Pandu boleh menyesuaikan detail teknis sebelum migration pertama digabungkan, tetapi perubahan harus didokumentasikan di `docs/DATABASE_CONTRACT.md` dan disetujui sebelum Diktu/Dekrisna coding.

### `rental_items`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key autoincrement |
| `name` | TEXT | Wajib, nama barang |
| `category` | TEXT | Opsional |
| `total_stock` | INTEGER | Wajib, >= 0, stok layak sewa |
| `daily_rent_price` | INTEGER | Wajib, >= 0, integer rupiah |
| `replacement_price` | INTEGER | Wajib, >= 0, integer rupiah |
| `description` | TEXT | Opsional |
| `is_active` | INTEGER | 1 aktif, 0 arsip |
| `created_at` | TEXT | ISO-8601 |
| `updated_at` | TEXT | ISO-8601 |

### `customers`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key autoincrement |
| `name` | TEXT | Wajib |
| `phone` | TEXT | Wajib atau sesuai keputusan UI; format disimpan sebagai teks |
| `address` | TEXT | Opsional |
| `notes` | TEXT | Opsional |
| `is_active` | INTEGER | 1 aktif, 0 arsip |
| `created_at` | TEXT | ISO-8601 |
| `updated_at` | TEXT | ISO-8601 |

### `bookings`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key autoincrement |
| `booking_code` | TEXT | Wajib, unique |
| `customer_id` | INTEGER | FK ke customers |
| `start_date` | TEXT | `YYYY-MM-DD`, inklusif |
| `end_date` | TEXT | `YYYY-MM-DD`, inklusif |
| `duration_days` | INTEGER | >= 1 |
| `rental_subtotal` | INTEGER | Integer rupiah |
| `discount_percent` | INTEGER | 0 atau 10 |
| `discount_amount` | INTEGER | Integer rupiah |
| `rental_total` | INTEGER | Integer rupiah setelah diskon |
| `deposit_amount` | INTEGER | Integer rupiah, ceil ke Rp1.000 |
| `status` | TEXT | `booked/ongoing/returned/cancelled/rejected` |
| `rejection_reason` | TEXT | Nullable |
| `notes` | TEXT | Nullable |
| `actual_return_date` | TEXT | Nullable, `YYYY-MM-DD` |
| `created_at` | TEXT | ISO-8601 |
| `updated_at` | TEXT | ISO-8601 |

### `booking_items`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key |
| `booking_id` | INTEGER | FK ke bookings |
| `rental_item_id` | INTEGER | FK ke rental_items |
| `item_name_snapshot` | TEXT | Nama saat booking |
| `daily_rent_price_snapshot` | INTEGER | Harga sewa saat booking |
| `replacement_price_snapshot` | INTEGER | Harga ganti saat booking |
| `quantity` | INTEGER | > 0 |
| `line_subtotal` | INTEGER | quantity × daily price × duration |

Tambahkan unique constraint untuk `(booking_id, rental_item_id)` agar satu barang tidak muncul sebagai dua baris terpisah pada booking yang sama.

### `return_records`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key |
| `booking_id` | INTEGER | FK ke bookings, unique agar satu final return per booking |
| `actual_return_date` | TEXT | `YYYY-MM-DD` |
| `damage_penalty_total` | INTEGER | Integer rupiah |
| `notes` | TEXT | Nullable |
| `created_at` | TEXT | ISO-8601 |

### `return_items`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key |
| `return_record_id` | INTEGER | FK ke return_records |
| `booking_item_id` | INTEGER | FK ke booking_items, unique per final return |
| `good_quantity` | INTEGER | >= 0 |
| `damaged_quantity` | INTEGER | >= 0 |
| `lost_quantity` | INTEGER | >= 0 |
| `replacement_price_snapshot` | INTEGER | Harga ganti saat booking |
| `penalty_amount` | INTEGER | (rusak + hilang) × harga ganti |

Validasi jumlah total terhadap booking item dilakukan oleh service karena melibatkan tabel berbeda.

### `stock_movements`

| Kolom | Tipe | Ketentuan |
|---|---|---|
| `id` | INTEGER | Primary key |
| `rental_item_id` | INTEGER | FK ke rental_items |
| `movement_type` | TEXT | `restock`, `damage`, `loss`, atau `correction` |
| `quantity_delta` | INTEGER | Positif menambah stok, negatif mengurangi stok |
| `reference_booking_id` | INTEGER | Nullable, FK ke bookings |
| `notes` | TEXT | Nullable |
| `created_at` | TEXT | ISO-8601 |

Tambahkan index yang diperlukan pada `bookings.status`, `bookings.start_date`, `bookings.end_date`, `booking_items.rental_item_id`, `customers.phone`, dan `stock_movements.rental_item_id`.

Aktifkan foreign key SQLite. Gunakan `RESTRICT`/soft archive untuk entitas historis agar booking lama tidak rusak ketika barang atau pelanggan diarsipkan. Barang tanpa riwayat booking boleh dihapus permanen beserta `stock_movements`-nya; pelanggan tanpa booking boleh dihapus permanen; keduanya wajib ditolak jika sudah direferensikan booking.

## 2. Model bersama yang dimiliki Pandu

Pandu membuat dan menjaga model di `lib/shared/models/`:

- `rental_item.dart` → `RentalItem`
- `customer.dart` → `Customer`
- `booking.dart` → `Booking`
- `booking_item.dart` → `BookingItem`
- `booking_status.dart` → `BookingStatus`
- `return_record.dart` → `ReturnRecord`
- `return_item.dart` → `ReturnItem`
- `stock_movement.dart` → `StockMovement`

Setiap model mempunyai serialisasi `fromMap` dan `toMap` yang konsisten. Enum status disimpan sebagai string eksplisit, bukan `index`.

Diktu dan Dekrisna **tidak boleh membuat versi kedua** dari model-model ini. Jika butuh draft/input model khusus, buat model request/input di folder fitur masing-masing dengan nama yang jelas, misalnya `booking_item_input.dart` atau `return_item_input.dart`.

## 3. Kontrak service antaranggota

### Pandu menyediakan

- `AppDatabase`/`DatabaseService` singleton atau dependency-injected database accessor.
- `databaseProvider` Riverpod.
- Model bersama di atas.
- Inventory service/provider.
- Customer service/provider.
- Theme, router, navigation shell, dan common widgets.
- `docs/DATABASE_CONTRACT.md` yang berisi schema final dan aturan tanggal/status.

Pandu menjadi pemilik `pubspec.yaml`, database schema/migrations, model bersama, dan router.

### Diktu menyediakan modul Booking

Folder milik Diktu:

```text
lib/features/bookings/
  services/
  providers/
  screens/
  widgets/
  models/       # hanya input/draft model khusus booking, bukan Booking model bersama
```

API minimal:

- `createBooking(...)`
- `getBookings(...)`
- `getBookingById(id)`
- `getAvailableStock(itemId, date)`
- `getAvailabilityForRange(itemId, startDate, endDate)`
- `markAsOngoing(bookingId)`
- `cancelBooking(bookingId)`

Nama konstruktor/parameter final harus ditulis di `docs/MODULE_CONTRACT_BOOKING.md` setelah Pandu menggabungkan fondasi.

### Dekrisna menyediakan modul Returns & Reports

Folder milik Dekrisna:

```text
lib/features/returns/
  services/
  providers/
  screens/
  widgets/
  models/       # hanya input model khusus return

lib/features/reports/
  services/
  providers/
  screens/
  widgets/
```

API minimal:

- `completeReturn(...)`
- `getReturnByBookingId(bookingId)`
- `getReturnableBookings(...)`
- `getRevenueSummary(startDate, endDate)`
- `getRevenueSeries(startDate, endDate, groupBy)`
- `getMostRentedItems(startDate, endDate)`

Nama konstruktor/parameter final harus ditulis di `docs/MODULE_CONTRACT_RETURNS_REPORTS.md` setelah Pandu menggabungkan fondasi.

## 4. Ownership file (anti-konflik)

| Path | Pemilik | Anggota lain |
|---|---|---|
| `lib/core/database/**` | Pandu | Dilarang edit langsung |
| `lib/shared/models/**` | Pandu | Dilarang membuat duplikat/edit langsung |
| `lib/core/router/**` | Pandu | Kirim permintaan integrasi route ke Pandu |
| `lib/core/theme/**` | Pandu | Gunakan theme existing |
| `lib/features/inventory/**` | Pandu | Jangan edit |
| `lib/features/customers/**` | Pandu | Jangan edit |
| `lib/features/bookings/**` | Diktu | Pandu integrasi/review |
| `lib/features/returns/**` | Dekrisna | Pandu integrasi/review |
| `lib/features/reports/**` | Dekrisna | Pandu integrasi/review |
| `test/features/inventory/**` | Pandu | Jangan edit |
| `test/features/customers/**` | Pandu | Jangan edit |
| `test/features/bookings/**` | Diktu | Jangan edit |
| `test/features/returns/**` | Dekrisna | Jangan edit |
| `test/features/reports/**` | Dekrisna | Jangan edit |
| `pubspec.yaml`, `pubspec.lock` | Pandu | Ajukan dependency ke Pandu |
| `main.dart`, `app.dart`, root router/shell | Pandu | Jangan edit langsung |
| `README.md`, final integration | Pandu, dengan masukan semua | Kontribusi konten melalui PR |

Jika agent perlu menyentuh file di luar ownership, instruksikan agent untuk berhenti dan melaporkan alasan serta diff yang diusulkan. Jangan biarkan agent melakukan refactor lintas modul secara otomatis.

---

# BAGIAN E — TECH STACK DAN STRUKTUR PROJECT

## 1. Tech stack

Gunakan stack yang sama dengan project Bloomify:

| Komponen | Teknologi |
|---|---|
| Framework | Flutter stable |
| Bahasa | Dart 3 |
| State management | Riverpod (`flutter_riverpod`) |
| Navigasi | `go_router` |
| Database lokal | SQLite melalui `sqflite` |
| Grafik | `fl_chart` |
| Format tanggal | `intl` bila diperlukan |
| Path database | `path` |
| Unit/widget test | `flutter_test` |
| SQLite integration test desktop | `sqflite_common_ffi` sebagai dev dependency bila diperlukan |

Pandu mencatat versi Flutter/Dart aktual pada README. Seluruh anggota sebaiknya menggunakan versi stable yang sama (termasuk patch version) agar hasil build konsisten. Jangan menjalankan upgrade dependency besar tanpa persetujuan Pandu.

## 2. Struktur project yang disarankan

```text
event_rental_app/
├── AGENTS.md
├── README.md
├── pubspec.yaml
├── pubspec.lock
├── docs/
│   ├── PRD_Team_Guide_EventRent.md
│   ├── DATABASE_CONTRACT.md
│   ├── MODULE_CONTRACT_BOOKING.md
│   └── MODULE_CONTRACT_RETURNS_REPORTS.md
│
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── database/
│   │   │   └── app_database.dart
│   │   ├── router/
│   │   │   └── app_router.dart
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   └── widgets/
│   ├── shared/
│   │   └── models/
│   └── features/
│       ├── inventory/
│       │   ├── services/
│       │   ├── providers/
│       │   ├── screens/
│       │   └── widgets/
│       ├── customers/
│       │   ├── services/
│       │   ├── providers/
│       │   ├── screens/
│       │   └── widgets/
│       ├── bookings/
│       │   ├── services/
│       │   ├── providers/
│       │   ├── screens/
│       │   ├── widgets/
│       │   └── models/
│       ├── returns/
│       │   ├── services/
│       │   ├── providers/
│       │   ├── screens/
│       │   ├── widgets/
│       │   └── models/
│       └── reports/
│           ├── services/
│           ├── providers/
│           ├── screens/
│           └── widgets/
│
└── test/
    ├── core/
    └── features/
        ├── inventory/
        ├── customers/
        ├── bookings/
        ├── returns/
        └── reports/
```

Struktur ini adalah target organisasi, bukan alasan untuk membuat folder duplikat jika project sudah memiliki struktur ekuivalen. Pandu harus menetapkan struktur final sebelum anggota lain coding.

## 3. UI/UX dasar

- Bahasa UI Indonesia.
- Material 3.
- Desain sederhana, modern, dan konsisten.
- Gunakan format Rupiah `Rp` dengan pemisah ribuan.
- Tampilkan tanggal secara mudah dibaca, tetapi simpan date-only secara konsisten.
- Semua form mempunyai validasi dan pesan error yang jelas.
- Semua daftar mempunyai loading, empty, dan error state.
- Tombol aksi harus berfungsi; jangan buat dummy button.
- Tampilkan dialog konfirmasi untuk membatalkan booking dan menyimpan pengembalian.
- Hindari warna/label status yang tidak konsisten antarhalaman.

---

# BAGIAN F — PEMBAGIAN TUGAS 3 ORANG

## 1. Pandu — Project Lead, Database, Inventaris, Pelanggan, Integrasi

### Tanggung jawab utama

1. Membuat repository dan project Flutter.
2. Menyiapkan `AGENTS.md` dan aturan anti-duplikasi.
3. Menetapkan struktur project dan tech stack.
4. Membuat database SQLite, seluruh schema awal, foreign keys, indexes, dan migration version.
5. Membuat model bersama dan serialization.
6. Membuat database provider.
7. Membuat modul Inventaris.
8. Membuat modul Pelanggan.
9. Membuat theme, root app, navigasi dasar, dan route integration.
10. Review dan merge pekerjaan Diktu serta Dekrisna.
11. Menjalankan final integration test dan menyiapkan rilis.

### File yang menjadi tanggung jawab Pandu

- `AGENTS.md`
- `lib/main.dart`, `lib/app.dart`
- `lib/core/**`
- `lib/shared/models/**`
- `lib/features/inventory/**`
- `lib/features/customers/**`
- `test/core/**`
- `test/features/inventory/**`
- `test/features/customers/**`
- `pubspec.yaml`, `pubspec.lock`
- `docs/DATABASE_CONTRACT.md`

### Definition of Done Pandu

- Project bisa dijalankan.
- Database dibuat dan dibuka dengan foreign keys aktif.
- Semua tabel inti tersedia.
- Migration dan persistence diuji.
- CRUD inventaris dan pelanggan berjalan.
- Penyesuaian stok tercatat di stock movements.
- Model bersama dan kontrak database terdokumentasi.
- Route root dan theme tersedia.
- `flutter analyze` dan test terkait lulus.

## 2. Diktu — Booking & Availability Engineer

### Tanggung jawab utama

1. Membuat alur pembuatan booking.
2. Memilih pelanggan dan rentang tanggal.
3. Memilih barang dan kuantitas.
4. Mengecek ketersediaan stok pada **setiap tanggal**.
5. Menghitung durasi inklusif.
6. Menghitung subtotal, diskon 10%, total sewa, dan deposit.
7. Menyimpan booking dan item snapshots.
8. Mengelola status `booked`, `ongoing`, `cancelled`, `rejected` sesuai transisi.
9. Membuat daftar, detail, dan form booking.
10. Membuat unit/integration/widget tests modul booking.

### File yang menjadi tanggung jawab Diktu

- `lib/features/bookings/**`
- `test/features/bookings/**`
- `docs/MODULE_CONTRACT_BOOKING.md`

### File yang tidak boleh diubah Diktu

- `lib/core/database/**`
- `lib/shared/models/**`
- `lib/core/router/**`
- `lib/core/theme/**`
- `lib/features/inventory/**`
- `lib/features/customers/**`
- `pubspec.yaml` dan `pubspec.lock`
- `main.dart`/root app shell

Jika butuh dependency atau kolom schema tambahan, buat request kepada Pandu. Jangan menambahkan database kedua atau model Booking kedua.

### Definition of Done Diktu

- Harga 2 hari dan 3 hari sesuai contoh soal.
- Deposit dibulatkan ke atas ke kelipatan Rp1.000.
- Booking mengecek semua tanggal inklusif.
- Contoh stok 300, booking 250 tanggal 10–11, permintaan 100 tanggal 11–12 ditolak.
- Booking multi-item ditolak seluruhnya jika satu item/tanggal tidak cukup.
- Check dan insert booking berada pada satu SQLite transaction.
- Booking accepted menahan stok; cancelled/rejected melepas/tidak menahan stok.
- Status tidak dapat dilompati atau diproses dua kali.
- Unit dan integration tests lulus.

## 3. Dekrisna — Pengembalian, Denda, dan Laporan

### Tanggung jawab utama

1. Menampilkan daftar booking yang sedang `ongoing` dan dapat dikembalikan.
2. Membuat form pengembalian per booking.
3. Memasukkan jumlah baik, rusak, dan hilang untuk setiap item.
4. Memvalidasi total kuantitas sama dengan jumlah yang disewa.
5. Menghitung denda dari replacement price snapshot.
6. Mengurangi stok layak sewa untuk barang rusak/hilang.
7. Mencatat stock movement.
8. Memastikan return hanya bisa dicatat sekali.
9. Membuat laporan pendapatan sewa, denda, total, dan barang terlaris.
10. Membuat grafik/filter periode dengan `fl_chart`.
11. Membuat unit/integration/widget tests modul return dan report.

### File yang menjadi tanggung jawab Dekrisna

- `lib/features/returns/**`
- `lib/features/reports/**`
- `test/features/returns/**`
- `test/features/reports/**`
- `docs/MODULE_CONTRACT_RETURNS_REPORTS.md`

### File yang tidak boleh diubah Dekrisna

- `lib/core/database/**`
- `lib/shared/models/**`
- `lib/core/router/**`
- `lib/core/theme/**`
- `lib/features/inventory/**`
- `lib/features/customers/**`
- `lib/features/bookings/**`
- `pubspec.yaml` dan `pubspec.lock`
- `main.dart`/root app shell

Jika butuh schema, model, route, atau dependency baru, ajukan kepada Pandu. Jangan membuat ReturnRecord, Booking, atau database kedua.

### Definition of Done Dekrisna

- Hanya booking `ongoing` yang bisa dikembalikan.
- Semua booking items mempunyai detail jumlah baik/rusak/hilang.
- Jumlah baik + rusak + hilang sama dengan quantity booking.
- Denda sesuai harga ganti snapshot.
- Stok hanya dikurangi untuk barang rusak/hilang.
- Return, denda, update stok, stock movement, dan status booking terjadi atomik.
- Return kedua untuk booking sama ditolak.
- Laporan memisahkan pendapatan sewa dan denda.
- Deposit tidak dihitung sebagai pendapatan kedua kali.
- Filter tanggal dan grafik sesuai data.
- Unit dan integration tests lulus.

---

# BAGIAN G — GIT WORKFLOW TIM

## 1. Repository

Pandu membuat satu repository GitHub bersama. Nama sementara yang disarankan:

```text
event-rental-app
```

Atur repository private selama pengembangan bila diperlukan. Undang anggota sebagai collaborator. Setiap anggota menggunakan akun GitHub masing-masing.

## 2. Strategi branch

```text
main
├── feat/pandu-foundation-inventory
├── feat/diktu-booking
└── feat/dekrisna-returns-reports
```

Branch anggota dibuat dari `main` yang sudah berisi fondasi stabil.

## 3. Pandu: membuat fondasi pertama

Contoh alur (Pandu menyesuaikan nama folder/repository):

```bash
# Clone repository bersama
git clone <URL_REPOSITORY>
cd event-rental-app

# Buat branch pekerjaan Pandu
git switch -c feat/pandu-foundation-inventory

# Setelah project dan fondasi selesai, jalankan pemeriksaan
dart format lib test
flutter analyze
flutter test

git status
git add -A
git diff --cached --check
git commit -m "feat: add project foundation and inventory management"
git push -u origin feat/pandu-foundation-inventory
```

Pandu membuat Pull Request ke `main`, review, lalu merge.

## 4. Diktu dan Dekrisna: mulai dari fondasi terbaru

Masing-masing clone repository di komputer/folder sendiri. Jangan menggunakan folder kerja Pandu secara bersamaan.

Diktu:

```bash
git clone <URL_REPOSITORY>
cd event-rental-app
git switch -c feat/diktu-booking
```

Dekrisna:

```bash
git clone <URL_REPOSITORY>
cd event-rental-app
git switch -c feat/dekrisna-returns-reports
```

Jika clone sudah ada:

```bash
git switch main
git pull --ff-only origin main
git switch -c <branch-masing-masing>
```

Sebelum coding, pastikan `AGENTS.md` dan `docs/DATABASE_CONTRACT.md` sudah ada dan sesuai.

## 5. Sebelum push

Setiap anggota wajib:

```bash
dart format lib test
flutter analyze
flutter test
git status
git diff --check
```

Lalu stage hanya folder miliknya, bukan `git add .` secara membabi buta:

Diktu:

```bash
git add lib/features/bookings test/features/bookings docs/MODULE_CONTRACT_BOOKING.md
```

Dekrisna:

```bash
git add lib/features/returns lib/features/reports test/features/returns test/features/reports docs/MODULE_CONTRACT_RETURNS_REPORTS.md
```

Pandu memeriksa file staging, kemudian anggota membuat commit dan push branch sendiri.

## 6. Aturan commit

Gunakan Conventional Commits:

- `feat:` fitur baru.
- `fix:` perbaikan bug.
- `test:` menambah/memperbaiki test.
- `refactor:` perubahan struktur tanpa mengubah perilaku.
- `docs:` dokumentasi.
- `chore:` maintenance/konfigurasi.

Contoh:

```text
feat: add rental inventory management
feat: add date-based booking availability
feat: add rental return and damage penalties
feat: add revenue reports
fix: prevent overlapping rental overbooking
test: cover inclusive rental date availability
docs: add project setup and user guide
```

**Jangan gunakan `git push --force`, `git reset --hard`, atau menghapus branch anggota lain.** Konflik diselesaikan melalui review dan merge biasa.

---

# BAGIAN H — PROMPT OPENCODE UNTUK SETIAP ANGGOTA

## PROMPT UMUM — dipakai semua anggota sebelum tugas khusus

Salin prompt berikut pada awal session OpenCode masing-masing:

```text
Kamu bekerja pada project kelompok EventRent, aplikasi penyewaan tenda dan kursi acara.

Baca AGENTS.md dan docs/PRD_Team_Guide_EventRent.md terlebih dahulu.
Jangan membuat project Flutter baru.
Jangan menjalankan flutter create.
Jangan menggandakan database, model, service, provider, router, atau business logic.
Jangan mengubah file di luar ownership anggota.

Sebelum coding:
1. Pastikan terminal berada di root project yang memiliki pubspec.yaml.
2. Periksa git status dan branch aktif.
3. Baca struktur folder aktual.
4. Baca docs/DATABASE_CONTRACT.md.
5. Identifikasi file existing yang dapat digunakan kembali.
6. Jangan mengubah file dulu.
7. Berikan laporan singkat tentang struktur dan batas file tugasmu.

Gunakan Flutter stable dan Dart 3 yang sudah dikunci oleh project.
Gunakan Riverpod, go_router, sqflite, fl_chart, dan flutter_test sesuai dependency aktual.

Setiap uang harus integer rupiah. Tanggal booking menggunakan date-only YYYY-MM-DD dan rentang tanggal inklusif.
Semua perubahan database yang saling bergantung harus menggunakan SQLite transaction.

Jangan commit, push, merge, atau menjalankan perintah Git destruktif tanpa instruksi manusia.
Jangan mengklaim test berhasil sebelum benar-benar menjalankannya.
```

---

## PROMPT PANDU — FASE P1: FONDASI PROJECT, DATABASE, MODEL BERSAMA

**Pandu menjalankan prompt ini pertama kali.** Diktu dan Dekrisna belum mulai implementasi modul sebelum fondasi ini merge ke `main`.

```text
# EVENTRENT - PANDU P1: PROJECT FOUNDATION & DATABASE CONTRACT

Kamu adalah Senior Flutter Architect dan Database Engineer.
Anggota yang mengerjakan tugas ini: Pandu.
Baca AGENTS.md jika tersedia dan ikuti PRD_Team_Guide_EventRent.md.

TUJUAN:
Menyiapkan fondasi project yang stabil agar Diktu dan Dekrisna dapat mengembangkan modul terpisah tanpa mengubah schema, model bersama, atau membuat duplikasi.

TAHAP 1 — INSPEKSI
- Pastikan ini root project Flutter atau repository kosong yang akan diinisialisasi.
- Jangan membuat folder project bersarang.
- Periksa Flutter/Dart dan dependency yang tersedia.
- Jika repository belum mempunyai project Flutter, inisialisasi pada root repository yang tepat, bukan membuat project kedua di dalamnya.
- Periksa .gitignore.

TAHAP 2 — ARSITEKTUR
Tetapkan feature-first structure sesuai PRD.
Gunakan flutter_riverpod, go_router, sqflite, path, intl (jika diperlukan), fl_chart, flutter_test, dan sqflite_common_ffi sebagai dev dependency jika cocok.
Tambahkan dependency satu kali melalui pubspec.yaml.
Jangan menambahkan package yang tidak diperlukan.

TAHAP 3 — DATABASE
Buat satu AppDatabase/DatabaseService sebagai satu-satunya pintu akses database.
Buat seluruh tabel awal sesuai docs/PRD_Team_Guide_EventRent.md:
- rental_items
- customers
- bookings
- booking_items
- return_records
- return_items
- stock_movements

Aktifkan foreign keys, constraints, index, database version, dan onUpgrade/migration.
Jangan membuat schema kedua pada setiap module service.
Buat DATABASE_CONTRACT.md berisi schema final, status, cara memperoleh database handle, dan aturan transaksi.
Setelah migration pertama digunakan, jangan mengedit migration lama; buat migration baru jika perubahan memang diperlukan.

TAHAP 4 — SHARED MODELS
Buat model bersama:
RentalItem, Customer, Booking, BookingItem, BookingStatus, ReturnRecord, ReturnItem, StockMovement.
Setiap model memiliki fromMap/toMap.
Enum disimpan sebagai string eksplisit.
Pastikan tipe uang int, quantity int, tanggal date-only konsisten.
Buat mapping dan model tests.

TAHAP 5 — COMMON APP FOUNDATION
Buat main.dart, app.dart, app theme Material 3, database provider, router dasar, root navigation shell, common loading/empty/error widgets.
Buat route placeholder atau route entry untuk inventory, customers, bookings, returns, reports. Jangan membuat screen placeholder duplikat setelah modul asli tersedia.

TAHAP 6 — OWNERSHIP
Pandu satu-satunya pemilik:
- lib/core/database/**
- lib/shared/models/**
- lib/core/router/**
- lib/core/theme/**
- pubspec.yaml dan pubspec.lock
- main.dart/app.dart

Diktu kelak hanya mengerjakan lib/features/bookings/**.
Dekrisna kelak hanya mengerjakan lib/features/returns/** dan lib/features/reports/**.
Jangan mengerjakan modul anggota lain.

TAHAP 7 — TESTING
Buat migration/database tests:
- database dapat dibuka.
- foreign key aktif.
- semua tabel tersedia.
- CRUD test sederhana untuk model bersama.
- close dan reopen tetap mempertahankan data.
- invalid foreign key ditolak.

Jalankan dart format lib test, flutter analyze, flutter test.

JANGAN:
- membuat UI booking, return, atau laporan lengkap.
- mengubah requirement bisnis.
- membuat service/database duplikat.
- commit/push otomatis.

OUTPUT:
1. Struktur project.
2. Daftar tabel dan schema.
3. Model bersama yang dibuat.
4. API akses database.
5. File yang dibuat/diubah.
6. Test dan hasil aktual.
7. Risiko/keputusan yang perlu disetujui.

Selesaikan fondasi ini dan dokumentasikan kontrak sebelum anggota lain mulai coding.
```

## PROMPT PANDU — FASE P2: INVENTORY DAN CUSTOMER

```text
# EVENTRENT - PANDU P2: INVENTORY & CUSTOMER MODULE

Kamu adalah Flutter Developer. Lanjutkan project existing. Baca AGENTS.md, PRD, dan DATABASE_CONTRACT.md.

Scope milik Pandu:
- lib/features/inventory/**
- lib/features/customers/**
- test/features/inventory/**
- test/features/customers/**

Jangan mengubah booking, returns, reports, shared models, database schema, router, atau pubspec tanpa alasan dan persetujuan.

INVENTORY:
Implementasikan create/list/detail/update/archive rental item.
Implementasikan delete permanen rental item yang belum pernah dipakai pada booking (hapus stock_movements terkait lalu rental_items dalam satu transaksi); item yang memiliki booking historis ditolak dan harus diarsipkan.
Implementasikan penambahan stok dan koreksi stok melalui transaksi database.
Setiap penyesuaian stok harus membuat stock_movements dengan quantity_delta yang benar.
Jangan mengubah stok langsung dari widget.
Tampilkan total stock dan available stock untuk tanggal terpilih. Available stock harus memakai kontrak reservation date dari PRD; jika booking service belum ada, buat interface/provider yang dapat diintegrasikan, jangan membuat perhitungan booking palsu.

CUSTOMER:
Implementasikan create/list/detail/update/archive customer.
Implementasikan delete permanen customer yang belum memiliki riwayat booking; customer yang memiliki booking tidak boleh dihapus fisik dan harus diarsipkan.
Validasi nama dan nomor telepon sesuai PRD.

UI:
Material 3, bahasa Indonesia, form validation, loading/empty/error state, konfirmasi archive dan delete.
Gunakan Riverpod providers dan services.
Jangan gunakan dummy data sebagai sumber utama.

TEST:
- CRUD rental item.
- Harga/stok negatif ditolak.
- Stock adjustment dan stock movement atomik.
- CRUD customer.
- Archive tidak menghapus booking historis.
- Delete permanen barang/pelanggan tanpa riwayat booking; delete ditolak jika sudah direferensikan booking.
- Persistence setelah database close/reopen.

Jalankan format, analyze, test. Laporkan file yang dibuat/diubah dan hasil aktual.
Jangan commit/push otomatis.
```

## PROMPT DIKTU — FASE D1: INSPEKSI KONTRAK BOOKING

```text
# EVENTRENT - DIKTU D1: BOOKING MODULE CONTRACT INSPECTION

Kamu adalah Flutter Developer yang bertanggung jawab atas modul Booking & Availability.
Baca AGENTS.md, PRD_Team_Guide_EventRent.md, dan docs/DATABASE_CONTRACT.md.

Jangan coding dulu.
Periksa:
- Booking dan BookingItem shared models.
- BookingStatus enum.
- RentalItem dan Customer model.
- AppDatabase access API.
- Database provider.
- Tabel bookings dan booking_items.
- Routing contract dan theme.

Buat rencana implementasi hanya pada:
lib/features/bookings/**
test/features/bookings/**
docs/MODULE_CONTRACT_BOOKING.md

Jangan edit core/database, shared/models, router, theme, inventory, customers, pubspec, atau root app.
Jangan membuat Booking model atau database baru.

Tulis proposal nama service, method, provider, screen, dan test. Konfirmasi bahwa semua aturan tanggal inklusif, diskon, deposit, dan status sesuai PRD.
Tunggu persetujuan sebelum implementasi.
```

## PROMPT DIKTU — FASE D2: IMPLEMENTASI BOOKING & AVAILABILITY

```text
# EVENTRENT - DIKTU D2: BOOKING & DATE-BASED AVAILABILITY

Implementasikan seluruh modul Booking sesuai PRD dan kontrak database. Baca AGENTS.md dan MODULE_CONTRACT_BOOKING.md.

OWNERSHIP:
Hanya edit:
- lib/features/bookings/**
- test/features/bookings/**
- docs/MODULE_CONTRACT_BOOKING.md
Jangan edit database schema, shared models, router, theme, inventory, customers, pubspec, atau main.dart. Jika perlu perubahan file tersebut, berhenti dan minta Pandu.

DOMAIN/LOGIC:
Buat fungsi Dart biasa untuk:
- normalizeDate(date)
- calculateRentalDays(start, end) dengan tanggal inklusif
- calculateLineSubtotal(quantity, dailyPrice, days)
- calculateDiscount(subtotal, days)
- calculateRentalTotal(subtotal, discount)
- calculateDeposit(total) ceil ke kelipatan Rp1.000
- check availability untuk setiap tanggal dan setiap item

BOOKING SERVICE:
- createBooking harus memvalidasi customer, active item, tanggal, item, quantity.
- Start date tidak boleh masa lalu; start <= end.
- Gabungkan/validasi duplicate rental item agar satu barang hanya satu baris per booking.
- Hitung harga dari snapshot harga saat booking.
- Cek seluruh tanggal secara inklusif.
- Booking diterima hanya jika semua item pada semua tanggal cukup.
- Jika stok kurang pada satu tanggal, simpan sebagai rejected dengan rejection_reason bila sesuai schema; tidak menahan stok.
- Cek availability dan insert booking/items dalam satu SQLite transaction.
- Jangan pernah mengurangi rental_items.total_stock saat booking dibuat. Booking hanya membuat reservation melalui status dan rentang tanggal.
- Booking item menyimpan item name, daily price, replacement price snapshot.
- Booking accepted berstatus booked.
- markAsOngoing hanya dari booked dan sesuai tanggal mulai.
- cancelBooking hanya untuk booked; status cancelled membuat reservasi dilepas.
- Jangan proses booking dua kali atau mengizinkan transisi status tidak valid.

AVAILABILITY:
Untuk setiap item/date:
available = total_stock - reserved_quantity.
Status booked menahan start_date..end_date inklusif.
Status ongoing menahan item mulai start_date sampai actual return selesai; jangan lepas hanya karena end_date rencana terlewati.
Status returned menahan secara historis start_date..actual_return_date.
Cancelled dan rejected tidak menahan stok.

PRICE ACCEPTANCE TEST:
1) 100 kursi x Rp5.000 x 2 hari = Rp1.000.000, diskon Rp0, deposit Rp200.000.
2) 100 kursi x Rp5.000 x 3 hari = subtotal Rp1.500.000, diskon Rp150.000, total Rp1.350.000, deposit Rp270.000.
3) Total Rp1.001.000 menghasilkan deposit Rp201.000.

STOCK ACCEPTANCE TEST:
Stok 300 kursi. Booking 250 kursi tanggal 10 sampai 11. Booking baru 100 kursi tanggal 11 sampai 12 harus rejected karena tanggal 11 hanya tersedia 50.
Tambahkan test bahwa kekurangan pada hari terakhir atau hari tengah juga menolak seluruh booking.
Tambahkan test multi-item: jika salah satu jenis barang kurang, seluruh booking ditolak dan tidak ada item/stock yang ter-reserve sebagian.

UI:
Buat booking list, booking form, booking detail.
Form memuat customer, date range, pilihan item, quantity, harga, subtotal, diskon, total, deposit.
Tampilkan availability per tanggal atau pesan jelas jika tidak tersedia.
Tampilkan status dan rejection reason.
Semua tombol aktif, form tervalidasi, loading/empty/error state tersedia.
Gunakan Riverpod dan routing yang sudah ada, tetapi JANGAN edit root router; sediakan screen dan berikan instruksi route kepada Pandu.

TEST:
Unit tests untuk perhitungan.
Integration tests menggunakan SQLite sungguhan untuk overlap tanggal, transaction, status, cancellation, persistence.
Widget tests untuk form, validation, unavailable state, booking detail.
Gunakan fixed DateTime/clock injection agar test deterministik.

Jalankan dart format lib test, flutter analyze, flutter test.
Jangan menghapus test existing. Jangan commit/push otomatis.
Berikan laporan file dan hasil test aktual.
```

## PROMPT DEKRISNA — FASE K1: INSPEKSI RETURN DAN REPORT

```text
# EVENTRENT - DEKRISNA K1: RETURN & REPORT CONTRACT INSPECTION

Kamu adalah Flutter Developer yang bertanggung jawab atas Pengembalian, Denda, dan Laporan Pendapatan.
Baca AGENTS.md, PRD_Team_Guide_EventRent.md, DATABASE_CONTRACT.md, dan jika tersedia MODULE_CONTRACT_BOOKING.md.

Jangan coding dulu.
Periksa shared models Booking, BookingItem, ReturnRecord, ReturnItem, RentalItem, StockMovement; status booking; tabel return_records/return_items/stock_movements; serta API AppDatabase.
Periksa cara booking item menyimpan snapshot harga ganti.

Scope hanya:
- lib/features/returns/**
- lib/features/reports/**
- test/features/returns/**
- test/features/reports/**
- docs/MODULE_CONTRACT_RETURNS_REPORTS.md

Jangan edit database, shared models, router, theme, inventory, customers, bookings, pubspec, atau root app.
Jangan membuat model ReturnRecord/Booking kedua.

Buat proposal method service, provider, screen, query laporan, dan test. Pastikan denda menggunakan replacement_price_snapshot dan deposit tidak dihitung sebagai pendapatan tambahan.
Laporkan dependensi yang kurang kepada Pandu. Tunggu sebelum implementasi.
```

## PROMPT DEKRISNA — FASE K2: PENGEMBALIAN DAN DENDA

```text
# EVENTRENT - DEKRISNA K2: RETURNS & DAMAGE PENALTIES

Implementasikan modul pengembalian dan denda sesuai PRD dan kontrak database.
Baca AGENTS.md, DATABASE_CONTRACT.md, dan MODULE_CONTRACT_RETURNS_REPORTS.md.

OWNERSHIP:
Hanya edit:
- lib/features/returns/**
- test/features/returns/**
- docs/MODULE_CONTRACT_RETURNS_REPORTS.md
Jangan edit database schema, shared models, router, theme, inventory, customers, bookings, pubspec, atau main.dart. Jika butuh perubahan, ajukan ke Pandu.

RETURN WORKFLOW:
- Tampilkan booking status ongoing yang belum returned.
- Admin memasukkan good_quantity, damaged_quantity, lost_quantity per booking item.
- Validasi quantity >= 0.
- Validasi good + damaged + lost == booking item quantity untuk setiap item.
- Harga ganti memakai replacement_price_snapshot dari booking item.
- Penalty per item = (damaged + lost) * replacement_price_snapshot.
- Total penalty = sum semua penalty.
- actual_return_date tidak boleh sebelum start_date.
- Satu booking hanya boleh punya satu final return record.
- Return hanya boleh dilakukan pada booking status ongoing.

ATOMIC TRANSACTION:
Dalam satu SQLite transaction:
1. Re-check status booking masih ongoing.
2. Re-check belum ada return record untuk booking tersebut.
3. Validasi seluruh detail kuantitas.
4. Insert return_records.
5. Insert return_items.
6. Kurangi rental_items.total_stock sebesar damaged + lost untuk item masing-masing.
7. Insert stock_movements quantity_delta negatif untuk rusak/hilang.
8. Update booking menjadi returned dan simpan actual_return_date.
Semua berhasil atau semua rollback.

PENTING:
- Jangan menambah total_stock untuk barang good karena stok tidak pernah dikurangi saat booking dibuat.
- Jangan menghitung denda menggunakan replacement price inventaris terkini.
- Jangan izinkan return kedua.
- Jika pengurangan stok menyebabkan future bookings melebihi stok, tampilkan availability conflict warning; jangan membatalkan booking lain diam-diam.

UI:
Buat return list, return detail/form, ringkasan kuantitas dan total denda, konfirmasi penyimpanan.
Gunakan Riverpod dan theme existing. Jangan edit root router; berikan route integration instruction ke Pandu.

TEST:
- Return normal semua good → penalty 0 dan total_stock tidak berubah.
- 2 rusak + 1 hilang harga ganti Rp35.000 → penalty Rp105.000 dan stock berkurang 3.
- Jumlah tidak cocok → ditolak dan DB tidak berubah.
- Negative quantity → ditolak.
- Return kedua → ditolak.
- Booking booked tidak dapat direturn.
- Transaction rollback jika salah satu operasi database gagal.
- Return status dan stock movements konsisten.
- Persistence close/reopen.

Jalankan format, analyze, dan seluruh test. Jangan commit/push otomatis.
```

## PROMPT DEKRISNA — FASE K3: LAPORAN PENDAPATAN

```text
# EVENTRENT - DEKRISNA K3: REVENUE REPORTS

Lanjutkan project existing. Baca AGENTS.md, PRD, dan MODULE_CONTRACT_RETURNS_REPORTS.md.

OWNERSHIP:
Hanya edit:
- lib/features/reports/**
- test/features/reports/**
Jangan edit core database, shared models, router, theme, module anggota lain, atau pubspec tanpa persetujuan Pandu.

REPORT DEFINITION:
- Pendapatan sewa dihitung hanya untuk booking status returned.
- Pendapatan sewa = sum bookings.rental_total.
- Pendapatan denda = sum return_records.damage_penalty_total.
- Total pendapatan = pendapatan sewa + pendapatan denda.
- Deposit adalah bagian dari rental_total, bukan tambahan revenue.
- booked, ongoing, cancelled, rejected tidak dihitung.
- Filter tanggal berdasarkan actual_return_date.
- Rentang filter tanggal inklusif.

IMPLEMENTASI:
- ReportService dengan query agregasi SQLite.
- Summary cards: rental revenue, penalty revenue, total revenue, returned booking count.
- Produk/barang terlaris berdasarkan total quantity dari booking returned.
- Filter harian, bulanan, dan custom date range.
- Grafik dengan fl_chart yang membaca data hasil query, bukan dummy.
- Loading, empty, error state.
- Format rupiah dan tanggal Indonesia.

TEST:
- Returned masuk laporan.
- Booked/ongoing/cancelled/rejected tidak masuk.
- Penalty terpisah dari rental revenue.
- Deposit tidak double count.
- Range awal/akhir inklusif.
- Periode kosong menampilkan empty state.
- Barang terlaris dihitung dari quantity yang benar.
- Query laporan tidak mengubah data database.

Gunakan data SQLite aktual. Jangan membuat laporan dengan hardcoded angka.
Jalankan format, analyze, test. Jangan commit/push otomatis. Laporkan hasil aktual.
```

## PROMPT PANDU — FASE P3: INTEGRASI MODUL DAN FINAL REVIEW

```text
# EVENTRENT - PANDU P3: MODULE INTEGRATION & REGRESSION QA

Kamu adalah Project Integrator dan QA Lead.
Baca AGENTS.md dan PRD.
Periksa Pull Request/branch hasil Diktu dan Dekrisna yang sudah disetujui.
Jangan menimpa perubahan anggota lain.

INTEGRATION:
1. Integrasikan Booking screens/providers ke router existing.
2. Integrasikan Return screens/providers ke router existing.
3. Integrasikan Reports screen/providers ke router existing.
4. Pastikan semua modul memakai satu AppDatabase dan shared models.
5. Pastikan tidak ada service, model, provider, route, atau database duplikat.
6. Pastikan theme dan navigation konsisten.
7. Jangan mengubah rule harga/stock/denda tanpa persetujuan tim.
8. Jika ada schema mismatch, buat perubahan migration baru; jangan mengedit migration lama yang sudah dipakai.

REGRESSION TEST:
- Inventory/customer CRUD.
- Stock adjustments & movement.
- Booking date overlap.
- Pricing/discount/deposit.
- Booking cancellation/status.
- Return good/damaged/lost.
- Penalty and stock changes.
- Revenue reports.
- Database persistence.
- Foreign keys and integrity.

Jalankan:
dart format lib test
flutter analyze
flutter test

Tambahkan atau perbaiki integration tests. Jangan menghapus test existing hanya untuk membuat suite lulus.

OUTPUT:
- Daftar konflik integrasi dan penyelesaiannya.
- File yang berubah.
- Jumlah test aktual.
- Hasil analyze.
- Risiko yang belum terselesaikan.
- Instruksi manual testing Android.
Jangan build release atau push/merge otomatis tanpa persetujuan Pandu.
```

---

# BAGIAN I — TEST MATRIX WAJIB

Test berikut menjadi acceptance criteria. Anggota harus menambahkan test pada modul masing-masing.

## 1. Inventory tests — Pandu

| ID | Skenario | Expected result |
|---|---|---|
| INV-01 | Tambah kursi dengan stok 300 | Tersimpan |
| INV-02 | Harga sewa negatif | Ditolak |
| INV-03 | Harga ganti negatif | Ditolak |
| INV-04 | Stok negatif | Ditolak |
| INV-05 | Restock 20 unit | total_stock +20 dan movement +20 |
| INV-06 | Arsip barang yang punya riwayat booking | Data historis tetap ada |
| INV-07 | Update nama/harga barang | Snapshot booking lama tidak berubah |
| INV-08 | Hapus permanen barang tanpa riwayat booking | Barang dan movement terkait terhapus |
| INV-09 | Hapus permanen barang yang punya riwayat booking | Ditolak, data historis tetap ada |

## 2. Customer tests — Pandu

| ID | Skenario | Expected result |
|---|---|---|
| CUS-01 | Tambah pelanggan valid | Tersimpan |
| CUS-02 | Nama kosong | Ditolak |
| CUS-03 | Update pelanggan | Data berubah |
| CUS-04 | Arsip pelanggan yang punya booking | Booking lama tetap utuh |
| CUS-05 | Hapus permanen pelanggan tanpa riwayat booking | Pelanggan terhapus |
| CUS-06 | Hapus permanen pelanggan yang punya booking | Ditolak, booking lama tetap utuh |

## 3. Booking & pricing tests — Diktu

| ID | Skenario | Expected result |
|---|---|---|
| BKG-01 | 100 kursi × Rp5.000 × 2 hari | Total Rp1.000.000 |
| BKG-02 | BKG-01 deposit | Rp200.000 |
| BKG-03 | 100 kursi × Rp5.000 × 3 hari | Total Rp1.350.000 |
| BKG-04 | BKG-03 deposit | Rp270.000 |
| BKG-05 | Total Rp1.001.000 | Deposit Rp201.000 |
| BKG-06 | Start date setelah end date | Ditolak |
| BKG-07 | Start date masa lalu | Ditolak |
| BKG-08 | Stok 300, sewa 250 tanggal 10–11, minta 100 tanggal 11–12 | Ditolak |
| BKG-09 | Stok kurang hanya pada hari terakhir | Seluruh booking ditolak |
| BKG-10 | Item A cukup, item B kurang | Seluruh booking ditolak; tidak ada partial reservation |
| BKG-11 | Dua booking pada tanggal yang tidak tumpang tindih | Keduanya dapat diterima jika stok cukup |
| BKG-12 | Cancel booking status booked | Stok reservasi dilepas |
| BKG-13 | Cancel booking status ongoing | Ditolak; wajib return |
| BKG-14 | Process booking dua kali | Transisi kedua ditolak |
| BKG-15 | Harga rental item berubah setelah booking | Snapshot booking lama tetap |
| BKG-16 | Rental item archived dipilih untuk booking baru | Ditolak |

## 4. Return tests — Dekrisna

| ID | Skenario | Expected result |
|---|---|---|
| RET-01 | Semua barang kembali baik | Denda 0, total_stock tidak bertambah |
| RET-02 | 2 rusak + 1 hilang, harga ganti Rp35.000 | Denda Rp105.000 |
| RET-03 | Good + damaged + lost kurang dari quantity booking | Ditolak |
| RET-04 | Good + damaged + lost lebih dari quantity booking | Ditolak |
| RET-05 | Quantity negatif | Ditolak |
| RET-06 | Return booking status booked | Ditolak |
| RET-07 | Return booking status ongoing | Berhasil jika seluruh validasi terpenuhi |
| RET-08 | Return booking yang sama dua kali | Ditolak |
| RET-09 | Harga ganti inventaris berubah setelah booking | Denda tetap memakai snapshot lama |
| RET-10 | DB gagal saat update stok | Seluruh return transaction rollback |
| RET-11 | Barang rusak/hilang | total_stock berkurang dan movement negatif tercatat |

## 5. Reports tests — Dekrisna

| ID | Skenario | Expected result |
|---|---|---|
| REP-01 | Booking returned | Rental revenue dihitung |
| REP-02 | Booking booked | Tidak dihitung |
| REP-03 | Booking ongoing | Tidak dihitung |
| REP-04 | Booking cancelled/rejected | Tidak dihitung |
| REP-05 | Return punya damage penalty | Penalty revenue terpisah |
| REP-06 | Deposit dihitung sebagai komponen total sewa | Tidak terjadi double count |
| REP-07 | Filter start dan end date | Kedua tanggal inklusif |
| REP-08 | Periode tanpa transaksi | Empty state dan total nol |
| REP-09 | Popular item | Berdasarkan total quantity yang benar |
| REP-10 | Report query | Tidak mengubah data |

## 6. Database/integration tests — Pandu mengoordinasikan

- Semua foreign keys aktif.
- `PRAGMA foreign_key_check` tidak menghasilkan pelanggaran.
- `PRAGMA integrity_check` menghasilkan `ok`.
- Data tetap ada setelah database close dan reopen.
- Booking check dan insert berjalan atomik.
- Return updates dan stock movement berjalan atomik.
- Tidak ada stok negatif.
- Tidak ada duplicate final return.
- Migration versi baru tidak menghapus data lama.

---

# BAGIAN J — SEED DATA UNTUK DEMO

Gunakan data fiktif ini setelah UI tersedia. Masukkan lewat UI aplikasi, bukan dengan mengubah file database secara manual.

## 1. Contoh inventaris

| Nama barang | Stok total | Harga sewa/hari | Harga ganti |
|---|---:|---:|---:|
| Kursi Plastik | 300 | Rp5.000 | Rp35.000 |
| Kursi Futura | 100 | Rp8.000 | Rp150.000 |
| Tenda 4 × 6 m | 10 | Rp150.000 | Rp2.500.000 |
| Meja Lipat | 30 | Rp15.000 | Rp250.000 |
| Meja Bundar | 15 | Rp25.000 | Rp500.000 |
| Lampu Dekorasi | 20 | Rp12.000 | Rp200.000 |

Harga selain contoh kursi merupakan data demonstrasi, bukan harga pasar.

## 2. Contoh booking demo

### Booking A — dua hari

- Pelanggan: Nadia Putri.
- Barang: 100 Kursi Plastik.
- Harga sewa: Rp5.000/hari.
- Tanggal: dua hari inklusif.
- Subtotal/total: Rp1.000.000.
- Deposit: Rp200.000.

### Booking B — tiga hari

- Pelanggan: Arga Pratama.
- Barang: 100 Kursi Plastik.
- Harga sewa: Rp5.000/hari.
- Durasi: tiga hari inklusif.
- Subtotal: Rp1.500.000.
- Diskon: Rp150.000.
- Total: Rp1.350.000.
- Deposit: Rp270.000.

Jangan membuat kedua booking tersebut pada rentang tanggal yang sama jika total permintaan melampaui stok 300. Tujuan data demo adalah menunjukkan availability yang benar, bukan memaksa semua transaksi berhasil.

## 3. Contoh return demo

Booking yang berisi 100 Kursi Plastik:

- 97 baik.
- 2 rusak.
- 1 hilang.
- Harga ganti snapshot Rp35.000.
- Denda = 3 × Rp35.000 = Rp105.000.
- Stok layak sewa berkurang 3.
- Stock movement tercatat −3.

---

# BAGIAN K — RISIKO UTAMA DAN PENCEGAHAN BUG

| Risiko | Pencegahan wajib | Owner |
|---|---|---|
| Booking overlap lolos karena hanya cek tanggal mulai | Loop seluruh tanggal inklusif dan cek seluruh item | Diktu |
| Dua booking bersamaan menyebabkan overbooking | Check dan insert dalam satu SQLite transaction | Diktu + Pandu review |
| Stok berkurang saat booking dibuat lalu berkurang lagi saat return | Booking hanya reservation; total_stock tidak dikurangi saat booking | Semua |
| Barang baik menambah stok dua kali saat return | Barang baik tidak menambah total_stock | Dekrisna |
| Harga booking lama berubah setelah harga inventaris diedit | Simpan price/name snapshots | Pandu + Diktu |
| Harga ganti lama berubah | Simpan replacement price snapshot | Pandu + Diktu |
| Return ganda menambah denda/stok dua kali | Unique return booking + transaction + status guard | Dekrisna |
| Deposit dihitung sebagai pendapatan tambahan | Deposit adalah bagian rental_total | Dekrisna |
| Status final berubah sembarangan | Enum/status transition service dan tests | Diktu + Dekrisna |
| Model/service duplikat antaranggota | Ownership file dan shared contract | Pandu |
| Migration menghapus data lama | Migration version baru, jangan edit migration lama | Pandu |
| Data hanya tersimpan di memori | Semua CRUD memakai SQLite dan persistence tests | Semua |
| Test hanya mock sehingga tidak menguji SQLite | Integration tests menggunakan SQLite nyata/FFI | Semua |
| OpenCode mengubah file lintas modul | Scope path eksplisit pada setiap prompt; review `git diff` | Semua |

## Catatan khusus stok setelah barang rusak/hilang

Ketika barang rusak/hilang dikurangi dari `total_stock`, booking masa depan yang sebelumnya sudah diterima mungkin menjadi kekurangan stok. Sistem harus melakukan pengecekan ulang terhadap tanggal-tanggal booking mendatang dan menampilkan konflik untuk diselesaikan admin. Jangan otomatis mengubah status booking lain atau menghapus reservasinya tanpa persetujuan manusia.

---

# BAGIAN L — ATURAN KHUSUS OPENCode + DEEPSEEK FLASH V4 FREE

Model gratis dapat memiliki batas konteks atau kualitas output yang berubah. Untuk mengurangi risiko:

1. Jalankan OpenCode dari root project yang benar.
2. Gunakan prompt umum untuk membaca `AGENTS.md` dan PRD.
3. Minta agent melakukan inspeksi read-only sebelum coding.
4. Implementasikan satu fase dalam satu prompt.
5. Jangan meminta agent membuat puluhan file sekaligus jika kontrak belum jelas.
6. Setelah setiap fase, jalankan format, analyze, dan test.
7. Jika agent mulai membuat file yang sudah ada, hentikan dan minta ia menggunakan implementasi existing.
8. Minta agent merangkum file yang berubah.
9. Periksa `git diff` sebelum menerima perubahan.
10. Jangan menganggap perintah sukses jika output tidak ditampilkan.

## Prompt pemulihan ketika OpenCode mulai menduplikasi

```text
STOP. Jangan lanjut mengubah file.

Kamu berpotensi membuat implementasi yang menduplikasi atau bertentangan dengan project existing.

Lakukan langkah berikut:
1. Hentikan seluruh rencana perubahan.
2. Baca ulang AGENTS.md dan PRD.
3. Periksa git status dan git diff.
4. Identifikasi file existing dengan fungsi yang sama.
5. Laporkan file baru/duplikat yang hendak dibuat.
6. Jangan hapus atau overwrite apa pun.
7. Sarankan perubahan minimal pada implementasi existing.

Tunggu persetujuan sebelum melanjutkan.
```

## Prompt review sebelum commit

```text
Lakukan code review read-only pada perubahan di branch ini.

Periksa:
- Apakah ada file di luar ownership yang berubah?
- Apakah ada model/service/provider/database duplikat?
- Apakah aturan PRD dipatuhi?
- Apakah transaksi SQLite atomik?
- Apakah tanggal inklusif?
- Apakah perhitungan uang integer?
- Apakah test menguji skenario nyata?
- Apakah ada dummy data di production code?
- Apakah error ditelan oleh catch kosong?

Jangan mengubah file. Berikan daftar temuan berdasarkan severity dan path file.
```

---

# BAGIAN M — DEFINITION OF DONE / KRITERIA PROYEK SELESAI

Proyek baru boleh dinyatakan selesai jika semua poin berikut terpenuhi.

## Fungsional

- [ ] CRUD inventaris barang berfungsi.
- [ ] CRUD pelanggan berfungsi.
- [ ] Booking multi-item dapat dibuat.
- [ ] Ketersediaan dihitung untuk semua tanggal dalam rentang.
- [ ] Booking ditolak jika stok kurang pada satu tanggal/item.
- [ ] Diskon 10% aktif mulai 3 hari.
- [ ] Deposit 20% dibulatkan ke atas ke kelipatan Rp1.000.
- [ ] Pengembalian mencatat barang baik/rusak/hilang.
- [ ] Denda sesuai harga ganti snapshot.
- [ ] Stok layak sewa diperbarui secara benar.
- [ ] Laporan memisahkan pendapatan sewa dan denda.

## Teknis

- [ ] Flutter stable dan Dart 3.
- [ ] Minimal empat layar saling terhubung melalui `go_router` atau Navigator.
- [ ] Model mempunyai `fromMap`/`toMap`.
- [ ] SQLite persisten setelah aplikasi ditutup/dibuka.
- [ ] Riverpod dipakai untuk state management.
- [ ] Logic terpisah dari UI.
- [ ] Minimal lima unit test (target proyek jauh lebih banyak sesuai matrix).
- [ ] Loading, empty, dan error state.
- [ ] `flutter analyze` tanpa error.
- [ ] Integration tests menggunakan SQLite nyata.

## Pengumpulan

- [ ] Repository GitHub dapat diakses dosen.
- [ ] README berisi nama, NIM, judul, cara menjalankan.
- [ ] Minimal empat screenshot aktual.
- [ ] APK release berhasil dibuat.
- [ ] APK release diinstal dan diuji pada HP Android.
- [ ] Video demo singkat jika diperlukan dosen.

---

# BAGIAN N — CHECKLIST KOORDINASI TIM

## Sebelum coding

- [ ] Pandu membuat repository dan menetapkan branch `main`.
- [ ] Pandu menggabungkan fondasi dan `DATABASE_CONTRACT.md`.
- [ ] Diktu dan Dekrisna membaca `AGENTS.md` serta PRD.
- [ ] Setiap anggota berada pada branch sendiri.
- [ ] Setiap anggota mengetahui file yang boleh dan tidak boleh disentuh.

## Setelah setiap anggota selesai

- [ ] Agent melaporkan file yang berubah.
- [ ] Anggota memeriksa `git diff`.
- [ ] Format, analyze, test berhasil.
- [ ] Branch di-push.
- [ ] Pull Request dibuat.
- [ ] Pandu mereview dan mengintegrasikan.
- [ ] Seluruh regression tests dijalankan setelah merge.

## Kontak/identitas kelompok untuk README

| Anggota | Nama pada tugas |
|---|---|
| 1 | Pandu |
| 2 | Diktu |
| 3 | Dekrisna |

Tambahkan NIM masing-masing secara manual setelah dikonfirmasi. Jangan meminta AI mengarang NIM.

---

# CATATAN KEPUTUSAN YANG HARUS DIKONFIRMASI KE DOSEN/JIKA BERBEDA

PRD ini menetapkan keputusan implementasi berikut agar tim tidak membuat asumsi yang berbeda:

1. Tanggal mulai dan tanggal akhir dihitung inklusif sebagai hari sewa.
2. Diskon 10% berlaku pada subtotal sewa barang sebelum deposit.
3. Deposit dihitung dari total setelah diskon dan merupakan bagian dari total sewa.
4. Booking yang diterima langsung menahan stok pada rentang tanggalnya, meskipun barang belum diambil.
5. Booking `ongoing` tetap menahan stok sampai tanggal pengembalian aktual.
6. Barang rusak/hilang dikeluarkan dari stok layak sewa dan dikenakan harga ganti snapshot.
7. Pendapatan sewa dicatat setelah booking berstatus returned; denda dicatat terpisah.
8. Tidak ada biaya antar, pajak, atau payment gateway pada MVP karena tidak tercantum dalam soal.

Jika dosen mempunyai definisi berbeda, ubah bagian ini terlebih dahulu, setujui bersama tiga anggota, lalu sesuaikan seluruh prompt dan test. Jangan membiarkan tiap anggota memilih interpretasi sendiri.

---

**Akhir dokumen — PRD & Team Execution Guide EventRent v1.0**
