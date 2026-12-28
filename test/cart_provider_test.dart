import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/constants/db_constants.dart';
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
  int callCount = 0;

  @override
  Future<int> insertKasirTransaction({
    required TransactionModel transaction,
    required List<TransactionItemModel> items,
  }) async {
    callCount++;
    lastTransaction = transaction;
    lastItems = List.from(items);
    return callCount;
  }
}

class _FakeCategoryRepository extends CategoryRepository {
  CategoryModel? categoryToReturn = const CategoryModel(
    id: 1,
    name: 'Penjualan',
    type: DbConstants.categoryTypeIncome,
    isDefault: true,
  );

  @override
  Future<CategoryModel?> getCategoryByNameAndType(
    String name,
    String type,
  ) async {
    return categoryToReturn;
  }
}

void main() {
  late _FakeTransactionRepository fakeTxnRepo;
  late _FakeCategoryRepository fakeCatRepo;
  late CartProvider cart;

  const kopi = ProductModel(id: 1, name: 'Kopi Susu', categoryId: 10, price: 15000);
  const roti = ProductModel(id: 2, name: 'Roti Bakar', categoryId: 10, price: 12000);
  const ganjil = ProductModel(id: 3, name: 'Es Teh', categoryId: 10, price: 3333);

  setUp(() {
    fakeTxnRepo = _FakeTransactionRepository();
    fakeCatRepo = _FakeCategoryRepository();
    cart = CartProvider(
      transactionRepo: fakeTxnRepo,
      categoryRepo: fakeCatRepo,
    );
  });

  group('Keranjang dasar', () {
    test('tambah produk, duplikat menaikkan qty, update dan hapus', () {
      cart.addProduct(kopi);
      cart.addProduct(kopi);
      cart.addProduct(roti, quantity: 3);

      expect(cart.items.length, 2);
      expect(cart.totalItemCount, 5);
      expect(cart.subtotal, (15000 * 2) + (12000 * 3));

      cart.updateQuantity(1, 1);
      expect(cart.items.first.quantity, 1);
      expect(cart.subtotal, 15000 + 36000);

      cart.updateQuantity(1, 0);
      expect(cart.items.length, 1);

      cart.removeItem(2);
      expect(cart.isEmpty, isTrue);
      expect(cart.subtotal, 0);
    });

    test('produk tanpa id atau qty <= 0 diabaikan', () {
      const noId = ProductModel(name: 'Tanpa ID', categoryId: 10, price: 5000);
      cart.addProduct(noId);
      cart.addProduct(kopi, quantity: 0);
      cart.addProduct(kopi, quantity: -2);

      expect(cart.isEmpty, isTrue);
    });
  });

  group('Diskon persen & nominal', () {
    test('diskon persen dibulatkan ke Rp terdekat', () {
      cart.addProduct(ganjil); // 3333
      final err = cart.setDiscount(type: DiscountType.percent, value: 10);

      expect(err, isNull);
      // 3333 * 10% = 333.3 -> 333
      expect(cart.discountAmount, 333);
      expect(cart.total, 3000);
    });

    test('diskon persen 100% diizinkan dan total menjadi 0', () {
      cart.addProduct(kopi);
      final err = cart.setDiscount(type: DiscountType.percent, value: 100);

      expect(err, isNull);
      expect(cart.discountAmount, 15000);
      expect(cart.total, 0);
      expect(cart.isPaidEnough(0), isTrue);
    });

    test('diskon persen > 100% atau negatif ditolak', () {
      cart.addProduct(kopi);
      expect(
        cart.setDiscount(type: DiscountType.percent, value: 101),
        isNotNull,
      );
      expect(
        cart.setDiscount(type: DiscountType.percent, value: -5),
        isNotNull,
      );
    });

    test('diskon nominal valid dan batas subtotal', () {
      cart.addProduct(kopi); // 15000
      expect(
        cart.setDiscount(type: DiscountType.nominal, value: 5000),
        isNull,
      );
      expect(cart.discountAmount, 5000);
      expect(cart.total, 10000);

      expect(
        cart.setDiscount(type: DiscountType.nominal, value: 15001),
        isNotNull,
      );
      expect(
        cart.setDiscount(type: DiscountType.nominal, value: -100),
        isNotNull,
      );
    });

    test('hapus item terakhir mereset diskon', () {
      cart.addProduct(kopi);
      cart.setDiscount(type: DiscountType.nominal, value: 5000);
      cart.removeItem(1);

      expect(cart.discountValue, 0);
      expect(cart.discountAmount, 0);
    });
  });

  group('Kembalian & kekurangan bayar', () {
    test('hitung kembalian dan shortfall dengan benar', () {
      cart.addProduct(kopi); // 15000
      expect(cart.calculateChange(20000), 5000);
      expect(cart.isPaidEnough(15000), isTrue);
      expect(cart.isPaidEnough(10000), isFalse);
      expect(cart.calculateShortfall(10000), 5000);
      expect(cart.calculateShortfall(20000), 0);
    });
  });

  group('Checkout', () {
    test('checkout gagal jika keranjang kosong', () async {
      final ok = await cart.checkout(paidAmount: 10000, date: DateTime(2026, 12, 28));
      expect(ok, isFalse);
      expect(fakeTxnRepo.callCount, 0);
    });

    test('checkout gagal jika uang bayar kurang', () async {
      cart.addProduct(kopi);
      final ok = await cart.checkout(paidAmount: 10000, date: DateTime(2026, 12, 28));
      expect(ok, isFalse);
      expect(fakeTxnRepo.callCount, 0);
    });

    test('checkout sukses menyimpan snapshot productName dan mengosongkan keranjang', () async {
      cart.addProduct(kopi, quantity: 2); // 30000
      cart.addProduct(roti, quantity: 1); // 12000 -> subtotal 42000
      cart.setDiscount(type: DiscountType.nominal, value: 2000); // total 40000

      final ok = await cart.checkout(
        paidAmount: 50000,
        date: DateTime(2026, 12, 28),
        notes: '  Meja 3  ',
      );

      expect(ok, isTrue);
      expect(fakeTxnRepo.callCount, 1);

      final txn = fakeTxnRepo.lastTransaction!;
      expect(txn.type, DbConstants.transactionTypeIncome);
      expect(txn.categoryId, 1);
      expect(txn.subtotal, 42000);
      expect(txn.discountAmount, 2000);
      expect(txn.amount, 40000);
      expect(txn.paidAmount, 50000);
      expect(txn.date, '2026-12-28');
      expect(txn.notes, 'Meja 3');
      expect(txn.source, DbConstants.sourceKasir);

      final items = fakeTxnRepo.lastItems!;
      expect(items.length, 2);
      expect(items[0].productName, 'Kopi Susu');
      expect(items[0].quantity, 2);
      expect(items[0].subtotal, 30000);
      expect(items[1].productName, 'Roti Bakar');
      expect(items[1].quantity, 1);
      expect(items[1].subtotal, 12000);

      expect(cart.isEmpty, isTrue);
      expect(cart.discountValue, 0);
    });

    test('checkout gagal jika kategori default Penjualan tidak ditemukan', () async {
      fakeCatRepo.categoryToReturn = null;
      cart.addProduct(kopi);

      final ok = await cart.checkout(paidAmount: 20000, date: DateTime(2026, 12, 28));
      expect(ok, isFalse);
      expect(fakeTxnRepo.callCount, 0);
      expect(cart.errorMessage, contains('Penjualan'));
    });
  });
}
