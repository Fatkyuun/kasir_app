import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/constants/db_constants.dart';
import 'package:kasir_app/data/db/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('upgrades a populated v1 database and preserves its records', () async {
    final dbPath = '${await getDatabasesPath()}/${DbConstants.databaseName}';
    await deleteDatabase(dbPath);

    final oldDb = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            category_id INTEGER NOT NULL,
            price INTEGER NOT NULL,
            created_at TEXT,
            updated_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY,
            type TEXT NOT NULL,
            category_id INTEGER NOT NULL,
            amount INTEGER NOT NULL,
            subtotal INTEGER,
            discount_amount INTEGER DEFAULT 0,
            paid_amount INTEGER,
            date TEXT NOT NULL,
            notes TEXT,
            source TEXT NOT NULL,
            created_at TEXT,
            updated_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE transaction_items (
            id INTEGER PRIMARY KEY,
            transaction_id INTEGER NOT NULL,
            product_id INTEGER,
            product_name TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            unit_price INTEGER NOT NULL,
            subtotal INTEGER NOT NULL
          )
        ''');
        await db.insert('categories', {
          'id': 7,
          'name': 'Minuman',
          'type': 'product',
          'is_default': 1,
        });
        await db.insert('products', {
          'id': 11,
          'name': 'Air',
          'category_id': 7,
          'price': 5000,
        });
        await db.insert('transactions', {
          'id': 13,
          'type': 'income',
          'category_id': 1,
          'amount': 5000,
          'date': '2026-12-31',
          'source': 'kasir',
        });
        await db.insert('transaction_items', {
          'id': 17,
          'transaction_id': 13,
          'product_id': 11,
          'product_name': 'Air',
          'quantity': 1,
          'unit_price': 5000,
          'subtotal': 5000,
        });
      },
    );
    await oldDb.close();

    final db = await DatabaseHelper.instance.database;
    final productRows = await db.query('products', where: 'id = ?', whereArgs: [11]);
    final itemRows = await db.query('transaction_items', where: 'id = ?', whereArgs: [17]);
    final productColumns = await db.rawQuery('PRAGMA table_info(products)');
    final itemColumns = await db.rawQuery('PRAGMA table_info(transaction_items)');

    expect(productRows.single['name'], 'Air');
    expect(productRows.single['unit'], 'pcs');
    expect(itemRows.single['subtotal'], 5000);
    expect(itemRows.single['unit'], 'pcs');
    expect(itemRows.single['quantity'], 1);
    expect(productColumns.map((row) => row['name']), contains('unit'));
    expect(itemColumns.map((row) => row['name']), containsAll(['unit', 'quantity_ml']));

    await db.close();
    await deleteDatabase(dbPath);
  });
}
