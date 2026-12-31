import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.databaseName);

    return openDatabase(
      path,
      version: DbConstants.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE ${DbConstants.tableProducts} ADD COLUMN ${DbConstants.colUnit} TEXT NOT NULL DEFAULT 'pcs'",
      );
      await db.execute(
        "ALTER TABLE ${DbConstants.tableTransactionItems} ADD COLUMN ${DbConstants.colQuantityMl} INTEGER",
      );
      await db.execute(
        "ALTER TABLE ${DbConstants.tableTransactionItems} ADD COLUMN ${DbConstants.colUnit} TEXT NOT NULL DEFAULT 'pcs'",
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCategories} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colType} TEXT NOT NULL,
        ${DbConstants.colIsDefault} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colCreatedAt} TEXT,
        UNIQUE (${DbConstants.colName} COLLATE NOCASE, ${DbConstants.colType})
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableProducts} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colName} TEXT NOT NULL UNIQUE COLLATE NOCASE,
        ${DbConstants.colCategoryId} INTEGER NOT NULL,
        ${DbConstants.colPrice} INTEGER NOT NULL,
        ${DbConstants.colUnit} TEXT NOT NULL DEFAULT 'pcs',
        ${DbConstants.colCreatedAt} TEXT,
        ${DbConstants.colUpdatedAt} TEXT,
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories} (${DbConstants.colId})
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTransactions} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colType} TEXT NOT NULL,
        ${DbConstants.colCategoryId} INTEGER NOT NULL,
        ${DbConstants.colAmount} INTEGER NOT NULL,
        ${DbConstants.colSubtotal} INTEGER,
        ${DbConstants.colDiscountAmount} INTEGER DEFAULT 0,
        ${DbConstants.colPaidAmount} INTEGER,
        ${DbConstants.colDate} TEXT NOT NULL,
        ${DbConstants.colNotes} TEXT,
        ${DbConstants.colSource} TEXT NOT NULL,
        ${DbConstants.colCreatedAt} TEXT,
        ${DbConstants.colUpdatedAt} TEXT,
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories} (${DbConstants.colId})
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTransactionItems} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colTransactionId} INTEGER NOT NULL,
        ${DbConstants.colProductId} INTEGER,
        ${DbConstants.colProductName} TEXT NOT NULL,
        ${DbConstants.colQuantity} INTEGER NOT NULL,
        ${DbConstants.colQuantityMl} INTEGER,
        ${DbConstants.colUnit} TEXT NOT NULL DEFAULT 'pcs',
        ${DbConstants.colUnitPrice} INTEGER NOT NULL,
        ${DbConstants.colSubtotal} INTEGER NOT NULL,
        FOREIGN KEY (${DbConstants.colTransactionId})
          REFERENCES ${DbConstants.tableTransactions} (${DbConstants.colId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colProductId})
          REFERENCES ${DbConstants.tableProducts} (${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await _seedDefaultCategories(db);
  }

  Future<void> _seedDefaultCategories(Database db) async {
    final now = Formatters.nowIso();
    final batch = db.batch();

    void insertGroup(List<String> names, String type) {
      for (final name in names) {
        batch.insert(DbConstants.tableCategories, {
          DbConstants.colName: name,
          DbConstants.colType: type,
          DbConstants.colIsDefault: 1,
          DbConstants.colCreatedAt: now,
        });
      }
    }

    insertGroup(
      DbConstants.defaultProductCategories,
      DbConstants.categoryTypeProduct,
    );
    insertGroup(
      DbConstants.defaultIncomeCategories,
      DbConstants.categoryTypeIncome,
    );
    insertGroup(
      DbConstants.defaultExpenseCategories,
      DbConstants.categoryTypeExpense,
    );

    await batch.commit(noResult: true);
  }
}
