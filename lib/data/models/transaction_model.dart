import '../../core/constants/db_constants.dart';

class TransactionModel {
  final int? id;
  final String type;
  final int categoryId;
  final int amount;
  final int? subtotal;
  final int discountAmount;
  final int? paidAmount;
  final String date;
  final String? notes;
  final String source;
  final String? createdAt;
  final String? updatedAt;
  final String? categoryName;

  const TransactionModel({
    this.id,
    required this.type,
    required this.categoryId,
    required this.amount,
    this.subtotal,
    this.discountAmount = 0,
    this.paidAmount,
    required this.date,
    this.notes,
    required this.source,
    this.createdAt,
    this.updatedAt,
    this.categoryName,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map[DbConstants.colId] as int?,
      type: map[DbConstants.colType] as String,
      categoryId: map[DbConstants.colCategoryId] as int,
      amount: map[DbConstants.colAmount] as int,
      subtotal: map[DbConstants.colSubtotal] as int?,
      discountAmount: map[DbConstants.colDiscountAmount] as int? ?? 0,
      paidAmount: map[DbConstants.colPaidAmount] as int?,
      date: map[DbConstants.colDate] as String,
      notes: map[DbConstants.colNotes] as String?,
      source: map[DbConstants.colSource] as String,
      createdAt: map[DbConstants.colCreatedAt] as String?,
      updatedAt: map[DbConstants.colUpdatedAt] as String?,
      categoryName: map['category_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colType: type,
      DbConstants.colCategoryId: categoryId,
      DbConstants.colAmount: amount,
      DbConstants.colSubtotal: subtotal,
      DbConstants.colDiscountAmount: discountAmount,
      DbConstants.colPaidAmount: paidAmount,
      DbConstants.colDate: date,
      DbConstants.colNotes: notes,
      DbConstants.colSource: source,
      DbConstants.colCreatedAt: createdAt,
      DbConstants.colUpdatedAt: updatedAt,
    };
  }

  TransactionModel copyWith({
    int? id,
    String? type,
    int? categoryId,
    int? amount,
    int? subtotal,
    int? discountAmount,
    int? paidAmount,
    String? date,
    String? notes,
    String? source,
    String? createdAt,
    String? updatedAt,
    String? categoryName,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      subtotal: subtotal ?? this.subtotal,
      discountAmount: discountAmount ?? this.discountAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
    );
  }
}
