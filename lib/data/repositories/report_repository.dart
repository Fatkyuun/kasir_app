import '../../core/constants/db_constants.dart';
import '../db/database_helper.dart';

class ReportRepository {
  final DatabaseHelper _dbHelper;

  ReportRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Map<String, int>> getDailyTotalsByType(String date) async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT ${DbConstants.colType}, SUM(${DbConstants.colAmount}) as total
      FROM ${DbConstants.tableTransactions}
      WHERE ${DbConstants.colDate} = ?
      GROUP BY ${DbConstants.colType}
    ''', [date]);

    final result = {'income': 0, 'expense': 0};
    for (final m in maps) {
      result[m[DbConstants.colType] as String] = m['total'] as int;
    }
    return result;
  }

  Future<Map<String, Map<String, int>>> getDailyByCategory(String date) async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT t.${DbConstants.colType}, c.${DbConstants.colName} as category_name, 
             SUM(t.${DbConstants.colAmount}) as total
      FROM ${DbConstants.tableTransactions} t
      LEFT JOIN ${DbConstants.tableCategories} c ON t.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      WHERE t.${DbConstants.colDate} = ?
      GROUP BY t.${DbConstants.colType}, t.${DbConstants.colCategoryId}
    ''', [date]);

    final result = <String, Map<String, int>>{
      'income': {},
      'expense': {},
    };

    for (final m in maps) {
      final type = m[DbConstants.colType] as String;
      final category = m['category_name'] as String? ?? 'Tanpa Kategori';
      final total = m['total'] as int;
      result[type]![category] = total;
    }

    return result;
  }

  Future<Map<String, int>> getMonthlyTotalsByType(int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = '$year-${month.toString().padLeft(2, '0')}-01';
    final endDate = '$year-${month.toString().padLeft(2, '0')}-31';

    final maps = await db.rawQuery('''
      SELECT ${DbConstants.colType}, SUM(${DbConstants.colAmount}) as total
      FROM ${DbConstants.tableTransactions}
      WHERE ${DbConstants.colDate} BETWEEN ? AND ?
      GROUP BY ${DbConstants.colType}
    ''', [startDate, endDate]);

    final result = {'income': 0, 'expense': 0};
    for (final m in maps) {
      result[m[DbConstants.colType] as String] = m['total'] as int;
    }
    return result;
  }

  Future<Map<String, Map<String, int>>> getMonthlyByCategory(
      int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = '$year-${month.toString().padLeft(2, '0')}-01';
    final endDate = '$year-${month.toString().padLeft(2, '0')}-31';

    final maps = await db.rawQuery('''
      SELECT t.${DbConstants.colType}, c.${DbConstants.colName} as category_name,
             SUM(t.${DbConstants.colAmount}) as total
      FROM ${DbConstants.tableTransactions} t
      LEFT JOIN ${DbConstants.tableCategories} c ON t.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      WHERE t.${DbConstants.colDate} BETWEEN ? AND ?
      GROUP BY t.${DbConstants.colType}, t.${DbConstants.colCategoryId}
    ''', [startDate, endDate]);

    final result = <String, Map<String, int>>{
      'income': {},
      'expense': {},
    };

    for (final m in maps) {
      final type = m[DbConstants.colType] as String;
      final category = m['category_name'] as String? ?? 'Tanpa Kategori';
      final total = m['total'] as int;
      result[type]![category] = total;
    }

    return result;
  }

  Future<Map<int, Map<String, int>>> getMonthlyDailyBreakdown(
      int year, int month) async {
    final db = await _dbHelper.database;
    final startDate = '$year-${month.toString().padLeft(2, '0')}-01';
    final endDate = '$year-${month.toString().padLeft(2, '0')}-31';

    final maps = await db.rawQuery('''
      SELECT ${DbConstants.colDate}, ${DbConstants.colType}, 
             SUM(${DbConstants.colAmount}) as total
      FROM ${DbConstants.tableTransactions}
      WHERE ${DbConstants.colDate} BETWEEN ? AND ?
      GROUP BY ${DbConstants.colDate}, ${DbConstants.colType}
    ''', [startDate, endDate]);

    final result = <int, Map<String, int>>{};

    for (final m in maps) {
      final dateStr = m[DbConstants.colDate] as String;
      final day = int.parse(dateStr.split('-')[2]);
      final type = m[DbConstants.colType] as String;
      final total = m['total'] as int;

      result[day] ??= {'income': 0, 'expense': 0};
      result[day]![type] = total;
    }

    return result;
  }
}
