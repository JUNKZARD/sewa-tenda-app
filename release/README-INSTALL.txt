SEWA TENDA APP - PANDUAN INSTALASI APK
======================================

File APK : sewa-tenda-app-v1.0.0.apk
Versi    : 1.0.0 (versionCode 1)
Platform : Android

Cara instal ke HP Android
-------------------------
1. Salin file APK ke HP melalui kabel USB, Bluetooth, atau media lain.
2. Buka file APK di HP (File Manager / Downloads).
3. Jika muncul peringatan "Install unknown apps", izinkan sumber tersebut
   sementara untuk memasang APK.
4. Tekan Install, tunggu selesai, lalu buka aplikasi "Sewa Tenda App".
5. Aplikasi berjalan 100% offline, tidak memerlukan akun atau internet.
   Seluruh data disimpan lokal di database SQLite perangkat.

Atau melalui ADB (jika tersedia di komputer)
--------------------------------------------
adb install -r sewa-tenda-app-v1.0.0.apk

Alur uji singkat
----------------
1. Dashboard menampilkan ringkasan statistik.
2. Inventaris: tambah barang, mis. "Kursi Plastik" stok 300, harga sewa
   Rp5.000/hari, harga ganti Rp35.000. Pada detail barang tersedia
   "Hapus Barang" untuk menghapus permanen barang yang belum punya
   riwayat booking; barang yang sudah dipakai booking harus diarsipkan.
3. Pelanggan: tambah pelanggan melalui tombol ikon orang di AppBar/drawer.
   Pada detail pelanggan tersedia "Hapus Pelanggan" untuk pelanggan tanpa
   riwayat booking; pelanggan yang sudah punya booking harus diarsipkan.
4. Booking: buat booking 100 kursi tanggal 10-11 (2 hari) -> total
   Rp1.000.000, deposit Rp200.000. Jumlah barang dapat diubah dengan
   tombol +/- atau diketik langsung (misalnya 300).
5. Booking 3 hari mendapat diskon 10% (100 kursi x 3 hari = Rp1.350.000).
6. Cek stok: stok 300, tersewa 250 pada tanggal 10-11, permintaan 100
   pada tanggal 11-12 ditolak karena stok tanggal 11 tersisa 50.
7. Batalkan booking berstatus booked, lalu tekan "Hapus Booking" pada
   kartu daftar atau halaman detail untuk menghapus permanen booking
   yang sudah dibatalkan tersebut.
8. Pengembalian: pada booking berstatus ongoing, masukkan barang rusak/
   hilang, lihat denda otomatis, lalu simpan.
9. Laporan: pendapatan sewa dan denda dari booking returned tampil pada
   periode yang dipilih, lengkap dengan grafik dan barang terlaris.
10. Tutup lalu buka kembali aplikasi: data tetap tersimpan (persisten).

Catatan
-------
- Tanggal sewa dihitung inklusif.
- Deposit 20% dari total setelah diskon, dibulatkan ke atas ke Rp1.000.
- Barang rusak/hilang mengurangi stok total dan didenda sesuai snapshot
  harga ganti saat booking.
