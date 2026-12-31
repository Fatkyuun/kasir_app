import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../providers/cart_provider.dart';
import 'kasir_screen.dart' show LiterInputDialog;

class CheckoutSheet extends StatefulWidget {
  const CheckoutSheet({super.key});

  @override
  State<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<CheckoutSheet> {
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _paidController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _discountError;
  String? _paidError;
  bool _isExactPayment = false;

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartProvider>();
    if (cart.discountValue > 0) {
      _discountController.text = '${cart.discountValue}';
    }
  }

  @override
  void dispose() {
    _discountController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int _parseInt(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }

  void _applyDiscount(CartProvider cart, DiscountType type, String raw) {
    if (raw.trim().isEmpty) {
      final err = cart.setDiscount(type: type, value: 0);
      setState(() => _discountError = err);
      return;
    }

    final value = int.tryParse(raw.trim());
    if (value == null) {
      setState(() => _discountError = 'Masukkan angka yang valid');
      return;
    }

    final err = cart.setDiscount(type: type, value: value);
    setState(() => _discountError = err);

    if (err == null && _isExactPayment) {
      _paidController.text = '${cart.total}';
      _paidError = null;
    }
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

  Future<void> _submitCheckout() async {
    final cart = context.read<CartProvider>();
    final paidAmount = _parseInt(_paidController.text);

    if (!cart.isPaidEnough(paidAmount)) {
      setState(() {
        _paidError =
            'Kurang ${Formatters.formatRupiah(cart.calculateShortfall(paidAmount))}';
      });
      return;
    }

    setState(() => _paidError = null);

    final ok = await cart.checkout(
      paidAmount: paidAmount,
      date: _selectedDate,
      notes: _notesController.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cart.errorMessage ?? 'Gagal menyimpan transaksi'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final paidAmount = _parseInt(_paidController.text);
    final hasPaidInput = _paidController.text.trim().isNotEmpty;
    final change = cart.calculateChange(paidAmount);
    final shortfall = cart.calculateShortfall(paidAmount);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Text(
                      'Keranjang & Pembayaran',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: cart.isEmpty
                    ? const Center(child: Text('Keranjang kosong'))
                    : ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        children: [
                          ...cart.items.map(
                            (item) => InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: item.isLiter
                                  ? () {
                                      showDialog<void>(
                                        context: context,
                                        builder: (_) => LiterInputDialog(
                                          product: ProductModel(
                                            id: item.productId,
                                            name: item.productName,
                                            categoryId: 0,
                                            price: item.unitPrice,
                                            unit: 'liter',
                                          ),
                                          initialQuantityMl: item.quantityMl,
                                          initialSubtotal: item.subtotal,
                                          isEdit: true,
                                        ),
                                      );
                                    }
                                  : null,
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.productName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              _itemSummaryLine(item),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!item.isLiter) ...[
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                          onPressed: () => cart.updateQuantity(
                                            item.productId,
                                            item.quantity - 1,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 24,
                                          child: Text(
                                            '${item.quantity}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                          onPressed: () => cart.updateQuantity(
                                            item.productId,
                                            item.quantity + 1,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Diskon',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<DiscountType>(
                            segments: const [
                              ButtonSegment(
                                value: DiscountType.nominal,
                                label: Text('Nominal (Rp)'),
                              ),
                              ButtonSegment(
                                value: DiscountType.percent,
                                label: Text('Persen (%)'),
                              ),
                            ],
                            selected: {cart.discountType},
                            onSelectionChanged: (selection) {
                              final newType = selection.first;
                              _discountController.clear();
                              _applyDiscount(cart, newType, '');
                            },
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _discountController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText:
                                  cart.discountType == DiscountType.percent
                                      ? 'Diskon (%)'
                                      : 'Diskon (Rp)',
                              hintText: '0',
                              prefixText:
                                  cart.discountType == DiscountType.nominal
                                      ? 'Rp '
                                      : null,
                              suffixText:
                                  cart.discountType == DiscountType.percent
                                      ? '%'
                                      : null,
                              errorText: _discountError,
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (val) =>
                                _applyDiscount(cart, cart.discountType, val),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: 'Subtotal',
                                  value: Formatters.formatRupiah(cart.subtotal),
                                ),
                                const SizedBox(height: 4),
                                _SummaryRow(
                                  label: 'Diskon',
                                  value:
                                      '- ${Formatters.formatRupiah(cart.discountAmount)}',
                                ),
                                const Divider(height: 16),
                                _SummaryRow(
                                  label: 'Total',
                                  value: Formatters.formatRupiah(cart.total),
                                  isBold: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _paidController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'Uang Bayar',
                                    prefixText: 'Rp ',
                                    errorText: _paidError,
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  onChanged: (_) {
                                    setState(() {
                                      _isExactPayment = false;
                                      _paidError = null;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _isExactPayment = true;
                                    _paidController.text = '${cart.total}';
                                    _paidError = null;
                                  });
                                },
                                child: const Text('Uang Pas'),
                              ),
                            ],
                          ),
                          if (hasPaidInput || cart.total == 0) ...[
                            const SizedBox(height: 8),
                            Text(
                              cart.isPaidEnough(paidAmount)
                                  ? 'Kembalian: ${Formatters.formatRupiah(change)}'
                                  : 'Kurang: ${Formatters.formatRupiah(shortfall)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: cart.isPaidEnough(paidAmount)
                                    ? colorScheme.primary
                                    : colorScheme.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.calendar_today_outlined),
                            title: const Text('Tanggal Transaksi'),
                            subtitle:
                                Text(Formatters.formatDateUi(_selectedDate)),
                            trailing: TextButton(
                              onPressed: _pickDate,
                              child: const Text('Ubah'),
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _notesController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Catatan (opsional)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: (cart.isEmpty || cart.isCheckingOut)
                          ? null
                          : _submitCheckout,
                      child: cart.isCheckingOut
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              'Simpan Transaksi (${Formatters.formatRupiah(cart.total)})',
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _itemSummaryLine(CartItemModel item) {
    if (item.isLiter) {
      return '${Formatters.formatRupiah(item.unitPrice)} / L x ${Formatters.formatLiter(item.quantityMl!)} = ${Formatters.formatRupiah(item.subtotal)}';
    }
    return '${Formatters.formatRupiah(item.unitPrice)} x ${item.quantity} = ${Formatters.formatRupiah(item.subtotal)}';
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
