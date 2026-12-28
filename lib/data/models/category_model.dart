import '../../core/constants/db_constants.dart';

class CategoryModel {
  final int? id;
  final String name;
  final String type;
  final bool isDefault;
  final String? createdAt;

  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    this.isDefault = false,
    this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map[DbConstants.colId] as int?,
      name: map[DbConstants.colName] as String,
      type: map[DbConstants.colType] as String,
      isDefault: (map[DbConstants.colIsDefault] as int? ?? 0) == 1,
      createdAt: map[DbConstants.colCreatedAt] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colName: name,
      DbConstants.colType: type,
      DbConstants.colIsDefault: isDefault ? 1 : 0,
      DbConstants.colCreatedAt: createdAt,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? type,
    bool? isDefault,
    String? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
