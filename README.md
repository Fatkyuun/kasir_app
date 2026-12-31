# Kasir & Pembukuan Offline (Kasir App)

> Aplikasi Point of Sale (POS) dan pembukuan finansial 100% offline yang dirancang khusus untuk UMKM, warung, dan toko ritel kecil. Dibangun dengan Flutter dan SQLite untuk performa cepat tanpa ketergantungan internet.

---

## 📥 Unduh & Rilis
- **APK Rilis Terbaru:** [GitHub Releases](https://github.com/Fatkyuun/kasir_app/releases/latest)
- **Versi Saat Ini:** `1.1.0+2`

---

## ✨ Fitur Unggulan

### 🛍️ Modul Kasir (POS) & Penjualan Liter
- **Multi-Satuan Produk:** Dukungan satuan **pcs** (default) dan **liter** (misalnya bensin, minyak curah, atau cairan lainnya).
- **Dialog Interaktif Liter:** Kasir produk liter dapat memasukkan nominal rupiah atau volume liter secara fleksibel (satu menghitung yang lain secara real-time).
- **Subtotal Eksplisit & Presisi:** Input nominal langsung mengunci subtotal persis tanpa dihitung ulang dari volume, menjaga keakuratan transaksi (teruji untuk berbagai pecahan harga seperti Rp10.000 pada harga Rp20.000 atau Rp13.000 per liter).
- **Format Volume Standar Indonesia:** Tampilan volume otomatis menggunakan format Indonesia, seperti `0,5 L`, mulai dari keranjang, checkout, hingga detail transaksi.
- **Diskon & Pembayaran:** Dukungan diskon persentase (%) atau nominal (Rp) dengan pembulatan cerdas, auto-hitung kembalian, dan validasi uang pas.

### 📊 Pembukuan Pemasukan & Pengeluaran Manual
- Pencatatan kas masuk dan keluar secara terstruktur dengan kategori bawaan maupun kustom.
- Filter transaksi fleksibel berdasarkan bulan dan kategori.
- Pengamanan data transaksi kasir (amount & item terkunci, hanya tanggal & catatan yang dapat disesuaikan).

### 📈 Laporan & Grafik Interaktif
- **Laporan Harian:** Ringkasan pemasukan, pengeluaran, selisih, dan rincian per kategori.
- **Laporan Bulanan:** Statistik performa keuangan, kategori teratas, serta rata-rata transaksi harian.
- **Grafik Batang Bulanan:** Visualisasi tren harian menggunakan `fl_chart`.

### 💾 Backup, Restore, dan Migrasi Aman
- **Backup & Restore JSON:** Cadangkan seluruh basis data (kategori, produk, transaksi, dan item) ke file `.json` lokal dengan validasi struktur tabel ketat sebelum pemulihan.
- **Export CSV:** Unduh laporan transaksi atau master produk dalam format CSV terstruktur.
- **Migrasi Database Mulus:** Peningkatan versi basis data otomatis via `onUpgrade` (mendukung transisi v1 ke v2 tanpa menghilangkan data historis pengguna) serta kompatibilitas penuh dengan backup versi lama.

---

## 🛠 Tech Stack

- **Framework:** Flutter (Dart `>=3.5.0 <4.0.0`)
- **Database:** SQLite via `sqflite` (dengan dukungan `sqflite_common_ffi`)
- **State Management:** `provider`
- **Charts:** `fl_chart`
- **Formatting & Locale:** `intl` (`id_ID`)
- **File Management:** `file_picker`, `path_provider`

---

## 📦 Panduan Instalasi & Pengembangan

### Prasyarat
- Flutter SDK (≥ 3.5.0)
- Android Studio / VS Code
- Perangkat Android atau emulator (Android 7.0 / API 24+)

### Menjalankan Proyek
```bash
# Clone repositori
git clone https://github.com/Fatkyuun/kasir_app.git
cd kasir_app

# Ambil dependencies
flutter pub get

# Jalankan aplikasi (development)
flutter run

# Jalankan seluruh unit & widget test
flutter test

# Periksa kualitas kode
flutter analyze
```

---

## 📄 Skema Database Utama
Aplikasi mengelola 4 tabel utama dengan penegakan kunci asing (`FOREIGN KEY PRAGMA` aktif):
1. **`categories`**: Kategori transaksi (`product`, `income`, `expense`).
2. **`products`**: Master data produk (nama, kategori, harga, satuan `pcs`/`liter`).
3. **`transactions`**: Header transaksi kasir atau manual (tanggal, tipe, subtotal, diskon, jumlah total, uang bayar).
4. **`transaction_items`**: Rincian item per transaksi kasir (snapshot nama produk, kuantitas, `quantity_ml`, satuan, harga satuan, dan subtotal).

---

## 📱 Platform Support
- **Android:** ✅ Didukung penuh (Android 7.0+ / API 24+)
- **iOS:** ⏳ Belum diuji
- **Web / Desktop:** ❌ Tidak didukung (memerlukan penyimpanan lokal SQLite)

---

## 📄 Lisensi & Pemilik
- **Lisensi:** Proprietary - Private Project
- **Author:** Fatkyuun ([@Fatkyuun](https://github.com/Fatkyuun))

---

## 📱 Status Aplikasi
✅ **MVP v1.1.0+2** - Sudah siap untuk produksi dengan fitur lengkap dan stabil.

---

**Status:** ✅ MVP v1.1.0+2 - Sudah siap untuk produksi dengan fitur lengkap dan stabil.
**Last Updated:** 31 Dec 2026