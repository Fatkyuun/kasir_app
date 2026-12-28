import 'package:flutter/foundation.dart';
import '../data/repositories/report_repository.dart';

class ReportProvider extends ChangeNotifier {
  final ReportRepository _repository;

  ReportProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  DateTime selectedDate = DateTime.now();
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;
  Map<String, int> dailyTotals = {'income': 0, 'expense': 0};
  Map<String, Map<String, int>> dailyByCategory = {'income': {}, 'expense': {}};
  Map<String, int> monthlyTotals = {'income': 0, 'expense': 0};
  Map<String, Map<String, int>> monthlyByCategory = {'income': {}, 'expense': {}};
  Map<int, Map<String, int>> monthlyDailyBreakdown = {};
  bool isLoading = false;
  String? errorMessage;

  int getDailyDifference() => _difference(dailyTotals);
  int getMonthlyDifference() => _difference(monthlyTotals);

  double getMonthlyAvgDailyIncome() {
    final days = monthlyDailyBreakdown.values
        .where((value) => (value['income'] ?? 0) > 0 || (value['expense'] ?? 0) > 0)
        .length;
    if (days == 0) return 0;
    return (monthlyTotals['income'] ?? 0) / days;
  }

  MapEntry<String, int>? getTopIncomeCategory() => _topCategory('income');
  MapEntry<String, int>? getTopExpenseCategory() => _topCategory('expense');

  Future<void> loadDaily() async {
    await setSelectedDate(selectedDate);
  }

  Future<void> setSelectedDate(DateTime date) async {
    selectedDate = date;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final dateString = _dateString(date);
      dailyTotals = await _repository.getDailyTotalsByType(dateString);
      dailyByCategory = await _repository.getDailyByCategory(dateString);
    } catch (_) {
      errorMessage = 'Gagal memuat laporan harian';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMonthly() async {
    await setSelectedMonth(selectedYear, selectedMonth);
  }

  Future<void> setSelectedMonth(int year, int month) async {
    selectedYear = year;
    selectedMonth = month;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      monthlyTotals = await _repository.getMonthlyTotalsByType(year, month);
      monthlyByCategory = await _repository.getMonthlyByCategory(year, month);
      monthlyDailyBreakdown =
          await _repository.getMonthlyDailyBreakdown(year, month);
    } catch (_) {
      errorMessage = 'Gagal memuat laporan bulanan';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  static int _difference(Map<String, int> totals) =>
      (totals['income'] ?? 0) - (totals['expense'] ?? 0);

  MapEntry<String, int>? _topCategory(String type) {
    final categories = monthlyByCategory[type];
    if (categories == null || categories.isEmpty) return null;
    return categories.entries.reduce((a, b) => a.value >= b.value ? a : b);
  }

  static String _dateString(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
