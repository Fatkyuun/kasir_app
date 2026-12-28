import 'package:flutter/foundation.dart';

import '../../core/constants/db_constants.dart';
import '../data/models/category_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/transaction_repository.dart';

enum TransactionFilter { all, income, expense }

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;

  TransactionProvider({
    TransactionRepository? transactionRepo,
    CategoryRepository? categoryRepo,
  })  : _transactionRepo = transactionRepo ?? TransactionRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository();

  List<TransactionModel> _transactions = [];
  List<CategoryModel> _incomeCategories = [];
  List<CategoryModel> _expenseCategories = [];
  TransactionFilter _filter = TransactionFilter.all;
  DateTime? _selectedMonth;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasMore = true;

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<CategoryModel> get incomeCategories => List.unmodifiable(_incomeCategories);
  List<CategoryModel> get expenseCategories => List.unmodifiable(_expenseCategories);
  TransactionFilter get filter => _filter;
  DateTime? get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _hasMore;

  void setFilter(TransactionFilter newFilter) {
    if (_filter == newFilter) return;
    _filter = newFilter;
    _transactions.clear();
    _hasMore = true;
    notifyListeners();
    loadInitialData();
  }

  void setMonth(DateTime? month) {
    if (_selectedMonth?.year == month?.year &&
        _selectedMonth?.month == month?.month) {
      return;
    }
    _selectedMonth = month;
    _transactions.clear();
    _hasMore = true;
    notifyListeners();
    loadInitialData();
  }

  Future<void> loadInitialData() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await loadCategories();
      _transactions = await _transactionRepo.getTransactions(
        month: _selectedMonth,
        type: _filter == TransactionFilter.all
            ? null
            : (_filter == TransactionFilter.income
                ? DbConstants.transactionTypeIncome
                : DbConstants.transactionTypeExpense),
        limit: 50,
        offset: 0,
      );
      final count = await _transactionRepo.getTransactionCount(
        month: _selectedMonth,
        type: _filter == TransactionFilter.all
            ? null
            : (_filter == TransactionFilter.income
                ? DbConstants.transactionTypeIncome
                : DbConstants.transactionTypeExpense),
      );
      _hasMore = _transactions.length < count;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    notifyListeners();

    try {
      final more = await _transactionRepo.getTransactions(
        month: _selectedMonth,
        type: _filter == TransactionFilter.all
            ? null
            : (_filter == TransactionFilter.income
                ? DbConstants.transactionTypeIncome
                : DbConstants.transactionTypeExpense),
        limit: 50,
        offset: _transactions.length,
      );
      _transactions.addAll(more);
      final count = await _transactionRepo.getTransactionCount(
        month: _selectedMonth,
        type: _filter == TransactionFilter.all
            ? null
            : (_filter == TransactionFilter.income
                ? DbConstants.transactionTypeIncome
                : DbConstants.transactionTypeExpense),
      );
      _hasMore = _transactions.length < count;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCategories() async {
    try {
      _incomeCategories = await _categoryRepo.getCategoriesByType(
        DbConstants.categoryTypeIncome,
      );
      _expenseCategories = await _categoryRepo.getCategoriesByType(
        DbConstants.categoryTypeExpense,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> addManualTransaction({
    required String type,
    required int categoryId,
    required int amount,
    required DateTime date,
    String? notes,
  }) async {
    try {
      final txn = TransactionModel(
        type: type,
        categoryId: categoryId,
        amount: amount,
        date: type == DbConstants.transactionTypeIncome
            ? '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'
            : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        notes: notes?.trim().isNotEmpty == true ? notes!.trim() : null,
        source: DbConstants.sourceManual,
      );

      await _transactionRepo.insertManualTransaction(txn);
      await loadInitialData();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction({
    required int id,
    required DateTime date,
    String? notes,
  }) async {
    try {
      await _transactionRepo.updateTransaction(
        id: id,
        date: date,
        notes: notes,
      );
      await loadInitialData();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(int id) async {
    try {
      await _transactionRepo.deleteTransactionItems(id);
      await _transactionRepo.deleteTransaction(id);
      await loadInitialData();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
