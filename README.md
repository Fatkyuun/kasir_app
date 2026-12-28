# Kasir & Pembukuan Offline

Aplikasi kasir dan pembukuan offline untuk UMKM, dibangun dengan Flutter dan SQLite. App ini memungkinkan pencatatan transaksi penjualan (kasir), pemasukan/pengeluaran manual, manajemen produk, dan backup/restore data — semua berjalan offline tanpa koneksi internet.

## ✨ Fitur

### ✅ Sudah Diimplementasi
- **Kasir (Point of Sale)**
  - Pilih produk dengan cepat
  - Diskon per item (persen atau nominal)
  - Checkout dengan perhitungan otomatis
  - Riwayat transaksi kasir

- **Transaksi Manual**
  - Pencatatan pemasukan/pengeluaran manual
  - Kategori custom (income/expense)
  - Daftar transaksi bulanan dengan filter kategori
  - Edit/hapus transaksi (kasir hanya bisa edit tanggal & catatan)

- **Manajemen Produk**
  - CRUD produk (nama, harga)
  - Kategori produk
  - Validasi input

- **Backup & Export**
  - Export CSV transaksi & produk
  - Backup database full (JSON)
  - Import/restore dengan validasi format dan struktur tabel
  - Pilih lokasi save (Downloads, SD Card, dll)

- **Laporan & Grafik**
  - Laporan harian: ringkasan, kategori breakdown
  - Laporan bulanan: statistik, top categories, kategori breakdown
  - Grafik batang bulanan dengan toggle pemasukan/pengeluaran

### 🔜 Roadmap
- [ ] Multi-user & permissions
- [ ] Print struk
- [ ] Stok otomatis & scan barcode

## 🛠 Tech Stack

- **Database:** SQLite (sqflite)
- **State Management:** Provider
- **File Operations:** file_picker, path_provider

## 📦 Instalasi & Development

### Prerequisites
- Flutter SDK ≥3.5.0
- Android Studio / VS Code
- Android device/emulator (API 21+)

### Setup Project
```bash
# Clone repo
git clone https://github.com/Fatkyuun/kasir_app.git
cd kasir_app

# Install dependencies
flutter pub get

# Run app
flutter run

# Run tests
flutter test

# Check code quality
flutter analyze
```

### Database Schema
App menggunakan 4 tabel utama:
- **categories**: Kategori transaksi (income/expense)
- **products**: Data produk (nama, harga, stok)
- **transactions**: Header transaksi (kasir/manual, tanggal, total, tipe)
- **transaction_items**: Detail item transaksi (produk, qty, diskon)

Detail lengkap: [PRD_Kasir_Pemasukan_Pengeluaran.md](PRD_Kasir_Pemasukan_Pengeluaran.md)

## 📱 Platform Support

- ✅ Android (tested on RMX2193)
- ⏳ iOS (not tested)
- ❌ Web/Desktop (not supported yet)

## 📄 License

Proprietary - Private project

## 👤 Author

Fatkyuun ([@Fatkyuun](https://github.com/Fatkyuun))

---

**Status:** ✅ MVP Phase 1 & 2 Complete | 🚧 Active Development
