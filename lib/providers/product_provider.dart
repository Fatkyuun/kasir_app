import 'package:flutter/foundation.dart';

import '../core/constants/db_constants.dart';
import '../data/models/category_model.dart';
import '../data/models/product_model.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/product_repository.dart';

class ProductProvider extends ChangeNotifier {
  final ProductRepository _productRepo;
  final CategoryRepository _categoryRepo;

  ProductProvider({
    ProductRepository? productRepo,
    CategoryRepository? categoryRepo,
  })  : _productRepo = productRepo ?? ProductRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository();

  List<ProductModel> _products = [];
  List<CategoryModel> _categories = [];
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  List<ProductModel> get allProducts => List.unmodifiable(_products);
  List<ProductModel> get products {
    if (_searchQuery.trim().isEmpty) {
      return List.unmodifiable(_products);
    }
    final q = _searchQuery.trim().toLowerCase();
    return _products
        .where((p) => p.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _productRepo.getAllProducts(),
        _categoryRepo.getCategoriesByType(DbConstants.categoryTypeProduct),
      ]);
      _products = results[0] as List<ProductModel>;
      _categories = results[1] as List<CategoryModel>;
    } catch (e) {
      _errorMessage = 'Gagal memuat data produk: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> validateProductInput({
    required String name,
    required int? price,
    required int? categoryId,
    int? excludeId,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'Nama produk tidak boleh kosong';
    }
    if (categoryId == null) {
      return 'Kategori tidak boleh kosong';
    }
    if (price == null || price < 0) {
      return 'Harga harus berupa angka >= 0';
    }
    final duplicate = await _productRepo.existsByName(
      trimmed,
      excludeId: excludeId,
    );
    if (duplicate) {
      return 'Nama produk sudah digunakan';
    }
    return null;
  }

  Future<bool> saveProduct({
    int? id,
    required String name,
    required int categoryId,
    required int price,
    String unit = 'pcs',
  }) async {
    _errorMessage = null;
    try {
      final validationError = await validateProductInput(
        name: name,
        price: price,
        categoryId: categoryId,
        excludeId: id,
      );
      if (validationError != null) {
        _errorMessage = validationError;
        notifyListeners();
        return false;
      }
      final normalizedUnit = unit == 'liter' ? 'liter' : 'pcs';
      if (id == null) {
        await _productRepo.insertProduct(
          ProductModel(
            name: name.trim(),
            categoryId: categoryId,
            price: price,
            unit: normalizedUnit,
          ),
        );
      } else {
        final existing = await _productRepo.getProductById(id);
        await _productRepo.updateProduct(
          ProductModel(
            id: id,
            name: name.trim(),
            categoryId: categoryId,
            price: price,
            unit: normalizedUnit,
            createdAt: existing?.createdAt,
          ),
        );
      }
      _products = await _productRepo.getAllProducts();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan produk: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    _errorMessage = null;
    try {
      await _productRepo.deleteProduct(id);
      _products = await _productRepo.getAllProducts();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus produk: $e';
      notifyListeners();
      return false;
    }
  }

  Future<CategoryModel?> addQuickCategory(String name) async {
    _errorMessage = null;
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Nama kategori tidak boleh kosong';
      notifyListeners();
      return null;
    }

    try {
      final exists = await _categoryRepo.existsByNameAndType(
        trimmed,
        DbConstants.categoryTypeProduct,
      );
      if (exists) {
        _errorMessage = 'Kategori "$trimmed" sudah ada';
        notifyListeners();
        return null;
      }

      final created = await _categoryRepo.insertCategory(
        name: trimmed,
        type: DbConstants.categoryTypeProduct,
      );
      _categories = await _categoryRepo.getCategoriesByType(
        DbConstants.categoryTypeProduct,
      );
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = 'Gagal menambah kategori: $e';
      notifyListeners();
      return null;
    }
  }
}
