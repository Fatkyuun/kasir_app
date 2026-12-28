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

  final List<CartItemModel> _items = [];
  DiscountType _discountType = DiscountType.nominal;
  int _discountValue = 0;
  bool _isCheckingOut = false;
  String? _errorMessage;

  List<CartItemModel> get items => List.unmodifiable(_items);
  DiscountType get discountType => _discountType;
  int get discountValue => _discountValue;
  bool get isCheckingOut => _isCheckingOut;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;

  int get totalItemCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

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

  void addProduct(ProductModel product, {int quantity = 1}) {
    if (product.id == null || quantity <= 0) return;

    final idx = _items.indexWhere((e) => e.productId == product.id);
    if (idx >= 0) {
      final current = _items[idx];
      _items[idx] = current.copyWith(
        quantity: current.quantity + quantity,
        productName: product.name,
        unitPrice: product.price,
      );
    } else {
      _items.add(
        CartItemModel(
          productId: product.id!,
          productName: product.name,
          unitPrice: product.price,
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(int productId, int quantity) {
    final idx = _items.indexWhere((e) => e.productId == productId);
    if (idx < 0) return;

    if (quantity <= 0) {
      _items.removeAt(idx);
    } else {
      _items[idx] = _items[idx].copyWith(quantity: quantity);
    }
    notifyListeners();
  }

  void removeItem(int productId) {
    _items.removeWhere((e) => e.productId == productId);
    if (_items.isEmpty) {
      _discountValue = 0;
    }
    notifyListeners();
  }

  String? setDiscount({
    required DiscountType type,
    required int value,
  }) {
    if (value < 0) {
      return 'Diskon tidak boleh negatif';
    }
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

      final txnItems = _items
          .map(
            (item) => TransactionItemModel(
              productId: item.productId,
              productName: item.productName,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
              subtotal: item.subtotal,
            ),
          )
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
