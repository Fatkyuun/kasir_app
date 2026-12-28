import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_provider.dart';

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  late final ReportProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<ReportProvider>();
    _provider.loadMonthly();
  }

  Future<void> _selectMonth(BuildContext context) async {
    final initialDate = DateTime(_provider.selectedYear, _provider.selectedMonth, 1);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime.now(),
      initialEntryMode: DatePickerEntryMode.input,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null) {
      await _provider.setSelectedMonth(picked.year, picked.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final pemasukan = provider.monthlyTotals['income'] ?? 0;
        final pengeluaran = provider.monthlyTotals['expense'] ?? 0;
        final selisih = provider.getMonthlyDifference();
        final avgIncome = provider.getMonthlyAvgDailyIncome();
        final topIncome = provider.getTopIncomeCategory();
        final topExpense = provider.getTopExpenseCategory();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Bulan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _selectMonth(context),
                    icon: const Icon(Icons.calendar_month, size: 18),
                    label: Text(
                      DateFormat('MMM yyyy').format(
                        DateTime(provider.selectedYear, provider.selectedMonth, 1),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Ringkasan Bulanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildSummaryCards(pemasukan, pengeluaran, selisih),
              const SizedBox(height: 24),
              const Text(
                'Statistik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildStatistics(avgIncome, topIncome, topExpense),
              const SizedBox(height: 24),
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildCategoryBreakdown(provider),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCards(int pemasukan, int pengeluaran, int selisih) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Pemasukan',
                Formatters.formatRupiah(pemasukan),
                Colors.teal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryCard(
                'Pengeluaran',
                Formatters.formatRupiah(pengeluaran),
                Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          selisih >= 0 ? 'Laba' : 'Rugi',
          Formatters.formatRupiah(selisih.abs()),
          selisih >= 0 ? Colors.green : Colors.orange,
        ),
      ],
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics(double avgIncome, MapEntry<String, int>? topIncome,
      MapEntry<String, int>? topExpense) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statItem(
              'Rata-rata pemasukan per hari',
              Formatters.formatRupiah(avgIncome.truncate()),
            ),
            const Divider(),
            _statItem(
              'Kategori pemasukan teratas',
              topIncome != null
                  ? '${topIncome.key}\n${Formatters.formatRupiah(topIncome.value)}'
                  : 'Tidak ada',
            ),
            const Divider(),
            _statItem(
              'Kategori pengeluaran teratas',
              topExpense != null
                  ? '${topExpense.key}\n${Formatters.formatRupiah(topExpense.value)}'
                  : 'Tidak ada',
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(ReportProvider provider) {
    final incomeCategories = provider.monthlyByCategory['income'] ?? {};
    final expenseCategories = provider.monthlyByCategory['expense'] ?? {};

    if (incomeCategories.isEmpty && expenseCategories.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text('Tidak ada transaksi pada bulan ini'),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (incomeCategories.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.arrow_upward,
                            size: 14, color: Colors.teal),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Pemasukan',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.teal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...incomeCategories.entries.map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key),
                            Text('${Formatters.formatRupiah(e.value)}',
                                style: const TextStyle(fontWeight: FontWeight.w500)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
        if (incomeCategories.isNotEmpty && expenseCategories.isNotEmpty)
          const SizedBox(height: 12),
        if (expenseCategories.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.arrow_downward,
                            size: 14, color: Colors.red),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Pengeluaran',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...expenseCategories.entries.map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key),
                            Text('${Formatters.formatRupiah(e.value)}',
                                style: const TextStyle(fontWeight: FontWeight.w500)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
