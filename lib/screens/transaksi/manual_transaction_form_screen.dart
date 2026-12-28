import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../../providers/transaction_provider.dart';

class ManualTransactionFormScreen extends StatefulWidget {
  const ManualTransactionFormScreen({super.key});

  @override
  State<ManualTransactionFormScreen> createState() =>
      _ManualTransactionFormScreenState();
}

class _ManualTransactionFormScreenState
    extends State<ManualTransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  String _transactionType = DbConstants.transactionTypeIncome;
  int? _selectedCategoryId;
  DateTime? _selectedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _notesController = TextEditingController();
    _selectedDate = DateTime.now();
    Future.microtask(() {
      context.read<TransactionProvider>().loadCategories();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final ok = await context.read<TransactionProvider>().addManualTransaction(
          type: _transactionType,
          categoryId: _selectedCategoryId!,
          amount: int.parse(_amountController.text),
          date: _selectedDate ?? DateTime.now(),
          notes: _notesController.text,
        );

    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan transaksi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi Manual')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tipe Transaksi',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: DbConstants.transactionTypeIncome,
                    label: Text('Pemasukan'),
                  ),
                  ButtonSegment(
                    value: DbConstants.transactionTypeExpense,
                    label: Text('Pengeluaran'),
                  ),
                ],
                selected: {_transactionType},
                onSelectionChanged: (selected) {
                  setState(() {
                    _transactionType = selected.first;
                    _selectedCategoryId = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              Consumer<TransactionProvider>(
                builder: (context, provider, _) {
                  final categories = _transactionType ==
                          DbConstants.transactionTypeIncome
                      ? provider.incomeCategories
                      : provider.expenseCategories;

                  final items = categories
                      .map(
                        (cat) => DropdownMenuItem<int>(
                          value: cat.id,
                          child: Text(cat.name),
                        ),
                      )
                      .toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kategori',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      if (categories.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context).dividerColor,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Memuat kategori...',
                            style: TextStyle(fontStyle: FontStyle.italic),
                          ),
                        )
                      else
                        DropdownButtonFormField<int>(
                          value: _selectedCategoryId,
                          items: items,
                          onChanged: (value) {
                            setState(() => _selectedCategoryId = value);
                          },
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            hintText: 'Pilih kategori',
                          ),
                          validator: (value) =>
                              value == null ? 'Kategori wajib dipilih' : null,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Jumlah (Rp)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixText: 'Rp ',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Jumlah wajib diisi';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Jumlah harus angka';
                  }
                  if (int.parse(value) <= 0) {
                    return 'Jumlah harus > 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tanggal',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  TextButton(
                    onPressed: _pickDate,
                    child: Text(
                      _selectedDate != null
                          ? Formatters.formatDateUi(_selectedDate!)
                          : 'Pilih Tanggal',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  hintText: 'Tambahkan catatan...',
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan Transaksi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
