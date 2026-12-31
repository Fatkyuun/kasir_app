import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/constants/db_constants.dart';
import 'package:kasir_app/core/utils/formatters.dart';
import 'package:kasir_app/data/models/category_model.dart';
import 'package:kasir_app/data/models/product_model.dart';
import 'package:kasir_app/data/models/transaction_item_model.dart';
import 'package:kasir_app/data/models/transaction_model.dart';
import 'package:kasir_app/data/repositories/category_repository.dart';
import 'package:kasir_app/data/repositories/transaction_repository.dart';
import 'package:kasir_app/providers/cart_provider.dart';

class _FakeTransactionRepository extends TransactionRepository {
  TransactionModel? lastTransaction;
  List<TransactionItemModel>? lastItems;

  @override
  Future<int> insertKasirTransaction({
    required TransactionModel transaction,
    required List<TransactionItemModel> items,
  }) async {
    lastTransaction = transaction;
    lastItems = List.from(items);
    return 1;
  }
}

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<CategoryModel?> getCategoryByNameAndType(
    String name,
    String type,
  ) async {
    return const CategoryModel(
      id: 1,
      name: 'Penjualan',
      type: DbConstants.categoryTypeIncome,
      isDefault: true,
    );
  }
}

void main() {
  const bensin20k = ProductModel(
    id: 10,
    name: 'Bensin Pertamax',
    categoryId: 1,
    price: 20000,
    unit: 'liter',
  );
  const bensin13k = ProductModel(
    id: 11,
    name: 'Bensin Premium',
    categoryId: 1,
    price: 13000,
    unit: 'liter',
  );
  const kopi = ProductModel(
    id: 12,
    name: 'Kopi',
    categoryId: 1,
    price: 15000,
  );

  late _FakeTransactionRepository txnRepo;
  late CartProvider cart;

  setUp(() {
    txnRepo = _FakeTransactionRepository();
    cart = CartProvider(
      transactionRepo: txnRepo,
      categoryRepo: _FakeCategoryRepository(),
    );
  });

  group('Produk liter', () {
    test('quantityMlForAmount membulatkan ml dari nominal', () {
      expect(CartProvider.quantityMlForAmount(10000, 20000), 500);
      expect(CartProvider.quantityMlForAmount(10000, 13000), 769);
    });

    test('Rp10.000 pada harga Rp20.000/liter menghasilkan 500 ml', () {
      final ml = CartProvider.quantityMlForAmount(10000, bensin20k.price);
      cart.addLiterProduct(bensin20k, quantityMl: ml, subtotal: 10000);

      expect(cart.items.single.unit, 'liter');
      expect(cart.items.single.quantity, 1);
      expect(cart.items.single.quantityMl, 500);
      expect(cart.items.single.subtotal, 10000);
      expect(cart.totalItemCount, 1);
      expect(cart.subtotal, 10000);
      expect(Formatters.formatLiter(500), '0,5 L');
    });

    test('input liter menghitung subtotal dengan pembulatan ke rupiah', () {
      expect(CartProvider.subtotalForQuantityMl(500, 20000), 10000);
      expect(CartProvider.subtotalForQuantityMl(769, 13000), 9997);
    });

    test('Rp10.000 pada harga Rp13.000/liter tetap bertotal Rp10.000', () {
      final ml = CartProvider.quantityMlForAmount(10000, bensin13k.price);
      cart.addLiterProduct(bensin13k, quantityMl: ml, subtotal: 10000);

      expect(cart.items.single.quantityMl, 769);
      expect(cart.items.single.subtotal, 10000);
      expect(cart.subtotal, 10000);
      expect(cart.total, 10000);
    });

    test('produk liter yang sama ditambahkan lagi menggabungkan ml dan subtotal', () {
      cart.addLiterProduct(bensin20k, quantityMl: 500, subtotal: 10000);
      cart.addLiterProduct(bensin20k, quantityMl: 250, subtotal: 5000);

      expect(cart.items.length, 1);
      expect(cart.items.single.quantity, 1);
      expect(cart.items.single.quantityMl, 750);
      expect(cart.items.single.subtotal, 15000);
      expect(cart.totalItemCount, 1);
      expect(Formatters.formatLiter(750), '0,75 L');
    });

    test('update liter mengganti volume dan subtotal tanpa tombol +/-', () {
      cart.addLiterProduct(bensin20k, quantityMl: 500, subtotal: 10000);
      cart.updateLiterProduct(
        bensin20k.id!,
        quantityMl: 1000,
        subtotal: 20000,
      );

      expect(cart.items.single.quantityMl, 1000);
      expect(cart.items.single.subtotal, 20000);
      expect(cart.totalItemCount, 1);
      expect(Formatters.formatLiter(1000), '1 L');
    });

    test('checkout menyimpan quantity=1, quantity_ml, unit=liter, subtotal persis', () async {
      cart.addProduct(kopi, quantity: 2);
      cart.addLiterProduct(bensin13k, quantityMl: 770, subtotal: 10000);
      cart.setDiscount(type: DiscountType.nominal, value: 5000);

      final ok = await cart.checkout(
        paidAmount: 50000,
        date: DateTime(2026, 12, 31),
      );

      expect(ok, isTrue);
      expect(txnRepo.lastTransaction!.subtotal, 40000);
      expect(txnRepo.lastTransaction!.discountAmount, 5000);
      expect(txnRepo.lastTransaction!.amount, 35000);

      final literItem = txnRepo.lastItems!.last;
      expect(literItem.quantity, 1);
      expect(literItem.quantityMl, 770);
      expect(literItem.unit, 'liter');
      expect(literItem.unitPrice, 13000);
      expect(literItem.subtotal, 10000);

      final pcsItem = txnRepo.lastItems!.first;
      expect(pcsItem.quantity, 2);
      expect(pcsItem.quantityMl, isNull);
      expect(pcsItem.unit, 'pcs');
    });
  });
}
