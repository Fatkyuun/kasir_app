import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_provider.dart';

class MonthlyChartScreen extends StatefulWidget {
  const MonthlyChartScreen({super.key});

  @override
  State<MonthlyChartScreen> createState() => _MonthlyChartScreenState();
}

class _MonthlyChartScreenState extends State<MonthlyChartScreen> {
  bool _showIncome = true;
  bool _showExpense = true;

  String _formatAxisAmount(double value) {
    final amount = value.abs();
    if (amount >= 1000000) {
      final millions = value / 1000000;
      final formatted = millions == millions.roundToDouble()
          ? millions.toInt().toString()
          : millions.toStringAsFixed(1);
      return '${formatted}jt';
    }
    if (amount >= 1000) {
      final thousands = value / 1000;
      final formatted = thousands == thousands.roundToDouble()
          ? thousands.toInt().toString()
          : thousands.toStringAsFixed(1);
      return '${formatted}rb';
    }
    return value.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        final breakdown = provider.monthlyDailyBreakdown;
        if (breakdown.isEmpty) {
          return const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Tidak ada transaksi untuk bulan ini'),
              ),
            ),
          );
        }

        final chartData = _prepareChartData(breakdown);
        final maxY = _computeMaxY(breakdown);

        return SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        FilterChip(
                          label: const Text('Pemasukan'),
                          selected: _showIncome,
                          onSelected: (selected) =>
                              setState(() => _showIncome = selected),
                          selectedColor: Colors.teal.shade100,
                          checkmarkColor: Colors.teal,
                        ),
                        FilterChip(
                          label: const Text('Pengeluaran'),
                          selected: _showExpense,
                          onSelected: (selected) =>
                              setState(() => _showExpense = selected),
                          selectedColor: Colors.red.shade100,
                          checkmarkColor: Colors.red,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 300,
                      child: BarChart(
                        BarChartData(
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => Colors.black87,
                              fitInsideHorizontally: true,
                              fitInsideVertically: true,
                              maxContentWidth: 200,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final label = rod.color == Colors.red
                                    ? 'Pengeluaran'
                                    : 'Pemasukan';
                                final amount = Formatters.formatRupiah(
                                  rod.toY.round(),
                                );
                                return BarTooltipItem(
                                  'Tanggal ${group.x + 1}\n$label: $amount',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final day = value.toInt() + 1;
                                  if (day < 1 || day > 31) return const SizedBox.shrink();
                                  if (day == 1 || day == 10 || day == 20 || day == 31) {
                                    return SideTitleWidget(
                                      axisSide: meta.axisSide,
                                      space: 4,
                                      child: Text(
                                        '$day',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                                reservedSize: 32,
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: maxY / 4,
                                getTitlesWidget: (value, meta) {
                                  return SideTitleWidget(
                                    axisSide: meta.axisSide,
                                    space: 4,
                                    child: Text(
                                      _formatAxisAmount(value),
                                      maxLines: 1,
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  );
                                },
                                reservedSize: 42,
                              ),
                            ),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          barGroups: chartData,
                          alignment: BarChartAlignment.spaceAround,
                          maxY: maxY,
                          groupsSpace: 8,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  List<BarChartGroupData> _prepareChartData(
      Map<int, Map<String, int>> breakdown) {
    final List<BarChartGroupData> groups = [];
    for (int day = 1; day <= 31; day++) {
      final dayData = breakdown[day] ?? {'income': 0, 'expense': 0};

      final income = dayData['income'] ?? 0;
      final expense = dayData['expense'] ?? 0;

      groups.add(BarChartGroupData(
        x: day - 1,
        groupVertically: true,
        barsSpace: 4,
        barRods: [
          if (_showIncome)
            BarChartRodData(
              toY: income.toDouble(),
              width: 8,
              color: Colors.teal,
              borderRadius: BorderRadius.zero,
            ),
          if (_showExpense)
            BarChartRodData(
              toY: expense.toDouble(),
              width: 8,
              color: Colors.red,
              borderRadius: BorderRadius.zero,
            ),
        ],
      ));
    }
    return groups;
  }

  double _computeMaxY(Map<int, Map<String, int>> breakdown) {
    double maxY = 0;
    for (final dayData in breakdown.values) {
      final income = dayData['income'] ?? 0;
      final expense = dayData['expense'] ?? 0;
      if (_showIncome) maxY = max(maxY, income.toDouble());
      if (_showExpense) maxY = max(maxY, expense.toDouble());
    }
    return maxY == 0 ? 1 : maxY * 1.2;
  }
}

