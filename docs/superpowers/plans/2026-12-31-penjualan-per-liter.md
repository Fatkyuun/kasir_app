# Penjualan per Liter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dukung produk liter dengan input nominal/liter, subtotal persis tersimpan, migrasi aman, dan tampilan konsisten dari kasir hingga detail.

**Architecture:** Pertahankan model/provider/repository SQLite yang ada. `quantity_ml` integer menyimpan volume dan `subtotal` cart menjadi nilai sumber harga yang diteruskan ke transaksi. Unit produk dan item transaksi disimpan eksplisit; data lama memakai default `pcs`.

**Tech Stack:** Flutter, Dart, Provider, sqflite, flutter_test, sqflite_common_ffi.

**Spec:** Permintaan pengguna pada sesi ini.

## Global Constraints

- Versi aplikasi `1.1.0+2`; database naik versi tanpa menghapus data.
- Produk dan item transaksi memakai `unit` (`pcs`/`liter`); volume liter berupa `quantity_ml` integer.
- Input nominal memberi subtotal persis nominal; input liter memberi `round(harga * ml / 1000)`.
- Item liter memiliki `quantity = 1`; pcs tetap seperti sebelumnya.
- Backup JSON lama diimpor dengan unit default `pcs`.

## Review Focus

- Nominal kecil/berharga tinggi membulatkan volume ml minimal sesuai aturan; uji input nominal Rp10.000.
- Harga tidak habis dibagi volume menghasilkan subtotal nominal tetap utuh; uji harga Rp13.000.
- Baris lama di DB/JSON tanpa field baru terbaca sebagai pcs.
- Banyak penambahan item liter sama mempertahankan jumlah ml dan subtotal eksplisit.
- Edit/hapus item pcs tetap mempengaruhi cart secara normal.

---

### Task 1: Model, kalkulasi cart, dan migrasi

**Files:** `lib/data/models/product_model.dart`, `cart_item_model.dart`, `transaction_item_model.dart`, `lib/providers/cart_provider.dart`, `lib/data/db/database_helper.dart`, `lib/core/constants/db_constants.dart`, `test/cart_liter_test.dart`, `test/database_migration_test.dart`.

- [ ] Tambahkan/benahi test untuk nominal, liter, merge item, checkout, pcs, dan upgrade database v1 berisi record.
- [ ] Jalankan test terkait untuk memastikan gagal pada perilaku yang belum tersedia.
- [ ] Implementasikan `unit`, `quantityMl`, subtotal cart eksplisit, kalkulasi input liter, dan salin seluruh atribut saat checkout.
- [ ] Pastikan upgrade v1 menambahkan kolom unit dan quantity_ml dengan default pcs tanpa menghapus record.
- [ ] Jalankan test terkait hingga lulus.

### Task 2: Form produk dan alur kasir

**Files:** `lib/screens/produk/product_form_screen.dart`, `lib/screens/kasir/kasir_screen.dart`, `lib/screens/kasir/checkout_sheet.dart`; tambah test widget jika pola test memungkinkan.

- [ ] Tambahkan pilihan unit pcs/liter di form produk (default pcs) dan simpan melalui `ProductProvider`.
- [ ] Tambahkan dialog produk liter dengan segmented input nominal/liter, sinkronisasi nilai, validasi, dan pembulatan volume ml.
- [ ] Ketuk item liter di keranjang membuka edit; sembunyikan kontrol +/- untuk item liter; tampilkan volume, bukan `quantity`.
- [ ] Jalankan test dan `flutter analyze` bila test widget tersedia.

### Task 3: Tampilan transaksi, backup, PRD, versi

**Files:** formatter terkait, layar transaksi/checkout, `lib/data/repositories/backup_repository.dart`, `PRD_Kasir_Pemasukan_Pengeluaran.md`, `pubspec.yaml`, test terkait.

- [ ] Tampilkan volume liter dengan format Indonesia (contoh `0,5 L`) pada cart, checkout, serta detail transaksi.
- [ ] Pastikan parser backup menerima JSON lama dan menetapkan unit pcs bila field hilang; tambah test.
- [ ] Perbarui PRD dan versi aplikasi ke `1.1.0+2`.
- [ ] Jalankan `flutter test` seluruh suite dan perbaiki kegagalan relevan.

---

### Task 4: Verifikasi akhir

**Files:** semua file terkait, `pubspec.yaml`, `PRD_Kasir_Pemasukan_Pengeluaran.md`, `test/`

- [ ] Pastikan semua test lulus termasuk `cart_liter_test.dart` dan `database_migration_test.dart`.
- [ ] Verifikasi PRD mencakup semua 8 poin yang diminta.
- [ ] Pastikan `pubspec.yaml` mencantumkan versi `1.1.0+2`.
- [ ] Jalankan `flutter test` dan periksa hasil.
- [ ] Verifikasi UI tampilan liter sebagai "0,5 L" di semua layar.

---

## Execution Plan

1. **Review existing code** - Confirm all changes from previous steps are in place.
2. **Implement remaining UI** - Ensure liter items behave as specified in kasir_screen.dart and checkout_sheet.dart.
3. **Run tests** - Execute `flutter test` to verify all functionality.
4. **Update PRD and version** - Ensure documentation and versioning are correct.
5. **Final verification** - Double-check all requirements are met.