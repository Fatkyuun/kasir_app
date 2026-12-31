class DbConstants {
  DbConstants._();

  static const String databaseName = 'kasir_app.db';
  static const int databaseVersion = 2;

  // Table names
  static const String tableCategories = 'categories';
  static const String tableProducts = 'products';
  static const String tableTransactions = 'transactions';
  static const String tableTransactionItems = 'transaction_items';

  // Common columns
  static const String colId = 'id';
  static const String colCreatedAt = 'created_at';
  static const String colUpdatedAt = 'updated_at';

  // Categories columns
  static const String colName = 'name';
  static const String colType = 'type';
  static const String colIsDefault = 'is_default';

  // Products columns
  static const String colCategoryId = 'category_id';
  static const String colPrice = 'price';
  static const String colUnit = 'unit';

  // Transactions columns
  static const String colAmount = 'amount';
  static const String colSubtotal = 'subtotal';
  static const String colDiscountAmount = 'discount_amount';
  static const String colPaidAmount = 'paid_amount';
  static const String colDate = 'date';
  static const String colNotes = 'notes';
  static const String colSource = 'source';

  // Transaction items columns
  static const String colTransactionId = 'transaction_id';
  static const String colProductId = 'product_id';
  static const String colProductName = 'product_name';
  static const String colQuantity = 'quantity';
  static const String colUnitPrice = 'unit_price';
  static const String colQuantityMl = 'quantity_ml';

  // Category types
  static const String categoryTypeProduct = 'product';
  static const String categoryTypeIncome = 'income';
  static const String categoryTypeExpense = 'expense';

  // Transaction types
  static const String transactionTypeIncome = 'income';
  static const String transactionTypeExpense = 'expense';

  // Transaction sources
  static const String sourceKasir = 'kasir';
  static const String sourceManual = 'manual';

  // Default categories
  static const List<String> defaultProductCategories = [
    'Makanan',
    'Minuman',
    'Barang Lain',
  ];

  static const List<String> defaultIncomeCategories = [
    'Penjualan',
    'Lainnya',
  ];

  static const List<String> defaultExpenseCategories = [
    'Bahan Baku',
    'Listrik/Air',
    'Gaji',
    'Sewa',
    'Lainnya',
  ];
}
