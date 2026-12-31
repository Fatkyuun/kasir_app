import '../../core/constants/db_constants.dart';

class TransactionItemModel {
  final int? id;
  final int? transactionId;
  final int? productId;
  final String productName;
  final int quantity;
  final int? quantityMl;
  final String unit;
  final int unitPrice;
  final int subtotal;

  const TransactionItemModel({
    this.id,
    this.transactionId,
    this.productId,
    required this.productName,
    required this.quantity,
    this.quantityMl,
    this.unit = 'pcs',
    required this.unitPrice,
    required this.subtotal,
  });

  factory TransactionItemModel.fromMap(Map<String, dynamic> map) {
    return TransactionItemModel(
      id: map[DbConstants.colId] as int?,
      transactionId: map[DbConstants.colTransactionId] as int?,
      productId: map[DbConstants.colProductId] as int?,
      productName: map[DbConstants.colProductName] as String,
      quantity: map[DbConstants.colQuantity] as int,
      quantityMl: map[DbConstants.colQuantityMl] as int?,
      unit: (map[DbConstants.colUnit] as String?) ?? 'pcs',
      unitPrice: map[DbConstants.colUnitPrice] as int,
      subtotal: map[DbConstants.colSubtotal] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colTransactionId: transactionId,
      DbConstants.colProductId: productId,
      DbConstants.colProductName: productName,
      DbConstants.colQuantity: quantity,
      DbConstants.colQuantityMl: quantityMl,
      DbConstants.colUnit: unit,
      DbConstants.colUnitPrice: unitPrice,
      DbConstants.colSubtotal: subtotal,
    };
  }

  TransactionItemModel copyWith({
    int? id,
    int? transactionId,
    int? productId,
    String? productName,
    int? quantity,
    int? quantityMl,
    String? unit,
    int? unitPrice,
    int? subtotal,
  }) {
    return TransactionItemModel(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      quantityMl: quantityMl ?? this.quantityMl,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      subtotal: subtotal ?? this.subtotal,
    );
  }
}
