import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../../providers/transaction_provider.dart';
import 'manual_transaction_form_screen.dart';
import 'transaction_detail_screen.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  DateTime? _selectedMonth;
  TransactionFilter _selectedFilter = TransactionFilter.all;

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
      selectableDayPredicate: (_) => true,
    );
    if (picked != null) {
      final month = DateTime(picked.year, picked.month);
      setState(() => _selectedMonth = month);
      if (mounted) {
        context.read<TransactionProvider>().setMonth(month);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime.now();
    Future.microtask(() {
      context.read<TransactionProvider>()
        ..setMonth(_selectedMonth)
        ..loadInitialData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ManualTransactionFormScreen(),
              ),
            ).then((_) {
              if (mounted) {
                context.read<TransactionProvider>().loadInitialData();
              }
            }),
          ),
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Fitur kategori akan datang')),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<TransactionFilter>(
                        segments: const [
                          ButtonSegment(
                            value: TransactionFilter.all,
                            label: Text('Semua'),
                          ),
                          ButtonSegment(
                            value: TransactionFilter.income,
                            label: Text('Pemasukan'),
                          ),
                          ButtonSegment(
                            value: TransactionFilter.expense,
                            label: Text('Pengeluaran'),
                          ),
                        ],
                        selected: {_selectedFilter},
                        onSelectionChanged: (selected) {
                          setState(() => _selectedFilter = selected.first);
                          context
                              .read<TransactionProvider>()
                              .setFilter(_selectedFilter);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _pickMonth,
                        child: Text(
                          _selectedMonth != null
                              ? Formatters.formatMonthYear(_selectedMonth!)
                              : 'Pilih Bulan',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_selectedMonth != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() => _selectedMonth = null);
                          context
                              .read<TransactionProvider>()
                              .setMonth(null);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Consumer<TransactionProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.transactions.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.errorMessage != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Error: ${provider.errorMessage}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () =>
                              provider.loadInitialData(),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }

                if (provider.transactions.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada transaksi'),
                  );
                }

                return ListView.builder(
                  itemCount: provider.transactions.length +
                      (provider.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == provider.transactions.length) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: ElevatedButton(
                          onPressed: () => provider.loadMore(),
                          child: const Text('Muat Lebih Banyak'),
                        ),
                      );
                    }

                    final txn = provider.transactions[index];
                    final isIncome =
                        txn.type == DbConstants.transactionTypeIncome;
                    final isKasir = txn.source == DbConstants.sourceKasir;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text(txn.categoryName ?? 'Tanpa Kategori'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              Formatters.formatDateUi(
                                DateTime.parse(txn.date),
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (txn.notes?.isNotEmpty == true)
                              Text(
                                txn.notes!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontStyle: FontStyle.italic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (isKasir)
                              Text(
                                'Kasir',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: Colors.blue),
                              ),
                          ],
                        ),
                        trailing: Text(
                          Formatters.formatRupiah(txn.amount),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TransactionDetailScreen(transaction: txn),
                          ),
                        ).then((_) {
                          if (mounted) {
                            provider.loadInitialData();
                          }
                        }),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
