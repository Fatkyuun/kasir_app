import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/repositories/report_repository.dart';
import 'package:kasir_app/providers/report_provider.dart';

class _FakeReportRepository extends ReportRepository {}

void main() {
  late ReportProvider provider;

  setUp(() {
    provider = ReportProvider(repository: _FakeReportRepository());
  });

  test('total daily and monthly totals default to zero', () {
    expect(provider.dailyTotals['income'], 0);
    expect(provider.dailyTotals['expense'], 0);
    expect(provider.getDailyDifference(), 0);
    expect(provider.getMonthlyDifference(), 0);
  });

  test('selisih harian income minus expense', () {
    provider.dailyTotals = {'income': 50000, 'expense': 10000};
    expect(provider.getDailyDifference(), 40000);
  });

  test('selisih bulanan can be negative', () {
    provider.monthlyTotals = {'income': 10000, 'expense': 50000};
    expect(provider.getMonthlyDifference(), -40000);
  });

  test('average uses days with transactions', () {
    provider.monthlyTotals = {'income': 50000, 'expense': 15000};
    provider.monthlyDailyBreakdown = {
      1: {'income': 20000, 'expense': 5000},
      5: {'income': 30000, 'expense': 0},
      10: {'income': 0, 'expense': 10000},
    };
    expect(provider.getMonthlyAvgDailyIncome(), closeTo(16666.67, 1));
  });

  test('top categories return highest amounts', () {
    provider.monthlyByCategory = {
      'income': {'Penjualan': 100000, 'Lainnya': 20000},
      'expense': {'Bahan Baku': 50000, 'Gaji': 80000},
    };
    expect(provider.getTopIncomeCategory()?.key, 'Penjualan');
    expect(provider.getTopExpenseCategory()?.key, 'Gaji');
  });
}
