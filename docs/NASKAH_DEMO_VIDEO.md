# Naskah Demo Video — Sewa Tenda App (UAS)

Dokumen ini berisi pembagian peran, persiapan, langkah demo, dan naskah suara untuk merekam video presentasi aplikasi **Sewa Tenda App**.

- **Target durasi:** 14–15 menit (bisa dipadatkan menjadi ±10 menit dengan memotong bagian opsional).
- **Format:** rekaman layar HP Android + suara narator. Boleh ditambah inset kamera atau rekaman terpisah per anggota lalu digabung saat edit.
- **Pembagian anggota:**
  - **Pandu** — pembukaan, Dashboard, fondasi offline/SQLite, Inventaris, Pelanggan.
  - **Diktu** — Booking, pengecekan stok per tanggal, diskon & deposit, multi-item, batalkan & hapus booking dibatalkan.
  - **Krisna** — Pengembalian, denda & stok, Laporan, offline/persistensi, penutup.

> **Catatan tanggal:** aplikasi menolak booking yang tanggal mulainya sudah lewat. Saat merekam, gunakan **tanggal 10–11 dan 10–12 pada bulan berikutnya** (bukan bulan yang sedang berjalan jika tanggal 10 sudah lewat), dan gunakan **hari ini** untuk skenario pengembalian. Contoh di naskah memakai Januari 2027; sesuaikan dengan bulan saat merekam.

---

## 1. Pembagian fitur dan penanggung jawab

| Bagian | Waktu | Penanggung jawab | Fitur yang didemokan | Ketentuan UAS yang dibuktikan |
|---|---|---|---|---|
| 0 | 00:00–00:40 | Pandu | Pembukaan dan perkenalan aplikasi | Aplikasi offline, SQLite lokal, pembagian peran |
| 1 | 00:40–01:30 | Pandu | Dashboard dan navigasi 5 menu | Ringkasan fitur, fondasi aplikasi |
| 2 | 01:30–03:40 | Pandu | Inventaris: tambah barang, sesuaikan stok, movement, ketersediaan per tanggal | Nama, stok total, harga sewa/hari, harga ganti, riwayat stok |
| 3 | 03:40–04:30 | Pandu | Pelanggan: tambah, pencarian, riwayat | Data pelanggan untuk booking |
| 4 | 04:30–05:50 | Diktu | Booking 2 hari dengan input jumlah `100` | 100 × Rp5.000 × 2 hari = Rp1.000.000, deposit Rp200.000 |
| 5 | 05:50–07:05 | Diktu | Booking 3 hari, diskon 10%, input jumlah langsung | 100 kursi × 3 hari = Rp1.350.000, deposit Rp270.000 |
| 6 | 07:05–08:25 | Diktu | Stok bentrok per tanggal (250 disewa, minta 100 di tanggal 11) | Booking ditolak jika stok pada salah satu tanggal kurang |
| 7 | 08:25–09:30 | Diktu | Multi-item: satu barang kurang, seluruh booking ditolak | Tidak ada reservasi sebagian |
| 8 | 09:30–10:15 | Diktu | Batalkan booking lalu hapus permanen booking `Dibatalkan` | Revisi: admin dapat menghapus booking cancelled |
| 9 | 10:15–11:30 | Krisna | Mulai sewa, pengembalian, validasi jumlah, denda | `good + damaged + lost == quantity`, denda Rp105.000 |
| 10 | 11:30–12:15 | Krisna | Verifikasi stok berkurang dan riwayat pergerakan stok | Barang rusak/hilang mengurangi stok, movement negatif |
| 11 | 12:15–13:30 | Krisna | Laporan pendapatan, filter periode, grafik, barang terlaris | Hanya booking `returned`, deposit tidak double count |
| 12 | 13:30–14:15 | Krisna + semua | Offline, tutup-buka aplikasi, data tetap ada, penutup | Persistensi SQLite dan aplikasi berjalan offline |

---

## 2. Persiapan sebelum merekam

### 2.1 Perangkat dan aplikasi

1. Pasang APK terbaru:
   `release/sewa-tenda-app-v1.0.0.apk`
2. Bersihkan data lama agar angka demo sesuai naskah:
   **Setelan → Aplikasi → Sewa Tenda App → Penyimpanan → Hapus Data**.
3. Buka aplikasi sekali untuk memastikan data kosong, lalu tutup.
4. Aktifkan **mode pesawat** atau matikan WiFi/data seluler sebelum mulai merekam. Ini menjadi bukti aplikasi berjalan offline.
5. Aktifkan **Jangan Ganggu / Do Not Disturb**, matikan notifikasi, dan pastikan layar tidak terkunci.
6. Atur ukuran font sistem ke default dan kunci orientasi potret.
7. Rekam layar dengan resolusi 1080p, 30 fps, dan rekam suara (mikrofon). Pastikan suara narator jelas dan tidak ada noise berlebih.
8. Siapkan baterai cukup atau sambungkan charger.

### 2.2 Data master yang harus dibuat saat demo

| Jenis | Nama | Kategori | Stok awal | Harga sewa/hari | Harga ganti | Dibuat oleh |
|---|---|---|---:|---:|---:|---|
| Barang | `Kursi Demo` | Kursi | 300 | Rp5.000 | Rp35.000 | Pandu |
| Barang | `Tenda Demo` | Tenda | 20 | Rp50.000 | Rp750.000 | Pandu |
| Barang | `Kursi Denda Demo` | Kursi | 10 | Rp5.000 | Rp35.000 | Pandu |
| Pelanggan | `Nadia Putri` | — | — | — | — | Pandu |
| Pelanggan | `Budi Santoso` | — | — | — | — | Pandu |

Nomor telepon: Nadia `081234567890`, Budi `081298765432`. Alamat boleh diisi bebas atau dikosongkan.

### 2.3 Daftar transaksi yang akan dibuat

| Kode | Pelanggan | Barang & jumlah | Tanggal | Hasil yang diharapkan |
|---|---|---|---|---|
| B1 | Nadia Putri | Kursi Demo ×100 | 10–11 bulan berikutnya | `Booked`, total Rp1.000.000, deposit Rp200.000 |
| B2 | Nadia Putri | Kursi Demo ×100 | 10–12 bulan berikutnya | `Booked`, total Rp1.350.000, deposit Rp270.000 |
| B3 | Budi Santoso | Kursi Demo ×250 | 20–21 bulan berikutnya | `Booked`, total Rp2.500.000, deposit Rp500.000 |
| B4 | Budi Santoso | Kursi Demo ×100 | 21–22 bulan berikutnya | `Ditolak`: tanggal 21 tersedia 50, diminta 100 |
| B5 | Nadia Putri | Kursi Demo ×50 + Tenda Demo ×5 | 25–26 bulan berikutnya | `Booked`, total Rp1.000.000, deposit Rp200.000 |
| B6 | Budi Santoso | Kursi Demo ×50 + Tenda Demo ×16 | 26–27 bulan berikutnya | `Ditolak` seluruhnya: Tenda Demo tanggal 26 tersedia 15, diminta 16 |
| B7 | Nadia Putri | Kursi Demo ×1 | 27–28 bulan berikutnya | `Booked`, lalu `Dibatalkan`, lalu dihapus permanen |
| B8 | Nadia Putri | Kursi Denda Demo ×3 | hari ini–hari ini | `Booked` → `Sedang Disewa` → `Selesai` setelah pengembalian |

> Jangan membuat booking tanggal hari ini untuk `Kursi Demo` atau `Tenda Demo` agar tidak mengganggu angka laporan. Satu-satunya booking yang diproses sampai selesai adalah B8 (`Kursi Denda Demo`).

---

## 3. Susunan waktu video (rundown)

| Waktu | Segmen | Penanggung jawab |
|---|---|---|
| 00:00–00:40 | Pembukaan | Pandu |
| 00:40–01:30 | Dashboard dan fondasi aplikasi | Pandu |
| 01:30–03:40 | Inventaris | Pandu |
| 03:40–04:30 | Pelanggan | Pandu |
| 04:30–05:50 | Booking 2 hari | Diktu |
| 05:50–07:05 | Booking 3 hari + diskon + input jumlah langsung | Diktu |
| 07:05–08:25 | Stok bentrok per tanggal | Diktu |
| 08:25–09:30 | Multi-item ditolak seluruhnya | Diktu |
| 09:30–10:15 | Batalkan dan hapus booking dibatalkan | Diktu |
| 10:15–11:30 | Pengembalian dan denda | Krisna |
| 11:30–12:15 | Verifikasi stok dan riwayat movement | Krisna |
| 12:15–13:30 | Laporan pendapatan | Krisna |
| 13:30–14:15 | Offline, persistensi, dan penutup | Krisna + semua |

Jika waktu terbatas, jeda saat mengetik form boleh dipercepat saat editing, tetapi **jangan** memotong momen dialog hasil penting: nominal total, deposit, penolakan booking, denda, dan laporan.

---

## 4. Naskah lengkap per segmen

### Segmen 0 — Pembukaan (Pandu, 00:00–00:40)

**Visual:** Aplikasi baru dibuka, tampil Dashboard dengan data kosong. Tunjukkan ikon dan judul `Sewa Tenda App`. Boleh tampilkan wajah ketiga anggota atau foto profil di overlay.

**Aksi:**
1. Tampilkan layar awal aplikasi.
2. Tunjukkan mode pesawat/offline di status bar.

**Naskah:**
> "Selamat pagi, kami dari Kelompok 5 UMKM. Saya Pandu, bersama Diktu dan Krisna. Aplikasi yang kami buat adalah **Sewa Tenda App**, aplikasi administrasi penyewaan tenda dan kursi acara untuk UMKM. Aplikasi ini berjalan sepenuhnya **offline** di Android dan seluruh data disimpan di database **SQLite lokal** dalam bentuk file `eventrent.db`, sehingga data tetap tersimpan setelah aplikasi ditutup tanpa memerlukan internet.
>
> Pada video ini kami akan mendemokan lima modul utama: Inventaris, Pelanggan, Booking dengan pengecekan stok per tanggal, Pengembalian beserta denda, dan Laporan pendapatan. Pembagiannya: saya untuk fondasi, Inventaris, dan Pelanggan; Diktu untuk Booking; Krisna untuk Pengembalian dan Laporan."

---

### Segmen 1 — Dashboard dan fondasi aplikasi (Pandu, 00:40–01:30)

**Visual:** Dashboard kosong, kartu statistik, menu Akses Cepat, dan navigasi bawah.

**Aksi:**
1. Tunjukkan kartu ringkasan di Dashboard: `Jenis Barang Aktif`, `Pelanggan Aktif`, `Sedang Disewa`, dan `Pendapatan Bulan Ini`.
2. Tunjuk bagian **Akses Cepat**.
3. Tunjukkan navigasi bawah: **Dashboard, Inventaris, Booking, Pengembalian, Laporan**.
4. Tunjukkan ikon **Pelanggan** di kanan atas (AppBar).

**Naskah:**
> "Tampilan awal adalah **Dashboard**. Di sini admin bisa melihat ringkasan jumlah jenis barang aktif, total unit stok, jumlah pelanggan aktif, booking yang sedang disewa, pendapatan bulan ini, akses cepat, dan daftar booking terbaru.
>
> Navigasi bawah memiliki lima menu utama: Dashboard, Inventaris, Booking, Pengembalian, dan Laporan. Menu Pelanggan diakses melalui ikon orang di kanan atas atau menu samping.
>
> Fondasi aplikasi menggunakan **Flutter** dengan state management **Riverpod**, navigasi **go_router**, dan database lokal **SQLite** melalui `sqflite`. Database memiliki tujuh tabel utama: `rental_items`, `customers`, `bookings`, `booking_items`, `return_records`, `return_items`, dan `stock_movements`. Operasi yang saling berkaitan, misalnya cek stok dan simpan booking atau simpan pengembalian dan potong stok, dijalankan dalam satu transaksi database agar datanya konsisten dan tidak ada stok negatif."

---

### Segmen 2 — Inventaris (Pandu, 01:30–03:40)

**Tujuan demo:** menambah barang dengan nama, stok, harga sewa/hari, harga ganti; menunjukkan penyesuaian stok dan riwayat pergerakan stok; menunjukkan cek ketersediaan per tanggal.

**Aksi:**
1. Tekan tab **Inventaris** → tombol **Tambah Barang**.
2. Isi barang pertama:
   - Nama barang: `Kursi Demo`
   - Kategori: `Kursi`
   - Stok awal: `300`
   - Harga sewa per hari: `5000`
   - Harga ganti per barang: `35000`
   - Tekan **Simpan**.
3. Ulangi untuk barang kedua:
   - Nama: `Tenda Demo`
   - Kategori: `Tenda`
   - Stok awal: `20`
   - Harga sewa: `50000`
   - Harga ganti: `750000`
4. Ulangi untuk barang ketiga:
   - Nama: `Kursi Denda Demo`
   - Kategori: `Kursi`
   - Stok awal: `10`
   - Harga sewa: `5000`
   - Harga ganti: `35000`
5. Buka detail **Kursi Demo**:
   - Tunjukkan harga sewa Rp5.000/hari, harga ganti Rp35.000, dan stok layak sewa 300.
   - Tunjukkan **Ketersediaan Stok per Tanggal**: pilih hari ini → Stok Total 300, Disewa 0, Tersedia 300.
   - Tekan **Sesuaikan Stok** → pilih **Tambah Stok** → jumlah `20` → catatan `Restock demo` → **Simpan**. Stok menjadi 320.
   - Tekan **Sesuaikan Stok** lagi → pilih **Koreksi** → jumlah `-20` → catatan `Koreksi demo` → **Simpan**. Stok kembali 300.
   - Tunjukkan **Riwayat Pergerakan Stok**: tercatat `Restock +20` dan `Koreksi Stok -20` (ditambah `Stok awal +300` saat barang dibuat).
6. (Opsional, jika waktu cukup) Buka form tambah barang lalu tekan Simpan tanpa mengisi apa pun untuk memperlihatkan validasi field wajib.

**Naskah:**
> "Modul pertama, **Inventaris**. Setiap barang mencatat nama, kategori, stok total, harga sewa per hari, dan harga ganti per barang. Saya tambahkan tiga barang untuk demo: **Kursi Demo** dengan stok 300, harga sewa Rp5.000 per hari dan harga ganti Rp35.000; **Tenda Demo** dengan stok 20, harga sewa Rp50.000 dan harga ganti Rp750.000; serta **Kursi Denda Demo** dengan stok 10, harga sewa Rp5.000 dan harga ganti Rp35.000.
>
> Di detail barang, stok total tidak boleh langsung diedit lewat form. Perubahan stok dilakukan melalui tombol **Sesuaikan Stok**, yaitu **Tambah Stok** untuk restock atau **Koreksi** untuk menyesuaikan stok. Setiap perubahan otomatis tercatat di **Riwayat Pergerakan Stok**. Saya coba tambah stok 20 menjadi 320, lalu koreksi -20 sehingga kembali 300. Riwayatnya tercatat lengkap, termasuk stok awal.
>
> Bagian **Ketersediaan Stok per Tanggal** menunjukkan stok total 300, sedang disewa 0, dan tersedia 300. Angka inilah yang nanti dipakai saat booking untuk mengecek ketersediaan pada setiap tanggal sewa. Booking tidak akan mengurangi stok total; booking hanya menahan stok berdasarkan status dan rentang tanggalnya."

---

### Segmen 3 — Pelanggan (Pandu, 03:40–04:30)

**Aksi:**
1. Tekan ikon **Pelanggan** di AppBar.
2. Tekan **Tambah Pelanggan**, isi:
   - Nama pelanggan: `Nadia Putri`
   - Nomor telepon: `081234567890`
   - Alamat: `Denpasar` (opsional)
   - Tekan **Simpan Pelanggan**.
3. Tambah pelanggan kedua: `Budi Santoso`, telepon `081298765432`.
4. Tunjukkan daftar pelanggan, coba ketik `Nadia` di kolom pencarian, lalu hapus pencarian.
5. Buka detail **Nadia Putri**, tunjukkan bagian **Riwayat Penyewaan** yang masih kosong.
6. (Opsional) Kembali lalu tunjukkan filter Semua/Aktif/Arsip.

**Naskah:**
> "Berikutnya modul **Pelanggan**. Admin dapat menambah, mencari, mengubah, dan mengarsipkan pelanggan. Saya tambahkan **Nadia Putri** dan **Budi Santoso**. Kolom nama dan nomor telepon wajib diisi, sedangkan alamat dan catatan opsional.
>
> Di detail pelanggan terdapat **Riwayat Penyewaan**. Saat booking dibuat untuk pelanggan ini, riwayatnya akan otomatis tampil di sini. Data pelanggan yang aktif nantinya dipilih saat membuat booking. Untuk demo berikutnya, saya serahkan ke Diktu."

---

### Segmen 4 — Booking 2 hari dan input jumlah langsung (Diktu, 04:30–05:50)

**Tujuan demo:** kasus wajib dosen 100 kursi × Rp5.000 × 2 hari = Rp1.000.000 dengan deposit Rp200.000, tanggal inklusif, dan input jumlah bisa diketik langsung.

**Aksi:**
1. Tekan tab **Booking** → tombol **Buat Booking**.
2. Pada **Pelanggan** pilih `Nadia Putri`.
3. Pada **Rentang Tanggal Sewa**:
   - **Tanggal Mulai**: pilih tanggal `10` bulan berikutnya.
   - **Tanggal Selesai**: pilih tanggal `11` bulan berikutnya.
4. Gulir ke **Pilih Barang**, tekan **Tambah** pada `Kursi Demo`.
5. Pada baris **Jumlah (bisa diketik langsung)**, ketik `100` langsung di kolom angka (boleh juga memperlihatkan tombol – dan +).
6. Perlihatkan **Ringkasan Biaya**:
   - Durasi sewa: **2 hari**
   - Subtotal sewa: **Rp1.000.000**
   - Diskon 0%: **Rp0**
   - Total Sewa: **Rp1.000.000**
   - Deposit 20% (dibulatkan): **Rp200.000**
7. Tekan **Simpan Booking** → muncul dialog **Konfirmasi Booking** dengan total sewa Rp1.000.000 dan deposit Rp200.000 → tekan **Simpan Booking**.
8. Tunjukkan dialog **Booking Berhasil** → tekan **Tutup**. Booking muncul di daftar dengan status **Booked**.

**Naskah:**
> "Sekarang bagian **Booking**, saya Diktu. Kasus pertama dari dosen: 100 kursi dengan harga sewa Rp5.000 per hari selama 2 hari. Saya pilih pelanggan Nadia Putri, lalu tanggal mulai 10 dan tanggal selesai 11 pada bulan berikutnya. Karena rentang tanggal bersifat **inklusif**, tanggal 10 dan 11 sama-sama dihitung, sehingga durasinya 2 hari.
>
> Jumlah barang bisa diubah dengan tombol minus dan plus, atau **diketik langsung** seperti ini saya ketik 100. Ringkasan biaya langsung menyesuaikan: subtotal 100 dikali Rp5.000 dikali 2 hari sama dengan **Rp1.000.000**. Karena durasi kurang dari 3 hari, diskon 0%. Total sewa Rp1.000.000. Deposit adalah 20% dari total sewa setelah diskon, yaitu **Rp200.000**, dan dibulatkan ke atas ke kelipatan seribu.
>
> Setelah disimpan, booking berstatus **Booked**. Perlu dicatat, stok total barang tidak berkurang; booking hanya menahan stok pada tanggal 10 sampai 11. Ini yang membedakan stok total dengan stok tersedia per tanggal."

---

### Segmen 5 — Booking 3 hari, diskon 10%, dan validasi jumlah (Diktu, 05:50–07:05)

**Tujuan demo:** kasus 100 kursi × 3 hari dengan diskon 10% = Rp1.350.000 dan deposit Rp270.000, sekaligus menunjukkan input jumlah langsung dan peringatan stok.

**Aksi:**
1. Tekan **Buat Booking** lagi.
2. Pilih pelanggan `Nadia Putri`.
3. Pilih **Tanggal Mulai** `10` dan **Tanggal Selesai** `12` bulan berikutnya.
4. Tambahkan `Kursi Demo`.
5. Ketik `300` di kolom jumlah:
   - Perlihatkan peringatan merah: **Stok tidak cukup: tersedia 200 pada [tanggal 10], diminta 300.**
   - Jelaskan bahwa booking sebelumnya (100 unit pada 10–11) sudah menahan 100, jadi sisa tersedia 200.
6. Ubah kolom jumlah menjadi `100`:
   - Peringatan hilang dan muncul informasi ketersediaan cukup.
   - Perlihatkan ringkasan:
     - Durasi sewa: **3 hari**
     - Subtotal sewa: **Rp1.500.000**
     - Diskon 10%: **Rp150.000**
     - Total Sewa: **Rp1.350.000**
     - Deposit 20%: **Rp270.000**
7. Tekan **Simpan Booking** → konfirmasi **Simpan Booking** → dialog **Booking Berhasil** → **Tutup**.

**Naskah:**
> "Kasus kedua: 100 kursi selama 3 hari, dari tanggal 10 sampai 12. Saya pilih barangnya, lalu coba ketik jumlah 300. Aplikasi langsung memeriksa ketersediaan pada seluruh tanggal sewa. Karena 100 kursi sudah ditahan booking sebelumnya pada tanggal 10 dan 11, sisa stok tersedia adalah 200, sehingga 300 ditandai tidak cukup.
>
> Saya ubah menjadi 100. Sekarang peringatan hilang. Subtotal 100 dikali Rp5.000 dikali 3 hari sama dengan **Rp1.500.000**. Karena durasi 3 hari atau lebih, aplikasi memberi **diskon 10%**, yaitu Rp150.000, sehingga total sewa menjadi **Rp1.350.000**. Deposit 20% dari Rp1.350.000 adalah Rp270.000 dan sudah merupakan kelipatan seribu.
>
> Jadi perhitungan diskon, deposit, dan pengecekan stok per tanggal berjalan otomatis di aplikasi. Saya simpan booking ini."

---

### Segmen 6 — Stok tidak cukup pada salah satu tanggal (Diktu, 07:05–08:25)

**Tujuan demo:** membuktikan kasus dosen: stok 300, 250 disewa tanggal 10–11, lalu permintaan 100 tanggal 11–12 ditolak karena tanggal 11 tersedia 50. Dalam naskah ini kita pakai tanggal 20–21 dan 21–22 bulan berikutnya agar tidak bertabrakan dengan booking sebelumnya.

**Aksi:**
1. Tekan **Buat Booking**.
2. Pilih pelanggan `Budi Santoso`.
3. Pilih tanggal mulai `20` dan selesai `21` bulan berikutnya.
4. Tambahkan `Kursi Demo`, ketik jumlah `250`.
5. Perlihatkan ringkasan:
   - Durasi 2 hari, subtotal Rp2.500.000, diskon 0%, total Rp2.500.000, deposit Rp500.000.
6. Tekan **Simpan Booking** → konfirmasi → **Booking Berhasil** → **Tutup**.
7. Tekan **Buat Booking** lagi untuk booking kedua:
   - Pelanggan `Budi Santoso`.
   - Tanggal mulai `21`, selesai `22` bulan berikutnya.
   - Tambahkan `Kursi Demo`, ketik jumlah `100`.
   - Perlihatkan peringatan merah: **Stok tidak cukup: tersedia 50 pada [tanggal 21], diminta 100.**
8. Tetap tekan **Simpan Booking** → konfirmasi → muncul dialog **Booking Ditolak** dengan alasan:
   `Stok Kursi Demo tidak cukup pada [YYYY-MM-21]: tersedia 50, diminta 100.`
9. Tekan **Tutup**. Tunjukkan booking di daftar dengan status **Ditolak**.
10. Buka **Inventaris → Detail Kursi Demo → Ketersediaan Stok per Tanggal**:
    - Pilih tanggal 20 → Stok Total 300, Disewa 250, Tersedia 50.
    - Pilih tanggal 21 → Stok Total 300, Disewa 250, Tersedia 50.
    - Pilih tanggal 22 → Stok Total 300, Disewa 0, Tersedia 300.
    - Tunjukkan stok total tetap 300.

**Naskah:**
> "Kasus ketiga adalah stok bentrok pada salah satu tanggal. Saya buat booking 250 kursi untuk tanggal 20 sampai 21. Booking diterima karena stok 300 masih cukup.
>
> Lalu saya coba buat booking 100 kursi untuk tanggal 21 sampai 22. Pada tanggal 21, 250 kursi sudah ditahan booking pertama, sehingga tersedia hanya 50. Aplikasi menampilkan peringatan, dan ketika saya tetap menyimpan, muncul dialog **Booking Ditolak** dengan alasan stok Kursi Demo pada tanggal 21 tersedia 50 sedangkan diminta 100.
>
> Booking yang ditolak tetap tercatat sebagai riwayat status **Ditolak**, tetapi **tidak menahan stok** dan tidak dihitung sebagai pendapatan. Di detail barang terlihat tanggal 20 dan 21 tersedia 50, sedangkan tanggal 22 tersedia 300. Stok total barang tetap 300, karena booking tidak mengurangi stok total."

> **Catatan untuk narator:** alasan penolakan menampilkan tanggal format ISO `YYYY-MM-21` (misalnya `2027-01-21`). Sebutkan tanggal sesuai bulan yang dipilih saat merekam.

---

### Segmen 7 — Multi-item dan penolakan seluruh booking (Diktu, 08:25–09:30)

**Tujuan demo:** jika satu item kurang pada salah satu tanggal, seluruh booking ditolak; tidak ada reservasi sebagian untuk item lain yang stoknya cukup.

**Aksi:**
1. Tekan **Buat Booking**:
   - Pelanggan `Nadia Putri`.
   - Tanggal mulai `25`, selesai `26` bulan berikutnya.
   - Tambahkan `Kursi Demo` jumlah `50`.
   - Tambahkan `Tenda Demo` jumlah `5`.
   - Perlihatkan ringkasan: subtotal Rp500.000 (kursi) + Rp500.000 (tenda) = Rp1.000.000; diskon 0%; total Rp1.000.000; deposit Rp200.000.
   - **Simpan Booking** → konfirmasi → **Booking Berhasil** → **Tutup**.
2. Tekan **Buat Booking** lagi:
   - Pelanggan `Budi Santoso`.
   - Tanggal mulai `26`, selesai `27` bulan berikutnya.
   - Tambahkan `Kursi Demo` jumlah `50`.
   - Tambahkan `Tenda Demo` jumlah `16`.
   - Perlihatkan peringatan pada Tenda Demo: **Stok tidak cukup: tersedia 15 pada [tanggal 26], diminta 16.** (Kursi Demo tetap cukup.)
   - **Simpan Booking** → konfirmasi → dialog **Booking Ditolak** yang menyebut **Tenda Demo** pada tanggal 26 tersedia 15, diminta 16.
   - **Tutup**.
3. Buka **Inventaris**:
   - Detail **Tenda Demo**, cek ketersediaan tanggal 26 → Stok Total 20, Disewa 5, Tersedia 15.
   - Detail **Kursi Demo**, cek ketersediaan tanggal 26 → Stok Total 300, Disewa 50, Tersedia 250. Ini membuktikan kursi dari booking yang ditolak **tidak ikut ditahan**.

**Naskah:**
> "Selanjutnya booking multi-item. Saya buat booking yang berisi 50 kursi dan 5 tenda untuk tanggal 25 sampai 26. Keduanya cukup, total sewa Rp1.000.000, deposit Rp200.000, dan booking berhasil.
>
> Lalu saya buat booking kedua untuk tanggal 26 sampai 27 berisi 50 kursi dan 16 tenda. Pada tanggal 26, 5 tenda sudah ditahan booking pertama, jadi tersedia hanya 15, sedangkan diminta 16. Meskipun kursi cukup, aplikasi menolak **seluruh booking** dan menyebut Tenda Demo sebagai penyebabnya.
>
> Saat saya cek di inventaris, Tenda Demo tanggal 26 tersedia 15, dan Kursi Demo tanggal 26 tetap tersedia 250 karena 50 kursinya tidak ditahan. Jadi tidak ada reservasi sebagian untuk booking yang ditolak."

---

### Segmen 8 — Batalkan booking dan hapus booking dibatalkan (Diktu, 09:30–10:15)

**Tujuan demo:** revisi UAS — booking yang sudah dibatalkan (`cancelled`) dapat dihapus permanen oleh admin, sedangkan status lain tidak.

**Aksi:**
1. Tekan **Buat Booking**:
   - Pelanggan `Nadia Putri`.
   - Tanggal mulai `27`, selesai `28` bulan berikutnya.
   - Tambahkan `Kursi Demo` jumlah `1`.
   - **Simpan Booking** → konfirmasi → **Booking Berhasil** → **Tutup**.
2. Buka booking tersebut dari daftar → halaman **Detail Booking**.
3. Tekan **Batalkan Booking** → dialog **Batalkan booking?** → konfirmasi **Batalkan Booking**.
4. Tunjukkan status berubah menjadi **Dibatalkan**, muncul informasi bahwa booking dapat dihapus, dan tombol **Hapus Booking**.
5. Sebutkan bahwa tombol **Hapus Booking** juga tersedia di kartu daftar untuk booking berstatus Dibatalkan.
6. Tekan **Hapus Booking** → dialog **Hapus booking?** → tekan **Hapus Permanen** → SnackBar **Booking berhasil dihapus.** Booking hilang dari daftar.
7. (Opsional) Tunjukkan booking berstatus lain seperti `Booked` atau `Ditolak` tidak memiliki tombol hapus.

**Naskah:**
> "Sekarang revisi fitur dari dosen: booking yang sudah dibatalkan dapat dihapus permanen oleh admin. Saya buat booking 1 kursi untuk tanggal 27 sampai 28, lalu buka detailnya dan tekan **Batalkan Booking**. Status berubah menjadi **Dibatalkan** dan stok pada tanggal tersebut langsung dilepas.
>
> Setelah dibatalkan, muncul tombol **Hapus Booking** di halaman detail dan juga di kartu daftar. Saya tekan Hapus Booking, lalu **Hapus Permanen**. Sistem menghapus data booking beserta item-itemnya dalam satu transaksi. Tombol ini hanya muncul untuk booking berstatus Dibatalkan; booking yang masih Booked, Sedang Disewa, Selesai, atau Ditolak tidak bisa dihapus permanen agar riwayat dan laporan tetap utuh. Saya serahkan ke Krisna untuk pengembalian dan laporan."

---

### Segmen 9 — Pengembalian, validasi jumlah, dan denda (Krisna, 10:15–11:30)

**Tujuan demo:** booking berstatus `Sedang Disewa` yang dikembalikan dengan 0 baik, 2 rusak, 1 hilang menghasilkan denda 3 × Rp35.000 = Rp105.000.

**Aksi:**
1. Pastikan tanggal HP adalah **hari ini**. Buka tab **Booking** → **Buat Booking**:
   - Pelanggan `Nadia Putri`.
   - **Tanggal Mulai** = hari ini, **Tanggal Selesai** = hari ini (1 hari).
   - Tambahkan `Kursi Denda Demo`, ketik jumlah `3`.
   - Perlihatkan ringkasan: durasi 1 hari, subtotal Rp15.000, diskon 0%, total sewa Rp15.000, deposit Rp3.000.
   - **Simpan Booking** → konfirmasi → **Booking Berhasil** → **Tutup**.
2. Buka detail booking tersebut → tekan **Mulai Sewa** → dialog **Mulai sewa?** → konfirmasi **Mulai Sewa**. Status berubah menjadi **Sedang Disewa**.
3. Buka tab **Pengembalian** → tab **Perlu Dikembalikan**. Booking tersebut muncul. Tekan **Proses** atau kartu booking.
4. Di **Form Pengembalian**, tanggal pengembalian default hari ini. Bagian **Kondisi Barang** awalnya: Baik 3, Rusak 0, Hilang 0.
5. Uji validasi: ubah **Baik** menjadi `1` (Rusak 0, Hilang 0) → tampilkan **Total kondisi: 1 / 3** berwarna merah dan pesan error. Tekan **Simpan Pengembalian** → muncul SnackBar error bahwa jumlah harus 3 unit dan data tidak tersimpan.
6. Perbaiki menjadi:
   - **Baik**: `0`
   - **Rusak**: `2`
   - **Hilang**: `1`
   - Perlihatkan **Total kondisi: 3 / 3** dan **Denda Rp105.000**.
7. Tekan **Simpan Pengembalian** → dialog **Konfirmasi Pengembalian** menampilkan total denda **Rp105.000** → tekan **Simpan Pengembalian**.
8. Tunjukkan dialog **Pengembalian Berhasil** dengan total denda Rp105.000 → **Tutup**.

**Naskah:**
> "Sekarang bagian **Pengembalian** dan denda, saya Krisna. Saya buat booking untuk barang **Kursi Denda Demo** sebanyak 3 unit dengan tanggal mulai dan selesai hari ini. Total sewa 1 hari adalah Rp15.000 dan deposit 20% adalah Rp3.000. Setelah disimpan, saya buka detail booking dan menekan **Mulai Sewa**, sehingga statusnya berubah menjadi **Sedang Disewa**.
>
> Booking yang sedang disewa muncul di tab **Pengembalian → Perlu Dikembalikan**. Saya buka form pengembalian. Ada aturan penting: jumlah baik, rusak, dan hilang harus sama dengan jumlah barang yang disewa. Saya coba isi baik 1 saja, maka muncul error total kondisi 1 dari 3 dan penyimpanan ditolak.
>
> Saya perbaiki menjadi 0 baik, 2 rusak, dan 1 hilang. Totalnya 3 dari 3 dan aplikasi menghitung denda otomatis: 2 rusak ditambah 1 hilang sama dengan 3 unit, dikali harga ganti snapshot Rp35.000, hasilnya **Rp105.000**. Harga ganti yang dipakai adalah harga yang tersimpan saat booking dibuat, bukan harga terbaru di inventaris.
>
> Setelah disimpan, pengembalian bersifat final: satu booking hanya bisa dikembalikan satu kali dan status booking berubah menjadi **Selesai**."

---

### Segmen 10 — Verifikasi stok dan riwayat pergerakan (Krisna, 11:30–12:15)

**Aksi:**
1. Kembali ke daftar **Booking** atau buka detail booking tadi → tunjukkan status **Selesai** dan tidak ada lagi tombol pengembalian.
2. Buka tab **Pengembalian → Riwayat** → booking tampil. Buka detailnya untuk menunjukkan rincian barang: Baik 0, Rusak 2, Hilang 1, total denda Rp105.000.
3. Buka tab **Inventaris** → detail **Kursi Denda Demo**:
   - Stok layak sewa turun dari 10 menjadi **7**.
   - Riwayat Pergerakan Stok menunjukkan `Barang Rusak -2` dan `Barang Hilang -1`, di samping `Stok awal +10`.
4. Jelaskan barang baik tidak menambah stok, sedangkan rusak/hilang mengurangi stok total dan dicatat sebagai movement negatif.

**Naskah:**
> "Di daftar booking, status booking tadi sudah menjadi **Selesai**. Di tab **Riwayat** pengembalian, data pengembalian juga tersimpan lengkap dengan rincian kondisi barang dan denda Rp105.000.
>
> Saya cek ke Inventaris, yaitu **Kursi Denda Demo**. Stok awalnya 10, sekarang menjadi **7** karena 2 barang rusak dan 1 hilang mengurangi stok total. Perubahan ini tercatat di **Riwayat Pergerakan Stok** sebagai **Barang Rusak -2** dan **Barang Hilang -1**.
>
> Barang yang kembali baik tidak menambah stok total karena memang sudah tercatat di stok sebelumnya; hanya barang rusak atau hilang yang mengurangi stok dan dicatat sebagai pergerakan stok negatif."

---

### Segmen 11 — Laporan pendapatan (Krisna, 12:15–13:30)

**Tujuan demo:** hanya booking `returned` yang dihitung; pendapatan sewa Rp15.000 + denda Rp105.000 = Rp120.000; deposit tidak dihitung dua kali; filter periode inklusif; grafik dan barang terlaris.

**Aksi:**
1. Buka tab **Laporan**. Default periode **Bulan Ini** (tanggal 1 bulan berjalan sampai hari ini, inklusif).
2. Perlihatkan **Ringkasan Pendapatan**:
   - Total Pendapatan: **Rp120.000**
   - Pendapatan Sewa: **Rp15.000**
   - Pendapatan Denda: **Rp105.000**
   - Booking Selesai: **1 booking**
   - Keterangan bahwa deposit tidak ditambahkan kembali ke pendapatan.
3. Perlihatkan **Grafik Pendapatan** dengan mode **Harian**; lalu tekan **Bulanan** untuk memperlihatkan grafik berubah sesuai pengelompokan, lalu kembali ke **Harian**.
4. Perlihatkan **Barang Paling Banyak Disewa**: `Kursi Denda Demo` — **3 unit**.
5. Uji filter periode:
   - Tekan **Hari Ini** → total tetap Rp120.000 karena tanggal pengembalian hari ini.
   - Tekan **Pilih Tanggal** → pilih rentang tanggal awal = tanggal akhir = hari ini → data tetap muncul (inklusif).
   - Tekan **Pilih Tanggal** lagi → pilih rentang tanpa transaksi (misalnya tanggal 1–2 bulan berikutnya) → tunjukkan Total Pendapatan **Rp0**, grafik menampilkan **Belum ada pendapatan pada periode ini**, dan daftar barang terlaris kosong.
   - Kembali ke **Hari Ini** atau **Bulan Ini**.
6. Jelaskan booking berstatus `Booked`, `Sedang Disewa`, `Dibatalkan`, dan `Ditolak` tidak dihitung dalam laporan.

**Naskah:**
> "Terakhir, modul **Laporan**. Laporan hanya menghitung booking berstatus **Selesai** atau `returned`, berdasarkan tanggal pengembalian aktual. Booking yang masih akan datang, sedang disewa, dibatalkan, atau ditolak tidak masuk ke pendapatan.
>
> Dari booking tadi, pendapatan sewa adalah **Rp15.000** dan pendapatan denda adalah **Rp105.000**, sehingga total pendapatan menjadi **Rp120.000**. Deposit tidak ditambahkan lagi karena deposit sudah merupakan bagian dari total sewa.
>
> Di bawahnya ada grafik pendapatan yang bisa dilihat per hari atau per bulan, lalu daftar **Barang Paling Banyak Disewa** yang menampilkan Kursi Denda Demo sebanyak 3 unit.
>
> Filter periode bersifat inklusif. Jika saya pilih tanggal awal dan akhir sama dengan tanggal pengembalian, data tetap terhitung. Ketika saya pilih periode lain yang tidak memiliki transaksi, totalnya menjadi Rp0 dan muncul pesan belum ada pendapatan pada periode ini."

---

### Segmen 12 — Offline, persistensi, dan penutup (Krisna + semua, 13:30–14:15)

**Aksi:**
1. Tunjukkan status bar masih dalam mode pesawat/offline.
2. Tutup paksa aplikasi: buka recent apps, geser aplikasi keluar.
3. Buka kembali **Sewa Tenda App**.
4. Tunjukkan Dashboard setelah data terisi:
   - Jenis Barang Aktif: **3**, dengan **327 unit stok**.
   - Pelanggan Aktif: **2**.
   - Sedang Disewa: **0**, keterangan **4 booking akan datang**.
   - Pendapatan Bulan Ini: **Rp120.000**, keterangan **1 booking selesai**.
5. Buka tab Booking → tunjukkan data booking masih ada. Buka Laporan → pendapatan tetap Rp120.000.
6. Tampilkan ketiga anggota (atau overlay nama) untuk penutup.

**Naskah (Krisna):**
> "Sebagai pembuktian terakhir, sejak awal kita sudah mengaktifkan mode pesawat. Saya tutup paksa aplikasi, lalu buka kembali **Sewa Tenda App**. Semua data tetap ada: tiga jenis barang dengan total stok 327 unit, dua pelanggan aktif, dan pendapatan bulan ini Rp120.000 dari satu booking selesai. Ini menunjukkan data tersimpan secara persisten di SQLite lokal dan aplikasi berjalan tanpa koneksi internet."

**Penutup (bergantian, singkat):**
> **Pandu:** "Inventaris dan data pelanggan siap digunakan, stok tercatat beserta riwayat pergerakannya."
>
> **Diktu:** "Booking memeriksa stok untuk setiap barang dan setiap tanggal, menghitung diskon serta deposit otomatis, dan menolak booking secara keseluruhan jika stok tidak cukup."
>
> **Krisna:** "Pengembalian mencatat kondisi barang, menghitung denda dari harga ganti snapshot, mengurangi stok, dan laporan menampilkan pendapatan sewa serta denda."
>
> **Semua:** "Terima kasih. Kami dari Kelompok 5 UMKM, aplikasi Sewa Tenda App."

---

## 5. Kondisi akhir data setelah semua segmen

Gunakan tabel ini untuk mengecek apakah rekaman sudah sesuai sebelum menghentikan video.

| Data | Nilai akhir yang benar |
|---|---|
| `Kursi Demo` | Stok total **300** (stok awal 300; +20 lalu -20) |
| `Tenda Demo` | Stok total **20** |
| `Kursi Denda Demo` | Stok total **7** (awal 10, rusak 2, hilang 1) |
| Total unit stok | **327 unit** |
| Jenis barang aktif | **3** |
| Pelanggan aktif | **2** (Nadia Putri, Budi Santoso) |
| Booking `Booked` | **4** (B1, B2, B3, B5) |
| Booking `Ditolak` | **2** (B4, B6) |
| Booking `Selesai` / `returned` | **1** (B8) |
| Booking `Dibatalkan` | **0** (B7 sudah dihapus permanen) |
| Booking `Sedang Disewa` | **0** |
| Pendapatan bulan ini / Laporan | Sewa **Rp15.000**, Denda **Rp105.000**, Total **Rp120.000**, 1 booking selesai |
| Barang terlaris | `Kursi Denda Demo` — **3 unit** |

---

## 6. Hal penting yang harus bisa dijelaskan masing-masing anggota

### Pandu — fondasi, Dashboard, Inventaris, Pelanggan

- Aplikasi berjalan offline dengan SQLite lokal `eventrent.db`; tidak membutuhkan server/internet.
- Tujuh tabel utama: `rental_items`, `customers`, `bookings`, `booking_items`, `return_records`, `return_items`, `stock_movements`; foreign key aktif dan `ON DELETE RESTRICT`.
- Stok total tidak dikurangi saat booking; booking menahan stok berdasarkan status dan rentang tanggal.
- Rumus ketersediaan: `stok tersedia = total_stock - reserved_quantity` pada tanggal tersebut.
- Restock dan koreksi stok selalu tercatat di `stock_movements`; stok tidak boleh negatif.
- Barang dan pelanggan yang belum punya riwayat booking dapat dihapus permanen; yang sudah punya riwayat booking diarsipkan (soft delete) agar riwayat tetap aman.
- Validasi input: nama wajib, stok/harga tidak boleh negatif.

### Diktu — Booking

- Rentang tanggal inklusif: `durationDays = endDate - startDate + 1`.
- Booking baru diterima hanya jika stok tersedia ≥ jumlah diminta untuk **seluruh item** pada **seluruh tanggal** rentang sewa.
- Jika satu item gagal pada satu tanggal, seluruh booking berstatus `rejected`; tidak ada reservasi sebagian.
- Subtotal item = `quantity × dailyRentPriceSnapshot × durationDays`.
- Diskon 10% jika durasi ≥ 3 hari; 0% jika 1–2 hari.
- Total sewa = subtotal − diskon.
- Deposit = 20% dari total sewa setelah diskon, dibulatkan ke atas ke kelipatan Rp1.000:
  `rentalTotal == 0 ? 0 : ((rentalTotal + 4999) ~/ 5000) * 1000`.
- Deposit bukan pendapatan tambahan/double count.
- Nama barang, harga sewa, dan harga ganti disimpan sebagai snapshot di `booking_items`.
- Revisi: hanya booking berstatus `cancelled` (Dibatalkan) yang boleh dihapus permanen oleh admin; penghapusan menghapus `booking_items` dan `bookings` dalam satu transaksi, status lain ditolak.

### Krisna — Pengembalian dan Laporan

- Hanya booking berstatus `ongoing` (Sedang Disewa) yang dapat direturn; satu final return per booking.
- Validasi return: `good + damaged + lost == quantity` untuk setiap item, semua kuantitas ≥ 0.
- Denda item = `(damaged + lost) × replacementPriceSnapshot`; total denda = jumlah seluruh item.
- Barang baik tidak menambah `total_stock`; barang rusak/hilang mengurangi `total_stock` dan dicatat movement negatif (`damage`/`loss`).
- Semua perubahan return (return record, return items, update stok, movement, status booking) dalam satu transaksi; stok tidak boleh negatif.
- Laporan hanya menghitung booking `returned` (Selesai), filter inklusif berdasarkan `actual_return_date`.
- Pendapatan sewa = `rental_total`; pendapatan denda = `damage_penalty_total`; total = sewa + denda; deposit tidak dihitung dua kali.
- Tidak ada booking `booked`/`ongoing`/`cancelled`/`rejected` yang masuk laporan.

---

## 7. Tips rekaman dan penanganan kendala

- **Rekam per segmen lalu gabung:** setiap anggota bisa merekam bagiannya sendiri, lalu potong jeda mengetik saat editing. Jika merekam satu alur penuh, jangan hapus data di tengah jalan.
- **Jika angka demo tidak sesuai:** kemungkinan ada booking lama yang masih menahan stok atau data belum bersih. Hapus data aplikasi lalu mulai dari Segmen 2.
- **Jika tombol Mulai Sewa tidak muncul:** pastikan booking B8 bertanggal **hari ini** (bukan besok) dan berstatus **Booked**.
- **Jika tanggal 10 sudah lewat:** gunakan bulan berikutnya untuk semua tanggal booking, dan sesuaikan angka tanggal di narasi.
- **Dialog tanggal:** kamera HP harus menunjukkan tanggal yang dipilih dengan jelas; tampilkan sebentar sebelum menekan OK.
- **Jangan menampilkan notifikasi pribadi:** aktifkan mode pesawat/jangan ganggu dan tutup aplikasi lain.
- **Ulangi bagian yang salah:** lebih baik potong dan ulangi satu segmen daripada menyimpan data ganda yang membuat angka akhir tidak sesuai.
- **Versi ±10 menit (opsional):** potong/mampatkan Segmen 7 (multi-item) dan sebagian Segmen 2 (restock/koreksi) dengan tetap mempertahankan Booking 2 hari, Booking 3 hari, stok bentrok, pengembalian/denda, laporan, dan bukti offline.
