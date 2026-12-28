import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'package:kasir_app/core/constants/db_constants.dart';
import 'package:kasir_app/core/utils/formatters.dart';
import 'package:kasir_app/data/models/category_model.dart';
import 'package:kasir_app/data/models/transaction_model.dart';
import 'package:kasir_app/data/repositories/category_repository.dart';
import 'package:kasir_app/data/repositories/report_repository.dart';
import 'package:kasir_app/data/repositories/transaction_repository.dart';
import 'package:kasir_app/main.dart';
import 'package:kasir_app/providers/cart_provider.dart';
import 'package:kasir_app/providers/product_provider.dart';
import 'package:kasir_app/providers/report_provider.dart';
import 'package:kasir_app/providers/transaction_provider.dart';
import 'package:kasir_app/screens/home_screen.dart';

class _TransactionStore {
  final List<TransactionModel> transactions = [];
}

class _FakeCategoryRepository extends CategoryRepository {
  static const _categories = [
    CategoryModel(
      id: 1,
      name: 'Penjualan',
      type: DbConstants.categoryTypeIncome,
      isDefault: true,
    ),
    CategoryModel(
      id: 2,
      name: 'Bahan Baku',
      type: DbConstants.categoryTypeExpense,
      isDefault: true,
    ),
  ];

  @override
  Future<List<CategoryModel>> getCategoriesByType(String type) async {
    return _categories.where((category) => category.type == type).toList();
  }
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(this._store);

  final _TransactionStore _store;

  List<TransactionModel> _filter({DateTime? month, String? type}) {
    return _store.transactions.where((transaction) {
      if (type != null && transaction.type != type) return false;
      if (month != null) {
        final prefix =
            '${month.year}-${month.month.toString().padLeft(2, '0')}';
        if (!transaction.date.startsWith(prefix)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<int> insertManualTransaction(TransactionModel transaction) async {
    final id = _store.transactions.length + 1;
    _store.transactions.add(transaction.copyWith(id: id));
    return id;
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    DateTime? month,
    String? type,
    int limit = 50,
    int offset = 0,
  }) async {
    return _filter(month: month, type: type).skip(offset).take(limit).toList();
  }

  @override
  Future<int> getTransactionCount({DateTime? month, String? type}) async {
    return _filter(month: month, type: type).length;
  }
}

class _FakeReportRepository extends ReportRepository {
  _FakeReportRepository(this._store);

  final _TransactionStore _store;

  List<TransactionModel> _forMonth(int year, int month) {
    final prefix = '$year-${month.toString().padLeft(2, '0')}';
    return _store.transactions
        .where((transaction) => transaction.date.startsWith(prefix))
        .toList();
  }

  @override
  Future<Map<String, int>> getDailyTotalsByType(String date) async {
    final totals = {'income': 0, 'expense': 0};
    for (final transaction
        in _store.transactions.where((item) => item.date == date)) {
      totals[transaction.type] =
          (totals[transaction.type] ?? 0) + transaction.amount;
    }
    return totals;
  }

  @override
  Future<Map<String, Map<String, int>>> getDailyByCategory(String date) async {
    final result = <String, Map<String, int>>{'income': {}, 'expense': {}};
    for (final transaction
        in _store.transactions.where((item) => item.date == date)) {
      final category = transaction.categoryId == 1 ? 'Penjualan' : 'Bahan Baku';
      final categories = result[transaction.type]!;
      categories[category] = (categories[category] ?? 0) + transaction.amount;
    }
    return result;
  }

  @override
  Future<Map<String, int>> getMonthlyTotalsByType(int year, int month) async {
    final totals = {'income': 0, 'expense': 0};
    for (final transaction in _forMonth(year, month)) {
      totals[transaction.type] =
          (totals[transaction.type] ?? 0) + transaction.amount;
    }
    return totals;
  }

  @override
  Future<Map<String, Map<String, int>>> getMonthlyByCategory(
    int year,
    int month,
  ) async {
    final result = <String, Map<String, int>>{'income': {}, 'expense': {}};
    for (final transaction in _forMonth(year, month)) {
      final category = transaction.categoryId == 1 ? 'Penjualan' : 'Bahan Baku';
      final categories = result[transaction.type]!;
      categories[category] = (categories[category] ?? 0) + transaction.amount;
    }
    return result;
  }

  @override
  Future<Map<int, Map<String, int>>> getMonthlyDailyBreakdown(
    int year,
    int month,
  ) async {
    final result = <int, Map<String, int>>{};
    for (final transaction in _forMonth(year, month)) {
      final day = int.parse(transaction.date.split('-')[2]);
      final entry = result.putIfAbsent(
        day,
        () => {'income': 0, 'expense': 0},
      );
      entry[transaction.type] =
          (entry[transaction.type] ?? 0) + transaction.amount;
    }
    return result;
  }
}

Widget _buildTestApp({
  required ReportProvider reportProvider,
  required TransactionProvider transactionProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ProductProvider()),
      ChangeNotifierProvider(create: (_) => CartProvider()),
      ChangeNotifierProvider.value(value: transactionProvider),
      ChangeNotifierProvider.value(value: reportProvider),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

Future<void> _tapNavigation(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('App smoke test renders HomeScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const KasirApp());
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('memuat laporan harian dan bulanan saat layar pertama dibuat',
      (WidgetTester tester) async {
    final store = _TransactionStore();
    store.transactions.add(
      TransactionModel(
        id: 1,
        type: DbConstants.transactionTypeIncome,
        categoryId: 1,
        amount: 25000,
        date: Formatters.formatDateDb(DateTime.now()),
        source: DbConstants.sourceManual,
      ),
    );
    final categories = _FakeCategoryRepository();
    final reportProvider = ReportProvider(
      repository: _FakeReportRepository(store),
    );
    final transactionProvider = TransactionProvider(
      transactionRepo: _FakeTransactionRepository(store),
      categoryRepo: categories,
    );

    await tester.pumpWidget(
      _buildTestApp(
        reportProvider: reportProvider,
        transactionProvider: transactionProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(reportProvider.dailyTotals['income'], 25000);
    expect(reportProvider.monthlyTotals['income'], 25000);
  });

  testWidgets('tambah transaksi lalu buka Laporan memperbarui total harian',
      (WidgetTester tester) async {
    final store = _TransactionStore();
    final categories = _FakeCategoryRepository();
    final reportProvider = ReportProvider(
      repository: _FakeReportRepository(store),
    );
    final transactionProvider = TransactionProvider(
      transactionRepo: _FakeTransactionRepository(store),
      categoryRepo: categories,
    );

    await tester.pumpWidget(
      _buildTestApp(
        reportProvider: reportProvider,
        transactionProvider: transactionProvider,
      ),
    );
    await tester.pumpAndSettle();

    await _tapNavigation(tester, 'Laporan');
    expect(find.text(Formatters.formatRupiah(50000)), findsNothing);
    expect(find.text(Formatters.formatRupiah(0)), findsWidgets);

    await _tapNavigation(tester, 'Transaksi');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Penjualan').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '50000');
    await tester.ensureVisible(find.text('Simpan Transaksi'));
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();

    expect(store.transactions, hasLength(1));

    await _tapNavigation(tester, 'Laporan');
    expect(find.text(Formatters.formatRupiah(50000)), findsWidgets);
  });
}
