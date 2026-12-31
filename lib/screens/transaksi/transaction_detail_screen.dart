import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_item_model.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../providers/transaction_provider.dart';

class TransactionDetailScreen extends StatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late final TextEditingController _notesController;
  late DateTime _selectedDate;
  bool _isEditing = false;
  bool _isSaving = false;
  late final Future<List<TransactionItemModel>> _transactionItems;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.transaction.notes);
    _selectedDate = DateTime.parse(widget.transaction.date);
    _transactionItems = widget.transaction.id == null
        ? Future.value(const <TransactionItemModel>[])
        : TransactionRepository().getTransactionItems(widget.transaction.id!);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (widget.transaction.id == null) return;

    setState(() => _isSaving = true);

    final ok = await context.read<TransactionProvider>().updateTransaction(
          id: widget.transaction.id!,
          date: _selectedDate,
          notes: _notesController.text,
        );

    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi diperbarui')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui transaksi')),
        );
      }
    }
  }

  Future<void> _delete() async {
    if (widget.transaction.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Transaksi'),
        content: const Text('Transaksi akan dihapus permanen. Lanjutkan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isSaving = true);

    final ok = await context
        .read<TransactionProvider>()
        .deleteTransaction(widget.transaction.id!);

    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi dihapus')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus transaksi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.transaction.type == DbConstants.transactionTypeIncome;
    final isKasir = widget.transaction.source == DbConstants.sourceKasir;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _notesController.text = widget.transaction.notes ?? '';
                _selectedDate = DateTime.parse(widget.transaction.date);
                setState(() => _isEditing = false);
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kategori',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          widget.transaction.categoryName ?? 'Tanpa Kategori',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tipe',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          isIncome ? 'Pemasukan' : 'Pengeluaran',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: isIncome ? Colors.green : Colors.red,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jumlah',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          Formatters.formatRupiah(widget.transaction.amount),
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    if (widget.transaction.subtotal != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subtotal',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            Formatters.formatRupiah(
                              widget.transaction.subtotal!,
                            ),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                    if (widget.transaction.discountAmount > 0) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Diskon',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            Formatters.formatRupiah(
                              widget.transaction.discountAmount,
                            ),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                    if (widget.transaction.paidAmount != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Bayar',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            Formatters.formatRupiah(
                              widget.transaction.paidAmount!,
                            ),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                    if (isKasir) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Sumber',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            'Kasir',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.blue),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isKasir)
              FutureBuilder<List<TransactionItemModel>>(
                future: _transactionItems,
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <TransactionItemModel>[];
                  if (items.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Detail Item', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...items.map(
                        (item) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.productName),
                          subtitle: Text(
                            item.unit == 'liter' && item.quantityMl != null
                                ? '${Formatters.formatLiter(item.quantityMl!)} • ${Formatters.formatRupiah(item.subtotal)}'
                                : '${item.quantity} pcs • ${Formatters.formatRupiah(item.subtotal)}',
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            const SizedBox(height: 16),
            Text(
              'Tanggal',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (_isEditing)
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(Formatters.formatDateUi(_selectedDate)),
              )
            else
              Text(
                Formatters.formatDateUi(DateTime.parse(widget.transaction.date)),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            const SizedBox(height: 16),
            Text(
              'Catatan',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (_isEditing)
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  hintText: 'Tambahkan catatan...',
                ),
              )
            else
              Text(
                widget.transaction.notes?.isNotEmpty == true
                    ? widget.transaction.notes!
                    : '-',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            const SizedBox(height: 24),
            if (_isEditing) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Simpan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isKasir)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _delete,
                        icon: const Icon(Icons.delete),
                        label: const Text('Hapus'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
