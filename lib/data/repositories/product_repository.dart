import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../db/database_helper.dart';
import '../models/product_model.dart';

class ProductRepository {
  final DatabaseHelper _dbHelper;

  ProductRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<ProductModel>> getAllProducts() async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT p.*, c.${DbConstants.colName} AS category_name
      FROM ${DbConstants.tableProducts} p
      LEFT JOIN ${DbConstants.tableCategories} c
        ON p.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      ORDER BY p.${DbConstants.colName} ASC
    ''');
    return maps.map(ProductModel.fromMap).toList();
  }

  Future<ProductModel?> getProductById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery(
      '''
      SELECT p.*, c.${DbConstants.colName} AS category_name
      FROM ${DbConstants.tableProducts} p
      LEFT JOIN ${DbConstants.tableCategories} c
        ON p.${DbConstants.colCategoryId} = c.${DbConstants.colId}
      WHERE p.${DbConstants.colId} = ?
      LIMIT 1
      ''',
      [id],
    );
    if (maps.isEmpty) return null;
    return ProductModel.fromMap(maps.first);
  }

  Future<bool> existsByName(String name, {int? excludeId}) async {
    final db = await _dbHelper.database;
    final whereClause = excludeId == null
        ? '${DbConstants.colName} = ? COLLATE NOCASE'
        : '${DbConstants.colName} = ? COLLATE NOCASE AND ${DbConstants.colId} != ?';
    final whereArgs =
        excludeId == null ? [name.trim()] : [name.trim(), excludeId];

    final maps = await db.query(
      DbConstants.tableProducts,
      columns: [DbConstants.colId],
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<ProductModel> insertProduct(ProductModel product) async {
    final db = await _dbHelper.database;
    final now = Formatters.nowIso();
    final data = product.copyWith(
      name: product.name.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final id = await db.insert(DbConstants.tableProducts, data.toMap());
    return data.copyWith(id: id);
  }

  Future<int> updateProduct(ProductModel product) async {
    final db = await _dbHelper.database;
    final now = Formatters.nowIso();
    final data = product.copyWith(
      name: product.name.trim(),
      updatedAt: now,
    );
    return db.update(
      DbConstants.tableProducts,
      data.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DbConstants.tableProducts,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }
}
