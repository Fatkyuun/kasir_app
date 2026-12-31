import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/db_constants.dart';
import '../db/database_helper.dart';

class BackupRepository {
  final DatabaseHelper _dbHelper;

  BackupRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<String?> exportTransactionsCsv() async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT t.*, c.name as category_name
      FROM ${DbConstants.tableTransactions} t
      LEFT JOIN ${DbConstants.tableCategories} c ON t.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      ORDER BY t.${DbConstants.colDate} DESC
    ''');

    final buffer = StringBuffer();
    buffer.writeln('ID,Type,Category,Amount,Subtotal,Discount,Paid,Date,Notes,Source');

    for (final m in maps) {
      buffer.writeln(
        '${m[DbConstants.colId]},'
        '"${m[DbConstants.colType]}",'
        '"${m['category_name'] ?? ''}",'
        '${m[DbConstants.colAmount]},'
        '${m[DbConstants.colSubtotal] ?? 0},'
        '${m[DbConstants.colDiscountAmount] ?? 0},'
        '${m[DbConstants.colPaidAmount] ?? 0},'
        '"${m[DbConstants.colDate]}",'
        '"${(m[DbConstants.colNotes] ?? '').toString().replaceAll('"', '""')}",'
        '"${m[DbConstants.colSource]}"',
      );
    }

    final content = buffer.toString();
    final bytes = utf8.encode(content);
    final uri = await FilePicker.saveFile(
      fileName: 'transactions_${DateTime.now().millisecondsSinceEpoch}.csv',
      bytes: Uint8List.fromList(bytes),
      mimeType: 'text/csv',
      dialogTitle: 'Simpan CSV Transaksi',
    );
    return uri?.path;
  }

  Future<String?> exportProductsCsv() async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT p.*, c.name as category_name
      FROM ${DbConstants.tableProducts} p
      LEFT JOIN ${DbConstants.tableCategories} c ON p.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      ORDER BY p.${DbConstants.colName} ASC
    ''');

    final buffer = StringBuffer();
    buffer.writeln('ID,Name,Category,Price,Created');

    for (final m in maps) {
      buffer.writeln(
        '${m[DbConstants.colId]},'
        '"${m[DbConstants.colName].toString().replaceAll('"', '""')}",'
        '"${m['category_name'] ?? ''}",'
        '${m[DbConstants.colPrice]},'
        '"${m[DbConstants.colCreatedAt] ?? ''}"',
      );
    }

    final content = buffer.toString();
    final bytes = utf8.encode(content);
    final uri = await FilePicker.saveFile(
      fileName: 'products_${DateTime.now().millisecondsSinceEpoch}.csv',
      bytes: Uint8List.fromList(bytes),
      mimeType: 'text/csv',
      dialogTitle: 'Simpan CSV Produk',
    );
    return uri?.path;
  }

  Future<String?> exportJsonBackup() async {
    final db = await _dbHelper.database;

    final categories = await db.query(DbConstants.tableCategories);
    final products = await db.query(DbConstants.tableProducts);
    final transactions = await db.query(DbConstants.tableTransactions);
    final transactionItems = await db.query(DbConstants.tableTransactionItems);

    final backupData = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': {
        DbConstants.tableCategories: categories,
        DbConstants.tableProducts: products,
        DbConstants.tableTransactions: transactions,
        DbConstants.tableTransactionItems: transactionItems,
      },
    };

    final jsonString = jsonEncode(backupData);
    final bytes = utf8.encode(jsonString);
    final uri = await FilePicker.saveFile(
      fileName: 'kasir_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      bytes: Uint8List.fromList(bytes),
      mimeType: 'application/json',
      dialogTitle: 'Simpan Backup JSON',
    );
    return uri?.path;
  }

  Future<bool> importJsonBackup(String jsonString) async {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      if (!data.containsKey('tables')) return false;

      final tables = data['tables'] as Map<String, dynamic>;
      
      // Requirement 1: Validate all 4 tables exist and are Lists before deleting any data
      const requiredTables = [
        DbConstants.tableCategories,
        DbConstants.tableProducts,
        DbConstants.tableTransactions,
        DbConstants.tableTransactionItems,
      ];

      for (final tableName in requiredTables) {
        if (!tables.containsKey(tableName)) return false;
        if (tables[tableName] is! List) return false;
      }

      final db = await _dbHelper.database;

      await db.transaction((txn) async {
        // Clear existing data in reverse order of foreign keys
        await txn.delete(DbConstants.tableTransactionItems);
        await txn.delete(DbConstants.tableTransactions);
        await txn.delete(DbConstants.tableProducts);
        await txn.delete(DbConstants.tableCategories);

        // Insert categories
        for (final row in (tables[DbConstants.tableCategories] as List)) {
          await txn.insert(DbConstants.tableCategories, Map<String, dynamic>.from(row));
        }

        // Insert products
        for (final row in (tables[DbConstants.tableProducts] as List)) {
          final product = Map<String, dynamic>.from(row);
          product.putIfAbsent(DbConstants.colUnit, () => 'pcs');
          await txn.insert(DbConstants.tableProducts, product);
        }

        // Insert transactions
        for (final row in (tables[DbConstants.tableTransactions] as List)) {
          await txn.insert(DbConstants.tableTransactions, Map<String, dynamic>.from(row));
        }

        // Insert transaction items
        for (final row in (tables[DbConstants.tableTransactionItems] as List)) {
          final item = Map<String, dynamic>.from(row);
          item.putIfAbsent(DbConstants.colUnit, () => 'pcs');
          item.putIfAbsent(DbConstants.colQuantityMl, () => null);
          await txn.insert(DbConstants.tableTransactionItems, item);
        }
      });

      return true;
    } catch (e) {
      return false;
    }
  }
}
