class CartItemModel {
  final int productId;
  final String productName;
  final int unitPrice;
  final int quantity;
  final String unit;
  final int? quantityMl;
  final int? explicitSubtotal;

  const CartItemModel({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.unit = 'pcs',
    this.quantityMl,
    this.explicitSubtotal,
  });

  bool get isLiter => unit == 'liter';

  int get subtotal => explicitSubtotal ?? (unitPrice * quantity);

  CartItemModel copyWith({
    int? productId,
    String? productName,
    int? unitPrice,
    int? quantity,
    String? unit,
    int? quantityMl,
    int? explicitSubtotal,
  }) {
    return CartItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      quantityMl: quantityMl ?? this.quantityMl,
      explicitSubtotal: explicitSubtotal ?? this.explicitSubtotal,
    );
  }
}
