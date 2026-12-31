import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../db/database_helper.dart';
import '../models/transaction_item_model.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final DatabaseHelper _dbHelper;

  TransactionRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<int> insertKasirTransaction({
    required TransactionModel transaction,
    required List<TransactionItemModel> items,
  }) async {
    final db = await _dbHelper.database;
    final now = Formatters.nowIso();

    return db.transaction((txn) async {
      final txnData = transaction.copyWith(
        createdAt: now,
        updatedAt: now,
      );
      final transactionId = await txn.insert(
        DbConstants.tableTransactions,
        txnData.toMap(),
      );

      final batch = txn.batch();
      for (final item in items) {
        final itemData = item.copyWith(transactionId: transactionId);
        batch.insert(DbConstants.tableTransactionItems, itemData.toMap());
      }
      await batch.commit(noResult: true);

      return transactionId;
    });
  }



  Future<List<TransactionItemModel>> getTransactionItems(int transactionId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableTransactionItems,
      where: '${DbConstants.colTransactionId} = ?',
      whereArgs: [transactionId],
      orderBy: '${DbConstants.colId} ASC',
    );
    return maps.map(TransactionItemModel.fromMap).toList(growable: false);
  }

  Future<List<TransactionModel>> getTransactions({
    DateTime? month,
    String? type,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await _dbHelper.database;

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (month != null) {
      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 1);
      whereClauses.add(
        't.${DbConstants.colDate} >= ? AND t.${DbConstants.colDate} < ?',
      );
      whereArgs.addAll([Formatters.formatDateDb(start), Formatters.formatDateDb(end)]);
    }

    if (type != null && type.isNotEmpty) {
      whereClauses.add('t.${DbConstants.colType} = ?');
      whereArgs.add(type);
    }

    final query = '''
      SELECT t.*, c.name as category_name
      FROM ${DbConstants.tableTransactions} t
      LEFT JOIN ${DbConstants.tableCategories} c ON t.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      ${whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : ''}
      ORDER BY t.${DbConstants.colDate} DESC, t.${DbConstants.colId} DESC
      LIMIT ? OFFSET ?
    ''';

    final maps = await db.rawQuery(query, whereArgs + [limit, offset]);
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<int> getTransactionCount({
    DateTime? month,
    String? type,
  }) async {
    final db = await _dbHelper.database;

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (month != null) {
      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 1);
      whereClauses.add(
        't.${DbConstants.colDate} >= ? AND t.${DbConstants.colDate} < ?',
      );
      whereArgs.addAll([Formatters.formatDateDb(start), Formatters.formatDateDb(end)]);
    }

    if (type != null && type.isNotEmpty) {
      whereClauses.add('t.${DbConstants.colType} = ?');
      whereArgs.add(type);
    }

    final query = '''
      SELECT COUNT(*) as count
      FROM ${DbConstants.tableTransactions} t
      ${whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : ''}
    ''';

    final map = await db.rawQuery(query, whereArgs);
    return map.first['count'] as int;
  }

  Future<int> updateTransaction({
    required int id,
    required DateTime date,
    String? notes,
  }) async {
    final db = await _dbHelper.database;
    final now = Formatters.nowIso();
    final data = {
      DbConstants.colDate: Formatters.formatDateDb(date),
      if (notes != null) DbConstants.colNotes: notes.trim(),
      DbConstants.colUpdatedAt: now,
    };
    return await db.update(
      DbConstants.tableTransactions,
      data,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      DbConstants.tableTransactions,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteTransactionItems(int transactionId) async {
    final db = await _dbHelper.database;
    return await db.delete(
      DbConstants.tableTransactionItems,
      where: '${DbConstants.colTransactionId} = ?',
      whereArgs: [transactionId],
    );
  }

  Future<int> insertManualTransaction(TransactionModel transaction) async {
    final db = await _dbHelper.database;
    final now = Formatters.nowIso();
    final txnData = transaction.copyWith(
      createdAt: now,
      updatedAt: now,
    );
    return await db.insert(DbConstants.tableTransactions, txnData.toMap());
  }
}
