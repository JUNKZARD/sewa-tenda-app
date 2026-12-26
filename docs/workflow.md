# EventRent — Prompt Pack OpenCode untuk Diktu & Dekrisna

**Project:** EventRent — Aplikasi Penyewaan Tenda dan Kursi Acara  
**Tech stack:** Flutter stable, Dart 3, Riverpod, go_router, SQLite/sqflite, fl_chart, flutter_test  
**Model coding agent:** DeepSeek Flash V4 Free melalui OpenCode  
**Pemilik fondasi/integrator:** Pandu  
**Anggota:** Diktu dan Dekrisna

Dokumen ini adalah paket prompt kerja khusus untuk Diktu dan Dekrisna. Gunakan bersama dokumen utama `docs/PRD_Team_Guide_EventRent.md`, `AGENTS.md`, dan kontrak database yang dibuat Pandu.

---

# 0. Aturan sebelum mulai

## Prasyarat wajib

Diktu dan Dekrisna **jangan mulai implementasi fitur** sebelum semua kondisi berikut terpenuhi:

1. Pandu sudah menggabungkan fondasi project ke branch `main` melalui Pull Request.
2. Repository `main` sudah memiliki `pubspec.yaml`, `AGENTS.md`, `docs/PRD_Team_Guide_EventRent.md`, dan `docs/DATABASE_CONTRACT.md`.
3. Database, shared models, status enum, serta API akses database sudah dibuat dan diuji oleh Pandu.
4. Setiap anggota bekerja di **clone/folder lokal masing-masing**, bukan memakai folder kerja Pandu secara bersamaan.
5. Setiap anggota berada pada branch miliknya sendiri.

Jika satu prasyarat belum terpenuhi, gunakan prompt inspeksi saja. Jangan membuat schema, model, atau project alternatif untuk mengejar progres.

## Pembagian kepemilikan file

| Area | Pemilik | Batasan |
|---|---|---|
| `lib/core/database/**` | Pandu | Anggota lain tidak boleh mengubah |
| `lib/shared/models/**` | Pandu | Gunakan model bersama yang tersedia |
| `lib/core/router/**` | Pandu | Anggota menyiapkan route proposal, Pandu integrasikan |
| `lib/core/theme/**` | Pandu | Gunakan theme bersama |
| `lib/features/inventory/**` | Pandu | Jangan diubah anggota lain |
| `lib/features/customers/**` | Pandu | Jangan diubah anggota lain |
| `lib/features/bookings/**` | Diktu | Milik Diktu |
| `lib/features/returns/**` | Dekrisna | Milik Dekrisna |
| `lib/features/reports/**` | Dekrisna | Milik Dekrisna |
| `test/features/bookings/**` | Diktu | Milik Diktu |
| `test/features/returns/**` | Dekrisna | Milik Dekrisna |
| `test/features/reports/**` | Dekrisna | Milik Dekrisna |
| `pubspec.yaml`, `pubspec.lock`, `main.dart`, app shell | Pandu | Perubahan harus diajukan ke Pandu |

**Dilarang:** membuat database kedua, model `Booking`/`ReturnRecord` duplikat, provider atau router kedua, mengganti schema sendiri, mengedit file anggota lain, menghapus test, melakukan `git push --force`, `git reset --hard`, atau commit/push tanpa pemeriksaan manusia.

Semua uang disimpan sebagai integer rupiah. Tanggal booking adalah date-only `YYYY-MM-DD`. Rentang tanggal sewa inklusif: tanggal mulai dan tanggal akhir sama-sama dihitung sebagai hari sewa.

---

# 1. Setup Git untuk setiap anggota

Gunakan URL repository yang diberikan Pandu.

## Diktu

```bash
git clone <SSH_REPOSITORY_URL> EventRent-Diktu
cd EventRent-Diktu
git switch main
git pull --ff-only origin main
git switch -c feat/diktu-booking
opencode
```

## Dekrisna

```bash
git clone <SSH_REPOSITORY_URL> EventRent-Dekrisna
cd EventRent-Dekrisna
git switch main
git pull --ff-only origin main
git switch -c feat/dekrisna-returns-reports
opencode
```

Ganti `<SSH_REPOSITORY_URL>` dengan URL SSH repository kelompok. Jangan bekerja pada folder clone anggota lain.

---

# 2. Prompt umum — jalankan di awal setiap session OpenCode

Salin prompt ini terlebih dahulu sebelum prompt fase khusus.

```text
Kamu bekerja pada project kelompok EventRent, aplikasi penyewaan perlengkapan acara.

Saya adalah [DIKTU/DEKRISNA], pemilik modul [NAMA MODUL].
Baca AGENTS.md, docs/PRD_Team_Guide_EventRent.md, docs/DATABASE_CONTRACT.md, dan kontrak modul yang relevan sebelum melakukan pekerjaan.

ATURAN KERAS:
- Ini project Flutter existing. Jangan membuat project baru dan jangan menjalankan flutter create.
- Jangan membuat database, schema, shared model, service, provider, atau router duplikat.
- Jangan mengubah file di luar ownership saya.
- Jangan menambahkan dependency atau mengubah pubspec.yaml/pubspec.lock tanpa persetujuan Pandu.
- Jangan mengubah database schema atau lib/shared/models. Jika butuh perubahan, tulis proposal perubahan untuk Pandu dan berhenti.
- Jangan menghapus test yang sudah tersedia.
- Jangan commit, push, merge, atau menjalankan perintah Git destruktif tanpa persetujuan manusia.
- Jangan menimpa uncommitted changes.

SEBELUM CODING:
1. Pastikan terminal berada di root project yang memiliki pubspec.yaml.
2. Periksa git status dan branch aktif.
3. Periksa struktur folder aktual.
4. Baca AGENTS.md dan PRD.
5. Baca docs/DATABASE_CONTRACT.md dan kontrak modul saya.
6. Periksa model, enum, database accessor, provider, dan service yang sudah tersedia.
7. Identifikasi API existing yang harus digunakan kembali.
8. Laporkan file yang akan dibuat/diubah dan potensi konflik.
9. Jangan mengubah file sebelum prompt fase khusus menginstruksikannya.

KONVENSI:
- Semua uang adalah integer rupiah, tidak menggunakan double untuk perhitungan.
- Tanggal booking menggunakan date-only YYYY-MM-DD.
- Tanggal mulai dan tanggal akhir sewa inklusif.
- Gunakan SQLite transaction untuk beberapa perubahan data yang harus atomik.
- Gunakan Riverpod dan go_router yang sudah ada.
- Query database hanya di service/repository, bukan di widget.
- Sediakan loading, empty, error state dan validasi form.
- Test harus menggunakan fixed date/time atau dependency clock agar deterministik.
- Jangan mengklaim test berhasil sebelum benar-benar menjalankan perintahnya.

Untuk session ini, patuhi hanya scope modul yang diberikan Pandu. Jika instruksi bertentangan dengan code aktual atau kontrak, berhenti dan laporkan, jangan menebak.
```

---

# 3. DIKTU — Booking & Availability Engineer

## Tanggung jawab Diktu

- Membuat booking dan item booking.
- Memilih pelanggan, tanggal mulai/akhir, barang, dan kuantitas.
- Memeriksa ketersediaan stok pada **setiap tanggal** dalam rentang inklusif.
- Menghitung durasi, subtotal, diskon, total sewa, dan deposit.
- Menyimpan snapshot nama barang, harga sewa, dan harga ganti saat booking.
- Mengelola status booking yang sesuai dengan kontrak bersama.
- Membuat UI daftar, form, dan detail booking.
- Membuat unit, integration, dan widget test.

## Ownership Diktu

Hanya boleh mengubah:

```text
lib/features/bookings/**
test/features/bookings/**
docs/MODULE_CONTRACT_BOOKING.md
```

Dilarang mengubah:

```text
lib/core/database/**
lib/shared/models/**
lib/core/router/**
lib/core/theme/**
lib/features/inventory/**
lib/features/customers/**
lib/features/returns/**
lib/features/reports/**
pubspec.yaml
pubspec.lock
lib/main.dart
lib/app.dart
```

Jika memerlukan perubahan di luar scope, tulis `Pandu Change Request` yang berisi alasan, file/kolom yang diperlukan, dampak kompatibilitas, dan test yang perlu ditambahkan. Jangan mengubahnya sendiri.

## D1 — Inspeksi kontrak booking (read-only)

Gunakan setelah Pandu merge fondasi ke `main` dan branch `feat/diktu-booking` dibuat.

```text
# EVENTRENT — DIKTU D1: BOOKING CONTRACT INSPECTION

Baca AGENTS.md, docs/PRD_Team_Guide_EventRent.md, docs/DATABASE_CONTRACT.md, serta prompt umum EventRent.

JANGAN CODING DAN JANGAN MENGUBAH FILE.

Periksa secara read-only:
1. Booking dan BookingItem shared models.
2. BookingStatus enum dan status transition yang ditetapkan.
3. RentalItem dan Customer models.
4. AppDatabase API dan cara mendapatkan database instance/transaction.
5. Tabel bookings dan booking_items beserta index, constraint, dan foreign key.
6. Database provider Riverpod.
7. Inventory/Customer service API untuk membaca barang dan pelanggan.
8. Theme, reusable widgets, dan cara screen didaftarkan ke navigasi oleh Pandu.
9. docs/DATABASE_CONTRACT.md dan docs/MODULE_CONTRACT_BOOKING.md.

Batas pekerjaan Diktu hanya:
- lib/features/bookings/**
- test/features/bookings/**
- docs/MODULE_CONTRACT_BOOKING.md

Jangan membuat Booking model, BookingStatus enum, database, router, atau provider duplikat.

Buat laporan:
A. File/API existing yang akan digunakan.
B. API service yang akan dibuat.
C. Provider yang akan dibuat.
D. Screen/widget yang akan dibuat.
E. Cara melakukan transaction menggunakan AppDatabase existing.
F. Cara memeriksa availability pada setiap tanggal inklusif.
G. Daftar unit/integration/widget test.
H. Route yang perlu ditambahkan Pandu ke router.
I. Risiko atau kolom yang belum tersedia.

Jika ada kebutuhan perubahan shared model/schema, jangan mengubahnya. Buat Pandu Change Request.
Akhiri dengan menunggu persetujuan Pandu sebelum implementasi.
```

## D2 — Implementasi Booking & Availability

Jalankan hanya setelah hasil D1 direview Pandu dan semua kontrak disepakati.

```text
# EVENTRENT — DIKTU D2: IMPLEMENT BOOKING & DATE-BASED AVAILABILITY

Implementasikan modul Booking sesuai PRD dan kontrak yang sudah disetujui Pandu.
Baca ulang AGENTS.md, docs/PRD_Team_Guide_EventRent.md, docs/DATABASE_CONTRACT.md, dan docs/MODULE_CONTRACT_BOOKING.md.

OWNERSHIP MUTLAK:
Hanya edit:
- lib/features/bookings/**
- test/features/bookings/**
- docs/MODULE_CONTRACT_BOOKING.md

Jangan edit database schema, shared models, router, theme, inventory, customers, returns, reports, pubspec, main.dart, atau app shell. Jika ada kebutuhan, berhenti dan buat Pandu Change Request.

A. PURE BUSINESS LOGIC
Buat fungsi Dart biasa, terpisah dari widget dan mudah diuji:
- normalizeDate(date)
- calculateRentalDays(startDate, endDate), inklusif
- calculateLineSubtotal(quantity, dailyPrice, rentalDays)
- calculateSubtotal(items)
- calculateDiscount(subtotal, rentalDays)
- calculateRentalTotal(subtotal, discount)
- calculateDeposit(rentalTotal), dibulatkan ke atas ke kelipatan Rp1.000
- calculateAvailableStock(itemId, date)
- validateAvailability(itemQuantities, startDate, endDate)

Semua harga integer rupiah.

B. HARGA DAN DEPOSIT
Rumus:
- rentalDays = (endDate - startDate).inDays + 1
- subtotal per baris = quantity × dailyRentPriceSnapshot × rentalDays
- subtotal = jumlah seluruh subtotal baris
- jika rentalDays >= 3, discount = ceil? TIDAK: gunakan tepat 10% dengan aritmetika integer yang deterministik. Untuk subtotal rupiah, diskon 10% = (subtotal * 10) / 100 dengan kebijakan pembulatan integer yang didokumentasikan; karena subtotal integer dan 10% dapat menghasilkan pecahan rupiah, gunakan pembulatan ke bawah kecuali PRD/keputusan Pandu menetapkan lain.
- total sewa = subtotal - discount
- deposit = ceil(total sewa / 1000) × 1000 × 20%? Periksa rumus kontrak. Deposit adalah 20% dari total, kemudian dibulatkan ke atas ke kelipatan Rp1.000: ceil((total × 20%) / 1000) × 1000. Gunakan integer arithmetic, hindari double.

Acceptance:
1. 100 kursi × Rp5.000/hari × 2 hari = Rp1.000.000; diskon Rp0; deposit Rp200.000.
2. 100 kursi × Rp5.000/hari × 3 hari = subtotal Rp1.500.000; diskon Rp150.000; total Rp1.350.000; deposit Rp270.000.
3. Total sewa Rp1.001.000 → 20% = Rp200.200 → deposit Rp201.000.

C. AVAILABILITY — TANGGAL INKLUSIF
Untuk setiap item dan setiap tanggal D dari startDate sampai endDate, hitung:
available(D) = rental_items.total_stock - reserved_quantity(D)

Booking yang menahan stok:
- booked: menahan start_date sampai end_date secara inklusif.
- ongoing: menahan stok dari start_date dan tetap menahan setelah end_date rencana sampai tanggal pengembalian aktual tercatat.
- returned: hanya tercatat sebagai histori; jangan menahan stok untuk tanggal setelah actual_return_date. Untuk audit historis, interval pemakaian adalah start_date sampai actual_return_date.
- cancelled dan rejected: tidak menahan stok.

Perhitungan overlap harus memperhitungkan tanggal yang sama. Jangan hanya memeriksa tanggal mulai.
Jangan mengurangi rental_items.total_stock ketika booking dibuat. Booking accepted menahan stok melalui perhitungan reservasi berdasarkan status dan tanggal.

D. BOOKING SERVICE
Buat service dalam folder bookings yang menggunakan AppDatabase dan shared models existing.
- createBooking memvalidasi customer aktif, item aktif, startDate <= endDate, startDate tidak di masa lalu untuk booking baru, minimal satu item, quantity > 0.
- Cegah item ID duplikat dalam satu booking atau gabungkan kuantitas sebelum hitung.
- Ambil snapshot nama barang, daily rent price, dan replacement price saat booking.
- Cek seluruh tanggal untuk seluruh item.
- Jika satu item tidak cukup pada satu tanggal, seluruh booking rejected; jangan membuat reservasi parsial.
- Simpan rejected booking/rejection reason sesuai schema yang disepakati di DATABASE_CONTRACT.
- Availability check dan insert booking + booking_items harus dilakukan di satu SQLite transaction agar dua booking yang bersamaan tidak menyebabkan overbooking.
- Jangan mengurangi total_stock saat booking dibuat.
- Status accepted = booked.
- markAsOngoing hanya dari booked dan sesuai aturan tanggal/status di kontrak.
- cancelBooking hanya dari status yang diizinkan (umumnya booked sebelum mulai); status cancelled melepaskan reservasi.
- Tolak transisi status ilegal dan pemrosesan ganda.

E. UI
Buat di folder ownership Diktu:
- BookingListScreen.
- BookingFormScreen.
- BookingDetailScreen.
- Reusable booking item/availability widgets jika diperlukan.

Form:
- Pilih pelanggan dari customer provider existing.
- Pilih tanggal mulai dan akhir.
- Tambahkan beberapa jenis barang dan quantity.
- Tampilkan lama sewa, subtotal, diskon, total, dan deposit secara live.
- Tampilkan ketersediaan per tanggal atau pesan jelas tanggal/item yang tidak cukup.
- Tampilkan rejection reason dan status booking.
- Form validation, loading, empty, error state.
- Gunakan Riverpod dan theme existing.
- Jangan edit root router. Berikan route name/path dan instruksi integrasi kepada Pandu.
- Jangan gunakan dummy data sebagai sumber utama.

F. TEST
Unit:
- Rental days inklusif.
- Tanggal mulai setelah tanggal akhir ditolak.
- 2 hari tanpa diskon.
- 3 hari diskon 10%.
- Deposit rounding ke Rp1.000.
- Price snapshot tetap setelah harga inventory diubah.
- Date normalization tidak terpengaruh jam.

Integration dengan SQLite sungguhan:
- Booking accepted ketika semua tanggal cukup.
- Booking rejected jika tanggal pertama kurang.
- Booking rejected jika tanggal tengah kurang.
- Booking rejected jika tanggal terakhir kurang.
- Kasus PRD: stok 300; booking 250 kursi tanggal 10–11; permintaan 100 tanggal 11–12 harus ditolak karena tanggal 11 hanya tersedia 50.
- Multi-item: satu item kurang → seluruh booking ditolak, tidak ada reservasi parsial.
- Cancelled melepaskan reservasi.
- Ongoing tetap menahan stok setelah planned end sampai actual return.
- Duplicate item handling.
- Transaction rollback jika insert item gagal.
- Persistence close/reopen.

Widget:
- Form validasi.
- Pilihan customer dan item.
- Harga/deposit diperbarui saat input berubah.
- Availability error ditampilkan.
- Empty/error/loading list.

Gunakan fixed DateTime/clock injection agar test deterministik.
Jangan menghapus test existing.
Jalankan:
- dart format lib test
- flutter analyze
- flutter test

Laporkan file yang dibuat/diubah, hasil test aktual, route yang perlu Pandu integrasikan, dan risiko yang tersisa. Jangan commit/push otomatis.
```

## D3 — Handover Diktu ke Pandu

Setelah D2 selesai, Diktu wajib memberikan handover berikut kepada Pandu:

```text
# EVENTRENT — DIKTU D3: HANDOVER TO PANDU

Jangan mengubah file.
Buat laporan handover yang berisi:
1. Daftar file yang dibuat/diubah.
2. Public API service (nama class, constructor, method, parameter, return type, exception).
3. Provider Riverpod yang tersedia dan cara membaca/memanggilnya.
4. Route yang perlu Pandu daftarkan pada root router.
5. Shared model/database API yang digunakan.
6. Hasil unit, integration, widget test beserta command aktual.
7. Git diff --check dan git status.
8. Known limitations dan keputusan teknis.
9. Langkah manual test booking.

Pastikan semua perubahan berada pada scope Diktu. Jangan commit atau push. Tunggu review Pandu.
```

---

# 4. DEKRISNA — Returns, Damage Penalties & Reports Engineer

## Tanggung jawab Dekrisna

- Membuat daftar booking yang sedang berjalan dan dapat dikembalikan.
- Mencatat kuantitas baik, rusak, dan hilang per item.
- Menghitung denda memakai snapshot harga ganti pada saat booking.
- Mengurangi stok layak sewa hanya untuk barang rusak/hilang.
- Mencatat stock movements.
- Mencegah pengembalian ganda.
- Membuat laporan pendapatan sewa dan denda.
- Membuat filter periode dan grafik.
- Membuat unit, integration, dan widget tests.

## Ownership Dekrisna

Hanya boleh mengubah:

```text
lib/features/returns/**
lib/features/reports/**
test/features/returns/**
test/features/reports/**
docs/MODULE_CONTRACT_RETURNS_REPORTS.md
```

Dilarang mengubah:

```text
lib/core/database/**
lib/shared/models/**
lib/core/router/**
lib/core/theme/**
lib/features/inventory/**
lib/features/customers/**
lib/features/bookings/**
pubspec.yaml
pubspec.lock
lib/main.dart
lib/app.dart
```

Dekrisna sebaiknya menjalankan K1 setelah fondasi Pandu merge. Jalankan K2 setelah model/status/API booking dari Diktu tersedia dan disetujui Pandu. Jalankan K3 setelah K2 selesai dan kontrak data pengembalian stabil. Jika kontrak belum tersedia, jangan membuat model pengganti.

## K1 — Inspeksi kontrak return & report (read-only)

```text
# EVENTRENT — DEKRISNA K1: RETURNS & REPORTS CONTRACT INSPECTION

Kamu bertanggung jawab atas modul Pengembalian, Denda, dan Laporan Pendapatan.
Baca AGENTS.md, docs/PRD_Team_Guide_EventRent.md, docs/DATABASE_CONTRACT.md, serta docs/MODULE_CONTRACT_BOOKING.md jika tersedia.

JANGAN CODING DAN JANGAN MENGUBAH FILE.

Periksa secara read-only:
1. Booking dan BookingItem shared models.
2. BookingStatus enum dan status `ongoing`/`returned`.
3. RentalItem dan StockMovement models.
4. ReturnRecord dan ReturnItem shared models, jika disediakan oleh Pandu.
5. Tabel bookings, booking_items, return_records, return_items, stock_movements.
6. AppDatabase API dan transaction accessor.
7. Cara query booking beserta booking items dan snapshot replacement price.
8. Database provider Riverpod.
9. Theme dan reusable widgets yang sudah ada.
10. Kontrak return/report.

Scope Dekrisna hanya:
- lib/features/returns/**
- lib/features/reports/**
- test/features/returns/**
- test/features/reports/**
- docs/MODULE_CONTRACT_RETURNS_REPORTS.md

Jangan mengubah database, shared models, router, theme, inventory, customers, bookings, pubspec, atau root app.
Jangan membuat ReturnRecord/ReturnItem/Booking model duplikat.

Buat proposal:
A. API ReturnService.
B. API ReportService.
C. Riverpod providers.
D. Screen dan widget.
E. Transaction flow untuk return.
F. Query pendapatan.
G. Unit/integration/widget test.
H. Route yang perlu Pandu integrasikan.
I. Kolom/constraint/enum yang belum tersedia.
J. Ketergantungan pada hasil Diktu.

Aturan yang wajib dipastikan:
- Denda = (rusak + hilang) × replacement price snapshot booking.
- Barang baik tidak menambah total_stock karena stok tidak pernah dikurangi saat booking.
- Barang rusak/hilang mengurangi total_stock.
- Return hanya sekali per booking.
- Deposit bukan pendapatan tambahan.
- Pendapatan sewa diakui saat booking returned, sesuai PRD.

Jika ada kebutuhan perubahan shared schema/model, buat Pandu Change Request. Jangan mengubahnya sendiri.
Akhiri dengan menunggu persetujuan Pandu.
```

## K2 — Implementasi Pengembalian & Denda

Jalankan setelah Pandu menyetujui proposal K1 dan booking API/status dari Diktu telah tersedia pada `main` atau sudah disepakati sebagai kontrak stabil.

```text
# EVENTRENT — DEKRISNA K2: RETURN PROCESS & DAMAGE PENALTIES

Implementasikan pengembalian dan denda sesuai PRD serta kontrak yang disetujui Pandu.
Baca ulang AGENTS.md, docs/PRD_Team_Guide_EventRent.md, docs/DATABASE_CONTRACT.md, dan docs/MODULE_CONTRACT_RETURNS_REPORTS.md.

OWNERSHIP:
Hanya edit:
- lib/features/returns/**
- test/features/returns/**
- docs/MODULE_CONTRACT_RETURNS_REPORTS.md

Jangan edit database schema, shared models, router, theme, inventory, customers, bookings, reports, pubspec, main.dart, atau app shell. Jika perlu, buat Pandu Change Request dan berhenti.

A. RETURN ELIGIBILITY
- Daftar hanya booking status ongoing dan belum mempunyai final return record.
- Booking booked belum dapat dikembalikan melalui alur normal.
- Booking cancelled/rejected/returned tidak dapat di-return ulang.
- actual_return_date tidak boleh sebelum start_date.

B. RETURN INPUT PER ITEM
Admin memasukkan:
- good_quantity
- damaged_quantity
- lost_quantity

Validasi per booking item:
- Semua quantity integer dan >= 0.
- good_quantity + damaged_quantity + lost_quantity harus sama persis dengan quantity booking item.
- Tidak boleh ada booking item yang hilang dari form return.
- Setiap booking item hanya diproses satu kali.

C. SNAPSHOT DAN DENDA
- Gunakan replacement_price_snapshot dari booking_item, bukan harga inventaris saat ini.
- penalty per item = (damaged_quantity + lost_quantity) × replacement_price_snapshot.
- total damage_penalty = jumlah penalty seluruh booking items.
- Gunakan integer rupiah.

D. ATOMIC TRANSACTION
Dalam satu SQLite transaction:
1. Re-check booking masih ongoing.
2. Re-check belum ada return record untuk booking tersebut.
3. Validasi semua detail kuantitas.
4. Insert return_records.
5. Insert return_items.
6. Kurangi rental_items.total_stock sebesar damaged_quantity + lost_quantity.
7. Insert stock_movements dengan quantity_delta negatif hanya untuk rusak/hilang.
8. Update booking ke returned dan simpan actual_return_date.
Semua berhasil atau semua rollback.

PENTING:
- Barang baik tidak menambah total_stock. Booking tidak pernah mengurangi total_stock saat dibuat.
- Barang rusak/hilang mengurangi jumlah barang layak sewa.
- Jangan menghitung denda menggunakan replacement price terkini dari inventory.
- Jangan mengizinkan return kedua.
- Cegah partial write pada kegagalan di tengah transaction.
- Jika pengurangan stok karena rusak/hilang menyebabkan future booking melebihi stok layak, hitung dan tampilkan availability conflict warning untuk Pandu/admin. Jangan membatalkan booking lain secara diam-diam.

E. UI
Buat:
- ReturnListScreen.
- ReturnFormScreen atau ReturnDetailScreen.
- Ringkasan jumlah baik/rusak/hilang.
- Rincian denda per item dan total denda.
- Dialog konfirmasi sebelum final return.
- Loading, empty, error state.
- Validasi inline yang jelas.

Gunakan Riverpod, theme, shared models, dan database provider existing.
Jangan edit root router. Berikan route path/name dan integrasi yang harus Pandu lakukan.
Jangan gunakan dummy data sebagai sumber utama.

F. TEST
Unit:
- Denda 2 rusak + 1 hilang dengan replacement snapshot Rp35.000 = Rp105.000.
- Semua barang baik → denda 0.
- Quantity tidak cocok ditolak.
- Quantity negatif ditolak.
- Snapshot tidak berubah walaupun harga pengganti inventory berubah.

Integration SQLite nyata:
- Return semua baik → total_stock tidak berubah.
- Return 2 rusak + 1 hilang → total_stock berkurang 3.
- Stock movement hanya mencatat rusak/hilang.
- Booking status returned setelah return berhasil.
- Return kedua ditolak tanpa perubahan DB.
- Booking booked/cancelled/rejected tidak eligible.
- Transaction rollback jika insert detail atau update stok gagal.
- Persistence setelah database close/reopen.
- Foreign key dan unique constraint berjalan.

Widget:
- Daftar eligible booking.
- Form validasi per item.
- Preview denda.
- Confirmation.
- Empty/error/loading state.

Jalankan dart format lib test, flutter analyze, flutter test.
Jangan menghapus test existing. Jangan commit/push otomatis.
Berikan laporan file, hasil test aktual, route integration notes, dan risiko tersisa.
```

## K3 — Implementasi Laporan Pendapatan

Jalankan setelah return flow K2 sudah stabil dan test-nya lulus. Jika K2 belum selesai, jangan memakai data dummy untuk membuat laporan final.

```text
# EVENTRENT — DEKRISNA K3: REVENUE REPORTS

Lanjutkan project existing. Baca AGENTS.md, PRD, DATABASE_CONTRACT.md, dan MODULE_CONTRACT_RETURNS_REPORTS.md.

OWNERSHIP:
Hanya edit:
- lib/features/reports/**
- test/features/reports/**

Jangan edit core database, shared models, router, theme, inventory, customers, bookings, returns, pubspec, atau root app. Jika perubahan diperlukan, minta persetujuan Pandu.

REPORT DEFINITIONS SESUAI PRD:
- Pendapatan sewa hanya dihitung untuk booking status returned.
- Rental revenue = SUM(bookings.rental_total) untuk booking returned yang actual_return_date masuk periode.
- Penalty revenue = SUM(return_records.damage_penalty_total) untuk return record dalam periode yang sama.
- Total revenue = rental revenue + penalty revenue.
- Deposit adalah bagian dari nilai sewa dan BUKAN revenue tambahan. Jangan menambahkan deposit ke rental revenue.
- booked, ongoing, cancelled, rejected tidak dihitung sebagai pendapatan selesai.
- Filter tanggal menggunakan actual_return_date.
- Range tanggal awal dan akhir inklusif.
- Semua agregasi menggunakan integer rupiah.

IMPLEMENTASI:
1. ReportService dengan query agregasi SQLite.
2. Summary cards:
   - Rental revenue.
   - Penalty revenue.
   - Total revenue.
   - Returned booking count.
3. Barang paling banyak disewa berdasarkan quantity pada booking returned.
4. Filter harian, bulanan, dan custom date range.
5. Grafik fl_chart berasal dari hasil query database, bukan hardcoded/dummy.
6. Loading, empty, error state.
7. Format Rupiah dan tanggal Indonesia.
8. Query laporan harus read-only.

PERHATIAN QUERY:
Pastikan JOIN booking, booking_items, return_records tidak menggandakan nilai rental_total atau damage_penalty_total akibat relasi one-to-many. Gunakan subquery/aggregate terpisah bila perlu. Buat test yang membuktikan tidak ada double counting.

TEST:
- Returned masuk laporan.
- booked/ongoing/cancelled/rejected tidak masuk.
- Rental revenue dan penalty revenue terpisah.
- Deposit tidak double count.
- Filter range awal/akhir inklusif.
- Hari/periode kosong menunjukkan empty state.
- Barang terlaris berdasarkan total quantity yang benar.
- Beberapa return items tidak menggandakan total booking revenue.
- Query tidak mengubah database.
- Integration test memakai SQLite sungguhan.

Jangan membuat data laporan hardcoded.
Jalankan dart format lib test, flutter analyze, flutter test.
Jangan menghapus test existing. Jangan commit/push otomatis.
Laporkan file, query strategy, hasil test aktual, dan risiko tersisa.
```

## K4 — Handover Dekrisna ke Pandu

```text
# EVENTRENT — DEKRISNA K4: HANDOVER TO PANDU

Jangan mengubah file.
Buat laporan handover:
1. Daftar file dibuat/diubah.
2. Public API ReturnService dan ReportService (class, constructor, method, parameter, return type, exception).
3. Provider Riverpod dan cara pemakaian.
4. Route yang harus Pandu daftarkan.
5. Database/shared models API yang digunakan.
6. Transaksi return dan aturan denda yang diterapkan.
7. Definisi laporan dan cara mencegah double count.
8. Hasil unit/integration/widget test beserta command aktual.
9. git status dan git diff --check.
10. Known limitations dan langkah manual testing.

Pastikan tidak ada perubahan di luar ownership Dekrisna. Jangan commit/push otomatis. Tunggu review Pandu.
```

---

# 5. Urutan kerja yang aman

| Urutan | Anggota | Prompt | Prasyarat |
|---|---|---|---|
| 1 | Pandu | P1 foundation/database | Repository kosong atau bootstrap |
| 2 | Pandu | P2 inventory/customers | P1 selesai |
| 3 | Pandu | Review + merge foundation | Test dan kontrak stabil |
| 4 | Diktu | D1 inspection, lalu D2 booking | Foundation sudah di `main` |
| 5 | Dekrisna | K1 inspection | Foundation sudah di `main` |
| 6 | Diktu | Handover D3 + PR | Booking selesai dan test lulus |
| 7 | Pandu | Review/merge Diktu | Diktu PR disetujui |
| 8 | Dekrisna | K2 returns | Booking API/status tersedia |
| 9 | Dekrisna | K3 reports | Return flow stabil |
| 10 | Dekrisna | Handover K4 + PR | Return/report test lulus |
| 11 | Pandu | Final integration/review | PR Dekrisna disetujui |

Dekrisna boleh melakukan K1 (inspeksi read-only) paralel dengan Diktu. Untuk implementasi K2/K3, tunggu kontrak booking dan return stabil agar tidak membuat asumsi sendiri.

---

# 6. Pull Request dan push

Setiap anggota hanya stage file miliknya.

Diktu:

```bash
git status
dart format lib test
flutter analyze
flutter test
git diff --check

git add lib/features/bookings test/features/bookings docs/MODULE_CONTRACT_BOOKING.md
git diff --cached --check
git diff --cached --stat
git commit -m "feat: add date-based rental booking"
git push -u origin feat/diktu-booking
```

Dekrisna setelah K2 dan K3 selesai:

```bash
git status
dart format lib test
flutter analyze
flutter test
git diff --check

git add lib/features/returns lib/features/reports test/features/returns test/features/reports docs/MODULE_CONTRACT_RETURNS_REPORTS.md
git diff --cached --check
git diff --cached --stat
git commit -m "feat: add returns penalties and revenue reports"
git push -u origin feat/dekrisna-returns-reports
```

Buat Pull Request ke `main`. Jangan merge tanpa review Pandu. Jangan gunakan `git push --force`.

---

# 7. Acceptance criteria sebelum merge

## Diktu

- 100 kursi × Rp5.000/hari × 2 hari = Rp1.000.000; deposit Rp200.000.
- 100 kursi × Rp5.000/hari × 3 hari = Rp1.350.000; deposit Rp270.000.
- Total Rp1.001.000 → deposit Rp201.000.
- Rentang tanggal inklusif.
- Stok 300; 250 disewa tanggal 10–11; permintaan 100 tanggal 11–12 ditolak.
- Setiap tanggal dan setiap item diperiksa.
- Booking tidak mengurangi `total_stock`; status booking menahan stok dalam availability calculation.
- Check availability dan insert booking atomik.
- Cancellation/status transition tidak menyebabkan reservasi ganda.

## Dekrisna

- 2 rusak + 1 hilang dengan harga ganti snapshot Rp35.000 menghasilkan denda Rp105.000.
- Barang baik tidak mengubah `total_stock`.
- Barang rusak/hilang mengurangi `total_stock` dan mencatat stock movement.
- Jumlah baik + rusak + hilang sama dengan jumlah booking.
- Return hanya satu kali.
- Return dan update stok/status atomik.
- Laporan hanya menghitung booking returned.
- Deposit tidak dihitung dua kali.
- Join/aggregation tidak menggandakan pendapatan.
- Filter tanggal inklusif.

## Semua anggota

- Tidak ada file anggota lain yang diubah tanpa persetujuan.
- Tidak ada database/model/service/router duplikat.
- Unit, integration, dan widget test relevan lulus.
- `flutter analyze` tidak menghasilkan error.
- Handover API jelas sehingga Pandu dapat mengintegrasikan route dan app shell.