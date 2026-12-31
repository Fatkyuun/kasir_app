import 'package:flutter/foundation.dart';

import '../core/constants/db_constants.dart';
import '../core/utils/formatters.dart';
import '../data/models/cart_item_model.dart';
import '../data/models/product_model.dart';
import '../data/models/transaction_item_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/transaction_repository.dart';

enum DiscountType { percent, nominal }

class CartProvider extends ChangeNotifier {
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;

  CartProvider({
    TransactionRepository? transactionRepo,
    CategoryRepository? categoryRepo,
  })  : _transactionRepo = transactionRepo ?? TransactionRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository();

  final Map<int, CartItemModel> _items = {};
  DiscountType _discountType = DiscountType.nominal;
  int _discountValue = 0;
  bool _isCheckingOut = false;
  String? _errorMessage;

  List<CartItemModel> get items => _items.values.toList()
    ..sort((a, b) => a.productId.compareTo(b.productId));
  DiscountType get discountType => _discountType;
  int get discountValue => _discountValue;
  bool get isCheckingOut => _isCheckingOut;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;

  int get totalItemCount =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal => _items.values.fold(0, (sum, item) => sum + item.subtotal);

  int get discountAmount {
    final sub = subtotal;
    if (sub == 0 || _discountValue <= 0) return 0;
    if (_discountType == DiscountType.percent) {
      final clampedPercent = _discountValue.clamp(0, 100);
      return ((sub * clampedPercent) / 100).round().clamp(0, sub);
    }
    return _discountValue.clamp(0, sub);
  }

  int get total => (subtotal - discountAmount).clamp(0, subtotal);

  static int quantityMlForAmount(int amount, int pricePerLiter) {
    if (amount <= 0 || pricePerLiter <= 0) return 0;
    return (amount * 1000 / pricePerLiter).round();
  }

  static int subtotalForQuantityMl(int quantityMl, int pricePerLiter) =>
      (quantityMl * pricePerLiter / 1000).round();

  void addProduct(ProductModel product, {int quantity = 1}) {
    if (product.id == null || quantity <= 0 || product.unit == 'liter') return;
    final id = product.id!;
    final existing = _items[id];
    if (existing != null) {
      _items[id] = existing.copyWith(
        quantity: existing.quantity + quantity,
        productName: product.name,
        unitPrice: product.price,
      );
    } else {
      _items[id] = CartItemModel(
        productId: id,
        productName: product.name,
        unitPrice: product.price,
        quantity: quantity,
        unit: 'pcs',
      );
    }
    notifyListeners();
  }

  void addLiterProduct(
    ProductModel product, {
    required int quantityMl,
    required int subtotal,
  }) {
    if (product.id == null || product.unit != 'liter' || quantityMl <= 0)
      return;
    final id = product.id!;
    final existing = _items[id];
    if (existing != null) {
      _items[id] = existing.copyWith(
        quantityMl: (existing.quantityMl ?? 0) + quantityMl,
        explicitSubtotal: existing.subtotal + subtotal,
        productName: product.name,
        unitPrice: product.price,
      );
    } else {
      _items[id] = CartItemModel(
        productId: id,
        productName: product.name,
        unitPrice: product.price,
        quantity: 1,
        unit: 'liter',
        quantityMl: quantityMl,
        explicitSubtotal: subtotal,
      );
    }
    notifyListeners();
  }

  void updateLiterProduct(
    int productId, {
    required int quantityMl,
    required int subtotal,
  }) {
    final existing = _items[productId];
    if (existing == null || !existing.isLiter) return;
    if (quantityMl <= 0) {
      _items.remove(productId);
      if (_items.isEmpty) _discountValue = 0;
    } else {
      _items[productId] = existing.copyWith(
        quantity: 1,
        quantityMl: quantityMl,
        explicitSubtotal: subtotal,
      );
    }
    notifyListeners();
  }

  void updateQuantity(int productId, int quantity) {
    final existing = _items[productId];
    if (existing == null || existing.isLiter) return;
    if (quantity <= 0) {
      _items.remove(productId);
      if (_items.isEmpty) _discountValue = 0;
    } else {
      _items[productId] = existing.copyWith(quantity: quantity);
    }
    notifyListeners();
  }

  void removeItem(int productId) {
    _items.remove(productId);
    if (_items.isEmpty) _discountValue = 0;
    notifyListeners();
  }

  String? setDiscount({required DiscountType type, required int value}) {
    if (value < 0) return 'Diskon tidak boleh negatif';
    if (type == DiscountType.percent && value > 100) {
      return 'Diskon persen maksimal 100%';
    }
    if (type == DiscountType.nominal && value > subtotal) {
      return 'Diskon nominal tidak boleh melebihi subtotal';
    }
    _discountType = type;
    _discountValue = value;
    notifyListeners();
    return null;
  }

  void clearCart() {
    _items.clear();
    _discountType = DiscountType.nominal;
    _discountValue = 0;
    _errorMessage = null;
    notifyListeners();
  }

  int calculateChange(int paidAmount) => paidAmount - total;
  bool isPaidEnough(int paidAmount) => paidAmount >= total;

  int calculateShortfall(int paidAmount) {
    final diff = total - paidAmount;
    return diff > 0 ? diff : 0;
  }

  Future<bool> checkout({
    required int paidAmount,
    required DateTime date,
    String? notes,
  }) async {
    _errorMessage = null;
    if (_items.isEmpty) {
      _errorMessage = 'Keranjang masih kosong';
      notifyListeners();
      return false;
    }
    if (!isPaidEnough(paidAmount)) {
      _errorMessage = 'Uang bayar kurang';
      notifyListeners();
      return false;
    }

    _isCheckingOut = true;
    notifyListeners();
    try {
      final penjualanCategory = await _categoryRepo.getCategoryByNameAndType(
        'Penjualan',
        DbConstants.categoryTypeIncome,
      );
      if (penjualanCategory?.id == null) {
        _errorMessage = 'Kategori default "Penjualan" tidak ditemukan';
        return false;
      }
      final trimmedNotes = notes?.trim();
      final txn = TransactionModel(
        type: DbConstants.transactionTypeIncome,
        categoryId: penjualanCategory!.id!,
        amount: total,
        subtotal: subtotal,
        discountAmount: discountAmount,
        paidAmount: paidAmount,
        date: Formatters.formatDateDb(date),
        notes: (trimmedNotes == null || trimmedNotes.isEmpty)
            ? null
            : trimmedNotes,
        source: DbConstants.sourceKasir,
      );
      final txnItems = _items.values
          .map((item) => TransactionItemModel(
                productId: item.productId,
                productName: item.productName,
                quantity: item.quantity,
                quantityMl: item.quantityMl,
                unit: item.unit,
                unitPrice: item.unitPrice,
                subtotal: item.subtotal,
              ))
          .toList(growable: false);
      await _transactionRepo.insertKasirTransaction(
        transaction: txn,
        items: txnItems,
      );
      clearCart();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan transaksi: $e';
      return false;
    } finally {
      _isCheckingOut = false;
      notifyListeners();
    }
  }
}
