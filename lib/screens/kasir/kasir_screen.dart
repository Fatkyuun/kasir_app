import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import 'checkout_sheet.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCheckoutSheet() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const CheckoutSheet(),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil disimpan')),
      );
    }
  }

  List<ProductModel> _filterProducts(List<ProductModel> allProducts) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return allProducts;
    return allProducts
        .where((p) => p.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  Future<void> _handleProductTap(ProductModel product) async {
    if (product.unit == 'liter') {
      await showDialog<void>(
        context: context,
        builder: (_) => LiterInputDialog(product: product),
      );
      return;
    }
    context.read<CartProvider>().addProduct(product);
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final cartProvider = context.watch<CartProvider>();
    final products = _filterProducts(productProvider.allProducts);
    final categoryNames = {
      for (final c in productProvider.categories)
        if (c.id != null) c.id!: c.name,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          if (!cartProvider.isEmpty)
            TextButton.icon(
              onPressed: cartProvider.clearCart,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Kosongkan'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (productProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (products.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 48,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.trim().isEmpty
                                ? 'Belum ada produk.\nTambahkan produk di tab Produk.'
                                : 'Produk tidak ditemukan.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final cartItem = cartProvider.items
                        .where((e) => e.productId == product.id)
                        .firstOrNull;
                    final qtyLabel = cartItem == null
                        ? null
                        : cartItem.isLiter
                            ? Formatters.formatLiter(cartItem.quantityMl ?? 0)
                            : '${cartItem.quantity}x';
                    return _ProductGridCard(
                      product: product,
                      categoryName:
                          categoryNames[product.categoryId] ?? 'Lainnya',
                      qtyLabel: qtyLabel,
                      onTap: () => _handleProductTap(product),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: cartProvider.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Material(
                elevation: 8,
                color: Theme.of(context).colorScheme.primaryContainer,
                child: InkWell(
                  onTap: _openCheckoutSheet,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                          radius: 18,
                          child: Text(
                            '${cartProvider.totalItemCount}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${cartProvider.totalItemCount} item',
                                  style: Theme.of(context).textTheme.bodySmall),
                              Text(
                                Formatters.formatRupiah(cartProvider.total),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        const Text('Bayar',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

enum _LiterInputMode { nominal, liter }

class LiterInputDialog extends StatefulWidget {
  final ProductModel product;
  final int? initialQuantityMl;
  final int? initialSubtotal;
  final bool isEdit;

  const LiterInputDialog({
    super.key,
    required this.product,
    this.initialQuantityMl,
    this.initialSubtotal,
    this.isEdit = false,
  });

  @override
  State<LiterInputDialog> createState() => _LiterInputDialogState();
}

class _LiterInputDialogState extends State<LiterInputDialog> {
  final _nominalController = TextEditingController();
  final _literController = TextEditingController();
  _LiterInputMode _mode = _LiterInputMode.nominal;
  String? _error;
  int _quantityMl = 0;
  int _subtotal = 0;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuantityMl != null && widget.initialQuantityMl! > 0) {
      _quantityMl = widget.initialQuantityMl!;
      _subtotal = widget.initialSubtotal ??
          CartProvider.subtotalForQuantityMl(_quantityMl, widget.product.price);
      _literController.text = _formatMlForInput(_quantityMl);
      _nominalController.text = _subtotal.toString();
    }
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _literController.dispose();
    super.dispose();
  }

  String _formatMlForInput(int ml) {
    final liters = ml / 1000;
    final fixed = liters.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '');
    return fixed.endsWith('.') ? fixed.substring(0, fixed.length - 1) : fixed;
  }

  int? _parseMl(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    if (value == null || value <= 0) return null;
    return (value * 1000).round();
  }

  void _onNominalChanged(String value) {
    if (_syncing) return;
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    final nominal = int.tryParse(digits) ?? 0;
    _syncing = true;
    setState(() {
      _subtotal = nominal;
      _quantityMl =
          CartProvider.quantityMlForAmount(nominal, widget.product.price);
      _literController.text = nominal > 0 ? _formatMlForInput(_quantityMl) : '';
      _error = null;
    });
    _syncing = false;
  }

  void _onLiterChanged(String value) {
    if (_syncing) return;
    final ml = _parseMl(value);
    _syncing = true;
    setState(() {
      _quantityMl = ml ?? 0;
      _subtotal = ml == null
          ? 0
          : CartProvider.subtotalForQuantityMl(ml, widget.product.price);
      _nominalController.text = ml == null ? '' : _subtotal.toString();
      _error = null;
    });
    _syncing = false;
  }

  void _submit() {
    if (_quantityMl <= 0 || _subtotal <= 0) {
      setState(() => _error = 'Masukkan nominal atau liter yang valid');
      return;
    }
    final cart = context.read<CartProvider>();
    if (widget.isEdit) {
      cart.updateLiterProduct(
        widget.product.id!,
        quantityMl: _quantityMl,
        subtotal: _subtotal,
      );
    } else {
      cart.addLiterProduct(
        widget.product,
        quantityMl: _quantityMl,
        subtotal: _subtotal,
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _quantityMl > 0
        ? '${Formatters.formatLiter(_quantityMl)} • ${Formatters.formatRupiah(_subtotal)}'
        : 'Masukkan nominal atau liter';
    return AlertDialog(
      title: Text(
          widget.isEdit ? 'Edit ${widget.product.name}' : widget.product.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Harga: ${Formatters.formatRupiah(widget.product.price)} / liter',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SegmentedButton<_LiterInputMode>(
            segments: const [
              ButtonSegment(
                  value: _LiterInputMode.nominal, label: Text('Nominal (Rp)')),
              ButtonSegment(value: _LiterInputMode.liter, label: Text('Liter')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 12),
          if (_mode == _LiterInputMode.nominal)
            TextField(
              controller: _nominalController,
              autofocus: !widget.isEdit,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              onChanged: _onNominalChanged,
            )
          else
            TextField(
              controller: _literController,
              autofocus: !widget.isEdit,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Volume (liter)',
                hintText: 'contoh: 0,5',
                suffixText: 'L',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              onChanged: _onLiterChanged,
            ),
          const SizedBox(height: 10),
          Text(preview, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal')),
        FilledButton(
            onPressed: _submit,
            child: Text(widget.isEdit ? 'Simpan' : 'Tambah')),
      ],
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final String categoryName;
  final String? qtyLabel;
  final VoidCallback onTap;

  const _ProductGridCard({
    required this.product,
    required this.categoryName,
    required this.qtyLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final inCart = qtyLabel != null;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: inCart
            ? BorderSide(color: colorScheme.primary, width: 2)
            : BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                  if (inCart)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        qtyLabel!,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product.unit == 'liter'
                    ? '${Formatters.formatRupiah(product.price)} / L'
                    : Formatters.formatRupiah(product.price),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
