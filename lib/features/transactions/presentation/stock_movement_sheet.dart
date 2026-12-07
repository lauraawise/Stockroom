import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../products/domain/product.dart';
import '../domain/inventory_transaction.dart';

/// Membuka dialog pencatatan Stok Masuk atau Stok Keluar dengan validasi lengkap.
Future<InventoryTransactionModel?> showStockMovementDialog(
  BuildContext context, {
  TransactionType initialType = TransactionType.stockIn,
  ProductModel? initialProduct,
}) async {
  final deps = StockroomScope.of(context);
  if (deps.products.products.isEmpty) {
    await deps.products.load();
  }
  if (!context.mounted) return null;
  final availableProducts = deps.products.products;
  if (availableProducts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tambahkan produk terlebih dahulu sebelum mencatat transaksi.')),
    );
    return null;
  }

  return showDialog<InventoryTransactionModel>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _StockMovementDialog(
      products: availableProducts,
      initialType: initialType,
      initialProduct: initialProduct,
    ),
  );
}

class _StockMovementDialog extends StatefulWidget {
  const _StockMovementDialog({
    required this.products,
    required this.initialType,
    this.initialProduct,
  });

  final List<ProductModel> products;
  final TransactionType initialType;
  final ProductModel? initialProduct;

  @override
  State<_StockMovementDialog> createState() => _StockMovementDialogState();
}

class _StockMovementDialogState extends State<_StockMovementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController(text: '1');
  final _partnerController = TextEditingController();
  final _notesController = TextEditingController();

  late TransactionType _type = widget.initialType;
  late ProductModel _selectedProduct = widget.initialProduct != null
      ? widget.products.firstWhere(
          (p) => p.id == widget.initialProduct!.id,
          orElse: () => widget.products.first,
        )
      : widget.products.first;
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;
  String? _serverError;

  @override
  void dispose() {
    _quantityController.dispose();
    _partnerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickProduct() async {
    final searchController = TextEditingController();
    final picked = await showDialog<ProductModel>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final q = searchController.text.trim().toLowerCase();
          final filtered = widget.products.where((p) {
            return p.name.toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q);
          }).toList();

          return AlertDialog(
            title: const Text('Pilih Produk'),
            content: SizedBox(
              width: 420,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama atau SKU...',
                      prefixIcon: Icon(Icons.search_rounded, size: 19),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('Produk tidak ditemukan.'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, index) {
                              final p = filtered[index];
                              final selected = p.id == _selectedProduct.id;
                              return ListTile(
                                dense: true,
                                selected: selected,
                                onTap: () => Navigator.pop(dialogContext, p),
                                title: Text(
                                  p.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text('${p.sku} • Stok: ${p.quantity} ${p.unit}'),
                                trailing: selected
                                    ? const Icon(Icons.check_circle, color: AppColors.primary)
                                    : null,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      ),
    );
    searchController.dispose();
    if (picked != null && mounted) {
      setState(() => _selectedProduct = picked);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime(
        date.year,
        date.month,
        date.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final quantity = int.parse(_quantityController.text.trim());
    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    final deps = StockroomScope.of(context);
    try {
      final created = await deps.transactions.recordMovement(
        type: _type,
        productId: _selectedProduct.id,
        quantity: quantity,
        transactionDate: _selectedDate,
        partnerName: _partnerController.text.trim().isEmpty
            ? null
            : _partnerController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      await Future.wait([
        deps.products.load(),
        deps.dashboard.load(),
        deps.reports.load(),
      ]);
      if (mounted) {
        Navigator.pop(context, created);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _serverError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final qty = int.tryParse(_quantityController.text.trim()) ?? 0;
    final projectedStock = _type == TransactionType.stockIn
        ? _selectedProduct.quantity + qty
        : _selectedProduct.quantity - qty;

    return AlertDialog(
      title: Text(
        _type == TransactionType.stockIn ? 'Catat Stok Masuk' : 'Catat Stok Keluar',
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.stockIn,
                      icon: Icon(Icons.south_west_rounded, size: 17),
                      label: Text('Stok Masuk'),
                    ),
                    ButtonSegment(
                      value: TransactionType.stockOut,
                      icon: Icon(Icons.north_east_rounded, size: 17),
                      label: Text('Stok Keluar'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: _isSubmitting
                      ? null
                      : (selection) => setState(() {
                            _type = selection.first;
                            _serverError = null;
                          }),
                ),
                const SizedBox(height: 14),
                if (_serverError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      _serverError!,
                      style: const TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                InkWell(
                  onTap: _isSubmitting ? null : _pickProduct,
                  borderRadius: BorderRadius.circular(11),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Produk',
                      suffixIcon: Icon(Icons.expand_more_rounded),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedProduct.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_selectedProduct.sku} • Stok saat ini: ${_selectedProduct.quantity} ${_selectedProduct.unit}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final base = AppValidators.positiveInt(value, 'Jumlah');
                    if (base != null) return base;
                    final parsed = int.parse(value!.trim());
                    if (_type == TransactionType.stockOut &&
                        parsed > _selectedProduct.quantity) {
                      return 'Stok tersedia hanya ${_selectedProduct.quantity} ${_selectedProduct.unit}';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Jumlah (${_selectedProduct.unit})',
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: projectedStock < 0
                        ? AppColors.errorSoft
                        : (_type == TransactionType.stockIn
                            ? AppColors.successSoft
                            : AppColors.warningSoft),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Estimasi stok akhir:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Text(
                        '${_selectedProduct.quantity} → $projectedStock ${_selectedProduct.unit}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: projectedStock < 0
                              ? AppColors.error
                              : (_type == TransactionType.stockIn
                                  ? AppColors.success
                                  : const Color(0xFFB56203)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _isSubmitting ? null : _pickDate,
                  borderRadius: BorderRadius.circular(11),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal transaksi',
                      suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      AppFormatters.shortDate(_selectedDate),
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _partnerController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: _type == TransactionType.stockIn
                        ? 'Pemasok / Sumber (opsional)'
                        : 'Penerima / Tujuan (opsional)',
                    hintText: _type == TransactionType.stockIn
                        ? 'Contoh: PT Distribusi Nusantara'
                        : 'Contoh: Divisi Operasional',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan transaksi (opsional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Konfirmasi'),
        ),
      ],
    );
  }
}
