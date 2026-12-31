import '../../core/constants/db_constants.dart';

class ProductModel {
  final int? id;
  final String name;
  final int categoryId;
  final int price;
  final String unit;
  final String? createdAt;
  final String? updatedAt;
  final String? categoryName;

  const ProductModel({
    this.id,
    required this.name,
    required this.categoryId,
    required this.price,
    this.unit = 'pcs',
    this.createdAt,
    this.updatedAt,
    this.categoryName,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map[DbConstants.colId] as int?,
      name: map[DbConstants.colName] as String,
      categoryId: map[DbConstants.colCategoryId] as int,
      price: map[DbConstants.colPrice] as int,
      unit: (map[DbConstants.colUnit] as String?) ?? 'pcs',
      createdAt: map[DbConstants.colCreatedAt] as String?,
      updatedAt: map[DbConstants.colUpdatedAt] as String?,
      categoryName: map['category_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colName: name,
      DbConstants.colCategoryId: categoryId,
      DbConstants.colPrice: price,
      DbConstants.colUnit: unit,
      DbConstants.colCreatedAt: createdAt,
      DbConstants.colUpdatedAt: updatedAt,
    };
  }

  ProductModel copyWith({
    int? id,
    String? name,
    int? categoryId,
    int? price,
    String? unit,
    String? createdAt,
    String? updatedAt,
    String? categoryName,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
    );
  }
}
