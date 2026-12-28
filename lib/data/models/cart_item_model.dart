class CartItemModel {
  final int productId;
  final String productName;
  final int unitPrice;
  final int quantity;

  const CartItemModel({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
  });

  int get subtotal => unitPrice * quantity;

  CartItemModel copyWith({
    int? productId,
    String? productName,
    int? unitPrice,
    int? quantity,
  }) {
    return CartItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }
}
