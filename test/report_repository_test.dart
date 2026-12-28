import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/constants/db_constants.dart';
import 'package:kasir_app/data/db/database_helper.dart';
import 'package:kasir_app/data/repositories/report_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late ReportRepository repo;
  late DatabaseHelper dbHelper;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    repo = ReportRepository(dbHelper: dbHelper);
    
    // Clear transactions for clean test
    final db = await dbHelper.database;
    await db.delete(DbConstants.tableTransactionItems);
    await db.delete(DbConstants.tableTransactions);
  });

  Future<void> insertTestTransaction({
    required String type,
    required int amount,
    required String date,
    int? categoryId,
  }) async {
    final db = await dbHelper.database;
    
    // Get or create default category
    int catId = categoryId ?? 1;
    if (categoryId == null) {
      final cats = await db.query(
        DbConstants.tableCategories,
        where: '${DbConstants.colType} = ?',
        whereArgs: [type == 'income' ? DbConstants.categoryTypeIncome : DbConstants.categoryTypeExpense],
        limit: 1,
      );
      if (cats.isNotEmpty) {
        catId = cats.first[DbConstants.colId] as int;
      }
    }

    await db.insert(DbConstants.tableTransactions, {
      DbConstants.colType: type,
      DbConstants.colCategoryId: catId,
      DbConstants.colAmount: amount,
      DbConstants.colDate: date,
      DbConstants.colSource: DbConstants.sourceManual,
    });
  }

  group('getDailyTotalsByType', () {
    test('returns {income: 0, expense: 0} when no transactions', () async {
      final result = await repo.getDailyTotalsByType('2026-12-28');
      expect(result, {'income': 0, 'expense': 0});
    });

    test('sums income and expense separately', () async {
      await insertTestTransaction(type: 'income', amount: 30000, date: '2026-12-28');
      await insertTestTransaction(type: 'income', amount: 20000, date: '2026-12-28');
      await insertTestTransaction(type: 'expense', amount: 5000, date: '2026-12-28');

      final result = await repo.getDailyTotalsByType('2026-12-28');
      expect(result['income'], 50000);
      expect(result['expense'], 5000);
    });

    test('filters by exact date', () async {
      await insertTestTransaction(type: 'income', amount: 10000, date: '2026-12-27');
      await insertTestTransaction(type: 'income', amount: 20000, date: '2026-12-28');

      final result = await repo.getDailyTotalsByType('2026-12-28');
      expect(result['income'], 20000);
    });
  });

  group('getMonthlyTotalsByType', () {
    test('sums across month, ignores other months', () async {
      await insertTestTransaction(type: 'income', amount: 20000, date: '2026-12-01');
      await insertTestTransaction(type: 'income', amount: 15000, date: '2026-12-15');
      await insertTestTransaction(type: 'income', amount: 10000, date: '2026-11-30');
      await insertTestTransaction(type: 'expense', amount: 3000, date: '2026-12-20');

      final result = await repo.getMonthlyTotalsByType(2026, 12);
      expect(result['income'], 35000);
      expect(result['expense'], 3000);
    });
  });

  group('getMonthlyDailyBreakdown', () {
    test('returns daily totals keyed by day 1-31', () async {
      await insertTestTransaction(type: 'income', amount: 20000, date: '2026-12-01');
      await insertTestTransaction(type: 'expense', amount: 5000, date: '2026-12-01');
      await insertTestTransaction(type: 'income', amount: 15000, date: '2026-12-02');
      await insertTestTransaction(type: 'expense', amount: 2000, date: '2026-12-15');

      final result = await repo.getMonthlyDailyBreakdown(2026, 12);
      expect(result[1]?['income'], 20000);
      expect(result[1]?['expense'], 5000);
      expect(result[2]?['income'], 15000);
      expect(result[2]?['expense'], 0); // Not present, so 0 by default
      expect(result[15]?['income'], 0);
      expect(result[15]?['expense'], 2000);
    });
  });
}
