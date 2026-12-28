import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_provider.dart';

class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  late final ReportProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<ReportProvider>();
    // Data loading triggered when tab is selected, not during build
    // to avoid setState() during widget build phase
  }

  Future<void> _selectDate(BuildContext context) async {
    final initialDate = _provider.selectedDate;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      await _provider.setSelectedDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Tanggal',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _selectDate(context),
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(DateFormat('dd MMM yyyy').format(provider.selectedDate)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Ringkasan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildSummaryCards(provider),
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

  Widget _buildSummaryCards(ReportProvider provider) {
    final pemasukan = provider.dailyTotals['income'] ?? 0;
    final pengeluaran = provider.dailyTotals['expense'] ?? 0;
    final selisih = provider.getDailyDifference();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Pemasukan',
                '${Formatters.formatRupiah(pemasukan)}',
                Colors.teal,
                Icons.arrow_upward,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryCard(
                'Pengeluaran',
                '${Formatters.formatRupiah(pengeluaran)}',
                Colors.red,
                Icons.arrow_downward,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          selisih >= 0 ? 'Laba' : 'Rugi',
          '${Formatters.formatRupiah(selisih.abs())}',
          selisih >= 0 ? Colors.green : Colors.orange,
          selisih >= 0 ? Icons.trending_up : Icons.trending_down,
        ),
      ],
    );
  }

  Widget _summaryCard(String label, String value, Color color, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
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

  Widget _buildCategoryBreakdown(ReportProvider provider) {
    final incomeCategories = provider.dailyByCategory['income'] ?? {};
    final expenseCategories = provider.dailyByCategory['expense'] ?? {};

    if (incomeCategories.isEmpty && expenseCategories.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text('Tidak ada transaksi pada tanggal ini'),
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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade100,
                          borderRadius: BorderRadius.circular(6),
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
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...incomeCategories.entries.map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key, style: const TextStyle(fontSize: 13)),
                            Text('${Formatters.formatRupiah(e.value)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                )),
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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(6),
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
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...expenseCategories.entries.map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key, style: const TextStyle(fontSize: 13)),
                            Text('${Formatters.formatRupiah(e.value)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                )),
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
