# PRD: Aplikasi Kasir & Pembukuan Offline
## Versi 1.1 MVP

---

## 1. OVERVIEW

**Produk:** Aplikasi mobile offline untuk kasir sederhana dan pencatatan pemasukan/pengeluaran bulanan.

**Platform:** Android  
**Framework:** Flutter  
**Target User:** Usaha kecil, warung, toko  
**Scope:** MVP single-user, single-device  
**Timeline:** 4–6 minggu (waktu luang)

---

## 2. TUJUAN & SUCCESS CRITERIA

**Tujuan:**
- Cashier ringan buat transaksi harian tanpa internet
- Catat pemasukan/pengeluaran kategori terstruktur
- Lihat laporan harian/bulanan + grafik sederhana
- Backup data lokal

**Success Criteria:**
- Aplikasi buka tanpa koneksi internet
- Proses kasir dari pilih produk hingga selesai bayar berjalan lancar
- Laporan render dalam < 2 detik
- Data tersimpan lokal di device
- Export CSV/JSON berjalan tanpa error
- Semua input validasi sesuai aturan
- Riwayat transaksi tetap utuh walau produk dihapus

---

## 3. FITUR MVP

### 3.1 Modul Produk (Master Data)
**Daftar Produk**
- Lihat semua produk dengan nama, kategori, harga
- Tombol tambah produk
- Edit & hapus per item

**Tambah/Edit Produk**
- Input: nama, kategori, harga (integer Rp)
- Validasi:
  - Nama tidak boleh kosong & tidak boleh duplikat
  - Harga ≥ 0
- Simpan ke database

**Kategori Produk:**
- Default categories: Makanan, Minuman, Barang Lain
- User bisa tambah kategori baru
- Kategori yang masih dipakai produk tidak boleh dihapus

---

### 3.2 Modul Kasir (POS)

**Proses Kasir:**
1. Pilih produk dari list / search produk
2. Input jumlah, masuk keranjang
3. Di keranjang: lihat qty, bisa edit qty, bisa hapus item
4. Input diskon (persen atau nominal Rp)
5. Lihat total + kembalian
6. Proses pembayaran → transaksi tercatat sebagai pemasukan "Penjualan"

**Keranjang Detail:**
- Tampilkan: produk, harga satuan, qty, subtotal
- Edit qty inline (± button atau numeric field)
- Hapus item dari keranjang
- Real-time update total

**Diskon:**
- Input tipe: persen (%) atau nominal (Rp)
- Jika persen: hitung & bulatkan ke Rp terdekat
- Diskon 100% dibolehkan (total jadi Rp 0 untuk barang gratis/sampel)
- Tampilkan diskon amount sebelum total akhir

**Pembayaran:**
- Input jumlah uang pembeli
- Auto-hitung kembalian
- Tombol selesai disabled jika uang kurang, tampilkan "Uang kurang Rp [selisih]"
- Tombol selesai transaksi
- Konfirmasi sebelum simpan

**Output Transaksi Kasir:**
- Simpan sebagai record pemasukan dengan:
  - Tanggal (hari ini, bisa diubah)
  - Kategori: "Penjualan" (otomatis)
  - Subtotal: total sebelum diskon
  - Diskon amount
  - Amount: total setelah diskon (boleh Rp 0)
  - Paid amount: jumlah uang pembeli
  - Detail item (qty × produk × harga satuan, nama produk snapshot)
  - Catatan (opsional)

---

### 3.3 Modul Pemasukan/Pengeluaran

**Catat Transaksi Manual**

*Pemasukan:*
- Kategori default: Penjualan, Lainnya
- Tanggal (default hari ini, editable)
- Amount (Rp, integer, harus > 0)
- Kategori (dropdown pilih, bisa tambah baru)
- Catatan opsional
- Tombol simpan

*Pengeluaran:*
- Kategori default: Bahan Baku, Listrik/Air, Gaji, Sewa, Lainnya
- Tanggal (default hari ini, editable)
- Amount (Rp, integer, harus > 0)
- Kategori (dropdown pilih, bisa tambah baru)
- Catatan opsional
- Tombol simpan

**Validasi:**
- Amount harus > 0 (transaksi manual tidak boleh Rp 0)
- Kategori tidak boleh kosong
- Tanggal valid

**Edit/Hapus Transaksi:**
- List semua transaksi dengan filter per bulan
- Transaksi manual: boleh edit penuh (tanggal, kategori, amount, catatan)
- Transaksi kasir: hanya boleh edit tanggal & catatan (amount & detail item tidak bisa diubah)
- Tombol hapus dengan konfirmasi
- Hapus transaksi kasir = hapus detail item juga (cascade delete)

---

### 3.4 Modul Laporan

**Laporan Harian**
- Pilih tanggal
- Tampilkan:
  - Total pemasukan hari itu (per kategori)
  - Total pengeluaran hari itu (per kategori)
  - Selisih (pemasukan - pengeluaran)
  - List transaksi detail hari itu

**Laporan Bulanan**
- Pilih bulan/tahun
- Tampilkan:
  - Total pemasukan bulan (per kategori breakdown)
  - Total pengeluaran bulan (per kategori breakdown)
  - Selisih bulanan
  - Statistik:
    - Rata-rata pemasukan/hari
    - Kategori pemasukan teratas
    - Kategori pengeluaran teratas

**Grafik Bulanan**
- Bar chart: X = tanggal 1–31, Y = pemasukan/pengeluaran/selisih per hari
- Toggle: tampilkan pemasukan, pengeluaran, atau keduanya
- Tooltip saat tap bar (show amount)
- Library: fl_chart

---

### 3.5 Modul Backup & Export

**Export Data:**
1. **CSV Export**
   - Transaksi pemasukan (bulan pilihan): tanggal, kategori, amount, catatan
   - Transaksi pengeluaran (bulan pilihan): tanggal, kategori, amount, catatan
   - Format: UTF-8, separator koma, header row
   - Save via dialog "simpan sebagai" atau share menu (Android 11+ scoped storage)

2. **JSON Backup**
   - Dump semua data: categories, products, transactions, transaction_items
   - Format: flat array per tabel
   - Struktur: `{"categories": [...], "products": [...], "transactions": [...], "transaction_items": [...]}`
   - Filename: `backup_YYYYMMDD_HHmmss.json`
   - Save via dialog "simpan sebagai" atau share menu

**Import Data:**
- Tombol impor dari file JSON (dipilih dari file picker)
- Validasi struktur JSON (pastikan semua tabel ada)
- Replace semua data (MVP: tidak ada merge)
- Konfirmasi sebelum import: "Semua data akan diganti. Lanjutkan?"

---

## 4. DATABASE SCHEMA

### Tabel: categories
```
id (INTEGER PRIMARY KEY)
name (TEXT NOT NULL)
type (TEXT NOT NULL) — 'product', 'income', 'expense'
is_default (INTEGER DEFAULT 0) — 1 = kategori bawaan, tidak bisa dihapus
created_at (TEXT)
UNIQUE (name COLLATE NOCASE, type)
```

### Tabel: products
```
id (INTEGER PRIMARY KEY)
name (TEXT NOT NULL UNIQUE COLLATE NOCASE)
category_id (INTEGER FOREIGN KEY → categories.id)
price (INTEGER NOT NULL) — dalam Rp
created_at (TEXT)
updated_at (TEXT)
```

### Tabel: transactions
```
id (INTEGER PRIMARY KEY)
type (TEXT NOT NULL) — 'income' atau 'expense'
category_id (INTEGER FOREIGN KEY → categories.id)
amount (INTEGER NOT NULL) — total akhir dalam Rp (≥ 0)
subtotal (INTEGER) — total sebelum diskon (hanya kasir, NULL untuk manual)
discount_amount (INTEGER DEFAULT 0) — nominal diskon (hanya kasir)
paid_amount (INTEGER) — jumlah uang bayar (hanya kasir, NULL untuk manual)
date (TEXT NOT NULL) — format YYYY-MM-DD
notes (TEXT)
source (TEXT NOT NULL) — 'kasir' atau 'manual'
created_at (TEXT)
updated_at (TEXT)
```

### Tabel: cart_items (temporary, in-memory)
```
product_id (INTEGER)
quantity (INTEGER)
subtotal (INTEGER)
```

### Tabel: transaction_items (detail kasir per transaksi)
```
id (INTEGER PRIMARY KEY)
transaction_id (INTEGER FOREIGN KEY → transactions.id ON DELETE CASCADE)
product_id (INTEGER FOREIGN KEY → products.id ON DELETE SET NULL) — bisa NULL jika produk dihapus
product_name (TEXT NOT NULL) — snapshot nama produk saat transaksi
quantity (INTEGER NOT NULL)
unit_price (INTEGER NOT NULL)
subtotal (INTEGER NOT NULL)
```

---

## 5. TECH STACK

| Aspek | Tool |
|-------|------|
| Framework | Flutter (Dart) |
| Database | sqflite + SQFlite wrapper |
| State Management | Provider |
| Lokalisasi & Format | intl (Rupiah, tanggal) |
| Grafik | fl_chart |
| File Picker | file_picker |
| UI | Material Design 3 (Flutter default) |
| Testing | flutter_test (unit), integration_test |

**Dependency Core:**
```yaml
# Install dengan: flutter pub add <package_name>
sqflite: (versi terbaru)
provider: (versi terbaru)
intl: (versi terbaru)
fl_chart: (versi terbaru)
file_picker: (versi terbaru)
path_provider: (versi terbaru, untuk akses file storage)
```

---

## 6. USER FLOW & SCREEN MAP

### Main Navigation (Bottom Tab Bar)
1. **Kasir** — Proses penjualan
2. **Transaksi** — Catat pemasukan/pengeluaran manual + list semua
3. **Laporan** — Harian/bulanan + grafik
4. **Produk** — Kelola master produk
5. **Backup** — Export/import data

### Screen Detail

**Kasir Flow:**
```
Home/Kasir 
  → Pilih Produk (list/search) 
    → Input Qty 
      → Keranjang (show items, edit qty, hapus) 
        → Input Diskon 
          → Bayar (input uang) 
            → Konfirmasi 
              → Success + Print Receipt (opsional, MVP: skip)
```

**Transaksi Flow:**
```
Transaksi 
  → Toggle Pemasukan/Pengeluaran 
    → Tombol Tambah 
      → Form input (category, amount, date, notes) 
        → Simpan/Batal
  → List transaksi bulan ini 
    → Click edit/delete per item
```

**Laporan Flow:**
```
Laporan 
  → Harian / Bulanan (tab)
    → Harian: datepicker → show total + list transaksi
    → Bulanan: month picker → show statistik + grafik bar
```

---

## 7. VALIDASI & BUSINESS RULES

| Item | Rule |
|------|------|
| Nama Produk | Tidak boleh kosong, tidak boleh duplikat (case-insensitive) |
| Harga Produk | Integer ≥ 0 |
| Quantity | Integer > 0 |
| Diskon Persen | 0–100 (100% dibolehkan), hasil dibulatkan ke Rp |
| Diskon Nominal | ≥ 0, tidak boleh > subtotal |
| Amount Transaksi Manual | Integer > 0 (tidak boleh 0) |
| Amount Transaksi Kasir | Integer ≥ 0 (boleh 0 jika diskon 100%) |
| Uang Pembeli | Harus ≥ total, tombol selesai disabled jika kurang |
| Tanggal | Valid date, default hari ini |
| Kategori | Tidak boleh kosong, bisa custom |
| Edit Transaksi Kasir | Hanya tanggal & catatan, amount & item read-only |
| Hapus Kategori | Tidak boleh jika masih dipakai produk/transaksi |

---

## 8. ROADMAP & FASA

### Fasa 1: Kasir Basic (Minggu 1–2)
- [ ] Setup project Flutter + sqflite
- [ ] DB migration: buat tabel categories, products, transactions, transaction_items
- [ ] Seed default categories
- [ ] Produk: CRUD master data (dengan category picker)
- [ ] Kasir: pilih produk, keranjang, diskon, bayar
- [ ] Simpan transaksi kasir dengan snapshot product_name

### Fasa 2: Pemasukan/Pengeluaran (Minggu 2–3)
- [ ] Form input manual pemasukan/pengeluaran (dengan category picker)
- [ ] Category management screen (tambah, hapus dengan validasi)
- [ ] Edit/hapus transaksi (dengan aturan kasir vs manual)
- [ ] List transaksi per bulan

### Fasa 3: Laporan & Grafik (Minggu 3–4)
- [ ] Laporan harian
- [ ] Laporan bulanan + statistik
- [ ] Bar chart bulanan (fl_chart)

### Fasa 4: Backup & Polish (Minggu 4–5)
- [ ] Export CSV (via dialog simpan/share)
- [ ] Export/import JSON backup (flat structure semua tabel)
- [ ] Error handling & validasi lengkap
- [ ] Testing & bugfix

### Buffer (Minggu 5–6)
- [ ] Optimasi UI/UX
- [ ] Testing di device asli
- [ ] Minor feature requests

---

## 9. DELIVERABLES MVP

1. **Aplikasi APK** — dapat diinstall di Android
2. **Source Code** — terstruktur, documented
3. **Database** — otomatis init di first run
4. **User Documentation** — panduan basic (opsional, v2)
5. **Test Cases** — unit + integration test basic

---

## 10. OUT OF SCOPE (Future)

- Login/multi-user
- Pajak (akan di v2)
- Transaksi berulang (akan di v2)
- Target bulanan (akan di v2)
- Cloud sync
- Receipt printer integration
- PDF export (v2)
- Dashboard widget
- Dark mode (v2)

---

## 11. CATATAN TEKNIS

**Database Initialization:**
- Auto-create tabel di first run dengan migration script
- Aktifkan SQLite foreign key enforcement saat database dibuka:
  ```dart
  onConfigure: (db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }
  ```
- Insert default categories dengan is_default=1:
  - Product: Makanan, Minuman, Barang Lain
  - Income: Penjualan, Lainnya
  - Expense: Bahan Baku, Listrik/Air, Gaji, Sewa, Lainnya

**Performa:**
- Query dengan LIMIT untuk list transaksi (pagination atau infinite scroll)
- Lazy load laporan harian/bulanan
- Chart data compute only on-demand

**Error Handling & Atomicity:**
- Try-catch di semua database operation
- User-friendly error message
- Logging untuk debug (opsional, MVP: basic saja)
- Checkout disimpan dalam satu database transaction: insert transaction + transaction_items harus berhasil bersama
- Import JSON dijalankan dalam satu database transaction: validasi penuh dilakukan sebelum menghapus data lama; replace semua tabel hanya jika seluruh import berhasil; rollback jika terjadi error

**Format:**
- Rupiah: Locale ID ("id_ID")
- Tanggal: "dd/MM/yyyy"
- Chart: use fl_chart BarChart widget

---

### 3.6 Penjualan Produk Berdasarkan Liter

- Produk memiliki satuan `pcs` (default) atau `liter`; harga produk liter adalah harga per liter.
- Saat kasir memilih produk liter, tampilkan dialog dengan mode input Nominal (Rp) atau Liter. Nilai lainnya ikut dihitung otomatis.
- Input nominal menyimpan subtotal persis seperti nominal yang dimasukkan. Volume dikonversi ke integer mililiter (`quantity_ml`) dan dibulatkan ke ml terdekat.
- Input liter menyimpan volume integer mililiter dan subtotal `round(harga_per_liter * quantity_ml / 1000)`.
- Cart item menyimpan subtotal eksplisit; checkout meneruskan subtotal itu tanpa menghitung ulang dari volume.
- Item liter menggunakan `quantity = 1`, tanpa kontrol tambah/kurang; ketuk item untuk edit. Produk yang sama digabung dengan menjumlahkan volume dan subtotal.
- Volume ditampilkan dengan format Indonesia, misalnya `0,5 L`, pada keranjang, checkout, dan detail transaksi.
- Database v2 menambahkan `products.unit`, `transaction_items.unit`, serta `transaction_items.quantity_ml`; migrasi v1 mempertahankan seluruh record dan memberi unit `pcs` pada data lama.
- Backup JSON lama tetap bisa diimpor. Field unit yang tidak ada memakai default `pcs`.

**Test minimum penjualan liter:** Rp10.000 pada harga Rp20.000/liter menghasilkan 500 ml; Rp10.000 pada harga Rp13.000/liter tetap bertotal Rp10.000; migrasi database v1 mempertahankan data; produk pcs tetap normal.

**Status:** Ready untuk development
**Last Updated:** 31 Dec 2026
**Version:** 1.1 MVP Spec
