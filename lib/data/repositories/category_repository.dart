import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../db/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper;

  CategoryRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<CategoryModel>> getCategoriesByType(String type) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableCategories,
      where: '${DbConstants.colType} = ?',
      whereArgs: [type],
      orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
    );
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> getCategoryByNameAndType(
    String name,
    String type,
  ) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableCategories,
      where: '${DbConstants.colName} = ? COLLATE NOCASE AND ${DbConstants.colType} = ?',
      whereArgs: [name.trim(), type],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CategoryModel.fromMap(maps.first);
  }

  Future<bool> existsByNameAndType(String name, String type) async {
    final existing = await getCategoryByNameAndType(name, type);
    return existing != null;
  }

  Future<CategoryModel> insertCategory({
    required String name,
    required String type,
  }) async {
    final db = await _dbHelper.database;
    final trimmedName = name.trim();
    final now = Formatters.nowIso();

    final category = CategoryModel(
      name: trimmedName,
      type: type,
      isDefault: false,
      createdAt: now,
    );

    final id = await db.insert(DbConstants.tableCategories, category.toMap());
    return category.copyWith(id: id);
  }
}
